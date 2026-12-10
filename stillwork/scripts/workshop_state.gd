extends Node
## Local economy and persistence for the workshop.
## Item -1 is handcrafting. The remaining item indices match STATION_COSTS.

signal changed
signal options_changed

const STATION_COSTS := [15.0, 100.0, 1100.0, 12000.0, 130000.0]
const STATION_RATES := [0.5, 4.0, 32.0, 240.0, 1600.0]
const COST_GROWTH := 1.15
const STAR_TARGET := 100000.0
const MAX_LEVEL := 1000
const OFFLINE_LIMIT := 28800.0
const SAVE_INTERVAL := 5.0
const MAX_BALANCE := 1.0e100
const DEFAULT_SAVE_PATH := "user://workshop_save.json"
const DEFAULT_OPTIONS := {
	"language": "en", "theme": "night", "music_enabled": true,
	"music_volume": 0.5, "sfx_enabled": true, "sfx_volume": 0.70,
	"vibration": true, "reduce_motion": false
}

var save_path := DEFAULT_SAVE_PATH
var backup_path: String:
	get:
		return save_path + ".bak"
var temporary_path: String:
	get:
		return save_path + ".tmp"

var coins := 10.0
var stars := 0
var tap_level := 0
var levels: Array[int] = [0, 0, 0, 0, 0]
var lifetime_earned := 0.0
var run_earned := 0.0
var play_seconds := 0.0
var offline_earned := 0.0
var options: Dictionary = DEFAULT_OPTIONS.duplicate()

var _last_daily_day := -1
var _boost_until := 0.0
var _last_wall := 0.0
var _tick_timer := 0.0
var _save_timer := 0.0
var _suspended := false
var _initialized := false
var _preserve_backup := false


func _ready() -> void:
	if save_path == DEFAULT_SAVE_PATH and "--stillwork-test" in OS.get_cmdline_user_args():
		save_path = "user://workshop_test_%s.json" % OS.get_process_id()
	load_game()
	_initialized = true


func _process(delta: float) -> void:
	if _suspended:
		return
	_tick_timer += delta
	_save_timer += delta
	if _tick_timer >= 0.25:
		_tick_timer = 0.0
		_settle()
		changed.emit()
	if _save_timer >= SAVE_INTERVAL:
		_save_timer = 0.0
		save_game()


func _notification(what: int) -> void:
	if not _initialized:
		return
	if what == NOTIFICATION_APPLICATION_PAUSED:
		save_game()
		_suspended = true
	elif what == NOTIFICATION_APPLICATION_RESUMED and _suspended:
		_suspended = false
		_settle(true)
		save_game()
		changed.emit()
	elif what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_game()


func _exit_tree() -> void:
	if _initialized:
		save_game()


func _now() -> float:
	return Time.get_unix_time_from_system()


func _star_multiplier() -> float:
	return 1.0 + 0.1 * stars


func _base_rate() -> float:
	var rate := 0.0
	for i in range(levels.size()):
		rate += levels[i] * float(STATION_RATES[i])
	return rate * _star_multiplier()


func tap_power() -> float:
	return (1.0 + tap_level) * _star_multiplier() * (2.0 if boost_seconds_left() > 0 else 1.0)


func station_unit_rate(item: int) -> float:
	if item < 0 or item >= STATION_RATES.size():
		return 0.0
	return float(STATION_RATES[item]) * _star_multiplier() * (2.0 if boost_seconds_left() > 0 else 1.0)


func production_rate() -> float:
	return _base_rate() * (2.0 if boost_seconds_left() > 0 else 1.0)


func _earn(amount: float) -> void:
	coins = minf(MAX_BALANCE, coins + amount)
	run_earned = minf(MAX_BALANCE, run_earned + amount)
	lifetime_earned = minf(MAX_BALANCE, lifetime_earned + amount)


## Credit each wall-clock interval once. Separate boosted and regular seconds
## so closing the app cannot extend a short accelerator across the whole night.
func _settle(away: bool = false) -> void:
	if _suspended:
		return
	var now := _now()
	if _last_wall <= 0.0:
		_last_wall = now
		return
	var elapsed := maxf(0.0, now - _last_wall)
	if elapsed <= 0.0:
		return
	var start := _last_wall
	_last_wall = now
	# Desktop sleep can skip both mobile lifecycle notifications.
	away = away or elapsed > 30.0
	if away:
		elapsed = minf(elapsed, OFFLINE_LIMIT)
	else:
		play_seconds += elapsed
	var extra := clampf(_boost_until - start, 0.0, elapsed)
	var earned := _base_rate() * (elapsed + extra)
	_earn(earned)
	if away:
		offline_earned = earned


