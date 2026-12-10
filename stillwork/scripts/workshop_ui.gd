extends Control
## The menu, workbench, shop and rewards all share a single simulation.

const WorkshopArt = preload("res://scripts/workshop_art.gd")
const SettingsSheet = preload("res://scripts/workshop_settings.gd")

const NIGHT = {
	"back": "#171b2b", "paper": "#21273b", "raised": "#2a3248", "edge": "#414b61",
	"ink": "#fff0d9", "soft": "#c1c6ce", "accent": "#f1b384", "dark": "#31241e",
	"mint": "#a4dace", "muted": "#3b4356", "line": "#596178"
}
const DAY = {
	"back": "#eee5d8", "paper": "#fff7e9", "raised": "#e5dccc", "edge": "#b8ad9c",
	"ink": "#302d32", "soft": "#535765", "accent": "#964a30", "dark": "#fff8eb",
	"mint": "#235e57", "muted": "#e2d7c6", "line": "#8b7c6c"
}
const STATIONS = [
	["Hand tools", "ابزار دستی"], ["Spinning wheel", "چرخ نخ‌ریسی"],
	["Candle bench", "میز شمع‌سازی"], ["Tea blender", "دستگاه ترکیب چای"],
	["Toy workshop", "کارگاه اسباب‌بازی"], ["Clockmaker", "ساعت‌سازی"]
]
const GLYPHS = ["tools", "wheel", "candle", "tea", "toy", "clock"]

var screen := "menu"
var section := "factory"
var quantity := 1
var frame: Control
var settings_sheet: SettingsSheet
var confirmation: ConfirmationDialog
var viewport_size := Vector2.ZERO
var scroll: ScrollContainer
var scroll_positions := {"factory": 0, "rewards": 0}
var work_art: WorkshopArt
var coin_readout: Label
var star_readout: Label
var rate_readout: Label
var craft_value: Label
var menu_start: Button
var toast_label: Label
var toast_until := 0
var shop_rows: Dictionary = {}
var mode_buttons: Dictionary = {}
var reward_widgets: Dictionary = {}
var time_sync := 0.0
var offline_notified := false
var build_revision := 0
var display_face := SystemFont.new()
var applied_language := ""
var applied_theme := ""


class Glyph extends Control:
	var symbol := "wheel"
	var tint := Color.WHITE

	func _draw() -> void:
		var unit := minf(size.x, size.y) / 32.0
		draw_set_transform((size - Vector2(32, 32) * unit) * 0.5, 0, Vector2.ONE * unit)
		match symbol:
			"tools":
				stroke([Vector2(6, 24), Vector2(19, 11), Vector2(16, 8), Vector2(20, 5), Vector2(27, 12), Vector2(24, 15), Vector2(21, 12), Vector2(8, 26), Vector2(6, 24)])
			"wheel":
				draw_arc(Vector2(15, 14), 8, 0, TAU, 32, tint, 1.7, true)
				for k in range(6):
					var ray := Vector2.from_angle(k * TAU / 6.0)
					draw_line(Vector2(15,14) + ray * 2, Vector2(15,14) + ray * 7, tint, 1.3, true)
				stroke([Vector2(7,26), Vector2(15,14), Vector2(23,26)])
				stroke([Vector2(5,26), Vector2(26,26)])
			"candle":
				draw_rect(Rect2(10,15,12,11), tint, false, 1.7)
				stroke([Vector2(6,27), Vector2(26,27)])
				stroke([Vector2(16,13), Vector2(13,10), Vector2(17,4), Vector2(19,9), Vector2(16,13)])
			"tea":
				stroke([Vector2(6,14), Vector2(23,14), Vector2(21,23), Vector2(18,25), Vector2(11,25), Vector2(8,23), Vector2(6,14)])
				stroke([Vector2(23,15), Vector2(27,15), Vector2(27,19), Vector2(22,21)])
				stroke([Vector2(12,11), Vector2(11,8), Vector2(13,5)])
				stroke([Vector2(18,11), Vector2(17,8), Vector2(19,5)])
			"toy":
				stroke([Vector2(5,21), Vector2(7,16), Vector2(13,16), Vector2(15,10), Vector2(24,10), Vector2(25,21), Vector2(5,21)])
				for x in [10, 22]:
					draw_arc(Vector2(x,24), 2.3, 0, TAU, 16, tint, 1.6, true)
				stroke([Vector2(13,9), Vector2(25,9)])
			"clock":
				draw_arc(Vector2(16,17), 9, 0, TAU, 36, tint, 1.7, true)
				stroke([Vector2(16,10), Vector2(16,17), Vector2(21,19)])
				stroke([Vector2(13,5), Vector2(19,5)])
			"gift":
				draw_rect(Rect2(6,13,20,5), tint, false, 1.6)
				draw_rect(Rect2(8,18,16,9), tint, false, 1.6)
				stroke([Vector2(16,26), Vector2(16,13), Vector2(10,11), Vector2(9,7), Vector2(13,7), Vector2(16,13), Vector2(20,7), Vector2(24,7), Vector2(23,11), Vector2(16,13)])
			"boost":
				stroke([Vector2(17,4), Vector2(8,18), Vector2(15,18), Vector2(13,28), Vector2(25,12), Vector2(18,12), Vector2(20,4)])
			_:
				stroke([Vector2(16,3), Vector2(19,12), Vector2(28,16), Vector2(19,19), Vector2(16,29), Vector2(13,19), Vector2(4,16), Vector2(13,12), Vector2(16,3)])

	func stroke(points: PackedVector2Array) -> void:
		draw_polyline(points, tint, 1.7, true)


