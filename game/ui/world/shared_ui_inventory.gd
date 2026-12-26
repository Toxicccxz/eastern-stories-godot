class_name SharedUiInventory
extends RefCounted
## The 背包 and 拾取 panels: what they show, and what the player does with a carried
## thing (inspect, give, drop, put, play, apply, pour, take out, dissolve, scribe, attach,
## hang, wield, wear), with the questions some of them ask first. Code moved from
## SharedGameplayUI as it was; the HUD is `_ui`.

# TRANSLATORS: asked before 化尸粉 dissolves a corpse that still holds things (dust.c destructs it whole): {name} whose corpse, {count} how many things are in it.
const DISSOLVE_WARNING: String = "化尸粉会把{name}连同里面的 {count} 件物品一起化成一滩黄水，化掉的东西再也找不回来。\n确定要化掉吗？"
# TRANSLATORS: asked before the rope's 上吊 (rope.c hang_self(): die()): the character dies as in a fight.
const HANG_WARNING: String = "把绳子往脖子上一套，就是寻死：你会就此死去，和战死一样付出死亡的代价。\n确定要上吊吗？"
# TRANSLATORS: asked before 画符 (scribe.c, haunt.c) when its 40 神 ({sen}) would leave the player below zero: they faint.
const SCRIBE_FAINT_WARNING: String = "画这道符要耗去 {sen} 点神，你现在撑不住，会当场昏过去。\n确定要画吗？"
# TRANSLATORS: asked before 画符 (scribe.c) when the drop of blood it is drawn in (1 point of 气 off its effective value) would kill the badly wounded player.
const SCRIBE_DEATH_WARNING: String = "你伤得太重了：画符要咬破手指流血，这一点血就会要了你的命。\n确定要画吗？"
# TRANSLATORS: asked before a 僵尸追魂符 sends the player's zombie ({zombie}) after their own master ({master}): its kill counts as the player's (killer_reward()). {family}, {score}, {next} as in the 攻击 question.
const HAUNT_MASTER_WARNING: String = "{master}是你的师父。{zombie}会追杀{master}，它若得手，就算你弑师，等同背叛师门：\n· 被逐出{family}，门派、师父和称号都没有了。\n· 综合评价清零（现在是 {score}）。\n· 背叛师门的次数变成 {next} 次。\n确定要贴上这道符吗？"
## Owner (modern fixes II): giving away what the player has equipped, or a large sum
## (GIVE_MONEY_ASK_AT 文 or more), is asked first; give.c asks nothing. An NPC that
## takes bets or donations (the 宝官, the 功德箱's keeper) is not asked about money.
const GIVE_MONEY_ASK_AT: int = 10000
# TRANSLATORS: asked before 给 (give.c) of an item the player has equipped ({item}) to an NPC ({npc}).
const GIVE_EQUIPPED_WARNING: String = "{item}正装备在你身上。确定把它送给{npc}吗？送出去的东西一般就要不回来了。"
# TRANSLATORS: asked before 给 (give.c) of a large sum ({money}, e.g. 三两黄金) to an NPC ({npc}).
const GIVE_MONEY_WARNING: String = "确定把{money}送给{npc}吗？送出去的钱一般就要不回来了。"
## DECISIONS「多给先问」: an NPC that takes money for something (a toll, a fee, a price) keeps all
## of what is handed over, however much more than it asked (give.c destructs the money): more
## than it asks is asked first, with both sums (NpcObjectRule.money_over()).
# TRANSLATORS: asked before 给 of more money ({given}, e.g. 37两银子) than the NPC ({npc}) asks ({sum}, e.g. 5两银子); the NPC keeps all of it.
const GIVE_OVER_WARNING: String = "{npc}只要{sum}，你给的是{given}：多出来的不会找还。\n确定都给吗？"
# TRANSLATORS: the same when the player has paid part before ({paid}) and only {sum} is still owed (the 军营's 大队长 takes his thirty taels in parts).
const GIVE_OVER_OWED_WARNING: String = "你已经交过{paid}，{npc}那里只差{sum}了，你给的是{given}：多出来的不会找还。\n确定都给吗？"
## The other side of money starting at one on the 给予 page: too little, where the NPC answers
## too little by more than handing it back (NpcObjectRule.money_short(): the 卧龙岗强盗 attacks,
## 沈万年 will not deal again). Said without the sum: the NPC may not have named it.
# TRANSLATORS: shown before 给 of money ({given}, e.g. 1两黄金) that is less than the NPC ({npc}) asks, when the NPC answers too little by turning on the giver (attacks, or will not deal again). The sum asked is not said.
const GIVE_SHORT_WARNING: String = "{given}不够数：{npc}不会收，还会翻脸。\n确定只给这么多吗？"
## A gift the NPC answers with its recruit (d/city/npc/chen.c: 陈剑秋's letter) is asked first
## (owner, 京师 plan): the rule's own question, or, when a 拜师 request already waits on the NPC
## and it would take the player at once, the 拜师 question that change asks.
# TRANSLATORS: asked before a gift ({item}) to a master ({npc}) who will take the player as apprentice at once; {warning} is the 拜师 question (betrayal, first master or change of master).
const GIVE_RECRUITS_AT_ONCE: String = "{npc}收下{item}，就会当场收你为徒。\n{warning}"

