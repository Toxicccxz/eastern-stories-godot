extends RefCounted

## Snow's main path through the real application shell: New Game → work → exchange → buy →
## apprenticeship and learning → spar → ask → death and reincarnation → Old Pine →
## loot → Hockshop sale → Save and Continue. Production entries only: shell requests,
## the setup form, HUD buttons and the service panels' buttons. TEST-ONLY fixtures,
## each declared where used: placements beside far contacts (walking is checked for
## the first legs; the windowed walkthrough walks every room), the combat seed, a
## hurt player before the crazy dog, and the strength to beat the slope bandits.
## With `pseudo` set (snow_main_path_pseudo_test) the same story switches to the test
## pseudo-locale in Settings after the first leg, mid-journey as a player would; from
## then on, at every check, each text on screen must have gone through a translation.
## The story's own text checks read through _plain().
const ShellTests := preload("res://tests/application/application_shell_test.gd")
const Work := preload("res://tests/runtime/snow_work_income_test.gd")
const Finance := preload("res://tests/runtime/snow_finance_test.gd")
const SHELL := preload("res://scenes/application/application_shell.tscn")
const COMBAT_SEED: int = 4242

var assertions: int = 0
var failures: Array[String] = []
var _shell: ApplicationShellController
var _session: WorldSessionController
var _walker: RefCounted
var _finished: bool = false
var pseudo: bool = false
## Untranslated text seen on screen in a pseudo run: finding -> the check it was seen at.
var _untranslated: Dictionary[String, String] = {}
var _settings_files := ShellTests.MemoryFiles.new()
var _languages: LanguageCatalog
## The log keeps the lines written before the switch in the language they were written in.
var _logged_before_switch: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary:
	_walker = Work.new()
	await _story(tree)
	# A script error ends a step's coroutine without a failed check.
	check(_finished, "the story ran to its end")
	if pseudo:
		var seen: Array[String] = []
		for finding: String in _untranslated:
			seen.append("%s  (at: %s)" % [finding, _untranslated[finding]])
		check(seen.is_empty(), "every text on screen went through a translation; %d did not:\n    %s" % [seen.size(), "\n    ".join(seen.slice(0, 80))])
	if is_instance_valid(_shell):
		_shell.free()
	await tree.process_frame
	failures.append_array(_walker._failures.map(func(line: String) -> String: return "main path walk: " + line))
	assertions += _walker._count
	return {"assertions": assertions, "failures": failures}


func check(ok: bool, label: String) -> bool:
	assertions += 1
	if not ok:
		failures.append("main path: " + label)
	if pseudo and is_instance_valid(_shell) and TranslationServer.get_locale() == PseudoLocale.CODE:
		for finding: String in VisibleTextScan.untranslated(_shell, _allowed_text()):
			if not _untranslated.has(finding):
				_untranslated[finding] = label
	return ok


## Text as the source language reads it (a pseudo run's marks taken out).
func _plain(text: String) -> String:
	return PseudoLocale.plain(text)


## What a translation never changes: the player's own name, the languages' own names
## and the log's lines from before the switch.
func _allowed_text() -> PackedStringArray:
	var allowed := PackedStringArray(_logged_before_switch)
	if _session != null and is_instance_valid(_session) and _session.player_runtime() != null:
		allowed.append(_session.player_runtime().facts.display_name)
	for language: LanguageDefinition in _languages.languages():
		allowed.append(language.name)
	# The title's line is the title in the other language, never translated (title_screen.json).
	allowed.append("东方故事")
	return allowed


## The pseudo run's shells know the pseudo-locale and share one settings file, so the
## language chosen mid-journey is the one the shell after Continue starts in.
func _new_shell(profile: GameSaveStorageProfile, files: ShellTests.MemoryFiles) -> ApplicationShellController:
	var shell: ApplicationShellController = SHELL.instantiate()
	if pseudo:
		shell.configure_before_start(profile, files, null, _settings_files, null, _languages)
	else:
		shell.configure_before_start(profile, files, null, ShellTests.MemoryFiles.new())
	return shell


