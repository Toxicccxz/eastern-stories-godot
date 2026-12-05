class_name CharacterSheet
extends Container
## The menu's 角色 page (角色页重做, DECISIONS「角色页」): who one is, shown as oneself. The player's
## own voxel figure stands in the middle in a brush ring, turning slowly, their weapon in their
## hand and their state in how they stand; beside it the name with the seal of what one is and
## how far one has come (修为), 精 / 气 / 神 as bars that say three things each (VitalBar) and the
## eight 天赋 as a star (GiftStar); under them the 历练 as a road (DeedTrail). The facts are
## score.c's as before; every number is a StatCell with its line from stats_display.json, and
## 法力, 灵力, 杀气 and 加力 only once used (现代基线 C, DECISIONS「数值用到才出现」).

## What stands in the page's middle (角色页重做, three looks for the owner to choose from):
## FIGURE 立像 the player's voxel figure in its ring; SCROLL 画轴 their 立绘 on a hanging scroll;
## CHART 星盘 the gifts' star grown large with 精 / 气 / 神 as arcs round it.
enum Look { FIGURE, SCROLL, CHART }

## Under this width the page stacks in two columns and scrolls.
const COMPACT_WIDTH: float = 900.0
const GAP: float = 14.0
## The page opening (seconds): the seal struck, the ring drawn and the figure there, the bars
## run out one after the other, the star's rays grown, the road's marks struck.
const OPEN_SEAL: Vector2 = Vector2(0.0, 0.15)
const OPEN_RING: Vector2 = Vector2(0.12, 0.47)
const OPEN_FIGURE: Vector2 = Vector2(0.2, 0.5)
const OPEN_SCROLL: Vector2 = Vector2(0.1, 0.75)
const OPEN_BARS: Vector2 = Vector2(0.42, 0.78)
const OPEN_BAR_STEP: float = 0.08
const OPEN_STAR: Vector2 = Vector2(0.5, 0.86)
const OPEN_DEEDS: Vector2 = Vector2(0.62, 0.95)

var identity: Label
## Gender and age under the name.
var about: Label
var rank: Label
var seal: RankSeal
var look: Look = Look.FIGURE
var figure: CharacterFigureView
var portrait: PortraitScroll
## What ails one (the HUD's conditions line), or that nothing does.
var condition: Label
var resource_bars: Dictionary[StringName, VitalBar] = {}
var resource_values: Dictionary[StringName, Label] = {}
var force_bar: VitalBar
## The numbers by their stats_display.json IDs.
var cells: Dictionary[StringName, StatCell] = {}
## A2: unspent potential against the cap, and 落后补偿 while it applies.
var potential_cap: StatCell
var potential_bar: VitalBar
var catch_up: Label
var kills: StatCell
var star: GiftStar
## 前两小时 A: the one-time 历练 rewards given (CharacterState.milestones), as a road.
var trail: DeedTrail
## How many 历练 marks the road shows; the rest is a count.
const MILESTONES_SHOWN: int = 8

## What one has on: the weapons in hand and each thing worn, a small picture and its name.
var gear_names: Array[StatCell] = []
## The 背包's pictures (ItemIcons), shared; null: names alone.
var icons: ItemIcons:
	set(value):
		if icons != null and icons.icon_ready.is_connected(_on_icon_ready):
			icons.icon_ready.disconnect(_on_icon_ready)
		icons = value
		if icons != null:
			icons.icon_ready.connect(_on_icon_ready)

var _plate: VBoxContainer
var _gear: VBoxContainer
var _gear_grid: GridContainer
var _gear_shown: String = "-"
var _body: VBoxContainer
var _nature: VBoxContainer
var _deeds: VBoxContainer
var _conditions: ConditionSystem = ConditionSystem.new()
## Seconds since the page opened; past the last of the OPEN_ times nothing moves but the figure.
var _opened: float = 10.0
var _brush: int = -1


