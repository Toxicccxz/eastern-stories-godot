extends RefCounted

## Forged brackets and a shallow oil cup. The cold state leaves the bracket,
## soot and wick in place. Shadow and flame belong to the same staged prop.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const Moth = preload("res://presentation/voxel/props/voxel_candle_moth.gd")


static func build(s: Shapes, root: Node3D, look: Dictionary, air: VoxelAmbience) -> void:
	var h := float(look.get("height", 1.6))
	var iron := String(look["sconce"])
	var at := Vector3(0, h, 0.57)
	s.box(root, Vector3(0, h-0.17, 0.06), Vector3(0.28, 0.97, 0.18), iron)
	s.box(root, at+Vector3(0, -0.12, -0.24), Vector3(0.12, 0.1, 0.65), "685144")
	for i: int in 5:
		s.box(root, at+Vector3(0, -0.18-i*0.09, -0.08-i*0.09), Vector3(0.083, 0.098, 0.126), iron)
	for y: float in [-0.53, 0.22]:
		s.box(root, Vector3(0, h+y, 0.17), Vector3(0.083, 0.08, 0.056), "bc8852")
	s.box(root, at, Vector3(0.42, 0.16, 0.4), "7a4931")
	s.box(root, at+Vector3.UP*0.076, Vector3(0.54, 0.082, 0.52), "c1854b")
	s.box(root, at+Vector3.UP*0.12, Vector3(0.456, 0.036, 0.431), "46302a")
	s.box(root, at+Vector3.UP*0.16, Vector3(0.071, 0.084, 0.064), "261c1b")
	if look.get("cold", false):
		return
	var flame := Node3D.new()
	flame.set_meta("light_fixture", true)
	root.add_child(flame)
	flame.position = at+Vector3.UP*0.19
	s.box(flame, Vector3(0, 0.066, 0), Vector3(0.17, 0.151, 0.164), "ff8035:glow")
	s.box(flame, Vector3(0.013, 0.18, 0), Vector3(0.12, 0.128, 0.112), "ffe08b:glow")
	s.box(flame, Vector3(-0.018, 0.273, 0), Vector3(0.065, 0.081, 0.069), "ffbc51:glow")
	if air != null:
		air.flame(flame)
		air.smoke(root, at+Vector3.UP*0.55, "665950", 3, 0.095)
		if look.get("moth", false):
			var moth := Moth.new()
			root.add_child(moth)
			moth.position = at+Vector3(0.18, 0.14, 0.16)
			moth.build(s, air, "d8ad85")
	var lamp := OmniLight3D.new()
	lamp.position = at+Vector3(0, 0.32, 0.42)
	lamp.light_color = Color("ffb369")
	lamp.omni_range = float(look.get("range", 7.0))
	lamp.set_meta("day_energy", float(look.get("day", 1.7)))
	lamp.set_meta("night_energy", float(look.get("night", 1.7)))
	lamp.set_meta("flicker", 0.12)
	root.add_child(lamp)
