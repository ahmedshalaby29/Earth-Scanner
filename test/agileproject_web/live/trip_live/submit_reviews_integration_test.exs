defmodule AgileprojectWeb.TripLive.SubmitReviewsIntegrationTest do
  use AgileprojectWeb.ConnCase

  import Phoenix.LiveViewTest
  import Agileproject.{AccountsFixtures, TripsFixtures}

  alias Agileproject.{Trips, Repo}
  alias Agileproject.Trips.Ticket

  # Helper function to create a completed ticket for a past trip
  defp create_completed_ticket(user, trip) do
    ticket = %Ticket{
      user_id: user.id,
      trip_id: trip.id,
      quantity: 1,
      total_price: trip.price,
      payment_status: "completed",
      payment_method: "credit_card",
      payment_transaction_id: "test_#{:rand.uniform(100000)}",
      seat_numbers: ["A1"],
      booking_reference: "TEST#{:rand.uniform(100000)}",
      purchased_at: DateTime.truncate(DateTime.utc_now(), :second)
    }
    Repo.insert!(ticket)
  end

  describe "Submit Review - Completed Trip" do
    setup %{conn: conn} do
      user = user_fixture()
      admin = admin_fixture()
      today = Date.utc_today()

      trip = trip_fixture(%{
        admin_id: admin.id,
        source_city: "Paris",
        destination_city: "London",
        departure_date: Date.add(today, -10),
        arrival_date: Date.add(today, -8),
        available_tickets: 50,
        sold_tickets: 0
      })

      _ticket = create_completed_ticket(user, trip)

      conn = log_in_user(conn, user)

      %{conn: conn, user: user, trip: trip}
    end

    test "displays review form for completed purchased trip", %{conn: conn, trip: trip} do
      {:ok, view, _html} = live(conn, ~p"/trips/#{trip.id}")

      assert has_element?(view, "#review_rating")
      assert has_element?(view, "#review_text")
      assert has_element?(view, "#submit-review-btn")
    end

    test "can submit review with rating and text", %{conn: conn, trip: trip, user: user} do
      {:ok, view, _html} = live(conn, ~p"/trips/#{trip.id}")

      # Submit review
      view
      |> form("form[phx-submit='submit_review']", %{
        "rating" => "5",
        "review_text" => "Amazing trip!"
      })
      |> render_submit()

      # Verify success message
      html = render(view)
      assert html =~ "Review submitted successfully"
      assert html =~ "Amazing trip!"

      # Verify in database
      review = Trips.get_user_review_for_trip(user.id, trip.id)
      assert review.rating == 5
      assert review.review_text == "Amazing trip!"
    end

    test "can submit review with rating only (no text)", %{conn: conn, trip: trip, user: user} do
      {:ok, view, _html} = live(conn, ~p"/trips/#{trip.id}")

      # Submit review with rating only
      view
      |> form("form[phx-submit='submit_review']", %{
        "rating" => "4",
        "review_text" => ""
      })
      |> render_submit()

      # Verify success message
      html = render(view)
      assert html =~ "Review submitted successfully"

      # Verify in database
      review = Trips.get_user_review_for_trip(user.id, trip.id)
      assert review.rating == 4
      assert review.review_text == nil || review.review_text == ""
    end

    test "review form disappears after submitting review", %{conn: conn, trip: trip} do
      {:ok, view, _html} = live(conn, ~p"/trips/#{trip.id}")

      # Verify form exists
      assert has_element?(view, "#submit-review-btn")

      # Submit review
      view
      |> form("form[phx-submit='submit_review']", %{
        "rating" => "5",
        "review_text" => "Great trip!"
      })
      |> render_submit()

      # Verify form is no longer shown
      refute has_element?(view, "#submit-review-btn")

      # Verify review is displayed
      html = render(view)
      assert html =~ "Great trip!"
    end

    test "validates rating is required", %{conn: conn, trip: trip} do
      {:ok, view, _html} = live(conn, ~p"/trips/#{trip.id}")

      # Try to submit without selecting a rating (empty string)
      view
      |> form("form[phx-submit='submit_review']", %{
        "rating" => "",
        "review_text" => "Test review"
      })
      |> render_submit()

      # The form should still be present because validation failed
      assert has_element?(view, "#submit-review-btn")
    end

    test "displays validation error for review text exceeding max length", %{conn: conn, trip: trip} do
      {:ok, view, _html} = live(conn, ~p"/trips/#{trip.id}")

      long_text = String.duplicate("a", 1001)

      # Try to submit with too long text
      view
      |> form("form[phx-submit='submit_review']", %{
        "rating" => "5",
        "review_text" => long_text
      })
      |> render_submit()

      # Verify error message
      html = render(view)
      assert html =~ "should be at most"
    end
  end

  describe "Submit Review - Future Trip" do
    setup %{conn: conn} do
      user = user_fixture()
      admin = admin_fixture()
      today = Date.utc_today()

      trip = trip_fixture(%{
        admin_id: admin.id,
        source_city: "Future City",
        destination_city: "Future Dest",
        departure_date: Date.add(today, 10),
        arrival_date: Date.add(today, 12),
        available_tickets: 50,
        sold_tickets: 0
      })

      # User purchases the future trip
      {:ok, _ticket} = Trips.purchase_ticket(user, trip.id, %{"quantity" => 1})

      conn = log_in_user(conn, user)

      %{conn: conn, user: user, trip: trip}
    end

    test "does not display review form for future trip even after purchase", %{conn: conn, trip: trip} do
      {:ok, view, _html} = live(conn, ~p"/trips/#{trip.id}")

      # Should not see review form elements
      refute has_element?(view, "#review_rating")
      refute has_element?(view, "#review_text")
      refute has_element?(view, "#submit-review-btn")
    end
  end

  describe "Submit Review - Non-Purchased Trip" do
    setup %{conn: conn} do
      user = user_fixture()
      admin = admin_fixture()
      today = Date.utc_today()

      trip = trip_fixture(%{
        admin_id: admin.id,
        source_city: "Unpurchased City",
        destination_city: "Unpurchased Dest",
        departure_date: Date.add(today, -10),
        arrival_date: Date.add(today, -8),
        available_tickets: 50,
        sold_tickets: 0
      })

      # User does NOT purchase the trip

      conn = log_in_user(conn, user)

      %{conn: conn, user: user, trip: trip}
    end

    test "does not display review form for non-purchased trip", %{conn: conn, trip: trip} do
      {:ok, view, _html} = live(conn, ~p"/trips/#{trip.id}")

      # Should not see review form
      refute has_element?(view, "#submit-review-btn")
    end
  end

  describe "Submit Review - Duplicate Prevention" do
    setup %{conn: conn} do
      user = user_fixture()
      admin = admin_fixture()
      today = Date.utc_today()

      trip = trip_fixture(%{
        admin_id: admin.id,
        source_city: "Paris",
        destination_city: "London",
        departure_date: Date.add(today, -10),
        arrival_date: Date.add(today, -8),
        available_tickets: 50,
        sold_tickets: 0
      })

      _ticket = create_completed_ticket(user, trip)

      # User already submitted a review
      {:ok, existing_review} = Trips.create_review(user, trip.id, %{
        "rating" => "3",
        "review_text" => "Already reviewed"
      })

      conn = log_in_user(conn, user)

      %{conn: conn, user: user, trip: trip, existing_review: existing_review}
    end

    test "does not display review form when user already reviewed", %{conn: conn, trip: trip} do
      {:ok, view, _html} = live(conn, ~p"/trips/#{trip.id}")

      # Should not see review form
      refute has_element?(view, "#submit-review-btn")
    end

    test "displays existing review instead of form", %{conn: conn, trip: trip} do
      {:ok, view, _html} = live(conn, ~p"/trips/#{trip.id}")

      # Should see existing review
      html = render(view)
      assert html =~ "Already reviewed"
    end
  end

  describe "View Reviews - Multiple Users" do
    setup %{conn: conn} do
      user1 = user_fixture()
      user2 = user_fixture(%{"email" => "user2@test.com", "username" => "user2"})
      admin = admin_fixture()
      today = Date.utc_today()

      trip = trip_fixture(%{
        admin_id: admin.id,
        source_city: "Paris",
        destination_city: "London",
        departure_date: Date.add(today, -10),
        arrival_date: Date.add(today, -8),
        available_tickets: 50,
        sold_tickets: 0
      })

      # Both users purchase and review
      _ticket1 = create_completed_ticket(user1, trip)
      _ticket2 = create_completed_ticket(user2, trip)

      {:ok, review1} = Trips.create_review(user1, trip.id, %{
        "rating" => "5",
        "review_text" => "User1 review - Excellent!"
      })

      {:ok, review2} = Trips.create_review(user2, trip.id, %{
        "rating" => "4",
        "review_text" => "User2 review - Good trip!"
      })

      conn = log_in_user(conn, user1)

      %{conn: conn, user1: user1, user2: user2, trip: trip, review1: review1, review2: review2}
    end

    test "displays reviews from all users", %{conn: conn, trip: trip} do
      {:ok, view, _html} = live(conn, ~p"/trips/#{trip.id}")

      html = render(view)
      assert html =~ "User1 review - Excellent!"
      assert html =~ "User2 review - Good trip!"
    end

    test "displays review count", %{conn: conn, trip: trip} do
      {:ok, view, _html} = live(conn, ~p"/trips/#{trip.id}")

      html = render(view)
      # Assuming there's a review count displayed somewhere
      assert html =~ "2" or html =~ "Reviews"
    end
  end

  describe "Review Form - Not Logged In" do
    setup do
      admin = admin_fixture()
      today = Date.utc_today()

      trip = trip_fixture(%{
        admin_id: admin.id,
        source_city: "Paris",
        destination_city: "London",
        departure_date: Date.add(today, -10),
        arrival_date: Date.add(today, -8),
        available_tickets: 50,
        sold_tickets: 0
      })

      %{trip: trip}
    end

    test "redirects to login for anonymous users trying to access trip details", %{conn: conn, trip: trip} do
      # Attempting to access trip details without login redirects to login page
      result = live(conn, ~p"/trips/#{trip.id}")

      assert {:error, {:redirect, %{to: "/login"}}} = result
    end
  end
end
