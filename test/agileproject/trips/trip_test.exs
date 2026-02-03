defmodule Agileproject.Trips.TripTest do
  use Agileproject.DataCase

  import Agileproject.AccountsFixtures

  alias Agileproject.Trips.Trip

  describe "changeset/2" do
    setup do
      %{admin: admin_fixture()}
    end

    test "valid attributes", %{admin: admin} do
      attrs = valid_trip_attrs(admin)

      changeset = Trip.changeset(%Trip{}, attrs)

      assert changeset.valid?
      assert changeset.changes.duration_days == 1
      assert changeset.changes.sold_tickets == 0
    end

    test "requires source_city" do
      changeset = Trip.changeset(%Trip{}, %{})
      assert %{source_city: ["can't be blank"]} = errors_on(changeset)
    end

    test "requires destination_city" do
      changeset = Trip.changeset(%Trip{}, %{})
      assert %{destination_city: ["can't be blank"]} = errors_on(changeset)
    end

    test "requires transportation_mean" do
      changeset = Trip.changeset(%Trip{}, %{})
      assert %{transportation_mean: ["can't be blank"]} = errors_on(changeset)
    end

    test "validates transportation_mean inclusion", %{admin: admin} do
      attrs = valid_trip_attrs(admin, %{"transportation_mean" => "car"})
      changeset = Trip.changeset(%Trip{}, attrs)

      assert %{transportation_mean: ["must be one of: plane, bus, or train"]} =
               errors_on(changeset)
    end

    test "validates price is positive", %{admin: admin} do
      attrs = valid_trip_attrs(admin, %{"price" => "0"})
      changeset = Trip.changeset(%Trip{}, attrs)

      assert %{price: ["must be greater than 0"]} = errors_on(changeset)
    end

    test "validates available_tickets is positive", %{admin: admin} do
      attrs = valid_trip_attrs(admin, %{"available_tickets" => 0})
      changeset = Trip.changeset(%Trip{}, attrs)

      assert %{available_tickets: ["must be at least 1"]} = errors_on(changeset)
    end

    test "validates arrival_date is not before departure_date", %{admin: admin} do
      attrs =
        valid_trip_attrs(admin, %{
          "arrival_date" => Date.utc_today() |> Date.add(0)
        })

      changeset = Trip.changeset(%Trip{}, attrs)

      assert %{arrival_date: ["must be on or after departure date"]} = errors_on(changeset)
    end

    test "validates departure_date is not in the past", %{admin: admin} do
      attrs =
        valid_trip_attrs(admin, %{
          "departure_date" => Date.utc_today() |> Date.add(-1)
        })

      changeset = Trip.changeset(%Trip{}, attrs)

      assert %{departure_date: ["cannot be in the past"]} = errors_on(changeset)
    end

    test "validates maximum 10 additional pictures", %{admin: admin} do
      pictures = Enum.map(1..11, fn i -> "/uploads/trip_#{i}.jpg" end)
      attrs = valid_trip_attrs(admin, %{"additional_pictures" => pictures})

      changeset = Trip.changeset(%Trip{}, attrs)

      assert %{additional_pictures: ["cannot have more than 10 additional pictures"]} =
               errors_on(changeset)
    end

    test "accepts up to 10 additional pictures", %{admin: admin} do
      pictures = Enum.map(1..10, fn i -> "/uploads/trip_#{i}.jpg" end)
      attrs = valid_trip_attrs(admin, %{"additional_pictures" => pictures})

      changeset = Trip.changeset(%Trip{}, attrs)

      refute Map.has_key?(errors_on(changeset), :additional_pictures)
    end
  end

  defp valid_trip_attrs(admin, overrides \\ %{}) do
    base = %{
      "source_city" => "New York",
      "destination_city" => "London",
      "departure_date" => Date.utc_today() |> Date.add(1),
      "arrival_date" => Date.utc_today() |> Date.add(2),
      "price" => "199.99",
      "co2_degree" => "50.5",
      "transportation_mean" => "plane",
      "available_tickets" => 100,
      "additional_pictures" => [],
      "admin_id" => admin.id
    }

    Map.merge(base, overrides)
  end
end
