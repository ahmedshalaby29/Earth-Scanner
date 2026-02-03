defmodule Agileproject.AccountsFixtures do
  @moduledoc """
  This module defines test helpers for creating
  entities via the `Agileproject.Accounts` context.
  """

  alias Agileproject.Accounts

  @doc """
  Generate a unique user email.
  """
  def unique_user_email do
    # Use both unique_integer and microsecond timestamp for better uniqueness
    timestamp = :os.system_time(:microsecond)
    unique_int = System.unique_integer([:positive])
    "user_#{timestamp}_#{unique_int}@example.com"
  end

  @doc """
  Generate a unique username.
  """
  def unique_username do
    # Use both unique_integer and microsecond timestamp for better uniqueness
    timestamp = :os.system_time(:microsecond)
    unique_int = System.unique_integer([:positive])
    "user_#{timestamp}_#{unique_int}"
  end

  @doc """
  Generate a user.
  """
  def user_fixture(attrs \\ %{}) do
    {:ok, user} =
      attrs
      |> Enum.into(%{
        "username" => unique_username(),
        "email" => unique_user_email(),
        "password" => "TestPass123",
        "password_confirmation" => "TestPass123",
        "name" => "Test",
        "last_name" => "User",
        "birthdate" => ~D[1990-01-01],
        "nationality" => "American",
        "address" => "123 Test St",
        "phone" => "+1234567890"
      })
      |> Accounts.register_user()

    user
  end

  @doc """
  Generate an admin user.
  """
  def admin_fixture(attrs \\ %{}) do
    {:ok, user} =
      attrs
      |> Enum.into(%{
        "username" => unique_username(),
        "email" => unique_user_email(),
        "password" => "AdminPass123",
        "password_confirmation" => "AdminPass123",
        "name" => "Admin",
        "last_name" => "User",
        "birthdate" => ~D[1985-01-01],
        "nationality" => "American",
        "address" => "456 Admin Ave",
        "phone" => "+1987654321"
      })
      |> Accounts.register_admin(System.get_env("ADMIN_SECRET_CODE") || "ADMIN_SECRET_CODE")

    user
  end

  @doc """
  Extract user password from attributes.
  """
  def extract_user_password(attrs) do
    attrs["password"] || "TestPass123"
  end
end
