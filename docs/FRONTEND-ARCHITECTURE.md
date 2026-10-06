# BizConnect Mobile Frontend — Architecture

| Attribute | Value |
|-----------|-------|
| **Architecture status** | FROZEN BASELINE |
| **Runtime implementation status** | NOT YET INITIALIZED |

> This document is the canonical owner of: Mobile code organization, folder
> responsibilities (`lib/`), BLoC architecture, dependency direction, simple vs
> complex feature structure, and architecture evolution policy.
>
> For product actor boundaries, see [ROLE-PERMISSION-MATRIX.md](ROLE-PERMISSION-MATRIX.md).
> For network and API communication, see [API-CONVENTIONS.md](API-CONVENTIONS.md).

---

## 1. Repository Overview

BizConnect Mobile Frontend is a dedicated repository (`SEP490_GFA26SE027_FA26SE021_FE_MOBILE`)
housing the Flutter application for the BizConnect platform.

| Application | Technology (Planned) | Status |
|-------------|----------------------|--------|
| Mobile Application | Flutter + Dart + BLoC (`flutter_bloc`) | **NOT YET INITIALIZED** |

The Mobile application is completely independent of the Web application.
The repository root itself is the Flutter application root — there is no `mobile/`
wrapper directory.

### Product Scope: `BUSINESS_OWNER` Only

The Mobile product serves **`BUSINESS_OWNER` ONLY**. Administrative roles
(`SUPER_ADMIN`, `ASSOCIATION_ADMIN`, Association Custom Staff) are strictly
hosted on the Web application.

---

## 2. Architectural Approach

### Feature-First Architecture + Selective Clean Architecture

BizConnect Mobile Frontend uses **feature-first architecture** as the primary
organizing principle, combined with **selective Clean Architecture** applied
only where feature complexity genuinely justifies it.

```
Feature-first (lib/features/)
+
Selective Clean Architecture (data / domain / presentation)
+
BLoC state management (feature-local)
+
Centralized technical infrastructure (lib/core/)
+
Backend-authoritative security
```

> **Clean Architecture is a tool, not a folder-count objective.**
>
> Do not create empty architecture layers (`data/`, `domain/`, `presentation/`)
> simply to make the project look more architectural. Simple features may
> remain flat. Complex features may later introduce layers when justified.

---

## 3. Mobile Repository Structure

```
SEP490_GFA26SE027_FA26SE021_FE_MOBILE/
│
├── AGENTS.md                  ← Mandatory AI/agent entry point
├── README.md                  ← Mobile repository overview
├── .gitignore
│
├── lib/                       ← Flutter application source root
│   ├── app/                   ← Bootstrap, routing, theme, app config
│   │   ├── router/
│   │   ├── theme/
│   │   └── config/
│   │
│   ├── core/                  ← Application-wide technical infrastructure
│   │   ├── network/           ← HTTP client (Dio planned), interceptors
│   │   ├── auth/              ← Session management & auth state
│   │   ├── storage/           ← Secure storage & persistence abstractions
│   │   ├── error/             ← Mobile error types & failure mapping
│   │   ├── constants/         ← App-wide constants
│   │   ├── utils/             ← Helper utilities
│   │   └── widgets/           ← Generic reusable widgets (no domain logic)
│   │
│   └── features/              ← Business features for BUSINESS_OWNER
│       ├── auth/              ← Business Owner login, session, profile
│       ├── welcome/           ← Signed-out welcome screen (single page, no carousel)
│       ├── account/           ← Personal account settings & security
│       ├── company/           ← Company profile & business details
│       ├── membership/        ← Association membership status & dues
│       ├── event/             ← Event discovery, registration, check-in
│       ├── networking/        ← B2B connections & member directory
│       ├── payment/           ← Membership & event payment tracking
│       └── notification/      ← Mobile push notifications center
│
├── test/                      ← Mobile test suites
│   ├── core/
│   ├── features/
│   └── helpers/
│
├── contracts/
│   └── openapi/               ← Backend API contracts (inspect before integrating)
│
├── docs/                      ← Canonical governance documentation
└── scripts/                   ← Repository helper scripts
```

---

## 4. Folder Responsibilities

### `lib/app/`

Application bootstrap, navigation setup, theme configuration, and app-wide constants.

