defmodule AgileprojectWeb.UserRegistrationLive.Index do
  use AgileprojectWeb, :live_view

  alias Agileproject.Accounts
  alias Agileproject.Accounts.User

  def mount(_params, _session, socket) do
    # Current user will be fetched by the plug in the router
    current_user = socket.assigns[:current_user]
    changeset = User.changeset(%User{}, %{})
    today = Date.utc_today() |> Date.to_string()

    {:ok,
     socket
     |> assign(:form, to_form(changeset))
     |> assign(:selected_role, "user")
     |> assign(:show_admin_code, false)
     |> assign(:current_user, current_user)
     |> assign(:last_validated_params, %{})
     |> assign(:max_birthdate, today)}
  end

  def handle_event("validate", %{"user" => user_params}, socket) do
    # Remove admin_code from validation as it's not part of the user schema
    user_params_for_changeset = Map.delete(user_params, "admin_code")

    # Get existing validated params to preserve data when only role changes
    # LiveView should send all form fields, but we merge with last validated
    # params as a safety measure to ensure fields don't reset
    existing_params = socket.assigns[:last_validated_params] || %{}

    # Merge existing params with new params, giving priority to new params
    # This ensures that when role changes, all other fields are preserved
    merged_params = Map.merge(existing_params, user_params_for_changeset)

    changeset =
      %User{}
      |> User.changeset(merged_params)
      |> Map.put(:action, :validate)

    selected_role = Map.get(user_params, "role", socket.assigns[:selected_role] || "user")
    show_admin_code = selected_role == "admin"

    {:noreply,
     socket
     |> assign(:form, to_form(changeset))
     |> assign(:selected_role, selected_role)
     |> assign(:show_admin_code, show_admin_code)
     |> assign(:last_validated_params, merged_params)}
  end

  def handle_event("save", %{"user" => user_params}, socket) do
    role = Map.get(user_params, "role", "user")

    result =
      if role == "admin" do
        admin_code = Map.get(user_params, "admin_code", "")
        user_params_without_code = Map.delete(user_params, "admin_code")
        Accounts.register_admin(user_params_without_code, admin_code)
      else
        Accounts.register_user(user_params)
      end

    case result do
      {:ok, _user} ->
        {:noreply,
         socket
         |> put_flash(:info, "Account created successfully. Please log in.")
         |> push_navigate(to: ~p"/")}

      {:error, :invalid_admin_code} ->
        changeset =
          %User{}
          |> User.changeset(user_params)
          |> Ecto.Changeset.add_error(:admin_code, "is invalid")

        {:noreply,
         socket
         |> assign(:form, to_form(changeset))
         |> put_flash(:error, "Invalid admin code. Please check and try again.")}

      {:error, %Ecto.Changeset{} = changeset} ->
        {:noreply, assign(socket, :form, to_form(changeset))}
    end
  end
end
