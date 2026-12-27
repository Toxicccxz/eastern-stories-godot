class_name CharacterSheet
extends Container
## The menu's 角色 page (角色页重做, DECISIONS「角色页」): who one is, shown as a painting and four
## tables on paper. At the left the player's 立绘 hangs as a scroll (PortraitScroll) under their name,
## the seal of what one is (RankSeal) struck on its paper with a small seal for each thing seen
## through; at the right four wells of one size, their headings on one line — 精气神 (bars that
## say three things each: VitalBar), 修为, 天赋 (the eight gifts as a star: GiftStar) and 装备 —
## and under them the 历练 as a road (DeedTrail). The facts are score.c's as before; every number
## is a StatCell with its line from stats_display.json, and 法力, 灵力, 杀气 and 加力 only once
## used (现代基线 C, DECISIONS「数值用到才出现」).

const Folio := preload("res://ui/world/character_folio.gd")
const NAME_INSET := Vector2(15, 6)

## The groove of a bar that is no 精气神, on the page's paper.
const WASH := Color("cdb185")

## What ails one, beside its pictures: folded beyond this width.
const AILS_MOST: float = 230.0

## Under this width the page stacks and scrolls.
const COMPACT_WIDTH: float = 900.0
const GAP: float = 14.0
## The scroll's column: its share of the page's width, within these.
const HUNG_SHARE: float = 0.24
const HUNG_LEAST: float = 236.0
const HUNG_MOST: float = 300.0
## The least height the scroll hangs at (the page scrolls under it).
const HUNG_HIGH: float = 300.0
## The page opening (seconds, all within one): the scroll let down, the seal struck on it, the
## wells in from the right one after the other, then together the bars run out, the star's rays
## grow and the marks are struck. With the menu's fade off (the suites) everything is there at once.
const OPEN_SCROLL: Vector2 = Vector2(0.0, 0.56)
const OPEN_SEAL: Vector2 = Vector2(0.5, 0.68)
const OPEN_WELLS: Vector2 = Vector2(0.28, 0.54)
const OPEN_WELL_STEP: float = 0.06
const OPEN_FILL: Vector2 = Vector2(0.55, 1.0)
## The scroll runs a little past its length (this share of it) and comes back, over the last of
## its time (this share of that).
const OPEN_PAST: float = 0.03
const OPEN_SETTLE: float = 0.18
const OPEN_BAR_STEP: float = 0.04
## How far a well comes in from (pixels).
const SLIDE: float = 18.0
## The seal's side on the scroll's paper.
const SEAL_SIDE: float = 52.0
const SEAL_BRUSH: int = 22
const SEAL_SIDE_SMALL: float = 40.0
const SEAL_BRUSH_SMALL: int = 16
## The name's sizes, largest first: the first that holds the whole name in the band is used.
const NAME_PIXEL_SIZES: Array[int] = [36, 18]
const NAME_GAP: int = 10
## The most of the band's width a name may take with the title still beside it.
const NAME_SHARE: float = 0.55
const HUNG_SHARE_COMPACT: float = 0.36
## The narrow page: 装备 beside 天赋 is never narrower than this, and lists what is on in one
## column under GEAR_TWO_COLUMNS.
const GEAR_LEAST: float = 250.0
const GEAR_TWO_COLUMNS: float = 360.0
## The wide page: 修为 over 装备 is never narrower than this.
const RIGHT_LEAST: float = 400.0

var identity: Label
## Gender and age under the name.
var about: Label
## The title beside the name (rankd.c's rank word is the seal).
var rank: Label
var seal: RankSeal
var portrait: PortraitScroll
## What ails one (the HUD's conditions line), or that nothing does: at the foot of 精气神.
var condition: Label
## Its pictures, before the words.
var condition_signs: ConditionSigns
## 精 / 气 / 神 and 内力 / 法力 / 灵力: each a row of its name, its bar and its numbers.
var resource_bars: Dictionary[StringName, VitalBar] = {}
var resource_values: Dictionary[StringName, Label] = {}
var force_bar: VitalBar
## The numbers by their stats_display.json IDs.
var cells: Dictionary[StringName, StatCell] = {}
## A2: unspent potential against the cap, and 落后补偿 while it applies (its whole line on the
## mouse and the keys).
var potential_cap: PairCell
var potential_bar: VitalBar
## 「已满，先去请教或自学」 under the bar while the unspent potential is at its cap (the pair's
## own text keeps the whole line).
var potential_full: Label
var catch_up: StatCell
var kills: StatCell
var burden_bar: VitalBar
var star: GiftStar
## 前两小时 A: the one-time 历练 rewards given (CharacterState.milestones), as a road.
var trail: DeedTrail
## The most 历练 marks the road shows; the rest is a count.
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

## The name over the scroll.
var _plate: VBoxContainer
## The wells in the order they come in: 精气神, 修为, 天赋, 装备, 历练.
var _wells: Array[PanelContainer] = []
## Where each well rests (the opening slides it there).
var _rests: Dictionary[PanelContainer, Rect2] = {}
var _tracks: GridContainer
## A bar's name label → its key (the page's text writes the name with its numbers).
var _track_of: Dictionary[Label, StringName] = {}
var _gear_grid: GridContainer
var _gear_shown: String = "-"
var _conditions: ConditionSystem = ConditionSystem.new()
## Seconds since the page opened; past the last of the OPEN_ times nothing moves but the scroll's
## tassels and petals.
var _opened: float = 10.0
## A refresh of 武学 also fills this sheet while it is hidden. Only acknowledge
## the numbers when the player actually stops here to read them.
var _last: Dictionary[StringName, int] = {}
var _now: Dictionary[StringName, int] = {}
var _read_in: float = 0.0
## The name band's first line: the name, the title beside it or (a long name) under it.
var _who: BoxContainer
## The D-pad walks the cells straight (DECISIONS「手柄焦点区」): the nearest cell that way, else
## on into the next well that way (_cross); the page's edges stop.
var _zone: FocusZone


