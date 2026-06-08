defmodule PeekWeb.BookingMutationTest do
  use PeekWeb.ConnCase, async: true

  alias Peek.Events
  alias Peek.Bookings

  @mutation """
  mutation CreateBooking($eventId: ID!, $firstName: String!, $lastName: String!, $notes: String) {
    createBooking(eventId: $eventId, firstName: $firstName, lastName: $lastName, notes: $notes) {
      id
      firstName
      lastName
      notes
    }
  }
  """

  @update_mutation """
  mutation UpdateBooking($id: ID!, $firstName: String!, $lastName: String!, $notes: String) {
    updateBooking(id: $id, firstName: $firstName, lastName: $lastName, notes: $notes) {
      id
      firstName
      lastName
      notes
    }
  }
  """

  @revert_mutation """
  mutation UpdateBooking($id: ID!, $firstName: String!, $lastName: String!, $notes: String, $revertCancellation: Boolean) {
    updateBooking(id: $id, firstName: $firstName, lastName: $lastName, notes: $notes, revertCancellation: $revertCancellation) {
      id
      firstName
      lastName
      status
      cancelledAt
    }
  }
  """

  @cancel_mutation """
  mutation CancelBooking($id: ID!) {
    cancelBooking(id: $id) {
      id
      firstName
      lastName
      status
      cancelledAt
    }
  }
  """

  @events_with_bookings """
  {
    events {
      title
      bookings {
        firstName
        lastName
        notes
      }
    }
  }
  """

  setup do
    event =
      Events.create_event(%{title: "wine factory", duration: 30, start: ~N[2021-01-01 20:00:00]})

    {:ok, event: event}
  end

  test "creates a booking with notes", %{conn: conn, event: event} do
    vars = %{
      "eventId" => to_string(event.id),
      "firstName" => "John",
      "lastName" => "Smith",
      "notes" => "Window seat"
    }

    conn = post(conn, "/api", query: @mutation, variables: vars)

    assert %{
             "data" => %{
               "createBooking" => %{
                 "firstName" => "John",
                 "lastName" => "Smith",
                 "notes" => "Window seat"
               }
             }
           } = json_response(conn, 200)
  end

  test "returns a descriptive error for a duplicate name", %{conn: conn, event: event} do
    vars = %{
      "eventId" => to_string(event.id),
      "firstName" => "John",
      "lastName" => "Smith"
    }

    post(conn, "/api", query: @mutation, variables: vars)
    conn = post(conn, "/api", query: @mutation, variables: vars)

    assert %{"errors" => [%{"message" => message}]} = json_response(conn, 200)
    assert message =~ "already exists"
  end

  test "newly created bookings appear in the event's booking list", %{conn: conn, event: event} do
    vars = %{
      "eventId" => to_string(event.id),
      "firstName" => "Jane",
      "lastName" => "Doe"
    }

    post(conn, "/api", query: @mutation, variables: vars)
    conn = post(conn, "/api", query: @events_with_bookings)

    assert %{
             "data" => %{
               "events" => [%{"bookings" => [%{"firstName" => "Jane", "lastName" => "Doe"}]}]
             }
           } = json_response(conn, 200)
  end

  test "updates an existing booking's fields", %{conn: conn, event: event} do
    {:ok, booking} =
      Bookings.create_booking(event.id, %{first_name: "John", last_name: "Smith"})

    vars = %{
      "id" => to_string(booking.id),
      "firstName" => "Jonathan",
      "lastName" => "Smithson",
      "notes" => "Allergic to nuts"
    }

    conn = post(conn, "/api", query: @update_mutation, variables: vars)

    assert %{
             "data" => %{
               "updateBooking" => %{
                 "firstName" => "Jonathan",
                 "lastName" => "Smithson",
                 "notes" => "Allergic to nuts"
               }
             }
           } = json_response(conn, 200)
  end

  test "returns a descriptive error when an update clashes with another name",
       %{conn: conn, event: event} do
    Bookings.create_booking(event.id, %{first_name: "John", last_name: "Smith"})
    {:ok, jane} = Bookings.create_booking(event.id, %{first_name: "Jane", last_name: "Doe"})

    vars = %{
      "id" => to_string(jane.id),
      "firstName" => "John",
      "lastName" => "Smith"
    }

    conn = post(conn, "/api", query: @update_mutation, variables: vars)

    assert %{"errors" => [%{"message" => message}]} = json_response(conn, 200)
    assert message =~ "already exists"
  end

  test "updating a cancelled booking returns the BOOKING_CANCELLED signal",
       %{conn: conn, event: event} do
    {:ok, booking} =
      Bookings.create_booking(event.id, %{first_name: "John", last_name: "Smith"})

    {:ok, cancelled} = Bookings.cancel_booking(booking.id)

    vars = %{
      "id" => to_string(booking.id),
      "firstName" => "Jonathan",
      "lastName" => "Smith"
    }

    conn = post(conn, "/api", query: @update_mutation, variables: vars)

    assert %{"errors" => [error]} = json_response(conn, 200)
    assert error["code"] == "BOOKING_CANCELLED"
    assert error["cancelled_at"] == DateTime.to_iso8601(cancelled.cancelled_at)
    assert error["message"] =~ "cancelled"
  end

  test "revertCancellation restores a cancelled booking and applies the edit",
       %{conn: conn, event: event} do
    {:ok, booking} =
      Bookings.create_booking(event.id, %{first_name: "John", last_name: "Smith"})

    Bookings.cancel_booking(booking.id)

    vars = %{
      "id" => to_string(booking.id),
      "firstName" => "Jonathan",
      "lastName" => "Smith",
      "revertCancellation" => true
    }

    conn = post(conn, "/api", query: @revert_mutation, variables: vars)

    assert %{
             "data" => %{
               "updateBooking" => %{
                 "firstName" => "Jonathan",
                 "status" => "active",
                 "cancelledAt" => nil
               }
             }
           } = json_response(conn, 200)

    conn = post(conn, "/api", query: @events_with_bookings)

    assert %{"data" => %{"events" => [%{"bookings" => [%{"firstName" => "Jonathan"}]}]}} =
             json_response(conn, 200)
  end

  test "cancels a booking and it no longer appears in the event's list",
       %{conn: conn, event: event} do
    {:ok, booking} =
      Bookings.create_booking(event.id, %{first_name: "John", last_name: "Smith"})

    conn = post(conn, "/api", query: @cancel_mutation, variables: %{"id" => to_string(booking.id)})

    assert %{
             "data" => %{
               "cancelBooking" => %{
                 "firstName" => "John",
                 "lastName" => "Smith",
                 "status" => "cancelled",
                 "cancelledAt" => cancelled_at
               }
             }
           } = json_response(conn, 200)

    assert cancelled_at != nil

    conn = post(conn, "/api", query: @events_with_bookings)

    assert %{"data" => %{"events" => [%{"bookings" => []}]}} = json_response(conn, 200)
  end

  test "returns a descriptive error when cancelling a booking that doesn't exist",
       %{conn: conn} do
    conn = post(conn, "/api", query: @cancel_mutation, variables: %{"id" => "1042"})

    assert %{"errors" => [%{"message" => message}]} = json_response(conn, 200)
    assert message =~ "not found"
  end
end
