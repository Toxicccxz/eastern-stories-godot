extends Node3D

## Fine work on an existing VoxelPerson, hung at its neck. Plain cloth, the hair and
## the face share one batch. The player's loose sash and ponytail move with the stride.
## The map can dress a card in an open jacket (vest_color), or have an idle vendor
## serve a plate of cakes or a steamer of buns (serve).
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const SEGMENTS: int = 11

var tray: Node3D
## The face and the hair: they turn with the head (VoxelPerson.neck), about the costume's own origin.
var crown: Node3D
var _ribbon: MultiMesh
var _lift: float = 0.0
var _sash: Node3D
var _tail: Node3D
var _waist_knot: Vector3
var _hair_knot: Vector3


func dress(card: Dictionary, coat: String, body: Vector3, head: float, player: bool = false) -> void:
	# The body already casts this silhouette. A held tray keeps its own shadow.
	set_meta("no_shadow", true)
	crown = Node3D.new()
	crown.set_meta("no_shadow", true)
	add_child(crown)
	var s := Shapes.new()
	s.frame = Transform3D(Basis.from_scale(body), Vector3.DOWN*1.2*body.y)
	if player and card.get("waist", "belt") == "sash":
		_sash = Node3D.new()
		add_child(_sash)
		_waist_knot = s.frame*Vector3(-0.137, 0.734, 0.221)
	_clothes(s, card, Color(coat))
	s.frame = Transform3D(Basis.from_scale(Vector3.ONE*head), Vector3(0, -1.2*head, 0.035*(1.0-head)))
	if player and card.get("hair_style", "") == "ponytail":
		_tail = Node3D.new()
		crown.add_child(_tail)
		_hair_knot = s.frame*Vector3(0, 1.62, -0.2)
	_hair(s, card, head)
	s.frame = Transform3D.IDENTITY
	var serve: String = card.get("serve", "")
	if serve in ["cakes", "buns"]:
		_tray(s, serve == "buns")
		offer(0.0, body.y)
	s.pool_plain_colours()
	s.flush()


