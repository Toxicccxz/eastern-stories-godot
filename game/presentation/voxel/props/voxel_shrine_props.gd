extends RefCounted

## Shrines and temples: niches and their gods, offering tables, incense burners, candles,
## prayer cushions and the paper charms on the walls; a hall's gilt god on his altar, the
## masters' spirit tablets, a sword kept on its stand, the sacred books on their red-clothed
## table, an imperial altar's terrace. Faces +z unless rotated; sizes and colours from the
## data. What stands on the floor is a blocked box in the map layout.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const Burners = preload("res://presentation/voxel/props/voxel_burners.gd")
var s: Shapes
var root: Node3D
var ambience: VoxelAmbience
var data: Dictionary
## Successive pick points along a raised or moving landmark.
var pick_lines: Dictionary[StringName, Array] = {}

func draw(shapes: Shapes, parent: Node3D, look: Dictionary, w: float, d: float) -> bool:
	s = shapes
	root = parent
	data = look
	match String(look["kind"]):
		"shrine_niche": _niche(w,d)
		"earth_god":
			if data.get("carved",false):
				_carved_idol(w,d)
			else:
				_earth_god(Vector3.ZERO,1.0)
		"altar_table": _altar_table(w,d)
		"incense_burner": _incense_burner(w)
		"prayer_cushion": _cushion(w)
		"paper_charms": _charms(w)
		"candles": _candles(Vector3.ZERO,int(data.get("count",3)))
		"cobweb": _cobweb(w)
		"rubble": _rubble(w,d)
		"post": _post()
		"tiled_postern": preload("res://presentation/voxel/props/voxel_parapet.gd").postern(s, root, Vector2(w, d))
		"tiled_parapet": preload("res://presentation/voxel/props/voxel_parapet.gd").build(s, root, Vector2(w, d), data)
		"paper_burner": _paper_burner(w,d)
		"buddha": _buddha(w,d)
		"deity": _deity(w,d)
		"spirit_tablets": _spirit_tablets(w,d)
		"sword_stand": _sword_stand(w,d)
		"scripture_table": _scripture_table(w,d)
		"beast_statue": _beast_statue(w,d)
		"pagoda": _pagoda(w,d)
		"temple_bell": _temple_bell(w,d)
		"brick_shrine": _brick_shrine(w,d)
		"pill_furnace": _pill_furnace(w,d)
		"dragon_pillar": _dragon_pillar(w,d)
		"guan_gong": _guan_gong(w,d)
		"altar_terrace": _altar_terrace(w,d)
		"throne_dais": _throne_dais(w,d)
		"fire_altar": _fire_altar(w,d)
		_:
			return false
	return true


## 拜火祠's altar (native:fanfang/fire_hall, 番坊 B: 火坛是黑石砌的，齐胸高，坛顶的火不高不低地烧着，
## 看不见柴，也看不见油——人说它三百年没灭过): a chest-high altar of black stone (`stone`: its shades,
## smoke-glossed) on a wider plinth, a rim round the hollow top, and the fire in it — tongues that
## stir (the ambience's flames), its own light by day and night (`range`), smoke rising off it
## (the ambience's). `height` units to the rim; `fire`: the flames' two colours.
func _fire_altar(w: float, d: float) -> void:
	var stone: Array = data.get("stone",["262220","2e2a28","1e1a18","3a3634"])
	var height: float = float(data.get("height",1.3))
	var fire: Array = data.get("fire",["ffb858","ffd88a"])
	s.box(root,Vector3(0,0.08,0),Vector3(w,0.16,d),String(stone[1]))
	s.box(root,Vector3(0,0.24,0),Vector3(w*0.86,0.16,d*0.86),String(stone[3]))
	# The body in courses of black stone, the joints a shade darker.
	var courses: int = maxi(3,roundi((height-0.4)/0.22))
	for course: int in courses:
		var y: float = 0.32+(course+0.5)*(height-0.4)/courses
		var shrink: float = 0.02*(course%2)
		s.box(root,Vector3(0,y,0),Vector3(w*0.7-shrink,(height-0.4)/courses-0.015,d*0.7-shrink),String(stone[course%2]))
	s.box(root,Vector3(0,height-0.06,0),Vector3(w*0.8,0.12,d*0.8),String(stone[3]))
	# The rim round the hollow top, and the bed of white ash in it.
	for side: float in [-1.0,1.0]:
		s.box(root,Vector3(side*w*0.34,height+0.06,0),Vector3(w*0.12,0.12,d*0.8),String(stone[2]))
		s.box(root,Vector3(0,height+0.06,side*d*0.34),Vector3(w*0.8,0.12,d*0.12),String(stone[2]))
	s.box(root,Vector3(0,height+0.02,0),Vector3(w*0.56,0.04,d*0.56),"5e534c")
	var flames := Node3D.new()
	flames.position = Vector3(0,height+0.04,0)
	flames.set_meta("light_fixture",true)
	root.add_child(flames)
	for tongue: int in 7:
		var a: float = tongue*0.9
		var flame := Node3D.new()
		flame.position = Vector3(cos(a)*w*0.14,0,sin(a)*d*0.14)
		flames.add_child(flame)
		var tall := 0.53 + 0.17 * (tongue % 3)
		s.box(flame,Vector3(0,tall*0.31,0),Vector3(0.217,tall*0.62,0.217),String(fire[0])+":glow")
		s.box(flame,Vector3(-cos(a)*0.041,tall*0.69,0),Vector3(0.141,tall*0.27,0.141),String(fire[1])+":glow")
		s.box(flame,Vector3(-cos(a)*0.074,tall*0.91,0),Vector3(0.084,tall*0.21,0.084),String(fire[0])+":glow")
		if ambience != null:
			ambience.flame(flame)
	for coal: int in 5:
		var bed := Vector3((coal-2)*w*0.081,0.064,0.042*sin(coal*1.84))
		s.box(flames,bed,Vector3(w*0.08,0.135,d*(0.37-absf(coal-2)*0.074)),"782617:glow")
	var light := OmniLight3D.new()
	light.position = Vector3(0,height+1.46,0)
	light.light_color = Color("ff9a4a")
	light.omni_range = float(data.get("range",9.0))
	light.set_meta("day_energy",1.4)
	light.set_meta("night_energy",2.8)
	light.set_meta("flicker",0.14)
	root.add_child(light)
	if ambience != null:
		ambience.smoke(root,Vector3(0,height+0.6,0),"6a6460",6,0.3)

## 祭坛 (jitan.c: 栏杆是用汉白玉作成的，坛面由精细磨过的花岗岩铺成，中间有个台子; 台子的下面有个凸起，
## 上面长着细细的青苔): a terrace of fine granite `height` units high (`colors`: its stone), a rail
## of white stone round its edge (`rail`; none with "rail": "") broken by steps north and south,
## and in the middle a platform of white jade (`dais`: its colour; none with "dais": "") with a
## small mossed knob at its foot (`knob`). `banner`: a pole on the terrace with this cloth — a
## drill ground's reviewing stand in brick and red rails (点将台). Everything, the steps too, stays
## inside the box (the layout's blocked footprint); `steps`: false for a house's plain stoop.
func _altar_terrace(w: float, d: float) -> void:
	var stone: Array = data.get("colors",["c4c0b4","ccc8bc","b8b4a8"])
	var rail: String = String(data.get("rail","e8e6de"))
	var height: float = float(data.get("height",0.6))
	var steps: bool = data.get("steps",true)
	# With steps the terrace stands back from the north and south edges by their run.
	d = d-1.08 if steps else d
	s.box(root,Vector3(0,height/2,0),Vector3(w,height,d),String(stone[2]))
	# The top laid in polished slabs, their joints just showing.
	var cols: int = maxi(2,roundi(w/0.6))
	var rows: int = maxi(2,roundi(d/0.6))
	for i: int in cols:
		for j: int in rows:
			s.box(root,Vector3(-w/2+(i+0.5)*w/cols,height+0.01,-d/2+(j+0.5)*d/rows),Vector3(w/cols-0.03,0.02,d/rows-0.03),String(stone[(i+j)%2]))
	for side: float in [-1.0,1.0] if steps else []:
		# Steps down the middle of the north and south faces, each a third of the height lower.
		for step: int in 3:
			var tall: float = height*(step+1)/3.0
			s.box(root,Vector3(0,tall/2.0,side*(d/2+0.09+0.18*(2-step))),Vector3(1.0,tall,0.18),String(stone[step%2]))
	if not rail.is_empty():
		var posts: int = maxi(3,roundi(w/0.5))
		for face: float in [-1.0,1.0]:
			s.box(root,Vector3(-w/4-0.35,height+0.42,face*(d/2-0.08)),Vector3(w/2-0.7,0.08,0.1),rail)
			s.box(root,Vector3(w/4+0.35,height+0.42,face*(d/2-0.08)),Vector3(w/2-0.7,0.08,0.1),rail)
			s.box(root,Vector3(face*(w/2-0.08),height+0.42,0),Vector3(0.1,0.08,d-0.1),rail)
			for i: int in posts:
				var x: float = -w/2+0.08+i*(w-0.16)/(posts-1)
				if absf(x) < 0.6:
					continue
				s.box(root,Vector3(x,height+0.25,face*(d/2-0.08)),Vector3(0.12,0.5,0.12),rail)
				s.box(root,Vector3(x,height+0.53,face*(d/2-0.08)),Vector3(0.15,0.08,0.15),rail)
			for i: int in maxi(2,roundi(d/0.5)):
				var z: float = -d/2+0.08+i*(d-0.16)/(maxi(2,roundi(d/0.5))-1)
				s.box(root,Vector3(face*(w/2-0.08),height+0.25,z),Vector3(0.12,0.5,0.12),rail)
	var dais: String = String(data.get("dais","f0f0ea"))
	if not dais.is_empty():
		s.box(root,Vector3(0,height+0.18,0),Vector3(w*0.34,0.36,d*0.34),dais)
		s.box(root,Vector3(0,height+0.38,0),Vector3(w*0.3,0.04,d*0.3),Color(dais).darkened(0.04).to_html(false))
		# 凸起: the knob at the platform's foot, green with fine moss.
		s.box(root,Vector3(0,height+0.08,d*0.17+0.06),Vector3(0.14,0.1,0.1),String(data.get("knob","7a8a6a")))
		s.box(root,Vector3(0.03,height+0.14,d*0.17+0.08),Vector3(0.08,0.03,0.06),"5a7a4a")
	if data.has("banner"):
		var pole := Node3D.new()
		pole.position = Vector3(w/2-0.5,height,-d/2+0.5)
		root.add_child(pole)
		s.box(pole,Vector3(0,1.8,0),Vector3(0.1,3.6,0.1),"5a4030")
		s.box(pole,Vector3(0,3.66,0),Vector3(0.16,0.12,0.16),"c9a24a")
		s.box(pole,Vector3(0.5,3.0,0),Vector3(0.9,1.1,0.04),String(data["banner"]))
		if ambience != null:
			ambience.sway(pole,w,0.04)

## 关公 (lordhouse2.c: 神龛上三根拇指粗细的香慢慢燃着, 关公的手似乎指向前面的墙壁): a dark wooden shrine,
## its red cloth and small tiled eave, the god seated in it: red face, green robe, the long black
## beard, and one arm thrust straight out at the wall in front of him, the odd pose the text marks.
## Before him the burner with its three thick sticks, their smoke thin.
func _guan_gong(w: float, d: float) -> void:
	var wood: String = String(data.get("wood","4e3224"))
	var robe: String = String(data.get("robe","3a6a4a"))
	var face: String = String(data.get("face","b8342a"))
	var base: float = 0.95
	s.box(root,Vector3(0,base/2,0),Vector3(w,base,d),wood)
	s.box(root,Vector3(0,base+0.03,0),Vector3(w+0.08,0.06,d+0.08),"6a4630")
	s.box(root,Vector3(0,base+0.85,-d/2+0.06),Vector3(w,1.7,0.12),String(data.get("back","7a2a20")))
	for x: float in [-w/2+0.06,w/2-0.06]:
		s.box(root,Vector3(x,base+0.85,d*0.34),Vector3(0.12,1.7,0.12),wood)
	# Its little roof shelters only the back: from above the god stays in view.
	s.box(root,Vector3(0,base+1.76,-d*0.3),Vector3(w+0.32,0.12,d*0.46),wood)
	s.box(root,Vector3(0,base+1.62,-d*0.05),Vector3(w*0.84,0.16,0.03),String(data.get("cloth","a8342a")))
	s.box(root,Vector3(0,base+1.53,-d*0.04),Vector3(w*0.84,0.03,0.03),"c9a24a")
	var at := Vector3(0,base+0.06,-d*0.12)
	s.box(root,at+Vector3(0,0.3,0),Vector3(0.66,0.6,0.48),robe)
	s.box(root,at+Vector3(0,0.1,0.26),Vector3(0.6,0.2,0.2),"2e5a3e")
	s.box(root,at+Vector3(0,0.46,0.25),Vector3(0.26,0.2,0.02),"c9a24a")
	s.box(root,at+Vector3(0,0.77,0.02),Vector3(0.3,0.3,0.28),face)
	s.box(root,at+Vector3(0,0.96,0),Vector3(0.36,0.12,0.32),robe)
	s.box(root,at+Vector3(0,1.04,-0.03),Vector3(0.18,0.09,0.2),"c9a24a")
	for x: float in [-0.07,0.07]:
		s.box(root,at+Vector3(x,0.82,0.165),Vector3(0.05,0.03,0.01),"1a1816")
	s.box(root,at+Vector3(0,0.5,0.19),Vector3(0.16,0.44,0.05),"1a1816")
	s.box(root,at+Vector3(-0.38,0.34,0.12),Vector3(0.16,0.44,0.18),robe)
	s.box(root,at+Vector3(0.36,0.55,0.26),Vector3(0.16,0.16,0.56),robe)
	s.box(root,at+Vector3(0.36,0.58,0.58),Vector3(0.12,0.12,0.14),face)
	s.box(root,at+Vector3(0.36,0.59,0.7),Vector3(0.04,0.04,0.14),face)
	# Bracket ends, rolled tiles and the green robe's gold hem.
	for i: int in 3:
		s.box(root, Vector3(0,base+1.765+0.099*i,-d*(0.17+i*0.114)),Vector3(w+0.47-i*0.078,0.114,d*0.17),"414944")
	var ribs := ceili(w / 0.213)
	for i: int in ribs:
		var x := w * 1.1 * ((i+0.5) / ribs - 0.5)
		s.tilted_box(root,Vector3(x,base+1.932,-d*0.296),Vector3(0.074,0.083,d*0.47),"64706a",Vector3(0.435,0,0))
	for side: int in [-1,1]:
		var post := Vector3(side*(w/2-0.06),base,d*0.34)
		for k: int in 3:
			s.box(root,post+Vector3(0,1.358+k*0.121,0), Vector3(0.22+k*0.148,0.113,0.185),["9c5326","692b20","b78a45"][k])
		s.box(root,post+Vector3.UP*0.223,Vector3(0.194,0.39,0.184),"835630")
		s.box(root,post+Vector3.UP*0.425,Vector3(0.205,0.057,0.204),"c19754")
		s.tilted_box(root,at+Vector3(side*0.084,0.54,0.269),Vector3(0.188,0.034,0.036),"d7ab56",Vector3(0,0,0.51*side))
		s.box(root,at+Vector3(side*0.143,0.559,0.311),Vector3(0.062,0.374,0.087),"201812")
		s.box(root,at+Vector3(side*0.082,0.862,0.166),Vector3(0.114,0.027,0.03),"261615")
		s.box(root,at+Vector3(side*0.175,0.82,0.017),Vector3(0.06,0.193,0.145),face)
		s.box(root,at+Vector3(side*0.176,0.956,0.099),Vector3(0.054,0.078,0.115),"d7a44b")
		for k: int in 3:
			s.box(root,at+Vector3(side*(0.386+k*0.071),0.565-k*0.049,0.055),Vector3(0.104,0.133,0.348),["ad8032","dda954","865e27"][k])
	for k: int in 3:
		s.box(root, at+Vector3(0,0.604-k*0.119,0.327+k*0.036),Vector3(0.161-0.036*k,0.16,0.061),"1e1917")
	s.box(root,at+Vector3(0.36,0.55,0.463),Vector3(0.19,0.18,0.059),"ce9c45")
	var burner := Vector3(0,base+0.06,d*0.36)
	s.box(root,burner+Vector3(0,0.08,0),Vector3(0.34,0.16,0.26),"7a6a4a")
	s.box(root,burner+Vector3(0,0.17,0),Vector3(0.38,0.03,0.3),"9a8a5a")
	for x: float in [-0.08,0.0,0.08]:
		s.box(root,burner+Vector3(x,0.34,0),Vector3(0.03,0.32,0.03),"8a4a2a")
		s.box(root,burner+Vector3(x,0.51,0),Vector3(0.035,0.03,0.035),"ff9a4a:glow")
	if ambience != null:
		ambience.smoke(root,burner+Vector3(0,0.55,0),"d8d2c4",4,0.09)

