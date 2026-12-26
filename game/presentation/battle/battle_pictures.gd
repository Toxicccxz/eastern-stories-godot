class_name BattlePictures
extends RefCounted

## The battle's small pictures: one for each move, 绝招 and sign, drawn as data in
## tools/ui/pictures/ and baked by tools/ui/battle_pictures.py into the sheets and bake.json
## here. A picture says what a thing is where a word did (战斗界面重做: 图说「是什么」); the
## pages that show the same thing show the same picture.
##
## A sheet holds each picture in the inks it was drawn with, not in colours: ink, thin ink,
## light, and the accent (with its darker shade). Whoever shows a picture gives the inks their
## colours, so one drawing serves the paper tile, the dark one, the dimmed one, and a move
## takes its tag's colour as its accent. Drawn one dot a design pixel: scale it by whole
## numbers, without filtering.

const DIRECTORY: String = "res://assets/textures/battle/"
const BAKE: String = DIRECTORY + "bake.json"
## The tile of a move nothing else fits.
const PLAIN: StringName = &"kind:plain"
## What a picture stands for besides a move, as the first word of its id: a 绝招, a 运功, a
## 法术, a 符, a 神通, named by the function its skill lists (`perform:swordjab`).
const PERFORM: String = "perform"
const EXERT: String = "exert"
const CAST: String = "cast"
const SCRIBE: String = "scribe"
const CONJURE: String = "conjure"
## How much darker than the accent its darker shade is.
const DEEPER: float = 0.3
## The inks in the order image() paints them; bake.json says which colour holds each.
const INK_LETTERS: Array[String] = ["k", "m", "l", "a", "d"]


## The colours a picture is shown in.
class Inks:
	extends RefCounted
	var ink: Color
	var thin: Color
	var light: Color
	## Transparent: the picture's own accent (a condition's sign has one), else the thin ink.
	var accent: Color

	func _init(p_ink: Color, p_thin: Color, p_light: Color, p_accent: Color = Color(0, 0, 0, 0)) -> void:
		ink = p_ink
		thin = p_thin
		light = p_light
		accent = p_accent

	func key() -> String:
		return "%s|%s|%s|%s" % [ink.to_html(), thin.to_html(), light.to_html(), accent.to_html()]


## Where a picture lies: its sheet and its place on it.
class Cell:
	extends RefCounted
	var sheet: String
	var side: int
	var at: Vector2i
	## The picture's own accent; transparent when it has none.
	var accent: Color = Color(0, 0, 0, 0)


static var _shared: BattlePictures

var _cells: Dictionary[StringName, Cell] = {}
## Ink colour (rrggbb as a number) → its place in INK_LETTERS.
var _inks: Dictionary[int, int] = {}
var _sheets: Dictionary[String, Image] = {}
var _textures: Dictionary[String, Texture2D] = {}


## The pictures every screen shares (their textures are made once).
static func shared() -> BattlePictures:
	if _shared == null:
		_shared = read()
	return _shared


static func read() -> BattlePictures:
	var pictures := BattlePictures.new()
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(BAKE))
	if not parsed is Dictionary:
		push_error("battle pictures: %s is missing or not JSON" % BAKE)
		return pictures
	var inks: Dictionary = parsed.get("inks", {})
	for index: int in INK_LETTERS.size():
		pictures._inks[String(inks.get(INK_LETTERS[index], "")).hex_to_int()] = index
	var sheets: Dictionary = parsed.get("sheets", {})
	for sheet: String in sheets:
		var entry: Dictionary = sheets[sheet]
		var columns: int = int(entry["columns"])
		var accents: Dictionary = entry.get("accents", {})
		var listed: Array = entry["pictures"]
		for index: int in listed.size():
			var cell := Cell.new()
			cell.sheet = sheet
			cell.side = int(entry["cell"])
			@warning_ignore("integer_division")
			cell.at = Vector2i(index % columns, index / columns) * cell.side
			if accents.has(listed[index]):
				cell.accent = Color.html(accents[listed[index]])
			pictures._cells[StringName(listed[index])] = cell
	return pictures


func has(id: StringName) -> bool:
	return _cells.has(id)


func ids() -> Array[StringName]:
	return _cells.keys()


## How many dots a side the picture is (a move 28, a sign 16); 0 for one that is not drawn.
func side(id: StringName) -> int:
	return _cells[id].side if _cells.has(id) else 0


## The picture's own accent; transparent when it has none.
func own_accent(id: StringName) -> Color:
	return _cells[id].accent if _cells.has(id) else Color(0, 0, 0, 0)


## The picture that stands for a move: its own; until it is drawn, the tile of the basic skill
## it is used with (`basic`: &"sword", &"unarmed"; basic_of()); else the plain one.
func of_move(action_id: StringName, basic: StringName = &"") -> StringName:
	if has(action_id):
		return action_id
	var kind := StringName("kind:%s" % basic)
	return kind if has(kind) else PLAIN


## The picture that stands for a 绝招, a 运功, a 法术, a 符 or a 神通 (`group`: PERFORM, EXERT,
## …), with of_move()'s fallback.
func of_special(group: String, function_id: StringName, basic: StringName = &"") -> StringName:
	return of_move(special_id(group, function_id), basic)


