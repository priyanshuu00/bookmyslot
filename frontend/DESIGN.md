---
name: BookMySlot
description: High-contrast Material 3 interface for finding, booking, and managing appointment slots.
colors:
  primary: "#2F43B8"
  on-primary: "#FFFFFF"
  primary-container: "#DDE1FF"
  on-primary-container: "#0E1B66"
  surface: "#FCFCFF"
  surface-container: "#F1F2F9"
  surface-container-high: "#E9EAF2"
  on-surface: "#1A1B22"
  on-surface-variant: "#45464F"
  outline: "#6A6B75"
  outline-variant: "#C5C6D0"
  error: "#B3261E"
  error-container: "#FFDAD6"
  on-error-container: "#410002"
  available: "#146C43"
  available-container: "#D5F5E3"
  booked: "#8A5300"
  booked-container: "#FFE3B8"
  cancelled: "#B3261E"
  cancelled-container: "#FFDAD6"
typography:
  display:
    fontFamily: "Roboto, system-ui, sans-serif"
    fontSize: "36px"
    fontWeight: 700
    lineHeight: 1.15
    letterSpacing: "-0.5px"
  headline:
    fontFamily: "Roboto, system-ui, sans-serif"
    fontSize: "28px"
    fontWeight: 700
    lineHeight: 1.2
    letterSpacing: "-0.25px"
  title:
    fontFamily: "Roboto, system-ui, sans-serif"
    fontSize: "22px"
    fontWeight: 600
    lineHeight: 1.3
  subtitle:
    fontFamily: "Roboto, system-ui, sans-serif"
    fontSize: "16px"
    fontWeight: 600
    lineHeight: 1.4
  body:
    fontFamily: "Roboto, system-ui, sans-serif"
    fontSize: "16px"
    fontWeight: 400
    lineHeight: 1.5
  body-small:
    fontFamily: "Roboto, system-ui, sans-serif"
    fontSize: "14px"
    fontWeight: 400
    lineHeight: 1.5
  label:
    fontFamily: "Roboto, system-ui, sans-serif"
    fontSize: "15px"
    fontWeight: 600
    lineHeight: 1.2
    letterSpacing: "0.1px"
  badge:
    fontFamily: "Roboto, system-ui, sans-serif"
    fontSize: "12px"
    fontWeight: 700
    lineHeight: 1.2
    letterSpacing: "0.4px"
rounded:
  sm: "8px"
  md: "12px"
  lg: "20px"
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
    backgroundColor: "{colors.surface}"
    textColor: "{colors.primary}"
    typography: "{typography.label}"
    rounded: "{rounded.md}"
    height: "52px"
  button-text:
    textColor: "{colors.primary}"
    typography: "{typography.label}"
    height: "48px"
  input:
    backgroundColor: "{colors.surface-container}"
    textColor: "{colors.on-surface}"
    typography: "{typography.body}"
    rounded: "{rounded.md}"
    padding: "16px"
  card-slot:
    backgroundColor: "{colors.surface}"
    textColor: "{colors.on-surface}"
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

BookMySlot is used in a hurry, often one-handed on a phone: someone checks what is open and claims a slot, or an admin scans a day and fixes it. The interface behaves like a clean, well-printed timetable: neutral paper surfaces, one confident cobalt accent for action, and status colors that read correctly at a glance and in bright daylight. Every screen is a calm vertical stack: title, short context line, form or list, one primary button.

Material 3 provides the components and structure (filled, outlined, and text buttons; filled text fields; outlined cards; segmented controls; app bars). The visual world comes from precise, high-contrast tokens layered on top: deep ink text on cool near-white surfaces, 1px outline borders instead of shadows, and pill badges for slot and booking status. No gradients, no decorative imagery, no nested cards, no custom UI packages.

**Key Characteristics:**

- High-contrast light scheme: primary text at ~16.8:1, secondary text at ~9:1 on surface.
- One cobalt accent for actions and focus; green, amber, and red are reserved for status.
- Flat, bordered surfaces (1px outline) with rounded 12px corners; no drop shadows.
- 8dp spacing rhythm with 16dp gutters and 24dp section separation.
- Text labels always accompany status color.

## Colors

A high-contrast cool palette: cobalt ink for action, cool paper neutrals, and three unambiguous semantic tones (green available, amber booked/confirmed, red cancelled).

### Primary