## 龙柱顶天 (camp8.c): a red pillar from floor to roof, a gilt dragon coiling up it, its head out
## near the top over the pearl (`height`, `column`, `gilt`).
func _dragon_pillar(w: float, d: float) -> void:
	var height: float = float(data.get("height",3.2))
	var column: String = String(data.get("column","8a2a24"))
	var gilt: String = String(data.get("gilt","c9a24a"))
	var r: float = minf(w,d)*0.5
	s.box(root,Vector3(0,0.1,0),Vector3(r*2,0.2,r*2),"6a5a4a")
	s.box(root,Vector3(0,height/2,0),Vector3(r*1.1,height,r*1.1),column)
	s.box(root,Vector3(0,height-0.1,0),Vector3(r*1.5,0.2,r*1.5),gilt)
	# On worn lacquer, broad scales dovetail round the post. The gilding
	# survives best under the capital and inside the joints of its brackets.
	var turns: int = 72 if data.has("peeled") else 18
	for i: int in turns:
		var a: float = i*TAU*2.4/turns
		var y: float = 0.4+(height-1.0)*float(i)/turns
		s.box(root,Vector3(cos(a)*r*0.65,y,sin(a)*r*0.65),Vector3(0.14,0.16,0.14),gilt if i%3 else "e8d890")
	# `peeled` (native:imperial/throne_hall: 漆掉了的地方露出底下的红): the lacquer gone in patches,
	# what is under it showing, never the same on two pillars.
	if data.has("peeled"):
		for i: int in 3:
			var span := r*(1.92-i*0.23)
			s.box(root,Vector3(0,0.22+i*0.075,0),Vector3(span,0.074,span),["8c7551","a68c5a","713529"][i])
			var reach := 1.25+i*0.45
			var at := Vector3.UP*(height-0.59+i*0.16)
			s.box(root,at,Vector3(r*reach,0.15,r*1.18),"316063" if i==1 else "943523")
			s.box(root,at+Vector3.UP*0.076,Vector3(r*1.19,0.07,r*reach),gilt)
		s.box(root,Vector3(0,height-0.085,0),Vector3(r*2.12,0.09,r*2.12),"304149")
		var vary: RandomNumberGenerator = Shapes.spot_rng(root.position,13)
		for patch: int in vary.randi_range(4,7):
			var a: float = floorf(vary.randf()*4.0)*PI/2
			var tall: float = vary.randf_range(0.2,0.7)
			var across: float = vary.randf_range(-0.3,0.3)*r
			s.box(root,Vector3(cos(a)*r*0.556-sin(a)*across,vary.randf_range(0.4,height-0.6),sin(a)*r*0.556+cos(a)*across),Vector3(0.02 if is_zero_approx(sin(a)) else vary.randf_range(0.1,0.3),tall,vary.randf_range(0.1,0.3) if is_zero_approx(sin(a)) else 0.02),String(data["peeled"]))
	var last: float = TAU*2.4
	var head := Vector3(cos(last)*r*0.75,height-0.5,sin(last)*r*0.75)
	s.box(root,head,Vector3(0.24,0.2,0.3),gilt)
	s.box(root,head+Vector3(0,0.14,0),Vector3(0.06,0.14,0.06),gilt)
	s.box(root,head+Vector3(0,0.0,0.3),Vector3(0.12,0.12,0.12),"e8e0c0:glow")

## 龙椅 (native:imperial/throne_hall: 殿的尽头是一座七层的台子，台上一把龙椅，椅背后一面雕龙的屏风。
## 龙椅很大，坐上去的人显得很小): the throne's dais against the north wall, facing +z — `steps`
## steps of dark lacquer (`wood`) edged in gilt (`gilt`), a strip of carpet (`carpet`) down their
## middle, the great chair on top with its dragon arms and high back, and behind it a screen of
## three leaves with a gilt dragon up each.
func _throne_dais(w: float, d: float) -> void:
	var wood: Array = data.get("wood",["6a2420","7a2a22","521c1a"])
	var gilt: String = String(data.get("gilt","c9a24a"))
	var carpet: String = String(data.get("carpet","9a2a24"))
	var steps: int = int(data.get("steps",7))
	var tread: float = minf(0.16,minf(w*0.2,d*0.4)/steps)
	for step: int in steps:
		var sw: float = w-step*tread*2.0
		var sd: float = d-step*tread
		var at := Vector3(0,0.06+step*0.12,-step*tread/2.0)
		s.box(root,at,Vector3(sw,0.12,sd),String(wood[step%2]))
		s.box(root,at+Vector3(0,0.05,sd/2-0.02),Vector3(sw,0.025,0.05),gilt)
		s.box(root,at+Vector3(0,0.061,sd/2-tread/2),Vector3(w*0.26,0.006,tread+0.02),carpet)
		if data.has("screen"):
			for side: int in [-1,1]:
				s.box(root,at+Vector3(side*w*0.112,0.068,sd/2-tread/2),Vector3(0.042,0.012,tread),gilt)
	var top: float = steps*0.12
	var deck: float = d-steps*tread
	var back: float = -d/2+0.12
	s.box(root,Vector3(0,top+0.004,-steps*tread/2.0),Vector3(w*0.26,0.008,deck-0.1),carpet)
	# The screen: three leaves, the middle one taller, a dragon climbing each.
	for leaf: int in 3:
		var x: float = (leaf-1)*w*0.27
		var tall: float = 2.9 if leaf == 1 else 2.4
		var z: float = back+(0.0 if leaf == 1 else 0.08)
		s.box(root,Vector3(x,top+tall/2,z),Vector3(w*0.26,tall,0.1),"7a5c28")
		s.box(root,Vector3(x,top+tall+0.06,z),Vector3(w*0.28,0.12,0.16),gilt)
		s.box(root,Vector3(x,top+0.1,z+0.02),Vector3(w*0.27,0.2,0.12),String(wood[2]))
		for edge: float in [-1.0,1.0]:
			s.box(root,Vector3(x+edge*w*0.125,top+tall/2,z+0.02),Vector3(0.06,tall,0.1),String(wood[1]))
		if data.has("screen"):
			_carved_leaf(Vector3(x,top,z),w*0.23,tall,leaf,gilt,String(data["screen"]))
		else:
			for coil: int in 9:
				s.box(root,Vector3(x+sin(coil*1.3+leaf)*w*0.07,top+0.4+coil*(tall-0.7)/9.0,z+0.07),Vector3(0.2,0.12,0.03),gilt if coil%3 else "e8d890")
	# The chair: too big for whoever sits in it.
	var seat := Vector3(0,top,back+0.75)
	s.box(root,seat+Vector3(0,0.3,0),Vector3(1.3,0.6,0.9),String(wood[1]))
	s.box(root,seat+Vector3(0,0.62,0.02),Vector3(1.1,0.08,0.78),String(data.get("cushion","d8a830")))
	s.box(root,seat+Vector3(0,1.15,-0.4),Vector3(1.3,1.5,0.12),String(wood[1]))
	s.box(root,seat+Vector3(0,1.2,-0.33),Vector3(0.9,1.1,0.03),gilt)
	s.box(root,seat+Vector3(0,1.96,-0.4),Vector3(1.5,0.14,0.16),gilt)
	for side: float in [-1.0,1.0]:
		s.box(root,seat+Vector3(side*0.66,0.78,0),Vector3(0.14,0.4,0.9),String(wood[1]))
		s.box(root,seat+Vector3(side*0.66,1.02,0.38),Vector3(0.2,0.18,0.24),gilt)
		s.box(root,seat+Vector3(side*0.66,1.08,0.52),Vector3(0.1,0.08,0.1),"e8d890")
		s.box(root,seat+Vector3(side*0.75,2.1,-0.4),Vector3(0.16,0.2,0.18),gilt)
	s.box(root,seat+Vector3(0,0.12,0.62),Vector3(0.8,0.24,0.36),String(wood[0]))
	if data.has("screen"):
		# A second, thick bolster, and a matching low footrest.
		s.box(root,seat+Vector3(0,0.715,0.048),Vector3(1.07,0.11,0.73),String(data.get("cushion","d8a830")))
		s.box(root,seat+Vector3(0,0.25,0.62),Vector3(0.83,0.033,0.38),gilt)
		for side: int in [-1,1]:
			s.box(root,seat+Vector3(side*0.662,0.981,-0.04),Vector3(0.175,0.087,0.76),gilt)
			s.box(root,seat+Vector3(side*0.458,1.281,-0.3),Vector3(0.052,1.16,0.074),"f4ce73")
			# Tall bronze lamps, behind the front edge of the top step.
			var foot := Vector3(side*(w*0.5-steps*tread-0.26),top,d*0.5-steps*tread-0.28)
			s.box(root,foot+Vector3.UP*0.078,Vector3(0.445,0.155,0.445),"66442c")
			s.box(root,foot+Vector3.UP*0.844,Vector3(0.113,1.38,0.113),"98733f")
			for tier: int in 3:
				s.box(root,foot+Vector3.UP*(0.23+0.59*tier),Vector3(0.19,0.1,0.19),gilt)
			s.box(root,foot+Vector3.UP*1.56,Vector3(0.43,0.075,0.43),"dfad57")
			s.box(root,foot+Vector3.UP*1.736,Vector3(0.209,0.294,0.209),"c44b2a")
			s.box(root,foot+Vector3.UP*1.982,Vector3(0.085,0.217,0.085),"ffb754:glow")

## Relief on the three folding screen leaves. Mirror the outer two so the
## heads turn inwards and raise the pearl and horns above the throne.
func _carved_leaf(foot: Vector3, w: float, h: float, leaf: int, gilt: String, lacquer: String) -> void:
	s.box(root,foot+Vector3(0,h*0.5,0.066),Vector3(w,h-0.34,0.046),lacquer)
	for side: int in [-1,1]:
		s.box(root,foot+Vector3(side*w*0.48,h*0.5,0.102),Vector3(0.034,h-0.26,0.042),gilt)
	for tier: int in 4:
		s.box(root,foot+Vector3(0,h+0.146+tier*0.088,0),Vector3(w*(0.84-tier*0.23),0.091,0.16),gilt if tier%2 else lacquer)
	var chart := [
		"..+.#.....+..","...#..#...#..",".+..####+....","..##+##.###..",
		"...##.##++++.","..##..#...#..",".+#.....+....","..##.....#.+.",
		"...##..###...","....##.#.....",".+..+###...+.",
		".###..####+..","...#....###..",".......+##...",
		"....####.....","...##.....+#.",".+..###+.##..",".......##...."]
	var mirror := -1.0 if leaf==2 else 1.0
	var unit := Vector2(w/13.0,(h-0.42)/chart.size())
	for y: int in chart.size():
		var line: String = chart[y]
		for x: int in line.length():
			if line[x]==".":
				continue
			var raised := line[x]=="+"
			var at := foot+Vector3((x-6)*mirror*unit.x,h-0.21-(y+0.5)*unit.y,0.115)
			s.box(root,at,Vector3(unit.x,unit.y,0.083 if raised else 0.059),"ffe292" if raised else gilt)

## A sacred beast in gilt and glaze on its plinth beside a god (uproom.c: 雨神「天龙」、火神
## 「凤凰」): `beast` "dragon" (coiled, rearing, whiskered), "phoenix" (wings raised, a long
## tail sweeping down) or "crane"; `colors` [body, highlight, gilt], `base` the plinth.
func _beast_statue(w: float, d: float) -> void:
	var tones: Array = data.get("colors",["3a6a8a","4a7a9a","c9a24a"])
	var body: String = String(tones[0])
	var light: String = String(tones[1])
	var gilt: String = String(tones[2])
	var base: String = String(data.get("base","8a7a6a"))
	s.box(root,Vector3(0,0.3,0),Vector3(minf(w,1.2),0.6,minf(d,1.2)),base)
	s.box(root,Vector3(0,0.63,0),Vector3(minf(w,1.2)+0.08,0.06,minf(d,1.2)+0.08),gilt)
	var y: float = 0.66
	match String(data.get("beast","dragon")):
		"phoenix":
			s.box(root,Vector3(0,y+0.45,0),Vector3(0.3,0.5,0.34),body)
			s.box(root,Vector3(0,y+0.85,0.1),Vector3(0.12,0.4,0.12),body)
			s.box(root,Vector3(0,y+1.08,0.16),Vector3(0.16,0.14,0.18),light)
			s.box(root,Vector3(0,y+1.1,0.28),Vector3(0.05,0.05,0.1),gilt)
			for i: int in 3:
				s.box(root,Vector3(0,y+1.18+i*0.06,0.08-i*0.07),Vector3(0.03,0.1,0.03),gilt)
			for side: float in [-1.0,1.0]:
				for f: int in 4:
					s.tilted_box(root,Vector3(side*(0.22+f*0.1),y+0.7+f*0.12,-0.02),Vector3(0.1,0.45-f*0.06,0.06),light if f%2 else body,Vector3(0,0,-side*(0.35+f*0.15)))
			for t: int in 5:
				s.tilted_box(root,Vector3((t-2)*0.07,y+0.25-t*0.02,-0.32-t*0.04),Vector3(0.06,0.04,0.6),[body,light,gilt][t%3],Vector3(0.5,0,0))
			for side: float in [-0.08,0.08]:
				s.box(root,Vector3(side,y+0.1,0.04),Vector3(0.04,0.2,0.04),gilt)
		"tiger", "leopard":
			# altar.c: 虎豹熊鹰四位将军 — a big cat standing on the plinth, stripes or spots on it.
			s.box(root,Vector3(0,y+0.5,0),Vector3(0.44,0.4,0.9),body)
			for leg: float in [-0.14,0.14]:
				for z: float in [-0.3,0.3]:
					s.box(root,Vector3(leg,y+0.18,z),Vector3(0.12,0.36,0.14),body)
			s.box(root,Vector3(0,y+0.78,0.46),Vector3(0.36,0.34,0.36),body)
			s.box(root,Vector3(0,y+0.68,0.68),Vector3(0.24,0.16,0.14),light)
			for ear: float in [-0.12,0.12]:
				s.box(root,Vector3(ear,y+0.98,0.4),Vector3(0.08,0.08,0.06),light)
			s.tilted_box(root,Vector3(0,y+0.6,-0.6),Vector3(0.08,0.08,0.5),body,Vector3(0.4,0,0))
			for i: int in 7:
				var z: float = -0.36+i*0.12
				if String(data.get("beast","")) == "tiger":
					s.box(root,Vector3(0,y+0.5,z),Vector3(0.46,0.42,0.04),gilt if i%2 else "2a2622")
				else:
					s.box(root,Vector3(0.12*(1 if i%2 else -1),y+0.6+0.1*(i%3),z),Vector3(0.07,0.07,0.07),"2a2622")
		"bear":
			# A bear sitting up on its haunches, dark, a pale muzzle.
			s.box(root,Vector3(0,y+0.5,0),Vector3(0.62,0.9,0.5),body)
			s.box(root,Vector3(0,y+0.2,0.2),Vector3(0.7,0.36,0.5),body)
			s.box(root,Vector3(0,y+1.1,0.08),Vector3(0.42,0.38,0.4),body)
			s.box(root,Vector3(0,y+1.0,0.3),Vector3(0.2,0.16,0.14),light)
			for ear: float in [-0.16,0.16]:
				s.box(root,Vector3(ear,y+1.3,0.02),Vector3(0.1,0.1,0.08),light)
			for arm: float in [-0.34,0.34]:
				s.tilted_box(root,Vector3(arm,y+0.6,0.22),Vector3(0.14,0.5,0.14),body,Vector3(-0.5,0,0))
			s.box(root,Vector3(0,y+0.66,0.26),Vector3(0.3,0.3,0.04),gilt)
		"eagle":
			# An eagle perched, wings half spread, hooked beak gilt.
			s.box(root,Vector3(0,y+0.2,0),Vector3(0.3,0.4,0.26),light)
			s.box(root,Vector3(0,y+0.62,0.02),Vector3(0.3,0.5,0.34),body)
			s.box(root,Vector3(0,y+0.98,0.1),Vector3(0.2,0.22,0.22),light)
			s.box(root,Vector3(0,y+0.96,0.24),Vector3(0.08,0.08,0.1),gilt)
			for side: float in [-1.0,1.0]:
				for f: int in 3:
					s.tilted_box(root,Vector3(side*(0.24+f*0.16),y+0.7+f*0.1,-0.04),Vector3(0.14,0.5-f*0.08,0.06),body if f%2 else light,Vector3(0,0,-side*(0.6+f*0.2)))
			s.tilted_box(root,Vector3(0,y+0.3,-0.26),Vector3(0.22,0.06,0.4),body,Vector3(0.5,0,0))
		"crane":
			s.box(root,Vector3(0,y+0.62,0),Vector3(0.22,0.24,0.42),body)
			s.box(root,Vector3(0,y+0.95,0.2),Vector3(0.06,0.5,0.06),body)
			s.box(root,Vector3(0,y+1.2,0.25),Vector3(0.08,0.08,0.14),light)
			s.box(root,Vector3(0,y+1.26,0.24),Vector3(0.05,0.03,0.05),"c8382a")
			for side: float in [-0.06,0.06]:
				s.box(root,Vector3(side,y+0.25,0),Vector3(0.03,0.5,0.03),"2a2a2a")
		_:
			# A dragon rearing in a coil: scaled loops rising round the plinth, its head up.
			for i: int in 12:
				var a: float = i*TAU*1.6/12
				var at := Vector3(cos(a)*0.28,y+0.1+i*0.08,sin(a)*0.22)
				s.box(root,at,Vector3(0.2,0.18,0.2),body if i%2 else light)
				if i%3==0:
					s.box(root,at+Vector3(0,0.12,0),Vector3(0.06,0.1,0.06),gilt)
			var head := Vector3(0.08,y+1.1,0.12)
			s.box(root,head,Vector3(0.26,0.22,0.36),body)
			s.box(root,head+Vector3(0,-0.06,0.2),Vector3(0.2,0.08,0.14),light)
			for side: float in [-1.0,1.0]:
				s.tilted_box(root,head+Vector3(side*0.1,0.16,-0.08),Vector3(0.04,0.22,0.04),gilt,Vector3(-0.5,0,side*0.3))
				s.tilted_box(root,head+Vector3(side*0.14,-0.08,0.26),Vector3(0.02,0.02,0.3),gilt,Vector3(0.3,side*0.4,0))
			s.box(root,Vector3(0.3,y+0.2,0.3),Vector3(0.12,0.12,0.12),"e8e4d8")

