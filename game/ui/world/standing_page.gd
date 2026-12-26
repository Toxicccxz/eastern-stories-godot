class_name StandingPage
extends Container

## The menu's 声望 page (势力线第一批; DECISIONS「势力名册」「声望页」): a beam of banners, one for
## each 势力 the player has had dealings with (FactionDefinition: a house none of whose lines
## holds hangs none), in their layers (门派 / 交情 / 秘密, a plaque over each run), and under them
## a paper with what the chosen house thinks of the player — the sentences whose conditions hold
## now, in authored order. Sentences only, never a number (owner 2026-11-09).
##
## Presentation only (owner 2026-12-05「甲」, the 旗阵 sample): which houses show, which sentences
## hold and in what order are FactionDefinition's, unchanged. The page adds a house's crest and
## cloth colour (its `crest` and `banner`) and the face of whoever speaks for it (`face`), shown
## once the player has met that person under any of their definitions (seen_npcs, through the
## card they share).

# TRANSLATORS: the 声望 page while no house has anything to say of the player.
const NOTHING_YET: String = "江湖上还没有哪一家记得你。"
const BEAM_TOP: float = 28.0
const BEAM_HIGH: float = 16.0
const BEAM_INSET: float = 14.0
const BANNER_GAP: float = 12.0
const LAYER_GAP: float = 34.0
const BANNER_LEAST: float = 50.0
const BANNER_MOST: float = 100.0
## The cloth's share of the page's height; a low page (a 1280×720 window) hangs short banners
## with the crest alone, and leaves the height to the paper.
const CLOTH_SHARE: float = 0.4
const CLOTH_SHARE_LOW: float = 0.3
const LOW_UNDER: float = 420.0
const CLOTH_LEAST: float = 100.0
const CLOTH_MOST: float = 290.0
const PAPER_GAP: float = 34.0
const PAPER_INSET: float = 0.05
const LEAST_HIGH: float = 320.0
## The opening: the banners come down one after the other.
const OPEN_FIRST: float = 0.1
const OPEN_STEP: float = 0.06
const OPEN: float = 0.45
## The paper comes up from a little below as the choice changes.
const RISE: float = 14.0
const RISE_SECONDS: float = 0.22


class House:
	extends RefCounted
	var faction: FactionDefinition
	var lines: Array[String] = []
	var member: bool = false
	var face: Texture2D


var banners: Array[StandingBanner] = []
var verdict: StandingVerdict
var _nothing: Label
var _houses: Array[House] = []
var _chosen: StringName = &""
var _signature: String = "-"
var _opened: float = 100.0
var _picked: float = 100.0
## Only the sentences and membership seen on this journey count as dealings. A new
## portrait or a different translation can rebuild the page without changing either.
var _last: Dictionary[StringName, House] = {}
var _remembered: bool = false
var _read_in: float = 0.0
## Where each layer's plaque stands on the beam: [layer, x].
var _plaques: Array = []
var _paper_top: float = 0.0
var _rise: Tween


func _init() -> void:
	name = "StandingPage"
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	_nothing = Label.new()
	_nothing.name = "Nothing"
	_nothing.text = NOTHING_YET
	_nothing.add_theme_color_override("font_color", UiPalette.INK)
	_nothing.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_nothing.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# The sentence is a message of its own (the POT knows it): translated as the page shows.
	_nothing.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_INHERIT
	add_child(_nothing)
	verdict = StandingVerdict.new()
	verdict.hide()
	add_child(verdict)
	set_process(false)


func _get_minimum_size() -> Vector2:
	return Vector2(0.0, LEAST_HIGH)


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_SORT_CHILDREN:
			_arrange()
		NOTIFICATION_READY:
			# A script with _process is set processing as it becomes ready: nothing runs while
			# the page is not shown, or the feel is off.
			play_open()
		NOTIFICATION_VISIBILITY_CHANGED:
			if is_visible_in_tree():
				play_open()
			else:
				_still()
				_settle_paper()


## At the start of a journey, including a loaded one. Read no pictures and build no controls.
func remember(test: Callable, state: CharacterState) -> void:
	if state != null and test.is_valid():
		_keep(_read(test))


