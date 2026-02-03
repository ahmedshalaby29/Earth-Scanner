defmodule Agileproject.TripsSimilarTest do
  use Agileproject.DataCase

  alias Agileproject.Trips
  import Agileproject.TripsFixtures
  import Agileproject.AccountsFixtures

  describe "get_similar_trips/3" do
    test "returns up to 5 similar trips" do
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

      similar = Trips.get_similar_trips(base_trip, user, 5)
      assert length(similar) == 5
    end

    test "returns fewer trips if less than limit exist" do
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

      similar = Trips.get_similar_trips(base_trip, user, 5)
      assert length(similar) == 2
    end

    test "excludes the current trip from recommendations" do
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

      similar = Trips.get_similar_trips(base_trip, user, 5)
      similar_ids = Enum.map(similar, & &1.id)

      refute base_trip.id in similar_ids
      assert similar_trip.id in similar_ids
    end

    test "excludes past trips for regular users" do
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

      past_trip =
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

      similar = Trips.get_similar_trips(base_trip, user, 5)
      similar_ids = Enum.map(similar, & &1.id)

      refute past_trip.id in similar_ids
      assert future_trip.id in similar_ids
    end

    test "includes past trips for admin users" do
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

      similar = Trips.get_similar_trips(base_trip, admin, 5)
      similar_ids = Enum.map(similar, & &1.id)

      assert past_trip.id in similar_ids
    end

    test "ranks trips with matching cities higher" do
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

      # Same route, should rank highest
      same_route_trip =
        trip_fixture(
          admin_id: admin.id,
          source_city: "Paris",
          destination_city: "London",
          price: Decimal.new("120.00"),
          departure_date: Date.add(today, 6),
          arrival_date: Date.add(today, 8)
        )

      # Different route, should rank lower
      different_route_trip =
        trip_fixture(
          admin_id: admin.id,
          source_city: "Tokyo",
          destination_city: "Osaka",
          price: Decimal.new("100.00"),
          departure_date: Date.add(today, 6),
          arrival_date: Date.add(today, 8)
        )

      similar = Trips.get_similar_trips(base_trip, user, 5)

      # Same route should appear first
      assert hd(similar).id == same_route_trip.id
    end

    test "ranks trips with similar prices higher" do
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

      # Similar price (within 10%)
      similar_price_trip =
        trip_fixture(
          admin_id: admin.id,
          source_city: "Paris",
          destination_city: "Rome",
          price: Decimal.new("105.00"),
          departure_date: Date.add(today, 6),
          arrival_date: Date.add(today, 8)
        )

      # Very different price
      different_price_trip =
        trip_fixture(
          admin_id: admin.id,
          source_city: "Paris",
          destination_city: "Berlin",
          price: Decimal.new("500.00"),
          departure_date: Date.add(today, 6),
          arrival_date: Date.add(today, 8)
        )

      similar = Trips.get_similar_trips(base_trip, user, 5)

      # Find positions
      similar_price_pos = Enum.find_index(similar, fn t -> t.id == similar_price_trip.id end)
      different_price_pos = Enum.find_index(similar, fn t -> t.id == different_price_trip.id end)

      assert similar_price_pos < different_price_pos
    end

    test "works with no other trips in database" do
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

      similar = Trips.get_similar_trips(base_trip, user, 5)
      assert similar == []
    end

    test "handles partial city name matches" do
      admin = admin_fixture()
      user = user_fixture()
      today = Date.utc_today()

      base_trip =
        trip_fixture(
          admin_id: admin.id,
          source_city: "New York",
          destination_city: "Los Angeles",
          price: Decimal.new("200.00"),
          departure_date: Date.add(today, 5),
          arrival_date: Date.add(today, 7)
        )

      # Partial match
      partial_match_trip =
        trip_fixture(
          admin_id: admin.id,
          source_city: "New Orleans",
          destination_city: "Los Angeles",
          price: Decimal.new("180.00"),
          departure_date: Date.add(today, 6),
          arrival_date: Date.add(today, 8)
        )

      # No match
      no_match_trip =
        trip_fixture(
          admin_id: admin.id,
          source_city: "Tokyo",
          destination_city: "Osaka",
          price: Decimal.new("200.00"),
          departure_date: Date.add(today, 6),
          arrival_date: Date.add(today, 8)
        )

      similar = Trips.get_similar_trips(base_trip, user, 5)

      # Partial match should rank higher
      partial_pos = Enum.find_index(similar, fn t -> t.id == partial_match_trip.id end)
      no_match_pos = Enum.find_index(similar, fn t -> t.id == no_match_trip.id end)

      assert partial_pos < no_match_pos
    end
  end
end
