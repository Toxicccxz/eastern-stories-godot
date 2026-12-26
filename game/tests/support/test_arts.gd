class_name TestArts
extends RefCounted

## TEST-ONLY: the 武学 page's plates as a player comes to them (DECISIONS「一行一块牌」): the entry
## chosen on the tree, then the plate its card shows, pressed only where it can be.


const Finance := preload("res://tests/runtime/snow_finance_test.gd")


## 「练到 N 级」 on the card of `skill_id`.
static func practice(page: MartialArtsPage, skill_id: StringName) -> MartialPlate:
	_card(page, "skill:%s" % skill_id)
	return page.practice


## 「打坐到 N」 (冥思, 修行) on 内力上限's card; `fill`: the quieter plate that only fills the store.
static func sitting(page: MartialArtsPage, kind: TrainingRun.Kind = TrainingRun.Kind.EXERCISE, fill: bool = false) -> MartialPlate:
	_card(page, "cap:%s" % MartialChart.FORCE_CAP)
	return page.fillings[kind] if fill else page.sittings[kind]


static func press(plate: MartialPlate) -> bool:
	if not lit(plate):
		return false
	plate.plate.pressed.emit()
	return true


static func lit(plate: MartialPlate) -> bool:
	return plate.has_plate() and not plate.plate.disabled


static func dark(plate: MartialPlate) -> bool:
	return plate.has_plate() and plate.plate.disabled


## What it says, for a message: 「打坐到 50」 约半个时辰 | 到 50 是瓶颈，再往上先提高基本内功.
static func words(plate: MartialPlate) -> String:
	if not plate.visible:
		return "no plate, no line"
	var parts: PackedStringArray = []
	if plate.has_plate():
		parts.append("「%s」%s%s" % [plate.plate.text, "" if TestArts.lit(plate) else " (dark)", " " + plate.time.text if plate.time.visible else ""])
	if plate.note.visible:
		parts.append(plate.note.text.replace("\n", " / "))
	return " | ".join(parts)


## `definition_id` put into the pack and into the hand (封山剑法 is practised with a sword).
static func arm(session: WorldSessionController, definition_id: StringName = &"es2:d/snow/obj/bamboo_sword") -> bool:
	var context: MoneyInventoryContext = Finance.session_context(session)
	var item := ItemInstance.new(StringName("test:%s" % String(definition_id).get_file()), definition_id)
	return (
		context.inventory.register_item(item, GameContent.catalog().item(definition_id).own_weight)
		and context.index.register_snapshot(item)
		and context.inventory._apply_reparent(item.item_instance_id, context.endpoint())
		and session.wield_player_item(item.item_instance_id) != null
	)


## The card of `key` as things stand now (a suite changes the player's state under the page).
static func _card(page: MartialArtsPage, key: String) -> void:
	page.refresh()
	page._choose(key)
