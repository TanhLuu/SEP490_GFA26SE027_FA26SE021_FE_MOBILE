# BizConnect Mobile Frontend — Authentication Flow

| Attribute | Value |
|-----------|-------|
| **Auth product flow** | DEFINED |
| **Frontend IAM integration** | NOT YET IMPLEMENTED |

> This document is the canonical owner of: Mobile authentication and session
> workflow, secure token storage, token refresh lifecycle, and Business Owner
> route protection.
>
> For product actor boundaries, see [ROLE-PERMISSION-MATRIX.md](ROLE-PERMISSION-MATRIX.md).
> For network communication, see [API-CONVENTIONS.md](API-CONVENTIONS.md).

---

## 1. Mobile Authentication Flow (`BUSINESS_OWNER`)

```
Business Owner submits credentials (Login Screen)
         ↓
  IAM service validates via API Gateway
         ↓
 MFA required? ──Yes──→ Mobile MFA challenge (SMS/OTP/Email)
         │                       ↓
         No              MFA verified?
         │                  │
         └──────────────────┘
                   ↓
     Token / session established
    (access token + refresh token)
                   ↓
  Persist tokens in Secure Storage (lib/core/storage/)
                   ↓
     Fetch Business Owner profile
                   ↓
  Verify active role == BUSINESS_OWNER
  (If not BUSINESS_OWNER, reject & prompt to use Web)
                   ↓
  Route user to Mobile Home / Dashboard
```

---

## 2. Token Lifecycle & Secure Storage

| Token | Storage | Usage Rule |
|-------|---------|------------|
| Access Token | Secure Storage (`flutter_secure_storage` planned) | Short-lived. Attached as `Bearer <token>` to all authenticated API requests. |
| Refresh Token | Secure Storage (`flutter_secure_storage` planned) | Long-lived. Sent strictly to the refresh endpoint when the access token expires. |

### Silent Refresh Flow

```
Mobile API call receives HTTP 401
         ↓
Auth Interceptor intercepts error
         ↓
Retrieve refresh token from Secure Storage
         ↓
Call IAM refresh endpoint
         ↓
Refresh success? ──Yes──→ Store new access token
         │                Retry failed request
         No
         ↓
Clear Secure Storage
         ↓
Emit UnauthenticatedState from AuthBloc
         ↓
Router redirects to Login Screen
```

---

## 3. Session State in Mobile

The mobile session is managed by `AuthBloc` located in `lib/features/auth/` (or coordinated via `lib/core/auth/`):

- **Auth Status:** `Uninitialized` | `Authenticated` | `Unauthenticated` | `Authenticating`
- **Current Account:** Business Owner details, company association, member status
- **Permissions:** Effective permissions for business promotion, event check-in, networking

> **The client authentication model (`AuthUser` / `AuthSession`) is a CLIENT MODEL.**
> It must NOT be assumed to match the backend IAM response DTO. A mapper converts backend DTOs to the client domain model.

---

## 4. Mobile Route Protection

- **Unauthenticated routes:** Splash, Login, Registration, Password Reset, OTP verification.
- **Authenticated routes:** Business Owner Dashboard, Profile, Company, Events, Networking, Membership, Payments, Notifications.
- **Route Guard:** If the user lacks an active valid session, redirect automatically to the Login route.
- If an admin account (`SUPER_ADMIN` or `ASSOCIATION_ADMIN`) attempts to log in, the app must display:
  *"Ứng dụng di động chỉ dành cho Chủ doanh nghiệp (Business Owner). Vui lòng sử dụng cổng thông tin Web để truy cập quyền quản trị."*

---

## 5. Logout

```
User triggers Logout from Profile / Settings
         ↓
Call backend logout endpoint via API Gateway
         ↓
Clear tokens in Secure Storage (lib/core/storage/)
         ↓
Reset local cache / databases
         ↓
Emit UnauthenticatedState
         ↓
Router redirects to Login screen
```

Logout must ensure no sensitive tokens or business data remain in plaintext or storage.
