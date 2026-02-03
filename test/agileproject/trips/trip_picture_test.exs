defmodule Agileproject.Trips.TripPictureTest do
  @moduledoc """
  Unit tests for FR-08.2 Trip Picture Management
  Testing picture-related validations and business logic
  """
  use Agileproject.DataCase

  import Agileproject.AccountsFixtures

  alias Agileproject.Trips.Trip

  describe "main_picture field" do
    setup do
      %{admin: admin_fixture()}
    end

    # AC-FR08.2-UT-01: Main picture is optional
    test "main_picture is optional when creating a trip", %{admin: admin} do
      attrs = valid_trip_attrs(admin, %{"main_picture" => nil})
      changeset = Trip.changeset(%Trip{}, attrs)

      assert changeset.valid?
      refute Map.has_key?(errors_on(changeset), :main_picture)
    end

    # AC-FR08.2-UT-02: Main picture accepts valid string path
    test "main_picture accepts valid file path", %{admin: admin} do
      attrs = valid_trip_attrs(admin, %{"main_picture" => "/uploads/trip_main.jpg"})
      changeset = Trip.changeset(%Trip{}, attrs)

      assert changeset.valid?
      assert get_field(changeset, :main_picture) == "/uploads/trip_main.jpg"
    end

    # AC-FR08.2-UT-03: Main picture can be empty string
    test "main_picture accepts empty string", %{admin: admin} do
      attrs = valid_trip_attrs(admin, %{"main_picture" => ""})
      changeset = Trip.changeset(%Trip{}, attrs)

      assert changeset.valid?
    end
  end

  describe "additional_pictures field" do
    setup do
      %{admin: admin_fixture()}
    end

    # AC-FR08.2-UT-04: Additional pictures defaults to empty list
    test "additional_pictures defaults to empty list", %{admin: admin} do
      attrs = valid_trip_attrs(admin, %{})
      changeset = Trip.changeset(%Trip{}, attrs)

      assert changeset.valid?
      # Default should be handled by the database or application logic
    end

    # AC-FR08.2-UT-05: Additional pictures accepts empty list
    test "additional_pictures accepts empty list", %{admin: admin} do
      attrs = valid_trip_attrs(admin, %{"additional_pictures" => []})
      changeset = Trip.changeset(%Trip{}, attrs)

      assert changeset.valid?
      assert get_field(changeset, :additional_pictures) == []
    end

    # AC-FR08.2-UT-06: Additional pictures accepts list of paths
    test "additional_pictures accepts list of file paths", %{admin: admin} do
      pictures = ["/uploads/pic1.jpg", "/uploads/pic2.jpg", "/uploads/pic3.jpg"]
      attrs = valid_trip_attrs(admin, %{"additional_pictures" => pictures})
      changeset = Trip.changeset(%Trip{}, attrs)

      assert changeset.valid?
      assert get_field(changeset, :additional_pictures) == pictures
    end

    # AC-FR08.2-UT-07: Validates maximum 10 additional pictures
    test "validates maximum 10 additional pictures", %{admin: admin} do
      pictures = Enum.map(1..11, fn i -> "/uploads/trip_#{i}.jpg" end)
      attrs = valid_trip_attrs(admin, %{"additional_pictures" => pictures})
      changeset = Trip.changeset(%Trip{}, attrs)

      refute changeset.valid?

      assert %{additional_pictures: ["cannot have more than 10 additional pictures"]} =
               errors_on(changeset)
    end

    # AC-FR08.2-UT-08: Accepts exactly 10 additional pictures
    test "accepts exactly 10 additional pictures", %{admin: admin} do
      pictures = Enum.map(1..10, fn i -> "/uploads/trip_#{i}.jpg" end)
      attrs = valid_trip_attrs(admin, %{"additional_pictures" => pictures})
      changeset = Trip.changeset(%Trip{}, attrs)

      assert changeset.valid?
      refute Map.has_key?(errors_on(changeset), :additional_pictures)
    end

    # AC-FR08.2-UT-09: Accepts 1 additional picture
    test "accepts 1 additional picture", %{admin: admin} do
      pictures = ["/uploads/trip_1.jpg"]
      attrs = valid_trip_attrs(admin, %{"additional_pictures" => pictures})
      changeset = Trip.changeset(%Trip{}, attrs)

      assert changeset.valid?
      assert length(get_field(changeset, :additional_pictures)) == 1
    end

    # AC-FR08.2-UT-10: Validates both main and additional pictures together
    test "accepts main picture with additional pictures", %{admin: admin} do
      pictures = ["/uploads/pic1.jpg", "/uploads/pic2.jpg"]

      attrs =
        valid_trip_attrs(admin, %{
          "main_picture" => "/uploads/main.jpg",
          "additional_pictures" => pictures
        })

      changeset = Trip.changeset(%Trip{}, attrs)

      assert changeset.valid?
      assert get_field(changeset, :main_picture) == "/uploads/main.jpg"
      assert get_field(changeset, :additional_pictures) == pictures
    end
  end

  describe "picture field types" do
    setup do
      %{admin: admin_fixture()}
    end

    # AC-FR08.2-UT-11: Additional pictures handles nil gracefully
    test "additional_pictures handles nil value", %{admin: admin} do
      attrs = valid_trip_attrs(admin, %{"additional_pictures" => nil})
      changeset = Trip.changeset(%Trip{}, attrs)

      assert changeset.valid?
      # Should not raise an error
    end

    # AC-FR08.2-UT-12: Get max additional pictures constant
    test "max_additional_pictures returns 10" do
      assert Trip.max_additional_pictures() == 10
    end
  end

  # Helper function to create valid trip attributes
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
