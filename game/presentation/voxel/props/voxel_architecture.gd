class_name VoxelArchitecture
extends RefCounted

## Data-authored massing and construction, independent of the real portal/collision map.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const Facade = preload("res://presentation/voxel/props/voxel_facade.gd")
const Market = preload("res://presentation/voxel/props/voxel_market.gd")
const Slate = preload("res://presentation/voxel/props/voxel_slate.gd")
const SteppedRoof = preload("res://presentation/voxel/props/voxel_stepped_roof.gd")
const Shelter = preload("res://presentation/voxel/props/voxel_shelter.gd")
const PaintedGate = preload("res://presentation/voxel/props/voxel_painted_gate.gd")
const ENTRY_REACH := 1.6
var shapes: Shapes
## Age and use on the walls, eaves and doors (the facade keys, voxel_facade.gd).
var facade: Facade
var parent: Node3D
var rng: RandomNumberGenerator
var noise: FastNoiseLite
var occluders: Array[Dictionary] = []
## Chimney smoke and flags stirring on a facade (null where nothing moves).
var ambience: VoxelAmbience

var _body: Node3D

## A part of the building; unless it moves (a flag in the wind), its forms batch with the
## building's body (Shapes.merge: its pose is read when something is drawn into it).
func _node(at: Vector3, into: Node3D, moves: bool = false) -> Node3D:
	var node := Node3D.new()
	node.position = at
	into.add_child(node)
	if _body != null and not moves:
		shapes.merge(node,_body)
	return node

## `arches`: those of the entrances that are round openings in the wall (a hall's 圆形拱门), no
## porch or door.
func build(center: Vector3, w: float, d: float, data: Dictionary, entrances: Array[Vector3], arches: Array[Vector3] = []) -> void:
	_body = null
	var body: Node3D = _node(center,parent)
	_body = body
	occluders.append({"node":body})
	var height: float = data.get("height",3.4)
	var masses: Array = data.get("masses",[])
	var enclosure: float = data.get("enclosure_height",height)
	# `ruined` (spath.c: 路旁隐约可见房舍, 皆已破败): broken walls, sometimes a roof fragment.
	var ruined: bool = data.get("ruined",false)
	facade = Facade.new()
	facade.shapes = shapes
	facade.noise = noise
	facade.ambience = ambience
	if data.get("construction", "") == "stone_seal":
		const StoneSeal = preload("res://presentation/voxel/props/voxel_stone_seal.gd")
		body.name = "StoneSeal"
		StoneSeal.new(shapes, body).build(w, d, height, data)
		return
	# A fly and tied flaps share the same poles, with a single south-facing opening.
	if data.get("stepped_tiles",false) and data.get("roof_tiles","")=="cloth" and not entrances.is_empty():
		Shelter.new(shapes,body,data).tent(w,d,height,entrances[0])
		if data.has("hanging_flag"):
			_hanging_flag(_node(entrances[0],body),data["hanging_flag"])
		return
	if data.get("watchtower","") in ["portcullis","gallery"] and not entrances.is_empty():
		_watchtower(w,d,data,entrances[0].x)
		return
	if data.has("rampart"):
		const Stockyard = preload("res://presentation/voxel/props/voxel_stockyard.gd")
		Stockyard.rampart(shapes,body,w,d,height,data)
		return
	if data.get("gatehouse",false) and data.get("construction","brick")=="brick" and not entrances.is_empty():
		# Gatehouse masonry is built facing local +Z. Turn the whole batch
		# towards a side passage and bring its openings into that frame.
		if _x_face(entrances[0],w,d):
			body.rotation.y = signf(entrances[0].x) * PI * 0.5
			var local: Array[Vector3] = []
			for door: Vector3 in entrances:
				local.append(body.basis.inverse() * door)
			_gatehouse(d,w,data,local)
		else:
			_gatehouse(w,d,data,entrances)
		return
	if data.has("platform"):
		# The hall stands on its 台基: everything after this is built on top, in from its edges.
		var base: Dictionary = data["platform"]
		var inset: float = _platform(body,w,d,base,entrances)
		var raised: Array[Vector3] = []
		var hall: Node3D = _node(Vector3(0,maxi(1,int(base.get("tiers",3)))*float(base.get("tier",0.5)),0),body)
		w -= inset*2.0
		d -= inset*2.0
		for door: Vector3 in entrances:
			# Each door in the hall's wall, at the head of its flight of steps.
			if _x_face(door,w+inset*2.0,d+inset*2.0):
				raised.append(Vector3(signf(door.x)*w/2,0,door.z))
			else:
				raised.append(Vector3(door.x,0,signf(door.z)*d/2))
		entrances = raised
		arches = []
		body = hall
	for mass: Dictionary in masses:
		var bounds: Array = mass["bounds"]
		facade.covered.append(Rect2(Vector2((bounds[0]-0.5)*w,(bounds[1]-0.5)*d),Vector2((bounds[2]-bounds[0])*w,(bounds[3]-bounds[1])*d)))
	# Leave the front of the bunks open to the sky. A full-depth
	# lean-to would hide a person standing right in front of the beds.
	var apron := 0.0
	if data.get("construction","")=="open_shed":
		apron = minf(d*0.44,1.94)
		Shelter.new(shapes,body,data).bays(w,d,height,apron)
	if ruined and entrances.is_empty() and data.get("ruined_roof","") in ["pan","reed"]:
		const Ruin = preload("res://presentation/voxel/props/voxel_ruin.gd")
		Ruin.new(shapes,body).build(Vector2(w,d),enclosure,data,ambience)
		return
	# A deep porch can put the passage beyond the wall's cutting range.
	# Keep nearer passages as-is: moving one to a corner can cut the return wall.
	var openings: Array[Vector3] = []
	for entrance: Vector3 in entrances:
		var wall := door_frame(entrance,w,d).origin
		openings.append(wall if entrance.distance_to(wall)>=ENTRY_REACH else entrance)
	_walls(body,w,d,enclosure,data,openings)
	if data.get("construction","") == "iron_bars" and data.has("yard"):
		_dressed_yard(body, w, d, String(data["yard"]))
	if ruined:
		pass
	elif masses.is_empty() and String(data.get("roof_form","gable"))!="none":
		_roof(body,Vector3.BACK*(apron*0.5),w,d-apron,height,data)
	else:
		for mass: Dictionary in masses:
			var bounds: Array = mass["bounds"]
			var mw: float = (bounds[2]-bounds[0])*w
			var md: float = (bounds[3]-bounds[1])*d
			var offset := Vector3(((bounds[0]+bounds[2])*0.5-0.5)*w,0,((bounds[1]+bounds[3])*0.5-0.5)*d)
			var section: Node3D = _node(offset,body)
			var config: Dictionary = data.duplicate()
			config.merge(mass,true)
			var mh: float = config.get("height",height)
			var local_entries: Array[Vector3] = []
			for entrance: Vector3 in openings:
				local_entries.append(entrance-offset)
			_walls(section,mw,md,mh,config,local_entries)
			if config.get("roof_tiles","")=="kingfisher_pan" and config.get("roof_form","")!="terrace":
				_clerestory(section,mw,md,mh,config)
			_roof(section,Vector3.ZERO,mw,md,mh,config)
	if data.get("chimney",false):
		var spot: Array = data.get("chimney_at",[-0.24,0.17])
		var chimney_at := Vector3(w*float(spot[0]),height+0.65,d*float(spot[1]))
		if data.get("roof_stock","") in ["soot","copper"]:
			Market.flue(shapes,body,chimney_at,data)
		else:
			for course: int in 10:
				shapes.box(body,chimney_at+Vector3(0,course*0.19,0),Vector3(0.77,0.175,0.79),["625e51","77705d","686659"][course%3])
			shapes.box(body,chimney_at+Vector3(0,1.95,0),Vector3(0.94,0.2,0.95),"525649")
			shapes.box(body,chimney_at+Vector3(0,2.06,0),Vector3(0.55,0.02,0.56),"303c36")
		# 炊烟: smoke curling up from the kitchen fire.
		if data.get("smoke",false) and ambience != null:
			# On a node of its own beside the body: the body is an occluder, whose reveal
			# material would turn the see-through puffs solid.
			var smoke := Node3D.new()
			smoke.position = center+chimney_at+Vector3(0,2.2,0)
			parent.add_child(smoke)
			ambience.smoke(smoke,Vector3.ZERO,String(data.get("smoke_color","9a978d")),5,0.26)
	# 腰檐: a pent eave round a two-storey house between its floors (a tea house, a 春楼).
	if data.has("skirt"):
		_skirt(body,w,d,float(data["skirt"]),data)
	# `skirts`: one pent eave per floor of a taller house (n_street2.c: 一家三层楼的酒馆).
	for at: Variant in data.get("skirts",[]):
		_skirt(body,w,d,float(at),data)
	if ruined:
		# The roof gone, rubble and weeds inside the walls.
		for i: int in 9:
			shapes.shard(body,Vector3(rng.randf_range(-0.35,0.35)*w,0.1,rng.randf_range(-0.35,0.35)*d),Vector3(0.5,0.2,0.4),["8a8276","7a7268","948c80"][i%3],i)
			shapes.box(body,Vector3(rng.randf_range(-0.4,0.4)*w,0.14,rng.randf_range(-0.4,0.4)*d),Vector3(0.12,0.28,0.12),"5f7a3a")
		shapes.tilted_box(body,Vector3(0,0.5,0),Vector3(0.2,0.2,d*0.8),"5a4a3a",Vector3(0,0.3,0.2))
	for door: Vector3 in entrances:
		if door in arches:
			_arch(body,door,w,d,data)
		else:
			_entrance(body,door,w,d,data)
	if data.get("frieze") is Dictionary and data["frieze"].get("pattern")=="clouds":
		var painted := PaintedGate.new(shapes,body,data)
		painted.ambience = ambience
		painted.beams(w,d,height)
	elif data.has("frieze"):
		_painted_beam(body,w,d,data)
	if data.get("roof_stock", "") in ["indigo", "flowers"]:
		const Rack = preload("res://presentation/voxel/props/voxel_eave_rack.gd")
		Rack.drying(shapes, body, Vector2(w, d), height, data["roof_stock"], ambience)
	if data.has("wall_hangings"):
		facade.hangings(body,w,d,data,openings,func(node: Node3D) -> void: shapes.merge(node,body))

## A curtain wall with a clear way through it. Keep the lookout on one
## flank of a raised grille so the player can see the road beyond it.
func _watchtower(w: float, d: float, data: Dictionary, door: float) -> void:
	const Watchtower = preload("res://presentation/voxel/props/voxel_watchtower.gd")
	const Stockyard = preload("res://presentation/voxel/props/voxel_stockyard.gd")
	var frame := _node(Vector3.RIGHT*door,_body)
	var tower := Watchtower.new(shapes,frame,d,data)
	var width := tower.opening+2.88
	var grated: bool = data["watchtower"]=="portcullis"
	if grated:
		width = tower.opening
		tower.portcullis()
	else:
		tower.gallery(width)
		_roof(_body,frame.position,width,d+0.52,tower.high,data)
		if data.has("frieze"):
			_painted_beam(_node(frame.position-Vector3.UP*0.09,_body),width,d+0.23,data)
	for side: float in [-1.0,1.0]:
		var wing := (w-width)*0.5-side*door
		if wing<0.1:
			continue
		var x := side*(width+wing)*0.5
		if grated:
			# Keep both the cloth and the sentry roof away from the opening.
			var flag: Dictionary = data.get("hanging_flag",{})
			var shelter := side!=signf(float(flag.get("side",1.0)))
			tower.curtain(x,wing,shelter)
			if shelter:
				# Pitch down towards the road. The high side stands out on
				# corbels, clear of the foot of the wall in either view.
				var shed := minf(2.08,wing)
				var at := Vector3(x+side*(wing-shed)*0.5,0,d*0.56)
				tower.lookout(at,shed,d*0.49)
				var canopy := _node(frame.position+at,_body)
				canopy.rotation.y = PI
				_roof(canopy,Vector3.ZERO,shed,d*0.49,tower.high,data)
			elif not flag.is_empty():
				tower.standard(x+side*wing*0.19,flag,ambience)
		else:
			Stockyard.rampart(shapes,_node(Vector3.RIGHT*(door+x),_body),wing,d,tower.low,data)


## The first portal locates the tall central bay. The rest of the same
## footprint is given over to the low flanking wings and their service doors.
func _gatehouse(w: float, d: float, data: Dictionary, entrances: Array[Vector3]) -> void:
	const Gatehouse = preload("res://presentation/voxel/props/voxel_gatehouse.gd")
	var masonry := Gatehouse.new(shapes,_body,data)
	var height := float(data.get("height",5.8))
	var low := float(data.get("enclosure_height",3.1))
	var eave := low+1.26
	var center := Vector3.RIGHT*entrances[0].x
	var width := minf(1.43*height,w-2*absf(center.x))
	var opening := height*0.55
	masonry.block(center,Vector2(width,d),eave,entrances,true,opening)
	var frame := _node(center+Vector3.BACK*d/2,_body)
	frame.scale.y = opening*0.96/2.4
	_gate_leaves(frame,{"gate":data.get("gate","black"),"doorway_width":opening+0.36,"sill":data.get("step","72665c")})
	if data.has("hanging_flag"):
		_hanging_flag(_node(center+Vector3.BACK*d/2,_body), data["hanging_flag"])
	var secondary := data.duplicate()
	secondary.erase("corner_beasts")
	secondary.merge({"ridge":"x","rise":0.86,"eave_lift":0.21,"roof_form":"gable","overhang":0.45,"ridge_tips":false},true)
	for side: float in [-1.0,1.0]:
		var wing := (w-width)*0.5-side*center.x
		if wing<0.1:
			continue
		var at := center+Vector3.RIGHT*side*(width+wing)*0.5
		masonry.block(at,Vector2(wing,d),low,entrances,false,low*0.64)
		_roof(_body,at,wing,d,low,secondary)
	masonry.gallery(center,width,d,eave,height)
	secondary.merge({"roof_form":"hip","eave_lift":0.43,"overhang":0.84},true)
	_roof(_body,center,width,d,eave,secondary)
	_roof(_body,center,width-0.58,d-0.58,height,data)

## Stamped earth inside open iron enclosures. A paler walk runs between
## the gates, with more intact bedding straw near the rails.
func _dressed_yard(body: Node3D, w: float, d: float, soil: String) -> void:
	var dirt := Shapes.spot_rng(body.position, 46)
	var cols := ceili(w * 2.0)
	var rows := ceili(d * 2.0)
	var step := Vector2(w / cols, d / rows)
	for j: int in rows:
		var z := (j + 0.5) * step.y - d / 2.0
		var i := 0
		while i < cols:
			var count := mini(cols - i, dirt.randi_range(1,3))
			var span := step.x * count
			var x := i * step.x + (span - w) * 0.5
			var grade := 0.22 * (1.0 - smoothstep(0.3, d * 0.45, absf(z)))
			var tint := Color(soil).lightened(grade * dirt.randf_range(0.32,0.86))
			shapes.box(body, Vector3(x,0.027,z), Vector3(span,0.025,step.y), Shapes.tinted(tint.to_html(false),dirt,0.069))
			if absf(z) > d * 0.22:
				for k: int in dirt.randi_range(0,4):
					var at := Vector3(x + span * dirt.randf_range(-0.32,0.32),0.047,z + step.y * dirt.randf_range(-0.38,0.38))
					shapes.box(body, at, Vector3(dirt.randf_range(0.083,0.28),0.014,0.041), Shapes.tinted("cf9b55",dirt,0.19))
			i += count


## Whether an entrance (from the building's middle) is in an east or west wall.
static func _x_face(door: Vector3, w: float, d: float) -> bool:
	return w/2-absf(door.x) < d/2-absf(door.z)

static func doorway_width(data: Dictionary) -> float:
	return float(data.get("doorway_width",2.3))

## A passage can be outside the building. Both the facade and an operable
## gate use the same wall plane, including on narrow, side-facing shops.
static func door_frame(door: Vector3, w: float, d: float) -> Transform3D:
	var side := _x_face(door,w,d)
	var wall := Vector3(signf(door.x)*w/2,0,door.z) if side else Vector3(door.x,0,signf(door.z)*d/2)
	var yaw := signf(door.x)*PI/2 if side else (0.0 if door.z>0 else PI)
	return Transform3D(Basis(Vector3.UP,yaw),wall)

