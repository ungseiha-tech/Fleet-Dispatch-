---
name: simple-guide
description: Make a simple one-page A4 guide (HTML + PDF) for a tool, skill, app or process, in HPM's look. Use when the user asks for "a simple guideline", "a one-page guide", "a cheat sheet" or "instructions" for using something, e.g. "make a simple guideline for using video-to-skill".
---

# Simple guide: one A4 page anyone at HPM can follow

The reader is busy and may read English as a second language. One page, plain words, real HPM examples.

## 1. Find out what is true

- Read the real source before writing: the skill's `SKILL.md`, the tool's README, the app's code or the SOP. Never describe a command, option or menu you have not seen.
- If something cannot be checked (e.g. it only runs on the user's computer), say so on the page or leave it out.
- Note the source (repository, version or date) for the footer.

## 2. Plan the content (fill the template's blocks)

| Block | Content |
|---|---|
| Title bar | `TOOL · SIMPLE GUIDE` and one sentence on what it does for the reader |
| Set up once | 3 numbered steps with the exact commands; the last step says how to check it worked. If it is already installed, say where |
| Four cards | The 4 main ways to use it. Each: a title, when to use it, and one example in a gold box, using real HPM work (CleanOps, HPM One, fleet, engineering, SOPs) |
| Two boxes | Usually "Which one do I need?" (situation → use) or "What it checks", and "Tips and cautions" |
| Footer | Kit name, version and month; the source. One line only |

Fewer than four uses? Use two cards, or one wide box. Don't invent uses to fill space.

## 3. Write it

- Copy `template.html` from this skill's folder. Keep its `<style>` block; change only the content.
- Write in plain English: short sentences, everyday words, no buzzwords. Commands in `<code>`.
- Keep HPM's brand: navy #1F3864, gold #C9A227, cream #F7F1E6; Oswald, Source Sans 3, Kantumruy Pro for Khmer.
- Add cautions that matter: privacy, cost, licences, "check before you trust", Khmer needs a native speaker's check.

## 4. Make the PDF and check it fits

```bash
node "<this skill's folder>/render.mjs" <name>-guide.html <Name>-Guide.pdf preview.png
```

- `TOO LONG by N px`: cut words first (merge bullets, drop the weakest row), then reduce spacing or font size a little. Run again until it says OK.
- Look at `preview.png` yourself: nothing cut off, the footer on one line, no empty half-page.
- No Playwright or Chrome? Give the HTML and tell the user to open it in a browser and print → Save as PDF, A4, background graphics on.

## 5. Save and tell the user

- Save the HTML and PDF where PLACEMENT.md says guides go (if unsure: next to what the guide is about, or `00_Inbox/`). Never save `preview.png` in the workspace.
- Add a line to LOG.md.
- Reply in a few lines: where the PDF is, what each section covers, and anything you could not check.