func _keep(houses: Array[House]) -> void:
	_last.clear()
	for house: House in houses:
		_last[house.faction.faction_id] = house
	_remembered = true


func _read(test: Callable) -> Array[House]:
	var houses: Array[House] = []
	for faction: FactionDefinition in GameContent.catalog().factions():
		var lines: Array[String] = faction.shown(test)
		if lines.is_empty():
			continue
		var house := House.new()
		house.faction = faction
		house.lines = lines
		house.member = faction.member(test)
		houses.append(house)
	return houses


## `test`: a condition -> whether it holds for the player now
## (WorldSessionController.quest_condition_test()); none, no banners. `state`: the player's
## (whom they have met: the faces); none, crests alone.
func fill(test: Callable, state: CharacterState = null) -> void:
	var met: Dictionary[String, bool] = _met(state)
	var houses: Array[House] = _read(test)
	var signed: PackedStringArray = [TranslationServer.get_locale()]
	for house: House in houses:
		var faction: FactionDefinition = house.faction
		if not faction.face.is_empty() and met.has(faction.face):
			house.face = PersonPortraits.bust(faction.face)
		signed.append("%s|%s|%s|%s" % [faction.faction_id, house.member, house.face != null, "|".join(house.lines)])
	var signature: String = "\n".join(signed)
	if signature == _signature:
		return
	_signature = signature
	_houses = houses
	_rebuild()
	_mark_changes()


## A quick pass through this tab leaves its news for the next visit. Wait until the
## player has stayed and the cloth has come down before counting it as seen.
func _mark_changes() -> void:
	if not is_visible_in_tree() or _signature == "-":
		return
	if not _remembered or not _moving():
		_keep(_houses)
		return
	_read_in = MenuMotion.SETTLE_SECONDS
	for index: int in _houses.size():
		var house: House = _houses[index]
		var old: House = _last.get(house.faction.faction_id)
		if old == null or old.member != house.member or old.lines != house.lines:
			banners[index].stitch = 0.0


## The page is shown: the banners come down one after the other (about 0.9 s for seven, 1.2 s for all twelve),
## then sway a little for as long as the page is up.
func play_open() -> void:
	_mark_changes()
	if not _moving() or not is_visible_in_tree():
		_still()
		return
	var turning: bool = MenuMotion.switching(self)
	_opened = 100.0 if turning else 0.0
	_picked = 100.0
	for banner: StandingBanner in banners:
		banner.unrolled = 1.0 if turning else 0.0
	set_process(true)


## Every text the page shows, one per line (tests): for each house its name, layer and place on
## a line, then each sentence; with no house, the one sentence that says so.
func shown_text() -> String:
	var lines: Array[String] = []
	if _houses.is_empty():
		lines.append(_nothing.text)
	for house: House in _houses:
		lines.append(_title_line(house.faction))
		for line: String in house.lines:
			lines.append(ShownText.of("· " + tr(line)))
	return "\n".join(lines)


## The houses on the beam, from the left.
func house_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for house: House in _houses:
		ids.append(house.faction.faction_id)
	return ids


func chosen() -> StringName:
	return _chosen


## Chooses the house `id` (tests; a banner taking the focus does the same).
func choose(id: StringName) -> void:
	if _house(id) == null or id == _chosen:
		return
	_chosen = id
	# Input outruns the opening. Never leave the chosen crest inside a rolled banner.
	if _opened < OPEN_FIRST + OPEN_STEP * banners.size() + OPEN:
		_opened = 100.0
		for item: StandingBanner in banners:
			item.unrolled = 1.0
	var rapid: bool = _picked < MenuMotion.SETTLE_SECONDS
	_picked = 0.0
	_show_chosen(_moving() and not rapid)
	queue_sort()


func banner(id: StringName) -> StandingBanner:
	for index: int in _houses.size():
		if _houses[index].faction.faction_id == id:
			return banners[index]
	return null


## Whether the paper shows a face for the house `id` (the player has met who speaks for it).
func shows_face(id: StringName) -> bool:
	var house: House = _house(id)
	return house != null and house.face != null


## Where keys and pad start on the page: the chosen house's banner.
func focus_target() -> Control:
	return banner(_chosen)


func _moving() -> bool:
	var catalog: ContentCatalog = GameContent.catalog()
	return catalog != null and catalog.pacing().feel.menu_fade_seconds > 0.0