## 台基 (`platform`: {"tiers", "tier", "setback", "apron", "stone", "rail", "stairs", "ramp",
## "moss"}): a great hall on stepped terraces of white stone (三层汉白玉的台基), each `tier` high
## and `setback` in from the one below, a 须弥座 waist round each and a balustrade on its edge with
## a spout under every other post. At each entrance a flight of steps `stairs` wide climbs from
## the ground to the top, a carved slab (`ramp`: 御路, its colour) down its middle; the lowest
## terrace stands one setback in from the rect's edge so the flight starts on that edge. `stone`:
## [waist, lip, shade], `rail`: [post, rail], `moss`: what grows in the joints. Returns how far in
## from the rect's edge the hall's walls stand (`apron`: the top terrace's width round them).
## For a plain hall: one mass, doors in the middle of a face (no `masses`, `arches` or `chimney`,
## which are drawn for a house on the ground).
func _platform(body: Node3D, w: float, d: float, spec: Dictionary, entrances: Array[Vector3]) -> float:
	var tiers: int = maxi(1,int(spec.get("tiers",3)))
	var tall: float = float(spec.get("tier",0.5))
	var back: float = maxf(0.3,float(spec.get("setback",1.0)))
	var stone: Array = spec.get("stone",["d6d2c6","e4e0d4","bcb8aa"])
	var rail: Array = spec.get("rail",["dedace","ebe7db"])
	var stairs: float = float(spec.get("stairs",4.0))
	var moss: String = String(spec.get("moss","7c8a5c"))
	for tier: int in tiers:
		var inset: float = (tier+1)*back
		var tw: float = w-inset*2.0
		var td: float = d-inset*2.0
		var y: float = tier*tall
		shapes.box(body,Vector3(0,y+tall*0.5,0),Vector3(tw-0.14,tall,td-0.14),String(stone[2]))
		shapes.box(body,Vector3(0,y+tall*0.15,0),Vector3(tw,tall*0.3,td),String(stone[0]))
		shapes.box(body,Vector3(0,y+tall*0.88,0),Vector3(tw+0.06,tall*0.24,td+0.06),String(stone[1]))
		for side: int in 4:
			var along_x: bool = side<2
			var length: float = tw if along_x else td
			var fixed: float = (td if along_x else tw)/2*(1 if side%2 else -1)
			var out := Vector3(0,0,signf(fixed)) if along_x else Vector3(signf(fixed),0,0)
			# Where a flight of steps comes up through this edge.
			var gaps: Array[Vector2] = []
			for door: Vector3 in entrances:
				if _x_face(door,w,d) != along_x and signf(door.z if along_x else door.x) == signf(fixed):
					var mid: float = door.x if along_x else door.z
					gaps.append(Vector2(mid-stairs/2-0.2,mid+stairs/2+0.2))
			var posts: int = maxi(2,roundi(length/0.8))
			for post: int in posts+1:
				var along: float = -length/2+0.08+post*(length-0.16)/posts
				var at := Vector3(along,y+tall,fixed) if along_x else Vector3(fixed,y+tall,along)
				at -= out*0.1
				# The top's flags, their joints running in from the edge; moss in a few.
				if post < posts:
					var joint := at-out*(back/2-0.1)+(Vector3(1,0,0) if along_x else Vector3(0,0,1))*(length-0.16)/posts*0.5
					var grown: bool = noise.get_noise_2d((body.position.x+joint.x)*41,(body.position.z+joint.z)*41) > 0.22
					shapes.box(body,joint+Vector3(0,0.006,0),Vector3(0.03,0.012,back-0.25) if along_x else Vector3(back-0.25,0.012,0.03),moss if grown else String(stone[2]))
				var open: bool = false
				for gap: Vector2 in gaps:
					open = open or (along > gap.x and along < gap.y)
				if open:
					continue
				shapes.box(body,at+Vector3(0,0.3,0),Vector3(0.14,0.6,0.14),String(rail[0]))
				shapes.box(body,at+Vector3(0,0.66,0),Vector3(0.18,0.12,0.18),String(rail[1]))
				if post%2 == 0:
					# 螭首: a spout's head out over the edge under the post.
					shapes.box(body,at+out*0.26-Vector3(0,0.1,0),Vector3(0.14,0.12,0.3) if along_x else Vector3(0.3,0.12,0.14),String(rail[0]))
				if post == posts:
					continue
				var next: float = along+(length-0.16)/posts
				var shut: bool = false
				for gap: Vector2 in gaps:
					shut = shut or (next > gap.x and next < gap.y)
				if shut:
					continue
				var mid_at := at+(Vector3(1,0,0) if along_x else Vector3(0,0,1))*(length-0.16)/posts*0.5
				shapes.box(body,mid_at+Vector3(0,0.2,0),Vector3((length-0.16)/posts-0.14,0.34,0.06) if along_x else Vector3(0.06,0.34,(length-0.16)/posts-0.14),String(rail[1]))
				shapes.box(body,mid_at+Vector3(0,0.46,0),Vector3((length-0.16)/posts-0.14,0.08,0.1) if along_x else Vector3(0.1,0.08,(length-0.16)/posts-0.14),String(rail[0]))
	var run: float = tiers*back
	var rise: float = tiers*tall
	var slope: float = atan2(rise,run)
	for door: Vector3 in entrances if stairs > 0.0 else []:
		var x_face: bool = _x_face(door,w,d)
		var foot: Node3D = _node(Vector3(signf(door.x)*w/2,0,door.z) if x_face else Vector3(door.x,0,signf(door.z)*d/2),body)
		foot.rotation.y = signf(door.x)*PI/2 if x_face else (0.0 if door.z>0 else PI)
		var per_tier: int = maxi(2,roundi(tall/0.125))
		var steps: int = tiers*per_tier
		for step: int in steps:
			var top: float = (step+1)*rise/steps
			var z: float = -(step+0.5)*run/steps
			# One even flight from the ground to the top terrace, its treads edged a shade darker.
			shapes.box(foot,Vector3(0,top/2,z),Vector3(stairs,top,run/steps+0.01),String(stone[step%2]))
			shapes.box(foot,Vector3(0,top+0.004,z+run/steps*0.4),Vector3(stairs-0.1,0.008,0.03),String(stone[2]))
		# 御路: the carved slab laid down the middle of the flight, never stepped on.
		if spec.has("ramp"):
			shapes.tilted_box(foot,Vector3(0,rise/2+0.07,-run/2),Vector3(stairs*0.3,0.1,sqrt(run*run+rise*rise)),String(spec["ramp"]),Vector3(slope,0,0))
			for cloud: int in 5:
				var t: float = (cloud+0.5)/5.0
				shapes.tilted_box(foot,Vector3(sin(cloud*2.3)*stairs*0.06,t*rise+0.13,-t*run),Vector3(stairs*0.16,0.04,0.34),Color(String(spec["ramp"])).darkened(0.1).to_html(false),Vector3(slope,0,0))
		for side: float in [-1.0,1.0]:
			# 垂带 and the rail stepping down beside the flight.
			shapes.tilted_box(foot,Vector3(side*(stairs/2+0.1),rise/2+0.04,-run/2),Vector3(0.24,0.12,sqrt(run*run+rise*rise)),String(stone[1]),Vector3(slope,0,0))
			shapes.tilted_box(foot,Vector3(side*(stairs/2+0.1),rise/2+0.62,-run/2),Vector3(0.1,0.08,sqrt(run*run+rise*rise)),String(rail[0]),Vector3(slope,0,0))
			for post: int in tiers*2+1:
				var t: float = float(post)/(tiers*2)
				shapes.box(foot,Vector3(side*(stairs/2+0.1),t*rise+0.36,-t*run),Vector3(0.14,0.6,0.14),String(rail[0]))
				shapes.box(foot,Vector3(side*(stairs/2+0.1),t*rise+0.72,-t*run),Vector3(0.18,0.12,0.18),String(rail[1]))
	return tiers*back+float(spec.get("apron",1.2))

func _walls(body: Node3D, w: float, d: float, height: float, data: Dictionary, entrances: Array[Vector3]) -> void:
	var plaster := Color(String(data.get("wall","c8b999")))
	var timber: String = data.get("timber","79533d")
	var construction: String = data.get("construction","plaster")
	var bay: int = int(data.get("bay",6))
	var foundation: float = data.get("foundation",0.48)
	var gap_half: float = doorway_width(data)/2.0
	var ruined: bool = data.get("ruined",false)
	var wears: bool = facade != null and Facade.wears(data)
	for side: int in 4:
		if construction=="open_shed" and side!=1:
			continue
		var along_x: bool = side<2
		var length: float = w if along_x else d
		var fixed: float = (d if along_x else w)/2*(1 if side%2 else -1)
		var out := Vector3(0,0,signf(fixed)) if along_x else Vector3(signf(fixed),0,0)
		for i: int in ceili(length/0.5):
			var along: float = -length/2+0.25+i*0.5
			var at := Vector3(along,height/2,fixed) if along_x else Vector3(fixed,height/2,along)
			var gap: bool = false
			# Couplets either side of a door in the wall (voxel_facade.gd) take the place of the
			# windows next to it.
			var beside: bool = false
			for door: Vector3 in entrances:
				if absf((door.z if along_x else door.x)-fixed)<ENTRY_REACH and absf((door.x if along_x else door.z)-along)<gap_half:
					gap = true
				elif data.has("couplets") and absf((door.z if along_x else door.x)-fixed)<0.5 and absf((door.x if along_x else door.z)-along)<gap_half+0.8 and not Facade.facing_away(body,out):
					beside = true
			if gap:
				continue
			var weather: float = noise.get_noise_2d((body.position.x+at.x)*29,(body.position.z+at.z)*29)
			if ruined:
				# Walls fallen to uneven heights, a gap here and there.
				if weather > 0.32:
					continue
				var left: float = height*(0.35+0.45*(weather+0.5))
				at.y = left/2
				shapes.box(body,at,Vector3(0.50,left,0.24) if along_x else Vector3(0.24,left,0.50),plaster.darkened(0.1).to_html(false))
				continue
			if construction=="cloth":
				# 粗布营帐 (camp1–8.c): cloth panels between poles, sagging, patched, guyed to the ground.
				var cloth: Array = data.get("bands",["8a7a5c","948466","7e6e52"])
				var sag: float = 0.08*absf(sin(i*1.7+side))
				shapes.box(body,at-Vector3(0,sag/2,0),Vector3(0.50,height-sag,0.16) if along_x else Vector3(0.16,height-sag,0.50),String(cloth[(i/2+side)%cloth.size()]))
				if i%bay==0:
					shapes.box(body,at+out*0.1,Vector3(0.1,height+0.15,0.1),timber)
					var slope: float = atan2(1.0,height)
					shapes.tilted_box(body,Vector3(at.x,height/2,at.z)+out*0.5,Vector3(0.03,sqrt(height*height+1.0),0.03),"a08e62",Vector3(-slope*out.z,0,0) if along_x else Vector3(0,0,slope*out.x))
					shapes.box(body,Vector3(at.x,0.08,at.z)+out*1.0,Vector3(0.08,0.16,0.08),"5a4a3a")
				if weather>0.3:
					shapes.box(body,Vector3(at.x,0.6+weather,at.z)+out*0.09,Vector3(0.3,0.25,0.03) if along_x else Vector3(0.03,0.25,0.3),String(data.get("patch","6e5e46")))
				continue
			if construction=="posts":
				# 竹竿作架 (melonguard.c): an open shed, a bamboo pole every `bay` steps, nothing between.
				if i%bay==0:
					shapes.box(body,at,Vector3(0.16,height,0.16),String(data.get("poles","8a8a4a")))
					for joint: float in [0.9,1.8]:
						shapes.box(body,Vector3(at.x,joint,at.z),Vector3(0.19,0.04,0.19),"6e6e38")
				continue
			if construction=="iron_bars":
				# 铁栅 (canyon3.c): the palisade round the camp's yards — bars, spikes, rails, a stone sill.
				shapes.box(body,Vector3(at.x,0.1,at.z),Vector3(0.5,0.2,0.3) if along_x else Vector3(0.3,0.2,0.5),"7d7262")
				for bar: int in 2:
					var offset: float = -0.125+bar*0.25
					var bar_at := Vector3(at.x+offset,0,at.z) if along_x else Vector3(at.x,0,at.z+offset)
					shapes.box(body,bar_at+Vector3(0,0.2+height/2,0),Vector3(0.1,height,0.1),String(data.get("iron","3a3835")))
					shapes.box(body,bar_at+Vector3(0,0.3+height,0),Vector3(0.06,0.2,0.06),"2e2c2a")
				for rail: float in [0.9,height-0.5]:
					shapes.box(body,Vector3(at.x,rail,at.z),Vector3(0.52,0.08,0.14) if along_x else Vector3(0.14,0.08,0.52),String(data.get("rail","46423e")))
				continue
			var panel := Vector3(0.50,height,0.24) if along_x else Vector3(0.24,height,0.50)
			# A brick wall's `mortar` shows in the joints between its bricks (the panel behind them).
			var face: Color = Color(String(data["mortar"])) if construction=="brick" and data.has("mortar") else plaster
			var tone: String = face.darkened(0.035*roundf((weather+0.5)*3)).to_html(false)
			shapes.box(body,at,panel,tone)
			# Stone plinth courses have their own lengths, joints and water staining.
			for course: int in maxi(1,ceili(foundation/0.22)):
				var base_at := Vector3(at.x,0.10+course*0.21,at.z)+out*0.06
				var plinth: Array = data.get("plinth",["848572","92907b","777d6c"])
				shapes.shard(body,base_at,Vector3(0.53,0.21,0.37) if along_x else Vector3(0.37,0.21,0.53),String(plinth[(i+course)%plinth.size()]),i+course,0.02*sin(i))
			if construction in ["timber","open_shed"]:
				# `boards`: the weatherboards' colours.
				var boards: Array = data.get("boards",["96744e","896747","a17c53"])
				for board: int in ceili(height/0.21):
					shapes.box(body,Vector3(at.x,board*0.21+0.1,at.z)+out*0.14,Vector3(0.495,0.19,0.035) if along_x else Vector3(0.035,0.19,0.495),String(boards[(board+i/3)%boards.size()]))
			elif construction=="rubble":
				# Dry-laid field stone: courses of irregular blocks proud of the face.
				for course: int in ceili(height/0.3):
					var stone_at := Vector3(at.x+sin(i*2.7+course)*0.06,course*0.3+0.15,at.z)+out*0.14
					var stones: Array = data.get("stones",["8a7c64","978a70","7a6e5a","a39577"])
					shapes.shard(body,stone_at,Vector3(0.52,0.28,0.12) if along_x else Vector3(0.12,0.28,0.52),String(stones[(i*3+course)%stones.size()]),i+course,0.0)
			elif construction=="earth":
				# 土墙: rammed earth in bands, rain-scored, a crack here and there.
				var bands: Array = data.get("bands",["a68a5f","9a7f57","b0946a"])
				for band: int in ceili(height/0.35):
					shapes.box(body,Vector3(at.x,band*0.35+0.17,at.z)+out*0.13,Vector3(0.5,0.33,0.03) if along_x else Vector3(0.03,0.33,0.5),String(bands[(band+floori(i/4.0))%bands.size()]))
				if i%5==2:
					shapes.box(body,Vector3(at.x,height*0.55,at.z)+out*0.15,Vector3(0.04,height*0.4,0.02) if along_x else Vector3(0.02,height*0.4,0.04),"5e4a35")
			elif construction=="brick":
				# `brick`: the bricks' colours (逆灵宫's black brick); `mortar` between them.
				var bricks: Array = data.get("brick",["737c73","858b7a","69766e"])
				for course: int in ceili(height/0.28):
					var brick_at := Vector3(at.x,course*0.28+0.13,at.z)+out*0.15
					shapes.box(body,brick_at,Vector3(0.465,0.25,0.05) if along_x else Vector3(0.05,0.25,0.465),String(bricks[(i+course*2)%bricks.size()]))
			elif weather>0.05 and i%3==1:
				# Small patches of lost plaster expose the underlying masonry near the base.
				for chip: int in 3:
					shapes.box(body,Vector3(at.x,foundation+0.13+chip*0.17,at.z)+out*0.135,Vector3(0.40-chip*0.09,0.15,0.025) if along_x else Vector3(0.025,0.15,0.40-chip*0.09),"a29171")
			# 墙裙 (`wall_bands`: a colour, or {"color", "height"}): a dado along the foot of the wall
			# in another colour, as the dark grey band under a whitewashed house.
			if data.has("wall_bands"):
				var band: Dictionary = data["wall_bands"] if data["wall_bands"] is Dictionary else {"color":String(data["wall_bands"])}
				var band_h: float = float(band.get("height",1.0))
				shapes.box(body,Vector3(at.x,foundation+band_h/2+0.02,at.z)+out*0.03,Vector3(0.50,band_h,0.26) if along_x else Vector3(0.26,band_h,0.50),String(band.get("color","6b6e66")))
			# 刷白剥落 (`whitewash`: the share of panels whose lime has flaked): the brick or daub under
			# it (`peel` colours) shows in ragged patches, the same patches every build.
			var peel: float = float(data.get("whitewash",0.0))
			if peel > 0.0:
				var spot: Vector3 = body.global_transform*at
				var h: int = Shapes.place_seed(roundi(spot.x*4),0,roundi(spot.z*4),11)
				if float(h%997)/997.0 < peel:
					var under: Array = data.get("peel",["9a8a78","8b7c6c","a39483"])
					for chip: int in 1+(h/1000)%3:
						var y: float = foundation+0.3+float((h/(7000*(chip+1)))%100)/100.0*maxf(0.2,height-foundation-0.9)
						var span: float = 0.18+float((h/(300*(chip+1)))%100)/100.0*0.26
						shapes.box(body,Vector3(at.x,y,at.z)+out*0.13,Vector3(span,0.12+chip*0.07,0.025) if along_x else Vector3(0.025,0.12+chip*0.07,span),String(under[(h/13+chip)%under.size()]))
			if wears:
				var windowed: bool = i%bay in [2,3] and height>2.4 and not beside and not data.has("frieze")
				facade.panel(body,at,out,along_x,height,foundation,minf(2.05,height-0.9) if windowed else -1.0,data,body==_body)
				if construction=="plaster" and data.get("roof_tiles","")=="swept_slate" and data.has("damp") and (i==0 or i==ceili(length/0.5)-1):
					_moss(body,at,out,foundation,data)
			if i%bay==0 and data.has("columns"):
				# `columns`: great lacquered pillars proud of the wall on stone bases (金瓦红柱), in
				# place of the timber posts.
				shapes.box(body,at+out*0.2,Vector3(0.36,height+0.08,0.36),String(data["columns"]))
				shapes.box(body,Vector3(at.x,0.11,at.z)+out*0.2,Vector3(0.5,0.22,0.5),"d6d2c6")
			elif i%bay==0:
				shapes.box(body,at+out*0.08,Vector3(0.18,height+0.08,0.31) if along_x else Vector3(0.31,height+0.08,0.18),timber)
			elif i%bay in [2,3] and height>2.4 and not beside and not data.has("frieze"):
				var window_y: float = minf(2.05,height-0.9)
				var window_at := Vector3(at.x,window_y,at.z)+out*0.18
				shapes.box(body,window_at,Vector3(0.47,0.94,0.10) if along_x else Vector3(0.10,0.94,0.47),timber)
				shapes.window(body,window_at+out*0.06,Vector3(0.35,0.73,0.03) if along_x else Vector3(0.03,0.73,0.35))
				# `window_lights`: false for houses deep in a block, whose windows light no street
				# (a city's hundreds of them would each split the batches round them).
				if i==3 and data.get("window_lights",true):
					var light := OmniLight3D.new()
					light.position = window_at+out*0.6
					light.light_color = Color("ffc27a")
					light.omni_range = 3.0
					light.omni_attenuation = 1.6
					light.set_meta("day_energy",0.0)
					light.set_meta("night_energy",1.2)
					body.add_child(light)
				shapes.box(body,window_at+out*0.09,Vector3(0.045,0.76,0.03) if along_x else Vector3(0.03,0.76,0.045),timber)
				if data.get("lattice",false):
					# `lattice`: true for the plain rails, or a pattern's name (a walkway's 漏窗 differ
					# bay by bay: 直棂, 冰裂, 回纹, 万字).
					lattice(shapes,body,window_at+out*0.1,Vector2(0.40,0.72),out,String(data["lattice"]) if data["lattice"] is String else "rails",timber)
				if construction=="timber" and i%bay==2:
					shapes.box(body,window_at+out*0.13,Vector3(0.38,0.78,0.06) if along_x else Vector3(0.06,0.78,0.38),"796348")
				# Not where a gallery runs across the window (its rail and floor are there).
				if data.has("windows") and facade != null and not (data.get("gallery",false) and window_y+0.5 > height-1.3):
					facade.window(body,at,window_y,out,along_x,1.0 if i%bay==2 else -1.0,data,timber)
		if construction in ["cloth","iron_bars"]:
			# A rope along a tent's eave; nothing over a palisade.
			if construction=="cloth":
				shapes.box(body,Vector3(0,height+0.02,fixed) if along_x else Vector3(fixed,height+0.02,0),Vector3(w,0.07,0.07) if along_x else Vector3(0.07,0.07,d),"a08e62")
		elif not ruined:
			shapes.box(body,Vector3(0,height-0.13,fixed) if along_x else Vector3(fixed,height-0.13,0),Vector3(w,0.18,0.33) if along_x else Vector3(0.33,0.18,d),timber)
		if data.get("gallery",false):
			var rail_at := Vector3(0,height-0.65,fixed) if along_x else Vector3(fixed,height-0.65,0)
			shapes.box(body,rail_at+out*0.32,Vector3(w,0.13,0.12) if along_x else Vector3(0.12,0.13,d),timber)
			shapes.box(body,rail_at+out*0.26-Vector3(0,0.55,0),Vector3(w,0.13,0.55) if along_x else Vector3(0.55,0.13,d),"8a6546")
			# The rail carries a run of little silk lamps. Only the large
			# porch lanterns cast light. The small lights share its batches.
			if data.has("gallery_lanterns"):
				var along_rail := Vector3.RIGHT if along_x else Vector3.BACK
				var count := maxi(1,floori(length/1.42))
				for i: int in count:
					var base := rail_at+along_rail*length*((i+0.5)/count-0.5)
					var p := base+out*0.62-Vector3.UP*0.32
					shapes.box(body,base+out*0.42,Vector3(0.09,0.09,0.52) if along_x else Vector3(0.52,0.09,0.09),"b99450")
					shapes.box(body,p,Vector3(0.36,0.47,0.36),data["gallery_lanterns"])
					shapes.box(body,p+out*0.185,Vector3(0.18,0.32,0.02) if along_x else Vector3(0.02,0.32,0.18),"ff9132:glow")
					for end: float in [-1.0,1.0]:
						shapes.box(body,p+Vector3.UP*end*0.24,Vector3(0.27,0.075,0.27),"732616")
					shapes.box(body,p-Vector3.UP*0.36,Vector3(0.058,0.2,0.058),"dc6c22")
			for post: int in ceili(length/0.55):
				var along: float = -length/2+post*0.55
				shapes.box(body,(Vector3(along,height-0.90,fixed) if along_x else Vector3(fixed,height-0.90,along))+out*0.32,Vector3(0.065,0.5,0.065),timber)

