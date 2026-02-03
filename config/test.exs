import Config

# Configure your database
#
# The MIX_TEST_PARTITION environment variable can be used
# to provide built-in test partitioning in CI environment.
# Run `mix help test` for more information.
config :agileproject, Agileproject.Repo,
  username: "postgres",
  password: "postgres",
  hostname: System.get_env("DATABASE_HOST") || "localhost",
  database: "agileproject_test#{System.get_env("MIX_TEST_PARTITION")}",
  pool: Ecto.Adapters.SQL.Sandbox,
  pool_size: 10

# We don't run a server during test. If one is required,
# you can enable the server option below.
# For WhiteBread tests, the server will be started automatically when the app starts
config :agileproject, AgileprojectWeb.Endpoint,
  http: [ip: {127, 0, 0, 1}, port: 4002],
  secret_key_base: "dHk8Z6p/ylVVbeAXaH+CIiptD4qdFp0zJe/aIlgSRiW4pyCbe9mC6Blx3EpiiiYP",
  server: true

# Guardian configuration for test
config :agileproject, AgileprojectWeb.Guardian,
  secret_key: "test_secret_key_for_testing_only",
  serializer: AgileprojectWeb.Guardian

# Configure Hound for browser testing
if System.get_env("WD_REMOTE") == "selenium" do
  # Selenium server (e.g., container "selenium" on port 4444)
  config :hound,
    driver: "selenium",
    browser: "chrome",
    host: System.get_env("WD_HOST", "http://selenium"),
    port: String.to_integer(System.get_env("WD_PORT", "4444"))
else
  # Local ChromeDriver on localhost:9515
  config :hound,
    driver: "chrome_driver",
    browser: "chrome",
    host: "http://localhost",
    port: 9515,
    additional_capabilities: %{
      chromeOptions: %{
        args: ["--headless=new", "--disable-gpu", "--no-sandbox", "--window-size=1280,800"]
      }
    }
end

# In test we don't send emails
config :agileproject, Agileproject.Mailer, adapter: Swoosh.Adapters.Test

# Disable swoosh api client as it is only required for production adapters
config :swoosh, :api_client, false

# Print only warnings and errors during test
config :logger, level: :warning

# Initialize plugs at runtime for faster test compilation
config :phoenix, :plug_init_mode, :runtime

# Enable helpful, but potentially expensive runtime checks
config :phoenix_live_view,
  enable_expensive_runtime_checks: true

# WhiteBread configuration
config :white_bread,
  context: Agileproject.WhiteBread.Context,
  features: "features"