## DECISIONS「任务物品不丢」: drop.c destructs what is worth nothing at once; the 背包 asks first.
# TRANSLATORS: asked before 丢下 of a thing worth nothing ({item}), which drop.c destructs at once.
const DROP_WORTHLESS_WARNING: String = "{item}不值钱，丢在地上就没人会注意它——丢下就再也找不回来了。\n确定要丢下吗？"

var _ui: SharedGameplayUI
## The rows show_inventory() opens the 背包 page with.
var _opening_rows: Array[PlayerInventoryRowProjection] = []
## 给予's page in the interaction popup.
var give_panel: GivePanel

# The HUD's authorities, read as SharedGameplayUI reads them.
var _session: WorldSessionController:
	get: return _ui._session
var _presentation_layout: SharedGameplayLayout:
	get: return _ui._presentation_layout
var _player: WorldPlayerRuntimeState:
	get: return _ui._player


func _init(ui: SharedGameplayUI) -> void:
	_ui = ui


func show_loot(title: String, rows: Array[WorldItemRowProjection]) -> void:
	close_inventory()
	_ui.loot_panel.show_loot(title, rows)
	_presentation_layout.open_panel(title, _ui.loot_panel)
	_presentation_layout.refresh_rows()


func close_loot() -> void:
	if _ui.loot_panel != null:
		_ui.loot_panel.close_loot()


func loot_is_open() -> bool:
	return _ui.loot_panel != null and _ui.loot_panel.is_open()


func loot_rows() -> Array[WorldItemRowProjection]:
	return [] if _ui.loot_panel == null else _ui.loot_panel.visible_rows()


## The menu on its 背包 page with these rows, filled once (a second fill in the same
## frame would leave the freed rows beside the new ones).
func show_inventory(rows: Array[PlayerInventoryRowProjection]) -> void:
	if _ui.menu.is_presented() and _ui.menu.current_tab() == GameMenu.Tab.INVENTORY:
		fill_inventory(rows)
		return
	_opening_rows = rows
	_ui.menu.open(GameMenu.Tab.INVENTORY)
	_opening_rows = []


## The 背包 page was shown: the rows show_inventory() was given, else the player's.
func fill_shown_page() -> void:
	if not _opening_rows.is_empty():
		fill_inventory(_opening_rows)
	elif _session != null and _session.is_initialized():
		fill_inventory(_session.player_inventory_rows())


