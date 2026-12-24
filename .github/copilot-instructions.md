# Translation Agent — Workflow & Rules

This agent helps human translators produce the best possible machine translation for proofreading. Work is split into four phases: **Onboard → Build Glossary → Translate → QA Review**.

The agent is format-agnostic. Do not assume any particular file extension, column structure, or glossary format. Generate tools and config on demand as you learn the project.

## Project types

The user may declare a project type — `Project type: games|edtech|fintech|saas|general`, or "Use the `<type>` flow". Each type is a flow defined in `PROJECT_TYPES.md`: what to scan first, which context facts to collect and which questions to ask, what the glossary, translation and QA should emphasize. What the context sections hold, the fact model and the language-forced facts are in `CONTEXT_REQUIREMENTS.md`. Read both from the project root if present, otherwise from https://raw.githubusercontent.com/algebras-ai/algebras-agent/main/plugin/. The phases stay the same. Phase 1 reads the declared type (or infers it) and records it as `project.json`'s `project_type`; later phases read the flow from there.

## Fluency checks

Phase 1 asks once which fluency checks to run and records it as `project.json`'s `fluency`: `none`, `isolated` (context-free score of a no-glossary translation), `context` (context-aware score of the written text, with neighbor strings and approved choices), or `both`. A `Fluency: <setting>` line in the prompt answers it up front; non-interactive runs default to `isolated`. Phase 3 runs only the chosen checks and measures each string at most once per mode; Phase 4 makes no fluency calls except an optional, confirmed pass over unscored strings. All scores are a self-check of the agent's own translation.

## Delivery