func _ready() -> void:
	var base_theme := Theme.new()
	base_theme.default_font = preload("res://assets/fonts/DejaVuSans.ttf")
	theme = base_theme
	display_face.font_names = PackedStringArray(["Georgia", "Noto Serif", "DejaVu Serif", "Times New Roman"])
	Workshop.changed.connect(_refresh)
	Workshop.options_changed.connect(_options_changed)
	_options_changed()
	set_process(true)


func _options_changed() -> void:
	var language := str(Workshop.options.get("language", "en"))
	var appearance := str(Workshop.options.get("theme", "night"))
	if is_instance_valid(work_art):
		work_art.set_motion(not Workshop.options.get("reduce_motion", false))
	if language == applied_language and appearance == applied_theme:
		return
	applied_language = language
	applied_theme = appearance
	_rebuild()


func _process(delta: float) -> void:
	var next_size := get_viewport_rect().size
	if next_size != viewport_size:
		_rebuild()
	time_sync += delta
	if time_sync >= 0.35:
		time_sync = 0
		_refresh()
	if is_instance_valid(toast_label) and toast_label.visible and Time.get_ticks_msec() >= toast_until:
		toast_label.hide()


func _fa() -> bool:
	return applied_language == "fa"


func _t(en: String, fa: String) -> String:
	return fa if _fa() else en


func _c(key: String) -> Color:
	return Color((DAY if applied_theme == "day" else NIGHT)[key])


func _digits(value: String) -> String:
	if not _fa():
		return value
	var result := value.replace(".", "٫")
	var digits := "۰۱۲۳۴۵۶۷۸۹"
	for index in range(10):
		result = result.replace(str(index), digits[index])
	return result


func _number(value: float) -> String:
	var suffix_en := ["", "k", "m", "b", "t"]
	var suffix_fa := ["", "هزار", "میلیون", "میلیارد", "تریلیون"]
	var group := 0
	var scaled := value
	while absf(scaled) >= 1000 and group < suffix_en.size() - 1:
		scaled /= 1000
		group += 1
	if scaled >= 1000:
		return _digits(String.num_scientific(value))
	var s := String.num(scaled, 1)
	if s.ends_with(".0"):
		s = s.trim_suffix(".0")
	if group == 0:
		return _digits(s)
	return _digits(s) + ((" " + str(suffix_fa[group])) if _fa() else str(suffix_en[group]))


func _duration(value: float) -> String:
	var seconds := maxi(0, ceili(value))
	var hours := floori(seconds / 3600.0)
	var minutes := floori(seconds / 60.0) % 60
	if hours > 0:
		return _digits("%d:%02d:%02d" % [hours, minutes, seconds % 60])
	return _digits("%d:%02d" % [minutes, seconds % 60])


