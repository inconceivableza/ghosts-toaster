# Devcontainer Sandbox — Claude Code Guide

This file is read automatically by Claude Code when running inside this devcontainer.
It describes the sandbox facilities installed and how to use them correctly.

## Network Firewall

Outbound traffic is restricted to domains listed in `.devcontainer/allowed-domains`.
If a network request fails (package fetch, API call, download), the domain is probably blocked.

**To unblock a domain**, tell the user:

> "I need access to `example.com` to [reason]. Please run:
> `.devcontainer/manage-devcontainer.sh add firewall example.com`"

The firewall updates immediately after that command — no restart or rebuild needed.

Other useful firewall commands (run on the host, not inside the container):

```bash
# List currently allowed domains
.devcontainer/manage-devcontainer.sh status firewall

# Remove a domain
.devcontainer/manage-devcontainer.sh remove firewall example.com
```

## Path Layout

Paths inside the container are **not the same** as paths on the host machine.

| Inside container | Meaning |
|---|---|
| `/workspace` | Project root (always, regardless of project name) |
| `/workspace/.devcontainer` | Sandbox config files |

The host's path to this project (e.g. `/Users/…/ghosts-toaster` or `/home/…/ghosts-toaster`) is different. Do not assume `/workspace` exists on the host or that any path is valid across the container boundary.

### Git Worktrees

If git linked worktrees are in use, each worktree has its own container with `/workspace` pointing to that worktree's root. The host path includes a worktree suffix (e.g. `ghosts-toaster-my-branch`) while `/workspace` is always the same inside each container instance.

When you need to pass the host-side workspace path to a host tool, use the environment variable `DEVCONTAINER_WORKSPACE` (set automatically by the devcontainer).

## Agent Profiles (CCS)

CCS (Claude Code Switcher) is installed for multi-account switching and model routing.
Manage profiles with `planq profiles`:

```bash
planq profiles list              # Show available profiles
planq profiles active            # Show current profile
planq profiles switch <name>     # Switch to a different profile
planq profiles init              # Set up all profiles (after container rebuild)
```

To use GLM-5.1 (cheaper alternative model) for a task: `ccs glm` in a separate terminal.
This routes to Z.AI's GLM-5.1 API (~4x cheaper than Sonnet, #1 on SWE-Bench Pro).
GLM has a 200K context limit (vs Claude's 1M).

## Host Process Safety

**Never suggest `kill <PID>` for sandbox infrastructure processes.** The Colima VM, SSH reverse tunnels, Appium, and emulator-control all appear as ordinary processes in `ps` output on the macOS host. Killing the wrong one is catastrophic: killing the Colima VM process terminates all running devcontainers and destroys every active agent session.

Use the managed commands instead:

| Need | Safe command (run on macOS host) |
|---|---|
| Restart crashed WDA | `manage-emulator.sh --ios wda smoke phone` |
| Relaunch WDA explicitly | `manage-emulator.sh --ios wda start phone` |
| Fix/replace a port-forward tunnel | `manage-services.sh port-forward setup <port> [--target <new-ip>:<port>]` |
| Remove a port-forward tunnel | `manage-services.sh port-forward teardown <port>` |

If you identify a PID you think should be killed, first verify it with `ps -p <pid> -o pid,ppid,command` and show the result to the user for confirmation before proceeding.
