extends RefCounted

## The street and the market (美术规划 group A): stalls under cloth awnings, hand carts and an
## escort's cart, water vats, firewood, a pedlar's shoulder pole, tea bushes in rows, trays of
## tea drying on racks, a town gateway, a boundary stone, strings of lanterns, benches, a well
## and low yard fences. Sizes and colours come from the data; whatever stands tall on walkable
## ground is a blocked box in the map layout.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const Excavation = preload("res://presentation/voxel/props/voxel_excavation.gd")
const Shades = preload("res://presentation/voxel/props/voxel_shades.gd")
const Sparrow = preload("res://presentation/voxel/props/voxel_feeding_sparrow.gd")
const Market = preload("res://presentation/voxel/props/voxel_market.gd")
const Stockyard = preload("res://presentation/voxel/props/voxel_stockyard.gd")
const Livestock = preload("res://presentation/voxel/props/voxel_livestock.gd")
var hitching_posts: Array[Vector3] = []
var s: Shapes
var root: Node3D
var rng: RandomNumberGenerator
var ambience: VoxelAmbience
var data: Dictionary

func draw(shapes: Shapes, parent: Node3D, look: Dictionary, w: float, d: float) -> bool:
	s = shapes
	root = parent
	data = look
	match String(look["kind"]):
		"stall": _stall(w,d)
		"cart": _cart(w,d)
		"coach": _coach(w,d)
		"water_vat": _water_vat(w)
		"firewood": _firewood(w,d)
		"carry_pole": _carry_pole()
		"tea_bushes": _tea_bushes(w,d)
		"tea_basket": _tea_basket()
		"drying_rack": _drying_rack(w,d)
		"sheepskin": _loose_pelt(w,d)
		"gateway": _gateway(w,d)
		"boundary_stone": _boundary_stone(w,d)
		"lantern_string": _lantern_string()
		"bench": _bench(w,d)
		"well": _well(w)
		"fence": _fence(w,d)
		"cargo": _cargo(w,d)
		"tea_stall": _tea_stall(w,d)
		"cloth_roof": _cloth_roof(w,d)
		"treed_figure": _treed_figure()
		"stone_blocks": _stone_blocks(w,d)
		"haystack": _haystack(w,d)
		"derrick": _derrick(w,d)
		"tethered_horse": _tethered_horse(w,d)
		"horse": _horse(w,d)
		"camel": _camel(w,d)
		"scarecrow": _scarecrow()
		"reaper": _reaper()
		"shades": Shades.new().build(s,root,data,w,d)
		"farm_tools": _farm_tools(w,d)
		"pigsty": _pigsty(w,d)
		"chicken_coop": _chicken_coop(w,d)
		"laundry_line": _laundry_line(w,d)
		"melon_vines": _melon_vines(w,d)
		"bamboo_post": _bamboo_post()
		"pole_eaves": _pole_eaves(w,d)
		"shears": _shears()
		"trough": _trough(w,d)
		_:
			return false
	return true

## 马槽: a long plank trough on two trestles along the box's long side, water in it, wisps of hay
## at its foot; `wood`, `water`.
func _trough(w: float, d: float) -> void:
	var wood: String = String(data.get("wood","6a5038"))
	var long_x: bool = w>=d
	var length: float = maxf(w,d)-0.1
	var across: float = minf(minf(w,d),0.62)
	var along := func(t: float, side: float, y: float) -> Vector3: return Vector3(t,y,side) if long_x else Vector3(side,y,t)
	var span := func(l: float, h: float, a: float) -> Vector3: return Vector3(l,h,a) if long_x else Vector3(a,h,l)
	for t: float in [-length*0.32,length*0.32]:
		s.box(root,along.call(t,0.0,0.2),span.call(0.12,0.4,across*0.9),"4f3c2c")
	s.box(root,along.call(0.0,0.0,0.44),span.call(length,0.08,across),wood)
	for side: float in [-1.0,1.0]:
		s.box(root,along.call(0.0,side*(across/2-0.04),0.6),span.call(length,0.3,0.08),Color(wood).lightened(0.06).to_html(false))
	for end: float in [-1.0,1.0]:
		s.box(root,along.call(end*(length/2-0.04),0.0,0.6),span.call(0.08,0.3,across),wood)
	s.box(root,along.call(0.0,0.0,0.68),span.call(length-0.16,0.02,across-0.16),String(data.get("water","4a6a70:gloss")))
	for wisp: int in 4:
		s.tilted_box(root,along.call(-length*0.4+wisp*length*0.25,(wisp%2-0.5)*across*1.1,0.03),span.call(0.3,0.03,0.05),"c8b474",Vector3(0,wisp*0.7,0))

## 剪刀: flower shears dropped by the beds, the two blades crossed.
func _shears() -> void:
	for side: float in [-1.0,1.0]:
		s.tilted_box(root,Vector3(0,0.03,0),Vector3(0.05,0.03,0.46),"a8b0b0",Vector3(0,side*0.32,0))
		s.tilted_box(root,Vector3(side*0.1,0.03,0.22),Vector3(0.1,0.04,0.12),"6a4a34",Vector3(0,side*0.32,0))

## 茅草铺顶 seen from under (melonguard.c): a thatch eave round the top of a pole shed, its middle
## left open so the room stays in view; the bare poles run across.
func _pole_eaves(w: float, d: float) -> void:
	var straw: Array = _colors("colors",["b8a862","a89a5a","c4b470","9a8c52"])
	var y := float(data.get("height",2.9))
	var deep := float(data.get("deep",0.9))
	var local := Shapes.spot_rng(root.position, 193)
	var bundles := ceili(w / 0.219)
	var pitch := w / bundles
	for side: float in [-1.0,1.0]:
		var edge := side*d/2
		s.box(root,Vector3(0,y-0.133,edge-side*0.32),Vector3(w,0.133,0.135),"614822")
		for row: int in 3:
			for i: int in bundles:
				var x := (i + 0.5) * pitch - w/2
				var step := (row+0.5)/3.0
				var length := deep * local.randf_range(0.37,0.59)
				var at := Vector3(x,y+0.106*row,edge-side*step*deep)
				var color: String = straw[local.randi_range(0,straw.size()-1)]
				s.box(root, at, Vector3(pitch+0.006,0.129,length), color)
				if row == 0 and local.randf() < 0.47:
					s.box(root, at + Vector3(0,-0.078,side*0.087),Vector3(pitch*0.48,0.086,length*0.98),color)
		for i: int in 7:
			var tie := Vector3((i-3)*w*0.152,y+0.063,edge-side*deep*0.44)
			s.tilted_box(root,tie,Vector3(0.074,0.108,deep*1.22),"886633",Vector3(side*0.37,0,0))
		s.box(root,Vector3(0,y+0.21,edge-side*0.37),Vector3(w,0.065,0.073),"74611d")
	# Leave the middle open for the camera and keep vines to the corners.
	for side: int in [-1,1]:
		var x := side*(w/2-0.21)
		s.box(root,Vector3(x,y-0.045,0),Vector3(0.113,0.12,d),"726223")
		for i: int in 9:
			var at := Vector3(x,y-0.045,d*(i-4)*0.113)
			s.box(root,at,Vector3(0.142,0.144,0.067),"b4a14a")
		for i: int in 23:
			var leaf := Vector3(x+local.randf_range(-0.16,0.16), y+0.07+local.randf_range(-0.14,0.16),-d*0.435+i*0.129)
			s.tilted_box(root,leaf,Vector3(0.325,0.078,0.32),["598034","407038","86a236"][i%3],Vector3(0,0.71*i,0.31*sin(i)))
		for i: int in int(data.get("gourds",0)):
			var plant := Node3D.new()
			root.add_child(plant)
			plant.position = Vector3(x,y-0.085,-d*0.4+i*0.71)
			var drop := local.randf_range(0.278,0.834)
			s.box(plant,Vector3(0,-drop/2,0),Vector3(0.03,drop,0.025),"58832c")
			s.box(plant,Vector3(0,-drop,0),Vector3(0.17,0.216,0.165),"91a83b")
			s.box(plant,Vector3(0,-drop-0.172,0),Vector3(0.23,0.23,0.221),"b8b749")
			if ambience != null:
				ambience.sway(plant,side*2.15+i*1.39,0.043)

## A field hand working in a flooded plot, beyond the walkable bank.
func _reaper() -> void:
	var worker := Reaper.new()
	worker.name = "Reaper"
	worker.air = ambience
	worker.centre = root.position + Vector3.UP
	var local := Shapes.spot_rng(root.position, 37)
	worker.delay = local.randf_range(0.0, 6.2)
	worker.rate = local.randf_range(0.82, 1.13)
	worker.configure({"coat": data["coat"], "headwear": "straw_hat", "skin": "bb774b",
		"pants": "403839", "accent": "d89c4c", "extras": ["towel_neck"], "waist": "sash"})
	root.add_child(worker)


## The view owns the clock. Keep background work out of the NPC roster and
## save, and leave the field or the roadside table empty after dark.
class Bystander extends "res://presentation/voxel/actors/voxel_person.gd":
	var air: VoxelAmbience
	var centre: Vector3
	var delay: float
	var stays_late := false
	var last := -1.0

	func _ready() -> void:
		super._ready()
		set_detail(true)
		_process(0.0)

	func _process(_delta: float) -> void:
		if not is_instance_valid(air):
			return
		# Dusk reaches each worker at a slightly different point in the shift.
		visible = stays_late or air.night < 0.58 + 0.04 * delay
		if not is_visible_in_tree() or (air.camera != null and not air._seen(centre, 1.7)):
			return
		var now := floorf(air.clock * 30.0) / 30.0
		if last == now:
			return
		last = now
		clock = now + delay
		_blink()
		_work()

	func _work() -> void:
		pass


class Reaper extends Bystander:
	var rate: float
	var stalks := Node3D.new()

	func _prop() -> void:
		# A short sickle in one fist and the cut ears in the other.
		var grip := Vector3(0, -0.4, 0.04)
		_held(arms[0], grip + Vector3(0, 0, 0.11), Vector3(0.056, 0.057, 0.47), "914f29")
		for i: int in 5:
			_held(arms[0], grip + Vector3(i * 0.074, 0, 0.33 - 0.008 * i * i),
				Vector3(0.087, 0.04, 0.094 - 0.011 * i), "c4d2d2:gloss")
		arms[1].add_child(stalks)
		stalks.position = grip
		for i: int in range(-2, 3):
			var y := 0.39 + 0.052 * (i & 1)
			_held_tilted(stalks, Vector3(0.02 * i, 0.1, 0), Vector3(0.048, 0.64, 0.052),
				"b3a737", Vector3(0, 0, -i * 0.098))
			_held(stalks, Vector3(0.06 * i, y, 0), Vector3(0.08, 0.16, 0.084),
				"f4c34d" if i & 1 else "d39023")

	func _work() -> void:
		# Bend at the waist with feet planted. Close the blade through the rice,
		# turn and lay the handful down, then straighten for a breath.
		var t := fposmod(clock * rate + 0.39 * sin(clock * 0.73), 6.3)
		var bend := smoothstep(0.0, 1.3, t) - smoothstep(2.0, 3.16, t)
		var cut := smoothstep(1.18, 1.68, t) - smoothstep(1.72, 2.26, t)
		var sweep := smoothstep(2.45, 3.68, t) - smoothstep(4.27, 5.38, t)
		var dip := smoothstep(3.2, 3.86, t) - smoothstep(4.08, 4.74, t)
		var pitch := 0.09 + bend * 0.97 + dip * 0.52
		torso.rotation = Vector3(pitch, 0.98 * sweep - 0.26 * bend + 0.26 * cut, 0.0)
		var hip := Vector3.UP * 0.59
		torso.position = hip - torso.basis * hip + Vector3.UP * _breath()
		arms[0].rotation = Vector3(-0.28 - 0.96 * bend, 0.0, 0.64 * cut - 0.32 * bend)
		arms[1].rotation = Vector3(-0.3 - 0.92 * bend - 0.7 * sweep, 0.0, 0.48 * sweep - 0.37 * bend)
		stalks.visible = t > 1.63 and t < 3.94
		stalks.rotation.x = -arms[1].rotation.x - pitch + dip * 1.3


## 斗笠草人: a straw man on a pole among the rice, a farmer's old hat and coat on him.
func _scarecrow() -> void:
	var lean: float = float(data.get("lean",0.05))
	var coat: String = String(data.get("coat","6a6a52"))
	var hat: String = String(data.get("hat","b8a468"))
	s.tilted_box(root,Vector3(0,0.85,0),Vector3(0.08,1.7,0.08),"6a5038",Vector3(0,0,lean))
	s.tilted_box(root,Vector3(0,1.26,0),Vector3(1.15,0.07,0.07),"6a5038",Vector3(0,0,lean))
	s.tilted_box(root,Vector3(0,1.08,0),Vector3(0.6,0.62,0.28),coat,Vector3(0,0,lean))
	for i: int in 6:
		s.tilted_box(root,Vector3(-0.3+i*0.12,0.68,0.02),Vector3(0.09,0.34,0.06),["b8a468","a8945a","c8b474"][i%3],Vector3(0,0,(i-2.5)*0.1))
	s.box(root,Vector3(0,1.58,0),Vector3(0.26,0.26,0.26),"c8b48a")
	for tier: int in 3:
		s.box(root,Vector3(0,1.72+tier*0.05,0),Vector3(1.0-tier*0.32,0.05,1.0-tier*0.32),hat)

## 农具: what the farmers left by the bund: a harrow on its back, its teeth up, a hoe and a rake
## laid across it, a basket.
func _farm_tools(w: float, d: float) -> void:
	s.box(root,Vector3(-w*0.2,0.1,0),Vector3(w*0.5,0.08,d*0.7),"6e5038")
	for i: int in 5:
		s.box(root,Vector3(-w*0.2-w*0.2+i*w*0.1,0.2,0),Vector3(0.05,0.2,0.05),"3e3e3c")
	s.tilted_box(root,Vector3(w*0.1,0.08,-d*0.1),Vector3(w*0.9,0.05,0.05),"8a6a46",Vector3(0,0.3,0))
	s.box(root,Vector3(w*0.48,0.09,0.1),Vector3(0.1,0.04,0.34),"4a4a48")
	s.box(root,Vector3(w*0.3,0.18,d*0.2),Vector3(0.36,0.36,0.36),"a8945a")
	s.box(root,Vector3(w*0.3,0.34,d*0.2),Vector3(0.3,0.04,0.3),"6a5a3a")

## 猪圈 (fmhousback.c: 在后院的左侧有个猪圈): a low wall of field stone round a floor of trampled mud,
## a lean-to of thatch along the back, the slop trough, straw in a corner. The pigs are `critters`.
func _pigsty(w: float, d: float) -> void:
	s.box(root,Vector3(0,0.015,0),Vector3(w,0.03,d),"5e4e38")
	for i: int in 8:
		s.shard(root,Vector3(rng.randf_range(-0.42,0.42)*w,0.035,rng.randf_range(-0.2,0.42)*d),Vector3(rng.randf_range(0.5,1.0),0.015,rng.randf_range(0.4,0.8)),["4e4030","6a5840"][i%2],i,rng.randf()*TAU)
	var stone: Array = _colors("colors",["8a7c64","978a70","7a6e5a","a39577"])
	for side: int in 4:
		var along_x: bool = side<2
		var length: float = w if along_x else d
		var fixed: float = (d if along_x else w)/2*(1 if side%2 else -1)
		for i: int in ceili(length/0.42):
			var t: float = -length/2+0.21+i*0.42
			var tall: float = 0.62+0.08*sin(i*2.1+side)
			var at := Vector3(t,tall/2,fixed) if along_x else Vector3(fixed,tall/2,t)
			s.shard(root,at,Vector3(0.44,tall,0.3) if along_x else Vector3(0.3,tall,0.44),_pick(stone),i+side*9,0.0)
	var depth: float = minf(d*0.34,1.6)
	for x: float in [-w*0.44,w*0.44]:
		s.box(root,Vector3(x,0.8,-d/2+depth),Vector3(0.14,1.6,0.14),"6a5038")
	for i: int in ceili(depth/0.2):
		var z: float = -d/2+0.1+i*0.2
		s.box(root,Vector3(0,1.72-float(i)*0.16,z),Vector3(w*0.98,0.09,0.22),["b8a262","a89254","c0aa6a"][i%3])
	s.box(root,Vector3(-w*0.1,0.14,d*0.34),Vector3(w*0.4,0.28,0.34),"6e5a42")
	s.box(root,Vector3(-w*0.1,0.27,d*0.34),Vector3(w*0.36,0.03,0.24),"8a7a4e")
	for i: int in 9:
		s.tilted_box(root,Vector3(w*0.28+rng.randf_range(-0.4,0.4),0.08,-d*0.1+rng.randf_range(-0.4,0.4)),Vector3(0.44,0.03,0.05),"c8b474",Vector3(0,rng.randf()*TAU,0))

## 一排鸡笼 (fmhousback.c: 右面是一排鸡笼，两个红皮鸡蛋落在鸡笼后边的槽里): wooden coops side by side
## on stilts, slat fronts, a thatch lid; behind them the trough with its `eggs` red eggs.
func _chicken_coop(w: float, d: float) -> void:
	# The row leaves the trough's west end clear of it, so the eggs show from the yard.
	var row: float = w*0.8
	var coops: int = maxi(2,floori(row/1.5))
	var span: float = row/coops
	for i: int in coops:
		var x: float = w/2-row+span*(i+0.5)
		for leg: float in [-span*0.4,span*0.4]:
			s.box(root,Vector3(x+leg,0.2,d*0.3),Vector3(0.08,0.4,0.08),"6e5038")
		s.box(root,Vector3(x,0.72,d*0.12),Vector3(span*0.9,0.64,d*0.6),"8a6a46")
		s.box(root,Vector3(x,0.72,d*0.12+d*0.31),Vector3(span*0.62,0.46,0.02),"2a2018")
		for slat: int in 5:
			s.box(root,Vector3(x-span*0.26+slat*span*0.13,0.72,d*0.12+d*0.325),Vector3(0.035,0.46,0.03),"b08a58")
		if data.has("reed"):
			# Reed shingles, pegged through the row of laths.
			for course: int in 3:
				for bundle: int in 7:
					var dx := (bundle-3)*span/7
					var top := Vector3(x+dx,1.11+course*0.103,d*(0.39-course*0.27))
					var reed := Shapes.tinted(String(data["reed"]),rng,0.12)
					s.box(root,top,Vector3(span/7+0.004,0.116,d*rng.randf_range(0.3,0.47)),reed)
			s.box(root,Vector3(x,1.36,-d*0.14),Vector3(span,0.081,0.077),"6a4325")
			s.box(root,Vector3(x,0.467,d*0.476),Vector3(span*0.935,0.083,0.102),"ad7342")
		else:
			s.tilted_box(root,Vector3(x,1.1,d*0.12),Vector3(span*0.98,0.1,d*0.74),["b8a262","a89254"][i%2],Vector3(0.14,0,0))
	s.box(root,Vector3(0,0.16,-d*0.34),Vector3(w*0.9,0.3,0.28),"6e5a42")
	s.box(root,Vector3(0,0.3,-d*0.34),Vector3(w*0.86,0.03,0.2),"c8b474")
	for i: int in int(data.get("eggs",2)):
		if not data.has("reed"):
			s.box(root,Vector3(-w*0.44+i*0.3,0.35,-d*0.34),Vector3(0.11,0.13,0.15),"c8603a")
			continue
		var egg := Vector3(-w*0.439+i*0.233,0.393,-d*0.34)
		s.box(root,egg,Vector3(0.152,0.159,0.167),"c8603a")
		s.box(root,egg+Vector3.UP*0.092,Vector3(0.103,0.053,0.112),"ed9460")