func _init() -> void:
	name = "CharacterSheet"
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	_plate = _column("Plate")
	var who := HBoxContainer.new()
	who.name = "Who"
	who.add_theme_constant_override("separation", 10)
	_plate.add_child(who)
	var names := VBoxContainer.new()
	names.name = "Names"
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.add_theme_constant_override("separation", 2)
	who.add_child(names)
	identity = _line(names, "Identity")
	identity.theme_type_variation = &"TitleLabel"
	about = _line(names, "About")
	about.theme_type_variation = &"MutedLabel"
	seal = RankSeal.new()
	seal.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	who.add_child(seal)
	rank = _line(_plate, "Rank")
	rank.add_theme_color_override("font_color", UiPalette.GOLD)
	_rule(_plate)
	_heading(_plate, "修为")
	_cells(_plate, "Progress", [&"combat_experience", &"potential"])
	potential_cap = StatCell.new("PotentialCap")
	potential_cap.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_plate.add_child(potential_cap)
	potential_bar = VitalBar.new("PotentialBar", UiPalette.GOLD, 8.0)
	_plate.add_child(potential_bar)
	catch_up = _line(_plate, "CatchUp")
	catch_up.add_theme_color_override("font_color", UiPalette.GOLD.darkened(0.15))
	_cells(_plate, "Standing", [&"bellicosity", &"score"])
	kills = StatCell.new("Kills")
	kills.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_plate.add_child(kills)
	_gear = _column("Gear")
	_heading(_gear, "装备")
	_gear_grid = GridContainer.new()
	_gear_grid.name = "Worn"
	_gear_grid.columns = 2
	_gear_grid.add_theme_constant_override("h_separation", 10)
	_gear_grid.add_theme_constant_override("v_separation", 4)
	_gear.add_child(_gear_grid)
	figure = CharacterFigureView.new()
	add_child(figure)
	portrait = PortraitScroll.new()
	portrait.visible = false
	add_child(portrait)
	condition = Label.new()
	condition.name = "Condition"
	condition.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	condition.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	condition.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(condition)
	_body = _column("Body")
	var top := HBoxContainer.new()
	top.name = "Tracks"
	_body.add_child(top)
	_heading(top, "精气神").size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cells[&"tracks"] = StatCell.new("Columns")
	cells[&"tracks"].add_theme_color_override("font_color", UiPalette.MUTED)
	cells[&"tracks"].set_meta(ResponsivePanelLayout.KEEPS_WIDTH, true)
	top.add_child(cells[&"tracks"])
	for entry: Array in [[&"essence", SharedGameplayLayout.ESSENCE_COLOR], [&"vitality", SharedGameplayLayout.VITALITY_COLOR], [&"spirit", SharedGameplayLayout.SPIRIT_COLOR]]:
		_resource(_body, entry[0], entry[1])
	var force := HBoxContainer.new()
	force.name = "Force"
	force.add_theme_constant_override("separation", 12)
	_body.add_child(force)
	cells[&"force"] = StatCell.new("Force")
	# Beside its bar on one line (a wrapped label in a row shrinks to a column of characters).
	cells[&"force"].set_meta(ResponsivePanelLayout.KEEPS_WIDTH, true)
	force.add_child(cells[&"force"])
	force_bar = VitalBar.new("ForceBar", Color("8fd3c8"), 8.0)
	force_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	force_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	force.add_child(force_bar)
	_cells(_body, "Powers", [&"enforce", &"mana", &"atman"])
	_cells(_body, "Supplies", [&"food", &"water", &"burden", &"weight"])
	for stat_id: StringName in [&"burden", &"weight"]:
		cells[stat_id].add_theme_color_override("font_color", UiPalette.MUTED)
	_nature = _column("Nature")
	_heading(_nature, "天赋")
	star = GiftStar.new()
	star.base = NewPlayerInitializationPolicy.BIRTH_GIFT
	star.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_nature.add_child(star)
	for stat_id: StringName in star.cells:
		cells[stat_id] = star.cells[stat_id]
	_deeds = _column("Milestones")
	# TRANSLATORS: the character sheet's heading over the 历练 rewards the player has earned (A2, 前两小时 A).
	_heading(_deeds, "历练")
	trail = DeedTrail.new()
	_deeds.add_child(trail)


