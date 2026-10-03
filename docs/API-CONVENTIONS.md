# BizConnect Mobile Frontend — API Conventions

| Attribute | Value |
|-----------|-------|
| **API client convention** | DEFINED |
| **Runtime API client** | NOT YET IMPLEMENTED |

> This document is the canonical owner of: Mobile backend communication
> conventions, API Gateway rule, DTO/contract handling, error mapping, and
> pagination.
>
> For mobile authentication and token storage, see [AUTH-FLOW.md](AUTH-FLOW.md).
> For product actor boundaries, see [ROLE-PERMISSION-MATRIX.md](ROLE-PERMISSION-MATRIX.md).

---

## 1. Communication Architecture

All Mobile frontend API communication flows through the **API Gateway**:

```
Mobile App (lib/core/network/)
            ↓
       API Gateway
            ↓
     Backend Services
```

**Rules:**
- Do NOT hard-code direct microservice URLs inside mobile features.
- Do NOT construct URLs from individual service ports or hostnames in feature code.
- Centralize the API Gateway base URL in `lib/app/config/` (environment/flavor configuration).

> Treat all deployment URLs as **environment configuration**, not hard-coded
> source constants.

---

## 2. Inspect Contract Before Integrating

> **STOP RULE:** Before implementing any mobile API call, the coding agent
> **must** inspect the real backend contract in `contracts/openapi/`.

If no contract exists:
```
STOP — report the missing contract dependency.
Do NOT guess endpoint paths, request bodies, or response DTO shapes.
```

---

## 3. Request Conventions

### Data Format
- Request and response payloads use **JSON**.
- Property names use **camelCase**.

### Authorization
- Authenticated requests send a **Bearer access token** in the `Authorization` header.
- The **refresh token** must NOT be sent as a Bearer access token on routine requests; it is used strictly for token refresh.
- Interceptors in `lib/core/network/` automatically attach the access token retrieved from secure storage (`lib/core/storage/`).

---

## 4. Central Network Client (Planned — Not Yet Implemented)

The future Flutter application centralizes network access in `lib/core/network/`
(e.g., using `Dio`).

The central client layer handles:
- Gateway base URL resolution and timeouts
- Bearer token injection from secure storage
- Request/response logging and correlation
- Error normalization into application `Failure` objects
- Token refresh coordination on HTTP 401

Feature code (`lib/features/`) must NOT instantiate raw HTTP clients directly.

---

## 5. Error Handling and Failure Mapping

### Error Categories

| Category | HTTP Status | Mobile UX Behavior |
|----------|-------------|-------------------|
| Validation error | 400 / 422 | Display field-specific or form error messages |
| Authentication error | 401 | Trigger silent token refresh; redirect to login if refresh fails |
| Authorization error | 403 | Show permission warning snackbar / dialog |
| Not found | 404 | Show friendly empty/not-found screen |
| Server error | 5xx | Generic message: "Máy chủ tạm thời bận. Vui lòng thử lại sau." + Retry button |
| Network offline | Socket / Timeout | Banner or snackbar: "Không có kết nối mạng. Vui lòng kiểm tra lại." |

### Normalization Flow

```
HTTP Exception (Dio / Socket)
         ↓
lib/core/network/ (Error Interceptor)
         ↓
App Failure / Exception Model (lib/core/error/)
         ↓
BLoC catches Failure → emits ErrorState
         ↓
Widget renders user-friendly error UI
```

Never display raw socket exceptions or backend stack traces to mobile users.

---

## 6. DTO and Domain Model Mapping

For complex features:

```
Backend Response JSON
         ↓
Data Model (lib/features/<feature>/data/models/)
         ↓ toEntity()
Domain Entity (lib/features/<feature>/domain/entities/)
         ↓
Presentation (BLoC / Widgets)
```

For simple read-only cases, lightweight models are acceptable. Avoid excessive ceremony where simple structures suffice.

---

## 7. Pagination

- Mobile lists use **server-driven pagination** (e.g., infinite scroll or load-more).
- Pagination parameters (`page`, `pageSize`, total items) must come from the inspected backend contract.
- Never attempt client-side sorting or filtering on an incomplete page of items.