func _init() -> void:
	name = "CharacterSheet"
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	_plate = VBoxContainer.new()
	_plate.name = "Plate"
	_plate.add_theme_constant_override("separation", 0)
	_plate.resized.connect(queue_redraw)
	add_child(_plate)
	_who = BoxContainer.new()
	_who.name = "Who"
	_who.add_theme_constant_override("separation", NAME_GAP)
	_plate.add_child(_who)
	identity = _line(_who, "Identity")
	identity.theme_type_variation = &"TitleLabel"
	identity.add_theme_font_override("font", GameTheme.pixel_font())
	identity.add_theme_color_override("font_color", HudArt.LIGHT)
	identity.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
	identity.set_meta(ResponsivePanelLayout.KEEPS_WIDTH, true)
	identity.autowrap_mode = TextServer.AUTOWRAP_OFF
	rank = _line(_who, "Rank")
	rank.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rank.size_flags_vertical = Control.SIZE_SHRINK_END
	rank.add_theme_color_override("font_color", UiPalette.GOLD)
	about = _line(_plate, "About")
	about.theme_type_variation = &"MutedLabel"
	about.add_theme_color_override("font_color", HudArt.PAPER)
	about.set_meta(ResponsivePanelLayout.KEEPS_WIDTH, true)
	about.autowrap_mode = TextServer.AUTOWRAP_OFF
	about.clip_text = true
	portrait = PortraitScroll.new()
	add_child(portrait)
	seal = RankSeal.new()
	seal.side = SEAL_SIDE
	seal.brush_px = SEAL_BRUSH
	seal.worn = UiPalette.PAPER.darkened(0.07)
	add_child(seal)
	_build_body()
	_build_progress()
	_build_nature()
	_build_gear()
	_build_deeds()
	var exits: Dictionary = {}
	for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		exits[side] = _cross.bind(side)
	_zone = FocusZone.mark(self, exits, Callable(), FocusZone.Step.BEAM)


## Where keys and pad start: the cell read last, else 精. The one page that opens on a cell, as
## it has nothing else (DECISIONS「手柄焦点区」).
func focus_target() -> Control:
	var read: Control = _zone.recall(self)
	return read if read != null else cells[&"essence"]


## Nothing straight that way nor within 45° (the foot of 天赋's star over the road): the next
## well that way beside the focused cell, its cell nearest straight on; null at the page's edge.
func _cross(side: Side) -> Control:
	var from: Control = get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	var own: PanelContainer = null
	for well: PanelContainer in _wells:
		if from != null and well.is_ancestor_of(from):
			own = well
			break
	if own == null:
		return null
	var centre: Vector2 = from.get_global_rect().get_center()
	var across: bool = side == SIDE_LEFT or side == SIDE_RIGHT
	var toward: float = -1.0 if side == SIDE_LEFT or side == SIDE_TOP else 1.0
	var edge: Rect2 = own.get_global_rect()
	var next: PanelContainer = null
	var nearest: float = INF
	for well: PanelContainer in _wells:
		var rect: Rect2 = well.get_global_rect()
		var gap: float = _past(edge, rect, side)
		var beside: bool = (rect.position.y <= centre.y and rect.end.y >= centre.y) if across else (rect.position.x <= centre.x and rect.end.x >= centre.x)
		if well != own and well.is_visible_in_tree() and beside and gap > -1.0 and gap < nearest:
			next = well
			nearest = gap
	if next == null:
		return null
	var best: Control = null
	var score: float = INF
	for node: Node in next.find_children("*", "Control", true, false):
		var cell := node as Control
		if cell.focus_mode != Control.FOCUS_ALL or not FocusNav.can_focus(cell):
			continue
		var offset: Vector2 = cell.get_global_rect().get_center() - centre
		var weighed: float = (offset.x if across else offset.y) * toward + absf(offset.y if across else offset.x) * 2.0
		if weighed < score:
			best = cell
			score = weighed
	return best


## How far `rect` lies past `edge` toward `side` (below 0: not past it).
static func _past(edge: Rect2, rect: Rect2, side: Side) -> float:
	match side:
		SIDE_LEFT:
			return edge.position.x - rect.end.x
		SIDE_RIGHT:
			return rect.position.x - edge.end.x
		SIDE_TOP:
			return edge.position.y - rect.end.y
	return rect.position.y - edge.end.y


