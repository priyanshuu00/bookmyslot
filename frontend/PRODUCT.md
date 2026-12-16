# Product

<!-- impeccable:product-schema 1 -->

## Platform

android

## Stack

Flutter (Dart) with Material 3 (`material_ui`) and `provider` for state management. Talks to the existing Express + Prisma/Postgres backend in `../backend` (Dio wiring lands in Phase 6; Phase 5 uses in-memory mock providers). Decided by the Phase 5 brief.

## Users

Two roles, confirmed in the Phase 5 brief:

- **Regular Users:** register, log in, browse available appointment slots, book a slot, cancel their own booking, and view upcoming and past (history) bookings.
- **Admins:** log in with admin credentials, create slots, edit unbooked slots, delete slots that have no bookings, and view all bookings across users.

Assumption (inferred, not explicitly confirmed): the primary device is a phone, so layouts must work at compact widths first and scale cleanly to tablet/web.

## Product Purpose

BookMySlot is an appointment-slot booking app. People who need an appointment see which time slots are open and claim one; an admin keeps the calendar of slots accurate. Success means a user can go from opening the app to a confirmed booking in a few clear steps, and an admin can keep slots up to date without ever breaking an existing booking.

## Positioning

A focused single-purpose slot booker: one list of available slots, one booking action, and clear status feedback. No calendars, payments, or multi-service catalogs in Phase 5.

## Operating Context

- Mobile-first Flutter client consuming the BookMySlot REST API.
- Backend rules already fixed (see `../backend`): roles `USER`/`ADMIN`; slot statuses `AVAILABLE`/`BOOKED`; booking statuses `CONFIRMED`/`CANCELLED`; dates `YYYY-MM-DD`; times 24-hour `HH:MM`; a booking flips its slot to `BOOKED`; cancelling flips the slot back to `AVAILABLE`; booked slots cannot be edited; slots with any bookings (even cancelled ones) cannot be deleted.
- Phase 5 runs entirely on in-memory mock data for UI testing before real API integration.

## Capabilities and Constraints

- Authentication: register (name, email, password), login, logout, session user with role; a demo toggle signs in as `USER` or `ADMIN` for Phase 5 testing.
- Slots: list/filter, create, edit (only when not booked), delete (only when `hasBookings` is false).
- Bookings: book an available slot, cancel an own booking (admin may cancel any), list upcoming and history for the current user, list all bookings for admins.
- Constraints: Material 3 only, no extra UI packages beyond `provider`, beginner-friendly code, no persisted session or token storage yet (Phase 6).
- Not in Phase 5: real API calls, token persistence, push notifications, payments.

## Evidence on Hand

- Backend API contract and Prisma schema in `../backend` (`prisma/schema.prisma`, `controllers/*.js`, `routes/*.js`).
- No existing brand assets, logos, copy deck, or real user data; all mock names, emails, and slots are fabricated for development.

## Product Principles

1. **Show the slot's state before anything else.** Availability is the fact users came for.
2. **Mirror the backend's rules in the client.** If the API would reject an edit, delete, or booking, the UI must explain why first.
3. **One primary action per screen.** Book, sign in, or save; everything else is secondary.
4. **Errors say what went wrong and how to recover.** Plain language, shown next to the action that failed.
5. **Stay small and readable.** Phase 6 swaps mock provider calls for Dio calls without rewriting screens.

## Accessibility & Inclusion

Assumption (inferred from the high-contrast Material 3 brief): WCAG AA text contrast (4.5:1 body, 3:1 large text and UI borders), 48dp minimum touch targets, visible focus states, and status never communicated by color alone (badges carry text labels).
