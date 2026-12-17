@tool
extends EditorPlugin
## Everything here lives in the editor. The dock works with normal Godot resources.
const Contract = preload("res://src/runtime/contract.gd")
const TestScene = preload("res://addons/layl_workshop/playtest.gd")
const ROOT := "res://missions"
const ICON := {"Hint": "GuiVisibilityVisible", "Win": "StatusSuccess", "Loss": "StatusError"}
var _dock := EditorDock.new()
var _missions := OptionButton.new()
var _report := Label.new()
var _summary := Label.new()
var _conditions := FoldableContainer.new()
var _rules := VBoxContainer.new()
var _dialog := ConfirmationDialog.new()
var _id := LineEdit.new()
var _hint := Label.new()
var _current: Contract
var _edit: Button
var _open: Button
var _play: Button
var _copy: Button

func _enter_tree() -> void:
	_dock.title = "Missions"
	_dock.layout_key = "AlLaylMissions"
	_dock.default_slot = EditorDock.DOCK_SLOT_LEFT_BR
	_dock.icon_name = &"PackedScene"
	var scale := EditorInterface.get_editor_scale()
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_dock.add_child(scroll)
	var page := VBoxContainer.new()
	scroll.add_child(page)
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.add_theme_constant_override("separation", roundi(8 * scale))
	var row := HBoxContainer.new()
	page.add_child(row)
	_missions.fit_to_longest_item = false
	_missions.clip_text = true
	_missions.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_missions)
	_missions.item_selected.connect(_select)
	_button(row, "", "Reload", _refresh).tooltip_text = "Reload the mission list and check the rules"
	for label in [_summary, _report, _hint]:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_summary.modulate.a = 0.8
	page.add_child(_summary)
	_play = _button(page, "Playtest", "Play", _run)
	_play.custom_minimum_size.y = 34 * scale
	_play.tooltip_text = "Run the selected contract without changing the campaign"
	var accent := EditorInterface.get_editor_theme().get_color(&"accent_color", &"Editor")
	_play.add_theme_color_override("font_color", accent)
	var edit_row := HBoxContainer.new()
	page.add_child(edit_row)
	_edit = _button(edit_row, "Rules", "Edit", func(): EditorInterface.edit_resource(_current))
	_open = _button(edit_row, "Stage", "Node2D",
		func(): EditorInterface.open_scene_from_path(_current.stage.resource_path))
	_copy = _button(page, "Duplicate mission", "Duplicate", _prompt)
	_copy.tooltip_text = "Copy the rules and stage while keeping shared actors and props linked"
	page.add_child(HSeparator.new())
	page.add_child(_report)
	page.add_child(_conditions)
	_conditions.add_child(_rules)
	_conditions.folded = true
	_dock.add_child(_dialog)
	_dialog.title = "Duplicate mission and stage"
	_dialog.ok_button_text = "Create draft"
	_dialog.confirmed.connect(_duplicate_mission)
	var form := VBoxContainer.new()
	_dialog.add_child(form)
	_id.placeholder_text = "New mission ID, e.g. moon_gate"
	_id.text_changed.connect(_check_id)
	_dialog.register_text_enter(_id)
	form.add_child(_id)
	form.add_child(_hint)
	add_dock(_dock)
	EditorInterface.get_resource_filesystem().filesystem_changed.connect(_refresh, CONNECT_DEFERRED)
	EditorInterface.get_inspector().property_edited.connect(_on_property, CONNECT_DEFERRED)
	_refresh.call_deferred()

func _exit_tree() -> void:
	EditorInterface.get_resource_filesystem().filesystem_changed.disconnect(_refresh)
	EditorInterface.get_inspector().property_edited.disconnect(_on_property)
	remove_dock(_dock)
	_dock.queue_free()

func _button(parent: Control, caption: String, icon: StringName, handler: Callable) -> Button:
	var control := Button.new()
	control.text = caption
	control.icon = EditorInterface.get_editor_theme().get_icon(icon, &"EditorIcons")
	if not caption.is_empty():
		control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(control)
	control.pressed.connect(handler)
	return control

func _refresh(prefer := "") -> void:
	if prefer.is_empty():
		if EditorInterface.get_resource_filesystem().is_scanning():
			return
		prefer = EditorInterface.get_editor_settings().get_project_metadata("layl", "contract", "")
	_missions.clear()
	var index := 0
	for name in DirAccess.get_files_at(ROOT):
		if not name.ends_with(".tres"):
			continue
		var path := ROOT.path_join(name)
		var contract := load(path) as Contract
		if not contract:
			continue
		var i := _missions.item_count
		_missions.add_item(contract.title if contract.title else name)
		_missions.set_item_tooltip(i, path)
		_missions.set_item_metadata(i, contract)
		if path == prefer:
			index = i
	if _missions.item_count == 0:
		_missions.add_item("No missions")
	_missions.select(index)
	_select(index)

func _select(index: int) -> void:
	_current = _missions.get_item_metadata(index)
	if _current:
		var settings := EditorInterface.get_editor_settings()
		settings.set_project_metadata("layl", "contract", _current.resource_path)
	_validate()