## 精气神: a row each of name, bar and numbers, 内力 (and 法力, 灵力 once used) under them the
## same way; what the body needs in one muted line at the foot.
func _build_body() -> void:
	var rows: VBoxContainer = _well("Body", "精气神")
	cells[&"tracks"] = _heading_note(rows, "Columns", UiPalette.INK_SOFT)
	_tracks = GridContainer.new()
	_tracks.name = "Tracks"
	_tracks.columns = 3
	_tracks.add_theme_constant_override("h_separation", 12)
	_tracks.add_theme_constant_override("v_separation", 6)
	rows.add_child(_tracks)
	for entry: Array in [[&"essence", BattleHudPaint.bar_colour("essence"), 14.0], [&"vitality", BattleHudPaint.bar_colour("vitality"), 14.0], [&"spirit", BattleHudPaint.bar_colour("spirit"), 14.0], [&"force", BattleHudPaint.bar_colour("force"), 8.0], [&"mana", Color("a077bd"), 8.0], [&"atman", Color("c39a4c"), 8.0]]:
		_track(entry[0], entry[1], entry[2])
	force_bar = resource_bars[&"force"]
	var spacer := Control.new()
	spacer.name = "Spacer"
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.add_child(spacer)
	# What the body needs and, last on the line, what ails it: a long list of ailments goes to
	# a line of its own as the well's width tells.
	var foot: HFlowContainer = _cells(rows, "Supplies", [&"food", &"water", &"weight", &"enforce"], UiPalette.UMBER)
	foot.alignment = FlowContainer.ALIGNMENT_BEGIN
	var ails := HBoxContainer.new()
	ails.name = "Ailments"
	ails.add_theme_constant_override("separation", 6)
	foot.add_child(ails)
	condition_signs = ConditionSigns.new()
	ails.add_child(condition_signs)
	condition = _line(ails, "Condition")
	ails.set_meta(ResponsivePanelLayout.OWN_MINIMUM, true)
	condition.set_meta(ResponsivePanelLayout.OWN_MINIMUM, true)


## 修为: each number a pair, its name at the left and its value at the right; what one may still
## spend as a bar; 杀气, 综合评价 and the dead in one muted line at the foot.
func _build_progress() -> void:
	var rows: VBoxContainer = _well("Progress", "修为")
	catch_up = _heading_note(rows, "CatchUp", HudArt.RED)
	for stat_id: StringName in [&"combat_experience", &"potential"]:
		cells[stat_id] = PairCell.new(String(stat_id).capitalize().replace(" ", ""))
		rows.add_child(cells[stat_id])
	potential_cap = PairCell.new("PotentialCap")
	rows.add_child(potential_cap)
	potential_bar = VitalBar.new("PotentialBar", Color("bc7922"), 8.0)
	potential_bar.ground = WASH
	rows.add_child(potential_bar)
	# Full: said under the bar on a line of its own, which wraps where a language's words are long.
	potential_full = _line(rows, "PotentialFull")
	potential_full.add_theme_color_override("font_color", HudArt.RED)
	var spacer := Control.new()
	spacer.name = "Spacer"
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.add_child(spacer)
	var standing: HFlowContainer = _cells(rows, "Standing", [&"bellicosity", &"score"], UiPalette.UMBER)
	kills = StatCell.new("Kills")
	kills.add_theme_color_override("font_color", UiPalette.UMBER)
	standing.add_child(kills)


func _build_nature() -> void:
	var rows: VBoxContainer = _well("Nature", "天赋")
	star = GiftStar.new()
	star.base = NewPlayerInitializationPolicy.BIRTH_GIFT
	star.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rows.add_child(star)
	for stat_id: StringName in star.cells:
		cells[stat_id] = star.cells[stat_id]


## 装备: what one has on, two to a row; what one carries against what one can at the foot.
func _build_gear() -> void:
	var rows: VBoxContainer = _well("Gear", "装备")
	_gear_grid = GridContainer.new()
	_gear_grid.name = "Worn"
	_gear_grid.columns = 2
	_gear_grid.add_theme_constant_override("h_separation", 12)
	_gear_grid.add_theme_constant_override("v_separation", 6)
	rows.add_child(_gear_grid)
	var spacer := Control.new()
	spacer.name = "Spacer"
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.add_child(spacer)
	cells[&"burden"] = PairCell.new("Burden")
	rows.add_child(cells[&"burden"])
	burden_bar = VitalBar.new("BurdenBar", HudArt.BROWN, 6.0)
	burden_bar.ground = WASH
	rows.add_child(burden_bar)


## 历练: the road, its heading at its head.
func _build_deeds() -> void:
	var frame := PanelContainer.new()
	frame.name = "Milestones"
	frame.theme_type_variation = &"WellPanel"
	frame.add_theme_stylebox_override("panel", HudArt.margins(12, 6, 12, 8))
	add_child(frame)
	_wells.append(frame)
	trail = DeedTrail.new()
	frame.add_child(trail)
	var title := Label.new()
	title.name = "Heading"
	# TRANSLATORS: the character sheet's heading over the 历练 rewards the player has earned (A2, 前两小时 A).
	title.text = "历练"
	title.theme_type_variation = &"HeadingLabel"
	title.add_theme_color_override("font_color", HudArt.RED)
	trail.set_heading(title)


## The values to compare belong to the character, not the formatted strings.
## In particular, an increase in potential spent reduces the available amount.
func _figures(player: WorldPlayerRuntimeState, session: WorldSessionController) -> Dictionary[StringName, int]:
	var state := player.state
	var attr := state.attributes
	var numbers: Dictionary[StringName, int] = {
		&"essence": state.essence.current, &"vitality": state.vitality.current, &"spirit": state.spirit.current,
		&"force": state.recovery.inner_force.current, &"mana": state.recovery.mana.current, &"atman": state.recovery.atman.current,
		&"enforce": attr.force_factor, &"food": state.recovery.food, &"water": state.recovery.water,
		&"combat_experience": state.progression.combat_experience,
		&"potential": state.progression.potential - state.progression.potential_spent,
		&"bellicosity": attr.bellicosity, &"score": state.progression.score,
		&"strength": attr.strength, &"courage": attr.courage, &"intelligence": attr.intelligence, &"spirituality": attr.spirituality,
		&"composure": attr.composure, &"personality": attr.personality, &"constitution": attr.constitution, &"karma": attr.karma,
	}
	if session != null:
		numbers[&"burden"] = session.inventory_state().contents_weight(ContainmentEndpoint.new(ContainmentEndpoint.Kind.CHARACTER, player.character_id))
	return numbers


