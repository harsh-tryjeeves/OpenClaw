#!/bin/bash
# OpenClaw POC Demo Script
# This script demonstrates various OpenClaw capabilities

set -e

echo "🚀 OpenClaw POC Demo Script"
echo "============================"
echo ""

# Check if container is running
if ! docker ps | grep -q openclaw-poc; then
    echo "❌ OpenClaw container is not running!"
    echo "   Start it with: docker-compose up -d"
    exit 1
fi

echo "✅ OpenClaw container is running"
echo ""

# Function to send a message to OpenClaw via CLI
send_message() {
    local message="$1"
    echo "📤 Sending: $message"
    docker exec openclaw-poc openclaw message "$message" || echo "Note: CLI message command may require TUI or API access"
    echo ""
}

# Function to check gateway status
check_status() {
    echo "📊 Checking Gateway Status..."
    docker exec openclaw-poc openclaw status || true
    echo ""
}

# Function to check health endpoint
check_health() {
    echo "🏥 Checking Health Endpoint..."
    curl -s http://localhost:18789/health | jq . || echo "Health endpoint check failed"
    echo ""
}

# Main demo flow
echo "1️⃣ Checking Gateway Status"
check_status

echo "2️⃣ Checking Health"
check_health

echo "3️⃣ Available Demo Tasks:"
echo "   - Web search demonstration"
echo "   - Web content fetching"
echo "   - File operations"
echo "   - Browser automation"
echo "   - Memory storage"
echo ""
echo "💡 To interact with OpenClaw:"
echo "   - Web UI: http://localhost:18789"
echo "   - CLI: docker exec -it openclaw-poc openclaw tui"
echo "   - API: Use the Gateway API on port 18789"
echo ""
echo "📚 See workspace/examples/demo-tasks.md for example tasks"
echo ""
