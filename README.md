# Protocall: A Data-Driven Mobile Application for Campus Event Logistics and Operational Risk Assessment

ProtoCall (Protocol + Call/Decision) is a mobile-first decision support application for campus event logistics and operational risk assessment. Built with Flutter, it converts raw weather data from the Open-Meteo API into clear safety recommendations for outdoor campus activities.

## What it is

Protocall is a data-driven tracker that helps student coordinators, campus facility managers, and event support teams decide whether a planned open-air activity is safe to run. Instead of showing only temperatures or rain probabilities, it uses deterministic business rules to label each day as:

- **Go** — conditions are safe for outdoor setup
- **Monitor** — conditions are marginal and need preparation or backup plans
- **No-Go** — conditions are unsafe and likely require cancellation or relocation

## The problem it solves

In the Philippine campus setting, especially at Batangas State University and the National Engineering University - Lipa Campus, student organizations and event teams frequently use open grounds for outdoor activities. Standard weather apps only show broad forecasts for the city or region, leaving event planners guessing whether conditions are safe for tents, booths, banners, or outdoor equipment.

ProtoCall fills this gap by translating local weather into operational risk guidance for campus stakeholders. It applies specific thresholds for wind, rain, and thunderstorm risk so that student organizations, colleges, departments, and volunteer event crews can make a clear decision: whether to go ahead, monitor conditions, or move an event. Because the app also supports live GPS location through the Locate Me feature, it is useful both for campus open areas and for off-campus event sites anywhere the team travels.

### Target users

- Student organizations running open-air programs
- College and department event planners
- Campus logistics and facilities teams
- Volunteer crews managing field setups
- Users organizing off-campus outdoor events who need on-site safety guidance

## Technical summary

The app uses a clean three-tier architecture:

1. **Service** (`lib/services/api_service.dart`)
   - Connects to the Open-Meteo API
   - Requests daily weather arrays for wind speed, precipitation, temperature, and weather codes
   - Handles network timeouts, exceptions, and retry logic

2. **Model** (`lib/models/weather_model.dart`)
   - Deserializes JSON payloads into Dart objects
   - Converts parallel `daily` arrays into a structured forecast list
   - Computes the operational status (`Go`, `Monitor`, `No-Go`) using deterministic rules

3. **Screen** (`lib/screens/weather_screen.dart`)
   - Builds a reactive UI with distinct states: loading, success, empty, and error
   - Displays a multi-day list of forecasts
   - Shows color-coded status badges for rapid decision making
   - Supports refreshing data and switching between campus baseline and live GPS location

## Components

- `lib/main.dart`
  - App entry point
  - Configures the initial screen and theme

- `lib/services/api_service.dart`
  - HTTP service layer for Open-Meteo API calls
  - Contains default campus coordinates and dynamic location support

- `lib/models/weather_model.dart`
  - Forecast data classes and serialization logic
  - Decision engine for `Go` / `Monitor` / `No-Go`

- `lib/screens/weather_screen.dart`
  - Main UI screen and state handling
  - Error layout, loading indicator, refresh control, and location button

- `test/weather_model_test.dart`
  - Unit tests for JSON parsing
  - Validation of business rule outcomes for forecast statuses

## File structure

Root of the Flutter app:

- `lib/`
  - `main.dart`
  - `models/`
    - `weather_model.dart`
  - `services/`
    - `api_service.dart`
  - `screens/`
    - `weather_screen.dart`
- `test/`
  - `weather_model_test.dart`
- `android/`, `ios/`, `linux/`, `macos/`, `web/`
  - Flutter platform folders for app builds
- `pubspec.yaml`
  - Project metadata and dependencies

## How to run

1. Install Flutter if you have not already.
2. Open the project folder in your terminal.
3. Ensure dependencies are installed:

```bash
flutter pub get
```

4. If the app uses location features, add required permissions:

- Android: update `android/app/src/main/AndroidManifest.xml`
  with:

```xml
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/>
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"/>
```

- iOS: update `ios/Runner/Info.plist` with:

```xml
<key>NSLocationWhenInUseUsageDescription</key>
<string>Protocall uses your location to check weather risk for off-campus events.</string>
```

5. Run the app:

```bash
flutter run
```

## Dependencies

The project depends on:

- `http` — for network requests to Open-Meteo
- `geolocator` — for optional GPS-based live location

If needed, install them with:

```bash
flutter pub add http
flutter pub add geolocator
flutter pub get
```

## Notes

- Default coordinates are set for a campus open-field location.
- The `Locate Me` button switches the forecast source to the device's current GPS location.
- The app is designed to prevent crashes on network failures and display a retry-capable error state.
