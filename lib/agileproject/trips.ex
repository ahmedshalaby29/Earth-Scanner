defmodule Agileproject.Trips do
  @moduledoc """
  The Trips context.
  """

  import Ecto.Query, warn: false
  alias Agileproject.Repo

  alias Agileproject.Trips.Trip
  alias Agileproject.Trips.SearchHistory
  alias Agileproject.Trips.Ticket
  alias Agileproject.Trips.Review
  alias Agileproject.Payment.MockPaymentService

  @doc """
  Returns the list of trips.

  ## Examples

      iex> list_trips()
      [%Trip{}, ...]

  """
  def list_trips do
    Repo.all(Trip)
  end

  @doc """
  Returns the list of trips filtered based on user role.

  For regular users, only returns upcoming trips (departure_date >= today).
  For admin users, returns all trips.

  ## Examples

      iex> list_trips_for_user(regular_user)
      [%Trip{}, ...] # only upcoming trips

      iex> list_trips_for_user(admin_user)
      [%Trip{}, ...] # all trips

  """
  def list_trips_for_user(user) do
    today = Date.utc_today()

    if user.role == "admin" do
      # Admin can only see their own trips
      Trip
      |> where([t], t.admin_id == ^user.id)
      |> where([t], t.departure_date >= ^today)
      |> Repo.all()
    else
      Trip
      |> where([t], t.departure_date >= ^today)
      |> Repo.all()
    end
  end

  @doc """
  Returns all past trips in the system (for admin viewing).

  ## Examples

      iex> list_all_past_trips()
      [%Trip{}, ...]

  """
  def list_all_past_trips do
    today = Date.utc_today()

    Trip
    |> where([t], t.departure_date < ^today)
    |> order_by([t], desc: t.departure_date)
    |> Repo.all()
  end

  @doc """
  Gets a single trip.

  Raises `Ecto.NoResultsError` if the Trip does not exist.

  ## Examples

      iex> get_trip!(123)
      %Trip{}

      iex> get_trip!(456)
      ** (Ecto.NoResultsError)

  """
  def get_trip!(id), do: Repo.get!(Trip, id)

  @doc """
  Returns the list of trips created by a specific admin.

  ## Examples

      iex> list_trips_by_admin(admin_id)
      [%Trip{}, ...]

  """
  def list_trips_by_admin(admin_id) do
    Trip
    |> where([t], t.admin_id == ^admin_id)
    |> order_by([t], desc: t.inserted_at)
    |> Repo.all()
  end

  @doc """
  Returns upcoming trips created by a specific admin.
  Only includes trips with departure_date > today (future trips, excluding today).

  ## Examples

      iex> list_upcoming_trips_by_admin(admin_id)
      [%Trip{}, ...]

  """
  def list_upcoming_trips_by_admin(admin_id) do
    today = Date.utc_today()

    Trip
    |> where([t], t.admin_id == ^admin_id)
    |> where([t], t.departure_date > ^today)
    |> order_by([t], asc: t.departure_date)
    |> Repo.all()
  end

  @doc """
  Returns past trips created by a specific admin.
  Only includes trips with departure_date < today (past trips, excluding today).

  ## Examples

      iex> list_past_trips_by_admin(admin_id)
      [%Trip{}, ...]

  """
  def list_past_trips_by_admin(admin_id) do
    today = Date.utc_today()

    Trip
    |> where([t], t.admin_id == ^admin_id)
    |> where([t], t.departure_date < ^today)
    |> order_by([t], desc: t.departure_date)
    |> Repo.all()
  end

  @doc """
  Gets a single trip that belongs to a specific admin.

  Raises `Ecto.NoResultsError` if the Trip does not exist or doesn't belong to the admin.

  ## Examples

      iex> get_admin_trip!(123, admin_id)
      %Trip{}

      iex> get_admin_trip!(456, admin_id)
      ** (Ecto.NoResultsError)

  """
  def get_admin_trip!(id, admin_id) do
    Trip
    |> where([t], t.id == ^id and t.admin_id == ^admin_id)
    |> Repo.one!()
  end

  @doc """
  Creates a trip for a specific admin.

  ## Examples

      iex> create_trip(admin_id, %{field: value})
      {:ok, %Trip{}}

      iex> create_trip(admin_id, %{field: bad_value})
      {:error, %Ecto.Changeset{}}

  """
  def create_trip(admin_id, attrs) when is_integer(admin_id) do
    # Normalize attrs to have string keys
    normalized_attrs =
      attrs
      |> Enum.map(fn {k, v} -> {to_string(k), v} end)
      |> Map.new()

    attrs_with_admin = Map.put(normalized_attrs, "admin_id", admin_id)

    %Trip{}
    |> Trip.changeset(attrs_with_admin)
    |> Repo.insert()
  end

  @doc """
  Creates a trip (generic version).

  ## Examples

      iex> create_trip(%{field: value})
      {:ok, %Trip{}}

      iex> create_trip(%{field: bad_value})
      {:error, %Ecto.Changeset{}}

  """
  def create_trip(attrs) when is_map(attrs) do
    %Trip{}
    |> Trip.changeset(attrs)
    |> Repo.insert()
  end

  @doc """
  Updates a trip.

  ## Examples

      iex> update_trip(trip, %{field: new_value})
      {:ok, %Trip{}}

      iex> update_trip(trip, %{field: bad_value})
      {:error, %Ecto.Changeset{}}

  """
  def update_trip(%Trip{} = trip, attrs) do
    trip
    |> Trip.changeset(attrs)
    |> Repo.update()
  end

  @doc """
  Deletes a trip.

  ## Examples

      iex> delete_trip(trip)
      {:ok, %Trip{}}

      iex> delete_trip(trip)
      {:error, %Ecto.Changeset{}}

  """
  def delete_trip(%Trip{} = trip) do
    Repo.delete(trip)
  end

  @doc """
  Calculates a recommended price for a trip based on similar trips in the database.

  Similar trips are those with the same transportation mean and similar duration (± 1 day).
  Returns the average price of similar trips, or nil if no similar trips found.

  ## Examples

      iex> get_recommended_price("plane", 5)
      %Decimal{} # average price

      iex> get_recommended_price("bus", 10)
      nil # no similar trips found

  """
  def get_recommended_price(transportation_mean, duration_days, exclude_trip_id \\ nil)

  def get_recommended_price(transportation_mean, duration_days, exclude_trip_id)
      when is_binary(transportation_mean) and transportation_mean != "" and
             is_integer(duration_days) do
    # Find trips with same transportation mean and duration within ± 1 day
    min_duration = max(duration_days - 1, 0)
    max_duration = duration_days + 1

    query =
      from t in Trip,
        where: t.transportation_mean == ^transportation_mean,
        where: t.duration_days >= ^min_duration and t.duration_days <= ^max_duration,
        select: t.price

    # Exclude the trip being edited if exclude_trip_id is provided
    query =
      if exclude_trip_id do
        from t in query, where: t.id != ^exclude_trip_id
      else
        query
      end

    prices = Repo.all(query)

    case prices do
      [] ->
        nil

      prices ->
        # Calculate average price
        sum = Enum.reduce(prices, Decimal.new(0), &Decimal.add/2)
        count = Decimal.new(length(prices))
        Decimal.div(sum, count)
    end
  end

  def get_recommended_price(_transportation_mean, _duration_days, _exclude_trip_id), do: nil

  @doc """
  Searches for trips by source and destination cities with optional filters.

  Both city parameters are optional. If both are nil, returns all trips.
  Empty strings are treated as explicit "no match" and return an empty list.
  The search is case-insensitive and matches partial city names.

  Filters can include:
  - min_price, max_price (decimal strings)
  - min_duration, max_duration (integers)
  - min_co2, max_co2 (decimal strings)
  - min_departure_date, max_departure_date (Date structs)
  - min_arrival_date, max_arrival_date (Date structs)

  ## Examples

      iex> search_trips("Paris", "London")
      [%Trip{}, ...]

      iex> search_trips("Paris", nil, %{min_price: "100.00"})
      [%Trip{}, ...]

      iex> search_trips(nil, nil, %{min_duration: 3, max_duration: 5})
      [%Trip{}, ...]

  """
  def search_trips(source_city, destination_city, filters \\ %{}) do
    search_trips_for_user(source_city, destination_city, filters, nil)
  end

  @doc """
  Searches for trips with user-based filtering.

  For regular users, past trips are automatically excluded.
  For admin users or when user is nil, all matching trips are returned.

  ## Examples

      iex> search_trips_for_user("Paris", "London", %{}, regular_user)
      [%Trip{}, ...] # only upcoming trips

  """
  def search_trips_for_user(source_city, destination_city, filters, user) do
    # Empty strings explicitly mean "no match"
    if source_city == "" || destination_city == "" do
      []
    else
      query = from(t in Trip)

      # Filter trips based on user role
      query =
        cond do
          user && user.role == "admin" ->
            # Admin can only see their own future trips
            today = Date.utc_today()
            from t in query,
              where: t.admin_id == ^user.id and t.departure_date >= ^today

          user ->
            # Regular users see all future trips
            today = Date.utc_today()
            from t in query, where: t.departure_date >= ^today

          true ->
            # No user (nil) - show all future trips
            today = Date.utc_today()
            from t in query, where: t.departure_date >= ^today
        end

      # City search filters
      query =
        if source_city && String.trim(source_city) != "" do
          from t in query,
            where: ilike(t.source_city, ^"%#{source_city}%")
        else
          query
        end

      query =
        if destination_city && String.trim(destination_city) != "" do
          from t in query,
            where: ilike(t.destination_city, ^"%#{destination_city}%")
        else
          query
        end

      # Price filters
      query =
        if filters[:min_price] || filters["min_price"] do
          min_price =
            case filters[:min_price] || filters["min_price"] do
              price when is_binary(price) -> Decimal.new(price)
              price -> price
            end

          from t in query,
            where: t.price >= ^min_price
        else
          query
        end

      query =
        if filters[:max_price] || filters["max_price"] do
          max_price =
            case filters[:max_price] || filters["max_price"] do
              price when is_binary(price) -> Decimal.new(price)
              price -> price
            end

          from t in query,
            where: t.price <= ^max_price
        else
          query
        end

      # Duration filters
      query =
        if filters[:min_duration] || filters["min_duration"] do
          min_duration = filters[:min_duration] || filters["min_duration"]

          from t in query,
            where: t.duration_days >= ^min_duration
        else
          query
        end

      query =
        if filters[:max_duration] || filters["max_duration"] do
          max_duration = filters[:max_duration] || filters["max_duration"]

          from t in query,
            where: t.duration_days <= ^max_duration
        else
          query
        end

      # CO2 filters
      query =
        if filters[:min_co2] || filters["min_co2"] do
          min_co2 =
            case filters[:min_co2] || filters["min_co2"] do
              co2 when is_binary(co2) -> Decimal.new(co2)
              co2 -> co2
            end

          from t in query,
            where: t.co2_degree >= ^min_co2
        else
          query
        end

      query =
        if filters[:max_co2] || filters["max_co2"] do
          max_co2 =
            case filters[:max_co2] || filters["max_co2"] do
              co2 when is_binary(co2) -> Decimal.new(co2)
              co2 -> co2
            end

          from t in query,
            where: t.co2_degree <= ^max_co2
        else
          query
        end

      # Departure date filters
      query =
        if filters[:min_departure_date] || filters["min_departure_date"] do
          min_date = filters[:min_departure_date] || filters["min_departure_date"]

          from t in query,
            where: t.departure_date >= ^min_date
        else
          query
        end

      query =
        if filters[:max_departure_date] || filters["max_departure_date"] do
          max_date = filters[:max_departure_date] || filters["max_departure_date"]

          from t in query,
            where: t.departure_date <= ^max_date
        else
          query
        end

      # Arrival date filters
      query =
        if filters[:min_arrival_date] || filters["min_arrival_date"] do
          min_date = filters[:min_arrival_date] || filters["min_arrival_date"]

          from t in query,
            where: t.arrival_date >= ^min_date
        else
          query
        end

      query =
        if filters[:max_arrival_date] || filters["max_arrival_date"] do
          max_date = filters[:max_arrival_date] || filters["max_arrival_date"]

          from t in query,
            where: t.arrival_date <= ^max_date
        else
          query
        end

      # Apply sorting
      query = apply_sorting(query, filters)

      Repo.all(query)
    end
  end

  defp apply_sorting(query, filters) do
    sort_by = filters[:sort_by] || filters["sort_by"]
    sort_order = filters[:sort_order] || filters["sort_order"] || "asc"

    case sort_by do
      "price" ->
        if sort_order == "desc" do
          from t in query, order_by: [desc: t.price]
        else
          from t in query, order_by: [asc: t.price]
        end

      "co2" ->
        if sort_order == "desc" do
          from t in query, order_by: [desc: t.co2_degree]
        else
          from t in query, order_by: [asc: t.co2_degree]
        end

      "duration" ->
        if sort_order == "desc" do
          from t in query, order_by: [desc: t.duration_days]
        else
          from t in query, order_by: [asc: t.duration_days]
        end

      _ ->
        # Invalid or no sort_by, return query as is
        query
    end
  end

  @doc """
  Returns an `%Ecto.Changeset{}` for tracking trip changes.

  ## Examples

      iex> change_trip(trip)
      %Ecto.Changeset{data: %Trip{}}

  """
  def change_trip(%Trip{} = trip, attrs \\ %{}) do
    Trip.changeset(trip, attrs)
  end

  @doc """
  Returns up to 5 similar trips based on source city, destination city, and price.

  For regular users, past trips are excluded from recommendations.
  The current trip is always excluded.

  Similarity is calculated using:
  - Source city match (exact or partial)
  - Destination city match (exact or partial)
  - Price proximity

  ## Examples

      iex> get_similar_trips(trip, regular_user, 5)
      [%Trip{}, ...] # up to 5 similar upcoming trips

      iex> get_similar_trips(trip, admin_user, 5)
      [%Trip{}, ...] # up to 5 similar trips including past

  """
  def get_similar_trips(trip, user, limit \\ 5) do
    today = Date.utc_today()

    # Base query excluding the current trip
    query = from(t in Trip, where: t.id != ^trip.id)

    # Filter out past trips for regular users
    query =
      if user.role != "admin" do
        from t in query, where: t.departure_date >= ^today
      else
        query
      end

    # Get all candidate trips
    candidates = Repo.all(query)

    # Calculate similarity scores and sort
    candidates
    |> Enum.map(fn candidate ->
      score = calculate_similarity_score(trip, candidate)
      {candidate, score}
    end)
    |> Enum.sort_by(fn {_trip, score} -> score end, :desc)
    |> Enum.take(limit)
    |> Enum.map(fn {trip, _score} -> trip end)
  end

  defp calculate_similarity_score(base_trip, candidate) do
    # Source city similarity (0-40 points)
    source_score = city_similarity_score(base_trip.source_city, candidate.source_city, 40)

    # Destination city similarity (0-40 points)
    destination_score =
      city_similarity_score(base_trip.destination_city, candidate.destination_city, 40)

    # Price similarity (0-20 points)
    price_score = price_similarity_score(base_trip.price, candidate.price, 20)

    source_score + destination_score + price_score
  end

  defp city_similarity_score(city1, city2, max_score) do
    city1_lower = String.downcase(city1 || "")
    city2_lower = String.downcase(city2 || "")

    cond do
      # Exact match
      city1_lower == city2_lower ->
        max_score

      # Partial match (one contains the other)
      String.contains?(city1_lower, city2_lower) or String.contains?(city2_lower, city1_lower) ->
        max_score * 0.7

      # First letter match
      String.first(city1_lower) == String.first(city2_lower) ->
        max_score * 0.3

      # No match
      true ->
        0
    end
  end

  defp price_similarity_score(price1, price2, max_score) do
    p1 = Decimal.to_float(price1)
    p2 = Decimal.to_float(price2)

    # Calculate percentage difference
    avg_price = (p1 + p2) / 2

    if avg_price == 0 do
      max_score
    else
      diff_percentage = abs(p1 - p2) / avg_price

      cond do
        # Very similar (within 10%)
        diff_percentage <= 0.1 -> max_score
        # Similar (within 25%)
        diff_percentage <= 0.25 -> max_score * 0.8
        # Somewhat similar (within 50%)
        diff_percentage <= 0.5 -> max_score * 0.5
        # Different (within 100%)
        diff_percentage <= 1.0 -> max_score * 0.2
        # Very different
        true -> 0
      end
    end
  end

  @doc """
  Saves a search history record for a user.
  Maintains a maximum of 5 records per user by deleting the oldest ones.
  """
  def save_search_history(user, attrs) do
    attrs =
      attrs
      |> Enum.map(fn {k, v} -> {to_string(k), v} end)
      |> Map.new()
      |> Map.put("user_id", user.id)

    %SearchHistory{}
    |> SearchHistory.changeset(attrs)
    |> Repo.insert()
    |> case do
      {:ok, search_history} ->
        prune_search_history(user.id)
        {:ok, search_history}

      error ->
        error
    end
  end

  defp prune_search_history(user_id) do
    # Find IDs of records to delete (everything after the 5th most recent)
    ids_to_delete_query =
      from s in SearchHistory,
        where: s.user_id == ^user_id,
        order_by: [desc: s.inserted_at, desc: s.id],
        offset: 5,
        select: s.id

    Repo.delete_all(from s in SearchHistory, where: s.id in subquery(ids_to_delete_query))
  end

  @doc """
  Returns the search history for a user, ordered by most recent first.
  """
  def list_search_history(user) do
    from(s in SearchHistory,
      where: s.user_id == ^user.id,
      order_by: [desc: s.inserted_at, desc: s.id]
    )
    |> Repo.all()
  end

  ## Tickets

  @spec user_has_ticket?(atom() | %{:id => any(), optional(any()) => any()}, any()) :: boolean()
  @doc """
  Check if a user already has a ticket for a trip.
  """
  def user_has_ticket?(user, trip_id) do
    from(t in Ticket,
      where:
        t.user_id == ^user.id and t.trip_id == ^trip_id and
          t.payment_status == "completed",
      limit: 1
    )
    |> Repo.exists?()
  end

  @doc """
  Check if a trip is sold out (all tickets sold).
  """
  def trip_sold_out?(trip) do
    available = trip.available_tickets - (trip.sold_tickets || 0)
    available == 0
  end

  @doc """
  Check if a trip has been purchased by a user.
  """
  def trip_purchased_by_user?(user, trip_id) do
    user_has_ticket?(user, trip_id)
  end

  @doc """
  Gets a user's ticket for a specific trip.
  Returns nil if no ticket exists.
  """
  def get_user_ticket_for_trip(user, trip_id) do
    from(t in Ticket,
      where:
        t.user_id == ^user.id and t.trip_id == ^trip_id and
          t.payment_status == "completed",
      order_by: [desc: t.inserted_at],
      limit: 1
    )
    |> Repo.one()
  end

  @doc """
  Purchase a ticket for a trip.

  Validates ticket availability, processes payment, and creates ticket record.
  Updates trip's sold_tickets counter on successful purchase.

  Returns `{:ok, ticket}` on success or `{:error, reason}` on failure.
  """
  def purchase_ticket(user, trip_id, attrs) do
    trip = get_trip!(trip_id)

    with :ok <- validate_not_already_purchased(user, trip_id),
         :ok <- validate_ticket_availability(trip, attrs),
         :ok <- validate_points_redemption(user, attrs),
         {:ok, payment_result} <- process_payment(trip, attrs, user),
         {:ok, ticket} <- create_ticket(user, trip, attrs, payment_result) do
      update_trip_tickets(trip, attrs["quantity"] || attrs[:quantity] || 1)

      # Deduct points only after successful ticket creation
      points_to_redeem = get_points_to_redeem(attrs)
      updated_user =
        if points_to_redeem > 0 do
          {:ok, user_after_deduction} = deduct_loyalty_points(user, points_to_redeem)
          user_after_deduction
        else
          user
        end

      # Award loyalty points for the booking (using updated user)
      award_loyalty_points(updated_user, ticket)

      {:ok, ticket}
    else
      {:error, reason} -> {:error, reason}
    end
  end

  defp validate_not_already_purchased(user, trip_id) do
    if user_has_ticket?(user, trip_id) do
      {:error, "You already have a ticket for this trip"}
    else
      :ok
    end
  end

  defp validate_ticket_availability(trip, attrs) do
    quantity = attrs["quantity"] || attrs[:quantity] || 1
    available = trip.available_tickets - (trip.sold_tickets || 0)

    cond do
      Date.compare(trip.departure_date, Date.utc_today()) != :gt ->
        {:error, "Cannot purchase tickets for past trips"}

      quantity <= 0 ->
        {:error, "Invalid quantity"}

      available == 0 ->
        {:error, "No tickets available"}

      quantity > available ->
        {:error, "Not enough tickets available"}

      true ->
        :ok
    end
  end

  defp process_payment(trip, attrs, _user) do
    quantity = attrs["quantity"] || attrs[:quantity] || 1
    payment_method = attrs["payment_method"] || attrs[:payment_method] || "credit_card"
    points_to_redeem = get_points_to_redeem(attrs)

    # Calculate base price
    base_price = Decimal.mult(trip.price, Decimal.new(quantity))

    # Apply points discount (1 point = €1)
    discount = Decimal.new(points_to_redeem)
    total_price = Decimal.max(Decimal.sub(base_price, discount), Decimal.new("0"))

    MockPaymentService.process_payment(%{
      amount: Decimal.to_float(total_price),
      payment_method: payment_method
    })
    |> case do
      {:ok, transaction_id} ->
        {:ok, %{transaction_id: transaction_id, total_price: total_price, points_redeemed: points_to_redeem}}

      {:error, reason} ->
        {:error, "Payment failed: #{reason}"}
    end
  end

  defp get_points_to_redeem(attrs) do
    points = attrs["points_to_redeem"] || attrs[:points_to_redeem] || 0
    if is_binary(points), do: String.to_integer(points), else: points
  end

  defp validate_points_redemption(user, attrs) do
    points_to_redeem = get_points_to_redeem(attrs)

    if points_to_redeem > 0 do
      available_points = user.loyalty_points || 0

      if points_to_redeem > available_points do
        {:error, "Cannot redeem more points than available"}
      else
        :ok
      end
    else
      :ok
    end
  end

  defp deduct_loyalty_points(user, points_to_redeem) do
    alias Agileproject.Accounts
    new_points = max(0, (user.loyalty_points || 0) - points_to_redeem)
    Accounts.update_user_loyalty_points(user, new_points)
  end

  defp create_ticket(user, trip, attrs, payment_result) do
    quantity = attrs["quantity"] || attrs[:quantity] || 1
    booking_reference = Ticket.generate_booking_reference()
    points_redeemed = payment_result.points_redeemed || 0

    ticket_attrs = %{
      user_id: user.id,
      trip_id: trip.id,
      quantity: quantity,
      total_price: payment_result.total_price,
      payment_status: "completed",
      payment_method: attrs["payment_method"] || attrs[:payment_method] || "credit_card",
      payment_transaction_id: payment_result.transaction_id,
      booking_reference: booking_reference,
      purchased_at: DateTime.utc_now(),
      points_redeemed: points_redeemed
    }

    %Ticket{}
    |> Ticket.changeset(ticket_attrs)
    |> Repo.insert()
  end

  defp update_trip_tickets(trip, quantity) do
    new_sold_tickets = (trip.sold_tickets || 0) + quantity

    trip
    |> Ecto.Changeset.change(sold_tickets: new_sold_tickets)
    |> Repo.update()
  end

  @doc """
  Returns the list of tickets for a user.
  """
  def list_user_tickets(user) do
    from(t in Ticket,
      where: t.user_id == ^user.id,
      order_by: [desc: t.purchased_at],
      preload: [:trip]
    )
    |> Repo.all()
  end

  @doc """
  Returns the list of past purchased trips for a user.
  Past trips are those where the arrival_date has passed.
  """
  def list_user_past_trips(user) do
    today = Date.utc_today()

    from(t in Ticket,
      join: trip in Trip,
      on: t.trip_id == trip.id,
      where: t.user_id == ^user.id and trip.arrival_date < ^today,
      where: t.payment_status == "completed",
      order_by: [desc: trip.arrival_date],
      preload: [:trip]
    )
    |> Repo.all()
  end

  @doc """
  Returns the list of upcoming purchased trips for a user.
  Upcoming trips are those where the departure_date is today or in the future.
  """
  def list_user_upcoming_trips(user) do
    today = Date.utc_today()

    from(t in Ticket,
      join: trip in Trip,
      on: t.trip_id == trip.id,
      where: t.user_id == ^user.id and trip.departure_date >= ^today,
      where: t.payment_status == "completed",
      order_by: [asc: trip.departure_date],
      preload: [:trip]
    )
    |> Repo.all()
  end

  @doc """
  Gets a single ticket.
  """
  def get_ticket!(id), do: Repo.get!(Ticket, id) |> Repo.preload([:user, :trip])

  @doc """
  Gets a ticket by booking reference.
  """
  def get_ticket_by_reference(booking_reference) do
    Repo.get_by(Ticket, booking_reference: booking_reference)
    |> case do
      nil -> {:error, "Ticket not found"}
      ticket -> {:ok, Repo.preload(ticket, [:user, :trip])}
    end
  end

  @doc """
  Returns a purchased ticket before the trip departure date.

  Validates that:
  - The ticket belongs to the user
  - The trip hasn't departed yet
  - The ticket isn't already cancelled

  Processes refund and updates ticket status to "cancelled".
  Reopens the seat by decreasing the trip's sold_tickets counter.

  Returns `{:ok, ticket}` on success or `{:error, reason}` on failure.
  """
  def return_ticket(user, ticket_id) do
    ticket = get_ticket!(ticket_id)
    trip = ticket.trip

    with :ok <- validate_ticket_ownership(user, ticket),
         :ok <- validate_ticket_not_cancelled(ticket),
         :ok <- validate_trip_not_departed(trip),
         {:ok, _refund_result} <- process_refund(ticket),
         {:ok, updated_ticket} <- cancel_ticket(ticket) do
      update_trip_tickets_on_return(trip, ticket.quantity)

      # Remove the 1 point that was awarded for this purchase
      # Note: Redeemed points are NOT restored - they remain deducted
      # Only the 1 awarded point is removed, and only the money paid is refunded
      remove_loyalty_points(user, updated_ticket)

      {:ok, updated_ticket}
    else
      {:error, reason} -> {:error, reason}
    end
  end

  defp validate_ticket_ownership(user, ticket) do
    if ticket.user_id == user.id do
      :ok
    else
      {:error, "You can only return your own tickets"}
    end
  end

  defp validate_ticket_not_cancelled(ticket) do
    if ticket.payment_status == "cancelled" do
      {:error, "Ticket is already cancelled"}
    else
      :ok
    end
  end

  defp validate_trip_not_departed(trip) do
    today = Date.utc_today()

    if Date.compare(trip.departure_date, today) == :gt do
      :ok
    else
      {:error, "Cannot return ticket on or after departure date"}
    end
  end

  defp process_refund(ticket) do
    if ticket.payment_transaction_id do
      amount = Decimal.to_float(ticket.total_price)

      # Try to decode hex-encoded transaction ID if it doesn't start with "TXN-MOCK-"
      transaction_id =
        if String.starts_with?(ticket.payment_transaction_id, "TXN-MOCK-") do
          ticket.payment_transaction_id
        else
          # Try to decode as hex
          case Base.decode16(ticket.payment_transaction_id, case: :mixed) do
            {:ok, decoded} when is_binary(decoded) -> decoded
            _ -> ticket.payment_transaction_id
          end
        end

      MockPaymentService.refund_payment(transaction_id, amount)
      |> case do
        {:ok, _refund_result} -> {:ok, :refunded}
        {:error, reason} -> {:error, "Refund failed: #{reason}"}
      end
    else
      {:ok, :no_transaction_id}
    end
  end

  defp cancel_ticket(ticket) do
    ticket
    |> Ecto.Changeset.change(payment_status: "cancelled")
    |> Repo.update()
  end

  defp update_trip_tickets_on_return(trip, quantity) do
    new_sold_tickets = max(0, (trip.sold_tickets || 0) - quantity)

    trip
    |> Ecto.Changeset.change(sold_tickets: new_sold_tickets)
    |> Repo.update()
  end

  ## Reviews

  @doc """
  Creates a review for a trip.

  Users can only review trips they have purchased and completed.
  """
  def create_review(user, trip_id, attrs) do
    with {:ok, trip} <- get_trip_for_review(trip_id),
         :ok <- validate_trip_completed(trip),
         :ok <- validate_user_purchased_trip(user, trip_id) do
      %Review{}
      |> Review.changeset(Map.merge(attrs, %{"user_id" => user.id, "trip_id" => trip_id}))
      |> Repo.insert()
    else
      {:error, reason} -> {:error, reason}
    end
  end

  @doc """
  Gets a review by ID.
  """
  def get_review!(id), do: Repo.get!(Review, id)

  @doc """
  Lists all reviews for a trip.
  """
  def list_reviews_for_trip(trip_id) do
    Review
    |> where([r], r.trip_id == ^trip_id)
    |> order_by([r], desc: r.inserted_at)
    |> preload(:user)
    |> Repo.all()
  end

  @doc """
  Counts the number of reviews for a trip.
  """
  def count_reviews_for_trip(trip_id) do
    Review
    |> where([r], r.trip_id == ^trip_id)
    |> Repo.aggregate(:count, :id)
  end

  @doc """
  Gets a user's review for a specific trip.
  """
  def get_user_review_for_trip(user_id, trip_id) do
    Review
    |> where([r], r.user_id == ^user_id and r.trip_id == ^trip_id)
    |> Repo.one()
  end

  @doc """
  Checks if a user can review a trip.

  Returns :ok if user has purchased and trip is completed.
  """
  def can_review_trip?(user, trip_id) do
    with {:ok, trip} <- get_trip_for_review(trip_id),
         :ok <- validate_trip_completed(trip),
         :ok <- validate_user_purchased_trip(user, trip_id) do
      :ok
    else
      {:error, _reason} -> false
    end
  end

  defp validate_trip_completed(trip) do
    today = Date.utc_today()

    if Date.compare(trip.arrival_date, today) == :lt do
      :ok
    else
      {:error, "Trip must be completed before you can review it"}
    end
  end

  defp get_trip_for_review(trip_id) do
    case Repo.get(Trip, trip_id) do
      nil -> {:error, "Trip not found"}
      trip -> {:ok, trip}
    end
  end

  defp validate_user_purchased_trip(user, trip_id) do
    ticket =
      Ticket
      |> where([t], t.user_id == ^user.id and t.trip_id == ^trip_id)
      |> where([t], t.payment_status == "completed")
      |> Repo.one()

    if ticket do
      :ok
    else
      {:error, "You must purchase the trip before you can review it"}
    end
  end

  @doc """
  Updates a review.

  Users can only update their own reviews.
  """
  def update_review(user, review_id, attrs) do
    review = get_review!(review_id)

    with :ok <- validate_review_ownership(user, review) do
      review
      |> Review.update_changeset(attrs)
      |> Repo.update()
    else
      {:error, reason} -> {:error, reason}
    end
  end

  @doc """
  Deletes a review.

  Users can only delete their own reviews.
  """
  def delete_review(user, review_id) do
    review = get_review!(review_id)

    with :ok <- validate_review_ownership(user, review) do
      Repo.delete(review)
    else
      {:error, reason} -> {:error, reason}
    end
  end

  defp validate_review_ownership(user, review) do
    if review.user_id == user.id do
      :ok
    else
      {:error, "You can only modify your own reviews"}
    end
  end

  @doc """
  Calculates the average rating for a trip.

  Returns nil if the trip has no reviews, otherwise returns a float rounded to 1 decimal place.

  ## Examples

      iex> calculate_average_rating(trip_id)
      4.5

      iex> calculate_average_rating(trip_id_with_no_reviews)
      nil

  """
  def calculate_average_rating(trip_id) do
    query =
      from r in Review,
        where: r.trip_id == ^trip_id,
        select: avg(r.rating)

    case Repo.one(query) do
      nil -> nil
      avg_rating when is_nil(avg_rating) -> nil
      avg_rating ->
        # Convert Decimal to float and round to 1 decimal place
        avg_rating
        |> Decimal.to_float()
        |> Float.round(1)
    end
  end

  @doc """
  Calculates average ratings for multiple trips efficiently.

  Returns a map of trip_id => average_rating.

  ## Examples

      iex> calculate_average_ratings_for_trips([1, 2, 3])
      %{1 => 4.5, 2 => 3.2, 3 => nil}

  """
  def calculate_average_ratings_for_trips(trip_ids) when is_list(trip_ids) do
    if trip_ids == [] do
      %{}
    else
      query =
        from r in Review,
          where: r.trip_id in ^trip_ids,
          group_by: r.trip_id,
          select: {r.trip_id, avg(r.rating)}

      results =
        query
        |> Repo.all()
        |> Enum.map(fn {trip_id, avg_rating} ->
          rounded_rating =
            avg_rating
            |> Decimal.to_float()
            |> Float.round(1)

          {trip_id, rounded_rating}
        end)
        |> Map.new()

      # Add nil entries for trips with no reviews
      trip_ids
      |> Enum.map(fn trip_id -> {trip_id, Map.get(results, trip_id)} end)
      |> Map.new()
    end
  end

  ## Loyalty Points

  @doc """
  Awards loyalty points to a user for a completed ticket purchase.

  Each booking earns 1 point. Points are only awarded once per ticket.
  Points are not awarded for cancelled or failed bookings.
  """
  def award_loyalty_points(user, ticket) do
    alias Agileproject.Accounts

    # Ensure ticket is completed and points haven't been awarded yet
    if ticket.payment_status == "completed" and not ticket.points_awarded do
      # Award 1 point per booking (not per quantity)
      points_to_award = 1

      # Update user's loyalty points
      new_points = (user.loyalty_points || 0) + points_to_award
      {:ok, updated_user} = Accounts.update_user_loyalty_points(user, new_points)

      # Mark ticket as points awarded
      ticket
      |> Ecto.Changeset.change(points_awarded: true)
      |> Repo.update()

      {:ok, updated_user, points_to_award}
    else
      {:error, "Points cannot be awarded for this ticket"}
    end
  end

  @doc """
  Removes loyalty points from a user when a ticket is returned.

  Only removes points if they were previously awarded for this ticket.
  Note: Redeemed points are NOT restored - only the 1 awarded point is removed.
  """
  def remove_loyalty_points(user, ticket) do
    alias Agileproject.Accounts

    # Only remove points if they were awarded for this ticket
    if ticket.points_awarded do
      points_to_remove = 1

      # Get fresh user data from database to ensure we have current points
      fresh_user = Accounts.get_user!(user.id)

      # Update user's loyalty points (ensure it doesn't go below 0)
      new_points = max(0, (fresh_user.loyalty_points || 0) - points_to_remove)
      {:ok, updated_user} = Accounts.update_user_loyalty_points(fresh_user, new_points)

      # Mark ticket as points not awarded
      ticket
      |> Ecto.Changeset.change(points_awarded: false)
      |> Repo.update()

      {:ok, updated_user, points_to_remove}
    else
      {:ok, user, 0}
    end
  end

  @doc """
  Gets the loyalty points balance for a user.
  """
  def get_user_loyalty_points(user) do
    user.loyalty_points || 0
  end
end
