extends RefCounted

## Gardens, yards and temple grounds (美术规划 group D): a pavilion (whole, or leaning and
## falling in), a rockery of holed stones, lotus on a pond, a swing frame, thorny brambles, a
## stone table with drum stools and a round gateway in a garden wall; white stone balustrades
## (with a rail seat), stair flights, a pavilion's posts and its glazed roof held up over open
## ground, steles, a bronze censer, stone lanterns, camellia beds, single strange stones,
## columns (one with a dragon coiling up it) and the carved gateways of a hall, the long
## plastered wall round a compound, a city wall and a city gate with its 城楼. Sizes and colours
## from the data.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const FloweringBush = preload("res://presentation/voxel/props/voxel_flowering_bush.gd")
const Joinery = preload("res://presentation/voxel/props/voxel_garden_joinery.gd")
const Gallery = preload("res://presentation/voxel/props/voxel_gallery.gd")
const Town = preload("res://presentation/voxel/props/voxel_town.gd")
const Lily = preload("res://presentation/voxel/props/voxel_water_lily.gd")
const SoundingStone = preload("res://presentation/voxel/props/voxel_sounding_stone.gd")
var s: Shapes
var root: Node3D
var rng: RandomNumberGenerator
var ambience: VoxelAmbience
var canal_water: VoxelWater
var ties: Dictionary[String, Array] = {}
var _vat_perches: Dictionary[String, Vector3] = {}
var data: Dictionary

func draw(shapes: Shapes, parent: Node3D, look: Dictionary, w: float, d: float) -> bool:
	s = shapes
	root = parent
	data = look
	match String(look["kind"]):
		"pavilion": _pavilion(w,d)
		"dry_shaft": Gallery.new(s,root,data).shaft(w,d)
		"lath_window": Gallery.new(s,root,data).window(w,ambience)
		"gallery_eaves": Gallery.new(s,root,data).eaves(w,d)
		"root_shoot": Gallery.new(s,root,data).shoot(ambience)
		"rockery": _rockery(w,d)
		"lotus": _lotus(w,d)
		"swing_frame": _swing_frame(w,d)
		"thorns": _thorns(w,d)
		"stone_table": _stone_table(w)
		"moon_gate": _moon_gate(w)
		"screen_wall": _screen_wall(w,d)
		"balustrade": _balustrade(w,d)
		"stair_flight": _stair_flight(w,d)
		"pavilion_post": _post(float(data.get("height",2.7)),String(data.get("column","9c3a2c")),true)
		"column": _post(float(data.get("height",3.1)),String(data.get("column","7a4a32")),false)
		"pavilion_roof": _pavilion_roof(w,d)
		"stele": _stele(w,d)
		"censer": _censer(w)
		"stone_lantern": _stone_lantern()
		"camellia_bed": _camellia_bed(w,d)
		"strange_stone": _strange_stone(w,d)
		"gate_frame": _gate_frame(w,d)
		"compound_wall": _compound_wall(w,d)
		"herb_bed": _herb_bed(w,d)
		"overpass": _overpass(w,d)
		"stair_run": _stair_run(w,d)
		"jade_dais": _jade_dais(w,d)
		"orchid": _orchid(w,d)
		"city_wall": _city_wall(w,d)
		"gate_tower": _gate_tower(w,d)
		"bronze_vat": _bronze_vat(w)
		"canal": _canal(w,d)
		"marble_bridge": _marble_bridge(w,d)
		"sundial": _sundial(w)
		"bronze_tortoise": _bronze_tortoise(w)
		"gate_cheek": _gate_cheek(w,d)
		"wall_lantern": _wall_lantern()
		"wisteria_trellis": _wisteria_trellis(w,d)
		_:
			return false
	return true

func _colors(key: String, fallback: Array) -> Array:
	return data.get(key,fallback)

func _pick(colors: Array) -> String:
	return String(colors[rng.randi_range(0,colors.size()-1)])

## 亭: posts on a stone plinth under a hipped roof with lifted corners, benches between the
## posts. `ruined`: the roof sags and has lost tiles, a post has gone, weeds on the plinth
## (场院's 亭子似乎也快要倒塌了).
func _pavilion(w: float, d: float) -> void:
	var ruined: bool = data.get("ruined",false)
	var posts: String = String(data.get("posts","9c3a2c"))
	var timber: String = String(data.get("timber","5f4331"))
	var height: float = float(data.get("height",2.6))
	s.box(root,Vector3(0,0.15,0),Vector3(w,0.3,d),String(data.get("plinth","9a998c")))
	s.box(root,Vector3(0,0.31,0),Vector3(w-0.2,0.03,d-0.2),"aaa99a")
	var corners: Array[Vector2] = [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]
	var frame := Node3D.new()
	root.add_child(frame)
	if ruined:
		frame.rotation = Vector3(0.07,0,-0.1)
	for i: int in corners.size():
		var c: Vector2 = corners[i]
		var at := Vector3(c.x*(w/2-0.3),0.3,c.y*(d/2-0.3))
		if ruined and i==1:
			# The fallen post lies across the plinth.
			s.tilted_box(root,at+Vector3(-0.6,0.1,0.2),Vector3(0.22,0.22,height),posts,Vector3(PI/2,0.5,0))
			continue
		s.box(frame,at+Vector3(0,height/2,0),Vector3(0.22,height,0.22),posts)
	for side: int in 4:
		if side==2:
			continue
		var c0: Vector2 = corners[side]
		var c1: Vector2 = corners[(side+1)%4]
		var mid := Vector3((c0.x+c1.x)*0.5*(w/2-0.3),0.75,(c0.y+c1.y)*0.5*(d/2-0.3))
		var along_x: bool = c0.y==c1.y
		s.box(frame,mid,Vector3(w-0.7,0.08,0.3) if along_x else Vector3(0.3,0.08,d-0.7),timber)
	var tint := Color(String(data.get("roof","3f4a52")))
	var top: float = 0.3+height
	s.box(frame,Vector3(0,top,0),Vector3(w-0.3,0.18,d-0.3),timber)
	if data.get("swept",false):
		# A small pavilion uses the same bracketed canopy as an open gate.
		var roof := Node3D.new()
		frame.add_child(roof)
		roof.position.y = top
		var cover := {"roof":tint.to_html(false)+":gloss","timber":posts,"frieze":"185857",
			"rise":0.94,"overhang":0.34,"finial":data.get("finial","c9a24a")}
		Joinery.new(s,roof,cover).canopy(w,d,ambience)
		return
	var rows: int = ceili((d+0.8)/0.37)
	var cols: int = ceili((w+0.8)/0.37)
	for z: int in rows:
		for x: int in cols:
			var px: float = -(w+0.8)/2+0.185+x*0.37
			var pz: float = -(d+0.8)/2+0.185+z*0.37
			var inset: float = minf((w+0.8)/2-absf(px),(d+0.8)/2-absf(pz))
			if ruined and rng.randf()<0.22:
				continue
			var corner: float = pow(1.0-clampf(inset/0.9,0.0,1.0),3)*0.35
			var rise: float = minf(1.2,inset*0.75)
			s.box(frame,Vector3(px,top+0.15+rise+corner,pz),Vector3(0.38,0.12,0.38),tint.lightened(((x+z)%3)*0.03).to_html(false))
	s.box(frame,Vector3(0,top+1.45,0),Vector3(0.3,0.4,0.3),String(data.get("finial","b89548")))
	if ruined:
		for weed: int in 8:
			var at := Vector3(rng.randf_range(-0.45,0.45)*w,0.32,rng.randf_range(-0.45,0.45)*d)
			s.box(root,at+Vector3(0,0.12,0),Vector3(0.14,0.24,0.14),_pick(["6f7a40","7f8a4a","5d6a3a"]))
		for tile: int in 6:
			s.tilted_box(root,Vector3(rng.randf_range(-0.5,0.5)*w,0.34,rng.randf_range(-0.5,0.5)*d),Vector3(0.36,0.06,0.3),tint.darkened(0.1).to_html(false),Vector3(rng.randf()*0.4,rng.randf()*TAU,0))

## 假山: a pile of pale holed lake stones, tall and lean, moss in its hollows. `scale`: the
## stones' size (a garden's great pile, 一块叠着一块).
func _rockery(w: float, d: float) -> void:
	var height: float = float(data.get("height",2.2))
	if data.get("pierced",false):
		const PiercedStone = preload("res://presentation/voxel/props/voxel_pierced_stone.gd")
		PiercedStone.draw(s,root,w,d,height,data)
		return
	var stone: Array = _colors("colors",["a8a89c","b6b5a8","9a9a8e","c2c0b2"])
	if data.get("vines",false):
		_lake_stones(_frame(0.0 if w>=d else PI/2),maxf(w,d),minf(w,d),height,stone)
		return
	var count: int = int(data.get("count",7))
	for i: int in count:
		var t: float = float(i)/count
		var at := Vector3(rng.randf_range(-0.32,0.32)*w*(1.0-t*0.6),t*height*0.85,rng.randf_range(-0.32,0.32)*d*(1.0-t*0.6))
		var size: float = rng.randf_range(0.5,0.9)*(1.15-t*0.5)*float(data.get("scale",1.0))
		s.shard(root,at+Vector3(0,size*0.4,0),Vector3(size*rng.randf_range(0.7,1.1),size*rng.randf_range(0.9,1.5),size*rng.randf_range(0.6,1.0)),_pick(stone),i*3,rng.randf()*TAU)
		if i%2==0:
			# The holes that make a lake stone: dark pockets on its face.
			s.box(root,at+Vector3(size*0.3,size*0.5,size*0.25),Vector3(0.14,0.16,0.08),"5f5f58")
		if rng.randf()<0.5:
			s.box(root,at+Vector3(0,size*0.95,0),Vector3(size*0.4,0.05,size*0.35),_pick(["5d7a45","6c8a4c"]))
	if data.get("pine",false):
		var trunk := Vector3(w*0.2,height*0.7,0)
		s.tilted_box(root,trunk,Vector3(0.12,0.9,0.12),"5b4636",Vector3(0,0,0.5))
		s.box(root,trunk+Vector3(0.4,0.45,0),Vector3(0.9,0.22,0.6),"2f5233")

## 太湖石 (flower2.c). Two leaning piers and a cap leave daylight through
## the stone. Shorter spurs grow out of the same weathered foot.
func _lake_stones(frame: Node3D, span: float, depth: float, h: float, stone: Array) -> void:
	var local := Shapes.spot_rng(root.position)
	var side := -1.0 if local.randf()<0.5 else 1.0
	var centre := side*span*0.073
	var ledge := h*local.randf_range(0.57,0.72)
	var cap := Vector3(centre,ledge,0)
	var foot := s.color(String(stone[0])).darkened(0.28).to_html(false)
	var middle := String(stone[mini(1,stone.size()-1)])
	var pale := String(stone[mini(2,stone.size()-1)])
	s.shard(frame,Vector3(0,h*0.08,0),Vector3(span*0.86,h*0.22,depth*0.83),foot,2)
	s.shard(frame,Vector3(0,h*0.20,0),Vector3(span*0.74,h*0.19,depth*0.66),middle,4)
	for sign_x: float in [-1.0,1.0]:
		var x := centre+sign_x*span*0.15
		var z := depth*local.randf_range(-0.06,0.06)
		var foot_pos := Vector3(x,ledge*0.52,z)
		s.shard(frame,foot_pos,Vector3(span*0.19,ledge*0.82,depth*0.49),stone[0],local.randi_range(0,7),0.08*sign_x)
		s.shard(frame,Vector3(x-sign_x*0.04,ledge*0.86,z),Vector3(span*0.17,ledge*0.36,depth*0.41),pale,3)
		var shoulder := h*local.randf_range(0.33,0.53)
		var spur := Vector3(sign_x*span*0.319,shoulder*0.54,-z)
		s.shard(frame,spur,Vector3(span*0.21,shoulder,depth*0.51),middle,6)
		s.shard(frame,spur+Vector3(0,shoulder*0.49,0),Vector3(span*0.15,shoulder*0.36,depth*0.37),stone[0],1)
		for i: int in 4:
			var base := Vector3(sign_x*(0.08+i*0.079)*span,h*0.158,depth*local.randf_range(0.22,0.33))
			s.shard(frame,base,Vector3(0.41,0.19,0.35),["627838","879748","495931"][i%3],i)
	s.shard(frame,cap,Vector3(span*0.53,h*0.219,depth*0.54),pale,5,side*0.09)
	var peak := Vector3(centre-side*span*0.106,(h+ledge)*0.5,-depth*0.05)
	s.shard(frame,peak,Vector3(span*0.19,h-ledge,depth*0.38),stone[0],local.randi_range(0,7),side*0.18)
	# Runners grow across the ledge before hanging down over its lip.
	for i: int in 4:
		var x := centre+side*span*(0.038+i*0.049)
		var z := depth*(0.20+0.036*sin(i*2.1))
		var top := Vector3(x,ledge+h*0.109,z)
		s.shard(frame,top,Vector3(0.39,0.117,depth*0.27),["506732","718a41"][i%2],i)
		s.box(frame,top+Vector3(0,0,depth*0.063),Vector3(0.061,0.05,depth*0.17),"50622b")
		var length := local.randi_range(4,9)
		for j: int in length:
			var tip := top+Vector3(0.048*sin(j+i),-j*0.115,depth*0.13)
			s.box(frame,tip,Vector3(0.057,0.144,0.05),"50622b")
			var turn := 1.0 if j%2 else -1.0
			s.tilted_box(frame,tip+Vector3(turn*0.059,0,0),Vector3(0.19,0.104,0.134),["5d8036","90ab4b","46662b"][(i+j)%3],Vector3(0.1,0.17*i,-turn*0.63))
			if j==length-1 and i%2==0:
				for k: int in 4:
					s.box(frame,tip+Vector3(0,-0.088-k*0.092,0),Vector3.ONE*(0.167-k*0.026),["79528f","9766af","b88dc9","deb9df"][k])


## Lotus pads on the water, a few flowers standing out of them (on water cells).
func _lotus(w: float, d: float) -> void:
	if data.has("skimmer"):
		Lily.new().bed(s, root, ambience, w, d, data)
		return
	var pads: Array = _colors("colors",["4f7a3c","5f8a46","6e9a4f"])
	var count: int = int(data.get("count",10))
	var level: float = float(data.get("level",-0.14))
	for i: int in count:
		var at := Vector3(rng.randf_range(-0.45,0.45)*w,level+0.02,rng.randf_range(-0.45,0.45)*d)
		var r: float = rng.randf_range(0.18,0.32)
		s.box(root,at,Vector3(r*2,0.02,r*2),_pick(pads))
		s.box(root,at+Vector3(r*0.5,0.012,0),Vector3(r*0.9,0.01,0.03),"3f5f32")
		if i%3==0:
			s.box(root,at+Vector3(0,0.25,0),Vector3(0.03,0.5,0.03),"4f7a3c")
			s.box(root,at+Vector3(0,0.55,0),Vector3(0.18,0.14,0.18),String(data.get("flower","e8a4b4")))
			s.box(root,at+Vector3(0,0.63,0),Vector3(0.1,0.06,0.1),"f4d0d8")

## 秋千架: two posts and a beam, the seat hanging by its ropes, or by one (`broken`) with
## the other trailing, grass grown up round its feet.
func _swing_frame(w: float, d: float) -> void:
	var wood: String = String(data.get("wood","6a5038"))
	var height: float = float(data.get("height",2.6))
	var broken: bool = data.get("broken",false)
	for x: float in [-w/2+0.12,w/2-0.12]:
		for z: float in [-0.25,0.25]:
			s.tilted_box(root,Vector3(x,height/2,z*0.5),Vector3(0.14,height,0.14),wood,Vector3(z*0.4,0,0))
	var beam := Node3D.new()
	root.add_child(beam)
	if broken:
		beam.rotation.z = 0.06
	s.box(beam,Vector3(0,height,0),Vector3(w,0.14,0.16),wood)
	var swing := Node3D.new()
	swing.position = Vector3(0,height,0)
	root.add_child(swing)
	var drop: float = height-0.6
	# The seat hangs inside the swaying node, so a broken one keeps its twist as it swings.
	var seat := Node3D.new()
	swing.add_child(seat)
	s.box(seat,Vector3(-0.35,-drop/2,0),Vector3(0.03,drop,0.03),"b09a6c")
	if broken:
		seat.rotation = Vector3(0.3,0,0.35)
		s.box(seat,Vector3(0.05,-drop*0.45,0.1),Vector3(0.03,drop*0.6,0.03),"b09a6c")
	else:
		s.box(seat,Vector3(0.35,-drop/2,0),Vector3(0.03,drop,0.03),"b09a6c")
	s.box(seat,Vector3(0,-drop,0),Vector3(0.85,0.06,0.3),"8a6a45")
	if ambience != null:
		ambience.sway(swing,root.position.x,0.05 if broken else 0.08)

## 荆棘: low tangled brambles, thorns and a few red hips (the ground they hold is blocked).
func _thorns(w: float, d: float) -> void:
	var stems: Array = _colors("colors",["4f4a2f","5d5636","6b6239","3f4a2c"])
	var count: int = maxi(4,floori(w*d*3.0))
	for i: int in count:
		var at := Vector3(rng.randf_range(-0.46,0.46)*w,0,rng.randf_range(-0.46,0.46)*d)
		var h: float = rng.randf_range(0.4,float(data.get("height",1.0)))
		s.tilted_box(root,at+Vector3(0,h/2,0),Vector3(0.05,h,0.05),_pick(stems),Vector3(rng.randf_range(-0.6,0.6),rng.randf()*TAU,rng.randf_range(-0.6,0.6)))
		s.shard(root,at+Vector3(0,h*0.4,0),Vector3(0.3,h*0.5,0.3),_pick(["4c5a33","5a6a3a","66733f"]),i)
		if i%4==0:
			s.box(root,at+Vector3(0.1,h*0.7,0.05),Vector3(0.06,0.06,0.06),"b8432f")

## 石桌石凳: a round stone table on a drum, four drum stools round it.
func _stone_table(w: float) -> void:
	var stone: Array = _colors("colors",["9a998c","a8a79a","8a8a7e"])
	s.box(root,Vector3(0,0.35,0),Vector3(0.4,0.7,0.4),String(stone[2]))
	for i: int in 6:
		var a: float = i*PI/6.0
		s.box(root,Vector3(0,0.74,0),Vector3(w*0.5*absf(cos(a))+w*0.18,0.1,w*0.5*absf(sin(a))+w*0.18),String(stone[0]))
	for i: int in 4:
		var a: float = i*TAU/4.0+PI/4
		s.box(root,Vector3(cos(a)*w*0.42,0.22,sin(a)*w*0.42),Vector3(0.32,0.44,0.32),String(stone[1]))
	if data.get("chess",false):
		s.box(root,Vector3(0,0.8,0),Vector3(0.5,0.015,0.5),"c9b98e")
		for i: int in 5:
			s.box(root,Vector3(rng.randf_range(-0.2,0.2),0.82,rng.randf_range(-0.2,0.2)),Vector3(0.05,0.03,0.05),["2a2622","efe8d6"][i%2])

## 月洞门: a round gateway set in a garden wall, its rim of grey brick; the opening itself is
## the 2D doorway (`w` its width), so this stands on the wall's line either side and above.
func _moon_gate(w: float) -> void:
	if data.get("trellis",false):
		Joinery.new(s,root,data).trellis(w)
		return
	var rim: Array = _colors("colors",["8a8d82","969888","7c7f76"])
	var r: float = w*0.5+0.35
	var centre := Vector3(0,r*0.95,0)
	for i: int in 24:
		var a: float = i*TAU/24.0
		var at: Vector3 = centre+Vector3(cos(a)*r,sin(a)*r,0)
		# The lower rim stays out of the opening the 2D doorway leaves.
		if at.y < 0.1 or absf(at.x) < w*0.5+0.12 and at.y < centre.y:
			continue
		s.box(root,at,Vector3(0.32,0.32,0.4),String(rim[i%rim.size()]))
	s.box(root,Vector3(0,centre.y+r+0.3,0),Vector3(w+1.6,0.2,0.5),String(data.get("cap","4a5560")))

## 影壁: a free-standing screen wall just inside a gate, tiled on top, a carved panel (`text`)
## in its middle, so no one sees straight in from the street.
func _screen_wall(w: float, d: float) -> void:
	var plaster: String = String(data.get("wall","d8d4c6"))
	var height: float = float(data.get("height",2.4))
	var along_x: bool = w>=d
	var length: float = maxf(w,d)
	s.box(root,Vector3(0,0.2,0),Vector3(length+0.1,0.4,0.6) if along_x else Vector3(0.6,0.4,length+0.1),"8a8a7e")
	s.box(root,Vector3(0,height/2,0),Vector3(length,height,0.4) if along_x else Vector3(0.4,height,length),plaster)
	var tint := Color(String(data.get("roof","343e46")))
	for i: int in ceili((length+0.4)/0.37):
		var t: float = -(length+0.4)/2+0.185+i*0.37
		for side: float in [-1.0,1.0]:
			s.box(root,Vector3(t,height+0.1,side*0.18) if along_x else Vector3(side*0.18,height+0.1,t),Vector3(0.38,0.12,0.4) if along_x else Vector3(0.4,0.12,0.38),tint.lightened((i%3)*0.03).to_html(false))
	s.box(root,Vector3(0,height+0.26,0),Vector3(length+0.5,0.16,0.2) if along_x else Vector3(0.2,0.16,length+0.5),tint.darkened(0.1).to_html(false))
	if data.has("cuts"):
		# Bare limewash with the edges flaked off along old sabre cuts.
		var wear := Shapes.spot_rng(root.position,65)
		for side: int in [-1,1]:
			for scar: int in 9:
				var x := wear.randf_range(-0.37,0.37)*length
				var y := wear.randf_range(0.42,0.77)*height
				var slope := wear.randf_range(-0.94,0.66)
				for step: int in wear.randi_range(3,7):
					var u := x+step*slope*0.069
					var v := y-step*0.071
					var pos := Vector3(u,v,side*0.206) if along_x else Vector3(side*0.206,v,u)
					var size := Vector3(0.064,0.084,0.019) if along_x else Vector3(0.019,0.084,0.064)
					s.box(root,pos,size,String(data["cuts"]) if step>0 else "c3ad8b")
		return
	var panel := Vector3(0,height*0.55,0.21) if along_x else Vector3(0.21,height*0.55,0)
	var face := Vector2(minf(length*0.45,1.4),minf(height*0.5,1.2))
	if data.get("mural",false) or data.get("cranes",false):
		face = Vector2(length*0.84,height*0.68)
	s.box(root,panel,Vector3(face.x,face.y,0.04) if along_x else Vector3(0.04,face.y,face.x),String(data.get("panel","8a8d82")))
	var out := Vector3(0,0,1) if along_x else Vector3(1,0,0)
	var across := Vector3(1,0,0) if along_x else Vector3(0,0,1)
	if data.get("mural",false):
		# latemoon5.c: 一幅大石壁画 — figures and hills carved in relief, standing proud of the face.
		var tones: Array = _colors("relief",["c8c2b2","b0a998","d4cfc2","9e9888"])
		for i: int in roundi(face.x*6):
			var t: float = rng.randf_range(-0.45,0.45)*face.x
			var y: float = panel.y+rng.randf_range(-0.42,0.38)*face.y
			var size := Vector3(rng.randf_range(0.08,0.3),rng.randf_range(0.08,0.4),0.05)
			s.box(root,panel+across*t+Vector3(0,y-panel.y,0)+out*0.04,Vector3(size.x,size.y,size.z) if along_x else Vector3(size.z,size.y,size.x),_pick(tones))
	if data.get("cranes",false):
		# uproom.c: 琉璃鹤照壁 — white cranes on the glazed face, red-crowned, a pine bough by them.
		for i: int in 3:
			var t: float = (i-1)*face.x*0.3
			var y: float = panel.y+(0.1 if i%2 else -0.2)
			var at: Vector3 = panel+across*t+Vector3(0,y-panel.y,0)+out*0.05
			s.box(root,at,Vector3(0.36,0.2,0.04) if along_x else Vector3(0.04,0.2,0.36),"f4f2ec")
			s.box(root,at+across*0.2+Vector3(0,0.2,0),Vector3(0.06,0.32,0.04) if along_x else Vector3(0.04,0.32,0.06),"f4f2ec")
			s.box(root,at+across*0.22+Vector3(0,0.38,0),Vector3(0.08,0.06,0.04) if along_x else Vector3(0.04,0.06,0.08),"c8382a")
			s.box(root,at-across*0.2,Vector3(0.14,0.12,0.04) if along_x else Vector3(0.04,0.12,0.14),"2a2a2a")
			for leg: float in [-0.04,0.06]:
				s.box(root,at+across*leg-Vector3(0,0.24,0),Vector3(0.025,0.3,0.03) if along_x else Vector3(0.03,0.3,0.025),"2a2a2a")
	if data.has("text"):
		var title := Label3D.new()
		title.text = VoxelLettering.words(data)
		title.position = panel+(Vector3(0,0,0.03) if along_x else Vector3(0.03,0,0))
		if not along_x:
			title.rotation.y = PI/2
		title.pixel_size = 0.012
		title.font_size = 64
		title.outline_size = 0
		title.modulate = Color(String(data.get("letters","9b2f25")))
		VoxelLettering.lay(title,face*0.9)
		root.add_child(title)

