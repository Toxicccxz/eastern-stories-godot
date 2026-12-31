extends Node3D

## A small animal loose on the map (青石村's hens, the headman's dog; 关北 C's sheep; 傅家坡's
## pigs): a chicken that struts, stops to peck, and flaps off a few steps, a dog that pads about,
## sits and wags its tail, a sheep that drifts a few steps and grazes, head down, flicking its
## tail, or a piglet that trots a little way and roots in the mud.
## It wanders on the open ground it was given (`cells`, px centres of walkable floor within its
## range) and never leaves it; presentation only — no 2D body, nothing saved, no gameplay random
## draws (its own seeded source).
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const UNIT: float = 32.0
var kind: String = "chicken"
var colors: Array = []
var cells: Array[Vector2] = []
var seed: int = 0
var speed: float = 0.9
## Other small animals in the same view, and the player's position on its map (px).
var neighbours: Array[Node3D] = []
var observer: Vector2 = Vector2.INF
var _rng := RandomNumberGenerator.new()
var _target: Vector3
var _rest: float = 0.0
var _clock: float = 0.0
var _body: Node3D
var _head: Node3D
var _tail: Node3D
var _legs: Array[Node3D] = []
var _sitting: bool = false
var _open: Dictionary[Vector2i,bool] = {}
var _watch: float = 0.0
var _noticed: bool = false

func _ready() -> void:
	_rng.seed = seed
	_clock = _rng.randf()*6.0
	var s := Shapes.new()
	_body = Node3D.new()
	add_child(_body)
	match kind:
		"dog":
			_dog(s)
		"sheep":
			_sheep(s)
			# Pool even the small patches of wool and the horns with their moving part.
			s.pool_plain_colours()
		"pig":
			_pig(s)
		_:
			_chicken(s)
	s.flush()
	for cell: Vector2 in cells:
		_open[Vector2i(cell)] = true
	if not cells.is_empty():
		var start: Vector2 = cells[_rng.randi_range(0,cells.size()-1)]
		if kind == "sheep":
			start = _pasture_start(start)
		position = Vector3(start.x/UNIT,0,start.y/UNIT)
	_target = position
	_rest = _rng.randf_range(0.5,2.0)

func _chicken(s: Shapes) -> void:
	var feathers: String = String(colors[0]) if colors.size()>0 else "e8dcc8"
	var wing: String = String(colors[1]) if colors.size()>1 else "c8b89a"
	var comb: String = String(colors[2]) if colors.size()>2 else "c83a2a"
	s.box(_body,Vector3(0,0.3,0),Vector3(0.26,0.24,0.38),feathers)
	s.box(_body,Vector3(0,0.34,-0.2),Vector3(0.18,0.2,0.12),wing)
	s.tilted_box(_body,Vector3(0,0.46,-0.26),Vector3(0.05,0.2,0.1),wing,Vector3(0.6,0,0))
	for side: float in [-1.0,1.0]:
		s.box(_body,Vector3(side*0.14,0.3,0.02),Vector3(0.03,0.16,0.26),wing)
	_head = Node3D.new()
	_head.position = Vector3(0,0.44,0.16)
	_body.add_child(_head)
	s.box(_head,Vector3(0,0.1,0.04),Vector3(0.06,0.22,0.08),feathers)
	s.box(_head,Vector3(0,0.24,0.08),Vector3(0.12,0.12,0.14),feathers)
	s.box(_head,Vector3(0,0.32,0.08),Vector3(0.03,0.07,0.1),comb)
	s.box(_head,Vector3(0,0.22,0.17),Vector3(0.04,0.04,0.08),"e0a040")
	s.box(_head,Vector3(0,0.16,0.14),Vector3(0.04,0.06,0.03),comb)
	for side: float in [-1.0,1.0]:
		var leg := Node3D.new()
		leg.position = Vector3(side*0.06,0.18,0.02)
		_body.add_child(leg)
		_legs.append(leg)
		s.box(leg,Vector3(0,-0.09,0),Vector3(0.025,0.18,0.025),"e0a040")
		s.box(leg,Vector3(0,-0.175,0.03),Vector3(0.08,0.015,0.1),"e0a040")

