# NOTES

## What I built

A complete vertical slice of **PRD §1 — "Create a Booking with Notes"**, plus the
minimal **§2 view** needed to satisfy "the booking list updates to include the new
booking."

Clicking an event on the calendar opens a detail modal that shows the event's date,
time, and duration (read-only), lists existing bookings, and exposes a **New Booking**
form (first name, last name, optional notes). On submit the booking is persisted via a
GraphQL mutation, the list updates immediately, and success/error feedback is shown.

### Backend (Elixir / Phoenix / Absinthe)
- **Migration `create_bookings`** — the `bookings` table had a schema but no migration.
  Added `first_name`, `last_name`, `notes` (text), `event_id` FK (`on_delete: :delete_all`),
  an index on `event_id`, and a **case-insensitive unique index** on
  `(event_id, lower(first_name), lower(last_name))` to enforce "no duplicate name per event"
  at the database level.
- **`Booking` schema** — added `notes`; added `unique_constraint` so the DB index surfaces
  as a friendly changeset error instead of a raw 500.
- **`BookingResolver`** — implemented `get_bookings/3` (was a `nil` stub) and added
  `create_booking/3`, which formats changeset errors into a descriptive message.
- **GraphQL schema** — added a `createBooking` mutation; added `id` and `notes` to the
  `:booking` object.

### Frontend (Ember / TypeScript / Apollo)
- Extended the `events` query to fetch nested `bookings`; added an `event(id)` query for the
  detail page and a `createBooking` mutation, all exposed via `ApolloService`.
- Extracted a shared **`<EventBookings>`** component (event details + bookings list + New
  Booking form + feedback) used by both the calendar modal and the detail page so the two
  surfaces behave identically.
- Calendar click opens a quick-view modal; the modal links to a dedicated detail route at
  **`/events/:event_id`** (`event` route/controller/template) — satisfying the PRD's
  "calendar or event detail page" requirement.
- After a create, the parent re-fetches (`network-only`) so the persisted booking appears in
  the list and survives closing/reopening.

### Tests
- `mix test` → 11 passing. Added context tests (notes, duplicate-name, case-insensitivity,
  same name across different events) and GraphQL mutation tests (create, duplicate error,
  booking appears in the event list).

---

## Step 1 — "Create a Booking with Notes": complete rundown

Every acceptance criterion from PRD §1, mapped to exactly what was implemented and where.

| # | Acceptance criterion | Status | Implementation |
|---|----------------------|--------|----------------|
| 1 | "New Booking" CTA appears when viewing an event | ✅ | A `+ New Booking` button renders in the event modal opened from the calendar (`client/app/templates/index.hbs`). Single modal serves as the "event detail" surface — no separate route yet. |
| 2 | Bookings belong to one event; an event has many | ✅ | `bookings.event_id` FK → `peek_events` with `on_delete: :delete_all` (`server/priv/repo/migrations/20260608120000_create_bookings.exs`); `event.bookings` resolves the list. |
| 3 | Bookings can include optional notes | ✅ | `notes :text` column + `notes` in the schema `cast` (`server/lib/peek/bookings/booking.ex`), exposed on the GraphQL `:booking` object and the form. |
| 4 | Clicking the CTA triggers a create form | ✅ | `toggleBookingForm` action reveals the inline form (`client/app/controllers/index.ts`). |
| 5 | Form shows event date, time, duration (read-only) | ✅ | Modal header renders `selectedEventDate`, `formatTimeOnly`, and `duration` as static text — no inputs. |
| 6 | Fields: first name (req), last name (req), notes (opt) | ✅ | Three fields with `required` on first/last name; notes is a free-text `<textarea>`. |
| 7 | Same name cannot be added twice to the same event | ✅ | Case-insensitive unique index on `(event_id, lower(first_name), lower(last_name))` + `unique_constraint` in the changeset. |
| 8 | On submit, persist if no duplicate exists | ✅ | `createBooking` mutation → `BookingResolver.create_booking/3` → `Bookings.create_booking/2` → `Repo.insert`. |
| 9 | On submit, throw a descriptive error on duplicate | ✅ | Constraint violation becomes changeset error `"a booking with this name already exists for this event"`, formatted by `changeset_error_message/1` and returned as a GraphQL error. |
| 10 | Success or error feedback shown to operator | ✅ | `feedback` tracked state renders a green success / red error banner in the modal (`data-test-feedback`). |
| 11 | Booking list updates to include the new booking | ✅ | On success the booking is appended to the tracked `bookings` array; the list re-renders immediately (optimistic). |

