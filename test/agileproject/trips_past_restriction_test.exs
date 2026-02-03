defmodule Agileproject.TripsPastRestrictionTest do
  use Agileproject.DataCase

  alias Agileproject.Trips
  import Agileproject.TripsFixtures
  import Agileproject.AccountsFixtures

  describe "list_trips_for_user/1" do
    test "returns only own future trips for admin user" do
      admin = admin_fixture()
      today = Date.utc_today()

      past_trip =
        trip_fixture(
          admin_id: admin.id,
          departure_date: Date.add(today, -5),
          arrival_date: Date.add(today, -3)
        )

      future_trip =
        trip_fixture(
          admin_id: admin.id,
          departure_date: Date.add(today, 5),
          arrival_date: Date.add(today, 7)
        )

      trips = Trips.list_trips_for_user(admin)
      trip_ids = Enum.map(trips, & &1.id)

      # Admin can only see their own future trips
      refute past_trip.id in trip_ids
      assert future_trip.id in trip_ids
    end

    test "returns only upcoming trips for regular user" do
      admin = admin_fixture()
      user = user_fixture()
      today = Date.utc_today()

      past_trip =
        trip_fixture(
          admin_id: admin.id,
          departure_date: Date.add(today, -5),
          arrival_date: Date.add(today, -3)
        )

      future_trip =
        trip_fixture(
          admin_id: admin.id,
          departure_date: Date.add(today, 5),
          arrival_date: Date.add(today, 7)
        )

      trips = Trips.list_trips_for_user(user)
      trip_ids = Enum.map(trips, & &1.id)

      refute past_trip.id in trip_ids
      assert future_trip.id in trip_ids
    end

    test "includes trips departing today for regular user" do
      admin = admin_fixture()
      user = user_fixture()
      today = Date.utc_today()

      today_trip =
        trip_fixture(
          admin_id: admin.id,
          departure_date: today,
          arrival_date: Date.add(today, 2)
        )

      trips = Trips.list_trips_for_user(user)
      trip_ids = Enum.map(trips, & &1.id)

      assert today_trip.id in trip_ids
    end
  end

  describe "search_trips_for_user/4" do
    test "excludes past trips for regular user" do
      admin = admin_fixture()
      user = user_fixture()
      today = Date.utc_today()

      past_trip =
        trip_fixture(
          admin_id: admin.id,
          source_city: "Paris",
          destination_city: "London",
          departure_date: Date.add(today, -5),
          arrival_date: Date.add(today, -3)
        )

      future_trip =
        trip_fixture(
          admin_id: admin.id,
          source_city: "Paris",
          destination_city: "Berlin",
          departure_date: Date.add(today, 5),
          arrival_date: Date.add(today, 7)
        )

      trips = Trips.search_trips_for_user("Paris", nil, %{}, user)
      trip_ids = Enum.map(trips, & &1.id)

      refute past_trip.id in trip_ids
      assert future_trip.id in trip_ids
    end

    test "includes only own future trips for admin user" do
      admin = admin_fixture()
      today = Date.utc_today()

      past_trip =
        trip_fixture(
          admin_id: admin.id,
          source_city: "Paris",
          destination_city: "London",
          departure_date: Date.add(today, -5),
          arrival_date: Date.add(today, -3)
        )

      future_trip =
        trip_fixture(
          admin_id: admin.id,
          source_city: "Paris",
          destination_city: "Berlin",
          departure_date: Date.add(today, 5),
          arrival_date: Date.add(today, 7)
        )

      trips = Trips.search_trips_for_user("Paris", nil, %{}, admin)
      trip_ids = Enum.map(trips, & &1.id)

      # Admin can only see their own future trips
      refute past_trip.id in trip_ids
      assert future_trip.id in trip_ids
    end

    test "includes only future trips when user is nil" do
      admin = admin_fixture()
      today = Date.utc_today()

      past_trip =
        trip_fixture(
          admin_id: admin.id,
          source_city: "Paris",
          destination_city: "London",
          departure_date: Date.add(today, -5),
          arrival_date: Date.add(today, -3)
        )

      future_trip =
        trip_fixture(
          admin_id: admin.id,
          source_city: "Paris",
          destination_city: "Berlin",
          departure_date: Date.add(today, 5),
          arrival_date: Date.add(today, 7)
        )

      trips = Trips.search_trips_for_user("Paris", nil, %{}, nil)
      trip_ids = Enum.map(trips, & &1.id)

      # Nil user sees only future trips (like regular users)
      refute past_trip.id in trip_ids
      assert future_trip.id in trip_ids
    end
  end

  describe "list_all_past_trips/0" do
    test "returns all past trips ordered by departure date descending" do
      admin = admin_fixture()
      today = Date.utc_today()

      older_trip =
        trip_fixture(
          admin_id: admin.id,
          source_city: "Rome",
          departure_date: Date.add(today, -10),
          arrival_date: Date.add(today, -8)
        )

      recent_trip =
        trip_fixture(
          admin_id: admin.id,
          source_city: "Paris",
          departure_date: Date.add(today, -2),
          arrival_date: Date.add(today, -1)
        )

      _future_trip =
        trip_fixture(
          admin_id: admin.id,
          source_city: "Berlin",
          departure_date: Date.add(today, 5),
          arrival_date: Date.add(today, 7)
        )

      past_trips = Trips.list_all_past_trips()

      assert length(past_trips) == 2
      assert hd(past_trips).id == recent_trip.id
      assert List.last(past_trips).id == older_trip.id
    end
  end
end