## Rain shed by the lifted corners darkens the stone there. The last tufts
## of moss climb up the wall in wisps and gather thickly on the plinth.
func _moss(body: Node3D, at: Vector3, out: Vector3, base: float, data: Dictionary) -> void:
	if Facade.facing_away(body,out):
		return
	var random := Shapes.spot_rng(body.global_transform*at)
	var colors: Array = data.get("weed_colors",Facade.GREENS)
	if colors.is_empty() or random.randf() < 0.26:
		return
	var across := Vector3(out.z,0,-out.x)
	var course := Vector3(at.x,base,at.z)+out*0.177
	var height: int = random.randi_range(4,13)
	for i: int in height:
		var spot := course+Vector3.UP*(i*0.097)+across*(0.08*sin(i*0.83)+random.randf_range(-0.12,0.12))
		var width: float = 0.32-0.23*float(i)/height
		var size := Vector3(width,0.13,0.155) if out.x==0 else Vector3(0.155,0.13,width)
		var color := shapes.color(String(colors[i%colors.size()])).darkened(random.randf_range(0.11,0.39))
		shapes.tilted_box(body,spot,size,color.to_html(false),Vector3(0,0.1,sin(i)*0.2))

## 窗棂 / 漏窗 patterns on a window's plane: `at` its centre, `span` its width and height, `out`
## the wall's outward normal (±x or ±z), thin pieces in `color`. "rails": three bars across (the
## old plain lattice); "grid": three bars each way (a garden wall's old 漏窗); "bars": 直棂,
## upright bars with one rail; "ice": 冰裂纹, short pieces at odd angles like cracked ice;
## "fret": 回纹, a border and a meander of nested squares; "wan": 万字纹, 卍 crosses in a grid;
## "diamond": 菱花, bars leaning both ways; "coin": 古钱纹, square rings in a grid. The same
## pattern draws the same every build (nothing random).
static func lattice(shapes: Shapes, into: Node3D, at: Vector3, span: Vector2, out: Vector3, pattern: String, color: String, depth: float = 0.03) -> void:
	var along_x: bool = absf(out.z) > 0.5
	var piece := func(dx: float, dy: float, w: float, h: float, roll: float = 0.0) -> void:
		var pos: Vector3 = at+(Vector3(dx,dy,0) if along_x else Vector3(0,dy,dx))
		var size := Vector3(w,h,depth) if along_x else Vector3(depth,h,w)
		if roll == 0.0:
			shapes.box(into,pos,size,color)
		else:
			shapes.tilted_box(into,pos,size,color,Vector3(0,0,roll) if along_x else Vector3(roll,0,0))
	var thin: float = 0.035
	match pattern:
		"grid":
			for bar: int in 3:
				piece.call(0.0,-span.y*0.32+bar*span.y*0.32,span.x*0.9,thin+0.015)
				piece.call(-span.x*0.32+bar*span.x*0.32,0.0,thin+0.015,span.y*0.9)
		"bars":
			var count: int = maxi(3,roundi(span.x/0.11))
			for bar: int in count:
				piece.call(-span.x/2+(bar+0.5)*span.x/count,0.0,thin,span.y)
			piece.call(0.0,span.y*0.18,span.x,thin)
		"ice":
			# Cracks radiating from a few points, each piece leaning its own way.
			var seeds: Array = [Vector2(-0.3,0.25),Vector2(0.25,-0.3),Vector2(0.05,0.1),Vector2(-0.2,-0.3),Vector2(0.3,0.3)]
			for i: int in 14:
				var from: Vector2 = seeds[i%seeds.size()]*span
				var roll: float = fposmod(i*2.399,PI)-PI/2
				var length: float = span.length()*(0.22+fposmod(i*0.618,1.0)*0.16)
				var mid: Vector2 = from+Vector2(cos(roll),sin(roll))*length*0.5
				mid = mid.clamp(-span/2+Vector2(0.06,0.06),span/2-Vector2(0.06,0.06))
				piece.call(mid.x,mid.y,length,thin,roll)
			piece.call(0.0,span.y/2-thin/2,span.x,thin)
			piece.call(0.0,-span.y/2+thin/2,span.x,thin)
		"fret":
			# A border and, inside it, a meander of hooked squares along the middle.
			piece.call(0.0,span.y/2-0.03,span.x,thin)
			piece.call(0.0,-span.y/2+0.03,span.x,thin)
			piece.call(-span.x/2+0.03,0.0,thin,span.y)
			piece.call(span.x/2-0.03,0.0,thin,span.y)
			var cell: float = minf(span.x,span.y)*0.42
			var across: int = maxi(1,floori(span.x/cell))
			for i: int in across:
				var cx: float = -span.x/2+(i+0.5)*span.x/across
				var h: float = cell*0.5
				piece.call(cx,h*0.9,cell*0.8,thin)
				piece.call(cx-cell*0.4,0.0,thin,h*1.8)
				piece.call(cx,-h*0.9,cell*0.8,thin)
				piece.call(cx+cell*0.4,-h*0.3,thin,h*1.2)
				piece.call(cx+cell*0.1,h*0.3,cell*0.6,thin)
				piece.call(cx+cell*0.1,-h*0.3,thin,h*0.6)
		"wan":
			# 卍 in each cell: a cross with a hook at every arm's end.
			var step: float = 0.2
			var cols: int = maxi(1,floori(span.x/step))
			var rows: int = maxi(1,floori(span.y/step))
			for col: int in cols:
				for row: int in rows:
					var cx: float = -span.x/2+(col+0.5)*span.x/cols
					var cy: float = -span.y/2+(row+0.5)*span.y/rows
					var arm: float = step*0.42
					piece.call(cx,cy,arm*2,thin)
					piece.call(cx,cy,thin,arm*2)
					piece.call(cx+arm,cy+arm*0.5,thin,arm)
					piece.call(cx-arm,cy-arm*0.5,thin,arm)
					piece.call(cx+arm*0.5,cy-arm,arm,thin)
					piece.call(cx-arm*0.5,cy+arm,arm,thin)
		"diamond":
			# 菱花: short bars leaning both ways, cell by cell, meeting in diamonds.
			var step: float = 0.18
			var cols: int = maxi(1,floori(span.x/step))
			var rows: int = maxi(1,floori(span.y/step))
			for col: int in cols:
				for row: int in rows:
					var cx: float = -span.x/2+(col+0.5)*span.x/cols
					var cy: float = -span.y/2+(row+0.5)*span.y/rows
					var r: float = minf(span.x/cols,span.y/rows)*0.5
					for corner: int in 4:
						var sx: float = -1.0 if corner%2==0 else 1.0
						var sy: float = -1.0 if corner<2 else 1.0
						piece.call(cx+sx*r*0.5,cy+sy*r*0.5,thin,r*1.42,sx*sy*PI/4)
			piece.call(0.0,span.y/2-thin/2,span.x,thin)
			piece.call(0.0,-span.y/2+thin/2,span.x,thin)
		"coin":
			# 古钱纹: square rings with a square hole, in a grid.
			var step: float = 0.19
			var cols: int = maxi(1,floori(span.x/step))
			var rows: int = maxi(1,floori(span.y/step))
			for col: int in cols:
				for row: int in rows:
					var cx: float = -span.x/2+(col+0.5)*span.x/cols
					var cy: float = -span.y/2+(row+0.5)*span.y/rows
					var r: float = step*0.44
					piece.call(cx,cy+r,r*2,thin)
					piece.call(cx,cy-r,r*2,thin)
					piece.call(cx+r,cy,thin,r*2)
					piece.call(cx-r,cy,thin,r*2)
					piece.call(cx,cy,r*0.7,r*0.7)
		_:
			for bar: float in [-0.20,0.04,0.26]:
				piece.call(0.0,bar,span.x,thin)