func _star_count(count: int) -> String:
	return (_t("%s star", "%s ستاره") if count == 1 else _t("%s stars", "%s ستاره")) % _number(count)


func _style(fill: Color, edge: Color, radius: int, px := 1) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = fill
	st.border_color = edge
	st.set_border_width_all(px)
	st.set_corner_radius_all(radius)
	return st


func _pad(parent: Control, side: int, vertical: int = -1) -> MarginContainer:
	var margin := MarginContainer.new()
	var y := side if vertical < 0 else vertical
	for pair in [["left", side], ["right", side], ["top", y], ["bottom", y]]:
		margin.add_theme_constant_override("margin_" + str(pair[0]), int(pair[1]))
	parent.add_child(margin)
	return margin


func _v(parent: Control, gap := 8) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", gap)
	parent.add_child(column)
	return column


func _h(parent: Control, gap := 8) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", gap)
	parent.add_child(row)
	return row


func _label(parent: Control, words: String, font_size: int, tone := "ink", wrap := false) -> Label:
	var label := Label.new()
	label.text = words
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", _c(tone))
	if wrap:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label


func _title(parent: Control, words: String, font_size: int) -> Label:
	var label := _label(parent, words, font_size)
	if not _fa():
		label.add_theme_font_override("font", display_face)
	return label


func _icon(parent: Control, symbol: String, px: int, tone := "accent") -> Control:
	var glyph := Glyph.new()
	glyph.symbol = symbol
	glyph.tint = _c(tone)
	glyph.custom_minimum_size = Vector2(px, px)
	glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(glyph)
	return glyph


func _skin_button(button: Button, kind: String) -> void:
	var accent := kind == "accent"
	var flat := kind == "flat"
	var fill := _c("accent") if accent else (_c("back") if flat else _c("raised"))
	var edge := fill if accent or flat else _c("edge")
	var ink := _c("dark") if accent else _c("ink")
	for spec in [
		["normal", fill, edge], ["hover", fill.lerp(_c("ink"), 0.12), _c("accent")],
		["pressed", fill.lerp(_c("ink"), 0.17), _c("accent")],
		["disabled", _c("muted"), _c("edge")]
	]:
		var box := _style(spec[1], spec[2], 9)
		box.content_margin_left = 12
		box.content_margin_right = 12
		box.content_margin_top = 4
		box.content_margin_bottom = 4
		button.add_theme_stylebox_override(spec[0], box)
	var focus := _style(Color.TRANSPARENT, _c("mint"), 9, 2)
	focus.draw_center = false
	button.add_theme_stylebox_override("focus", focus)
	for suffix in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(suffix, ink)
	button.add_theme_color_override("font_disabled_color", _c("soft"))
	button.add_theme_font_size_override("font_size", 15)


func _button(parent: Control, title: String, callback: Callable, kind := "quiet", min_height := 42) -> Button:
	var button := Button.new()
	button.text = title
	button.custom_minimum_size.y = min_height
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_skin_button(button, kind)
	button.pressed.connect(callback)
	parent.add_child(button)
	return button


func _panel(parent: Control, fill := "paper", radius := 12) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _style(_c(fill), _c("edge"), radius))
	parent.add_child(panel)
	return panel


func _wide() -> bool:
	return viewport_size.x >= 760 and viewport_size.x > viewport_size.y * 1.08


