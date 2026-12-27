extends RefCounted
## The player's card gives the body, face and everyday clothes. Equipment supplies
## dyes and cut, and the very same weapons that lie on the ground and turn in the bag.

const Shapes := preload("res://presentation/voxel/props/voxel_shapes.gd")
const Lash := preload("res://presentation/voxel/actors/voxel_lash.gd")
const HATS := {"cap": "cloth_cap", "scarf": "headscarf", "tall": "official_cap", "crown": "crown"}

var items: Dictionary[StringName, StringName] = {}
var primary: Node3D
var secondary: Node3D
var weapon: Dictionary = {}
var skill: String = ""
var second_skill: String = ""
var _stowed: Node3D
var _base: Dictionary
var _looks: Dictionary[StringName, Dictionary] = {}
var _tunic: Dictionary
var _shoes: Dictionary


func _init(card: Dictionary) -> void:
	_base = card


## Leave both the actor card and the item book untouched. A person's colours are
## plain RGB, while an item can also name a material after the colour.
func dress(worn: Dictionary[StringName, StringName]) -> Dictionary:
	items = worn.duplicate()
	_looks = PlayerOutfit.looks(items)
	weapon = _looks.get(PlayerOutfit.PRIMARY, {})
	var equipped := GameContent.catalog().item(items[PlayerOutfit.PRIMARY]) if items.has(PlayerOutfit.PRIMARY) else null
	skill = String(equipped.weapon_skill_type) if equipped != null else ""
	var other := GameContent.catalog().item(items[PlayerOutfit.SECONDARY]) if items.has(PlayerOutfit.SECONDARY) else null
	second_skill = String(other.weapon_skill_type) if other != null else ""
	var card := _base.duplicate(true)
	card.prop = "none"
	var extras: Array = card.get("extras", [])
	card.extras = extras
	var armor: Dictionary = _looks.get(&"armor", {})
	var cloth: Dictionary = _looks.get(&"cloth", {})
	_tunic = armor if armor.get("kind") == "garment" else cloth
	if not _tunic.is_empty():
		card.coat = _rgb(_tunic.cloth)
		card.collar_color = _rgb(cloth.get("cloth", _tunic.trim) if _tunic == armor else _tunic.trim)
		card.collar_shade = _rgb(_tunic.trim)
		card.accent = _rgb(_tunic.get("sash", _tunic.trim))
	if armor.get("kind") == "armor_suit":
		extras.append("armor")
		card.armor_color = _rgb(armor.plate)
	if _looks.has(&"shield"):
		extras.append("shield")
		card.shield_color = _rgb(_looks[&"shield"].face)
		card.metal = _rgb(_looks[&"shield"].boss)
	var waist: Dictionary = _looks.get(&"waist", {})
	if waist.get("kind") == "belt":
		card.waist = "belt"
		card.pouch = false
		card.accent = _rgb(waist.color)
	elif waist.get("kind") == "skirt":
		card.accent = _rgb(waist.band)
	_shoes = _looks.get(&"boots", _looks.get(&"feet", {}))
	if not _shoes.is_empty():
		card.shoe_color = _rgb(_shoes.color)
		if _shoes.get("style") == "boots" or _looks.has(&"feet"):
			card.wrap_color = _rgb(_looks.get(&"feet", _shoes).color)
	var head: Dictionary = _looks.get(&"head", {})
	if armor.get("kind") == "helmet":
		card.headwear = "helmet"
		card.headwear_color = _rgb(armor.metal)
		card.tassel_color = _rgb(armor.plume)
	elif head.get("kind") == "headwear" and HATS.has(head.style):
		card.headwear = HATS[head.style]
		card.headwear_color = _rgb(head.color)
	return card


static func _rgb(color: String) -> String:
	return color.get_slice(":", 0)


