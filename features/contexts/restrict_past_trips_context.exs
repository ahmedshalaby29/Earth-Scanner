defmodule RestrictPastTripsContext do
  use WhiteBread.Context
  use Hound.Helpers
  alias Agileproject.{Repo, Trips}
  alias Agileproject.Trips.Trip
  IO.puts("RestrictPastTripsContext loaded successfully")

  defp base_url do
    System.get_env("APP_BASE_URL") || "http://localhost:4002"
  end

  # Registration steps
  given_(~r/^I register as a new regular user$/, fn state ->
    username = "user_#{:rand.uniform(100000)}"
    email = "user#{:rand.uniform(100000)}@example.com"
    password = "UserPass123!"

    # Create user directly in DB (more reliable than UI registration)
    user_attrs = %{
      "username" => username,
      "email" => email,
      "password" => password,
      "password_confirmation" => password,
      "role" => "user",
      "name" => "Test",
      "last_name" => "User",
      "birthdate" => ~D[1990-01-01],
      "nationality" => "American",
      "address" => "123 Test St",
      "phone" => "+1234567890"
    }

    changeset =
      %Agileproject.Accounts.User{}
      |> Agileproject.Accounts.User.changeset(user_attrs)

    {:ok, user} = Repo.insert(changeset)

    # Login as user
    navigate_to(base_url() <> "/login")
    :timer.sleep(1000)
    fill_field({:id, "email"}, email)
    fill_field({:id, "password"}, password)
    submit_element({:id, "login-form"})
    :timer.sleep(2000)

    {:ok, state |> Map.put(:current_user, user) |> Map.put(:user_email, email)}
  end)

  given_(~r/^I register as a new admin user$/, fn state ->
    username = "admin_#{:rand.uniform(100000)}"
    email = "admin#{:rand.uniform(100000)}@example.com"
    password = "AdminPass123!"

    # Create admin directly in DB
    admin_attrs = %{
      "username" => username,
      "email" => email,
      "password" => password,
      "password_confirmation" => password,
      "role" => "admin",
      "name" => "Test",
      "last_name" => "Admin",
      "birthdate" => ~D[1990-01-01],
      "nationality" => "American",
      "address" => "123 Test St",
      "phone" => "+1234567890"
    }

    changeset =
      %Agileproject.Accounts.User{}
      |> Agileproject.Accounts.User.admin_changeset(admin_attrs)

    {:ok, admin} = Repo.insert(changeset)

    # Login as admin
    navigate_to(base_url() <> "/login")
    :timer.sleep(1000)
    fill_field({:id, "email"}, email)
    fill_field({:id, "password"}, password)
    submit_element({:id, "login-form"})
    :timer.sleep(2000)

    {:ok, state |> Map.put(:current_user, admin) |> Map.put(:admin_email, email)}
  end)

  # Trip creation steps
  given_(~r/^an admin has created a past trip$/, fn state ->
    admin = create_test_admin()

    trip = create_past_trip(admin.id, %{
      source_city: "PastCity",
      destination_city: "PastDestination"
    })

    {:ok, Map.put(state, :past_trip, trip)}
  end)

  given_(~r/^an admin has created a future trip$/, fn state ->
    admin = create_test_admin()
    tomorrow = Date.utc_today() |> Date.add(1)
    day_after = Date.utc_today() |> Date.add(2)

    trip_attrs = %{
      "source_city" => "FutureCity",
      "destination_city" => "FutureDestination",
      "departure_date" => tomorrow,
      "arrival_date" => day_after,
      "price" => "149.99",
      "co2_degree" => "60.5",
      "transportation_mean" => "train",
      "available_tickets" => 100
    }

    {:ok, trip} = Trips.create_trip(admin.id, trip_attrs)
    {:ok, Map.put(state, :future_trip, trip)}
  end)

  given_(~r/^an admin has created a past trip with source "(?<source>[^"]+)" and destination "(?<dest>[^"]+)"$/,
    fn state, %{source: source, dest: dest} ->
      admin = create_test_admin()

      trip = create_past_trip(admin.id, %{
        source_city: source,
        destination_city: dest
      })

      {:ok, Map.put(state, :past_trip, trip)}
    end)

  given_(~r/^an admin has created a future trip with source "(?<source>[^"]+)" and destination "(?<dest>[^"]+)"$/,
    fn state, %{source: source, dest: dest} ->
      admin = create_test_admin()
      tomorrow = Date.utc_today() |> Date.add(1)
      day_after = Date.utc_today() |> Date.add(2)

      trip_attrs = %{
        "source_city" => source,
        "destination_city" => dest,
        "departure_date" => tomorrow,
        "arrival_date" => day_after,
        "price" => "149.99",
        "co2_degree" => "60.5",
        "transportation_mean" => "train",
        "available_tickets" => 100
      }

      {:ok, trip} = Trips.create_trip(admin.id, trip_attrs)
      {:ok, Map.put(state, :future_trip, trip)}
    end)

  given_(~r/^I create a past trip$/, fn state ->
    current_user = Map.get(state, :current_user)

    trip = create_past_trip(current_user.id, %{
      source_city: "MyPastCity",
      destination_city: "MyPastDest",
      price: "79.99",
      co2_degree: "40.5",
      transportation_mean: "bus",
      available_tickets: 30
    })

    {:ok, Map.put(state, :past_trip, trip)}
  end)

  given_(~r/^I create a future trip$/, fn state ->
    current_user = Map.get(state, :current_user)
    tomorrow = Date.utc_today() |> Date.add(1)
    day_after = Date.utc_today() |> Date.add(2)

    trip_attrs = %{
      "source_city" => "MyFutureCity",
      "destination_city" => "MyFutureDest",
      "departure_date" => tomorrow,
      "arrival_date" => day_after,
      "price" => "199.99",
      "co2_degree" => "70.5",
      "transportation_mean" => "plane",
      "available_tickets" => 80
    }

    {:ok, trip} = Trips.create_trip(current_user.id, trip_attrs)
    {:ok, Map.put(state, :future_trip, trip)}
  end)

  given_(~r/^I create a past trip with source "(?<source>[^"]+)" and destination "(?<dest>[^"]+)"$/,
    fn state, %{source: source, dest: dest} ->
      current_user = Map.get(state, :current_user)

      trip = create_past_trip(current_user.id, %{
        source_city: source,
        destination_city: dest
      })

      {:ok, Map.put(state, :past_trip, trip)}
    end)

  given_(~r/^an admin has created a trip departing today$/, fn state ->
    admin = create_test_admin()
    today = Date.utc_today()
    tomorrow = Date.utc_today() |> Date.add(1)

    trip_attrs = %{
      "source_city" => "TodayCity",
      "destination_city" => "TodayDest",
      "departure_date" => today,
      "arrival_date" => tomorrow,
      "price" => "89.99",
      "co2_degree" => "45.5",
      "transportation_mean" => "train",
      "available_tickets" => 60
    }

    {:ok, trip} = Trips.create_trip(admin.id, trip_attrs)
    {:ok, Map.put(state, :today_trip, trip)}
  end)

  # Navigation steps
  when_(~r/^I navigate to the trips page$/, fn state ->
    navigate_to(base_url() <> "/trips")
    :timer.sleep(2000)
    {:ok, state}
  end)

  when_(~r/^I try to access the past trips page$/, fn state ->
    navigate_to(base_url() <> "/trips/past")
    :timer.sleep(2000)
    {:ok, state}
  end)

  when_(~r/^I navigate to the past trips page$/, fn state ->
    navigate_to(base_url() <> "/trips/past")
    :timer.sleep(2000)
    {:ok, state}
  end)

  when_(~r/^I click on the My Past filter button$/, fn state ->
    click({:id, "filter-past-btn"})
    :timer.sleep(1500)
    {:ok, state}
  end)

  when_(~r/^I search for trips from "(?<source>[^"]+)"$/, fn state, %{source: source} ->
    fill_field({:id, "search-source-city"}, source)
    click({:id, "search-submit-btn"})
    :timer.sleep(1500)
    {:ok, state}
  end)

  # Assertion steps
  then_(~r/^I should see the future trip$/, fn state ->
    :timer.sleep(500)
    page_text = page_source()
    assert String.contains?(page_text, "FutureCity") or String.contains?(page_text, "MyFutureCity"),
           "Expected to see the future trip"
    {:ok, state}
  end)

  then_(~r/^I should not see the past trip$/, fn state ->
    :timer.sleep(500)
    page_text = page_source()
    refute String.contains?(page_text, "PastCity") and String.contains?(page_text, "PastDestination"),
           "Expected not to see the past trip"
    {:ok, state}
  end)

  then_(~r/^I should see the past trip$/, fn state ->
    :timer.sleep(500)
    page_text = page_source()
    past_trip = Map.get(state, :past_trip)

    if past_trip do
      assert String.contains?(page_text, past_trip.source_city),
             "Expected to see the past trip with source '#{past_trip.source_city}'"
    else
      assert String.contains?(page_text, "MyPastCity") or String.contains?(page_text, "PastCity"),
             "Expected to see the past trip"
    end

    {:ok, state}
  end)

  then_(~r/^I should not see the future trip$/, fn state ->
    :timer.sleep(500)
    page_text = page_source()
    refute String.contains?(page_text, "MyFutureCity"),
           "Expected not to see the future trip"
    {:ok, state}
  end)

  then_(~r/^I should be redirected to the trips page$/, fn state ->
    :timer.sleep(500)
    current_url = current_url()
    assert String.contains?(current_url, "/trips"),
           "Expected to be redirected to trips page, but URL is '#{current_url}'"
    refute String.contains?(current_url, "/trips/past"),
           "Expected not to be on past trips page"
    {:ok, state}
  end)

  then_(~r/^I should see an error message about authorization$/, fn state ->
    :timer.sleep(500)
    page_text = page_source()
    assert String.contains?(page_text, "not authorized") or
           String.contains?(page_text, "Access Denied"),
           "Expected to see authorization error message"
    {:ok, state}
  end)

  then_(~r/^I should see "(?<text>[^"]+)"$/, fn state, %{text: text} ->
    :timer.sleep(500)
    page_text = page_source()
    assert String.contains?(page_text, text),
           "Expected to see text '#{text}'"
    {:ok, state}
  end)

  then_(~r/^I should not see "(?<text>[^"]+)"$/, fn state, %{text: text} ->
    :timer.sleep(500)
    page_text = page_source()
    refute String.contains?(page_text, text),
           "Expected not to see text '#{text}'"
    {:ok, state}
  end)

  then_(~r/^I should see the trip departing today$/, fn state ->
    :timer.sleep(500)
    page_text = page_source()
    assert String.contains?(page_text, "TodayCity"),
           "Expected to see the trip departing today"
    {:ok, state}
  end)

  # Setup Hound and SQL Sandbox
  feature_starting_state(fn ->
    Application.ensure_all_started(:hound)
    %{}
  end)

  scenario_starting_state(fn _state ->
    pid = Ecto.Adapters.SQL.Sandbox.start_owner!(Agileproject.Repo, shared: true)
    Hound.start_session()
    %{sandbox_owner: pid}
  end)

  scenario_finalize(fn _status, state ->
    if state && Map.get(state, :sandbox_owner) do
      Ecto.Adapters.SQL.Sandbox.stop_owner(state.sandbox_owner)
    end
    Hound.end_session()
  end)

  # Helper function to create test admin
  defp create_test_admin do
    admin_attrs = %{
      "username" => "test_admin_#{:rand.uniform(100000)}",
      "email" => "testadmin#{:rand.uniform(100000)}@example.com",
      "password" => "AdminPass123",
      "password_confirmation" => "AdminPass123",
      "role" => "admin",
      "name" => "Test",
      "last_name" => "Admin",
      "birthdate" => ~D[1990-01-01],
      "nationality" => "American",
      "address" => "123 Test St",
      "phone" => "+1234567890"
    }

    changeset =
      %Agileproject.Accounts.User{}
      |> Agileproject.Accounts.User.admin_changeset(admin_attrs)

    {:ok, admin} = Repo.insert(changeset)
    admin
  end

  # Helper function to create past trips (bypasses date validation)
  defp create_past_trip(admin_id, attrs) do
    departure_date = attrs[:departure_date] || Date.add(Date.utc_today(), -2)
    arrival_date = attrs[:arrival_date] || Date.add(Date.utc_today(), -1)
    duration_days = Date.diff(arrival_date, departure_date)

    trip = %Trip{
      source_city: attrs[:source_city] || "PastCity",
      destination_city: attrs[:destination_city] || "PastDest",
      departure_date: departure_date,
      arrival_date: arrival_date,
      duration_days: duration_days,
      price: Decimal.new(attrs[:price] || "99.99"),
      co2_degree: Decimal.new(attrs[:co2_degree] || "50.5"),
      transportation_mean: attrs[:transportation_mean] || "plane",
      available_tickets: attrs[:available_tickets] || 50,
      sold_tickets: 0,
      admin_id: admin_id
    }

    {:ok, inserted_trip} = Repo.insert(trip)
    inserted_trip
  end
end
