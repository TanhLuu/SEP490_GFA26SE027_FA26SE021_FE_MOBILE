# BizConnect Mobile Frontend — Design System

| Attribute | Value |
|-----------|-------|
| **Design intent** | FROZEN BASELINE |
| **Runtime token implementation** | NOT YET CREATED |

> This document is the canonical owner of: Mobile visual language, theme tokens,
> color palette, typography, spacing, border radius, touch targets, and mobile
> accessibility.
>
> For mobile UI behavior, see [UI-UX-GUIDELINES.md](UI-UX-GUIDELINES.md).
> For widget conventions, see [FRONTEND-CODING-CONVENTIONS.md](FRONTEND-CODING-CONVENTIONS.md).

---

## 1. Visual Direction

BizConnect Mobile serves Business Owners in an executive, trustworthy B2B
ecosystem. The visual direction must convey:

| Quality | Description |
|---------|-------------|
| Professional | Dignified business aesthetic suitable for company leaders |
| Modern & Clean | Contemporary mobile layout without visual clutter |
| Trustworthy | High readability and stability for financial & membership status |
| Data-friendly | Clear card-based layouts for events and networking |
| Calm | Minimal distraction; focused on business interactions |

**Avoid:**
- Gaming-style neon accents or excessive gradients
- Oversized floating action buttons that obscure content
- Desktop-style dense tables on mobile screens
- Arbitrary elevation and chaotic shadows

### One Brand Identity

BizConnect shares **one visual identity** across Web and Mobile. The color
palette, typography family, and brand tokens are identical; only the runtime
platform implementation differs.

---

## 2. Token Architecture (Mobile)

Design tokens will be implemented in Dart when the Flutter application is
initialized:

```
lib/app/theme/
├── app_colors.dart        ← Color palette & semantic constants
├── app_typography.dart    ← TextStyles & typography scale
├── app_spacing.dart       ← Spacing constants (4px grid)
├── app_radius.dart        ← BorderRadius constants
└── app_theme.dart         ← ThemeData assembly
```

*(Note: These Dart files are NOT created now; they will be implemented during Flutter initialization.)*

---

## 3. Color Palette

### Primary — Business Blue

| Token | Hex | Usage |
|-------|-----|-------|
| `blue-50` | `#EFF6FF` | Card backgrounds, highlight tints |
| `blue-100` | `#DBEAFE` | Chip backgrounds, badge containers |
| `blue-200` | `#BFDBFE` | Active borders |
| `blue-300` | `#93C5FD` | Light accents |
| `blue-400` | `#60A5FA` | Focus rings / secondary interactive |
| `blue-500` | `#3B82F6` | Interactive elements |
| `blue-600` | `#2563EB` | **Primary default** button & app bar color |
| `blue-700` | `#1D4ED8` | Pressed / active state |
| `blue-800` | `#1E40AF` | Deep primary accents |
| `blue-900` | `#1E3A8A` | High-contrast headers |

- **Primary default:** `#2563EB` (blue-600)
- **Primary pressed:** `#1D4ED8` (blue-700)

### Neutral — Slate

| Token | Hex | Usage |
|-------|-----|-------|
| `slate-50` | `#F8FAFC` | Scaffold background |
| `slate-100` | `#F1F5F9` | Card surfaces, input fill |
| `slate-200` | `#E2E8F0` | Dividers, card borders |
| `slate-300` | `#CBD5E1` | Disabled borders |
| `slate-400` | `#94A3B8` | Placeholder text, inactive icons |
| `slate-500` | `#64748B` | Muted subtitle text |
| `slate-600` | `#475569` | Secondary body text |
| `slate-700` | `#334155` | Strong text |
| `slate-800` | `#1E293B` | Dark surfaces |
| `slate-900` | `#0F172A` | Primary title & body text |

### Semantic Colors

| Role | Hex | Usage |
|------|-----|-------|
| Success | `#16A34A` | Verified membership, paid status, check-in success |
| Warning | `#D97706` | Approaching dues deadline, pending verification |
| Error | `#DC2626` | Payment failure, registration error, validation error |
| Info | `#0284C7` | Event announcements, informational notes |

### Base Surfaces

| Token | Value |
|-------|-------|
| Scaffold background | `#F8FAFC` (slate-50) |
| Card / Sheet surface | `#FFFFFF` |
| Primary text | `#0F172A` (slate-900) |
| Secondary text | `#475569` (slate-600) |
| Border | `#E2E8F0` (slate-200) |

---

## 4. Dark Mode

Dark mode is **not currently in scope** for the baseline. Do not implement dark themes now.

---

## 5. Typography Scale

- **Font Family:** Inter (fallback: system sans-serif) with full **Vietnamese diacritics support**.

| Style Name | Size (sp) | Line Height | Weight |
|------------|-----------|-------------|--------|
| Display | 28 | 36 | Bold (700) |
| Title Large (H1) | 24 | 32 | Bold (700) |
| Title Medium (H2)| 20 | 28 | SemiBold (600) |
| Title Small (H3) | 18 | 24 | SemiBold (600) |
| Body Large | 16 | 24 | Regular (400) |
| Body Medium | 14 | 20 | Regular (400) |
| Body SemiBold | 14 | 20 | SemiBold (600) |
| Caption | 12 | 16 | Regular (400) |
| Button Label | 14 | 20 | SemiBold (600) |

---

## 6. Spacing Scale (4px Base Grid)

| Token | Logical Pixels |
|-------|----------------|
| `space-0` | 0 |
| `space-1` | 4 |
| `space-2` | 8 |
| `space-3` | 12 |
| `space-4` | 16 (Standard screen horizontal padding) |
| `space-5` | 20 |
| `space-6` | 24 |
| `space-8` | 32 |
| `space-10` | 40 |
| `space-12` | 48 |
| `space-16` | 64 |

---

## 7. Border Radius

| Token | Value | Mobile Usage |
|-------|-------|--------------|
| `radius-sm` | 6px | Text inputs, chips |
| `radius-md` | 8px | Standard buttons, dialogs |
| `radius-lg` | 12px | Standard mobile cards, bottom sheets top corners |
| `radius-xl` | 16px | Prominent cards, modal containers |
| `radius-pill` | 9999px | Status tags, avatar roundings |

---

## 8. Mobile Interactive Targets & Accessibility

- **Minimum Touch Target:** All interactive controls (buttons, icon taps, list tiles) must have a touch target of at least **44 × 44 logical pixels**.
- **Color Independence:** Never use color as the sole indicator of status. Always include an icon or text label.
- **Contrast:** Maintain ≥ 4.5:1 text-to-background contrast ratio for standard text.