## Fills the sheet from the player's state, in the shown language.
func refresh(player: WorldPlayerRuntimeState, session: WorldSessionController) -> void:
	if player == null:
		return
	var state: CharacterState = player.state
	var attr := state.attributes
	_follow_hand()
	identity.text = (tr("(鬼气) ") if state.ghost else "") + player.facts.display_name
	# TRANSLATORS: the character sheet (score), under the name: gender and age.
	about.text = tr("{gender} · {age}岁").format({"gender": tr(state.gender), "age": player.facts.age})
	# rankd.c's rank (【 武  者 】) is the seal; the title stands under the name.
	seal.show_rank(tr(RankWords.query_rank(state.gender, state.affiliation.class_id, CrimeRecord.thief(state), state.ghost)), "")
	rank.text = player.shown_title()
	rank.visible = not rank.text.is_empty()
	figure.show_player(player)
	portrait.show_portrait(PersonPortraits.full(PersonPortraits.player_id(String(state.gender))))
	_show_gear(player)
	var ailing: Array[String] = _conditions.shown_names(state)
	# TRANSLATORS: between two conditions on the HUD (蛇毒).
	# TRANSLATORS: the character sheet, under the figure: nothing ails one (no poison, no drink, no cold).
	condition.text = tr("、").join(ailing) if not ailing.is_empty() else tr("无恙")
	condition.add_theme_color_override("font_color", UiPalette.WARNING if not ailing.is_empty() else UiPalette.DIM)
	cells[&"tracks"].show_stat(StatCell.stat_name(&"tracks"), StatCell.stat_hint(&"tracks"))
	_show_resource(&"essence", state.essence)
	_show_resource(&"vitality", state.vitality)
	_show_resource(&"spirit", state.spirit)
	_show(state, &"force", "%d / %d" % [state.recovery.inner_force.current, state.recovery.inner_force.maximum])
	force_bar.show_track(state.recovery.inner_force.current, state.recovery.inner_force.maximum, state.recovery.inner_force.maximum)
	force_bar.tooltip_text = StatCell.stat_hint(&"force")
	_show(state, &"enforce", str(attr.force_factor))
	_show(state, &"mana", "%d / %d" % [state.recovery.mana.current, state.recovery.mana.maximum])
	_show(state, &"atman", "%d / %d" % [state.recovery.atman.current, state.recovery.atman.maximum])
	_show(state, &"food", str(state.recovery.food))
	_show(state, &"water", str(state.recovery.water))
	_show(state, &"combat_experience", str(state.progression.combat_experience))
	# TRANSLATORS: the character sheet: potential and the potential spent.
	_show(state, &"potential", tr("{potential}（已用 {spent}）").format({"potential": state.progression.potential, "spent": state.progression.potential_spent}))
	_show_pacing(player)
	_show(state, &"bellicosity", str(attr.bellicosity))
	_show(state, &"score", str(state.progression.score))
	# TRANSLATORS: the character sheet, score.c's line: the NPCs the player has killed.
	kills.show_stat(tr("总共杀过 {kills} 个人。").format({"kills": state.progression.kills}), StatCell.stat_hint(&"kills"))
	var gifts: Dictionary[StringName, int] = {
		&"strength": attr.strength, &"courage": attr.courage, &"intelligence": attr.intelligence, &"spirituality": attr.spirituality,
		&"composure": attr.composure, &"personality": attr.personality, &"constitution": attr.constitution, &"karma": attr.karma,
	}
	for stat_id: StringName in gifts:
		_show(state, stat_id, str(gifts[stat_id]))
		star.show_gift(stat_id, gifts[stat_id])
	var lines: Array[Dictionary] = milestone_lines(state)
	lines.reverse()
	var over: int = state.milestones.size() - MILESTONES_SHOWN
	# TRANSLATORS: the character sheet's 历练 block: {count} more rewards than the lines shown.
	trail.show_deeds(lines, tr("……还有 {count} 项").format({"count": over}) if over > 0 else "")
	if session != null:
		var carried: int = session.inventory_state().contents_weight(ContainmentEndpoint.new(ContainmentEndpoint.Kind.CHARACTER, player.character_id))
		_show(state, &"burden", "%d / %d" % [carried, player.maximum_encumbrance])
		_show(state, &"weight", str(player.body_facts.body_weight))


