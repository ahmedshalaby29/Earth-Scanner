defmodule Agileproject.TripsLoyaltyPointsTest do
  use Agileproject.DataCase

  alias Agileproject.{Trips, Accounts}
  import Agileproject.{AccountsFixtures, TripsFixtures}

  describe "award_loyalty_points/2" do
    test "awards 1 point for a completed booking" do
      user = user_fixture()
      admin = admin_fixture()
      today = Date.utc_today()

      trip = trip_fixture(%{
        admin_id: admin.id,
        departure_date: Date.add(today, 10),
        arrival_date: Date.add(today, 12)
      })

      # Purchase ticket
      {:ok, ticket} = Trips.purchase_ticket(user, trip.id, %{"quantity" => 1})

      # Verify ticket has payment_status completed
      assert ticket.payment_status == "completed"

      # Reload user to get updated points (initial 50 -> 51)
      updated_user = Accounts.get_user!(user.id)
      assert updated_user.loyalty_points == 51

      # Reload ticket to check points_awarded flag
      updated_ticket = Trips.get_ticket!(ticket.id)
      assert updated_ticket.points_awarded == true
    end

    test "does not award duplicate points for the same ticket" do
      user = user_fixture()
      admin = admin_fixture()
      today = Date.utc_today()

      trip = trip_fixture(%{
        admin_id: admin.id,
        departure_date: Date.add(today, 10),
        arrival_date: Date.add(today, 12)
      })

      # Purchase ticket
      {:ok, ticket} = Trips.purchase_ticket(user, trip.id, %{"quantity" => 1})

      # Reload ticket to get updated points_awarded status
      updated_ticket = Trips.get_ticket!(ticket.id)

      # Try to award points again
      updated_user = Accounts.get_user!(user.id)
      {:error, reason} = Trips.award_loyalty_points(updated_user, updated_ticket)

      assert reason == "Points cannot be awarded for this ticket"

      # Verify points are still 51
      final_user = Accounts.get_user!(user.id)
      assert final_user.loyalty_points == 51
    end

    test "awards points immediately after booking" do
      user = user_fixture()
      admin = admin_fixture()
      today = Date.utc_today()

      trip = trip_fixture(%{
        admin_id: admin.id,
        departure_date: Date.add(today, 10),
        arrival_date: Date.add(today, 12)
      })

      # Check initial points
      assert user.loyalty_points == 50

      # Purchase ticket
      {:ok, _ticket} = Trips.purchase_ticket(user, trip.id, %{"quantity" => 1})

      # Check points immediately after purchase
      updated_user = Accounts.get_user!(user.id)
      assert updated_user.loyalty_points == 51
    end

    test "points persist across sessions" do
      user = user_fixture()
      admin = admin_fixture()
      today = Date.utc_today()

      trip = trip_fixture(%{
        admin_id: admin.id,
        departure_date: Date.add(today, 10),
        arrival_date: Date.add(today, 12)
      })

      # Purchase ticket
      {:ok, _ticket} = Trips.purchase_ticket(user, trip.id, %{"quantity" => 1})

      # Get user from database (simulating new session)
      reloaded_user = Accounts.get_user!(user.id)
      assert reloaded_user.loyalty_points == 51
    end
  end

  describe "remove_loyalty_points/2" do
    test "removes only awarded point when ticket is returned, not redeemed points" do
      user = user_fixture()
      admin = admin_fixture()
      today = Date.utc_today()

      trip = trip_fixture(%{
        admin_id: admin.id,
        departure_date: Date.add(today, 10),
        arrival_date: Date.add(today, 12)
      })

      # Purchase ticket and get points (initial 50 -> 51)
      {:ok, ticket} = Trips.purchase_ticket(user, trip.id, %{"quantity" => 1})

      # Verify points were awarded
      user_after_purchase = Accounts.get_user!(user.id)
      assert user_after_purchase.loyalty_points == 51

      # Return ticket
      {:ok, _returned_ticket} = Trips.return_ticket(user_after_purchase, ticket.id)

      # Verify only the 1 awarded point is removed (51 -> 50)
      # Redeemed points (if any) remain deducted
      user_after_return = Accounts.get_user!(user.id)
      assert user_after_return.loyalty_points == 50
    end

    test "does not remove points if they were not awarded" do
      user = user_fixture()
      # Manually set user to have some points
      {:ok, user_with_points} = Accounts.update_user_loyalty_points(user, 5)

      admin = admin_fixture()
      today = Date.utc_today()

      trip = trip_fixture(%{
        admin_id: admin.id,
        departure_date: Date.add(today, 10),
        arrival_date: Date.add(today, 12)
      })

      # Create a ticket manually without awarding points
      ticket_attrs = %{
        user_id: user_with_points.id,
        trip_id: trip.id,
        quantity: 1,
        total_price: trip.price,
        payment_status: "completed",
        payment_method: "credit_card",
        payment_transaction_id: "test_123",
        booking_reference: "TEST123",
        purchased_at: DateTime.utc_now(),
        points_awarded: false
      }

      ticket = %Agileproject.Trips.Ticket{}
      |> Agileproject.Trips.Ticket.changeset(ticket_attrs)
      |> Repo.insert!()

      # Try to remove points
      {:ok, result_user, points_removed} = Trips.remove_loyalty_points(user_with_points, ticket)

      # Verify no points were removed
      assert points_removed == 0
      assert result_user.loyalty_points == 5
    end

    test "points do not go below zero when ticket is returned" do
      user = user_fixture()
      admin = admin_fixture()
      today = Date.utc_today()

      trip = trip_fixture(%{
        admin_id: admin.id,
        departure_date: Date.add(today, 10),
        arrival_date: Date.add(today, 12)
      })

      # Purchase ticket
      {:ok, ticket} = Trips.purchase_ticket(user, trip.id, %{"quantity" => 1})

      # Verify points are 51
      user_after_purchase = Accounts.get_user!(user.id)
      assert user_after_purchase.loyalty_points == 51

      # Return ticket
      {:ok, _returned_ticket} = Trips.return_ticket(user_after_purchase, ticket.id)

      # Verify points are 50 (1 point removed, not negative)
      user_after_return = Accounts.get_user!(user.id)
      assert user_after_return.loyalty_points == 50
    end
  end

  describe "get_user_loyalty_points/1" do
    test "returns user's loyalty points" do
      user = user_fixture()
      {:ok, updated_user} = Accounts.update_user_loyalty_points(user, 10)

      points = Trips.get_user_loyalty_points(updated_user)
      assert points == 10
    end

    test "returns 50 for new users" do
      user = user_fixture()
      points = Trips.get_user_loyalty_points(user)
      assert points == 50
    end
  end

  describe "multiple bookings" do
    test "accumulates points from multiple bookings" do
      user = user_fixture()
      admin = admin_fixture()
      today = Date.utc_today()

      # Create three different trips
      trip1 = trip_fixture(%{
        admin_id: admin.id,
        source_city: "Paris",
        destination_city: "London",
        departure_date: Date.add(today, 10),
        arrival_date: Date.add(today, 12)
      })

      trip2 = trip_fixture(%{
        admin_id: admin.id,
        source_city: "Madrid",
        destination_city: "Berlin",
        departure_date: Date.add(today, 15),
        arrival_date: Date.add(today, 17)
      })

      trip3 = trip_fixture(%{
        admin_id: admin.id,
        source_city: "Rome",
        destination_city: "Athens",
        departure_date: Date.add(today, 20),
        arrival_date: Date.add(today, 22)
      })

      # Purchase tickets for all three trips
      {:ok, _ticket1} = Trips.purchase_ticket(user, trip1.id, %{"quantity" => 1})
      user_after_1 = Accounts.get_user!(user.id)
      assert user_after_1.loyalty_points == 51

      {:ok, _ticket2} = Trips.purchase_ticket(user_after_1, trip2.id, %{"quantity" => 1})
      user_after_2 = Accounts.get_user!(user.id)
      assert user_after_2.loyalty_points == 52

      {:ok, _ticket3} = Trips.purchase_ticket(user_after_2, trip3.id, %{"quantity" => 1})
      user_after_3 = Accounts.get_user!(user.id)
      assert user_after_3.loyalty_points == 53
    end
  end
end
