extends RefCounted

## The water's edge (美术规划 group E): a plank jetty on piles, a ferry and fishing skiffs
## riding the swell with their lamps (渔火) at night, a stone-faced bank, mooring posts, nets
## drying on poles, steps going down into the water and the far shore across a wide river
## with its hills and their smoke. The water itself is VoxelWater; the walkable deck is the
## 2D map's own (bridge cells), so these only draw what is there.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const MerchantShip = preload("res://presentation/voxel/props/voxel_merchant_ship.gd")
var s: Shapes
var root: Node3D
var rng: RandomNumberGenerator
var ambience: VoxelAmbience
var water: VoxelWater
var bank_shine: float = 1.0
var data: Dictionary
## Unpaired bows and posts in the same batch, in either order. Keep the
## floating hull until we can run a line to a fixed point on shore.
var _bows: Array[MerchantShip] = []
var _posts: Array[Vector3] = []

func draw(shapes: Shapes, parent: Node3D, look: Dictionary, w: float, d: float) -> bool:
	if not _bows.is_empty() or not _posts.is_empty():
		if shapes != s or not is_instance_valid(root) or parent.get_parent() != root.get_parent():
			_bows.clear()
			_posts.clear()
	s = shapes
	root = parent
	data = look
	match String(look["kind"]):
		"jetty": _jetty(w,d)
		"ferry": _boat(w,d,true)
		"skiff": _boat(w,d,false)
		"bank_stones": _bank_stones()
		"mooring_post": _mooring_post()
		"fishing_net": _fishing_net(w,d)
		"water_steps": _water_steps(w,d)
		"wreck": _wreck(w,d)
		"far_shore": _far_shore(w,d)
		"koi": _koi(w,d)
		"duck_family": preload("res://presentation/voxel/props/voxel_duck_family.gd").draw(s,root,ambience,water,data,w)
		"scoop_wheel": preload("res://presentation/voxel/props/voxel_scoop_wheel.gd").draw(s,root,ambience,water,data,w,d)
		"egret": preload("res://presentation/voxel/props/voxel_egret.gd").draw(s,root,ambience,water,data,w)
		"lotus_lamp": _lotus_lamp(w)
		"snail_shells": _snail_shells(w,d)
		"lake_gleam": _lake_gleam(w,d)
		"distant_figures": _distant_figures(w,d)
		_:
			return false
	return true

## A folded paper light adrift between the pads. The flame and its reflection
## ride the same current, with just the cup rocking on top of it.
func _lotus_lamp(w: float) -> void:
	var pos := Vector2(root.position.x,root.position.z)*VoxelMapGeometry.UNIT
	var cell := Vector2i((pos/16.0).floor())*16+Vector2i(8,8)
	if water == null or not water.levels.has(cell):
		return
	var float_root := Node3D.new()
	root.add_child(float_root)
	float_root.position.y = water.levels[cell]-root.position.y
	var cup := Node3D.new()
	float_root.add_child(cup)
	var paper: Array = data.get("paper",["b02e3a","ef705c","ffc386"])
	var phase := pos.x*0.37+pos.y*0.56
	var size := clampf(w,0.6,1.1)
	cup.scale = Vector3.ONE*size
	for i: int in 8:
		var a := i*TAU/8.0+phase
		var ray := Vector3(sin(a),0,cos(a))
		s.tilted_box(cup,ray*0.22+Vector3.UP*0.062,Vector3(0.218,0.052,0.39),"7e4536",Vector3(0,a,0))
		s.tilted_box(cup,ray*0.295+Vector3.UP*0.19,Vector3(0.204,0.062,0.34),paper[i%2],Vector3(-0.69,a,0))
		s.tilted_box(cup,ray*0.193+Vector3.UP*0.228,Vector3(0.13,0.068,0.33),paper[2],Vector3(-1.18,a,0))
	s.box(cup,Vector3.UP*0.105,Vector3(0.29,0.12,0.29),"c17a32")
	s.window(cup,Vector3.UP*0.27,Vector3(0.16,0.22,0.16))
	s.box(cup,Vector3.UP*0.432,Vector3(0.07,0.11,0.07),"ffd88a")
	var wick := OmniLight3D.new()
	wick.light_color = Color(String(data.get("glow","ff874a")))
	wick.light_energy = 0.0
	wick.omni_range = 3.5
	wick.position = Vector3.UP*0.57
	wick.set_meta("night_energy",1.52)
	wick.set_meta("flicker",0.085)
	cup.add_child(wick)
	var glow := LampReflection.new()
	glow.lamp = wick
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE*3.0*size
	glow.mesh = plane
	glow.position.y = 0.022
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glow.paint.shader = preload("res://presentation/voxel/shaders/lantern_reflection.gdshader")
	glow.paint.render_priority = 1
	glow.paint.set_shader_parameter("hue",wick.light_color)
	glow.material_override = glow.paint
	float_root.add_child(glow)
	if ambience != null:
		ambience.drift(float_root,phase,0.29,0.0,0.009)
		ambience.bob(cup,phase,0.028,0.085)


class LampReflection extends MeshInstance3D:
	var lamp: OmniLight3D
	var paint := ShaderMaterial.new()

	func _process(_delta: float) -> void:
		visible = lamp.light_energy > 0.02
		if visible:
			paint.set_shader_parameter("power",lamp.light_energy)