## 小庙 (tree_tomb.c: 一间砖砌的小庙, 庙里供奉的当然就是「树王公」, 神像左手残缺不全, 木刻的神像竟然
## 有一条条白蚁的痕迹): a little brick temple on a step, a tiled gable roof, the front open on
## the wooden 树王公 (brown, one hand missing, termite trails on him), cups and incense before him.
func _brick_shrine(w: float, d: float) -> void:
	var bricks: Array = data.get("bricks",["8a6a5a","9a7a66","7a5e4e","a08470"])
	var height: float = float(data.get("height",1.9))
	s.box(root,Vector3(0,0.08,0),Vector3(w+0.2,0.16,d+0.2),"8a8a7e")
	for course: int in ceili((height-0.16)/0.2):
		var y: float = 0.26+course*0.2
		for side: int in 3:
			var at: Vector3 = [Vector3(-w/2+0.08,y,0),Vector3(w/2-0.08,y,0),Vector3(0,y,-d/2+0.08)][side]
			var size: Vector3 = Vector3(0.16,0.19,d) if side<2 else Vector3(w,0.19,0.16)
			s.box(root,at+Vector3(0.0,0,0.02*(course%2)),size,String(bricks[(course+side)%bricks.size()]))
	s.box(root,Vector3(0,height+0.04,0),Vector3(w+0.3,0.08,d+0.3),"5a4a3e")
	var tint := Color(String(data.get("roof","4a4e50")))
	for row: int in 3:
		for side: float in [-1.0,1.0]:
			s.tilted_box(root,Vector3(0,height+0.16+row*0.14,side*(d*0.3-row*0.1)),Vector3(w+0.36,0.08,d*0.36),tint.lightened(row*0.05).to_html(false),Vector3(side*0.4,0,0))
	s.box(root,Vector3(0,height+0.62,0),Vector3(w+0.5,0.1,0.14),tint.darkened(0.15).to_html(false))
	s.box(root,Vector3(0,height*0.55,-d*0.1),Vector3(w-0.36,height-0.3,d-0.3),"120f0d")
	# 树王公: a wood-cut figure seated on a block, the left hand gone, pale termite trails.
	var wood: String = String(data.get("wood","6a4a34"))
	s.box(root,Vector3(0,0.46,-d*0.14),Vector3(0.36,0.36,0.3),wood)
	s.box(root,Vector3(0,0.86,-d*0.16),Vector3(0.3,0.44,0.26),wood)
	s.box(root,Vector3(0,1.2,-d*0.16),Vector3(0.22,0.24,0.22),"8a6a4a")
	s.box(root,Vector3(0.18,0.78,-d*0.08),Vector3(0.08,0.3,0.08),wood)
	for trail: int in 3:
		s.box(root,Vector3(-0.1+trail*0.1,0.74+trail*0.12,-d*0.16+0.14),Vector3(0.02,0.16,0.01),"d8d0b8")
	s.box(root,Vector3(0,0.3,d*0.22),Vector3(w-0.5,0.08,0.3),"5a4a3e")
	for cup: int in 3:
		s.box(root,Vector3(-0.2+cup*0.2,0.38,d*0.22),Vector3(0.08,0.07,0.08),"8a7a5a")
	s.box(root,Vector3(0,0.42,d*0.38),Vector3(0.12,0.16,0.12),"5a4a3a")
	for stick: int in 3:
		s.box(root,Vector3(-0.03+stick*0.03,0.62,d*0.38),Vector3(0.012,0.3,0.012),"b8352a:glow" if stick==1 else "a08060")
	if ambience != null:
		ambience.smoke(root,Vector3(0,0.8,d*0.38),"a8a098",3,0.12)

## 丹炉 (stove.c: 雷霆不断击向一粒粒仙丹, 仙丹慢慢由黑转为红色, 炉门好象开着): the immortal's
## furnace — a bronze tripod with a round belly, a domed lid with a knob, the door open on +z and
## the pills reddening inside, flames licking round them, smoke out of the lid.
func _pill_furnace(w: float, d: float) -> void:
	if data.get("cast","") == "iron":
		preload("res://presentation/voxel/props/voxel_iron_furnace.gd").build(s, root, ambience, data, minf(w, d))
		return
	if data.get("cast","") == "bronze":
		Burners.furnace(s,root,ambience,data,minf(w,d))
		return
	var bronze: Array = data.get("colors",["5d5440","706549","4a4434","8a7a52"])
	var tall: float = float(data.get("height",2.6))
	var r: float = minf(w,d)*0.42
	for leg: int in 3:
		var a: float = leg*TAU/3.0+PI/2
		s.tilted_box(root,Vector3(cos(a)*r*0.7,0.35,sin(a)*r*0.7),Vector3(0.18,0.7,0.18),String(bronze[2]),Vector3(0,-a,0))
		s.box(root,Vector3(cos(a)*r*0.8,0.06,sin(a)*r*0.8),Vector3(0.26,0.12,0.26),String(bronze[2]))
	for i: int in 3:
		var a: float = i*PI/3.0
		s.tilted_box(root,Vector3(0,tall*0.42,0),Vector3(r*2,tall*0.44,r*2*0.82),String(bronze[i%2]),Vector3(0,a,0))
	s.box(root,Vector3(0,tall*0.66,0),Vector3(r*1.5,0.1,r*1.5),String(bronze[3]))
	for tier: int in 4:
		s.box(root,Vector3(0,tall*0.68+tier*0.14,0),Vector3(r*(1.4-tier*0.28),0.16,r*(1.4-tier*0.28)),String(bronze[tier%2]))
	s.box(root,Vector3(0,tall*0.68+0.68,0),Vector3(0.2,0.3,0.2),String(bronze[3]))
	for ear: float in [-1.0,1.0]:
		s.box(root,Vector3(ear*r*1.0,tall*0.6,0),Vector3(0.14,0.3,0.26),String(bronze[2]))
	# The door open: black inside, the pills on a tray, flames.
	s.box(root,Vector3(0,tall*0.36,r*0.8),Vector3(0.6,0.5,0.2),"0f0c0a")
	s.tilted_box(root,Vector3(0.42,tall*0.36,r*0.78),Vector3(0.3,0.5,0.04),String(bronze[1]),Vector3(0,-0.9,0))
	s.box(root,Vector3(0,tall*0.2,r*0.5),Vector3(0.7,0.04,0.5),String(bronze[2]))
	for pill: int in 7:
		var at := Vector3(-0.24+pill*0.08,tall*0.24,r*0.5+(pill%2)*0.1-0.05)
		s.box(root,at,Vector3(0.06,0.06,0.06),["2a2422","6a2a22:glow","c8362a:glow"][pill%3])
	# `flame` and `flame_tip`: the fire's colours (a 丹房 whose fire burns blue: 逆灵宫); the light below takes the flame's.
	var flame_color: String = String(data.get("flame","e8622f"))
	var flame_tip: String = String(data.get("flame_tip","ffd27a"))
	for tongue: int in 4:
		var flame := Node3D.new()
		flame.position = Vector3(-0.2+tongue*0.13,tall*0.26,r*0.72-(tongue%2)*0.2)
		flame.set_meta("light_fixture",true)
		root.add_child(flame)
		s.box(flame,Vector3(0,0.14,0),Vector3(0.14,0.28,0.12),flame_color+":glow")
		s.box(flame,Vector3(0,0.3,0),Vector3(0.08,0.2,0.07),flame_tip+":glow")
		if ambience != null:
			ambience.flame(flame)
	var light := OmniLight3D.new()
	light.position = Vector3(0,tall*0.4,r*1.2)
	light.light_color = Color("ff7a3a") if not data.has("flame") else Color(flame_color).lightened(0.2)
	light.omni_range = float(data.get("range",7.0))
	light.set_meta("day_energy",1.6)
	light.set_meta("night_energy",2.4)
	light.set_meta("flicker",0.25)
	root.add_child(light)
	if ambience != null:
		ambience.smoke(root,Vector3(0,tall*0.68+0.9,0),"a09890",5,0.3)

## 神龛: a small roofed niche in a wall, its god inside and a faded cloth over the front.
func _niche(w: float, d: float) -> void:
	var wood: String = String(data.get("wood","5e3b2a"))
	var red: String = String(data.get("cloth","8a3a2c"))
	var base: float = float(data.get("base",0.9))
	s.box(root,Vector3(0,base/2,0),Vector3(w,base,d),String(data.get("plinth","8b7656")))
	s.box(root,Vector3(0,base+0.04,0),Vector3(w+0.08,0.08,d+0.06),wood)
	if data.get("painted",false):
		_painted_niche(w,d,base,wood,red)
		return
	for x: float in [-w/2+0.06,w/2-0.06]:
		s.box(root,Vector3(x,base+0.7,d*0.3),Vector3(0.1,1.3,0.1),wood)
	s.box(root,Vector3(0,base+0.7,-d/2+0.05),Vector3(w,1.4,0.1),"3a2a20")
	s.box(root,Vector3(0,base+1.42,0.05),Vector3(w+0.3,0.12,d+0.2),wood)
	s.tilted_box(root,Vector3(0,base+1.55,0.05),Vector3(w+0.5,0.1,d*0.7),String(data.get("roof","4c4a44")),Vector3(0.25,0,0))
	for x: float in [-w/2-0.2,w/2+0.2]:
		s.box(root,Vector3(x,base+1.5,d*0.35),Vector3(0.12,0.12,0.12),wood)
	# A torn red cloth across the top, one end hanging loose.
	s.box(root,Vector3(-w*0.1,base+1.26,d*0.36),Vector3(w*0.8,0.22,0.03),red)
	s.tilted_box(root,Vector3(w*0.36,base+1.0,d*0.37),Vector3(0.16,0.5,0.03),red,Vector3(0,0,0.25))
	_earth_god(Vector3(0,base+0.08,0),0.9)
	if data.get("broken",true):
		s.shard(root,Vector3(w*0.25,0.05,d*0.7),Vector3(0.18,0.1,0.14),"a99b84",1)
		s.shard(root,Vector3(-w*0.15,0.04,d*0.8),Vector3(0.12,0.08,0.1),"b5ad97",4)

## The remains of a painted clay relief. Most of the gilding survives under
## the eaves. Below the chipped sill damp has stripped the facing away.
func _painted_niche(w: float, d: float, base: float, wood: String, red: String) -> void:
	var roof := String(data.get("roof","435255"))
	var broken: bool = data.get("broken",true)
	var back := -d*0.5+0.06
	var lip := d*0.346
	var lintel := base+1.78
	s.box(root,Vector3(0,base+0.87,back),Vector3(w,1.74,0.12),"603525")
	s.box(root,Vector3(0,base*0.47,d*0.5),Vector3(w*0.91,base*0.68,0.049),"5b4d42")
	for i: int in 9:
		var height := base*(0.58-0.14*(i%3))
		s.box(root,Vector3(w*(i-4)*0.1,base*0.79-height/2,d*0.5+0.03),Vector3(w*0.098,height,0.042),"a85c36" if i%4 else "894431")
		s.box(root,Vector3(w*(i-4)*0.103,base+0.88,back-0.063),Vector3(w*0.101,1.64,0.035),wood if i%3 else "452b24")
	# The reverse is exposed on the cutaway side of the room. Old paper
	# seals survive under the brace where the rain could not reach them.
	for y: float in [0.32,1.41]:
		s.box(root,Vector3(0,base+y,back-0.106),Vector3(w,0.117,0.079),"4b3024")
		for side: float in [-1.0,1.0]:
			s.box(root,Vector3(side*w*0.42,base+y,back-0.141),Vector3(0.075,0.078,0.042),"846c48")
	for i: int in 5:
		var at := Vector3(w*(0.36-i*0.157),base+1.109+0.095*sin(i*2.1),back-0.097)
		var turn := Vector3(0,0,0.18*sin(i*3.7))
		s.tilted_box(root,at,Vector3(0.173,0.462-0.082*(i%3),0.021),"bc955b" if i%2 else "c8ad72",turn)
		s.tilted_box(root,at-Vector3(0,0,0.015),Vector3(0.05,0.226,0.014),"9a412f",turn)
		s.tilted_box(root,at+Vector3(0,0.084,-0.021),Vector3(0.113,0.029,0.013),"8e342a",turn)
	# Fragments of the nimbus, painted on the back wall.
	for i: int in 26:
		if broken and i in [3,4,13,18,19]:
			continue
		var a := TAU*i/26.0
		var at := Vector3(0,base+1.12,back+0.076)+Vector3(sin(a),cos(a),0)*0.585
		s.tilted_box(root,at,Vector3(0.15,0.109,0.032),"b88340" if i%3 else "8d5937",Vector3(0,0,-a))
		s.tilted_box(root,at+Vector3(0,0,0.024),Vector3(0.125,0.028,0.028),"e0b760",Vector3(0,0,-a))
	for side: float in [-1.0,1.0]:
		var post := Vector3((w/2-0.107)*side,base,lip)
		s.box(root,post+Vector3.UP*0.91,Vector3(0.145,1.72,0.15),wood)
		for i: int in 7:
			if broken and (i==2 or (i==3 and side>0)):
				continue
			s.box(root,post+Vector3.UP*(0.28+i*0.21),Vector3(0.159,0.213,0.163),red if i%3 else "862d1e")
		for y: float in [0.125,1.53,1.64]:
			s.box(root,post+Vector3.UP*y,Vector3(0.23,0.092,0.227),"8f6435" if y<1.6 else "434a40")
		s.tilted_box(root,post+Vector3(-0.126*side,1.51,0.0),Vector3(0.48,0.108,0.095),wood,Vector3(0,0,-side*0.73))
		# Ragged silk tied round the bracket. Leave the old man's face open.
		var silk := Node3D.new()
		silk.position = post+Vector3(-0.246*side,1.694,0.089)
		root.add_child(silk)
		for i: int in 4:
			var length := 0.27+0.08*(i%3)+(0.34 if side>0.0 else 0.0)
			s.tilted_box(silk,Vector3(0.053*(i-1.5),-length/2,i%2*0.021),Vector3(0.057,length,0.029),red if i%2 else "b64326",Vector3(0.055,0,-side*0.068))
		if ambience != null:
			ambience.sway(silk,side*1.36,0.065)
	s.box(root,Vector3(0,lintel,-d*0.063),Vector3(w+0.2,0.132,d+0.05),wood)
	s.box(root,Vector3(0,lintel-0.09,lip),Vector3(w,0.072,0.17),"b47b3c")
	var tile := (w+0.37)/17.0
	for i: int in 17:
		var t := (i-8)/8.0
		var y := lintel+0.143+0.152*pow(t,4)
		for side: float in [-1.0,1.0]:
			if broken and side>0.0 and i in [4,5,15]:
				continue
			var slope := d*(0.55 if side>0.0 else 0.71)
			var at := Vector3((i-8)*tile,y,side*slope*0.43)
			var tilt := Vector3(side*0.285,0,t*t*t*0.37)
			s.tilted_box(root,at,Vector3(tile*1.08,0.081,slope),roof if i%3 else "354346",tilt)
			s.tilted_box(root,at+Vector3(0,0.049,0),Vector3(tile*0.39,0.067,slope+0.03),"667067" if i%4 else "515c56",tilt)
		s.box(root,Vector3((i-8)*tile,y+0.142,0),Vector3(tile*1.04,0.106,0.14),"3a4141")
	var statue := Vector3(0,base+0.08,0.037)
	_earth_god(statue,1.36)
	_gilding(statue,1.36)
	if broken:
		for i: int in 16:
			var chip := Vector3(0.47+0.056*(i%7),base+0.109,sin(i*1.9)*0.26)
			s.shard(root,chip,Vector3(0.155,0.112,0.107),["b49369","82624e","a94929","615747"][i%4],i%6,i)