func remember(player: WorldPlayerRuntimeState, session: WorldSessionController) -> void:
	_last = _figures(player, session)
	_now = _last


func _read_changes() -> void:
	if not is_visible_in_tree() or _now.is_empty():
		return
	if not _last.is_empty() and GameContent.catalog().pacing().feel.menu_fade_seconds > 0.0:
		for key: StringName in _now:
			var delta: int = _now[key] - _last.get(key, _now[key])
			if delta == 0:
				continue
			if resource_bars.has(key):
				ActionFeedback.within(resource_bars[key], delta)
				continue
			var cell: StatCell = potential_cap if key == &"potential" else cells[key]
			if cell is PairCell:
				ActionFeedback.within(cell, delta, (cell as PairCell).gap)
			else:
				# Short runs such as food and water share one line with conditions.
				ActionFeedback.pulse(cell, delta > 0)
	_last = _now


## Fills the sheet from the player's state, in the shown language.
func refresh(player: WorldPlayerRuntimeState, session: WorldSessionController) -> void:
	if player == null:
		return
	var state: CharacterState = player.state
	var numbers := _figures(player, session)
	identity.text = (tr("(鬼气) ") if state.ghost else "") + player.facts.display_name
	# TRANSLATORS: the character sheet (score), under the name: gender and age.
	about.text = tr("{gender} · {age}岁").format({"gender": tr(state.gender), "age": player.facts.age})
	# rankd.c's rank (【 武  者 】) is the seal on the scroll; the title stands beside the name.
	seal.show_rank(tr(RankWords.query_rank(state.gender, state.affiliation.class_id, CrimeRecord.thief(state), state.ghost)), "")
	rank.text = player.shown_title()
	portrait.show_seals(_seen_through(state))
	_show_gear(player)
	var conditions: Array[StringName] = ConditionSigns.of(state)
	var ailing: Array[String] = ConditionSigns.names(conditions, _conditions)
	# With no water nothing comes back, with no food none of the inner powers (DECISIONS「口渴和饿」).
	for supply: StringName in Supplies.BOTH:
		if Supplies.level(state, supply, player.body_facts.body_weight) == Supplies.Level.OUT:
			ailing.append(Supplies.word(supply, Supplies.Level.OUT))
	# TRANSLATORS: the character sheet, at the foot of 精气神: nothing ails one (no poison, no drink, no cold).
	var hale: String = tr("无恙")
	# TRANSLATORS: between two conditions on the HUD (蛇毒).
	condition.text = tr("、").join(ailing) if not ailing.is_empty() else hale
	# As wide as its words; a long list folds rather than widen the well.
	condition.custom_minimum_size.x = minf(AILS_MOST, ceilf(condition.get_theme_font(&"font").get_string_size(condition.text, HORIZONTAL_ALIGNMENT_LEFT, -1, condition.get_theme_font_size(&"font_size")).x) + 1.0)
	condition_signs.show_conditions(conditions)
	condition.add_theme_color_override("font_color", HudArt.RED if not ailing.is_empty() else HudArt.BROWN)
	cells[&"tracks"].show_stat(StatCell.stat_name(&"tracks"), StatCell.stat_hint(&"tracks"))
	_show_track(state, &"essence", state.essence.current, state.essence.effective, state.essence.maximum, true)
	_show_track(state, &"vitality", state.vitality.current, state.vitality.effective, state.vitality.maximum, true)
	_show_track(state, &"spirit", state.spirit.current, state.spirit.effective, state.spirit.maximum, true)
	_show_track(state, &"force", state.recovery.inner_force.current, state.recovery.inner_force.maximum, state.recovery.inner_force.maximum, false)
	_show_track(state, &"mana", state.recovery.mana.current, state.recovery.mana.maximum, state.recovery.mana.maximum, false)
	_show_track(state, &"atman", state.recovery.atman.current, state.recovery.atman.maximum, state.recovery.atman.maximum, false)
	for key: StringName in [&"enforce", &"food", &"water", &"combat_experience", &"bellicosity", &"score"]:
		_show(state, key, str(numbers[key]))
	for supply: StringName in Supplies.BOTH:
		HudArt.tint(cells[supply], HudArt.RED if Supplies.level(state, supply, player.body_facts.body_weight) == Supplies.Level.OUT else UiPalette.UMBER)
	# TRANSLATORS: the character sheet: potential and the potential spent.
	_show(state, &"potential", tr("{potential}（已用 {spent}）").format({"potential": state.progression.potential, "spent": state.progression.potential_spent}))
	_show_pacing(player, numbers[&"potential"])
	# TRANSLATORS: the character sheet, score.c's line: the NPCs the player has killed.
	kills.show_stat(tr("总共杀过 {kills} 个人。").format({"kills": state.progression.kills}), StatCell.stat_hint(&"kills"))
	for stat_id: StringName in GiftStar.ORDER:
		_show(state, stat_id, str(numbers[stat_id]))
		star.show_gift(stat_id, numbers[stat_id])
	var lines: Array[Dictionary] = milestone_lines(state)
	lines.reverse()
	trail.show_deeds(lines, state.milestones.size())
	if session != null:
		var carried: int = numbers[&"burden"]
		_show(state, &"burden", "%d / %d" % [carried, player.maximum_encumbrance])
		burden_bar.show_track(mini(carried, player.maximum_encumbrance), player.maximum_encumbrance, player.maximum_encumbrance)
		burden_bar.tooltip_text = StatCell.stat_hint(&"burden")
		_show(state, &"weight", str(player.body_facts.body_weight))
	_now = numbers
	if _read_in <= 0.0:
		_read_changes()
	queue_sort()


