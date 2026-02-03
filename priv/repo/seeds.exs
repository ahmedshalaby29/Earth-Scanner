# Script for populating the database. You can run it as:
#
#     mix run priv/repo/seeds.exs
#
# Inside the script, you can read and write to any of your
# repositories directly:
#
#     Agileproject.Repo.insert!(%Agileproject.SomeSchema{})
#
# We recommend using the bang functions (`insert!`, `update!`
# and so on) as they will fail if something goes wrong.

alias Agileproject.{Accounts, Trips, Repo}
alias Agileproject.Accounts.User
alias Agileproject.Trips.{Trip, Ticket, Review}
alias Decimal
import Ecto.Query

# Get admin secret code from environment or use default
admin_secret_code = System.get_env("ADMIN_SECRET_CODE") || "ADMIN_SECRET_CODE"

IO.puts("🌱 Starting database seeding...")

# Clear existing data (optional - comment out if you want to keep existing data)
IO.puts("🗑️  Clearing existing data...")
Repo.delete_all(Review)
Repo.delete_all(Ticket)
Repo.delete_all(Trip)
Repo.delete_all(User)

# ============================================
# CREATE ADMIN USERS
# ============================================
IO.puts("👑 Creating admin users...")

admin1_attrs = %{
  "username" => "admin",
  "email" => "admin@earthscanner.com",
  "password" => "AdminPass123!",
  "password_confirmation" => "AdminPass123!",
  "name" => "Admin",
  "last_name" => "User",
  "birthdate" => ~D[1985-01-15],
  "nationality" => "American",
  "address" => "123 Admin Street, New York, NY 10001",
  "phone" => "+1-555-0100"
}

{:ok, admin1} = Accounts.register_admin(admin1_attrs, admin_secret_code)
IO.puts("  ✓ Created admin: #{admin1.email}")

admin2_attrs = %{
  "username" => "admin2",
  "email" => "admin2@earthscanner.com",
  "password" => "AdminPass123!",
  "password_confirmation" => "AdminPass123!",
  "name" => "Sarah",
  "last_name" => "Johnson",
  "birthdate" => ~D[1990-03-20],
  "nationality" => "British",
  "address" => "456 Admin Avenue, London, UK",
  "phone" => "+44-20-7946-0958"
}

{:ok, admin2} = Accounts.register_admin(admin2_attrs, admin_secret_code)
IO.puts("  ✓ Created admin: #{admin2.email}")

# ============================================
# CREATE REGULAR USERS
# ============================================
IO.puts("👤 Creating regular users...")

users_data = [
  %{
    "username" => "john_doe",
    "email" => "john.doe@example.com",
    "password" => "UserPass123!",
    "password_confirmation" => "UserPass123!",
    "name" => "John",
    "last_name" => "Doe",
    "birthdate" => ~D[1992-05-10],
    "nationality" => "American",
    "address" => "789 Main St, Los Angeles, CA 90001",
    "phone" => "+1-555-0200"
  },
  %{
    "username" => "jane_smith",
    "email" => "jane.smith@example.com",
    "password" => "UserPass123!",
    "password_confirmation" => "UserPass123!",
    "name" => "Jane",
    "last_name" => "Smith",
    "birthdate" => ~D[1995-07-22],
    "nationality" => "Canadian",
    "address" => "321 Oak Avenue, Toronto, ON M5H 2N2",
    "phone" => "+1-416-555-0300"
  },
  %{
    "username" => "maria_garcia",
    "email" => "maria.garcia@example.com",
    "password" => "UserPass123!",
    "password_confirmation" => "UserPass123!",
    "name" => "Maria",
    "last_name" => "Garcia",
    "birthdate" => ~D[1988-11-30],
    "nationality" => "Spanish",
    "address" => "654 Calle Mayor, Madrid, Spain 28012",
    "phone" => "+34-91-555-0400"
  },
  %{
    "username" => "pierre_dupont",
    "email" => "pierre.dupont@example.com",
    "password" => "UserPass123!",
    "password_confirmation" => "UserPass123!",
    "name" => "Pierre",
    "last_name" => "Dupont",
    "birthdate" => ~D[1993-09-15],
    "nationality" => "French",
    "address" => "987 Rue de la Paix, Paris, France 75001",
    "phone" => "+33-1-55-0500"
  },
  %{
    "username" => "luca_rossi",
    "email" => "luca.rossi@example.com",
    "password" => "UserPass123!",
    "password_confirmation" => "UserPass123!",
    "name" => "Luca",
    "last_name" => "Rossi",
    "birthdate" => ~D[1991-12-05],
    "nationality" => "Italian",
    "address" => "147 Via Roma, Rome, Italy 00100",
    "phone" => "+39-06-555-0600"
  }
]

users = Enum.map(users_data, fn user_attrs ->
  {:ok, user} = Accounts.register_user(user_attrs)
  IO.puts("  ✓ Created user: #{user.email}")
  user
end)

