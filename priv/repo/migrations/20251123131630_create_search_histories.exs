defmodule Agileproject.Repo.Migrations.CreateSearchHistories do
  use Ecto.Migration

  def change do
    create table(:search_histories) do
      add :user_id, references(:users, on_delete: :delete_all), null: false
      add :source_city, :string
      add :destination_city, :string
      add :filters, :map

      timestamps(type: :utc_datetime)
    end

    create index(:search_histories, [:user_id])
  end
end
