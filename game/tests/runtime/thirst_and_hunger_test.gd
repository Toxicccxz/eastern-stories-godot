extends RefCounted

## 口渴和饿 (DECISIONS「口渴和饿」): the status card names either while a tenth or less is left, in red
## once it is gone; the moment it goes one line says what no longer comes back, where the player can
## read it (after a panel that shows its own lines, not under it), once each time; a ghost and one fed
## by the school hear nothing; the character page turns the number red and puts 口渴难耐 with what ails
## one. The words fit the card in every language. TEST-ONLY fixtures: food and water set directly.
const Work := preload("res://tests/runtime/snow_work_income_test.gd")
const SouthRoad := preload("res://tests/runtime/snow_south_road_test.gd")
const MapPlaces := preload("res://tests/support/map_places.gd")
## Seconds that hold at least one heal_up() (pacing.json's recovery beat).
const BEAT: float = 30.0

var _count: int = 0
var _failures: Array[String] = []
var _session: WorldSessionController
var _state: CharacterState
var _hud: SharedGameplayUI
var _most: int = 0


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	_session = Work.create_session(tree)
	await tree.process_frame
	_session.configure_npc_ambience_random_source(SouthRoad.Still.new()) # TEST-ONLY: nobody chats or wanders
	for frame: int in 5:
		await tree.process_frame
	_state = _session.player_runtime().state
	_hud = _session.shared_ui()
	_most = CharacterRecovery.maximum_water_capacity(_session.player_runtime().body_facts.body_weight)
	_test_levels()
	_test_card()
	await _test_said_once(tree)
	await _test_hunger(tree)
	await _test_said_when_seen(tree)
	await _test_nothing_to_say(tree)
	await _test_fed(tree)
	_test_page()
	await _test_fits(tree)
	_session.free()
	await tree.process_frame
	return {"assertions": _count, "failures": _failures}


func _supply(water: int, food: int) -> void:
	_state.recovery.water = water
	_state.recovery.food = food


func _level(supply: StringName) -> Supplies.Level:
	return Supplies.level(_state, supply, _session.player_runtime().body_facts.body_weight)


func _test_levels() -> void:
	_check(_most >= 100, "a grown body holds a day's water: %d" % _most)
	var tenth: int = int(_most * Supplies.LOW_SHARE)
	for row: Array in [[_most, Supplies.Level.ENOUGH], [tenth + 1, Supplies.Level.ENOUGH], [tenth, Supplies.Level.LOW], [1, Supplies.Level.LOW], [0, Supplies.Level.OUT]]:
		_supply(row[0], row[0])
		_check(_level(Supplies.WATER) == row[1] and _level(Supplies.FOOD) == row[1], "%d of %d left: %s" % [row[0], _most, Supplies.Level.find_key(row[1])])
	_state.ghost = true
	_check(_level(Supplies.WATER) == Supplies.Level.ENOUGH and _level(Supplies.FOOD) == Supplies.Level.ENOUGH, "a ghost neither eats nor drinks")
	_state.ghost = false


func _test_card() -> void:
	_supply(_most, _most)
	_hud.refresh_exploration()
	_check(not _hud.player_needs.visible, "enough of both: no row")
	_supply(12, _most)
	_hud.refresh_exploration()
	_check(_hud.player_needs.visible and _hud.player_thirst.visible and not _hud.player_hunger.visible, "little water: 口渴 alone")
	_check(_hud.player_thirst.text == "口渴" and _hud.player_thirst.get_theme_color("font_color") == HudArt.PEN, "in the card's own ink: %s" % _hud.player_thirst.text)
	_check(_hud.player_thirst.tooltip_text.begins_with("饮水 12\n") and _hud.player_thirst.tooltip_text.contains("什么都不再恢复"), "its hover: the number, and what comes of it: %s" % _hud.player_thirst.tooltip_text)
	_supply(0, 9)
	_hud.refresh_exploration()
	_check(_hud.player_thirst.text == "口渴难耐" and _hud.player_thirst.get_theme_color("font_color") == HudArt.RED, "no water: in red: %s" % _hud.player_thirst.text)
	_check(_hud.player_hunger.visible and _hud.player_hunger.text == "饿了" and _hud.player_hunger.get_theme_color("font_color") == HudArt.PEN, "and hungry beside it: %s" % _hud.player_hunger.text)
	_check(_hud.player_hunger.tooltip_text.begins_with("食物 9\n") and _hud.player_hunger.tooltip_text.contains("内力"), "hunger's hover: %s" % _hud.player_hunger.tooltip_text)
	_supply(_most, 0)
	_hud.refresh_exploration()
	_check(not _hud.player_thirst.visible and _hud.player_hunger.text == "饿得发慌" and _hud.player_hunger.get_theme_color("font_color") == HudArt.RED, "drunk one's fill, no food: %s" % _hud.player_hunger.text)
	_supply(_most, _most)
	_hud.refresh_exploration()
	_check(not _hud.player_needs.visible, "both seen to: the row goes")