## Pause → Settings → 语言 → Apply → Resume, while standing in the world.
func _switch_language(tree: SceneTree) -> bool:
	_logged_before_switch = _session.shared_ui().log_lines()
	if not check(_shell.request_pause() and _shell.request_settings_from_pause(), "Settings from the pause menu"):
		return false
	await _frames(tree, 2)
	var option: OptionButton = _shell.language_option
	if not check(_shell.language_row.visible and option.item_count == 11, "the language row lists 跟随系统, 简体中文, 繁體中文（預覽）, English (preview), 한국어 (미리 보기), 日本語（プレビュー）, Русский (предварительная версия), Español (Latinoamérica) (vista previa), Español (España) (vista previa), Português (Brasil) (versão prévia) and the test language"):
		return false
	for index: int in option.item_count:
		if String(option.get_item_metadata(index)) == PseudoLocale.CODE:
			option.select(index)
	check(_shell.apply_settings() and TranslationServer.get_locale() == PseudoLocale.CODE, "Apply switches the language at once")
	check(_shell.request_resume(), "back to the journey")
	await _frames(tree, 6)
	# What was put together before the switch and still shows: the room panel at the top and the
	# ways-out names over the map read again in the new language.
	var room: String = _session.shared_ui().view_overlay.room_text()
	check(PseudoLocale.untranslated(room, _allowed_text()).is_empty(), "the room panel follows the switch: %s" % room)
	var view: WorldVoxelView = _session.active_map().get_node_or_null("MapView") as WorldVoxelView
	var exits: int = 0
	for label: Node in ([] if view == null else view.find_children("*", "Label3D", true, false)):
		if label.has_meta(&"entrance_title"):
			exits += 1
			check(PseudoLocale.untranslated((label as Label3D).text.trim_suffix("  ›")).is_empty(), "a way out's name follows the switch: %s" % (label as Label3D).text)
	check(view == null or exits > 0, "the map shows its ways out")
	return check(_settings_files.files.has(ApplicationSettingsRepository.SETTINGS_PATH), "the choice is kept in the settings")


func _story(tree: SceneTree) -> void:
	var files := ShellTests.MemoryFiles.new()
	var profile := GameSaveStorageProfile.isolated_test("snow-main-path")
	_languages = LanguageCatalog.load_from().with_language(PseudoLocale.language()) if pseudo else LanguageCatalog.load_from()
	_shell = _new_shell(profile, files)
	tree.root.add_child(_shell)
	await _frames(tree, 3)
	# New Game through the setup form.
	if not check(PublicNewGameTestFixture.request(_shell), "New Game through the setup form"):
		return
	await _frames(tree, 3)
	_session = _shell.runtime_host().current_session()
	if not check(_session != null and _session.is_initialized(), "the journey starts"):
		return
	# Test timing only: world time is passed explicitly below (_pass).
	_session.set_process(false)
	_session.configure_combat_random_source(GodotCombatRandomSource.new(COMBAT_SEED, true))
	var player: WorldPlayerRuntimeState = _session.player_runtime()
	var state: CharacterState = player.state
	var hud: SharedGameplayUI = _session.shared_ui()
	check(_session.active_map_id() == &"snow.inn" and player.world_location().zone_id == &"snow.inn.main_floor", "born in the Inn")
	check(player.facts.display_name == "凌雪" and files.files.is_empty(), "the name from the form; birth never saves")
	if not await _work(tree, hud, state):
		return
	if pseudo and not await _switch_language(tree):
		return
	if not await _buy(tree, hud, false):
		return
	if not await _exchange(tree, hud):
		return
	if not await _buy(tree, hud, true):
		return
	if not await _learn(tree, hud, state):
		return
	if not await _spar(tree, hud, player):
		return
	if not await _ask(tree, hud):
		return
	if not await _die_and_return(tree, player):
		return
	var sword: StringName = await _old_pine_loot(tree, hud, player)
	if sword.is_empty():
		return
	if not await _sell(tree, hud, sword):
		return
	await _save_and_continue(tree, profile, files)


# --- Steps -------------------------------------------------------------------------

## Out of the Inn and up the streets on foot to the mill; 工作 twice on its panel.
func _work(tree: SceneTree, hud: SharedGameplayUI, state: CharacterState) -> bool:
	await MapPlaces.take_passage(tree, _map(), SnowWorldDefinitions.INN_EXIT_PORTAL_ID)
	check(_session.active_map_id() == &"snow.outdoor", "out through the Inn's east door")
	var map: WorldMapController = _map()
	check(await MapPlaces.drive_through(tree, map, [&"snow.square", &"snow.mstreet1", &"snow.mstreet2"]), "up the street")
	check(await MapPlaces.take_passage(tree, map, &"snow.mstreet2.east"), "east through the mill's door")
	await _settle(tree)
	map = _map()
	check(await MapPlaces.drive(tree, map, MapPlaces.service_spot(map, &"snow.workplace.mill")), "into the mill (its own map), up to the millstone")
	var mill: WorkService = map.service(&"snow.workplace.mill") as WorkService
	if not check(_zone() == &"snow.workplace" and mill.in_reach(), "walked to the workplace's mill"):
		return false
	hud.open_current_context()
	check(mill.panel.visible, "the context button opens the mill")
	for shift: int in 2:
		(mill.panel.get_node("Rows/WorkButton") as Button).pressed.emit()
		check(mill.last_result.succeeded() and mill.silver_amount() == shift + 1, "work.c: a silver a shift")
	check(state.essence.current == 40 and state.spirit.current == 40, "work.c: gin and sen −30 a shift")
	hud.dismiss_current_panel()
	await _settle(tree)
	return true


