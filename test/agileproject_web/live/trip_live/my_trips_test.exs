defmodule AgileprojectWeb.TripLive.MyTripsTest do
  use AgileprojectWeb.ConnCase

  import Phoenix.LiveViewTest
  import Agileproject.TripsFixtures
  import Agileproject.AccountsFixtures
  alias Agileproject.Trips

  describe "My Trips page" do
    setup [:register_and_log_in_user]

    test "renders page title and sections", %{conn: conn} do
      {:ok, view, html} = live(conn, ~p"/trips/my-trips")

      assert html =~ "My Trips"
      assert html =~ "View your past and upcoming purchased trips"
      assert html =~ "Upcoming Trips"
      assert html =~ "Past Trips"
    end

    test "shows empty state when user has no trips", %{conn: conn} do
      {:ok, view, html} = live(conn, ~p"/trips/my-trips")

      # Check that sections exist
      assert html =~ "Upcoming Trips"
      assert html =~ "Past Trips"
      assert html =~ "View your past and upcoming purchased trips"
      # Empty state divs should be present
      assert html =~ "bg-base-200 rounded-lg"
    end

    test "displays upcoming purchased trips", %{conn: conn, user: user} do
      admin = admin_fixture()

      # Create upcoming trip
      upcoming_trip =
        trip_fixture(%{
          source_city: "Paris",
          destination_city: "London",
          departure_date: Date.utc_today() |> Date.add(10),
          arrival_date: Date.utc_today() |> Date.add(11),
          admin_id: admin.id
        })

      # Purchase the trip
      {:ok, ticket} = Trips.purchase_ticket(user, upcoming_trip.id, %{"quantity" => 1})

      {:ok, view, html} = live(conn, ~p"/trips/my-trips")

      assert html =~ "Paris → London"
      assert html =~ "Upcoming Trips"
      assert has_element?(view, "#upcoming-trips")
      assert has_element?(view, "#upcoming-ticket-#{ticket.id}")
    end

    test "displays past purchased trips", %{conn: conn, user: user} do
      admin = admin_fixture()

      # Create past trip
      past_trip =
        trip_fixture(%{
          source_city: "Berlin",
          destination_city: "Vienna",
          departure_date: Date.utc_today() |> Date.add(-10),
          arrival_date: Date.utc_today() |> Date.add(-9),
          admin_id: admin.id
        })

      # Create ticket directly for past trip (can't purchase past trips)
      alias Agileproject.Trips.Ticket
      alias Agileproject.Repo
      alias Decimal

      {:ok, ticket} =
        %Ticket{}
        |> Ticket.changeset(%{
          user_id: user.id,
          trip_id: past_trip.id,
          quantity: 1,
          total_price: Decimal.new("100.00"),
          payment_status: "completed",
          booking_reference: Ticket.generate_booking_reference(),
          purchased_at: DateTime.truncate(DateTime.utc_now(), :second)
        })
        |> Repo.insert()

      {:ok, view, html} = live(conn, ~p"/trips/my-trips")

      assert html =~ "Berlin → Vienna"
      assert html =~ "Past Trips"
      assert has_element?(view, "#past-trips")
      assert has_element?(view, "#past-ticket-#{ticket.id}")
    end

    test "displays both past and upcoming trips", %{conn: conn, user: user} do
      admin = admin_fixture()

      # Create past trip
      past_trip =
        trip_fixture(%{
          source_city: "Madrid",
          destination_city: "Barcelona",
          departure_date: Date.utc_today() |> Date.add(-5),
          arrival_date: Date.utc_today() |> Date.add(-4),
          admin_id: admin.id
        })

      # Create upcoming trip
      upcoming_trip =
        trip_fixture(%{
          source_city: "Rome",
          destination_city: "Milan",
          departure_date: Date.utc_today() |> Date.add(15),
          arrival_date: Date.utc_today() |> Date.add(16),
          admin_id: admin.id
        })

      # Create ticket directly for past trip (can't purchase past trips)
      alias Agileproject.Trips.Ticket
      alias Agileproject.Repo
      alias Decimal

      {:ok, past_ticket} =
        %Ticket{}
        |> Ticket.changeset(%{
          user_id: user.id,
          trip_id: past_trip.id,
          quantity: 1,
          total_price: Decimal.new("100.00"),
          payment_status: "completed",
          booking_reference: Ticket.generate_booking_reference(),
          purchased_at: DateTime.truncate(DateTime.utc_now(), :second)
        })
        |> Repo.insert()

      # Purchase upcoming trip
      {:ok, upcoming_ticket} = Trips.purchase_ticket(user, upcoming_trip.id, %{"quantity" => 1})

      {:ok, view, html} = live(conn, ~p"/trips/my-trips")

      # Check upcoming section
      assert html =~ "Rome → Milan"
      assert has_element?(view, "#upcoming-ticket-#{upcoming_ticket.id}")

      # Check past section
      assert html =~ "Madrid → Barcelona"
      assert has_element?(view, "#past-ticket-#{past_ticket.id}")
    end

    test "displays trip details including booking reference", %{conn: conn, user: user} do
      admin = admin_fixture()

      trip =
        trip_fixture(%{
          source_city: "Paris",
          destination_city: "London",
          departure_date: Date.utc_today() |> Date.add(10),
          arrival_date: Date.utc_today() |> Date.add(11),
          price: "199.99",
          admin_id: admin.id
        })

      {:ok, ticket} = Trips.purchase_ticket(user, trip.id, %{"quantity" => 1})

      {:ok, view, html} = live(conn, ~p"/trips/my-trips")

      assert html =~ ticket.booking_reference
      assert html =~ "€199.99"
      assert html =~ Calendar.strftime(trip.departure_date, "%b %d, %Y")
      assert html =~ Calendar.strftime(trip.arrival_date, "%b %d, %Y")
    end

    test "only shows trips purchased by the current user", %{conn: conn, user: user} do
      other_user = user_fixture()
      admin = admin_fixture()

      # Create trips
      trip1 =
        trip_fixture(%{
          source_city: "Paris",
          destination_city: "London",
          departure_date: Date.utc_today() |> Date.add(10),
          arrival_date: Date.utc_today() |> Date.add(11),
          admin_id: admin.id
        })

      trip2 =
        trip_fixture(%{
          source_city: "Berlin",
          destination_city: "Vienna",
          departure_date: Date.utc_today() |> Date.add(10),
          arrival_date: Date.utc_today() |> Date.add(11),
          admin_id: admin.id
        })

      # Current user purchases trip1
      {:ok, ticket1} = Trips.purchase_ticket(user, trip1.id, %{"quantity" => 1})

      # Other user purchases trip2
      {:ok, _t2} = Trips.purchase_ticket(other_user, trip2.id, %{"quantity" => 1})

      {:ok, view, html} = live(conn, ~p"/trips/my-trips")

      # Should only see trip1
      assert html =~ "Paris → London"
      refute html =~ "Berlin → Vienna"
      assert has_element?(view, "#upcoming-ticket-#{ticket1.id}")
    end

    test "redirects to login when not authenticated" do
      conn = build_conn()
      assert {:error, {:redirect, %{to: redirect_path}}} = live(conn, ~p"/trips/my-trips")
      assert redirect_path == "/login"
    end

    test "displays link to trip details page", %{conn: conn, user: user} do
      admin = admin_fixture()

      trip =
        trip_fixture(%{
          source_city: "Paris",
          destination_city: "London",
          departure_date: Date.utc_today() |> Date.add(10),
          arrival_date: Date.utc_today() |> Date.add(11),
          admin_id: admin.id
        })

      {:ok, ticket} = Trips.purchase_ticket(user, trip.id, %{"quantity" => 1})

      {:ok, view, html} = live(conn, ~p"/trips/my-trips")

      # Check that View Details link exists
      assert html =~ "/trips/#{trip.id}"
      assert html =~ "View Details"
    end
  end

  describe "Admin My Trips page" do
    setup :register_and_log_in_admin

    test "renders admin dashboard with created trips", %{conn: conn, admin: admin} do
      # Create trips for this admin
      trip1 =
        trip_fixture(%{
          source_city: "Paris",
          destination_city: "London",
          departure_date: Date.utc_today() |> Date.add(10),
          arrival_date: Date.utc_today() |> Date.add(11),
          admin_id: admin.id
        })

      trip2 =
        trip_fixture(%{
          source_city: "Berlin",
          destination_city: "Vienna",
          departure_date: Date.utc_today() |> Date.add(-10),
          arrival_date: Date.utc_today() |> Date.add(-9),
          admin_id: admin.id
        })

      {:ok, view, html} = live(conn, ~p"/trips/my-trips")

      assert html =~ "My Trips"
      assert html =~ "Manage your created trips and offers"
      assert html =~ "Paris → London"
      assert html =~ "Berlin → Vienna"
      assert has_element?(view, "#upcoming-trips")
      assert has_element?(view, "#past-trips")
    end

    test "shows empty state when admin has no trips", %{conn: conn} do
      {:ok, view, html} = live(conn, ~p"/trips/my-trips")

      # Check that sections exist and page loads correctly for admin
      assert html =~ "Upcoming Trips"
      assert html =~ "Past Trips"
      assert html =~ "Manage your created trips and offers"
      # Empty state divs should be present (check for class)
      assert html =~ "bg-base-200 rounded-lg"
    end

    test "displays only trips created by the admin", %{conn: conn, admin: admin} do
      other_admin = admin_fixture()

      # Create trips for current admin
      my_trip =
        trip_fixture(%{
          source_city: "Paris",
          destination_city: "London",
          departure_date: Date.utc_today() |> Date.add(10),
          arrival_date: Date.utc_today() |> Date.add(11),
          admin_id: admin.id
        })

      # Create trip for other admin
      other_trip =
        trip_fixture(%{
          source_city: "Tokyo",
          destination_city: "Osaka",
          departure_date: Date.utc_today() |> Date.add(10),
          arrival_date: Date.utc_today() |> Date.add(11),
          admin_id: other_admin.id
        })

      {:ok, view, html} = live(conn, ~p"/trips/my-trips")

      # Should see own trip
      assert html =~ "Paris → London"
      assert has_element?(view, "#upcoming-trip-#{my_trip.id}")

      # Should not see other admin's trip
      refute html =~ "Tokyo → Osaka"
    end

    test "displays upcoming and past trips separately", %{conn: conn, admin: admin} do
      # Create upcoming trip
      upcoming_trip =
        trip_fixture(%{
          source_city: "Rome",
          destination_city: "Milan",
          departure_date: Date.utc_today() |> Date.add(15),
          arrival_date: Date.utc_today() |> Date.add(16),
          admin_id: admin.id
        })

      # Create past trip
      past_trip =
        trip_fixture(%{
          source_city: "Madrid",
          destination_city: "Barcelona",
          departure_date: Date.utc_today() |> Date.add(-5),
          arrival_date: Date.utc_today() |> Date.add(-4),
          admin_id: admin.id
        })

      {:ok, view, html} = live(conn, ~p"/trips/my-trips")

      # Check upcoming section
      assert html =~ "Rome → Milan"
      assert has_element?(view, "#upcoming-trip-#{upcoming_trip.id}")

      # Check past section
      assert html =~ "Madrid → Barcelona"
      assert has_element?(view, "#past-trip-#{past_trip.id}")
    end

    test "displays trip details including available tickets", %{conn: conn, admin: admin} do
      trip =
        trip_fixture(%{
          source_city: "Paris",
          destination_city: "London",
          departure_date: Date.utc_today() |> Date.add(10),
          arrival_date: Date.utc_today() |> Date.add(11),
          price: "199.99",
          available_tickets: 50,
          sold_tickets: 10,
          admin_id: admin.id
        })

      {:ok, view, html} = live(conn, ~p"/trips/my-trips")

      assert html =~ "€199.99"
      assert html =~ "Available: 40 / 50"
      assert html =~ Calendar.strftime(trip.departure_date, "%b %d, %Y")
      assert html =~ Calendar.strftime(trip.arrival_date, "%b %d, %Y")
    end

    test "displays Edit button for admin trips", %{conn: conn, admin: admin} do
      trip =
        trip_fixture(%{
          source_city: "Paris",
          destination_city: "London",
          departure_date: Date.utc_today() |> Date.add(10),
          arrival_date: Date.utc_today() |> Date.add(11),
          admin_id: admin.id
        })

      {:ok, view, html} = live(conn, ~p"/trips/my-trips")

      assert html =~ "Edit"
      assert html =~ "/trips/#{trip.id}/edit"
    end

    test "shows correct page title for admin", %{conn: conn} do
      {:ok, _view, html} = live(conn, ~p"/trips/my-trips")

      assert html =~ "My Trips"
      assert html =~ "Manage your created trips and offers"
    end
  end
end
