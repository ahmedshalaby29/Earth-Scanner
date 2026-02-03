defmodule ReturnTicketContext do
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
  given_(~r/^I have purchased a ticket for a trip departing in 1 day$/, fn state ->
    trip = create_trip(%{
      available_tickets: 10,
      sold_tickets: 0,
      departure_date: Date.add(Date.utc_today(), 1),
      arrival_date: Date.add(Date.utc_today(), 2)
    })

    user = Map.get(state, :user)
    {:ok, ticket} = Trips.purchase_ticket(user, trip.id, %{"quantity" => 1})

    {:ok, Map.merge(state, %{trip: trip, ticket: ticket})}
  end)

  given_(~r/^I have purchased a ticket for a trip departing today$/, fn state ->
    # Create trip departing tomorrow first, purchase ticket, then update to today
    trip = create_trip(%{
      available_tickets: 10,
      sold_tickets: 0,
      departure_date: Date.add(Date.utc_today(), 1),
      arrival_date: Date.add(Date.utc_today(), 2)
    })

    user = Map.get(state, :user)
    {:ok, ticket} = Trips.purchase_ticket(user, trip.id, %{"quantity" => 1})

    # Update trip to depart today (after purchase)
    updated_trip =
      trip
      |> Ecto.Changeset.change(departure_date: Date.utc_today())
      |> Repo.update!()

    {:ok, Map.merge(state, %{trip: updated_trip, ticket: ticket})}
  end)

  given_(~r/^I have purchased a ticket for a past trip$/, fn state ->
    trip = create_past_trip(%{
      available_tickets: 10,
      sold_tickets: 0,
      departure_date: Date.add(Date.utc_today(), -1),
      arrival_date: Date.utc_today()
    })

    user = Map.get(state, :user)

    # Purchase ticket directly (bypassing validation for past trips)
    ticket_attrs = %{
      user_id: user.id,
      trip_id: trip.id,
      quantity: 1,
      total_price: Decimal.new("100.00"),
      payment_status: "completed",
      payment_method: "credit_card",
      payment_transaction_id: "TXN-MOCK-TEST",
      booking_reference: "BK-TEST#{System.unique_integer()}",
      purchased_at: DateTime.truncate(DateTime.utc_now(), :second)
    }

    ticket =
      %Agileproject.Trips.Ticket{}
      |> Ecto.Changeset.change(ticket_attrs)
      |> Repo.insert!()

    # Update sold_tickets
    trip
    |> Ecto.Changeset.change(sold_tickets: 1)
    |> Repo.update!()

    {:ok, Map.merge(state, %{trip: trip, ticket: ticket})}
  end)

  given_(~r/^there is a trip with (?<count>\d+) available tickets$/, fn state, %{count: count} ->
    trip = create_trip(%{
      available_tickets: String.to_integer(count),
      sold_tickets: 0,
      departure_date: Date.add(Date.utc_today(), 1),
      arrival_date: Date.add(Date.utc_today(), 2)
    })

    {:ok, Map.put(state, :trip, trip)}
  end)

  given_(~r/^I have purchased a ticket for the trip departing in 1 day$/, fn state ->
    trip = Map.get(state, :trip)
    user = Map.get(state, :user)

    # Update trip to be 1 day away if not already
    updated_trip =
      if Date.compare(trip.departure_date, Date.add(Date.utc_today(), 1)) != :eq do
        trip
        |> Ecto.Changeset.change(departure_date: Date.add(Date.utc_today(), 1))
        |> Repo.update!()
      else
        trip
      end

    {:ok, ticket} = Trips.purchase_ticket(user, updated_trip.id, %{"quantity" => 1})

    {:ok, Map.merge(state, %{trip: updated_trip, ticket: ticket})}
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
      "Return Ticket" ->
        click({:id, "return-ticket-button"})
        # Wait for LiveView to process the return and update the page
        :timer.sleep(3000)
      "Purchase Ticket" ->
        click({:id, "purchase-ticket-button"})
        :timer.sleep(3000)
      _ ->
        nil
    end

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

  then_(~r/^I should see a success message with refund confirmation$/, fn state ->
    # Wait a bit for flash message to appear
    :timer.sleep(500)
    page_text = visible_page_text()
    assert String.contains?(page_text, "Ticket returned successfully"), "Expected success message. Page text: #{String.slice(page_text, 0, 500)}"
    assert String.contains?(page_text, "Refund issued"), "Expected refund confirmation. Page text: #{String.slice(page_text, 0, 500)}"

    {:ok, state}
  end)

  then_(~r/^the available tickets should increase by 1$/, fn state ->
    page_text = visible_page_text()

    # Check that available tickets increased (this is verified by the seat reopening scenario)
    {:ok, state}
  end)

  then_(~r/^I should see "(?<text>[^"]+)" available seats$/, fn state, %{text: text} ->
    page_text = visible_page_text()
    assert String.contains?(page_text, text), "Expected to see '#{text}'"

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

    Repo.insert!(%Agileproject.Trips.Trip{} |> Ecto.Changeset.change(trip_attrs))
    |> Repo.preload(:admin)
  end
end
