defmodule Agileproject.Repo.Migrations.AddPointsRedeemedToTickets do
  use Ecto.Migration

  def change do
    alter table(:tickets) do
      add_if_not_exists :points_redeemed, :integer, default: 0, null: false
    end
  end
end
