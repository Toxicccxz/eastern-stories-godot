extends Node3D

## The figure on the title's trail. Designed to be seen from behind and close
## enough to pick out the wicker, the seams of the coat and the sword fittings.
const Shapes := preload("res://presentation/voxel/props/voxel_shapes.gd")
const SCARF := preload("res://presentation/title/breeze/traveler_scarf.gdshader")
const HIP := 0.833
const SHIN := 0.375
const STEP := 0.64

var _heroine: bool
var _hips := Node3D.new()
var _body := Node3D.new()
var _head := Node3D.new()
var _hair := Node3D.new()
var _coat := Node3D.new()
var _sword := Node3D.new()
var _arms: Array[Node3D] = []
var _legs: Array[Node3D] = []
var _knees: Array[Node3D] = []
var _boots: Array[Node3D] = []
var _tails: Array[ShaderMaterial] = []


func _init(heroine: bool = false) -> void:
	_heroine = heroine
	var s := Shapes.new()
	add_child(_hips)
	_hips.add_child(_body)
	_hips.add_child(_coat)
	_body.add_child(_head)
	_body.add_child(_sword)
	_head.add_child(_hair)
	if _heroine:
		_short_coat(s)
	else:
		_dress(s)
	_draw_sword(s)
	_draw_head(s)
	for side: float in [-1.0, 1.0]:
		_draw_arm(s, side)
		_draw_leg(s, side)
	s.pool_plain_colours()
	s.flush()
	_scarf_end(0.0)
	_scarf_end(1.0)
	pose(0.0, 0.5, 0.0)


func _dress(s: Shapes) -> void:
	# Belt at 0.96 m. The back of the coat opens over a longer sea-green lining.
	s.box(_body, Vector3(0, 0.24, 0), Vector3(0.315, 0.32, 0.224), "233751")
	s.box(_body, Vector3(0, 0.34, 0), Vector3(0.372, 0.13, 0.217), "304762")
	s.box(_body, Vector3(0, 0.23, 0.085), Vector3(0.23, 0.21, 0.084), "28435a")
	s.tilted_box(_body, Vector3(-0.028, 0.183, 0.125), Vector3(0.175, 0.023, 0.012), "1e344b", Vector3(0, 0, 0.134))
	s.tilted_box(_body, Vector3(-0.037, 0.302, 0.125), Vector3(0.043, 0.089, 0.014), "31536a", Vector3(0, 0, 0.18))
	for side: float in [-1.0, 1.0]:
		s.tilted_box(_body, Vector3(0.122 * side, 0.266, 0.105), Vector3(0.023, 0.256, 0.04), "182637", Vector3(0, 0, -0.18 * side))
		s.box(_body, Vector3(0.165 * side, 0.35, 0.09), Vector3(0.046, 0.116, 0.08), "28232a")
		s.box(_body, Vector3(0.165 * side, 0.37, 0.136), Vector3(0.024, 0.021, 0.01), "c19149")
	s.box(_body, Vector3(0, 0.106, 0), Vector3(0.341, 0.099, 0.269), "231c23")
	s.box(_body, Vector3(0, 0.106, 0), Vector3(0.349, 0.061, 0.28), "653921")
	s.box(_body, Vector3(-0.108, 0.103, 0.145), Vector3(0.023, 0.081, 0.017), "d4a558")
	s.box(_body, Vector3(-0.016, 0.098, 0.149), Vector3(0.062, 0.042, 0.026), "37211a")
	s.box(_body, Vector3(-0.064, 0.103, 0.141), Vector3(0.015, 0.014, 0.01), "c1864d")
	s.box(_coat, Vector3(0, -0.19, 0), Vector3(0.36, 0.52, 0.251), "192e39")
	for i: int in 7:
		var edge := float(i - 3) / 3.0
		var a := absf(edge)
		var fold := Vector3(-0.096, edge * 0.53, edge * 0.125)
		var z := 0.146 - a * a * 0.042 + (i % 2) * 0.008
		var panel: String = ["233247", "29394f", "1b2638"][i % 3]
		var hem := 0.06 * a + 0.013 * (i % 2)
		s.tilted_box(_coat, Vector3(edge * 0.185, -0.23, z), Vector3(0.088, 0.57 - hem, 0.07), "376765" if i % 2 else "427777", fold)
		s.tilted_box(_coat, Vector3(edge * 0.18, -0.159, z + 0.031), Vector3(0.077, 0.45 - hem, 0.049), panel, fold)
		s.tilted_box(_coat, Vector3(edge * 0.202, -0.377 + hem * 0.5, z + 0.058), Vector3(0.076, 0.025, 0.024), "172433", fold)
	s.tilted_box(_coat, Vector3(0.234, -0.208, 0.068), Vector3(0.068, 0.554, 0.118), "1e3145", Vector3(-0.16, 0.18, 0.38))
	# Wrap with a darker return and a knot just off the right shoulder.
	s.box(_body, Vector3(0, 0.434, 0), Vector3(0.313, 0.112, 0.311), "8e241d")
	s.tilted_box(_body, Vector3(0.005, 0.457, 0.04), Vector3(0.346, 0.061, 0.274), "bd3020", Vector3(0.03, 0, 0.106))
	s.tilted_box(_body, Vector3(0.151, 0.44, 0.101), Vector3(0.117, 0.089, 0.101), "ab2a1d", Vector3(0, 0.13, -0.19))