## 东边岸上的渔夫似乎冲着你比比划划 (lake.c): small dark figures far along the shore, an arm up,
## stirring now and then; `count` of them.
func _distant_figures(w: float, d: float) -> void:
	var figures: int = int(data.get("count",3))
	if data.get("reed_bank",false):
		_fishers(w,d,figures)
		return
	for i: int in figures:
		var at := Vector3(0,0,-d/2+(i+0.5)*d/figures)
		var body := Node3D.new()
		body.position = at
		root.add_child(body)
		s.box(body,Vector3(0,0.6,0),Vector3(0.4,1.2,0.34),"3e4a4e:haze")
		s.box(body,Vector3(0,1.32,0),Vector3(0.26,0.26,0.26),"4e5a5e:haze")
		s.box(body,Vector3(0,1.5,0),Vector3(0.56,0.05,0.56),"5a6468:haze")
		var arm := Node3D.new()
		arm.position = Vector3(0,1.1,0.22)
		body.add_child(arm)
		s.box(arm,Vector3(0,0.3,0),Vector3(0.1,0.6,0.1),"3e4a4e:haze")
		if ambience != null:
			ambience.sway(arm,i*2.1,0.5)

## A tongue of shingle reaching from the far shore. A hat and a raised
## sleeve should still read through the mist from the opposite bank.
func _fishers(w: float, d: float, count: int) -> void:
	var random := Shapes.spot_rng(root.position,24)
	var gravel := ["667d66","65786d","a9996e","698377"]
	for i: int in 29:
		var t := i/28.0-0.5
		var p := Vector3(t*t*w*1.8+random.randf_range(-0.3,0.3),-0.274,t*d*2.0)
		s.shard(root,p+Vector3.RIGHT*w*0.4,Vector3(w*1.46,0.56,d*0.17),gravel[i%4],i,t*0.32+random.randf_range(-0.26,0.26))
		for k: int in 3:
			var pebble := p+Vector3(-random.randf()*0.57*w,0.06,random.randf_range(-0.3,0.3))
			s.shard(root,pebble,Vector3(0.44,0.28,0.43),gravel[(i+k)%4],k,t)
		if i%3!=0:
			var clump := p+Vector3(-w*0.15,0.08,0)
			for j: int in 8:
				var h := random.randf_range(0.26,0.88)
				var color: String = ["788b44","a7a260","486a53"][j%3]
				s.tilted_box(root,clump+Vector3(0,h/2,0),Vector3(0.052,h,0.087),color,Vector3(0.36-j*0.1,j*1.69,0.24))
	for i: int in count:
		var t := (i+0.5)/count-0.5
		var at := Vector3((0.08+t*t*0.76)*w,0.0,t*d)
		s.shard(root,at-Vector3.UP*0.12,Vector3(1.1,0.39,1.03),"817d6a",i)
		var coat: String = ["335559","873f30","54516b"][i%3]
		for side: float in [-1.0,1.0]:
			s.box(root,at+Vector3(0,0.27,0.12*side),Vector3(0.16,0.48,0.14),"343d42")
		s.box(root,at+Vector3(0,0.72,0),Vector3(0.28,0.71,0.43),coat)
		s.box(root,at+Vector3(0,0.61,0),Vector3(0.3,0.075,0.45),"cca065")
		s.box(root,at+Vector3(0,1.22,0),Vector3(0.28,0.3,0.29),"bd8d60")
		for k: int in 3:
			var size := 0.64-0.19*k
			s.tilted_box(root,at+Vector3(0,1.4+0.065*k,0),Vector3(size,0.076,size),"d7af65",Vector3(0,0.41,-0.08))
		var arm := Node3D.new()
		root.add_child(arm)
		arm.position = at+Vector3(-0.11,0.96,0.23)
		s.tilted_box(arm,Vector3(-0.14,0.21,0),Vector3(0.146,0.54,0.135),coat,Vector3(0,0,0.58))
		s.box(arm,Vector3(-0.31,0.44,0),Vector3(0.117,0.17,0.123),"ddaf7c")
		if ambience != null:
			ambience.sway(arm,i*2.1,0.59)

## 玉螺湖以产的螺蛳洁白如玉而得名 (lakeside.c): a heap of empty shells by the boats, white as jade, a
## basket and a drying net end beside it.
func _snail_shells(w: float, d: float) -> void:
	var white: Array = _colors("colors",["f2efe4","e8e4d4","f8f6ee","d8d6c4"])
	for i: int in int(data.get("count",46)):
		var r: float = sqrt(rng.randf())
		var a: float = rng.randf()*TAU
		var at := Vector3(cos(a)*r*w*0.42,0.05+(1.0-r)*0.26*rng.randf(),sin(a)*r*d*0.42)
		s.box(root,at,Vector3(0.11,0.09,0.12),_pick(white))
		if i%3==0:
			s.box(root,at+Vector3(0,0.05,0),Vector3(0.06,0.05,0.06),"cfc8b0")
	s.box(root,Vector3(w*0.42,0.2,d*0.1),Vector3(0.36,0.4,0.36),"8a7a4e")
	s.box(root,Vector3(w*0.42,0.42,d*0.1),Vector3(0.3,0.05,0.3),"e8e4d4")

