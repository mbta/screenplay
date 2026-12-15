defmodule Screenplay.PaMessages do
  @moduledoc """
  Context module for functions dealing with `PaMessage`s
  """

  # Use sparingly!
  import Ecto.Query

  alias Screenplay.Alerts.Alert
  alias Screenplay.PaMessages.PaMessage
  alias Screenplay.Places.RoutesToSigns
  alias Screenplay.Repo
  @alerts_cache Application.compile_env(:screenplay, :alerts_cache_mod, Screenplay.Alerts.Cache)

  defmodule ListParams do
    @moduledoc false
    use Ecto.Schema

    import Ecto.Changeset

    @type t :: %{
            optional(:state) => :all | :current | :future | :past,
            optional(:now) => DateTime.t(),
            optional(:signs) => [String.t(), ...],
            optional(:routes) => [String.t(), ...]
          }

    @primary_key false

    embedded_schema do
      field :state, Ecto.Enum, values: [:all, :current, :future, :past], default: :all
      field :now, :utc_datetime, autogenerate: {DateTime, :utc_now, []}
      field :signs, {:array, :string}
      field :routes, {:array, :string}
    end

    def parse(attrs) do
      changeset =
        %ListParams{}
        |> cast(attrs, [:state, :now, :signs, :routes])
        |> validate_length(:signs, min: 1, message: "must include at least one sign")
        |> validate_length(:routes, min: 1, message: "must include at least one route")

      case apply_action(changeset, :insert) do
        {:ok, opts} -> {:ok, Map.drop(opts, [:__struct__, :__meta__])}
        err -> err
      end
    end
  end

  @doc """
  Lists PA Messages limited to the options passed
  """
  @spec list_pa_messages(ListParams.t()) :: [PaMessage.t()]
  def list_pa_messages(opts \\ %{}) do
    opts =
      opts
      |> Map.put_new_lazy(:now, &DateTime.utc_now/0)
      |> Map.put_new(:state, :all)

    alert_ids = @alerts_cache.alert_ids()

    signs_for_routes = RoutesToSigns.signs_for_routes(opts[:routes])

    now = opts[:now] || DateTime.utc_now()

    PaMessage
    |> PaMessage.Queries.state(opts[:state], alert_ids, now)
    |> PaMessage.Queries.signs(opts[:signs])
    |> PaMessage.Queries.signs(signs_for_routes)
    |> order_by(desc: :inserted_at)
    |> Repo.all()
  end

  @doc """
  Lists PA messages that are associated with alerts that are currently active or occur in the
  future.
  """
  @callback list_pa_messages_with_alerts(ListParams.t()) :: [PaMessage.t()]
  def list_pa_messages_with_alerts(opts \\ %{}) do
    opts = Map.put_new_lazy(opts, :now, &DateTime.utc_now/0)

    alert_ids = @alerts_cache.alert_ids()

    now = opts[:now] || DateTime.utc_now()

    PaMessage
    |> PaMessage.Queries.state(:current_and_future, alert_ids, now)
    |> order_by(desc: :inserted_at)
    |> Repo.all()
    |> Enum.reject(&is_nil(&1.alert_id))
  end

  @doc """
  Returns a list of the currently active PA Messages
  """
  @spec get_active_messages() :: [PaMessage.t()]
  @spec get_active_messages(now :: DateTime.t()) :: [PaMessage.t()]
  def get_active_messages(now \\ DateTime.utc_now()) do
    @alerts_cache.alert_ids()
    |> PaMessage.Queries.active(now)
    |> Repo.all()
  end

  @doc """
  Gets a PaMessage with the given ID.
  """
  @spec get_message(id :: String.t()) :: PaMessage.t() | nil
  def get_message(id) do
    Repo.get(PaMessage, id)
  end

  @doc """
  Creates a new PA Message.
  """
  @spec create_message(message :: map()) ::
          {:ok, PaMessage.t()} | {:error, Ecto.Changeset.t()}
  def create_message(message) do
    %PaMessage{} |> PaMessage.changeset(message) |> set_alert_fields() |> Repo.insert()
  end

  @doc """
  Updates an existing PA Message.
  """
  @callback update_message(pa_message :: PaMessage.t(), changes :: map()) ::
              {:ok, PaMessage.t()} | {:error, Ecto.Changeset.t()}
  def update_message(pa_message, changes) do
    pa_message
    |> PaMessage.changeset(changes)
    |> set_alert_fields()
    |> Repo.update()
  end

  @spec set_alert_fields(Ecto.Changeset.t()) :: Ecto.Changeset.t()
  defp set_alert_fields(changeset = %Ecto.Changeset{valid?: false}), do: changeset

  defp set_alert_fields(changeset) do
    case Ecto.Changeset.fetch_change(changeset, :alert_id) do
      :error ->
        changeset

      {:ok, nil} ->
        PaMessage.set_alert_fields(changeset, nil)

      {:ok, alert_id} ->
        case @alerts_cache.alerts() |> Enum.find(&(&1.id == alert_id)) do
          nil ->
            Ecto.Changeset.add_error(changeset, :alert_id, "could not find alert in alerts cache")

          alert ->
            PaMessage.set_alert_fields(changeset, %{
              alert_service_effect: alert.effect,
              alert_modes: Alert.route_types(alert)
            })
        end
    end
  end
end
