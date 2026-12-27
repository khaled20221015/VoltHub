#include <LiquidCrystal.h>
#include <Keypad.h>
#include <WiFi.h>
#include <WebServer.h>


// ---------------------------------------------------------------- WiFi setup

// WIFI_SSID and WIFI_PASSWORD live in secrets.h, which git ignores.
// Copy secrets.example.h to secrets.h and fill in your own network.
#include "secrets.h"

// The board always ends up on .200 of whatever network it joins: it connects
// normally first, reads the router's own address, then takes .200 of that same
// network. So a phone hotspot on 192.168.43.x gives 192.168.43.200, and a home
// router on 192.168.100.x gives 192.168.100.200.
//
// An iPhone hotspot is a small network with no .200 in it: 172.20.10.1 to
// 172.20.10.14 only. There the board takes the last address instead,
// 172.20.10.14. The API works out the same address with the same rule.
//
// It used to be three hard coded addresses, which meant changing the WiFi also
// meant changing them, and forgetting left the board connected but unreachable.
// Now only the two lines in secrets.h ever change.
const uint8_t STATIC_LAST_OCTET = 200;

const unsigned long WIFI_TIMEOUT_MS = 20000;  // give up on a connection attempt
const unsigned long WIFI_RECHECK_MS = 3000;   // how often loop() checks the link


LiquidCrystal lcd(19, 23, 18, 17, 16, 15);


// --------------------------------------------------------------- Keypad 4x4

const byte KEYPAD_ROWS = 4;
const byte KEYPAD_COLS = 4;

char keypadKeys[KEYPAD_ROWS][KEYPAD_COLS] =
{
  {'1','2','3','A'},
  {'4','5','6','B'},
  {'7','8','9','C'},
  {'*','0','#','D'}
};

byte keypadRowPins[KEYPAD_ROWS] = {13, 14, 27, 26};
byte keypadColPins[KEYPAD_COLS] = {25, 33, 32, 4};

Keypad keypad = Keypad(makeKeymap(keypadKeys), keypadRowPins, keypadColPins, KEYPAD_ROWS, KEYPAD_COLS);

const char KEY_SUBMIT    = '#';
const char KEY_CLEAR     = 'C';
const char KEY_BACKSPACE = 'D';


// ---------------------------------------------------------------------- LEDs
//
// Each LED stands for one bay of the "Arduino Demo" station and carries that
// bay's name: Bay 1, Bay 2, Bay 3, the same names as in the API's database
// (the Leds table). The board only knows the names.
//
// There are no fixed passwords. When a driver books a bay, the API gives them
// a random 6 digit code. Every 5 seconds the API sends the board each LED's
// code (POST /codes): the code of the booking running on that bay right now,
// or "" when nobody's booking is running there.
//
//   typed code + #  ->  the LED with that code switches on
//   code changes    ->  that booking is over, so the LED switches off

struct LedChannel {
  const char* name;
  int         pin;
  int         chargingPin;
  String      code;           // the running booking's code, "" = none right now
  bool        isOn;
  bool        isUnlocked;     // its code was typed during this booking
  bool        chargingState;
  int         steadyFor;      // how many samples in a row disagreed with chargingState
};

LedChannel leds[] = {
  { "Bay 1",       2,        34,    "", false, false, false, 0 },
  { "Bay 2",      22,        36,    "", false, false, false, 0 },
  { "Bay 3",      21,        35,    "", false, false, false, 0 }
};

const int LED_COUNT = sizeof(leds) / sizeof(leds[0]);

const int CODE_LENGTH = 6; // For Code
const int CHARGING_THRESHOLD_MV = 1000; // > 1V
const unsigned long CHARGING_SAMPLE_MS = 200;  // 5 readings per second

// How many samples in a row have to agree before chargingState changes.
//
// The API watches chargingState to work out what the driver is charged for and
// to ask them whether to carry on, so one noisy reading must not look like the
// cable coming out. Three samples is 600 ms: too quick for anyone to notice,
// long enough that a wobbly contact or a floating pin does not start and stop
// the meter over and over.
const int CHARGING_STEADY_SAMPLES = 3; // 600 MS

const char* CHARGING_ON_MESSAGE  = "Charging in progress";
const char* CHARGING_OFF_MESSAGE = "Charger disconnected";


// -------------------------------------------------------------------- Server

WebServer server(80);

String inputCode = "";


// ---------------------------------------------------------------- LCD helpers

void showOnLcd(const String &topLine, const String &bottomLine) {
  lcd.clear();

  lcd.setCursor(0, 0);
  lcd.print(topLine.substring(0, 16));

  lcd.setCursor(0, 1);
  lcd.print(bottomLine.substring(0, 16));
}