## What one has on, weapons first: a picture and a name each; made again only when it changes.
func _show_gear(player: WorldPlayerRuntimeState) -> void:
	var ids: Array[StringName] = []
	var equipment: EquipmentState = player.state.equipment
	if equipment != null:
		for weapon: EquippedWeaponRef in [equipment.primary_weapon(), equipment.secondary_weapon()]:
			if weapon != null:
				ids.append(weapon.weapon_id)
	if player.armor != null:
		for slot: StringName in player.armor.occupied_slots():
			var worn: EquippedArmorRef = player.armor.equipped_ref_in_slot(slot)
			if worn != null:
				ids.append(worn.item_definition_id)
	var shown: String = "%s|%s" % [ids, TranslationServer.get_locale()]
	if shown == _gear_shown:
		return
	_gear_shown = shown
	for child: Node in _gear_grid.get_children():
		_gear_grid.remove_child(child)
		child.queue_free()
	gear_names.clear()
	for id: StringName in ids:
		var base := StringName(String(id).get_slice("#", 0))
		var item: ItemContentDefinition = GameContent.catalog().item(base)
		if item == null:
			continue
		var row := HBoxContainer.new()
		row.name = "Worn%d" % gear_names.size()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_theme_constant_override("separation", 6)
		var picture := TextureRect.new()
		picture.name = "Picture"
		picture.custom_minimum_size = Vector2(26, 26)
		picture.set_meta(ResponsivePanelLayout.KEEPS_WIDTH, true)
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		picture.texture = icons.icon(base) if icons != null else null
		picture.set_meta(&"item", base)
		row.add_child(picture)
		var cell := StatCell.new("Name")
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.set_meta(ResponsivePanelLayout.KEEPS_WIDTH, true)
		cell.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		cell.clip_text = true
		cell.show_stat(tr(item.display_name), tr(item.display_name))
		row.add_child(cell)
		_gear_grid.add_child(row)
		gear_names.append(cell)
	_gear.visible = not gear_names.is_empty()
	queue_sort()


func _on_icon_ready(item_definition_id: StringName, texture: Texture2D) -> void:
	for picture: Node in _gear_grid.find_children("Picture", "TextureRect", true, false):
		if picture.get_meta(&"item", &"") == item_definition_id:
			(picture as TextureRect).texture = texture


## The name is written in the brush hand where the shown language has one (as the fight's names
## are), else in the title's pixel face.
func _follow_hand() -> void:
	var brush: int = 1 if GameTheme.brush_hand else 0
	if brush == _brush:
		return
	_brush = brush
	if brush == 1:
		identity.add_theme_font_override("font", GameTheme.brush_font())
		identity.add_theme_font_size_override("font_size", 56)
	else:
		identity.remove_theme_font_override("font")
		identity.remove_theme_font_size_override("font_size")


# --- the page's own layout ---


## Changes what stands in the middle and how the page is laid round it.
func set_look(value: Look) -> void:
	look = value
	figure.visible = look == Look.FIGURE
	portrait.visible = look == Look.SCROLL
	var arcs: Array[VitalBar] = []
	for key: StringName in resource_bars:
		resource_bars[key].visible = look != Look.CHART
		if look == Look.CHART:
			arcs.append(resource_bars[key])
	star.rings = arcs
	star.scale_up = 1.45 if look == Look.CHART else 1.0
	queue_sort()
	if is_visible_in_tree():
		_open()


func _notification(what: int) -> void:
	if what == NOTIFICATION_SORT_CHILDREN:
		_arrange()
	elif what == NOTIFICATION_VISIBILITY_CHANGED and is_visible_in_tree():
		_open()


