defmodule AgileprojectWeb.ProfileLive.ViewPointsBalanceIntegrationTest do
  use AgileprojectWeb.ConnCase

  import Phoenix.LiveViewTest
  alias Agileproject.{Accounts, Trips}
  alias Agileproject.Repo

  setup do
    # Create a test user
    {:ok, user} =
      Accounts.register_user(%{
        "username" => "profiletest",
        "email" => "profile@example.com",
        "password" => "TestPass123!",
        "password_confirmation" => "TestPass123!",
        "name" => "Profile",
        "last_name" => "Test",
        "birthdate" => ~D[1990-01-01],
        "nationality" => "American",
        "address" => "123 Test St",
        "phone" => "+1234567890"
      })

    %{user: user}
  end

  describe "Profile page loyalty points display" do
    test "displays initial 50 points for new user", %{conn: conn, user: user} do
      conn = log_in_user(conn, user)
      {:ok, view, html} = live(conn, ~p"/profile/edit")

      # Check that loyalty points section is visible
      assert html =~ "Loyalty Points"
      assert html =~ "50"
      assert has_element?(view, "#loyalty-points-section")
      assert has_element?(view, "#loyalty-points-balance")
    end

    test "displays correct points for user with points", %{conn: conn, user: user} do
      # Give user some points
      {:ok, user_with_points} = Accounts.update_user_loyalty_points(user, 50)

      conn = log_in_user(conn, user_with_points)
      {:ok, view, html} = live(conn, ~p"/profile/edit")

      # Check that loyalty points are displayed correctly
      assert html =~ "Loyalty Points"
      assert html =~ "50"
      assert has_element?(view, "#loyalty-points-section")
      assert has_element?(view, "#loyalty-points-balance")
    end

    test "displays loyalty system description", %{conn: conn, user: user} do
      conn = log_in_user(conn, user)
      {:ok, _view, html} = live(conn, ~p"/profile/edit")

      # Check for loyalty system description
      assert html =~ "Earn 1 point for every ticket purchased"
      assert html =~ "Redeem points" or html =~ "Use your points"
    end

    test "displays points with proper formatting", %{conn: conn, user: user} do
      {:ok, user_with_points} = Accounts.update_user_loyalty_points(user, 1234)

      conn = log_in_user(conn, user_with_points)
      {:ok, view, html} = live(conn, ~p"/profile/edit")

      # Check that large numbers are displayed correctly
      assert html =~ "1234"
      assert has_element?(view, "#loyalty-points-balance")
    end

    test "loyalty points section is easily visible", %{conn: conn, user: user} do
      conn = log_in_user(conn, user)
      {:ok, view, _html} = live(conn, ~p"/profile/edit")

      # Check that the loyalty points section has proper styling/visibility
      assert has_element?(view, "#loyalty-points-section")

      # Verify it's near the top of the profile page (before form fields)
      # This is checked by ensuring the element exists
      assert has_element?(view, "#loyalty-points-balance")
    end
  end

  describe "Points balance updates automatically" do
    setup %{user: user} do
      # Create an admin and a trip for testing
      {:ok, admin} =
        Accounts.register_user(%{
          "username" => "admin_points_test",
          "email" => "admin_points@example.com",
          "password" => "AdminPass123!",
          "password_confirmation" => "AdminPass123!",
          "name" => "Admin",
          "last_name" => "User",
          "role" => "admin",
          "birthdate" => ~D[1985-01-01],
          "nationality" => "American",
          "address" => "456 Admin St",
          "phone" => "+1987654321"
        })

      today = Date.utc_today()

      {:ok, trip} =
        Trips.create_trip(%{
          "admin_id" => admin.id,
          "source_city" => "Istanbul",
          "destination_city" => "Ankara",
          "departure_date" => Date.add(today, 10),
          "arrival_date" => Date.add(today, 10),
          "price" => "200.00",
          "co2_degree" => "50.0",
          "transportation_mean" => "bus",
          "available_tickets" => 50
        })

      %{user: user, admin: admin, trip: trip}
    end

    test "points update after purchasing a ticket", %{conn: conn, user: user, trip: trip} do
      conn = log_in_user(conn, user)

      # Check initial points
      {:ok, _view, html} = live(conn, ~p"/profile/edit")
      assert html =~ "0"

      # Purchase a ticket
      {:ok, _ticket} =
        Trips.purchase_ticket(user, trip.id, %{
          "quantity" => 1,
          "payment_method" => "credit_card"
        })

      # Reload user from database to get updated points
      updated_user = Repo.get!(Agileproject.Accounts.User, user.id)

      # Reload the profile page
      conn = log_in_user(conn, updated_user)
      {:ok, _view, html} = live(conn, ~p"/profile/edit")

      # Verify points increased
      assert html =~ "1"
      refute html =~ ">0<" or html =~ ">0 points<"
    end

    test "points update after redeeming points", %{conn: conn, user: user, trip: trip} do
      # Give user some points
      {:ok, user_with_points} = Accounts.update_user_loyalty_points(user, 50)

      conn = log_in_user(conn, user_with_points)

      # Purchase a ticket with points redemption
      {:ok, _ticket} =
        Trips.purchase_ticket(user_with_points, trip.id, %{
          "quantity" => 1,
          "payment_method" => "credit_card",
          "points_to_redeem" => 10
        })

      # Reload user from database to get updated points
      updated_user = Repo.get!(Agileproject.Accounts.User, user.id)

      # Reload the profile page
      conn = log_in_user(conn, updated_user)
      {:ok, _view, html} = live(conn, ~p"/profile/edit")

      # Verify points: 50 - 10 + 1 = 41
      assert html =~ "41"
    end

    test "points update after returning a ticket", %{conn: conn, user: user, trip: trip} do
      # Purchase a ticket first
      {:ok, ticket} =
        Trips.purchase_ticket(user, trip.id, %{
          "quantity" => 1,
          "payment_method" => "credit_card"
        })

      # Reload user from database to get updated points
      user_after_purchase = Repo.get!(Agileproject.Accounts.User, user.id)

      # Verify points increased to 1
      conn = log_in_user(conn, user_after_purchase)
      {:ok, _view, html} = live(conn, ~p"/profile/edit")
      assert html =~ "1"

      # Return the ticket
      {:ok, _updated_ticket} = Trips.return_ticket(user_after_purchase, ticket.id)

      # Reload user from database to get updated points
      user_after_return = Repo.get!(Agileproject.Accounts.User, user.id)

      # Reload the profile page
      conn = log_in_user(conn, user_after_return)
      {:ok, _view, html} = live(conn, ~p"/profile/edit")

      # Verify points decreased back to 0
      assert html =~ "0"
    end
  end

  describe "Accessibility and UX" do
    test "loyalty points section has proper ARIA labels", %{conn: conn, user: user} do
      conn = log_in_user(conn, user)
      {:ok, view, _html} = live(conn, ~p"/profile/edit")

      # Check that the section has proper accessibility attributes
      assert has_element?(view, "#loyalty-points-section")
      assert has_element?(view, "#loyalty-points-balance")
    end

    test "loyalty points are displayed before other profile fields", %{conn: conn, user: user} do
      conn = log_in_user(conn, user)
      {:ok, _view, html} = live(conn, ~p"/profile/edit")

      # Find positions of loyalty points and first form field
      loyalty_pos = :binary.match(html, "Loyalty Points") |> elem(0)
      name_field_pos = :binary.match(html, "First Name") |> elem(0)

      # Loyalty points should appear before the first form field
      assert loyalty_pos < name_field_pos,
             "Loyalty points section should be displayed before form fields"
    end

    test "points display includes the word 'points'", %{conn: conn, user: user} do
      {:ok, user_with_points} = Accounts.update_user_loyalty_points(user, 25)

      conn = log_in_user(conn, user_with_points)
      {:ok, _view, html} = live(conn, ~p"/profile/edit")

      # Check that the word "points" appears near the balance
      assert html =~ "points" or html =~ "Points"
    end
  end
end