func _dog(s: Shapes) -> void:
	var fur: String = String(colors[0]) if colors.size()>0 else "b89a6a"
	var dark: String = String(colors[1]) if colors.size()>1 else "7a6040"
	s.box(_body,Vector3(0,0.42,0),Vector3(0.3,0.3,0.7),fur)
	s.box(_body,Vector3(0,0.5,-0.2),Vector3(0.26,0.18,0.3),dark)
	_head = Node3D.new()
	_head.position = Vector3(0,0.56,0.38)
	_body.add_child(_head)
	s.box(_head,Vector3(0,0.02,0),Vector3(0.24,0.22,0.24),fur)
	s.box(_head,Vector3(0,-0.04,0.16),Vector3(0.14,0.12,0.14),dark)
	s.box(_head,Vector3(0,0.0,0.24),Vector3(0.06,0.05,0.04),"1e1a18")
	for side: float in [-1.0,1.0]:
		s.tilted_box(_head,Vector3(side*0.1,0.12,-0.04),Vector3(0.06,0.14,0.04),dark,Vector3(0,0,side*0.5))
		s.box(_head,Vector3(side*0.07,0.05,0.12),Vector3(0.03,0.03,0.02),"1e1a18")
	for i: int in 4:
		var leg := Node3D.new()
		leg.position = Vector3(-0.1 if i%2==0 else 0.1,0.28,0.24 if i<2 else -0.24)
		_body.add_child(leg)
		_legs.append(leg)
		s.box(leg,Vector3(0,-0.14,0),Vector3(0.08,0.28,0.09),fur if i<2 else dark)
	_tail = Node3D.new()
	_tail.position = Vector3(0,0.5,-0.36)
	_body.add_child(_tail)
	s.tilted_box(_tail,Vector3(0,0.12,-0.1),Vector3(0.05,0.3,0.05),dark,Vector3(0.7,0,0))