func _clothes(s: Shapes, card: Dictionary, coat: Color) -> void:
	var trim: String = card.get("accent", "a34f3c")
	var shade: String = coat.darkened(0.29).to_html(false)
	var edge: String = coat.lightened(0.21).to_html(false)
	var waist: String = card.get("waist", "belt")
	var extras: Array = card.get("extras", [])
	if card.has("vest_color"):
		# The jacket thrown open, its two edges running down the shoulders.
		var vest: String = card.vest_color
		s.box(self, Vector3(0, 0.978, -0.19), Vector3(0.62, 0.525, 0.077), vest)
		for side: float in [-1.0, 1.0]:
			s.tilted_box(self, Vector3(0.25*side, 1.18, -0.039), Vector3(0.171, 0.105, 0.38), vest, Vector3(0, 0, -0.26*side))
			s.tilted_box(self, Vector3(0.222*side, 1.079, 0.16), Vector3(0.091, 0.26, 0.061), vest, Vector3(0, 0, -0.21*side))
	elif card.get("collar", true) and not extras.has("armor"):
		# The shorter lapel lies under the longer one. Piping across the back
		# keeps the coat readable when the character walks away from the camera.
		s.tilted_box(self, Vector3(-0.104, 1.109, 0.196), Vector3(0.089, 0.273, 0.034), edge, Vector3(0, 0, 0.64))
		s.tilted_box(self, Vector3(0.058, 1.045, 0.205), Vector3(0.103, 0.416, 0.043), shade, Vector3(0, 0, -0.698))
		s.tilted_box(self, Vector3(0.042, 1.065, 0.23), Vector3(0.033, 0.4, 0.02), edge, Vector3(0, 0, -0.698))
		s.box(self, Vector3(0, 1.147, -0.169), Vector3(0.57, 0.083, 0.04), shade)
		s.box(self, Vector3(0, 1.11, -0.186), Vector3(0.56, 0.021, 0.022), edge)
		for i: int in 2:
			s.box(self, Vector3(-0.09 + i*0.067, 0.896 + i*0.078, 0.23), Vector3(0.083, 0.023, 0.02), trim)
	if waist == "sash":
		# A bound hem and the two folded ends hanging below the knot.
		s.box(self, Vector3(0, 0.512, 0), Vector3(0.642, 0.06, 0.432), shade)
		s.box(self, Vector3(0, 0.797, 0), Vector3(0.598, 0.034, 0.417), Color(trim).lightened(0.24).to_html(false))
		s.box(self, Vector3(-0.137, 0.734, 0.221), Vector3(0.133, 0.113, 0.072), trim)
		var ends := _sash if _sash != null else self
		s.tilted_box(ends, Vector3(-0.188, 0.58, 0.234), Vector3(0.068, 0.34, 0.04), trim, Vector3(0, 0, -0.34))
		s.tilted_box(ends, Vector3(-0.093, 0.578, 0.225), Vector3(0.048, 0.26, 0.031), Color(trim).darkened(0.17).to_html(false), Vector3(0, 0, 0.32))
		if extras.has("bracers"):
			# Padded shoulder seams, a knot with a jade drop.
			for side: float in [-1.0, 1.0]:
				s.tilted_box(self, Vector3(0.288*side, 1.18, 0), Vector3(0.251, 0.091, 0.358), shade, Vector3(0, 0, -0.24*side))
				s.tilted_box(self, Vector3(0.29*side, 1.218, 0), Vector3(0.226, 0.051, 0.338), coat.to_html(false), Vector3(0, 0, -0.24*side))
			s.box(self, Vector3(-0.133, 0.741, 0.256), Vector3(0.073, 0.071, 0.035), "f2c775")
			s.box(self, Vector3(0.137, 0.647, 0.225), Vector3(0.043, 0.149, 0.022), trim)
			s.tilted_box(self, Vector3(0.137, 0.565, 0.229), Vector3(0.08, 0.08, 0.04), "bfe9cf", Vector3(0, 0, PI/4))
	elif waist == "apron":
		s.box(self, Vector3(0, 0.407, 0.25), Vector3(0.495, 0.045, 0.028), trim)
		s.box(self, Vector3(0.104, 0.646, 0.254), Vector3(0.194, 0.144, 0.025), Color(String(card.get("apron_color", "667d84"))).darkened(0.16).to_html(false))
	elif waist == "belt":
		s.box(self, Vector3(-0.024, 0.764, 0.196), Vector3(0.108, 0.071, 0.044), card.get("metal", "cb9860"))


