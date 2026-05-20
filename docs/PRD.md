# PRD: Event Booking Management

## Background & Context

Tour operators need a simple way to manage bookings for their events. Currently, they can see their event schedule, but there's no mechanism to create, view, or manage bookings directly in Peek. Operators are forced to use external tools or spreadsheets to track reservations.

This release focuses on the core booking workflow: **create a booking, view it, and make edits**. We're starting simple to validate the feature before adding advanced capacity management features.

## Goals

1. Enable operators to create and manage bookings directly in Peek
2. Provide visibility into who is booked on each event
3. Allow operators to edit or cancel bookings as needed

## Scope

### In Scope

#### 1. Create a Booking with Notes
Operators can create a new booking for an event and include some notes in the booking details.

**Acceptance Criteria:**
- A "New Booking" call to action appears when viewing an event via the calendar or event detail page
- Bookings can be associated with an individual event (1 event can have many bookings, but bookings can only belong to 1 event)
- Bookings can now include optional notes in addition to the customer name
- Clicking that call to action triggers a form to create a booking
- Form shows the event's date, time, and duration (read-only context)
- Form fields:
  - First name (required, text)
  - Last name (required, text)
  - Notes (optional, text)
- If a booking already exists with a given name, that same name can not be added twice to the same event
- On submission, the booking is created and persisted to the database if there are no other booking with the same name
- On submission, the booking throws a descriptive error if there is another booking on that event with the same name
- Success or error feedback is shown to the operator
- The booking list updates to include the new booking

#### 2. View Bookings for an Event
Operators can see all bookings associated with an event.

**Acceptance Criteria:**
- Clicking an event in the calendar (or navigating to an event detail page) shows:
  - Event details: title, date, time, duration
  - A list of all bookings for that event
  - Each booking displays: first name, last name, notes (if present)
- The list is read-only (no inline editing; see "Edit Booking" below)

#### 3. Edit a Booking
Operators can update booking details after creation.

**Acceptance Criteria:**
- Each booking in the list has an "Edit" button or is clickable
- Clicking "Edit" opens a form pre-populated with the booking's current data (first name, last name, notes)
- Operator can modify any field
- On save, changes are persisted to the database
- List updates to reflect the changes
- Success or error feedback is shown

#### 4. Cancel a Booking
Operators can remove a booking if a guest cancels.

**Acceptance Criteria:**
- Each booking has a "Cancel" button
- Clicking it removes the booking from the event
- Confirmation dialog (optional but recommended)
- Booking no longer shows for the event
- List updates immediately

### Out of Scope (for this release)

- Capacity fields on events and overbooking prevention
- Guest count per booking (bookings are 1-per-guest; multi-party bookings can be handled via notes)
- Rescheduling to another event
- Revenue tracking or pricing fields
- Email notifications
- Bulk operations (import/export bookings)

## Success Criteria

- Operators can create a booking in under 30 seconds
- A booking can be edited without re-entering all data
- Bookings persist across sessions
- The user experience feels intentional and polished
- All CRUD operations have clear feedback (success/error messages)

## Open Questions

- Should we show a confirmation dialog before cancelling a booking?
- Should cancelled bookings remain in the database (marked as cancelled) or be hard-deleted?
- Should the booking list show creation/modification timestamps?
- How should we handle the case where an operator tries to edit a booking that was just cancelled by another user?

---

This scopes the feature to a solid, shippable MVP that establishes the booking workflow without overcomplicating the system. Once this is live and validated, we can layer on capacity management and operator dashboards in future iterations.
