#!/bin/bash

# Exit on any error
set -e

echo "Starting deployment..."

# Load asdf
. "$HOME/.asdf/asdf.sh"

# Navigate to application directory
cd /home/ubuntu/agileproject

# Pull latest changes
echo "Pulling latest changes from Git..."
git pull origin main

# Install/update dependencies
echo "Installing dependencies..."
mix deps.get --only prod

# Compile the application
echo "Compiling application..."
MIX_ENV=prod mix compile

# Build assets
echo "Building assets..."
MIX_ENV=prod mix assets.deploy

# Run database migrations
echo "Running database migrations..."
MIX_ENV=prod mix ecto.migrate

# Restart the application
echo "Restarting application..."
sudo systemctl restart agileproject

echo "Deployment completed successfully!"