### Request flow (end to end)
1. Operator clicks an event → `selectEvent` sets `selectedEvent` and seeds `bookings` from the event's nested data.
2. Operator clicks **+ New Booking**, fills the form, submits → `submitBooking` trims input, runs required-field validation, then calls `ApolloService.createBooking`.
3. Apollo sends the `CreateBooking` mutation (`client/app/gql/mutations/create-booking.graphql`) to `/api`.
4. Absinthe routes to `BookingResolver.create_booking/3`, which calls the `Peek.Bookings` context.
5. `Repo.insert` either returns `{:ok, booking}` or a changeset error (e.g. duplicate name).
6. Resolver returns the booking or a descriptive error string.
7. Client appends the booking to the list and shows a success banner — or renders the error message and keeps the form open.

### Files touched for Step 1
**Backend**
- `server/priv/repo/migrations/20260608120000_create_bookings.exs` (new)
- `server/lib/peek/bookings/booking.ex` — `notes` field + `unique_constraint`
- `server/lib/peek_web/resolvers/booking_resolver.ex` — `get_bookings/3`, `create_booking/3`, error formatting
- `server/lib/peek_web/schema/schema.ex` — `createBooking` mutation, `id`/`notes` on `:booking`
- `server/config/test.exs` — point test DB at the provided Docker Postgres

**Frontend**
- `client/app/gql/queries/events.graphql` — nested `bookings`
- `client/app/gql/mutations/create-booking.graphql` (new) + `.d.ts`
- `client/app/services/apollo-service.ts` — `createBooking` method, `Booking` type
- `client/app/controllers/index.ts` — modal/form state and actions
- `client/app/templates/index.hbs` — event detail + booking modal

**Tests**
- `server/test/peek/bookings_test.exs` — notes, duplicate-name, case-insensitivity, cross-event
- `server/test/peek_web/booking_mutation_test.exs` (new) — create, duplicate error, list-includes-new-booking

### Verification
- `mix test` → **11 tests, 0 failures**.
- `eslint`, `prettier`, `ember-template-lint`, and `tsc --noEmit` clean on all changed files.

---

## Step 3 — "Edit a Booking": complete rundown

Every acceptance criterion from PRD §3, mapped to what was implemented and where.
Because both the calendar modal and the `/events/:event_id` detail page render the
shared **`<EventBookings>`** component, this single change covers **both surfaces**.

| # | Acceptance criterion | Status | Implementation |
|---|----------------------|--------|----------------|
| 1 | Each booking is clickable / has an Edit button | ✅ | Per-booking **Edit** button in the bookings list (`client/app/components/event-bookings.hbs`, `data-test-edit-booking`). |
| 2 | Edit opens a form pre-populated with current data | ✅ | `startEdit(booking)` seeds `editFirstName`/`editLastName`/`editNotes` from the booking; the inline edit form replaces that row's display. |
| 3 | Operator can modify any field | ✅ | First name, last name, and notes inputs bound via `updateEditField`. |
| 4 | On save, changes are persisted to the DB | ✅ | `updateBooking` mutation → `BookingResolver.update_booking/3` → `Bookings.update_booking/2` → `Repo.update`. |
| 5 | List updates to reflect the changes | ✅ | On success the edit form closes and `onChanged()` re-fetches (`network-only`), so both modal and detail page show fresh data. |
| 6 | Success or error feedback is shown | ✅ | Reuses the `feedback` banner; duplicate-name clashes surface the same descriptive constraint error as create. |

Duplicate-name protection carries over for free: the unique index excludes the row's
own values, so saving an edit without renaming is fine, while renaming to clash with
another booking on the same event returns "A booking with this name already exists…".

### Files touched for Step 3
**Backend**
- `server/lib/peek/bookings.ex` — `get_booking/1`, `update_booking/2`
- `server/lib/peek_web/resolvers/booking_resolver.ex` — `update_booking/3`
- `server/lib/peek_web/schema/schema.ex` — `updateBooking` mutation

**Frontend**
- `client/app/gql/mutations/update-booking.graphql` (new) + `.d.ts`
- `client/app/services/apollo-service.ts` — `updateBooking` method
- `client/app/components/event-bookings.ts` — edit state + actions (`startEdit`, `cancelEdit`, `updateEditField`, `submitEdit`)
- `client/app/components/event-bookings.hbs` — inline per-booking edit form

