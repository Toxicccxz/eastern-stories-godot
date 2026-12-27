class_name VoxelAmbience
extends Node3D

## Small moving things that make a place feel alive: birds wheeling overhead, dust on the
## wind, smoke from a fire, water dripping in a cave. Layout `ambience` places the birds
## and dust; props add their own smoke and drips. Presentation only: no collision, no
## gameplay random draws, nothing saved.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const Chaff = preload("res://presentation/voxel/terrain/voxel_chaff.gd")
const Gull = preload("res://presentation/voxel/voxel_gull.gd")
const Crow = preload("res://presentation/voxel/actors/voxel_perching_crow.gd")
const Forager = preload("res://presentation/voxel/terrain/voxel_forager.gd")
const Koi = preload("res://presentation/voxel/terrain/voxel_koi.gd")
const Tumbleweed = preload("res://presentation/voxel/terrain/voxel_tumbleweed.gd")
var clock: float = 0.0
var _birds: Array[Dictionary] = []
var _chaff: Chaff
var _gulls: Array[Gull] = []
var crows: Array[Crow] = []
var _foragers: Array[Forager] = []
var _tumbleweeds: Array[Tumbleweed] = []
var _motes: Array[Dictionary] = []
var _puffs: Array[Dictionary] = []
var _veils: Array[ShaderMaterial] = []
var _travel := Vector2.ZERO
var _drops: Array[Dictionary] = []
var _flames: Array[Node3D] = []
var _flags: Array[Dictionary] = []
var _hazes: Dictionary[String, StandardMaterial3D] = {}
var _liquids: Dictionary[String, StandardMaterial3D] = {}
var _falling: Array[Dictionary] = []
var _fireflies: Array[Dictionary] = []
var _glow: StandardMaterial3D
var _halos: Array[SwarmHalo] = []
var _halo_quality: int = -1
var _sprays: Array[Dictionary] = []
var _bubbles: Array[Dictionary] = []
var _swaying: Array[Dictionary] = []
var _floating: Array[Dictionary] = []
var _drifting: Array[Dictionary] = []
var _bolts: Array[Dictionary] = []
var _sunbeams: Array[Dictionary] = []
var _fish: Array[Dictionary] = []
## Fish under a water's surface, each on its own round (VoxelWaterLife).
var _swimmers: Array[Dictionary] = []
## Where the walker is in the 2D map. No footsteps in a static preview.
var observer := Vector2.INF
var walker_materials: Array[ShaderMaterial] = []
var liquid_surfaces: Array[ShaderMaterial] = []
var _koi: Array[Koi] = []
var _blinks: Array[Dictionary] = []
var _spinning: Array[Dictionary] = []
## How far into night the view is (0 day .. 1 night), set by the view each frame:
## fireflies come out only in the dark.
var night: float = 0.0
## 第十章 A (DECISIONS「风」): the map's guiding wind as the view gives it each frame (px space unit
## vector, ZERO still); dust with `follows_wind` drifts along it instead of its own `wind`.
var guiding_wind: Vector2 = Vector2.ZERO
## 风 (DECISIONS「风与落叶」): how hard the map's air blows (VoxelWind.strength, 0 still .. 1 a gale)
## and where to, as the view gives them each frame: what hangs swings the wider, a flag flies the
## harder, smoke leans along it. 0 (a bare ambience): each as it was built.
var wind_blow: float = 0.0
var wind_heading: Vector2 = Vector2.ZERO
## DECISIONS「氛围动画」: the view's camera. What stirs out of its sight is not moved (each
## frame's pose is the clock's, so it is where it should be when it comes back into sight), and a
## slow sway is written only once it has moved a step: a moved thing is work for the renderer
## (its bounds, its lights, the shadows it casts), however little it moved. Unset: all of it moves.
var camera: Camera3D
## What the camera sees (local units): the middle of the screen and its right and up, and how
## far the screen reaches along them, grown by SEEN_MARGIN (a flag's cloth, a puff's rise reach
## past where they hang, a waterfall's spray past its foot, a ferry past its middle). The view is
## orthogonal, so a thing is on screen exactly when its offset along right and up is within that;
## `_watching` false (no camera, another projection): all of it.
var _watching: bool = false
var _sight_origin := Vector3.ZERO
var _sight_right := Vector3.RIGHT
var _sight_up := Vector3.UP
var _sight_half := Vector2.ZERO
const SEEN_MARGIN: float = 4.0
## Whether lamps cast shadows now (the view sets it from the lighting): a stirring flag's
## shadow is then cast by a still copy (`_shadow_flag`).
var lamp_shadows: bool = false
var _flags_still_shadow: bool = false
var _flags_shadowed: int = 0
## How a flag's cloth hangs at rest (the middle of its flutter).
const FLAG_REST := Vector3(0.0,0.2,0.0)
## Radians a hanging thing turns before it is written again (a bell's slow swing: well under
## a pixel at the view's scale).
const SWAY_STEP: float = 0.004
## Things that stay put while they stir, each kind's entries near the screen (`_STAYING`), worked
## out again only once the sight has moved: a few hundred hangings on a big map, a few dozen near.
var _near: Dictionary[String, Array] = {}
## The sight `_near` was worked out for (and how many things there were then).
var _near_watching: bool = false
var _near_origin := Vector3.INF
var _near_right := Vector3.ZERO
var _near_up := Vector3.ZERO
var _near_half := Vector2.ZERO
var _near_count: int = -1
## Units past the screen `_near` reaches: the sight may move half of it before it is worked out again.
const SEEN_SLACK: float = 2.0
## Kinds that stay put while they stir: [the entry's node, its rest place in its parent ("": the
## node's own position, which the stirring never moves)].
const _STAYING: Dictionary = {
	"_flags": ["node", ""], "_swaying": ["node", ""], "_floating": ["node", "base"], "_puffs": ["node", "base"],
	"_sprays": ["node", "base"], "_bubbles": ["node", "base"], "_drops": ["drop", "at"], "_flame_entries": ["node", ""],
}
## `_flames` as entries, for `_near`.
var _flame_entries: Array[Dictionary] = []

