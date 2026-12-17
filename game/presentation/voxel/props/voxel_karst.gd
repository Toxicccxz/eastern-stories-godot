extends RefCounted

## Dripstone and eroded limestone. One mesh in the original prop's frame
## keeps the normal local reveal, including the hollows and the fine tips.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")

var _root: Node3D
var _rng: RandomNumberGenerator
var _skin := SurfaceTool.new()
var _dark: Color
var _rock: Color
var _calcite: Color


func _init(shapes: Shapes, root: Node3D, colors: Array) -> void:
	_root = root
	_rng = Shapes.spot_rng(root.position)
	_dark = shapes.color(colors[0])
	_rock = shapes.color(colors[mini(1,colors.size()-1)])
	_calcite = shapes.color(colors[-1])
	_skin.begin(Mesh.PRIMITIVE_TRIANGLES)


func cluster(w: float, d: float, height: float, count: int) -> void:
	if count <= 0:
		return
	var phase := _rng.randf()*TAU
	for i: int in count:
		var angle := phase+i*2.4
		var offset := Vector3(w*cos(angle),0,d*sin(angle))*(0.34 if i else 0.05)
		var size := _rng.randf_range(0.31,0.79) if i else 1.0
		var radius := minf(w,d)*(0.13+size*0.14)
		_flute(offset-Vector3.UP*0.14,height*size+0.14,radius)
	_finish("Stalagmites")


## A continuous outcrop. Each layer changes the silhouette along the same
## sloping beds. The projecting lower edge carries folds of flowstone.
func shelf(w: float, d: float, height: float, count: int, water: VoxelAmbience) -> void:
	var outline := PackedVector2Array([Vector2(0.49,0.31),Vector2(0.28,0.52),
		Vector2(-0.04,0.44),Vector2(-0.39,0.54),Vector2(-0.52,0.18),
		Vector2(-0.46,-0.35),Vector2(-0.22,-0.54),Vector2(0.41,-0.45),Vector2(0.53,-0.16)])
	var dip := _rng.randf_range(-0.69,0.69)
	# Break the face in different places, preserving its joints across beds.
	for i: int in outline.size():
		outline[i] += Vector2(_rng.randf_range(-0.059,0.059),_rng.randf_range(-0.089,0.089))
	var openings: Array[int] = [1,4,8]
	if _rng.randf() < 0.6:
		openings.append(_rng.randi_range(2,3))
	var ring := PackedVector3Array()
	var lip := PackedVector3Array()
	var rim := PackedVector3Array()
	var crest := Vector3(w*_rng.randf_range(-0.26,0.26),height+1.45,-d*0.13)
	var relief := PackedFloat32Array()
	for i: int in outline.size():
		relief.append(_rng.randf_range(-0.23,0.31))
	var beds: Array[Vector2] = [
		Vector2(-0.54,0.74), Vector2(-0.31,1.04), Vector2(0.38,0.91),
		Vector2(0.46,0.95), Vector2(0.51,0.97), Vector2(0.69,0.81),
		Vector2(0.74,0.78), Vector2(0.87,0.87), Vector2(1.12,0.64)]
	var tones: Array[Color] = [_dark,_dark,_rock,_rock.darkened(0.32),
		_rock.lerp(_calcite,0.75),_rock,_dark,_dark.lerp(_rock,0.54),_rock]
	for k: int in beds.size():
		var next := PackedVector3Array()
		for i: int in outline.size():
			var p := outline[i]*beds[k].y*_rng.randf_range(0.93,1.07)
			var y := height+beds[k].x+p.x*dip-p.y*0.16+relief[i]
			if k == beds.size()-1:
				y += _rng.randf_range(-0.12,0.31)
			next.append(Vector3(p.x*w,y,p.y*d))
		for i: int in next.size():
			var j := (i+1)%next.size()
			var tint := tones[k].darkened(_rng.randf_range(0.0,0.19))
			if k == 0:
				_tri(Vector3.UP*(height-0.55),next[j],next[i],_dark)
			elif k == 2 and i in openings:
				_bore([ring[i],ring[j],next[j],next[i]],tint)
			else:
				_face(ring[i],ring[j],next[j],next[i],tint)
			if k == beds.size()-1:
				_tri(crest,next[i],next[j],tint.darkened(_rng.randf_range(0.0,0.33)))
		ring = next
		if k == 1:
			lip = next
		if k == 4:
			rim = next
	for i: int in 5:
		var ledge := ring[i].lerp(crest,_rng.randf_range(0.06,0.62))
		_crust(ledge,_rng.randf_range(0.22,0.73))
		if i%2 == 0:
			_crust(rim[i],0.24)
	# Water fans out across a broken shoulder, runs down in tight,
	# parallel ridges, then gathers again at the tips of the folds.
	for i: int in [0,1,2,3,4,8]:
		var j := (i+1)%lip.size()
		var across := (lip[j]-lip[i]).slide(Vector3.UP).normalized()
		var width := minf(lip[i].distance_to(lip[j])*0.21,0.28)
		var folds := 2 if i in openings else 4
		for f: int in folds:
			var t := (f+_rng.randf_range(0.16,0.62))/folds
			if i in openings:
				t = _rng.randf_range(0.0,0.11) if f == 0 else _rng.randf_range(0.87,1.0)
			var crown := ring[i].lerp(ring[j],t).lerp(crest,_rng.randf_range(0.03,0.43))
			var shoulder := rim[i].lerp(rim[j],t)
			var foot := lip[i].lerp(lip[j],t)
			_curtain(crown,shoulder,foot,across,width*_rng.randf_range(0.58,1.11))
	# Attach the points directly to the broken edge. Adjacent short ribs
	# blend into curtains, interrupted by isolated long, wet points.
	var longest := _rng.randi_range(0,2)
	for i: int in count:
		var t := 3.6*(i+_rng.randf_range(0.22,0.78))/count
		var edge := floori(t)
		var at := lip[edge].lerp(lip[edge+1],t-edge)+Vector3.UP*0.13
		var length := _rng.randf_range(0.42,1.09)
		if i == longest:
			length += 0.72
			longest += _rng.randi_range(2,4)
		length = minf(length,maxf(0.2,_root.position.y+at.y-0.24))
		var radius := minf(w/count*0.72,0.23+length*0.082)
		var tip := _flute(at,-length,radius)
		if water != null and i == floori(count*0.5):
			# The prop origin may be perched above the map's floor.
			var floor_y := 0.02-_root.position.y
			if tip.y > floor_y:
				water.drip(_root,Vector3(tip.x,floor_y,tip.z),tip.y-floor_y)
	_finish("KarstShelf")