## Up the street on foot to the bank and 兑换 as the panel offers it: both silvers into coins
## (what a newcomer told to fetch change presses).
func _exchange(tree: SceneTree, hud: SharedGameplayUI) -> bool:
	var map: WorldMapController = await MapPlaces.go_to(tree, _session, &"snow.bank")
	if not check(map != null, "out of the mill, down the street and west through the bank's door"):
		return false
	check(await MapPlaces.drive(tree, map, MapPlaces.service_spot(map, &"snow.bank.counter")), "up to the bank's counter")
	var bank: BankService = map.service(&"snow.bank.counter") as BankService
	if not check(_zone() == &"snow.bank" and bank.in_reach(), "walked into the bank: %s at %s" % [_zone(), map.runtime_player_body().global_position]):
		return false
	hud.open_current_context()
	check(bank.panel.visible and bank.panel.quantity.text == "2", "the exchange panel, silver into coins, all that converts evenly by default: %s" % bank.panel.quantity.text)
	(bank.panel.get_node("Rows/Convert") as Button).pressed.emit()
	check(bank.last_result.conversion != null and Finance.amount(Finance.session_context(_session), CurrencyDenomination.Value.SILVER) == 0 and Finance.amount(Finance.session_context(_session), CurrencyDenomination.Value.COIN) == 200, "bank.c convert: two hundred coins and no silver left: %s" % bank.panel.feedback.text)
	hud.dismiss_current_panel()
	await _settle(tree)
	return true


## Back to the Inn on foot for a dumpling from 店小二. Two silvers buy none (a shop gives no
## change: DECISIONS「凑不整就不收钱」) and the line sends one to the bank; `has_change`: the coins
## it gave, with no silver left, buy it (DECISIONS「只带铜钱也能买」: feature/finance.c
## can_afford() says 找不开 to a purse without a silver object, and buy.c refused on it).
func _buy(tree: SceneTree, hud: SharedGameplayUI, has_change: bool) -> bool:
	check(await MapPlaces.go_to(tree, _session, &"snow.square") != null, "out of the bank and down to the square")
	await MapPlaces.take_passage(tree, _map(), &"snow.square.west")
	await _settle(tree)
	if not check(_session.active_map_id() == &"snow.inn", "back into the Inn through the square's west door"):
		return false
	var inn: WorldMapController = _map()
	check(_beside(inn, &"snow.inn.main_floor", &"snow.inn.main_floor.inn.waiter.1"), "TEST-ONLY placement beside the waiter")
	await _settle(tree)
	var shop: VendorService = inn.service(&"snow.inn.waiter") as VendorService
	check(_plain(inn.interaction_title()) == "店小二 · 购买", "购买 beside the waiter: " + inn.interaction_title())
	var before: int = _money_value()
	hud.open_current_context()
	check(shop.panel.visible, "his goods open")
	var dumpling: Button = null
	for button: Node in shop.panel.goods_rows.get_children():
		if _plain((button as Button).text).begins_with("包子"):
			dumpling = button as Button
	if not check(dumpling != null, "a 包子 on his list"):
		return false
	dumpling.pressed.emit()
	if has_change:
		check(shop.last_purchase.delivered and _money_value() == before - 15 and Finance.amount(Finance.session_context(_session), CurrencyDenomination.Value.SILVER) == 0, "vendor.c: a 包子 for 15 of the coins, with no silver carried: %d -> %d (%s)" % [before, _money_value(), shop.panel.feedback.text])
		hud.dismiss_current_panel()
		await _settle(tree)
		hud.open_supplies()
		await _frames(tree, 2)
		var bag: PlayerInventoryPanel = hud.inventory_panel
		for listed: PlayerInventoryRowProjection in bag.listed_rows():
			if bag.supplies.is_food(listed.item_instance_id):
				bag.select_item(listed.item_instance_id)
				break
		var eat: Button = bag.action_rows.find_child("Eat", true, false) as Button
		if eat != null:
			eat.pressed.emit()
		var eaten: FoodUseResult = bag.supplies.last_food
		check(eat != null and eaten != null and eaten.outcome == FoodUseResult.Outcome.TOO_FULL and _plain(bag.use_feedback.text) == "你已经吃太饱了，再也塞不下任何东西了。", "补给: food.c, too full to eat at birth: " + bag.use_feedback.text)
		check(Array(hud.log_lines()).any(func(line: String) -> bool: return _plain(line) == "你已经吃太饱了，再也塞不下任何东西了。"), "and the log keeps the line")
	else:
		check(not shop.last_purchase.delivered and _money_value() == before and _plain(shop.panel.feedback.text) == "这笔钱凑不整：店家找不开，你也没有合适的零钱，没有付钱。先去钱庄换些碎银或铜钱再来。", "no change for two silvers, and where to get it: " + shop.panel.feedback.text)
	hud.dismiss_current_panel()
	await _settle(tree)
	await MapPlaces.take_passage(tree, inn, SnowWorldDefinitions.INN_EXIT_PORTAL_ID)
	await _settle(tree)
	return check(_session.active_map_id() == &"snow.outdoor", "out again")