## `birds`: [{"at": [x, y] px, "radius": px, "count": n, "height": units, "color": hex}],
## `dust`: [{"rect": [x0, y0, x1, y1] px, "count": n, "color": hex, "wind": [x, z], "height": [low, high]}],
## `fall`: pine needles or leaves drifting down from the canopy, [{"rect", "count",
## "colors", "height", "wind"}] (`up`: sparks rising from a fire instead, `glow`: lit by
## themselves), `fireflies`: [{"rect", "count", "color", "height"}]. For embers or
## fireflies, `halo` is the radius of their glow in world units. Dust may have a `size`
## (units: a long streak of mist on the wind; `alpha`: seen through), `flit` (moths: quick darting about a lamp),
## `day` (seen only while it is light: motes in a sunbeam), `follows_wind` (carried along the
## map's guiding wind, `guiding_wind`, its `wind` only how fast), `beam` (a faint slanting shaft of
## light from the rect's first edge down into the room, with the motes; day only).
## `lightning`: [{"rect", "every" seconds, "color", "height", "range", "energy"}]: a bolt now
## and then somewhere over the rect, the land lit white. `smoke`: [{"at": [x, y] px, "height"
## units, "color", "count", "size"}]: puffs rising from a spot (a room's stove or lamp when no
## prop of its own smokes there). A flock may have a `size` (a bird's scale: small swallows, big
## birds), `wader` (folded neck, trailing legs, slow beats) and `rise` (units between birds).
## `gulls`: [{"at": centre px, "radii": [x, z] px, "height": cruise altitude, "count": n,
## "size": scale}]. Leave the southern arc over open sea for the dive.
## `orioles`, `hares`: [{"at": feeding place px, "cover": refuge px, "size": scale}].
## Leave the ground between the hare's two places clear for its bounds.
## `chaff`: {"count": limit on seeds in the air, "colors": hexes}. A guiding wind
## carries them from the actual plumes in the meadow.
## `veils`: low to high, so a sheet always draws over the water and the one below it.
## A bank under the playable surface is opaque, with its own shadow and crest colours.
## `fish`: [{"rect", "count",
## "height": [low, high], "color", "size"}]: small dark fish swimming back and forth (lakebottom2.c:
## 能模糊地看到顶外的小鱼游来游去).
func configure(data: Dictionary) -> void:
	add(data)
	if data.has("chaff"):
		var geometry := get_parent() as VoxelMapGeometry
		if geometry != null and geometry.foliage != null:
			_chaff = Chaff.new(data["chaff"])
			add_child(_chaff)
			geometry.foliage.collect_plumes = _chaff.gather
	for scatter: Dictionary in data.get("veils", []):
		var r: Array = scatter["rect"]
		var plane := PlaneMesh.new()
		plane.size = Vector2(r[2]-r[0], r[3]-r[1]) / VoxelMapGeometry.UNIT
		var mist := MeshInstance3D.new()
		mist.name = "Veil%d" % _veils.size()
		mist.position = VoxelMapGeometry.point(Vector2(r[0]+r[2], r[1]+r[3])*0.5, float(scatter["height"]))
		mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mist.mesh = plane
		var sheet := ShaderMaterial.new()
		if scatter.has("bank"):
			sheet.shader = preload("res://presentation/voxel/shaders/cloud_bank.gdshader")
			sheet.set_shader_parameter("shade", Color(String(scatter["bank"])))
			sheet.set_shader_parameter("light", Color(String(scatter["color"])))
			sheet.set_shader_parameter("speed", float(scatter["speed"]))
			mist.material_override = sheet
			add_child(mist)
			carry(sheet)
			continue
		# Water tiles sort by their own centres, which change order when turning.
		sheet.render_priority = 1 + _veils.size()
		sheet.shader = preload("res://presentation/voxel/shaders/drifting_veil.gdshader")
		sheet.set_shader_parameter("sunlit", Color(String(scatter["color"])))
		sheet.set_shader_parameter("moonlit", Color(String(scatter["night"])))
		sheet.set_shader_parameter("opacity", float(scatter["opacity"]))
		sheet.set_shader_parameter("speed", float(scatter["speed"]))
		sheet.set_shader_parameter("dry", bool(scatter.get("dry", false)))
		sheet.set_shader_parameter("dense", bool(scatter.get("dense", false)))
		sheet.set_shader_parameter("morning", float(scatter.get("morning", 1.0)))
		mist.material_override = sheet
		add_child(mist)
		carry(sheet)

## Give a moving surface the same wind displacement, clock and air as the mist.
func carry(sheet: ShaderMaterial) -> void:
	_veils.append(sheet)

## More of the same after `configure` (a room's life adds what its use calls for: VoxelLife).
func add(data: Dictionary) -> void:
	if data.has("orioles") or data.has("hares"):
		var coats := Shapes.new()
		for kind: String in ["orioles", "hares"]:
			for patch: Dictionary in data.get(kind, []):
				var animal := Forager.new(coats, patch, kind == "orioles")
				add_child(animal)
				_foragers.append(animal)
		coats.pool_plain_colours()
		coats.flush()
	if data.has("gulls"):
		var feathers := Shapes.new()
		var group := 0
		for flock: Dictionary in data["gulls"]:
			for i: int in int(flock.get("count", 3)):
				var gull := Gull.new(feathers, flock, i, group)
				add_child(gull)
				_gulls.append(gull)
			group += 1
		feathers.pool_plain_colours()
		feathers.flush()
	var shapes := Shapes.new()
	var index: int = 0
	for drift: Dictionary in data.get("tumbleweeds",[]):
		var bush := Tumbleweed.new(shapes,drift)
		_tumbleweeds.append(bush)
		add_child(bush)
	for flock: Dictionary in data.get("birds",[]):
		var at: Array = flock["at"]
		for i: int in int(flock.get("count",3)):
			var bird := Node3D.new()
			add_child(bird)
			bird.scale = Vector3.ONE*float(flock.get("size",1.0))
			var color: String = String(flock.get("color","3b332c"))
			shapes.box(bird,Vector3.ZERO,Vector3(0.16,0.12,0.42),color)
			var wader: bool = flock.get("wader",false)
			if wader:
				shapes.box(bird,Vector3(0,0.05,0.18),Vector3(0.13,0.16,0.13),color)
				shapes.box(bird,Vector3(0,0.13,0.26),Vector3(0.10,0.09,0.19),color)
				shapes.box(bird,Vector3(0,0.12,0.43),Vector3(0.036,0.037,0.19),"e3a328")
			var wings: Array[Node3D] = []
			for side: float in [-1.0,1.0]:
				var wing := Node3D.new()
				bird.add_child(wing)
				shapes.box(wing,Vector3(side*0.32,0,0),Vector3(0.6,0.04,0.24),color)
				if wader:
					shapes.tilted_box(bird,Vector3(side*0.047,-0.033,-0.34),Vector3(0.026,0.03,0.46),"473c35",Vector3(-0.1,-0.06*side,0))
					for j: int in 3:
						shapes.box(wing,Vector3(side*(0.55+0.09*j),-0.016*j,-0.08-0.06*j),Vector3(0.108,0.035,0.34-j*0.045),color)
				wings.append(wing)
			_birds.append({"node":bird,"wings":wings,"beat":4.6+i*0.15 if wader else 9.0,"centre":Vector3(float(at[0])/32.0,float(flock.get("height",7.0))+i*float(flock.get("rise",0.6)),float(at[1])/32.0),
				"radius":float(flock.get("radius",160))/32.0*(0.7+0.15*i),"speed":0.35+0.07*i,"phase":index*1.7+i*2.3})
		index += 1
	for cloud: Dictionary in data.get("dust",[]):
		var r: Array = cloud["rect"]
		var wind: Array = cloud.get("wind",[1.0,-0.4])
		var grain: Array = cloud.get("size",[0.07,0.05,0.07])
		# One MultiMesh for the cloud (a draw call, not one per mote).
		var alpha: float = float(cloud.get("alpha",1.0))
		# `height`: [low, high] units the motes keep between (moths under a lamp hang high).
		var band: Array = cloud.get("height",[0.2,1.8])
		var flit: float = float(cloud.get("flit",0.0))
		var reach := Vector3(0.22*flit,0.15+0.12*flit,0.22*flit)+Vector3(float(grain[0]),float(grain[1]),float(grain[2]))
		var motes: MultiMesh = _swarm(Vector3(float(grain[0]),float(grain[1]),float(grain[2])),int(cloud.get("count",24)),false,alpha < 1.0,alpha < 1.0,
			_within(r,float(band[0]),float(band[1]),reach))
		var holder := get_child(get_child_count()-1) as MultiMeshInstance3D
		var tone := Color(String(cloud.get("color","c8b48a")),alpha)
		for i: int in motes.instance_count:
			motes.set_instance_color(i,tone)
			var phase: float = i*12.9898+index*3.7
			_motes.append({"multi":motes,"index":i,"holder":holder,"x0":float(r[0])/32.0,"z0":float(r[1])/32.0,"w":(float(r[2])-float(r[0]))/32.0,"d":(float(r[3])-float(r[1]))/32.0,
				"u":fposmod(sin(phase)*43758.5,1.0),"v":fposmod(sin(phase*1.7)*24634.6,1.0),"h":float(band[0])+fposmod(sin(phase*2.3)*1531.2,1.0)*(float(band[1])-float(band[0])),
				"wind":Vector2(float(wind[0]),float(wind[1])),"speed":0.06+fposmod(sin(phase*3.1)*812.7,1.0)*0.08,
				"flit":float(cloud.get("flit",0.0)),"day":cloud.get("day",false),"follows":cloud.get("follows_wind",false),"top":float(band[1])+0.5})
		if cloud.get("beam",false):
			_beam(cloud,shapes)
		index += 1
	for bow: Dictionary in data.get("rainbow",[]):
		_rainbow(bow)
	for drift: Dictionary in data.get("fall",[]):
		var r: Array = drift["rect"]
		var colors: Array = drift.get("colors",["8a5a36","a8794a","6e8a47"])
		var wind: Array = drift.get("wind",[0.4,0.2])
		# One MultiMesh for the whole drift (a draw call, not one per needle).
		var needles: MultiMesh = _swarm(Vector3(0.18,0.018,0.035) if not drift.get("up",false) else Vector3(0.06,0.06,0.06),int(drift.get("count",20)),false,drift.get("glow",false),false,
			_within(r,0.0,float(drift.get("height",5.0)),Vector3(0.4,0.2,0.2)))
		var radius: float = float(drift.get("halo", 0.0)) if drift.get("glow", false) and drift.get("up", false) else 0.0
		_add_halo(radius, false)
		for i: int in needles.instance_count:
			needles.set_instance_color(i,Color(String(colors[i%colors.size()])))
			var phase: float = i*7.3121+index*3.1
			_falling.append({"multi":needles,"index":i,"x0":float(r[0])/32.0,"z0":float(r[1])/32.0,"w":(float(r[2])-float(r[0]))/32.0,"d":(float(r[3])-float(r[1]))/32.0,
				"u":fposmod(sin(phase)*43758.5,1.0),"v":fposmod(sin(phase*1.9)*24634.6,1.0),"t":fposmod(sin(phase*2.7)*9137.1,1.0),
				"height":float(drift.get("height",5.0)),"wind":Vector2(float(wind[0]),float(wind[1])),"rate":0.09+fposmod(sin(phase*3.3)*512.9,1.0)*0.06,"up":drift.get("up",false),"top":float(drift.get("height",5.0))})
			if radius > 0.0:
				_falling.back()["ember"] = true
		index += 1
	for swarm: Dictionary in data.get("fireflies",[]):
		var r: Array = swarm["rect"]
		if _glow == null:
			_glow = StandardMaterial3D.new()
			_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			_glow.albedo_color = Color(String(swarm.get("color","d9f27a")))
			_glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var flies: MultiMesh = _swarm(Vector3.ONE*0.07,int(swarm.get("count",12)),true,false,false,
			_within(r,float(swarm.get("height",1.0)),float(swarm.get("height",1.0)),Vector3(0.1,0.45,0.1)))
		var holder := get_child(get_child_count()-1) as MultiMeshInstance3D
		var radius := float(swarm.get("halo", 0.0))
		_add_halo(radius, true)
		for i: int in flies.instance_count:
			var phase: float = i*5.137+index*1.3
			var u := fposmod(sin(phase)*43758.5,1.0)
			var v := fposmod(sin(phase*1.3)*24634.6,1.0)
			if radius > 0.0:
				# Keep room for the full sway in _fly_pose: a bright point must
				# never wrap to the opposite side of the flower bed mid-flight.
				u = lerpf(0.112, 0.888, u)
				v = lerpf(0.082, 0.918, v)
			_fireflies.append({"node":holder,"multi":flies,"index":i,"x0":float(r[0])/32.0,"z0":float(r[1])/32.0,"w":(float(r[2])-float(r[0]))/32.0,"d":(float(r[3])-float(r[1]))/32.0,
				"u":u,"v":v,"h":float(swarm.get("height",1.0)),"phase":phase,"top":float(swarm.get("height",1.0))+0.5})
		index += 1
	for school: Dictionary in data.get("fish",[]):
		_school(school,index,shapes)
		index += 1
	for storm: Dictionary in data.get("lightning",[]):
		_lightning(storm,index)
		index += 1
	for fire: Dictionary in data.get("smoke",[]):
		var at: Array = fire["at"]
		smoke(self,Vector3(float(at[0])/32.0,float(fire.get("height",1.2)),float(at[1])/32.0),String(fire.get("color","8d877c")),int(fire.get("count",5)),float(fire.get("size",0.26)))
	shapes.flush()

