class_name BagFigure
extends Container
## 在身 in the 背包 (背包页, DECISIONS「背包页」): one's own picture with a place down each side
## for everything that can be on — the two hands and each kind of armour (the kinds are the
## armour's own armor_type; one of each can be worn) — joined to the body by a stitched thread,
## red where something is on. A place reads the thing in it on the tag (PlayerInventoryPanel
## answers place_read); the heading names the place the pointer or the keys are on. At its foot
## inventory.c's 负重 as a steelyard: the weight hangs where the load is.

signal place_read(key: StringName)

## The hand's keys; an armour's place is its armor_type.
const PRIMARY: StringName = PlayerPortrait.PRIMARY
const SECONDARY: StringName = PlayerPortrait.SECONDARY
## The places down the left and the right of the body, by key.
const LEFT: Array[StringName] = [&"head", &"neck", &"cloth", &"armor", &"surcoat", &"waist", &"boots"]
const RIGHT: Array[StringName] = [PRIMARY, SECONDARY, &"shield", &"wrists", &"finger", &"hands", &"feet"]
## The hands' names (PlayerInventoryRowProjection.equipment_label()); an armour's place is named
## by PlayerInventoryPanel.ARMOR_WORDS.
const HAND_WORDS: Dictionary[StringName, String] = {PRIMARY: "主手", SECONDARY: "副手"}
const HEAD: float = 36.0
const FOOT: float = 46.0
const CELL: float = 44.0
const CELL_LEAST: float = 32.0
const CELL_GAP_LEAST: float = 4.0
const CELL_GAP_MOST: float = 40.0
const SIDE: float = 10.0

var places: Dictionary[StringName, Place] = {}
var heading: Label
var burden_label: Label
## The rows' pictures (ItemIcons), shared with the list; null: the places show names' marks only.
var icons: ItemIcons

var figure_art := PlayerPortrait.new()
## What is on, by place.
var _worn: Dictionary[StringName, PlayerInventoryRowProjection] = {}
## The thing read (its place is ringed).
var _read: StringName = &""
var _burden: int = -1
## The place the pointer or the keys are on ("" none).
var _named: StringName = &""


func _init() -> void:
	name = "BagFigure"
	add_child(figure_art)
	heading = Label.new()
	heading.name = "Heading"
	heading.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	heading.clip_text = true
	heading.set_meta(ResponsivePanelLayout.KEEPS_WIDTH, true)
	heading.add_theme_color_override("font_color", Color(UiPalette.BAG_INK, 0.9))
	add_child(heading)
	for key: StringName in LEFT + RIGHT:
		var place := Place.new()
		place.name = "Place_%s" % String(key).trim_prefix("#")
		place.key = key
		place.word = HAND_WORDS[place.key] if HAND_WORDS.has(place.key) else PlayerInventoryPanel.ARMOR_WORDS.get(place.key, String(place.key))
		place.pressed.connect(_on_place.bind(place))
		place.focus_entered.connect(_on_place.bind(place))
		place.focus_exited.connect(_name_place.bind(&""))
		place.mouse_entered.connect(_name_place.bind(place.key))
		place.mouse_exited.connect(_name_place.bind(&""))
		add_child(place)
		places[place.key] = place
	_link_places()
	burden_label = Label.new()
	burden_label.name = "PlayerInventoryBurden"
	burden_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	burden_label.set_meta(ResponsivePanelLayout.KEEPS_WIDTH, true)
	burden_label.add_theme_color_override("font_color", Color(UiPalette.BAG_INK, 0.9))
	add_child(burden_label)
	_write_heading()


## Keys and pad on the body: up and down a column and no further (the list beside the page
## would read another thing), across to the place beside; left from the left column is the
## page's own (the tag's actions).
func _link_places() -> void:
	for index: int in LEFT.size():
		for column: Array[StringName] in [LEFT, RIGHT]:
			var place: Place = places[column[index]]
			place.focus_neighbor_top = place.get_path_to(places[column[maxi(index - 1, 0)]])
			place.focus_neighbor_bottom = place.get_path_to(places[column[mini(index + 1, column.size() - 1)]])
		var left: Place = places[LEFT[index]]
		var right: Place = places[RIGHT[index]]
		left.focus_neighbor_right = left.get_path_to(right)
		right.focus_neighbor_left = right.get_path_to(left)
		right.focus_neighbor_right = NodePath(".")


