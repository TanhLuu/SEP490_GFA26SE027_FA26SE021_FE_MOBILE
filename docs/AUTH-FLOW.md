# BizConnect Mobile Frontend — Authentication Flow

| Attribute | Value |
|-----------|-------|
| **Auth product flow** | DEFINED |
| **Frontend IAM integration** | PHASE 1 IMPLEMENTED (Identity & Access) — see §6 |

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
 MFA required? ──Yes──→ Mobile MFA challenge (TOTP or recovery code, per IAM)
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

---

## 6. Implementation — Identity & Access Phase 1

Contract source: IAM controller/DTO source (`services/iam-service`) in the Backend repository,
because `contracts/openapi/` does not yet contain an IAM specification. Mobile uses exactly the
same IAM endpoints and DTOs as the Web client (see the Web repository `docs/AUTH-FLOW.md` §9),
always through the API Gateway route `/iam/{everything}` (`lib/core/network/iam_paths.dart`).

### 6.1 Endpoints used

`POST /iam/api/auth/login`, `…/auth/mfa/verify`, `…/auth/mfa/recovery`, `…/auth/register`,
`…/auth/verify-email`, `…/auth/resend-verification`, `…/auth/forgot-password`,
`…/auth/reset-password`, `…/auth/refresh`, `…/auth/logout`, `…/auth/logout-all`,
`GET /iam/api/accounts/me`, `GET /iam/api/accounts/me/permissions?scopeType=PLATFORM`.
IAM rejects unknown JSON members; the registration password confirmation is client-only.

### 6.2 Token storage and session

| Material | Storage |
|----------|---------|
| Access + refresh token, expiries, session ID | `flutter_secure_storage` (Keystore-backed ciphers on Android; Keychain `first_unlock_this_device` on iOS) via `lib/core/storage/session_storage.dart`; Android auto-backup disabled |
| MFA challenge token | AuthBloc memory only |
| Password, TOTP codes, recovery codes | Never stored or logged |

`SessionTokenManager` (`lib/core/auth`) serves a cached access token until 30 s before expiry, then
rotates it with a single-flight refresh (IAM revokes a session when a refresh token is reused).
`ApiClient` attaches the Bearer token, retries a 401 exactly once after refreshing, and on failure
clears storage and signals AuthBloc (`sessionExpired`). No HTTP logging interceptor is installed.

### 6.3 State and navigation

- `AuthBloc` (`lib/features/auth/presentation/bloc`) holds `unknown → unauthenticated |
  mfaChallenge | authenticated`. It is provided at the app root because routing depends on it.
- Form screens use small feature-local cubits (`flutter_bloc` `Cubit`) for submission state.
- `lib/app/router/app_router.dart` (GoRouter) redirects: `unknown` → splash; `unauthenticated` →
  Welcome and the login/registration/verification/password screens only (a fresh start lands on
  `/welcome` from `lib/features/welcome`; a sign-out / expired-session notice or leaving the MFA
  step goes to `/login`); a restored session never passes through Welcome; `mfaChallenge` → MFA screen;
  `authenticated` → decided by the access context (6.4).

### 6.4 Business Owner gate and access context

Model (`lib/core/auth/access_context.dart`): `SystemRole` = `superAdmin` | `associationAdmin` |
`businessOwner` (IAM scope types PLATFORM / TENANT / COMPANY) and `AccessContext` =
`ResolvedAccess(role, scopeType, scopeId?)` | `UnresolvedAccess`. A context is resolved only from
IAM data; `AccessContextResolver` is the single seam for a future IAM discovery contract.

| Authenticated access context | Destination |
|------------------------------|-------------|
| Resolved `BUSINESS_OWNER` | Business shell: `/home` (placeholder home), `/account` (account + sign-out) |
| Resolved `SUPER_ADMIN` / `ASSOCIATION_ADMIN` | `/web-only`: "this account type is used on BizConnect Web" (informational, sign-out) |
| Unresolved | `/access-unavailable`: neutral "access context not available yet" (not an authorization error) |

With today's IAM only SUPER_ADMIN resolves (PLATFORM scope); every other account sees the
access-unavailable state until Backend provides discovery. No role is inferred from email, MFA
policy or user choice. When login answers `MFA_ENROLLMENT_REQUIRED`, mobile (which does not enroll
factors) asks the user to set up two-step verification on BizConnect Web and keeps no session.

### 6.5 Implemented and deferred

