extends RefCounted

## Cast iron censer and bronze pill furnace. The body, ash, smoke, fire and their
## light all hang from the same staged prop, including when this room is revisited.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const Chimes = preload("res://presentation/voxel/props/voxel_chimes.gd")


## The air already driving cloth on this map. Squalls bend the smoke more at
## the top than at the mouth. An enclosed room has little draught.
class Plume extends MeshInstance3D:
	var air: VoxelAmbience
	var material: ShaderMaterial

	func _process(_delta: float) -> void:
		if not is_visible_in_tree() or not is_instance_valid(air):
			return
		material.set_shader_parameter("clock",air.clock)
		material.set_shader_parameter("wind",air.wind_heading*(0.2+air.wind_blow))


static func _body(root: Node3D, radius: float, height: float, rows: Array) -> void:
	var lathe := Chimes.Turning.new()
	var start: Array = rows[0]
	for i: int in range(1,rows.size()):
		var end: Array = rows[i]
		var y: float = height*float(start[0])
		lathe.course(Vector3.UP*y,radius*float(start[1]),radius*float(end[1]),height*float(end[0])-y,Color(String(end[2])),16)
		start = end
	var skin := MeshInstance3D.new()
	skin.mesh = lathe.mesh()
	var finish := StandardMaterial3D.new()
	finish.vertex_color_use_as_albedo = true
	finish.roughness = 0.56
	finish.metallic = 0.27
	skin.material_override = finish
	root.add_child(skin)


static func _feet(s: Shapes, parent: Node3D, radius: float, height: float, foot: String, band: String) -> void:
	for i: int in 3:
		var angle: float = TAU*i/3.0+PI
		var at := Vector3(sin(angle),0,cos(angle))*radius
		s.tilted_box(parent,at*0.64+Vector3.UP*height*0.5,Vector3(0.14,height,0.15),foot,Vector3(-0.22,angle,0))
		s.tilted_box(parent,at*0.71+Vector3.UP*0.062,Vector3(0.21,0.124,0.22),band,Vector3(0,angle,0))
		s.tilted_box(parent,at*0.58+Vector3.UP*height*0.79,Vector3(0.2,0.09,0.22),band,Vector3(0,angle,0))


## Old brass strips let into the paving. The worn segments and broken lines
## stay in the stone when the bowl is overturned or the fire dies.
static func _inlay(s: Shapes, root: Node3D, radius: float) -> void:
	var rng := Shapes.spot_rng(root.position,37)
	var brass := ["846242","ab8151","73614b","66513d","a47d4d"]
	for i: int in 48:
		var angle: float = TAU*i/48
		var outward := Vector3(sin(angle),0,cos(angle))
		var turn := Vector3(0,angle,0)
		for size: float in [0.68,0.94,1.0]:
			if rng.randf()<0.09:
				continue
			var r := radius*size
			var length := r*TAU/48.0*rng.randf_range(0.76,0.99)
			s.tilted_box(root,outward*r+Vector3.UP*0.072,Vector3(length,0.012,0.042 if size==1.0 else 0.025),brass[rng.randi()%5],turn)
		if i%6:
			continue
		var tangent := Vector3(outward.z,0,-outward.x)
		for line: int in 3:
			var at := outward*radius*(0.74+line*0.073)+Vector3.UP*0.073
			var hue: String = brass[rng.randi()%3]
			if [7,3,5,1,0,4,2,6][i/6] & (1 << line):
				s.tilted_box(root,at,Vector3(radius*0.26,0.012,0.05),hue,turn)
			else:
				for side: float in [-1.0,1.0]:
					s.tilted_box(root,at+tangent*(side*radius*0.081),Vector3(radius*0.098,0.012,0.05),hue,turn)


