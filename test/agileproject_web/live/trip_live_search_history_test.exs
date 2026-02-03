defmodule AgileprojectWeb.TripLive.SearchHistoryTest do
  use AgileprojectWeb.ConnCase

  import Phoenix.LiveViewTest
  import Agileproject.AccountsFixtures

  alias Agileproject.Trips

  setup do
    # Create a regular user
    user = user_fixture()

    # Create an admin for trips
    admin_attrs = %{
      "username" => "admin_test",
      "email" => "admin@example.com",
      "password" => "AdminPass123",
      "password_confirmation" => "AdminPass123",
      "role" => "admin",
      "name" => "Admin",
      "last_name" => "Test",
      "birthdate" => ~D[1990-01-01],
      "nationality" => "American",
      "address" => "123 Admin St",
      "phone" => "+1234567890"
    }

    changeset =
      %Agileproject.Accounts.User{}
      |> Agileproject.Accounts.User.changeset(admin_attrs)

    {:ok, admin} = Agileproject.Repo.insert(changeset)

    # Create test trips
    tomorrow = Date.utc_today() |> Date.add(1)
    day_after = Date.utc_today() |> Date.add(2)

    {:ok, paris_trip} =
      Trips.create_trip(admin.id, %{
        "source_city" => "Paris",
        "destination_city" => "London",
        "departure_date" => tomorrow,
        "arrival_date" => day_after,
        "price" => "99.99",
        "co2_degree" => "50.5",
        "transportation_mean" => "plane",
        "available_tickets" => 50
      })

    {:ok, berlin_trip} =
      Trips.create_trip(admin.id, %{
        "source_city" => "Berlin",
        "destination_city" => "Munich",
        "departure_date" => tomorrow,
        "arrival_date" => day_after,
        "price" => "89.99",
        "co2_degree" => "45.5",
        "transportation_mean" => "train",
        "available_tickets" => 100
      })

    %{
      user: user,
      admin: admin,
      paris_trip: paris_trip,
      berlin_trip: berlin_trip
    }
  end

  describe "Search History Integration Tests" do
    test "saves search history when user performs a search", %{conn: conn, user: user} do
      conn = log_in_user(conn, user)
      {:ok, view, _html} = live(conn, ~p"/trips")

      # Perform a search
      view
      |> form("#trip-search-form", %{
        "source_city" => "Paris",
        "destination_city" => "London"
      })
      |> render_submit()

      # Check that search was saved
      history = Trips.list_search_history(user)
      assert length(history) == 1
      assert List.first(history).source_city == "Paris"
      assert List.first(history).destination_city == "London"
    end

    test "displays recent searches section after search", %{conn: conn, user: user} do
      conn = log_in_user(conn, user)
      {:ok, view, _html} = live(conn, ~p"/trips")

      # Perform a search
      view
      |> form("#trip-search-form", %{
        "source_city" => "Paris",
        "destination_city" => "London"
      })
      |> render_submit()

      # Check that recent searches section is displayed
      html = render(view)
      assert html =~ "Recent Searches"
      assert html =~ "Paris"
      assert html =~ "London"
    end

    test "limits search history to 5 records", %{conn: conn, user: user} do
      conn = log_in_user(conn, user)
      {:ok, view, _html} = live(conn, ~p"/trips")

      # Perform 6 searches
      cities = [
        {"Paris", "London"},
        {"Berlin", "Munich"},
        {"Madrid", "Barcelona"},
        {"Rome", "Milan"},
        {"Amsterdam", "Rotterdam"},
        {"Vienna", "Salzburg"}
      ]

      Enum.each(cities, fn {source, dest} ->
        view
        |> form("#trip-search-form", %{
          "source_city" => source,
          "destination_city" => dest
        })
        |> render_submit()

        # Small delay to ensure different timestamps
        Process.sleep(100)
      end)

      # Check that only 5 records are kept
      history = Trips.list_search_history(user)
      assert length(history) == 5

      # First search (Paris -> London) should be removed
      refute Enum.any?(history, fn h -> h.source_city == "Paris" end)

      # Most recent search (Vienna -> Salzburg) should be first
      assert List.first(history).source_city == "Vienna"
    end

    test "restores search when clicking on recent search", %{conn: conn, user: user} do
      conn = log_in_user(conn, user)
      {:ok, view, _html} = live(conn, ~p"/trips")

      # Perform first search
      view
      |> form("#trip-search-form", %{
        "source_city" => "Paris",
        "destination_city" => "London"
      })
      |> render_submit()

      # Perform second search
      view
      |> form("#trip-search-form", %{
        "source_city" => "Berlin",
        "destination_city" => "Munich"
      })
      |> render_submit()

      # Get the search history to find the ID
      history = Trips.list_search_history(user)
      paris_search = Enum.find(history, fn h -> h.source_city == "Paris" end)

      # Click on the Paris -> London search in recent searches
      view
      |> element("button[phx-click='restore_search'][phx-value-id='#{paris_search.id}']")
      |> render_click()

      # Verify that search was restored
      html = render(view)
      assert html =~ "Paris"
      assert html =~ "London"
    end

    test "saves search with filters", %{conn: conn, user: user} do
      conn = log_in_user(conn, user)
      {:ok, view, _html} = live(conn, ~p"/trips")

      # Perform a search with filters
      view
      |> form("#trip-search-form", %{
        "source_city" => "Paris",
        "destination_city" => "London",
        "min_price" => "50.00",
        "max_price" => "150.00"
      })
      |> render_submit()

      # Check that search with filters was saved
      history = Trips.list_search_history(user)
      assert length(history) == 1

      latest = List.first(history)
      assert latest.source_city == "Paris"
      assert latest.destination_city == "London"
      assert latest.filters["min_price"] == "50.00"
      assert latest.filters["max_price"] == "150.00"
    end

    test "does not save empty searches", %{conn: conn, user: user} do
      conn = log_in_user(conn, user)
      {:ok, view, _html} = live(conn, ~p"/trips")

      # Perform an empty search
      view
      |> form("#trip-search-form", %{
        "source_city" => "",
        "destination_city" => ""
      })
      |> render_submit()

      # Check that no search was saved
      history = Trips.list_search_history(user)
      assert length(history) == 0
    end

    test "different users have separate search histories", %{conn: conn, user: user} do
      # First user performs a search
      conn1 = log_in_user(conn, user)
      {:ok, view1, _html} = live(conn1, ~p"/trips")

      view1
      |> form("#trip-search-form", %{
        "source_city" => "Paris",
        "destination_city" => "London"
      })
      |> render_submit()

      # Create second user
      user2 = user_fixture(%{"email" => "user2@example.com", "username" => "user2"})

      # Second user performs a different search
      conn2 = build_conn() |> log_in_user(user2)
      {:ok, view2, _html} = live(conn2, ~p"/trips")

      view2
      |> form("#trip-search-form", %{
        "source_city" => "Berlin",
        "destination_city" => "Munich"
      })
      |> render_submit()

      # Check that each user has their own history
      user1_history = Trips.list_search_history(user)
      user2_history = Trips.list_search_history(user2)

      assert length(user1_history) == 1
      assert length(user2_history) == 1

      assert List.first(user1_history).source_city == "Paris"
      assert List.first(user2_history).source_city == "Berlin"
    end

    test "recent searches section not shown when no history", %{conn: conn, user: user} do
      conn = log_in_user(conn, user)
      {:ok, view, _html} = live(conn, ~p"/trips")

      # Check that recent searches buttons are not displayed when empty
      refute has_element?(view, "button[phx-click='restore_search']")
    end
  end
end
