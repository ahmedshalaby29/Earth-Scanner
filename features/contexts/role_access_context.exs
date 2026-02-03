defmodule RoleAccessContext do
  use WhiteBread.Context
  use Hound.Helpers
  alias Agileproject.{Accounts, Repo, Trips}
  IO.puts("✅ RoleAccessContext loaded successfully")

  defp base_url do
    System.get_env("APP_BASE_URL") || "http://localhost:4002"
  end

  # Authentication steps
  given_(~r/^I am logged in as a regular user$/, fn state ->
    user_attrs = %{
      "username" => "test_user_#{:rand.uniform(10000)}",
      "email" => "user#{:rand.uniform(10000)}@example.com",
      "password" => "UserPass123",
      "password_confirmation" => "UserPass123",
      "role" => "user",
      "name" => "Test",
      "last_name" => "User",
      "birthdate" => ~D[1990-01-01],
      "nationality" => "American",
      "address" => "123 Test St",
      "phone" => "+1234567890"
    }

    changeset =
      %Agileproject.Accounts.User{}
      |> Agileproject.Accounts.User.changeset(user_attrs)

    {:ok, user} = Repo.insert(changeset)

    navigate_to(base_url() <> "/login")
    fill_field({:id, "email"}, user.email)
    fill_field({:id, "password"}, "UserPass123")
    submit_element({:id, "login-form"})
    :timer.sleep(1000)

    {:ok, Map.put(state, :current_user, user)}
  end)

  given_(~r/^I am logged in as an admin$/, fn state ->
    admin_attrs = %{
      "username" => "test_admin_#{:rand.uniform(10000)}",
      "email" => "admin#{:rand.uniform(10000)}@example.com",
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
      |> Agileproject.Accounts.User.admin_changeset(admin_attrs)

    {:ok, admin} = Repo.insert(changeset)

    navigate_to(base_url() <> "/login")
    fill_field({:id, "email"}, admin.email)
    fill_field({:id, "password"}, "AdminPass123")
    submit_element({:id, "login-form"})
    :timer.sleep(1000)

    {:ok, Map.put(state, :current_user, admin)}
  end)

  given_(~r/^I am logged out$/, fn state ->
    navigate_to(base_url() <> "/logout")
    :timer.sleep(500)
    {:ok, Map.delete(state, :current_user)}
  end)

  # Trip creation steps
  given_(~r/^a trip exists created by an admin$/, fn state ->
    admin = create_test_admin()
    tomorrow = Date.utc_today() |> Date.add(1)
    day_after = Date.utc_today() |> Date.add(2)

    trip_attrs = %{
      "source_city" => "Paris",
      "destination_city" => "London",
      "departure_date" => tomorrow,
      "arrival_date" => day_after,
      "price" => "99.99",
      "co2_degree" => "50.5",
      "transportation_mean" => "plane",
      "available_tickets" => 50
    }

    {:ok, trip} = Trips.create_trip(admin.id, trip_attrs)

    trips = Map.get(state, :created_trips, [])
    {:ok, Map.put(state, :created_trips, [trip | trips]) |> Map.put(:last_trip, trip)}
  end)

  given_(~r/^a trip exists created by me$/, fn state ->
    current_user = Map.get(state, :current_user)
    if current_user && current_user.role == "admin" do
      tomorrow = Date.utc_today() |> Date.add(1)
      day_after = Date.utc_today() |> Date.add(2)

      trip_attrs = %{
        "source_city" => "Paris",
        "destination_city" => "London",
        "departure_date" => tomorrow,
        "arrival_date" => day_after,
        "price" => "99.99",
        "co2_degree" => "50.5",
        "transportation_mean" => "plane",
        "available_tickets" => 50
      }

      {:ok, trip} = Trips.create_trip(current_user.id, trip_attrs)

      trips = Map.get(state, :created_trips, [])
      {:ok, Map.put(state, :created_trips, [trip | trips]) |> Map.put(:last_trip, trip)}
    else
      {:ok, state}
    end
  end)

  # Navigation steps
  when_(~r/^I navigate to "(?<path>[^"]+)"$/, fn state, %{path: path} ->
    navigate_to(base_url() <> path)
    :timer.sleep(1500)
    {:ok, state}
  end)

  when_(~r/^I navigate to trips page$/, fn state ->
    navigate_to(base_url() <> "/trips")
    :timer.sleep(1500)
    {:ok, state}
  end)

  when_(~r/^I navigate to the trip edit page$/, fn state ->
    trip = Map.get(state, :last_trip)
    if trip do
      navigate_to(base_url() <> "/trips/#{trip.id}/edit")
      :timer.sleep(1500)
    end
    {:ok, state}
  end)

  when_(~r/^I navigate to the trip details page$/, fn state ->
    trip = Map.get(state, :last_trip)
    if trip do
      navigate_to(base_url() <> "/trips/#{trip.id}")
      :timer.sleep(1500)
    end
    {:ok, state}
  end)

  # Assertion steps
  then_(~r/^I should be redirected to "(?<path>[^"]+)"$/, fn state, %{path: path} ->
    :timer.sleep(500)
    current_url = current_url()
    assert String.contains?(current_url, path),
           "Expected to be redirected to '#{path}', but current URL is '#{current_url}'"
    {:ok, state}
  end)

  then_(~r/^I should see an error message "(?<message>[^"]+)"$/, fn state, %{message: message} ->
    :timer.sleep(500)
    page_text = page_source()
    assert String.contains?(page_text, message),
           "Expected to see error message '#{message}'"
    {:ok, state}
  end)

  then_(~r/^I should see "(?<text>[^"]+)"$/, fn state, %{text: text} ->
    :timer.sleep(500)
    page_text = page_source()
    assert String.contains?(page_text, text),
           "Expected to see text '#{text}'"
    {:ok, state}
  end)

  then_(~r/^I should not see a button with text "(?<text>[^"]+)"$/, fn state, %{text: text} ->
    :timer.sleep(500)
    page_text = page_source()
    # Check that the button text doesn't appear in a button context
    refute String.contains?(page_text, text) && String.contains?(page_text, "btn"),
           "Expected not to see button with text '#{text}'"
    {:ok, state}
  end)

  then_(~r/^I should see a button with text "(?<text>[^"]+)"$/, fn state, %{text: text} ->
    :timer.sleep(500)
    page_text = page_source()
    # Check that the text appears in a button context
    assert String.contains?(page_text, text) && String.contains?(page_text, "btn"),
           "Expected to see button with text '#{text}'"
    {:ok, state}
  end)

  then_(~r/^I should not see an edit button$/, fn state ->
    :timer.sleep(500)
    # Check that edit button (link or button with "Edit" text and "btn" class) doesn't appear
    edit_button_exists = execute_script("""
      (function() {
        // Check all links and buttons with btn class
        var selectors = ['a.btn', 'button.btn', 'a[class*="btn"]', 'button[class*="btn"]'];
        for (var i = 0; i < selectors.length; i++) {
          try {
            var elements = document.querySelectorAll(selectors[i]);
            for (var j = 0; j < elements.length; j++) {
              var element = elements[j];
              var text = (element.innerText || element.textContent || '').trim();
              // Check if text is exactly "Edit" (case-insensitive)
              if (text.toLowerCase() === 'edit') {
                return true;
              }
            }
          } catch (e) {
            // Continue if selector fails
          }
        }
        return false;
      })();
    """)
    refute edit_button_exists, "Expected not to see edit button, but found one in the page"
    {:ok, state}
  end)

  then_(~r/^I should see an edit button$/, fn state ->
    :timer.sleep(2000)
    # Check that edit button (link or button with "Edit" text) appears
    # First, try JavaScript check
    edit_button_exists = execute_script("""
      (function() {
        // Find all links and buttons
        var allElements = document.querySelectorAll('a, button');
        for (var i = 0; i < allElements.length; i++) {
          var element = allElements[i];
          var text = (element.innerText || element.textContent || '').trim();
          // Check if text is exactly "Edit" (case-insensitive)
          if (text.toLowerCase() === 'edit') {
            return true;
          }
        }
        return false;
      })();
    """)

    # If JavaScript check fails, try checking page source as fallback
    edit_button_exists =
      if edit_button_exists do
        true
      else
        page_html = page_source()
        # Look for Edit link pattern in HTML: <a ...>Edit</a>
        edit_link_pattern = ~r/<a[^>]*>[\s]*Edit[\s]*<\/a>/i
        Regex.match?(edit_link_pattern, page_html)
      end

    assert edit_button_exists, "Expected to see edit button, but did not find one in the page"
    {:ok, state}
  end)

  then_(~r/^I should not see a delete button$/, fn state ->
    :timer.sleep(500)
    page_text = page_source()
    # Check that delete button doesn't appear
    refute String.contains?(page_text, "Delete") && String.contains?(page_text, "btn"),
           "Expected not to see delete button"
    {:ok, state}
  end)

  then_(~r/^I should see a delete button$/, fn state ->
    :timer.sleep(500)
    page_text = page_source()
    # Check that delete button appears
    assert String.contains?(page_text, "Delete") && String.contains?(page_text, "btn"),
           "Expected to see delete button"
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
      "username" => "test_admin_#{:rand.uniform(10000)}",
      "email" => "testadmin#{:rand.uniform(10000)}@example.com",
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
      |> Agileproject.Accounts.User.admin_changeset(admin_attrs)

    {:ok, admin} = Repo.insert(changeset)
    admin
  end
end