## The hand turns +z towards the target. Put the grip at its origin and the
## point on that axis, with a sabre's cutting edge down and a sword's flat up.
## A short sword stays short: give the pose and its trail the resulting reach.
func wield(parent: Node3D, edge: Vector2, lash: Lash, second: bool = false) -> Vector2:
	var item: Dictionary = _looks[PlayerOutfit.SECONDARY] if second else weapon
	var thrown := (second_skill if second else skill) == "throwing"
	var model := Node3D.new()
	model.name = "Item"
	parent.add_child(model)
	var held := VoxelItemLook.Arms.new()
	VoxelItemLook.build(model, item, held)
	var box := VoxelItemLook.bounds(model)
	var grip := held.grip_at
	var tip := held.tip_at if held.tip_at.is_finite() else Vector3(0, box.end.y, 0)
	var kind: String = item.kind
	if kind == "rope":
		# Hold the last turn, the free end running out to the moving line.
		grip = Vector3(0.3, -0.15, 0.1)
		tip = Vector3(0.36, -0.44, 0.1)
	elif thrown and kind not in ["knives", "darts"]:
		grip = box.get_center()
		tip = grip + Vector3.UP
	var along := tip - grip
	# An open fan is held upright, its ribs in the plane of the sweep.
	var roll := PI/2 if kind == "fan" else -PI/2 if kind in ["saber", "cleaver", "axe", "hammer"] else PI
	var turn := Basis(Vector3.BACK, roll) * Basis(Quaternion(along.normalized(), Vector3.BACK))
	var size_by: float
	if thrown:
		size_by = 0.32 / box.size[box.size.max_axis_index()]
	elif lash != null:
		size_by = 0.68 if kind == "rope" else 1.0
		var line: String = item.get("lash", item.get("hair", item.get("color", "6b4a33")))
		lash.plait(line, item, along.length() * size_by)
	else:
		var reach := edge.y
		if kind in ["sword", "saber"]:
			reach *= float(item.get("length", 1.0))
		# A spread fan should fit a hand and a snapped blade should stay snapped.
		size_by = reach / along.length()
		if kind in ["sword", "saber", "fan"]:
			size_by = minf(size_by, 0.78 if kind == "fan" else 1.25)
		edge *= along.length() * size_by / edge.y
	model.basis = turn.scaled(Vector3.ONE * size_by)
	model.position = -(model.basis * grip)
	return edge


func shield_look() -> Dictionary:
	return _looks.get(&"shield", {})


## Fine pieces join the existing limb batches. The feet still move independently
## beneath a long hem, and the little ornaments turn with the head or forearm.
func draw(s: Shapes, torso: Node3D, neck: Node3D, fore: Node3D, ankles: Array[Node3D]) -> void:
	var waist: Dictionary = _looks.get(&"waist", {})
	var armor: Dictionary = _looks.get(&"armor", {})
	var cape: Dictionary = _looks.get(&"surcoat", {})
	if waist.get("kind") == "skirt" or _tunic.get("style") in ["robe", "dress", "kasaya"]:
		var skirt: bool = waist.get("kind") == "skirt"
		s.box(torso, Vector3(0, 0.48, 0), Vector3(0.64, 0.34, 0.43), waist.color if skirt else _tunic.cloth)
		s.box(torso, Vector3(0, 0.32, 0), Vector3(0.66, 0.05, 0.45), waist.band if skirt else _tunic.trim)
	if waist.get("kind") == "belt":
		s.box(torso, Vector3(0, 0.76, 0.21), Vector3(0.15, 0.11, 0.05), waist.buckle)
	if armor.has("mirror"):
		s.box(torso, Vector3(0, 0.95, 0.22), Vector3(0.16, 0.16, 0.04), armor.mirror)
	elif _tunic.get("style") == "jacket":
		for i: int in 3:
			s.box(torso, Vector3(0.03, 1.04 - i*0.085, 0.2), Vector3(0.09, 0.036, 0.03), _tunic.get("buttons", "d8bf7a"))
	if not cape.is_empty() or armor.has("cloak"):
		s.box(torso, Vector3(0, 0.75, -0.235), Vector3(0.69, 0.86, 0.08), cape.get("color", armor.get("cloak")))
		s.box(torso, Vector3(0, 1.15, -0.06), Vector3(0.75, 0.14, 0.4), cape.get("collar", armor.get("trim")))
	if not _shoes.is_empty():
		for ankle: Node3D in ankles:
			s.box(ankle, Vector3(0, -0.51, 0.06), Vector3(0.234, 0.04, 0.355), _shoes.get("sole", "47382c"))
	if _looks.has(&"wrists"):
		s.box(fore, Vector3(0, -0.31, 0.01), Vector3(0.23, 0.05, 0.26), _looks[&"wrists"].color)
	if _looks.has(&"finger"):
		s.box(fore, Vector3(0, -0.39, 0.128), Vector3(0.06, 0.06, 0.04), _looks[&"finger"].gem)
	if _looks.has(&"neck"):
		var chain: Dictionary = _looks[&"neck"]
		var face: String = chain.get("charm", chain.get("bead", chain.get("color", "e6c34a")))
		s.box(torso, Vector3(0, 1.09, 0.255), Vector3(0.11, 0.1, 0.05), face)
		if chain.get("kind") == "token":
			s.box(torso, Vector3(0, 1.09, 0.285), Vector3(0.045, 0.05, 0.02), chain.emblem)
	var head: Dictionary = _looks.get(&"head", {})
	match String(head.get("kind", "")):
		"earrings":
			for side: float in [-1.0, 1.0]:
				s.box(neck, Vector3(side*0.224, 1.34, 0.12), Vector3(0.06, 0.12, 0.06), head.drop)
		"eyepatch":
			s.box(neck, Vector3(-0.09, 1.45, 0.26), Vector3(0.13, 0.1, 0.04), head.color)
		"flower":
			s.box(neck, Vector3(-0.21, 1.63, 0.18), Vector3(0.15, 0.15, 0.09), head.get("petal", "e8b83a"))
		"headwear":
			if head.style == "hairpin":
				s.tilted_box(neck, Vector3(0, 1.74, -0.06), Vector3(0.52, 0.04, 0.04), head.color, Vector3(0, 0, -0.19))
			else:
				s.box(neck, Vector3(0, 1.615, 0.235), Vector3(0.1, 0.06, 0.035), head.get("gem", head.get("accent", head.color)))
	_stow(s, torso)


