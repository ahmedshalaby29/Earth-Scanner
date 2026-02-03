defmodule Agileproject.Trips.Ticket do
  use Ecto.Schema
  import Ecto.Changeset

  alias Agileproject.Accounts.User
  alias Agileproject.Trips.Trip

  @payment_statuses ~w(pending completed failed cancelled)
  @payment_methods ~w(credit_card debit_card paypal bank_transfer)

  schema "tickets" do
    field :quantity, :integer
    field :total_price, :decimal
    field :payment_status, :string
    field :payment_method, :string
    field :payment_transaction_id, :string
    field :seat_numbers, {:array, :string}
    field :booking_reference, :string
    field :purchased_at, :utc_datetime
    field :points_awarded, :boolean, default: false
    field :points_redeemed, :integer, default: 0

    belongs_to :user, User
    belongs_to :trip, Trip

    timestamps(type: :utc_datetime)
  end

  @doc false
  def changeset(ticket, attrs) do
    ticket
    |> cast(attrs, [
      :user_id,
      :trip_id,
      :quantity,
      :total_price,
      :payment_status,
      :payment_method,
      :payment_transaction_id,
      :seat_numbers,
      :booking_reference,
      :purchased_at,
      :points_awarded,
      :points_redeemed
    ])
    |> validate_required([:user_id, :trip_id, :quantity, :total_price, :booking_reference])
    |> validate_number(:quantity, greater_than: 0, message: "must be at least 1")
    |> validate_number(:total_price, greater_than: 0, message: "must be greater than 0")
    |> validate_inclusion(:payment_status, @payment_statuses,
      message: "must be one of: pending, completed, failed, or cancelled"
    )
    |> validate_inclusion(:payment_method, @payment_methods,
      message: "must be one of: credit_card, debit_card, paypal, or bank_transfer"
    )
    |> foreign_key_constraint(:user_id)
    |> foreign_key_constraint(:trip_id)
    |> unique_constraint(:booking_reference)
  end

  @doc """
  Generates a unique booking reference
  """
  def generate_booking_reference do
    ("BK-" <>
       :crypto.strong_rand_bytes(8))
    |> Base.encode16()
    |> String.upcase()
  end

  def payment_statuses, do: @payment_statuses
  def payment_methods, do: @payment_methods
end
