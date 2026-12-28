extends RefCounted

## The wilds: mountain passes and caves (美术规划 groups C and F). Rocks, bones and dry
## stream beds, a bandit camp's fire, flag, stakes and plunder, the stone beam over a
## canyon, cave mouths, dripstone, slime and pools; the cloud sea below a peak and far
## peaks across the valleys. Sizes and colours come from the data;
## what stands on walkable ground is a blocked box in the map layout.
const Relief = preload("res://presentation/voxel/props/voxel_ice_relief.gd")
const Prisms = preload("res://presentation/voxel/props/voxel_prisms.gd")
const Excavation = preload("res://presentation/voxel/props/voxel_excavation.gd")
const ChainAnchor = preload("res://presentation/voxel/props/voxel_chain_anchor.gd")
const GateHoist = preload("res://presentation/voxel/props/voxel_gate_hoist.gd")
const GroundSquirrels = preload("res://presentation/voxel/props/voxel_ground_squirrels.gd")
const BeddedRock = preload("res://presentation/voxel/props/voxel_bedded_rock.gd")
const SlidingStone = preload("res://presentation/voxel/props/voxel_sliding_stone.gd")
const Karst = preload("res://presentation/voxel/props/voxel_karst.gd")
const Flowstone = preload("res://presentation/voxel/props/voxel_flowstone.gd")
const Vault = preload("res://presentation/voxel/props/voxel_ice_vault.gd")
const Masonry = preload("res://presentation/voxel/props/voxel_vault_masonry.gd")
const Remnants = preload("res://presentation/voxel/props/voxel_remnants.gd")
const FieldMouse = preload("res://presentation/voxel/props/voxel_field_mouse.gd")
const Traces = preload("res://presentation/voxel/props/voxel_traces.gd")
const Seep = preload("res://presentation/voxel/props/voxel_seep.gd")
const Algae = preload("res://presentation/voxel/props/voxel_algae.gd")
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const Relics = preload("res://presentation/voxel/props/voxel_exposed_relics.gd")
const ColdCamp = preload("res://presentation/voxel/props/voxel_cold_camp.gd")
const FlutedRock = preload("res://presentation/voxel/props/voxel_fluted_rock.gd")
const PolishedSeam = preload("res://presentation/voxel/props/voxel_polished_seam.gd")
const CeremonialStone = preload("res://presentation/voxel/props/voxel_ceremonial_stone.gd")
const RockCleft = preload("res://presentation/voxel/props/voxel_rock_cleft.gd")
var s: Shapes
var root: Node3D
var rng: RandomNumberGenerator
var ambience: VoxelAmbience
var bank_shine: float = 1.0
var data: Dictionary
var sliders: Array[SlidingStone] = []
var _eyes: Dictionary[String, Vector3] = {}

func draw(shapes: Shapes, parent: Node3D, look: Dictionary, w: float, d: float) -> bool:
	s = shapes
	root = parent
	data = look
	match String(look["kind"]):
		"boulder": _boulder(w,d)
		"frozen_scout": ColdCamp.scout(s,root,data)
		"cold_stove": ColdCamp.stove(s,root,data)
		"polished_seam": PolishedSeam.build(s,root,ambience,w,d,data)
		"rock_pile": _rock_pile(w,d)
		"leaf_drift": Relics.litter(s,root,w,d,data["colors"])
		"standing_rock": _standing_rock(w,d)
		"crag": _crag(w,d)
		"bones": _bones(w,d)
		"dead_log": _dead_log(w,d)
		"dirt_bank": _dirt_bank(w,d)
		"cairn": _cairn(w,d)
		"bush": _bush(w,d)
		"trail": _trail()
		"dry_stream": _dry_stream()
		"stone_beam": _stone_beam(w,d)
		"crack": _crack(w)
		"bronze_inlay": preload("res://presentation/voxel/props/voxel_mineral_arch.gd").inlay(s, root, w, d, data["colors"])
		"cave_mouth": _cave_mouth(w,d)
		"campfire": _campfire(w,d)
		"banner": _banner()
		"perching_crow":
			if ambience != null:
				ambience.crows.append(VoxelAmbience.Crow.new(s,root,data))
		"tied_cord": _tied_cord()
		"barricade": _barricade(w,d)
		"lean_to": _lean_to(w,d)
		"wine_jars": _wine_jars(w,d)
		"loot_crates": _loot_crates(w,d)
		"bedroll": _bedroll(w,d)
		"lost_pack": _lost_pack()
		"fallen_body": _fallen_body()
		"cloud_sea": _cloud_sea(w,d)
		"far_peak": _far_peak(w,d)
		"whirl": _whirl(w,d)
		"stuck_swords": _stuck_swords(w,d)
		"stalagmites": _stalagmites(w,d)
		"overhang": _overhang(w,d)
		"slime": _slime(w,d)
		"pool": _pool(w,d)
		"drain_course": Masonry.new(s,root,data).drain(w,d)
		"drip": _drip()
		"vault_drip":
			var drops := Seep.new()
			root.add_child(drops)
			drops.build(s, data, w, d)
		"brick_arch": Masonry.new(s,root,data).arch(w,d)
		"vault_haunch": Masonry.new(s,root,data).haunch(w,d)
		"well_rungs": Masonry.new(s,root,data).rungs(w,d)
		"stone_hatch": Masonry.new(s,root,data).hatch(w,d)
		"candle_ends": Masonry.new(s,root,data).tapers(ambience)
		"broken_bucket": Remnants.bucket(s,root,data,w,d)
		"fallen_bricks":
			Remnants.bricks(s,root,data,w,d)
			if data.has("mouse") and ambience != null:
				var mouse := FieldMouse.new()
				root.add_child(mouse)
				mouse.build(s, ambience, data["mouse"])
		"torn_cord": Traces.cord(s,root,data,w,d)
		"mud_print": Traces.footprint(s,root,data,w,d)
		"light_shaft": _light_shaft(w,d)
		"cart_wheel": _cart_wheel()
		"rough_steps": _rough_steps(w,d)
		"torch": _torch()
		"glow": _glow()
		"bone_gate": _bone_gate(w,d)
		"sandbags": _sandbags(w,d)
		"stakes": _stakes(w,d)
		"skull_pit": _skull_pit(w,d)
		"carved_wall": _carved_wall(w)
		"vent": _vent(w,d)
		"flames": _flames(w,d)
		"burnt_roof": _burnt_roof(w,d)
		"quarry_face": _quarry_face(w,d)
		"bagua": _bagua()
		"candlestick": _candlestick()
		"brazier": _brazier(w)
		"vase_hollow": _vase_hollow(w,d)
		"iron_gate": _iron_gate(w,d)
		"gate_pier": _gate_pier(w,d)
		"winch": _winch(w,d)
		"iron_chain": _iron_chain(w,d)
		"iron_palisade": _iron_palisade(w,d)
		"tent_pole": _tent_pole(w,d)
		"mirror": _mirror(w,d)
		"mound": _mound(w,d)
		"tiger_head": _tiger_head(w,d)
		"yurt": _yurt(w,d)
		"dig_pit": _dig_pit(w,d)
		"ice_pillar": _ice_pillar(w,d)
		"ice_script": _ice_script(w)
		"thin_ice": _thin_ice(w,d)
		"black_ice": _black_ice(w,d)
		"ice_stair": _ice_stair(w,d)
		"ice_dome": _ice_dome(w,d)
		"glow_algae": _glow_algae(w,d)
		"sky_pillar": CeremonialStone.new(s,root,data).pillar(minf(w,d))
		"flag_seat": CeremonialStone.new(s,root,data).standard(minf(w,d),ambience)
		_:
			return false
	return true

const ICE: Array = ["e6f2f8","d4e8f2","f2fafd","c0dcea"]

## 玄冰 (lakebottom1.c: 冰的色泽纯正洁白): a column of ice, narrower upward, its stacked shards a
## little askew, the cold blue in its shaded faces; frost at its foot. `light` gives it a lamp of
## its own (`glow`, `range`, `energy`: 璃虹's light in her pillar, 第八章 A); `clear` true makes its
## shards seen through (haze), the figure inside it showing.
func _ice_pillar(w: float, d: float) -> void:
	var tall: float = float(data.get("height",3.4))
	if data.get("faceted",false):
		if data.get("clear",false):
			Relief.pillar(s, root, w, d, tall, _colors("colors", ICE))
		else:
			Prisms.new(s,root,data).pillar(w,d)
	else:
		var colors: Array = _colors("colors",ICE)
		var finish: String = ":haze" if data.get("clear",false) else ":gloss"
		var y: float = 0.0
		var course: int = 0
		while y < tall:
			var t: float = y/tall
			var h: float = rng.randf_range(0.5,0.9)
			var span: float = lerpf(1.0,0.45,t)
			s.shard(root,Vector3(rng.randf_range(-0.05,0.05),y+h/2,rng.randf_range(-0.05,0.05)),Vector3(w*span,h,d*span),_pick(colors)+finish,course,rng.randf()*TAU)
			y += h*0.86
			course += 1
		for i: int in 5:
			var a: float = i*TAU/5.0
			s.shard(root,Vector3(cos(a)*w*0.55,0.06,sin(a)*d*0.55),Vector3(0.3,0.12,0.26),_pick(colors),i,a)
	if data.get("light",false):
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(0,tall*0.55,0)
		lamp.light_color = Color(String(data.get("glow","fff4dc")))
		lamp.omni_range = float(data.get("range",9.0))
		lamp.set_meta("day_energy",float(data.get("energy",1.6)))
		lamp.set_meta("night_energy",float(data.get("energy",1.6)))
		root.add_child(lamp)

## 入口处又迅速地结了一层薄冰 (lakebottom1.c): the way in frozen over, a thin sheet across the mouth
## seen through, cracks of white in it.
func _thin_ice(w: float, d: float) -> void:
	if data.get("faceted",false):
		Prisms.new(s,root,data).curtain(w,d)
		return
	var tall: float = float(data.get("height",2.8))
	s.box(root,Vector3(0,tall/2,0),Vector3(w,tall,0.08),"b8e4f4:haze")
	for i: int in 6:
		s.tilted_box(root,Vector3(rng.randf_range(-0.4,0.4)*w,rng.randf_range(0.3,0.9)*tall,0.05),Vector3(rng.randf_range(0.4,0.9),0.02,0.02),"f0fafe",Vector3(0,0,rng.randf()*TAU))

## 湖面平得像一块铁 (终章 A; DECISIONS「终章 A」): the lake gone under a sheet of black ice the
## night the seal gives way — plates of it lying a little askew on the water, white cracks across
## them, and (`light`) a faint cold glow from under, the lamp at the bottom of the lake.
func _black_ice(w: float, d: float) -> void:
	var colors: Array = _colors("colors",["1c242e","232c38","182028","2a3440"])
	for i: int in int(data.get("count",10)):
		var at := Vector3(rng.randf_range(-0.38,0.38)*w,0.04,rng.randf_range(-0.38,0.38)*d)
		var size := Vector3(rng.randf_range(0.28,0.5)*w,0.06,rng.randf_range(0.28,0.5)*d)
		s.shard(root,at,size,_pick(colors)+":gloss",i,rng.randf()*TAU)
	for i: int in int(data.get("cracks",16)):
		var at := Vector3(rng.randf_range(-0.44,0.44)*w,0.085,rng.randf_range(-0.44,0.44)*d)
		s.tilted_box(root,at,Vector3(rng.randf_range(0.5,1.6),0.015,0.035),"c8dce8",Vector3(0,rng.randf()*TAU,0))
	if data.get("light",false):
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(0,-0.4,0)
		lamp.light_color = Color(String(data.get("glow","b8e0f0")))
		lamp.omni_range = float(data.get("range",6.0))
		lamp.set_meta("day_energy",float(data.get("energy",0.5)))
		lamp.set_meta("night_energy",float(data.get("energy",0.5)))
		root.add_child(lamp)

## 西面有一冰制的阶梯盘旋而上 (lakebottom2.c): steps of ice winding up round a column of ice, each a
## little higher and turned, until they go in at the roof: a thing to look at, the way out is
## beside it (`count` steps, `rise` each, `radius` units).
func _ice_stair(w: float, d: float) -> void:
	if data.get("faceted",false):
		Prisms.new(s,root,data).stair(w,d)
		return
	var steps: int = int(data.get("count",18))
	var rise: float = float(data.get("rise",0.34))
	var radius: float = float(data.get("radius",minf(w,d)*0.5))
	var colors: Array = _colors("colors",ICE)
	var tall: float = steps*rise+0.6
	s.box(root,Vector3(0,tall/2,0),Vector3(0.6,tall,0.6),String(colors[0])+":gloss")
	for i: int in steps:
		var a: float = i*0.7
		var at := Vector3(cos(a)*radius*0.6,0.16+i*rise,sin(a)*radius*0.6)
		s.tilted_box(root,at,Vector3(radius,0.12,0.5),String(colors[i%colors.size()])+":gloss",Vector3(0,-a,0))
		s.tilted_box(root,at+Vector3(cos(a)*radius*0.5,0.24,sin(a)*radius*0.5),Vector3(0.1,0.42,0.1),String(colors[(i+1)%colors.size()]),Vector3(0,-a,0))

## 巨大的穹顶成半透明，能模糊地看到顶外的小鱼游来游去 (lakebottom2.c): the far side of the great vault,
## bands of ice seen through, curving in as they rise, darker lake behind them; only the far side,
## so it hides nobody on the floor (the fish are the map's `ambience`).
func _ice_dome(w: float, d: float) -> void:
	if data.get("vaulted",false):
		Vault.new().draw(s,root,data,w,d,bank_shine)
		return
	var tall: float = float(data.get("height",10.0))
	var colors: Array = _colors("colors",["9fd4ea","b6e2f2","84c4e0"])
	s.box(root,Vector3(0,tall/2,-d/2),Vector3(w,tall,0.4),String(data.get("lake","12263c")))
	var bands: int = 10
	for i: int in bands:
		var t: float = float(i)/(bands-1)
		var y: float = 0.5+t*tall
		var inset: float = t*t*w*0.28
		s.box(root,Vector3(0,y,-d/2+0.6+t*d*0.5),Vector3(w-inset*2,tall/bands*0.8,0.12),_pick(colors)+":haze")
	for i: int in int(data.get("ribs",7)):
		var x: float = -w/2+(i+0.5)*w/int(data.get("ribs",7))
		for k: int in 6:
			var t: float = float(k)/5.0
			s.box(root,Vector3(x*(1.0-t*t*0.56),0.8+t*tall*0.92,-d/2+0.7+t*d*0.5),Vector3(0.22,tall/6,0.2),"dff2fa:haze")

## 在玄冰上面长着发光的藻类植物 (lakebottom1.c): low mats of glowing weed on the ice, the cave's own
## light; `light` gives a patch a soft lamp of its own (`colors` the weed, `range`).
func _glow_algae(w: float, d: float) -> void:
	if data.get("fronds",false):
		Algae.new().draw(root,w,d,data,ambience)
	else:
		var colors: Array = _colors("colors",["7ff0d8:glow","a4f8e6:glow","56dcc8:glow"])
		for i: int in int(data.get("count",9)):
			var at := Vector3(rng.randf_range(-0.45,0.45)*w,float(data.get("lift",0.03)),rng.randf_range(-0.45,0.45)*d)
			s.shard(root,at,Vector3(rng.randf_range(0.2,0.5),rng.randf_range(0.03,0.09),rng.randf_range(0.18,0.42)),_pick(colors),i,rng.randf()*TAU)
	if data.get("light",false):
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(0,0.9,0)
		lamp.light_color = Color(String(data.get("glow","8ff0e0")))
		lamp.omni_range = float(data.get("range",6.0))
		lamp.set_meta("day_energy",float(data.get("energy",1.0)))
		lamp.set_meta("night_energy",float(data.get("energy",1.0)))
		root.add_child(lamp)

## Worn cuts on the lip of the ice. The player reads the inscription by
## inspecting the existing landmark, including any story-dependent wording.
func _ice_script(w: float) -> void:
	if data.has("gold"):
		var saved := s.frame
		var width := w / 4.0
		for i: int in 4:
			var at := Vector3((i - 1.5) * width, 0.044, -0.19)
			s.box(root, at - Vector3.UP * 0.028, Vector3(width - 0.009, 0.038, 0.43), "446982")
			s.frame = saved * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), at)
			Relief.signs(s, root, String(data["gold"]))
			s.frame = saved
		return
	var facet := Node3D.new()
	facet.name = "Incisions"
	root.add_child(facet)
	facet.position = Vector3(0,0.074,-0.39)
	facet.rotation.x = -0.18
	s.shard(facet,Vector3(0,-0.074,0),Vector3(w+0.43,0.172,0.98),"6093bb",4)
	for i: int in 4:
		var x := (i-1.5)*w*0.234
		for k: int in 5:
			var a := 1.41-i*0.12 if k==0 else 0.25*(k-3)+i*0.053
			var cut := Vector3(x+sin(i+k*2.1)*0.044,0.036,k*0.096-0.19 if k>0 else 0.02)
			var size := Vector3(0.44 if k==0 else 0.21+0.095*sin(i+k),0.016,0.046)
			s.tilted_box(facet,cut,size,"15335a",Vector3(0,a,0))
			s.tilted_box(facet,cut+Vector3(0.014,0.01,0.028),size*0.66,"a6ebff:glow",Vector3(0,a,0))

func _colors(key: String, fallback: Array) -> Array:
	return data.get(key,fallback)

func _pick(colors: Array) -> String:
	return String(colors[rng.randi_range(0,colors.size()-1)])

func _boulder(w: float, d: float) -> void:
	var rock: Array = _colors("colors",["8f7f63","9d8c6c","7c6e58"])
	var tall: float = float(data.get("tall",0.7))
	if data.get("imprint",false):
		Relics.worn_slab(s,root,Vector3(w,tall*minf(w,d),d),rock)
		return
	if data.has("slide_for") or data.has("stir_for"):
		var stone := SlidingStone.new()
		stone.build(s,root,data,rock,w,d,tall*minf(w,d))
		sliders.append(stone)
		return
	s.shard(root,Vector3(0,tall*minf(w,d)*0.42,0),Vector3(w,tall*minf(w,d),d),_pick(rock),rng.randi(),rng.randf()*TAU)
	for i: int in int(data.get("chips",3)):
		var a: float = rng.randf()*TAU
		var size: float = rng.randf_range(0.12,0.3)
		s.shard(root,Vector3(cos(a)*w*0.6,size*0.3,sin(a)*d*0.6),Vector3(size,size*0.6,size*1.2),_pick(rock),rng.randi(),a)
	if data.get("lichen",true):
		s.shard(root,Vector3(w*0.12,tall*minf(w,d)*0.92,-d*0.1),Vector3(w*0.45,0.04,d*0.35),String(data.get("lichen_color","9a9a5e")),rng.randi())

func _rock_pile(w: float, d: float) -> void:
	if data.get("row", false):
		preload("res://presentation/voxel/props/voxel_rush_mat.gd").pebbles(s, root, w, data)
		return
	if data.has("crystals"):
		preload("res://presentation/voxel/props/voxel_mineral_beds.gd").outcrop(s, root, w, d, data)
		return
	var rock: Array = _colors("colors",["8f7f63","9d8c6c","7c6e58","a8987a"])
	for i: int in int(data.get("count",14)):
		var r: float = sqrt(rng.randf())
		var a: float = rng.randf()*TAU
		var size: float = rng.randf_range(0.14,0.42)*(1.2-r*0.6)
		s.shard(root,Vector3(cos(a)*r*w*0.45,size*0.3+(1.0-r)*0.25,sin(a)*r*d*0.45),Vector3(size*1.2,size*0.75,size),_pick(rock),rng.randi(),a)

## 风化岩: a pillar worn into stacked, overhanging lumps.
func _standing_rock(w: float, d: float) -> void:
	var rock: Array = _colors("colors",["9a8466","a8906e","87745b","b19a76"])
	var height: float = float(data.get("height",2.6))
	if data.has("fluted"):
		FlutedRock.build(s,root,Vector3(w,height,d),rock,String(data.get("cap","8a9a7a")),String(data["fluted"]))
		return
	if data.has("brazier"):
		Relics.altar(s,root,Vector3(w,height,d),rock,String(data["brazier"]))
		if ambience != null:
			ambience.smoke(root,Vector3.UP*(height+0.19),"947874",6,0.2)
		return
	var y: float = 0.0
	var course: int = 0
	while y < height:
		var t: float = y/height
		var span: float = lerpf(1.0,0.55,t)+sin(course*1.9)*0.12
		var step: float = rng.randf_range(0.35,0.6)
		s.shard(root,Vector3(sin(course*2.3)*0.08*w,y+step*0.5,cos(course*1.7)*0.08*d),Vector3(w*span,step,d*span*0.9),String(rock[course%rock.size()]),rng.randi(),rng.randf_range(-0.3,0.3))
		y += step*0.9
		course += 1
	s.shard(root,Vector3(0,height+0.12,0),Vector3(w*0.75,0.24,d*0.7),String(data.get("cap","8a8a58")),rng.randi())
	if data.has("hawk"):
		const Hawk = preload("res://presentation/voxel/props/voxel_perched_hawk.gd")
		Hawk.mount(s, root, ambience, data["hawk"], maxf(height + 0.24, y + 0.044))

## A named crag (飞火崖): a tall, ruddy spire of fractured rock above the road.
func _crag(w: float, d: float) -> void:
	var rock: Array = _colors("colors",["9a5a3c","a8683f","b77a48","8a4f37","c08a55"])
	var height: float = float(data.get("height",9.0))
	if data.get("bedded",false):
		BeddedRock.new(s,root,rock).crag(w,d,height)
		return
	var y: float = 0.0
	var course: int = 0
	while y < height:
		var t: float = y/height
		var span: float = lerpf(1.0,0.38,t*t)
		var step: float = rng.randf_range(0.5,0.9)
		var lean := Vector3(t*t*w*0.25,0,-t*d*0.1)
		for lump: int in 3:
			var a: float = lump*2.1+course
			s.shard(root,lean+Vector3(cos(a)*w*span*0.22,y+step*0.5,sin(a)*d*span*0.22),Vector3(w*span*0.7,step,d*span*0.65),String(rock[(course+lump)%rock.size()]),rng.randi(),a)
		y += step*0.85
		course += 1
	# Scorch-dark streaks where the name comes from, and dry tufts on the ledges.
	for streak: int in 5:
		s.box(root,Vector3((streak-2)*w*0.12,height*0.45,d*0.42),Vector3(0.08,height*0.5,0.05),"5a3527")
	for tuft: int in 4:
		s.box(root,Vector3(rng.randf_range(-w,w)*0.3,rng.randf_range(1.0,height*0.8),d*0.35),Vector3(0.3,0.1,0.25),"8e8a4f")