**Tests**
- `server/test/peek/bookings_test.exs` — update fields, missing booking, clash, edit-without-rename
- `server/test/peek_web/booking_mutation_test.exs` — update mutation, clash error

### Verification
- `mix test` → **17 tests, 0 failures**.
- `eslint`, `ember-template-lint`, and `tsc --noEmit` clean on changed files.

---

## Step 4 — "Cancel a Booking": complete rundown

Every acceptance criterion from PRD §4, mapped to what was implemented and where.
Like Step 3, the shared **`<EventBookings>`** component means this covers **both**
the calendar modal and the `/events/:event_id` detail page.

**Cancellation is a soft-delete:** the row is retained in the DB, flagged
`status = "cancelled"` with a `cancelled_at` timestamp, and excluded from the event's
active booking list — so history is preserved while the booking "no longer shows."

| # | Acceptance criterion | Status | Implementation |
|---|----------------------|--------|----------------|
| 1 | Each booking has a "Cancel" button | ✅ | Per-booking red **Cancel** button next to Edit (`client/app/components/event-bookings.hbs`, `data-test-cancel-booking`). |
| 2 | Clicking it removes the booking from the event | ✅ | `cancelBooking` mutation → `BookingResolver.cancel_booking/3` → `Bookings.cancel_booking/1` → `Booking.cancel_changeset/1` → `Repo.update` (sets `status`/`cancelled_at`). |
| 3 | Confirmation dialog | ✅ | A custom in-app confirm dialog (backdrop + white rounded panel, red "Cancel Booking" / "Keep Booking" actions) styled like the app's event modal, anchored to the top of the window where a native browser alert would appear (`data-test-cancel-dialog`). `requestCancel` opens it, `confirmCancel` runs the mutation, `dismissCancel`/backdrop closes it. |
| 4 | Booking no longer shows for the event | ✅ | `get_bookings/1` filters `status: "active"`; after cancel, `onChanged()` re-fetches (`network-only`) so the row drops out on both surfaces; if the row was mid-edit, the edit form is dismissed. |
| 5 | List updates immediately | ✅ | Same parent re-fetch; a green success banner ("Booking cancelled for …") confirms the action. |

Cancelling a non-existent booking returns a descriptive `"booking not found"` error
surfaced via the same `feedback` banner used by create/edit.

**Re-booking after cancel:** the duplicate-name unique index is now **partial**
(`WHERE status = 'active'`), so a guest who cancels can be re-booked under the same name
on the same event, while two *active* bookings still can't share a name.

### Files touched for Step 4
**Backend**
- `server/priv/repo/migrations/20260608130000_add_booking_cancellation.exs` (new) — `status` + `cancelled_at` columns; partial unique index scoped to active rows
- `server/lib/peek/bookings/booking.ex` — `status`/`cancelled_at` fields + `cancel_changeset/1`
- `server/lib/peek/bookings.ex` — `cancel_booking/1`; `get_bookings/1` filters active
- `server/lib/peek_web/resolvers/booking_resolver.ex` — `cancel_booking/3`
- `server/lib/peek_web/schema/schema.ex` — `cancelBooking` mutation; `status`/`cancelledAt` on `:booking`

**Frontend**
- `client/app/gql/mutations/cancel-booking.graphql` (new) + `.graphql.d.ts`
- `client/app/services/apollo-service.ts` — `cancelBooking` method; `status`/`cancelledAt` on `Booking` type
- `client/app/components/event-bookings.ts` — `requestCancel`/`confirmCancel`/`dismissCancel` actions + `pendingCancel` state (custom dialog, no native `window.confirm`)
- `client/app/components/event-bookings.hbs` — per-booking Cancel button + custom top-anchored confirmation dialog

**Tests**
- `server/test/peek/bookings_test.exs` — cancel sets status/timestamp & hides from list (row retained), cancel missing, re-book same name after cancel
- `server/test/peek_web/booking_mutation_test.exs` — cancel mutation (status `cancelled` + `cancelledAt`, gone from event list), missing-booking error

### Verification
- `mix test` → **22 tests, 0 failures**.
- `eslint`, `ember-template-lint`, and `tsc --noEmit` clean on changed files.

---

## Step 5 — "Restore-on-edit" (concurrent cancel vs. edit)

Handles the race where **operator A is editing a booking that operator B cancels**
in the meantime. Without this, A's "Save Changes" would silently write into a
soft-deleted row that never reappears (because `get_bookings` filters to active).

