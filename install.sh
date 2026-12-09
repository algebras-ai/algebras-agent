#!/usr/bin/env bash
set -euo pipefail

PLATFORM_URL="https://platform.algebras.ai"
GITHUB_RAW="https://raw.githubusercontent.com/algebras-ai/algebras-agent/main"
# <path in the repo>:<path in the project>
WORKFLOW_FILES=(
  plugin/WORKFLOW.md:CLAUDE.md
  workflow/AGENTS.md:AGENTS.md
  workflow/.cursorrules:.cursorrules
  workflow/.windsurfrules:.windsurfrules
  plugin/COMMON_MISTAKES.md:COMMON_MISTAKES.md
  plugin/PROJECT_TYPES.md:PROJECT_TYPES.md
  plugin/CONTEXT_REQUIREMENTS.md:CONTEXT_REQUIREMENTS.md
  plugin/CONTEXT_SCHEMA.md:CONTEXT_SCHEMA.md
)
PHASE_SKILLS=(onboard glossary glossary-dedupe translate qa sync)

# ── Argument parsing ──────────────────────────────────────────────────────────

AGENT_FLAG=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --agent) AGENT_FLAG="${2:-}"; shift 2 ;;
    *) shift ;;
  esac
done

if [[ -n "$AGENT_FLAG" && ! "$AGENT_FLAG" =~ ^(cursor|windsurf|codex)$ ]]; then
  echo "Unknown agent: \"$AGENT_FLAG\". Known values: cursor, windsurf, codex" >&2
  exit 1
fi

# ── Agent detection ───────────────────────────────────────────────────────────

detect_agent() {
  [[ -n "$AGENT_FLAG" ]]    && { echo "$AGENT_FLAG"; return; }
  [[ -d ".cursor" ]]        && { echo "cursor";      return; }
  [[ -d ".windsurf" ]]      && { echo "windsurf";    return; }
  [[ -d "$HOME/.codex" ]]   && { echo "codex";       return; }
  echo ""
}

mcp_config_path() {
  case "$1" in
    cursor)   echo "$PWD/.cursor/mcp.json" ;;
    windsurf) echo "$PWD/.windsurf/mcp.json" ;;
    codex)    echo "$HOME/.codex/config.toml" ;;
  esac
}

agent=$(detect_agent)
if [[ -z "$agent" ]]; then
  cat >&2 <<'EOF'
No agent detected. Re-run with --agent to specify one:

  curl -fsSL https://platform.algebras.ai/install | bash -s -- --agent cursor
  curl -fsSL https://platform.algebras.ai/install | bash -s -- --agent windsurf
  curl -fsSL https://platform.algebras.ai/install | bash -s -- --agent codex
EOF
  exit 1
fi

echo "Detected agent: $agent"

# ── Workflow files ────────────────────────────────────────────────────────────

echo ""
echo "Downloading workflow files..."
for entry in "${WORKFLOW_FILES[@]}"; do
  source_path="${entry%%:*}"
  file="${entry#*:}"
  if [[ -f "$file" ]]; then
    echo "  Skipped: $file (already exists)"
  else
    curl -fsSL "$GITHUB_RAW/$source_path" -o "$file"
    echo "  Copied:  $file"
  fi
done
for phase in "${PHASE_SKILLS[@]}"; do
  file="skills/$phase/SKILL.md"
  if [[ -f "$file" ]]; then
    echo "  Skipped: $file (already exists)"
  else
    mkdir -p "skills/$phase"
    curl -fsSL "$GITHUB_RAW/plugin/$file" -o "$file"
    echo "  Copied:  $file"
  fi
done
mkdir -p tools
for script in run-report.mjs context-readback.mjs platform-sync.mjs upload-context-files.mjs upload-screenshots.mjs; do
  target="tools/$script"
  if [[ -f "$target" ]]; then
    echo "  Skipped: $target (already exists)"
  else
    curl -fsSL "$GITHUB_RAW/tools/$script" -o "$target"
    echo "  Copied:  $target"
  fi
done

# ── API key ───────────────────────────────────────────────────────────────────

# Reuse an existing key: ALGEBRAS_API_KEY from the environment, then from .env.
api_key="${ALGEBRAS_API_KEY:-}"
if [[ -z "$api_key" && -f ".env" ]]; then
  api_key=$(sed -n 's/^ALGEBRAS_API_KEY=//p' .env | tail -n 1 | tr -d '\r' | sed -e 's/^["'"'"']//' -e 's/["'"'"']$//')
fi

if [[ -n "$api_key" ]]; then
  echo ""
  echo "Using ALGEBRAS_API_KEY from your environment or .env."
else
  api_keys_url="$PLATFORM_URL/api-keys"
  printf '\nGet your API key here:\n  %s\n' "$api_keys_url" >&2

  printf '\nPaste your Algebras API key:\n> ' >&2
  IFS= read -r api_key </dev/tty