## What one has seen through, oldest first, by kind (the road's sealed kinds): the small seals on
## the scroll.
func _seen_through(state: CharacterState) -> PackedStringArray:
	var keys: Array[String] = state.milestones.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return int(state.milestones[a]) < int(state.milestones[b]))
	var kinds := PackedStringArray()
	for key: String in keys:
		var kind: String = key.get_slice("/", 0)
		if DeedTrail.SEALED.has(kind):
			kinds.append(kind)
	return kinds


## What one has on, weapons first: a picture and a name each; made again only when it changes.
func _show_gear(player: WorldPlayerRuntimeState) -> void:
	var worn_ids: Dictionary[StringName, StringName] = {}
	var equipment: EquipmentState = player.state.equipment
	if equipment != null:
		if equipment.primary_weapon() != null:
			worn_ids[PlayerPortrait.PRIMARY] = equipment.primary_weapon().weapon_id
		if equipment.secondary_weapon() != null:
			worn_ids[PlayerPortrait.SECONDARY] = equipment.secondary_weapon().weapon_id
	if player.armor != null:
		for slot: StringName in player.armor.occupied_slots():
			var worn: EquippedArmorRef = player.armor.equipped_ref_in_slot(slot)
			if worn != null:
				worn_ids[slot] = worn.item_definition_id
	portrait.figure_art.dress(PersonPortraits.player_id(String(player.state.gender)), worn_ids)
	var ids: Array[StringName] = worn_ids.values()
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
		row.draw.connect(Folio.gear_socket.bind(row))
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_theme_constant_override("separation", 8)
		var picture := TextureRect.new()
		picture.name = "Picture"
		picture.custom_minimum_size = Vector2(28, 28)
		picture.set_meta(ResponsivePanelLayout.KEEPS_WIDTH, true)
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		picture.texture = icons.icon(base) if icons != null else null
		picture.set_meta(&"item", base)
		row.add_child(picture)
		var cell := StatCell.new("Name")
		cell.add_theme_color_override("font_color", UiPalette.INK)
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.set_meta(ResponsivePanelLayout.KEEPS_WIDTH, true)
		cell.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		cell.clip_text = true
		cell.show_stat(tr(item.display_name), tr(item.display_name))
		row.add_child(cell)
		_gear_grid.add_child(row)
		gear_names.append(cell)


func _on_icon_ready(item_definition_id: StringName, texture: Texture2D) -> void:
	for picture: Node in _gear_grid.find_children("Picture", "TextureRect", true, false):
		if picture.get_meta(&"item", &"") == item_definition_id:
			(picture as TextureRect).texture = texture