## 晾的衣服: a line between two forked poles, washing on it stirring; `clothes`: their colours.
func _laundry_line(w: float, d: float) -> void:
	var along_x: bool = w>=d
	var length: float = maxf(w,d)
	var cloths: Array = _colors("clothes",["6a8aa8","c8b8a0","b86a5a"])
	for t: float in [-length/2+0.1,length/2-0.1]:
		s.box(root,Vector3(t,0.95,0) if along_x else Vector3(0,0.95,t),Vector3(0.09,1.9,0.09),"6a5038")
	s.box(root,Vector3(0,1.86,0),Vector3(length,0.02,0.02) if along_x else Vector3(0.02,0.02,length),"b09a6c")
	var count: int = maxi(2,floori(length/0.8))
	for i: int in count:
		var t: float = -length/2+(i+0.5)*length/count
		var hang := Node3D.new()
		hang.position = Vector3(t,1.84,0) if along_x else Vector3(0,1.84,t)
		root.add_child(hang)
		var size := Vector2(minf(0.6,length/count*0.8),0.7+0.15*(i%2))
		s.box(hang,Vector3(0,-size.y/2,0),Vector3(size.x,size.y,0.03) if along_x else Vector3(0.03,size.y,size.x),String(cloths[i%cloths.size()]))
		if data.has("hem"):
			for edge: float in [0.07,0.146]:
				s.box(hang, Vector3(0,edge-size.y,0),Vector3(size.x,0.038,0.042) if along_x else Vector3(0.042,0.038,size.x),String(data["hem"]))
			for side: int in [-1,1]:
				var pin := Vector3(side*size.x*0.354,0,0) if along_x else Vector3(0,0,side*size.x*0.354)
				s.box(hang,pin,Vector3(0.056,0.112,0.059),"764e27")
		if ambience != null:
			ambience.sway(hang,root.position.x+i*1.3,0.08)

## 瓜藤 (melonfarm.c: 熟透了的西瓜已与瓜蒂脱开): runners and broad leaves low over the sand, striped
## melons lying among them, some with their stems dried off; `count` melons. `heap`: only melons,
## brought in and piled.
func _melon_vines(w: float, d: float) -> void:
	var heap: bool = data.get("heap",false)
	if heap and data.get("cut",false):
		Sparrow.lunch(s, root, w, d, int(data.get("count",5)), ambience)
		return
	var leaves: Array = _colors("colors",["4a7a3a","5a8a42","3e6a34","6a9a4a"])
	if not heap:
		for i: int in ceili(w*d*5.0):
			var at := Vector3(rng.randf_range(-0.5,0.5)*w,0.06+rng.randf()*0.08,rng.randf_range(-0.5,0.5)*d)
			s.tilted_box(root,at,Vector3(rng.randf_range(0.22,0.4),0.04,rng.randf_range(0.2,0.34)),_pick(leaves),Vector3(rng.randf_range(-0.2,0.2),rng.randf()*TAU,rng.randf_range(-0.2,0.2)))
		for i: int in ceili(maxf(w,d)):
			s.tilted_box(root,Vector3(rng.randf_range(-0.4,0.4)*w,0.04,rng.randf_range(-0.4,0.4)*d),Vector3(rng.randf_range(0.9,1.5),0.03,0.04),"5e7a3a",Vector3(0,rng.randf()*TAU,0))
	for i: int in int(data.get("count",6)):
		var size: float = rng.randf_range(0.36,0.5)
		var at := Vector3(rng.randf_range(-0.42,0.42)*w,size*0.42,rng.randf_range(-0.42,0.42)*d)
		if heap and i>=3:
			at.y += size*0.7
		var yaw: float = rng.randf()*TAU
		var melon := Node3D.new()
		melon.position = at
		melon.rotation.y = yaw
		root.add_child(melon)
		if s.merged.has(root):
			s.merge(melon,s.merged[root])
		s.box(melon,Vector3.ZERO,Vector3(size,size*0.84,size*1.3),"2e5a2e")
		for stripe: int in 4:
			s.box(melon,Vector3(-size*0.36+stripe*size*0.24,0,0),Vector3(size*0.08,size*0.87,size*1.33),"8ab85a")
		if i%2==0:
			s.box(melon,Vector3(0,size*0.3,size*0.68),Vector3(0.03,0.08,0.05),"7a6a3e")

## 竹竿: one pole of the shed's frame, jointed.
func _bamboo_post() -> void:
	var tall: float = float(data.get("height",2.8))
	s.box(root,Vector3(0,tall/2,0),Vector3(0.16,tall,0.16),String(data.get("color","8a8a4a")))
	for joint: float in [0.9,1.8,2.6]:
		if joint<tall:
			s.box(root,Vector3(0,joint,0),Vector3(0.19,0.04,0.19),"6e6e38")

## 拴在门前的马 (s_street2.c: 福林楼前车马): a hitching post with its iron ring, and a horse tied
## to it, standing along the box's long axis with its head at +z, one hind foot resting; its
## tail stirs. `coat`, `mane`, `blaze` (a white stripe down the face), `saddle` (a cloth and
## saddle on its back), `post` (false: tied to a ring in the wall instead), `post_side`.
func _tethered_horse(w: float, d: float) -> void:
	var coat: String = String(data.get("coat","6a4a34"))
	var mane: String = String(data.get("mane","2a2420"))
	var long: float = maxf(w,d)
	var along_x: bool = w > d
	var horse := Node3D.new()
	horse.rotation.y = PI/2 if along_x else 0.0
	root.add_child(horse)
	var body_h: float = _horse_body(horse,long,coat,mane)
	# A rope halter down to the post's ring; the post on the horse's `post_side` (-1: its left,
	# against the wall it stands by).
	var post_at := Vector3(0.45*float(data.get("post_side",-1.0)),0,long*0.62)
	if data.get("post",true):
		s.box(horse,post_at+Vector3(0,0.55,0),Vector3(0.16,1.1,0.16),String(data.get("timber","5a4a3a")))
		s.box(horse,post_at+Vector3(0,1.12,0),Vector3(0.2,0.06,0.2),"4a3e32")
		s.box(horse,post_at+Vector3(0,0.9,0.1),Vector3(0.1,0.1,0.02),"3a3835")
	var rope_from := Vector3(0,body_h+0.3,long*0.62)
	var rope_to := post_at+Vector3(0,0.9,0.1)
	var span: Vector3 = rope_to-rope_from
	s.tilted_box(horse,(rope_from+rope_to)/2,Vector3(0.025,0.025,span.length()),"a08e62",Vector3(-atan2(span.y,Vector2(span.x,span.z).length()),atan2(span.x,span.z),0))
	if data.get("saddle",false):
		s.box(horse,Vector3(0,body_h+0.28,-0.05),Vector3(0.56,0.06,0.5),String(data.get("cloth","8a3a2a")))
		s.box(horse,Vector3(0,body_h+0.36,-0.05),Vector3(0.34,0.12,0.36),"5a3a28")
	_horse_tail(horse,body_h,long,mane)

## A 关北 pony standing loose (the horse pen of the 马市, 剧情总纲 §3 第六章 ②): the tethered
## horse's body without post or rope, along the box's long axis, head at +z; `coat`, `mane`,
## `blaze`, `saddle` as the tethered one's, `grazing` (head down to the grass).
func _horse(w: float, d: float) -> void:
	var coat: String = String(data.get("coat",_pick(_colors("colors",["5a3a2a","6a4632","4a4a4e","2a2422","7a4a2a"]))))
	if data.has("livestock"):
		Livestock.new().build(s,root,data.merged({"coat":coat}),ambience,hitching_posts)
		return
	var mane: String = String(data.get("mane","2a2420"))
	var long: float = maxf(w,d)
	var along_x: bool = w > d
	var horse := Node3D.new()
	horse.rotation.y = PI/2 if along_x else 0.0
	root.add_child(horse)
	var body_h: float = _horse_body(horse,long,coat,mane,data.get("grazing",false))
	if data.get("saddle",false):
		s.box(horse,Vector3(0,body_h+0.28,-0.05),Vector3(0.56,0.06,0.5),String(data.get("cloth","8a3a2a")))
		s.box(horse,Vector3(0,body_h+0.36,-0.05),Vector3(0.34,0.12,0.36),"5a3a28")
	_horse_tail(horse,body_h,long,mane)

## The stationary mount keeps its usual batches. A charge alone asks for jointed legs.
class PonyLeg:
	var hip := Node3D.new()
	var knee := Node3D.new()


func build_mount(horse: Node3D, mount: Dictionary, legs: Array[PonyLeg] = []) -> float:
	data = mount
	s = Shapes.new()
	var coat: String = String(data.get("coat", "5a3a2a"))
	var mane: String = String(data.get("mane", "2a2420"))
	var body_h: float = _horse_body(horse, 1.8, coat, mane, false, legs)
	_horse_tail(horse, body_h, 1.8, mane)
	s.box(horse, Vector3(0, body_h + 0.28, -0.05), Vector3(0.56, 0.06, 0.5), String(data.get("cloth", "8a3a2a")))
	s.flush()
	return body_h + 0.32


## The horse itself: barrel, chest, legs (one hind foot resting), neck and head with its blaze,
## ears and eyes. Returns the barrel's height, for what goes on its back.
func _horse_body(horse: Node3D, long: float, coat: String, mane: String, grazing: bool = false, legs: Array[PonyLeg] = []) -> float:
	var body_h: float = 1.05
	s.box(horse,Vector3(0,body_h,-0.1),Vector3(0.5,0.52,long*0.62),coat)
	s.box(horse,Vector3(0,body_h+0.08,-long*0.36),Vector3(0.44,0.4,0.2),coat)
	s.box(horse,Vector3(0,body_h+0.24,0),Vector3(0.1,0.12,long*0.5),mane)
	for i: int in 4:
		var x: float = -0.16 if i%2==0 else 0.16
		var z: float = long*0.22 if i<2 else -long*0.3
		if not legs.is_empty():
			var leg: PonyLeg = legs[i]
			var bone := (body_h - 0.26) * 0.5
			horse.add_child(leg.hip)
			leg.hip.position = Vector3(x, bone * 2.0, z)
			leg.hip.add_child(leg.knee)
			leg.knee.position.y = -bone
			for joint: Node3D in [leg.hip, leg.knee]:
				s.box(joint, Vector3.DOWN * bone * 0.5, Vector3(0.12, bone, 0.14), coat)
			s.box(leg.knee, Vector3(0, 0.05 - bone, 0.02), Vector3(0.13, 0.1, 0.17), "2e2a26")
			continue
		var lift: float = 0.08 if i==3 else 0.0
		s.box(horse,Vector3(x,(body_h-0.26)/2+lift,z),Vector3(0.12,body_h-0.26,0.14),coat)
		s.box(horse,Vector3(x,0.05+lift,z+0.02),Vector3(0.13,0.1,0.17),"2e2a26")
	# Neck up and forward out of the barrel, the head down to the post (or both down to the grass).
	var tilt: float = 0.55 if not grazing else -1.05
	var neck_y: float = body_h+0.4 if not grazing else body_h+0.1
	s.tilted_box(horse,Vector3(0,neck_y,long*0.36),Vector3(0.3,0.75,0.3),coat,Vector3(tilt,0,0))
	# The mane along the neck's upper side.
	var neck := Basis(Vector3.RIGHT,tilt)
	s.tilted_box(horse,Vector3(0,neck_y,long*0.36)+neck*Vector3(0,0.04,-0.17 if not grazing else 0.17),Vector3(0.1,0.7,0.08),mane,Vector3(tilt,0,0))
	var head := Node3D.new()
	head.position = Vector3(0,body_h+0.62 if not grazing else body_h-0.2,long*0.56)
	head.rotation.x = 0.35 if not grazing else 0.9
	horse.add_child(head)
	s.box(head,Vector3(0,-0.18,0.1),Vector3(0.26,0.36,0.44),coat)
	s.box(head,Vector3(0,-0.34,0.32),Vector3(0.22,0.18,0.14),Color(coat).darkened(0.25).to_html(false))
	if data.get("blaze",true):
		s.box(head,Vector3(0,-0.16,0.33),Vector3(0.06,0.3,0.01),"e8e2d8")
	for side: float in [-1.0,1.0]:
		s.tilted_box(head,Vector3(side*0.1,0.06,-0.08),Vector3(0.06,0.16,0.04),coat,Vector3(-0.3,0,side*0.3))
		s.box(head,Vector3(side*0.13,-0.1,0.18),Vector3(0.02,0.04,0.04),"1a1816")
	return body_h

## Its tail, stirring.
func _horse_tail(horse: Node3D, body_h: float, long: float, mane: String) -> void:
	var tail := Node3D.new()
	tail.position = Vector3(0,body_h+0.18,-long*0.36-0.09)
	horse.add_child(tail)
	s.tilted_box(tail,Vector3(0,-0.3,-0.06),Vector3(0.08,0.64,0.08),mane,Vector3(0.2,0,0))
	if ambience != null:
		ambience.sway(tail,float(Shapes.place_seed(roundi(root.position.x*8),0,roundi(root.position.z*8),3)%628)/100.0,0.25)

## 骆驼 (关北 A: the caravans at 槐阳城's gate, the camel pen of the 马市): a two-humped camel along
## the box's long axis, head at +z — standing, or `kneeling` (the default) with its legs folded
## under it, chewing; `coat` (dun), `wool` (the darker shag on humps and neck), `load` (bales
## roped between the humps).
func _camel(w: float, d: float) -> void:
	if data.has("livestock") and data.get("kneeling",true):
		Livestock.new().build(s,root,data,ambience,hitching_posts)
		return
	var coat: String = String(data.get("coat","a88a5e"))
	var wool: String = String(data.get("wool","7a5e3e"))
	var long: float = maxf(w,d)
	var along_x: bool = w > d
	var camel := Node3D.new()
	camel.rotation.y = PI/2 if along_x else 0.0
	root.add_child(camel)
	var kneeling: bool = data.get("kneeling",true)
	var body_h: float = 0.62 if kneeling else 1.35
	s.box(camel,Vector3(0,body_h,-0.05),Vector3(0.6,0.62,long*0.6),coat)
	for hump: float in [-0.18,0.2]:
		s.box(camel,Vector3(0,body_h+0.46,hump*long),Vector3(0.42,0.34,long*0.2),wool)
		s.box(camel,Vector3(0,body_h+0.66,hump*long),Vector3(0.26,0.12,long*0.12),wool)
	if kneeling:
		for i: int in 4:
			var x: float = -0.22 if i%2==0 else 0.22
			var z: float = long*0.26 if i<2 else -long*0.28
			s.box(camel,Vector3(x,0.14,z),Vector3(0.16,0.28,0.44),coat)
			s.box(camel,Vector3(x,0.06,z+(0.26 if i<2 else -0.26)),Vector3(0.18,0.12,0.2),"4a3e32")
	else:
		for i: int in 4:
			var x: float = -0.2 if i%2==0 else 0.2
			var z: float = long*0.24 if i<2 else -long*0.28
			s.box(camel,Vector3(x,(body_h-0.3)/2,z),Vector3(0.14,body_h-0.3,0.16),coat)
			s.box(camel,Vector3(x,0.06,z+0.03),Vector3(0.18,0.12,0.22),"4a3e32")
	# The long neck curving up and forward, the head carried high, chewing.
	var neck_base := Vector3(0,body_h+0.1,long*0.3)
	s.tilted_box(camel,neck_base+Vector3(0,0.35,0.15),Vector3(0.26,0.9,0.28),wool,Vector3(-0.5,0,0))
	s.tilted_box(camel,neck_base+Vector3(0,0.95,0.42),Vector3(0.24,0.6,0.26),coat,Vector3(0.25,0,0))
	var head := Node3D.new()
	head.position = neck_base+Vector3(0,1.22,0.5)
	camel.add_child(head)
	s.box(head,Vector3(0,0,0.14),Vector3(0.24,0.26,0.5),coat)
	s.box(head,Vector3(0,-0.08,0.42),Vector3(0.18,0.16,0.14),Color(coat).darkened(0.3).to_html(false))
	for side: float in [-1.0,1.0]:
		s.box(head,Vector3(side*0.1,0.14,-0.08),Vector3(0.06,0.1,0.05),coat)
		s.box(head,Vector3(side*0.12,0.04,0.2),Vector3(0.02,0.04,0.04),"1a1816")
	if data.get("load",false):
		s.box(camel,Vector3(0,body_h+0.5,0),Vector3(0.7,0.4,long*0.16),String(data.get("cloth","8a5a3a")))
		s.box(camel,Vector3(0,body_h+0.66,0),Vector3(0.74,0.04,long*0.44),"a08e62")
	var tail := Node3D.new()
	tail.position = Vector3(0,body_h+0.1,-long*0.42)
	camel.add_child(tail)
	s.tilted_box(tail,Vector3(0,-0.2,-0.04),Vector3(0.06,0.44,0.06),wool,Vector3(0.25,0,0))
	if ambience != null:
		ambience.sway(head,float(Shapes.place_seed(roundi(root.position.x*8),0,roundi(root.position.z*8),5)%628)/100.0,0.12)

func _colors(key: String, fallback: Array) -> Array:
	return data.get(key,fallback)

func _pick(colors: Array) -> String:
	return String(colors[rng.randi_range(0,colors.size()-1)])

## The near corner of a footprint for things set out in front of a stall (its +z side).
func _legs(w: float, d: float, height: float, wood: String) -> void:
	for x: float in [-w/2+0.08,w/2-0.08]:
		for z: float in [-d/2+0.08,d/2-0.08]:
			s.box(root,Vector3(x,height/2,z),Vector3(0.1,height,0.1),wood)

## 摊子: a trestle of boards under a slanting cloth awning on two poles, its wares on top
## and in baskets beneath. `goods`: greens, fruit, fish, meat, eggs, pottery, sweets, toys, tea,
## cloth, straw (sandals and hats), baskets; `awning`: two stripe colours (or [] for none).
func _stall(w: float, d: float) -> void:
	if data.has("drape"):
		Market.new().stall(s,root,ambience,w,d,data)
		return
	var wood: String = String(data.get("wood","7a5a3e"))
	var top: float = 0.82
	_legs(w,d*0.8,top,wood)
	s.box(root,Vector3(0,top,0),Vector3(w,0.08,d*0.8),String(data.get("board","a07a52")))
	s.box(root,Vector3(0,top+0.08,d*0.38),Vector3(w,0.1,0.05),wood)
	var awning: Array = data.get("awning",["c8bc94","5f7f8c"])
	if not awning.is_empty():
		for x: float in [-w/2+0.06,w/2-0.06]:
			s.box(root,Vector3(x,1.25,-d/2+0.06),Vector3(0.08,2.5,0.08),wood)
			s.box(root,Vector3(x,0.95,d/2-0.06),Vector3(0.07,1.9,0.07),wood)
		var stripes: int = maxi(3,ceili(w/0.36))
		var slope: float = atan2(2.5-1.9,d)
		var cloth := Node3D.new()
		cloth.position = Vector3(0,2.22,0)
		root.add_child(cloth)
		for stripe: int in stripes:
			var x: float = -w/2+(stripe+0.5)*w/stripes
			s.tilted_box(cloth,Vector3(x,0,0),Vector3(w/stripes+0.01,0.05,d+0.3),String(awning[stripe%awning.size()]),Vector3(slope,0,0))
			s.box(cloth,Vector3(x,-0.24,d/2+0.13),Vector3(w/stripes,0.2,0.04),String(awning[stripe%awning.size()]))
	if data.get("packed",false):
		Market.cover_stock(s,root,w,d,Color(String(awning[0]) if not awning.is_empty() else "78604b"))
		return
	_wares(String(data.get("goods","greens")),w,d*0.8,top+0.06)
	# Baskets and a sack under the boards.
	for i: int in maxi(1,floori(w/0.9)):
		var at := Vector3(-w/2+0.4+i*0.9,0,-d*0.1)
		s.box(root,at+Vector3(0,0.18,0),Vector3(0.36,0.34,0.36),_pick(["a68a55","b89a5e","947a4a"]))