func _rebuild() -> void:
	if not is_inside_tree():
		return
	if is_instance_valid(scroll):
		scroll_positions[section] = scroll.scroll_vertical
	build_revision += 1
	var revision := build_revision
	viewport_size = get_viewport_rect().size
	if is_instance_valid(frame):
		remove_child(frame)
		frame.queue_free()
	scroll = null
	work_art = null
	coin_readout = null
	star_readout = null
	rate_readout = null
	craft_value = null
	menu_start = null
	shop_rows.clear()
	reward_widgets.clear()
	mode_buttons.clear()
	frame = Control.new()
	add_child(frame)
	move_child(frame, 0)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.layout_direction = Control.LAYOUT_DIRECTION_RTL if _fa() else Control.LAYOUT_DIRECTION_LTR
	var backdrop := ColorRect.new()
	backdrop.color = _c("back")
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shell := MarginContainer.new()
	frame.add_child(shell)
	shell.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var gutter := maxi(16, ceili((viewport_size.x - (1080 if _wide() else 650)) / 2))
	var small := viewport_size.y < 560
	for pair in [["left", gutter], ["right", gutter], ["top", 9 if small else 17], ["bottom", 10 if small else 16]]:
		shell.add_theme_constant_override("margin_" + str(pair[0]), int(pair[1]))
	var main := _v(shell, 8 if small else 12)
	if screen == "menu":
		_menu(main)
	else:
		_game(main)
	toast_label = _label(frame, "", 15)
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toast_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	toast_label.anchor_left = 0.05
	toast_label.anchor_right = 0.95
	toast_label.offset_left = 0
	toast_label.offset_right = 0
	toast_label.offset_top = -107
	toast_label.offset_bottom = -61
	var toast_box := _style(_c("raised"), _c("mint"), 9)
	toast_label.add_theme_stylebox_override("normal", toast_box)
	toast_label.hide()
	_refresh()
	if is_instance_valid(scroll):
		_restore_scroll.call_deferred(revision, int(scroll_positions[section]))


func _restore_scroll(revision: int, position_y: int) -> void:
	if build_revision == revision and is_instance_valid(scroll):
		scroll.scroll_vertical = position_y


func _new_scroll(parent: Control) -> ScrollContainer:
	var scroller := ScrollContainer.new()
	scroller.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroller.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroller.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroller.follow_focus = true
	parent.add_child(scroller)
	return scroller


func _menu(parent: Control) -> void:
	var area := _new_scroll(parent)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	area.add_child(center)
	var body: BoxContainer
	if _wide():
		body = _h(center, 26)
	else:
		body = _v(center, 20)
	var content_width := minf(1030 if _wide() else 580, viewport_size.x - 42)
	body.custom_minimum_size.x = content_width
	var copy := _v(body, 10)
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title(copy, _t("Stillwork", "کارگاه آرام"), 62 if viewport_size.x >= 420 else 49)
	_label(copy, _t("Start with a spinning wheel. Build a workshop that keeps working while you are away.", "از یک چرخ نخ‌ریسی شروع کن. کارگاهی بساز که وقتی نیستی هم به کارش ادامه بدهد."), 18, "soft", true)
	var illustration := _panel(body)
	illustration.clip_contents = true
	if _wide():
		illustration.custom_minimum_size.x = content_width * 0.52
		illustration.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_create_art(illustration, clampf(content_width * (0.23 if _wide() else 0.51), 158, 290))
	var actions := copy if _wide() else body
	menu_start = _button(actions, "", _start_game, "accent", 52)
	menu_start.add_theme_font_size_override("font_size", 18)
	_button(actions, _t("Settings", "تنظیمات"), _open_settings, "quiet", 46)


func _create_art(parent: Control, min_height: float) -> void:
	work_art = WorkshopArt.new()
	work_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	work_art.custom_minimum_size.y = min_height
	work_art.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(work_art)
	work_art.set_day(applied_theme == "day")
	work_art.set_levels(Workshop.levels)
	work_art.set_motion(not Workshop.options.get("reduce_motion", false))


func _start_game() -> void:
	WorkshopAudio.play_cue("open")
	screen = "game"
	_rebuild()
	if not offline_notified and Workshop.offline_earned >= 1:
		_notify(_t("The workshop earned %s coins while you were away.", "کارگاه در نبودت %s سکه به دست آورد.") % _number(Workshop.offline_earned))
		offline_notified = true


func _to_menu() -> void:
	WorkshopAudio.play_cue("close")
	screen = "menu"
	Workshop.save_game()
	_rebuild()


func _open_settings() -> void:
	if is_instance_valid(settings_sheet):
		return
	var prior_focus := get_viewport().gui_get_focus_owner()
	settings_sheet = SettingsSheet.new()
	add_child(settings_sheet)
	settings_sheet.closed.connect(func():
		settings_sheet = null
		if is_instance_valid(prior_focus) and prior_focus.is_inside_tree():
			prior_focus.grab_focus()
	)
	settings_sheet.open()