## Small fish going to and fro along the rect, at their own heights, tails beating.
func _school(school: Dictionary, index: int, shapes: Shapes) -> void:
	var r: Array = school["rect"]
	var band: Array = school.get("height",[3.0,7.0])
	var color: String = String(school.get("color","3a5a78"))
	var size: float = float(school.get("size",1.0))
	for i: int in int(school.get("count",8)):
		var fish := Node3D.new()
		add_child(fish)
		fish.scale = Vector3.ONE*size
		shapes.box(fish,Vector3.ZERO,Vector3(0.1,0.12,0.4),color)
		var tail := Node3D.new()
		tail.position = Vector3(0,0,-0.2)
		fish.add_child(tail)
		shapes.box(tail,Vector3(0,0,-0.08),Vector3(0.03,0.16,0.14),color)
		if school.get("fins",false):
			fish.scale *= 0.75+0.23*sin(i*5.2)
			shapes.shard(fish,Vector3(0,0,0.034),Vector3(0.144,0.21,0.33),color,i)
			shapes.tilted_box(fish,Vector3(0,0.107,-0.018),Vector3(0.03,0.076,0.128),color,Vector3(0.43,0,0))
			for side: float in [-1.0,1.0]:
				shapes.tilted_box(tail,Vector3(0,0.062*side,-0.119),Vector3(0.036,0.074,0.15),color,Vector3(0.58*side,0,0))
		var phase: float = i*4.7+index*2.3
		_fish.append({"node":fish,"tail":tail,"x0":float(r[0])/32.0,"z0":float(r[1])/32.0,"w":(float(r[2])-float(r[0]))/32.0,"d":(float(r[3])-float(r[1]))/32.0,
			"u":fposmod(sin(phase)*43758.5,1.0),"v":fposmod(sin(phase*1.7)*24634.6,1.0),"h":float(band[0])+fposmod(sin(phase*2.3)*1531.2,1.0)*(float(band[1])-float(band[0])),
			"rate":0.012+fposmod(sin(phase*3.1)*812.7,1.0)*0.02,"phase":phase})

## A sunbeam: one faint slanting shaft from high on the rect's near (window) edge down to the
## floor at its far edge, seen through, day only (`_sunbeams` fade with the night).
func _beam(cloud: Dictionary, shapes: Shapes) -> void:
	var r: Array = cloud["rect"]
	var band: Array = cloud.get("height",[0.2,2.2])
	# From the window (`beam_from`, px; else the middle of the rect's top edge), high, down to
	# the floor at the rect's middle.
	var side: Array = cloud.get("beam_from",[(float(r[0])+float(r[2]))/2.0,float(r[1])])
	var from := Vector3(float(side[0])/32.0,float(band[1]),float(side[1])/32.0)
	var to := Vector3((float(r[0])+float(r[2]))/64.0,float(band[0]),(float(r[1])+float(r[3]))/64.0)
	var haze := StandardMaterial3D.new()
	haze.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	haze.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	haze.albedo_color = Color(String(cloud.get("color","f0e6c8")),0.06)
	haze.cull_mode = BaseMaterial3D.CULL_DISABLED
	var along: Vector3 = to-from
	if along.length()<0.1:
		return
	var width: float = minf(float(r[2])-float(r[0]),float(r[3])-float(r[1]))/32.0*0.7
	var shaft := MeshInstance3D.new()
	var alpha := 0.06
	if cloud.get("soft",false):
		# Doorway dust thins at both ends and at the edges of the light.
		var gradient := Gradient.new()
		gradient.colors = PackedColorArray([Color.WHITE,Color(1,1,1,0)])
		var wash := GradientTexture2D.new()
		wash.gradient = gradient
		wash.fill = GradientTexture2D.FILL_RADIAL
		wash.fill_from = Vector2(0.5,0.5)
		wash.fill_to = Vector2(1.0,0.5)
		haze.albedo_texture = wash
		alpha = 0.19
		var veil := PlaneMesh.new()
		veil.size = Vector2(width*1.4,along.length()*1.25)
		shaft.mesh = veil
	else:
		var mesh := BoxMesh.new()
		mesh.size = Vector3(width,0.08,along.length())
		shaft.mesh = mesh
	shaft.material_override = haze
	shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shaft.transform = Transform3D(Basis.looking_at(along.normalized(),Vector3.UP if absf(along.normalized().y)<0.99 else Vector3.RIGHT),(from+to)/2.0)
	add_child(shaft)
	_sunbeams.append({"node":shaft,"material":haze,"alpha":alpha})