func _wares(goods: String, w: float, d: float, y: float) -> void:
	var count: int = maxi(2,floori(w/0.32))
	for i: int in count:
		var x: float = -w/2+0.18+i*(w-0.36)/maxf(1,count-1)
		for row: int in 2:
			var z: float = (row-0.5)*d*0.45
			var at := Vector3(x+rng.randf_range(-0.03,0.03),y,z)
			match goods:
				"greens":
					s.box(root,at+Vector3(0,0.07,0),Vector3(0.24,0.14,0.2),_pick(["5f8a3c","74a04a","8db35a","4f7a35"]))
					s.box(root,at+Vector3(0.05,0.15,0),Vector3(0.1,0.06,0.16),_pick(["d9dcc0","c9b44a"]))
				"fruit":
					for f: int in 3:
						s.box(root,at+Vector3((f-1)*0.08,0.06+f%2*0.07,0),Vector3(0.09,0.09,0.09),_pick(["d28a3a","c9452f","e0c04e","9ab04a"]))
				"fish":
					s.box(root,at+Vector3(0,0.025,0),Vector3(0.3,0.05,0.4),"5b6c6a")
					s.tilted_box(root,at+Vector3(0,0.07,0),Vector3(0.08,0.06,0.3),_pick(["9eb3b0","b9c6bd","7f948f"]),Vector3(0,rng.randf_range(-0.5,0.5),0))
				"meat":
					s.box(root,at+Vector3(0,0.06,0),Vector3(0.26,0.12,0.22),_pick(["9e3a32","b5473b","c4655a"]))
					s.box(root,at+Vector3(0.06,0.13,0),Vector3(0.1,0.04,0.18),"e6d6c2")
				"eggs":
					s.box(root,at+Vector3(0,0.05,0),Vector3(0.26,0.1,0.26),"a68a55")
					for e: int in 3:
						s.box(root,at+Vector3((e-1)*0.07,0.12,0.02*e),Vector3(0.06,0.07,0.06),"efe6cf")
				"pottery":
					s.box(root,at+Vector3(0,0.12,0),Vector3(0.2,0.24,0.2),_pick(["8b5440","6b4a35","5d7f78","b08a5e"]))
					s.box(root,at+Vector3(0,0.26,0),Vector3(0.12,0.05,0.12),"473b2c")
				"sweets":
					s.box(root,at+Vector3(0,0.03,0),Vector3(0.26,0.05,0.26),"d9cfb4")
					s.box(root,at+Vector3(0,0.08,0),Vector3(0.16,0.06,0.16),_pick(["d65a4a","e6b85c","f1e3bd","c47aa0"]))
				"toys":
					s.box(root,at+Vector3(0,0.1,0),Vector3(0.12,0.2,0.12),_pick(["c8432f","3f6a8f","e2c25c","5d8160"]))
					s.box(root,at+Vector3(0,0.23,0),Vector3(0.1,0.08,0.1),"efe0c0")
				"tea":
					s.box(root,at+Vector3(0,0.08,0),Vector3(0.22,0.16,0.22),_pick(["5d7f78","8b5440","6b5a3e"]))
					s.box(root,at+Vector3(0,0.18,0),Vector3(0.12,0.04,0.12),"c0392b")
				"cloth":
					s.box(root,at+Vector3(0,0.06+row*0.02,0),Vector3(0.26,0.12,0.36),_pick(["4a6f8f","b4473a","d6b862","5d8160","a77ba0","e8e0cc"]))
				"straw":
					s.box(root,at+Vector3(0,0.03,0),Vector3(0.24,0.05,0.34),"c4ad72")
					s.box(root,at+Vector3(0,0.08,0),Vector3(0.16,0.05,0.2),"b39a5c")
				"glass":
					# 番坊's glass: strings of beads on a felt, a cup or two among them, catching the light.
					s.box(root,at+Vector3(0,0.012,0),Vector3(0.28,0.02,0.34),"7a2a2a")
					for bead: int in 4:
						s.box(root,at+Vector3(-0.09+bead*0.06,0.04,rng.randf_range(-0.1,0.1)),Vector3(0.05,0.05,0.05),_pick(["3a8ac8:gloss","4ab89a:gloss","d8a040:gloss","c84a6a:gloss","e8e0f0:gloss"]))
					if rng.randf() < 0.4:
						s.box(root,at+Vector3(0.06,0.1,0.08),Vector3(0.08,0.16,0.08),_pick(["6ac0d8:gloss","a8d8a0:gloss","e8c878:gloss"]))
				"spice":
					# Sacks with their mouths rolled down, a heap of colour in each.
					s.box(root,at+Vector3(0,0.1,0),Vector3(0.26,0.2,0.26),_pick(["b89a6a","a88a5a","c8aa78"]))
					s.box(root,at+Vector3(0,0.21,0),Vector3(0.2,0.06,0.2),_pick(["d8a020","b8381e","3a2a1e","c8862a","e8d8a0","8a4a2a"]))
				"copper":
					# Kettles with long spouts and hammered plates.
					if (i+row)%2 == 0:
						s.box(root,at+Vector3(0,0.1,0),Vector3(0.16,0.2,0.16),_pick(["b8733a:gloss","c88a4a:gloss","a8622e:gloss"]))
						s.box(root,at+Vector3(0,0.23,0),Vector3(0.06,0.06,0.06),"8a4a22")
						s.tilted_box(root,at+Vector3(0.12,0.14,0),Vector3(0.12,0.03,0.03),"b8733a:gloss",Vector3(0,0,0.6))
					else:
						s.tilted_box(root,at+Vector3(0,0.12,0),Vector3(0.26,0.26,0.02),_pick(["c88a4a:gloss","d89a5a:gloss","b8733a:gloss"]),Vector3(-0.5,0,0))
				_:
					s.box(root,at+Vector3(0,0.12,0),Vector3(0.24,0.24,0.24),_pick(["a68a55","b89a5e","947a4a"]))

## A hand cart: a bed on two spoked wheels, its shafts resting on the ground, loaded with
## `cargo` (sacks, crates, jars, firewood, none). `flag`: an escort's banner on a staff (镖旗).
func _cart(w: float, d: float) -> void:
	if data.get("mule", false) and data.get("covered", false):
		const OilclothCart = preload("res://presentation/voxel/props/voxel_oilcloth_cart.gd")
		OilclothCart.new().build(s, root, data, w, d, ambience)
		return
	if data.get("broken", false):
		_broken_cart(w, d)
		return
	if data.has("watch_lamp"):
		Stockyard.watch_lamp(s,root,Vector3(w*0.31,0.72,-d*0.27),data["watch_lamp"])
	var wood: Array = _colors("colors",["7a5a3e","8a6a45","6a4c33"])
	var bed_y: float = 0.72
	s.box(root,Vector3(0,bed_y,0),Vector3(w*0.62,0.1,d*0.92),String(wood[0]))
	for x: float in [-w*0.31,w*0.31]:
		s.box(root,Vector3(x,bed_y+0.2,0),Vector3(0.07,0.32,d*0.92),String(wood[1]))
	for x: float in [-w*0.2,w*0.2]:
		s.tilted_box(root,Vector3(x,0.42,d*0.62),Vector3(0.08,0.08,d*0.62),String(wood[2]),Vector3(0.62,0,0))
	for side: float in [-1.0,1.0]:
		var wheel := Node3D.new()
		wheel.position = Vector3(side*(w*0.36+0.06),0.5,-d*0.05)
		root.add_child(wheel)
		for spoke: int in 8:
			var a: float = spoke*TAU/8.0
			s.box(wheel,Vector3(0,sin(a)*0.43,cos(a)*0.43),Vector3(0.08,0.22,0.22),"4f3a29")
			s.tilted_box(wheel,Vector3(0,sin(a)*0.2,cos(a)*0.2),Vector3(0.04,0.4,0.04),"6a4c33",Vector3(-a,0,0))
		s.box(wheel,Vector3.ZERO,Vector3(0.14,0.14,0.14),"3d3530")
	var cargo: String = String(data.get("cargo","sacks"))
	var packing := cargo == "sacks" and data.has("packer")
	var perches := PackedVector3Array()
	for i: int in 4:
		var at := Vector3((i%2-0.5)*w*0.3,bed_y+0.05,(floori(i/2.0)-0.5)*d*0.42)
		if packing and i < 2:
			at.z = -d * 0.31 # Leave the packer a foothold between the sacks.
		match cargo:
			"sacks":
				s.shard(root,at+Vector3(0,0.24,0),Vector3(0.5,0.42,0.6),_pick(["b09a69","bdaa7b","a78f5d"]),i)
				if data.has("sparrows"):
					perches.append(at+Vector3.UP*0.45)
					# Gather each sack at the shoulder, clear of the bird's feet.
					s.box(root,at+Vector3(0,0.42,-0.18),Vector3(0.11,0.13,0.08),"8f663c")
					s.box(root,at+Vector3(0,0.51,-0.18),Vector3(0.16,0.06,0.1),"c6a877")
			"crates":
				s.box(root,at+Vector3(0,0.24,0),Vector3(0.5,0.46,0.5),_pick(["8a6a45","9a7a52"]))
				s.box(root,at+Vector3(0,0.24,0.255),Vector3(0.06,0.46,0.02),"4f3c2c")
			"jars":
				s.box(root,at+Vector3(0,0.24,0),Vector3(0.38,0.46,0.38),_pick(["6b4a35","7b5a3e"]))
				s.box(root,at+Vector3(0,0.5,0),Vector3(0.26,0.06,0.26),"b23a2b")
			"firewood":
				s.tilted_box(root,at+Vector3(0,0.14,0),Vector3(0.12,0.12,0.9),_pick(["7a5f43","8c6e4c"]),Vector3(0,0.1*i,0))
			"stone":
				# Cut stone from the quarry: heavy blocks, the cart bed sagging under them.
				s.shard(root,at+Vector3(0,0.2,0),Vector3(0.5,0.34,0.62),_pick(_colors("stones",["8a8c80","7d8074","969688","74786d"])),i,0.1*i)
				if i%2==0:
					s.shard(root,at+Vector3(0.05,0.52,0.05),Vector3(0.4,0.28,0.44),_pick(_colors("stones",["8a8c80","7d8074","969688"])),i+3,0.3)
	if cargo=="stone":
		# Bind the split stones down to the bed with two turns of hemp.
		for z: float in [-0.22*d,0.22*d]:
			for side: float in [-1.0,1.0]:
				_span(root,Vector3(side*w*0.33,bed_y,z),Vector3(side*w*0.21,bed_y+0.75,z),0.045,"cc9c55")
			s.box(root,Vector3(0,bed_y+0.75,z),Vector3(w*0.46,0.045,0.048),"d6b275")
			s.box(root,Vector3(-w*0.31,bed_y+0.2,z),Vector3(0.09,0.12,0.13),"a77940")
	if packing:
		_pack_cart(w, d, bed_y + 0.05)
	elif cargo in ["crates","sacks"] and data.get("covered",false):
		s.box(root,Vector3(0,bed_y+0.55,0),Vector3(w*0.66,0.08,d*0.86),String(data.get("tarp","6f6a52")))
	elif not perches.is_empty():
		preload("res://presentation/voxel/props/voxel_grain_sparrows.gd").draw(s,root,ambience,perches,int(data["sparrows"]))
	if data.has("flag"):
		var staff := Node3D.new()
		staff.position = Vector3(w*0.25,bed_y,-d*0.38)
		root.add_child(staff)
		s.box(staff,Vector3(0,1.3,0),Vector3(0.07,2.6,0.07),"5b4433")
		var cloth := Node3D.new()
		cloth.position = Vector3(0.04,2.5,0)
		staff.add_child(cloth)
		s.box(cloth,Vector3(0.36,-0.32,0),Vector3(0.68,0.64,0.03),String(data.get("cloth","b8412f")))
		for tooth: int in 4:
			s.box(cloth,Vector3(0.06+tooth*0.18,-0.7,0),Vector3(0.1,0.12,0.03),String(data.get("trim","e2c25c")))
		var title := Label3D.new()
		title.text = VoxelLettering.words(data, "flag")
		title.position = Vector3(0.36,-0.32,0.03)
		title.pixel_size = 0.008
		title.font_size = 56
		title.outline_size = 0
		title.modulate = Color(String(data.get("letters","f1e3bd")))
		VoxelLettering.lay(title,Vector2(0.62,0.58))
		cloth.add_child(title)
		if ambience != null:
			ambience.flutter(cloth,root.position.x)

## One wheel still on the axle. Tip the whole bed towards the bare pin in
## the dirt. Keep the loose end of the lashing on the ground beside it.
func _broken_cart(w: float, d: float) -> void:
	var wood := _colors("colors", ["95603b", "75432c", "532f24"])
	var iron := "3e3330"
	var cord := "dfae64"
	var before := s.frame
	var scale_by := minf(maxf(w, d) / 1.5, minf(w, d))
	var turn := Basis(Vector3.UP, 0.0 if w >= d else PI / 2.0)
	var floor_frame := before * Transform3D(turn.scaled(Vector3.ONE * scale_by), Vector3.ZERO)
	var bed := Transform3D(Basis.from_euler(Vector3(-0.42, 0, 0.26)), Vector3(0.07, 0.27, 0))
	s.frame = floor_frame * bed
	s.box(root, Vector3.ZERO, Vector3(0.115, 0.115, 0.98), wood[2])
	s.box(root, Vector3(0, 0, -0.48), Vector3(0.14, 0.14, 0.068), iron)
	var hub := Vector3(0, 0, 0.43)
	for i: int in 12:
		var angle := i * TAU / 12.0
		var radial := Vector3(cos(angle), sin(angle), 0)
		var rim := hub + radial * 0.432
		s.tilted_box(root, rim, Vector3(0.091, 0.24, 0.094), wood[1], Vector3(0, 0, angle))
		s.tilted_box(root, rim + radial * 0.042, Vector3(0.03, 0.255, 0.105), iron, Vector3(0, 0, angle))
		if i % 3 != 2:
			_span(root, hub, rim, 0.043, wood[0])
	s.box(root, hub, Vector3(0.19, 0.19, 0.16), iron)
	s.box(root, hub + Vector3.BACK * 0.092, Vector3(0.1, 0.1, 0.046), cord)
	# Uneven ends where the shafts snapped. The rear rail lost a stave.
	for side: int in [-1, 1]:
		var tip := -0.82 if side < 0 else -0.56
		var z := side * 0.219
		_span(root, Vector3(tip, 0.095, z), Vector3(0.54, 0.095, z), 0.096, wood[2])
		s.box(root, Vector3(tip - 0.04, 0.079, z), Vector3(0.099, 0.048, 0.066), "c38a4c")
		s.box(root, Vector3(0.47, 0.36, z), Vector3(0.075, 0.61, 0.085), wood[2])
	for plank: int in 6:
		var length := 0.54 if plank == 4 else 0.89 - (plank % 3) * 0.046
		s.box(root, Vector3(0.53 - length * 0.5, 0.18, (plank - 2.5) * 0.11),
			Vector3(length, 0.08, 0.105), wood[plank % 2])
	s.box(root, Vector3(0.53, 0.55, 0), Vector3(0.072, 0.1, 0.69), wood[0])
	# A torn cover still caught over the rear rail under one turn of rope.
	var cloth := String(data.get("tarp", "af3926"))
	s.box(root, Vector3(0.47, 0.633, 0), Vector3(0.27, 0.088, 0.415), cloth)
	s.box(root, Vector3(0.36, 0.42, 0), Vector3(0.056, 0.411, 0.412), cloth)
	s.box(root, Vector3(0.445, 0.676, 0), Vector3(0.074, 0.039, 0.413), "d96637")
	for i: int in 5:
		var drop := 0.19 + (i * 2 % 5) * 0.042
		s.box(root, Vector3(0.601, 0.658 - drop * 0.5, (i - 2) * 0.083), Vector3(0.058, drop, 0.083), cloth)
	s.box(root, Vector3(0.63, 0.531, 0), Vector3(0.025, 0.031, 0.411), "e1a039")
	var knot := Vector3(0.13, 0.26, -0.34)
	s.box(root, knot, Vector3(0.085, 0.08, 0.075), cord)
	_span(root, knot, Vector3(0.36, 0.68, -0.108), 0.042, cord)
	_span(root, Vector3(0.36, 0.68, -0.108), Vector3(0.61, 0.68, -0.108), 0.042, cord)
	_span(root, Vector3(0.61, 0.68, -0.108), Vector3(0.65, 0.39, -0.108), 0.042, cord)
	s.frame = floor_frame
	var end := bed * knot
	for point: Vector3 in [Vector3(0.04, 0.055, -0.54), Vector3(-0.19, 0.05, -0.57),
			Vector3(-0.38, 0.04, -0.4), Vector3(-0.53, 0.05, -0.46)]:
		_span(root, end, point, 0.041, cord)
		end = point
	s.tilted_box(root, Vector3(-0.54, 0.069, 0.055), Vector3(0.39, 0.072, 0.11), wood[0], Vector3(0, 0.47, 0))
	s.frame = before

## A folded rug behind the trader, a striped cover being lashed over the front pair of sacks.
func _pack_cart(w: float, d: float, floor_y: float) -> void:
	var wool := String(data.get("tarp", "a43725"))
	var trim := String(data.get("trim", "eeaf4d"))
	var rug := Vector3(0, floor_y + 0.49, -d * 0.31)
	for layer: int in 3:
		s.box(root, rug + Vector3.UP * (0.073 * layer), Vector3(w * 0.57, 0.074, d * 0.14),
			trim if layer == 1 else "275956")
	for side: int in [-1, 1]:
		s.box(root, rug + Vector3(side * w * 0.16, -0.14, 0), Vector3(0.055, 0.68, d * 0.15), "874b30")
	var top := Vector3(0, floor_y + 0.48, d * 0.21)
	s.box(root, top, Vector3(w * 0.59, 0.079, d * 0.24), wool)
	s.box(root, top + Vector3(0, -0.155, d * 0.12), Vector3(w * 0.59, 0.38, 0.06), wool)
	for band: int in 3:
		var dye := "234749" if band == 1 else trim
		s.box(root, top + Vector3(0, 0.041, d * (0.04 + band * 0.025)), Vector3(w * 0.59, 0.022, d * 0.021), dye)
		s.box(root, top + Vector3(0, -0.08 - 0.068 * band, d * 0.12 + 0.031), Vector3(w * 0.59, 0.02, 0.02), dye)
	for fringe: int in 9:
		s.box(root, top + Vector3(w * 0.062 * (fringe - 4), -0.36, d * 0.12),
			Vector3(0.061, 0.085 + 0.049 * (fringe % 2), 0.05), trim)
	var knot := top + Vector3(0, 0.062, -d * 0.05)
	s.box(root, knot, Vector3(w * 0.59, 0.052, 0.059), "dbac68")
	s.box(root, knot, Vector3(0.141, 0.104, 0.109), "f6d489")
	for side: int in [-1, 1]:
		_span(root, knot + Vector3.RIGHT * (side * w * 0.29),
			Vector3(side * w * 0.35, floor_y, knot.z), 0.055, "c09154")
	var packer := CartPacker.new()
	packer.name = "CartPacker"
	packer.configure(data["packer"])
	packer.air = ambience
	packer.centre = root.position + Vector3.UP * (floor_y + 1.0)
	packer.delay = Shapes.spot_rng(root.position).randf_range(0.1, 3.8)
	packer.position = Vector3(0, floor_y, -d * 0.046)
	packer.knot = knot - packer.position
	root.add_child(packer)


class CartPacker extends Bystander:
	var knot: Vector3
	var cords: Array[Node3D] = []

	func _prop() -> void:
		for i: int in 2:
			var cord := Node3D.new()
			add_child(cord)
			_held(cord, Vector3.ZERO, Vector3(0.05, 0.05, 1), "f5ce80")
			cords.append(cord)

	func _work() -> void:
		# Reach down, cinch twice and glance up the street with the ends still in hand.
		var t := fposmod(clock + 0.58 * sin(0.83 * clock), 7.2)
		var bend := smoothstep(0.0, 1.32, t) - smoothstep(3.15, 4.55, t)
		var tug := smoothstep(1.5, 1.93, t) - smoothstep(2.07, 2.79, t) \
			+ smoothstep(2.86, 3.22, t) - smoothstep(3.42, 4.32, t)
		var glance := smoothstep(4.51, 5.38, t) - smoothstep(6.15, 7.16, t)
		torso.rotation = Vector3(0.12 + 0.82 * bend - 0.47 * tug, 0.77 * glance, 0.07 * tug)
		var hip := Vector3.UP * 0.59
		torso.position = hip - torso.basis * hip + Vector3.UP * _breath()
		for i: int in 2:
			arms[i].rotation = Vector3(-0.67 - 0.64 * bend - 0.39 * tug, 0, (1 - 2 * i) * (0.71 * bend - 1.02 * tug))
			var line := to_local(hand(i)) - knot
			var axis := Basis.looking_at(line, Vector3.RIGHT).scaled_local(Vector3(1, 1, line.length()))
			cords[i].transform = Transform3D(axis, knot + line * 0.5)


