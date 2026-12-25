extends RefCounted

## 碑、匾、幌子上的字 (VoxelLettering): every lettered prop, board and flag of every map, drawn in
## every language the game speaks, keeps its words on the face they are written on. In 简体中文 the
## words stand as their prop writes them, a character to a line down a stele or a banner; spelled
## words are never broken inside a word.
const LANGUAGES: Array[String] = ["zh_CN", "zh_Hant", "en", "ru", "es_419", "es_ES", "pt_BR", "ja", "ko"]
const WORLD: String = "res://scenes/world"
## The keys a look writes words from, and the kinds that carry words of their own.
const WORD_KEYS: Array[String] = ["text", "flag", "brand", "mark", "plaque"]
const LETTERED_KINDS: Array[String] = ["coach", "gaming_table"]
## Boards and flags of a building, with the doorway half, wall face and wall top they hang by.
const HALF: float = 1.2
const WALL_Z: float = 0.2
const WALL_TOPS: Array[float] = [2.9, 3.4]
var assertions: int = 0
var failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary:
	var looks: Array[Dictionary] = _looks()
	var buildings: Array[Dictionary] = _buildings()
	_check(looks.size() > 90 and buildings.size() > 80, "the maps' lettered props and boards are read (%d, %d)" % [looks.size(), buildings.size()])
	var service := LocalizationService.new()
	for language: String in LANGUAGES:
		_check(service.apply(language), "%s is spoken" % language)
		await _check_language(tree, language, looks, buildings)
	service.release()
	_check_layouts()
	return {"assertions": assertions, "failures": failures}


func _check_language(tree: SceneTree, language: String, looks: Array[Dictionary], buildings: Array[Dictionary]) -> void:
	var stage := Node3D.new()
	tree.root.add_child(stage)
	var geometry := VoxelMapGeometry.new()
	stage.add_child(geometry)
	for props: RefCounted in [geometry.furniture, geometry.fixtures, geometry.trade_props, geometry.wilds, geometry.shrine_props, geometry.woods, geometry.town, geometry.waterside, geometry.garden, geometry.household]:
		if "rng" in props:
			props.set("rng", geometry.rng)
	for look: Dictionary in looks:
		var root := Node3D.new()
		stage.add_child(root)
		geometry.draw_look(geometry.shapes, root, look, "the lettering test")
	var architecture := VoxelArchitecture.new()
	architecture.shapes = geometry.shapes
	var facade: RefCounted = preload("res://presentation/voxel/props/voxel_facade.gd").new()
	facade.set("shapes", geometry.shapes)
	for building: Dictionary in buildings:
		var front := Node3D.new()
		stage.add_child(front)
		if building.has("signboard"):
			architecture._signboard(front, building["signboard"], String(building.get("porch", "")))
		if building.has("hanging_flag"):
			architecture._hanging_flag(front, building["hanging_flag"])
		if building.has("blade_sign"):
			for top: float in WALL_TOPS:
				facade.call("_blade_sign", front, building["blade_sign"], HALF, WALL_Z, top)
	# The letters are shaped at the end of the frame they are written in.
	await tree.process_frame
	await tree.process_frame
	var unlaid: Array[String] = []
	var past: Array[String] = []
	var broken: Array[String] = []
	var across: Array[String] = []
	var labels: Array[Node] = stage.find_children("*", "Label3D", true, false)
	for node: Node in labels:
		var label := node as Label3D
		if label.text.is_empty():
			continue
		if not label.has_meta(&"face"):
			unlaid.append(label.text)
			continue
		var face: Vector2 = label.get_meta(&"face")
		# The box is lines high; the ink stays clear of its first and last leading.
		var leading: float = VoxelLettering._leading(label.text, VoxelLettering._font(label), label.font_size) * label.pixel_size
		var ink := Vector2(label.get_aabb().size.x, label.get_aabb().size.y - leading)
		if label.has_meta(&"turned"):
			ink = Vector2(ink.y, ink.x)
		var lap: float = 1.03 if VoxelLettering._spelled(label.text) else 1.0 / (1.0 - VoxelLettering.LAP) + 0.02
		if ink.x > face.x * lap or ink.y > face.y * lap:
			past.append("%s %s on %s" % [label.text, ink.snappedf(0.01), face.snappedf(0.01)])
		if VoxelLettering._spelled(label.text) and label.autowrap_mode == TextServer.AUTOWRAP_ARBITRARY:
			broken.append(label.text)
		if language.begins_with("zh") and label.has_meta(&"turned"):
			across.append(label.text)
	_check(labels.size() > 150, "%s: the letters are written (%d)" % [language, labels.size()])
	_check(unlaid.is_empty(), "%s: every sign's words are laid on its face: %s" % [language, unlaid])
	_check(past.is_empty(), "%s: no words run past their sign: %s" % [language, past])
	_check(broken.is_empty(), "%s: no word is broken inside: %s" % [language, broken])
	_check(across.is_empty(), "%s: characters stand upright: %s" % [language, across])
	stage.free()


