extends SceneTree

## Run from the project root:
## godot --headless --path . --script res://tests/smoke_test.gd -- --stillwork-test
## Append --ui to also exercise the real main scene and its connected buttons.
class TestWorkshop extends "res://scripts/workshop_state.gd":
	var clock := 1700000000.0

	func _now() -> float:
		return clock


var fixture_dir := ""
var checks := 0
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	if not OS.get_cmdline_user_args().has("--stillwork-test"):
		printerr("Please pass -- --stillwork-test to use isolated test saves.")
		quit(2)
		return
	fixture_dir = "user://stillwork_checks_%s_%s" % [OS.get_process_id(), Time.get_ticks_usec()]
	var dir_error := DirAccess.make_dir_absolute(ProjectSettings.globalize_path(fixture_dir))
	if dir_error != OK:
		printerr("Cannot create the isolated test fixture directory. Error ", dir_error)
		quit(2)
		return
	_test_shop()
	_test_rewards()
	_test_persistence()
	_test_offline_income()
	_test_recovery()
	if OS.get_cmdline_user_args().has("--ui"):
		await _test_ui()
	_remove_fixtures()
	print("Stillwork: %d checks, %d failures." % [checks, failures])
	quit(1 if failures else 0)


func _fixture(filename: String) -> TestWorkshop:
	var state := TestWorkshop.new()
	state.save_path = fixture_dir.path_join(filename)
	return state