**Flow:** when A clicks **Save Changes**, the `updateBooking` mutation runs. If the
target row is now `status = "cancelled"`, the backend refuses the write and returns a
structured GraphQL error (`code: "BOOKING_CANCELLED"`, `cancelled_at`). The client
catches this and opens a confirmation dialog — same top-anchored styling as the Cancel
dialog — telling A the booking *was cancelled on {cancelled_at}* and that saving will
**restore it and bring it back**. Confirming re-sends the same edit with
`revertCancellation: true`, which reactivates the row (`status → active`,
`cancelled_at → nil`) **and** applies the edits in one update.

| Behaviour | Implementation |
|-----------|----------------|
| Refuse silent write to a cancelled row | `Bookings.update_booking/3` returns `{:error, {:booking_cancelled, cancelled_at}}` when the row is cancelled and `revert_cancellation` is not set. |
| Surface the cancellation time to the UI | Resolver maps that to an Absinthe error map `%{message, code: "BOOKING_CANCELLED", cancelled_at}`. |
| Confirm before restoring | `BookingCancelledError` (apollo-service) → `pendingRevert` drives a restore dialog (`data-test-revert-dialog`). |
| Restore + apply edit atomically | `revertCancellation: true` → changeset sets `status: "active", cancelled_at: nil` alongside the field changes in a single `Repo.update`. |
| Block restore if the name was re-taken | The active-scoped partial unique index still applies, so restoring into a now-duplicate name returns the usual "already exists" error. |

### Files touched for Step 5
**Backend**
- `server/lib/peek/bookings.ex` — `update_booking/3` with `revert_cancellation` opt; cancelled-row guard
- `server/lib/peek_web/resolvers/booking_resolver.ex` — `revert_cancellation` arg + `BOOKING_CANCELLED` structured error
- `server/lib/peek_web/schema/schema.ex` — `revert_cancellation` arg on `updateBooking`

**Frontend**
- `client/app/gql/mutations/update-booking.graphql` — `$revertCancellation` + `status`/`cancelledAt` in selection
- `client/app/services/apollo-service.ts` — `BookingCancelledError`, error detection, `revertCancellation` passthrough
- `client/app/components/event-bookings.ts` — `pendingRevert` state, `saveEdit/confirmRevert/dismissRevert`, `formattedCancelledAt`
- `client/app/components/event-bookings.hbs` — restore-confirmation dialog

**Tests**
- `server/test/peek/bookings_test.exs` — refuse-update, revert-restores-and-edits, revert-blocked-on-clash
- `server/test/peek_web/booking_mutation_test.exs` — `BOOKING_CANCELLED` signal (with `cancelled_at`), revert restores via GraphQL

### Verification
- `mix test` → **27 tests, 0 failures**.
- `eslint`, `ember-template-lint` clean on changed files.

---

## Assumptions
- **"Name" = first + last name**, compared **case-insensitively** ("John Smith" == "john smith").
- **Duplicate detection lives in the DB** (unique index) rather than a pre-check query, so it's
  race-safe; the changeset turns the constraint violation into a readable error.
- The PRD's "New Booking CTA on calendar **or** event detail page" is satisfied with a single
  modal opened from the calendar — there is no separate detail route yet.
- Cancelling a booking is a **soft-delete**: the row is kept and flagged
  `status = "cancelled"` with a `cancelled_at` timestamp, so cancellations are auditable
  and recoverable. The active-only `get_bookings` filter is what makes it "no longer show."
- The duplicate-name unique index is **partial** (`WHERE status = 'active'`) so a cancelled
  guest can re-book under the same name without tripping the constraint.

## Prioritization
- Built §1 end-to-end first plus just enough of §2 (the booking list) to prove the create
  flow, then layered §3 (Edit) and §4 (Cancel) onto the same shared component.
- The create → edit → cancel mutations all share one resolver/changeset-error path and one
  `<EventBookings>` component, so each new operation slotted in cleanly across both surfaces.

## Trade-offs / what I'd do differently with more time
- **Optimistic update vs. refetch:** the new booking is appended to local tracked state. The
  `events` query uses `network-only` so a manual refresh stays consistent, but I'd normalize
  via the Apollo cache (or a dedicated `bookings(eventId)` query) instead of threading nested
  data through the events query.
- **Dedicated event detail route** for deep-linking/refresh, rather than calendar-only modal.
- **Form ergonomics:** richer inline field-level validation and a confirmation toast component.
- **Test config:** I pointed `config/test.exs` at the same Postgres credentials/port as
  `config/dev.exs` (root/123 on 5435) so the suite runs against the provided Docker DB.