## 忽的见白光一闪 (lake.c): under the boat, now and then, a pale flash deep in the water.
func _lake_gleam(w: float, d: float) -> void:
	var gleam := Node3D.new()
	root.add_child(gleam)
	var level: float = float(data.get("level",-0.13))
	for i: int in int(data.get("count",6)):
		var size: float = rng.randf_range(0.25,0.7)
		s.box(gleam,Vector3(rng.randf_range(-0.4,0.4)*w,level,rng.randf_range(-0.4,0.4)*d),Vector3(size,0.015,size*0.7),"eaf8ff:glow")
	s.box(gleam,Vector3(0,level,0),Vector3(w*0.4,0.01,d*0.3),"cfeefa:haze")
	if ambience != null:
		ambience.blink(gleam,float(data.get("every",5.0)),float(data.get("duty",0.22)),root.position.x)

func _colors(key: String, fallback: Array) -> Array:
	return data.get(key,fallback)

func _pick(colors: Array) -> String:
	return String(colors[rng.randi_range(0,colors.size()-1)])

## 锦鲤 (bridge1.c: 浮萍底下有不少艳红锦鲤穿梭来去): fish just under the surface at `level`,
## `count` of them in reds and whites, turning slowly on the swell.
func _koi(w: float, d: float) -> void:
	var tones: Array = _colors("colors",["d8402a","e8702a","f0e0d0","c83a2a"])
	var level: float = float(data.get("level",-0.14))
	for i: int in int(data.get("count",8)):
		var fish := Node3D.new()
		fish.position = Vector3(rng.randf_range(-0.45,0.45)*w,level-0.06,rng.randf_range(-0.45,0.45)*d)
		fish.rotation.y = rng.randf()*TAU
		root.add_child(fish)
		var tone: String = _pick(tones)
		s.box(fish,Vector3.ZERO,Vector3(0.1,0.06,0.3),tone)
		s.box(fish,Vector3(0,0,-0.2),Vector3(0.08,0.04,0.1),tone)
		s.box(fish,Vector3(0,0.02,0.05),Vector3(0.05,0.03,0.12),"f4ece0" if tone != "f0e0d0" else "d8402a")
		if ambience != null:
			ambience.sway(fish,i*1.7,0.12)

## 木栈: planks laid across stringers on piles driven into the riverbed; the deck at `deck`
## units (just above the ground), the piles going down to `bed`; mooring posts at the end.
func _jetty(w: float, d: float) -> void:
	var deck: float = float(data.get("deck",0.04))
	var bed: float = float(data.get("bed",-1.2))
	var planks: Array = _colors("colors",["8a6a45","7a5d3d","96754d","6f5438"])
	var along_z: bool = d>=w
	var length: float = d if along_z else w
	var span: float = w if along_z else d
	var count: int = ceili(length/0.27)
	var wear: float = float(data.get("wear",0.0))
	if wear > 0.0:
		s.temper_patch("485339:gloss", bank_shine)
		s.temper_patch("60432c:gloss", bank_shine)
	var grain: RandomNumberGenerator = Shapes.spot_rng(root.position,149) if wear>0.0 else null
	for i: int in count:
		var t: float = -length/2+0.135+i*length/count
		var at := Vector3(0,deck-0.04,t) if along_z else Vector3(t,deck-0.04,0)
		var size := Vector3(span*rng.randf_range(0.94,1.02),0.08,length/count-0.025)
		if not along_z:
			size = Vector3(size.z,size.y,size.x)
		if rng.randf()<float(data.get("gaps",0.0)):
			continue
		var centre := at+Vector3(0,rng.randf_range(-0.01,0.01),0)
		var board := _pick(planks)
		s.box(root,centre,size,board)
		if wear>0.0:
			_worn_plank(centre+Vector3.UP*0.04,span,size,along_z,wear,grain,s.color(board))
	for side: float in [-1.0,1.0]:
		var rail := Vector3(side*(span/2-0.12),deck-0.14,0) if along_z else Vector3(0,deck-0.14,side*(span/2-0.12))
		s.box(root,rail,Vector3(0.14,0.14,length) if along_z else Vector3(length,0.14,0.14),"5c4433")
	var piles: int = maxi(2,ceili(length/1.4))
	for i: int in piles:
		var t: float = -length/2+0.2+i*(length-0.4)/(piles-1)
		for side: float in [-1.0,1.0]:
			var at := Vector3(side*(span/2-0.1),(deck+bed)/2,t) if along_z else Vector3(t,(deck+bed)/2,side*(span/2-0.1))
			s.box(root,at,Vector3(0.2,deck-bed,0.2),"4f3c2c")
			s.box(root,at+Vector3(0,(bed-deck)/2+0.5,0),Vector3(0.23,0.12,0.23),"3d4a3a")
			if wear>0.0:
				var foot := Vector3(at.x,deck-0.18,at.z)
				s.box(root,foot,Vector3(0.245,0.19,0.245),"485339:gloss")
				s.box(root,foot+Vector3.UP*0.08,Vector3(0.25,0.048,0.25),"83814b")
	var far: float = float(data.get("end",1.0))
	for side: float in [-1.0,1.0]:
		var post := Vector3(side*(span/2-0.1),deck+0.45,far*(length/2-0.12)) if along_z else Vector3(far*(length/2-0.12),deck+0.45,side*(span/2-0.1))
		s.box(root,post,Vector3(0.18,0.9,0.18),"5c4433")
		s.box(root,post+Vector3(0,0.25,0),Vector3(0.22,0.06,0.22),"b09a6c")
		if wear>0.0:
			s.box(root,post+Vector3.UP*0.45,Vector3(0.19,0.045,0.19),"91663f")
			for thread: int in 4:
				var loop := post+Vector3.UP*(0.19-thread*0.052)
				s.tilted_box(root,loop,Vector3(0.231,0.045,0.231),"bf8b52" if thread%2 else "9c6539",Vector3(0,0,side*0.076))
	if data.get("lamp",true):
		var lamp_at := Vector3(span/2-0.1,deck+1.6,far*(length/2-0.12)) if along_z else Vector3(far*(length/2-0.12),deck+1.6,span/2-0.1)
		s.box(root,lamp_at-Vector3(0,0.55,0),Vector3(0.1,1.1,0.1),"5c4433")
		s.lantern(root,lamp_at+Vector3(0,0.2,0),false,String(data.get("lantern","ffb858")))
		for light: Node in root.get_children():
			if light is OmniLight3D:
				light.set_meta("day_energy",0.4)
				light.set_meta("night_energy",2.2)
				(light as OmniLight3D).omni_range = 5.0
				light.set_meta("flicker",0.1)