## A size laid along the box's long axis (x when `along_x`), else turned onto z.
func _along(along_x: bool, length: float, height: float, depth: float) -> Vector3:
	return Vector3(length,height,depth) if along_x else Vector3(depth,height,length)

## A child of the prop's root turned by `turn`, batched with it when the root is.
func _frame(turn: float) -> Node3D:
	var frame := Node3D.new()
	frame.rotation.y = turn
	root.add_child(frame)
	if s.merged.has(root):
		s.merge(frame,s.merged[root])
	return frame

## 白石栏杆: a stone kerb, posts with bud caps every half unit, a top rail and carved panels
## between, along the box's long side (a 16 px box at a way's edge). `jade`: the purest white
## (白玉); `wooden`: red lacquered wood; `seat`: a plank along it at sitting height (美人靠).
func _balustrade(w: float, d: float) -> void:
	var along_x: bool = w>=d
	var length: float = maxf(w,d)
	var depth: float = minf(w,d)
	var wooden: bool = data.get("wooden",false)
	var fallback: Array = ["d9d6cc","e8e5dc","c4c0b4"]
	if data.get("jade",false):
		fallback = ["e8ebe6","f5f6f1","d2d8d2"]
	elif wooden:
		fallback = ["8e3a2c","a8483a","6b2e24"]
	var colors: Array = _colors("colors",fallback)
	var height: float = float(data.get("height",0.85))
	# Old stone: by its place a post has lost its cap, a panel its corner.
	var vary: RandomNumberGenerator = Shapes.spot_rng(root.position)
	s.box(root,Vector3(0,0.06,0),_along(along_x,length,0.12,depth*0.9),String(data.get("kerb","5c3f2b" if wooden else "b4b0a3")))
	if data.get("carving","") in ["peacock","vine","plum","cloud"]:
		Joinery.new(s,_frame(0.0 if along_x else PI/2),data).carve(length,height,depth,colors,vary,ambience)
		return
	var count: int = maxi(1,roundi(length/0.5))
	for i: int in count+1:
		var t: float = -length/2+i*length/count
		var at: Vector3 = Vector3(t,0,0) if along_x else Vector3(0,0,t)
		s.box(root,at+Vector3(0,height/2+0.06,0),Vector3(0.13,height,0.13),String(colors[0]))
		if vary.randf()<0.08 and not data.get("peacocks",false):
			s.box(root,at+Vector3(0,height+0.1,0),Vector3(0.1,0.04,0.1),String(colors[2]))
		else:
			s.box(root,at+Vector3(0,height+0.14,0),Vector3(0.1,0.11,0.1),String(colors[1]))
		if data.get("peacocks",false):
			# bridge2.c: 二十个望柱头上各有一小孔雀 — a little peacock on each post, its tail down.
			s.box(root,at+Vector3(0,height+0.27,0),Vector3(0.08,0.12,0.12),"2f6a70")
			s.box(root,at+Vector3(0,height+0.37,0.04),Vector3(0.04,0.08,0.04),"3a7a8a")
			s.box(root,at+Vector3(0,height+0.2,-0.1),Vector3(0.1,0.04,0.14),"4a8a5a")
		if i<count:
			var mid: Vector3 = at+(Vector3(length/count/2,0,0) if along_x else Vector3(0,0,length/count/2))
			if vary.randf()<0.07:
				# A corner broken off the panel.
				var side: float = 1.0 if vary.randf()<0.5 else -1.0
				s.box(root,mid+Vector3(0,height*0.45+0.06,0)+(Vector3(side*0.06,0,0) if along_x else Vector3(0,0,side*0.06)),_along(along_x,length/count-0.29,height*0.5,0.06),String(colors[2]))
				s.box(root,mid+Vector3(0,height*0.34+0.06,0)+(Vector3(-side*(length/count/2-0.14),0,0) if along_x else Vector3(0,0,-side*(length/count/2-0.14))),_along(along_x,0.12,height*0.28,0.06),String(colors[2]))
			else:
				s.box(root,mid+Vector3(0,height*0.45+0.06,0),_along(along_x,length/count-0.17,height*0.5,0.06),String(colors[2]))
			s.box(root,mid+Vector3(0,height*0.45+0.06,0),_along(along_x,0.1,0.1,0.08),String(colors[1]))
	s.box(root,Vector3(0,height+0.05,0),_along(along_x,length,0.08,0.12),String(colors[1]))
	s.box(root,Vector3(0,0.18,0),_along(along_x,length,0.06,0.09),String(colors[1]))
	if data.get("seat",false):
		s.box(root,Vector3(0,0.44,0),_along(along_x,length,0.07,depth*0.95),String(data.get("seat_color",colors[1])))

## 白石阶: the treads of a stone stair drawn flat over the way (a stair is a 2D path; its rise is
## not shown): a nosing every `step` units across the climb (up is local -z), the riser's shade
## behind it, the middle worn paler where feet go.
func _stair_flight(w: float, d: float) -> void:
	var colors: Array = _colors("colors",["e2ded3","c9c4b6","f2efe8"])
	var count: int = maxi(1,floori(d/float(data.get("step",0.5))))
	if data.get("quartz",false):
		_quartz_steps(w,d,count,colors)
		return
	if data.has("veins"):
		_cut_treads(w,d,count,colors,data["veins"])
		return
	for i: int in count:
		var z: float = d/2-(i+0.5)*d/count
		s.box(root,Vector3(0,0.055,z+d/count*0.3),Vector3(w,0.02,d/count*0.32),String(colors[1]))
		s.box(root,Vector3(0,0.07,z+d/count*0.46),Vector3(w,0.03,0.05),String(colors[2]))
	s.box(root,Vector3(0,0.05,0),Vector3(w*0.36,0.012,d),String(data.get("worn",colors[0])))

## Stone flights laid across the slope. The centre treads are worn hollow
## and pale, the edges still rough. Keep all the courses at walking height.
func _quartz_steps(w: float, d: float, count: int, stones: Array) -> void:
	var vary := Shapes.spot_rng(root.position,138)
	var veins := _colors("veins",["839498","a9bcbf","b8c9c6"])
	var polish := String(data.get("worn","f1ecdc"))
	var border := minf(w*0.1,0.32)
	var span := w-2.0*border
	var stride := d/count
	# Sit just above the underlying hewn flags, below VoxelWetGround.LIFT.
	s.box(root,Vector3(0,0.033,0),Vector3(w,0.1,d),String(veins[0]))
	var front := d*0.5
	for row: int in count:
		var back := d*0.5-(row+1)*stride
		if row+1<count:
			back += stride*vary.randf_range(-0.13,0.13)
		var pieces := maxi(1,roundi(span/vary.randf_range(0.91,1.61)))
		var left := -span*0.5
		for piece: int in pieces:
			var right := span*0.5
			if piece+1<pieces:
				right = span*((piece+1+vary.randf_range(-0.29,0.29))/pieces-0.5)
			var at := Vector3((left+right)*0.5,0.092,(back+front)*0.5)
			var base := Color(String(stones[vary.randi_range(0,stones.size()-1)]))
			var wear := 1.0-smoothstep(0.04,0.43,absf(at.x/span))
			at.y += vary.randf_range(-0.002,0.002)-wear*0.003
			var tint := base.lerp(Color(polish),wear*vary.randf_range(0.18,0.59))
			_quartz_slab(at,Vector2(right-left,front-back),tint,veins,vary)
			left = right
		front = back
	for side: int in [-1,1]:
		_quartz_border(side*(w-border)*0.5,border,d,stones,vary)

## The cool return underneath shows through a missing corner of the nosing.
func _quartz_slab(at: Vector3, size: Vector2, stone: Color, veins: Array, vary: RandomNumberGenerator) -> void:
	var width := size.x-minf(size.x*0.1,vary.randf_range(0.04,0.075))
	var depth := size.y*vary.randf_range(0.902,0.962)
	var lip := minf(0.14,depth*0.25)
	var shade := stone.lerp(Color(String(veins[0])),0.48).to_html(false)
	s.box(root,at-Vector3(0,0.019,lip*0.5),Vector3(width,0.038,depth-lip),stone.to_html(false))
	var side := -1 if vary.randf()<0.5 else 1
	var chip := minf(width*0.39,0.073*vary.randi_range(2,5)) if vary.randf()<0.61 else 0.0
	var tip := at+Vector3(-side*chip*0.5,-0.017,(depth-lip)*0.5)
	s.box(root,tip,Vector3(width-chip,0.033,lip),stone.lightened(vary.randf_range(0.06,0.25)).to_html(false))
	if chip>0.0:
		var nick := at+Vector3(side*(width-chip)*0.5,-0.019,depth*0.5-lip*0.68)
		s.box(root,nick,Vector3(chip,0.033,lip*0.64),shade)
	if vary.randf()<0.34 and veins.size()>1:
		# A short seam of inclusions from the joint. Just one facet
		# catches the sky when the light turns.
		var tone := String(veins[vary.randi_range(1,veins.size()-1)])
		var cell := minf(0.096,minf(width,depth)*0.16)
		for i: int in vary.randi_range(2,5):
			var corner := at+Vector3(side*(width*0.5-(i+0.5)*cell),0.001,lip*0.53-i*cell*0.74)
			s.box(root,corner,Vector3(cell,0.007,cell*0.91),"d8e6de:gloss" if i==1 else tone)

## Long binding stones break at different joints on either side. Small
## pads of moss catch in the gaps where a flake has split off the rim.
func _quartz_border(x: float, width: float, d: float, stones: Array, vary: RandomNumberGenerator) -> void:
	var z := -d*0.5
	while z<d*0.5:
		var span := vary.randf_range(0.76,1.64)
		if d*0.5-z<span+0.46:
			span = d*0.5-z
		var stone := Color(String(stones[vary.randi_range(0,stones.size()-1)])).darkened(vary.randf_range(0.07,0.16))
		var top := vary.randf_range(0.14,0.19)
		var chipped := vary.randf()<0.46
		var cut := span*vary.randf_range(0.12,0.26) if chipped else 0.0
		var at := Vector3(x,top,z+span*0.5)
		s.box(root,at-Vector3.UP*0.092,Vector3(width*0.94,0.1,span*0.968),stone.darkened(0.17).to_html(false))
		s.box(root,at-Vector3(0,0.028,cut*0.5),Vector3(width*0.92,0.056,span*0.963-cut),stone.to_html(false))
		if chipped:
			var edge := Vector3(x,top-0.042,z+span-cut*0.7)
			for i: int in 4:
				var block := width*vary.randf_range(0.17,0.31)
				var patch := edge+Vector3((i-1.5)*width*0.18,0.005*i,vary.randf_range(-0.3,0.3)*cut)
				s.box(root,patch,Vector3(block,0.03,cut*0.34),["65734a","74834f","85924e","9b9f63"][i])
		z += span

## Sawn stone in shallow courses. Each tread has a shadowed riser,
## a chipped lip and a polished centre, but never accumulates elevation.
func _cut_treads(w: float, d: float, count: int, stones: Array, veins: Array) -> void:
	var vary := Shapes.spot_rng(root.position,97)
	var stride := d/count
	var shoulder := minf(0.33,w*0.12)
	var run := w-2*shoulder
	s.box(root,Vector3(0,0.055,0),Vector3(w,0.07,d),veins[0])
	for i: int in count:
		var z := d/2-(i+0.5)*stride
		var joint := run*vary.randf_range(0.11,0.28)*(-1 if i%2 else 1)
		for side: int in [-1,1]:
			var length := run*0.5-side*joint
			var mid := joint+side*length*0.5
			var top := 0.127+0.006*vary.randi_range(0,2)
			var tint := String(stones[vary.randi_range(0,stones.size()-1)])
			s.box(root,Vector3(mid,top-0.03,z-0.025),Vector3(length-0.014,0.06,stride-0.078),tint)
			var nick := vary.randf_range(0.01,0.15) if vary.randf()<0.46 else 0.0
			s.box(root,Vector3(mid-side*nick*0.5,top-0.002,z+stride*0.5-0.084),Vector3(length-0.024-nick,0.019,0.064),stones[2])
			if vary.randf()<0.45:
				# Short square-cut veins split off the end of a joint.
				var line := String(veins[vary.randi_range(1,veins.size()-1)])
				for j: int in vary.randi_range(2,5):
					s.box(root,Vector3(joint+side*(0.044+0.08*j),top+0.004,z+0.065-0.045*j),Vector3(0.086,0.008,0.05),line)
	# At the unpolished edges the stone still holds lichen and wet needles.
	for side: int in [-1,1]:
		var x := side*(w-shoulder)*0.5
		var blocks := maxi(1,roundi(count/2.5))
		for i: int in blocks:
			var z := d*((i+0.5)/blocks-0.5)
			s.box(root,Vector3(x,0.103,z),Vector3(shoulder-0.014,0.085,d/blocks-0.018),veins[2])
			s.box(root,Vector3(x-side*0.096,0.149,z),Vector3(0.044,0.018,d/blocks-0.025),stones[1])
			for j: int in vary.randi_range(2,6):
				var p := Vector3(x+vary.randf_range(-0.06,0.11)*side,0.153,z+vary.randf_range(-0.19,0.19))
				s.box(root,p,Vector3(0.072,0.016,0.083),["718066","847e4c","8f8a64","697859"][j%4])

## A public post on a carved stone shoe. Pasted bills overlap the earlier
## ones on every face, with fragments of writing, vermilion seals and torn ends.
func _billpost(h: float, wood: String, papers: Array) -> void:
	s.box(root,Vector3(0,0.13,0),Vector3(0.92,0.26,0.92),"776654")
	s.box(root,Vector3(0,0.36,0),Vector3(0.80,0.21,0.80),"948169")
	s.box(root,Vector3(0,0.49,0),Vector3(0.89,0.08,0.89),"ac926f")
	s.box(root,Vector3(0,(h+0.52)/2,0),Vector3(0.62,h-0.52,0.62),wood)
	for y: float in [0.58,h-0.20]:
		s.box(root,Vector3(0,y,0),Vector3(0.72,0.083,0.72),"c59045")
	s.box(root,Vector3(0,h-0.09,0),Vector3(0.84,0.15,0.84),"4a2a20")
	for i: int in 6:
		var w: float = 1.10-i*0.149
		s.box(root,Vector3(0,h+0.084*i,0),Vector3(w,0.101,w),"32485a" if i%2 else "233440")
	s.box(root,Vector3(0,h+0.54,0),Vector3(0.165,0.23,0.165),"dc9949")
	var vary: RandomNumberGenerator = Shapes.spot_rng(root.position,12)
	for face: int in 4:
		for j: int in 6:
			var sheet := Node3D.new()
			var yaw: float = face*PI/2
			var y: float = lerpf(0.90,h-0.52,j/5.0)
			var x: float = (0.11 if j%2 else -0.11)+vary.randf_range(-0.029,0.029)
			sheet.position = Vector3(x,y,0.327+j*0.031).rotated(Vector3.UP,yaw)
			sheet.rotation = Vector3(0,yaw,vary.randf_range(-0.24,0.24))
			root.add_child(sheet)
			s.merge(sheet,root)
			var colour: String = papers[(j+face*3)%papers.size()]
			s.box(sheet,Vector3.ZERO,Vector3(0.377,0.46,0.015),colour)
			s.box(sheet,Vector3(-0.028,-0.239,0.008),Vector3(0.32,0.055,0.014),colour)
			for k: int in 3:
				var len: float = vary.randf_range(0.17,0.32)
				s.box(sheet,Vector3((k-1)*0.086,0.165-len*0.5,0.013),Vector3(0.032,len,0.01),"3d3027")
			s.box(sheet,Vector3(-0.119,-0.16,0.013),Vector3(0.064,0.055,0.012),"b94029")

func _post_scratches(height: float, column: String, tally: bool) -> void:
	var seed := Shapes.place_seed(roundi(root.position.x*8),roundi(root.position.z*8))
	var cut := s.color(column).darkened(0.56).to_html(false)
	var nick := s.color(column).lightened(0.39).to_html(false)
	for out: Vector3 in [Vector3.BACK,Vector3.LEFT,Vector3.FORWARD,Vector3.RIGHT]:
		var side := Vector3(out.z,0,-out.x)
		seed = Shapes.place_seed(seed,roundi(out.x+out.z*2))
		# Fingernail scores run in clusters. Older inscriptions run down
		# the wood in uneven columns, with little fresh cuts across them.
		for group: int in 3:
			var mark := Shapes.place_seed(seed,group)
			var x := (mark%5-2)*0.012 if tally else (group-1)*0.078
			var top := 0.37+height*(0.70-group*0.16 if tally else 0.67-(mark%6)*0.045)
			for i: int in 3+mark%4:
				var salt := Shapes.place_seed(mark,i)
				var wide := 0.105+(salt%6)*0.017 if tally else 0.045+(salt%3)*0.016
				var y := top-i*(0.062 if tally else 0.15)
				var p := out*0.152+side*x+Vector3.UP*y
				s.box(root,p,side.abs()*wide+out.abs()*0.012+Vector3.UP*0.029,nick if salt%3 else cut)
				if not tally:
					var stem := p+side*((salt%3-1)*0.02)+Vector3.DOWN*0.021
					s.box(root,stem,side.abs()*0.024+out.abs()*0.009+Vector3.UP*0.102,cut if salt%2 else nick)

## A column on its stone drum: a pavilion's (`outdoor`: a white drum, a bracket on top) or a
## hall's (`column` its lacquer, `band` the gilt ring near its head).
func _post(height: float, column: String, outdoor: bool) -> void:
	if data.has("papers"):
		_billpost(height,column,data["papers"])
		return
	var stone: String = String(data.get("base","d6d2c6" if outdoor else "a8a497"))
	s.box(root,Vector3(0,0.12,0),Vector3(0.56,0.24,0.56),stone)
	s.box(root,Vector3(0,0.3,0),Vector3(0.44,0.14,0.44),stone)
	s.box(root,Vector3(0,0.37+height/2,0),Vector3(0.3,height,0.3),column)
	if data.get("carving","") in ["verse","tally"]:
		_post_scratches(height,column,data["carving"]=="tally")
	s.box(root,Vector3(0,0.37+height*0.84,0),Vector3(0.33,0.06,0.33),String(data.get("band","c9a24a")))
	if outdoor:
		s.box(root,Vector3(0,0.37+height+0.08,0),Vector3(0.5,0.16,0.5),String(data.get("bracket","6e2a20")))
	if data.has("dragon"):
		# 雕著龙纹: a dragon carved coiling up the shaft (`dragon` its colours, body to scales),
		# its head and a pearl at the top, a capital of cloud scrolls.
		var scales: Array = data["dragon"]
		var turns: int = 16
		for i: int in turns:
			var a: float = i*TAU*2.2/turns
			var y: float = 0.5+i*height*0.82/turns
			s.box(root,Vector3(cos(a)*0.19,y,sin(a)*0.19),Vector3(0.16,0.2,0.16),String(scales[i%scales.size()]))
			if i%3==0:
				s.box(root,Vector3(cos(a)*0.27,y+0.04,sin(a)*0.27),Vector3(0.06,0.1,0.06),String(scales[(i+1)%scales.size()]))
		var head: float = TAU*2.2
		var top: float = 0.5+height*0.84
		s.box(root,Vector3(cos(head)*0.24,top,sin(head)*0.24),Vector3(0.24,0.2,0.28),String(scales[0]))
		s.box(root,Vector3(cos(head)*0.38,top+0.06,sin(head)*0.38),Vector3(0.1,0.1,0.1),String(scales[1 % scales.size()]))
		s.box(root,Vector3(0,0.37+height+0.06,0),Vector3(0.52,0.12,0.52),String(scales[0]))
		s.box(root,Vector3(0,0.37+height+0.2,0),Vector3(0.36,0.16,0.36),String(data.get("band","c9a24a")))
	if data.get("painted",false):
		# 彩绘 (wroad1.c: 刻画许多彩绘的图形): a band of painted figures round the shaft under its
		# bracket — panels of blue, green, gold and red (`painted`: true, or their colours).
		var paints: Array = data["painted"] if data["painted"] is Array else ["2f6a70","3f7a4a","c9a24a","b8322a"]
		for ring: int in 2:
			for face: int in 4:
				var a: float = face*PI/2
				var y: float = 0.37+height*(0.62+ring*0.1)
				s.tilted_box(root,Vector3(cos(a)*0.155,y,sin(a)*0.155),Vector3(0.22,height*0.085,0.012),String(paints[(face+ring*2)%paints.size()]),Vector3(0,-a+PI/2,0))
	if data.get("posted",false):
		# entrance.c: 常有许多落拓的士人将他们的作品贴在这里 — verses pasted on the column, old
		# ones under new, their corners curling.
		for sheet: int in 5:
			var a: float = sheet*1.3
			var y: float = 0.9+sheet*0.42
			s.tilted_box(root,Vector3(cos(a)*0.17,y,sin(a)*0.17),Vector3(0.24,0.34,0.012),["efe6cc","e4d8b8","d8ccaa"][sheet%3],Vector3(0,-a+PI/2,0.03*(sheet%2)))
			for line: int in 3:
				s.tilted_box(root,Vector3(cos(a)*0.178,y+0.08-line*0.08,sin(a)*0.178),Vector3(0.12,0.03,0.004),"3a3430",Vector3(0,-a+PI/2,0))
	if data.has("clouds"):
		# 白石嵌云柱: scrolls of cloud set in the white shaft (`clouds` their colours), a capital.
		var tones: Array = data["clouds"]
		for i: int in 9:
			var a: float = i*2.4
			var y: float = 0.6+i*height*0.09
			s.box(root,Vector3(cos(a)*0.16,y,sin(a)*0.16),Vector3(0.18,0.1,0.12) if i%2 else Vector3(0.12,0.1,0.18),String(tones[i%tones.size()]))
		s.box(root,Vector3(0,0.37+height+0.05,0),Vector3(0.44,0.1,0.44),String(tones[0]))

