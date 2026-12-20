extends MultiMeshInstance3D

## One small flight of windborne seeds at a time comes off the tall grass.
## Each seed follows subsequent turns of the wind and sinks in wet air.
## Only the grass actually drawn supplies the starts. No gameplay draws.
class Seed:
	var at: Vector3
	var color: Color
	var lift: float
	var speed: float
	var phase: float
	var age := 0.0
	var landed := false

var _heads := PackedVector4Array()
var _colors := PackedColorArray()
var _seeds: Array[Seed] = []
var _rng := RandomNumberGenerator.new()
var _wait := 0.0
var _field := AABB()


func _init(style: Dictionary) -> void:
	name = "Chaff"
	_rng.seed = 4987
	# The hull, its broken tip and a darker stem turn together.
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	VoxelFoliage._box(surface, Vector3.ZERO, Vector3(0.126,0.048,0.063), Color.WHITE)
	VoxelFoliage._box(surface, Vector3(0.092,0.012,0), Vector3(0.058,0.028,0.034), Color.WHITE)
	VoxelFoliage._box(surface, Vector3(-0.097,-0.009,0), Vector3(0.068,0.023,0.024), Color("ae875c"))
	surface.index()
	var grains := MultiMesh.new()
	grains.transform_format = MultiMesh.TRANSFORM_3D
	grains.use_colors = true
	grains.mesh = surface.commit()
	grains.instance_count = maxi(0,int(style.get("count", 36)))
	grains.visible_instance_count = 0
	for tone: String in style.get("colors", ["deb566","f8dc93","d8a44e"]):
		_colors.append(Color(tone))
	multimesh = grains
	var straw := StandardMaterial3D.new()
	straw.vertex_color_use_as_albedo = true
	straw.roughness = 0.95
	straw.metallic_specular = 0.08
	material_override = straw
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## A sample from each planted batch, before the transforms are released.
func gather(plumes: Array) -> void:
	for i: int in range(0, plumes.size(), 11):
		var tuft: Transform3D = plumes[i]
		var p := tuft.origin
		_heads.append(Vector4(p.x,p.y,p.z,tuft.basis.y.length()*0.62))
		_field = AABB(p,Vector3.ZERO) if _heads.size()==1 else _field.expand(p)
	# Flight lasts at most 2.4 s, at under 4 units/s from a bent stem.
	multimesh.custom_aabb = _field.grow(12.0)


func advance(delta: float, clock: float, wind: Vector2, strength: float, rain: float, lands: Callable) -> void:
	if _heads.is_empty() or _colors.is_empty() or delta <= 0.0:
		return
	# Only a gust reaching the heads can shake chaff free. A sheltered
	# hollow has no guiding wind, even when the map's general air stirs.
	if wind.length_squared() > 0.09 and _seeds.size() < multimesh.instance_count:
		_wait -= delta * multimesh.instance_count * (0.14 + strength*0.34) * (1.0 - rain*0.76)
		if _wait <= 0.0:
			_wait = _rng.randf_range(0.7,1.8)
			_shed(clock, wind, strength)
	if _seeds.is_empty():
		return
	var across := Vector2(-wind.y,wind.x)
	var shown := 0
	for grain: Seed in _seeds:
		grain.age += delta
		var t := grain.age
		if t >= 2.4:
			continue
		var spin := t*5.6 + grain.phase
		if not grain.landed:
			var drift := wind * grain.speed * (0.66 + strength*0.34) + across * (sin(spin)*0.48)
			grain.lift -= delta * (1.65 + rain*1.9 + 1.5*(1.0-wind.length()))
			grain.at += Vector3(drift.x,grain.lift,drift.y) * delta
			var floor_y: float = lands.call(grain.at) if lands.is_valid() else 0.0
			if grain.at.y < floor_y - 0.3:
				continue # Into a cliff face.
			if grain.at.y <= floor_y + 0.066:
				grain.at.y = floor_y + 0.066
				grain.landed = true
				grain.age = maxf(t,2.0)
		var turn := Basis(Vector3.UP, grain.phase) if grain.landed else Basis.from_euler(Vector3(spin,-wind.angle()+0.5*sin(spin),0.82*cos(spin*1.7)))
		var size := minf(1.0, t*7.0) * (1.0 - smoothstep(2.0,2.4,t))
		multimesh.set_instance_transform(shown, Transform3D(turn.scaled(Vector3.ONE*size),grain.at))
		multimesh.set_instance_color(shown,grain.color)
		_seeds[shown] = grain
		shown += 1
	_seeds.resize(shown)
	if shown != multimesh.visible_instance_count:
		multimesh.visible_instance_count = shown


func _shed(clock: float, wind: Vector2, strength: float) -> void:
	var heading := wind.normalized()
	for attempt: int in 3:
		var head := _heads[_rng.randi_range(0,_heads.size()-1)]
		# The passing wave that bends the grass (meadow.gdshader).
		var wave := sin(clock*1.25 - Vector2(head.x,head.z).dot(heading)*0.6)
		if wave < 0.32:
			continue
		var push := wind * head.w * (0.25 + 0.67*smoothstep(-0.3,1.0,wave))
		var count := mini(_rng.randi_range(1,3), multimesh.instance_count-_seeds.size())
		for i: int in count:
			var grain := Seed.new()
			grain.at = Vector3(head.x+push.x, head.y+head.w*0.9, head.z+push.y)
			grain.color = _colors[_rng.randi_range(0,_colors.size()-1)]
			grain.lift = _rng.randf_range(0.7,1.42) + strength*0.34
			grain.speed = _rng.randf_range(2.15,3.72)
			grain.phase = _rng.randf_range(0.0,TAU)
			_seeds.append(grain)
		return
