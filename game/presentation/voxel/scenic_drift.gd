extends MultiMeshInstance3D

## The close view at a 胜景. A single batch about the seat, in world axes so
## the air stays put as the camera turns. No map spawns or gameplay RNG.
const TONES := {
	"petals": [Color("ffc4c7"), Color("fff0dc"), Color("f28e9b")],
	"leaves": [Color("c96c2b"), Color("edaf45"), Color("a7a546")],
	"fireflies": [Color("e3ff82"), Color("fff5a1"), Color("c8ff89")],
	"motes": [Color("ffedb3"), Color("fffbde"), Color("ffe5ae")],
}
var _kind: String
var _clock: float = 0.0
var _material: StandardMaterial3D


func setup(kind: String) -> void:
	_kind = kind if TONES.has(kind) else "motes"
	var colors: Array = TONES[_kind]
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.custom_aabb = AABB(Vector3(-5.5, -0.2, -5.5), Vector3(11.0, 4.4, 11.0))
	_material = StandardMaterial3D.new()
	_material.vertex_color_use_as_albedo = true
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if _kind == "fireflies" or _kind == "motes":
		var point := QuadMesh.new()
		point.size = Vector2.ONE*(0.31 if _kind == "fireflies" else 0.13)
		batch.mesh = point
		_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		_material.billboard_keep_scale = true
		_material.albedo_texture = _halo()
	else:
		var flake := BoxMesh.new()
		flake.size = Vector3(0.11, 0.018, 0.083) if _kind == "petals" else Vector3(0.18, 0.023, 0.084)
		batch.mesh = flake
		_material.metallic_specular = 0.08
	batch.instance_count = 10 if _kind == "fireflies" else 14
	for i: int in batch.instance_count:
		batch.set_instance_color(i, colors[i%colors.size()])
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	material_override = _material
	multimesh = batch
	hide()


func advance(delta: float, amount: float) -> void:
	visible = amount > 0.0
	if not visible:
		return
	_clock += delta
	_material.albedo_color.a = clampf(amount, 0.0, 1.0)
	for i: int in multimesh.instance_count:
		multimesh.set_instance_transform(i, _pose(i, _clock))


## Stagger both the positions and the rhythms. Leave the central seat clear.
func _pose(i: int, time: float) -> Transform3D:
	var phase := i*2.39996 # golden angle
	var radius := 1.95 + 2.14*fposmod(i*0.321 + 0.44, 1.0)
	var at := Vector3(cos(phase), 0.0, sin(phase))*radius
	var sway := sin(phase + 1.4*time)
	var turn := Basis.IDENTITY
	var size := 0.84 + 0.16*sin(phase)
	if _kind == "fireflies":
		at += Vector3(0.45*sway, 1.1 + 0.47*cos(phase*1.7 + time*0.6), 0.62*sin(phase - time*0.71))
		var pulse := 0.5 + 0.5*sin(phase*1.5 + time*(1.58 + 0.4*sin(phase)))
		size *= 0.16 + pulse*pulse
	else:
		var life := fposmod(i*0.431 + time*(0.108 + 0.021*cos(phase)), 1.0)
		size *= smoothstep(0.0, 0.1, life)*(1.0 - smoothstep(0.84, 1.0, life))
		at.x += 1.34*(life - 0.5) + 0.23*sway
		at.z += 0.29*sin(phase + time*0.88)
		if _kind == "motes":
			at.y = 0.3 + 2.45*life + 0.12*sway
		else:
			at.y = 3.85 - 3.75*life
			turn = Basis.from_euler(Vector3(0.7*sway, phase + time*0.75, phase + time*1.24))
	return Transform3D(turn.scaled(Vector3.ONE*size), at)


static func _halo() -> GradientTexture2D:
	var glow := GradientTexture2D.new()
	glow.width = 32
	glow.height = 32
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5, 0.5)
	glow.fill_to = Vector2(1.0, 0.5)
	glow.gradient = Gradient.new()
	glow.gradient.offsets = PackedFloat32Array([0.0, 0.14, 0.32, 1.0])
	glow.gradient.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color(1, 1, 1, 0.26), Color(1, 1, 1, 0)])
	return glow