## A waist-high iron bowl. The row of figures holding hands is cast into
## the band. Black grounds smoulder in the mouth instead of incense sticks.
static func censer(s: Shapes, root: Node3D, air: VoxelAmbience, data: Dictionary, width: float) -> void:
	var fallen: bool = data.get("fallen",false)
	var lit: bool = data.get("lit",false) and not fallen
	var radius: float = width*0.42
	var iron: String = String(data.get("bronze","393b43"))
	var edge := "9f704c"
	_inlay(s,root,width*1.27)
	var body := Node3D.new()
	root.add_child(body)
	if fallen:
		body.rotation.x = PI/2
		body.position = Vector3(0,radius+0.03,-0.48)
		_spill(s,root)
	_feet(s,body,radius,0.48,iron,edge)
	_body(body,radius,1.0,[
		[0.32,0],[0.34,0.59,"201d22"],[0.4,0.74,edge],[0.53,0.94,iron],[0.59,0.96,edge],
		[0.83,0.96,"2c2c37"],[0.87,0.99,edge],[0.93,0.94,iron],[0.956,1.05,edge],
		[1.0,1.05,"675044"],[1.0,0.86,"c69671"],[0.91,0.82,"221f24"],
		[0.905,0, "19191e" if lit else "888683"]])
	for side: float in [-1.0,1.0]:
		for z: float in [-0.13,0.13]:
			s.tilted_box(body,Vector3(side*radius,1.052,z),Vector3(0.07,0.25,0.065),iron,Vector3(0,0,-0.32*side))
		s.box(body,Vector3(side*(radius+0.044),1.17,0),Vector3(0.09,0.075,0.32),edge)
	var patina := ["af7045","946446","bb8764","6f5040"]
	for i: int in 16:
		var angle: float = (i+0.5)*TAU/16
		var at := Vector3(sin(angle),0,cos(angle))*radius*0.94
		var shade: String = patina[(i*7)%4]
		s.tilted_box(body,at+Vector3.UP*0.749,Vector3(0.38*radius,0.043,0.044),shade,Vector3(0,angle,0))
		s.tilted_box(body,at+Vector3.UP*0.72,Vector3(0.077,0.142,0.058),shade,Vector3(0,angle,0))
		for side: float in [-1.0,1.0]:
			var foot := Vector3(side*0.052,0.64,0).rotated(Vector3.UP,angle)
			s.tilted_box(body,at+foot,Vector3(0.048,0.092,0.055),shade,Vector3(0,angle,side*0.42))
	if fallen:
		return
	var rng := Shapes.spot_rng(root.position,42)
	for i: int in 43:
		var at := Vector3(0,0.921,radius*rng.randf_range(0.06,0.74)).rotated(Vector3.UP,i*2.4)
		var ember: bool = lit and i%6==2
		var hue := "35303a" if lit else "8e8982"
		s.shard(body,at,Vector3(0.09,0.052,0.081)*(0.55 if ember else 1.0),"5d7892:glow" if ember else hue,i%4,i)
	if lit:
		var draught: float = float(data.get("draught",1.0))
		_stream(body,air,Vector3.UP*0.94,Color(String(data.get("smoke","a6d6dd"))),draught)
		_light(body,Vector3.UP*1.33,Color("8d89d2"),5.8,0.52,1.26)


