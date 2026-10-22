# BizConnect Mobile Frontend

AI-Powered Multi-Tenant Platform for Smart Management, Communication, and B2B
Trade Promotion in Enterprise Associations in Ho Chi Minh City.

---

## Planned Technology Stack

- Flutter
- Dart
- BLoC (via future `flutter_bloc`)

## Product Actors Supported

- `BUSINESS_OWNER` only

The BizConnect Mobile application is purpose-built exclusively for Business Owners.
Administrative functions (`SUPER_ADMIN`, `ASSOCIATION_ADMIN`, Association Custom Staff)
are hosted exclusively on the Web platform.

## Repository Structure

| Directory | Purpose |
|-----------|---------|
| `lib/` | Mobile application source (app, core, features) |
| `test/` | Mobile test suites (core, features, helpers) |
| `contracts/` | Backend API contract location (`openapi/`) |
| `docs/` | Mobile frontend governance documentation |
| `scripts/` | Repository helper scripts |

## Current State

**Initialized (Flutter + Dart + BLoC; Android). Identity & Access phase 1 implemented.**

Only authentication/account foundations exist; no other business feature is implemented yet.
See [docs/AUTH-FLOW.md §6](docs/AUTH-FLOW.md) for the IAM integration and configuration.

```bash
flutter pub get
flutter analyze
flutter test
# The API Gateway origin is required at build time (no host is hard-coded):
flutter run --dart-define=API_GATEWAY_URL=http://10.0.2.2:5001   # Android emulator → local Gateway

# Build Release APK (requires android/key.properties for production signing):
flutter build apk --release --dart-define=API_GATEWAY_URL=https://api.bizconnect.vn
```

---

## AI and Contributor Start Here

> **Before modifying any Mobile source code, read:**
>
> **[AGENTS.md](AGENTS.md)**
>
> `AGENTS.md` defines the mandatory implementation workflow, required
> reading order, and before/after coding checklists that all agents and
> contributors must follow.

Do not begin any implementation task without reading `AGENTS.md` first.