void promptForCode() {
  inputCode = "";
  showOnLcd("Enter Code:", "");
  lcd.setCursor(0, 1);
}

// ---------------------------------------------------------------- LED helpers

void setLed(LedChannel &led, bool on) {
  led.isOn = on;
  digitalWrite(led.pin, on ? HIGH : LOW);

  // A switched off output cannot be charging, so do not wait for the next sample.
  if (!on) led.chargingState = false;

  // Whatever the sense pin was doing belonged to the state before this.
  led.steadyFor = 0;
}


// ------------------------------------------------------------ charging state

bool hasPower(const LedChannel &led) {
  return analogReadMilliVolts(led.chargingPin) > CHARGING_THRESHOLD_MV;
}

void updateChargingStates() {
  static unsigned long lastSample = 0;

  if (millis() - lastSample < CHARGING_SAMPLE_MS) return;
  lastSample = millis();

  for (int i = 0; i < LED_COUNT; i++) {
    bool reading = leds[i].isOn && hasPower(leds[i]);

    // Agrees with what we already report: nothing to count.
    if (reading == leds[i].chargingState) {
      leds[i].steadyFor = 0;
      continue;
    }

    // A switched off output cannot be charging, so that one is believed at once.
    if (!leds[i].isOn) {
      leds[i].chargingState = false;
      leds[i].steadyFor     = 0;
      continue;
    }

    if (++leds[i].steadyFor < CHARGING_STEADY_SAMPLES) continue;

    leds[i].chargingState = reading;
    leds[i].steadyFor     = 0;

    Serial.printf("%s: %s\n", leds[i].name, reading ? "charging" : "charger disconnected");
  }
}

const char* chargingMessage(const LedChannel &led) {
  return led.chargingState ? CHARGING_ON_MESSAGE : CHARGING_OFF_MESSAGE;
}

// Returns nullptr when the name matches no LED.
LedChannel* findLed(const String &name) {
  for (int i = 0; i < LED_COUNT; i++) {
    if (name == leds[i].name) 
    {
      return &leds[i];
    }
  }
  return nullptr;
}

// Returns nullptr when no running booking has this code.
LedChannel* findLedByCode(const String &code) {
  for (int i = 0; i < LED_COUNT; i++) {
    if (leds[i].code.length() > 0 && code == leds[i].code) return &leds[i];
  }
  return nullptr;
}


// -------------------------------------------------------------- booking codes

// "" (no booking now) or exactly 6 digits.
bool isValidCode(const String &code) {
  if (code.length() == 0) return true;
  if (code.length() != CODE_LENGTH) return false;

  for (unsigned int i = 0; i < code.length(); i++) {
    if (!isDigit(code[i])) return false;
  }
  return true;
}

// The API sends the same codes every 5 seconds, so most calls change nothing.
// A different code, or none, means the booking that had this bay is over:
// its LED goes off, and the next driver has to type their own code.
void setCode(LedChannel &led, const String &code) {
  if (code == led.code) return;

  led.code       = code;
  led.isUnlocked = false;

  if (led.isOn) {
    setLed(led, false);
  }
}


// --------------------------------------------------------------------- JSON

String ledStateJson(const LedChannel &led) {
  return String("{\"") + led.name + "\":\"" + (led.isOn ? "on" : "off") + "\"}";
  /*
  {
    name : on OR off
  }
  */
}

String allStatesJson() {
  String json = "{";

  for (int i = 0; i < LED_COUNT; i++) {
    if (i > 0) json += ",";
    json += String("\"") + leds[i].name + "\":\"" + (leds[i].isOn ? "on" : "off") + "\"";
  }

  return json + "}";
}



String notificationsJson() {
  String json = "{\"notifications\":[";
  for (int i = 0; i < LED_COUNT; i++) {
    if (i > 0) json += ",";
    json += String("{\"led\":\"") + leds[i].name + "\"";
    json += String(",\"on\":") + (leds[i].isOn ? "true" : "false");
    json += String(",\"chargingState\":") + (leds[i].chargingState ? "true" : "false");
    json += String(",\"message\":\"") + chargingMessage(leds[i]) + "\"}";
  }
  return json + "]}";
}

// Which LEDs have a running booking, never the codes themselves:
// {"Bay 1":{"hasCode":true,"on":false},"Bay 2":{"hasCode":false,"on":false},...}
String codesJson() {
  String json = "{";

  for (int i = 0; i < LED_COUNT; i++) {
    if (i > 0) json += ",";
    json += String("\"") + leds[i].name + "\":{";
    json += String("\"hasCode\":") + (leds[i].code.length() > 0 ? "true" : "false");
    json += String(",\"on\":") + (leds[i].isOn ? "true" : "false") + "}";
  }

  return json + "}";
}



