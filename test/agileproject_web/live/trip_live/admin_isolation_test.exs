defmodule AgileprojectWeb.TripLive.AdminIsolationTest do
  @moduledoc """
  Integration tests for FR-26: Admin Trip Access Isolation in LiveView components

  Tests verify that admins cannot access or modify other admins' trips through the web interface.
  """
  use AgileprojectWeb.ConnCase

  import Phoenix.LiveViewTest
  import Agileproject.TripsFixtures
  import Agileproject.AccountsFixtures

  alias Agileproject.Trips

  describe "Trip Show page - Admin isolation" do
    setup :register_and_log_in_admin

    test "admin can view their own trip", %{conn: conn, admin: admin} do
      trip = trip_fixture(%{
        source_city: "Paris",
        destination_city: "London",
        departure_date: Date.utc_today() |> Date.add(10),
        arrival_date: Date.utc_today() |> Date.add(11),
        admin_id: admin.id
      })

      {:ok, _view, html} = live(conn, ~p"/trips/#{trip.id}")

      assert html =~ "Paris → London"
      assert html =~ "Edit"
      assert html =~ "Delete"
    end

    test "admin is redirected when trying to view another admin's trip", %{conn: conn} do
      other_admin = admin_fixture()
      trip = trip_fixture(%{
        source_city: "Tokyo",
        destination_city: "Osaka",
        departure_date: Date.utc_today() |> Date.add(10),
        arrival_date: Date.utc_today() |> Date.add(11),
        admin_id: other_admin.id
      })

      {:error, {:redirect, %{to: redirect_path, flash: flash}}} = live(conn, ~p"/trips/#{trip.id}")

      assert redirect_path == "/trips"
      assert flash["error"] == "You are not authorized to view this trip."
    end

    test "admin cannot see edit/delete buttons for other admin's trip in public view", %{conn: conn} do
      other_admin = admin_fixture()
      trip = trip_fixture(%{
        source_city: "Tokyo",
        destination_city: "Osaka",
        departure_date: Date.utc_today() |> Date.add(10),
        arrival_date: Date.utc_today() |> Date.add(11),
        admin_id: other_admin.id
      })

      # When trying to access directly, should be redirected
      result = live(conn, ~p"/trips/#{trip.id}")

      assert {:error, {:redirect, %{to: "/trips", flash: flash}}} = result
      assert flash["error"] == "You are not authorized to view this trip."
    end

    test "admin sees edit and delete buttons only on their own trips", %{conn: conn, admin: admin} do
      my_trip = trip_fixture(%{
        source_city: "Paris",
        destination_city: "London",
        departure_date: Date.utc_today() |> Date.add(10),
        arrival_date: Date.utc_today() |> Date.add(11),
        admin_id: admin.id
      })

      {:ok, view, html} = live(conn, ~p"/trips/#{my_trip.id}")

      assert html =~ "Edit"
      assert html =~ "Delete"
      assert has_element?(view, "a[href='/trips/#{my_trip.id}/edit']")
    end
  end

  describe "Trip Edit page - Admin isolation" do
    setup :register_and_log_in_admin

    test "admin can edit their own trip", %{conn: conn, admin: admin} do
      trip = trip_fixture(%{
        source_city: "Paris",
        destination_city: "London",
        departure_date: Date.utc_today() |> Date.add(10),
        arrival_date: Date.utc_today() |> Date.add(11),
        price: "199.99",
        admin_id: admin.id
      })

      {:ok, view, html} = live(conn, ~p"/trips/#{trip.id}/edit")

      assert html =~ "Edit Trip"
      assert html =~ "Paris"
      assert html =~ "London"

      # Can update the trip - this will redirect
      assert {:error, {:live_redirect, %{to: redirect_path}}} =
        view
        |> form("#trip-edit-form", trip: %{price: "250.00"})
        |> render_submit()

      assert redirect_path == ~p"/trips/#{trip.id}"

      # Verify update
      updated_trip = Trips.get_trip!(trip.id)
      assert Decimal.equal?(updated_trip.price, Decimal.new("250.00"))
    end

    test "admin is redirected when trying to edit another admin's trip", %{conn: conn} do
      other_admin = admin_fixture()
      trip = trip_fixture(%{
        source_city: "Tokyo",
        destination_city: "Osaka",
        departure_date: Date.utc_today() |> Date.add(10),
        arrival_date: Date.utc_today() |> Date.add(11),
        admin_id: other_admin.id
      })

      {:error, {:redirect, %{to: redirect_path, flash: flash}}} = live(conn, ~p"/trips/#{trip.id}/edit")

      assert redirect_path == "/trips"
      assert flash["error"] == "You are not authorized to edit this trip."
    end

    test "admin cannot submit edit form for another admin's trip", %{conn: conn} do
      other_admin = admin_fixture()
      trip = trip_fixture(%{
        source_city: "Tokyo",
        destination_city: "Osaka",
        departure_date: Date.utc_today() |> Date.add(10),
        arrival_date: Date.utc_today() |> Date.add(11),
        price: "150.00",
        admin_id: other_admin.id
      })

      # Try to access edit page
      result = live(conn, ~p"/trips/#{trip.id}/edit")

      assert {:error, {:redirect, %{to: "/trips"}}} = result

      # Verify trip was not modified
      unchanged_trip = Trips.get_trip!(trip.id)
      assert Decimal.equal?(unchanged_trip.price, Decimal.new("150.00"))
      assert unchanged_trip.source_city == "Tokyo"
    end
  end

  describe "My Trips page - Admin isolation" do
    setup :register_and_log_in_admin

    test "admin sees only their own created trips", %{conn: conn, admin: admin} do
      other_admin = admin_fixture()

      # Current admin's trips
      my_trip1 = trip_fixture(%{
        source_city: "Paris",
        destination_city: "London",
        departure_date: Date.utc_today() |> Date.add(10),
        arrival_date: Date.utc_today() |> Date.add(11),
        admin_id: admin.id
      })

      my_trip2 = trip_fixture(%{
        source_city: "Berlin",
        destination_city: "Vienna",
        departure_date: Date.utc_today() |> Date.add(15),
        arrival_date: Date.utc_today() |> Date.add(16),
        admin_id: admin.id
      })

      # Other admin's trips
      other_trip = trip_fixture(%{
        source_city: "Tokyo",
        destination_city: "Osaka",
        departure_date: Date.utc_today() |> Date.add(10),
        arrival_date: Date.utc_today() |> Date.add(11),
        admin_id: other_admin.id
      })

      {:ok, view, html} = live(conn, ~p"/trips/my-trips")

      # Should see own trips
      assert html =~ "Paris → London"
      assert html =~ "Berlin → Vienna"
      assert has_element?(view, "#upcoming-trip-#{my_trip1.id}")
      assert has_element?(view, "#upcoming-trip-#{my_trip2.id}")

      # Should NOT see other admin's trips
      refute html =~ "Tokyo → Osaka"
      refute has_element?(view, "#upcoming-trip-#{other_trip.id}")
    end

    test "admin sees separate upcoming and past trips sections", %{conn: conn, admin: admin} do
      # Create upcoming trip
      upcoming_trip = trip_fixture(%{
        source_city: "Paris",
        destination_city: "London",
        departure_date: Date.utc_today() |> Date.add(10),
        arrival_date: Date.utc_today() |> Date.add(11),
        admin_id: admin.id
      })

      # Create past trip
      past_trip = trip_fixture(%{
        source_city: "Berlin",
        destination_city: "Vienna",
        departure_date: Date.utc_today() |> Date.add(-10),
        arrival_date: Date.utc_today() |> Date.add(-9),
        admin_id: admin.id
      })

      {:ok, view, html} = live(conn, ~p"/trips/my-trips")

      # Should see both sections
      assert html =~ "Upcoming Trips"
      assert html =~ "Past Trips"

      # Verify trips are in correct sections
      assert has_element?(view, "#upcoming-trip-#{upcoming_trip.id}")
      assert has_element?(view, "#past-trip-#{past_trip.id}")

      assert html =~ "Paris → London"
      assert html =~ "Berlin → Vienna"
    end

    test "multiple admins see completely isolated trip lists", %{conn: conn, admin: admin1} do
      admin2 = admin_fixture()
      admin3 = admin_fixture()

      # Admin 1: 2 trips
      a1_trip1 = trip_fixture(%{
        source_city: "Paris", destination_city: "London",
        departure_date: Date.utc_today() |> Date.add(5),
        arrival_date: Date.utc_today() |> Date.add(6),
        admin_id: admin1.id
      })
      a1_trip2 = trip_fixture(%{
        source_city: "Berlin", destination_city: "Vienna",
        departure_date: Date.utc_today() |> Date.add(10),
        arrival_date: Date.utc_today() |> Date.add(11),
        admin_id: admin1.id
      })

      # Admin 2: 2 trips
      _a2_trip1 = trip_fixture(%{
        source_city: "Tokyo", destination_city: "Osaka",
        departure_date: Date.utc_today() |> Date.add(7),
        arrival_date: Date.utc_today() |> Date.add(8),
        admin_id: admin2.id
      })
      _a2_trip2 = trip_fixture(%{
        source_city: "Seoul", destination_city: "Busan",
        departure_date: Date.utc_today() |> Date.add(12),
        arrival_date: Date.utc_today() |> Date.add(13),
        admin_id: admin2.id
      })

      # Admin 3: 1 trip
      _a3_trip1 = trip_fixture(%{
        source_city: "Madrid", destination_city: "Barcelona",
        departure_date: Date.utc_today() |> Date.add(8),
        arrival_date: Date.utc_today() |> Date.add(9),
        admin_id: admin3.id
      })

      # Admin 1 views their My Trips page
      {:ok, view, html} = live(conn, ~p"/trips/my-trips")

      # Should only see their 2 trips
      assert html =~ "Paris → London"
      assert html =~ "Berlin → Vienna"
      assert has_element?(view, "#upcoming-trip-#{a1_trip1.id}")
      assert has_element?(view, "#upcoming-trip-#{a1_trip2.id}")

      # Should NOT see any other admin's trips
      refute html =~ "Tokyo → Osaka"
      refute html =~ "Seoul → Busan"
      refute html =~ "Madrid → Barcelona"
    end

    test "empty state when admin has no trips", %{conn: conn} do
      other_admin = admin_fixture()

      # Other admin has trips, but current admin doesn't
      _other_trip = trip_fixture(%{
        source_city: "Tokyo",
        destination_city: "Osaka",
        departure_date: Date.utc_today() |> Date.add(10),
        arrival_date: Date.utc_today() |> Date.add(11),
        admin_id: other_admin.id
      })

      {:ok, _view, html} = live(conn, ~p"/trips/my-trips")

      # Should see empty state
      assert html =~ "Manage your created trips and offers"
      assert html =~ "bg-base-200 rounded-lg"

      # Should not see other admin's trip
      refute html =~ "Tokyo → Osaka"
    end
  end

  describe "Trip Delete - Admin isolation" do
    setup :register_and_log_in_admin

    test "admin can delete their own trip", %{conn: conn, admin: admin} do
      trip = trip_fixture(%{
        source_city: "Paris",
        destination_city: "London",
        departure_date: Date.utc_today() |> Date.add(10),
        arrival_date: Date.utc_today() |> Date.add(11),
        admin_id: admin.id
      })

      {:ok, view, _html} = live(conn, ~p"/trips/#{trip.id}")

      # Click delete button - this will redirect
      assert {:error, {:live_redirect, %{to: "/trips"}}} =
        view
        |> element("button", "Delete")
        |> render_click()

      # Verify trip is deleted
      assert Trips.list_trips_by_admin(admin.id) == []
    end

    test "admin cannot access trip after another admin deletes it", %{conn: conn, admin: _admin1} do
      admin2 = admin_fixture()

      # Admin2 creates a trip
      trip = trip_fixture(%{
        source_city: "Tokyo",
        destination_city: "Osaka",
        departure_date: Date.utc_today() |> Date.add(10),
        arrival_date: Date.utc_today() |> Date.add(11),
        admin_id: admin2.id
      })

      # Admin1 cannot access it
      {:error, {:redirect, %{to: "/trips", flash: flash}}} = live(conn, ~p"/trips/#{trip.id}")
      assert flash["error"] == "You are not authorized to view this trip."

      # Admin2 deletes their trip
      {:ok, _} = Trips.delete_trip(trip)

      # Admin1 still cannot access it (now it doesn't exist)
      assert_raise Ecto.NoResultsError, fn ->
        Trips.get_trip!(trip.id)
      end
    end
  end

  describe "Cross-admin access prevention" do
    setup :register_and_log_in_admin

    test "admin A cannot interfere with admin B's trip management", %{conn: conn, admin: admin_a} do
      admin_b = admin_fixture()

      # Admin B creates a trip
      trip_b = trip_fixture(%{
        source_city: "Tokyo",
        destination_city: "Osaka",
        departure_date: Date.utc_today() |> Date.add(10),
        arrival_date: Date.utc_today() |> Date.add(11),
        price: "150.00",
        available_tickets: 100,
        sold_tickets: 0,
        admin_id: admin_b.id
      })

      initial_price = trip_b.price
      initial_tickets = trip_b.available_tickets

      # Admin A tries to view - blocked
      {:error, {:redirect, %{flash: flash1}}} = live(conn, ~p"/trips/#{trip_b.id}")
      assert flash1["error"] == "You are not authorized to view this trip."

      # Admin A tries to edit - blocked
      {:error, {:redirect, %{flash: flash2}}} = live(conn, ~p"/trips/#{trip_b.id}/edit")
      assert flash2["error"] == "You are not authorized to edit this trip."

      # Verify trip_b is unchanged
      trip_b_after = Trips.get_trip!(trip_b.id)
      assert Decimal.equal?(trip_b_after.price, initial_price)
      assert trip_b_after.available_tickets == initial_tickets
      assert trip_b_after.admin_id == admin_b.id

      # Admin A's trip list should be empty
      assert Trips.list_trips_by_admin(admin_a.id) == []

      # Admin B's trip list should contain only their trip
      admin_b_trips = Trips.list_trips_by_admin(admin_b.id)
      assert length(admin_b_trips) == 1
      assert hd(admin_b_trips).id == trip_b.id
    end

    test "concurrent modifications by different admins don't interfere", %{conn: conn, admin: admin1} do
      admin2 = admin_fixture()

      # Both admins create trips
      trip1 = trip_fixture(%{
        source_city: "Paris",
        destination_city: "London",
        departure_date: Date.utc_today() |> Date.add(10),
        arrival_date: Date.utc_today() |> Date.add(11),
        price: "200.00",
        admin_id: admin1.id
      })

      trip2 = trip_fixture(%{
        source_city: "Tokyo",
        destination_city: "Osaka",
        departure_date: Date.utc_today() |> Date.add(10),
        arrival_date: Date.utc_today() |> Date.add(11),
        price: "150.00",
        admin_id: admin2.id
      })

      # Admin1 edits their trip
      {:ok, view1, _} = live(conn, ~p"/trips/#{trip1.id}/edit")
      view1
        |> form("#trip-edit-form", trip: %{price: "250.00"})
        |> render_submit()

      # Verify admin1's trip updated
      updated_trip1 = Trips.get_trip!(trip1.id)
      assert Decimal.equal?(updated_trip1.price, Decimal.new("250.00"))

      # Verify admin2's trip unchanged
      unchanged_trip2 = Trips.get_trip!(trip2.id)
      assert Decimal.equal?(unchanged_trip2.price, Decimal.new("150.00"))

      # Admin1 still cannot access admin2's trip
      {:error, {:redirect, _}} = live(conn, ~p"/trips/#{trip2.id}")
    end
  end

  describe "Index page with admin filter" do
    setup :register_and_log_in_admin

    test "admin can filter to see only their upcoming trips", %{conn: conn, admin: admin} do
      other_admin = admin_fixture()

      # Create trips for both admins
      _my_trip = trip_fixture(%{
        source_city: "Paris",
        destination_city: "London",
        departure_date: Date.utc_today() |> Date.add(10),
        arrival_date: Date.utc_today() |> Date.add(11),
        admin_id: admin.id
      })

      _other_trip = trip_fixture(%{
        source_city: "Tokyo",
        destination_city: "Osaka",
        departure_date: Date.utc_today() |> Date.add(10),
        arrival_date: Date.utc_today() |> Date.add(11),
        admin_id: other_admin.id
      })

      {:ok, view, _html} = live(conn, ~p"/trips")

      # Toggle to upcoming filter
      result = view
        |> element("#filter-upcoming-btn")
        |> render_click()

      # Should only see admin's own trip
      assert result =~ "Paris → London"
      refute result =~ "Tokyo → Osaka"
      # Verify trip is visible by checking for the route text
      assert has_element?(view, "h2", "Paris → London")
    end
  end
end
