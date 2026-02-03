defmodule Agileproject.Repo.Migrations.CreateTickets do
  use Ecto.Migration

  def change do
    create table(:tickets) do
      add :user_id, references(:users, on_delete: :delete_all), null: false
      add :trip_id, references(:trips, on_delete: :delete_all), null: false
      add :quantity, :integer, null: false, default: 1
      add :total_price, :decimal, precision: 10, scale: 2, null: false
      add :payment_status, :string, null: false, default: "pending"
      add :payment_method, :string
      add :payment_transaction_id, :string
      add :seat_numbers, {:array, :string}
      add :booking_reference, :string, null: false
      add :purchased_at, :utc_datetime

      timestamps(type: :utc_datetime)
    end

    create index(:tickets, [:user_id])
    create index(:tickets, [:trip_id])
    create index(:tickets, [:booking_reference])
    create index(:tickets, [:payment_status])
  end
end