func _roof(into: Node3D, at: Vector3, w: float, d: float, height: float, data: Dictionary) -> void:
	var direction: String = data.get("ridge", "z" if d>w else "x")
	var root: Node3D = _node(at,into)
	if direction=="z":
		root.rotation.y = PI/2
	var wide: float = (d if direction=="z" else w)+float(data.get("overhang",0.7))
	var deep: float = (w if direction=="z" else d)+float(data.get("overhang",0.7))
	var rise: float = data.get("rise",1.5)
	var form: String = data.get("roof_form","gable")
	var curve: float = data.get("eave_lift",0.10)
	# A glazed roof ("<hex>:gloss", 琉璃瓦) keeps its shine on every tile.
	var roof_color: String = String(data.get("roof","50626a"))
	var tint := Color(roof_color.get_slice(":",0))
	var glaze: String = "" if not roof_color.contains(":") else ":"+roof_color.get_slice(":",1)
	var timber: String = data.get("timber","79533d")
	if form=="terrace":
		_terrace(root,wide,deep,height,data)
		return
	if Shelter.reed_gable(data):
		Shelter.new(shapes,root,data).reed_roof(Vector2(wide,deep),height,rise)
		return
	if data.get("stepped_tiles",false):
		if data.get("roof_tiles","")=="cloth":
			root.name = "CanvasRoof"
			Shelter.new(shapes,root,data).field_roof(Vector2(wide,deep),height,rise)
			return
		if data.get("roof_tiles","")=="sun_pan":
			const SunRoof = preload("res://presentation/voxel/props/voxel_sun_roof.gd")
			SunRoof.new(shapes,root,data).build(Vector2(wide,deep),height,facade,ambience)
			return
		var roof := SteppedRoof.new(shapes,root,facade,data)
		roof.build(Vector2(wide,deep),height,ambience)
		if roof.material=="court_pan":
			if data.has("ridge_beasts"):
				roof.procession(_beast_spec(data["ridge_beasts"]))
			return
		if roof.ridge_length>0.0:
			_ridge_ornaments(root,roof.ridge_length,roof.ridge_top,0.0,data,roof.ridge_z)
		# The long files of beasts on court roofs follow the actual steps.
		if data.has("ridge_beasts") and roof.material!="swept_slate":
			var info := _beast_spec(data["ridge_beasts"])
			var count := mini(roof.shoulder_tiles.size(),maxi(1,int(info.get("count",3))-1))
			for i: int in count:
				var p := roof.shoulder_tiles[floori((i+0.5)*roof.shoulder_tiles.size()/count)]
				for corner: Vector3 in [Vector3(1,1,1),Vector3(-1,1,1),Vector3(1,1,-1),Vector3(-1,1,-1)]:
					_beast(root,p*corner,info.get("color","3e3f3a"),atan2(corner.x,corner.z))
		return
	if data.get("roof_tiles","")=="swept_slate":
		Slate.new(shapes,root,data).build(Vector2(wide,deep),height,ambience)
		return
	if form=="gable" and data.get("roof_tiles","")=="pan_tiles":
		_swept_roof(root,wide,deep,height,rise,curve,tint,glaze,data)
		return
	var cols: int = ceili(wide/0.37)
	var rows: int = ceili(deep/0.37)
	var spacing_x: float = wide/cols
	var spacing_z: float = deep/rows
	# Solid stepped gable ends under the roof, instead of floating open triangular gaps. A 歇山
	# roof's 山花 stand set in from the ends, over the hip that runs all round below them.
	if form in ["gable","xieshan"]:
		var band: float = XIESHAN_BAND*deep/2 if form=="xieshan" else 0.0
		for end: float in [-1.0,1.0]:
			for tier: int in ceili(rise/0.18):
				var t: float = tier*0.18/rise
				if form=="xieshan" and t < XIESHAN_BAND-0.18/rise:
					continue
				var depth: float = deep*(1-t)-0.1 if form=="xieshan" else (deep-0.65)*(1-t)
				var x: float = wide/2-band-0.09 if form=="xieshan" else wide/2-0.35
				# A 歇山's 山花 is boarded (`gable`: its colour, the timber's by default), not plastered.
				var face: String = String(data.get("gable",timber)) if form=="xieshan" else String(data.get("wall","c8b999"))
				shapes.box(root,Vector3(end*x,height+tier*0.18,0),Vector3(0.18,0.18,maxf(0.2,depth)),face)
	# `roof_tiles`: "slate" (石板: rough stone slabs, moss in their laps) or "thatch" (茅草).
	var cover: String = String(data.get("roof_tiles","tiles"))
	if cover=="cloth":
		_cloth_roof(root,wide,deep,height,rise,form,data)
		return
	if cover in ["slate","thatch"]:
		_rough_roof(root,wide,deep,height,rise,form,curve,tint,data,cover=="thatch")
	else:
		# On narrow wings the step between courses can exceed a tile's thickness.
		# Extend each upper course downward, keeping the top, moss and ridge in place.
		var run := deep if form=="shed" else deep*0.5
		var step := maxf(spacing_x,spacing_z) if form in ["hip","xieshan"] else spacing_z
		var lap := maxf(0.0,step*rise/run+0.04-0.14)
		for z: int in rows:
			var pz: float = -deep/2+(z+0.5)*spacing_z
			for x: int in cols:
				var px: float = -wide/2+(x+0.5)*spacing_x
				var t: float = clampf(absf(pz)/(deep/2),0,1)
				var top: float = _roof_top(px,pz,wide,deep,rise,form)
				var lift: float = pow(t,5)*curve
				var sag: float = -0.10*sin((px/wide+0.5)*PI)*sin(t*PI)
				var tile_at := Vector3(px+rng.randf_range(-0.018,0.018),height+0.10+top+lift+sag+rng.randf_range(-0.018,0.018),pz+rng.randf_range(-0.018,0.018))
				var shade: int = clampi(roundi(noise.get_noise_2d((px+into.position.x)*27,(pz+into.position.z)*27)*3)+2,0,4)
				var tile_color: String = _tile_color(tint,shade,glaze,root,tile_at,data)
				var overlap := minf(lap,top)
				shapes.box(root,tile_at-Vector3.UP*(overlap*0.5),Vector3(spacing_x+0.038,0.14+overlap,spacing_z+0.038),tile_color)
				# A few displaced/repaired tiles, and weathering concentrated on shaded eaves.
				if (z<2 or z>rows-3) and rng.randf()<0.13:
					shapes.box(root,tile_at+Vector3(0,0.077,0),Vector3(0.21,0.015,0.17),["748363","7e8d69","8c9775"][x%3])
				elif rng.randf()<0.012:
					shapes.tilted_box(root,tile_at+Vector3(0.04,0.09,0.04),Vector3(0.22,0.07,0.3),tint.darkened(0.13).to_html(false),Vector3(0,0.15,0))
				if data.has("roof_weeds") and facade != null:
					facade.roof_tile(root,tile_at,data)
		if data.get("eave_tiles",false) and facade != null:
			facade.eave_tiles(root,wide,deep,height,curve,form,tint,glaze,Vector2(spacing_x,spacing_z),_roof_top.bind(wide,deep,rise,form))
		# Segmented ridge with raised ends, not one ruler-straight bar.
		if form!="shed":
			var ridge_length: float = _ridge_length(wide,deep,form)
			for cap: int in ceili(ridge_length/0.42):
				var x: float = -ridge_length/2+(cap+0.5)*0.42
				var up: float = pow(absf(x)/maxf(0.2,ridge_length/2),6)*curve
				shapes.box(root,Vector3(x,height+rise+0.24+up,0),Vector3(0.43,0.24,0.29),tint.darkened(0.10).to_html(false)+glaze)
			if data.get("ridge_tips",false) and not data.has("ridge_ends") and facade != null:
				facade.ridge_tips(root,ridge_length,height+rise+0.24+curve,tint,glaze)
			_ridge_ornaments(root,ridge_length,height+rise+0.36,curve,data)
			if data.has("ridge_beasts"):
				_hip_beasts(root,wide,deep,height,rise,curve,ridge_length,form,data["ridge_beasts"])
	for side: float in [-1.0,1.0]:
		var eave_y: float = height+curve
		if form=="shed" and side>0:
			eave_y += rise
		shapes.box(root,Vector3(0,eave_y-0.10,side*deep/2),Vector3(wide,0.19,0.16),timber)
		for bracket: int in 0 if cover=="thatch" else ceili(wide/1.25):
			shapes.box(root,Vector3(-wide/2+0.45+bracket*1.25,eave_y-0.24,side*(deep/2-0.13)),Vector3(0.14,0.23,0.45),timber)
		# Gilt beasts on the corners (`corner_beasts`, road1.c: 屋檐的四个角落雕就著四只栩栩如的金龙):
		# a dragon riding up each swept corner, its head reared out over the eave.
		if data.has("corner_beasts") and form!="shed":
			var gilt: String = String(data["corner_beasts"])
			for end: float in [-1.0,1.0]:
				var corner := Vector3(end*(wide/2-0.1),height+curve+0.16,side*(deep/2-0.1))
				shapes.tilted_box(root,corner+Vector3(-end*0.22,0.06,-side*0.1),Vector3(0.5,0.14,0.16),gilt,Vector3(0,-end*side*0.6,end*0.35))
				shapes.box(root,corner+Vector3(end*0.08,0.26,side*0.06),Vector3(0.18,0.2,0.2),gilt)
				shapes.box(root,corner+Vector3(end*0.16,0.38,side*0.12),Vector3(0.08,0.14,0.06),gilt)
				shapes.tilted_box(root,corner+Vector3(-end*0.46,0.2,-side*0.2),Vector3(0.24,0.06,0.08),gilt,Vector3(0,0,-end*0.8))
		# 风铎: a bronze bell hung under each corner of the eaves, stirring in the wind.
		if data.get("bells",false) and form!="shed":
			for end: float in [-1.0,1.0]:
				var bell: Node3D = _node(Vector3(end*wide/2,height+curve-0.05,side*deep/2),root,true)
				shapes.box(bell,Vector3(0,-0.15,0),Vector3(0.03,0.26,0.03),"4a3a2a")
				shapes.box(bell,Vector3(0,-0.36,0),Vector3(0.16,0.2,0.16),String(data.get("bell","b88a3a")))
				if ambience != null:
					ambience.sway(bell,end*1.7+side*0.9+parent.position.x,0.16)

## Across a run of 筒瓦, from one pan's bottom over the rounded cover to the next.
## x is a share of a run's width, y the height above the roof boards.
const PAN_SECTION: Array[Vector2] = [
	Vector2(0,0.058), Vector2(0.32,0.083), Vector2(0.395,0.139),
	Vector2(0.5,0.166), Vector2(0.605,0.139), Vector2(0.68,0.083), Vector2(1,0.058)
]

## The cross sections meet between runs even on the steeply lifted corners.
func _pan_edge(at: Vector3, width: float, curl: float) -> PackedVector3Array:
	var edge := PackedVector3Array()
	for p: Vector2 in PAN_SECTION:
		var across: float = p.x-0.5
		edge.append(at+Vector3(across*width, p.y+across*curl, 0))
	return edge

func _pan_face(s: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, upper: Color, lower: Color) -> void:
	s.set_normal((d-a).cross(b-a).normalized())
	s.set_color(upper)
	s.add_vertex(a)
	s.add_vertex(b)
	s.set_color(lower)
	s.add_vertex(c)
	s.add_vertex(c)
	s.add_vertex(d)
	s.set_color(upper)
	s.add_vertex(a)

## The weathered lower lip of each course stands proud of the next. The
## protected clay underneath stays dark even on the sunlit face of the roof.
func _pan_course(s: SurfaceTool, start: PackedVector3Array, end: PackedVector3Array, clay: Color, worn: Color, eave: bool) -> void:
	var bed: Color = worn.darkened(0.12).srgb_to_linear()
	var lip: Color = worn.lightened(0.065).srgb_to_linear()
	var crown: Color = clay.lightened(0.15).srgb_to_linear()
	var rim: Color = clay.lightened(0.24).srgb_to_linear()
	var underneath: Color = clay.darkened(0.37).srgb_to_linear()
	var overlap := Vector3.UP*0.038
	# On the last course the cut ends reach the timber beneath, including at the swept corners.
	var drop := Vector3.DOWN*0.25 if eave else Vector3.ZERO
	for j: int in PAN_SECTION.size()-1:
		var cap: bool = j==2 or j==3
		var left: Vector3 = end[j]+overlap
		var right: Vector3 = end[j+1]+overlap
		_pan_face(s,start[j],start[j+1],right,left,crown if cap else bed,rim if cap else lip)
		_pan_face(s,left,right,end[j+1]+drop,end[j]+drop,underneath,underneath)

## Each slope is laid ridge to eave, reversing both local axes on the back
## for the same face winding. All the tiles share one revealable surface.
func _swept_roof(root: Node3D, wide: float, deep: float, h: float, rise: float, lift: float, tint: Color, glaze: String, data: Dictionary) -> void:
	var cols: int = ceili(wide/0.38)
	var width: float = wide/cols
	var rows: int = maxi(3,ceili(deep/1.06))
	var timber: String = String(data.get("timber","64311f"))
	var cap: String = tint.lightened(0.15).to_html(false)+glaze
	var rim: String = tint.darkened(0.28).to_html(false)+glaze
	var over: float = float(data.get("overhang",0.7))
	var tiles := SurfaceTool.new()
	tiles.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [-1.0,1.0]:
		for i: int in cols:
			var x: float = side*(-wide/2+(i+0.5)*width)
			var left: float = lift*pow(absf((x*2-side*width)/wide),5)
			var right: float = lift*pow(absf((x*2+side*width)/wide),5)
			var curl: float = (left+right)*0.5
			var start := Vector3(x,h+rise+0.11,0)
			var edge: PackedVector3Array = _pan_edge(start,side*width,0.0)
			for k: int in rows:
				var t: float = float(k+1)/rows
				var y: float = h+0.11+rise*pow(1.0-t,1.46)+curl*t*t
				var end := Vector3(x,y,side*deep*t/2)
				var mid: Vector3 = (start+end)/2
				var lower: PackedVector3Array = _pan_edge(end,side*width,(right-left)*t*t)
				var shade: int = Shapes.place_seed(i,k,int(side),cols)%4
				var clay: Color = tint.lightened(shade*0.019)
				var worn: Color = shapes.color(_tile_color(tint,shade,glaze,root,mid,data))
				_pan_course(tiles,edge,lower,clay,worn,k==rows-1)
				edge = lower
				if i==0 or i==cols-1:
					var length: float = start.distance_to(end)+0.04
					var pitch := Vector3(atan((start.y-y)/(end.z-start.z)),0,0)
					shapes.tilted_box(root,mid+Vector3.UP*0.135,Vector3(0.36,0.29,length),rim,pitch)
					shapes.tilted_box(root,mid+Vector3.UP*0.295,Vector3(0.20,0.07,length),cap,pitch)
				if data.has("roof_weeds") and facade != null:
					facade.roof_tile(root,mid+Vector3.RIGHT*width*0.39,data)
				start = end
			# Old exposed timber, faded paint and a row of darker rafter ends.
			var seed: int = Shapes.place_seed(i,cols,int(side))
			var wood: String = shapes.color(timber).lightened(0.017*(seed%5)).to_html(false)
			var seat: float = -0.17-absf(right-left)*0.5
			shapes.box(root,start+Vector3(0,seat,-0.20*side),Vector3(width+0.018,0.38,0.38),wood)
			shapes.box(root,start+Vector3(0,-0.23,0.012*side),Vector3(width+0.01,0.042,0.038),"b27b47" if seed%7!=0 else "805439")
			shapes.box(root,start+Vector3(0,-0.34,-0.16*side),Vector3(0.14,0.14,0.44),timber)
			if data.get("eave_tiles",false):
				shapes.box(root,start+Vector3(0,0,0.04*side),Vector3(width,0.18,0.17),rim)
				shapes.tilted_box(root,start+Vector3(0,0.055,0.108*side),Vector3(0.19,0.19,0.065),cap,Vector3(0,0,PI/4))
				shapes.box(root,start+Vector3(0,0.055,0.15*side),Vector3(0.092,0.092,0.035),rim)
		# Fill the gable right up to the bowed roof and fit its ridge to the wall.
		var gable_x: float = side*(wide-over)/2
		var reach: float = (deep-over)/2
		var boards: int = ceili(reach/0.17)
		for i: int in range(-boards,boards):
			var z: float = (i+0.5)*reach/boards
			var t: float = absf(z)*2/deep
			var top: float = 0.11+rise*pow(1.0-t,1.46)+lift*pow(absf(gable_x*2/wide),5)*t*t
			shapes.box(root,Vector3(gable_x,h+top/2,z),Vector3(0.159,top,reach/boards+0.007),String(data.get("gable",timber)))
		for i: int in cols:
			var x: float = -wide/2+(i+0.5)*width
			# At the wall the eaves have not yet risen to their full height.
			var inner: float = maxf(0.0,absf(x)*2-width)/wide
			var rafter: float = 0.1+lift*pow(inner,5)*pow(reach*2/deep,2)+rise*pow(over/deep,1.46)
			shapes.box(root,Vector3(x,h+rafter/2,side*reach),Vector3(width+0.005,rafter,0.25),timber)
	var skin := MeshInstance3D.new()
	skin.name = "PanTiles"
	tiles.index()
	skin.mesh = tiles.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	skin.material_override = mat
	root.add_child(skin)
	shapes.box(root,Vector3(0,h+rise+0.23,0),Vector3(wide+0.19,0.29,0.34),rim)
	shapes.box(root,Vector3(0,h+rise+0.37,0),Vector3(wide+0.27,0.086,0.42),cap)
	for i: int in cols:
		var x: float = -wide/2+(i+0.5)*width
		var ridge: Color = tint.lightened(0.17+0.023*(Shapes.place_seed(i,cols)%5))
		shapes.box(root,Vector3(x,h+rise+0.446,0),Vector3(width-0.023,0.084,0.28),ridge.to_html(false)+glaze)
	if data.get("ridge_tips",false) and facade != null:
		facade.ridge_tips(root,wide,h+rise+0.39,tint,glaze)

