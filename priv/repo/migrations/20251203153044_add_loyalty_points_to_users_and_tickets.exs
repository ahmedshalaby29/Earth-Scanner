defmodule Agileproject.Repo.Migrations.AddLoyaltyPointsToUsersAndTickets do
  use Ecto.Migration

  def change do
    # Add loyalty_points to users table
    alter table(:users) do
      add :loyalty_points, :integer, default: 0, null: false
    end

    # Add points_awarded to tickets table to track if points were given for this booking
    alter table(:tickets) do
      add :points_awarded, :boolean, default: false, null: false
    end

    # Create index for better query performance
    create index(:tickets, [:points_awarded])
  end
end