## The open 方鼎 is cast in steps. The recesses keep their verdigris while
## hands have polished the lip, the masks and the beasts on the two handles.
static func open_bowl(s: Shapes, root: Node3D, air: VoxelAmbience, data: Dictionary, width: float) -> void:
	var colors: Array = data.get("colors",["31564e","be8546","312c29"])
	var patina := String(colors[0])
	var brass := String(colors[1])
	var dark := String(colors[2])
	var saved := s.frame
	var frame := saved.scaled_local(Vector3(width*0.5,1.0,width*0.5))
	if data.get("trigrams",false):
		_inlaid_stones(s,root,frame)
	s.frame = frame
	s.box(root,Vector3(0,0.072,0),Vector3(1.96,0.144,1.96),String(data.get("base","97948b")))
	s.box(root,Vector3(0,0.17,0),Vector3(1.78,0.06,1.78),"625b53")
	s.box(root,Vector3(0,0.229,0),Vector3(1.86,0.065,1.86),"bdb6a4")
	for x: float in [-0.47,0.47]:
		for z: float in [-0.47,0.47]:
			var foot := Vector3(x,0,z)
			s.box(root,foot+Vector3.UP*0.314,Vector3(0.25,0.115,0.25),dark)
			s.box(root,foot+Vector3.UP*0.464,Vector3(0.145,0.23,0.145),patina)
			s.box(root,foot+Vector3.UP*0.545,Vector3(0.207,0.071,0.207),brass)
			for toe: int in range(-1,2):
				s.box(root,foot+Vector3(0.073*toe,0.3,signf(z)*0.13),Vector3(0.057,0.08,0.074),brass)
	# A clipped corner on each course gives a blocky, swelling belly.
	for row: Array in [
			[0.599,0.606,0.095,dark],[0.693,0.685,0.104,patina],[0.765,0.744,0.055,brass],
			[0.934,0.731,0.302,patina],[1.087,0.747,0.047,brass],[1.158,0.688,0.129,dark],
			[1.243,0.753,0.065,patina],[1.299,0.762,0.063,brass+":gloss"],[1.336,0.673,0.044,dark]]:
		var y: float = row[0]
		var r: float = row[1]
		s.box(root,Vector3(0,y,0),Vector3(2*r-0.28,row[2],2*r),row[3])
		for side: float in [-1.0,1.0]:
			s.box(root,Vector3(side*(r-0.07),y,0),Vector3(0.14,row[2],2*r-0.28),row[3])
	for face: int in 4:
		s.frame = frame*Transform3D(Basis(Vector3.UP,face*PI/2),Vector3.ZERO)
		s.box(root,Vector3(0,0.923,0.739),Vector3(0.091,0.245,0.095),brass)
		for side: float in [-1.0,1.0]:
			s.box(root,Vector3(side*0.19,0.999,0.742),Vector3(0.258,0.061,0.057),brass)
			s.box(root,Vector3(side*0.161,0.909,0.74),Vector3(0.119,0.099,0.071),dark)
			s.box(root,Vector3(side*0.152,0.925,0.777),Vector3(0.062,0.058,0.023),"f2c772")
			s.box(root,Vector3(side*0.31,0.9,0.749),Vector3(0.066,0.174,0.068),brass)
			s.box(root,Vector3(side*0.435,0.835,0.741),Vector3(0.194,0.049,0.061),brass)
			s.box(root,Vector3(side*0.517,0.921,0.741),Vector3(0.06,0.161,0.057),brass)
	s.frame = frame
	for side: float in [-1.0,1.0]:
		s.box(root,Vector3(side*0.813,1.062,0),Vector3(0.24,0.137,0.159),brass)
		s.box(root,Vector3(side*0.919,1.262,0),Vector3(0.111,0.426,0.136),patina)
		s.box(root,Vector3(side*0.855,1.496,0),Vector3(0.241,0.17,0.239),brass)
		s.box(root,Vector3(side*0.711,1.457,0),Vector3(0.112,0.096,0.17),patina)
		for z: float in [-1.0,1.0]:
			s.box(root,Vector3(side*0.903,1.628,z*0.077),Vector3(0.082,0.159,0.07),dark)
			s.box(root,Vector3(side*0.8,1.534,z*0.117),Vector3(0.073,0.061,0.04),dark)
	s.box(root,Vector3(0,1.353,0),Vector3(1.10,0.034,1.10),"988576")
	var rng := Shapes.spot_rng(root.position,68)
	for i: int in 46:
		var at := Vector3(rng.randf_range(-0.48,0.48),1.377,rng.randf_range(-0.48,0.48))
		s.box(root,at,Vector3(0.095,rng.randf_range(0.03,0.082),0.081),["55413c","cebaa1","a49381","752e26","ff6523:glow"][i%5])
	for i: int in 7:
		var top: float = [1.96,2.04,1.89,1.48,1.53,1.57,1.46][i]
		var at := Vector3((i-1)*0.207,0,0) if i<3 else Vector3((i-4.5)*0.21,0,0.236)
		s.box(root,at+Vector3.UP*((1.35+top)*0.5),Vector3(0.055,top-1.35,0.055),"ac3923" if i<3 else dark)
		if i<3:
			s.box(root,at+Vector3.UP*(top+0.025),Vector3(0.063,0.058,0.063),"ff6421:glow")
			s.box(root,at+Vector3.UP*(top+0.073),Vector3(0.052,0.054,0.052),"e6d4bc")
	s.frame = saved
	if air != null:
		var smoke := String(data.get("smoke","e1dfd6"))
		_stream(root,air,Vector3.UP*2.02,Color(smoke),0.52)
		air.smoke(root,Vector3.UP*2.1,smoke,5,0.084)


