# EarthScanner: Explore the Planet

[![pipeline status](https://gitlab.cs.ut.ee/agileteam13/agileproject/badges/main/pipeline.svg)](https://gitlab.cs.ut.ee/agileteam13/agileproject/-/commits/main)

EarthScanner is a cutting-edge trip planning platform that helps users compare, book, and manage their trips around the world. The application connects travelers with various transportation options (planes, buses, and trains) while providing insights into trip costs, duration, and environmental impact.

## Project Description

EarthScanner is a web application that offers:

- **For Users**: Search and book trips, view trip history, and get personalized recommendations
- **For Admins**: Create and manage trip offerings, set prices, and track ticket sales
- **For Everyone**: Smart trip comparisons highlighting the fastest, cheapest, and most eco-friendly options

### Key Features

- User registration and authentication with role-based access (Admin/Regular User)
- Trip creation and management by admins
- Advanced trip search with multiple filters (price, duration, departure/arrival times)
- Intelligent price recommendations based on similar trips
- Trip similarity engine for personalized recommendations
- Purchase and return ticket functionality
- Search history tracking
- Secure password storage and authentication

## Technology Stack

- **Backend Framework**: Elixir/Phoenix 1.8
- **Database**: PostgreSQL with Ecto
- **Frontend**: Phoenix LiveView with Tailwind CSS
- **Testing**: ExUnit, Hound (Browser Testing)
- **CI/CD**: GitLab CI

## Getting Started

### Prerequisites

- Elixir 1.15 or higher
- Phoenix 1.8
- PostgreSQL 15 or higher
- Node.js (for asset compilation)

### Installation

1. Clone the repository

```bash
git clone <repository-url>
cd agileproject
```

2. Install dependencies

```bash
mix deps.get
```

3. Configure your database in `config/dev.exs` and `config/test.exs`

4. (Optional) Set the admin registration code via environment variable:

   ```bash
   export ADMIN_SECRET_CODE="your-secret-admin-code"
   ```

   If not set, the default admin code is `"ADMIN_SECRET_CODE"`.

5. Create and migrate the database

```bash
mix ecto.setup
```

6. (Optional) Seed the database with sample data

```bash
mix run priv/repo/seeds.exs
```

This will create:

- 2 admin users
- 5 regular users
- 9 upcoming trips (planes, trains, buses)
- 3 past trips (for testing reviews and history)
- Sample tickets and reviews

**Default Login Credentials:**

- Admin: `admin@earthscanner.com` / `AdminPass123!`
- User: `john.doe@example.com` / `UserPass123!`

See the [Database Seeding](#database-seeding) section below for more details.

7. Install Node.js dependencies and build assets

```bash
mix assets.setup
mix assets.build
```

7. Start the Phoenix server

```bash
mix phx.server
```

Now you can visit [`localhost:4000`](http://localhost:4000) from your browser.

### Running Tests

Run all tests:

```bash
mix test
```

Note: For browser tests with Hound, ensure ChromeDriver is installed and running if needed.

### New machine setup (quick start)

1. Install toolchain (asdf recommended)

```bash
asdf plugin add elixir || true
asdf plugin add erlang || true
asdf install
asdf current
docker compose up -d
```

2. Install deps, setup DB, build assets, run server

```bash
mix deps.get
mix ecto.setup
mix assets.setup
mix assets.build
mix phx.server
```

Visit http://localhost:4000

### TDD (ExUnit) commands

```bash
# all tests
mix test

# single file
mix test test/path/to/file_test.exs

# failed tests from last run
mix test --failed
```

### BDD (WhiteBread) commands

Pipeline runs on every branch commit and MRs. The CI runs the BDD features automatically using Selenium.

Local (uses ChromeDriver on port 9515):

```bash
# one-time install if missing
brew install chromedriver

# Terminal A: start ChromeDriver
chromedriver --port=9515

# Terminal B: run features (server starts automatically on port 4002)
MIX_ENV=test mix white_bread.run

# for specific test
MIX_ENV=test mix white_bread.run --suite PurchaseTicket

# For Windows PowerShell:
$env:MIX_ENV="test"
mix white_bread.run
```

**Note**:

- WhiteBread automatically starts the Phoenix server when running tests (on port 4002)
- **Do NOT manually start the server** - WhiteBread handles it
- If you get "port 4002 already in use" error, kill any existing processes:
  ```bash
  lsof -ti:4002 | xargs kill -9
  ```

### Database Seeding

The project includes a comprehensive seeding script to populate the database with sample data for development and testing.

**Run the seed script:**

```bash
mix run priv/repo/seeds.exs
```

**What gets created:**

- **2 Admin Users**: Can create and manage trips
- **5 Regular Users**: Can search, book, and review trips
- **9 Upcoming Trips**: Mix of planes, trains, and buses with various routes
- **3 Past Trips**: For testing review functionality and trip history
- **Sample Tickets**: Completed tickets for past trips
- **Sample Reviews**: Reviews with various ratings for testing

**Default Credentials:**

Admins:

- `admin@earthscanner.com` / `AdminPass123!`
- `admin2@earthscanner.com` / `AdminPass123!`

Regular Users:

- `john.doe@example.com` / `UserPass123!`
- `jane.smith@example.com` / `UserPass123!`
- `maria.garcia@example.com` / `UserPass123!`
- `pierre.dupont@example.com` / `UserPass123!`
- `luca.rossi@example.com` / `UserPass123!`

**Note:** The seed script will clear all existing data before seeding. To keep existing data, comment out the deletion lines in `priv/repo/seeds.exs`.

**Resetting the database:**

```bash
# Reset and reseed
mix ecto.reset
mix run priv/repo/seeds.exs
```

### Development Workflow

We follow Scrum methodology with 2-week sprints. See our GitLab boards and milestones for current sprint goals and progress.

## Project Structure

```
agileproject/
├── lib/
│   ├── agileproject/          # Business logic and contexts
│   └── agileproject_web/      # Web interface (controllers, views, templates)
├── test/
│   ├── agileproject/          # Context tests
│   └── agileproject_web/      # Controller and integration tests
├── priv/
│   └── repo/migrations/       # Database migrations
└── config/                    # Configuration files
```

## Documentation

- [Phoenix Framework Documentation](https://hexdocs.pm/phoenix)
- [Ecto Documentation](https://hexdocs.pm/ecto)
- [Phoenix LiveView](https://hexdocs.pm/phoenix_live_view)

## Contributing

This project is developed as part of an Agile Software Development course. All team members contribute following Scrum practices.

### Sprint Management

- Sprint duration: 1 week
- Sprint planning, daily standups, sprint reviews, and retrospectives are conducted regularly
- All work is tracked through GitLab issues and milestones

## AI Tools Usage

During the development of this project, AI-assisted tools were used for:

- Initial project structure setup and configuration
- Generating boilerplate code for models and controllers
- Creating test templates and CI/CD configuration
- Documentation writing and code reviews

All AI-generated code has been reviewed, tested, and adapted to meet project requirements.

## Team

This project is being developed by a team of students as part of the Agile Software Development course.

## License

This project is developed for educational purposes.
