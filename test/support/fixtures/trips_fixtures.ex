defmodule Agileproject.TripsFixtures do
  @moduledoc """
  This module defines test helpers for creating
  entities via the `Agileproject.Trips` context.
  """

  import Agileproject.AccountsFixtures
  alias Agileproject.Repo
  alias Agileproject.Trips.Trip
  alias Decimal

  @doc """
  Generate a trip.
  """
  def trip_fixture(attrs \\ %{}) do
    # Only create admin if admin_id not provided in attrs
    admin =
      case attrs[:admin_id] || attrs["admin_id"] do
        nil -> admin_fixture()
        _ -> nil
      end

    tomorrow = Date.utc_today() |> Date.add(1)
    day_after = Date.utc_today() |> Date.add(2)

    default_attrs = %{
      "source_city" => "Test City",
      "destination_city" => "Destination City",
      "departure_date" => tomorrow,
      "arrival_date" => day_after,
      "price" => "99.99",
      "co2_degree" => "50.5",
      "transportation_mean" => "plane",
      "available_tickets" => 50,
      "main_picture" => "/uploads/test.jpg"
    }

    # Only add admin_id to defaults if we created an admin
    default_attrs =
      if admin do
        Map.put(default_attrs, "admin_id", admin.id)
      else
        default_attrs
      end

    merged_attrs =
      Map.merge(default_attrs, Enum.into(attrs, %{}, fn {k, v} -> {to_string(k), v} end))

    # Check if we're trying to create a past trip (which would fail validation)
    departure_date = Map.get(merged_attrs, "departure_date")
    today = Date.utc_today()

    if departure_date && Date.compare(departure_date, today) != :gt do
      # For past trips, insert directly bypassing validation
      create_past_trip(merged_attrs)
    else
      {:ok, trip} = Agileproject.Trips.create_trip(merged_attrs)
      # Reload from database to ensure consistent state (e.g., array fields)
      Agileproject.Trips.get_trip!(trip.id)
    end
  end

  defp create_past_trip(attrs) do
    # Create trip directly in database, bypassing changeset validation for dates
    # We need to calculate duration manually
    departure = Map.get(attrs, "departure_date")
    arrival = Map.get(attrs, "arrival_date")
    duration_days = if departure && arrival, do: Date.diff(arrival, departure), else: 0

    # Convert string keys to atoms and convert decimal strings to Decimal
    trip_attrs =
      attrs
      |> Map.put("duration_days", duration_days)
      |> Map.put("sold_tickets", Map.get(attrs, "sold_tickets", 0))
      |> Enum.map(fn
        {k, v} when k in ["price", "co2_degree"] and is_binary(v) ->
          {String.to_existing_atom(k), Decimal.new(v)}

        {k, v} ->
          {String.to_existing_atom(k), v}
      end)
      |> Map.new()

    # Use Ecto.Changeset.change/2 to create a changeset without validation
    %Trip{}
    |> Ecto.Changeset.change(trip_attrs)
    |> Repo.insert!()
    |> Repo.preload(:admin)
  end
end