## The mark in `key`'s empty place, in the shown language.
static func mark_of(key: StringName) -> String:
	match key:
		&"head":
			# TRANSLATORS: 背包, mark of an empty place on the body: head. Drawn only if ONE square-script character (汉字, かな, 한글); else write the word.
			return TranslationServer.translate("头", "bag")
		&"neck":
			# TRANSLATORS: 背包, mark of an empty place on the body: neck. Drawn only if ONE square-script character (汉字, かな, 한글); else write the word.
			return TranslationServer.translate("颈", "bag")
		&"cloth":
			# TRANSLATORS: 背包, mark of an empty place on the body: clothes. Drawn only if ONE square-script character (汉字, かな, 한글); else write the word.
			return TranslationServer.translate("衣", "bag")
		&"armor":
			# TRANSLATORS: 背包, mark of an empty place on the body: body armour. Drawn only if ONE square-script character (汉字, かな, 한글); else write the word.
			return TranslationServer.translate("甲", "bag")
		&"surcoat":
			# TRANSLATORS: 背包, mark of an empty place on the body: surcoat. Drawn only if ONE square-script character (汉字, かな, 한글); else write the word.
			return TranslationServer.translate("披", "bag")
		&"waist":
			# TRANSLATORS: 背包, mark of an empty place on the body: waist. Drawn only if ONE square-script character (汉字, かな, 한글); else write the word.
			return TranslationServer.translate("腰", "bag")
		&"boots":
			# TRANSLATORS: 背包, mark of an empty place on the body: boots. Drawn only if ONE square-script character (汉字, かな, 한글); else write the word.
			return TranslationServer.translate("靴", "bag")
		PRIMARY:
			# TRANSLATORS: 背包, mark of an empty place on the body: the weapon hand. Drawn only if ONE square-script character (汉字, かな, 한글); else write the word.
			return TranslationServer.translate("兵", "bag")
		SECONDARY:
			# TRANSLATORS: 背包, mark of an empty place on the body: the other hand. Drawn only if ONE square-script character (汉字, かな, 한글); else write the word.
			return TranslationServer.translate("副", "bag")
		&"shield":
			# TRANSLATORS: 背包, mark of an empty place on the body: shield. Drawn only if ONE square-script character (汉字, かな, 한글); else write the word.
			return TranslationServer.translate("盾", "bag")
		&"wrists":
			# TRANSLATORS: 背包, mark of an empty place on the body: wrists. Drawn only if ONE square-script character (汉字, かな, 한글); else write the word.
			return TranslationServer.translate("腕", "bag")
		&"finger":
			# TRANSLATORS: 背包, mark of an empty place on the body: finger. Drawn only if ONE square-script character (汉字, かな, 한글); else write the word.
			return TranslationServer.translate("指", "bag")
		&"hands":
			# TRANSLATORS: 背包, mark of an empty place on the body: hands. Drawn only if ONE square-script character (汉字, かな, 한글); else write the word.
			return TranslationServer.translate("手", "bag")
		&"feet":
			# TRANSLATORS: 背包, mark of an empty place on the body: feet. Drawn only if ONE square-script character (汉字, かな, 한글); else write the word.
			return TranslationServer.translate("足", "bag")
	return ""


## The place a carried thing is in, or would be put: "" for what cannot be put on.
static func place_of(row: PlayerInventoryRowProjection) -> StringName:
	if row == null:
		return &""
	match row.equipment_slot:
		PlayerInventoryRowProjection.EquipmentSlot.PRIMARY:
			return PRIMARY
		PlayerInventoryRowProjection.EquipmentSlot.SECONDARY:
			return SECONDARY
	if row.category == ItemContentDefinition.CATEGORY_WEAPON:
		return PRIMARY
	if row.category == ItemContentDefinition.CATEGORY_ARMOR:
		return row.armor_type
	return &""


## Who carries (PersonPortraits' id), what they have on and what is read; `burden` inventory.c's
## 负重 in percent (below 0: none shown).
func show_body(wearer: String, rows: Array[PlayerInventoryRowProjection], read: StringName, burden: int) -> void:
	var items: Dictionary[StringName, StringName] = {}
	_worn.clear()
	for row: PlayerInventoryRowProjection in rows:
		if row.equipment_slot != PlayerInventoryRowProjection.EquipmentSlot.NONE:
			var slot: StringName = place_of(row)
			_worn[slot] = row
			items[slot] = row.item_definition_id
	figure_art.dress(wearer, items)
	_read = read
	_burden = burden
	# TRANSLATORS: inventory.c's 负重: how much of the most the player can carry they carry, in percent.
	burden_label.text = "" if burden < 0 else tr("负重 {percent}%").format({"percent": burden})
	burden_label.visible = burden >= 0
	for key: StringName in places:
		var place: Place = places[key]
		var row: PlayerInventoryRowProjection = _worn.get(key)
		place.row = row
		place.texture = null if row == null or icons == null else icons.icon(row.item_definition_id)
		place.read = row != null and row.item_instance_id == read
		place.tooltip_text = tr(place.word) if row == null else tr("{item} · {slot}").format({"item": tr(row.display_name), "slot": tr(place.word)})
		place.queue_redraw()
	_write_heading()
	queue_sort()
	queue_redraw()