## 车马行的车 (native; DECISIONS「车马行」): a two-wheeled cart under an arched oilcloth hood, a
## curtain hung at its back, a horse in its shafts at +z along the box's long axis, a pennant
## saying 车马行 on a staff at the back corner (read from either side, so from either view), and
## the driver sat on the front of the bed with his whip and 斗笠, waiting for a fare. `hood` the
## oilcloth, `curtain`, `colors` the wood, `coat` / `mane` / `blaze` the horse's, `pennant` its
## cloth, `driver` (false: the seat is empty), `driver_coat`, `hat`.
func _coach(w: float, d: float) -> void:
	var long: float = maxf(w,d)
	var wide: float = minf(w,d)
	var coach := Node3D.new()
	coach.rotation.y = PI/2 if w > d else 0.0
	root.add_child(coach)
	var wood: Array = _colors("colors",["6a4c33","7a5a3e","56402e"])
	var hood: String = String(data.get("hood","3e4a5a"))
	var cart_len: float = long*0.44
	var cart_z: float = -long*0.26
	var bed_y: float = 0.82
	var front: float = cart_z+cart_len/2.0
	s.box(coach,Vector3(0,bed_y,cart_z),Vector3(wide*0.8,0.12,cart_len),String(wood[0]))
	for side: float in [-1.0,1.0]:
		s.box(coach,Vector3(side*wide*0.4,bed_y+0.17,cart_z),Vector3(0.06,0.24,cart_len),String(wood[1]))
	# The hood: an arch of oilcloth slats over the bed, a little shorter than it at the front.
	var arch: float = wide*0.43
	var slats: int = 7
	for i: int in slats:
		var a: float = PI*float(i)/float(slats-1)
		var at := Vector3(cos(a)*arch,bed_y+0.28+sin(a)*arch*1.15,cart_z-cart_len*0.06)
		s.tilted_box(coach,at,Vector3(arch*0.62,0.07,cart_len*0.84),hood,Vector3(0,0,a+PI/2.0))
	s.box(coach,Vector3(0,bed_y+0.28+arch*0.55,cart_z-cart_len*0.47),Vector3(arch*1.5,arch*1.1,0.04),String(data.get("curtain","8a3a2a")))
	# Two spoked wheels.
	for side: float in [-1.0,1.0]:
		var wheel := Node3D.new()
		wheel.position = Vector3(side*(wide*0.44+0.07),0.56,cart_z)
		coach.add_child(wheel)
		for spoke: int in 10:
			var a: float = spoke*TAU/10.0
			s.box(wheel,Vector3(0,sin(a)*0.5,cos(a)*0.5),Vector3(0.09,0.22,0.22),"4a3626")
			s.tilted_box(wheel,Vector3(0,sin(a)*0.24,cos(a)*0.24),Vector3(0.04,0.46,0.04),String(wood[2]),Vector3(-a,0,0))
		s.box(wheel,Vector3.ZERO,Vector3(0.16,0.16,0.16),"3a322c")
	# The shafts from the bed to the horse's shoulders, a yoke across.
	var horse_long: float = long*0.5
	var horse_z: float = long*0.22
	var shoulder: float = horse_z+horse_long*0.2
	for side: float in [-1.0,1.0]:
		var from := Vector3(side*wide*0.3,bed_y-0.02,front)
		var to := Vector3(side*0.33,1.0,shoulder)
		var span: Vector3 = to-from
		s.tilted_box(coach,(from+to)/2.0,Vector3(0.07,0.07,span.length()),String(wood[2]),Vector3(-atan2(span.y,Vector2(span.x,span.z).length()),atan2(span.x,span.z),0))
	s.box(coach,Vector3(0,1.38,shoulder),Vector3(0.74,0.08,0.1),String(wood[1]))
	var horse := Node3D.new()
	horse.position = Vector3(0,0,horse_z)
	coach.add_child(horse)
	var mane: String = String(data.get("mane","2a2420"))
	var body_h: float = _horse_body(horse,horse_long,String(data.get("coat","6a4632")),mane)
	s.box(horse,Vector3(0,body_h+0.3,horse_long*0.14),Vector3(0.36,0.1,0.18),String(data.get("curtain","8a3a2a")))
	_horse_tail(horse,body_h,horse_long,mane)
	var staff := Node3D.new()
	staff.position = Vector3(wide*0.4,bed_y,cart_z-cart_len*0.44)
	coach.add_child(staff)
	s.box(staff,Vector3(0,0.95,0),Vector3(0.06,1.9,0.06),"5b4433")
	var pennant := Node3D.new()
	pennant.position = Vector3(0.03,1.84,0)
	staff.add_child(pennant)
	s.box(pennant,Vector3(0.33,-0.22,0),Vector3(0.62,0.4,0.03),String(data.get("pennant","b8412f")))
	for side: float in [1.0,-1.0]:
		var title := Label3D.new()
		title.text = TranslationServer.translate("车马行")
		title.position = Vector3(0.33,-0.22,0.02*side)
		title.rotation.y = 0.0 if side > 0.0 else PI
		title.pixel_size = 0.0045
		title.font_size = 40
		title.outline_size = 0
		title.modulate = Color("f1e3bd")
		VoxelLettering.lay(title,Vector2(0.56,0.35))
		pennant.add_child(title)
	if ambience != null:
		ambience.flutter(pennant,root.position.x)
	if not data.get("driver",true):
		return
	# The driver on the front of the bed, his legs over its edge, the whip up.
	var driver := Node3D.new()
	driver.position = Vector3(-wide*0.12,bed_y+0.06,front-0.22)
	coach.add_child(driver)
	var coat: String = String(data.get("driver_coat","4a5866"))
	s.box(driver,Vector3(0,0.06,0.2),Vector3(0.3,0.12,0.34),"3a3a40")
	s.box(driver,Vector3(0,-0.2,0.36),Vector3(0.26,0.4,0.1),"3a3a40")
	s.box(driver,Vector3(0,0.36,0),Vector3(0.36,0.5,0.26),coat)
	s.box(driver,Vector3(0,0.74,0.02),Vector3(0.22,0.24,0.22),"d2a07a")
	s.box(driver,Vector3(0,0.9,0.02),Vector3(0.62,0.04,0.62),String(data.get("hat","c8a868")))
	s.box(driver,Vector3(0,0.96,0.02),Vector3(0.3,0.08,0.3),String(data.get("hat","c8a868")))
	s.box(driver,Vector3(0.22,0.42,0.14),Vector3(0.1,0.32,0.1),coat)
	s.tilted_box(driver,Vector3(0.26,0.88,0.42),Vector3(0.03,0.03,0.9),"5a4433",Vector3(-0.9,0,0))


## 水缸: a great glazed vat of water (for fire and for the kitchen), a ladle on its rim. By its
## place taller or squatter, the glaze a shade off, a crack down one side on some, a plank lid
## (`lid`, else now and then) on some, the ladle laid across it any old way.
func _water_vat(w: float) -> void:
	var vary: RandomNumberGenerator = Shapes.spot_rng(root.position)
	var glaze: String = Shapes.tinted(String(data.get("glaze","4d5b55")),vary,0.05)
	var h: float = vary.randf_range(0.9,1.08)
	s.box(root,Vector3(0,0.42*h,0),Vector3(w*0.82,0.8*h,w*0.82),glaze)
	s.box(root,Vector3(0,0.12*h,0),Vector3(w*0.66,0.22*h,w*0.66),glaze)
	s.box(root,Vector3(0,0.84*h,0),Vector3(w*0.92,0.08,w*0.92),"6b7a72")
	s.box(root,Vector3(0,0.82*h,0),Vector3(w*0.7,0.02,w*0.7),"3e5f63:gloss")
	if vary.randf()<0.4:
		var a: float = vary.randf()*TAU
		s.tilted_box(root,Vector3(cos(a)*w*0.41,0.5*h,sin(a)*w*0.41),Vector3(0.02,0.36*h,0.02),Color(glaze.get_slice(":",0)).darkened(0.35).to_html(false),Vector3(0,-a,vary.randf_range(-0.3,0.3)))
	s.tilted_box(root,Vector3(w*0.25,0.92*h,0),Vector3(0.05,0.05,0.6),"8a6a45",Vector3(0,vary.randf()*TAU,0.3))
	if data.get("lid",vary.randf()<0.3):
		s.tilted_box(root,Vector3(-w*0.12,0.9*h,0),Vector3(w*0.55,0.06,w*0.85),"8a6a45",Vector3(0,0.4,0.08))

## 柴堆: split logs stacked crosswise against a wall, a bundle of kindling on top.
func _firewood(w: float, d: float) -> void:
	var bark: Array = _colors("colors",["7a5f43","8c6e4c","6a5039","a3845d"])
	var layers: int = int(data.get("layers",5))
	for layer: int in layers:
		var across: bool = layer%2==1
		var count: int = maxi(2,floori((d if across else w)/0.2))
		for i: int in count:
			var offset: float = -((d if across else w)/2)+0.1+i*((d if across else w)-0.2)/maxf(1,count-1)
			var at := Vector3(0 if across else offset,0.09+layer*0.17,offset if across else 0)
			s.box(root,at,Vector3(w*0.95 if across else 0.16,0.16,0.16 if across else d*0.95),_pick(bark))
			s.box(root,at+(Vector3(w*0.48,0,0) if across else Vector3(0,0,d*0.48)),Vector3(0.02 if across else 0.13,0.13,0.13 if across else 0.02),"c9ad7c")
	s.box(root,Vector3(0,0.12+layers*0.17,0),Vector3(w*0.6,0.12,d*0.4),"8f7a52")
	s.box(root,Vector3(0,0.13+layers*0.17,0),Vector3(0.05,0.13,d*0.42),"5c4a35")

## 货担: a pedlar's shoulder pole set down between two deep baskets.
func _carry_pole() -> void:
	if data.has("strata"):
		Excavation.new(s, root).yoke(data["strata"], data.get("broken", false))
		return
	var goods: Array = _colors("colors",["d28a3a","5f8a3c","c9452f"])
	for z: float in [-0.55,0.55]:
		s.box(root,Vector3(0,0.24,z),Vector3(0.42,0.44,0.42),"a68a55")
		s.box(root,Vector3(0,0.47,z),Vector3(0.36,0.06,0.36),String(goods[0 if z<0 else 1]))
		for rope: float in [-0.17,0.17]:
			s.tilted_box(root,Vector3(rope,0.62,z),Vector3(0.02,0.36,0.02),"b09a6c",Vector3(0,0,-rope*1.5))
	s.tilted_box(root,Vector3(0.05,0.62,0),Vector3(0.07,0.06,1.7),"8a6a45",Vector3(0,0.15,0.05))

## 茶垄 (eroad4.c): a picked strip exposes the dark old leaves below the new flush.
## Keep the two foliage colours and three shoots on the original scenery stream.
func _tea_bushes(w: float, d: float) -> void:
	var leaves: Array = _colors("colors",["174739","256443","43864a"])
	var tips: Array = _colors("tips",["98cc45","bcde5b","e0e87d"])
	var height: float = float(data.get("height",0.8))
	var length := maxf(w,d)
	var along := Vector3.RIGHT if w>=d else Vector3.BACK
	var across := Vector3(along.z,0,along.x)
	var span := maxf(minf(w,d)*1.15,1.06)
	var count: int = maxi(1,floori(length/0.55))
	var pitch := length/count
	var vary := Shapes.spot_rng(root.position)
	var picked := vary.randi_range(-3,count-1)
	for i: int in count:
		var at := along*((i+0.5)*pitch-length*0.5)
		var cut := i>=picked and i<picked+3
		var h := height*rng.randf_range(0.92,1.14)*(0.82 if cut else 1.0)
		var lower := _pick(leaves)
		var upper := _pick(leaves)
		var flush := Color(String(tips[0]))
		var crown := Color(upper).lerp(flush,0.2 if cut else 0.64).to_html(false)
		s.box(root,at+Vector3.UP*h*0.2,Vector3(0.12,h*0.4,0.12),"543e2b")
		s.box(root,at+Vector3.UP*h*0.5,along*pitch+across*span*0.62+Vector3.UP*h*0.52,lower)
		s.box(root,at+Vector3.UP*h*0.84,along*pitch*0.97+across*span*0.66+Vector3.UP*h*0.36,crown)
		# The sides spill over in short, staggered steps between the woody stems.
		for side: float in [-1.0,1.0]:
			for half: float in [-1.0,1.0]:
				var cheek := at+along*pitch*half*0.25+across*side*span*0.34
				var tall := h*vary.randf_range(0.29,0.5)
				var green := String(leaves[vary.randi_range(0,leaves.size()-1)])
				var width := span*vary.randf_range(0.31,0.4)
				s.box(root,cheek+Vector3.UP*(h*0.32+tall/2),along*pitch*0.5+across*width+Vector3.UP*tall,green)
				var edge := cheek+Vector3.UP*(h*0.41+tall)
				var young := Color(green).lerp(flush,vary.randf_range(0.24,0.51)).to_html(false)
				s.box(root,edge,along*pitch*0.48+across*width*0.71+Vector3.UP*h*0.18,young)
		for tip: int in 3:
			var bud := at+along*pitch*rng.randf_range(-0.29,0.29)
			bud += across*span*((tip-1)*0.22+rng.randf_range(-0.06,0.06))+Vector3.UP*h*1.02
			var fresh := _pick(tips)
			if cut and tip>0:
				continue
			var leaf := across if tip%2==0 else along
			s.box(root,bud,Vector3(0.18,vary.randf_range(0.1,0.16),0.18)+leaf*0.13,fresh)
			if not cut and vary.randf()<0.58:
				s.box(root,bud+leaf*0.08+Vector3.UP*0.1,Vector3(0.095,0.13,0.095),tips[-1])

## 茶篓: a deep picker's basket with fresh leaves heaped in it.
func _tea_basket() -> void:
	if data.has("leaves"):
		var vary := Shapes.spot_rng(root.position)
		var tea := String(data["leaves"])
		# Tapered wicker, a woven lip and a loop that reaches both sides of the rim.
		s.box(root,Vector3(0,0.11,0),Vector3(0.34,0.22,0.34),"936336")
		s.box(root,Vector3(0,0.33,0),Vector3(0.42,0.24,0.42),"bd9352")
		for y: float in [0.22,0.32,0.44]:
			s.box(root,Vector3(0,y,0),Vector3(0.45,0.04,0.45),"795331")
		for side: float in [-1.0,1.0]:
			s.box(root,Vector3(side*0.206,0.51,0),Vector3(0.046,0.3,0.055),"d5ae6d")
		s.box(root,Vector3(0,0.66,0),Vector3(0.45,0.05,0.055),"ac8148")
		s.box(root,Vector3(0,0.46,0),Vector3(0.36,0.045,0.36),tea)
		for i: int in vary.randi_range(3,7):
			var at := Vector3(vary.randf_range(-0.12,0.12),0.49,vary.randf_range(-0.14,0.14))
			s.box(root,at,Vector3(0.13,0.07,0.075),Shapes.tinted(tea,vary,0.14))
		return
	s.box(root,Vector3(0,0.24,0),Vector3(0.38,0.46,0.38),"a68a55")
	for band: float in [0.12,0.36]:
		s.box(root,Vector3(0,band,0),Vector3(0.41,0.04,0.41),"8a7044")
	s.box(root,Vector3(0,0.5,0),Vector3(0.32,0.08,0.32),"6f9a4e")
	s.tilted_box(root,Vector3(0,0.6,0.2),Vector3(0.3,0.04,0.04),"8a7044",Vector3(0.6,0,0))

## 羊皮: each colour is a fleece pegged up to air, hanging by the two front legs.
func _pelt_rack(w: float, d: float, wood: String, pelts: Array) -> void:
	const RAIL := 1.86
	for x: float in [-w*0.45,w*0.45]:
		s.box(root,Vector3(x,1,0),Vector3(0.11,2,0.12),wood)
		s.box(root,Vector3(x,0.075,0),Vector3(0.158,0.15,d*0.88),wood)
		for side: float in [-1.0,1.0]:
			s.tilted_box(root,Vector3(x,0.33,side*d*0.15),Vector3(0.07,0.62,0.07),"955935",Vector3(-side*0.48,0,0))
		for y: float in [RAIL-0.12,RAIL+0.09]:
			s.box(root,Vector3(x,y,0),Vector3(0.14,0.045,0.144),"c89551")
	s.box(root,Vector3(0,RAIL,0.078),Vector3(w,0.094,0.122),"965933")
	var stride := w*0.8/pelts.size()
	for i: int in pelts.size():
		var skin := Node3D.new()
		skin.name = "Fleece%d" % i
		skin.position = Vector3((i+0.5-pelts.size()*0.5)*stride,RAIL,0.078)
		skin.scale = Vector3(stride,1.0-i%2*0.12,1.0)
		root.add_child(skin)
		_sheepskin(skin,String(pelts[i]))
		if ambience != null:
			ambience.sway(skin,root.position.z+i*1.72,0.055 if i%2 else 0.037)


## Lay the same fleece wool-side up, without the pegs on the drying rack.
func _loose_pelt(w: float, d: float) -> void:
	var skin := Node3D.new()
	skin.rotation.x = -PI / 2.0
	skin.scale = Vector3(w / 0.9, d / 1.37, 1.0)
	skin.position.z = -d * 0.67
	root.add_child(skin)
	_sheepskin(skin, String(data.get("wool", "f5e6c7")), false)


func _sheepskin(skin: Node3D, wool: String, hanging: bool = true) -> void:
	var shade := Color(wool).darkened(0.19).to_html(false)
	var tip := Color(wool).lightened(0.15).to_html(false)
	for side: float in [-1.0,1.0]:
		if hanging:
			var x := side*0.367
			s.box(skin,Vector3(x,0,0),Vector3(0.055,0.142,0.164),"e7b66c")
			s.box(skin,Vector3(x,-0.156,0.062),Vector3(0.046,0.25,0.046),"cb8d46")
			s.box(skin,Vector3(x,-0.26,0.064),Vector3(0.14,0.085,0.13),"61371f")
		s.tilted_box(skin,Vector3(side*0.32,-0.406,0.039),Vector3(0.165,0.316,0.115),wool,Vector3(0,0,-side*0.39))
		s.tilted_box(skin,Vector3(side*0.323,-1.41,0.036),Vector3(0.154,0.375,0.107),shade,Vector3(0,0,side*0.31))
	# Broad shoulders, a pinch at the waist and two ragged hind shanks.
	var widths: Array[float] = [0.34,0.61,0.838,0.756,0.68,0.735,0.8,0.581,0.218]
	for row: int in widths.size():
		var p := Vector3(0,-0.362-row*0.123,0.04)
		s.box(skin,p,Vector3(widths[row],0.127,0.1),shade)
		s.box(skin,p+Vector3.BACK*0.058,Vector3(widths[row]*0.86,0.13,0.06),wool)
		for side: float in [-1.0,1.0]:
			var tuft := p+Vector3(side*widths[row]*0.422,-0.036,0.081+row%2*0.012)
			s.box(skin,tuft,Vector3(0.13,0.136,0.093),tip if row%3==int(side>0) else wool)
	for i: int in 7:
		var x := 0.087 if i%2 else -0.051
		s.box(skin,Vector3(x,-0.51-i*0.123,0.128),Vector3(0.142,0.154,0.06),tip if i%3==0 else wool)

