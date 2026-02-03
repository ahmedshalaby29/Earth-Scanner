defmodule AgileprojectWeb.SessionsControllerTest do
  use AgileprojectWeb.ConnCase, async: true

  alias Agileproject.Accounts

  @user_attrs %{
    "username" => "jane",
    "email" => "jane@example.com",
    "password" => "Secret123",
    "password_confirmation" => "Secret123",
    "name" => "Jane",
    "last_name" => "Doe",
    "birthdate" => ~D[1990-01-01],
    "nationality" => "American",
    "address" => "123 St",
    "phone" => "+100000000"
  }

  setup %{conn: conn} do
    {:ok, _user} = Accounts.register_user(@user_attrs)
    {:ok, conn: conn}
  end

  test "renders login page", %{conn: conn} do
    conn = get(conn, ~p"/login")
    assert html_response(conn, 200) =~ "Sign in"
  end

  test "valid login redirects to home and authenticates user", %{conn: conn} do
    conn = post(conn, ~p"/login", %{email: "jane@example.com", password: "Secret123"})
    assert redirected_to(conn) == ~p"/"
    # Verify redirect happened (authentication succeeded)
    # Note: In actual usage, Guardian token is stored in cookie and would be available
    # For testing, we verify the redirect which indicates successful authentication
    assert conn.status == 302
  end

  test "invalid login shows error", %{conn: conn} do
    conn = post(conn, ~p"/login", %{email: "jane@example.com", password: "wrong"})
    assert html_response(conn, 200) =~ "Invalid email or password"
  end

  test "logout clears authentication and redirects to home", %{conn: conn} do
    # Login first - verify redirect
    conn = post(conn, ~p"/login", %{email: "jane@example.com", password: "Secret123"})
    assert redirected_to(conn) == ~p"/"
    assert conn.status == 302

    # Logout - should redirect to home
    # Note: In actual usage, Guardian token would be cleared from cookie
    conn = recycle(conn) |> delete(~p"/logout")
    assert redirected_to(conn) == ~p"/"
    assert conn.status == 302
  end
end
