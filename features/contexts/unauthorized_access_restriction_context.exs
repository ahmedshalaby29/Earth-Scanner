defmodule UnauthorizedAccessRestrictionContext do
  @moduledoc """
  BDD Context for FR-25: Unauthorized Access Restriction
  """
  use WhiteBread.Context
  use Hound.Helpers

  alias Agileproject.{Accounts, Trips, Repo}
  import Agileproject.AccountsFixtures
  import Agileproject.TripsFixtures

  defp base_url do
    System.get_env("APP_BASE_URL") || "http://localhost:4002"
  end

  # Setup and teardown
  feature_starting_state fn ->
    Application.ensure_all_started(:hound)
    Hound.start_session()
    {:ok, %{}}
  end

  scenario_starting_state fn _state ->
    IO.puts("=== scenario_starting_state: Setting up SQL Sandbox ===")
    pid = Ecto.Adapters.SQL.Sandbox.start_owner!(Agileproject.Repo, shared: true)
    IO.puts("=== SQL Sandbox owner started: #{inspect(pid)} ===")
    Hound.start_session()
    IO.puts("=== Hound session started ===")
    %{sandbox_owner: pid}
  end

  scenario_finalize fn _status, state ->
    if state && Map.get(state, :sandbox_owner) do
      Ecto.Adapters.SQL.Sandbox.stop_owner(state.sandbox_owner)
    end
    Hound.end_session()
  end

  # Background
  given_(~r/^the application is running$/, fn state ->
    navigate_to(base_url())
    {:ok, state}
  end)

  # Given steps
  given_(~r/^I am not logged in$/, fn state ->
    # Ensure we're logged out
    navigate_to(base_url() <> "/logout")
    :timer.sleep(500)
    {:ok, state}
  end)

  given_(~r/^I am logged in as a regular user$/, fn state ->
    password = "TestPass123"
    user = user_fixture(%{
      "email" => "user_#{System.unique_integer()}@example.com",
      "username" => "user_#{System.unique_integer()}",
      "password" => password,
      "password_confirmation" => password
    })

    navigate_to(base_url() <> "/login")
    fill_field({:id, "email"}, user.email)
    fill_field({:id, "password"}, password)
    submit_element({:id, "login-form"})

    :timer.sleep(1500)
    {:ok, Map.put(state, :current_user, user)}
  end)

  given_(~r/^a trip exists with id "(?<trip_id>[^"]+)"$/, fn state, %{trip_id: _trip_id} ->
    admin = admin_fixture()
    trip = trip_fixture(%{admin_id: admin.id})
    {:ok, Map.put(state, :trip_id, trip.id)}
  end)

  # When steps
  when_(~r/^I try to navigate to "(?<path>[^"]+)"$/, fn state, %{path: path} ->
    navigate_to(base_url() <> path)
    :timer.sleep(1500)
    {:ok, state}
  end)

  when_(~r/^I navigate to "(?<path>[^"]+)"$/, fn state, %{path: path} ->
    navigate_to(base_url() <> path)
    :timer.sleep(1500)
    {:ok, state}
  end)

  # Then steps
  then_(~r/^I should be redirected to "(?<expected_path>[^"]+)"$/, fn state, %{expected_path: expected_path} ->
    current_url = current_url()
    assert String.contains?(current_url, expected_path),
      "Expected to be redirected to #{expected_path}, but current URL is #{current_url}"
    {:ok, state}
  end)

  then_(~r/^I should see an error message "(?<expected_message>[^"]+)"$/, fn state, %{expected_message: expected_message} ->
    page_text = page_source() |> String.downcase()
    expected_lower = expected_message |> String.downcase()
    assert String.contains?(page_text, expected_lower),
      "Expected to see error message '#{expected_message}', but page content is: #{String.slice(page_text, 0, 200)}"
    {:ok, state}
  end)

  then_(~r/^I should see "(?<text>[^"]+)"$/, fn state, %{text: text} ->
    page_text = page_source()
    assert String.contains?(page_text, text),
      "Expected to see '#{text}' on page, but page content is: #{String.slice(page_text, 0, 200)}"
    {:ok, state}
  end)

  then_(~r/^I should not be redirected to login$/, fn state ->
    current_url = current_url()
    refute String.contains?(current_url, "/login"),
      "Expected not to be redirected to login, but current URL is #{current_url}"
    {:ok, state}
  end)

  then_(~r/^the current URL should contain "(?<path>[^"]+)"$/, fn state, %{path: path} ->
    current_url = current_url()
    assert String.contains?(current_url, path),
      "Expected current URL to contain '#{path}', but current URL is #{current_url}"
    {:ok, state}
  end)
end