## A rainbow (大会 A; the 虹台's 虹谷: 太阳照着的时候，雾里常挂着一道虹): a faint arch of six seen-through
## bands standing in the mist at `at` (px), its feet `span` px apart (east–west, facing the view),
## `height` units at its crown above `base`; by day only, fading with the night as the sunbeams do.
func _rainbow(bow: Dictionary) -> void:
	var at: Array = bow["at"]
	var radius: float = float(bow.get("span",640))/64.0
	var rise: float = float(bow.get("height",6.0))
	var centre := Vector3(float(at[0])/32.0,float(bow.get("base",-2.0)),float(at[1])/32.0)
	var alpha: float = float(bow.get("alpha",0.12))
	var bands: Array = ["e86a5a","f0a050","f2e070","8cd07a","70a8e0","a084d8"]
	var cube := BoxMesh.new()
	cube.size = Vector3(1,1,1)
	for band: int in bands.size():
		var haze := StandardMaterial3D.new()
		haze.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		haze.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		haze.albedo_color = Color(String(bands[band]),alpha)
		haze.cull_mode = BaseMaterial3D.CULL_DISABLED
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = cube
		var steps: int = 40
		multi.instance_count = steps
		var r: float = radius-band*0.22
		for i: int in steps:
			var a: float = PI*(float(i)+0.5)/steps
			var tall: float = rise*(r/radius)
			var spot := Vector3(-cos(a)*r,sin(a)*tall,0)
			var basis := Basis(Vector3(0,0,1),atan2(tall*cos(a),r*sin(a)))*Basis.from_scale(Vector3(PI*maxf(r,tall)/steps*1.2,0.22,0.06))
			multi.set_instance_transform(i,Transform3D(basis,spot))
		var arch := MultiMeshInstance3D.new()
		arch.multimesh = multi
		arch.material_override = haze
		arch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		arch.position = centre
		add_child(arch)
		_sunbeams.append({"node":arch,"material":haze,"alpha":alpha,"rainbow":true})
	# A little spindrift curling up from the near lip of the gorge.
	var spray := int(bow.get("spray",0))
	if spray > 0:
		mist(self,centre+Vector3(radius-1.37,0.96,0),1.74,"e3f5fa",spray)

## A bolt (zigzag of white-hot boxes, lit by itself) and the light it throws, both hidden but
## for a flash or two every `every` seconds; the light's energy is its own (VoxelLighting skips
## it: meta `own_energy`).
func _lightning(storm: Dictionary, index: int) -> void:
	var r: Array = storm["rect"]
	var bolt := Node3D.new()
	add_child(bolt)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(String(storm.get("color","e8f0ff")))
	var top: float = float(storm.get("height",14.0))
	var at := Vector3.ZERO
	var cube := BoxMesh.new()
	for step: int in 9:
		var next := at+Vector3(sin(step*2.7)*0.9,-top/9.0,cos(step*1.9)*0.5)*Vector3(top/14.0,1,top/14.0)
		var piece := MeshInstance3D.new()
		piece.mesh = cube
		piece.material_override = glow
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var along: Vector3 = next-at
		piece.transform = Transform3D(Basis.looking_at(along.normalized(),Vector3.RIGHT).scaled_local(Vector3(0.12,0.12,along.length())),(at+next)/2.0+Vector3(0,top,0))
		bolt.add_child(piece)
		at = next
	bolt.visible = false
	var flash := OmniLight3D.new()
	flash.light_color = Color(String(storm.get("color","e8f0ff")))
	flash.omni_range = float(storm.get("range",34.0))
	flash.omni_attenuation = 0.6
	flash.light_energy = 0.0
	flash.visible = false
	flash.set_meta("own_energy",true)
	add_child(flash)
	_bolts.append({"bolt":bolt,"flash":flash,"x0":float(r[0])/32.0,"z0":float(r[1])/32.0,"w":(float(r[2])-float(r[0]))/32.0,"d":(float(r[3])-float(r[1]))/32.0,
		"every":float(storm.get("every",6.0)),"phase":index*0.37,"strike":-1,"top":top,"energy":float(storm.get("energy",5.0))})

## The box (local units) a swarm's things keep within: its rect (px) between `low` and `high`,
## grown by `reach` (how far a thing strays past its place, and its own size).
func _within(r: Array, low: float, high: float, reach: Vector3) -> AABB:
	var box := AABB(Vector3(float(r[0])/32.0,low,float(r[1])/32.0),Vector3((float(r[2])-float(r[0]))/32.0,high-low,(float(r[3])-float(r[1]))/32.0)).abs()
	return box.expand(box.position-reach).expand(box.end+reach)

## Many small boxes moved together each frame: one MultiMesh (instance colours for needles,
## the shared glow for fireflies) under one instance. `bounds`: where its things keep, the
## MultiMesh's own box (DECISIONS「氛围动画」): without it the renderer works the box out again
## from every thing each frame they move (and the swarm is culled and lit by a box 64 units wide).
func _swarm(size: Vector3, count: int, glowing: bool, lit: bool = false, see_through: bool = false, bounds: AABB = AABB()) -> MultiMesh:
	var cube := BoxMesh.new()
	cube.size = size
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = not glowing
	multi.mesh = cube
	multi.instance_count = count
	multi.custom_aabb = bounds
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = multi
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Without bounds: never culled by its first frame's box (the things move all over their rect).
	instance.extra_cull_margin = 0.0 if bounds.has_volume() else 64.0
	if glowing:
		instance.material_override = _glow
	else:
		var needle := StandardMaterial3D.new()
		needle.vertex_color_use_as_albedo = true
		needle.roughness = 0.95
		if lit:
			needle.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		if see_through:
			needle.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		instance.material_override = needle
	add_child(instance)
	return multi

## Keep the same MultiMesh, clock, depth test and per-particle colours. On high,
## each point and its halo share a single camera-facing quad. No lights per spark.
class SwarmHalo:
	var holder: MultiMeshInstance3D
	var cube: Mesh
	var plain: StandardMaterial3D
	var quad := QuadMesh.new()
	var soft: StandardMaterial3D
	var nocturnal: bool

	func set_detail(enabled: bool) -> void:
		holder.multimesh.mesh = quad if enabled else cube
		holder.material_override = soft if enabled else plain


func _add_halo(radius: float, nocturnal: bool) -> void:
	if radius <= 0.0:
		return
	var halo := SwarmHalo.new()
	halo.holder = get_child(get_child_count()-1) as MultiMeshInstance3D
	halo.cube = halo.holder.multimesh.mesh
	halo.plain = halo.holder.material_override as StandardMaterial3D
	halo.nocturnal = nocturnal
	halo.quad.size = Vector2.ONE * radius * 2.0
	var texture := GradientTexture2D.new()
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 96
	texture.height = 96
	texture.use_hdr = true
	texture.gradient = Gradient.new()
	texture.gradient.offsets = PackedFloat32Array([0.0, 0.068, 0.11, 0.21, 0.5, 1.0])
	texture.gradient.colors = PackedColorArray([Color(4,4,4), Color(3,3,3),
		Color(0.83,0.83,0.83), Color(0.3,0.3,0.3), Color(0.065,0.065,0.065), Color.BLACK])
	halo.soft = halo.plain.duplicate() as StandardMaterial3D
	halo.soft.albedo_texture = texture
	halo.soft.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	halo.soft.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	halo.soft.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	halo.soft.billboard_keep_scale = true
	halo.holder.multimesh.custom_aabb = halo.holder.multimesh.custom_aabb.grow(radius)
	halo.set_detail(GraphicsQuality.level != GraphicsQuality.Value.LOW)
	_halos.append(halo)


