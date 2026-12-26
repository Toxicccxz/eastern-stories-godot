class_name PlayerInventoryPanel
extends PanelContainer

const Desk := preload("res://ui/common/desk_art.gd")

## The 背包 (owner, 2026-11-04; its look 背包页, DECISIONS「背包页」): everything carried, laid
## in a lined wooden case (BagCloth). Its sections (InventorySections) are tabs down the left, the
## things of the one shown a list beside them, and the one picked is read on a paper tag
## (BagTag) with what can be done with it there. Moving through the list (a click, keys, pad)
## reads the row under it, as the 百科 does: there is no 观察 button. Every row has the
## thing's small voxel picture, and the one read turns slowly on the tag (VoxelItemLook). What
## is on has a seal on its row and its place beside one's own picture (BagFigure), with
## inventory.c's 负重 at its foot. The coins are the 钱袋 under the list. 给 is not here:
## giving is the NPC's 给予 page.
## This panel owns what is listed, read and asked for; the three parts only show it.

signal wield_requested(item_instance_id: StringName)
signal unwield_requested(item_instance_id: StringName)
signal wear_requested(item_instance_id: StringName)
signal remove_requested(item_instance_id: StringName)
## drop.c and put.c; `amount` 0 hands over the whole object.
signal drop_requested(item_instance_id: StringName, amount: int)
signal put_requested(item_instance_id: StringName, amount: int)
signal play_requested(item_instance_id: StringName)
## apply <item> (snake_drug.c, hurt_drug.c) and dissolve <corpse> with 化尸粉 (dust.c).
signal apply_requested(item_instance_id: StringName)
## The item's own command (ItemContentDefinition.act: bracelet.c pray).
signal act_requested(item_instance_id: StringName)
signal dissolve_requested(item_instance_id: StringName)
signal hang_requested(item_instance_id: StringName)
## pour <powder> in <container> (std/medicine/powder.c do_pour()).
signal pour_requested(item_instance_id: StringName, container_id: StringName)
## get <item> from <a carried container> (cmds/std/get.c).
signal take_out_requested(container_id: StringName, item_instance_id: StringName)
## put <item> in <a carried container> (cmds/std/put.c).
signal put_into_requested(item_instance_id: StringName, amount: int, container_id: StringName)
## scribe haunt on a paper for the selected NPC (scribe.c); attach a 僵尸追魂符 (attach.c).
signal scribe_requested(item_instance_id: StringName)
signal attach_requested(item_instance_id: StringName)
## Something was eaten, drunk or filled from the item read (HeldSupplies): `line` is what
## food.c / liquid.c said; the rows change.
signal supplies_used(line: String)

## Words for the item kinds the inspection names (category, weapon_prop skill_type, armor_type).
const CATEGORY_WORDS: Dictionary[StringName, String] = {
	&"weapon": "武器", &"armor": "防具", &"currency": "钱币", &"food": "食物", &"liquid": "饮品", &"misc": "杂物",
}
const WEAPON_WORDS: Dictionary[StringName, String] = {
	&"sword": "剑", &"blade": "刀", &"axe": "斧", &"hammer": "锤", &"dagger": "匕首", &"staff": "杖",
	&"stick": "棍", &"whip": "鞭", &"throwing": "暗器",
}
const ARMOR_WORDS: Dictionary[StringName, String] = {
	&"cloth": "衣服", &"armor": "铠甲", &"surcoat": "外衣", &"boots": "靴子", &"shield": "盾牌", &"head": "头部",
	&"neck": "颈部", &"wrists": "手腕", &"finger": "手指", &"hands": "手部", &"waist": "腰部", &"feet": "脚部",
}
## A row's picture, in pixels.
const ICON_SIZE: int = 36
## The 钱袋's key where a row's item id would be.
const PURSE: StringName = &"#purse"
## The comparison with what is on, when the picked thing is better or worse.
const BETTER := Color("9fd38a")
const WORSE := UiPalette.WARNING
# TRANSLATORS: 背包 row seal for what is in hand. Drawn only if ONE square-script character (汉字, かな, 한글: 佩); else write a word (held) and the seal is plain.
const SEAL_HELD: String = "佩"
# TRANSLATORS: 背包 row seal for what is worn. Drawn only if ONE square-script character (汉字, かな, 한글: 穿); else write a word (worn) and the seal is plain.
const SEAL_WORN: String = "穿"
## The room a row keeps at its end for the seal.
const SEAL_ROOM: float = 36.0

static var _sealed_boxes: Dictionary[String, StyleBox] = {}

## The page: the cloth and what lies on it.
var cloth: BagCloth
var section_bar: BoxContainer
var row_container: VBoxContainer
## The rows' scroll; hidden while the section has nothing, so its empty line stands at the top.
var row_scroll: ScrollContainer
var empty_label: Label
var purse_button: Button
var burden_label: Label
## The item read's tag beside the list.
var inspect_well: BagTag
var detail_scroll: ScrollContainer
var model_mount: CenterContainer
var item_title: Label
var inspect_text: RichTextLabel
var compare_label: Label
var action_rows: VBoxContainer
## What the last 吃 / 喝 / 装水 said; it stays while the same thing is read.
var use_feedback: Label

var section_buttons: Array[Button] = []
## The listed rows' buttons by item id.
var row_buttons: Dictionary[StringName, Button] = {}
## 吃 and 喝 from the item read; null outside a session (layout tests).
var supplies: HeldSupplies
## The rows' pictures; null outside a session (layout tests): rows go without.
var icons: ItemIcons:
	set(value):
		if icons != null and icons.icon_ready.is_connected(_on_icon_ready):
			icons.icon_ready.disconnect(_on_icon_ready)
		icons = value
		if icons != null:
			icons.icon_ready.connect(_on_icon_ready)
		if cloth != null:
			cloth.figure.icons = value
## The item read, turning.
var model_view: ItemModelView

