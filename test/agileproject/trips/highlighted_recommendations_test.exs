defmodule Agileproject.Trips.HighlightedRecommendationsTest do
  use Agileproject.DataCase

  import Agileproject.TripsFixtures

  alias Agileproject.Trips.HighlightedRecommendations

  describe "build/1" do
    test "returns cheapest, fastest, and greenest trips" do
      cheap_trip =
        trip_fixture(%{
          price: "25.00",
          co2_degree: "80.0",
          destination_city: "Lisbon",
          arrival_date: Date.add(Date.utc_today(), 6)
        })

      fast_trip =
        trip_fixture(%{
          source_city: "Madrid",
          destination_city: "Barcelona",
          price: "120.00",
          co2_degree: "95.0",
          arrival_date: Date.add(Date.utc_today(), 2)
        })

      green_trip =
        trip_fixture(%{
          source_city: "Rome",
          destination_city: "Zurich",
          price: "140.00",
          co2_degree: "35.0",
          arrival_date: Date.add(Date.utc_today(), 5)
        })

      cards =
        [cheap_trip, fast_trip, green_trip]
        |> HighlightedRecommendations.build()

      assert Enum.map(cards, & &1.metric) == [:cheapest, :fastest, :greenest]
      assert Enum.find(cards, &match?(%{metric: :cheapest}, &1)).trip.id == cheap_trip.id
      assert Enum.find(cards, &match?(%{metric: :fastest}, &1)).trip.id == fast_trip.id
      assert Enum.find(cards, &match?(%{metric: :greenest}, &1)).trip.id == green_trip.id
    end

    test "returns empty list when there are no trips" do
      assert HighlightedRecommendations.build([]) == []
      assert HighlightedRecommendations.build(nil) == []
    end

    test "allows the same trip to satisfy multiple metrics" do
      hero_trip =
        trip_fixture(%{
          price: "10.00",
          co2_degree: "5.0",
          destination_city: "Vienna",
          arrival_date: Date.add(Date.utc_today(), 2)
        })

      cards = HighlightedRecommendations.build([hero_trip])

      assert Enum.map(cards, & &1.metric) == [:cheapest, :fastest, :greenest]
      assert Enum.all?(cards, fn card -> card.trip.id == hero_trip.id end)
    end

    test "exposes formatted metadata for the cards" do
      trip =
        trip_fixture(%{
          source_city: "Lyon",
          destination_city: "Berlin",
          transportation_mean: "train",
          price: "75.5",
          arrival_date: Date.add(Date.utc_today(), 4),
          co2_degree: "42.3"
        })

      cards = HighlightedRecommendations.build([trip])
      cheapest_card = Enum.find(cards, &match?(%{metric: :cheapest}, &1))

      assert cheapest_card.route_label == "Lyon → Berlin"
      assert cheapest_card.transport_label == "Train"
      assert cheapest_card.stat_value == "€75.50"
    end
  end
end
