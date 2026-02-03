defmodule Agileproject.TripsReviewsTest do
  use Agileproject.DataCase

  alias Agileproject.Trips
  alias Agileproject.Trips.Ticket
  alias Agileproject.Repo
  import Agileproject.TripsFixtures
  import Agileproject.AccountsFixtures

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

  describe "create_review/3" do
    test "creates review for completed purchased trip" do
      user = user_fixture()
      admin = admin_fixture()
      today = Date.utc_today()

      # Create past trip
      trip = trip_fixture(%{
        admin_id: admin.id,
        departure_date: Date.add(today, -10),
        arrival_date: Date.add(today, -8)
      })

      # Create completed ticket directly (simulates ticket purchased before trip departed)
      _ticket = create_completed_ticket(user, trip)

      # Create review
      {:ok, review} = Trips.create_review(user, trip.id, %{
        "rating" => "5",
        "review_text" => "Excellent trip!"
      })

      assert review.rating == 5
      assert review.review_text == "Excellent trip!"
      assert review.user_id == user.id
      assert review.trip_id == trip.id
    end

    test "creates review with rating only (no review text)" do
      user = user_fixture()
      admin = admin_fixture()
      today = Date.utc_today()

      trip = trip_fixture(%{
        admin_id: admin.id,
        departure_date: Date.add(today, -10),
        arrival_date: Date.add(today, -8)
      })

      _ticket = create_completed_ticket(user, trip)

      {:ok, review} = Trips.create_review(user, trip.id, %{
        "rating" => "4"
      })

      assert review.rating == 4
      assert review.review_text == nil
    end

    test "fails to create review for non-purchased trip" do
      user = user_fixture()
      admin = admin_fixture()
      today = Date.utc_today()

      trip = trip_fixture(%{
        admin_id: admin.id,
        departure_date: Date.add(today, -10),
        arrival_date: Date.add(today, -8)
      })

      # Don't purchase ticket

      {:error, reason} = Trips.create_review(user, trip.id, %{
        "rating" => "5",
        "review_text" => "Test"
      })

      assert reason == "You must purchase the trip before you can review it"
    end

    test "fails to create review for future trip even after purchase" do
      user = user_fixture()
      admin = admin_fixture()
      today = Date.utc_today()

      # Future trip
      trip = trip_fixture(%{
        admin_id: admin.id,
        departure_date: Date.add(today, 10),
        arrival_date: Date.add(today, 12)
      })

      {:ok, _ticket} = Trips.purchase_ticket(user, trip.id, %{"quantity" => 1})

      {:error, reason} = Trips.create_review(user, trip.id, %{
        "rating" => "5",
        "review_text" => "Future trip review"
      })

      assert reason == "Trip must be completed before you can review it"
    end

    test "fails with invalid rating (0)" do
      user = user_fixture()
      admin = admin_fixture()
      today = Date.utc_today()

      trip = trip_fixture(%{
        admin_id: admin.id,
        departure_date: Date.add(today, -10),
        arrival_date: Date.add(today, -8)
      })

      _ticket = create_completed_ticket(user, trip)

      {:error, changeset} = Trips.create_review(user, trip.id, %{
        "rating" => "0",
        "review_text" => "Test"
      })

      assert %Ecto.Changeset{} = changeset
      assert {"must be greater than or equal to %{number}", _} = changeset.errors[:rating]
    end

    test "fails with invalid rating (6)" do
      user = user_fixture()
      admin = admin_fixture()
      today = Date.utc_today()

      trip = trip_fixture(%{
        admin_id: admin.id,
        departure_date: Date.add(today, -10),
        arrival_date: Date.add(today, -8)
      })

      _ticket = create_completed_ticket(user, trip)

      {:error, changeset} = Trips.create_review(user, trip.id, %{
        "rating" => "6",
        "review_text" => "Test"
      })

      assert %Ecto.Changeset{} = changeset
      assert {"must be less than or equal to %{number}", _} = changeset.errors[:rating]
    end

    test "fails to create duplicate review for same trip" do
      user = user_fixture()
      admin = admin_fixture()
      today = Date.utc_today()

      trip = trip_fixture(%{
        admin_id: admin.id,
        departure_date: Date.add(today, -10),
        arrival_date: Date.add(today, -8)
      })

      _ticket = create_completed_ticket(user, trip)

      # First review
      {:ok, _review1} = Trips.create_review(user, trip.id, %{
        "rating" => "5",
        "review_text" => "First review"
      })

      # Attempt second review
      {:error, changeset} = Trips.create_review(user, trip.id, %{
        "rating" => "4",
        "review_text" => "Second review"
      })

      assert %Ecto.Changeset{} = changeset
      assert {"You have already reviewed this trip", _} = changeset.errors[:user_id]
    end
  end

  describe "list_reviews_for_trip/1" do
    test "lists all reviews for a trip" do
      admin = admin_fixture()
      user1 = user_fixture(%{"email" => "user1@test.com"})
      user2 = user_fixture(%{"email" => "user2@test.com"})
      today = Date.utc_today()

      trip = trip_fixture(%{
        admin_id: admin.id,
        departure_date: Date.add(today, -10),
        arrival_date: Date.add(today, -8)
      })

      # Both users purchase and review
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

      reviews = Trips.list_reviews_for_trip(trip.id)

      assert length(reviews) == 2
      review_ids = Enum.map(reviews, & &1.id)
      assert review1.id in review_ids
      assert review2.id in review_ids
    end

    test "returns empty list for trip with no reviews" do
      admin = admin_fixture()
      today = Date.utc_today()

      trip = trip_fixture(%{
        admin_id: admin.id,
        departure_date: Date.add(today, -10),
        arrival_date: Date.add(today, -8)
      })

      reviews = Trips.list_reviews_for_trip(trip.id)
      assert reviews == []
    end
  end

  describe "get_user_review_for_trip/2" do
    test "gets user's review for a trip" do
      user = user_fixture()
      admin = admin_fixture()
      today = Date.utc_today()

      trip = trip_fixture(%{
        admin_id: admin.id,
        departure_date: Date.add(today, -10),
        arrival_date: Date.add(today, -8)
      })

      _ticket = create_completed_ticket(user, trip)
      {:ok, created_review} = Trips.create_review(user, trip.id, %{
        "rating" => "5",
        "review_text" => "Test review"
      })

      fetched_review = Trips.get_user_review_for_trip(user.id, trip.id)

      assert fetched_review.id == created_review.id
      assert fetched_review.rating == 5
    end

    test "returns nil when user hasn't reviewed trip" do
      user = user_fixture()
      admin = admin_fixture()
      today = Date.utc_today()

      trip = trip_fixture(%{
        admin_id: admin.id,
        departure_date: Date.add(today, -10),
        arrival_date: Date.add(today, -8)
      })

      review = Trips.get_user_review_for_trip(user.id, trip.id)
      assert review == nil
    end
  end

  describe "can_review_trip?/2" do
    test "returns :ok when user can review trip" do
      user = user_fixture()
      admin = admin_fixture()
      today = Date.utc_today()

      trip = trip_fixture(%{
        admin_id: admin.id,
        departure_date: Date.add(today, -10),
        arrival_date: Date.add(today, -8)
      })

      _ticket = create_completed_ticket(user, trip)

      assert Trips.can_review_trip?(user, trip.id) == :ok
    end

    test "returns false when trip is future even if user has purchased" do
      user = user_fixture()
      admin = admin_fixture()
      today = Date.utc_today()

      trip = trip_fixture(%{
        admin_id: admin.id,
        departure_date: Date.add(today, 10),
        arrival_date: Date.add(today, 12)
      })

      {:ok, _ticket} = Trips.purchase_ticket(user, trip.id, %{"quantity" => 1})

      assert Trips.can_review_trip?(user, trip.id) == false
    end

    test "returns false when user hasn't purchased trip" do
      user = user_fixture()
      admin = admin_fixture()
      today = Date.utc_today()

      trip = trip_fixture(%{
        admin_id: admin.id,
        departure_date: Date.add(today, -10),
        arrival_date: Date.add(today, -8)
      })

      assert Trips.can_review_trip?(user, trip.id) == false
    end
  end

  describe "update_review/3" do
    test "updates review rating and text successfully" do
      user = user_fixture()
      admin = admin_fixture()
      today = Date.utc_today()

      trip = trip_fixture(%{
        admin_id: admin.id,
        departure_date: Date.add(today, -10),
        arrival_date: Date.add(today, -8)
      })

      _ticket = create_completed_ticket(user, trip)

      {:ok, review} = Trips.create_review(user, trip.id, %{
        "rating" => "5",
        "review_text" => "Original review"
      })

      {:ok, updated_review} = Trips.update_review(user, review.id, %{
        "rating" => "4",
        "review_text" => "Updated review text"
      })

      assert updated_review.rating == 4
      assert updated_review.review_text == "Updated review text"
      assert updated_review.user_id == user.id
      assert updated_review.trip_id == trip.id
    end

    test "updates only rating when text is not provided" do
      user = user_fixture()
      admin = admin_fixture()
      today = Date.utc_today()

      trip = trip_fixture(%{
        admin_id: admin.id,
        departure_date: Date.add(today, -10),
        arrival_date: Date.add(today, -8)
      })

      _ticket = create_completed_ticket(user, trip)

      {:ok, review} = Trips.create_review(user, trip.id, %{
        "rating" => "5",
        "review_text" => "Original text"
      })

      {:ok, updated_review} = Trips.update_review(user, review.id, %{
        "rating" => "3"
      })

      assert updated_review.rating == 3
      assert updated_review.review_text == "Original text"
    end

    test "fails to update review when user is not the owner" do
      user1 = user_fixture()
      user2 = user_fixture(%{"email" => "user2@test.com"})
      admin = admin_fixture()
      today = Date.utc_today()

      trip = trip_fixture(%{
        admin_id: admin.id,
        departure_date: Date.add(today, -10),
        arrival_date: Date.add(today, -8)
      })

      _ticket = create_completed_ticket(user1, trip)

      {:ok, review} = Trips.create_review(user1, trip.id, %{
        "rating" => "5",
        "review_text" => "User1 review"
      })

      {:error, reason} = Trips.update_review(user2, review.id, %{
        "rating" => "1",
        "review_text" => "Hacked review"
      })

      assert reason == "You can only modify your own reviews"

      # Verify review was not changed
      unchanged_review = Trips.get_review!(review.id)
      assert unchanged_review.rating == 5
      assert unchanged_review.review_text == "User1 review"
    end

    test "fails with invalid rating (0)" do
      user = user_fixture()
      admin = admin_fixture()
      today = Date.utc_today()

      trip = trip_fixture(%{
        admin_id: admin.id,
        departure_date: Date.add(today, -10),
        arrival_date: Date.add(today, -8)
      })

      _ticket = create_completed_ticket(user, trip)

      {:ok, review} = Trips.create_review(user, trip.id, %{
        "rating" => "5",
        "review_text" => "Original"
      })

      {:error, changeset} = Trips.update_review(user, review.id, %{
        "rating" => "0"
      })

      assert %Ecto.Changeset{} = changeset
      assert {"must be greater than or equal to %{number}", _} = changeset.errors[:rating]
    end

    test "fails with invalid rating (6)" do
      user = user_fixture()
      admin = admin_fixture()
      today = Date.utc_today()

      trip = trip_fixture(%{
        admin_id: admin.id,
        departure_date: Date.add(today, -10),
        arrival_date: Date.add(today, -8)
      })

      _ticket = create_completed_ticket(user, trip)

      {:ok, review} = Trips.create_review(user, trip.id, %{
        "rating" => "5",
        "review_text" => "Original"
      })

      {:error, changeset} = Trips.update_review(user, review.id, %{
        "rating" => "6"
      })

      assert %Ecto.Changeset{} = changeset
      assert {"must be less than or equal to %{number}", _} = changeset.errors[:rating]
    end

    test "fails with review text exceeding max length" do
      user = user_fixture()
      admin = admin_fixture()
      today = Date.utc_today()

      trip = trip_fixture(%{
        admin_id: admin.id,
        departure_date: Date.add(today, -10),
        arrival_date: Date.add(today, -8)
      })

      _ticket = create_completed_ticket(user, trip)

      {:ok, review} = Trips.create_review(user, trip.id, %{
        "rating" => "5",
        "review_text" => "Original"
      })

      long_text = String.duplicate("a", 1001)

      {:error, changeset} = Trips.update_review(user, review.id, %{
        "rating" => "5",
        "review_text" => long_text
      })

      assert %Ecto.Changeset{} = changeset
      assert {"should be at most %{count} character(s)", _} = changeset.errors[:review_text]
    end
  end

  describe "delete_review/2" do
    test "deletes review successfully" do
      user = user_fixture()
      admin = admin_fixture()
      today = Date.utc_today()

      trip = trip_fixture(%{
        admin_id: admin.id,
        departure_date: Date.add(today, -10),
        arrival_date: Date.add(today, -8)
      })

      _ticket = create_completed_ticket(user, trip)

      {:ok, review} = Trips.create_review(user, trip.id, %{
        "rating" => "5",
        "review_text" => "Test review"
      })

      {:ok, deleted_review} = Trips.delete_review(user, review.id)

      assert deleted_review.id == review.id

      # Verify review is deleted
      assert_raise Ecto.NoResultsError, fn ->
        Trips.get_review!(review.id)
      end
    end

    test "fails to delete review when user is not the owner" do
      user1 = user_fixture()
      user2 = user_fixture(%{"email" => "user2@test.com"})
      admin = admin_fixture()
      today = Date.utc_today()

      trip = trip_fixture(%{
        admin_id: admin.id,
        departure_date: Date.add(today, -10),
        arrival_date: Date.add(today, -8)
      })

      _ticket = create_completed_ticket(user1, trip)

      {:ok, review} = Trips.create_review(user1, trip.id, %{
        "rating" => "5",
        "review_text" => "User1 review"
      })

      {:error, reason} = Trips.delete_review(user2, review.id)

      assert reason == "You can only modify your own reviews"

      # Verify review still exists
      existing_review = Trips.get_review!(review.id)
      assert existing_review.id == review.id
    end

    test "deleting review allows user to review again" do
      user = user_fixture()
      admin = admin_fixture()
      today = Date.utc_today()

      trip = trip_fixture(%{
        admin_id: admin.id,
        departure_date: Date.add(today, -10),
        arrival_date: Date.add(today, -8)
      })

      _ticket = create_completed_ticket(user, trip)

      {:ok, review} = Trips.create_review(user, trip.id, %{
        "rating" => "3",
        "review_text" => "First review"
      })

      {:ok, _deleted} = Trips.delete_review(user, review.id)

      # User should be able to create a new review
      {:ok, new_review} = Trips.create_review(user, trip.id, %{
        "rating" => "5",
        "review_text" => "Second review"
      })

      assert new_review.rating == 5
      assert new_review.review_text == "Second review"
    end
  end

  describe "calculate_average_rating/1" do
    test "returns nil for trip with no reviews" do
      admin = admin_fixture()
      today = Date.utc_today()

      trip = trip_fixture(%{
        admin_id: admin.id,
        departure_date: Date.add(today, 5),
        arrival_date: Date.add(today, 7)
      })

      assert Trips.calculate_average_rating(trip.id) == nil
    end

    test "calculates average rating correctly for trip with reviews" do
      user1 = user_fixture()
      user2 = user_fixture()
      admin = admin_fixture()
      today = Date.utc_today()

      trip = trip_fixture(%{
        admin_id: admin.id,
        departure_date: Date.add(today, -10),
        arrival_date: Date.add(today, -8)
      })

      # Create completed tickets
      _ticket1 = create_completed_ticket(user1, trip)
      _ticket2 = create_completed_ticket(user2, trip)

      # Create reviews with different ratings
      {:ok, _review1} = Trips.create_review(user1, trip.id, %{
        "rating" => "5",
        "review_text" => "Excellent!"
      })

      {:ok, _review2} = Trips.create_review(user2, trip.id, %{
        "rating" => "3",
        "review_text" => "Good"
      })

      # Average should be (5 + 3) / 2 = 4.0
      assert Trips.calculate_average_rating(trip.id) == 4.0
    end

    test "calculates average rating with decimal precision" do
      user1 = user_fixture()
      user2 = user_fixture()
      user3 = user_fixture()
      admin = admin_fixture()
      today = Date.utc_today()

      trip = trip_fixture(%{
        admin_id: admin.id,
        departure_date: Date.add(today, -10),
        arrival_date: Date.add(today, -8)
      })

      # Create completed tickets
      _ticket1 = create_completed_ticket(user1, trip)
      _ticket2 = create_completed_ticket(user2, trip)
      _ticket3 = create_completed_ticket(user3, trip)

      # Create reviews: 5, 4, 3 = 12 / 3 = 4.0
      {:ok, _review1} = Trips.create_review(user1, trip.id, %{"rating" => "5"})
      {:ok, _review2} = Trips.create_review(user2, trip.id, %{"rating" => "4"})
      {:ok, _review3} = Trips.create_review(user3, trip.id, %{"rating" => "3"})

      assert Trips.calculate_average_rating(trip.id) == 4.0
    end

    test "rounds average rating to 1 decimal place" do
      user1 = user_fixture()
      user2 = user_fixture()
      admin = admin_fixture()
      today = Date.utc_today()

      trip = trip_fixture(%{
        admin_id: admin.id,
        departure_date: Date.add(today, -10),
        arrival_date: Date.add(today, -8)
      })

      # Create completed tickets
      _ticket1 = create_completed_ticket(user1, trip)
      _ticket2 = create_completed_ticket(user2, trip)

      # Create reviews: 5, 4 = 9 / 2 = 4.5
      {:ok, _review1} = Trips.create_review(user1, trip.id, %{"rating" => "5"})
      {:ok, _review2} = Trips.create_review(user2, trip.id, %{"rating" => "4"})

      assert Trips.calculate_average_rating(trip.id) == 4.5
    end
  end

  describe "calculate_average_ratings_for_trips/1" do
    test "returns empty map for empty list" do
      assert Trips.calculate_average_ratings_for_trips([]) == %{}
    end

    test "calculates average ratings for multiple trips" do
      user1 = user_fixture()
      user2 = user_fixture()
      admin = admin_fixture()
      today = Date.utc_today()

      trip1 = trip_fixture(%{
        admin_id: admin.id,
        departure_date: Date.add(today, -10),
        arrival_date: Date.add(today, -8)
      })

      trip2 = trip_fixture(%{
        admin_id: admin.id,
        departure_date: Date.add(today, -10),
        arrival_date: Date.add(today, -8)
      })

      trip3 = trip_fixture(%{
        admin_id: admin.id,
        departure_date: Date.add(today, -10),
        arrival_date: Date.add(today, -8)
      })

      # Create tickets and reviews for trip1
      _ticket1 = create_completed_ticket(user1, trip1)
      {:ok, _review1} = Trips.create_review(user1, trip1.id, %{"rating" => "5"})

      # Create tickets and reviews for trip2
      _ticket2 = create_completed_ticket(user1, trip2)
      {:ok, _review2} = Trips.create_review(user1, trip2.id, %{"rating" => "4"})
      _ticket3 = create_completed_ticket(user2, trip2)
      {:ok, _review3} = Trips.create_review(user2, trip2.id, %{"rating" => "3"})

      # trip3 has no reviews

      result = Trips.calculate_average_ratings_for_trips([trip1.id, trip2.id, trip3.id])

      assert result[trip1.id] == 5.0
      assert result[trip2.id] == 3.5
      assert result[trip3.id] == nil
    end
  end

  describe "count_reviews_for_trip/1" do
    test "returns 0 for trip with no reviews" do
      admin = admin_fixture()
      today = Date.utc_today()

      trip = trip_fixture(%{
        admin_id: admin.id,
        departure_date: Date.add(today, 5),
        arrival_date: Date.add(today, 7)
      })

      assert Trips.count_reviews_for_trip(trip.id) == 0
    end

    test "returns correct count for trip with reviews" do
      user1 = user_fixture()
      user2 = user_fixture()
      admin = admin_fixture()
      today = Date.utc_today()

      trip = trip_fixture(%{
        admin_id: admin.id,
        departure_date: Date.add(today, -10),
        arrival_date: Date.add(today, -8)
      })

      # Create completed tickets
      _ticket1 = create_completed_ticket(user1, trip)
      _ticket2 = create_completed_ticket(user2, trip)

      # Create reviews
      {:ok, _review1} = Trips.create_review(user1, trip.id, %{"rating" => "5"})
      {:ok, _review2} = Trips.create_review(user2, trip.id, %{"rating" => "4"})

      assert Trips.count_reviews_for_trip(trip.id) == 2
    end
  end
end
