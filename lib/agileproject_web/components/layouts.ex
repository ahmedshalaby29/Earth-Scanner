defmodule AgileprojectWeb.Layouts do
  @moduledoc """
  This module holds layouts and related functionality
  used by your application.
  """
  use AgileprojectWeb, :html

  # Embed all files in layouts/* within this module.
  # The default root.html.heex file contains the HTML
  # skeleton of your application, namely HTML headers
  # and other static content.
  embed_templates "layouts/*"

  @doc """
  Renders your app layout.

  This function is typically invoked from every template,
  and it often contains your application menu, sidebar,
  or similar.

  ## Examples

      <Layouts.app flash={@flash}>
        <h1>Content</h1>
      </Layouts.app>

  """
  attr :flash, :map, required: true, doc: "the map of flash messages"

  attr :current_scope, :map,
    default: nil,
    doc: "the current [scope](https://hexdocs.pm/phoenix/scopes.html)"

  attr :current_user, :any, default: nil, doc: "the current logged in user"

  slot :inner_block, required: true

  def app(assigns) do
    ~H"""
    <header class="bg-base-200/80 backdrop-blur-sm border-b border-base-300/50 sticky top-0 z-50">
      <div class="container mx-auto">
        <div class="flex items-center justify-between px-4 h-14">
          <!-- Logo -->
          <a href={~p"/trips"} class="flex items-center gap-2 hover:opacity-70 transition-opacity">
            <svg
              xmlns="http://www.w3.org/2000/svg"
              class="h-4 w-4 text-primary"
              fill="none"
              viewBox="0 0 24 24"
              stroke="currentColor"
              stroke-width="2.5"
            >
              <path
                stroke-linecap="round"
                stroke-linejoin="round"
                d="M3.055 11H5a2 2 0 012 2v1a2 2 0 002 2 2 2 0 012 2v2.945M8 3.935V5.5A2.5 2.5 0 0010.5 8h.5a2 2 0 012 2 2 2 0 104 0 2 2 0 012-2h1.064M15 20.488V18a2 2 0 012-2h3.064M21 12a9 9 0 11-18 0 9 9 0 0118 0z"
              />
            </svg>
            <span class="text-base font-semibold text-base-content">EarthScanner</span>
          </a>
          <!-- Nav Items -->
          <nav class="flex items-center gap-1">
            <%= if @current_user do %>
              <.link
                navigate={~p"/trips"}
                class="px-3 py-1.5 rounded-lg hover:bg-base-300/50 transition-colors flex items-center gap-1.5 text-sm"
              >
                <svg
                  xmlns="http://www.w3.org/2000/svg"
                  class="h-3.5 w-3.5"
                  fill="none"
                  viewBox="0 0 24 24"
                  stroke="currentColor"
                  stroke-width="2"
                >
                  <path
                    stroke-linecap="round"
                    stroke-linejoin="round"
                    d="M9 5H7a2 2 0 00-2 2v12a2 2 0 002 2h10a2 2 0 002-2V7a2 2 0 00-2-2h-2M9 5a2 2 0 002 2h2a2 2 0 002-2M9 5a2 2 0 012-2h2a2 2 0 012 2"
                  />
                </svg>
                <span class="hidden sm:inline">Trips</span>
              </.link>
              <.link
                navigate={~p"/trips/my-trips"}
                class="px-3 py-1.5 rounded-lg hover:bg-base-300/50 transition-colors flex items-center gap-1.5 text-sm"
                id="my-trips-link"
              >
                <svg
                  xmlns="http://www.w3.org/2000/svg"
                  class="h-3.5 w-3.5"
                  fill="none"
                  viewBox="0 0 24 24"
                  stroke="currentColor"
                  stroke-width="2"
                >
                  <path
                    stroke-linecap="round"
                    stroke-linejoin="round"
                    d="M9 12h6m-6 4h6m2 5H7a2 2 0 01-2-2V5a2 2 0 012-2h5.586a1 1 0 01.707.293l5.414 5.414a1 1 0 01.293.707V19a2 2 0 01-2 2z"
                  />
                </svg>
                <span class="hidden sm:inline">My Trips</span>
              </.link>
              <%= if @current_user.role == "admin" do %>
                <.link
                  navigate={~p"/trips/new"}
                  class="px-3 py-1.5 rounded-lg hover:bg-base-300/50 transition-colors flex items-center gap-1.5 text-sm"
                >
                  <svg
                    xmlns="http://www.w3.org/2000/svg"
                    class="h-3.5 w-3.5"
                    fill="none"
                    viewBox="0 0 24 24"
                    stroke="currentColor"
                    stroke-width="2"
                  >
                    <path stroke-linecap="round" stroke-linejoin="round" d="M12 4v16m8-8H4" />
                  </svg>
                  <span class="hidden sm:inline">Create</span>
                </.link>
              <% end %>

              <.link
                navigate={~p"/profile/edit"}
                class="px-3 py-1.5 rounded-lg hover:bg-base-300/50 transition-colors flex items-center gap-1.5 text-sm"
              >
                <svg
                  xmlns="http://www.w3.org/2000/svg"
                  class="h-3.5 w-3.5"
                  fill="none"
                  viewBox="0 0 24 24"
                  stroke="currentColor"
                  stroke-width="2"
                >
                  <path
                    stroke-linecap="round"
                    stroke-linejoin="round"
                    d="M16 7a4 4 0 11-8 0 4 4 0 018 0zM12 14a7 7 0 00-7 7h14a7 7 0 00-7-7z"
                  />
                </svg>
                <span class="hidden sm:inline">Profile</span>
              </.link>
              <div class="mx-1"><.theme_toggle /></div>

              <.link
                href={~p"/logout"}
                method="delete"
                class="px-3 py-1.5 rounded-lg hover:bg-error/10 text-error transition-colors flex items-center gap-1.5 text-sm"
              >
                <svg
                  xmlns="http://www.w3.org/2000/svg"
                  class="h-3.5 w-3.5"
                  fill="none"
                  viewBox="0 0 24 24"
                  stroke="currentColor"
                  stroke-width="2"
                >
                  <path
                    stroke-linecap="round"
                    stroke-linejoin="round"
                    d="M17 16l4-4m0 0l-4-4m4 4H7m6 4v1a3 3 0 01-3 3H6a3 3 0 01-3-3V7a3 3 0 013-3h4a3 3 0 013 3v1"
                  />
                </svg>
                <span class="hidden sm:inline">Logout</span>
              </.link>
            <% else %>
              <div class="mr-1"><.theme_toggle /></div>

              <.link
                href={~p"/login"}
                class="px-3 py-1.5 rounded-lg hover:bg-base-300/50 transition-colors text-sm"
              >
                Login
              </.link>
              <.link
                href={~p"/register"}
                class="px-3 py-1.5 rounded-lg bg-primary text-primary-content hover:opacity-90 transition-opacity text-sm font-medium"
              >
                Register
              </.link>
            <% end %>
          </nav>
        </div>
      </div>
    </header>

    <main class="min-h-screen bg-base-100">{render_slot(@inner_block)}</main>
    <.flash_group flash={@flash} />
    """
  end

  @doc """
  Shows the flash group with standard titles and content.

  ## Examples

      <.flash_group flash={@flash} />
  """
  attr :flash, :map, required: true, doc: "the map of flash messages"
  attr :id, :string, default: "flash-group", doc: "the optional id of flash container"

  def flash_group(assigns) do
    ~H"""
    <div id={@id} aria-live="polite">
      <.flash kind={:info} flash={@flash} /> <.flash kind={:error} flash={@flash} />
      <.flash
        id="client-error"
        kind={:error}
        title={gettext("We can't find the internet")}
        phx-disconnected={show(".phx-client-error #client-error") |> JS.remove_attribute("hidden")}
        phx-connected={hide("#client-error") |> JS.set_attribute({"hidden", ""})}
        hidden
      >
        {gettext("Attempting to reconnect")}
        <.icon name="hero-arrow-path" class="ml-1 size-3 motion-safe:animate-spin" />
      </.flash>

      <.flash
        id="server-error"
        kind={:error}
        title={gettext("Something went wrong!")}
        phx-disconnected={show(".phx-server-error #server-error") |> JS.remove_attribute("hidden")}
        phx-connected={hide("#server-error") |> JS.set_attribute({"hidden", ""})}
        hidden
      >
        {gettext("Attempting to reconnect")}
        <.icon name="hero-arrow-path" class="ml-1 size-3 motion-safe:animate-spin" />
      </.flash>
    </div>
    """
  end

  @doc """
  Provides dark vs light theme toggle based on themes defined in app.css.

  See <head> in root.html.heex which applies the theme before page load.
  """
  def theme_toggle(assigns) do
    ~H"""
    <div class="relative flex items-center border border-base-300/50 bg-base-300/30 rounded-full p-0.5 h-7">
      <div class="absolute w-1/3 h-[calc(100%-4px)] rounded-full bg-base-content/10 left-0.5 [[data-theme=light]_&]:left-1/3 [[data-theme=dark]_&]:left-2/3 transition-all duration-200" />
      <button
        class="flex items-center justify-center p-1 cursor-pointer w-6 relative z-10"
        phx-click={JS.dispatch("phx:set-theme")}
        data-phx-theme="system"
        title="System"
      >
        <.icon
          name="hero-computer-desktop-micro"
          class="size-3 opacity-50 hover:opacity-100 transition-opacity"
        />
      </button>
      <button
        class="flex items-center justify-center p-1 cursor-pointer w-6 relative z-10"
        phx-click={JS.dispatch("phx:set-theme")}
        data-phx-theme="light"
        title="Light"
      >
        <.icon name="hero-sun-micro" class="size-3 opacity-50 hover:opacity-100 transition-opacity" />
      </button>
      <button
        class="flex items-center justify-center p-1 cursor-pointer w-6 relative z-10"
        phx-click={JS.dispatch("phx:set-theme")}
        data-phx-theme="dark"
        title="Dark"
      >
        <.icon name="hero-moon-micro" class="size-3 opacity-50 hover:opacity-100 transition-opacity" />
      </button>
    </div>
    """
  end
end