## How far in from the eaves, as a share of the roof's half depth, a 歇山 roof's hip runs
## before the gable stands up out of it.
const XIESHAN_BAND: float = 0.42

## The height of a roof's surface over a point (gable, hip, shed or 歇山), as the tiles follow it.
func _roof_top(px: float, pz: float, wide: float, deep: float, rise: float, form: String) -> float:
	var t: float = clampf(absf(pz)/(deep/2),0,1)
	if form=="hip":
		return minf(rise,minf(deep/2-absf(pz),wide/2-absf(px))/(deep/2)*rise)
	if form=="shed":
		return (pz/deep+0.5)*rise
	if form=="xieshan":
		# 歇山: a hip all round the eaves, a gable (its 山花 set in from the ends) above it.
		var inset: float = minf(deep/2-absf(pz),wide/2-absf(px))/(deep/2)
		return inset*rise if inset < XIESHAN_BAND else (1-t)*rise
	return (1-t)*rise

## The length of the ridge along the top of a roof of `form`.
func _ridge_length(wide: float, deep: float, form: String) -> float:
	if form=="gable":
		return wide
	if form=="xieshan":
		return maxf(0.4,wide-XIESHAN_BAND*deep)
	return maxf(0.4,wide-deep+0.5)

## A tile's colour: the roof's tint in its noise shade, or, for the share `worn` of the tiles,
## one of the `worn_colors` (old tiles bleached pale, tiles gone green with moss), in patches
## (the shaded side of a roof mosses first) and the same tiles every build, by where each lies.
func _tile_color(tint: Color, shade: int, glaze: String, root: Node3D, at: Vector3, data: Dictionary) -> String:
	var worn: float = float(data.get("worn",0.0))
	if worn > 0.0:
		var spot: Vector3 = root.global_transform*at
		var h: int = Shapes.place_seed(roundi(spot.x*8),roundi(spot.y*8),roundi(spot.z*8),7)
		var patch: float = noise.get_noise_2d(spot.x*9+400,spot.z*9)
		if float(h%997)/997.0 < worn*clampf(1.0+patch*1.6,0.2,1.8):
			var colors: Array = data.get("worn_colors",["8e9088","7a8a6a"])
			return String(colors[(h/1000)%colors.size()])+glaze
	return tint.lightened(shade*0.025).to_html(false)+glaze

## 鸱吻 at the ridge ends, and a file of 脊兽 along the cap between them.
func _ridge_ornaments(root: Node3D, ridge_length: float, top: float, curve: float, data: Dictionary, ridge_z: float = 0.0) -> void:
	# Cast in two steps around a real square hole. Both faces are visible
	# when the player reverses the view, including the backs of the scrolls.
	if data.has("ridge_medallion"):
		var brass := String(data["ridge_medallion"])
		var ledge := Vector3(0,top,ridge_z)
		shapes.box(root,ledge+Vector3.UP*0.06,Vector3(2.27,0.13,0.38),"38433d")
		var coin := ledge+Vector3.UP*0.65
		for side: float in [-1.0,1.0]:
			shapes.box(root,coin+Vector3(side*0.31,0,0),Vector3(0.33,0.79,0.209),brass)
			shapes.box(root,coin+Vector3(0,side*0.323,0),Vector3(0.31,0.36,0.209),brass)
			shapes.box(root,coin+Vector3(0,side*0.46,0),Vector3(0.57,0.113,0.22),brass)
			shapes.box(root,coin+Vector3(side*0.485,0,0),Vector3(0.123,0.54,0.22),brass)
			for face: float in [-1.0,1.0]:
				shapes.box(root,coin+Vector3(side*0.195,0,face*0.114),Vector3(0.055,0.44,0.031),"72472a")
				shapes.box(root,coin+Vector3(0,side*0.191,face*0.114),Vector3(0.35,0.061,0.031),"72472a")
			for step: int in 4:
				var rise := 0.1+0.08*absf(1.75-step)
				shapes.box(root,ledge+Vector3(side*(0.49+0.15*step),0.13+rise*0.5,0),Vector3(0.17,rise,0.18),brass)
	if data.has("ridge_ends"):
		var clay := String(data["ridge_ends"])
		for end: float in [-1.0,1.0]:
			var end_at := Vector3(end*ridge_length/2,top+curve-0.12,ridge_z)
			shapes.box(root,end_at+Vector3(0,0.3,0),Vector3(0.3,0.6,0.32),clay)
			shapes.box(root,end_at+Vector3(-end*0.16,0.68,0),Vector3(0.24,0.26,0.26),clay)
			shapes.box(root,end_at+Vector3(-end*0.3,0.86,0),Vector3(0.12,0.2,0.14),clay)
	if not data.has("ridge_beasts"):
		return
	var info := _beast_spec(data["ridge_beasts"])
	var count: int = int(info.get("count",3))
	var color: String = String(info.get("color","3e3f3a"))
	for end: float in [-1.0,1.0]:
		for i: int in count:
			var x: float = end*(ridge_length/2-0.6-i*0.38)
			if absf(x) < 0.3:
				break
			_beast(root,Vector3(x,top+pow(absf(x)/maxf(0.2,ridge_length/2),6)*curve,ridge_z),color,end*PI/2)

func _beast_spec(spec: Variant) -> Dictionary:
	return spec if spec is Dictionary else {"count":int(spec)}

func _hip_beasts(root: Node3D, wide: float, deep: float, height: float, rise: float, curve: float, ridge_length: float, form: String, spec: Variant) -> void:
	var info := _beast_spec(spec)
	var count := int(info.get("count",3))
	var color := String(info.get("color","3e3f3a"))
	if form in ["hip","xieshan"]:
		# Down the four hips, from under the ridge's ends (a 歇山's 山花 feet) to the swept corners.
		var band: float = XIESHAN_BAND*deep/2 if form=="xieshan" else 0.0
		for end: float in [-1.0,1.0]:
			for side: float in [-1.0,1.0]:
				var from := Vector3(end*(wide/2-band-0.2),height+(XIESHAN_BAND*rise if form=="xieshan" else rise)+0.12,side*(deep/2-band-0.2)) if form=="xieshan" else Vector3(end*ridge_length/2,height+rise+0.14,0)
				var to := Vector3(end*(wide/2-0.4),height+curve+0.22,side*(deep/2-0.4))
				var down: int = maxi(1,count-1)
				for i: int in down:
					var t: float = (i+1.0)/(down+1.0)
					_beast(root,from.lerp(to,t),color,atan2(to.x-from.x,to.z-from.z))

## One beast: a crouched body and a reared head, facing `yaw`.
func _beast(root: Node3D, at: Vector3, color: String, yaw: float) -> void:
	shapes.tilted_box(root,at+Vector3(0,0.08,0),Vector3(0.16,0.16,0.26),color,Vector3(0,yaw,0))
	shapes.tilted_box(root,at+Vector3(sin(yaw)*0.12,0.24,cos(yaw)*0.12),Vector3(0.12,0.14,0.12),color,Vector3(0,yaw,0))

## A tent's roof (camp1–8.c: 营帐; `roof_tiles`: "cloth"): cloth panels pulled over the ridge
## pole, sagging between their seams, patched (`bands` the cloth's shades, `patch`), a rope
## along the ridge, the ends' poles standing up through it, the eaves lashed.
func _cloth_roof(root: Node3D, wide: float, deep: float, height: float, rise: float, form: String, data: Dictionary) -> void:
	var cloth: Array = data.get("bands",["8a7a5c","948466","7e6e52"])
	var cols: int = maxi(1,ceili(wide/0.5))
	var rows: int = maxi(1,ceili(deep/0.5))
	for z: int in rows:
		var pz: float = -deep/2+(z+0.5)*deep/rows
		for x: int in cols:
			var px: float = -wide/2+(x+0.5)*wide/cols
			var top: float = _roof_top(px,pz,wide,deep,rise,form)
			var sag: float = -0.08*absf(sin(px*2.1)*sin(pz*2.7))
			var tone: String = String(cloth[(x/3+z/2)%cloth.size()])
			if noise.get_noise_2d(px*13+root.position.x,pz*13+root.position.z) > 0.42:
				tone = String(data.get("patch","6e5e46"))
			shapes.box(root,Vector3(px,height+0.08+top+sag,pz),Vector3(wide/cols+0.02,0.1,deep/rows+0.02),tone)
	var seams: int = maxi(1,floori(wide/1.2))
	for seam: int in seams:
		var px: float = -wide/2+(seam+0.5)*wide/seams
		for z: int in rows:
			var pz: float = -deep/2+(z+0.5)*deep/rows
			shapes.box(root,Vector3(px,height+0.14+_roof_top(px,pz,wide,deep,rise,form),pz),Vector3(0.03,0.02,deep/rows+0.02),"5a4a3a")
	var ridge_length: float = _ridge_length(wide,deep,form)
	shapes.box(root,Vector3(0,height+rise+0.16,0),Vector3(ridge_length+0.2,0.08,0.08),"a08e62")
	for end: float in [-1.0,1.0]:
		shapes.box(root,Vector3(end*ridge_length/2,height+rise+0.2,0),Vector3(0.14,0.5,0.14),String(data.get("timber","6a5038")))
	for side: float in [-1.0,1.0]:
		shapes.box(root,Vector3(0,height+0.02,side*deep/2),Vector3(wide,0.06,0.08),"a08e62")

## A roof of rough stuff instead of fired tiles. Slate: courses of split stone slabs, each its own
## width, shade and tilt, laps staggered, moss (`moss`: colour, `mossy`: share) in the shaded laps,
## a slab slipped here and there, a few stones laid on to hold the rest. Thatch: thick bundles of
## straw in ragged courses (`straw` colours), darker where it has rotted, grass in it, a roll
## along the ridge and poles tied over it. `holes`: the share of the roof fallen in (屋顶隐约还可以
## 看到一些破洞), the rafters showing through.
func _rough_roof(root: Node3D, wide: float, deep: float, height: float, rise: float, form: String, curve: float, tint: Color, data: Dictionary, thatch: bool) -> void:
	var colors: Array = data.get("straw" if thatch else "slates",[])
	var moss: String = String(data.get("moss","5f7444"))
	var mossy: float = float(data.get("mossy",0.18))
	var course: float = 0.34 if thatch else 0.42
	var rows: int = ceili(deep/course)
	var offset := Vector2(rng.randf()*400.0,rng.randf()*400.0)
	var holes: float = float(data.get("holes",0.0))
	var timber: String = String(data.get("timber","79533d"))
	for z: int in rows:
		var pz: float = -deep/2+(z+0.5)*deep/rows
		var x: float = -wide/2-rng.randf_range(0.0,0.3)
		while x < wide/2:
			var piece: float = rng.randf_range(0.3,0.5) if thatch else rng.randf_range(0.42,0.82)
			var px: float = clampf(x+piece/2,-wide/2+0.05,wide/2-0.05)
			var span: float = minf(piece,wide/2-x)
			x += piece
			if span < 0.12:
				continue
			var top: float = _roof_top(px,pz,wide,deep,rise,form)
			if top < 0.0:
				continue
			var t: float = clampf(absf(pz)/(deep/2),0,1)
			var at := Vector3(px,height+0.12+top+pow(t,5)*curve*0.4,pz)
			var shade: float = noise.get_noise_2d(px*21+offset.x,pz*21+offset.y)
			var hex: String = String(colors[posmod(roundi((shade+0.5)*colors.size()*1.7)+z,colors.size())]) if not colors.is_empty() else tint.lightened((shade+0.5)*0.12).to_html(false)
			var tilt := Vector3(rng.randf_range(-0.06,0.06),rng.randf_range(-0.05,0.05),rng.randf_range(-0.05,0.05))
			if holes > 0.0 and z > 0 and z < rows-1 and noise.get_noise_2d(px*9+offset.y,pz*9+offset.x) > 0.62-holes:
				# A hole: a rafter across it, the dark of the room below.
				shapes.box(root,at-Vector3(0,0.14,0),Vector3(span,0.04,course),"1c1916")
				shapes.box(root,at-Vector3(0,0.06,0),Vector3(0.08,0.08,course+0.1),timber)
				continue
			if thatch:
				shapes.tilted_box(root,at+Vector3(0,0.06,0),Vector3(span+0.04,0.24,course+0.12),Color(hex).darkened(0.25 if shade < -0.3 else 0.0).to_html(false),tilt)
				if rng.randf() < 0.12:
					shapes.box(root,at+Vector3(rng.randf_range(-0.1,0.1),0.22,0),Vector3(0.12,0.12,0.1),moss)
				# The eaves' straw hangs ragged.
				if z==0 or z==rows-1:
					shapes.box(root,at+Vector3(0,-0.08,signf(pz)*(course/2+0.06)),Vector3(span*rng.randf_range(0.6,1.0),0.16,0.1),hex)
				continue
			if rng.randf() < 0.025:
				# A slipped slab: the dark lap under it shows, the slab askew below.
				shapes.box(root,at-Vector3(0,0.03,0),Vector3(span,0.05,course),Color(hex).darkened(0.45).to_html(false))
				shapes.tilted_box(root,at+Vector3(0.08,0.02,signf(pz)*0.12),Vector3(span*0.8,0.08,course*0.8),hex,tilt*3.0)
				continue
			shapes.tilted_box(root,at,Vector3(span+0.03,0.1,course+0.1),hex,tilt)
			if shade > 0.42-mossy or rng.randf() < mossy*0.3:
				shapes.box(root,at+Vector3(rng.randf_range(-span/4,span/4),0.055,-signf(pz)*course*0.25),Vector3(span*rng.randf_range(0.35,0.7),0.03,course*0.45),moss)
			if rng.randf() < 0.012:
				shapes.shard(root,at+Vector3(0,0.15,0),Vector3(0.24,0.18,0.22),"77786c",z,px)
	if form=="shed":
		return
	var ridge_length: float = wide if form=="gable" else maxf(0.4,wide-deep+0.5)
	if thatch:
		shapes.box(root,Vector3(0,height+rise+0.28,0),Vector3(ridge_length+0.1,0.34,0.62),String(colors[0]) if not colors.is_empty() else "a88f5c")
		for pole: float in [-0.32,0.32]:
			shapes.box(root,Vector3(0,height+rise+0.18-absf(pole)*0.35,pole),Vector3(ridge_length+0.3,0.06,0.06),"6e5a3e")
		return
	# Saddle stones along the ridge, each laid over the one before.
	var stone: float = -ridge_length/2
	while stone < ridge_length/2:
		var long: float = rng.randf_range(0.38,0.6)
		shapes.tilted_box(root,Vector3(stone+long/2,height+rise+0.2,0),Vector3(long,0.14,0.46),tint.darkened(rng.randf_range(0.05,0.16)).to_html(false),Vector3(0,rng.randf_range(-0.08,0.08),rng.randf_range(-0.04,0.04)))
		stone += long

## A flat roof walked on (a hall's 露台 over the floor below): stone slabs, a balustrade round
## its edge (`rail` colours: post, rail), stones set out on it (`rocks`: a count).
func _terrace(root: Node3D, wide: float, deep: float, height: float, data: Dictionary) -> void:
	var slab: String = String(data.get("terrace","d9d6cc"))
	var rail: Array = data.get("rail",["d9d6cc","e8e5dc"])
	shapes.box(root,Vector3(0,height+0.1,0),Vector3(wide,0.2,deep),slab)
	shapes.box(root,Vector3(0,height+0.21,0),Vector3(wide-0.3,0.02,deep-0.3),Color(slab).darkened(0.06).to_html(false))
	if data.has("roof_stock"):
		Market.new().terrace(shapes,root,wide,deep,height+0.22,data)
	else:
		for side: int in 4:
			var along_x: bool = side<2
			var length: float = wide if along_x else deep
			var fixed: float = (deep if along_x else wide)/2*(1 if side%2 else -1)
			var posts: int = ceili(length/0.5)
			for post: int in posts+1:
				var along: float = -length/2+post*length/posts
				var at := Vector3(along,height+0.6,fixed) if along_x else Vector3(fixed,height+0.6,along)
				shapes.box(root,at,Vector3(0.12,0.8,0.12),String(rail[0]))
			shapes.box(root,(Vector3(0,height+1.0,fixed) if along_x else Vector3(fixed,height+1.0,0)),Vector3(length,0.08,0.12) if along_x else Vector3(0.12,0.08,length),String(rail[1]))
			shapes.box(root,(Vector3(0,height+0.5,fixed) if along_x else Vector3(fixed,height+0.5,0)),Vector3(length,0.3,0.05) if along_x else Vector3(0.05,0.3,length),String(rail[0]))
	var stones: Array = data.get("rock_colors",["7a877d","8b978c","6a766d"])
	var rocks: int = int(data.get("rocks",0))
	for i: int in rocks:
		var a: float = PI*(0.1+0.8*float(i)/maxf(1,rocks-1))
		var at := Vector3(cos(a)*wide*0.36,height+0.2,sin(a)*deep*0.32)
		if data.get("stepped_tiles",false):
			_standing_stone(root,at,i,stones)
			continue
		for course: int in 3:
			shapes.shard(root,at+Vector3(sin(i+course)*0.08,0.3+course*0.4,0),Vector3(0.5-course*0.08,0.5,0.4),String(stones[(i+course)%stones.size()]),i*3+course)