## 拜师 柳淳风 and 学 basic unarmed, from his panel.
func _learn(tree: SceneTree, hud: SharedGameplayUI, state: CharacterState) -> bool:
	var map: WorldMapController = _map()
	check(_beside(map, &"snow.schoolhall", &"snow.schoolhall.master.1"), "TEST-ONLY placement in the hall")
	await _settle(tree)
	map = _map()
	var hall: TeacherService = map.service(&"snow.school_compound.schoolhall.master") as TeacherService
	hud.open_current_context()
	if not check(hall.ui != null and hall.ui.panel.visible, "柳淳风's panel: " + map.interaction_title()):
		return false
	hall.ui.apprentice_button.pressed.emit()
	check(hall.ui.is_confirming() and _plain(hall.ui.confirm_text.text).begins_with("拜柳淳风为师，便成为封山剑派的弟子。"), "the first master asks first: " + hall.ui.confirm_text.text)
	hall.ui.confirm_button.pressed.emit()
	if not check(state.family.family_id == &"family.fonxan" and state.apprenticeship.master_teacher_id == &"common.npc.swordsman.master", "apprenticed to 柳淳风"):
		return false
	# The 拜师 card over the world (前两小时 A) would hold world time until 继续.
	hud.life_overlay.go_on()
	var spent: int = state.progression.potential_spent
	# 「学一级」 on 基本拳脚's tile (请教一页 二): a whole level for the plate's price, so the 武学 page
	# below has the skill. TEST-ONLY: the rest the run ends with is settled at once.
	var first: TeachBoard.Tile = TestTeachPage.choose(hall.ui, &"unarmed")
	var price: int = 0 if first == null else first.price
	TestSettle.use()
	check(TestTeachPage.learn_level(hall.ui, &"unarmed"), "「学一级」 under 基本拳脚's tile")
	TestSettle.restore()
	check(price > 0 and state.progression.potential_spent == spent + price and hall.last_learn != null and hall.last_learn.success and _plain(hall.last_lines[0]).begins_with("你向柳淳风请教「基本拳脚」"), "learn.c: a level of unarmed for the plate's price (%d): %s" % [price, hall.last_lines])
	check(state.skills.raw_level(&"unarmed") > 0, "基本拳脚 learnt")
	hud.dismiss_current_panel()
	await _settle(tree)
	# The menu's 武学 page: skills.c's list, and what 打坐 wants with no 内功 known.
	hud._presentation_layout.menu_button.pressed.emit()
	hud.menu.tab_buttons[GameMenu.Tab.MARTIAL_ARTS].pressed.emit()
	var page: MartialArtsPage = hud.martial_arts_page()
	check(page.is_visible_in_tree() and page.chart.entry("skill:unarmed") != null and page.chart.entry("skill:unarmed").status == MartialChart.Status.LEARNED, "武学谱 shows the skill learnt")
	var sitting: MartialPlate = TestArts.sitting(page)
	check(TestArts.dark(sitting) and _plain(sitting.note.text) == "先向师父学一门内功心法，激发了才能打坐。", "打坐 without a 内功 says what it wants: " + TestArts.words(sitting))
	hud.dismiss_current_panel()
	await _settle(tree)
	# Beside 李火狮 by the gate, which stands open with nothing to work (DECISIONS「街门常开」): he is the context.
	check(_beside(map, &"snow.school2", &"snow.school2.fist_trainer.1") and not map.can_operate_door(&"snow.school.gate"), "TEST-ONLY placement beside 李火狮, by the open gate")
	await _settle(tree)
	check(_plain(map.interaction_title()) == "李火狮 · 请教", "the context button offers his lessons, not the gate: " + map.interaction_title())
	var yard: TeacherService = map.service(&"snow.school_compound.school2.fist_trainer") as TeacherService
	hud.open_current_context()
	if check(yard.ui.panel.visible, "李火狮's panel"):
		var level: int = state.skills.raw_level(&"unarmed")
		TestSettle.use() # TEST-ONLY: as above
		check(TestTeachPage.learn_level(yard.ui, &"unarmed"), "「学一级」 under 基本拳脚's tile, beside 李火狮")
		TestSettle.restore()
		check(state.skills.raw_level(&"unarmed") == level + 1 and _plain(yard.last_lines[0]).begins_with("你向李火狮请教「基本拳脚」"), "李火狮 teaches a 封山剑派 student: %s" % [yard.last_lines])
	hud.dismiss_current_panel()
	await _settle(tree)
	return true


