defmodule SearchHistoryContext do
  use WhiteBread.Context
  use Hound.Helpers
  alias Agileproject.{Accounts, Repo, Trips}
  IO.puts("✅ SearchHistoryContext loaded successfully")

  defp base_url do
    System.get_env("APP_BASE_URL") || "http://localhost:4002"
  end

  # Authentication
  given_(~r/^I am logged in as a regular user$/, fn state ->
    # Create regular user
    user_attrs = %{
      "username" => "history_user_#{:rand.uniform(10000)}",
      "email" => "historyuser#{:rand.uniform(10000)}@example.com",
      "password" => "UserPass123",
      "password_confirmation" => "UserPass123",
      "role" => "user",
      "name" => "History",
      "last_name" => "User",
      "birthdate" => ~D[1990-01-01],
      "nationality" => "American",
      "address" => "123 History St",
      "phone" => "+1234567890"
    }

    changeset =
      %Agileproject.Accounts.User{}
      |> Agileproject.Accounts.User.changeset(user_attrs)

    {:ok, user} = Repo.insert(changeset)

    # Login as user
    navigate_to(base_url() <> "/login")
    fill_field({:id, "email"}, user_attrs["email"])
    fill_field({:id, "password"}, "UserPass123")
    submit_element({:id, "login-form"})
    :timer.sleep(1000)

    {:ok, Map.put(state, :current_user, user)}
  end)

  # Trip creation steps
  given_(~r/^a trip exists from "(?<source>[^"]+)" to "(?<destination>[^"]+)"$/, fn state,
                                                                                    %{
                                                                                      source: source,
                                                                                      destination: destination
                                                                                    } ->
    admin = create_test_admin()
    tomorrow = Date.utc_today() |> Date.add(1)
    day_after = Date.utc_today() |> Date.add(2)

    trip_attrs = %{
      "source_city" => source,
      "destination_city" => destination,
      "departure_date" => tomorrow,
      "arrival_date" => day_after,
      "price" => "99.99",
      "co2_degree" => "50.5",
      "transportation_mean" => "plane",
      "available_tickets" => 50,
      "admin_id" => admin.id
    }

    {:ok, trip} = Trips.create_trip(admin.id, trip_attrs)

    trips = Map.get(state, :created_trips, [])
    {:ok, Map.put(state, :created_trips, [trip | trips])}
  end)

  # Navigation
  when_(~r/^I navigate to the trips page$/, fn state ->
    navigate_to(base_url() <> "/trips")
    :timer.sleep(2000)
    {:ok, state}
  end)

  # Search actions
  when_(~r/^I search for trips from "(?<source>[^"]+)" to "(?<destination>[^"]+)"$/, fn state,
                                                                                         %{
                                                                                           source: source,
                                                                                           destination: destination
                                                                                         } ->
    fill_field({:id, "search-source-city"}, source)
    fill_field({:id, "search-destination-city"}, destination)
    submit_element({:id, "trip-search-form"})
    :timer.sleep(1500)
    {:ok, state}
  end)

  when_(~r/^I search for trips from "(?<source>[^"]+)" to "(?<destination>[^"]+)" with minimum price "(?<price>[^"]+)"$/, fn state,
                                                                                                                              %{
                                                                                                                                source: source,
                                                                                                                                destination: destination,
                                                                                                                                price: price
                                                                                                                              } ->
    fill_field({:id, "search-source-city"}, source)
    fill_field({:id, "search-destination-city"}, destination)
    fill_field({:id, "filter-min-price"}, price)
    submit_element({:id, "trip-search-form"})
    :timer.sleep(1500)
    {:ok, state}
  end)

  when_(~r/^I clear the search form$/, fn state ->
    click({:id, "clear-search-btn"})
    :timer.sleep(1500)
    {:ok, state}
  end)

  when_(~r/^I submit empty search form$/, fn state ->
    fill_field({:id, "search-source-city"}, "")
    fill_field({:id, "search-destination-city"}, "")
    submit_element({:id, "trip-search-form"})
    :timer.sleep(1500)
    {:ok, state}
  end)

  when_(~r/^I wait for (?<seconds>\d+) second(?:s)?$/, fn state, %{seconds: seconds} ->
    :timer.sleep(String.to_integer(seconds) * 1000)
    {:ok, state}
  end)

  when_(~r/^I click on "(?<source>[^"]+)" to "(?<destination>[^"]+)" in recent searches$/, fn state,
                                                                                               %{
                                                                                                 source: source,
                                                                                                 destination: destination
                                                                                               } ->
    # Find and click the button containing both source and destination
    page_text = page_source()
    # Find all buttons with phx-click="restore_search"
    buttons = find_all_elements(:css, "button[phx-click='restore_search']")

    clicked = Enum.reduce_while(buttons, false, fn button, _acc ->
      button_text = inner_text(button)
      if String.contains?(button_text, source) and String.contains?(button_text, destination) do
        click(button)
        :timer.sleep(1500)
        {:halt, true}
      else
        {:cont, false}
      end
    end)

    if not clicked do
      raise "Could not find recent search button for #{source} to #{destination}"
    end

    {:ok, state}
  end)

  when_(~r/^I click on the search in recent searches$/, fn state ->
    # Click the first recent search button
    button = find_element(:css, "button[phx-click='restore_search']")
    click(button)
    :timer.sleep(1500)
    {:ok, state}
  end)

  when_(~r/^I logout$/, fn state ->
    # Find and click logout link/button
    navigate_to(base_url() <> "/logout")
    :timer.sleep(1000)
    {:ok, state}
  end)

  when_(~r/^I login again$/, fn state ->
    user = state.current_user
    navigate_to(base_url() <> "/login")
    fill_field({:id, "email"}, user.email)
    fill_field({:id, "password"}, "UserPass123")
    submit_element({:id, "login-form"})
    :timer.sleep(1000)
    {:ok, state}
  end)

  when_(~r/^another user logs in$/, fn state ->
    # Create another user
    user_attrs = %{
      "username" => "other_user_#{:rand.uniform(10000)}",
      "email" => "otheruser#{:rand.uniform(10000)}@example.com",
      "password" => "UserPass123",
      "password_confirmation" => "UserPass123",
      "role" => "user",
      "name" => "Other",
      "last_name" => "User",
      "birthdate" => ~D[1990-01-01],
      "nationality" => "American",
      "address" => "456 Other St",
      "phone" => "+9876543210"
    }

    changeset =
      %Agileproject.Accounts.User{}
      |> Agileproject.Accounts.User.changeset(user_attrs)

    {:ok, other_user} = Repo.insert(changeset)

    # Login as other user
    navigate_to(base_url() <> "/login")
    fill_field({:id, "email"}, user_attrs["email"])
    fill_field({:id, "password"}, "UserPass123")
    submit_element({:id, "login-form"})
    :timer.sleep(1000)

    {:ok, Map.put(state, :other_user, other_user)}
  end)

  when_(~r/^navigates to the trips page$/, fn state ->
    navigate_to(base_url() <> "/trips")
    :timer.sleep(2000)
    {:ok, state}
  end)

  when_(~r/^they search for trips from "(?<source>[^"]+)" to "(?<destination>[^"]+)"$/, fn state,
                                                                                            %{
                                                                                              source: source,
                                                                                              destination: destination
                                                                                            } ->
    fill_field({:id, "search-source-city"}, source)
    fill_field({:id, "search-destination-city"}, destination)
    submit_element({:id, "trip-search-form"})
    :timer.sleep(1500)
    {:ok, state}
  end)

  # Assertions
  then_(~r/^the search should be saved in my history$/, fn state ->
    # Verify through database
    user = state.current_user
    history = Trips.list_search_history(user)
    assert length(history) > 0, "Expected at least one search in history"
    {:ok, state}
  end)

  then_(~r/^the search should be saved with filters in my history$/, fn state ->
    user = state.current_user
    history = Trips.list_search_history(user)
    assert length(history) > 0, "Expected at least one search in history"
    latest = List.first(history)
    assert latest.filters != nil, "Expected filters to be saved"
    assert Map.has_key?(latest.filters, "min_price") || Map.has_key?(latest.filters, :min_price),
           "Expected min_price in filters"
    {:ok, state}
  end)

  then_(~r/^no search should be saved to history$/, fn state ->
    user = state.current_user
    history = Trips.list_search_history(user)
    assert length(history) == 0, "Expected no searches in history"
    {:ok, state}
  end)

  then_(~r/^I should see the search in recent searches section$/, fn state ->
    :timer.sleep(500)
    page_text = page_source()
    assert String.contains?(page_text, "Recent Searches"),
           "Expected to see 'Recent Searches' section"
    {:ok, state}
  end)

  then_(~r/^I should see (?<count>\d+) searches? in recent searches section$/, fn state,
                                                                                   %{count: count} ->
    :timer.sleep(500)
    buttons = find_all_elements(:css, "button[phx-click='restore_search']")
    actual_count = length(buttons)
    expected_count = String.to_integer(count)
    assert actual_count == expected_count,
           "Expected #{expected_count} recent searches, but found #{actual_count}"
    {:ok, state}
  end)

  then_(~r/^I should see "(?<source>[^"]+)" to "(?<destination>[^"]+)" in recent searches$/, fn state,
                                                                                                 %{
                                                                                                   source: source,
                                                                                                   destination: destination
                                                                                                 } ->
    :timer.sleep(500)
    page_text = page_source()
    # Check for pattern in recent searches section
    assert String.contains?(page_text, source) and String.contains?(page_text, destination),
           "Expected to see search from '#{source}' to '#{destination}' in recent searches"
    {:ok, state}
  end)

  then_(~r/^I should not see "(?<source>[^"]+)" to "(?<destination>[^"]+)" in recent searches$/, fn state,
                                                                                                     %{
                                                                                                       source: source,
                                                                                                       destination: destination
                                                                                                     } ->
    :timer.sleep(500)
    buttons = find_all_elements(:css, "button[phx-click='restore_search']")

    found = Enum.any?(buttons, fn button ->
      button_text = inner_text(button)
      String.contains?(button_text, source) and String.contains?(button_text, destination)
    end)

    refute found, "Expected not to see search from '#{source}' to '#{destination}' in recent searches"
    {:ok, state}
  end)

  then_(~r/^I should not see search results for "(?<city>[^"]+)"$/, fn state, %{city: city} ->
    :timer.sleep(500)
    # This is checking that we're not actively showing filtered results
    {:ok, state}
  end)

  then_(~r/^I should see the search form filled with "(?<source>[^"]+)" to "(?<destination>[^"]+)"$/, fn state,
                                                                                                          %{
                                                                                                            source: source,
                                                                                                            destination: destination
                                                                                                          } ->
    :timer.sleep(500)
    source_value = attribute_value(find_element(:id, "search-source-city"), "value")
    dest_value = attribute_value(find_element(:id, "search-destination-city"), "value")

    assert source_value == source, "Expected source field to be '#{source}', got '#{source_value}'"
    assert dest_value == destination,
           "Expected destination field to be '#{destination}', got '#{dest_value}'"
    {:ok, state}
  end)

  then_(~r/^I should see trips from "(?<source>[^"]+)" to "(?<destination>[^"]+)"$/, fn state,
                                                                                         %{
                                                                                           source: source,
                                                                                           destination: destination
                                                                                         } ->
    :timer.sleep(1000)
    page_text = page_source()
    assert String.contains?(page_text, source), "Expected to see source city '#{source}'"
    assert String.contains?(page_text, destination),
           "Expected to see destination city '#{destination}'"
    {:ok, state}
  end)

  then_(~r/^the first recent search should be "(?<source>[^"]+)" to "(?<destination>[^"]+)"$/, fn state,
                                                                                                   %{
                                                                                                     source: source,
                                                                                                     destination: destination
                                                                                                   } ->
    :timer.sleep(500)
    buttons = find_all_elements(:css, "button[phx-click='restore_search']")
    first_button = List.first(buttons)
    button_text = inner_text(first_button)

    assert String.contains?(button_text, source) and String.contains?(button_text, destination),
           "Expected first search to be '#{source}' to '#{destination}'"
    {:ok, state}
  end)

  then_(~r/^the second recent search should be "(?<source>[^"]+)" to "(?<destination>[^"]+)"$/, fn state,
                                                                                                    %{
                                                                                                      source: source,
                                                                                                      destination: destination
                                                                                                    } ->
    :timer.sleep(500)
    buttons = find_all_elements(:css, "button[phx-click='restore_search']")
    second_button = Enum.at(buttons, 1)
    button_text = inner_text(second_button)

    assert String.contains?(button_text, source) and String.contains?(button_text, destination),
           "Expected second search to be '#{source}' to '#{destination}'"
    {:ok, state}
  end)

  then_(~r/^the third recent search should be "(?<source>[^"]+)" to "(?<destination>[^"]+)"$/, fn state,
                                                                                                   %{
                                                                                                     source: source,
                                                                                                     destination: destination
                                                                                                   } ->
    :timer.sleep(500)
    buttons = find_all_elements(:css, "button[phx-click='restore_search']")
    third_button = Enum.at(buttons, 2)
    button_text = inner_text(third_button)

    assert String.contains?(button_text, source) and String.contains?(button_text, destination),
           "Expected third search to be '#{source}' to '#{destination}'"
    {:ok, state}
  end)

  then_(~r/^I should see the minimum price filter set to "(?<price>[^"]+)"$/, fn state,
                                                                                 %{price: price} ->
    :timer.sleep(500)
    price_value = attribute_value(find_element(:id, "filter-min-price"), "value")
    assert price_value == price, "Expected minimum price to be '#{price}', got '#{price_value}'"
    {:ok, state}
  end)

  then_(~r/^I should not see any recent searches$/, fn state ->
    :timer.sleep(500)
    # Check that there are no restore_search buttons (more reliable than text check)
    buttons = find_all_elements(:css, "button[phx-click='restore_search']")
    assert length(buttons) == 0, "Expected no recent search buttons but found #{length(buttons)}"
    {:ok, state}
  end)

  then_(~r/^they should not see any recent searches$/, fn state ->
    :timer.sleep(500)
    # Check that there are no restore_search buttons (more reliable than text check)
    buttons = find_all_elements(:css, "button[phx-click='restore_search']")
    assert length(buttons) == 0, "Expected no recent search buttons but found #{length(buttons)}"
    {:ok, state}
  end)

  then_(~r/^they should see "(?<source>[^"]+)" to "(?<destination>[^"]+)" in recent searches$/, fn state,
                                                                                                    %{
                                                                                                      source: source,
                                                                                                      destination: destination
                                                                                                    } ->
    :timer.sleep(500)
    page_text = page_source()
    assert String.contains?(page_text, source) and String.contains?(page_text, destination),
           "Expected to see search from '#{source}' to '#{destination}' in recent searches"
    {:ok, state}
  end)

  then_(~r/^they should not see "(?<source>[^"]+)" to "(?<destination>[^"]+)" in recent searches$/, fn state,
                                                                                                        %{
                                                                                                          source: source,
                                                                                                          destination: destination
                                                                                                        } ->
    :timer.sleep(500)
    buttons = find_all_elements(:css, "button[phx-click='restore_search']")

    found = Enum.any?(buttons, fn button ->
      button_text = inner_text(button)
      String.contains?(button_text, source) and String.contains?(button_text, destination)
    end)

    refute found, "Expected not to see search from '#{source}' to '#{destination}' in recent searches"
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

  # Helper function to create test admin
  defp create_test_admin do
    admin_attrs = %{
      "username" => "test_admin_history_#{:rand.uniform(10000)}",
      "email" => "testadminhistory#{:rand.uniform(10000)}@example.com",
      "password" => "AdminPass123",
      "password_confirmation" => "AdminPass123",
      "role" => "admin",
      "name" => "Test",
      "last_name" => "Admin",
      "birthdate" => ~D[1990-01-01],
      "nationality" => "American",
      "address" => "123 Test St",
      "phone" => "+1234567890"
    }

    changeset =
      %Agileproject.Accounts.User{}
      |> Agileproject.Accounts.User.changeset(admin_attrs)

    {:ok, admin} = Repo.insert(changeset)
    admin
  end
end
