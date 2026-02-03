defmodule AgileprojectWeb.Plugs.FetchCurrentUser do
  @moduledoc """
  Fetches the current user from Guardian token and assigns it to the connection.
  """
  import Plug.Conn
  alias Guardian.Plug

  def init(opts), do: opts

  def call(conn, _opts) do
    user =
      case Plug.current_resource(conn) do
        nil -> nil
        user -> user
      end

    assign(conn, :current_user, user)
  end
end
