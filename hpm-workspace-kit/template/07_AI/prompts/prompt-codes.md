# Prompt codes (OODA, L99, Scaffold, Ghost)

From the Short "Claude prompt codes" (youtube.com/shorts/8sIyJv1zrZg). On their own these words are not secret commands: Claude only guesses what they mean.
In this workspace they ARE real: each one is a skill in `.claude/skills/`, so Claude follows written instructions.

| Type | What you get | Example |
|---|---|---|
| `/ooda` or start with **OODA** | Observe, Orient, Decide, Act: facts → meaning → options + one recommendation → next actions with owners | OODA: the canteen failed two hygiene checks this month |
| `/l99` or start with **L99** | One committed answer, three reasons, the biggest risk | L99: should the pilot start with Cleaning or Fleet? |
| `/scaffold` or start with **Scaffold** | Goal, phases, step table (owner, time, done-when), decisions, risks, this week's first steps | Scaffold: HPM One pilot at Head Office and Tower B |
| `/ghost` or start with **Ghost** | The same text, sounding like a person wrote it | Ghost: [paste the notice to cleaners] |

Combine them: "Scaffold the guest-house deep clean, then Ghost the notice to the team."
To change how a code behaves, edit its `SKILL.md`.
