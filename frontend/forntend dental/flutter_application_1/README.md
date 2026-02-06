# flutter_application_1

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Lab: Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Cookbook: Useful Flutter samples](https://docs.flutter.dev/cookbook)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

---

## Dental Management System — Frontend

This project is a Flutter mobile frontend scaffold for a Dental Management System that connects to a Node.js RESTful API.

### Added packages
- flutter_riverpod
- dio
- flutter_secure_storage
- intl
- flutter_svg

### Quick start
1. Set the backend base URL in `lib/core/api_client.dart` or use environment config.
2. Run `flutter pub get` to fetch packages.
3. Start the app: `flutter run -d emulator-5554` (or a connected device).

### Notes
- The scaffold includes authentication state management (JWT) with secure storage, centralized API client, and sample screens to extend for Patients, Appointments, Dentists, and Treatments.
- Do not hardcode secrets in source code. Use environment variables or config files excluded from version control.

For more architectural details see `docs/ARCHITECTURE.md`.


### Environment-based API setup (recommended)
Use `API_BASE_URL` so we can switch environments without touching source code.

Examples:
- Web: `flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:5000/api`
- Android emulator: `flutter run -d emulator-5554 --dart-define=API_BASE_URL=http://10.0.2.2:5000/api`

VS Code users can run the predefined launch configs in `.vscode/launch.json`.