## 晾晒架: a furrier's rack or round bamboo trays of tea (or herbs) on tiers.
func _drying_rack(w: float, d: float) -> void:
	var tiers: int = int(data.get("tiers",3))
	var wood: String = String(data.get("wood","8a7044"))
	var pelts: Array = data.get("pelts",[])
	if not pelts.is_empty():
		_pelt_rack(w,d,wood,pelts)
		return
	var trays := bool(data.get("trays",false))
	var height := tiers*0.46+0.18 if trays else 0.5+tiers*0.48
	for x: float in [-w/2+0.06,w/2-0.06]:
		for z: float in [-d/2+0.06,d/2-0.06]:
			s.box(root,Vector3(x,height/2,z),Vector3(0.07,height,0.07),wood)
	var leaves: Array = _colors("colors",["5c6b38","6f7c42","8a8a4c","7a6a3a"])
	var vary := Shapes.spot_rng(root.position)
	for tier: int in tiers:
		var y: float = 0.45+tier*0.46
		for x: float in [-w/2+0.07,w/2-0.07]:
			s.box(root,Vector3(x,y-0.04,0),Vector3(0.05,0.05,d),wood)
		if trays:
			# Twin bamboo rails lashed to the uprights under each shelf.
			for side: float in [-1.0,1.0]:
				s.box(root,Vector3(0,y-0.07,side*d*0.29),Vector3(w,0.075,0.07),wood)
				for x: float in [-w/2+0.06,w/2-0.06]:
					s.box(root,Vector3(x,y-0.045,side*(d/2-0.06)),Vector3(0.095,0.1,0.095),"c4a16a")
			var count := maxi(1,floori(w/0.8))
			for i: int in count:
				var at := Vector3((i+0.5)*w/count-w/2,y,0)
				var tea := String(leaves[(tier+i)%leaves.size()])
				_tea_tray(at,minf(w/count,d)*0.93,tea,vary)
			continue
		for i: int in maxi(1,floori(w/0.7)):
			var at := Vector3(-w/2+0.35+i*0.7,y,0)
			s.box(root,at,Vector3(0.62,0.05,minf(0.62,d*0.9)),"b39a5c")
			s.box(root,at+Vector3(0,0.035,0),Vector3(0.5,0.03,minf(0.5,d*0.8)),String(leaves[(tier+i)%leaves.size()]))
	if trays:
		# A spare sieve hangs from one end of the front rail, clear of the top trays.
		var diameter := minf(w*0.47,height*0.79)
		var rail := height-0.26
		var x := w*0.24 if tiers%2==0 else -w*0.24
		var hook := Vector3(x,rail,d/2-0.05)
		s.box(root,Vector3(0,rail,hook.z),Vector3(w,0.065,0.065),wood)
		s.box(root,hook,Vector3(0.09,0.17,0.12),"654122")
		_hanging_sieve(hook+Vector3(0,-diameter/2,0.04),diameter)

func _hanging_sieve(at: Vector3, diameter: float) -> void:
	var unit := diameter/7.0
	for row: int in range(-3,4):
		var width := unit*(7-2*maxi(0,absi(row)-1))
		var p := at+Vector3.UP*row*unit
		s.box(root,p,Vector3(width,unit,0.085),"f1c678")
		if absi(row)<3:
			var cane := "bc813b" if row%2==0 else "d49f51"
			s.box(root,p+Vector3.BACK*0.045,Vector3(width-unit*1.6,unit,0.025),cane)
	for side: float in [-1.0,1.0]:
		s.box(root,at+Vector3(side*unit,0,0.063),Vector3(0.035,unit*5,0.018),"eac070")

## Round winnowing tray, stepped bamboo rim, drying leaves in uneven swathes.
func _tea_tray(at: Vector3, diameter: float, tea: String, vary: RandomNumberGenerator) -> void:
	var unit := diameter/7.0
	var rim := unit*0.6
	var filled := vary.randi_range(4,5)
	for row: int in range(-3,4):
		var width := unit*(7-2*maxi(0,absi(row)-1))
		var p := at+Vector3.BACK*row*unit
		s.box(root,p,Vector3(width,0.07,unit),"a7753e")
		if absi(row)==3:
			s.box(root,p+Vector3.UP*0.06,Vector3(width,0.06,unit),"e1be71")
			continue
		for side: float in [-1.0,1.0]:
			s.box(root,p+Vector3(side*(width-rim)*0.5,0.06,0),Vector3(rim,0.06,unit),"e1be71")
		if row+2<filled:
			s.box(root,p+Vector3.UP*0.055,Vector3(width-rim*2,0.05,unit),Shapes.tinted(tea,vary,0.1))
			var clump := Vector3(vary.randf_range(-0.14,0.14),0.1,0)
			s.box(root,p+clump,Vector3(unit*1.8,0.055,unit*0.94),Shapes.tinted(tea,vary,0.19))
		else:
			s.box(root,p+Vector3.UP*0.036,Vector3(width-rim*2,0.016,unit*0.55),"d7ad68")

## 镇口门楼: a timber gateway over the road, its plaque on the beam (`text`), a little tiled
## roof on top. Its posts stand at the ends of its width, on blocked boxes of the layout.
func _gateway(w: float, d: float) -> void:
	if data.get("wicket",false):
		preload("res://presentation/voxel/props/voxel_wicket.gd").new().build(s,root,ambience,w,d,data)
		return
	if data.has("lintel"):
		Stockyard.lintel(s,root,ambience,maxf(w,d),data)
		return
	# `stone`: a 石牌楼 (n_gate.c: 一座高大的石牌楼上面刻著「北门」两个大字) — grey stone posts and
	# lintels, a stone cap instead of tiles, the words cut in a panel, no lanterns.
	var stone: bool = data.get("stone",false)
	# `worn` (mstreet1.c: 一座牌坊, 年代久远, 上面的字迹早已看不出是什么字): the lacquer gone grey and
	# flaked off the posts, moss at their feet, tiles missing from the cap, the board blank.
	var worn: bool = data.get("worn",false)
	var timber: String = String(data.get("timber","8a8a80" if stone else "5f4331"))
	var posts: String = String(data.get("posts","9a9a92" if stone else "8e3a2c"))
	var height: float = float(data.get("height",4.2))
	var faded: String = String(data.get("faded","6e6a62"))
	for x: float in [-w/2+0.2,w/2-0.2]:
		s.box(root,Vector3(x,0.25,0),Vector3(0.6,0.5,0.6),"8a8a7e")
		s.box(root,Vector3(x,height/2,0),Vector3(0.3,height,0.3),posts)
		if worn:
			s.box(root,Vector3(x,height*0.28,0),Vector3(0.32,height*0.56,0.32),faded)
			for patch: int in 3:
				s.box(root,Vector3(x+(0.17 if patch%2 else -0.17),height*(0.62+patch*0.11),0.08*(patch-1)),Vector3(0.03,0.22+patch*0.06,0.14),faded)
			s.shard(root,Vector3(x-0.2,0.52,0.2),Vector3(0.36,0.08,0.3),"56713f",3 if x<0 else 5)
		s.tilted_box(root,Vector3(x+(0.3 if x<0 else -0.3),height-0.9,0),Vector3(0.12,0.9,0.12),timber,Vector3(0,0,0.7 if x<0 else -0.7))
	s.box(root,Vector3(0,height-0.35,0),Vector3(w+0.3,0.22,0.36),timber)
	s.box(root,Vector3(0,height+0.05,0),Vector3(w+0.5,0.18,0.42),timber)
	var tint := Color(String(data.get("roof","7a7a72" if stone else "4a5560")))
	var swept: bool = data.get("swept",false)
	if data.get("pendants",false):
		_pendant_roof(w,height,timber,tint)
	elif swept:
		_swept_gateway(w,height,timber,tint)
	else:
		for row: int in 4:
			var z: float = -0.75+row*0.5
			for col: int in ceili((w+1.4)/0.37):
				if worn and (col*7+row*3)%11==0:
					continue
				var x: float = -(w+1.4)/2+0.185+col*0.37
				var lift: float = pow(absf(x)/((w+1.4)/2),5)*0.3
				s.box(root,Vector3(x,height+0.5-absf(z)*0.45+lift,z),Vector3(0.38,0.12,0.52),tint.lightened(((col+row)%3)*0.03).to_html(false))
		s.box(root,Vector3(0,height+0.78,0),Vector3(w+0.9,0.2,0.24),tint.darkened(0.12).to_html(false))
	if worn and not data.has("text"):
		# The board still hangs, split, its words weathered to nothing.
		var board: String = String(data.get("board","7a756a"))
		s.box(root,Vector3(0,height-0.72,0.2),Vector3(minf(w*0.55,2.6),0.34,0.08),board)
		s.box(root,Vector3(-0.1,height-1.0,0.2),Vector3(minf(w*0.55,2.6)*0.86,0.2,0.08),Color(board).darkened(0.12).to_html(false))
		for scratch: int in 3:
			s.box(root,Vector3(-0.6+scratch*0.55,height-0.74,0.25),Vector3(0.22,0.12,0.02),Color(board).darkened(0.25).to_html(false))
	if data.has("text"):
		var plaque := Vector3(0,height-0.96,1.27) if swept else Vector3(0,height-0.85,0.2)
		var span := minf(w*0.55,2.6)
		if swept:
			# Set the plaque on the outer beam to clear the deep tiled eave.
			s.box(root,plaque-Vector3.BACK*0.12,Vector3(span+0.17,0.94,0.19),String(data.get("bud","dcaa57")))
			for side: float in [-1.0,1.0]:
				s.box(root,plaque+Vector3(side*(span*0.5+0.11),0.09,-0.2),Vector3(0.16,1.09,0.38),timber)
		s.box(root,plaque,Vector3(span,0.79 if swept else 0.62,0.08),String(data.get("board","6a6a62" if stone else "2b2520")))
		var title := Label3D.new()
		title.text = VoxelLettering.words(data)
		title.position = plaque+Vector3.BACK*0.05
		title.font_size = 56
		title.pixel_size = 0.0108 if swept else 0.008
		title.outline_size = 0
		title.modulate = Color(String(data.get("letters","ece6d6" if stone else "e6c66e")))
		VoxelLettering.lay(title,Vector2(span*0.93,0.72 if swept else 0.56))
		root.add_child(title)
		var back := title.duplicate() as Label3D
		back.position.z = plaque.z-0.23 if swept else -0.25
		back.rotation.y = PI
		root.add_child(back)
	if data.get("lotus",false):
		# 垂花门 (native:imperial/lanes_north: 北头一道垂花门): the eave carried out either way on
		# short hanging posts, a carved lotus bud (`bud`) at each one's foot, a painted beam
		# (`frieze`) between each pair.
		var bud := Color(String(data.get("bud","c8a850")))
		for z: float in [-0.72,0.72]:
			for x: float in [-w/2+0.2,w/2-0.2]:
				s.box(root,Vector3(x,height-0.3,z),Vector3(0.16,0.9,0.16),posts)
				s.box(root,Vector3(x,height-0.84,z),Vector3(0.26,0.18,0.26),bud.to_html(false))
				s.box(root,Vector3(x,height-0.98,z),Vector3(0.16,0.12,0.16),bud.darkened(0.2).to_html(false))
				s.box(root,Vector3(x,height-0.1,z/2),Vector3(0.12,0.12,absf(z)),timber)
			s.box(root,Vector3(0,height-0.22,z),Vector3(w-0.5,0.2,0.1),String(data.get("frieze","2f6a70")))
			s.box(root,Vector3(0,height-0.4,z),Vector3(w-0.5,0.08,0.08),bud.darkened(0.1).to_html(false))
	if swept or data.get("brackets",false):
		_brackets(w,height,timber,faded,tint)
	elif data.get("lanterns",not stone):
		for x: float in [-w/2+0.2,w/2-0.2]:
			s.lantern(root,Vector3(x,height-1.4,0.35),false,String(data.get("lantern","d8452f:glow")))
	if stone:
		# Carved cloud scrolls on the posts' heads, moss at their feet.
		for x: float in [-w/2+0.2,w/2-0.2]:
			s.box(root,Vector3(x,height-0.6,0),Vector3(0.44,0.16,0.44),String(data.get("carving","a8a89e")))
			s.shard(root,Vector3(x+0.2,0.06,0.3),Vector3(0.5,0.1,0.4),"56713f",3)

## The short suspended posts of a 垂花门 hang off two cantilevered
## crossbeams. A pair of gilded lotus cups face out from each end.
func _pendant_roof(w: float, h: float, timber: String, tint: Color) -> void:
	const Roof = preload("res://presentation/voxel/props/voxel_stepped_roof.gd")
	var paint := String(data.get("frieze","256767"))
	var bud := String(data.get("bud","dfa749"))
	var gilding := Color(bud).lightened(0.23).to_html(false)
	var carving := String(data.get("carving","742a26"))
	var width := w+1.83
	var roof := Roof.new(s,root,null,{
		"roof":tint.to_html(false)+":gloss","roof_tiles":"glazed_pan","roof_form":"xieshan",
		"gable":carving,"timber":timber,"rise":0.85,"eave_lift":0.32,"eave_tiles":true,
		"ridge_tips":true,"worn":0.17,"worn_colors":[bud,"866138","658169"],
	})
	roof.build(Vector2(width,3.12),h+0.44)
	for sign_x: float in [-1.0,1.0]:
		var foot := sign_x*(w*0.5-0.2)
		s.box(root,Vector3(foot,h+0.07,0),Vector3(0.35,0.28,2.58),carving)
		for i: int in 3:
			s.box(root,Vector3(foot,0.49+i*0.12,0),Vector3(0.54-i*0.065,0.13,0.54-i*0.065),"afa799" if i!=1 else "796d62")
		for side: float in [-1.0,1.0]:
			var out := Vector3.BACK*side
			var at := Vector3(foot,h,0.72*side)
			for i: int in 3:
				var block := at+Vector3(sign_x*i*0.121,0.055+i*0.128,side*i*0.14)
				s.box(root,block,Vector3(0.47+i*0.23,0.151,0.34),paint if i!=1 else timber)
				s.box(root,block+out*0.175,Vector3(0.15,0.104,0.085),gilding)
			for i: int in 4:
				var leaf := Vector3.RIGHT.rotated(Vector3.UP,PI*0.5*i)
				s.box(root,at+leaf*0.152-Vector3.UP*0.79,Vector3(0.108,0.22,0.108),paint)
				s.box(root,at+leaf*0.113-Vector3.UP*0.938,Vector3(0.097,0.14,0.097),bud)
			s.box(root,at-Vector3.UP*1.087,Vector3(0.10,0.106,0.10),gilding)
			for i: int in 6:
				var corner := at - Vector3(sign_x*(0.23+i*0.14),0.71-i*0.06,0)
				s.box(root,corner,Vector3(0.156,0.28,0.148),carving)
				s.box(root,corner+out*0.083,Vector3(0.114,0.07,0.035),bud)
	for side: float in [-1.0,1.0]:
		var count := floori(w/0.48)
		for i: int in count:
			var x := (i-(count-1)/2.0)*0.43
			s.box(root,Vector3(x,h-0.22,0.79*side),Vector3(0.12,0.12,0.065),gilding if i%2==0 else "9bb894")


## Capped wings over the adjoining wall step up to the gate's own hip
## and gable. Wind bells hang from the high corners, clear of the silk lamps.
func _swept_gateway(w: float, h: float, timber: String, tint: Color) -> void:
	const Stepped = preload("res://presentation/voxel/props/voxel_stepped_roof.gd")
	var gold := String(data.get("bud","dcaa57"))
	var jade := String(data.get("frieze","365c53"))
	var cap := {
		"timber":timber,"gable":jade,"roof":tint.to_html(false)+":gloss","roof_tiles":"glazed_pan",
		"roof_form":"xieshan","rise":1.05,"eave_lift":0.52,"eave_tiles":true,"ridge_ends":gold,
		"bell":gold,"bells":true,"worn":0.19,"worn_colors":[gold,tint.darkened(0.31).to_html(false),jade],
	}
	var tiles := Stepped.new(s,root,null,cap)
	tiles.build(Vector2(w+2.28,2.86),h+0.17,ambience)
	# A small gilt bud with a jade waist, set on pierced ridge tiles.
	for i: int in 5:
		var width: float = [0.63,0.48,0.25,0.33,0.14][i]
		s.box(root,Vector3(0,tiles.ridge_top+0.075+i*0.15,0),Vector3(width,0.152,width),jade if i==2 else gold+":gloss")
	s.box(root,Vector3(0,h-0.22,0),Vector3(w+1.05,0.21,2.27),timber)
	s.box(root,Vector3(0,h-0.39,0),Vector3(w+0.83,0.16,2.19),jade)
	s.box(root,Vector3(0,h-0.48,0),Vector3(w+0.67,0.044,2.22),gold)
	# The two short eaves are borne by corbelled piers on the wall cap.
	var wing := {
		"timber":timber,"roof":tint.darkened(0.25).to_html(false)+":gloss","roof_tiles":"glazed_pan",
		"roof_form":"hip","rise":0.42,"eave_lift":0.26,"eave_tiles":true,"bell":gold,
	}
	for side: float in [-1.0,1.0]:
		var pier := Node3D.new()
		pier.position = Vector3(side*(w*0.5+1.4),h-1.04,0)
		root.add_child(pier)
		s.merge(pier,root)
		s.box(pier,Vector3(0,-0.32,0),Vector3(2.45,0.66,0.84),timber)
		s.box(pier,Vector3(0,-0.23,0),Vector3(2.66,0.18,1.45),jade)
		for i: int in range(-2,3):
			var block := Vector3(i*0.52,-0.3,0)
			s.box(pier,block,Vector3(0.22,0.24,1.57),timber)
			s.box(pier,block,Vector3(0.127,0.123,1.61),gold)
		Stepped.new(s,pier,null,wing).build(Vector2(3.51,1.96),0)

## Bracket sets supporting the long eaves of a wooden arch. Two faces,
## since the arch is seen both entering and leaving town.
func _brackets(w: float, h: float, timber: String, faded: String, roof: Color) -> void:
	var swept: bool = data.get("swept",false)
	var lacquer := String(data.get("frieze","37554e"))
	var gold := String(data.get("bud","b58443"))
	for side: float in [-1.0,1.0]:
		var foot := side*(w*0.5-0.2)
		for tier: int in 3:
			var span := 0.57-tier*0.08
			s.box(root,Vector3(foot,0.56+tier*0.115,0),Vector3(span,0.112,span),["736859","98846c","62584e"][tier])
		for level: float in [1.1,h-1.28]:
			s.box(root,Vector3(foot,level,0),Vector3(0.37,0.12,0.37),"41312c")
			s.box(root,Vector3(foot,level+0.07,0),Vector3(0.35,0.032,0.35),gold)
		for tier: int in 3:
			var y := h-0.99+tier*0.31
			var wide := 0.51+tier*0.49
			s.box(root,Vector3(foot-side*0.08,y,0),Vector3(wide,0.15,0.6+tier*0.1),timber)
			for edge: float in [-1.0,1.0]:
				var x := foot-side*0.08+edge*(wide*0.5-0.1)
				s.box(root,Vector3(x,y+0.14,0),Vector3(0.22,0.15,0.82+tier*0.31),lacquer)
				for face: float in [-1.0,1.0]:
					s.box(root,Vector3(x,y+0.14,face*(0.42+tier*0.155)),Vector3(0.14,0.092,0.025),gold)
		var hook := Vector3(foot,h-0.54,1.12) if swept else Vector3(foot-side*1.08,h-0.54,0.0)
		s.box(root,hook+Vector3.UP*0.19,Vector3(0.26,0.38,0.5),faded)
		if data.get("lanterns",true):
			Market.silk(s,root,ambience,hook,String(data.get("lantern","b8391e")),1.45 if side>0 else 1.24,true)
			var lamp := OmniLight3D.new()
			lamp.position = hook-Vector3.UP*0.74
			lamp.light_color = Color("ff9c47")
			lamp.omni_range = 7.2
			lamp.set_meta("day_energy",0.15)
			lamp.set_meta("night_energy",3.8)
			lamp.set_meta("flicker",0.1)
			root.add_child(lamp)
		if swept:
			continue
		# Broken courses leave the ends of the rafters exposed.
		for i: int in 7:
			var x := foot+side*(i-3)*0.27
			var y := h+0.74+pow(float(i)/6.0,3)*0.61
			s.box(root,Vector3(x,y,0),Vector3(0.32,0.26,0.38),roof.darkened(0.19).to_html(false))
			if i>3:
				s.box(root,Vector3(x,y-0.21,0),Vector3(0.3,0.2,0.52),roof.to_html(false))
	if swept:
		return
	for i: int in floori(w/0.4):
		var x := (i+0.5)*0.4-w*0.5
		var y := h-0.06+pow(absf(x)/(w*0.5+0.7),5)*0.3
		s.box(root,Vector3(x,y,0),Vector3(0.135,0.14,1.94),timber)
		for face: float in [-1.0,1.0]:
			s.box(root,Vector3(x,y,face*0.98),Vector3(0.1,0.1,0.04),faded if i%4 else gold)