## Spray and mist where falling water strikes (a waterfall's foot): pale puffs billowing
## out across `radius` (units) about a (local) point and rising as they thin.
func mist(parent: Node3D, at: Vector3, radius: float, color: String = "e4eef0", count: int = 10) -> void:
	if not _hazes.has(color+"mist"):
		var haze := StandardMaterial3D.new()
		haze.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		haze.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		haze.albedo_color = Color(color,0.16)
		_hazes[color+"mist"] = haze
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE*0.3
	for i: int in count:
		var puff := MeshInstance3D.new()
		puff.mesh = cube
		puff.material_override = _hazes[color+"mist"]
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(puff)
		_sprays.append({"node":puff,"base":at,"phase":float(i)/count,"angle":i*2.39996,"radius":radius})

## Bubbles rising in still water and breaking at the surface (lake.c's 气泡), within
## `radius` units of a (local) point at the water's level.
func bubbles(parent: Node3D, at: Vector3, radius: float, color: String = "c9d8c4", count: int = 6) -> void:
	if not _liquids.has(color+"bubble"):
		var liquid := StandardMaterial3D.new()
		liquid.albedo_color = Color(color)
		liquid.roughness = 0.05
		liquid.metallic = 0.3
		_liquids[color+"bubble"] = liquid
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE*0.09
	for i: int in count:
		var bubble := MeshInstance3D.new()
		bubble.mesh = mesh
		bubble.material_override = _liquids[color+"bubble"]
		bubble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(bubble)
		var a: float = i*2.39996
		_bubbles.append({"node":bubble,"base":at+Vector3(cos(a),0,sin(a))*radius*sqrt(float(i+1)/count),"phase":fposmod(i*0.618,1.0)})

## A hanging thing (a vine, a curtain's strip) that swings gently about its top.
func sway(node: Node3D, phase: float, amount: float = 0.08) -> void:
	node.set_meta("swinging", true)
	_swaying.append({"node":node,"phase":phase,"amount":amount})

## A fish swimming its round under a water's surface: about `centre` (local units) on an ellipse
## of `radii` (x, z units), `rate` radians a second (negative: the other way round), now quicker,
## now slower, its `tail` beating.
func swim(node: Node3D, tail: Node3D, centre: Vector3, radii: Vector2, rate: float, phase: float) -> void:
	_swimmers.append({"node":node,"tail":tail,"centre":centre,"radii":radii,"rate":rate,"phase":phase,"reach":maxf(radii.x,radii.y)+0.5})

## A floating thing (a moored boat) riding the swell: it rises and falls by `height` units
## and rolls by `roll` radians about where it was put.
func bob(node: Node3D, phase: float, height: float = 0.08, roll: float = 0.05) -> void:
	_floating.append({"node":node,"phase":phase,"height":height,"roll":roll,"base":node.position,"turn":node.rotation})

## Mist oscillates about its bed. A positive `submerge` gives a one-way
## passage instead, sinking the whole silhouette into cloud on either end.
func drift(node: Node3D, phase: float, reach: float = 1.2, submerge: float = 0.0, heave: float = 0.08) -> void:
	_drifting.append({"node":node,"phase":phase,"reach":reach,"base":node.position,"submerge":submerge,"heave":heave})

## Grey puffs rising from a fire's (local) point, swelling and thinning as they go.
## `size`: a puff's width at the start (a thread of incense smoke is thin).
func smoke(parent: Node3D, at: Vector3, color: String = "8d877c", count: int = 6, size: float = 0.3) -> void:
	if not _hazes.has(color):
		var haze := StandardMaterial3D.new()
		haze.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		haze.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		haze.albedo_color = Color(color,0.42)
		_hazes[color] = haze
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE*size
	for i: int in count:
		var puff := MeshInstance3D.new()
		puff.mesh = cube
		puff.material_override = _hazes[color]
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(puff)
		var entry := {"node":puff,"base":at,"phase":float(i)/count,"rise":3.2 if size>=0.2 else 1.4}
		_puffs.append(entry)
		# A frozen view (the atlas) can see a stall before the camera ever
		# reaches it. Start its steam over the trays, not at the map origin.
		_pose_puff(entry)

func _pose_puff(puff: Dictionary) -> void:
	var node: MeshInstance3D = puff["node"]
	var life: float = fposmod(clock*0.28+float(puff["phase"]),1.0)
	node.position = puff["base"]+Vector3(sin(life*4.0+float(puff["phase"])*6.0)*0.15+life*0.6,life*float(puff["rise"]),life*0.25)+Vector3(wind_heading.x,0,wind_heading.y)*wind_blow*life*2.4
	node.scale = Vector3.ONE*(0.5+life*2.2)*(1.0-smoothstep(0.75,1.0,life))

## A thing that turns about its upright (the 云台's whirlwind and the sword in it): `speed` radians
## a second, from where it was put.
func spin(node: Node3D, speed: float) -> void:
	_spinning.append({"node":node,"speed":speed,"turn":node.rotation.y})

## Something seen only for a moment now and then (lake.c: 忽的见白光一闪): `node` shows for the
## first `duty` of every `every` seconds.
func blink(node: Node3D, every: float, duty: float, phase: float = 0.0) -> void:
	_blinks.append({"node":node,"every":every,"duty":duty,"phase":phase})

## Flame tongues that jump in height (the light's own flicker is the lamp's `flicker` meta).
func flame(node: Node3D) -> void:
	_flames.append(node)

## A strip of cloth (a flag's) that stirs about its pole end. A guided
## strip hangs out along its parent's +x, blown to either side by the wind.
func flutter(node: Node3D, phase: float, guided: bool = false) -> void:
	node.set_meta("swinging", true)
	_flags.append({"node":node,"phase":phase,"guided":guided})

## DECISIONS「氛围动画」: while lamps cast shadows a stirring cloth would have the lamps near it
## draw their shadows again every frame it moves. So then the cloth casts none, and a still copy
## of it, hung as the cloth hangs at rest, casts its shadow instead; without lamp shadows (out of
## doors by day) the cloth casts its own as before.
func _shadow_flag(flag: Dictionary, still: bool) -> bool:
	var cloth: Node3D = flag["node"]
	if not flag.has("twin"):
		if not still:
			return true
		if not cloth.is_inside_tree() or not cloth.get_parent() is Node3D:
			return false
		var twin := Node3D.new()
		twin.transform = Transform3D(Basis.IDENTITY if flag["guided"] else Basis.from_euler(FLAG_REST),cloth.position)
		var parts: Array = []
		for part: Node in cloth.find_children("*","GeometryInstance3D",true,false):
			var shape := part as GeometryInstance3D
			if shape.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
				continue
			parts.append([shape,shape.cast_shadow,shape.visible])
			if shape is Label3D:
				continue
			var copy := shape.duplicate(0) as GeometryInstance3D
			for inner: Node in copy.get_children():
				copy.remove_child(inner)
				inner.free()
			copy.transform = cloth.global_transform.affine_inverse()*shape.global_transform
			copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			twin.add_child(copy)
		cloth.get_parent().add_child(twin)
		flag["twin"] = twin
		flag["parts"] = parts
	(flag["twin"] as Node3D).visible = still
	for entry: Array in flag["parts"]:
		var part := entry[0] as GeometryInstance3D
		if entry[1] == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			# Occlusion gives the cloth a separate caster. OFF would turn it
			# into a second visible surface over the cutaway.
			part.visible = not still and entry[2]
		else:
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if still else entry[1]
	return true

