defmodule AgileprojectWeb.TripLive.ReturnTicketTest do
  use AgileprojectWeb.ConnCase

  import Phoenix.LiveViewTest
  import Agileproject.{AccountsFixtures, TripsFixtures}

  alias Agileproject.{Trips, Repo}

  describe "Return Ticket (Regular User)" do
    setup %{conn: conn} do
      # Create regular user
      user = user_fixture(%{"email" => "user@example.com", "role" => "user"})

      # Create a trip with available tickets, 1 day before departure
      trip =
        trip_fixture(%{
          source_city: "Paris",
          destination_city: "London",
          available_tickets: 10,
          sold_tickets: 0,
          price: "100.00",
          departure_date: Date.add(Date.utc_today(), 1),
          arrival_date: Date.add(Date.utc_today(), 2)
        })

      # Purchase a ticket
      {:ok, ticket} = Trips.purchase_ticket(user, trip.id, %{"quantity" => 1})

      conn = log_in_user(conn, user)

      %{conn: conn, user: user, trip: trip, ticket: ticket}
    end

    test "displays return button when user has ticket and trip hasn't departed", %{
      conn: conn,
      trip: trip
    } do
      {:ok, view, html} = live(conn, ~p"/trips/#{trip.id}")

      assert html =~ "Return Ticket"
      assert view |> has_element?("#return-ticket-button")
    end

    test "can return a ticket successfully", %{conn: conn, trip: trip} do
      {:ok, view, _html} = live(conn, ~p"/trips/#{trip.id}")

      # Click return button
      html = view |> element("#return-ticket-button") |> render_click()

      # Should show success message
      assert html =~ "Ticket returned successfully"
      assert html =~ "Refund issued"

      # Should update available tickets count
      assert html =~ "Available Seats:</strong> 10 / 10"
    end

    test "return button disappears after returning ticket", %{conn: conn, trip: trip} do
      {:ok, view, _html} = live(conn, ~p"/trips/#{trip.id}")

      # Verify return button exists
      assert view |> has_element?("#return-ticket-button")

      # Return the ticket
      view |> element("#return-ticket-button") |> render_click()

      # Return button should be gone
      refute view |> has_element?("#return-ticket-button")
    end

    test "does not show return button for trip on departure date", %{conn: conn, user: user} do
      # Create a trip departing tomorrow first, purchase ticket, then update to today
      trip_tomorrow =
        trip_fixture(%{
          available_tickets: 10,
          sold_tickets: 0,
          departure_date: Date.add(Date.utc_today(), 1),
          arrival_date: Date.add(Date.utc_today(), 2)
        })

      # Purchase a ticket
      {:ok, _ticket} = Trips.purchase_ticket(user, trip_tomorrow.id, %{"quantity" => 1})

      # Update trip to depart today (after purchase)
      trip_today =
        trip_tomorrow
        |> Ecto.Changeset.change(departure_date: Date.utc_today())
        |> Agileproject.Repo.update!()

      {:ok, view, html} = live(conn, ~p"/trips/#{trip_today.id}")

      refute view |> has_element?("#return-ticket-button")
      refute html =~ "Return Ticket"
    end

    test "does not show return button for past trip", %{conn: conn, user: user} do
      # Create a past trip
      past_trip =
        trip_fixture(%{
          available_tickets: 10,
          sold_tickets: 0,
          departure_date: Date.add(Date.utc_today(), -1),
          arrival_date: Date.utc_today()
        })

      # Purchase a ticket (bypassing validation by directly inserting)
      ticket_attrs = %{
        user_id: user.id,
        trip_id: past_trip.id,
        quantity: 1,
        total_price: Decimal.new("100.00"),
        payment_status: "completed",
        payment_method: "credit_card",
        payment_transaction_id: "TXN-MOCK-TEST",
        booking_reference: "BK-TEST123",
        purchased_at: DateTime.truncate(DateTime.utc_now(), :second)
      }

      %Agileproject.Trips.Ticket{}
      |> Ecto.Changeset.change(ticket_attrs)
      |> Agileproject.Repo.insert!()

      # Update sold_tickets
      past_trip
      |> Ecto.Changeset.change(sold_tickets: 1)
      |> Agileproject.Repo.update!()

      {:ok, view, html} = live(conn, ~p"/trips/#{past_trip.id}")

      refute view |> has_element?("#return-ticket-button")
      refute html =~ "Return Ticket"
    end

    test "updates available tickets after return", %{conn: conn, trip: trip} do
      {:ok, view, _html} = live(conn, ~p"/trips/#{trip.id}")

      # Initial state: 1 ticket sold, 9 available
      assert render(view) =~ "Available Seats:</strong> 9 / 10"

      # Return the ticket
      view |> element("#return-ticket-button") |> render_click()

      # After return: 0 tickets sold, 10 available
      assert render(view) =~ "Available Seats:</strong> 10 / 10"
    end

    test "does not show return button when trip is on departure date", %{conn: conn, trip: trip} do
      # Update trip to be today (should not show return button)
      updated_trip =
        trip
        |> Ecto.Changeset.change(departure_date: Date.utc_today())
        |> Repo.update!()

      {:ok, view, html} = live(conn, ~p"/trips/#{updated_trip.id}")

      # Return button should not be visible because trip is today
      refute view |> has_element?("#return-ticket-button")
      refute html =~ "Return Ticket"
    end
  end
end
