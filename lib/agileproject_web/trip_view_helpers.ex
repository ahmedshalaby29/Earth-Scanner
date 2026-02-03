defmodule AgileprojectWeb.TripViewHelpers do
  @moduledoc """
  Shared view helpers for rendering trip-related UI elements.
  """

  @default %{
    label: "Adventure Awaits",
    icon: "hero-globe-alt",
    gradient_classes: ["bg-gradient-to-br", "from-slate-600", "to-slate-800"]
  }

  @doc """
  Returns styling metadata for placeholder visuals based on the transport mean.
  """
  @spec placeholder_for_transport(String.t() | nil) :: %{
          label: String.t(),
          icon: String.t(),
          gradient_classes: [String.t()]
        }
  def placeholder_for_transport("plane"),
    do: %{
      label: "Ready for Takeoff",
      icon: "hero-paper-airplane",
      gradient_classes: ["bg-gradient-to-br", "from-sky-500", "to-indigo-600"]
    }

  def placeholder_for_transport("bus"),
    do: %{
      label: "Scenic Roadtrip",
      icon: "hero-truck",
      gradient_classes: ["bg-gradient-to-br", "from-amber-500", "to-orange-600"]
    }

  def placeholder_for_transport("train"),
    do: %{
      label: "Railway Journey",
      icon: "hero-building-library",
      gradient_classes: ["bg-gradient-to-br", "from-emerald-500", "to-teal-600"]
    }

  def placeholder_for_transport(_), do: @default
end
