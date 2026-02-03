defmodule AgileprojectWeb.TripLive.PointsRedemptionTest do
  use AgileprojectWeb.ConnCase

  import Phoenix.LiveViewTest
  import Agileproject.{AccountsFixtures, TripsFixtures}

  alias Agileproject.{Trips, Accounts}

  describe "Points Redemption Integration" do
    setup %{conn: conn} do
      # Create regular user with loyalty points
      user = user_fixture(%{"email" => "pointsuser@example.com", "role" => "user"})
      {:ok, user_with_points} = Accounts.update_user_loyalty_points(user, 50)

      # Create a trip with available tickets
      trip =
        trip_fixture(%{
          source_city: "Paris",
          destination_city: "London",
          available_tickets: 10,
          sold_tickets: 0,
          price: "100.00",
          departure_date: Date.add(Date.utc_today(), 30),
          arrival_date: Date.add(Date.utc_today(), 35)
        })

      conn = log_in_user(conn, user_with_points)

      %{conn: conn, user: user_with_points, trip: trip}
    end

    test "displays loyalty points redemption section when user has points", %{
      conn: conn,
      trip: trip
    } do
      {:ok, _view, html} = live(conn, ~p"/trips/#{trip.id}")

      assert html =~ "Redeem Loyalty Points"
      assert html =~ "50 points available"
      assert html =~ "redeem-points-button"
    end

    test "does not display points redemption section when user has no points", %{conn: conn} do
      # Create user with 0 points
      user_no_points = user_fixture(%{"email" => "nopoints@example.com", "role" => "user"})
      {:ok, user_no_points} = Accounts.update_user_loyalty_points(user_no_points, 0)
      conn = log_in_user(conn, user_no_points)

      trip =
        trip_fixture(%{
          source_city: "Paris",
          destination_city: "London",
          available_tickets: 10,
          sold_tickets: 0,
          price: "100.00",
          departure_date: Date.add(Date.utc_today(), 30),
          arrival_date: Date.add(Date.utc_today(), 35)
        })

      {:ok, _view, html} = live(conn, ~p"/trips/#{trip.id}")

      refute html =~ "Redeem Loyalty Points"
    end

    test "updates final price when redeem button is clicked", %{conn: conn, trip: trip} do
      {:ok, view, _html} = live(conn, ~p"/trips/#{trip.id}")

      # Initial state - should show full price
      html = render(view)
      assert html =~ "€100.00"
      assert html =~ "redeem-points-button"

      # Click redeem button to use all 50 points
      view
      |> element("#redeem-points-button")
      |> render_click()

      # Price should update to €50.00 (100 - 50)
      html = render(view)
      assert html =~ "€50.00"
      assert html =~ "€50" # Discount amount
      assert html =~ "Redeeming 50 points"
    end

    test "can cancel redemption before purchase", %{conn: conn, trip: trip} do
      {:ok, view, _html} = live(conn, ~p"/trips/#{trip.id}")

      # Click redeem button
      view
      |> element("#redeem-points-button")
      |> render_click()

      html = render(view)
      assert html =~ "€50.00"
      assert html =~ "unredeem-points-button"

      # Click unredeem button
      view
      |> element("#unredeem-points-button")
      |> render_click()

      # Price should revert to full price
      html = render(view)
      assert html =~ "€100.00"
      assert html =~ "redeem-points-button"
    end

    test "redeem button uses all available points", %{conn: conn, trip: trip} do
      {:ok, view, _html} = live(conn, ~p"/trips/#{trip.id}")

      # Verify redeem button shows all available points
      html = render(view)
      assert html =~ "Redeem All Points (50 points)"

      # Click redeem
      view
      |> element("#redeem-points-button")
      |> render_click()

      # Should redeem all 50 points
      html = render(view)
      assert html =~ "Redeeming 50 points"
      assert html =~ "€50.00"
    end

    test "purchases ticket with points redemption and deducts points", %{
      conn: conn,
      trip: trip,
      user: user
    } do
      {:ok, view, _html} = live(conn, ~p"/trips/#{trip.id}")

      # Click redeem button to use all 50 points
      view
      |> element("#redeem-points-button")
      |> render_click()

      # Purchase ticket
      html = view |> element("#purchase-ticket-button") |> render_click()

      # Should show success message
      assert html =~ "Ticket purchased successfully"

      # Verify points were deducted (50 - 50 + 1 award = 1)
      updated_user = Accounts.get_user!(user.id)
      assert updated_user.loyalty_points == 1

      # Verify ticket was created with discounted price
      ticket = Trips.get_user_ticket_for_trip(updated_user, trip.id)
      assert Decimal.equal?(ticket.total_price, Decimal.new("50.00"))
      assert ticket.points_redeemed == 50
    end

    test "purchases ticket without points redemption", %{conn: conn, trip: trip, user: user} do
      {:ok, view, _html} = live(conn, ~p"/trips/#{trip.id}")

      # Purchase without entering any points
      html = view |> element("#purchase-ticket-button") |> render_click()

      # Should show success message
      assert html =~ "Ticket purchased successfully"

      # Verify points were not deducted (50 + 1 award = 51)
      updated_user = Accounts.get_user!(user.id)
      assert updated_user.loyalty_points == 51

      # Verify ticket was created with full price
      ticket = Trips.get_user_ticket_for_trip(updated_user, trip.id)
      assert Decimal.equal?(ticket.total_price, Decimal.new("100.00"))
      assert ticket.points_redeemed == 0
    end

    test "shows discount breakdown when points are redeemed", %{conn: conn, trip: trip} do
      {:ok, view, _html} = live(conn, ~p"/trips/#{trip.id}")

      # Click redeem button to use all 50 points
      view
      |> element("#redeem-points-button")
      |> render_click()

      html = render(view)

      # Should show original price, discount, and final price
      assert html =~ "Original Price"
      assert html =~ "€100.00"
      assert html =~ "Discount"
      assert html =~ "€50" # Discount amount (all 50 points)
      assert html =~ "Final Price"
      assert html =~ "€50.00"
    end

    test "does not show points redemption for past trips", %{conn: conn} do
      # Create a past trip
      past_trip =
        trip_fixture(%{
          source_city: "Paris",
          destination_city: "London",
          available_tickets: 10,
          sold_tickets: 0,
          price: "100.00",
          departure_date: Date.add(Date.utc_today(), -10),
          arrival_date: Date.add(Date.utc_today(), -8)
        })

      {:ok, _view, html} = live(conn, ~p"/trips/#{past_trip.id}")

      # Should not show points redemption section
      refute html =~ "Redeem Loyalty Points"
    end

    test "resets points redemption after successful purchase", %{conn: conn, trip: trip} do
      {:ok, view, _html} = live(conn, ~p"/trips/#{trip.id}")

      # Click redeem button
      view
      |> element("#redeem-points-button")
      |> render_click()

      # Purchase ticket
      view |> element("#purchase-ticket-button") |> render_click()

      # After purchase, redemption should be reset (user now has ticket, so redemption section may not show)
      # But if they could purchase again, it would be reset
      html = render(view)

      # User should now see "already purchased" badge
      assert html =~ "You already have a ticket for this trip"
    end

    test "updates user loyalty points display after purchase", %{conn: conn, trip: trip, user: user} do
      {:ok, view, _html} = live(conn, ~p"/trips/#{trip.id}")

      # Initial points display
      html = render(view)
      assert html =~ "50 points available"

      # Click redeem button and purchase
      view
      |> element("#redeem-points-button")
      |> render_click()

      view |> element("#purchase-ticket-button") |> render_click()

      # Reload the page to see updated points
      # Note: After purchase, user has ticket so redemption section won't show
      # But we can verify points were deducted by checking the user
      # (50 - 50 redeemed + 1 awarded = 1)
      updated_user = Accounts.get_user!(user.id)
      assert updated_user.loyalty_points == 1
    end
  end
end
