# OpenClaw on AWS EC2 - Complete Installation Guide

> A step-by-step guide to deploying the OpenClaw AI Assistant Gateway on an AWS EC2 virtual machine, including all configuration fixes and troubleshooting encountered during the actual setup.

---

## Table of Contents

1. [Prerequisites](#1-prerequisites)
2. [AWS EC2 Instance Setup](#2-aws-ec2-instance-setup)
3. [Connect to Your EC2 Instance](#3-connect-to-your-ec2-instance)
4. [Install Docker & Docker Compose](#4-install-docker--docker-compose)
5. [Clone/Transfer the Project](#5-clonetransfer-the-project)
6. [Project Structure Overview](#6-project-structure-overview)
7. [Configure Environment Variables](#7-configure-environment-variables)
8. [Configure OpenClaw (openclaw.json)](#8-configure-openclaw-openclawjson)
9. [Configuration Fixes & Gotchas](#9-configuration-fixes--gotchas)
10. [Build and Start the Container](#10-build-and-start-the-container)
11. [Verify the Installation](#11-verify-the-installation)
12. [Access the Web UI](#12-access-the-web-ui)
13. [Interacting with OpenClaw](#13-interacting-with-openclaw)
14. [iMessage Integration (macOS Host Only)](#14-imessage-integration-macos-host-only)
15. [Maintenance & Operations](#15-maintenance--operations)
16. [Troubleshooting](#16-troubleshooting)
17. [Security Hardening for Production](#17-security-hardening-for-production)

---

## 1. Prerequisites

Before you begin, ensure you have:

- An **AWS account** with permissions to create EC2 instances
- A **Gemini API Key** (primary model) — get one at https://aistudio.google.com/apikey
- *(Optional)* A **Brave Search API Key** for web search — get one at https://brave.com/search/api/
- An SSH key pair for connecting to the EC2 instance
- Basic familiarity with Linux command line

---

## 2. AWS EC2 Instance Setup

### 2.1 Launch an EC2 Instance

1. Go to the **AWS Console** → **EC2** → **Launch Instance**
2. Configure the instance:

| Setting             | Recommended Value                            |
|---------------------|----------------------------------------------|
| **Name**            | `openclaw-gateway`                           |
| **AMI**             | Ubuntu Server 24.04 LTS (64-bit x86)        |
| **Instance Type**   | `t3.medium` (2 vCPU, 4 GB RAM) minimum      |
| **Key Pair**        | Select or create an SSH key pair             |
| **Storage**         | 30 GB gp3 (General Purpose SSD)             |

> **Note:** `t3.small` (2 GB RAM) can work for testing but may struggle under load. For production, use `t3.medium` or larger.

### 2.2 Configure Security Group

Create or edit the security group with the following inbound rules:

| Type        | Protocol | Port Range | Source          | Description              |
|-------------|----------|------------|-----------------|--------------------------|
| SSH         | TCP      | 22         | Your IP         | SSH access               |
| Custom TCP  | TCP      | 18789      | Your IP         | OpenClaw Gateway & Web UI|
| HTTP        | TCP      | 80         | 0.0.0.0/0      | *(Optional)* Reverse proxy|
| HTTPS       | TCP      | 443        | 0.0.0.0/0      | *(Optional)* Reverse proxy|

> **Security:** Restrict port 18789 to your IP address or VPN CIDR. Do NOT expose it to `0.0.0.0/0` in production.

### 2.3 Allocate an Elastic IP *(Recommended)*

```bash
# Associate an Elastic IP so the public IP survives reboots
# Do this in AWS Console: EC2 → Elastic IPs → Allocate → Associate with your instance
```

---

## 3. Connect to Your EC2 Instance

```bash
# Set permissions on your key file
chmod 400 ~/path/to/your-key.pem

# Connect via SSH
ssh -i ~/path/to/your-key.pem ubuntu@<YOUR_EC2_PUBLIC_IP>
```

---

## 4. Install Docker & Docker Compose

### 4.1 Update the System

```bash
sudo apt-get update && sudo apt-get upgrade -y
```

### 4.2 Install Docker

```bash
# Install prerequisites
sudo apt-get install -y \
    ca-certificates \
    curl \
    gnupg \
    lsb-release \
    jq \
    git

# Add Docker's official GPG key
sudo install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg | sudo gpg --dearmor -o /etc/apt/keyrings/docker.gpg
sudo chmod a+r /etc/apt/keyrings/docker.gpg

# Add Docker repository
echo \
  "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu \
  $(. /etc/os-release && echo "$VERSION_CODENAME") stable" | \
  sudo tee /etc/apt/sources.list.d/docker.list > /dev/null

# Install Docker Engine + Compose plugin
sudo apt-get update
sudo apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
```

### 4.3 Post-Install: Run Docker Without sudo

```bash
# Add your user to the docker group
sudo usermod -aG docker $USER

# Apply the new group (or log out and back in)
newgrp docker

# Verify Docker works
docker --version
docker compose version
```

Expected output:

```
Docker version 27.x.x, build xxxxxxx
Docker Compose version v2.x.x
```

### 4.4 Enable Docker to Start on Boot

```bash
sudo systemctl enable docker
sudo systemctl start docker
```

---

## 5. Clone/Transfer the Project

### Option A: Clone from Git Repository

```bash
cd ~
git clone <YOUR_REPO_URL> OpenClaw
cd OpenClaw
```

### Option B: Transfer Files via SCP

From your local machine:

```bash
# Transfer the entire project directory to the EC2 instance
scp -i ~/path/to/your-key.pem -r ./OpenClaw ubuntu@<YOUR_EC2_PUBLIC_IP>:~/OpenClaw
```

Then on the EC2 instance:

```bash
cd ~/OpenClaw
```

### Verify Project Files

```bash
ls -la
```

You should see:

```
Dockerfile
docker-compose.yml
.env.example
.dockerignore
config/
scripts/
workspace/
README.md
ARCHITECTURE.md
CHANGELOG.md
```

---

## 6. Project Structure Overview

```
OpenClaw/
├── Dockerfile                 # Container image definition (Node.js 22-slim)
├── docker-compose.yml         # Docker Compose service configuration
├── .env.example               # Environment variables template
├── .env                       # Your actual environment variables (create this)
├── .dockerignore              # Files excluded from Docker build context
├── .gitignore                 # Git ignore patterns
├── config/
│   └── openclaw.json          # OpenClaw Gateway configuration (JSON5)
├── scripts/
│   ├── entrypoint.sh          # Container entrypoint (copies config into writable volume)
│   ├── imsg-ssh               # SSH wrapper for iMessage bridge (macOS only)
│   ├── demo.sh                # Demo script for testing capabilities
│   ├── quick-start.sh         # Automated quick start
│   ├── setup.sh               # Initial setup helper
│   └── test-api.sh            # API health test script
├── workspace/                 # Agent workspace (mounted into container)
│   ├── AGENTS.md              # Agent capabilities and configuration
│   ├── SOUL.md                # Agent personality definition
│   ├── MEMORY.md              # Persistent long-term memory
│   ├── IDENTITY.md            # Agent identity card
│   ├── TOOLS.md               # Environment-specific tool notes
│   ├── HEARTBEAT.md           # Periodic task definitions
│   ├── USER.md                # User profile (built over time)
│   ├── internal-chat/         # Internal chat web interface
│   │   ├── index.html
│   │   ├── index.js
│   │   └── package.json       # Express + Socket.IO
│   └── examples/
│       ├── demo-tasks.md
│       ├── browser-automation-demo.md
│       └── web-search-demo.md
├── README.md
├── ARCHITECTURE.md
└── CHANGELOG.md
```

### Key Architecture

```
┌──────────────────────────────────────────┐
│          Docker Container                │
│   ┌──────────────────────────────────┐   │
│   │       OpenClaw Gateway           │   │
│   │   ┌──────────────────────────┐   │   │
│   │   │    Agent Workspace       │   │   │
│   │   │  AGENTS.md, SOUL.md,     │   │   │
│   │   │  MEMORY.md, examples/    │   │   │
│   │   └──────────────────────────┘   │   │
│   │   ┌──────────────────────────┐   │   │
│   │   │   Tools & Capabilities   │   │   │
│   │   │  web_search, web_fetch,  │   │   │
│   │   │  browser, file ops,      │   │   │
│   │   │  code execution          │   │   │
│   │   └──────────────────────────┘   │   │
│   └──────────────────────────────────┘   │
│                                          │
│   Port 18789 (HTTP + WebSocket)          │
└──────────────────────────────────────────┘
         │
         ├──> Web UI (Control Interface)
         ├──> WebSocket API
         └──> REST API
```

---

## 7. Configure Environment Variables

### 7.1 Create `.env` from Template

```bash
cp .env.example .env
```

### 7.2 Edit the `.env` File

```bash
nano .env
```

Set the following values:

```bash
# OpenClaw POC Environment Variables

# Gateway Authentication Token (CHANGE THIS — generate a secure random string)
OPENCLAW_GATEWAY_TOKEN=<generate-a-strong-token>

# Gemini API Key (PRIMARY - required)
# Get from: https://aistudio.google.com/apikey
GEMINI_API_KEY=<your-gemini-api-key>

# Optional: Brave Search API Key (for web search tool)
# Get from: https://brave.com/search/api/
BRAVE_API_KEY=<your-brave-api-key-or-leave-blank>

# iMessage SSH key path (skip this on AWS — only needed on macOS hosts)
# IMSG_SSH_KEY_PATH=~/.ssh/id_ed25519
```

### 7.3 Generate a Secure Gateway Token

```bash
# Generate a random 32-character token
openssl rand -hex 16
# Copy the output and paste it as your OPENCLAW_GATEWAY_TOKEN value
```

> **IMPORTANT:** Never commit the `.env` file to version control. It contains secrets.

---

## 8. Configure OpenClaw (openclaw.json)

The configuration file is at `config/openclaw.json`. It uses **JSON5 format** (supports comments and trailing commas).

### 8.1 Edit the Configuration

```bash
nano config/openclaw.json
```

### 8.2 Correct Configuration for Gemini-Only Setup

This is the **working configuration** after all fixes were applied. Use this as your starting point:

```json5
{
  // OpenClaw Gateway Configuration — Gemini-only POC

  gateway: {
    mode: "local",
    bind: "lan",
    port: 18789,
    auth: {
      mode: "token",
    },
    controlUi: {
      allowInsecureAuth: true,
    },
  },

  // Agent defaults
  agents: {
    defaults: {
      workspace: "/home/node/.openclaw/workspace",
      model: {
        primary: "google/gemini-3-flash-preview",
      },
      models: {
        "google/gemini-3-flash-preview": { alias: "gemini-flash" },
        "google/gemini-3-pro-preview": { alias: "gemini-pro" },
        "google/gemini-2.0-flash": { alias: "gemini-2" },
      },
    },
  },

  // Tools configuration
  tools: {
    web: {
      search: {
        enabled: true,
        maxResults: 5,
      },
      fetch: {
        enabled: true,
      },
    },
  },

  // Browser configuration (top-level — NOT under tools)
  browser: {
    headless: true,
  },

  // Logging
  logging: {
    level: "info",
  },
}
```

> **AWS-specific note:** The `channels.imessage` section has been removed above since iMessage requires a macOS host. See [Section 14](#14-imessage-integration-macos-host-only) if you need it.

---

## 9. Configuration Fixes & Gotchas

During the initial installation, several configuration validation errors were encountered. This section documents each issue and the fix applied, so you can avoid them.

### 9.1 Error: `agents.defaults.model` — Invalid input: expected object, received string

**Problem:** The `model` field under `agents.defaults` was set as a plain string:

```json5
// WRONG
agents: {
  defaults: {
    model: "google/gemini-3-flash-preview",  // String — rejected
  },
},
```

**Fix:** Wrap it in an object with a `primary` key:

```json5
// CORRECT
agents: {
  defaults: {
    model: {
      primary: "google/gemini-3-flash-preview",  // Object with primary key
    },
  },
},
```

---

### 9.2 Error: `tools: Unrecognized key: "browser"` / `Unknown config keys: tools.browser`

**Problem:** The `browser` config was nested under `tools`:

```json5
// WRONG
tools: {
  browser: {
    headless: true,
  },
},
```

**Fix:** Move `browser` to the **top level** of the config (it is NOT a sub-key of `tools`):

```json5
// CORRECT — browser is a top-level key
tools: {
  web: { ... },
},

browser: {
  headless: true,
},
```

---

### 9.3 Error: `models.providers.anthropic/openai` — expected string/array, received undefined

**Problem:** If you include Anthropic or OpenAI provider blocks, they require `baseUrl` and `models` fields. The original template referenced these providers without complete configuration.

**Fix:** Either:

**(a)** Remove provider blocks entirely if you only use Gemini (recommended for this POC):

```json5
// Just define models under agents.defaults.models — no providers block needed for Gemini
agents: {
  defaults: {
    models: {
      "google/gemini-3-flash-preview": { alias: "gemini-flash" },
    },
  },
},
```

**(b)** Or, if you want Anthropic/OpenAI, provide the full provider config:

```json5
models: {
  providers: {
    anthropic: {
      baseUrl: "https://api.anthropic.com",
      models: ["claude-3-5-sonnet-20241022"],
    },
    openai: {
      baseUrl: "https://api.openai.com/v1",
      models: ["gpt-4"],
    },
  },
},
```

---

### 9.4 Error: `gateway.bind: Invalid input`

**Problem:** The `bind` value wasn't recognized. OpenClaw expects specific bind modes.

**Fix:** Use the string `"lan"` to bind to all LAN interfaces (required for Docker port mapping to work):

```json5
gateway: {
  bind: "lan",   // Binds to 0.0.0.0 inside container, mapped to host via Docker
  port: 18789,
},
```

---

### 9.5 Fix: Running `openclaw doctor --fix` Inside the Container

If you still encounter config validation errors after starting the container, run the doctor command **inside** the container (not on the host):

```bash
# WRONG — openclaw is not installed on the host
openclaw doctor --fix
# zsh: command not found: openclaw

# CORRECT — run inside the container
docker exec -it openclaw-poc openclaw doctor --fix
```

---

### 9.6 Fix: Entrypoint Config Copy Behavior

The `entrypoint.sh` script copies `config/openclaw.json` from the read-only mount into the writable Docker volume on each startup. If you update the config on the host, you may need to **tear down volumes** for the change to take effect:

```bash
# Force a clean restart after config changes
docker compose down -v && docker compose up -d --build
```

This ensures the old config cached in the `openclaw-state` volume is replaced.

---

## 10. Build and Start the Container

### 10.1 Build the Docker Image

```bash
cd ~/OpenClaw
docker compose build
```

This builds a Docker image based on `node:22-slim` that:
- Installs `git`, `curl`, `ca-certificates`, `jq`, `openssh-client`
- Installs `openclaw@latest` globally via npm
- Creates the directory structure under `/home/node/.openclaw/`
- Sets up the entrypoint script
- Runs as the `node` user (non-root)

### 10.2 Start the Container

```bash
docker compose up -d
```

Expected output:

```
[+] Running 3/3
 ✔ Network openclaw_openclaw-network  Created
 ✔ Volume "openclaw_openclaw-state"   Created
 ✔ Container openclaw-poc             Started
```

### 10.3 Watch the Logs

```bash
docker compose logs -f
```

Wait for the gateway to fully initialize (typically 10-30 seconds). A healthy startup shows no config validation errors.

Press `Ctrl+C` to stop tailing logs.

---

## 11. Verify the Installation

### 11.1 Check Container Status

```bash
docker ps
```

Expected output:

```
CONTAINER ID   IMAGE              COMMAND                  STATUS                    PORTS                      NAMES
xxxxxxxxxx     openclaw-openclaw  "/home/node/entrypoi…"   Up X minutes (healthy)    0.0.0.0:18789->18789/tcp   openclaw-poc
```

The `(healthy)` status means the health check passed.

### 11.2 Test the Health Endpoint

```bash
curl -s http://localhost:18789/health | jq .
```

### 11.3 Check Environment Variables Inside Container

```bash
docker exec openclaw-poc env | grep -E "(API_KEY|GATEWAY_TOKEN|OPENCLAW)"
```

### 11.4 Check OpenClaw Status

```bash
docker exec openclaw-poc openclaw status
```

### 11.5 Run the Test Script

```bash
chmod +x scripts/test-api.sh
./scripts/test-api.sh
```

### 11.6 Test from Outside the VM

From your local machine, verify the gateway is accessible:

```bash
curl -s http://<YOUR_EC2_PUBLIC_IP>:18789/health | jq .
```

> If this fails, check your EC2 Security Group allows inbound TCP on port 18789 from your IP.

---

## 12. Access the Web UI

Open a browser and navigate to:

```
http://<YOUR_EC2_PUBLIC_IP>:18789
```

This opens the OpenClaw **Control UI** where you can:
- Chat with the agent
- View agent status
- Monitor tool usage
- Access session history

### Authentication

The Control UI uses token-based auth. Enter the `OPENCLAW_GATEWAY_TOKEN` value from your `.env` file when prompted.

---

## 13. Interacting with OpenClaw

### 13.1 Via Web UI

Open `http://<YOUR_EC2_PUBLIC_IP>:18789` in your browser.

### 13.2 Via CLI (Inside Container)

```bash
# Open the terminal UI
docker exec -it openclaw-poc openclaw tui

# Send a single message
docker exec openclaw-poc openclaw message "Hello, search for the latest AI news"

# Check agent status
docker exec openclaw-poc openclaw status
```

### 13.3 Via API (WebSocket)

The Gateway exposes a WebSocket API on port 18789. See the [OpenClaw API docs](https://docs.clawd.bot/reference/rpc) for details.

### 13.4 Example Tasks to Test

| Capability         | Example Prompt                                                     |
|--------------------|--------------------------------------------------------------------|
| **Web Search**     | "Search for the latest news about AI agents"                       |
| **Web Fetch**      | "Fetch and summarize the content from https://example.com"         |
| **File Operations**| "Create a file called test.txt with some content, then read it"    |
| **Browser**        | "Navigate to https://example.com and tell me what's on the page"   |
| **Memory**         | "Remember that my project deadline is March 15, then recall it"    |
| **Code Execution** | "Write a Python script that calculates fibonacci numbers and run it"|

---

## 14. iMessage Integration (macOS Host Only)

> **Note:** This section only applies if you are running OpenClaw on a **macOS machine** (not a standard AWS EC2 Linux instance). Skip this section for AWS deployments.

The iMessage channel works by having the Docker container SSH back to the macOS host to run the `imsg` CLI tool.

### Prerequisites

1. macOS host with **Messages.app signed in** (iMessage active)
2. **Remote Login enabled**: System Settings → General → Sharing → Remote Login
3. **Full Disk Access** for Terminal and sshd
4. **Automation permission** for Terminal to control Messages.app
5. `imsg` CLI installed: `brew install steipete/tap/imsg`

### How It Works

```
┌─────────────────────────┐   SSH (imsg rpc)   ┌──────────────────────────┐
│ Docker container        │────────────────────▶│ Host Mac                 │
│ (openclaw gateway)      │  host.docker.internal│ - Messages.app signed in │
│ - channels.imessage     │◀────────────────────│ - imsg CLI installed     │
└─────────────────────────┘                     └──────────────────────────┘
```

### Add to `openclaw.json`

```json5
channels: {
  imessage: {
    enabled: true,
    cliPath: "/home/node/.openclaw/scripts/imsg-ssh",
    remoteHost: "<your-user>@host.docker.internal",
    dbPath: "/Users/<your-user>/Library/Messages/chat.db",
    includeAttachments: true,
    dmPolicy: "open",
    allowFrom: ["*"],
    groupPolicy: "open",
    groupAllowFrom: ["*"],
    textChunkLimit: 4000,
    mediaMaxMb: 16,
  },
},
```

### Test SSH from Container to Host

```bash
docker exec -it openclaw-poc ssh -o StrictHostKeyChecking=no \
  -o UserKnownHostsFile=/dev/null \
  -i /home/node/.ssh/id_ed25519 \
  <your-user>@host.docker.internal "/opt/homebrew/bin/imsg chats --limit 1"
```

A successful response looks like:

```
Warning: Permanently added 'host.docker.internal' (ED25519) to the list of known hosts.
[4148]  (41646(smsft)) last=2026-02-06T17:42:23.924Z
```

### Ensure `.env` Has the SSH Key Path

```bash
IMSG_SSH_KEY_PATH=~/.ssh/id_ed25519
```

And the `docker-compose.yml` mounts it:

```yaml
volumes:
  - ${IMSG_SSH_KEY_PATH:-~/.ssh/id_ed25519}:/home/node/.ssh/id_ed25519:ro
```

---

## 15. Maintenance & Operations

### View Logs

```bash
# Follow logs in real time
docker compose logs -f

# View last 100 lines
docker compose logs --tail 100
```

### Restart the Container

```bash
docker compose restart
```

### Update Configuration (After Editing `config/openclaw.json`)

```bash
# Must tear down volumes so entrypoint.sh copies the fresh config
docker compose down -v && docker compose up -d
```

### Rebuild After Dockerfile Changes

```bash
docker compose up -d --build
```

### Stop Everything

```bash
docker compose down
```

### Full Reset (Remove All State and Volumes)

```bash
docker compose down -v
docker compose up -d --build
```

### Update OpenClaw to Latest Version

```bash
# Rebuild the image (Dockerfile uses openclaw@latest)
docker compose build --no-cache
docker compose down -v && docker compose up -d
```

### Backup Workspace

```bash
# The workspace is mounted from the host, so back up the directory
tar czf openclaw-workspace-backup-$(date +%Y%m%d).tar.gz workspace/
```

### Backup State Volume

```bash
# Create a backup of the Docker volume
docker run --rm -v openclaw_openclaw-state:/data -v $(pwd):/backup \
  alpine tar czf /backup/openclaw-state-backup-$(date +%Y%m%d).tar.gz -C /data .
```

---

## 16. Troubleshooting

### Container won't start / config errors in logs

```bash
# Check logs for config validation errors
docker compose logs | head -50

# Common issue: stale config in the volume
# Fix: tear down volumes and restart
docker compose down -v && docker compose up -d
```

### "Config invalid" with multiple validation errors

This usually means `openclaw.json` has structural issues. Refer to [Section 9](#9-configuration-fixes--gotchas) for all known fixes. The most common ones:

- `agents.defaults.model` must be an **object** (`{ primary: "..." }`), not a string
- `browser` config goes at the **top level**, not under `tools`
- Don't include empty `anthropic`/`openai` provider blocks if you only use Gemini

### Run Doctor Inside the Container

```bash
# Fix config issues automatically
docker exec -it openclaw-poc openclaw doctor --fix

# Then restart
docker compose restart
```

### Port 18789 not accessible from outside

1. Check EC2 Security Group allows inbound TCP 18789 from your IP
2. Check the container is running and healthy: `docker ps`
3. Check the gateway is listening: `docker exec openclaw-poc curl -s http://localhost:18789/health`
4. Check EC2 instance firewall (UFW): `sudo ufw status`

### Health check keeps failing

```bash
# Check if the process is running inside the container
docker exec openclaw-poc ps aux

# Check if the port is listening
docker exec openclaw-poc curl -s http://localhost:18789/health

# Check resource usage
docker stats openclaw-poc
```

### API key not working

```bash
# Verify the environment variable is set inside the container
docker exec openclaw-poc env | grep GEMINI_API_KEY

# Ensure no extra whitespace or quotes in .env file
cat -A .env | grep GEMINI
```

### Container runs out of memory

```bash
# Check memory usage
docker stats openclaw-poc

# If needed, add memory limits in docker-compose.yml:
# deploy:
#   resources:
#     limits:
#       memory: 2G
```

### "command not found: openclaw" on the host

OpenClaw is installed **inside the container**, not on the host. Always prefix commands with `docker exec`:

```bash
# WRONG
openclaw status

# CORRECT
docker exec openclaw-poc openclaw status
```

---

## 17. Security Hardening for Production

### 17.1 Change the Default Gateway Token

```bash
# Generate a strong token
openssl rand -hex 32

# Update .env
OPENCLAW_GATEWAY_TOKEN=<your-generated-token>
```

### 17.2 Use a Reverse Proxy (Nginx) with HTTPS

```bash
sudo apt install -y nginx certbot python3-certbot-nginx

# Create Nginx config
sudo tee /etc/nginx/sites-available/openclaw <<'EOF'
server {
    listen 80;
    server_name your-domain.com;

    location / {
        proxy_pass http://127.0.0.1:18789;
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection "upgrade";
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }
}
EOF

sudo ln -s /etc/nginx/sites-available/openclaw /etc/nginx/sites-enabled/
sudo nginx -t && sudo systemctl reload nginx

# Get SSL certificate
sudo certbot --nginx -d your-domain.com
```

### 17.3 Restrict Security Group

- Remove direct access to port 18789 from the internet
- Only allow port 443 (HTTPS) via the Nginx reverse proxy
- Restrict SSH (port 22) to your IP only

### 17.4 Enable Automatic Updates

```bash
sudo apt install -y unattended-upgrades
sudo dpkg-reconfigure -plow unattended-upgrades
```

### 17.5 Set Up Log Rotation

Docker handles its own log rotation, but you can configure limits:

```yaml
# Add to docker-compose.yml under the service
logging:
  driver: "json-file"
  options:
    max-size: "10m"
    max-file: "3"
```

---

## Quick Reference — Commands Cheat Sheet

```bash
# === Setup ===
cp .env.example .env                              # Create env file
nano .env                                          # Edit API keys
nano config/openclaw.json                          # Edit config

# === Docker Lifecycle ===
docker compose build                               # Build image
docker compose up -d                               # Start (detached)
docker compose up -d --build                       # Rebuild & start
docker compose down                                # Stop
docker compose down -v                             # Stop + remove volumes
docker compose down -v && docker compose up -d     # Full reset
docker compose restart                             # Restart
docker compose logs -f                             # Follow logs

# === Inside the Container ===
docker exec -it openclaw-poc bash                  # Shell access
docker exec openclaw-poc openclaw status           # Check status
docker exec openclaw-poc openclaw tui              # Terminal UI
docker exec -it openclaw-poc openclaw doctor --fix # Fix config issues
docker exec openclaw-poc env | grep API_KEY        # Verify env vars

# === Health Checks ===
curl http://localhost:18789/health                 # From the VM
curl http://<EC2_IP>:18789/health                  # From outside

# === Backups ===
tar czf workspace-backup.tar.gz workspace/         # Backup workspace
```

---

## Dockerfile Reference

The Dockerfile performs the following:

```dockerfile
FROM node:22-slim

# System deps: git, curl, ca-certificates, jq, openssh-client
RUN apt-get update && apt-get install -y git curl ca-certificates jq openssh-client

# Install OpenClaw globally
RUN npm install -g openclaw@latest

# Create directory structure under /home/node/.openclaw/
# Set ownership to node user, SSH dir permissions to 700

# Copy entrypoint.sh (handles config copy from read-only mount to writable volume)
# Switch to non-root node user
# Expose port 18789
# Health check: curl http://localhost:18789/health every 30s
# Entrypoint: entrypoint.sh → openclaw gateway
```

---

## docker-compose.yml Reference

Key configuration:

| Setting                          | Value / Purpose                                           |
|----------------------------------|-----------------------------------------------------------|
| `container_name`                 | `openclaw-poc`                                            |
| `ports`                          | `18789:18789` — Gateway HTTP + WebSocket                  |
| `extra_hosts`                    | `host.docker.internal:host-gateway` — access host from container |
| `volumes: openclaw-state`        | Named volume for persistent state (config, sessions)      |
| `volumes: ./workspace`           | Bind mount for agent workspace files                      |
| `volumes: ./config/openclaw.json`| Read-only config source (entrypoint copies to volume)     |
| `restart`                        | `unless-stopped` — auto-restart on crash                  |
| `network`                        | `openclaw-network` — isolated bridge network              |

---

*Last updated: February 2026*
*Tested on: Ubuntu 24.04 LTS (AWS EC2 t3.medium), Docker 27.x, OpenClaw latest*