func _bones(w: float, d: float) -> void:
	var bone: Array = _colors("colors",["e2dbc6","d4cbb0","c7bc9d"])
	for i: int in int(data.get("count",5)):
		var a: float = rng.randf()*TAU
		s.tilted_box(root,Vector3(rng.randf_range(-w,w)*0.4,0.04,rng.randf_range(-d,d)*0.4),Vector3(rng.randf_range(0.25,0.5),0.06,0.07),_pick(bone),Vector3(0,a,0))
	if data.get("ribs",true):
		for rib: int in 5:
			s.tilted_box(root,Vector3(-0.15+rib*0.09,0.1,0.05),Vector3(0.04,0.18,0.32),_pick(bone),Vector3(0.6,0,0))
	if data.get("skull",true):
		# A wild goat's skull, its horns swept back: 野羊山 is named for them.
		var skull: Vector3 = Vector3(w*0.25,0.11,-d*0.15)
		s.box(root,skull,Vector3(0.22,0.18,0.3),_pick(bone))
		s.box(root,skull+Vector3(0,-0.03,0.2),Vector3(0.14,0.1,0.16),_pick(bone))
		for side: float in [-1.0,1.0]:
			s.box(root,skull+Vector3(side*0.06,0.03,0.1),Vector3(0.05,0.05,0.03),"3a3128")
			for seg: int in 3:
				s.tilted_box(root,skull+Vector3(side*(0.1+seg*0.04),0.12+seg*0.05,-0.05-seg*0.09),Vector3(0.07,0.07,0.14),"b3a98c",Vector3(-0.5-seg*0.3,0,side*0.3))

func _dead_log(w: float, d: float) -> void:
	var bark: Array = _colors("colors",["6e6253","7d705f","5c5246"])
	s.tilted_box(root,Vector3(0,0.16,0),Vector3(w,0.3,0.32),String(bark[0]),Vector3(0,0,0.04))
	for knot: int in 3:
		s.box(root,Vector3((knot-1)*w*0.3,0.32,0.03),Vector3(0.12,0.05,0.2),String(bark[2]))
	s.box(root,Vector3(w*0.5,0.16,0),Vector3(0.05,0.28,0.3),"a39072")
	for limb: int in 2:
		s.tilted_box(root,Vector3((limb-0.5)*w*0.4,0.35,0.25),Vector3(0.08,0.5,0.08),String(bark[1]),Vector3(0.7,0,0.4*(limb*2-1)))

## 土坎: a low earth step with stones and roots in its face. Blocks nothing.
func _dirt_bank(w: float, d: float) -> void:
	var soil: Array = _colors("colors",["9a7f58","8a7050","a88c62"])
	var height: float = float(data.get("height",0.35))
	for i: int in ceili(w/0.5):
		var x: float = -w/2+0.25+i*0.5
		var h: float = height*(0.75+0.45*absf(sin(i*1.3)))
		s.box(root,Vector3(x,h/2,0),Vector3(0.5,h,d),_pick(soil))
		if rng.randf()<0.45:
			s.shard(root,Vector3(x+rng.randf_range(-0.15,0.15),h*0.5,d*0.5),Vector3(0.18,0.14,0.12),"8f8670",rng.randi())
		if rng.randf()<0.3:
			s.tilted_box(root,Vector3(x,h*0.6,d*0.52),Vector3(0.03,0.25,0.03),"5e4a36",Vector3(0,0,0.6))
		if rng.randf()<0.5:
			s.box(root,Vector3(x,h+0.03,0),Vector3(0.42,0.06,d*0.8),String(data.get("top","8c8a52")))

## Small trail markers use one stone per course. A tied cairn is built up in
## overlapping rings of split stones around a darker core, narrowing to the rods.
func _cairn(w: float, d: float) -> void:
	GroundSquirrels.draw(s, root, ambience, int(data.get("ground_squirrels", 0)))
	var rock: Array = _colors("colors",["9d8c6c","a8987a","8a7b62"])
	var count := int(data.get("stones",5))
	var ribbons: Array = _colors("ribbons",[])
	if ribbons.is_empty():
		for i: int in count:
			var size: float = 0.42-i*0.06
			s.shard(root,Vector3(sin(i*2.0)*0.03,0.1+i*0.17,0),Vector3(size,0.17,size*0.85),String(rock[i%rock.size()]),i,i*0.7)
		return
	var random := Shapes.spot_rng(root.position)
	var high := 0.0
	for course: int in count:
		var t: float = float(course)/maxi(count-1,1)
		var step: float = lerpf(0.265,0.17,t)*random.randf_range(0.94,1.06)
		var taper: float = 1.0-0.69*t
		var centre := Vector3(-0.10*t,high+0.47*step,0.05*sin(4.5*t))
		s.shard(root,centre,Vector3(w*0.55*taper,step*1.02,d*0.55*taper),Color(String(rock[course%rock.size()])).darkened(0.32).to_html(false),course,course*1.74)
		var around: int = maxi(3,roundi(9.0*taper))
		var radius: float = 0.32*taper
		for j: int in around:
			var a: float = (j+random.randf_range(-0.09,0.09))*TAU/around+course*2.38
			var depth: float = radius*minf(w,d)*TAU/around
			var size := Vector3(w*0.32*taper,step*random.randf_range(1.06,1.21),depth*random.randf_range(1.03,1.16))
			var at := centre+Vector3(w*cos(a),0,d*sin(a))*radius*random.randf_range(0.95,1.04)
			var color := String(rock[random.randi_range(0,rock.size()-1)])
			s.shard(root,at,size,Shapes.tinted(color,random,0.10),random.randi(),-a+random.randf_range(-0.17,0.17))
			if random.randf() < 0.31:
				# Patches of pale lichen where the sun catches the ledges.
				var rim := at+Vector3(cos(a)*size.x*0.43,size.y*0.43,sin(a)*size.x*0.43)
				s.shard(root,rim,Vector3(size.x*0.22,0.038,depth*0.34),"aba673",j,-a)
		high += step
	# A small brass butter lamp on a projecting shelf facing the road.
	var shelf := Vector3(0.07,high*0.31,d*0.405)
	s.shard(root,shelf,Vector3(0.57,0.14,0.38),String(rock[0]),3)
	s.box(root,shelf+Vector3.UP*0.105,Vector3(0.20,0.08,0.20),"85552f")
	s.box(root,shelf+Vector3.UP*0.185,Vector3(0.29,0.095,0.28),"ce8a39")
	s.box(root,shelf+Vector3.UP*0.25,Vector3(0.20,0.05,0.18),"ffd685:glow")
	s.tilted_box(root,shelf+Vector3(-0.024,0.31,0),Vector3(0.06,0.14,0.06),"ffb546:glow",Vector3(0,0,0.29))
	for i: int in 3:
		var a: float = i*TAU/3.0+0.38
		var base := Vector3(-0.1,high-0.26,0)+Vector3(cos(a),0,sin(a))*0.08
		var span: float = [1.84,2.57,1.45][i]
		_tied_bough(base,Vector3(cos(a)*0.81,span,sin(a)*0.94),"83583a",ribbons,i)

## Forked, crooked branches. Narrow offshoots and the knots use the same
## endpoints, keeping each strip pinned even as its free end stirs.
func _tied_bough(base: Vector3, reach: Vector3, wood: String, ribbons: Array, index: int) -> void:
	var bend := base+reach*0.57+Vector3(0.08,0,0.12*cos(index*2.7))
	var tip := base+reach
	var fork := bend+Vector3(0.39*cos(index*2.3),0.49,0.45*sin(index*2.3+0.9))
	_bough_piece(root,base,bend,0.11,0.12,wood)
	_bough_piece(root,bend,tip,0.07,0.08,wood)
	_bough_piece(root,bend,fork,0.052,0.052,"886044")
	var twig := tip.lerp(bend,0.24)
	var end := twig+Vector3(-0.23,0.35,0.19*sin(index*2.3))
	_bough_piece(root,twig,end,0.046,0.044,"9d7655")
	_bough_piece(root,end,end+Vector3(0.07,0.12,-0.04),0.033,0.032,"c49b6b")
	var knots: Array[Vector3] = [bend.lerp(tip,0.88),bend.lerp(fork,0.81),bend.lerp(base,0.12)]
	for i: int in knots.size():
		var dye := String(ribbons[(index*3+i)%ribbons.size()])
		var at := knots[i]
		s.tilted_box(root,at,Vector3(0.16,0.145,0.16),dye,Vector3(0.03,index*1.28,i*0.22))
		var length: float = [1.43,0.82,0.61][i]
		_tied_strip(at,dye,length+0.17*sin(index*4.3+i),index*1.92+i*0.67)

func _bough_piece(parent: Node3D, a: Vector3, b: Vector3, width: float, height: float, hex: String) -> void:
	var line := b-a
	var turn := Vector3(-atan2(line.y,Vector2(line.x,line.z).length()),atan2(line.x,line.z),0)
	s.tilted_box(parent,(a+b)*0.5,Vector3(width,height,line.length()+0.018),hex,turn)

## The cloth folds back and forth, bleaching towards a split tip. Each long
## strip bends a second time downstream of the knot, lagging the first turn.
func _tied_strip(at: Vector3, dye: String, length: float, phase: float) -> void:
	var cloth := Node3D.new()
	cloth.position = at
	root.add_child(cloth)
	if ambience != null:
		ambience.flutter(cloth,phase)
	var part := cloth
	var pivot := Vector3.ZERO
	var last := Vector3.ZERO
	var width := 0.185+0.035*sin(phase*2.5)
	var sag := 0.30+0.17*cos(phase*1.4)
	for i: int in range(1,9):
		if i==5 and length>1.0:
			pivot = last
			part = Node3D.new()
			part.position = pivot
			cloth.add_child(part)
			if ambience != null:
				ambience.sway(part,phase-0.9,0.23)
		var u: float = i/8.0
		var p := Vector3(-0.89*length*u,-sag*u*u+0.07*u*sin(u*7.5+phase),-0.46*length*u+0.108*u*sin(u*9.0+phase))
		var color: String = Color(dye).lightened(0.10+0.14*u+0.08*sin(u*12.0+phase)).to_html(false)
		if i==8:
			for side: float in [-1.0,1.0]:
				var edge := Vector3.UP*side*width*0.22
				_bough_piece(part,last-pivot+edge,p-pivot+edge*1.29+Vector3.LEFT*side*0.046,0.039,width*0.44,color)
		else:
			_bough_piece(part,last-pivot,p-pivot,0.045,width*(1.0-0.18*u),color)
		last = p

## A bush: its lobes turned and sized by its place, so no two along a path are alike.
func _bush(w: float, d: float) -> void:
	var leaf: Array = _colors("colors",["5d5a33","746e3c","8f8547"])
	var vary: RandomNumberGenerator = Shapes.spot_rng(root.position)
	var turn: float = vary.randf()*TAU
	var lift: float = vary.randf_range(0.85,1.15)
	for i: int in 7:
		var a: float = i*TAU/7.0+turn
		var size: float = vary.randf_range(0.85,1.15)
		s.box(root,Vector3(cos(a)*w*0.3,(0.25+(i%3)*0.12)*lift,sin(a)*d*0.3),Vector3(w*0.4*size,0.35*lift,d*0.4*size),String(leaf[i%leaf.size()]))
	for twig: int in vary.randi_range(2,4):
		var side: float = (twig-1)*w*0.2
		s.tilted_box(root,Vector3(side,0.5*lift,vary.randf_range(-0.1,0.1)*d),Vector3(0.04,0.5*lift,0.04),"6b5a42",Vector3(vary.randf_range(-0.2,0.2),0,(twig-1)*0.5+vary.randf_range(-0.15,0.15)))

func _local(at: Array) -> Vector3:
	return Vector3(float(at[0])/32.0,0,float(at[1])/32.0)-root.position

## A trodden goat path: worn dirt and hoof-scuffed grit along `points` (pixels).
func _trail() -> void:
	if data.has("axle"):
		return # The wheels displace the soil itself in VoxelGround.
	var points: Array = data.get("points",[])
	if data.has("stepping_stones"):
		_stepping_stones(points,data["stepping_stones"])
		return
	var color: String = String(data.get("color","a99169"))
	if data.get("ruts",false):
		_cart_ruts(points,Color(color))
		return
	for i: int in points.size()-1:
		var a: Vector3 = _local(points[i])
		var b: Vector3 = _local(points[i+1])
		var steps: int = maxi(1,ceili(a.distance_to(b)/0.32))
		for k: int in steps:
			var at: Vector3 = a.lerp(b,(k+0.5)/steps)+Vector3(rng.randf_range(-0.08,0.08),0.012,rng.randf_range(-0.08,0.08))
			s.shard(root,at,Vector3(0.34,0.015,0.24),color,rng.randi(),atan2(b.x-a.x,b.z-a.z))
			if rng.randf()<0.35:
				s.box(root,at+Vector3(rng.randf_range(-0.1,0.1),0.012,rng.randf_range(-0.1,0.1)),Vector3(0.05,0.012,0.06),"6f5f48")

## Low garden flags with chipped shoulders. Sample the whole walk at a steady
## stride so no two stones pile up at a bend.
func _stepping_stones(points: Array, stones: Array) -> void:
	if points.size()<2 or stones.is_empty():
		return
	var path := Curve3D.new()
	for point: Array in points:
		path.add_point(_local(point))
	var length := path.get_baked_length()
	var vary := Shapes.spot_rng(path.get_point_position(0),71)
	var count := floori(length/0.87)
	for i: int in count:
		var d := (i+0.5)*length/count
		var axis := (path.sample_baked(d+0.35)-path.sample_baked(d-0.35)).normalized()
		var at := path.sample_baked(d)+axis.cross(Vector3.UP)*(0.087 if i%2 else -0.087)
		var turn := atan2(axis.x,axis.z)+vary.randf_range(-0.11,0.11)
		var frame := s.frame
		s.frame = frame*Transform3D(Basis(Vector3.UP,turn),at)
		var half := vary.randf_range(0.46,0.63)
		var depth := vary.randf_range(0.59,0.77)
		var tint: String = stones[vary.randi()%stones.size()]
		var y := vary.randf_range(0.025,0.056)
		s.box(root,Vector3(0,y,0),Vector3(half*2.0-0.22,0.10,depth),tint)
		for side: float in [-1.0,1.0]:
			var edge := Vector3(side*(half-0.055),y-0.012,vary.randf_range(-0.047,0.047))
			s.box(root,edge,Vector3(0.11,0.11,depth-vary.randf_range(0.11,0.29)),tint)
			if vary.randf()<0.53:
				s.box(root,edge+Vector3(0,0.064,0),Vector3(0.08,0.02,0.22),"68863c")
		s.frame = frame

## The axle follows the bends while each wheel cuts through different
## patches of turf. Narrow interrupted beds and the loose soil pushed out
## beside them share the ground's wetness and passing cloud shadows.
func _cart_ruts(points: Array, soil: Color) -> void:
	var way := PackedVector3Array()
	for point: Array in points:
		var at: Vector3 = _local(point)
		if way.is_empty() or not at.is_equal_approx(way[-1]):
			way.append(at)
	if way.size()<2:
		return
	var vary: RandomNumberGenerator = Shapes.spot_rng(way[0],47)
	var ground := SurfaceTool.new()
	ground.begin(Mesh.PRIMITIVE_TRIANGLES)
	ground.set_normal(Vector3.UP)
	var last := PackedVector3Array()
	var walked: float = 0.0
	var previous: Vector3 = way[0]
	for i: int in way.size()-1:
		var a: Vector3 = way[i]
		var b: Vector3 = way[i+1]
		var before: Vector3 = way[maxi(i-1,0)]
		var after: Vector3 = way[mini(i+2,way.size()-1)]
		var steps: int = ceili(a.distance_to(b)/0.23)
		for k: int in range(0 if i==0 else 1,steps+1):
			var t: float = float(k)/steps
			var at: Vector3 = a.cubic_interpolate(b,before,after,t)
			var along: Vector3 = (a.cubic_interpolate(b,before,after,t+0.01)-at).normalized()
			var across := Vector3(-along.z,0,along.x)
			walked += previous.distance_to(at)
			previous = at
			var axle: Vector3 = at+across*(0.058*sin(walked*1.25)+0.023*sin(walked*3.35))
			var bed := PackedVector3Array()
			for side: float in [-1.0,1.0]:
				var pressure: float = 0.72+0.25*sin(walked*2.1+side*2.7)+vary.randf_range(-0.23,0.23)
				var mark: Vector3 = axle+across*(side*0.46+vary.randf_range(-0.021,0.021))
				var width: float = 0.107*pressure
				var start: int = bed.size()
				bed.append(mark-across*width*vary.randf_range(1.3,2.4)+Vector3.UP*0.017)
				bed.append(mark-across*width+Vector3.UP*0.009)
				bed.append(mark+across*width+Vector3.UP*0.009)
				bed.append(mark+across*width*vary.randf_range(1.4,2.6)+Vector3.UP*0.018)
				if not last.is_empty() and pressure>0.32:
					var groove: Color = soil.darkened(pressure*0.19).srgb_to_linear()
					for j: int in range(start,start+3):
						ground.set_color(groove if j==start+1 else soil.lightened(vary.randf_range(0.07,0.18)).srgb_to_linear())
						for corner: Vector3 in [last[j],bed[j],bed[j+1],last[j],bed[j+1],last[j+1]]:
							ground.add_vertex(corner)
			last = bed
			# A few dark hoof scuffs and angular clods in the churned strip between.
			if vary.randf()<0.32:
				var size: float = vary.randf_range(0.055,0.145)
				var print_at: Vector3 = axle+across*vary.randf_range(-0.26,0.26)+Vector3.UP*0.019
				var tint: Color = soil.darkened(0.26) if vary.randf()<0.6 else soil.lightened(0.19)
				s.shard(root,print_at,Vector3(size*0.85,0.023,size*1.18),tint.to_html(false),vary.randi(),atan2(along.x,along.z)+vary.randf_range(-0.5,0.5))
	var strip := MeshInstance3D.new()
	strip.mesh = ground.commit()
	strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if s.ground_material != null:
		strip.material_override = s.ground_material
	else:
		var dry := StandardMaterial3D.new()
		dry.vertex_color_use_as_albedo = true
		strip.material_override = dry
	root.add_child(strip)

## A dry stream bed (乾涸的山涧): pale sand, cracked mud plates and rounded cobbles.
func _dry_stream() -> void:
	var points: Array = data.get("points",[])
	var width: float = float(data.get("width",48))/32.0
	var cobbles: Array = _colors("cobbles",["b7ad97","a39a86","c6bda6","8f877a"])
	for i: int in points.size()-1:
		var a: Vector3 = _local(points[i])
		var b: Vector3 = _local(points[i+1])
		var along: Vector3 = (b-a).normalized()
		var across := Vector3(-along.z,0,along.x)
		var steps: int = maxi(1,ceili(a.distance_to(b)/0.3))
		for k: int in steps:
			var at: Vector3 = a.lerp(b,(k+0.5)/steps)
			var meander: float = sin((i*steps+k)*0.45)*width*0.18
			var centre: Vector3 = at+across*meander
			if not data.get("silt",false):
				s.shard(root,centre+Vector3(0,0.01,0),Vector3(width*0.95,0.02,0.4),String(data.get("sand","c3b08a")),rng.randi(),atan2(along.x,along.z))
				if rng.randf()<0.5:
					s.shard(root,centre+across*rng.randf_range(-0.3,0.3)*width+Vector3(0,0.022,0),Vector3(rng.randf_range(0.2,0.4),0.012,rng.randf_range(0.18,0.32)),String(data.get("mud","a58e68")),rng.randi(),rng.randf()*TAU)
			for c: int in 2:
				if rng.randf()<0.8:
					var size: float = rng.randf_range(0.08,0.22)
					s.shard(root,centre+across*rng.randf_range(-0.5,0.5)*width+Vector3(0,size*0.3,0),Vector3(size*1.3,size*0.6,size),_pick(cobbles),rng.randi(),rng.randf()*TAU)

## 石梁: a slab of rock spanning a gorge high overhead, cracked, loose stones in its
## underside and grit trickling from it. `height` in units, the span along the box.
func _stone_beam(w: float, d: float) -> void:
	var rock: Array = _colors("colors",["8d7c62","9c896b","7b6c56","a59272"])
	var height: float = float(data.get("height",6.0))
	if data.get("bedded",false):
		var ridge := BeddedRock.new(s,root,rock,String(data.get("growth","ad8e42")))
		ridge.span(w,d,height,float(data.get("thickness",1.3)),ambience,String(data.get("grit","b9a77f")))
		return
	var segments: int = ceili(w/0.6)
	for i: int in segments:
		var x: float = -w/2+(i+0.5)*w/segments
		var sag: float = sin(float(i)/(segments-1)*PI)*0.35
		var thick: float = float(data.get("thickness",1.3))+absf(sin(i*1.7))*0.5
		s.shard(root,Vector3(x,height-sag,0),Vector3(w/segments+0.1,thick,d),_pick(rock),rng.randi(),rng.randf_range(-0.05,0.05))
		s.shard(root,Vector3(x,height-sag-thick*0.55,rng.randf_range(-0.2,0.2)*d),Vector3(w/segments*0.7,0.35,d*0.6),_pick(rock),rng.randi())
		if i%3==1:
			s.box(root,Vector3(x,height-sag+thick*0.5,d*0.2),Vector3(0.06,0.05,d*0.6),"4a3f33")
		if rng.randf()<0.4:
			s.box(root,Vector3(x,height-sag+thick*0.52,rng.randf_range(-0.3,0.3)*d),Vector3(0.35,0.08,0.3),String(data.get("growth","8b8a52")))
	# Its ends rest on rock piers that rise from the walls either side.
	for end: float in [-1.0,1.0]:
		var pier: float = height-0.4
		var y: float = 0.0
		var course: int = 0
		while y < pier:
			s.shard(root,Vector3(end*(w/2-0.2),y+0.4,sin(course*1.3)*0.1),Vector3(1.3-course*0.03,0.8,d*1.2),_pick(rock),rng.randi(),rng.randf_range(-0.2,0.2))
			y += 0.75
			course += 1
	if ambience != null:
		for trickle: int in 2:
			ambience.drip(root,Vector3((trickle-0.5)*w*0.3,0.02,0),height-0.8,String(data.get("grit","b9a77f")))

## A dark crack high in a rock face (mroad4's crack, 离地三四丈).
func _crack(w: float) -> void:
	var low: float = float(data.get("from",2.6))
	var high: float = float(data.get("to",5.0))
	if data.has("handholds"):
		_handholds(w,low,high,data["handholds"])
		return
	var y: float = low
	var i: int = 0
	while y < high:
		var step: float = 0.35
		s.box(root,Vector3(sin(i*1.3)*0.08,y+step/2,0),Vector3(w*(0.55+0.45*sin(i*0.9+1.0)),step,0.1),"1b1714")
		y += step
		i += 1
	for lip: int in 4:
		s.shard(root,Vector3((lip-1.5)*w*0.4,low-0.1+lip*0.5,0.08),Vector3(0.2,0.14,0.12),"6e604d",lip)

