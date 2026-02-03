defmodule AgileprojectWeb.Router do
  use AgileprojectWeb, :router

  pipeline :browser do
    plug :accepts, ["html"]
    plug :fetch_session
    plug :fetch_live_flash
    plug Guardian.Plug.Pipeline, module: AgileprojectWeb.Guardian
    plug Guardian.Plug.VerifySession, claims: %{"typ" => "access"}
    plug Guardian.Plug.LoadResource, allow_blank: true
    plug AgileprojectWeb.Plugs.FetchCurrentUser
    plug :put_root_layout, html: {AgileprojectWeb.Layouts, :root}
    plug :protect_from_forgery
    plug :put_secure_browser_headers
  end

  pipeline :api do
    plug :accepts, ["json"]
  end

  pipeline :require_authenticated do
    plug AgileprojectWeb.Plugs.RequireAuthenticated
  end

  pipeline :require_admin do
    plug AgileprojectWeb.Plugs.RequireAuthenticated
    plug AgileprojectWeb.Plugs.RequireAdmin
  end

  scope "/", AgileprojectWeb do
    pipe_through :browser

    get "/", PageController, :home
    live "/register", UserRegistrationLive.Index, :index
    get "/login", SessionsController, :new
    post "/login", SessionsController, :create
    delete "/logout", SessionsController, :delete
    get "/logout", SessionsController, :delete
    get "/verify-email", UserController, :verify_email
  end

  scope "/", AgileprojectWeb do
    pipe_through [:browser, :require_authenticated]

    live "/trips", TripLive.Index, :index
    live "/trips/new", TripLive.New, :new
    live "/trips/past", TripLive.Past, :past
    live "/trips/my-trips", TripLive.MyTrips, :my_trips
    live "/trips/:id/edit", TripLive.Edit, :edit
    live "/trips/:id", TripLive.Show, :show
    live "/profile/edit", ProfileLive.Edit, :edit
    live "/profile/delete", ProfileLive.Delete, :delete
  end

  # Other scopes may use custom stacks.
  # scope "/api", AgileprojectWeb do
  #   pipe_through :api
  # end

  # Enable LiveDashboard and Swoosh mailbox preview in development
  if Application.compile_env(:agileproject, :dev_routes) do
    # If you want to use the LiveDashboard in production, you should put
    # it behind authentication and allow only admins to access it.
    # If your application does not have an admins-only section yet,
    # you can use Plug.BasicAuth to set up some basic authentication
    # as long as you are also using SSL (which you should anyway).
    import Phoenix.LiveDashboard.Router

    scope "/dev" do
      pipe_through :browser

      live_dashboard "/dashboard", metrics: AgileprojectWeb.Telemetry
      forward "/mailbox", Plug.Swoosh.MailboxPreview
    end
  end
end