func _on_property(_property: String) -> void:
	var inspected := EditorInterface.get_inspector().get_edited_object()
	if _current and (inspected == _current or inspected is Contract.Rule):
		_missions.set_item_text(_missions.selected, _current.title)
		_validate()

func _id_in_use(id: String) -> bool:
	for index in _missions.item_count:
		var item := _missions.get_item_metadata(index) as Contract
		if item and item != _current and item.id == id:
			return true
	return false

func _list_rules() -> void:
	for entry in _rules.get_children():
		entry.queue_free()
	_conditions.visible = _current != null
	if not _current:
		return
	_conditions.title = "Conditions   ·   %d" % (_current.endings.size() + _current.hints.size())
	for rule in _current.endings + _current.hints:
		if not rule:
			continue
		var mode := "Hint" if rule in _current.hints else ("Win" if rule.success else "Loss")
		var inspect := EditorInterface.edit_resource.bind(rule)
		var entry := _button(_rules, rule.title if rule.title else rule.id, ICON[mode], inspect)
		entry.flat = true
		entry.clip_text = true
		entry.alignment = HORIZONTAL_ALIGNMENT_LEFT
		entry.tooltip_text = "%s   ·   %s\nRequires %s" % [mode, rule.id, ", ".join(rule.requires)]
		if not rule.excludes.is_empty():
			entry.tooltip_text += "\nExcludes " + ", ".join(rule.excludes)

func _validate() -> bool:
	_list_rules()
	var issues := PackedStringArray()
	_summary.text = ""
	_edit.disabled = _current == null
	_open.disabled = not _current or not _current.stage or _current.stage.is_built_in()
	if _current:
		issues = _current.validate()
		if _id_in_use(_current.id):
			issues.append("Another mission uses the same ID.")
		if _current.stage and _open.disabled:
			issues.append("Save the stage as a separate scene.")
		_summary.text = "%s   ·   %d %s   ·   %s s" % [
			_current.id, _current.rounds, "shot" if _current.rounds == 1 else "shots",
			String.num(_current.deadline, 1)]
	else:
		issues.append("Add a contract resource to res://missions/.")
	_play.disabled = not issues.is_empty()
	_copy.disabled = _play.disabled
	if _play.disabled:
		_report.text = "• " + "\n• ".join(issues)
	else:
		_report.text = _current.objective
	_report.add_theme_color_override("font_color", EditorInterface.get_editor_theme().get_color(
		&"warning_color" if _play.disabled else &"font_color", &"Editor"))
	return not _play.disabled

func _run() -> void:
	if not _validate():
		return
	var file := FileAccess.open(TestScene.PICK, FileAccess.WRITE)
	if not file:
		_report.text = "Could not write the editor preview selection."
		return
	file.store_string(_current.resource_path)
	file.close()
	EditorInterface.play_custom_scene("res://addons/layl_workshop/playtest.tscn")

func _prompt() -> void:
	_id.clear()
	_check_id("")
	_dialog.popup_centered(Vector2i(390, 140) * EditorInterface.get_editor_scale())
	_id.grab_focus()

func _check_id(id: String) -> bool:
	var path := ROOT.path_join(id)
	var message := ""
	var valid := id.is_valid_identifier() and id.is_valid_filename() and id == id.to_lower()
	if not valid or id.begins_with("_"):
		message = "Use lowercase letters, underscores and digits. Start with a letter."
	elif (not _current or id == _current.id or _id_in_use(id)
			or FileAccess.file_exists(path + ".tres") or DirAccess.dir_exists_absolute(path)):
		message = "That name is already in use."
	_hint.text = message if message else "Create %s.tres and %s/stage.tscn." % [path, id]
	_dialog.get_ok_button().disabled = not message.is_empty()
	return message.is_empty()

func _duplicate_mission() -> void:
	if not _validate() or not _check_id(_id.text):
		return
	var base := ROOT.path_join(_id.text)
	var draft := _current.duplicate_deep(Resource.DEEP_DUPLICATE_INTERNAL) as Contract
	draft.id = _id.text
	draft.title = draft.id.capitalize()
	# Only local nodes and internal resources are copied. External actor and
	# prop scenes remain linked, as in the source stage.
	draft.stage = _current.stage.duplicate_deep(Resource.DEEP_DUPLICATE_INTERNAL) as PackedScene
	var stage_path := base.path_join("stage.tscn")
	var error := DirAccess.make_dir_absolute(base)
	if error == OK:
		error = ResourceSaver.save(draft.stage, stage_path)
		if error == OK:
			# Reload as an external scene so it cannot be embedded into the draft.
			draft.stage = load(stage_path)
			error = ResourceSaver.save(draft, base + ".tres") if draft.stage else ERR_FILE_CORRUPT
		if error != OK:
			DirAccess.remove_absolute(stage_path)
			DirAccess.remove_absolute(base)
	if error != OK:
		_report.text = "Could not create the draft. " + error_string(error)
		return
	EditorInterface.get_resource_filesystem().scan()
	_refresh(base + ".tres")
	EditorInterface.edit_resource(_current)