## The 背包 page's rows and what each row may do here (a container or corpse in reach, the
## selected NPC a 符 would name), without opening anything. 给 is the NPC's 给予 page.
func fill_inventory(rows: Array[PlayerInventoryRowProjection]) -> void:
	close_loot()
	var map: WorldMapController = (_session.active_map() as WorldMapController) if _session != null else null
	var container: String = ""
	if map != null and map.can_handle_items():
		var container_id: StringName = map.container_in_reach()
		if not container_id.is_empty():
			container = map.floor_item_view(container_id).display_name
	_ui.inventory_panel.set_handling_targets(container)
	_ui.inventory_panel.set_burden(_burden_percent())
	_ui.inventory_panel.set_wearer("" if _ui._player == null else PersonPortraits.player_id(String(_ui._player.state.gender)))
	_ui.inventory_panel.set_dissolvable_corpse(map.dissolvable_corpse_name() if map != null and map.can_handle_items() else "")
	# scribe.c on a paper for the selected NPC; attach.c on the zombie here.
	var scribed: NpcRuntimeState = map.scribable_npc() if map != null and map.can_handle_items() else null
	var carrier: NpcRuntimeState = map.sheet_carrier() if map != null and map.can_handle_items() else null
	_ui.inventory_panel.set_spell_targets("" if scribed == null else scribed.definition().display_name, "" if carrier == null else carrier.definition().display_name)
	var pour_targets: Array = []
	if map != null and map.can_handle_items():
		for id: StringName in map.pour_targets():
			var held: ItemInstance = map.item_instance_index().resolve(id)
			var content: ItemContentDefinition = null if held == null else GameContent.catalog().item(held.item_definition_id)
			if content != null:
				pour_targets.append([id, content.display_name])
	_ui.inventory_panel.set_pour_targets(pour_targets)
	_ui.inventory_panel.show_inventory(rows)
	_ui.menu.refresh_rows()


func close_inventory() -> void:
	if _ui.inventory_panel != null:
		_ui.inventory_panel.close_inventory()


func inventory_is_open() -> bool:
	return _ui.inventory_panel != null and _ui.inventory_panel.is_open()


func inventory_rows() -> Array[PlayerInventoryRowProjection]:
	return [] if _ui.inventory_panel == null else _ui.inventory_panel.visible_rows()


func show_inventory_inspection(row: PlayerInventoryRowProjection) -> void:
	if _ui.inventory_panel != null:
		_ui.inventory_panel.show_inspection(row)


func open_inventory() -> void:
	if _session.portable_inventory_available():
		show_inventory(_session.player_inventory_rows())


## 吃 / 喝 / 装水 from the 背包: what food.c / liquid.c said goes to the log as well as under
## the actions (it stays findable once the thing is used up), and the rows refresh.
func supplies_used(line: String) -> void:
	if not line.is_empty():
		var lines: Array[String] = []
		lines.assign(line.split("\n"))
		_ui.message_log.append_log_lines(lines)
	open_inventory()


## 吃 and 喝 from the 背包's item read (owner, 2026-11-04: 随身补给 folded into it).
func initialize_supplies() -> void:
	if _ui.inventory_panel != null and _session != null:
		_ui.inventory_panel.supplies = HeldSupplies.new(_session)


## inventory.c: (int)query_encumbrance() * 100 / (int)query_max_encumbrance(); -1 when
## there is no player to weigh.
func _burden_percent() -> int:
	if _session == null or not _session.is_initialized() or _player == null or _player.maximum_encumbrance <= 0:
		return -1
	var carried: int = _session.inventory_state().contents_weight(ContainmentEndpoint.new(ContainmentEndpoint.Kind.CHARACTER, _player.character_id))
	@warning_ignore("integer_division")
	return carried * 100 / _player.maximum_encumbrance


