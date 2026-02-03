defmodule AgileprojectWeb.ProfileLive.PasswordChangeTest do
  use AgileprojectWeb.ConnCase

  import Phoenix.LiveViewTest

  alias Agileproject.Accounts
  alias Agileproject.Repo
  alias Agileproject.Accounts.User

  setup :register_and_log_in_user

  describe "Password Change Integration" do
    test "successfully changes password with correct old password", %{conn: conn, user: user} do
      {:ok, view, _html} = live(conn, ~p"/profile/edit")

      view
      |> element("#password-change-form")
      |> render_submit(%{
        "old_password" => "TestPass123",
        "new_password" => "NewSecret456",
        "password_confirmation" => "NewSecret456"
      })

      # Password change redirects, check flash was set
      assert_redirected(view, ~p"/profile/edit")

      # Verify in database
      updated_user = Repo.get!(User, user.id)
      assert updated_user.password_hash != user.password_hash
      assert {:ok, _user} = Accounts.authenticate_user(user.email, "NewSecret456")
    end

    test "rejects password change with wrong old password", %{conn: conn, user: user} do
      {:ok, view, _html} = live(conn, ~p"/profile/edit")

      html =
        view
        |> element("#password-change-form")
        |> render_submit(%{
          "old_password" => "WrongPass123",
          "new_password" => "NewSecret456",
          "password_confirmation" => "NewSecret456"
        })

      assert html =~ "Old password is incorrect"

      # Verify not updated in database
      updated_user = Repo.get!(User, user.id)
      assert updated_user.password_hash == user.password_hash
    end

    test "rejects password change when new password is weak", %{conn: conn, user: user} do
      {:ok, view, _html} = live(conn, ~p"/profile/edit")

      html =
        view
        |> element("#password-change-form")
        |> render_submit(%{
          "old_password" => "TestPass123",
          "new_password" => "weak",
          "password_confirmation" => "weak"
        })

      assert html =~ "Error:"

      # Verify not updated in database
      updated_user = Repo.get!(User, user.id)
      assert updated_user.password_hash == user.password_hash
    end

    test "rejects password change when passwords don't match", %{conn: conn, user: user} do
      {:ok, view, _html} = live(conn, ~p"/profile/edit")

      html =
        view
        |> element("#password-change-form")
        |> render_submit(%{
          "old_password" => "TestPass123",
          "new_password" => "NewSecret456",
          "password_confirmation" => "DifferentPass789"
        })

      assert html =~ "does not match password"

      # Verify not updated in database
      updated_user = Repo.get!(User, user.id)
      assert updated_user.password_hash == user.password_hash
    end
  end
end
