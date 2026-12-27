extends RefCounted

## Fittings attached to an existing counter, hearth or mill. Moving parts stay
## local to their parent so cutaways and hidden rooms take them along.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")


## A wall of unmarked heartwood drawers. The apothecary leaves a few pulled
## forward, with a paler, unworn shoulder and a dark recess above each.
static func apothecary(s: Shapes, root: Node3D, w: float, d: float, herbs: Array = []) -> void:
	var rng := Shapes.spot_rng(root.position, 47)
	var cols := maxi(4, floori((w - 0.22) / 0.235))
	var pitch := (w - 0.22) / cols
	var aged := s.room_wash != null
	var moulding := ["724635","4f241b","764635"] if aged else ["8e5340","4f241b","ae6643"]
	var fronts := ["683226","773827","62291e","813e2e","58251f","73301f"]
	s.box(root,Vector3(0,1.62,-0.045),Vector3(w,3.24,d-0.09),"351b1a")
	for i: int in 3:
		s.box(root,Vector3(0,3.23+i*0.08,0),Vector3(w+i*0.08,0.08,d+i*0.09),moulding[i])
	if aged:
		var pulls := s.material("c68d4e:gloss")
		pulls.roughness = 0.54
		pulls.metallic = 0.23
	for col: int in cols:
		var x := (col - (cols-1)*0.5)*pitch
		for row: int in 15:
			var y := 0.265 + row*0.194
			var pull := rng.randf_range(0.08,0.27) if row < 10 and rng.randf() < 0.022 else 0.0
			if pull > 0:
				s.box(root,Vector3(x,y-0.02,d/2-0.09+pull/2),Vector3(pitch-0.045,0.135,pull),"8a593e" if aged else "ac6e44")
			var face := Vector3(x,y,d/2-0.038+pull)
			s.box(root,face,Vector3(pitch-0.016,0.176,0.10),fronts[rng.randi_range(0,fronts.size()-1)])
			s.box(root,face+Vector3(0,0.02,0.068),Vector3(0.086,0.04,0.047),"c68d4e:gloss" if row < 9 else "946338")
	for side: float in [-1.0,1.0]:
		s.box(root,Vector3(side*(w*0.5-0.05),1.62,d*0.5),Vector3(0.105,3.12,0.09),"8e4d36")
	for y: float in [0.11,1.14,2.11,3.12]:
		s.box(root,Vector3(0,y,d*0.5),Vector3(w,0.037,0.072),"895339" if aged else "ac6744")
	if not herbs.is_empty():
		_herb_stock(s, root, w, d, herbs)


## Labelled medicine jars and shallow split-bamboo baskets, with room
## between groups to lift a jar or stack the baskets.
static func _herb_stock(s: Shapes, root: Node3D, w: float, d: float, herbs: Array) -> void:
	var rng := Shapes.spot_rng(root.position, 923)
	var unit := minf(1.0, minf(w / 11.0, d / 1.1))
	var glaze := ["375451", "618177", "704a33"]
	for i: int in 3:
		var centre := Vector3(w * float([-0.38, 0.034, 0.344][i]), 3.43, d * rng.randf_range(-0.07, 0.07))
		s.box(root, centre + Vector3.UP * 0.052 * unit, Vector3(1.06, 0.104, 0.798) * unit, "855126")
		for side: int in [-1, 1]:
			s.box(root, centre + Vector3(0, 0.154, side * 0.369) * unit, Vector3(1.072, 0.166, 0.078) * unit, "d49c51")
			s.box(root, centre + Vector3(side * 0.5, 0.141, 0) * unit, Vector3(0.062, 0.184, 0.692) * unit, "b67c38")
			for j: int in 5:
				s.box(root, centre + Vector3((j - 2) * 0.212, 0.148, side * 0.374) * unit, Vector3(0.052, 0.197, 0.094) * unit, "915021")
		var tone := String(herbs[i % herbs.size()])
		for j: int in 35:
			var h := rng.randf_range(0.092, 0.198)
			var p := Vector3((j % 7 - 3) * 0.127, 0.103 + h * 0.5, (floorf(j / 7.0) - 2) * 0.118)
			s.box(root, centre + p * unit, Vector3(0.119, h, 0.116) * unit, Shapes.tinted(tone, rng, 0.074))
		for j: int in range(3 - i):
			var x := w * float([-0.295, 0.128, 0.43][i]) + 0.518 * j * unit
			var base := Vector3(x, 3.43, d * rng.randf_range(-0.16, 0.16))
			var h := rng.randf_range(0.31, 0.455)
			s.box(root, base + Vector3.UP * h * 0.5 * unit, Vector3(0.412, h, 0.412) * unit, glaze[(i + j) % 3])
			s.box(root, base + Vector3(0, h * 0.48, 0.209) * unit, Vector3(0.138, 0.237, 0.015) * unit, "f3da99")
			s.box(root, base + Vector3(0, h * 0.48, 0.221) * unit, Vector3(0.039, 0.127, 0.017) * unit, "63321b")
			s.box(root, base + Vector3.UP * (h + 0.041) * unit, Vector3(0.264, 0.084, 0.264) * unit, "342923")
			s.box(root, base + Vector3.UP * (h + 0.119) * unit, Vector3(0.364, 0.072, 0.364) * unit, "a93d20")


