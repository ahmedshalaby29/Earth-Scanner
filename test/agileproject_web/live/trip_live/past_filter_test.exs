defmodule AgileprojectWeb.TripLive.PastFilterTest do
  use AgileprojectWeb.ConnCase

  import Phoenix.LiveViewTest
  import Agileproject.TripsFixtures
  import Agileproject.AccountsFixtures

  setup do
    admin = admin_fixture()
    user = user_fixture()
    {:ok, admin: admin, user: user}
  end

  describe "Admin Past Trip Filter Integration" do
    test "admin sees past trips filter button on trips page", %{conn: conn, admin: admin} do
      conn = log_in_user(conn, admin)
      {:ok, _view, html} = live(conn, ~p"/trips")

      assert html =~ "My Past"
      assert html =~ "filter-past-btn"
    end

    test "admin can filter to show only their past trips", %{conn: conn, admin: admin} do
      other_admin = admin_fixture()
      today = Date.utc_today()

      _admin_past_trip1 =
        trip_fixture(
          admin_id: admin.id,
          source_city: "Paris",
          destination_city: "London",
          departure_date: Date.add(today, -5),
          arrival_date: Date.add(today, -3)
        )

      _admin_past_trip2 =
        trip_fixture(
          admin_id: admin.id,
          source_city: "Berlin",
          destination_city: "Rome",
          departure_date: Date.add(today, -10),
          arrival_date: Date.add(today, -8)
        )

      _admin_future_trip =
        trip_fixture(
          admin_id: admin.id,
          source_city: "Madrid",
          destination_city: "Barcelona",
          departure_date: Date.add(today, 5),
          arrival_date: Date.add(today, 7)
        )

      _other_admin_past_trip =
        trip_fixture(
          admin_id: other_admin.id,
          source_city: "Tokyo",
          destination_city: "Osaka",
          departure_date: Date.add(today, -7),
          arrival_date: Date.add(today, -5)
        )

      conn = log_in_user(conn, admin)
      {:ok, view, html} = live(conn, ~p"/trips")

      # Initially shows only admin's own future trips (not past, not other admin's)
      refute html =~ "Paris → London"
      # Past trip - not shown
      refute html =~ "Berlin → Rome"
      # Past trip - not shown
      assert html =~ "Madrid → Barcelona"
      # Future trip - shown
      refute html =~ "Tokyo → Osaka"
      # Other admin's trip - not shown

      # Click past filter button
      html =
        view
        |> element("#filter-past-btn")
        |> render_click()

      # Now should only show admin's past trips
      assert html =~ "Paris"
      assert html =~ "Berlin"
      refute html =~ "Madrid"
      refute html =~ "Tokyo"
    end

    test "past trips are sorted by departure date descending", %{conn: conn, admin: admin} do
      today = Date.utc_today()

      trip_fixture(
        admin_id: admin.id,
        source_city: "Tokyo",
        destination_city: "Osaka",
        departure_date: Date.add(today, -10),
        arrival_date: Date.add(today, -8)
      )

      trip_fixture(
        admin_id: admin.id,
        source_city: "Paris",
        destination_city: "London",
        departure_date: Date.add(today, -2),
        arrival_date: Date.add(today, -1)
      )

      trip_fixture(
        admin_id: admin.id,
        source_city: "Madrid",
        destination_city: "Barcelona",
        departure_date: Date.add(today, -5),
        arrival_date: Date.add(today, -3)
      )

      conn = log_in_user(conn, admin)
      {:ok, view, _html} = live(conn, ~p"/trips")

      html = view |> element("#filter-past-btn") |> render_click()

      # Check that trips appear in order by checking their position in the HTML
      paris_pos = :binary.match(html, "Paris") |> elem(0)
      madrid_pos = :binary.match(html, "Madrid") |> elem(0)
      tokyo_pos = :binary.match(html, "Tokyo") |> elem(0)

      # Most recent should appear first
      assert paris_pos < madrid_pos
      assert madrid_pos < tokyo_pos
    end

    test "admin with no past trips sees appropriate message", %{conn: conn, admin: admin} do
      today = Date.utc_today()

      trip_fixture(
        admin_id: admin.id,
        source_city: "Paris",
        destination_city: "London",
        departure_date: Date.add(today, 5),
        arrival_date: Date.add(today, 7)
      )

      conn = log_in_user(conn, admin)
      {:ok, view, _html} = live(conn, ~p"/trips")

      html = view |> element("#filter-past-btn") |> render_click()

      assert html =~ "No past trips found"
      assert html =~ "You don&#39;t have any completed trips yet"
    end

    test "admin can toggle between all, upcoming, and past trips", %{conn: conn, admin: admin} do
      today = Date.utc_today()

      trip_fixture(
        admin_id: admin.id,
        source_city: "Past",
        destination_city: "Trip",
        departure_date: Date.add(today, -5),
        arrival_date: Date.add(today, -3)
      )

      trip_fixture(
        admin_id: admin.id,
        source_city: "Future",
        destination_city: "Trip",
        departure_date: Date.add(today, 5),
        arrival_date: Date.add(today, 7)
      )

      other_admin = admin_fixture()

      trip_fixture(
        admin_id: other_admin.id,
        source_city: "Other",
        destination_city: "Admin",
        departure_date: Date.add(today, 10),
        arrival_date: Date.add(today, 12)
      )

      conn = log_in_user(conn, admin)
      {:ok, view, html} = live(conn, ~p"/trips")

      # Initially shows only admin's own future trips
      # FR-26: Admin only sees their own trips
      refute html =~ "Past → Trip"
      # Past trip - not shown by default
      assert html =~ "Future → Trip"
      # Future trip - shown
      refute html =~ "Other → Admin"
      # Other admin's trip - never shown

      # Click upcoming filter
      html = view |> element("#filter-upcoming-btn") |> render_click()
      refute html =~ "Past → Trip"
      assert html =~ "Future → Trip"
      refute html =~ "Other → Admin"

      # Click past filter
      html = view |> element("#filter-past-btn") |> render_click()
      assert html =~ "Past → Trip"
      refute html =~ "Future → Trip"
      refute html =~ "Other → Admin"

      # Click all trips - shows all admin's trips (not other admin's)
      html = view |> element("#filter-all-btn") |> render_click()
      assert html =~ "Past → Trip"
      assert html =~ "Future → Trip"
      refute html =~ "Other → Admin" # FR-26: Still should not see other admin's trip
    end

    test "filter excludes trips departing today from past trips", %{conn: conn, admin: admin} do
      today = Date.utc_today()

      trip_fixture(
        admin_id: admin.id,
        source_city: "Today",
        destination_city: "Trip",
        departure_date: today,
        arrival_date: Date.add(today, 2)
      )

      trip_fixture(
        admin_id: admin.id,
        source_city: "Yesterday",
        destination_city: "Trip",
        departure_date: Date.add(today, -1),
        arrival_date: today
      )

      conn = log_in_user(conn, admin)
      {:ok, view, _html} = live(conn, ~p"/trips")

      html = view |> element("#filter-past-btn") |> render_click()

      refute html =~ "Today"
      assert html =~ "Yesterday"
    end
  end
end
