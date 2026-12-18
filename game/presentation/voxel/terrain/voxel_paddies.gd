extends RefCounted

## Flooded paddies use the stream renderer. Low, irregular stone courses run
## along the slope, with grass in the joints. Leave the inlet and the passage
## the ducks use clear, even when a bank would normally cut across them.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
var _runs: Array[PackedVector2Array] = []
var _inlets: Array[Rect2] = []


func _init(props: Array) -> void:
	for piece: Dictionary in props:
		if piece["kind"] == "duck_family":
			var a: Array = piece["at"]
			var b: Array = piece["roost"]
			_runs.append(PackedVector2Array([Vector2(a[0],a[1]),Vector2(b[0],b[1])]))
		elif piece["kind"] == "scoop_wheel":
			var at: Array = piece["at"]
			var size: Array = piece["size"]
			var extent := Vector2(size[0],size[1])
			_inlets.append(Rect2(Vector2(at[0],at[1])-extent*0.5,extent))


func _channel(at: Vector2) -> bool:
	for run: PackedVector2Array in _runs:
		if at.distance_squared_to(Geometry2D.get_closest_point_to_segment(at,run[0],run[1])) < 54.0*54.0:
			return true
	for inlet: Rect2 in _inlets:
		if inlet.has_point(at):
			return true
	return false


## Return true for open water, false for a dry bank. The long courses
## meander together. Stagger the short ends from terrace to terrace.
func plant(ground: VoxelGround, cell: Vector2i, style: Dictionary, level: float) -> bool:
	var p := VoxelMapGeometry.point(Vector2(cell),level)
	if _channel(Vector2(cell)):
		return true
	var plots: Array = style["plots"]
	var across := float(plots[0])
	var down := float(plots[1])
	var x := cell.x/16.0
	var z := cell.y/16.0
	var along := z+2.6*sin(0.112*x)+1.2*sin(0.169*x+0.13*z)
	var tier := floori(along/down)
	var across_tier := x+0.91*sin(z*0.239)+tier*9.37
	var strip := floori(across_tier/across)
	var mark := Shapes.place_seed(cell.x,cell.y)
	var band := fposmod(along,down)
	var end := fposmod(across_tier,across)
	if band < 1.0 or end < 1.0:
		_bank(ground,p,style,mark,band < 1.0)
		return false
	# Plant at different stages: young bright shoots in water, older heads
	# bending over the margins. Some strips still reflect only the sky.
	var batch := Shapes.place_seed(strip,tier,78)
	if ground.foliage == null or batch%8 == 0 or mark%13 == 0:
		return true
	var row := floori(band) if batch%3 != 0 else floori(end)
	if row%2 == 0 or band > down-0.56 or end > across-0.64:
		return true
	var mature := batch%5 < 2
	var sizes: Array = style["size"]
	var height := lerpf(sizes[0],sizes[1],float(batch%13)/12.0)
	var axis := Vector3.RIGHT if batch%3 != 0 else Vector3.BACK
	var drift := Vector3((mark%5-2)*0.018,0,((mark>>4)%5-2)*0.016)
	for i: int in (1 if mature else 2):
		var spot := p+drift+axis*(0.0 if mature else i*0.24-0.12)
		var scale := height*(0.92+float((mark>>(i+2))%9)*0.02)
		ground.foliage.plant(spot,VoxelFoliage.RICE if mature else 0,scale,mark%97*0.062+i)
	return true


func _bank(ground: VoxelGround, p: Vector3, style: Dictionary, mark: int, long_side: bool) -> void:
	var s := ground.shapes
	var root := ground.parent
	var stones: Array = style["stones"]
	var bund: Array = style["bund"]
	var height := (0.18 if long_side else 0.09)+0.018*(mark%4)
	s.box(root,p+Vector3.UP*(height-0.24)*0.5,Vector3(0.5,height+0.24,0.5),style["mud"])
	var axis := Vector3.BACK if long_side else Vector3.RIGHT
	var across := Vector3.RIGHT if long_side else Vector3.BACK
	for side: float in [-1.0,1.0]:
		var wide := 0.39+0.029*((mark>>3)%4)
		var rock := p+across*side*0.125+axis*0.07+Vector3.UP*(height-0.062+side*0.016)
		s.box(root,rock,across*0.25+Vector3.UP*0.134+axis*wide,stones[posmod(mark+int(side),stones.size())])
	var cap := p+Vector3.UP*(height+0.036)
	s.box(root,cap,across*0.5+Vector3.UP*0.07+axis*0.42,bund[(mark>>7)%bund.size()])
	if mark%5 < 2 and ground.foliage != null:
		ground.foliage.plant(cap+axis*0.14+Vector3.UP*0.035,0,0.54+0.055*(mark%6),mark%47*0.13)
