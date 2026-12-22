extends RefCounted

## A street seller's sample stays on the actual resident's wrist. The same
## attention that turns a resident to a visitor interrupts the idle cycle.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const KINDS := ["beads", "brocade", "scoop", "call", "boot", "edge", "silk", "pinwheel", "abacus"]
var kind: String
var grip := Node3D.new()
var _fringe: Node3D
var _rotor: Node3D
var _beads: Node3D
var _offer := 0.0

func _init(shapes: Shapes, hand: Node3D, reach: float, sample: String) -> void:
	kind = sample
	grip.name = "Sample"
	grip.position = Vector3(0, -0.37 * reach, 0.02)
	hand.add_child(grip)
	match kind:
		"pinwheel":
			# Paper folded over a bamboo spindle. The hub is fixed to the shaft.
			shapes.box(grip, Vector3(0,0.17,0.085), Vector3(0.041,0.69,0.041), "cf9048")
			_rotor = Node3D.new()
			grip.add_child(_rotor)
			_rotor.position = Vector3(0,0.46,0.143)
			for i: int in 4:
				var spoke := Node3D.new()
				_rotor.add_child(spoke)
				spoke.rotation.z = i * PI * 0.5
				var dye := "da321c" if i % 2 else "ffc34a"
				shapes.box(spoke, Vector3(0,0.11,0), Vector3(0.065,0.24,0.025), dye)
				shapes.box(spoke, Vector3(0.065,0.169,0.012), Vector3(0.086,0.13,0.021), dye)
				shapes.box(spoke, Vector3(0.093,0.21,0.034), Vector3(0.08,0.065,0.024), "fff1ab")
			shapes.box(grip, Vector3(0,0.46,0.186), Vector3(0.092,0.096,0.08), "62c9bd")
		"abacus":
			# A thumb-sized reckoning board with two loose beads on the centre wire.
			for side: int in [-1,1]:
				shapes.box(grip, Vector3(0.29 + side*0.35,0,0), Vector3(0.064,0.37,0.082), "612a1b")
				shapes.box(grip, Vector3(0.29,side*0.175,0), Vector3(0.65,0.043,0.084), "8c4724")
			for i: int in 7:
				var x := 0.29 + (i - 3) * 0.091
				shapes.box(grip, Vector3(x,0,0), Vector3(0.015,0.35,0.021), "bfa271")
				shapes.box(grip, Vector3(x,0.118,0), Vector3(0.071,0.061,0.071), "bb6525")
				if i != 3:
					shapes.box(grip, Vector3(x,-0.11 + 0.035*(i%3),0), Vector3(0.071,0.088,0.075), "e9a646")
			_beads = Node3D.new()
			grip.add_child(_beads)
			for j: int in 2:
				shapes.box(_beads, Vector3(0.29,j*0.059,0), Vector3(0.071,0.054,0.074), "ffe193")
		"boot":
			# A high cuff, stitched welt and a curl at the toe, held across the palm.
			shapes.box(grip, Vector3(0.12,0.045,0.07), Vector3(0.54,0.063,0.24), "cf9d5a")
			shapes.box(grip, Vector3(0.12,0.12,0.07), Vector3(0.5,0.1,0.235), "72331e")
			shapes.box(grip, Vector3(0.345,0.176,0.07), Vector3(0.095,0.07,0.23), "9e512a")
			shapes.box(grip, Vector3(0,0.26,0.07), Vector3(0.245,0.26,0.224), "421d17")
			shapes.box(grip, Vector3(0,0.39,0.07), Vector3(0.264,0.052,0.24), "b47831")
			shapes.box(grip, Vector3(0,0.421,0.07), Vector3(0.183,0.02,0.16), "201516")
			for i: int in 3:
				shapes.box(grip, Vector3(0.042,0.18+i*0.07,0.19), Vector3(0.077,0.023,0.014), "e4bb78")
		"edge":
			# Turn the polished edge to the window, above a guard and wrapped hilt.
			shapes.box(grip, Vector3(0.03,0,0.06), Vector3(0.36,0.09,0.087), "824127")
			shapes.box(grip, Vector3(0.21,0,0.06), Vector3(0.08,0.266,0.14), "dbac56:gloss")
			shapes.box(grip, Vector3(0.68,0,0.06), Vector3(0.89,0.105,0.065), "91b8c3:gloss")
			shapes.box(grip, Vector3(0.718,0.055,0.06), Vector3(0.945,0.029,0.065), "eef9e6:gloss")
			shapes.box(grip, Vector3(1.159,0.016,0.06), Vector3(0.08,0.051,0.065), "b1ced6:gloss")
		"silk":
			# The selvedge is fixed at both hands. A loose fold hangs under it.
			shapes.box(grip, Vector3(0.33,0,0.04), Vector3(0.83,0.098,0.12), "046d6a")
			_fringe = Node3D.new()
			grip.add_child(_fringe)
			_fringe.position = Vector3(0.33,-0.031,0.1)
			for i: int in 11:
				var drop := 0.48 + 0.024 * mini(i,10-i)
				var fold := Vector3((i-5)*0.071,-drop,0.025*(i%3))
				shapes.box(_fringe, fold+Vector3.UP*drop*0.5, Vector3(0.073,drop,0.056), ["157d78","219594","2eaaa1"][i%3])
				for band: float in [0.039,0.22 if i%2 else 0.16]:
					shapes.box(_fringe, fold+Vector3.UP*band, Vector3(0.073,0.04,0.067), "f5c35c")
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
		"pinwheel":
			arms[0].rotation = Vector3(-0.82 - 0.69 * lift, -0.21, -0.13)
			arms[1].rotation = Vector3(-0.17 + 0.14 * wave, 0, 0.18)
			_rotor.rotation.z += delta * (1.2 + 8.7 * lift + 1.04 * wave)
			tilt = 0.19 + 0.13 * wave
		"abacus":
			var flick := smoothstep(-0.43, 0.28, sin(time * 9.6)) * (1.0 - lift)
			arms[0].rotation.x = -1.25 - lift * 0.21
			arms[1].rotation = Vector3(-1.32 - 0.23 * flick, -0.57, 0.12)
			_beads.position.y = -0.12 + 0.111 * flick
			tilt = -0.14 + 0.17 * lift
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
		"boot":
			var polish := sin(10.0*time) * (1.0-lift)
			arms[0].rotation = Vector3(-1.03-0.71*lift,0.23,0)
			arms[1].rotation = Vector3(-1.22+0.16*polish,-0.83+0.28*polish,0.0)
			yaw = 0.4*wave*lift
			tilt = 0.11*wave
		"edge":
			var inspect := lift*0.65 + 0.22*wave
			arms[0].rotation = Vector3(-1.45-inspect,-0.37,0)
			arms[1].rotation = Vector3(-1.55-inspect*0.83,0,0)
			tilt = 0.13*wave
			yaw = 0.12*wave
		"silk":
			var spread := -1.32-lift*0.76
			arms[0].rotation = Vector3(spread,0.06,0)
			arms[1].rotation = Vector3(spread,-0.06,0)
			_fringe.rotation.x = -0.28-0.18*lift+0.082*sin(time*3.4)
			_fringe.scale.y = 0.76+0.24*lift
		"call":
			# Cup a hand to the mouth, wave the other above the counter.
			arms[0].rotation = Vector3(-0.2 - 2.2 * lift, 0.58, 0)
			arms[1].rotation = Vector3(-0.36 - 2.18 * lift, 0, (0.66 + 0.39 * wave) * lift)
	torso.rotation = Vector3(0.095 * (1.0 - lift), 0.17 * sin(time * 1.63) * (1.0 - _offer), 0)
	grip.basis = arms[0].basis.inverse() * Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, tilt)
