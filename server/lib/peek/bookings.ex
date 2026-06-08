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

  @doc """
  Updates a booking. If the booking has been cancelled (soft-deleted) since the
  caller last saw it, the update is refused with `{:error, {:booking_cancelled,
  cancelled_at}}` so the caller can confirm intent. Passing
  `revert_cancellation: true` reactivates the booking (clears the cancellation)
  and applies the changes in the same update.
  """
  def update_booking(id, attrs \\ %{}, opts \\ []) do
    revert? = Keyword.get(opts, :revert_cancellation, false)

    case get_booking(id) do
      nil ->
        {:error, "booking not found"}

      %Booking{status: "cancelled"} = booking when revert? ->
        booking
        |> Booking.changeset(attrs)
        |> Ecto.Changeset.change(status: "active", cancelled_at: nil)
        |> Repo.update()

      %Booking{status: "cancelled"} = booking ->
        {:error, {:booking_cancelled, booking.cancelled_at}}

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
