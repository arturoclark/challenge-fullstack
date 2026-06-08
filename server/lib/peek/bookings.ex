defmodule Peek.Bookings do
  @moduledoc false

  import Ecto.Query, warn: false
  alias Peek.Repo

  alias Peek.Bookings.Booking
  alias Peek.Events

  def get_bookings(event_id) do
    query =
      Booking
      |> where(event_id: ^event_id)
      |> where(status: "active")

    {:ok, Repo.all(query)}
  end

  def create_booking(event_id, attrs \\ %{}) do
    event = Events.get_event(event_id)

    case event do
      nil ->
        {:error, "event not found"}

      _ ->
        attrs = Map.put(attrs, :event_id, event.id)

        %Booking{}
        |> Booking.changeset(attrs)
        |> Repo.insert()
    end
  end

  def get_booking(id), do: Repo.get(Booking, id)

  def update_booking(id, attrs \\ %{}) do
    case get_booking(id) do
      nil ->
        {:error, "booking not found"}

      booking ->
        booking
        |> Booking.changeset(attrs)
        |> Repo.update()
    end
  end

  def cancel_booking(id) do
    case get_booking(id) do
      nil ->
        {:error, "booking not found"}

      booking ->
        booking
        |> Booking.cancel_changeset()
        |> Repo.update()
    end
  end
end
