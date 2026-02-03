defmodule AgileprojectWeb.PageControllerTest do
  use AgileprojectWeb.ConnCase

  test "GET / redirects anonymous users to login", %{conn: conn} do
    conn = get(conn, ~p"/")
    assert redirected_to(conn) == ~p"/login"
  end
end