## A pair of fluted lobes with a narrow wet edge. The width and the depth
## taper separately to keep the folded silhouette in either map view.
func _curtain(crown: Vector3, shoulder: Vector3, foot: Vector3, across: Vector3, width: float) -> void:
	var out := Vector3.UP.cross(across)
	var drift := across*_rng.randf_range(-0.24,0.23)
	var height := minf(_rng.randf_range(0.26,1.19),maxf(0.08,_root.position.y+foot.y-0.22))
	var drop := foot+out*0.12-Vector3.UP*height+drift*0.31
	var course: Array[Vector3] = [
		crown-Vector3.UP*0.08,crown.lerp(shoulder,0.47)+Vector3.UP*0.16+drift,
		shoulder+Vector3.UP*0.12,shoulder,shoulder.lerp(foot,0.46)+out*0.04,
		foot,foot.lerp(drop,0.44)+out*0.05,drop]
	var span: Array[float] = [0.46,1.03,0.95,1.09,0.87,0.74,0.55,0.05]
	var fold: Array[Vector2] = [Vector2(-1,-0.32),Vector2(-0.73,0.72),Vector2(-0.34,0.86),
		Vector2(-0.03,0.38),Vector2(0.31,1.02),Vector2(0.49,1.05),Vector2(1,-0.27)]
	var ring := PackedVector3Array()
	var tone := _rock.lerp(_calcite,_rng.randf_range(0.08,0.36))
	for k: int in course.size():
		var next := PackedVector3Array()
		for p: Vector2 in fold:
			next.append(course[k]+(across*p.x+out*p.y)*width*span[k])
		if k > 0:
			for i: int in fold.size():
				var j := (i+1)%fold.size()
				var tint := tone.darkened(0.36) if i%2 == 0 else tone
				if i == 4 or k == 3:
					tint = _calcite.lerp(tone,0.3 if i == 4 else 0.52)
				elif k >= 6:
					tint = tint.lerp(_calcite,0.32)
				_face(next[i],next[j],ring[j],ring[i],tint)
		ring = next