## Moon-white tunic and indigo sash from the character selection portrait.
func _short_coat(s: Shapes) -> void:
	s.box(_body, Vector3(0, 0.248, 0), Vector3(0.29, 0.31, 0.218), "d5e5ef")
	s.box(_body, Vector3(0, 0.345, 0), Vector3(0.342, 0.132, 0.226), "edf7fa")
	s.box(_body, Vector3(0, 0.435, 0), Vector3(0.166, 0.126, 0.142), "edb490")
	s.box(_body, Vector3(0, 0.409, 0), Vector3(0.222, 0.048, 0.202), "8293ac")
	for side: float in [-1.0, 1.0]:
		s.tilted_box(_body, Vector3(0.088 * side, 0.275, 0.103), Vector3(0.066, 0.26, 0.046), "e7f8fe", Vector3(0, 0, -0.32 * side))
		s.tilted_box(_body, Vector3(0.052 * side, 0.23, 0.119), Vector3(0.017, 0.185, 0.021), "acbfd3", Vector3(0, 0, -0.45 * side))
	s.box(_coat, Vector3(0, -0.043, 0), Vector3(0.354, 0.236, 0.243), "bfcede")
	for i: int in 7:
		var edge := float(i - 3) / 3.0
		var fold := Vector3(-0.1, edge * 0.49, edge * 0.17)
		var panel: String = ["dcebf1", "e7f8fe", "c6d7e9"][i % 3]
		var at := Vector3(edge * 0.177, -0.06, 0.142 - edge * edge * 0.032)
		s.tilted_box(_coat, at, Vector3(0.074, 0.258, 0.067), panel, fold)
		s.tilted_box(_coat, at + Vector3(0.02 * edge, -0.11, 0.045), Vector3(0.073, 0.014, 0.014), "849ab8", fold)
	s.box(_body, Vector3(0, 0.108, 0), Vector3(0.34, 0.097, 0.284), "252738")
	s.tilted_box(_body, Vector3(0, 0.112, 0), Vector3(0.351, 0.05, 0.294), "434567", Vector3(0, 0, 0.087))
	s.tilted_box(_body, Vector3(-0.117, 0.105, 0.156), Vector3(0.061, 0.066, 0.036), "272a43", Vector3(0, 0, -0.52))


func _scarf_end(tail: float) -> void:
	var mesh := PlaneMesh.new()
	mesh.orientation = PlaneMesh.FACE_Z
	mesh.subdivide_width = 41
	mesh.subdivide_depth = 6
	var mat := ShaderMaterial.new()
	mat.shader = SCARF
	mat.set_shader_parameter("tail", tail)
	_tails.append(mat)
	var end := MeshInstance3D.new()
	end.mesh = mesh
	end.material_override = mat
	if _heroine:
		# The same wind catches the two narrower ends of the hair ribbon.
		end.position = _hair.position + Vector3(0.058, 0.009 - tail * 0.023, 0.013)
		end.scale = Vector3(0.85, 0.48, 0.6)
		end.rotation.z = -0.09 - tail * 0.22
		_head.add_child(end)
	else:
		end.position = Vector3(0.154, 0.444 - tail * 0.035, 0.117 + tail * 0.055)
		_body.add_child(end)


