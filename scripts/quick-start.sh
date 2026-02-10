#!/bin/bash
# Quick Start Script for OpenClaw POC

set -e

echo "🚀 OpenClaw POC Quick Start"
echo "============================"
echo ""

# Check if .env exists
if [ ! -f .env ]; then
    echo "📝 Creating .env file from template..."
    cp .env.example .env
    echo "⚠️  Please edit .env and add your API keys before continuing"
    echo ""
    read -p "Press Enter after you've added your API keys, or Ctrl+C to cancel..."
fi

# Check Docker
if ! command -v docker &> /dev/null; then
    echo "❌ Docker is not installed. Please install Docker first."
    exit 1
fi

if ! command -v docker-compose &> /dev/null && ! docker compose version &> /dev/null; then
    echo "❌ Docker Compose is not installed. Please install Docker Compose first."
    exit 1
fi

echo "✅ Docker is installed"
echo ""

# Build and start
echo "🔨 Building and starting OpenClaw..."
docker-compose up -d --build

echo ""
echo "⏳ Waiting for Gateway to start..."
sleep 10

# Check health
echo ""
echo "🏥 Checking Gateway health..."
if curl -s http://localhost:18789/health > /dev/null 2>&1; then
    echo "✅ Gateway is healthy!"
else
    echo "⚠️  Gateway may still be starting. Check logs with: docker-compose logs -f"
fi

echo ""
echo "🎉 OpenClaw POC is running!"
echo ""
echo "📊 Access points:"
echo "   - Web UI: http://localhost:18789"
echo "   - Health: http://localhost:18789/health"
echo ""
echo "📝 Useful commands:"
echo "   - View logs: docker-compose logs -f"
echo "   - Stop: docker-compose down"
echo "   - Restart: docker-compose restart"
echo "   - CLI access: docker exec -it openclaw-poc openclaw tui"
echo ""
echo "📚 See README.md for more information"