## A climbing seam: outcrops on either side, with steps polished by passing hands.
func _handholds(w: float, low: float, high: float, rock: Array) -> void:
	var steps := maxi(3,ceili((high-low)/0.33))
	var h := (high-low)/steps
	var span := w*0.31
	for i: int in steps:
		var y := low+(i+0.5)*h
		var centre := Vector3(roundf(sin(i*0.88)*2)*0.064,y,0.0)
		var split := span*(0.75+0.23*sin(i*1.47))
		s.box(root,centre+Vector3.FORWARD*0.48,Vector3(split*2,h,1.04),"202223")
		for side: int in [-1,1]:
			var mark := i*3+side
			var lip := 0.11 if mark%4==0 else 0.01
			var width := w*(0.34+posmod(mark,5)*0.071)
			var front := centre+Vector3(side*(width*0.5+split),0,0.09+lip)
			s.box(root,front+Vector3.FORWARD*0.6,Vector3(width,h,1.2),String(rock[posmod(mark,rock.size())]))
			if posmod(mark,4)==2:
				s.box(root,front+Vector3(-side*width*0.18,-h*0.21,0.054),Vector3(width*0.8,0.092,0.18),String(rock.back()))
	if data.get("nest",false):
		_swallow_shelf(Vector3(-w*0.95,high*0.63,0.22),rock)
	if data.has("twine"):
		# An old climber has marked a purchase in the wall with a strip of red cloth.
		var peg := Vector3(w*0.51,low+0.44*(high-low),0.16)
		s.box(root,peg,Vector3(0.13,0.116,0.62),"553e29")
		s.box(root,peg+Vector3.BACK*0.26,Vector3(0.16,0.18,0.094),"b69a66")
		var end := Node3D.new()
		root.add_child(end)
		end.position = peg+Vector3.BACK*0.18
		for i: int in 6:
			var at := Vector3(0.023*i,-i*0.124,0.024*sin(i))
			s.box(end,at,Vector3(0.157 if i<5 else 0.083,0.129,0.052),String(data["twine"]))
		if ambience != null:
			ambience.sway(end,0.47,0.23)

## A mud cup against the underside of a crumbling ledge. The parent dives out over
## the open face and returns to the chicks, as under the eaves of a gate.
func _swallow_shelf(p: Vector3, rock: Array) -> void:
	const Flight = preload("res://presentation/voxel/props/voxel_nest_flight.gd")
	s.box(root,p+Vector3(0.06,0.025,-0.66),Vector3(1.08,0.89,1.12),String(rock[0]))
	s.box(root,p+Vector3(0,0.47,-0.35),Vector3(1.27,0.2,1.22),String(rock[1]))
	for i: int in 8:
		var x := (i-3.5)*0.145
		s.box(root,p+Vector3(x,0.6,0.08),Vector3(0.145,0.074+0.025*(i%3),0.29+sin(i)*0.13),"6a8e3e" if i%3 else "446136")
	s.box(root,p+Vector3(0,-0.15,-0.03),Vector3(0.43,0.156,0.31),"50321e")
	for i: int in 11:
		var a := i*PI*0.1
		var at := p+Vector3(0.29*cos(a),-0.06+0.02*(i%2),0.18*sin(a))
		s.box(root,at,Vector3(0.12,0.18,0.104),["75402a","96613f","b78b52"][i%3])
		if i%3==1:
			s.tilted_box(root,at+Vector3.UP*0.09,Vector3(0.16,0.028,0.059),"e9c980",Vector3(0,a,0))
	var rim := Flight.new(s,ambience,s.frame*p)
	rim.name = "CliffSwallows"
	rim.position = s.frame*p
	root.add_child(rim)


## A black cave mouth in a rock face, opening toward +z.
func _cave_mouth(w: float, d: float) -> void:
	var height: float = float(data.get("height",2.6))
	var rock: Array = _colors("colors",["6f6150","7c6c58","5f5446"])
	if data.has("cleft"):
		RockCleft.new(s,root).mouth(Vector3(w,height,d),rock,String(data["cleft"]),bool(data.get("open_top",false)))
		return
	if data.has("druse"):
		preload("res://presentation/voxel/props/voxel_mineral_arch.gd").build(s, root, Vector3(w,height,d), rock, data["druse"])
		return
	if data.has("lip_moss"):
		_hanging_grotto(w, d, height, rock)
		return
	if not data.get("scorched",[]).is_empty():
		_scorched_mouth(w,d,height,rock,data["scorched"])
		return
	if data.get("hewn",false):
		_hewn_mouth(w,d,height,rock)
		return
	s.box(root,Vector3(0,height*0.45,-d*0.1),Vector3(w,height*0.9,d*0.8),"0f0d0c")
	for i: int in 9:
		var t: float = float(i)/8.0
		var a: float = PI*t
		s.shard(root,Vector3(-cos(a)*w*0.55,sin(a)*height*0.95+0.1,d*0.3),Vector3(0.5,0.45,0.45),_pick(rock),i,a)
	for drip: int in 4:
		s.box(root,Vector3((drip-1.5)*w*0.18,height*0.8-drip%2*0.15,d*0.3),Vector3(0.06,0.3,0.06),String(data.get("slime","8f8a4a")))

## A hanging grotto on a spur of rock. Successive rings step down into
## shadow. The last few slabs project over the void below the sill.
func _hanging_grotto(w: float, d: float, h: float, rock: Array) -> void:
	var vary := Shapes.spot_rng(root.position, 419)
	var moss := String(data["lip_moss"])
	var step := h / 10.0
	for k: int in 12:
		var y := -0.34 - k * 0.66
		var span := w * (1.35 + k * 0.067 + 0.11 * cos(k))
		s.box(root, Vector3(-0.09 * sin(k), y, -d * 0.2), Vector3(span, 0.69, d * (1.39 + 0.17 * sin(k))), _pick(rock))
		for sign_x: float in [-1.0, 1.0]:
			var at := Vector3(sign_x * span * 0.45, y - 0.07, d * 0.38)
			s.box(root, at, Vector3(span * 0.24, 0.78, d * vary.randf_range(0.46, 0.75)), _pick(rock))
	s.box(root, Vector3(0, h * 0.43, -d * 0.28), Vector3(w * 0.92, h * 0.88, d * 0.34), "111828")
	for layer: int in 3:
		var z := d * (layer * 0.31 - 0.04)
		for j: int in 12:
			var line := (j + 0.5) * step
			for side: int in [-1, 1]:
				var opening := w * (0.323 + layer * 0.049 - pow(maxf(0.0, j - 4.0), 2) * 0.012)
				opening = maxf(-0.022, opening + vary.randf_range(-0.09, 0.086))
				var outer := w * (0.96 - j * 0.043) + vary.randf_range(-0.083, 0.13)
				var at := Vector3(side * (outer + opening) * 0.5, line, z)
				var block := Vector3(outer - opening, step + 0.014, d * vary.randf_range(0.32, 0.47))
				var hue := Color(_pick(rock)).darkened(0.32 * (2 - layer)).to_html(false)
				s.box(root, at, block, hue)
				if j == 11:
					_grotto_crest(at, block, side, layer, step, vary, rock)
				elif j >= 6 and vary.randf() < 0.16:
					s.box(root, at + Vector3(side * block.x * 0.37, step * 0.29, 0.1), block * Vector3(0.46, 0.53, 1.14), moss)
	for i: int in 6:
		var at := Vector3(w * (i - 2.5) / 6, 0, d * 0.61)
		var depth := vary.randf_range(0.59, 1.04)
		s.box(root, at, Vector3(w * 0.18, 0.29, depth), _pick(rock))
		if i == 0 or i == 5:
			s.box(root, at + Vector3.UP * 0.13, Vector3(w * 0.2, 0.12, depth + 0.05), moss)


func _grotto_crest(at: Vector3, block: Vector3, side: int, layer: int, step: float, vary: RandomNumberGenerator, rock: Array) -> void:
	var moss := String(data["lip_moss"])
	# Broken crown, with a few grassy ledges descending to either side.
	for k: int in 5:
		var rise := step * vary.randi_range(0, 3) + maxf(0.0, 1.0 - k * 0.25) * step * (3 - layer)
		var crest := at + Vector3((k - 2) * side * block.x * 0.2, step * 0.47, 0)
		var cap := Vector3(block.x * 0.21, rise + 0.014, block.z * vary.randf_range(0.84, 1.2))
		s.box(root, crest + Vector3.UP * rise * 0.5, cap, _pick(rock))
		if vary.randf() < 0.79:
			var tone := Color(moss).lightened(vary.randf_range(0.0, 0.19)).to_html(false)
			s.box(root, crest + Vector3.UP * (rise + 0.032), Vector3(cap.x, 0.077, cap.z), tone)
			if layer == 2 and k > 1:
				var edge := crest + Vector3(0, rise, cap.z * 0.5)
				var length := vary.randi_range(4, 11)
				for n: int in length:
					var tip := edge + Vector3(0.026 * sin(0.74 * n), -n * 0.113, 0)
					s.box(root, tip, Vector3(0.04, 0.124, 0.035), moss)
					if n % 2 == 0:
						var leaf := tip + Vector3(0.061 * cos(n), 0.02, 0.043)
						s.box(root, leaf, Vector3(0.11, 0.074, 0.13), tone)


## The lip of a natural fire vent. Split courses recede towards a red-hot
## throat. The surrounding cliff and the live flame remain separate props.
func _scorched_mouth(w: float, d: float, h: float, stone: Array, heat: Array) -> void:
	var vary := Shapes.spot_rng(root.position)
	var step := h/9.0
	var inner := Color(String(heat[0]))
	s.box(root,Vector3(0,h*0.37,-d*0.16),Vector3(w*0.82,h*0.79,d*0.31),"221820")
	for side: int in [-1,1]:
		for row: int in 9:
			var pinch := maxf(0.0,(row-4.0)/5.0)
			var opening := w*(0.33-0.34*pinch*pinch)+vary.randf_range(-0.1,0.065)
			var y := (row+0.5)*step
			for layer: int in 3:
				var depth := d*0.36
				var length := w*(0.27+0.04*layer)+vary.randf_range(-0.16,0.22)
				var edge := opening+0.12*layer
				var z := (layer-1)*d*0.28+vary.randf_range(-0.07,0.07)
				var at := Vector3(side*(edge+length*0.5),y,z)
				var tint := Color(String(stone[vary.randi_range(0,stone.size()-1)]))
				tint = tint.lerp(inner,(1.0-row/10.0)*(0.67-0.24*layer))
				s.box(root,at,Vector3(length,step*1.03,depth),tint.to_html(false))
				if row>6 or (layer==2 and (row+side)%3==0):
					continue
				var crack := Vector3(side*(edge+length*0.16),y-step*0.42,z+depth*0.51)
				var streak := String(heat[vary.randi_range(0,heat.size()-1)])
				if layer==2:
					var charred := tint.darkened(0.32)
					s.box(root,Vector3(at.x,y+0.04,crack.z),Vector3(length*0.71,step*0.66,0.076),charred.to_html(false))
					streak = String(heat[0]) if row>2 else streak
				s.box(root,crack,Vector3(length*0.33,0.038,0.053),streak+":glow")
				s.box(root,crack+Vector3(-side*length*0.146,step*0.25,0),Vector3(0.055,step*0.52,0.058),streak+":glow")
	for i: int in 7:
		var height := step*vary.randf_range(0.9,2.5)
		var x := (i-3.0)*w*0.19
		s.box(root,Vector3(x,h+height*0.5-step*0.14,-0.13),Vector3(w*0.21,height,d*0.95),stone[i%stone.size()])
		if i%2==0:
			s.box(root,Vector3(x,h-step*0.39,d*0.24),Vector3(w*0.17,step*1.41,d*0.54),stone[(i+1)%stone.size()])
	for i: int in 27:
		var z := vary.randf_range(0.16,0.56)*d
		var at := Vector3(vary.randf_range(-0.43,0.43)*w,0.04,z)
		var size := vary.randf_range(0.069,0.2)
		s.box(root,at,Vector3(size,size*0.77,size*1.26),stone[i%stone.size()] if i%3 else String(heat[i%heat.size()])+":glow")


## A square bore shored up under the low edge of the cliff. The dark
## recess stays behind the first course, with a broken lip of sulphur.
func _hewn_mouth(w: float, d: float, h: float, rock: Array) -> void:
	var front := d*0.3
	var mineral := String(data.get("slime","ae984a"))
	var step := h/7.0
	for i: int in 7:
		var y := (i+0.5)*step
		var shoulder := maxi(0,i-4)*0.21
		var dark := Color("332b25").darkened(0.39+0.082*i).to_html(false)
		s.box(root,Vector3(0,y,front),Vector3(w-shoulder*2,step,0.056),dark)
		for sign_x: float in [-1.0,1.0]:
			var wide := 0.51+shoulder
			var reach := d*(0.38+fposmod(i*0.17+sign_x*0.1,0.08))
			var face := Vector3(sign_x*(w*0.5-shoulder*0.5),y,reach)
			s.box(root,face-Vector3.BACK*d*0.45,Vector3(wide,step,d*0.9),rock[(i+int(sign_x)+1)%rock.size()])
			if (i+int(sign_x))%3==1:
				s.box(root,face+Vector3(0,step*0.21,0),Vector3(wide*0.78,0.049,0.06),mineral)
				s.box(root,face+Vector3(sign_x*wide*0.24,0,0),Vector3(0.08,step*0.49,0.078),mineral)
	# Squared lintel and staggered slabs running back into uncut rock.
	for tier: int in 3:
		var count := 7-tier
		var unit := (w+0.84)/count
		for i: int in count:
			var x := (i+0.5-count*0.5)*unit
			var top := Vector3(x,h+0.16+tier*0.31,-d*(0.26+tier*0.33))
			var seed := Shapes.place_seed(i,tier,roundi(root.position.x))
			var length := d*(1.41+0.053*(seed%6))
			s.box(root,top,Vector3(unit,0.314,length),rock[seed%rock.size()])
			if tier==0:
				# Chisel notches in the lintel and a projecting keystone.
				var cut := top+Vector3(0,0,length*0.5)
				if i==3:
					s.box(root,cut,Vector3(unit*0.83,0.54,0.22),rock[1])
					s.box(root,cut+Vector3.BACK*0.12,Vector3(unit*0.4,0.26,0.06),mineral)
				else:
					s.box(root,cut+Vector3(-unit*0.29,0.06,0),Vector3(unit*0.29,0.048,0.04),rock[2])
			elif tier==2:
				var start := top+Vector3(0,0.234,-length*0.26)
				s.box(root,start,Vector3(unit,0.16,length*(0.48+0.13*(seed%4))),"4b6234")
				s.box(root,start+Vector3(unit*0.18,0.091,0.42),Vector3(unit*0.53,0.15,0.34),rock[(seed+1)%rock.size()])

func _coals(w: float, d: float) -> void:
	for i: int in 19:
		var a: float = i*2.4
		var radius: float = sqrt(float(i))*0.06
		var at := Vector3(cos(a)*w*radius,0.064+0.011*(i%3),sin(a)*d*radius)
		s.shard(root,at,Vector3(0.17,0.09,0.12),["c53712:glow","4e372c","fa6f23:glow","352420"][i%4],i,a)
	for i: int in 4:
		var a: float = PI*0.5*i+0.28
		var at := Vector3(cos(a)*0.16,0.14+0.058*(i%2),sin(a)*0.16)
		s.tilted_box(root,at,Vector3(0.15,0.126,w*0.59),"44271d",Vector3(0.12,a,0.14))
		s.tilted_box(root,at+Vector3.UP*0.061,Vector3(0.039,0.017,w*0.37),"fa5a18:glow",Vector3(0.12,a,0.14))
	if ambience != null:
		var at: Array = data["at"]
		ambience.add({"fall":[{"rect":[at[0]-10,at[1]-8,at[0]+6,at[1]+8],"height":1.72,
			"wind":[-0.3,-0.06],"count":7,"up":true,"glow":true,"colors":["ffb74b","ff802a","ffda74"]}]})

func _campfire(w: float, d: float) -> void:
	if data.get("pot",false) and data.get("cookfire",false):
		var fire := preload("res://presentation/voxel/props/voxel_cookfire.gd").new()
		root.add_child(fire)
		fire.build(s,ambience,minf(w,d),float(data.get("range",6.0)))
		return
	var embers: bool = data.get("embers",false)
	for i: int in 9:
		var a: float = i*TAU/9.0
		s.shard(root,Vector3(cos(a)*w*0.38,0.08,sin(a)*d*0.38),Vector3(0.2,0.16,0.18),["7d7262","6b6155","8c8170"][i%3],i,a)
	s.box(root,Vector3(0,0.02,0),Vector3(w*0.6,0.03,d*0.6),"2c2621")
	if embers:
		_coals(w,d)
	else:
		for log_index: int in 4:
			s.tilted_box(root,Vector3(0,0.12,0),Vector3(0.1,0.1,w*0.55),"5e4532",Vector3(0.35,log_index*PI/4,0))
	if data.get("pot",false) and data.get("simmer",false):
		preload("res://presentation/voxel/props/voxel_burners.gd").simmer(s,root,ambience,minf(w,d),float(data.get("range",6.0)))
		return
	var flames := Node3D.new()
	flames.position = Vector3(0,0.12,0)
	flames.set_meta("light_fixture",true)
	root.add_child(flames)
	for tongue: int in 5:
		var a: float = tongue*1.3
		var flame := Node3D.new()
		flame.position = Vector3(cos(a)*0.08,0,sin(a)*0.08)
		flames.add_child(flame)
		if embers:
			flame.position *= 2.25
			flame.position.y = 0.07
			var h: float = 0.8-0.104*tongue
			s.box(flame,Vector3(0,h*0.23,0),Vector3(0.18,h*0.46,0.18),"ffd88a")
			s.tilted_box(flame,Vector3(-0.04,h*0.58,0),Vector3(0.13,h*0.34,0.125),"ffb858",Vector3(0,0,0.31))
			s.tilted_box(flame,Vector3(-0.12,h*0.85,0),Vector3(0.07,h*0.31,0.065),"ff641c:glow",Vector3(0,0,0.45))
		else:
			s.box(flame,Vector3(0,0.18,0),Vector3(0.12,0.36-tongue*0.04,0.12),"ffb858" if tongue%2 else "ffd88a")
		if ambience != null:
			ambience.flame(flame)
	var light := OmniLight3D.new()
	light.position = Vector3(0,0.7,0)
	light.light_color = Color("ff9f55")
	light.omni_range = float(data.get("range",6.0))
	light.set_meta("day_energy",0.35)
	light.set_meta("night_energy",2.6)
	light.set_meta("flicker",0.18)
	root.add_child(light)
	if data.get("pot",false):
		for leg: int in 3:
			var a: float = leg*TAU/3.0
			s.tilted_box(root,Vector3(cos(a)*0.35,0.5,sin(a)*0.35),Vector3(0.05,1.1,0.05),"4f3c2c",Vector3(-sin(a)*0.35,0,cos(a)*0.35))
		s.box(root,Vector3(0,0.62,0),Vector3(0.38,0.3,0.38),"2f2b28")
	if ambience != null:
		ambience.smoke(root,Vector3(0,0.6,0))

## 破旗: a tattered flag on a pole, its strips stirring in the wind.
func _banner() -> void:
	if data.get("ragged", false):
		preload("res://presentation/voxel/props/voxel_rigging.gd").standard(s, root, ambience, data)
		return
	if data.get("snapped",false):
		Relics.standard(s,root,data)
		return
	if data.has("brocade_width"):
		preload("res://presentation/voxel/props/voxel_brocade.gd").hang(s,root,ambience,data)
		return
	var height: float = float(data.get("height",3.4))
	var cloth: String = String(data.get("cloth","8e3b2c"))
	if data.get("forked",false):
		s.shard(root,Vector3(0,0.12,0),Vector3(0.45,0.29,0.59),"736a5c",5)
		_tied_bough(Vector3.ZERO,Vector3(-0.31,height,0.16),String(data.get("pole","5c4635")),[cloth,String(data.get("trim","4685b5"))],3)
		return
	# `pole`: its pole's colour (逆灵宫's black poles).
	s.tilted_box(root,Vector3(0,height/2,0),Vector3(0.12,height,0.12),String(data.get("pole","5c4635")),Vector3(0,0,0.04))
	s.box(root,Vector3(0,0.15,0),Vector3(0.5,0.3,0.5),"7d7262")
	for strip: int in 4:
		var piece := Node3D.new()
		piece.position = Vector3(0.08,height-0.25-strip*0.26,0)
		root.add_child(piece)
		var length: float = [1.1,0.95,0.7,0.5][strip]
		s.box(piece,Vector3(length/2,0,0),Vector3(length,0.24,0.03),cloth if strip!=2 else String(data.get("trim","b0a271")))
		if ambience != null:
			ambience.flutter(piece,strip*0.6)
	if data.has("text"):
		var title := Label3D.new()
		title.text = VoxelLettering.words(data)
		title.position = Vector3(0.5,height-0.5,0.03)
		title.pixel_size = 0.008
		title.font_size = 48
		title.modulate = Color("e8d7a8")
		title.outline_size = 0
		VoxelLettering.lay(title,Vector2(0.86,0.46))
		root.add_child(title)

## A cord tied round a pole or a post (the 紫绦 on the 云台's banner pole): a band and its hanging
## ends, `color`, `tails` of them; its `elevation` is how high on the pole it is tied.
func _tied_cord() -> void:
	var color: String = String(data.get("color","6a3a8a"))
	s.box(root,Vector3(0,0,0),Vector3(0.2,0.1,0.2),color)
	s.box(root,Vector3(0.1,0.02,0.1),Vector3(0.1,0.12,0.1),Color(color).darkened(0.2).to_html(false))
	for tail: int in int(data.get("tails",2)):
		var piece := Node3D.new()
		piece.position = Vector3(0.12+tail*0.06,-0.04,0.12-tail*0.05)
		root.add_child(piece)
		s.box(piece,Vector3(0,-0.2-tail*0.06,0),Vector3(0.05,0.4+tail*0.12,0.03),color)
		if ambience != null:
			ambience.flutter(piece,tail*0.8)

## 拦路木栅: sharpened stakes crossed along a beam, to bar a way (a blocked box).
func _barricade(w: float, d: float) -> void:
	s.box(root,Vector3(0,0.55,0),Vector3(w,0.16,0.16),"6a5038")
	for i: int in ceili(w/0.45):
		var x: float = -w/2+0.22+i*0.45
		for side: float in [-1.0,1.0]:
			s.tilted_box(root,Vector3(x,0.55,0),Vector3(0.09,1.4,0.09),"7d6044",Vector3(side*0.6,0,0))
			s.tilted_box(root,Vector3(x,0.55,0)+Vector3(0,0.6,side*0.38),Vector3(0.06,0.16,0.06),"b59d78",Vector3(side*0.6,0,0))
	for rope: int in 2:
		s.box(root,Vector3(0,0.42+rope*0.24,0),Vector3(w,0.03,0.2),"a08e62")

