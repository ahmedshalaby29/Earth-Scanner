defmodule PurchaseTicketContext do
  use WhiteBread.Context
  use Hound.Helpers

  alias Agileproject.{Accounts, Trips, Repo}
  import Agileproject.AccountsFixtures

  defp base_url do
    System.get_env("APP_BASE_URL") || "http://localhost:4002"
  end

  # Background steps
  given_(~r/^I am a regular user$/, fn state ->
    user = user_fixture(%{"email" => "user#{System.unique_integer()}@example.com", "role" => "user"})
    password = "TestPass123"

    # Log in the user
    navigate_to(base_url() <> "/login")
    fill_field({:id, "email"}, user.email)
    fill_field({:id, "password"}, password)
    submit_element({:id, "login-form"})

    # Wait for redirect
    :timer.sleep(1000)

    {:ok, Map.put(state, :user, user)}
  end)

  given_(~r/^I am an admin user$/, fn state ->
    admin = admin_fixture(%{"email" => "admin#{System.unique_integer()}@example.com"})
    password = "AdminPass123"

    # Log in the admin
    navigate_to(base_url() <> "/login")
    fill_field({:id, "email"}, admin.email)
    fill_field({:id, "password"}, password)
    submit_element({:id, "login-form"})

    # Wait for redirect
    :timer.sleep(1000)

    {:ok, Map.put(state, :user, admin)}
  end)

  # Given steps
  given_(~r/^there is a trip with (?<count>\d+) available ticket(s)?$/, fn state, %{count: count} ->
    trip = create_trip(%{
      available_tickets: String.to_integer(count),
      sold_tickets: 0,
      departure_date: Date.add(Date.utc_today(), 30),
      arrival_date: Date.add(Date.utc_today(), 35)
    })

    {:ok, Map.put(state, :trip, trip)}
  end)

  given_(~r/^there is a past trip$/, fn state ->
    trip = create_past_trip(%{
      available_tickets: 10,
      sold_tickets: 0,
      departure_date: Date.add(Date.utc_today(), -10),
      arrival_date: Date.add(Date.utc_today(), -8)
    })

    {:ok, Map.put(state, :trip, trip)}
  end)

  given_(~r/^there is a sold out trip$/, fn state ->
    trip = create_trip(%{
      available_tickets: 10,
      sold_tickets: 10,
      departure_date: Date.add(Date.utc_today(), 30),
      arrival_date: Date.add(Date.utc_today(), 35)
    })

    {:ok, Map.put(state, :trip, trip)}
  end)

  given_(~r/^there is a trip that I created with (?<count>\d+) available tickets$/, fn state, %{count: count} ->
    # Create trip owned by the current admin user
    admin_id = Map.get(state, :user).id

    trip = create_trip(%{
      admin_id: admin_id,
      available_tickets: String.to_integer(count),
      sold_tickets: 0,
      departure_date: Date.add(Date.utc_today(), 30),
      arrival_date: Date.add(Date.utc_today(), 35)
    })

    {:ok, Map.put(state, :trip, trip)}
  end)

  given_(~r/^another regular user exists$/, fn state ->
    other_user = user_fixture(%{"email" => "other_user#{System.unique_integer()}@example.com", "role" => "user"})

    {:ok, Map.put(state, :other_user, other_user)}
  end)

  # When steps
  when_(~r/^I visit the trip details page$/, fn state ->
    trip = Map.get(state, :trip)
    navigate_to(base_url() <> "/trips/#{trip.id}")
    :timer.sleep(500)

    {:ok, state}
  end)

  when_(~r/^I click the "(?<button_text>[^"]+)" button$/, fn state, %{button_text: button_text} ->
    case button_text do
      "Purchase Ticket" ->
        click({:id, "purchase-ticket-button"})
        # Wait for LiveView to process the purchase and update the page
        :timer.sleep(3000)
      _ ->
        nil
    end

    {:ok, state}
  end)

  when_(~r/^I purchase a ticket for the trip$/, fn state ->
    trip = Map.get(state, :trip)
    user = Map.get(state, :user)

    {:ok, _ticket} = Trips.purchase_ticket(user, trip.id, %{"quantity" => 1})

    {:ok, state}
  end)

  when_(~r/^the other user purchases a ticket for the trip$/, fn state ->
    trip = Map.get(state, :trip)
    other_user = Map.get(state, :other_user)

    {:ok, _ticket} = Trips.purchase_ticket(other_user, trip.id, %{"quantity" => 1})

    {:ok, state}
  end)

  # Then steps
  then_(~r/^I should see a "(?<text>[^"]+)" button$/, fn state, %{text: text} ->
    page_text = visible_page_text()
    assert String.contains?(page_text, text), "Expected to see '#{text}' but it was not found"

    {:ok, state}
  end)

  then_(~r/^I should not see a "(?<text>[^"]+)" button$/, fn state, %{text: text} ->
    page_text = visible_page_text()
    refute String.contains?(page_text, text), "Expected not to see '#{text}' but it was found"

    {:ok, state}
  end)

  then_(~r/^I should see an "(?<text>[^"]+)" button$/, fn state, %{text: text} ->
    page_text = visible_page_text()
    assert String.contains?(page_text, text), "Expected to see '#{text}' but it was not found"

    {:ok, state}
  end)

  then_(~r/^I should see a "(?<text>[^"]+)" badge$/, fn state, %{text: text} ->
    # Wait a bit for LiveView to update the page
    :timer.sleep(1000)
    page_text = visible_page_text()
    assert String.contains?(page_text, text), "Expected to see '#{text}' but it was not found. Page text: #{String.slice(page_text, 0, 500)}"

    {:ok, state}
  end)

  then_(~r/^I should see a success message with booking reference$/, fn state ->
    # Wait a bit for flash message to appear
    :timer.sleep(500)
    page_text = visible_page_text()
    assert String.contains?(page_text, "Ticket purchased successfully"), "Expected success message. Page text: #{String.slice(page_text, 0, 500)}"
    assert String.contains?(page_text, "Booking reference"), "Expected booking reference. Page text: #{String.slice(page_text, 0, 500)}"

    {:ok, state}
  end)

  then_(~r/^the available tickets should decrease by 1$/, fn state ->
    page_text = visible_page_text()

    # Check that the page shows 9 / 10 available
    assert String.contains?(page_text, "9 / 10"), "Expected to see '9 / 10' available tickets"

    {:ok, state}
  end)

  then_(~r/^I should see "(?<text>[^"]+)" available seats$/, fn state, %{text: text} ->
    page_text = visible_page_text()
    assert String.contains?(page_text, text), "Expected to see '#{text}'"

    {:ok, state}
  end)

  then_(~r/^the trip should have (?<count>\d+) available tickets$/, fn state, %{count: count} ->
    trip = Map.get(state, :trip)
    updated_trip = Trips.get_trip!(trip.id)

    expected_available = String.to_integer(count)
    actual_available = updated_trip.available_tickets - updated_trip.sold_tickets

    assert actual_available == expected_available,
           "Expected #{expected_available} available tickets but found #{actual_available}"

    {:ok, state}
  end)

  # Setup Hound and SQL Sandbox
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

  # Helper functions
  defp create_trip(attrs) do
    # Use unique identifiers to avoid conflicts
    unique_id = System.unique_integer([:positive])
    admin = admin_fixture(%{
      "email" => "admin_trip_#{unique_id}@example.com",
      "username" => "admin_trip_#{unique_id}"
    })

    default_attrs = %{
      "admin_id" => admin.id,
      "source_city" => "Test City",
      "destination_city" => "Destination City",
      "price" => "100.00",
      "co2_degree" => "50.5",
      "transportation_mean" => "plane",
      "main_picture" => "/uploads/test.jpg"
    }

    merged_attrs =
      default_attrs
      |> Map.merge(Enum.into(attrs, %{}, fn {k, v} -> {to_string(k), v} end))

    {:ok, trip} = Trips.create_trip(merged_attrs)
    Trips.get_trip!(trip.id)
  end

  defp create_past_trip(attrs) do
    # Use unique identifiers to avoid conflicts
    unique_id = System.unique_integer([:positive])
    admin = admin_fixture(%{
      "email" => "admin_past_#{unique_id}@example.com",
      "username" => "admin_past_#{unique_id}"
    })

    departure = attrs[:departure_date]
    arrival = attrs[:arrival_date]
    duration_days = Date.diff(arrival, departure)

    trip_attrs = %{
      admin_id: admin.id,
      source_city: "Test City",
      destination_city: "Destination City",
      departure_date: departure,
      arrival_date: arrival,
      duration_days: duration_days,
      price: Decimal.new("100.00"),
      co2_degree: Decimal.new("50.5"),
      transportation_mean: "plane",
      available_tickets: attrs[:available_tickets],
      sold_tickets: attrs[:sold_tickets],
      main_picture: "/uploads/test.jpg"
    }

    Repo.insert!(%Trips.Trip{} |> Ecto.Changeset.change(trip_attrs))
    |> Repo.preload(:admin)
  end
end
