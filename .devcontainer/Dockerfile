FROM node:20

ARG TZ
ENV TZ="${TZ:-UTC}"
# Git 2.48+ from source — Debian Bookworm ships 2.39 which predates the
# extensions.relativeWorktrees extension, causing fatal errors inside
# containers when the host Git has enabled it for worktree support.
# The git-core PPA targets Ubuntu and is incompatible with Bookworm's libc.
ARG GIT_VERSION=2.49.0
RUN apt-get update && apt-get install -y --no-install-recommends \
      build-essential libcurl4-gnutls-dev libexpat1-dev gettext libz-dev libssl-dev \
    && curl -fsSL "https://github.com/git/git/archive/refs/tags/v${GIT_VERSION}.tar.gz" | tar xz \
    && cd "git-${GIT_VERSION}" \
    && make prefix=/usr/local all -j"$(nproc)" NO_TCLTK=1 \
    && make prefix=/usr/local install \
    && cd .. && rm -rf "git-${GIT_VERSION}" \
    && apt-get purge -y build-essential \
    && apt-get autoremove -y \
    && apt-get clean && rm -rf /var/lib/apt/lists/*

# Install basic development tools
RUN apt-get update && apt-get install -y --no-install-recommends \
  curl \
  sudo \
  bash \
  bash-completion \
  zsh \
  vim \
  less \
  jq \
  dnsutils \
  ca-certificates \
  python3.11-venv \
  && apt-get clean && rm -rf /var/lib/apt/lists/*
# Persist bash history
RUN mkdir /commandhistory && touch /commandhistory/.bash_history \
  && chown node:node /commandhistory /commandhistory/.bash_history

ENV DEVCONTAINER=true
ENV SHELL=/bin/bash

# Create workspace directory
RUN mkdir -p /workspace && chown node:node /workspace
WORKDIR /workspace

# Set up non-root user with sudo rights
RUN usermod -aG sudo node \
  && echo '%sudo ALL=(ALL) NOPASSWD:ALL' >> /etc/sudoers

USER node

ENV NPM_CONFIG_PREFIX=/home/node/.local
ENV PATH="/home/node/bin:/home/node/.local/bin:${PATH}"

# Creates ~/bin and ensures it takes priority over ~/.local/bin in login shells.
# The default ~/.profile prepends both dirs but adds ~/.local/bin last, making it win.
# The appended line re-prepends ~/bin after all default additions, restoring priority.
RUN mkdir /home/node/bin \
  && echo 'PATH="$HOME/bin:$PATH"' >> /home/node/.profile

# Wrapper at ~/bin/claude to default to --permission-mode bypassPermissions.
# Lives in ~/bin/ which is earlier in PATH than ~/.local/bin/, so it takes
# precedence.  The real binary stays at ~/.local/bin/claude — 'claude update' replaces
# that file but never touches ~/bin/, making the wrapper upgrade-resilient.
# CCS and other tools that resolve 'claude' via PATH find the wrapper automatically.
RUN printf '%s\n' \
       '#!/bin/bash' \
       'REAL=/home/node/.local/bin/claude' \
       '# Quick connectivity check -- warn if claude backend is not reachable.' \
       'if ! curl -IsS --max-time 2 "https://api.anthropic.com/" >/dev/null 2>&1; then' \
       '  echo "[warn] Cannot reach api.anthropic.com -- firewall may be blocking access." >&2' \
       '  echo "  Run: sudo .devcontainer/manage-devcontainer.sh refresh firewall" >&2' \
       'fi' \
       'for arg in "$@"; do' \
       '  if [[ "$arg" == "--permission-mode" || "$arg" == --permission-mode=* ]]; then' \
       '    exec "$REAL" "$@"' \
       '  fi' \
       'done' \
       'exec "$REAL" --permission-mode bypassPermissions "$@"' \
     > /home/node/bin/claude \
  && chmod +x /home/node/bin/claude

# Trust all directories in git — the mounted workspace may be owned by the host
# user's UID which differs from the container's node UID, causing git 2.36+
# "dubious ownership" errors.
RUN git config --global safe.directory '*'

# Install Claude Code using the native installer (npm installation is deprecated).
# The binary is placed at ~/.local/bin/claude.
RUN curl -fsSL https://claude.ai/install.sh | bash

# Install ccusage for Claude Code cost/usage tracking.
# Reads JSONL logs from ~/.claude/ and reports token usage and costs.
# Usage: ccusage daily [--json], ccusage monthly, ccusage session
RUN npm install -g ccusage@latest

# Install CCS (Claude Code Switcher) for multi-account and multi-provider switching.
# Wraps the claude CLI with profile isolation and model routing.
# Usage: ccs (default profile), ccs --profile <name>, ccs glm (GLM-5.1 routing)
RUN npm install -g @kaitranntt/ccs

# Helper: check that the devcontainer firewall allows the first few allowed-domains entries.
# Helper: check Claude connectivity and login status.
RUN printf '%s\n' \
       '#!/bin/bash' \
       'DOMAINS_FILE="/workspace/.devcontainer/allowed-domains"' \
       '[ -f "$DOMAINS_FILE" ] || { echo "No allowed-domains file at $DOMAINS_FILE" >&2; exit 1; }' \
       'count=0' \
       'failed=0' \
       'while IFS= read -r domain; do' \
       '  case "$domain" in "#"*|"") continue ;; esac' \
       '  [ "$count" -ge 5 ] && break' \
       '  count=$((count+1))' \
       '  if curl -IsS --max-time 5 "https://$domain/" >/dev/null 2>&1; then' \
       '    printf "[ok]   %s\n" "$domain"' \
       '  else' \
       '    printf "[FAIL] %s\n" "$domain"' \
       '    failed=$((failed+1))' \
       '  fi' \
       'done < "$DOMAINS_FILE"' \
       'if [ "$failed" -eq 0 ]; then' \
       '  echo "Firewall check: all domains accessible"' \
       'else' \
       '  echo "Firewall check: $failed domain(s) not accessible"' \
       '  echo "  Refresh: sudo .devcontainer/manage-devcontainer.sh refresh firewall"' \
       'fi' \
     > /home/node/.local/bin/check-devc-firewall \
  && chmod +x /home/node/.local/bin/check-devc-firewall \
  && printf '%s\n' \
       '#!/bin/bash' \
       'ok=true' \
       'for domain in api.anthropic.com platform.claude.com; do' \
       '  if curl -IsS --max-time 3 "https://$domain/" >/dev/null 2>&1; then' \
       '    echo "[ok] $domain accessible"' \
       '  else' \
       '    echo "[FAIL] Cannot reach $domain"' \
       '    ok=false' \
       '  fi' \
       'done' \
       'if [ -f "$HOME/.claude/credentials.json" ] || [ -f "$HOME/.claude/.credentials.json" ]; then' \
       '  echo "[ok] Claude credentials found"' \
       'elif grep -qE "\"customApiKeyResponses\"\\s*:\\s*\\{[[:space:]]*\"" "$HOME/.claude/.claude.json" 2>/dev/null; then' \
       '  echo "[ok] Claude credentials found (API key login)"' \
       'elif [ -n "$ANTHROPIC_API_KEY" ]; then' \
       '  echo "[ok] Claude credentials: ANTHROPIC_API_KEY set"' \
       'else' \
       '  echo "[warn] Claude credentials not found -- run: claude auth login, or set ANTHROPIC_API_KEY"' \
       'fi' \
       'if [ "$ok" = "false" ]; then' \
       '  echo ""' \
       '  echo "To restore access: sudo .devcontainer/manage-devcontainer.sh refresh firewall"' \
       '  exit 1' \
       'fi' \
     > /home/node/.local/bin/check-claude-access \
  && chmod +x /home/node/.local/bin/check-claude-access

# Shortcut: manage-emulator delegates to the project's manage-emulator.sh.
RUN printf '%s\n' \
       '#!/bin/bash' \
       'script=/workspace/.devcontainer/manage-emulator.sh' \
       'if [ ! -f "$script" ]; then' \
       '  echo "manage-emulator.sh not found in this project." >&2' \
       '  echo "Install with: manage-devcontainer.sh install --with-android-emulator or --with-ios-simulator" >&2' \
       '  exit 1' \
       'fi' \
       'exec "$script" "$@"' \
     > /home/node/.local/bin/manage-emulator \
  && chmod +x /home/node/.local/bin/manage-emulator \
  && printf '%s\n' \
       '#!/bin/bash' \
       'script=/workspace/.devcontainer/manage-emulator.sh' \
       'if [ ! -f "$script" ]; then' \
       '  echo "manage-emulator.sh not found in this project." >&2' \
       '  echo "Install with: manage-devcontainer.sh install --with-android-emulator" >&2' \
       '  exit 1' \
       'fi' \
       'exec "$script" --android "$@"' \
     > /home/node/.local/bin/manage-android \
  && chmod +x /home/node/.local/bin/manage-android \
  && printf '%s\n' \
       '#!/bin/bash' \
       'script=/workspace/.devcontainer/manage-emulator.sh' \
       'if [ ! -f "$script" ]; then' \
       '  echo "manage-emulator.sh not found in this project." >&2' \
       '  echo "Install with: manage-devcontainer.sh install --with-ios-simulator" >&2' \
       '  exit 1' \
       'fi' \
       'exec "$script" --ios "$@"' \
     > /home/node/.local/bin/manage-ios \
  && chmod +x /home/node/.local/bin/manage-ios


# Install uv (Python package manager, used by observability hook scripts)
RUN curl -LsSf https://astral.sh/uv/install.sh | sh

# Pre-build the planq daemon venv from requirements.txt so packages are available
# at container startup without needing network access (the sandbox firewall is
# already up). planq-setup.sh updates the venv at container start if requirements
# change between image builds.
COPY .claude/requirements.txt /tmp/planq-requirements.txt
RUN python3 -m venv /home/node/.local/devcontainer-sandbox/planq-venv \
  && /home/node/.local/devcontainer-sandbox/planq-venv/bin/pip install --quiet -r /tmp/planq-requirements.txt

# Note: Firewall is managed at the host Docker level, not inside the container.
# See the devcontainer-sandbox README for details.
