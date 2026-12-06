# LayOut module (MVP sheet generation)

- Status: Design (TASK-32). Every runtime behaviour is **UNVERIFIED** until validation pack 1
  (ADR 0002 section 7a).
- Follows: ADR 0002 section 1 (MVP), section 3 (user template), section 4 (safety);
  `bridge-protocol.md`; `error-model.md`; `layout-api-survey.md`.

## 1. What the MVP does

Input: a **saved** SketchUp model with existing scenes, and a LayOut template supplied by the
user.

Output, written by one tool call:
- a **new** `.layout` document with one sheet (page) per requested scene;
- on each sheet, a viewport of that scene at a set scale, a caption, and the template's title
  block with its fields filled.

A second call exports the document to PDF.

The LayOut API runs inside SketchUp's Ruby (`Layout::Document`). It edits `.layout` files and
does not drive the LayOut application window (layout-api-survey.md section 1).

## 2. Approach: stateless, file-based, declarative

- **Stateless.** Every tool call opens the files it needs, does its work and saves. No document
  handle lives between calls. A crash or a lost connection therefore leaves no half-open state
  in the extension. Each call also reports exactly which files it wrote.
- **Declarative.** `layout_create_sheets` takes a whole **sheet spec** (section 4) and builds
  the document in one call. This means fewer round trips, less chance for the agent to leave a
  document half built, and a single place to validate inputs.
- **Lower-level editing tools are post-MVP.** Adding a single viewport or moving entities in an
  existing document belongs to M5 (sync) and later.

## 3. Tools and bridge methods

| MCP tool | Bridge method | Flags | Purpose |
| --- | --- | --- | --- |
| `layout_inspect_template` | `layout.inspect_template` | read-only, idempotent | Paper size, pages, layers, title block fields and viewport slots of a template (TASK-33). |
| `layout_create_sheets` | `layout.create_sheets` | writes files (`overwrite`), not idempotent | Build a new document from a sheet spec (TASK-34). |
| `layout_export_pdf` | `layout.export_pdf` | writes files (`overwrite`), not idempotent | Export a `.layout` to PDF (TASK-35). |

Notes:
- None of these tools modifies the SketchUp model, so no undo operation is involved.
- The writing tools follow the `file_exists` / `overwrite` rule from ADR 0002. The extension
  checks `params["path"]`, so these methods name their output parameter `path`.

## 4. Sheet spec (`layout_create_sheets`)

```json
{
  "path": "C:/projects/house/sheets/house-a.layout",
  "overwrite": false,
  "model_path": "C:/projects/house/house.skp",
  "template_path": "C:/projects/office/a3-template.layout",
  "fields": {"Project": "House A", "Client": "J. Silva", "Date": "2026-12-06"},
  "sheets": [
    {"scene": "Plan", "title": "Ground floor plan", "scale": "1:50"},
    {"scene": "Section A", "title": "Section A-A", "scale": "1:50"},
    {"scene": 3, "title": "South elevation", "scale": "1:100", "caption": false}
  ]
}
```

| Field | Rules |
| --- | --- |
| `path` | Output `.layout`. Must end in `.layout`. The parent directory must exist. Refused with `file_exists` if present and `overwrite` is not true. |
| `model_path` | `.skp` file to reference. Defaults to the active model's path. Refused with `model_not_saved` when the referenced model is the active one and it is unsaved (`path` empty) or modified, because LayOut reads the file on disk and the server never saves the model (ADR 0002). |
| `template_path` | `.layout` template. Optional; without it, an empty document (`Layout::Document.new`) is used. |
| `fields` | Values for the template's custom-text auto-text fields, by name (section 5.2). Unknown names are refused with `invalid_params`, listing the available names. |
| `sheets` | 1 to 50 entries, in page order. |
| `sheets[].scene` | Scene name, or 1-based scene index as returned by `sketchup_list_scenes`. Index 0 is LayOut's default "Last saved SketchUp View" and is not accepted. |
| `sheets[].title` | Page name. The template shows it through `<PageName>` auto-text, if present. |
| `sheets[].scale` | `"1:N"` with N between 1 and 10000. Applied only to orthographic scenes; a perspective scene with a scale is refused with `invalid_params`. |
| `sheets[].caption` | Default `true`: adds a text below the viewport, `"<title> - <scale>"`. |

Result:

```json
{"path": "...", "pages": [{"index": 1, "title": "...", "scene": "Plan", "scene_index": 1, "scale": "1:50", "viewport_bounds_in": [x, y, w, h]}],
 "fields_filled": ["Project", "Client", "Date"], "warnings": []}
```

## 5. Template conventions

A template is an ordinary LayOut document. The tool needs only these conventions, all of which
can be set up in the LayOut user interface:

### 5.1 Pages and layers

- **The title block lives on a shared layer**, so it appears on every page. This is the usual
  LayOut practice.
