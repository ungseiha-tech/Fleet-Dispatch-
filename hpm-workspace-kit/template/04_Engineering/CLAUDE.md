# Engineering floor guide

- **One project = one folder** in `Projects/`, named `YYYY-NN_ProjectName` (e.g. `2026-07_NVC-Warehouse`). Start by copying `_TEMPLATE_YYYY-NN_ProjectName`.
- Inside each project, work moves left to right: `01_Input → 02_Models → 03_Calcs → 04_Drawings → 05_BOQ → 06_Reports`.
- Each project gets a `PROJECT.md` at its top: client, location, storeys, design code, concrete and steel grades, current stage, open issues. Read it before touching the project.
- Never change files in `01_Input/`. They are what the client or architect sent.
- Model versions: `Project_Model_v1.edb`, `_v2`… When a version is replaced, move it to `99_Rejected/YYYY-MM-DD_Project_Model_vN/`.
- Shared design rules (codes, load tables, BOQ rates, title blocks) live in `_standards/`. Use them; don't copy them into projects.
- Useful skills for this floor: sketchup-to-etabs-design-boq, etabs-ifc-verify, etabs-ifc-error-detector, etabs-to-archicad-2d-drawings, etabs-to-protastructure-rebar-drawings, structural-design-pipeline, drawings-to-bim-model.
