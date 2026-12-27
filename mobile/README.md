# VoltHub app

The Flutter app for EV drivers, station owners and admins. One app, with the screens chosen
by the signed-in account's role.

## Run it

Start the [API](../backend) first, then:

```bash
flutter pub get
flutter run
```

| Running on | Address used for the API |
| --- | --- |
| Web, Windows | `http://localhost:5285` |
| Android emulator | `http://10.0.2.2:5285` |
| Real phone | Found automatically on the Wi-Fi |

To give a real phone an address to try first:

```bash
flutter run --release --dart-define=API_URL=http://<your-pc-address>:5285
```

If the phone cannot reach the API, check that port 5285 is allowed through the computer's firewall.

## Layout

```
lib/
  core/       API client, models, wallet store, location, formatting
  features/   one folder per area: auth, map, station, booking, charging, wallet, ...
  theme/      colours, light and dark themes
  widgets/    widgets shared between features
test/         unit and widget tests
```

[`FLUTTER_CODE_REFERENCE.md`](FLUTTER_CODE_REFERENCE.md) describes every page, model and widget (in Arabic).

## Test

```bash
flutter analyze
flutter test
```