func _get_minimum_size() -> Vector2:
	if _plate == null:
		return Vector2.ZERO
	var road: float = _deeds.get_combined_minimum_size().y
	if size.x > 0.0 and size.x < COMPACT_WIDTH:
		var first: float = 220.0 + condition.get_combined_minimum_size().y + GAP + _plate.get_combined_minimum_size().y + (_gear.get_combined_minimum_size().y + GAP if _gear.visible else 0.0)
		var second: float = _body.get_combined_minimum_size().y + GAP + _nature.get_combined_minimum_size().y
		return Vector2(0, maxf(first, second) + GAP + road)
	var who: float = _plate.get_combined_minimum_size().y + (_gear.get_combined_minimum_size().y + GAP if _gear.visible else 0.0)
	var told: float = condition.get_combined_minimum_size().y
	if look == Look.CHART:
		return Vector2(0, maxf(maxf(who, _body.get_combined_minimum_size().y), _nature.get_combined_minimum_size().y + told + 2.0) + GAP + road)
	return Vector2(0, maxf(maxf(who, 300.0), _body.get_combined_minimum_size().y + GAP + _nature.get_combined_minimum_size().y) + GAP + road)


func _arrange() -> void:
	var wide: float = size.x
	var road: float = _deeds.get_combined_minimum_size().y
	var told: float = condition.get_combined_minimum_size().y
	if wide < COMPACT_WIDTH:
		var first: float = floorf(wide * 0.42)
		fit_child_in_rect(figure, Rect2(0, 0, first, 220.0))
		fit_child_in_rect(portrait, Rect2(0, 0, first, 220.0))
		fit_child_in_rect(condition, Rect2(0, 220.0, first, told))
		var plate_high: float = _plate.get_combined_minimum_size().y
		fit_child_in_rect(_plate, Rect2(0, 220.0 + told + GAP, first, plate_high))
		var worn: float = _gear.get_combined_minimum_size().y if _gear.visible else 0.0
		if _gear.visible:
			fit_child_in_rect(_gear, Rect2(0, 220.0 + told + GAP * 2.0 + plate_high, first, worn))
		var body_high: float = _body.get_combined_minimum_size().y
		fit_child_in_rect(_body, Rect2(first + GAP, 0, wide - first - GAP, body_high))
		fit_child_in_rect(_nature, Rect2(first + GAP, body_high + GAP, wide - first - GAP, _nature.get_combined_minimum_size().y))
		var under: float = maxf(220.0 + told + GAP + plate_high + (worn + GAP if _gear.visible else 0.0), body_high + GAP + _nature.get_combined_minimum_size().y)
		fit_child_in_rect(_deeds, Rect2(0, under + GAP, wide, road))
	else:
		var top: float = maxf(size.y - road - GAP, 300.0)
		var worn: float = _gear.get_combined_minimum_size().y if _gear.visible else 0.0
		var body_high: float = _body.get_combined_minimum_size().y
		var left: float = clampf(wide * 0.26, 270.0, 320.0)
		match look:
			Look.CHART:
				# The star and its arcs in the middle; who one is to the left, the numbers to the right.
				var right_wide: float = clampf(wide * 0.3, 300.0, 400.0)
				_place_plate(Rect2(0, 0, left, top), worn)
				fit_child_in_rect(_nature, Rect2(left + GAP, 0, wide - left - right_wide - GAP * 2.0, top - told - 2.0))
				fit_child_in_rect(condition, Rect2(left + GAP, top - told, wide - left - right_wide - GAP * 2.0, told))
				fit_child_in_rect(_body, Rect2(wide - right_wide, 0, right_wide, body_high))
			Look.SCROLL:
				# The scroll hangs at the left; who one is beside it.
				var hung: float = clampf(top * 0.62, 200.0, 320.0)
				var right: float = hung + left + GAP * 2.0
				fit_child_in_rect(portrait, Rect2(0, 0, hung, top - told - 2.0))
				fit_child_in_rect(condition, Rect2(0, top - told, hung, told))
				_place_plate(Rect2(hung + GAP, 0, left, top), worn)
				fit_child_in_rect(_body, Rect2(right, 0, wide - right, body_high))
				fit_child_in_rect(_nature, Rect2(right, body_high + GAP, wide - right, maxf(top - body_high - GAP, _nature.get_combined_minimum_size().y)))
			_:
				var middle: float = clampf(wide * 0.32, 280.0, 440.0)
				var right: float = left + middle + GAP * 2.0
				_place_plate(Rect2(0, 0, left, top), worn)
				fit_child_in_rect(figure, Rect2(left + GAP, 0, middle, top - told - 2.0))
				fit_child_in_rect(condition, Rect2(left + GAP, top - told, middle, told))
				fit_child_in_rect(_body, Rect2(right, 0, wide - right, body_high))
				fit_child_in_rect(_nature, Rect2(right, body_high + GAP, wide - right, maxf(top - body_high - GAP, _nature.get_combined_minimum_size().y)))
		fit_child_in_rect(_deeds, Rect2(0, top + GAP, wide, road))
	update_minimum_size()