## 院墙: a long wall round a compound (`height`), plaster over a course of rough stone, capped
## with tiles (`roof`); old: the plaster stained and flaked in places to the brick (`wear`),
## moss and weeds at its foot, here and there a lattice window (`windows`, 漏窗).
func _compound_wall(w: float, d: float) -> void:
	var plaster := Color(String(data.get("wall","e6e1d4")))
	var height: float = float(data.get("height",2.4))
	var along_x: bool = w>=d
	var length: float = maxf(w,d)
	var thick: float = clampf(minf(w,d),0.3,0.6)
	var stone: Array = _colors("stone",["8a8a7c","7a7a6e","96958a"])
	var bricks: Array = _colors("brick",["8a5a46","7a4e3e","946450"])
	var moss: Array = _colors("moss",["4f6a3a","5d7a45","6a8650"])
	# How much plaster has fallen: `wear`, more on one stretch of wall than the next, and where
	# along it, by the wall's place.
	var vary: RandomNumberGenerator = Shapes.spot_rng(root.position)
	var wear: float = float(data.get("wear",0.3))*vary.randf_range(0.6,1.4)
	var bays: int = maxi(1,roundi(length/0.5))
	var bay: float = length/bays
	for i: int in bays:
		var t: float = -length/2+(i+0.5)*bay
		var course: float = 0.42+fposmod(i*0.37,0.12)
		s.box(root,_place(along_x,t,course/2,0),_along(along_x,bay+0.01,course,thick+0.08),String(stone[i%stone.size()]))
		var shade: String = plaster.darkened(fposmod(i*0.173,0.06)).to_html(false)
		s.box(root,_place(along_x,t,course+(height-course)/2,0),_along(along_x,bay+0.01,height-course,thick),shade)
		var roll: float = vary.randf()
		for face: float in [-1.0,1.0]:
			if roll < wear:
				# Plaster fallen away: the brick showing in a ragged patch.
				var y: float = course+0.2+roll*(height-course-0.6)
				s.box(root,_place(along_x,t,y,face*(thick/2+0.005)),_along(along_x,bay*0.7,0.36,0.01),String(bricks[i%bricks.size()]))
			if fposmod(roll*7.0,1.0) < 0.45:
				# Rain stains running down from the coping.
				s.box(root,_place(along_x,t+bay*0.2,height-0.45,face*(thick/2+0.004)),_along(along_x,0.1,0.8,0.01),plaster.darkened(0.16).to_html(false))
			if fposmod(roll*3.0,1.0) < 0.6:
				s.box(root,_place(along_x,t,0.06,face*(thick/2+0.06)),_along(along_x,bay*0.8,0.12,0.12),String(moss[i%moss.size()]))
	var windows: int = int(data.get("windows",0))
	for i: int in windows:
		var t: float = -length/2+(i+1)*length/(windows+1)
		for face: float in [-1.0,1.0]:
			s.box(root,_place(along_x,t,height*0.6,face*(thick/2+0.01)),_along(along_x,0.62,0.62,0.02),"6e6a60")
			if data.has("pattern"):
				# 漏窗 in a pattern of its own (`pattern`: VoxelArchitecture.lattice), so one stretch
				# of wall is told from the next.
				VoxelArchitecture.lattice(s,root,_place(along_x,t,height*0.6,face*(thick/2+0.02)),Vector2(0.56,0.56),Vector3(0,0,face) if along_x else Vector3(face,0,0),String(data["pattern"]),"8a8a80",0.02)
				continue
			for bar: int in 3:
				s.box(root,_place(along_x,t,height*0.6-0.2+bar*0.2,face*(thick/2+0.02)),_along(along_x,0.56,0.05,0.02),"8a8a80")
				s.box(root,_place(along_x,t-0.2+bar*0.2,height*0.6,face*(thick/2+0.02)),_along(along_x,0.05,0.56,0.02),"8a8a80")
	var tint := Color(String(data.get("roof","4a4e50")))
	for i: int in ceili((length+0.3)/0.37):
		var t: float = -(length+0.3)/2+0.185+i*0.37
		for side: float in [-1.0,1.0]:
			s.box(root,_place(along_x,t,height+0.08,side*thick*0.42),_along(along_x,0.38,0.12,thick*0.62),tint.lightened(((i*5)%3)*0.035).to_html(false))
	s.box(root,_place(along_x,0,height+0.22,0),_along(along_x,length+0.36,0.14,0.18),tint.darkened(0.12).to_html(false))
	if data.has("ivy"):
		_wall_ivy(along_x,length,thick,height,vary,data["ivy"])

## Small patches spread along the coping and trail down either side.
func _wall_ivy(along_x: bool, length: float, thick: float, h: float, vary: RandomNumberGenerator, leaves: Array) -> void:
	if leaves.is_empty() or length<2.0:
		return
	var clumps := ceili(length/6.8)
	for k: int in clumps:
		var centre := length*((k+vary.randf_range(0.24,0.76))/clumps-0.5)
		var span := minf(length*0.18,vary.randf_range(0.54,1.14))
		for i: int in range(-4,5):
			var fraction := i/4.0
			var t := centre+fraction*span
			var side := 1.0 if i%2 else -1.0
			var reach := (1.0-0.69*absf(fraction))*vary.randf_range(0.61,1.0)
			var lean := vary.randf_range(-0.48,0.48)
			var p := _place(along_x,t,h+0.29,0.09*side)
			s.box(root,p,_along(along_x,0.35,0.18,0.44),leaves[vary.randi()%leaves.size()])
			var count := ceili(h*reach/0.155)
			for j: int in count:
				var y := h+0.19-j*0.155
				var u := t+lean*j/count+0.052*sin(j*1.35+i)
				var front := side*(thick*0.51+0.06+maxf(y-h+0.13,0.0)*0.4)
				s.box(root,_place(along_x,u,y,front),_along(along_x,0.12,0.18,0.056),"46532b")
				var leaf := vary.randf_range(0.18,0.33)*(1.0-0.39*j/count)
				var angle := -0.43 if j%2 else 0.43
				var at := _place(along_x,u+angle*leaf,y,front+side*0.069)
				var turn := Vector3(0.45*side,angle,angle) if along_x else Vector3(angle,angle,-0.45*side)
				s.tilted_box(root,at,_along(along_x,leaf,leaf*0.88,0.11),leaves[vary.randi()%leaves.size()],turn)

## 横跨道路的高台 (dragon_temple.c: 火龙将军的神像立在横跨道路的一个高台上, 往来的行人都从火龙将军
## 的脚底走过): a stone deck the size of the box, raised by its `elevation` (set on the prop),
## carried on beams, a balustrade along its long sides (`rail`: its colour), the underside dark.
func _overpass(w: float, d: float) -> void:
	if data.get("suspension",false):
		_suspension_bridge(_frame(0.0 if w>=d else -PI/2),maxf(w,d),minf(w,d))
		return
	if data.get("masonry",false):
		preload("res://presentation/voxel/props/voxel_stone_span.gd").new().draw(s,root,data,w,d)
		return
	var stone: Array = _colors("colors",["9a9a90","a8a89e","8a8a80"])
	var rail: String = String(data.get("rail","a8382a"))
	var along_x: bool = w>=d
	s.box(root,Vector3(0,-0.16,0),Vector3(w,0.32,d),String(stone[2]))
	s.box(root,Vector3(0,0.02,0),Vector3(w-0.1,0.06,d-0.1),String(stone[1]))
	for i: int in maxi(2,floori((w if along_x else d)/0.8)):
		var t: float = -(w if along_x else d)/2+0.4+i*0.8
		s.box(root,_place(along_x,t,0.05,0),_along(along_x,0.76,0.03,(d if along_x else w)-0.2),String(stone[i%2]))
	for beam: int in maxi(2,floori((w if along_x else d)/1.6)):
		var t: float = -(w if along_x else d)/2+0.8+beam*1.6
		s.box(root,_place(along_x,t,-0.42,0),_along(along_x,0.3,0.2,(d if along_x else w)+0.3),String(data.get("timber","5a3a28")))
	# The rails along the long sides are balustrades of the deck's colours.
	var deck: Node3D = root
	var own: Dictionary = data
	data = {"wooden": true, "colors": [rail, String(own.get("finial","c9a24a")), rail], "height": own.get("height",0.9)}
	for side: float in [-1.0,1.0]:
		root = Node3D.new()
		root.position = _place(along_x,0,0.02,side*((d if along_x else w)/2-0.12))
		deck.add_child(root)
		_balustrade(w if along_x else 0.3,d if along_x else 0.3) if along_x else _balustrade(0.3,d)
	root = deck
	data = own


## 铁索桥 (rope_bridge.c). The four anchor posts stay planted on the lips of
## the gorge. Only the span hung from the pins yields to the wind. Keep its
## movement small at the player's feet and the open seams over void ground.
func _suspension_bridge(bank: Node3D, length: float, width: float) -> void:
	var timber := String(data.get("timber","422c22"))
	var iron := String(data.get("rail","3b424a"))
	var cap := String(data.get("finial","8d9391"))
	var height := float(data.get("height",1.38))
	var half := length*0.5
	var rim := width*0.5
	var span := Node3D.new()
	span.position.y = height
	bank.add_child(span)
	if ambience != null:
		ambience.sway(span,root.position.x*0.59,0.009)
	var deck := Node3D.new()
	deck.position.y = -height
	span.add_child(deck)
	var boards := _colors("colors",["58463b","705745","624e41","7b634d"])
	var wear := Shapes.spot_rng(root.position,15)
	var count := maxi(3,roundi(length/0.44))
	var pitch := length/count
	for i: int in count:
		var x := (i+0.5)*pitch-half
		var top := wear.randf_range(0.005,0.031)
		var plank := pitch-wear.randf_range(0.031,0.066)
		var shade := String(boards[wear.randi_range(0,boards.size()-1)])
		s.box(deck,Vector3(x,top-0.092,0),Vector3(plank,0.184,width-0.51),shade)
		# Long splits follow the grain. Some board ends have lost one corner.
		for side: float in [-1.0,1.0]:
			var end := wear.randf_range(0.24,0.42)
			var bite := wear.randf_range(0.1,0.23) if wear.randf()<0.36 else 0.0
			for edge: float in [-1.0,1.0]:
				var tip := end-(bite if edge<0 else 0.0)
				var at := Vector3(x+edge*plank*0.25,top-0.092,side*(rim-0.255+tip*0.5))
				s.box(deck,at,Vector3(plank*0.5,0.184,tip),shade)
			var nail := Vector3(x,top,side*(rim-0.39))
			s.box(deck,nail,Vector3(0.116,0.023,0.116),iron)
			s.box(deck,nail+Vector3.UP*0.015,Vector3(0.064,0.034,0.068),cap)
			var streak := Vector3(x+plank*wear.randf_range(-0.37,0.37),top,side*wear.randf_range(0.22,0.7)*rim)
			s.box(deck,streak,Vector3(0.032,0.012,rim*wear.randf_range(0.18,0.53)),timber if wear.randf()<0.6 else "988368")
			if bite>0.0:
				# A split reaching the nail and a patch of weathered end grain.
				s.box(deck,Vector3(x,top,side*(rim-0.32)),Vector3(0.022,0.009,0.48),timber)
				s.box(deck,Vector3(x+plank*0.23,top,side*(rim-0.136)),Vector3(plank*0.4,0.015,0.23),"897663")
	var drop := height*0.47
	for side: float in [-1.0,1.0]:
		s.box(deck,Vector3(0,-0.235,side*(rim-0.39)),Vector3(length,0.18,0.24),timber)
		var z := side*(rim+0.17)
		_bridge_chain(deck,half,z,height,drop,iron,cap)
		for end: float in [-1.0,1.0]:
			var post := Vector3(end*half,0,z)
			s.box(bank,post-Vector3.UP*0.13,Vector3(0.66,0.62,0.61),"595956")
			s.box(bank,post+Vector3.UP*(height*0.5),Vector3(0.38,height+0.75,0.38),timber)
			for y: float in [0.28,height-0.22,height+0.13]:
				s.box(bank,post+Vector3.UP*y,Vector3(0.428,0.107,0.429),iron)
				s.box(bank,post+Vector3(0,y,side*0.22),Vector3(0.07,0.065,0.056),cap)
			s.box(bank,post+Vector3.UP*(height+0.38),Vector3(0.47,0.13,0.47),iron)
			s.box(bank,post+Vector3.UP*(height+0.465),Vector3(0.32,0.058,0.32),cap)
			if side!=end and data.has("streamer"):
				_bridge_streamer(bank,post+Vector3.UP*(height+0.27),String(data["streamer"]),end)
			if side==end and data.has("lantern"):
				_bridge_lamp(bank,post+Vector3.UP*(height+0.46),end,iron,String(data["lantern"]))
	# Iron straps loop around the projecting ends of the transverse timbers.
	for bay: float in [-0.75,-0.25,0.25,0.75]:
		var x := bay*(half-0.25)
		s.box(deck,Vector3(x,-0.4,0),Vector3(0.265,0.235,width+1.21),timber)
		var y := height-drop*(1.0-x*x/(half*half))
		for side: float in [-1.0,1.0]:
			var z := side*(rim+0.17)
			s.box(deck,Vector3(x,(y-0.35)*0.5,z),Vector3(0.079,y+0.35,0.077),iron)
			s.box(deck,Vector3(x,y,z),Vector3(0.11,0.24,0.215),iron)
			s.box(deck,Vector3(x,-0.403,z),Vector3(0.31,0.29,0.132),iron)
			s.box(deck,Vector3(x,-0.371,z+side*0.33),Vector3(0.29,0.315,0.12),cap)


## Alternate links stand up and lie flat. Their long bars follow the slope
## between successive pins on the dipping handrail.
func _bridge_chain(deck: Node3D, half: float, z: float, height: float, drop: float, iron: String, cap: String) -> void:
	var links := maxi(4,roundi(half/0.18))
	var a := Vector3(-half,height,z)
	for i: int in links:
		var t := 2.0*(i+1)/links-1.0
		var b := Vector3(half*t,height-drop*(1.0-t*t),z)
		var centre := (a+b)*0.5
		var turn := Vector3(0,0,atan2(b.y-a.y,b.x-a.x))
		var axis := Vector3.UP.rotated(Vector3.BACK,turn.z) if i%2 else Vector3.BACK
		var crossbar := Vector3(0.066,0.227,0.066) if i%2 else Vector3(0.066,0.066,0.227)
		for signum: float in [-1.0,1.0]:
			var color := cap if signum>0 and i%2 else iron
			s.tilted_box(deck,centre+axis*0.083*signum,Vector3(a.distance_to(b)+0.13,0.065,0.065),color,turn)
			s.tilted_box(deck,centre+(b-a).normalized()*signum*(0.034+a.distance_to(b)*0.5),crossbar,iron,turn)
		a = b


## A caged lamp under a stepped rain hood. The arm points back over the
## bank, clear of the walkway and the glint marking a climb down the chain.
func _bridge_lamp(bank: Node3D, pin: Vector3, side: float, iron: String, flame: String) -> void:
	var cage := Node3D.new()
	cage.set_meta("light_fixture",true)
	cage.position = pin+Vector3(0.71*side,-0.475,0)
	bank.add_child(cage)
	s.box(cage,Vector3(-0.34*side,0.49,0),Vector3(0.94,0.093,0.11),iron)
	s.box(cage,Vector3(0,0.388,0),Vector3(0.083,0.158,0.088),"966130")
	s.box(cage,Vector3(0,0.32,0),Vector3(0.292,0.092,0.292),iron)
	s.box(cage,Vector3(0,0.25,0),Vector3(0.492,0.074,0.492),"574333")
	s.box(cage,Vector3(0,0.204,0),Vector3(0.504,0.025,0.504),"bc8949")
	s.box(cage,Vector3(0,-0.24,0),Vector3(0.408,0.09,0.408),iron)
	s.box(cage,Vector3(0,-0.168,0),Vector3(0.363,0.055,0.363),"a8783b")
	s.box(cage,Vector3.ZERO,Vector3(0.267,0.362,0.267),flame+":glow")
	for x: float in [-0.15,0.15]:
		for z: float in [-0.15,0.15]:
			s.box(cage,Vector3(x,0,z),Vector3(0.046,0.44,0.046),"bc8949")
	var lamp := OmniLight3D.new()
	lamp.light_color = s.color(flame).lerp(Color("ffcb81"),0.47)
	lamp.omni_range = 5.25
	lamp.set_meta("day_energy",0.12)
	lamp.set_meta("night_energy",1.89)
	lamp.set_meta("flicker",0.076)
	cage.add_child(lamp)


func _bridge_streamer(bank: Node3D, pin: Vector3, dye: String, side: float) -> void:
	s.box(bank,pin,Vector3(0.415,0.112,0.412),dye)
	var tail := Node3D.new()
	tail.position = pin+Vector3(0.19,0,-side*0.15)
	bank.add_child(tail)
	if ambience != null:
		ambience.flutter(tail,side*0.76+root.position.z)
	var count := 7 if side>0 else 5
	for i: int in count:
		var at := Vector3(i*0.148,-0.042*i+0.056*sin(i*1.3),0.074*sin(i*1.5))
		s.box(tail,at,Vector3(0.166,0.13,0.136),dye)
		if i==count-1:
			s.box(tail,at+Vector3(0.14,0.04,0.023),Vector3(0.17,0.051,0.072),dye)


## A flight of stairs climbing along the box's long axis from its -x end (on the ground) to its
## +x end at `rise` units up (rotate the box to turn it), stone treads with worn nosings.
func _stair_run(w: float, d: float) -> void:
	var stone: Array = _colors("colors",["9a9a90","a8a89e","8a8a80"])
	var rise: float = float(data.get("rise",3.2))
	var steps: int = maxi(2,floori(w/0.4))
	for i: int in steps:
		var x: float = -w/2+(i+0.5)*w/steps
		var y: float = (i+1)*rise/steps
		s.box(root,Vector3(x,y/2,0),Vector3(w/steps+0.01,y,d),String(stone[i%2]))
		s.box(root,Vector3(x+w/steps*0.3,y+0.015,0),Vector3(0.06,0.03,d-0.1),String(stone[1]))
	for side: float in [-1.0,1.0]:
		var rail := Node3D.new()
		rail.position = Vector3(0,rise/2+0.5,side*(d/2-0.06))
		rail.rotation.z = atan2(rise,w)
		root.add_child(rail)
		s.box(rail,Vector3.ZERO,Vector3(sqrt(w*w+rise*rise),0.1,0.1),String(data.get("rail","a8382a")))

## 玉台 (platform.c: 一座精雕细琢的玉台, 放有一矮几; 几上立有玉瓶, 几株寒谷幽兰绽放其中): a dais of
## pale jade in three tiers, carved, a low table on it with a jade vase of orchids, a cool glow.
func _jade_dais(w: float, d: float) -> void:
	var jade: Array = _colors("colors",["d8e8dc","e8f2ea","c4d8cc","f2f8f4"]).duplicate()
	for missing: int in range(jade.size(),4):
		jade.append(["d8e8dc","e8f2ea","c4d8cc","f2f8f4"][missing])
	for tier: int in 3:
		var shrink: float = 1.0-tier*0.14
		s.box(root,Vector3(0,0.12+tier*0.24,0),Vector3(w*shrink,0.24,d*shrink),String(jade[tier%3]))
		for notch: int in maxi(2,floori(w*shrink/0.3)):
			s.box(root,Vector3(-w*shrink/2+0.15+notch*0.3,0.12+tier*0.24,d*shrink/2+0.005),Vector3(0.12,0.1,0.01),String(jade[(tier+1)%3]))
	var top: float = 0.72
	s.box(root,Vector3(0,top+0.3,0),Vector3(w*0.5,0.06,d*0.4),String(jade[1]))
	for x: float in [-w*0.2,w*0.2]:
		for z: float in [-d*0.14,d*0.14]:
			s.box(root,Vector3(x,top+0.14,z),Vector3(0.06,0.28,0.06),String(jade[2]))
	s.box(root,Vector3(0,top+0.46,0),Vector3(0.14,0.26,0.14),String(jade[3]))
	s.box(root,Vector3(0,top+0.62,0),Vector3(0.08,0.1,0.08),String(jade[3]))
	# `flowers`: false for a vase whose orchids are a prop of their own (the 云台: fresh until the
	# boys go down, withered after).
	for i: int in (5 if bool(data.get("flowers",true)) else 0):
		var a: float = i*1.26
		s.tilted_box(root,Vector3(cos(a)*0.08,top+0.9,sin(a)*0.08),Vector3(0.03,0.5,0.03),"5a8a4a",Vector3(0.3*sin(a),0,0.3*cos(a)))
		s.box(root,Vector3(cos(a)*0.16,top+1.12+0.04*i,sin(a)*0.16),Vector3(0.1,0.06,0.1),["c8a8e0","e8d0f0","b890d0"][i%3])
	var light := OmniLight3D.new()
	light.position = Vector3(0,top+1.0,0)
	light.light_color = Color("d8e8ff")
	light.omni_range = 4.5
	light.set_meta("day_energy",0.3)
	light.set_meta("night_energy",1.2)
	root.add_child(light)

## 寒谷幽兰 (hollow3.c: 一株寒谷幽兰, 暗香浮动): a clump of long leaves and a few pale purple blooms
## on their stems, a faint cold light about it.
func _orchid(w: float, d: float) -> void:
	var leaves: Array = _colors("leaves",["4a7a3e","5a8a4a","3e6a36"])
	# `withered`: nobody changed it (no pale heart to its blooms, no glow).
	var withered: bool = bool(data.get("withered",false))
	for i: int in 9:
		var a: float = i*0.7
		s.tilted_box(root,Vector3(cos(a)*0.06,0.26,sin(a)*0.06),Vector3(0.05,0.55,0.03),String(leaves[i%leaves.size()]),Vector3(0.5*sin(a),a,0.45*cos(a)))
	for bloom: int in 3:
		var a: float = bloom*2.1+0.5
		s.tilted_box(root,Vector3(cos(a)*0.05,0.42,sin(a)*0.05),Vector3(0.02,0.7,0.02),"6a8a5a",Vector3(0.25*sin(a),0,0.25*cos(a)))
		var at := Vector3(cos(a)*0.2,0.78+bloom*0.06,sin(a)*0.2)
		s.box(root,at,Vector3(0.1,0.05,0.1),String(data.get("bloom","d8c0ea")))
		if not withered:
			s.box(root,at+Vector3(0,0.04,0),Vector3(0.05,0.05,0.05),"f0e4f8")
	if withered:
		return
	var light := OmniLight3D.new()
	light.position = Vector3(0,0.9,0)
	light.light_color = Color("c8d8ff")
	light.omni_range = 3.5
	light.set_meta("day_energy",0.25)
	light.set_meta("night_energy",1.0)
	root.add_child(light)

## 城墙 (s_street5.c: 从这里可以看到南边的城墙): a city wall of rammed earth faced with grey brick,
## `height` units, battlements along the top, a walkway behind them, weeds in the joints.
func _city_wall(w: float, d: float) -> void:
	var bricks: Array = _colors("colors",["7a7a72","868680","6e6e66","8e8e86"])
	var height: float = float(data.get("height",4.2))
	var along_x: bool = w>=d
	var length: float = maxf(w,d)
	var thick: float = minf(w,d)
	if data.has("inlay"):
		_faced_masonry(along_x,length,thick,height,bricks)
		return
	var bays: int = maxi(1,roundi(length/0.5))
	for i: int in bays:
		var t: float = -length/2+(i+0.5)*length/bays
		var shade: String = String(bricks[(i*7)%bricks.size()])
		s.box(root,_place(along_x,t,height/2,0),_along(along_x,length/bays+0.01,height,thick),shade)
		for face: float in [-1.0,1.0]:
			for course: int in floori(height/0.3):
				if (i*3+course*5)%7==0:
					s.box(root,_place(along_x,t+0.1,course*0.3+0.15,face*(thick/2+0.01)),_along(along_x,0.28,0.26,0.02),String(bricks[(i+course)%bricks.size()]))
			if (i*5)%6==1:
				s.box(root,_place(along_x,t,0.08,face*(thick/2+0.08)),_along(along_x,0.4,0.16,0.16),"56713f")
	s.box(root,_place(along_x,0,height+0.05,0),_along(along_x,length+0.2,0.1,thick+0.2),String(bricks[1]))
	for i: int in maxi(1,roundi(length/0.9)):
		var t: float = -length/2+0.3+i*0.9
		for face: float in [-1.0,1.0]:
			s.box(root,_place(along_x,t,height+0.35,face*(thick/2-0.12)),_along(along_x,0.5,0.6,0.24),String(bricks[(i+1)%bricks.size()]))

