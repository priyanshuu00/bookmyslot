---
name: BookMySlot
description: High-contrast Material 3 interface for finding, booking, and managing appointment slots, in light and dark mode.
colors:
  primary: "#2F43B8"
  on-primary: "#FFFFFF"
  primary-container: "#DDE1FF"
  on-primary-container: "#11144D"
  secondary: "#7C3AED"
  on-secondary: "#FFFFFF"
  secondary-container: "#EADDFF"
  on-secondary-container: "#26005B"
  tertiary: "#0E7490"
  on-tertiary: "#FFFFFF"
  tertiary-container: "#CFFAFE"
  on-tertiary-container: "#083344"
  light-surface: "#F6F7FB"
  light-card: "#FCFCFF"
  light-surface-container: "#EFF1F8"
  light-surface-high: "#E7E9F3"
  light-on-surface: "#191A22"
  light-on-surface-variant: "#4A4B57"
  light-outline: "#747683"
  light-outline-variant: "#C9CBD7"
  dark-surface: "#101118"
  dark-card: "#191B24"
  dark-surface-container: "#20222D"
  dark-surface-high: "#282B38"
  dark-on-surface: "#F3F4FA"
  dark-on-surface-variant: "#C4C6D4"
  dark-outline: "#8E90A0"
  dark-outline-variant: "#3C3F4E"
  error: "#B3261E"
  error-container: "#FFDAD6"
  on-error-container: "#410002"
  available: "#146C43"
  available-container: "#D5F5E3"
  booked: "#8A5300"
  booked-container: "#FFE3B8"
  confirmed: "#8A5300"
  confirmed-container: "#FFE3B8"
  cancelled: "#B3261E"
  cancelled-container: "#FFDAD6"
  checked-in: "#0E5C6B"
  checked-in-container: "#CFFAFE"
  completed: "#1F5C3A"
  completed-container: "#D7F0E1"
  no-show: "#4B4D5C"
  no-show-container: "#E4E5EC"
typography:
  display:
    fontFamily: "Manrope, system-ui, sans-serif"
    fontSize: "36px"
    fontWeight: 700
    lineHeight: 1.15
    letterSpacing: "-0.5px"
  headline:
    fontFamily: "Manrope, system-ui, sans-serif"
    fontSize: "28px"
    fontWeight: 700
    lineHeight: 1.2
    letterSpacing: "-0.25px"
  title:
    fontFamily: "Manrope, system-ui, sans-serif"
    fontSize: "22px"
    fontWeight: 600
    lineHeight: 1.3
  subtitle:
    fontFamily: "Inter, system-ui, sans-serif"
    fontSize: "16px"
    fontWeight: 600
    lineHeight: 1.4
  body:
    fontFamily: "Inter, system-ui, sans-serif"
    fontSize: "16px"
    fontWeight: 400
    lineHeight: 1.5
  body-small:
    fontFamily: "Inter, system-ui, sans-serif"
    fontSize: "14px"
    fontWeight: 400
    lineHeight: 1.5
  label:
    fontFamily: "Inter, system-ui, sans-serif"
    fontSize: "15px"
    fontWeight: 600
    lineHeight: 1.2
    letterSpacing: "0.1px"
  badge:
    fontFamily: "Inter, system-ui, sans-serif"
    fontSize: "12px"
    fontWeight: 700
    lineHeight: 1.2
    letterSpacing: "0.4px"
rounded:
  sm: "8px"
  md: "12px"
  lg: "16px"
  pill: "999px"
spacing:
  sm: "8px"
  md: "16px"
  lg: "24px"
  xl: "32px"
