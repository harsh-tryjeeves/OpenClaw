# OpenClaw Docker POC

A Docker-based Proof of Concept demonstrating OpenClaw capabilities including web search, browser automation, file operations, and memory management.

## What is OpenClaw?

OpenClaw is a personal AI assistant platform that runs on your own devices. It provides:
- **Multi-channel support**: WhatsApp, Telegram, Discord, Slack, and more
- **Web tools**: Search and content retrieval
- **Browser automation**: Automated web interactions
- **File operations**: Read/write files in workspace
- **Memory management**: Persistent storage across sessions
- **Multi-agent support**: Run multiple specialized agents
- **Model flexibility**: Support for Anthropic, OpenAI, local models, and more

## Quick Start

### Prerequisites

- Docker and Docker Compose installed
- At least one API key (Anthropic, OpenAI, or Brave Search)

### Setup

1. **Clone or navigate to this directory**
   ```bash
   cd OpenClaw
   ```

2. **Configure environment variables**
   ```bash
   cp .env.example .env
   # Edit .env and add your API keys
   ```

3. **Start OpenClaw**
   ```bash
   docker-compose up -d
   ```

4. **Check status**
   ```bash
   docker-compose logs -f
   # Or check health
   curl http://localhost:18789/health
   ```

5. **Access the Web UI**
   ```
   Open http://localhost:18789 in your browser
   ```

## Configuration

### Environment Variables

Edit `.env` file to configure:

