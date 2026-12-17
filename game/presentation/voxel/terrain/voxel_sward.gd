extends RefCounted

## Soft ground with two distinct scales of growth. The same fields choose the
## height of a clump and how much of its green has ripened into gold. Wear is
## sampled from furnishings and the animals' own ranges, never from collisions.
var _patch := FastNoiseLite.new()
var _edge := FastNoiseLite.new()
var _grazed: Array[Rect2] = []
var _bare: Array[Rect2] = []
var _rng := RandomNumberGenerator.new()
var _height: float
var _gold: float
var _density: float
var _pollen: float
var _tips: Color

func _init(style: Dictionary, layout: Dictionary, pieces: Array[Dictionary]) -> void:
	_patch.frequency = 0.0052
	_patch.fractal_octaves = 3
	_patch.seed = 210
	_edge.frequency = 0.025
	_edge.fractal_octaves = 2
	_edge.seed = 171
	_rng.seed = 3551
	_height = float(style["height"])
	_gold = float(style["ripe"])
	_density = float(style["density"])
	_pollen = float(style["flowers"])
	_tips = Color(String(style["tips"])).srgb_to_linear()
	for group: Dictionary in layout.get("critters", []):
		if group.get("kind") == "sheep":
			var bounds: Array = group["rect"]
			_grazed.append(Rect2(bounds[0],bounds[1],bounds[2]-bounds[0],bounds[3]-bounds[1]))
	for prop: Dictionary in pieces:
		_wear(prop,46.0 if prop["kind"]=="campfire" else 10.0)
	for prop: Dictionary in layout.get("props", []):
		if prop["kind"] in ["rug","bedroll","straw_patch","lost_pack","rope_coil"]:
			_wear(prop,6.0)

func _wear(prop: Dictionary, margin: float) -> void:
	var at: Array = prop["at"]
	var wh: Array = prop.get("size",[32,32])
	var size := Vector2(wh[0],wh[1])
	if posmod(roundi(float(prop.get("rotation",0))),180)==90:
		size = Vector2(size.y,size.x)
	_bare.append(Rect2(Vector2(at[0],at[1])-size*0.5,size).grow(margin))

static func _distance(p: Vector2, areas: Array[Rect2]) -> float:
	var nearest: float = 120.0
	for rect: Rect2 in areas:
		var delta: Vector2 = (p - rect.get_center()).abs() - rect.size*0.5
		nearest = minf(nearest, delta.max(Vector2.ZERO).length()+minf(0.0,maxf(delta.x,delta.y)))
	return nearest

func scatter(cover: VoxelFoliage, cell: Vector2i, p: Vector3, roadside: bool, fringe: bool) -> void:
	var at := Vector2(cell)
	var tuft: float = _edge.get_noise_2dv(at)
	var tall: float = smoothstep(-0.38,0.46,_patch.get_noise_2dv(at)+0.31*tuft)
	var grazed: float = smoothstep(-24.0,78.0,_distance(at,_grazed)+tuft*48.0)
	var clear: float = smoothstep(-6.0,55.0,_distance(at,_bare)+tuft*28.0)
	var reach: float = _height*(0.44+0.97*tall)*(0.43+0.57*grazed)*(0.22+0.78*clear)
	var density: float = _density*(0.62+0.45*tall)*(0.28+0.72*clear)
	if fringe:
		reach *= 1.26
	if roadside:
		reach *= 0.56
		density *= 0.72
	for i: int in 3:
		if _rng.randf() > density:
			continue
		var spot := p + Vector3(_rng.randf_range(-0.24,0.24),0.012,_rng.randf_range(-0.24,0.24))
		var shape: int = 0
		var height: float = clampf(reach*_rng.randf_range(0.67,1.27),0.16,1.57)
		if clear > 0.6 and tuft > 0.14 and _rng.randf() < _pollen:
			shape = 1 + posmod(floori(9.0*tall)+int(_rng.randf()<0.15),4)
			height = clampf(height,0.55,0.95)
		cover.plant(spot,shape,height,_rng.randf()*TAU)

## Warm ribbons follow hollows in the pasture. Store ripeness once per instance.
func ripeness(p: Vector3) -> float:
	var where := Vector2(p.x,p.z)*32.0
	return clampf(_gold + _patch.get_noise_2d(where.x+677.0,where.y*1.54)*1.53 + _edge.get_noise_2dv(where)*0.31,0.0,1.0)