## The name in the pixel face, as large as lets it stand whole in the band's `room`; the title beside
## it where both have room, else under it. Set where the page is laid out: the menu's layout
## takes a size it did not see at first off again each time it restyles.
func _fit_name(room: float) -> void:
	var font: Font = GameTheme.pixel_font()
	var px: int = 0
	var wide: float = 0.0
	for candidate: int in NAME_PIXEL_SIZES:
		px = candidate
		wide = font.get_string_size(identity.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		if wide <= room:
			break
	if not identity.has_theme_font_size_override("font_size") or identity.get_theme_font_size(&"font_size") != px:
		identity.add_theme_font_size_override("font_size", px)
	# A name no size holds is cut short, whole in its hint.
	var over: bool = wide > room
	identity.clip_text = over
	# (Trimming asks for no width at all: only on a name that is cut.)
	identity.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS if over else TextServer.OVERRUN_NO_TRIMMING
	identity.tooltip_text = identity.text if over else ""
	identity.mouse_filter = Control.MOUSE_FILTER_STOP if over else Control.MOUSE_FILTER_IGNORE
	_who.vertical = over or (not rank.text.is_empty() and wide > room * NAME_SHARE)


# --- the page's own layout ---


func _notification(what: int) -> void:
	if what == NOTIFICATION_SORT_CHILDREN:
		_arrange()
	elif what == NOTIFICATION_VISIBILITY_CHANGED and is_visible_in_tree():
		_open()


## The heights the two rows of wells and the road ask for: [精气神 | 修为], [天赋 | 装备], 历练.
func _asked() -> Vector3:
	return Vector3(
		maxf(_wells[0].get_combined_minimum_size().y, _wells[1].get_combined_minimum_size().y),
		maxf(_wells[2].get_combined_minimum_size().y, _wells[3].get_combined_minimum_size().y),
		_wells[4].get_combined_minimum_size().y)


## Give the wide page room for 天赋 at full type. The leaves can be equal, or 天赋
## can take space from 修为 down to RIGHT_LEAST. Narrow the scroll first, then
## stack (zero here) if even the narrowest scroll would crowd the names.
func _wide_scroll(nature: float) -> float:
	var room: float = size.x - 2.0 * GAP - nature - minf(nature, RIGHT_LEAST)
	if size.x < COMPACT_WIDTH or room < HUNG_LEAST:
		return 0.0
	return clampf(floorf(size.x * HUNG_SHARE), HUNG_LEAST, minf(room, HUNG_MOST))


func _get_minimum_size() -> Vector2:
	if _plate == null or _wells.size() < 5:
		return Vector2.ZERO
	var asked: Vector3 = _asked()
	var band: float = _plate.get_combined_minimum_size().y + 2 * NAME_INSET.y
	if size.x > 0.0 and is_zero_approx(_wide_scroll(_nature_asks())):
		var beside: float = _wells[0].get_combined_minimum_size().y + GAP + _wells[1].get_combined_minimum_size().y
		return Vector2(0, maxf(band + HUNG_HIGH, beside) + GAP + asked.y + GAP + asked.z)
	return Vector2(0, maxf(band + HUNG_HIGH, asked.x + asked.y + asked.z + GAP * 2.0))


func _arrange() -> void:
	if _wells.size() < 5 or size.x < 2 * NAME_INSET.x / HUNG_SHARE_COMPACT:
		return
	var wide: float = size.x
	var high: float = size.y
	var asked: Vector3 = _asked()
	var nature: float = _nature_asks()
	var hung: float = _wide_scroll(nature)
	var compact: bool = is_zero_approx(hung)
	if compact:
		hung = floorf(wide * HUNG_SHARE_COMPACT)
	var name_room := hung - NAME_INSET.x * 2
	_fit_name(name_room)
	var band: float = _plate.get_combined_minimum_size().y + NAME_INSET.y * 2
	fit_child_in_rect(_plate, Rect2(NAME_INSET, Vector2(name_room, band - NAME_INSET.y * 2)))
	if compact:
		# Narrow: the scroll beside 精气神 over 修为, then 天赋 beside 装备, then the road.
		var first: float = _wells[0].get_combined_minimum_size().y
		var second: float = _wells[1].get_combined_minimum_size().y
		var top: float = maxf(band + HUNG_HIGH, first + GAP + second)
		fit_child_in_rect(portrait, Rect2(0, band, hung, top - band))
		_rest(0, Rect2(hung + GAP, 0, wide - hung - GAP, first))
		_rest(1, Rect2(hung + GAP, first + GAP, wide - hung - GAP, top - first - GAP))
		# 天赋 takes what its longest names ask beside the star (a long language: never a
		# smaller face), from 装备, which holds a few names and its 负重.
		var half: float = floorf((wide - GAP) * 0.5)
		half = clampf(nature, half, maxf(half, wide - GAP - GEAR_LEAST))
		_gear_grid.columns = 2 if wide - half - GAP >= GEAR_TWO_COLUMNS else 1
		_rest(2, Rect2(0, top + GAP, half, asked.y))
		_rest(3, Rect2(half + GAP, top + GAP, wide - half - GAP, asked.y))
		_rest(4, Rect2(0, top + GAP * 2.0 + asked.y, wide, asked.z))
	else:
		# The scroll down the whole left; at its right two rows of two wells of one size (a row
		# that asks for more takes it from the other), the road under them.
		fit_child_in_rect(portrait, Rect2(0, band, hung, high - band))
		_gear_grid.columns = 2
		var x: float = hung + GAP
		# The left leaf is as wide as 天赋's names ask where that is more than half (the book
		# has one spine: 精气神 over it goes with it).
		var column: float = maxf(nature, floorf((wide - x - GAP) * 0.5))
		var room: float = high - asked.z - GAP * 2.0
		var first: float = floorf(room * 0.5)
		if asked.x > first:
			first = asked.x
		elif asked.y > room - first:
			first = maxf(asked.x, room - asked.y)
		var second: float = maxf(asked.y, room - first)
		_rest(0, Rect2(x, 0, column, first))
		_rest(1, Rect2(x + column + GAP, 0, wide - x - column - GAP, first))
		_rest(2, Rect2(x, first + GAP, column, second))
		_rest(3, Rect2(x + column + GAP, first + GAP, wide - x - column - GAP, second))
		_rest(4, Rect2(x, first + second + GAP * 2.0, wide - x, asked.z))
	# The seal of what one is, struck on the paper's lower left: smaller on a small scroll.
	var paper: Rect2 = portrait.paper()
	var small: bool = paper.size.x < SEAL_SIDE * 4.2
	seal.side = SEAL_SIDE_SMALL if small else SEAL_SIDE
	seal.brush_px = SEAL_BRUSH_SMALL if small else SEAL_BRUSH
	seal.update_minimum_size()
	var struck: Vector2 = seal.get_combined_minimum_size()
	portrait.corner = struck
	fit_child_in_rect(seal, Rect2(portrait.position + Vector2(paper.position.x + 5.0, paper.end.y - struck.y - 5.0), struck))
	update_minimum_size()
	_show_opening()


## The width 天赋's well asks: every gift's name whole beside the star.
func _nature_asks() -> float:
	return ceilf(star.asked_width() + _wells[2].get_theme_stylebox(&"panel").get_minimum_size().x)


## The book stays on the desk as the writing appears. A short page has
## a second leaf across the full width below the end of the hanging scroll.
func _draw() -> void:
	if _rests.size() < 5 or not get_rect().has_area():
		return
	Folio.name_plate(self, Rect2(0, 0, portrait.size.x, portrait.position.y))
	var body: Rect2 = _rests[_wells[0]]
	var progress: Rect2 = _rests[_wells[1]]
	var gifts: Rect2 = _rests[_wells[2]]
	var road: Rect2 = _rests[_wells[4]]
	var spine := gifts.end.x + GAP * 0.5
	var foot := road.position.y - GAP * 0.5
	if is_zero_approx(gifts.position.x):
		Folio.paper(self, body.merge(progress), 0, body.end.y + GAP * 0.5, 0)
		Folio.paper(self, gifts.merge(road), spine, 0, foot)
	else:
		Folio.paper(self, body.merge(road), spine, body.end.y + GAP * 0.5, foot)


func _rest(index: int, rect: Rect2) -> void:
	if not _rests.has(_wells[index]) or _rests[_wells[index]] != rect:
		_rests[_wells[index]] = rect
		queue_redraw()
	fit_child_in_rect(_wells[index], rect)


# --- the page opening ---


## The page comes up: with the menu's fade off (the feel's menu_fade_ms 0: the suites) at once.
func _open() -> void:
	var moving: bool = not MenuMotion.switching(self) and GameContent.catalog().pacing().feel.menu_fade_seconds > 0.0
	_read_in = 0.0
	if GameContent.catalog().pacing().feel.menu_fade_seconds > 0.0:
		_read_in = OPEN_FILL.x + 0.18 if moving else MenuMotion.SETTLE_SECONDS
	_opened = 0.0 if moving else 10.0
	_show_opening()
	set_process(true)


func finish_opening() -> void:
	_opened = 10.0
	_read_in = minf(_read_in, MenuMotion.SETTLE_SECONDS)
	_show_opening()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	if _opened < 2.0:
		_opened += delta
		_show_opening()
	if _read_in > 0.0:
		_read_in = maxf(0.0, _read_in - delta)
		if _read_in == 0.0:
			_read_changes()
	if _opened >= 2.0 and _read_in == 0.0:
		set_process(false)


func _show_opening() -> void:
	# The scroll comes down and settles: a little past its length and back.
	var down: float = clampf((_opened - OPEN_SCROLL.x) / (OPEN_SCROLL.y - OPEN_SCROLL.x), 0.0, 1.0)
	if down < 1.0 - OPEN_SETTLE:
		var run: float = down / (1.0 - OPEN_SETTLE)
		portrait.unrolled = (1.0 + OPEN_PAST) * (4.0 * run * run * run if run < 0.5 else 1.0 - pow(-2.0 * run + 2.0, 3.0) * 0.5)
	else:
		portrait.unrolled = 1.0 + OPEN_PAST * pow(1.0 - (down - (1.0 - OPEN_SETTLE)) / OPEN_SETTLE, 2.0)
	seal.struck = _eased(OPEN_SEAL)
	for index: int in _wells.size():
		var well: PanelContainer = _wells[index]
		var came: float = _eased(OPEN_WELLS + Vector2(OPEN_WELL_STEP, OPEN_WELL_STEP) * float(index))
		well.modulate.a = came
		if _rests.has(well):
			well.position.x = _rests[well].position.x + (1.0 - came) * SLIDE
	var index: int = 0
	for key: StringName in resource_bars:
		resource_bars[key].shown = _eased(OPEN_FILL + Vector2(OPEN_BAR_STEP, 0.0) * float(index))
		index += 1
	potential_bar.shown = _eased(OPEN_FILL)
	burden_bar.shown = _eased(OPEN_FILL)
	star.grown = _eased(OPEN_FILL)
	trail.struck = _eased(OPEN_FILL)
	portrait.struck = _eased(OPEN_FILL)


## How far `span` (its start and end, seconds) has run since the page opened, eased out.
func _eased(span: Vector2) -> float:
	var t: float = clampf((_opened - span.x) / maxf(0.001, span.y - span.x), 0.0, 1.0)
	return 1.0 - pow(1.0 - t, 3.0)


## A number's cell: its name and `value`, or nothing while it has no use.
func _show(state: CharacterState, stat_id: StringName, value: String) -> void:
	var cell: StatCell = cells[stat_id]
	cell.visible = GameContent.catalog().stat_shown(stat_id, state)
	if cell is PairCell:
		(cell as PairCell).show_pair(StatCell.stat_name(stat_id), value, StatCell.stat_hint(stat_id))
	else:
		cell.show_stat("%s %s" % [StatCell.stat_name(stat_id), value], StatCell.stat_hint(stat_id))


## One of the bars' rows: its name, how far it is run and its numbers (current / effective /
## maximum where a wound can hold it down, else current / maximum); nothing while it has no use.
func _show_track(state: CharacterState, key: StringName, current: int, effective: int, maximum: int, wounds: bool) -> void:
	var used: bool = GameContent.catalog().stat_shown(key, state)
	var hint: String = StatCell.stat_hint(key)
	cells[key].visible = used
	resource_bars[key].visible = used
	resource_values[key].visible = used
	cells[key].show_stat(StatCell.stat_name(key), hint)
	resource_bars[key].show_track(current, effective, maximum)
	resource_bars[key].tooltip_text = hint
	resource_values[key].text = "%d / %d / %d" % [current, effective, maximum] if wounds else "%d / %d" % [current, maximum]
	resource_values[key].tooltip_text = hint


## Native (A2): the potential the player can keep unspent, and the catch-up where they are.
func _show_pacing(player: WorldPlayerRuntimeState, unspent: int) -> void:
	var state: CharacterState = player.state
	var cap: int = WorldProgressionRewards.potential_cap(state)
	# TRANSLATORS: the character sheet (A2): unspent potential / the most kept unspent; full when it is there.
	var full: String = tr("（已满，先去请教或自学）") if unspent >= cap else ""
	potential_cap.show_line(tr("可用潜能 {unspent} / {cap}").format({"unspent": unspent, "cap": cap}), StatCell.stat_hint(&"potential"), full)
	potential_full.text = full.strip_edges()
	potential_full.visible = not full.is_empty()
	potential_bar.show_track(mini(unspent, cap), cap, cap)
	potential_bar.tooltip_text = StatCell.stat_hint(&"potential")
	var location: WorldLocationState = player.world_location()
	var zone_id: StringName = &"" if location == null else location.zone_id
	var percent: int = WorldProgressionRewards.catch_up_percent(state, zone_id)
	catch_up.visible = percent > 0
	if percent > 0:
		var region: RegionDefinition = WorldProgressionRewards.region_of_zone(zone_id)
		# TRANSLATORS: the character sheet (A2 落后补偿): {region} recommends {recommended} combat experience; below it the player's gains are {percent}% larger.
		var whole: String = tr("落后补偿：{region}推荐实战经验 {recommended}，你在这里所得的经验和潜能 +{percent}%，赶上后恢复。").format({
			"region": tr(region.display_name), "recommended": region.recommended_exp, "percent": percent,
		})
		# TRANSLATORS: the character sheet (A2 落后补偿), a short mark beside the 修为 heading: the player's gains are {percent}% larger here (the whole sentence is its hint).
		catch_up.show_stat(tr("落后补偿 +{percent}%").format({"percent": percent}), whole)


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
	return "\n".join(lines)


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


## Everything the sheet shows, a line per label (tests and the log's checks): rankd.c's rank
## word before the title as score.c writes the two, and a bar's name with its numbers.
func text() -> String:
	var lines: Array[String] = []
	var numbers: Array = resource_values.values()
	for node: Node in find_children("*", "Label", true, false):
		var label := node as Label
		if not label.visible or numbers.has(label) or label == potential_full:
			continue
		if label == rank:
			lines.append(seal.written + label.text)
		elif not label.text.is_empty():
			lines.append("%s %s" % [label.text, resource_values[_track_of[label]].text] if _track_of.has(label) else label.text)
	return "\n".join(lines)


## A line of small numbers, wrapping as the well's width allows.
func _cells(parent: Node, node_name: String, stat_ids: Array, colour: Color) -> HFlowContainer:
	var row := HFlowContainer.new()
	row.name = node_name
	row.set_meta(&"own_separation", true)
	row.add_theme_constant_override("h_separation", 18)
	row.add_theme_constant_override("v_separation", 4)
	parent.add_child(row)
	for stat_id: StringName in stat_ids:
		cells[stat_id] = StatCell.new(String(stat_id).capitalize().replace(" ", ""))
		cells[stat_id].add_theme_color_override("font_color", colour)
		row.add_child(cells[stat_id])
	return row


## One of the page's wells: a recess with its heading and a thin line after it across the well,
## every well's the same; returns the well's column of rows (its first child the heading's row,
## "Head", where a well puts a word at its right).
func _well(node_name: String, heading: String) -> VBoxContainer:
	var frame := PanelContainer.new()
	frame.name = node_name
	frame.theme_type_variation = &"WellPanel"
	frame.add_theme_stylebox_override("panel", HudArt.margins(17, 12, 17, 10))
	add_child(frame)
	_wells.append(frame)
	var rows := VBoxContainer.new()
	rows.name = "Rows"
	rows.add_theme_constant_override("separation", 6)
	frame.add_child(rows)
	var head := HBoxContainer.new()
	head.name = "Head"
	head.add_theme_constant_override("separation", 8)
	rows.add_child(head)
	var chop := Control.new()
	chop.name = "Chop"
	chop.custom_minimum_size = Vector2(22, 22)
	chop.set_meta(ResponsivePanelLayout.KEEPS_WIDTH, true)
	chop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chop.draw.connect(Folio.chop.bind(chop, _wells.size() - 1))
	head.add_child(chop)
	var title := Label.new()
	title.name = "Heading"
	title.text = heading
	title.theme_type_variation = &"HeadingLabel"
	title.add_theme_color_override("font_color", HudArt.BROWN)
	title.set_meta(ResponsivePanelLayout.KEEPS_WIDTH, true)
	head.add_child(title)
	var rule := ColorRect.new()
	rule.name = "Rule"
	rule.color = Folio.FADE
	rule.custom_minimum_size.y = 1
	rule.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rule.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(rule)
	return rows


## Give the note most of the space after the title, leaving some for the rule.
## Longer translations wrap within the column as the menu reflows.
func _heading_note(rows: VBoxContainer, node_name: String, colour: Color) -> StatCell:
	var note := StatCell.new(node_name)
	note.add_theme_color_override("font_color", colour)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	note.size_flags_stretch_ratio = 6.0
	rows.get_node("Head").add_child(note)
	return note


func _line(parent: Node, node_name: String) -> Label:
	var label := Label.new()
	label.name = node_name
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# Filled in the shown language (tr()).
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	parent.add_child(label)
	return label


## A bar's row in the 精气神 well: its name, the bar, its numbers at the right.
func _track(key: StringName, colour: Color, high: float) -> void:
	var caption := StatCell.new(String(key).capitalize())
	caption.set_meta(ResponsivePanelLayout.KEEPS_WIDTH, true)
	caption.add_theme_color_override("font_color", colour.darkened(0.48))
	_tracks.add_child(caption)
	cells[key] = caption
	_track_of[caption] = key
	var bar := VitalBar.new(String(key).capitalize() + "Bar", colour, high)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_tracks.add_child(bar)
	resource_bars[key] = bar
	var value := Label.new()
	value.name = String(key).capitalize() + "Value"
	value.add_theme_color_override("font_color", UiPalette.INK)
	value.mouse_filter = Control.MOUSE_FILTER_STOP
	value.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	value.set_meta(ResponsivePanelLayout.KEEPS_WIDTH, true)
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_tracks.add_child(value)
	resource_values[key] = value