func _stow(s: Shapes, torso: Node3D) -> void:
	if _stowed != null:
		_stowed.free()
		_stowed = null
		primary = null
		secondary = null
	for slot: StringName in [PlayerOutfit.PRIMARY, PlayerOutfit.SECONDARY]:
		if not _looks.has(slot):
			continue
		if _stowed == null:
			_stowed = Node3D.new()
			_stowed.name = "Stowed"
			torso.add_child(_stowed)
		var model := Node3D.new()
		var first := slot == PlayerOutfit.PRIMARY
		if first:
			primary = model
		else:
			secondary = model
		model.name = "Primary" if first else "Secondary"
		_stowed.add_child(model)
		var item: Dictionary = _looks[slot].duplicate()
		# The bag displays a blade point up. On the back the hilt comes over
		# the shoulder instead, but the tassel must still hang down.
		var hilt_up: bool = item.kind in ["sword", "saber", "dagger"]
		var tassel: String = item.get("tassel", "") if hilt_up else ""
		if hilt_up:
			item.erase("tassel")
		VoxelItemLook.build(model, item)
		var box := VoxelItemLook.bounds(model)
		var side: float = 1.0 if first else -1.0
		var long: bool = box.size.y > 0.7 and box.size.y > box.size.x * 1.6
		var at := Vector3(side*0.12, 0.99, -0.315 if first else -0.44) if long else Vector3(side*0.32, 0.66, 0.18)
		var length: float = 1.65 if item.kind in ["staff", "fork"] else 1.32 * float(item.get("length", 1.0))
		model.rotation.z = (PI if hilt_up else 0.0) - side * (0.74 if long else 0.38)
		model.scale = Vector3.ONE * ((minf(length, 1.65) if long else 0.48) / box.size[box.size.max_axis_index()])
		model.position = at - model.basis * box.get_center()
		if not tassel.is_empty():
			var knot := Vector3(0, -float(item.get("length", 1.0))*0.5 - 0.025, 0)
			var down := Vector3.DOWN.rotated(Vector3.BACK, -model.rotation.z)
			s.tilted_box(model, knot + down*0.09, Vector3(0.037, 0.18, 0.037), tassel, -model.rotation)