func _hair(s: Shapes, card: Dictionary, head: float) -> void:
	var hair := Color(String(card.get("hair", "30323b")))
	var sheen: String = hair.lightened(0.082).to_html(false)
	var style: String = card.get("hair_style", "topknot")
	var cap: String = card.get("headwear", "straw_hat" if card.get("hat", false) else "none")
	var tie: String = card.get("hair_tie", card.get("accent", "b5573f"))
	var skin: String = card.get("skin", "d7a36c")
	# Break the long square fringe at the eyes. Keep the lids exposed to blink.
	s.box(crown, Vector3(0, 1.477, 0.233), Vector3(0.326, 0.105, 0.015), skin)
	if card.get("beard", "none") == "none":
		var lips: String = Color(skin).darkened(0.36).to_html(false)
		s.box(crown, Vector3(0, 1.291, 0.225), Vector3(0.073, 0.018, 0.021), lips)
		if card.has("serve"):
			for side: float in [-1.0, 1.0]:
				s.box(crown, Vector3(0.05*side, 1.303, 0.225), Vector3(0.032, 0.024, 0.021), lips)
	for side: float in [-1.0, 1.0]:
		s.box(crown, Vector3(side*0.221, 1.393, 0.002), Vector3(0.06, 0.087, 0.09), skin)
		s.tilted_box(crown, Vector3(side*0.099, 1.504, 0.242), Vector3(0.087, 0.024, 0.026), hair.to_html(false), Vector3(0, 0, -side*0.14))
		if style != "bald":
			s.box(crown, Vector3(side*0.214, 1.49, 0.105), Vector3(0.053, 0.193, 0.066), hair.to_html(false))
			s.box(crown, Vector3(side*0.208, 1.492, -0.117), Vector3(0.048, 0.173, 0.116), sheen)
		if style == "double_bun":
			s.tilted_box(crown, Vector3(side*0.264, 1.615, -0.084), Vector3(0.058, 0.213, 0.062), tie, Vector3(-0.48, 0, 0.27*side))
	if cap == "cloth_cap":
		var fabric := Color(String(card.get("headwear_color", "2c2c30")))
		s.box(crown, Vector3(0, 1.786, -0.024), Vector3(0.378, 0.044, 0.338), fabric.lightened(0.13).to_html(false))
		s.box(crown, Vector3(0, 1.64, 0.223), Vector3(0.066, 0.063, 0.028), "d4ab67")
	elif cap == "none" and style != "bald":
		s.box(crown, Vector3(0, 1.669, -0.022), Vector3(0.411, 0.062, 0.358), sheen)
		s.tilted_box(crown, Vector3(-0.13, 1.639, 0.153), Vector3(0.143, 0.064, 0.178), hair.to_html(false), Vector3(0.25, 0.18, 0.0))
		if card.has("hair_tie") and style in ["topknot", "ponytail"]:
			if style == "ponytail":
				s.tilted_box(crown, Vector3(0.041, 1.733, -0.191), Vector3(0.193, 0.176, 0.219), hair.to_html(false), Vector3(-0.15, 0, 0.22))
				var strands := _tail if _tail != null else crown
				s.tilted_box(strands, Vector3(0.043, 1.41, -0.33), Vector3(0.152, 0.534, 0.112), sheen, Vector3(0.24, 0, 0.22))
				s.tilted_box(strands, Vector3(0.102, 1.157, -0.413), Vector3(0.141, 0.241, 0.108), hair.to_html(false), Vector3(0.38, 0, 0.1))
			else:
				s.box(crown, Vector3(0, 1.578, -0.019), Vector3(0.497, 0.061, 0.46), tie)
				s.box(crown, Vector3(0, 1.578, 0.223), Vector3(0.495, 0.061, 0.041), tie)
			s.box(crown, Vector3(-0.12, 1.61, -0.239), Vector3(0.127, 0.098, 0.083), tie)
			_tie(s, head, Color(tie))


func _tie(s: Shapes, head: float, colour: Color) -> void:
	var strip := MultiMeshInstance3D.new()
	strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	strip.position = s.frame*Vector3(-0.111, 1.606, -0.243)
	strip.scale = Vector3.ONE*head
	crown.add_child(strip)
	_ribbon = MultiMesh.new()
	_ribbon.transform_format = MultiMesh.TRANSFORM_3D
	_ribbon.mesh = s.cube
	_ribbon.use_colors = true
	_ribbon.instance_count = SEGMENTS
	strip.multimesh = _ribbon
	var silk := StandardMaterial3D.new()
	silk.vertex_color_use_as_albedo = true
	silk.roughness = 0.71
	strip.material_override = silk
	for i: int in SEGMENTS:
		_ribbon.set_instance_color(i, colour.lightened(0.18 if i == SEGMENTS-1 else 0.04).srgb_to_linear())
	flutter(0.0, 0.0, false, 0.0)


