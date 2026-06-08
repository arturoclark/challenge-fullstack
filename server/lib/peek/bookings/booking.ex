defmodule Peek.Bookings.Booking do
  @moduledoc """
  Auto-generated.
  """
  use Ecto.Schema
  import Ecto.Changeset

  schema "bookings" do
    field :first_name, :string
    field :last_name, :string
    field :notes, :string
    field :event_id, :id
    field :status, :string, default: "active"
    field :cancelled_at, :utc_datetime

    timestamps()
  end

  @doc false
  def changeset(booking, attrs) do
    booking
    |> cast(attrs, [:first_name, :last_name, :notes, :event_id])
    |> validate_required([:first_name, :last_name, :event_id])
    |> foreign_key_constraint(:event_id, name: :bookings_event_id_fkey)
    |> unique_constraint([:first_name, :last_name],
      name: :bookings_event_id_name_index,
      message: "A booking with this name already exists for this event."
    )
  end

  @doc """
  Marks a booking as cancelled, stamping when it happened. Cancelled bookings are
  retained for history but no longer count as active for the duplicate-name rule.
  """
  def cancel_changeset(booking) do
    change(booking,
      status: "cancelled",
      cancelled_at: DateTime.utc_now() |> DateTime.truncate(:second)
    )
  end
end
