class_name VoxelTraffic
extends RefCounted

## Silhouettes without names or combat models. The lower graphics setting changes only
## distant drawings, never which passerby's voice is heard, or who is within reach.
const Person = preload("res://presentation/voxel/actors/voxel_person.gd")
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")

## The street performer's blows, one after another, the kind of each in turn, and the one it is at.
const ROUTINE: Array[StringName] = [CombatMoveTags.HEAVY, CombatMoveTags.QUICK, CombatMoveTags.FEINT, CombatMoveTags.GUARD]
const SHARES: Array[float] = [0.3, 0.08, 0.14, 0.18]
var _performer: Person
var _blow: BattleDuelTake.Part
var _blow_at: int = -1
var models: Dictionary[StringName, Node3D] = {}


func sync(world: Node3D, map: WorldMapController, detail_bounds: Rect2 = Rect2()) -> void:
	var traffic: WorldMapTraffic = map.traffic
	if traffic.book == null:
		return
	var left: int = traffic.book.limit
	if GraphicsQuality.level == GraphicsQuality.Value.LOW:
		left /= 2
	var shown: Dictionary[StringName, bool] = {}
	var ordered: Array[WorldMapTraffic.Foot] = traffic.feet.values()
	if GraphicsQuality.level == GraphicsQuality.Value.LOW:
		var player: Vector2 = map.player_body.global_position
		ordered.sort_custom(func(a: WorldMapTraffic.Foot, b: WorldMapTraffic.Foot) -> bool: return a.body.global_position.distance_squared_to(player) < b.body.global_position.distance_squared_to(player))
	for foot: WorldMapTraffic.Foot in ordered:
		var walk: StreetSchedule.Walker = foot.walker
		if walk.role.bodies > left:
			continue
		left -= walk.role.bodies
		shown[walk.id] = true
		if not models.has(walk.id):
			models[walk.id] = _make(world, walk.role)
		var model: Node3D = models[walk.id]
		model.position = VoxelMapGeometry.point(foot.body.global_position, 0.02)
		model.rotation.y = foot.turned
		var distance: float = foot.stride
		var step: float = distance - float(model.get_meta("stride", distance))
		model.set_meta("stride", distance)
		var detailed: bool = detail_bounds.has_point(foot.body.global_position)
		for index: int in walk.role.bodies:
			var person: Person = model.get_child(index) as Person
			person.set_detail(detailed)
			if step > 0.0:
				person._process(step * 0.009)
		if step <= 0.0:
			continue
		if not walk.role.chair.is_empty() or not walk.role.load_kind.is_empty():
			var prop: Node3D = model.get_child(walk.role.bodies) as Node3D
			prop.position.y = absf(sin(distance * 0.0945)) * 0.044
			prop.rotation.z = sin(distance * 0.0945) * 0.022
	for id: StringName in models.keys():
		if not shown.has(id):
			models[id].queue_free()
			models.erase(id)


func _make(world: Node3D, role: StreetSchedule.Role) -> Node3D:
	var model := Node3D.new()
	world.add_child(model)
	var card: Dictionary = PersonLooks.card(role.card)
	for i: int in role.bodies:
		var person := Person.new()
		person.configure(card)
		person.coat = card.get("coat", "726344")
		person.walking = true
		model.add_child(person)
		person.set_process(false)
		if role.bodies > 1:
			var offset := role.offset_px() * (1.0 if i == 0 else -1.0)
			person.position = VoxelMapGeometry.point(offset)
	if role.chair.is_empty() and role.load_kind.is_empty():
		return model
	var prop := Node3D.new()
	model.add_child(prop)
	var s := Shapes.new()
	if not role.chair.is_empty():
		var lacquer: String = role.chair.body
		var silk: String = role.chair.curtain
		for x: float in [-0.48, 0.48]:
			s.box(prop, Vector3(x,1.26,0), Vector3(0.09,0.11,4.16), "603622")
		s.box(prop, Vector3(0,1.32,0), Vector3(1.28,1.73,1.68), lacquer)
		for x: float in [-0.66,0.66]:
			s.box(prop,Vector3(x,1.59,0),Vector3(0.06,0.72,0.96), "442422")
			for z: float in [-0.37,0.37]:
				s.box(prop,Vector3(x*1.04,1.59,z),Vector3(0.07,0.77,0.31),silk)
		for y: float in [0.46,1.1,2.12]:
			s.box(prop,Vector3(0,y,0),Vector3(1.39,0.08,1.76),"dda649")
		for i: int in 4:
			s.box(prop,Vector3(0,2.26+i*0.11,0),Vector3(1.68-i*0.32,0.12,1.99-i*0.4),"38252a")
		s.box(prop,Vector3(0,2.75,0),Vector3.ONE*0.18,"e5b548")
	else:
		var basket := StreetSchedule.Role.BASKET / VoxelMapGeometry.UNIT
		s.box(prop,Vector3(basket.x,1.35,0),Vector3(0.08,0.08,2.52),"aa7640")
		for z: float in [-basket.y, basket.y]:
			s.box(prop,Vector3(basket.x,1,z),Vector3(0.04,0.7,0.04),"7a492e")
			s.box(prop,Vector3(basket.x,0.5,z),Vector3(0.69,0.48,0.62),"bd833f")
			s.box(prop,Vector3(basket.x,0.72,z),Vector3(0.75,0.09,0.67),"795125")
			for i: int in 3:
				s.box(prop,Vector3(0.1+i*0.18,0.79,z),Vector3(0.17,0.22,0.39),"64813e" if i != 1 else "92a74c")
	s.flush()
	return model


func show(actors: Dictionary, traffic: WorldMapTraffic, fighting: bool) -> void:
	var artist: NpcRuntimeState = traffic.artist
	if artist == null or not actors.has(artist.character_id) or fighting:
		if is_instance_valid(_performer) and not fighting:
			if _blow != null:
				_blow.let_go()
			_performer.stand_down(0.18)
		_performer = null
		_blow = null
		return
	var actor: Node3D = actors[artist.character_id]
	var person: Person = actor.get_child(0) as Person
	if person == null:
		return
	if _performer != person:
		_performer = person
		_blow_at = -1
		person.take_guard(traffic.book.show.weapon)
	var at: float = traffic.elapsed / traffic.book.show.beat
	var t: float = fposmod(at, 1.0)
	if _blow == null or _blow_at != int(at):
		_blow_at = int(at)
		_blow = BattleDuelTake.Part.new()
		_blow.take_up(person, 0.0)
		_blow.add(0.0, person.guard_pose(), person.position)
		_blow.strikes(_blow.cut(BattleSceneShow.template_of(ROUTINE[_blow_at % ROUTINE.size()]), ""), 1.0, SHARES, person.position, person.position)
	_blow.show(t, Vector3.INF)