## 草棚: a lean-to of poles and straw against the wind, bedding under it.
func _lean_to(w: float, d: float) -> void:
	if data.has("damage"):
		preload("res://presentation/voxel/props/voxel_torn_canvas.gd").new().build(s, root, data, w, d, ambience)
		return
	var height: float = float(data.get("height",1.9))
	var eave := float(data.get("eave",0.6))
	for x: float in [-w/2+0.1,w/2-0.1]:
		s.box(root,Vector3(x,height/2,-d/2+0.1),Vector3(0.12,height,0.12),"6a5038")
		s.box(root,Vector3(x,eave*0.5,d/2-0.1),Vector3(0.1,eave,0.1),"6a5038")
	var straw := _colors("straw",[])
	if not straw.is_empty():
		_thatch(w+0.3,d,height,straw,eave)
	else:
		var slope: float = atan2(height-eave,d)
		for row: int in 6:
			s.tilted_box(root,Vector3(0,height-0.1-(height-eave)*(row+0.5)/6.0,-d/2+(row+0.5)*d/6.0),Vector3(w+0.3,0.12,d/6.0+0.08),["b39b5e","a68e55","c0a86a"][row%3],Vector3(slope,0,0))
	if data.has("eave"):
		# Raised weather side. Braces and a lashed rack of spare oars under the thatch.
		var z := d * 0.5 - 0.1
		s.box(root, Vector3(0,eave-0.12,z), Vector3(w,0.15,0.14), "68412c")
		for side: int in [-1,1]:
			var x := side * (w * 0.5 - 0.1)
			s.tilted_box(root,Vector3(x-side*0.31,eave-0.43,z),Vector3(0.11,1.0,0.1),"805237",Vector3(0,0,side*0.78))
			for i: int in 3:
				s.box(root,Vector3(x,eave-0.25-0.06*i,z),Vector3(0.16,0.047,0.17),"c29654")
		var rail := z - 0.15
		s.box(root,Vector3(0,1.61,rail),Vector3(w*0.65,0.065,0.065),"98623c")
		for side: int in [-1,1]:
			s.tilted_box(root,Vector3(side*w*0.28,(1.61+eave-0.12)*0.5,z-0.075),Vector3(0.036,eave-1.64,0.036),"d3ac65",Vector3(atan2(0.15,eave-1.73),0,0))
			s.box(root,Vector3(side*w*0.19,0.61,-d*0.36-0.074),Vector3(0.145,1.22,0.095),"583827")
			for i: int in 3:
				s.box(root,Vector3(side*w*0.19,0.41+i*0.29,-d*0.36),Vector3(0.109,0.064,0.25),"955c33")
		for i: int in 3:
			var at := Vector3(0,0.47+i*0.29,-d*0.36)
			s.box(root,at,Vector3(w*0.66,0.08,0.08),"ce8850")
			s.box(root,at+Vector3.RIGHT*(w*0.31 if i%2 else -w*0.31),Vector3(w*0.18,0.21,0.1),"93603c")
		for row: int in 2:
			for i: int in 10:
				var x := (i-4.5)*w*0.059
				s.tilted_box(root,Vector3(x,0.96,rail),Vector3(0.029,1.49,0.032),"bb935d",Vector3(0,0,0.53 if row else -0.53))
	s.box(root,Vector3(0,0.04,0),Vector3(w*0.85,0.06,d*0.8),"a8955f")
	_bedroll_at(Vector3(-w*0.2,0,0))

## Bundles stagger by half a sheaf. Each lip reaches the next course,
## with a few loose reeds hanging beyond the cut ends.
func _thatch(w: float, d: float, height: float, straw: Array, eave: float) -> void:
	var vary := Shapes.spot_rng(root.position)
	var rows := maxi(5,roundi(d/0.39))
	var cols := maxi(3,roundi(w/0.35))
	var run := d/rows
	var drop := (height-eave)/(rows-1)
	for row: int in rows:
		var y := height-row*drop
		var z := (row+0.5)*run-d/2
		var stagger := row%2
		for i: int in cols+stagger:
			var left := maxf(0.0,i-stagger*0.5)*w/cols
			var right := minf(cols,i+1-stagger*0.5)*w/cols
			var x := (left+right-w)/2
			var lap := vary.randf_range(0.025,0.11)
			var top := y+vary.randf_range(0.09,0.16)
			var thick := top-y+(drop if row<rows-1 else 0.12)
			var tint := String(straw[vary.randi_range(0,straw.size()-1)])
			s.box(root,Vector3(x,top-thick/2,z+lap/2),Vector3(right-left,thick,run+lap),tint)
			if row==rows-1 or vary.randf()<0.4:
				var tip := Vector3(x+(right-left)*vary.randf_range(-0.26,0.26),top-0.06,z+run*0.38+lap)
				s.box(root,tip,Vector3(0.075,0.14,run*0.7),String(straw[vary.randi_range(0,straw.size()-1)]))
		# Lash the battens closer together on a deep roof exposed to the wind.
		if row==1 or (row==rows-2 and rows>5):
			s.box(root,Vector3(0,y+0.17,z),Vector3(w+0.08,0.13,0.13),"67462f")
			var bays := ceili(w/2.2)
			for i: int in bays+1:
				var knot := Vector3((float(i)/bays-0.5)*(w-0.46),y+0.17,z)
				for side: float in [-1.0,1.0]:
					s.box(root,knot+Vector3(side*0.043,0,0),Vector3(0.055,0.17,0.18),"d4ae71")
				s.box(root,knot+Vector3(0,0.02,0.1),Vector3(0.097,0.095,0.10),"a37c4e")

func _wine_jars(w: float, d: float) -> void:
	var clay: Array = _colors("colors",["6b4a35","7b5a3e","5b3f2f"])
	for i: int in int(data.get("count",4)):
		var at := Vector3((i%2-0.5)*w*0.45,0,(floori(i/2.0)-0.5)*d*0.45)
		if i==int(data.get("broken",-1)):
			for shard: int in 4:
				s.shard(root,at+Vector3(rng.randf_range(-0.2,0.2),0.05,rng.randf_range(-0.2,0.2)),Vector3(0.2,0.08,0.14),String(clay[shard%clay.size()]),shard,rng.randf()*TAU)
			s.box(root,at+Vector3(0,0.006,0),Vector3(0.6,0.012,0.45),"4c3324")
			continue
		var tilt: float = 0.5 if i==int(data.get("tipped",-1)) else 0.0
		var jar := Node3D.new()
		jar.position = at
		jar.rotation.x = tilt
		root.add_child(jar)
		s.box(jar,Vector3(0,0.3,0),Vector3(0.42,0.5,0.42),String(clay[i%clay.size()]))
		s.box(jar,Vector3(0,0.58,0),Vector3(0.24,0.1,0.24),String(clay[(i+1)%clay.size()]))
		s.box(jar,Vector3(0,0.66,0),Vector3(0.3,0.08,0.3),"b23a2b")
		s.box(jar,Vector3(0,0.35,0.215),Vector3(0.18,0.2,0.02),"d7b26a")

## 抢来的货箱: crates and bundles taken off the road, one split open.
func _loot_crates(w: float, d: float) -> void:
	var wood: Array = _colors("colors",["8a6a45","9a7a52","7a5d3d"])
	# A narrow strip at a cart or a tent fits one open crate, its lid
	# propped against the back instead of strewn across the road.
	if d < 0.85 and not data.has("brand"):
		_bale(Vector3.ZERO, Vector2(w * 0.96, d * 0.9), wood, true)
		return
	if data.has("brand"):
		var rows := 2 if d>1.6 else 1
		var wide := 2 if w>1.6 else 1
		for i: int in wide:
			for j: int in rows:
				var x := ((i+0.5)/wide-0.5)*w
				var z := ((j+0.5)/rows-0.5)*d
				var at := Vector3(x,0,z)
				var span := Vector2(w/wide-0.09,d/rows-0.08)
				_bale(at,span,wood,(j>0 or i>0) and i+j==1)
				if i==0 and j==0:
					_bale(at+Vector3.UP*0.82,span*0.93,wood,false)
		return
	s.box(root,Vector3(-w*0.22,0.32,-d*0.1),Vector3(0.7,0.64,0.6),String(wood[0]))
	s.box(root,Vector3(-w*0.22,0.86,-d*0.1),Vector3(0.55,0.44,0.5),String(wood[1]))
	for band: float in [-0.2,0.2]:
		s.box(root,Vector3(-w*0.22+band,0.32,-d*0.1+0.31),Vector3(0.06,0.64,0.02),"4f3c2c")
	s.box(root,Vector3(-w*0.22,0.86,-d*0.1+0.26),Vector3(0.3,0.16,0.02),"c9b98e")
	# The split crate: its lid off, bolts of cloth spilling out.
	s.box(root,Vector3(w*0.25,0.22,d*0.1),Vector3(0.7,0.44,0.6),String(wood[2]))
	s.tilted_box(root,Vector3(w*0.25+0.45,0.12,d*0.1+0.2),Vector3(0.7,0.05,0.6),String(wood[1]),Vector3(0,0.4,0.5))
	for bolt: int in 3:
		s.tilted_box(root,Vector3(w*0.25-0.15+bolt*0.15,0.48,d*0.1),Vector3(0.14,0.14,0.55),["3d6a8c","a3423a","c9a24e"][bolt],Vector3(0,0.2*bolt,0))
	s.tilted_box(root,Vector3(w*0.25+0.2,0.06,d*0.1+0.5),Vector3(0.6,0.04,0.3),"3d6a8c",Vector3(0,0.6,0))
	s.box(root,Vector3(w*0.05,0.18,d*0.35),Vector3(0.5,0.36,0.4),"a8915f")
	s.box(root,Vector3(w*0.05,0.38,d*0.35),Vector3(0.08,0.06,0.42),"6a5038")

## Split boards, blackened iron straps and a burnt-in tally. The same
## consignment can be found again at the other end of the road.
func _bale(at: Vector3, span: Vector2, wood: Array, open: bool) -> void:
	var x := span.x
	var z := span.y
	for i: int in 4:
		s.box(root,at+Vector3(0,0.1+0.2*i,0),Vector3(x,0.19,z),String(wood[i%wood.size()]))
	for side: float in [-1.0,1.0]:
		var band := at+Vector3(x*0.36*side,0.41,0)
		s.box(root,band,Vector3(0.068,0.82,z+0.034),"4b382e")
		for y: float in [-0.29,0.3]:
			s.box(root,band+Vector3(0,y,z/2+0.02),Vector3(0.05,0.057,0.03),"dba466")
	var stamp: Label3D
	if data.has("brand"):
		stamp = Label3D.new()
		stamp.text = VoxelLettering.words(data, "brand")
		stamp.font_size = 56
		stamp.outline_size = 0
		stamp.modulate = Color("421b10")
		stamp.pixel_size = 0.008
		stamp.position = at+Vector3(0,0.4,z/2+0.018)
		VoxelLettering.lay(stamp,Vector2(x*0.64,0.66))
		root.add_child(stamp)
	if open:
		s.box(root,at+Vector3.UP*0.8,Vector3(x*0.92,0.012,z*0.92),"362920")
		for i: int in 4:
			var p := at+Vector3((i-1.5)*x*0.21,0.87+0.05*(i%2),0)
			s.box(root,p,Vector3(x*0.2,0.16,z*0.88),["3b6c75","bd482d","d18b39","823045"][i])
			s.box(root,p,Vector3(x*0.2+0.006,0.17,0.057),"d6ad66")
		s.tilted_box(root,at+Vector3(0,1.13,-z*0.42),Vector3(x,0.06,z*0.61),String(wood[1]),Vector3(1.26,0,0))
	elif stamp != null:
		var seal := stamp.duplicate() as Label3D
		seal.position = at+Vector3.UP*0.816
		seal.rotation = Vector3(-PI/2,0,0.12)
		root.add_child(seal)

func _bedroll(_w: float, _d: float) -> void:
	_bedroll_at(Vector3.ZERO)

func _bedroll_at(at: Vector3) -> void:
	s.box(root,at+Vector3(0,0.04,0),Vector3(0.8,0.07,1.6),"a58f5c")
	s.box(root,at+Vector3(0,0.12,-0.6),Vector3(0.75,0.14,0.3),String(data.get("blanket","6b5a4a")))
	s.tilted_box(root,at+Vector3(0.05,0.1,0.2),Vector3(0.7,0.08,0.7),String(data.get("blanket","6b5a4a")),Vector3(0,0.15,0))

## A traveller's rotted bundle and a rusted blade: someone came this way and stayed.
func _lost_pack() -> void:
	s.shard(root,Vector3(0,0.12,0),Vector3(0.6,0.24,0.45),"6e604a",3)
	s.box(root,Vector3(0.05,0.26,0),Vector3(0.08,0.04,0.48),"4f4130")
	s.tilted_box(root,Vector3(0.5,0.03,0.2),Vector3(0.07,0.03,0.85),"7a5a46",Vector3(0,0.5,0))
	s.tilted_box(root,Vector3(0.35,0.04,-0.12),Vector3(0.14,0.05,0.1),"4a3b2e",Vector3(0,0.5,0))
	s.box(root,Vector3(-0.35,0.05,0.3),Vector3(0.18,0.1,0.14),"9f6f3c")

## Someone lying face down where they fell (东方神教 A: the man in the 玉螺湖畔 reeds): legs, boots, the back,
## the head turned into the mud, one arm flung forward and one under him; cloth, skin, hair, boots and the
## wet ground under him from the data.
func _fallen_body() -> void:
	var cloth: String = String(data.get("cloth","3a3a40"))
	var boots: String = String(data.get("boots","2a2420"))
	s.box(root,Vector3(0,0.01,-0.05),Vector3(0.95,0.02,1.9),String(data.get("mud","5a5040")))
	for side: float in [-0.1,0.11]:
		s.tilted_box(root,Vector3(side,0.08,0.42),Vector3(0.15,0.13,0.72),cloth,Vector3(0,side*0.6,0))
		s.box(root,Vector3(side*1.3,0.08,0.84),Vector3(0.15,0.14,0.18),boots)
	s.box(root,Vector3(0,0.11,-0.15),Vector3(0.42,0.2,0.62),cloth)
	s.box(root,Vector3(0,0.12,-0.12),Vector3(0.44,0.04,0.08),boots)
	s.box(root,Vector3(0.03,0.1,-0.6),Vector3(0.22,0.18,0.24),String(data.get("hair","1e1a18")))
	s.box(root,Vector3(0.1,0.05,-0.62),Vector3(0.06,0.06,0.16),String(data.get("skin","a88a6a")))
	s.tilted_box(root,Vector3(-0.32,0.06,-0.52),Vector3(0.12,0.1,0.52),cloth,Vector3(0,-0.35,0))
	s.box(root,Vector3(-0.42,0.05,-0.82),Vector3(0.1,0.07,0.12),String(data.get("skin","a88a6a")))
	s.box(root,Vector3(0.25,0.05,-0.08),Vector3(0.1,0.08,0.3),cloth)

## Dripstone rising from a cave floor, wet and pale at the tips.
func _stalagmites(w: float, d: float) -> void:
	var stone: Array = _colors("colors",["6f6a5f","7f796b","918a79","a8a08c"])
	if data.get("flowstone",false):
		Flowstone.new(s,root,stone).cluster(w,d,float(data.get("height",1.6)),int(data.get("count",5)))
		return
	if data.get("karst",false):
		Karst.new(s,root,stone).cluster(w,d,float(data.get("height",1.6)),int(data.get("count",5)))
		return
	for i: int in int(data.get("count",5)):
		var a: float = rng.randf()*TAU
		var r: float = sqrt(rng.randf())
		var at := Vector3(cos(a)*r*w*0.42,0,sin(a)*r*d*0.42)
		var height: float = rng.randf_range(0.5,1.0)*float(data.get("height",1.6))
		var courses: int = ceili(height/0.22)
		for c: int in courses:
			var t: float = float(c)/courses
			var span: float = lerpf(0.42,0.08,t)
			s.box(root,at+Vector3(0,c*0.22+0.11,0),Vector3(span,0.22,span),String(stone[mini(stone.size()-1,floori(t*stone.size()))]))

## A lip of rock jutting from a cave wall at `height`, stalactites hanging from it.
func _overhang(w: float, d: float) -> void:
	if data.has("rootlets"):
		preload("res://presentation/voxel/props/voxel_hanging_roots.gd").rootlets(s, root, w, d, data)
		return
	if data.has("bats"):
		preload("res://presentation/voxel/props/voxel_bat_roost.gd").hang(s, root, w, d, data, ambience)
		return
	var stone: Array = _colors("colors",["5c574d","6a6458","787163"])
	var height: float = float(data.get("height",2.4))
	if data.has("flowstone"):
		var drops: VoxelAmbience = ambience if data.get("drips",true) else null
		Flowstone.new(s,root,stone).shelf(w,d,height,int(data.get("count",6)),data["flowstone"],drops)
		return
	if data.has("rime"):
		_frost_shelf(w, d, height, stone)
		return
	if data.get("karst",false):
		var water: VoxelAmbience = ambience if data.get("drips",true) else null
		Karst.new(s,root,stone).shelf(w,d,height,int(data.get("count",6)),water)
		return
	s.shard(root,Vector3(0,height,0),Vector3(w,0.4,d),String(stone[0]),rng.randi())
	for i: int in int(data.get("count",6)):
		var at := Vector3(rng.randf_range(-0.42,0.42)*w,height-0.2,rng.randf_range(-0.42,0.42)*d)
		var length: float = rng.randf_range(0.3,0.7)
		var courses: int = ceili(length/0.18)
		for c: int in courses:
			var span: float = lerpf(0.26,0.05,float(c)/courses)
			s.box(root,at-Vector3(0,c*0.18+0.09,0),Vector3(span,0.18,span),String(stone[mini(stone.size()-1,floori(float(c)*stone.size()/courses))]))
		if ambience != null and i==0 and data.get("drips",true):
			ambience.drip(root,Vector3(at.x,0.02,at.z),height-0.3-length)

## Meltwater freezes at the lip of a shaded ledge. Each split block has
## its own reach. The longest tooth sheds a drop from its actual tip.
func _frost_shelf(w: float, d: float, height: float, stone: Array) -> void:
	var wear := Shapes.spot_rng(root.position, 213)
	var cold := Color(String(data["rime"]))
	var tips := int(data.get("count", 8))
	var pitch := w / maxi(tips, 1)
	var lowest := Vector3(0, height, 0)
	var depth := d
	for i: int in tips:
		var x := -w * 0.5 + pitch * (i + 0.5)
		if i % 2 == 0 or wear.randf() < 0.32:
			depth = d * wear.randf_range(0.74, 1.0)
		var lip := depth - d * 0.5
		var thick := wear.randf_range(0.14, 0.27)
		var slab := Vector3(x, height, (depth - d) * 0.5)
		s.box(root, slab, Vector3(pitch, 2.0 * thick, depth), stone[wear.randi_range(0, stone.size() - 1)])
		var out := wear.randf_range(0.02, 0.115)
		var seam := Vector3(x, height + thick * 0.39, lip - 0.14 + out)
		s.box(root, seam, Vector3(pitch - 0.004, 0.078, 0.28), stone[wear.randi_range(0, stone.size() - 1)])
		if wear.randf() < 0.25:
			continue
		var tint := cold.lerp(Color.WHITE, wear.randf_range(0.05, 0.39))
		var point := Vector3(x, height - thick, lip - 0.043)
		var size := minf(pitch, 0.22)
		s.box(root, point + Vector3.UP * 0.066, Vector3(pitch * 0.91, 0.16, 0.16), cold.darkened(0.21).to_html(false) + Shapes.GLAZED_CLAY)
		var length := wear.randf_range(0.09, 0.59)
		for stage: int in 3:
			var step := length / 3.0
			var side := size * (1.0 - stage * 0.34)
			var shade := tint.lerp(Color.WHITE, stage * 0.19).to_html(false)
			s.box(root, point - Vector3.UP * step * 0.5, Vector3(side, step, side), shade + Shapes.GLAZED_CLAY)
			point.y -= step
		if point.y < lowest.y:
			lowest = point
	if ambience != null and lowest.y < height and data.get("drips", true):
		ambience.drip(root, Vector3(lowest.x, 0.052, lowest.z), lowest.y - 0.052)

## Slime the leeches leave: glossy puddles and trailing smears (cavern4's 暗黄色的黏稠物).
func _slime(w: float, d: float) -> void:
	if data.get("viscous",false):
		preload("res://presentation/voxel/props/voxel_slime.gd").new().draw(root,w,d,data,ambience,bank_shine)
		return
	var color: String = String(data.get("color","9a8a3c"))+":gloss"
	for lobe: int in int(data.get("lobes",4)):
		var at := Vector3(rng.randf_range(-0.35,0.35)*w,0.012+lobe*0.002,rng.randf_range(-0.35,0.35)*d)
		s.shard(root,at,Vector3(rng.randf_range(0.3,0.6)*w,0.025,rng.randf_range(0.3,0.6)*d),color,rng.randi(),rng.randf()*TAU)
	for smear: int in int(data.get("trails",3)):
		var a: float = rng.randf()*TAU
		for k: int in 5:
			s.box(root,Vector3(cos(a)*(0.3+k*0.22)*w*0.5,0.01,sin(a)*(0.3+k*0.22)*d*0.5),Vector3(0.12,0.012,0.12),color)
	if data.get("strands",false):
		for strand: int in 3:
			s.box(root,Vector3(rng.randf_range(-0.3,0.3)*w,0.12,rng.randf_range(-0.3,0.3)*d),Vector3(0.025,0.22,0.025),color)

func _pool(w: float, d: float) -> void:
	if data.get("ripples",false):
		var skin := ShaderMaterial.new()
		skin.shader = preload("res://presentation/voxel/shaders/seep_pool.gdshader")
		skin.set_shader_parameter("bank_shine", bank_shine)
		skin.set_shader_parameter("water",Color(String(data.get("color","2f4246"))))
		skin.set_shader_parameter("lip",Color(String(data.get("rim","4b4a42"))))
		var pool := MeshInstance3D.new()
		pool.name = "SeepPool"
		var plane := PlaneMesh.new()
		plane.size = Vector2(w,d)
		pool.mesh = plane
		pool.material_override = skin
		pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pool.position.y = 0.026
		root.add_child(pool)
		if ambience != null:
			ambience.liquid_surfaces.append(skin)
			if data.get("drip",true):
				ambience.drip(root,pool.position,float(data.get("height",2.6)),"",skin)
		return
	var water: String = String(data.get("color","2f4246"))+":gloss"
	s.shard(root,Vector3(0,0.008,0),Vector3(w*1.05,0.02,d*1.05),String(data.get("rim","4b4a42")),rng.randi())
	s.shard(root,Vector3(0,0.02,0),Vector3(w*0.9,0.02,d*0.9),water,rng.randi())
	for glint: int in 3:
		s.box(root,Vector3(rng.randf_range(-0.3,0.3)*w,0.034,rng.randf_range(-0.3,0.3)*d),Vector3(0.2,0.004,0.03),"9fb7b6")
	if data.get("drip",true) and ambience != null:
		ambience.drip(root,Vector3(0,0.03,0),float(data.get("height",2.6)))

func _drip() -> void:
	s.shard(root,Vector3(0,0.01,0),Vector3(0.5,0.015,0.4),"3c4648",rng.randi())
	if ambience != null:
		ambience.drip(root,Vector3(0,0.02,0),float(data.get("height",2.6)))

