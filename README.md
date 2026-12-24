# Algebras Localization Agent

AI-powered localization workflow with automated QA and real-time fluency scoring via [Algebras](https://platform.algebras.ai).

Works with Claude Code, Cursor, Codex, Windsurf, GitHub Copilot, or any agent that supports MCP tools.

> **AI agents:** asked to localize a project with Algebras? Read **[AGENTS.md](AGENTS.md)** and follow it step by step. In short:
> 1. Read the API key from `ALGEBRAS_API_KEY` (environment or `.env`).
> 2. Connect the MCP server `https://platform.algebras.ai/api/mcp` with header `x-api-key: <key>`.
> 3. Use the `Project type:` flow from [`plugin/PROJECT_TYPES.md`](plugin/PROJECT_TYPES.md) (`games`, `edtech`, `fintech`, `saas`, or `general`).
> 4. Run the workflow in [`plugin/WORKFLOW.md`](plugin/WORKFLOW.md): onboard → glossary → translate → qa.

---

## Quick start

1. Open **[platform.algebras.ai/translation/agent](https://platform.algebras.ai/translation/agent)**, create an API key, and save it as `ALGEBRAS_API_KEY` in your project's environment or `.env`.
2. Open your repo in Claude Code, Codex, Cursor, Windsurf, Copilot, or any coding agent, and paste the prompt from that page:

   ```
   Localize this project with Algebras.
   Follow the instructions in https://github.com/algebras-ai/algebras-agent
   Use the API key from ALGEBRAS_API_KEY.
   Project type: <games|edtech|fintech|saas|general>
   Use the <type> flow from the agent instructions.
   ```

3. The agent connects to Algebras, builds your localization context, translates, runs QA, and leaves the result on a new git branch (`algebras/localize-<date>`) for you to review like any other change.

To install the agent permanently in your tool instead (plugin or MCP config), see [Install](#install).

### Project types

| Type | Use it for | The flow emphasizes |
|---|---|---|
| `games` | Games | UI, quests, item names, lore |
| `edtech` | Education products | Lessons, quizzes, course pages |
| `fintech` | Payments, banking, wallets, insurance | Money states, fees, disclaimers, statements |
| `saas` | Software products | App UI, emails, help center |
| `general` | Any other project | Detected from your files, per file |

Each flow is defined in [`plugin/PROJECT_TYPES.md`](plugin/PROJECT_TYPES.md).

### Fluency checks

During onboarding the agent asks which fluency checks to run, and records the answer in `project.json` (add e.g. `Fluency: context` to the prompt to answer up front):

| Setting | What is scored | Approx. cost per string of N words |
|---|---|---|
| `none` | Nothing | N |
| `isolated` | A no-glossary translation, scored on its own (context-free) | 2N + 10 |
| `context` | The written translation, scored with its neighbor strings and approved choices (context-aware) | N + 10 |
| `both` | Both scores | 2N + 20 |

Scores land in `fluency_report.csv`. They are a self-check of the agent's own translation, not an independent review.

### Using a project created in the platform

If you created the project in the Algebras platform first (name, type, languages, optional glossary), add `Project id: <id>` to the prompt. The agent reads that project before anything else. If it already has strings, the agent works from them. If it's empty, the agent finds the strings in your repo and imports them into that project. Either way it uses the project's languages and glossary, tells you where your files disagree with them, and never creates a second project.

### Prepare your project folder

Put any brief, style guide, character list, glossary, or screenshots in the project folder next to the translation files. Any file name is fine — the agent classifies files by their contents. What to include, and which facts each target language forces, is in [`plugin/CONTEXT_REQUIREMENTS.md`](plugin/CONTEXT_REQUIREMENTS.md). Missing context doesn't block translation: the agent asks at most five questions and writes the rest to `client_questions.md` for you to forward to the client.

### What the agent builds from your repo

| | |
|---|---|
| **Glossary** | Extracted from your code and UI strings, checked against established translations, and confirmed by you. Stored on the Algebras platform. |
| **Translation memory** | Translations already in your repo are kept and reused as the reference for terminology and style. They aren't translated again. Every translation the agent writes is recorded as a draft on the platform; you approve, edit or reject drafts in chat at the end of QA or in the platform's review screen. Translation memory reuses only approved translations with the same source text, speaker and addressee; only misses are translated. |
| **Context files** | Specs, docs, lore and style guides found in your repo are classified by what they cover and read before glossary extraction and each translation batch. |
| **Context facts** | Who speaks, to whom, formal or informal, what a placeholder stands for — recorded only from a cited source and stored on your Algebras platform project, where you can review and edit them. Open points go to `client_questions.md`, and the translation avoids committing to them. |
| **Screenshots** | Screenshots already in your repo are linked to strings by column or file name, stored on the platform and used as context. Automatic capture is coming soon. |

---


### Working with the platform

The platform project stays in step with your repo. Context, context files, screenshots, draft translations and fluency scores are stored there, and people review them on the project page. When a session starts and before each translation batch, the agent polls for what they changed and the `sync` skill writes approved text back into your files. Your repo's parser does the writing; if a file has uncommitted changes, the agent asks first. Before the first send, the agent lists what it will send, including files and screenshots, and waits for your yes. The agent works through the Algebras MCP tools and API; it gives you a link to the project page for review and never drives a browser unless you ask it to.

## Install

### Claude Code

> **Note:** Plugin commands require the Claude Code CLI (`claude` in your terminal). They are not available in the Claude Code web app or desktop app.

Run these commands in the Claude Code CLI from your project directory:

```bash
claude plugin marketplace add algebras-ai/algebras-agent
claude plugin install algebras-agent@algebras-agent
```

Claude Code asks for your Algebras API key when the plugin is enabled (create one at https://platform.algebras.ai/translation/agent). The key is stored in the plugin's settings, never in your project. Then start an interactive session and run the setup skill, which checks the connection:

```
claude
```

```
/algebras-agent:setup
```

The MCP server connects automatically once the plugin has your API key (declared in `plugin.json`). To change the key later, run `/plugin`, open **algebras-agent** and edit its settings, then `/reload-plugins`.

### Codex

Add the Algebras plugin marketplace, then install the plugin from Codex:

```bash
codex plugin marketplace add algebras-ai/algebras-agent
codex
```

Inside Codex, open the plugin browser:

```
/plugins
```

Install `algebras-agent`, then run the setup skill:

```
$setup
```

Restart Codex when prompted. You can verify the Algebras MCP server from:

```
/mcp
```

The Codex plugin doesn't hold your API key. If `/mcp` doesn't list `algebras`, create a key at https://platform.algebras.ai/translation/agent and add this block to `~/.codex/config.toml`, or run the installer below with `--agent codex`:

```toml
[mcp_servers.algebras]
url = "https://platform.algebras.ai/api/mcp"
enabled = true
http_headers = { "x-api-key" = "YOUR_API_KEY" }
```

### Cursor / Windsurf / Codex fallback

Run from your project root:

```bash
curl -fsSL https://platform.algebras.ai/install | bash
```

The script gives you a link to get the API key, downloads the workflow files, and writes the MCP config automatically (`.cursor/mcp.json`, `.windsurf/mcp.json`, or `~/.codex/config.toml`).

If your agent isn't auto-detected, pass `--agent` explicitly:

```bash
curl -fsSL https://platform.algebras.ai/install | bash -s -- --agent cursor
curl -fsSL https://platform.algebras.ai/install | bash -s -- --agent windsurf
curl -fsSL https://platform.algebras.ai/install | bash -s -- --agent codex
```

---

## Translate

Once installed, open your project in your agent and send:

```
Translate this project.
```

Add a project type to pick a flow, e.g. `Translate this project. Project type: saas`. Or paste the full prompt from the [Quick start](#quick-start) — it works with or without the install step.

The agent onboards your project, builds a glossary, translates, and runs QA, asking you to confirm at each step. In a git repository it works on its own branch and commits the result at the end.

---

## What's included

| File | Purpose |
|------|---------|
| `plugin/WORKFLOW.md` | Workflow for Claude Code and Claude Desktop (the installer copies it into projects as `CLAUDE.md`) |
| `workflow/AGENTS.md` | Workflow for OpenAI Codex / Agents |
| `workflow/.cursorrules` | Workflow for Cursor |
| `workflow/.windsurfrules` | Workflow for Windsurf |
| `.github/copilot-instructions.md` | Workflow for GitHub Copilot |
| `PROJECT_TYPES.md` | The `games`, `edtech`, `fintech`, `saas` and `general` flows |
| `CONTEXT_REQUIREMENTS.md` | Client context the agent expects, the fact model, and which facts each target language forces |
| `COMMON_MISTAKES.md` | Error taxonomy from real-world LQA |
| `skills/<phase>/SKILL.md` | The phases: `onboard`, `glossary`, `translate`, `qa`, plus optional `glossary-dedupe` |
| `tools/run-report.mjs` | Checks a run from the agent's logs: translation memory reuse, recorded translations, glossary compliance before and after the final pass |
| `tools/context-readback.mjs` | Compares the local context files with what the platform project holds after an import: facts, statuses and sources |
| `tools/platform-sync.mjs`, `tools/upload-*.mjs` | Platform polling and context-file/screenshot uploads for setups outside the Claude Code plugin (they read `ALGEBRAS_API_KEY` from the environment or `.env`) |
| `capture/` | Screenshot capture (Python) |

`plugin/` is the Claude Code / Codex plugin. It holds only Markdown and JSON: no images, no scripts and no hooks. `install.sh` copies the scripts from `tools/` into a project's `tools/`.

[`AGENTS.md`](AGENTS.md) at the repository root is the entry point for agents that follow this repo's URL without installing anything.

## GitHub Actions (CI/CD)

Automate translation in any repo's CI pipeline — no manual setup required.

### Quick start

1. Add these secrets in your repo: **Settings → Secrets and variables → Actions**

   | Secret | Value |
   |--------|-------|
   | `ALGEBRAS_API_KEY` | From [platform.algebras.ai/api-keys](https://platform.algebras.ai/api-keys) |
   | `ANTHROPIC_API_KEY` | From [console.anthropic.com](https://console.anthropic.com) |

2. Copy `.github/workflows/translate.example.yml` from this repo into your project's `.github/workflows/` and adjust the `paths` trigger to match your locale files.

3. Push to `main` (or trigger via **Actions → Translate → Run workflow**).

### What the action does

On each run the action:
1. Downloads the latest workflow prompt files from this repo
2. Checks `project.json` — exits early if all strings are already translated (`skip-if-complete: true`)
3. Writes a temporary MCP config pointing to the Algebras platform
4. Installs the Claude CLI and runs it non-interactively against your project
5. The agent runs the full workflow: **Onboard → Glossary → Translate → QA** (skips phases that are already done)
6. Detects changed files via `git diff`; commits and pushes (or opens a PR)

### Inputs

| Input | Default | Description |
|-------|---------|-------------|
| `algebras-api-key` | — | **Required.** Algebras API key |
| `llm-provider` | `anthropic` | `anthropic` or `gemini` |
| `anthropic-api-key` | — | Required if provider is `anthropic` |
| `gemini-api-key` | — | Required if provider is `gemini` |
| `algebras-platform-url` | `https://platform.algebras.ai` | Override for self-hosted |
| `commit-changes` | `true` | Commit translated files |
| `create-pr` | `false` | Open a PR instead of pushing directly |
| `skip-if-complete` | `true` | Exit early if nothing needs translating |
| `project-type` | `general` | Flow from `PROJECT_TYPES.md`: `games`, `edtech`, `fintech`, `saas`, or `general` |
| `fluency` | `isolated` | Fluency checks: `none`, `isolated` (context-free), `context` (context-aware), or `both` |
| `min-fluency-score` | _(empty)_ | Fail if any string scores below this (1–10) |

### Example

```yaml
- uses: algebras-ai/algebras-agent/.github/actions/algebras-translate@main
  with:
    algebras-api-key: ${{ secrets.ALGEBRAS_API_KEY }}
    anthropic-api-key: ${{ secrets.ANTHROPIC_API_KEY }}
    commit-changes: "true"
    create-pr: "false"
```

---

## Requirements

- Python 3.10+ (for QA tools)
- An [Algebras](https://platform.algebras.ai) account