## Everything carried directly, coins included, in carried order.
var _rows: Array[PlayerInventoryRowProjection] = []
## The section's rows in list order.
var _shown: Array[PlayerInventoryRowProjection] = []
var _section: int = InventorySections.Section.ALL
## The item read (an item id, PURSE, or "" none); it stays while it is carried.
var _selected: StringName = &""
## The item the 吃 / 喝 line under the actions is about ("" none): it goes when another is read.
var _feedback_for: StringName = &""
## Keys survive the tag being rebuilt. A chip's name alone cannot tell one coin's 丢下 from
## another, or distinguish two bags to put the same thing in.
var _chips: Dictionary[Array, Button] = {}
var _amounts: Dictionary[StringName, SpinBox] = {}
var _changing_coin: StringName = &""
## What the right side was last built for, so a rebuild of the same thing keeps its scroll.
var _detail_of: StringName = &""
var _row_group := ButtonGroup.new()
## inventory.c's 负重: carried weight against the most the player can carry, in percent.
var _burden: int = -1
## The container in reach, empty when there is none.
var _container: String = ""
## The selected corpse lying here (its victim's name), which 化尸粉 can dissolve.
var _corpse: String = ""
## The carried liquid containers a powder can be poured into: [id, shown name] pairs.
var _pour_targets: Array = []
## The carried containers (max_encumbrance) something can be put in: [id, shown name] pairs.
var _carried_containers: Array = []
## Whose name a 符 on a paper would carry (the selected NPC here), and the zombie here a
## 僵尸追魂符 goes on; empty when there is none.
var _scribe_target: String = ""
var _sheet_carrier: String = ""
## Whose picture stands in 在身 (PersonPortraits' id; "" none).
var _wearer: String = ""


func _ready() -> void:
	cloth = BagCloth.new()
	add_child(cloth)
	section_bar = cloth.rail
	row_scroll = cloth.list_scroll
	row_container = cloth.rows
	empty_label = cloth.empty_label
	purse_button = cloth.purse
	inspect_well = cloth.tag
	detail_scroll = inspect_well.scroll
	model_mount = inspect_well.model_mount
	model_view = inspect_well.model_view
	item_title = inspect_well.title
	inspect_text = inspect_well.text
	compare_label = inspect_well.compare
	action_rows = inspect_well.actions
	use_feedback = inspect_well.feedback
	burden_label = cloth.figure.burden_label
	cloth.figure.icons = icons
	cloth.figure.place_read.connect(_read_place)
	cloth.rail_changed.connect(_section_titles)
	var sections := ButtonGroup.new()
	for section: int in InventorySections.TITLES.size():
		var button := Button.new()
		button.name = "Section%d" % section
		button.theme_type_variation = &"BagPatchButton"
		button.toggle_mode = true
		button.button_group = sections
		button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		button.set_pressed_no_signal(section == _section)
		button.pressed.connect(show_section.bind(section))
		section_bar.add_child(button)
		section_buttons.append(button)
	purse_button.button_group = _row_group
	purse_button.add_theme_constant_override("icon_max_width", ICON_SIZE)
	purse_button.add_theme_constant_override("h_separation", 10)
	purse_button.pressed.connect(select_item.bind(PURSE))
	purse_button.focus_entered.connect(select_item.bind(PURSE))
	detail_scroll.add_to_group(PadSupport.SCROLL_GROUP)
	inspect_well.hide()
	_section_titles()
	_mark_zones()


## Whose picture stands in 在身: PersonPortraits' id of the one carrying ("" none).
func set_wearer(portrait_id: String) -> void:
	_wearer = portrait_id


func set_handling_targets(container: String) -> void:
	_container = container


func set_dissolvable_corpse(victim_name: String) -> void:
	_corpse = victim_name


func set_spell_targets(scribe_target: String, sheet_carrier: String) -> void:
	_scribe_target = scribe_target
	_sheet_carrier = sheet_carrier


## `targets`: [item id, container name] pairs, in carried order.
func set_pour_targets(targets: Array) -> void:
	_pour_targets = targets.duplicate()


## inventory.c's 负重 in percent; below 0 shows none.
func set_burden(percent: int) -> void:
	_burden = percent


func show_inventory(rows: Array[PlayerInventoryRowProjection]) -> void:
	var focused: Control = _focus_inside()
	# An action pressed with keys or pad (吃一份 again and again) keeps the focus on itself.
	var chip: Variant = _chips.find_key(focused) if focused is Button else null
	# After putting two away, the next press still puts two away, up to what is left.
	var split: Dictionary[StringName, int] = {}
	for id: StringName in _amounts:
		var box: SpinBox = _amounts[id]
		if box.value < box.max_value:
			split[id] = int(box.value)
	var reading: StringName = _selected
	# Where the thing read was before (on, and in which place): put on or taken off, it flies.
	var before: PlayerInventoryRowProjection = _row(reading)
	var was_shown: bool = visible
	_replace_rows(rows)
	visible = true
	_refresh(focused != null)
	for id: StringName in split:
		if _amounts.has(id):
			_amounts[id].value = split[id]
	if chip != null and _chips.has(chip) and _selected == reading:
		FocusNav.give(_chips[chip])
	if was_shown and before != null and _selected == reading:
		_fly_between(before, _row(reading))


## The thing read went on or came off since the rows were last shown: its picture flies from
## the tag to its place on the body, or back.
func _fly_between(before: PlayerInventoryRowProjection, now: PlayerInventoryRowProjection) -> void:
	if now == null:
		return
	var was_on: bool = before.equipment_slot != PlayerInventoryRowProjection.EquipmentSlot.NONE
	var is_on: bool = now.equipment_slot != PlayerInventoryRowProjection.EquipmentSlot.NONE
	if was_on == is_on:
		return
	var place: BagFigure.Place = cloth.figure.places.get(BagFigure.place_of(now if is_on else before))
	var picture: Texture2D = null if icons == null else icons.icon(now.item_definition_id)
	# Where there is no body to fly to (the short canvas), mark the row's changed seal.
	if place == null or picture == null or not cloth.figure.is_visible_in_tree():
		ActionFeedback.pulse(row_buttons[now.item_instance_id], true)
		return
	var there: Vector2 = place.get_global_transform() * (place.size * 0.5)
	var here: Vector2 = inspect_well.model_centre()
	if is_on:
		cloth.fly(picture, here, there, place)
	else:
		cloth.fly(picture, there, here, null)


func close_inventory() -> void:
	visible = false
	_replace_rows([])
	_shown.clear()
	_clear_list()
	use_feedback.text = ""
	_feedback_for = &""
	# Opened again, the tag is hung anew (it swings), whatever was read before.
	_detail_of = &""
	_show_selected()


func is_open() -> bool:
	return visible


func visible_rows() -> Array[PlayerInventoryRowProjection]:
	var result: Array[PlayerInventoryRowProjection] = []
	for row: PlayerInventoryRowProjection in _rows:
		result.append(row.duplicate_snapshot())
	return result


## The rows the shown section lists, in its order (tests).
func listed_rows() -> Array[PlayerInventoryRowProjection]:
	return _shown.duplicate()


func current_section() -> int:
	return _section


func selected_item() -> StringName:
	return _selected


## Where keys and pad start: the row read, else the section shown.
## The menu's canvas is short (GameMenu._reflow()): the page keeps to the list and the tag.
func set_compact(on: bool) -> void:
	cloth.set_bare(on)


func finish_opening() -> void:
	cloth.finish_opening()


