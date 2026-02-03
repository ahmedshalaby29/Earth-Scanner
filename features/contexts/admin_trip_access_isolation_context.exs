defmodule AdminTripAccessIsolationContext do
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
      "email" => "admin_isolation#{System.unique_integer()}@example.com"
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
  given_(~r/^another admin has created a trip from "(?<source>[^"]+)" to "(?<destination>[^"]+)"$/, fn state, %{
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

    {:ok, Map.put(state, :other_admin_trip, trip)}
  end)

  given_(~r/^I have created a trip from "(?<source>[^"]+)" to "(?<destination>[^"]+)"$/, fn state, %{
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

    trips = Map.get(state, :my_trips, [])
    {:ok, Map.put(state, :my_trips, [trip | trips]) |> Map.put(:my_trip, trip)}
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

    trips = Map.get(state, :my_trips, [])
    {:ok, Map.put(state, :my_trips, [trip | trips]) |> Map.put(:my_past_trip, trip)}
  end)

  given_(~r/^another admin has created a past trip from "(?<source>[^"]+)" to "(?<destination>[^"]+)"$/, fn state, %{
    source: source,
    destination: destination
  } ->
    other_admin = admin_fixture()

    trip = trip_fixture(%{
      source_city: source,
      destination_city: destination,
      departure_date: Date.utc_today() |> Date.add(-10),
      arrival_date: Date.utc_today() |> Date.add(-9),
      admin_id: other_admin.id
    })

    {:ok, Map.put(state, :other_admin_past_trip, trip)}
  end)

  given_(~r/^I have created (?<count>\d+) trips$/, fn state, %{count: count_str} ->
    admin = Map.get(state, :admin)
    count = String.to_integer(count_str)

    trips = for i <- 1..count do
      trip_fixture(%{
        source_city: "City#{i}A",
        destination_city: "City#{i}B",
        departure_date: Date.utc_today() |> Date.add(i),
        arrival_date: Date.utc_today() |> Date.add(i + 1),
        admin_id: admin.id
      })
    end

    {:ok, Map.put(state, :my_trips, trips)}
  end)

  given_(~r/^another admin has created (?<count>\d+) trips$/, fn state, %{count: count_str} ->
    other_admin = admin_fixture()
    count = String.to_integer(count_str)

    trips = for i <- 1..count do
      trip_fixture(%{
        source_city: "OtherCity#{i}A",
        destination_city: "OtherCity#{i}B",
        departure_date: Date.utc_today() |> Date.add(i),
        arrival_date: Date.utc_today() |> Date.add(i + 1),
        admin_id: other_admin.id
      })
    end

    {:ok, Map.put(state, :other_admin_trips, trips)}
  end)

  # When steps
  when_(~r/^I try to navigate to that trip's details page$/, fn state ->
    trip = Map.get(state, :other_admin_trip)
    navigate_to(base_url() <> "/trips/#{trip.id}")
    :timer.sleep(1500)
    {:ok, state}
  end)

  when_(~r/^I try to navigate to that trip's edit page$/, fn state ->
    trip = Map.get(state, :other_admin_trip)
    navigate_to(base_url() <> "/trips/#{trip.id}/edit")
    :timer.sleep(1500)
    {:ok, state}
  end)

  when_(~r/^I navigate to my trip's details page$/, fn state ->
    trip = Map.get(state, :my_trip)
    navigate_to(base_url() <> "/trips/#{trip.id}")
    :timer.sleep(1500)
    {:ok, state}
  end)

  when_(~r/^I navigate to my trip's edit page$/, fn state ->
    trip = Map.get(state, :my_trip)
    navigate_to(base_url() <> "/trips/#{trip.id}/edit")
    :timer.sleep(1500)
    {:ok, state}
  end)

  when_(~r/^I navigate to "(?<path>[^"]+)"$/, fn state, %{path: path} ->
    navigate_to(base_url() <> path)
    :timer.sleep(1500)
    {:ok, state}
  end)

  when_(~r/^I toggle filter to "(?<mode>[^"]+)"$/, fn state, %{mode: mode} ->
    # Click the filter button
    case mode do
      "upcoming" ->
        click({:id, "filter-upcoming-btn"})
      "past" ->
        click({:id, "filter-past-btn"})
      "all" ->
        click({:id, "filter-all-btn"})
    end
    :timer.sleep(1000)
    {:ok, state}
  end)

  when_(~r/^the system calls list_trips_by_admin with my ID$/, fn state ->
    admin = Map.get(state, :admin)
    trips = Trips.list_trips_by_admin(admin.id)
    {:ok, Map.put(state, :query_result, trips)}
  end)

  when_(~r/^the system calls get_admin_trip! with that trip's ID and my admin ID$/, fn state ->
    trip = Map.get(state, :other_admin_trip)
    admin = Map.get(state, :admin)

    result = try do
      Trips.get_admin_trip!(trip.id, admin.id)
      {:ok, :no_error}
    rescue
      e in Ecto.NoResultsError -> {:error, :not_found}
    end

    {:ok, Map.put(state, :query_result, result)}
  end)

  # Then steps
  then_(~r/^I should be redirected to "(?<path>[^"]+)"$/, fn state, %{path: path} ->
    :timer.sleep(500)
    current_url = current_url()
    assert String.ends_with?(current_url, path),
      "Expected to be redirected to #{path}, but current URL is #{current_url}"
    {:ok, state}
  end)

  then_(~r/^I should see an error message "(?<message>[^"]+)"$/, fn state, %{message: message} ->
    :timer.sleep(500)
    page_text = page_source()
    # Check for the error message in the flash or on the page
    assert String.contains?(page_text, message) || String.contains?(page_text, String.downcase(message)),
      "Expected to see error message: '#{message}'"
    {:ok, state}
  end)

  then_(~r/^I should see "(?<text>[^"]+)"$/, fn state, %{text: text} ->
    page_text = page_source()
    assert String.contains?(page_text, text),
      "Expected to see '#{text}' on the page"
    {:ok, state}
  end)

  then_(~r/^I should not see "(?<text>[^"]+)"$/, fn state, %{text: text} ->
    page_text = page_source()
    refute String.contains?(page_text, text),
      "Expected NOT to see '#{text}' on the page"
    {:ok, state}
  end)

  then_(~r/^I should see "Edit" button$/, fn state ->
    page_text = page_source()
    assert String.contains?(page_text, "Edit") || String.contains?(page_text, "edit"),
      "Expected to see 'Edit' button"
    {:ok, state}
  end)

  then_(~r/^I should see "Delete" button$/, fn state ->
    page_text = page_source()
    assert String.contains?(page_text, "Delete") || String.contains?(page_text, "delete"),
      "Expected to see 'Delete' button"
    {:ok, state}
  end)

  then_(~r/^I should see the trip form with current data$/, fn state ->
    page_text = page_source()
    trip = Map.get(state, :my_trip)

    assert String.contains?(page_text, "Edit Trip"),
      "Expected to see 'Edit Trip' heading"
    assert String.contains?(page_text, trip.source_city),
      "Expected to see source city in the form"
    assert String.contains?(page_text, trip.destination_city),
      "Expected to see destination city in the form"
    {:ok, state}
  end)

  then_(~r/^I should not see an "Edit" button for that trip$/, fn state ->
    trip = Map.get(state, :other_admin_trip)
    page_text = page_source()

    # Check that there's no edit link for the specific trip
    refute String.contains?(page_text, "/trips/#{trip.id}/edit"),
      "Expected NOT to see edit link for other admin's trip"
    {:ok, state}
  end)

  then_(~r/^I should see an "Edit" button for that trip$/, fn state ->
    trip = Map.get(state, :my_trip)
    page_text = page_source()

    # Check that there's an edit link for the specific trip
    assert String.contains?(page_text, "/trips/#{trip.id}/edit"),
      "Expected to see edit link for my trip"
    {:ok, state}
  end)

  then_(~r/^it should return exactly (?<count>\d+) trips$/, fn state, %{count: count_str} ->
    expected_count = String.to_integer(count_str)
    trips = Map.get(state, :query_result)

    assert length(trips) == expected_count,
      "Expected #{expected_count} trips but got #{length(trips)}"
    {:ok, state}
  end)

  then_(~r/^all trips should have my admin_id$/, fn state ->
    admin = Map.get(state, :admin)
    trips = Map.get(state, :query_result)

    assert Enum.all?(trips, fn trip -> trip.admin_id == admin.id end),
      "Expected all trips to have admin_id #{admin.id}"
    {:ok, state}
  end)

  then_(~r/^it should raise Ecto\.NoResultsError$/, fn state ->
    result = Map.get(state, :query_result)

    assert result == {:error, :not_found},
      "Expected Ecto.NoResultsError to be raised"
    {:ok, state}
  end)
end