func _still() -> void:
	set_process(false)
	_read_in = 0.0
	for item: StandingBanner in banners:
		item.unrolled = 1.0
		item.swing = 0.0
		item.stitch = 1.0


func _house(id: StringName) -> House:
	for house: House in _houses:
		if house.faction.faction_id == id:
			return house
	return null


## The ids whose pictures the player has seen someone wear: every NPC definition met
## (seen_npcs), by the card it shares (PersonLooks.shown_id: the same person staged elsewhere).
func _met(state: CharacterState) -> Dictionary[String, bool]:
	var met: Dictionary[String, bool] = {}
	if state == null:
		return met
	for key: String in state.seen_npcs:
		met[PersonLooks.shown_id(String(NpcDefinition.unnamed_id(StringName(key))))] = true
	return met


func _title_line(faction: FactionDefinition) -> String:
	# TRANSLATORS: a house on the 声望 page (its banner's hint): {name} its name, {layer} 门派 / 交情 / 秘密, {place} where it is.
	return ShownText.of(tr("{name} · {layer} · {place}").format({"name": tr(faction.name), "layer": tr(FactionDefinition.LAYER_TITLES[faction.layer]), "place": tr(faction.place)}))


func _rebuild() -> void:
	var focus: Control = get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	var held: bool = focus is StandingBanner and banners.has(focus)
	for old: StandingBanner in banners:
		remove_child(old)
		old.queue_free()
	banners.clear()
	for house: House in _houses:
		var item := StandingBanner.new(house.faction, house.member)
		item.tooltip_text = _title_line(house.faction)
		item.picked.connect(_on_picked)
		add_child(item)
		banners.append(item)
	# Left and right walk the beam; down stays on the banner (the paper has no stop of its own).
	for index: int in banners.size():
		var item: StandingBanner = banners[index]
		item.focus_neighbor_left = item.get_path_to(banners[maxi(0, index - 1)])
		item.focus_neighbor_right = item.get_path_to(banners[mini(banners.size() - 1, index + 1)])
		item.focus_neighbor_bottom = item.get_path_to(item)
	if _house(_chosen) == null:
		_chosen = &"" if _houses.is_empty() else _houses[0].faction.faction_id
	_nothing.visible = _houses.is_empty()
	verdict.visible = not _houses.is_empty()
	_show_chosen(false)
	if not is_processing():
		_still()
	if held and banner(_chosen) != null:
		banner(_chosen).grab_focus()
	queue_sort()
	queue_redraw()


func _on_picked(faction: FactionDefinition) -> void:
	choose(faction.faction_id)


func _settle_paper() -> void:
	if _rise != null and _rise.is_valid():
		_rise.kill()
	verdict.position.y = _paper_top
	verdict.finish_writing()


func _show_chosen(moving: bool) -> void:
	_settle_paper()
	var house: House = _house(_chosen)
	for index: int in banners.size():
		banners[index].lit = _houses[index] == house
	if house == null:
		return
	if banner(_chosen).stitch < 1.0:
		moving = false # Read the changed verdict at once. The motion is on its banner.
	verdict.show_house(house.faction, house.lines, house.face, house.member, moving)
	if moving and is_inside_tree():
		verdict.position.y = _paper_top + RISE
		_rise = create_tween()
		# From where it starts, said outright: the sort this choice queues lays the paper back
		# in its place before the tween's first step reads it.
		_rise.tween_property(verdict, "position:y", _paper_top, RISE_SECONDS).from(_paper_top + RISE).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	var step: float = minf(delta, 0.05)
	_opened += step
	_picked += step
	if _read_in > 0.0 and _opened >= OPEN_FIRST + OPEN_STEP * (banners.size() - 1) + OPEN:
		_read_in = maxf(0.0, _read_in - step)
		if _read_in == 0.0:
			_keep(_houses)
	for index: int in banners.size():
		var item: StandingBanner = banners[index]
		item.unrolled = ease(clampf((_opened - OPEN_FIRST - index * OPEN_STEP) / OPEN, 0.0, 1.0), 0.35)
		var swing: float = sin(_opened * 1.1 + index * 0.9) * 0.012
		if item.stitch < 1.0 and _read_in == 0.0:
			swing += item.flutter(step)
		elif item.lit:
			swing += sin(_picked * 9.0) * exp(-_picked * 3.0) * 0.07
		item.swing = swing


