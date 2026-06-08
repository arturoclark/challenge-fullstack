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
end