## 界碑: a stone stood by the road where the town's land begins, its name cut in it.
func _boundary_stone(w: float, d: float) -> void:
	var stone: Array = _colors("colors",["8a8a7e","9a998c","7c7b70"])
	s.shard(root,Vector3(0,0.1,0),Vector3(w*1.1,0.2,d*1.1),String(stone[2]),3)
	s.box(root,Vector3(0,0.75,0),Vector3(w*0.62,1.3,d*0.4),String(stone[0]))
	s.box(root,Vector3(0,1.44,0),Vector3(w*0.5,0.1,d*0.34),String(stone[1]))
	if data.has("text"):
		var title := Label3D.new()
		title.text = VoxelLettering.words(data)
		title.position = Vector3(0,0.8,d*0.21)
		title.pixel_size = 0.006
		title.font_size = 44
		title.width = 40.0
		title.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
		title.outline_size = 0
		title.modulate = Color(String(data.get("letters","9b2f25")))
		VoxelLettering.lay(title,Vector2(w*0.56,1.16),true)
		root.add_child(title)

## A string of paper lanterns slung between two points (`points`: [[x, y, height], ...] px and
## units), every `spacing` units; only the middle one lights the street (one lamp per string).
func _lantern_string() -> void:
	var points: Array = data.get("points",[])
	if points.size()<2:
		return
	var ends: Array[Vector3] = []
	for p: Array in points:
		ends.append(Vector3(float(p[0])/32.0,float(p[2]) if p.size()>2 else 3.2,float(p[1])/32.0)-root.position)
	var paper: String = String(data.get("paper","d8452f:glow"))
	# Hung by hand, not by rule: by the string's place each span sags its own amount, the
	# lanterns are not evenly spaced, one or two are missing, their paper not quite one red.
	var spacing: float = float(data.get("spacing",0.9))
	# `bells`: wind bells instead of lanterns (`metal` their bronze), and no lamp.
	var bells: bool = data.get("bells",false)
	var metal: String = String(data.get("metal","6a8a6a"))
	var chimes: String = String(data.get("chimes","")) if bells else ""
	var silk: bool = data.has("posts") or data.get("silk",false)
	var vary: RandomNumberGenerator = Shapes.spot_rng(root.position if chimes.is_empty() else root.position+ends[0])
	var pins := PackedVector3Array()
	for i: int in ends.size()-1:
		var a: Vector3 = ends[i]
		var b: Vector3 = ends[i+1]
		var length: float = a.distance_to(b)
		var count: int = maxi(1,floori(length/(spacing*vary.randf_range(0.85,1.2))))
		var sag: float = float(data.get("sag",0.35))*vary.randf_range(0.75,1.3)
		var last: Vector3 = a
		if chimes=="bronze":
			# A slender beam supports the row. Its cord hangs below on ties.
			var beam := Basis.looking_at(b-a).scaled_local(Vector3(0.11,0.13,length))
			s._instance(root,Transform3D(beam,(a+b)*0.5+Vector3.UP*0.062),"623a27",s.cube)
		for j: int in count+1:
			var t: float = clampf(float(j)/count+(vary.randf_range(-0.12,0.12)/count if j>0 and j<count else 0.0),0.0,1.0)
			var at: Vector3 = a.lerp(b,t)-Vector3(0,sin(t*PI)*sag,0)
			if (silk or not chimes.is_empty()) and j>0:
				var wire := Basis.looking_at(at-last).scaled_local(Vector3(0.031,0.031,last.distance_to(at)+0.008))
				s._instance(root,Transform3D(wire,(last+at)/2),"422c28" if chimes.is_empty() else "9f4633",s.cube)
				last = at
			elif chimes.is_empty():
				s.box(root,at,Vector3(0.04,0.04,0.04),"3d3530")
			if not chimes.is_empty():
				if j>0 and j<count:
					pins.append(at)
					if chimes=="bronze" and j%7==3:
						var drop: float = sin(t*PI)*sag
						s.box(root,at+Vector3.UP*drop*0.5,Vector3(0.042,drop+0.05,0.042),"ba8444")
				continue
			if not (j>0 and j<count and vary.randf()>=0.1):
				continue
			if bells:
				# 第十章 B: a string of wind bells (岚城's streets), small bronze bells on short cords, no light.
				var bell := Node3D.new()
				bell.position = at-Vector3(0,0.14,0)
				root.add_child(bell)
				s.box(bell,Vector3(0,0.05,0),Vector3(0.02,0.12,0.02),String(data.get("cord","d8907a")))
				s.box(bell,Vector3(0,-0.06,0),Vector3(0.12,0.12,0.12),Shapes.tinted(metal,vary,0.08))
				s.box(bell,Vector3(0,-0.14,0),Vector3(0.16,0.03,0.16),Shapes.tinted(metal,vary,0.08))
				if ambience != null:
					ambience.sway(bell,at.x+at.z,0.22)
			elif silk:
				Market.silk(s,root,ambience,at,Shapes.tinted(paper,vary),vary.randf_range(0.74,0.91),data.get("lined",false))
			else:
				var hang := Node3D.new()
				hang.set_meta("light_fixture",true)
				hang.position = at-Vector3(0,0.24,0)
				root.add_child(hang)
				s.box(hang,Vector3.ZERO,Vector3(0.22,0.28,0.22)*vary.randf_range(0.92,1.08),Shapes.tinted(paper,vary,0.06))
				s.box(hang,Vector3(0,0.16,0),Vector3(0.26,0.04,0.26),"3d3530")
				s.box(hang,Vector3(0,-0.2,0),Vector3(0.04,0.1,0.04),"c8a24e")
				if ambience != null:
					ambience.sway(hang,at.x+at.z,0.06)
		if bells:
			continue
		var middle: Vector3 = a.lerp(b,0.5)-Vector3(0,sag+0.3,0)
		var lamp := OmniLight3D.new()
		lamp.position = middle
		lamp.light_color = Color(paper.get_slice(":",0)).lerp(Color("ffbd72"),0.5)
		lamp.omni_range = float(data.get("reach",4.0))
		lamp.set_meta("day_energy",0.0)
		lamp.set_meta("night_energy",float(data.get("night",1.6)))
		lamp.set_meta("flicker",0.08)
		root.add_child(lamp)
	if not pins.is_empty():
		const Chimes = preload("res://presentation/voxel/props/voxel_chimes.gd")
		Chimes.hang(root,ambience,pins,chimes,1.0,String(data.get("metal","60857b")),String(data.get("cord","c7543a")))

## 条凳: a long bench of one plank on splayed legs; `cups` leaves a teacup or two on it.
func _bench(w: float, d: float) -> void:
	var wood: String = String(data.get("wood","8a6a45"))
	if data.get("ledger",false):
		_accounting_desk(w,d,wood)
		return
	var long_x: bool = w>=d
	var length: float = maxf(w,d)
	var size := Vector3(length,0.08,0.32) if long_x else Vector3(0.32,0.08,length)
	s.box(root,Vector3(0,0.46,0),size,wood)
	for end: float in [-1.0,1.0]:
		for side: float in [-1.0,1.0]:
			var at := Vector3(end*(length/2-0.18),0.22,side*0.1) if long_x else Vector3(side*0.1,0.22,end*(length/2-0.18))
			s.tilted_box(root,at,Vector3(0.06,0.46,0.06),"5c4433",Vector3(side*0.15 if long_x else 0,0,0 if long_x else side*0.15))
	if data.get("cups",false):
		s.box(root,Vector3(0.2,0.55,0) if long_x else Vector3(0,0.55,0.2),Vector3(0.1,0.1,0.1),"e3d5b4")
	if data.has("tea_bowls"):
		# A small stack of rinsed bowls and the last hot bowl on the bench.
		var along := Vector3.RIGHT if long_x else Vector3.BACK
		var glaze := String(data["tea_bowls"])
		for i: int in 4:
			var base := along*(length*0.16 if i==0 else length*0.36)+Vector3.UP*(0.5+maxi(i-1,0)*0.076)
			s.box(root,base+Vector3.UP*0.028,Vector3(0.15,0.055,0.15),"456474")
			s.box(root,base+Vector3.UP*0.068,Vector3(0.222,0.056,0.222),glaze)
			s.box(root,base+Vector3.UP*0.108,Vector3(0.26,0.04,0.26),"ede3ca")
			if i==0:
				s.box(root,base+Vector3.UP*0.13,Vector3(0.2,0.01,0.2),"b15c1e:gloss")
				if ambience!=null:
					preload("res://presentation/voxel/props/voxel_tableware.gd").steam(root,base+Vector3.UP*0.135,0.35,0.66)

## A register held down at one corner with a seal, tied rolls and a counting frame.
func _accounting_desk(w: float, d: float, wood: String) -> void:
	for side: int in [-1,1]:
		var x := side*(w*0.5-0.21)
		for end: int in [-1,1]:
			s.box(root,Vector3(x,0.38,end*(d*0.5-0.16)),Vector3(0.12,0.76,0.13),"472817")
		s.box(root,Vector3(x,0.18,0),Vector3(0.085,0.09,d-0.25),wood)
		s.box(root,Vector3(0,0.7,side*(d*0.5-0.15)),Vector3(w-0.28,0.14,0.08),"5a2f19")
	for i: int in 4:
		s.box(root,Vector3(0,0.81,d*(i-1.5)*0.25),Vector3(w,0.104,d*0.25-0.008),wood if i%2 else "854d2a")
	for side: int in [-1,1]:
		var page := Vector3(-0.18+0.19*side,0.903,0.073)
		s.box(root,page,Vector3(0.36,0.071,0.51),"e6ca8b")
		for col: int in 5:
			s.box(root,page+Vector3(col*0.055-0.11,0.041,-0.034),Vector3(0.021,0.014,0.26+(col%3)*0.047),"614131")
	s.box(root,Vector3(-0.51,1.0,0.29),Vector3(0.14,0.131,0.13),"b1351e")
	for i: int in 3:
		var roll := Vector3(-0.97+0.115*i,0.942,0)
		s.box(root,roll,Vector3(0.105,0.13,0.73-0.04*i),"dbb077")
		s.box(root,roll,Vector3(0.112,0.15,0.09),"843019")
	var tray := Vector3(0.686,0.893,0.14)
	s.box(root,tray,Vector3(0.789,0.053,0.46),"361f1a")
	for i: int in 8:
		var row := tray+Vector3(0.088*(i-3.5),0.047,0)
		s.box(root,row,Vector3(0.023,0.018,0.405),"a38058")
		for j: int in 4:
			var z := -0.162+j*0.066+(0.087 if j>i%4 else 0.0)
			s.box(root,row+Vector3(0,0.019,z),Vector3(0.073,0.054,0.055),"d4903e" if j else "ae461e")
	s.box(root,Vector3(0.56,0.914,-0.286),Vector3(0.31,0.09,0.17),"2d2523")
	s.box(root,Vector3(0.57,0.96,-0.29),Vector3(0.21,0.009,0.101),"12151a:gloss")


## 井: a stone well-head with a windlass on two posts, a bucket on its lip.
func _well(w: float) -> void:
	var stone: Array = _colors("colors",["8a8a7e","9a998c","7c7b70"])
	for i: int in 8:
		var a: float = i*TAU/8.0
		s.box(root,Vector3(cos(a)*w*0.36,0.35,sin(a)*w*0.36),Vector3(w*0.32,0.7,w*0.32),String(stone[i%stone.size()]))
	s.box(root,Vector3(0,0.66,0),Vector3(w*0.55,0.04,w*0.55),"23302f")
	for x: float in [-w*0.42,w*0.42]:
		s.box(root,Vector3(x,1.15,0),Vector3(0.12,1.0,0.12),"6a4c33")
	s.box(root,Vector3(0,1.55,0),Vector3(w*0.9,0.12,0.12),"7a5a3e")
	s.box(root,Vector3(0,1.55,0),Vector3(0.3,0.22,0.22),"8a7044")
	s.box(root,Vector3(0,1.1,0),Vector3(0.02,0.8,0.02),"b09a6c")
	s.box(root,Vector3(w*0.3,0.82,w*0.25),Vector3(0.26,0.26,0.26),"7a5a3e")
	if data.has("lantern"):
		# The well is the last lit stop for carts heading out after dark.
		var post := Vector3(-w*0.42,1.55,0)
		s.box(root,post+Vector3.UP*0.36,Vector3(0.125,0.84,0.125),"765136")
		s.box(root,post+Vector3(0,0.74,0.22),Vector3(0.13,0.12,0.69),"583a2b")
		s.box(root,post+Vector3(0,0.58,0.46),Vector3(0.035,0.26,0.035),"342c28")
		s.lantern(root,post+Vector3(0,0.27,0.46),false,data["lantern"],0.8)
		for turn: int in 6:
			s.box(root,Vector3(0.056*(turn-2.5),1.55,0),Vector3(0.043,0.245,0.245),"c8a368")
		s.box(root,Vector3(0,0.691,0),Vector3(w*0.46,0.019,w*0.46),"3b7270:gloss")
	if data.get("bamboo_spout", false):
		# A split bamboo channel behind the windlass feeds the well.
		var lip := Vector3(-w*0.065,1.26,-w*0.14)
		var post := lip+Vector3(0,-0.31,-w*0.255)
		s.box(root,post,Vector3(0.116,0.75,0.128),"51452b")
		s.box(root,lip+Vector3(0,0,-w*0.158),Vector3(0.164,0.072,w*0.338),"897536")
		s.box(root,lip+Vector3(0,0.042,-w*0.158),Vector3(0.088,0.02,w*0.336),"b7d6b6:gloss")
		for side: int in [-1,1]:
			s.box(root,lip+Vector3(0.068*side,0.048,-w*0.158),Vector3(0.042,0.104,w*0.338),"637033")
		for j: int in 3:
			s.box(root,post+Vector3(0,0.35,0.051*(j-1)),Vector3(0.206,0.177,0.039),"c59653")
		if ambience != null:
			ambience.drip(root,Vector3(lip.x,0.709,lip.z+0.04),lip.y-0.675)
	if data.get("cups",false):
		# s_street1.c: 井旁用绳索绑著几只杯子供人取水喝 — cups on cords from the crossbar.
		for i: int in 3:
			var x: float = -w*0.3+i*w*0.3
			s.box(root,Vector3(x,1.25,0.1),Vector3(0.02,0.6,0.02),"b09a6c")
			s.box(root,Vector3(x,0.9,0.1),Vector3(0.14,0.12,0.14),["8a6a4a","a08a66","7a5a3e"][i])

## 矮墙/篱笆: a low wall or a wattle fence where a yard meets the street (`style`: "wall",
## "wattle", "bamboo"), along the box's long side.
func _fence(w: float, d: float) -> void:
	var style: String = String(data.get("style","wattle"))
	if style=="beans":
		_bean_frame(w,d,float(data.get("height",1.64)))
		return
	if style=="palisade":
		Stockyard.palisade(s,root,w,float(data.get("height",1.6)))
		return
	if style=="corral":
		Stockyard.corral(s,root,ambience,w,data)
		return
	var along_x: bool = w>=d
	var length: float = maxf(w,d)
	var height: float = float(data.get("height",0.9))
	if style=="wall":
		var plaster: String = String(data.get("wall","b9bfb4"))
		s.box(root,Vector3(0,height/2,0),Vector3(length,height,0.3) if along_x else Vector3(0.3,height,length),plaster)
		s.box(root,Vector3(0,0.12,0),Vector3(length+0.04,0.24,0.34) if along_x else Vector3(0.34,0.24,length+0.04),"848572")
		var tint := Color(String(data.get("roof","4a5560")))
		for i: int in ceili(length/0.37):
			var t: float = -length/2+0.185+i*0.37
			s.box(root,Vector3(t,height+0.08,0) if along_x else Vector3(0,height+0.08,t),Vector3(0.38,0.12,0.52) if along_x else Vector3(0.52,0.12,0.38),tint.lightened((i%3)*0.03).to_html(false))
		return
	var posts: int = maxi(2,ceili(length/0.6)+1)
	for i: int in posts:
		var t: float = -length/2+i*length/(posts-1)
		s.box(root,Vector3(t,height/2,0) if along_x else Vector3(0,height/2,t),Vector3(0.09,height,0.09),"6a5038" if style=="wattle" else "7a8a4a")
	if style=="bamboo":
		for rail: float in [height*0.35,height*0.8]:
			s.box(root,Vector3(0,rail,0),Vector3(length,0.05,0.05) if along_x else Vector3(0.05,0.05,length),"8a9a52")
		for i: int in ceili(length/0.14):
			var t: float = -length/2+0.07+i*0.14
			s.box(root,Vector3(t,height*0.55,0.04) if along_x else Vector3(0.04,height*0.55,t),Vector3(0.04,height*0.9,0.04),["8fa05a","7a8a4a"][i%2])
		return
	for band: int in 4:
		var y: float = 0.18+band*height*0.2
		s.box(root,Vector3(0,y,0),Vector3(length,0.08,0.1) if along_x else Vector3(0.1,0.08,length),["8f7a52","a08a5c"][band%2])

## Bales, crates and casks waiting on a quay or in a yard, a coil of rope on top.
func _cargo(w: float, d: float) -> void:
	if data.get("shipment",false):
		_packing_cases(w,d)
		return
	var wood: Array = _colors("colors",["8a6a45","9a7a52","7a5d3d"])
	var count: int = maxi(2,floori(w*d/0.6))
	for i: int in count:
		var at := Vector3(rng.randf_range(-0.38,0.38)*w,0,rng.randf_range(-0.38,0.38)*d)
		match i%3:
			0:
				s.box(root,at+Vector3(0,0.28,0),Vector3(0.6,0.56,0.6),_pick(wood))
				s.box(root,at+Vector3(0,0.28,0.31),Vector3(0.05,0.56,0.02),"4f3c2c")
			1:
				s.shard(root,at+Vector3(0,0.26,0),Vector3(0.7,0.5,0.55),_pick(["b09a69","bdaa7b","c9b98e"]),i)
				s.box(root,at+Vector3(0,0.26,0),Vector3(0.72,0.04,0.04),"6a5038")
			2:
				s.box(root,at+Vector3(0,0.3,0),Vector3(0.48,0.6,0.48),"6b4a35")
				for band: float in [0.12,0.48]:
					s.box(root,at+Vector3(0,band,0),Vector3(0.5,0.05,0.5),"3d3d3a")
	s.box(root,Vector3(0,0.7,0),Vector3(0.4,0.1,0.4),"a08a5c")
	s.box(root,Vector3(0,0.76,0),Vector3(0.22,0.04,0.22),"6a5a3e")

