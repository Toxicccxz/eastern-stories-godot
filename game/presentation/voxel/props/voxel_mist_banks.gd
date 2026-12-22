extends RefCounted

## Wind-scoured vapour in a deep valley. The continuous lower bank is shared
## by all the openings, while the small shelves follow the wind above it.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const DECK = preload("res://presentation/voxel/shaders/mist_floor.gdshader")
const GLINT = preload("res://presentation/voxel/shaders/mist_glint.gdshader")


static func clouds(root: Node3D, air: VoxelAmbience, data: Dictionary, w: float, d: float) -> void:
	if data.get("undercast",false):
		var plane := PlaneMesh.new()
		plane.size = Vector2(w,d)
		var deck := MeshInstance3D.new()
		var material := ShaderMaterial.new()
		material.shader = DECK
		var tones: Array = data.get("colors",["365767","66969c","c9dddf","ffecbd"])
		var keys: Array[String] = ["hollow","flank","crest","glint"]
		for i: int in keys.size():
			material.set_shader_parameter(keys[i],Color(String(tones[i])))
		deck.mesh = plane
		deck.material_override = material
		deck.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(deck)
		if air != null:
			air.carry(material)
		return

	var rng := Shapes.spot_rng(root.position,311)
	var count := int(data.get("count",24))
	var size := float(data.get("billow",1.0))
	var speed := float(data.get("drift",1.2))
	var mist: Array = data.get("colors",["abc3cd","dae6e3"])
	for layer: int in 2:
		var band := _batch(root,count*2)
		var colour := StandardMaterial3D.new()
		colour.albedo_color = Color(Color(String(mist[layer])),0.22 if layer==0 else 0.32)
		colour.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		colour.render_priority = -5+layer
		colour.roughness = 1.0
		band.material_override = colour
		for i: int in count:
			var at := Vector3(rng.randf_range(-0.55,0.55)*w,
				rng.randf_range(-0.32,0.32)+layer*0.52,rng.randf_range(-0.54,0.54)*d)
			var span := rng.randf_range(1.4,4.1)*size*(1.4-0.44*layer)
			var shape := Vector3(span,0.13+span*0.032,span*rng.randf_range(0.18,0.45))
			_block(band,i*2,at,shape)
			var curl := Vector3(span*rng.randf_range(-0.41,0.41),shape.y*0.78,shape.z*0.26)
			_block(band,i*2+1,at+curl,shape*Vector3(0.56,0.58,0.48))
		if air != null:
			air.drift(band,rng.randf_range(-PI,PI),speed*(0.6+layer*0.7),0.0,0.12+layer*0.15)
	if int(data.get("shimmer",0))>0:
		_reflections(root,air,data,rng,w,d)
	for peak: Array in data.get("peaks",[]):
		var summit := Node3D.new()
		root.add_child(summit)
		summit.position = Vector3(peak[0],-1.0,peak[1])
		var radius := float(peak[3])
		_spire(summit,rng,float(peak[2]),radius,data.get("rock",["365765","5b7c81","abc5c7"]),peak.size()>4 and peak[4])


## A group of glints rises and falls one strip at a time. Leave spaces
## between the groups so the breeze briefly reveals dark water too.
static func _reflections(root: Node3D, air: VoxelAmbience, data: Dictionary, rng: RandomNumberGenerator, w: float, d: float) -> void:
	var count := int(data["shimmer"])
	var flecks := _batch(root,count*5,true)
	var material := ShaderMaterial.new()
	material.shader = GLINT
	material.render_priority = -6
	material.set_shader_parameter("reflection",Color(String(data.get("shimmer_color","fff4ce"))))
	flecks.material_override = material
	if air != null:
		air.carry(material)
	for i: int in count:
		var at := Vector3(rng.randf_range(-0.47,0.47)*w,-0.49,rng.randf_range(-0.47,0.47)*d)
		var phase := rng.randf_range(0.0,TAU)
		for j: int in 5:
			var offset := Vector3(rng.randf_range(-0.39,0.39),0.0,j*0.14)
			var span := Vector3(rng.randf_range(0.24,1.2),0.021,0.06)
			_block(flecks,i*5+j,at+offset,span)
			flecks.multimesh.set_instance_custom_data(i*5+j,Color(phase+j*0.77,phase,0,0))


static func _batch(root: Node3D, count: int, custom: bool = false) -> MultiMeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE
	var batch := MultiMesh.new()
	batch.mesh = mesh
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_custom_data = custom
	batch.instance_count = count
	var part := MultiMeshInstance3D.new()
	part.multimesh = batch
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(part)
	return part


static func _block(batch: MultiMeshInstance3D, index: int, at: Vector3, size: Vector3) -> void:
	batch.multimesh.set_instance_transform(index,Transform3D(Basis.from_scale(size),at))