## Who one is in `column`, what one has on at its foot.
func _place_plate(column: Rect2, worn: float) -> void:
	fit_child_in_rect(_plate, Rect2(column.position, Vector2(column.size.x, column.size.y - worn - GAP)))
	if _gear.visible:
		fit_child_in_rect(_gear, Rect2(column.position.x, column.end.y - worn, column.size.x, worn))


# --- the page opening ---


## The page comes up: with the menu's fade off (the feel's menu_fade_ms 0: the suites) at once.
func _open() -> void:
	var moving: bool = GameContent.catalog().pacing().feel.menu_fade_seconds > 0.0
	_opened = 0.0 if moving else 10.0
	_show_opening()
	set_process(true)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	if _opened < 2.0:
		_opened += delta
		_show_opening()
	# What is being read holds still: the figure stops turning while a number has the mouse or
	# the keys.
	var viewport: Viewport = get_viewport()
	var read: Control = viewport.gui_get_focus_owner()
	if read == null or not is_ancestor_of(read):
		read = viewport.gui_get_hovered_control()
	figure.held = read != null and read != self and is_ancestor_of(read) and not figure == read


func _show_opening() -> void:
	seal.struck = _eased(OPEN_SEAL)
	figure.swept = _eased(OPEN_RING)
	figure.arrived = _eased(OPEN_FIGURE)
	portrait.unrolled = _eased(OPEN_SCROLL)
	var index: int = 0
	for key: StringName in resource_bars:
		resource_bars[key].shown = _eased(OPEN_BARS + Vector2(OPEN_BAR_STEP, OPEN_BAR_STEP) * float(index))
		index += 1
	force_bar.shown = _eased(OPEN_BARS + Vector2(OPEN_BAR_STEP, OPEN_BAR_STEP) * 3.0)
	potential_bar.shown = _eased(OPEN_BARS)
	star.grown = _eased(OPEN_STAR)
	trail.struck = _eased(OPEN_DEEDS)


## How far `span` (its start and end, seconds) has run since the page opened, eased out.
func _eased(span: Vector2) -> float:
	var t: float = clampf((_opened - span.x) / maxf(0.001, span.y - span.x), 0.0, 1.0)
	return 1.0 - pow(1.0 - t, 3.0)


## A number's cell: its name and `value`, or nothing while it has no use.
func _show(state: CharacterState, stat_id: StringName, value: String) -> void:
	var cell: StatCell = cells[stat_id]
	cell.visible = GameContent.catalog().stat_shown(stat_id, state)
	cell.show_stat("%s %s" % [StatCell.stat_name(stat_id), value], StatCell.stat_hint(stat_id))


## Native (A2): the potential the player can keep unspent, and the catch-up where they are.
func _show_pacing(player: WorldPlayerRuntimeState) -> void:
	var state: CharacterState = player.state
	var unspent: int = state.progression.potential - state.progression.potential_spent
	var cap: int = WorldProgressionRewards.potential_cap(state)
	# TRANSLATORS: the character sheet (A2): unspent potential / the most kept unspent; full when it is there.
	potential_cap.show_stat(tr("可用潜能 {unspent} / {cap}").format({"unspent": unspent, "cap": cap}) + (tr("（已满，先去请教或自学）") if unspent >= cap else ""), StatCell.stat_hint(&"potential"))
	potential_bar.show_track(mini(unspent, cap), cap, cap)
	potential_bar.tooltip_text = StatCell.stat_hint(&"potential")
	var location: WorldLocationState = player.world_location()
	var zone_id: StringName = &"" if location == null else location.zone_id
	var percent: int = WorldProgressionRewards.catch_up_percent(state, zone_id)
	catch_up.visible = percent > 0
	if percent > 0:
		var region: RegionDefinition = WorldProgressionRewards.region_of_zone(zone_id)
		# TRANSLATORS: the character sheet (A2 落后补偿): {region} recommends {recommended} combat experience; below it the player's gains are {percent}% larger.
		catch_up.text = tr("落后补偿：{region}推荐实战经验 {recommended}，你在这里所得的经验和潜能 +{percent}%，赶上后恢复。").format({
			"region": tr(region.display_name), "recommended": region.recommended_exp, "percent": percent,
		})


