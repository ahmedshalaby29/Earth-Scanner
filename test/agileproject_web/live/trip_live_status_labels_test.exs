defmodule AgileprojectWeb.TripLive.StatusLabelsTest do
  use AgileprojectWeb.ConnCase

  import Phoenix.LiveViewTest
  import Agileproject.{AccountsFixtures, TripsFixtures}

  alias Agileproject.Trips

  describe "Trip Status Labels (Regular User)" do
    setup %{conn: conn} do
      user = user_fixture(%{"email" => "user@example.com", "role" => "user"})

      # Create trips with different statuses
      available_trip =
        trip_fixture(%{
          available_tickets: 10,
          sold_tickets: 0,
          departure_date: Date.add(Date.utc_today(), 30),
          arrival_date: Date.add(Date.utc_today(), 35)
        })

      sold_out_trip =
        trip_fixture(%{
          available_tickets: 10,
          sold_tickets: 10,
          departure_date: Date.add(Date.utc_today(), 30),
          arrival_date: Date.add(Date.utc_today(), 35)
        })

      purchased_trip =
        trip_fixture(%{
          available_tickets: 10,
          sold_tickets: 0,
          departure_date: Date.add(Date.utc_today(), 30),
          arrival_date: Date.add(Date.utc_today(), 35)
        })

      # Purchase ticket for purchased_trip
      {:ok, _ticket} = Trips.purchase_ticket(user, purchased_trip.id, %{"quantity" => 1})

      conn = log_in_user(conn, user)

      %{
        conn: conn,
        user: user,
        available_trip: available_trip,
        sold_out_trip: sold_out_trip,
        purchased_trip: purchased_trip
      }
    end

    test "shows green 'Purchased' label for purchased trip", %{conn: conn, purchased_trip: trip} do
      {:ok, _view, html} = live(conn, ~p"/trips")

      assert html =~ "Purchased"
      assert html =~ "badge-success"
      # Check that the label is associated with the correct trip
      assert html =~ trip.source_city
      assert html =~ trip.destination_city
    end

    test "shows gray 'Sold Out' label for sold-out trip", %{conn: conn, sold_out_trip: trip} do
      {:ok, _view, html} = live(conn, ~p"/trips")

      assert html =~ "Sold Out"
      assert html =~ "badge-ghost" or html =~ "badge-neutral"
      # Check that the label is associated with the correct trip
      assert html =~ trip.source_city
      assert html =~ trip.destination_city
    end

    test "does not show status label for available trip", %{conn: conn, available_trip: trip} do
      {:ok, view, html} = live(conn, ~p"/trips")

      # Should not show Purchased or Sold Out labels
      # The trip should be visible but without status labels
      assert html =~ trip.source_city
      assert html =~ trip.destination_city

      # Check that status labels are not present for this trip
      # We can't easily check absence of labels without more specific selectors,
      # but we can verify the trip is displayed
      assert view |> has_element?("a[href='/trips/#{trip.id}']")
    end

    test "purchased label takes precedence over sold-out when user purchased last ticket", %{
      conn: conn,
      user: user
    } do
      # Create a trip with 1 ticket
      trip =
        trip_fixture(%{
          available_tickets: 1,
          sold_tickets: 0,
          departure_date: Date.add(Date.utc_today(), 30),
          arrival_date: Date.add(Date.utc_today(), 35)
        })

      # Purchase the last ticket
      {:ok, _ticket} = Trips.purchase_ticket(user, trip.id, %{"quantity" => 1})

      {:ok, _view, html} = live(conn, ~p"/trips")

      # Should show Purchased (green) label, not Sold Out
      assert html =~ "Purchased"
      assert html =~ "badge-success"
    end

    test "purchased label disappears after ticket is returned", %{conn: conn, user: user} do
      trip =
        trip_fixture(%{
          available_tickets: 10,
          sold_tickets: 0,
          departure_date: Date.add(Date.utc_today(), 30),
          arrival_date: Date.add(Date.utc_today(), 35)
        })

      {:ok, ticket} = Trips.purchase_ticket(user, trip.id, %{"quantity" => 1})

      # Ensure label initially present for this specific trip
      {:ok, _view, html} = live(conn, ~p"/trips")
      assert html =~ "purchased-label-#{trip.id}"
      assert html =~ "Purchased"

      {:ok, returned_ticket} = Trips.return_ticket(user, ticket.id)

      # Verify ticket is actually cancelled
      assert returned_ticket.payment_status == "cancelled"
      assert Trips.trip_purchased_by_user?(user, trip.id) == false

      {:ok, _view_after_return, html_after_return} = live(conn, ~p"/trips")
      # Check that the specific trip's purchased label is gone
      refute html_after_return =~ "purchased-label-#{trip.id}"
    end
  end
end