fi

if [[ -z "$api_key" || "$api_key" == *" "* ]]; then
  echo "Invalid key. Exiting." >&2
  exit 1
fi

# ── .env ─────────────────────────────────────────────────────────────────────

ALGEBRAS_API_KEY="$api_key" ALGEBRAS_PLATFORM_URL="$PLATFORM_URL" python3 - <<'PYEOF'
import os, re

path = ".env"
content = open(path).read() if os.path.exists(path) else ""

def upsert(content, key, value):
    pattern = re.compile(f"^{re.escape(key)}=.*", re.MULTILINE)
    line = f"{key}={value}"
    if pattern.search(content):
        return pattern.sub(line, content)
    sep = "" if (not content or content.endswith("\n")) else "\n"
    return content + sep + line + "\n"

content = upsert(content, "ALGEBRAS_API_KEY",     os.environ["ALGEBRAS_API_KEY"])
content = upsert(content, "ALGEBRAS_PLATFORM_URL", os.environ["ALGEBRAS_PLATFORM_URL"])

with open(path, "w") as f:
    f.write(content)
PYEOF

# ── project.json (non-fatal) ──────────────────────────────────────────────────

if [[ -f "project.json" ]]; then
  ALGEBRAS_PLATFORM_URL="$PLATFORM_URL" python3 - <<'PYEOF' 2>/dev/null || true
import json, os

with open("project.json") as f:
    config = json.load(f)
config["mcp_url"] = f"{os.environ['ALGEBRAS_PLATFORM_URL']}/api/mcp"
with open("project.json", "w") as f:
    json.dump(config, f, indent=2)
    f.write("\n")
PYEOF
fi

# ── MCP config ────────────────────────────────────────────────────────────────

config_path=$(mcp_config_path "$agent")
mkdir -p "$(dirname "$config_path")"

ALGEBRAS_CONFIG_PATH="$config_path" \
ALGEBRAS_AGENT="$agent" \
ALGEBRAS_API_KEY="$api_key" \
ALGEBRAS_PLATFORM_URL="$PLATFORM_URL" \
python3 - <<'PYEOF'
import json, os, sys

path    = os.environ["ALGEBRAS_CONFIG_PATH"]
agent   = os.environ["ALGEBRAS_AGENT"]
api_key = os.environ["ALGEBRAS_API_KEY"]
url     = os.environ["ALGEBRAS_PLATFORM_URL"]

if agent == "codex":
    toml_url = json.dumps(f"{url}/api/mcp")
    toml_key = json.dumps(api_key)
    block = f'''[mcp_servers.algebras]
url = {toml_url}
enabled = true
http_headers = {{ "x-api-key" = {toml_key} }}
'''

    content = ""
    if os.path.exists(path):
        with open(path) as f:
            content = f.read()

    lines = content.splitlines()
    out = []
    i = 0
    replaced = False
    while i < len(lines):
        line = lines[i]
        if line.strip() == "[mcp_servers.algebras]":
            if out and out[-1].strip():
                out.append("")
            out.extend(block.rstrip("\n").splitlines())
            replaced = True
            i += 1
            while i < len(lines):
                stripped = lines[i].strip()
                if stripped.startswith("[") and stripped.endswith("]"):
                    break
                i += 1
            if i < len(lines) and out[-1].strip():
                out.append("")
            continue
        out.append(line)
        i += 1

    if not replaced:
        if out and out[-1].strip():
            out.append("")
        out.extend(block.rstrip("\n").splitlines())

    with open(path, "w") as f:
        f.write("\n".join(out).rstrip() + "\n")
    raise SystemExit(0)

existing = {}
if os.path.exists(path):
    try:
        with open(path) as f:
            existing = json.load(f)
    except json.JSONDecodeError:
        print(f"Warning: {path} has a JSON syntax error — overwriting.", file=sys.stderr)

existing.setdefault("mcpServers", {})["algebras"] = {
    "type": "http",
    "url": f"{url}/api/mcp",
    "headers": {"x-api-key": api_key},
}

with open(path, "w") as f:
    json.dump(existing, f, indent=2)
    f.write("\n")
PYEOF

# ── Done ──────────────────────────────────────────────────────────────────────

printf '\nSetup complete.\n\n'
printf '  Workflow files  →  project root\n'
printf '  API key         →  .env\n'
printf '  MCP server      →  %s\n' "$config_path"
printf '\nOpen your project in %s and say: "Translate this project."\n' "$agent"
printf 'Optionally add a project type to pick a flow: "Project type: games|edtech|fintech|saas|general".\n'
printf 'and the fluency checks to run: "Fluency: none|isolated|context|both".\n'
