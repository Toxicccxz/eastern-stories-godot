extends MeshInstance3D

## One channel opening. The bridge foot hides each leaf as it travels on.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const SHEET = preload("res://presentation/voxel/shaders/canal_current.gdshader")
var water: VoxelAmbience
var speed: float
var span: Vector2
var phase: float
var last_touch := -20.0
var drift: Array[Node3D] = []

func build(s: Shapes, air: VoxelAmbience, size: Vector2, color: String, rate: float, leaves: Array) -> void:
	name = "CurrentSurface"
	water = air
	span = size
	speed = rate
	var origin := get_parent_node_3d().position
	phase = origin.x*0.83+origin.z*1.42
	var plane := PlaneMesh.new()
	plane.size = size
	mesh = plane
	position.y = 0.065
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sheet := ShaderMaterial.new()
	sheet.shader = SHEET
	sheet.set_shader_parameter("extent",size)
	sheet.set_shader_parameter("jade",Color(color))
	sheet.set_shader_parameter("offset",origin.x)
	sheet.set_shader_parameter("rate",speed)
	air.carry(sheet)
	material_override = sheet
	for i: int in maxi(1,roundi(size.x*0.78)):
		var leaf := Node3D.new()
		add_child(leaf)
		drift.append(leaf)
		var tint := Color(String(leaves[i%leaves.size()]))
		s.box(leaf,Vector3.ZERO,Vector3(0.14,0.013,0.077),tint.to_html(false))
		s.box(leaf,Vector3(0.038,0.002,0.027),Vector3(0.13,0.014,0.074),tint.lightened(0.17).to_html(false))
		s.box(leaf,Vector3(-0.074,0.002,0),Vector3(0.082,0.014,0.021),"966133")
	_process(0.0)

func skim() -> void:
	last_touch = water.clock
	(material_override as ShaderMaterial).set_shader_parameter("touch",last_touch)

func _process(_delta: float) -> void:
	var t := water.clock
	for i: int in drift.size():
		var a := phase+i*2.4
		var lane := sin(a)*0.29+sin(0.76*t+a)*0.061
		var x := fposmod(a+speed*t*(0.72+0.22*cos(a)),span.x)-span.x*0.5
		var age := t-last_touch
		var ripple := clampf(1.0-age,0.0,1.0)*sin(age*PI)
		drift[i].position = Vector3(x,0.027,span.y*lane+signf(lane)*0.18*ripple)
		drift[i].rotation.y = a+0.44*t+0.4*sin(t*0.51+a)
		drift[i].visible = absf(x)<span.x*0.5-0.087