## Foot traffic along the middle, two rows of iron nails over the stringers,
## brine soaking the cut ends. Keep all marks within the board's own edges.
func _worn_plank(top: Vector3, span: float, size: Vector3, along_z: bool, wear: float, grain: RandomNumberGenerator, wood: Color) -> void:
	var axis := Vector3.RIGHT if along_z else Vector3.BACK
	var across := Vector3.BACK if along_z else Vector3.RIGHT
	var wide: float = size.dot(axis)
	var width: float = size.dot(across)
	for side: float in [-1.0,1.0]:
		var head := top+axis*(span/2-0.12)*side+across*grain.randf_range(-0.03,0.03)
		s.box(root,head,Vector3(0.057,0.022,0.057),"483327")
		if grain.randf()<wear:
			var wet: float = grain.randf_range(0.08,0.34)
			var edge := top+axis*(wide-wet)*0.5*side
			s.box(root,edge,axis*wet+across*width+Vector3.UP*0.01,"60432c:gloss")
	for mark: int in grain.randi_range(0,3):
		if grain.randf()>wear:
			continue
		var extent: float = grain.randf_range(0.08,0.50)
		var shift: float = grain.randf_range(-0.5,0.5)*(0.9-extent)
		var at := top+axis*wide*shift+across*(mark-0.9)*width*0.29
		var streak := axis*wide*extent+across*width*grain.randf_range(0.11,0.22)
		var tint: float = grain.randf_range(0.10,0.28)
		var dye := wood.lerp(Color("edb370"),tint) if grain.randf()<0.52 else wood.darkened(tint)
		s.box(root,at,streak+Vector3.UP*0.014,dye.to_html(false))

## A boat on the water along its long axis (+z its bow): a hull of planks with a raised stern,
## thwarts and, on a `ferry`, a woven bamboo canopy (船篷) amidships and a long pole; a skiff
## carries a net and a lamp at its stern that is lit at night (渔火). Rides the swell.
func _boat(w: float, d: float, ferry: bool) -> void:
	var hull := Node3D.new()
	root.add_child(hull)
	hull.position.y = float(data.get("float",-0.12))
	var long_z: bool = d>=w
	if not long_z:
		hull.rotation.y = PI/2
	var length: float = maxf(w,d)
	var beam: float = minf(w,d)
	var burnt: bool = data.get("burnt",false)
	if not burnt and data.has("rig"):
		var ship := MerchantShip.new()
		ship.draw(s,hull,ambience,beam,length,String(data["rig"]))
		if not ship.bitts.is_empty():
			_bows.append(ship)
			_tie_up()
	else:
		_river_boat(hull,beam,length,ferry,burnt)
	if data.get("lamp",true) and not burnt:
		_stern_lamp(hull,length)
	if data.has("trestles"):
		_shore_up(hull, beam, length, data["trestles"])
	elif ambience != null:
		ambience.bob(hull,root.position.x*0.7+root.position.z*0.3,float(data.get("swell",0.07)),float(data.get("roll",0.05)))

## A hull laid up ashore rests on crossbeams. Its keel cannot bob with
## the water, even when a storm is blowing outside the shed.
func _shore_up(hull: Node3D, beam: float, length: float, timber: String) -> void:
	hull.position.y = 0.54
	for side: int in [-1,1]:
		var z := side * length * 0.23
		s.box(hull,Vector3(0,-0.02,z),Vector3(beam*0.97,0.096,0.166),timber)
		for end: int in [-1,1]:
			var foot := Vector3(beam*end*0.34,-0.285,z)
			s.tilted_box(hull,foot,Vector3(0.13,0.55,0.137),timber,Vector3(0,0,0.31*end))
			s.box(hull,foot+Vector3(0.061*end,-0.207,0),Vector3(0.24,0.092,0.27),"39231d")
			s.box(hull,Vector3(end*beam*0.38,0.04,z),Vector3(0.19,0.09,0.17),"be8a55")


