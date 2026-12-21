extends RefCounted

## A street seller's sample stays on the actual resident's wrist. The same
## attention that turns a resident to a visitor interrupts the idle cycle.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const KINDS := ["beads", "brocade", "scoop", "call"]
var kind: String
var grip := Node3D.new()
var _fringe: Node3D
var _offer := 0.0

func _init(shapes: Shapes, hand: Node3D, reach: float, sample: String) -> void:
	kind = sample
	grip.name = "Sample"
	grip.position = Vector3(0, -0.37 * reach, 0.02)
	hand.add_child(grip)
	match kind:
		"beads":
			# Two different drops, threaded around the fingers.
			for i: int in 14:
				var t := TAU * i / 14.0
				var gem := Vector3(0.163 * sin(t), 0.253 * (cos(t) - 1.0), 0.04)
				var colour := "f8b743" if i % 3 == 0 else ("37e4d1:gloss" if i < 7 else "429be4:gloss")
				shapes.tilted_box(grip, gem, Vector3(0.085,0.115,0.087), colour, Vector3(0.4, t, t))
				shapes.box(grip, gem + Vector3(0.02,0.035,0.041), Vector3.ONE * 0.035, "fffbd4")
			shapes.tilted_box(grip, Vector3(0,-0.6,0.04), Vector3(0.142,0.142,0.1), "eb4856:gloss", Vector3(0,0,PI/4))
		"brocade":
			shapes.box(grip, Vector3(0.275,0.045,0.08), Vector3(0.94,0.224,0.21), "962331")
			for x: float in [-0.12,0.67]:
				shapes.box(grip, Vector3(x,0.045,0.08), Vector3(0.055,0.234,0.22), "ebb053")
			_fringe = Node3D.new()
			_fringe.position = Vector3(0.275,0.04,0.18)
			grip.add_child(_fringe)
			shapes.box(_fringe, Vector3(0,-0.19,0), Vector3(0.91,0.38,0.034), "b83039")
			for i: int in 7:
				var x := (i - 3) * 0.125
				shapes.tilted_box(_fringe, Vector3(x,-0.17,0.02), Vector3(0.089,0.089,0.021), "ffce56" if i%2 else "3cbbb3", Vector3(0,0,PI/4))
				shapes.box(_fringe, Vector3(x,-0.425,0), Vector3(0.044,0.1,0.03), "eac36f")
		"scoop":
			shapes.box(grip, Vector3(0,0,0.12), Vector3(0.06,0.07,0.47), "905032")
			shapes.box(grip, Vector3(0,0.025,0.367), Vector3(0.28,0.135,0.262), "b8592e")
			shapes.box(grip, Vector3(0,0.09,0.367), Vector3(0.315,0.041,0.29), "ffcb71:gloss")
			shapes.box(grip, Vector3(0,0.123,0.367), Vector3(0.232,0.062,0.22), "db3516")
			shapes.box(grip, Vector3(-0.03,0.167,0.36), Vector3(0.119,0.032,0.13), "ff8126")

func present(torso: Node3D, arms: Array[Node3D], delta: float, time: float, working: bool) -> void:
	_offer = move_toward(_offer, 0.0 if working else 1.0, delta * (1.35 if working else 2.8))
	var beat := fposmod(time + 0.45 * sin(time * 0.72), 6.7)
	var lift := maxf(smoothstep(1.4,2.5,beat) - smoothstep(3.15,4.35,beat), _offer)
	var wave := sin(time * 4.3)
	var tilt := 0.0
	var yaw := 0.0
	match kind:
		"beads":
			arms[0].rotation = Vector3(-1.48 - lift * 1.07, -0.26, -0.25)
			arms[1].rotation = Vector3(-0.63 - 0.76 * lift, -0.62, 0)
			tilt = sin(time * 3.4) * (0.13 + 0.22 * lift)
			yaw = wave * 0.4
		"brocade":
			var angle := -1.02 - lift * (0.82 + 0.13 * wave)
			arms[0].rotation = Vector3(angle, 0.22, 0)
			arms[1].rotation = Vector3(angle, -0.22, 0)
			_fringe.rotation.x = -0.11 + 0.26 * lift * sin(time * 4.3 - 0.76)
		"scoop":
			arms[0].rotation = Vector3(-0.65 - lift * 1.39, 0.36 * wave, -0.12)
			arms[1].rotation = Vector3(-1.12 - 0.35 * lift, -0.48, 0)
			tilt = 0.21 * wave * lift
		"call":
			# Cup a hand to the mouth, wave the other above the counter.
			arms[0].rotation = Vector3(-0.2 - 2.2 * lift, 0.58, 0)
			arms[1].rotation = Vector3(-0.36 - 2.18 * lift, 0, (0.66 + 0.39 * wave) * lift)
	torso.rotation = Vector3(0.095 * (1.0 - lift), 0.17 * sin(time * 1.63) * (1.0 - _offer), 0)
	grip.basis = arms[0].basis.inverse() * Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, tilt)
