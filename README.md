# pcb_app

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

---

# PCB LLC App (extended)

This workspace contains an LLC resonant calculator Flutter app with sweep,
magnetics calculations, Q-factor computations, and CSV export.

Quick commands:

```bash
flutter analyze
flutter test
flutter run -d windows
flutter run -d chrome
flutter run -d edge
flutter build web
```

Web notes:
- Browser downloads are supported for CSV and XLSX exports.
- Use Chrome/Edge for local web preview via `flutter run`.

Key files:

- `lib/main.dart` — main UI and calculator logic
- `lib/llc_utils.dart` — utility helpers (unit-tested)
- `test/llc_utils_test.dart` — unit tests for helper functions

CSV and Excel export:
- Copies to clipboard or writes `llc_extended_report.csv` into the workspace root.
- Saves extended report as `llc_extended_report.xlsx` into the workspace root using the XLSX export button.

## Local web hosting & sharing (recommended)

1. Build the web app:

```bash
flutter build web
```

2. Serve the web build on your LAN (Python example):

```bash
python -m http.server 8001 --bind 0.0.0.0 -d build/web
```

3. On another device in the same network open:

```
http://<your-local-ip>:8001/
```

Optional helper: `serve_web.ps1` (PowerShell) will check for Flutter and build+serve automatically.

## Running tests

Run tests locally with Flutter (this environment requires the Flutter SDK):

```bash
flutter test
```

If you see failures, open the failing test file under `test/` to inspect expected vs actual behavior.

## Troubleshooting

- If `flutter` is not found, install the Flutter SDK and add it to your PATH: https://docs.flutter.dev/get-started/install
- For public sharing, use a tunneling service such as `ngrok` after serving locally:

```bash
ngrok http 8001
```

If you'd like, I can add a GitHub Actions workflow to automatically build and publish the web build to GitHub Pages.

## Continuous integration (GitHub Actions)

A CI workflow is included at `.github/workflows/flutter_ci.yml`. On push or pull request to `main` (or `master`) it will:

- Checkout the code
- Install Flutter (stable)
- Run `flutter pub get`
- Run `flutter analyze`
- Run `flutter test` (with coverage)
- Build the web app (`flutter build web`)
- Upload `build/web` as a workflow artifact

To enable automatic publishing (e.g., to GitHub Pages), I can add an extra job that commits the `build/web` output to the `gh-pages` branch or use the `peaceiris/actions-gh-pages` action — tell me if you'd like that configured.

