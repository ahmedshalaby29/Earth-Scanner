defmodule Agileproject.Repo.Migrations.CreateTrips do
  use Ecto.Migration

  def change do
    create table(:trips) do
      add :source_city, :string, null: false
      add :destination_city, :string, null: false
      add :departure_date, :date, null: false
      add :arrival_date, :date, null: false
      add :duration_days, :integer
      add :price, :decimal, null: false, precision: 10, scale: 2
      add :co2_degree, :decimal, null: false, precision: 10, scale: 2
      add :transportation_mean, :string, null: false
      add :available_tickets, :integer, null: false
      add :sold_tickets, :integer, null: false, default: 0
      add :main_picture, :string
      add :additional_pictures, {:array, :string}, default: []
      add :admin_id, references(:users, on_delete: :delete_all), null: false

      timestamps(type: :utc_datetime)
    end

    create index(:trips, [:admin_id])
    create index(:trips, [:source_city])
    create index(:trips, [:destination_city])
    create index(:trips, [:departure_date])
  end
end
