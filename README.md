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

**Structure and governance baseline only.**

The Flutter application has **NOT** yet been initialized or implemented from this baseline.
No Flutter, Dart, or BLoC source exists in this repository at this time.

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