## An octagonal surround inlaid flush with the paving. Later Heaven order clockwise
## from north, each bit a solid (1) or broken (0) line, innermost first.
static func _inlaid_stones(s: Shapes, root: Node3D, frame: Transform3D) -> void:
	const SIGNS := [2,4,1,6,5,0,3,7]
	for i: int in 8:
		s.frame = frame.rotated_local(Vector3.UP,-i*TAU/8.0)
		var slate: String = ["71776d","767a72","6b7572","737c7a","797b72"][i%5]
		for row: int in 4:
			var radius := 1.40+row*0.20
			s.box(root,Vector3(0,0.047,-radius),Vector3((radius-0.1)*0.827,0.094,0.198),slate)
		for edge: float in [1.355,2.05]:
			s.box(root,Vector3(0,0.098,-edge),Vector3(0.8*edge,0.016,0.054),"c7ac70")
		for line: int in 3:
			var p := Vector3(0,0.1,-1.52-0.173*line)
			if SIGNS[i] & (1<<line):
				s.box(root,p,Vector3(0.74,0.019,0.104),"ddd5be")
			else:
				for side: float in [-1.0,1.0]:
					s.box(root,p+Vector3.RIGHT*side*0.22,Vector3(0.30,0.019,0.104),"ddd5be")


## A cast bowl with just the rubbed high points still yellow. The sand has
## settled around the ends of long-dead sticks. One handle has snapped off.
static func cold_bowl(s: Shapes, root: Node3D, width: float, patina: String) -> void:
	var radius := width*0.40
	var brass := "ae783d"
	_feet(s,root,radius,0.37,"534032",patina)
	_body(root,radius,0.77,[
		[0.30,0],[0.32,0.58,"3e3526"],[0.42,0.85,patina],[0.51,0.94,brass],
		[0.72,1.0,patina],[0.82,0.89,"675335"],[0.87,0.81,patina],[0.92,0.91,"785439"],
		[0.99,0.93,patina],[1.0,0.76,"c1955b"],[0.90,0.69,"3d3328"],[0.91,0.01,"a2957a"]])
	for i: int in 12:
		var angle := (i+0.5)*TAU/12.0
		var at := Vector3(sin(angle),0,cos(angle))*radius*0.965
		s.tilted_box(root,at+Vector3.UP*0.472,Vector3(0.089,0.097,0.052),brass if i%3 else "486256",Vector3(0,angle,PI/4.0))
	for side: float in [-1.0,1.0]:
		var height := 0.23 if side<0.0 else 0.079
		for z: float in [-0.115,0.115]:
			s.tilted_box(root,Vector3(side*radius*0.87,0.708+height*0.5,z),Vector3(0.066,height,0.059),patina,Vector3(0,0,-0.33*side))
		if side<0.0:
			s.box(root,Vector3(-radius*0.96,0.925,0),Vector3(0.083,0.066,0.30),brass)
	for i: int in 7:
		var tip := Vector3((i-3)*radius*0.14,0.733,sin(i*1.8)*radius*0.31)
		var tilt := Vector3(0.2*sin(i),0.0,0.25*(i-3))
		s.tilted_box(root,tip,Vector3(0.024,0.12+0.071*(i%3),0.024),"50281c",tilt)
	for i: int in 21:
		var at := Vector3(0,0.703,radius*0.13*sqrt(i)).rotated(Vector3.UP,i*2.4)
		s.shard(root,at,Vector3(0.078,0.042,0.074),["c0af87","827563","45372c"][i%3],i)