- `OPENCLAW_GATEWAY_TOKEN`: Authentication token for Gateway (generate a secure random string)
- `ANTHROPIC_API_KEY`: For Claude models (get from https://console.anthropic.com/)
- `OPENAI_API_KEY`: For GPT models (get from https://platform.openai.com/api-keys)
- `BRAVE_API_KEY`: For web search (get from https://brave.com/search/api/)

### Configuration File

Edit `config/openclaw.json` to customize:
- Gateway bind address and port
- Default model selection
- Tool enablement (web search, browser, etc.)
- Sandbox settings

## Usage

### Web UI

Access the Control UI at `http://localhost:18789` after starting the container.

### CLI Access

```bash
# Enter the container
docker exec -it openclaw-poc bash

# Use OpenClaw CLI
openclaw status
openclaw tui
openclaw message "Hello, demonstrate web search"
```

### API Access

The Gateway exposes a WebSocket API on port 18789. See [OpenClaw API docs](https://docs.clawd.bot/reference/rpc) for details.

## Demonstrating Capabilities

### 1. Web Search

Ask the agent to search for information:
```
"Search for the latest news about AI agents"
```

### 2. Web Content Fetching

Request content from a URL:
```
"Fetch and summarize the content from https://example.com"
```

### 3. File Operations

Create and manage files:
```
"Create a file called test.txt with some content, then read it back"
```

### 4. Browser Automation

Automate web interactions:
```
"Navigate to https://example.com and tell me what's on the page"
```

### 5. Memory Storage

Store and retrieve information:
```
"Remember that my favorite color is blue, then tell me what you remember"
```

### 6. Code Execution

Run code in sandbox:
```
"Write a Python script that calculates fibonacci numbers and run it"
```

## Project Structure

```
OpenClaw/
├── Dockerfile              # Container definition
├── docker-compose.yml      # Docker Compose configuration
├── .env.example           # Environment variables template
├── .dockerignore          # Docker ignore patterns
├── config/
│   └── openclaw.json     # OpenClaw configuration
├── workspace/             # Agent workspace (mounted as volume)
│   ├── AGENTS.md         # Agent configuration
│   ├── SOUL.md           # Agent personality
│   ├── MEMORY.md         # Long-term memory
│   └── examples/         # Example files
├── scripts/
│   └── demo.sh           # Demo script
└── README.md             # This file
```

## Volumes

- `openclaw-state`: Persistent storage for OpenClaw state (config, sessions, credentials)
- `./workspace`: Agent workspace (AGENTS.md, SOUL.md, MEMORY.md, etc.)

## Ports

- `18789`: Gateway HTTP/WebSocket API and Control UI

## Troubleshooting

### Container won't start

```bash
# Check logs
docker-compose logs

# Check if port is already in use
lsof -i :18789
```

### Gateway not responding

```bash
# Check container status
docker ps

# Check health
curl http://localhost:18789/health

# View logs
docker-compose logs -f openclaw-gateway
```

### API key issues

```bash
# Verify environment variables are set
docker exec openclaw-poc env | grep API_KEY

# Check model status
docker exec openclaw-poc openclaw models status
```

### Reset everything

```bash
# Stop and remove containers and volumes
docker-compose down -v

# Restart fresh
docker-compose up -d
```

## iMessage Channel

This POC includes iMessage integration. The Docker container connects back to your host Mac via SSH to run the `imsg` CLI.

### Prerequisites

1. **macOS with Messages signed in** (iMessage account active)
2. **Remote Login enabled**: System Settings → General → Sharing → Remote Login
3. **Full Disk Access** for Terminal: System Settings → Privacy & Security → Full Disk Access
4. **Automation permission** for Terminal to control Messages.app: System Settings → Privacy & Security → Automation

### How It Works

```
┌─────────────────────────┐   SSH (imsg rpc)   ┌──────────────────────────┐
│ Docker container        │────────────────────▶│ Host Mac                 │
│ (openclaw gateway)      │  host.docker.internal│ - Messages.app signed in │
│ - channels.imessage     │◀────────────────────│ - imsg CLI installed     │
└─────────────────────────┘                     └──────────────────────────┘
```

### Test iMessage Locally

```bash
# Test imsg on the host
imsg chats --limit 5

# Test SSH from Docker to host
docker exec -it openclaw-poc ssh -o StrictHostKeyChecking=no \
  -i /home/node/.ssh/id_ed25519 \
  harshgupta@host.docker.internal "imsg chats --limit 1"

# Check channel status in logs
docker logs openclaw-poc 2>&1 | grep -i imessage
```

### Sending a Test Message

```bash
# Via imsg directly on the host
imsg send "+1XXXXXXXXXX" "Hello from OpenClaw!"

# Or text someone from the Control UI — the agent will route replies through iMessage
```

### Troubleshooting iMessage

- **Permission popups**: On first use, macOS will prompt for Automation + Full Disk Access. Approve them.
- **SSH connection refused**: Enable Remote Login in System Settings → General → Sharing.
- **imsg not found**: Run `brew install steipete/tap/imsg` on your Mac.

## Advanced Configuration

### Enable Browser (Non-headless)

Edit `config/openclaw.json`:
```json
{
  "tools": {
    "browser": {
      "headless": false
    }
  }
}
```

Note: This requires X11 forwarding or VNC for display.

### Sandbox Mode

Enable Docker sandboxing for code execution:
```json
{
  "agents": {
    "defaults": {
      "sandbox": {
        "mode": "docker"
      }
    }
  }
}
```

### Multi-Agent Setup

Configure multiple agents in `config/openclaw.json`:
```json
{
  "agents": {
    "defaults": { ... },
    "coding": {
      "workspace": "/home/node/.openclaw/workspace-coding",
      "model": "openai/gpt-4"
    },
    "research": {
      "workspace": "/home/node/.openclaw/workspace-research",
      "model": "anthropic/claude-3-5-sonnet-20241022"
    }
  }
}
```

## Security Notes

⚠️ **Important Security Considerations:**

1. **Gateway Token**: Change `OPENCLAW_GATEWAY_TOKEN` from default in production
2. **API Keys**: Never commit `.env` file with real API keys
3. **Network**: Gateway binds to `0.0.0.0` by default - restrict access in production
4. **Sandboxing**: Enable sandbox mode for untrusted code execution
5. **Volumes**: Be careful with volume mounts - they can expose host filesystem

## Resources

- [OpenClaw Documentation](https://docs.clawd.bot/)
- [OpenClaw GitHub](https://github.com/openclaw/openclaw)
- [Installation Guide](https://docs.clawd.bot/install)
- [Docker Installation](https://docs.clawd.bot/install/docker)
- [Configuration Reference](https://docs.clawd.bot/gateway/configuration)

## License

This POC is provided as-is for demonstration purposes. OpenClaw itself is open source - see the [OpenClaw repository](https://github.com/openclaw/openclaw) for license details.

## Support

For issues with:
- **This POC**: Open an issue in your repository
- **OpenClaw itself**: See [OpenClaw GitHub Issues](https://github.com/openclaw/openclaw/issues)
- **Documentation**: See [OpenClaw Docs](https://docs.clawd.bot/)
