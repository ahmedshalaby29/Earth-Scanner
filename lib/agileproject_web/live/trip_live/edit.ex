defmodule AgileprojectWeb.TripLive.Edit do
  use AgileprojectWeb, :live_view

  alias Agileproject.Trips

  on_mount {AgileprojectWeb.UserAuth, :ensure_authenticated}

  @impl true
  def mount(%{"id" => id}, _session, socket) do
    current_user = socket.assigns.current_user

    if current_user.role != "admin" do
      {:ok,
       socket
       |> put_flash(:error, "You are not authorized to edit trips.")
       |> redirect(to: ~p"/trips")}
    else
      try do
        trip = Trips.get_admin_trip!(id, current_user.id)

        # Check if trip has already taken place
        today = Date.utc_today()

        if Date.compare(trip.departure_date, today) != :gt do
          {:ok,
           socket
           |> put_flash(:error, "Cannot edit trip that has already taken place.")
           |> redirect(to: ~p"/trips/#{trip.id}")}
        else
          {:ok,
           socket
           |> assign(:page_title, "Edit Trip")
           |> assign(:current_user, current_user)
           |> assign(:trip, trip)
           |> assign(:form, to_form(Trips.change_trip(trip)))
           |> assign(:recommended_price, nil)
           |> allow_upload(:main_picture,
             accept: ~w(.jpg .jpeg .png .gif),
             max_entries: 1,
             max_file_size: 5_000_000
           )
           |> allow_upload(:additional_pictures,
             accept: ~w(.jpg .jpeg .png .gif),
             max_entries: 20,
             max_file_size: 5_000_000
           )}
        end
      rescue
        Ecto.NoResultsError ->
          {:ok,
           socket
           |> put_flash(:error, "You are not authorized to edit this trip.")
           |> redirect(to: ~p"/trips")}
      end
    end
  end

  @impl true
  def handle_event("validate", %{"trip" => trip_params}, socket) do
    trip_params = prepare_trip_params(trip_params)

    changeset =
      socket.assigns.trip
      |> Trips.change_trip(trip_params)
      |> Map.put(:action, :validate)

    {:noreply, assign(socket, :form, to_form(changeset))}
  end

  @impl true
  def handle_event("save", %{"trip" => trip_params}, socket) do
    current_user = socket.assigns.current_user
    trip = socket.assigns.trip
    trip_params = prepare_trip_params(trip_params)

    # Validate uploads before processing
    additional_pictures_count = length(socket.assigns.uploads.additional_pictures.entries)
    main_picture_errors = socket.assigns.uploads.main_picture.errors
    additional_pictures_errors = socket.assigns.uploads.additional_pictures.errors

    # Check for entry-level errors
    main_picture_entry_errors =
      Enum.flat_map(socket.assigns.uploads.main_picture.entries, fn entry ->
        upload_errors(socket.assigns.uploads.main_picture, entry)
      end)

    additional_pictures_entry_errors =
      Enum.flat_map(socket.assigns.uploads.additional_pictures.entries, fn entry ->
        upload_errors(socket.assigns.uploads.additional_pictures, entry)
      end)

    all_errors =
      main_picture_errors ++
        additional_pictures_errors ++
        main_picture_entry_errors ++ additional_pictures_entry_errors

    cond do
      additional_pictures_count > 10 ->
        {:noreply,
         socket
         |> put_flash(
           :error,
           "Too many additional pictures selected. Maximum 10 pictures allowed."
         )
         |> assign(:form, to_form(Trips.change_trip(trip, trip_params)))}

      length(all_errors) > 0 ->
        error_message =
          all_errors
          |> Enum.map(&upload_error_to_string/1)
          |> Enum.join(", ")

        {:noreply,
         socket
         |> put_flash(:error, "Upload errors: #{error_message}")
         |> assign(:form, to_form(Trips.change_trip(trip, trip_params)))}

      true ->
        # Handle main picture upload (only if new one is uploaded)
        main_picture_path =
          consume_uploaded_entries(socket, :main_picture, fn %{path: path}, entry ->
            handle_file_upload(path, entry, current_user.id, "main")
          end)
          |> List.first()

        # Handle additional pictures upload
        additional_pictures_paths =
          consume_uploaded_entries(socket, :additional_pictures, fn %{path: path}, entry ->
            handle_file_upload(path, entry, current_user.id, "additional")
          end)

        trip_params =
          trip_params
          |> maybe_put_main_picture(main_picture_path, trip.main_picture)
          |> maybe_put_additional_pictures(additional_pictures_paths, trip.additional_pictures)

        # Ensure admin_id is preserved
        trip_params = Map.put(trip_params, "admin_id", trip.admin_id)

        case Trips.update_trip(trip, trip_params) do
          {:ok, updated_trip} ->
            {:noreply,
             socket
             |> put_flash(:info, "Trip updated successfully")
             |> push_navigate(to: ~p"/trips/#{updated_trip.id}")}

          {:error, %Ecto.Changeset{} = changeset} ->
            {:noreply, assign(socket, :form, to_form(changeset))}
        end
    end
  end

  @impl true
  def handle_event("cancel_upload", %{"ref" => ref, "upload" => upload_name}, socket) do
    upload_atom = String.to_existing_atom(upload_name)
    {:noreply, cancel_upload(socket, upload_atom, ref)}
  end

  @impl true
  def handle_event("recommend_price", %{"trip" => trip_params}, socket) do
    trip_params = prepare_trip_params(trip_params)

    # Calculate duration from dates
    duration_days =
      case {trip_params["departure_date"], trip_params["arrival_date"]} do
        {%Date{} = dep, %Date{} = arr} ->
          Date.diff(arr, dep)

        _ ->
          nil
      end

    transportation_mean = trip_params["transportation_mean"]

    recommended_price =
      if duration_days && transportation_mean && transportation_mean != "" do
        # Exclude the current trip being edited from the recommendation
        case Trips.get_recommended_price(
               transportation_mean,
               duration_days,
               socket.assigns.trip.id
             ) do
          # No similar trips found
          nil -> false
          # Return the recommended price
          price -> price
        end
      else
        # Missing required fields
        false
      end

    {:noreply, assign(socket, :recommended_price, recommended_price)}
  end

  defp prepare_trip_params(params) do
    params
    |> parse_datetime_fields()
    |> convert_numeric_fields()
  end

  defp parse_datetime_fields(params) do
    params
    |> parse_date("departure_date")
    |> parse_date("arrival_date")
  end

  defp parse_date(params, field) do
    case params[field] do
      date_str when is_binary(date_str) and date_str != "" ->
        case Date.from_iso8601(date_str) do
          {:ok, date} ->
            Map.put(params, field, date)

          {:error, _} ->
            params
        end

      _ ->
        params
    end
  end

  defp convert_numeric_fields(params) do
    params
    |> convert_to_decimal("price")
    |> convert_to_decimal("co2_degree")
    |> convert_to_integer("available_tickets")
  end

  defp convert_to_decimal(params, field) do
    case params[field] do
      value when is_binary(value) and value != "" ->
        case Decimal.parse(value) do
          {decimal, _} -> Map.put(params, field, decimal)
          :error -> params
        end

      _ ->
        params
    end
  end

  defp convert_to_integer(params, field) do
    case params[field] do
      value when is_binary(value) and value != "" ->
        case Integer.parse(value) do
          {int, _} -> Map.put(params, field, int)
          :error -> params
        end

      _ ->
        params
    end
  end

  defp handle_file_upload(temp_path, entry, user_id, type) do
    upload_dir = Path.join([:code.priv_dir(:agileproject), "static", "uploads", "trips"])
    File.mkdir_p!(upload_dir)

    timestamp = System.system_time(:second)
    filename = "#{user_id}_#{type}_#{timestamp}_#{entry.client_name}"
    dest_path = Path.join(upload_dir, filename)

    File.cp!(temp_path, dest_path)

    "/uploads/trips/#{filename}"
  end

  defp maybe_put_main_picture(params, nil, existing_picture),
    do: Map.put(params, "main_picture", existing_picture)

  defp maybe_put_main_picture(params, path, _existing_picture),
    do: Map.put(params, "main_picture", path)

  defp maybe_put_additional_pictures(params, [], existing_pictures),
    do: Map.put(params, "additional_pictures", existing_pictures || [])

  defp maybe_put_additional_pictures(params, new_paths, existing_pictures) do
    all_pictures = (existing_pictures || []) ++ new_paths
    Map.put(params, "additional_pictures", all_pictures)
  end

  def upload_error_to_string(:too_large), do: "File is too large (max 5MB)"

  def upload_error_to_string(:too_many_files),
    do: "Too many files selected (max 10 additional pictures allowed)"

  def upload_error_to_string(:not_accepted),
    do: "File type not accepted (only jpg, jpeg, png, gif)"

  def upload_error_to_string(error), do: "Upload error: #{inspect(error)}"
end