## The breeze travels from knot to tip. Join each box to the last so that the
## length stays the same even when the ribbon comes down after a run.
func flutter(t: float, delta: float, walking: bool, flat: float, gait: float = 0.0, pace: float = 0.0, glide: float = 0.0) -> void:
	if _sash != null and (gait > 0.0 or glide > 0.0 or _sash.basis != Basis.IDENTITY):
		var angles := Vector3(-0.28, 0, -0.38 + 0.24*sin(pace - 0.5))*gait
		var turn := Basis.from_euler(angles.lerp(Vector3(-0.2, 0, -0.87 + 0.17*sin(t*11.3)), glide))
		_sash.transform = Transform3D(turn, _waist_knot - turn*_waist_knot)
	if _tail != null and (gait > 0.0 or glide > 0.0 or _tail.basis != Basis.IDENTITY):
		var angles := Vector3(0.29 + 0.10*sin(2.0*pace - 0.9), 0, 0.14*sin(pace))*gait
		var turn := Basis.from_euler(angles.lerp(Vector3(0.69 + 0.08*sin(t*12.4), 0, 0.11*sin(t*6.2)), glide))
		_tail.transform = Transform3D(turn, _hair_knot - turn*_hair_knot)
	if _ribbon == null:
		return
	_lift = move_toward(_lift, 1.0 if walking else 0.0, delta*3.0)
	var end := Vector3.ZERO
	for i: int in SEGMENTS:
		var u: float = float(i)/SEGMENTS
		var tilt: float = lerpf(-0.67, -0.16, _lift) + (0.15 + 0.19*u)*sin(5.8*t - 6.6*u) + 0.21*cos(2.51*t - 1.8*u)
		var yaw: float = 0.58 + 0.24*sin(3.37*t - 3.4*u)
		if gait > 0.0:
			tilt = lerpf(tilt, 0.04 + (0.10 + 0.19*u)*sin(pace - 6.1*u), gait)
			yaw = lerpf(yaw, 0.21 + 0.19*sin(pace - 3.2*u), gait)
		if glide > 0.0:
			tilt = lerpf(tilt, 0.18 - 0.27*u + 0.16*sin(t*14.0 - 8.2*u), glide)
			yaw = lerpf(yaw, 0.18 + 0.12*sin(t*6.3 - 4.2*u), glide)
		var turn := Basis.from_euler(Vector3(lerpf(tilt, -1.55, flat), yaw, 0.56*sin(4.35*t - 4.1*u)))
		var span: Vector3 = -turn.z*0.095
		_ribbon.set_instance_transform(i, Transform3D(turn.scaled_local(Vector3(0.147 - 0.036*u, 0.041, 0.112)), end + span*0.5))
		end += span


## Both hands carry a single shallow platter or a double bamboo steamer.
func _tray(s: Shapes, buns: bool) -> void:
	tray = Node3D.new()
	add_child(tray)
	var radius: float = 0.338 if buns else 0.421
	var layers: int = 2 if buns else 1
	var step: float = 0.104 if buns else 0.056
	for layer: int in layers:
		for i: int in 3:
			var turn := Vector3(0, i*PI/3, 0)
			s.tilted_box(tray, Vector3.UP*step*layer, Vector3(radius*1.86, step, radius*1.095), "ba723d" if buns else "8f482a", turn)
			s.tilted_box(tray, Vector3.UP*step*(layer + 0.43), Vector3(radius*1.906, 0.026, radius*1.113), "e3ac65" if buns else "c79558", turn)
	for i: int in 5:
		var a: float = i*TAU/5
		var spot := Vector3(cos(a)*radius*0.585, step*(layers - 0.4), sin(a)*radius*0.585)
		if buns:
			s.box(tray, spot + Vector3.UP*0.046, Vector3(0.155, 0.122, 0.15), "fff0c4")
			s.box(tray, spot + Vector3.UP*0.113, Vector3(0.06, 0.048, 0.06), "ffe2a6")
		else:
			for j: int in 2:
				s.tilted_box(tray, spot + Vector3.UP*0.036, Vector3(0.203, 0.059, 0.143), "efae58", Vector3(0, a + j*PI/2, 0))
			s.box(tray, spot + Vector3.UP*0.073, Vector3(0.115, 0.019, 0.107), "ffcf74")


## Follow the wrists. The arms and the dish rise together for a moment, then rest.
func offer(t: float, reach: float) -> float:
	var show: float = pow(maxf(0.0, cos(t*1.37 + sin(t*0.47))), 4.0)
	var angle: float = -1.08 - 0.32*show
	var at := Vector3(0, (-0.08 - 0.37*cos(angle))*reach + 0.071, -0.37*reach*sin(angle) + 0.195)
	if not tray.position.is_equal_approx(at):
		tray.position = at
	return angle