## Daylight coming into a cave mouth: a pale shaft and its glow, dimmer by night. With
## `haze` [day, night] the rays' opacity follows the light (moonlight through the pines
## shows only at night); `rays` how many.
func _light_shaft(w: float, d: float) -> void:
	var haze := StandardMaterial3D.new()
	haze.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	haze.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	haze.albedo_color = Color(String(data.get("color","f3e3b8")),0.07)
	haze.cull_mode = BaseMaterial3D.CULL_DISABLED
	if data.has("haze"):
		haze.set_meta("haze",data["haze"])
	var height: float = float(data.get("height",2.6))
	# A few thin slanting rays, falling inward (+z) from above the opening.
	var soft: bool = data.get("soft",false)
	var rays: int = int(data.get("rays",4))
	if soft:
		var halo := GradientTexture2D.new()
		halo.gradient = Gradient.new()
		halo.gradient.colors = PackedColorArray([Color.WHITE,Color(1,1,1,0)])
		halo.fill = GradientTexture2D.FILL_RADIAL
		halo.fill_from = Vector2(0.5,0.5)
		halo.fill_to = Vector2(1.0,0.5)
		haze.albedo_texture = halo
	for beam: int in rays:
		var shaft := MeshInstance3D.new()
		shaft.material_override = haze
		shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if soft:
			var reach := d*(1.62+0.41*sin(beam*3.74))
			var ray := PlaneMesh.new()
			ray.size = Vector2(w*(0.26+0.23*cos(beam*1.71)),Vector2(reach,height).length()*1.13)
			shaft.mesh = ray
			shaft.position = Vector3((beam-(rays-1)*0.5)*w*0.18,height*0.5,reach*0.5)
			shaft.rotation.x = atan2(height,reach)
		else:
			var mesh := BoxMesh.new()
			mesh.size = Vector3(0.12+beam%2*0.1,0.12+beam%2*0.1,height*1.5)
			shaft.mesh = mesh
			shaft.position = Vector3((beam-1.5)*w*0.18,height*0.5,0.2*beam)
			shaft.rotation = Vector3(float(data.get("slant",0.75)),0,0)
		root.add_child(shaft)
	if data.get("floor_patch",true):
		s.shard(root,Vector3(0,0.006,d*0.2),Vector3(w,0.01,d*0.8),String(data.get("floor","a6987a")),rng.randi())
	var light := OmniLight3D.new()
	light.position = Vector3(0,height*0.7,0)
	light.light_color = Color(String(data.get("light","ffe7b5")))
	light.omni_range = float(data.get("range",7.0))
	light.set_meta("day_energy",float(data.get("day",1.6)))
	light.set_meta("night_energy",float(data.get("night",0.35)))
	root.add_child(light)

## A broken cart wheel half sunk in the weeds: carts used to come this way.
func _cart_wheel() -> void:
	var wood: String = String(data.get("wood","6e5a42"))
	var wheel := Node3D.new()
	wheel.rotation = Vector3(1.2,rng.randf()*TAU,0)
	wheel.position.y = 0.25
	root.add_child(wheel)
	for i: int in 10:
		var a: float = i*TAU/10.0
		if i==7:
			continue
		s.tilted_box(wheel,Vector3(cos(a)*0.55,0,sin(a)*0.55),Vector3(0.36,0.1,0.12),wood,Vector3(0,-a+PI/2,0))
	for spoke: int in 5:
		s.tilted_box(wheel,Vector3.ZERO,Vector3(1.0,0.06,0.06),"5a4936",Vector3(0,spoke*PI/5,0))
	s.box(wheel,Vector3.ZERO,Vector3(0.2,0.14,0.2),"4f3f2e")

## Rough stone steps laid across a steep stretch of road (visual; the slope is the road).
func _rough_steps(w: float, d: float) -> void:
	var stone: Array = _colors("colors",["9a8d72","a89a7c","8a7e66"])
	var count: int = int(data.get("count",4))
	for i: int in count:
		var z: float = -d/2+(i+0.5)*d/count
		s.shard(root,Vector3(rng.randf_range(-0.05,0.05),0.03+i*0.012,z),Vector3(w*rng.randf_range(0.8,0.95),0.08,d/count*0.55),_pick(stone),rng.randi(),rng.randf_range(-0.08,0.08))

## A pitch torch stuck in the ground: a watch fire for the night.
func _torch() -> void:
	if data.has("sconce"):
		preload("res://presentation/voxel/props/voxel_oil_sconce.gd").build(s, root, data, ambience)
		return
	var height: float = float(data.get("height",1.8))
	s.tilted_box(root,Vector3(0,height/2,0),Vector3(0.1,height,0.1),"5c4635",Vector3(0.08,0,0.05))
	s.box(root,Vector3(0,height,0),Vector3(0.2,0.26,0.2),"3b2f26")
	var flame := Node3D.new()
	flame.position = Vector3(0.02,height+0.12,0)
	flame.set_meta("light_fixture",true)
	root.add_child(flame)
	s.box(flame,Vector3(0,0.14,0),Vector3(0.16,0.28,0.16),"ffb858")
	s.box(flame,Vector3(0,0.22,0),Vector3(0.09,0.2,0.09),"ffd88a")
	if ambience != null:
		ambience.flame(flame)
		ambience.smoke(root,Vector3(0,height+0.4,0),"6f6a62",3)
	var light := OmniLight3D.new()
	light.position = Vector3(0,height+0.3,0)
	light.light_color = Color("ffa45c")
	light.omni_range = float(data.get("range",5.0))
	# Outdoors a torch is dim by day; underground (`day` as `night`) it burns the same all day.
	light.set_meta("day_energy",float(data.get("day",0.2)))
	light.set_meta("night_energy",float(data.get("night",2.0)))
	light.set_meta("flicker",0.2)
	root.add_child(light)

## Light from somewhere unseen (a doorway's candles, a glow off wet rock): only a light.
func _glow() -> void:
	var light := OmniLight3D.new()
	light.position = Vector3(0,float(data.get("height",1.2)),0)
	light.light_color = Color(String(data.get("color","ffb867")))
	light.omni_range = float(data.get("range",3.5))
	light.set_meta("day_energy",float(data.get("day",0.2)))
	light.set_meta("night_energy",float(data.get("night",1.2)))
	if not data.get("wet_streak", true):
		light.set_meta("wet_streak", false)
	if data.has("flicker"):
		light.set_meta("flicker",float(data["flicker"]))
	root.add_child(light)

## hollow3.c: 山壁天然行成一空穴(vase), 积满寒露 — a mass of rock with a vase-shaped hollow in its
## face, dark within, cold dew pooled at its lip and beading down the stone.
func _vase_hollow(w: float, d: float) -> void:
	var rock: Array = _colors("colors",["6e7478","7a8084","62686c","868c90"])
	var tall: float = float(data.get("height",2.2))
	for i: int in 7:
		var a: float = i*0.9
		s.shard(root,Vector3(cos(a)*w*0.28,tall*0.5*(0.6+0.1*(i%3)),sin(a)*d*0.22-d*0.1),Vector3(w*0.5,tall*(0.7+0.1*(i%2)),d*0.5),_pick(rock),i,a)
	# The hollow: a narrow neck under a round belly, black inside.
	s.box(root,Vector3(0,tall*0.32,d*0.3),Vector3(w*0.36,tall*0.3,d*0.3),"0d0c0b")
	s.box(root,Vector3(0,tall*0.58,d*0.3),Vector3(w*0.18,tall*0.22,d*0.3),"0d0c0b")
	s.box(root,Vector3(0,tall*0.74,d*0.3),Vector3(w*0.28,tall*0.1,d*0.3),"0d0c0b")
	s.box(root,Vector3(0,tall*0.18,d*0.44),Vector3(w*0.3,0.04,0.12),"b8d4e8:mist")
	for drop: int in 5:
		s.box(root,Vector3(-w*0.2+drop*w*0.1,tall*0.12-drop%2*0.06,d*0.5),Vector3(0.04,0.08,0.03),"cfe4f2")

## 老松寨's hidden gate (keep1.c): a frame of rough logs across the opening, four or five
## beasts' skulls and iron chains hung from the lintel, dry pine boughs laid over the top so
## it is hard to make out in the forest. Spans the box's width.
func _bone_gate(w: float, d: float) -> void:
	var height: float = float(data.get("height",3.0))
	var wood: Array = _colors("colors",["5a4634","6a533d","4b3a2b"])
	for x: float in [-w/2+0.18,w/2-0.18]:
		s.box(root,Vector3(x,height/2,0),Vector3(0.36,height,0.4),_pick(wood))
		s.box(root,Vector3(x,height+0.08,0),Vector3(0.3,0.2,0.34),String(wood[2]))
	s.box(root,Vector3(0,height-0.15,0),Vector3(w+0.5,0.32,0.36),_pick(wood))
	s.tilted_box(root,Vector3(0,height-0.6,0.05),Vector3(w*0.9,0.14,0.12),String(wood[1]),Vector3(0,0,0.08))
	# The skulls, an odd number of different beasts, and the chains between them.
	var count: int = int(data.get("skulls",5))
	for i: int in count:
		var x: float = -w*0.4+i*w*0.8/maxf(1,count-1)
		var hang: float = 0.35+(i%2)*0.2
		s.box(root,Vector3(x,height-0.3-hang*0.5,0.22),Vector3(0.03,hang,0.03),"4a4a48")
		var skull := Vector3(x,height-0.42-hang,0.24)
		s.box(root,skull,Vector3(0.26,0.22,0.3),_pick(["e2dbc6","d4cbb0","c7bc9d"]))
		s.box(root,skull+Vector3(0,-0.06,0.18),Vector3(0.16,0.12,0.14),_pick(["d4cbb0","c7bc9d"]))
		for side: float in [-1.0,1.0]:
			s.box(root,skull+Vector3(side*0.07,0.02,0.14),Vector3(0.06,0.06,0.03),"2e2620")
			if i%2==0:
				s.tilted_box(root,skull+Vector3(side*0.14,0.14,-0.04),Vector3(0.06,0.06,0.2),"b3a98c",Vector3(-0.7,0,side*0.5))
	for link: int in ceili(w/0.18):
		var x: float = -w/2+0.09+link*0.18
		var sag: float = sin(float(link)/ceili(w/0.18)*PI)*0.35
		s.box(root,Vector3(x,height-0.38-sag,0.2),Vector3(0.12,0.06,0.04) if link%2 else Vector3(0.12,0.04,0.07),"55524c")
	# Dry pine boughs heaped over the frame (乾枯的松枝).
	var dry: Array = _colors("boughs",["7a6a3e","8a7744","6a5c38","94834e"])
	for i: int in ceili(w/0.35)+2:
		var x: float = -w/2-0.3+i*0.35
		s.tilted_box(root,Vector3(x,height+0.2+rng.randf()*0.2,rng.randf_range(-0.2,0.2)),Vector3(0.7,0.14,0.4),_pick(dry),Vector3(rng.randf_range(-0.3,0.3),rng.randf()*TAU,rng.randf_range(-0.2,0.2)))
		if i%2==0:
			s.tilted_box(root,Vector3(x,height-0.1,0.3),Vector3(0.12,0.6,0.08),_pick(dry),Vector3(0.2,0,rng.randf_range(-0.4,0.4)))

## 沙包石堆: sandbags stacked at a stockade's strong point, a pile of stones beside them.
func _sandbags(w: float, d: float) -> void:
	var cloth: Array = _colors("colors",["9a8a62","a8976b","8a7b56"])
	var rows: int = int(data.get("rows",3))
	for row: int in rows:
		var count: int = maxi(1,floori(w/0.55))-row%2
		for i: int in count:
			var x: float = -w/2+0.3+i*0.55+(row%2)*0.27
			s.shard(root,Vector3(x,0.15+row*0.26,-d*0.15),Vector3(0.58,0.3,0.38),_pick(cloth),rng.randi(),rng.randf_range(-0.1,0.1))
	var rock: Array = ["7f7a6c","8d8778","6f6a5e"]
	for i: int in 8:
		var size: float = rng.randf_range(0.18,0.32)
		s.shard(root,Vector3(rng.randf_range(-0.4,0.4)*w,size*0.4+(0.2 if i>5 else 0.0),d*0.22+rng.randf_range(-0.1,0.1)),Vector3(size*1.2,size*0.8,size),_pick(rock),rng.randi(),rng.randf()*TAU)

## 一排木桩: sharpened stakes driven into the ground in a row.
func _stakes(w: float, d: float) -> void:
	var wood: Array = _colors("colors",["6a5038","7d6044","5a4430"])
	for i: int in maxi(1,ceili(w/0.3)):
		var x: float = -w/2+0.15+i*0.3
		var h: float = float(data.get("height",1.6))*rng.randf_range(0.8,1.05)
		s.tilted_box(root,Vector3(x,h/2,0),Vector3(0.18,h,0.18),_pick(wood),Vector3(rng.randf_range(-0.06,0.06),0,rng.randf_range(-0.06,0.06)))
		s.box(root,Vector3(x,h+0.06,0),Vector3(0.1,0.14,0.1),"b59d78")
	s.box(root,Vector3(0,0.5,0),Vector3(w,0.06,0.22),String(data.get("rope","8e7c55")))
	if data.get("targets", false):
		_straw_targets(w, d, float(data.get("height", 1.6)))


## Rolled straw discs rested on the stake tops. Keep the shafts within the
## butt's footprint even at the deep end of the fletching.
func _straw_targets(w: float, d: float, height: float) -> void:
	var count := maxi(1, floori(w / 1.16))
	var pitch := w / count
	var unit := minf(pitch / 10.0, 0.118)
	s.box(root, Vector3.UP * height, Vector3(w,0.115,0.24), "573720")
	for i: int in count:
		var centre := Vector3((i+0.5)*pitch-w/2, height+unit*4.6, 0)
		for row: int in range(-4,5):
			var columns := 9 - 2*maxi(0, absi(row)-2)
			var p := centre + Vector3.UP * (unit*row)
			s.box(root, p, Vector3(unit*columns,unit,0.22), "c58332" if row%2 else "d89440")
			for side: int in [-1,1]:
				var face := p + Vector3(0,0,side*0.122)
				s.box(root, face, Vector3(unit*(columns-0.48),unit*0.94,0.03), "ebc36e" if row%2 else "f4d48d")
				if absi(row) <= 2:
					s.box(root, face+Vector3(0,0,side*0.022), Vector3(unit*(3 if absi(row)==2 else 5),unit,0.023), "733623")
				if absi(row) <= 1:
					s.box(root, face+Vector3(0,0,side*0.043), Vector3(unit*(3 if row==0 else 1),unit,0.022), "ec4221")
		for j: int in 1+i%2:
			var at := centre + Vector3((0.52-i%2-j)*unit, (1.45-i%2-2*j)*unit, 0.18)
			var reach := minf(0.31,d*0.3)
			s.box(root, at+Vector3.BACK*reach*0.5, Vector3(0.026,0.026,reach), "422418")
			s.box(root, at+Vector3.BACK*reach*0.83, Vector3(0.039,0.075,reach*0.32), "fbf3d5")

## 大坑 (keep3.c): a pit dug in the floor, skulls soaking in a stinking yellow water.
func _skull_pit(w: float, d: float) -> void:
	if data.has("scum"):
		preload("res://presentation/voxel/props/voxel_trophies.gd").pool(s, root, w, d, data)
		if ambience != null:
			ambience.smoke(root, Vector3(0, 0.13, 0), String(data.get("fumes", "9a9a58")), 4, 0.132)
			ambience.bubbles(root, Vector3(0, 0.105, 0), minf(w, d) * 0.31, String(data["scum"]))
		return
	var rim: Array = _colors("rim",["5c5446","6b6150","4f483c"])
	for i: int in ceili((w+d)*2/0.4):
		var t: float = float(i)/ceili((w+d)*2/0.4)
		var a: float = t*TAU
		s.shard(root,Vector3(cos(a)*w*0.5,0.08,sin(a)*d*0.5),Vector3(0.42,0.18,0.34),_pick(rim),i,a)
	s.box(root,Vector3(0,-0.02,0),Vector3(w*0.9,0.04,d*0.9),"3a3226")
	s.box(root,Vector3(0,0.03,0),Vector3(w*0.84,0.02,d*0.84),String(data.get("water","a8973a"))+":gloss")
	for i: int in int(data.get("skulls",9)):
		var at := Vector3(rng.randf_range(-0.35,0.35)*w,0.05,rng.randf_range(-0.35,0.35)*d)
		s.tilted_box(root,at,Vector3(0.24,0.18,0.28),_pick(["d9d0b4","c9be9e","b8ad8c"]),Vector3(rng.randf_range(-0.4,0.4),rng.randf()*TAU,0))
		s.box(root,at+Vector3(0,0.05,0.1),Vector3(0.06,0.05,0.04),"2e2620")
	if ambience != null:
		ambience.smoke(root,Vector3(0,0.1,0),String(data.get("fumes","9a9a58")),4,0.25)

## A crack in the rock floor breathing sulphur (tunnel.c: 隧道中你可以闻到一股硫磺的味道, 想必左近
## 便有温泉或是火山): the split edged with a yellow crust (`crust`), a few crystals, thin fumes
## (`fumes`) curling up from it.
func _vent(w: float, d: float) -> void:
	if data.has("fissure"):
		preload("res://presentation/voxel/props/voxel_mineral_beds.gd").vent(s, root, w, d, data, ambience)
		return
	var crust: Array = _colors("crust",["c8b44a","d8c45a","b8a440"])
	s.box(root,Vector3(0,0.01,0),Vector3(w*0.8,0.02,0.08),"1e1a16")
	for i: int in 9:
		var t: float = (float(i)/8.0-0.5)*w*0.9
		s.shard(root,Vector3(t,0.03,rng.randf_range(-d,d)*0.3),Vector3(rng.randf_range(0.1,0.22),0.05,rng.randf_range(0.08,0.16)),_pick(crust),i,rng.randf()*TAU)
	for crystal: int in 3:
		s.tilted_box(root,Vector3(rng.randf_range(-w,w)*0.3,0.06,rng.randf_range(-d,d)*0.2),Vector3(0.05,0.12,0.05),"e8d86a",Vector3(rng.randf_range(-0.4,0.4),0,rng.randf_range(-0.4,0.4)))
	if ambience != null:
		ambience.smoke(root,Vector3(0,0.05,0),String(data.get("fumes","d8d4a8")),4,0.18)

## Words cut into a rock face with a sword (cave5.c's wall): rows of pale strokes. With `text`
## (sroad1.c: 山壁上刻著「山烟寺」几个大字, 看起来岁月已经颇久了) great characters cut deep, the red
## that once filled them faded, lichen in the strokes.
func _carved_wall(w: float) -> void:
	if data.has("incisions"):
		_incisions(w, data["incisions"])
		return
	# Soil piled against a closed threshold. A pale rim of displaced
	# grit surrounds two hollows worn down through the surface crust.
	if data.has("kneeling"):
		var soil: Array = data["kneeling"]
		var chips := Shapes.spot_rng(root.position, 281)
		for x: int in range(-9,10):
			var limit := chips.randi_range(8,11)
			for z: int in range(limit):
				var edge := absi(absi(x)-4) + absi(z-7)
				var h := chips.randf_range(0.104,0.146)
				var shade := 1 if chips.randf() < 0.53 else 2
				if edge <= 2:
					h = 0.087
					shade = 0
				elif edge == 3:
					h = 0.159
					shade = 3
				var pt := Vector3(x*0.142,h*0.5,z*0.139+0.08)
				s.box(root,pt,Vector3(0.142,h,0.139),Shapes.tinted(soil[shade],chips,0.075))
	if data.has("text"):
		var title := Label3D.new()
		title.text = VoxelLettering.words(data)
		var surface := 0.0
		if data.get("quarried",false):
			# A picked-out face under the overhang. Only the thin lip shows
			# beyond the last voxel of stone, clear of the walking surface.
			surface = float(data["size"][1])/(2.0*VoxelMapGeometry.UNIT)+0.046
			var tool := Shapes.spot_rng(root.position,39)
			for j: int in 10:
				var span := (w-0.19*absf(j-4.5))*tool.randf_range(0.94,1.0)
				var tint := Shapes.tinted("c4a475",tool,0.085)
				var at := Vector3(tool.randf_range(-0.14,0.14),float(data.get("from",1.6))+(j-4.5)*0.154,surface-0.072)
				s.box(root,at,Vector3(span,0.154,0.13),tint)
		title.position = Vector3(0,float(data.get("from",1.6)),surface+0.03)
		title.pixel_size = 0.012
		title.font_size = 96
		title.outline_size = 10
		title.outline_modulate = Color(String(data.get("shade","4a4238")))
		title.modulate = Color(String(data.get("color","9a5a48")))
		# Cut in the stone: lit like the rock round it, dark at night.
		title.shaded = true
		VoxelLettering.lay(title,Vector2(w*0.94,1.4))
		root.add_child(title)
		for patch: int in 6:
			s.box(root,Vector3(rng.randf_range(-w,w)*0.4,title.position.y+rng.randf_range(-0.5,0.5),surface+0.02),Vector3(rng.randf_range(0.1,0.3),rng.randf_range(0.06,0.16),0.02),_pick(["6a7a4a","7a8a52","5a6a42"]))
		return
	var low: float = float(data.get("from",0.9))
	var rows: int = int(data.get("rows",5))
	for row: int in rows:
		for stroke: int in maxi(2,floori(w/0.16)):
			if rng.randf()<0.2:
				continue
			var x: float = -w/2+0.08+stroke*0.16
			var y: float = low+row*0.3
			var tall: bool = rng.randf()<0.5
			s.tilted_box(root,Vector3(x,y,0),Vector3(0.025 if tall else 0.12,0.2 if tall else 0.025,0.03),String(data.get("color","c9bea2")),Vector3(0,0,rng.randf_range(-0.5,0.5)))

## Rows cut into a flaked rock face. A dark nick and a glint on its
## lower lip meet at each stroke. The actual words are read on inspection.
func _incisions(w: float, stone: Array) -> void:
	var cuts := Shapes.spot_rng(root.position, 197)
	var rows := int(data.get("rows", 5))
	var low := float(data.get("from", 0.9))
	var front := float(data["size"][1]) / (VoxelMapGeometry.UNIT * 2.0) + 0.212
	var n := maxi(1, floori(w / 0.332))
	for i: int in n:
		var x := ((i + 0.5) / n - 0.5) * w
		var face := front + cuts.randf_range(-0.018, 0.024)
		var top := low + rows * 0.29 + cuts.randf_range(0.05, 0.31)
		var foot := cuts.randf_range(0.09, low * 0.77)
		var pt := Vector3(x, (foot + top) * 0.5, face - 0.22)
		s.box(root, pt, Vector3(w / n, top - foot, 0.44), Shapes.tinted(stone[0], cuts))
		for row: int in rows:
			if row == 0 and cuts.randf() < 0.31:
				continue
			var centre := Vector3(x, low + row * 0.29, face)
			for mark: int in cuts.randi_range(3, 5):
				var at := centre + Vector3(cuts.randf_range(-0.07, 0.07), cuts.randf_range(-0.078, 0.078), 0.005)
				var angle := Vector3(0, 0, cuts.randf_range(-0.24, 0.17) + (1.26 if mark % 2 else 0.0))
				var span := cuts.randf_range(0.058, 0.163)
				s.tilted_box(root, at, Vector3(span, 0.042, 0.016), stone[1], angle)
				var edge := at + Vector3(0.012, -0.018, 0.008)
				s.tilted_box(root, edge, Vector3(span, 0.026, 0.02), stone[2], angle)