func _check(condition: bool, description: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: ", description)


func _test_shop() -> void:
	var state = _fixture("shop.json")
	_check(is_equal_approx(state.coins, 10.0), "New workshop starts with ten coins.")
	_check(is_zero_approx(state.production_rate()), "An empty workshop produces no coins.")
	var first: Dictionary = state.quote(0, 1)
	_check(is_equal_approx(float(first.cost), 15.0), "First spinning wheel costs fifteen coins.")
	_check(not first.affordable, "First wheel starts unaffordable.")
	_check(state.buy(0, 1) == 0, "An unaffordable purchase buys nothing.")
	var initial_tap: float = state.tap_power()
	var before: float = state.coins
	var earned: float = state.tap()
	_check(is_equal_approx(earned, initial_tap), "A tap pays the displayed tap value.")
	_check(is_equal_approx(state.coins, before + earned), "A tap deposits its payout.")
	state.coins = 15.0
	_check(state.buy(0, 1) == 1 and int(state.levels[0]) == 1, "Buying a wheel adds one level.")
	_check(is_zero_approx(state.coins), "Buying the first wheel charges its exact price.")
	_check(state.production_rate() > 0.0, "Owning a wheel starts passive production.")
	state.coins = 1000000.0
	var ten: Dictionary = state.quote(1, 10)
	before = state.coins
	_check(state.buy(1, 10) == 10, "Bulk purchase buys ten candle stations.")
	_check(int(state.levels[1]) == 10, "Bulk purchase grants the quoted number of levels.")
	_check(is_equal_approx(before - state.coins, float(ten.cost)), "Bulk purchase charges its quoted price.")
	var maximum: Dictionary = state.quote(2, -1)
	before = state.coins
	var purchased: int = state.buy(2, -1)
	_check(purchased > 0 and purchased == int(maximum.count), "Max purchase matches its quote.")
	_check(is_equal_approx(before - state.coins, float(maximum.cost)), "Max purchase charges its quoted price.")
	_check(not state.quote(2, 1).affordable, "Max purchase exhausts affordable levels.")
	state.coins = 1000.0
	_check(state.buy(-1, 1) == 1 and state.tap_power() > initial_tap, "Hand skill increases tap power.")
	state.free()


func _test_rewards() -> void:
	var state = _fixture("rewards.json")
	_check(state.can_claim_daily(), "A new workshop can open its daily gift.")
	var amount: float = state.daily_amount()
	var before: float = state.coins
	var received: float = state.claim_daily()
	_check(amount > 0.0 and is_equal_approx(received, amount), "The daily gift pays its advertised amount.")
	_check(is_equal_approx(state.coins, before + received), "Daily gift is credited once.")
	_check(not state.can_claim_daily() and is_zero_approx(state.claim_daily()), "A second daily claim is refused.")
	state.coins = 1000.0
	state.buy(0, 1)
	var base_tap: float = state.tap_power()
	var base_rate: float = state.production_rate()
	before = state.coins
	state.clock += 8.0
	state.save_game()
	_check(is_equal_approx(state.coins, before + 8.0 * base_rate), "Working stations earn their rate over elapsed time.")
	_check(state.activate_boost(), "An idle booster can be activated.")
	_check(state.boost_seconds_left() >= 119 and state.boost_seconds_left() <= 120, "Booster starts at two minutes.")
	_check(is_equal_approx(state.tap_power(), 2.0 * base_tap), "Booster doubles taps.")
	_check(is_equal_approx(state.production_rate(), 2.0 * base_rate), "Booster doubles production.")
	_check(not state.activate_boost(), "An active booster cannot stack.")
	state.clock += 121.0
	_check(state.boost_seconds_left() == 0 and is_equal_approx(state.tap_power(), base_tap), "The booster expires and restores the original tap power.")
	_check(state.prestige_gain() == 0 and state.prestige() == 0, "Early prestige refuses to restart the workshop.")
	state.run_earned = 1000000.0
	state.lifetime_earned = 1000000.0
	var award: int = state.prestige_gain()
	_check(award > 0 and state.prestige() == award, "A mature run awards its quoted stars.")
	_check(state.stars == award and state.tap_level == 0, "Prestige keeps awarded stars and resets hand upgrades.")
	_check(int(state.levels[0]) == 0 and is_zero_approx(state.production_rate()), "Prestige resets station production.")
	_check(not state.can_claim_daily(), "Prestige preserves today's gift claim.")
	_check(is_equal_approx(state.tap_power(), 1.0 + 0.10 * award), "Each star raises fresh-run tap power by ten percent.")
	state.free()


func _test_persistence() -> void:
	var state = _fixture("persistence.json")
	state.coins = 100.0
	state.buy(0, 1)
	state.claim_daily()
	state.set_option("language", "fa")
	state.save_game()
	var stored: float = state.coins
	var loaded = _fixture("persistence.json")
	loaded.load_game()
	_check(int(loaded.levels[0]) == 1, "Opening a save restores station levels.")
	_check(loaded.coins >= stored and loaded.coins - stored <= 2.0 * loaded.production_rate(), "Opening a recent save restores its balance.")
	_check(str(loaded.options.get("language", "")) == "fa", "Language survives a save and reload.")
	_check(not loaded.can_claim_daily(), "Reloading cannot claim a second gift on the same day.")
	loaded.reset_progress()
	_check(is_equal_approx(loaded.coins, 10.0) and int(loaded.levels[0]) == 0, "Reset restores the initial balance and shop.")
	_check(loaded.stars == 0 and loaded.can_claim_daily(), "Reset clears stars and gift history.")
	_check(str(loaded.options.get("language", "")) == "fa", "Reset keeps the selected language.")
	loaded.free()
	state.free()


func _test_offline_income() -> void:
	var state = _fixture("offline.json")
	state.coins = 100.0
	state.buy(0, 1)
	var rate: float = state.production_rate()
	var starting_coins: float = state.coins
	state.save_game()
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(state.save_path))
	if not (parsed is Dictionary):
		_check(false, "Can open the generated save fixture.")
		state.free()
		return
	var record: Dictionary = parsed
	var now: float = state.clock
	record["saved_at"] = now - 24.0 * 3600.0
	record["boost_until"] = 0.0
	record["last_daily_day"] = int(floor(now / 86400.0)) - 1
	if not _write_record(state.save_path, record):
		state.free()
		return
	state.load_game()
	var capped_earnings: float = 8.0 * 3600.0 * rate
	_check(is_equal_approx(state.offline_earned, capped_earnings), "A day away grants at most eight hours of income.")
	_check(is_equal_approx(state.coins, starting_coins + capped_earnings), "Capped offline earnings enter the wallet.")
	_check(state.can_claim_daily(), "A gift claimed on the previous UTC day is available again.")
	state.save_game()
	state.load_game()
	_check(state.coins < starting_coins + capped_earnings + 2.0 * rate, "Saving and reloading cannot replay yesterday's income.")
	record["saved_at"] = now - 300.0
	record["boost_until"] = now - 180.0
	if not _write_record(state.save_path, record):
		state.free()
		return
	state.load_game()
	var expected: float = rate * (300.0 + 120.0)
	_check(absf(state.offline_earned - expected) < 2.0 * rate, "Only time covered by the booster doubles offline income.")
	_check(state.boost_seconds_left() == 0, "An expired booster stays expired on return.")
	state.free()