## 切磋 with a trainee through the HUD; the spar ends with both standing.
func _spar(tree: SceneTree, hud: SharedGameplayUI, player: WorldPlayerRuntimeState) -> bool:
	var map: WorldMapController = _map()
	check(_beside(map, &"snow.school2", &"snow.school2.trainee.6"), "TEST-ONLY placement in the practice yard")
	await _settle(tree)
	map = _map()
	var trainee: NpcRuntimeState = _npc(map, &"snow.school2.trainee.6")
	map.select_npc(trainee.character_id)
	hud.refresh_live_state()
	if not check(hud.spar_is_enabled(), "切磋 offered on the trainee"):
		return false
	hud.spar_button.pressed.emit()
	var coordinator: CombatEncounterCoordinator = _session.combat_encounter_coordinator()
	if not check(coordinator.has_active_encounter() and coordinator.active_encounter().mode == CombatEncounterMode.Value.SPAR, "fight.c: the trainee accepts a spar"):
		return false
	check(_fight(), "the spar ends")
	check(player.life_status == CharacterRuntimeLifeStatus.Value.ACTIVE and trainee.life_status != CharacterRuntimeLifeStatus.Value.DEAD, "both stand after the spar")
	await _settle(tree)
	_pass(4.0)
	check(not player.busy.is_busy() and OldPineSaveEligibility.inspect(_session).allowed(), "after the fight Save is open")
	# TEST-ONLY: the busy 1 a pickup in a fight leaves (get.c start_busy(1)); no fight
	# here can leave one yet. Save keeps it (owner, 2026-10-17); the heart beat outside
	# the fight wears it off (char.c).
	player.busy.start_busy(1)
	check(OldPineSaveEligibility.inspect(_session).allowed(), "busy does not close Save: it is saved")
	_pass(2.0)
	check(not player.busy.is_busy() and OldPineSaveEligibility.inspect(_session).allowed(), "one beat later busy is gone")
	return true


## 打听 杨掌柜 about 治伤 through the HUD's topic buttons.
func _ask(tree: SceneTree, hud: SharedGameplayUI) -> bool:
	var map: WorldMapController = _map()
	check(_beside(map, &"snow.herbshop", &"snow.herbshop.herbalist.1"), "TEST-ONLY placement in the herbshop")
	await _settle(tree)
	# The HUD meets the new map on its next frame and clears the selection then.
	await _frames(tree, 2)
	map = _map()
	map.select_npc(_npc(map, &"snow.herbshop.herbalist.1").character_id)
	hud.refresh_live_state()
	if not check(hud.ask_is_enabled(), "打听 offered on 杨掌柜"):
		return false
	hud.ask_button.pressed.emit()
	check(hud.ask_topics_shown().map(_plain).has("治伤"), "ask.c lists his topics: %s" % [hud.ask_topics_shown()])
	for button: Node in hud.ask._ask_topics.get_children():
		if _plain((button as Button).text) == "治伤" and not button.is_queued_for_deletion():
			(button as Button).pressed.emit()
	check(_plain(hud.ask_answer_text()).contains("杨掌柜说道："), "he answers: " + hud.ask_answer_text())
	hud.dismiss_current_panel()
	return true