## A drop falling from `height` onto the floor at a (local) point, every few seconds:
## water by default, or grit (`color`) trickling from loose rock.
func drip(parent: Node3D, at: Vector3, height: float, color: String = "", pool: ShaderMaterial = null) -> void:
	if not _liquids.has(color):
		var liquid := StandardMaterial3D.new()
		liquid.albedo_color = Color("9fc3cc") if color.is_empty() else Color(color)
		liquid.roughness = 0.05 if color.is_empty() else 1.0
		liquid.metallic = 0.4 if color.is_empty() else 0.0
		if color.is_empty():
			liquid.emission_enabled = true
			liquid.emission = Color("6f98a3")
			liquid.emission_energy_multiplier = 0.4
		_liquids[color] = liquid
	var material: StandardMaterial3D = _liquids[color]
	var drop := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.06,0.12,0.06)
	drop.mesh = mesh
	drop.material_override = material
	parent.add_child(drop)
	if pool != null:
		var phase := fposmod(parent.position.x*0.37+parent.position.z*0.71,1.0)
		var flight := sqrt(2.0*maxf(0.01,height)/9.8)
		_drops.append({"drop":drop,"pool":pool,"at":at,"height":height,"phase":phase,
			"flight":flight,"period":flight+1.52+phase*1.05})
		return
	var ring := MeshInstance3D.new()
	var flat := BoxMesh.new()
	flat.size = Vector3(0.3,0.01,0.3)
	ring.mesh = flat
	ring.material_override = material
	parent.add_child(ring)
	_drops.append({"drop":drop,"ring":ring,"at":at,"height":height,"phase":fposmod(at.x*0.37+at.z*0.71,1.0)})

## What the camera sees this frame, in local units (`_watching`).
func _watch() -> void:
	_watching = false
	if camera == null or not camera.is_inside_tree() or not is_inside_tree() or camera.projection != Camera3D.PROJECTION_ORTHOGONAL:
		return
	var screen: Vector2 = camera.get_viewport().get_visible_rect().size
	var to_local: Transform3D = global_transform.affine_inverse()
	var turn: Basis = to_local.basis*camera.global_basis
	_sight_right = turn.x.normalized()
	_sight_up = turn.y.normalized()
	_sight_origin = to_local*camera.project_ray_origin(screen/2.0)
	var corner: Vector3 = to_local*camera.project_ray_origin(Vector2.ZERO)-_sight_origin
	_sight_half = Vector2(absf(corner.dot(_sight_right)), absf(corner.dot(_sight_up)))+Vector2.ONE*SEEN_MARGIN
	_watching = true

## Whether a (local) point, or anything within `reach` units of it, is on screen.
func _seen(at: Vector3, reach: float = 0.0) -> bool:
	var off: Vector3 = at-_sight_origin
	return absf(off.dot(_sight_right)) <= _sight_half.x+reach and absf(off.dot(_sight_up)) <= _sight_half.y+reach

## Where a thing that stays put while it stirs stands (local), from its rest place in its parent.
func _anchor(node: Node3D, rest: Vector3) -> Vector3:
	return to_local(node.get_parent().to_global(rest)) if node.get_parent() is Node3D else rest

## Whether an entry's thing is within `reach` of the camera's sight; its place is worked out once,
## when it first can be (in the tree; till then it counts as seen).
func _in_sight(entry: Dictionary, node: Node3D, rest: Vector3, reach: float = 0.0) -> bool:
	if not _watching:
		return true
	var anchor: Variant = entry.get("anchor")
	if anchor == null:
		if not node.is_inside_tree():
			return true
		anchor = _anchor(node, rest)
		entry["anchor"] = anchor
	return _seen(anchor, reach)

## Whether any of a swarm's rect (local units, its things up to its `top`) is in the camera's sight.
func _rect_in_sight(entry: Dictionary) -> bool:
	if not _watching:
		return true
	var w: float = float(entry["w"])
	var d: float = float(entry["d"])
	var top: float = float(entry["top"])
	var middle := Vector3(float(entry["x0"])+w/2.0, top/2.0, float(entry["z0"])+d/2.0)
	return _seen(middle, Vector3(w, top, d).length()/2.0)

## `_near` worked out again when the sight has moved, turned or widened past what it allowed for,
## or there are more things than then.
func _refresh_near() -> void:
	if _flame_entries.size() != _flames.size():
		_flame_entries.clear()
		for node: Node3D in _flames:
			_flame_entries.append({"node": node})
	var count: int = 0
	for kind: String in _STAYING:
		count += (get(kind) as Array).size()
	if count == _near_count and _watching == _near_watching and (not _watching or (
			_sight_origin.distance_to(_near_origin) <= SEEN_SLACK/2.0 and _sight_right.dot(_near_right) > 0.99995
			and _sight_up.dot(_near_up) > 0.99995 and _sight_half.x <= _near_half.x and _sight_half.y <= _near_half.y)):
		return
	_near_count = count
	_near_watching = _watching
	_near_origin = _sight_origin
	_near_right = _sight_right
	_near_up = _sight_up
	_near_half = _sight_half
	for kind: String in _STAYING:
		var spec: Array = _STAYING[kind]
		var near: Array = []
		for entry: Dictionary in get(kind):
			var node: Node3D = entry[spec[0]]
			if not node.is_inside_tree():
				# Placed later: counted as seen till then, and looked at again.
				_near_count = -1
			if _in_sight(entry, node, node.position if String(spec[1]).is_empty() else entry[spec[1]], SEEN_SLACK):
				near.append(entry)
		_near[kind] = near

## Where a mote is now (its swarm's MultiMesh holds it there).
func _mote_place(mote: Dictionary) -> Vector3:
	var u: float = mote["u"]
	var v: float = mote["v"]
	if not mote["follows"]:
		var travel: float = clock*float(mote["speed"])
		var wind: Vector2 = mote["wind"]
		u = fposmod(u+travel*wind.x,1.0)
		v = fposmod(v+travel*wind.y,1.0)
	var at := Vector3(float(mote["x0"])+u*float(mote["w"]),float(mote["h"])+sin(clock*1.3+float(mote["u"])*9.0)*0.15,float(mote["z0"])+v*float(mote["d"]))
	var flit: float = mote["flit"]
	if flit > 0.0:
		# A moth: quick darts about its lamp, never far from it.
		var t: float = clock*4.5+float(mote["v"])*20.0
		at += Vector3(sin(t*1.9)*0.22,sin(t*3.1)*0.12,cos(t*2.3)*0.22)*flit
	return at

## A falling needle (or a rising spark) now: where it is and how it is turned.
func _needle_pose(needle: Dictionary) -> Transform3D:
	var life: float = fposmod(clock*float(needle["rate"])+float(needle["t"]),1.0)
	var wind: Vector2 = needle["wind"]
	var u: float = fposmod(float(needle["u"])+life*wind.x*0.08,1.0)
	var v: float = fposmod(float(needle["v"])+life*wind.y*0.08,1.0)
	var at := Vector3(float(needle["x0"])+u*float(needle["w"])+sin(clock*1.7+float(needle["t"])*9.0)*0.2,float(needle["height"])*(life if needle["up"] else 1.0-life),float(needle["z0"])+v*float(needle["d"]))
	var turn := Basis.from_euler(Vector3(sin(clock*2.1+float(needle["u"])*7.0)*0.6,clock*1.3+float(needle["v"])*6.0,0))
	if needle.has("ember"):
		# Catch at the coals, cool on the way up, vanish before the path wraps.
		var heat := smoothstep(0.0, 0.18, life) * (1.0 - smoothstep(0.52, 1.0, life))
		turn = turn.scaled(Vector3.ONE * maxf(0.001, heat))
	return Transform3D(turn,at)

