defmodule AgileprojectWeb.Plugs.RequireAuthenticated do
  @moduledoc """
  Ensures a user is authenticated. Redirects to login page if not.
  """
  use AgileprojectWeb, :verified_routes
  import Plug.Conn
  import Phoenix.Controller

  def init(opts), do: opts

  def call(conn, _opts) do
    if conn.assigns[:current_user] do
      conn
    else
      conn
      |> put_flash(:error, "You must be logged in to access this page.")
      |> put_session(:user_return_to, current_path(conn))
      |> redirect(to: ~p"/login")
      |> halt()
    end
  end
end