## The basic skill a skill's moves and 绝招 are used with, for of_move(): the first use it is
## enabled for that has a tile (封山剑法 → &"sword"); a basic skill, itself.
func basic_of(skill: SkillDefinition) -> StringName:
	for use: StringName in skill.valid_enabled_uses():
		if has(StringName("kind:%s" % use)):
			return use
	return skill.skill_id


## The side to draw a picture of `dots` at within `widest`, on a canvas shown at `per` screen
## pixels to one of its own: the most whole screen pixels a dot that fit (at least one), so no
## row of dots comes out thicker than its neighbours.
static func crisp(dots: int, widest: float, per: float) -> float:
	return widest if per <= 0.0 else dots * maxf(1.0, floorf(widest * per / dots + 0.001)) / per


static func special_id(group: String, function_id: StringName) -> StringName:
	return StringName("%s:%s" % [group, function_id])


## A move tag's sign (CombatMoveTags; 平 for none), for where its one-character word cannot stand.
static func tag_sign(tag: StringName) -> StringName:
	return StringName("sign:tag.%s" % (tag if tag != CombatMoveTags.NONE else &"none"))


## The sign of a tag nobody could read (the enemy's ？).
static func unread_sign() -> StringName:
	return &"sign:tag.unknown"


static func stance_sign(stance: CombatStance.Value) -> StringName:
	return StringName("sign:stance.%s" % CombatStance.STORAGE[stance])


## The sign of how a school wins a move (CombatSchoolSkeleton.EARNS).
static func earn_sign(earn: StringName) -> StringName:
	return StringName("sign:earn.%s" % earn)


static func verdict_sign(verdict: CombatForecast.Verdict) -> StringName:
	return StringName("sign:forecast.%s" % String(CombatForecast.Verdict.find_key(verdict)).to_lower())


## The sign on the slip beside 「战」 that says why 连战 stopped, where its two characters are
## not written: an alarm's, or a chance's (the slip's hover has the words).
static func reason_sign(alarm: bool) -> StringName:
	return &"sign:reason.alarm" if alarm else &"sign:reason.chance"


## The picture in `inks`' colours, its own size; null for one that is not drawn.
func image(id: StringName, inks: Inks) -> Image:
	var cell: Cell = _cells.get(id)
	var sheet: Image = _sheet(cell.sheet) if cell != null else null
	if sheet == null:
		return null
	var accent: Color = inks.accent
	if accent.a <= 0.0:
		accent = cell.accent if cell.accent.a > 0.0 else inks.thin
	# (each ink's colour as the bytes a dot takes: a colour brighter than white stays white)
	var bytes := PackedByteArray()
	var alphas := PackedFloat32Array()
	for colour: Color in [inks.ink, inks.thin, inks.light, accent, Color(accent.darkened(DEEPER), accent.a)]:
		bytes.append_array([colour.r8, colour.g8, colour.b8])
		alphas.append(clampf(colour.a, 0.0, 1.0))
	var source: PackedByteArray = sheet.get_data()
	var wide: int = sheet.get_width()
	var data := PackedByteArray()
	data.resize(cell.side * cell.side * 4)
	for y: int in cell.side:
		for x: int in cell.side:
			var from: int = ((cell.at.y + y) * wide + cell.at.x + x) * 4
			var to: int = (y * cell.side + x) * 4
			if source[from + 3] == 0:
				continue
			var ink: int = _ink_of(source[from], source[from + 1], source[from + 2])
			data[to] = bytes[ink * 3]
			data[to + 1] = bytes[ink * 3 + 1]
			data[to + 2] = bytes[ink * 3 + 2]
			data[to + 3] = roundi(alphas[ink] * source[from + 3])
	return Image.create_from_data(cell.side, cell.side, false, Image.FORMAT_RGBA8, data)


## image() as a texture, made once for each picture and set of colours and kept. For a passing
## change (a flash, a fade) modulate what shows it: new colours every frame would keep them all.
func texture(id: StringName, inks: Inks) -> Texture2D:
	var key: String = "%s|%s" % [id, inks.key()]
	if not _textures.has(key):
		var made: Image = image(id, inks)
		_textures[key] = ImageTexture.create_from_image(made) if made != null else null
	return _textures[key]


func _sheet(sheet: String) -> Image:
	if not _sheets.has(sheet):
		var loaded := load(DIRECTORY + sheet + ".png") as Texture2D
		var dots: Image = loaded.get_image() if loaded != null else null
		if dots != null:
			if dots.is_compressed():
				dots.decompress()
			dots.convert(Image.FORMAT_RGBA8)
		_sheets[sheet] = dots
	return _sheets[sheet]


## Which ink a dot is: the one whose colour it has. The bake writes exactly bake.json's colours
## (tools/tests/test_battle_pictures.py holds the sheets to it) and no dot so faint that the
## import would repaint it (the tool's THINNEST); battle_pictures_test.gd holds what is read
## here to the sheets dot for dot. Should a shade shift all the same, the nearest ink, so the
## picture still shows.
func _ink_of(r: int, g: int, b: int) -> int:
	var colour: int = (r << 16) | (g << 8) | b
	if not _inks.has(colour):
		var best: int = 0
		var least: int = -1
		for known: int in _inks:
			var d: int = absi(((known >> 16) & 255) - r) + absi(((known >> 8) & 255) - g) + absi((known & 255) - b)
			if least < 0 or d < least:
				least = d
				best = _inks[known]
		_inks[colour] = best
	return _inks[colour]
