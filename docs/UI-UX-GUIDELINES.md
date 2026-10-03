# BizConnect Mobile Frontend — UI/UX Guidelines

| Attribute | Value |
|-----------|-------|
| **Behavior baseline** | FROZEN |
| **Implementation** | NOT YET CREATED |

> This document is the canonical owner of: Mobile interface behavior, touch
> interactions, mobile-native patterns (cards, lists, bottom sheets), loading /
> empty / error states, and product copy guidelines.
>
> For mobile theme tokens, see [DESIGN-SYSTEM.md](DESIGN-SYSTEM.md).
> For Flutter coding standards, see [FRONTEND-CODING-CONVENTIONS.md](FRONTEND-CODING-CONVENTIONS.md).

---

## 1. Mobile-Native Patterns (`BUSINESS_OWNER` Focus)

BizConnect Mobile is optimized for on-the-go Business Owners.

### Mobile-Native Rules
- **Prefer Lists and Cards:** Display events, business profiles, and dues in clean, vertical card lists.
- **Do NOT port desktop admin tables to mobile:** Never force multi-column data tables onto a mobile screen. Multi-column management tables belong exclusively to the Web portal.
- **Bottom Navigation:** Use a bottom navigation bar for top-level destinations (Home, Events, Networking, Membership, Profile).
- **Bottom Sheets:** Use modal bottom sheets for quick actions, filters, and detail inspections instead of full-screen page transitions or small dialogs.
- **Single-Column Forms:** Forms must flow vertically in a single column with full-width inputs and clear touch targets.

---

## 2. Touch Interactions & Targets

- **Minimum Tap Target:** Every button, icon, and list tile must provide at least **44 × 44 logical pixels** of tappable area.
- **Haptic & Visual Feedback:** Interactive elements must display instant visual feedback (ink ripple / highlight) upon tap.
- **Pull-to-Refresh:** All primary data feeds (Events, Networking feed, Notifications) should support swipe-down-to-refresh (`RefreshIndicator`).

---

## 3. Loading States

| Scope | Preferred Mobile Pattern |
|-------|--------------------------|
| Initial screen load | Shimmer / Skeleton cards matching screen layout |
| List pagination (load more) | Small circular progress indicator at list bottom |
| Action execution (button) | Button shows inline spinner and disables tap to avoid double execution |
| Pull-to-refresh | Native refresh spinner at screen top |

**Rules:**
- Never block the entire mobile screen with an opaque loading overlay unless performing a non-cancelable transaction (e.g., payment submission).
- Do not show an empty white screen while loading.

---

## 4. Empty States

Every list and feed must provide an informative empty state:

```
[ Illustration / Icon ]
"Chưa có sự kiện nào" (Clear statement of what is empty)
"Các sự kiện kết nối giao thương sẽ xuất hiện tại đây khi được công bố." (Explanation)
[ Primary Action Button ] (Optional call to action, e.g., "Khám phá giao thương")
```

Never leave a mobile list blank without feedback.

---

## 5. Error States and Offline Handling

### Error Categories

| Error Scenario | Mobile UX Behavior |
|----------------|-------------------|
| Network connection lost | Bottom banner / Snackbar: "Không có kết nối mạng. Vui lòng kiểm tra lại." |
| Request timeout | Inline failure card with "Thử lại" (Retry) button |
| Form validation | Red helper text under the affected text field |
| Server error (5xx) | Friendly error bottom sheet or screen: "Máy chủ tạm thời bận. Vui lòng thử lại sau." |

**Rules:**
- Never display raw Dart exceptions, Dio socket errors, or HTTP status codes to users.
- Always provide an easy "Thử lại" (Retry) mechanism.

---

## 6. Forms and Input

- **Visible Labels:** Text fields must display clear labels or floating labels. Placeholder hint text disappears on typing and is never a label.
- **Keyboard Types:** Match keyboard type to data: `TextInputType.emailAddress`, `TextInputType.phone`, `TextInputType.number`.
- **Keyboard Dismissal:** Tapping outside text fields must unfocus the keyboard.
- **Prevent Double Submission:** Buttons must be disabled immediately once tapped until the request completes.

---

## 7. Destructive Actions

For destructive operations on mobile (e.g., cancelling event registration, deleting business post):

```
User taps Cancel / Delete
           ↓
Confirmation Bottom Sheet / Cupertino-style Dialog appears
(States the exact item being impacted)
           ↓
User confirms via Red / Danger button
           ↓
Action completes → Snackbar confirmation
```

---

## 8. Product Copy Guidelines (Mobile)

Mobile copy must be concise, professional, and action-driven in Vietnamese:

| Preferred | Avoid | Context |
|-----------|-------|---------|
| `"Đăng ký tham gia"` | `"OK"` | Event registration button |
| `"Hủy đăng ký"` | `"Xóa"` | Registration cancellation |
| `"Không thể tải danh sách. Vui lòng thử lại."` | `"Connection refused"` | Network error message |
| `"Lưu thông tin"` | `"Xác nhận"` | Profile update button |
| `"Chưa có thông báo nào"` | *(blank screen)* | Notifications empty state |