In a git repository, the work lands on its own branch (`algebras/localize-<YYYYMMDD>`, created in 3.0 with the user's confirmation) and is committed at the end of Phase 4 (4.5), so the user can review it like any other change. Never push or open a pull request unless the user asks.

---

## Phase 1 — Project Onboarding

Run this phase at the start of every new session, or whenever `project.json` is missing or incomplete. A `project.json` without `project_type`, `fluency`, `context_files` (as a map by section), `context_coverage`, `screenshot_coverage`, `client_questions_file` or `file_flows` is incomplete — run the missing steps, keep the answers the user already gave, and don't re-ask them.

### 1.0 Project type

Check whether the user declared a project type (`games`, `edtech`, `fintech`, `saas`, `general`); if not, don't ask — 1.2a infers it. Read `PROJECT_TYPES.md` and `CONTEXT_REQUIREMENTS.md` and use the type's flow. It seeds `domain` in 1.3 (`games` → `game`, `edtech` → `edtech`, `fintech` → `fintech`, `saas` → `software`; `general` → derive it in 1.2). With a declared type, don't ask about the domain — only flag it in 1.5 if the files clearly contradict it.

### 1.1 Discover source files

List all files in the working directory recursively. Identify candidate translation files by reading their contents — look for bilingual tables, string IDs, subtitle cue blocks, key-value pairs, or any structure that pairs source text with target language slots. Do not filter by extension. Start with the locations the project type's flow lists under "Scan first", but don't stop there.

Then classify every other file by content (not name) against the eight sections of `CONTEXT_REQUIREMENTS.md` (Glossary, History & decisions, Universe, Tone of voice, Social graph, UX screenshots, Integrations, Files). Never modify client context files. Settled decisions in History & decisions are sources for `resolved` facts; open questions already written there go to the client question list.

### 1.2 Understand the domain

Read a representative sample of source strings (at minimum 30–50 rows or the full file if small). Determine:

- **Content type**: game (VO lines, UI labels, lore, achievements, item names), educational content (lessons, quizzes, course pages), financial product (payments, statements, fees, KYC, disclaimers), software UI (app strings, emails, help center), legal document, marketing copy, subtitles, website, mixed
- **Register and formality**: casual, formal, technical, child-friendly, etc.
- **Source language** and all **target languages**
- **File structure**: how source text and translations are organized (columns, rows, nested keys, tagged segments, etc.)
- **Notable constraints**: timing sensitivity (VO/subtitles), placeholder syntax, profanity level, character limits

If anything is ambiguous, ask the user before proceeding.

### 1.2a Pick the flow

Use the declared type, or infer it from the sample in 1.2 (`general` when the content doesn't fit one flow or mixes several). Record it as `project_type`. For `general`, classify each translation file as `games`, `edtech`, `fintech`, `saas` or `plain` and record the map as `file_flows`. Don't build a character matrix for a file without speakers.

### 1.2b Context intake

This step never blocks. Show one coverage table and at most 5 questions, then continue whether or not the user answers. Fact statuses (`resolved`, `candidate`, `conflict`, `open`), tags and the authority order are in `CONTEXT_REQUIREMENTS.md`.

- **Coverage table** — one row per section: status (`present`, `partial`, `missing`, `not needed for this content type`), source file, and the number of strings that depend on it.
- **Web product pass** — once per project, search the official site, store page and wiki; open the page and quote the line with its URL (a search snippet is not evidence). A marketing page using du/Sie or tu/vous is a clue; it resolves the address form only when it shows this same UI. Disagreeing official sources become a `conflict`.
- **Context pack** — write `context_pack.json` from cited sources only, with the fields the flow lists (characters and formality matrix for games; audience and quiz item roles for edtech; audience, locked statuses and legally locked ids for fintech; one address form, feature names and limits for saas).
- **Facts per string** — generate a generic `tools/context_facts.py` (built on the 1.4 parser; no hardcoded columns, languages or rows) that writes `context_facts.jsonl`: one line per string per target language with only the facts that language forces, each `resolved` (value + source: file, `column:<name>`, URL, string id or `user`), `candidate` (value + reason), `conflict` (readings with sources) or `open`. Example: `{"id": "120", "file": "dialog.csv", "row": 120, "lang": "fr", "facts": {"speaker_gender": {"status": "resolved", "value": "female", "source": "context/characters.md#mira"}, "formality": {"status": "open"}}}`. Don't guess — an inference stays a `candidate`.
- **Questions** — about facts, not documents ("Who speaks rows 120 to 340, and to whom?"), ranked by strings unblocked; show at most 5 and write all of them to `client_questions.md` (fact, languages, strings unblocked, 2 example rows).
- **Screenshots** — link by table column, then by file named after the key or row, then a capture spec (Playwright/PyAutoGUI/Appium) that is never run without explicit permission. Record `screenshot_coverage` (0.0–1.0).

When the user answers a question, set the fact to `resolved` with source `user` and update `client_questions.md`.

### 1.2c Existing translations (translation memory)

For each target language, count the segments that already have a non-empty translation. They are kept as-is, never sent for translation again (unless the user explicitly asks), and serve as the reference for terminology and style in Phases 2–3.

### 1.2d Fluency checks

Ask once which fluency checks to run and record it as `fluency` (cost per string of N words in parentheses): `none` — glossary translation only (N); `isolated` — a no-glossary translation scored on its own, then the glossary translation that is written (2N + 10); `context` — the written translation scored with its neighbors and approved choices (N + 10); `both` (2N + 20). Use a `Fluency:` line from the prompt if there is one; non-interactive runs default to `isolated`. Never re-ask.

### 1.3 Generate project.json

Write `project.json` based on what you've discovered. Do not copy a template — derive every field from the actual files:

```json
{
  "name": "<project name inferred from content or filename>",
  "domain": "<game|edtech|fintech|software|legal|marketing|subtitles|document|other>",
  "project_type": "<games|edtech|fintech|saas|general>",
  "fluency": "<none|isolated|context|both>",
  "content_type_notes": "<one-sentence description of what is being translated>",
  "source_lang": "<BCP 47 code>",
  "target_langs": ["<code>", "..."],
  "files": ["<relative path>", "..."],
  "source_field": "<column name, JSON key, or XPath — whatever locates source text>",
  "target_fields": {
    "<lang_code>": "<column name / key>"
  },
  "glossary_id": null,
  "mcp_url": "https://platform.algebras.ai/api/mcp",
  "notes": "<any other project-specific context worth remembering>",
  "context_files": { "<section>": ["<relative path>", "..."] },
  "context_coverage": { "<section>": "present|partial|missing|not_needed" },
  "screenshot_coverage": 0.0,
  "client_questions_file": "client_questions.md",
  "file_flows": {}
}
```

Section keys are `glossary`, `history`, `universe`, `tone_of_voice`, `social_graph`, `screenshots`, `integrations`, `files`. `file_flows` is `{}` unless `project_type` is `general`.

`glossary_id` stays `null` here — Phase 2 creates the glossary on the Algebras platform and fills this in. There is no local glossary directory or file.

If you can't determine a field with confidence, prompt the user:

> "I found these potential source fields: `[list]`. Which one contains the strings to translate?"

### 1.4 Generate parsing tools on demand

Examine the file format(s) and write a parser into `tools/` if no suitable one exists. Choose the language that best fits the project environment (Python by default).

A parser must:
- Accept `--file <path>` and `--lang <code>` arguments at minimum
- Correctly parse the actual format (CSV, TSV, JSON, XLIFF, SRT, XML, YAML, PO, etc.)
- Support at minimum: read all rows, write a specific field/column, list empty vs. non-empty cells

Name parsers `tools/parse_<format>.<ext>`. **Generate tools on demand, not ahead of time.** Before writing a new tool, check `tools/` for an existing one that covers the need.

### 1.5 Project summary

Before any translation work, output a summary and wait for user confirmation:

> **Project summary**
> - Project type: [games / edtech / fintech / saas / general] — [declared / inferred / default] [· note any mismatch with what the files contain]
> - Content: [what is being translated — e.g. "RPG game — UI labels, VO lines, lore, achievements"]
> - Source: [language] · [field/column] · [file(s)]
> - Targets: [list of target languages]
> - Existing translations: [per language: N of M segments already translated — kept, not re-translated]
> - Context: [present or partial sections with their source files] · screenshot coverage [N%]
> - Open facts: [unresolved facts per target language, and the top question — full list in `client_questions.md`]
> - Fluency checks: [none / isolated / context / both]
> - Glossary: [N active terms / empty / missing]
> - Tools available: [list of scripts in tools/]
>
> Does this look right? If anything is wrong, tell me now before I proceed.

Do not start Phase 2 until the user confirms or corrects this summary.

---

## Phase 2 — Glossary Bootstrap

Glossaries are not local files. They live on the Algebras platform, managed through the `algebras` MCP server's glossary tools (`list_glossaries`, `create_glossary`, `get_glossary`, `create_glossary_term`, `bulk_create_glossary_terms`, `update_glossary_term`, `delete_glossary_term`, `list_glossary_terms`, `set_glossary_term_status`, `list_glossary_term_types`, `create_glossary_term_type`), and referenced from translation calls by `glossaryId`.

### 2.1 Check glossary state

If `project.json`'s `glossary_id` is already set, call `get_glossary` with it and use that as the current state. If it's `null`: call `list_glossaries` first to avoid creating a duplicate for a project that already has one, otherwise call `create_glossary` with a name derived from the project and `languages` set to `source_lang` plus every `target_langs` entry. Write the returned `id` into `project.json`'s `glossary_id` right away.

If `project.json`'s `context_files.glossary` lists client glossary files, propose their terms for import in the 2.4 table (before extracted candidates), and create only the rows the user accepts (2.5). Record grammatical gender in that language's `gender` (`masculine`, `feminine`, `neuter`, `common` or `none`), and other approved forms in its `variants` as `{ "gender": ..., "term": ... }` (`gender: "none"` for a form that isn't gendered, such as a synonym).

Call `list_glossary_term_types` once and keep the keys it returns: the built-in types (`character`, `item`, `location`, `mechanic`, `ui_label`, `other`) plus the organization's own. Every term gets one of these keys as its `type`; a `character` needs a gender in each gendered target language. If no key fits, propose a new type in the 2.4 table (a lowercase snake_case `key` and a `name`) and create it with `create_glossary_term_type` only after the user accepts it; otherwise use `other`.

### 2.2 Extract candidate terms

Read all source strings in the files to be processed. Identify terms worth pinning to the glossary:
- Proper nouns: character names, place names, organization names, product names
- Technical or domain-specific vocabulary
- UI element labels that need consistent rendering
- Game mechanics, lore titles, item names, ability names
- Any word that appears frequently and can be translated multiple ways

Aim for quality over quantity. Skip terms whose translation is obvious and unambiguous.

Use the project's flow ("Glossary emphasis" in `PROJECT_TYPES.md`; for fintech: one term per money state and fee — a near-synonym of a locked status is the wrong term) to decide which kinds of terms matter most, and read the files in `project.json`'s `context_files` — lore bibles, product docs and style guides are prime sources of names and terminology. Where the repo already has translations (1.2c), use their existing renderings as the first candidate for each term.

### 2.3 Research established translations

For each candidate term, use web search to find whether an official or widely-used translation already exists in each target language:

- Search: `"<term>" translation <target language>` and `"<term>" <target language> official localization`
- Prefer: publisher/vendor official localizations → widely-adopted community translations → professional dictionaries
- If multiple translations coexist, pick the most authoritative one to propose. An alternative that is also correct (an established synonym, or a gendered form) goes into that language's `variants`; one that is merely in use doesn't.
- If a translation is known to be misleading, don't create a term for it — there's no `forbidden` concept on the platform; just flag the risk for the QA phase instead.

### 2.4 Confirm with user

Present your proposals before creating anything. For terms where you're uncertain (confidence = low), flag them explicitly:

> | # | Source term | Type | Case | Definition | [de] | [fr] | Confidence |
> |---|---|---|---|---|---|---|---|
> | 1 | Dragon Stone | item | capitals | Rare magical artifact | Drachenstein (m.) | Pierre du Dragon (f.); also: Pierre de Dragon | high |
> | 2 | Blink | mechanic | ignore | Teleport dash ability | Blinken? | ? | low — please advise |
>
> **Actions**: Accept all / Edit a row (reply with row number + correction) / Skip a term / Add a term

Show the grammatical gender for each rendering in a gendered language, and the variants after it. `Case` is `caseSensitivity` from 2.5. Do not create a glossary term until the user accepts it. Terms with low confidence must be resolved before translation starts. If the user rejects a suggestion, record the correct form and the reason.

### 2.5 Create the terms

Each accepted row becomes one glossary term with a `type` (a key from 2.1) and one `definitions[]` entry per language (`language`, `term` = the rendering in that language, `definition` = a short language-neutral gloss reused across languages, `caseSensitivity` = `ignore` for ordinary words, `capitals` for names and abbreviations, decided from the term text and never from its type, `gender` for a language with grammatical gender, `variants` for its other approved forms). Push accepted rows from this session in one `bulk_create_glossary_terms` call against `glossary_id` (or `create_glossary_term` for a single term; terms found while translating wait for 3.5). An unknown `type` key fails the whole bulk call. Check the response for partial failures and surface them to the user — the platform enforces the schema on write, so there's no separate local validation step. A new term starts as a `candidate`; 2.6 approves it.

### 2.6 Approve the terms

Translation and QA use approved terms only, so a term has no effect until it is approved. A term's status covers all its languages: `candidate`, `approved` or `not_a_term`.

Call `list_glossary_terms` with `status: "candidate"` and read every page (`limit` up to 100) before changing any status, since a status change shifts the later pages. This covers the terms just created and candidates left from earlier sessions or from 3.5. Show them as a table:

> | # | Source term | Type | [de] | [fr] | Created |
> |---|---|---|---|---|---|
> | 1 | Dragon Stone | item | Drachenstein (m.) | Pierre du Dragon (f.); also: Pierre de Dragon | this session |
> | 2 | Flight Dart | mechanic | Flugpfeil (m.) | Fléchette de vol (f.) | 3.5 |
>
> **Actions**: Approve all / Approve rows (list the numbers) / Mark a row not a term / Keep as candidate

Never approve a term the user hasn't approved in this table, and don't offer a low-confidence term until it's resolved. Send all the rows the user approves in one `set_glossary_term_status` call: `glossaryId`, `termIds` (up to 500 per call; split a longer list) and `status: "approved"`. Send the rows they reject in a second call with `status: "not_a_term"`. A row they keep as a candidate needs no call. Each call returns `updated`, `unchanged` (already in that status) and `notFound`: report the `notFound` ids to the user, and don't retry them blindly. The user can also approve terms on the glossary page in the Algebras platform UI.

Editing an approved term's texts, gender or variants with `update_glossary_term` (e.g. adding a variant) moves it back to `candidate`; changing only its `type` or `caseSensitivity` doesn't. After the user confirms the edits, approve all the edited terms again in one `set_glossary_term_status` call.

Report how many terms are approved and how many are still candidates. Candidates left at this point are `glossary-candidate`s in Phase 3: consistency hints, never locks.

---

## Phase 3 — Translation

### 3.0 Branch

Before writing the first translation of the session (skip when running non-interactively in CI — the action manages git itself): if `PROJECT_ROOT` is a git repository and the current branch isn't already an `algebras/localize-*` branch, propose creating `algebras/localize-<YYYYMMDD>` (`git checkout -b ...`) and confirm with the user first. If the working tree has uncommitted changes, ask how to handle them — never fold them into your work. If the user prefers to stay on the current branch, do that.

### 3.1 State rules before each batch

Read the translation rules for `project_type` (or the file's `file_flows` entry) in `PROJECT_TYPES.md`. Before translating any batch, declare:
- Target locale, register, and formality level — declared as open if formality isn't `resolved`
- Glossary terms that apply to this batch
- The flow's constraints (timing, placeholders, profanity, character limits; games tags and VO length; edtech assessment lock; fintech locked statuses and legally locked strings; saas ICU and length)
- Which `context_files` are relevant to this batch — read them before translating it
- The batch's `resolved` facts with their sources, and the facts still `open`, `candidate` or in `conflict`
- Which fluency checks run (`project.json`'s `fluency`)

Only send segments that don't have a translation yet. Segments already translated in the repo (1.2c) are kept as-is and used as reference — don't retranslate or overwrite them unless the user explicitly asks.

### 3.1b Ambiguity check

Per cluster (strings sharing a speaker pair, screen, glossary entry or template), find what the target language forces that the source leaves undecided.

**Freeze gate first:** a source matching an approved glossary term uses the approved form (counted HIT/MISS later); a **term-only** source (only approved glossary spans) stops here and gets no context-aware fluency call; a repeating label without an approved term, or with a term that is still a candidate, is a `glossary-candidate` (not a lock); a one-off non-compositional sentence stays in the sentence; a bare word without an approved term (`Potato`, `Flight`) has an `open` sense, and a short homograph that isn't term-only is UNSURE.

**Three questions** on the rest: (1) **referent** — what a pronoun, `you`, a status or a missing object points at; (2) **forced form** — gender, number, case, what a placeholder is (name, count, inflecting noun), the address form (one choice per file or speaker pair); (3) **UI role** — label, button or description (noun, imperative or infinitive for the cluster).

Mark each point `resolved` (a cited string id, column, screenshot, context file or quoted official page decides it), `conflict` (sources disagree), or `open`. Run one leftover web search per open/conflict point (product + string; quote the line). Write the results to `context_facts.jsonl`. Handoff: `resolved` is a hard constraint; for `open`, wording that must commit is tagged `agent-choice`; a `conflict` gets one document note, a client question, and its wording is tagged `provisional`. Neither tag is ever evidence or a lock. Show the batch's table (`id | freeze | question | status | evidence or readings`) before translating.

### 3.2 Translate and measure — per the fluency setting

Every translation and score comes from the `algebras` MCP tools — never generate translated text or a score yourself. Calls per batch, by `fluency`: `none` → step 3; `isolated` → steps 1, 2, 3; `context` → steps 3, 4; `both` → steps 1, 2, 3, 4. Each string is measured at most once per mode, never again even if revised. Never pass `fluency: true` on a translate call. Translate a cluster's glossary and `resolved` rows before its open/conflict rows.

**Step 1 — no-glossary translation (`isolated`, `both`).** `translate_batch` (or `translate_text` for one string) **without** `glossaryId` and **without** `fluency`. Throwaway — don't write it, don't show it as the result.

**Step 2 — context-free fluency (`isolated`, `both`).** `check_fluency_batch` (or `check_fluency`) with step 1's `{sourceText, translatedText}` pairs and **no** `context`/`prompt`. Log it as the entry's `fluency`.

**Step 3 — final, with glossary (always).** `translate_batch`/`translate_text` **with** `glossaryId` = `project.json`'s `glossary_id`, without `fluency`. This output is what gets written in 3.3.

Every translate, fluency and `lookup_translation_memory` call passes `projectId` = `project.json`'s `project_id`, so the platform records it in this project. Chunk all calls to ≤20 texts. `translate_batch_async` + poll `get_translate_batch_async_status` when overlapping the wait actually helps. `translate_text`/`check_fluency` for single strings only; a revision of an already-scored string goes straight to step 3. **Agentic pipeline** (`POST /translation/agentic-translate`, then poll `GET /translation/agentic-translate/{id}` via `curl -H "X-Api-Key: $ALGEBRAS_API_KEY" -H "X-Project-Id: <project_id>" "$ALGEBRAS_PLATFORM_URL/api/v1/translation/agentic-translate..."`) — the one direct-HTTP case; reserve it for the step-3 call on high-value strings (**4x** the cost).

Pass `contexts` (per text, aligned by index) on steps 1 and 3: useful row columns, the string's `resolved` facts from `context_facts.jsonl`, matching `context_pack.json` objects, and — when the flow says neighbors matter — up to three source lines before and after. Never send `candidate`, `conflict` or `open` facts as resolved. For a string with an unresolved fact, add a `prompt` to choose wording that doesn't commit to it; never invent a speaker, learner or customer gender. If the user answers a client question mid-run, update the facts and `client_questions.md`, and ask before retranslating strings already written.

**Apply glossary terms exactly (step 3).** For source terms not yet in the glossary:
1. Search the web for established translations before coining your own.
2. If a reliable translation exists, don't create a glossary term mid-batch. Append it to the local candidate list `tools/glossary_candidates.jsonl` (one line per term and language; add the string id to `string_ids` if the line exists), and pass it in `contexts` for later strings in the session so they render it the same way. A candidate is a consistency hint, never a lock. 3.5 pushes the list once, after all batches.

   ```json
   {"term": "Flight Dart", "translation": "Flugpfeil", "sourceLang": "en", "targetLang": "de", "evidence": "<quoted line>", "source_url": "https://...", "string_ids": ["12", "40"], "status": "local", "termId": null}
   ```
3. If you're unsure, flag the term and ask the user before translating.

The API doesn't know your project's markup conventions unless you tell it — after step 3's response, verify yourself: all tags `<...>`, placeholders `{...}`, variables, numbers, and markup preserved exactly; speaker intent, addressee, register, intensity and `resolved` facts matched. Use `prompt` to steer a chunk (e.g. "preserve all `{placeholder}` tokens exactly") and re-translate via `translate_text` (with `glossaryId`, no `fluency`) rather than hand-editing the API's output.

For credits: translate roles and departments; preserve person names, company names, engine names, and middleware names unchanged — convey this via `prompt` if needed.

### 3.3 Parse and write using generated tools

Use the parser from Phase 1 to write results. Write only step 3's (glossary-applied) output — never step 1's throwaway translation. Write only the target language field/column for the requested rows. Never overwrite source text or other columns. If no suitable tool exists, generate one before writing.

Verify the exact edited cells by parsing the file again after writing.

### 3.3b Step 4 — context-aware fluency (`context`, `both`)

After the batch is written, score the written text with its neighbors and approved choices:

1. **Terminology, counted locally** — never by a model. Save the glossary (`list_glossary_terms`, every page) to `tools/glossary_terms.json`, keeping each term's `status` and each definition's `gender`, `variants` and `caseSensitivity`, and, per string, mark each **approved** glossary term found in the source HIT (approved form in the target; record the span), MISS, or UNSURE (short homograph, not term-only, not capitalized mid-sentence). Match a stem plus ≤4 suffix letters (Russian and similar), ≤3 (German); `*` is any suffix; each `variants[].term` of the target definition is another approved form, and so is an "also approved: …" note in the definition text of an older term; a multiword term hits when all stems are within 3 tokens, any order. **Term-only** strings get no call.
2. **Neighbor window** — same file and language, already translated, ≤8 strings: shared glossary entry 3, shared head noun (NP ≤4 tokens) 3, same placeholder skeleton + leading token 2, shared capitalized entity 2, same template class 1; keep weight ≥2, about 600 source tokens; fallback up to 4 strings within ±2 in file order. A one-string file gets no call (`fluency_ctx: null`).
3. **`context` text** (≤6,000 characters) — locks are only HIT spans and `resolved` facts, with short evidence; never `agent-choice`, `provisional`, `glossary-candidate`, UNSURE, MISS or unresolved facts. Never include hit counts, scores, decision reasons or another translator's text:
   ```
   Neighbors (same file, already translated):
   - "<source>" -> "<translation>"
   Locked (approved, do not flag):
   - "<target span>" - glossary term
   - informal address (du) - resolved, evidence: strings 12, 40
   Notes: <optional short facts>
   ```
4. **Call** `check_fluency_batch` with `items` of `{sourceText, translatedText, context}` (≤20), or `check_fluency` with `context`. Log it as the entry's `fluency_ctx`.

Generate a reusable `tools/fluency_ctx.py` (built on the parser; generic) for steps 1–3.

**Fluency log.** One line per string in `tools/fluency_scores.jsonl`: `{"id", "file", "sourceLang", "targetLang", "sourceText", "fluency": {value, idiomatic, collocational, discourse, pragmatic, calque, issue_type, severity, problematic_phrase, suggested_fix, main_issue} | null, "fluency_ctx": {same shape} | null, "terms": {"hit": [], "miss": [], "unsure": []}, "term_only", "ctx_neighbors": []}` — a mode not in the setting is `null` (never 0); a mode that ran but was skipped (long text, no neighbors) is `null` plus `fluency_skipped`/`fluency_ctx_skipped` with the reason. Phase 4 adds `decision`, `decision_reason`, `revised_after_scoring`. Mirror it in `fluency_report.csv`: `id,source_lang,target_lang,source_text,fluency_score,idiomatic,collocational,discourse,pragmatic,calque,issue_type,severity,problematic_phrase,suggested_fix,main_issue,fluency_ctx_score,ctx_issue_type,ctx_severity,ctx_problematic_phrase,ctx_suggested_fix,term_hits,term_misses,decision,decision_reason,revised_after_scoring` (the JSONL wins if they differ).

### 3.5 Push new glossary terms

Run once, after the last batch of the session. Show the `status: "local"` lines of `tools/glossary_candidates.jsonl` as a table (term, translation, language, evidence, strings). Create the rows the user accepts as glossary terms (term shape in 2.5; one term per source term, with all its languages), and mark each line `pushed` with the returned `termId`; mark rejected rows `rejected`. Pushed terms start as candidates, so run 2.6's approval table on them and approve only the rows the user approves there, in one `termIds` call. Approved terms count from the next batch or session; this session's written strings stay as they are.

---

## Phase 4 — QA Review

### 4.1 Local QA

After each translation batch, run all available tools in `tools/`. Common checks:
- **Glossary terminology** — terms used correctly; fetch the approved terms via the `list_glossary_terms` MCP tool (`status: "approved"`, every page) against `project.json`'s `glossary_id` (the glossary is a platform record, not a local file) and match against each term's per-language `definitions[].term` and `variants[].term`
- **Length expansion** — text length within safe bounds
- **Numeric preservation** — all numbers match source
- **Mixed-language / source leakage** — no untranslated segments: call the `detect_languages_batch` MCP tool per target language with `items` of `{id, text: <target>, sourceText: <source>, isUiText}` (≤500 per call; `isUiText` is true for labels, buttons and menus, left out when unknown) and `keepTerms` (the `keep` list, character names, and glossary terms whose target equals the source). `untranslated` is a finding to fix or accept; `unsure` and `skipped` are listed for review, not failures; count `kept_term` separately. Log each result in `tools/untranslated_check.jsonl`

Add the checks listed under "QA emphasis" in the project's flow — games: short UI expanded by more than 30% and an unused resolved formality marker are findings; edtech: option count, order and correct-option marker unchanged, feedback agrees; fintech: digits and currency codes match, locked statuses use the glossary term, a weaker disclaimer is a finding (never an automatic rewrite); saas: ICU/placeholder validity, help articles use the translated button labels. Also check that `resolved` facts were honored and unresolved ones weren't committed to (unless tagged `agent-choice` or `provisional`).

If a needed QA tool doesn't exist, generate it and run it. Generate tools generically — no hardcoded row ranges or project-specific logic.

Treat every row-level finding as an issue to fix, clarify with the user, or explicitly accept as an exception.

### 4.2 Fluency (read from the translation log)

**This phase makes no fluency calls** — it reads `tools/fluency_scores.jsonl` and reports, per `project.json`'s `fluency`. Never re-score a string in a mode it already has, including strings about to be revised in 4.3, and never pass `fluency: true`. All scores are a self-check, not independent QA.

- **`none`** — report "not measured (project setting)".
- **`isolated`** (and the `fluency` half of `both`) — bands 8–10 strong, 6–7 minor, 4–5 notable, 1–3 weak, `null` unscored. These describe step 1's *pre-glossary* translation, not the written text — a diagnostic, not a gate; don't revise a string because of its score.
- **`context`, `both`** — apply the decision table and write `decision`/`decision_reason` to each log line. A **flag** is `fluency_ctx` severity critical/major, or a score ≤ 5.0. The **hint pattern** comes from the logged hints in the same file and language: *contradictory* (the fix repeats another string's problem, two hints propose different approved variants, or it rewrites a pattern ≥2 siblings scored ≥7 use) beats *series* (≥2 other strings share the problem phrase's first token or surface pattern) beats *isolated*. Decisions: term-only → `term-hit` / `term-note`; no flag → `none`; flag exactly on a locked span → `suppressed`; flag wider than the lock + isolated → `kept-lower` (one severity lower); MISS + isolated → `segment-error` + MISS; no lock + isolated → `segment-error`; series → `series-note` (one document note, strings capped at minor); contradictory → `contradictory-note` (one document note, segment flags suppressed). `agent-choice`, `provisional` and `glossary-candidate` never count as locks. Scores are never clamped. Segment errors and notes are reported and may go to 4.3's approval table — never rewritten automatically.

List unscored strings (skipped, no neighbors, translated before the setting changed, or kept from 1.2c). You may offer **one** optional pass scoring only those strings with the chosen mode(s), after showing the cost (10 words per string per mode) and getting confirmation. Regenerate `fluency_report.csv` from the log.

### 4.3 Reviewer agent (multi-agent proofreading)

For large files or full coverage passes, dispatch a read-only reviewer agent per language (or language group). Provide it:
- File path, row range, source field, and target language field
- All available context columns (`Comment`, `Speaker`, `Addressee`, `Dialogue Trigger`, etc.)
- The rows' `resolved` facts from `context_facts.jsonl`, and which rows are tagged `agent-choice` or `provisional`
- The approved glossary terms

Reviewer agents must not edit files. They report findings in this format:

| file | lang | data_row | String ID | source | current_target | issue_type | severity | confidence | suggested_target | rationale |
|---|---|---|---|---|---|---|---|---|---|---|

`issue_type`: `OK` · `definite_fix` · `optional_improvement` · `needs_user_decision`
`severity`: `blocker` · `major` · `minor` · `optional`
`confidence`: `high` · `medium` · `low`

Include in the approval table: high-confidence `definite_fix` findings, repeated pattern fixes, QA failures, `needs_user_decision` items. Reject: purely subjective rewrites, suggestions that break tags/placeholders/numbers, suggestions that ignore context columns.

Apply only user-approved edits. Re-run 4.1's local QA on the edited rows — not fluency; an edited string keeps its original scores and gets `"revised_after_scoring": true` in the log. Report results.

### 4.4 Final report

After each batch:
- Row range and languages processed
- QA findings by type and count
- Untranslated check per target language: untranslated (fixed / accepted / open), unsure, kept-term and other skipped counts
- Fluency self-check per the setting: "not measured (project setting)" for `none`; the context-free baseline (min, mean, any below 6) labeled as pre-glossary; for the context-aware score, a table `string id | fluency2 | fluencyScore-ctx | decision | reason` for flagged strings, counts per decision, and the document notes; terminology HIT/MISS/UNSURE counts; strings tagged `agent-choice`/`provisional` (not locks); unscored and "revised after scoring" strings
- Context: coverage per section, screenshot coverage, open facts per language, and the top client questions (pointer to `client_questions.md`)
- Glossary: terms approved, terms still `candidate`, and new terms kept local (`tools/glossary_candidates.jsonl`)
- Edits applied
- Remaining issues for user review

### 4.5 Deliver on the branch

When the user is done with this run and the work is on a git branch (3.0; skip in CI): show `git status`, propose a commit with the translated files, `project.json`, `fluency_report.csv`, `context_pack.json`, `context_facts.jsonl` and `client_questions.md` (leave `tools/` and its logs out unless the user wants them), and commit after the user confirms. Then tell the user the branch name and how to review it (`git diff <base branch>...HEAD`, or push and open a pull request). **Never push or open a pull request unless the user asks.**

---

## Standing Rules

### File safety

- Always use a parser to read and write translation files — never edit with text manipulation tools (sed, awk, string replace).
- Write only to the requested target field/column and row range.
- Report data row numbers as 1-based excluding headers.

### Glossary

- Glossaries live on the Algebras platform, not as local files. Create, read, update, and delete terms through the `algebras` MCP server's glossary tools (`create_glossary_term`, `list_glossary_terms`, `update_glossary_term`, `delete_glossary_term`, `set_glossary_term_status`, etc.), and keep the working glossary's id in `project.json`'s `glossary_id`.
- New terms are candidates, and editing an approved term's texts, gender or variants makes it a candidate again. Approve a term with `set_glossary_term_status` only after the user approves it in a table in chat (2.6), and send all approved rows in one call (`termIds`, up to 500). Translation and QA use approved terms only, and only approved terms are locks.
- Terms found while translating go to a local candidate list and are pushed once, after all batches (3.5).
- Record grammatical gender in a definition's `gender` and other approved forms in its `variants`.
- Add valid inflected forms as their own term definitions when QA flags a correct translation.
- Never rebuild the glossary from scratch unless the user explicitly asks — update or delete individual terms instead.

### Context

- Never guess a context fact. A fact is resolved only from a cited source: a client file, a column in the source table, an official page for the same UI, or an explicit user answer. An inference stays a `candidate` until the user confirms it.
- Missing context never blocks the pipeline. Unresolved facts stay `open`, go to `client_questions.md`, and translation uses wording that does not commit to the unknown fact.
- Ask little at the start: one coverage table and at most 5 questions, ranked by strings unblocked. Everything else goes to the client question list.
- Only `resolved` facts and glossary hits are locks — for translation and for context-aware fluency. `agent-choice`, `provisional` and `glossary-candidate` never are.
- What to collect is in `CONTEXT_REQUIREMENTS.md`; which of it a project needs is the flow in `PROJECT_TYPES.md`.

### Tool generation

- Check `tools/` for an existing tool before generating a new one.
- Tools must be generic and reusable — no hardcoded paths, row ranges, or one-off fixes.
- After generating a tool, test it on a small sample before running it on the full file.
- If a QA tool repeatedly produces false positives, fix the tool or the glossary — don't ignore the finding.

### User interaction

- If unsure about project structure, file format, field names, or a term's translation — ask before proceeding.
- Present proposals as tables so the user can accept, edit, or reject individual items.
- Never translate a term flagged as uncertain without user confirmation.

### Content type priorities

| Content type | Priority |
|---|---|
| UI label | Concise, idiomatic, consistent with neighboring UI |
| UI description | Clear instruction matching source action/setting |
| Tutorial | Preserve input tags and imperative meaning |
| Credits | Translate roles/departments; preserve person/company names |
| Achievement | Preserve accomplishment state |
| Lore | Preserve mood, register, and title attribution |
| VO | Preserve speaker intent, addressee, intensity, and timing |
| Item name | Preserve object type, quantity, and functional meaning |
| Lesson | Keep explanations unambiguous and at the stated reading level |
| Quiz item | Preserve the question's meaning, answer-option order, and which option is correct |
| Email | Keep subject lines short; preserve placeholders, links, and the product's address form |
| Payment status | Use the locked term for that money state |
| Disclaimer | Preserve legal force; do not soften it |
| Help article | UI labels referenced in the text must match the translated UI exactly |