## 羊 (关北 C, 剧情总纲 §6 关北卡「草原」). Fleece, face and legs come from the
## flock's palette. The lambs have proportionally larger heads and ears.
func _sheep(s: Shapes) -> void:
	var fleece: String = Shapes.tinted(String(colors[0]) if colors.size()>0 else "e4dccc",_rng,0.05)
	var face: String = Color(String(colors[1]) if colors.size()>1 else "3a302a").lightened(0.07).to_html(false)
	var legs: String = String(colors[2]) if colors.size()>2 else "4a403a"
	var lamb: bool = seed%5 == 1
	var horns: bool = seed%5 == 2
	var wool: String = Color(fleece).lightened(0.29).to_html(false)
	var worn: String = Color(fleece).darkened(0.17).to_html(false)
	var patch: String = Color(fleece).lerp(Color("936843"),0.5 if seed%4==0 else 0.18).to_html(false)
	_body.scale *= _rng.randf_range(0.68,0.76) if lamb else _rng.randf_range(0.96,1.08)
	# The coat hangs below the belly in locks. Stagger the tufts over the shoulders and rump.
	s.box(_body,Vector3(0,0.52,0),Vector3(0.454,0.36,0.71),fleece)
	s.box(_body,Vector3(0,0.35,-0.025),Vector3(0.41,0.18,0.66),worn)
	s.box(_body,Vector3(0,0.49,-0.365),Vector3(0.361,0.37,0.15),fleece)
	s.box(_body,Vector3(0,0.67,0),Vector3(0.366,0.123,0.645),fleece)
	for lock: int in 4:
		var x: float = 0.038 if lock%2==0 else -0.038
		var y: float = 0.692+0.015*((seed>>(lock*2))&3)
		s.box(_body,Vector3(x,y,-0.289+lock*0.189),Vector3(0.215,0.143,0.163),patch if lock==1 else wool)
	for side: float in [-1.0,1.0]:
		for tuft: int in 4:
			var z: float = -0.286+tuft*0.189+_rng.randf_range(-0.02,0.02)
			var height: float = _rng.randf_range(0.44,0.539)
			var out: float = 0.191 if tuft==0 or tuft==3 else 0.221
			s.box(_body,Vector3(out*side,height,z),Vector3(0.125,0.291,0.168),worn if tuft==0 else fleece)
			s.box(_body,Vector3((out-0.042)*side,height+0.168,z),Vector3(0.163,0.186,0.162),wool if _rng.randf()<0.5 else patch)
	# The neck hinges at the shoulders so the muzzle reaches the grass.
	_head = Node3D.new()
	_head.position = Vector3(0,0.62,0.29)
	_body.add_child(_head)
	s.tilted_box(_head,Vector3(0,0.055,0.115),Vector3(0.25,0.24,0.31),fleece,Vector3(-0.38,0,0))
	s.box(_head,Vector3(0,0.115,0.31),Vector3(0.26,0.23,0.246),face)
	s.box(_head,Vector3(0,0.229,0.275),Vector3(0.266,0.134 if lamb else 0.11,0.225),wool)
	s.tilted_box(_head,Vector3(0,0.039,0.435),Vector3(0.184,0.15,0.184),face,Vector3(0.46,0,0))
	if seed%3 == 0:
		s.tilted_box(_head,Vector3(0,0.131,0.44),Vector3(0.075,0.16,0.045),fleece,Vector3(-0.45,0,0))
	s.box(_head,Vector3(0,-0.016,0.521),Vector3(0.158,0.096,0.084),"926757" if lamb else "221c19")
	var ear: float = _rng.randf_range(-0.46,0.25)
	for side: float in [-1.0,1.0]:
		s.tilted_box(_head,Vector3(side*0.201,0.105,0.226),Vector3(0.213 if lamb else 0.18,0.074,0.107),face,Vector3(0,side*0.25,side*ear))
		s.box(_head,Vector3(side*0.119,0.139,0.393),Vector3(0.044,0.04,0.061),"100f10")
		s.box(_head,Vector3(side*0.128,0.15,0.421),Vector3(0.018,0.019,0.015),"e2bc87")
		if horns:
			for ring: int in 6:
				var angle: float = -0.21+ring*0.715
				var at := Vector3(side*(0.147+ring*0.014),0.171+cos(angle)*0.128,0.272-sin(angle)*0.128)
				var width: float = 0.098-ring*0.009
				s.tilted_box(_head,at,Vector3(width,width,0.103),"b89462" if ring<3 else "946640",Vector3(-angle,0,0))
	for i: int in 4:
		var leg := Node3D.new()
		leg.position = Vector3(-0.14 if i%2==0 else 0.14,0.32,0.256 if i<2 else -0.26)
		_body.add_child(leg)
		_legs.append(leg)
		s.box(leg,Vector3(0,-0.057,0),Vector3(0.123,0.165,0.133),worn)
		s.box(leg,Vector3(0,-0.196,0),Vector3(0.074,0.18,0.084),legs)
		s.box(leg,Vector3(0,-0.289,0.018),Vector3(0.09,0.064,0.111),"282020")
	_tail = Node3D.new()
	_tail.position = Vector3(0,0.55,-0.402)
	_body.add_child(_tail)
	s.tilted_box(_tail,Vector3(0,-0.084,-0.051),Vector3(0.169,0.238,0.119),worn,Vector3(0.41,0,0))
	s.box(_tail,Vector3(0,-0.12,-0.111),Vector3(0.11,0.11,0.09),wool)
	_head.rotation.x = _rng.randf_range(0.0,1.24)

