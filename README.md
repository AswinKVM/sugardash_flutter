# SugarDash (Flutter)

A glucose dashboard app inspired by the SugarDash / Libre display style:
big current reading with trend arrow, a 12-hour sparkline, and
low/average/target stats — pulled live from your LibreLinkUp account.

## Setup

1. Install Flutter if you haven't already: https://docs.flutter.dev/get-started/install
2. Unzip/copy this folder, then from inside it run:
   ```
   flutter pub get
   ```
3. Run on a connected device/emulator:
   ```
   flutter run
   ```

## How it works

- `lib/services/libre_link_service.dart` talks directly to the same
  LibreLinkUp API the official app uses (`api-<region>.libreview.io`):
  login → connections → graph. No Python backend required.
- On first launch you'll see a login screen — enter your LibreLinkUp
  email/password and pick your region (matches the `APIUrl` region you
  used in the Python script, e.g. AP for Asia-Pacific).
- Only your session token is used going forward; your password is
  never stored on the device. Your email is cached (via
  `flutter_secure_storage`) just to pre-fill the login form next time.
- The dashboard polls for new data every 60 seconds and pull-to-refresh
  also works.

## Notes / things you may want to tweak

- **Colors/branding**: the purple gradient, corner radius, and font
  sizes in `dashboard_screen.dart` are easy to adjust to taste.
- **Target range**: pulled from your Libre account's alarm settings
  (`targetLow` / `targetHigh`); defaults to 70–180 mg/dL if your
  account has no custom alarm rules configured.
- **mmol/L**: this build assumes mg/dL (matches your original Python
  script). If your account is set to mmol/L, the raw `Value` field
  from Libre is still mg/dL under the hood — you'd multiply by
  0.0555 wherever you display it if you want mmol/L instead.
- **Multiple connections**: currently shows the first connected
  patient. If your account is linked to more than one person's sensor,
  you'll want a picker — happy to add that if needed.
- Requires the `crypto`, `http`, `intl`, `fl_chart`, and
  `flutter_secure_storage` packages, all declared in `pubspec.yaml`.
