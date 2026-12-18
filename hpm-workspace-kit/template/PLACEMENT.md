# Where each kind of file goes

AI: check this table **every time** you create, save or move a file. If nothing matches, use `00_Inbox/` and tell the user.

| Kind of file | Goes in | Name it |
|---|---|---|
| Company fact (org chart, site list, contact list, policy) | `01_Company/` (staff details in `people/`, buildings in `sites/`, logo and colours in `brand/`) | `topic.md` / `topic.xlsx` |
| New or revised SOP, being written | `02_SOPs/drafts/YYYY-MM-DD_SOP-name/` | `SOP-name_v1.docx`, `_v2`… |
| SOP signed off | `02_SOPs/approved/` | `SOP-code_SOP-name.docx` |
| Cleaning ops (zones, rosters, CleanOps exports, inspection reports) | `03_Operations/Cleaning/` | `YYYY-MM-DD_what.xlsx` |
| Vehicle and driver bookings, fleet reports | `03_Operations/Fleet/` | `YYYY-MM-DD_what` |
| New engineering project | `04_Engineering/Projects/YYYY-NN_ProjectName/` (copy `_TEMPLATE_YYYY-NN_ProjectName`) | |
| Architect drawings, site photos, client brief | `…/Projects/<project>/01_Input/` | keep the original names |
| ETABS / SketchUp / ArchiCAD / IFC / ProtaStructure models | `…/02_Models/` | `Project_Model_vN.ext` |
| Calculations, design checks | `…/03_Calcs/` | `YYYY-MM-DD_check-name` |
| Rebar and 2D drawings, DWG/PDF sets | `…/04_Drawings/` | `Project_DrawingNo_revX` |
| BOQ, quantities, cost estimates | `…/05_BOQ/` | `Project_BOQ_vN.xlsx` |
| Reports to the client, error-check reports | `…/06_Reports/` | `YYYY-MM-DD_report-name` |
| Design codes, BOQ rate tables, title blocks used by all projects | `04_Engineering/_standards/` | |
| Video (including AI construction-stage videos), with its script and images | `05_Media/videos/YYYY-MM-DD_video-name/` | |
| Slide decks, posters | `05_Media/presentations/YYYY-MM-DD_name/` | |
| Anything received from outside HPM (supplier quote, standard, client letter) | `06_External/` | `YYYY-MM-DD_from-who_what` |
| A prompt that worked well | `07_AI/prompts/` | `task-name.md` |
| Step-by-step procedure for a repeated AI job | `07_AI/procedures/` | `job-name.md` |
| Draft, scratch note or test output that you will throw away | **do not save it in the workspace** | |
| Old version, replaced file, idea we dropped | `99_Rejected/YYYY-MM-DD_what/` | keep the original name |
| **Not sure** | `00_Inbox/` | |

## How to place things

1. **Each piece of work gets its own folder.** Never put many results loose in one folder.
2. **Never delete. Move to `99_Rejected/`.** Old versions stay available to compare.
3. **Don't overwrite. Make a new version** (`_v2`, `_v3`), then move older versions to `99_Rejected/`.
4. **Large files** (models over 50 MB, videos, DWG sets): keep them in the company cloud drive and put a short `LINK.md` here saying where they are. Git is for text and smaller files.
5. After placing files, add a line to `LOG.md`.