func focus_target() -> Control:
	if _selected == PURSE:
		return purse_button
	if row_buttons.has(_selected):
		return row_buttons[_selected]
	return null if section_buttons.is_empty() else section_buttons[_section]


func show_section(section: int) -> void:
	# The chip shown pressed again (a button group presses it anew): nothing changes.
	if section < 0 or section >= InventorySections.TITLES.size() or section == _section:
		return
	_mark_section(section)
	if _selected != PURSE:
		_selected = &""
	use_feedback.text = ""
	_feedback_for = &""
	_refresh(false)


func _mark_section(section: int) -> void:
	_section = section
	for index: int in section_buttons.size():
		section_buttons[index].set_pressed_no_signal(index == section)


## Reads `id` beside the list (a click, or keys or pad moving onto its row); PURSE reads the 钱袋.
func select_item(id: StringName) -> void:
	if id != PURSE and _row(id) == null:
		return
	if id != PURSE and not row_buttons.has(id):
		# Carried but not in the section shown (read from a helper): 全部 lists it.
		_mark_section(InventorySections.Section.ALL)
		_selected = id
		use_feedback.text = ""
		_feedback_for = &""
		_refresh(false)
	if id != _selected:
		_selected = id
		use_feedback.text = ""
		_show_selected()
		_show_body()
		_link_focus()
	var button: Button = purse_button if id == PURSE else row_buttons.get(id)
	if button == null:
		return
	# Pressing it in its group lifts the one read before (set_pressed_no_signal would not).
	button.button_pressed = true
	if not button.has_focus() and button.is_visible_in_tree():
		FocusNav.give(button)
	if button != purse_button:
		_scroll_into_view(button)


## The row read stays in sight (the 背包 opened again after 确定丢下 reads a row far down): once
## the list is laid out, the next frame.
func _scroll_into_view(button: Button) -> void:
	if not is_inside_tree():
		return
	await get_tree().process_frame
	if is_instance_valid(button) and button.is_inside_tree() and row_scroll.is_ancestor_of(button):
		row_scroll.ensure_control_visible(button)


## A place on the body was picked (a click, or keys or pad moving onto it): the thing on there
## is read on the tag, the focus staying on the place. An empty place reads nothing.
func _read_place(key: StringName) -> void:
	var worn: PlayerInventoryRowProjection = cloth.figure.worn_in(key)
	if worn == null or worn.item_instance_id == _selected:
		return
	var id: StringName = worn.item_instance_id
	_selected = id
	use_feedback.text = ""
	_feedback_for = &""
	if not row_buttons.has(id):
		# Carried but not in the section shown: 全部 lists it.
		_mark_section(InventorySections.Section.ALL)
		_refresh(false)
		_scroll_into_view(row_buttons.get(id))
		return
	row_buttons[id].button_pressed = true
	_show_selected()
	_show_body()
	_scroll_into_view(row_buttons[id])


## Reads `row` beside the list, carried or not (tests and the inspect helpers).
func show_inspection(row: PlayerInventoryRowProjection) -> void:
	if row == null:
		_selected = &""
		_show_selected()
		return
	_selected = row.item_instance_id
	_show_item(row)


## The item read as text, a line for each thing the tag shows of it, from the top: its name,
## its kind, each tile (伤害 25 ▲11), how it stands against what is on, then what is written
## under them (the description, what a container holds).
func inspection_display() -> String:
	if item_title.text.is_empty():
		return ""
	var lines: Array[String] = [item_title.text]
	if not inspect_well.kind.text.is_empty():
		lines.append(inspect_well.kind.text)
	lines.append_array(inspect_well.tiles.said())
	if compare_label.visible:
		lines.append(compare_label.text)
	if not inspect_text.text.is_empty():
		lines.append(inspect_text.text)
	return "\n".join(lines)


func _replace_rows(rows: Array[PlayerInventoryRowProjection]) -> void:
	_rows.clear()
	_carried_containers.clear()
	for source: PlayerInventoryRowProjection in rows:
		if source == null:
			continue
		var row: PlayerInventoryRowProjection = source.duplicate_snapshot()
		_rows.append(row)
		var held: ItemContentDefinition = GameContent.catalog().item(row.item_definition_id)
		if held != null and held.max_encumbrance > 0:
			_carried_containers.append([row.item_instance_id, row.display_name])


## Lists the section and reads the item picked (when the one read is gone, the row that took
## its place: dropping things one after another goes down the list).
## `focused`: the focus was in the page, so it goes back to the row read once rebuilt.
func _refresh(focused: bool) -> void:
	var was: int = _shown.find_custom(func(row: PlayerInventoryRowProjection) -> bool: return row.item_instance_id == _selected)
	_shown = _ordered(_section)
	_section_titles()
	_clear_list()
	for row: PlayerInventoryRowProjection in _shown:
		var button: Button = _build_row(row)
		row_container.add_child(button)
		row_buttons[row.item_instance_id] = button
		# Left from a row is the section it is listed under, not the patch nearest it.
		button.focus_neighbor_left = button.get_path_to(section_buttons[_section])
	empty_label.text = InventorySections.EMPTY_LINES[_section]
	empty_label.visible = _shown.is_empty()
	row_scroll.visible = not _shown.is_empty()
	purse_button.text = _purse_title()
	var dearest: PlayerInventoryRowProjection = _dearest_coin()
	purse_button.icon = null if icons == null or dearest == null else icons.icon(dearest.item_definition_id)
	if _selected != PURSE and not row_buttons.has(_selected):
		_selected = &"" if _shown.is_empty() else _shown[clampi(was, 0, _shown.size() - 1)].item_instance_id
	# The 吃 / 喝 line is about one thing: it goes with it (the log keeps it).
	if _selected != _feedback_for:
		use_feedback.text = ""
		_feedback_for = &""
	# One row is down: the one read (set without its signal, the group lifts nothing itself).
	var button: Button = purse_button if _selected == PURSE else row_buttons.get(_selected)
	var down: BaseButton = _row_group.get_pressed_button()
	if down != null and down != button:
		down.set_pressed_no_signal(false)
	if button != null:
		button.set_pressed_no_signal(true)
	_show_selected()
	_show_body()
	# The list's width goes with its names where the page has no body (BagCloth.bare).
	cloth.queue_sort()
	_link_focus()
	if focused:
		var target: Control = focus_target()
		if target != null and target.is_visible_in_tree():
			FocusNav.give(target)


## 在身: who carries, what is on, the thing read ringed, and the 负重.
func _show_body() -> void:
	cloth.figure.show_body(_wearer, _rows, _selected, _burden)
	cloth.show_burden(burden_label.text)


func _clear_list() -> void:
	for child: Node in row_container.get_children():
		row_container.remove_child(child)
		child.queue_free()
	row_buttons.clear()