## Narrow blades made of folded, tapering ribbons instead of solid prisms.
## Their normals lean toward the sky so the reverse face catches soft light.
func blades(surface: SurfaceTool, greens: Array) -> void:
	for i: int in 10:
		var angle: float = i*2.39996
		var out := Vector3(sin(angle),0,cos(angle))
		var wing := out.cross(Vector3.UP)
		var high: float = 0.29 + posmod(7*i+3,11)*0.038
		var lean: float = 0.14 + (i%4)*0.047
		var tone := Color(String(greens[1+i%2])).srgb_to_linear()
		var root := out*(0.04+(i%5)*0.035)
		var head := root + Vector3.UP*high + out*lean
		var knee := root + Vector3.UP*(high*0.58) + out*lean*0.24
		var span: Vector3 = wing*(0.032+0.006*(i%4))
		var normal := (Vector3.UP+out*0.45).normalized()
		_strip(surface,root,knee,span,span*0.8,normal,Color(String(greens[0])).srgb_to_linear(),tone)
		_strip(surface,knee,head,span*0.8,span*0.12,normal,tone,tone.lerp(_tips,0.18+0.05*(i%3)))
		if i==2 or i==5 or i==8:
			var grain := head + Vector3.UP*0.145 + out*0.084
			_strip(surface,head,grain,span*0.70,span*0.31,normal,tone.lerp(_tips,0.51),_tips)

## A tussock on the bank of a track. Drooping leaves below a pair of
## feathered heads, each tied to the same root as the blades it rises from.
## Reuse the meadow's contact trail, light and wind with a single mesh.
static func plumes(surface: SurfaceTool, greens: Array) -> void:
	var shade := Color(String(greens[0])).srgb_to_linear()
	var straw := Color(String(greens[3])).srgb_to_linear()
	var silk := straw.lerp(Color("fff3cb").srgb_to_linear(),0.83)
	for i: int in 9:
		var out := Vector3(sin(i*2.39996),0,cos(i*2.39996))
		var lean := 0.19 + (i%4)*0.037
		var high := 0.46 - (i%4)*0.064
		var foot := out*(0.02 + (i%3)*0.036)
		var knee := foot + out*lean*0.28 + Vector3.UP*high*0.68
		var fold := foot + out*lean*0.72 + Vector3.UP*high
		var tip := foot + out*lean + Vector3.UP*(high - 0.038*(i%3))
		var edge := out.cross(Vector3.UP)*(0.021 + (i%3)*0.005)
		var normal := (Vector3.UP + out*0.58).normalized()
		var mid := Color(String(greens[1+i%2])).srgb_to_linear()
		var sun := mid.lerp(straw,0.62)
		_strip(surface,foot,knee,edge*0.7,edge,normal,shade,mid)
		_strip(surface,knee,fold,edge,edge*0.6,normal,mid,sun)
		_strip(surface,fold,tip,edge*0.6,edge*0.05,Vector3.UP,sun,straw)
	for i: int in 2:
		var out := Vector3.RIGHT if i==0 else Vector3(-0.62,0,0.785)
		var edge := out.cross(Vector3.UP)
		var base := out*0.046
		var head := base + out*0.048 + Vector3.UP*(0.49-i*0.081)
		var crest := head + out*0.049 + Vector3.UP*0.103
		var tip := crest + out*0.089 + Vector3.UP*0.079
		# Crossed ribbons retain a stem and a light-catching rim from either side.
		for axis: Vector3 in [edge,(out-Vector3.UP*0.6).normalized()]:
			_strip(surface,base,head,axis*0.012,axis*0.009,Vector3.UP,shade,straw)
			_strip(surface,head,crest,axis*0.012,axis*0.032,Vector3.UP,straw,silk)
			_strip(surface,crest,tip,axis*0.032,axis*0.002,Vector3.UP,silk,silk)


static func _strip(mesh: SurfaceTool, a: Vector3, b: Vector3, low: Vector3, high: Vector3, normal: Vector3, foot: Color, tip: Color) -> void:
	mesh.set_normal(normal)
	var points := [a-low,a+low,b+high,b-high]
	for index: int in [0,1,2,0,2,3]:
		mesh.set_color(foot if index<2 else tip)
		mesh.add_vertex(points[index])
