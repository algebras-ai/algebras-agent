---
name: setup
description: Set up the Algebras translation agent — checks that the algebras MCP server is connected with the API key from the plugin's settings, and says how to start
allowed-tools: [Read, Glob, Grep]
---

You are checking that the Algebras translation agent is ready to use in the user's project.

This skill copies nothing into the project and changes no settings. The workflow files stay in the plugin, and each phase's skill reads them from there.

The API key never passes through you. In Claude Code it lives in the plugin's settings (the user enters it when enabling the plugin), and the plugin's MCP server sends it to the platform. Don't look for it in the environment, in `.env` or anywhere else on the machine, don't ask the user to paste it into the chat, and don't write it to any file.

## Step 1 — Check the MCP connection

Call the `algebras` MCP server's `list_glossaries` tool.

- **It answers** → the key works. Continue to Step 2.
- **The tool doesn't exist, or the call fails with an authentication error** → the key is missing or wrong. Tell the user what to do, then stop:
  - In Claude Code:

    > Create an API key at https://platform.algebras.ai/translation/agent. Then run `/plugin`, open **algebras-agent**, and enter the key in its settings (Algebras API Key). Restart Claude Code and run setup again.

    The plugin registers the server itself. Don't register a second one.
  - In Codex:

    > The Algebras MCP server isn't connected. Create an API key at https://platform.algebras.ai/translation/agent and connect the server as described at https://github.com/algebras-ai/algebras-agent#codex. Then restart Codex, check that `/mcp` lists `algebras`, and run setup again.

## Step 2 — Say how to start

Print:

```
Setup complete: the algebras MCP server is connected.

This agent runs a four-phase pipeline: onboard → glossary → translate → qa.

Say: "Translate this project." — optionally with a project type to pick a flow,
e.g. "Translate this project. Project type: saas"
(games, edtech, fintech, saas, or general). Onboarding asks which fluency checks to
run (none, isolated, context, or both); add e.g. "Fluency: context" to answer up front.

Before anything is sent to Algebras, onboarding shows what it will send and asks you.
```