## The last of the water going says one line, in red, in 消息 and as a toast; not again while it is out.
func _test_said_once(tree: SceneTree) -> void:
	_supply(1, _most)
	_state.essence.current = 1
	_session.advance_player_recovery(BEAT)
	await _seen(tree)
	_check(_state.recovery.water == 0 and _state.essence.current == 1, "the last of it is gone and nothing came back")
	_check(_told(Supplies.WATER_GONE) == 1 and _toasted(Supplies.WATER_GONE), "said, and seen: %s" % [_hud.log_lines().slice(-3)])
	_check(_colour_of(Supplies.WATER_GONE) == String(ColoredLine.HIR), "in red: %s" % _colour_of(Supplies.WATER_GONE))
	for beat: int in 4:
		_session.advance_player_recovery(BEAT)
	await _seen(tree)
	_check(_told(Supplies.WATER_GONE) == 1, "not said over and over")
	_supply(40, _most)
	_session.advance_player_recovery(BEAT)
	_check(_state.essence.current > 1, "a drink: it comes back again")
	_supply(1, _most)
	_session.advance_player_recovery(BEAT)
	await _seen(tree)
	_check(_told(Supplies.WATER_GONE) == 2, "out once more: said once more")


## Food names the inner powers the character page shows them: 内力, and 法力 once one has it.
func _test_hunger(tree: SceneTree) -> void:
	_supply(_most, 1)
	_session.advance_player_recovery(BEAT)
	await _seen(tree)
	_check(_told("你饿得发慌，内力不再恢复：先找点吃的。") == 1, "no food: %s" % [_hud.log_lines().slice(-2)])
	_state.skills.set_raw_level(SkillIds.SPELLS, 10)
	_supply(_most, 1)
	_session.advance_player_recovery(BEAT)
	await _seen(tree)
	_check(_told("你饿得发慌，内力、法力不再恢复：先找点吃的。") == 1, "with 法力: %s" % [_hud.log_lines().slice(-2)])


## A panel that shows its own lines is open: the line waits till it is closed.
func _test_said_when_seen(tree: SceneTree) -> void:
	var before: int = _told(Supplies.WATER_GONE)
	var form := VBoxContainer.new() # TEST-ONLY: an NPC's panel
	form.add_child(Label.new())
	_hud._presentation_layout.holding.add_child(form)
	_hud.open_business("测试", form, Callable())
	await tree.process_frame
	_supply(1, _most)
	_session.advance_player_recovery(BEAT)
	await _seen(tree)
	_check(_state.recovery.water == 0 and _told(Supplies.WATER_GONE) == before, "a panel over the toasts: not said under it")
	_hud.dismiss_current_panel()
	await _seen(tree)
	_check(_told(Supplies.WATER_GONE) == before + 1 and _toasted(Supplies.WATER_GONE), "closed: said now")


## Nothing for a ghost, nor for one who never ran out.
func _test_nothing_to_say(tree: SceneTree) -> void:
	var before: int = _hud.log_lines().size()
	_supply(30, 30)
	_session.advance_player_recovery(BEAT)
	await _seen(tree)
	_check(_hud.log_lines().size() == before, "running low is the card's to say")
	_state.ghost = true
	_supply(1, 1)
	_session.advance_player_recovery(BEAT)
	await _seen(tree)
	_hud.refresh_exploration()
	_check(_hud.log_lines().size() == before and not _hud.player_needs.visible, "a ghost hears nothing of it: %s" % [_hud.log_lines().slice(before)])
	_state.ghost = false


