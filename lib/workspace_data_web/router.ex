defmodule WorkspaceDataWeb.Router do
  use WorkspaceDataWeb, :router

  pipeline :api do
    plug CORSPlug, origin: ["http://localhost:5173", "http://localhost:4173"]
    plug :accepts, ["json"]
  end

  scope "/api/v1", WorkspaceDataWeb do
    pipe_through :api

    resources "/firms", FirmController, only: [:index]

    get "/checks", CheckController, :index
    get "/checks/summary", CheckController, :summary
    get "/checks/:check_id/history", CheckController, :history
    post "/checks/run", CheckController, :run_all
    post "/checks/:check_id/run", CheckController, :run_check

    resources "/incidents", IncidentController, only: [:index, :show, :create, :update]
  end

  if Application.compile_env(:workspace_data, :dev_routes) do
    import Phoenix.LiveDashboard.Router

    scope "/dev" do
      pipe_through [:fetch_session, :protect_from_forgery]
      live_dashboard "/dashboard", metrics: WorkspaceDataWeb.Telemetry
    end
  end
end