## Firebrick arch. Keep the side opening low enough to see the coals
## through the mouth at the regular overhead camera angle.
static func hearth(s: Shapes, root: Node3D, air: VoxelAmbience, w: float, d: float) -> void:
	var brick := ["53413c","674a40","6a5444","715849","443835"]
	s.box(root,Vector3(0,0.31,0),Vector3(w,0.62,d),"382d2b")
	for row: int in 3:
		var n := 4+row%2
		for i: int in n:
			s.box(root,Vector3(w*((i+0.5)/n-0.5),row*0.206+0.105,d/2),Vector3(w/n-0.017,0.194,0.053),brick[(row*3+i)%5])
	s.box(root,Vector3(0,1.22,-d*0.395),Vector3(w,1.22,d*0.21),"392d2c")
	for side: float in [-1.0,1.0]:
		for i: int in 6:
			s.box(root,Vector3(side*w*0.391,0.72+i*0.2,-d*0.07),Vector3(w*0.218,0.19,d*(0.73-i*0.034)),brick[(i+2)%5])
		s.box(root,Vector3(side*w*0.263,1.45,-0.22*d),Vector3(0.16,0.32,d*0.43),"ac5631")
	# The square flue narrows in short iron-bound courses.
	for i: int in 7:
		var span := maxf(0.41,1.0-i*0.155)
		s.box(root,Vector3(0,1.89+i*0.19,-0.263*d),Vector3(w*span,0.19,d*(0.26+span*0.21)),"353239" if i in [0,4] else brick[i%5])
	var rng := Shapes.spot_rng(root.position,82)
	for row: int in 6:
		for col: int in 8:
			var x := (col-3.5)*w*0.071
			var c := ["413433","741e0b","d04313:glow","fc8d14:glow","ffe086:glow"]
			var hot := clampi(6-absi(row-2)-absi(col-4)+rng.randi_range(-1,0),0,4)
			s.box(root,Vector3(x,rng.randf_range(0.63,0.705),(row-1)*d*0.101),Vector3(0.071*w,0.135,d*0.107),c[hot])
	for i: int in 7:
		var tongue := Node3D.new()
		root.add_child(tongue)
		tongue.position = Vector3((i-3)*w*0.066,0.72,d*(0.08+0.09*(i%2)))
		var h := rng.randf_range(0.22,0.58)
		s.box(tongue,Vector3(0,h*0.45,0),Vector3(0.144,h,0.155),"ff7416:glow")
		s.box(tongue,Vector3(0,h*0.23,0.08),Vector3(0.113,h*0.63,0.06),"ffe579:glow")
		s.box(tongue,Vector3(0.026,h,0),Vector3(0.071,0.16,0.086),"ec4c14:glow")
		if air != null:
			air.flame(tongue)
	# Hand bellows on the right, with a copper tuyere into the fire.
	var bellows := Vector3(w*0.376,0.846,d*0.373)
	s.box(root,bellows,Vector3(w*0.225,0.47,d*0.229),"aa6235")
	for i: int in 3:
		s.box(root,bellows+Vector3(0,0,(i-1)*d*0.09),Vector3(w*0.235,0.502,0.045),"45332e")
	s.box(root,bellows+Vector3(-w*0.15,0,0),Vector3(w*0.16,0.11,0.125),"c37c42:gloss")
	s.box(root,bellows+Vector3(-w*0.21,0,-d*0.11),Vector3(0.11,0.11,d*0.233),"a8542c")
	s.box(root,bellows+Vector3(0,0.28,0),Vector3(0.09,0.12,0.08),"8d512d")
	s.box(root,bellows+Vector3(0,0.35,0),Vector3(w*0.18,0.082,0.1),"432a22")
