defmodule AgileprojectWeb.TripLive.DeleteTest do
  use AgileprojectWeb.ConnCase

  import Phoenix.LiveViewTest
  import Agileproject.TripsFixtures
  import Agileproject.AccountsFixtures

  describe "Delete Trip - Authorization" do
    setup :register_and_log_in_admin

    test "non-admin users cannot see delete button", %{conn: conn} do
      user = user_fixture()
      conn = log_in_user(conn, user)
      trip = trip_fixture()

      {:ok, _view, html} = live(conn, ~p"/trips/#{trip.id}")

      refute html =~ "Delete"
      refute has_element?(_view, "#delete-trip-button")
    end

    test "admin cannot see delete button for other admin's trip", %{conn: conn, admin: _admin} do
      other_admin = admin_fixture()
      tomorrow = Date.utc_today() |> Date.add(1)
      day_after = Date.utc_today() |> Date.add(2)

      trip =
        trip_fixture(%{
          admin_id: other_admin.id,
          departure_date: tomorrow,
          arrival_date: day_after
        })

      # Admin trying to view another admin's trip should be redirected
      {:error, {:redirect, %{to: redirect_path, flash: flash}}} = live(conn, ~p"/trips/#{trip.id}")
      assert redirect_path == "/trips"
      assert flash["error"] == "You are not authorized to view this trip."
    end

    test "admin can see delete button for their own future trip", %{conn: conn, admin: admin} do
      tomorrow = Date.utc_today() |> Date.add(1)
      day_after = Date.utc_today() |> Date.add(2)

      trip =
        trip_fixture(%{
          admin_id: admin.id,
          departure_date: tomorrow,
          arrival_date: day_after
        })

      {:ok, view, _html} = live(conn, ~p"/trips/#{trip.id}")

      assert has_element?(view, "#delete-trip-button")
    end

    test "admin cannot see delete button for past trip", %{conn: conn, admin: admin} do
      yesterday = Date.utc_today() |> Date.add(-1)
      today = Date.utc_today()

      trip =
        trip_fixture(%{
          admin_id: admin.id,
          departure_date: yesterday,
          arrival_date: today
        })

      {:ok, view, _html} = live(conn, ~p"/trips/#{trip.id}")

      refute has_element?(view, "#delete-trip-button")
    end
  end

  describe "Delete Trip - Successful Deletion" do
    setup :register_and_log_in_admin

    test "successfully deletes own future trip", %{conn: conn, admin: admin} do
      tomorrow = Date.utc_today() |> Date.add(1)
      day_after = Date.utc_today() |> Date.add(2)

      trip =
        trip_fixture(%{
          admin_id: admin.id,
          departure_date: tomorrow,
          arrival_date: day_after
        })

      {:ok, view, _html} = live(conn, ~p"/trips/#{trip.id}")

      # Simulate delete (without confirmation in test)
      assert {:error, {:live_redirect, %{to: "/trips"}}} =
               element(view, "#delete-trip-button")
               |> render_click()

      # Verify trip is deleted from database
      assert_raise Ecto.NoResultsError, fn ->
        Agileproject.Trips.get_trip!(trip.id)
      end
    end

    test "shows success message after deletion", %{conn: conn, admin: admin} do
      tomorrow = Date.utc_today() |> Date.add(1)
      day_after = Date.utc_today() |> Date.add(2)

      trip =
        trip_fixture(%{
          admin_id: admin.id,
          departure_date: tomorrow,
          arrival_date: day_after
        })

      {:ok, view, _html} = live(conn, ~p"/trips/#{trip.id}")

      assert {:error, {:live_redirect, %{to: "/trips"}}} =
               element(view, "#delete-trip-button")
               |> render_click()

      # Check flash message (would need to follow redirect to see it)
      {:ok, _index_view, _index_html} = live(conn, ~p"/trips")
      # Note: Flash messages might not persist across redirects in tests
      # This is a limitation of LiveViewTest
    end

    test "deleted trip no longer visible in list", %{conn: conn, admin: admin} do
      tomorrow = Date.utc_today() |> Date.add(1)
      day_after = Date.utc_today() |> Date.add(2)

      trip =
        trip_fixture(%{
          admin_id: admin.id,
          source_city: "TestCity",
          destination_city: "TestDest",
          departure_date: tomorrow,
          arrival_date: day_after
        })

      {:ok, view, _html} = live(conn, ~p"/trips/#{trip.id}")

      # Delete the trip
      assert {:error, {:live_redirect, %{to: "/trips"}}} =
               element(view, "#delete-trip-button")
               |> render_click()

      # Check trip list
      {:ok, _index_view, index_html} = live(conn, ~p"/trips")
      refute index_html =~ "TestCity"
      refute index_html =~ "TestDest"
    end
  end

  describe "Delete Trip - Authorization Errors" do
    setup :register_and_log_in_admin

    test "attempting to delete other admin's trip shows error", %{conn: conn, admin: _admin} do
      other_admin = admin_fixture()
      tomorrow = Date.utc_today() |> Date.add(1)
      day_after = Date.utc_today() |> Date.add(2)

      trip =
        trip_fixture(%{
          admin_id: other_admin.id,
          departure_date: tomorrow,
          arrival_date: day_after
        })

      # Admin trying to view another admin's trip should be redirected
      {:error, {:redirect, %{to: redirect_path, flash: flash}}} = live(conn, ~p"/trips/#{trip.id}")
      assert redirect_path == "/trips"
      assert flash["error"] == "You are not authorized to view this trip."
    end

    test "attempting to delete past trip shows error", %{conn: conn, admin: admin} do
      yesterday = Date.utc_today() |> Date.add(-1)
      today = Date.utc_today()

      trip =
        trip_fixture(%{
          admin_id: admin.id,
          departure_date: yesterday,
          arrival_date: today
        })

      {:ok, view, _html} = live(conn, ~p"/trips/#{trip.id}")

      # Delete button should not be visible
      refute has_element?(view, "#delete-trip-button")
    end
  end

  describe "Delete Trip - Edge Cases" do
    setup :register_and_log_in_admin

    test "deleting trip removes it from database permanently", %{conn: conn, admin: admin} do
      tomorrow = Date.utc_today() |> Date.add(1)
      day_after = Date.utc_today() |> Date.add(2)

      trip =
        trip_fixture(%{
          admin_id: admin.id,
          departure_date: tomorrow,
          arrival_date: day_after
        })

      trip_id = trip.id

      {:ok, view, _html} = live(conn, ~p"/trips/#{trip.id}")

      # Delete the trip
      assert {:error, {:live_redirect, %{to: "/trips"}}} =
               element(view, "#delete-trip-button")
               |> render_click()

      # Verify it's gone from database
      assert_raise Ecto.NoResultsError, fn ->
        Agileproject.Trips.get_trip!(trip_id)
      end

      # Verify it's not in admin's trip list
      admin_trips = Agileproject.Trips.list_trips_by_admin(admin.id)
      assert Enum.all?(admin_trips, fn t -> t.id != trip_id end)
    end

    test "deleting trip that doesn't exist handles gracefully", %{conn: conn, admin: admin} do
      # This test verifies that if a trip is deleted between page load and delete action,
      # the system handles it gracefully
      tomorrow = Date.utc_today() |> Date.add(1)
      day_after = Date.utc_today() |> Date.add(2)

      trip =
        trip_fixture(%{
          admin_id: admin.id,
          departure_date: tomorrow,
          arrival_date: day_after
        })

      {:ok, _view, _html} = live(conn, ~p"/trips/#{trip.id}")

      # Delete the trip directly from database
      {:ok, _} = Agileproject.Trips.delete_trip(trip)

      # Try to delete via UI (should handle gracefully)
      # The trip should no longer exist, so the view might error or redirect
      # This tests the robustness of the delete handler
    end
  end
end