## Dressed stone laid in running bond, rough-edged inside a narrow margin of mortar.
## On the gates it wraps both faces of the wall cells under the tower. Stop each
## course at the curve of the arch. A plain run of wall has a crenellated walk.
func _faced_masonry(along_x: bool, length: float, depth: float, height: float, bricks: Array, half: float = 0.0, spring: float = 0.0) -> void:
	var courses := maxi(1,roundi(height/0.41))
	var step := height/courses
	var cols := maxi(2,roundi(length/1.12))
	var width := length/cols
	if half == 0.0:
		s.box(root,Vector3.UP*height/2,_along(along_x,length,height,depth),String(bricks[2]))
	for row: int in courses:
		var low := row*step
		var limit := sqrt(maxf(0.0,half*half-pow(maxf(0.0,low-spring),2)))
		for i: int in cols+row%2:
			var start := (i-0.5*(row%2))*width-length/2
			var x := clampf(start,-length/2,length/2)
			var end := minf(start+width,length/2)
			if limit > 0.0 and start+width/2 < 0.0:
				end = minf(end,-limit)
			elif limit > 0.0:
				x = maxf(x,limit)
			if end-x < 0.06:
				continue
			var seed: int = Shapes.place_seed(i,row,cols)
			var proud := depth+0.11+0.018*(seed%5)
			var at := _place(along_x,(x+end)/2,low+step/2,0)
			s.box(root,at,_along(along_x,end-x-0.024,step-0.022,proud),String(bricks[(seed/5)%bricks.size()]))
	var cap: String = String(bricks[1])
	s.box(root,Vector3.UP*(height-0.19),_along(along_x,length,0.18,depth+0.36),cap)
	s.box(root,Vector3.UP*(height-0.32),_along(along_x,length,0.085,depth+0.24),String(bricks[2]))
	if half > 0.0:
		return
	var count := maxi(1,roundi(length/1.35))
	for i: int in count:
		var t := (i+0.5)*length/count-length/2
		for face: float in [-1.0,1.0]:
			var at := _place(along_x,t,height,face*(depth/2-0.12))
			s.box(root,at+Vector3.UP*0.23,_along(along_x,0.86,0.5,0.27),String(bricks[i%bricks.size()]))
			s.box(root,at+Vector3.UP*0.5,_along(along_x,0.96,0.12,0.39),cap)
			if i%3 == 1:
				# Blind arrow slits, a glimpse of the glow behind them.
				var slit := _place(along_x,t,height-1.48,face*(depth/2+0.12))
				s.box(root,slit,_along(along_x,0.4,1.36,0.12),String(bricks[2]))
				s.box(root,slit+_place(along_x,0,0,face*0.068),_along(along_x,0.052,0.58,0.03),String(data["inlay"]))

## 城门 (京师's six gates, each its own LPC file): a stretch of city wall `height` units high along
## the box's x, its thickness the box's depth, with an arched gateway through the middle
## (`opening`, px wide; `arch`, units, to the crown) and over it the 城楼. The outside is -z (turn
## the prop to put it on another wall); `arch` is the crown's height at the least (a wide gateway's
## round arch reaches higher). `leaves`: the pair of leaves shut in the gateway near its outer face,
## their lacquer (朱红, brass studs and knockers, 铜扣); none where the way is open.
## `tower`: {"height" (units), "width" and "depth" (fractions of the box), "posts", "wall",
## "roof", "double" (重檐), "frieze"} — red columns with lattice between them, a railing round
## them, a hipped roof of glazed tiles with its ridge's ends raised. `plaque`: {"text", "board",
## "letters"} over the arch on both faces; `notices`: paper pasted beside the gateway
## ({"count", "face": 1 inside | -1 outside, "fresh"}); `flags`: poles on the parapet
## ({"count", "colors"}), stirring; `lanterns`: hung under the eaves; `wear` 0..1: crenels gone,
## the red faded and flaking, stains and weeds.
func _gate_tower(w: float, d: float) -> void:
	var bricks: Array = _colors("colors",["7a7a72","868680","6e6e66","8e8e86"])
	var height: float = float(data.get("height",5.0))
	var half: float = float(data.get("opening",128))/32.0/2.0
	var wear: float = clampf(float(data.get("wear",0.0)),0.0,1.0)
	var spring: float = maxf(0.6,float(data.get("arch",3.0))-half)
	var crown: float = spring+half
	var faced := data.has("inlay")
	if faced:
		# The wall cells' copings must stay just inside the stone facing.
		d += 0.08
		_faced_masonry(true,w,d,height,bricks,half,spring)
		_arch_moulding(w,d,height,half,spring)
	var bays: int = maxi(2,roundi(w/0.5))
	for i: int in bays:
		var t: float = -w/2+(i+0.5)*w/bays
		var shade: String = String(bricks[(i*7)%bricks.size()])
		if faced:
			shade = String(bricks[2])
		var free: float = absf(t)
		if free < half:
			# Over the gateway: the wall from the arch's curve up.
			var under: float = spring+sqrt(maxf(0.0,half*half-t*t))
			s.box(root,Vector3(t,(under+height)/2,0),Vector3(w/bays+0.01,height-under,d),shade)
			s.box(root,Vector3(t,under-0.06,0),Vector3(w/bays+0.01,0.14,d+0.06),String(data.get("voussoir","a8a89c")))
		else:
			s.box(root,Vector3(t,height/2,0),Vector3(w/bays+0.01,height,d),shade)
		if faced:
			continue
		for face: float in [-1.0,1.0]:
			for course: int in floori(height/0.3):
				var y: float = course*0.3+0.15
				if free < half and y < spring+sqrt(maxf(0.0,half*half-t*t)):
					continue
				if (i*3+course*5)%7==0:
					s.box(root,Vector3(t+0.1,y,face*(d/2+0.01)),Vector3(0.28,0.26,0.02),String(bricks[(i+course)%bricks.size()]))
			if free >= half and (i*5)%6==1:
				s.box(root,Vector3(t,0.08,face*(d/2+0.08)),Vector3(0.4,0.16,0.16),"56713f")
			if wear > 0.0 and free >= half and (i*11+int(face))%int(maxf(2.0,9.0-wear*7.0))==0:
				# Rain streaks and grime run down from the parapet.
				s.box(root,Vector3(t,height-0.9-wear*0.6,face*(d/2+0.012)),Vector3(0.18,1.4+wear,0.02),Color(String(bricks[2])).darkened(0.18).to_html(false))
	# The gateway's stone frame and the dark of its tunnel.
	for side: float in [-1.0,1.0]:
		s.box(root,Vector3(side*(half+0.08),spring/2,0),Vector3(0.16,spring,d+0.06),String(data.get("voussoir","a8a89c")))
	s.box(root,Vector3(0,0.02,0),Vector3(half*2,0.04,d),String(data.get("floor","6e6e66")))
	# The wall top, its parapets on both faces; with wear some crenels are gone.
	s.box(root,Vector3(0,height+0.05,0),Vector3(w+0.2,0.1,d+0.2),String(bricks[1]))
	var tower_span: float = w*float(data.get("tower",{}).get("width",0.0))/2.0+0.4 if data.has("tower") else -1.0
	for i: int in maxi(1,roundi(w/0.9)):
		var t: float = -w/2+0.3+i*0.9
		if absf(t) < tower_span:
			# The 城楼 stands here: no crenels through its columns.
			continue
		for face: float in [-1.0,1.0]:
			if wear > 0.0 and (i*7+int(face+1))%int(maxf(3.0,12.0-wear*9.0))==0:
				s.shard(root,Vector3(t,height+0.14,face*(d/2-0.12)),Vector3(0.4,0.18,0.22),String(bricks[(i+2)%bricks.size()]),i)
				continue
			s.box(root,Vector3(t,height+0.35,face*(d/2-0.12)),Vector3(0.5,0.6,0.24),String(bricks[(i+1)%bricks.size()]))
	if data.has("leaves"):
		var leaf: String = String(data["leaves"])
		var z: float = -d/2+0.7
		var tall: float = spring+half*0.8
		for side: float in [-1.0,1.0]:
			var x: float = side*half/2
			s.box(root,Vector3(x,tall/2,z),Vector3(half-0.04,tall,0.18),leaf)
			if wear > 0.0:
				# The lacquer worn through where hands and carts rub.
				s.box(root,Vector3(x,0.5,z+0.1),Vector3(half*0.7,0.6,0.012),Color(leaf).darkened(0.25).lerp(Color("6a5a48"),wear*0.6).to_html(false))
			for row: int in maxi(3,floori(tall/0.55)):
				for col: int in maxi(3,floori(half/0.4)):
					s.box(root,Vector3(x-half/2+0.25+col*(half-0.5)/maxf(1,maxi(3,floori(half/0.4))-1),0.45+row*0.5,z+0.1),Vector3(0.07,0.07,0.04),String(data.get("studs","c9a24a")))
			s.box(root,Vector3(side*0.25,tall*0.48,z+0.12),Vector3(0.16,0.16,0.04),String(data.get("studs","c9a24a")))
		s.box(root,Vector3(0,tall/2,z+0.1),Vector3(0.04,tall,0.02),"1a1612")
		if data.get("chains",false):
			# 门上缠着大铁链 (shenwumen.c): two lengths of chain as thick as an arm wound across both
			# leaves, sagging, held by a padlock in the middle.
			var links: int = maxi(7,roundi(half*2.0/0.22))
			for band: int in 2:
				var y0: float = tall*(0.38+band*0.24)
				for link: int in links:
					var t: float = float(link)/(links-1)
					var at := Vector3(-half*0.92+t*half*1.84,y0-sin(t*PI)*0.28,z+0.22)
					s.tilted_box(root,at,Vector3(0.22,0.12,0.08) if link%2 else Vector3(0.22,0.08,0.12),"4a4744" if link%3 else "5a5450",Vector3(0,0,(t-0.5)*0.8))
			s.box(root,Vector3(0,tall*0.42,z+0.3),Vector3(0.26,0.3,0.12),"5d564c")
			s.box(root,Vector3(0,tall*0.42+0.2,z+0.3),Vector3(0.14,0.12,0.06),"3e3a35")
	if data.has("plaque"):
		var plaque: Dictionary = data["plaque"]
		var wide: float = minf(half*1.8,float(plaque.get("width",2.8)))
		var y: float = minf(height-0.5,crown+(height-crown)/2)
		var face_size := 1.26 if faced else 0.82
		for face: float in [-1.0,1.0]:
			var z := face*(d/2+(0.16 if faced else 0.05))
			s.box(root,Vector3(0,y,z),Vector3(wide+0.2,face_size,0.18 if faced else 0.08),String(plaque.get("frame","8a6a3a")))
			var front := z+face*(0.1 if faced else 0.04)
			s.box(root,Vector3(0,y,front),Vector3(wide,face_size-0.16,0.04),String(plaque.get("board","2b2520")))
			var text := VoxelLettering.words(plaque)
			var letters := String(plaque.get("letters","e6c66e"))
			var title: GeometryInstance3D
			if faced and VoxelLettering.solid(text):
				# Large letters need to give way to a person with the rest of
				# the gate. A mesh takes the wall's occlusion shader too.
				var inscription := TextMesh.new()
				inscription.font = ThemeDB.get_project_theme().get_font(&"font",&"Label3D")
				inscription.text = text
				inscription.font_size = 56
				inscription.depth = 0.016
				var pixels := inscription.font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,inscription.font_size).x
				inscription.pixel_size = minf(0.016,(wide-0.12)/maxf(1,pixels))
				var relief := MeshInstance3D.new()
				relief.mesh = inscription
				relief.material_override = s.material(letters+":glow")
				title = relief
			else:
				var label := Label3D.new()
				label.text = text
				label.font_size = 56
				label.pixel_size = 0.016 if faced else 0.008
				label.outline_size = 0
				label.modulate = Color(letters)
				VoxelLettering.lay(label,Vector2(wide-0.1,face_size-0.2))
				title = label
			title.position = Vector3(0,y,front+face*0.03)
			title.rotation.y = 0.0 if face > 0 else PI
			root.add_child(title)
	if data.has("notices"):
		var notices: Dictionary = data["notices"]
		var face: float = float(notices.get("face",1))
		var paper: Array = ["e8e0c8","ddd2b4","f0e8d0"] if notices.get("fresh",false) else ["c8bc9c","b8ac8c","d0c4a4"]
		for i: int in int(notices.get("count",3)):
			var x: float = (half+0.7+i*0.62)*(1.0 if i%2==0 else -1.0)
			if absf(x) > w/2-0.3:
				continue
			var y: float = 1.5+(i%3)*0.18
			s.box(root,Vector3(x,y,face*(d/2+0.02)),Vector3(0.5,0.62,0.015),String(paper[i%paper.size()]))
			for line: int in 3:
				s.box(root,Vector3(x,y+0.16-line*0.14,face*(d/2+0.03)),Vector3(0.34,0.04,0.01),"3a342c")
			if not notices.get("fresh",false):
				# Old paper, its corner torn down.
				s.box(root,Vector3(x+0.16,y-0.24,face*(d/2+0.03)),Vector3(0.14,0.12,0.01),String(bricks[0]))
	_gate_house(w,d,height,wear)
	if data.has("flags"):
		var flags: Dictionary = data["flags"]
		var colors: Array = flags.get("colors",["b8302a","2a4a7a","c9a24a"])
		var count: int = int(flags.get("count",4))
		# Beside the tower, clear of its eaves: half the poles each side.
		var inner: float = maxf(tower_span+0.6,0.6)
		var reach: float = maxf(0.2,w/2-0.6-inner)
		for i: int in count:
			var side: float = -1.0 if i%2==0 else 1.0
			var rank: int = i/2
			var per_side: int = ceili(count/2.0) if side < 0 else maxi(1,count/2)
			var x: float = side*(inner+reach*(rank+0.5)/per_side)
			var pole := Node3D.new()
			pole.position = Vector3(x,height,d/2-0.3)
			root.add_child(pole)
			s.box(pole,Vector3(0,1.8,0),Vector3(0.09,3.6,0.09),"5a4030")
			s.box(pole,Vector3(0,3.64,0),Vector3(0.14,0.12,0.14),"c9a24a")
			s.box(pole,Vector3(0.55,2.95,0),Vector3(1.0,1.3,0.04),String(colors[i%colors.size()]))
			s.box(pole,Vector3(0.55,2.26,0),Vector3(1.0,0.1,0.045),"e6c66e")
			if ambience != null:
				ambience.sway(pole,x*0.9,0.05)

## The outer arch is bound in bronze. Paired 铺首 hold rings below their
## noses, with chips of luminous stone at their eyes and in the keystones.
func _arch_moulding(w: float, d: float, height: float, half: float, spring: float) -> void:
	var stone: String = String(data.get("voussoir","626674"))
	var gilt := s.color(String(data.get("tower",{}).get("ridge_ends","a3764d")))
	var bronze := gilt.darkened(0.22).to_html(false)
	var tarnish := gilt.darkened(0.59).to_html(false)
	var patina := gilt.lerp(s.color(stone),0.69).darkened(0.2).to_html(false)
	var inlay := String(data["inlay"])
	var keys := maxi(9,roundi(half*PI/0.8)*2+1)
	for i: int in keys:
		var angle := PI*((i+0.5)/keys-0.5)
		var axis := Vector3(sin(angle),cos(angle),0.0)
		var turn := Vector3(0,0,-angle)
		var center := Vector3.UP*spring+axis*(half+0.12)
		var width := PI*(half+0.12)/keys
		var age: int = Shapes.place_seed(i,keys)
		var worn := s.color(stone).darkened(0.086*(age%5)).to_html(false)
		s.tilted_box(root,center,Vector3(width-0.01,0.45,d+0.36+0.015*(age%5)),worn,turn)
		s.tilted_box(root,center+axis*0.22,Vector3(width*1.12,0.07,d+0.5),tarnish,turn)
		if i == keys/2:
			s.tilted_box(root,center,Vector3(0.27,0.27,d+0.48),bronze,Vector3(0,0,PI/4))
			s.tilted_box(root,center,Vector3(0.11,0.11,d+0.51),inlay,Vector3(0,0,PI/4))
	for side: float in [-1.0,1.0]:
		var leg := Vector3(side*(half+0.13),spring/2,0)
		s.box(root,leg,Vector3(0.36,spring,d+0.4),stone)
		s.box(root,leg+Vector3.RIGHT*side*0.18,Vector3(0.08,spring,d+0.48),tarnish)
		s.box(root,leg+Vector3.UP*spring/2,Vector3(0.54,0.15,d+0.53),bronze)
		var pier := Vector3.RIGHT*side*(w/2-0.27)
		for j: int in ceili(height):
			var tall := height/ceili(height)
			var tone := s.color(stone).darkened(0.06*((j*3)%5)).to_html(false)
			s.box(root,pier+Vector3.UP*(j+0.5)*tall,Vector3(0.64,tall+0.002,d+0.36-0.028*(j%3)),tone)
		for band: float in [0.25,height*0.73,height-0.53]:
			s.box(root,pier+Vector3.UP*band,Vector3(0.69,0.21,d+0.55),tarnish)
			s.box(root,pier+Vector3.UP*(band+0.1),Vector3(0.72,0.05,d+0.58),bronze)
		# Rain-washed seams below the coping, bronze run-off above the plinth.
		for i: int in 17:
			var tag := Shapes.place_seed(i,int(side),int(height*10))
			var drip_x := side*lerpf(half+0.48,w/2-0.68,(tag%101)*0.01)
			var h := (0.12+0.1*(tag%17))*float(data.get("wear",0.4))*2.1
			var drip_y := h/2 if i%2 == 0 else height-0.36-h/2
			if h > 0.0:
				s.box(root,Vector3(drip_x,drip_y,d/2+0.073),Vector3(0.05+0.02*(tag%9),h,0.032),patina if tag%5 == 0 else "18202a")
		if w/2-half < 2.5:
			continue
		var x := side*(w/2+half)*0.5
		var y := height*0.54
		var at := Vector3(x,y,d/2+0.14)
		s.box(root,at,Vector3(1.64,2.44,0.22),tarnish)
		s.tilted_box(root,at+Vector3(0,0.23,0.1),Vector3(1.58,1.58,0.16),stone,Vector3(0,0,PI/4))
		s.box(root,at+Vector3(0,0.16,0.19),Vector3(1.22,1.0,0.21),tarnish)
		for sign_x: float in [-1.0,1.0]:
			s.tilted_box(root,at+Vector3(sign_x*0.52,0.88,0.25),Vector3(0.19,0.78,0.18),bronze,Vector3(0,0,-sign_x*0.54))
			s.tilted_box(root,at+Vector3(sign_x*0.38,0.45,0.33),Vector3(0.87,0.24,0.22),bronze,Vector3(0,0,sign_x*0.42))
			s.tilted_box(root,at+Vector3(sign_x*0.32,0.19,0.33),Vector3(0.29,0.11,0.11),inlay,Vector3(0,0,sign_x*0.25))
		s.box(root,at+Vector3(0,-0.08,0.39),Vector3(0.34,0.52,0.17),bronze)
		for k: int in 8:
			var a := TAU*k/8.0
			var link := at+Vector3(sin(a)*0.43,cos(a)*0.43-0.7,0.42)
			s.tilted_box(root,link,Vector3(0.37,0.1,0.11),bronze if k%3 else patina,Vector3(0,0,-a))

## The 城楼 on the gate's wall: a raised floor, red columns with lattice and plaster between
## them, a railing round them, painted beams and a hipped roof (two eaves with `double`).
func _gate_house(w: float, d: float, base: float, wear: float) -> void:
	var tower: Dictionary = data.get("tower",{})
	if tower.is_empty():
		return
	var tw: float = w*float(tower.get("width",0.62))
	var td: float = clampf(d*float(tower.get("depth",0.62)),1.6,maxf(1.6,d-1.0))
	var th: float = float(tower.get("height",2.4))
	var posts := Color(String(tower.get("posts","9c3a2c")))
	if wear > 0.0:
		posts = posts.lerp(Color("8a6a5a"),wear*0.45)
	var post: String = posts.to_html(false)
	var panel: String = String(tower.get("wall","c8b8a0"))
	var timber: String = String(tower.get("timber","5f4331"))
	s.box(root,Vector3(0,base+0.18,0),Vector3(tw+0.5,0.16,td+0.5),String(tower.get("floor","8a8a80")))
	var columns: int = maxi(3,roundi(tw/1.1))
	for face: float in [-1.0,1.0]:
		for i: int in columns+1:
			var x: float = -tw/2+i*tw/columns
			s.box(root,Vector3(x,base+0.26+th/2,face*td/2),Vector3(0.22,th,0.22),post)
			if i < columns:
				var mid: float = x+tw/columns/2
				s.box(root,Vector3(mid,base+0.26+0.45,face*(td/2-0.04)),Vector3(tw/columns-0.24,0.9,0.1),panel)
				s.box(root,Vector3(mid,base+0.26+0.9+(th-0.9)/2,face*(td/2-0.04)),Vector3(tw/columns-0.24,th-1.0,0.08),String(tower.get("lattice","6a3a2a")))
				for bar: int in 3:
					s.box(root,Vector3(mid-0.3+bar*0.3,base+0.26+0.9+(th-0.9)/2,face*(td/2+0.005)),Vector3(0.04,th-1.1,0.04),panel)
		for i: int in maxi(2,roundi(td/1.1))+1:
			var z: float = -td/2+i*td/maxi(2,roundi(td/1.1))
			s.box(root,Vector3(face*tw/2,base+0.26+th/2,z),Vector3(0.22,th,0.22),post)
		s.box(root,Vector3(face*tw/2,base+0.26+th/2,0),Vector3(0.1,th-0.1,td-0.2),panel)
	# The railing round the gallery, at the floor's edge outside the columns.
	for face: float in [-1.0,1.0]:
		s.box(root,Vector3(0,base+0.62,face*(td/2+0.2)),Vector3(tw+0.4,0.08,0.08),post)
		s.box(root,Vector3(face*(tw/2+0.2),base+0.62,0),Vector3(0.08,0.08,td+0.4),post)
		for i: int in maxi(4,roundi(tw/0.5)):
			s.box(root,Vector3(-tw/2-0.2+i*(tw+0.4)/maxi(4,roundi(tw/0.5)),base+0.44,face*(td/2+0.2)),Vector3(0.05,0.36,0.05),post)
	# Beams and their painted frieze (青绿 with gilt dots) under the eaves.
	var frieze: String = String(tower.get("frieze","2f6a70"))
	for face: float in [-1.0,1.0]:
		s.box(root,Vector3(0,base+0.26+th,face*td/2),Vector3(tw+0.3,0.24,0.18),timber)
		s.box(root,Vector3(face*tw/2,base+0.26+th,0),Vector3(0.18,0.24,td+0.3),timber)
		s.box(root,Vector3(0,base+0.26+th-0.2,face*(td/2+0.1)),Vector3(tw,0.16,0.03),frieze)
		for dot: int in maxi(2,floori(tw/0.6)):
			s.box(root,Vector3(-tw/2+0.3+dot*0.6,base+0.26+th-0.2,face*(td/2+0.12)),Vector3(0.1,0.06,0.02),"c9a24a")
	var roof: String = String(tower.get("roof","4a5560"))
	var span := Vector2(tw+1.6,td+1.6)
	var top: float = base+0.26+th
	var rise: float = float(tower.get("rise",1.5))
	if tower.get("roof_tiles","") == "pan_tiles":
		_tower_eaves(tower,span,top,rise,roof)
	elif tower.has("roof_form"):
		# Solid walls between the tiers. Only the skirt projects below the gallery.
		const Stepped = preload("res://presentation/voxel/props/voxel_stepped_roof.gd")
		var finish := tower.merged({"ridge":"x","overhang":1.6,"stepped_tiles":true,"eave_tiles":true},true)
		if tower.get("double",false):
			var lower := span+Vector2.ONE
			finish["skirt_depth"] = (lower.x-tw)*0.5
			Stepped.new(s,root,null,finish).build(lower,top-1.08,null,true)
		var tiler := VoxelArchitecture.new()
		tiler.shapes = s
		tiler._roof(root,Vector3.ZERO,tw,td,top,finish)
	else:
		if tower.get("double",false):
			_tiles(Vector3(0,top-0.95,0),span+Vector2(1.0,1.0),0.35,roof,0.8)
		_tiles(Vector3(0,top,0),span,rise,roof)
		var ridge := Color(roof.get_slice(":",0)).darkened(0.18).to_html(false)
		var length: float = maxf(0.6,span.x-span.y)+0.4
		s.box(root,Vector3(0,top+rise+0.32,0),Vector3(length,0.24,0.28),ridge)
		for end: float in [-1.0,1.0]:
			s.box(root,Vector3(end*length/2,top+rise+0.52,0),Vector3(0.26,0.44,0.3),String(tower.get("ridge_ends",ridge)))
	if data.get("lanterns",false):
		for corner: Vector2 in [Vector2(-1,1),Vector2(1,1),Vector2(-1,-1),Vector2(1,-1)]:
			s.lantern(root,Vector3(corner.x*(tw/2+0.3),top-0.55,corner.y*(td/2+0.3)),false,String(data.get("lantern","d8452f:glow")))

