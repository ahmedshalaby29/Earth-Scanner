defmodule AgileprojectWeb.SessionsController do
  use AgileprojectWeb, :controller

  import Phoenix.Component

  alias Agileproject.Accounts

  def new(conn, _params) do
    render(conn, :new,
      form: to_form(%{"email" => "", "password" => ""}),
      current_user: conn.assigns[:current_user]
    )
  end

  def create(conn, %{"email" => email, "password" => password}) do
    case Accounts.authenticate_user(email, password) do
      {:ok, user} ->
        {:ok, token, _claims} = AgileprojectWeb.Guardian.encode_and_sign(user)

        conn
        |> put_session(:guardian_default_token, token)
        |> put_flash(:info, "Welcome back, #{user.username || user.email}!")
        |> redirect(to: ~p"/")

      {:error, :invalid_credentials} ->
        conn
        |> put_flash(:error, "Invalid email or password")
        |> render(:new,
          form: to_form(%{"email" => email, "password" => ""}),
          current_user: conn.assigns[:current_user]
        )
    end
  end

  def delete(conn, _params) do
    conn
    |> delete_session(:guardian_default_token)
    |> put_flash(:info, "Signed out successfully")
    |> redirect(to: ~p"/")
  end
end