## Resting by one's master (师门管茶饭) nothing is eaten or drunk and all of it comes back: no word then.
func _test_fed(tree: SceneTree) -> void:
	TestSettle.use()
	var hall: WorldMapController = MapPlaces.enter(_session, &"snow.schoolhall", &"snow.schoolhall.master.1")
	await tree.process_frame
	_state.family.family_id = &"family.fonxan" # TEST-ONLY: 柳淳风's apprentice
	_state.apprenticeship.master_teacher_id = &"common.npc.swordsman.master"
	var master: NpcRuntimeState = MapPlaces.npc_at(_session, &"snow.schoolhall.master.1")
	hall.place_player(&"snow.schoolhall", hall.runtime_body_for_character(master.character_id).global_position + Vector2(0, 56))
	await tree.physics_frame
	_supply(0, 0)
	_state.vitality.current = 1
	_hud.refresh_exploration()
	_check(_hud.player_needs.visible, "standing there: both words")
	_check(_session.school_feeds() and _session.begin_rest().is_empty() and _session.rest_fed(), "the rest begins, fed by the school")
	_hud.refresh_exploration()
	_check(not _hud.player_needs.visible, "while it feeds one: neither")
	_session.stop_rest()
	_hud.refresh_exploration()
	_check(_hud.player_needs.visible, "up again: both")
	_state.family.family_id = &""
	_state.apprenticeship.master_teacher_id = &""
	_supply(_most, _most)
	TestSettle.turn_off()
	await tree.process_frame


func _test_page() -> void:
	var sheet := CharacterSheet.new()
	_supply(_most, _most)
	sheet.refresh(_session.player_runtime(), _session)
	_check(not sheet.condition.text.contains("口渴难耐") and sheet.cells[&"water"].get_theme_color("font_color") != HudArt.RED, "the page with enough: %s" % sheet.condition.text)
	_supply(0, 0)
	sheet.refresh(_session.player_runtime(), _session)
	_check(sheet.condition.text.contains("口渴难耐") and sheet.condition.text.contains("饿得发慌"), "no water, no food: both ail one: %s" % sheet.condition.text)
	_check(sheet.cells[&"water"].get_theme_color("font_color") == HudArt.RED and sheet.cells[&"food"].get_theme_color("font_color") == HudArt.RED, "both numbers red")
	_supply(_most, _most)
	sheet.refresh(_session.player_runtime(), _session)
	_check(not sheet.condition.text.contains("口渴难耐") and sheet.cells[&"water"].get_theme_color("font_color") != HudArt.RED, "and as before once one has drunk")
	_supply(_most, 0)
	sheet.refresh(_session.player_runtime(), _session)
	_check(sheet.condition.text.contains("饿得发慌") and not sheet.condition.text.contains("无恙"), "no food alone is not 无恙: %s" % sheet.condition.text)
	sheet.free()


## Both words in red on the card, in every language, on the smallest screen's card.
func _test_fits(tree: SceneTree) -> void:
	var before: float = tree.root.content_scale_factor
	tree.root.content_scale_factor = 1280.0 / 960.0
	_supply(0, 0)
	for language: String in ["zh_CN", "zh_Hant", "en", "ja", "ko", "ru", "es_ES", "es_419", "pt_BR"]:
		var service := LocalizationService.new()
		service.apply(language)
		_hud.refresh_exploration()
		for frame: int in 4:
			await tree.process_frame
		_hud.refresh_exploration()
		var card: Rect2 = _hud.player_needs.get_global_rect()
		for word: Label in [_hud.player_thirst, _hud.player_hunger]:
			var place: Rect2 = word.get_global_rect()
			_check(word.is_visible_in_tree() and card.grow(0.5).encloses(place), "%s: 「%s」 inside its row: %s in %s" % [language, word.text, place, card])
			_check(place.size.x + 0.5 >= word.get_theme_font("font").get_string_size(word.text, HORIZONTAL_ALIGNMENT_LEFT, -1, word.get_theme_font_size("font_size")).x, "%s: 「%s」 whole" % [language, word.text])
		_check(not _hud.player_thirst.get_global_rect().intersects(_hud.player_hunger.get_global_rect()), "%s: one beside or under the other" % language)
		service.release()
	tree.root.content_scale_factor = before
	_supply(_most, _most)
	_hud.refresh_exploration()


## Frames for a kept line to be said: after the toasts before it have come up.
func _seen(tree: SceneTree) -> void:
	for frame: int in 1200:
		await tree.process_frame
		if frame > 3 and not _hud.toasts().has_waiting():
			break
	for frame: int in 3:
		await tree.process_frame


func _told(line: String) -> int:
	return _hud.log_lines().count(line)


func _toasted(line: String) -> bool:
	return _hud.toasts().latest_text() == line


func _colour_of(line: String) -> String:
	for entry: MessageLedger.Entry in _hud.combat_log.entries:
		if entry.line == line:
			return String(entry.color)
	return ""


func _check(ok: bool, label: String) -> void:
	_count += 1
	if not ok:
		_failures.append(label)
