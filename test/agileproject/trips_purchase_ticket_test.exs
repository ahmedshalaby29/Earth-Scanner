defmodule Agileproject.TripsPurchaseTicketTest do
  use Agileproject.DataCase

  alias Agileproject.Trips
  import Agileproject.{AccountsFixtures, TripsFixtures}

  describe "purchase_ticket/3" do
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

      %{user: user, trip: trip}
    end

    test "successfully purchases a ticket", %{user: user, trip: trip} do
      attrs = %{"quantity" => 1}

      assert {:ok, ticket} = Trips.purchase_ticket(user, trip.id, attrs)

      # Verify ticket attributes
      assert ticket.user_id == user.id
      assert ticket.trip_id == trip.id
      assert ticket.quantity == 1
      assert Decimal.equal?(ticket.total_price, trip.price)
      assert ticket.payment_status == "completed"
      assert ticket.payment_method == "credit_card"
      assert ticket.booking_reference != nil
      # Booking reference is hex-encoded and starts with "424B2D" which is "BK-" in hex
      assert String.starts_with?(ticket.booking_reference, "424B2D")
      assert ticket.payment_transaction_id != nil

      # Transaction ID is also hex-encoded and starts with "54584E2D4D4F434B2D" which is "TXN-MOCK-" in hex
      assert String.starts_with?(ticket.payment_transaction_id, "54584E2D4D4F434B2D")

      # Verify trip's sold_tickets was updated
      updated_trip = Trips.get_trip!(trip.id)
      assert updated_trip.sold_tickets == 1
    end

    test "fails when no tickets are available", %{user: user} do
      # Create a trip with no available tickets
      sold_out_trip =
        trip_fixture(%{
          available_tickets: 10,
          sold_tickets: 10,
          departure_date: Date.add(Date.utc_today(), 30),
          arrival_date: Date.add(Date.utc_today(), 35)
        })

      attrs = %{"quantity" => 1}

      assert {:error, "No tickets available"} =
               Trips.purchase_ticket(user, sold_out_trip.id, attrs)
    end

    test "fails when requesting more tickets than available", %{user: user} do
      # Create a trip with only 2 tickets available
      limited_trip =
        trip_fixture(%{
          available_tickets: 10,
          sold_tickets: 8,
          departure_date: Date.add(Date.utc_today(), 30),
          arrival_date: Date.add(Date.utc_today(), 35)
        })

      attrs = %{"quantity" => 5}

      assert {:error, "Not enough tickets available"} =
               Trips.purchase_ticket(user, limited_trip.id, attrs)
    end

    test "fails when trip has already departed", %{user: user} do
      # Create a trip in the past
      past_trip =
        trip_fixture(%{
          departure_date: Date.add(Date.utc_today(), -10),
          arrival_date: Date.add(Date.utc_today(), -8),
          available_tickets: 10,
          sold_tickets: 0
        })

      attrs = %{"quantity" => 1}

      assert {:error, "Cannot purchase tickets for past trips"} =
               Trips.purchase_ticket(user, past_trip.id, attrs)
    end

    test "fails with invalid quantity", %{user: user, trip: trip} do
      attrs = %{"quantity" => 0}

      assert {:error, "Invalid quantity"} = Trips.purchase_ticket(user, trip.id, attrs)
    end

    test "updates sold_tickets correctly for multiple purchases", %{user: user, trip: trip} do
      # First purchase
      Trips.purchase_ticket(user, trip.id, %{"quantity" => 1})

      # Create another user for second purchase
      user2 = user_fixture(%{"email" => "user2@example.com", "role" => "user"})

      # Second purchase
      Trips.purchase_ticket(user2, trip.id, %{"quantity" => 1})

      # Verify trip's sold_tickets
      updated_trip = Trips.get_trip!(trip.id)
      assert updated_trip.sold_tickets == 2
    end

    test "creates unique booking references for each purchase", %{user: user, trip: trip} do
      # First purchase
      {:ok, ticket1} = Trips.purchase_ticket(user, trip.id, %{"quantity" => 1})

      # Create another user for second purchase
      user2 = user_fixture(%{"email" => "user2@example.com", "role" => "user"})

      # Second purchase
      {:ok, ticket2} = Trips.purchase_ticket(user2, trip.id, %{"quantity" => 1})

      # Verify booking references are different
      assert ticket1.booking_reference != ticket2.booking_reference
    end

    test "prevents user from purchasing multiple tickets for same trip", %{user: user, trip: trip} do
      # First purchase should succeed
      assert {:ok, _ticket} = Trips.purchase_ticket(user, trip.id, %{"quantity" => 1})

      # Second purchase should fail
      assert {:error, "You already have a ticket for this trip"} =
               Trips.purchase_ticket(user, trip.id, %{"quantity" => 1})
    end
  end
end