Implemented: login, MFA verification (TOTP / recovery code), registration, email verification by
pasted token + resend, forgot/reset password by pasted token, logout / logout-all, session
restoration on launch, Business shell (placeholder home + account), Web-only and
access-unavailable states.

Deferred: email deep links (Android App Links / iOS Universal Links), profile editing, password
change, session/device management, self-service MFA management, the optional login `device` member.

### 6.6 Backend contract gaps

- No access-context self-discovery: Backend lacks a simple authoritative contract returning all
  current role/scope contexts of the authenticated account. IAM cannot confirm `BUSINESS_OWNER`
  (or `ASSOCIATION_ADMIN`) without a company / tenant ID owned by another service, so those accounts
  get the access-unavailable state. To be fixed in Backend; the app uses no heuristics.
- IAM email delivery is not configured and no mobile link format is defined.

### 6.7 Configuration

The Gateway origin is a build-time value: `--dart-define=API_GATEWAY_URL=<origin>` (for example
`http://10.0.2.2:5000` for the Android emulator against a local Gateway). Without it, or with
`http` in a release build, the app shows a configuration error. Plain HTTP is permitted only in
the Android debug manifest.

### 6.8 Account self-service

Account-level: reachable from every authenticated state, including the Web-only and
access-unavailable screens ("Tài khoản của tôi"). Business navigation is shown only to a resolved
BUSINESS_OWNER. Code: `lib/features/account/{domain,data,presentation}`.

| Screen | IAM endpoint (via Gateway `/iam`) | Body | Notes |
|--------|-----------------------------------|------|-------|
| Hồ sơ cá nhân | `PATCH /api/accounts/me` | `{displayName, phone}` | Returns AccountProfile; phone `null` clears it |
| Đổi mật khẩu | `POST /api/accounts/me/change-password` | `{currentPassword, newPassword}` | IAM revokes **all** sessions → local session discarded, back to login |
| Phiên đăng nhập | `GET /api/accounts/me/sessions?page=1&pageSize=100`, `DELETE …/sessions/{id}` | — | IAM also returns ended sessions; only active ones are listed. The current session is ended via "Đăng xuất" |
| Thiết bị | `GET /api/accounts/me/devices?page=1&pageSize=100`, `DELETE …/devices/{id}` | — | Devices exist only when a client sends a device identifier at login (the app does not yet) |
| Xác thực hai lớp | `GET /api/accounts/me/mfa` | — | `{enabled, factorType, verifiedAt, recoveryCodesRemaining, requiredByPolicy}` |
| | `POST …/mfa/totp/setup` | `{currentPassword}` | Manual key shown in memory only (no QR on the same phone) |
| | `POST …/mfa/totp/confirm` | `{factorId, code}` | Recovery codes shown once; IAM revokes all sessions → sign in again |
| | `POST …/mfa/recovery-codes/regenerate` | `{currentPassword}` | Needs recent MFA |
| | `DELETE …/mfa/totp` | `{currentPassword}` | Needs recent MFA; refused when `requiredByPolicy`; revokes all sessions |
| | `POST …/mfa/reverify` | `{code}` | Answers `MFA_REAUTHENTICATION_REQUIRED` |
| Đăng xuất / mọi thiết bị | `POST /api/auth/logout`, `/api/auth/logout-all` | — | |

401 handling: only a bearer challenge (`code: UNAUTHORIZED` or none) triggers refresh/sign-out.
IAM also answers 401 for business outcomes (`CURRENT_PASSWORD_INVALID`, `MFA_INVALID_CODE`,
`MFA_REAUTHENTICATION_REQUIRED`…); those are shown as form errors and never replayed. All MFA
endpoints share IAM's MFA rate limit (5 requests/minute per IP), so status is fetched once per visit.

Authenticator replacement is available on the two-factor screen: `POST …/mfa/totp/reset` sends
`{currentPassword}`; `POST …/mfa/totp/reset/confirm` sends `{factorId, code}`. Recent MFA can be
renewed without losing the pending replacement. Recovery codes are shown once before signing in again.

Reset Password consumes `?token=` from the existing `/reset-password` link. Without an incoming
token, paste the full email link; the app extracts its token locally and sends only `{token, newPassword}`
to IAM. The token is not displayed or persisted. Failed submissions preserve the pending token.
Public reset links survive session restoration. Android App Links / iOS Universal Links still require
deployment-domain association and are not configured by this change. Mandatory login enrollment for
Web administration accounts remains on Web; Mobile business surfaces remain BUSINESS_OWNER only.
