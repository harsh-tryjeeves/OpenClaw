#!/bin/bash
# Simple API test script for OpenClaw Gateway

set -e

GATEWAY_URL="http://localhost:18789"
TOKEN="${OPENCLAW_GATEWAY_TOKEN:-change-me-in-production}"

echo "🧪 Testing OpenClaw Gateway API"
echo "================================"
echo ""

# Test health endpoint
echo "1️⃣ Testing health endpoint..."
HEALTH_RESPONSE=$(curl -s "${GATEWAY_URL}/health" || echo "FAILED")
if [ "$HEALTH_RESPONSE" != "FAILED" ]; then
    echo "✅ Health check passed"
    echo "$HEALTH_RESPONSE" | jq . 2>/dev/null || echo "$HEALTH_RESPONSE"
else
    echo "❌ Health check failed - is the Gateway running?"
    exit 1
fi

echo ""
echo "2️⃣ Gateway Status"
echo "   URL: ${GATEWAY_URL}"
echo "   Token: ${TOKEN:0:10}..."
echo ""
echo "💡 To interact with the Gateway:"
echo "   - Web UI: ${GATEWAY_URL}"
echo "   - WebSocket API: ws://localhost:18789"
echo "   - See docs: https://docs.clawd.bot/reference/rpc"
echo ""
