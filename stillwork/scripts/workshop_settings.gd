extends Control

signal closed

var _panel: PanelContainer
var _heading: Label
var _close_button: Button
var _body: VBoxContainer
var _scroll: ScrollContainer
var _choices: Array[Dictionary] = []
var _switches: Dictionary = {}
var _volumes: Dictionary = {}
var _focus_items: Array[Control] = []
var _resetting := false
var _last_structure := ""
var _pending_focus := ""
var _active := false
var _dragging_volume := ""

func open() -> void:
	if _active:
		return
	_active = true
	name = "WorkshopSettings"
	z_index = 20
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(0.025, 0.035, 0.065, 0.78)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel = PanelContainer.new()
	center.add_child(_panel)
	resized.connect(_resize_panel)
	Workshop.options_changed.connect(_on_options_changed)
	_rebuild()
	_resize_panel()
	WorkshopAudio.play_cue("open")

func _resize_panel() -> void:
	if not is_instance_valid(_panel):
		return
	_panel.custom_minimum_size = Vector2(minf(530.0, maxf(1.0, size.x - 22.0)), minf(650.0, maxf(1.0, size.y - 28.0)))

func _fa() -> bool:
	return Workshop.options.get("language", "en") == "fa"

func _t(en: String, fa: String) -> String:
	return fa if _fa() else en

func _day() -> bool:
	return Workshop.options.get("theme", "night") == "day"

func _col(night: String, day: String) -> Color:
	return Color.from_string(day if _day() else night, Color.WHITE)

func _box(fill: Color, line: Color, radius: int = 9, inset: int = 0) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = line
	box.set_border_width_all(1)
	box.set_corner_radius_all(radius)
	box.content_margin_left = inset
	box.content_margin_right = inset
	box.content_margin_top = inset
	box.content_margin_bottom = inset
	return box

func _label(value: String, points: int, muted: bool = false) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", points)
	label.add_theme_color_override("font_color", _col("b8bfce", "535e61") if muted else _col("f7ead7", "302d32"))
	return label

func _button(value: String, style: String = "plain") -> Button:
	var button := Button.new()
	button.text = value
	button.custom_minimum_size = Vector2(0, 40)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", 15)
	_style_button(button, style)
	_focus_items.append(button)
	return button

func _style_button(button: Button, kind: String) -> void:
	var fill := _col("273044", "eee4d5")
	var line := _col("596078", "af9f91")
	var ink := _col("f7ead7", "302d32")
	if kind == "selected":
		fill = _col("a3d3bd", "26594f")
		line = fill
		ink = _col("152824", "fff5e8")
	elif kind == "danger":
		fill = _col("452f38", "f6dfd3")
		line = _col("ad746b", "af786a")
		ink = _col("ffcfb8", "6f3027")
	var focus := _box(Color(0, 0, 0, 0), _col("fed393", "a2542c"), 8)
	focus.set_border_width_all(2)
	button.add_theme_stylebox_override("normal", _box(fill, line, 8, 6))
	button.add_theme_stylebox_override("hover", _box(fill.lightened(0.085), line.lightened(0.18), 8, 6))
	button.add_theme_stylebox_override("pressed", _box(fill.darkened(0.09), line, 8, 6))
	button.add_theme_stylebox_override("focus", focus)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(state, ink)