## Fire runs under the tripod. Grey smoke curls out on its lee side while
## pale steam lifts off the moving surface of the soup.
static func simmer(s: Shapes, root: Node3D, air: VoxelAmbience, width: float, reach: float) -> void:
	var radius := width*0.334
	for i: int in 3:
		var angle := TAU*i/3.0
		var leg := Vector3(sin(angle),0.0,cos(angle))*radius
		s.tilted_box(root,leg+Vector3.UP*0.38,Vector3(0.058,0.78,0.063),"29211c",Vector3(-0.28,angle,0))
	_body(root,radius,1.0,[
		[0.54,0],[0.55,0.45,"282321"],[0.66,0.84,"352c26"],[0.79,0.98,"43372f"],
		[0.84,1.0,"655044"],[0.87,1.04,"393330"],[0.88,0.89,"988068"],
		[0.827,0.84,"241e1b"],[0.826,0.01,"a65a27"]])
	for side: float in [-1.0,1.0]:
		s.box(root,Vector3(side*radius*1.11,0.835,0),Vector3(radius*0.4,0.059,0.165),"423834")
	for i: int in 7:
		var p := Vector3(radius*(0.46+0.11*(i%3)),0.825,0).rotated(Vector3.UP,2.40*i)
		var bite := Node3D.new()
		bite.position = p
		root.add_child(bite)
		s.shard(bite,Vector3.ZERO,Vector3(0.105,0.07,0.089),["e8c180","ad4d27","9e9b53"][i%3],i)
		if air != null:
			air.bob(bite,i*0.83,0.019,0.12)
	_stream(root,air,Vector3.UP*0.166,Color("ff4921"),0.0,Color("ffd270"))
	_stream(root,air,Vector3(-0.17,0.46,-0.17),Color("8c7972"),0.54)
	var vapour := MeshInstance3D.new()
	var sheet := QuadMesh.new()
	sheet.size = Vector2(width*1.3,1.77)
	vapour.mesh = sheet
	vapour.position.y = 0.84+sheet.size.y*0.5
	var steam := ShaderMaterial.new()
	steam.shader = preload("res://presentation/voxel/shaders/steam.gdshader")
	vapour.material_override = steam
	vapour.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(vapour)
	_light(root,Vector3(0,0.52,radius*0.88),Color("ff953f"),reach,0.91,2.36)


## Ash scattered over the slabs beyond the lip, two scuffed boot prints through it.
static func _spill(s: Shapes, root: Node3D) -> void:
	var rng := Shapes.spot_rng(root.position)
	for i: int in 80:
		var r := rng.randf_range(0.02,0.79)
		var point := Vector3(0,0.082,0.53)+Vector3(r,0,0).rotated(Vector3.UP,rng.randf_range(-PI,0.38))
		s.shard(root,point,Vector3(0.17,0.032,0.21)*(1.3-r),["817f7f","aba392","655c61"][i%3],i%6,i)
	for i: int in 2:
		var at := Vector3(-0.16+0.33*i,0.11,0.75+0.24*i)
		s.tilted_box(root,at,Vector3(0.115,0.014,0.18),"403a3d",Vector3(0,0.43,0))
		s.tilted_box(root,at+Vector3(0.056,0.0,0.124),Vector3(0.101,0.016,0.07),"403a3d",Vector3(0,0.43,0))


