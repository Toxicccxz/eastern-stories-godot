extends Node3D

## The upper stone and its off-centre feed eye move together. Rice leaves
## through a fixed wooden spout in small bursts as the stone goes round.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const Town = preload("res://presentation/voxel/props/voxel_town.gd")
const STONE := ["726d60","8f8270","908674","aa9c87","b3a68e"]
var _runner := Node3D.new()
var _miller := Miller.new()
var _rice: Array[Node3D] = []
var _turn := 0.0
var _elapsed := 0.0
var _lip: Vector3


func build(s: Shapes, block: Node3D, span: float, air: VoxelAmbience, look: Dictionary) -> void:
	name = "RunningMill"
	block.add_child(self)
	var r := span * 0.309
	# The fixed base rests on a crossed oak frame. Its shallow trough
	# falls a little below the bedstone.
	for side: float in [-1.0,1.0]:
		s.box(self,Vector3(r*side*0.54,0.24,0),Vector3(0.21,0.48,r*1.55),"4b261b")
		s.box(self,Vector3(0,0.35,r*side*0.44),Vector3(r*1.87,0.18,0.2),"8e5732")
	_layer(s,self,r*1.08,0.53,0.18,0)
	_layer(s,self,r*0.83,0.74,0.25,1)
	add_child(_runner)
	_layer(s,_runner,r*0.81,1.047,0.34,3)
	for i: int in 16:
		var a := TAU*i/16
		var radial := Vector3(sin(a),0,cos(a))
		if i!=0:
			s.tilted_box(self,radial*r*1.025+Vector3.UP*0.655,Vector3(r*0.42,0.12,0.12),STONE[i%3],Vector3(0,a,0))
		s.tilted_box(_runner,radial*r*0.796+Vector3.UP*1.05,Vector3(0.038,0.235,0.047),STONE[i%2],Vector3(0,a,0))
		if i%2==1:
			s.tilted_box(_runner,radial*r*0.57+Vector3.UP*1.22,Vector3(0.043,0.014,r*0.32),"7c725e",Vector3(0,a+0.26,0))
	s.box(_runner,Vector3(0,1.31,0),Vector3(0.17,0.19,0.18),"493327")
	s.box(_runner,Vector3(0.24*r,1.412,0),Vector3(r*0.74,0.15,0.16),"a26132")
	var pin := Vector3(0.495*r,1.586,0)
	s.box(_runner,pin,Vector3(0.116,0.345,0.122),"763922")
	s.box(_runner,pin+Vector3.UP*0.17,Vector3(0.143,0.061,0.149),"e2af61")
	_miller.configure(look)
	_miller.position = Vector3(-0.32*span,0,-0.37*span)
	_miller.rotation.y = atan2(-_miller.position.x,-_miller.position.z)
	_miller.air = air
	_miller.centre = block.position + Vector3.UP
	_miller.runner = _runner
	_miller.pin = pin
	add_child(_miller)
	s.box(_runner,Vector3(-r*0.38,1.227,0),Vector3(0.23,0.025,0.24),"30231e")
	for i: int in 11:
		s.box(_runner,Vector3(-r*0.38+0.074*cos(i*2.5),1.25+i%3*0.018,0.078*sin(i*2.5)),Vector3(0.061,0.043,0.075),"dcaa54")
	_lip = Vector3(0,0.53,r*1.18)
	# A shallow bamboo measure directly under the chute.
	var pan := Vector3(0,0.055,r*1.234)
	s.box(self,pan,Vector3(0.64,0.09,0.43),"956135")
	for side: float in [-1.0,1.0]:
		s.box(self,pan+Vector3(side*0.299,0.06,0),Vector3(0.051,0.185,0.476),"b4773f")
		s.box(self,pan+Vector3(0,0.06,side*0.208),Vector3(0.558,0.185,0.044),"c0894e")
	s.tilted_box(self,_lip+Vector3(0,0.03,-0.14),Vector3(0.33,0.064,0.35),"8c5330",Vector3(0.33,0,0))
	for i: int in 13:
		var grain := Node3D.new()
		add_child(grain)
		s.box(grain,Vector3.ZERO,Vector3(0.032,0.028,0.061),"ffe3a1" if i%3 else "d09b54")
		_rice.append(grain)
		s.box(self,Vector3(0.152*cos(i*1.7),0.114+0.012*(i%3),r*1.22+0.063*sin(i*1.4)),Vector3(0.11,0.07,0.067),"ebc679")
	_process(0.0)


func _layer(s: Shapes, parent: Node3D, r: float, y: float, h: float, shade: int) -> void:
	var step := r/9
	for i: int in 18:
		var z := (i-8.5)*step
		var half := roundf(sqrt(r*r-z*z)/step)*step
		s.box(parent,Vector3(0,y,z),Vector3(2*half,h,step),STONE[shade+int(i%5==2)])


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_elapsed += delta
	var flow := smoothstep(-0.94,0.24,sin(_elapsed*1.38)+0.28*cos(_elapsed*2.54))
	if not _miller.visible:
		flow = 0.0
	else:
		_turn += delta*(0.18+1.11*flow)
	_runner.rotation.y = _turn
	for i: int in _rice.size():
		var t := fposmod(_elapsed*2.72+i*0.313,1.0)
		var grain := _rice[i]
		grain.visible = t < 0.805 and flow > (i%5)*0.15
		grain.position = _lip+Vector3(0.032*(i%5-2),-0.61*t*t,t*0.081)
		grain.rotation.x = t*4.3+i


## A hand mill uses a long forked push rod. Each arm of the fork connects
## the hand to the eccentric pin, even as the miller leans into the stroke.
class Miller extends Town.Bystander:
	var runner: Node3D
	var pin: Vector3
	var hafts: Array[Node3D] = []

	func _prop() -> void:
		for i: int in 2:
			var rod := Node3D.new()
			add_child(rod)
			_held(rod,Vector3.ZERO,Vector3(0.062,0.061,1.0),"a76635")
			hafts.append(rod)

	func _work() -> void:
		var handle := to_local(runner.to_global(pin))
		var bend := smoothstep(0.86,1.55,handle.z)
		torso.rotation = Vector3(0.06+0.35*bend,handle.x*0.67,0)
		var hip := Vector3.UP*0.59
		torso.position = hip-torso.basis*hip+Vector3.UP*_breath()
		for i: int in 2:
			arms[i].rotation = Vector3(-1.27-0.54*bend,handle.x*0.41,(1-2*i)*0.32)
			var reach := to_local(hand(i))-handle
			var rod := Basis.looking_at(reach,Vector3.RIGHT).scaled_local(Vector3(1,1,reach.length()))
			hafts[i].transform = Transform3D(rod,handle+reach*0.5)