func _river_boat(hull: Node3D, beam: float, length: float, ferry: bool, burnt: bool) -> void:
	var wood: Array = _colors("colors",["5b4433","6a5039","4f3a2b"])
	# `burnt` (第八章 B, DECISIONS「舞台道具」): what the fire left of it — the hull charred black,
	# its middle burnt out to the ribs, no lamp, no net, settled lower in the mud.
	if burnt:
		wood = ["1e1a17","2a2422","141210"]
		hull.position.y -= 0.14
	var segments: int = maxi(4,ceili(length/0.4))
	var support: String = data.get("trestles", "")
	for i: int in segments:
		if burnt and i > segments/3 and i < segments*2/3 and i%2 == 0:
			var z_gap: float = -length/2+((float(i)+0.5)/segments)*length
			for side: float in [-1.0,1.0]:
				s.tilted_box(hull,Vector3(side*beam*0.3,0.3,z_gap),Vector3(0.06,0.5,0.06),"2a2422",Vector3(0,0,side*0.5))
			continue
		var t: float = (float(i)+0.5)/segments
		var z: float = -length/2+t*length
		var taper: float = 1.0-pow(absf(t-0.5)*2.0,2.2)*0.75
		var rise: float = pow(absf(t-0.5)*2.0,3.0)*0.45
		s.box(hull,Vector3(0,0.05+rise*0.5,z),Vector3(beam*taper*0.8,0.18,length/segments+0.02),String(wood[2]))
		for side: float in [-1.0,1.0]:
			s.box(hull,Vector3(side*beam*taper*0.44,0.3+rise,z),Vector3(0.08,0.42,length/segments+0.02),String(wood[i%2]))
			if not support.is_empty():
				var rail := Vector3(side*beam*taper*0.44,0.3+rise,z)
				s.box(hull,rail+Vector3.UP*0.229,Vector3(0.116,0.051,length/segments),"b58550" if i%5 else support)
				if i >= 3 and i <= 6:
					s.box(hull,rail+Vector3.RIGHT*side*0.05,Vector3(0.029,0.163,length/segments-0.01),"94603e")
					s.box(hull,rail+Vector3.RIGHT*side*0.072,Vector3(0.034,0.061,0.062),"342a24")
		if i%3==1 and t>0.15 and t<0.85:
			s.box(hull,Vector3(0,0.38,z),Vector3(beam*taper*0.82,0.06,0.16),"8a6a45")
	if burnt:
		for ash: int in 4:
			s.box(hull,Vector3(rng.randf_range(-0.3,0.3)*beam,0.16,rng.randf_range(-0.35,0.35)*length),Vector3(0.3,0.08,0.4),_pick(["302a26","3a3430","1e1a18"]))
	elif ferry:
		var canopy: Array = _colors("canopy",["6e5a3a","7d6a45","5f4f34"])
		var span: float = length*0.36
		if data.get("bent_bamboo",false):
			_woven_canopy(hull,beam,span,canopy)
		else:
			for i: int in 7:
				var a: float = -PI/2+i*PI/6
				s.box(hull,Vector3(sin(a)*beam*0.42,0.55+cos(a)*0.75,0),Vector3(0.22,0.1,span),String(canopy[i%canopy.size()]))
		for z: float in [-span/2,span/2]:
			s.box(hull,Vector3(0,0.9,z),Vector3(beam*0.82,0.06,0.06),"4f3a2b")
		s.tilted_box(hull,Vector3(beam*0.3,1.4,-length*0.32),Vector3(0.06,3.2,0.06),"8a7044",Vector3(-0.35,0,0.2))
		s.box(hull,Vector3(0,0.46,length*0.32),Vector3(beam*0.5,0.12,0.5),String(data.get("mat","b39a5c")))
	else:
		if data.get("bent_bamboo",false):
			_fishing_tackle(hull,beam,length,wood)
			return
		s.box(hull,Vector3(-beam*0.1,0.42,length*0.2),Vector3(beam*0.4,0.1,length*0.25),String(data.get("net","8e8a6c")))
		s.tilted_box(hull,Vector3(beam*0.2,0.5,-length*0.1),Vector3(0.05,0.05,length*0.7),"8a7044",Vector3(0.1,0,0))

