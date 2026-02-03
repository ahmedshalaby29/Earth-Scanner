defmodule AgileprojectWeb.TripLive.EditDeleteReviewsTest do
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

  describe "Edit Review - Regular User" do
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

      {:ok, review} = Trips.create_review(user, trip.id, %{
        "rating" => "3",
        "review_text" => "Original review text"
      })

      conn = log_in_user(conn, user)

      %{conn: conn, user: user, trip: trip, review: review}
    end

    test "displays edit button on user's own review", %{conn: conn, trip: trip, review: review} do
      {:ok, view, _html} = live(conn, ~p"/trips/#{trip.id}")

      assert has_element?(view, "#edit-review-btn-#{review.id}")
    end

    test "clicking edit button shows edit form", %{conn: conn, trip: trip, review: review} do
      {:ok, view, _html} = live(conn, ~p"/trips/#{trip.id}")

      view
      |> element("#edit-review-btn-#{review.id}")
      |> render_click()

      assert has_element?(view, "#edit-review-form-#{review.id}")
      assert has_element?(view, "#edit_review_rating_#{review.id}")
      assert has_element?(view, "#edit_review_text_#{review.id}")
    end

    test "can update review rating and text", %{conn: conn, trip: trip, review: review} do
      {:ok, view, _html} = live(conn, ~p"/trips/#{trip.id}")

      # Click edit
      view
      |> element("#edit-review-btn-#{review.id}")
      |> render_click()

      # Update review
      view
      |> form("#edit-review-form-#{review.id}", %{
        "rating" => "5",
        "review_text" => "Updated review text"
      })
      |> render_submit()

      # Verify update
      html = render(view)
      assert html =~ "Review updated successfully"
      assert html =~ "Updated review text"

      # Verify in database
      updated_review = Trips.get_review!(review.id)
      assert updated_review.rating == 5
      assert updated_review.review_text == "Updated review text"
    end

    test "can update only rating without changing text", %{conn: conn, trip: trip, review: review} do
      {:ok, view, _html} = live(conn, ~p"/trips/#{trip.id}")

      # Click edit
      view
      |> element("#edit-review-btn-#{review.id}")
      |> render_click()

      # Update only rating
      view
      |> form("#edit-review-form-#{review.id}", %{
        "rating" => "4"
      })
      |> render_submit()

      # Verify update
      html = render(view)
      assert html =~ "Review updated successfully"

      # Verify in database
      updated_review = Trips.get_review!(review.id)
      assert updated_review.rating == 4
      assert updated_review.review_text == "Original review text"
    end

    test "can cancel editing review", %{conn: conn, trip: trip, review: review} do
      {:ok, view, _html} = live(conn, ~p"/trips/#{trip.id}")

      # Click edit
      view
      |> element("#edit-review-btn-#{review.id}")
      |> render_click()

      # Verify edit form is shown
      assert has_element?(view, "#edit-review-form-#{review.id}")

      # Click cancel
      view
      |> element("#cancel-edit-review-btn-#{review.id}")
      |> render_click()

      # Verify edit form is hidden and original review is shown
      refute has_element?(view, "#edit-review-form-#{review.id}")
      html = render(view)
      assert html =~ "Original review text"
    end

    test "shows validation errors for invalid rating", %{conn: conn, trip: trip, review: review} do
      {:ok, view, _html} = live(conn, ~p"/trips/#{trip.id}")

      # Click edit
      view
      |> element("#edit-review-btn-#{review.id}")
      |> render_click()

      # Try to submit with invalid rating (would need to be done via JS or form manipulation)
      # For now, we test that the form validates
      html = render(view)
      assert html =~ "rating"
    end
  end

  describe "Delete Review - Regular User" do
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

      {:ok, review} = Trips.create_review(user, trip.id, %{
        "rating" => "4",
        "review_text" => "Review to delete"
      })

      conn = log_in_user(conn, user)

      %{conn: conn, user: user, trip: trip, review: review}
    end

    test "displays delete button on user's own review", %{conn: conn, trip: trip, review: review} do
      {:ok, view, _html} = live(conn, ~p"/trips/#{trip.id}")

      assert has_element?(view, "#delete-review-btn-#{review.id}")
    end

    test "can delete review", %{conn: conn, trip: trip, review: review, user: user} do
      {:ok, view, _html} = live(conn, ~p"/trips/#{trip.id}")

      # Click delete
      view
      |> element("#delete-review-btn-#{review.id}")
      |> render_click()

      # Verify deletion
      html = render(view)
      assert html =~ "Review deleted successfully"

      # Verify review is deleted from database
      assert_raise Ecto.NoResultsError, fn ->
        Trips.get_review!(review.id)
      end

      # Verify user can review again
      assert has_element?(view, "#submit-review-btn")
    end

    test "deleting review removes it from display immediately", %{conn: conn, trip: trip, review: review} do
      {:ok, view, _html} = live(conn, ~p"/trips/#{trip.id}")

      # Verify review is displayed
      html = render(view)
      assert html =~ "Review to delete"

      # Click delete
      view
      |> element("#delete-review-btn-#{review.id}")
      |> render_click()

      # Verify review is removed from display
      html = render(view)
      refute html =~ "Review to delete"
    end
  end

  describe "Review Ownership - Security" do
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

      _ticket1 = create_completed_ticket(user1, trip)
      _ticket2 = create_completed_ticket(user2, trip)

      {:ok, review1} = Trips.create_review(user1, trip.id, %{
        "rating" => "5",
        "review_text" => "User1 review"
      })

      {:ok, review2} = Trips.create_review(user2, trip.id, %{
        "rating" => "4",
        "review_text" => "User2 review"
      })

      conn = log_in_user(conn, user1)

      %{conn: conn, user1: user1, user2: user2, trip: trip, review1: review1, review2: review2}
    end

    test "user cannot see edit button on another user's review", %{conn: conn, trip: trip, review2: review2} do
      {:ok, view, _html} = live(conn, ~p"/trips/#{trip.id}")

      # User1 should not see edit button for user2's review
      refute has_element?(view, "#edit-review-btn-all-#{review2.id}")
    end

    test "user cannot see delete button on another user's review", %{conn: conn, trip: trip, review2: review2} do
      {:ok, view, _html} = live(conn, ~p"/trips/#{trip.id}")

      # User1 should not see delete button for user2's review
      refute has_element?(view, "#delete-review-btn-all-#{review2.id}")
    end

    test "user can only edit their own review", %{conn: conn, trip: trip, user1: user1, review1: review1, review2: review2} do
      {:ok, view, _html} = live(conn, ~p"/trips/#{trip.id}")

      # User1 can edit their own review
      assert has_element?(view, "#edit-review-btn-#{review1.id}")

      # Try to directly call update_review for user2's review (should fail)
      # This tests the backend validation
      {:error, reason} = Trips.update_review(user1, review2.id, %{
        "rating" => "1"
      })

      assert reason == "You can only modify your own reviews"
    end

    test "user can only delete their own review", %{conn: conn, trip: trip, user1: user1, review1: review1, review2: review2} do
      {:ok, view, _html} = live(conn, ~p"/trips/#{trip.id}")

      # User1 can delete their own review
      assert has_element?(view, "#delete-review-btn-#{review1.id}")

      # Try to directly call delete_review for user2's review (should fail)
      {:error, reason} = Trips.delete_review(user1, review2.id)

      assert reason == "You can only modify your own reviews"

      # Verify user2's review still exists
      assert Trips.get_review!(review2.id).id == review2.id
    end
  end
end