## The crazy dog on the west road kills the player; the gargoyle's lines; back at the temple.
func _die_and_return(tree: SceneTree, player: WorldPlayerRuntimeState) -> bool:
	var map: WorldMapController = _map()
	var carried: Array[StringName] = _carried(player)
	var dog: NpcRuntimeState = _npc(map, &"snow.sroad4.crazy_dog.1")
	# TEST-ONLY: already badly hurt and too busy to strike back, so the dog's first bite
	# decides (a fresh character loses to it about half the time; with one point of kee
	# and a dodge or two they still beat it now and then).
	player.state.vitality.current = 1
	player.busy.start_busy(600)
	check(_beside(map, &"snow.sroad4", &"snow.sroad4.crazy_dog.1"), "TEST-ONLY placement beside the crazy dog")
	map = _map()
	var coordinator: CombatEncounterCoordinator = _session.combat_encounter_coordinator()
	for frame: int in 60:
		await tree.physics_frame
		if coordinator.has_active_encounter():
			break
	if not check(coordinator.has_active_encounter(), "the crazy dog attacks on sight"):
		return false
	check(_fight(), "the fight ends")
	player.busy.restore(0, 0)
	var flow: PlayerLifeFlow = _session.player_life_flow()
	if not check(player.life_status == CharacterRuntimeLifeStatus.Value.DEAD and flow.is_active(), "killed by the dog"):
		return false
	check(not OldPineSaveEligibility.inspect(_session).allowed(), "no Save while dead")
	var corpse: CorpseState = null
	for candidate: CorpseState in map.corpse_states():
		if candidate.victim_character_id == player.character_id:
			corpse = candidate
	check(corpse != null and _session.inventory_state().direct_children(ContainmentEndpoint.new(ContainmentEndpoint.Kind.ITEM, corpse.corpse_item_instance_id)) == carried, "everything carried lies in the corpse on the west road")
	# 继续 on the death card: a ghost at 鬼门关, where the white gargoyle's five lines end at the temple.
	_session.continue_after_death()
	await tree.physics_frame
	check(player.state.ghost and _session.active_map_id() == DeathWorldDefinitions.MAP_ID and not flow.is_active(), "a ghost at 鬼门关")
	_session.world_map_of(DeathWorldDefinitions.MAP_ID).npc_life._advance_ambience(0.0)
	for second: int in 60:
		if not player.state.ghost:
			break
		_pass(1.0)
	await tree.physics_frame
	check(player.life_status == CharacterRuntimeLifeStatus.Value.ACTIVE and _zone() == &"snow.temple", "reincarnated at the temple")
	# The ghost's own heal_up() may have given back a point or two while the gargoyle talked.
	check(player.state.vitality.current < 10 and player.state.vitality.effective == player.state.vitality.maximum and dog.life_status == CharacterRuntimeLifeStatus.Value.ACTIVE, "with little kee and full effective kee; the dog lives")
	await _settle(tree)
	return check(OldPineSaveEligibility.inspect(_session).allowed(), "Save open again")


## South on foot from the temple to Old Pine; the slope bandits attack and are beaten;
## the short sword taken from a corpse. Returns its item id.
func _old_pine_loot(tree: SceneTree, hud: SharedGameplayUI, player: WorldPlayerRuntimeState) -> StringName:
	check(await MapPlaces.take_passage(tree, _map(), &"snow.temple.south"), "out of the temple onto the path")
	await _settle(tree)
	var snow: WorldMapController = _map()
	check(_zone() == &"snow.eroad1" and snow.map_id() == &"snow.outdoor", "out of the temple's south door")
	check(await MapPlaces.drive_through(tree, snow, [&"snow.eroad2", &"snow.eroad3"]), "up the path east")
	check(_zone() == &"snow.eroad3", "along the east road")
	await MapPlaces.take_passage(tree, snow, &"snow.eroad3.south")
	await _settle(tree)
	if not check(_session.active_map_id() == OldPineWorldDefinitions.OUTDOOR_MAP_ID, "eroad3 south into Old Pine"):
		return &""
	var forest: WorldMapController = _map()
	# TEST-ONLY: the strength to beat three bandits (a new character cannot). The max
	# kee survives Continue (race/human.c at login: 100 + max_force / 4).
	player.state.progression.combat_experience = 1000000
	player.state.recovery.inner_force.maximum = 39600
	player.state.vitality = CharacterResourceState.new(10000, 10000, 10000)
	var bandits: Array[NpcRuntimeState] = forest.npc_runtimes().slice(0, 3)
	var bandit: WorldCharacterBody2D = forest.runtime_body_for_character(bandits[0].character_id)
	forest.player_body.global_position = bandit.global_position + Vector2(0, 40)
	player.set_world_location(forest.location_for_zone(&"oldpine.outdoor.slope"))
	var coordinator: CombatEncounterCoordinator = _session.combat_encounter_coordinator()
	for frame: int in 60:
		await tree.physics_frame
		if coordinator.has_active_encounter():
			break
	if not check(coordinator.has_active_encounter(), "the bandits attack on sight"):
		return &""
	check(_fight(), "the fight with the bandits ends")
	await _settle(tree)
	var corpse: CorpseState = null
	for candidate: CorpseState in forest.corpse_states():
		if candidate.victim_character_id == bandits[0].character_id:
			corpse = candidate
	if not check(player.life_status == CharacterRuntimeLifeStatus.Value.ACTIVE and corpse != null, "the bandit lies dead"):
		return &""
	forest.player_body.global_position = forest.corpse_view_for(corpse.corpse_item_instance_id).global_position + Vector2(0, 30)
	await _settle(tree)
	check(forest.select_corpse(corpse.corpse_item_instance_id), "select the corpse")
	hud.refresh_live_state()
	hud.open_loot_button.pressed.emit()
	var sword: StringName = &""
	for row: WorldItemRowProjection in hud.loot_rows():
		if _plain(row.display_name) == "短剑":
			sword = row.item_instance_id
	if not check(hud.loot_is_open() and not sword.is_empty(), "拾取 lists the short sword: %s" % [hud.loot_rows().map(func(row: WorldItemRowProjection) -> String: return row.display_name)]):
		return &""
	var taken: CorpseLootTransferResult = forest.take_selected_loot_item(sword)
	check(taken.succeeded and _carried(player).has(sword), "get.c: the short sword taken")
	hud.dismiss_current_panel()
	await _settle(tree)
	_pass(4.0)
	return sword