## What is on in `key`'s place, or null.
func worn_in(key: StringName) -> PlayerInventoryRowProjection:
	return _worn.get(key)


## A picture taken: the place holding that kind of thing shows it.
func icon_ready(item_definition_id: StringName, texture: Texture2D) -> void:
	for key: StringName in places:
		var place: Place = places[key]
		if place.row != null and place.row.item_definition_id == item_definition_id:
			place.texture = texture
			place.queue_redraw()


## The least height the body stands at with all its places.
func least_high() -> float:
	return HEAD + FOOT + CELL_LEAST * float(LEFT.size()) + CELL_GAP_LEAST * float(LEFT.size() - 1) + 8.0


func _on_place(place: Place) -> void:
	_name_place(place.key)
	place_read.emit(place.key)


func _name_place(key: StringName) -> void:
	if key.is_empty():
		# The pointer left a place the keys are still on: that one stays named.
		var owner_now: Control = get_viewport().gui_get_focus_owner() if is_inside_tree() else null
		if owner_now is Place and is_ancestor_of(owner_now):
			key = (owner_now as Place).key
	if key == _named:
		return
	_named = key
	_write_heading()


func _write_heading() -> void:
	var said: String = tr("在身")
	if places.has(_named):
		# TRANSLATORS: the 背包's body heading while a place is pointed at: 在身 · 头部.
		said = tr("{item} · {slot}").format({"item": said, "slot": tr(places[_named].word)})
	heading.text = said


func _notification(what: int) -> void:
	if what == NOTIFICATION_SORT_CHILDREN:
		_arrange()


func _arrange() -> void:
	if heading == null:
		return
	fit_child_in_rect(heading, Rect2(14.0, 6.0, size.x - 28.0, HEAD - 8.0))
	var count: int = LEFT.size()
	var room: float = size.y - HEAD - FOOT
	var cell: float = floorf(clampf((room - CELL_GAP_LEAST * float(count - 1)) / float(count), CELL_LEAST, CELL))
	var gap: float = floorf(clampf((room - cell * float(count)) / float(count - 1), CELL_GAP_LEAST, CELL_GAP_MOST))
	var first: float = HEAD + floorf((room - (cell * float(count) + gap * float(count - 1))) * 0.5)
	for index: int in count:
		var y: float = first + float(index) * (cell + gap)
		fit_child_in_rect(places[LEFT[index]], Rect2(SIDE, y, cell, cell))
		fit_child_in_rect(places[RIGHT[index]], Rect2(size.x - SIDE - cell, y, cell, cell))
	var asked: Vector2 = burden_label.get_combined_minimum_size()
	fit_child_in_rect(burden_label, Rect2(16.0, size.y - FOOT + floorf((FOOT - asked.y) * 0.5) - 2.0, asked.x, asked.y))
	var area: Rect2 = _figure_room()
	var scale_now: float = clampf(get_viewport().get_final_transform().get_scale().x, 0.5, 4.0)
	var shown: Vector2 = PersonPortraits.fitted(PersonPortraits.FULL_SIZE, area.size * scale_now, scale_now)
	fit_child_in_rect(figure_art, Rect2((area.get_center() - shown * 0.5).floor(), shown))
	queue_redraw()


func _figure_room() -> Rect2:
	var edge: float = SIDE + places[LEFT[0]].size.x + 2.0
	return Rect2(edge, HEAD + 2.0, size.x - edge * 2.0, size.y - HEAD - FOOT - 4.0)


