defmodule AgileprojectWeb.ProfileLiveEditTest do
  use AgileprojectWeb.ConnCase
  import Phoenix.LiveViewTest
  import Agileproject.AccountsFixtures
  alias Agileproject.Repo
  alias Agileproject.Accounts.User

  describe "profile edit live view" do
    setup [:register_and_log_in_user]

    test "successfully updates profile name and shows flash", %{conn: conn, user: user} do
      {:ok, view, _html} = live(conn, ~p"/profile/edit")

      # Validate step to surface any validations early (optional)
      view
      |> element("#profile-form")
      |> render_change(%{
        "user" => %{"name" => "Updated", "last_name" => "User"}
      })

      # Submit the form
      html =
        view
        |> element("#profile-form")
        |> render_submit(%{
          "user" => %{"name" => "Updated", "last_name" => "User"}
        })

      assert html =~ "Profile updated successfully"

      # Re-render ensures updated assigns reflected (LiveView kept open)
      assert has_element?(view, "#user_name[value=\"Updated\"]") or
               String.contains?(html, "Updated")

      assert String.contains?(html, "Save Changes")

      # Verify persisted to DB
      reloaded = Repo.get!(User, user.id)
      assert reloaded.name == "Updated"
      assert reloaded.last_name == "User"
    end

    test "shows validation errors when required fields blank", %{conn: conn, user: user} do
      {:ok, view, _html} = live(conn, ~p"/profile/edit")

      # Submit blank values to trigger validation errors
      html =
        view
        |> element("#profile-form")
        |> render_submit(%{
          "user" => %{"name" => "", "last_name" => ""}
        })

      # The profile_update_changeset enforces presence for both fields.
      # Match a tolerant pattern to account for HTML entity encoding.
      assert Regex.match?(~r/can.?t be blank/i, html) or
               String.contains?(html, "Failed to update profile")

      # Verify nothing persisted to DB (user remains with original values)
      reloaded = Repo.get!(User, user.id)
      assert reloaded.name == user.name
      assert reloaded.last_name == user.last_name
    end
  end
end