func give_item(id: StringName, amount: int) -> void:
	var map := _session.active_map() as WorldMapController
	if map == null:
		return
	var warning: String = _give_warning(map, id, amount)
	if warning.is_empty():
		map.give_to_selected(id, amount)
		return
	var give: Callable = func() -> void:
		map.give_to_selected(id, amount)
	# The question closes once the gift can no longer be made: the NPC walked away or is
	# no longer selected, the thing is gone, or the player cannot handle items now.
	var npc_id: StringName = map.selected_character_id()
	var still_valid: Callable = func() -> bool:
		return (
			_session.active_map() == map and map.selected_character_id() == npc_id
			and map.can_handle_items() and map.selected_npc_takes_gifts() and _carries(id)
		)
	# 取消 goes back to the 背包 the question came from.
	_ui.questions.ask_danger(warning, "确定送出", give, still_valid, open_inventory)


## 给予 in the interaction popup (owner, 2026-10-17; DECISIONS「说话和交互」): its page lists
## what the player carries to tick; the 背包's questions show as warnings above 确认给予,
## which closes the popup and gives the ticked things one by one.
func open_give() -> void:
	var map := _session.active_map() as WorldMapController
	if map == null or not _session.portable_inventory_available() or not map.can_handle_items() or not map.selected_npc_takes_gifts():
		return
	if give_panel == null:
		give_panel = GivePanel.new()
		give_panel.hide()
		_presentation_layout.holding.add_child(give_panel)
		give_panel.picks_changed.connect(_warn_gifts)
		give_panel.confirmed.connect(_give_picked)
	give_panel.reset()
	give_panel.fill(_session.player_inventory_rows())
	var npc_id: StringName = map.selected_character_id()
	var still_valid: Callable = func() -> bool:
		return _session.active_map() == map and map.selected_character_id() == npc_id and map.can_handle_items() and map.selected_npc_takes_gifts()
	# TRANSLATORS: the 给予 page's title: {npc} whom the player gives to.
	_presentation_layout.open_panel(tr("给予 · {npc}").format({"npc": tr(map.selected_npc().definition().display_name)}), give_panel, still_valid)


## The ticked gifts' questions (an equipped thing, a large sum, a letter that recruits at
## once), as the warnings above 确认给予.
func _warn_gifts() -> void:
	var map := _session.active_map() as WorldMapController
	if map == null or give_panel == null:
		return
	var warnings: PackedStringArray = []
	for pick: Array in give_panel.picks():
		var warning: String = _give_warning(map, pick[0], pick[1])
		if not warning.is_empty():
			warnings.append(warning)
	give_panel.show_warning("\n".join(warnings))


## 确认给予: the popup closes, then each ticked thing is given (give.c, one by one, in the
## list's order) while the NPC still takes gifts: one that walked off or turned on the
## player gets no more.
func _give_picked(picks: Array) -> void:
	var map := _session.active_map() as WorldMapController
	if map == null:
		return
	if _ui.interaction_open():
		_presentation_layout.close_frame()
	for pick: Array in picks:
		if not map.can_handle_items() or not map.selected_npc_takes_gifts():
			break
		if _carries(pick[0]):
			map.give_to_selected(pick[0], pick[1])


func _carries(id: StringName) -> bool:
	for row: PlayerInventoryRowProjection in _session.player_inventory_rows():
		if row.item_instance_id == id:
			return true
	return false