- **router/** — Route definitions (e.g., GoRouter when initialized) and authentication guards.
- **theme/** — Design token implementation (`app_colors.dart`, `app_typography.dart`, `app_spacing.dart`, `app_radius.dart`, `app_theme.dart`).
- **config/** — Environment configuration (API Gateway URL, flavor configs).

### `lib/core/`

Application-wide **technical infrastructure**. These are platform-level concerns, not business features.

| Subfolder | Responsibility |
|-----------|----------------|
| `network/` | HTTP client configuration, gateway URL handling, Bearer token interceptor |
| `auth/` | Session state, token refresh coordinator |
| `storage/` | Secure storage abstraction (`flutter_secure_storage` planned) and local persistence |
| `error/` | Failure and exception classes, error normalization |
| `constants/` | App-wide timing, key constants |
| `utils/` | Formatting, validation, date helpers |
| `widgets/` | Generic reusable widgets (buttons, inputs, cards) with ZERO domain logic |

> `core/` must NOT become a business-logic dumping ground. Feature-specific rules belong strictly inside `features/`.

### `lib/features/`

Business domain features for `BUSINESS_OWNER`. Each folder represents a cohesive business area.

---

## 5. BLoC State Management Architecture

The BizConnect team architecture decision is:

> **BLoC via `flutter_bloc`** is the standard state-management pattern.
>
> Do NOT combine BLoC with Riverpod or Provider for the same responsibility.

### BLoC Placement: Feature-Local

**Rule: DO NOT create a global `lib/bloc/` dumping folder.**

BLoCs belong to the **presentation layer of the feature** that owns that state.

When a feature becomes complex, its structure may look like:

```
lib/features/event/
├── data/
│   ├── datasources/
│   ├── models/
│   └── repositories/
│
├── domain/
│   ├── entities/
│   ├── repositories/
│   └── usecases/
│
└── presentation/
    ├── bloc/
    │   ├── event_bloc.dart
    │   ├── event_event.dart
    │   └── event_state.dart
    ├── pages/
    └── widgets/
```

*(Note: These subfolders are NOT created now. They will be added as features are developed.)*

---

## 6. Mobile Dependency Direction

For complex features applying Clean Architecture:

```
presentation (pages, widgets, bloc)
          ↓
       domain (entities, usecases, repository interfaces)
```

```
       data (datasources, models, repository implementations)
          ↓
       domain
```

**Mobile domain layer rules:**

The domain layer must NOT depend on:
- Flutter Widgets (`package:flutter`)
- BLoC implementation (`flutter_bloc`)
- HTTP client library (e.g., `Dio`)
- Secure storage or local database
- Firebase or device plugins (camera, location)

Domain contains pure Dart entities, repository interfaces, and use cases.

### Data Flow Example

```
Page (UI)
  ↓ triggers
Event dispatched to Bloc
  ↓ executes
UseCase
  ↓ calls
Repository interface (Domain)
  ↓ implemented by
Repository implementation (Data)
  ↓ calls
Remote Datasource / Local Datasource
  ↓ performs
API Gateway HTTP call / Secure storage read
```

---

## 7. Role and Product Scope

BizConnect Mobile is strictly designed for **`BUSINESS_OWNER`**.

Mobile must NOT contain product surfaces, navigation, or features for:
- `SUPER_ADMIN`
- `ASSOCIATION_ADMIN`
- Association Custom Staff administration
- Platform administration
- Role definition or staff management
- Platform SMTP configuration

See [ROLE-PERMISSION-MATRIX.md](ROLE-PERMISSION-MATRIX.md) for full actor boundary details.

---

## 8. `contracts/openapi/`

Backend OpenAPI specifications are placed here. Before implementing any mobile API call, inspect the contract. If missing, stop and report the missing dependency.

---

## 9. Test Placement

| Test Type | Location |
|-----------|----------|
| Core infrastructure tests | `test/core/` |
| Feature BLoC / usecase / widget tests | `test/features/` |
| Test helpers, fakes, mocks | `test/helpers/` |

Automated mobile tests must NOT call the live production backend.

---

## 10. Architecture Evolution Policy

This baseline is frozen. Any change to state management (e.g., introducing a new library), clean architecture guidelines, or directory structure must be explicitly approved and documented in this canonical document before implementation.