func _rebuild() -> void:
	var old_scroll := 0
	if is_instance_valid(_scroll) and not _resetting:
		old_scroll = _scroll.scroll_vertical
	for old in _panel.get_children():
		_panel.remove_child(old)
		old.queue_free()
	_choices.clear()
	_switches.clear()
	_volumes.clear()
	_focus_items.clear()
	_panel.layout_direction = Control.LAYOUT_DIRECTION_RTL if _fa() else Control.LAYOUT_DIRECTION_LTR
	_last_structure = str(Workshop.options.get("language", "en")) + "/" + str(Workshop.options.get("theme", "night"))
	var shell := _box(_col("1c2334", "fcf4e8"), _col("8c7665", "bb9678"), 16, 16)
	shell.shadow_color = Color(0, 0, 0, 0.28)
	shell.shadow_size = 6
	_panel.add_theme_stylebox_override("panel", shell)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 12)
	_panel.add_child(layout)
	var head := HBoxContainer.new()
	layout.add_child(head)
	_heading = _label(_t("Settings", "تنظیمات"), 25)
	_heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_heading)
	_close_button = _button(_t("Done", "بستن"))
	_close_button.custom_minimum_size.x = 68
	_close_button.name = "Done"
	_close_button.pressed.connect(_close)
	head.add_child(_close_button)
	var divider := ColorRect.new()
	divider.color = _col("485064", "cdbba8")
	divider.custom_minimum_size.y = 1
	layout.add_child(divider)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	layout.add_child(_scroll)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 9)
	_scroll.add_child(_body)
	if _resetting:
		_build_confirmation()
	else:
		_build_settings()
	_sync_values()
	_set_focus_cycle()
	if old_scroll > 0:
		_scroll.set_deferred("scroll_vertical", old_scroll)
	var first_focus: Control = _close_button
	for item in _focus_items:
		if item.name == _pending_focus:
			first_focus = item
	_pending_focus = ""
	_focus_if_current.call_deferred(weakref(first_focus))

func _focus_if_current(target: WeakRef) -> void:
	var item := target.get_ref() as Control
	if _active and item != null and item.is_inside_tree() and item.is_visible_in_tree():
		item.grab_focus()

func _build_settings() -> void:
	_choice_row(_t("Language", "زبان"), "language", "en", "English", "fa", "فارسی")
	_choice_row(_t("Lighting", "نور کارگاه"), "theme", "night", _t("Night", "شب"), "day", _t("Day", "روز"))
	_switch_row(_t("Music", "موسیقی"), "music_enabled")
	_volume_row(_t("Music volume", "بلندی موسیقی"), "music_volume")
	_switch_row(_t("Sound effects", "جلوه‌های صوتی"), "sfx_enabled")
	_volume_row(_t("Effects volume", "بلندی جلوه‌ها"), "sfx_volume")
	_switch_row(_t("Haptics", "لرزش"), "vibration")
	_switch_row(_t("Reduce motion", "کاهش حرکت"), "reduce_motion")
	var space := Control.new()
	space.custom_minimum_size.y = 4
	_body.add_child(space)
	var erase := _button(_t("Erase progress…", "پاک کردن پیشرفت…"), "danger")
	erase.name = "EraseProgress"
	erase.pressed.connect(_show_confirmation)
	_body.add_child(erase)

