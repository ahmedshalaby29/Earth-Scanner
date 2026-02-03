defmodule AgileprojectWeb.TripLive.RoleAccessTest do
  use AgileprojectWeb.ConnCase

  import Phoenix.LiveViewTest
  import Agileproject.TripsFixtures
  alias Agileproject.{Accounts, Trips}

  describe "Trip creation - role-based access" do
    test "regular user is redirected from /trips/new with error message" do
      {:ok, user} =
        Accounts.register_user(%{
          "username" => "testuser",
          "email" => "user@example.com",
          "password" => "Password123",
          "password_confirmation" => "Password123",
          "name" => "Test",
          "last_name" => "User",
          "birthdate" => ~D[1990-01-01],
          "nationality" => "American",
          "address" => "123 Test St",
          "phone" => "+1234567890"
        })

      conn = build_conn() |> log_in_user(user)

      {:error, {:redirect, %{to: redirect_path}}} =
        live(conn, ~p"/trips/new")

      assert redirect_path == ~p"/trips"
    end

    test "admin can access /trips/new" do
      {:ok, admin} =
        Accounts.register_admin(
          %{
            "username" => "testadmin",
            "email" => "admin@example.com",
            "password" => "Password123",
            "password_confirmation" => "Password123",
            "name" => "Test",
            "last_name" => "Admin",
            "birthdate" => ~D[1990-01-01],
            "nationality" => "American",
            "address" => "123 Test St",
            "phone" => "+1234567890"
          },
          "ADMIN_SECRET_CODE"
        )

      conn = build_conn() |> log_in_user(admin)

      {:ok, view, _html} = live(conn, ~p"/trips/new")

      assert has_element?(view, "h1", "Create New Trip")
    end

    test "regular user sees error flash when redirected from /trips/new" do
      {:ok, user} =
        Accounts.register_user(%{
          "username" => "testuser",
          "email" => "user@example.com",
          "password" => "Password123",
          "password_confirmation" => "Password123",
          "name" => "Test",
          "last_name" => "User",
          "birthdate" => ~D[1990-01-01],
          "nationality" => "American",
          "address" => "123 Test St",
          "phone" => "+1234567890"
        })

      conn = build_conn() |> log_in_user(user)

      {:error, {:redirect, %{flash: flash}}} =
        live(conn, ~p"/trips/new")

      assert flash["error"] == "You are not authorized to create trips."
    end
  end

  describe "Trip editing - role-based access" do
    setup :register_and_log_in_admin

    test "regular user is redirected from trip edit page with error message", %{admin: admin} do
      {:ok, user} =
        Accounts.register_user(%{
          "username" => "testuser",
          "email" => "user@example.com",
          "password" => "Password123",
          "password_confirmation" => "Password123",
          "name" => "Test",
          "last_name" => "User",
          "birthdate" => ~D[1990-01-01],
          "nationality" => "American",
          "address" => "123 Test St",
          "phone" => "+1234567890"
        })

      tomorrow = Date.utc_today() |> Date.add(1)
      day_after = Date.utc_today() |> Date.add(2)

      {:ok, trip} =
        Trips.create_trip(admin.id, %{
          "source_city" => "Paris",
          "destination_city" => "London",
          "departure_date" => tomorrow,
          "arrival_date" => day_after,
          "price" => "99.99",
          "co2_degree" => "50.5",
          "transportation_mean" => "plane",
          "available_tickets" => 50
        })

      conn = build_conn() |> log_in_user(user)

      {:error, {:redirect, %{to: redirect_path, flash: flash}}} =
        live(conn, ~p"/trips/#{trip.id}/edit")

      assert redirect_path == ~p"/trips"
      assert flash["error"] == "You are not authorized to edit trips."
    end

    test "admin can access edit page for their own trip", %{conn: conn, admin: admin} do
      tomorrow = Date.utc_today() |> Date.add(1)
      day_after = Date.utc_today() |> Date.add(2)

      {:ok, trip} =
        Trips.create_trip(admin.id, %{
          "source_city" => "Paris",
          "destination_city" => "London",
          "departure_date" => tomorrow,
          "arrival_date" => day_after,
          "price" => "99.99",
          "co2_degree" => "50.5",
          "transportation_mean" => "plane",
          "available_tickets" => 50
        })

      {:ok, view, _html} = live(conn, ~p"/trips/#{trip.id}/edit")

      assert has_element?(view, "h1", "Edit Trip")
    end

    test "admin cannot edit another admin's trip", %{admin: admin1} do
      {:ok, admin2} =
        Accounts.register_admin(
          %{
            "username" => "admin2",
            "email" => "admin2@example.com",
            "password" => "Password123",
            "password_confirmation" => "Password123",
            "name" => "Admin",
            "last_name" => "Two",
            "birthdate" => ~D[1990-01-01],
            "nationality" => "American",
            "address" => "123 Test St",
            "phone" => "+1234567890"
          },
          "ADMIN_SECRET_CODE"
        )

      tomorrow = Date.utc_today() |> Date.add(1)
      day_after = Date.utc_today() |> Date.add(2)

      {:ok, trip} =
        Trips.create_trip(admin2.id, %{
          "source_city" => "Paris",
          "destination_city" => "London",
          "departure_date" => tomorrow,
          "arrival_date" => day_after,
          "price" => "99.99",
          "co2_degree" => "50.5",
          "transportation_mean" => "plane",
          "available_tickets" => 50
        })

      conn = build_conn() |> log_in_user(admin1)

      {:error, {:redirect, %{to: redirect_path, flash: flash}}} =
        live(conn, ~p"/trips/#{trip.id}/edit")

      assert redirect_path == ~p"/trips"
      assert flash["error"] == "You are not authorized to edit this trip."
    end
  end

  describe "Trip index page - UI restrictions" do
    test "regular user does not see 'Create New Trip' button" do
      {:ok, user} =
        Accounts.register_user(%{
          "username" => "testuser",
          "email" => "user@example.com",
          "password" => "Password123",
          "password_confirmation" => "Password123",
          "name" => "Test",
          "last_name" => "User",
          "birthdate" => ~D[1990-01-01],
          "nationality" => "American",
          "address" => "123 Test St",
          "phone" => "+1234567890"
        })

      conn = build_conn() |> log_in_user(user)

      {:ok, view, _html} = live(conn, ~p"/trips")

      refute has_element?(view, "a", "Create New Trip")
    end

    test "admin sees 'Create New Trip' button" do
      {:ok, admin} =
        Accounts.register_admin(
          %{
            "username" => "testadmin",
            "email" => "admin@example.com",
            "password" => "Password123",
            "password_confirmation" => "Password123",
            "name" => "Test",
            "last_name" => "Admin",
            "birthdate" => ~D[1990-01-01],
            "nationality" => "American",
            "address" => "123 Test St",
            "phone" => "+1234567890"
          },
          "ADMIN_SECRET_CODE"
        )

      conn = build_conn() |> log_in_user(admin)

      {:ok, view, _html} = live(conn, ~p"/trips")

      assert has_element?(view, "a", "Create New Trip")
    end
  end

  describe "Trip show page - UI restrictions" do
    setup :register_and_log_in_admin

    test "regular user does not see edit button on trip details", %{admin: admin} do
      {:ok, user} =
        Accounts.register_user(%{
          "username" => "testuser",
          "email" => "user@example.com",
          "password" => "Password123",
          "password_confirmation" => "Password123",
          "name" => "Test",
          "last_name" => "User",
          "birthdate" => ~D[1990-01-01],
          "nationality" => "American",
          "address" => "123 Test St",
          "phone" => "+1234567890"
        })

      tomorrow = Date.utc_today() |> Date.add(1)
      day_after = Date.utc_today() |> Date.add(2)

      {:ok, trip} =
        Trips.create_trip(admin.id, %{
          "source_city" => "Paris",
          "destination_city" => "London",
          "departure_date" => tomorrow,
          "arrival_date" => day_after,
          "price" => "99.99",
          "co2_degree" => "50.5",
          "transportation_mean" => "plane",
          "available_tickets" => 50
        })

      conn = build_conn() |> log_in_user(user)

      {:ok, view, _html} = live(conn, ~p"/trips/#{trip.id}")

      refute has_element?(view, "a", "Edit")
      refute has_element?(view, "button", "Delete")
    end

    test "admin sees edit and delete buttons on their own trip", %{conn: conn, admin: admin} do
      tomorrow = Date.utc_today() |> Date.add(1)
      day_after = Date.utc_today() |> Date.add(2)

      {:ok, trip} =
        Trips.create_trip(admin.id, %{
          "source_city" => "Paris",
          "destination_city" => "London",
          "departure_date" => tomorrow,
          "arrival_date" => day_after,
          "price" => "99.99",
          "co2_degree" => "50.5",
          "transportation_mean" => "plane",
          "available_tickets" => 50
        })

      {:ok, view, _html} = live(conn, ~p"/trips/#{trip.id}")

      assert has_element?(view, "a", "Edit")
      assert has_element?(view, "button", "Delete")
    end

    test "admin does not see edit/delete buttons on another admin's trip", %{admin: admin1} do
      {:ok, admin2} =
        Accounts.register_admin(
          %{
            "username" => "admin2",
            "email" => "admin2@example.com",
            "password" => "Password123",
            "password_confirmation" => "Password123",
            "name" => "Admin",
            "last_name" => "Two",
            "birthdate" => ~D[1990-01-01],
            "nationality" => "American",
            "address" => "123 Test St",
            "phone" => "+1234567890"
          },
          "ADMIN_SECRET_CODE"
        )

      tomorrow = Date.utc_today() |> Date.add(1)
      day_after = Date.utc_today() |> Date.add(2)

      {:ok, trip} =
        Trips.create_trip(admin2.id, %{
          "source_city" => "Paris",
          "destination_city" => "London",
          "departure_date" => tomorrow,
          "arrival_date" => day_after,
          "price" => "99.99",
          "co2_degree" => "50.5",
          "transportation_mean" => "plane",
          "available_tickets" => 50
        })

      conn = build_conn() |> log_in_user(admin1)

      # Admin cannot view another admin's trip - should be redirected
      {:error, {:redirect, %{to: redirect_path, flash: flash}}} = live(conn, ~p"/trips/#{trip.id}")
      assert redirect_path == "/trips"
      assert flash["error"] == "You are not authorized to view this trip."
    end
  end

  describe "FR-25: Unauthorized Access Restriction" do
    test "unauthenticated user is redirected to login from /trips" do
      conn = build_conn()

      {:error, {:redirect, %{to: redirect_path, flash: flash}}} = live(conn, ~p"/trips")

      assert redirect_path == ~p"/login"
      assert flash["error"] == "You must be logged in to access this page."
    end

    test "unauthenticated user is redirected to login from /trips/new" do
      conn = build_conn()

      {:error, {:redirect, %{to: redirect_path, flash: flash}}} = live(conn, ~p"/trips/new")

      assert redirect_path == ~p"/login"
      assert flash["error"] == "You must be logged in to access this page."
    end

    test "unauthenticated user is redirected to login from /trips/past" do
      conn = build_conn()

      {:error, {:redirect, %{to: redirect_path, flash: flash}}} = live(conn, ~p"/trips/past")

      assert redirect_path == ~p"/login"
      assert flash["error"] == "You must be logged in to access this page."
    end

    test "unauthenticated user is redirected to login from /trips/my-trips" do
      conn = build_conn()

      {:error, {:redirect, %{to: redirect_path, flash: flash}}} = live(conn, ~p"/trips/my-trips")

      assert redirect_path == ~p"/login"
      assert flash["error"] == "You must be logged in to access this page."
    end

    test "unauthenticated user is redirected to login from /trips/:id" do
      conn = build_conn()
      trip = trip_fixture()

      {:error, {:redirect, %{to: redirect_path, flash: flash}}} = live(conn, ~p"/trips/#{trip.id}")

      assert redirect_path == ~p"/login"
      assert flash["error"] == "You must be logged in to access this page."
    end

    test "unauthenticated user is redirected to login from /trips/:id/edit" do
      conn = build_conn()
      trip = trip_fixture()

      {:error, {:redirect, %{to: redirect_path, flash: flash}}} = live(conn, ~p"/trips/#{trip.id}/edit")

      assert redirect_path == ~p"/login"
      assert flash["error"] == "You must be logged in to access this page."
    end

    test "unauthenticated user is redirected to login from /profile/edit" do
      conn = build_conn()

      {:error, {:redirect, %{to: redirect_path, flash: flash}}} = live(conn, ~p"/profile/edit")

      assert redirect_path == ~p"/login"
      assert flash["error"] == "You must be logged in to access this page."
    end

    test "unauthenticated user is redirected to login from /profile/delete" do
      conn = build_conn()

      {:error, {:redirect, %{to: redirect_path, flash: flash}}} = live(conn, ~p"/profile/delete")

      assert redirect_path == ~p"/login"
      assert flash["error"] == "You must be logged in to access this page."
    end

    test "authenticated user can access protected routes" do
      {:ok, user} =
        Accounts.register_user(%{
          "username" => "testuser",
          "email" => "user@example.com",
          "password" => "Password123",
          "password_confirmation" => "Password123",
          "name" => "Test",
          "last_name" => "User",
          "birthdate" => ~D[1990-01-01],
          "nationality" => "American",
          "address" => "123 Test St",
          "phone" => "+1234567890"
        })

      conn = build_conn() |> log_in_user(user)

      # Should be able to access trips index
      {:ok, _view, html} = live(conn, ~p"/trips")
      assert html =~ "Available Trips"

      # Should be able to access my trips
      {:ok, _view, html} = live(conn, ~p"/trips/my-trips")
      assert html =~ "My Trips" || html =~ "Manage your"
    end
  end
end
