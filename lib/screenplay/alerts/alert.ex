defmodule Screenplay.Alerts.Alert do
  @moduledoc false

  alias Screenplay.Alerts.Parser
  alias Screenplay.V3Api

  @subway_ids [
    "red",
    "orange",
    "blue",
    "green",
    "green-b",
    "green-c",
    "green-d",
    "green-e"
  ]

  @significant_alert_effects %{
    subway: ["SHUTTLE", "STATION_CLOSURE", "SUSPENSION", "DELAY"],
    bus: ["STOP_CLOSURE", "DETOUR", "STOP_MOVE", "SNOW_ROUTE", "SUSPENSION"],
    access: ["ELEVATOR_CLOSURE"]
  }

  defstruct id: nil,
            cause: nil,
            effect: nil,
            severity: nil,
            header: nil,
            informed_entities: nil,
            active_period: nil,
            lifecycle: nil,
            timeframe: nil,
            created_at: nil,
            updated_at: nil,
            url: nil,
            description: nil,
            affected_list: nil

  @type id :: String.t()

  @type route_type :: non_neg_integer() | nil

  @type informed_entity :: %{
          stop: String.t() | nil,
          route: String.t() | nil,
          route_type: route_type()
        }

  @type t :: %__MODULE__{
          id: id(),
          cause: String.t(),
          effect: String.t(),
          severity: integer,
          header: String.t(),
          informed_entities: list(informed_entity()),
          active_period: list(),
          lifecycle: String.t(),
          timeframe: String.t(),
          created_at: DateTime.t(),
          updated_at: DateTime.t(),
          description: String.t(),
          affected_list: list(atom | String.t())
        }

  def fetch(get_json_fn \\ &V3Api.get_json/2) do
    case get_json_fn.("/alerts", %{
           "include" => "routes"
         }) do
      {:ok, result} ->
        {:ok, Parser.parse_result(result)}

      _ ->
        :error
    end
  end

  def to_full_map(alert) do
    aps = Enum.map(alert.active_period, &ap_to_map/1)

    %{
      id: alert.id,
      effect: alert.effect,
      severity: alert.severity,
      severity_string: interpret_severity(alert.severity),
      cause_string: alert_cause_text(alert.cause),
      header: alert.header,
      informed_entities: alert.informed_entities,
      active_period: aps,
      lifecycle: alert.lifecycle,
      timeframe: alert.timeframe,
      created_at: DateTime.to_iso8601(alert.created_at),
      updated_at: DateTime.to_iso8601(alert.updated_at),
      affected_list: alert.affected_list
    }
  end

  defp ap_to_map({nil, end_t}) do
    %{"start" => nil, "end" => DateTime.to_iso8601(end_t)}
  end

  defp ap_to_map({start_t, nil}) do
    %{"start" => DateTime.to_iso8601(start_t), "end" => nil}
  end

  defp ap_to_map({start_t, end_t}) do
    %{"start" => DateTime.to_iso8601(start_t), "end" => DateTime.to_iso8601(end_t)}
  end

  # information -> 1
  # up to 10 minutes -> 3
  # up to 15 minutes -> 4
  # up to 20 minutes -> 5
  # up to 25 minutes -> 6
  # up to 30 minutes -> 7
  # more than 30 minutes -> 8
  # more than an hour -> 9
  # High priority (deliver to T-Alert subscribers immediately) -> 10
  def interpret_severity(severity) do
    cond do
      severity in 0..3 -> "up to 10 minutes"
      severity in 4..7 -> "up to #{5 * (severity - 1)} minutes"
      severity == 8 -> "more than 30 minutes"
      severity >= 9 -> "more than 60 minutes"
    end
  end

  @spec alert_cause_text(String.t()) :: String.t()
  def alert_cause_text("ACCIDENT"), do: "an accident"
  def alert_cause_text("AMTRAK_TRAIN_TRAFFIC"), do: "Amtrak train traffic"
  def alert_cause_text("COAST_GUARD_RESTRICTION"), do: "a coast guard restriction"
  def alert_cause_text("CONSTRUCTION"), do: "construction"
  def alert_cause_text("CROSSING_ISSUE"), do: "a crossing issue"
  def alert_cause_text("DEMONSTRATION"), do: "a demonstration"
  def alert_cause_text("DISABLED_BUS"), do: "a disabled bus"
  def alert_cause_text("DISABLED_TRAIN"), do: "a disabled train"
  def alert_cause_text("DRAWBRIDGE_BEING_RAISED"), do: "a drawbridge being raised"
  def alert_cause_text("DRAWBRIDGE_ISSUE"), do: "a drawbridge issue"
  def alert_cause_text("ELECTRICAL_WORK"), do: "electrical work"
  def alert_cause_text("FIRE"), do: "fire"
  def alert_cause_text("FIRE_DEPARTMENT_ACTIVITY"), do: "fire department activity"
  def alert_cause_text("FLOODING"), do: "flooding"
  def alert_cause_text("FOG"), do: "fog"
  def alert_cause_text("FREIGHT_TRAIN_INTERFERENCE"), do: "freight train interference"
  def alert_cause_text("HAZMAT_CONDITION"), do: "a hazardous materials condition"
  def alert_cause_text("HEAVY_RIDERSHIP"), do: "heavy ridership"
  def alert_cause_text("HIGH_WINDS"), do: "high winds"
  def alert_cause_text("HOLIDAY"), do: "a holiday"
  def alert_cause_text("ICE_IN_HARBOR"), do: "ice in the harbor"
  def alert_cause_text("MAINTENANCE"), do: "maintenance"
  def alert_cause_text("MECHANICAL_ISSUE"), do: "a mechanical issue"
  def alert_cause_text("MECHANICAL_PROBLEM"), do: "a mechanical problem"
  def alert_cause_text("MEDICAL_EMERGENCY"), do: "a medical emergency"
  def alert_cause_text("PARADE"), do: "a parade"
  def alert_cause_text("POLICE_ACTIVITY"), do: "police activity"
  def alert_cause_text("POWER_PROBLEM"), do: "a power problem"
  def alert_cause_text("PRESENCE_OF_WHALES"), do: "the presence of whales"
  def alert_cause_text("RAIL_DEFECT"), do: "a rail defect"
  def alert_cause_text("ROUGH_SEAS"), do: "rough seas"
  def alert_cause_text("SEVERE_WEATHER"), do: "severe weather"
  def alert_cause_text("SIGNAL_ISSUE"), do: "a signal issue"
  def alert_cause_text("SIGNAL_PROBLEM"), do: "a signal problem"
  def alert_cause_text("SINGLE_TRACKING"), do: "single tracking"
  def alert_cause_text("SLIPPERY_RAIL"), do: "slippery rails"
  def alert_cause_text("SNOW"), do: "snow"
  def alert_cause_text("SPECIAL_EVENT"), do: "a special event"
  def alert_cause_text("SPEED_RESTRICTION"), do: "a speed restriction"
  def alert_cause_text("SWITCH_ISSUE"), do: "a switch issue"
  def alert_cause_text("SWITCH_PROBLEM"), do: "a switch problem"
  def alert_cause_text("TIE_REPLACEMENT"), do: "tie replacement"
  def alert_cause_text("TRACK_PROBLEM"), do: "a track problem"
  def alert_cause_text("TRACK_WORK"), do: "track work"
  def alert_cause_text("TRAFFIC"), do: "traffic"
  def alert_cause_text("TRAIN_TRAFFIC"), do: "train traffic"
  def alert_cause_text("UNKNOWN_CAUSE"), do: "an unknown cause"
  def alert_cause_text("UNRULY_PASSENGER"), do: "an unruly passenger"
  def alert_cause_text("UTILITY_WORK"), do: "utility work"
  def alert_cause_text("VESSEL_SUBSTITUTION"), do: "vessel substitution"
  def alert_cause_text("VESSEL_TRAFFIC"), do: "vessel traffic"
  def alert_cause_text("WEATHER"), do: "weather"
  def alert_cause_text(_), do: "an unknown cause"

  # Check if alert is one of the chosen effect types
  @spec significant?(t()) :: boolean()
  def significant?(alert = %{affected_list: affected_list}) do
    mode = primary_affected_mode(affected_list)

    case {mode, alert.effect} do
      {:subway, "DELAY"} -> alert.severity > 3
      {mode, effect} -> effect in Map.get(@significant_alert_effects, mode, [])
    end
  end

  @spec primary_affected_mode(list()) :: :subway | :bus | :access | nil
  defp primary_affected_mode(affected_list) do
    if Enum.any?(affected_list, fn mode -> mode in @subway_ids end) do
      :subway
    else
      case affected_list do
        [:access] -> :access
        ["bus" | _] -> :bus
        ["sl" <> _ | _] -> :bus
        _ -> nil
      end
    end
  end

  # Determine whether an alert is currently active
  @spec happening_now?(t(), DateTime.t() | nil) :: boolean()
  def happening_now?(%{active_period: aps}, now \\ DateTime.utc_now()) do
    Enum.any?(aps, &in_active_period(&1, now))
  end

  @spec in_active_period({DateTime.t() | nil, DateTime.t() | nil}, DateTime.t()) :: boolean()
  defp in_active_period({nil, end_t}, t) do
    DateTime.compare(t, end_t) in [:lt, :eq]
  end

  defp in_active_period({start_t, nil}, t) do
    DateTime.compare(t, start_t) in [:gt, :eq]
  end

  defp in_active_period({start_t, end_t}, t) do
    DateTime.compare(t, start_t) in [:gt, :eq] && DateTime.compare(t, end_t) in [:lt, :eq]
  end

  @spec closed?(t(), DateTime.t()) :: boolean()
  def closed?(alert, now \\ DateTime.utc_now())

  def closed?(%__MODULE__{active_period: [{_, period_end}]}, now) when period_end != nil do
    DateTime.compare(period_end, now) in [:lt, :eq]
  end

  def closed?(_, _), do: false

  @spec access_alert?(t()) :: boolean()
  def access_alert?(alert) do
    Enum.any?(alert.informed_entities, &(not is_nil(&1.facility)))
  end

  @doc """
  Retrieves the unique route types from all informed entities in an alert
  """
  @spec route_types(t()) :: [route_type()]
  def route_types(%__MODULE__{informed_entities: ies}) when is_list(ies) do
    ies
    |> Enum.flat_map(fn
      %{route_type: route_type} when not is_nil(route_type) -> [route_type]
      _ -> []
    end)
    |> Enum.uniq()
    |> Enum.sort()
  end

  def route_types(_), do: []
end