## A short black awning aft. The catch lies in flat split-cane trays
## clear of the sweep, tied tarred nets hanging over one gunwale.
func _fishing_tackle(hull: Node3D, beam: float, length: float, wood: Array) -> void:
	var cabin := Node3D.new()
	cabin.position.z = -length*0.085
	hull.add_child(cabin)
	_woven_canopy(cabin,beam,length*0.42,_colors("canopy",["303a43","445256","2b3438"]))
	for side: int in [-1,1]:
		for j: int in 19:
			var t := (j+0.5)/19.0
			var rise := pow(absf(t*2.0-1.0),3.0)
			var taper := 1.0-pow(absf(t*2.0-1.0),2.2)*0.75
			var p := Vector3(beam*taper*0.44*side,0.52+rise*0.45,(t-0.5)*length)
			s.box(hull,p,Vector3(0.125,0.077,length/18.5),"ac6537" if j%3 else "814022")
			s.box(hull,p-Vector3.UP*0.215,Vector3(0.113,0.068,length/18.8),String(wood[2]))
	# Coarse meshes and cork floats.
	for i: int in 11:
		var t := float(i)/10
		var p := Vector3(-beam*0.44,0.5+0.035*sin(t*7.0),length*(-0.19+0.27*t))
		var drop := 0.26+0.17*sin(t*PI)
		s.box(hull,p+Vector3(-0.09,-drop*0.5,0),Vector3(0.056,drop,0.049),"7a8369")
		for j: int in 3:
			s.box(hull,p+Vector3(-0.115,-drop*(j+1)*0.26,0),Vector3(0.04,0.034,length*0.03),"b7ad77")
		if i%2==0:
			s.box(hull,p+Vector3(-0.08,0.017,0),Vector3(0.143,0.13,0.13),"d85224" if i%4 else "ffca76")
	var tray := Vector3(0,0.48,length*0.248)
	s.box(hull,tray,Vector3(0.84,0.1,0.61),"86532b")
	for side: int in [-1,1]:
		s.box(hull,tray+Vector3(side*0.42,0.06,0),Vector3(0.056,0.17,0.63),"e3a854")
		s.box(hull,tray+Vector3(0,0.06,side*0.3),Vector3(0.82,0.16,0.052),"c07f3d")
	for i: int in 4:
		var tail := 1 if i%2 else -1
		var p := tray+Vector3(tail*0.05,0.116,(i-1.5)*0.136)
		s.box(hull,p,Vector3(0.45,0.087,0.113),"a2cdca:gloss")
		s.box(hull,p+Vector3(0,0.045,0.035),Vector3(0.34,0.016,0.05),"537c83:gloss")
		s.box(hull,p+Vector3(-0.27*tail,0.0,0),Vector3(0.1,0.055,0.108),"567881")
	var sweep := Vector3(beam*0.466,0.66,length*0.04)
	s.tilted_box(hull,sweep,Vector3(0.065,0.065,length*0.78),"bc8b56",Vector3(0.064,-0.11,0))
	s.tilted_box(hull,sweep+Vector3(0.04*length,0.023*length,-0.37*length),Vector3(0.22,0.082,0.67),"915534",Vector3(0.064,-0.11,0))

## 黄篾船篷. Each course covers the full step down to the next slat.
func _woven_canopy(hull: Node3D, beam: float, span: float, cane: Array) -> void:
	var pitch: float = beam*0.84/15
	var rise: Array[float] = [0.48,0.93,1.12,1.22,1.32,1.42,1.42,1.42,1.42]
	for column: int in range(-7,8):
		var i: int = 7-absi(column)
		var x: float = column*pitch
		var bottom: float = rise[i]
		var top: float = rise[i+1]
		var p := Vector3(x,(top+bottom)*0.5,0)
		var depth: float = top-bottom+0.085
		s.box(hull,p,Vector3(pitch,depth,span),String(cane[i%cane.size()]))
		for z: float in [-span*0.49,0.0,span*0.49]:
			s.box(hull,p+Vector3(0,0,z),Vector3(pitch,depth+0.083,0.095),"513725")
			if i%3 == 1:
				s.box(hull,Vector3(x,top+0.089,z),Vector3(pitch*0.65,0.036,0.13),"d4af68")
		if i >= 3:
			var hem: float = 0.98+0.055*(i%3)
			s.box(hull,Vector3(x,(hem+top)*0.5,-span*0.44),Vector3(pitch,top-hem,0.065),"294859")
			s.box(hull,Vector3(x,hem,-span*0.44),Vector3(pitch,0.04,0.076),"b9bc99")

func _stern_lamp(hull: Node3D, length: float) -> void:
	var stern := Vector3(0,0.55,-length*0.42)
	var foot: float = 0.18 if data.has("rig") else stern.y
	s.box(hull,Vector3(0,(1.25+foot)*0.5,stern.z),Vector3(0.06,1.25-foot,0.06),"4f3a2b")
	var housing := Node3D.new()
	housing.set_meta("light_fixture",true)
	housing.position = stern+Vector3(0,0.82,0.12)
	hull.add_child(housing)
	s.box(housing,Vector3.ZERO,Vector3(0.24,0.3,0.24),String(data.get("lantern","ffb858")))
	s.box(housing,Vector3(0,0.18,0),Vector3(0.28,0.05,0.28),"3d3530")
	var lamp := OmniLight3D.new()
	lamp.position = housing.position
	lamp.light_color = Color("ffbd72")
	lamp.omni_range = float(data.get("reach",4.5))
	lamp.set_meta("day_energy",0.0)
	lamp.set_meta("night_energy",float(data.get("night",2.0)))
	lamp.set_meta("flicker",0.12)
	hull.add_child(lamp)

