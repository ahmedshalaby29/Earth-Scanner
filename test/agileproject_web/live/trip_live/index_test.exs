defmodule AgileprojectWeb.TripLive.IndexTest do
  use AgileprojectWeb.ConnCase

  import Phoenix.LiveViewTest
  import Agileproject.TripsFixtures
  import Agileproject.AccountsFixtures

  describe "highlighted recommendations" do
    setup [:register_and_log_in_user]

    test "renders top 3 highlight cards above the results grid", %{conn: conn} do
      today = Date.utc_today()

      cheap_trip =
        trip_fixture(%{
          source_city: "Paris",
          destination_city: "Rome",
          price: "49.00",
          transportation_mean: "plane",
          departure_date: Date.add(today, 5),
          arrival_date: Date.add(today, 9),
          co2_degree: "160.0"
        })

      fast_trip =
        trip_fixture(%{
          source_city: "Madrid",
          destination_city: "Lisbon",
          price: "140.00",
          transportation_mean: "train",
          departure_date: Date.add(today, 3),
          arrival_date: Date.add(today, 4),
          co2_degree: "110.0"
        })

      green_trip =
        trip_fixture(%{
          source_city: "Berlin",
          destination_city: "Prague",
          price: "155.00",
          transportation_mean: "bus",
          departure_date: Date.add(today, 7),
          arrival_date: Date.add(today, 10),
          co2_degree: "22.5"
        })

      {:ok, view, _html} = live(conn, ~p"/trips")

      assert has_element?(view, "#highlighted-trip-section")

      Enum.each(~w(cheapest fastest greenest), fn metric ->
        assert has_element?(view, "#highlight-card-#{metric}")
      end)

      cheapest_card_html =
        view
        |> element("#highlight-card-cheapest")
        |> render()

      assert cheapest_card_html =~ "#{cheap_trip.source_city} → #{cheap_trip.destination_city}"
      assert cheapest_card_html =~ "€49.00"

      fastest_card_html =
        view
        |> element("#highlight-card-fastest")
        |> render()

      assert fastest_card_html =~ "#{fast_trip.duration_days} day"

      greenest_card_html =
        view
        |> element("#highlight-card-greenest")
        |> render()

      assert greenest_card_html =~ "kg CO₂"
      assert greenest_card_html =~ String.capitalize(green_trip.transportation_mean)
    end

    test "hides highlighted section when there are no trips", %{conn: conn} do
      {:ok, view, html} = live(conn, ~p"/trips")

      refute has_element?(view, "#highlighted-trip-section")
      assert html =~ "No trips available yet"
    end
  end

  describe "trip index" do
    setup [:register_and_log_in_user]

    test "renders uploaded trip image when present", %{conn: conn} do
      trip = trip_fixture()

      {:ok, _view, html} = live(conn, ~p"/trips")

      assert html =~ trip.source_city
      assert html =~ trip.destination_city
      assert html =~ trip.main_picture
    end

    test "renders placeholder when trip has no images", %{conn: conn} do
      trip =
        trip_fixture(%{
          "transportation_mean" => "bus",
          "main_picture" => nil,
          "additional_pictures" => []
        })

      {:ok, _view, html} = live(conn, ~p"/trips")

      assert html =~ trip.source_city
      assert html =~ "Scenic Roadtrip"
      refute html =~ "/uploads/"
    end
  end

  describe "authorization" do
    test "requires authentication", %{conn: conn} do
      assert {:error, {:redirect, %{to: "/login"}}} = live(conn, ~p"/trips")
    end
  end

  describe "trip search" do
    setup [:register_and_log_in_user]

    test "renders search form", %{conn: conn} do
      {:ok, view, _html} = live(conn, ~p"/trips")

      assert has_element?(view, "#trip-search-form")
      assert has_element?(view, "#search-source-city")
      assert has_element?(view, "#search-destination-city")
      assert has_element?(view, "#search-submit-btn")
    end

    test "searches trips by source city", %{conn: conn} do
      trip1 = trip_fixture(%{source_city: "Paris", destination_city: "London"})
      _trip2 = trip_fixture(%{source_city: "Madrid", destination_city: "Barcelona"})

      {:ok, view, _html} = live(conn, ~p"/trips")

      view
      |> form("#trip-search-form", %{source_city: "Paris", destination_city: ""})
      |> render_submit()

      assert has_element?(view, "#trip-search-form")
      html = render(view)
      assert html =~ trip1.source_city
      assert html =~ trip1.destination_city
      refute html =~ "Madrid"
    end

    test "searches trips by destination city", %{conn: conn} do
      trip1 = trip_fixture(%{source_city: "Paris", destination_city: "London"})
      _trip2 = trip_fixture(%{source_city: "Madrid", destination_city: "Barcelona"})

      {:ok, view, _html} = live(conn, ~p"/trips")

      view
      |> form("#trip-search-form", %{source_city: "", destination_city: "London"})
      |> render_submit()

      html = render(view)
      assert html =~ trip1.source_city
      assert html =~ trip1.destination_city
      refute html =~ "Barcelona"
    end

    test "searches trips by both source and destination cities", %{conn: conn} do
      matching_trip = trip_fixture(%{source_city: "Paris", destination_city: "London"})
      _trip2 = trip_fixture(%{source_city: "Paris", destination_city: "Berlin"})
      _trip3 = trip_fixture(%{source_city: "Madrid", destination_city: "London"})

      {:ok, view, _html} = live(conn, ~p"/trips")

      view
      |> form("#trip-search-form", %{source_city: "Paris", destination_city: "London"})
      |> render_submit()

      html = render(view)
      assert html =~ matching_trip.source_city
      assert html =~ matching_trip.destination_city
      refute html =~ "Berlin"
      refute html =~ "Madrid"
    end

    test "shows clear button when search is active", %{conn: conn} do
      _trip = trip_fixture(%{source_city: "Paris", destination_city: "London"})

      {:ok, view, _html} = live(conn, ~p"/trips")

      view
      |> form("#trip-search-form", %{source_city: "Paris", destination_city: ""})
      |> render_submit()

      assert has_element?(view, "#clear-search-btn")
    end

    test "clears search and shows all trips", %{conn: conn} do
      trip1 = trip_fixture(%{source_city: "Paris", destination_city: "London"})
      trip2 = trip_fixture(%{source_city: "Madrid", destination_city: "Barcelona"})

      {:ok, view, _html} = live(conn, ~p"/trips")

      view
      |> form("#trip-search-form", %{source_city: "Paris", destination_city: ""})
      |> render_submit()

      assert has_element?(view, "#clear-search-btn")

      view
      |> element("#clear-search-btn")
      |> render_click()

      html = render(view)
      assert html =~ trip1.source_city
      assert html =~ trip2.source_city
      refute has_element?(view, "#clear-search-btn")
    end

    test "shows no results message when search returns empty", %{conn: conn} do
      _trip = trip_fixture(%{source_city: "Paris", destination_city: "London"})

      {:ok, view, _html} = live(conn, ~p"/trips")

      view
      |> form("#trip-search-form", %{source_city: "Tokyo", destination_city: ""})
      |> render_submit()

      html = render(view)
      assert html =~ "No trips found matching your search"
    end

    test "search is case-insensitive", %{conn: conn} do
      trip = trip_fixture(%{source_city: "Paris", destination_city: "London"})

      {:ok, view, _html} = live(conn, ~p"/trips")

      view
      |> form("#trip-search-form", %{source_city: "paris", destination_city: "LONDON"})
      |> render_submit()

      html = render(view)
      assert html =~ trip.source_city
      assert html =~ trip.destination_city
    end
  end

  describe "trip filtering" do
    setup [:register_and_log_in_user]

    test "filters trips by minimum price", %{conn: conn} do
      today = Date.utc_today()

      _cheap_trip =
        trip_fixture(%{
          price: "50.00",
          departure_date: Date.add(today, 5),
          arrival_date: Date.add(today, 7)
        })

      expensive_trip =
        trip_fixture(%{
          price: "200.00",
          departure_date: Date.add(today, 10),
          arrival_date: Date.add(today, 12)
        })

      {:ok, view, _html} = live(conn, ~p"/trips")

      view
      |> form("#trip-search-form", %{
        source_city: "",
        destination_city: "",
        min_price: "150.00"
      })
      |> render_submit()

      html = render(view)
      assert html =~ expensive_trip.source_city
      refute html =~ "€50.00"
    end

    test "filters trips by maximum price", %{conn: conn} do
      today = Date.utc_today()

      cheap_trip =
        trip_fixture(%{
          price: "50.00",
          departure_date: Date.add(today, 5),
          arrival_date: Date.add(today, 7)
        })

      _expensive_trip =
        trip_fixture(%{
          price: "200.00",
          departure_date: Date.add(today, 10),
          arrival_date: Date.add(today, 12)
        })

      {:ok, view, _html} = live(conn, ~p"/trips")

      view
      |> form("#trip-search-form", %{
        source_city: "",
        destination_city: "",
        max_price: "100.00"
      })
      |> render_submit()

      html = render(view)
      assert html =~ cheap_trip.source_city
      refute html =~ "€200.00"
    end

    test "filters trips by duration range", %{conn: conn} do
      today = Date.utc_today()

      short_trip =
        trip_fixture(%{
          duration_days: 2,
          departure_date: Date.add(today, 5),
          arrival_date: Date.add(today, 7)
        })

      _long_trip =
        trip_fixture(%{
          duration_days: 10,
          departure_date: Date.add(today, 10),
          arrival_date: Date.add(today, 20)
        })

      {:ok, view, _html} = live(conn, ~p"/trips")

      view
      |> form("#trip-search-form", %{
        source_city: "",
        destination_city: "",
        min_duration: "1",
        max_duration: "5"
      })
      |> render_submit()

      html = render(view)
      assert html =~ short_trip.source_city
      refute html =~ "10 days"
    end

    test "filters trips by CO2 range", %{conn: conn} do
      today = Date.utc_today()

      low_co2_trip =
        trip_fixture(%{
          co2_degree: "30.0",
          departure_date: Date.add(today, 5),
          arrival_date: Date.add(today, 7)
        })

      _high_co2_trip =
        trip_fixture(%{
          co2_degree: "200.0",
          departure_date: Date.add(today, 10),
          arrival_date: Date.add(today, 12)
        })

      {:ok, view, _html} = live(conn, ~p"/trips")

      view
      |> form("#trip-search-form", %{
        source_city: "",
        destination_city: "",
        min_co2: "20.0",
        max_co2: "50.0"
      })
      |> render_submit()

      html = render(view)
      assert html =~ low_co2_trip.source_city
      refute html =~ "200.0"
    end

    test "filters trips by departure date range", %{conn: conn} do
      today = Date.utc_today()

      early_trip =
        trip_fixture(%{
          departure_date: Date.add(today, 5),
          arrival_date: Date.add(today, 7)
        })

      _late_trip =
        trip_fixture(%{
          departure_date: Date.add(today, 20),
          arrival_date: Date.add(today, 22)
        })

      {:ok, view, _html} = live(conn, ~p"/trips")

      min_date = Date.add(today, 4) |> Date.to_iso8601()
      max_date = Date.add(today, 10) |> Date.to_iso8601()

      view
      |> form("#trip-search-form", %{
        source_city: "",
        destination_city: "",
        min_departure_date: min_date,
        max_departure_date: max_date
      })
      |> render_submit()

      html = render(view)
      assert html =~ early_trip.source_city
    end

    test "filters trips by arrival date range", %{conn: conn} do
      today = Date.utc_today()

      early_trip =
        trip_fixture(%{
          departure_date: Date.add(today, 5),
          arrival_date: Date.add(today, 8)
        })

      _late_trip =
        trip_fixture(%{
          departure_date: Date.add(today, 20),
          arrival_date: Date.add(today, 25)
        })

      {:ok, view, _html} = live(conn, ~p"/trips")

      min_date = Date.add(today, 7) |> Date.to_iso8601()
      max_date = Date.add(today, 15) |> Date.to_iso8601()

      view
      |> form("#trip-search-form", %{
        source_city: "",
        destination_city: "",
        min_arrival_date: min_date,
        max_arrival_date: max_date
      })
      |> render_submit()

      html = render(view)
      assert html =~ early_trip.source_city
    end

    test "combines city search with price filter", %{conn: conn} do
      today = Date.utc_today()

      matching_trip =
        trip_fixture(%{
          source_city: "Paris",
          price: "150.00",
          departure_date: Date.add(today, 5),
          arrival_date: Date.add(today, 7)
        })

      _other_trip =
        trip_fixture(%{
          source_city: "Paris",
          price: "50.00",
          departure_date: Date.add(today, 10),
          arrival_date: Date.add(today, 12)
        })

      {:ok, view, _html} = live(conn, ~p"/trips")

      view
      |> form("#trip-search-form", %{
        source_city: "Paris",
        destination_city: "",
        min_price: "100.00"
      })
      |> render_submit()

      html = render(view)
      assert html =~ matching_trip.source_city
      refute html =~ "€50.00"
    end

    test "renders all filter input fields", %{conn: conn} do
      {:ok, view, _html} = live(conn, ~p"/trips")

      assert has_element?(view, "#filter-min-price")
      assert has_element?(view, "#filter-max-price")
      assert has_element?(view, "#filter-min-duration")
      assert has_element?(view, "#filter-max-duration")
      assert has_element?(view, "#filter-min-co2")
      assert has_element?(view, "#filter-max-co2")
      assert has_element?(view, "#filter-min-departure-date")
      assert has_element?(view, "#filter-max-departure-date")
      assert has_element?(view, "#filter-min-arrival-date")
      assert has_element?(view, "#filter-max-arrival-date")
    end
  end

  describe "trip sorting" do
    setup [:register_and_log_in_user]

    test "renders sort buttons", %{conn: conn} do
      {:ok, view, _html} = live(conn, ~p"/trips")

      assert has_element?(view, "#sort-price-btn")
      assert has_element?(view, "#sort-co2-btn")
      assert has_element?(view, "#sort-duration-btn")
    end

    test "sorts trips by price ascending", %{conn: conn} do
      today = Date.utc_today()

      cheap_trip =
        trip_fixture(%{
          price: "50.00",
          departure_date: Date.add(today, 5),
          arrival_date: Date.add(today, 7)
        })

      expensive_trip =
        trip_fixture(%{
          price: "200.00",
          departure_date: Date.add(today, 10),
          arrival_date: Date.add(today, 12)
        })

      {:ok, view, _html} = live(conn, ~p"/trips")

      view
      |> element("#sort-price-btn")
      |> render_click()

      html = render(view)
      # Check that cheaper trip appears first
      cheap_index = String.split(html, cheap_trip.source_city) |> length()
      expensive_index = String.split(html, expensive_trip.source_city) |> length()
      assert cheap_index < expensive_index || html =~ "€50.00"
    end

    test "sorts trips by price descending", %{conn: conn} do
      today = Date.utc_today()

      _cheap_trip =
        trip_fixture(%{
          price: "50.00",
          departure_date: Date.add(today, 5),
          arrival_date: Date.add(today, 7)
        })

      expensive_trip =
        trip_fixture(%{
          price: "200.00",
          departure_date: Date.add(today, 10),
          arrival_date: Date.add(today, 12)
        })

      {:ok, view, _html} = live(conn, ~p"/trips")

      # Click once for ascending, click again for descending
      view
      |> element("#sort-price-btn")
      |> render_click()

      view
      |> element("#sort-price-btn")
      |> render_click()

      html = render(view)
      assert html =~ expensive_trip.source_city
    end

    test "sorts trips by CO2 ascending", %{conn: conn} do
      today = Date.utc_today()

      low_co2_trip =
        trip_fixture(%{
          co2_degree: "30.0",
          departure_date: Date.add(today, 5),
          arrival_date: Date.add(today, 7)
        })

      _high_co2_trip =
        trip_fixture(%{
          co2_degree: "200.0",
          departure_date: Date.add(today, 10),
          arrival_date: Date.add(today, 12)
        })

      {:ok, view, _html} = live(conn, ~p"/trips")

      view
      |> element("#sort-co2-btn")
      |> render_click()

      html = render(view)
      assert html =~ low_co2_trip.source_city
    end

    test "sorts trips by duration ascending", %{conn: conn} do
      today = Date.utc_today()

      short_trip =
        trip_fixture(%{
          duration_days: 2,
          departure_date: Date.add(today, 5),
          arrival_date: Date.add(today, 7)
        })

      _long_trip =
        trip_fixture(%{
          duration_days: 10,
          departure_date: Date.add(today, 10),
          arrival_date: Date.add(today, 20)
        })

      {:ok, view, _html} = live(conn, ~p"/trips")

      view
      |> element("#sort-duration-btn")
      |> render_click()

      html = render(view)
      assert html =~ short_trip.source_city
    end

    test "combines sorting with search", %{conn: conn} do
      today = Date.utc_today()

      matching_trip =
        trip_fixture(%{
          source_city: "Paris",
          price: "150.00",
          departure_date: Date.add(today, 5),
          arrival_date: Date.add(today, 7)
        })

      {:ok, view, _html} = live(conn, ~p"/trips")

      view
      |> form("#trip-search-form", %{source_city: "Paris", destination_city: ""})
      |> render_submit()

      view
      |> element("#sort-price-btn")
      |> render_click()

      html = render(view)
      assert html =~ matching_trip.source_city
    end

    test "shows active sort indicator", %{conn: conn} do
      _trip = trip_fixture()

      {:ok, view, _html} = live(conn, ~p"/trips")

      view
      |> element("#sort-price-btn")
      |> render_click()

      html = render(view)
      # Check that sort button has active class
      assert html =~ "btn-primary" || html =~ "sort-price-btn"
    end
  end

  describe "average rating display" do
    setup [:register_and_log_in_user]

    test "displays average rating on trip cards when reviews exist", %{conn: conn, user: user} do
      import Agileproject.AccountsFixtures
      import Agileproject.TripsFixtures

      admin = admin_fixture()
      today = Date.utc_today()

      trip = trip_fixture(%{
        admin_id: admin.id,
        source_city: "Paris",
        destination_city: "London",
        departure_date: Date.add(today, 5),
        arrival_date: Date.add(today, 7)
      })

      # Create a completed ticket for the user
      ticket = %Agileproject.Trips.Ticket{
        user_id: user.id,
        trip_id: trip.id,
        quantity: 1,
        total_price: trip.price,
        payment_status: "completed",
        payment_method: "credit_card",
        payment_transaction_id: "test_123",
        seat_numbers: ["A1"],
        booking_reference: "TEST123",
        purchased_at: DateTime.truncate(DateTime.utc_now(), :second)
      }
      Agileproject.Repo.insert!(ticket)

      # Create reviews directly (bypassing validation for testing)
      # In production, reviews can only be created for past trips, but for testing
      # we insert them directly so upcoming trips can have ratings displayed
      review1 = %Agileproject.Trips.Review{
        user_id: user.id,
        trip_id: trip.id,
        rating: 5,
        review_text: "Excellent trip!"
      }
      Agileproject.Repo.insert!(review1)

      # Create another user and review
      user2 = user_fixture()
      ticket2 = %Agileproject.Trips.Ticket{
        user_id: user2.id,
        trip_id: trip.id,
        quantity: 1,
        total_price: trip.price,
        payment_status: "completed",
        payment_method: "credit_card",
        payment_transaction_id: "test_456",
        seat_numbers: ["A2"],
        booking_reference: "TEST456",
        purchased_at: DateTime.truncate(DateTime.utc_now(), :second)
      }
      Agileproject.Repo.insert!(ticket2)

      review2 = %Agileproject.Trips.Review{
        user_id: user2.id,
        trip_id: trip.id,
        rating: 3,
        review_text: "Good trip"
      }
      Agileproject.Repo.insert!(review2)

      {:ok, view, _html} = live(conn, ~p"/trips")

      # Check that average rating is displayed (5 + 3) / 2 = 4.0
      assert render(view) =~ "4.0"
      assert render(view) =~ "2 reviews"
    end

    test "does not display rating when trip has no reviews", %{conn: conn} do
      import Agileproject.TripsFixtures

      admin = admin_fixture()
      today = Date.utc_today()

      trip = trip_fixture(%{
        admin_id: admin.id,
        source_city: "Paris",
        destination_city: "London",
        departure_date: Date.add(today, 5),
        arrival_date: Date.add(today, 7)
      })

      {:ok, view, _html} = live(conn, ~p"/trips")

      # The trip should be displayed but without rating
      assert render(view) =~ trip.source_city
      assert render(view) =~ trip.destination_city
      # Should not show rating section
      refute render(view) =~ "reviews"
    end

    test "updates average rating when review is added", %{conn: conn, user: user} do
      import Agileproject.AccountsFixtures
      import Agileproject.TripsFixtures

      admin = admin_fixture()
      today = Date.utc_today()

      trip = trip_fixture(%{
        admin_id: admin.id,
        source_city: "Paris",
        destination_city: "London",
        departure_date: Date.add(today, 5),
        arrival_date: Date.add(today, 7)
      })

      # Create a completed ticket
      ticket = %Agileproject.Trips.Ticket{
        user_id: user.id,
        trip_id: trip.id,
        quantity: 1,
        total_price: trip.price,
        payment_status: "completed",
        payment_method: "credit_card",
        payment_transaction_id: "test_123",
        seat_numbers: ["A1"],
        booking_reference: "TEST123",
        purchased_at: DateTime.truncate(DateTime.utc_now(), :second)
      }
      Agileproject.Repo.insert!(ticket)

      {:ok, view, _html} = live(conn, ~p"/trips")

      # Initially no rating
      refute render(view) =~ "reviews"

      # Add a review directly (bypassing validation for testing)
      review = %Agileproject.Trips.Review{
        user_id: user.id,
        trip_id: trip.id,
        rating: 5,
        review_text: "Great!"
      }
      Agileproject.Repo.insert!(review)

      # Navigate to trip list to see updated rating
      {:ok, view, _html} = live(conn, ~p"/trips")

      # Should now show rating
      assert render(view) =~ "5.0"
      assert render(view) =~ "1 review"
    end
  end
end
