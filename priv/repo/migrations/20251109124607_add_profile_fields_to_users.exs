defmodule Agileproject.Repo.Migrations.AddProfileFieldsToUsers do
  use Ecto.Migration

  def change do
    alter table(:users) do
      add :profile_picture, :string
      add :email_verified, :boolean, default: false, null: false
      add :email_verification_token, :string
      add :unverified_email, :string
    end

    create index(:users, [:email_verification_token])
  end
end