- **The first page of the template is the model sheet.** For each sheet in the spec:
  - sheet 1 reuses template page 1;
  - later sheets are added with `Pages#add(name)`.
  - Shared layers carry the title block onto the new pages.
  - Non-shared content of template page 1 is **not** copied to the added pages. The API has
    no page duplication in the surveyed classes (UNVERIFIED: re-check
    `Layout::Pages`).
- **Pages after the first** in the template are kept unchanged after the generated sheets.
  Example: a cover sheet would be kept. (Open question for the owner: keep or drop them? The
  MVP keeps them and returns a warning.)

### 5.2 Title block fields

- **Fields are custom-text auto-text definitions** (`Layout::AutoTextDefinition` with
  `TYPE_CUSTOM_TEXT`). They are listed by `Document#auto_text_definitions`, and each one has a
  `name`.
- **The tool fills a field with `custom_text=`.** Text boxes in the template that show the tag
  then display the value.
- **Text that changes per page uses LayOut's built-in auto-text**, such as `<PageName>` and
  `<PageNumber>`. The tool does not set these values.
- **The text in the template is never edited directly.** The office's layout stays untouched.
- **A template without custom-text fields still works.** `fields` must then be empty.
  `layout_inspect_template` shows what is available.

### 5.3 Viewport slot

- **Where the viewport goes is defined by a placeholder.** Draw a `Layout::Rectangle` on a
  non-shared layer named **`MCP Viewport`** on template page 1. Its bounds become the viewport
  bounds on every sheet.
- **The placeholder is removed from the generated document** with
  `Document#remove_entity`, and the `MCP Viewport` layer is kept empty.
- **Without a placeholder**, the slot is the page minus a 5 % margin, minus the bounding box of
  the shared-layer entities when they sit along the bottom or right edge (the title block).
  Placement is best effort, and the result carries a warning.
- **Units:** `PageInfo#width` and `#height` are in inches (official docs). Bounds are assumed
  to be in inches too. **UNVERIFIED**, checked by TASK-8 experiment 4.

## 6. Viewports

For each sheet:

```ruby
model = Layout::SketchUpModel.new(model_path, slot_bounds)
model.current_scene = scene_index          # 1-based for model scenes
model.scale = 1.0 / n if !model.perspective?
doc.add_entity(model, layer_for_viewports, page)
```

- **The scene's own camera is kept**, so `view=` is never set. `camera_modified?` is reported
  in the result. If it is true, a warning is added.
- **Scale assumption:** `"1:N"` is assumed to map to `scale = 1/N`. **UNVERIFIED**, checked by
  TASK-8 experiment 4b. If the validation pack shows a different meaning, only the conversion
  function changes.
- **The viewport is placed in the slot's top-left corner.** If the scaled model does not fit
  the slot, the viewport keeps its bounds and the drawing is clipped, with a warning. Detecting
  this needs the rendered extent: **UNVERIFIED** whether `bounds` reflects the scaled content.
- **Viewport layer:** the `MCP Viewport` layer if present, otherwise the first non-shared
  layer.
- **Rendering:** `render` is not called. LayOut renders on open or export. **UNVERIFIED**
  whether export renders automatically (TASK-8 experiment 4).

## 7. PDF export

- `Document#export(path, options)` is available since LayOut 2020.1. The format follows the
  file extension.
- Optional `page_range` maps to `:page_range` (LayOut 2024.0).
- **Deadline:** 120 s by default. **UNVERIFIED**, timed by TASK-8 experiment 4c.
- **The source `.layout` must be saved.** The tool takes a path, not a document handle.

## 8. Errors

| Situation | Code |
| --- | --- |
| Template, model or source `.layout` missing | `not_found` |
| Output exists without `overwrite` | `file_exists` |
| Active model unsaved or modified | `model_not_saved` (**new code**: add to bridge-protocol.md section 6, errors.py and errors.rb in TASK-34) |
| Bad scene, scale, field name, or perspective scene with scale | `invalid_params` (`data.errors` lists the field errors) |
| LayOut API raises: file locked, open in LayOut, corrupt | `operation_failed` with `data.exception` |

**UNVERIFIED:** what happens when the output or template file is open in the LayOut
application. TASK-8 experiment 3c checks this. Until then, the tool description tells the agent
to ask the user to close the file in LayOut first.

## 9. Open items for the validation pack

| Item | Resolved by |
| --- | --- |
| `Layout` loadable in the SketchUp Ruby Console | TASK-8 exp 1 |
| Create, open and save with LayOut closed, and while the file is open | TASK-8 exp 3 |
| Bounds units, scale meaning, export rendering and duration | TASK-8 exp 4 |
| Placeholder rectangle detection and removal; custom-text auto-text filling | Validation pack 1, using the example template (TASK-36) |
| Page duplication availability in `Layout::Pages` | Docs re-check in TASK-34; validation pack 1 |
