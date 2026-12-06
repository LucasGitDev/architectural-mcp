# LayOut Ruby API survey (SketchUp 2025)

Task: TASK-6. Scope: what the official LayOut Ruby API reference documents, filtered to what is available in SketchUp 2025.

## 1. Intro

**Sources (official only)**

- File overview: https://ruby.sketchup.com/file.LayOut.html
- Document: https://ruby.sketchup.com/Layout/Document.html
- Class pages: `https://ruby.sketchup.com/Layout/<Class>.html` (linked from the pages above)

**Date fetched:** 2026-12-06.

**Method of retrieval.** Pages were read through a summarizing web fetch, not as raw HTML. Signatures and version tags below are as reported by that fetch. Where a summary was ambiguous or incomplete, the entry is marked `NOT VERIFIED`. Before relying on an exact signature in code, re-check it against the live page.

**Rule for "available in 2025".** Each documented item carries an `@version` tag of the form `LayOut <year>` or `LayOut <year>.<minor>`. An item is treated as available in SketchUp 2025 when its tag is `2025` or lower (for example `LayOut 2018`, `LayOut 2020.1`, `LayOut 2024.0`). Items tagged `LayOut 2026.x` or `LayOut 2027.x` are excluded. Items with no tag are `NOT VERIFIED`. The fetched pages say nothing about which SketchUp release ships which LayOut version, so the tag is the only basis used here.

**Legend:** `✅` = tag <= 2025. `❌` = tag > 2025 (excluded). `NOT VERIFIED` = no tag, or the detail could not be confirmed.

## 2. Class summary

| Class | Doc URL | Purpose | @version of class |
|---|---|---|---|
| `Layout::Document` | https://ruby.sketchup.com/Layout/Document.html | A LayOut `.layout` document: open, create, save, export, pages, layers. | LayOut 2018 |
| `Layout::Page` | https://ruby.sketchup.com/Layout/Page.html | One page of a document; its entities, layer visibility, name. | LayOut 2018 |
| `Layout::Pages` | https://ruby.sketchup.com/Layout/Pages.html | Collection of a document's pages (add, remove, reorder). | LayOut 2018 |
| `Layout::Layer` | https://ruby.sketchup.com/Layout/Layer.html | A layer; shared/non-shared, locked, name. | LayOut 2018 |
| `Layout::Layers` | https://ruby.sketchup.com/Layout/Layers.html | Collection of a document's layers (add, remove, reorder). | LayOut 2018 |
| `Layout::LayerInstance` | https://ruby.sketchup.com/Layout/LayerInstance.html | A layer as placed on a page (or shared); holds entities and draw order. | LayOut 2018 |
| `Layout::Entity` | https://ruby.sketchup.com/Layout/Entity.html | Base class for all drawable items: bounds, style, layer, group, transform. | LayOut 2018 |
| `Layout::Entities` | https://ruby.sketchup.com/Layout/Entities.html | Collection of entities (index, iterate, length). | LayOut 2018 |
| `Layout::Group` | https://ruby.sketchup.com/Layout/Group.html | Groups entities; scale factor; ungroup. | LayOut 2018 |
| `Layout::SketchUpModel` | https://ruby.sketchup.com/Layout/SketchUpModel.html | A SketchUp model (.skp) placed on a page; scene, render mode, scale, view. | LayOut 2018 |
| `Layout::Label` | https://ruby.sketchup.com/Layout/Label.html | Text label with optional leader line and connection point. | LayOut 2018 |
| `Layout::FormattedText` | https://ruby.sketchup.com/Layout/FormattedText.html | Rich text content (plain text, RTF, styles). | LayOut 2018 |
| `Layout::LinearDimension` | https://ruby.sketchup.com/Layout/LinearDimension.html | Linear dimension between two points. | LayOut 2018 (constructor with alignment: 2026.0) |
| `Layout::AngularDimension` | https://ruby.sketchup.com/Layout/AngularDimension.html | Angular dimension between two lines. | LayOut 2018 |
| `Layout::Table` | https://ruby.sketchup.com/Layout/Table.html | Table of rows and columns. | LayOut 2018 (`size_to_fit`: 2027.0) |
| `Layout::Rectangle` | https://ruby.sketchup.com/Layout/Rectangle.html | Rectangle, lozenge, bulged or rounded shape. | LayOut 2018 |
| `Layout::Path` | https://ruby.sketchup.com/Layout/Path.html | Straight, bezier, arc or circle path; arrows. | LayOut 2018 |
| `Layout::Image` | https://ruby.sketchup.com/Layout/Image.html | Raster image from a file path. | LayOut 2018 |
| `Layout::Style` | https://ruby.sketchup.com/Layout/Style.html | Style (fill, stroke, font, arrows, dimension units). | LayOut 2018 |