## Soot-dark tripod with a verdigris rib between each pair of rubbed brass
## bands. All the cold blue fire is at the mouth, the pills on the tray are black.
static func furnace(s: Shapes, root: Node3D, air: VoxelAmbience, data: Dictionary, width: float) -> void:
	var colors: Array = data.get("colors",["5d4f40","937450","282329","d5a364"])
	var shell: String = colors[0]
	var lip: String = colors[3]
	var soot: String = colors[2]
	var height: float = float(data.get("height",2.6))
	var radius: float = width*0.43
	var lit: bool = data.get("lit",true)
	var flame: String = String(data.get("flame","3a88ca"))
	var tip: String = String(data.get("flame_tip","94f2f6"))
	_feet(s,root,radius,height*0.29,soot,lip)
	_inlay(s,root,width*1.38)
	_body(root,radius,height,[
		[0.18,0],[0.2,0.63,soot],[0.24,0.84,shell],[0.27,0.87,lip],[0.36,0.98,shell],
		[0.57,1.0,soot],[0.61,1.03,lip],[0.64,1.02,shell],[0.66,1.05,colors[1]],
		[0.73,0.77,soot],[0.75,0.81,lip],[0.775,0.86,shell],[0.82,0.7,colors[1]],
		[0.84,0.72,lip],[0.91,0.27,shell],[0.925,0.31,lip],[0.94,0.125,soot],
		[0.97,0.17,lip],[1.0,0.01,colors[1]]])
	for i: int in 16:
		var angle: float = (i+0.5)*TAU/16
		var out := Vector3(sin(angle),0,cos(angle))
		var rib := Vector3(0,angle,0.0)
		if out.z<0.81:
			s.tilted_box(root,out*radius*0.97+Vector3.UP*height*0.438,Vector3(0.074,height*0.31,0.073),colors[1],rib)
			s.tilted_box(root,out*radius+Vector3.UP*height*0.44,Vector3(0.15,0.15,0.071),"54877b",Vector3(0,angle,PI/4))
		s.tilted_box(root,out*radius*0.575+Vector3.UP*height*0.862,Vector3(0.05,0.066,radius*0.43),shell,Vector3(0.481,angle,0))
		# The iron edge of each vent casts a shadow on the shoulder.
		s.tilted_box(root,out*radius*0.917+Vector3.UP*height*0.691,Vector3(0.118,0.146,0.056),"242126",Vector3(0.84,angle,0))
		s.tilted_box(root,out*radius*0.929+Vector3.UP*height*0.715,Vector3(0.172,0.044,0.078),"806544",Vector3(0.84,angle,0))
		s.tilted_box(root,out*radius*1.03+Vector3.UP*height*0.628,Vector3(0.06,0.07,0.062),lip,rib)
	for side: float in [-1.0,1.0]:
		s.box(root,Vector3(side*radius*1.16,height*0.66,0),Vector3(0.094,0.63,0.17),shell)
		for y: float in [-0.28,0.28]:
			s.box(root,Vector3(side*radius*0.95,height*0.66+y,0),Vector3(radius*0.56,0.09,0.182),lip)
	var opening := Vector3(0,height*0.4,radius)
	s.box(root,opening,Vector3(0.76,0.83,0.145),"121116")
	for side: float in [-1.0,1.0]:
		s.box(root,opening+Vector3(0.39*side,-0.015,0.004),Vector3(0.089,0.71,0.32),lip)
		s.tilted_box(root,opening+Vector3(0.29*side,0.354,0.06),Vector3(0.29,0.12,0.23),colors[1],Vector3(0,0,-side*0.72))
	s.box(root,opening+Vector3(0,0.438,0.014),Vector3(0.46,0.11,0.36),lip)
	s.box(root,opening+Vector3(0,-0.377,0.143),Vector3(0.91,0.093,0.53),colors[1])
	s.box(root,opening+Vector3(0,-0.314,0.137),Vector3(0.68,0.046,0.35),flame+":glow" if lit else "a09c99")
	for i: int in 7:
		s.shard(root,opening+Vector3((i-3)*0.08,-0.276,0.34+i%2*0.032),Vector3.ONE*0.082,"1e1922",i%6)
	if lit:
		_stream(root,air,opening+Vector3(0,-0.316,0.18),Color(flame),0.0,Color(tip))
		_light(root,opening+Vector3(0,0,0.44),Color(flame).lightened(0.17),float(data.get("range",7.0)),2.1,3.0)


static func _light(root: Node3D, at: Vector3, color: Color, reach: float, day: float, night: float) -> void:
	var lamp := OmniLight3D.new()
	lamp.light_color = color
	lamp.position = at
	lamp.omni_range = reach
	lamp.set_meta("day_energy",day)
	lamp.set_meta("night_energy",night)
	lamp.set_meta("flicker",0.21)
	root.add_child(lamp)


## A handful of streams rising at different rates from the same bed. Their
## curling backs and the spaces between them are shaped in the vertex shader.
static func _stream(root: Node3D, air: VoxelAmbience, at: Vector3, tint: Color, draught: float, tip: Color = Color.TRANSPARENT) -> void:
	var skin := SurfaceTool.new()
	skin.begin(Mesh.PRIMITIVE_TRIANGLES)
	var fire: bool = tip.a>0.0
	for i: int in 5:
		var angle: float = i*2.4
		var foot := Vector3((i-2)*0.125 if fire else cos(angle)*0.2,0,sin(angle)*0.07)
		for segment: int in 48:
			for k: int in [0,1,2,0,2,3]:
				var v: float = (segment+int(k>=2))/48.0
				skin.set_uv(Vector2(1.0 if k in [1,2] else 0.0,v))
				skin.set_uv2(Vector2(angle,0))
				skin.add_vertex(foot+Vector3.UP*v)
	var veil := Plume.new()
	veil.air = air
	veil.mesh = skin.commit()
	veil.material = ShaderMaterial.new()
	veil.material.shader = preload("res://presentation/voxel/shaders/plume.gdshader")
	veil.material.set_shader_parameter("tint",tint)
	veil.material.set_shader_parameter("tip",tip)
	veil.material.set_shader_parameter("draught",draught)
	veil.material_override = veil.material
	veil.position = at
	veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	veil.extra_cull_margin = 5.0
	root.add_child(veil)
