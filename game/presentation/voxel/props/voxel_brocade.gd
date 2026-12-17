extends RefCounted

## The long cloth of a hanging standard. A row hangs from the row above it;
## the shaft and the upper edge never move. The threads share one vertex-tinted
## batch, so the same reveal as the pole can open in front of a walker.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const ROWS := 40
const COLS := 15
## A dark three-legged bird within a red sun on a pale field.
const SUNBIRD: Array[String] = [
	"....ooo....", "..ooooooo..", ".ooo###ooo.", ".oooo##ooo.",
	"#oooo#oooo#", "##oo###oo##", "###########", "o#########o",
	"oo#######oo", "oooo###oooo", "ooo#o#o#ooo", "oo#oo#oo#oo",
	".##oo##o##.", ".oooo#oooo.", "..ooooooo..", "....ooo...."
]
## Traces of three worn seals, deliberately not legible.
const STITCHES: Array[String] = [
	"...###...", "..#...#..", ".#.###.#.", "#.#...#.#", "#.##..#.#",
	"#...###.#", ".##....#.", "...####..", ".........", "....#....",
	".#######.", ".#..#..#.", "..#####..", "....#....", ".##.#.##.",
	".#..#..#.", "..#####..", ".........", "...###...", ".#..#..#.",
	"###.#.###", "..#####..", "....#....", "..#####..", ".#.....#.",
	".#.###.#.", "...#.#..."
]

static func hang(s: Shapes, root: Node3D, wind: VoxelAmbience, look: Dictionary) -> void:
	var w := float(look["brocade_width"])
	var h := float(look.get("height",3.4))
	var cloth := String(look.get("cloth","241e2a"))
	var trim := String(look.get("trim","91392d"))
	var wood := String(look.get("pole","372421"))
	var vary := Shapes.spot_rng(root.position,53)
	var brass := "a57842"
	if look.get("fallen",false):
		# A snapped standard and its crumpled hem over the original foot.
		s.box(root,Vector3(0,0.10,0),Vector3(0.48,0.20,0.48),"605554")
		s.box(root,Vector3(0,0.23,0),Vector3(0.13,0.37,0.13),wood)
		for i: int in 8:
			var fold := Vector3(vary.randf_range(-0.24,0.24),0.15+0.033*i,vary.randf_range(-0.23,0.23))
			var turn := Vector3(0.13,vary.randf_range(-0.64,0.64),vary.randf_range(-0.3,0.3))
			s.tilted_box(root,fold,Vector3(w*0.67,0.105,0.34),trim if i%4==0 else cloth,turn)
		s.tilted_box(root,Vector3(0,0.28,0.25),Vector3(w,0.08,0.08),wood,Vector3(0,-0.28,-0.31))
		return
	if not look.get("wall_mounted",false):
		s.box(root,Vector3(0,0.10,0),Vector3(0.48,0.2,0.48),"605554")
		s.box(root,Vector3(0,0.24,0),Vector3(0.37,0.12,0.37),"373338")
		s.box(root,Vector3(0,h*0.5,0),Vector3(0.113,h,0.113),wood)
		for y: float in [0.41,0.53,h-0.42,h-0.14,h]:
			s.box(root,Vector3(0,y,0),Vector3(0.16,0.062,0.16),brass)
		s.tilted_box(root,Vector3(0,h+0.10,0),Vector3(0.13,0.13,0.13),brass,Vector3(0,0,PI/4))
	var beam := Vector3(0,h-0.28,0.17)
	s.box(root,beam,Vector3(w+0.29,0.092,0.105),wood)
	s.box(root,beam+Vector3(0,0,-0.075),Vector3(0.16,0.13,0.23),brass)
	for side: int in [-1,1]:
		s.box(root,beam+Vector3(side*(w*0.5+0.09),0,0),Vector3(0.076,0.133,0.132),brass)
		for grip: float in [0.16,0.44]:
			s.box(root,beam+Vector3(side*w*grip,-0.035,0),Vector3(0.072,0.16,0.12),trim)
	var silk := Weave.new()
	silk.position = beam-Vector3.UP*0.09
	silk.air = wind
	silk.centre = root.position
	silk.local_wind = root.basis.transposed()
	silk.length = h-0.50
	silk.sunbird = bool(look.get("sunbird",false))
	if silk.sunbird:
		silk.length = minf(w*1.74,silk.length)
	silk.phase = vary.randf()*TAU
	silk._weave(w,Color(cloth),Color(trim),vary)
	root.add_child(silk)
	# As with flags lit by lanterns, the still silhouette keeps nearby shadow
	# maps from rebuilding on every ripple.
	var shadow := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(w, silk.length*0.85, 0.025)
	shadow.mesh = box
	shadow.position = silk.position-Vector3.UP*box.size.y*0.5
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	root.add_child(shadow)


