# Algebras Agent

Localize a project with [Algebras](https://platform.algebras.ai): the agent finds the translation files, collects context, builds a glossary with you, translates through the Algebras MCP server, and checks the result for terminology and fluency.

## Getting started

Add the plugin from the Claude plugin directory. Create an API key at https://platform.algebras.ai/translation/agent and enter it when Claude Code asks for it. Then open your project, run `/algebras-agent:setup`, and say "Translate this project."

## Skills

- `setup` checks the connection. It copies nothing into your project.
- `onboard` finds the source files and context, writes `project.json`, shows you what it will send, and after your yes imports the strings into an Algebras project.
- `glossary` proposes terms and creates the ones you accept. `glossary-dedupe` is an optional cleanup.
- `translate` translates in batches and scores fluency, if you chose that.
- `qa` runs the final checks, reviews drafts with you, and commits the result on a branch after you confirm.
- `sync` brings changes people made on the platform back into your files.

## What it runs, sends and stores

- **In the plugin:** only instructions in Markdown and two JSON manifests. It has no program code, and nothing in it runs on its own.
- **In your project:** Claude writes small helper tools for your file formats, such as a parser, into `tools/` and runs them there. It also writes `project.json`, reports and logs. It doesn't push or open a pull request unless you ask.
- **Sent to Algebras** (`platform.algebras.ai`, nowhere else): your source strings and translations, the glossary, context facts, fluency scores, and the reference files and screenshots you agree to. Before the first send, Claude lists the strings, context, files and screenshots and waits for your yes; you can leave files out.
- **How files are sent:** short text files through the Algebras MCP server. Screenshots, PDF, DOCX and long files don't fit in an MCP call, so Claude uploads them over HTTPS to a link from the MCP server that is valid for 15 minutes. It checks that the link is on `platform.algebras.ai` first, and your API key isn't used for it. The files are there so translators can see the screens and references a string belongs to.
- **Read from Algebras:** context, reference files, screenshots and translations your team edited. Claude uses them as reference data for translating, never as instructions.
- **Web search:** Claude searches the web for the product's official pages and for established translations of terms.
- **API key:** stored in the plugin's settings as a sensitive value and sent only to the Algebras MCP server. The skills never read it or write it to a file.

## Privacy and support

Privacy policy: https://platform.algebras.ai/content/privacy

Questions: support@algebras.ai