func _gilding(at: Vector3, k: float) -> void:
	s.box(root,at+Vector3(0,1.129,-0.024)*k,Vector3(0.283,0.075,0.286)*k,"393234")
	s.box(root,at+Vector3(0,0.998,0.0)*k,Vector3(0.366,0.038,0.327)*k,"855638")
	s.tilted_box(root,at+Vector3(0,1.038,0.163)*k,Vector3(0.071,0.071,0.042)*k,"eeb75e",Vector3(0,0,PI/4))
	for side: float in [-1.0,1.0]:
		s.box(root,at+Vector3(side*0.149,0.842,0)*k,Vector3(0.055,0.116,0.069)*k,"bc865d")
		s.box(root,at+Vector3(side*0.079,0.878,0.144)*k,Vector3(0.081,0.022,0.028)*k,"4b3025")
		s.tilted_box(root,at+Vector3(side*0.084,0.927,0.155)*k,Vector3(0.119,0.04,0.051)*k,"e3d4b7",Vector3(0,0,side*0.14))
		s.tilted_box(root,at+Vector3(side*0.087,0.719,0.177)*k,Vector3(0.042,0.242,0.054)*k,"c4b293",Vector3(0,0,side*0.32))
		s.tilted_box(root,at+Vector3(side*0.146,0.525,0.18)*k,Vector3(0.046,0.331,0.069)*k,"d39342",Vector3(0,0,-side*0.54))
		s.box(root,at+Vector3(side*0.188,0.053,0.229)*k,Vector3(0.16,0.086,0.097)*k,"473530")
	s.box(root,at+Vector3(0,0.85,0.165)*k,Vector3(0.057,0.077,0.055)*k,"bd8d63")
	s.box(root,at+Vector3(0,0.618,0.191)*k,Vector3(0.086,0.269,0.047)*k,"d8c8a5")
	s.box(root,at+Vector3(0,0.13,0.258)*k,Vector3(0.62,0.028,0.02)*k,"bc8443")
	s.box(root,at+Vector3(-0.36,0.535,0.162)*k,Vector3(0.115,0.117,0.107)*k,"bc8f6d")
	s.shard(root,at+Vector3(-0.36,1.056,0.16)*k,Vector3(0.107,0.109,0.098)*k,"ae803e",2)


## 土地公: a seated old man with a white beard, black cap and robe, a staff at his side.
## Broken (残破不堪): one arm gone, paint flaking, a crack across him.
func _earth_god(at: Vector3, scale: float) -> void:
	var robe: String = String(data.get("robe","9d6a3c"))
	var broken: bool = data.get("broken",true)
	var k: float = scale
	s.box(root,at+Vector3(0,0.2*k,0),Vector3(0.62*k,0.4*k,0.5*k),robe)
	s.box(root,at+Vector3(0,0.5*k,-0.03*k),Vector3(0.5*k,0.42*k,0.38*k),robe)
	s.box(root,at+Vector3(0,0.42*k,0.1*k),Vector3(0.28*k,0.06*k,0.26*k),"c7a24c")
	s.box(root,at+Vector3(0,0.85*k,0),Vector3(0.3*k,0.3*k,0.28*k),"d6b48b")
	s.box(root,at+Vector3(0,0.73*k,0.13*k),Vector3(0.26*k,0.22*k,0.08*k),"ece6d6")
	s.box(root,at+Vector3(0,0.62*k,0.15*k),Vector3(0.16*k,0.14*k,0.07*k),"e2dccb")
	s.box(root,at+Vector3(0,1.04*k,-0.01*k),Vector3(0.36*k,0.14*k,0.32*k),"2b2724")
	for side: float in [-1.0,1.0]:
		s.box(root,at+Vector3(side*0.24*k,1.05*k,-0.02*k),Vector3(0.14*k,0.05*k,0.07*k),"2b2724")
	s.box(root,at+Vector3(-0.32*k,0.48*k,0.05*k),Vector3(0.14*k,0.3*k,0.16*k),robe)
	s.box(root,at+Vector3(-0.36*k,0.55*k,0.16*k),Vector3(0.05*k,1.0*k,0.05*k),"6b4b2f")
	if broken:
		s.box(root,at+Vector3(0.3*k,0.6*k,0.0),Vector3(0.1*k,0.08*k,0.12*k),"8b7a62")
		s.box(root,at+Vector3(0.06*k,0.88*k,0.145*k),Vector3(0.02*k,0.24*k,0.01*k),"5a4a3a")
		for flake: int in 3:
			s.box(root,at+Vector3((flake-1)*0.14*k,0.3*k,0.256*k),Vector3(0.08*k,0.06*k,0.01*k),"8f8270")
	else:
		s.box(root,at+Vector3(0.32*k,0.48*k,0.05*k),Vector3(0.14*k,0.3*k,0.16*k),robe)
		s.box(root,at+Vector3(0.33*k,0.42*k,0.18*k),Vector3(0.14*k,0.1*k,0.1*k),"d7b45a")

## A wooden carving raised above the offerings on a stepped stone pedestal.
func _carved_idol(w: float, d: float) -> void:
	var k := minf(1.94,minf(w,d*1.32))
	var foot := Vector3(0,0,-d*0.165)
	s.box(root,foot+Vector3(0,0.12,0),Vector3(w*0.98,0.24,d*0.66),"424747")
	s.box(root,foot+Vector3(0,0.55,0),Vector3(w*0.86,0.62,d*0.55),"636357")
	s.box(root,foot+Vector3(0,0.92,0),Vector3(w*0.95,0.12,d*0.64),"7b7462")
	s.box(root,foot+Vector3(0,1.07,0),Vector3(w*0.89,0.18,d*0.62),"673728")
	var base := foot+Vector3.UP*1.16
	_earth_god(base,k)
	# Brass cap ornament, bushy eyebrows and the beard's stepped curls.
	s.box(root,base+Vector3(0,1.115,0.004)*k,Vector3(0.28,0.09,0.28)*k,"4a2b20")
	s.box(root,base+Vector3(0,1.026,0.16)*k,Vector3(0.35,0.026,0.032)*k,"c49244")
	s.box(root,base+Vector3(0,1.057,0.18)*k,Vector3(0.063,0.064,0.025)*k,"e3b45c:gloss")
	s.box(root,base+Vector3(0,0.875,0.16)*k,Vector3(0.045,0.072,0.048)*k,"b77b4d")
	for side: float in [-1,1]:
		s.box(root,base+Vector3(side*0.086,0.938,0.151)*k,Vector3(0.109,0.03,0.031)*k,"ede1b7")
		s.box(root,base+Vector3(side*0.079,0.889,0.145)*k,Vector3(0.056,0.022,0.018)*k,"40271d")
		s.box(root,base+Vector3(side*0.164,0.835,0.015)*k,Vector3(0.048,0.088,0.061)*k,"bd8751")
		s.box(root,base+Vector3(side*0.09,0.795,0.185)*k,Vector3(0.129,0.055,0.042)*k,"f3ebcb")
		for i: int in 3:
			s.box(root,base+Vector3(side*(0.021+i*0.034),0.626+i*0.037,0.195)*k,Vector3(0.031,0.227,0.031)*k,["e0ca9e","f2e5bd","c9b389"][i])
		for row: int in 3:
			s.box(root,base+Vector3(side*0.215,0.107+0.093*row,0.255)*k,Vector3(0.11+row*0.018,0.023,0.022)*k,"ae7638")
	s.box(root,base+Vector3(-0.36,1.07,0.16)*k,Vector3(0.09,0.08,0.09)*k,"b78039")

## A few drying fruits, joss paper and a smouldering censer.
func _scant_offerings(w: float, d: float) -> void:
	var rim := Vector3(0,0.88,d*0.12)
	var dish := rim+Vector3(-w*0.237,0,0.072)
	s.box(root,dish+Vector3.UP*0.02,Vector3(0.64,0.04,0.42),"639790")
	s.box(root,dish+Vector3.UP*0.06,Vector3(0.7,0.04,0.49),"b6c8b1")
	for i: int in 3:
		var fruit := dish+Vector3((i-1)*0.203,0.08,0.08-i%2*0.18)
		var color: String = ["c36d22","9b3922","d6912c"][i]
		s.box(root,fruit+Vector3.UP*0.088,Vector3(0.17,0.176,0.152),color)
		s.box(root,fruit+Vector3.UP*0.088,Vector3(0.132,0.1,0.194),color)
		s.box(root,fruit+Vector3.UP*0.19,Vector3(0.034,0.032,0.034),"533d24")
	var bronze := String(data.get("bronze","507267"))
	s.box(root,rim+Vector3.UP*0.05,Vector3(0.42,0.1,0.32),bronze)
	s.box(root,rim+Vector3.UP*0.205,Vector3(0.6,0.21,0.44),bronze)
	s.box(root,rim+Vector3.UP*0.324,Vector3(0.65,0.033,0.49),"bc8441")
	s.box(root,rim+Vector3.UP*0.345,Vector3(0.56,0.026,0.4),"b8ac96")
	for side: float in [-1,1]:
		s.box(root,rim+Vector3(side*0.334,0.193,0),Vector3(0.11,0.07,0.1),bronze)
		s.box(root,rim+Vector3(side*0.384,0.27,0),Vector3(0.05,0.21,0.083),bronze)
	for stick: int in 3:
		var stem := rim+Vector3((stick-1)*0.081,0.35,0)
		var h := 0.17+stick*0.166
		s.box(root,stem+Vector3.UP*h*0.5,Vector3(0.024,h,0.024),"8b3921")
		s.box(root,stem+Vector3.UP*h,Vector3(0.035,0.034,0.035),"ff7739:glow")
	if ambience != null:
		ambience.smoke(root,rim+Vector3(0.078,0.88,0),String(data.get("smoke","c8c0b3")),6,0.077)
	for i: int in 5:
		s.box(root,rim+Vector3(w*0.244-i*0.01,0.02+i*0.04,-0.018+i*0.018),Vector3(0.49,0.04,0.51),["b99148","e0be62"][i%2])
	s.box(root,rim+Vector3(w*0.231,0.205,0.015),Vector3(0.26,0.013,0.28),"c0792e:gloss")
	_candles(rim+Vector3(w*0.403,0,-0.07),1)
	_candles(rim+Vector3(-w*0.404,0,-0.1),2)

## A bamboo lot on the desk matches the red-tipped sticks in the lacquer pot.
static func divination(shapes: Shapes, parent: Node3D, w: float, d: float) -> void:
	var at := Vector3(-w*0.24,1.24,-d*0.08)
	for strip: int in 4:
		var angle: float = PI*strip/4
		for band: Array in [[0.21,0.42,0.401,"873625"],[0.055,0.05,0.424,"bc8947"],[0.39,0.044,0.434,"d2ab5c"]]:
			shapes.tilted_box(parent,at+Vector3.UP*float(band[0]),Vector3(0.167,float(band[1]),float(band[2])),String(band[3]),Vector3(0,angle,0))
	shapes.box(parent,at+Vector3.UP*0.422,Vector3(0.29,0.01,0.29),"47251c")
	for i: int in 11:
		var a: float = i*TAU/11
		var lean := Vector3(sin(a)*0.19,0,-cos(a)*0.19)
		var h: float = 0.28+0.037*(i*7%5)
		var base := at+Vector3(cos(a)*0.13,0.402,sin(a)*0.13)
		var up: Vector3 = Basis.from_euler(lean).y
		shapes.tilted_box(parent,base+up*h*0.5,Vector3(0.055,h,0.041),"e1bc79" if i%2 else "ca934d",lean)
		shapes.tilted_box(parent,base+up*h,Vector3(0.06,0.068,0.045),"be4325",lean)
	var slips := Vector3(w*0.2,1.24,-d*0.12)
	for i: int in 4:
		shapes.tilted_box(parent,slips+Vector3.UP*(0.026+i*0.057),Vector3(0.51,0.056,0.68),"c5a875" if i%2 else "e1c999",Vector3(0,0.055*i,0))
	for line: int in 3:
		shapes.box(parent,slips+Vector3(0.086-line*0.078,0.231,-0.044),Vector3(0.03,0.009,0.375-0.064*line),"644935")
	shapes.box(parent,slips+Vector3(-0.129,0.231,0.188),Vector3(0.107,0.009,0.107),"ae412a")
	var drawn := Vector3(-w*0.047,1.265,d*0.065)
	shapes.tilted_box(parent,drawn,Vector3(0.86,0.04,0.069),"e6c580",Vector3(0,0.21,0))
	shapes.box(parent,drawn+Vector3(0.398,0.003,-0.084),Vector3(0.069,0.047,0.081),"ae412a")

## 供桌: the offering table, an incense burner, offerings and candle stubs on it.
func _altar_table(w: float, d: float) -> void:
	var wood: String = String(data.get("wood","5a3a28"))
	s.box(root,Vector3(0,0.82,0),Vector3(w,0.12,d),wood)
	s.box(root,Vector3(0,0.66,d/2-0.03),Vector3(w-0.1,0.22,0.04),String(data.get("apron","7a2f24")))
	for x: float in [-w/2+0.1,w/2-0.1]:
		for z: float in [-d/2+0.1,d/2-0.1]:
			s.box(root,Vector3(x,0.4,z),Vector3(0.1,0.8,0.1),wood)
	if data.get("scant",false):
		_scant_offerings(w,d)
		return
	if data.get("fresh",false):
		_offerings(w,d)
		return
	s.box(root,Vector3(0,0.98,0),Vector3(0.36,0.2,0.3),"6f6656")
	s.box(root,Vector3(0,1.09,0),Vector3(0.3,0.03,0.24),"b4ab98")
	# Burnt-out stubs of incense in cold ash: nobody tends it (似乎没有人照顾).
	for stick: int in 3:
		s.tilted_box(root,Vector3((stick-1)*0.06,1.13,0),Vector3(0.02,0.08,0.02),"5a2f25",Vector3(0,0,(stick-1)*0.4))
	# Old offerings gone dry and grey with dust, a cracked cup.
	s.box(root,Vector3(-w*0.3,0.9,0.05),Vector3(0.3,0.03,0.3),"b8b2a2")
	for fruit: int in 3:
		s.box(root,Vector3(-w*0.3+(fruit-1)*0.08,0.94,0.05+fruit%2*0.06),Vector3(0.08,0.06,0.08),["6e5638","5f4a33","7a6644"][fruit])
	s.box(root,Vector3(w*0.28,0.93,0.08),Vector3(0.1,0.1,0.1),"bdb6a4")
	s.box(root,Vector3(w*0.31,0.93,0.08),Vector3(0.02,0.1,0.11),"6e675a")
	# 残烛: one guttering stub the hiding 黄霸 keeps alight, a dead one beside it.
	_candles(Vector3(w*0.4,0.88,-0.05),1)
	s.box(root,Vector3(-w*0.42,0.9,-0.05),Vector3(0.14,0.04,0.14),"e6dcc2")
	s.box(root,Vector3(-w*0.42,0.94,-0.05),Vector3(0.07,0.05,0.07),"d8cdb2")

## `tall`: raised on a carved stand (a hall's); `lit`: sticks burning, their smoke rising.
func _incense_burner(w: float) -> void:
	if data.get("cast","") == "patina":
		Burners.cold_bowl(s,root,w,String(data.get("bronze","547364")))
		return
	if data.get("cast","") == "iron":
		Burners.censer(s,root,ambience,data,w)
		return
	var bronze: String = String(data.get("bronze","6f5a3e"))
	var y: float = 0.0
	if data.get("tall",false):
		y = 0.7
		s.box(root,Vector3(0,0.05,0),Vector3(w*0.9,0.1,w*0.9),"5c3f2b")
		s.box(root,Vector3(0,0.38,0),Vector3(w*0.4,0.6,w*0.4),"6e4a34")
		s.box(root,Vector3(0,0.69,0),Vector3(w*0.85,0.06,w*0.85),"5c3f2b")
	for leg: int in 3:
		var a: float = leg*TAU/3.0
		s.box(root,Vector3(cos(a)*w*0.3,y+0.18,sin(a)*w*0.3),Vector3(0.1,0.36,0.1),bronze)
	s.box(root,Vector3(0,y+0.5,0),Vector3(w*0.8,0.4,w*0.8),bronze)
	s.box(root,Vector3(0,y+0.72,0),Vector3(w*0.9,0.06,w*0.9),"8a7350")
	s.box(root,Vector3(0,y+0.74,0),Vector3(w*0.7,0.03,w*0.7),"aaa294")
	for side: float in [-1.0,1.0]:
		s.box(root,Vector3(side*w*0.47,y+0.8,0),Vector3(0.06,0.18,0.14),bronze)
	if data.get("lit",false):
		# Three sticks burning, their tips glowing, a thread of smoke.
		for stick: int in 3:
			s.box(root,Vector3((stick-1)*0.07,y+0.9,0),Vector3(0.02,0.3,0.02),"8a3a2a")
			s.box(root,Vector3((stick-1)*0.07,y+1.06,0),Vector3(0.03,0.03,0.03),"ff8a3a:glow")
		if ambience != null:
			ambience.smoke(root,Vector3(0,y+1.1,0),String(data.get("smoke","d8d2c4")),5,0.1)
		return
	# Cold: burnt-down sticks leaning in the ash.
	for stick: int in 5:
		s.tilted_box(root,Vector3((stick-2)*0.07,y+0.82,sin(stick*1.7)*0.06),Vector3(0.02,0.14,0.02),"5a2f25",Vector3(0,0,(stick-2)*0.3))

## 蒲团: a round straw cushion, worn through on one side.
func _cushion(w: float) -> void:
	if data.has("braid"):
		preload("res://presentation/voxel/props/voxel_votives.gd").cushion(s, root, w, data)
		return
	if data.get("desk",false):
		# A low reader's desk and a single mat share the furnished bay.
		for x: float in [-0.38,0.38]:
			s.box(root,Vector3(x*w,0.22,-0.25),Vector3(0.12,0.44,0.47),"613429")
		s.box(root,Vector3(0,0.47,-0.25),Vector3(w,0.095,0.55),"9b5732")
		for i: int in 2:
			s.tilted_box(root,Vector3((i-0.5)*0.27,0.554,-0.24),Vector3(0.27,0.055,0.34),"e8d699",Vector3(0,0,(0.5-i)*0.22))
		s.shard(root,Vector3(0.14,0.62,-0.29),Vector3(0.17,0.12,0.15),"f2e8cd",3)
		s.box(root,Vector3(-0.45,0.56,-0.2),Vector3(0.23,0.09,0.34),"4d796d")
		s.box(root,Vector3(0,0.073,0.27),Vector3(w*0.45,0.14,0.48),"be9150")
		s.box(root,Vector3(0,0.151,0.27),Vector3(w*0.36,0.026,0.4),"e0b86c")
		return
	for ring: int in 3:
		var span: float = w*(1.0-ring*0.22)
		s.box(root,Vector3(0,0.05+ring*0.04,0),Vector3(span,0.08,span*0.92),["8f7a4c","a28b58","b39b65"][ring])
	if data.get("worn",true):
		s.box(root,Vector3(w*0.18,0.16,w*0.1),Vector3(w*0.25,0.02,w*0.2),"6e5d3a")
		for straw: int in 4:
			s.tilted_box(root,Vector3(w*0.5,0.02,(straw-1.5)*0.08),Vector3(0.2,0.02,0.02),"b8a46c",Vector3(0,straw*0.4,0))

