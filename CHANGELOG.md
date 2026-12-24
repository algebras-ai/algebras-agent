# Changelog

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