func _give_warning(map: WorldMapController, id: StringName, amount: int) -> String:
	var npc: NpcRuntimeState = map.selected_npc()
	if npc == null:
		return ""
	for row: PlayerInventoryRowProjection in _session.player_inventory_rows():
		if row.item_instance_id != id:
			continue
		var content: ItemContentDefinition = GameContent.catalog().item(row.item_definition_id)
		if content == null:
			return ""
		var npc_name: String = tr(npc.definition().display_name)
		var rule: NpcObjectRule = map.gift_rule_for_selected(id, amount)
		if rule != null and not rule.ask.is_empty():
			return _ask_before_gift(rule, npc, content)
		if row.equipment_slot != PlayerInventoryRowProjection.EquipmentSlot.NONE:
			return tr(GIVE_EQUIPPED_WARNING).format({"item": tr(content.display_name), "npc": npc_name})
		var given: int = amount if amount > 0 else row.amount
		# More than they ask: said with both sums, whatever the sum (it says more than the plain
		# question about a large one below).
		var over: NpcObjectRule.Over = map.gift_over_for_selected(id, amount)
		if over != null:
			var sums: Dictionary = {"npc": npc_name, "sum": _sum_text(over.sum), "given": HeldItemFacts.counted(content, given), "paid": _sum_text(over.paid)}
			return tr(GIVE_OVER_OWED_WARNING if over.paid > 0 else GIVE_OVER_WARNING).format(sums)
		# Too little, and they would turn on the giver for it.
		if map.gift_short_for_selected(id, amount):
			return tr(GIVE_SHORT_WARNING).format({"npc": npc_name, "given": HeldItemFacts.counted(content, given)})
		var takes_money: bool = npc.definition().dealings().object_rules.any(
			func(each: NpcObjectRule) -> bool: return each.effect in NpcObjectRule.EFFECTS
		)
		if content.currency_base_value > 0 and not takes_money and given * content.currency_base_value >= GIVE_MONEY_ASK_AT:
			return tr(GIVE_MONEY_WARNING).format({"money": HeldItemFacts.counted(content, given), "npc": npc_name})
		return ""
	return ""


## `value` 文 in the largest money that divides it, as a stack of it is counted (五两银子, 二文钱).
static func _sum_text(value: int) -> String:
	for denomination: CurrencyDenomination.Value in [CurrencyDenomination.Value.GOLD, CurrencyDenomination.Value.SILVER, CurrencyDenomination.Value.COIN]:
		var money: ItemContentDefinition = GameContent.catalog().currency_item(denomination)
		if money != null and money.currency_base_value > 0 and value % money.currency_base_value == 0:
			@warning_ignore("integer_division")
			return HeldItemFacts.counted(money, value / money.currency_base_value)
	return str(value)


func _ask_before_gift(rule: NpcObjectRule, npc: NpcRuntimeState, content: ItemContentDefinition) -> String:
	var master: NpcDefinition = npc.definition()
	var teaching: NpcTeaching = master.teaching()
	var family: FamilyDefinition = null if teaching == null else GameContent.catalog().family(teaching.family_id)
	if rule.recruit and family != null and _player.apprenticeship_request.recruit_takes_at_once(_player.state, master):
		var change: String = TeacherPanel.family_change_warning(_player, master, tr(family.display_name), _session.quest_condition_test())
		if not change.is_empty():
			return tr(GIVE_RECRUITS_AT_ONCE).format({"npc": tr(master.display_name), "item": tr(content.display_name), "warning": change})
	return tr(rule.ask)


func drop_item(id: StringName, amount: int) -> void:
	var map := _session.active_map() as WorldMapController
	if map == null:
		return
	var before: PlayerInventoryRowProjection = _ui.inventory_panel.action_subject(id)
	if not map.drop_destroys(id):
		_ui.inventory_panel.item_result(before, map.drop_item(id, amount).done())
		return
	var item_name: String = ""
	for row: PlayerInventoryRowProjection in _session.player_inventory_rows():
		if row.item_instance_id == id:
			var content: ItemContentDefinition = GameContent.catalog().item(row.item_definition_id)
			item_name = "" if content == null else tr(content.display_name)
	# 取消 goes back to the 背包 the question came from; so does 确定丢下, on the row below.
	_ui.questions.ask_danger(tr(DROP_WORTHLESS_WARNING).format({"item": item_name}), "确定丢下", _drop_now.bind(id, amount, _neighbour(id), before), func() -> bool: return _carries(id), _back_to.bind(id))