- **Cobalt Ink** (#2F43B8): Primary buttons, text buttons, links, focused input borders, and selected segmented-control segments. 8.0:1 against white.
- **Paper White** (#FFFFFF): Text and icons on primary and error fills.
- **Pale Periwinkle** (#DDE1FF): Primary containers such as the login brand mark and selected tonal surfaces.
- **Midnight Indigo** (#0E1B66): Text and icons on Pale Periwinkle (11.9:1).

### Neutral

- **Cool Paper** (#FCFCFF): Scaffold and card surface. Never pure white, so cards and inputs separate softly from the page.
- **Fog Fill** (#F1F2F9): Filled input backgrounds and quiet containers.
- **Mist Layer** (#E9EAF2): Highest neutral container, pressed/selected tonal states.
- **Ink** (#1A1B22): Headlines, titles, body copy, slot times. 16.8:1 on Cool Paper.
- **Slate Ink** (#45464F): Secondary text, helper text, field labels, hints. 9.2:1 on Cool Paper.
- **Steel Line** (#6A6B75): Input borders and meaningful outlines. Meets 3:1 non-text contrast.
- **Hairline** (#C5C6D0): Card borders, dividers, decorative strokes.

### Semantic

- **Available** — **Leaf Green** (#146C43) on **Mint Wash** (#D5F5E3): `AVAILABLE` slot badges. 5.5:1.
- **Booked / Confirmed** — **Amber Ink** (#8A5300) on **Amber Wash** (#FFE3B8): `BOOKED` slot badges and `CONFIRMED` booking badges. 5.1:1.
- **Cancelled / Error** — **Signal Red** (#B3261E) on **Blush Wash** (#FFDAD6): `CANCELLED` booking badges and error banners. Deep Maroon (#410002) is used for error banner text (contrast on Blush Wash). 5.1:1 for Signal Red on its wash; 6.5:1 on white.

### Named Rules

**The One Blue Action Rule.** Cobalt Ink is only for interactive action and focus. Never use blue to mean a status.

**The Text-First Status Rule.** Status is always a colored pill with a text label (`Available`, `Booked`, `Confirmed`, `Cancelled`). Color never carries meaning alone.

## Typography

**Display / Body / Label Fonts:** Roboto via the Material 3 default type scale (system sans fallback). Roboto keeps numeric times and dates legible and tabular-friendly at small sizes; hierarchy comes from weight and size jumps, not from extra families.

### Hierarchy

- **Display** (displaySmall: 700, 36px, line-height 1.15, tracking -0.5px): Reserved for the brand name / largest welcome moment. Not used inside cards.
- **Headline** (headlineMedium: 700, 28px, line-height 1.2, tracking -0.25px): Screen titles such as "Welcome back" and "Create account".
- **Title** (titleLarge: 600, 22px, line-height 1.3): App bar titles and section headings.
- **Subtitle** (titleMedium: 600, 16px, line-height 1.4): Slot time ranges and emphasized row text.
- **Body** (bodyLarge: 400, 16px, line-height 1.5): Form input text and primary reading copy.
- **Body Small** (bodyMedium: 400, 14px, line-height 1.5): Supporting lines, slot dates, field helper/error text, error banner copy.
- **Label** (labelLarge: 600, 15px, line-height 1.2, tracking 0.1px): All buttons and segmented-control labels.
- **Badge** (labelSmall: 700, 12px, line-height 1.2, tracking 0.4px): Status badge labels only.

## Layout

Single-column vertical flow on all widths. Content sits in a centered column capped at 440px for auth forms; page gutters are 16dp on phones and 24dp on wider screens. Forms scroll inside a `SafeArea` + `SingleChildScrollView` so the keyboard never covers the primary button.

Spacing follows an 8dp base grid (`8 / 16 / 24 / 32`): 8dp between tightly related elements (badge to text, label to field), 16dp between fields and card padding, 24dp between major groups/blocks, 32dp for large empty-state or top-of-screen breathing room. Touch targets are at least 48dp high, and primary buttons are 52dp high.

## Elevation & Depth

Flat by default. Depth comes from tonal surfaces (Cool Paper on Fog Fill) and 1px Hairline borders, not shadows. Cards, inputs, and buttons carry `elevation: 0`; app bars do not tint or lift on scroll. Error banners are flat Blush Wash fills with a 1px border-free edge and 12px corners.

**Shadow Vocabulary:** None. Do not introduce drop shadows in Phase 6 without updating this document.

## Shapes

- **Small (8px):** Compact chips, icon buttons, and inner badges inside dense surfaces.
- **Medium (12px):** Buttons, text fields, cards, error banners, segmented controls — the default corner for almost everything.
- **Large (20px):** Brand mark container on the auth screens.
- **Pill (999px):** Status badges only.

Borders are 1px Hairline (#C5C6D0) on cards and 1px Steel Line (#6A6B75) on enabled inputs, thickening to 2px Cobalt Ink when focused and 2px Signal Red when in error.

## Components

**Buttons** — Warm, direct, and large enough for thumbs. Primary buttons are filled Cobalt Ink with Paper White label text, 52dp high, 12px corners, full width inside forms; hover/pressed darken via Material state layers; focus shows a Cobalt Ink ring; disabled is Mist Layer fill with Slate Ink text at reduced emphasis. Outlined buttons (demo sign-in, secondary actions) use Cool Paper fill, 1.5px Cobalt Ink border, Cobalt Ink label, 52dp high. Text buttons (navigate to register, sign out) use Cobalt Ink label, 48dp minimum height, no fill. While loading, the label is replaced by a 20dp circular progress indicator and the button is disabled.

**Inputs** — Filled Fog Fill fields with 12px corners, 16dp inner padding, 16dp Body text. Labels sit above the field in Slate Ink Subtitle style (visible, not floating placeholders). Enabled border is 1px Steel Line; focused border is 2px Cobalt Ink; error border is 2px Signal Red with Body Small error text below. Password fields show a 48dp visibility toggle icon. Disabled fields use Mist Layer fill.

**Status Badges** — Pill-shaped pills (12px Bold label, 4dp × 12dp padding) with text and an 8dp leading dot or 14dp icon. Available/leaf green, Booked and Confirmed/amber, Cancelled/red as defined under Semantic colors. Never used as buttons.

**Slot Card** — A flat Cool Paper card with 1px Hairline border, 12px corners, 16dp padding. Left column: time range in Subtitle with en dash, 8dp gap, date below in Body Small Slate Ink. Right: StatusBadge aligned to the top-right. Optional trailing action/area sits below with 16dp top margin. No shadow, no nested card.

**Error Banner** — Full-width Blush Wash box, 12px corners, 16dp padding, 16dp gap between a 20dp Signal Red error icon and Body Small Deep Maroon text. Appears directly above the form it refers to and is announced to screen readers as a live region.

**Auth Screens** — Centered 440px column: brand mark (56dp Pale Periwinkle rounded square with a 28dp Cobalt Ink calendar icon), Display brand name, Headline welcome, one line of Body Small context, error banner (when present), stacked fields, full-width primary button, and a text-button link to the sibling auth screen. The login screen adds a demo block: a labeled USER/ADMIN segmented control and an outlined "Sign in with demo account" button.

**Navigation / App Bar** — Flat Cool Paper app bar with Ink title in Title style and 24dp horizontal padding, no shadow. Primary screens use Material `AppBar` actions for sign out; pushed screens (register) keep the standard back button.

## Do's and Don'ts

### Do:

- **Do** keep body text at Ink (#1A1B22) on Cool Paper (#FCFCFF) and secondary text at Slate Ink (#45464F) — 4.5:1 is the floor, not the target.
- **Do** use Cobalt Ink (#2F43B8) for exactly one primary action per screen.
- **Do** pair every status color with its text label via `StatusBadge` using the semantic pairs (Available #146C43/#D5F5E3, Booked & Confirmed #8A5300/#FFE3B8, Cancelled #B3261E/#FFDAD6).
- **Do** space with 8dp multiples (8/16/24/32) and use 16dp card and page padding.
- **Do** use 12px corners for buttons, inputs, and cards, and keep surfaces flat with 1px borders.
- **Do** validate fields on the client with the same rules as the backend (name ≥ 2 chars, valid email, password ≥ 6 chars on register).

### Don't:

- **Don't** use pure white (#FFFFFF) as the page background or add drop shadows/elevation to cards and app bars.
- **Don't** use semantic green, amber, or red for buttons, links, or decoration.
- **Don't** show status as a colored dot or colored text without the pill label.
- **Don't** introduce a second font family, gradients, illustrations, or spacing values outside the 8dp scale.
- **Don't** nest cards inside cards or place more than one filled primary button in the same view.