## A firefly now: where it is, and its glow as its size.
func _fly_pose(fly: Dictionary) -> Transform3D:
	var t: float = clock*0.25+float(fly["phase"])
	var at := Vector3(float(fly["x0"])+fposmod(float(fly["u"])+sin(t)*0.08+sin(t*2.3)*0.03,1.0)*float(fly["w"]),float(fly["h"])+sin(t*3.1)*0.35,float(fly["z0"])+fposmod(float(fly["v"])+cos(t*0.8)*0.08,1.0)*float(fly["d"]))
	var glow: float = 0.4+0.6*maxf(0.0,sin(clock*2.7+float(fly["phase"])*3.0))
	return Transform3D(Basis.from_scale(Vector3.ONE*glow),at)

## Wet highlights follow the same moving lamp as the ground. At low
## quality the facets still catch light without tracing a reflected ray.
func light_liquids(lamp: OmniLight3D) -> void:
	if liquid_surfaces.is_empty():
		return
	var light := Color.BLACK
	if lamp != null and lamp.visible:
		light = lamp.light_color.srgb_to_linear()*lamp.light_energy
	var mirror := GraphicsQuality.level != GraphicsQuality.Value.LOW and GraphicsQuality.wet_reflections()
	for surface: ShaderMaterial in liquid_surfaces:
		surface.set_shader_parameter("lamp",Vector3(light.r,light.g,light.b))
		surface.set_shader_parameter("mirror",mirror)
		surface.set_shader_parameter("walker",observer/VoxelMapGeometry.UNIT)