func _arrange() -> void:
	var w: float = size.x
	var h: float = size.y
	var nothing_high: float = _nothing.get_combined_minimum_size().y
	fit_child_in_rect(_nothing, Rect2(w * 0.1, BEAM_TOP + BEAM_HIGH + maxf(24.0, (h - BEAM_TOP - BEAM_HIGH - nothing_high) * 0.4), w * 0.8, nothing_high))
	_plaques.clear()
	var n: int = banners.size()
	if n == 0:
		return
	var groups: int = 0
	for index: int in range(1, n):
		if _houses[index].faction.layer != _houses[index - 1].faction.layer:
			groups += 1
	var wide: float = clampf((w - 60.0 - BANNER_GAP * (n - 1) - LAYER_GAP * groups) / n, BANNER_LEAST, BANNER_MOST)
	var cloth: float = clampf(h * (CLOTH_SHARE if h >= LOW_UNDER else CLOTH_SHARE_LOW), CLOTH_LEAST, CLOTH_MOST)
	var x: float = (w - (wide * n + BANNER_GAP * (n - 1) + LAYER_GAP * groups)) * 0.5
	var start: float = x
	for index: int in n:
		banners[index].high = cloth
		fit_child_in_rect(banners[index], Rect2(x, BEAM_TOP + BEAM_HIGH, wide, cloth + StandingBanner.FOOT))
		x += wide
		if index == n - 1 or _houses[index + 1].faction.layer != _houses[index].faction.layer:
			_plaques.append([_houses[index].faction.layer, (start + x) * 0.5])
			x += LAYER_GAP
			start = x + BANNER_GAP
		x += BANNER_GAP
	_paper_top = BEAM_TOP + BEAM_HIGH + cloth + PAPER_GAP
	var paper := Rect2(w * PAPER_INSET, _paper_top, w * (1.0 - PAPER_INSET * 2.0), maxf(60.0, h - _paper_top - 6.0))
	fit_child_in_rect(verdict, paper)
	var lit: StandingBanner = banner(_chosen)
	verdict.point_at = -1.0 if lit == null else lit.position.x + lit.size.x * 0.5 - paper.position.x
	queue_redraw()


func _draw() -> void:
	# The wall, the beam, and a plaque over each layer's run of banners.
	var w: float = size.x
	BagCloth.draw_boards(self, Rect2(Vector2.ZERO, size))
	draw_rect(Rect2(BEAM_INSET, BEAM_TOP, w - BEAM_INSET * 2.0, BEAM_HIGH), UiPalette.WOOD)
	draw_rect(Rect2(BEAM_INSET, BEAM_TOP + BEAM_HIGH - 5.0, w - BEAM_INSET * 2.0, 5.0), UiPalette.WOOD_SIDE)
	draw_rect(Rect2(BEAM_INSET, BEAM_TOP, w - BEAM_INSET * 2.0, 2.0), UiPalette.PLANK)
	for x: float in [BEAM_INSET, w - BEAM_INSET - 12.0]:
		draw_rect(Rect2(x, BEAM_TOP - 3.0, 12.0, BEAM_HIGH + 6.0), UiPalette.IRON_SIDE)
	var font: Font = get_theme_default_font()
	var px: int = get_theme_default_font_size()
	for plaque: Array in _plaques:
		var text: String = tr(FactionDefinition.LAYER_TITLES[plaque[0]])
		var wide: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + 16.0
		var plate := Rect2(float(plaque[1]) - wide * 0.5, BEAM_TOP - px - 9.0, wide, px + 8.0)
		draw_rect(plate, UiPalette.EBONY)
		draw_rect(plate, UiPalette.GOLD, false, 1.0)
		draw_string(font, plate.position + Vector2(8.0, 4.0 + font.get_ascent(px)), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, UiPalette.GOLD)
		for side: float in [plate.position.x + 5.0, plate.end.x - 5.0]:
			draw_line(Vector2(side, plate.end.y), Vector2(side, BEAM_TOP), UiPalette.PAPER_SIDE, 1.0)
