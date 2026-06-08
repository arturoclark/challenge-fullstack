defmodule PeekWeb.Schema.Schema do
  @moduledoc """
  GraphQL Schema for bookings and events.
  """
  use Absinthe.Schema

  import_types(Absinthe.Type.Custom)

  alias PeekWeb.Resolvers.EventResolver
  alias PeekWeb.Resolvers.BookingResolver

  #
  # Queries
  #
  query do
    @desc "Get a list of events"
    field :events, list_of(:event) do
      resolve(&EventResolver.events/3)
    end

    @desc "Get a single event by id"
    field :event, :event do
      arg(:id, non_null(:id))
      resolve(&EventResolver.event/3)
    end
  end

  #
  # Mutations
  #
  mutation do
    @desc "Create a booking for an event"
    field :create_booking, :booking do
      arg(:event_id, non_null(:id))
      arg(:first_name, non_null(:string))
      arg(:last_name, non_null(:string))
      arg(:notes, :string)

      resolve(&BookingResolver.create_booking/3)
    end

    @desc "Update an existing booking"
    field :update_booking, :booking do
      arg(:id, non_null(:id))
      arg(:first_name, non_null(:string))
      arg(:last_name, non_null(:string))
      arg(:notes, :string)
      @desc "Reactivate the booking if it was cancelled, applying changes in the same save"
      arg(:revert_cancellation, :boolean, default_value: false)

      resolve(&BookingResolver.update_booking/3)
    end

    @desc "Cancel a booking (soft-delete)"
    field :cancel_booking, :booking do
      arg(:id, non_null(:id))

      resolve(&BookingResolver.cancel_booking/3)
    end
  end

  #
  # Event Object
  #
  object :event do
    field :id, non_null(:id)
    field :start, non_null(:naive_datetime)
    field :duration, non_null(:integer)
    field :title, non_null(:string)

    field :bookings, non_null(list_of(non_null(:booking))),
      resolve: &BookingResolver.get_bookings/3
  end

  #
  # Booking Object
  #
  object :booking do
    field :id, non_null(:id)
    field :first_name, non_null(:string)
    field :last_name, non_null(:string)
    field :notes, :string
    field :status, non_null(:string)
    field :cancelled_at, :datetime
    field :inserted_at, non_null(:naive_datetime)
    field :updated_at, non_null(:naive_datetime)
  end
end