## The curved pan tiles of the houses, on a gate. The second tier reaches
## past the upper eaves. The gilt 鸱吻 turn back in at the ends of the ridge.
func _tower_eaves(tower: Dictionary, span: Vector2, top: float, rise: float, roof: String) -> void:
	const Stepped = preload("res://presentation/voxel/props/voxel_stepped_roof.gd")
	var clay := s.color(roof)
	var lift := float(tower.get("eave_lift",0.7))
	var bronze := s.color(String(tower.get("ridge_ends","a3764d"))).darkened(0.23).to_html(false)
	var finish := {"timber":tower.get("timber","462b20"),"roof":roof,"rise":rise,"eave_lift":lift,"eave_tiles":true}
	finish["worn"] = float(data.get("wear",0.0))
	finish["worn_colors"] = [clay.lightened(0.14).to_html(false),clay.darkened(0.51).to_html(false),clay.lerp(Color("577162"),0.63).to_html(false)]
	var tiles := Stepped.new(s,root,null,finish)
	tiles.build(span,top)
	var outer := span/2
	var bell_y := top+lift-0.37
	if tower.get("double",false):
		var lower := finish.merged({"rise":0.56,"eave_lift":lift*0.94},true)
		Stepped.new(s,root,null,lower).build(span+Vector2.ONE*1.2,top-1.33)
		outer += Vector2(0.6,0.6)
		bell_y -= 1.33+lift*0.06
	for side: float in [-1.0,1.0]:
		var tip := Vector3(side*span.x/2,tiles.ridge_top,0)
		s.box(root,tip,Vector3(0.53,0.3,0.52),bronze)
		for i: int in 6:
			var a := 0.38+i*0.36
			var p := tip+Vector3(side*(sin(a)-0.4)*0.68,0.66*(1.0-cos(a)),0)
			s.tilted_box(root,p,Vector3(0.32,0.38-i*0.05,0.32-i*0.04),bronze,Vector3(0,0,a*side))
		s.box(root,tip+Vector3(-0.23*side,0.22,0),Vector3(0.36,0.23,0.29),bronze)
		s.box(root,tip+Vector3(0,0.24,0),Vector3(0.11,0.11,0.36),roof)
		# A wind-bell on the visible corner of the lower eaves.
		var bell := Node3D.new()
		bell.position = Vector3(side*(outer.x-0.17),bell_y,outer.y-0.17)
		root.add_child(bell)
		s.box(bell,Vector3(0,-0.23,0),Vector3(0.037,0.63,0.037),bronze)
		s.box(bell,Vector3(0,-0.64,0),Vector3(0.21,0.31,0.21),bronze)
		s.box(bell,Vector3(0,-0.8,0),Vector3(0.3,0.085,0.3),bronze)
		s.box(bell,Vector3(0,-1.07,0),Vector3(0.068,0.47,0.068),"863728")
		if ambience != null:
			ambience.sway(bell,side+top,0.13)

## A point `t` along the long axis, `y` up, `across` off its middle.
func _place(along_x: bool, t: float, y: float, across: float) -> Vector3:
	return Vector3(t,y,across) if along_x else Vector3(across,y,t)

## A pavilion's roof held up over open ground (its posts are blocked boxes of the layout, the
## roof raised by `elevation` onto them): beams and a painted frieze round the eaves, glazed
## tiles rising to a gilt finial (a point over a square plan, a ridge over a long one), the
## corners swept up, a second eave below (`double`, 重檐), wind bells at the corners that stir.
func _pavilion_roof(w: float, d: float) -> void:
	if data.get("roof_form","")=="square_hip":
		Joinery.new(s,root,data).square_hip(w,d,ambience)
		return
	if data.get("roof_form","") in ["butterfly","needle"]:
		Joinery.new(s,root,data).stepped_canopy(w,d,ambience)
		return
	if data.get("swept",false):
		if maxf(w,d)>=minf(w,d)*2.0:
			Joinery.new(s,_frame(0.0 if w>=d else PI/2),data).gallery(maxf(w,d),minf(w,d),ambience)
		else:
			Joinery.new(s,root,data).canopy(w,d,ambience)
		return
	var tint: String = String(data.get("roof","3c8a8a:gloss"))
	var timber: String = String(data.get("timber","8e3a2c"))
	var frieze: String = String(data.get("frieze","2f6a70"))
	for side: float in [-1.0,1.0]:
		s.box(root,Vector3(0,-0.04,side*d/2),Vector3(w+0.2,0.22,0.16),timber)
		s.box(root,Vector3(side*w/2,-0.04,0),Vector3(0.16,0.22,d+0.2),timber)
		s.box(root,Vector3(0,-0.24,side*d/2),Vector3(w,0.16,0.12),frieze)
		s.box(root,Vector3(side*w/2,-0.24,0),Vector3(0.12,0.16,d),frieze)
		for dot: int in maxi(1,floori(w/0.6)):
			s.box(root,Vector3(-w/2+0.3+dot*0.6,-0.24,side*(d/2+0.065)),Vector3(0.1,0.06,0.02),"c9a24a")
	var rise: float = float(data.get("rise",1.7))
	var span := Vector2(w+float(data.get("overhang",0.9)),d+float(data.get("overhang",0.9)))
	if data.get("double",false):
		_tiles(Vector3(0,-0.7,0),span+Vector2(0.9,0.9),0.3,tint,0.75)
	_tiles(Vector3.ZERO,span,rise,tint)
	var finial: String = String(data.get("finial","c9a24a"))
	var apex: float = 0.2+rise
	if absf(span.x-span.y) > 0.3:
		# A ridge along the longer side, its ends raised.
		var length: float = absf(span.x-span.y)+0.4
		var along_x: bool = span.x>span.y
		s.box(root,Vector3(0,apex+0.12,0),_along(along_x,length,0.22,0.26),Color(tint.get_slice(":",0)).darkened(0.15).to_html(false))
		for end: float in [-1.0,1.0]:
			s.box(root,(Vector3(end*length/2,apex+0.3,0) if along_x else Vector3(0,apex+0.3,end*length/2)),Vector3(0.24,0.36,0.24),finial)
	else:
		for tier: int in 3:
			s.box(root,Vector3(0,apex+0.12+tier*0.2,0),Vector3(0.34-tier*0.08,0.2,0.34-tier*0.08),finial)
	if data.get("bells",true):
		for corner: Vector2 in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
			var bell := Node3D.new()
			# Hung from the swept-up corner itself.
			bell.position = Vector3(corner.x*span.x/2,0.82,corner.y*span.y/2)
			root.add_child(bell)
			s.box(bell,Vector3(0,-0.18,0),Vector3(0.03,0.3,0.03),"4a3a2a")
			s.box(bell,Vector3(0,-0.4,0),Vector3(0.14,0.18,0.14),String(data.get("bell","b88a3a")))
			if ambience != null:
				ambience.sway(bell,corner.x*1.3+corner.y*0.7,0.14)

## Glazed tiles over a plan (`span`, units) rising `rise` to its middle, the eaves' corners swept
## up; with `ring`, only the outer band that wide (a lower eave). The colour's ":gloss" stays.
func _tiles(at: Vector3, span: Vector2, rise: float, tint: String, ring: float = 0.0) -> void:
	var base := Color(tint.get_slice(":",0))
	var suffix: String = "" if not tint.contains(":") else ":"+tint.get_slice(":",1)
	var cols: int = ceili(span.x/0.37)
	var rows: int = ceili(span.y/0.37)
	var half: float = minf(span.x,span.y)/2
	for z: int in rows:
		for x: int in cols:
			var px: float = -span.x/2+(x+0.5)*span.x/cols
			var pz: float = -span.y/2+(z+0.5)*span.y/rows
			var edge_x: float = span.x/2-absf(px)
			var edge_z: float = span.y/2-absf(pz)
			var inset: float = minf(edge_x,edge_z)
			if ring > 0.0 and inset > ring:
				continue
			var top: float = minf(1.0,inset/half)*rise
			var corner: float = pow(1.0-clampf(maxf(edge_x,edge_z)/1.3,0.0,1.0),2)*0.55
			var lift: float = pow(1.0-clampf(inset/0.6,0.0,1.0),3)*0.12
			var shade: String = base.lightened(((x+z)%3)*0.035).to_html(false)+suffix
			s.box(root,at+Vector3(px,0.15+top+corner+lift,pz),Vector3(span.x/cols+0.02,0.12,span.y/rows+0.02),shade)
	# The hips: darker ridges from each corner up toward the middle.
	if ring == 0.0:
		for corner: Vector2 in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
			for step: int in ceili(half/0.3):
				var t: float = step*0.3/half
				var px: float = corner.x*(span.x/2-t*half)
				var pz: float = corner.y*(span.y/2-t*half)
				var swept: float = pow(1.0-clampf(t*half/1.3,0.0,1.0),2)*0.55
				s.box(root,at+Vector3(px,0.25+t*rise+swept,pz),Vector3(0.18,0.12,0.18),base.darkened(0.18).to_html(false)+suffix)

## 石碑: an inscribed slab on its plinth, or borne on a stone tortoise (`turtle`, 赑屃), its top
## carved round (螭首), the incised columns of its text on both faces; `height` units tall.
func _stele(w: float, d: float) -> void:
	var colors: Array = _colors("colors",["8a8c84","9a9c93","74766f"])
	var height: float = float(data.get("height",2.4))
	var along_x: bool = w>=d
	var frame: Node3D = _frame(0.0 if along_x else PI/2)
	var width: float = maxf(w,d)*0.82
	var deep: float = minf(w,d)
	var thick: float = clampf(deep*0.45,0.22,0.5)
	var base: float = 0.35
	if data.get("turtle",false):
		# A long-necked tortoise, its shell in plates, four stubby feet, the slab on its back.
		base = 0.62
		s.box(frame,Vector3(0,0.26,0),Vector3(width*0.95,0.46,deep*0.95),String(colors[2]))
		s.box(frame,Vector3(0,0.52,0),Vector3(width*0.78,0.14,deep*0.78),String(colors[0]))
		for plate: int in 6:
			s.box(frame,Vector3(-width*0.3+(plate%3)*width*0.3,0.6,(plate/3-0.5)*deep*0.4),Vector3(width*0.2,0.03,deep*0.3),String(colors[1]))
		s.box(frame,Vector3(0,0.32,deep/2+0.12),Vector3(0.34,0.3,0.4),String(colors[2]))
		s.box(frame,Vector3(0,0.4,deep/2+0.32),Vector3(0.26,0.22,0.16),String(colors[0]))
		for foot: Vector2 in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
			s.box(frame,Vector3(foot.x*width*0.42,0.09,foot.y*deep*0.4),Vector3(0.3,0.18,0.28),String(colors[2]))
	else:
		s.box(frame,Vector3(0,base/2,0),Vector3(width*1.15,base,deep*0.9),String(colors[2]))
	if data.get("broken",false):
		# rockroad.c: 山前断碑字迹依稀可辨 — snapped off two thirds up, the top lying in the grass.
		height *= 0.62
		s.box(frame,Vector3(0,base+height/2,0),Vector3(width,height,thick),String(colors[0]))
		for tooth: int in 4:
			s.tilted_box(frame,Vector3(-width*0.36+tooth*width*0.24,base+height+0.06,0),Vector3(width*0.22,0.14+0.08*(tooth%2),thick),String(colors[0]),Vector3(0,0,0.2*(tooth%2)-0.1))
		s.tilted_box(frame,Vector3(width*0.9,0.12,deep*0.8),Vector3(width*0.8,thick,0.5),String(colors[1]),Vector3(0,0.6,0.1))
	else:
		s.box(frame,Vector3(0,base+height/2,0),Vector3(width,height,thick),String(colors[0]))
	for tier: int in 0 if data.get("broken",false) else 3:
		s.box(frame,Vector3(0,base+height+0.1+tier*0.18,0),Vector3(width*(0.92-tier*0.22),0.2,thick*1.05),String(colors[1] if tier%2==0 else colors[2]))
	if data.has("lichen"):
		var moss := String(data["lichen"])
		var rng_chip := Shapes.spot_rng(root.position, 916)
		# A chipped, stepped socket and dark seams down both sides of the inscription.
		s.box(frame, Vector3(0, base + 0.063, 0), Vector3(width * 1.08, 0.126, thick * 1.54), colors[0])
		for side: int in [-1, 1]:
			for k: int in 12:
				var x := width * side * 0.463
				var y := base + (k + 0.5) * height / 12
				var at := Vector3(x, y, thick * 0.42)
				var crust := k < 3 or (k > 7 and side < 0)
				var shade := moss if crust else String(colors[k % 2])
				s.box(frame, at, Vector3(0.106, height / 12, 0.19), shade)
				if crust:
					var chip := Vector3(rng_chip.randf_range(0.08, 0.22), 0.06, 0.093)
					s.box(frame, at + Vector3(-side * 0.06, 0, 0.081), chip, s.color(moss).lightened(0.12).to_html(false))
			for k: int in 5:
				var at := Vector3(side * (width * 0.46 - k * 0.037), base + height * (0.51 + side * 0.14) + k * 0.055, thick * 0.5 + 0.025)
				s.box(frame, at, Vector3(0.045, 0.061, 0.018), colors[2])
	var pebbles: Array = data.get("pebbles",[])
	if not pebbles.is_empty():
		_stone_offerings(frame,width,deep,base,thick,height,colors,pebbles)
	var cols: int = maxi(2,floori(width/0.2))
	var lines: String = Color(String(colors[2])).darkened(0.3).to_html(false)
	for face: float in [-1.0,1.0]:
		s.box(frame,Vector3(0,base+height*0.5,face*(thick/2+0.005)),Vector3(width*0.86,height*0.86,0.012),String(colors[1]))
		for col: int in cols:
			var x: float = -width*0.38+col*width*0.76/maxf(1,cols-1)
			for row: int in maxi(2,floori(height*0.75/0.17)):
				if (col*7+row*3)%9==0:
					continue
				s.box(frame,Vector3(x,base+height*0.86-row*0.17,face*(thick/2+0.012)),Vector3(0.08,0.1,0.012),lines)
	if data.has("text"):
		# Carved down the middle of the near face, over the faint columns.
		var tablet := String(colors[2]) if pebbles.is_empty() else String(colors[1])
		var letter_band := minf(width*(0.3 if pebbles.is_empty() else 0.36),0.5)
		var title := Label3D.new()
		title.text = VoxelLettering.words(data)
		title.position = Vector3(0,base+height*0.5,thick/2+0.03)
		title.pixel_size = 0.006
		title.font_size = 52
		title.width = 40.0
		title.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
		if data.has("lichen"):
			title.pixel_size = 0.0072
		title.outline_size = 0
		title.modulate = Color(String(data.get("letters","d8d4c8")))
		var taken := VoxelLettering.lay(title,Vector2(width*0.58,height*0.78),true)
		# Longer names than the Chinese take a wider band out of the columns.
		if title.autowrap_mode==TextServer.AUTOWRAP_WORD:
			letter_band = maxf(letter_band,taken.x+0.08)
		s.box(frame,Vector3(0,base+height*0.5,thick/2+0.02),Vector3(letter_band,height*0.8,0.012),tablet)
		frame.add_child(title)


## Small, flat stones laid by successive travellers on the plinth and in
## short balancing piles on the ground. Build up from each previous top.
func _stone_offerings(frame: Node3D, width: float, deep: float, base: float, thick: float, height: float, stone: Array, pebbles: Array) -> void:
	var scatter := Shapes.spot_rng(root.position,734)
	s.box(frame,Vector3(0,base+0.054,0),Vector3(width*1.06,0.108,thick*1.38),stone[0])
	for side: int in [-1,1]:
		for k: int in 9:
			var at := Vector3(side*(width*0.5-0.043),base+(k+0.5)*height/9,thick*0.5)
			s.box(frame,at,Vector3(0.087,height/9,scatter.randf_range(0.05,0.10)),stone[scatter.randi()%3])
		for i: int in 8:
			var top := base if i==0 else 0.016
			var size := 0.18 if i==0 else scatter.randf_range(0.14,0.26)
			var x := side*(width*0.42+(0.15 if i>0 else 0.0))*cos(i*0.29)
			var z := deep*(0.37 if i==0 else 0.59+0.26*sin(i*1.8))
			if i>0:
				z = maxf(z,deep*0.46+size*0.5)
			var pile := 2 if i==0 or i==4 else 1
			for j: int in (4 if i==1 else pile):
				var dy := size*scatter.randf_range(0.38,0.58)
				s.tilted_box(frame,Vector3(x,top+dy*0.5,z),Vector3(size,dy,size*0.86),pebbles[scatter.randi()%pebbles.size()],Vector3(0,scatter.randf_range(-0.37,0.37),0))
				top += dy
				size *= 0.81

## 大香炉: a great bronze censer on a stone base: a round belly on three legs, two ears, a lid
## stepped up to a knob and pierced for the smoke, the embers glowing inside, incense smoke
## curling up from it.
func _censer(w: float) -> void:
	if data.get("open_bowl",false):
		const Burners = preload("res://presentation/voxel/props/voxel_burners.gd")
		Burners.open_bowl(s,root,ambience,data,w)
		return
	var bronze: Array = _colors("colors",["5d5440","706549","4a4434"])
	s.box(root,Vector3(0,0.12,0),Vector3(w*0.98,0.24,w*0.98),String(data.get("base","a8a598")))
	for leg: int in 3:
		var a: float = leg*TAU/3.0+PI/2
		s.box(root,Vector3(cos(a)*w*0.28,0.46,sin(a)*w*0.28),Vector3(0.16,0.46,0.16),String(bronze[2]))
	s.box(root,Vector3(0,0.98,0),Vector3(w*0.74,0.62,w*0.74),String(bronze[0]))
	s.box(root,Vector3(0,0.92,0),Vector3(w*0.84,0.34,w*0.84),String(bronze[1]))
	s.box(root,Vector3(0,1.3,0),Vector3(w*0.8,0.08,w*0.8),String(bronze[2]))
	for side: float in [-1.0,1.0]:
		s.box(root,Vector3(side*w*0.43,1.47,0),Vector3(0.08,0.34,0.24),String(bronze[1]))
	for tier: int in 3:
		s.box(root,Vector3(0,1.42+tier*0.13,0),Vector3(w*(0.62-tier*0.17),0.13,w*(0.62-tier*0.17)),String(bronze[tier%2]))
	s.box(root,Vector3(0,1.85,0),Vector3(0.14,0.14,0.14),String(data.get("knob","c9a24a")))
	for hole: int in 4:
		var a: float = hole*TAU/4.0
		s.box(root,Vector3(cos(a)*w*0.31,1.42,sin(a)*w*0.31),Vector3(0.1,0.07,0.1),"e8803a:glow")
	if ambience != null:
		ambience.smoke(root,Vector3(0,1.95,0),String(data.get("smoke","cfcac0")),6,0.16)

## 金水河 (native:imperial/bridges: 一道弯弯的河从西流到东，河水是绿的，水面上漂着几片落叶): a stretch
## of a walled river running along the box's length — green water (`color`) between two dressed
## stone banks (`stone`), each a low kerb with stub posts (`rail`: post, cap), weed at the
## waterline, a few fallen leaves (`leaves`) adrift. `ends` ("west", "east"): where a bridge
## crosses beside it the stretch ends in that bridge's parapet (栏杆上雕着龙，龙的爪子缺了好几根，
## 青苔从缺口里长出来) — every post carved (`dragons`: a dragon reared on each, a head gone on
## some, moss in the break); an end without one is open to the next stretch.
func _canal(w: float, d: float) -> void:
	var stone: Array = _colors("stone",["c6c2b6","d2cec2","b0ac9e"])
	var rail: Array = _colors("rail",["dcd8cc","eae6da"])
	var leaves: Array = _colors("leaves",["a8843a","8a6a2e","b89a4a"])
	var moss: Array = ["5a7a46","6a8a50","4e6c3e"]
	var vary: RandomNumberGenerator = Shapes.spot_rng(root.position,9)
	if data.has("current") and ambience != null:
		const Current = preload("res://presentation/voxel/props/voxel_canal_current.gd")
		var sheet := Current.new()
		root.add_child(sheet)
		sheet.build(s,ambience,Vector2(w,d-0.48),String(data["color"]),float(data["current"]),leaves)
		if canal_water != null:
			canal_water.bind_shine(sheet.material_override as ShaderMaterial)
	else:
		s.box(root,Vector3(0,0.015,0),Vector3(w,0.03,d-0.5),String(data.get("color","3a5a4a"))+":gloss")
		for glint: int in maxi(2,roundi(w)):
			s.box(root,Vector3(vary.randf_range(-0.45,0.45)*w,0.034,vary.randf_range(-0.3,0.3)*(d-0.6)),Vector3(vary.randf_range(0.2,0.5),0.004,0.03),"8aa89a")
		for leaf: int in maxi(1,roundi(w*0.7)):
			s.tilted_box(root,Vector3(vary.randf_range(-0.45,0.45)*w,0.04,vary.randf_range(-0.3,0.3)*(d-0.7)),Vector3(0.12,0.008,0.08),String(leaves[leaf%leaves.size()]),Vector3(0,vary.randf()*TAU,0))
	for side: float in [-1.0,1.0]:
		var z: float = side*(d/2-0.14)
		if data.has("current"):
			# The bank runs up to the bridge heads. Keep the approaches low.
			for i: int in maxi(1,ceili(w)):
				var run := w/ceilf(w)
				var at := Vector3((i+0.5)*run-w/2,0.075,side*(d/2+0.14))
				s.box(root,at,Vector3(run-0.014,0.11,0.47),stone[i%stone.size()])
				s.box(root,at+Vector3(0,0.03,0.29*side),Vector3(run-0.01,0.043,0.11),stone[2])
		s.box(root,Vector3(0,0.14,z),Vector3(w,0.28,0.28),String(stone[0]))
		s.box(root,Vector3(0,0.3,z),Vector3(w,0.05,0.34),String(stone[1]))
		# Weed and damp where the water meets the stone.
		for tuft: int in maxi(1,roundi(w*0.8)):
			s.box(root,Vector3(vary.randf_range(-0.48,0.48)*w,0.07,z-side*0.15),Vector3(vary.randf_range(0.12,0.4),0.1,0.03),String(moss[tuft%3]))
		# The bank's own rail is low — a kerb with a stub of a post now and then — so the water shows
		# and the bridges' parapets stand above it.
		var posts: int = maxi(1,roundi(w/1.2))
		for post: int in posts:
			var x: float = -w/2+(post+0.5)*w/posts
			s.box(root,Vector3(x,0.42,z),Vector3(0.16,0.2,0.16),String(rail[0]))
			s.box(root,Vector3(x,0.54,z),Vector3(0.2,0.06,0.2),String(rail[1]))
	var ends: Array = data.get("ends",[])
	var parapets: Array = data.get("parapets",[])
	for index: int in ends.size():
		var end := String(ends[index])
		var side: float = -1.0 if end == "west" else 1.0
		var x: float = side*(w/2-0.15)
		if index<parapets.size():
			_parapet(x,d,String(parapets[index]),stone,rail,moss)
			continue
		s.box(root,Vector3(x,0.16,0),Vector3(0.3,0.32,d),String(stone[2]))
		var posts: int = maxi(2,roundi(d/0.8))
		for post: int in posts+1:
			var z: float = -d/2+0.1+post*(d-0.2)/posts
			var broken: bool = vary.randf() < 0.22
			s.box(root,Vector3(x,0.62,z),Vector3(0.16,0.6,0.16),String(rail[0]))
			if not data.get("dragons",false):
				s.box(root,Vector3(x,0.96,z),Vector3(0.2,0.1,0.2),String(rail[1]))
			elif broken:
				s.box(root,Vector3(x,0.95,z),Vector3(0.12,0.06,0.12),String(moss[post%3]))
			else:
				s.box(root,Vector3(x,1.0,z),Vector3(0.2,0.16,0.2),String(rail[1]))
				s.box(root,Vector3(x+side*0.08,1.14,z),Vector3(0.14,0.14,0.22),String(rail[1]))
				s.box(root,Vector3(x+side*0.14,1.2,z),Vector3(0.08,0.06,0.1),String(rail[0]))
			if post < posts:
				var mid: float = z+(d-0.2)/posts*0.5
				if not (broken and vary.randf() < 0.5):
					s.box(root,Vector3(x,0.52,mid),Vector3(0.06,0.32,(d-0.2)/posts-0.16),String(rail[1]))
				s.box(root,Vector3(x,0.78,mid),Vector3(0.1,0.08,(d-0.2)/posts-0.16),String(rail[0]))

