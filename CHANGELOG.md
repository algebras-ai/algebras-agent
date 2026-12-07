# Changelog

## 0.0.2 (Codex plugin 1.0.1)

- Translations, fluency scores, translation-memory lookups and new glossaries
  land in the platform project named by `project.json`'s `project_id`: the
  `translate`, `qa` and `glossary` skills pass it as `projectId` on every
  tool call that accepts it. Older plugin versions keep working and record
  into the organization's default project.