## The 丢下 asked about, on whichever map the player stands on by then; the 背包 opens again
## where it was (its section, the row that took the dropped one's place), to drop the next.
func _drop_now(id: StringName, amount: int, next: StringName, before: PlayerInventoryRowProjection) -> void:
	var map := _session.active_map() as WorldMapController
	if map == null:
		return
	var result: ItemHandlingResult = map.drop_item(id, amount)
	_back_to(id if _carries(id) else next)
	_ui.inventory_panel.item_result(before, result.done())


## The row beside `id` in the section shown (below it, else above): read once `id` is gone.
func _neighbour(id: StringName) -> StringName:
	var rows: Array[PlayerInventoryRowProjection] = [] if _ui.inventory_panel == null else _ui.inventory_panel.listed_rows()
	var at: int = rows.find_custom(func(row: PlayerInventoryRowProjection) -> bool: return row.item_instance_id == id)
	if at < 0 or rows.size() < 2:
		return &""
	return rows[at + 1 if at + 1 < rows.size() else at - 1].item_instance_id


## The 背包 again, reading `id` (empty: the panel's own pick).
func _back_to(id: StringName) -> void:
	open_inventory()
	if not id.is_empty() and inventory_is_open() and _carries(id):
		_ui.inventory_panel.select_item(id)


func put_item(id: StringName, amount: int) -> void:
	var map := _session.active_map() as WorldMapController
	if map != null:
		var before: PlayerInventoryRowProjection = _ui.inventory_panel.action_subject(id)
		_ui.inventory_panel.item_result(before, map.put_in_container(id, amount).done())


func play_item(id: StringName) -> void:
	var map := _session.active_map() as WorldMapController
	if map != null: map.play_item(id)


func apply_item(id: StringName) -> void:
	var map := _session.active_map() as WorldMapController
	if map != null:
		var before: PlayerInventoryRowProjection = _ui.inventory_panel.action_subject(id)
		_ui.inventory_panel.item_result(before, map.apply_item(id))


func act_with_item(id: StringName) -> void:
	var map := _session.active_map() as WorldMapController
	if map != null: map.act_with_item(id)


func pour_item(id: StringName, container_id: StringName) -> void:
	var map := _session.active_map() as WorldMapController
	if map != null:
		var before: PlayerInventoryRowProjection = _ui.inventory_panel.action_subject(id)
		_ui.inventory_panel.item_result(before, map.pour_into(id, container_id))


func take_out_item(container_id: StringName, id: StringName) -> void:
	var map := _session.active_map() as WorldMapController
	if map != null:
		var before: PlayerInventoryRowProjection = _ui.inventory_panel.action_subject(container_id)
		_ui.inventory_panel.item_result(before, map.take_from_carried_container(container_id, id).done())


func put_into_carried(id: StringName, amount: int, container_id: StringName) -> void:
	var map := _session.active_map() as WorldMapController
	if map != null:
		var before: PlayerInventoryRowProjection = _ui.inventory_panel.action_subject(id)
		_ui.inventory_panel.item_result(before, map.put_in_carried_container(id, amount, container_id).done())


func dissolve_with(id: StringName) -> void:
	var map := _session.active_map() as WorldMapController
	if map == null:
		return
	var count: int = map.dissolvable_corpse_contents()
	var before: PlayerInventoryRowProjection = _ui.inventory_panel.action_subject(id)
	if count == 0:
		_ui.inventory_panel.item_result(before, map.dissolve_selected_corpse(id))
		return
	var dissolve: Callable = func() -> void:
		if map.dissolve_selected_corpse(id):
			open_inventory()
			_ui.inventory_panel.item_result(before, true)
	# 取消 goes back to the 背包 the question came from.
	_ui.questions.ask_danger(tr(DISSOLVE_WARNING).format({"name": map.dissolvable_corpse_name(), "count": count}), "确定化掉", dissolve, Callable(), open_inventory)