## The 历练 (前两小时 A): each reward given, newest first, named as its toast named it, at most
## MILESTONES_SHOWN of them: {"kind": what it is (spar, defeat, chain, book, region, place,
## force, quest; "birth" where one was born), "text": its line}. The birthplace, written down
## first at New Game and never rewarded (WorldProgressionRewards.note_birthplace()), reads as
## where the player was born.
func milestone_lines(state: CharacterState) -> Array[Dictionary]:
	var keys: Array[String] = state.milestones.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return int(state.milestones[a]) > int(state.milestones[b]))
	var lines: Array[Dictionary] = []
	for key: String in keys.slice(0, MILESTONES_SHOWN):
		var birthplace: bool = int(state.milestones[key]) == 1 and key.begins_with("region/")
		lines.append({"kind": "birth" if birthplace else key.get_slice("/", 0), "text": _milestone_line(key, birthplace)})
	return lines


## The 历练 as lines, newest first (the suites; the road shows the same oldest first).
func milestone_text(state: CharacterState) -> String:
	if state.milestones.is_empty():
		# TRANSLATORS: the character sheet's 历练 block before any reward.
		return tr("还没有历练。切磋取胜、了结一段经历、第一次到一个地方，都算。")
	var lines: Array[String] = []
	for line: Dictionary in milestone_lines(state):
		lines.append(String(line["text"]))
	if state.milestones.size() > MILESTONES_SHOWN:
		lines.append(tr("……还有 {count} 项").format({"count": state.milestones.size() - MILESTONES_SHOWN}))
	return "
".join(lines)


func _milestone_line(key: String, birthplace: bool) -> String:
	var catalog: ContentCatalog = GameContent.catalog()
	var kind: String = key.get_slice("/", 0)
	var id := StringName(key.substr(kind.length() + 1))
	if birthplace:
		var home: RegionDefinition = catalog.region(id)
		# TRANSLATORS: the character sheet's 历练 block: the region {name} the player was born in (New Game).
		return tr("生在{name}").format({"name": tr(home.display_name) if home != null else String(id)})
	match kind:
		"spar":
			var npc: NpcDefinition = catalog.npc(id)
			# TRANSLATORS: a 历练 line on the character sheet: the first spar won against {name}.
			return tr("切磋胜过{name}").format({"name": tr(npc.display_name) if npc != null else String(id)})
		"defeat":
			var npc: NpcDefinition = catalog.npc(id)
			# TRANSLATORS: a 历练 line: the first time {name} (someone of note) was beaten.
			return tr("击败{name}").format({"name": tr(npc.display_name) if npc != null else String(id)})
		"chain":
			var title: String = String(id)
			for chain: JournalChainDefinition in catalog.journal_chains():
				if chain.chain_id == id:
					title = tr(chain.title)
			# TRANSLATORS: a 历练 line: the story {name} (a 任务 chain's title) seen through.
			return tr("了结「{name}」").format({"name": title})
		"book":
			var item: ItemContentDefinition = catalog.item(id)
			# TRANSLATORS: a 历练 line: {name} (a book) read through.
			return tr("读通{name}").format({"name": tr(item.display_name) if item != null else String(id)})
		"region":
			var region: RegionDefinition = catalog.region(id)
			# TRANSLATORS: a 历练 line: the first time in {name} (a region).
			return tr("到过{name}").format({"name": tr(region.display_name) if region != null else String(id)})
		"place":
			var zone: ZoneDefinition = catalog.zone(id)
			# TRANSLATORS: a 历练 line: the first time at {name} (a named place).
			return tr("到过{name}").format({"name": tr(zone.display_name) if zone != null else String(id)})
		"force":
			# TRANSLATORS: a 历练 line: max_force reached {name} (a number) by 打坐.
			return tr("内力练到 {name}").format({"name": String(id)})
		"quest":
			var quest: StoryQuestDefinition = catalog.story_quest(id)
			# TRANSLATORS: a 历练 line: the quest {name} (its title) done.
			return tr("办成「{name}」").format({"name": tr(quest.title) if quest != null else String(id)})
	return key