## North back to Snow on foot; 卖断 the short sword at the Hockshop.
func _sell(tree: SceneTree, hud: SharedGameplayUI, sword: StringName) -> bool:
	var forest: WorldMapController = _map()
	check(_place(forest, &"oldpine.outdoor.north_approach", forest.resolve_spawn_marker(SnowOldPineConnectionDefinitions.NORTH_ENTRY_SPAWN_ID).global_position), "TEST-ONLY placement at the north approach")
	await _settle(tree)
	await _walk_until_map(tree, "move_up", &"snow.outdoor")
	if not check(_session.active_map_id() == &"snow.outdoor" and _zone() == &"snow.eroad3", "north from Old Pine back to eroad3"):
		return false
	var map: WorldMapController = MapPlaces.enter(_session, &"snow.hockshop", &"snow.hockshop.hockshop_entry")
	await _settle(tree)
	var counter: HockshopService = map.service(&"snow.hockshop.counter") as HockshopService
	var spot: Vector2 = MapPlaces.service_spot(map, &"snow.hockshop.counter")
	check(_place(map, &"snow.hockshop", spot) and counter.in_reach(), "TEST-ONLY placement at the Hockshop counter (its own map)")
	await _settle(tree)
	var before: int = _money_value()
	hud.open_current_context()
	check(counter.panel.visible, "丰登当铺's panel")
	counter.select_item(sword)
	check(_plain(counter.panel.selection.text) == "短剑 · 未装备", "the sword by its name, no item ID: " + counter.panel.selection.text)
	counter.panel.value_button.pressed.emit()
	var price: int = 0 if counter.last_valuation == null else counter.last_valuation.actual_payout
	check(price > 0, "hockshop.c 估价 the short sword: %d coins" % price)
	counter.panel.sell_button.pressed.emit()
	counter.panel.confirm_button.pressed.emit()
	check(counter.last_sell != null and counter.last_sell.outcome == HockshopSellResult.Outcome.SOLD and not _session.inventory_state().is_registered(sword), "卖断: the sword is gone")
	check(_money_value() == before + price, "paid what it was valued at")
	hud.dismiss_current_panel()
	await _settle(tree)
	return true


## Pause → Save; a fresh shell's Continue restores the exact state.
func _save_and_continue(tree: SceneTree, profile: GameSaveStorageProfile, files: ShellTests.MemoryFiles) -> void:
	var hud: SharedGameplayUI = _session.shared_ui()
	hud.open_messages()
	await _frames(tree, 3)
	var rows := hud.combat_log.find_children("Line", "RichTextLabel", true, false)
	var latest: MessageLedger.Entry = hud.combat_log.entries[-1]
	var body := latest.line if latest.place.is_empty() else latest.description
	check(hud.combat_log.is_visible_in_tree() and hud.combat_log.size.y >= 300.0 and not rows.is_empty() and (rows[-1] as RichTextLabel).get_parsed_text() == body, "消息 shows the log, up to its last line")
	hud.dismiss_current_panel()
	await _settle(tree)
	check(_shell.request_pause(), "Pause")
	var before: GameSaveSnapshot = Work.capture(_session)
	if not check(before != null, "the whole journey captures"):
		return
	var encoded: String = GameSaveJsonCodec.encode(before).text
	check(_shell.request_save_from_pause(), "Save")
	await _frames(tree, 3)
	check(_shell.last_result().succeeded() and not files.files.is_empty(), "the save is written")
	var old_session: WeakRef = weakref(_session)
	_session = null
	_shell.free()
	await _frames(tree, 3)
	check(old_session.get_ref() == null, "the old session is gone")
	_shell = _new_shell(profile, files)
	tree.root.add_child(_shell)
	await _frames(tree, 3)
	check(_shell.request_continue_from_menu(), "Continue from the menu")
	for frame: int in 120:
		await tree.process_frame
		_session = _shell.runtime_host().current_session()
		if _session != null:
			break
	_session = _shell.runtime_host().current_session()
	if not check(_session != null, "Continue installs the journey"):
		return
	_session.set_process(false)
	var after: GameSaveSnapshot = Work.capture(_session)
	var after_text: String = "" if after == null else GameSaveJsonCodec.encode(after).text
	check(after != null and after_text == encoded, "Continue restores the exact state%s" % _first_difference(encoded, after_text))
	var state: CharacterState = _session.player_runtime().state
	check(state.family.family_id == &"family.fonxan" and state.apprenticeship.master_teacher_id == &"common.npc.swordsman.master", "still 柳淳风's apprentice")
	check(_session.active_map_id() == &"snow.hockshop_house" and _zone() == &"snow.hockshop", "standing in the Hockshop")
	var corpses: int = 0
	for map: WorldMapController in _session.world_maps():
		corpses += map.corpse_states().size()
	check(corpses >= 2, "the player's corpse on the west road and the bandits' in Old Pine: %d" % corpses)
	_finished = true


