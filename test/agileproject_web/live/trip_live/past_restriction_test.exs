defmodule AgileprojectWeb.TripLive.PastRestrictionTest do
  use AgileprojectWeb.ConnCase

  import Phoenix.LiveViewTest
  import Agileproject.TripsFixtures
  import Agileproject.AccountsFixtures

  describe "Past Trips Visibility for Regular Users" do
    test "regular user does not see past trips on index page", %{conn: conn} do
      admin = admin_fixture()
      user = user_fixture()
      today = Date.utc_today()

      _past_trip =
        trip_fixture(
          admin_id: admin.id,
          source_city: "PastCity",
          destination_city: "PastDest",
          departure_date: Date.add(today, -5),
          arrival_date: Date.add(today, -3)
        )

      future_trip =
        trip_fixture(
          admin_id: admin.id,
          source_city: "FutureCity",
          destination_city: "FutureDest",
          departure_date: Date.add(today, 5),
          arrival_date: Date.add(today, 7)
        )

      conn = log_in_user(conn, user)
      {:ok, _view, html} = live(conn, ~p"/trips")

      refute html =~ "PastCity"
      assert html =~ "FutureCity"
      assert html =~ future_trip.destination_city
    end

    test "regular user cannot access past trips page", %{conn: conn} do
      user = user_fixture()
      conn = log_in_user(conn, user)

      # The LiveView should redirect with a flash error
      {:error, {:redirect, %{to: to, flash: flash}}} = live(conn, ~p"/trips/past")

      # Should be redirected to trips page
      assert to == "/trips"
      # Should see error message in flash
      assert flash["error"] =~ "not authorized"
    end

    test "regular user search excludes past trips", %{conn: conn} do
      admin = admin_fixture()
      user = user_fixture()
      today = Date.utc_today()

      past_trip =
        trip_fixture(
          admin_id: admin.id,
          source_city: "SearchParis",
          destination_city: "PastDest123",
          departure_date: Date.add(today, -5),
          arrival_date: Date.add(today, -3)
        )

      future_trip =
        trip_fixture(
          admin_id: admin.id,
          source_city: "SearchParis",
          destination_city: "FutureDest456",
          departure_date: Date.add(today, 5),
          arrival_date: Date.add(today, 7)
        )

      conn = log_in_user(conn, user)
      {:ok, view, _html} = live(conn, ~p"/trips")

      html =
        view
        |> form("#trip-search-form", %{source_city: "SearchParis", destination_city: ""})
        |> render_submit()

      # Should not see past trip destination
      refute html =~ past_trip.destination_city
      # Should see future trip destination
      assert html =~ "FutureDest456"
      assert html =~ future_trip.destination_city
    end

    test "regular user sees trips departing today", %{conn: conn} do
      admin = admin_fixture()
      user = user_fixture()
      today = Date.utc_today()

      today_trip =
        trip_fixture(
          admin_id: admin.id,
          source_city: "TodayCity",
          destination_city: "TodayDest",
          departure_date: today,
          arrival_date: Date.add(today, 2)
        )

      conn = log_in_user(conn, user)
      {:ok, _view, html} = live(conn, ~p"/trips")

      assert html =~ "TodayCity"
      assert html =~ today_trip.destination_city
    end
  end

  describe "Past Trips Visibility for Admin Users" do
    test "admin can see only own future trips on index page", %{conn: conn} do
      admin = admin_fixture()
      today = Date.utc_today()

      past_trip =
        trip_fixture(
          admin_id: admin.id,
          source_city: "PastCity",
          destination_city: "PastDest",
          departure_date: Date.add(today, -5),
          arrival_date: Date.add(today, -3)
        )

      future_trip =
        trip_fixture(
          admin_id: admin.id,
          source_city: "FutureCity",
          destination_city: "FutureDest",
          departure_date: Date.add(today, 5),
          arrival_date: Date.add(today, 7)
        )

      conn = log_in_user(conn, admin)
      {:ok, _view, html} = live(conn, ~p"/trips")

      # Admin can only see their own future trips (not past trips)
      refute html =~ "PastCity"
      refute html =~ past_trip.destination_city
      assert html =~ "FutureCity"
      assert html =~ future_trip.destination_city
    end

    test "admin can access past trips page", %{conn: conn} do
      admin = admin_fixture()
      today = Date.utc_today()

      past_trip =
        trip_fixture(
          admin_id: admin.id,
          source_city: "MyPastCity",
          destination_city: "MyPastDest",
          departure_date: Date.add(today, -5),
          arrival_date: Date.add(today, -3)
        )

      conn = log_in_user(conn, admin)
      {:ok, _view, html} = live(conn, ~p"/trips/past")

      assert html =~ "My Past Trips"
      assert html =~ "MyPastCity"
      assert html =~ past_trip.destination_city
    end

    test "admin can filter to show only their past trips", %{conn: conn} do
      admin = admin_fixture()
      today = Date.utc_today()

      past_trip =
        trip_fixture(
          admin_id: admin.id,
          source_city: "AdminPast",
          destination_city: "AdminPastDest",
          departure_date: Date.add(today, -5),
          arrival_date: Date.add(today, -3)
        )

      future_trip =
        trip_fixture(
          admin_id: admin.id,
          source_city: "AdminFuture",
          destination_city: "AdminFutureDest",
          departure_date: Date.add(today, 5),
          arrival_date: Date.add(today, 7)
        )

      conn = log_in_user(conn, admin)
      {:ok, view, _html} = live(conn, ~p"/trips")

      html = view |> element("#filter-past-btn") |> render_click()

      assert html =~ "AdminPast"
      assert html =~ past_trip.destination_city
      refute html =~ "AdminFuture"
    end

    test "admin search includes past trips", %{conn: conn} do
      admin = admin_fixture()
      today = Date.utc_today()

      past_trip =
        trip_fixture(
          admin_id: admin.id,
          source_city: "SearchPast",
          destination_city: "London",
          departure_date: Date.add(today, -5),
          arrival_date: Date.add(today, -3)
        )

      future_trip =
        trip_fixture(
          admin_id: admin.id,
          source_city: "SearchFuture",
          destination_city: "Berlin",
          departure_date: Date.add(today, 5),
          arrival_date: Date.add(today, 7)
        )

      conn = log_in_user(conn, admin)
      {:ok, view, html} = live(conn, ~p"/trips")

      # FR-26: Admin sees only their own trips
      # Initial load shows only upcoming trips (not past by default)
      refute html =~ "SearchPast"
      assert html =~ "SearchFuture"
      assert html =~ future_trip.destination_city

      # Test search functionality - search for past trip
      html =
        view
        |> form("#trip-search-form", %{
          source_city: "SearchPast",
          destination_city: ""
        })
        |> render_submit()

      # After search, admin CAN see their own past trips in search results
      # FR-26: Admin can search and find their own past trips
      assert html =~ "SearchPast"
      assert html =~ "London"
    end
  end
end