## Cases off the boat. Staves, iron straps, diagonal paper seals and three
## rolls of patterned felt waiting on the lids.
func _packing_cases(w: float, d: float) -> void:
	var wood: Array = _colors("colors",["aa663b","b77842","9e5934","cd8a50"])
	for i: int in 3:
		var at := Vector3((-0.23 if i==0 else 0.23)*w,0.37,0)
		var size := Vector3(0.42*w,0.68,0.86*d)
		if i==2:
			at = Vector3(-0.19*w,1.06,-0.1*d)
			size = Vector3(0.36*w,0.58,0.55*d)
		s.box(root,at,size,"4d2c22")
		for j: int in 5:
			var slat := at+Vector3(0,0,(j-2)*size.z/5.0)
			s.box(root,slat,Vector3(size.x+0.032,size.y+0.035,size.z/5.0-0.016),String(wood[(i+j)%wood.size()]))
		for side: float in [-1.0,1.0]:
			s.box(root,at+Vector3(side*size.x*0.32,0,0),Vector3(0.082,size.y+0.06,size.z+0.05),"433333")
			s.box(root,at+Vector3(0,side*size.y*0.38,0),Vector3(size.x+0.07,0.075,size.z+0.02),"71391e")
		var paper := at+Vector3(0,size.y*0.5+0.025,size.z*0.18)
		s.tilted_box(root,paper,Vector3(0.17,0.016,0.43),"ffe29e",Vector3(0,0.26,0))
		s.box(root,paper+Vector3(0.02,0.012,0.09),Vector3(0.1,0.014,0.1),"c93816")
	for i: int in 3:
		var roll := Vector3(w*0.235+(i-1)*w*0.116,0.738+w*0.054,0.035*d)
		var dye: String = ["187582","bf3c30","e2972d"][i]
		for angle: float in [0.0,PI/4]:
			s.tilted_box(root,roll,Vector3(w*0.078,w*0.078,d*0.76),dye,Vector3(0,0,angle))
		for end: float in [-1.0,1.0]:
			s.box(root,roll+Vector3(0,0,d*end*0.38),Vector3(0.122,0.122,0.028),"462221")
			s.tilted_box(root,roll+Vector3(0,0,d*end*0.31),Vector3(w*0.081,w*0.081,0.05),"f7cf7c",Vector3(0,0,PI/4))
		for j: int in 3:
			s.tilted_box(root,roll+Vector3(0,w*0.055,d*(j-1)*0.17),Vector3(0.1,0.018,0.1),"ffdda0",Vector3(0,PI/4,0))

## 茶摊: a low table with a tea set, stools round it, a big kettle on a brazier by it.
func _tea_stall(w: float, d: float) -> void:
	var wood: String = String(data.get("wood","8a6a45"))
	s.box(root,Vector3(0,0.55,0),Vector3(w*0.55,0.07,d*0.55),wood)
	for x: float in [-w*0.22,w*0.22]:
		for z: float in [-d*0.22,d*0.22]:
			s.box(root,Vector3(x,0.27,z),Vector3(0.07,0.54,0.07),"5c4433")
	s.box(root,Vector3(-0.1,0.66,0),Vector3(0.24,0.18,0.24),"5d7f78")
	for c: int in 3:
		s.box(root,Vector3(0.2+c*0.1-0.1,0.62,0.18-c*0.08),Vector3(0.08,0.08,0.08),"e3d5b4")
	for corner: Vector2 in [Vector2(-0.42,-0.42),Vector2(0.42,0.42),Vector2(-0.42,0.42)]:
		s.box(root,Vector3(corner.x*w,0.3,corner.y*d),Vector3(0.3,0.06,0.3),wood)
		s.box(root,Vector3(corner.x*w,0.14,corner.y*d),Vector3(0.22,0.28,0.22),"5c4433")
	var brazier := Vector3(w*0.42,0,-d*0.42)
	s.box(root,brazier+Vector3(0,0.2,0),Vector3(0.36,0.4,0.36),"5e5a52")
	s.box(root,brazier+Vector3(0,0.42,0),Vector3(0.24,0.04,0.24),"ff8a3a:glow")
	s.box(root,brazier+Vector3(0,0.58,0),Vector3(0.3,0.26,0.3),"3a3632")
	if ambience != null:
		ambience.smoke(root,brazier+Vector3(0,0.8,0),"e8e6df",4,0.14)
	if data.has("traveller"):
		var guest := Traveller.new()
		guest.name = "Wayfarer"
		guest.configure(data["traveller"])
		guest.air = ambience
		guest.centre = root.position + Vector3.UP
		guest.delay = Shapes.spot_rng(root.position).randf_range(6.6, 9.2)
		guest.position = Vector3(-w * 0.42, 0, d * 0.42)
		guest.rotation.y = 3.0 * PI / 4.0
		root.add_child(guest)
		# The pack rests on the other stool. A blanket is tied across it.
		var pack := Vector3(-w * 0.42, 0.33, -d * 0.42)
		s.box(root, pack + Vector3.UP * 0.21, Vector3(0.46, 0.42, 0.35), "955734")
		s.box(root, pack + Vector3.UP * 0.49, Vector3(0.58, 0.17, 0.2), "508280")
		for side: int in [-1, 1]:
			s.box(root, pack + Vector3(side * 0.153, 0.29, 0), Vector3(0.046, 0.59, 0.36), "d1a35c")
		for side: int in [-1, 1]:
			s.box(root, brazier + Vector3(0, 0.762, side * 0.132), Vector3(0.038, 0.22, 0.034), "97603a")
		s.box(root, brazier + Vector3(0, 0.87, 0), Vector3(0.045, 0.053, 0.297), "cc8e56")
		s.box(root, brazier + Vector3.UP * 0.73, Vector3(0.24, 0.047, 0.24), "775038")
		s.tilted_box(root, brazier + Vector3(-0.21, 0.652, 0), Vector3(0.19, 0.081, 0.077), "544334", Vector3(0, 0, -0.56))


class Traveller extends Bystander:
	var bowl := Node3D.new()

	func _prop() -> void:
		arms[0].add_child(bowl)
		bowl.position = Vector3(0.041, -0.4, 0.066)
		_held(bowl, Vector3.UP * 0.052, Vector3(0.156, 0.077, 0.156), "63848a")
		_held(bowl, Vector3.UP * 0.106, Vector3(0.21, 0.054, 0.21), "efe6c7")
		_held(bowl, Vector3.UP * 0.137, Vector3(0.165, 0.012, 0.165), "b05719")

	func _work() -> void:
		var t := fposmod(clock + 0.67 * sin(clock * 0.54), 7.5)
		var sip := smoothstep(0.0, 1.34, t) - smoothstep(2.51, 3.53, t)
		var tip := smoothstep(1.39, 1.9, t) - smoothstep(2.21, 2.52, t)
		for leg: Node3D in legs:
			leg.rotation.x = -0.99
		torso.position.y = -0.225 + _breath()
		torso.rotation = Vector3(0.09 - tip * 0.08, (1.0 - sip) * sin(clock * 0.89) * 0.38, 0)
		arms[1].rotation = Vector3(-0.85, 0.0, -0.18)
		arms[0].rotation = Vector3(-1.24 - 0.73 * sip, 0.29 + 0.48 * sip, 0)
		bowl.basis = arms[0].basis.inverse() * Basis(Vector3.RIGHT, -0.59 * tip)

## Someone up a tree (路甲's 货郎, treed by the 疯狗): astride a low limb that reaches out of the trunk
## behind them (-z, `limb` long: the crown hides whatever sits at the fork), leaning forward with
## both arms round it, legs hanging, a straw hat. `elevation` lifts it to the limb; `coat`, `pants`,
## `skin`, `hat`, `bark`. A stage prop: nobody to talk to, the room's act speaks for him.
func _treed_figure() -> void:
	var coat: String = String(data.get("coat","6f7f6a"))
	var pants: String = String(data.get("pants","4c463c"))
	var skin: String = String(data.get("skin","d8a87c"))
	var hat: String = String(data.get("hat","c9b06a"))
	var bark: String = String(data.get("bark","5d4e3e"))
	var limb: float = float(data.get("limb",1.2))
	s.box(root,Vector3(0,-0.04,(0.35-limb)/2),Vector3(0.2,0.2,limb+0.35),bark)
	s.tilted_box(root,Vector3(0.05,-0.02,-limb*0.5),Vector3(0.12,0.12,0.5),bark,Vector3(0.5,0.6,0))
	s.tilted_box(root,Vector3(0,0.3,0.02),Vector3(0.42,0.56,0.3),coat,Vector3(-0.5,0,0))
	for side: int in [-1,1]:
		s.tilted_box(root,Vector3(side*0.2,-0.26,0.12),Vector3(0.15,0.5,0.16),pants,Vector3(0.18,0,side*0.2))
		s.box(root,Vector3(side*0.24,-0.54,0.18),Vector3(0.14,0.08,0.2),"8a7a5a")
		s.tilted_box(root,Vector3(side*0.2,0.22,-0.3),Vector3(0.12,0.4,0.14),coat,Vector3(-1.0,0,side*0.25))
	s.box(root,Vector3(0,0.66,-0.22),Vector3(0.26,0.26,0.26),skin)
	for tier: int in 2:
		s.box(root,Vector3(0,0.8+tier*0.05,-0.22),Vector3(0.62-tier*0.3,0.05,0.62-tier*0.3),hat)

## A roadside shed's cover (路甲's 茶棚): oilcloth over a frame of poles, the front higher than
## the back, patched again and again, its front edge in tatters (`colors` the strips' colours,
## `patches` the patches', `drop` how far the back hangs below the front, `pole` the frame).
## Its posts are the map's own blocked boxes; `elevation` lifts it to their tops.
func _cloth_roof(w: float, d: float) -> void:
	var cloth: Array = data.get("colors",["8a7a55","7d6e4c","94845c"])
	var patches: Array = data.get("patches",["6a5a40","a39468","5d6a5a"])
	var pole: String = String(data.get("pole","6a5038"))
	var drop: float = float(data.get("drop",0.5))
	if data.has("thatch"):
		_oilcloth(w,d,drop,pole,cloth,patches,data["thatch"])
		return
	var slope: float = atan2(drop,d)
	var rows: int = maxi(3,roundi(d/0.5))
	for row: int in rows:
		var t: float = (row+0.5)/rows
		s.tilted_box(root,Vector3(0,-drop*(1.0-t),-d/2+t*d),Vector3(w+0.5-0.08*(row%2),0.07,d/rows+0.06),String(cloth[row%cloth.size()]),Vector3(-slope,0,0))
	for side: float in [-1.0,1.0]:
		s.box(root,Vector3(0,-0.09-(drop if side<0 else 0.0),side*d/2),Vector3(w+0.3,0.08,0.08),pole)
		s.tilted_box(root,Vector3(side*w/2,-0.09-drop/2,0),Vector3(0.08,0.08,d+0.2),pole,Vector3(-slope,0,0))
	for patch: int in patches.size()*2:
		var t: float = rng.randf_range(0.1,0.9)
		var size := Vector3(rng.randf_range(0.3,0.6),0.03,rng.randf_range(0.25,0.5))
		s.tilted_box(root,Vector3(rng.randf_range(-w/2+0.3,w/2-0.3),-drop*(1.0-t)+0.05,-d/2+t*d),size,String(patches[patch%patches.size()]),Vector3(-slope,rng.randf_range(-0.3,0.3),0))
	for tatter: int in maxi(2,floori(w/0.4)):
		var hang: float = rng.randf_range(0.08,0.26)
		s.box(root,Vector3(-w/2+0.2+tatter*0.4+rng.randf_range(-0.06,0.06),-hang/2,d/2+0.06),Vector3(rng.randf_range(0.16,0.3),hang,0.03),String(cloth[tatter%cloth.size()]))

## Patched lengths of oiled cloth, stretched between two poles at
## different heights. The same sag carries the seams, repairs and straw.
func _oilcloth(w: float, d: float, drop: float, pole: String, cloth: Array, patches: Array, straw: Array) -> void:
	const MENDS := [Rect2i(2,6,4,3),Rect2i(9,1,3,3),Rect2i(12,7,2,4),Rect2i(4,2,3,2)]
	var dx := w/16.0
	var dz := d/12.0
	var seats := Vector3(w*0.41,0,d*0.43)
	var seed := int(data.get("seed",0))
	for end: float in [-1.0,1.0]:
		var rail := Vector3(0,-drop if end<0 else 0.0,end*seats.z)
		s.box(root,rail,Vector3(w+0.33,0.14,0.14),pole)
		for side: float in [-1.0,1.0]:
			var joint := rail+Vector3.RIGHT*side*seats.x
			for i: int in 3:
				s.box(root,joint-Vector3.UP*(0.065+i*0.065),Vector3(0.34,0.052,0.34),"9f7543" if i%2 else "bd9759")
			s.box(root,joint+Vector3(0.075,-0.23,0.17),Vector3(0.05,0.26,0.04),"9f7543")
	for j: int in 12:
		var z := (j+0.5)*dz-d*0.5
		var pitch := (clampf(z/(seats.z*2.0),-0.5,0.5)-0.5)*drop
		for side: float in [-1.0,1.0]:
			s.box(root,Vector3(side*seats.x,pitch+0.055,z),Vector3(0.135,0.13,dz),pole)
		for i: int in 16:
			var mark := Shapes.place_seed(i,j,seed)
			var x := (i+0.5)*dx-w*0.5
			var sag := 0.09*(1.0-absf(x)*2.0/w)
			var fold := 0.034 if i%4==0 or i%4==3 else 0.0
			var p := Vector3(x,snappedf(pitch+0.202+fold-sag,0.046),z)
			var dye := s.color(String(cloth[(i/4)%cloth.size()]))
			var tone := dye.darkened((mark%4)*0.025).to_html(false)
			s.box(root,p-Vector3.UP*0.071,Vector3(dx,0.142,dz),tone)
			if i%4==0 and i>0:
				s.box(root,p+Vector3((0.072-dx)*0.5,0.014,0),Vector3(0.072,0.046,dz),dye.lightened(0.16).to_html(false))
			for k: int in mini(MENDS.size(),patches.size()):
				var repair: Rect2i = MENDS[k]
				if not repair.has_point(Vector2i(i,j)):
					continue
				var patch := s.color(String(patches[k])).darkened(0.04*(mark%3))
				s.box(root,p+Vector3.UP*0.025,Vector3(dx,0.052,dz),patch.to_html(false))
				var seam := patch.lightened(0.45).to_html(false)
				if i==repair.position.x or i==repair.end.x-1:
					var offset := -0.32 if i==repair.position.x else 0.32
					s.box(root,p+Vector3(offset*dx,0.062,0),Vector3(0.04,0.028,dz*0.59),seam)
				if j==repair.position.y or j==repair.end.y-1:
					var offset := -0.31 if j==repair.position.y else 0.31
					s.box(root,p+Vector3(0,0.062,offset*dz),Vector3(dx*0.57,0.028,0.041),seam)
			if i==1 or i==14:
				s.box(root,p+Vector3.UP*0.021,Vector3(0.053,0.062,dz), "ba9054")
			if j==0 or j==11:
				var edge := p+Vector3(0,-0.081,signf(z)*dz*0.5)
				if mark%3:
					var hang := 0.125+0.036*(mark%5)
					s.box(root,edge-Vector3.UP*hang*0.5,Vector3(dx,hang,0.048),tone)
				for cut: int in 3:
					var pick := Shapes.place_seed(i,j,cut,seed)
					var length := 0.14+(pick%6)*0.046
					var end := edge+Vector3((cut-1)*dx/3,0.013*(pick%5),signf(z)*(length*0.5-0.042))
					s.box(root,end,Vector3(dx*0.32,0.077,length),String(straw[pick%straw.size()]))
	if data.has("text"):
		_awning_sign(Vector3(-seats.x,0,seats.z),pole)


## A small cloth sign and one paper lamp on a single projecting arm.
func _awning_sign(joint: Vector3, pole: String) -> void:
	s.box(root,joint+Vector3(0,0,0.49),Vector3(0.105,0.105,1.10),pole)
	var arm := joint+Vector3(0,-0.058,0.98)
	s.box(root,arm,Vector3(1.94,0.088,0.089),pole)
	Market.silk(s,root,ambience,arm+Vector3.LEFT*0.82,"c08b43",1.26,true)
	var flag := Node3D.new()
	root.add_child(flag)
	flag.position = arm+Vector3.RIGHT*0.234
	for x: float in [-0.37,0.37]:
		s.box(flag,Vector3(x,-0.041,0),Vector3(0.095,0.21,0.116),"bd8f4c")
	s.box(flag,Vector3(0,-0.675,0),Vector3(1.07,1.14,0.044),"eac57c")
	for y: float in [-0.15,-1.22]:
		s.box(flag,Vector3(0,y,0),Vector3(1.09,0.089,0.059),"973e23")
	for i: int in 5:
		var length := 0.082+(i%3)*0.061
		s.box(flag,Vector3((i-2)*0.207,-1.263-length*0.5,0),Vector3(0.183,length,0.041),"d19d4d")
	var title := Label3D.new()
	title.text = VoxelLettering.words(data)
	title.position = Vector3(0,-0.674,0.031)
	title.font_size = 56
	title.pixel_size = 0.015
	title.outline_size = 0
	title.modulate = Color("37291c")
	VoxelLettering.lay(title,Vector2(0.96,0.94))
	flag.add_child(title)
	if ambience!=null:
		ambience.flutter(flag,root.position.x*0.7+root.position.z*0.3)


## 石料: blocks cut at the quarry, stacked in courses that do not quite line up (切割整齐 means
## squared, not new: arrises chipped, some weathered and mossed from lying long), a few set
## aside on edge, chips and dust round the foot (`rows` high, `colors`, `moss`).
## A pair of 抱鼓石. Step the round face in narrow courses and pick out
## the raised whorl, the two rings of studs and a hand-polished top.
func _drum_stone(span: float, stones: Array) -> void:
	var dark := String(stones[2])
	var rim := Color(String(stones[1])).lightened(0.31).to_html(false)
	s.box(root,Vector3(0,0.105,0),Vector3(span,0.21,span),dark)
	s.box(root,Vector3(0,0.24,0),Vector3(span*0.87,0.08,span*0.92),rim)
	s.box(root,Vector3(0,0.39,0),Vector3(span*0.78,0.24,span*0.74),stones[0])
	var step := span/11.0
	for j: int in range(-5,6):
		var radius := floorf(sqrt(29.0-j*j))
		var at := Vector3(0,0.91+j*step,0)
		s.box(root,at,Vector3(0.66*span,step,(radius*2+1)*step),stones[1] if j<4 else rim+":gloss")
		for side: float in [-1.0,1.0]:
			var face := at+Vector3(side*span*0.342,0,0)
			s.box(root,face,Vector3(0.09,step,(radius*2+1)*step),dark)
			if absi(j)<5:
				s.box(root,face+Vector3(side*0.05,0,0),Vector3(0.05,step,(radius*2-1)*step),stones[1])
			for z: int in range(-4,5):
				var r2 := z*z+j*j
				if r2 in [0,4,5,16,17,20]:
					s.box(root,face+Vector3(0.085*side,0,z*step),Vector3(0.05,step,step),rim if r2>6 or r2==0 else stones[0])


## A mason works from the back half of the existing block stack. The wedges
## and splinters share the hammer's contact point, even on rotated stacks.
func _splitting_bench(w: float, d: float, stones: Array) -> void:
	var face := Vector3(0, 0, d * 0.225)
	for side: float in [-1.0, 1.0]:
		var base := face + Vector3.RIGHT * side * w * 0.315
		s.box(root, base + Vector3.UP * 0.12, Vector3(0.25, 0.24, d * 0.53), "604735")
		s.box(root, base + Vector3.UP * 0.28, Vector3(0.31, 0.083, d * 0.48), "bd8747")
	# The split exposes a pale edge under the iron wedges.
	for i: int in 4:
		var width := w * (0.85 - i * 0.018)
		var slab := face + Vector3(0, 0.39 + i * 0.139, 0)
		s.box(root, slab, Vector3(width, 0.138, d * 0.45), String(stones[i % stones.size()]))
		for j: int in 5:
			s.box(root, slab + Vector3(width * (j - 2) * 0.19, 0.018, d * 0.226),
				Vector3(0.097, 0.037, 0.019), "b2beb0")
	var split := face + Vector3(0, 0.882, 0)
	s.box(root, split, Vector3(w * 0.76, 0.016, 0.035), "44483f")
	for slot: int in 6:
		var stake := split + Vector3.RIGHT * (slot - 2.5) * 0.29
		s.box(root, stake + Vector3.UP * 0.045, Vector3(0.079, 0.11, 0.064), "393331")
		s.box(root, stake + Vector3.UP * 0.112, Vector3(0.096, 0.035, 0.09), "a68d63:gloss")
	var mason := Mason.new()
	mason.name = "StoneCutter"
	mason.air = ambience
	mason.configure(data["splitter"])
	mason.centre = root.position + Vector3.UP
	mason.delay = Shapes.spot_rng(root.position).randf_range(0.0, 3.0)
	mason.position = Vector3(0.13, 0, -d * 0.24)
	mason.strike = split + Vector3(-0.145, 0.13, 0) - mason.position
	root.add_child(mason)


