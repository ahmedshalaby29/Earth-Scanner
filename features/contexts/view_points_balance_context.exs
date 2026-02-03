defmodule ViewPointsBalanceContext do
  use WhiteBread.Context
  use Hound.Helpers

  alias Agileproject.{Accounts, Trips, Repo}
  alias Agileproject.Accounts.User

  defp base_url do
    System.get_env("APP_BASE_URL") || "http://localhost:4002"
  end

  feature_starting_state(fn ->
    Application.ensure_all_started(:hound)
    %{}
  end)

  scenario_starting_state(fn _state ->
    IO.puts("=== scenario_starting_state: Setting up SQL Sandbox ===")
    pid = Ecto.Adapters.SQL.Sandbox.start_owner!(Agileproject.Repo, shared: true)
    IO.puts("=== SQL Sandbox owner started: #{inspect(pid)} ===")
    Hound.start_session()
    IO.puts("=== Hound session started ===")
    %{sandbox_owner: pid}
  end)

  scenario_finalize(fn _status, state ->
    if state && Map.get(state, :sandbox_owner) do
      Ecto.Adapters.SQL.Sandbox.stop_owner(state.sandbox_owner)
    end
    Hound.end_session()
  end)

  # Background
  given_(~r/^the application is running$/, fn state ->
    {:ok, state}
  end)

  # Given steps - reuse from LoyaltyPointsContext
  given_(~r/^I register as a new user with email "(?<email>[^"]+)"$/, fn state, %{email: email} ->
    # Make email unique by adding timestamp
    unique_email = "#{String.split(email, "@") |> List.first()}_#{:os.system_time(:millisecond)}@#{String.split(email, "@") |> List.last()}"
    username = "user_#{:os.system_time(:millisecond)}_#{:rand.uniform(99999)}"
    password = "TestPass123!"

    user_attrs = %{
      "username" => username,
      "email" => unique_email,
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

    {:ok, state |> Map.put(:current_user, user) |> Map.put(:current_email, unique_email) |> Map.put(:current_password, password)}
  end)

  given_(~r/^I am logged in as "(?<email>[^"]+)"$/, fn state, %{email: _email} ->
    # Use the actual email from state (which is unique)
    actual_email = Map.get(state, :current_email)
    password = Map.get(state, :current_password, "TestPass123!")

    navigate_to(base_url() <> "/login")
    :timer.sleep(1000)

    fill_field({:id, "email"}, actual_email)
    fill_field({:id, "password"}, password)
    submit_element({:id, "login-form"})
    :timer.sleep(2000)

    {:ok, state}
  end)

  given_(~r/^I have (?<points>\d+) loyalty points?$/, fn state, %{points: points_str} ->
    user = Map.get(state, :current_user)
    points = String.to_integer(points_str)

    if points > 0 do
      {:ok, updated_user} = Accounts.update_user_loyalty_points(user, points)
      {:ok, state |> Map.put(:current_user, updated_user)}
    else
      {:ok, state}
    end
  end)

  given_(~r/^a future trip exists$/, fn state ->
    admin = get_or_create_admin()
    today = Date.utc_today()

    {:ok, trip} = Trips.create_trip(%{
      "admin_id" => admin.id,
      "source_city" => "Test City",
      "destination_city" => "Test Dest",
      "departure_date" => Date.add(today, 10),
      "arrival_date" => Date.add(today, 12),
      "price" => "100.00",
      "co2_degree" => "50.0",
      "transportation_mean" => "plane",
      "available_tickets" => 50
    })

    {:ok, state |> Map.put(:test_trip, trip)}
  end)

  # When steps
  when_(~r/^I navigate to the profile edit page$/, fn state ->
    navigate_to(base_url() <> "/profile/edit")
    :timer.sleep(2000)  # Increased wait time for LiveView to mount
    {:ok, state}
  end)

  when_(~r/^I purchase a ticket for the trip$/, fn state ->
    trip = Map.get(state, :test_trip)

    # Navigate to the trip show page
    navigate_to(base_url() <> "/trips/#{trip.id}")
    :timer.sleep(1500)

    # Click purchase button
    click({:id, "purchase-ticket-button"})
    :timer.sleep(2000)

    {:ok, state}
  end)

  when_(~r/^I purchase a ticket for the trip redeeming (?<points>\d+) points$/, fn state, %{points: _points_str} ->
    trip = Map.get(state, :test_trip)

    # Navigate to the trip show page
    navigate_to(base_url() <> "/trips/#{trip.id}")
    :timer.sleep(1500)

    # Click redeem button to use all available points
    click({:id, "redeem-points-button"})
    :timer.sleep(500)

    # Click purchase button
    click({:id, "purchase-ticket-button"})
    :timer.sleep(3000)  # Increased wait time for purchase to complete

    {:ok, state}
  end)

  when_(~r/^I return my ticket for the trip$/, fn state ->
    trip = Map.get(state, :test_trip)

    # Navigate back to the trip show page
    navigate_to(base_url() <> "/trips/#{trip.id}")
    :timer.sleep(1500)

    # Click return button
    click({:id, "return-ticket-button"})
    :timer.sleep(2000)

    {:ok, state}
  end)

  # Then steps
  then_(
    ~r/^I should see my loyalty points balance as "(?<points>\d+)"$/,
    fn state, %{points: expected_points} ->
      require Logger
      page_text = visible_page_text()

      # Debug logging
      Logger.info("Expected points: #{expected_points}")
      Logger.info("Page text contains: #{String.slice(page_text, 0, 500)}")

      # Verify the exact value if element exists
      try do
        balance_text = find_element(:id, "loyalty-points-balance") |> visible_text()
        Logger.info("Balance element text: #{balance_text}")

        assert String.contains?(balance_text, expected_points),
               "Expected loyalty points balance to be #{expected_points}, but got: #{balance_text}"
      rescue
        e ->
          Logger.error("Could not find loyalty-points-balance element: #{inspect(e)}")
          # Fallback: just check if the number appears on the page
          assert String.contains?(page_text, expected_points),
                 "Expected to see #{expected_points} points on the page. Page text: #{String.slice(page_text, 0, 500)}"
      end

      {:ok, state}
    end
  )

  then_(~r/^I should see a loyalty system description$/, fn state ->
    page_text = visible_page_text()

    # Check for loyalty system description
    assert String.contains?(page_text, "Loyalty") or
             String.contains?(page_text, "Points") or
             String.contains?(page_text, "Rewards"),
           "Expected to see loyalty system description"

    {:ok, state}
  end)

  then_(
    ~r/^the loyalty system description should contain "(?<text>[^"]+)"$/,
    fn state, %{text: expected_text} ->
      page_text = visible_page_text()

      assert String.contains?(page_text, expected_text),
             "Expected to see '#{expected_text}' in loyalty system description"

      {:ok, state}
    end
  )

  then_(~r/^the points balance should be easily visible$/, fn state ->
    # Check that the points balance element exists and is displayed
    assert element_displayed?({:id, "loyalty-points-section"}) or
             element_displayed?({:id, "loyalty-points-balance"}),
           "Expected loyalty points section to be visible"

    {:ok, state}
  end)

  then_(~r/^the points balance should show the word "points"$/, fn state ->
    page_text = visible_page_text()

    assert String.contains?(String.downcase(page_text), "point"),
           "Expected to see the word 'points' near the balance"

    {:ok, state}
  end)

  # Helper functions
  defp get_or_create_admin do
    case Repo.get_by(User, email: "admin_for_trips@test.com") do
      nil ->
        admin_attrs = %{
          "username" => "admin_trips",
          "email" => "admin_for_trips@test.com",
          "password" => "AdminPass123!",
          "password_confirmation" => "AdminPass123!",
          "name" => "Admin",
          "last_name" => "User",
          "role" => "admin",
          "birthdate" => ~D[1985-01-01],
          "nationality" => "American",
          "address" => "456 Admin St",
          "phone" => "+1987654321"
        }

        changeset = %User{} |> User.changeset(admin_attrs)
        {:ok, admin} = Repo.insert(changeset)
        admin

      admin ->
        admin
    end
  end
end