void sendError(int statusCode, const String &message) {
  server.send(statusCode, "application/json", "{\"error\":\"" + message + "\"}");
}


// ----------------------------------------------------------- HTTP handlers

// POST /led   body: led=Bay+3&status=on
void handleLedCommand() {
  String name   = server.arg("led");
  String status = server.arg("status");

  if (status != "on" && status != "off") {
    sendError(400, "bad status");
    return;
  }

  bool turnOn = (status == "on");

  LedChannel* led = findLed(name);
  if (led == nullptr) {
    sendError(404, "unknown led");
    return;
  }

  // Only the driver whose booking is running can start charging, by typing
  // their code. After that the API may switch the LED back on, until the
  // booking ends. Off is always allowed.
  if (turnOn && !led->isUnlocked) {
    sendError(403, "locked");
    return;
  }

  setLed(*led, turnOn);

  server.send(200, "application/json", allStatesJson());
}

// POST /codes   body: Bay+1=482913&Bay+2=&Bay+3=
// Sent by the API every 5 seconds. "" means no booking is running on that
// LED's bay. An LED left out of the body keeps the code it has.
void handleCodes() {
  // Check everything first, so a bad request changes nothing.
  for (int i = 0; i < LED_COUNT; i++) {
    if (server.hasArg(leds[i].name) && !isValidCode(server.arg(leds[i].name))) {
      sendError(400, "bad code");
      return;
    }
  }

  for (int i = 0; i < LED_COUNT; i++) {
    if (server.hasArg(leds[i].name)) setCode(leds[i], server.arg(leds[i].name));
  }

  server.send(200, "application/json", codesJson());
}

// GET /codes   which LEDs have a running booking, without the codes
void handleCodesStatus() {
  server.send(200, "application/json", codesJson());
}

// GET /notifications
void handleNotifications() {
  server.send(200, "application/json", notificationsJson());
}

// GET /status
void handleAllStatus() {
  server.send(200, "application/json", allStatesJson());
}

void handleNotFound() {
  sendError(404, "unknown endpoint");
}

void registerRoutes() {
  server.on("/led", HTTP_POST, handleLedCommand);
  server.on("/codes", HTTP_POST, handleCodes);
  server.on("/codes", HTTP_GET, handleCodesStatus);

  // GET /Bay%201/status, /Bay%202/status, /Bay%203/status
  for (int i = 0; i < LED_COUNT; i++) {
      int index = i;
      String path = String("/") + leds[i].name + "/status";
      path.replace(" ", "%20");
      server.on(path, HTTP_GET, [index]() 
      {
        server.send(200, "application/json", ledStateJson(leds[index]));
      }
    );
  }

  server.on("/status", HTTP_GET, handleAllStatus);
  server.on("/notifications", HTTP_GET, handleNotifications);

  server.onNotFound(handleNotFound);
}


// ----------------------------------------------------------------- WiFi

// The address the board moves to: .200 of the network, or the last address of
// the network when it is too small to have a .200 (an iPhone hotspot).
//   192.168.43.1  / 255.255.255.0   ->  192.168.43.200
//   172.20.10.1   / 255.255.255.240 ->  172.20.10.14
IPAddress boardAddressFor(IPAddress gateway, IPAddress subnet) {
  IPAddress usual(gateway[0], gateway[1], gateway[2], STATIC_LAST_OCTET);

  bool fits = true;
  for (int i = 0; i < 4; i++) {
    if ((usual[i] & subnet[i]) != (gateway[i] & subnet[i])) fits = false;
  }
  if (fits) return usual;

  // Last address = the network's broadcast address minus one.
  IPAddress last;
  for (int i = 0; i < 4; i++) {
    last[i] = (gateway[i] & subnet[i]) | (uint8_t)~subnet[i];
  }
  last[3] = last[3] - 1;
  return last;
}

// Moves the board onto its fixed address (see boardAddressFor) of the network
// it just joined, so the API always knows where to find it. Called once
// connected, because the router's own address is what says which network this is.
//
// If anything about that does not take, the address the network handed out is
// left alone: a board on an unexpected address still answers, while a board
// with a made up address answers nobody.
void useStaticAddress() {
  IPAddress gateway = WiFi.gatewayIP();
  IPAddress subnet  = WiFi.subnetMask();

  // A hotspot that gave no gateway has nothing to copy the network from.
  if (gateway[0] == 0) return;

  IPAddress wanted = boardAddressFor(gateway, subnet);

  if (WiFi.localIP() == wanted) return;

  if (!WiFi.config(wanted, gateway, subnet, gateway)) { // IP, gateway, subnet, DNS
    Serial.println("Could not take a fixed address; keeping the one handed out.");
    return;
  }

  delay(300);

  // Taking the address must not cost us the connection.
  if (WiFi.status() != WL_CONNECTED) {
    Serial.println("Fixed address dropped the link; going back to automatic.");
    WiFi.config(INADDR_NONE, INADDR_NONE, INADDR_NONE);
    WiFi.reconnect();
    delay(1500);
  }
}