components:
  button-primary:
    backgroundColor: "{colors.primary}"
    textColor: "{colors.on-primary}"
    typography: "{typography.label}"
    rounded: "{rounded.md}"
    height: "52px"
  button-outlined:
    backgroundColor: "{colors.light-card}"
    textColor: "{colors.primary}"
    typography: "{typography.label}"
    rounded: "{rounded.md}"
    height: "52px"
  button-text:
    textColor: "{colors.primary}"
    typography: "{typography.label}"
    height: "48px"
  input:
    backgroundColor: "{colors.light-surface-container}"
    textColor: "{colors.light-on-surface}"
    typography: "{typography.body}"
    rounded: "{rounded.md}"
    padding: "16px"
  card:
    backgroundColor: "{colors.light-card}"
    textColor: "{colors.light-on-surface}"
    rounded: "{rounded.md}"
    padding: "16px"
  badge-available:
    backgroundColor: "{colors.available-container}"
    textColor: "{colors.available}"
    typography: "{typography.badge}"
    rounded: "{rounded.pill}"
    padding: "4px 12px"
  badge-booked:
    backgroundColor: "{colors.booked-container}"
    textColor: "{colors.booked}"
    typography: "{typography.badge}"
    rounded: "{rounded.pill}"
    padding: "4px 12px"
  badge-cancelled:
    backgroundColor: "{colors.cancelled-container}"
    textColor: "{colors.cancelled}"
    typography: "{typography.badge}"
    rounded: "{rounded.pill}"
    padding: "4px 12px"
  error-banner:
    backgroundColor: "{colors.error-container}"
    textColor: "{colors.on-error-container}"
    typography: "{typography.body-small}"
    rounded: "{rounded.md}"
    padding: "16px"
---

# Design System: BookMySlot

## Overview

**Creative North Star: "The Clear Timetable"**

BookMySlot is used in a hurry, often one-handed on a phone: someone checks what is open and claims a slot, or an admin scans a day and fixes it. The interface behaves like a clean, well-printed timetable: calm neutral surfaces, one confident indigo accent for action, a violet secondary for emphasis, and status colors that read correctly at a glance in daylight and at night. Every screen is a calm vertical stack: title, short context line, form or list, one primary button.

Material 3 provides the components and structure (filled, outlined, and text buttons; filled text fields; outlined cards; segmented controls; app bars). The visual world comes from precise, high-contrast tokens layered on top: crisp ink text on soft neutral surfaces, 1px outline borders instead of shadows, and pill badges for slot and booking status. The same token set drives a light scheme and a deep-charcoal dark scheme, so every screen is legible in both modes.

**Key Characteristics:**

