# BizConnect Mobile Frontend — Coding Conventions

| Attribute | Value |
|-----------|-------|
| **Coding standard** | FROZEN BASELINE |
| **Application source** | INITIALIZED |

> This document is the canonical owner of: Dart and Flutter coding standards,
> BLoC state-management rules, widget architecture, dependency governance,
> and testing conventions.
>
> For mobile folder responsibilities, see [FRONTEND-ARCHITECTURE.md](FRONTEND-ARCHITECTURE.md).
> For mobile theme tokens, see [DESIGN-SYSTEM.md](DESIGN-SYSTEM.md).

---

## 1. General Principles

- Write **clean, readable Dart code** following the official Dart style guide.
- Modules, use cases, and BLoCs should be **cohesive** with one clear responsibility.
- No secrets, tokens, or private credentials in source code.
- No direct microservice URLs hardcoded in mobile feature code.
- No arbitrary hex colors or hardcoded spacings. Use the design tokens in `lib/app/theme/`.
- No invented backend contracts. Always inspect `contracts/openapi/`.

---

## 2. Dart & Flutter Naming Conventions

| Artifact | Convention | Examples |
|----------|------------|---------|
| Class / Widget / Enum | PascalCase | `EventCard`, `MembershipStatus`, `AuthBloc` |
| File / Directory | snake_case | `event_card.dart`, `membership_status.dart` |
| Variable / Function / Method | lowerCamelCase | `fetchEvents()`, `isSubmitting`, `userProfile` |
| Constant (local) | lowerCamelCase | `const defaultPadding = 16.0;` |
| Constant (global/static) | lowerCamelCase or SCREAMING | `appTimeoutDuration`, `MAX_RETRIES` |

---

## 3. BLoC Architecture & Conventions

The BizConnect architectural decision is:

> **BLoC via `flutter_bloc`** is the standard state-management solution for Mobile.

### BLoC Placement: Strictly Feature-Local

- **Rule:** DO NOT create a global `lib/bloc/` dumping folder.
- BLoCs belong strictly in the presentation layer of the feature owning that state:
  `lib/features/<feature>/presentation/bloc/`

### BLoC Artifact Naming

| Artifact | Suffix / Pattern | Example |
|----------|------------------|---------|
| Bloc Class | `<Feature>Bloc` | `EventBloc` |
| Event Class | `<Feature>Event` / `<Action><Feature>Event` | `LoadEventsEvent`, `RegisterEventEvent` |
| State Class | `<Feature>State` / `<Feature><State>` | `EventInitial`, `EventLoading`, `EventLoaded`, `EventFailure` |

### BLoC Responsibility Boundaries

- **BLoC does NOT make raw HTTP calls.** BLoC invokes UseCases or Repository interfaces.
- **BLoC does NOT touch low-level storage.** It delegates persistence to repository abstractions.
- **Widgets do NOT own business or network logic.** Widgets dispatch events to BLoC and listen to state via `BlocBuilder` / `BlocConsumer`.
- **Domain layer is framework-independent.** Domain entities and repository interfaces must NEVER import `flutter_bloc` or Flutter widgets.

---

## 4. Flutter Widget Guidelines

- **Const Constructors:** Use `const` constructors wherever possible to optimize widget rebuilds.
- **Decompose Large Widgets:** Avoid monster `build()` methods exceeding 100 lines. Break complex screens into small, cohesive, private widget classes.
- **Widget Placement:**
  - Generic reusable widgets (buttons, inputs) → `lib/core/widgets/`
  - Feature-specific widgets (e.g., `EventListItem`) → `lib/features/<feature>/presentation/widgets/`

---

## 5. Dependency Governance

> **Do NOT introduce Riverpod, Provider, GetX, or MobX.**
>
> The team architecture decision is **BLoC** (via future `flutter_bloc`).
> Introducing competing state-management libraries for the same responsibility
> is strictly prohibited.

Before proposing any new dependency in `pubspec.yaml` (when initialized), verify:
1. Can the existing stack solve this cleanly without an extra package?
2. Is the package actively maintained and widely adopted by the Flutter community?
3. Does it duplicate an existing capability?
4. Does it introduce architecture coupling or version conflicts?
5. Is the dependency justified beyond a minor convenience?

### Current Technology Status

| Technology | Status |
|------------|--------|
| Flutter & Dart | INITIALIZED (Identity & Access phase 1) |
| `flutter_bloc` | INSTALLED |
| Network client (`Dio`) | INSTALLED |
| Secure storage (`flutter_secure_storage`) | INSTALLED |
| Routing (`go_router`) | INSTALLED |
| `bloc_test` (dev) | INSTALLED |

Check `pubspec.yaml` for the authoritative dependency list and versions.

---

## 6. Testing Conventions

- **Unit Tests (`test/core/`, `test/features/`):** Test UseCases, Models, and Repository implementations.
- **Bloc Tests:** Use `bloc_test` to test event-state transitions in isolation.
- **Widget Tests:** Verify UI behavior, error states, and user interaction flows.
- **No live API calls:** Automated tests must never contact live backend services; always use mocks and fakes.

---

## 7. Prohibited Practices

| Prohibited Action | Reason |
|-------------------|--------|
| Creating global `lib/bloc/` folder | BLoCs must be feature-local. |
| Introducing Riverpod / Provider | BLoC is the approved team standard. |
| Implementing admin screens on Mobile | Mobile is strictly for `BUSINESS_OWNER`. |
| Hardcoding microservice URLs | All communication goes through API Gateway. |
| Hardcoding custom role codes | Custom role codes are dynamic tenant data. |
| Guessing endpoint paths or DTOs | Always inspect real contracts in `contracts/openapi/`. |
