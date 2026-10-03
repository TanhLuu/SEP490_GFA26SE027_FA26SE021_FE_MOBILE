# BizConnect Mobile Frontend — Mandatory Agent Instructions

> **BEFORE MODIFYING ANY MOBILE FRONTEND CODE, READ AND FOLLOW THE CANONICAL
> FRONTEND DOCUMENTATION LISTED BELOW.**

This file is the mandatory AI/agent entry point for the BizConnect Mobile Frontend
repository. It defines the required workflow, reading order, and checklist that
every coding agent must follow before writing, editing, or deleting any source
code.

---

## Mandatory Reading Order

Read these documents **in full** before taking any implementation action:

| # | Document | Primary Responsibility |
|---|----------|------------------------|
| 1 | [docs/FRONTEND-ARCHITECTURE.md](docs/FRONTEND-ARCHITECTURE.md) | Code organization, folder responsibilities, dependency direction |
| 2 | [docs/ROLE-PERMISSION-MATRIX.md](docs/ROLE-PERMISSION-MATRIX.md) | Actor model, product surface boundaries, permission philosophy |
| 3 | [docs/API-CONVENTIONS.md](docs/API-CONVENTIONS.md) | Backend communication, API Gateway rule, contract handling |
| 4 | [docs/AUTH-FLOW.md](docs/AUTH-FLOW.md) | Client-side authentication and session workflow |
| 5 | [docs/DESIGN-SYSTEM.md](docs/DESIGN-SYSTEM.md) | Visual language, tokens, typography, color, spacing |
| 6 | [docs/UI-UX-GUIDELINES.md](docs/UI-UX-GUIDELINES.md) | Mobile interface behavior, touch interactions, copy guidelines |
| 7 | [docs/FRONTEND-CODING-CONVENTIONS.md](docs/FRONTEND-CODING-CONVENTIONS.md) | Dart/Flutter naming, BLoC conventions, widget rules, testing |

> **Do not skip this reading order.** The documents are interdependent.
> Rules in later documents reference principles defined in earlier ones.

---

## Required Agent Workflow

Every implementation task must follow this workflow. Executing a prompt
immediately without inspection is explicitly **prohibited**.

```
Understand request
       ↓
Read mandatory docs (above)
       ↓
Confirm Mobile repository target
       ↓
Verify BUSINESS_OWNER product scope
       ↓
Identify the business feature
       ↓
Inspect existing source code (lib/features/...)
       ↓
Inspect real API contract (contracts/openapi/ or integration doc)
       ↓
Inspect BLoC responsibility + state model
       ↓
Inspect Design System + Mobile UX rules
       ↓
Implement the smallest coherent change
       ↓
Format code (dart format)
       ↓
Analyze (flutter analyze / dart analyze)
       ↓
Test where applicable (flutter test)
       ↓
Report truthfully
```

**Prohibited shortcut:**

```
Prompt → immediately generate code   ← NEVER DO THIS
```

---

## Before Coding Checklist

Before writing or editing any source code, verify all items below:

- [ ] **Repository verification** — Are you working inside `SEP490_GFA26SE027_FA26SE021_FE_MOBILE`?
- [ ] **Product scope verification** — Is this feature strictly for `BUSINESS_OWNER`? (Mobile does NOT support `SUPER_ADMIN`, `ASSOCIATION_ADMIN`, or Staff administration).
- [ ] **Feature ownership** — Which business feature folder does this belong to? (e.g., `lib/features/event`, `lib/features/membership`)
- [ ] **Existing source** — Have you inspected the current file structure and any existing implementation in the target area?
- [ ] **Actual API contract** — Have you read the real backend contract from `contracts/openapi/` or a verified integration document? Do NOT guess endpoint paths or DTO shapes.
- [ ] **State management boundaries** — Does the feature-local BLoC manage state properly? No global dumping in `lib/bloc/`. No Riverpod or Provider.
- [ ] **Loading state** — Does the UI correctly handle the loading/pending state?
- [ ] **Empty state** — Does the UI correctly handle an empty result set?
- [ ] **Error state** — Does the UI differentiate validation, authorization, not-found, network, and server errors?
- [ ] **Secure storage boundaries** — Are tokens and sensitive data routed through `core/storage/` (secure storage), never hardcoded or stored in plaintext?
- [ ] **Mobile-native UX** — Are mobile-appropriate patterns used (cards, lists, bottom sheets)? No dense multi-column desktop tables.
- [ ] **Design system usage** — Are tokens, typography, spacing, and radius values from the design system used? Minimum touch target ≥ 44×44 logical px.
- [ ] **Unrelated files** — Have you confirmed you will NOT modify files unrelated to this task?

---

