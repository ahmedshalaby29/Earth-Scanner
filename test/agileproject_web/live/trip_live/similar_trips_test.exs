defmodule AgileprojectWeb.TripLive.SimilarTripsTest do
  use AgileprojectWeb.ConnCase

  import Phoenix.LiveViewTest
  import Agileproject.TripsFixtures
  import Agileproject.AccountsFixtures

  describe "Similar Trip Recommendations" do
    test "shows up to 5 similar trips on trip details page", %{conn: conn} do
      admin = admin_fixture()
      user = user_fixture()
      today = Date.utc_today()

      base_trip =
        trip_fixture(
          admin_id: admin.id,
          source_city: "Paris",
          destination_city: "London",
          price: Decimal.new("100.00"),
          departure_date: Date.add(today, 5),
          arrival_date: Date.add(today, 7)
        )

      # Create 6 similar trips
      for i <- 1..6 do
        trip_fixture(
          admin_id: admin.id,
          source_city: "Paris",
          destination_city: "City#{i}",
          price: Decimal.new("#{100 + i * 10}.00"),
          departure_date: Date.add(today, 5 + i),
          arrival_date: Date.add(today, 7 + i)
        )
      end

      conn = log_in_user(conn, user)
      {:ok, _view, html} = live(conn, ~p"/trips/#{base_trip.id}")

      # Should show recommendations section
      assert html =~ "Similar Trips You Might Like"

      # Count the similar trip cards (should be exactly 5)
      similar_count = Regex.scan(~r/id="similar-trip-\d+"/, html) |> length()
      assert similar_count == 5
    end

    test "shows fewer trips if less than 5 exist", %{conn: conn} do
      admin = admin_fixture()
      user = user_fixture()
      today = Date.utc_today()

      base_trip =
        trip_fixture(
          admin_id: admin.id,
          source_city: "Paris",
          destination_city: "London",
          price: Decimal.new("100.00"),
          departure_date: Date.add(today, 5),
          arrival_date: Date.add(today, 7)
        )

      # Create only 2 similar trips
      for i <- 1..2 do
        trip_fixture(
          admin_id: admin.id,
          source_city: "Paris",
          destination_city: "City#{i}",
          price: Decimal.new("#{100 + i * 10}.00"),
          departure_date: Date.add(today, 5 + i),
          arrival_date: Date.add(today, 7 + i)
        )
      end

      conn = log_in_user(conn, user)
      {:ok, _view, html} = live(conn, ~p"/trips/#{base_trip.id}")

      similar_count = Regex.scan(~r/id="similar-trip-\d+"/, html) |> length()
      assert similar_count == 2
    end

    test "does not include current trip in recommendations", %{conn: conn} do
      admin = admin_fixture()
      user = user_fixture()
      today = Date.utc_today()

      base_trip =
        trip_fixture(
          admin_id: admin.id,
          source_city: "Paris",
          destination_city: "London",
          price: Decimal.new("100.00"),
          departure_date: Date.add(today, 5),
          arrival_date: Date.add(today, 7)
        )

      similar_trip =
        trip_fixture(
          admin_id: admin.id,
          source_city: "Paris",
          destination_city: "Berlin",
          price: Decimal.new("110.00"),
          departure_date: Date.add(today, 6),
          arrival_date: Date.add(today, 8)
        )

      conn = log_in_user(conn, user)
      {:ok, _view, html} = live(conn, ~p"/trips/#{base_trip.id}")

      # Should have the similar trip but not the current trip in similar section
      assert html =~ "similar-trip-#{similar_trip.id}"
      refute html =~ "similar-trip-#{base_trip.id}"
    end

    test "excludes past trips for regular users", %{conn: conn} do
      admin = admin_fixture()
      user = user_fixture()
      today = Date.utc_today()

      base_trip =
        trip_fixture(
          admin_id: admin.id,
          source_city: "Paris",
          destination_city: "London",
          price: Decimal.new("100.00"),
          departure_date: Date.add(today, 5),
          arrival_date: Date.add(today, 7)
        )

      _past_trip =
        trip_fixture(
          admin_id: admin.id,
          source_city: "Paris",
          destination_city: "Berlin",
          price: Decimal.new("110.00"),
          departure_date: Date.add(today, -5),
          arrival_date: Date.add(today, -3)
        )

      future_trip =
        trip_fixture(
          admin_id: admin.id,
          source_city: "Paris",
          destination_city: "Rome",
          price: Decimal.new("105.00"),
          departure_date: Date.add(today, 6),
          arrival_date: Date.add(today, 8)
        )

      conn = log_in_user(conn, user)
      {:ok, _view, html} = live(conn, ~p"/trips/#{base_trip.id}")

      # Should see future trip but not past trip
      assert html =~ "Rome"
      refute html =~ "Berlin"
      assert html =~ "similar-trip-#{future_trip.id}"
    end

    test "includes past trips for admin users", %{conn: conn} do
      admin = admin_fixture()
      today = Date.utc_today()

      base_trip =
        trip_fixture(
          admin_id: admin.id,
          source_city: "Paris",
          destination_city: "London",
          price: Decimal.new("100.00"),
          departure_date: Date.add(today, 5),
          arrival_date: Date.add(today, 7)
        )

      past_trip =
        trip_fixture(
          admin_id: admin.id,
          source_city: "Paris",
          destination_city: "Berlin",
          price: Decimal.new("110.00"),
          departure_date: Date.add(today, -5),
          arrival_date: Date.add(today, -3)
        )

      conn = log_in_user(conn, admin)
      {:ok, _view, html} = live(conn, ~p"/trips/#{base_trip.id}")

      # Admin should see past trip in recommendations
      assert html =~ "Berlin"
      assert html =~ "similar-trip-#{past_trip.id}"
    end

    test "shows no recommendations section when no other trips exist", %{conn: conn} do
      admin = admin_fixture()
      user = user_fixture()
      today = Date.utc_today()

      only_trip =
        trip_fixture(
          admin_id: admin.id,
          source_city: "Paris",
          destination_city: "London",
          price: Decimal.new("100.00"),
          departure_date: Date.add(today, 5),
          arrival_date: Date.add(today, 7)
        )

      conn = log_in_user(conn, user)
      {:ok, _view, html} = live(conn, ~p"/trips/#{only_trip.id}")

      # Should not show recommendations section
      refute html =~ "Similar Trips You Might Like"
    end

    test "displays trip information in recommendation cards", %{conn: conn} do
      admin = admin_fixture()
      user = user_fixture()
      today = Date.utc_today()

      base_trip =
        trip_fixture(
          admin_id: admin.id,
          source_city: "Paris",
          destination_city: "London",
          price: Decimal.new("100.00"),
          departure_date: Date.add(today, 5),
          arrival_date: Date.add(today, 7)
        )

      similar_trip =
        trip_fixture(
          admin_id: admin.id,
          source_city: "Paris",
          destination_city: "Berlin",
          price: Decimal.new("150.00"),
          departure_date: Date.add(today, 6),
          arrival_date: Date.add(today, 9)
        )

      conn = log_in_user(conn, user)
      {:ok, _view, html} = live(conn, ~p"/trips/#{base_trip.id}")

      # Should display trip information
      assert html =~ "Paris → Berlin"
      assert html =~ "150"
      # Trip from day 6 to day 9 is 3 days
      assert html =~ "3 days"
    end

    test "recommendation cards have view links", %{conn: conn} do
      admin = admin_fixture()
      user = user_fixture()
      today = Date.utc_today()

      base_trip =
        trip_fixture(
          admin_id: admin.id,
          source_city: "Paris",
          destination_city: "London",
          price: Decimal.new("100.00"),
          departure_date: Date.add(today, 5),
          arrival_date: Date.add(today, 7)
        )

      similar_trip =
        trip_fixture(
          admin_id: admin.id,
          source_city: "Paris",
          destination_city: "Berlin",
          price: Decimal.new("110.00"),
          departure_date: Date.add(today, 6),
          arrival_date: Date.add(today, 8)
        )

      conn = log_in_user(conn, user)
      {:ok, _view, html} = live(conn, ~p"/trips/#{base_trip.id}")

      # Should have view link for similar trip
      assert html =~ "view-similar-#{similar_trip.id}"
    end
  end
end
