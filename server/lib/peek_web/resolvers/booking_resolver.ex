defmodule PeekWeb.Resolvers.BookingResolver do
  alias Peek.Bookings

  @doc """
  Resolves the `bookings` field on an event. The parent event is the first arg.
  """
  def get_bookings(%{id: event_id}, _args, _resolution) do
    Bookings.get_bookings(event_id)
  end

  @doc """
  Creates a booking for an event, returning a descriptive error if a booking
  with the same name already exists on that event.
  """
  def create_booking(_parent, %{event_id: event_id} = args, _resolution) do
    attrs = Map.take(args, [:first_name, :last_name, :notes])

    case Bookings.create_booking(event_id, attrs) do
      {:ok, booking} ->
        {:ok, booking}

      {:error, %Ecto.Changeset{} = changeset} ->
        {:error, changeset_error_message(changeset)}

      {:error, message} when is_binary(message) ->
        {:error, message}
    end
  end

  @doc """
  Updates an existing booking, returning a descriptive error if a booking with
  the same name already exists on the event.
  """
  def update_booking(_parent, %{id: id} = args, _resolution) do
    attrs = Map.take(args, [:first_name, :last_name, :notes])
    revert? = Map.get(args, :revert_cancellation, false)

    case Bookings.update_booking(id, attrs, revert_cancellation: revert?) do
      {:ok, booking} ->
        {:ok, booking}

      {:error, {:booking_cancelled, cancelled_at}} ->
        {:error,
         %{
           message: "This booking was cancelled and is no longer active.",
           code: "BOOKING_CANCELLED",
           cancelled_at: cancelled_at && DateTime.to_iso8601(cancelled_at)
         }}

      {:error, %Ecto.Changeset{} = changeset} ->
        {:error, changeset_error_message(changeset)}

      {:error, message} when is_binary(message) ->
        {:error, message}
    end
  end

  @doc """
  Cancels a booking (soft-delete), returning the cancelled booking so the client
  can confirm which one was removed.
  """
  def cancel_booking(_parent, %{id: id}, _resolution) do
    case Bookings.cancel_booking(id) do
      {:ok, booking} ->
        {:ok, booking}

      {:error, %Ecto.Changeset{} = changeset} ->
        {:error, changeset_error_message(changeset)}

      {:error, message} when is_binary(message) ->
        {:error, message}
    end
  end

  defp changeset_error_message(changeset) do
    changeset.errors
    |> Enum.map(&format_error/1)
    |> Enum.uniq()
    |> Enum.join("; ")
  end

  # Constraint messages (e.g. the duplicate-name unique index) are already
  # written as complete, operator-friendly sentences, so return them verbatim.
  # Validation errors get their field name prepended ("First name can't be blank").
  defp format_error({field, {message, opts}}) do
    if Keyword.has_key?(opts, :constraint) do
      interpolate(message, opts)
    else
      "#{humanize(field)} #{interpolate(message, opts)}" |> String.trim()
    end
  end

  defp interpolate(message, opts) do
    Enum.reduce(opts, message, fn {key, value}, acc ->
      String.replace(acc, "%{#{key}}", to_string(value))
    end)
  end

  defp humanize(field) do
    field |> to_string() |> String.replace("_", " ") |> String.capitalize()
  end
end
