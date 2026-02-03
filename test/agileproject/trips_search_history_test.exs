defmodule Agileproject.TripsSearchHistoryTest do
  use Agileproject.DataCase

  alias Agileproject.Trips

  describe "search_history" do
    alias Agileproject.Trips.SearchHistory

    import Agileproject.AccountsFixtures

    test "save_search_history/2 saves a search history record" do
      user = user_fixture()
      attrs = %{source_city: "Paris", destination_city: "London", filters: %{}}

      assert {:ok, %SearchHistory{} = history} = Trips.save_search_history(user, attrs)
      assert history.source_city == "Paris"
      assert history.destination_city == "London"
      assert history.user_id == user.id
    end

    test "save_search_history/2 limits history to 5 records per user" do
      user = user_fixture()

      # Create 5 records
      for i <- 1..5 do
        {:ok, _} =
          Trips.save_search_history(user, %{
            source_city: "City #{i}",
            destination_city: "Dest #{i}"
          })

        # Sleep briefly to ensure timestamps are different
        Process.sleep(100)
      end

      history = Trips.list_search_history(user)
      assert length(history) == 5

      # Create 6th record
      {:ok, _} =
        Trips.save_search_history(user, %{source_city: "City 6", destination_city: "Dest 6"})

      history = Trips.list_search_history(user)
      assert length(history) == 5

      # The oldest one (City 1) should be gone
      # The list is ordered by inserted_at desc, so the first one should be City 6
      assert List.first(history).source_city == "City 6"
      assert List.last(history).source_city == "City 2"
      refute Enum.any?(history, fn h -> h.source_city == "City 1" end)
    end
  end
end
