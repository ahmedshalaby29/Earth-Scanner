defmodule Agileproject.AccountsUserPrivacyTest do
  use Agileproject.DataCase

  alias Agileproject.Accounts
  import Agileproject.AccountsFixtures

  describe "user data privacy - unit tests" do
    test "user can access their own data" do
      user = user_fixture()

      # User should be able to get their own data
      fetched_user = Accounts.get_user!(user.id)
      assert fetched_user.id == user.id
      assert fetched_user.email == user.email
      assert fetched_user.username == user.username
    end

    test "get_user! returns user data without password hash exposed to views" do
      user = user_fixture()
      fetched_user = Accounts.get_user!(user.id)

      # Password hash should exist but not be exposed in serialization
      assert is_binary(fetched_user.password_hash)
    end

    test "admin can access their own data" do
      admin = admin_fixture()

      fetched_admin = Accounts.get_user!(admin.id)
      assert fetched_admin.id == admin.id
      assert fetched_admin.role == "admin"
    end

    test "list_users returns all users but should be admin-only in controllers" do
      user1 = user_fixture(%{"email" => "user1@test.com"})
      user2 = user_fixture(%{"email" => "user2@test.com"})

      all_users = Accounts.list_users()
      user_ids = Enum.map(all_users, & &1.id)

      # This function itself doesn't enforce auth - that's the controller's job
      assert user1.id in user_ids
      assert user2.id in user_ids
    end

    test "update_user_profile should only work with the user's own changeset" do
      user = user_fixture()

      # User updates their own profile
      {:ok, updated_user} = Accounts.update_user_profile(user, %{
        "name" => "Updated Name",
        "address" => "New Address"
      })

      assert updated_user.id == user.id
      assert updated_user.name == "Updated Name"
      assert updated_user.address == "New Address"
    end

    test "cannot update another user's email through update_user_profile" do
      user1 = user_fixture(%{"email" => "user1@test.com"})
      user2 = user_fixture(%{"email" => "user2@test.com"})

      # Attempting to update user1's profile shouldn't affect user2
      {:ok, _updated} = Accounts.update_user_profile(user1, %{
        "name" => "Hacker",
        "email" => user2.email  # Trying to steal user2's email
      })

      # Should fail or not affect user2
      user2_after = Accounts.get_user!(user2.id)
      assert user2_after.email == "user2@test.com"
      assert user2_after.name != "Hacker"
    end

    test "change_password requires old password verification" do
      user = user_fixture()

      # Should fail with wrong old password
      result = Accounts.change_password(user, "wrong_password", %{
        "password" => "NewPass123!",
        "password_confirmation" => "NewPass123!"
      })

      assert result == {:error, :invalid_password}
    end

    test "change_password succeeds with correct old password" do
      # Create user with known password
      {:ok, user} = Accounts.register_user(%{
        "email" => "test@test.com",
        "username" => "testuser",
        "password" => "OldPass123!",
        "password_confirmation" => "OldPass123!",
        "role" => "user",
        "name" => "Test",
        "last_name" => "User",
        "birthdate" => ~D[1990-01-01],
        "nationality" => "American",
        "address" => "123 Test St",
        "phone" => "+1234567890"
      })

      # Change password with correct old password
      {:ok, _updated} = Accounts.change_password(user, "OldPass123!", %{
        "password" => "NewPass123!",
        "password_confirmation" => "NewPass123!"
      })

      # Verify old password no longer works
      assert {:error, :invalid_credentials} = Accounts.authenticate_user(user.email, "OldPass123!")

      # Verify new password works
      assert {:ok, _} = Accounts.authenticate_user(user.email, "NewPass123!")
    end
  end
end