## The canal ends own the parapets. Openwork on the narrow crossings,
## a single relief panel on either side of the ceremonial way.
func _parapet(x: float, d: float, style: String, stone: Array, rail: Array, moss: Array) -> void:
	var carved := style=="imperial" and bool(data.get("dragons",false))
	var spans := 1 if carved else 2
	var stride := (d-0.3)/spans
	var high := 0.91 if carved else (0.78 if style=="framed" else 0.68)
	var vary := Shapes.spot_rng(root.position+Vector3.RIGHT*x,39)
	var shade := Color(stone[2]).darkened(0.15).to_html(false)
	var white := String(rail[1])
	s.box(root,Vector3(x,0.105,0),Vector3(0.29,0.21,d),shade)
	s.box(root,Vector3(x,0.247,0),Vector3(0.32,0.074,d),String(stone[0]))
	for i: int in spans+1:
		var z := stride*(i-spans*0.5)
		var top := high+(0.08 if i==1 and spans==2 else 0.0)
		var post := Vector3(x,top,z)
		s.box(root,Vector3(x,0.31,z),Vector3(0.272,0.104,0.28),String(stone[1]))
		s.box(root,Vector3(x,(top+0.36)/2,z),Vector3(0.20,top-0.36,0.2),String(rail[0]))
		s.box(root,post,Vector3(0.27,0.08,0.27),white)
		s.box(root,post+Vector3.UP*0.07,Vector3(0.158,0.08,0.16),String(stone[2]))
		if carved:
			# Paired stone heads look out over the water, the brows worn to gold.
			var out := -signf(x)
			s.box(root,post+Vector3.UP*0.184,Vector3(0.25,0.19,0.21),white)
			s.box(root,post+Vector3(out*0.163,0.145,0),Vector3(0.152,0.112,0.155),String(rail[0]))
			s.box(root,post+Vector3(out*0.211,0.205,0),Vector3(0.08,0.065,0.17),white)
			for horn: int in [-1,1]:
				s.box(root,post+Vector3(-out*0.091,0.295,horn*0.076),Vector3(0.072,0.106,0.064),String(rail[0]))
				s.box(root,post+Vector3(out*0.076,0.216,horn*0.11),Vector3(0.056,0.048,0.024),"776f58")
				s.box(root,post+Vector3(out*0.066,0.256,horn*0.11),Vector3(0.124,0.04,0.052),"e5d7b8")
		else:
			s.box(root,post+Vector3.UP*0.144,Vector3(0.205,0.096,0.205),white)
			if style=="framed":
				s.box(root,post+Vector3.UP*0.217,Vector3(0.125,0.058,0.125),String(rail[0]))
		if i==spans:
			break
		var mid := z+stride/2
		var width := stride-0.2
		s.box(root,Vector3(x,high-0.052,mid),Vector3(0.16,0.102,width),white)
		if carved:
			s.box(root,Vector3(x,0.538,mid),Vector3(0.11,0.51,width),shade)
			s.box(root,Vector3(x,0.806,mid),Vector3(0.13,0.026,width),String(rail[0]))
			_dragon_panel(x,width,white,moss)
		else:
			# A pierced balustrade keeps the narrower crossings open.
			for side: int in [-1,1]:
				s.box(root,Vector3(x,high*0.5+0.09,mid+side*width*0.27),Vector3(0.111,high-0.384,0.096),String(rail[0]))
			if style=="framed":
				s.box(root,Vector3(x,0.47,mid),Vector3(0.099,0.084,width*0.6),String(rail[0]))
		for fleck: int in 4:
			var stain := Vector3(x-signf(x)*0.15,0.16-fleck*0.031,z+vary.randf_range(0.0,0.16))
			s.box(root,stain,Vector3(0.04,0.09,0.1),String(moss[fleck%moss.size()]))


## Read each contiguous stroke as one raised stone. The foreclaw breaks
## off at the wrist and two shades of moss grow through the lost talons.
func _dragon_panel(x: float, width: float, white: String, moss: Array) -> void:
	const MOTIF := [
		"...#..##.....................",
		"....###.....####..........##.",
		"..####.#...######........#...",
		".##.####..##....##......##...",
		"...#..######....####...##....",
		"....###.###.....##.#####.....",
		"......#..#.....##.....#......",
		"....mm..m......###...........",
		"...mm.mmo.....#.#.#..........",
	]
	var unit: float = width/String(MOTIF[0]).length()
	for y: int in MOTIF.size():
		var row: String = MOTIF[y]
		var col := 0
		while col<row.length():
			var first := col
			var tile := row[col]
			while col<row.length() and row[col]==tile:
				col += 1
			if tile==".":
				continue
			var tone := white if tile=="#" else String(moss[0 if tile=="m" else 1])
			var z := ((first+col)*unit-width)*0.5*signf(x)
			s.box(root,Vector3(x,0.754-0.052*y,z),Vector3(0.16,0.052,(col-first)*unit),tone)


## 汉白玉桥 (native:imperial/bridges: 并排五座汉白玉的桥，当中一座最宽): the deck of a flat marble bridge
## walked across along the box's depth, in long slabs worn pale down the middle, moss (`moss`) in
## the joints. Its parapets are the ends of the river's stretches either side (canal `ends`).
func _marble_bridge(w: float, d: float) -> void:
	var stone: Array = _colors("colors",["d6d2c6","e2ded2","c4c0b2"])
	var moss: Array = _colors("moss",["5a7a46","6a8a50","4e6c3e"])
	var vary: RandomNumberGenerator = Shapes.spot_rng(root.position,11)
	if data.has("paving"):
		_dressed_span(w,d,stone,moss,vary)
		return
	var rows: int = maxi(2,roundi(d/0.75))
	var cols: int = maxi(1,roundi(w/1.6))
	for row: int in rows:
		for col: int in cols:
			var worn: bool = absf((col+0.5)/cols-0.5) < 0.3
			var at := Vector3(-w/2+(col+0.5)*w/cols,0.03,-d/2+(row+0.5)*d/rows)
			s.box(root,at,Vector3(w/cols-0.03,0.06,d/rows-0.03),String(stone[1 if worn else (row+col)%2*2]))
			if vary.randf() < 0.15:
				s.box(root,at+Vector3(vary.randf_range(-0.3,0.3)*w/cols,0.032,d/rows/2),Vector3(vary.randf_range(0.15,0.4),0.008,0.05),String(moss[row%moss.size()]))

## The walking surface stays nearly flat. Each tread rises just the thickness
## of a worn lip. Long stones run up the centre, narrower dressed stones frame it.
func _dressed_span(w: float, d: float, stone: Array, moss: Array, vary: RandomNumberGenerator) -> void:
	var style := String(data["paving"])
	var broad := style=="imperial"
	var rim := w*0.133 if broad else (0.212 if style=="framed" else 0.105)
	var field := w-2*rim
	var ash := Color(stone[2]).darkened(0.19).to_html(false)
	var steps := maxi(3,roundi(d/0.78))
	var stride := d/steps
	# Clear even the proudest hewn courtyard flags at the two landings.
	for end: int in [-1,1]:
		s.box(root,Vector3(0,0.053,end*(d*0.5+0.14)),Vector3(w-0.012,0.099,0.27),stone[2])
		s.box(root,Vector3(0,0.071,end*(d*0.5+0.307)),Vector3(w-0.019,0.049,0.074),stone[0])
	s.box(root,Vector3(0,0.044,0),Vector3(w,0.088,d),ash)
	for step: int in steps:
		var z := -d/2+(step+0.5)*stride
		var h := 0.099+mini(step,steps-1-step)*0.014
		var centre := field*0.42 if broad else field
		var polished := String(stone[1]) if step>0 and step<steps-1 else String(stone[0])
		# A satin highlight on the rubbed marble, quieter than water.
		s.box(root,Vector3(0,h/2,z),Vector3(centre-0.025,h,stride-0.024),polished+Shapes.GLAZED_CLAY)
		for side: int in [-1,1]:
			if broad:
				s.box(root,Vector3(side*(field+centre)/4,h/2,z),Vector3((field-centre)/2-0.024,h+0.01,stride-0.024),Shapes.tinted(stone[0],vary,0.04))
			var edge := side*(w-rim)/2
			var at := Vector3(edge,h+0.009,z)
			s.box(root,at-Vector3.UP*h/2,Vector3(rim-0.012,h,stride-0.016),String(stone[2]))
			if style!="plain":
				s.box(root,at+Vector3(-side*(rim/2-0.061),0.013,0),Vector3(0.092,0.028,stride-0.012),String(stone[1]))
			if broad:
				# Paired cloud scrolls in the edge courses. Turn back at the crown.
				var turn := 1.0 if z<0.0 else -1.0
				var wax := String(stone[0])
				s.box(root,at+Vector3(side*0.065,0.012,0),Vector3(0.424,0.026,stride*0.69),ash)
				s.box(root,at+Vector3(side*0.065,0.035,turn*0.126),Vector3(0.338,0.025,0.086),wax)
				s.box(root,at+Vector3(side*0.19,0.035,-turn*0.013),Vector3(0.088,0.025,0.202),wax)
				s.box(root,at+Vector3(side*0.092,0.035,-turn*0.111),Vector3(0.284,0.025,0.08),wax)
				s.box(root,at+Vector3(0,0.035,-turn*0.044),Vector3(0.104,0.025,0.067),wax)
			# Old chips and lichen interrupt the joints, away from the walking line.
			var flaw := Vector3(side*field*vary.randf_range(0.33,0.48),h+0.005,z+stride*0.48)
			var green := vary.randf()<0.21
			for chip: int in vary.randi_range(1,3):
				var tone := String(moss[chip%moss.size()]) if green else String(stone[2])
				s.box(root,flaw,Vector3(vary.randf_range(0.055,0.139),0.012,0.047),tone)
				flaw += Vector3(-side*0.038,0,-0.046)


## 大铜缸 (native:imperial/square: 缸身生了绿锈，缸沿有一圈被手摸亮的铜色): a palace's great bronze
## vat on its stone stand, a full belly drawn in at the foot and the neck, a beast's face with a
## ring on either side, verdigris (`rust`) crept over it in patches that differ vat by vat, the
## rim (`rim`) rubbed bright by hands. `water`: what stands in it ("" for none, a `scum` colour
## for 结了一层薄薄的绿); `cracked` (lanes_north: 几口裂了的大缸): split down the side, a piece of
## the lip gone, the rain in it low.
func _bronze_vat(w: float) -> void:
	var bronze: Array = _colors("bronze",["6a5a3c","7c6a44","52462e"])
	var rust: Array = _colors("rust",["5c8a72","6e9a80","4c7862"])
	var vary: RandomNumberGenerator = Shapes.spot_rng(root.position,5)
	var h: float = vary.randf_range(1.12,1.24)
	var cracked: bool = data.get("cracked",false)
	s.box(root,Vector3(0,0.09,0),Vector3(w*0.84,0.18,w*0.84),String(data.get("stand","c6c2b6")))
	_round(Vector3(0,0.2,0),w*0.6,0.08,String(bronze[2]))
	_round(Vector3(0,0.24+h*0.1,0),w*0.68,h*0.2,String(bronze[0]))
	_round(Vector3(0,0.24+h*0.42,0),w*0.92,h*0.46,String(bronze[0]))
	_round(Vector3(0,0.24+h*0.42,0),w*0.98,h*0.26,String(bronze[1]))
	_round(Vector3(0,0.24+h*0.72,0),w*0.8,h*0.16,String(bronze[0]))
	var top: float = 0.24+h*0.8
	# The lip, rubbed bright; a cracked vat has lost a piece of it.
	_round(Vector3(0,top+0.04,0),w*0.94,0.08,String(data.get("rim","c89a4a")))
	for side: int in 4:
		var a: float = side*PI/2
		var out := Vector3(cos(a),0,sin(a))
		var along := Vector3(-sin(a),0,cos(a))
		# Verdigris from the lip down and up from the foot, never the same on two faces.
		for patch: int in vary.randi_range(2,3):
			var across: float = vary.randf_range(-0.15,0.15)*w
			var tall: float = vary.randf_range(0.14,0.42)*h
			var from_top: bool = vary.randf() < 0.6
			var y: float = (0.24+h*0.55-tall/2) if from_top else (0.24+h*0.3+tall/2)
			var wide: float = vary.randf_range(0.08,0.16)*w
			s.box(root,out*w*0.492+along*across+Vector3(0,y,0),Vector3(0.02 if side%2==0 else wide,tall,wide if side%2==0 else 0.02),String(rust[patch%rust.size()]))
		# And on the shoulders between the faces.
		var corner: Vector3 = (out+along)*w*0.352
		var down: float = vary.randf_range(0.16,0.4)*h
		s.box(root,corner+Vector3(0,0.24+h*0.6-down/2,0),Vector3(0.06,down,0.06),String(rust[side%rust.size()]))
		if side%2 == 0:
			# 铺首: a beast's face and its ring.
			s.box(root,out*w*0.51+Vector3(0,0.24+h*0.5,0),Vector3(0.06,0.2,0.22),String(bronze[2]))
			s.box(root,out*w*0.55+Vector3(0,0.24+h*0.38,0),Vector3(0.04,0.16,0.16),String(bronze[1]))
	var water: String = String(data.get("water","2e4a44:gloss"))
	# Inside the lip, dark: a cracked vat's stands low, down in its shadow; an empty one is all shadow.
	var surface: String = "1c1a16"
	if not water.is_empty():
		surface = Color(water.get_slice(":",0)).darkened(0.45).to_html(false) if cracked else water
	_round(Vector3(0,top+0.07,0),w*0.74,0.03,surface)
	if data.has("scum") and not water.is_empty():
		for film: int in 5:
			s.box(root,Vector3(vary.randf_range(-0.2,0.2)*w,top+0.09,vary.randf_range(-0.2,0.2)*w),Vector3(vary.randf_range(0.12,0.3),0.006,vary.randf_range(0.1,0.26)),String(data["scum"]))
	if cracked:
		s.box(root,Vector3(w*0.12,top+0.05,w*0.44),Vector3(w*0.22,0.11,0.14),"1c1a16")
		s.tilted_box(root,Vector3(w*0.1,0.24+h*0.45,w*0.497),Vector3(0.03,h*0.7,0.02),"2a241a",Vector3(0,0,0.18))
		s.tilted_box(root,Vector3(w*0.16,0.24+h*0.6,w*0.497),Vector3(0.025,h*0.3,0.02),"2a241a",Vector3(0,0,-0.4))
		s.shard(root,Vector3(w*0.3,0.08,w*0.66),Vector3(0.3,0.1,0.2),String(bronze[0]),3,0.6)
	if data.get("mirror",false) and not water.is_empty():
		_vat_reflection(w,top+0.085,vary)
	if ambience != null and data.has("flight"):
		# Match the two real lips, including the small difference in their casting heights.
		var flight := String(data["flight"])
		var perch := Vector3(0,top+0.08,w*0.415)
		if _vat_perches.has(flight):
			const Magpie = preload("res://presentation/voxel/props/voxel_rail_magpie.gd")
			var start := root.transform.affine_inverse()*_vat_perches[flight]
			root.add_child(Magpie.new(s,ambience,start,perch))
			_vat_perches.erase(flight)
		else:
			_vat_perches[flight] = root.transform*perch


## A band of sky broken by ripples, leaving the middle dark. Reflective
## facets sit just above the water and stay within the clipped corners.
func _vat_reflection(w: float, y: float, vary: RandomNumberGenerator) -> void:
	var side := -1 if vary.randf()<0.5 else 1
	for i: int in 4:
		var x := (i-1.5)*0.106
		var z := side*(0.21-0.025*absi(2-i))
		var color := "b3dadd:gloss" if i==1 else "638e93:gloss"
		s.box(root,Vector3(x*w,y+0.006,z*w),Vector3(0.105,0.01,vary.randf_range(0.042,0.099))*w,color)
	for i: int in 3:
		s.box(root,Vector3((-0.1+i*0.088)*w,y+0.006,-side*(0.26-i*0.017)*w),Vector3(0.081*w,0.009,0.027*w),"cf9e55:gloss")
	if vary.randf()<0.46:
		var leaf := Vector3(vary.randf_range(-0.16,0.16)*w,y+0.014,vary.randf_range(-0.07,0.06)*w)
		s.box(root,leaf,Vector3(0.148,0.015,0.079),"c37722")
		s.box(root,leaf+Vector3(0.045,0.002,0.05),Vector3(0.105,0.016,0.042),"e7ac43")
		s.box(root,leaf-Vector3(0.09,0,0.027),Vector3(0.063,0.014,0.025),"934830")

## A round of boxes: a thing `across` wide and `tall` high about `at`, its corners cut the way a
## turned or cast thing's are (a square, and a cross through it).
func _round(at: Vector3, across: float, tall: float, hex: String) -> void:
	s.box(root,at,Vector3(across*0.74,tall,across*0.74),hex)
	s.box(root,at,Vector3(across,tall,across*0.42),hex)
	s.box(root,at,Vector3(across*0.42,tall,across),hex)

## 日晷 (native:imperial/square: 一座汉白玉的日晷，晷面斜斜地朝着南天，铜针的影子落在刻度上): a marble
## sundial on its pillar, facing +z — a stepped foot, a square shaft, the round face tilted to the
## southern sky with the hours cut round its rim, the bronze needle through its middle.
func _sundial(w: float) -> void:
	var stone: Array = _colors("stone",["dcd8cc","e8e4d8","c2beb0"])
	var bronze: String = String(data.get("bronze","8a6a3a"))
	s.box(root,Vector3(0,0.1,0),Vector3(w*0.9,0.2,w*0.9),String(stone[2]))
	s.box(root,Vector3(0,0.28,0),Vector3(w*0.7,0.16,w*0.7),String(stone[0]))
	s.box(root,Vector3(0,0.86,0),Vector3(w*0.34,1.0,w*0.34),String(stone[1]))
	s.box(root,Vector3(0,0.86,0),Vector3(w*0.4,0.12,w*0.4),String(stone[2]))
	s.box(root,Vector3(0,1.4,0),Vector3(w*0.52,0.1,w*0.52),String(stone[0]))
	var face := Node3D.new()
	face.position = Vector3(0,1.86,0)
	face.rotation.x = -0.87
	root.add_child(face)
	# The face, round as boxes go: a square with its corners cut.
	s.box(face,Vector3.ZERO,Vector3(w*0.84,w*0.56,0.1),String(stone[1]))
	s.box(face,Vector3.ZERO,Vector3(w*0.56,w*0.84,0.1),String(stone[1]))
	s.box(face,Vector3.ZERO,Vector3(w*0.72,w*0.72,0.1),String(stone[0]))
	for hour: int in 12:
		var a: float = hour*TAU/12.0
		s.box(face,Vector3(cos(a)*w*0.32,sin(a)*w*0.32,0.052),Vector3(0.04,0.04,0.01),String(stone[2]))
	s.box(face,Vector3(0,0,0),Vector3(0.04,0.04,w*0.9),bronze)
	s.box(face,Vector3(0,0,0.06),Vector3(0.1,0.1,0.03),bronze)
	# The needle's shadow lying across the hours.
	s.box(face,Vector3(w*0.14,-w*0.06,0.054),Vector3(w*0.3,0.025,0.006),"8a867a")

## 铜龟 (native:imperial/square: 殿前…一座铜龟): a bronze tortoise on a marble plinth, facing +z, its
## dragon's head reared, the shell in ridged plates, green with age (`rust`) in the hollows, the
## head and the shell's top rubbed bright.
func _bronze_tortoise(w: float) -> void:
	var bronze: Array = _colors("bronze",["6a5a3c","80704a","52462e"])
	var rust: Array = _colors("rust",["5c8a72","6e9a80"])
	var stone: Array = _colors("stone",["dcd8cc","c2beb0"])
	s.box(root,Vector3(0,0.2,0),Vector3(w*0.8,0.4,w*1.0),String(stone[0]))
	s.box(root,Vector3(0,0.43,0),Vector3(w*0.88,0.06,w*1.08),String(stone[1]))
	for x: float in [-1.0,1.0]:
		for z: float in [-1.0,1.0]:
			s.box(root,Vector3(x*w*0.27,0.56,z*w*0.3),Vector3(0.16,0.2,0.2),String(bronze[2]))
	s.box(root,Vector3(0,0.76,-0.02),Vector3(w*0.62,0.24,w*0.8),String(bronze[0]))
	s.box(root,Vector3(0,0.93,-0.02),Vector3(w*0.5,0.14,w*0.66),String(bronze[1]))
	s.box(root,Vector3(0,1.03,-0.02),Vector3(w*0.32,0.08,w*0.44),String(bronze[1]))
	for plate: int in 6:
		var x: float = (plate%2-0.5)*w*0.3
		var z: float = (plate/2-1)*w*0.24-0.02
		s.box(root,Vector3(x,0.89,z),Vector3(0.03,0.1,w*0.2),String(rust[plate%rust.size()]))
	for seam: int in 2:
		s.box(root,Vector3(0,0.9,(seam-0.5)*w*0.26-0.02),Vector3(w*0.56,0.03,0.03),String(rust[seam%rust.size()]))
	# The neck stretched up and the dragon's head, mouth open to the sky; a short tail.
	s.tilted_box(root,Vector3(0,0.98,w*0.44),Vector3(0.16,0.44,0.16),String(bronze[0]),Vector3(0.5,0,0))
	s.box(root,Vector3(0,1.24,w*0.56),Vector3(0.22,0.18,0.3),String(bronze[1]))
	s.box(root,Vector3(0,1.3,w*0.7),Vector3(0.14,0.06,0.12),String(bronze[1]))
	s.box(root,Vector3(0,1.18,w*0.7),Vector3(0.12,0.05,0.1),String(bronze[2]))
	for x: float in [-0.08,0.08]:
		s.box(root,Vector3(x,1.36,w*0.5),Vector3(0.04,0.1,0.04),String(bronze[2]))
	s.box(root,Vector3(0,0.72,-w*0.46),Vector3(0.08,0.08,0.16),String(bronze[2]))

