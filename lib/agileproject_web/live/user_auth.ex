defmodule AgileprojectWeb.UserAuth do
  @moduledoc """
  Authentication helpers for LiveViews.
  """
  use AgileprojectWeb, :verified_routes
  import Phoenix.LiveView
  import Phoenix.Component
  alias AgileprojectWeb.Guardian

  def on_mount(:ensure_authenticated, _params, session, socket) do
    case get_user_from_session(session) do
      {:ok, user} ->
        {:cont, assign(socket, :current_user, user)}

      {:error, _reason} ->
        socket
        |> put_flash(:error, "You must be logged in to access this page.")
        |> redirect(to: ~p"/login")
        |> then(&{:halt, &1})
    end
  end

  def on_mount(:assign_current_user, _params, session, socket) do
    case get_user_from_session(session) do
      {:ok, user} ->
        {:cont, assign(socket, :current_user, user)}

      {:error, _reason} ->
        {:cont, assign(socket, :current_user, nil)}
    end
  end

  defp get_user_from_session(session) do
    case Map.get(session, "guardian_default_token") do
      nil ->
        {:error, :no_token}

      token when is_binary(token) ->
        case Guardian.decode_and_verify(token) do
          {:ok, claims} ->
            case Guardian.resource_from_claims(claims) do
              {:ok, user} -> {:ok, user}
              {:error, _reason} -> {:error, :invalid_token}
            end

          {:error, _reason} ->
            {:error, :invalid_token}
        end

      _ ->
        {:error, :invalid_token}
    end
  end
end
