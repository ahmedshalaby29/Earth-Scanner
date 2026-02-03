defmodule Agileproject.TripsTest do
  use Agileproject.DataCase

  alias Agileproject.Trips

  describe "trips" do
    alias Agileproject.Trips.Trip

    import Agileproject.TripsFixtures
    import Agileproject.AccountsFixtures

    @invalid_attrs %{
      source_city: nil,
      destination_city: nil,
      departure_date: nil,
      arrival_date: nil,
      price: nil,
      transportation_mean: nil,
      available_tickets: nil
    }

    # AC-FR08-01: List all trips
    test "list_trips/0 returns all trips" do
      trip = trip_fixture()
      assert Trips.list_trips() == [trip]
    end

    # AC-FR08-01: Get trip by id
    test "get_trip!/1 returns the trip with given id" do
      trip = trip_fixture()
      assert Trips.get_trip!(trip.id).id == trip.id
    end

    # AC-FR08-01: List trips by admin
    test "list_trips_by_admin/1 returns only admin's trips" do
      admin1 = admin_fixture()
      admin2 = admin_fixture()

      _trip1 = trip_fixture(admin_id: admin1.id)
      _trip2 = trip_fixture(admin_id: admin1.id)
      _trip3 = trip_fixture(admin_id: admin2.id)

      trips = Trips.list_trips_by_admin(admin1.id)
      assert length(trips) == 2
      assert Enum.all?(trips, fn trip -> trip.admin_id == admin1.id end)
    end

    # AC-FR08-01: Get admin's trip
    test "get_admin_trip!/2 returns trip belonging to admin" do
      admin = admin_fixture()
      trip = trip_fixture(admin_id: admin.id)

      result = Trips.get_admin_trip!(trip.id, admin.id)
      assert result.id == trip.id
      assert result.admin_id == admin.id
    end

    test "get_admin_trip!/2 raises when trip doesn't belong to admin" do
      admin1 = admin_fixture()
      admin2 = admin_fixture()
      trip = trip_fixture(admin_id: admin1.id)

      assert_raise Ecto.NoResultsError, fn ->
        Trips.get_admin_trip!(trip.id, admin2.id)
      end
    end

    # AC-FR08-01: Create trip with valid data
    test "create_trip/2 with admin_id and valid data creates a trip" do
      admin = admin_fixture()
      tomorrow = Date.utc_today() |> Date.add(1)
      day_after = Date.utc_today() |> Date.add(2)

      valid_attrs = %{
        "source_city" => "New York",
        "destination_city" => "London",
        "departure_date" => tomorrow,
        "arrival_date" => day_after,
        "price" => "199.99",
        "co2_degree" => "50.5",
        "transportation_mean" => "plane",
        "available_tickets" => 100
      }

      assert {:ok, %Trip{} = trip} = Trips.create_trip(admin.id, valid_attrs)
      assert trip.source_city == "New York"
      assert trip.destination_city == "London"
      assert trip.transportation_mean == "plane"
      assert trip.admin_id == admin.id
      assert trip.sold_tickets == 0
      assert trip.duration_days == 1
    end

    # AC-FR08-02: Create trip with invalid data returns error
    test "create_trip/1 with invalid data returns error changeset" do
      assert {:error, %Ecto.Changeset{}} = Trips.create_trip(@invalid_attrs)
    end

    # AC-FR08-01: Update trip with valid data
    test "update_trip/2 with valid data updates the trip" do
      trip = trip_fixture()

      update_attrs = %{
        "source_city" => "Updated City",
        "destination_city" => "Updated Destination"
      }

      assert {:ok, %Trip{} = updated_trip} = Trips.update_trip(trip, update_attrs)
      assert updated_trip.source_city == "Updated City"
      assert updated_trip.destination_city == "Updated Destination"
    end

    # AC-FR08-02: Update trip with invalid data returns error
    test "update_trip/2 with invalid data returns error changeset" do
      trip = trip_fixture()
      assert {:error, %Ecto.Changeset{}} = Trips.update_trip(trip, @invalid_attrs)
    end

    # AC-FR08-01: Delete trip
    test "delete_trip/1 deletes the trip" do
      trip = trip_fixture()
      assert {:ok, %Trip{}} = Trips.delete_trip(trip)
      assert_raise Ecto.NoResultsError, fn -> Trips.get_trip!(trip.id) end
    end

    # AC-FR08-01: Get trip changeset
    test "change_trip/1 returns a trip changeset" do
      trip = trip_fixture()
      assert %Ecto.Changeset{} = Trips.change_trip(trip)
    end
  end

  describe "list_upcoming_trips_by_admin/1" do
    import Agileproject.TripsFixtures
    import Agileproject.AccountsFixtures

    test "returns only future trips created by the admin excluding today and past" do
      admin = admin_fixture()
      other_admin = admin_fixture()
      today = Date.utc_today()

      # Create various trips
      _past_trip =
        trip_fixture(
          admin_id: admin.id,
          departure_date: Date.add(today, -5),
          arrival_date: Date.add(today, -3)
        )

      _today_trip =
        trip_fixture(
          admin_id: admin.id,
          departure_date: today,
          arrival_date: Date.add(today, 2)
        )

      future_trip1 =
        trip_fixture(
          admin_id: admin.id,
          departure_date: Date.add(today, 2),
          arrival_date: Date.add(today, 5)
        )

      future_trip2 =
        trip_fixture(
          admin_id: admin.id,
          departure_date: Date.add(today, 10),
          arrival_date: Date.add(today, 15)
        )

      _other_admin_future_trip =
        trip_fixture(
          admin_id: other_admin.id,
          departure_date: Date.add(today, 5),
          arrival_date: Date.add(today, 7)
        )

      upcoming_trips = Trips.list_upcoming_trips_by_admin(admin.id)

      # Should only return admin's future trips sorted by departure date
      assert length(upcoming_trips) == 2
      assert Enum.all?(upcoming_trips, fn trip -> trip.admin_id == admin.id end)

      assert Enum.all?(upcoming_trips, fn trip ->
               Date.compare(trip.departure_date, today) == :gt
             end)

      # Verify sorting: first trip should depart sooner than second
      assert [first, second] = upcoming_trips
      assert Date.compare(first.departure_date, second.departure_date) == :lt

      trip_ids = Enum.map(upcoming_trips, & &1.id)
      assert future_trip1.id in trip_ids
      assert future_trip2.id in trip_ids
    end

    test "returns empty list when admin has no future trips" do
      admin = admin_fixture()
      today = Date.utc_today()

      _past_trip =
        trip_fixture(
          admin_id: admin.id,
          departure_date: Date.add(today, -5),
          arrival_date: Date.add(today, -3)
        )

      _today_trip =
        trip_fixture(
          admin_id: admin.id,
          departure_date: today,
          arrival_date: Date.add(today, 2)
        )

      upcoming_trips = Trips.list_upcoming_trips_by_admin(admin.id)

      assert upcoming_trips == []
    end
  end

  describe "list_past_trips_by_admin/1" do
    import Agileproject.TripsFixtures
    import Agileproject.AccountsFixtures

    test "returns only past trips created by the admin excluding today" do
      admin = admin_fixture()
      other_admin = admin_fixture()
      today = Date.utc_today()

      past_trip1 =
        trip_fixture(
          admin_id: admin.id,
          departure_date: Date.add(today, -5),
          arrival_date: Date.add(today, -3)
        )

      past_trip2 =
        trip_fixture(
          admin_id: admin.id,
          departure_date: Date.add(today, -10),
          arrival_date: Date.add(today, -8)
        )

      _today_trip =
        trip_fixture(
          admin_id: admin.id,
          departure_date: today,
          arrival_date: Date.add(today, 2)
        )

      _future_trip =
        trip_fixture(
          admin_id: admin.id,
          departure_date: Date.add(today, 5),
          arrival_date: Date.add(today, 7)
        )

      _other_admin_past_trip =
        trip_fixture(
          admin_id: other_admin.id,
          departure_date: Date.add(today, -7),
          arrival_date: Date.add(today, -5)
        )

      past_trips = Trips.list_past_trips_by_admin(admin.id)

      # Should only return admin's past trips sorted by departure date descending
      assert length(past_trips) == 2
      assert Enum.all?(past_trips, fn trip -> trip.admin_id == admin.id end)
      assert Enum.all?(past_trips, fn trip -> Date.compare(trip.departure_date, today) == :lt end)
      # Verify sorting: first trip should depart more recently than second
      assert [first, second] = past_trips
      assert Date.compare(first.departure_date, second.departure_date) == :gt

      trip_ids = Enum.map(past_trips, & &1.id)
      assert past_trip1.id in trip_ids
      assert past_trip2.id in trip_ids
    end

    test "returns empty list when admin has no past trips" do
      admin = admin_fixture()
      today = Date.utc_today()

      _future_trip =
        trip_fixture(
          admin_id: admin.id,
          departure_date: Date.add(today, 5),
          arrival_date: Date.add(today, 7)
        )

      _today_trip =
        trip_fixture(
          admin_id: admin.id,
          departure_date: today,
          arrival_date: Date.add(today, 2)
        )

      past_trips = Trips.list_past_trips_by_admin(admin.id)

      assert past_trips == []
    end
  end

  describe "get_recommended_price/2" do
    import Agileproject.TripsFixtures
    import Agileproject.AccountsFixtures

    # AC-FR10-01: Calculate recommended price based on similar trips
    test "returns average price of similar trips with same transportation and duration" do
      admin = admin_fixture()

      # Create trips with plane transportation and 5-day duration
      trip_fixture(%{
        admin_id: admin.id,
        transportation_mean: "plane",
        departure_date: ~D[2025-06-01],
        arrival_date: ~D[2025-06-06],
        # duration_days will be 5
        price: Decimal.new("100.00")
      })

      trip_fixture(%{
        admin_id: admin.id,
        transportation_mean: "plane",
        departure_date: ~D[2025-07-01],
        arrival_date: ~D[2025-07-06],
        # duration_days will be 5
        price: Decimal.new("200.00")
      })

      trip_fixture(%{
        admin_id: admin.id,
        transportation_mean: "plane",
        departure_date: ~D[2025-08-01],
        arrival_date: ~D[2025-08-06],
        # duration_days will be 5
        price: Decimal.new("150.00")
      })

      # Average: (100 + 200 + 150) / 3 = 150.00
      result = Trips.get_recommended_price("plane", 5)
      assert Decimal.eq?(result, Decimal.new("150.00"))
    end

    # AC-FR10-02: Include trips with duration within ± 1 day
    test "includes trips with duration within ± 1 day range" do
      admin = admin_fixture()

      # Duration 4 days (target - 1)
      trip_fixture(%{
        admin_id: admin.id,
        transportation_mean: "bus",
        departure_date: ~D[2025-06-01],
        arrival_date: ~D[2025-06-05],
        price: Decimal.new("50.00")
      })

      # Duration 5 days (target)
      trip_fixture(%{
        admin_id: admin.id,
        transportation_mean: "bus",
        departure_date: ~D[2025-07-01],
        arrival_date: ~D[2025-07-06],
        price: Decimal.new("60.00")
      })

      # Duration 6 days (target + 1)
      trip_fixture(%{
        admin_id: admin.id,
        transportation_mean: "bus",
        departure_date: ~D[2025-08-01],
        arrival_date: ~D[2025-08-07],
        price: Decimal.new("70.00")
      })

      # Average: (50 + 60 + 70) / 3 = 60.00
      result = Trips.get_recommended_price("bus", 5)
      assert Decimal.eq?(result, Decimal.new("60.00"))
    end

    # AC-FR10-03: Exclude trips with different transportation mean
    test "excludes trips with different transportation mean" do
      admin = admin_fixture()

      # Plane trips (should be included)
      trip_fixture(%{
        admin_id: admin.id,
        transportation_mean: "plane",
        departure_date: ~D[2025-06-01],
        arrival_date: ~D[2025-06-04],
        price: Decimal.new("100.00")
      })

      # Bus trips (should be excluded)
      trip_fixture(%{
        admin_id: admin.id,
        transportation_mean: "bus",
        departure_date: ~D[2025-07-01],
        arrival_date: ~D[2025-07-04],
        price: Decimal.new("50.00")
      })

      # Train trips (should be excluded)
      trip_fixture(%{
        admin_id: admin.id,
        transportation_mean: "train",
        departure_date: ~D[2025-08-01],
        arrival_date: ~D[2025-08-04],
        price: Decimal.new("75.00")
      })

      # Should only use plane trip
      result = Trips.get_recommended_price("plane", 3)
      assert Decimal.eq?(result, Decimal.new("100.00"))
    end

    # AC-FR10-04: Exclude trips with duration outside ± 1 day range
    test "excludes trips with duration outside ± 1 day range" do
      admin = admin_fixture()

      # Duration 2 days (too short - outside range for target 5)
      trip_fixture(%{
        admin_id: admin.id,
        transportation_mean: "train",
        departure_date: ~D[2025-06-01],
        arrival_date: ~D[2025-06-03],
        price: Decimal.new("30.00")
      })

      # Duration 5 days (within range)
      trip_fixture(%{
        admin_id: admin.id,
        transportation_mean: "train",
        departure_date: ~D[2025-07-01],
        arrival_date: ~D[2025-07-06],
        price: Decimal.new("100.00")
      })

      # Duration 10 days (too long - outside range for target 5)
      trip_fixture(%{
        admin_id: admin.id,
        transportation_mean: "train",
        departure_date: ~D[2025-08-01],
        arrival_date: ~D[2025-08-11],
        price: Decimal.new("200.00")
      })

      # Should only use 5-day trip
      result = Trips.get_recommended_price("train", 5)
      assert Decimal.eq?(result, Decimal.new("100.00"))
    end

    # AC-FR10-05: Return nil when no similar trips found
    test "returns nil when no similar trips exist" do
      result = Trips.get_recommended_price("plane", 5)
      assert result == nil
    end

    # AC-FR10-06: Return nil for invalid inputs
    test "returns nil when transportation_mean or duration_days is invalid" do
      assert Trips.get_recommended_price(nil, 5) == nil
      assert Trips.get_recommended_price("plane", nil) == nil
      assert Trips.get_recommended_price("plane", "invalid") == nil
    end

    # AC-FR10-07: Handle edge case with duration 0
    test "handles duration of 0 days correctly" do
      admin = admin_fixture()

      # Same-day trip
      trip_fixture(%{
        admin_id: admin.id,
        transportation_mean: "bus",
        departure_date: ~D[2025-06-01],
        arrival_date: ~D[2025-06-01],
        # duration_days will be 0
        price: Decimal.new("25.00")
      })

      # Should find trips with duration 0 or 1
      result = Trips.get_recommended_price("bus", 0)
      assert Decimal.eq?(result, Decimal.new("25.00"))
    end

    # AC-FR10-08: Excludes trip being edited when exclude_trip_id is provided
    test "excludes trip being edited from recommendation calculation" do
      admin = admin_fixture()

      _trip1 =
        trip_fixture(%{
          admin_id: admin.id,
          transportation_mean: "train",
          departure_date: ~D[2025-06-01],
          arrival_date: ~D[2025-06-06],
          price: Decimal.new("80.00")
        })

      _trip2 =
        trip_fixture(%{
          admin_id: admin.id,
          transportation_mean: "train",
          departure_date: ~D[2025-07-01],
          arrival_date: ~D[2025-07-06],
          price: Decimal.new("120.00")
        })

      trip_being_edited =
        trip_fixture(%{
          admin_id: admin.id,
          transportation_mean: "train",
          departure_date: ~D[2025-08-01],
          arrival_date: ~D[2025-08-06],
          price: Decimal.new("50.00")
        })

      # Without exclusion: (80 + 120 + 50) / 3 = 83.33...
      result_with_trip = Trips.get_recommended_price("train", 5)
      assert Decimal.eq?(result_with_trip, Decimal.new("83.33333333333333333333333333"))

      # With exclusion: (80 + 120) / 2 = 100.00
      result_without_trip = Trips.get_recommended_price("train", 5, trip_being_edited.id)
      assert Decimal.eq?(result_without_trip, Decimal.new("100.00"))
    end
  end

  describe "search_trips/2" do
    import Agileproject.TripsFixtures
    import Agileproject.AccountsFixtures

    test "returns trips matching source city" do
      _trip1 = trip_fixture(%{source_city: "Paris", destination_city: "London"})
      _trip2 = trip_fixture(%{source_city: "Paris", destination_city: "Berlin"})
      _trip3 = trip_fixture(%{source_city: "Madrid", destination_city: "Barcelona"})

      results = Trips.search_trips("Paris", nil)

      assert length(results) == 2
      assert Enum.all?(results, fn trip -> trip.source_city == "Paris" end)
    end

    test "returns trips matching destination city" do
      _trip1 = trip_fixture(%{source_city: "Paris", destination_city: "London"})
      _trip2 = trip_fixture(%{source_city: "Berlin", destination_city: "London"})
      _trip3 = trip_fixture(%{source_city: "Madrid", destination_city: "Barcelona"})

      results = Trips.search_trips(nil, "London")

      assert length(results) == 2
      assert Enum.all?(results, fn trip -> trip.destination_city == "London" end)
    end

    test "returns trips matching both source and destination cities" do
      matching_trip = trip_fixture(%{source_city: "Paris", destination_city: "London"})
      _trip2 = trip_fixture(%{source_city: "Paris", destination_city: "Berlin"})
      _trip3 = trip_fixture(%{source_city: "Madrid", destination_city: "London"})

      results = Trips.search_trips("Paris", "London")

      assert length(results) == 1
      assert hd(results).id == matching_trip.id
      assert hd(results).source_city == "Paris"
      assert hd(results).destination_city == "London"
    end

    test "returns all trips when both parameters are nil" do
      trip1 = trip_fixture(%{source_city: "Paris", destination_city: "London"})
      trip2 = trip_fixture(%{source_city: "Madrid", destination_city: "Barcelona"})

      results = Trips.search_trips(nil, nil)

      assert length(results) == 2
      trip_ids = Enum.map(results, & &1.id)
      assert trip1.id in trip_ids
      assert trip2.id in trip_ids
    end

    test "returns empty list when no trips match source city" do
      _trip = trip_fixture(%{source_city: "Paris", destination_city: "London"})

      results = Trips.search_trips("Tokyo", nil)

      assert results == []
    end

    test "returns empty list when no trips match destination city" do
      _trip = trip_fixture(%{source_city: "Paris", destination_city: "London"})

      results = Trips.search_trips(nil, "Tokyo")

      assert results == []
    end

    test "returns empty list when no trips match both cities" do
      _trip = trip_fixture(%{source_city: "Paris", destination_city: "London"})

      results = Trips.search_trips("Tokyo", "Seoul")

      assert results == []
    end

    test "search is case-insensitive" do
      _trip = trip_fixture(%{source_city: "Paris", destination_city: "London"})

      results_lower = Trips.search_trips("paris", "london")
      results_upper = Trips.search_trips("PARIS", "LONDON")
      results_mixed = Trips.search_trips("PaRiS", "LoNdOn")

      assert length(results_lower) == 1
      assert length(results_upper) == 1
      assert length(results_mixed) == 1
    end

    test "search matches partial city names" do
      _trip = trip_fixture(%{source_city: "New York", destination_city: "Los Angeles"})

      results = Trips.search_trips("New", "Los")

      assert length(results) == 1
    end

    test "returns empty list when source city is empty string" do
      _trip = trip_fixture(%{source_city: "Paris", destination_city: "London"})

      results = Trips.search_trips("", nil)

      assert results == []
    end

    test "returns empty list when destination city is empty string" do
      _trip = trip_fixture(%{source_city: "Paris", destination_city: "London"})

      results = Trips.search_trips(nil, "")

      assert results == []
    end
  end

  describe "search_trips/2 with filters" do
    import Agileproject.TripsFixtures
    import Agileproject.AccountsFixtures

    setup do
      _admin = admin_fixture()
      today = Date.utc_today()

      trip1 =
        trip_fixture(%{
          source_city: "Paris",
          destination_city: "London",
          price: "100.00",
          co2_degree: "50.0",
          duration_days: 3,
          departure_date: Date.add(today, 5),
          arrival_date: Date.add(today, 8)
        })

      trip2 =
        trip_fixture(%{
          source_city: "Madrid",
          destination_city: "Barcelona",
          price: "200.00",
          co2_degree: "100.0",
          duration_days: 5,
          departure_date: Date.add(today, 10),
          arrival_date: Date.add(today, 15)
        })

      trip3 =
        trip_fixture(%{
          source_city: "Berlin",
          destination_city: "Prague",
          price: "150.00",
          co2_degree: "75.0",
          duration_days: 2,
          departure_date: Date.add(today, 15),
          arrival_date: Date.add(today, 17)
        })

      %{trips: [trip1, trip2, trip3]}
    end

    test "filters trips by minimum price", %{trips: [trip1, _trip2, _trip3]} do
      filters = %{min_price: "150.00"}

      results = Trips.search_trips(nil, nil, filters)

      assert length(results) == 2

      assert Enum.all?(results, fn trip ->
               Decimal.compare(trip.price, Decimal.new("150.00")) != :lt
             end)

      refute trip1.id in Enum.map(results, & &1.id)
    end

    test "filters trips by maximum price", %{trips: [trip1, _trip2, trip3]} do
      filters = %{max_price: "150.00"}

      results = Trips.search_trips(nil, nil, filters)

      assert length(results) == 2

      assert Enum.all?(results, fn trip ->
               Decimal.compare(trip.price, Decimal.new("150.00")) != :gt
             end)

      assert trip1.id in Enum.map(results, & &1.id)
      assert trip3.id in Enum.map(results, & &1.id)
    end

    test "filters trips by price range", %{trips: [_trip1, _trip2, trip3]} do
      filters = %{min_price: "120.00", max_price: "160.00"}

      results = Trips.search_trips(nil, nil, filters)

      assert length(results) == 1
      assert hd(results).id == trip3.id
    end

    test "filters trips by minimum duration", %{trips: [_trip1, trip2, _trip3]} do
      filters = %{min_duration: 4}

      results = Trips.search_trips(nil, nil, filters)

      assert length(results) == 1
      assert hd(results).id == trip2.id
      assert hd(results).duration_days >= 4
    end

    test "filters trips by maximum duration", %{trips: [trip1, _trip2, trip3]} do
      filters = %{max_duration: 3}

      results = Trips.search_trips(nil, nil, filters)

      assert length(results) == 2
      assert Enum.all?(results, fn trip -> trip.duration_days <= 3 end)
      assert trip1.id in Enum.map(results, & &1.id)
      assert trip3.id in Enum.map(results, & &1.id)
    end

    test "filters trips by duration range", %{trips: [trip1, _trip2, trip3]} do
      filters = %{min_duration: 2, max_duration: 4}

      results = Trips.search_trips(nil, nil, filters)

      assert length(results) == 2
      trip_ids = Enum.map(results, & &1.id)
      assert trip1.id in trip_ids
      assert trip3.id in trip_ids
      assert Enum.all?(results, fn trip -> trip.duration_days >= 2 && trip.duration_days <= 4 end)
    end

    test "filters trips by minimum CO2", %{trips: [_trip1, trip2, _trip3]} do
      filters = %{min_co2: "80.0"}

      results = Trips.search_trips(nil, nil, filters)

      assert length(results) == 1
      assert hd(results).id == trip2.id
      assert Decimal.compare(hd(results).co2_degree, Decimal.new("80.0")) != :lt
    end

    test "filters trips by maximum CO2", %{trips: [trip1, _trip2, trip3]} do
      filters = %{max_co2: "75.0"}

      results = Trips.search_trips(nil, nil, filters)

      assert length(results) == 2

      assert Enum.all?(results, fn trip ->
               Decimal.compare(trip.co2_degree, Decimal.new("75.0")) != :gt
             end)

      assert trip1.id in Enum.map(results, & &1.id)
      assert trip3.id in Enum.map(results, & &1.id)
    end

    test "filters trips by CO2 range", %{trips: [_trip1, _trip2, trip3]} do
      filters = %{min_co2: "70.0", max_co2: "80.0"}

      results = Trips.search_trips(nil, nil, filters)

      assert length(results) == 1
      assert hd(results).id == trip3.id
    end

    test "filters trips by minimum departure date", %{trips: [_trip1, _trip2, trip3]} do
      today = Date.utc_today()
      filters = %{min_departure_date: Date.add(today, 12)}

      results = Trips.search_trips(nil, nil, filters)

      assert length(results) == 1
      assert hd(results).id == trip3.id
      assert Date.compare(hd(results).departure_date, Date.add(today, 12)) != :lt
    end

    test "filters trips by maximum departure date", %{trips: [trip1, _trip2, _trip3]} do
      today = Date.utc_today()
      filters = %{max_departure_date: Date.add(today, 8)}

      results = Trips.search_trips(nil, nil, filters)

      assert length(results) == 1
      assert hd(results).id == trip1.id
      assert Date.compare(hd(results).departure_date, Date.add(today, 8)) != :gt
    end

    test "filters trips by departure date range", %{trips: [trip1, _trip2, _trip3]} do
      today = Date.utc_today()
      filters = %{min_departure_date: Date.add(today, 4), max_departure_date: Date.add(today, 6)}

      results = Trips.search_trips(nil, nil, filters)

      assert length(results) == 1
      assert hd(results).id == trip1.id
    end

    test "filters trips by minimum arrival date", %{trips: [_trip1, trip2, trip3]} do
      today = Date.utc_today()
      filters = %{min_arrival_date: Date.add(today, 14)}

      results = Trips.search_trips(nil, nil, filters)

      assert length(results) == 2

      assert Enum.all?(results, fn trip ->
               Date.compare(trip.arrival_date, Date.add(today, 14)) != :lt
             end)

      assert trip2.id in Enum.map(results, & &1.id)
      assert trip3.id in Enum.map(results, & &1.id)
    end

    test "filters trips by maximum arrival date", %{trips: [trip1, _trip2, _trip3]} do
      today = Date.utc_today()
      filters = %{max_arrival_date: Date.add(today, 9)}

      results = Trips.search_trips(nil, nil, filters)

      assert length(results) == 1
      assert hd(results).id == trip1.id
      assert Date.compare(hd(results).arrival_date, Date.add(today, 9)) != :gt
    end

    test "filters trips by arrival date range", %{trips: [trip1, _trip2, _trip3]} do
      today = Date.utc_today()
      filters = %{min_arrival_date: Date.add(today, 7), max_arrival_date: Date.add(today, 9)}

      results = Trips.search_trips(nil, nil, filters)

      assert length(results) == 1
      assert hd(results).id == trip1.id
    end

    test "combines city search with price filter", %{trips: [trip1, _trip2, _trip3]} do
      filters = %{min_price: "90.00", max_price: "110.00"}

      results = Trips.search_trips("Paris", nil, filters)

      assert length(results) == 1
      assert hd(results).id == trip1.id
    end

    test "combines multiple filters", %{trips: [_trip1, _trip2, trip3]} do
      today = Date.utc_today()

      filters = %{
        min_price: "140.00",
        max_price: "160.00",
        min_duration: 2,
        max_duration: 3,
        min_co2: "70.0",
        max_co2: "80.0",
        min_departure_date: Date.add(today, 14),
        max_departure_date: Date.add(today, 16)
      }

      results = Trips.search_trips(nil, nil, filters)

      assert length(results) == 1
      assert hd(results).id == trip3.id
    end

    test "returns empty list when no trips match filters", %{trips: _trips} do
      filters = %{min_price: "500.00"}

      results = Trips.search_trips(nil, nil, filters)

      assert results == []
    end

    test "ignores nil filter values", %{trips: [trip1, _trip2, trip3]} do
      filters = %{min_price: nil, max_price: "150.00"}

      results = Trips.search_trips(nil, nil, filters)

      assert length(results) == 2
      assert trip1.id in Enum.map(results, & &1.id)
      assert trip3.id in Enum.map(results, & &1.id)
    end
  end

  describe "search_trips/3 with sorting" do
    import Agileproject.TripsFixtures
    import Agileproject.AccountsFixtures

    setup do
      _admin = admin_fixture()
      today = Date.utc_today()

      trip1 =
        trip_fixture(%{
          source_city: "Paris",
          destination_city: "London",
          price: "100.00",
          co2_degree: "50.0",
          duration_days: 3,
          departure_date: Date.add(today, 5),
          arrival_date: Date.add(today, 8)
        })

      trip2 =
        trip_fixture(%{
          source_city: "Madrid",
          destination_city: "Barcelona",
          price: "200.00",
          co2_degree: "100.0",
          duration_days: 5,
          departure_date: Date.add(today, 10),
          arrival_date: Date.add(today, 15)
        })

      trip3 =
        trip_fixture(%{
          source_city: "Berlin",
          destination_city: "Prague",
          price: "150.00",
          co2_degree: "75.0",
          duration_days: 2,
          departure_date: Date.add(today, 15),
          arrival_date: Date.add(today, 17)
        })

      %{trips: [trip1, trip2, trip3]}
    end

    test "sorts trips by price ascending", %{trips: [trip1, _trip2, trip3]} do
      filters = %{sort_by: "price", sort_order: "asc"}

      results = Trips.search_trips(nil, nil, filters)

      assert length(results) == 3
      assert hd(results).id == trip1.id
      assert Enum.at(results, 1).id == trip3.id
      assert List.last(results).price == Decimal.new("200.00")
    end

    test "sorts trips by price descending", %{trips: [_trip1, trip2, _trip3]} do
      filters = %{sort_by: "price", sort_order: "desc"}

      results = Trips.search_trips(nil, nil, filters)

      assert length(results) == 3
      assert hd(results).id == trip2.id
      assert hd(results).price == Decimal.new("200.00")
    end

    test "sorts trips by CO2 ascending", %{trips: [trip1, _trip2, _trip3]} do
      filters = %{sort_by: "co2", sort_order: "asc"}

      results = Trips.search_trips(nil, nil, filters)

      assert length(results) == 3
      assert hd(results).id == trip1.id
      assert Decimal.compare(hd(results).co2_degree, Decimal.new("50.0")) == :eq
    end

    test "sorts trips by CO2 descending", %{trips: [_trip1, trip2, _trip3]} do
      filters = %{sort_by: "co2", sort_order: "desc"}

      results = Trips.search_trips(nil, nil, filters)

      assert length(results) == 3
      assert hd(results).id == trip2.id
      assert Decimal.compare(hd(results).co2_degree, Decimal.new("100.0")) == :eq
    end

    test "sorts trips by duration ascending", %{trips: [_trip1, _trip2, trip3]} do
      filters = %{sort_by: "duration", sort_order: "asc"}

      results = Trips.search_trips(nil, nil, filters)

      assert length(results) == 3
      assert hd(results).id == trip3.id
      assert hd(results).duration_days == 2
    end

    test "sorts trips by duration descending", %{trips: [_trip1, trip2, _trip3]} do
      filters = %{sort_by: "duration", sort_order: "desc"}

      results = Trips.search_trips(nil, nil, filters)

      assert length(results) == 3
      assert hd(results).id == trip2.id
      assert hd(results).duration_days == 5
    end

    test "defaults to no sorting when sort_by is not provided", %{trips: _trips} do
      filters = %{}

      results = Trips.search_trips(nil, nil, filters)

      assert length(results) == 3
      # Order should be as inserted (no specific order guaranteed)
    end

    test "combines sorting with filters", %{trips: [_trip1, _trip2, trip3]} do
      filters = %{min_price: "120.00", sort_by: "price", sort_order: "asc"}

      results = Trips.search_trips(nil, nil, filters)

      assert length(results) == 2
      assert hd(results).id == trip3.id
      assert hd(results).price == Decimal.new("150.00")
    end

    test "combines sorting with city search", %{trips: [trip1, _trip2, _trip3]} do
      filters = %{sort_by: "price", sort_order: "asc"}

      results = Trips.search_trips("Paris", nil, filters)

      assert length(results) == 1
      assert hd(results).id == trip1.id
    end

    test "ignores invalid sort_by value", %{trips: _trips} do
      filters = %{sort_by: "invalid", sort_order: "asc"}

      results = Trips.search_trips(nil, nil, filters)

      assert length(results) == 3
      # Should not crash, just return unsorted results
    end

    test "defaults to ascending when sort_order is invalid", %{trips: [trip1, _trip2, _trip3]} do
      filters = %{sort_by: "price", sort_order: "invalid"}

      results = Trips.search_trips(nil, nil, filters)

      assert length(results) == 3
      # Should default to ascending
      assert hd(results).id == trip1.id
    end
  end

  describe "user purchased trips" do
    import Agileproject.TripsFixtures
    import Agileproject.AccountsFixtures

    test "list_user_past_trips/1 returns only past purchased trips for user" do
      user = user_fixture()
      admin = admin_fixture()

      # Create past trip
      past_trip =
        trip_fixture(%{
          departure_date: Date.utc_today() |> Date.add(-10),
          arrival_date: Date.utc_today() |> Date.add(-9),
          admin_id: admin.id
        })

      # Create upcoming trip
      upcoming_trip =
        trip_fixture(%{
          departure_date: Date.utc_today() |> Date.add(10),
          arrival_date: Date.utc_today() |> Date.add(11),
          admin_id: admin.id
        })

      # Create ticket directly for past trip (can't purchase past trips)
      alias Agileproject.Trips.Ticket
      alias Agileproject.Repo
      alias Decimal

      {:ok, _past_ticket} =
        %Ticket{}
        |> Ticket.changeset(%{
          user_id: user.id,
          trip_id: past_trip.id,
          quantity: 1,
          total_price: Decimal.new("100.00"),
          payment_status: "completed",
          booking_reference: Ticket.generate_booking_reference(),
          purchased_at: DateTime.truncate(DateTime.utc_now(), :second)
        })
        |> Repo.insert()

      # Purchase upcoming trip
      {:ok, _upcoming_ticket} = Trips.purchase_ticket(user, upcoming_trip.id, %{"quantity" => 1})

      # Get past trips
      past_tickets = Trips.list_user_past_trips(user)

      assert length(past_tickets) == 1
      assert hd(past_tickets).trip.id == past_trip.id
      assert Date.compare(hd(past_tickets).trip.arrival_date, Date.utc_today()) == :lt
    end

    test "list_user_past_trips/1 returns empty list when user has no past trips" do
      user = user_fixture()
      admin = admin_fixture()

      # Create only upcoming trip
      upcoming_trip =
        trip_fixture(%{
          departure_date: Date.utc_today() |> Date.add(10),
          arrival_date: Date.utc_today() |> Date.add(11),
          admin_id: admin.id
        })

      {:ok, _ticket} = Trips.purchase_ticket(user, upcoming_trip.id, %{"quantity" => 1})

      past_tickets = Trips.list_user_past_trips(user)

      assert past_tickets == []
    end

    test "list_user_past_trips/1 orders by departure date descending" do
      user = user_fixture()
      admin = admin_fixture()

      # Create multiple past trips with different dates
      trip1 =
        trip_fixture(%{
          departure_date: Date.utc_today() |> Date.add(-30),
          arrival_date: Date.utc_today() |> Date.add(-29),
          admin_id: admin.id
        })

      trip2 =
        trip_fixture(%{
          departure_date: Date.utc_today() |> Date.add(-10),
          arrival_date: Date.utc_today() |> Date.add(-9),
          admin_id: admin.id
        })

      trip3 =
        trip_fixture(%{
          departure_date: Date.utc_today() |> Date.add(-20),
          arrival_date: Date.utc_today() |> Date.add(-19),
          admin_id: admin.id
        })

      # Create tickets directly for past trips
      alias Agileproject.Trips.Ticket
      alias Agileproject.Repo
      alias Decimal

      {:ok, _t1} =
        %Ticket{}
        |> Ticket.changeset(%{
          user_id: user.id,
          trip_id: trip1.id,
          quantity: 1,
          total_price: Decimal.new("100.00"),
          payment_status: "completed",
          booking_reference: Ticket.generate_booking_reference(),
          purchased_at: DateTime.truncate(DateTime.utc_now(), :second)
        })
        |> Repo.insert()

      {:ok, _t2} =
        %Ticket{}
        |> Ticket.changeset(%{
          user_id: user.id,
          trip_id: trip2.id,
          quantity: 1,
          total_price: Decimal.new("100.00"),
          payment_status: "completed",
          booking_reference: Ticket.generate_booking_reference(),
          purchased_at: DateTime.truncate(DateTime.utc_now(), :second)
        })
        |> Repo.insert()

      {:ok, _t3} =
        %Ticket{}
        |> Ticket.changeset(%{
          user_id: user.id,
          trip_id: trip3.id,
          quantity: 1,
          total_price: Decimal.new("100.00"),
          payment_status: "completed",
          booking_reference: Ticket.generate_booking_reference(),
          purchased_at: DateTime.truncate(DateTime.utc_now(), :second)
        })
        |> Repo.insert()

      past_tickets = Trips.list_user_past_trips(user)

      assert length(past_tickets) == 3
      # Should be ordered by departure_date descending (most recent first)
      assert hd(past_tickets).trip.id == trip2.id
      assert Enum.at(past_tickets, 1).trip.id == trip3.id
      assert Enum.at(past_tickets, 2).trip.id == trip1.id
    end

    test "list_user_past_trips/1 only returns completed payment tickets" do
      user = user_fixture()
      admin = admin_fixture()

      past_trip =
        trip_fixture(%{
          departure_date: Date.utc_today() |> Date.add(-10),
          arrival_date: Date.utc_today() |> Date.add(-9),
          admin_id: admin.id
        })

      # Create a ticket with pending status directly
      alias Agileproject.Trips.Ticket
      alias Agileproject.Repo

      {:ok, _pending_ticket} =
        %Ticket{}
        |> Ticket.changeset(%{
          user_id: user.id,
          trip_id: past_trip.id,
          quantity: 1,
          total_price: Decimal.new("100.00"),
          payment_status: "pending",
          booking_reference: Ticket.generate_booking_reference()
        })
        |> Repo.insert()

      past_tickets = Trips.list_user_past_trips(user)

      assert past_tickets == []
    end

    test "list_user_upcoming_trips/1 returns only upcoming purchased trips for user" do
      user = user_fixture()
      admin = admin_fixture()

      # Create past trip
      past_trip =
        trip_fixture(%{
          departure_date: Date.utc_today() |> Date.add(-10),
          arrival_date: Date.utc_today() |> Date.add(-9),
          admin_id: admin.id
        })

      # Create upcoming trip
      upcoming_trip =
        trip_fixture(%{
          departure_date: Date.utc_today() |> Date.add(10),
          arrival_date: Date.utc_today() |> Date.add(11),
          admin_id: admin.id
        })

      # Create ticket directly for past trip
      alias Agileproject.Trips.Ticket
      alias Agileproject.Repo
      alias Decimal

      {:ok, _past_ticket} =
        %Ticket{}
        |> Ticket.changeset(%{
          user_id: user.id,
          trip_id: past_trip.id,
          quantity: 1,
          total_price: Decimal.new("100.00"),
          payment_status: "completed",
          booking_reference: Ticket.generate_booking_reference(),
          purchased_at: DateTime.truncate(DateTime.utc_now(), :second)
        })
        |> Repo.insert()

      # Purchase upcoming trip
      {:ok, _upcoming_ticket} = Trips.purchase_ticket(user, upcoming_trip.id, %{"quantity" => 1})

      # Get upcoming trips
      upcoming_tickets = Trips.list_user_upcoming_trips(user)

      assert length(upcoming_tickets) == 1
      ticket = hd(upcoming_tickets)
      assert ticket.trip.id == upcoming_trip.id
      # Query already filters by departure_date >= today, so this assertion is redundant
      # but we verify the trip is the correct one
    end

    test "list_user_upcoming_trips/1 returns empty list when user has no upcoming trips" do
      user = user_fixture()
      admin = admin_fixture()

      # Create only past trip
      past_trip =
        trip_fixture(%{
          departure_date: Date.utc_today() |> Date.add(-10),
          arrival_date: Date.utc_today() |> Date.add(-9),
          admin_id: admin.id
        })

      # Create ticket directly for past trip
      alias Agileproject.Trips.Ticket
      alias Agileproject.Repo
      alias Decimal

      {:ok, _ticket} =
        %Ticket{}
        |> Ticket.changeset(%{
          user_id: user.id,
          trip_id: past_trip.id,
          quantity: 1,
          total_price: Decimal.new("100.00"),
          payment_status: "completed",
          booking_reference: Ticket.generate_booking_reference(),
          purchased_at: DateTime.truncate(DateTime.utc_now(), :second)
        })
        |> Repo.insert()

      upcoming_tickets = Trips.list_user_upcoming_trips(user)

      assert upcoming_tickets == []
    end

    test "list_user_upcoming_trips/1 orders by departure date ascending" do
      user = user_fixture()
      admin = admin_fixture()

      # Create multiple upcoming trips with different dates
      trip1 =
        trip_fixture(%{
          departure_date: Date.utc_today() |> Date.add(30),
          arrival_date: Date.utc_today() |> Date.add(31),
          admin_id: admin.id
        })

      trip2 =
        trip_fixture(%{
          departure_date: Date.utc_today() |> Date.add(10),
          arrival_date: Date.utc_today() |> Date.add(11),
          admin_id: admin.id
        })

      trip3 =
        trip_fixture(%{
          departure_date: Date.utc_today() |> Date.add(20),
          arrival_date: Date.utc_today() |> Date.add(21),
          admin_id: admin.id
        })

      {:ok, _t1} = Trips.purchase_ticket(user, trip1.id, %{"quantity" => 1})
      {:ok, _t2} = Trips.purchase_ticket(user, trip2.id, %{"quantity" => 1})
      {:ok, _t3} = Trips.purchase_ticket(user, trip3.id, %{"quantity" => 1})

      upcoming_tickets = Trips.list_user_upcoming_trips(user)

      assert length(upcoming_tickets) == 3
      # Should be ordered by departure_date ascending (soonest first)
      assert hd(upcoming_tickets).trip.id == trip2.id
      assert Enum.at(upcoming_tickets, 1).trip.id == trip3.id
      assert Enum.at(upcoming_tickets, 2).trip.id == trip1.id
    end

    test "list_user_upcoming_trips/1 includes trips departing today" do
      user = user_fixture()
      admin = admin_fixture()

      # Create trip departing today (need to create ticket directly since purchase_ticket doesn't allow today)
      today_trip =
        trip_fixture(%{
          departure_date: Date.utc_today(),
          arrival_date: Date.utc_today() |> Date.add(1),
          admin_id: admin.id
        })

      # Create ticket directly for today's trip (purchase_ticket validation requires > today)
      alias Agileproject.Trips.Ticket
      alias Agileproject.Repo
      alias Decimal

      {:ok, _ticket} =
        %Ticket{}
        |> Ticket.changeset(%{
          user_id: user.id,
          trip_id: today_trip.id,
          quantity: 1,
          total_price: Decimal.new("100.00"),
          payment_status: "completed",
          booking_reference: Ticket.generate_booking_reference(),
          purchased_at: DateTime.truncate(DateTime.utc_now(), :second)
        })
        |> Repo.insert()

      upcoming_tickets = Trips.list_user_upcoming_trips(user)

      assert length(upcoming_tickets) == 1
      assert hd(upcoming_tickets).trip.id == today_trip.id
    end

    test "list_user_upcoming_trips/1 only returns completed payment tickets" do
      user = user_fixture()
      admin = admin_fixture()

      upcoming_trip =
        trip_fixture(%{
          departure_date: Date.utc_today() |> Date.add(10),
          arrival_date: Date.utc_today() |> Date.add(11),
          admin_id: admin.id
        })

      # Create a ticket with pending status directly
      alias Agileproject.Trips.Ticket
      alias Agileproject.Repo

      {:ok, _pending_ticket} =
        %Ticket{}
        |> Ticket.changeset(%{
          user_id: user.id,
          trip_id: upcoming_trip.id,
          quantity: 1,
          total_price: Decimal.new("100.00"),
          payment_status: "pending",
          booking_reference: Ticket.generate_booking_reference()
        })
        |> Repo.insert()

      upcoming_tickets = Trips.list_user_upcoming_trips(user)

      assert upcoming_tickets == []
    end

    test "list_user_past_trips/1 and list_user_upcoming_trips/1 are isolated per user" do
      user1 = user_fixture()
      user2 = user_fixture()
      admin = admin_fixture()

      past_trip =
        trip_fixture(%{
          departure_date: Date.utc_today() |> Date.add(-10),
          arrival_date: Date.utc_today() |> Date.add(-9),
          admin_id: admin.id
        })

      upcoming_trip =
        trip_fixture(%{
          departure_date: Date.utc_today() |> Date.add(10),
          arrival_date: Date.utc_today() |> Date.add(11),
          admin_id: admin.id
        })

      # Create ticket directly for past trip for user1
      alias Agileproject.Trips.Ticket
      alias Agileproject.Repo
      alias Decimal

      {:ok, _t1} =
        %Ticket{}
        |> Ticket.changeset(%{
          user_id: user1.id,
          trip_id: past_trip.id,
          quantity: 1,
          total_price: Decimal.new("100.00"),
          payment_status: "completed",
          booking_reference: Ticket.generate_booking_reference(),
          purchased_at: DateTime.truncate(DateTime.utc_now(), :second)
        })
        |> Repo.insert()

      # User1 purchases upcoming trip
      {:ok, _t2} = Trips.purchase_ticket(user1, upcoming_trip.id, %{"quantity" => 1})

      # User2 purchases only upcoming
      {:ok, _t3} = Trips.purchase_ticket(user2, upcoming_trip.id, %{"quantity" => 1})

      # User1 should see both
      assert length(Trips.list_user_past_trips(user1)) == 1
      assert length(Trips.list_user_upcoming_trips(user1)) == 1

      # User2 should see only upcoming
      assert length(Trips.list_user_past_trips(user2)) == 0
      assert length(Trips.list_user_upcoming_trips(user2)) == 1
    end
  end
end
