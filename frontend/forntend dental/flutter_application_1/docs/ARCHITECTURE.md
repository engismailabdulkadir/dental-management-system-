# Dental Management System — Frontend Architecture

## 🎯 Overview
A Flutter mobile app (Android-focused) designed to connect to an existing Node.js REST API. The codebase follows Clean Architecture principles with a clear separation of concerns to make the project easy to explain and defend in a viva.

---

## 📁 Proposed Folder Structure

- lib/
  - core/         🔧 (API client, global config)
  - models/       💡 (data models: User, Patient, Appointment, Dentist, Treatment)
  - services/     🔗 (network-layer wrappers per entity)
  - providers/    🧭 (Riverpod StateNotifiers / Providers)
  - screens/      📱 (UI pages - Login, Register, Dashboard, CRUD screens)
  - widgets/      ♻️ (reusable widgets: loading, empty, form fields)
  - utils/        🛠 (validators, formatters, constants)
  - main.dart

---

## 🧭 State Management
- Using **Riverpod** for testable, composable state.
- Key state responsibilities:
  - Authentication state & role
  - Entity lists & detail state
  - Loading & error states

---

## 🔌 API Layer
- Centralized `ApiClient` (Dio) with interceptors to attach JWT and handle 401 responses.
- One service per resource (patients, appointments, dentists, treatments).
- Proper HTTP methods used: GET, POST, PUT/PATCH, DELETE.
- API errors mapped to user-friendly messages.

---

## 🔐 Auth Flow
- Login / Register screens with client-side validation.
- JWT stored securely using `flutter_secure_storage`.
- Token automatically attached via interceptor.
- Session expiration handled by 401 interceptor and AuthProvider.
- Role-based UI: Admin vs Staff/Patient (conditional rendering & navigation guards).

---

## ✅ Screens & UX
- Splash Screen (initial auth check)
- Login / Registration
- Dashboard (summary cards)
- Patients (list, details, add, edit, delete)
- Appointments (calendar/list, add, edit, cancel)
- Dentists / Staff (list + admin CRUD)
- Treatments (list + CRUD)
- Common UI: Loading, Empty States, Error states, Confirm dialogs

---

## ✅ Validation & Error Handling
- Form validators for all inputs.
- Display API validation errors close to form fields.
- Network error screens and snackbars for transient errors.

---

## 🔒 Security Considerations
- JWT stored in secure storage; not in plaintext shared preferences.
- Protected screens are guarded at route/time-of-display using auth state.
- Roles enforced at UI and API consumption layer (server must also enforce).

---

## 📦 Developer Notes
- Set backend `baseUrl` in `ApiClient` (environment or .env recommended; do not hardcode secrets).
- Use limited sample data for demo and use proper pagination for lists.

---

## ✅ Next steps / Implementation checklist
1. Wire up backend base URL & test `/auth/login` flow.
2. Implement Patient screens and connect to `PatientService`.
3. Implement Appointment calendar view (use `table_calendar` or custom UI).
4. Add CRUD screens for Dentists & Treatments; enforce admin-only operations in UI.
5. Add tests for providers and services.

---

For help implementing any specific screen or provider I can scaffold the full screen code and tests next. ✅