# HPM workspace kit

A folder design that lets Claude work like a trained employee instead of a day labourer who has to be told everything every time. It is based on the video "Folder design that makes Claude Code 10× better" (Andrej Karpathy's method), adapted to HPM's work.

## The three ideas, and where they are in this kit

| Idea from the video | In this kit |
|---|---|
| **1. A floor guide**, like the store map at a mall entrance. The AI reads it and knows where everything is, so you don't paste long instructions. | `CLAUDE.md` at the top (the whole map), plus small guides inside `02_SOPs/` and `04_Engineering/` |
| **2. Rules for where new files go.** Without them the AI scatters drafts everywhere (the video's author ended up with 444 loose files). It also covers: one folder per piece of work, never delete (move to "rejected"), an "unsure → inbox" rule, and a handover notebook. | `PLACEMENT.md` (the table), `00_Inbox/`, `99_Rejected/`, `LOG.md` (handover notebook) |
| **3. Save the whole folder** with Git, like a game save, so any AI mistake can be undone. Autosave records every change; manual saves mark finished work. Claude's own rewind can't undo changes made by commands, but Git can. | `.claude/hooks/autosave.sh` (automatic, runs after every Claude change), `tools/save-point.sh` (manual save points) |
| The "organise my messy computer" request | `ORGANIZE-PROMPT.md` |
| Prompt codes from the Short "Claude prompt codes": **OODA, L99, Scaffold, Ghost** | `.claude/skills/` (type `/ooda`, `/l99`, `/scaffold`, `/ghost`, or start a prompt with the word). Cheat sheet: `07_AI/prompts/prompt-codes.md`. Printable one-page guide: `Prompt-Codes-Guide.pdf` |
| **video-to-skill** (from the Short "Claude can now watch YouTube tutorials"): turns a YouTube video or playlist into a skill | Installed on your own computer, not in this kit. One-page guide: `Video-to-Skill-Guide.pdf` |
| **apple-design** (from the Short "Apple design skill upgrades websites"): design review against Apple's principles | Installed in the HPM apps project (`.claude/skills/apple-design`). One-page guide: `Apple-Design-Guide.pdf` |
| **Simple guides** like the three PDFs above, for any tool or process | `.claude/skills/simple-guide/`: type `/simple-guide` or ask "make a simple guideline for …". It reads the real source, fills an HPM-style A4 template and checks the PDF fits on one page (`render.mjs`, needs Playwright or Chrome). |

## The design

```
HPM-Workspace/
├── CLAUDE.md          ← floor guide (AI reads it first)
├── PLACEMENT.md       ← "this kind of file → that folder"
├── LOG.md             ← handover notebook: what was done, what is next
├── 00_Inbox/          ← unsure? it goes here
├── 01_Company/        ← facts: people, sites, brand, contacts
├── 02_SOPs/           ← drafts/ → approved/
├── 03_Operations/     ← Cleaning (CleanOps), Fleet
├── 04_Engineering/    ← _standards/ + Projects/<YYYY-NN_Name>/01_Input…06_Reports
├── 05_Media/          ← videos, presentations
├── 06_External/       ← documents from outside HPM
├── 07_AI/             ← prompts and procedures that work
├── 99_Rejected/       ← old versions; never delete
├── tools/save-point.sh
└── .claude/           ← autosave + skills (OODA, L99, Scaffold, Ghost, simple-guide)
```

It is split by **department and type of work**, as the video recommends. It follows what I could see of your work: SOPs, cleaning and fleet operations, structural engineering projects (ETABS / SketchUp / ArchiCAD / BIM / BOQ) and AI videos. Rename or add floors to match how HPM really works.

## Setting it up (about 15 minutes)

1. Copy the `template/` folder to where you keep work, for example `Documents/HPM-Workspace`.
2. Open a terminal in that folder and turn on saving:
   ```bash
   git init
   git add -A
   git commit -m "Workspace created"
   chmod +x tools/save-point.sh .claude/hooks/autosave.sh
   ```
3. Optional but recommended: make a **private** GitHub repository and push to it. That gives you an off-computer backup and lets Claude in the cloud use the same workspace.
4. Open Claude Code in the folder and paste instruction **A** from `ORGANIZE-PROMPT.md` to sort your existing files. Copy them into `00_Inbox/` first.
5. Fill in `01_Company/`: the org chart, the site list and the brand. These are the facts Claude will use instead of guessing.

## Daily use

- Just ask: *"Revise the cleaning SOP for the new toilet schedule"* or *"Start the BOQ for the warehouse project"*. Claude reads the floor guide, finds the right files, puts the result in the right place and writes in LOG.md.
- When something is finished and good, say *"make a save point: <what>"*. Claude runs `tools/save-point.sh`.
- If Claude breaks something, say *"undo the last change to <file>"* or *"restore the workspace to the save point <name>"*.

## Two cautions

- **Big files** (ETABS models over 50 MB, videos, large DWG sets) make Git slow. Keep them in the company cloud drive and leave a `LINK.md` in the folder saying where. `.gitignore` already skips videos and ETABS temporary files.
- **Private data.** Staff details and client documents must only go to a **private** repository. Never make this repository public.