## 石灯: a stone lantern: a square foot and shaft, the fire box with its windows lit at night, a
## cap curling up at its corners, a jewel on top. By its place each is a little taller or
## shorter than the next, leans a touch, is mossed low down, and now and then one is unlit.
func _stone_lantern() -> void:
	var stone: Array = _colors("colors",["bdb9ad","aaa79a","cbc8bc"])
	var vary: RandomNumberGenerator = Shapes.spot_rng(root.position)
	var height: float = float(data.get("height",1.6))*vary.randf_range(0.9,1.1)
	root.rotation.x += vary.randf_range(-0.03,0.03)
	root.rotation.z += vary.randf_range(-0.03,0.03)
	s.box(root,Vector3(0,0.09,0),Vector3(0.62,0.18,0.62),String(stone[1]))
	s.box(root,Vector3(0,0.24,0),Vector3(0.44,0.12,0.44),String(stone[0]))
	s.box(root,Vector3(0,0.3+height*0.2,0),Vector3(0.22,height*0.4,0.22),String(stone[0]))
	for patch: int in vary.randi_range(0,3):
		var a: float = vary.randf()*TAU
		var low: bool = vary.randf()<0.6
		var at := Vector3(cos(a)*(0.32 if low else 0.115),0.12+vary.randf()*0.08 if low else 0.34+vary.randf()*height*0.3,sin(a)*(0.32 if low else 0.115))
		s.box(root,at,Vector3(0.1,0.08,0.1) if low else Vector3(0.06,0.14,0.06),["5a7a46","6a8a50","4e6c3e"][patch%3])
	# A tended lantern stays lit. Its own box and sill must not trap the
	# light once shadow maps switch on near the player.
	var tended := data.has("flame")
	var cage := root
	if tended:
		cage = Node3D.new()
		cage.set_meta("light_fixture",true)
		root.add_child(cage)
	s.box(cage,Vector3(0,0.3+height*0.42,0),Vector3(0.5,0.08,0.5),String(stone[2]))
	var box_y: float = 0.3+height*0.58
	s.box(cage,Vector3(0,box_y,0),Vector3(0.4,height*0.24,0.4),String(stone[0]))
	for out: Vector3 in [Vector3(0,0,1),Vector3(0,0,-1),Vector3(1,0,0),Vector3(-1,0,0)]:
		s.window(cage,Vector3(0,box_y,0)+out*0.205,Vector3(0.2,height*0.15,0.02) if out.z != 0.0 else Vector3(0.02,height*0.15,0.2))
	s.box(root,Vector3(0,box_y+height*0.16,0),Vector3(0.66,0.1,0.66),String(stone[2]))
	s.box(root,Vector3(0,box_y+height*0.22,0),Vector3(0.44,0.1,0.44),String(stone[1]))
	for corner: Vector2 in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
		s.box(root,Vector3(corner.x*0.3,box_y+height*0.19,corner.y*0.3),Vector3(0.08,0.08,0.08),String(stone[2]))
	s.box(root,Vector3(0,box_y+height*0.3,0),Vector3(0.12,0.14,0.12),String(stone[1]))
	if data.has("tie"):
		# A finial carries the line clear of a walker. The string follows the
		# lantern's actual lean, height and position on its blocked ground.
		var cap: float = box_y+height*0.3
		s.box(root,Vector3(0,cap+0.52,0),Vector3(0.072,1.06,0.072),"694635")
		for offset: float in [0.09,0.21,0.88,1.04]:
			s.box(root,Vector3(0,cap+offset,0),Vector3(0.14,0.064,0.14),"da9955")
		var eye: Vector3 = root.transform*Vector3(0,cap+0.98,0)
		ties[String(data["tie"])] = [eye.x*VoxelMapGeometry.UNIT,eye.z*VoxelMapGeometry.UNIT,eye.y]
	if tended or data.get("lit",true) and vary.randf()>=0.12:
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(0,box_y,0)
		lamp.light_color = Color("ffab58" if tended else "ffc884")
		lamp.omni_range = float(data.get("range",6.6 if tended else 4.5))
		lamp.omni_attenuation = 1.0 if tended else 1.3
		lamp.set_meta("day_energy",0.0)
		lamp.set_meta("night_energy",float(data.get("flame",1.5)))
		lamp.set_meta("flicker",0.08)
		root.add_child(lamp)

## 茶花: a bed of camellia bushes along the box, dark glossy leaves, flowers (`flower`) with pale
## hearts, a few petals fallen on the earth under them. `peony` (芍药, road1.c): lower, lighter
## leaves and big layered blooms, each its own colour from `flowers`.
func _camellia_bed(w: float, d: float) -> void:
	if data.has("bloom"):
		FloweringBush.build(s, root, Vector2(w, d), data)
		return
	if data.get("peony",false):
		_peony_bed(w,d)
		return
	var along_x: bool = w>=d
	var length: float = maxf(w,d)
	var depth: float = minf(w,d)
	var bloom: String = String(data.get("flower","c8342c"))
	s.box(root,Vector3(0,0.05,0),_along(along_x,length,0.1,depth),String(data.get("earth","4f3b2c")))
	var count: int = maxi(1,floori(length/0.55))
	for i: int in count:
		var t: float = -length/2+(i+0.5)*length/count
		var at: Vector3 = Vector3(t,0,0) if along_x else Vector3(0,0,t)
		var h: float = rng.randf_range(0.55,0.95)
		s.shard(root,at+Vector3(0,h*0.5,0),Vector3(0.6,h,0.55),_pick(["2c4a33","355a3b","3f6a42"]),i)
		s.shard(root,at+Vector3(rng.randf_range(-0.1,0.1),h*0.95,0),Vector3(0.42,h*0.3,0.4),_pick(["3a5f3f","467048"]),i+3)
		for flower: int in 3:
			var spot := Vector3(rng.randf_range(-0.26,0.26),h*rng.randf_range(0.5,1.05),rng.randf_range(-0.24,0.24))
			s.box(root,at+spot,Vector3(0.13,0.1,0.13),bloom)
			s.box(root,at+spot+Vector3(0,0.05,0),Vector3(0.05,0.03,0.05),"f2dc8e")
		s.box(root,at+Vector3(rng.randf_range(-0.3,0.3),0.11,rng.randf_range(-0.2,0.2)),Vector3(0.1,0.015,0.08),bloom)

func _peony_bed(w: float, d: float) -> void:
	var along_x: bool = w>=d
	var length: float = maxf(w,d)
	var depth: float = minf(w,d)
	var blooms: Array = data.get("flowers",["e8a0b4","f2c0cc","d8607a"])
	s.box(root,Vector3(0,0.06,0),_along(along_x,length,0.12,depth),String(data.get("earth","5a4030")))
	# A kerb of old bricks round the bed, a few sunk or gone.
	for side: float in [-1.0,1.0]:
		s.box(root,(Vector3(0,0.1,side*(depth/2-0.04)) if along_x else Vector3(side*(depth/2-0.04),0.1,0)),_along(along_x,length,0.12,0.08),"8a7a6a")
	var count: int = maxi(1,floori(length/0.45))
	for i: int in count:
		var t: float = -length/2+(i+0.5)*length/count
		var at: Vector3 = (Vector3(t,0,0) if along_x else Vector3(0,0,t))+(Vector3(0,0,rng.randf_range(-0.12,0.12)) if along_x else Vector3(rng.randf_range(-0.12,0.12),0,0))
		var h: float = rng.randf_range(0.42,0.66)
		s.shard(root,at+Vector3(0,h*0.45,0),Vector3(0.5,h*0.8,0.48),_pick(["4f7a3e","5d8a46","6a964e"]),i)
		for leaf: int in 3:
			var a: float = leaf*2.1+i
			s.tilted_box(root,at+Vector3(cos(a)*0.2,h*0.55,sin(a)*0.18),Vector3(0.22,0.04,0.12),_pick(["5d8a46","74a052"]),Vector3(0,-a,0.3))
		for flower: int in 2:
			var bloom: String = String(blooms[(i+flower)%blooms.size()])
			var spot := at+Vector3(rng.randf_range(-0.16,0.16),h+rng.randf_range(-0.02,0.08),rng.randf_range(-0.14,0.14))
			s.box(root,spot,Vector3(0.22,0.12,0.22),Color(bloom.get_slice(":",0)).darkened(0.08).to_html(false))
			s.box(root,spot+Vector3(0,0.07,0),Vector3(0.16,0.08,0.16),bloom)
			s.box(root,spot+Vector3(0,0.12,0),Vector3(0.07,0.04,0.07),"f2dc8e")
		if rng.randf()<0.4:
			s.box(root,at+Vector3(rng.randf_range(-0.2,0.2),0.13,rng.randf_range(-0.12,0.12)),Vector3(0.08,0.012,0.07),String(blooms[i%blooms.size()]))

## 药圃 (drug_field.c: 一块一块的, 哪边种当归, 哪边种枸杞, 绝不会混在一起): a raised bed of dark
## tilled earth in a kerb of boards, the herbs in straight rows, a wooden stake with its paper
## label at one end, a few weeds pulled and left on the path. `herb`: "umbel" (当归: feathery
## leaves under flat white flower heads, `flowers`), "berry" (枸杞: arching twigs hung with red
## berries), "leafy" (low broad leaves); `leaves` their greens.
func _herb_bed(w: float, d: float) -> void:
	var leaves: Array = data.get("leaves",["4e7a3a","5e8a44","6e9a4e"])
	var herb: String = String(data.get("herb","leafy"))
	s.box(root,Vector3(0,0.1,0),Vector3(w-0.1,0.2,d-0.1),String(data.get("earth","4a3628")))
	if herb=="cabbage":
		_cabbages(w,d,leaves)
		return
	if data.has("edging") or data.has("picker"):
		_raised_herbs(w, d, herb, leaves)
		return
	for z: float in [-1.0,1.0]:
		s.box(root,Vector3(0,0.12,z*(d/2-0.05)),Vector3(w,0.24,0.08),"7a5e40")
	for x: float in [-1.0,1.0]:
		s.box(root,Vector3(x*(w/2-0.05),0.12,0),Vector3(0.08,0.24,d),"6e5438")
	var rows: int = maxi(1,floori((d-0.3)/0.42))
	var cols: int = maxi(1,floori((w-0.3)/0.36))
	for row: int in rows:
		var z: float = -(rows-1)*0.21+row*0.42
		s.box(root,Vector3(0,0.205,z),Vector3(w-0.3,0.02,0.1),"3a2a20")
		for col: int in cols:
			var at := Vector3(-(cols-1)*0.18+col*0.36+rng.randf_range(-0.03,0.03),0.2,z)
			match herb:
				"umbel":
					var h: float = rng.randf_range(0.42,0.62)
					s.box(root,at+Vector3(0,h*0.4,0),Vector3(0.26,h*0.8,0.24),_pick(leaves))
					s.box(root,at+Vector3(0,h,0),Vector3(0.02,0.24,0.02),"6a8a4a")
					s.box(root,at+Vector3(0,h+0.13,0),Vector3(0.2,0.04,0.2),_pick(data.get("flowers",["f2eee2","e8e4d4"])))
				"berry":
					var h: float = rng.randf_range(0.5,0.75)
					s.shard(root,at+Vector3(0,h*0.5,0),Vector3(0.32,h,0.3),_pick(leaves),row*cols+col)
					for berry: int in 4:
						s.box(root,at+Vector3(rng.randf_range(-0.14,0.14),rng.randf_range(0.2,h),rng.randf_range(-0.13,0.13)+0.05),Vector3(0.05,0.07,0.05),_pick(["d8342a","e8482e","b82a24"]))
				_:
					s.shard(root,at+Vector3(0,0.12,0),Vector3(0.3,0.22,0.28),_pick(leaves),row*cols+col)
	s.box(root,Vector3(-w/2+0.2,0.5,d/2-0.05),Vector3(0.05,0.6,0.05),"8a6a45")
	s.box(root,Vector3(-w/2+0.2,0.68,d/2-0.02),Vector3(0.16,0.2,0.02),"e8dcc0")
	for weed: int in 2:
		s.tilted_box(root,Vector3(rng.randf_range(-w,w)*0.4,0.02,d/2+0.12),Vector3(0.2,0.03,0.05),"7a8a4a",Vector3(0,rng.randf()*TAU,0))

## Two ridges of pale cabbage hearts wrapped in darker outer leaves.
func _cabbages(w: float, d: float, leaves: Array) -> void:
	var vary := Shapes.spot_rng(root.position)
	var count: int = maxi(1,roundi(w/0.609))
	var pitch: float = minf(w/count,d*0.46)
	for side: int in [-1,1]:
		var z: float = d*0.22*side
		s.box(root,Vector3(0,0.224,z),Vector3(w-0.159,0.078,d*0.312),"795139")
		s.box(root,Vector3(0,0.129,side*(d/2-0.056)),Vector3(w-0.045,0.258,0.087),"8b6846")
		for seedling: int in count:
			var x: float = w*((seedling+0.5)/count-0.5)+vary.randf_range(-0.021,0.021)
			var head := Vector3(x,0.268,z+vary.randf_range(-0.051,0.051))
			var size: float = pitch*vary.randf_range(0.71,1.016)
			s.box(root,head,Vector3(0.688,0.032,0.691)*size,"4c3528")
			for i: int in 4:
				var radial := Vector3.RIGHT if i%2 else Vector3.BACK
				var out := radial*(1.0 if i<2 else -1.0)
				var leaf := head+size*(out*0.326+Vector3.UP*vary.randf_range(0.119,0.253))
				var tint: String = String(leaves[vary.randi_range(0,1)%leaves.size()])
				s.box(root,leaf,(Vector3(0.49,0.237,0.49)-radial*0.216)*size,tint)
				s.box(root,leaf+Vector3.UP*size*0.15,(Vector3(0.34,0.133,0.34)-radial*0.169)*size,String(leaves[2%leaves.size()]))
				s.box(root,leaf+out*size*0.142,(Vector3(0.063,0.289,0.063)-radial*0.015)*size,String(leaves.back()))
			s.box(root,head+Vector3.UP*0.253*size,Vector3(0.47,0.495,0.47)*size,String(leaves[leaves.size()-2] if leaves.size()>1 else leaves[0]))
			s.box(root,head+Vector3.UP*0.518*size,Vector3(0.35,0.146,0.321)*size,String(leaves.back()))

## A planted border with weathered boards. A worker and the basket share one
## unplanted end of the bed, leaving the paths between plots entirely clear.
func _raised_herbs(w: float, d: float, herb: String, leaves: Array) -> void:
	var rail := String(data.get("edging", "996741"))
	for side: int in [-1, 1]:
		var z := side * (d/2 - 0.06)
		s.box(root, Vector3(0, 0.145, z), Vector3(w - 0.12, 0.23, 0.1), rail)
		s.box(root, Vector3(side * (w/2 - 0.055), 0.14, 0), Vector3(0.1, 0.25, d - 0.04), "724229")
		for i: int in [-1, 0, 1]:
			var stake := Vector3(i * (w/2 - 0.18), 0, z)
			s.box(root, stake + Vector3.UP * 0.17, Vector3(0.12, 0.34, 0.12), "633a23")
			s.box(root, stake + Vector3.UP * 0.331, Vector3(0.11, 0.044, 0.11), "cb9058")
	var tending := data.has("picker") and w >= 2.6 and d >= 1.8
	var foot := Vector3(w/2 - 1.23, 0.14, -d/2 + 0.57)
	var rows := maxi(1, floori((d - 0.23) / 0.54))
	var cols := maxi(1, floori((w - 0.23) / 0.51))
	for row: int in rows:
		var z := ((row + 0.5) / rows - 0.5) * (d - 0.22)
		s.box(root, Vector3(0, 0.207, z), Vector3(w - 0.26, 0.045, 0.32), _pick(["563221", "694126"]))
		for col: int in cols:
			var x := ((col + 0.5) / cols - 0.5) * (w - 0.22)
			if tending and x > foot.x - 0.49 and z < foot.z + 0.55:
				continue
			var at := Vector3(x + rng.randf_range(-0.06, 0.06), 0.214, z + rng.randf_range(-0.09, 0.09))
			_medicinal_plant(at, herb, leaves)
	# A painted swatch and a few dark strokes on a sun-bleached stake.
	var tag := Vector3(-w/2 + 0.29, 0.86, d/2 - 0.12)
	s.box(root, tag + Vector3.DOWN * 0.33, Vector3(0.07, 0.78, 0.06), "734125")
	s.box(root, tag, Vector3(0.29, 0.39, 0.086), "dcad68")
	s.box(root, tag + Vector3.UP * 0.139, Vector3(0.3, 0.063, 0.097),
		"cf381e" if herb == "berry" else ("f4ead7" if herb == "umbel" else "618436"))
	for i: int in 3:
		s.box(root, tag + Vector3(0, 0.042 - i * 0.073, 0.045), Vector3(0.16 - 0.05 * (i % 2), 0.033, 0.02), "663c22")
	if tending:
		# Keep a crown under the pinching hand regardless of the spacing of the rows.
		_medicinal_plant(Vector3(foot.x, 0.214, foot.z + 0.73), herb, leaves)
		_herb_picker(foot)


func _medicinal_plant(at: Vector3, herb: String, leaves: Array) -> void:
	var h := rng.randf_range(0.18, 0.35)
	var fork := 1 if h > 0.27 else -1
	s.box(root, at + Vector3.UP * h * 0.43, Vector3(0.34, h, 0.36), _pick(leaves))
	for side: int in [-1, 1]:
		s.box(root, at + Vector3(0.18 * side, h * 0.77, 0.095 * side),
			Vector3(0.22, 0.1, 0.18), _pick(leaves))
	match herb:
		"umbel":
			var top := h + rng.randf_range(0.16, 0.51)
			s.box(root, at + Vector3.UP * top/2, Vector3(0.047, top, 0.051), "879043")
			var head := at + Vector3.UP * top
			# Small green buds among the open umbels. Some stalks fork.
			var spread := 0.55 + smoothstep(0.46, 0.76, top) * 0.68
			s.box(root, head, Vector3(0.26, 0.07, 0.22) * spread, "ccc976")
			var petals := _pick(data.get("flowers", ["fff5d8", "efe5b5"]))
			for side: int in [-1, 1]:
				var tip := Vector3(0.097 * side, 0.05, -0.057 * side * fork)
				s.box(root, head + tip * spread, Vector3(0.16, 0.079, 0.18) * spread, petals)
			s.box(root, head + Vector3.UP * (0.10 * spread), Vector3(0.145, 0.074, 0.15), "fff9ec" if spread > 0.75 else "d6de8a")
			if top > 0.68:
				s.box(root, head + Vector3(0.1 * fork, -0.18, 0), Vector3(0.22, 0.052, 0.065), "93a246")
				s.box(root, head + Vector3(0.20 * fork, -0.126, 0), Vector3(0.17, 0.081, 0.16), petals)
		"berry":
			var crown := at + Vector3.UP * (h + rng.randf_range(0.12, 0.36))
			s.box(root, at.lerp(crown, 0.5), Vector3(0.084, crown.y - at.y, 0.074), "845332")
			s.box(root, crown, Vector3(0.44, 0.16, 0.32), _pick(leaves))
			s.box(root, crown + Vector3(-fork * 0.11, 0.091, -0.059), Vector3(h, 0.12, 0.27), "96a735")
			for i: int in 3:
				var x := (0.066 + 0.10 * i if i < 2 else -0.158) * fork
				var fruit := crown + Vector3(x, rng.randf_range(-0.15, -0.04), 0.154 if i < 2 else -0.13)
				s.box(root, fruit, Vector3(0.092, 0.157, 0.092), _pick(["e53021", "ff5c24", "c42013"]))
		_:
			s.box(root, at + Vector3.UP * h, Vector3(h, 0.096, 0.42), "88ad36")
			s.box(root, at + Vector3(0.062 * fork, h + 0.064, 0.059), Vector3(0.39 - h * 0.36, 0.10, 0.17), "adbf49")


func _herb_picker(foot: Vector3) -> void:
	var worker := HerbPicker.new()
	worker.name = "HerbPicker"
	worker.air = ambience
	worker.position = foot
	worker.centre = root.transform * (foot + Vector3.UP)
	worker.delay = Shapes.spot_rng(root.position, 65).randf_range(0.1, 4.9)
	worker.configure(data["picker"])
	root.add_child(worker)
	var basket := Node3D.new()
	basket.name = "HerbBasket"
	basket.position = foot + HerbPicker.BASKET
	root.add_child(basket)
	for i: int in 6:
		var span := 0.43 + i * 0.034
		s.box(basket, Vector3.UP * (i * 0.055 + 0.03), Vector3(span, 0.056, span * 0.87),
			"cb8339" if i % 2 else "8c4e21")
	for side: int in [-1, 1]:
		s.box(basket, Vector3(0, 0.298, side * 0.25), Vector3(0.63, 0.074, 0.067), "f0bb63")
		s.box(basket, Vector3(0.292 * side, 0.33, 0), Vector3(0.056, 0.19, 0.21), "de9c52")
	for i: int in 6:
		s.box(basket, Vector3((i % 3 - 1) * 0.15, 0.35 + 0.035 * (i % 2), -0.09 if i < 3 else 0.09),
			Vector3(0.16, 0.093, 0.21), _pick(["68932d", "95b339", "466032"]))


class HerbPicker extends Town.Bystander:
	const BASKET := Vector3(0.66, 0.064, -0.046)
	var sprig := Node3D.new()

	func _prop() -> void:
		sprig.name = "FreshSprig"
		sprig.hide()
		add_child(sprig)
		_held(sprig, Vector3(0, 0.083, 0), Vector3(0.061, 0.34, 0.06), "97ab43")
		for side: int in [-1, 1]:
			_held(sprig, Vector3(side * 0.094, 0.14, side * 0.044), Vector3(0.173, 0.113, 0.15), "729621")
		_held(sprig, Vector3.UP * 0.239, Vector3(0.127, 0.127, 0.21), "ccdb55")

	func _work() -> void:
		# Pinch the tip, lift it for a look, then turn at the waist and let
		# it fall into the basket. The feet stay on the bare strip of earth.
		var t := fposmod(clock + 0.48 * sin(clock * 0.71), 6.7)
		var pick := smoothstep(0.0, 1.19, t) - smoothstep(1.58, 2.54, t)
		var lift := smoothstep(0.29, 1.17, t) - smoothstep(3.12, 4.04, t)
		var turn := smoothstep(2.92, 3.98, t) - smoothstep(4.72, 5.99, t)
		var dip := smoothstep(3.52, 4.23, t) - smoothstep(4.48, 5.33, t)
		var hip := Vector3.UP * _y(0.57)
		torso.rotation = Vector3(0.13 + 1.06 * pick + 0.73 * dip, -0.51 * pick + 1.05 * turn, 0.0)
		torso.position = hip - torso.basis * hip + Vector3.UP * _breath()
		arms[0].rotation = Vector3(-0.28 - 0.56 * pick, 0, -0.28 * pick + 0.36 * turn)
		arms[1].rotation = Vector3(-0.18 - 1.32 * lift - 0.99 * dip, 0, -0.49 * lift * (1.0 - pick))
		sprig.visible = t >= 1.34 and t < 4.63
		var grip := torso.transform * arms[1].transform * Vector3(0, -0.39 * _torso_k, 0.052)
		var drop := smoothstep(4.18, 4.63, t)
		sprig.position = grip.lerp(BASKET + Vector3.UP * 0.29, drop)
		sprig.rotation.z = -0.35 * lift - 1.51 * drop