## A snag at a bend. One side of the hull has washed away. Ribs and
## the stump of the mast show above water, the rest lies on its side.
func _wreck(beam: float, length: float) -> void:
	var wood := _colors("colors",["49362c","604a39","543a2b","826345"])
	var hull := Node3D.new()
	root.add_child(hull)
	hull.position.y = -0.31
	hull.rotation = Vector3(0.19,0.0,0.34)
	s.box(hull,Vector3(0,-0.21,0),Vector3(0.21,0.28,length),"2e3229")
	for j: int in 11:
		var t := (j-5)*0.2
		var z := t*length*0.48
		var rim := beam*(0.43-0.27*t*t)
		var lift := 0.18*t*t
		s.box(hull,Vector3(0,-0.09+lift,z),Vector3(rim*1.8,0.14,0.16),wood[j%3])
		for side: int in [-1,1]:
			var piece := 0.45+0.33*absf(t)+0.14*(j%3)
			if side==1 and j>3:
				piece *= 0.4
			s.tilted_box(hull,Vector3(rim*side,lift+piece*0.45,z),Vector3(0.12,piece,0.11),wood[(j+1)%3],Vector3(0,0,-side*0.29))
			if side<0 or j<4:
				for k: int in (3 if j<4 or j>8 else 1):
					var p := Vector3((rim+k*0.065)*side,lift+0.04+k*0.21,z)
					s.tilted_box(hull,p,Vector3(0.09,0.193,length*0.106),wood[(j+k)%3],Vector3(0,-side*t*0.35,-side*0.28))
	# The spar broke through the hood. Leave pale splinters at the break.
	var spar := Node3D.new()
	hull.add_child(spar)
	spar.rotation = Vector3(-0.47,0,0.13)
	s.box(spar,Vector3(0,1.26,0),Vector3(0.17,2.52,0.18),wood[1])
	for i: int in 3:
		s.box(spar,Vector3(0.053*(i-1),2.52,0),Vector3(0.045,0.21+i*0.125,0.12),wood[3])
		s.box(spar,Vector3(0,2.08+i*0.049,0),Vector3(0.213,0.041,0.217),"b1935a")
	var remnant := Node3D.new()
	spar.add_child(remnant)
	remnant.position.y = 2.16
	for j: int in 6:
		var cloth := String(data.get("rag","9f3423"))
		s.tilted_box(remnant,Vector3(-0.19*j-0.13,0.09*sin(j*1.2)-0.035*j,0),Vector3(0.23,0.34-0.042*j,0.054),cloth,Vector3(0,0,cos(j*1.2)*-0.49+0.16))
	if ambience!=null:
		ambience.flutter(remnant,root.position.z)


## 驳岸: dressed stone blocks along a bank, stepped and weed-stained near the water.
## `points`: the bank's line in px; `height` of the face above the water (units).
func _bank_stones() -> void:
	var points: Array = data.get("points",[])
	var stone: Array = _colors("colors",["7c7f76","8a8d82","6f7269","969888"])
	var height: float = float(data.get("height",0.5))
	for i: int in points.size()-1:
		var a := Vector3(float(points[i][0])/32.0,0,float(points[i][1])/32.0)-root.position
		var b := Vector3(float(points[i+1][0])/32.0,0,float(points[i+1][1])/32.0)-root.position
		var length: float = a.distance_to(b)
		var yaw: float = atan2(b.x-a.x,b.z-a.z)
		var count: int = maxi(1,ceili(length/0.5))
		for j: int in count:
			var at: Vector3 = a.lerp(b,(j+0.5)/count)
			for course: int in 2:
				s.shard(root,at+Vector3(0,-course*height*0.5-height*0.25+0.04,0),Vector3(0.55,height*0.5,0.4),_pick(stone),j+course*3,yaw+PI/2+rng.randf_range(-0.08,0.08))
			if rng.randf()<0.4:
				s.box(root,at+Vector3(0,-height+0.06,0),Vector3(0.5,0.08,0.42),String(data.get("weed","3f5a3a")))

## 系船桩: a squat stone post with a rope round it.
func _mooring_post() -> void:
	s.box(root,Vector3(0,0.3,0),Vector3(0.32,0.6,0.32),String(data.get("stone","8a8a7e")))
	s.box(root,Vector3(0,0.64,0),Vector3(0.38,0.1,0.38),"9a998c")
	s.box(root,Vector3(0,0.4,0),Vector3(0.36,0.06,0.36),"b09a6c")
	if str(data.get("rope",true)) == "ship":
		_posts.append(root.transform*Vector3(0,0.4,0))
		_tie_up()
	elif data.get("rope",true):
		s.tilted_box(root,Vector3(0,0.3,0.55),Vector3(0.04,0.04,1.0),"b09a6c",Vector3(0.35,0,0))

## A short slack line from the post to the nearer bitt of a rigged
## merchantman. Never cast a line across a jetty to a ship beyond.
func _tie_up() -> void:
	var reach: float = 2.0
	var post: int = -1
	var bow: int = -1
	var end: int = -1
	for i: int in _posts.size():
		for j: int in _bows.size():
			var ship := _bows[j]
			var pose := ship.hull.get_parent_node_3d().transform * ship.hull.transform
			for index: int in ship.bitts.size():
				var span := _posts[i].distance_to(pose * ship.bitts[index])
				if span < reach:
					reach = span
					post = i
					bow = j
					end = index
	if post < 0:
		return
	_bows[bow].moor(_posts[post], end, ambience)
	_posts.remove_at(post)
	_bows.remove_at(bow)