## 铜铸的烛台 (passage.c): a bronze candlestick taller than a man's waist, three candles
## burning on its arms.
func _candlestick() -> void:
	var bronze: Array = _colors("colors",["8a6a32","a07c3c","6e5428"])
	var height: float = float(data.get("height",1.4))
	s.box(root,Vector3(0,0.06,0),Vector3(0.4,0.12,0.4),String(bronze[2]))
	s.box(root,Vector3(0,0.16,0),Vector3(0.24,0.1,0.24),String(bronze[0]))
	s.box(root,Vector3(0,height/2,0),Vector3(0.08,height,0.08),String(bronze[1]))
	s.box(root,Vector3(0,height*0.55,0),Vector3(0.16,0.08,0.16),String(bronze[0]))
	for arm: int in 3:
		var x: float = (arm-1)*0.24
		s.box(root,Vector3(x*0.5,height,0),Vector3(absf(x)+0.06,0.05,0.05),String(bronze[1]))
		s.box(root,Vector3(x,height+0.04,0),Vector3(0.12,0.05,0.12),String(bronze[0]))
		s.box(root,Vector3(x,height+0.15,0),Vector3(0.07,0.18,0.07),"e8dcc0")
		var flame := Node3D.new()
		flame.position = Vector3(x,height+0.27,0)
		flame.set_meta("light_fixture",true)
		root.add_child(flame)
		s.box(flame,Vector3(0,0.04,0),Vector3(0.05,0.09,0.05),"ffd88a")
		if ambience != null:
			ambience.flame(flame)
	var light := OmniLight3D.new()
	light.position = Vector3(0,height+0.4,0)
	light.light_color = Color("ffb867")
	light.omni_range = float(data.get("range",4.0))
	light.set_meta("day_energy",float(data.get("day",1.4)))
	light.set_meta("night_energy",float(data.get("night",1.6)))
	light.set_meta("flicker",0.1)
	root.add_child(light)

## 火盆 (keep3.c): an iron basin of coals on three legs, flames and smoke rising.
func _brazier(w: float) -> void:
	var iron: Array = _colors("colors",["3a3532","4a4440","2e2a28"])
	for leg: int in 3:
		var a: float = leg*TAU/3.0
		s.tilted_box(root,Vector3(cos(a)*w*0.28,0.3,sin(a)*w*0.28),Vector3(0.07,0.66,0.07),String(iron[2]),Vector3(-sin(a)*0.3,0,cos(a)*0.3))
	s.box(root,Vector3(0,0.66,0),Vector3(w*0.75,0.22,w*0.75),String(iron[0]))
	s.box(root,Vector3(0,0.78,0),Vector3(w*0.8,0.05,w*0.8),String(iron[1]))
	s.box(root,Vector3(0,0.79,0),Vector3(w*0.6,0.04,w*0.6),"8a3a1e")
	if data.has("coals"):
		preload("res://presentation/voxel/props/voxel_trophies.gd").coals(s, root, w, data["coals"])
	var flames := Node3D.new()
	flames.position = Vector3(0,0.8,0)
	flames.set_meta("light_fixture",true)
	root.add_child(flames)
	for tongue: int in 4:
		var flame := Node3D.new()
		flame.position = Vector3(cos(tongue*1.6)*0.1,0,sin(tongue*1.6)*0.1)
		flames.add_child(flame)
		s.box(flame,Vector3(0,0.15,0),Vector3(0.12,0.3-tongue*0.04,0.12),"ffb858" if tongue%2 else "ffd88a")
		if ambience != null:
			ambience.flame(flame)
	var light := OmniLight3D.new()
	light.position = Vector3(0,1.3,0)
	light.light_color = Color("ff9f55")
	light.omni_range = float(data.get("range",5.0))
	light.set_meta("day_energy",float(data.get("day",1.6)))
	light.set_meta("night_energy",float(data.get("night",2.2)))
	light.set_meta("flicker",0.16)
	root.add_child(light)
	if ambience != null:
		ambience.smoke(root,Vector3(0,1.2,0),"6f6a62",3,0.175 if data.has("coals") else 0.3)

## 云海: a sea of cloud below a peak or along a gorge's depths (clifftop.c: 一片云雾之中突出几座
## 山峰): billows of mist in see-through slabs (`colors`, ":haze") that drift slowly about where
## they lie, the faint shimmer of water through it (`shimmer`: 好似水波的微光), and `peaks`
## ([[x, z, height, radius], ...] units from its middle) of far rock standing out of it.
func _cloud_sea(w: float, d: float) -> void:
	if data.get("stratified",false):
		preload("res://presentation/voxel/props/voxel_mist_banks.gd").clouds(root,ambience,data,w,d)
		return
	if data.get("undercast",false) or data.get("vapour",false):
		preload("res://presentation/voxel/props/voxel_cloudscape.gd").clouds(root,ambience,data,w,d)
		return
	var mist: Array = _colors("colors",["e6ecef","d6dfe4","f2f5f6"])
	var drifting := Node3D.new()
	root.add_child(drifting)
	var count: int = int(data.get("count",maxi(8,floori(w*d/12.0))))
	var thick: Array = data.get("thickness",[0.3,0.9])
	var suffix: String = ":haze" if data.get("haze",false) else ":mist"
	for i: int in count:
		# A billow: a broad flat bank, a rounder heap on it, a small crown.
		var at := Vector3(rng.randf_range(-0.5,0.5)*w,rng.randf_range(-0.3,0.3),rng.randf_range(-0.5,0.5)*d)
		var size: float = rng.randf_range(1.8,4.4)*float(data.get("billow",1.0))
		var tall: float = rng.randf_range(float(thick[0]),float(thick[1]))
		s.box(drifting,at,Vector3(size*rng.randf_range(1.3,2.0),tall*0.5,size*1.1),_pick(mist)+suffix)
		s.box(drifting,at+Vector3(rng.randf_range(-0.3,0.3)*size,tall*0.45,0),Vector3(size*0.95,tall*0.7,size*0.7),_pick(mist)+suffix)
		if i%2==0:
			s.box(drifting,at+Vector3(rng.randf_range(-0.2,0.2)*size,tall*0.95,0),Vector3(size*0.45,tall*0.45,size*0.4),String(mist[mist.size()-1])+suffix)
	if ambience != null:
		ambience.drift(drifting,root.position.x*0.37+root.position.z*0.11,float(data.get("drift",1.2)))
	for i: int in int(data.get("shimmer",0)):
		s.box(root,Vector3(rng.randf_range(-0.45,0.45)*w,-0.35,rng.randf_range(-0.45,0.45)*d),Vector3(rng.randf_range(1.0,2.4),0.015,0.05),String(data.get("shimmer_color","e4f0f2")))
	var rock: Array = _colors("rock",["8e9aa2","9aa6ad","a7b2b8","84909a"])
	for peak: Array in data.get("peaks",[]):
		var base := Vector3(float(peak[0]),-1.0,float(peak[1]))
		var top: float = float(peak[2])
		var radius: float = float(peak[3])
		var tiers: int = ceili(top/0.7)
		for tier: int in tiers:
			var t: float = float(tier)/tiers
			var r: float = radius*(1.0-t*0.8)
			s.box(root,base+Vector3(sin(tier*1.9)*r*0.15,tier*0.7+0.35,cos(tier*1.3)*r*0.12),Vector3(r*1.6,0.7,r*1.3),_pick(rock)+suffix)
		if peak.size() > 4 and peak[4]:
			# A pine bent on the summit, as far peaks are drawn.
			s.box(root,base+Vector3(0,top+0.5,0),Vector3(0.9,0.6,0.7),"5a6a64"+suffix)

## 旋风 (第十章 C, the 云台's whirl: doc/help/myth 寒於's 旋芒, history:75 属岚城中一位仙人): a column of
## wind off the white stone, rings of mist (`colors`, `rings`; ":mist", seen through yet white against
## the white stone) turning about its middle, each wider than the one below, a sword point down in it
## turning faster (`blade`, `wrap`: the red cord at its grip), lit white by itself; `calm`: once the
## sword has its hand, only the ring the wind wore into the stone and the cord's frayed end lying on it.
func _whirl(w: float, d: float) -> void:
	var radius: float = minf(w,d)*0.5
	var still: bool = data.get("calm",false)
	var turning: Node3D = root if still else Node3D.new()
	if not still:
		root.add_child(turning)
	if data.get("traces",false):
		const Vortex = preload("res://presentation/voxel/props/voxel_vortex.gd")
		Vortex.new().build(root,turning,ambience,radius,data)
	else:
		var worn: String = String(data.get("worn","f6f2e6"))
		for i: int in 14:
			var a: float = i*TAU/14.0
			s.tilted_box(root,Vector3(cos(a)*radius*0.9,0.015,sin(a)*radius*0.9),Vector3(radius*0.46,0.03,0.16),worn,Vector3(0,-a,0))
	if still:
		s.tilted_box(root,Vector3(radius*0.3,0.04,-radius*0.2),Vector3(0.42,0.03,0.05),String(data.get("wrap","e8a888")),Vector3(0,0.6,0))
		return
	var mist: Array = _colors("colors",["eef2f4","e2e8ec","f8fafa"])
	var rings: int = 0 if data.get("traces",false) else int(data.get("rings",11))
	for ring: int in rings:
		var r: float = radius*(0.45+ring*0.09)
		var y: float = 0.25+ring*0.42
		for j: int in 7:
			var a: float = j*TAU/7.0+ring*0.55
			s.tilted_box(turning,Vector3(cos(a)*r,y,sin(a)*r),Vector3(r*0.75,0.1,0.14),_pick(mist)+":mist",Vector3(0,-a-PI/2,0.18))
	var sword := Node3D.new()
	sword.position = Vector3(0,1.9,0)
	# At the change of stage props the reach can take this very blade by its wrapped grip.
	sword.name = "Takeable"
	sword.set_meta(&"grip", Vector3(0,0.36,0))
	root.add_child(sword)
	var blade: String = String(data.get("blade","f4f6f8:glow"))
	s.box(sword,Vector3(0,-0.55,0),Vector3(0.1,1.3,0.035),blade)
	s.box(sword,Vector3(0,-1.25,0),Vector3(0.05,0.14,0.03),blade)
	s.box(sword,Vector3(0,0.13,0),Vector3(0.34,0.05,0.07),String(data.get("guard","c8b890")))
	s.box(sword,Vector3(0,0.36,0),Vector3(0.06,0.4,0.06),String(data.get("wrap","e8a888")))
	s.box(sword,Vector3(0,0.6,0),Vector3(0.09,0.08,0.09),blade)
	var light := OmniLight3D.new()
	light.position = Vector3(0,1.8,0)
	light.light_color = Color(String(data.get("light","eef4ff")))
	light.omni_range = float(data.get("range",5.0))
	light.set_meta("day_energy",float(data.get("day",0.8)))
	light.set_meta("night_energy",float(data.get("night",2.0)))
	root.add_child(light)
	if ambience != null:
		ambience.spin(turning,float(data.get("speed",1.4)))
		ambience.spin(sword,float(data.get("speed",1.4))*2.2)

## Flat-topped sandstone outliers. The hard beds overhang long, softer
## ribs. Step adjacent ribs down in groups so the joint lines persist
## through the colour bands without making a second flight of stairs.
func _mesa(w: float, d: float) -> void:
	var layers: Array = data["colors"]
	var h: float = data["height"]
	var beds := maxi(5, ceili(h / 0.64))
	var rise := h / beds
	var stone := Shapes.spot_rng(root.position, 507)
	var width := w / 9.0
	for i: int in range(-4, 5):
		var outer := absi(i) >= 3
		var crest := beds - stone.randi_range(2, 5) if outer else beds - stone.randi_range(0, 1)
		var rake := stone.randf_range(0.18, 0.42)
		var front := d * stone.randf_range(0.73, 1.0) * (0.68 if outer else 1.0)
		var z := d * (sin(i * 1.3) * 0.095 + i * 0.021)
		var shade := stone.randf_range(0.0, 0.14)
		for course: int in crest:
			var cap := course == crest - 1
			var ledge := cap or course % 5 == 2
			var step := float(course) / beds
			var depth := front * (1.0 - step * rake) + (0.21 if ledge else 0.0)
			var at := Vector3(width * i, rise * (course + 0.5), z)
			var tint := Color(String(layers[course % layers.size()]))
			tint = tint.darkened(0.38 * (1.0 - step) + shade)
			if ledge:
				tint = tint.lightened(0.08)
			s.box(root, at, Vector3(width, rise, depth), Shapes.tinted(tint.to_html(false), stone, 0.052))
			if not cap:
				continue
			# Patches of the hard cap remain as small, fractured stacks.
			for end: float in [-1.0, 1.0]:
				var tiers := stone.randi_range(0, 3)
				var top := at + Vector3(0, rise * 0.5, end * depth * 0.32)
				for tier: int in tiers:
					var extent := Vector3(width * 0.82, rise * 0.38, depth * 0.25) * (1.0 - 0.23 * tier)
					s.box(root, top + Vector3.UP * extent.y * 0.5, extent, Shapes.tinted(tint.to_html(false), stone, 0.082))
					top.y += extent.y


## A far peak seen across the valleys (wpath4.c: 西面山顶上竖立在虹台中央的「擎天柱」): a main
## summit and two shoulders of stepped rock in the blue of distance (`colors`; `haze`: seen
## through), rising `height` units from below the ground, a white stone terrace on its top
## (`platform`: 虹台), a tall pillar in the terrace's middle (`pillar`: its height), or a white
## tower of storeys on its summit (`tower`: ladder2.c 山顶上矗立著一座雄伟的白色楼阁).
func _far_peak(w: float, d: float) -> void:
	if data.get("mesa", false):
		_mesa(w, d)
		return
	if data.get("stratified",false):
		preload("res://presentation/voxel/props/voxel_mist_banks.gd").ridge(s,root,data,w,d)
		return
	if data.get("receding",false):
		preload("res://presentation/voxel/props/voxel_cloudscape.gd").ridge(root,ambience if data.get("drift",true) else null,data,w,d)
		return
	var haze: String = ":haze" if data.get("haze",false) else ""
	var slopes: Array = _colors("colors",["9fb1bb","a9bac3","b4c4cc","95a7b2"])
	var height: float = float(data.get("height",9.0))
	var radius: float = minf(w,d)/2
	var summit: float = 0.0
	for shoulder: Array in [[0.0,0.0,1.0],[-0.5,0.2,0.6],[0.48,-0.15,0.72]]:
		var top: float = height*float(shoulder[2])
		var r: float = radius*(0.5+0.5*float(shoulder[2]))
		var tiers: int = ceili(top/0.8)
		for tier: int in tiers:
			var t: float = float(tier)/tiers
			var rr: float = r*(1.0-t*0.84)
			var at := Vector3(float(shoulder[0])*radius+sin(tier*1.7+top)*rr*0.12,-1.0+tier*0.8+0.4,float(shoulder[1])*radius+cos(tier*1.3)*rr*0.1)
			var rock: String = _pick(slopes)
			if data.get("shelves",false):
				# Leaning stacks of sandstone. Keep a broad shoulder below the
				# crown and pick out the exposed caps of the projecting shelves.
				var slab := Vector3(rr*1.56,0.94,rr*1.26)
				var seed_value := Shapes.place_seed(tier,roundi(height*10),roundi(top*10))
				var yaw: float = 0.24*sin(float(seed_value%51))
				var ledge := Color(rock).lightened(0.13).to_html(false)
				s.shard(root,at,slab,rock+haze,seed_value,yaw)
				s.shard(root,at+Vector3.UP*0.46,slab*Vector3(1.04,0.15,1.06),ledge+haze,seed_value,yaw)
				for k: int in 3:
					var a: float = k*2.1+t*1.6+top
					var off := Vector3(cos(a)*0.66,-0.12,sin(a)*0.55)*rr
					s.shard(root,at+off,Vector3(rr*0.49,1.15,rr*0.42),rock+haze,k+tier,a)
			else:
				s.box(root,at,Vector3(rr*1.5,0.8,rr*1.2),rock+haze)
		if shoulder[2] == 1.0:
			summit = -1.0+tiers*0.8
	if data.get("platform",false):
		var top: float = radius*0.36
		s.box(root,Vector3(0,summit+0.15,0),Vector3(top*2.0,0.3,top*1.7),"dcd8cc"+haze)
		for i: int in 10:
			var a: float = i*TAU/10.0
			s.box(root,Vector3(cos(a)*top,summit+0.5,sin(a)*top*0.85),Vector3(0.2,0.5,0.2),"e8e4d8"+haze)
	if data.has("pillar"):
		var tall: float = float(data["pillar"])
		s.box(root,Vector3(0,summit+0.3+tall/2,0),Vector3(0.7,tall,0.7),"ece8dc"+haze)
		s.box(root,Vector3(0,summit+0.35+tall,0),Vector3(1.0,0.3,1.0),"d8c48a"+haze)
	if data.has("tower"):
		# A white tower of storeys on the summit (`tower`: storeys), each eave dark against
		# the white walls, a gilt point on top: seen far off, above the clouds.
		var storeys: int = int(data["tower"])
		if data.get("tiered", false):
			_tiered_tower(summit, radius, storeys, haze)
			return
		var span: float = radius*0.42
		var y: float = summit+0.2
		s.box(root,Vector3(0,y,0),Vector3(span*2.4,0.4,span*2.2),"d8d4c8"+haze)
		for storey: int in storeys:
			var side: float = span*(1.6-storey*0.28)
			s.box(root,Vector3(0,y+0.2+0.75,0),Vector3(side,1.5,side*0.9),"f2efe6"+haze)
			s.box(root,Vector3(0,y+0.2+1.0,side*0.46),Vector3(side*0.3,0.5,0.02),"8a6a4a"+haze)
			s.box(root,Vector3(0,y+0.2+1.6,0),Vector3(side+0.7,0.22,side*0.9+0.7),String(data.get("eaves","4a5458"))+haze)
			y += 1.8
		s.box(root,Vector3(0,y+0.4,0),Vector3(0.22,0.8,0.22),"d8c48a"+haze)

## Seen from the facing ridge. Break the sky line with an open gallery,
## shallow tiled skirts on each floor and a much steeper crown.
func _tiered_tower(y: float, radius: float, floors: int, haze: String) -> void:
	var roof := String(data.get("eaves", "384e58"))
	var ridge := Color(roof).lightened(0.16).to_html(false) + haze
	var rock: Array = _colors("colors", ["65808a", "536b78"])
	var plinth := radius * 0.88
	# Stepped buttresses fan out below the plinth. Wind-bent pines cling
	# to the few shelves that break through the mist.
	for k: int in 7:
		var width := plinth * (0.91 + k * 0.117)
		var foot := Vector3(0, y - 0.42 - k * 0.81, 0)
		s.box(root, foot, Vector3(width, 0.87, width * 0.93), _pick(rock) + haze)
		for j: int in 5:
			var a := j * TAU / 5.0 + 0.34
			var spur := Vector3(cos(a), 0, sin(a)) * width * 0.5
			var at := foot + spur + Vector3.UP * (0.12 * sin(k * 2.6 + j))
			var thick := 0.18 * width + 0.11 * cos(j * 2.0 + k)
			s.box(root, at, Vector3(thick, 1.22, thick * 1.4), _pick(rock) + haze)
			if (j * 2 + k) % 6 != 1:
				continue
			var base := at + spur.normalized() * thick * 0.4
			s.box(root, base + Vector3.UP * 0.97, Vector3(0.114, 0.95, 0.114), "44504e" + haze)
			for tip: int in 3:
				var bough := base + Vector3.UP * (1.02 + tip * 0.22) + spur.normalized() * (0.42 - tip * 0.17)
				s.box(root, bough, Vector3(0.94 - tip * 0.23, 0.31, 0.86 - tip * 0.17), ("3f6b60" if tip else "2c5053") + haze)
	s.box(root, Vector3(0, y + 0.08, 0), Vector3(plinth + 0.22, 0.16, plinth + 0.22), "d1d0c6" + haze)
	y += 0.16
	for floor_index: int in floors:
		var half := plinth * 0.33 * pow(0.86, floor_index)
		var top := floor_index == floors - 1
		s.box(root, Vector3(0, y + 0.59, 0), Vector3(half * 2, 1.18, half * 2), "e8ebdc" + haze)
		for out: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
			var across := Vector3(-out.z, 0, out.x)
			var wall := out * half + Vector3.UP * (y + 0.61)
			var rail := wall + out * 0.27 - Vector3.UP * 0.45
			s.box(root, wall, across.abs() * half * 1.53 + Vector3(0.04, 0.52, 0.04), "686054" + haze)
			for i: int in range(-1, 2):
				s.window(root, wall + out * 0.028 + across * i * half * 0.46, across.abs() * half * 0.28 + Vector3(0.02, 0.38, 0.02))
			s.box(root, rail, across.abs() * (half * 2 + 0.5) + Vector3(0.06, 0.06, 0.06), "f7ead1" + haze)
			for i: int in range(-2, 2):
				s.box(root, rail + across * i * (half + 0.27) * 0.5, Vector3(0.074, 0.36, 0.074), "dcdad0" + haze)
		y += 1.17
		var courses := 7 if top else 4
		for k: int in courses:
			var lip := half + 0.53 - (half + (0.41 if top else -0.16)) * k / (courses - 1)
			var h := 0.1 + 0.022 * k
			s.box(root, Vector3(0, y + h * 0.5, 0), Vector3(lip * 2, h, lip * 2), roof + haze)
			for sx: int in [-1, 1]:
				for sz: int in [-1, 1]:
					var corner := Vector3(sx, 0, sz) * (lip - 0.05)
					s.box(root, corner + Vector3.UP * (y + h), Vector3(0.24, 0.23 if k == 0 else 0.115, 0.24), ridge)
			y += h
		if not top:
			s.box(root, Vector3(0, y, 0), Vector3(half * 2 + 0.62, 0.12, half * 2 + 0.62), "ced4c6" + haze)
	for k: int in 5:
		var width := 0.32 - k * 0.065
		s.box(root, Vector3(0, y + k * 0.15 + 0.075, 0), Vector3(width, 0.15, width), "e3bc70" + haze)

## 葬剑: swords driven point-down into the earth (`count`), leaning, the blades rusted, a faded
## tassel on a hilt here and there.
func _stuck_swords(w: float, d: float) -> void:
	var steel: Array = _colors("colors",["8a8e8a","7d6a58","9a9e98","6e5a48"])
	for i: int in int(data.get("count",5)):
		var at := Vector3(rng.randf_range(-0.42,0.42)*w,-0.1,rng.randf_range(-0.42,0.42)*d)
		s.frame = Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.3,0.3),rng.randf()*TAU,rng.randf_range(-0.3,0.3))),at)
		s.box(root,Vector3(0,0.42,0),Vector3(0.07,0.84,0.025),_pick(steel))
		s.box(root,Vector3(0,0.86,0),Vector3(0.26,0.05,0.07),"6a5a3a")
		s.box(root,Vector3(0,1.0,0),Vector3(0.05,0.24,0.05),"3f2c22")
		s.box(root,Vector3(0,1.14,0),Vector3(0.08,0.06,0.08),"8a7a4a")
		if i%3==0:
			s.box(root,Vector3(0.03,0.96,0.04),Vector3(0.04,0.22,0.03),String(data.get("tassel","8a3a30")))
	s.frame = Transform3D.IDENTITY

