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

  test "the same name can be used on different events", context do
    %{event: event} = context

    other_event =
      Events.create_event(%{title: "beer factory", duration: 30, start: ~N[2021-02-01 20:00:00]})

    Bookings.create_booking(event.id, %{first_name: "John", last_name: "Smith"})
    result = Bookings.create_booking(other_event.id, %{first_name: "John", last_name: "Smith"})

    assert {:ok, _booking} = result
  end
end
