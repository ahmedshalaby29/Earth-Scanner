defmodule Agileproject.Repo do
  use Ecto.Repo,
    otp_app: :agileproject,
    adapter: Ecto.Adapters.Postgres
end
