# BizConnect Mobile Frontend — Role and Permission Matrix

| Attribute | Value |
|-----------|-------|
| **Product actor baseline** | FROZEN |
| **Frontend IAM integration status** | NOT YET IMPLEMENTED |

> This document is the canonical owner of: Mobile actor boundary (`BUSINESS_OWNER` only),
> SYSTEM vs CUSTOM role context, and mobile permission philosophy.
>
> For mobile auth flow, see [AUTH-FLOW.md](AUTH-FLOW.md).
> For mobile architecture, see [FRONTEND-ARCHITECTURE.md](FRONTEND-ARCHITECTURE.md).

---

## 1. Mobile Product Scope: `BUSINESS_OWNER` Only

The BizConnect Mobile application is purpose-built exclusively for **`BUSINESS_OWNER`**.

| Actor Group | Supported on Mobile | Product Surface / Reason |
|-------------|---------------------|--------------------------|
| `BUSINESS_OWNER` | ✅ **YES** | Primary target of the Mobile application. |
| `SUPER_ADMIN` | ❌ **NO** | Outside Mobile scope. Managed via Web platform. |
| `ASSOCIATION_ADMIN` | ❌ **NO** | Outside Mobile scope. Managed via Web platform. |
| Association Custom Staff | ❌ **NO** | Outside Mobile scope. Managed via Web platform. |

### Prohibited Mobile Surfaces

Mobile MUST NOT contain product surfaces, navigation links, or admin tools for:
- Platform administration (tenants, system logs, global configuration)
- Association administration (staff provisioning, role definitions, tenant settings)
- Custom Staff administration (role assignment, staff directory management)
- Platform SMTP/email configuration

---

## 2. BizConnect System Roles (Context)

Across the overall BizConnect platform, there are **exactly three fixed SYSTEM roles**:

1. `SUPER_ADMIN` (Web only)
2. `ASSOCIATION_ADMIN` (Web only)
3. `BUSINESS_OWNER` (Web and Mobile)

The following do **NOT** exist as SYSTEM roles:
- ~~`ASSOCIATION_STAFF`~~ — this is not a SYSTEM role
- ~~`STAFF`~~ — this is not a SYSTEM role
- ~~`MANAGER`~~ — this is not a SYSTEM role
- ~~`MEMBER_EXECUTIVE`~~ — this is not a SYSTEM role

Association Staff is a product actor group represented by a **CUSTOM IAM role** scoped to the Association tenant on the Web platform. Mobile does NOT interact with custom staff management.

---

## 3. One-Active-Role Rule

> **One account may have at most one active role assignment globally at any
> given time.**

Implications for Mobile:
- **Do NOT design a multi-role switcher.** An account does not switch between active roles on mobile.
- If a user logs into Mobile whose active role is NOT `BUSINESS_OWNER` (e.g., an admin account), the mobile app must reject login or display an informative message explaining that Mobile is exclusively for Business Owners, pointing them to the Web portal.
- An account may have zero active roles during account registration or onboarding.

---

## 4. Mobile Permissions Philosophy

Within the `BUSINESS_OWNER` scope on Mobile:

- **Effective permissions** determine whether specific business features or actions are available (e.g., registering for a paid event, posting a networking request).
- **Frontend checks are for UX only.** Widgets may hide or disable actions when permissions are absent.
- **Backend authorization is authoritative.** The API Gateway and microservices enforce all access permissions on every request.

```
BUSINESS_OWNER login
         ↓
Fetch active account & permissions (via API Gateway)
         ↓
UI renders Business Owner tabs / screens
         ↓
Action triggered → Backend verifies authorization
```

Do not imply: *"The action is secure because the Flutter widget hides the button."*

---

## 5. Implementation Notes

> When integrating Mobile IAM:
> - Inspect real contracts in `contracts/openapi/`.
> - Do NOT invent auth DTO field names.
> - The client auth model (`AuthUser` / `AuthSession`) in `lib/core/auth/` is a client-side representation mapped from backend DTOs.