func _game(parent: VBoxContainer) -> void:
	var head := _h(parent, 8)
	_icon(head, "brand", 25)
	var mark := _title(head, _t("Stillwork", "کارگاه آرام"), 24)
	mark.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_button(head, _t("Menu", "منو"), _to_menu, "flat", 40)
	_button(head, _t("Settings", "تنظیمات"), _open_settings, "quiet", 40)
	if _wide():
		var split := _h(parent, 20)
		split.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var left_scroll := _new_scroll(split)
		left_scroll.size_flags_horizontal = Control.SIZE_FILL
		left_scroll.custom_minimum_size.x = clampf(viewport_size.x * 0.41, 285, 430)
		var left := _v(left_scroll, 13)
		left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_wallet(left)
		_workbench(left, clampf(viewport_size.y * 0.37, 145, 240))
		var right := _v(split, 12)
		right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_section_nav(right)
		_scrolling_content(right)
	else:
		_wallet(parent)
		if section == "factory":
			_workbench(parent, clampf(viewport_size.y * 0.17, 64, 166))
		_scrolling_content(parent)
		_section_nav(parent)


func _wallet(parent: Control) -> void:
	var row := _h(parent)
	var balance := _v(row, 0)
	balance.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	coin_readout = _title(balance, "", 34)
	rate_readout = _label(balance, "", 15, "mint")
	var stars := _h(row, 3)
	stars.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_icon(stars, "star", 21)
	star_readout = _label(stars, "", 15, "accent")


func _workbench(parent: Control, height: float) -> void:
	var hero := _panel(parent)
	hero.clip_contents = true
	var stack := _v(hero, 0)
	var tap := _button(stack, "", _craft, "flat", ceili(height))
	tap.name = "ArtworkTap"
	tap.clip_contents = true
	tap.tooltip_text = _t("Craft by hand", "تولید دستی")
	_create_art(tap, 0)
	work_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var action := _button(stack, "", _craft, "accent", 47)
	action.name = "CraftByHand"
	action.tooltip_text = tap.tooltip_text
	var padding := _pad(action, 14, 0)
	padding.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	padding.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := _h(padding)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var name_label := _label(row, _t("Craft by hand", "تولید دستی"), 17, "dark")
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	craft_value = _label(row, "", 16, "dark")


func _section_nav(parent: Control) -> void:
	var bar := _h(parent, 6)
	for pair in [["factory", _t("Factory", "کارخانه")], ["rewards", _t("Rewards", "پاداش‌ها")]]:
		var target: String = pair[0]
		var button := _button(bar, pair[1], _select_section.bind(target), "accent" if target == section else "quiet", 43)
		button.name = "FactoryTab" if target == "factory" else "RewardsTab"
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL


func _select_section(target: String) -> void:
	if target == section:
		return
	WorkshopAudio.play_cue("open")
	if is_instance_valid(scroll):
		scroll_positions[section] = scroll.scroll_vertical
		scroll = null
	section = target
	_rebuild()


func _scrolling_content(parent: Control) -> void:
	scroll = _new_scroll(parent)
	var content := _v(scroll, 7)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if section == "factory":
		_shop(content)
	else:
		_rewards(content)


func _shop(parent: VBoxContainer) -> void:
	var row := _h(parent, 4)
	var heading := _title(row, _t("Stations", "ایستگاه‌ها"), 23)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for amount in [1, 10, -1]:
		var caption := (_t("Max", "همه") if amount == -1 else "×" + _digits(str(amount)))
		var button := _button(row, caption, _select_quantity.bind(amount), "accent" if quantity == amount else "quiet", 39)
		mode_buttons[amount] = button
	for index in STATIONS.size():
		var item := index - 1
		var card := _panel(parent)
		var card_row := _h(_pad(card, 10, 8), 9)
		_icon(card_row, GLYPHS[index], 28, "accent" if item < 0 else "mint")
		var words := _v(card_row, 0)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_label(words, _t(STATIONS[index][0], STATIONS[index][1]), 16, "ink", true)
		var description := _label(words, "", 13, "soft", true)
		var buy := _button(card_row, "", _buy.bind(item), "quiet", 42)
		buy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		buy.custom_minimum_size.x = 84
		shop_rows[item] = {"description": description, "button": buy}


func _select_quantity(value: int) -> void:
	quantity = value
	for amount in mode_buttons:
		_skin_button(mode_buttons[amount], "accent" if amount == quantity else "quiet")
	_refresh()


