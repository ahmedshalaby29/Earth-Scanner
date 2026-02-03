defmodule AgileprojectWeb.PageController do
  use AgileprojectWeb, :controller

  def home(conn, _params) do
    case conn.assigns[:current_user] do
      nil -> redirect(conn, to: ~p"/login")
      _user -> redirect(conn, to: ~p"/trips")
    end
  end
end