func _draw() -> void:
	if size.x < 60.0 or size.y < 60.0:
		return
	BagCloth.draw_patch(self, Rect2(Vector2.ZERO, size))
	var room: Rect2 = _figure_room()
	var middle: Vector2 = room.get_center()
	# A thread from each place to the body: stitches, red where something is on.
	for index: int in LEFT.size():
		for side: int in 2:
			var place: Place = places[(LEFT if side == 0 else RIGHT)[index]]
			var on: bool = place.row != null
			var from: float = place.position.x + (place.size.x if side == 0 else 0.0)
			var to: float = middle.x + (-26.0 if side == 0 else 26.0)
			var y: float = floorf(place.position.y + place.size.y * 0.5)
			var x: float = minf(from, to) + 3.0
			while x < maxf(from, to) - 3.0:
				draw_rect(Rect2(x, y, 4, 1), UiPalette.LACQUER if on else Color(UiPalette.BAG_INK, 0.35))
				x += 7.0
			if on:
				draw_rect(Rect2(to - 2.0, y - 2.0, 4, 4), UiPalette.LACQUER)
	# A pale moon behind, so that white cloth stands off the paper.
	if figure_art.texture != null:
		var rect: Rect2 = figure_art.get_rect()
		draw_circle(Vector2(middle.x, rect.position.y + rect.size.y * 0.36), minf(room.size.x * 0.5, rect.size.y * 0.34), Color(UiPalette.BAG_SELECTED, 0.55))
		draw_rect(Rect2(rect.position.x - 6.0, rect.end.y - 4.0, rect.size.x + 12.0, 6.0), Color(UiPalette.WOOD_SIDE, 0.35))
	# The steelyard along the foot: the load is where its weight hangs.
	draw_rect(Rect2(12.0, size.y - FOOT - 2.0, size.x - 24.0, 1), Color(UiPalette.BAG_INK, 0.35))
	if _burden < 0:
		return
	var beam_y: float = size.y - FOOT * 0.5 - 6.0
	var beam_from: float = burden_label.position.x + burden_label.size.x + 14.0
	var beam_to: float = size.x - 18.0
	if beam_to - beam_from < 40.0:
		return
	draw_rect(Rect2(beam_from, beam_y - 2.0, beam_to - beam_from, 4), UiPalette.WOOD)
	draw_rect(Rect2(beam_from, beam_y - 2.0, beam_to - beam_from, 1), UiPalette.PLANK)
	for tick: int in 11:
		var tx: float = floorf(lerpf(beam_from, beam_to - 1.0, float(tick) / 10.0))
		var high: float = 6.0 if tick % 5 == 0 else 4.0
		draw_rect(Rect2(tx, beam_y - high, 1, high), Color(UiPalette.BAG_INK, 0.7))
	var hang: float = floorf(lerpf(beam_from, beam_to - 1.0, clampf(float(_burden) / 100.0, 0.0, 1.0)))
	draw_line(Vector2(hang, beam_y), Vector2(hang, beam_y + 10.0), UiPalette.BAG_INK, 1.0)
	draw_rect(Rect2(hang - 5.0, beam_y + 10.0, 10, 10), UiPalette.WARNING if _burden >= 80 else UiPalette.IRON)
	draw_rect(Rect2(hang - 5.0, beam_y + 10.0, 10, 2), UiPalette.STONE)


## A place on the body: the thing in it, or the place's mark where the shown language has one
## in one square character.
class Place:
	extends Button

	var key: StringName = &""
	var word: String = ""
	var row: PlayerInventoryRowProjection
	var texture: Texture2D
	var read: bool = false
	var _flash: float = 0.0

	func _init() -> void:
		auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		set_meta(ResponsivePanelLayout.KEEPS_WIDTH, true)
		var none := StyleBoxEmpty.new()
		for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
			add_theme_stylebox_override(state, none)
		set_process(false)

	## Something has just landed here.
	func flash() -> void:
		_flash = 1.0
		set_process(true)

	func _process(delta: float) -> void:
		_flash = maxf(0.0, _flash - delta * 1.8)
		if _flash <= 0.0:
			set_process(false)
		queue_redraw()

	func _draw() -> void:
		var whole := Rect2(Vector2.ZERO, size)
		var inner: Rect2 = whole.grow(-2.0)
		draw_rect(whole, UiPalette.BAG_EDGE if row == null else UiPalette.WOOD_SIDE)
		var face: Color = UiPalette.BAG_WORN if row != null else UiPalette.BAG_SLOT
		if is_hovered() and row == null:
			face = UiPalette.BAG_HOVER
		draw_rect(inner, face)
		if row != null:
			draw_rect(Rect2(inner.position, Vector2(inner.size.x, 1)), Color(UiPalette.GOLD, 0.5))
			if texture != null:
				draw_texture_rect(texture, inner.grow(-2.0), false)
			else:
				# No picture (a run without a screen, or not taken yet): the thing's first character.
				var first: String = tr(row.display_name).left(1)
				_write(first, UiPalette.INK)
		else:
			var shown: String = BagFigure.mark_of(key)
			if BagCloth.one_square(shown):
				_write(shown, Color(UiPalette.BAG_INK, 0.75))
		# The keys' place has the lantern's ring; the thing read, when the keys are elsewhere, a thinner one.
		if has_focus():
			draw_rect(whole, UiPalette.LACQUER, false, 2.0)
		elif read:
			draw_rect(whole.grow(-1.0), UiPalette.LACQUER, false, 1.0)
		if _flash > 0.0:
			draw_rect(whole.grow(6.0 * _flash), Color(UiPalette.LANTERN, _flash), false, 2.0)
			draw_rect(inner, Color(UiPalette.LANTERN, _flash * 0.35))

	func _write(character: String, colour: Color) -> void:
		var font: Font = get_theme_font(&"font", &"Label")
		var px: int = GameTheme.BODY_SIZE
		draw_string(font, Vector2(0, floorf(size.y * 0.5 + px * 0.39)), character, HORIZONTAL_ALIGNMENT_CENTER, size.x, px, colour)