# --- Helpers -----------------------------------------------------------------------

## Passes world time as _process does each frame (one-second steps).
func _pass(seconds: float) -> void:
	var left: float = seconds
	while left > 0.0:
		_session._process(minf(1.0, left))
		left -= 1.0


## Runs the active fight on world time; false when it outlives ten minutes or aborts.
func _fight() -> bool:
	var coordinator: CombatEncounterCoordinator = _session.combat_encounter_coordinator()
	for second: int in 600:
		if not coordinator.has_active_encounter():
			break
		_pass(1.0)
	return not coordinator.has_active_encounter() and CombatEncounterCoordinator.take_aborted_total() == 0


func _walk_until_map(tree: SceneTree, action: String, map_id: StringName) -> void:
	Input.action_press(action)
	for frame: int in 400:
		if _session.active_map_id() == map_id:
			break
		await tree.physics_frame
	Input.action_release(action)
	await _settle(tree)


func _settle(tree: SceneTree) -> void:
	for frame: int in 3:
		await tree.physics_frame


func _frames(tree: SceneTree, count: int) -> void:
	for frame: int in count:
		await tree.process_frame


func _map() -> WorldMapController:
	return _session.active_map() as WorldMapController


func _zone() -> StringName:
	return _session.player_runtime().world_location().zone_id


## The player's money in coins (std/money.c: a silver is 100 coins, a gold 10000).
func _money_value() -> int:
	var context: MoneyInventoryContext = Finance.session_context(_session)
	return (
		Finance.amount(context, CurrencyDenomination.Value.COIN)
		+ 100 * Finance.amount(context, CurrencyDenomination.Value.SILVER)
		+ 10000 * Finance.amount(context, CurrencyDenomination.Value.GOLD)
	)


func _carried(player: WorldPlayerRuntimeState) -> Array[StringName]:
	return _session.inventory_state().direct_children(ContainmentEndpoint.new(ContainmentEndpoint.Kind.CHARACTER, player.character_id))


func _npc(map: WorldMapController, point: StringName) -> NpcRuntimeState:
	for npc: NpcRuntimeState in map.npc_runtimes():
		if npc.spawn_point_id == point:
			return npc
	return MapPlaces.npc_at(_session, point)


## Next to the marker `point_id` in `zone_id`, where a save could hold the player.
func _beside(map: WorldMapController, zone_id: StringName, point_id: StringName) -> bool:
	# On the zone's own map (a building's, since the remap): handed off there first.
	if map.map_id() != MapPlaces.map_of(zone_id):
		map = MapPlaces.enter(_session, zone_id, point_id)
		if map == null:
			return false
	var marker: WorldSpawnMarker2D = map.resolve_spawn_marker(point_id)
	if marker == null:
		return false
	for offset: Vector2 in [Vector2(0, 48), Vector2(48, 0), Vector2(-48, 0), Vector2(0, -48), Vector2(40, 40), Vector2(-40, 40)]:
		if MapPlacementValidator.is_valid_character_position(map, zone_id, marker.global_position + offset):
			return _place(map, zone_id, marker.global_position + offset)
	return false


func _place(map: WorldMapController, zone_id: StringName, at: Vector2) -> bool:
	map.runtime_player_body().global_position = at
	return _session.player_runtime().set_world_location(map.location_for_zone(zone_id))


## Where two save texts first differ, for the check's message ("" when equal).
static func _first_difference(expected: String, actual: String) -> String:
	if expected == actual:
		return ""
	var at: int = 0
	while at < expected.length() and at < actual.length() and expected[at] == actual[at]:
		at += 1
	return ": first difference at %d (of %d / %d): expected …%s… got …%s…" % [at, expected.length(), actual.length(), expected.substr(maxi(0, at - 120), 240), actual.substr(maxi(0, at - 120), 240)]
