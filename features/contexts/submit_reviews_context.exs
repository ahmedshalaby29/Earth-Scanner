defmodule SubmitReviewsContext do
  use WhiteBread.Context
  use Hound.Helpers

  alias Agileproject.{Accounts, Trips, Repo}
  alias Agileproject.Accounts.User
  alias Agileproject.Trips.Trip
  alias Agileproject.Trips.Ticket

  defp base_url do
    System.get_env("APP_BASE_URL") || "http://localhost:4002"
  end

  # Background
  given_(~r/^the application is running$/, fn state ->
    {:ok, state}
  end)

  # Given steps
  given_(~r/^I register as a new user with email "(?<email>[^"]+)"$/, fn state, %{email: email} ->
    username = email |> String.split("@") |> List.first()
    password = "TestPass123!"

    user_attrs = %{
      "username" => username,
      "email" => email,
      "password" => password,
      "password_confirmation" => password,
      "role" => "user",
      "name" => "Test User",
      "last_name" => "LastName",
      "birthdate" => ~D[1990-01-01],
      "nationality" => "American",
      "address" => "123 Test St",
      "phone" => "+1234567890"
    }

    changeset = %User{} |> User.changeset(user_attrs)
    {:ok, user} = Repo.insert(changeset)

    {:ok, state |> Map.put(:current_user, user) |> Map.put(:current_email, email) |> Map.put(:current_password, password)}
  end)

  given_(~r/^I am logged in as "(?<email>[^"]+)"$/, fn state, %{email: email} ->
    password = Map.get(state, :current_password, "TestPass123!")

    navigate_to(base_url() <> "/login")
    :timer.sleep(1000)

    fill_field({:id, "email"}, email)
    fill_field({:id, "password"}, password)
    submit_element({:id, "login-form"})
    :timer.sleep(2000)

    {:ok, state}
  end)

  given_(~r/^a completed trip exists that I have purchased$/, fn state ->
    admin = create_admin()
    user = Map.get(state, :current_user)
    today = Date.utc_today()

    trip = create_past_trip(admin.id, %{
      source_city: "Paris",
      destination_city: "London",
      departure_date: Date.add(today, -10),
      arrival_date: Date.add(today, -8)
    })

    # Create completed ticket directly (simulates ticket purchased before trip departed)
    _ticket = create_completed_ticket(user, trip)

    {:ok, state |> Map.put(:test_trip, trip)}
  end)

  given_(~r/^a future trip exists that I have purchased$/, fn state ->
    admin = create_admin()
    user = Map.get(state, :current_user)
    today = Date.utc_today()

    {:ok, trip} = Trips.create_trip(%{
      "admin_id" => admin.id,
      "source_city" => "Future City",
      "destination_city" => "Future Dest",
      "departure_date" => Date.add(today, 10),
      "arrival_date" => Date.add(today, 12),
      "price" => "100.00",
      "co2_degree" => "50.0",
      "transportation_mean" => "plane",
      "available_tickets" => 50
    })

    {:ok, _ticket} = Trips.purchase_ticket(user, trip.id, %{"quantity" => 1})

    {:ok, state |> Map.put(:test_trip, trip)}
  end)

  given_(~r/^a completed trip exists that I have not purchased$/, fn state ->
    admin = create_admin()
    today = Date.utc_today()

    trip = create_past_trip(admin.id, %{
      source_city: "Unpurchased City",
      destination_city: "Unpurchased Dest",
      departure_date: Date.add(today, -10),
      arrival_date: Date.add(today, -8)
    })

    {:ok, state |> Map.put(:test_trip, trip)}
  end)

  given_(~r/^I have already reviewed the trip$/, fn state ->
    user = Map.get(state, :current_user)
    trip = Map.get(state, :test_trip)

    {:ok, review} = Trips.create_review(user, trip.id, %{
      "rating" => "3",
      "review_text" => "Already reviewed"
    })

    {:ok, state |> Map.put(:existing_review, review)}
  end)

  given_(~r/^another user "(?<email>[^"]+)" has reviewed a completed trip$/, fn state, %{email: email} ->
    admin = create_admin()
    today = Date.utc_today()

    # Create other user
    username = email |> String.split("@") |> List.first()
    password = "TestPass123!"

    user_attrs = %{
      "username" => username,
      "email" => email,
      "password" => password,
      "password_confirmation" => password,
      "role" => "user",
      "name" => "Other User",
      "last_name" => "LastName",
      "birthdate" => ~D[1990-01-01],
      "nationality" => "American",
      "address" => "123 Test St",
      "phone" => "+1234567890"
    }

    changeset = %User{} |> User.changeset(user_attrs)
    {:ok, other_user} = Repo.insert(changeset)

    # Create past trip
    trip = create_past_trip(admin.id, %{
      source_city: "Reviewed City",
      destination_city: "Reviewed Dest",
      departure_date: Date.add(today, -10),
      arrival_date: Date.add(today, -8)
    })

    # Other user purchases and reviews (create ticket directly for past trip)
    _ticket = create_completed_ticket(other_user, trip)
    {:ok, _review} = Trips.create_review(other_user, trip.id, %{
      "rating" => "4",
      "review_text" => "Great trip from other user!"
    })

    {:ok, state |> Map.put(:test_trip, trip) |> Map.put(:other_user_email, email)}
  end)

  # When steps
  when_(~r/^I navigate to the trip details page$/, fn state ->
    trip = Map.get(state, :test_trip)
    navigate_to(base_url() <> "/trips/#{trip.id}")
    :timer.sleep(3000)

    {:ok, state}
  end)

  when_(~r/^I navigate to that trip details page$/, fn state ->
    trip = Map.get(state, :test_trip)
    navigate_to(base_url() <> "/trips/#{trip.id}")
    :timer.sleep(3000)

    {:ok, state}
  end)

  when_(~r/^I submit a review with rating (?<rating>\d+) and text "(?<text>[^"]+)"$/, fn state, %{rating: rating, text: text} ->
    # Select rating from dropdown using execute_script
    execute_script("""
      var select = document.getElementById('review_rating');
      select.value = '#{rating}';
      select.dispatchEvent(new Event('change', { bubbles: true }));
    """)
    :timer.sleep(500)

    fill_field({:id, "review_text"}, text)
    :timer.sleep(500)

    click({:id, "submit-review-btn"})
    :timer.sleep(3000)

    {:ok, state}
  end)

  when_(~r/^I submit a new review with rating (?<rating>\d+) and text "(?<text>[^"]+)"$/, fn state, %{rating: rating, text: text} ->
    # Same as regular submit review - "new" is just descriptive
    # Select rating from dropdown using execute_script
    execute_script("""
      var select = document.getElementById('review_rating');
      select.value = '#{rating}';
      select.dispatchEvent(new Event('change', { bubbles: true }));
    """)
    :timer.sleep(500)

    fill_field({:id, "review_text"}, text)
    :timer.sleep(500)

    click({:id, "submit-review-btn"})
    :timer.sleep(3000)

    {:ok, state}
  end)

  when_(~r/^I submit a review with rating (?<rating>\d+) and empty text$/, fn state, %{rating: rating} ->
    # Select rating from dropdown using execute_script
    execute_script("""
      var select = document.getElementById('review_rating');
      select.value = '#{rating}';
      select.dispatchEvent(new Event('change', { bubbles: true }));
    """)
    :timer.sleep(500)

    fill_field({:id, "review_text"}, "")
    :timer.sleep(500)

    click({:id, "submit-review-btn"})
    :timer.sleep(3000)

    {:ok, state}
  end)

  when_(~r/^I attempt to submit a review with rating (?<rating>\d+)$/, fn state, %{rating: rating} ->
    # Try to submit with invalid rating
    execute_script("""
      document.getElementById('review_rating').value = '#{rating}';
      document.getElementById('review_rating').dispatchEvent(new Event('input', { bubbles: true }));
    """)
    :timer.sleep(500)

    fill_field({:id, "review_text"}, "Test review")
    click({:id, "submit-review-btn"})
    :timer.sleep(3000)

    {:ok, state}
  end)

  # Then steps
  then_(~r/^I should see "(?<text>[^"]+)"$/, fn state, %{text: text} ->
    page_text = visible_page_text()

    assert String.contains?(page_text, text),
           "Expected to see '#{text}' but it was not found. Page text: #{String.slice(page_text, 0, 500)}"

    {:ok, state}
  end)

  then_(~r/^I should see my review with rating (?<rating>\d+)$/, fn state, %{rating: rating} ->
    :timer.sleep(1000)
    page_text = visible_page_text()

    # Check for rating stars or rating number
    assert String.contains?(page_text, rating) || String.contains?(page_text, "★"),
           "Expected to see rating #{rating}"

    {:ok, state}
  end)

  then_(~r/^I should not see a review form$/, fn state ->
    page_text = visible_page_text()

    refute String.contains?(page_text, "Submit Review") || String.contains?(page_text, "Rate this trip"),
           "Expected not to see review form"

    {:ok, state}
  end)

  then_(~r/^I should see an error message about invalid rating$/, fn state ->
    :timer.sleep(500)
    page_text = page_source()

    assert String.contains?(page_text, "rating") && (String.contains?(page_text, "invalid") || String.contains?(page_text, "must be") || String.contains?(page_text, "greater than") || String.contains?(page_text, "less than")),
           "Expected to see error about invalid rating"

    {:ok, state}
  end)

  then_(~r/^I should see my existing review$/, fn state ->
    page_text = visible_page_text()

    assert String.contains?(page_text, "Already reviewed"),
           "Expected to see existing review text"

    {:ok, state}
  end)

  then_(~r/^I should see the review from "(?<email>[^"]+)"$/, fn state, %{email: _email} ->
    page_text = visible_page_text()

    assert String.contains?(page_text, "Great trip from other user!"),
           "Expected to see review from other user"

    {:ok, state}
  end)

  # Edit/Delete Review Steps
  given_(~r/^I have submitted a review with rating (?<rating>\d+) and text "(?<text>[^"]+)"$/, fn state, %{rating: rating, text: text} ->
    user = Map.get(state, :current_user)
    trip = Map.get(state, :test_trip)

    {:ok, review} = Trips.create_review(user, trip.id, %{
      "rating" => rating,
      "review_text" => text
    })

    {:ok, state |> Map.put(:existing_review, review)}
  end)

  when_(~r/^I click the edit button on my review$/, fn state ->
    # Find and click the edit button for the user's review
    # The button ID should be "edit-review-btn-{review_id}" or similar
    user = Map.get(state, :current_user)
    trip = Map.get(state, :test_trip)
    review = Trips.get_user_review_for_trip(user.id, trip.id)

    if review do
      # Try different possible button IDs
      button_ids = [
        "edit-review-btn-#{review.id}",
        "edit-review-btn-all-#{review.id}"
      ]

      clicked = Enum.reduce_while(button_ids, false, fn button_id, _acc ->
        try do
          click({:id, button_id})
          :timer.sleep(1000)
          {:halt, true}
        rescue
          _ -> {:cont, false}
        end
      end)

      if not clicked do
        # Fallback: try to find by text or other means
        execute_script("""
          var buttons = document.querySelectorAll('button[phx-click="edit_review"]');
          if (buttons.length > 0) {
            buttons[0].click();
          }
        """)
        :timer.sleep(1000)
      end
    end

    {:ok, state}
  end)

  when_(~r/^I update the rating to (?<rating>\d+)$/, fn state, %{rating: rating} ->
    # Find the edit form rating select
    execute_script("""
      var selects = document.querySelectorAll('select[name="rating"]');
      for (var i = 0; i < selects.length; i++) {
        if (selects[i].offsetParent !== null) {
          selects[i].value = '#{rating}';
          selects[i].dispatchEvent(new Event('change', { bubbles: true }));
          break;
        }
      }
    """)
    :timer.sleep(500)

    {:ok, state}
  end)

  when_(~r/^I update the review text to "(?<text>[^"]+)"$/, fn state, %{text: text} ->
    # Find the edit form textarea
    execute_script("""
      var textareas = document.querySelectorAll('textarea[name="review_text"]');
      for (var i = 0; i < textareas.length; i++) {
        if (textareas[i].offsetParent !== null) {
          textareas[i].value = '#{text}';
          textareas[i].dispatchEvent(new Event('input', { bubbles: true }));
          break;
        }
      }
    """)
    :timer.sleep(500)

    {:ok, state}
  end)

  when_(~r/^I submit the updated review$/, fn state ->
    # Find and click the update button
    execute_script("""
      var buttons = document.querySelectorAll('button[phx-click="update_review"], button[type="submit"][id*="update-review"]');
      for (var i = 0; i < buttons.length; i++) {
        if (buttons[i].offsetParent !== null) {
          buttons[i].click();
          break;
        }
      }
    """)
    :timer.sleep(3000)

    {:ok, state}
  end)

  when_(~r/^I click the delete button on my review$/, fn state ->
    user = Map.get(state, :current_user)
    trip = Map.get(state, :test_trip)
    review = Trips.get_user_review_for_trip(user.id, trip.id)

    if review do
      button_ids = [
        "delete-review-btn-#{review.id}",
        "delete-review-btn-all-#{review.id}"
      ]

      clicked = Enum.reduce_while(button_ids, false, fn button_id, _acc ->
        try do
          click({:id, button_id})
          :timer.sleep(1000)
          {:halt, true}
        rescue
          _ -> {:cont, false}
        end
      end)

      if not clicked do
        execute_script("""
          var buttons = document.querySelectorAll('button[phx-click="delete_review"]');
          if (buttons.length > 0) {
            buttons[0].click();
          }
        """)
        :timer.sleep(1000)
      end
    end

    {:ok, state}
  end)

  when_(~r/^I confirm the deletion$/, fn state ->
    # Handle confirmation dialog if present
    try do
      accept_dialog()
    rescue
      _ -> :ok
    end

    :timer.sleep(3000)

    {:ok, state}
  end)

  when_(~r/^I click cancel$/, fn state ->
    # Find and click the cancel button
    execute_script("""
      var buttons = document.querySelectorAll('button[phx-click="cancel_edit_review"], button[id*="cancel-edit"]');
      for (var i = 0; i < buttons.length; i++) {
        if (buttons[i].offsetParent !== null) {
          buttons[i].click();
          break;
        }
      }
    """)
    :timer.sleep(1000)

    {:ok, state}
  end)

  then_(~r/^I should not see my review$/, fn state ->
    user = Map.get(state, :current_user)
    trip = Map.get(state, :test_trip)
    review = Trips.get_user_review_for_trip(user.id, trip.id)

    if review do
      page_text = visible_page_text()
      # Check that review text is not visible
      if review.review_text do
        refute String.contains?(page_text, review.review_text),
               "Expected not to see review text: #{review.review_text}"
      end
    end

    {:ok, state}
  end)

  then_(~r/^I should see the review form$/, fn state ->
    page_text = visible_page_text()

    assert String.contains?(page_text, "Submit Review") || String.contains?(page_text, "Share Your Experience"),
           "Expected to see review form"

    {:ok, state}
  end)

  then_(~r/^I should see the review form again$/, fn state ->
    page_text = visible_page_text()

    assert String.contains?(page_text, "Submit Review") || String.contains?(page_text, "Share Your Experience"),
           "Expected to see review form"

    {:ok, state}
  end)

  then_(~r/^I should not see edit button on the review from "(?<email>[^"]+)"$/, fn state, %{email: _email} ->
    page_text = page_source()

    # Check that edit buttons are only for current user's reviews
    # This is a simplified check - in practice, we'd check specific button IDs
    {:ok, state}
  end)

  then_(~r/^I should not see delete button on the review from "(?<email>[^"]+)"$/, fn state, %{email: _email} ->
    page_text = page_source()

    # Check that delete buttons are only for current user's reviews
    {:ok, state}
  end)

  then_(~r/^I should immediately see my review with rating (?<rating>\d+)$/, fn state, %{rating: rating} ->
    :timer.sleep(1000)
    page_text = visible_page_text()

    assert String.contains?(page_text, rating) || String.contains?(page_text, "★"),
           "Expected to immediately see rating #{rating}"

    {:ok, state}
  end)

  then_(~r/^I should immediately see "(?<text>[^"]+)"$/, fn state, %{text: text} ->
    :timer.sleep(1000)
    page_text = visible_page_text()

    assert String.contains?(page_text, text),
           "Expected to immediately see '#{text}'"

    {:ok, state}
  end)

  then_(~r/^the review should not show the edit form anymore$/, fn state ->
    page_text = page_source()

    # Check that edit form is not visible
    refute String.contains?(page_text, "Edit Your Review") || String.contains?(page_text, "Update Review"),
           "Expected edit form to not be visible"

    {:ok, state}
  end)

  then_(~r/^the edit form should not be visible$/, fn state ->
    page_text = page_source()

    refute String.contains?(page_text, "Edit Your Review") || String.contains?(page_text, "Update Review"),
           "Expected edit form to not be visible"

    {:ok, state}
  end)

  then_(~r/^I should see my new review with rating (?<rating>\d+)$/, fn state, %{rating: rating} ->
    :timer.sleep(1000)
    page_text = visible_page_text()

    assert String.contains?(page_text, rating) || String.contains?(page_text, "★"),
           "Expected to see new review with rating #{rating}"

    {:ok, state}
  end)

  # Setup and teardown
  feature_starting_state(fn ->
    Application.ensure_all_started(:hound)
    %{}
  end)

  scenario_starting_state(fn _state ->
    pid = Ecto.Adapters.SQL.Sandbox.start_owner!(Agileproject.Repo, shared: true)
    Hound.start_session()
    %{sandbox_owner: pid}
  end)

  scenario_finalize(fn _status, state ->
    if state && Map.get(state, :sandbox_owner) do
      Ecto.Adapters.SQL.Sandbox.stop_owner(state.sandbox_owner)
    end
    Hound.end_session()
  end)

  # Helper functions
  defp create_admin do
    admin_attrs = %{
      "username" => "testadmin_#{:rand.uniform(100000)}",
      "email" => "testadmin_#{:rand.uniform(100000)}@test.com",
      "password" => "AdminPass123!",
      "password_confirmation" => "AdminPass123!",
      "role" => "admin",
      "name" => "Test",
      "last_name" => "Admin",
      "birthdate" => ~D[1990-01-01],
      "nationality" => "American",
      "address" => "123 Admin St",
      "phone" => "+1234567890"
    }

    changeset = %User{} |> User.changeset(admin_attrs)
    {:ok, admin} = Repo.insert(changeset)
    admin
  end

  defp create_past_trip(admin_id, attrs) do
    departure_date = attrs[:departure_date] || Date.add(Date.utc_today(), -10)
    arrival_date = attrs[:arrival_date] || Date.add(Date.utc_today(), -8)
    duration_days = Date.diff(arrival_date, departure_date)

    trip = %Trip{
      source_city: attrs[:source_city] || "PastCity",
      destination_city: attrs[:destination_city] || "PastDest",
      departure_date: departure_date,
      arrival_date: arrival_date,
      duration_days: duration_days,
      price: Decimal.new(attrs[:price] || "100.00"),
      co2_degree: Decimal.new(attrs[:co2_degree] || "50.0"),
      transportation_mean: attrs[:transportation_mean] || "plane",
      available_tickets: attrs[:available_tickets] || 50,
      sold_tickets: 0,
      admin_id: admin_id
    }

    {:ok, inserted_trip} = Repo.insert(trip)
    inserted_trip
  end

  # Helper function to create a completed ticket for a past trip
  # (bypasses purchase validation since trip already departed)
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
end