## The keyboard / pad focus when it is somewhere in this page now, else null.
func _focus_inside() -> Control:
	if not is_inside_tree():
		return null
	var owner_now: Control = get_viewport().gui_get_focus_owner()
	return owner_now if owner_now != null and is_ancestor_of(owner_now) else null


## The section's rows: what is on first (in hand, then worn), then by section, else as carried.
func _ordered(section: int) -> Array[PlayerInventoryRowProjection]:
	var keyed: Array = []
	for index: int in _rows.size():
		var row: PlayerInventoryRowProjection = _rows[index]
		var content: ItemContentDefinition = GameContent.catalog().item(row.item_definition_id)
		if not InventorySections.shows(section, content):
			continue
		var worn: int = 0 if row.equipment_slot != PlayerInventoryRowProjection.EquipmentSlot.NONE else 1
		keyed.append([(worn * 100 + InventorySections.of(content)) * 100000 + index, row])
	keyed.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) < int(b[0]))
	var ordered: Array[PlayerInventoryRowProjection] = []
	for pair: Array in keyed:
		ordered.append(pair[1])
	return ordered


func _section_titles() -> void:
	for index: int in section_buttons.size():
		var count: int = 0
		for row: PlayerInventoryRowProjection in _rows:
			if InventorySections.shows(index, GameContent.catalog().item(row.item_definition_id)):
				count += 1
		# A patch on the rail: the section's name over how many things it lists (beside it
		# where the page is too low for six patches of two lines).
		section_buttons[index].text = ("%s %d" if cloth.rail_short else "%s\n%d") % [tr(InventorySections.TITLES[index]), count]


func _build_row(row: PlayerInventoryRowProjection) -> Button:
	var button := Button.new()
	button.name = "InventoryRow%d" % row_buttons.size()
	# What is on says so with its seal, and in which place beside one's picture.
	button.text = carried_label(row)
	button.theme_type_variation = &"BagRowButton"
	if row.equipment_slot != PlayerInventoryRowProjection.EquipmentSlot.NONE:
		button.tooltip_text = tr(row.equipment_label())
		button.draw.connect(_draw_row_seal.bind(button, row.equipment_slot != PlayerInventoryRowProjection.EquipmentSlot.WORN))
		# The name stops short of the seal.
		for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
			button.add_theme_stylebox_override(state, _sealed_box(state))
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.toggle_mode = true
	button.button_group = _row_group
	# A name longer than the list is wide goes onto a second line; two long names that begin
	# alike (two letters of introduction) stay apart.
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	button.custom_minimum_size = Vector2(0, ICON_SIZE + 8)
	button.add_theme_constant_override("icon_max_width", ICON_SIZE)
	button.add_theme_constant_override("h_separation", 10)
	if icons != null:
		button.icon = icons.icon(row.item_definition_id)
	button.set_pressed_no_signal(row.item_instance_id == _selected)
	var colour: Color = name_color_of(row.item_definition_id)
	if colour != Color.TRANSPARENT:
		# On the paper in its ink; bright once the row is chosen, on a stroke of ink.
		for slot: StringName in [&"font_color", &"font_hover_color", &"font_focus_color"]:
			button.add_theme_color_override(slot, name_ink_of(row.item_definition_id))
		for slot: StringName in [&"font_pressed_color", &"font_hover_pressed_color"]:
			button.add_theme_color_override(slot, colour)
	button.pressed.connect(select_item.bind(row.item_instance_id))
	button.focus_entered.connect(select_item.bind(row.item_instance_id))
	return button


## The seal at the end of a row for what is on: 佩 in hand, 穿 worn.
func _draw_row_seal(button: Button, held: bool) -> void:
	BagCloth.draw_seal(button, Vector2(button.size.x - 18.0, floorf(button.size.y * 0.5)), tr(SEAL_HELD if held else SEAL_WORN))


## A row's box in `state` with room for the seal at its end; made once.
static func _sealed_box(state: String) -> StyleBox:
	if not _sealed_boxes.has(state):
		var box: StyleBox = GameTheme.shared().get_stylebox(state, &"BagRowButton").duplicate()
		box.content_margin_right = SEAL_ROOM
		_sealed_boxes[state] = box
	return _sealed_boxes[state]


## The 钱袋's line under the list: every kind of coin carried, counted (三两黄金、二十文钱).
func _purse_title() -> String:
	var counted: Array[String] = []
	for row: PlayerInventoryRowProjection in _coins():
		counted.append(HeldItemFacts.counted(GameContent.catalog().item(row.item_definition_id), row.amount))
	# TRANSLATORS: the 背包's purse line: {coins} the coins carried (三两黄金、二十文钱), or 空 when none.
	return tr("钱袋：{coins}").format({"coins": tr("空") if counted.is_empty() else tr("、").join(counted)})


func _coins() -> Array[PlayerInventoryRowProjection]:
	var coins: Array[PlayerInventoryRowProjection] = []
	for row: PlayerInventoryRowProjection in _rows:
		if InventorySections.is_money(GameContent.catalog().item(row.item_definition_id)):
			coins.append(row)
	return coins


## The coin worth most a piece among those carried (the purse's picture), or null.
func _dearest_coin() -> PlayerInventoryRowProjection:
	var dearest: PlayerInventoryRowProjection = null
	var worth: int = -1
	for row: PlayerInventoryRowProjection in _coins():
		var each: int = GameContent.catalog().item(row.item_definition_id).currency_base_value
		if each > worth:
			dearest = row
			worth = each
	return dearest


func _row(id: StringName) -> PlayerInventoryRowProjection:
	for row: PlayerInventoryRowProjection in _rows:
		if row.item_instance_id == id:
			return row
	return null


func _show_selected() -> void:
	if _selected == PURSE:
		_show_purse()
		return
	_show_item(_row(_selected))


## A picture taken: the rows of that kind of thing show it.
func _on_icon_ready(item_definition_id: StringName, texture: Texture2D) -> void:
	for row: PlayerInventoryRowProjection in _shown:
		if row.item_definition_id == item_definition_id and row_buttons.has(row.item_instance_id):
			row_buttons[row.item_instance_id].icon = texture
	var dearest: PlayerInventoryRowProjection = _dearest_coin()
	if dearest != null and dearest.item_definition_id == item_definition_id:
		purse_button.icon = texture
	cloth.figure.icon_ready(item_definition_id, texture)


## The turning picture shows `item_definition_id` ("" none).
func _show_model(item_definition_id: StringName) -> void:
	model_mount.visible = not item_definition_id.is_empty()
	if model_view != null:
		model_view.show_item(item_definition_id)


