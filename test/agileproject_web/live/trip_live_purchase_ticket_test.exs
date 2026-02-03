defmodule AgileprojectWeb.TripLive.PurchaseTicketTest do
  use AgileprojectWeb.ConnCase

  import Phoenix.LiveViewTest
  import Agileproject.{AccountsFixtures, TripsFixtures}

  alias Agileproject.Trips

  describe "Purchase Ticket (Regular User)" do
    setup %{conn: conn} do
      # Create regular user
      user = user_fixture(%{"email" => "user@example.com", "role" => "user"})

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

      conn = log_in_user(conn, user)

      %{conn: conn, user: user, trip: trip}
    end

    test "displays purchase button for future trips with available tickets", %{
      conn: conn,
      trip: trip
    } do
      {:ok, _view, html} = live(conn, ~p"/trips/#{trip.id}")

      assert html =~ "Purchase Ticket"
      assert html =~ "purchase-ticket-button"
    end

    test "can purchase a ticket successfully", %{conn: conn, trip: trip} do
      {:ok, view, _html} = live(conn, ~p"/trips/#{trip.id}")

      # Click purchase button
      html = view |> element("#purchase-ticket-button") |> render_click()

      # Should show success message with booking reference
      assert html =~ "Ticket purchased successfully"
      assert html =~ "Booking reference:"
      # Hex-encoded "BK-"
      assert html =~ "424B2D"

      # Should update available tickets count
      assert html =~ "Available Seats:</strong> 9 / 10"
    end

    test "shows sold out badge when no tickets available", %{conn: conn} do
      # Create a sold-out trip
      sold_out_trip =
        trip_fixture(%{
          available_tickets: 10,
          sold_tickets: 10,
          departure_date: Date.add(Date.utc_today(), 30),
          arrival_date: Date.add(Date.utc_today(), 35)
        })

      {:ok, _view, html} = live(conn, ~p"/trips/#{sold_out_trip.id}")

      assert html =~ "Sold Out"
      refute html =~ "Purchase Ticket"
    end

    test "does not show purchase button for past trips", %{conn: conn} do
      # Create a past trip
      past_trip =
        trip_fixture(%{
          available_tickets: 10,
          sold_tickets: 0,
          departure_date: Date.add(Date.utc_today(), -10),
          arrival_date: Date.add(Date.utc_today(), -8)
        })

      {:ok, _view, html} = live(conn, ~p"/trips/#{past_trip.id}")

      refute html =~ "Purchase Ticket"
    end

    test "updates available tickets after purchase", %{conn: conn, trip: trip} do
      {:ok, view, _html} = live(conn, ~p"/trips/#{trip.id}")

      # Initial state
      assert render(view) =~ "Available Seats:</strong> 10 / 10"

      # Purchase first ticket
      view |> element("#purchase-ticket-button") |> render_click()
      assert render(view) =~ "Available Seats:</strong> 9 / 10"

      # Should now show "already purchased" badge instead of button
      assert render(view) =~ "You already have a ticket for this trip"
      refute render(view) =~ "purchase-ticket-button"
    end

    test "shows sold out badge after last ticket is purchased", %{conn: conn} do
      # Create a trip with only 1 ticket
      last_ticket_trip =
        trip_fixture(%{
          available_tickets: 1,
          sold_tickets: 0,
          departure_date: Date.add(Date.utc_today(), 30),
          arrival_date: Date.add(Date.utc_today(), 35)
        })

      {:ok, view, _html} = live(conn, ~p"/trips/#{last_ticket_trip.id}")

      # Purchase the last ticket
      html = view |> element("#purchase-ticket-button") |> render_click()

      # After purchase, trip is sold out, so should show "Sold Out" badge
      assert html =~ "Ticket purchased successfully"
      assert html =~ "Sold Out"
      refute html =~ "purchase-ticket-button"
      # When trip is sold out, we show "Sold Out" instead of "You already have a ticket"
      refute html =~ "You already have a ticket for this trip"
    end

    test "shows already purchased badge when user has ticket", %{
      conn: conn,
      trip: trip,
      user: user
    } do
      # First, purchase a ticket directly
      {:ok, _ticket} = Trips.purchase_ticket(user, trip.id, %{"quantity" => 1})

      # Now visit the page
      {:ok, view, html} = live(conn, ~p"/trips/#{trip.id}")

      # Should show already purchased badge
      assert html =~ "You already have a ticket for this trip"
      assert view |> has_element?("#already-purchased-badge")
      refute view |> has_element?("#purchase-ticket-button")
    end
  end

  describe "Purchase Ticket (Admin User)" do
    setup %{conn: conn} do
      # Create admin user
      admin = admin_fixture(%{"email" => "admin@example.com"})

      # Create a trip owned by this admin
      trip =
        trip_fixture(%{
          admin_id: admin.id,
          available_tickets: 10,
          sold_tickets: 0,
          departure_date: Date.add(Date.utc_today(), 30),
          arrival_date: Date.add(Date.utc_today(), 35)
        })

      conn = log_in_user(conn, admin)

      %{conn: conn, admin: admin, trip: trip}
    end

    test "does not show purchase button to admin users", %{conn: conn, trip: trip} do
      {:ok, view, html} = live(conn, ~p"/trips/#{trip.id}")

      # Check that there is no purchase ticket button with id
      assert view |> has_element?("#purchase-ticket-button") == false

      # Should show edit button instead (they're the creator and trip is in future)
      assert html =~ "Edit"
    end
  end
end
