defmodule AgileprojectWeb.TripLive.EditTest do
  use AgileprojectWeb.ConnCase

  import Phoenix.LiveViewTest
  import Agileproject.TripsFixtures
  import Agileproject.AccountsFixtures

  describe "Edit Trip - Authorization" do
    setup :register_and_log_in_admin

    test "redirects non-admin users", %{conn: conn} do
      user = user_fixture()
      conn = log_in_user(conn, user)
      trip = trip_fixture()

      assert {:error, {:redirect, %{to: "/trips"}}} =
               live(conn, ~p"/trips/#{trip.id}/edit")
    end

    test "redirects admin trying to edit trip created by another admin", %{
      conn: conn,
      admin: _admin
    } do
      other_admin = admin_fixture()
      trip = trip_fixture(admin_id: other_admin.id)

      assert {:error, {:redirect, %{to: "/trips"}}} =
               live(conn, ~p"/trips/#{trip.id}/edit")
    end

    test "allows admin to access edit page for their own trip", %{conn: conn, admin: admin} do
      tomorrow = Date.utc_today() |> Date.add(1)
      day_after = Date.utc_today() |> Date.add(2)

      trip =
        trip_fixture(%{
          admin_id: admin.id,
          departure_date: tomorrow,
          arrival_date: day_after
        })

      {:ok, _view, html} = live(conn, ~p"/trips/#{trip.id}/edit")

      assert html =~ "Edit Trip"
      assert html =~ trip.source_city
      assert html =~ trip.destination_city
    end
  end

  describe "Edit Trip - Date Validation" do
    setup :register_and_log_in_admin

    test "redirects when trying to edit trip that has already taken place", %{
      conn: conn,
      admin: admin
    } do
      yesterday = Date.utc_today() |> Date.add(-1)
      today = Date.utc_today()

      trip =
        trip_fixture(%{
          admin_id: admin.id,
          departure_date: yesterday,
          arrival_date: today
        })

      trip_id = trip.id
      redirect_path = "/trips/#{trip_id}"

      assert {:error, {:redirect, %{to: ^redirect_path}}} =
               live(conn, ~p"/trips/#{trip_id}/edit")
    end

    test "allows editing trip that hasn't taken place yet", %{conn: conn, admin: admin} do
      tomorrow = Date.utc_today() |> Date.add(1)
      day_after = Date.utc_today() |> Date.add(2)

      trip =
        trip_fixture(%{
          admin_id: admin.id,
          departure_date: tomorrow,
          arrival_date: day_after
        })

      {:ok, _view, _html} = live(conn, ~p"/trips/#{trip.id}/edit")
    end
  end

  describe "Edit Trip - Form Display" do
    setup :register_and_log_in_admin

    test "displays form pre-filled with current trip values", %{conn: conn, admin: admin} do
      tomorrow = Date.utc_today() |> Date.add(1)
      day_after = Date.utc_today() |> Date.add(2)

      trip =
        trip_fixture(%{
          admin_id: admin.id,
          source_city: "Paris",
          destination_city: "London",
          departure_date: tomorrow,
          arrival_date: day_after,
          price: "150.50",
          co2_degree: "75.25",
          transportation_mean: "train",
          available_tickets: 30
        })

      {:ok, view, _html} = live(conn, ~p"/trips/#{trip.id}/edit")

      assert has_element?(view, "#trip-edit-form")
      assert has_element?(view, "input[name='trip[source_city]'][value='Paris']")
      assert has_element?(view, "input[name='trip[destination_city]'][value='London']")
      assert has_element?(view, "select[name='trip[transportation_mean]']")
    end
  end

  describe "Edit Trip - Validation" do
    setup :register_and_log_in_admin

    test "validates required fields on form change", %{conn: conn, admin: admin} do
      tomorrow = Date.utc_today() |> Date.add(1)
      day_after = Date.utc_today() |> Date.add(2)

      trip =
        trip_fixture(%{
          admin_id: admin.id,
          departure_date: tomorrow,
          arrival_date: day_after
        })

      {:ok, view, _html} = live(conn, ~p"/trips/#{trip.id}/edit")

      # Clear a required field
      html =
        view
        |> form("#trip-edit-form", trip: %{source_city: ""})
        |> render_change()

      # Check for error message in the rendered HTML (HTML entity or plain text)
      assert html =~ "can&#39;t be blank" or html =~ "can't be blank"
    end

    test "shows validation error for missing required field on save", %{
      conn: conn,
      admin: admin
    } do
      tomorrow = Date.utc_today() |> Date.add(1)
      day_after = Date.utc_today() |> Date.add(2)

      trip =
        trip_fixture(%{
          admin_id: admin.id,
          departure_date: tomorrow,
          arrival_date: day_after
        })

      {:ok, view, _html} = live(conn, ~p"/trips/#{trip.id}/edit")

      # Submit form with missing required field
      result =
        view
        |> form("#trip-edit-form", trip: %{source_city: ""})
        |> render_submit()

      assert result =~ "can&#39;t be blank"
    end

    test "validates price is greater than 0", %{conn: conn, admin: admin} do
      tomorrow = Date.utc_today() |> Date.add(1)
      day_after = Date.utc_today() |> Date.add(2)

      trip =
        trip_fixture(%{
          admin_id: admin.id,
          departure_date: tomorrow,
          arrival_date: day_after
        })

      {:ok, view, _html} = live(conn, ~p"/trips/#{trip.id}/edit")

      result =
        view
        |> form("#trip-edit-form", trip: %{price: "-10"})
        |> render_submit()

      assert result =~ "must be greater than 0"
    end

    test "validates CO2 is 0 or greater", %{conn: conn, admin: admin} do
      tomorrow = Date.utc_today() |> Date.add(1)
      day_after = Date.utc_today() |> Date.add(2)

      trip =
        trip_fixture(%{
          admin_id: admin.id,
          departure_date: tomorrow,
          arrival_date: day_after
        })

      {:ok, view, _html} = live(conn, ~p"/trips/#{trip.id}/edit")

      result =
        view
        |> form("#trip-edit-form", trip: %{co2_degree: "-5"})
        |> render_submit()

      assert result =~ "must be 0 or greater"
    end

    test "validates departure date is not in the past", %{conn: conn, admin: admin} do
      tomorrow = Date.utc_today() |> Date.add(1)
      day_after = Date.utc_today() |> Date.add(2)
      yesterday = Date.utc_today() |> Date.add(-1)

      trip =
        trip_fixture(%{
          admin_id: admin.id,
          departure_date: tomorrow,
          arrival_date: day_after
        })

      {:ok, view, _html} = live(conn, ~p"/trips/#{trip.id}/edit")

      result =
        view
        |> form("#trip-edit-form",
          trip: %{departure_date: Date.to_iso8601(yesterday)}
        )
        |> render_submit()

      assert result =~ "cannot be in the past"
    end
  end

  describe "Edit Trip - Successful Update" do
    setup :register_and_log_in_admin

    test "successfully updates trip with valid data", %{conn: conn, admin: admin} do
      tomorrow = Date.utc_today() |> Date.add(1)
      day_after = Date.utc_today() |> Date.add(2)
      next_week = Date.utc_today() |> Date.add(7)
      week_after = Date.utc_today() |> Date.add(8)

      trip =
        trip_fixture(%{
          admin_id: admin.id,
          source_city: "Paris",
          destination_city: "London",
          departure_date: tomorrow,
          arrival_date: day_after,
          price: "100.00",
          co2_degree: "50.0",
          transportation_mean: "plane",
          available_tickets: 50
        })

      {:ok, view, _html} = live(conn, ~p"/trips/#{trip.id}/edit")

      updated_params = %{
        source_city: "Berlin",
        destination_city: "Munich",
        departure_date: Date.to_iso8601(next_week),
        arrival_date: Date.to_iso8601(week_after),
        price: "200.00",
        co2_degree: "75.5",
        transportation_mean: "train",
        available_tickets: "60"
      }

      assert {:error, {:live_redirect, %{to: "/trips/" <> _trip_id}}} =
               view
               |> form("#trip-edit-form", trip: updated_params)
               |> render_submit()

      # Verify the trip was updated in the database
      updated_trip = Agileproject.Trips.get_trip!(trip.id)
      assert updated_trip.source_city == "Berlin"
      assert updated_trip.destination_city == "Munich"
      assert updated_trip.price == Decimal.new("200.00")
      assert Decimal.equal?(updated_trip.co2_degree, Decimal.new("75.5"))
      assert updated_trip.transportation_mean == "train"
      assert updated_trip.available_tickets == 60
    end

    test "updates trip and reflects changes in trip list", %{conn: conn, admin: admin} do
      tomorrow = Date.utc_today() |> Date.add(1)
      day_after = Date.utc_today() |> Date.add(2)

      trip =
        trip_fixture(%{
          admin_id: admin.id,
          source_city: "Paris",
          destination_city: "London",
          departure_date: tomorrow,
          arrival_date: day_after
        })

      {:ok, view, _html} = live(conn, ~p"/trips/#{trip.id}/edit")

      updated_params = %{
        source_city: "Madrid",
        destination_city: "Barcelona",
        departure_date: Date.to_iso8601(tomorrow),
        arrival_date: Date.to_iso8601(day_after),
        price: "150.00",
        co2_degree: "60.0",
        transportation_mean: "bus",
        available_tickets: "40"
      }

      view
      |> form("#trip-edit-form", trip: updated_params)
      |> render_submit()

      # Check trip list shows updated values
      {:ok, _index_view, index_html} = live(conn, ~p"/trips")
      assert index_html =~ "Madrid"
      assert index_html =~ "Barcelona"
    end

    test "updates trip and reflects changes in trip detail view", %{conn: conn, admin: admin} do
      tomorrow = Date.utc_today() |> Date.add(1)
      day_after = Date.utc_today() |> Date.add(2)

      trip =
        trip_fixture(%{
          admin_id: admin.id,
          source_city: "Paris",
          destination_city: "London",
          departure_date: tomorrow,
          arrival_date: day_after,
          price: "100.00",
          co2_degree: "50.0"
        })

      {:ok, view, _html} = live(conn, ~p"/trips/#{trip.id}/edit")

      updated_params = %{
        source_city: "Rome",
        destination_city: "Venice",
        departure_date: Date.to_iso8601(tomorrow),
        arrival_date: Date.to_iso8601(day_after),
        price: "175.50",
        co2_degree: "65.25",
        transportation_mean: "train",
        available_tickets: "25"
      }

      view
      |> form("#trip-edit-form", trip: updated_params)
      |> render_submit()

      # Check trip detail view shows updated values
      {:ok, _show_view, show_html} = live(conn, ~p"/trips/#{trip.id}")
      assert show_html =~ "Rome"
      assert show_html =~ "Venice"
      assert show_html =~ "€175.50"
      assert show_html =~ "65.25"
    end

    test "preserves admin_id when updating trip", %{conn: conn, admin: admin} do
      tomorrow = Date.utc_today() |> Date.add(1)
      day_after = Date.utc_today() |> Date.add(2)

      trip =
        trip_fixture(%{
          admin_id: admin.id,
          departure_date: tomorrow,
          arrival_date: day_after
        })

      {:ok, view, _html} = live(conn, ~p"/trips/#{trip.id}/edit")

      updated_params = %{
        source_city: "Updated City",
        destination_city: "Updated Destination",
        departure_date: Date.to_iso8601(tomorrow),
        arrival_date: Date.to_iso8601(day_after),
        price: "120.00",
        co2_degree: "55.0",
        transportation_mean: "bus",
        available_tickets: "35"
      }

      view
      |> form("#trip-edit-form", trip: updated_params)
      |> render_submit()

      # Verify admin_id is preserved
      updated_trip = Agileproject.Trips.get_trip!(trip.id)
      assert updated_trip.admin_id == admin.id
    end
  end
end
