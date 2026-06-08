defmodule PeekWeb.BookingMutationTest do
  use PeekWeb.ConnCase, async: true

  alias Peek.Events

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
end