func _buy(item: int) -> void:
	if Workshop.buy(item, quantity) > 0:
		WorkshopAudio.play_cue("buy")
		work_art.pulse()
	_refresh()


func _craft() -> void:
	Workshop.tap()
	WorkshopAudio.play_cue("tap")
	if is_instance_valid(work_art):
		work_art.pulse()
	_refresh()


func _rewards(parent: VBoxContainer) -> void:
	_title(parent, _t("Rewards", "پاداش‌ها"), 25)
	_reward_card(parent, "daily", "gift", _t("Daily gift", "هدیهٔ روزانه"), _daily)
	_reward_card(parent, "boost", "boost", _t("Double shift", "شیفت دوبرابر"), _boost)
	_reward_card(parent, "prestige", "star", _t("Workshop stars", "ستاره‌های کارگاه"), _confirm_prestige)
	var panel := _panel(parent)
	var box := _v(_pad(panel, 13, 9), 1)
	_label(box, _t("Workshop ledger", "دفتر کارگاه"), 16)
	reward_widgets["ledger"] = _label(box, "", 14, "soft", true)


func _reward_card(parent: Control, key: String, symbol: String, title: String, callback: Callable) -> void:
	var panel := _panel(parent)
	var row := _h(_pad(panel, 12, 10), 9)
	_icon(row, symbol, 26)
	var words := _v(row, 3)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_label(words, title, 16, "ink", true)
	var desc := _label(words, "", 13, "soft", true)
	var action := _button(row, "", callback, "quiet", 41)
	action.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	reward_widgets[key] = {"description": desc, "button": action}


func _daily() -> void:
	var amount: float = Workshop.claim_daily()
	if amount > 0:
		WorkshopAudio.play_cue("reward")
		_notify(_t("Received %s coins.", "%s سکه گرفتی.") % _number(amount))
	_refresh()


func _boost() -> void:
	if Workshop.activate_boost():
		WorkshopAudio.play_cue("reward")
	_refresh()


func _confirm_prestige() -> void:
	var gain: int = Workshop.prestige_gain()
	if gain < 1 or is_instance_valid(confirmation):
		return
	confirmation = ConfirmationDialog.new()
	confirmation.title = _t("Start a new workshop?", "کارگاه تازه‌ای شروع می‌کنی؟")
	confirmation.dialog_text = _t("Start a new workshop with %s from this run. Your wallet returns to 10 coins and your tools and stations return to level 0. You keep all stars, lifetime earnings and settings.", "با دریافت %s کارگاه تازه‌ای شروع کن. موجودی به ۱۰ سکه و سطح ابزارها و ایستگاه‌ها به صفر برمی‌گردد. ستاره‌ها، درآمد کل و تنظیماتت حفظ می‌شوند.") % _star_count(gain)
	confirmation.get_label().autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	confirmation.get_ok_button().text = _t("Start again", "شروع دوباره")
	confirmation.get_cancel_button().text = _t("Keep playing", "ادامهٔ بازی")
	confirmation.exclusive = true
	confirmation.transient = true
	confirmation.set_layout_direction(Window.LAYOUT_DIRECTION_RTL if _fa() else Window.LAYOUT_DIRECTION_LTR)
	add_child(confirmation)
	confirmation.confirmed.connect(_prestige)
	confirmation.visibility_changed.connect(func():
		if is_instance_valid(confirmation) and not confirmation.visible:
			var old := confirmation
			confirmation = null
			old.queue_free()
	)
	confirmation.popup_centered(Vector2i(mini(400, floori(viewport_size.x - 36)), 220))


func _prestige() -> void:
	var gain: int = Workshop.prestige()
	if gain > 0:
		WorkshopAudio.play_cue("reward")
		_notify(_t("New workshop started. Stars gained: %s", "کارگاه تازه شروع شد. ستاره‌های تازه: %s") % _number(gain))
	_refresh()


func _notify(message: String) -> void:
	if is_instance_valid(toast_label):
		toast_label.text = message
		toast_label.show()
		toast_until = Time.get_ticks_msec() + 3400


