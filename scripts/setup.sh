#!/bin/bash
# Setup script for OpenClaw POC
# Handles initial configuration and onboarding

set -e

echo "🔧 OpenClaw POC Setup"
echo "====================="
echo ""

# Create necessary directories
echo "📁 Creating directories..."
mkdir -p config
mkdir -p workspace/examples
mkdir -p scripts

# Check if config exists
if [ ! -f config/openclaw.json ]; then
    echo "📝 Creating default configuration..."
    # Config already created in repo
fi

# Check if workspace files exist
if [ ! -f workspace/AGENTS.md ]; then
    echo "📝 Creating workspace files..."
    # Workspace files already created in repo
fi

# Check .env
if [ ! -f .env ]; then
    echo "📝 Creating .env from template..."
    cp .env.example .env
    echo ""
    echo "⚠️  IMPORTANT: Edit .env and add your API keys:"
    echo "   - ANTHROPIC_API_KEY (for Claude)"
    echo "   - OPENAI_API_KEY (for GPT)"
    echo "   - BRAVE_API_KEY (for web search)"
    echo "   - OPENCLAW_GATEWAY_TOKEN (generate a secure token)"
    echo ""
fi

echo "✅ Setup complete!"
echo ""
echo "Next steps:"
echo "1. Edit .env and add your API keys"
echo "2. Run: ./scripts/quick-start.sh"
echo "   Or: docker-compose up -d"
echo ""
