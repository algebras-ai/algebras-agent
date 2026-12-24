---
name: setup
description: Set up the Algebras translation agent — copies the workflow files into the project and checks that the algebras MCP server is connected with the API key from the plugin's settings
allowed-tools: [Read, Glob, Grep]
---

You are setting up the Algebras translation agent for the user's project. Follow these steps exactly.

The API key never passes through you. In Claude Code it lives in the plugin's settings (the user enters it when enabling the plugin), and the plugin's MCP server sends it to the platform. Don't look for it in the environment, in `.env` or anywhere else on the machine, don't ask the user to paste it into the chat, and don't write it to any file.

## Step 0 — Identify the project root

The user invoked this skill from inside their translation project. Use the current working directory as `PROJECT_ROOT`. If the directory looks like an Algebras plugin cache or a `.algebras` clone rather than an actual project, ask the user to confirm the correct project root before proceeding.

## Step 1 — Copy workflow files (no-clobber)

Copy the workflow instruction files from the plugin into the project root.

Resolve `PLUGIN_ROOT` this way:
- In Claude Code, use `${CLAUDE_PLUGIN_ROOT}` when it is set.
- In Codex, use the installed plugin root that contains this `skills/setup/SKILL.md` file.
- If neither can be resolved, search upward from this skill file until you find `WORKFLOW.md` and `COMMON_MISTAKES.md` together.

Copy from `PLUGIN_ROOT`, skipping any file the project already has:

- `WORKFLOW.md` → `CLAUDE.md` in Claude Code, `AGENTS.md` in Codex. It is the workflow overview and standing rules the agent reads every session.
- `COMMON_MISTAKES.md`, `PROJECT_TYPES.md`, `CONTEXT_REQUIREMENTS.md`, `CONTEXT_SCHEMA.md` → same name.
- `skills/<phase>/SKILL.md` → `skills/<phase>/SKILL.md`, for `onboard`, `glossary`, `glossary-dedupe`, `translate`, `qa` and `sync`. These give sessions in this project a project-scoped skill to invoke even without the plugin, and a plain file to read as a fallback.

Report which files were copied and which were skipped (already existed).

The plugin has no scripts, and setup adds none. Where a phase can use a check script the project already has, it also says how to do the same check without it.

## Step 2 — Check the MCP connection

### Claude Code with the `algebras-agent` plugin

The plugin registers the `algebras` MCP server itself, with the API key from its settings. Don't run `claude mcp add`: it would create a second, conflicting server.

Check that the server works by calling its `list_glossaries` tool.

- **It answers** → the key works. Continue to Step 3.
- **The tool doesn't exist, or the call fails with an authentication error** → the key is missing or wrong. Tell the user, then stop:

  > Create an API key at https://platform.algebras.ai/translation/agent. Then run `/plugin`, open **algebras-agent**, and enter the key in its settings (Algebras API Key). Restart Claude Code and run setup again.

### Codex

Check the same way, with `list_glossaries`. If the `algebras` tools aren't available, tell the user to connect them, then stop:

> Create an API key at https://platform.algebras.ai/translation/agent. Then add this block to `~/.codex/config.toml`, replacing `YOUR_API_KEY` with the key (other ways to connect are in the Codex section of https://github.com/algebras-ai/algebras-agent#codex):
>
> ```toml
> [mcp_servers.algebras]
> url = "https://platform.algebras.ai/api/mcp"
> enabled = true
> http_headers = { "x-api-key" = "YOUR_API_KEY" }
> ```
>
> Restart Codex (check `/mcp` lists `algebras`) and run setup again.

## Step 3 — Update project.json (non-fatal)

If `PROJECT_ROOT/project.json` exists, read it, set `"mcp_url": "https://platform.algebras.ai/api/mcp"`, and write it back. Skip silently if the file doesn't exist.

## Step 4 — Final confirmation

Print:

```
Setup complete.

  Workflow files  →  copied to <PROJECT_ROOT>
  Phase skills    →  copied to <PROJECT_ROOT>/skills/{onboard,glossary,glossary-dedupe,translate,qa,sync}
  MCP server      →  algebras, connected

This agent runs a four-phase pipeline: onboard → glossary → translate → qa. Invoke each
phase's skill by name (e.g. `algebras-agent:onboard`) if your session supports skills,
otherwise follow skills/<phase>/SKILL.md directly — see CLAUDE.md (AGENTS.md in Codex).

Then say: "Translate this project." — optionally with a project type to pick a flow
from PROJECT_TYPES.md, e.g. "Translate this project. Project type: saas"
(games, edtech, fintech, saas, or general). Onboarding asks which fluency checks to
run (none, isolated, context, or both); add e.g. "Fluency: context" to answer up front.
```

People's edits on the platform are picked up by the `sync` skill, which the workflow runs at the start of each session and before each batch.
