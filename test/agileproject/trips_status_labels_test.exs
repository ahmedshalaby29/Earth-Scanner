defmodule Agileproject.TripsStatusLabelsTest do
  use Agileproject.DataCase

  alias Agileproject.{Trips, Repo}
  import Agileproject.{AccountsFixtures, TripsFixtures}
  import Ecto.Changeset

  describe "trip status determination" do
    setup do
      user = user_fixture(%{"email" => "user@example.com", "role" => "user"})

      trip =
        trip_fixture(%{
          available_tickets: 10,
          sold_tickets: 0,
          departure_date: Date.add(Date.utc_today(), 30),
          arrival_date: Date.add(Date.utc_today(), 35)
        })

      %{user: user, trip: trip}
    end

    test "trip is sold-out when all tickets are sold", %{trip: trip} do
      # Update trip to be sold out
      updated_trip =
        trip
        |> Ecto.Changeset.change(sold_tickets: trip.available_tickets)
        |> Repo.update!()

      available = updated_trip.available_tickets - updated_trip.sold_tickets
      assert available == 0
      assert Trips.trip_sold_out?(updated_trip)
    end

    test "trip is not sold-out when tickets are available", %{trip: trip} do
      available = trip.available_tickets - trip.sold_tickets
      assert available > 0
      refute Trips.trip_sold_out?(trip)
    end

    test "user has purchased ticket for trip", %{user: user, trip: trip} do
      # Purchase a ticket
      {:ok, _ticket} = Trips.purchase_ticket(user, trip.id, %{"quantity" => 1})

      assert Trips.user_has_ticket?(user, trip.id)
    end

    test "user has not purchased ticket for trip", %{user: user, trip: trip} do
      refute Trips.user_has_ticket?(user, trip.id)
    end

    test "trip status is purchased when user has ticket", %{user: user, trip: trip} do
      # Purchase a ticket
      {:ok, _ticket} = Trips.purchase_ticket(user, trip.id, %{"quantity" => 1})

      assert Trips.trip_purchased_by_user?(user, trip.id)
    end

    test "trip status is not purchased when user has no ticket", %{user: user, trip: trip} do
      refute Trips.trip_purchased_by_user?(user, trip.id)
    end

    test "trip status is not purchased after ticket is returned", %{user: user, trip: trip} do
      {:ok, ticket} = Trips.purchase_ticket(user, trip.id, %{"quantity" => 1})

      assert Trips.trip_purchased_by_user?(user, trip.id)

      {:ok, _returned_ticket} = Trips.return_ticket(user, ticket.id)

      refute Trips.trip_purchased_by_user?(user, trip.id)
    end

    test "get_user_ticket_for_trip returns active ticket when cancelled tickets exist", %{
      user: user,
      trip: trip
    } do
      {:ok, ticket1} = Trips.purchase_ticket(user, trip.id, %{"quantity" => 1})
      {:ok, _} = Trips.return_ticket(user, ticket1.id)

      {:ok, ticket2} = Trips.purchase_ticket(user, trip.id, %{"quantity" => 1})

      fetched_ticket = Trips.get_user_ticket_for_trip(user, trip.id)

      assert fetched_ticket.id == ticket2.id
      assert fetched_ticket.payment_status == "completed"
    end

    test "trip can be both purchased and sold-out", %{user: user, trip: trip} do
      # Purchase a ticket
      {:ok, _ticket} = Trips.purchase_ticket(user, trip.id, %{"quantity" => 1})

      # Make trip sold out
      updated_trip =
        trip
        |> Ecto.Changeset.change(sold_tickets: trip.available_tickets)
        |> Repo.update!()

      assert Trips.trip_purchased_by_user?(user, updated_trip.id)
      assert Trips.trip_sold_out?(updated_trip)
    end
  end
end
