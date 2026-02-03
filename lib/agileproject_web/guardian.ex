defmodule AgileprojectWeb.Guardian do
  use Guardian, otp_app: :agileproject

  alias Agileproject.Accounts

  def subject_for_token(user, _claims) do
    {:ok, to_string(user.id)}
  end

  def resource_from_claims(%{"sub" => user_id}) do
    # Convert string ID to integer if needed
    user_id_int = if is_binary(user_id), do: String.to_integer(user_id), else: user_id
    user = Accounts.get_user!(user_id_int)
    {:ok, user}
  rescue
    Ecto.NoResultsError -> {:error, :resource_not_found}
  end

  def resource_from_claims(_claims) do
    {:error, :resource_not_found}
  end
end