func _refresh() -> void:
	if is_instance_valid(menu_start):
		menu_start.text = _t("Continue workshop", "ادامهٔ کارگاه") if Workshop.lifetime_earned > 0 else _t("Open workshop", "ورود به کارگاه")
	if not is_instance_valid(coin_readout):
		return
	coin_readout.text = _t("%s coin" if is_equal_approx(Workshop.coins, 1.0) else "%s coins", "%s سکه") % _number(Workshop.coins)
	star_readout.text = _star_count(Workshop.stars)
	rate_readout.text = _t("%s / second", "%s در ثانیه") % _number(Workshop.production_rate())
	if is_instance_valid(craft_value):
		craft_value.text = _t("+%s coin" if is_equal_approx(Workshop.tap_power(), 1.0) else "+%s coins", "%s+ سکه") % _number(Workshop.tap_power())
	if is_instance_valid(work_art):
		work_art.set_levels(Workshop.levels)
	for key in shop_rows:
		var item: int = key
		var row: Dictionary = shop_rows[item]
		var q: Dictionary = Workshop.quote(item, quantity)
		var level: int = Workshop.tap_level if item < 0 else Workshop.levels[item]
		var unit := _t("per tap", "در هر ضربه") if item < 0 else _t("per second", "در ثانیه")
		var output: float = Workshop.tap_power() if item < 0 else Workshop.station_unit_rate(item)
		var amount := _number(output) if item < 0 else "+" + _number(output)
		row.description.text = _t("Level %s · %s %s", "سطح %s · %s %s") % [_number(level), amount, unit]
		var verb := _t("Build", "بساز") if item >= 0 and level == 0 else _t("Upgrade", "ارتقا")
		if quantity != 1:
			verb = (_t("Buy ×%s", "خرید ×%s") % _number(q.count)) if q.count > 0 else verb
		row.button.text = "%s\n%s" % [verb, _number(q.cost)]
		if level == Workshop.MAX_LEVEL:
			row.button.text = _t("Max level", "حداکثر سطح")
		row.button.disabled = not q.affordable
	if not reward_widgets.is_empty():
		_refresh_rewards()


func _refresh_rewards() -> void:
	var daily: Dictionary = reward_widgets.daily
	var available: bool = Workshop.can_claim_daily()
	daily.button.text = _t("Collect", "دریافت") if available else _t("Claimed", "دریافت شد")
	daily.button.disabled = not available
	daily.description.text = (_t("Collect %s coins today.", "امروز %s سکه بگیر.") % _number(Workshop.daily_amount())) if available else _t("A fresh gift arrives at 00:00 UTC.", "هدیهٔ بعدی ساعت ۰۰:۰۰ به وقت جهانی می‌رسد.")
	var boost: Dictionary = reward_widgets.boost
	var left: float = Workshop.boost_seconds_left()
	boost.button.disabled = left > 0
	boost.button.text = _duration(left) if left > 0 else _t("Activate", "فعال کن")
	boost.description.text = _t("Double earnings for two minutes.", "درآمدت را برای دو دقیقه دوبرابر کن.")
	var prestige: Dictionary = reward_widgets.prestige
	var gain: int = Workshop.prestige_gain()
	prestige.button.disabled = gain <= 0
	prestige.button.text = _t("Restart", "شروع دوباره") if gain > 0 else _t("Locked", "قفل")
	var note := _t("Earn 100k coins this run to gain a star.", "برای گرفتن یک ستاره در این دوره ۱۰۰ هزار سکه به دست بیاور.") if gain == 0 else _t("Start over to collect %s.", "دوباره شروع کن و %s بگیر.") % _star_count(gain)
	prestige.description.text = note + " " + _t("Each star adds 10% to taps and production.", "هر ستاره ۱۰٪ به تولید دستی و خودکار اضافه می‌کند.")
	reward_widgets.ledger.text = _t("Lifetime coins: %s\nEarned this run: %s\nPlay time: %s", "کل درآمد: %s\nدرآمد این دوره: %s\nزمان بازی: %s") % [_number(Workshop.lifetime_earned), _number(Workshop.run_earned), _duration(Workshop.play_seconds)]


func _unhandled_input(event: InputEvent) -> void:
	if is_instance_valid(settings_sheet) or is_instance_valid(confirmation):
		return
	if screen == "game" and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_to_menu()