// Shows the network name and the live connection state on the LCD.
void connectToWiFi() {
  showOnLcd(WIFI_SSID, "Connecting");

  WiFi.mode(WIFI_STA);
  WiFi.setSleep(false);

  // Reconnecting is left to reconnectWiFiIfNeeded(), which comes back here.
  // The library's own reconnect keeps the old .200, but a phone hotspot that
  // was switched off and on is often a different network by then.
  WiFi.setAutoReconnect(false);

  // Forget the .200 of the last network and let this one hand out an address
  // first, so the board can see which network it actually joined.
  WiFi.config(INADDR_NONE, INADDR_NONE, INADDR_NONE);
  WiFi.begin(WIFI_SSID, WIFI_PASSWORD);


  unsigned long startedAt = millis();
  int dots = 0;

  while (WiFi.status() != WL_CONNECTED && millis() - startedAt < WIFI_TIMEOUT_MS) {
    delay(500);
    // "Connecting" is 10 characters, so 3 dots still fit on a 16-column line.
    dots = (dots + 1) % 4; // Ternary Operator
    lcd.setCursor(10, 1);
    lcd.print(dots >= 1 ? "." : " ");
    lcd.print(dots >= 2 ? "." : " ");
    lcd.print(dots >= 3 ? "." : " ");
  }


  if (WiFi.status() == WL_CONNECTED) {
    useStaticAddress();

    Serial.print("IP address: ");
    Serial.println(WiFi.localIP());

    showOnLcd("WiFi Connected", WiFi.localIP().toString());
  }
  else {
    Serial.println("Failed to connect.");

    showOnLcd("WiFi Failed", WIFI_SSID);
  }

  delay(2000);
}

void reconnectWiFiIfNeeded() {
  static unsigned long lastCheck = 0;

  if (millis() - lastCheck < WIFI_RECHECK_MS) return;
  lastCheck = millis();

  if (WiFi.status() == WL_CONNECTED) return;

  connectToWiFi();
  promptForCode();  // connectToWiFi() took over the screen
}


// --------------------------------------------------------------- Keypad

void appendDigit(char digit) {
  if (inputCode.length() >= CODE_LENGTH) return;

  inputCode += digit;

  lcd.setCursor(inputCode.length() - 1, 1);
  lcd.print('*');
}

void deleteLastDigit() {
  if (inputCode.length() == 0) return;

  inputCode.remove(inputCode.length() - 1);

  lcd.setCursor(inputCode.length(), 1);
  lcd.print(' ');
  lcd.setCursor(inputCode.length(), 1);
}

// The code is only known here while its booking is running, so a right code
// typed before the booking starts reads as wrong too.
void submitCode()
{
  if (inputCode.length() != CODE_LENGTH) {
    showOnLcd("Enter 6 Digits", "");
    delay(1500);
    promptForCode();
    return;
  }

  LedChannel* led = findLedByCode(inputCode);

  if (led == nullptr) {
    showOnLcd("Wrong Code", "or not your time");
    Serial.println("keypad: wrong code");
    delay(2000);
    promptForCode();
    return;
  }

  led->isUnlocked = true;
  setLed(*led, true);
  Serial.printf("keypad: code accepted, %s switched on\n", led->name);

  showOnLcd("Access Granted", String("Charging: ") + led->name);
  delay(2000);
  promptForCode();
}

void handleKeypad() {
  char pressedKey = keypad.getKey();

  if (pressedKey == NO_KEY) return;

  if (pressedKey >= '0' && pressedKey <= '9') appendDigit(pressedKey);
  else if (pressedKey == KEY_BACKSPACE)       deleteLastDigit();
  else if (pressedKey == KEY_CLEAR)           promptForCode();
  else if (pressedKey == KEY_SUBMIT)          submitCode();
}


// ---------------------------------------------------------- setup and loop

void setup() {
  Serial.begin(115200);
  lcd.begin(16, 2);

  for (int i = 0; i < LED_COUNT; i++) {
    pinMode(leds[i].pin, OUTPUT);
    pinMode(leds[i].chargingPin, INPUT);   // 34/35/36 are input only
    setLed(leds[i], false);
  }

  connectToWiFi();

  registerRoutes();
  server.begin();
  promptForCode();
}

void loop() {
  server.handleClient();
  handleKeypad();
  updateChargingStates();
  reconnectWiFiIfNeeded();
}