# ============================================
# CREATE TRIPS
# ============================================
IO.puts("✈️  Creating trips...")

today = Date.utc_today()

# Upcoming trips
upcoming_trips_data = [
  # Plane trips
  %{
    "source_city" => "Paris",
    "destination_city" => "London",
    "departure_date" => Date.add(today, 7),
    "arrival_date" => Date.add(today, 7),
    "price" => "150.00",
    "co2_degree" => "95.0",
    "transportation_mean" => "plane",
    "available_tickets" => 200,
    "admin_id" => admin1.id
  },
  %{
    "source_city" => "New York",
    "destination_city" => "Los Angeles",
    "departure_date" => Date.add(today, 14),
    "arrival_date" => Date.add(today, 14),
    "price" => "350.00",
    "co2_degree" => "450.0",
    "transportation_mean" => "plane",
    "available_tickets" => 300,
    "admin_id" => admin1.id
  },
  %{
    "source_city" => "Berlin",
    "destination_city" => "Rome",
    "departure_date" => Date.add(today, 21),
    "arrival_date" => Date.add(today, 21),
    "price" => "180.00",
    "co2_degree" => "120.0",
    "transportation_mean" => "plane",
    "available_tickets" => 150,
    "admin_id" => admin2.id
  },
  # Train trips
  %{
    "source_city" => "Paris",
    "destination_city" => "Brussels",
    "departure_date" => Date.add(today, 5),
    "arrival_date" => Date.add(today, 5),
    "price" => "45.00",
    "co2_degree" => "14.0",
    "transportation_mean" => "train",
    "available_tickets" => 500,
    "admin_id" => admin1.id
  },
  %{
    "source_city" => "Madrid",
    "destination_city" => "Barcelona",
    "departure_date" => Date.add(today, 10),
    "arrival_date" => Date.add(today, 10),
    "price" => "65.00",
    "co2_degree" => "18.0",
    "transportation_mean" => "train",
    "available_tickets" => 400,
    "admin_id" => admin2.id
  },
  %{
    "source_city" => "Vienna",
    "destination_city" => "Budapest",
    "departure_date" => Date.add(today, 12),
    "arrival_date" => Date.add(today, 12),
    "price" => "55.00",
    "co2_degree" => "12.0",
    "transportation_mean" => "train",
    "available_tickets" => 350,
    "admin_id" => admin1.id
  },
  # Bus trips
  %{
    "source_city" => "Amsterdam",
    "destination_city" => "Brussels",
    "departure_date" => Date.add(today, 3),
    "arrival_date" => Date.add(today, 3),
    "price" => "25.00",
    "co2_degree" => "8.5",
    "transportation_mean" => "bus",
    "available_tickets" => 50,
    "admin_id" => admin1.id
  },
  %{
    "source_city" => "Prague",
    "destination_city" => "Vienna",
    "departure_date" => Date.add(today, 8),
    "arrival_date" => Date.add(today, 8),
    "price" => "35.00",
    "co2_degree" => "10.0",
    "transportation_mean" => "bus",
    "available_tickets" => 45,
    "admin_id" => admin2.id
  },
  %{
    "source_city" => "Florence",
    "destination_city" => "Rome",
    "departure_date" => Date.add(today, 15),
    "arrival_date" => Date.add(today, 15),
    "price" => "30.00",
    "co2_degree" => "9.0",
    "transportation_mean" => "bus",
    "available_tickets" => 40,
    "admin_id" => admin1.id
  }
]

upcoming_trips = Enum.map(upcoming_trips_data, fn trip_attrs ->
  {:ok, trip} = Trips.create_trip(trip_attrs)
  IO.puts("  ✓ Created trip: #{trip.source_city} → #{trip.destination_city}")
  trip
end)

# Past trips (for reviews and history)
past_trips_data = [
  %{
    "source_city" => "London",
    "destination_city" => "Paris",
    "departure_date" => Date.add(today, -30),
    "arrival_date" => Date.add(today, -30),
    "price" => "140.00",
    "co2_degree" => "90.0",
    "transportation_mean" => "plane",
    "available_tickets" => 200,
    "sold_tickets" => 15,
    "admin_id" => admin1.id
  },
  %{
    "source_city" => "Barcelona",
    "destination_city" => "Madrid",
    "departure_date" => Date.add(today, -20),
    "arrival_date" => Date.add(today, -20),
    "price" => "60.00",
    "co2_degree" => "16.0",
    "transportation_mean" => "train",
    "available_tickets" => 400,
    "sold_tickets" => 25,
    "admin_id" => admin2.id
  },
  %{
    "source_city" => "Berlin",
    "destination_city" => "Prague",
    "departure_date" => Date.add(today, -15),
    "arrival_date" => Date.add(today, -15),
    "price" => "28.00",
    "co2_degree" => "8.0",
    "transportation_mean" => "bus",
    "available_tickets" => 50,
    "sold_tickets" => 8,
    "admin_id" => admin1.id
  }
]

