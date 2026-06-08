defmodule Peek.BookingsTest do
  use Peek.DataCase, async: true

  alias Peek.Events
  alias Peek.Bookings

  setup do
    event =
      Events.create_event(%{title: "wine factory", duration: 30, start: ~N[2021-01-01 20:00:00]})

    {:ok, event: event}
  end

  test "can create a booking", context do
    %{event: event} = context

    result = Bookings.create_booking(event.id, %{first_name: "John", last_name: "Smith"})

    assert {:ok, booking} = result
    assert %{first_name: "John", last_name: "Smith"} = booking
  end

  test "can create a booking and query bookings for that event", context do
    %{event: event} = context
    Bookings.create_booking(event.id, %{first_name: "John", last_name: "Smith"})

    bookings = Bookings.get_bookings(event.id)

    assert {:ok, [booking]} = bookings
    assert %{first_name: "John", last_name: "Smith"} = booking
  end

  test "can't create a booking if the event doesn't exist" do
    result = Bookings.create_booking(1042, %{first_name: "John", last_name: "Smith"})

    assert {:error, _} = result
  end

  test "can create a booking with notes", context do
    %{event: event} = context

    result =
      Bookings.create_booking(event.id, %{
        first_name: "John",
        last_name: "Smith",
        notes: "Vegetarian, party of 4"
      })

    assert {:ok, booking} = result
    assert booking.notes == "Vegetarian, party of 4"
  end

  test "can't create two bookings with the same name on the same event", context do
    %{event: event} = context
    Bookings.create_booking(event.id, %{first_name: "John", last_name: "Smith"})

    result = Bookings.create_booking(event.id, %{first_name: "John", last_name: "Smith"})

    assert {:error, %Ecto.Changeset{} = changeset} = result
    refute changeset.valid?
    assert errors_on(changeset)[:first_name]
  end

  test "duplicate name check is case-insensitive", context do
    %{event: event} = context
    Bookings.create_booking(event.id, %{first_name: "John", last_name: "Smith"})

    result = Bookings.create_booking(event.id, %{first_name: "john", last_name: "smith"})

    assert {:error, %Ecto.Changeset{}} = result
  end

  test "can update a booking's fields", context do
    %{event: event} = context
    {:ok, booking} = Bookings.create_booking(event.id, %{first_name: "John", last_name: "Smith"})

    result =
      Bookings.update_booking(booking.id, %{
        first_name: "Jonathan",
        last_name: "Smithson",
        notes: "Allergic to nuts"
      })

    assert {:ok, updated} = result
    assert updated.id == booking.id
    assert updated.first_name == "Jonathan"
    assert updated.last_name == "Smithson"
    assert updated.notes == "Allergic to nuts"
  end

  test "can't update a booking that doesn't exist" do
    result = Bookings.update_booking(1042, %{first_name: "John", last_name: "Smith"})

    assert {:error, _} = result
  end

  test "can't update a booking to clash with another name on the same event", context do
    %{event: event} = context
    Bookings.create_booking(event.id, %{first_name: "John", last_name: "Smith"})
    {:ok, jane} = Bookings.create_booking(event.id, %{first_name: "Jane", last_name: "Doe"})

    result = Bookings.update_booking(jane.id, %{first_name: "John", last_name: "Smith"})

    assert {:error, %Ecto.Changeset{}} = result
  end

  test "can save a booking edit without changing its name", context do
    %{event: event} = context
    {:ok, booking} = Bookings.create_booking(event.id, %{first_name: "John", last_name: "Smith"})

    result =
      Bookings.update_booking(booking.id, %{
        first_name: "John",
        last_name: "Smith",
        notes: "Updated notes"
      })

    assert {:ok, updated} = result
    assert updated.notes == "Updated notes"
  end

  test "cancelling a booking soft-deletes it (status + timestamp) and hides it", context do
    %{event: event} = context
    {:ok, booking} = Bookings.create_booking(event.id, %{first_name: "John", last_name: "Smith"})

    result = Bookings.cancel_booking(booking.id)

    assert {:ok, cancelled} = result
    assert cancelled.id == booking.id
    assert cancelled.status == "cancelled"
    assert cancelled.cancelled_at != nil
    # The row is retained in the DB but no longer appears in the active list.
    assert {:ok, []} = Bookings.get_bookings(event.id)
    assert Bookings.get_booking(booking.id) != nil
  end

  test "can't cancel a booking that doesn't exist" do
    result = Bookings.cancel_booking(1042)

    assert {:error, _} = result
  end

  test "the same name can be re-booked after the original is cancelled", context do
    %{event: event} = context
    {:ok, booking} = Bookings.create_booking(event.id, %{first_name: "John", last_name: "Smith"})
    Bookings.cancel_booking(booking.id)

    result = Bookings.create_booking(event.id, %{first_name: "John", last_name: "Smith"})

    assert {:ok, _booking} = result
  end

  test "updating a cancelled booking is refused with its cancellation time", context do
    %{event: event} = context
    {:ok, booking} = Bookings.create_booking(event.id, %{first_name: "John", last_name: "Smith"})
    {:ok, cancelled} = Bookings.cancel_booking(booking.id)

    result =
      Bookings.update_booking(booking.id, %{first_name: "Jonathan", last_name: "Smith"})

    assert {:error, {:booking_cancelled, cancelled_at}} = result
    assert cancelled_at == cancelled.cancelled_at
    # Nothing was persisted — the booking stays cancelled and unchanged.
    reloaded = Bookings.get_booking(booking.id)
    assert reloaded.status == "cancelled"
    assert reloaded.first_name == "John"
  end

  test "reverting reactivates a cancelled booking and applies the edit", context do
    %{event: event} = context
    {:ok, booking} = Bookings.create_booking(event.id, %{first_name: "John", last_name: "Smith"})
    Bookings.cancel_booking(booking.id)

    result =
      Bookings.update_booking(
        booking.id,
        %{first_name: "Jonathan", last_name: "Smith", notes: "Back on"},
        revert_cancellation: true
      )

    assert {:ok, restored} = result
    assert restored.status == "active"
    assert restored.cancelled_at == nil
    assert restored.first_name == "Jonathan"
    assert restored.notes == "Back on"
    # It shows up in the active list again.
    assert {:ok, [active]} = Bookings.get_bookings(event.id)
    assert active.id == booking.id
  end

  test "reverting is blocked if the name now clashes with an active booking", context do
    %{event: event} = context
    {:ok, booking} = Bookings.create_booking(event.id, %{first_name: "John", last_name: "Smith"})
    Bookings.cancel_booking(booking.id)
    # Someone re-booked the freed-up name while the original was cancelled.
    Bookings.create_booking(event.id, %{first_name: "John", last_name: "Smith"})

    result =
      Bookings.update_booking(
        booking.id,
        %{first_name: "John", last_name: "Smith"},
        revert_cancellation: true
      )

    assert {:error, %Ecto.Changeset{}} = result
  end

  test "the same name can be used on different events", context do
    %{event: event} = context

    other_event =
      Events.create_event(%{title: "beer factory", duration: 30, start: ~N[2021-02-01 20:00:00]})

    Bookings.create_booking(event.id, %{first_name: "John", last_name: "Smith"})
    result = Bookings.create_booking(other_event.id, %{first_name: "John", last_name: "Smith"})

    assert {:ok, _booking} = result
  end
end
