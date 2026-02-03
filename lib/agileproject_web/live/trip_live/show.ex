defmodule AgileprojectWeb.TripLive.Show do
  use AgileprojectWeb, :live_view

  alias Agileproject.Trips
  alias AgileprojectWeb.TripViewHelpers

  on_mount {AgileprojectWeb.UserAuth, :ensure_authenticated}

  @impl true
  def mount(%{"id" => id}, _session, socket) do
    current_user = socket.assigns.current_user

    trip =
      case current_user.role do
        "admin" ->
          try do
            Trips.get_admin_trip!(id, current_user.id)
          rescue
            Ecto.NoResultsError ->
              # Admin trying to view another admin's trip
              {:error, :unauthorized}
          end

        _ ->
          # Regular user - catch error for non-existent trip
          try do
            Trips.get_trip!(id)
          rescue
            Ecto.NoResultsError ->
              {:error, :not_found}
          end
      end

    # Handle error cases
    case trip do
      {:error, :unauthorized} ->
        {:ok,
         socket
         |> put_flash(:error, "You are not authorized to view this trip.")
         |> redirect(to: ~p"/trips")}

      {:error, :not_found} ->
        {:ok,
         socket
         |> assign(:page_title, "Trip Not Found")
         |> assign(:trip_not_found, true)}

      _trip ->
        gallery_images =
          [trip.main_picture | trip.additional_pictures || []]
          |> Enum.filter(& &1)

        gallery_placeholder = TripViewHelpers.placeholder_for_transport(trip.transportation_mean)

        # Check if trip can be edited (admin is creator and trip hasn't taken place)
        can_edit =
          current_user.role == "admin" &&
            trip.admin_id == current_user.id &&
            Date.compare(trip.departure_date, Date.utc_today()) == :gt

        # Check if trip can be deleted (admin is creator and trip hasn't taken place)
        can_delete =
          current_user.role == "admin" &&
            trip.admin_id == current_user.id &&
            Date.compare(trip.departure_date, Date.utc_today()) == :gt

        # Check if user can purchase tickets (regular user and trip is in the future)
        can_purchase =
          current_user.role != "admin" &&
            Date.compare(trip.departure_date, Date.utc_today()) == :gt

        # Check if user already has a ticket for this trip
        has_ticket = Trips.user_has_ticket?(current_user, trip.id)
        user_ticket = Trips.get_user_ticket_for_trip(current_user, trip.id)

        # Check if user can return ticket (has ticket, trip hasn't departed, ticket not cancelled)
        can_return =
          has_ticket &&
            user_ticket != nil &&
            user_ticket.payment_status != "cancelled" &&
            Date.compare(trip.departure_date, Date.utc_today()) == :gt

        # Calculate available tickets
        available_tickets = trip.available_tickets - (trip.sold_tickets || 0)

        # Get similar trips for recommendations
        similar_trips = Trips.get_similar_trips(trip, current_user, 5)

        # Check if user can review this trip
        can_review = Trips.can_review_trip?(current_user, trip.id) == :ok
        existing_review = Trips.get_user_review_for_trip(current_user.id, trip.id)
        all_reviews = Trips.list_reviews_for_trip(trip.id)
        average_rating = Trips.calculate_average_rating(trip.id)
        review_count = Trips.count_reviews_for_trip(trip.id)

        # Get user's loyalty points
        user_loyalty_points = Trips.get_user_loyalty_points(current_user)

        # Initialize points redemption state
        points_to_redeem = 0
        final_price = calculate_final_price(trip.price, points_to_redeem)

        {:ok,
         socket
         |> assign(:page_title, "Trip Details")
         |> assign(:trip, trip)
         |> assign(:current_user, current_user)
         |> assign(:gallery_images, gallery_images)
         |> assign(:selected_image_index, 0)
         |> assign(:gallery_placeholder, gallery_placeholder)
         |> assign(:can_edit, can_edit)
         |> assign(:can_delete, can_delete)
         |> assign(:can_purchase, can_purchase)
         |> assign(:has_ticket, has_ticket)
         |> assign(:can_return, can_return)
         |> assign(:user_ticket, user_ticket)
         |> assign(:available_tickets, available_tickets)
         |> assign(:similar_trips, similar_trips)
         |> assign(:can_review, can_review)
         |> assign(:existing_review, existing_review)
         |> assign(:all_reviews, all_reviews)
         |> assign(:average_rating, average_rating)
         |> assign(:review_count, review_count)
         |> assign(:review_error, nil)
         |> assign(:editing_review_id, nil)
         |> assign(:trip_not_found, false)
         |> assign(:user_loyalty_points, user_loyalty_points)
         |> assign(:points_to_redeem, points_to_redeem)
         |> assign(:final_price, final_price)}
    end
  end

  @impl true
  def handle_event("prev_image", _params, socket) do
    count = length(socket.assigns.gallery_images)

    if count <= 1 do
      {:noreply, socket}
    else
      new_index = Integer.mod(socket.assigns.selected_image_index - 1, count)
      {:noreply, assign(socket, :selected_image_index, new_index)}
    end
  end

  @impl true
  def handle_event("next_image", _params, socket) do
    count = length(socket.assigns.gallery_images)

    if count <= 1 do
      {:noreply, socket}
    else
      new_index = Integer.mod(socket.assigns.selected_image_index + 1, count)
      {:noreply, assign(socket, :selected_image_index, new_index)}
    end
  end

  @impl true
  def handle_event("select_image", %{"index" => index}, socket) do
    count = length(socket.assigns.gallery_images)

    with {:ok, int_index} <- parse_index(index),
         true <- int_index in 0..(count - 1) do
      {:noreply, assign(socket, :selected_image_index, int_index)}
    else
      _ -> {:noreply, socket}
    end
  end

  @impl true
  def handle_event("redeem_points", _params, socket) do
    %{trip: trip, user_loyalty_points: available_points} = socket.assigns

    # Use all available points
    points_to_redeem = available_points
    final_price = calculate_final_price(trip.price, points_to_redeem)

    {:noreply,
     socket
     |> assign(:points_to_redeem, points_to_redeem)
     |> assign(:final_price, final_price)}
  end

  @impl true
  def handle_event("unredeem_points", _params, socket) do
    %{trip: trip} = socket.assigns

    # Reset to no redemption
    points_to_redeem = 0
    final_price = calculate_final_price(trip.price, points_to_redeem)

    {:noreply,
     socket
     |> assign(:points_to_redeem, points_to_redeem)
     |> assign(:final_price, final_price)}
  end

  @impl true
  def handle_event("purchase_ticket", _params, socket) do
    %{current_user: current_user, trip: trip, points_to_redeem: points_to_redeem} = socket.assigns

    attrs = %{
      "quantity" => 1,
      "points_to_redeem" => points_to_redeem
    }

    case Trips.purchase_ticket(current_user, trip.id, attrs) do
      {:ok, ticket} ->
        # Refresh trip data to show updated ticket count
        updated_trip = Trips.get_trip!(trip.id)
        available_tickets = updated_trip.available_tickets - (updated_trip.sold_tickets || 0)
        user_ticket = Trips.get_user_ticket_for_trip(current_user, updated_trip.id)

        can_return =
          user_ticket != nil &&
            user_ticket.payment_status != "cancelled" &&
            Date.compare(updated_trip.departure_date, Date.utc_today()) == :gt

        # Refresh user to get updated loyalty points
        alias Agileproject.Accounts
        updated_user = Accounts.get_user!(current_user.id)
        updated_loyalty_points = Trips.get_user_loyalty_points(updated_user)

        # Reset points redemption state
        final_price = calculate_final_price(updated_trip.price, 0)

        {:noreply,
         socket
         |> assign(:trip, updated_trip)
         |> assign(:available_tickets, available_tickets)
         |> assign(:has_ticket, true)
         |> assign(:can_return, can_return)
         |> assign(:user_ticket, user_ticket)
         |> assign(:current_user, updated_user)
         |> assign(:user_loyalty_points, updated_loyalty_points)
         |> assign(:points_to_redeem, 0)
         |> assign(:final_price, final_price)
         |> put_flash(
           :info,
           "Ticket purchased successfully! Booking reference: #{ticket.booking_reference}"
         )}

      {:error, reason} ->
        {:noreply,
         socket
         |> put_flash(:error, "Purchase failed: #{reason}")}
    end
  end

  @impl true
  def handle_event("return_ticket", _params, socket) do
    %{current_user: current_user, user_ticket: user_ticket} = socket.assigns

    case Trips.return_ticket(current_user, user_ticket.id) do
      {:ok, _returned_ticket} ->
        # Refresh trip data to show updated ticket count
        updated_trip = Trips.get_trip!(socket.assigns.trip.id)
        available_tickets = updated_trip.available_tickets - (updated_trip.sold_tickets || 0)

        # Refresh user to get updated loyalty points
        alias Agileproject.Accounts
        updated_user = Accounts.get_user!(current_user.id)
        updated_loyalty_points = Trips.get_user_loyalty_points(updated_user)

        # Reset points redemption state since points may have changed
        final_price = calculate_final_price(updated_trip.price, 0)

        {:noreply,
         socket
         |> assign(:trip, updated_trip)
         |> assign(:available_tickets, available_tickets)
         |> assign(:has_ticket, false)
         |> assign(:can_return, false)
         |> assign(:user_ticket, nil)
         |> assign(:current_user, updated_user)
         |> assign(:user_loyalty_points, updated_loyalty_points)
         |> assign(:points_to_redeem, 0)
         |> assign(:final_price, final_price)
         |> put_flash(:info, "Ticket returned successfully! Refund issued.")}

      {:error, reason} ->
        {:noreply,
         socket
         |> put_flash(:error, "Return failed: #{reason}")}
    end
  end

  @impl true
  def handle_event("submit_review", %{"rating" => rating, "review_text" => review_text}, socket) do
    %{current_user: current_user, trip: trip} = socket.assigns

    attrs = %{
      "rating" => rating,
      "review_text" => String.trim(review_text)
    }

    case Trips.create_review(current_user, trip.id, attrs) do
      {:ok, _review} ->
        # Refresh reviews and average rating
        all_reviews = Trips.list_reviews_for_trip(trip.id)
        existing_review = Trips.get_user_review_for_trip(current_user.id, trip.id)
        average_rating = Trips.calculate_average_rating(trip.id)
        review_count = Trips.count_reviews_for_trip(trip.id)

        {:noreply,
         socket
         |> assign(:all_reviews, all_reviews)
         |> assign(:existing_review, existing_review)
         |> assign(:average_rating, average_rating)
         |> assign(:review_count, review_count)
         |> assign(:can_review, false)
         |> assign(:review_error, nil)
         |> assign(:editing_review_id, nil)
         |> put_flash(:info, "Review submitted successfully!")}

      {:error, %Ecto.Changeset{} = changeset} ->
        errors = changeset_errors_to_string(changeset)

        {:noreply,
         socket
         |> assign(:review_error, "Failed to submit review: #{errors}")
         |> put_flash(:error, "Failed to submit review: #{errors}")}

      {:error, reason} ->
        {:noreply,
         socket
         |> assign(:review_error, "Failed to submit review: #{reason}")
         |> put_flash(:error, "Failed to submit review: #{reason}")}
    end
  end

  @impl true
  def handle_event("edit_review", %{"review_id" => review_id}, socket) do
    %{current_user: current_user} = socket.assigns

    review = Trips.get_review!(review_id)

    if review.user_id == current_user.id do
      {:noreply, assign(socket, :editing_review_id, String.to_integer(review_id))}
    else
      {:noreply,
       socket
       |> put_flash(:error, "You can only edit your own reviews")}
    end
  end

  @impl true
  def handle_event("cancel_edit_review", _params, socket) do
    {:noreply, assign(socket, :editing_review_id, nil)}
  end

  @impl true
  def handle_event(
        "update_review",
        %{"review_id" => review_id, "rating" => rating, "review_text" => review_text},
        socket
      ) do
    %{current_user: current_user, trip: trip} = socket.assigns

    attrs = %{
      "rating" => rating,
      "review_text" => String.trim(review_text)
    }

    case Trips.update_review(current_user, review_id, attrs) do
      {:ok, _review} ->
        # Refresh reviews and average rating
        all_reviews = Trips.list_reviews_for_trip(trip.id)
        existing_review = Trips.get_user_review_for_trip(current_user.id, trip.id)
        average_rating = Trips.calculate_average_rating(trip.id)
        review_count = Trips.count_reviews_for_trip(trip.id)

        {:noreply,
         socket
         |> assign(:all_reviews, all_reviews)
         |> assign(:existing_review, existing_review)
         |> assign(:average_rating, average_rating)
         |> assign(:review_count, review_count)
         |> assign(:editing_review_id, nil)
         |> put_flash(:info, "Review updated successfully!")}

      {:error, %Ecto.Changeset{} = changeset} ->
        errors = changeset_errors_to_string(changeset)

        {:noreply,
         socket
         |> assign(:review_error, "Failed to update review: #{errors}")
         |> put_flash(:error, "Failed to update review: #{errors}")}

      {:error, reason} ->
        {:noreply,
         socket
         |> assign(:review_error, "Failed to update review: #{reason}")
         |> put_flash(:error, "Failed to update review: #{reason}")}
    end
  end

  @impl true
  def handle_event("delete_review", %{"review_id" => review_id}, socket) do
    %{current_user: current_user, trip: trip} = socket.assigns

    case Trips.delete_review(current_user, review_id) do
      {:ok, _review} ->
        # Refresh reviews and average rating
        all_reviews = Trips.list_reviews_for_trip(trip.id)
        existing_review = Trips.get_user_review_for_trip(current_user.id, trip.id)
        average_rating = Trips.calculate_average_rating(trip.id)
        review_count = Trips.count_reviews_for_trip(trip.id)

        {:noreply,
         socket
         |> assign(:all_reviews, all_reviews)
         |> assign(:existing_review, existing_review)
         |> assign(:average_rating, average_rating)
         |> assign(:review_count, review_count)
         |> assign(:can_review, Trips.can_review_trip?(current_user, trip.id) == :ok)
         |> put_flash(:info, "Review deleted successfully!")}

      {:error, reason} ->
        {:noreply,
         socket
         |> put_flash(:error, "Failed to delete review: #{reason}")}
    end
  end

  @impl true
  def handle_event("delete", _params, socket) do
    trip = socket.assigns.trip
    current_user = socket.assigns.current_user

    # Verify authorization and date check again (defense in depth)
    can_delete =
      current_user.role == "admin" &&
        trip.admin_id == current_user.id &&
        Date.compare(trip.departure_date, Date.utc_today()) == :gt

    if can_delete do
      case Trips.delete_trip(trip) do
        {:ok, _deleted_trip} ->
          {:noreply,
           socket
           |> put_flash(:info, "Trip deleted successfully")
           |> push_navigate(to: ~p"/trips")}

        {:error, _changeset} ->
          {:noreply,
           socket
           |> put_flash(:error, "Failed to delete trip")}
      end
    else
      {:noreply,
       socket
       |> put_flash(
         :error,
         "You are not authorized to delete this trip or the trip has already taken place"
       )
       |> push_navigate(to: ~p"/trips")}
    end
  end

  defp parse_index(index) when is_integer(index), do: {:ok, index}

  defp parse_index(index) when is_binary(index) do
    case Integer.parse(index) do
      {int, _} -> {:ok, int}
      :error -> :error
    end
  end

  defp parse_index(_), do: :error

  defp changeset_errors_to_string(changeset) do
    Ecto.Changeset.traverse_errors(changeset, fn {msg, opts} ->
      Enum.reduce(opts, msg, fn {key, value}, acc ->
        String.replace(acc, "%{#{key}}", to_string(value))
      end)
    end)
    |> Enum.map_join(", ", fn {field, messages} ->
      "#{field}: #{List.first(messages)}"
    end)
  end

  defp calculate_final_price(trip_price, points_to_redeem) do
    discount = Decimal.new(points_to_redeem)
    Decimal.max(Decimal.sub(trip_price, discount), Decimal.new("0"))
  end
end
