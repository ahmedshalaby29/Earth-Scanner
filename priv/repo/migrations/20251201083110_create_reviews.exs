defmodule Agileproject.Repo.Migrations.CreateReviews do
  use Ecto.Migration

  def change do
    create table(:reviews) do
      add :rating, :integer, null: false
      add :review_text, :text
      add :user_id, references(:users, on_delete: :delete_all), null: false
      add :trip_id, references(:trips, on_delete: :delete_all), null: false

      timestamps()
    end

    create index(:reviews, [:user_id])
    create index(:reviews, [:trip_id])
    create unique_index(:reviews, [:user_id, :trip_id], name: :reviews_user_trip_unique)
  end
end