## Everything the sheet shows, a line per label (tests and the log's checks); the seal's word
## stands before the title, as score.c writes the two.
func text() -> String:
	var lines: Array[String] = []
	for node: Node in find_children("*", "Label", true, false):
		var label := node as Label
		if not label.is_visible_in_tree() and is_inside_tree():
			continue
		if not label.visible or label.text.is_empty():
			continue
		lines.append(seal.word + label.text if label == rank else label.text)
	return "
".join(lines)


func _show_resource(key: StringName, resource: CharacterResourceState) -> void:
	resource_bars[key].show_track(resource.current, resource.effective, resource.maximum)
	resource_values[key].text = "%d / %d / %d" % [resource.current, resource.effective, resource.maximum]
	var hint: String = StatCell.stat_hint(key)
	cells[key].show_stat(StatCell.stat_name(key), hint)
	resource_values[key].tooltip_text = hint
	resource_bars[key].tooltip_text = hint


## A row of number cells, wrapping as the block's width allows.
func _cells(parent: Node, node_name: String, stat_ids: Array) -> void:
	var row := HFlowContainer.new()
	row.name = node_name
	row.add_theme_constant_override("h_separation", 14)
	parent.add_child(row)
	for stat_id: StringName in stat_ids:
		cells[stat_id] = StatCell.new(String(stat_id).capitalize().replace(" ", ""))
		row.add_child(cells[stat_id])


## One of the page's parts: a column of lines the page places as a whole.
func _column(node_name: String) -> VBoxContainer:
	var rows := VBoxContainer.new()
	rows.name = node_name
	rows.add_theme_constant_override("separation", 6)
	add_child(rows)
	return rows


func _heading(parent: Node, heading: String) -> Label:
	var title := Label.new()
	title.name = "Heading"
	title.text = heading
	title.theme_type_variation = &"HeadingLabel"
	parent.add_child(title)
	return title


## A thin line across a column, between who one is and what one has.
func _rule(parent: Node) -> void:
	var rule := ColorRect.new()
	rule.name = "Rule"
	rule.color = Color(UiPalette.BONE, 0.14)
	rule.custom_minimum_size.y = 2
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(rule)


func _line(parent: Node, node_name: String, text: String = "") -> Label:
	var label := Label.new()
	label.name = node_name
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if text.is_empty():
		# Filled in the shown language (tr()).
		label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	parent.add_child(label)
	return label


## One of 精/气/神: its name and current / effective / maximum over its bar. Both labels
## expand: the menu's layout wraps every label, and one left at its minimum would shrink
## to a column of single characters.
func _resource(parent: Node, key: StringName, color: Color) -> void:
	var column := VBoxContainer.new()
	column.name = String(key).capitalize()
	column.add_theme_constant_override("separation", 3)
	parent.add_child(column)
	var row := HBoxContainer.new()
	row.name = "Line"
	column.add_child(row)
	var name_label := StatCell.new("Caption")
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.add_theme_color_override("font_color", color.lightened(0.25))
	row.add_child(name_label)
	cells[key] = name_label
	var value := Label.new()
	value.name = "Value"
	value.mouse_filter = Control.MOUSE_FILTER_STOP
	value.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	value.size_flags_stretch_ratio = 3.0
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(value)
	resource_values[key] = value
	var bar := VitalBar.new("Bar", color)
	column.add_child(bar)
	resource_bars[key] = bar