## Old paper charms pasted on a wall, yellowed, the red writing faded, one hanging off.
func _charms(w: float) -> void:
	var count: int = int(data.get("count",4))
	var height: float = float(data.get("height",1.7))
	for i: int in count:
		var x: float = -w/2+(i+0.5)*w/count
		var y: float = height+sin(i*2.1)*0.18
		var loose: bool = i==count-1
		var paper := Node3D.new()
		paper.position = Vector3(x,y,0.04)
		paper.rotation.z = 0.35 if loose else sin(i*1.3)*0.08
		root.add_child(paper)
		s.box(paper,Vector3.ZERO,Vector3(0.2,0.48,0.015),["d8c27a","cbb46c","e0cc8a"][i%3])
		s.box(paper,Vector3(0,0.02,0.01),Vector3(0.05,0.34,0.01),"a8473a")
		s.box(paper,Vector3(0,0.16,0.01),Vector3(0.12,0.04,0.01),"a8473a")

## Candle stubs in their wax, each flame a flickering little light.
func _candles(at: Vector3, count: int, bounce: bool = true) -> void:
	for i: int in count:
		var base: Vector3 = at+Vector3(i*0.1-(count-1)*0.05,0,sin(i*2.0)*0.06)
		var height: float = [0.18,0.1,0.14][i%3]
		s.box(root,base+Vector3(0,0.02,0),Vector3(0.14,0.04,0.14),"e6dcc2")
		s.box(root,base+Vector3(0,height/2,0),Vector3(0.07,height,0.07),"efe5cc")
		var flame := Node3D.new()
		flame.position = base+Vector3(0,height,0)
		flame.set_meta("light_fixture",true)
		root.add_child(flame)
		s.box(flame,Vector3(0,0.05,0),Vector3(0.04,0.1,0.04),"ffd88a")
		if ambience != null:
			ambience.flame(flame)
	if not bounce:
		return
	var light := OmniLight3D.new()
	light.position = at+Vector3(0,0.45,0)
	light.light_color = Color("ffb867")
	light.omni_range = float(data.get("range",3.6))
	light.set_meta("day_energy",0.45)
	light.set_meta("night_energy",1.25)
	light.set_meta("flicker",0.12)
	root.add_child(light)

## A web strung across a corner, high up (`height`).
func _cobweb(w: float) -> void:
	var silk: String = String(data.get("color","d9d6cc"))
	var at := Vector3(0,float(data.get("height",2.6)),0)
	if data.get("fan",false):
		# A torn fan draped between two walls just under the beam.
		var last := Vector3.ZERO
		for i: int in 8:
			var ray := Vector3((i/7.0-0.5)*w,-w*(0.6-0.05*absf(i-3.5)),0)
			var tilt := atan2(ray.y,ray.x)
			s.tilted_box(root,at+ray/2,Vector3(ray.length(),0.014,0.014),silk,Vector3(0,0,tilt))
			if i>0:
				for j: int in range(1,5):
					if j==4 and i in [2,3]:
						continue
					var chord := (ray-last)*j/4.0
					var centre := at+(ray+last)*j/8.0
					s.tilted_box(root,centre,Vector3(chord.length(),0.012,0.012),silk,Vector3(0,0,atan2(chord.y,chord.x)))
			last = ray
		return
	for strand: int in 5:
		s.tilted_box(root,at,Vector3(w,0.012,0.012),silk,Vector3(0,(strand-2)*0.35,(strand-2)*0.2))
	for ring: int in 3:
		s.tilted_box(root,at+Vector3(0,-0.05*(ring+1),0),Vector3(w*0.3*(ring+1),0.01,0.01),silk,Vector3(0,0.8,0))

func _rubble(w: float, d: float) -> void:
	var colors: Array = data.get("colors",["8f7f63","a08d6c","b0a07f","7d6e58"])
	for i: int in int(data.get("count",10)):
		var a: float = i*2.4
		var r: float = fposmod(i*0.37,1.0)
		var size: float = 0.1+fposmod(i*0.53,1.0)*0.18
		s.shard(root,Vector3(cos(a)*r*w*0.45,size*0.3,sin(a)*r*d*0.45),Vector3(size*1.3,size*0.6,size),String(colors[i%colors.size()]),i,a)

func _post() -> void:
	if data.has("cut_rope"):
		var points := preload("res://presentation/voxel/props/voxel_rigging.gd").anchor(s, root, ambience, data)
		if data.has("landmark"):
			pick_lines[StringName(data["landmark"])] = points
		return
	if data.has("watch_lamp"):
		const Stockyard = preload("res://presentation/voxel/props/voxel_stockyard.gd")
		Stockyard.watch_lamp(s,root,Vector3.ZERO,data["watch_lamp"])
	var wood: String = String(data.get("wood","6b4b33"))
	var height: float = float(data.get("height",3.1))
	if data.get("braided",false):
		const Wisteria = preload("res://presentation/voxel/props/voxel_wisteria.gd")
		Wisteria.twine(s,root,height)
	if data.get("brace",false):
		for side: int in [-1,1]:
			s.tilted_box(root,Vector3(side*0.37,0.73,0),Vector3(0.13,1.58,0.19),wood,Vector3(0,0,side*0.39))
			s.box(root,Vector3(side*0.63,0.13,0),Vector3(0.22,0.22,0.32),"534536")
		for y: float in [0.31,1.43,2.56,height-0.22]:
			s.box(root,Vector3.UP*y,Vector3(0.34,0.18,0.34),"312d2d")
			for x: float in [-0.18,0.18]:
				s.box(root,Vector3(x,y,0),Vector3(0.04,0.066,0.066),"af8157")
		for i: int in 4:
			s.box(root,Vector3.UP*(1.12+i*0.059),Vector3(0.36,0.047,0.36),"b59058" if i%2 else "826032")
		s.box(root,Vector3.UP*height,Vector3(0.39,0.1,0.39),"433735")
		s.box(root,Vector3.UP*(height+0.08),Vector3(0.26,0.065,0.26),"79614a")
	s.box(root,Vector3(0,0.12,0),Vector3(0.5,0.24,0.5),"8a7e68")
	s.box(root,Vector3(0,height/2,0),Vector3(0.3,height,0.3),wood)
	for crack: int in 2:
		var bottom: float = 0.55+crack*0.9
		var length: float = minf(0.5,height-bottom)
		if length > 0.0:
			s.box(root,Vector3(0.155,bottom+length/2,0),Vector3(0.01,length,0.06),"3d2c20")

## 金纸亭 (temple0.c: 庙外的小空地边有一个简陋的金纸亭): a little stove of bricks to burn paper money
## in, a tiled cap on posts over it, its mouth black with soot, ash and charred scraps spilt out
## before it, a curl of smoke.
func _paper_burner(w: float, d: float) -> void:
	var brick: Array = data.get("colors",["7d5a46","8a6450","70503e"])
	for course: int in 6:
		for side: int in 4:
			var along_x: bool = side < 2
			var fixed: float = (d if along_x else w)*0.32*(1 if side%2 else -1)
			var at := Vector3(0,0.1+course*0.18,fixed) if along_x else Vector3(fixed,0.1+course*0.18,0)
			s.box(root,at,Vector3(w*0.66,0.16,0.12) if along_x else Vector3(0.12,0.16,d*0.66),String(brick[(course+side)%brick.size()]))
	s.box(root,Vector3(0,0.52,d*0.33),Vector3(w*0.3,0.36,0.14),"1c1815")
	s.box(root,Vector3(0,1.18,0),Vector3(w*0.72,0.08,d*0.72),"5a4a3c")
	for x: float in [-w*0.36,w*0.36]:
		for z: float in [-d*0.36,d*0.36]:
			s.box(root,Vector3(x,1.45,z),Vector3(0.08,0.55,0.08),"5e4434")
	s.box(root,Vector3(0,1.78,0),Vector3(w*0.95,0.12,d*0.95),"4f4a40")
	s.box(root,Vector3(0,1.9,0),Vector3(w*0.6,0.12,d*0.6),"5a554a")
	s.box(root,Vector3(0,2.02,0),Vector3(0.14,0.2,0.14),"5a554a")
	for scrap: int in 7:
		s.box(root,Vector3(sin(scrap*2.3)*w*0.25,0.02,d*0.45+absf(cos(scrap*1.7))*0.3),Vector3(0.12,0.012,0.09),["3a3530","d2b25a","2a2622","8a857c"][scrap%4])
	if ambience != null:
		ambience.smoke(root,Vector3(0,2.1,0),"9a978d",4,0.2)

## 佛像 with its 夜明珠 (cavehall.c: 佛像顶部有一颗夜明珠发出莹莹的光芒): a seated figure on a
## lotus base, hands in its lap, the pearl on its crown glowing pale blue-white and lighting the
## hall day and night (`stone`: the figure's colours).
func _buddha(w: float, d: float) -> void:
	if data.has("pearl"):
		preload("res://presentation/voxel/props/voxel_votives.gd").statue(s, root, w, d, data)
		return
	if data.get("gilt",false):
		_gilt_buddha(w,d)
		return
	var stone: Array = data.get("stone",["8d8a7c","9a9789","807d70"])
	var k: float = minf(w,d)*0.55
	for petal: int in 10:
		var a: float = petal*TAU/10.0
		s.tilted_box(root,Vector3(cos(a)*k*0.72,0.32,sin(a)*k*0.62),Vector3(k*0.42,0.2,k*0.3),String(stone[petal%2]),Vector3(0,-a,0.25))
	s.box(root,Vector3(0,0.2,0),Vector3(k*1.5,0.4,k*1.3),String(stone[2]))
	s.box(root,Vector3(0,0.62,0),Vector3(k*1.25,0.38,k*1.0),String(stone[0]))
	s.box(root,Vector3(0,1.22,-k*0.05),Vector3(k*0.8,0.9,k*0.6),String(stone[1]))
	s.box(root,Vector3(0,0.9,k*0.22),Vector3(k*0.5,0.12,k*0.3),String(stone[0]))
	for side: float in [-1.0,1.0]:
		s.box(root,Vector3(side*k*0.44,1.25,0),Vector3(k*0.18,0.7,k*0.3),String(stone[1]))
	s.box(root,Vector3(0,1.86,-k*0.02),Vector3(k*0.46,0.46,k*0.42),String(stone[0]))
	s.box(root,Vector3(0,2.16,-k*0.02),Vector3(k*0.36,0.18,k*0.34),String(stone[2]))
	s.box(root,Vector3(0,2.38,0),Vector3(0.22,0.22,0.22),"e6f2ff:glow")
	var light := OmniLight3D.new()
	light.position = Vector3(0,2.5,0.6)
	light.light_color = Color("cfe4ff")
	light.omni_range = float(data.get("range",7.0))
	light.set_meta("day_energy",1.2)
	light.set_meta("night_energy",1.8)
	root.add_child(light)

## 金身 (temple.c: 一丈八尺的如来佛祖金身, 坐在一座三尺高的莲台上): a gilt Buddha seated cross-legged
## on a lotus throne of two rings of petals over a stepped base, his robe (`robe`) falling over
## one shoulder, blue curls and the knot on his crown, long ears; behind him a flame-edged
## mandorla and a round halo (`halo`). `height` units from the floor to the mandorla's tip; his
## hands (`mudra`): "earth" the right hand down over the knee, "bowl" both in his lap holding
## the medicine bowl (药师如来), else folded in meditation. `gold` his gilt.
func _gilt_buddha(w: float, d: float) -> void:
	var gold: Array = data.get("gold",["c9a24a","dab45a","b08a3a"])
	var robe: String = String(data.get("robe","b8862e"))
	var height: float = float(data.get("height",4.0))
	# The mandorla's flame tip stands 0.62+5k over the floor.
	var k: float = maxf(0.2,(height-0.62)/5.0)
	var deep: float = minf(d*0.8,w*0.62)
	# The base and the throne: three stepped plinths, two rings of upturned petals.
	s.box(root,Vector3(0,0.15,0),Vector3(w*0.92,0.3,deep),String(data.get("base","8a6a4a")))
	s.box(root,Vector3(0,0.36,0),Vector3(w*0.8,0.12,deep*0.88),String(gold[2]))
	s.box(root,Vector3(0,0.52,0),Vector3(w*0.7,0.2,deep*0.78),String(data.get("base","8a6a4a")))
	var throne: float = 0.62+0.2*k
	for ring: int in 2:
		var radius: float = w*(0.34-ring*0.07)
		for petal: int in 14-ring*3:
			var a: float = petal*TAU/(14-ring*3)+ring*0.2
			var tip := Vector3(cos(a)*radius,throne+ring*0.22*k,sin(a)*radius*deep/w)
			s.tilted_box(root,tip,Vector3(0.36*k,0.28*k,0.16*k),String(["d8b078","c89a5a"][petal%2]) if ring==0 else String(gold[petal%2]),Vector3(0,-a,0.35))
	s.box(root,Vector3(0,throne+0.2*k,0),Vector3(w*0.5,0.26*k,deep*0.56),String(gold[0]))
	var seat: float = throne+0.33*k
	# Crossed legs, the robe over them, the body, one shoulder bare.
	s.box(root,Vector3(0,seat+0.22*k,0.05*k),Vector3(1.9*k,0.44*k,1.1*k),String(gold[1]))
	s.box(root,Vector3(0,seat+0.3*k,0.48*k),Vector3(1.7*k,0.3*k,0.18*k),robe)
	if data.has("knee_chip"):
		var wear: String = String(data["knee_chip"])
		s.box(root,Vector3(-0.794*k,seat+0.38*k,0.602*k),Vector3(0.19*k,0.114*k,0.016*k),wear)
		s.box(root,Vector3(-0.861*k,seat+0.297*k,0.602*k),Vector3(0.079*k,0.052*k,0.016*k),wear)
		s.box(root,Vector3(-0.778*k,seat+0.444*k,0.54*k),Vector3(0.104*k,0.016*k,0.12*k),wear)
	s.box(root,Vector3(0,seat+1.05*k,-0.05*k),Vector3(1.1*k,1.25*k,0.72*k),String(gold[0]))
	s.tilted_box(root,Vector3(-0.18*k,seat+1.1*k,0.08*k),Vector3(0.4*k,1.28*k,0.62*k),robe,Vector3(0,0,0.3))
	for side: float in [-1.0,1.0]:
		s.box(root,Vector3(side*0.66*k,seat+1.2*k,-0.04*k),Vector3(0.3*k,0.9*k,0.42*k),String(gold[1]) if side>0 else robe)
	match String(data.get("mudra","")):
		"earth":
			s.box(root,Vector3(0.62*k,seat+0.56*k,0.36*k),Vector3(0.22*k,0.48*k,0.24*k),String(gold[1]))
			s.box(root,Vector3(-0.16*k,seat+0.5*k,0.42*k),Vector3(0.42*k,0.14*k,0.3*k),String(gold[1]))
		"bowl":
			s.box(root,Vector3(0,seat+0.52*k,0.4*k),Vector3(0.58*k,0.14*k,0.34*k),String(gold[1]))
			s.box(root,Vector3(0,seat+0.68*k,0.42*k),Vector3(0.34*k,0.2*k,0.3*k),String(data.get("bowl","2f5a8a")))
			s.box(root,Vector3(0,seat+0.8*k,0.42*k),Vector3(0.26*k,0.05*k,0.22*k),"3a6a9a")
		_:
			s.box(root,Vector3(0,seat+0.5*k,0.4*k),Vector3(0.62*k,0.14*k,0.34*k),String(gold[1]))
	# The head: face, long ears, the blue curls and the knot on the crown.
	var head: float = seat+2.0*k
	s.box(root,Vector3(0,head-0.25*k,0),Vector3(0.36*k,0.2*k,0.36*k),String(gold[0]))
	s.box(root,Vector3(0,head+0.08*k,0),Vector3(0.62*k,0.68*k,0.6*k),String(gold[1]))
	for side: float in [-1.0,1.0]:
		s.box(root,Vector3(side*0.34*k,head,0),Vector3(0.08*k,0.5*k,0.16*k),String(gold[0]))
	s.box(root,Vector3(0,head+0.44*k,-0.02*k),Vector3(0.64*k,0.14*k,0.62*k),String(data.get("curls","2a3a5a")))
	s.box(root,Vector3(0,head+0.6*k,-0.02*k),Vector3(0.34*k,0.22*k,0.34*k),String(data.get("curls","2a3a5a")))
	s.box(root,Vector3(0,head+0.06*k,0.31*k),Vector3(0.06*k,0.06*k,0.02*k),"d84a3a")
	for side: float in [-1.0,1.0]:
		s.box(root,Vector3(side*0.13*k,head+0.12*k,0.31*k),Vector3(0.12*k,0.03*k,0.02*k),"6a4a22")
	if data.get("halo",true):
		var back: float = -deep*0.42
		# The round halo behind his head: a disc of bars, a paler ring inside.
		for bar: int in 7:
			var t: float = (float(bar)-3.0)/3.5
			var half: float = sqrt(maxf(0.0,1.0-t*t))
			s.box(root,Vector3(0,head+0.1*k+t*0.68*k,back+0.12),Vector3(1.36*k*half,0.2*k,0.06),String(gold[2]))
			s.box(root,Vector3(0,head+0.1*k+t*0.5*k,back+0.15),Vector3(1.0*k*half,0.15*k,0.04),"e8c86a")
		# The mandorla: a tall flame-edged back, its rim in red flames.
		for tier: int in 7:
			var t: float = float(tier)/6.0
			var span: float = 2.6*k*sin(lerpf(0.45,PI-0.15,t))
			s.box(root,Vector3(0,seat+0.4*k+tier*0.5*k,back),Vector3(span,0.52*k,0.08),String(gold[tier%2]))
			for side: float in [-1.0,1.0]:
				s.tilted_box(root,Vector3(side*span/2,seat+0.55*k+tier*0.5*k,back+0.02),Vector3(0.22*k,0.4*k,0.06),"c8442a",Vector3(0,0,-side*0.5))
		s.tilted_box(root,Vector3(0,seat+3.85*k,back),Vector3(0.36*k,0.6*k,0.08),"c8442a",Vector3(0,0,PI/4))
	if data.has("lotus_trim"):
		preload("res://presentation/voxel/props/voxel_lotus_carving.gd").carve(s, root, data, w, deep, k, seat, gold)
	var light := OmniLight3D.new()
	light.position = Vector3(0,head,deep*0.8)
	light.light_color = Color("ffd9a0")
	light.omni_range = float(data.get("range",7.0))
	light.set_meta("day_energy",0.6)
	light.set_meta("night_energy",1.0)
	root.add_child(light)