class Weave extends MultiMeshInstance3D:
	var sunbird := false
	var air: VoxelAmbience
	var centre: Vector3
	var local_wind: Basis
	var phase: float
	var length: float
	var last := -1.0
	var cells: Array[Transform3D] = []
	var end_of_row := PackedInt32Array()
	var gilt: Dictionary[int,Color] = {}


	func _weave(w: float, silk: Color, braid: Color, vary: RandomNumberGenerator) -> void:
		var dx := w/COLS
		var dy := length/ROWS
		var body := silk.lerp(Color("394155"),0.39)
		if sunbird:
			body = silk
		var gold := Color("c18a4e")
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = BoxMesh.new()
		batch.use_colors = true
		batch.instance_count = ROWS*COLS
		var hems := PackedInt32Array()
		for col: int in COLS:
			hems.append(ROWS-vary.randi_range(0,3) if col%3==0 else ROWS-vary.randi_range(2,6))
		var torn_side := 0 if vary.randf()<0.5 else COLS-1
		var split := vary.randi_range(19,30)
		for row: int in ROWS:
			for col: int in COLS:
				if row>=hems[col] or (row>=34 and col%3==2) or (col==torn_side and abs(row-split)<2):
					continue
				var edge := mini(col,COLS-1-col)
				var tone := body
				var sigil := row>=4 and row<4+STITCHES.size() and edge>=3 and STITCHES[row-4][col-3]=="#"
				if sunbird and row>=5 and row<29 and edge>=2:
					var stitch := SUNBIRD[floori((row-5)/1.5)][col-2]
					if stitch=="#":
						tone = Color("241e25")
					elif stitch=="o":
						tone = braid
				elif not sunbird and sigil and vary.randf()>0.075:
					tone = braid.lerp(Color("bf412e"),0.22)
					gilt[cells.size()] = tone
				elif row in [1,32] or edge==0:
					tone = braid
				elif row in [0,33] or edge==2:
					tone = gold.darkened(0.34 if (row+col)%4 else 0.63)
				if row>=34:
					tone = braid if col%3==0 else silk
				var x := (col-0.5*(COLS-1))*dx
				var crease := 1.05*col+sin(row*0.15+phase)*0.43
				var fold := 0.03*sin(crease)
				var grain := Basis(Vector3.UP,-atan(0.032*cos(crease)/dx))
				var size := Vector3(dx*1.12,dy+0.005,0.024)
				cells.append(Transform3D(grain.scaled_local(size),Vector3(x,0,fold)))
				var i := cells.size()-1
				batch.set_instance_color(i,tone.darkened(vary.randf()*0.15).srgb_to_linear())
				batch.set_instance_transform(i,Transform3D(Basis.IDENTITY,Vector3.DOWN*(row+0.5)*dy)*cells[i])
			end_of_row.append(cells.size())
		batch.visible_instance_count = cells.size()
		batch.custom_aabb = AABB(Vector3(-w*0.5,-length,0),Vector3(w,length,0)).grow(0.55)
		var paint := StandardMaterial3D.new()
		paint.vertex_color_use_as_albedo = true
		material_override = paint
		multimesh = batch
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


	func _process(_delta: float) -> void:
		if not is_instance_valid(air) or not is_visible_in_tree() or not air._seen(centre,length):
			return
		# One update per 30 Hz step even when a frame is a hair short.
		var frame := roundf(air.clock*30.0)/30.0
		if frame==last:
			return
		last = frame
		var wind: Vector3 = local_wind*Vector3(air.wind_heading.x,0,air.wind_heading.y)
		var wave := sin(last*1.25-Vector2(centre.x,centre.z).dot(air.wind_heading)*0.6)
		var gust := air.wind_blow*(0.25+0.75*smoothstep(-0.3,1.0,wave))
		var batch := multimesh
		var from := Vector3.ZERO
		var i := 0
		for row: int in ROWS:
			var v := (row+1.0)/ROWS
			var angle := last*2.35+phase-v*6.0+sin(last*0.67+phase)
			var weight := v*(0.074+0.24*gust)
			var lean := Vector3(sin(angle*0.8),0,cos(angle)*0.67)*weight
			var down := Vector3.DOWN+lean+wind*(gust*0.22*v)
			var step := down.normalized()*(length/ROWS)
			step.z = clampf(step.z,-0.065-from.z,0.146-from.z)
			var twist := Basis(Vector3.UP,sin(angle)*(0.07*v+weight))
			var pose := Transform3D(Basis(Quaternion(Vector3.DOWN,step.normalized()))*twist,from+step*0.5)
			var catch_light := smoothstep(0.49,0.99,sin(angle))*(0.36+0.64*gust)
			while i<end_of_row[row]:
				batch.set_instance_transform(i,pose*cells[i])
				if gilt.has(i):
					var shine := catch_light*(0.70+cells[i].basis.x.z*8.0)
					batch.set_instance_color(i,gilt[i].lerp(Color("ffbe76"),shine).srgb_to_linear())
				i+=1
			from+=step
