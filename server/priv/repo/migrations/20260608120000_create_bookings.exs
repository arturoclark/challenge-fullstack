defmodule Peek.Repo.Migrations.CreateBookings do
  use Ecto.Migration

  def change do
    create table(:bookings) do
      add(:first_name, :string, null: false)
      add(:last_name, :string, null: false)
      add(:notes, :text)
      add(:event_id, references(:peek_events, on_delete: :delete_all), null: false)

      timestamps()
    end

    create(index(:bookings, [:event_id]))

    # Enforce "the same name can't be added twice to the same event" at the DB level.
    # Case-insensitive so "John Smith" and "john smith" are treated as the same guest.
    create(
      unique_index(:bookings, ["event_id", "lower(first_name)", "lower(last_name)"],
        name: :bookings_event_id_name_index
      )
    )
  end
end