func _clear_detail() -> void:
	_chips.clear()
	_amounts.clear()
	for child: Node in action_rows.get_children():
		action_rows.remove_child(child)
		child.queue_free()
	compare_label.visible = false
	compare_label.text = ""
	inspect_well.kind.text = ""
	inspect_well.tiles.show_cells([])


## The tag is hung for `key` (an item id, PURSE): back to its top when it is another thing,
## and the tag swings.
func _detail_for(key: StringName) -> void:
	if key != _detail_of:
		ActionFeedback.clear_for(inspect_well)
		ActionFeedback.clear_for(purse_button)
		detail_scroll.scroll_vertical = 0
		_detail_of = key
		inspect_well.swing()


## Keys and pad (DECISIONS「手柄焦点区」), linked anew whenever the thing read, its actions or
## their lines change, never from where things happen to stand (the tag swings): the tag's
## actions line by line as laid out, the ends stopping; left from the first on a line is the
## row read (not the row nearest, which would read another thing), right from the last the
## body, or nothing on a page without it. The row read's right is its first action (not the
## amount box, which keeps ←/→ to step), the rail's the row read, else the first row listed
## (the 钱袋 only when the section lists nothing: it stays read across sections), the 钱袋's
## left the section shown and up the last row listed; left from the body is the first action.
func _link_focus() -> void:
	var reading: Control = _reading()
	var lines: Array[Array] = _action_lines()
	FocusNav.wire_rows(lines)
	var first: Control = null
	var body: Control = _body_entry()
	for line: Array in lines:
		var start: Control = line[0]
		var end: Control = line[-1]
		if reading != null:
			start.focus_neighbor_left = start.get_path_to(reading)
		if body != null:
			end.focus_neighbor_right = end.get_path_to(body)
		if first == null and not start is LineEdit:
			first = start
	# Only the row read leads into the tag (another takes the focus only to be read).
	for button: Button in row_buttons.values():
		button.focus_neighbor_right = NodePath()
	purse_button.focus_neighbor_right = NodePath()
	if reading != null:
		reading.focus_neighbor_right = reading.get_path_to(first if first != null else reading)
	# The 钱袋 read must not shut the pad out of the list (DECISIONS「手柄焦点区」).
	var first_row: Control = null if _shown.is_empty() else row_buttons.get(_shown[0].item_instance_id)
	var last_row: Control = null if _shown.is_empty() else row_buttons.get(_shown[-1].item_instance_id)
	var into: Control = reading if reading != null and reading != purse_button else first_row
	if into == null:
		into = purse_button
	for section: Button in section_buttons:
		section.focus_neighbor_right = section.get_path_to(into)
	purse_button.focus_neighbor_top = NodePath() if last_row == null else purse_button.get_path_to(last_row)
	if not section_buttons.is_empty():
		section_buttons[-1].focus_neighbor_bottom = section_buttons[-1].get_path_to(purse_button)
		purse_button.focus_neighbor_left = purse_button.get_path_to(section_buttons[_section])
	var back_in: Control = first if first != null else focus_target()
	for key: StringName in BagFigure.LEFT:
		var place: BagFigure.Place = cloth.figure.places[key]
		place.focus_neighbor_left = NodePath() if back_in == null else place.get_path_to(back_in)


## The row read, the 钱袋 when it is read, or null.
func _reading() -> Control:
	return purse_button if _selected == PURSE else row_buttons.get(_selected)


## The tag's actions as the eye reads them: an amount box on a line of its own, then the chips
## line by line as their flow laid them out, the 钱袋's coins one under another.
func _action_lines() -> Array[Array]:
	var lines: Array[Array] = []
	for node: Node in action_rows.find_children("Actions", "HFlowContainer", true, false):
		var flow := node as HFlowContainer
		var amount := flow.get_parent().get_node_or_null("Amount") as SpinBox
		if amount != null:
			lines.append([amount.get_line_edit()])
		var line: Array[Control] = []
		var top: float = 0.0
		for child: Node in flow.get_children():
			var chip := child as Control
			if chip == null or not chip.visible or chip.focus_mode == Control.FOCUS_NONE:
				continue
			if not line.is_empty() and absf(chip.position.y - top) > 1.0:
				lines.append(line)
				line = []
			if line.is_empty():
				top = chip.position.y
			line.append(chip)
		if not line.is_empty():
			lines.append(line)
	return lines


## Where right from the tag's actions goes: the place of the thing read when it is on, else
## the body's first place; null where the page has no room for the body.
func _body_entry() -> Control:
	if not cloth.figure.visible:
		return null
	var row: PlayerInventoryRowProjection = _row(_selected)
	var on: bool = row != null and row.equipment_slot != PlayerInventoryRowProjection.EquipmentSlot.NONE
	return cloth.figure.places.get(BagFigure.place_of(row) if on else BagFigure.LEFT[0])


## The tag's actions and the body are a step in from the row read: B goes back to it before
## it closes the menu (DECISIONS「手柄焦点区」). A press the links do not cover stays.
func _mark_zones() -> void:
	FocusZone.mark(action_rows, {SIDE_LEFT: _reading, SIDE_RIGHT: _body_entry}, focus_target)
	FocusZone.mark(cloth.figure, {}, focus_target)
	# The body comes and goes with the page's width: the actions' right follows it.
	cloth.figure.visibility_changed.connect(_link_focus)


func _show_item(row: PlayerInventoryRowProjection) -> void:
	_clear_detail()
	# Nothing read: no tag hangs.
	inspect_well.visible = row != null
	if row == null:
		item_title.text = ""
		inspect_text.text = ""
		use_feedback.text = ""
		_show_model(&"")
		return
	_detail_for(row.item_instance_id)
	_show_model(row.item_definition_id)
	# A name ES2 writes in a colour keeps it, as ink on paper.
	inspect_well.retitle(tr(row.display_name), name_ink_of(row.item_definition_id))
	inspect_well.kind.text = " · ".join(_kinds(row))
	inspect_well.tiles.show_cells(_tiles(row))
	inspect_text.text = "\n".join(_words(row))
	var compared: Array = _comparison(row)
	if not compared.is_empty():
		compare_label.text = ShownText.of(compared[0])
		compare_label.add_theme_color_override("font_color", _ink(compared[1]))
		compare_label.visible = true
	action_rows.add_child(_actions(row))
	_link_focus()


## A colour the comparison is said in on the dark panels, as ink on the tag's paper.
func _ink(colour: Color) -> Color:
	if colour == BETTER:
		return UiPalette.INK_BETTER
	return UiPalette.INK_WORSE if colour == WORSE else UiPalette.SEPIA