func _draw_head(s: Shapes) -> void:
	_head.position.y = 0.48
	s.box(_head, Vector3(0, 0.092, 0), Vector3(0.291, 0.212, 0.263), "efbd9f" if _heroine else "c0754e")
	s.box(_head, Vector3(0, 0.121, 0.019), Vector3(0.319, 0.19, 0.291), "1b1619")
	for i: int in 9:
		var x := float(i - 4) * 0.037
		var z := 0.16 - absf(x) * 0.17
		s.tilted_box(_head, Vector3(x, 0.104 + sin(i * 4.3) * 0.018, z), Vector3(0.038, 0.138, 0.052), "201c1e" if i % 2 else "14151b", Vector3(-0.18, 0, x * 1.7))
	if _heroine:
		_ponytail(s)
		return
	_hair.position = Vector3(-0.028, 0.112, 0.179)
	s.box(_hair, Vector3.ZERO, Vector3(0.064, 0.048, 0.062), "684125")
	s.box(_hair, Vector3(0, -0.112, 0.021), Vector3(0.072, 0.202, 0.072), "191921")
	s.tilted_box(_hair, Vector3(0.023, -0.141, 0.049), Vector3(0.037, 0.241, 0.034), "23242c", Vector3(-0.04, 0, 0.12))
	s.tilted_box(_hair, Vector3(-0.026, -0.144, 0.048), Vector3(0.039, 0.174, 0.03), "12161c", Vector3(-0.12, 0, -0.16))
	# Graduated wicker rings, bound at the brim and laced across the crown.
	var straw: Array[String] = ["b37b42", "cc9147", "ab692e", "b6773d", "d5984c"]
	for i: int in 8:
		var radius := 0.398 - 0.05 * i
		var h := 0.273 + 0.031 * i
		var count := 32 if i < 5 else 16
		for j: int in count:
			var angle := TAU * j / count
			var radial := Vector3(sin(angle), 0, cos(angle))
			var pos := radial * radius + Vector3.UP * h
			var width := (radius + 0.031) * tan(PI / count) * 2.0
			# Dry straw catches the light on the shoulder of the hat.
			var reed := Color(straw[(j * 3 + i) % 5])
			var lit := smoothstep(0.05, 0.99, -radial.x)
			reed = reed.darkened(0.19 * maxf(0.0, radial.x)).lerp(Color("ffe6a1"), lit * 0.87)
			s.tilted_box(_head, pos, Vector3(width, 0.036, 0.062), reed.to_html(false), Vector3(0.25, angle, 0))
			if i == 0:
				s.tilted_box(_head, pos + Vector3.DOWN * 0.018, Vector3(width, 0.022, 0.064), "895025", Vector3(0, angle, 0))
	for i: int in 16:
		var angle := TAU * i / 16.0
		var radial := Vector3(sin(angle), 0, cos(angle))
		s.tilted_box(_head, radial * 0.239 + Vector3.UP * 0.395, Vector3(0.012, 0.014, 0.455), "fff2b7" if radial.x < -0.97 else "764218", Vector3(0.55, angle, 0))
	s.box(_head, Vector3(0, 0.496, 0), Vector3(0.087, 0.044, 0.087), "c08b43")
	s.box(_head, Vector3(-0.036, 0.512, 0), Vector3(0.022, 0.021, 0.088), "fff0ac")


func _ponytail(s: Shapes) -> void:
	s.box(_head, Vector3(0, 0.207, 0.02), Vector3(0.27, 0.082, 0.248), "201e27")
	s.box(_head, Vector3(0, 0.25, 0.062), Vector3(0.18, 0.064, 0.172), "292939")
	_hair.position = Vector3(0, 0.287, 0.124)
	s.tilted_box(_head, _hair.position, Vector3(0.163, 0.061, 0.134), "aa2120", Vector3(-0.31, 0, 0.07))
	s.box(_head, _hair.position + Vector3(0.082, 0, 0.021), Vector3(0.053, 0.061, 0.07), "e34a2e")
	s.tilted_box(_hair, Vector3(0, 0.064, 0.05), Vector3(0.148, 0.112, 0.165), "201e27", Vector3(-0.23, 0, 0))
	# Stagger the locks both in depth and length so they fan out below the tie.
	for i: int in 5:
		var edge := float(i - 2) * 0.5
		var tint: String = ["302f42", "201e27", "272635", "181823", "242435"][i]
		var length := 0.44 - edge * edge * 0.11 + (i % 2) * 0.041
		var x := edge * 0.035
		s.tilted_box(_hair, Vector3(x, 0.019, 0.125), Vector3(0.039, 0.122, 0.15), tint, Vector3(0.63, 0, 0))
		s.tilted_box(_hair, Vector3(x, 0.014 - length * 0.5, 0.202 - edge * edge * 0.029), Vector3(0.041, length, 0.071), tint, Vector3(-0.19, 0, edge * 0.078))


