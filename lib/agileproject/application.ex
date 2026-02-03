defmodule Agileproject.Application do
  # See https://hexdocs.pm/elixir/Application.html
  # for more information on OTP Applications
  @moduledoc false

  use Application

  @impl true
  def start(_type, _args) do
    children = [
      AgileprojectWeb.Telemetry,
      Agileproject.Repo,
      {DNSCluster, query: Application.get_env(:agileproject, :dns_cluster_query) || :ignore},
      {Phoenix.PubSub, name: Agileproject.PubSub},
      # Start a worker by calling: Agileproject.Worker.start_link(arg)
      # {Agileproject.Worker, arg},
      # Start to serve requests, typically the last entry
      AgileprojectWeb.Endpoint
    ]

    # See https://hexdocs.pm/elixir/Supervisor.html
    # for other strategies and supported options
    opts = [strategy: :one_for_one, name: Agileproject.Supervisor]
    Supervisor.start_link(children, opts)
  end

  # Tell Phoenix to update the endpoint configuration
  # whenever the application is updated.
  @impl true
  def config_change(changed, _new, removed) do
    AgileprojectWeb.Endpoint.config_change(changed, removed)
    :ok
  end
end