## What kind of thing the item read is, on the line under its name: its category, the kind of
## weapon or the place of armour (else its 背包 section, when that says more), how many of
## it, and how it is on.
func _kinds(row: PlayerInventoryRowProjection) -> Array[String]:
	var kinds: Array[String] = [_word(CATEGORY_WORDS, row.category)]
	if row.category == ItemContentDefinition.CATEGORY_WEAPON:
		kinds.append(_word(WEAPON_WORDS, row.weapon_skill_type))
	elif row.category == ItemContentDefinition.CATEGORY_ARMOR:
		kinds.append(_word(ARMOR_WORDS, row.armor_type))
	else:
		var section: int = InventorySections.of(GameContent.catalog().item(row.item_definition_id))
		if section in [InventorySections.Section.BOOKS, InventorySections.Section.QUEST]:
			kinds.append(tr(InventorySections.TITLES[section]))
	if row.amount != 1:
		kinds.append("×%d" % row.amount) # NO_TRANSLATE
	if not row.equipment_label().is_empty():
		kinds.append(tr(row.equipment_label()))
	return kinds


## The item read's numbers as the tag's tiles: [name, value, difference] each — the difference
## against what is on in its place, for a thing that is not on (0 none).
func _tiles(row: PlayerInventoryRowProjection) -> Array:
	var off: bool = row.equipment_slot == PlayerInventoryRowProjection.EquipmentSlot.NONE
	var cells: Array = []
	# TRANSLATORS: 背包 tag, a small tile's name: a weapon's damage. One short word (Damage), the same the comparison line uses.
	var damage_word: String = tr("伤害", "bag")
	# TRANSLATORS: 背包 tag, a small tile's name: an armour's protection. One short word (Armor), the same the comparison line uses.
	var armor_word: String = tr("防护", "bag")
	# TRANSLATORS: 背包 tag, a small tile's name: what the item adds to dodging. One short word (Dodge), the same the comparison line uses.
	var dodge_word: String = tr("轻功", "bag")
	if row.category == ItemContentDefinition.CATEGORY_WEAPON:
		var held: PlayerInventoryRowProjection = _on(func(each: PlayerInventoryRowProjection) -> bool:
			return each.equipment_slot == PlayerInventoryRowProjection.EquipmentSlot.PRIMARY) if off else null
		cells.append([damage_word, "%d" % row.weapon_damage, 0 if held == null else row.weapon_damage - held.weapon_damage])
		var dodge: int = 0 if held == null else row.weapon_dodge - held.weapon_dodge
		if row.weapon_dodge != 0 or dodge != 0:
			cells.append([dodge_word, "%+d" % row.weapon_dodge, dodge])
	elif row.category == ItemContentDefinition.CATEGORY_ARMOR:
		var worn: PlayerInventoryRowProjection = _on(func(each: PlayerInventoryRowProjection) -> bool:
			return each.equipment_slot == PlayerInventoryRowProjection.EquipmentSlot.WORN and each.armor_type == row.armor_type) if off else null
		cells.append([armor_word, "%+d" % row.armor_modifiers.armor, 0 if worn == null else row.armor_modifiers.armor - worn.armor_modifiers.armor])
		var dodge: int = 0 if worn == null else row.armor_modifiers.dodge - worn.armor_modifiers.dodge
		if row.armor_modifiers.dodge != 0 or dodge != 0:
			cells.append([dodge_word, "%+d" % row.armor_modifiers.dodge, dodge])
	return cells


## What is written on the tag under the tiles: the description, how much food or drink is
## left, what a container holds (look.c look_item()).
func _words(row: PlayerInventoryRowProjection) -> Array[String]:
	var lines: Array[String] = [row.description.strip_edges()]
	if row.category == ItemContentDefinition.CATEGORY_CURRENCY:
		lines.append(tr("价值：%d") % row.total_value)
	if supplies != null:
		if supplies.is_food(row.item_instance_id):
			lines.append(supplies.food_status(row.item_instance_id))
		elif supplies.is_liquid(row.item_instance_id):
			lines.append(supplies.liquid_status(row.item_instance_id))
	if not row.contents.is_empty():
		var names: Array[String] = []
		for held: Array in row.contents:
			names.append(held_label(held))
		# TRANSLATORS: what a container holds (look.c), one name a line after it.
		lines.append(tr("里面有：") + "\n  " + "\n  ".join(names))
	return lines


## The 钱袋 read: every kind of coin, what it is worth, and putting or dropping some.
func _show_purse() -> void:
	_clear_detail()
	inspect_well.visible = true
	_detail_for(PURSE)
	inspect_well.retitle(tr("钱袋"), UiPalette.INK)
	inspect_well.kind.text = _word(CATEGORY_WORDS, ItemContentDefinition.CATEGORY_CURRENCY)
	var coins: Array[PlayerInventoryRowProjection] = _coins()
	if coins.is_empty():
		inspect_text.text = tr("身上一文钱也没有。")
		_show_model(&"")
		return
	# The purse shows its dearest coin.
	_show_model(_dearest_coin().item_definition_id)
	var worth: int = 0
	for row: PlayerInventoryRowProjection in coins:
		worth += row.total_value
	# TRANSLATORS: what all the coins in the 背包's purse are worth together, in 文.
	inspect_text.text = tr("合计价值：{value} 文").format({"value": worth})
	for row: PlayerInventoryRowProjection in coins:
		var block := VBoxContainer.new()
		block.name = "Coin"
		block.add_theme_constant_override("separation", 4)
		var label := Label.new()
		label.text = HeldItemFacts.counted(GameContent.catalog().item(row.item_definition_id), row.amount)
		label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_color_override("font_color", UiPalette.INK)
		block.add_child(label)
		block.add_child(_actions(row))
		action_rows.add_child(block)
	_link_focus()


## A weapon or armour not on, against the one on in its place: [line, colour], or [] when
## there is nothing to say (it is on, or it is neither).
func _comparison(row: PlayerInventoryRowProjection) -> Array:
	if row.equipment_slot != PlayerInventoryRowProjection.EquipmentSlot.NONE:
		return []
	if row.category == ItemContentDefinition.CATEGORY_WEAPON:
		var held: PlayerInventoryRowProjection = _on(func(each: PlayerInventoryRowProjection) -> bool:
			return each.equipment_slot == PlayerInventoryRowProjection.EquipmentSlot.PRIMARY)
		if held == null:
			return [tr("现在手上没有兵器。"), UiPalette.MUTED]
		var damage: int = row.weapon_damage - held.weapon_damage
		# TRANSLATORS: a weapon in the 背包 against the one in hand ({item}): {damage} the difference in 伤害 (+8, -3).
		var line: String = tr("和手上的{item}比：伤害 {damage}").format({"item": tr(held.display_name), "damage": "%+d" % damage})
		return [line + _dodge_difference(row.weapon_dodge - held.weapon_dodge), _better(damage)]
	if row.category == ItemContentDefinition.CATEGORY_ARMOR:
		var worn: PlayerInventoryRowProjection = _on(func(each: PlayerInventoryRowProjection) -> bool:
			return each.equipment_slot == PlayerInventoryRowProjection.EquipmentSlot.WORN and each.armor_type == row.armor_type)
		if worn == null:
			return [tr("这个部位现在什么也没穿。"), UiPalette.MUTED]
		var armor: int = row.armor_modifiers.armor - worn.armor_modifiers.armor
		# TRANSLATORS: armour in the 背包 against the one worn in its place ({item}): {armor} the difference in 防护.
		var said: String = tr("和身上的{item}比：防护 {armor}").format({"item": tr(worn.display_name), "armor": "%+d" % armor})
		return [said + _dodge_difference(row.armor_modifiers.dodge - worn.armor_modifiers.dodge), _better(armor)]
	return []


