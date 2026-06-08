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

## Assumptions
- **"Name" = first + last name**, compared **case-insensitively** ("John Smith" == "john smith").
- **Duplicate detection lives in the DB** (unique index) rather than a pre-check query, so it's
  race-safe; the changeset turns the constraint violation into a readable error.
- The PRD's "New Booking CTA on calendar **or** event detail page" is satisfied with a single
  modal opened from the calendar — there is no separate detail route yet.
- Cancelled/deleted bookings are out of scope here (PRD §4), so no soft-delete.

## Prioritization
- Built §1 end-to-end plus just enough of §2 (the booking list) to prove the create flow.
- Skipped §3 (Edit) and §4 (Cancel) to keep a focused, working, tested slice per the PRD's
  "don't build everything" guidance. The mutation/resolver/modal structure is set up so
  `updateBooking` / `deleteBooking` would slot in cleanly.

## Trade-offs / what I'd do differently with more time
- **Optimistic update vs. refetch:** the new booking is appended to local tracked state. The
  `events` query uses `network-only` so a manual refresh stays consistent, but I'd normalize
  via the Apollo cache (or a dedicated `bookings(eventId)` query) instead of threading nested
  data through the events query.
- **Dedicated event detail route** for deep-linking/refresh, rather than calendar-only modal.
- **Form ergonomics:** richer inline field-level validation and a confirmation toast component.
- **Test config:** I pointed `config/test.exs` at the same Postgres credentials/port as
  `config/dev.exs` (root/123 on 5435) so the suite runs against the provided Docker DB.