func _draw_sword(s: Shapes) -> void:
	_sword.position = Vector3(0.055, 0.012, 0.232)
	s.box(_sword, Vector3(-0.304, 0, 0), Vector3(0.61, 0.064, 0.047), "2b2735" if _heroine else "442921")
	s.box(_sword, Vector3(-0.304, 0.023, 0.024), Vector3(0.594, 0.008, 0.005), "b57d54")
	s.box(_sword, Vector3(0.124, 0, 0), Vector3(0.235, 0.037, 0.035), "6a4126")
	for i: int in 7:
		s.tilted_box(_sword, Vector3(0.052 + i * 0.024, 0, 0), Vector3(0.009, 0.047, 0.044), "2d2321", Vector3(0, 0, -0.23))
	for x: float in [-0.609, -0.052, 0.221]:
		s.box(_sword, Vector3(x, 0, 0), Vector3(0.042, 0.07, 0.055), "df9a35")
		s.box(_sword, Vector3(x + 0.009, 0, 0), Vector3(0.008, 0.075, 0.059), "ffdc7c")
	s.box(_sword, Vector3.ZERO, Vector3(0.034, 0.137, 0.069), "efb450")
	s.box(_sword, Vector3(0, 0, 0.037), Vector3(0.015, 0.106, 0.01), "976023")


func _draw_arm(s: Shapes, side: float) -> void:
	var arm := Node3D.new()
	_arms.append(arm)
	_body.add_child(arm)
	arm.position = Vector3(side * 0.183, 0.342, 0)
	if _heroine:
		s.box(arm, Vector3(0, -0.243, 0), Vector3(0.081, 0.447, 0.112), "efbd9f")
		s.box(arm, Vector3(-0.037 * side, -0.407, -0.044), Vector3(0.03, 0.051, 0.04), "f5d4c0")
		s.box(arm, Vector3(0, -0.07, 0), Vector3(0.113, 0.218, 0.165), "e7f8fe")
		s.box(arm, Vector3(0, -0.159, 0), Vector3(0.131, 0.045, 0.179), "b0c4d4")
		s.box(arm, Vector3(0, -0.309, 0), Vector3(0.097, 0.155, 0.137), "2b2735")
		for i: int in 3:
			s.tilted_box(arm, Vector3(0, -0.255 - 0.053 * i, 0), Vector3(0.106, 0.021, 0.143), "48465c", Vector3(0, 0, side * 0.14))
		return
	s.box(arm, Vector3(0, -0.113, 0), Vector3(0.119, 0.282, 0.171), "2d4c60")
	s.tilted_box(arm, Vector3(0.016 * side, -0.003, 0), Vector3(0.109, 0.064, 0.181), "35536a", Vector3(0.0, 0, -side * 0.25))
	if side < 0:
		s.box(arm, Vector3(-0.058, -0.089, 0.066), Vector3(0.015, 0.159, 0.041), "85a8ab")
	s.box(arm, Vector3(0, -0.181, 0.069), Vector3(0.117, 0.137, 0.053), "243e52")
	s.box(arm, Vector3(0, -0.229, 0), Vector3(0.142, 0.074, 0.201), "172739")
	s.box(arm, Vector3(0, -0.251, 0), Vector3(0.14, 0.037, 0.203), "30505a")
	s.box(arm, Vector3(0, -0.322, 0), Vector3(0.093, 0.123, 0.127), "d0cfb1" if side < 0 else "233b47")
	s.box(arm, Vector3(0, -0.369, 0), Vector3(0.1, 0.022, 0.132), "413128")
	s.box(arm, Vector3(0, -0.425, -0.012), Vector3(0.07, 0.094, 0.103), "c87954")
	s.box(arm, Vector3(-0.034 * side, -0.413, -0.051), Vector3(0.035, 0.05, 0.041), "eba771")


