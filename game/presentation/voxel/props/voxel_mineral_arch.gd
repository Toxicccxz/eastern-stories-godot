extends RefCounted

## Successive shelves at a cavern lip. The far bands disappear into a
## coloured cleft, with druses on the light-facing edges of the near ones.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")


static func build(s: Shapes, root: Node3D, size: Vector3, rock: Array, vein: Array) -> void:
	var roll := Shapes.spot_rng(root.position, 83)
	var ledge := size.y / 12.0
	var opening := size.x * 0.38
	for course: int in 12:
		var y := (course + 0.5) * ledge
		var radius := opening * (1.0 - 0.036 * pow(maxi(0, course - 6), 2))
		var depth := size.z * 0.46
		var dark := Color(String(vein[0])).darkened(0.74 + course * 0.018)
		s.box(root, Vector3(0,y,-depth), Vector3(2.0*radius,ledge,0.08), dark.to_html(false))
		for side: int in [-1, 1]:
			var start := radius * roll.randf_range(0.89,1.02)
			for band: int in 3:
				var width := size.x * roll.randf_range(0.077,0.129)
				var reach := depth * (0.74 + 0.69 * band) * roll.randf_range(0.87,1.13)
				var at := Vector3(side * (start + width * 0.5), y, reach * 0.5 - depth)
				var face := String(rock[roll.randi_range(0, rock.size() - 1)])
				var shade := Color(face).darkened(0.35 * (2 - band))
				s.box(root, at, Vector3(width,ledge,reach), shade.to_html(false))
				if band == 1 and roll.randf() < 0.36:
					var lip := at + Vector3(0,ledge*0.39,reach*0.5)
					s.box(root, lip, Vector3(width,ledge*0.14,0.06), String(vein[0]))
				start += width
	for k: int in range(-4,5):
		var h := ledge * roll.randf_range(0.88,1.8)
		var at := Vector3(size.x * k * 0.12, size.y - ledge*0.35 - absf(k)*0.12, 0)
		s.box(root, at, Vector3(size.x*0.12,h,size.z*1.39), String(rock[absi(k)%rock.size()]))
		if k % 2 == 0:
			var length := roll.randf_range(0.21,0.74)
			s.box(root, at+Vector3(0,-length*0.5,0.18), Vector3(0.094,length,0.09), String(vein[1]))
			s.box(root, at+Vector3(0,-length,0.18), Vector3(0.063,0.13,0.059), String(vein[2])+":glow")
	for side: int in [-1, 1]:
		var foot := Vector3(side * opening * 1.28,0,size.z*0.46)
		for j: int in 6:
			var footstep := foot + Vector3(roll.randf_range(-0.27,0.27),0,roll.randf_range(-0.07,0.19))
			var height := roll.randf_range(0.18,0.65)
			var width := roll.randf_range(0.052,0.135)
			var lean := roll.randf_range(-0.53,0.53)
			for k: int in 3:
				var up := Vector3.UP.rotated(Vector3.BACK,lean) * height
				var edge := width * (1.0 - k*0.22)
				var tone := String(vein[k]) + (":glow" if k==2 and j%2==0 else "")
				s.tilted_box(root,footstep + up * (k+0.5)/3.0,Vector3(edge,height*0.34,edge),tone,Vector3(0,0,lean))


## The inlay is set into a worn floor. Whole tesserae have gone missing,
## exposing stone. A few polished facets catch light like the mirror rim.
static func inlay(s: Shapes, root: Node3D, w: float, d: float, metals: Array) -> void:
	var rng := Shapes.spot_rng(root.position, 93)
	var unit := Vector3(w,0,d)/43.0
	for y: int in range(-21,22):
		for x: int in range(-21,22):
			var p := Vector2(x,y)
			var r := p.length()
			var spoke := absf(sin(p.angle()*6.0))
			var colour := -1
			if absf(r-19.6)<0.49 or absf(r-16)<0.49:
				colour = 0 if rng.randf()<0.62 else 1
			elif r>=17 and r<=18.9 and spoke < 0.39:
				colour = 2 if spoke<0.12 else 1
			elif absf(r-11.5) < 0.58 + 2.4 * pow(spoke,6):
				colour = 0 if r<11.6 else 1
			elif absf(r-6.8)<0.59:
				colour = 2
			if colour < 0 or rng.randf()<0.09+0.20*maxf(0,sin(2.3*p.angle()+r*0.23)):
				continue
			var at := Vector3(x*unit.x,0.035,y*unit.z)
			s.box(root,at,Vector3(unit.x*0.94,0.026,unit.z*0.94),String(metals[colour])+":gloss")
