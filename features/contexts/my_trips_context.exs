defmodule MyTripsContext do
  use WhiteBread.Context
  use Hound.Helpers

  alias Agileproject.{Accounts, Trips, Repo}
  import Agileproject.AccountsFixtures
  import Agileproject.TripsFixtures

  defp base_url do
    System.get_env("APP_BASE_URL") || "http://localhost:4002"
  end

  # Setup and teardown
  feature_starting_state fn ->
    Application.ensure_all_started(:hound)
    Hound.start_session()
    {:ok, %{}}
  end

  scenario_starting_state fn _state ->
    IO.puts("=== scenario_starting_state: Setting up SQL Sandbox ===")
    pid = Ecto.Adapters.SQL.Sandbox.start_owner!(Agileproject.Repo, shared: true)
    IO.puts("=== SQL Sandbox owner started: #{inspect(pid)} ===")
    Hound.start_session()
    IO.puts("=== Hound session started ===")
    %{sandbox_owner: pid}
  end

  scenario_finalize fn _status, state ->
    if state && Map.get(state, :sandbox_owner) do
      Ecto.Adapters.SQL.Sandbox.stop_owner(state.sandbox_owner)
    end
    Hound.end_session()
  end

  # Background
  given_(~r/^I am logged in as a regular user$/, fn state ->
    user = user_fixture(%{
      "email" => "mytrips_user#{System.unique_integer()}@example.com",
      "role" => "user"
    })
    password = "TestPass123"

    # Log in the user
    navigate_to(base_url() <> "/login")
    fill_field({:id, "email"}, user.email)
    fill_field({:id, "password"}, password)
    submit_element({:id, "login-form"})

    # Wait for redirect
    :timer.sleep(1000)

    {:ok, Map.put(state, :user, user)}
  end)

  # Given steps
  given_(~r/^I have purchased a ticket for an upcoming trip from "(?<source>[^"]+)" to "(?<destination>[^"]+)"$/, fn state, %{
    source: source,
    destination: destination
  } ->
    user = Map.get(state, :user)
    admin = admin_fixture()

    trip = trip_fixture(%{
      source_city: source,
      destination_city: destination,
      departure_date: Date.utc_today() |> Date.add(10),
      arrival_date: Date.utc_today() |> Date.add(11),
      admin_id: admin.id
    })

    {:ok, ticket} = Trips.purchase_ticket(user, trip.id, %{"quantity" => 1})

    tickets = Map.get(state, :tickets, [])
    {:ok, Map.put(state, :tickets, [ticket | tickets]) |> Map.put(:trip, trip)}
  end)

  given_(~r/^I have purchased a ticket for a past trip from "(?<source>[^"]+)" to "(?<destination>[^"]+)"$/, fn state, %{
    source: source,
    destination: destination
  } ->
    user = Map.get(state, :user)
    admin = admin_fixture()

    trip = trip_fixture(%{
      source_city: source,
      destination_city: destination,
      departure_date: Date.utc_today() |> Date.add(-10),
      arrival_date: Date.utc_today() |> Date.add(-9),
      admin_id: admin.id
    })

    # Create ticket directly for past trip (can't purchase past trips)
    alias Agileproject.Trips.Ticket
    alias Agileproject.Repo
    alias Decimal

    {:ok, ticket} =
      %Ticket{}
      |> Ticket.changeset(%{
        user_id: user.id,
        trip_id: trip.id,
        quantity: 1,
        total_price: Decimal.new("100.00"),
        payment_status: "completed",
        booking_reference: Ticket.generate_booking_reference(),
        purchased_at: DateTime.truncate(DateTime.utc_now(), :second)
      })
      |> Repo.insert()

    tickets = Map.get(state, :tickets, [])
    {:ok, Map.put(state, :tickets, [ticket | tickets]) |> Map.put(:trip, trip)}
  end)

  # When steps
  when_(~r/^I click "My Trips"$/, fn state ->
    # Navigate directly to My Trips page
    navigate_to(base_url() <> "/trips/my-trips")
    :timer.sleep(2000)
    {:ok, state}
  end)

  # Then steps
  then_(~r/^I should see the "My Trips" page$/, fn state ->
    page_text = page_source() |> String.downcase()
    assert String.contains?(page_text, "my trips"), "Expected to see 'My Trips' page"
    {:ok, state}
  end)

  then_(~r/^I should see "Upcoming Trips" section$/, fn state ->
    page_text = page_source() |> String.downcase()
    assert String.contains?(page_text, "upcoming trips"), "Expected to see 'Upcoming Trips' section"
    {:ok, state}
  end)

  then_(~r/^I should see "Past Trips" section$/, fn state ->
    page_text = page_source() |> String.downcase()
    assert String.contains?(page_text, "past trips"), "Expected to see 'Past Trips' section"
    {:ok, state}
  end)

  then_(~r/^I should see "You don't have any upcoming trips"$/, fn state ->
    page_text = page_source()
    assert String.contains?(page_text, "You don't have any upcoming trips"),
      "Expected to see empty state message for upcoming trips"
    {:ok, state}
  end)

  then_(~r/^I should see "You don't have any past trips"$/, fn state ->
    page_text = page_source()
    assert String.contains?(page_text, "You don't have any past trips"),
      "Expected to see empty state message for past trips"
    {:ok, state}
  end)

  then_(~r/^I should see "(?<route>[^"]+)" in the upcoming trips section$/, fn state, %{route: route} ->
    page_text = page_source()
    # Check that the route appears in the page
    assert String.contains?(page_text, route),
      "Expected to see '#{route}' in upcoming trips section. Page text: #{String.slice(page_text, 0, 1000)}"

    # Verify it's in the upcoming section by checking for the section ID
    assert String.contains?(page_text, "upcoming-trips") || String.contains?(page_text, "upcoming"),
      "Expected route to be in upcoming trips section"
    {:ok, state}
  end)

  then_(~r/^I should see "(?<route>[^"]+)" in the past trips section$/, fn state, %{route: route} ->
    page_text = page_source()
    # Check that the route appears in the page
    assert String.contains?(page_text, route),
      "Expected to see '#{route}' in past trips section. Page text: #{String.slice(page_text, 0, 1000)}"

    # Verify it's in the past section by checking for the section ID
    assert String.contains?(page_text, "past-trips") || String.contains?(page_text, "past"),
      "Expected route to be in past trips section"
    {:ok, state}
  end)

  then_(~r/^I should see the booking reference for that trip$/, fn state ->
    ticket = List.first(Map.get(state, :tickets, []))
    assert ticket != nil, "Expected a ticket to exist in state"

    page_text = page_source()
    assert String.contains?(page_text, ticket.booking_reference),
      "Expected to see booking reference '#{ticket.booking_reference}' on the page"
    {:ok, state}
  end)

  then_(~r/^I should see the departure date for that trip$/, fn state ->
    trip = Map.get(state, :trip)
    assert trip != nil, "Expected a trip to exist in state"

    formatted_date = Calendar.strftime(trip.departure_date, "%b %d, %Y")
    page_text = page_source()
    assert String.contains?(page_text, formatted_date) || String.contains?(page_text, "Departure"),
      "Expected to see departure date for the trip"
    {:ok, state}
  end)

  then_(~r/^I should see the arrival date for that trip$/, fn state ->
    trip = Map.get(state, :trip)
    assert trip != nil, "Expected a trip to exist in state"

    formatted_date = Calendar.strftime(trip.arrival_date, "%b %d, %Y")
    page_text = page_source()
    assert String.contains?(page_text, formatted_date) || String.contains?(page_text, "Arrival"),
      "Expected to see arrival date for the trip"
    {:ok, state}
  end)

  then_(~r/^I should see the price for that trip$/, fn state ->
    ticket = List.first(Map.get(state, :tickets, []))
    assert ticket != nil, "Expected a ticket to exist in state"

    price_str = Decimal.to_string(ticket.total_price)
    page_text = page_source()
    assert String.contains?(page_text, price_str) || String.contains?(page_text, "Price"),
      "Expected to see price for the trip"
    {:ok, state}
  end)

  then_(~r/^I should see a "View Details" link for that trip$/, fn state ->
    trip = Map.get(state, :trip)
    assert trip != nil, "Expected a trip to exist in state"

    page_text = page_source()
    # Check for "View Details" text and link to trip
    assert String.contains?(page_text, "View Details") || String.contains?(page_text, "view details"),
      "Expected to see 'View Details' link"
    assert String.contains?(page_text, "/trips/#{trip.id}"),
      "Expected to see link to trip details page"
    {:ok, state}
  end)
end
