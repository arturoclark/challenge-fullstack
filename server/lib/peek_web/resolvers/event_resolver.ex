defmodule PeekWeb.Resolvers.EventResolver do
  alias Peek.Events

  def events(_, _, _) do
    {:ok, Events.list_events()}
  end

  def event(_, %{id: id}, _) do
    case Events.get_event(id) do
      nil -> {:error, "event not found"}
      event -> {:ok, event}
    end
  end
end