func _draw_leg(s: Shapes, side: float) -> void:
	var thigh := Node3D.new()
	var knee := Node3D.new()
	var boot := Node3D.new()
	_legs.append(thigh)
	_knees.append(knee)
	_boots.append(boot)
	_hips.add_child(thigh)
	thigh.position.x = side * 0.125
	thigh.add_child(knee)
	knee.position.y = -SHIN
	knee.add_child(boot)
	boot.position.y = -SHIN
	# Turn the toes out about the sole's normal, after cancelling the shin's pitch.
	boot.rotation_order = EULER_ORDER_XYZ
	boot.rotation.y = -side * 0.09
	s.box(thigh, Vector3(0, -0.194, 0), Vector3(0.139, 0.417, 0.18), "3f4063" if _heroine else "172339")
	s.box(knee, Vector3(0, -0.084, 0), Vector3(0.158, 0.205, 0.176), "373958" if _heroine else "202c40")
	s.tilted_box(knee, Vector3(0, -0.124, 0.006), Vector3(0.174, 0.069, 0.198), "192233", Vector3(0.08, 0.06, -side * 0.139))
	s.box(knee, Vector3(0, -0.205, 0), Vector3(0.123, 0.084, 0.144), "bdb8ab")
	s.box(knee, Vector3(0, -0.294, 0), Vector3(0.114, 0.168, 0.139), "52382b")
	for i: int in 3:
		s.tilted_box(knee, Vector3(0, -0.238 - 0.055 * i, 0), Vector3(0.122, 0.026, 0.149), "32211c", Vector3(0, 0, side * (0.072 - 0.085 * i)))
	s.box(boot, Vector3(0, -0.037, -0.038), Vector3(0.131, 0.096, 0.241), "473029")
	s.box(boot, Vector3(0, -0.084, -0.038), Vector3(0.138, 0.032, 0.246), "1b181a")


## The trail and the feet share a distance in metres. One full gait cycle
## takes two steps, regardless of the camera or the speed of travel.
func pose(seconds: float, gust: float, stride: float) -> void:
	for mat: ShaderMaterial in _tails:
		mat.set_shader_parameter("seconds", seconds)
		mat.set_shader_parameter("gust", gust)
	var breath := sin(seconds * 1.94)
	var steps := fposmod(stride, STEP * 2.0) / STEP
	var phase := steps * PI
	var swing := sin(phase)
	var weight := cos(phase)
	var follow := sin(phase - 0.48)
	# Settle onto each foot and carry the shoulders over the planted leg.
	_hips.position.y = HIP - 0.064 * swing * swing
	_body.position = Vector3(-0.017 * weight, breath * 0.006, 0)
	_body.rotation = Vector3(-0.104 + 0.016 * sin(phase * 2.0), -0.118 * swing, 0.032 * weight)
	_head.rotation = Vector3(0.078 + 0.018 * breath, 0.08 * swing + 0.09 * sin(0.56 * seconds), -0.022 * weight)
	_hair.rotation.z = 0.05 + gust * 0.15 + 0.05 * follow
	if _heroine:
		_hair.rotation.x = -0.07 + 0.064 * sin(phase * 2.0 - 0.68)
		_hair.rotation.z += 0.14 * gust + 0.11 * follow
	_coat.rotation = Vector3(-0.18 - 0.094 * follow * follow, 0.10 * follow, 0.035 * gust + 0.038 * swing)
	_sword.rotation.z = 0.752 + 0.057 * follow + 0.009 * breath
	for i: int in 2:
		var side := 2.0 * i - 1.0
		var cycle := fposmod(steps + 0.5 + i, 2.0)
		# Through stance, follow the ground exactly. Recover over the second
		# half with matching velocity at both ends and the heel lifting first.
		var recovery := maxf(0.0, cycle - 1.0)
		var foot_z := STEP * (cycle - 0.5 - 2.0 * smoothstep(0.0, 1.0, recovery))
		var arc := sin(PI * recovery)
		var roll := cos(PI * recovery)
		var lift := 0.168 * arc * (1.0 + 0.45 * roll)
		var pitch := arc * (-0.23 - 0.59 * roll)
		var down := _hips.position.y - 0.1 - lift
		var bend := acos(clampf(Vector2(foot_z, down).length() / (2.0 * SHIN), 0.0, 1.0))
		var reach := atan2(-foot_z, down)
		_legs[i].rotation.x = reach + bend
		_knees[i].rotation.x = -2.0 * bend
		_boots[i].rotation.x = bend - reach + pitch
		_arms[i].rotation = Vector3(-side * swing * 0.53 + 0.16, 0, side * (0.21 + breath * 0.014))
