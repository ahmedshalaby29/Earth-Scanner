defmodule AgileprojectWeb.ProfileLive.Edit do
  use AgileprojectWeb, :live_view

  alias Agileproject.Accounts
  alias Agileproject.Accounts.User

  on_mount {AgileprojectWeb.UserAuth, :ensure_authenticated}

  @impl true
  def mount(_params, _session, socket) do
    user = socket.assigns.current_user
    changeset = Accounts.change_user_profile(user)
    loyalty_points = user.loyalty_points || 0

    socket =
      socket
      |> assign(:page_title, "Edit Profile")
      |> assign(:user, user)
      |> assign(:loyalty_points, loyalty_points)
      |> assign(:form, to_form(changeset))
      |> assign(:uploading, false)
      |> allow_upload(:profile_picture,
        accept: ~w(.jpg .jpeg .png .gif),
        max_entries: 1,
        max_file_size: 5_000_000
      )

    {:ok, socket}
  end

  @impl true
  def handle_params(_params, _url, socket) do
    {:noreply, socket}
  end

  @impl true
  def handle_event("validate", %{"user" => user_params}, socket) do
    require Logger
    Logger.info("Validate event received with params: #{inspect(user_params)}")

    changeset =
      socket.assigns.user
      |> User.profile_update_changeset(user_params)
      |> Map.put(:action, :validate)

    {:noreply, assign(socket, form: to_form(changeset))}
  end

  def handle_event("validate", params, socket) do
    require Logger
    Logger.warning("Validate event received with unexpected params: #{inspect(params)}")
    {:noreply, socket}
  end

  def handle_event("save", params, socket) do
    require Logger
    Logger.info("=== SAVE EVENT TRIGGERED ===")
    Logger.info("Save event received with all params: #{inspect(params)}")
    Logger.info("User ID: #{socket.assigns.user.id}")

    # Extract user params - handle both nested and flat structures
    user_params =
      case params do
        %{"user" => user_data} ->
          Logger.info("Found nested user params")
          user_data

        other ->
          Logger.warning("Save event params not in expected format. Got: #{inspect(other)}")
          # Try to extract supported fields directly
          # Preserve empty strings if fields are present but empty (for validation)
          permitted =
            ~w(username name last_name birthdate nationality address phone profile_picture)

          result = %{}

          Enum.reduce(permitted, result, fn key, acc ->
            if Map.has_key?(other, key) do
              Map.put(acc, key, Map.get(other, key) || "")
            else
              acc
            end
          end)
      end

    Logger.info("Extracted user_params: #{inspect(user_params)}")

    # Handle file upload if present (optional - user can update profile without image)
    {user_params, upload_error} =
      cond do
        # Check if there are uploaded entries (LiveView file upload)
        uploaded_entries(socket, :profile_picture) != [] ->
          require Logger
          Logger.info("Processing file upload...")

          file_urls =
            consume_uploaded_entries(socket, :profile_picture, fn %{path: path}, entry ->
              case handle_file_upload_from_path(path, entry, socket.assigns.user) do
                {:ok, file_url} ->
                  {:ok, file_url}

                {:error, reason} ->
                  require Logger
                  Logger.error("Failed to save image: #{inspect(reason)}")
                  {:postpone, :error}
              end
            end)

          case file_urls do
            [file_url] ->
              require Logger
              Logger.info("Image saved successfully: #{file_url}")
              {Map.put(user_params, "profile_picture", file_url), nil}

            [] ->
              # No files uploaded - this is fine, image upload is optional
              require Logger
              Logger.info("No image uploaded - continuing with profile update")
              {user_params, nil}

            _ ->
              # Upload failed - show error
              require Logger
              Logger.error("File upload failed")
              {user_params, "Failed to upload image. Please try again."}
          end

        # Fallback: check if file is in params (for multipart form submission)
        upload = user_params["profile_picture"] ->
          if is_struct(upload, Plug.Upload) do
            require Logger
            Logger.info("Processing file upload from params...")

            case handle_file_upload(upload, socket.assigns.user) do
              {:ok, file_url} ->
                require Logger
                Logger.info("Image saved successfully: #{file_url}")
                {Map.put(user_params, "profile_picture", file_url), nil}

              {:error, reason} ->
                require Logger
                Logger.error("Failed to save image: #{inspect(reason)}")
                {user_params, "Failed to upload image: #{inspect(reason)}"}
            end
          else
            # No file in params - this is fine, image upload is optional
            require Logger
            Logger.info("No image in params - continuing with profile update")
            {user_params, nil}
          end

        true ->
          # No upload attempted - this is fine, image upload is optional
          require Logger
          Logger.info("No image upload - user is updating profile without image")
          {user_params, nil}
      end

    # If there was an upload error, show it and return
    if upload_error do
      {:noreply,
       socket
       |> put_flash(:error, upload_error)
       |> assign(:uploading, false)}
    else
      # Update the user profile
      # Remove empty profile_picture if it's not a valid upload
      # If no image was uploaded, don't include profile_picture in params (keep existing)
      user_params =
        cond do
          # If profile_picture is empty string, remove it (don't update)
          user_params["profile_picture"] == "" ->
            require Logger
            Logger.info("Removing empty profile_picture from params - keeping existing image")
            Map.delete(user_params, "profile_picture")

          # If profile_picture is not set at all, remove it (don't update)
          !Map.has_key?(user_params, "profile_picture") ->
            require Logger
            Logger.info("No profile_picture in params - keeping existing image")
            user_params

          # If it's a Plug.Upload struct that failed, remove it
          is_struct(user_params["profile_picture"], Plug.Upload) ->
            require Logger
            Logger.info("Removing invalid Plug.Upload struct from params")
            Map.delete(user_params, "profile_picture")

          # Otherwise, keep it (it's a valid file URL)
          true ->
            user_params
        end

      require Logger

      Logger.info(
        "Calling update_user_profile with user_id: #{socket.assigns.user.id}, params: #{inspect(user_params)}"
      )

      case Accounts.update_user_profile(socket.assigns.user, user_params) do
        {:ok, user} ->
          require Logger
          Logger.info("Profile updated successfully for user: #{user.id}")

          {:noreply,
           socket
           |> put_flash(:info, "Profile updated successfully!")
           |> assign(:user, user)
           |> assign(:loyalty_points, user.loyalty_points || 0)
           |> assign(:uploading, false)
           |> assign(:form, to_form(Accounts.change_user_profile(user)))}

        {:error, %Ecto.Changeset{} = changeset} ->
          require Logger
          Logger.error("Failed to update profile. Changeset errors: #{inspect(changeset.errors)}")
          Logger.error("Changeset changes: #{inspect(changeset.changes)}")
          Logger.error("Changeset data: #{inspect(changeset.data)}")

          errors =
            Ecto.Changeset.traverse_errors(changeset, fn {msg, opts} ->
              Enum.reduce(opts, msg, fn {key, value}, acc ->
                String.replace(acc, "%{#{key}}", to_string(value))
              end)
            end)

          error_msg =
            Enum.map_join(errors, ", ", fn {_field, messages} ->
              List.first(messages)
            end)

          {:noreply,
           socket
           |> put_flash(:error, "Failed to update profile: #{error_msg}")
           |> assign(:uploading, false)
           |> assign(:form, to_form(changeset))}
      end
    end
  end

  def handle_event("cancel_upload", %{"ref" => ref}, socket) do
    {:noreply, cancel_upload(socket, :profile_picture, ref)}
  end

  def handle_event("change_email", params, socket) do
    require Logger
    Logger.info("change_email event received with params: #{inspect(params)}")

    # Extract only the email from params - ignore any other fields
    email = Map.get(params, "email", "")

    if email == "" do
      {:noreply,
       socket
       |> put_flash(:error, "Email cannot be empty")}
    else
      case Accounts.update_user_email(socket.assigns.user, email) do
        {:ok, updated_user} ->
          {:noreply,
           socket
           |> put_flash(:info, "Verification email sent. Please check your inbox.")
           |> assign(:user, updated_user)
           |> assign(:loyalty_points, updated_user.loyalty_points || 0)}

        {:error, %Ecto.Changeset{} = changeset} ->
          errors =
            Ecto.Changeset.traverse_errors(changeset, fn {msg, opts} ->
              Enum.reduce(opts, msg, fn {key, value}, acc ->
                String.replace(acc, "%{#{key}}", to_string(value))
              end)
            end)

          error_msg =
            Enum.map_join(errors, ", ", fn {_field, messages} ->
              List.first(messages)
            end)

          {:noreply, socket |> put_flash(:error, "Error: #{error_msg}")}
      end
    end
  end

  def handle_event("cancel", _, socket) do
    {:noreply, push_navigate(socket, to: ~p"/")}
  end

  def handle_event("change_password", params, socket) do
    old_password = params["old_password"]
    new_password = params["new_password"]
    password_confirmation = params["password_confirmation"]

    case Accounts.change_password(
           socket.assigns.user,
           old_password,
           %{
             "password" => new_password,
             "password_confirmation" => password_confirmation
           }
         ) do
      {:ok, _updated_user} ->
        {:noreply,
         socket
         |> put_flash(:info, "Password changed successfully!")
         |> push_navigate(to: ~p"/profile/edit")}

      {:error, :invalid_password} ->
        {:noreply,
         socket
         |> put_flash(:error, "Old password is incorrect")}

      {:error, %Ecto.Changeset{} = changeset} ->
        errors =
          Ecto.Changeset.traverse_errors(changeset, fn {msg, opts} ->
            Enum.reduce(opts, msg, fn {key, value}, acc ->
              String.replace(acc, "%{#{key}}", to_string(value))
            end)
          end)

        error_msg =
          Enum.map_join(errors, ", ", fn {field, messages} ->
            "#{field}: #{List.first(messages)}"
          end)

        {:noreply, socket |> put_flash(:error, "Error: #{error_msg}")}
    end
  end

  defp handle_file_upload(%Plug.Upload{} = upload, user) do
    require Logger

    # Create uploads directory if it doesn't exist
    uploads_dir =
      Path.join([:code.priv_dir(:agileproject), "static", "uploads", "profile_pictures"])

    Logger.info("Creating uploads directory: #{uploads_dir}")
    File.mkdir_p!(uploads_dir)

    # Verify source file exists
    if not File.exists?(upload.path) do
      Logger.error("Source file does not exist: #{upload.path}")
      {:error, "Source file not found"}
    else
      # Generate a unique filename
      ext = Path.extname(upload.filename)
      extension = if ext == "", do: ".jpg", else: ext
      filename = "#{user.id}_#{System.system_time(:second)}#{extension}"
      filepath = Path.join(uploads_dir, filename)

      Logger.info("Saving image to: #{filepath}")

      # Copy the file
      try do
        File.cp!(upload.path, filepath)

        # Verify file was saved
        if File.exists?(filepath) do
          file_size = File.stat!(filepath).size
          Logger.info("Image saved successfully. Size: #{file_size} bytes")
          {:ok, "/uploads/profile_pictures/#{filename}"}
        else
          Logger.error("File was not created at: #{filepath}")
          {:error, "File was not saved"}
        end
      rescue
        e ->
          Logger.error("Error saving file: #{inspect(e)}")
          {:error, Exception.message(e)}
      end
    end
  end

  defp handle_file_upload(_invalid, _user) do
    {:error, :invalid_upload}
  end

  defp handle_file_upload_from_path(path, entry, user) do
    require Logger

    # Create uploads directory if it doesn't exist
    uploads_dir =
      Path.join([:code.priv_dir(:agileproject), "static", "uploads", "profile_pictures"])

    Logger.info("Creating uploads directory: #{uploads_dir}")
    File.mkdir_p!(uploads_dir)

    # Verify source file exists
    if not File.exists?(path) do
      Logger.error("Source file does not exist: #{path}")
      {:error, "Source file not found"}
    else
      # Generate a unique filename
      ext = Path.extname(entry.client_name)
      extension = if ext == "", do: ".jpg", else: ext
      filename = "#{user.id}_#{System.system_time(:second)}#{extension}"
      filepath = Path.join(uploads_dir, filename)

      Logger.info("Saving image to: #{filepath}")

      # Copy the file
      try do
        File.cp!(path, filepath)

        # Verify file was saved
        if File.exists?(filepath) do
          file_size = File.stat!(filepath).size
          Logger.info("Image saved successfully. Size: #{file_size} bytes")
          {:ok, "/uploads/profile_pictures/#{filename}"}
        else
          Logger.error("File was not created at: #{filepath}")
          {:error, "File was not saved"}
        end
      rescue
        e ->
          Logger.error("Error saving file: #{inspect(e)}")
          {:error, Exception.message(e)}
      end
    end
  end
end
