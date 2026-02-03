defmodule Agileproject.TripsPointsRedemptionTest do
  use Agileproject.DataCase

  alias Agileproject.Trips
  import Agileproject.{AccountsFixtures, TripsFixtures}

  describe "purchase_ticket/3 with points redemption" do
    setup do
      # Create regular user with loyalty points
      user = user_fixture(%{"email" => "points@example.com", "role" => "user"})
      {:ok, user_with_points} = Agileproject.Accounts.update_user_loyalty_points(user, 50)

      # Create a trip with available tickets
      trip =
        trip_fixture(%{
          available_tickets: 10,
          sold_tickets: 0,
          departure_date: Date.add(Date.utc_today(), 30),
          arrival_date: Date.add(Date.utc_today(), 35),
          price: Decimal.new("100.00")
        })

      %{user: user_with_points, trip: trip}
    end

    test "successfully purchases ticket with points redemption", %{user: user, trip: trip} do
      attrs = %{"quantity" => 1, "points_to_redeem" => 10}

      assert {:ok, ticket} = Trips.purchase_ticket(user, trip.id, attrs)

      # Verify ticket has discounted price (100 - 10 = 90)
      expected_price = Decimal.sub(trip.price, Decimal.new("10.00"))
      assert Decimal.equal?(ticket.total_price, expected_price)

      # Verify points were deducted (only after successful confirmation)
      # Note: 1 point is awarded for the booking, so final = 50 - 10 + 1 = 41
      updated_user = Agileproject.Accounts.get_user!(user.id)
      assert updated_user.loyalty_points == 41  # 50 - 10 + 1 = 41
    end

    test "fails when redeeming more points than available", %{user: user, trip: trip} do
      attrs = %{"quantity" => 1, "points_to_redeem" => 100}

      assert {:error, "Cannot redeem more points than available"} =
               Trips.purchase_ticket(user, trip.id, attrs)

      # Verify points were not deducted
      updated_user = Agileproject.Accounts.get_user!(user.id)
      assert updated_user.loyalty_points == 50
    end

    test "fails when redeeming more points than ticket price", %{user: user, trip: trip} do
      # Trip price is 100, user has 50 points, but tries to redeem 150
      attrs = %{"quantity" => 1, "points_to_redeem" => 150}

      assert {:error, "Cannot redeem more points than available"} =
               Trips.purchase_ticket(user, trip.id, attrs)
    end

    test "allows redeeming all available points", %{user: user, trip: trip} do
      attrs = %{"quantity" => 1, "points_to_redeem" => 50}

      assert {:ok, ticket} = Trips.purchase_ticket(user, trip.id, attrs)

      # Verify ticket has discounted price (100 - 50 = 50)
      expected_price = Decimal.sub(trip.price, Decimal.new("50.00"))
      assert Decimal.equal?(ticket.total_price, expected_price)

      # Verify all points were deducted (1 point is awarded for the booking)
      updated_user = Agileproject.Accounts.get_user!(user.id)
      assert updated_user.loyalty_points == 1  # 50 - 50 + 1 = 1
    end

    test "applies 1 point = €1 discount correctly", %{user: user, trip: trip} do
      attrs = %{"quantity" => 1, "points_to_redeem" => 25}

      assert {:ok, ticket} = Trips.purchase_ticket(user, trip.id, attrs)

      # Verify discount: 25 points = €25 discount
      expected_price = Decimal.sub(trip.price, Decimal.new("25.00"))
      assert Decimal.equal?(ticket.total_price, expected_price)
    end

    test "does not deduct points if purchase fails", %{user: user} do
      # Create a sold out trip
      sold_out_trip =
        trip_fixture(%{
          available_tickets: 10,
          sold_tickets: 10,
          departure_date: Date.add(Date.utc_today(), 30),
          arrival_date: Date.add(Date.utc_today(), 35),
          price: Decimal.new("100.00")
        })

      attrs = %{"quantity" => 1, "points_to_redeem" => 10}

      assert {:error, _reason} = Trips.purchase_ticket(user, sold_out_trip.id, attrs)

      # Verify points were not deducted
      updated_user = Agileproject.Accounts.get_user!(user.id)
      assert updated_user.loyalty_points == 50
    end

    test "allows purchase without points redemption", %{user: user, trip: trip} do
      attrs = %{"quantity" => 1}

      assert {:ok, ticket} = Trips.purchase_ticket(user, trip.id, attrs)

      # Verify full price is charged
      assert Decimal.equal?(ticket.total_price, trip.price)

      # Verify points were not deducted (1 point is awarded for the booking)
      updated_user = Agileproject.Accounts.get_user!(user.id)
      assert updated_user.loyalty_points == 51  # 50 + 1 = 51
    end

    test "handles zero points redemption", %{user: user, trip: trip} do
      attrs = %{"quantity" => 1, "points_to_redeem" => 0}

      assert {:ok, ticket} = Trips.purchase_ticket(user, trip.id, attrs)

      # Verify full price is charged
      assert Decimal.equal?(ticket.total_price, trip.price)

      # Verify points were not deducted (1 point is awarded for the booking)
      updated_user = Agileproject.Accounts.get_user!(user.id)
      assert updated_user.loyalty_points == 51  # 50 + 1 = 51
    end

    test "points are deducted only after successful booking confirmation", %{user: user, trip: trip} do
      # First verify initial points
      assert user.loyalty_points == 50

      attrs = %{"quantity" => 1, "points_to_redeem" => 20}

      # Purchase should succeed
      assert {:ok, ticket} = Trips.purchase_ticket(user, trip.id, attrs)

      # Verify points were deducted after successful purchase (1 point is awarded for the booking)
      updated_user = Agileproject.Accounts.get_user!(user.id)
      assert updated_user.loyalty_points == 31  # 50 - 20 + 1 = 31

      # Verify ticket was created with correct price
      expected_price = Decimal.sub(trip.price, Decimal.new("20.00"))
      assert Decimal.equal?(ticket.total_price, expected_price)
    end

    test "does not restore redeemed points when ticket is returned", %{user: user, trip: trip} do
      # Purchase ticket with 20 points redeemed
      attrs = %{"quantity" => 1, "points_to_redeem" => 20}
      {:ok, ticket} = Trips.purchase_ticket(user, trip.id, attrs)

      # Verify points after purchase: 50 - 20 + 1 = 31
      user_after_purchase = Agileproject.Accounts.get_user!(user.id)
      assert user_after_purchase.loyalty_points == 31

      # Return ticket
      {:ok, _returned_ticket} = Trips.return_ticket(user_after_purchase, ticket.id)

      # Verify only the 1 awarded point is removed (31 - 1 = 30)
      # Redeemed points (20) are NOT restored
      user_after_return = Agileproject.Accounts.get_user!(user.id)
      assert user_after_return.loyalty_points == 30  # 50 - 20 = 30 (no +1, then -1)
    end
  end
end