## 火光冲天 (eight5.c): fire standing up out of scorched ground, tongues of several heights
## jumping, embers glowing in the black, its light wavering over everything near (`height`
## of the tallest tongue, `count` of tongues).
## A thatched roof after a fire (第八章 B, DECISIONS「舞台道具」: the farmwife's house the night the
## 鬼卒 came): drawn over the standing house at its `height`, a charred gable of what straw is left
## (`rise` to the ridge, `ridge` "x" along the width or "z"), holes burnt through it, the blackened
## rafters standing out of them, soot down the eaves and ash heaped at the foot. `colors`: the char.
func _burnt_roof(w: float, d: float) -> void:
	var char_colors: Array = _colors("colors",["322724","43362f","503929","2b2424","594842"])
	# `lift`: a little above the house's own thatch, so the char shows over it, not inside it.
	var eave := float(data.get("height", 2.9))
	var base := eave + float(data.get("lift", 0.35))
	var rise: float = float(data.get("rise",1.6))
	var along_x: bool = String(data.get("ridge","x")) == "x"
	var span: float = d if along_x else w
	var length: float = w if along_x else d
	# Lay the cinders in broken courses. The wind took more of one
	# slope, leaving an irregular rim of brown straw around each scar.
	var saved := s.frame
	if not along_x:
		s.frame = saved * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3.ZERO)
	var rows := maxi(4, roundi(span / 0.8))
	var cols := maxi(4, roundi(length / 0.43))
	var dx := length / cols
	var dz := span / (2 * rows)
	for side: float in [-1.0, 1.0]:
		for row: int in rows:
			var t := float(row) / (rows - 1)
			var z := side * (rows - row - 0.5) * dz
			for col: int in cols:
				var x := (col + 0.5) * dx - length * 0.5
				var mark := Shapes.place_seed(col, row, int(side))
				var plume := (x / length + 0.07 * side) * 7.0 + t * 0.58
				var burn := t + 0.38 * cos(plume) - 0.23 * sin(2.5 * plume) + 0.041 * (mark % 9)
				if burn < 0.02:
					continue
				var dry := s.color(char_colors[mark % char_colors.size()])
				var cinder := Color("976038").lerp(dry, smoothstep(0.0, 0.65, burn))
				var at := Vector3(x, base + rise * t, z)
				s.box(root, at + Vector3.DOWN * 0.08, Vector3(dx, 0.27, dz), cinder.to_html(false))
				if row == 0 and burn > 0.27:
					# Scorched ends hang under the same patches as the cinders above.
					var drop := 0.13 + 0.045 * (mark % 4)
					var tip := Vector3(x, eave + 0.15 - drop * 0.5, side * (span * 0.5 + 0.46))
					s.box(root, tip, Vector3(dx * 0.92, drop, 0.157), cinder.darkened(0.12).to_html(false))
				# Blackened spars stand proud of the ash. Short broken
				# fibres catch the light between them.
				if col % 4 == 1 and burn > 0.38 and mark % 5 != 0:
					s.box(root, at + Vector3.UP * 0.08, Vector3(0.13, 0.204, dz + 0.02), "292323")
				elif mark % 4 != 1:
					var ash := cinder.lightened(0.05 + 0.047 * (mark % 5))
					s.box(root, at + Vector3((mark % 3 - 1) * 0.11, 0.064, side * 0.055), Vector3(0.127, 0.084, dz * 0.86), ash.to_html(false))
	for i: int in cols:
		var at := Vector3((i + 0.5) * dx - length * 0.5, base + rise + 0.084, 0)
		s.box(root, at, Vector3(dx, 0.214, 0.84), char_colors[i % char_colors.size()])
		if i % 4 != 2:
			s.box(root, at + Vector3.UP * 0.104, Vector3(dx, 0.24, 0.45), "352623")
	s.frame = saved
	# Ash at the foot.
	for heap: int in 6:
		s.box(root,Vector3(rng.randf_range(-0.45,0.45)*w,0.08,rng.randf_range(-0.45,0.45)*d),Vector3(rng.randf_range(0.5,1.1),0.16,rng.randf_range(0.4,0.9)),_pick(["2a2420","3a3430","1e1a18"]))


func _flames(w: float, d: float) -> void:
	var tall: float = float(data.get("height",2.4))
	var wildfire := bool(data.get("wildfire", false))
	if wildfire:
		var ash := Shapes.spot_rng(root.position, 14)
		for i: int in 17:
			var angle := i * 2.4
			var at := Vector3(cos(angle) * w, 0, sin(angle) * d) * ash.randf_range(0.14, 0.47)
			var size := Vector3(w, 0.51, d) * ash.randf_range(0.13, 0.25)
			s.shard(root, at + Vector3.UP * 0.04, size, ["38232a", "bb3116:glow", "231e22"][i % 3], i % 3, angle)
		var fire := preload("res://presentation/voxel/props/voxel_wildfire.gd").new()
		root.add_child(fire)
		fire.build(ambience, Vector3(w, tall, d), int(data.get("count", 8)), _colors("colors", ["ef3b0d", "ff9617", "fff0a4"]))
	else:
		s.box(root,Vector3(0,0.02,0),Vector3(w*0.9,0.04,d*0.9),"1f1a17")
		for ember: int in 9:
			s.box(root,Vector3(rng.randf_range(-0.4,0.4)*w,0.05,rng.randf_range(-0.4,0.4)*d),Vector3(0.16,0.05,0.12),_pick(["d4562c:glow","e8873a:glow","9e3a22:glow"]))
		# `colors`: the tongues' three colours, base to tip (终章 B: 侮天鬼's black flame over the 封坛).
		var tongues: Array = _colors("colors",["e8622f:glow","ffa24a:glow","ffe09a:glow"])
		for tongue: int in int(data.get("count",8)):
			var flame := Node3D.new()
			flame.position = Vector3(rng.randf_range(-0.35,0.35)*w,0.04,rng.randf_range(-0.35,0.35)*d)
			flame.set_meta("light_fixture",true)
			root.add_child(flame)
			var h: float = tall*rng.randf_range(0.35,1.0)
			s.box(flame,Vector3(0,h*0.3,0),Vector3(0.34,h*0.6,0.34),String(tongues[0]))
			s.box(flame,Vector3(0,h*0.62,0),Vector3(0.22,h*0.5,0.22),String(tongues[1]))
			s.box(flame,Vector3(0,h*0.9,0),Vector3(0.1,h*0.28,0.1),String(tongues[2]))
			if ambience != null:
				ambience.flame(flame)
	var light := OmniLight3D.new()
	light.position = Vector3(0,tall*0.6,0)
	light.light_color = Color(String(data.get("glow","ff8a3d")))
	light.omni_range = float(data.get("range",8.0))
	light.set_meta("day_energy",float(data.get("day",1.8)))
	light.set_meta("night_energy",3.2)
	light.set_meta("flicker",0.22)
	root.add_child(light)
	if ambience != null:
		if wildfire:
			ambience.smoke(root, Vector3(0, tall * 0.81, 0), "542f27", 4, 0.24)
		else:
			ambience.smoke(root,Vector3(0,tall,0),"4a3a32",5,0.4)

## 采石场的石壁 (field1.c): broad cuts follow the beds of the rock. Cut back
## the top of the face first so each ledge still supports the one above it.
## The working edge faces +z. The benches stay on the blocked rock.
func _quarry_face(w: float, d: float) -> void:
	var fresh: Array = _colors("colors",["919e94","a3aaa1","879181","b4b7a8"])
	var steps := maxi(1,int(data.get("steps",3)))
	var rise := float(data.get("rise",0.9))
	var ledge := d/steps
	var cuts := maxi(3,roundi(w/1.65))
	var local := Shapes.spot_rng(root.position)
	for step: int in steps:
		var left := -w/2
		for cut: int in cuts:
			var right := w/2 if cut==cuts-1 else ((cut+1+local.randf_range(-0.23,0.23))/cuts-0.5)*w
			var width := right-left
			var x := (left+right)*0.5
			left = right
			# Blocks already lifted out of the crown. In the middle of
			# the face the stone is pale from the pick, green-grey at the ends.
			if step==steps-1 and steps>1 and (cut==0 or cut==cuts-2 or cut==2):
				continue
			var old := cut==0 or cut==cuts-1
			var stone := Color(String(fresh[local.randi_range(0,fresh.size()-1)]))
			if old:
				stone = stone.lerp(Color("4b5a45"),0.55)
			# Keep the unworked ends high. The next cut starts inside
			# this one, so the uneven lips still meet underneath.
			var h := rise*(1.0+local.randf_range(0.0,0.55 if old or step==steps-1 else 0.19))
			var loose := step==0 and cut==cuts-2
			var depth := d-(step+(0.97 if loose else local.randf_range(0.13,0.65)))*ledge
			var z := depth-d/2
			var at := Vector3(x,step*rise+h,z)
			s.box(root,at-Vector3(0,h/2,depth/2),Vector3(width,h,depth),stone.to_html(false))
			# A darker joint and the flake above it, picked away in steps.
			var joint := at-Vector3.UP*h*local.randf_range(0.64,0.87)
			var flake := local.randf_range(0.26,0.73)
			s.box(root,joint,Vector3(width,rise*0.083,0.035),stone.darkened(0.2).to_html(false))
			s.box(root,joint+Vector3(width*(flake-1)*0.5,rise*0.09,0),Vector3(width*flake,rise*0.09,0.063),stone.lightened(0.19).to_html(false))
			if old:
				for i: int in 3:
					var moss := at+Vector3(width*(i-1)*0.24,0,local.randf_range(0.0,0.028))
					var length := h*local.randf_range(0.12,0.61)
					s.box(root,moss-Vector3.UP*length/2,Vector3(width*0.22,length,0.065),"52633e")
					s.box(root,moss-Vector3.BACK*ledge*0.09,Vector3(width*0.22,local.randf_range(0.06,0.17),ledge*0.29),"788546")
			elif loose:
				# A slab has tipped forward out of its bed.
				var slab := Vector3(x,h*0.34,z+ledge*0.45)
				s.tilted_box(root,slab,Vector3(width*0.76,h*0.7,ledge*0.68),"a9b3a8",Vector3(0.17,0.04,-0.09))
			elif (step==0 and cut==1) or (step==steps-1 and cut==cuts-3):
				_split_line(at,width,h,ledge)
			elif local.randf()<0.75:
				# Paired pick strokes trail off down a newly dressed face.
				var strokes := local.randi_range(3,6)
				var start := local.randf_range(-0.43,-0.08)
				for i: int in strokes:
					var p := at+Vector3(width*(start+i*0.1),-h*local.randf_range(0.23,0.45),0)
					var mark := h*local.randf_range(0.10,0.36)
					s.box(root,p,Vector3(0.048,mark,0.046),stone.darkened(0.22).to_html(false))
					s.box(root,p+Vector3(0.025,-mark/2,0),Vector3(0.081,0.047,0.056),stone.lightened(0.28).to_html(false))
			if step==steps-1 and cut==1 and cuts>=5:
				_quarry_plumb(at,d)
			if step==0:
				# Chips pile up against the foot of each cut, leaving the yard clear.
				for i: int in 4:
					var chip := Vector3(x+local.randf_range(-0.45,0.45)*width,0.05,d/2+local.randf_range(-0.06,0.08))
					s.tilted_box(root,chip,Vector3(local.randf_range(0.08,0.23),0.09,0.13),stone.to_html(false),Vector3(0,local.randf()*TAU,0.24))

## 铁楔: a thin split joins the sockets. Iron wedges are driven in
## progressively deeper, with the struck metal bright across their heads.
func _split_line(at: Vector3, width: float, rise: float, ledge: float) -> void:
	var origin := at-Vector3.BACK*ledge*0.18
	s.box(root,origin,Vector3(width*0.94,0.021,0.042),"514c3e")
	var holes := maxi(2,roundi(width/0.31))
	for i: int in holes:
		var hit := origin+Vector3.RIGHT*width*((i+0.5)/holes-0.5)
		s.box(root,hit,Vector3(0.15,0.034,0.12),"413b33")
		if i<holes-1:
			var height := 0.075+0.17*i/holes
			s.box(root,hit+Vector3.UP*height/2,Vector3(0.082,height,0.085),"623f29")
			s.box(root,hit+Vector3.UP*height,Vector3(0.113,0.064,0.114),"343337")
			s.box(root,hit+Vector3.UP*(height+0.035),Vector3(0.092,0.019,0.095),"a69e85")
		else:
			s.box(root,hit+Vector3.BACK*ledge*0.09,Vector3(0.047,0.025,ledge*0.18),"524c3c")
			for j: int in 4:
				var crack := hit+Vector3(-j*0.055,-rise*(j+0.5)*0.15,ledge*0.18)
				s.box(root,crack,Vector3(0.076,0.15*rise,0.035),"534f47")

## A mason's plumb line pinned over the cut to check the vertical.
func _quarry_plumb(at: Vector3, d: float) -> void:
	var reach := d/2-at.z+0.17
	s.box(root,at+Vector3(0,0.066,reach*0.5-0.10),Vector3(0.14,0.132,reach+0.24),"795134")
	s.box(root,at+Vector3(0,0.13,-0.11),Vector3(0.34,0.24,0.16),"4a4840")
	var line := Node3D.new()
	line.name = "PlumbLine"
	line.position = at+Vector3(0,0.066,reach-0.06)
	root.add_child(line)
	var length := at.y*0.74
	s.box(line,Vector3.DOWN*length/2,Vector3(0.034,length,0.034),"e6bf7b")
	for i: int in 3:
		s.box(root,line.position+Vector3.BACK*(i-1)*0.047,Vector3(0.165,0.155,0.032),"ca9556")
	var end := Vector3.DOWN*length
	s.box(line,end+Vector3.UP*0.11,Vector3(0.086,0.16,0.081),"b44528")
	for i: int in 3:
		var width := 0.19-i*0.055
		s.box(line,end+Vector3.DOWN*i*0.084,Vector3(width,0.084,width),"453d34" if i!=1 else "af854e")
	if ambience!=null:
		ambience.sway(line,at.x,0.021)

## 八卦古阵 (entrance.c: 洞口上方似乎刻着一副图): the eight trigrams carved round a 太极 in a
## disc cut into the rock face, the paint long faded (`height` of its centre, `radius`).
func _bagua() -> void:
	if data.get("floor", false) and data.has("inlay"):
		preload("res://presentation/voxel/props/voxel_finery.gd").trigrams(s, root, data)
		return
	var y: float = float(data.get("height",2.6))
	if data.get("floor",false):
		# latemoon8.c: 地板上隐约看到一幅先天八卦图 — the same disc laid flat in the floor, face up.
		var disc := Node3D.new()
		disc.position.y = 0.01
		disc.rotation.x = -PI/2
		root.add_child(disc)
		if s.merged.has(root):
			s.merge(disc,s.merged[root])
		root = disc
		y = 0.0
	var r: float = float(data.get("radius",0.8))
	var stone: String = String(data.get("stone","6d6c62"))
	var paint: String = String(data.get("paint","b8a46a"))
	if data.get("incised",false):
		RockCleft.new(s,root).carving(y,r,stone,paint)
		return
	s.box(root,Vector3(0,y,0),Vector3(r*2.1,r*2.1,0.06),stone)
	for side: int in 8:
		var a: float = side*TAU/8.0
		var at := Vector3(cos(a)*r*0.78,y+sin(a)*r*0.78,0.05)
		var bars := Node3D.new()
		bars.position = at
		bars.rotation.z = a+PI/2
		root.add_child(bars)
		if s.merged.has(root):
			s.merge(bars,s.merged[root])
		for line: int in 3:
			# A trigram: three lines, broken (yin) or whole (yang) by the trigram's bits.
			var whole: bool = (side >> line) & 1 == 1
			var ly: float = (line-1)*0.1
			if whole:
				s.box(bars,Vector3(0,ly,0),Vector3(r*0.42,0.05,0.03),paint)
			else:
				for half: float in [-1.0,1.0]:
					s.box(bars,Vector3(half*r*0.13,ly,0),Vector3(r*0.17,0.05,0.03),paint)
	# 太极: a dark and a pale half, each with the other's eye.
	s.box(root,Vector3(-r*0.13,y,0.05),Vector3(r*0.26,r*0.5,0.03),"2e2c28")
	s.box(root,Vector3(r*0.13,y,0.05),Vector3(r*0.26,r*0.5,0.03),"d9cfb0")
	s.box(root,Vector3(-r*0.13,y+r*0.12,0.07),Vector3(0.06,0.06,0.02),"d9cfb0")
	s.box(root,Vector3(r*0.13,y-r*0.12,0.07),Vector3(0.06,0.06,0.02),"2e2c28")

## 铁门 (canyon5.c: 两片诺大的铁门, 它是上下开合的, 现在已经高高的抬起): the pass's great iron gate
## raised over the way — a leaf of rusted plates and bars, spikes along its foot, hauled up on
## chains over the piers' heads (`raised`: how high its foot hangs, `height` of the piers; `iron`
## the leaf's colours). Spans the box's width; blocks nothing. The stone piers it hangs between are
## the layout's blocked boxes with a `gate_pier` look (`piers`: draw them here as well).
func _iron_gate(w: float, d: float) -> void:
	var iron: Array = _colors("iron",["3a3633","48423d","2f2b28","5a4a3a"])
	var raised: float = float(data.get("raised",2.6))
	var height: float = float(data.get("height",5.2))
	var deep: float = maxf(d,0.8)
	if data.get("piers",false):
		for side: float in [-1.0,1.0]:
			var pier := Node3D.new()
			pier.position = Vector3(side*(w/2-0.35),0,0)
			root.add_child(pier)
			if s.merged.has(root):
				s.merge(pier,s.merged[root])
			_pier_at(pier,0.7,deep,height,_colors("posts",["8a7a5a","9a8864","7a6a4e"]),String(iron[0]),int(side))
	var span: float = w-1.4
	s.box(root,Vector3(0,height+0.3,0),Vector3(w,0.4,deep*0.9),String(iron[1]))
	if data.has("standards"):
		_gate_standards(w,deep,height,raised,data["standards"])
	if data.has("hoist"):
		_eyes[String(data["hoist"])] = GateHoist.new(s, root).gate(w, deep, raised, height, iron)
		return
	# The leaf: plates riveted in rows, bars across, spikes along its foot.
	var leaf_h: float = height-raised+0.2
	var cols: int = maxi(2,ceili(span/0.6))
	for row: int in ceili(leaf_h/0.5):
		var y: float = minf(raised+row*0.5+0.25,height-0.05)
		for col: int in cols:
			var x: float = -span/2+(col+0.5)*span/cols
			s.box(root,Vector3(x,y,0),Vector3(span/cols-0.03,0.47,0.12),String(iron[(row*3+col)%iron.size()]))
			if (row+col)%2==0:
				s.box(root,Vector3(x,y,0.08),Vector3(0.06,0.06,0.04),"6a5a48")
	for bar: float in [0.3,0.55,0.8]:
		s.box(root,Vector3(0,raised+leaf_h*bar,0.1),Vector3(span,0.14,0.08),String(iron[2]))
	for spike: int in ceili(span/0.35):
		var x: float = -span/2+0.17+spike*0.35
		s.box(root,Vector3(x,raised-0.22,0),Vector3(0.08,0.44,0.08),String(iron[2]))
		s.box(root,Vector3(x,raised-0.5,0),Vector3(0.05,0.14,0.05),"7a6a58")
	# Chains from the leaf's top corners over the piers' heads.
	for side: float in [-1.0,1.0]:
		for link: int in 12:
			var t: float = float(link)/12.0
			var at := Vector3(side*(span/2-0.2+t*0.5),height-t*0.3,0.2+t*0.1)
			s.box(root,at,Vector3(0.06,0.12,0.04) if link%2 else Vector3(0.05,0.08,0.07),"4a4642")

## A pair of sun devices in old brass. The dyed streamers ride the wind at
## the head of the gate. Their poles and caged lights sit on the lintel.
func _gate_standards(w: float, deep: float, high: float, raised: float, dyes: Array) -> void:
	var cloth := Color(String(dyes[0]))
	var gold := String(dyes[1])
	var lintel := Vector3.UP*(high+0.54)
	s.box(root,lintel,Vector3(w+0.23,0.12,deep+0.08),"692f23")
	s.box(root,lintel+Vector3.UP*0.09,Vector3(w+0.4,0.09,deep+0.2),"383338")
	if data.has("hoist"):
		GateHoist.cover(s, root, lintel + Vector3.UP * 0.135, w + 0.31, deep + 0.16)
	for side: float in [-1.0,1.0]:
		var post := lintel+Vector3.RIGHT*side*(w*0.5-0.41)
		s.box(root,post+Vector3.UP*1.58,Vector3(0.09,3.16,0.09),"4a3025")
		s.box(root,post+Vector3.UP*3.12,Vector3(0.18,0.26,0.18),gold)
		for j: int in 5:
			var ribbon := Node3D.new()
			ribbon.position = post+Vector3.UP*(2.88-j*0.21)
			root.add_child(ribbon)
			var length: float = [2.23,1.71,1.43,1.74,2.44][j]
			var dye: String = cloth.darkened(j*0.032).to_html(false)
			for k: int in 9:
				var u: float = (k+0.5)/9.0
				var p := Vector3(u*length,-u*u*0.26,sin(u*7.6)*0.095)
				var accent: bool = k==0 or (k==4-absi(j-2) and j>0 and j<4)
				s.tilted_box(ribbon,p,Vector3(length/9+0.036,0.208,0.053),gold if accent else dye,Vector3(0,-cos(u*7.6)*0.31,-u*0.24))
			if ambience != null:
				ambience.flutter(ribbon,0.31*side+j*0.075)
		for front: float in [-1.0,1.0]:
			var badge := Vector3(w*0.173*side,lerpf(raised,high,0.55),front*0.18)
			s.tilted_box(root,badge,Vector3(0.93,0.93,0.064),"793922",Vector3(0,0,PI/4))
			s.box(root,badge+Vector3.BACK*front*0.098,Vector3(0.22,0.22,0.085),gold)
			for j: int in 12:
				var a: float = j*TAU/12
				var stud := badge+Vector3(cos(a)*0.36,sin(a)*0.36,0.062*front)
				s.tilted_box(root,stud,Vector3(0.09,0.19,0.071),gold if j%3==0 else "c88039",Vector3(0,0,a))
		# Lanterns face into the pass and sit outside the opening.
		var hook := post+Vector3(0,-0.45,deep*0.5+0.38)
		if data.has("hoist"):
			# Leave the hauling chain a clear run past the lantern.
			hook.x -= side * 0.384
			GateHoist.cage(s, root, hook)
		s.box(root,hook+Vector3(0,0.44,-0.28),Vector3(0.12,0.11,0.74),"573929")
		s.box(root,hook,Vector3(0.37,0.54,0.37),"ffb351:glow")
		for sign_y: float in [-1.0,1.0]:
			s.box(root,hook+Vector3.UP*(0.31*sign_y),Vector3(0.48,0.087,0.48),"59301c")
		var lamp := OmniLight3D.new()
		lamp.position = hook+Vector3(0,-0.64,0.25)
		lamp.light_color = Color("ff9840")
		lamp.omni_range = 7.2
		lamp.set_meta("day_energy",0.4)
		lamp.set_meta("night_energy",3.4)
		lamp.set_meta("flicker",0.085)
		root.add_child(lamp)

## One of the gate's stone piers (canyon5.c: 两片诺大的铁门 hang between them): squared courses of
## stone, iron-bound, a cap, rust streaked down its face, grit at its foot (`height`, `colors` the
## stone's, `iron` the bands'). A blocked box in the layout; fills the box.
func _gate_pier(w: float, d: float) -> void:
	var height := float(data.get("height",5.6))
	var stone := _colors("colors",["8a7a5a","9a8864","7a6a4e","a89470"])
	var iron := String(data.get("iron","3a3633"))
	if data.has("guide_side"):
		GateHoist.new(s, root).pier(w, d, height, int(data["guide_side"]), stone, iron)
	else:
		_pier_at(root,w,maxf(d,0.8),height,stone,iron,int(root.position.x*3+root.position.z))
	if data.has("rook"):
		const Flock = preload("res://presentation/voxel/props/voxel_grain_sparrows.gd")
		Flock.rook(s,root,ambience,data["rook"],height + 0.3)