func tap() -> float:
	_settle()
	var gained := tap_power()
	_earn(gained)
	changed.emit()
	return gained


func _price_at(item: int, level: int) -> float:
	var base := 50.0 if item == -1 else float(STATION_COSTS[item])
	return ceilf(base * pow(COST_GROWTH, level))


## Fixed bundles require the full quantity. Max finds the largest affordable
## bundle. A zero-count max quote shows the cost of the next single unit.
func quote(item: int, quantity: int = 1) -> Dictionary:
	if item < -1 or item >= levels.size() or quantity not in [1, 10, -1]:
		return {"count": 0, "cost": 0.0, "affordable": false}
	var owned := tap_level if item == -1 else levels[item]
	var room := MAX_LEVEL - owned
	if room <= 0:
		return {"count": 0, "cost": 0.0, "affordable": false}
	var limit := room if quantity == -1 else mini(quantity, room)
	var total := 0.0
	var count := 0
	for i in range(limit):
		var price := _price_at(item, owned + i)
		if quantity == -1 and total + price > coins:
			break
		total += price
		count += 1
	if count == 0:
		return {"count": 0, "cost": _price_at(item, owned), "affordable": false}
	var complete := quantity == -1 or count == quantity
	return {"count": count, "cost": total, "affordable": complete and coins >= total}


func buy(item: int, quantity: int = 1) -> int:
	_settle()
	var offer := quote(item, quantity)
	if not offer["affordable"]:
		return 0
	var count := int(offer["count"])
	coins -= float(offer["cost"])
	if item == -1:
		tap_level += count
	else:
		levels[item] += count
	save_game()
	changed.emit()
	return count


func _utc_day() -> int:
	return floori(_now() / 86400.0)


func can_claim_daily() -> bool:
	return _utc_day() > _last_daily_day


func daily_amount() -> float:
	return maxf(50.0, floorf(60.0 * _base_rate()))


func claim_daily() -> float:
	if not can_claim_daily():
		return 0.0
	_settle()
	var reward := daily_amount()
	_last_daily_day = _utc_day()
	_earn(reward)
	save_game()
	changed.emit()
	return reward


func boost_seconds_left() -> int:
	return ceili(maxf(0.0, _boost_until - _now()))


func activate_boost() -> bool:
	if boost_seconds_left() > 0:
		return false
	_settle()
	_boost_until = _now() + 120.0
	save_game()
	changed.emit()
	return true


func prestige_gain() -> int:
	return mini(1000000000 - stars, floori(sqrt(minf(run_earned / STAR_TARGET, 1.0e18))))


func prestige() -> int:
	_settle()
	var award := prestige_gain()
	if award <= 0:
		return 0
	stars = mini(1000000000, stars + award)
	_clear_run()
	save_game()
	changed.emit()
	return award


func _clear_run() -> void:
	coins = 10.0
	tap_level = 0
	levels.fill(0)
	run_earned = 0.0
	_boost_until = 0.0
	offline_earned = 0.0
	_last_wall = _now()


## A player must confirm before the UI calls this method. Keep preferences.
func reset_progress() -> void:
	_clear_run()
	lifetime_earned = 0.0
	play_seconds = 0.0
	stars = 0
	_last_daily_day = -1
	if save_game() and FileAccess.file_exists(backup_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(backup_path))
	changed.emit()


func _validated_option(key: String, value: Variant) -> Variant:
	if key == "theme":
		return value if value in ["night", "day"] else DEFAULT_OPTIONS[key]
	if key == "language":
		return value if value in ["en", "fa"] else DEFAULT_OPTIONS[key]
	if key in ["music_volume", "sfx_volume"]:
		return clampf(float(value), 0.0, 1.0) if _is_number(value) else DEFAULT_OPTIONS[key]
	return value if typeof(value) == TYPE_BOOL else DEFAULT_OPTIONS[key]


func set_option(key: String, value: Variant) -> void:
	if not DEFAULT_OPTIONS.has(key):
		return
	var valid: Variant = _validated_option(key, value)
	if valid == options[key]:
		return
	options[key] = valid
	save_game()
	options_changed.emit()
	changed.emit()