## A high row of screens over a flat terrace or the lower roof,
## with a narrow gold-leaf cloud collar under each bracket.
func _clerestory(into: Node3D, w: float, d: float, h: float, data: Dictionary) -> void:
	var wood := String(data.get("timber","854035"))
	var blue := String(data.get("gable","276468"))
	var gold := String(data.get("bell","b69855"))
	var shadow := shapes.color(blue).darkened(0.54).to_html(false)
	for out: Vector3 in [Vector3.LEFT,Vector3.RIGHT,Vector3.BACK,Vector3.FORWARD]:
		var along := Vector3(out.z,0,-out.x)
		var a := along.abs()
		var b := out.abs()
		var width := w if out.z!=0 else d
		var depth := d if out.z!=0 else w
		var count := maxi(1,roundi(width/2.0))
		var pitch := (width-0.18)/count
		var middle := out*(depth*0.5+0.28)+Vector3.UP*(h-1.42)
		shapes.box(into,middle,a*width+b*0.28+Vector3.UP*1.46,shadow)
		for sign_y: float in [-1.0,1.0]:
			var end := middle+Vector3.UP*0.71*sign_y
			shapes.box(into,end,a*(width+0.91)+b*0.48+Vector3.UP*0.205,wood)
			shapes.box(into,end+out*0.239,a*(width+0.92)+b*0.056+Vector3.UP*0.061,gold)
		for i: int in count+1:
			var post := middle+along*(i-count*0.5)*pitch
			shapes.box(into,post+Vector3.UP*0.22,a*0.18+b*0.41+Vector3.UP*2.32,wood)
			for j: int in 3:
				var joint := post+out*(0.098+0.145*j)+Vector3.UP*(0.88+j*0.195)
				shapes.box(into,joint,a*(0.36+j*0.28)+b*0.43+Vector3.UP*0.204,blue if j!=1 else wood)
				shapes.box(into,joint+out*0.22,Vector3(0.136,0.091,0.136),gold)
			if i==count:
				break
			for k: int in 3:
				var pane := post+along*pitch*(k+0.5)/3.0
				shapes.window(into,pane+out*0.154,a*(pitch*0.31-0.092)+b*0.044+Vector3.UP*1.05)
				shapes.box(into,pane+out*0.18,a*0.056+b*0.059+Vector3.UP*1.10,wood)
				for sign_y: float in [-1.0,1.0]:
					var bar := pane+out*0.19+Vector3.UP*sign_y*0.32
					shapes.box(into,bar,a*pitch*0.314+b*0.059+Vector3.UP*0.061,wood)


## Different profiles can be read even when the two end stones
## overlap the rail in a diagonal view. The spurs grow out of the trunk.
func _standing_stone(root: Node3D, at: Vector3, i: int, stones: Array) -> void:
	var mark := Shapes.place_seed(i,17)
	var hue := shapes.color(stones[i%stones.size()])
	var edge := hue.lightened(0.22).to_html(false)
	var below := hue.darkened(0.28).to_html(false)
	shapes.box(root,at+Vector3.UP*0.064,Vector3(0.89,0.18,0.68),below)
	shapes.box(root,at+Vector3.UP*0.156,Vector3(0.82,0.094,0.61),edge)
	var courses := 6+(mark%4)
	var side := 1 if i%2 else -1
	for j: int in courses:
		var along := float(j)/(courses-1)
		var trunk := at+Vector3(side*0.143*sin(3.9*along+i),0.27+0.16*j,0.048*sin(i+j*0.66))
		var width := 0.44-0.13*along+0.074*sin(i+2.1*j)
		shapes.box(root,trunk,Vector3(width,0.19,0.38-along*0.18),hue.darkened(0.12*(1.0-along)).to_html(false))
		shapes.box(root,trunk+Vector3(0.09*side,0.019,0.18-along*0.09),Vector3(0.083,0.13,0.086),edge)
		if j<2 or j in [courses-3,courses-4]:
			var spur := trunk+Vector3(0.22*side,0.062,-0.03)
			shapes.box(root,spur,Vector3(0.24,0.27,0.255),stones[(i+1)%stones.size()])
			shapes.box(root,spur+Vector3(0.11*side,0.16,0),Vector3(0.122,0.135,0.124),edge)


## A pent roof of tiles all round the walls at `at` units up, a short wall-hung eave.
func _skirt(body: Node3D, w: float, d: float, at: float, data: Dictionary) -> void:
	var roof_color: String = String(data.get("roof","50626a"))
	var tint := Color(roof_color.get_slice(":",0))
	var glaze: String = "" if not roof_color.contains(":") else ":"+roof_color.get_slice(":",1)
	var timber: String = data.get("timber","79533d")
	var depth: float = float(data.get("skirt_depth",0.85))
	if data.get("stepped_tiles",false) and data.get("roof_tiles","") in ["court_pan","kingfisher_pan"]:
		SteppedRoof.new(shapes,body,facade,data).build(Vector2(w,d)+Vector2.ONE*depth*2,at,ambience,true)
		return
	if data.get("stepped_tiles",false) and glaze==":gloss":
		glaze = Shapes.GLAZED_CLAY
	if data.get("roof_tiles","")=="swept_slate":
		Slate.new(shapes,body,data).build(Vector2(w,d)+Vector2.ONE*depth*2,at,ambience,true)
		return
	for side: int in 4:
		var along_x: bool = side<2
		var length: float = (w if along_x else d)+depth*2.0
		var fixed: float = (d if along_x else w)/2*(1 if side%2 else -1)
		var out := Vector3(0,0,signf(fixed)) if along_x else Vector3(signf(fixed),0,0)
		var face: Node3D = _node(out*absf(fixed),body)
		face.rotation.y = atan2(out.x,out.z)
		shapes.box(face,Vector3(0,at-0.08,0.06),Vector3(length,0.16,0.14),timber)
		for row: int in 3:
			var z: float = 0.15+row*depth/3.0
			var y: float = at+0.32-row*0.16
			for col: int in ceili(length/0.37):
				var x: float = -length/2+0.185+col*0.37
				# A corner's tiles stop at the neighbouring face: no overlap at the hips.
				if absf(x) > length/2-depth+z-0.2:
					continue
				var shade: int = clampi(roundi(noise.get_noise_2d((x+body.position.x+out.x*9)*27,(z+body.position.z)*27)*3)+2,0,4)
				shapes.box(face,Vector3(x,y,z),Vector3(0.38,0.12,depth/3.0+0.04),_tile_color(tint,shade,glaze,face,Vector3(x,y,z),data))
		shapes.box(face,Vector3(0,at-0.06,depth+0.04),Vector3(length,0.1,0.1),timber)
		if depth > 1.0:
			# A deep eave's corner (a palace hall's 重檐): the rows of the two faces stop short of each
			# other there — the hip's ridge runs down over the gap to a last tile on the corner.
			for step: int in 4:
				var out_by: float = 0.1+step*(depth-0.1)/3.0
				shapes.box(face,Vector3(length/2-depth+out_by,at+0.42-step*0.14,out_by),Vector3(0.3,0.16,0.3),_tile_color(tint,1,glaze,face,Vector3(out_by,at,out_by),data))
			shapes.box(face,Vector3(length/2-0.24,at-0.02,depth-0.2),Vector3(0.52,0.12,0.52),_tile_color(tint,2,glaze,face,Vector3(length/2,at,depth),data))

## 圆形拱门: the wall's gap closed again above and round a circle (`arch_rim` its stone ring),
## the circle's lower part open to walk through.
func _arch(body: Node3D, door: Vector3, w: float, d: float, data: Dictionary) -> void:
	var frame := door_frame(door,w,d)
	var front := _node(frame.origin,body)
	front.basis = frame.basis
	var plaster := Color(String(data.get("wall","c8b999")))
	var height: float = data.get("enclosure_height",data.get("height",3.4))
	var rim: String = String(data.get("arch_rim","cfcabd"))
	var r: float = 1.05
	var centre := Vector2(0,1.25)
	for y: int in ceili(height/0.25):
		for x: int in 9:
			var at := Vector2(-1.0+x*0.25,0.125+y*0.25)
			var gap: float = at.distance_to(centre)
			if gap < r+0.12 or absf(at.x) < 0.8 and at.y < centre.y:
				continue
			shapes.box(front,Vector3(at.x,at.y,0),Vector3(0.26,0.26,0.24),plaster.darkened(0.02*((x+y)%3)).to_html(false))
	for i: int in 26:
		var a: float = i*TAU/26.0
		var at: Vector2 = centre+Vector2(cos(a),sin(a))*(r+0.02)
		if at.y < centre.y and absf(at.x) < 0.95:
			continue
		shapes.box(front,Vector3(at.x,at.y,0),Vector3(0.24,0.24,0.32),rim)
	shapes.box(front,Vector3(0,0.03,0),Vector3(1.8,0.06,0.5),String(data.get("step","b7b091")))

## Mineral paint on a broad gate beam. Face the horses toward the doors;
## alternate them with the outstretched wings of a steppe eagle.
func _painted_beam(body: Node3D, w: float, d: float, data: Dictionary) -> void:
	const HORSE := ["         ##  ","        #### ","       ### ##"," #  ######   ","  #######    "," ## ####     ","   ##  ##    ","  #  #   #   "]
	const EAGLE := ["#           #","###       ###"," #### # #### ","  #########  ","   #######   ","     ###     ","     # #     ","    ## ##    "]
	const SCROLL := ["   ###      ","  #   ##    "," #  #  #    "," #   #  #   ","  ###   #   ","         #  ","         ## ","##      ####"]
	var ornate: bool = data["frieze"]=="steppe"
	var count := maxi(2,roundi(w/3.0)*2)
	var pitch := w/count
	var h := float(data["height"])-0.57
	var paint := Shapes.spot_rng(body.position,52)
	for side: float in [-1.0,1.0]:
		var z := side*(d*0.5+0.29)
		var base := Vector3(0,h,z)
		shapes.box(body,base,Vector3(w+0.27,0.76,0.29),"5b271c")
		for signum: float in [-1.0,1.0]:
			shapes.box(body,base+Vector3(0,0.355*signum,side*0.082),Vector3(w+0.24,0.082,0.28),"b24224")
			shapes.box(body,base+Vector3(0,0.307*signum,side*0.173),Vector3(w+0.21,0.043,0.098),"dda04c")
		for i: int in count:
			var u := (i+0.5)*pitch-w*0.5
			var at := base+Vector3(u,0,side*0.15)
			var motif: Array = SCROLL
			if ornate:
				motif = HORSE if mini(i,count-1-i)%2==0 else EAGLE
			shapes.box(body,at,Vector3(pitch-0.05,0.55,0.09),Shapes.tinted("185457" if ornate else "245473",paint))
			for row: int in motif.size():
				var marks: String = motif[row]
				for col: int in marks.length():
					if marks[col]==" ":
						continue
					var x := (col+0.5-marks.length()*0.5)*0.078
					var ink := "edb558" if ornate else "7fccc1"
					var dab := at+Vector3(x if u<0 else -x,(3.5-row)*0.062,side*0.053)
					shapes.box(body,dab,Vector3(0.078,0.062,0.036),Shapes.tinted(ink,paint,0.09))
			if i>0:
				var bracket := at-Vector3.RIGHT*pitch*0.5
				shapes.box(body,bracket,Vector3(0.16,0.81,0.24),"923020")
				for j: int in 3:
					shapes.box(body,bracket+Vector3(0,0.11+0.106*j,side*(0.12+0.078*j)),Vector3(0.24+0.12*j,0.11,0.22),["2b5555","d48d35","a33d22"][j])


