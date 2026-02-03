defmodule Agileproject.Trips.Trip do
  use Ecto.Schema
  import Ecto.Changeset

  alias Agileproject.Accounts.User

  @transportation_means ~w(plane bus train)
  @max_additional_pictures 10

  schema "trips" do
    field :source_city, :string
    field :destination_city, :string
    field :departure_date, :date
    field :arrival_date, :date
    field :duration_days, :integer
    field :price, :decimal
    field :co2_degree, :decimal
    field :transportation_mean, :string
    field :available_tickets, :integer
    field :sold_tickets, :integer
    field :main_picture, :string
    field :additional_pictures, {:array, :string}

    belongs_to :admin, User

    timestamps(type: :utc_datetime)
  end

  @doc false
  def changeset(trip, attrs) do
    trip
    |> cast(attrs, [
      :source_city,
      :destination_city,
      :departure_date,
      :arrival_date,
      :price,
      :co2_degree,
      :transportation_mean,
      :available_tickets,
      :sold_tickets,
      :main_picture,
      :additional_pictures,
      :admin_id
    ])
    |> validate_required([
      :source_city,
      :destination_city,
      :departure_date,
      :arrival_date,
      :price,
      :co2_degree,
      :transportation_mean,
      :available_tickets,
      :admin_id
    ])
    |> validate_length(:source_city, min: 2, max: 100)
    |> validate_length(:destination_city, min: 2, max: 100)
    |> validate_inclusion(:transportation_mean, @transportation_means,
      message: "must be one of: plane, bus, or train"
    )
    |> validate_number(:price, greater_than: 0, message: "must be greater than 0")
    |> validate_number(:co2_degree, greater_than_or_equal_to: 0, message: "must be 0 or greater")
    |> validate_number(:available_tickets,
      greater_than: 0,
      message: "must be at least 1"
    )
    |> validate_dates()
    |> validate_additional_pictures_count()
    |> calculate_duration()
    |> put_default_sold_tickets()
  end

  defp validate_dates(changeset) do
    departure = get_field(changeset, :departure_date)
    arrival = get_field(changeset, :arrival_date)
    today = Date.utc_today()

    changeset =
      if departure && Date.compare(departure, today) == :lt do
        add_error(changeset, :departure_date, "cannot be in the past")
      else
        changeset
      end

    changeset =
      if arrival && Date.compare(arrival, today) == :lt do
        add_error(changeset, :arrival_date, "cannot be in the past")
      else
        changeset
      end

    if departure && arrival && Date.compare(departure, arrival) == :gt do
      add_error(changeset, :arrival_date, "must be on or after departure date")
    else
      changeset
    end
  end

  defp validate_additional_pictures_count(changeset) do
    case get_field(changeset, :additional_pictures) do
      nil ->
        changeset

      pictures when is_list(pictures) ->
        if length(pictures) > @max_additional_pictures do
          add_error(
            changeset,
            :additional_pictures,
            "cannot have more than #{@max_additional_pictures} additional pictures"
          )
        else
          changeset
        end

      _ ->
        changeset
    end
  end

  defp calculate_duration(changeset) do
    departure = get_field(changeset, :departure_date)
    arrival = get_field(changeset, :arrival_date)

    if departure && arrival do
      duration = Date.diff(arrival, departure)
      put_change(changeset, :duration_days, duration)
    else
      changeset
    end
  end

  defp put_default_sold_tickets(changeset) do
    if get_field(changeset, :sold_tickets) == nil do
      put_change(changeset, :sold_tickets, 0)
    else
      changeset
    end
  end

  def transportation_means, do: @transportation_means
  def max_additional_pictures, do: @max_additional_pictures
end
