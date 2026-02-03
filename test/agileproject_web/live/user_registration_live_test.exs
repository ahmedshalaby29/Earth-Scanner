defmodule AgileprojectWeb.UserRegistrationLiveTest do
  use AgileprojectWeb.ConnCase

  import Phoenix.LiveViewTest
  alias Agileproject.Accounts

  describe "User Registration" do
    test "renders registration form", %{conn: conn} do
      {:ok, view, _html} = live(conn, ~p"/register")

      assert has_element?(view, "#registration-form")
      assert has_element?(view, "input[name='user[username]']")
      assert has_element?(view, "input[name='user[email]']")
      assert has_element?(view, "input[name='user[password]']")
      assert has_element?(view, "input[name='user[password_confirmation]']")
    end

    test "creates user with valid data", %{conn: conn} do
      {:ok, view, _html} = live(conn, ~p"/register")

      assert view
             |> form("#registration-form", %{
               "user" => %{
                 "username" => "johndoe",
                 "email" => "john@example.com",
                 "password" => "SecurePass123",
                 "password_confirmation" => "SecurePass123",
                 "name" => "John",
                 "last_name" => "Doe",
                 "birthdate" => "1990-01-15",
                 "nationality" => "American",
                 "address" => "123 Main St",
                 "phone" => "+1234567890",
                 "role" => "user"
               }
             })
             |> render_submit()

      user = Accounts.get_user_by_email("john@example.com")
      assert user != nil
      assert user.username == "johndoe"
      assert user.role == "user"
    end

    test "shows validation errors for invalid data", %{conn: conn} do
      {:ok, view, _html} = live(conn, ~p"/register")

      result =
        view
        |> form("#registration-form", %{
          "user" => %{
            "username" => "",
            "email" => "invalid-email",
            "password" => "weak",
            "password_confirmation" => "different",
            "name" => "",
            "last_name" => "",
            "birthdate" => "",
            "nationality" => "",
            "address" => "",
            "phone" => "",
            "role" => "user"
          }
        })
        |> render_submit()

      assert result =~ "can&#39;t be blank"
      assert result =~ "must have the @ sign"
      assert result =~ "must contain at least one"
    end

    test "rejects duplicate email", %{conn: conn} do
      # Create existing user
      Accounts.register_user(%{
        "username" => "existing",
        "email" => "existing@example.com",
        "password" => "ExistingPass123",
        "password_confirmation" => "ExistingPass123",
        "name" => "Existing",
        "last_name" => "User",
        "birthdate" => ~D[1990-01-01],
        "nationality" => "American",
        "address" => "123 St",
        "phone" => "+1234567890"
      })

      {:ok, view, _html} = live(conn, ~p"/register")

      result =
        view
        |> form("#registration-form", %{
          "user" => %{
            "username" => "newuser",
            "email" => "existing@example.com",
            "password" => "SecurePass123",
            "password_confirmation" => "SecurePass123",
            "name" => "New",
            "last_name" => "User",
            "birthdate" => "1990-01-01",
            "nationality" => "American",
            "address" => "456 St",
            "phone" => "+1234567890",
            "role" => "user"
          }
        })
        |> render_submit()

      assert result =~ "has already been taken"
    end

    test "shows admin code field when admin role is selected", %{conn: conn} do
      {:ok, view, _html} = live(conn, ~p"/register")

      # Select admin role via form change
      view
      |> form("#registration-form", %{"user" => %{"role" => "admin"}})
      |> render_change()

      assert has_element?(view, "#admin-code-input")
    end

    test "creates admin with valid admin code", %{conn: conn} do
      {:ok, view, _html} = live(conn, ~p"/register")

      # First select admin role to show admin_code field
      view
      |> form("#registration-form", %{"user" => %{"role" => "admin"}})
      |> render_change()

      assert view
             |> form("#registration-form", %{
               "user" => %{
                 "username" => "adminuser",
                 "email" => "admin@example.com",
                 "password" => "AdminPass123",
                 "password_confirmation" => "AdminPass123",
                 "name" => "Admin",
                 "last_name" => "User",
                 "birthdate" => "1985-05-20",
                 "nationality" => "Canadian",
                 "address" => "456 Admin Ave",
                 "phone" => "+1987654321",
                 "role" => "admin",
                 "admin_code" => "ADMIN_SECRET_CODE"
               }
             })
             |> render_submit()

      user = Accounts.get_user_by_email("admin@example.com")
      assert user != nil
      assert user.role == "admin"
    end

    test "rejects admin registration with invalid admin code", %{conn: conn} do
      {:ok, view, _html} = live(conn, ~p"/register")

      # First select admin role to show admin_code field
      view
      |> form("#registration-form", %{"user" => %{"role" => "admin"}})
      |> render_change()

      result =
        view
        |> form("#registration-form", %{
          "user" => %{
            "username" => "adminuser",
            "email" => "admin@example.com",
            "password" => "AdminPass123",
            "password_confirmation" => "AdminPass123",
            "name" => "Admin",
            "last_name" => "User",
            "birthdate" => "1985-05-20",
            "nationality" => "Canadian",
            "address" => "456 Admin Ave",
            "phone" => "+1987654321",
            "role" => "admin",
            "admin_code" => "WRONG_CODE"
          }
        })
        |> render_submit()

      assert result =~ "Invalid admin code"
    end
  end
end
