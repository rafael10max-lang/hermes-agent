#!/usr/bin/env bash
# Idempotent Cloud Agent bootstrap for hermes-agent.
#
# Sets up the from-source development environment described in
# CONTRIBUTING.md / AGENTS.md:
#   * uv (fast Python package manager) on PATH
#   * a project virtualenv at .venv (Python 3.11)
#   * an editable install with the [all,dev] extras (CLI menus, cron, web
#     dashboard, dev/test tooling, google/youtube skill deps, ...)
#   * a scaffolded ~/.hermes profile (config.yaml, .env, standard dirs)
#
# Safe to run repeatedly: every step checks before it mutates, and the
# editable resync is a no-op when nothing changed.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_ROOT"

export PATH="$HOME/.local/bin:$PATH"

# ── 1. uv ───────────────────────────────────────────────────────────────────
if ! command -v uv >/dev/null 2>&1; then
  echo "▶ installing uv"
  curl -LsSf https://astral.sh/uv/install.sh | sh
fi
export PATH="$HOME/.local/bin:$PATH"
uv --version

# ── 2. virtualenv (Python 3.11, matches CONTRIBUTING.md) ─────────────────────
if [ ! -x ".venv/bin/python" ]; then
  echo "▶ creating .venv (Python 3.11)"
  uv venv .venv --python 3.11
fi

# ── 3. editable install with all extras + dev tooling ────────────────────────
echo "▶ installing hermes-agent (editable, [all,dev])"
VIRTUAL_ENV="$REPO_ROOT/.venv" uv pip install -e ".[all,dev]"

# ── 4. scaffold the ~/.hermes profile (only fills in what's missing) ─────────
HERMES_HOME="${HERMES_HOME:-$HOME/.hermes}"
mkdir -p "$HERMES_HOME"/{cron,sessions,logs,memories,skills}
if [ ! -f "$HERMES_HOME/config.yaml" ]; then
  cp cli-config.yaml.example "$HERMES_HOME/config.yaml"
fi
[ -f "$HERMES_HOME/.env" ] || touch "$HERMES_HOME/.env"

# ── 5. convenience symlink so `hermes` works outside the venv ────────────────
mkdir -p "$HOME/.local/bin"
ln -sf "$REPO_ROOT/.venv/bin/hermes" "$HOME/.local/bin/hermes"

echo "✓ hermes-agent environment ready"
echo "  venv:    $REPO_ROOT/.venv"
echo "  profile: $HERMES_HOME"
"$REPO_ROOT/.venv/bin/hermes" --version || true
