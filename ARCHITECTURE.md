# OpenClaw POC Architecture

## Overview

This POC demonstrates OpenClaw running in a Docker container with the following architecture:

```
┌─────────────────────────────────────────┐
│         Docker Container                │
│  ┌───────────────────────────────────┐  │
│  │      OpenClaw Gateway             │  │
│  │  ┌─────────────────────────────┐  │  │
│  │  │   Agent Workspace           │  │  │
│  │  │   - AGENTS.md               │  │  │
│  │  │   - SOUL.md                 │  │  │
│  │  │   - MEMORY.md               │  │  │
│  │  │   - examples/               │  │  │
│  │  └─────────────────────────────┘  │  │
│  │                                    │  │
│  │  ┌─────────────────────────────┐  │  │
│  │  │   Tools & Capabilities      │  │  │
│  │  │   - web_search              │  │  │
│  │  │   - web_fetch               │  │  │
│  │  │   - browser                 │  │  │
│  │  │   - file operations         │  │  │
│  │  │   - code execution          │  │  │
│  │  └─────────────────────────────┘  │  │
│  └───────────────────────────────────┘  │
│                                          │
│  Port 18789 (HTTP/WebSocket)            │
└──────────────────────────────────────────┘
           │
           ├──> Web UI (Control Interface)
           ├──> WebSocket API
           └──> REST API
```

## Components

### 1. Gateway
- **Purpose**: Central control plane for OpenClaw
- **Port**: 18789
- **Protocols**: HTTP, WebSocket
- **Authentication**: Token-based

### 2. Agent Workspace
- **Location**: `/home/node/.openclaw/workspace`
- **Files**:
  - `AGENTS.md`: Agent configuration and capabilities
  - `SOUL.md`: Personality and behavior guidelines
  - `MEMORY.md`: Long-term memory storage
  - `memory/`: Daily memory files
  - `examples/`: Demo files and examples

### 3. State Directory
- **Location**: `/home/node/.openclaw`
- **Contents**:
  - Configuration (`openclaw.json`)
  - Credentials and auth profiles
  - Session history
  - Agent state

### 4. Tools & Capabilities

#### Web Search
- **Provider**: Brave Search API
- **Config**: `BRAVE_API_KEY` environment variable
- **Usage**: Search the internet for current information

#### Web Fetch
- **Purpose**: Retrieve and analyze web content
- **Usage**: Fetch content from URLs

#### Browser Automation
- **Mode**: Headless (configurable)
- **Purpose**: Automated web interactions
- **Usage**: Navigate, extract, interact with web pages

#### File Operations
- **Scope**: Workspace directory
- **Capabilities**: Read, write, create, delete files

#### Code Execution
- **Sandbox**: Docker (configurable)
- **Purpose**: Run code safely in isolated environment

## Data Flow

```
User Request
    │
    ├──> Gateway (Port 18789)
    │       │
    │       ├──> Agent Processing
    │       │       │
    │       │       ├──> Tool Selection
    │       │       │       │
    │       │       │       ├──> web_search ──> Brave API
    │       │       │       ├──> web_fetch ───> HTTP Request
    │       │       │       ├──> browser ─────> Playwright
    │       │       │       ├──> file ops ────> Filesystem
    │       │       │       └──> code exec ───> Sandbox
    │       │       │
    │       │       └──> Memory Update
    │       │               │
    │       │               └──> MEMORY.md / memory/
    │       │
    │       └──> Response
    │
    └──> User (via Web UI / API / CLI)
```

## Volumes

### Persistent Volumes
1. **openclaw-state**: Stores configuration, credentials, sessions
2. **workspace**: Agent workspace (mounted from host)

### Volume Mounts
- `./workspace` → `/home/node/.openclaw/workspace`
- `./config/openclaw.json` → `/home/node/.openclaw/openclaw.json`

## Network

- **Bridge Network**: `openclaw-network`
- **Exposed Port**: `18789:18789`
- **Protocols**: HTTP, WebSocket

## Security Considerations

1. **Authentication**: Token-based gateway auth
2. **Sandboxing**: Code execution in Docker sandbox
3. **Network**: Gateway binds to container, not host directly
4. **Secrets**: API keys via environment variables
5. **File Access**: Limited to workspace and mounted volumes

## Scaling

### Single Container (Current)
- One Gateway instance
- One default agent
- Suitable for POC and personal use

### Multi-Agent Setup
- Multiple agents in same Gateway
- Each with own workspace
- Configured via `config/openclaw.json`

### Multi-Container (Advanced)
- Gateway container
- Separate containers for specialized agents
- Shared state via volumes
- Load balancing via reverse proxy

## Monitoring

- **Health Endpoint**: `http://localhost:18789/health`
- **Logs**: `docker-compose logs -f`
- **Status**: `docker exec openclaw-poc openclaw status`

## Future Enhancements

1. **Channels**: Add WhatsApp, Telegram, Discord support
2. **Multi-Node**: Connect multiple devices as nodes
3. **Skills**: Install additional OpenClaw skills
4. **Monitoring**: Add Prometheus/Grafana
5. **Backup**: Automated backup of state and workspace
