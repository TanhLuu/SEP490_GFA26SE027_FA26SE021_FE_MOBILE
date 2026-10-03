# BizConnect Mobile Frontend — Documentation Index

This directory contains the canonical governance documentation for the
BizConnect Mobile Frontend repository (`SEP490_GFA26SE027_FA26SE021_FE_MOBILE`).
Each document has a single, clearly defined ownership scope.

> **AI Agents and Contributors:** Before modifying any source code, read
> [AGENTS.md](../AGENTS.md) at the repository root. It defines the mandatory
> reading order and implementation workflow.

---

## Canonical Documents

| Document | Ownership |
|----------|-----------|
| [FRONTEND-ARCHITECTURE.md](FRONTEND-ARCHITECTURE.md) | Mobile code organization, folder responsibilities (`lib/`), BLoC architecture, dependency direction, simple vs complex feature structure |
| [ROLE-PERMISSION-MATRIX.md](ROLE-PERMISSION-MATRIX.md) | Mobile actor boundary (`BUSINESS_OWNER` only), system role context, permission philosophy |
| [API-CONVENTIONS.md](API-CONVENTIONS.md) | Backend communication conventions, API Gateway rule, DTO/contract handling, error mapping |
| [AUTH-FLOW.md](AUTH-FLOW.md) | Mobile authentication and session workflow, secure token storage, token refresh, route protection |
| [DESIGN-SYSTEM.md](DESIGN-SYSTEM.md) | Visual language, mobile theme tokens, color palette, typography, spacing, touch targets |
| [UI-UX-GUIDELINES.md](UI-UX-GUIDELINES.md) | Mobile interface behavior, cards, lists, bottom sheets, loading/empty/error states, copy guidelines |
| [FRONTEND-CODING-CONVENTIONS.md](FRONTEND-CODING-CONVENTIONS.md) | Dart naming conventions, BLoC patterns, widget rules, dependency governance, testing |

---

## Document Governance Rules

### One Subject, One Document

Each topic has exactly one canonical owner. When you need to add or change a
rule, locate the document that owns that subject and update it there.

**Do not** duplicate a rule across multiple documents. A short cross-reference
with a link is sufficient.

### Conflict Resolution

When documents appear to conflict:

1. Identify which document is the canonical owner of the conflicting rule.
2. Fix or clarify the rule in the canonical owner document.
3. Update any cross-references in other documents if needed.
4. Do **not** create a new document (e.g., `ARCHITECTURE-V2.md`) to override an existing one.

### Forbidden Document Names

Do not create:

- `ARCHITECTURE-V2.md`
- `DESIGN-SYSTEM-FINAL.md`
- `NOTES.md`
- `TEMP.md`
- `NEW-CONVENTIONS.md`
- `SUMMARY.md`

One subject = one canonical document.

---

## Repository Areas

| Area | Purpose |
|------|---------|
| `lib/` | Mobile application source (app, core, features) |
| `test/` | Mobile test suites (core, features, helpers) |
| `contracts/openapi/` | Backend OpenAPI/service contracts. Inspect before implementing any API integration. |
| `docs/` | This documentation directory |
| `scripts/` | Repository helper scripts |

---

*For the mandatory AI workflow, see [AGENTS.md](../AGENTS.md).*
