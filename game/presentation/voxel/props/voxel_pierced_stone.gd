extends RefCounted

## Taihu limestone. A digit gives the depth of the stone there, a dot a clear hole.
## Keep the lips thin: at the walking camera's pitch a deep recess hides the daylight.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const PROFILES = [
	[
		"....12.......",
		"...1321...11.",
		"...22.11.121.",
		"..121.11222..",
		"...21222121..",
		"..1321..1121.",
		"..22......21.",
		".132......12.",
		"..321.....22.",
		"11231...11211",
		".222211.1221.",
		"..2343223321.",
		".23344433432.",
		"..344444433..",
	],
	[
		"........11...",
		"...1...122...",
		"..221.13211..",
		".11222221....",
		"..211..12.11.",
		"..21....1221.",
		"..12.....13..",
		"...21....221.",
		".1.12.....11.",
		".212321..121.",
		".2321123232..",
		".332..233421.",
		"..3343444432.",
		".3444444333..",
	],
	[
		"..1..........",
		".132..11.....",
		"..231121..11.",
		"..11221..1231",
		"...22111222..",
		".11231...12..",
		".221......21.",
		"..221....1221",
		"...212...132.",
		"..2232211121.",
		".1323211.232.",
		"1333222223321",
		".33444444332.",
		"..344443333..",
	],
	[
		"......11.....",
		".....1231....",
		"....122.11...",
		"...1221..21..",
		"....1221121..",
		"..11221..12..",
		".1321.....21.",
		".121......121",
		"..221.....22.",
		".111....1121.",
		".1231111232..",
		".1323233331..",
		"..2334443321.",
		".34444444332.",
	],
]
const MOSS = ["435535", "63753c", "899a4a", "aab565"]


static func draw(s: Shapes, root: Node3D, w: float, d: float, height: float, data: Dictionary) -> void:
	var stone: Array = data.get("colors", ["464f60","657283","87939c","a9b3ad","c9c9b5"])
	var variant := int(data.get("seed", 0))
	var profile: Array = PROFILES[posmod(variant, PROFILES.size())]
	var side := -1.0 if (variant & 4) != 0 else 1.0
	var vary := Shapes.spot_rng(root.position, variant)
	var dx := w / String(profile[0]).length()
	var dy := height / profile.size()
	var dz := minf(w,d) * 0.071
	# Each course has a slight lean. A single block spans a run of equal depth.
	for row: int in profile.size():
		var line: String = profile[row]
		var z := dz * (0.42*sin(row*0.63+variant) + vary.randf_range(-0.12,0.12))
		var top := height - row*dy
		var left := 0
		while left < line.length():
			var end := left + 1
			while end < line.length() and line[end] == line[left]:
				end += 1
			if line[left] != ".":
				var steps := int(line[left])
				var thick := dz * (steps + vary.randf_range(0.0,0.58))
				var x := side * ((left+end)*dx - w)*0.5
				var width := dx * (end-left)
				var tone := 3 - int(row >= 7) - int(steps >= 3) + vary.randi_range(-1,1)
				var color := String(stone[clampi(tone,0,stone.size()-1)])
				s.box(root, Vector3(x,top-dy*0.5,z), Vector3(width,dy,thick), color)
				# Ledges on the inside of the eyes as well as on the outer crest.
				if row > 1 and profile[row-1][left] == "." and vary.randf() < 0.62:
					var lip := Vector3(side*((left+0.5)*dx-w*0.5),top,z)
					_sprout(s,root,lip, minf(dx,thick),vary)
			left = end

	# The broken foot is broad in both directions; slabs pile up against its flanks.
	for face: float in [-1.0,1.0]:
		for i: int in 5:
			var x := side * (i-2)*w*0.177
			var z := face * d * vary.randf_range(0.18,0.29)
			var h := dy * vary.randf_range(0.88,2.3)
			var slab := Vector3(w*vary.randf_range(0.17,0.25),h,d*0.33)
			var base := Vector3(x,h*0.5,z)
			s.box(root,base,slab,String(stone[vary.randi_range(0,mini(2,stone.size()-1))]))
			var cap := Vector3(x,h,z-face*slab.z*0.14)
			var top_h := dy*vary.randf_range(0.4,1.3)
			s.box(root,cap+Vector3.UP*top_h*0.5,Vector3(slab.x*0.83,top_h,slab.z*0.64),String(stone[mini(2,stone.size()-1)]))
			if vary.randf() < 0.63:
				_sprout(s,root,cap+Vector3.UP*top_h,dx,vary)


static func _sprout(s: Shapes, root: Node3D, top: Vector3, size: float, vary: RandomNumberGenerator) -> void:
	s.box(root,top+Vector3.UP*0.021,Vector3(size*0.9,0.042,size*0.85),MOSS[0])
	for i: int in vary.randi_range(2,4):
		var h := size * vary.randf_range(0.52,1.2)
		var at := top + Vector3((i-1)*size*0.21,h*0.45,size*vary.randf_range(-0.2,0.2))
		s.tilted_box(root,at,Vector3(size*0.19,h,size*0.28),MOSS[1+i%3],Vector3(0,0,(1-i)*0.39))
