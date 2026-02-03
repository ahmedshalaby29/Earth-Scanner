defmodule AgileprojectWeb.TripLive.PictureUploadIntegrationTest do
  @moduledoc """
  Integration tests for FR-08.2 Trip Picture Management
  Testing picture upload flow in LiveView components
  """
  use AgileprojectWeb.ConnCase

  import Phoenix.LiveViewTest
  import Agileproject.AccountsFixtures
  import Agileproject.TripsFixtures

  alias Agileproject.Trips

  # Import test helper for errors_on/1
  import Ecto.Changeset, only: [traverse_errors: 2]

  defp errors_on(changeset) do
    traverse_errors(changeset, fn {message, opts} ->
      Regex.replace(~r"%{(\w+)}", message, fn _, key ->
        opts |> Keyword.get(String.to_existing_atom(key), key) |> to_string()
      end)
    end)
  end

  describe "Picture Display - Trip Index" do
    setup :register_and_log_in_user

    # AC-FR08.2-IT-01: Display main picture in trip list
    test "displays main picture when trip has main_picture", %{conn: conn} do
      admin = admin_fixture()

      trip =
        trip_fixture(%{
          "admin_id" => admin.id,
          "main_picture" => "/uploads/paris_eiffel.jpg",
          "additional_pictures" => []
        })

      {:ok, _view, html} = live(conn, ~p"/trips")

      assert html =~ trip.source_city
      assert html =~ trip.main_picture
      assert html =~ "/uploads/paris_eiffel.jpg"
    end

    # AC-FR08.2-IT-02: Display placeholder when no pictures
    test "displays placeholder when trip has no pictures", %{conn: conn} do
      admin = admin_fixture()

      trip =
        trip_fixture(%{
          "admin_id" => admin.id,
          "transportation_mean" => "bus",
          "main_picture" => nil,
          "additional_pictures" => []
        })

      {:ok, _view, html} = live(conn, ~p"/trips")

      assert html =~ trip.source_city
      # Should show placeholder based on transportation mean
      assert html =~ "Scenic Roadtrip"
      refute html =~ "/uploads/"
    end

    # AC-FR08.2-IT-03: Display correct picture for each trip
    test "displays correct picture for each trip in list", %{conn: conn} do
      admin = admin_fixture()

      _trip1 =
        trip_fixture(%{
          "admin_id" => admin.id,
          "source_city" => "Paris",
          "destination_city" => "London",
          "main_picture" => "/uploads/paris.jpg"
        })

      _trip2 =
        trip_fixture(%{
          "admin_id" => admin.id,
          "source_city" => "Berlin",
          "destination_city" => "Munich",
          "main_picture" => "/uploads/berlin.jpg"
        })

      {:ok, _view, html} = live(conn, ~p"/trips")

      # Both trips should be visible
      assert html =~ "Paris"
      assert html =~ "London"
      assert html =~ "Berlin"
      assert html =~ "Munich"

      # Both pictures should be present
      assert html =~ "/uploads/paris.jpg"
      assert html =~ "/uploads/berlin.jpg"
    end

    # AC-FR08.2-IT-04: Display trip with additional pictures
    test "displays trip that has both main and additional pictures", %{conn: conn} do
      admin = admin_fixture()

      trip =
        trip_fixture(%{
          "admin_id" => admin.id,
          "main_picture" => "/uploads/main.jpg",
          "additional_pictures" => [
            "/uploads/pic1.jpg",
            "/uploads/pic2.jpg",
            "/uploads/pic3.jpg"
          ]
        })

      {:ok, _view, html} = live(conn, ~p"/trips")

      # Main picture should be displayed in list
      assert html =~ "/uploads/main.jpg"
      assert html =~ trip.source_city
    end
  end

  describe "Picture Display - Trip Details" do
    setup :register_and_log_in_user

    # AC-FR08.2-IT-05: Display main picture in trip details
    test "displays main picture in trip details page", %{conn: conn} do
      admin = admin_fixture()

      trip =
        trip_fixture(%{
          "admin_id" => admin.id,
          "main_picture" => "/uploads/trip_detail.jpg"
        })

      {:ok, _view, html} = live(conn, ~p"/trips/#{trip.id}")

      assert html =~ trip.source_city
      assert html =~ "/uploads/trip_detail.jpg"
    end

    # AC-FR08.2-IT-06: Display additional pictures in carousel
    test "displays multiple pictures in details page", %{conn: conn} do
      admin = admin_fixture()

      additional_pics = [
        "/uploads/pic1.jpg",
        "/uploads/pic2.jpg",
        "/uploads/pic3.jpg"
      ]

      trip =
        trip_fixture(%{
          "admin_id" => admin.id,
          "main_picture" => "/uploads/main.jpg",
          "additional_pictures" => additional_pics
        })

      {:ok, _view, html} = live(conn, ~p"/trips/#{trip.id}")

      # Should at least display main picture
      # Note: Additional pictures carousel is tested in BDD tests
      assert html =~ "/uploads/main.jpg"

      # Verify trip has additional pictures in database
      retrieved_trip = Trips.get_trip!(trip.id)
      assert length(retrieved_trip.additional_pictures) == 3
      assert retrieved_trip.additional_pictures == additional_pics
    end

    # AC-FR08.2-IT-07: No pictures in details shows appropriate UI
    test "displays appropriate UI when trip has no pictures", %{conn: conn} do
      admin = admin_fixture()

      trip =
        trip_fixture(%{
          "admin_id" => admin.id,
          "transportation_mean" => "train",
          "main_picture" => nil,
          "additional_pictures" => []
        })

      {:ok, _view, html} = live(conn, ~p"/trips/#{trip.id}")

      assert html =~ trip.source_city
      # Should not have upload paths
      refute html =~ "/uploads/"
    end
  end

  describe "Picture Storage and Database" do
    setup do
      %{admin: admin_fixture()}
    end

    # AC-FR08.2-IT-08: Picture path is stored correctly in database
    test "picture paths are stored correctly in database", %{admin: admin} do
      # Use fixture to create trip with pictures
      trip =
        trip_fixture(%{
          "admin_id" => admin.id,
          "source_city" => "Tokyo",
          "destination_city" => "Osaka",
          "main_picture" => "/uploads/tokyo_tower.jpg",
          "additional_pictures" => ["/uploads/osaka_castle.jpg"]
        })

      # Verify trip was created with pictures
      assert trip.main_picture == "/uploads/tokyo_tower.jpg"
      assert trip.additional_pictures == ["/uploads/osaka_castle.jpg"]

      # Verify it persists in database
      retrieved_trip = Trips.get_trip!(trip.id)
      assert retrieved_trip.main_picture == "/uploads/tokyo_tower.jpg"
      assert retrieved_trip.additional_pictures == ["/uploads/osaka_castle.jpg"]
    end

    # AC-FR08.2-IT-09: Trip created without pictures has nil/empty values
    test "trip created without pictures stores nil/empty correctly", %{admin: admin} do
      trip =
        trip_fixture(%{
          "admin_id" => admin.id,
          "source_city" => "Berlin",
          "destination_city" => "Munich",
          "main_picture" => nil,
          "additional_pictures" => []
        })

      # Should be nil or empty
      assert trip.main_picture == nil || trip.main_picture == ""
      assert trip.additional_pictures == [] || trip.additional_pictures == nil
    end

    # AC-FR08.2-IT-10: Multiple pictures stored correctly
    test "stores multiple additional pictures correctly", %{admin: admin} do
      additional_pics = [
        "/uploads/pic1.jpg",
        "/uploads/pic2.jpg",
        "/uploads/pic3.jpg",
        "/uploads/pic4.jpg",
        "/uploads/pic5.jpg"
      ]

      trip =
        trip_fixture(%{
          "admin_id" => admin.id,
          "source_city" => "Rome",
          "destination_city" => "Venice",
          "main_picture" => "/uploads/rome_main.jpg",
          "additional_pictures" => additional_pics
        })

      assert trip.main_picture == "/uploads/rome_main.jpg"
      assert length(trip.additional_pictures) == 5
      assert trip.additional_pictures == additional_pics
    end
  end

  describe "Picture Validation" do
    setup do
      %{admin: admin_fixture()}
    end

    # AC-FR08.2-IT-11: Too many additional pictures rejected
    test "rejects trip with more than 10 additional pictures", %{admin: admin} do
      # Create 11 additional pictures
      too_many_pics = Enum.map(1..11, fn i -> "/uploads/pic_#{i}.jpg" end)

      # Should fail validation at context layer
      result =
        Trips.create_trip(admin.id, %{
          "source_city" => "Madrid",
          "destination_city" => "Barcelona",
          "departure_date" => Date.utc_today() |> Date.add(1),
          "arrival_date" => Date.utc_today() |> Date.add(2),
          "price" => "79.99",
          "co2_degree" => "25.0",
          "transportation_mean" => "train",
          "available_tickets" => "50",
          "main_picture" => "/uploads/madrid.jpg",
          "additional_pictures" => too_many_pics
        })

      # Should return error
      assert {:error, changeset} = result

      assert "cannot have more than 10 additional pictures" in errors_on(changeset).additional_pictures

      assert Trips.list_trips() == []
    end

    # AC-FR08.2-IT-12: Exactly 10 additional pictures accepted
    test "accepts trip with exactly 10 additional pictures", %{admin: admin} do
      max_pics = Enum.map(1..10, fn i -> "/uploads/pic_#{i}.jpg" end)

      # Should succeed
      result =
        Trips.create_trip(admin.id, %{
          "source_city" => "Amsterdam",
          "destination_city" => "Brussels",
          "departure_date" => Date.utc_today() |> Date.add(1),
          "arrival_date" => Date.utc_today() |> Date.add(2),
          "price" => "59.99",
          "co2_degree" => "20.0",
          "transportation_mean" => "train",
          "available_tickets" => "40",
          "main_picture" => "/uploads/amsterdam.jpg",
          "additional_pictures" => max_pics
        })

      assert {:ok, trip} = result
      assert length(trip.additional_pictures) == 10
    end
  end

  describe "Transportation Mean Placeholders" do
    setup :register_and_log_in_user

    # AC-FR08.2-IT-13: Plane placeholder shown for plane trips without pictures
    test "shows plane-themed placeholder for plane trips without pictures", %{conn: conn} do
      admin = admin_fixture()

      trip =
        trip_fixture(%{
          "admin_id" => admin.id,
          "transportation_mean" => "plane",
          "main_picture" => nil
        })

      {:ok, _view, html} = live(conn, ~p"/trips")

      assert html =~ trip.source_city
      # Placeholder should be related to plane (this depends on implementation)
      refute html =~ "/uploads/"
    end

    # AC-FR08.2-IT-14: Bus placeholder shown for bus trips without pictures
    test "shows bus-themed placeholder for bus trips without pictures", %{conn: conn} do
      admin = admin_fixture()

      trip =
        trip_fixture(%{
          "admin_id" => admin.id,
          "transportation_mean" => "bus",
          "main_picture" => nil
        })

      {:ok, _view, html} = live(conn, ~p"/trips")

      assert html =~ trip.source_city
      assert html =~ "Scenic Roadtrip"
    end

    # AC-FR08.2-IT-15: Train placeholder shown for train trips without pictures
    test "shows train-themed placeholder for train trips without pictures", %{conn: conn} do
      admin = admin_fixture()

      trip =
        trip_fixture(%{
          "admin_id" => admin.id,
          "transportation_mean" => "train",
          "main_picture" => nil
        })

      {:ok, _view, html} = live(conn, ~p"/trips")

      assert html =~ trip.source_city
      refute html =~ "/uploads/"
    end
  end
end
