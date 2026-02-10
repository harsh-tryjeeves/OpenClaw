# OpenClaw Docker POC
# Based on Node.js 22 LTS
FROM node:22-slim

# Install system dependencies (openssh-client for iMessage SSH bridge)
RUN apt-get update && apt-get install -y \
    git \
    curl \
    ca-certificates \
    jq \
    openssh-client \
    && rm -rf /var/lib/apt/lists/*

# Set working directory
WORKDIR /app

# Install OpenClaw via npm (can be switched to git install)
RUN npm install -g openclaw@latest

# Create OpenClaw directories and SSH dir with proper permissions
RUN mkdir -p /home/node/.openclaw/workspace \
    && mkdir -p /home/node/.openclaw/agents \
    && mkdir -p /home/node/.openclaw/scripts \
    && mkdir -p /home/node/.ssh \
    && mkdir -p /home/node/config-source \
    && chown -R node:node /home/node/.openclaw \
    && chown -R node:node /home/node/.ssh \
    && chown -R node:node /home/node/config-source \
    && chmod 700 /home/node/.ssh

# Copy entrypoint script
COPY --chown=node:node scripts/entrypoint.sh /home/node/entrypoint.sh
RUN chmod +x /home/node/entrypoint.sh

# Set environment variables
ENV OPENCLAW_STATE_DIR=/home/node/.openclaw
ENV OPENCLAW_HOME=/home/node/.openclaw
ENV NODE_ENV=production
ENV PATH="/usr/local/bin:${PATH}"

# Switch to node user
USER node

# Expose Gateway port
EXPOSE 18789

# Health check
HEALTHCHECK --interval=30s --timeout=10s --start-period=40s --retries=3 \
    CMD curl -f http://localhost:18789/health || exit 1

# Entrypoint copies config into writable volume, then runs the command
ENTRYPOINT ["/home/node/entrypoint.sh"]
CMD ["openclaw", "gateway"]