func _test_recovery() -> void:
	var state = _fixture("recovery.json")
	state.coins = 250.0
	state.save_game()
	state.set_option("music_volume", 4.0)
	_check(is_equal_approx(float(state.options.music_volume), 1.0), "Stored volume stays inside its valid range.")
	state.coins = 999.0
	state.save_game()
	if not _write_record(state.save_path, {"version": 1, "coins": 9999999}):
		state.free()
		return
	var recovered = _fixture("recovery.json")
	recovered.load_game()
	_check(is_equal_approx(recovered.coins, 250.0), "An incomplete save recovers the previous valid wallet.")
	_check(is_equal_approx(float(recovered.options.music_volume), 1.0), "Backup recovery restores saved options.")
	recovered.free()
	state.free()


func _test_ui() -> void:
	var simulation = root.get_node_or_null("Workshop")
	if simulation == null or simulation.get("save_path") != "user://workshop_test_%s.json" % OS.get_process_id():
		_check(false, "UI checks require the isolated test autoload.")
		return
	simulation.reset_progress()
	simulation.set_option("language", "en")
	simulation.set_option("music_enabled", false)
	simulation.set_option("sfx_enabled", false)
	var scene := load("res://main.tscn") as PackedScene
	if scene == null:
		_check(false, "The main scene loads.")
		return
	var ui = scene.instantiate()
	root.add_child(ui)
	await process_frame
	if not (ui.get("menu_start") is Button):
		_check(false, "The main menu renders a start button.")
		ui.queue_free()
		return
	ui.menu_start.pressed.emit()
	_check(ui.screen == "game" and ui.shop_rows.size() == 6, "Start opens the factory and its six upgrade rows.")
	for i in range(5):
		if not _press(ui, "CraftByHand"):
			ui.queue_free()
			return
	_check(is_equal_approx(simulation.coins, 15.0), "Five workbench presses earn five coins.")
	var purchase: Button = ui.shop_rows[0].button
	_check(not purchase.disabled, "The first affordable station enables its purchase button.")
	purchase.pressed.emit()
	_check(int(simulation.levels[0]) == 1, "The shop button purchases the selected station.")
	if _press(ui, "RewardsTab"):
		_check(ui.section == "rewards", "The rewards tab opens its panel.")
		ui.reward_widgets.daily.button.pressed.emit()
		_check(not simulation.can_claim_daily(), "The reward card delivers the daily gift.")
		ui.reward_widgets.boost.button.pressed.emit()
		_check(simulation.boost_seconds_left() > 0, "The boost card starts a double shift.")
	ui.call("_open_settings")
	var sheet = ui.get("settings_sheet")
	if sheet != null and _press(sheet, "language_fa"):
		await process_frame
		_check(simulation.options.language == "fa" and ui.frame.layout_direction == Control.LAYOUT_DIRECTION_RTL, "Persian switches the main frame to right-to-left.")
		_press(sheet, "EraseProgress")
		_press(sheet, "KeepProgress")
		_check(int(simulation.levels[0]) == 1, "Canceling erase preserves the station.")
		_press(sheet, "language_en")
		await process_frame
		_press(sheet, "Done")
	await process_frame
	_check(ui.get("settings_sheet") == null, "Done closes the settings sheet.")
	ui.queue_free()
	await process_frame


func _press(parent: Node, control_name: String) -> bool:
	var button := parent.find_child(control_name, true, false) as Button
	_check(button != null and not button.disabled, "The %s button is available." % control_name)
	if button == null or button.disabled:
		return false
	button.pressed.emit()
	return true


func _write_record(path: String, record: Dictionary) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	_check(file != null, "Can write a simulated offline session.")
	if file == null:
		return false
	file.store_string(JSON.stringify(record))
	file.close()
	return true


func _remove_fixtures() -> void:
	var folder := DirAccess.open(fixture_dir)
	if folder == null:
		return
	for filename in folder.get_files():
		folder.remove(filename)
	folder = null
	DirAccess.remove_absolute(ProjectSettings.globalize_path(fixture_dir))
