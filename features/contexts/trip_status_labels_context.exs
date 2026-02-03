defmodule TripStatusLabelsContext do
  use WhiteBread.Context
  use Hound.Helpers

  alias Agileproject.{Accounts, Trips, Repo}
  alias Decimal
  import Agileproject.AccountsFixtures
  import Ecto.Changeset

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

  # Given steps
  given_(~r/^there is a sold out trip$/, fn state ->
    trip = create_trip(%{
      available_tickets: 10,
      sold_tickets: 10,
      departure_date: Date.add(Date.utc_today(), 30),
      arrival_date: Date.add(Date.utc_today(), 35)
    })

    {:ok, Map.put(state, :trip, trip)}
  end)

  given_(~r/^I have purchased a ticket for a trip$/, fn state ->
    trip = create_trip(%{
      available_tickets: 10,
      sold_tickets: 0,
      departure_date: Date.add(Date.utc_today(), 30),
      arrival_date: Date.add(Date.utc_today(), 35)
    })

    user = Map.get(state, :user)
    {:ok, ticket} = Trips.purchase_ticket(user, trip.id, %{"quantity" => 1})

    {:ok, Map.merge(state, %{trip: trip, ticket: ticket})}
  end)

  given_(~r/^there is a trip with (?<count>\d+) available tickets$/, fn state, %{count: count} ->
    trip = create_trip(%{
      available_tickets: String.to_integer(count),
      sold_tickets: 0,
      departure_date: Date.add(Date.utc_today(), 30),
      arrival_date: Date.add(Date.utc_today(), 35)
    })

    {:ok, Map.put(state, :trip, trip)}
  end)

  given_(~r/^there is a trip with 1 available ticket$/, fn state ->
    trip = create_trip(%{
      available_tickets: 1,
      sold_tickets: 0,
      departure_date: Date.add(Date.utc_today(), 30),
      arrival_date: Date.add(Date.utc_today(), 35)
    })

    {:ok, Map.put(state, :trip, trip)}
  end)

  given_(~r/^I have purchased a ticket for the trip$/, fn state ->
    trip = Map.get(state, :trip)
    user = Map.get(state, :user)

    {:ok, ticket} = Trips.purchase_ticket(user, trip.id, %{"quantity" => 1})

    {:ok, Map.merge(state, %{ticket: ticket})}
  end)

  given_(~r/^I have returned my ticket for the trip$/, fn state ->
    user = Map.get(state, :user)
    ticket = Map.get(state, :ticket)

    {:ok, _returned_ticket} = Trips.return_ticket(user, ticket.id)

    {:ok, state}
  end)

  # When steps
  when_(~r/^I visit the trips page$/, fn state ->
    navigate_to(base_url() <> "/trips")
    :timer.sleep(500)

    {:ok, state}
  end)

  # Then steps
  then_(~r/^I should see a gray "Sold Out" label on the trip card$/, fn state ->
    page_text = visible_page_text()
    assert String.contains?(page_text, "Sold Out"), "Expected to see 'Sold Out' label"

    # Check for gray badge (badge-ghost or badge-neutral)
    html = page_source()
    assert String.contains?(html, "badge-ghost") or String.contains?(html, "badge-neutral"),
           "Expected gray badge class"

    {:ok, state}
  end)

  then_(~r/^I should see a green "Purchased" label on the trip card$/, fn state ->
    page_text = visible_page_text()
    assert String.contains?(page_text, "Purchased"), "Expected to see 'Purchased' label"

    # Check for green badge (badge-success)
    html = page_source()
    assert String.contains?(html, "badge-success"), "Expected green badge class"

    {:ok, state}
  end)

  then_(~r/^I should not see a "(?<text>[^"]+)" label on the trip card$/, fn state, %{text: text} ->
    page_text = visible_page_text()
    refute String.contains?(page_text, text), "Expected not to see '#{text}' label"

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
end