- Light mode uses a soft neutral page (#F6F7FB) with near-white cards (#FCFCFF); dark mode uses deep charcoal (#101118) with elevated cards (#191B24).
- One indigo accent for actions and focus; violet is reserved for secondary emphasis; cyan is a quiet accent.
- Green, amber, cyan, and red are reserved for status.
- Flat, bordered surfaces (1px outline) with rounded 12–16px corners; no drop shadows.
- 8dp spacing rhythm with 16dp gutters and 24dp section separation.
- Text labels always accompany status color.
- System / Light / Dark theme mode is chosen from the app-bar menu and persisted.

## Colors

### Brand

- **Deep Indigo** (#2F43B8): Primary buttons, text buttons, links, focused input borders, and selected segmented-control segments.
- **Paper White** (#FFFFFF): Text and icons on primary and error fills.
- **Pale Periwinkle** (#DDE1FF): Primary containers such as the auth brand mark and the upcoming-appointment hero.
- **Midnight Indigo** (#11144D): Text and icons on Pale Periwinkle.
- **Electric Violet** (#7C3AED): Secondary emphasis and future secondary actions; do not use it as the primary action color.
- **Subtle Cyan** (#0E7490): Tertiary accent and the `CHECKED_IN` status tone.

### Neutral — Light

- **Cool Paper** (#F6F7FB): Scaffold background. Never pure white, so cards and inputs separate softly from the page.
- **Card White** (#FCFCFF): Card and dialog surface.
- **Fog Fill** (#EFF1F8): Filled input backgrounds and quiet containers.
- **Mist Layer** (#E7E9F3): Highest neutral container, pressed/selected tonal states.
- **Ink** (#191A22): Headlines, titles, body copy, slot times.
- **Slate Ink** (#4A4B57): Secondary text, helper text, field labels, hints.
- **Steel Line** (#747683): Input borders and meaningful outlines.
- **Hairline** (#C9CBD7): Card borders, dividers, decorative strokes.

### Neutral — Dark

- **Deep Charcoal** (#101118): Scaffold background.
- **Elevated Charcoal** (#191B24): Cards, dialogs, sheets, and popup menus.
- **Fog Charcoal** (#20222D): Filled input backgrounds.
- **Mist Charcoal** (#282B38): Highest neutral container and pressed states.
- **Paper Ink** (#F3F4FA): Headlines, titles, body copy.
- **Slate Mist** (#C4C6D4): Secondary text, labels, hints.
- **Steel Mist** (#8E90A0): Input borders and meaningful outlines.
- **Hairline Dark** (#3C3F4E): Card borders and dividers.

### Semantic Status

Status colors are supplied by the `AppStatusColors` theme extension and adapt per mode. Every badge pairs its background with a matching foreground and a text label.

- **Available** — Leaf Green (#146C43) on Mint Wash (#D5F5E3) in light mode; mint (#7EE2B8) on deep green (#123C2A) in dark mode.
- **Booked / Confirmed** — Amber Ink (#8A5300) on Amber Wash (#FFE3B8); amber (#FFD48A) on brown (#4A3210) in dark mode.
- **Cancelled** — Signal Red (#B3261E) on Blush Wash (#FFDAD6); salmon (#FFB4AB) on maroon (#5C1A17) in dark mode.
- **Checked in (v2.0)** — Deep Cyan (#0E5C6B) on Cyan Wash (#CFFAFE); cyan (#7FE3F2) on deep teal (#0D3B44) in dark mode.
- **Completed (v2.0)** — Deep Green (#1F5C3A) on Green Wash (#D7F0E1); mint (#9FE8C4) on deep green (#123D2A) in dark mode.
- **No-show (v2.0)** — Neutral Slate (#4B4D5C) on Grey Wash (#E4E5EC); light grey (#D0D2DE) on slate (#333543) in dark mode.

### Named Rules

**The One Indigo Action Rule.** Indigo is only for interactive action and focus. Never use it to mean a status.

**The Text-First Status Rule.** Status is always a colored pill with a text label (`Available`, `Booked`, `Confirmed`, `Cancelled`, and the v2.0 statuses). Color never carries meaning alone.

**The Two-Mode Rule.** Never hardcode a light-only color. Every screen and widget reads `Theme.of(context).colorScheme` or the status extension so dark mode stays crisp.

## Typography

**Display / Body / Label Fonts:** Manrope for display, screen headings, titles, and the brand name; Inter for body, labels, buttons, inputs, and badges. Both load through `google_fonts`, with the platform sans as the fallback when fonts are unavailable.

### Hierarchy

- **Display** (displaySmall: 700, 36px, line-height 1.15, tracking -0.5px): Reserved for the brand name / largest welcome moment. Not used inside cards.
- **Headline** (headlineMedium: 700, 28px, line-height 1.2, tracking -0.25px): Screen titles and the upcoming-appointment time.
- **Title** (titleLarge: 600, 22px, line-height 1.3): App bar titles and section headings.
- **Subtitle** (titleMedium: 600, 16px, line-height 1.4): Slot time ranges and emphasized row text.
- **Body** (bodyLarge: 400, 16px, line-height 1.5): Form input text and primary reading copy.
- **Body Small** (bodyMedium: 400, 14px, line-height 1.5): Supporting lines, slot dates, field helper/error text, error banner copy.
- **Label** (labelLarge: 600, 15px, line-height 1.2, tracking 0.1px): All buttons and segmented-control labels.
- **Badge** (labelSmall: 700, 12px, line-height 1.2, tracking 0.4px): Status badge labels only.

## Layout

Single-column vertical flow on all widths. Content sits in a centered column capped at 440px for auth forms and 560px for list screens; page gutters are 16dp on phones and 24dp on wider screens. Forms scroll inside a `SafeArea` + `SingleChildScrollView` so the keyboard never covers the primary button.

Spacing follows an 8dp base grid (`8 / 16 / 24 / 32`): 8dp between tightly related elements (badge to text, label to field), 16dp between fields and card padding, 24dp between major groups/blocks, 32dp for large empty-state or top-of-screen breathing room. Touch targets are at least 48dp high, and primary buttons are 52dp high.

## Elevation & Depth

Flat by default. Depth comes from tonal surfaces (Card White on Cool Paper in light mode, Elevated Charcoal on Deep Charcoal in dark mode) and 1px Hairline borders, not shadows. Cards, inputs, and buttons carry `elevation: 0`; app bars do not tint or lift on scroll. The upcoming-appointment hero uses the primary container tone with a subtle 1px indigo-tinted border.

**Shadow Vocabulary:** None. Do not introduce drop shadows without updating this document.

## Shapes

- **Small (8px):** Compact chips, icon buttons, and inner badges inside dense surfaces.
- **Medium (12px):** Buttons, text fields, cards, error banners, segmented controls — the default corner for almost everything.
- **Large (16px):** Brand mark container on the auth screens, dialogs, and bottom sheets.
- **Pill (999px):** Status badges only.

Borders are 1px Hairline on cards and 1px Steel Line on enabled inputs, thickening to 2px Deep Indigo when focused and 2px Signal Red when in error.

## Components

**Buttons** — Primary buttons are filled Deep Indigo with Paper White label text, 52dp high, 12px corners, full width inside forms. Outlined buttons use the card surface fill, 1.5px indigo border, indigo label, 52dp high. Text buttons use the indigo label, 48dp minimum height, no fill. While loading, the label is replaced by a 20dp circular progress indicator in the button's foreground color and the button is disabled.

**Inputs** — Filled Fog Fill (light) or Fog Charcoal (dark) fields with 12px corners, 16dp inner padding, 16dp Body text. Labels sit above the field in the secondary text color (visible, not floating placeholders). Enabled border is 1px Steel Line; focused border is 2px indigo; error border is 2px Signal Red with Body Small error text below. Password fields show a 48dp visibility toggle icon.

**Status Badges** — Pill-shaped pills (12px Bold label, 4dp × 12dp padding) with text and a 14dp leading icon. Colors come from `AppStatusColors`; the label is always present. Never used as buttons.

**Slot Card** — A flat card with a 1px Hairline border, 12px corners, 16dp padding. Left column: time range in Subtitle with an en dash, 8dp gap, date below in Body Small secondary text. Right: StatusBadge aligned to the top-right. Optional trailing action sits below with 16dp top margin. No shadow, no nested card.

**Recommended Slot Card** — A compact 240dp card in the standard card surface with 16dp padding, showing the backend's reason in a secondary-container pill (14dp sparkle icon + Badge label), the time range in Subtitle, and the date in Body Small secondary text. Tapping opens `BookingConfirmationScreen` for that slot. Used in a horizontal strip under "Recommended for you", with a subtle "Based on your morning bookings" line when the backend reports a preferred time bucket.

**Upcoming Appointment Hero** — A primary-container card with 24dp padding, 12px corners, a 1px indigo-tinted border, "Next appointment" in Subtitle, the time range in Headline, the date below, and the booking status badge. Empty state uses a normal card with a short invitation to book. Home shows the "Recommended for you" strip below this hero only when recommendations exist; Available Slots shows the same strip above the date filter and refreshes it after bookings or cancellations.

**Error Banner** — Full-width error-container box, 12px corners, 16dp padding, 16dp gap between a 20dp error icon and Body Small error text. Appears directly above the form it refers to and is announced to screen readers as a live region.

**Auth Screens** — Centered 440px column: brand mark (56dp primary-container rounded square with a 28dp on-primary-container icon), Display brand name where appropriate, Headline screen title, one line of Body Small context, error banner (when present), stacked fields, full-width primary button, and a text-button link to the sibling auth screen. Login adds a "Forgot password?" text button; register, verify, and reset keep the standard back button.

**Navigation / App Bar** — Flat app-bar surface with Ink title in Title style and 16dp horizontal padding, no shadow. Home and Admin Home add a theme-mode menu (System / Light / Dark) and a sign-out text button; pushed screens keep the standard back button.

**Empty, Loading, and Error States** — Centered, quiet, and token-driven: spinner with a short message, an icon in a rounded container for empty states, and an error banner plus a "Try again" outlined button for failures.

## Do's and Don'ts

### Do:

- **Do** read colors from `Theme.of(context).colorScheme` and `AppStatusColors`; both light and dark must look intentional.
- **Do** use indigo for exactly one primary action per screen.
- **Do** pair every status color with its text label via `StatusBadge`.
- **Do** space with 8dp multiples (8/16/24/32) and use 16dp card and page padding.
- **Do** use 12px corners for buttons, inputs, and cards, and keep surfaces flat with 1px borders.
- **Do** validate fields on the client with the same rules as the backend (name ≥ 2 chars, valid email, password ≥ 6 chars on register).

### Don't:

- **Don't** hardcode light-only colors such as pure white, black, or fixed grey.
- **Don't** add drop shadows/elevation to cards and app bars.
- **Don't** use semantic green, amber, cyan, or red for buttons, links, or decoration.
- **Don't** show status as a colored dot or colored text without the pill label.
- **Don't** introduce extra font families, gradients, illustrations, or spacing values outside the 8dp scale.
- **Don't** nest cards inside cards or place more than one filled primary button in the same view.
