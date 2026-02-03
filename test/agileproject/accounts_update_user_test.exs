defmodule Agileproject.AccountsUpdateUserTest do
  use Agileproject.DataCase

  alias Agileproject.Accounts
  alias Agileproject.Accounts.User
  import Agileproject.AccountsFixtures

  describe "update_user/2" do
    test "updates user with valid attributes including password" do
      user = user_fixture()

      attrs = %{
        "username" => "updated_username",
        "email" => unique_user_email(),
        "password" => "NewPass123",
        "password_confirmation" => "NewPass123",
        "name" => "New",
        "last_name" => "Name",
        "birthdate" => ~D[1991-02-02],
        "nationality" => "Canadian",
        "address" => "456 Updated Ave",
        "phone" => "+1098765432"
      }

      assert {:ok, %User{} = updated} = Accounts.update_user(user, attrs)
      assert updated.username == "updated_username"
      assert updated.email == attrs["email"]
      assert updated.name == "New"
      assert updated.last_name == "Name"
      assert updated.birthdate == ~D[1991-02-02]
      assert updated.nationality == "Canadian"
      assert updated.address == "456 Updated Ave"
      assert updated.phone == "+1098765432"
      refute updated.password_hash == nil
      refute updated.password_hash == "NewPass123"
    end

    test "returns error changeset on invalid email format" do
      user = user_fixture()

      attrs = %{
        "email" => "invalid email",
        "password" => "Another123",
        "password_confirmation" => "Another123",
        "username" => user.username,
        "name" => user.name,
        "last_name" => user.last_name,
        "birthdate" => user.birthdate,
        "nationality" => user.nationality,
        "address" => user.address,
        "phone" => user.phone
      }

      assert {:error, %Ecto.Changeset{} = changeset} = Accounts.update_user(user, attrs)
      assert "must have the @ sign and no spaces" in errors_on(changeset).email
    end

    test "returns error changeset when email is already taken" do
      user1 = user_fixture()
      user2 = user_fixture()

      attrs = %{
        "email" => user1.email,
        "password" => "Another123",
        "password_confirmation" => "Another123",
        "username" => user2.username,
        "name" => user2.name,
        "last_name" => user2.last_name,
        "birthdate" => user2.birthdate,
        "nationality" => user2.nationality,
        "address" => user2.address,
        "phone" => user2.phone
      }

      assert {:error, %Ecto.Changeset{} = changeset} = Accounts.update_user(user2, attrs)
      assert "has already been taken" in errors_on(changeset).email
    end

    test "updates without password keeps existing password hash" do
      user = user_fixture()

      attrs = %{
        "username" => "attempt_no_password",
        "email" => unique_user_email(),
        # intentionally missing password and confirmation
        "name" => user.name,
        "last_name" => user.last_name,
        "birthdate" => user.birthdate,
        "nationality" => user.nationality,
        "address" => user.address,
        "phone" => user.phone
      }

      old_hash = user.password_hash
      assert {:ok, %User{} = updated} = Accounts.update_user(user, attrs)
      # password_hash should remain unchanged if password not provided
      assert updated.password_hash == old_hash
      assert updated.username == "attempt_no_password"
      assert updated.email == attrs["email"]
    end
  end
end