func _is_number(value: Variant) -> bool:
	return (typeof(value) == TYPE_FLOAT or typeof(value) == TYPE_INT) and is_finite(float(value))


func _amount(value: Variant, fallback: float = 0.0) -> float:
	return clampf(float(value), 0.0, MAX_BALANCE) if _is_number(value) else fallback


func _bounded_integer(value: Variant, limit: int, fallback: int = 0) -> int:
	return int(clampf(float(value), 0.0, float(limit))) if _is_number(value) else fallback


func _snapshot() -> Dictionary:
	return {
		"version": 1, "saved_at": _last_wall, "coins": coins, "stars": stars,
		"tap_level": tap_level, "levels": levels, "lifetime_earned": lifetime_earned,
		"run_earned": run_earned, "play_seconds": play_seconds,
		"last_daily_day": _last_daily_day, "boost_until": _boost_until, "options": options
	}


## Write a complete temporary file before rotating the previous good save.
func save_game() -> bool:
	_settle()
	var file := FileAccess.open(temporary_path, FileAccess.WRITE)
	if file == null:
		push_warning("The workshop save could not be opened.")
		return false
	file.store_string(JSON.stringify(_snapshot(), "", true, true))
	file.flush()
	var error := file.get_error()
	file.close()
	if error != OK:
		push_warning("The workshop save could not be written.")
		return false
	var target := ProjectSettings.globalize_path(save_path)
	var backup := ProjectSettings.globalize_path(backup_path)
	if FileAccess.file_exists(save_path):
		if _preserve_backup:
			error = DirAccess.remove_absolute(target)
		else:
			if FileAccess.file_exists(backup_path):
				error = DirAccess.remove_absolute(backup)
			if error == OK:
				error = DirAccess.rename_absolute(target, backup)
		if error != OK:
			push_warning("The previous workshop save could not be rotated.")
			return false
	error = DirAccess.rename_absolute(ProjectSettings.globalize_path(temporary_path), target)
	if error != OK:
		push_warning("The new workshop save could not be committed.")
		return false
	_preserve_backup = false
	return true


## Public so import/recovery checks can reload a snapshot. Loading twice
## checkpoints offline income by writing it immediately after recovery.
func load_game() -> void:
	var data: Dictionary = {}
	var recovered := false
	for path in [save_path, temporary_path, backup_path]:
		data = _read_snapshot(path)
		if not data.is_empty():
			recovered = path != save_path
			break
	if data.is_empty():
		_last_wall = _now()
		return
	_preserve_backup = recovered
	coins = _amount(data.get("coins"), 10.0)
	stars = _bounded_integer(data.get("stars"), 1000000000)
	tap_level = _bounded_integer(data.get("tap_level"), MAX_LEVEL)
	for i in range(levels.size()):
		levels[i] = _bounded_integer(data["levels"][i], MAX_LEVEL)
	lifetime_earned = _amount(data.get("lifetime_earned"))
	run_earned = _amount(data.get("run_earned"))
	play_seconds = _amount(data.get("play_seconds"))
	var day: Variant = data.get("last_daily_day", -1)
	_last_daily_day = int(clampf(float(day), -1.0, float(_utc_day()))) if _is_number(day) else -1
	var now := _now()
	_boost_until = minf(_amount(data.get("boost_until")), now + 120.0)
	var saved_options: Variant = data.get("options", {})
	for key: String in DEFAULT_OPTIONS:
		var value: Variant = saved_options.get(key) if saved_options is Dictionary else null
		options[key] = _validated_option(key, value)
	_last_wall = minf(_amount(data.get("saved_at"), now), now)
	offline_earned = 0.0
	_settle(true)
	save_game()
	options_changed.emit()
	changed.emit()


func _read_snapshot(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_length() > 65536:
		return {}
	var parser := JSON.new()
	if parser.parse(file.get_as_text()) != OK:
		return {}
	var data: Variant = parser.data
	if not data is Dictionary or data.get("version") != 1:
		return {}
	if not _is_number(data.get("coins")) or not _is_number(data.get("saved_at")):
		return {}
	var saved_levels: Variant = data.get("levels")
	if not saved_levels is Array or saved_levels.size() != STATION_COSTS.size():
		return {}
	return data