func _entrance(body: Node3D, door: Vector3, w: float, d: float, data: Dictionary) -> void:
	# The portal marks the standing spot out on the street. Only the porch
	# spans that spot. The jambs and wares stay back against the nearest wall.
	var frame := door_frame(door,w,d)
	var front := _node(frame.origin,body)
	front.basis = frame.basis
	var timber: String = data.get("timber","79533d")
	var posts: String = data.get("posts",timber)
	var porch: String = data.get("porch","tiled")
	var reach := maxf(0.0,(door-frame.origin).dot(frame.basis.z)) if porch!="none" else 0.0
	var canopy := _node(Vector3.BACK*reach,front) if reach>0.0 else front
	# `doorway_width` (units): the opening as wide as the 2D gate's (a 山门's 128 px).
	var half: float = doorway_width(data)/2.0
	for x: float in [-half+0.02,half-0.02]:
		shapes.box(front,Vector3(x,1.3,0),Vector3(0.2,2.6,0.27),posts)
		if reach>0.0:
			shapes.box(front,Vector3(x,2.68,reach*0.5),Vector3(0.16,0.21,reach+0.3),timber)
			shapes.tilted_box(front,Vector3(x,2.44,reach*0.26),Vector3(0.13,0.13,Vector2(reach*0.52,0.39).length()),timber,Vector3(-atan2(0.39,reach*0.52),0,0))
		if data.get("lanterns",true):
			shapes.lantern(canopy,Vector3(x*1.23,2.15,0.25),false,String(data.get("lantern","ffb858")))
	shapes.box(front,Vector3(0,2.68,0),Vector3(half*2.0+0.25,0.25,0.38),timber)
	shapes.box(front,Vector3(0,0.025,0),Vector3(half*2.0-0.1,0.07,1.0),String(data.get("step","b7b091")))
	if data.has("gate"):
		_gate_leaves(front,data)
	if data.has("signboard"):
		var board: Variant = data["signboard"]
		var mount := canopy if board is Dictionary and board.get("mount","")=="porch" else front
		if data.get("roof_tiles","")=="court_pan":
			mount = _node(Vector3(0,0,0.60),front)
		elif data.get("roof_tiles","")=="sun_pan":
			# Project the tablet beyond the second eave's shadow on two corbels.
			mount = _node(Vector3(0,0,0.55),front)
			for side: float in [-1.0,1.0]:
				var arm := Vector3(side*half*0.6,2.78,0.31)
				shapes.box(front,arm,Vector3(0.17,0.17,0.98),timber)
				shapes.box(front,arm+Vector3(0,0.34,0.36),Vector3(0.15,0.62,0.19),posts)
				shapes.box(front,arm+Vector3(0,0,0.5),Vector3(0.13,0.13,0.055),data.get("bell","c79248"))
		_signboard(mount,board,porch)
	if data.has("hanging_flag"):
		_hanging_flag(canopy,data["hanging_flag"])
	if data.get("doorway","")=="shut":
		# A door nobody goes through stays shut: planks, a bar across.
		shapes.box(front,Vector3(0,1.15,-0.05),Vector3(1.9,2.3,0.14),String(data.get("leaf","6b5038")))
		for plank: int in 5:
			shapes.box(front,Vector3(-0.76+plank*0.38,1.15,0.03),Vector3(0.05,2.2,0.04),"4f3c2c")
		shapes.box(front,Vector3(0,1.2,0.07),Vector3(2.1,0.14,0.08),"3f3226")
		if data.has("height_marks"):
			_height_marks(front,half,VoxelLettering.words(data, "height_marks"))
	elif data.get("doorway","")=="dark":
		# An unlit doorway (黑漆漆): black within, one leaf hanging open on a hinge.
		var gap: float = maxf(2.0,half*2.0-0.3)
		var span := gap*0.375
		var hinge := _node(Vector3(-gap*0.5,0,0.04),front)
		hinge.rotation.y = 0.9
		shapes.box(hinge,Vector3(span*0.5,1.1,0),Vector3(span,2.1,0.08),String(data.get("leaf","6b5038")))
		shapes.box(front,Vector3(0,1.2,-span),Vector3(gap,2.4,0.14),"14110f")
	if porch=="cloth":
		# Two stripes, with an optional third yarn for the woven edge.
		var stripes: Array = data.get("awning",[])
		if stripes.size() < 2:
			stripes = ["c8bc94","7c8c64"]
		for stripe: int in 10:
			shapes.tilted_box(canopy,Vector3(-1.65+stripe*0.37,2.90,0.68),Vector3(0.375,0.07,1.65),String(stripes[stripe%2]),Vector3(0.13,0,0))
			shapes.box(canopy,Vector3(-1.65+stripe*0.37,2.67,1.49),Vector3(0.37,0.22,0.05),String(stripes[stripe%2]))
		if stripes.size()>2:
			for k: int in 50:
				var x := (k-24.5)*0.074
				var edge := absf(k%5-2.0)
				var dip := 0.035*(2.0-edge)
				shapes.box(canopy,Vector3(x,2.55-dip,1.49),Vector3(0.075,0.094+dip*2.0,0.047),stripes[(k/5)%2])
				shapes.box(canopy,Vector3(x,2.72-dip,1.521),Vector3(0.078,0.065,0.018),stripes[2])
				shapes.box(canopy,Vector3(x,2.51-dip*2.0,1.49),Vector3(0.076,0.043,0.059),stripes[2])
				if k%5==2:
					shapes.box(canopy,Vector3(x,2.27,1.49),Vector3(0.057,0.209,0.059),"992419")
					shapes.box(canopy,Vector3(x,2.32,1.49),Vector3(0.075,0.057,0.075),stripes[2])
			for z: float in [0.18,1.23,1.34]:
				shapes.tilted_box(canopy,Vector3(0,2.94-(z-0.68)*0.13,z),Vector3(3.69,0.023,0.058),stripes[2],Vector3(0.13,0,0))
	elif porch=="tiled":
		var porch_roof: Dictionary = {"roof":data.get("roof","50626a"),"roof_form":"hip","ridge":"x","rise":0.55,"eave_lift":0.18,"timber":timber}
		if data.get("roof_tiles","")=="pan_tiles":
			porch_roof.merge({"roof_form":"gable","roof_tiles":"pan_tiles","eave_lift":0.24},true)
		elif data.get("roof_tiles","")=="swept_slate":
			porch_roof["roof_tiles"] = "swept_slate"
		# The facade's roof keys reach the porch's little roof too.
		for key: String in ["eave_tiles","roof_weeds","stepped_tiles"]:
			if data.has(key):
				porch_roof[key] = data[key]
		_roof(canopy,Vector3(0,0,0.50),3.1,1.6,2.8,porch_roof)
	elif porch=="wood" and Shelter.reed_gable(data):
		Shelter.new(shapes,canopy,data).reed_porch(half)
	elif porch=="wood":
		for plank: int in 10:
			shapes.tilted_box(canopy,Vector3(-1.6+plank*0.35,2.85,0.65),Vector3(0.34,0.10,1.65),["8e7451","9b7c53","806746"][plank%3],Vector3(0.12,0,0))
	var goods: String = data.get("goods","pots")
	for side: float in [] if goods=="none" else [-1.0,1.0]:
		var pos := Vector3(side*maxf(1.85,half+0.56),0,0.23)
		if _trade_goods(front,pos,side,goods):
			continue
		if goods=="sacks":
			for sack: int in 3:
				shapes.shard(front,pos+Vector3(sack*0.22,0.28+sack%2*0.3,0),Vector3(0.65,0.55,0.55),["b09a69","bdaa7b","a78f5d"][sack],sack)
		elif goods=="tools":
			shapes.box(front,pos+Vector3(0,0.3,0),Vector3(0.70,0.58,0.65),"72664b")
			for tool: int in 3:
				shapes.tilted_box(front,pos+Vector3((tool-1)*0.16,0.9,0),Vector3(0.05,0.95,0.06),"5d4d3b",Vector3(0.09,0,0.10*(tool-1)))
				shapes.box(front,pos+Vector3((tool-1)*0.16,1.26,0),Vector3(0.22,0.19,0.12),"6b7d7b")
		else:
			shapes.pot(front,pos)
			for stem: int in 3:
				shapes.box(front,pos+Vector3((stem-1)*0.12,0.9+stem*0.08,0.04),Vector3(0.14,0.07,0.13),["ead7a1","d799af","f1e5c2"][stem])
	# Rain stains and climbing leaves stay on the facade and use its local reveal mask.
	for leaf: int in 10 if goods=="pots" else (0 if goods=="none" else 3):
		shapes.box(front,Vector3(-2.3+sin(leaf*1.6)*0.15,0.35+leaf*0.20,-0.12),Vector3(0.27,0.15,0.18),["507855","739351","91a962"][leaf%3])
	if facade != null:
		facade.entrance(front,_body,data,half,Facade.skin(data),_height_at(frame.origin,w,d,data),reach>0.0)

## A child's growth notched on the jamb and an empty brass hook on the lintel.
func _height_marks(front: Node3D, half: float, name_mark: String) -> void:
	var jamb := Vector3(half-0.04,0.0,0.19)
	shapes.box(front,jamb+Vector3.UP*1.33,Vector3(0.29,2.55,0.12),"7d4729")
	for i: int in 6:
		var line := jamb+Vector3(-0.04,0.43+i*0.148+sin(i*2.1)*0.03,0.074)
		shapes.tilted_box(front,line,Vector3(0.18+0.03*(i%2),0.038,0.022),"e2b570",Vector3(0,0,sin(i)*0.12))
	var writing := Label3D.new()
	writing.text = name_mark
	writing.font_size = 48
	writing.pixel_size = 0.006
	writing.outline_size = 0
	writing.position = jamb+Vector3(0,1.41,0.074)
	writing.modulate = Color("f3d48c")
	# Clear of the topmost notch: a name of several letters is as long as this.
	VoxelLettering.lay(writing,Vector2(0.27,0.48),true)
	front.add_child(writing)
	shapes.box(front,Vector3(0,2.58,0),Vector3(half*1.95,0.49,0.19),"592d1c")
	shapes.box(front,Vector3(0,2.46,0.21),Vector3(0.11,0.46,0.11),"bf8646")
	shapes.box(front,Vector3(0,2.22,0.31),Vector3(0.1,0.07,0.26),"e7b462")
	shapes.tilted_box(front,Vector3(0,2.31,0.43),Vector3(0.08,0.23,0.084),"f4ce85",Vector3(0.22,0,0))

## How high the wall stands at a doorway: the mass over it, else the enclosure's.
func _height_at(door: Vector3, w: float, d: float, data: Dictionary) -> float:
	var u: float = clampf(door.x/w+0.5,0.0,1.0)
	var v: float = clampf(door.z/d+0.5,0.0,1.0)
	for mass: Dictionary in data.get("masses",[]):
		var bounds: Array = mass["bounds"]
		if u >= float(bounds[0])-0.02 and u <= float(bounds[2])+0.02 and v >= float(bounds[1])-0.02 and v <= float(bounds[3])+0.02:
			return float(mass.get("height",data.get("height",3.4)))
	return float(data.get("enclosure_height",data.get("height",3.4)))

## The open leaves of a gateway, folded back against its posts: vermilion with rows of
## gilt studs (`gate`: "red"), black lacquer ("black"), or a colour of its own.
func _gate_leaves(front: Node3D, data: Dictionary) -> void:
	var leaf: String = {"red":"9c3a2c","black":"2d2a28"}.get(String(data["gate"]),String(data["gate"]))
	var half: float = doorway_width(data)/2.0
	var span: float = half-0.19
	for side: float in [-1.0,1.0]:
		var hinge: Node3D = _node(Vector3(side*(half-0.2),0,-0.1),front)
		hinge.rotation.y = -side*1.34
		shapes.box(hinge,Vector3(-side*span/2,1.2,0),Vector3(span,2.36,0.1),leaf)
		for row: int in 5:
			for col: int in maxi(3,roundi(span/0.32)):
				shapes.box(hinge,Vector3(-side*(0.2+col*0.28),0.45+row*0.42,0.06),Vector3(0.07,0.07,0.04),"d6b25a")
		shapes.box(hinge,Vector3(-side*(span-0.16),1.2,0.07),Vector3(0.14,0.14,0.05),"b89548")
	if data.get("roof_tiles","")=="court_pan":
		PaintedGate.new(shapes,front,data).threshold(half)
	else:
		shapes.box(front,Vector3(0,0.09,-0.05),Vector3(half*2.0-0.4,0.18,0.16),String(data.get("sill","5c4433")))

## 招牌/匾: a lacquered board over the doorway with the shop's name (`signboard`: {"text",
## "board", "letters" (a ":glow" colour reads as gilt), "frame", "width", "height", "y"}).
## `tilt` (degrees): it hangs askew from one cord; `worn`: weathered grey, split along the
## grain, a corner gone, the words half rubbed away (一片快要散掉似的木牌). `mount`: "porch" hangs it
## on two cords from the front of the porch's eave, where the porch's roof no longer hides it.
func _signboard(front: Node3D, sign_data: Variant, porch: String = "") -> void:
	var info: Dictionary = sign_data if sign_data is Dictionary else {"text":String(sign_data)}
	var width: float = float(info.get("width",1.9))
	var y: float = float(info.get("y",3.12))
	var tall: float = float(info.get("height",0.62))
	var letters: String = String(info.get("letters","e6c66e"))
	# The porch's front edge and the underside of its eave, by its make.
	var edges: Dictionary = {"tiled":[1.68,2.78],"cloth":[1.55,2.54],"wood":[1.52,2.72]}
	var zoff: float = 0.0
	if String(info.get("mount","")) == "porch" and edges.has(porch):
		var edge: Array = edges[porch]
		zoff = float(edge[0])-0.26
		y = float(info.get("y",float(edge[1])-tall/2-0.1))
		for cord: float in [-1.0,1.0]:
			shapes.box(front,Vector3(cord*width*0.4,(y+tall/2+float(edge[1]))/2+0.02,zoff+0.29),Vector3(0.03,float(edge[1])-y-tall/2+0.08,0.03),"4a3e30")
	var hung := Node3D.new()
	hung.position = Vector3(0,y,zoff)
	hung.rotation.z = deg_to_rad(float(info.get("tilt",0.0)))
	front.add_child(hung)
	if _body != null:
		shapes.merge(hung,_body)
	var worn: bool = info.get("worn",false)
	if not worn:
		shapes.box(hung,Vector3(0,0,0.24),Vector3(width+0.16,tall+0.14,0.08),String(info.get("frame","8a6a3e")))
		shapes.box(hung,Vector3(0,0,0.29),Vector3(width,tall,0.06),String(info.get("board","2b2520")))
	else:
		# Two boards with a gap between them, the lower one shorter: its end has broken off.
		var board: String = String(info.get("board","8a8170"))
		shapes.box(hung,Vector3(0,tall*0.26,0.28),Vector3(width,tall*0.46,0.06),board)
		shapes.box(hung,Vector3(-width*0.1,-tall*0.26,0.28),Vector3(width*0.8,tall*0.44,0.06),Color(board).darkened(0.12).to_html(false))
		shapes.box(hung,Vector3(width*0.18,tall*0.25,0.315),Vector3(width*0.34,0.03,0.02),Color(board).darkened(0.3).to_html(false))
		for cord: float in [-1.0,1.0]:
			if cord > 0.0 and absf(float(info.get("tilt",0.0))) > 0.0:
				continue
			shapes.box(hung,Vector3(cord*width*0.42,tall*0.5+0.18,0.27),Vector3(0.03,0.36,0.03),"5a4a36")
	var title := Label3D.new()
	title.text = VoxelLettering.words(info)
	title.position = Vector3(0,0,0.33)
	title.pixel_size = float(info.get("pixel_size",0.0075))
	title.font_size = 56
	title.outline_size = 0
	title.modulate = Color(letters.get_slice(":",0))
	if worn:
		title.modulate.a = 0.45
	VoxelLettering.lay(title,Vector2(width-0.1,tall-0.06))
	hung.add_child(title)
	if letters.ends_with(":glow"):
		# Gilt that flashes in the light (金字招牌十分晃眼): a glowing rim round the words.
		for edge: float in [-1.0,1.0]:
			shapes.box(front,Vector3(0,y+edge*(tall/2-0.04),zoff+0.33),Vector3(width-0.1,0.035,0.02),letters)
		var shine := OmniLight3D.new()
		shine.position = Vector3(0,y,zoff+0.9)
		shine.light_color = Color(letters.get_slice(":",0))
		shine.omni_range = 2.2
		shine.set_meta("day_energy",0.35)
		shine.set_meta("night_energy",0.6)
		front.add_child(shine)

## 挑幌: a pennant hung from a pole out over the street beside the door (`hanging_flag`:
## {"text", "cloth", "trim", "letters", "side"}), stirring in the wind.
func _hanging_flag(front: Node3D, flag_data: Dictionary) -> void:
	var side: float = float(flag_data.get("side",1.0))
	var pole: Node3D = _node(Vector3(side*1.45,float(flag_data.get("height",3.35)),0.1),front)
	shapes.tilted_box(pole,Vector3(side*0.55,0.18,0.35),Vector3(0.08,0.08,1.6),"5b4433",Vector3(0.22,side*0.6,0))
	var cloth: Node3D = _node(Vector3(side*0.95,0.1,0.75),pole,true)
	var reach := float(flag_data.get("reach",0.0))
	cloth.position.z += reach
	cloth.scale *= float(flag_data.get("scale",1.0))
	if reach>0.0:
		shapes.box(pole,Vector3(side*0.95,0.15,0.75+reach*0.5),Vector3(0.09,0.10,reach+0.10),"593520")
	if flag_data.get("gourd",false):
		# 药葫芦: a physician's gourd hung from the pole on a red cord instead of a pennant.
		shapes.box(cloth,Vector3(0,-0.16,0),Vector3(0.03,0.32,0.03),"b8412f")
		shapes.box(cloth,Vector3(0,-0.46,0),Vector3(0.3,0.3,0.3),String(flag_data.get("gourd_color","c9a05a")))
		shapes.box(cloth,Vector3(0,-0.64,0),Vector3(0.22,0.1,0.22),"8a6a3a")
		shapes.box(cloth,Vector3(0,-0.9,0),Vector3(0.42,0.44,0.42),String(flag_data.get("gourd_color","c9a05a")))
		shapes.box(cloth,Vector3(0,-0.3,0),Vector3(0.12,0.08,0.12),"b8412f")
		if ambience != null:
			ambience.flutter(cloth,side*1.7+front.position.x)
		return
	if flag_data.get("coins",false):
		# 钱幌: a moneychanger's sign, three great wooden coins strung on a red cord, a tassel under.
		var coin: String = String(flag_data.get("coin_color","a8834a"))
		shapes.box(cloth,Vector3(0,-0.8,0),Vector3(0.03,1.5,0.03),"b8412f")
		for i: int in 3:
			var at := Vector3(0,-0.32-i*0.46,0)
			shapes.box(cloth,at,Vector3(0.42,0.3,0.06),coin)
			shapes.box(cloth,at,Vector3(0.3,0.42,0.06),coin)
			shapes.box(cloth,at,Vector3(0.14,0.14,0.08),"2a2420")
			shapes.box(cloth,at+Vector3(0,0,0.035),Vector3(0.36,0.04,0.01),Color(coin).lightened(0.15).to_html(false))
		shapes.box(cloth,Vector3(0,-1.72,0),Vector3(0.14,0.26,0.1),"b8412f")
		if ambience != null:
			ambience.flutter(cloth,side*1.7+front.position.x)
		return
	shapes.box(cloth,Vector3(0,-0.75,0),Vector3(0.62,1.5,0.04),String(flag_data.get("cloth","b8412f")))
	shapes.box(cloth,Vector3(0,-0.02,0),Vector3(0.7,0.1,0.06),String(flag_data.get("trim","2f2a24")))
	for tail: int in 3:
		shapes.box(cloth,Vector3(-0.2+tail*0.2,-1.58,0),Vector3(0.12,0.2,0.04),String(flag_data.get("trim","2f2a24")))
	if flag_data.has("text"):
		var title := Label3D.new()
		title.text = VoxelLettering.words(flag_data)
		title.position = Vector3(0,-0.72,0.03)
		title.pixel_size = 0.009
		title.font_size = 60
		title.width = 60.0
		title.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
		title.outline_size = 0
		title.modulate = Color(String(flag_data.get("letters","f1e3bd")))
		VoxelLettering.lay(title,Vector2(0.54,1.2),true)
		cloth.add_child(title)
	if ambience != null:
		ambience.flutter(cloth,side*1.7+front.position.x)

