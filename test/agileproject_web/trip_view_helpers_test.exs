defmodule AgileprojectWeb.TripViewHelpersTest do
  use ExUnit.Case, async: true

  alias AgileprojectWeb.TripViewHelpers

  describe "placeholder_for_transport/1" do
    test "returns plane themed metadata" do
      result = TripViewHelpers.placeholder_for_transport("plane")

      assert result.label == "Ready for Takeoff"
      assert result.icon == "hero-paper-airplane"
      assert "from-sky-500" in result.gradient_classes
    end

    test "returns bus themed metadata" do
      result = TripViewHelpers.placeholder_for_transport("bus")

      assert result.label == "Scenic Roadtrip"
      assert result.icon == "hero-truck"
      assert "from-amber-500" in result.gradient_classes
    end

    test "returns train themed metadata" do
      result = TripViewHelpers.placeholder_for_transport("train")

      assert result.label == "Railway Journey"
      assert result.icon == "hero-building-library"
      assert "from-emerald-500" in result.gradient_classes
    end

    test "falls back to default metadata for unknown transport" do
      result = TripViewHelpers.placeholder_for_transport("spaceship")

      assert result.label == "Adventure Awaits"
      assert result.icon == "hero-globe-alt"
      assert "from-slate-600" in result.gradient_classes
    end
  end
end