## 小白猪 (fmhousback.c: 几只小白猪在里面胡吃海塞): a pink-white barrel on four short legs, a broad
## snout, flopped ears, a curl of a tail; `colors`: hide, snout and ears, trotters.
func _pig(s: Shapes) -> void:
	var skin: String = String(colors[0]) if colors.size()>0 else "f0ddd0"
	var snout: String = String(colors[1]) if colors.size()>1 else "e4a898"
	var feet: String = String(colors[2]) if colors.size()>2 else "c8907e"
	s.box(_body,Vector3(0,0.34,0),Vector3(0.36,0.32,0.66),skin)
	s.box(_body,Vector3(0,0.44,-0.04),Vector3(0.3,0.14,0.5),Color(skin).lightened(0.05).to_html(false))
	_head = Node3D.new()
	_head.position = Vector3(0,0.38,0.34)
	_body.add_child(_head)
	s.box(_head,Vector3(0,0.02,0.08),Vector3(0.28,0.26,0.24),skin)
	s.box(_head,Vector3(0,-0.04,0.24),Vector3(0.16,0.12,0.08),snout)
	for side: float in [-1.0,1.0]:
		s.box(_head,Vector3(side*0.04,-0.04,0.285),Vector3(0.03,0.04,0.01),"8a5a50")
		s.tilted_box(_head,Vector3(side*0.13,0.16,0.02),Vector3(0.1,0.04,0.12),snout,Vector3(0,0,side*0.5))
		s.box(_head,Vector3(side*0.09,0.08,0.2),Vector3(0.03,0.03,0.02),"2a2020")
	for i: int in 4:
		var leg := Node3D.new()
		leg.position = Vector3(-0.11 if i%2==0 else 0.11,0.18,0.2 if i<2 else -0.2)
		_body.add_child(leg)
		_legs.append(leg)
		s.box(leg,Vector3(0,-0.09,0),Vector3(0.09,0.18,0.1),feet)
	_tail = Node3D.new()
	_tail.position = Vector3(0,0.42,-0.33)
	_body.add_child(_tail)
	s.box(_tail,Vector3(0,0.03,-0.03),Vector3(0.04,0.1,0.04),snout)
	s.box(_tail,Vector3(0.03,0.08,-0.05),Vector3(0.05,0.03,0.03),snout)

func _process(delta: float) -> void:
	_clock += delta
	if kind == "sheep":
		_graze(delta)
		return
	var flat: Vector3 = _target-position
	flat.y = 0.0
	if _rest > 0.0:
		_rest -= delta
		_idle()
		if _rest <= 0.0 and not cells.is_empty():
			# Off to another spot nearby, never far in one go, and only where the way there is
			# open ground all along (no cutting through a wall's corner or a cart).
			var here := Vector2(position.x,position.z)*UNIT
			for pick: int in 8:
				var spot: Vector2 = cells[_rng.randi_range(0,cells.size()-1)]
				if spot.distance_to(here) > (128.0 if kind=="dog" else 64.0 if kind=="pig" else 96.0) or not _clear(here,spot):
					continue
				_target = Vector3(spot.x/UNIT,0,spot.y/UNIT)
				break
			_sitting = false
		return
	if flat.length() < 0.05:
		position = Vector3(_target.x,0,_target.z)
		_rest = _rng.randf_range(1.0,4.0) if kind=="chicken" else _rng.randf_range(3.0,8.0) if kind=="pig" else _rng.randf_range(2.0,6.0)
		_sitting = kind=="dog" and _rng.randf() < 0.4
		return
	var step: Vector3 = flat.normalized()*minf(speed*delta,flat.length())
	position += step
	rotation.y = atan2(flat.x,flat.z)
	_walk()

## A flock uses the same pasture, sometimes the same narrow pen. Prefer a patch
## clear of the others and face into the grass rather than through a hurdle.
func _pasture_start(first: Vector2) -> Vector2:
	var best: Vector2 = first
	var room: float = -1.0
	for attempt: int in 24:
		var spot: Vector2 = first if attempt == 0 else cells[_rng.randi_range(0,cells.size()-1)]
		var gap: float = _spacing(spot)
		if gap > room:
			room = gap
			best = spot
		if room >= 38.0:
			break
	rotation.y = _rng.randf_range(-PI,PI)
	for turn: int in 8:
		if _clear(best,best+Vector2(sin(rotation.y),cos(rotation.y))*22.0):
			break
		rotation.y += PI/4.0
	return best

