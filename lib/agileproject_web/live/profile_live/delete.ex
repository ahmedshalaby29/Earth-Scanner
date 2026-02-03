defmodule AgileprojectWeb.ProfileLive.Delete do
  use AgileprojectWeb, :live_view

  alias Agileproject.Accounts

  on_mount {AgileprojectWeb.UserAuth, :ensure_authenticated}

  @impl true
  def mount(_params, _session, socket) do
    socket =
      socket
      |> assign(:page_title, "Delete Account")
      |> assign(:user, socket.assigns.current_user)
      |> assign(:confirmation_text, "")
      |> assign(:deletion_confirmed, false)

    {:ok, socket}
  end

  @impl true
  def handle_params(_params, _url, socket) do
    {:noreply, socket}
  end

  @impl true
  def handle_event("validate_confirmation", params, socket) do
    # phx-keyup sends the value with the input's name attribute as key
    confirmation = params["value"] || params["confirmation"] || ""
    deletion_confirmed = String.upcase(String.trim(confirmation)) == "DELETE"

    {:noreply,
     socket
     |> assign(:confirmation_text, confirmation)
     |> assign(:deletion_confirmed, deletion_confirmed)}
  end

  @impl true
  def handle_event("delete_account", _params, socket) do
    if socket.assigns.deletion_confirmed do
      user = socket.assigns.user

      case Accounts.delete_user(user) do
        {:ok, _deleted_user} ->
          # Clear the session and redirect to home
          {:noreply,
           socket
           |> put_flash(:info, "Your account has been successfully deleted.")
           |> redirect(to: ~p"/logout")}

        {:error, _changeset} ->
          {:noreply,
           socket
           |> put_flash(:error, "Failed to delete account. Please try again or contact support.")
           |> assign(:deletion_confirmed, false)
           |> assign(:confirmation_text, "")}
      end
    else
      {:noreply,
       socket
       |> put_flash(:error, "Please type DELETE to confirm account deletion.")}
    end
  end

  @impl true
  def handle_event("cancel", _params, socket) do
    {:noreply, push_navigate(socket, to: ~p"/profile/edit")}
  end
end