## Far rock and the tips seen at closer range share the same vertical
## clefts. Pale bands at the foot melt into the lower layer of cloud.
static func ridge(s: Shapes, root: Node3D, data: Dictionary, w: float, d: float) -> void:
	var rng := Shapes.spot_rng(root.position,114)
	var height := float(data.get("height",8.0))
	var radius := minf(w,d)*0.5
	var has_top := bool(data.get("platform",false))
	_spire(root,rng,height,radius,data.get("colors",["435f72","63808d","afc5cf"]),not has_top)
	if has_top:
		# Carved white stone parapet and a single pillar on the far rim.
		var top := Node3D.new()
		top.position.y = height
		top.set_meta("no_shadow",true)
		root.add_child(top)
		if data.get("hall", false):
			# Slabs cut into a crag, with split shoulders still standing under the corners.
			for i: int in 15:
				var rim := Vector2.from_angle(TAU * i / 15.0) * rng.randf_range(1.87, 2.43)
				var lip := rng.randf_range(0.45, 1.73)
				var span := rng.randf_range(1.05, 1.69)
				var foot := Vector3(rim.x, -(height + lip) * 0.5, rim.y * 0.85)
				var tint := Color("364e5c").lerp(Color("758e90"), rng.randf_range(0.0, 0.86))
				s.box(top, foot, Vector3(span, height - lip, span * 0.89), tint.to_html(false))
				if i % 3 != 0:
					s.box(top, Vector3(foot.x, -lip, foot.z), Vector3(span, 0.12, span * 0.89), "456659")
			for course: int in 5:
				var width := 4.91 - 0.46 * course
				s.box(top, Vector3.DOWN * (0.185 + course * 0.36), Vector3(width, 0.37, width * 0.84), "708489" if course > 0 else "b2c1bb")
			preload("res://presentation/voxel/props/voxel_distant_hall.gd").draw(s, top, Vector3.ZERO, String(data.get("eaves", "106674")))
			return
		var width := radius*0.79
		s.box(top,Vector3.DOWN*0.23,Vector3(width*0.71,0.34,width*0.71),"8ba5a6")
		s.box(top,Vector3.ZERO,Vector3(width,0.31,width),"b9cac8")
		s.box(top,Vector3.UP*0.19,Vector3(width*1.06,0.11,width*1.06),"d1dddc")
		for side: float in [-1.0,1.0]:
			for j: int in 4:
				s.box(top,Vector3(side*width*0.47,0.39,(j-1.5)*width*0.31),Vector3(0.12,0.35,0.12),"d1dddc")
		var pillar := float(data.get("pillar",0.0))
		if pillar>0.0:
			s.box(top,Vector3.UP*(0.24+pillar*0.5),Vector3(0.43,pillar,0.43),"d1dddc")
			for y: float in [0.3,0.55,pillar+0.12]:
				s.box(top,Vector3.UP*y,Vector3(0.62,0.13,0.62),"cbb78a")


static func _spire(root: Node3D, rng: RandomNumberGenerator, height: float, radius: float, tones: Array, pine: bool) -> void:
	var shade := Color(String(tones[0]))
	var stone := Color(String(tones[1]))
	var mist := Color(String(tones[2]))
	var shapes := Shapes.new()
	var rock := Node3D.new()
	rock.set_meta("no_shadow",true)
	root.add_child(rock)
	var side := rng.randf_range(-0.49,0.49)
	for i: int in 24:
		var offset := Vector2.from_angle(i*2.4)*sqrt(i/24.0)
		var exposure := offset.length()
		var tip := 1.0 if i==0 else clampf(0.94-rng.randf_range(0.51,0.95)*exposure+side*offset.x,0.14,0.93)
		var colour := shade.lerp(stone,rng.randf_range(0.13,1.0))
		var width := 0.56 if i==0 else rng.randf_range(0.25,0.51)
		var lean := Vector2(rng.randf_range(-0.11,0.11),rng.randf_range(-0.1,0.1))
		var low := -3.5
		var levels := rng.randi_range(4,7)
		var taper := rng.randf_range(1.32,2.05)
		for tier: int in levels:
			# Long flutes below, narrowing into wind-split ledges on top.
			var t := 1.0-pow(1.0-float(tier+1)/levels,taper)
			var high := height*tip*t
			var centre := offset*radius*(1.0-t*0.17)
			if i!=0:
				centre += lean*t*t*radius
			var shift := Vector3(centre.x,(low+high)*0.5,centre.y*0.78)
			var span := radius*width*(1.12-0.65*t*t)*rng.randf_range(0.95,1.05)
			var tint := colour.lerp(mist,0.69-0.61*smoothstep(0.03,0.85,high/height))
			shapes.box(rock,shift,Vector3(span,high-low,span*0.86),tint.to_html(false))
			if tier==levels-1 and exposure>0.19 and rng.randf()<0.81:
				shift.y = high+0.025
				var moss := tint.lerp(Color("305958"),0.55)
				shapes.box(rock,shift,Vector3(span*1.1,0.065,span*0.9),moss.to_html(false))
				if rng.randf()<0.6:
					shift += Vector3(-span*0.12,0.08,span*0.04)
					shapes.box(rock,shift,Vector3(span*0.79,0.12,span*0.64),moss.darkened(0.16).to_html(false))
			low = high
	if pine:
		_pine(shapes,rock,Vector3.UP*height,-1.0 if side<0.0 else 1.0)
	shapes.pool_plain_colours()
	shapes.flush()


static func _pine(shapes: Shapes, rock: Node3D, foot: Vector3, dir: float) -> void:
	# A tilted, broken crown. Each pad follows an elbow of the trunk.
	for i: int in 8:
		var lean := minf(i*0.054,0.33)*dir
		shapes.box(rock,foot+Vector3(lean,i*0.105,0),Vector3(0.108,0.14,0.11),"485c5c")
	for k: int in 4:
		var side := -dir if k%2==0 else dir
		var bough := foot+Vector3(0.26*dir+0.16*side,0.34+k*0.153,0.0)
		shapes.box(rock,bough,Vector3(0.46,0.062,0.096),"485c5c")
		var leaves := bough+Vector3(0.17*side,0.065,k%2*0.04)
		shapes.box(rock,leaves,Vector3(0.53,0.139,0.37),"34585d")
		shapes.box(rock,leaves+Vector3(0.06,0.09,0.03),Vector3(0.36,0.093,0.28),"577e79")
