defmodule AgileprojectWeb.TripLive.ShowTest do
  use AgileprojectWeb.ConnCase

  import Phoenix.LiveViewTest
  import Agileproject.TripsFixtures
  import Agileproject.AccountsFixtures
  alias Agileproject.Trips

  describe "Show - Regular User" do
    setup :register_and_log_in_user

    # AC-FR08.1-01: User can view trip details
    test "displays trip details correctly", %{conn: conn} do
      trip = trip_fixture()

      {:ok, _show_live, html} = live(conn, ~p"/trips/#{trip.id}")

      assert html =~ trip.source_city
      assert html =~ trip.destination_city
      assert html =~ "€#{trip.price}"
      assert html =~ to_string(trip.co2_degree)
    end

    # AC-FR08.1-02: Shows departure and arrival dates
    test "displays departure and arrival information", %{conn: conn} do
      trip = trip_fixture()

      {:ok, _show_live, html} = live(conn, ~p"/trips/#{trip.id}")

      assert html =~ Calendar.strftime(trip.departure_date, "%B %d, %Y")
      assert html =~ Calendar.strftime(trip.arrival_date, "%B %d, %Y")
    end

    # AC-FR08.1-03: Shows duration
    test "displays calculated duration", %{conn: conn} do
      trip = trip_fixture()

      {:ok, _show_live, html} = live(conn, ~p"/trips/#{trip.id}")

      assert html =~ to_string(trip.duration_days)
      assert html =~ "day"
    end

    # AC-FR08.1-04: Shows available tickets
    test "displays available tickets correctly", %{conn: conn} do
      admin = admin_fixture()
      trip = trip_fixture(admin_id: admin.id)

      {:ok, _show_live, html} = live(conn, ~p"/trips/#{trip.id}")

      assert html =~ to_string(trip.available_tickets - trip.sold_tickets)
      assert html =~ to_string(trip.available_tickets)
    end

    # AC-FR08.1-05: Shows transportation mean
    test "displays transportation mean", %{conn: conn} do
      trip = trip_fixture()

      {:ok, _show_live, html} = live(conn, ~p"/trips/#{trip.id}")

      # Default transportation mean from fixture is "plane", displayed as "Plane"
      assert html =~ String.capitalize(trip.transportation_mean)
    end

    # AC-FR08.1-06: Regular user cannot see edit button
    test "does not show edit button for regular users", %{conn: conn} do
      trip = trip_fixture()

      {:ok, _show_live, html} = live(conn, ~p"/trips/#{trip.id}")

      refute html =~ "Edit Trip"
    end

    # AC-FR08.1-07: Non-existent trip shows "Trip Not Found" page
    test "accessing non-existent trip shows not found page", %{conn: conn} do
      {:ok, _view, html} = live(conn, ~p"/trips/99999")

      # Should display "Trip Not Found" page
      assert html =~ "Trip Not Found"
      assert html =~ "The trip you&#39;re looking for doesn&#39;t exist or has been removed"
      assert html =~ "Browse All Trips"
    end

    test "shows return ticket button even if user has older cancelled tickets", %{
      conn: conn,
      user: user
    } do
      trip =
        trip_fixture(%{
          available_tickets: 5,
          sold_tickets: 0,
          departure_date: Date.add(Date.utc_today(), 10),
          arrival_date: Date.add(Date.utc_today(), 12)
        })

      # Purchase and return an initial ticket (leaves a cancelled ticket record)
      {:ok, ticket1} = Trips.purchase_ticket(user, trip.id, %{"quantity" => 1})
      {:ok, _returned_ticket} = Trips.return_ticket(user, ticket1.id)

      # Purchase a new ticket
      {:ok, _ticket2} = Trips.purchase_ticket(user, trip.id, %{"quantity" => 1})

      {:ok, view, _html} = live(conn, ~p"/trips/#{trip.id}")

      assert view |> has_element?("#return-ticket-button")
    end
  end

  describe "Show - Admin User" do
    setup :register_and_log_in_admin

    # AC-FR08.1-11: Admin can see edit button for their own trips
    test "shows edit button for admin's own trips", %{conn: conn, admin: admin} do
      # Create trip owned by this admin
      trip = trip_fixture(admin_id: admin.id)

      {:ok, _show_live, html} = live(conn, ~p"/trips/#{trip.id}")

      assert html =~ "Edit"
      assert html =~ ~p"/trips/#{trip.id}/edit"
    end

    # AC-FR08.1-12: Admin sees all same information as regular user
    test "admin sees same trip information as regular user", %{conn: conn, admin: admin} do
      trip = trip_fixture(admin_id: admin.id)

      {:ok, _show_live, html} = live(conn, ~p"/trips/#{trip.id}")

      assert html =~ trip.source_city
      assert html =~ trip.destination_city
    end

    # AC-FR08.1-13: Admin accessing non-existent trip shows not found page
    test "admin accessing non-existent trip shows not found page", %{conn: conn} do
      # Non-existent trip should redirect (since it doesn't belong to the admin)
      {:error, {:redirect, %{to: redirect_path, flash: flash}}} = live(conn, ~p"/trips/99999")
      assert redirect_path == "/trips"
      assert flash["error"] == "You are not authorized to view this trip."
    end
  end
end
