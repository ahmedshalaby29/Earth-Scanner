defmodule Agileproject.Trips.SearchHistory do
  use Ecto.Schema
  import Ecto.Changeset

  schema "search_histories" do
    field :source_city, :string
    field :destination_city, :string
    field :filters, :map
    belongs_to :user, Agileproject.Accounts.User

    timestamps(type: :utc_datetime)
  end

  @doc false
  def changeset(search_history, attrs) do
    search_history
    |> cast(attrs, [:source_city, :destination_city, :filters, :user_id])
    |> validate_required([:user_id])

    # At least one of source or destination should be present for a valid search usually,
    # but the requirement is just to store searches.
    # We'll allow empty searches if that's what the system allows, but typically search has params.
  end
end