## Small fans of intergrown crystals, half buried in the mineral seams.
func _crust(at: Vector3, height: float) -> void:
	var phase := _rng.randf()*TAU
	for i: int in 5:
		var angle := phase+i*2.4
		var spread := Vector3(cos(angle),0,sin(angle))*height
		var length := height*(1.0 if i == 0 else _rng.randf_range(0.29,0.76))
		var foot := at+spread*0.21-Vector3.UP*height*0.27
		var neck := foot+Vector3.UP*length+spread*_rng.randf_range(0.17,0.46)
		var tip := neck+Vector3.UP*length*0.21+spread*0.07
		var tone := _rock.lerp(_calcite,_rng.randf_range(0.11,0.58))
		for side: int in 5:
			var a := angle+TAU*side/5.0
			var b := angle+TAU*(side+1)/5.0
			var x := Vector3(cos(a),0,sin(a))*length*0.26
			var y := Vector3(cos(b),0,sin(b))*length*0.26
			var tint := tone.darkened(0.21*(side%3))
			_face(foot+x,foot+y,neck+y*0.72,neck+x*0.72,tint)
			_tri(tip,neck+x*0.72,neck+y*0.72,tint.lerp(_calcite,0.55))


## Cut through the actual face. A broken mineral rim turns back into a
## crooked, shadowed throat. No decal floats above the wall.
func _bore(corners: Array[Vector3], tint: Color) -> void:
	var centre := (corners[0]+corners[1]+corners[2]+corners[3])*0.25
	var inward := (corners[1]-corners[0]).cross(corners[3]-corners[0]).normalized()
	var outer := PackedVector3Array()
	var mouth := PackedVector3Array()
	var throat := PackedVector3Array()
	var scale := _rng.randf_range(0.48,0.84)
	for side: int in 4:
		for part: int in 3:
			var p := corners[side].lerp(corners[(side+1)%4],part/3.0)
			var r := scale*(0.65 if part == 0 else _rng.randf_range(0.78,1.0))
			var lip := centre.lerp(p,r)
			outer.append(p)
			mouth.append(lip-inward*0.055)
			throat.append(centre.lerp(lip,0.69)+inward*0.13+Vector3.UP*0.034)
	var shade := _dark.darkened(0.79)
	for i: int in outer.size():
		var j := (i+1)%outer.size()
		var worn := tint.lerp(_calcite,0.38) if i < 3 else tint.darkened(0.16)
		_face(outer[i],outer[j],mouth[j],mouth[i],worn)
		_face(mouth[i],mouth[j],throat[j],throat[i],_dark.darkened(0.35))
		_tri(centre+inward*0.3,throat[i],throat[j],shade)


## Signed length grows the same scalloped mineral deposits either up or
## down. Keep one narrow bright facet through the changes in section.
func _flute(base: Vector3, length: float, radius: float) -> Vector3:
	var lean := Vector3(_rng.randf_range(-0.61,0.61),0,_rng.randf_range(-0.2,0.53))*radius
	var tip := base+Vector3.UP*length+lean
	var phase := _rng.randf_range(0.0,0.8)
	var slices: Array[Vector2] = [Vector2(0.0,1.23),Vector2(0.19,0.87),
		Vector2(0.38,0.58),Vector2(0.43,0.64),Vector2(0.71,0.29),Vector2(0.92,0.12)]
	var ring := PackedVector3Array()
	for k: int in slices.size():
		var section := slices[k]
		var centre := base.lerp(tip,section.x)
		var next := PackedVector3Array()
		for i: int in 8:
			var angle := phase+TAU*i/8.0
			var r := radius*section.y*(1.0 if i%2 else 0.74)
			next.append(centre+Vector3(cos(angle),0,sin(angle)*0.88)*r)
		for i: int in 8:
			var a := i if length > 0 else (i+1)%8
			var b := (i+1)%8 if length > 0 else i
			var tint := _rock.lerp(_calcite,section.x*0.79)
			if i == 1 or k == 3:
				tint = tint.lerp(_calcite,0.51)
			elif i%2 == 0:
				tint = tint.darkened(0.32)
			if k == 0:
				_tri(base,next[b],next[a],_dark)
			else:
				_face(ring[a],ring[b],next[b],next[a],tint)
			if k == slices.size()-1:
				_tri(tip,next[a],next[b],_calcite)
		ring = next
	return tip


func _face(a: Vector3, b: Vector3, c: Vector3, d: Vector3, tint: Color) -> void:
	_tri(a,b,c,tint)
	_tri(a,c,d,tint)


func _tri(a: Vector3, b: Vector3, c: Vector3, tint: Color) -> void:
	_skin.set_normal((c-a).cross(b-a).normalized())
	_skin.set_color(tint.srgb_to_linear())
	_skin.add_vertex(a)
	_skin.add_vertex(b)
	_skin.add_vertex(c)


func _finish(title: String) -> void:
	var stone := MeshInstance3D.new()
	stone.name = title
	_skin.index()
	stone.mesh = _skin.commit()
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.46
	material.set_meta("glazed",true)
	stone.material_override = material
	_root.add_child(stone)