## 塔 (tower.c: 明心塔、见性塔, the ashes of the temple's great monks kept in them): a brick
## pagoda of `tiers` storeys on a stone plinth, each storey a little smaller than the one
## below, a tiled eave round each with a bell at its corners, a small arched door and its name
## (`text`) on a stone over the door, a gilt spire of rings on top. `colors`: wall, eave,
## spire; `height` units.
func _pagoda(w: float, d: float) -> void:
	var tones: Array = data.get("colors",["c8bca4","5e5a52","c9a24a"])
	var tiers: int = int(data.get("tiers",7))
	var height: float = float(data.get("height",8.0))
	var span: float = minf(w,d)
	var wall := Color(String(tones[0]).get_slice(":",0))
	var variant: int = int(data.get("variant",0))
	if data.get("reliquary",false):
		_reliquary(span,height,tiers,tones,variant)
		return
	s.box(root,Vector3(0,0.2,0),Vector3(span,0.4,span),"9a978a")
	s.box(root,Vector3(0,0.46,0),Vector3(span*0.9,0.12,span*0.9),"8a877c")
	var story: float = (height-1.6)/(tiers+0.5)
	var y: float = 0.52
	for tier: int in tiers:
		var t: float = float(tier)/maxf(1,tiers)
		var side: float = span*lerpf(0.7,0.38,t)
		var tall: float = story*(1.5 if tier==0 else lerpf(1.0,0.82,t))
		var at := Vector3(0,y+tall/2,0)
		s.box(root,at,Vector3(side,tall,side),wall.darkened(0.05*float((tier*7+variant)%3)).to_html(false))
		# Bare brick where the plaster has fallen.
		if (tier+variant)%3==1:
			s.box(root,at+Vector3(side*0.2,-tall*0.15,side/2+0.005),Vector3(side*0.3,tall*0.3,0.02),"9a6a52")
		# A blind arch on each face; the real door below, on the south.
		for face: int in 4:
			var a: float = face*PI/2
			var door := Node3D.new()
			door.position = at+Vector3(sin(a),0,cos(a))*(side/2+0.01)-Vector3(0,tall*(0.18 if tier==0 else 0.12),0)
			door.rotation.y = a
			root.add_child(door)
			s.box(door,Vector3.ZERO,Vector3(side*0.26,tall*(0.58 if tier==0 else 0.5),0.03),"2e2a26" if tier==0 and face==0 else wall.darkened(0.3).to_html(false))
		# The eave: a corbelled band, tiles stepping in, a bell under each corner.
		var eave_y: float = y+tall
		s.box(root,Vector3(0,eave_y+0.04,0),Vector3(side+0.24,0.08,side+0.24),wall.darkened(0.15).to_html(false))
		var reach: float = side+0.7-t*0.2
		for ring: int in 3:
			s.box(root,Vector3(0,eave_y+0.14+ring*0.08,0),Vector3(reach-ring*0.22,0.08,reach-ring*0.22),String(tones[1]))
		for cx: float in [-1.0,1.0]:
			for cz: float in [-1.0,1.0]:
				var corner := Vector3(cx*reach/2,eave_y+0.2,cz*reach/2)
				s.box(root,corner,Vector3(0.14,0.12,0.14),String(tones[1]))
				s.box(root,corner+Vector3(0,-0.16,0),Vector3(0.08,0.14,0.08),"8a6a32")
		y = eave_y+0.36
	_pagoda_name(Vector3(0,0.52+story*1.5*0.86,span*0.35+0.05),span*0.32)
	# The spire: a lotus, a stack of gilt rings, a pearl.
	s.box(root,Vector3(0,y+0.1,0),Vector3(0.5,0.2,0.5),String(tones[1]))
	for ring: int in 6:
		s.box(root,Vector3(0,y+0.3+ring*0.16,0),Vector3(0.32-ring*0.03,0.1,0.32-ring*0.03),String(tones[2]))
	s.box(root,Vector3(0,y+1.3,0),Vector3(0.16,0.2,0.16),String(tones[2])+":glow")


func _pagoda_name(at: Vector3, width: float) -> void:
	if data.has("text"):
		var plate := Label3D.new()
		plate.text = TranslationServer.translate(String(data["text"]))
		plate.position = at
		plate.pixel_size = 0.006
		plate.font_size = 40
		plate.outline_size = 0
		plate.modulate = Color("3a2a1e")
		VoxelLettering.lay(plate,Vector2(width-0.06,0.28))
		s.box(root,plate.position-Vector3(0,0,0.03),Vector3(width,0.3,0.03),"d8d2c0")
		root.add_child(plate)


## Close-up reliquary towers. Measure to the tip of the jewel, with a
## taller first storey to clear the door and the stone inscription.
func _reliquary(span: float, height: float, tiers: int, tones: Array, variant: int) -> void:
	var brick := s.color(String(tones[0]))
	var clay := s.color(String(tones[1]))
	var gilt := String(tones[2]).get_slice(":",0)
	var timber := "61291e" if variant == 0 else "422d25"
	# Carved petals in the recessed waist of the stone plinth.
	s.box(root,Vector3.UP*0.10,Vector3(span,0.20,span),"837966")
	s.box(root,Vector3.UP*0.25,Vector3(span*0.96,0.10,span*0.96),"c3ac83")
	s.box(root,Vector3.UP*0.41,Vector3(span*0.84,0.22,span*0.84),"897056")
	s.box(root,Vector3.UP*0.60,Vector3(span*0.95,0.16,span*0.95),"d4bb91")
	for face: Vector3 in [Vector3.BACK,Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD]:
		var along := face.cross(Vector3.UP)
		for petal: int in range(-3,4):
			var stone := face*span*0.43 + along*span*petal*0.12
			s.box(root,stone+Vector3.UP*0.43,Vector3(span*0.078,0.18,span*0.078),"bfa27b" if petal%3 else "ae9674")
	var unit := maxf(0.62,(height-2.24)/(tiers+0.76))
	var y := 0.68
	for tier: int in tiers:
		var t := float(tier)/maxi(tiers-1,1)
		var tall := unit*(1.76 if tier == 0 else 1.0)
		var width := span*lerpf(0.80,0.42 if variant == 0 else 0.49,t)
		var reach := width+span*lerpf(0.20,0.14,t)
		var lintel := y+tall-0.27
		var wall := brick.darkened(0.05*((tier*2+variant)%3)).to_html(false)
		s.box(root,Vector3.UP*((lintel+y)*0.5),Vector3(width,lintel-y,width),wall)
		s.box(root,Vector3.UP*(y+0.05),Vector3(width+0.09,0.10,width+0.09),"986346" if variant else "b58a5f")
		s.box(root,Vector3.UP*(lintel-0.055),Vector3(width+0.24,0.11,width+0.24),timber)
		for face: Vector3 in [Vector3.BACK,Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD]:
			var along := face.cross(Vector3.UP)
			var foot := face*(width*0.5)+Vector3.UP*y
			var bay := width*0.25
			var opening := lintel-y-0.22
			var entrance := tier == 0 and face == Vector3.BACK
			if entrance:
				bay = width*0.36
				opening -= 0.24
				s.box(root,Vector3(0,lintel-0.16,(width+reach)*0.25),Vector3(span*0.37,0.34,(reach-width)*0.5),timber)
				_pagoda_name(Vector3(0,lintel-0.16,reach*0.5+0.042),span*0.34)
			var arch := foot+Vector3.UP*(0.08+opening*0.5)
			s.box(root,arch,along.abs()*bay+Vector3.UP*opening+face.abs()*0.05,"331f1b")
			s.box(root,arch+Vector3.UP*opening*0.50,along.abs()*bay*0.64+Vector3.UP*0.14+face.abs()*0.06,timber)
			if entrance:
				for side: float in [-1.0,1.0]:
					var leaf := arch+along*bay*0.225*side+face*0.035
					s.box(root,leaf,Vector3(bay*0.42,opening*0.92,0.04),"87301e")
					s.box(root,leaf-along*0.09*side+face*0.04,Vector3(0.066,0.09,0.04),gilt)
			elif (tier+variant+int(absf(face.x)))%3 == 1:
				s.window(root,arch+face*0.034,along.abs()*bay*0.66+Vector3.UP*opening*0.86+face.abs()*0.03)
				s.box(root,arch+face*0.053,along.abs()*0.036+Vector3.UP*opening+face.abs()*0.025,timber)
			else:
				s.box(root,arch+face*0.034,along.abs()*bay*0.67+Vector3.UP*opening*0.84+face.abs()*0.03,"70412a")
			# Alternating exposed brick ends in the worn render.
			if (tier+int(face.z)+variant)%2 == 0:
				s.box(root,foot+along*width*0.29+Vector3.UP*0.18,along.abs()*width*0.16+Vector3.UP*0.096+face.abs()*0.033,"a36443")
		for x: float in [-1.0,1.0]:
			for z: float in [-1.0,1.0]:
				var corner := Vector3(x,0,z)
				s.box(root,corner*(width*0.5-0.032)+Vector3.UP*((y+lintel)*0.5),Vector3(0.145,lintel-y,0.145),timber)
				s.box(root,corner*width*0.5+Vector3.UP*(lintel-0.13),Vector3(0.22,0.16,0.22),"aa5a34")
		_reliquary_eave(lintel,reach,clay,gilt,variant)
		y += tall
	# Copper parasols on a lotus throat. The wider crown has fewer, more widely spaced rings.
	for step: int in 4:
		var breadth := span*(0.46 if variant else 0.39)*(1.0-0.18*step)
		s.box(root,Vector3.UP*(y+0.045+step*0.09),Vector3(breadth,0.09,breadth),clay.to_html(false)+Shapes.GLAZED_CLAY)
	s.box(root,Vector3.UP*(y+0.87),Vector3(0.104,1.02,0.104),"825829")
	var rings := 4 if variant else 6
	for ring: int in rings:
		var breadth := 0.55-0.34*ring/rings
		s.box(root,Vector3.UP*(y+0.42+ring*0.84/rings),Vector3(breadth,0.088,breadth),gilt+":gloss")
	s.box(root,Vector3.UP*(y+1.32),Vector3(0.30,0.14,0.30),gilt)
	s.box(root,Vector3.UP*(y+1.47),Vector3(0.17,0.18,0.17),"ffdf8f:glow")


func _reliquary_eave(y: float, width: float, clay: Color, gilt: String, variant: int) -> void:
	# Each course leaves a strip of the last one in view. The top face picks
	# up the sky while the tile ends and the bell stay in the shadow below.
	var glaze := clay.to_html(false)+Shapes.GLAZED_CLAY
	var rim := clay.lightened(0.14).to_html(false)+Shapes.GLAZED_CLAY
	s.box(root,Vector3.UP*(y+0.045),Vector3(width,0.09,width),clay.darkened(0.36).to_html(false))
	s.box(root,Vector3.UP*(y+0.13),Vector3(width-0.19,0.08,width-0.19),glaze)
	s.box(root,Vector3.UP*(y+0.22),Vector3(width-0.40,0.10,width-0.40),glaze)
	for axis: Vector3 in [Vector3.BACK,Vector3.RIGHT]:
		var across := axis.cross(Vector3.UP)
		for i: int in range(-2,3):
			var tile := across*width*0.15*i+Vector3.UP*(y+0.094)
			for side: float in [-1.0,1.0]:
				s.box(root,tile+axis*side*(width*0.5-0.05),Vector3(0.128,0.058,0.128),rim)
	for x: float in [-1.0,1.0]:
		for z: float in [-1.0,1.0]:
			var ray := Vector3(x,0,z)
			var edge := ray*(width*0.5)+Vector3.UP*y
			s.box(root,edge-ray*0.10+Vector3.UP*0.17,Vector3(0.25,0.17,0.25),rim)
			s.box(root,edge+Vector3.UP*0.26,Vector3(0.14,0.12,0.14),gilt if variant else glaze)
			s.box(root,edge-ray*0.05-Vector3.UP*0.07,Vector3(0.048,0.14,0.048),"754322")
			s.box(root,edge-ray*0.05-Vector3.UP*0.18,Vector3(0.126,0.12,0.126),gilt)
			s.box(root,edge-ray*0.05-Vector3.UP*0.26,Vector3(0.042,0.06,0.042),"ca7428")

## Three courses of old green tile on the bell's beam, a pull-rope tied off
## on the right. The free tail of the rope can move without moving the bell.
func _bell_canopy(w: float, d: float, frame: String) -> void:
	var step: float = minf(d*0.16,0.263)
	s.box(root,Vector3(0,2.912,0),Vector3(w+0.19,0.092,step*5.65),frame)
	for side: int in [-1,1]:
		for row: int in 3:
			var at := Vector3(0,3.225-row*0.108,side*step*(row+0.5))
			var length: float = w+0.036+row*0.132
			s.box(root,at,Vector3(length,0.115,step*1.09),String(["33473f","3b564b","496555"][row]))
			var count: int = maxi(5,roundi(length/0.239))
			for i: int in count:
				var x: float = length*((i+0.5)/count-0.5)
				s.box(root,at+Vector3(x,0.069,0),Vector3(0.059,0.044,step*1.03),"66806b" if i%3==0 else "536e5f")
		s.box(root,Vector3(side*w*0.5,3.388,0),Vector3(0.159,0.149,0.156),"738067")
	s.box(root,Vector3(0,3.313,0),Vector3(w+0.16,0.105,0.177),"5c7562")
	var knot := Vector3(w*0.372,2.772,0.147)
	s.box(root,knot,Vector3(0.123,0.208,0.375),"947043")
	var rope := Node3D.new()
	rope.position = knot+Vector3(0,0,0.145)
	root.add_child(rope)
	s.box(rope,Vector3(0,-0.827,0),Vector3(0.056,1.656,0.056),"c49c63")
	for tie: int in 4:
		s.box(rope,Vector3(0,-1.427-tie*0.059,0),Vector3(0.116,0.055,0.109),"823328" if tie%2 else "b44827")
	for end: int in 3:
		s.tilted_box(rope,Vector3((end-1)*0.042,-1.709,0),Vector3(0.035,0.205+0.031*end,0.042),"d6ae6d",Vector3(0,0,(end-1)*0.213))
	if ambience != null:
		ambience.sway(rope,root.position.x,0.026)

## 铜钟: a great bronze bell hung from a beam on a red frame, the striking log on its ropes.
func _temple_bell(w: float, d: float) -> void:
	var frame: String = String(data.get("frame","8a3226"))
	var bronze: Array = data.get("colors",["5a5a3a","6a6844","4a4a32"])
	if data.has("cast"):
		const Chimes = preload("res://presentation/voxel/props/voxel_chimes.gd")
		Chimes.foundry(s,root,data,w,d)
		if data["cast"]=="votive":
			_bell_canopy(w,d,frame)
		return
	var bell: float = minf(w,1.4)
	for x: float in [-w/2+0.12,w/2-0.12]:
		s.box(root,Vector3(x,1.35,0),Vector3(0.18,2.7,0.18),frame)
		s.box(root,Vector3(x,0.08,0),Vector3(0.34,0.16,minf(d,0.6)),"6a5a48")
	s.box(root,Vector3(0,2.66,0),Vector3(w,0.18,0.24),frame)
	s.box(root,Vector3(0,2.45,0),Vector3(0.12,0.3,0.12),"3a3530")
	for band: int in 6:
		var r: float = lerpf(0.34,0.52,float(band)/5.0)*bell
		s.box(root,Vector3(0,2.24-band*0.24,0),Vector3(r,0.24,r),String(bronze[band%bronze.size()]))
	s.box(root,Vector3(0,0.94,0),Vector3(bell*0.56,0.06,bell*0.56),String(bronze[2]))
	for knob: int in 6:
		s.box(root,Vector3(-0.15+(knob%3)*0.15,2.0-floorf(knob/3.0)*0.18,bell*0.21),Vector3(0.05,0.05,0.04),"7a7650")
	s.tilted_box(root,Vector3(-w*0.05,1.6,bell*0.45),Vector3(0.9,0.14,0.14),"8a6a45",Vector3(0,0.1,0))
	for x: float in [-0.3,0.2]:
		s.box(root,Vector3(x,2.12,bell*0.45),Vector3(0.02,1.0,0.02),"b8a374")

