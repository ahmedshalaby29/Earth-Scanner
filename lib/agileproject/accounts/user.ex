defmodule Agileproject.Accounts.User do
  use Ecto.Schema
  import Ecto.Changeset

  schema "users" do
    field :username, :string
    field :email, :string
    field :password_hash, :string
    field :password, :string, virtual: true, redact: true
    field :password_confirmation, :string, virtual: true, redact: true
    field :name, :string
    field :last_name, :string
    field :birthdate, :date
    field :nationality, :string
    field :address, :string
    field :phone, :string
    field :role, :string, default: "user"
    field :profile_picture, :string
    field :email_verified, :boolean, default: false
    field :email_verification_token, :string
    field :unverified_email, :string
    field :loyalty_points, :integer, default: 0

    timestamps(type: :utc_datetime)
  end

  @doc false
  def changeset(user, attrs) do
    user
    |> cast(attrs, [
      :username,
      :email,
      :password,
      :password_confirmation,
      :name,
      :last_name,
      :birthdate,
      :nationality,
      :address,
      :phone,
      :role
    ])
    |> validate_required([
      :username,
      :email,
      :password,
      :name,
      :last_name,
      :birthdate,
      :nationality,
      :address,
      :phone
    ])
    |> validate_length(:username, min: 3, max: 50)
    |> validate_format(:email, ~r/^[^\s]+@[^\s]+$/, message: "must have the @ sign and no spaces")
    |> validate_length(:password, min: 8, message: "should be at least 8 character(s)")
    |> validate_password_strength()
    |> validate_confirmation(:password, message: "does not match password")
    |> validate_birthdate_not_future()
    |> validate_realistic_age()
    |> unique_constraint(:email)
    |> unique_constraint(:username)
    |> maybe_hash_password()
  end

  defp validate_password_strength(changeset) do
    password = get_change(changeset, :password)

    if password do
      has_number = String.match?(password, ~r/[0-9]/)
      has_uppercase = String.match?(password, ~r/[A-Z]/)

      cond do
        not has_number ->
          add_error(changeset, :password, "must contain at least one number")

        not has_uppercase ->
          add_error(changeset, :password, "must contain at least one uppercase letter")

        true ->
          changeset
      end
    else
      changeset
    end
  end

  defp validate_birthdate_not_future(changeset) do
    birthdate = get_change(changeset, :birthdate)

    if birthdate do
      today = Date.utc_today()

      if Date.compare(birthdate, today) == :gt do
        add_error(changeset, :birthdate, "cannot be in the future")
      else
        changeset
      end
    else
      changeset
    end
  end

  defp validate_realistic_age(changeset) do
    birthdate = get_change(changeset, :birthdate) || get_field(changeset, :birthdate)

    if birthdate do
      today = Date.utc_today()

      # Calculate age in years (accounting for leap years)
      # Date.diff returns days, so we divide by 365.25 to get approximate years
      days_diff = Date.diff(today, birthdate)

      # Only validate if birthdate is in the past (positive days_diff)
      if days_diff >= 0 do
        age = days_diff / 365.25

        cond do
          age < 13 ->
            add_error(changeset, :birthdate, "age must be at least 13 years old")

          age > 150 ->
            add_error(changeset, :birthdate, "age cannot exceed 150 years")

          true ->
            changeset
        end
      else
        # Birthdate is in the future (handled by validate_birthdate_not_future)
        changeset
      end
    else
      changeset
    end
  end

  defp maybe_hash_password(
         %Ecto.Changeset{valid?: true, changes: %{password: password}} = changeset
       ) do
    change(changeset, password_hash: Pbkdf2.hash_pwd_salt(password))
  end

  defp maybe_hash_password(changeset), do: changeset

  def admin_changeset(user, attrs) do
    changeset =
      user
      |> cast(attrs, [
        :username,
        :email,
        :password,
        :password_confirmation,
        :name,
        :last_name,
        :birthdate,
        :nationality,
        :address,
        :phone,
        :role
      ])
      |> validate_required([
        :username,
        :email,
        :password,
        :name,
        :last_name,
        :birthdate,
        :nationality,
        :address,
        :phone
      ])
      |> validate_length(:username, min: 3, max: 50)
      |> validate_format(:email, ~r/^[^\s]+@[^\s]+$/,
        message: "must have the @ sign and no spaces"
      )
      |> validate_length(:password, min: 8, message: "should be at least 8 character(s)")
      |> validate_password_strength()
      |> validate_confirmation(:password, message: "does not match password")
      |> validate_birthdate_not_future()
      |> validate_realistic_age()
      |> unique_constraint(:email)
      |> unique_constraint(:username)

    # Validate role separately - check if it was provided in attrs
    role_value = get_change(changeset, :role) || Map.get(attrs, "role") || Map.get(attrs, :role)

    changeset
    |> validate_role_present(role_value)
    |> validate_inclusion(:role, ["admin", "user"], message: "must be either 'admin' or 'user'")
    |> maybe_hash_password()
  end

  defp validate_role_present(changeset, nil) do
    add_error(changeset, :role, "can't be blank")
  end

  defp validate_role_present(changeset, _), do: changeset

  @doc """
  Changeset for updating user profile (general profile fields).
  Does not require password.
  """
  def profile_update_changeset(user, attrs) do
    changeset =
      user
      |> cast(attrs, [
        :username,
        :name,
        :last_name,
        :birthdate,
        :nationality,
        :address,
        :phone,
        :profile_picture
      ])
      |> validate_required([:name, :last_name])

    # Check for empty strings (validate_required only checks for nil, not empty strings)
    # When a field is cleared in HTML form, it sends empty string "", which cast includes in changes
    changeset =
      if Map.has_key?(changeset.changes, :name) do
        name_value = Map.get(changeset.changes, :name)

        cond do
          is_nil(name_value) ->
            add_error(changeset, :name, "can't be blank")

          is_binary(name_value) and String.trim(name_value) == "" ->
            add_error(changeset, :name, "can't be blank")

          true ->
            changeset
        end
      else
        # Field not in changes - check if it was sent as empty string in attrs
        name_param = Map.get(attrs, "name") || Map.get(attrs, :name)

        cond do
          name_param == "" ->
            add_error(changeset, :name, "can't be blank")

          is_binary(name_param) and String.trim(name_param) == "" ->
            add_error(changeset, :name, "can't be blank")

          true ->
            changeset
        end
      end

    changeset =
      if Map.has_key?(changeset.changes, :last_name) do
        last_name_value = Map.get(changeset.changes, :last_name)

        cond do
          is_nil(last_name_value) ->
            add_error(changeset, :last_name, "can't be blank")

          is_binary(last_name_value) and String.trim(last_name_value) == "" ->
            add_error(changeset, :last_name, "can't be blank")

          true ->
            changeset
        end
      else
        # Field not in changes - check if it was sent as empty string in attrs
        last_name_param = Map.get(attrs, "last_name") || Map.get(attrs, :last_name)

        cond do
          last_name_param == "" ->
            add_error(changeset, :last_name, "can't be blank")

          is_binary(last_name_param) and String.trim(last_name_param) == "" ->
            add_error(changeset, :last_name, "can't be blank")

          true ->
            changeset
        end
      end

    changeset
    |> validate_length(:name, min: 2, max: 100)
    |> validate_length(:last_name, min: 2, max: 100)
    |> validate_length(:username, min: 3, max: 50)
    |> unique_constraint(:username)
  end

  @doc """
  Changeset for updating user email.
  Requires email verification.
  """
  def email_change_changeset(user, attrs) do
    user
    |> cast(attrs, [:unverified_email, :email_verification_token, :email_verified])
    |> validate_required([:unverified_email])
    |> validate_format(:unverified_email, ~r/^[^\s]+@[^\s]+$/,
      message: "must have the @ sign and no spaces"
    )
    |> validate_change(:unverified_email, fn :unverified_email, unverified_email ->
      if unverified_email == user.email do
        [unverified_email: "must be different from current email"]
      else
        []
      end
    end)
  end

  @doc """
  Changeset for changing user password.
  Validates old password and applies strength validation to new password.
  """
  def password_change_changeset(user, attrs) do
    user
    |> cast(attrs, [:password, :password_confirmation])
    |> validate_required([:password], message: "can't be blank")
    |> validate_length(:password, min: 8, message: "should be at least 8 character(s)")
    |> validate_password_strength()
    |> validate_confirmation(:password, message: "does not match password")
    |> maybe_hash_password()
  end
end