func _on(matches: Callable) -> PlayerInventoryRowProjection:
	for each: PlayerInventoryRowProjection in _rows:
		if matches.call(each):
			return each
	return null


func _dodge_difference(dodge: int) -> String:
	# TRANSLATORS: added to a 背包 comparison when 轻功 differs too: {dodge} (+1, -2).
	return "" if dodge == 0 else tr("，轻功 {dodge}").format({"dodge": "%+d" % dodge})


func _better(difference: int) -> Color:
	return BETTER if difference > 0 else (WORSE if difference < 0 else UiPalette.MUTED)


## What can be done with the item read, as stone chips: put it on or take it off, eat or
## drink, its own verbs, then the handling (put, drop), with how many of a stack above them.
func _actions(row: PlayerInventoryRowProjection) -> VBoxContainer:
	var handling := VBoxContainer.new()
	handling.name = "Handling"
	handling.add_theme_constant_override("separation", 8)
	var flow := HFlowContainer.new()
	flow.name = "Actions"
	flow.alignment = FlowContainer.ALIGNMENT_CENTER
	flow.add_theme_constant_override("h_separation", 8)
	flow.add_theme_constant_override("v_separation", 8)
	# Laid out (a narrower tag wraps them): the lines are linked anew.
	flow.sort_children.connect(_link_focus)
	var id: StringName = row.item_instance_id
	flow.set_meta(&"bag_item", id)
	# One chip by its role, whatever it says: after 脱掉 the keys stay on it, now 穿戴.
	if row.can_wield:
		_chip(flow, "Equip", "装备", func() -> void: wield_requested.emit(id))
	elif row.can_unwield:
		_chip(flow, "Equip", "放下", func() -> void: unwield_requested.emit(id))
	elif row.can_wear:
		_chip(flow, "Equip", "穿戴", func() -> void: wear_requested.emit(id))
	elif row.can_remove:
		_chip(flow, "Equip", "脱掉", func() -> void: remove_requested.emit(id))
	if supplies != null:
		if supplies.is_food(id) and supplies.food_available():
			_chip(flow, "Eat", "吃一份", _use.bind(supplies.eat, id))
		if supplies.is_liquid(id) and supplies.liquid_available():
			_chip(flow, "Drink", supplies.drink_label(id), _use.bind(supplies.drink, id))
			if supplies.can_fill():
				_chip(flow, "Fill", "装满清水（倒掉现有内容）", _use.bind(supplies.fill, id))
	var content: ItemContentDefinition = GameContent.catalog().item(row.item_definition_id)
	# bamboo_pipe.c add_action("do_play", ({ "play", "blow" })).
	if content != null and not content.play.is_empty():
		_chip(flow, "Play", "吹奏", func() -> void: play_requested.emit(id))
	if content != null and not content.apply.is_empty():
		_chip(flow, "Apply", ItemApplyFunctions.verb(content.apply), func() -> void: apply_requested.emit(id))
	# The item's own add_action() (bracelet.c pray, book.c dancing, letter.c fire).
	if content != null and content.act != null:
		_chip(flow, "Act", content.act.verb, func() -> void: act_requested.emit(id))
	# rope.c add_action("hang_self", "hang").
	if content != null and content.hang:
		_chip(flow, "Hang", "上吊", func() -> void: hang_requested.emit(id))
	if content != null and content.dissolves and not _corpse.is_empty():
		# TRANSLATORS: dust.c's dissolve on the selected corpse ({corpse}, e.g. 狼狗的尸体).
		_chip(flow, "Dissolve", tr("化去{corpse}").format({"corpse": _corpse}), func() -> void: dissolve_requested.emit(id))
	# scribe.c: 僵尸追魂符 on a 桃符纸, with the selected NPC's name (haunt.c).
	if content != null and content.scribe and not _scribe_target.is_empty():
		# TRANSLATORS: draw a 僵尸追魂符 on the paper with someone's name ({name}) on it (scribe.c, haunt.c).
		_chip(flow, "Scribe", tr("画追魂符：{name}").format({"name": tr(_scribe_target)}), func() -> void: scribe_requested.emit(id))
	# attach.c: put the sheet on the zombie here.
	if content != null and not content.haunts.is_empty() and not _sheet_carrier.is_empty():
		# TRANSLATORS: put the 僵尸追魂符 on the zombie ({zombie}) here (attach.c).
		_chip(flow, "Attach", tr("贴到{zombie}身上").format({"zombie": tr(_sheet_carrier)}), func() -> void: attach_requested.emit(id))
	if content != null and content.pour != null:
		var names: Array[String] = []
		for target: Array in _pour_targets:
			names.append(tr(target[1]))
		for index: int in range(_pour_targets.size()):
			var container_id: StringName = _pour_targets[index][0]
			# TRANSLATORS: pour the powder into a carried drink ({container}: 牛皮酒袋).
			var text: String = tr("倒进{container}").format({"container": names[index]})
			if names.count(names[index]) > 1:
				text += " #%d" % (index + 1)
			_chip(flow, "Pour", text, func() -> void: pour_requested.emit(id, container_id), container_id)
	# get <item> from <container>: what a carried container holds (slipcase.c's book).
	for held: Array in row.contents:
		var held_id: StringName = held[0]
		# TRANSLATORS: take something ({item}: 悟疾风劲竹书) out of a carried container (get.c).
		_chip(flow, "TakeOut", tr("取出{item}").format({"item": held_label(held)}), func() -> void: take_out_requested.emit(id, held_id), held_id)
	# A stack can be handled in part (drop 10 throwing knives, put 5 silver in the 功德箱): how
	# many on a line of its own above the chips, so the pad's ←/→ that step it hide no chip.
	var amount: SpinBox = null
	if content != null and content.is_stack and row.amount > 1:
		amount = SpinBox.new()
		amount.name = "Amount"
		amount.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		amount.min_value = 1
		amount.max_value = row.amount
		amount.value = row.amount
		amount.rounded = true
		_amounts[id] = amount
		handling.add_child(amount)
	var count: Callable = func() -> int:
		return 0 if amount == null or int(amount.value) >= row.amount else int(amount.value)
	if not _container.is_empty():
		_chip(flow, "Put", tr("放进%s") % tr(_container), func() -> void: put_requested.emit(id, count.call()))
	# put <item> in <a carried container> (put.c looks on the player first); two of one name
	# are numbered, as the pour targets are.
	var carried_names: Array[String] = []
	for target: Array in _carried_containers:
		carried_names.append(tr(target[1]))
	for index: int in range(_carried_containers.size()):
		var target_id: StringName = _carried_containers[index][0]
		if target_id == id:
			continue
		var text: String = tr("放进%s") % carried_names[index]
		if carried_names.count(carried_names[index]) > 1:
			text += " #%d" % (index + 1)
		_chip(flow, "PutCarried", text, func() -> void: put_into_requested.emit(id, count.call(), target_id), target_id)
	_chip(flow, "Drop", "丢下", func() -> void: drop_requested.emit(id, count.call()))
	handling.add_child(flow)
	return handling


