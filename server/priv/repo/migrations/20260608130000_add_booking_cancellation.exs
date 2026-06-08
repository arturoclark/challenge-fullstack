defmodule Peek.Repo.Migrations.AddBookingCancellation do
  use Ecto.Migration

  def change do
    alter table(:bookings) do
      add(:status, :string, null: false, default: "active")
      add(:cancelled_at, :utc_datetime)
    end

    # Cancelled bookings are kept for history, so the "same name can't be added
    # twice to the same event" rule must only apply to *active* bookings — a guest
    # who cancels can be re-booked under the same name. Recreate the unique index
    # as a partial index scoped to active rows.
    drop(
      unique_index(:bookings, ["event_id", "lower(first_name)", "lower(last_name)"],
        name: :bookings_event_id_name_index
      )
    )

    create(
      unique_index(:bookings, ["event_id", "lower(first_name)", "lower(last_name)"],
        name: :bookings_event_id_name_index,
        where: "status = 'active'"
      )
    )
  end
end
