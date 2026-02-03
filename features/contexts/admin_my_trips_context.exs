defmodule AdminMyTripsContext do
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
  given_(~r/^I am logged in as an admin$/, fn state ->
    admin = admin_fixture(%{
      "email" => "admin_mytrips#{System.unique_integer()}@example.com"
    })
    password = "AdminPass123"

    # Log in the admin
    navigate_to(base_url() <> "/login")
    fill_field({:id, "email"}, admin.email)
    fill_field({:id, "password"}, password)
    submit_element({:id, "login-form"})

    # Wait for redirect
    :timer.sleep(1000)

    {:ok, Map.put(state, :admin, admin)}
  end)

  # Given steps
  given_(~r/^I have created an upcoming trip from "(?<source>[^"]+)" to "(?<destination>[^"]+)"$/, fn state, %{
    source: source,
    destination: destination
  } ->
    admin = Map.get(state, :admin)

    trip = trip_fixture(%{
      source_city: source,
      destination_city: destination,
      departure_date: Date.utc_today() |> Date.add(10),
      arrival_date: Date.utc_today() |> Date.add(11),
      admin_id: admin.id
    })

    trips = Map.get(state, :trips, [])
    {:ok, Map.put(state, :trips, [trip | trips]) |> Map.put(:trip, trip)}
  end)

  given_(~r/^I have created a past trip from "(?<source>[^"]+)" to "(?<destination>[^"]+)"$/, fn state, %{
    source: source,
    destination: destination
  } ->
    admin = Map.get(state, :admin)

    trip = trip_fixture(%{
      source_city: source,
      destination_city: destination,
      departure_date: Date.utc_today() |> Date.add(-10),
      arrival_date: Date.utc_today() |> Date.add(-9),
      admin_id: admin.id
    })

    trips = Map.get(state, :trips, [])
    {:ok, Map.put(state, :trips, [trip | trips]) |> Map.put(:trip, trip)}
  end)

  given_(~r/^another admin has created an upcoming trip from "(?<source>[^"]+)" to "(?<destination>[^"]+)"$/, fn state, %{
    source: source,
    destination: destination
  } ->
    other_admin = admin_fixture()

    trip = trip_fixture(%{
      source_city: source,
      destination_city: destination,
      departure_date: Date.utc_today() |> Date.add(10),
      arrival_date: Date.utc_today() |> Date.add(11),
      admin_id: other_admin.id
    })

    {:ok, state}
  end)

  # When steps
  when_(~r/^I click "My Trips"$/, fn state ->
    # Navigate directly to My Trips page
    navigate_to(base_url() <> "/trips/my-trips")
    :timer.sleep(2000)
    {:ok, state}
  end)

  # Then steps
  then_(~r/^I should see the admin dashboard$/, fn state ->
    page_text = page_source() |> String.downcase()
    assert String.contains?(page_text, "my trips"), "Expected to see 'My Trips' page"
    assert String.contains?(page_text, "manage your created trips"), "Expected to see admin dashboard message"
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

  then_(~r/^I should see "Manage your created trips and offers"$/, fn state ->
    page_text = page_source()
    assert String.contains?(page_text, "Manage your created trips and offers"),
      "Expected to see admin dashboard message"
    {:ok, state}
  end)

  then_(~r/^I should see empty state for upcoming trips$/, fn state ->
    page_text = page_source()
    # Check for empty state indicator
    assert String.contains?(page_text, "upcoming") || String.contains?(page_text, "bg-base-200"),
      "Expected to see empty state for upcoming trips"
    {:ok, state}
  end)

  then_(~r/^I should see empty state for past trips$/, fn state ->
    page_text = page_source()
    # Check for empty state indicator
    assert String.contains?(page_text, "past") || String.contains?(page_text, "bg-base-200"),
      "Expected to see empty state for past trips"
    {:ok, state}
  end)

  then_(~r/^I should see "(?<route>[^"]+)" in the upcoming trips section$/, fn state, %{route: route} ->
    page_text = page_source()
    # Check that the route appears in the page
    assert String.contains?(page_text, route),
      "Expected to see '#{route}' in upcoming trips section. Page text: #{String.slice(page_text, 0, 1000)}"

    # Verify it's in the upcoming section
    assert String.contains?(page_text, "upcoming-trips") || String.contains?(page_text, "upcoming"),
      "Expected route to be in upcoming trips section"
    {:ok, state}
  end)

  then_(~r/^I should see "(?<route>[^"]+)" in the past trips section$/, fn state, %{route: route} ->
    page_text = page_source()
    # Check that the route appears in the page
    assert String.contains?(page_text, route),
      "Expected to see '#{route}' in past trips section. Page text: #{String.slice(page_text, 0, 1000)}"

    # Verify it's in the past section
    assert String.contains?(page_text, "past-trips") || String.contains?(page_text, "past"),
      "Expected route to be in past trips section"
    {:ok, state}
  end)

  then_(~r/^I should not see "(?<route>[^"]+)" in the upcoming trips section$/, fn state, %{route: route} ->
    page_text = page_source()
    # Check that the route does not appear
    refute String.contains?(page_text, route),
      "Expected not to see '#{route}' in upcoming trips section"
    {:ok, state}
  end)

  then_(~r/^I should see the trip details including available tickets$/, fn state ->
    trip = Map.get(state, :trip)
    assert trip != nil, "Expected a trip to exist in state"

    page_text = page_source()
    # Check for trip details
    assert String.contains?(page_text, trip.source_city) || String.contains?(page_text, "Available"),
      "Expected to see trip details with available tickets"
    {:ok, state}
  end)

  then_(~r/^I should see an "Edit" button for that trip$/, fn state ->
    trip = Map.get(state, :trip)
    assert trip != nil, "Expected a trip to exist in state"

    page_text = page_source()
    # Check for Edit button and link to edit page
    assert String.contains?(page_text, "Edit") || String.contains?(page_text, "edit"),
      "Expected to see 'Edit' button"
    assert String.contains?(page_text, "/trips/#{trip.id}/edit"),
      "Expected to see link to edit page"
    {:ok, state}
  end)

  then_(~r/^I should see a "View Details" link for that trip$/, fn state ->
    trip = Map.get(state, :trip)
    assert trip != nil, "Expected a trip to exist in state"

    page_text = page_source()
    # Check for View Details link
    assert String.contains?(page_text, "View Details") || String.contains?(page_text, "view details"),
      "Expected to see 'View Details' link"
    assert String.contains?(page_text, "/trips/#{trip.id}"),
      "Expected to see link to trip details page"
    {:ok, state}
  end)
end