func _chip(flow: HFlowContainer, node_name: String, text: String, pressed: Callable, target: StringName = &"") -> Button:
	var button := Button.new()
	_chips[[flow.get_meta(&"bag_item"), node_name, target]] = button
	button.name = node_name
	button.text = text
	button.theme_type_variation = &"ChipButton"
	Desk.action(button, BrushLook.Role.SIDE if flow.get_child_count() > 0 or node_name == "Drop" else BrushLook.Role.MAIN)
	button.custom_minimum_size.y = 36
	button.pressed.connect(pressed)
	flow.add_child(button)
	return button


## 吃 / 喝 / 装水 on the item read: what it said stays under it, and the rows refresh.
func _use(how: Callable, id: StringName) -> void:
	var subject: PlayerInventoryRowProjection = action_subject(id)
	var line: String = how.call(id)
	use_feedback.text = ShownText.of(line)
	_feedback_for = id
	supplies_used.emit(line)
	# An item gone before the press returns no line and leaves the previous result alone.
	if line.is_empty():
		return
	if how == supplies.eat:
		var ate: bool = supplies.last_food.outcome == FoodUseResult.Outcome.ATE
		# food.c consumes one portion per accepted bite, independent of the food gained.
		item_result(subject, ate, -1 if ate else 0)
	else:
		var liquid: LiquidUseResult = supplies.last_liquid
		item_result(subject, liquid.succeeded(), liquid.remaining_after - liquid.remaining_before)


## The row before the command. The map rebuilds the page synchronously before it returns
## the outcome. A plain refresh, or a command elsewhere, must never replay a result.
func action_subject(id: StringName) -> PlayerInventoryRowProjection:
	if not is_visible_in_tree():
		return null
	var row: PlayerInventoryRowProjection = _row(id)
	if row != null and (_selected == id or (_selected == PURSE and row.category == ItemContentDefinition.CATEGORY_CURRENCY)):
		return row
	return null


## A change in portions (food/drink) or in the stack itself (use, put, drop). A vanished
## item changes the section count: never stamp its successor with the loss.
func item_result(before: PlayerInventoryRowProjection, accepted: bool, portions: int = 0) -> void:
	if before == null or not is_visible_in_tree():
		return
	var id: StringName = before.item_instance_id
	var now: PlayerInventoryRowProjection = _row(id)
	if _selected == PURSE and before.category == ItemContentDefinition.CATEGORY_CURRENCY:
		# Never add a silver and a copper as two of either.
		if _changing_coin != id:
			ActionFeedback.clear_for(inspect_well)
			_changing_coin = id
	elif _selected != id:
		# finish_eat() may leave a bone with the same id, outside the food section.
		if accepted and not row_buttons.has(id):
			ActionFeedback.pulse(section_buttons[_section], true)
		return
	if accepted and now != null and now.item_definition_id == before.item_definition_id:
		var delta: int = portions if portions != 0 else now.amount - before.amount
		if delta != 0:
			ActionFeedback.clear_for(_reading())
			ActionFeedback.within(inspect_well, delta, inspect_well.change_slot)
			return
	ActionFeedback.clear_for(inspect_well)
	ActionFeedback.pulse(_reading(), accepted)


## A kind's word, or the ES2 id when there is none.
func _word(words: Dictionary[StringName, String], id: StringName) -> String:
	return tr(words[id]) if words.has(id) else String(id)


## What a container holds, as its row says it: a stack with its amount (combined.c short()).
static func held_label(held: Array) -> String:
	var label: String = TranslationServer.translate(held[1])
	if held.size() > 2 and int(held[2]) != 1:
		label = TranslationServer.translate("{item} ×{amount}").format({"item": label, "amount": held[2]})
	return label


## The colour an item's name is written in (ItemContentDefinition.name_color: seal.c's HIY 印鉴),
## as the log shows that colour; TRANSPARENT for a plain name (关北 A; DECISIONS「关北 A」).
static func name_color_of(item_definition_id: StringName) -> Color:
	var definition: ItemContentDefinition = GameContent.catalog().item(item_definition_id)
	if definition == null or definition.name_color.is_empty():
		return Color.TRANSPARENT
	return SharedGameplayUI.ES2_COLORS.get(definition.name_color, Color.TRANSPARENT)


## The same on paper: that colour's ink (MessageLedger.COLORS), a plain name in black.
static func name_ink_of(item_definition_id: StringName) -> Color:
	var definition: ItemContentDefinition = GameContent.catalog().item(item_definition_id)
	return UiPalette.INK if definition == null else MessageLedger.COLORS.get(definition.name_color, UiPalette.INK)


## A carried thing by its name, a stack with its amount: the 背包's own rows, where a seal says
## what is on.
static func carried_label(row: PlayerInventoryRowProjection) -> String:
	var label: String = TranslationServer.translate(row.display_name)
	if row.amount != 1:
		label = TranslationServer.translate("{item} ×{amount}").format({"item": label, "amount": row.amount})
	return label


## A carried thing as a list without seals names it (给予, the suites): a stack with its amount,
## what is on with how.
static func row_label(row: PlayerInventoryRowProjection) -> String:
	var label: String = carried_label(row)
	if row.equipment_slot != PlayerInventoryRowProjection.EquipmentSlot.NONE:
		# TRANSLATORS: an item the player has on, and how: 短剑 · 主手.
		label = TranslationServer.translate("{item} · {slot}").format({"item": label, "slot": TranslationServer.translate(row.equipment_label())})
	return label