func _pier_at(into: Node3D, w: float, deep: float, height: float, stone: Array, iron: String, salt: int) -> void:
	var y: float = 0.0
	var course: int = 0
	while y < height:
		var h: float = minf(0.5,height-y)
		s.shard(into,Vector3(sin(course*1.7+salt)*0.03,y+h/2,0),Vector3(w,h,deep),String(stone[(course+salt)%stone.size()]),course+salt,0.0)
		y += h
		course += 1
	s.box(into,Vector3(0,height+0.15,0),Vector3(w+0.2,0.3,deep+0.2),String(stone[0]))
	for band: float in [1.2,2.8,4.2]:
		if band < height:
			s.box(into,Vector3(0,band,0),Vector3(w+0.08,0.12,deep+0.06),iron)
	s.box(into,Vector3(w*0.25,height*0.4,deep/2+0.01),Vector3(0.1,height*0.6,0.02),"6a4a30")
	s.shard(into,Vector3(-w*0.3,0.08,deep/2+0.3),Vector3(0.5,0.16,0.4),String(stone[1%stone.size()]),salt+5,0.3)

## 绞盘 (canyon6.c: 铁门的后面有个很大的机械装置, 这是个很大的绞盘): the windlass that raises
## the gate — a great drum on iron-bound timber uprights, bars through its axle to heave on,
## the chain wound thick on it and running off up toward the gate (`chain_to`: [dx, dz]
## units, `chain_rise` units it climbs).
func _winch(w: float, d: float) -> void:
	var wood: Array = _colors("colors",["5a4634","6a533d","4b3a2b"])
	var iron: String = String(data.get("iron","3a3633"))
	if data.has("hoist"):
		var drive: Vector3 = root.transform.affine_inverse() * _eyes[String(data["hoist"])]
		GateHoist.new(s, root).winch(w, d, wood, iron, drive)
		return
	s.box(root,Vector3(0,0.1,0),Vector3(w,0.2,d),"7d7262")
	for x: float in [-w/2+0.25,w/2-0.25]:
		s.box(root,Vector3(x,0.8,0),Vector3(0.3,1.4,0.3),_pick(wood))
		s.box(root,Vector3(x,0.8,0),Vector3(0.34,0.12,0.34),iron)
	s.box(root,Vector3(0,1.3,0),Vector3(w-0.2,0.14,0.14),iron)
	var drum := Node3D.new()
	drum.position = Vector3(0,1.3,0)
	root.add_child(drum)
	if s.merged.has(root):
		s.merge(drum,s.merged[root])
	for stave: int in 10:
		var a: float = stave*TAU/10.0
		s.tilted_box(drum,Vector3(0,cos(a)*0.42,sin(a)*0.42),Vector3(w-0.9,0.16,0.28),String(wood[stave%wood.size()]),Vector3(a,0,0))
	for hoop: float in [-0.3,0.3]:
		s.box(drum,Vector3((w-0.9)*hoop,0,0),Vector3(0.1,1.0,1.0),iron)
	for wind: int in 14:
		var a: float = wind*0.9
		s.tilted_box(drum,Vector3(-0.25+wind*0.04,cos(a)*0.5,sin(a)*0.5),Vector3(0.1,0.1,0.14),"4a4642",Vector3(a,0,0))
	for bar: int in 4:
		var a: float = bar*PI/2+0.4
		s.tilted_box(drum,Vector3(w/2-0.55,cos(a)*0.6,sin(a)*0.6),Vector3(0.1,1.3,0.1),String(wood[0]),Vector3(a,0,0))
	# A pawl so the gate hangs where it is; the chain off the drum up toward the gate.
	s.box(root,Vector3(-w/2+0.25,1.75,0.3),Vector3(0.12,0.5,0.12),iron)
	if data.has("rope_to"):
		var target: Vector3 = root.transform.affine_inverse()*_eyes[String(data["rope_to"])]
		var start := Vector3(0,1.72,0)
		for i: int in 15:
			var a: float = i*TAU/15
			s.tilted_box(root,Vector3(0,1.3+cos(a)*0.47,sin(a)*0.47),Vector3(w*0.31,0.13,0.22),"a87742" if i%2 else "ca9857",Vector3(a,0,0))
		_rope(start,target)
		return
	var to: Array = data.get("chain_to",[-0.3,-4.0])
	var climb: float = float(data.get("chain_rise",3.6))
	for link: int in 22:
		var t: float = float(link)/22.0
		s.box(root,Vector3(float(to[0])*t,1.8+climb*t,float(to[1])*t),Vector3(0.06,0.12,0.05) if link%2 else Vector3(0.05,0.08,0.08),"4a4642")
	s.box(root,Vector3(0,0.015,d/2+0.2),Vector3(w*0.8,0.03,0.3),"5a4a3a")

func _rope(start: Vector3, end: Vector3) -> void:
	var steps := ceili(start.distance_to(end)/0.09)
	var step := (end-start)/maxi(1,steps)
	var basis := Basis.looking_at(step,Vector3.RIGHT).scaled_local(Vector3(0.095,0.095,step.length()+0.008))
	for i: int in steps:
		s._instance(root,Transform3D(basis,start+step*(i+0.5)),"c6955c" if i%3 else "956538",s.cube)


## 铁索 (road.c, canyon1.c: 一长条铁索缘山壁而下, 十七、八丈): the long iron chain on the rock
## face, from a stake and ring at its top (`height` units above the prop's footing) down to
## `drop` units below it, its links flat and edge-on by turns, rusted here and there, held to
## the rock by pitons; `face` is how far (units, -z) the rock stands behind the prop.
func _iron_chain(_w: float, _d: float) -> void:
	var top: float = float(data.get("height",0.0))
	var drop: float = float(data.get("drop",0.0))
	var face: float = float(data.get("face",0.0))
	var links: int = int(data.get("links",maxi(8,ceili((top+drop)/0.22))))
	if data.has("anchor"):
		var anchor: Dictionary = data["anchor"]
		var head := Vector3(0,top,face)
		_eyes[String(anchor["eye"])] = root.transform * head
		ChainAnchor.new(s,root).descend(head,drop,links,anchor)
		return
	s.tilted_box(root,Vector3(0,top+0.25,face-0.1),Vector3(0.12,0.5,0.12),"4a4642",Vector3(0.3,0,0))
	s.box(root,Vector3(0,top+0.45,face),Vector3(0.26,0.08,0.26),"3a3633")
	if data.has("eye"):
		var pin := Vector3(0,top+0.42,face)
		_eyes[String(data["eye"])] = root.transform*pin
		_rope(pin,Vector3(0,-drop,face+0.12))
		return
	for i: int in links:
		var t: float = float(i)/links
		var y: float = top-(top+drop)*t
		var sway: float = sin(t*9.0)*0.12*(1.0-absf(t*2-1))
		var at := Vector3(sway,y,face+0.08)
		s.box(root,at,Vector3(0.07,0.22,0.04) if i%2 else Vector3(0.05,0.2,0.09),"3f3b37" if i%5 else "6a4a30")
		if i%9==4:
			s.box(root,Vector3(sway,y,face-0.06),Vector3(0.1,0.1,0.3),"2f2b28")

## 铁栅 (canyon3.c: 军营四周为铁栅所包围; canyon5.c: 铁栅的映满你整双眼眸): the garrison's iron
## palisade — close-set bars with spiked heads, rusting, two rails through them, a stone sill,
## along the box's long side.
func _iron_palisade(w: float, d: float) -> void:
	var iron: Array = _colors("colors",["3a3835","46423e","2e2c2a"])
	var height: float = float(data.get("height",2.6))
	var long: bool = w >= d
	var length: float = maxf(w,d)
	var vary: RandomNumberGenerator = Shapes.spot_rng(root.position)
	s.box(root,Vector3(0,0.12,0),Vector3(w,0.24,d),String(data.get("sill","7d7262")))
	for i: int in maxi(2,ceili(length/0.3)):
		var along: float = -length/2+0.15+i*0.3
		var h: float = height*vary.randf_range(0.92,1.04)
		var at := Vector3(along,0,0) if long else Vector3(0,0,along)
		var tone: String = String(iron[i%iron.size()]) if vary.randf()>0.15 else "6a4a30"
		s.box(root,at+Vector3(0,0.2+h/2,0),Vector3(0.09,h,0.09),tone)
		s.box(root,at+Vector3(0,0.2+h+0.1,0),Vector3(0.05,0.2,0.05),String(iron[2]))
	for rail: float in [0.8,height-0.4]:
		s.box(root,Vector3(0,0.2+rail,0),Vector3(length,0.08,0.14) if long else Vector3(0.14,0.08,length),String(iron[1]))
	if data.has("watch"):
		_watch_posts(length, height, long, data["watch"])


## Reinforced bays in a palisade. The shield straps loop over the upper
## rail and the bird lands on actual iron post caps, clear of the spikes.
func _watch_posts(length: float, h: float, along_x: bool, watch: Dictionary) -> void:
	var frame := Node3D.new()
	frame.name = "WatchPosts"
	frame.rotation.y = -PI / 2.0 if not along_x else 0.0
	root.add_child(frame)
	var bays := maxi(2, roundi(length / 2.25))
	var caps: Array[Vector3] = []
	var shields: Array = watch.get("shields", [])
	var ochre: String = watch["trim"]
	for i: int in bays + 1:
		var foot := Vector3((length - 0.4) * (float(i) / bays - 0.5), 0, 0)
		var top := foot + Vector3.UP * (h + 0.56)
		s.box(frame, foot + Vector3.UP * 0.32, Vector3(0.41,0.64,0.39), "75503b")
		s.box(frame, foot + Vector3.UP * top.y * 0.5, Vector3(0.22,top.y,0.25), "493836")
		for y: float in [0.59, 1.0, h - 0.2, top.y - 0.16]:
			s.box(frame, foot + Vector3.UP * y, Vector3(0.26,0.13,0.31), "293343")
			s.box(frame, foot + Vector3(0,y,0.168), Vector3(0.076,0.067,0.038), ochre)
		s.box(frame, top, Vector3(0.32,0.09,0.34), "987044")
		s.box(frame, top + Vector3.UP * 0.095, Vector3(0.21,0.1,0.23), "434150")
		caps.append(top + Vector3.UP * 0.145)
		if not i in shields or i == bays:
			continue
		var centre := foot + Vector3(0.84,h - 0.92,0.16)
		s.box(frame, centre + Vector3.UP * 0.54, Vector3(0.09,0.48,0.105), "ad6337")
		s.box(frame, centre + Vector3(0,0.78,-0.11), Vector3(0.09,0.047,0.32), "ab7943")
		# Stepped rawhide rim around the painted boards, with a hammered boss.
		for j: int in range(-4,5):
			var height := 0.13 * float([9,9,9,7,5][absi(j)])
			var board := centre + Vector3(j * 0.13,0,0)
			s.box(frame, board, Vector3(0.13,height,0.1), ochre)
			s.box(frame, board + Vector3(0,0,0.057), Vector3(0.124,height - 0.15,0.04), "a43521" if absi(j) == 2 else "3a3940")
		s.box(frame, centre + Vector3(0,0,0.105), Vector3(0.33,0.33,0.095), "251f27")
		s.box(frame, centre + Vector3(0,0,0.166), Vector3(0.2,0.2,0.13), ochre)
	if ambience != null and watch.get("magpie", false):
		const Magpie = preload("res://presentation/voxel/props/voxel_rail_magpie.gd")
		frame.add_child(Magpie.new(s, ambience, caps[bays - 1], caps[0]))

## A tent's centre pole (camp3.c: 由粗略的布料所搭成的小营帐): lashed at three heights, the
## roof's cloth gathered round its head, a hook and a sword belt hung on it (`height`, `cloth`).
func _tent_pole(_w: float, _d: float) -> void:
	var height: float = float(data.get("height",3.1))
	var cloth: String = String(data.get("cloth","8a7a5c"))
	s.tilted_box(root,Vector3(0,height/2,0),Vector3(0.16,height,0.16),"6a5038",Vector3(0,0,0.02))
	s.box(root,Vector3(0,0.06,0),Vector3(0.5,0.12,0.5),"5a4a3a")
	for band: float in [0.9,2.1,height-0.35]:
		s.box(root,Vector3(0,band,0),Vector3(0.22,0.1,0.22),"a08e62")
	s.box(root,Vector3(0,height-0.1,0),Vector3(0.6,0.2,0.6),cloth)
	s.box(root,Vector3(0,height+0.1,0),Vector3(0.3,0.26,0.3),"5a4a3a")
	s.box(root,Vector3(0.14,1.7,0),Vector3(0.2,0.04,0.04),"4a4642")
	s.box(root,Vector3(0.25,1.45,0),Vector3(0.05,0.5,0.08),String(data.get("belt","5a3a28")))

## 镜子 (stone_forest3.c: 北侧奇特的镜子, 镜面反射日光, 强照黄石穿林路): a great oval mirror in a
## bronze frame on a stone foot, its face a pale glare, its light thrown on the ground before
## it and out over the path (`height`; `light`, `range`, `day`, `night`).
func _mirror(w: float, d: float) -> void:
	var height: float = float(data.get("height",3.2))
	if data.has("patina"):
		preload("res://presentation/voxel/props/voxel_sun_mirror.gd").new(s, root, data).build(w, d, height, ambience)
		return
	var bronze: Array = _colors("colors",["7a5a2a","8a6a34","5e4620"])
	s.shard(root,Vector3(0,0.2,0),Vector3(w*0.6,0.4,d*1.2),"8a7a5a",3,0.1)
	s.box(root,Vector3(0,0.55,0),Vector3(0.5,0.3,0.5),String(bronze[2]))
	var rows: int = maxi(3,ceili((height-0.7)/0.3))
	for row: int in rows:
		var t: float = (row+0.5)/rows
		var half: float = w*0.46*sin(t*PI)+0.1
		var y: float = 0.7+row*0.3+0.15
		s.box(root,Vector3(0,y,0),Vector3(half*2+0.2,0.31,0.14),String(bronze[row%bronze.size()]))
		s.box(root,Vector3(0,y,0.05),Vector3(half*2,0.3,0.06),"e8f0f4:glow" if row%3 else "cfe0ea:glow")
	s.shard(root,Vector3(0,0.012,d*0.8),Vector3(w*0.9,0.02,d*1.2),"e0d8b0",5,0.0)
	var light := OmniLight3D.new()
	light.position = Vector3(0,height*0.6,1.0)
	light.light_color = Color(String(data.get("light","fff4d0")))
	light.omni_range = float(data.get("range",9.0))
	light.set_meta("day_energy",float(data.get("day",2.4)))
	light.set_meta("night_energy",float(data.get("night",0.9)))
	root.add_child(light)

## 半圆形的土堆 (road.c): a half-round mound of earth at the path's end, dry tufts on it, stones in
## its skirt, the chain's stake and ring driven into its top (`chain`).
## 毡帐 with the family embroidery on its south-facing flap.
func _yurt(w: float, d: float) -> void:
	preload("res://presentation/voxel/props/voxel_yurt.gd").new().build(s,root,ambience,minf(w,d)*0.5,data)

## 土方 (关北 C, 剧情总纲 §3 第六章 ④ 兵部的工地): a pit dug into the ground, read from above — the
## dark hole in the middle, the spoil thrown up round it in a broken rim (`depth` sets how high it
## stands), benches of earth inside the rim, a ladder leaning in, a basket and a pick left; `lined`
## (the 古冢口): the hole's far side a face of fitted stone with the dark passage mouth in it, its
## lintel above the spoil. Blocks (a layout box).
func _dig_pit(w: float, d: float) -> void:
	var depth: float = float(data.get("depth",1.5))
	if data.has("strata"):
		Excavation.new(s, root).trench(w, d, depth, data["strata"], data.get("lined", false))
		return
	var rim: float = clampf(depth*0.55,0.5,1.3)
	var earth: Array = _colors("colors",["7a6240","8a7050","6a5438","9a8060"])
	var lined: bool = data.get("lined",false)
	var hole_w: float = w*0.62
	var hole_d: float = d*0.62
	# the hole: dark, with a step of lighter earth round it inside the rim
	s.box(root,Vector3(0,0.1,0),Vector3(w*0.84,0.2,d*0.84),String(earth[2]))
	s.box(root,Vector3(0,0.21,0),Vector3(hole_w,0.04,hole_d),"2a2018" if not lined else "1a1614")
	s.box(root,Vector3(0,0.19,0),Vector3(hole_w*0.8,0.06,hole_d*0.8),"201810")
	# the rim of spoil, lumpy, broken where the ladder leans
	for i: int in 14:
		var a: float = i*TAU/14.0+0.15
		if i == 10:
			continue
		var at := Vector3(cos(a)*w*0.46,rim*0.5,sin(a)*d*0.46)
		var tall: float = rim*(0.7+0.3*absf(sin(i*2.3)))
		s.shard(root,at,Vector3(w*0.26,tall,d*0.22),String(earth[i%earth.size()]),i,a)
	for i: int in 10:
		var a: float = i*TAU/10.0+0.6
		s.shard(root,Vector3(cos(a)*(w/2+0.2),0.14,sin(a)*(d/2+0.2)),Vector3(0.6,0.3,0.5),String(earth[(i+1)%earth.size()]),i+20,a)
	if lined:
		# the far face: fitted stone, the passage mouth dark in it, a lintel over
		var stone: Array = ["7a7268","8a8278","6a625a","9a9288"]
		for course: int in 3:
			for k: int in 5:
				s.box(root,Vector3(hole_w*0.5-0.1,0.3+course*0.3,-hole_d*0.4+k*hole_d*0.2),Vector3(0.22,0.3,hole_d*0.19),String(stone[(course+k)%stone.size()]))
		s.box(root,Vector3(hole_w*0.5-0.12,0.55,0),Vector3(0.2,0.7,0.7),"0a0806")
		s.box(root,Vector3(hole_w*0.5-0.1,1.0,0),Vector3(0.3,0.16,1.0),"9a9288")
	# the ladder leaning in over the broken rim, a basket and a pick left on the step
	var ladder := Node3D.new()
	var la: float = 10*TAU/14.0+0.15
	ladder.position = Vector3(cos(la)*w*0.4,rim*0.6,sin(la)*d*0.4)
	ladder.rotation.y = -la
	ladder.rotation.x = 0.35
	root.add_child(ladder)
	for x: float in [-0.18,0.18]:
		s.box(ladder,Vector3(x,0,0),Vector3(0.06,rim*1.6+0.8,0.06),"7a6248")
	for rung: int in int(rim*4)+2:
		s.box(ladder,Vector3(0,-rim*0.8-0.3+rung*0.4,0),Vector3(0.4,0.05,0.05),"8a7258")
	s.box(root,Vector3(-hole_w*0.3,0.34,hole_d*0.32),Vector3(0.36,0.26,0.36),"a08a5a")
	s.box(root,Vector3(-hole_w*0.3,0.48,hole_d*0.32),Vector3(0.3,0.04,0.3),"6a5438")
	s.tilted_box(root,Vector3(hole_w*0.2,0.6,-hole_d*0.38),Vector3(0.05,1.0,0.05),"6a5038",Vector3(0.5,0,0.2))
	s.box(root,Vector3(hole_w*0.2,1.06,-hole_d*0.5),Vector3(0.34,0.06,0.06),"4a4a4e")

func _mound(w: float, d: float) -> void:
	var soil: Array = _colors("colors",["9a7d52","a88a5c","8c7049"])
	var tall: float = float(data.get("height",0.9))
	if data.get("chain", false) and data.has("anchor"):
		var anchor: Dictionary = data["anchor"]
		var bend := root.transform.affine_inverse() * _eyes[String(anchor["eye"])]
		ChainAnchor.new(s,root).mooring(w,d,tall,soil,anchor,bend,ambience)
		return
	if data.has("strata"):
		Excavation.new(s, root).spoil(w, d, tall, data["strata"], data.get("sherds", []))
		return
	for tier: int in 4:
		var t: float = float(tier)/4.0
		var span: float = 1.0-t*0.55
		s.shard(root,Vector3(0,tall*t*0.9+tall*0.12,0),Vector3(w*span,tall*0.3,d*span),String(soil[tier%soil.size()]),tier,tier*0.5)
	for i: int in 6:
		var a: float = i*1.1
		s.shard(root,Vector3(cos(a)*w*0.45,0.08,sin(a)*d*0.45),Vector3(0.22,0.14,0.18),"8a8470",i,a)
	for tuft: int in 5:
		var a: float = tuft*1.3+0.4
		s.box(root,Vector3(cos(a)*w*0.25,tall*0.75,sin(a)*d*0.25),Vector3(0.12,0.3,0.1),String(data.get("grass","9a9452")))
	if data.get("chain",false):
		s.tilted_box(root,Vector3(0,tall+0.3,-d*0.1),Vector3(0.14,0.7,0.14),"4a4642",Vector3(-0.2,0,0))
		s.box(root,Vector3(0,tall+0.62,-d*0.05),Vector3(0.3,0.08,0.3),"3a3633")

## 虎头 (camp8.c: 虎头挂于营顶): a tiger's head mounted up high — orange, black-striped, the pale
## muzzle, ears, the jaw open on its teeth, 王 on its brow; hung on a wall (`wall_mounted`,
## facing +z) or set on a tent's roof (`elevation`); `height` lifts it on its mount.
func _tiger_head(_w: float, _d: float) -> void:
	var fur: String = String(data.get("fur","c87a2a"))
	var y: float = float(data.get("height",0.0))
	s.box(root,Vector3(0,y,0),Vector3(0.7,0.6,0.55),fur)
	s.box(root,Vector3(0,y-0.08,0.3),Vector3(0.44,0.3,0.26),"efe6d8")
	s.box(root,Vector3(0,y+0.04,0.42),Vector3(0.14,0.1,0.08),"3a2a24")
	s.box(root,Vector3(0,y-0.2,0.32),Vector3(0.4,0.1,0.22),"8a2a24")
	for side: float in [-1.0,1.0]:
		s.box(root,Vector3(side*0.18,y+0.1,0.28),Vector3(0.1,0.08,0.04),"e8d060")
		s.box(root,Vector3(side*0.12,y+0.1,0.29),Vector3(0.04,0.06,0.03),"1a1410")
		s.box(root,Vector3(side*0.26,y+0.34,-0.05),Vector3(0.16,0.16,0.14),fur)
		s.box(root,Vector3(side*0.26,y+0.35,0.02),Vector3(0.08,0.08,0.03),"3a2a24")
		for tooth: int in 2:
			s.box(root,Vector3(side*(0.08+tooth*0.1),y-0.26,0.4),Vector3(0.04,0.1,0.04),"f0ead8")
	for stripe: int in 5:
		var x: float = -0.28+stripe*0.14
		s.box(root,Vector3(x,y+0.18+(stripe%2)*0.06,0.0),Vector3(0.05,0.2,0.56),"1e1812")
		s.box(root,Vector3(x,y-0.1,-0.28),Vector3(0.05,0.3,0.03),"1e1812")
	for bar: int in 3:
		s.box(root,Vector3(0,y+0.26-bar*0.06,0.29),Vector3(0.18 if bar!=1 else 0.12,0.025,0.03),"1e1812")
	s.box(root,Vector3(0,y+0.2,0.29),Vector3(0.025,0.16,0.03),"1e1812")
