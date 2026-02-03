defmodule AgileprojectWeb.TripLive.Past do
  use AgileprojectWeb, :live_view

  alias Agileproject.Trips
  alias Agileproject.Trips.HighlightedRecommendations

  on_mount {AgileprojectWeb.UserAuth, :ensure_authenticated}

  @impl true
  def mount(_params, _session, socket) do
    current_user = socket.assigns.current_user

    # Only admins can view their past trips
    if current_user.role == "admin" do
      trips = Trips.list_past_trips_by_admin(current_user.id)

      {:ok,
       socket
       |> assign(:page_title, "My Past Trips")
       |> assign(:current_user, current_user)
       |> assign_trip_results(trips)}
    else
      {:ok,
       socket
       |> put_flash(:error, "You are not authorized to view this page.")
       |> redirect(to: ~p"/trips")}
    end
  end

  defp assign_trip_results(socket, trips) do
    socket
    |> assign(:trips, trips)
    |> assign(:highlighted_cards, HighlightedRecommendations.build(trips))
  end
end