## 画符 on a 桃符纸 for the selected NPC; asked first when its cost would kill the player or
## knock them out. 取消 goes back to the 背包.
func scribe_on(id: StringName) -> void:
	var map := _session.active_map() as WorldMapController
	if map == null:
		return
	var warning: String = ""
	if map.scribe_kills():
		warning = tr(SCRIBE_DEATH_WARNING)
	elif map.scribe_knocks_out():
		warning = tr(SCRIBE_FAINT_WARNING).format({"sen": ScribeService.SEN_COST + HauntScribe.SEN_COST})
	if warning.is_empty():
		map.scribe_on(id)
		return
	var scribe: Callable = func() -> void:
		map.scribe_on(id)
	# Asked only when it kills or knocks the player out: dark lacquer.
	_ui.questions.ask_danger(warning, "确定画符", scribe, Callable(), open_inventory)


## 贴符 on the zombie here; asked first when it would go after the player's own master
## (its kill is the player's: 弑师, as 攻击 asks). 取消 goes back to the 背包.
func attach_sheet(id: StringName) -> void:
	var map := _session.active_map() as WorldMapController
	if map == null:
		return
	var target: NpcRuntimeState = map.sheet_target(id)
	var carrier: NpcRuntimeState = map.sheet_carrier()
	if target == null or carrier == null or not PlayerKillerReward.is_own_master(_player.state, target.definition()):
		map.attach_sheet(id)
		return
	var teaching: NpcTeaching = target.definition().teaching()
	var family: FamilyDefinition = GameContent.catalog().family(teaching.family_id)
	var attach: Callable = func() -> void:
		map.attach_sheet(id)
	_ui.questions.ask_danger(tr(HAUNT_MASTER_WARNING).format({
		"master": tr(target.definition().display_name), "zombie": tr(carrier.definition().display_name),
		"family": tr(family.display_name) if family != null else "",
		"score": _player.state.progression.score, "next": _player.state.apprenticeship.betrayer_count + 1,
	}), "确定贴符", attach, Callable(), open_inventory)


## rope.c hang: deadly, so asked first (owner); 取消 goes back to the 背包. Outdoors
## the rope finds nothing to hang from, so there is nothing to ask.
func hang_with(id: StringName) -> void:
	var map := _session.active_map() as WorldMapController
	if map == null:
		return
	if not map.can_hang_here():
		map.hang_with(id)
		return
	var hang: Callable = func() -> void:
		map.hang_with(id)
	_ui.questions.ask_danger(tr(HANG_WARNING), "确定上吊", hang, Callable(), open_inventory)


func wield_item(id: StringName) -> void:
	_equipment_result(id, _session.wield_player_item(id).succeeded)


func unwield_item(id: StringName) -> void:
	_equipment_result(id, _session.unwield_player_item(id).succeeded)


func wear_item(id: StringName) -> void:
	var result: OldPineArmorInteractionResult = _session.wear_player_item(id)
	if result != null and result.outcome == OldPineArmorInteractionResult.Outcome.FEMALE_ONLY:
		# wear.c's line, or the item's own wear() (d/latemoon/obj/skirt.c).
		var item: ItemInstance = _session.item_instance_index().resolve(id)
		var content: ItemContentDefinition = null if item == null else GameContent.catalog().item(item.item_definition_id)
		if content != null and not content.wear_refusal.is_empty():
			_ui.message_log.append_log_lines([tr(content.wear_refusal).strip_edges()])
		else:
			_ui.message_log.append_log_lines([tr("这是女人的衣衫，你一个大男人也想穿，羞也不羞？")])
	_equipment_result(id, result != null and result.succeeded)


func remove_item(id: StringName) -> void:
	_equipment_result(id, _session.remove_player_item(id).succeeded)


## Putting it on or taking it off already has its flight. Only mark a refusal here.
func _equipment_result(id: StringName, accepted: bool) -> void:
	var before: PlayerInventoryRowProjection = _ui.inventory_panel.action_subject(id)
	open_inventory()
	if not accepted:
		_ui.inventory_panel.item_result(before, false)
