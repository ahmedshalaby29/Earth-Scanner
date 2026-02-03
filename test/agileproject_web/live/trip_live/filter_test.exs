defmodule AgileprojectWeb.TripLive.FilterTest do
  use AgileprojectWeb.ConnCase

  import Phoenix.LiveViewTest
  import Agileproject.TripsFixtures
  import Agileproject.AccountsFixtures

  setup do
    admin = admin_fixture()
    user = user_fixture()
    {:ok, admin: admin, user: user}
  end

  describe "Admin Trip Filter Integration" do
    test "admin sees filter button on trips page", %{conn: conn, admin: admin} do
      conn = log_in_user(conn, admin)
      {:ok, _view, html} = live(conn, ~p"/trips")

      assert html =~ "My Upcoming"
      assert html =~ "filter-upcoming-btn"
    end

    test "non-admin users do not see filter button", %{conn: conn, user: user} do
      conn = log_in_user(conn, user)
      {:ok, _view, html} = live(conn, ~p"/trips")

      refute html =~ "My Upcoming"
      refute html =~ "filter-upcoming-btn"
    end

    test "admin can toggle filter to show only their upcoming trips", %{conn: conn, admin: admin} do
      other_admin = admin_fixture()
      today = Date.utc_today()

      # Create various trips
      _admin_past_trip =
        trip_fixture(
          admin_id: admin.id,
          source_city: "Paris",
          destination_city: "London",
          departure_date: Date.add(today, -2),
          arrival_date: Date.add(today, -1)
        )

      _admin_today_trip =
        trip_fixture(
          admin_id: admin.id,
          source_city: "Berlin",
          destination_city: "Rome",
          departure_date: today,
          arrival_date: Date.add(today, 2)
        )

      _admin_future_trip1 =
        trip_fixture(
          admin_id: admin.id,
          source_city: "Madrid",
          destination_city: "Barcelona",
          departure_date: Date.add(today, 5),
          arrival_date: Date.add(today, 7)
        )

      _admin_future_trip2 =
        trip_fixture(
          admin_id: admin.id,
          source_city: "Tokyo",
          destination_city: "Osaka",
          departure_date: Date.add(today, 10),
          arrival_date: Date.add(today, 12)
        )

      _other_admin_future_trip =
        trip_fixture(
          admin_id: other_admin.id,
          source_city: "New York",
          destination_city: "Boston",
          departure_date: Date.add(today, 7),
          arrival_date: Date.add(today, 9)
        )

      conn = log_in_user(conn, admin)
      {:ok, view, html} = live(conn, ~p"/trips")

      # Initially shows only admin's upcoming trips (not past trips)
      # FR-26: Admin only sees their own trips, and default view shows upcoming
      refute html =~ "Paris →" # Past trip - not shown by default
      assert html =~ "Berlin →" # Today's trip - shown
      assert html =~ "Madrid →" # Future trip - shown
      assert html =~ "Tokyo →" # Future trip - shown
      refute html =~ "New York →" # Other admin's trip should never be visible

      # Click filter button
      html = view |> element("#filter-upcoming-btn") |> render_click()

      # Now should only show admin's future trips (excluding today and past)
      refute html =~ "Paris →"
      # Past trip
      refute html =~ "Berlin →"
      # Today trip
      assert html =~ "Madrid →"
      # Future trip
      assert html =~ "Tokyo →"
      # Future trip
      refute html =~ "New York →"

      # Other admin's trip

      # Button text should change
      assert html =~ "All Trips"
    end

    test "admin can toggle filter back to show all trips", %{conn: conn, admin: admin} do
      today = Date.utc_today()

      trip_fixture(
        admin_id: admin.id,
        source_city: "Paris",
        destination_city: "London",
        departure_date: Date.add(today, 5),
        arrival_date: Date.add(today, 7)
      )

      other_admin = admin_fixture()

      trip_fixture(
        admin_id: other_admin.id,
        source_city: "Berlin",
        destination_city: "Rome",
        departure_date: Date.add(today, 10),
        arrival_date: Date.add(today, 12)
      )

      conn = log_in_user(conn, admin)
      {:ok, view, html} = live(conn, ~p"/trips")

      # Initially shows only admin's trips (not other admin's trip)
      # FR-26: Admin only sees their own trips
      assert html =~ "Paris →"
      refute html =~ "Berlin →" # Other admin's trip should not be visible

      # Click upcoming filter
      html = view |> element("#filter-upcoming-btn") |> render_click()
      assert html =~ "Paris →"
      refute html =~ "Berlin →"

      # Click all trips filter to show all admin's trips again
      html = view |> element("#filter-all-btn") |> render_click()
      assert html =~ "Paris →"
      refute html =~ "Berlin →" # Still should not see other admin's trip
      assert html =~ "All Trips"
    end

    test "admin with no upcoming trips sees appropriate message", %{conn: conn, admin: admin} do
      today = Date.utc_today()

      trip_fixture(
        admin_id: admin.id,
        source_city: "Paris",
        destination_city: "London",
        departure_date: Date.add(today, -5),
        arrival_date: Date.add(today, -3)
      )

      conn = log_in_user(conn, admin)
      {:ok, view, _html} = live(conn, ~p"/trips")

      html = view |> element("#filter-upcoming-btn") |> render_click()

      assert html =~ "No upcoming trips found"
      assert html =~ "You don&#39;t have any upcoming trips scheduled"
    end

    test "filtered trips are sorted by departure date ascending", %{conn: conn, admin: admin} do
      today = Date.utc_today()

      _trip1 =
        trip_fixture(
          admin_id: admin.id,
          source_city: "Tokyo",
          destination_city: "Osaka",
          departure_date: Date.add(today, 10),
          arrival_date: Date.add(today, 12)
        )

      _trip2 =
        trip_fixture(
          admin_id: admin.id,
          source_city: "Paris",
          destination_city: "London",
          departure_date: Date.add(today, 2),
          arrival_date: Date.add(today, 4)
        )

      _trip3 =
        trip_fixture(
          admin_id: admin.id,
          source_city: "Madrid",
          destination_city: "Barcelona",
          departure_date: Date.add(today, 5),
          arrival_date: Date.add(today, 7)
        )

      conn = log_in_user(conn, admin)
      {:ok, view, _html} = live(conn, ~p"/trips")

      html = view |> element("#filter-upcoming-btn") |> render_click()

      # Check that trips appear in order by checking their position in the HTML
      paris_pos = :binary.match(html, "Paris →") |> elem(0)
      madrid_pos = :binary.match(html, "Madrid →") |> elem(0)
      tokyo_pos = :binary.match(html, "Tokyo →") |> elem(0)

      assert paris_pos < madrid_pos
      assert madrid_pos < tokyo_pos
    end

    test "clicking on filtered trip navigates to trip detail page", %{conn: conn, admin: admin} do
      today = Date.utc_today()

      trip =
        trip_fixture(
          admin_id: admin.id,
          source_city: "Paris",
          destination_city: "London",
          departure_date: Date.add(today, 5),
          arrival_date: Date.add(today, 7)
        )

      conn = log_in_user(conn, admin)
      {:ok, view, _html} = live(conn, ~p"/trips")

      # Toggle filter on
      view |> element("#filter-upcoming-btn") |> render_click()

      # Navigate to trip detail page
      {:ok, _show_view, show_html} = live(conn, ~p"/trips/#{trip.id}")

      assert show_html =~ "Paris →"
      assert show_html =~ "London"
    end

    test "filter excludes trips departing today", %{conn: conn, admin: admin} do
      today = Date.utc_today()

      trip_fixture(
        admin_id: admin.id,
        source_city: "Today City",
        destination_city: "Tomorrow",
        departure_date: today,
        arrival_date: Date.add(today, 1)
      )

      trip_fixture(
        admin_id: admin.id,
        source_city: "Tomorrow City",
        destination_city: "Future",
        departure_date: Date.add(today, 1),
        arrival_date: Date.add(today, 3)
      )

      conn = log_in_user(conn, admin)
      {:ok, view, _html} = live(conn, ~p"/trips")

      html = view |> element("#filter-upcoming-btn") |> render_click()

      refute html =~ "Today City →"
      assert html =~ "Tomorrow City →"
    end
  end
end
