defmodule AgileprojectWeb.TripLive.RecommendPriceTest do
  use AgileprojectWeb.ConnCase

  import Phoenix.LiveViewTest
  import Agileproject.AccountsFixtures
  import Agileproject.TripsFixtures

  describe "Recommend Price on New Trip Page" do
    setup do
      admin = admin_fixture()
      %{admin: admin}
    end

    # AC-FR10-IT-01: Recommend button exists on new trip page
    test "displays recommend price button on new trip form", %{conn: conn, admin: admin} do
      conn = log_in_user(conn, admin)
      {:ok, view, html} = live(conn, ~p"/trips/new")

      assert html =~ "Recommend"
      assert has_element?(view, "#recommend-price-btn")
    end

    # AC-FR10-IT-02: Clicking recommend with similar trips shows recommended price
    test "clicking recommend button with similar trips displays recommended price", %{
      conn: conn,
      admin: admin
    } do
      # Create similar trips
      trip_fixture(%{
        admin_id: admin.id,
        transportation_mean: "plane",
        departure_date: ~D[2025-06-01],
        arrival_date: ~D[2025-06-06],
        # duration_days will be 5
        price: Decimal.new("100.00")
      })

      trip_fixture(%{
        admin_id: admin.id,
        transportation_mean: "plane",
        departure_date: ~D[2025-07-01],
        arrival_date: ~D[2025-07-06],
        # duration_days will be 5
        price: Decimal.new("200.00")
      })

      conn = log_in_user(conn, admin)
      {:ok, view, _html} = live(conn, ~p"/trips/new")

      # Fill in form fields
      view
      |> form("#trip-form",
        trip: %{
          "transportation_mean" => "plane",
          "departure_date" => "2025-08-01",
          "arrival_date" => "2025-08-06",
          # 5 days duration
          "source_city" => "Paris",
          "destination_city" => "London",
          "co2_degree" => "50.5",
          "available_tickets" => "10"
        }
      )
      |> render_change()

      # Click recommend button
      html = view |> element("#recommend-price-btn") |> render_click()

      # Should display recommended price (average of 100 and 200 = 150.00)
      assert html =~ "Recommended Price"
      assert html =~ "€150.00"
      assert has_element?(view, "#recommended-price-display")
    end

    # AC-FR10-IT-03: Clicking recommend without similar trips shows message
    test "clicking recommend button without similar trips shows no similar trips message", %{
      conn: conn,
      admin: admin
    } do
      conn = log_in_user(conn, admin)
      {:ok, view, _html} = live(conn, ~p"/trips/new")

      # Fill in form fields
      view
      |> form("#trip-form",
        trip: %{
          "transportation_mean" => "bus",
          "departure_date" => "2025-08-01",
          "arrival_date" => "2025-08-06",
          "source_city" => "Paris",
          "destination_city" => "London",
          "co2_degree" => "30.0",
          "available_tickets" => "10"
        }
      )
      |> render_change()

      # Click recommend button
      html = view |> element("#recommend-price-btn") |> render_click()

      # Should show no similar trips message
      assert html =~ "No similar trips found"
      assert has_element?(view, "#no-similar-trips")
    end

    # AC-FR10-IT-04: Admin can manually enter different price after seeing recommendation
    test "admin can ignore recommendation and enter their own price", %{
      conn: conn,
      admin: admin
    } do
      # Create similar trip
      trip_fixture(%{
        admin_id: admin.id,
        transportation_mean: "train",
        departure_date: ~D[2025-06-01],
        arrival_date: ~D[2025-06-04],
        price: Decimal.new("75.00")
      })

      conn = log_in_user(conn, admin)
      {:ok, view, _html} = live(conn, ~p"/trips/new")

      # Fill in form
      view
      |> form("#trip-form",
        trip: %{
          "transportation_mean" => "train",
          "departure_date" => "2025-08-01",
          "arrival_date" => "2025-08-04",
          "source_city" => "Madrid",
          "destination_city" => "Barcelona",
          "co2_degree" => "20.0",
          "available_tickets" => "15"
        }
      )
      |> render_change()

      # Click recommend
      html = view |> element("#recommend-price-btn") |> render_click()
      assert html =~ "€75.00"

      # Admin can still enter their own price
      view
      |> form("#trip-form",
        trip: %{
          "price" => "99.99"
        }
      )
      |> render_change()

      # Verify the manually entered price is in the form
      html = render(view)
      assert html =~ ~s(value="99.99")
    end

    # AC-FR10-IT-05: Recommendation includes trips with similar duration (±1 day)
    test "recommendation includes trips with duration within ±1 day", %{
      conn: conn,
      admin: admin
    } do
      # Create trips with different durations around target of 5 days
      trip_fixture(%{
        admin_id: admin.id,
        transportation_mean: "bus",
        departure_date: ~D[2025-06-01],
        arrival_date: ~D[2025-06-05],
        # 4 days
        price: Decimal.new("40.00")
      })

      trip_fixture(%{
        admin_id: admin.id,
        transportation_mean: "bus",
        departure_date: ~D[2025-07-01],
        arrival_date: ~D[2025-07-06],
        # 5 days
        price: Decimal.new("50.00")
      })

      trip_fixture(%{
        admin_id: admin.id,
        transportation_mean: "bus",
        departure_date: ~D[2025-08-01],
        arrival_date: ~D[2025-08-07],
        # 6 days
        price: Decimal.new("60.00")
      })

      conn = log_in_user(conn, admin)
      {:ok, view, _html} = live(conn, ~p"/trips/new")

      view
      |> form("#trip-form",
        trip: %{
          "transportation_mean" => "bus",
          "departure_date" => "2025-09-01",
          "arrival_date" => "2025-09-06",
          # 5 days
          "source_city" => "Berlin",
          "destination_city" => "Munich",
          "co2_degree" => "25.0",
          "available_tickets" => "20"
        }
      )
      |> render_change()

      html = view |> element("#recommend-price-btn") |> render_click()

      # Average: (40 + 50 + 60) / 3 = 50.00
      assert html =~ "€50.00"
    end

    # AC-FR10-IT-06: Recommendation excludes trips with different transportation
    test "recommendation excludes trips with different transportation mean", %{
      conn: conn,
      admin: admin
    } do
      # Create trips with different transportation
      trip_fixture(%{
        admin_id: admin.id,
        transportation_mean: "plane",
        departure_date: ~D[2025-06-01],
        arrival_date: ~D[2025-06-04],
        price: Decimal.new("200.00")
      })

      trip_fixture(%{
        admin_id: admin.id,
        transportation_mean: "bus",
        departure_date: ~D[2025-07-01],
        arrival_date: ~D[2025-07-04],
        price: Decimal.new("50.00")
      })

      conn = log_in_user(conn, admin)
      {:ok, view, _html} = live(conn, ~p"/trips/new")

      view
      |> form("#trip-form",
        trip: %{
          "transportation_mean" => "plane",
          "departure_date" => "2025-08-01",
          "arrival_date" => "2025-08-04",
          "source_city" => "Tokyo",
          "destination_city" => "Osaka",
          "co2_degree" => "100.0",
          "available_tickets" => "50"
        }
      )
      |> render_change()

      html = view |> element("#recommend-price-btn") |> render_click()

      # Should only use plane trip (200.00), not bus
      assert html =~ "€200.00"
      refute html =~ "€50.00"
    end
  end

  describe "Recommend Price on Edit Trip Page" do
    setup do
      admin = admin_fixture()
      %{admin: admin}
    end

    # AC-FR10-IT-07: Recommend button exists on edit trip page
    test "displays recommend price button on edit trip form", %{conn: conn, admin: admin} do
      trip =
        trip_fixture(%{
          admin_id: admin.id,
          departure_date: Date.add(Date.utc_today(), 10),
          arrival_date: Date.add(Date.utc_today(), 15)
        })

      conn = log_in_user(conn, admin)
      {:ok, view, html} = live(conn, ~p"/trips/#{trip.id}/edit")

      assert html =~ "Recommend"
      assert has_element?(view, "#recommend-price-btn")
    end

    # AC-FR10-IT-08: Clicking recommend on edit page works correctly
    test "clicking recommend button on edit page displays recommended price", %{
      conn: conn,
      admin: admin
    } do
      # Create similar trips with 4-day duration
      trip_fixture(%{
        admin_id: admin.id,
        transportation_mean: "train",
        departure_date: Date.add(Date.utc_today(), 20),
        arrival_date: Date.add(Date.utc_today(), 24),
        price: Decimal.new("80.00")
      })

      trip_fixture(%{
        admin_id: admin.id,
        transportation_mean: "train",
        departure_date: Date.add(Date.utc_today(), 30),
        arrival_date: Date.add(Date.utc_today(), 34),
        price: Decimal.new("120.00")
      })

      # Create trip to edit with same 4-day duration
      trip_to_edit =
        trip_fixture(%{
          admin_id: admin.id,
          transportation_mean: "train",
          departure_date: Date.add(Date.utc_today(), 10),
          arrival_date: Date.add(Date.utc_today(), 14),
          price: Decimal.new("50.00")
        })

      conn = log_in_user(conn, admin)
      {:ok, view, _html} = live(conn, ~p"/trips/#{trip_to_edit.id}/edit")

      # Click recommend button (form already has correct values from trip_to_edit)
      html = view |> element("#recommend-price-btn") |> render_click()

      # Should display recommended price (average of 80 + 120 = 100.00)
      # Note: The trip being edited (50.00) is excluded from the recommendation
      assert html =~ "Recommended Price"
      assert html =~ "€100.00"
      assert has_element?(view, "#recommended-price-display")
    end
  end

  describe "Recommend Price - Non-admin Users" do
    # AC-FR10-IT-09: Regular users cannot access trip creation page
    test "regular users cannot access new trip page", %{conn: conn} do
      user = user_fixture()
      conn = log_in_user(conn, user)

      assert {:error, {:redirect, %{to: "/trips"}}} = live(conn, ~p"/trips/new")
    end
  end
end