func _row(caption: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.custom_minimum_size.y = 42
	_body.add_child(row)
	var label := _label(caption, 16)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	return row

func _choice_row(caption: String, key: String, first, first_text: String, second, second_text: String) -> void:
	var row := _row(caption)
	_add_choice(row, key, first, first_text)
	_add_choice(row, key, second, second_text)

func _add_choice(row: HBoxContainer, key: String, value, caption: String) -> void:
	var button := _button(caption)
	button.custom_minimum_size.x = 68
	button.name = key + "_" + str(value)
	row.add_child(button)
	_choices.append({"key": key, "value": value, "button": button})
	button.pressed.connect(_choose.bind(key, value, str(button.name)))

func _choose(key: String, value, source: String) -> void:
	if Workshop.options.get(key) == value:
		return
	_pending_focus = source
	Workshop.set_option(key, value)

func _switch_row(title: String, key: String) -> void:
	var row := _row(title)
	var button := _button("")
	button.name = key
	button.custom_minimum_size.x = 84
	row.add_child(button)
	_switches[key] = button
	button.pressed.connect(_toggle.bind(key))

func _toggle(key: String) -> void:
	var setting := not bool(Workshop.options.get(key, false))
	Workshop.set_option(key, setting)
	if key == "sfx_enabled" and setting:
		WorkshopAudio.play_cue("open")
	elif key == "vibration" and setting and OS.has_feature("mobile"):
		Input.vibrate_handheld(24)

func _volume_row(title: String, key: String) -> void:
	var row := _row(title)
	var slider := HSlider.new()
	slider.name = key
	slider.custom_minimum_size = Vector2(86, 36)
	slider.focus_mode = Control.FOCUS_ALL
	slider.max_value = 1.0
	slider.step = 0.01
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	row.add_child(slider)
	var percent := _label("", 13, true)
	percent.custom_minimum_size.x = 48
	percent.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(percent)
	_focus_items.append(slider)
	_volumes[key] = {"slider": slider, "percent": percent}
	slider.drag_started.connect(_begin_volume_drag.bind(key))
	slider.value_changed.connect(_set_volume.bind(key))
	slider.drag_ended.connect(_end_volume_drag.bind(key))

func _begin_volume_drag(key: String) -> void:
	_dragging_volume = key

func _set_volume(value: float, key: String) -> void:
	if _dragging_volume == key:
		_show_percent(_volumes[key]["percent"], value)
	else:
		Workshop.set_option(key, value)

func _end_volume_drag(changed: bool, key: String) -> void:
	_dragging_volume = ""
	if not changed:
		return
	var slider: HSlider = _volumes[key]["slider"]
	Workshop.set_option(key, slider.value)
	if key == "sfx_volume":
		WorkshopAudio.play_cue("open")

func _show_percent(label: Label, value: float) -> void:
	var digits := str(roundi(value * 100.0))
	if _fa():
		for i in range(10):
			digits = digits.replace(str(i), "۰۱۲۳۴۵۶۷۸۹"[i])
	label.text = digits + ("٪" if _fa() else "%")

func _sync_values() -> void:
	for choice in _choices:
		_style_button(choice["button"], "selected" if Workshop.options.get(choice["key"]) == choice["value"] else "plain")
	for key in _switches:
		var enabled := bool(Workshop.options.get(key, false))
		var button: Button = _switches[key]
		button.text = _t("On", "روشن") if enabled else _t("Off", "خاموش")
		_style_button(button, "selected" if enabled else "plain")
	for key in _volumes:
		var value := float(Workshop.options.get(key, 0.5))
		var slider: HSlider = _volumes[key]["slider"]
		var percent: Label = _volumes[key]["percent"]
		slider.set_value_no_signal(value)
		_show_percent(percent, value)

func _on_options_changed() -> void:
	var structure := str(Workshop.options.get("language", "en")) + "/" + str(Workshop.options.get("theme", "night"))
	if structure != _last_structure:
		_rebuild()
	else:
		_sync_values()

func _show_confirmation() -> void:
	_resetting = true
	_pending_focus = "KeepProgress"
	_rebuild()

func _build_confirmation() -> void:
	_heading.text = _t("Erase progress?", "پیشرفت پاک شود؟")
	var warning := _label(_t(
		"This permanently clears your coins, stations, stars and records. Your settings are kept.",
		"سکه‌ها، ایستگاه‌ها، ستاره‌ها و آمار بازی برای همیشه پاک می‌شوند. تنظیماتت حفظ می‌شود."
	), 17)
	warning.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.add_child(warning)
	var keep := _button(_t("Keep my progress", "حفظ پیشرفت"), "selected")
	keep.name = "KeepProgress"
	keep.pressed.connect(_cancel_confirmation)
	_body.add_child(keep)
	var erase := _button(_t("Erase all progress", "پاک کردن همهٔ پیشرفت"), "danger")
	erase.pressed.connect(_erase)
	_body.add_child(erase)

func _cancel_confirmation() -> void:
	_resetting = false
	_pending_focus = "EraseProgress"
	_rebuild()

func _erase() -> void:
	if not _resetting:
		return
	Workshop.reset_progress()
	_close()

func _set_focus_cycle() -> void:
	var total := _focus_items.size()
	for i in range(total):
		var item := _focus_items[i]
		var previous := _focus_items[posmod(i - 1, total)]
		var following := _focus_items[(i + 1) % total]
		item.focus_previous = item.get_path_to(previous)
		item.focus_next = item.get_path_to(following)
		item.focus_neighbor_top = item.focus_previous
		item.focus_neighbor_bottom = item.focus_next
		if not item is Slider:
			item.focus_neighbor_left = item.focus_previous
			item.focus_neighbor_right = item.focus_next

func _input(event: InputEvent) -> void:
	if _active and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if _resetting:
			_cancel_confirmation()
		else:
			_close()

func _close() -> void:
	if not _active:
		return
	_active = false
	hide()
	WorkshopAudio.play_cue("close")
	closed.emit()
	queue_free()