## After Coding Checklist

Before reporting completion, verify all items below:

- [ ] **Formatting** — Code is formatted according to Dart conventions (`dart format`).
- [ ] **Lint/analyze** — No new analyzer warnings or errors introduced (`flutter analyze`).
- [ ] **Build** — Build passes if the Flutter application is initialized.
- [ ] **Tests** — Relevant tests written or updated where applicable (`flutter test`).
- [ ] **No new warnings** — No new compiler, type, or lint warnings.
- [ ] **Documentation** — Documentation updated **only** if backend contract or architecture behavior actually changed.
- [ ] **No secrets** — No API keys, tokens, passwords, or connection strings in committed code.
- [ ] **No stage/commit/push** — Do not stage, commit, or push unless explicitly requested by the user.

---

## Conflict Resolution Rule

> **If documentation, implementation, and backend contract appear
> inconsistent — DO NOT silently invent a compromise.**
>
> **Report the conflict clearly and wait for instruction.**

Examples of conflicts that must be reported:

- An instruction asks you to add screens for `SUPER_ADMIN`, `ASSOCIATION_ADMIN`, or Staff management on Mobile. (Mobile is strictly `BUSINESS_OWNER`).
- An instruction asks you to introduce Riverpod or Provider. (The architecture baseline decision is BLoC via `flutter_bloc`).
- The canonical docs describe a behavior, but existing source does something different.
- The `contracts/openapi/` directory is missing a required service contract.

---

## Key Mobile Project Rules (Summary)

These rules are documented in full in the canonical documents above. This is a
quick-reference summary only — always read the full document for details.

### Architecture
- **Feature-first** architecture. Business logic is organized by business domain under `lib/features/`.
- **Selective Clean Architecture** — only introduce data/domain/presentation layers where actual complexity justifies it.
- **BLoC State Management** — BLoC is the chosen pattern. BLoCs belong in `lib/features/<feature>/presentation/bloc/`. There is **NO global `lib/bloc` folder**.
- Do NOT combine BLoC with Riverpod or Provider.
- Structure roots directly under `lib/` (e.g. `lib/app/`, `lib/core/`, `lib/features/`).

### Roles and Product Scope
- **Mobile supports `BUSINESS_OWNER` ONLY.**
- Mobile MUST NOT contain product surfaces for `SUPER_ADMIN`, `ASSOCIATION_ADMIN`, Association Custom Staff, platform administration, staff management, or tenant SMTP.
- Exactly **three SYSTEM roles** exist in BizConnect (`SUPER_ADMIN`, `ASSOCIATION_ADMIN`, `BUSINESS_OWNER`).
- **One account = at most one active role globally.** No multi-role switcher.

### API
- All API calls go through the **API Gateway**. Do not hard-code direct microservice URLs.
- Before integrating any API, **inspect the real backend contract**. If the contract does not exist in `contracts/openapi/`, **stop and report**.
- Do not invent endpoint paths, DTO property names, or pagination structures.

### Security
- Frontend permission checks serve UX purposes only.
- **Backend authorization is the true security boundary.** Never claim security based on a hidden widget.

### Design
- Use BizConnect design tokens. Do not hard-code hex values or arbitrary spacing in widgets.
- One BizConnect visual identity across Web and Mobile.
- Interactive touch targets must be at least 44×44 logical pixels.

---

## Document Ownership Reference

| Document | Owns |
|----------|------|
| [FRONTEND-ARCHITECTURE.md](docs/FRONTEND-ARCHITECTURE.md) | Code organization, folder responsibilities, dependency direction |
| [ROLE-PERMISSION-MATRIX.md](docs/ROLE-PERMISSION-MATRIX.md) | Actor model, product surface boundaries, permission philosophy |
| [API-CONVENTIONS.md](docs/API-CONVENTIONS.md) | Backend communication, DTO handling, error mapping |
| [AUTH-FLOW.md](docs/AUTH-FLOW.md) | Client-side auth/session workflow |
| [DESIGN-SYSTEM.md](docs/DESIGN-SYSTEM.md) | Visual language, tokens, color, typography, spacing |
| [UI-UX-GUIDELINES.md](docs/UI-UX-GUIDELINES.md) | Interface behavior, interaction, copy guidelines |
| [FRONTEND-CODING-CONVENTIONS.md](docs/FRONTEND-CODING-CONVENTIONS.md) | Dart naming, BLoC rules, widget guidelines, testing |
| **AGENTS.md** (this file) | AI workflow, mandatory reading process |

When rules appear to conflict between documents, fix the rule in the
**canonical owner document**. Do not duplicate or override it elsewhere.

---

*See [docs/README.md](docs/README.md) for the full documentation index.*