## 鲜花素果 (temple1.c: 朱红色的大供桌, 上面排满了鲜花素果): a red cloth runner down the front,
## vases of fresh flowers at both ends, plates of fruit along it, red candles burning in pewter
## sticks, and a bronze censer in the middle with incense smoking.
func _offerings(w: float, d: float) -> void:
	var cloth: String = String(data.get("cloth","b23a2a"))
	s.box(root,Vector3(0,0.885,0),Vector3(w*0.4,0.01,d+0.02),cloth)
	s.box(root,Vector3(0,0.62,d/2+0.02),Vector3(w*0.4,0.5,0.015),cloth)
	s.box(root,Vector3(0,0.42,d/2+0.03),Vector3(w*0.34,0.06,0.015),"d8b04a")
	var flowers: Array = data.get("flowers",["e04a5a","f2d24a","f4f0e6","d86ab0"])
	for end: float in [-1.0,1.0]:
		var at := Vector3(end*(w/2-0.25),0.88,-d*0.15)
		if data.has("brocade"):
			_flowering_bough(at, end, flowers)
			continue
		s.box(root,at+Vector3(0,0.14,0),Vector3(0.18,0.28,0.18),"3f6f8a")
		s.box(root,at+Vector3(0,0.3,0),Vector3(0.12,0.06,0.12),"4f86a2")
		for stem: int in 7:
			var a: float = stem*TAU/7.0
			var tip := at+Vector3(cos(a)*0.14,0.5+fposmod(stem*0.37,0.2),sin(a)*0.1)
			s.box(root,tip-Vector3(0,0.12,0),Vector3(0.025,0.2,0.025),"4f7a3a")
			s.box(root,tip,Vector3(0.11,0.09,0.11),String(flowers[(stem+int(end+1.0))%flowers.size()]))
	var fruit: Array = data.get("fruit",["e8823a","f0a43a","d8503a","e8d06a"])
	if data.has("brocade"):
		var thread := String(data["brocade"])
		for i: int in 17:
			var x := w*0.022*(i-8)
			var depth := 0.095 + 0.046 * cos(i * PI * 0.5)
			s.box(root,Vector3(x,0.37-depth*0.5,d*0.5+0.023),Vector3(w*0.014,depth,0.028),thread)
			s.box(root,Vector3(x,0.62-depth,d*0.5+0.038),Vector3(w*0.024,0.047,0.012),thread)
		for side: float in [-1.0,1.0]:
			s.box(root,Vector3(side*w*0.35,0.76,d*0.5+0.004),Vector3(w*0.27,0.032,0.023),thread)
	for plate: int in 4:
		var x: float = -w*0.33+plate*w*0.22
		var at := Vector3(x,0.89,d*0.18)
		s.box(root,at,Vector3(0.36,0.03,0.36),"e8e2d2")
		for i: int in 5:
			var layer: int = 0 if i<4 else 1
			s.box(root,at+Vector3(((i%2)-0.5)*0.12*(1-layer),0.07+layer*0.1,((i/2)%2-0.5)*0.12*(1-layer)),Vector3(0.12,0.11,0.12),String(fruit[(plate+i)%fruit.size()]))
	for side: float in [-1.0,1.0]:
		var at := Vector3(side*w*0.16,0.88,-d*0.25)
		s.box(root,at+Vector3(0,0.04,0),Vector3(0.16,0.08,0.16),"9a968a")
		s.box(root,at+Vector3(0,0.18,0),Vector3(0.05,0.22,0.05),"9a968a")
		s.box(root,at+Vector3(0,0.38,0),Vector3(0.08,0.2,0.08),"c8382a")
		var flame := Node3D.new()
		flame.position = at+Vector3(0,0.5,0)
		flame.set_meta("light_fixture",true)
		root.add_child(flame)
		s.box(flame,Vector3(0,0.05,0),Vector3(0.045,0.1,0.045),"ffd88a:glow")
		if ambience != null:
			ambience.flame(flame)
	s.box(root,Vector3(0,1.0,-d*0.1),Vector3(0.42,0.24,0.36),String(data.get("bronze","8a6a3a")))
	s.box(root,Vector3(0,1.13,-d*0.1),Vector3(0.48,0.04,0.42),"a8884e")
	for stick: int in 5:
		s.box(root,Vector3((stick-2)*0.06,1.27,-d*0.1),Vector3(0.02,0.26,0.02),"8a3a2a")
		s.box(root,Vector3((stick-2)*0.06,1.41,-d*0.1),Vector3(0.03,0.03,0.03),"ff8a3a:glow")
	if ambience != null:
		ambience.smoke(root,Vector3(0,1.45,-d*0.1),String(data.get("smoke","dcd6c8")),6,0.12)
	var light := OmniLight3D.new()
	light.position = Vector3(0,1.5,d*0.4)
	light.light_color = Color("ffbe78")
	light.omni_range = float(data.get("range",4.5))
	light.set_meta("day_energy",0.5)
	light.set_meta("night_energy",1.4)
	light.set_meta("flicker",0.08)
	root.add_child(light)

## Cut branches in celadon, with the two sprays growing outwards over the rim.
func _flowering_bough(at: Vector3, side: float, colors: Array) -> void:
	s.box(root,at+Vector3.UP*0.18,Vector3(0.25,0.36,0.25),"32625b")
	s.box(root,at+Vector3.UP*0.21,Vector3(0.33,0.23,0.33),"4d9180")
	s.box(root,at+Vector3.UP*0.41,Vector3(0.17,0.13,0.17),"437065")
	s.box(root,at+Vector3.UP*0.48,Vector3(0.22,0.045,0.22),"91be9f")
	for i: int in 6:
		var stem := at + Vector3(0,0.48,0)
		for step: int in 4:
			var offset := Vector3(side*0.033*(i-2),0.09+0.045*((i+1)%3),0.042*(-1 if i%2 else 1))
			s.box(root,stem+offset*0.5,Vector3(absf(offset.x)+0.03,offset.y+0.012,0.05),"496034")
			stem += offset
			if step == 2:
				s.box(root,stem+Vector3(0,0,0.045),Vector3(0.16,0.043,0.085),"819143")
		var petal := String(colors[(i+int(side+1))%colors.size()])
		s.box(root,stem,Vector3(0.11,0.09,0.19),petal)
		s.box(root,stem,Vector3(0.19,0.11,0.09),petal)
		s.box(root,stem+Vector3.UP*0.067,Vector3(0.072,0.043,0.069),"ffdb62")


## A god in his hall (temple1.c: 一尊真武大帝的金身): a gilt figure seated on a throne on a
## stepped altar, black hair loose on his shoulders, armour over his robe, a sword upright in his
## right hand, his bare feet on a tortoise wound about by a snake (`tortoise`); a flame-shaped
## nimbus behind his head and silk hangings either side (`hangings`). `height` of the figure
## seated, `base` of the altar; colours from the data (`gold`, `robe`, `hair`, `face`, `altar`).
func _deity(w: float, d: float) -> void:
	var gold: Array = data.get("gold",["d4a23c","c38f2e","e2b856"])
	var robe: String = String(data.get("robe","9a2a22"))
	var hair: String = String(data.get("hair","1c1a1a"))
	var face: String = String(data.get("face","e0b060"))
	var stone: Array = data.get("altar",["8a3428","9a3c2c","7a2e24"])
	var h: float = float(data.get("height",2.2))
	var base: float = float(data.get("base",0.7))
	# The stepped altar, vermilion lacquer edged in gold.
	s.box(root,Vector3(0,base*0.3,0),Vector3(w,base*0.6,d),String(stone[0]))
	s.box(root,Vector3(0,base*0.8,-d*0.08),Vector3(w*0.82,base*0.4,d*0.84),String(stone[1]))
	s.box(root,Vector3(0,base*0.6,d/2),Vector3(w,0.05,0.04),String(gold[2]))
	s.box(root,Vector3(0,base,d*0.34),Vector3(w*0.82,0.05,0.04),String(gold[2]))
	var k: float = h/2.2
	var seat: float = base
	# The throne: a high back and arms in dark red and gold.
	s.box(root,Vector3(0,seat+0.35*k,-d*0.3),Vector3(w*0.62,0.7*k,d*0.3),String(stone[2]))
	s.box(root,Vector3(0,seat+1.3*k,-d*0.42),Vector3(w*0.56,1.9*k,0.12),String(stone[1]))
	s.box(root,Vector3(0,seat+2.28*k,-d*0.42),Vector3(w*0.64,0.12,0.16),String(gold[0]))
	# The nimbus: a ring of flame-tongues behind the head.
	var crown := Vector3(0,seat+1.95*k,-d*0.36)
	if data.has("mandorla"):
		_lotus_back(crown,k,gold,String(data["mandorla"]))
	else:
		for tongue: int in 9:
			var a: float = PI*0.1+tongue*PI*0.8/8.0
			s.tilted_box(root,crown+Vector3(cos(a)*0.62*k,sin(a)*0.5*k,0),Vector3(0.12*k,0.34*k,0.04),"c8502a" if tongue%3==0 else String(gold[tongue%2]),Vector3(0,0,a-PI/2))
		s.box(root,crown+Vector3(0,0,0.01),Vector3(0.9*k,0.9*k,0.03),"e8c868")
	# The figure: lap and shins, armoured chest over the robe, broad shoulders, arms.
	var front: float = d*0.05
	s.box(root,Vector3(0,seat+0.42*k,front),Vector3(0.9*k,0.36*k,0.7*k),String(gold[1]))
	for leg: float in [-1.0,1.0]:
		s.box(root,Vector3(leg*0.22*k,seat+0.3*k,front+0.36*k),Vector3(0.28*k,0.42*k,0.24*k),String(gold[1]))
		s.box(root,Vector3(leg*0.22*k,seat+0.06*k,front+0.46*k),Vector3(0.22*k,0.1*k,0.3*k),face)
	s.box(root,Vector3(0,seat+0.5*k,front+0.36*k),Vector3(0.36*k,0.4*k,0.06),robe)
	s.box(root,Vector3(0,seat+1.0*k,-d*0.1),Vector3(0.82*k,0.72*k,0.5*k),String(gold[0]))
	s.box(root,Vector3(0,seat+1.0*k,-d*0.1+0.26*k),Vector3(0.5*k,0.5*k,0.02),String(gold[2]))
	s.box(root,Vector3(0,seat+0.7*k,-d*0.1+0.27*k),Vector3(0.84*k,0.1*k,0.03),robe)
	for shoulder: float in [-1.0,1.0]:
		s.box(root,Vector3(shoulder*0.5*k,seat+1.28*k,-d*0.1),Vector3(0.3*k,0.2*k,0.42*k),String(gold[2]))
		s.box(root,Vector3(shoulder*0.52*k,seat+0.96*k,-d*0.02),Vector3(0.2*k,0.5*k,0.24*k),String(gold[0]))
	# Left hand resting on the knee, the right raising the sword.
	s.box(root,Vector3(-0.36*k,seat+0.66*k,front+0.24*k),Vector3(0.16*k,0.14*k,0.18*k),face)
	s.box(root,Vector3(0.44*k,seat+0.8*k,front+0.16*k),Vector3(0.16*k,0.16*k,0.18*k),face)
	s.box(root,Vector3(0.44*k,seat+1.4*k,front+0.16*k),Vector3(0.06*k,1.1*k,0.03),"c8ccc8")
	s.box(root,Vector3(0.44*k,seat+0.9*k,front+0.16*k),Vector3(0.24*k,0.05*k,0.08*k),String(gold[2]))
	# Head, a full face, loose black hair falling to the shoulders, a small gold crown.
	var head := Vector3(0,seat+1.62*k,-d*0.08)
	s.box(root,head,Vector3(0.42*k,0.46*k,0.4*k),face)
	s.box(root,head+Vector3(0,0.2*k,-0.04*k),Vector3(0.48*k,0.16*k,0.44*k),hair)
	s.box(root,head+Vector3(0,-0.1*k,-0.12*k),Vector3(0.52*k,0.6*k,0.2*k),hair)
	for side: float in [-1.0,1.0]:
		s.box(root,head+Vector3(side*0.24*k,-0.28*k,-0.02*k),Vector3(0.08*k,0.5*k,0.2*k),hair)
	s.box(root,head+Vector3(0,0.32*k,0),Vector3(0.22*k,0.1*k,0.2*k),String(gold[2]))
	if data.get("armour",false):
		# altar.c: 火龙将军高大威武的神像 — a general: a helmet with a red plume over the crown,
		# plates of gilt scale over the chest and shoulders, a halberd in the raised hand.
		s.box(root,head+Vector3(0,0.3*k,-0.02*k),Vector3(0.5*k,0.2*k,0.46*k),String(gold[0]))
		s.box(root,head+Vector3(0,0.48*k,0),Vector3(0.12*k,0.3*k,0.12*k),String(gold[2]))
		s.box(root,head+Vector3(0,0.7*k,0),Vector3(0.1*k,0.3*k,0.1*k),"c8382a")
		for row: int in 4:
			s.box(root,Vector3(0,seat+0.78*k+row*0.14*k,-d*0.1+0.27*k),Vector3(0.76*k,0.06*k,0.03),String(gold[2]) if row%2 else String(gold[1]))
		for shoulder: float in [-1.0,1.0]:
			s.box(root,Vector3(shoulder*0.56*k,seat+1.36*k,-d*0.1),Vector3(0.24*k,0.12*k,0.46*k),String(gold[2]))
		s.box(root,Vector3(0.44*k,seat+1.9*k,front+0.16*k),Vector3(0.14*k,0.3*k,0.03),"c8ccc8")
	if data.has("mandorla"):
		# Crown pins, beard and layered pauldrons framing the face.
		for side: float in [-1.0,1.0]:
			s.box(root,head+Vector3(side*0.094,0.038,0.212)*k,Vector3(0.13,0.048,0.04)*k,hair)
			s.box(root,head+Vector3(side*0.096,-0.029,0.208)*k,Vector3(0.059,0.038,0.025)*k,"50281a")
			s.box(root,head+Vector3(side*0.115,0.39,0)*k,Vector3(0.056,0.18,0.12)*k,String(gold[0]))
			for row: int in 3:
				var edge := head+Vector3(side*(0.51+row*0.045),-0.28-row*0.095,0)*k
				s.box(root,edge,Vector3(0.32,0.105,0.5)*k,String(gold[row]))
				s.box(root,edge+Vector3(0,0,0.265*k),Vector3(0.16,0.054,0.04)*k,robe)
		for lock: int in 5:
			var length := 0.35-absf(lock-2)*0.095
			s.box(root,head+Vector3((lock-2)*0.066,-0.14-length*0.5,0.254)*k,Vector3(0.067,length,0.16)*k,hair)
		s.box(root,head+Vector3(0,-0.074,0.232)*k,Vector3(0.063,0.1,0.08)*k,String(gold[2]))
		s.box(root,head+Vector3(0,0.317,0.095)*k,Vector3(0.111,0.136,0.056)*k,robe)
		s.box(root,Vector3(0,seat+0.69*k,-d*0.1+0.312*k),Vector3(0.18,0.15,0.055)*k,String(gold[2]))
	else:
		s.box(root,head+Vector3(0,-0.04*k,0.205*k),Vector3(0.22*k,0.03,0.01),"3a2a20")
		s.box(root,head+Vector3(0,-0.2*k,0.205*k),Vector3(0.14*k,0.03,0.01),"7a3a2a")
	if data.get("tortoise",true):
		# On the lower step, in front of the upper tier.
		var at := Vector3(0,base*0.6+0.08*k,d*0.42)
		s.box(root,at,Vector3(0.6*k,0.16*k,0.4*k),"4a5a3a")
		s.box(root,at+Vector3(0,0.1*k,0),Vector3(0.44*k,0.08*k,0.3*k),"5f6e48")
		s.box(root,at+Vector3(0.36*k,0.02,0.04*k),Vector3(0.14*k,0.1*k,0.12*k),"4a5a3a")
		for coil: int in 6:
			var a: float = coil*TAU/6.0
			s.box(root,at+Vector3(cos(a)*0.34*k,0.12*k+coil*0.012,sin(a)*0.24*k),Vector3(0.14*k,0.07*k,0.1*k),"2f3a2a")
		s.box(root,at+Vector3(-0.38*k,0.24*k,0.12*k),Vector3(0.08*k,0.08*k,0.1*k),"2f3a2a")
	if data.get("hangings",true):
		var silk: Array = data.get("silk",["d8a83a","c8902a","b8382a"])
		for side: float in [-1.0,1.0]:
			var hang := Node3D.new()
			hang.position = Vector3(side*w*0.46,seat+2.5*k,-d*0.2)
			root.add_child(hang)
			s.box(hang,Vector3(0,-0.9*k,0),Vector3(0.16,1.8*k,0.05),String(silk[0]))
			s.box(hang,Vector3(0,-1.82*k,0),Vector3(0.18,0.1,0.06),String(silk[2]))
			s.box(hang,Vector3(0,0.02,0),Vector3(0.24,0.08,0.08),String(silk[1]))
			if ambience != null:
				ambience.sway(hang,side*0.9,0.05)
	var glow := OmniLight3D.new()
	glow.position = Vector3(0,seat+1.4*k,d*0.9)
	glow.light_color = Color("ffd290")
	glow.omni_range = float(data.get("range",5.0))
	glow.set_meta("day_energy",0.35)
	glow.set_meta("night_energy",0.9)
	root.add_child(glow)