## 晒网: a fishing net hung to dry on poles, sagging between them, floats along its top.
func _fishing_net(w: float, d: float) -> void:
	var along_x: bool = w>=d
	var length: float = maxf(w,d)
	var height: float = float(data.get("height",1.9))
	for t: float in [-length/2+0.1,0.0,length/2-0.1]:
		s.box(root,Vector3(t,height/2,0) if along_x else Vector3(0,height/2,t),Vector3(0.09,height,0.09),"6a5038")
	var net := Node3D.new()
	root.add_child(net)
	var cells: int = ceili(length/0.16)
	for i: int in cells:
		var t: float = -length/2+0.08+i*0.16
		var sag: float = sin(fposmod(t+length/2,length/2)/(length/2)*PI)*0.25
		var drop: float = height*0.75-sag
		s.box(net,Vector3(t,height-0.1-drop/2-sag,0) if along_x else Vector3(0,height-0.1-drop/2-sag,t),Vector3(0.02,drop,0.02),String(data.get("net","8e8a6c")))
		if i%4==0:
			s.box(net,Vector3(t,height-0.12-sag,0) if along_x else Vector3(0,height-0.12-sag,t),Vector3(0.1,0.08,0.1),"c9452f")
	for row: int in 5:
		var y: float = height-0.3-row*height*0.15
		s.box(net,Vector3(0,y,0),Vector3(length,0.015,0.015) if along_x else Vector3(0.015,0.015,length),String(data.get("net","8e8a6c")))
	if ambience != null:
		ambience.sway(net,root.position.x,0.03)

## 石阶: stone steps going down from the bank into the water (toward +z), the lowest awash.
func _water_steps(w: float, d: float) -> void:
	var stone: Array = _colors("colors",["8a8d82","7c7f76","969888"])
	var steps: int = int(data.get("count",4))
	for i: int in steps:
		var z: float = -d/2+(i+0.5)*d/steps
		s.box(root,Vector3(0,-0.1-i*0.14,z),Vector3(w,0.2+i*0.0,d/steps+0.02),String(stone[i%stone.size()]))
		s.box(root,Vector3(0,-0.005-i*0.14,z-d/steps*0.45),Vector3(w,0.02,0.05),"a3a597")

## The far shore across a wide river: a low bank with reeds, then a mountain rising behind
## (`peaks`: [[x, height, radius], ...] units across the box), its summit's smoke (`smoke`:
## [x, height]) curling up (日照山的袅袅炊烟). The view looks north, so the far (south) shore is
## nearest the camera: it is drawn in mist (`haze`, a colour seen through), 隐约可见.
func _far_shore(w: float, d: float) -> void:
	var mist: String = ":haze" if data.get("haze",true) else ""
	var bank: Array = _colors("bank",["6b6a50","76734f","5f6046"])
	var slopes: Array = _colors("colors",["8fa3a8","9aaeb2","a5b8bb","8598a0"])
	var rock: Array = _colors("rock",["a8b4b4","b2bdbc","9eabac"])
	s.box(root,Vector3(0,-0.1,-d/2+0.6),Vector3(w,0.3,1.2),String(bank[0]))
	for i: int in ceili(w/0.9):
		var x: float = -w/2+0.45+i*0.9
		s.box(root,Vector3(x,0.18,-d/2+0.4),Vector3(0.12,0.36+rng.randf()*0.3,0.12),_pick(["7f8a4a","8f9a5a","6f7a40"]))
	var peaks: Array = data.get("peaks",[[0.0,8.0,6.0]])
	for index: int in peaks.size():
		var peak: Array = peaks[index]
		var px: float = float(peak[0])
		var top: float = float(peak[1])
		var radius: float = float(peak[2])
		var tiers: int = ceili(top/0.8)
		for tier: int in tiers:
			var t: float = float(tier)/tiers
			var r: float = radius*(1.0-t*0.85)
			var y: float = tier*0.8
			for slab: int in 3:
				var off: float = (slab-1)*r*0.35
				s.box(root,Vector3(px+off*0.6,y+0.4,d*0.15+off*0.2),Vector3(r*(1.5-absf(slab-1)*0.5),0.8,r*(0.9-absf(slab-1)*0.25)),(_pick(slopes) if t<0.75 else _pick(rock))+mist)
		# A hall on the summit (`temple`: the index of its peak), seen small across the water.
		if int(data.get("temple",-1))==index:
			s.box(root,Vector3(px,top+0.5,d*0.15),Vector3(1.4,1.0,1.0),"c9c0a8"+mist)
			s.box(root,Vector3(px,top+1.15,d*0.15),Vector3(1.9,0.3,1.4),"7a7f86"+mist)
	var trees: int = int(data.get("trees",30))
	for i: int in trees:
		var x: float = rng.randf_range(-0.48,0.48)*w
		var z: float = rng.randf_range(-0.4,-0.1)*d
		var size: float = rng.randf_range(0.5,1.0)
		s.box(root,Vector3(x,size*0.6,z),Vector3(size*1.2,size*1.1,size),_pick(["7f9690","889e96","92a69c"])+mist)
	if data.has("smoke") and ambience != null:
		var at: Array = data["smoke"]
		ambience.smoke(root,Vector3(float(at[0]),float(at[1]),d*0.15),String(data.get("smoke_color","c9c8c0")),7,0.5)
