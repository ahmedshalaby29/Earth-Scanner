defmodule Agileproject.Accounts do
  @moduledoc """
  The Accounts context.
  """

  import Ecto.Query, warn: false
  alias Agileproject.Repo
  alias Agileproject.Accounts.User

  @admin_code System.get_env("ADMIN_SECRET_CODE") || "ADMIN_SECRET_CODE"

  @doc """
  Returns the list of users.

  ## Examples

      iex> list_users()
      [%User{}, ...]

  """
  def list_users do
    Repo.all(User)
  end

  @doc """
  Gets a single user.

  Raises `Ecto.NoResultsError` if the User does not exist.

  ## Examples

      iex> get_user!(123)
      %User{}

      iex> get_user!(456)
      ** (Ecto.NoResultsError)

  """
  def get_user!(id), do: Repo.get!(User, id)

  @doc """
  Gets a user by email.

  ## Examples

      iex> get_user_by_email("user@example.com")
      %User{}

      iex> get_user_by_email("nonexistent@example.com")
      nil

  """
  def get_user_by_email(email) when is_binary(email) do
    Repo.get_by(User, email: email)
  end

  @doc """
  Gets a user by username.

  ## Examples

      iex> get_user_by_username("johndoe")
      %User{}

      iex> get_user_by_username("nonexistent")
      nil

  """
  def get_user_by_username(username) when is_binary(username) do
    Repo.get_by(User, username: username)
  end

  @doc """
  Authenticates a user by email and password.

  Returns {:ok, user} on success or {:error, :invalid_credentials} on failure.
  """
  def authenticate_user(email, password) when is_binary(email) and is_binary(password) do
    case get_user_by_email(email) do
      %User{password_hash: hash} = user when is_binary(hash) ->
        if Pbkdf2.verify_pass(password, hash) do
          {:ok, user}
        else
          {:error, :invalid_credentials}
        end

      _ ->
        # Do a dummy verify to mitigate timing attacks
        Pbkdf2.no_user_verify()
        {:error, :invalid_credentials}
    end
  end

  @doc """
  Creates a regular user.

  ## Examples

      iex> register_user(%{field: value})
      {:ok, %User{}}

      iex> register_user(%{field: bad_value})
      {:error, %Ecto.Changeset{}}

  """
  def register_user(attrs \\ %{}) do
    attrs_with_role = Map.put(attrs, "role", "user")

    %User{}
    |> User.changeset(attrs_with_role)
    |> Ecto.Changeset.put_change(:loyalty_points, 50)
    |> Repo.insert()
  end

  @doc """
  Creates an admin user with admin code validation.

  ## Examples

      iex> register_admin(%{field: value}, "ADMIN_SECRET_CODE")
      {:ok, %User{}}

      iex> register_admin(%{field: value}, "wrong_code")
      {:error, :invalid_admin_code}

      iex> register_admin(%{field: bad_value}, "ADMIN_SECRET_CODE")
      {:error, %Ecto.Changeset{}}

  """
  def register_admin(attrs \\ %{}, admin_code) when is_binary(admin_code) do
    if admin_code == @admin_code do
      attrs_with_role = Map.put(attrs, "role", "admin")

      %User{}
      |> User.admin_changeset(attrs_with_role)
      |> Repo.insert()
    else
      {:error, :invalid_admin_code}
    end
  end

  @doc """
  Updates a user.

  ## Examples

      iex> update_user(user, %{field: new_value})
      {:ok, %User{}}

      iex> update_user(user, %{field: bad_value})
      {:error, %Ecto.Changeset{}}

  """
  def update_user(%User{} = user, attrs) do
    user
    |> User.changeset(attrs)
    |> Repo.update()
  end

  @doc """
  Deletes a user and all associated data.
  Logs the deletion event for audit purposes.

  ## Examples

      iex> delete_user(user)
      {:ok, %User{}}

      iex> delete_user(user)
      {:error, %Ecto.Changeset{}}

  """
  def delete_user(%User{} = user) do
    require Logger

    Logger.info("Account deletion initiated",
      user_id: user.id,
      username: user.username,
      email: user.email
    )

    case Repo.delete(user) do
      {:ok, deleted_user} = result ->
        Logger.info("Account successfully deleted",
          user_id: deleted_user.id,
          username: deleted_user.username,
          email: deleted_user.email
        )

        result

      {:error, changeset} = error ->
        Logger.error("Account deletion failed",
          user_id: user.id,
          username: user.username,
          errors: inspect(changeset.errors)
        )

        error
    end
  end

  @doc """
  Returns an `%Ecto.Changeset{}` for tracking user profile changes.
  """
  def change_user_profile(%User{} = user, attrs \\ %{}) do
    User.profile_update_changeset(user, attrs)
  end

  @doc """
  Updates a user's profile (name and profile picture).
  """
  def update_user_profile(user, attrs) do
    require Logger
    Logger.info("update_user_profile called with user_id: #{user.id}, attrs: #{inspect(attrs)}")

    changeset = User.profile_update_changeset(user, attrs)
    Logger.info("Changeset valid?: #{changeset.valid?}, errors: #{inspect(changeset.errors)}")
    Logger.info("Changeset changes: #{inspect(changeset.changes)}")

    result = Repo.update(changeset)
    Logger.info("Repo.update result: #{inspect(result)}")
    result
  end

  @doc """
  Updates a user's email and marks it as unverified.
  Sends verification email if email changed.
  """
  def update_user_email(user, new_email) do
    if user.email != new_email do
      token = generate_verification_token()

      user
      |> User.email_change_changeset(%{
        unverified_email: new_email,
        email_verification_token: token,
        email_verified: false
      })
      |> Repo.update()
      |> case do
        {:ok, updated_user} ->
          send_verification_email(updated_user)
          {:ok, updated_user}

        error ->
          error
      end
    else
      {:ok, user}
    end
  end

  @doc """
  Verifies a user's email using the verification token.
  """
  def verify_email(token) do
    case get_user_by_verification_token(token) do
      nil ->
        {:error, :invalid_token}

      user ->
        user
        |> Ecto.Changeset.change(%{
          email: user.unverified_email,
          unverified_email: nil,
          email_verification_token: nil,
          email_verified: true
        })
        |> Repo.update()
    end
  end

  @doc """
  Gets a user by email verification token.
  """
  def get_user_by_verification_token(token) when is_binary(token) do
    Repo.get_by(User, email_verification_token: token)
  end

  defp generate_verification_token do
    :crypto.strong_rand_bytes(32) |> Base.url_encode64(padding: false)
  end

  defp send_verification_email(user) do
    verification_url = "#{get_base_url()}/verify-email?token=#{user.email_verification_token}"

    email =
      Swoosh.Email.new()
      |> Swoosh.Email.to(user.unverified_email)
      |> Swoosh.Email.from({"EarthScanner", "noreply@earthscanner.com"})
      |> Swoosh.Email.subject("Verify your email address")
      |> Swoosh.Email.html_body("""
      <h2>Verify your email address</h2>
      <p>Please click the link below to verify your new email address:</p>
      <p><a href="#{verification_url}">#{verification_url}</a></p>
      """)
      |> Swoosh.Email.text_body("""
      Verify your email address

      Please click the link below to verify your new email address:
      #{verification_url}
      """)

    Agileproject.Mailer.deliver(email)
  end

  defp get_base_url do
    case Application.get_env(:agileproject, AgileprojectWeb.Endpoint)[:url] do
      nil ->
        "http://localhost:4000"

      url_config when is_list(url_config) ->
        host = Keyword.get(url_config, :host, "localhost")
        port = Keyword.get(url_config, :port, 4000)
        scheme = Keyword.get(url_config, :scheme, "http")
        "#{scheme}://#{host}:#{port}"

      _ ->
        "http://localhost:4000"
    end
  end

  @doc """
  Changes a user's password.
  Validates the old password before updating to the new password.

  ## Examples

      iex> change_password(user, "old_password", %{password: "new_password", password_confirmation: "new_password"})
      {:ok, %User{}}

      iex> change_password(user, "wrong_password", %{password: "new_password", password_confirmation: "new_password"})
      {:error, :invalid_password}

      iex> change_password(user, "old_password", %{password: "weak", password_confirmation: "weak"})
      {:error, %Ecto.Changeset{}}
  """
  def change_password(%User{} = user, old_password, attrs) when is_binary(old_password) do
    # First verify the old password is correct
    if Pbkdf2.verify_pass(old_password, user.password_hash) do
      # Old password is correct, proceed with password change
      user
      |> User.password_change_changeset(attrs)
      |> Repo.update()
    else
      # Old password is incorrect
      {:error, :invalid_password}
    end
  end

  @doc """
  Updates a user's loyalty points.

  ## Examples

      iex> update_user_loyalty_points(user, 10)
      {:ok, %User{}}

  """
  def update_user_loyalty_points(%User{} = user, new_points) when is_integer(new_points) do
    user
    |> Ecto.Changeset.change(loyalty_points: new_points)
    |> Repo.update()
  end
end
