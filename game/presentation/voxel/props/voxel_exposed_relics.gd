extends RefCounted

## Stonework and cloth left exposed to the wind. The ink is laid in little
## broken strokes, in the same local frame as the altar it surrounds.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")

static func altar(s: Shapes, root: Node3D, extent: Vector3, rock: Array, brass: String) -> void:
	var rng := Shapes.spot_rng(root.position,118)
	var dy := extent.y/10.0
	for level: int in 10:
		var spread: float = [1.08,1.04,0.96,0.91,0.80,0.78,0.82,0.89,1.00,1.08][level]
		var half := extent*spread*0.5
		for side: int in [-1,1]:
			for slice: int in 3:
				var p := Vector3(half.x*(slice-1)*0.659,(level+0.5)*dy,side*half.z*0.50)
				var stone := String(rock[rng.randi()%rock.size()])
				var block := Vector3(half.x*0.65,dy,half.z*rng.randf_range(0.93,1.07))
				if level%2==0:
					p = Vector3(p.z,p.y,p.x)
					block = Vector3(block.z,block.y,block.x)
				s.box(root,p,block,Shapes.tinted(stone,rng,0.064))
		if level in [2,7,9]:
			s.box(root,Vector3.UP*level*dy,Vector3(half.x*2.045,0.034,half.z*2.045),brass+":gloss")
	var top := Vector3.UP*extent.y
	var unit := minf(extent.x,extent.z)/18.0
	for z: int in range(-8,9):
		for x: int in range(-8,9):
			var r := Vector2(x,z).length()
			if r > 8.5:
				continue
			var rim := r>7.45
			var color := brass+":gloss" if rim else ("9d6848" if r>6.5 else "46353b")
			var h := 0.19 if rim else 0.085
			s.box(root,top+Vector3(x*unit,h*0.5,z*unit),Vector3(unit,h,unit),color)
	for k: int in 48:
		var pos := top+Vector3(rng.randf_range(-0.28,0.28),0.093+k*0.0004,rng.randf_range(-0.28,0.28))
		var tint := "ff7934:glow" if k%9==0 else Shapes.tinted("746264",rng,0.21)
		s.box(root,pos,Vector3(0.122,0.018,0.088),tint)
	for side: int in 4:
		var face := Node3D.new()
		root.add_child(face)
		face.rotation.y=side*PI/2
		for i: int in 7:
			var pos := Vector3((i-3)*0.139,1.41+rng.randf_range(-0.12,0.24),extent.z*0.5)
			s.tilted_box(face,pos,Vector3(0.115,rng.randf_range(0.46,0.85),0.023),"dbab58" if i%3 else "8f492e",Vector3(-0.095,0,0.08*sin(i)))
			for stroke: int in 4:
				s.box(face,pos+Vector3(0,stroke*0.074-0.07,0.035),Vector3(0.044+0.02*(stroke%2),0.032,0.019),"902e1e")
	for z: int in range(-31,32):
		for x: int in range(-31,32):
			var r := Vector2(x,z).length()
			if (x < 0 and abs(z) < -0.48*x) or rng.randf()<0.094:
				continue
			var ink := minf(absf(r-16),minf(absf(r-22),absf(r-29))) < 0.55
			var tick := r>17 and r<27 and absf(sin(atan2(z,x)*9.0))<0.18
			if ink or tick:
				var tone := "a8573e" if tick else "362938"
				s.box(root,Vector3(x*0.074,0.026,z*0.074),Vector3(0.075,0.015,0.075),tone)
	for i: int in 88:
		var p := Vector3.FORWARD.rotated(Vector3.UP,rng.randf()*TAU)*rng.randf_range(0.9,1.42)
		p.y = 0.043+0.002*(i%9)
		s.tilted_box(root,p,Vector3(0.112,0.013,0.207 if i%4==0 else 0.09),["44323b","372b35","96513b","ddad53"][i%4],Vector3(0,rng.randf()*TAU,0))


## Break across a bleached pole. Only the hoist and part of the embroidered
## character survive. Each row of thread follows the folds in the turf.
static func standard(s: Shapes, root: Node3D, look: Dictionary) -> void:
	var cloth := String(look["cloth"])
	var trim := String(look["trim"])
	var rng := Shapes.spot_rng(root.position,34)
	s.tilted_box(root,Vector3(-0.24,0.23,0),Vector3(0.11,0.58,0.10),"593628",Vector3(0,0,0.51))
	for i: int in 5:
		s.box(root,Vector3(-0.33-0.02*i,0.5,0.015*(i-2)),Vector3(0.025,rng.randf_range(0.05,0.19),0.03),"dfb379")
	s.tilted_box(root,Vector3(0,0.125,0),Vector3(2.4,0.098,0.098),"6c4331",Vector3(0,0,-0.051))
	var glyph: Array[String] = ["...#####.",".##......",".#.......",".#######.",".#....#..",".#....#..","#########","..#...#..",".#.....#."]
	for x: int in 21:
		var h := 0.08+0.043*sin(0.9*x)+0.022*cos(1.7*x)
		var edge := rng.randi_range(9,16)-(absi(x-8)>>2)
		for y: int in edge:
			var stitch := x<2 or y<2 or x==20
			if x in range(6,15) and y in range(5,14):
				stitch = glyph[y-5][x-6]=="#"
			var pos := Vector3((x-10)*0.076,h+y*0.002,0.1+y*0.076)
			s.box(root,pos,Vector3(0.077,0.058,0.077),trim if stitch else Shapes.tinted(cloth,rng))


## A bank of leaves heaped up against a cliff. The centre of the
## drift is deep, the windward edge only one or two blades thick.
static func litter(s: Shapes, root: Node3D, w: float, d: float, tones: Array) -> void:
	var rng := Shapes.spot_rng(root.position, 447)
	for i: int in 116:
		var along := rng.randf_range(-0.5,0.5)
		var across := rng.randf_range(-0.48,0.48)
		var depth := maxf(0.0,0.16-absf(across)*0.4-absf(along)*0.13)
		var p := Vector3(along*w,0.047+depth*rng.randf(),across*d)
		var rot := Vector3(rng.randf_range(-0.3,0.28),rng.randf()*PI,rng.randf_range(-0.15,0.35))
		s.tilted_box(root,p,Vector3(0.084,0.028,rng.randf_range(0.114,0.202)),String(tones[rng.randi()%tones.size()]),rot)

static func worn_slab(s: Shapes, root: Node3D, extent: Vector3, stone: Array) -> void:
	for row: int in 9:
		var length := extent.x*(1.0-0.011*pow(row-4,2))
		var height := extent.y*(1.0-0.02*absf(row-4))
		s.box(root,Vector3(0,height*0.5,(row-4)*extent.z/9),Vector3(length,height,extent.z/9),String(stone[row%stone.size()]))
		for mark: int in 3:
			var x := -0.53+mark*0.36+0.036*row
			if row+mark<3 or row+mark>8:
				continue
			s.box(root,Vector3(x,height+0.004,(row-4)*extent.z/9),Vector3(0.054+0.014*row,0.016,extent.z/9),"ae9778")
