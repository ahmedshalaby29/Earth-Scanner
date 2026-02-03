defmodule AgileprojectWeb.TripLive.Index do
  use AgileprojectWeb, :live_view

  alias Agileproject.Trips
  alias Agileproject.Trips.HighlightedRecommendations

  on_mount {AgileprojectWeb.UserAuth, :ensure_authenticated}

  @impl true
  def mount(_params, _session, socket) do
    current_user = socket.assigns.current_user
    trips = Trips.list_trips_for_user(current_user)

    {:ok,
     socket
     |> assign(:page_title, "Available Trips")
     |> assign(:current_user, current_user)
     |> assign(:filter_mode, :all)
     |> assign(:source_city, "")
     |> assign(:destination_city, "")
     |> assign(:filters, %{
       min_price: "",
       max_price: "",
       min_duration: "",
       max_duration: "",
       min_co2: "",
       max_co2: "",
       min_departure_date: "",
       max_departure_date: "",
       min_arrival_date: "",
       max_arrival_date: ""
     })
     |> assign(:sort_by, "")
     |> assign(:sort_order, "asc")
     |> assign(:search_history, Trips.list_search_history(current_user))
     |> assign_trip_results(trips)}
  end

  @impl true
  def handle_event("toggle_filter", %{"mode" => mode}, socket) do
    current_user = socket.assigns.current_user
    filter_mode = String.to_atom(mode)

    trips =
      case filter_mode do
        :upcoming -> Trips.list_upcoming_trips_by_admin(current_user.id)
        :past -> Trips.list_past_trips_by_admin(current_user.id)
        :all ->
          if current_user.role == "admin" do
            # Admin sees all their own trips (past + future)
            Trips.list_trips_by_admin(current_user.id)
          else
            # Regular users see all upcoming trips
            Trips.list_trips_for_user(current_user)
          end
      end

    {:noreply,
     socket
     |> assign(:filter_mode, filter_mode)
     |> assign_trip_results(trips)}
  end

  @impl true
  def handle_event(
        "search",
        %{"source_city" => source_city, "destination_city" => destination_city} = params,
        socket
      ) do
    current_user = socket.assigns.current_user
    source = if source_city == "", do: nil, else: source_city
    destination = if destination_city == "", do: nil, else: destination_city

    {display_filters, search_filters} = build_filters_from_params(params)

    # Add sorting to search filters
    sort_by = params["sort_by"] || ""
    sort_order = params["sort_order"] || "asc"

    search_filters =
      if sort_by != "" do
        Map.merge(search_filters, %{sort_by: sort_by, sort_order: sort_order})
      else
        search_filters
      end

    trips = Trips.search_trips_for_user(source, destination, search_filters, current_user)

    # Save search history
    if source_city != "" or destination_city != "" do
      Trips.save_search_history(current_user, %{
        source_city: source_city,
        destination_city: destination_city,
        filters: search_filters
      })
    end

    {:noreply,
     socket
     |> assign(:source_city, source_city)
     |> assign(:destination_city, destination_city)
     |> assign(:filters, display_filters)
     |> assign(:sort_by, sort_by)
     |> assign(:sort_order, sort_order)
     |> assign(:filter_mode, :search)
     |> assign(:search_history, Trips.list_search_history(current_user))
     |> assign_trip_results(trips)}
  end

  @impl true
  def handle_event("sort", %{"sort_by" => sort_by, "sort_order" => sort_order}, socket) do
    source = if socket.assigns.source_city == "", do: nil, else: socket.assigns.source_city

    destination =
      if socket.assigns.destination_city == "", do: nil, else: socket.assigns.destination_city

    # Build filters from current assigns
    search_filters = build_search_filters_from_assigns(socket.assigns)
    search_filters = Map.merge(search_filters, %{sort_by: sort_by, sort_order: sort_order})

    current_user = socket.assigns.current_user
    trips = Trips.search_trips_for_user(source, destination, search_filters, current_user)

    {:noreply,
     socket
     |> assign(:sort_by, sort_by)
     |> assign(:sort_order, sort_order)
     |> assign_trip_results(trips)}
  end

  @impl true
  def handle_event("clear_search", _params, socket) do
    current_user = socket.assigns.current_user
    trips = Trips.list_trips_for_user(current_user)

    {:noreply,
     socket
     |> assign(:source_city, "")
     |> assign(:destination_city, "")
     |> assign(:filters, %{
       min_price: "",
       max_price: "",
       min_duration: "",
       max_duration: "",
       min_co2: "",
       max_co2: "",
       min_departure_date: "",
       max_departure_date: "",
       min_arrival_date: "",
       max_arrival_date: ""
     })
     |> assign(:sort_by, "")
     |> assign(:sort_order, "asc")
     |> assign(:filter_mode, :all)
     |> assign_trip_results(trips)}
  end

  @impl true
  def handle_event("restore_search", %{"id" => id}, socket) do
    current_user = socket.assigns.current_user
    history = Agileproject.Repo.get!(Agileproject.Trips.SearchHistory, id)
    filters = history.filters || %{}

    # Convert string keys to atoms for internal logic if needed,
    # but search_trips handles mixed keys somewhat.
    # Actually search_trips expects atom keys for internal calls usually or handles both.
    # Let's check search_trips implementation again.
    # It handles both string and atom keys for filters.

    trips =
      Trips.search_trips_for_user(
        history.source_city,
        history.destination_city,
        filters,
        current_user
      )

    # We need to update the form values to match the restored search
    display_filters = %{
      min_price: filters["min_price"] || filters[:min_price] || "",
      max_price: filters["max_price"] || filters[:max_price] || "",
      min_duration: filters["min_duration"] || filters[:min_duration] || "",
      max_duration: filters["max_duration"] || filters[:max_duration] || "",
      min_co2: filters["min_co2"] || filters[:min_co2] || "",
      max_co2: filters["max_co2"] || filters[:max_co2] || "",
      min_departure_date: filters["min_departure_date"] || filters[:min_departure_date] || "",
      max_departure_date: filters["max_departure_date"] || filters[:max_departure_date] || "",
      min_arrival_date: filters["min_arrival_date"] || filters[:min_arrival_date] || "",
      max_arrival_date: filters["max_arrival_date"] || filters[:max_arrival_date] || ""
    }

    {:noreply,
     socket
     |> assign(:source_city, history.source_city || "")
     |> assign(:destination_city, history.destination_city || "")
     |> assign(:filters, display_filters)
     |> assign(:filter_mode, :search)
     |> assign_trip_results(trips)}
  end

  defp build_filters_from_params(params) do
    # Initialize display filters with empty strings for all filter fields (for UI)
    display_filters = %{
      min_price: params["min_price"] || "",
      max_price: params["max_price"] || "",
      min_duration: params["min_duration"] || "",
      max_duration: params["max_duration"] || "",
      min_co2: params["min_co2"] || "",
      max_co2: params["max_co2"] || "",
      min_departure_date: params["min_departure_date"] || "",
      max_departure_date: params["max_departure_date"] || "",
      min_arrival_date: params["min_arrival_date"] || "",
      max_arrival_date: params["max_arrival_date"] || ""
    }

    # Build the actual filter map for the search function (only include non-empty values)
    search_filters = %{}

    search_filters =
      if display_filters.min_price != "" do
        Map.put(search_filters, :min_price, display_filters.min_price)
      else
        search_filters
      end

    search_filters =
      if display_filters.max_price != "" do
        Map.put(search_filters, :max_price, display_filters.max_price)
      else
        search_filters
      end

    search_filters =
      if display_filters.min_duration != "" do
        Map.put(search_filters, :min_duration, String.to_integer(display_filters.min_duration))
      else
        search_filters
      end

    search_filters =
      if display_filters.max_duration != "" do
        Map.put(search_filters, :max_duration, String.to_integer(display_filters.max_duration))
      else
        search_filters
      end

    search_filters =
      if display_filters.min_co2 != "" do
        Map.put(search_filters, :min_co2, display_filters.min_co2)
      else
        search_filters
      end

    search_filters =
      if display_filters.max_co2 != "" do
        Map.put(search_filters, :max_co2, display_filters.max_co2)
      else
        search_filters
      end

    search_filters =
      if display_filters.min_departure_date != "" do
        case Date.from_iso8601(display_filters.min_departure_date) do
          {:ok, date} -> Map.put(search_filters, :min_departure_date, date)
          _ -> search_filters
        end
      else
        search_filters
      end

    search_filters =
      if display_filters.max_departure_date != "" do
        case Date.from_iso8601(display_filters.max_departure_date) do
          {:ok, date} -> Map.put(search_filters, :max_departure_date, date)
          _ -> search_filters
        end
      else
        search_filters
      end

    search_filters =
      if display_filters.min_arrival_date != "" do
        case Date.from_iso8601(display_filters.min_arrival_date) do
          {:ok, date} -> Map.put(search_filters, :min_arrival_date, date)
          _ -> search_filters
        end
      else
        search_filters
      end

    search_filters =
      if display_filters.max_arrival_date != "" do
        case Date.from_iso8601(display_filters.max_arrival_date) do
          {:ok, date} -> Map.put(search_filters, :max_arrival_date, date)
          _ -> search_filters
        end
      else
        search_filters
      end

    {display_filters, search_filters}
  end

  defp build_search_filters_from_assigns(assigns) do
    filters = %{}

    filters =
      if assigns.filters.min_price != "" do
        Map.put(filters, :min_price, assigns.filters.min_price)
      else
        filters
      end

    filters =
      if assigns.filters.max_price != "" do
        Map.put(filters, :max_price, assigns.filters.max_price)
      else
        filters
      end

    filters =
      if assigns.filters.min_duration != "" do
        Map.put(filters, :min_duration, String.to_integer(assigns.filters.min_duration))
      else
        filters
      end

    filters =
      if assigns.filters.max_duration != "" do
        Map.put(filters, :max_duration, String.to_integer(assigns.filters.max_duration))
      else
        filters
      end

    filters =
      if assigns.filters.min_co2 != "" do
        Map.put(filters, :min_co2, assigns.filters.min_co2)
      else
        filters
      end

    filters =
      if assigns.filters.max_co2 != "" do
        Map.put(filters, :max_co2, assigns.filters.max_co2)
      else
        filters
      end

    filters =
      if assigns.filters.min_departure_date != "" do
        case Date.from_iso8601(assigns.filters.min_departure_date) do
          {:ok, date} -> Map.put(filters, :min_departure_date, date)
          _ -> filters
        end
      else
        filters
      end

    filters =
      if assigns.filters.max_departure_date != "" do
        case Date.from_iso8601(assigns.filters.max_departure_date) do
          {:ok, date} -> Map.put(filters, :max_departure_date, date)
          _ -> filters
        end
      else
        filters
      end

    filters =
      if assigns.filters.min_arrival_date != "" do
        case Date.from_iso8601(assigns.filters.min_arrival_date) do
          {:ok, date} -> Map.put(filters, :min_arrival_date, date)
          _ -> filters
        end
      else
        filters
      end

    filters =
      if assigns.filters.max_arrival_date != "" do
        case Date.from_iso8601(assigns.filters.max_arrival_date) do
          {:ok, date} -> Map.put(filters, :max_arrival_date, date)
          _ -> filters
        end
      else
        filters
      end

    filters
  end

  defp assign_trip_results(socket, trips) do
    current_user = socket.assigns.current_user

    # Build a map of trip statuses (purchased/sold-out) for each trip
    trip_statuses =
      trips
      |> Enum.map(fn trip ->
        purchased = Trips.trip_purchased_by_user?(current_user, trip.id)
        sold_out = Trips.trip_sold_out?(trip)
        {trip.id, %{purchased: purchased, sold_out: sold_out}}
      end)
      |> Map.new()

    # Calculate average ratings and review counts for all trips
    trip_ids = Enum.map(trips, & &1.id)
    average_ratings = Trips.calculate_average_ratings_for_trips(trip_ids)

    # Calculate review counts for all trips
    review_counts =
      trip_ids
      |> Enum.map(fn trip_id ->
        count = Trips.count_reviews_for_trip(trip_id)
        {trip_id, count}
      end)
      |> Map.new()

    socket
    |> assign(:trips, trips)
    |> assign(:trip_statuses, trip_statuses)
    |> assign(:average_ratings, average_ratings)
    |> assign(:review_counts, review_counts)
    |> assign(:highlighted_cards, HighlightedRecommendations.build(trips))
  end
end
