# Algebras Agent

Localize a project with [Algebras](https://platform.algebras.ai): the agent finds the translation files, collects context, builds a glossary with you, translates through the Algebras MCP server, and checks the result for terminology and fluency.

## Install

```
/plugin install algebras-agent --marketplace algebras-ai/algebras-agent
```

Create an API key at https://platform.algebras.ai/translation/agent and enter it when Claude Code asks for it. Then open your project, run `/algebras-agent:setup`, and say "Translate this project."

## Skills

- `setup` copies the workflow files from the plugin into your project and checks the connection.
- `onboard` finds the source files and context, writes `project.json`, and imports the strings into an Algebras project.
- `glossary` proposes terms and creates the ones you accept. `glossary-dedupe` is an optional cleanup.
- `translate` translates in batches and scores fluency, if you chose that.
- `qa` runs the final checks, reviews drafts with you, and commits the result on a branch after you confirm.
- `sync` brings changes people made on the platform back into your files.

## What it runs, sends and stores

- **In the plugin:** only instructions in Markdown, two JSON manifests and an icon. It has no hooks and no scripts.
- **In your project:** Claude writes small helper tools for your file formats, such as a parser, into `tools/` and runs them there. It also writes `project.json`, reports and logs. It doesn't push or open a pull request unless you ask.
- **Sent to Algebras** (`platform.algebras.ai`): your source strings and translations, the glossary, context facts, fluency scores, and the reference files and screenshots found in your project. Claude asks first about files that look private.
- **Web search:** Claude searches the web for the product's official pages and for established translations of terms.
- **API key:** stored in the plugin's settings as a sensitive value and sent only to the Algebras MCP server. The skills never read it or write it to a file.

## Privacy and support

Privacy policy: https://platform.algebras.ai/content/privacy

Questions: support@algebras.ai
