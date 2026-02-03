defmodule Agileproject.AccountsTest do
  use Agileproject.DataCase

  alias Agileproject.Accounts
  alias Agileproject.Accounts.User

  describe "register_user/1" do
    @valid_attrs %{
      "username" => "johndoe",
      "email" => "john@example.com",
      "password" => "SecurePass123",
      "password_confirmation" => "SecurePass123",
      "name" => "John",
      "last_name" => "Doe",
      "birthdate" => ~D[1990-01-15],
      "nationality" => "American",
      "address" => "123 Main St",
      "phone" => "+1234567890"
    }

    test "register regular user with valid credentials" do
      assert {:ok, %User{} = user} = Accounts.register_user(@valid_attrs)
      assert user.email == "john@example.com"
      assert user.username == "johndoe"
      assert user.name == "John"
      assert user.last_name == "Doe"
      assert user.role == "user"
      assert user.password_hash != nil
      assert user.password_hash != "SecurePass123"
    end

    test "register user with existing email returns error" do
      assert {:ok, %User{}} = Accounts.register_user(@valid_attrs)
      assert {:error, %Ecto.Changeset{} = changeset} = Accounts.register_user(@valid_attrs)
      assert "has already been taken" in errors_on(changeset).email
    end

    test "register user with invalid password returns validation message" do
      weak_password_attrs = Map.put(@valid_attrs, "password", "weak")
      assert {:error, %Ecto.Changeset{} = changeset} = Accounts.register_user(weak_password_attrs)
      assert errors_on(changeset).password != []
    end

    test "password is hashed and not stored in plain text" do
      assert {:ok, %User{} = user} = Accounts.register_user(@valid_attrs)
      assert user.password_hash != nil
      assert user.password_hash != "SecurePass123"
      assert String.length(user.password_hash) > 20
      # Verify it's not plaintext
      refute user.password_hash == "SecurePass123"
    end
  end

  describe "register_admin/2" do
    @valid_admin_attrs %{
      "username" => "adminuser",
      "email" => "admin@example.com",
      "password" => "AdminPass123",
      "password_confirmation" => "AdminPass123",
      "name" => "Admin",
      "last_name" => "User",
      "birthdate" => ~D[1985-05-20],
      "nationality" => "Canadian",
      "address" => "456 Admin Ave",
      "phone" => "+1987654321"
    }
    @valid_admin_code "ADMIN_SECRET_CODE"

    test "admin registration with valid admin code" do
      assert {:ok, %User{} = user} =
               Accounts.register_admin(@valid_admin_attrs, @valid_admin_code)

      assert user.email == "admin@example.com"
      assert user.role == "admin"
      assert user.password_hash != nil
    end

    test "admin registration with invalid admin code returns error" do
      assert {:error, :invalid_admin_code} =
               Accounts.register_admin(@valid_admin_attrs, "WRONG_CODE")
    end
  end

  describe "authenticate_user/2" do
    @valid_attrs %{
      "username" => "authtest",
      "email" => "authtest@example.com",
      "password" => "AuthTest123",
      "password_confirmation" => "AuthTest123",
      "name" => "Auth",
      "last_name" => "Test",
      "birthdate" => ~D[1990-01-01],
      "nationality" => "American",
      "address" => "123 Auth St",
      "phone" => "+1234567890"
    }

    setup do
      {:ok, user} = Accounts.register_user(@valid_attrs)
      %{user: user}
    end

    test "successful login validates hash" do
      # Verify that authentication validates the password hash correctly
      assert {:ok, user} = Accounts.authenticate_user("authtest@example.com", "AuthTest123")
      assert user.email == "authtest@example.com"

      # Verify wrong password fails
      assert {:error, :invalid_credentials} =
               Accounts.authenticate_user("authtest@example.com", "WrongPassword123")

      # Verify that the password hash in the database is used for validation
      # (not plaintext comparison)
      db_user = Accounts.get_user_by_email("authtest@example.com")
      assert db_user.password_hash != "AuthTest123"
      assert String.length(db_user.password_hash) > 20
    end
  end

  describe "change_password/3" do
    @valid_attrs %{
      "username" => "passwordtest",
      "email" => "passwordtest@example.com",
      "password" => "Secret123",
      "password_confirmation" => "Secret123",
      "name" => "Password",
      "last_name" => "Test",
      "birthdate" => ~D[1990-01-01],
      "nationality" => "American",
      "address" => "123 Password St",
      "phone" => "+1234567890"
    }

    setup do
      {:ok, user} = Accounts.register_user(@valid_attrs)
      %{user: user}
    end

    test "successfully changes password with correct old password", %{user: user} do
      new_password_attrs = %{
        "password" => "NewSecret456",
        "password_confirmation" => "NewSecret456"
      }

      assert {:ok, %User{}} = Accounts.change_password(user, "Secret123", new_password_attrs)
      assert {:ok, _user} = Accounts.authenticate_user("passwordtest@example.com", "NewSecret456")
    end

    test "rejects password change with wrong old password", %{user: user} do
      new_password_attrs = %{
        "password" => "NewSecret456",
        "password_confirmation" => "NewSecret456"
      }

      assert {:error, :invalid_password} =
               Accounts.change_password(user, "WrongPass123", new_password_attrs)

      assert {:ok, _user} = Accounts.authenticate_user("passwordtest@example.com", "Secret123")
    end

    test "rejects password change when new password is weak", %{user: user} do
      weak_password_attrs = %{
        "password" => "weak",
        "password_confirmation" => "weak"
      }

      assert {:error, %Ecto.Changeset{}} =
               Accounts.change_password(user, "Secret123", weak_password_attrs)
    end

    test "rejects password change when passwords don't match", %{user: user} do
      mismatch_attrs = %{
        "password" => "NewSecret456",
        "password_confirmation" => "DifferentPass7"
      }

      assert {:error, %Ecto.Changeset{} = changeset} =
               Accounts.change_password(user, "Secret123", mismatch_attrs)

      assert "does not match password" in errors_on(changeset).password_confirmation
    end
  end
end