past_trips = Enum.map(past_trips_data, fn trip_attrs ->
  # For past trips, we need to insert directly bypassing validation
  departure = trip_attrs["departure_date"]
  arrival = trip_attrs["arrival_date"]
  duration_days = Date.diff(arrival, departure)

  trip = %Trip{
    source_city: trip_attrs["source_city"],
    destination_city: trip_attrs["destination_city"],
    departure_date: departure,
    arrival_date: arrival,
    duration_days: duration_days,
    price: Decimal.new(trip_attrs["price"]),
    co2_degree: Decimal.new(trip_attrs["co2_degree"]),
    transportation_mean: trip_attrs["transportation_mean"],
    available_tickets: trip_attrs["available_tickets"],
    sold_tickets: trip_attrs["sold_tickets"],
    admin_id: trip_attrs["admin_id"]
  }

  inserted_trip = Repo.insert!(trip)
  IO.puts("  ✓ Created past trip: #{inserted_trip.source_city} → #{inserted_trip.destination_city}")
  inserted_trip
end)

_all_trips = upcoming_trips ++ past_trips

# ============================================
# CREATE TICKETS (for past trips)
# ============================================
IO.puts("🎫 Creating tickets...")

# Create some completed tickets for past trips so users can review them
Enum.each(past_trips, fn trip ->
  # Each user gets a ticket for the first past trip
  if trip == List.first(past_trips) do
    Enum.each(users, fn user ->
      ticket = %Ticket{
        user_id: user.id,
        trip_id: trip.id,
        quantity: 1,
        total_price: trip.price,
        payment_status: "completed",
        payment_method: "credit_card",
        payment_transaction_id: "TXN#{:rand.uniform(1000000)}",
        seat_numbers: ["A#{:rand.uniform(30)}"],
        booking_reference: "BRF#{:rand.uniform(100000)}",
        purchased_at: DateTime.add(DateTime.utc_now(), -35 * 86400, :second) |> DateTime.truncate(:second)
      }
      Repo.insert!(ticket)
    end)
    IO.puts("  ✓ Created tickets for trip: #{trip.source_city} → #{trip.destination_city}")
  end
end)

# ============================================
# CREATE REVIEWS
# ============================================
IO.puts("⭐ Creating reviews...")

# Get the first past trip and create reviews for it
review_trip = List.first(past_trips)

if review_trip do
  review_data = [
    %{user: Enum.at(users, 0), rating: 5, text: "Amazing trip! Everything was perfect."},
    %{user: Enum.at(users, 1), rating: 4, text: "Very good experience, would recommend."},
    %{user: Enum.at(users, 2), rating: 5, text: "Excellent service and comfortable journey."},
    %{user: Enum.at(users, 3), rating: 3, text: "It was okay, nothing special."},
    %{user: Enum.at(users, 4), rating: 4, text: "Good value for money."}
  ]

  Enum.each(review_data, fn %{user: user, rating: rating, text: text} ->
    # Check if user has a ticket for this trip
    ticket = Repo.one(
      from t in Ticket,
        where: t.user_id == ^user.id and t.trip_id == ^review_trip.id and t.payment_status == "completed"
    )

    if ticket do
      {:ok, _review} = Trips.create_review(user, review_trip.id, %{
        "rating" => Integer.to_string(rating),
        "review_text" => text
      })
      IO.puts("  ✓ Created review: #{rating} stars by #{user.email}")
    end
  end)
end

# ============================================
# SUMMARY
# ============================================
IO.puts("\n✅ Database seeding completed!")
IO.puts("\n📊 Summary:")
IO.puts("  👑 Admins: 2")
IO.puts("  👤 Users: #{length(users)}")
IO.puts("  ✈️  Upcoming trips: #{length(upcoming_trips)}")
IO.puts("  📅 Past trips: #{length(past_trips)}")
IO.puts("  🎫 Tickets: Created for past trips")
IO.puts("  ⭐ Reviews: Created for first past trip")
IO.puts("\n🔑 Login Credentials:")
IO.puts("  Admin 1: admin@earthscanner.com / AdminPass123!")
IO.puts("  Admin 2: admin2@earthscanner.com / AdminPass123!")
IO.puts("  User 1: john.doe@example.com / UserPass123!")
IO.puts("  User 2: jane.smith@example.com / UserPass123!")
IO.puts("  User 3: maria.garcia@example.com / UserPass123!")
IO.puts("  User 4: pierre.dupont@example.com / UserPass123!")
IO.puts("  User 5: luca.rossi@example.com / UserPass123!")
IO.puts("\n💡 Tip: You can run 'mix run priv/repo/seeds.exs' again to reset the database with fresh data.")
