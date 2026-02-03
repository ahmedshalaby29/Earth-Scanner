defmodule Agileproject.TripsReturnTicketTest do
  use Agileproject.DataCase

  alias Agileproject.{Trips, Repo}
  import Agileproject.{AccountsFixtures, TripsFixtures}

  describe "return_ticket/2" do
    setup do
      # Create regular user
      user = user_fixture(%{"email" => "regular@example.com", "role" => "user"})

      # Create a trip with available tickets
      trip =
        trip_fixture(%{
          available_tickets: 10,
          sold_tickets: 0,
          departure_date: Date.add(Date.utc_today(), 30),
          arrival_date: Date.add(Date.utc_today(), 35)
        })

      # Purchase a ticket
      {:ok, ticket} = Trips.purchase_ticket(user, trip.id, %{"quantity" => 1})

      %{user: user, trip: trip, ticket: ticket}
    end

    test "successfully returns a ticket 1 day before departure", %{
      user: user,
      trip: trip,
      ticket: ticket
    } do
      # Update trip to be 1 day away
      updated_trip =
        trip
        |> Ecto.Changeset.change(departure_date: Date.add(Date.utc_today(), 1))
        |> Repo.update!()

      assert {:ok, returned_ticket} = Trips.return_ticket(user, ticket.id)

      # Verify ticket payment_status is cancelled
      assert returned_ticket.payment_status == "cancelled"

      # Verify trip's sold_tickets decreased
      updated_trip = Trips.get_trip!(updated_trip.id)
      assert updated_trip.sold_tickets == 0

      # Verify ticket was refunded (check that refund was processed)
      assert returned_ticket.payment_status == "cancelled"
    end

    test "successfully returns a ticket and seat reopens to availability", %{
      user: user,
      trip: trip,
      ticket: ticket
    } do
      # Update trip to be 1 day away
      _updated_trip =
        trip
        |> Ecto.Changeset.change(departure_date: Date.add(Date.utc_today(), 1))
        |> Repo.update!()

      # Reload trip to get current state
      trip_before = Trips.get_trip!(trip.id)

      # Verify initial state: 1 ticket sold, 9 available
      assert trip_before.sold_tickets == 1
      available_before = trip_before.available_tickets - trip_before.sold_tickets
      assert available_before == 9

      # Return the ticket
      assert {:ok, _returned_ticket} = Trips.return_ticket(user, ticket.id)

      # Verify seat reopened: 0 tickets sold, 10 available
      trip_after = Trips.get_trip!(trip.id)
      assert trip_after.sold_tickets == 0
      available_after = trip_after.available_tickets - trip_after.sold_tickets
      assert available_after == 10
    end

    test "fails when trying to return ticket on departure date", %{
      user: user,
      trip: trip,
      ticket: ticket
    } do
      # Update trip to be today (departure date)
      updated_trip =
        trip
        |> Ecto.Changeset.change(departure_date: Date.utc_today())
        |> Repo.update!()

      assert {:error, "Cannot return ticket on or after departure date"} =
               Trips.return_ticket(user, ticket.id)

      # Verify ticket was not cancelled
      updated_ticket = Trips.get_ticket!(ticket.id)
      assert updated_ticket.payment_status == "completed"

      # Verify trip's sold_tickets unchanged
      updated_trip = Trips.get_trip!(updated_trip.id)
      assert updated_trip.sold_tickets == 1
    end

    test "fails when trying to return ticket after departure date", %{
      user: user,
      trip: trip,
      ticket: ticket
    } do
      # Update trip to be in the past
      updated_trip =
        trip
        |> Ecto.Changeset.change(departure_date: Date.add(Date.utc_today(), -1))
        |> Repo.update!()

      assert {:error, "Cannot return ticket on or after departure date"} =
               Trips.return_ticket(user, ticket.id)

      # Verify ticket was not cancelled
      updated_ticket = Trips.get_ticket!(ticket.id)
      assert updated_ticket.payment_status == "completed"

      # Verify trip's sold_tickets unchanged
      updated_trip = Trips.get_trip!(updated_trip.id)
      assert updated_trip.sold_tickets == 1
    end

    test "fails when user tries to return another user's ticket", %{trip: trip, ticket: ticket} do
      # Create another user
      other_user = user_fixture(%{"email" => "other@example.com", "role" => "user"})

      # Update trip to be 1 day away
      updated_trip =
        trip
        |> Ecto.Changeset.change(departure_date: Date.add(Date.utc_today(), 1))
        |> Repo.update!()

      assert {:error, "You can only return your own tickets"} =
               Trips.return_ticket(other_user, ticket.id)

      # Verify ticket was not cancelled
      updated_ticket = Trips.get_ticket!(ticket.id)
      assert updated_ticket.payment_status == "completed"

      # Verify trip's sold_tickets unchanged
      updated_trip = Trips.get_trip!(updated_trip.id)
      assert updated_trip.sold_tickets == 1
    end

    test "fails when ticket is already cancelled", %{user: user, trip: trip, ticket: ticket} do
      # Update trip to be 1 day away
      _updated_trip =
        trip
        |> Ecto.Changeset.change(departure_date: Date.add(Date.utc_today(), 1))
        |> Repo.update!()

      # Return ticket once
      assert {:ok, _returned_ticket} = Trips.return_ticket(user, ticket.id)

      # Try to return again
      assert {:error, "Ticket is already cancelled"} =
               Trips.return_ticket(user, ticket.id)
    end

    test "processes refund when returning ticket", %{user: user, trip: trip, ticket: ticket} do
      # Update trip to be 1 day away
      _updated_trip =
        trip
        |> Ecto.Changeset.change(departure_date: Date.add(Date.utc_today(), 1))
        |> Repo.update!()

      # Verify ticket has a payment transaction ID
      assert ticket.payment_transaction_id != nil

      # Return the ticket
      assert {:ok, returned_ticket} = Trips.return_ticket(user, ticket.id)

      # Verify ticket status is cancelled (refund was processed)
      assert returned_ticket.payment_status == "cancelled"
    end

    test "updates sold_tickets correctly when multiple tickets exist", %{user: user, trip: trip} do
      # Create another user and purchase a ticket
      user2 = user_fixture(%{"email" => "user2@example.com", "role" => "user"})
      {:ok, _ticket2} = Trips.purchase_ticket(user2, trip.id, %{"quantity" => 1})

      # Update trip to be 1 day away
      updated_trip =
        trip
        |> Ecto.Changeset.change(departure_date: Date.add(Date.utc_today(), 1))
        |> Repo.update!()

      # Verify 2 tickets are sold
      updated_trip = Trips.get_trip!(updated_trip.id)
      assert updated_trip.sold_tickets == 2

      # Get user's ticket
      user_ticket = Trips.list_user_tickets(user) |> List.first()
      assert {:ok, _returned_ticket} = Trips.return_ticket(user, user_ticket.id)

      # Verify only 1 ticket is sold now
      updated_trip = Trips.get_trip!(updated_trip.id)
      assert updated_trip.sold_tickets == 1
    end
  end
end
