defmodule Agileproject.TripsAdminIsolationTest do
  @moduledoc """
  Unit tests for FR-26: Admin Trip Access Isolation

  Tests verify that admins can only access and manage trips they created.
  """
  use Agileproject.DataCase

  alias Agileproject.Trips
  alias Agileproject.Trips.Trip

  import Agileproject.TripsFixtures
  import Agileproject.AccountsFixtures

  describe "list_trips_by_admin/1 - Admin trip filtering" do
    test "returns only trips created by the specified admin" do
      admin1 = admin_fixture(%{"email" => "admin1_#{System.unique_integer()}@example.com", "username" => "u#{System.unique_integer()}"})
      admin2 = admin_fixture(%{"email" => "admin2_#{System.unique_integer()}@example.com", "username" => "u#{System.unique_integer()}"})

      # Admin 1 creates 3 trips
      trip1 = trip_fixture(%{source_city: "Paris", destination_city: "London", admin_id: admin1.id})
      trip2 = trip_fixture(%{source_city: "Berlin", destination_city: "Vienna", admin_id: admin1.id})
      trip3 = trip_fixture(%{source_city: "Rome", destination_city: "Milan", admin_id: admin1.id})

      # Admin 2 creates 2 trips
      _trip4 = trip_fixture(%{source_city: "Tokyo", destination_city: "Osaka", admin_id: admin2.id})
      _trip5 = trip_fixture(%{source_city: "Seoul", destination_city: "Busan", admin_id: admin2.id})

      # Test admin1's trips
      admin1_trips = Trips.list_trips_by_admin(admin1.id)
      assert length(admin1_trips) == 3
      assert Enum.all?(admin1_trips, fn trip -> trip.admin_id == admin1.id end)

      trip_ids = Enum.map(admin1_trips, & &1.id)
      assert trip1.id in trip_ids
      assert trip2.id in trip_ids
      assert trip3.id in trip_ids

      # Test admin2's trips
      admin2_trips = Trips.list_trips_by_admin(admin2.id)
      assert length(admin2_trips) == 2
      assert Enum.all?(admin2_trips, fn trip -> trip.admin_id == admin2.id end)
    end

    test "returns empty list when admin has no trips" do
      admin = admin_fixture(%{"email" => "admin_#{System.unique_integer()}@example.com", "username" => "u#{System.unique_integer()}"})
      other_admin = admin_fixture(%{"email" => "admin_#{System.unique_integer()}@example.com", "username" => "u#{System.unique_integer()}"})

      # Other admin creates trips
      _trip = trip_fixture(%{admin_id: other_admin.id})

      # Current admin has no trips
      trips = Trips.list_trips_by_admin(admin.id)
      assert trips == []
    end

    test "returns trips ordered by most recent first" do
      admin = admin_fixture(%{"email" => "admin_#{System.unique_integer()}@example.com", "username" => "u#{System.unique_integer()}"})

      # Create trips
      trip1 = trip_fixture(%{source_city: "City1", destination_city: "City2", admin_id: admin.id})
      trip2 = trip_fixture(%{source_city: "City3", destination_city: "City4", admin_id: admin.id})
      trip3 = trip_fixture(%{source_city: "City5", destination_city: "City6", admin_id: admin.id})

      trips = Trips.list_trips_by_admin(admin.id)

      # Should return all admin's trips
      assert length(trips) == 3
      trip_ids = Enum.map(trips, & &1.id) |> Enum.sort()
      expected_ids = [trip1.id, trip2.id, trip3.id] |> Enum.sort()
      assert trip_ids == expected_ids

      # Should be ordered by inserted_at desc (most recent first)
      # The first trip should have the latest or equal inserted_at time
      assert Enum.all?(Enum.zip(trips, tl(trips)), fn {newer, older} ->
        DateTime.compare(newer.inserted_at, older.inserted_at) in [:gt, :eq]
      end)
    end
  end

  describe "list_upcoming_trips_by_admin/1 - Upcoming trips filtering" do
    test "returns only upcoming trips for the specified admin" do
      admin1 = admin_fixture(%{"email" => "admin1_#{System.unique_integer()}@example.com", "username" => "u#{System.unique_integer()}"})
      admin2 = admin_fixture(%{"email" => "admin2_#{System.unique_integer()}@example.com", "username" => "u#{System.unique_integer()}"})
      today = Date.utc_today()

      # Admin 1: 2 upcoming, 1 past
      upcoming1 = trip_fixture(%{
        source_city: "Paris",
        destination_city: "London",
        departure_date: Date.add(today, 5),
        arrival_date: Date.add(today, 6),
        admin_id: admin1.id
      })
      upcoming2 = trip_fixture(%{
        source_city: "Berlin",
        destination_city: "Vienna",
        departure_date: Date.add(today, 10),
        arrival_date: Date.add(today, 11),
        admin_id: admin1.id
      })
      _past = trip_fixture(%{
        source_city: "Madrid",
        destination_city: "Barcelona",
        departure_date: Date.add(today, -5),
        arrival_date: Date.add(today, -4),
        admin_id: admin1.id
      })

      # Admin 2: 1 upcoming
      _admin2_upcoming = trip_fixture(%{
        source_city: "Tokyo",
        destination_city: "Osaka",
        departure_date: Date.add(today, 7),
        arrival_date: Date.add(today, 8),
        admin_id: admin2.id
      })

      # Test admin1's upcoming trips
      admin1_upcoming = Trips.list_upcoming_trips_by_admin(admin1.id)
      assert length(admin1_upcoming) == 2
      assert Enum.all?(admin1_upcoming, fn trip ->
        trip.admin_id == admin1.id && Date.compare(trip.departure_date, today) == :gt
      end)

      trip_ids = Enum.map(admin1_upcoming, & &1.id)
      assert upcoming1.id in trip_ids
      assert upcoming2.id in trip_ids
    end

    test "excludes trips departing today" do
      admin = admin_fixture(%{
        "email" => "admin_today#{System.unique_integer()}@example.com",
        "username" => "u#{System.unique_integer()}"
      })
      today = Date.utc_today()

      # Trip departing today
      _today_trip = trip_fixture(%{
        departure_date: today,
        arrival_date: Date.add(today, 1),
        admin_id: admin.id
      })

      # Trip departing tomorrow
      future_trip = trip_fixture(%{
        departure_date: Date.add(today, 1),
        arrival_date: Date.add(today, 2),
        admin_id: admin.id
      })

      upcoming = Trips.list_upcoming_trips_by_admin(admin.id)

      # Only future trip should be included
      assert length(upcoming) == 1
      assert hd(upcoming).id == future_trip.id
    end

    test "returns trips ordered by departure date ascending" do
      admin = admin_fixture(%{
        "email" => "admin_order#{System.unique_integer()}@example.com",
        "username" => "u#{System.unique_integer()}"
      })
      today = Date.utc_today()

      trip1 = trip_fixture(%{
        departure_date: Date.add(today, 10),
        arrival_date: Date.add(today, 11),
        admin_id: admin.id
      })
      trip2 = trip_fixture(%{
        departure_date: Date.add(today, 5),
        arrival_date: Date.add(today, 6),
        admin_id: admin.id
      })
      trip3 = trip_fixture(%{
        departure_date: Date.add(today, 15),
        arrival_date: Date.add(today, 16),
        admin_id: admin.id
      })

      trips = Trips.list_upcoming_trips_by_admin(admin.id)

      # Should be ordered by departure_date asc (soonest first)
      assert length(trips) == 3
      assert [trips |> Enum.at(0) |> Map.get(:id),
              trips |> Enum.at(1) |> Map.get(:id),
              trips |> Enum.at(2) |> Map.get(:id)] == [trip2.id, trip1.id, trip3.id]
    end
  end

  describe "list_past_trips_by_admin/1 - Past trips filtering" do
    test "returns only past trips for the specified admin" do
      admin1 = admin_fixture(%{"email" => "admin1_#{System.unique_integer()}@example.com", "username" => "u#{System.unique_integer()}"})
      admin2 = admin_fixture(%{"email" => "admin2_#{System.unique_integer()}@example.com", "username" => "u#{System.unique_integer()}"})
      today = Date.utc_today()

      # Admin 1: 2 past, 1 upcoming
      past1 = trip_fixture(%{
        source_city: "Paris",
        destination_city: "London",
        departure_date: Date.add(today, -10),
        arrival_date: Date.add(today, -9),
        admin_id: admin1.id
      })
      past2 = trip_fixture(%{
        source_city: "Berlin",
        destination_city: "Vienna",
        departure_date: Date.add(today, -5),
        arrival_date: Date.add(today, -4),
        admin_id: admin1.id
      })
      _upcoming = trip_fixture(%{
        source_city: "Madrid",
        destination_city: "Barcelona",
        departure_date: Date.add(today, 5),
        arrival_date: Date.add(today, 6),
        admin_id: admin1.id
      })

      # Admin 2: 1 past
      _admin2_past = trip_fixture(%{
        source_city: "Tokyo",
        destination_city: "Osaka",
        departure_date: Date.add(today, -7),
        arrival_date: Date.add(today, -6),
        admin_id: admin2.id
      })

      # Test admin1's past trips
      admin1_past = Trips.list_past_trips_by_admin(admin1.id)
      assert length(admin1_past) == 2
      assert Enum.all?(admin1_past, fn trip ->
        trip.admin_id == admin1.id && Date.compare(trip.departure_date, today) == :lt
      end)

      trip_ids = Enum.map(admin1_past, & &1.id)
      assert past1.id in trip_ids
      assert past2.id in trip_ids
    end

    test "excludes trips departing today" do
      admin = admin_fixture(%{"email" => "admin_#{System.unique_integer()}@example.com", "username" => "u#{System.unique_integer()}"})
      today = Date.utc_today()

      # Trip departing today
      _today_trip = trip_fixture(%{
        departure_date: today,
        arrival_date: Date.add(today, 1),
        admin_id: admin.id
      })

      # Trip from yesterday
      past_trip = trip_fixture(%{
        departure_date: Date.add(today, -1),
        arrival_date: today,
        admin_id: admin.id
      })

      past = Trips.list_past_trips_by_admin(admin.id)

      # Only past trip should be included
      assert length(past) == 1
      assert hd(past).id == past_trip.id
    end

    test "returns trips ordered by departure date descending (most recent first)" do
      admin = admin_fixture(%{"email" => "admin_#{System.unique_integer()}@example.com", "username" => "u#{System.unique_integer()}"})
      today = Date.utc_today()

      trip1 = trip_fixture(%{
        departure_date: Date.add(today, -10),
        arrival_date: Date.add(today, -9),
        admin_id: admin.id
      })
      trip2 = trip_fixture(%{
        departure_date: Date.add(today, -5),
        arrival_date: Date.add(today, -4),
        admin_id: admin.id
      })
      trip3 = trip_fixture(%{
        departure_date: Date.add(today, -15),
        arrival_date: Date.add(today, -14),
        admin_id: admin.id
      })

      trips = Trips.list_past_trips_by_admin(admin.id)

      # Should be ordered by departure_date desc (most recent first)
      assert length(trips) == 3
      assert [trips |> Enum.at(0) |> Map.get(:id),
              trips |> Enum.at(1) |> Map.get(:id),
              trips |> Enum.at(2) |> Map.get(:id)] == [trip2.id, trip1.id, trip3.id]
    end
  end

  describe "get_admin_trip!/2 - Access control" do
    test "returns trip when it belongs to the admin" do
      admin = admin_fixture(%{"email" => "admin_#{System.unique_integer()}@example.com", "username" => "u#{System.unique_integer()}"})
      trip = trip_fixture(%{admin_id: admin.id})

      result = Trips.get_admin_trip!(trip.id, admin.id)

      assert result.id == trip.id
      assert result.admin_id == admin.id
      assert result.source_city == trip.source_city
      assert result.destination_city == trip.destination_city
    end

    test "raises Ecto.NoResultsError when trip belongs to different admin" do
      admin1 = admin_fixture(%{"email" => "admin1_#{System.unique_integer()}@example.com", "username" => "u#{System.unique_integer()}"})
      admin2 = admin_fixture(%{"email" => "admin2_#{System.unique_integer()}@example.com", "username" => "u#{System.unique_integer()}"})
      trip = trip_fixture(%{admin_id: admin1.id})

      assert_raise Ecto.NoResultsError, fn ->
        Trips.get_admin_trip!(trip.id, admin2.id)
      end
    end

    test "raises Ecto.NoResultsError when trip does not exist" do
      admin = admin_fixture(%{"email" => "admin_#{System.unique_integer()}@example.com", "username" => "u#{System.unique_integer()}"})
      non_existent_id = 999999

      assert_raise Ecto.NoResultsError, fn ->
        Trips.get_admin_trip!(non_existent_id, admin.id)
      end
    end

    test "validates both trip_id and admin_id match" do
      admin1 = admin_fixture(%{"email" => "admin1_#{System.unique_integer()}@example.com", "username" => "u#{System.unique_integer()}"})
      admin2 = admin_fixture(%{"email" => "admin2_#{System.unique_integer()}@example.com", "username" => "u#{System.unique_integer()}"})
      admin3 = admin_fixture(%{"email" => "admin3_#{System.unique_integer()}@example.com", "username" => "u#{System.unique_integer()}"})

      trip1 = trip_fixture(%{source_city: "Paris", admin_id: admin1.id})
      trip2 = trip_fixture(%{source_city: "London", admin_id: admin2.id})
      trip3 = trip_fixture(%{source_city: "Berlin", admin_id: admin3.id})

      # Admin1 can only access trip1
      assert Trips.get_admin_trip!(trip1.id, admin1.id).id == trip1.id

      assert_raise Ecto.NoResultsError, fn ->
        Trips.get_admin_trip!(trip2.id, admin1.id)
      end

      assert_raise Ecto.NoResultsError, fn ->
        Trips.get_admin_trip!(trip3.id, admin1.id)
      end

      # Admin2 can only access trip2
      assert Trips.get_admin_trip!(trip2.id, admin2.id).id == trip2.id

      assert_raise Ecto.NoResultsError, fn ->
        Trips.get_admin_trip!(trip1.id, admin2.id)
      end
    end
  end

  describe "create_trip/2 - Trip ownership" do
    test "creates trip with correct admin_id" do
      admin = admin_fixture(%{
        "email" => "admin_create#{System.unique_integer()}@example.com",
        "username" => "u#{System.unique_integer()}"
      })
      tomorrow = Date.utc_today() |> Date.add(1)
      day_after = Date.utc_today() |> Date.add(2)

      attrs = %{
        "source_city" => "Paris",
        "destination_city" => "London",
        "departure_date" => tomorrow,
        "arrival_date" => day_after,
        "price" => "199.99",
        "co2_degree" => "50.5",
        "transportation_mean" => "plane",
        "available_tickets" => 100
      }

      assert {:ok, %Trip{} = trip} = Trips.create_trip(admin.id, attrs)
      assert trip.admin_id == admin.id
      assert trip.source_city == "Paris"
      assert trip.destination_city == "London"
    end

    test "multiple admins can create trips independently" do
      admin1 = admin_fixture(%{
        "email" => "admin_multi1#{System.unique_integer()}@example.com",
        "username" => "u#{System.unique_integer()}"
      })
      admin2 = admin_fixture(%{
        "email" => "admin_multi2#{System.unique_integer()}@example.com",
        "username" => "u#{System.unique_integer()}"
      })
      tomorrow = Date.utc_today() |> Date.add(1)
      day_after = Date.utc_today() |> Date.add(2)

      attrs1 = %{
        "source_city" => "Paris",
        "destination_city" => "London",
        "departure_date" => tomorrow,
        "arrival_date" => day_after,
        "price" => "199.99",
        "co2_degree" => "50.5",
        "transportation_mean" => "plane",
        "available_tickets" => 100
      }

      attrs2 = %{
        "source_city" => "Tokyo",
        "destination_city" => "Osaka",
        "departure_date" => tomorrow,
        "arrival_date" => day_after,
        "price" => "150.00",
        "co2_degree" => "30.2",
        "transportation_mean" => "train",
        "available_tickets" => 80
      }

      {:ok, trip1} = Trips.create_trip(admin1.id, attrs1)
      {:ok, trip2} = Trips.create_trip(admin2.id, attrs2)

      assert trip1.admin_id == admin1.id
      assert trip2.admin_id == admin2.id
      assert trip1.source_city == "Paris"
      assert trip2.source_city == "Tokyo"

      # Verify isolation
      admin1_trips = Trips.list_trips_by_admin(admin1.id)
      admin2_trips = Trips.list_trips_by_admin(admin2.id)

      assert length(admin1_trips) == 1
      assert length(admin2_trips) == 1
      assert hd(admin1_trips).id == trip1.id
      assert hd(admin2_trips).id == trip2.id
    end
  end

  describe "Integration: Admin isolation workflow" do
    test "admin can only manage their own trips throughout entire lifecycle" do
      admin1 = admin_fixture(%{
        "email" => "admin_lifecycle#{System.unique_integer()}@example.com",
        "username" => "u#{System.unique_integer()}"
      })
      admin2 = admin_fixture(%{
        "email" => "admin_lifecycle#{System.unique_integer()}@example.com",
        "username" => "u#{System.unique_integer()}"
      })
      today = Date.utc_today()

      # Admin1 creates a trip
      {:ok, admin1_trip} = Trips.create_trip(admin1.id, %{
        "source_city" => "Paris",
        "destination_city" => "London",
        "departure_date" => Date.add(today, 5),
        "arrival_date" => Date.add(today, 6),
        "price" => "199.99",
        "co2_degree" => "50.5",
        "transportation_mean" => "plane",
        "available_tickets" => 100
      })

      # Admin2 creates a trip
      {:ok, admin2_trip} = Trips.create_trip(admin2.id, %{
        "source_city" => "Tokyo",
        "destination_city" => "Osaka",
        "departure_date" => Date.add(today, 7),
        "arrival_date" => Date.add(today, 8),
        "price" => "150.00",
        "co2_degree" => "30.2",
        "transportation_mean" => "train",
        "available_tickets" => 80
      })

      # Admin1 can list only their trip
      admin1_list = Trips.list_trips_by_admin(admin1.id)
      assert length(admin1_list) == 1
      assert hd(admin1_list).id == admin1_trip.id

      # Admin1 can get their trip
      assert Trips.get_admin_trip!(admin1_trip.id, admin1.id).id == admin1_trip.id

      # Admin1 cannot get admin2's trip
      assert_raise Ecto.NoResultsError, fn ->
        Trips.get_admin_trip!(admin2_trip.id, admin1.id)
      end

      # Admin1 can update their trip
      {:ok, updated_trip} = Trips.update_trip(admin1_trip, %{"price" => "250.00"})
      assert Decimal.equal?(updated_trip.price, Decimal.new("250.00"))

      # Admin1 can delete their trip
      {:ok, _deleted} = Trips.delete_trip(admin1_trip)

      # Verify deletion
      admin1_list_after = Trips.list_trips_by_admin(admin1.id)
      assert admin1_list_after == []

      # Admin2's trip is unaffected
      admin2_list = Trips.list_trips_by_admin(admin2.id)
      assert length(admin2_list) == 1
      assert hd(admin2_list).id == admin2_trip.id
    end

    test "multiple admins with multiple trips maintain isolation" do
      admin1 = admin_fixture(%{
        "email" => "admin_multi1#{System.unique_integer()}@example.com",
        "username" => "u#{System.unique_integer()}"
      })
      admin2 = admin_fixture(%{
        "email" => "admin_multi2#{System.unique_integer()}@example.com",
        "username" => "u#{System.unique_integer()}"
      })
      admin3 = admin_fixture(%{
        "email" => "admin_multi3#{System.unique_integer()}@example.com",
        "username" => "u#{System.unique_integer()}"
      })
      today = Date.utc_today()

      # Create 2 trips per admin
      {:ok, a1_t1} = Trips.create_trip(admin1.id, %{
        "source_city" => "Paris", "destination_city" => "London",
        "departure_date" => Date.add(today, 1), "arrival_date" => Date.add(today, 2),
        "price" => "100", "co2_degree" => "25.0",
        "transportation_mean" => "plane", "available_tickets" => 50
      })
      {:ok, a1_t2} = Trips.create_trip(admin1.id, %{
        "source_city" => "Berlin", "destination_city" => "Vienna",
        "departure_date" => Date.add(today, 3), "arrival_date" => Date.add(today, 4),
        "price" => "150", "co2_degree" => "35.0",
        "transportation_mean" => "train", "available_tickets" => 60
      })

      {:ok, a2_t1} = Trips.create_trip(admin2.id, %{
        "source_city" => "Tokyo", "destination_city" => "Osaka",
        "departure_date" => Date.add(today, 5), "arrival_date" => Date.add(today, 6),
        "price" => "200", "co2_degree" => "60.0",
        "transportation_mean" => "bus", "available_tickets" => 40
      })
      {:ok, a2_t2} = Trips.create_trip(admin2.id, %{
        "source_city" => "Seoul", "destination_city" => "Busan",
        "departure_date" => Date.add(today, 7), "arrival_date" => Date.add(today, 8),
        "price" => "120", "co2_degree" => "28.0",
        "transportation_mean" => "train", "available_tickets" => 70
      })

      {:ok, a3_t1} = Trips.create_trip(admin3.id, %{
        "source_city" => "Madrid", "destination_city" => "Barcelona",
        "departure_date" => Date.add(today, 9), "arrival_date" => Date.add(today, 10),
        "price" => "90", "co2_degree" => "22.0",
        "transportation_mean" => "bus", "available_tickets" => 55
      })

      # Verify each admin sees only their trips
      admin1_trips = Trips.list_trips_by_admin(admin1.id) |> Enum.map(& &1.id) |> Enum.sort()
      admin2_trips = Trips.list_trips_by_admin(admin2.id) |> Enum.map(& &1.id) |> Enum.sort()
      admin3_trips = Trips.list_trips_by_admin(admin3.id) |> Enum.map(& &1.id) |> Enum.sort()

      assert admin1_trips == Enum.sort([a1_t1.id, a1_t2.id])
      assert admin2_trips == Enum.sort([a2_t1.id, a2_t2.id])
      assert admin3_trips == [a3_t1.id]

      # Verify no cross-admin access
      assert_raise Ecto.NoResultsError, fn -> Trips.get_admin_trip!(a2_t1.id, admin1.id) end
      assert_raise Ecto.NoResultsError, fn -> Trips.get_admin_trip!(a3_t1.id, admin1.id) end
      assert_raise Ecto.NoResultsError, fn -> Trips.get_admin_trip!(a1_t1.id, admin2.id) end
      assert_raise Ecto.NoResultsError, fn -> Trips.get_admin_trip!(a3_t1.id, admin2.id) end
      assert_raise Ecto.NoResultsError, fn -> Trips.get_admin_trip!(a1_t1.id, admin3.id) end
      assert_raise Ecto.NoResultsError, fn -> Trips.get_admin_trip!(a2_t1.id, admin3.id) end
    end
  end
end
