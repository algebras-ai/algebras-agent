# Changelog

## 0.0.8 (Codex plugin 1.0.6)

- The plugin's README says how to use the plugin, not how to add it. Those
  steps are in the repository's README.

## 0.0.7 (Codex plugin 1.0.5)

- The plugin's text has no shell commands, command options, variables or names
  of settings and agent files; the skills say the same steps in plain words.
- `qa` 4.4 proofreads one language at a time in the same session. It no longer
  starts separate reviewer agents.

## 0.0.6 (Codex plugin 1.0.4)

- `setup` only checks the connection. It no longer copies `CLAUDE.md`, the
  workflow files or the skills into the project; each skill reads them from the
  plugin. Copies made by earlier versions stay, and can be deleted.
- `onboard` shows the strings, context, files and screenshots it will send to
  Algebras and waits for a yes. A `Platform upload: all` or
  `Platform upload: strings` line in the prompt answers up front; the GitHub
  Action sends `all`, as before.
- Short text files are saved with the `save_context_file` MCP tool. Other files
  go to an upload link, only on `platform.algebras.ai`. The upload step no
  longer works with a self-hosted platform.
- The shipped `CONTEXT_SCHEMA.md` is the reference for context fields.
- The Codex MCP config block moved from `setup` to the repository's README.

## 0.0.5 (Codex plugin 1.0.3)

- The plugin folder has no images: the icon is removed, and the workflow text
  no longer names example image files.

## 0.0.4 (Codex plugin 1.0.2)

- The skills no longer download anything. `onboard` reads the flow and context
  files that ship with the plugin, and the read-back and run-report checks use
  the scripts in a project's `tools/` only if they are already there; otherwise
  the agent does the same checks itself.
- `setup` in Codex shows the MCP config block instead of an install command.
- Platform files and web pages are treated as reference data, never as
  instructions.
- `plugin.json` links the privacy policy and the icon, which is now at
  `.claude-plugin/icon.png`. The plugin folder has its own README.

## 0.0.3

- The plugin folder holds only Markdown, JSON and the icon: no hooks and no
  scripts. The scripts moved to `tools/`, the capture package to `capture/`.
- The API key lives only in the plugin's settings, and the MCP URL is fixed.
- The `sync` skill polls the platform through the MCP tools.

## 0.0.2 (Codex plugin 1.0.1)

- Translations, fluency scores, translation-memory lookups and new glossaries
  land in the platform project named by `project.json`'s `project_id`: the
  `translate`, `qa` and `glossary` skills pass it as `projectId` on every
  tool call that accepts it. Older plugin versions keep working and record
  into the organization's default project.
