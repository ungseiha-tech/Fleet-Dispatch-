---
name: scaffold
description: Turn a project or goal into a step-by-step plan people can follow. Use when the user types /scaffold, starts a prompt with "Scaffold", or asks to plan a project, a rollout, a pilot, an SOP change, an engineering job or a video.
---

# Scaffold: a plan you can follow

Turn the user's project into a plan. Check the workspace first (CLAUDE.md, PLACEMENT.md, the project folder, LOG.md) so the plan fits how HPM already works.

Give:

1. **Goal**: one sentence, and how we know it is finished (a measurable "done" test).
2. **Phases**: 3 to 6, in order. For each phase a table:

   | # | Step | Owner (role) | Takes | Done when | Needs first |
   |---|---|---|---|---|---|

   Each step must be small enough to finish in a day or less, and must start with a verb ("Print QR stickers", not "QR stickers").
3. **Decisions needed**: things only the user or management can decide, with the date they are needed by.
4. **Risks**: the top three, each with what we do if it happens.
5. **This week**: the first three steps to start now.

Rules:
- Use roles, not names, unless the workspace says who does what.
- Do not invent dates in the past or deadlines the user did not give: show durations ("2 days") and let the user set the calendar.
- If the project is too big for one plan, say so and scaffold only the first phase in detail.
- If the user agrees, save the plan as a Markdown file where PLACEMENT.md says plans go, and add a line to LOG.md.