## What the layouts of the rule look like on faces of known sizes.
func _check_layouts() -> void:
	var column := _label("虹谷石台", 40.0)
	VoxelLettering.lay(column, Vector2(0.6, 1.8), true)
	_check(is_equal_approx(column.pixel_size, 0.006) and column.width == 40.0 and column.rotation == Vector3.ZERO, "characters that fit keep the prop's own size and wrap")
	var tall := _label("Rainbow Gorge Stone Terrace", 40.0)
	VoxelLettering.lay(tall, Vector2(0.6, 1.8), true)
	_check(is_equal_approx(tall.rotation.z, -PI / 2) and tall.pixel_size * tall.font_size > 0.2, "a long spelled name turns down a narrow face, its letters %.2f high" % (tall.pixel_size * tall.font_size))
	var short := _label("Tea", 40.0)
	VoxelLettering.lay(short, Vector2(0.54, 1.2), true)
	_check(short.rotation == Vector3.ZERO and short.autowrap_mode != TextServer.AUTOWRAP_ARBITRARY, "a short one stays upright, whole")
	var board := _label("Far-Road Head Office", 0.0)
	VoxelLettering.lay(board, Vector2(1.9, 0.56))
	_check(board.rotation == Vector3.ZERO and board.autowrap_mode == TextServer.AUTOWRAP_WORD, "a board's long name takes a second line")
	var hangul := _label("수연각 봉지", 40.0)
	VoxelLettering.lay(hangul, Vector2(0.3, 1.16), true)
	_check(hangul.rotation == Vector3.ZERO and hangul.autowrap_mode == TextServer.AUTOWRAP_ARBITRARY, "hangul goes a syllable to a line")
	for label: Label3D in [column, tall, short, board, hangul]:
		label.free()


func _label(text: String, column: float) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font_size = 52
	label.pixel_size = 0.006
	if column > 0.0:
		label.width = column
		label.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	return label


## Every look with words on it, once each: the voxel configs' props and doors, the layouts'
## furniture as painted into the scenes.
func _looks() -> Array[Dictionary]:
	var found: Dictionary[String, Dictionary] = {}
	for config: Dictionary in _configs():
		for prop: Dictionary in config.get("props", []):
			_collect(prop, found)
		for door: String in config.get("door_looks", {}):
			_collect(config["door_looks"][door], found)
			_collect((config["door_looks"][door] as Dictionary).merged({"open": true}, true), found)
	for region: String in DirAccess.get_directories_at(WORLD):
		for file: String in DirAccess.get_files_at(WORLD.path_join(region)):
			if not file.ends_with(".tscn"):
				continue
			for line: String in FileAccess.get_file_as_string(WORLD.path_join(region).path_join(file)).split("\n"):
				if line.begins_with("metadata/look = "):
					_collect(JSON.parse_string(line.trim_prefix("metadata/look = ")), found)
	return found.values()


func _collect(look: Dictionary, found: Dictionary[String, Dictionary]) -> void:
	var lettered: bool = String(look.get("kind", "")) in LETTERED_KINDS
	for key: String in WORD_KEYS:
		lettered = lettered or look.has(key)
	if not lettered:
		return
	var plain: Dictionary = look.duplicate()
	for key: String in ["at", "note", "present", "until", "stages"]:
		plain.erase(key)
	found[JSON.stringify(plain)] = plain


func _buildings() -> Array[Dictionary]:
	var found: Dictionary[String, Dictionary] = {}
	for config: Dictionary in _configs():
		for building: Dictionary in config.get("buildings", []):
			var boards: Dictionary = {}
			for key: String in ["signboard", "hanging_flag", "blade_sign", "porch"]:
				if building.has(key):
					boards[key] = building[key]
			if boards.size() > (1 if boards.has("porch") else 0):
				found[JSON.stringify(boards)] = boards
	return found.values()


func _configs() -> Array[Dictionary]:
	var configs: Array[Dictionary] = []
	for region: String in DirAccess.get_directories_at("res://data"):
		var folder: String = "res://data/%s/voxel" % region
		if not DirAccess.dir_exists_absolute(folder):
			continue
		for file: String in DirAccess.get_files_at(folder):
			if file.ends_with(".json"):
				configs.append(JSON.parse_string(FileAccess.get_file_as_string(folder.path_join(file))))
	return configs


func _check(condition: bool, message: String) -> void:
	assertions += 1
	if not condition:
		failures.append(message)