func advance(delta: float, dawn: float = 0.0, rain: float = 0.0) -> void:
	clock += delta
	for crow: Crow in crows:
		crow.advance(delta, VoxelMapGeometry.point(observer))
	for bush: Tumbleweed in _tumbleweeds:
		bush.advance(delta,guiding_wind)
	if observer.is_finite():
		for material: ShaderMaterial in walker_materials:
			material.set_shader_parameter("walker",observer/VoxelMapGeometry.UNIT)
	if not _veils.is_empty():
		# Integrate speed, so that a turn of the wind does not jump the mist.
		_travel += wind_heading * (0.19 + wind_blow) * delta
		for sheet: ShaderMaterial in _veils:
			sheet.set_shader_parameter("travel", _travel)
			sheet.set_shader_parameter("clock", clock)
			sheet.set_shader_parameter("air", Vector4(night, dawn, rain, wind_blow))
	_watch()
	_refresh_near()
	if _chaff != null:
		var meadow := get_parent() as VoxelMapGeometry
		_chaff.advance(delta,meadow.foliage.clock,guiding_wind,wind_blow,rain,meadow.leaf_fall.lands)
	for animal: Forager in _foragers:
		if not _watching or _seen(animal.centre, animal.reach):
			animal.advance(delta, clock, observer / VoxelMapGeometry.UNIT, wind_heading * wind_blow, night)
	for bird: Dictionary in _birds:
		var t: float = clock*float(bird["speed"])+float(bird["phase"])
		var node: Node3D = bird["node"]
		var radius: float = bird["radius"]
		node.position = bird["centre"]+Vector3(cos(t)*radius,sin(t*0.7)*0.4,sin(t)*radius)
		node.rotation.y = -t
		var flap: float = sin(clock*float(bird["beat"])+float(bird["phase"]))*0.55 if fposmod(t,6.0)<2.2 else 0.12
		(bird["wings"][0] as Node3D).rotation.z = flap
		(bird["wings"][1] as Node3D).rotation.z = -flap
	var daylight: bool = night < 0.5
	if not _gulls.is_empty():
		var geometry := get_parent() as VoxelMapGeometry
		for gull: Gull in _gulls:
			gull.visible = daylight
			if daylight and (not _watching or _seen(gull.centre, gull.reach)):
				gull.advance(clock, wind_blow, geometry.water if geometry != null else null)
	# Whether the swarm of the thing at hand is in sight (a swarm's things come one after another).
	var swarm: MultiMesh = null
	var swarm_seen: bool = true
	for mote: Dictionary in _motes:
		if mote["day"]:
			(mote["holder"] as Node3D).visible = daylight
			if not daylight:
				continue
		if mote["follows"]:
			# Along the guiding wind: carried a little each frame (the wind turns, the motes do not jump).
			var push: Vector2 = guiding_wind*float(mote["speed"])*delta*(mote["wind"] as Vector2).length()*6.0
			mote["u"] = fposmod(float(mote["u"])+push.x,1.0)
			mote["v"] = fposmod(float(mote["v"])+push.y,1.0)
		if mote["multi"] != swarm:
			swarm = mote["multi"]
			swarm_seen = _rect_in_sight(mote)
		if not swarm_seen:
			continue
		(mote["multi"] as MultiMesh).set_instance_transform(int(mote["index"]),Transform3D(Basis.IDENTITY,_mote_place(mote)))
	for beam: Dictionary in _sunbeams:
		var node: GeometryInstance3D = beam["node"]
		node.visible = daylight
		var light := clampf(1.0-night*2.0,0.0,1.0)
		if beam.get("rainbow",false):
			# The sun catches the spray in gusts. The arch fades under heavy cloud.
			var mist_light := 0.81+0.14*sin(clock*0.78)+0.09*sin(clock*1.37+wind_blow)
			light *= mist_light*(1.0-smoothstep(0.1,0.9,rain))
		(beam["material"] as StandardMaterial3D).albedo_color.a = float(beam["alpha"])*light
	for puff: Dictionary in _near["_puffs"]:
		_pose_puff(puff)
	if lamp_shadows != _flags_still_shadow or _flags.size() != _flags_shadowed:
		_flags_still_shadow = lamp_shadows
		_flags_shadowed = _flags.size()
		for flag: Dictionary in _flags:
			if not _shadow_flag(flag,lamp_shadows):
				# Not hung yet: tried again next frame.
				_flags_shadowed = -1
	for flag: Dictionary in _near["_flags"]:
		var cloth: Node3D = flag["node"]
		var t: float = clock*3.2+float(flag["phase"])
		if flag["guided"]:
			var pole := cloth.get_parent_node_3d()
			var side := Vector3.BACK
			if pole != null:
				side = (pole.global_basis if pole.is_inside_tree() else pole.basis).z.normalized()
			var crosswind := Vector2(side.x,side.z).dot(guiding_wind)
			var flap := guiding_wind.length()*(0.4 + 0.6*wind_blow)
			cloth.rotation = Vector3(0.13*sin(t*1.7)*flap, -0.69*crosswind+0.14*sin(t)*flap, 0.09*sin(t*2.3)*flap)
			continue
		cloth.rotation = Vector3(sin(t*1.7)*0.12*(1.0+wind_blow),sin(t)*0.45*(1.0+0.6*wind_blow)+FLAG_REST.y,sin(t*2.3)*0.08*(1.0+wind_blow))
	for flame: Dictionary in _near["_flame_entries"]:
		var node: Node3D = flame["node"]
		node.scale.y = 0.75+0.35*absf(sin(clock*11.0+node.position.x*7.0))+0.15*sin(clock*23.0)
	for needle: Dictionary in _falling:
		if needle["multi"] != swarm:
			swarm = needle["multi"]
			swarm_seen = _rect_in_sight(needle)
		if not swarm_seen:
			continue
		(needle["multi"] as MultiMesh).set_instance_transform(int(needle["index"]),_needle_pose(needle))
	var dark: float = clampf((night-0.35)/0.5,0.0,1.0)
	if _glow != null:
		_glow.albedo_color.a = dark
	if not _halos.is_empty():
		for halo: SwarmHalo in _halos:
			if _halo_quality != GraphicsQuality.revision:
				halo.set_detail(GraphicsQuality.level != GraphicsQuality.Value.LOW)
			if halo.nocturnal and not is_equal_approx(halo.soft.albedo_color.a, dark):
				halo.soft.albedo_color.a = dark
		_halo_quality = GraphicsQuality.revision
	for fly: Dictionary in _fireflies:
		var node: MultiMeshInstance3D = fly["node"]
		node.visible = dark > 0.01
		if not node.visible:
			continue
		if fly["multi"] != swarm:
			swarm = fly["multi"]
			swarm_seen = _rect_in_sight(fly)
		if not swarm_seen:
			continue
		(fly["multi"] as MultiMesh).set_instance_transform(int(fly["index"]),_fly_pose(fly))
	for spray: Dictionary in _near["_sprays"]:
		var node: MeshInstance3D = spray["node"]
		var life: float = fposmod(clock*0.35+float(spray["phase"]),1.0)
		var a: float = float(spray["angle"])+life*0.6
		node.position = spray["base"]+Vector3(cos(a)*float(spray["radius"])*(0.3+life*0.9),0.2+life*2.2,sin(a)*float(spray["radius"])*(0.3+life*0.9)*0.6)
		node.scale = Vector3.ONE*(0.5+life*1.6)*(1.0-smoothstep(0.6,1.0,life))
	for bubble: Dictionary in _near["_bubbles"]:
		var node: MeshInstance3D = bubble["node"]
		var life: float = fposmod(clock*0.45+float(bubble["phase"]),1.0)
		node.visible = life < 0.8
		node.position = bubble["base"]+Vector3(sin(life*12.0)*0.03,-0.35+life*0.42,0)
		node.scale = Vector3.ONE*(0.5+life*0.8)
	for boat: Dictionary in _near["_floating"]:
		var node: Node3D = boat["node"]
		var t: float = clock*1.4+float(boat["phase"])
		node.position = boat["base"]+Vector3(0,sin(t)*float(boat["height"]),0)
		var turn: Vector3 = boat["turn"]
		node.rotation = turn+Vector3(sin(t*0.7+0.6)*float(boat["roll"])*0.4,0,sin(t*0.83)*float(boat["roll"]))
	for turning: Dictionary in _spinning:
		(turning["node"] as Node3D).rotation.y = float(turning["turn"])+clock*float(turning["speed"])
	for mist: Dictionary in _drifting:
		var t: float = clock*0.06+float(mist["phase"])
		if float(mist["submerge"]) > 0.0:
			# Set the course by the air on arrival. Later gusts should turn
			# the vapour without swinging the whole mountain chain after it.
			if not mist.has("course") and wind_heading.length_squared() > 0.01:
				mist["course"] = wind_heading.normalized()
			var course: Vector2 = mist.get("course",VoxelWind.PREVAILING)
			var progress: float = fposmod(t/TAU+0.5,1.0)*2.0-1.0
			var distance: float = progress*float(mist["reach"])
			var sink: float = smoothstep(0.64,0.96,absf(progress))*float(mist["submerge"])
			(mist["node"] as Node3D).position = mist["base"]+Vector3(course.x*distance,-sink,course.y*distance)
			continue
		(mist["node"] as Node3D).position = mist["base"]+Vector3(sin(t)*float(mist["reach"]),sin(t*0.7)*float(mist["heave"]),sin(t*0.53+1.1)*float(mist["reach"])*0.5)
	for storm: Dictionary in _bolts:
		var cycle: float = clock/float(storm["every"])+float(storm["phase"])
		var strike: int = floori(cycle)
		var t: float = (cycle-strike)*float(storm["every"])
		# Two flashes a tenth of a second apart, then dark till the next.
		var lit: bool = t < 0.09 or t > 0.17 and t < 0.24
		var bolt: Node3D = storm["bolt"]
		var flash: OmniLight3D = storm["flash"]
		if strike != int(storm["strike"]):
			storm["strike"] = strike
			var spot := Vector3(float(storm["x0"])+fposmod(sin(strike*12.9898)*43758.5,1.0)*float(storm["w"]),0,float(storm["z0"])+fposmod(sin(strike*78.233)*24634.6,1.0)*float(storm["d"]))
			bolt.position = spot
			bolt.rotation.y = strike*1.3
			flash.position = spot+Vector3(0,float(storm["top"])*0.6,0)
		bolt.visible = lit
		flash.visible = lit
		flash.light_energy = float(storm["energy"]) if lit else 0.0
	for fish: Dictionary in _fish:
		# A long slow there and back: the turn at each end is the triangle wave's corner.
		var along: float = pingpong(clock*float(fish["rate"])+float(fish["u"]),1.0)
		var node: Node3D = fish["node"]
		node.position = Vector3(float(fish["x0"])+along*float(fish["w"]),float(fish["h"])+sin(clock*0.7+float(fish["phase"]))*0.2,float(fish["z0"])+float(fish["v"])*float(fish["d"])+sin(clock*0.4+float(fish["phase"]))*0.5)
		var heading: float = 1.0 if fposmod(clock*float(fish["rate"])+float(fish["u"]),2.0) < 1.0 else -1.0
		node.rotation.y = heading*PI/2.0
		(fish["tail"] as Node3D).rotation.y = sin(clock*8.0+float(fish["phase"]))*0.5
	for koi: Koi in _koi:
		if not _watching or _seen(koi.centre, koi.reach):
			koi.advance(clock, delta, observer / VoxelMapGeometry.UNIT, night)
	for fish: Dictionary in _swimmers:
		var centre: Vector3 = fish["centre"]
		if _watching and not _seen(centre, float(fish["reach"])):
			continue
		var rate: float = float(fish["rate"])
		var phase: float = float(fish["phase"])
		# Never stopping, never turning back: the speed only swells and ebbs.
		var a: float = phase+rate*clock+signf(rate)*0.35*minf(1.0,absf(rate)/0.16)*sin(clock*0.41+phase*1.7)
		var radii: Vector2 = fish["radii"]
		var node: Node3D = fish["node"]
		node.position = centre+Vector3(cos(a)*radii.x, sin(clock*0.9+phase)*0.025, sin(a)*radii.y)
		var heading := Vector2(-sin(a)*radii.x, cos(a)*radii.y)*signf(rate)
		node.rotation.y = atan2(heading.x, heading.y)
		(fish["tail"] as Node3D).rotation.y = sin(clock*(6.0+absf(rate)*8.0)+phase)*0.45
	for entry: Dictionary in _blinks:
		var cycle: float = fposmod(clock+float(entry["phase"]),float(entry["every"]))
		(entry["node"] as Node3D).visible = cycle < float(entry["duty"])
	for hanging: Dictionary in _near["_swaying"]:
		var node: Node3D = hanging["node"]
		var t: float = clock*1.1+float(hanging["phase"])
		var turn := Vector3(sin(t)*float(hanging["amount"]),0,sin(t*0.73+1.3)*float(hanging["amount"])*0.7)*(1.0+1.5*wind_blow)
		var shown: Variant = hanging.get("shown")
		if shown != null and absf(turn.x-(shown as Vector3).x) < SWAY_STEP and absf(turn.z-(shown as Vector3).z) < SWAY_STEP:
			continue
		hanging["shown"] = turn
		node.rotation = turn
	for entry: Dictionary in _near["_drops"]:
		var drop: MeshInstance3D = entry["drop"]
		if entry.has("pool"):
			var flight: float = entry["flight"]
			var period: float = entry["period"]
			var age := fposmod(clock+float(entry["phase"])*period,period)
			drop.visible = age<flight
			drop.position = entry["at"]+Vector3.UP*maxf(0.0,float(entry["height"])-4.9*age*age)
			(entry["pool"] as ShaderMaterial).set_shader_parameter("impact",fposmod(age-flight,period))
			continue
		var ring: MeshInstance3D = entry["ring"]
		var cycle: float = fposmod(clock/2.6+float(entry["phase"]),1.0)
		var fall: float = clampf(cycle/0.35,0.0,1.0)
		drop.visible = cycle<0.35
		drop.position = entry["at"]+Vector3(0,float(entry["height"])*(1.0-fall*fall),0)
		ring.visible = cycle>=0.35 and cycle<0.7
		var spread: float = (cycle-0.35)/0.35
		ring.position = entry["at"]+Vector3(0,0.02,0)
		ring.scale = Vector3(0.4+spread*2.0,1,0.4+spread*2.0)
