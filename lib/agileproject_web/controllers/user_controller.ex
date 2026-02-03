defmodule AgileprojectWeb.UserController do
  use AgileprojectWeb, :controller

  alias Agileproject.Accounts

  def verify_email(conn, %{"token" => token}) do
    case Accounts.verify_email(token) do
      {:ok, _user} ->
        conn
        |> put_flash(:info, "Email verified successfully")
        |> redirect(to: ~p"/profile/edit")

      {:error, :invalid_token} ->
        conn
        |> put_flash(:error, "Invalid verification token")
        |> redirect(to: ~p"/")
    end
  end
end
