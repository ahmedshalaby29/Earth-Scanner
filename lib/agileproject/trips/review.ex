defmodule Agileproject.Trips.Review do
  use Ecto.Schema
  import Ecto.Changeset

  schema "reviews" do
    field :rating, :integer
    field :review_text, :string

    belongs_to :user, Agileproject.Accounts.User
    belongs_to :trip, Agileproject.Trips.Trip

    timestamps()
  end

  @doc false
  def changeset(review, attrs) do
    review
    |> cast(attrs, [:rating, :review_text, :user_id, :trip_id])
    |> validate_required([:rating, :user_id, :trip_id])
    |> validate_number(:rating, greater_than_or_equal_to: 1, less_than_or_equal_to: 5)
    |> validate_length(:review_text, max: 1000)
    |> foreign_key_constraint(:user_id)
    |> foreign_key_constraint(:trip_id)
    |> unique_constraint([:user_id, :trip_id], name: :reviews_user_trip_unique, message: "You have already reviewed this trip")
  end

  @doc false
  def update_changeset(review, attrs) do
    review
    |> cast(attrs, [:rating, :review_text])
    |> validate_required([:rating])
    |> validate_number(:rating, greater_than_or_equal_to: 1, less_than_or_equal_to: 5)
    |> validate_length(:review_text, max: 1000)
  end
end