## Stepped lacquer aureole, gilt edge over overlapping enamel petals.
func _lotus_back(at: Vector3, k: float, gold: Array, enamel: String) -> void:
	for rib: int in range(-9,10):
		var edge := absi(rib)
		var peak := 1.25 - floorf(edge*0.66)*0.12 - (0.15 if edge%2 else 0.0)
		var x := rib*0.12
		var foot := -1.26 + 0.085*edge
		s.box(root,at+Vector3(x,(peak+foot)*0.5,0.04)*k,Vector3(0.12,peak-foot,0.115)*k,String(gold[0]))
		s.box(root,at+Vector3(x,(peak+foot)*0.5,0.116)*k,Vector3(0.112,peak-foot-0.14,0.056)*k,enamel)
		var arc := floorf(9.0*sqrt(1.0-pow(edge*0.1,2.0)))*0.091
		s.box(root,at+Vector3(x,arc,0.15)*k,Vector3(0.12,0.083,0.054)*k,String(gold[2]))
		if edge%2 == 0:
			s.box(root,at+Vector3(x,peak+0.062,0.04)*k,Vector3(0.063,0.13,0.061)*k,"ffcf6d")


## 牌位 (temple2.c: 剑的两旁陪祀著历代掌门人的牌位): a lacquered stand of three steps, on each a
## row of spirit tablets, red with gold edges and a gilt inscription, their heights uneven, a
## lamp of everlasting oil before them.
func _spirit_tablets(w: float, d: float) -> void:
	var lacquer: Array = data.get("stand",["3a2420","4a2c24","2e1e1a"])
	var tablet: Array = data.get("tablets",["8a2a22","9a3428","7a241e","5a2a22"])
	var count: int = int(data.get("count",4))
	for step: int in 3:
		var y: float = 0.3+step*0.32
		var z: float = d*0.3-step*d*0.28
		s.box(root,Vector3(0,y/2,z),Vector3(w,y,d*0.3),String(lacquer[step%lacquer.size()]))
		var row: int = count-step%2
		if data.has("votive"):
			s.box(root,Vector3(0,y-0.045,z+d*0.15),Vector3(w,0.045,0.04),"aa6c34")
		for i: int in row:
			var x: float = -w*0.4+(i+0.5)*w*0.8/row
			var th: float = 0.46+fposmod(i*0.29+step*0.41,0.2)
			s.box(root,Vector3(x,y+0.04,z),Vector3(0.18,0.08,0.12),"2a1c18")
			s.box(root,Vector3(x,y+0.08+th/2,z),Vector3(0.14,th,0.04),String(tablet[(i+step)%tablet.size()]))
			s.box(root,Vector3(x,y+0.1+th,z),Vector3(0.18,0.05,0.06),"c8a24a")
			s.box(root,Vector3(x,y+0.08+th*0.5,z+0.022),Vector3(0.03,th*0.7,0.005),"d8b45a")
			if data.has("votive"):
				s.box(root,Vector3(x,y+0.149+th,z),Vector3(0.1,0.05,0.06),"e6b871")
				s.box(root,Vector3(x,y+0.095,z),Vector3(0.29,0.047,0.19),"733822")
				s.box(root,Vector3(x,y+0.08+th*0.86,z+0.03),Vector3(0.076,0.063,0.019),"ffbd4e")
	if data.has("votive"):
		for side: float in [-1.0,1.0]:
			_candles(Vector3(side*w*0.425,0.3,d*0.373),1,false)
		var oil := OmniLight3D.new()
		oil.position = Vector3(0,1.1,d*0.46)
		oil.light_color = Color(String(data["votive"]))
		oil.omni_range = minf(w,3.1)
		oil.set_meta("day_energy",0.58)
		oil.set_meta("night_energy",1.17)
		oil.set_meta("flicker",0.044)
		root.add_child(oil)
	s.box(root,Vector3(0,0.34,d*0.4),Vector3(0.16,0.08,0.16),"8a7a5a")
	var flame := Node3D.new()
	flame.position = Vector3(0,0.42,d*0.4)
	flame.set_meta("light_fixture",true)
	root.add_child(flame)
	s.box(flame,Vector3(0,0.03,0),Vector3(0.035,0.06,0.035),"ffcf7a:glow")
	if ambience != null:
		ambience.flame(flame)

## 宝剑 (temple2.c: 当年张天师收妖伏魔时所用的宝剑): a narrow table under a yellow cloth, on
## it a carved stand holding the sheathed sword level on its two rests, a red tassel hanging
## from the hilt, the seven stars inlaid on the scabbard.
func _sword_stand(w: float, d: float) -> void:
	var wood: String = String(data.get("wood","3e2620"))
	var cloth: String = String(data.get("cloth","d8b03a"))
	s.box(root,Vector3(0,0.86,0),Vector3(w,0.1,d),wood)
	for x: float in [-w/2+0.08,w/2-0.08]:
		for z: float in [-d/2+0.08,d/2-0.08]:
			s.box(root,Vector3(x,0.42,z),Vector3(0.09,0.84,0.09),wood)
	s.box(root,Vector3(0,0.915,0),Vector3(w+0.02,0.01,d*0.8),cloth)
	s.box(root,Vector3(0,0.7,d/2+0.01),Vector3(w*0.8,0.42,0.012),cloth)
	s.box(root,Vector3(0,0.96,0),Vector3(w*0.7,0.08,0.3),"5a3428")
	for rest: float in [-1.0,1.0]:
		s.box(root,Vector3(rest*w*0.22,1.08,0),Vector3(0.08,0.2,0.16),"5a3428")
		s.box(root,Vector3(rest*w*0.22,1.2,0),Vector3(0.1,0.06,0.2),"c8a24a")
	var blade := Vector3(0,1.26,0)
	if data.has("enamel"):
		# The seven stars follow the ridge of the scabbard, visible from above.
		var enamel := String(data["enamel"])
		s.box(root,blade,Vector3(w*0.65,0.136,0.176),enamel)
		for band: float in [-0.31,-0.21,0.21,0.31]:
			s.box(root,blade+Vector3(w*band,0,0),Vector3(0.065,0.158,0.198),"e5bb65")
		s.box(root,blade+Vector3(w*0.334,0,0),Vector3(0.09,0.288,0.27),"c8a24a")
		s.box(root,blade+Vector3(w*0.42,0,0),Vector3(w*0.16,0.098,0.115),"752621")
		for ring: int in 5:
			s.box(root,blade+Vector3(w*(0.366+ring*0.032),0,0),Vector3(0.034,0.108,0.132),"e1b35d")
		var stars: Array[float] = [-0.04,0.047,0.047,-0.04,0.0,0.047,0.047]
		for star: int in stars.size():
			s.box(root,blade+Vector3((star-3)*w*0.054,0.08,stars[star]),Vector3(0.045,0.026,0.045),"fae2a8:glow")
		for side: float in [-1.0,1.0]:
			s.box(root,Vector3(side*w*0.37,0.673,d*0.5+0.024),Vector3(0.034,0.358,0.019),enamel)
		s.box(root,Vector3(0,0.522,d*0.5+0.024),Vector3(w*0.74,0.026,0.019),"ffe38e")
	else:
		s.box(root,blade,Vector3(w*0.62,0.07,0.08),"2a2a30")
		s.box(root,blade+Vector3(w*0.33,0,0),Vector3(0.08,0.16,0.14),"c8a24a")
		s.box(root,blade+Vector3(w*0.41,0,0),Vector3(0.18,0.06,0.06),"5a2a22")
		s.box(root,blade-Vector3(w*0.31,0,0),Vector3(0.06,0.09,0.1),"c8a24a")
		for star: int in 7:
			s.box(root,blade+Vector3(-w*0.22+star*0.09,0.04,sin(star*1.9)*0.02),Vector3(0.025,0.01,0.025),"e8d07a")
	var tassel := Node3D.new()
	tassel.position = blade+Vector3(w*0.5,0,0)
	root.add_child(tassel)
	s.box(tassel,Vector3(0,-0.16,0),Vector3(0.05,0.3,0.05),"b8302a")
	if ambience != null:
		ambience.sway(tassel,0.7,0.06)

## 经案 (book_room2.c: 一张覆著红布的桌子, 桌上整齐地放著茅山的镇教秘籍): a long table under a red
## cloth hanging to the floor, the sacred books laid on it in neat stacks, bound in blue and
## yellow, a brass lamp and a little incense burner beside them.
func _scripture_table(w: float, d: float) -> void:
	if data.has("volume"):
		_reading_table(w,d)
		return
	var cloth: String = String(data.get("cloth","a8302a"))
	s.box(root,Vector3(0,0.42,0),Vector3(w,0.84,d),String(data.get("wood","4a2c22")))
	s.box(root,Vector3(0,0.86,0),Vector3(w+0.04,0.04,d+0.04),cloth)
	s.box(root,Vector3(0,0.44,d/2+0.03),Vector3(w+0.04,0.84,0.02),cloth)
	s.box(root,Vector3(0,0.1,d/2+0.04),Vector3(w+0.04,0.06,0.02),"d8b04a")
	var covers: Array = data.get("covers",["2f4a7a","c8a03a","3a5a8a","b89030"])
	var silk: bool = data.get("silk",false)
	if silk:
		# Silk panels alternate with brass knots and short tassels below the hem.
		var panels := maxi(2,roundi(w/0.52))
		for i: int in panels:
			var at := Vector3((i-(panels-1)*0.5)*w/panels,0.46,d/2+0.055)
			s.box(root,at,Vector3(w/panels*0.92,0.65,0.02),"ad2717" if i%2 else "931917")
			s.box(root,at,Vector3(0.039,0.75,0.053),"692321")
			s.box(root,at+Vector3(0,0,0.038),Vector3(0.16,0.078,0.034),"e8b658")
			s.box(root,at+Vector3(0,0,0.064),Vector3(0.074,0.163,0.032),"fcc767")
			s.box(root,at+Vector3(0,-0.308,0.038),Vector3(0.068,0.24,0.05),"dfa846")
	var stacks: int = maxi(2,floori(w/0.5))
	for stack: int in stacks:
		var x: float = -w*0.38+stack*w*0.76/maxf(1,stacks-1)
		for book: int in 2+stack%3:
			s.box(root,Vector3(x,0.92+book*0.07,0),Vector3(0.34,0.06,0.46),String(covers[(stack+book)%covers.size()]))
			s.box(root,Vector3(x+0.172,0.92+book*0.07,0),Vector3(0.01,0.05,0.44),"e8e0c8")
		if silk:
			var top := Vector3(x,0.961+(1+stack%3)*0.07,0)
			s.box(root,top+Vector3(0.07,0,-0.03),Vector3(0.094,0.023,0.29),"ffe1a3")
			for stitch: int in 3:
				s.box(root,top+Vector3(-0.13,0,(stitch-1)*0.141),Vector3(0.081,0.021,0.032),"edc06c")
	_candles(Vector3(-w/2+0.2,0.88,-d*0.25),1)
	# 木鱼 (`fish`): the wooden fish and its beater, for the chanting.
	if data.get("fish",false):
		s.box(root,Vector3(-w*0.18,0.98,d*0.22),Vector3(0.3,0.2,0.26),"a8442a")
		s.box(root,Vector3(-w*0.18,1.06,d*0.22),Vector3(0.18,0.06,0.2),"b8562e")
		s.tilted_box(root,Vector3(-w*0.05,0.92,d*0.3),Vector3(0.04,0.03,0.3),"7a5a3a",Vector3(0,0.6,0))
	s.box(root,Vector3(w/2-0.2,0.94,-d*0.2),Vector3(0.16,0.12,0.16),"7a6040")
	if ambience != null:
		ambience.smoke(root,Vector3(w/2-0.2,1.02,-d*0.2),"d8d2c4",3,0.08)

## A single volume, displayed on an ebony reading table with a narrow silk
## runner. Each state belongs to the furnishing, including the two lamps.
func _reading_table(w: float, d: float) -> void:
	var state: String = data["volume"]
	var wood: String = data.get("wood","1d1919")
	var gilt := "b48353"
	var table := Node3D.new()
	root.add_child(table)
	var fallen: bool = state=="overturned"
	if fallen:
		table.rotation.x = PI
		table.position.y = 1.02
	s.box(table,Vector3(0,0.925,0),Vector3(w,0.15,d),wood)
	s.box(table,Vector3(0,0.815,0),Vector3(w*0.94,0.11,d*0.84),"402a24")
	s.box(table,Vector3(0,0.871,0),Vector3(w*0.98,0.034,d*0.95),gilt)
	for side: float in [-1,1]:
		var x := w*0.406*side
		s.box(table,Vector3(x,0.126,0),Vector3(0.16,0.09,d*0.83),"47312a")
		for end: float in [-1,1]:
			var z := d*0.35*end
			s.box(table,Vector3(x,0.39,z),Vector3(0.13,0.78,0.14),wood)
			s.box(table,Vector3(x,0.057,z),Vector3(0.18,0.074,0.18),gilt)
			s.tilted_box(table,Vector3(x-side*0.143,0.647,z),Vector3(0.126,0.47,0.112),"654335",Vector3(0,0,side*0.83))
		s.box(table,Vector3(x*1.21,0.988,0),Vector3(0.074,0.076,d),"584035")
	if fallen:
		return
	var cover: String = data.get("cloth","4c2125")
	s.box(table,Vector3(0,1.014,0),Vector3(w*0.55,0.028,d),cover)
	s.box(table,Vector3(0,0.754,0.5*d),Vector3(w*0.55,0.541,0.034),cover)
	for side: float in [-1,1]:
		var x := w*side*0.252
		s.box(table,Vector3(x,1.033,0),Vector3(0.039,0.012,d),gilt)
		s.box(table,Vector3(x,0.757,0.527*d),Vector3(0.039,0.54,0.033),gilt)
		s.tilted_box(table,Vector3(0.72*x,0.664,0.55*d),Vector3(0.153,0.153,0.026),gilt,Vector3(0,0,PI/4))
		if state=="open":
			var stem := Vector3(side*w*0.395,1.02,0)
			s.box(table,stem,Vector3(0.35,0.072,0.35),gilt)
			s.box(table,stem+Vector3.UP*0.22,Vector3(0.093,0.4,0.093),"674932")
			s.box(table,stem+Vector3.UP*0.426,Vector3(0.334,0.068,0.334),gilt)
			_candles(stem+Vector3.UP*0.466,2 if side>0 else 3)
	if state=="bare":
		return
	var covers: Array = data.get("covers",["161519"])
	var leather: String = covers[0]
	var width := w*0.2
	var depth := d*0.78
	if state=="closed":
		s.box(table,Vector3(0,1.103,0),Vector3(width,0.14,depth),leather)
		s.box(table,Vector3(0,1.109,0),Vector3(width+0.01,0.064,depth+0.014),"b49c75")
		s.box(table,Vector3(-width*0.439,1.111,0),Vector3(width*0.162,0.166,depth+0.022),"3a2520")
		s.box(table,Vector3(width*0.248,1.187,0),Vector3(width*0.217,0.031,depth*0.74),gilt)
		return
	var rng := Shapes.spot_rng(root.position)
	for side: float in [-1,1]:
		var page := Node3D.new()
		table.add_child(page)
		page.position.y = 1.064
		page.rotation.z = side*0.108
		var leaf := Vector3(width*0.5*side,0,0)
		s.box(page,leaf,Vector3(width,0.058,depth),leather)
		s.box(page,leaf+Vector3.UP*0.064,Vector3(width*0.875,0.081,depth*0.864),"dbc69a")
		for col: int in 5:
			for line: int in rng.randi_range(3,5):
				var at := Vector3((col+0.83)*width*side/5.6,0.111,(line-2)*depth*0.149)
				var ink: String = "ad151e:glow" if rng.randf()<0.16 else "591923"
				for stroke: int in rng.randi_range(2,4):
					var mark := at+Vector3(rng.randf_range(-0.033,0.033),stroke*0.003,rng.randf_range(-0.037,0.037))
					var angle := rng.randf_range(-0.49,0.49)+(PI/2 if stroke%2 else 0.0)
					s.tilted_box(page,mark,Vector3(width*rng.randf_range(0.036,0.11),0.011,0.019),ink,Vector3(0,angle,0))
		s.box(page,leaf+Vector3(0.452*width*side,0.042,0),Vector3(0.027,0.053,depth*0.97),"151015")
		s.box(page,leaf+Vector3(0.0,0.113,-depth*0.376),Vector3(width*0.794,0.01,0.013),"77171b")
	s.box(table,Vector3(0,1.115,0),Vector3(0.047,0.116,depth+0.12),"961618")
