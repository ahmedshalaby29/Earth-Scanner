defmodule AgileprojectWeb.TripLive.MyTrips do
  use AgileprojectWeb, :live_view

  alias Agileproject.Trips

  on_mount {AgileprojectWeb.UserAuth, :ensure_authenticated}

  @impl true
  def mount(_params, _session, socket) do
    current_user = socket.assigns.current_user

    if current_user.role == "admin" do
      # For admins: show trips they created
      all_trips = Trips.list_trips_by_admin(current_user.id)
      past_trips = Trips.list_past_trips_by_admin(current_user.id)
      upcoming_trips = Trips.list_upcoming_trips_by_admin(current_user.id)

      {:ok,
       socket
       |> assign(:page_title, "My Trips")
       |> assign(:current_user, current_user)
       |> assign(:is_admin, true)
       |> assign(:all_trips, all_trips)
       |> assign(:past_trips, past_trips)
       |> assign(:upcoming_trips, upcoming_trips)
       |> assign(:past_tickets, [])
       |> assign(:upcoming_tickets, [])}
    else
      # For regular users: show purchased trips
      past_tickets = Trips.list_user_past_trips(current_user)
      upcoming_tickets = Trips.list_user_upcoming_trips(current_user)

      {:ok,
       socket
       |> assign(:page_title, "My Trips")
       |> assign(:current_user, current_user)
       |> assign(:is_admin, false)
       |> assign(:past_tickets, past_tickets)
       |> assign(:upcoming_tickets, upcoming_tickets)
       |> assign(:all_trips, [])
       |> assign(:past_trips, [])
       |> assign(:upcoming_trips, [])}
    end
  end

  @impl true
  def handle_params(_params, _url, socket) do
    {:noreply, socket}
  end
end
