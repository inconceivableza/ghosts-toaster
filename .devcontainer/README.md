# Devcontainer -- ghosts-toaster

This devcontainer uses the **devcontainer-sandbox** host-level firewall for
network isolation. The firewall scripts live in devcontainer-sandbox; only
symlinks to them (`manage-devcontainer.sh`, `manage-services.sh`, ...) are
present here.

> `$PROJECT_DIR` in the commands below refers to the root of this project on
> your host machine (the worktree directory if you are using git worktrees).
>
> **macOS**: run without `sudo` (firewall commands auto-delegate to Colima).
> **Linux**: prefix commands with `sudo`.

## First-Time Setup

Run on the **host machine** (not inside the container):

```bash
cd $PROJECT_DIR
.devcontainer/manage-devcontainer.sh install firewall          # macOS
sudo .devcontainer/manage-devcontainer.sh install firewall     # Linux
```

Then open the project in VSCode and reopen in container.

## Managing the Firewall

All commands run on the **host machine** from the **project root**
(shown without `sudo`; add `sudo` on Linux):

```bash
cd $PROJECT_DIR

# Check status and list allowed domains
.devcontainer/manage-devcontainer.sh status firewall

# Allow an additional domain
.devcontainer/manage-devcontainer.sh add firewall api.example.com

# Stop allowing a domain
.devcontainer/manage-devcontainer.sh remove firewall api.example.com

# Re-resolve all domains after IP changes
.devcontainer/manage-devcontainer.sh refresh firewall

# Tear down the firewall
.devcontainer/manage-devcontainer.sh uninstall firewall
```

## Testing Inside the Container

```bash
# Should succeed (GitHub is always allowed):
curl -I https://api.github.com

# Should fail (blocked):
curl -I https://example.com --connect-timeout 5
```

## Documentation

- [FIREWALL-SETUP.md](https://github.com/inconceivableza/devcontainer-sandbox/blob/main/FIREWALL-SETUP.md) -- Full firewall documentation
- [QUICKSTART.md](https://github.com/inconceivableza/devcontainer-sandbox/blob/main/QUICKSTART.md) -- Quick reference
- [README.md](https://github.com/inconceivableza/devcontainer-sandbox/blob/main/README.md) -- Overview
