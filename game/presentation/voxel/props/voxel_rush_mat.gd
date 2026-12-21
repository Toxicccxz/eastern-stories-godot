extends RefCounted

## Low woven mats and the small things brought to them. The same occupied
## rectangle provides the corners and the width of the damaged binding.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")


static func mat(s: Shapes, root: Node3D, w: float, d: float, look: Dictionary) -> void:
	var rng := Shapes.spot_rng(root.position, 385)
	var fibre := String(look.get("cloth", "ab8155"))
	var rows := maxi(5, roundi(d/0.08))
	var step := d/rows
	s.box(root, Vector3(0, 0.048, 0), Vector3(w*0.95, 0.087, d*0.98), "58402c")
	for j: int in rows:
		var z := step*(j+0.5)-d*0.5
		var x := w*rng.randf_range(-0.028, 0.025)
		var edge := 0.11+rng.randf_range(-0.009, 0.009)
		s.box(root, Vector3(x, edge, z), Vector3(w*0.94, 0.061, step*0.98), Shapes.tinted(fibre, rng, 0.16))
		for side: int in [-1, 1]:
			if j%3 != 0:
				s.box(root, Vector3(w*0.37*side, 0.145, z), Vector3(0.043, 0.022, step), "58422d")
			s.box(root, Vector3(x+w*0.47*side, edge, z), Vector3(rng.randf_range(0.025, 0.094), 0.027, 0.03), "bb9460")
	var at := Vector3(w*0.19, 0.17, 0)
	match String(look["rushes"]):
		"bread":
			for i: int in 4:
				var width := 0.38-i*i*0.022
				s.box(root, at+Vector3(-0.09+i*0.053, 0, 0), Vector3(0.054, 0.076, width), "d6a35c" if i else "f1d390")
			for i: int in 6:
				s.box(root, at+Vector3(-0.14-i*0.045,-0.01,rng.randf_range(-0.13,0.14)), Vector3(0.024,0.026,0.035), "dfbe80")
		"bowl":
			s.box(root, at, Vector3(0.25, 0.073, 0.245), "7b6b5b")
			for i: int in 7:
				var a := i*PI/4
				s.tilted_box(root, at+Vector3(cos(a)*0.15,0.071,sin(a)*0.15), Vector3(0.047,0.154 if i>1 else 0.071,0.136), "ccbc9d" if i%3 else "a6947b",Vector3(0,-a,-0.37))
			s.box(root, at-Vector3(0.41,0.0,0.06),Vector3(0.108,0.031,0.076),"b19e88")


static func pebbles(s: Shapes, root: Node3D, w: float, look: Dictionary) -> void:
	var tones: Array = look["colors"]
	var n := int(look.get("count", 5))
	for i: int in n:
		var at := Vector3(w*((i+0.5)/n-0.5), 0.053, 0.034*sin(3.6*i))
		var size := 0.111+0.035*cos(i*3.9)
		s.box(root, at, Vector3(size,0.09,size*0.84), tones[i%tones.size()])
		s.box(root, at+Vector3.UP*0.05,Vector3(size*0.69,0.03,size*0.64), tones[i%tones.size()])