Also listed on the file overview but not detailed in this survey: `Layout::Ellipse` (https://ruby.sketchup.com/Layout/Ellipse.html), `Geom::Point2d`, `Geom::Point3d`, `Geom::Transformation2d`. Not checked: `Layout::Point`, `Layout::Rect`, `Layout::AutoTextDefinition`, `Layout::ConnectionPoint`. Their existence and API on the official site is `NOT VERIFIED`.

---

## 3. Classes

### 3.1 Layout::Document
Doc: https://ruby.sketchup.com/Layout/Document.html

| Method signature | Returns | @version | Notes |
|---|---|---|---|
| `.open(path)` | `Layout::Document` | LayOut 2018 ✅ | Loads an existing `.layout` file. Open/load entry point. |
| `#initialize` (listed as `Document.new`) | `Layout::Document` | LayOut 2018 ✅ | Creates an empty document with one layer and one page. Exact text `NOT VERIFIED`: fetch reported "#initialize" with no arguments. |
| `#initialize(template_path)` | `Layout::Document` | LayOut 2018 ✅ | Creates an unsaved document from a template file. Exact text `NOT VERIFIED` (same caveat). |
| `#save` | Object | LayOut 2018 ✅ | Saves to the current path. |
| `#save(path, version = VERSION_CURRENT)` | Object | LayOut 2018 ✅ | Saves to `path` in the given file-format version. |
| `#export(file_path, options = nil)` | Object | LayOut 2020.1 ✅ | Exports to a format chosen by file extension. `:page_range` option added in LayOut 2024.0 (per page). |
| `#pages` | `Layout::Pages` | LayOut 2018 ✅ | Pages of the document. |
| `#layers` | `Layout::Layers` | LayOut 2018 ✅ | Layers of the document. |
| `#shared_entities` | `Layout::Entities` | LayOut 2018 ✅ | Entities on shared layers. |
| `#add_entity(entity, layer, page)` | `Layout::Entity` | LayOut 2018 ✅ | Adds an entity on a layer and page. |
| `#add_entity(entity, layer)` | `Layout::Entity` | LayOut 2018 ✅ | Adds an entity on a shared layer (no page). |
| `#remove_entity(entity)` | Object | LayOut 2018 ✅ | Removes an entity (and children, for a group). |
| `#page_info` | `Layout::PageInfo` | LayOut 2018 ✅ | Document page settings. |
| `#units` / `#units=(units_format)` | Integer / Object | LayOut 2018 ✅ | Unit format. |
| `#precision` / `#precision=(precision)` | Float / Object | LayOut 2018 ✅ | Precision. |
| `#grid`, `#grid_snap_enabled?`, `#grid_snap_enabled=(enabled)` | `Layout::Grid` / Boolean / Object | LayOut 2018 ✅ | Grid settings. |
| `#object_snap_enabled?`, `#object_snap_enabled=(enabled)` | Boolean / Object | LayOut 2018 ✅ | Inference snapping. |
| `#path` | String | LayOut 2018 ✅ | Full file path; empty string if unsaved. |
| `#auto_text_definitions` | `Layout::AutoTextDefinitions` | LayOut 2018 ✅ | Auto-text definitions. |
| `#render_mode_override` / `#render_mode_override=(render_mode)` | Integer / Object | LayOut 2023.1 ✅ | Override render mode for SketchUpModels in the document. |
| `#time_created`, `#time_modified`, `#time_published` | Time | LayOut 2018 ✅ | Timestamps. |
| `#attribute_dictionary(name)`, `#get_attribute(...)`, `#set_attribute(...)`, `#delete_attribute(...)` | various | LayOut 2026.0 ❌ | Excluded: tagged after 2025. |

### 3.2 Layout::Page
Doc: https://ruby.sketchup.com/Layout/Page.html

| Method signature | Returns | @version | Notes |
|---|---|---|---|
| `#document` | `Layout::Document` | LayOut 2018 ✅ | Owning document. |
| `#entities` | `Layout::Entities` | LayOut 2018 ✅ | All entities on the page, across layer instances. |
| `#nonshared_entities` | `Layout::Entities` | LayOut 2018 ✅ | Entities unique to this page. |
| `#layer_instances` | `Array<Layout::LayerInstance>` | LayOut 2018 ✅ | Layer instances for the page. |
| `#layer_visible?(layer)` | Boolean | LayOut 2018 ✅ | Layer visibility on this page. |
| `#set_layer_visibility(layer, visible)` | Boolean | LayOut 2018 ✅ | Shows or hides a layer on this page. |
| `#name` / `#name=(name)` | String / Object | LayOut 2018 ✅ | Page name. Setter raises ArgumentError for empty string. |
| `#in_presentation?` / `#in_presentation=(in_presentation)` | Boolean / Object | LayOut 2018 ✅ | Presentation inclusion. |
| `#==(other)` | Boolean | LayOut 2018 ✅ | Identity. |
| `#attribute_dictionary`, `#get_attribute`, `#set_attribute`, `#delete_attribute` | various | LayOut 2026.0 ❌ | Excluded: tagged after 2025. |

### 3.3 Layout::Pages
Doc: https://ruby.sketchup.com/Layout/Pages.html

| Method signature | Returns | @version | Notes |
|---|---|---|---|
| `#[](index)` | `Layout::Page` | LayOut 2018 ✅ | Raises IndexError if out of range. |
| `#add(name = nil)` | `Layout::Page` | LayOut 2018 ✅ | Adds a page as the last page. |
| `#remove(page)` / `#remove(index)` | Object | LayOut 2018 ✅ | Deletes a page. |
| `#reorder(page, new_index)` / `#reorder(index, new_index)` | Object | LayOut 2018 ✅ | Moves a page. |
| `#index(page)` | `Integer?` | LayOut 2018 ✅ | Index or nil. |
| `#initial` / `#initial=(page)` / `#initial=(index)` | `Layout::Page` / Object | LayOut 2018 ✅ | Page shown on next open. |
| `#length` (alias `#size`) | Integer | LayOut 2018 ✅ | Page count. |
| `#each { \|page\| ... }` | Object | LayOut 2018 ✅ | Do not remove pages during iteration. |

### 3.4 Layout::Layer
Doc: https://ruby.sketchup.com/Layout/Layer.html

| Method signature | Returns | @version | Notes |
|---|---|---|---|
| `#document` | `Layout::Document` | LayOut 2018 ✅ | Owning document. |
| `#name` / `#name=(name)` | String / Object | LayOut 2018 ✅ | Setter raises ArgumentError for empty string. |
| `#locked?` / `#locked=(locked)` | Boolean / Object | LayOut 2018 ✅ | Setter raises ArgumentError if no unlocked, visible layer would remain. |
| `#shared?` | Boolean | LayOut 2018 ✅ | Shared flag. |
| `#set_shared(page, share_action)` | Object | LayOut 2018 ✅ | Makes the layer shared. Raises LockedLayerError if locked. |
| `#set_nonshared(page, unshare_action)` | Object | LayOut 2018 ✅ | Makes the layer non-shared. Raises LockedLayerError if locked. |
| `#layer_instance` | `Layout::LayerInstance` | LayOut 2018 ✅ | For a shared layer. Raises ArgumentError if not shared. |
| `#layer_instance(page)` | `Layout::LayerInstance` | LayOut 2018 ✅ | Instance for the given page. |
| `#==(other)` | Boolean | LayOut 2018 ✅ | Identity. |

### 3.5 Layout::Layers
Doc: https://ruby.sketchup.com/Layout/Layers.html

| Method signature | Returns | @version | Notes |
|---|---|---|---|
| `#[](index)` | `Layout::Layer` | LayOut 2018 ✅ | Raises IndexError if out of range. |
| `#add(shared = false)` | `Layout::Layer` | LayOut 2018 ✅ | Adds an unnamed layer, last. |
| `#add(name, shared = false)` | `Layout::Layer` | LayOut 2018 ✅ | Adds a named layer, last. |
| `#remove(layer, delete_entities = false)` / `#remove(index, delete_entities = false)` | Object | LayOut 2018 ✅ | Removes a layer; optionally deletes its entities. |
| `#reorder(layer, new_index)` / `#reorder(index, new_index)` | Object | LayOut 2018 ✅ | Moves a layer. |
| `#active` / `#active=(layer)` / `#active=(index)` | `Layout::Layer` / Layer | LayOut 2018 ✅ | Layer shown on next open. |
| `#index(layer)` | `Integer?` | LayOut 2018 ✅ | Index or nil. |
| `#length` (alias `#size`) | Integer | LayOut 2018 ✅ | Layer count. |
| `#each { \|layer\| ... }` | Object | LayOut 2018 ✅ | Do not remove during iteration. Class includes Enumerable. |

### 3.6 Layout::LayerInstance
Doc: https://ruby.sketchup.com/Layout/LayerInstance.html

| Method signature | Returns | @version | Notes |
|---|---|---|---|
| `#definition` | `Layout::Layer` | LayOut 2018 ✅ | The layer this instance refers to. |
| `#entities` | `Layout::Entities` | LayOut 2018 ✅ | Entities on this layer instance. |
| `#entity_index(entity)` | Integer | LayOut 2018 ✅ | Draw-order index. |
| `#reorder_entity(entity, index)` | Object | LayOut 2018 ✅ | Changes draw order. |
| `#==(other)` | Boolean | LayOut 2018 ✅ | Identity. |

### 3.7 Layout::Entity (base class)
Doc: https://ruby.sketchup.com/Layout/Entity.html

Known direct subclasses (per page): AngularDimension, Ellipse, FormattedText, Group, Image, Label, LinearDimension, Path, Rectangle, ReferenceEntity, SketchUpModel, Table.

| Method signature | Returns | @version | Notes |
|---|---|---|---|
| `#bounds` | `Geom::Bounds2d` | LayOut 2018 ✅ | 2D rectangular bounds. |
| `#drawing_bounds` | `Geom::OrientedBounds2d` | LayOut 2018 ✅ | 2D drawing bounds. |
| `#untransformed_bounds` / `#untransformed_bounds=(bounds)` | `Geom::Bounds2d` / Object | LayOut 2018 ✅ | Bounds before explicit transformation. |
| `#transformation` | `Geom::Transformation2d?` | LayOut 2018 ✅ | Explicit transformation or nil. |
| `#transform!(transformation)` | Object | LayOut 2018 ✅ | Applies a `Geom::Transformation2d`. Raises ArgumentError for non-invertible transformation since LayOut 2026.1 (tag on that note is post-2025; the base method is 2018). |
| `#style` / `#style=(style)` | `Layout::Style?` / Object | LayOut 2018 ✅ | Style; nil for groups. |
| `#document` | `Layout::Document?` | LayOut 2018 ✅ | Owning document. |
| `#page` | `Layout::Page?` | LayOut 2018 ✅ | Nil if shared or not in a document. |
| `#group` | `Layout::Group?` | LayOut 2018 ✅ | Containing group. |
| `#layer_instance` | `Layout::LayerInstance?` | LayOut 2018 ✅ | Nil for groups. |
| `#on_shared_layer?` | Boolean | LayOut 2018 ✅ | Shared-layer test. |
| `#move_to_layer(layer)` / `#move_to_layer(layer, pages)` | Object | LayOut 2018 ✅ | Moves to a layer. Known bug: before LayOut 2024.0 it failed to move entities off non-shared layers. |
| `#move_to_group(group)` | Object | LayOut 2018 ✅ | Moves into a group, removing it from its previous group. |
| `#locked?` / `#locked=(is_locked)` | Boolean / Object | LayOut 2018 ✅ | Lock state. |
| `#==(other)` | Boolean | LayOut 2018 ✅ | Identity. |
| `#attribute_dictionary`, `#get_attribute`, `#set_attribute`, `#delete_attribute(*args)` | various | LayOut 2026.0 ❌ | Excluded: tagged after 2025. `delete_attribute` exact overloads `NOT VERIFIED`. |

### 3.8 Layout::Entities
Doc: https://ruby.sketchup.com/Layout/Entities.html

| Method signature | Returns | @version | Notes |
|---|---|---|---|
| `#[](index)` | `Layout::Entity` | LayOut 2018 ✅ | Raises ArgumentError if the collection came from a Page. |
| `#each(flags = {}) { \|entity\| ... }` | Object | LayOut 2018 ✅ | Flags: `:skip_hidden`, `:skip_locked`. Copy with `to_a` before removing. |
| `#reverse_each(*args) { \|entity\| ... }` | Object | LayOut 2018 ✅ | Reverse iteration. |
| `#length` (alias `#size`) | Integer | LayOut 2018 ✅ | Entity count. |

### 3.9 Layout::Group
Doc: https://ruby.sketchup.com/Layout/Group.html

| Method signature | Returns | @version | Notes |
|---|---|---|---|
| `#initialize(entities)` | `Layout::Group` | LayOut 2018 ✅ | Creates a group from an array of entities. |
| `#entities` | `Layout::Entities` | LayOut 2018 ✅ | Child entities. |
| `#ungroup` | Boolean | LayOut 2018 ✅ | Removes children and deletes the group. |
| `#set_scale_factor(scale_factor, units_format, resize_behavior)` | Object | LayOut 2018 ✅ | Sets scale factor. |
| `#scale_factor` | `Float?` | LayOut 2018 ✅ | Scale factor. |
| `#remove_scale_factor(resize_behavior)` | Object | LayOut 2018 ✅ | Removes scale factor. |
| `#scale_units` / `#scale_units=(units_format)` | Integer / Object | LayOut 2018 ✅ | Scale units. |
| `#scale_precision` / `#scale_precision=(precision)` | Float / Object | LayOut 2018 ✅ | Scale precision. |
| `#clip_mask` / `#clip_mask=(clip_mask)` | Ellipse, Path, Rectangle or nil / Object | LayOut 2026.2 ❌ | Excluded: tagged after 2025. |

### 3.10 Layout::SketchUpModel
Doc: https://ruby.sketchup.com/Layout/SketchUpModel.html

Constructor: `initialize(path, bounds)` returns `Layout::SketchUpModel`, LayOut 2018 ✅. Creates a model from a `.skp` file and bounds.

| Method signature | Returns | @version | Notes |
|---|---|---|---|
| `#scenes` | `Array<String>` | LayOut 2018 ✅ | Scene names; first is the default. |
| `#current_scene` / `#current_scene=(index)` | Integer / Object | LayOut 2018 ✅ | Scene by index. |
| `#current_scene_modified?` | Boolean | LayOut 2018 ✅ | Whether the selected scene was changed. |
| `#render` | Object | LayOut 2018 ✅ | Renders at the document's quality, or Low if unattached. |
| `#render_mode` / `#render_mode=(render_mode)` | Integer / Object | LayOut 2018 ✅ | Setter raises ArgumentError if invalid. |
| `#render_needed?` | Boolean | LayOut 2018 ✅ | Whether a render is needed. |
| `#output_entities` | `Layout::Entity` | LayOut 2023.1 ✅ | Exported group, respecting output resolution and render-mode override. |
| `#scale` / `#scale=(scale)` | Float / Object | LayOut 2018 ✅ | Setter minimum 0.0000001; view must be orthographic. |
| `#view` / `#view=(view)` | Integer / Object | LayOut 2018 ✅ | Standard view; setter raises ArgumentError if invalid. |
| `#perspective?` / `#perspective=(perspective)` | Boolean / Object | LayOut 2018 ✅ | Perspective vs orthographic. |
| `#line_weight` / `#line_weight=(line_weight)` | Float / Object | LayOut 2018 ✅ | Setter minimum 0.01. |
| `#dash_scale` / `#dash_scale=(dash_scale)` | Float / Object | LayOut 2019 ✅ (getter) / LayOut 2018 ✅ (setter) | 0.0 means dashes scale with line weight. |
| `#preserve_scale_on_resize?` / `#preserve_scale_on_resize=(preserve_scale)` | Boolean / Object | LayOut 2018 ✅ | Scale kept on resize. |
| `#display_background?` / `#display_background=(display)` | Boolean / Object | LayOut 2018 ✅ | Background display. |
| `#model_to_paper_point(model_point)` | `Geom::Point2d` | LayOut 2018 ✅ | 3D model point to 2D paper point. |
| `#clip_mask` / `#clip_mask=(clip_mask)` | Ellipse, Path, Rectangle or nil / Object | LayOut 2018 ✅ | Clip mask. |
| `#entities` | `Layout::Entity` | LayOut 2018 ✅ | Exploded group representing the model. |
| `#camera_modified?`, `#effects_modified?`, `#layers_modified?`, `#style_modified?` | Boolean | LayOut 2020.1 ✅ | Change flags. |
| `#reset_camera`, `#reset_effects`, `#reset_layers`, `#reset_style` | Object | LayOut 2020.1 ✅ | Reset to scene settings. |
| `#render_mode` constants `RASTER_RENDER`, `HYBRID_RENDER`, `VECTOR_RENDER` | Integer constants | NOT VERIFIED | Page lists them without a version tag. Meaning of `NO_OVERRIDE` also `NOT VERIFIED`. |
| View constants `CUSTOM_VIEW`, `TOP_VIEW`, `TOP_RELATIVE_VIEW`, `BOTTOM_VIEW`, `BOTTOM_RELATIVE_VIEW`, `FRONT_VIEW`, `BACK_VIEW`, `LEFT_VIEW`, `RIGHT_VIEW`, `ISO_VIEW` | Integer constants | NOT VERIFIED | Listed without per-constant version tags. |

### 3.11 Layout::Label
Doc: https://ruby.sketchup.com/Layout/Label.html

Constructors (both tagged LayOut 2018 ✅): `initialize(text, leader_type, target_point, bounds)` and `initialize(text, leader_type, target_point, anchor_point, anchor_type)`, both returning `Layout::Label`.

| Method signature | Returns | @version | Notes |
|---|---|---|---|
| `#text` / `#text=(new_text)` | `Layout::FormattedText` / Object | LayOut 2018 ✅ | Label text. |
| `#leader_line` / `#leader_line=(leader_path)` | `Layout::Path` / Object | LayOut 2018 ✅ | Leader line. |
| `#leader_line_type` / `#leader_line_type=(leader_type)` | Integer / Object | LayOut 2018 ✅ | Leader type. |
| `#connection_type` / `#connection_type=(connection_type)` | Integer / Object | LayOut 2018 ✅ | Text connection type. |
| `#connect(connection_point)` | Object | LayOut 2018 ✅ | Connects to a `ConnectionPoint`. |
| `#disconnect` | Object | LayOut 2018 ✅ | Disconnects. |
| `#entities` / `#entities(page)` | `Layout::Entities` | LayOut 2018 ✅ | Exploded label; `page` resolves auto-text. |

### 3.12 Layout::FormattedText
Doc: https://ruby.sketchup.com/Layout/FormattedText.html

| Method signature | Returns | @version | Notes |
|---|---|---|---|
| `.new_from_file(path, bounds)` / `.new_from_file(path, anchor_point, anchor_type)` | `Layout::FormattedText` | LayOut 2018 ✅ | Creates from a text file. Summary shows `*args`; overloads from detail section. |
| `#initialize(text, bounds)` / `#initialize(text, anchor_point, anchor_type)` | `Layout::FormattedText` | LayOut 2018 ✅ | Constructor overloads. |
| `#plain_text` / `#plain_text=(plain_text)` | String / Object | LayOut 2018 ✅ | Plain text. |
| `#rtf` / `#rtf=(rtf_text)` | String / Object | LayOut 2018 ✅ | Raw RTF. |
| `#append_plain_text(plain_text, style)` | Object | LayOut 2018 ✅ | Appends styled text. |
| `#apply_style(style, index = 0, length = length_to_end_of_text)` | Object | LayOut 2018 ✅ | Styles a character range. |
| `#style(index = 0, length = 1)` | `Layout::Style` | LayOut 2018 ✅ | Style of a range. |
| `#display_text(page = nil)` | String | LayOut 2018 ✅ | Auto-text replaced using `page`. |
| `#grow_mode` / `#grow_mode=(grow_mode)` | Integer / Integer | LayOut 2018 ✅ | Sizing behaviour. |

### 3.13 Layout::LinearDimension
Doc: https://ruby.sketchup.com/Layout/LinearDimension.html

| Method signature | Returns | @version | Notes |
|---|---|---|---|
| `initialize(start_point, end_point, height)` | `Layout::LinearDimension` | LayOut 2018 ✅ | Disconnected dimension. |
| `initialize(start_point, end_point, height, alignment)` | `Layout::LinearDimension` | LayOut 2026.0 ❌ | Excluded: tagged after 2025. |
| `connect(start_connection, end_connection)` | Object | LayOut 2018 ✅ | Connects to ConnectionPoints. |
| `disconnect` | Object | LayOut 2018 ✅ | Disconnects without adjusting. |
| `start_connection_point` / `start_connection_point=(start_point)` | `Geom::Point2d` / Object | LayOut 2018 ✅ | Paper-space location. |
| `end_connection_point` / `end_connection_point=(end_point)` | `Geom::Point2d` / Object | LayOut 2018 ✅ | Paper-space location. |
| `start_extent_point` / `start_extent_point=(start_extent)` | `Geom::Point2d` / Object | LayOut 2018 ✅ | Start of dimension line. |
| `end_extent_point` / `end_extent_point=(end_extent)` | `Geom::Point2d` / Object | LayOut 2018 ✅ | End of dimension line. |
| `start_offset_point`, `end_offset_point` | `Geom::Point2d` | LayOut 2018 ✅ | Extension-line starts. |
| `start_offset_length=(offset_length)`, `end_offset_length=(offset_length)` | Object | LayOut 2018 ✅ | Offset lengths. |
| `scale` / `scale=(scale)` | Numeric / Object | LayOut 2018 ✅ | Dimension scale. |
| `auto_scale?` / `auto_scale=(uses_auto_scale)` | Boolean / Object | LayOut 2018 ✅ | Automatic scale. |
| `custom_text?` / `custom_text=(uses_custom_text)` | Boolean / Object | LayOut 2018 ✅ | Fixed custom text. |
| `text` / `text=(formatted_text)` | `Layout::FormattedText` / Object | LayOut 2018 ✅ | Dimension text. |
| `leader_line_type` / `leader_line_type=(type)` | Integer / Object | LayOut 2018 ✅ | Leader type. |
| `leader_line_visible?` | Boolean | LayOut 2026.0 ❌ | Excluded: tagged after 2025. |
| `entities` | `Layout::Entities` | LayOut 2018 ✅ | Exploded dimension. |

### 3.14 Layout::AngularDimension
Doc: https://ruby.sketchup.com/Layout/AngularDimension.html

| Method signature | Returns | @version | Notes |
|---|---|---|---|
| `#initialize(start_point, end_point, start_extent_point, end_extent_point, inner_angle)` | `Layout::AngularDimension` | LayOut 2018 ✅ | Disconnected angular dimension. |
| `#start_connection_point` / `#start_connection_point=(start_point)` | `Geom::Point2d` / Object | LayOut 2018 ✅ | First connection. |
| `#end_connection_point` / `#end_connection_point=(end_point)` | `Geom::Point2d` / Object | LayOut 2018 ✅ | Second connection. |
| `#start_extent_point` / `#end_extent_point` (and setters) | `Geom::Point2d` / Object | LayOut 2018 ✅ | Dimension-line ends. |
| `#arc_center_point` | `Geom::Point2d` | LayOut 2018 ✅ | Arc centre. |
| `#radius` / `#radius=(radius)` | Numeric / Object | LayOut 2018 ✅ | Arc-centre to dimension-line distance. |
| `#angle` | Numeric | LayOut 2018 ✅ | Angle in radians. |
| `#text` / `#text=(formatted_text)` | `Layout::FormattedText` / Object | LayOut 2018 ✅ | Text. |
| `#custom_text?` / `#custom_text=(uses_custom_text)` | Boolean / Object | LayOut 2018 ✅ | Custom text flag. |
| `#leader_line_type` / `#leader_line_type=(type)` | Integer / Object | LayOut 2018 ✅ | Leader type. |
| `#entities` | `Layout::Entities` | LayOut 2018 ✅ | Exploded dimension. |

Start/end offset methods also exist per the page (LayOut 2018 ✅); not all are copied above.

### 3.15 Layout::Table
Doc: https://ruby.sketchup.com/Layout/Table.html

| Method signature | Returns | @version | Notes |
|---|---|---|---|
| `initialize(bounds, rows, columns)` | `Layout::Table` | LayOut 2018 ✅ | Constructor. |
| `[](row_index, column_index)` | `Layout::TableCell` | LayOut 2018 ✅ | Cell access. |
| `dimensions` | `Array(Integer, Integer)` | LayOut 2018 ✅ | Row and column counts. |
| `get_row(index)` / `get_column(index)` | `Layout::TableRow` / `Layout::TableColumn` | LayOut 2018 ✅ | Row/column access. |
| `insert_row(index)` / `insert_column(index)` | Object | LayOut 2018 ✅ | Insert. |
| `remove_row(index)` / `remove_column(index)` | Object | LayOut 2018 ✅ | Remove. |
| `merge(start_row, start_column, end_row, end_column)` | Object | LayOut 2018 ✅ | Merge cell range. |
| `each { \|cell\| ... }` | Object | LayOut 2018 ✅ | Column-major iteration. Includes Enumerable. |
| `entities` | `Layout::Entities` | LayOut 2018 ✅ | Exploded table. |
| `size_to_fit` | `Layout::Table` | LayOut 2027.0 ❌ | Excluded: tagged after 2025. |

### 3.16 Layout::Rectangle
Doc: https://ruby.sketchup.com/Layout/Rectangle.html

| Method signature | Returns | @version | Notes |
|---|---|---|---|
| `#initialize(bounds)` | `Layout::Rectangle` | LayOut 2018 ✅ | Normal rectangle. |
| `#initialize(bounds, type)` | `Layout::Rectangle` | LayOut 2018 ✅ | Normal or lozenge. |
| `#initialize(bounds, type, radius)` | `Layout::Rectangle` | LayOut 2018 ✅ | Bulged or rounded. |
| `#type` / `#type=(type)` | Integer / Object | LayOut 2018 ✅ | Setter defaults radius to 0.25 for rounded/bulged if unset. |
| `#radius` / `#radius=(radius)` | `Float?` / Object | LayOut 2018 ✅ | Nil unless bulged or rounded. |

### 3.17 Layout::Path
Doc: https://ruby.sketchup.com/Layout/Path.html

| Method signature | Returns | @version | Notes |
|---|---|---|---|
| `#initialize(*args)` | `Layout::Path` | LayOut 2018 ✅ | Overloads: two points, four points (bezier), a Rectangle, or an Ellipse. Exact overload text `NOT VERIFIED` beyond these names. |
| `.new_arc(center_point, radius, start_angle, end_angle)` | `Layout::Path` | LayOut 2018 ✅ | Angles in radians. |
| `#append_point(point)` / `#append_point(control_point1, control_point2, point)` | `Layout::Path` | LayOut 2018 ✅ | Adds point(s). |
| `#close` / `#closed?` | Object / Boolean | LayOut 2018 ✅ | Close state. |
| `#points` | `Array<Geom::Point2d>` | LayOut 2018 ✅ | Points. |
| `#point_types` | `Array<Integer>` | LayOut 2018 ✅ | Type per point. |
| `#start_point`, `#end_point` | `Geom::Point2d` | LayOut 2018 ✅ | End points. |
| `#start_arrow`, `#end_arrow` | `Layout::Path?` | LayOut 2018 ✅ | Arrow as a new path. Calling form in examples is inconsistent with the summary. |
| `#arc` | `Array(Geom::Point2d, Float, Float, Float)?` | LayOut 2018 ✅ | Arc parameters or nil. |
| `#circle` | `Array(Geom::Point2d, Float)?` | LayOut 2018 ✅ | Circle parameters or nil. |
| `#parametric_length` | Float | LayOut 2018 ✅ | Curve length. |
| `#point_at(parametric_value)` | `Geom::Point2d` | LayOut 2018 ✅ | Point on curve. |
| `#tangent_at(parametric_value)` | `Geom::Vector2d` | LayOut 2018 ✅ | Tangent. |
| `#winding` | Integer | LayOut 2019 ✅ | Winding type. |

### 3.18 Layout::Image
Doc: https://ruby.sketchup.com/Layout/Image.html

| Method signature | Returns | @version | Notes |
|---|---|---|---|
| `initialize(path, bounds)` | `Layout::Image` | LayOut 2018 ✅ | Creates from a file path and bounds. |
| `#clip_mask` | Ellipse, Path, Rectangle or nil | LayOut 2018 ✅ | Clip mask. |
| `#clip_mask=(clip_mask)` | Object | LayOut 2018 ✅ | Setting to nil is supported from LayOut 2020.1 (per page note). |

### 3.19 Layout::Style
Doc: https://ruby.sketchup.com/Layout/Style.html

| Method signature | Returns | @version | Notes |
|---|---|---|---|
| `#initialize` | `Layout::Style` | LayOut 2018 ✅ | Creates a Style. |
| `.arrow_type_filled?(arrow_type)` | Boolean | LayOut 2018 ✅ | Class method. |
| `#fill_color` / `#fill_color=(fill_color)` | `Sketchup::Color?` / Object | LayOut 2018 ✅ | Solid fill. |
| `#solid_filled` / `#solid_filled=(filled)` | Boolean / Object | LayOut 2018 ✅ | Solid fill flag. |
| `#pattern_filled` / `#pattern_filled=(filled)` | Boolean / Object | LayOut 2018 ✅ | Pattern fill flag. |
| `#pattern_fill_path` / `#pattern_fill_path=(path)` | String / Object | LayOut 2018 ✅ | Pattern image path. |
| `#pattern_fill_scale`, `#pattern_fill_rotation`, `#pattern_fill_origin` (and setters) | Float / Geom::Point2d / Object | LayOut 2018 ✅ | Pattern fill settings. |
| `#stroked` / `#stroked=(stroked)` | Boolean / Object | LayOut 2018 ✅ | Stroke flag. |
| `#stroke_color` / `#stroke_color=(stroke_color)` | `Sketchup::Color?` / Object | LayOut 2018 ✅ | Stroke colour. |
| `#stroke_width` / `#stroke_width=(stroke_width)` | Float / Object | LayOut 2018 ✅ | Stroke width. |
| `#stroke_pattern`, `#stroke_pattern_scale` (and setters) | Integer / Float / Object | LayOut 2018 ✅ | Stroke pattern. |
| `#stroke_cap_style`, `#stroke_join_style` (and setters) | Integer / Object | LayOut 2018 ✅ | Cap and join. |
| `#font_family` / `#font_family=(font_family)` | String / Object | LayOut 2018 ✅ | Font name. |
| `#font_size` / `#font_size=(font_size)` | Float / Object | LayOut 2018 ✅ | Font size. |
| `#text_color` / `#text_color=(color)` | `Sketchup::Color?` / Object | LayOut 2018 ✅ | Text colour. |
| `#text_bold`, `#text_italic`, `#text_underline` (and setters) | Boolean / Integer / Object | LayOut 2018 ✅ | Emphasis. |
| `#text_strikethrough` / `#text_strikethrough=(strikethrough_type)` | Integer / Object | LayOut 2026.0 ❌ | Excluded: tagged after 2025. |
| `#text_alignment`, `#text_anchor`, `#text_elevation` (and setters) | Integer / Object | LayOut 2018 ✅ | Alignment, anchor, script. |
| `#start_arrow_type`, `#end_arrow_type` (and setters) | Integer / Object | LayOut 2018 ✅ | Arrow types. |
| `#start_arrow_size`, `#end_arrow_size` (and setters) | Float / Object | LayOut 2018 ✅ | Minimum 0.25. |
| `#dimension_units`, `#set_dimension_units(units, precision)` | Array / Object | LayOut 2018 ✅ | Dimension units. |
| `#suppress_dimension_units` (and setter) | Boolean / Object | LayOut 2018 ✅ | Units shown or hidden. |
| `#dimension_rotation_alignment`, `#dimension_vertical_alignment` (and setters) | Integer / Object | LayOut 2018 ✅ | Dimension text alignment. |
| `#get_sub_style(type)` / `#set_sub_style(type, sub_style)` | `Layout::Style` / Object | LayOut 2018 ✅ | Sub-entity styles. |

---

## 4. Open questions (runtime)

- Is the LayOut API loadable from the SketchUp Ruby console, and does `Layout::Document` resolve there? Needs runtime experiment (TASK-8).
- Is headless or batch use possible (no UI, no LayOut window)? Needs runtime experiment (TASK-8).
- Does LayOut need to be running, or does `Document.open` / `#save` work without it? Needs runtime experiment (TASK-8).
- Threading: can the API be called from a non-main thread? Needs runtime experiment (TASK-8).
- How do `Layout::SketchUpModel` references update when the source `.skp` changes on disk? Is a re-render or re-create required? Needs runtime experiment (TASK-8).
- File-lock behaviour: what happens when a `.layout` file is open in LayOut and `Document#save` or `Document.open` targets it? Needs runtime experiment (TASK-8).
- Undo and transaction behaviour for scripted edits. Needs runtime experiment (TASK-8).
- Exact behaviour of `#export` options hash beyond `:page_range` (names and defaults). Needs runtime experiment (TASK-8).

## 5. Not verified

- `Layout::Document#initialize` and `#initialize(template_path)`: exact text as the fetch summary reported it, not raw HTML. NOT VERIFIED.
- `Layout::Entity#delete_attribute(*args)` overloads: only the summary form was returned. NOT VERIFIED.
- `Layout::SketchUpModel` render-mode constants (`RASTER_RENDER`, `HYBRID_RENDER`, `VECTOR_RENDER`), the meaning of `NO_OVERRIDE`, and the view constants: no per-constant version tags. NOT VERIFIED.
- `Layout::Path#initialize` overload texts: only overload names were returned. NOT VERIFIED.
- `Layout::Path#start_arrow` / `#end_arrow` calling form: page examples and summary disagree. NOT VERIFIED.
- `Layout::Ellipse`, `Layout::Point`, `Layout::Rect`, `Layout::AutoTextDefinition`, `Layout::ConnectionPoint`, `Layout::Grid`, `Layout::PageInfo`, `Layout::Dictionary`, `Layout::TableCell`: not surveyed in detail. NOT VERIFIED.
- Layer and entity text-level behaviours (for example, `Layout::Entity#move_to_layer` bug details) are taken from the fetch summary only. NOT VERIFIED.
- Which SketchUp 2025 release ships which LayOut version: not stated on the pages. The "available in 2025" call is based only on `@version` tags.
- Whether a `LayOut 2025` tag would appear on any item: none seen in the pages fetched. NOT VERIFIED.