class Mason extends Bystander:
	var strike: Vector3
	var mallet := Node3D.new()
	var lever_length := 0.0
	var flakes: Array[Node3D] = []

	func _prop() -> void:
		add_child(mallet)
		_held(mallet, Vector3(0, 0, -0.42), Vector3(0.057, 0.058, 1.16), "b67b42")
		_held(mallet, Vector3(0, 0, -1), Vector3(0.16, 0.19, 0.28), "443b34")
		_held(mallet, Vector3(0, 0.11, -1), Vector3(0.18, 0.063, 0.32), "928678:gloss")
		for i: int in 7:
			var chip := Node3D.new()
			add_child(chip)
			_held(chip, Vector3.ZERO, Vector3(0.043, 0.039, 0.076), "d7d5bb" if i % 2 else "98a596")
			flakes.append(chip)

	func _work() -> void:
		# Two light taps to set a wedge, a longer swing, then check the seam.
		var t := fposmod(clock + 0.24 * sin(clock * 0.85), 5.92)
		var hit := 0.88 if t < 1.26 else (1.63 if t < 2.12 else 3.09)
		var age := t - hit
		var up := smoothstep(-0.48, -0.16, age) * (1.0 - smoothstep(-0.16, 0.0, age))
		up *= 1.0 if hit > 2.0 else 0.53
		var check := smoothstep(0.39, 0.96, age) - smoothstep(1.84, 2.74, age)
		if is_zero_approx(lever_length):
			_reach(0.0, 0.0)
			lever_length = to_local(hand(0)).distance_to(strike + Vector3.UP * 0.097)
		_reach(up, check)
		var fist := to_local(hand(0))
		var end := strike + Vector3(-0.075 * up, 0.097 + 1.12 * up + check * 0.17, -0.42 * up)
		var delta := end - fist
		mallet.transform = Transform3D(Basis.looking_at(delta, Vector3.UP).scaled_local(Vector3(1, 1, lever_length)), fist)
		for i: int in flakes.size():
			var chip := flakes[i]
			var u := age - i * 0.008
			var v := (1.55 if hit > 2.0 else 0.95) + i * 0.092
			chip.visible = u > 0.0 and u < 2.0 * v / 10.0
			if chip.visible:
				chip.position = strike + u * Vector3(cos(i * 2.4) * 1.37, v - 5.0 * u, 0.44 + 0.78 * sin(i * 2.4))
				chip.rotation = Vector3(9.0 * u, float(i), 15.0 * u)

	func _reach(up: float, check: float) -> void:
		torso.rotation = Vector3(0.34 - up * 0.44 + 0.22 * check, 0.19 * check, -0.066 * up)
		var hip := Vector3.UP * 0.59
		torso.position = hip - torso.basis * hip
		arms[0].rotation.x = -0.89 - 1.71 * up
		arms[1].rotation.x = -0.99 + 0.31 * check


func _stone_blocks(w: float, d: float) -> void:
	var stones: Array = _colors("colors",["8b8d80","96978a","7f8276","a19f90","888a7c"])
	if data.has("splitter"):
		_splitting_bench(w, d, stones)
		return
	if data.get("drum",false):
		_drum_stone(minf(w,d),stones)
		return
	var moss: String = String(data.get("moss","5d7446"))
	var rows: int = int(data.get("rows",2))
	var block := Vector3(0.62,0.4,0.46)
	var dressed := bool(data.get("dressed",false))
	var cols: int = maxi(1,floori(w/(block.x+0.04)))
	var deep: int = maxi(1,floori(d/(block.z+0.04)))
	for row: int in rows:
		for z: int in deep:
			for x: int in cols-(row%2 if cols > 1 else 0):
				if row > 0 and (not dressed or row==rows-1) and rng.randf() < 0.18:
					continue
				var at := Vector3(-w/2+(x+0.5+(row%2)*0.5)*w/cols,0.2+row*0.41,-d/2+(z+0.5)*d/deep)+Vector3(rng.randf_range(-0.04,0.04),0,rng.randf_range(-0.04,0.04))
				var size := Vector3(block.x*rng.randf_range(0.85,1.05),block.y*rng.randf_range(0.9,1.05),block.z*rng.randf_range(0.85,1.05))
				if dressed:
					# Cut stone is laid on flush beds. Gaps only in the top course.
					at.y = (row+0.5)*block.y
					size.y = block.y
				var hex: String = _pick(stones)
				s.tilted_box(root,at,size,hex,Vector3(0,rng.randf_range(-0.07,0.07),0))
				# A chipped arris, a darker weathered face toward the weather.
				s.box(root,at+Vector3(size.x*0.38,size.y*0.4,size.z*0.4),Vector3(0.14,0.1,0.1),Color(hex).darkened(0.18).to_html(false))
				if row == rows-1 and rng.randf() < float(data.get("mossy",0.3)):
					s.box(root,at+Vector3(rng.randf_range(-0.15,0.15),size.y/2+0.01,0),Vector3(size.x*0.5,0.02,size.z*0.6),moss)
	for chip: int in int(data.get("chips",10)):
		var a: float = rng.randf()*TAU
		s.shard(root,Vector3(cos(a)*(w/2+rng.randf_range(0.05,0.4)),0.04,sin(a)*(d/2+rng.randf_range(0.05,0.3))),Vector3(0.12,0.07,0.1),_pick(stones),chip,a)

## 乾草: hay heaped 像山一般 by a stable, its top slumped, loose stalks round it, a fork left in it.
func _haystack(w: float, d: float) -> void:
	var straw: Array = _colors("colors",["c2a865","b39858","cdb574","a88d4e"])
	var tiers: int = int(data.get("tiers",5))
	for tier: int in tiers:
		var t: float = float(tier)/tiers
		var shrink: float = 1.0-t*0.75
		for lump: int in 3:
			var off := Vector3(sin(tier*2.1+lump*2.4)*w*0.1,0,cos(tier*1.3+lump*1.9)*d*0.1)
			s.shard(root,off+Vector3(0,0.25+tier*0.42,0),Vector3(w*shrink*rng.randf_range(0.7,0.9),0.5,d*shrink*rng.randf_range(0.7,0.9)),_pick(straw),tier*3+lump,lump*1.1)
	for stalk: int in 18:
		var a: float = rng.randf()*TAU
		s.tilted_box(root,Vector3(cos(a)*(w/2+rng.randf_range(0.0,0.35)),0.02,sin(a)*(d/2+rng.randf_range(0.0,0.3))),Vector3(0.03,0.015,0.28),_pick(straw),Vector3(0,rng.randf()*TAU,0))
	if data.get("fork",true):
		s.tilted_box(root,Vector3(w*0.2,tiers*0.36,d*0.1),Vector3(0.05,1.6,0.05),"6e5236",Vector3(0.35,0,0.2))

## 吊杆: a wooden hoist over the quarry's face, three legs lashed at the top, a pulley and rope,
## a hook with a sling of stone hanging under it, a windlass at its foot.
func _derrick(w: float, d: float) -> void:
	var height: float = float(data.get("height",4.6))
	var wood: Array = _colors("colors",["6e5236","7a5c3d","5f4630"])
	if data.get("haul", false):
		var suspended: bool = data.get("suspended", false)
		var rig := Excavation.new(s, root).hoist(w, d, height, wood, suspended)
		if suspended and ambience != null:
			ambience.sway(rig.pivot, root.position.x, 0.039)
		elif data.has("winder") and ambience != null:
			var worker := SoilWinder.new()
			worker.name = "SoilWinder"
			worker.air = ambience
			worker.position = Vector3(-0.48, 0.16, -0.81)
			worker.centre = root.transform * (worker.position + Vector3.UP)
			worker.configure(data["winder"])
			worker.rig = rig
			root.add_child(worker)
		return
	if data.get("shipment",false):
		_quay_hoist(w,d,height,wood)
		return
	var apex := Vector3(0,height,0)
	for leg: int in 3:
		var a: float = leg*TAU/3.0+0.5
		var foot := Vector3(cos(a)*w*0.42,0,sin(a)*d*0.42)
		var along: Vector3 = apex-foot
		var up: Vector3 = along.normalized()
		var side: Vector3 = up.cross(Vector3.FORWARD if absf(up.z)<0.9 else Vector3.RIGHT).normalized()
		s._instance(root,Transform3D(Basis(side,up,side.cross(up)).scaled_local(Vector3(0.14,along.length(),0.14)),(apex+foot)/2.0),String(wood[leg%wood.size()]),s.cube)
	s.box(root,apex+Vector3(0,0.05,0),Vector3(0.3,0.24,0.3),"5a4a36")
	s.box(root,apex-Vector3(0,0.25,0),Vector3(0.22,0.22,0.08),"3e3a35")
	var windlass := Vector3(w*0.3,0.45,-d*0.2)
	if data.has("sling"):
		_stone_sling(apex,windlass,data["sling"])
	else:
		var drop: float = height*0.55
		s.box(root,apex-Vector3(0,0.3+drop/2,0),Vector3(0.04,drop,0.04),"8e7c55")
		s.box(root,apex-Vector3(0,0.35+drop,0),Vector3(0.12,0.12,0.06),"3e3a35")
		s.shard(root,apex-Vector3(0,0.65+drop,0),Vector3(0.6,0.36,0.44),"8b8d80",3,0.2)
	for x: float in [-0.3,0.3]:
		s.box(root,windlass+Vector3(x,0,0),Vector3(0.08,0.9,0.08),String(wood[1]))
	s.box(root,windlass+Vector3(0,0.3,0),Vector3(0.7,0.18,0.18),String(wood[2]))
	s.box(root,windlass+Vector3(0,0.3,0),Vector3(0.4,0.26,0.26),"8e7c55")

class SoilWinder extends Bystander:
	var rig: Excavation.Hoist

	func _process(delta: float) -> void:
		super._process(delta)
		if not visible and last >= 0:
			rig.pose(0, 0)
			last = -1.0

	func _work() -> void:
		var grip := rig.pose(clock, air.wind_blow) - position
		# Solve the waist lean for the moving crank: ankle and wrist stay put
		# on their respective plank and handle through the full turn.
		var hip := Vector3.UP * _y(0.57)
		var spine := arms[0].position.y - hip.y
		var arm := 0.37 * _torso_k
		var target := Vector2(grip.y - hip.y, grip.z)
		var cosine := (spine * spine + target.length_squared() - arm * arm) / (2 * spine * target.length())
		torso.rotation.x = target.angle() - acos(clampf(cosine, -1.0, 1.0))
		torso.position = hip - torso.basis * hip
		var reach := torso.transform.affine_inverse() * grip - arms[0].position
		arms[0].rotation.x = -atan2(reach.z, -reach.y)
		arms[1].rotation.x = -0.42 + 0.33 * torso.rotation.x


## The block stays rigid while only the paid-out length of rope changes.
class StoneLift extends Node3D:
	var air: VoxelAmbience
	var drop: float
	var load_hook := Node3D.new()
	var rope := Node3D.new()
	var stroke: float

	func _process(_delta: float) -> void:
		if not is_instance_valid(air) or not is_visible_in_tree():
			return
		var t := fposmod(air.clock, 12.7)
		var haul := smoothstep(1.0, 3.4, t) - smoothstep(7.2, 10.4, t)
		var turn := 0.028 * sin(t * 17.5) * haul * (1.0 - haul)
		var length := drop + (0.81 - stroke * haul + turn) * (1.0 - smoothstep(0.43, 0.68, air.night))
		load_hook.position.y = -length
		rope.scale.y = length


func _stone_sling(apex: Vector3, windlass: Vector3, stone: String) -> void:
	var pulley := apex-Vector3.UP*0.26
	_span(root,windlass+Vector3.UP*0.36,pulley,0.046,"c49052")
	for i: int in 3:
		s.box(root,apex-Vector3.UP*(0.08*i),Vector3(0.38,0.055,0.38),"d6ad68")
	var tackle := Node3D.new()
	tackle.name = "StoneSling"
	tackle.position = pulley
	root.add_child(tackle)
	var knot := Vector3.DOWN*apex.y*0.49
	var swing := tackle
	if data.has("lift"):
		var rig := StoneLift.new()
		rig.air = ambience
		rig.drop = -knot.y
		rig.stroke = float(data["lift"])
		swing.add_child(rig)
		rig.add_child(rig.rope)
		rig.add_child(rig.load_hook)
		rig.rope.scale.y = rig.drop
		s.box(rig.rope, Vector3.DOWN * 0.5, Vector3(0.052, 1, 0.052), "d3a764")
		rig.load_hook.position = knot
		tackle = rig.load_hook
		knot = Vector3.ZERO
	else:
		_span(tackle,Vector3.ZERO,knot,0.052,"d3a764")
	var load_at := knot+Vector3.DOWN*0.69
	s.box(tackle,knot,Vector3(0.16,0.22,0.13),"423936")
	s.box(tackle,load_at,Vector3(0.77,0.39,0.53),stone)
	for x: float in [-0.24,0.24]:
		s.box(tackle,load_at+Vector3.RIGHT*x,Vector3(0.06,0.43,0.58),"8a572f")
		for z: float in [-0.27,0.27]:
			_span(tackle,knot,load_at+Vector3(x,0.21,z),0.043,"dfb66f")
	if ambience!=null:
		ambience.sway(swing,root.position.z,0.016)

## Pole beans climb paired canes, their tendrils hanging free beyond the ridge.
func _bean_frame(w: float, d: float, h: float) -> void:
	var rack := Node3D.new()
	root.add_child(rack)
	if d>w:
		rack.rotation.y = PI/2
	var length: float = maxf(w,d)
	var width: float = minf(w,d)
	var count: int = maxi(2,roundi(length/0.68))
	var vary := Shapes.spot_rng(root.position)
	s.box(rack,Vector3(0,h,0),Vector3(length,0.066,0.072),"b49153")
	for side: int in [-1,1]:
		s.box(rack,Vector3(0,0.062,side*width*0.308),Vector3(length-0.067,0.124,width*0.295),"65462f")
		s.box(rack,Vector3(0,h*0.396,side*width*0.192),Vector3(length-0.075,0.041,0.045),"a27d4d")
	for i: int in count:
		var x: float = (float(i)/(count-1)-0.5)*(length-0.374)
		var top := Vector3(x,h,0)
		for side: int in [-1,1]:
			var foot := Vector3(x,0.083,side*width*0.322)
			_span(rack,foot,foot.lerp(top,1.086),0.061,"c8aa70" if i%3 else "a58754")
			var reach: float = vary.randf_range(0.59,1.0) if (i+side)%3==0 else 1.0
			var previous := foot
			for leaf: int in 8:
				var t: float = (leaf+1)*reach/8
				var at := foot.lerp(top,t)+Vector3(sin(t*9)*0.079,0,side*0.03)
				_span(rack,previous,at,0.035,"587939")
				previous = at
				if vary.randf()<0.18:
					continue
				var sign_x: int = -1 if leaf%2 else 1
				var size: float = vary.randf_range(0.124,0.21)
				var color: String = String(["39673a","55863a","789843","97b554"][clampi(floori(leaf/3.0)+vary.randi_range(0,1),0,3)])
				var offset := Vector3(sign_x*size*0.473,0,side*size*0.294)
				s.box(rack,at+offset,Vector3(size,0.076,size*0.829),color)
				s.box(rack,at+offset*1.6-Vector3.UP*0.054,Vector3(size*0.648,0.068,size*0.644),color)
			if reach<1.0:
				continue
			var tip := Node3D.new()
			tip.position = top+Vector3(0.092,0.04,side*0.196)
			rack.add_child(tip)
			_span(rack,top,tip.position,0.042,"7a9e48")
			s.box(tip,Vector3.ZERO,Vector3(0.19,0.085,0.175),"8dae42")
			for pod: int in vary.randi_range(2,3):
				var end := Vector3((pod-1)*0.087,-vary.randf_range(0.23,0.508),side*vary.randf_range(0.05,0.14))
				var tint: String = "b2bf55" if pod%2 else "86aa47"
				_span(tip,Vector3((pod-1)*0.046,0,0),end,0.047,tint)
				_span(tip,end,end+Vector3(-0.031,-0.082,0),0.033,tint)
			if ambience != null:
				ambience.sway(tip,x+side*1.493,0.081)

func _span(into: Node3D, a: Vector3, b: Vector3, thickness: float, color: String) -> void:
	var line := b-a
	var turn := Vector3(-atan2(line.y,Vector2(line.x,line.z).length()),atan2(line.x,line.z),0)
	s.tilted_box(into,(a+b)/2,Vector3(thickness,thickness,line.length()),color,turn)

## A braced pair of timbers. The line runs from the hand drum up over
## the sheave. Only the loaded end of the tackle moves in the wind.
func _quay_hoist(w: float, d: float, h: float, wood: Array) -> void:
	var head := Vector3(0,h,d*0.1)
	var drum := Vector3(0,0.69,-d*0.26)
	for side: float in [-1.0,1.0]:
		var foot := Vector3(side*w*0.37,0,drum.z)
		var top := head+Vector3(side*w*0.31,0,0)
		_span(root,foot,top,0.16,String(wood[0]))
		_span(root,Vector3(foot.x,0,d*0.39),foot.lerp(top,0.65),0.135,String(wood.back()))
		s.box(root,Vector3(foot.x,0.085,d*0.06),Vector3(0.24,0.17,d*0.84),"533123")
		for turn: int in 3:
			s.box(root,foot.lerp(top,0.94+0.016*turn),Vector3(0.2,0.05,0.2),"daa967")
	s.box(root,head,Vector3(w*0.95,0.19,0.21),"884222")
	s.box(root,drum,Vector3(w*0.94,0.14,0.14),"532f20")
	s.box(root,drum+Vector3(w*0.45,0.16,0),Vector3(0.07,0.39,0.086),"c98944")
	for turn: int in 9:
		var center := drum+Vector3((turn-4)*w*0.048,0,0)
		s.tilted_box(root,center,Vector3(w*0.047,0.31,0.31),"ddb06a" if turn%2 else "b98248",Vector3(turn*0.23,0,0))
	var pulley := head-Vector3.UP*0.23
	s.box(root,pulley,Vector3(0.18,0.33,0.33),"3e3333")
	s.box(root,pulley,Vector3(0.25,0.14,0.14),"d89740")
	_span(root,drum+Vector3(0,0,-0.14),pulley-Vector3.BACK*0.17,0.042,"ca965c")
	var sling := Node3D.new()
	sling.position = pulley+Vector3.BACK*0.14
	root.add_child(sling)
	var knot := Vector3.DOWN*h*0.45
	_span(sling,Vector3.ZERO,knot,0.045,"f1c478")
	var bale := knot+Vector3.DOWN*0.69
	s.box(sling,bale,Vector3(w*0.49,0.51,d*0.39),"c7602e")
	s.box(sling,bale,Vector3(w*0.5,0.081,d*0.4),"773323")
	for x: float in [-w*0.16,w*0.16]:
		s.box(sling,bale+Vector3.RIGHT*x,Vector3(0.042,0.54,d*0.41),"f3c884")
		for z: float in [-d*0.19,d*0.19]:
			_span(sling,knot,bale+Vector3(x,0.26,z),0.035,"f3c884")
	var flag := Node3D.new()
	flag.position = head+Vector3(-w*0.3,0.38,0)
	root.add_child(flag)
	s.box(root,flag.position,Vector3(0.07,0.78,0.07),"a6602e")
	for j: int in 7:
		s.box(flag,Vector3((j+0.5)*w*0.09,0.055-0.012*j,0.045*sin(j)),Vector3(w*0.095,0.43-0.06*j,0.05),"feca53" if j==1 else "cf3022")
	if ambience != null:
		ambience.flutter(flag,root.position.z)
		ambience.sway(sling,root.position.x,0.012)
