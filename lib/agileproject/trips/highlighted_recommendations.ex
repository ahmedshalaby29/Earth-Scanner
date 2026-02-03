defmodule Agileproject.Trips.HighlightedRecommendations do
  @moduledoc """
  Builds structured data for the highlighted trip recommendation cards
  (cheapest, fastest, and least polluting trips).
  """

  alias Agileproject.Trips.Trip
  alias Decimal, as: D

  @type highlight_metric :: :cheapest | :fastest | :greenest

  @doc """
  Returns up to three highlight card maps (cheapest, fastest, greenest) for the given trips.
  """
  @spec build([Trip.t()]) :: [map()]
  def build(trips) when is_list(trips) do
    Enum.reduce(metric_configs(), [], fn {metric, config}, acc ->
      case select_best(trips, config.compare) do
        nil ->
          acc

        trip ->
          card =
            config
            |> Map.put(:metric, metric)
            |> Map.put(:trip, trip)
            |> Map.put(:stat_value, config.stat_value.(trip))
            |> Map.put(:route_label, "#{trip.source_city} → #{trip.destination_city}")
            |> Map.put(:transport_label, trip.transportation_mean |> String.capitalize())

          [card | acc]
      end
    end)
    |> Enum.reverse()
  end

  def build(_), do: []

  defp select_best([], _compare), do: nil

  defp select_best(trips, compare) do
    Enum.reduce(trips, nil, fn
      nil, best -> best
      trip, nil -> trip
      trip, best -> if compare.(trip, best), do: trip, else: best
    end)
  end

  defp cheaper?(%Trip{price: price_a}, %Trip{price: price_b}) do
    compare_decimal(price_a, price_b) == :lt
  end

  defp faster?(%Trip{duration_days: dur_a}, %Trip{duration_days: dur_b}) do
    compare_int(dur_a, dur_b) == :lt
  end

  defp cleaner?(%Trip{co2_degree: co2_a}, %Trip{co2_degree: co2_b}) do
    compare_decimal(co2_a, co2_b) == :lt
  end

  defp compare_decimal(nil, nil), do: :eq
  defp compare_decimal(nil, _), do: :gt
  defp compare_decimal(_, nil), do: :lt
  defp compare_decimal(a, b), do: D.compare(a, b)

  defp compare_int(nil, nil), do: :eq
  defp compare_int(nil, _), do: :gt
  defp compare_int(_, nil), do: :lt

  defp compare_int(a, b) when is_integer(a) and is_integer(b) do
    cond do
      a < b -> :lt
      a > b -> :gt
      true -> :eq
    end
  end

  defp format_money(nil), do: "0.00"

  defp format_money(%D{} = value) do
    value
    |> D.round(2)
    |> D.to_string(:normal)
  end

  defp format_decimal(nil), do: "0.0"

  defp format_decimal(%D{} = value) do
    value
    |> D.round(1)
    |> D.to_string(:normal)
  end

  defp pluralize_day(1), do: "day"
  defp pluralize_day(_), do: "days"

  defp metric_configs do
    [
      cheapest: %{
        title: "Cheapest pick",
        eyebrow: "Budget friendly",
        metric_caption: "Lowest fare right now",
        icon: "hero-currency-dollar",
        gradient: ["from-emerald-500", "via-emerald-400", "to-teal-600"],
        compare: &cheaper?/2,
        stat_value: fn trip -> "€#{format_money(trip.price)}" end
      },
      fastest: %{
        title: "Fastest route",
        eyebrow: "Time saver",
        metric_caption: "Shortest travel time",
        icon: "hero-bolt",
        gradient: ["from-sky-500", "via-blue-500", "to-indigo-600"],
        compare: &faster?/2,
        stat_value: fn trip -> "#{trip.duration_days} #{pluralize_day(trip.duration_days)}" end
      },
      greenest: %{
        title: "Lowest emissions",
        eyebrow: "Eco choice",
        metric_caption: "Least CO₂ impact",
        icon: "hero-leaf",
        gradient: ["from-emerald-700", "via-teal-600", "to-lime-500"],
        compare: &cleaner?/2,
        stat_value: fn trip -> "#{format_decimal(trip.co2_degree)} kg CO₂" end
      }
    ]
  end
end