## What a shop sets out either side of its door, by trade (`goods`); false for the older kinds.
func _trade_goods(front: Node3D, pos: Vector3, side: float, goods: String) -> bool:
	match goods:
		"footwear":
			# Pairs in dyed and plain hide, on the worn timber shelf.
			shapes.box(front,pos+Vector3(0,0.33,0),Vector3(0.94,0.62,0.43),"693822")
			shapes.box(front,pos+Vector3(0,0.66,0),Vector3(1.04,0.08,0.47),"985c37")
			for i: int in 3:
				var toe := pos+Vector3((i-1)*0.31,0.72,0.06)
				var hide := "632d1c" if i==1 else "241c1b"
				shapes.box(front,toe,Vector3(0.224,0.041,0.45),"e0c491")
				shapes.box(front,toe+Vector3.UP*0.094,Vector3(0.214,0.145,0.42),hide)
				shapes.box(front,toe+Vector3(0,0.23,-0.065),Vector3(0.216,0.28,0.24),hide)
				shapes.box(front,toe+Vector3(0,0.37,-0.065),Vector3(0.23,0.056,0.26),"b47d39")
		"silk":
			# Two samples hang from the porch, held away from the entrance.
			var pin := pos+Vector3(-side*0.14,2.55,0.9)
			shapes.box(front,pin+Vector3.UP*0.135,Vector3(0.063,0.296,0.067),"b9863a")
			shapes.box(front,pin,Vector3(0.57,0.065,0.075),"ac732c")
			var pennon := _node(pin,front,true)
			var silk := "c23241" if side<0 else "1d6a6d"
			shapes.box(pennon,Vector3(0,-0.64,0),Vector3(0.47,1.28,0.046),silk)
			for i: int in 7:
				var x := (i-3)*0.061
				var y := 0.078*absi(i-3)
				for drop: float in [0.38+y,0.846-y]:
					shapes.box(pennon,Vector3(x,-drop,0),Vector3(0.066,0.089,0.057),"f4c266")
				shapes.box(pennon,Vector3(x,-1.33,0),Vector3(0.041,0.21-0.03*(i%3),0.034),"e8b456")
			if ambience!=null:
				ambience.sway(pennon,0.82+side*1.2,0.11)
		"cloth":
			# Bolts of cloth stood in a rack, the bright ones outermost.
			shapes.box(front,pos+Vector3(0,0.06,0),Vector3(0.8,0.12,0.55),"6a5039")
			for bolt: int in 5:
				shapes.tilted_box(front,pos+Vector3(-0.3+bolt*0.15,0.5,0),Vector3(0.13,0.8,0.13),["4a6f8f","b4473a","d6b862","5d8160","a77ba0"][(bolt+int(side>0)*2)%5],Vector3(0,0,0.18))
		"herbs":
			# Flat trays of drying roots and leaves on a low trestle.
			shapes.box(front,pos+Vector3(0,0.35,0),Vector3(0.85,0.06,0.6),"8f7650")
			for leg: float in [-0.35,0.35]:
				shapes.box(front,pos+Vector3(leg,0.17,0),Vector3(0.06,0.34,0.5),"6c5439")
			for tray: int in 2:
				shapes.box(front,pos+Vector3(-0.2+tray*0.4,0.41,0),Vector3(0.36,0.05,0.5),["a3955c","7d8a52"][tray])
				shapes.box(front,pos+Vector3(-0.2+tray*0.4,0.45,0.06),Vector3(0.2,0.03,0.22),["8a5a3a","b4a26a"][tray])
		"coffins":
			# Coffin boards leaning against the wall, and a finished lid on trestles.
			for board: int in 3:
				shapes.tilted_box(front,pos+Vector3(-0.25+board*0.22,0.75,-0.25),Vector3(0.2,1.5,0.08),["5a3b2c","4a3226","6b4a34"][board],Vector3(-0.22,0,0))
			shapes.box(front,pos+Vector3(0,0.12,0.15),Vector3(0.7,0.24,0.4),"2f2621")
		"weapons":
			shapes.box(front,pos+Vector3(0,0.05,0),Vector3(0.75,0.1,0.4),"5b4433")
			for i: int in 4:
				shapes.box(front,pos+Vector3(-0.27+i*0.18,0.75,0),Vector3(0.05,1.4,0.05),"7a5a3e")
				shapes.box(front,pos+Vector3(-0.27+i*0.18,1.48,0),Vector3(0.09,0.2,0.04),"b9c2bf")
			shapes.box(front,pos+Vector3(0,0.9,-0.08),Vector3(0.8,0.06,0.06),"5b4433")
		"books":
			shapes.box(front,pos+Vector3(0,0.3,0),Vector3(0.8,0.6,0.45),"6a4f37")
			for stack: int in 3:
				for book: int in 2+stack%2:
					shapes.box(front,pos+Vector3(-0.25+stack*0.25,0.65+book*0.07,0),Vector3(0.2,0.06,0.28),["c9b98e","4e6967","ad8055"][(stack+book)%3])
		"baskets":
			for basket: int in 3:
				var at: Vector3 = pos+Vector3(-0.25+basket*0.25,0,(basket%2)*0.2)
				shapes.box(front,at+Vector3(0,0.2,0),Vector3(0.3,0.36,0.3),["a68a55","b89a5e","947a4a"][basket])
				shapes.box(front,at+Vector3(0,0.4,0),Vector3(0.24,0.06,0.24),["c94b37","e2c25c","6f9a4e"][basket])
		"jars":
			for jar: int in 3:
				var at: Vector3 = pos+Vector3(-0.25+jar*0.26,0,(jar%2)*0.12)
				shapes.box(front,at+Vector3(0,0.25,0),Vector3(0.32,0.46,0.32),["6b4a35","7b5a3e","5b3f2f"][jar])
				shapes.box(front,at+Vector3(0,0.52,0),Vector3(0.2,0.08,0.2),"b23a2b")
		"tea":
			# Tea in deep baskets and a sealed jar by a tea house door.
			for basket: int in 2:
				shapes.box(front,pos+Vector3(-0.2+basket*0.4,0.3,0),Vector3(0.36,0.6,0.36),"a98d58")
				shapes.box(front,pos+Vector3(-0.2+basket*0.4,0.62,0),Vector3(0.3,0.06,0.3),"55703c")
			shapes.box(front,pos+Vector3(0,0.2,0.32),Vector3(0.26,0.36,0.26),"5d7f78")
		"wedding":
			# 红娘庄: red silk knotted on the posts over potted flowers.
			shapes.box(front,pos+Vector3(-side*0.7,2.3,0.0),Vector3(0.3,0.5,0.16),"c0392b")
			shapes.box(front,pos+Vector3(-side*0.7,2.0,0.05),Vector3(0.08,0.4,0.04),"c0392b")
			shapes.pot(front,pos)
		"dice":
			# Gamblers' stools left outside, a bowl of dice on one.
			shapes.box(front,pos+Vector3(0,0.25,0),Vector3(0.5,0.08,0.5),"6b4e36")
			for leg: Vector2 in [Vector2(-0.18,-0.18),Vector2(0.18,-0.18),Vector2(-0.18,0.18),Vector2(0.18,0.18)]:
				shapes.box(front,pos+Vector3(leg.x,0.11,leg.y),Vector3(0.06,0.22,0.06),"4f3a29")
			shapes.box(front,pos+Vector3(0,0.35,0),Vector3(0.24,0.12,0.24),"2a2622")
			shapes.box(front,pos+Vector3(0.06,0.43,0.02),Vector3(0.05,0.05,0.05),"efe8d6")
		"escort":
			# A 镖局's ironbound chest and a spear stood by the door.
			shapes.box(front,pos+Vector3(0,0.28,0.1),Vector3(0.7,0.5,0.45),"5d4632")
			for band: float in [-0.22,0.22]:
				shapes.box(front,pos+Vector3(band,0.28,0.1),Vector3(0.05,0.52,0.47),"3d3d3a")
			shapes.tilted_box(front,pos+Vector3(side*0.3,1.1,-0.2),Vector3(0.05,2.2,0.05),"6a4c33",Vector3(0,0,side*0.08))
			shapes.box(front,pos+Vector3(side*0.38,2.2,-0.2),Vector3(0.08,0.24,0.04),"bfc6c2")
			shapes.box(front,pos+Vector3(side*0.38,2.05,-0.2),Vector3(0.12,0.12,0.04),"b8412f")
		"alms":
			# 斋院: a great pot of gruel on its stand, bowls stacked by it.
			shapes.box(front,pos+Vector3(0,0.2,0),Vector3(0.6,0.4,0.6),"5e5a52")
			shapes.box(front,pos+Vector3(0,0.5,0),Vector3(0.72,0.24,0.72),"3a3632")
			shapes.box(front,pos+Vector3(0,0.63,0),Vector3(0.6,0.02,0.6),"d9cfb4")
			for bowl: int in 3:
				shapes.box(front,pos+Vector3(-side*0.5,0.06+bowl*0.07,0.2),Vector3(0.2,0.06,0.2),"d8d2c2")
		"ironware":
			# 打铁铺子: hoes, a sickle and hammers hung from a rail, an anvil on its block one side.
			shapes.box(front,pos+Vector3(0,1.55,-0.15),Vector3(0.9,0.06,0.06),"5b4433")
			for hung: int in 4:
				var x: float = -0.33+hung*0.22
				shapes.box(front,pos+Vector3(x,1.1,-0.12),Vector3(0.04,0.85,0.04),"6a5038")
				shapes.box(front,pos+Vector3(x,0.72,-0.12),Vector3(0.2,0.08,0.05) if hung%2 else Vector3(0.1,0.16,0.05),["4e5254","5a5e60","474b4d","62666a"][hung])
			if side > 0:
				shapes.box(front,pos+Vector3(0,0.22,0.2),Vector3(0.44,0.44,0.44),"5a4a3a")
				shapes.box(front,pos+Vector3(0,0.52,0.2),Vector3(0.56,0.16,0.26),"3e4244")
				shapes.box(front,pos+Vector3(-0.3,0.58,0.2),Vector3(0.14,0.08,0.14),"3e4244")
			else:
				for i: int in 3:
					shapes.tilted_box(front,pos+Vector3(-0.2+i*0.2,0.5,0.25),Vector3(0.05,1.0,0.05),"5d4d3b",Vector3(0.12,0,0.1*(i-1)))
					shapes.box(front,pos+Vector3(-0.2+i*0.2,1.0,0.25),Vector3(0.2,0.14,0.06),"4e5254")
		"post":
			# 驿站: a hitching post with its ring and rope, the notice on a board on a stand.
			if side > 0:
				shapes.box(front,pos+Vector3(0,0.55,0.1),Vector3(0.18,1.1,0.18),"6a5a48")
				shapes.box(front,pos+Vector3(0,1.14,0.1),Vector3(0.26,0.1,0.26),"7a6a56")
				shapes.box(front,pos+Vector3(0,0.9,0.22),Vector3(0.14,0.14,0.04),"5a5a56")
				shapes.tilted_box(front,pos+Vector3(0.1,0.65,0.28),Vector3(0.04,0.5,0.04),"b8a070",Vector3(0,0,0.5))
			else:
				for leg: float in [-0.3,0.3]:
					shapes.box(front,pos+Vector3(leg,0.6,0),Vector3(0.08,1.2,0.08),"6a5a48")
				shapes.box(front,pos+Vector3(0,1.25,0),Vector3(0.9,0.6,0.06),"7a6a56")
				shapes.box(front,pos+Vector3(0,1.25,0.04),Vector3(0.7,0.46,0.02),"e9e2cc")
				for line: int in 4:
					shapes.box(front,pos+Vector3(-0.2+line*0.14,1.25,0.055),Vector3(0.03,0.36,0.01),"3a3630")
		"grain":
			# 谷物加工厂: grain spread on a mat to dry, a stone roller on its bed, a basket.
			if side > 0:
				shapes.box(front,pos+Vector3(0,0.03,0),Vector3(1.0,0.06,0.8),"b8a26a")
				shapes.box(front,pos+Vector3(0,0.08,0),Vector3(0.82,0.05,0.62),"d9b55a")
				shapes.box(front,pos+Vector3(0.2,0.3,0.25),Vector3(0.3,0.5,0.3),"a68a55")
				shapes.box(front,pos+Vector3(0.2,0.58,0.25),Vector3(0.24,0.06,0.24),"d9b55a")
			else:
				shapes.box(front,pos+Vector3(0,0.12,0),Vector3(0.9,0.24,0.9),"8d8a80")
				shapes.tilted_box(front,pos+Vector3(0,0.46,0),Vector3(0.44,0.44,0.7),"9a9789",Vector3(0,0,PI/2))
				shapes.box(front,pos+Vector3(0,0.46,0),Vector3(0.9,0.06,0.06),"6a5a48")
		"incense":
			# 城隍庙: a bronze censer before the door, its ash and spent sticks, couplets on the posts.
			if side > 0:
				for leg: float in [-0.22,0.22]:
					shapes.box(front,pos+Vector3(leg,0.18,0),Vector3(0.1,0.36,0.1),"5a5244")
				shapes.box(front,pos+Vector3(0,0.56,0),Vector3(0.7,0.44,0.5),"5f6a5a")
				shapes.box(front,pos+Vector3(0,0.8,0),Vector3(0.6,0.05,0.4),"8a847a")
				for stick: int in 3:
					shapes.box(front,pos+Vector3(-0.1+stick*0.1,0.95,0.04*(stick-1)),Vector3(0.025,0.3,0.025),"9a3a2a")
				for ear: float in [-0.4,0.4]:
					shapes.box(front,pos+Vector3(ear,0.72,0),Vector3(0.1,0.2,0.16),"5f6a5a")
				# 对联 either side of the door, red boards with a column of gilt.
				for post: float in [-1.0,1.0]:
					shapes.box(front,Vector3(post*(absf(pos.x)-0.55),1.5,0.16),Vector3(0.28,1.9,0.04),"8a2a22")
					shapes.box(front,Vector3(post*(absf(pos.x)-0.55),1.5,0.185),Vector3(0.05,1.5,0.01),"d6b25a")
			else:
				# A stone table with a pair of red candles and an offering bowl.
				shapes.box(front,pos+Vector3(0,0.3,0),Vector3(0.6,0.08,0.4),"8a847a")
				for leg: float in [-0.22,0.22]:
					shapes.box(front,pos+Vector3(leg,0.13,0),Vector3(0.08,0.26,0.3),"7a746a")
				for candle: float in [-0.18,0.18]:
					shapes.box(front,pos+Vector3(candle,0.5,0),Vector3(0.06,0.32,0.06),"b8341f")
					shapes.box(front,pos+Vector3(candle,0.68,0),Vector3(0.04,0.05,0.04),"ffb858:glow")
				shapes.box(front,pos+Vector3(0,0.38,0.08),Vector3(0.18,0.08,0.18),"d8d2c2")
		"dried":
			# 南北货: strings of red peppers and garlic hung from a rail, dried fish, jars under.
			shapes.box(front,pos+Vector3(0,1.6,-0.1),Vector3(0.9,0.06,0.06),"5b4433")
			for cord: int in 4:
				var x: float = -0.33+cord*0.22
				var colour: String = ["b8341f","e8e0c8","b8341f","9a8a66"][cord]
				for bead: int in 5:
					shapes.box(front,pos+Vector3(x+sin(bead*2.1)*0.03,1.45-bead*0.17,-0.08),Vector3(0.09,0.14,0.09) if cord!=3 else Vector3(0.12,0.1,0.04),colour)
			for jar: int in 2:
				shapes.box(front,pos+Vector3(-0.2+jar*0.4,0.22,0.15),Vector3(0.32,0.44,0.32),["6b4a35","7b5a3e"][jar])
				shapes.box(front,pos+Vector3(-0.2+jar*0.4,0.47,0.15),Vector3(0.2,0.06,0.2),"b23a2b")
		_:
			return false
	return true
