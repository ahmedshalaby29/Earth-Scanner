defmodule AgileprojectWeb.TripLive.LoyaltyPointsIntegrationTest do
  use AgileprojectWeb.ConnCase

  import Agileproject.{AccountsFixtures, TripsFixtures}

  alias Agileproject.{Trips, Accounts}

  describe "Loyalty Points - Purchase Ticket" do
    setup %{conn: conn} do
      user = user_fixture()
      admin = admin_fixture()
      today = Date.utc_today()

      trip = trip_fixture(%{
        admin_id: admin.id,
        source_city: "Paris",
        destination_city: "London",
        departure_date: Date.add(today, 10),
        arrival_date: Date.add(today, 12),
        available_tickets: 50,
        sold_tickets: 0
      })

      conn = log_in_user(conn, user)

      %{conn: conn, user: user, trip: trip}
    end

    test "user earns 1 point after purchasing a ticket", %{user: user, trip: trip} do
      # Check initial points (new users start with 50)
      assert user.loyalty_points == 50

      # Purchase ticket
      {:ok, ticket} = Trips.purchase_ticket(user, trip.id, %{"quantity" => 1})

      # Verify ticket is completed and points awarded
      assert ticket.payment_status == "completed"

      # Check points after purchase
      updated_user = Accounts.get_user!(user.id)
      assert updated_user.loyalty_points == 51

      # Verify ticket has points_awarded flag set
      updated_ticket = Trips.get_ticket!(ticket.id)
      assert updated_ticket.points_awarded == true
    end

    test "points are updated immediately after booking", %{user: user, trip: trip} do
      # Purchase ticket
      {:ok, _ticket} = Trips.purchase_ticket(user, trip.id, %{"quantity" => 1})

      # Immediately check points
      updated_user = Accounts.get_user!(user.id)
      assert updated_user.loyalty_points == 51
    end

    test "points persist across database queries", %{user: user, trip: trip} do
      # Purchase ticket
      {:ok, _ticket} = Trips.purchase_ticket(user, trip.id, %{"quantity" => 1})

      # Query user multiple times
      user1 = Accounts.get_user!(user.id)
      assert user1.loyalty_points == 51

      user2 = Accounts.get_user!(user.id)
      assert user2.loyalty_points == 51

      user3 = Accounts.get_user!(user.id)
      assert user3.loyalty_points == 51
    end
  end

  describe "Loyalty Points - Multiple Bookings" do
    setup %{conn: conn} do
      user = user_fixture()
      admin = admin_fixture()
      today = Date.utc_today()

      conn = log_in_user(conn, user)

      %{conn: conn, user: user, admin: admin, today: today}
    end

    test "user accumulates points from multiple bookings", %{user: user, admin: admin, today: today} do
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

      # Purchase first ticket
      {:ok, _ticket1} = Trips.purchase_ticket(user, trip1.id, %{"quantity" => 1})
      user_after_1 = Accounts.get_user!(user.id)
      assert user_after_1.loyalty_points == 51

      # Purchase second ticket
      {:ok, _ticket2} = Trips.purchase_ticket(user_after_1, trip2.id, %{"quantity" => 1})
      user_after_2 = Accounts.get_user!(user.id)
      assert user_after_2.loyalty_points == 52

      # Purchase third ticket
      {:ok, _ticket3} = Trips.purchase_ticket(user_after_2, trip3.id, %{"quantity" => 1})
      user_after_3 = Accounts.get_user!(user.id)
      assert user_after_3.loyalty_points == 53
    end
  end

  describe "Loyalty Points - Return Ticket" do
    setup %{conn: conn} do
      user = user_fixture()
      admin = admin_fixture()
      today = Date.utc_today()

      trip = trip_fixture(%{
        admin_id: admin.id,
        source_city: "Paris",
        destination_city: "London",
        departure_date: Date.add(today, 10),
        arrival_date: Date.add(today, 12),
        available_tickets: 50,
        sold_tickets: 0
      })

      conn = log_in_user(conn, user)

      %{conn: conn, user: user, trip: trip}
    end

    test "removes only awarded point when ticket is returned", %{user: user, trip: trip} do
      # Purchase ticket
      {:ok, ticket} = Trips.purchase_ticket(user, trip.id, %{"quantity" => 1})

      # Verify points were awarded (50 -> 51)
      user_after_purchase = Accounts.get_user!(user.id)
      assert user_after_purchase.loyalty_points == 51

      # Return ticket
      {:ok, _returned_ticket} = Trips.return_ticket(user_after_purchase, ticket.id)

      # Verify only the 1 awarded point is removed (51 -> 50)
      # Redeemed points (if any) remain deducted
      user_after_return = Accounts.get_user!(user.id)
      assert user_after_return.loyalty_points == 50
    end

    test "ticket has points_awarded flag unset after return", %{user: user, trip: trip} do
      # Purchase ticket
      {:ok, ticket} = Trips.purchase_ticket(user, trip.id, %{"quantity" => 1})

      # Verify points_awarded is true
      ticket_after_purchase = Trips.get_ticket!(ticket.id)
      assert ticket_after_purchase.points_awarded == true

      # Return ticket
      user_after_purchase = Accounts.get_user!(user.id)
      {:ok, _returned_ticket} = Trips.return_ticket(user_after_purchase, ticket.id)

      # Reload ticket from database to get updated flag
      ticket_after_return = Trips.get_ticket!(ticket.id)

      # Verify points_awarded is false (since we remove the awarded point on return)
      assert ticket_after_return.points_awarded == false
    end
  end

  describe "Loyalty Points - No Duplicate Points" do
    setup %{conn: conn} do
      user = user_fixture()
      admin = admin_fixture()
      today = Date.utc_today()

      trip = trip_fixture(%{
        admin_id: admin.id,
        source_city: "Paris",
        destination_city: "London",
        departure_date: Date.add(today, 10),
        arrival_date: Date.add(today, 12),
        available_tickets: 50,
        sold_tickets: 0
      })

      conn = log_in_user(conn, user)

      %{conn: conn, user: user, trip: trip}
    end

    test "system prevents duplicate points for the same booking", %{user: user, trip: trip} do
      # Purchase ticket
      {:ok, ticket} = Trips.purchase_ticket(user, trip.id, %{"quantity" => 1})

      # Reload user and ticket
      updated_user = Accounts.get_user!(user.id)
      updated_ticket = Trips.get_ticket!(ticket.id)

      # Try to award points again manually
      {:error, reason} = Trips.award_loyalty_points(updated_user, updated_ticket)

      assert reason == "Points cannot be awarded for this ticket"

      # Verify points are still 51
      final_user = Accounts.get_user!(user.id)
      assert final_user.loyalty_points == 51
    end
  end

  describe "Loyalty Points - New Users" do
    test "new users start with 50 points", %{conn: _conn} do
      user = user_fixture()

      # Check initial points
      assert user.loyalty_points == 50

      # Verify in database
      db_user = Accounts.get_user!(user.id)
      assert db_user.loyalty_points == 50
    end
  end
end