func _spacing(spot: Vector2, start: Vector2 = Vector2.INF) -> float:
	var nearest: float = INF
	for other: Node3D in neighbours:
		if other != self:
			var at := Vector2(other.position.x,other.position.z)*UNIT
			# Let two sheep that wandered together part again. Only test the
			# whole path for a neighbour ahead, otherwise the end suffices.
			var near: Vector2 = spot
			if start.is_finite() and (at-start).dot(spot-start)>0.0:
				near = Geometry2D.get_closest_point_to_segment(at,start,spot)
			nearest = minf(nearest,at.distance_to(near))
			if start.is_finite():
				# Reserve the patch a moving animal is already heading for.
				var goal: Vector3 = other.get("_target")
				nearest = minf(nearest,spot.distance_to(Vector2(goal.x,goal.z)*UNIT))
	return nearest

func _next_patch(here: Vector2) -> Vector3:
	for pick: int in 24:
		var spot: Vector2 = cells[_rng.randi_range(0,cells.size()-1)]
		var step: Vector2 = spot-here
		if step.length_squared() < 18.0*18.0 or step.length_squared() > 64.0*64.0:
			continue
		# The muzzle should clear a fence even when grazing at the destination.
		if not _clear(here,spot+step.normalized()*18.0) or _spacing(spot,here) < 32.0:
			continue
		if observer.is_finite() and observer.distance_to(spot) < 47.0:
			continue
		return Vector3(spot.x/UNIT,0,spot.y/UNIT)
	return position

## While a cart is coming, graze only on this side of its wheel track.
## The shot restores the original pasture when it ends, including on a skip.
func yield_lane(centre: Vector3, across: Vector3, clearance: float) -> bool:
	var side := across if (position - centre).dot(across) > 0.0 else -across
	var verge: Array[Vector2] = []
	for point: Vector2 in cells:
		if (VoxelMapGeometry.point(point) - centre).dot(side) > clearance:
			verge.append(point)
	if verge.is_empty() or verge.size() == cells.size():
		return false
	if minf((position - centre).dot(side), (_target - centre).dot(side)) <= clearance:
		var here := Vector2(position.x, position.z) * UNIT
		var best := INF
		for point: Vector2 in verge:
			var score := point.distance_to(here) + 2.0 * maxf(0.0, 40.0 - _spacing(point))
			if score < best and _clear(here, point):
				best = score
				_target = VoxelMapGeometry.point(point)
		if best == INF:
			return false
		_rest = 0.0
		_watch = 0.0
	cells = verge
	return true


func _graze(delta: float) -> void:
	# Look up once per approach. Nearer sheep notice first and step aside sooner.
	var here := Vector2(position.x,position.z)*UNIT
	var distance: float = here.distance_to(observer)
	if distance > 145.0:
		_noticed = false
		_watch = 0.0
	elif not _noticed and distance < 72.0+seed%48:
		_noticed = true
		_watch = _rng.randf_range(1.3,2.7)
		_rest = _watch
		_target = position
	if _rest > 0.0:
		if distance < 43.0:
			_rest = minf(_rest,0.35)
		_rest -= delta
		if _rest <= 0.0 and not cells.is_empty():
			_target = _next_patch(here)
			_watch = 0.0
	var going: Vector3 = _target-position
	var walking: bool = going.length_squared() > 0.0
	if walking:
		var toward: float = atan2(going.x,going.z)
		rotation.y = rotate_toward(rotation.y,toward,3.8*delta)
		if absf(angle_difference(rotation.y,toward)) < 0.4:
			position = position.move_toward(_target,speed*delta)
	elif _rest <= 0.0:
		_rest = _rng.randf_range(3.0,8.0)
	var beat: float = _clock*(0.9+0.034*(seed%7))
	var nibble: bool = not walking and fposmod(beat,6.8)<5.5
	var pitch: float = 1.19+sin(beat*8.0)*0.062 if nibble else -0.15+0.09*sin(beat*3.0)
	var yaw: float = sin(beat*1.65)*0.21
	if _watch > 0.0:
		_watch = maxf(0.0,_watch-delta)
		var look: float = atan2(observer.x-here.x,observer.y-here.y)
		if absf(angle_difference(rotation.y,look)) > 1.05:
			rotation.y = rotate_toward(rotation.y,look,1.8*delta)
		yaw = clampf(angle_difference(rotation.y,look),-1.05,1.05)
		pitch = -0.39
	_head.rotation.x = rotate_toward(_head.rotation.x,pitch,3.9*delta)
	_head.rotation.y = rotate_toward(_head.rotation.y,yaw,3.4*delta)
	_tail.rotation.y = sin(beat*10.0)*0.49 if fposmod(beat,PI)<0.63 else 0.0
	# Diagonal pairs alternate. Lift the hooves only during their forward swing.
	var stride: float = beat*6.4
	for i: int in _legs.size():
		var phase: float = stride if i==0 or i==3 else stride+PI
		var leg: Node3D = _legs[i]
		leg.rotation.x = move_toward(leg.rotation.x,sin(phase)*0.34 if walking else 0.0,delta*3.0)
		leg.position.y = 0.32+maxf(0.0,-cos(phase))*0.055 if walking else 0.32
	_body.position.y = absf(sin(stride))*0.014 if walking else sin(beat*2.8)*0.005