## 怪石: one tall stone stood alone (forehall.c's 灰绿色的怪石), leaning and pinched in the
## middle, pocked with dark holes, moss in its hollows; `height` units.
func _strange_stone(w: float, d: float) -> void:
	if data.has("channel"):
		SoundingStone.build(s, root, Vector2(w, d), data)
		return
	var stone: Array = _colors("colors",["7a877d","8b978c","6a766d","9aa597"])
	var height: float = float(data.get("height",2.0))
	var size: float = minf(w,d)
	var lean: float = rng.randf_range(-0.18,0.18)
	s.shard(root,Vector3(0,0.08,0),Vector3(w*1.05,0.16,d*1.05),String(stone[2]),5)
	var courses: int = 6
	for i: int in courses:
		var t: float = float(i)/courses
		var girth: float = size*(0.72+0.32*sin(t*PI*1.4+0.4))
		var at := Vector3(sin(lean)*t*height+rng.randf_range(-0.06,0.06),0.16+(t+0.5/courses)*height,rng.randf_range(-0.05,0.05))
		s.shard(root,at,Vector3(girth*rng.randf_range(0.85,1.1),height/courses*1.25,girth*rng.randf_range(0.7,0.95)),_pick(stone),i*3+1,rng.randf()*TAU)
		if i%2==1:
			s.box(root,at+Vector3(girth*0.38,0,girth*0.25),Vector3(0.13,0.15,0.09),"3a423d")
		if rng.randf()<0.4:
			s.box(root,at+Vector3(-girth*0.3,height/courses*0.4,0),Vector3(0.16,0.04,0.14),_pick(["5d7a45","6c8a4c"]))

## A short tiled hood across an existing opening. The supports are the
## returns of the plaster wall, so the space below stays clear for the door.
func _lintel(w: float, height: float, wood: Array) -> void:
	var span := w + 1.32
	var face := String(data.get("frieze", "31585d"))
	s.box(root, Vector3(0, height, 0), Vector3(span, 0.23, 0.57), String(wood[0]))
	s.box(root, Vector3(0, height + 0.24, 0), Vector3(span, 0.26, 0.52), face)
	for side: float in [-1.0, 1.0]:
		var x := (w * 0.5 + 0.28) * side
		s.box(root, Vector3(x, height - 0.37, 0), Vector3(0.36, 0.82, 1.24), String(wood[1]))
		for i: int in 3:
			var reach := 0.65 + 0.28 * i
			s.box(root, Vector3(x, height - 0.57 + i * 0.2, 0), Vector3(reach, 0.16, reach + 0.61),
				face if i == 1 else String(wood[0]))
			s.box(root, Vector3(x, height - 0.47 + i * 0.2, 0), Vector3(reach * 0.82, 0.05, reach + 0.47), "ba8551")
		if data.get("lantern", false):
			s.box(root, Vector3(x, height - 0.38, 0.86), Vector3(0.052, 0.54, 0.052), "ad753d")
			s.lantern(root, Vector3(x, height - 1.04, 0.86), false, "ea5228:glow", 1.36)
	_hood_tiles(span + 0.64, -(span + 0.64) * 0.5, height, false)
	for i: int in 7:
		var x := (i - 3) * w / 7.0
		for side: float in [-1.0, 1.0]:
			s.tilted_box(root, Vector3(x, height + 0.232, 0.266 * side), Vector3(0.126, 0.126, 0.031), "d6ac6a", Vector3(0, 0, PI / 4))


## Paired half-frames meet at the centre of the door. Only turn up
## the free end of each run, keeping the ridge level at the joint.
func _hood_tiles(span: float, start: float, height: float, half: bool) -> void:
	var count := ceili(span / 0.29)
	var step := span / count
	var slate := String(data.get("frame", "30414c"))
	for i: int in count:
		var x := start + (i + 0.5) * step
		var edge := i if half else mini(i, count - 1 - i)
		var rise := 0.08 * maxi(0, 3 - edge)
		for row: int in range(-3, 4):
			var y := height + 0.43 + rise + (3 - absi(row)) * 0.11
			var p := Vector3(x, y, row * 0.314)
			s.box(root, p, Vector3(step, 0.152, 0.328), slate)
			s.box(root, p + Vector3(0, 0.086, 0), Vector3(step * 0.49, 0.1, 0.339), "455457")
			if absi(row) == 3:
				s.box(root, p - Vector3.UP * 0.09, Vector3(0.17, 0.12, 0.32), "65412b")
				s.box(root, p + Vector3(0, 0.01, signi(row) * 0.17), Vector3(0.12, 0.13, 0.045), "827360")
		s.box(root, Vector3(x, height + 0.962 + rise, 0), Vector3(step, 0.26, 0.23), "556268")


## The openwork sits above the folded leaves. Keep each carved beam
## with its own frame so the two cut away independently.
func _transom(w: float, half: float, height: float, wood: Array) -> void:
	var top := String(data["crest"])
	var band := String(data.get("frieze", "315958"))
	var gilt := "c09654"
	var post := w * 0.5 - 0.16
	var gap := height - 2.55
	var bars := maxi(3, roundi((w - 0.5) / 0.32))
	for i: int in bars:
		var x := ((i + 0.5) / bars - 0.5) * (w - 0.5) - 0.05
		s.box(root, Vector3(x, 2.55 + gap * 0.5, 0), Vector3(0.06, gap, 0.12), String(wood[1]))
		if i % 2 == 1:
			s.box(root, Vector3(x, height - 0.28, 0), Vector3(0.13, 0.12, 0.14), gilt)
	for x: float in [-post, post]:
		s.box(root, Vector3(x, height - 0.39, 0), Vector3(0.4, 0.14, 0.45), band)
		s.box(root, Vector3(x, height - 0.3, 0), Vector3(0.52, 0.05, 0.56), gilt)
		s.box(root, Vector3(x, height - 0.18, 0), Vector3(0.68, 0.18, 0.62), String(wood[1]))
		s.box(root, Vector3(x, height + 0.14, 0), Vector3(0.23, 0.25, 0.84), band)
		for face: float in [-1.0, 1.0]:
			s.box(root, Vector3(x, height + 0.14, face * 0.427), Vector3(0.1, 0.1, 0.032), gilt)
	var span := w + half + 0.34
	if top == "tiles":
		s.box(root, Vector3(half * 0.5 - 0.17, height + 0.28, 0), Vector3(span, 0.14, 0.6), band)
		_hood_tiles(span, -w * 0.5 - 0.34, height, true)
		return
	# A row of timber fretwork, or a short wing flanking a central plaque.
	var cut := minf(1.45, half) if top == "wing" else 0.0
	var width := span - cut
	var mid := (half - cut - 0.34) * 0.5
	var cells := maxi(3, roundi(width / 0.45))
	for i: int in cells:
		var x := mid + ((i + 0.5) / cells - 0.5) * width
		s.box(root, Vector3(x, height + 0.41, 0), Vector3(0.075, 0.34, 0.19), band)
		s.box(root, Vector3(x, height + 0.41, 0), Vector3(0.15, 0.09, 0.2), gilt)
	s.box(root, Vector3(mid, height + 0.61, 0), Vector3(width, 0.135, 0.35), String(wood[1]))
	s.box(root, Vector3(mid, height + 0.7, 0), Vector3(width, 0.05, 0.36), band)


## 檀木门: one side of a carved sandalwood gateway across a hall (entrance.c's 正门共分三进): its
## post at the opening's edge (local +x), the panelled leaf folded back along the box, the lintel
## reaching over half the opening (`opening` px), and over the middle a board (`plaque`:
## {"text"}, or {"scrawl": true}: 龙飞凤舞, too wild to read) on the side that carries it.
func _gate_frame(w: float, d: float) -> void:
	var wood: Array = _colors("colors",["7a4a32","8e5a3a","5e3826"])
	var height: float = float(data.get("height",3.0))
	if data.get("lintel", false):
		_lintel(w, height, wood)
		return
	var half: float = float(data.get("opening",160))/32.0/2.0
	if data.get("moon",false):
		preload("res://presentation/voxel/props/voxel_moon_arch.gd").build(s,root,half,height,data)
		return
	if data.has("crest"):
		_transom(w, half, height, wood)
	var post_x: float = w/2-0.16
	s.box(root,Vector3(post_x,0.1,0),Vector3(0.46,0.2,0.46),"a8a497")
	s.box(root,Vector3(post_x,height/2,0),Vector3(0.32,height,0.32),String(wood[0]))
	s.box(root,Vector3(-w/2+0.1,height/2,0),Vector3(0.2,height,0.24),String(wood[0]))
	var leaf: float = w-0.5
	var leaf_x: float = -0.05
	s.box(root,Vector3(leaf_x,0.55,0),Vector3(leaf,0.9,d*0.4),String(wood[1]))
	s.box(root,Vector3(leaf_x,1.7,0),Vector3(leaf,1.3,d*0.25),String(wood[2]))
	# In a paired gate the opposite leaf is rotated, exposing its reverse.
	var faces := [-1.0, 1.0] if data.has("crest") else [1.0]
	for face: float in faces:
		s.box(root,Vector3(leaf_x,0.55,face*d*0.21),Vector3(leaf-0.2,0.66,0.02),String(wood[2]))
		for bar: int in 5:
			s.box(root,Vector3(leaf_x,1.15+bar*0.27,face*d*0.14),Vector3(leaf-0.1,0.05,0.04),String(wood[1]))
		for bar: int in maxi(2,floori(leaf/0.3)):
			s.box(root,Vector3(-leaf/2+leaf_x+0.15+bar*0.3,1.7,face*d*0.14),Vector3(0.05,1.25,0.04),String(wood[1]))
	s.box(root,Vector3(leaf_x,2.45,0),Vector3(leaf,0.2,d*0.4),String(wood[1]))
	# The lintel over its half of the opening, cloud brackets under it at the post.
	var reach: float = w+half
	s.box(root,Vector3(-w/2+reach/2,height+0.12,0),Vector3(reach,0.26,0.34),String(wood[0]))
	s.box(root,Vector3(-w/2+reach/2,height-0.12,0),Vector3(reach,0.14,0.26),String(data.get("frieze","2f6a70")))
	for side: float in [-1.0,1.0]:
		s.tilted_box(root,Vector3(post_x+side*0.3,height-0.35,0),Vector3(0.12,0.5,0.2),String(wood[1]),Vector3(0,0,side*0.6))
	if data.has("plaque"):
		var plaque: Dictionary = data["plaque"]
		var at := Vector3(w/2+half,height+0.72,0.1)
		var width: float = minf(half*1.5,2.6)
		s.box(root,at,Vector3(width+0.16,0.86,0.08),String(plaque.get("frame","c9a24a")))
		s.box(root,at+Vector3(0,0,0.05),Vector3(width,0.7,0.04),String(plaque.get("board","2b2520")))
		if plaque.get("scrawl",false):
			# Brush strokes flung across the board, joined and looping: no character to be read.
			for stroke: int in 9:
				var x: float = -width*0.42+stroke*width*0.105
				s.tilted_box(root,at+Vector3(x,sin(stroke*2.1)*0.12,0.08),Vector3(0.06,0.42+0.12*sin(stroke*1.3),0.02),"e6c66e",Vector3(0,0,0.9*sin(stroke*1.7)))
				s.tilted_box(root,at+Vector3(x+0.05,0.16*cos(stroke*1.9),0.085),Vector3(0.2,0.05,0.02),"e6c66e",Vector3(0,0,0.6*cos(stroke*2.3)))
		else:
			var title := Label3D.new()
			title.text = VoxelLettering.words(plaque)
			title.position = at+Vector3(0,0,0.08)
			title.pixel_size = 0.008
			title.font_size = 56
			title.outline_size = 0
			title.modulate = Color("e6c66e")
			VoxelLettering.lay(title,Vector2(width-0.1,0.64))
			root.add_child(title)
	if data.get("lantern",false):
		s.lantern(root,Vector3(post_x+0.55,height-0.75,0.0),false,"d8452f:glow")

## 随墙门的门垛 (native:imperial/lanes_south: 两道红墙夹着一条长街): the stub of palace wall that stands
## out from the lane's wall on either side of a shut side gate — red plaster in close shades on
## a grey foot, white bloom crept up it, a coping of glazed tiles (`coping`) across its head,
## lower than the wall it leaves (`height`). Long across x. Between a pair is a recess a body
## stands aside in; cut down with the wall it stands against (VoxelMapGeometry.WALL_STUB_KINDS).
func _gate_cheek(w: float, d: float) -> void:
	var reds: Array = _colors("colors",["a8362a","b03c2e","9c3226","ac3a2c"])
	var height: float = float(data.get("height",3.4))
	var tile := Color(String(data.get("coping","b0862c")))
	var thick: float = d*0.86
	var cells: int = maxi(1,roundi(w/0.5))
	var step: float = w/cells
	for i: int in cells:
		var x: float = -w/2+(i+0.5)*step
		var tag: int = Shapes.place_seed(roundi(root.position.x*2)+i,0,roundi(root.position.z*2),11)
		s.box(root,Vector3(x,height/2,0),Vector3(step,height,thick),String(reds[tag%reds.size()]))
		s.box(root,Vector3(x,0.17,0),Vector3(step+0.01,0.34,thick+0.06),Color("8a8478").darkened(0.05*float(tag%3)).to_html(false))
		var bloom: float = 0.12+0.45*float(tag/7%100)/100.0
		s.box(root,Vector3(x,0.34+bloom/2,0),Vector3(step+0.005,bloom,thick+0.02),"c4b0a0")
		if tag/700%5 == 0:
			s.box(root,Vector3(x,1.1+float(tag/97%100)/100.0*(height-2.0),0),Vector3(step*0.8,0.34,thick+0.03),"8e8478")
	s.box(root,Vector3(0,height+0.03,0),Vector3(w+0.12,0.06,thick+0.22),"5a6a58")
	s.box(root,Vector3(0,height+0.12,0),Vector3(w+0.16,0.12,thick+0.34),tile.to_html(false)+":gloss")
	s.box(root,Vector3(0,height+0.24,0),Vector3(w+0.16,0.12,thick),tile.darkened(0.05).to_html(false)+":gloss")
	s.box(root,Vector3(0,height+0.36,0),Vector3(w+0.16,0.12,0.2),tile.darkened(0.12).to_html(false)+":gloss")

## 墙头铁钩上的宫灯 (native:imperial/lanes_south: 墙头的铁钩上挂着宫灯，一盏接一盏，灯纸让风吹破了几个洞): an
## iron hook let into the wall's head (`wall`: the side the wall is on; `height`, units), a
## palace lantern (`lamp`) hanging from it, a kerb stone at the wall's foot under it. `torn`:
## the paper in holes and the lamp out.
func _wall_lantern() -> void:
	var out: Vector3 = {"west":Vector3(1,0,0),"east":Vector3(-1,0,0),"north":Vector3(0,0,1),"south":Vector3(0,0,-1)}.get(String(data.get("wall","north")),Vector3(0,0,1))
	var side: Vector3 = Vector3(out.z,0,out.x)
	var height: float = float(data.get("height",4.3))
	var torn: bool = data.get("torn",false)
	var back: Vector3 = -out*0.25
	s.box(root,back+out*0.14+Vector3(0,0.13,0),Vector3(0.34,0.26,0.34),"8a8478")
	s.box(root,back+out*0.12+Vector3(0,0.3,0),Vector3(0.26,0.1,0.26),"7c766a")
	# The hook: a bar out from the wall, a stay under it, the curl at its end.
	var reach: float = 0.95
	s.box(root,back+out*reach/2+Vector3(0,height,0),Vector3(0.06,0.06,0.06)+Vector3(absf(out.x),0,absf(out.z))*(reach-0.06),"2e2a28")
	s.tilted_box(root,back+out*0.28+Vector3(0,height-0.26,0),Vector3(0.04,0.62,0.04),"2e2a28",Vector3(out.z*0.9,0,-out.x*0.9))
	s.box(root,back+out*reach+Vector3(0,height+0.08,0),Vector3(0.06,0.2,0.06),"2e2a28")
	var at: Vector3 = back+out*(reach-0.1)+Vector3(0,height-0.72,0)
	s.box(root,at+Vector3(0,0.5,0),Vector3(0.03,0.5,0.03),"594732")
	var paper: String = String(data.get("lamp","d8452f"))
	if torn:
		paper = Color(paper).lerp(Color("8a7a6a"),0.55).to_html(false)
	s.box(root,at,Vector3(0.4,0.5,0.4),paper if torn else paper+":glow")
	for y: float in [-0.28,0.28]:
		s.box(root,at+Vector3(0,y,0),Vector3(0.46,0.07,0.46),"2a2420")
	s.box(root,at+Vector3(0,0.36,0),Vector3(0.3,0.08,0.3),"b08a2e")
	for face: float in [-1.0,1.0]:
		s.box(root,at+out*0.205*face,Vector3(0.16,0.2,0.16)-Vector3(absf(out.x),0,absf(out.z))*0.15,"f2d27a" if not torn else "5a5048")
	if torn:
		# Holes blown through the paper, a strip of it hanging.
		s.box(root,at+side*0.205+Vector3(0,0.06,0),Vector3(0.14,0.2,0.14)-Vector3(absf(side.x),0,absf(side.z))*0.13,"2a2420")
		s.box(root,at+out*0.1-side*0.205+Vector3(0,-0.08,0),Vector3(0.12,0.16,0.12)-Vector3(absf(side.x),0,absf(side.z))*0.11,"2a2420")
		s.tilted_box(root,at+side*0.24+Vector3(0,-0.3,0),Vector3(0.03,0.26,0.1),paper,Vector3(0.3,0,0.2))
	s.box(root,at+Vector3(0,-0.42,0),Vector3(0.05,0.3,0.05),"c8382a" if not torn else "7a3a30")
	if not torn:
		var lamp := OmniLight3D.new()
		lamp.position = at
		lamp.light_color = Color("ff9a68")
		lamp.omni_range = 5.0
		lamp.set_meta("day_energy",0.4)
		lamp.set_meta("night_energy",2.0)
		lamp.set_meta("flicker",0.08)
		root.add_child(lamp)
	if data.get("tassels",false):
		# Split silk skirts on surviving paper, faded corner beads on torn lamps.
		for u: int in [-1,1]:
			for v: int in [-1,1]:
				var edge := at+Vector3(u*0.205,0,v*0.205)
				s.box(root,edge,Vector3(0.03,0.51,0.03),"543023")
				s.box(root,edge+Vector3.DOWN*0.35,Vector3(0.058,0.1,0.058),"cc9c50:gloss")
				if not torn:
					var length := 0.18+0.027*(u+v)
					s.box(root,edge+Vector3.DOWN*(0.4+length/2),Vector3(0.048,length,0.048),"af3925")
		for y: float in [-0.213,0.213]:
			s.box(root,at+Vector3.UP*y,Vector3(0.406,0.025,0.406),"da9638")
	if ambience!=null and not torn and data.get("moth",false):
		const Moth = preload("res://presentation/voxel/props/voxel_candle_moth.gd")
		var moth := Moth.new()
		root.add_child(moth)
		moth.position = at+out*0.34
		moth.build(s,ambience,"fbd58e")

## 藤萝架 (native:imperial/garden: 藤萝架下一条石子路): the head of a trellis over a path — two long
## beams (`wood`) on the layout's posts, rafters across them, laths along; the old vine's
## leaves (`leaves`) lie on it in drifts with the path showing between, its racemes (`bloom`,
## [] for none) hang under the beams and stir. Across x, along z; `height` its posts'.
func _wisteria_trellis(w: float, d: float) -> void:
	if data.get("braided",false):
		const Wisteria = preload("res://presentation/voxel/props/voxel_wisteria.gd")
		Wisteria.new().trellis(s,root,w,d,data,ambience)
		return
	var wood: Array = _colors("wood",["6a5a48","5c4e3e","786650"])
	var leaves: Array = _colors("leaves",["4a6a3a","5a7a44","3e5c34","6a8a4e"])
	var bloom: Array = _colors("bloom",["8a6ab0","a084c4","7458a0","b8a0d4"])
	var height: float = float(data.get("height",2.7))
	var vary := RandomNumberGenerator.new()
	vary.seed = Shapes.place_seed(roundi(root.position.x*2),0,roundi(root.position.z*2),23)
	for x: float in [-w/2+0.25,w/2-0.25]:
		s.box(root,Vector3(x,height+0.07,0),Vector3(0.16,0.14,d+0.5),String(wood[0]))
	var rafters: int = maxi(2,roundi(d/0.75))
	for i: int in rafters+1:
		var z: float = -d/2+i*d/rafters
		s.box(root,Vector3(0,height+0.2,z),Vector3(w+0.7,0.1,0.12),String(wood[(i%2)+1]))
	for x: float in [-w/4,0.0,w/4]:
		s.box(root,Vector3(x,height+0.28,0),Vector3(0.06,0.05,d+0.3),String(wood[1]))
	# The vine's own stems up two posts and along a beam.
	for corner: Vector3 in [Vector3(-w/2+0.25,0,-d/2+0.2),Vector3(w/2-0.25,0,d/2-0.4)]:
		var y: float = 0.0
		var bend: int = 0
		while y < height:
			s.box(root,corner+Vector3(0.14+0.05*sin(bend*1.9),y+0.2,0.1*cos(bend*1.3)),Vector3(0.1,0.42,0.1),"5a4a3a" if bend%2 else "4e4034")
			y += 0.4
			bend += 1
	# Leaves in drifts over the laths, thicker along the beams.
	var drifts: int = roundi(d*w*1.7)
	for i: int in drifts:
		var edge: bool = i%3 != 0
		var x: float = (vary.randf_range(0.55,1.05) if edge else vary.randf_range(0.0,0.5))*w/2*(1.0 if vary.randf()<0.5 else -1.0)
		var z: float = vary.randf_range(-0.5,0.5)*d
		var size := Vector3(vary.randf_range(0.35,0.8),vary.randf_range(0.1,0.2),vary.randf_range(0.35,0.8))
		s.box(root,Vector3(x,height+0.34+vary.randf_range(0.0,0.12),z),size,String(leaves[i%leaves.size()]))
	# Racemes under the beams and the rafters' ends.
	if not bloom.is_empty():
		for i: int in roundi(d*3.4):
			var hang := Node3D.new()
			var x: float = (w/2-0.25+vary.randf_range(-0.2,0.3))*(1.0 if i%2 else -1.0)
			if i%5 == 0:
				x = vary.randf_range(-0.3,0.3)*w
			hang.position = Vector3(x,height+0.02,vary.randf_range(-0.5,0.5)*d)
			root.add_child(hang)
			var length: int = vary.randi_range(2,4)
			for bead: int in length:
				var wide: float = 0.22-bead*0.04
				s.box(hang,Vector3(0,-0.1-bead*0.17,0),Vector3(wide,0.16,wide),String(bloom[(i+bead)%bloom.size()]))
			s.box(hang,Vector3(0.06,-0.02,0),Vector3(0.2,0.05,0.14),String(leaves[i%leaves.size()]))
			if ambience != null:
				ambience.sway(hang,i*1.7,0.07)

