# VoltHub charging board

ESP32 sketch for the station: a driver types their booking code on the keypad, and the bay
that code belongs to switches on. One LED stands for each bay.

## Wiring

| Part | ESP32 pins |
| --- | --- |
| LCD 16x2 (RS, E, D4, D5, D6, D7) | 19, 23, 18, 17, 16, 15 |
| Keypad rows 1-4 | 13, 14, 27, 26 |
| Keypad columns 1-4 | 25, 33, 32, 4 |
| Bay 1, 2, 3 output | 2, 22, 21 |
| Bay 1, 2, 3 charging sense | 34, 36, 35 |

A bay counts as charging when its sense pin reads more than 1 V.

## Upload

1. In the Arduino IDE, install the **esp32** boards package and the **Keypad** and **LiquidCrystal** libraries.
2. Copy `VoltHubArduino/secrets.example.h` to `VoltHubArduino/secrets.h` and set your Wi-Fi name and password. Git ignores that file.
3. Choose the board **ESP32 Dev Module** and its COM port, then upload.

The board shows its address on the LCD. It takes `.200` on the network it joins, or the last
address on a small network such as an iPhone hotspot. The API works out the same address.

## Link the board to a station

The API ties the board to the station named **Arduino Demo**. On a new database, add a station
with that name and three bays from a Station Owner account, approve it as the admin, then
restart the API. Bays 1 to 3 are linked in order.

## Keypad

`#` submits the code, `C` clears it and `D` deletes the last digit.

## HTTP endpoints

| Method | Path | Purpose |
| --- | --- | --- |
| POST | `/codes` | Set the running booking's code for each bay |
| GET | `/codes` | Which bays have a code (never the code itself) |
| POST | `/led` | Switch a bay on or off; on needs its code typed first |
| GET | `/status` | On/off state of every bay |
| GET | `/Bay%201/status` | On/off state of one bay |
| GET | `/notifications` | Charging state of every bay |