## Whether every step of the straight way from `from` to `to` (px) is on open ground.
func _clear(from: Vector2, to: Vector2) -> bool:
	var steps: int = maxi(1,ceili(from.distance_to(to)/6.0))
	for i: int in steps+1:
		var at: Vector2 = from.lerp(to,float(i)/steps)
		if not _open.has(Vector2i(floori(at.x/16)*16+8,floori(at.y/16)*16+8)):
			return false
	return true

func _idle() -> void:
	match kind:
		"pig":
			# Rooting: the snout goes down and shoves about, the tail twitching.
			var root_about: float = fposmod(_clock,4.0)
			_head.rotation.x = lerpf(_head.rotation.x,0.7+sin(_clock*7.0)*0.12 if root_about < 3.0 else 0.0,0.12)
			_head.rotation.y = sin(_clock*2.3)*0.25 if root_about < 3.0 else 0.0
			_tail.rotation.y = sin(_clock*8.0)*0.4
			for leg: Node3D in _legs:
				leg.rotation.x = lerpf(leg.rotation.x,0.0,0.2)
		"dog":
			var sit: float = 1.0 if _sitting else 0.0
			_body.rotation.x = lerpf(_body.rotation.x,-0.45*sit,0.1)
			_body.position.y = lerpf(_body.position.y,-0.12*sit,0.1)
			_tail.rotation.y = sin(_clock*6.0)*0.6
			_head.rotation.y = sin(_clock*0.7)*0.5
			for i: int in _legs.size():
				_legs[i].rotation.x = lerpf(_legs[i].rotation.x,0.0,0.2)
		_:
			# Pecking: the head dips to the ground in quick nods, then looks about.
			var peck: float = fposmod(_clock,3.0)
			_head.rotation.x = 1.1*maxf(0.0,sin(peck*9.0)) if peck < 1.4 else 0.0
			_head.rotation.y = sin(_clock*1.3)*0.4 if peck >= 1.4 else 0.0
			_body.position.y = 0.0
			for leg: Node3D in _legs:
				leg.rotation.x = 0.0

func _walk() -> void:
	var t: float = _clock*(9.0 if kind=="chicken" else 7.0)
	for i: int in _legs.size():
		_legs[i].rotation.x = sin(t+i*PI)*0.6
	match kind:
		"pig":
			_head.rotation.x = lerpf(_head.rotation.x,0.05,0.2)
			_head.rotation.y = 0.0
			_body.position.y = absf(sin(t))*0.025
			_tail.rotation.y = sin(_clock*5.0)*0.3
		"dog":
			_body.rotation.x = 0.0
			_body.position.y = absf(sin(t))*0.03
			_tail.rotation.y = sin(_clock*4.0)*0.3
			_head.rotation.y = 0.0
			_head.rotation.x = 0.0
		_:
			# The head jabs forward with each step.
			_head.rotation.x = 0.0
			_head.position.z = 0.16+maxf(0.0,sin(t))*0.06
			_body.position.y = absf(sin(t))*0.02
