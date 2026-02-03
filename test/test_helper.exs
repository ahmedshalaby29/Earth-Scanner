ExUnit.start()
Ecto.Adapters.SQL.Sandbox.mode(Agileproject.Repo, :manual)

# Start Hound for browser testing
Application.ensure_all_started(:hound)
