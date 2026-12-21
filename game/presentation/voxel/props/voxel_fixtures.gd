extends RefCounted

## Fittings and decor that block nothing (lamps, windows, rugs, signs, stairs) or that the
## street layout places (boards, stone lions, flagpoles). Same materials and batching.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const Textiles = preload("res://presentation/voxel/props/voxel_textiles.gd")
const PaperWindow = preload("res://presentation/voxel/props/voxel_paper_window.gd")
const FoldingStair = preload("res://presentation/voxel/props/voxel_folding_stair.gd")
const StrawCover = preload("res://presentation/voxel/props/voxel_straw_cover.gd")
const CofferBay = preload("res://presentation/voxel/props/voxel_coffer_bay.gd")
const CliffDoors = preload("res://presentation/voxel/props/voxel_cliff_doors.gd")
var stairs: Dictionary[StringName, FoldingStair] = {}
var covers: Dictionary[StringName, StrawCover] = {}
var lessons: Dictionary[StringName, Array] = {}
var s: Shapes
var root: Node3D
var ambience: VoxelAmbience
## Named points where a lantern string can be tied, from the actual posts.
var ties: Dictionary[String, Array] = {}

## Gaps between the narrow folds let the water show through. The
## selvedge and bronze weights move with the silk, from the same pivot.
func _pleats(w: float, height: float, colors: Array, trim: String) -> void:
	var count := ceili(w / 0.22)
	var step := w / count
	var folds := Shapes.spot_rng(root.position, 472)
	for i: int in count:
		var x := (i + 0.5) * step - w * 0.5
		var gap := smoothstep(0.0, 0.38, absf(x) / w)
		var length := height * (folds.randf_range(0.91, 0.99) - (1.0 - gap) * 0.27)
		var strip := Node3D.new()
		strip.position = Vector3(x, height, 0.037 * sin(i * 1.58))
		root.add_child(strip)
		var span := step * (0.48 + gap * 0.39)
		var mid := Vector3(0, -length * 0.5, 0)
		s.box(strip, mid, Vector3(span, length, 0.021), colors[i % colors.size()])
		s.box(strip, mid + Vector3(span * 0.32, 0, 0.018), Vector3(span * 0.18, length, 0.026), colors[-1])
		s.box(strip, Vector3(0, 0.043, 0), Vector3(0.07, 0.19, 0.137), trim)
		var hem := Vector3(0, -length, 0)
		s.box(strip, hem, Vector3(span, 0.044, 0.039), trim)
		s.box(strip, hem + Vector3.UP * 0.123, Vector3(span, 0.027, 0.034), trim)
		if i % 3 == 1:
			s.box(strip, hem - Vector3.UP * 0.093, Vector3(0.038, 0.165, 0.038), trim)
			s.box(strip, hem - Vector3.UP * 0.185, Vector3(0.075, 0.096, 0.075), colors[-1])
		if ambience != null:
			ambience.sway(strip, i * 0.45 + folds.randf_range(-0.34, 0.34), folds.randf_range(0.041, 0.083))


func draw(shapes: Shapes, parent: Node3D, data: Dictionary, w: float, d: float) -> bool:
	s = shapes
	root = parent
	match String(data["kind"]):
		"wind_screen":
			_transom(w,data)
		"curtain":
			s.box(root,Vector3(0,2.85,0),Vector3(w,0.12,0.12),"77583b")
			for side: float in [-1,1]:
				for fold: int in 4:
					s.box(root,Vector3(side*(w*0.34+fold*w*0.033),1.58,0.045*(fold%2)),Vector3(w*0.05,2.42,0.06),"465e80" if fold%2 else "5a7295")
				s.box(root,Vector3(side*w*0.39,1.40,0.08),Vector3(w*0.20,0.08,0.05),"b1a477")
			if data.has("text"):
				var label := Label3D.new()
				label.text = tr(String(data["text"]))
				label.position = Vector3(0,2.55,0.08)
				label.font_size = 32
				label.pixel_size = 0.005
				label.modulate = Color("d3c49c")
				root.add_child(label)
		"closed_door":
			# `ajar`: the leaf swung part way in on its hinge, the room dark beyond.
			var leaf: Node3D = root
			if data.get("ajar",false):
				s.box(root,Vector3(0,1.35,-0.04),Vector3(w,2.7,0.04),"1e1a16")
				leaf = Node3D.new()
				leaf.position = Vector3(-w/2,0,0)
				leaf.rotation.y = -float(data.get("ajar_angle",0.6))
				root.add_child(leaf)
				leaf.translate_object_local(Vector3(w/2,0,0))
			# `color`: the leaf's (逆灵宫's black doors), its boards a shade lighter; `trim`: the rails.
			var leaf_tone: String = String(data.get("color","6b4d38"))
			var board_tone: String = Color(leaf_tone).lightened(0.15).to_html(false) if data.has("color") else "906d49"
			s.box(leaf,Vector3(0,1.35,0),Vector3(w,2.7,0.12),leaf_tone)
			for i: int in 6:
				s.box(leaf,Vector3(-w*0.42+i*w*0.168,1.35,0.08),Vector3(w*0.15,2.56,0.08),board_tone)
			for y: float in [0.4,2.2]:
				s.box(leaf,Vector3(0,y,0.14),Vector3(w*0.94,0.13,0.06),String(data.get("trim","634b35")))
			for x: float in [-0.12,0.12]:
				s.box(leaf,Vector3(x,1.2,0.17),Vector3(0.10,0.17,0.08),"ac9767")
			if data.has("oiled"):
				_oiled_gate(leaf,w,String(data["oiled"]))
		"great_shield":
			# 铁盾会's great shields (native:fanfang/bazaar_north): taller than a man, oblong, bent
			# into half a drum; leather over wood, an iron rim and rings of rivets, a spread eagle
			# painted on the face with half its gilt gone to the red beneath, the foot driven deep
			# into the ground. `colors`: face, gilt, rim, leather; `height`, `width` (units).
			var tones: Array = data.get("colors",["8a2a22","c8a040","3e3a36","6a4a32"])
			var face: String = String(tones[0])
			var gilt: String = String(tones[1])
			var rim: String = String(tones[2])
			var height: float = float(data.get("height",2.3))
			var width: float = float(data.get("width",1.1))
			var bottom: float = -0.12
			var slats: int = 7
			for i: int in slats:
				var u: float = (i+0.5)/slats-0.5
				var bend: float = -u*u*0.9
				var slat_tone: String = face if i%3 != 1 else Color(face).darkened(0.08).to_html(false)
				s.tilted_box(root,Vector3(u*width,bottom+height/2,bend),Vector3(width/slats+0.015,height,0.07),slat_tone,Vector3(0,-u*1.6,0))
				for y: float in [bottom+0.06,bottom+height-0.06]:
					s.tilted_box(root,Vector3(u*width,y,bend+0.03),Vector3(width/slats+0.02,0.08,0.05),rim,Vector3(0,-u*1.6,0))
			for side: float in [-1.0,1.0]:
				s.box(root,Vector3(side*width/2,bottom+height/2,-0.23),Vector3(0.06,height,0.08),rim)
				for r: int in 7:
					s.box(root,Vector3(side*(width/2-0.08),bottom+0.2+r*(height-0.4)/6,-0.15),Vector3(0.05,0.05,0.04),"2a2826")
			# The boss, and the eagle round it: wings spread, the right one's gilt half flaked off;
			# `wings` "folded" (师娘彩蛋 番坊 T3: the tenth shield on the 海崖 repainted) draws them shut
			# along its sides instead.
			var mid: float = bottom+height*0.56
			s.box(root,Vector3(0,mid,0.06),Vector3(0.26,0.26,0.08),rim)
			s.box(root,Vector3(0,mid+0.42,0.05),Vector3(0.1,0.12,0.03),gilt)
			s.box(root,Vector3(0,mid+0.26,0.05),Vector3(0.16,0.22,0.03),gilt)
			s.box(root,Vector3(0,mid-0.3,0.05),Vector3(0.18,0.28,0.03),gilt)
			if String(data.get("wings","spread")) == "folded":
				for side: float in [-1.0,1.0]:
					s.tilted_box(root,Vector3(side*0.16,mid-0.1,0.05),Vector3(0.13,0.62,0.03),gilt,Vector3(0,0,side*0.12))
					s.box(root,Vector3(side*0.2,mid-0.46,0.04),Vector3(0.08,0.16,0.03),gilt)
			else:
				s.tilted_box(root,Vector3(-0.26,mid+0.18,0.02),Vector3(0.42,0.1,0.03),gilt,Vector3(0,0.4,0.55))
				s.tilted_box(root,Vector3(-0.28,mid+0.02,0.02),Vector3(0.36,0.08,0.03),gilt,Vector3(0,0.4,0.35))
				s.tilted_box(root,Vector3(0.24,mid+0.18,0.02),Vector3(0.24,0.1,0.03),gilt,Vector3(0,-0.4,-0.55))
				s.box(root,Vector3(0.34,mid+0.3,0.0),Vector3(0.06,0.05,0.03),gilt)
				s.box(root,Vector3(0.3,mid-0.02,0.0),Vector3(0.08,0.06,0.03),Color(face).darkened(0.25).to_html(false))
			# `cracked`: a split from rim to foot, bound across with leather straps (莉维娅's husband's).
			if bool(data.get("cracked",false)):
				var split: String = Color(face).darkened(0.55).to_html(false)
				for y: int in 6:
					s.box(root,Vector3(0.05+sin(y*1.7)*0.05,bottom+0.12+y*(height-0.24)/5.0,0.07),Vector3(0.035,(height-0.24)/5.0+0.02,0.03),split)
				for y: float in [0.3,0.7]:
					s.box(root,Vector3(0.06,bottom+height*y,0.08),Vector3(width*0.5,0.06,0.03),String(tones[3]))
			# The leather showing at the scuffed foot, earth heaped where it is driven in.
			s.box(root,Vector3(0,bottom+0.2,0.0),Vector3(width*0.7,0.18,0.05),String(tones[3]))
			s.box(root,Vector3(0,0.02,0.05),Vector3(width*0.9,0.08,0.4),"6a5a44")
		"dark_altar":
			# 黑石坛 (native:niling/altar, 逆灵宫 C): a two-tiered dais of black stone, worn bright on
			# top, bone chips in its foot's cracks, and on it a black flame — tongues that give no
			# light of their own but a cold violet, flickering (`flame`, `tip`, `glow`), with the
			# dim light below it (`range`, `energy`).
			var stone: Array = data.get("colors",["141212","1e1a1a","0e0c0c","2a2626"])
			var flame_color: String = String(data.get("flame","1a0c24"))
			var tip: String = String(data.get("tip","5a3a8a"))
			s.box(root,Vector3(0,0.3,0),Vector3(w,0.6,d),String(stone[0]))
			for i: int in 6:
				s.box(root,Vector3(-w/2+0.1+i*w/6+w/12,0.3,d/2+0.01),Vector3(w/6-0.04,0.56,0.02),String(stone[(i%2)+1]))
			s.box(root,Vector3(0,0.8,0),Vector3(w*0.76,0.4,d*0.76),String(stone[1]))
			s.box(root,Vector3(0,1.02,0),Vector3(w*0.8,0.06,d*0.8),String(stone[3]))
			s.box(root,Vector3(0,1.06,0),Vector3(w*0.6,0.03,d*0.6),"3a3634")
			for chip: int in 7:
				s.box(root,Vector3(sin(chip*2.3)*w*0.42,0.05+(chip%2)*0.03,cos(chip*1.7)*d*0.42),Vector3(0.1,0.05,0.07),"c8c0a8")
			for tongue: int in 5:
				var flame := Node3D.new()
				flame.position = Vector3(sin(tongue*1.9)*w*0.18,1.08,cos(tongue*2.6)*d*0.18)
				flame.set_meta("light_fixture",true)
				root.add_child(flame)
				var h: float = 0.9+(tongue%3)*0.35
				s.box(flame,Vector3(0,h*0.3,0),Vector3(0.3,h*0.6,0.3),flame_color+":glow")
				s.box(flame,Vector3(0,h*0.66,0),Vector3(0.18,h*0.5,0.18),tip+":glow")
				s.box(flame,Vector3(0,h*0.95,0),Vector3(0.08,h*0.2,0.08),"8a6ab0:glow")
				if ambience != null:
					ambience.flame(flame)
			var light := OmniLight3D.new()
			light.position = Vector3(0,2.0,0)
			light.light_color = Color(String(data.get("glow","6a4a9a")))
			light.omni_range = float(data.get("range",7.0))
			light.set_meta("day_energy",float(data.get("energy",1.1)))
			light.set_meta("night_energy",1.6)
			light.set_meta("flicker",0.3)
			root.add_child(light)
		"seal_altar":
			# 封坛 (native:village/seal_altar, 第八章 A): a round dais of black stone, waist high, its top
			# worn bright; set in it a block of clear ice (`ice`), the head inside (`head`: a dark shape,
			# the brow and the shut eyes) and the sword driven through it from above, only its hilt and a
			# hand of blade standing out of the ice, frost on the hilt (`hilt`, `guard`); black steps up
			# to it all round.
			var stone: Array = data.get("colors",["141418","1e1e24","0e0e12","2a2a30"])
			var ice: String = String(data.get("ice","d8eef8"))
			var head: String = String(data.get("head","2a2024"))
			var hilt: String = String(data.get("hilt","e8f2f8"))
			var guard: String = String(data.get("guard","4a6a80"))
			# The steps round it: two rings of blocks laid tangent to the dais (the long side across the
			# radius), the lower ring wider.
			var sides: int = 12
			for i: int in sides:
				var a: float = i*TAU/sides
				s.tilted_box(root,Vector3(cos(a)*w*0.42,0.12,sin(a)*d*0.42),Vector3(0.22,0.24,w*0.3),String(stone[i%2]),Vector3(0,-a,0))
				s.tilted_box(root,Vector3(cos(a)*w*0.34,0.4,sin(a)*d*0.34),Vector3(0.2,0.32,w*0.24),String(stone[(i+1)%2+1]),Vector3(0,-a,0))
			s.box(root,Vector3(0,0.5,0),Vector3(w*0.62,1.0,d*0.62),String(stone[0]))
			s.box(root,Vector3(0,1.02,0),Vector3(w*0.66,0.05,d*0.66),String(stone[3]))
			s.box(root,Vector3(0,1.06,0),Vector3(w*0.5,0.03,d*0.5),"3a3a42")
			# The ice set in the top, seen into: the head in it, a little below the surface.
			s.box(root,Vector3(0,1.36,0),Vector3(w*0.4,0.56,d*0.4),ice+":haze")
			s.box(root,Vector3(0,1.3,0),Vector3(0.34,0.38,0.3),head)
			s.box(root,Vector3(0,1.42,0.12),Vector3(0.3,0.08,0.08),Color(head).lightened(0.25).to_html(false))
			for side: float in [-0.08,0.08]:
				s.box(root,Vector3(side,1.36,0.16),Vector3(0.06,0.02,0.02),"4a4048")
			# The sword through it from above: its blade down into the ice, the hilt out of it.
			s.box(root,Vector3(0,1.42,0),Vector3(0.06,0.7,0.02),"bfe6f4:gloss")
			s.box(root,Vector3(0,1.7,0),Vector3(0.34,0.06,0.08),guard)
			s.box(root,Vector3(0,1.9,0),Vector3(0.09,0.36,0.09),hilt)
			s.box(root,Vector3(0,2.1,0),Vector3(0.13,0.07,0.13),"f2fafd:gloss")
			for flake: int in 6:
				s.box(root,Vector3(sin(flake*1.7)*0.05,1.64+(flake%3)*0.12,cos(flake*2.3)*0.05),Vector3(0.12,0.02,0.12),"f6fcfe")
		"barred_door":
			# 铁栅门 (native:niling/corridor: 三扇铁栅门, 锁都是新的): a square iron frame the width of
			# the doorway, upright bars a hand apart, two cross-bands riveted over them and a hasp
			# with a padlock at the latch side; `iron` (the frame and bands), `bars`, `lock` (default
			# on), `height`. Drawn as a door's leaf (door_looks), so it shows only while the door is shut.
			var iron: String = String(data.get("iron","2e2b28"))
			var bar: String = String(data.get("bars","3a3733"))
			var tall: float = float(data.get("height",2.3))
			for x: float in [-w/2+0.06,w/2-0.06]:
				s.box(root,Vector3(x,tall/2,0),Vector3(0.12,tall,0.12),iron)
			for y: float in [0.06,tall-0.06]:
				s.box(root,Vector3(0,y,0),Vector3(w,0.12,0.12),iron)
			var bars: int = maxi(3,roundi((w-0.24)/0.22))
			for i: int in bars:
				var x: float = -w/2+0.12+(i+0.5)*(w-0.24)/bars
				s.box(root,Vector3(x,tall/2,0),Vector3(0.05,tall-0.12,0.05),bar)
			for y: float in [tall*0.33,tall*0.66]:
				s.box(root,Vector3(0,y,0.05),Vector3(w-0.1,0.1,0.04),iron)
				for r: int in 3:
					s.box(root,Vector3(-w*0.3+r*w*0.3,y,0.075),Vector3(0.04,0.04,0.02),"55514c")
			if data.get("lock",true):
				s.box(root,Vector3(w/2-0.28,tall*0.5,0.08),Vector3(0.2,0.08,0.05),"4a4642")
				s.box(root,Vector3(w/2-0.28,tall*0.5-0.14,0.09),Vector3(0.14,0.18,0.07),"3a3634")
				s.box(root,Vector3(w/2-0.28,tall*0.5-0.04,0.13),Vector3(0.03,0.05,0.01),"9a8a60")
			if data.get("forged",false):
				_straps(w,tall,data.get("lock",true))
		"seal_strip":
			# 封条 (corridor6.c: 一间上了锁的房间): two paper strips crossed over a shut door, each
			# with its column of ink and a red seal, yellowed and curling at the ends; a hasp and a
			# big iron padlock below (`lock`, default on). `paper`, `text` (the ink's colour).
			var paper: String = String(data.get("paper","e2d2a0"))
			var ink: String = String(data.get("text","2a2622"))
			for side: float in [-1.0,1.0]:
				var strip := Node3D.new()
				strip.position = Vector3(0,1.55,0.04)
				strip.rotation.z = side*0.62
				root.add_child(strip)
				s.box(strip,Vector3.ZERO,Vector3(0.14,w*0.92,0.012),paper)
				s.tilted_box(strip,Vector3(0,w*0.46,0.015),Vector3(0.14,0.08,0.012),paper,Vector3(0.5*side,0,0))
				for c: int in 5:
					s.box(strip,Vector3(0,-0.3+c*0.15,0.012),Vector3(0.06,0.09,0.006),ink)
				s.box(strip,Vector3(0,0.42,0.012),Vector3(0.09,0.09,0.006),"b83a2a")
			if data.get("lock",true):
				s.box(root,Vector3(0,1.05,0.05),Vector3(0.32,0.06,0.04),"4a4642")
				s.box(root,Vector3(0,0.93,0.07),Vector3(0.22,0.2,0.08),"3a3634")
				s.box(root,Vector3(0,1.09,0.07),Vector3(0.16,0.14,0.03),"55514c")
				s.box(root,Vector3(0,1.0,0.115),Vector3(0.04,0.06,0.01),"9a8a60")
		"coffer_bay":
			CofferBay.draw(s,root,data,w,d)
		"folding_stair":
			var stair := FoldingStair.new()
			root.add_child(stair)
			stair.build(s,data,w,d)
			stairs[StringName(data["on_passage"])] = stair
		"straw_patch":
			if data.has("uncover_at"):
				var id := StringName(data["on_passage"])
				var cover := StrawCover.new()
				root.add_child(cover)
				cover.build(s,data,w,d)
				covers[id] = cover
				lessons[id] = GameContent.catalog().landmark(StringName(data["uncover_at"])).teaches
				return true
			for i: int in 32:
				var x: float = sin(i*7.13)*w*0.43
				var z: float = cos(i*4.31)*d*0.43
				s.tilted_box(root,Vector3(x,0.02+(i%3)*0.007,z),Vector3(0.035,0.014,0.20+(i%4)*0.07),"a49667" if i%2 else "b6aa7a",Vector3(0,i*0.91,0))
		"rug":
			if data.has("weave"):
				Textiles.carpet(s,root,data,w,d)
				return true
			var cloth: String = String(data.get("cloth","883f3f"))
			var border: String = String(data.get("border","bd9d62"))
			s.box(root,Vector3(0,0.018,0),Vector3(w,0.028,d),cloth)
			for x: float in [-w/2+0.08,w/2-0.08]:
				s.box(root,Vector3(x,0.036,0),Vector3(0.08,0.008,d-0.12),border)
			for z: float in [-d/2+0.08,d/2-0.08]:
				s.box(root,Vector3(0,0.036,z),Vector3(w-0.12,0.008,0.08),border)
			if data.has("medallion"):
				_woven_rug(w,d,String(data["medallion"]),border,String(data.get("motif","b7845e")))
				return true
			for x: int in floori(w/0.8):
				for z: int in floori(d/0.8):
					var motif := Vector3(-w/2+0.48+x*0.8,0.037,-d/2+0.48+z*0.8)
					s.tilted_box(root,motif,Vector3(0.09,0.008,0.09),String(data.get("motif","b7845e")),Vector3(0,PI/4,0))
		"lantern":
			# A street lantern on its post: by its place a little taller or shorter, its paper
			# a shade off its neighbours'.
			var vary: RandomNumberGenerator = Shapes.spot_rng(root.position)
			s.lantern(root,Vector3(0,1.5*vary.randf_range(0.9,1.1),0),true,Shapes.tinted(String(data.get("paper","ffb858")),vary,0.05),vary.randf_range(0.94,1.06))
			_set_lamp(root,0.5,1.1,4.0,float(data.get("flicker",0.0)))
		"hanging_lantern":
			if data.has("ribbed"):
				_paper_lamp(data,false)
				return true
			# `height`: how high it hangs (units; a low beam's lanterns under a 2.9 wall), on a
			# shorter cord than the one high under a hall's roof.
			var vary: RandomNumberGenerator = Shapes.spot_rng(root.position)
			var size: float = vary.randf_range(0.9,1.1)
			var hang: float = float(data.get("height",3.15))
			var cord: float = 0.5 if data.has("height") else 1.0
			s.box(root,Vector3(0,hang+0.2+cord/2,0),Vector3(0.045,cord,0.045),"594732")
			s.lantern(root,Vector3(0,hang,0),false,Shapes.tinted(String(data.get("paper","ffb858")),vary,0.05),size)
			_set_lamp(root,0.65,1.7,8.0,float(data.get("flicker",0.0)))
		"pot": s.pot(root,Vector3.ZERO)
		"lamp_stand": _lamp_stand(data)
		"lantern_post": _lantern_post(data)
		"red_door":
			# `leaf`/`trim`: a door of another make (晚月庄's bronze door, its pale green arch door).
			# As wide as its doorway (a hall's 128 px one), never narrower than a 64 px one's.
			var wide: float = maxf(1.8,w-0.2)
			if data.get("seal",false):
				_seal(wide)
			s.box(root,Vector3(0,1.25,0),Vector3(wide,2.5,0.2),String(data.get("leaf","a34736")))
			s.box(root,Vector3(0,2.58,0),Vector3(wide+0.2,0.12,0.3),"d5b37b")
			for x: float in [-wide/2+0.11,wide/2-0.11]:
				s.box(root,Vector3(x,1.25,0.12),Vector3(0.13,2.5,0.12),String(data.get("trim","bf8853")))
			for y: float in [0.38,1.52,2.1]:
				s.box(root,Vector3(0,y,0.13),Vector3(wide-0.2,0.09,0.10),String(data.get("trim","c09563")))
			s.box(root,Vector3(0,1.0,0.15),Vector3(0.035,2.0,0.04),"65432e")
			if data.has("flakes"):
				_weathered_lacquer(wide,data["flakes"])
			for x: float in [-wide/2-0.03,wide/2+0.03]:
				s.box(root,Vector3(x,1.3,0.13),Vector3(0.035,2.58,0.025),"e0eadb")
			s.box(root,Vector3(0,2.62,0.13),Vector3(wide+0.1,0.035,0.025),"e0eadb")
			var glow: StandardMaterial3D = s.material("e0eadb")
			glow.emission_enabled = true
			glow.emission = Color("dcebdc")
			glow.emission_energy_multiplier = 0.65
			var light := OmniLight3D.new()
			light.position = Vector3(0,1.3,0.4)
			light.light_color = Color("e4f3e8")
			light.light_energy = 0.4
			light.set_meta("night_energy",0.55)
			light.omni_range = 3.5
			root.add_child(light)
		"board":
			if data.get("rewards",false):
				_reward_board(w)
				return true
			if data.get("worn",false):
				_worn_board(w,d)
				return true
			for x: float in [-0.85,0.85]:
				s.box(root,Vector3(x,1,0),Vector3(0.15,2,0.15),"826a48")
			s.box(root,Vector3(0,1.45,0),Vector3(1.8,0.9,0.16),"a38b60")
			for x: float in [-0.5,0,0.5]:
				s.box(root,Vector3(x,1.5,0.1),Vector3(0.35,0.6,0.03),"e4d4aa")
		"stairs":
			# A flight up a floor (`colors`: steps, posts, rail; timber unless set, 白石梯 white).
			var colors: Array = data.get("colors",["96724c","715239","936c45"])
			for i: int in 6:
				s.box(root,Vector3(0,0.07+i*0.10,d/2-i*d/6),Vector3(w,0.14+i*0.2,d/6),String(colors[0]))
			for x: float in [-w*0.47,w*0.47]:
				for i: int in 4:
					s.box(root,Vector3(x,0.35+i*0.15,d*0.4-i*d*0.25),Vector3(0.10,0.7+i*0.3,0.10),String(colors[1]))
				s.tilted_box(root,Vector3(x,0.95,0),Vector3(0.12,0.12,d*1.04),String(colors[2]),Vector3(0.4,0,0))
		"window":
			if data.get("iron_grille",false):
				_grille(w)
				return true
			if data.get("paper_lattice",false) and not data.get("shut",false) and not data.has("open_view"):
				PaperWindow.draw(s,root,ambience,w)
				_window_light()
				return true
			s.box(root,Vector3(0,2,0),Vector3(w,1.65,0.18),"745438")
			s.box(root,Vector3(0,2,0.10),Vector3(w-0.18,1.46,0.04),"a4b7af")
			for x: int in 5:
				s.box(root,Vector3(-w*0.4+x*w*0.2,2,0.14),Vector3(0.065,1.52,0.055),"886744")
			for y: float in [1.32,1.78,2.24,2.70]:
				s.box(root,Vector3(0,y,0.15),Vector3(w,0.06,0.06),"886744")
			s.box(root,Vector3(0,1.16,0.20),Vector3(w+0.2,0.12,0.44),"a37c52")
			if data.has("open_view"):
				# `open_view` (lordhouse2.c: 顺着东侧打开的窗子望出去): the shutters back, what lies
				# outside seen through the frame, far things in bands up the pane: {"sky", "bands"}.
				var view: Dictionary = data["open_view"]
				s.box(root,Vector3(0,2,0.125),Vector3(w-0.2,1.44,0.02),String(view.get("sky","a8c8d8")))
				var bands: Array = view.get("bands",[])
				for i: int in bands.size():
					var y: float = 2.28-i*0.28
					for step: int in 5:
						var bump: float = 0.08*sin(step*2.3+i*1.7)
						s.box(root,Vector3(-w*0.36+step*w*0.18,y-0.12+bump/2,0.13),Vector3(w*0.19,0.5+bump,0.02),String(bands[i]))
				for leaf: float in [-1.0,1.0]:
					s.box(root,Vector3(leaf*(w/2+0.2),2,0.1),Vector3(0.36,1.5,0.05),"6e5038")
			if data.get("shut",false):
				# 门窗都紧紧的关著: wooden shutters closed over it, a bar across; no light comes in.
				for leaf: float in [-1.0,1.0]:
					s.box(root,Vector3(leaf*(w/4-0.02),2,0.19),Vector3(w/2-0.06,1.5,0.05),"6e5038")
				s.box(root,Vector3(0,2,0.23),Vector3(w-0.1,0.08,0.04),"4a3626")
				return true
			_window_light()
		"stairwell":
			# A real recess in the floor; entering still uses the authored 2D portal.
			s.box(root,Vector3(0,-1.30,0),Vector3(w,0.12,d),"302b26")
			s.box(root,Vector3(0,-0.65,d/2-0.04),Vector3(w,1.30,0.08),"47372b")
			for i: int in 5:
				var h: float = -0.06-i*0.24
				s.box(root,Vector3(0,h-0.09,-d/2+(i+0.5)*d/5),Vector3(w-0.24,0.18,d/5),["b58e5c","a07b4f","87653f","6c5135","503e2c"][i])
				s.box(root,Vector3(0,h+0.008,-d/2+i*d/5+0.025),Vector3(w-0.27,0.025,0.035),"c5a677" if i<2 else "8c7049")
			for x: float in [-w/2+0.06,w/2-0.06]:
				s.box(root,Vector3(x,-0.58,0),Vector3(0.12,1.36,d),"715238")
				for i: int in 3:
					s.box(root,Vector3(x,0.45,-d/2+0.06+i*(d-0.12)/2),Vector3(0.10,0.9,0.10),"715239")
				s.box(root,Vector3(x,0.93,0),Vector3(0.15,0.12,d+0.04),"b39160")
			s.box(root,Vector3(0,0.045,-d/2-0.08),Vector3(w+0.16,0.09,0.16),"bba071")
			for z: float in [-d/2-0.46,-d/2-0.83]:
				for side: float in [-1,1]:
					s.tilted_box(root,Vector3(side*0.14,0.058,z),Vector3(0.09,0.035,0.39),"c4ab76",Vector3(0,side*PI/4,0))
			s.lantern(root,Vector3(-w/2-0.28,1.55,-d/2+0.08),true)
			_set_lamp(root,0.45,1.15,4.2)
		"drop":
			# 挑空: an upper floor's opening over a tall hall (west_2f.c: 侧厅是挑高建筑): the walls
			# going down and, far below, the hall's own floor and a table in the lamplight.
			var depth: float = float(data.get("depth",3.4))
			s.box(root,Vector3(0,-depth,0),Vector3(w,0.12,d),String(data.get("below","7a5a3e")))
			for board: int in floori(w/0.5):
				s.box(root,Vector3(-w/2+0.25+board*0.5,-depth+0.065,0),Vector3(0.02,0.012,d),"5e4430")
			for side: float in [-1.0,1.0]:
				s.box(root,Vector3(0,-depth/2,side*d/2),Vector3(w,depth,0.08),"4a3628")
				s.box(root,Vector3(side*w/2,-depth/2,0),Vector3(0.08,depth,d),"4a3628")
			s.box(root,Vector3(-w*0.18,-depth+0.82,0),Vector3(1.2,0.08,0.7),"8a6040")
			for x: float in [-w*0.18-0.5,-w*0.18+0.5]:
				s.box(root,Vector3(x,-depth+0.42,0),Vector3(0.08,0.8,0.08),"5c4030")
			s.box(root,Vector3(w*0.28,-depth+0.2,d*0.1),Vector3(0.9,0.06,0.9),String(data.get("rug","8a3a30")))
			var glow := OmniLight3D.new()
			glow.position = Vector3(0,-depth+1.4,0)
			glow.light_color = Color("ffc27a")
			glow.omni_range = 4.0
			glow.set_meta("day_energy",0.6)
			glow.set_meta("night_energy",1.2)
			root.add_child(glow)
		"runner":
			if data.has("petals"):
				Textiles.scatter(s,root,ambience,w,d,String(data["petals"]))
			if data.has("weave"):
				Textiles.carpet(s,root,data,w,d)
				return true
			s.box(root,Vector3(0,0.018,0),Vector3(w,0.028,d),String(data.get("cloth","485f61")))
			for z: float in [-d*0.44,d*0.44]:
				s.box(root,Vector3(0,0.036,z),Vector3(w,0.008,0.06),"bca270")
		"muster_roll":
			# A nailed register on a low, sloping post brace, readable from either side.
			var saved := s.frame
			s.box(root,Vector3(0,0.14,-0.27),Vector3(0.6,0.28,0.16),"5b3926")
			s.frame = saved*Transform3D(Basis(Vector3.RIGHT,-1.28),Vector3(0,0.22,0))
			s.box(root,Vector3.ZERO,Vector3(0.78,0.96,0.112),"825333")
			_posted_sheet(Vector3(0,0,0.07),0.025,"edd8ac",6,true)
			for side: int in [-1,1]:
				s.box(root,Vector3(side*0.24,0.32,0.09),Vector3(0.053,0.056,0.032),"3a2d29")
			s.frame = saved
		"sign":
			# A board with its words (`board`, `letters`, `height` above the floor, `tall`); long
			# words wrap within the board (`wrap`: true).
			var y: float = float(data.get("height",1.7))
			var tall: float = float(data.get("tall",0.9))
			if data.has("hanger"):
				# A painted beam and two gilt straps suspend a plaque below the eaves.
				var depth := float(data["hanger"])
				var lip := y+tall/2
				var bronze := String(data.get("frame","c89548"))
				s.box(root,Vector3(0,lip+0.13,-depth*0.5),Vector3(w+0.38,0.15,depth+0.12),"63301d")
				for side: float in [-1.0,1.0]:
					var x := side*w*0.398
					s.box(root,Vector3(x,lip+0.11,-0.04),Vector3(0.11,0.34,0.24),bronze)
					s.box(root,Vector3(x,lip+0.164,0.09),Vector3(0.063,0.063,0.05),"fff0ad")
					for i: int in 3:
						s.box(root,Vector3(side*(w/2+0.045),lip-0.14-0.14*i,0),Vector3(0.17-i*0.04,0.14,0.08),bronze)
			if data.get("bracket",false):
				# A projecting board keeps its own support even when the near wall is cut.
				# The anchor is the wall. Cantilever the sign entirely into the room.
				root.translate_object_local(Vector3(-w*0.5-0.66,0,0))
				s.box(root,Vector3(0.08,y+tall*0.5+0.32,0),Vector3(w+0.54,0.14,0.17),"572d22")
				s.box(root,Vector3(w*0.5+0.1,y*0.5+0.38,0),Vector3(0.15,y+0.76,0.17),"492622")
				s.tilted_box(root,Vector3(w*0.5-0.26,y+0.43,-0.17),Vector3(1.1,0.095,0.12),"714020",Vector3(0,0,-0.78))
				for side: float in [-1.0,1.0]:
					s.box(root,Vector3(side*w*0.34,y+tall*0.5+0.14,0),Vector3(0.046,0.32,0.064),"edb862")
					s.box(root,Vector3(side*w*0.465,y,0.08),Vector3(0.047,tall-0.1,0.025),"bf8238")
					s.box(root,Vector3(side*w*0.49,y-tall*0.5-0.21,0),Vector3(0.08,0.39,0.08),"ba2e20")
			s.box(root,Vector3(0,y,0),Vector3(w,tall,0.12),String(data.get("board","463b2d")))
			if data.has("frame"):
				s.box(root,Vector3(0,y,-0.02),Vector3(w+0.14,tall+0.14,0.1),String(data["frame"]))
			var title := Label3D.new()
			title.text = tr(String(data.get("text","")))
			title.position = Vector3(0,y,0.075)
			title.pixel_size = float(data.get("pixel_size",0.006))
			title.font_size = 40
			title.modulate = Color(String(data.get("letters","e3c38b")).get_slice(":",0))
			title.outline_size = 0
			if data.get("wrap",false):
				title.width = (w-0.1)/title.pixel_size
				title.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
			elif data.get("fit", false):
				# A translated inscription can be longer than a single carved panel.
				var font := title.font if title.font != null else ThemeDB.fallback_font
				var width := font.get_string_size(title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, title.font_size).x
				title.pixel_size = minf(title.pixel_size, w * 0.9 / maxf(1.0, width))
			root.add_child(title)
			if String(data.get("letters","")).ends_with(":glow"):
				for edge: float in [-1.0,1.0]:
					s.box(root,Vector3(0,y+edge*(tall/2-0.05),0.075),Vector3(w-0.12,0.035,0.02),String(data["letters"]))
		"old_gate": _old_gate(w,data)
		"studded_gateway": _studded_gateway(w,d,data)
		"window_sill": _window_sill(w)
		"stone_lion": _stone_lion(data)
		"drum": _drum(w,d,data)
		"flagpole":
			s.box(root,Vector3(0,0.12,0),Vector3(0.7,0.24,0.7),"8c8a7f")
			s.box(root,Vector3(0,3.2,0),Vector3(0.16,6.4,0.16),"6e5038")
			s.box(root,Vector3(0,6.45,0),Vector3(0.24,0.14,0.24),"c9a35e")
			s.box(root,Vector3(0.62,6.33,0),Vector3(1.2,0.07,0.07),"6e5038")
			# `flutter`: the cloth on a node of its own that stirs in the wind about the pole.
			var cloth: Node3D = root
			if data.get("flutter",false):
				cloth = Node3D.new()
				cloth.position = Vector3(0.08,5.2,0)
				root.add_child(cloth)
				if ambience != null:
					ambience.flutter(cloth,root.position.x*0.7)
			var at: Vector3 = Vector3(0.54,0,0) if cloth != root else Vector3(0.62,5.2,0)
			s.box(cloth,at,Vector3(1.1,2.2,0.04),String(data.get("cloth","b8432f")))
			var title := Label3D.new()
			title.text = tr(String(data.get("text","")))
			title.position = at+Vector3(0,0,0.03)
			title.pixel_size = 0.009
			title.font_size = 52
			title.width = 120.0
			title.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
			title.modulate = Color("f1d9a0")
			title.outline_size = 0
			cloth.add_child(title)
		"pole_banner":
			# 幌杆 (绮云镇立面): a tall pole on a stone foot, a long banner hung from the arm at its
			# top and stirring in the wind; it rises over the ridge, so both views read the name of
			# a shop whose door looks north. The arm reaches along +x (turn it with `rotation`);
			# `height`, `length`, `width`, `cloth`, `letters`, `trim`, `text`.
			var tall: float = float(data.get("height",8.0))
			var timber: String = String(data.get("pole","6e5038"))
			var arm: float = float(data.get("arm",1.4))
			s.box(root,Vector3(0,0.12,0),Vector3(0.56,0.24,0.56),String(data.get("stone","8c8a7f")))
			s.box(root,Vector3(0,tall/2,0),Vector3(0.16,tall,0.16),timber)
			s.box(root,Vector3(0,tall+0.08,0),Vector3(0.26,0.16,0.26),String(data.get("cap","c9a35e")))
			s.box(root,Vector3(arm/2,tall-0.12,0),Vector3(arm+0.1,0.08,0.08),timber)
			s.tilted_box(root,Vector3(arm*0.3,tall-0.6,0),Vector3(0.05,1.1,0.05),timber,Vector3(0,0,-0.6))
			var cloth := Node3D.new()
			cloth.position = Vector3(arm-0.1,tall-0.18,0)
			root.add_child(cloth)
			var drop: float = float(data.get("length",2.6))
			var wide: float = float(data.get("width",0.9))
			var dye: String = String(data.get("cloth","b8432f"))
			var trim: String = String(data.get("trim","2f2a24"))
			s.box(cloth,Vector3(0,-drop/2,0),Vector3(wide,drop,0.04),dye)
			s.box(cloth,Vector3(0,-0.06,0),Vector3(wide+0.1,0.12,0.06),trim)
			for tail: int in 3:
				s.box(cloth,Vector3((tail-1)*wide*0.32,-drop-0.1,0),Vector3(wide*0.2,0.22,0.04),trim)
			if data.has("text"):
				for face: float in [-1.0,1.0]:
					var title := Label3D.new()
					title.text = tr(String(data["text"]))
					title.position = Vector3(0,-drop/2,face*0.03)
					title.rotation.y = 0.0 if face > 0.0 else PI
					title.pixel_size = float(data.get("pixel_size",0.011))
					title.font_size = 56
					title.width = 60.0
					title.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
					title.outline_size = 0
					title.modulate = Color(String(data.get("letters","f1e3bd")))
					cloth.add_child(title)
			if ambience != null:
				ambience.flutter(cloth,root.position.x*0.7+root.position.z*0.3)
		"bear_skin":
			if data.has("guard_hairs"):
				preload("res://presentation/voxel/props/voxel_trophies.gd").pelt(s, root, w, d, data)
				return true
			# 熊皮 (keep3.c): a great bear's hide spread flat, head and paws at its corners.
			var fur: String = String(data.get("fur","4a3426"))
			var dark: String = String(data.get("dark","3a281d"))
			s.box(root,Vector3(0,0.025,0),Vector3(w*0.62,0.04,d*0.78),fur)
			s.box(root,Vector3(0,0.03,0),Vector3(w*0.3,0.042,d*0.5),dark)
			for side: float in [-1.0,1.0]:
				for end: float in [-1.0,1.0]:
					s.tilted_box(root,Vector3(side*w*0.38,0.024,end*d*0.3),Vector3(w*0.26,0.035,d*0.12),fur,Vector3(0,side*end*0.5,0))
					for claw: int in 3:
						s.box(root,Vector3(side*w*0.5,0.03,end*d*0.3+(claw-1)*0.07),Vector3(0.08,0.03,0.025),"d8d0bc")
			s.box(root,Vector3(0,0.09,d*0.45),Vector3(w*0.22,0.16,d*0.18),fur)
			s.box(root,Vector3(0,0.07,d*0.56),Vector3(w*0.12,0.1,d*0.08),dark)
			for side: float in [-1.0,1.0]:
				s.box(root,Vector3(side*w*0.08,0.19,d*0.42),Vector3(0.08,0.06,0.06),fur)
		"stains":
			# Dark wet patches on a floor (blood under a butcher's rack, spilt wine), flat.
			var colors: Array = data.get("colors",["5e2a26","6e3430","4e2422"])
			for i: int in int(data.get("count",6)):
				var at := Vector3(sin(i*5.17)*w*0.42,0.013+i*0.0005,cos(i*3.91)*d*0.42)
				s.tilted_box(root,at,Vector3(0.18+0.12*absf(sin(i*2.3)),0.006,0.12+0.1*absf(cos(i*1.7))),String(colors[i%colors.size()]),Vector3(0,i*0.9,0))
		"silk_curtain":
			# 亮晶晶的帘幕 (passage.c): very thin silk in hanging strips, shimmering and stirring
			# in the draught from the water behind it.
			var height: float = float(data.get("height",2.6))
			s.box(root,Vector3(0,height+0.06,0),Vector3(w+0.2,0.1,0.1),String(data.get("rod","8a6a32")))
			var colors: Array = data.get("colors",["d8e4e8","c4d6dc","e8f0f2"])
			if data.has("selvedge"):
				_pleats(w, height, colors, data["selvedge"])
				return true
			for i: int in ceili(w/0.22):
				var strip := Node3D.new()
				strip.position = Vector3(-w/2+0.11+i*0.22,height,0)
				root.add_child(strip)
				s.box(strip,Vector3(0,-height/2,0),Vector3(0.2,height,0.02),String(colors[i%colors.size()])+":gloss")
				if ambience != null:
					ambience.sway(strip,i*0.7,0.05)
		"chained_door":
			# cave0.c: 一道厚厚的木门, 上面用一条手臂粗的铁链拴著 — thick planks, iron bands, the
			# chain hung across in links as thick as an arm, a padlock; frost at its foot.
			var wood: Array = data.get("colors",["5a4634","64503c","4e3d2e"])
			if data.has("eave_stones"):
				CliffDoors.new(root,w,d).chained(wood,data["eave_stones"],data.get("open",false))
				return true
			s.box(root,Vector3(0,1.2,0),Vector3(w,2.4,0.3),String(wood[2]))
			for plank: int in maxi(3,roundi(w/0.32)):
				var x: float = -w/2+(plank+0.5)*w/maxi(3,roundi(w/0.32))
				s.box(root,Vector3(x,1.18+sin(plank*2.1)*0.03,0.16),Vector3(w/maxi(3,roundi(w/0.32))-0.03,2.3,0.06),String(wood[plank%2]))
			for y: float in [0.45,1.95]:
				s.box(root,Vector3(0,y,0.21),Vector3(w*0.96,0.12,0.04),"3b3936")
			var links: int = maxi(5,roundi(w/0.22))
			for link: int in links:
				var t: float = float(link)/(links-1)
				var at := Vector3(-w*0.46+t*w*0.92,1.25-sin(t*PI)*0.32,0.3)
				s.tilted_box(root,at,Vector3(0.2,0.11,0.07) if link%2 else Vector3(0.2,0.07,0.11),"4a4744" if link%3 else "5a5450",Vector3(0,0,(t-0.5)*0.7))
			s.box(root,Vector3(0,0.86,0.34),Vector3(0.22,0.26,0.1),"5d564c")
			s.box(root,Vector3(0,1.02,0.34),Vector3(0.12,0.1,0.06),"3e3a35")
			for x: float in [-w*0.46,w*0.46]:
				s.box(root,Vector3(x,1.25,0.28),Vector3(0.1,0.18,0.1),"3b3936")
			for i: int in 5:
				s.box(root,Vector3(-w*0.4+i*w*0.2,0.03,0.42),Vector3(0.18,0.03,0.12),"c9d3d6")
		"stone_door":
			# entrance.c: 一扇大石门, 门上苔迹斑斑 — one slab in a frame of rough blocks, its
			# face carved in panels, moss creeping up it, a crack across.
			var stone: Array = data.get("colors",["6e7266","787b6e","646a5e"])
			var moss: Array = data.get("moss",["4d6a3c","5d7a45","3f5a33"])
			if data.has("inlay"):
				CliffDoors.new(root,w,d).carved(stone,moss,String(data["inlay"]),data.get("open",false))
				return true
			s.box(root,Vector3(0,1.3,0),Vector3(w,2.6,0.34),String(stone[0]))
			for y: float in [0.75,1.85]:
				s.box(root,Vector3(0,y,0.18),Vector3(w*0.78,0.78,0.04),String(stone[1]))
			s.tilted_box(root,Vector3(w*0.1,1.4,0.2),Vector3(w*0.5,0.03,0.03),"3c3d36",Vector3(0,0,0.5))
			for side: float in [-1.0,1.0]:
				for course: int in 5:
					s.shard(root,Vector3(side*(w/2+0.12),0.3+course*0.55,0),Vector3(0.36,0.55,0.5),String(stone[(course+int(side>0))%stone.size()]),course+int(side>0)*5)
			s.box(root,Vector3(0,2.78,0),Vector3(w+0.6,0.36,0.52),String(stone[2]))
			for i: int in 14:
				var x: float = sin(i*7.7)*w*0.45
				var y: float = absf(sin(i*3.1))*(1.4 if i%3 else 2.5)+0.05
				s.box(root,Vector3(x,y,0.2),Vector3(0.16+0.1*(i%3),0.12+0.08*(i%2),0.04),String(moss[i%moss.size()]))
		"shackle_post":
			# 枷锁木桩 (关北 C, 剧情总纲 §3 第六章 ④): a squared post driven in the ground, iron rings
			# through it, a chain hanging from the ring to a cangue lying open at its foot (the
			# 民夫 are locked to it by night). `wood`, `iron`.
			var wood: String = String(data.get("wood","6a5a44"))
			var iron: String = String(data.get("iron","3a3835"))
			s.box(root,Vector3(0,0.75,0),Vector3(0.26,1.5,0.26),wood)
			s.box(root,Vector3(0,1.52,0),Vector3(0.3,0.06,0.3),Color(wood).darkened(0.25).to_html(false))
			for y: float in [0.5,1.1]:
				s.box(root,Vector3(0,y,0.16),Vector3(0.22,0.05,0.08),iron)
				s.box(root,Vector3(0,y,0.22),Vector3(0.05,0.14,0.04),iron)
			# the chain down to the ground, link by link
			for link: int in 7:
				var t: float = float(link)/6.0
				s.box(root,Vector3(0.06+t*0.18,1.08-t*0.98,0.24+t*0.36),Vector3(0.04 if link%2 else 0.08,0.08 if link%2 else 0.04,0.09),iron)
			# the cangue open on the ground, two boards and the neck hole between
			s.box(root,Vector3(0.36,0.05,0.7),Vector3(0.62,0.08,0.26),"9a8a66")
			s.box(root,Vector3(0.36,0.05,0.98),Vector3(0.62,0.08,0.22),"9a8a66")
			s.box(root,Vector3(0.36,0.1,0.84),Vector3(0.18,0.02,0.18),"2a2422")
			s.box(root,Vector3(0.1,0.1,0.72),Vector3(0.06,0.06,0.06),iron)
			if data.get("ration",false):
				_leftovers()
		"hanging_rope":
			# center.c: 这根绳子顺着墙垂下来 — thick hemp from a ring high on the wall down to a loose
			# coil at its foot, the strands twisting.
			var top: float = float(data.get("height",3.0))
			var hemp: Array = data.get("colors",["a88a5a","96784c","b89a68"])
			s.box(root,Vector3(0,top+0.06,0.04),Vector3(0.16,0.16,0.1),"3a3633")
			for i: int in ceili(top/0.14):
				s.tilted_box(root,Vector3(0,top-0.07-i*0.14,0.1),Vector3(0.09,0.16,0.09),String(hemp[i%hemp.size()]),Vector3(0,0,0.35 if i%2 else -0.35))
			for loop: int in 3:
				s.tilted_box(root,Vector3(0.08+loop*0.05,0.04+loop*0.03,0.2+loop*0.05),Vector3(0.38-loop*0.08,0.07,0.08),String(hemp[loop%hemp.size()]),Vector3(0,loop*0.9,0))
		"chained_bones":
			# dungeon.c: 许多骷髅被生锈的铁链绑在墙上 — skeletons slumped against the wall, their wrists
			# in rusty irons on chains from rings in the stone, the legs folded on the floor.
			var bone: Array = data.get("colors",["c8bca0","b8ac90","d4c8ac"])
			var rust: String = String(data.get("chain","5a3a28"))
			var count: int = int(data.get("count",2))
			for i: int in count:
				var x: float = -w/2+(i+0.5)*w/count
				var slump: float = 0.12*sin(i*2.1+0.7)
				for side: float in [-1.0,1.0]:
					s.box(root,Vector3(x+side*0.32,1.95,-d/2+0.04),Vector3(0.12,0.12,0.06),"2e2a26")
					for link: int in 4:
						s.box(root,Vector3(x+side*(0.32-link*0.02),1.85-link*0.11,-d/2+0.08),Vector3(0.05,0.1,0.04) if link%2 else Vector3(0.07,0.06,0.05),rust)
					s.tilted_box(root,Vector3(x+side*0.25,1.32,-d/2+0.12),Vector3(0.05,0.42,0.05),String(bone[1]),Vector3(0,0,side*0.35))
					s.box(root,Vector3(x+side*0.3,1.5,-d/2+0.1),Vector3(0.1,0.08,0.08),rust)
				s.box(root,Vector3(x+slump,1.18,-d/2+0.16),Vector3(0.24,0.24,0.24),String(bone[2]))
				s.box(root,Vector3(x+slump,1.16,-d/2+0.29),Vector3(0.16,0.06,0.02),"2a2420")
				s.box(root,Vector3(x+slump*0.6,0.88,-d/2+0.12),Vector3(0.06,0.42,0.06),String(bone[0]))
				for rib: int in 4:
					s.box(root,Vector3(x+slump*0.6,1.0-rib*0.08,-d/2+0.16),Vector3(0.3-rib*0.03,0.03,0.12),String(bone[rib%2]))
				s.box(root,Vector3(x+slump*0.3,0.62,-d/2+0.14),Vector3(0.28,0.1,0.14),String(bone[1]))
				for side: float in [-1.0,1.0]:
					s.tilted_box(root,Vector3(x+side*0.12,0.3,-d/2+0.3),Vector3(0.06,0.06,0.44),String(bone[0]),Vector3(0.6,side*0.3,0))
					s.tilted_box(root,Vector3(x+side*0.2,0.05,-d/2+0.56),Vector3(0.06,0.06,0.36),String(bone[1]),Vector3(0,side*0.4,0))
		"scratches":
			# inn2.c: 墙上(wall)刻著一些潦草的字体 — strokes cut into the boards in uneven rows, no
			# character to be read from where the view is.
			var y: float = float(data.get("height",1.5))
			var cut: String = String(data.get("color","3a2e26"))
			if data.get("wall_mounted",false):
				_carving(w,y,cut,int(data.get("rows",4)))
				return true
			for line: int in int(data.get("rows",4)):
				for i: int in ceili(w/0.16):
					if (i*7+line*5)%6==0:
						continue
					var tilt: float = 0.6*sin(i*3.1+line*1.7)
					s.tilted_box(root,Vector3(-w/2+0.08+i*0.16,y+0.32-line*0.22+0.03*sin(i*2.7),0.03),Vector3(0.03,0.12+0.05*absf(sin(i*1.9+line)),0.012),cut,Vector3(0,0,tilt))
		"wall_sword":
			# outdoor.c: 东首墙上挂这一把木剑 — a plain wooden sword on two pegs.
			var y: float = float(data.get("height",1.7))
			for x: float in [-0.3,0.3]:
				s.box(root,Vector3(x,y-0.02,0.06),Vector3(0.06,0.06,0.12),"5a4634")
			if data.has("sheath"):
				# The blade is gone. Worn lacquer shows bare wood, the tassel is new.
				s.box(root,Vector3(0,y+0.06,0.1),Vector3(1.56,0.132,0.093),String(data["sheath"]))
				for x: float in [-0.77,-0.55,0.67,0.77]:
					s.box(root,Vector3(x,y+0.06,0.1),Vector3(0.068,0.156,0.111),"bd9153")
				s.box(root,Vector3(-0.805,y+0.06,0.1),Vector3(0.008,0.09,0.065),"211625")
				for i: int in 6:
					s.box(root,Vector3(-0.42+i*0.183,y+0.04+0.034*sin(i),0.148),Vector3(0.086,0.038,0.012),"af7650")
				s.box(root,Vector3(-0.55,y-0.113,0.126),Vector3(0.04,0.216,0.046),"cd4133")
				s.box(root,Vector3(-0.55,y-0.23,0.126),Vector3(0.104,0.112,0.095),"efb451")
				for i: int in 5:
					var length := 0.28+0.068*sin(i*1.73)
					s.box(root,Vector3(-0.63+i*0.04,y-0.27-length/2,0.126),Vector3(0.04,length,0.06),"dc2927" if i%2==0 else "ae1f2d")
				return true
			s.box(root,Vector3(0.1,y+0.04,0.1),Vector3(1.05,0.07,0.035),String(data.get("blade","a47c4e")))
			s.box(root,Vector3(-0.47,y+0.04,0.1),Vector3(0.05,0.22,0.06),"6b4a32")
			s.box(root,Vector3(-0.6,y+0.04,0.1),Vector3(0.22,0.06,0.05),"7a5a3e")
			s.box(root,Vector3(-0.74,y+0.04,0.1),Vector3(0.05,0.05,0.05),"b23a2b")
		_:
			return false
	return true

## An old notice frame on trestles. The lintel has split along the grain and
## someone has bound the loose end back to the post with straw rope.
func _grille(w: float) -> void:
	# Recessed ironwork, high enough that the room gets skylight alone.
	var y := 3.15
	s.box(root,Vector3(0,y,0.11),Vector3(w,1.14,0.21),"32343a")
	s.box(root,Vector3(0,y,0.23),Vector3(w-0.21,0.86,0.05),"94bccc")
	for side: float in [-1.0,1.0]:
		s.box(root,Vector3(0,y+side*0.51,0.24),Vector3(w+0.22,0.18,0.42),"606064")
		s.box(root,Vector3(side*(w/2-0.05),y,0.2),Vector3(0.14,0.86,0.27),"4c5058")
	var n: int = maxi(3,roundi(w/0.28))
	for i: int in n:
		var x: float = (float(i+1)/(n+1)-0.5)*(w-0.13)
		s.box(root,Vector3(x,y,0.3),Vector3(0.073,0.91,0.076),"2f2928")
		s.box(root,Vector3(x,y-0.32,0.3),Vector3(0.087,0.16,0.09),"674533")
	s.box(root,Vector3(0,y+0.06,0.34),Vector3(w,0.07,0.044),"44352d")

func _straps(w: float, tall: float, locked: bool) -> void:
	# Both faces are visible as the player moves alongside a partition.
	for side: float in [-1.0,1.0]:
		for end: float in [-1.0,1.0]:
			var x: float = end*(w/2-0.09)
			for h: float in [0.1,0.66,0.91]:
				s.box(root,Vector3(x,tall*h,0.081*side),Vector3(0.21,0.13,0.06),"73412c")
				s.box(root,Vector3(x,tall*h,0.12*side),Vector3(0.06,0.061,0.03),"bb8953")
		if not locked:
			continue
		var latch := Vector3(w*0.5-0.42,tall*0.51,side*0.105)
		s.box(root,latch,Vector3(0.72,0.13,0.095),"69503a")
		for i: int in 2:
			var at := latch+Vector3(-0.21,-0.06-i*0.18,side*(0.05-i*0.018))
			for edge: float in [-1.0,1.0]:
				s.box(root,at+Vector3(edge*0.079,0,0),Vector3(0.04,0.22,0.046),"ac874e")
				s.box(root,at+Vector3(0,edge*0.11,0),Vector3(0.197,0.038,0.048),"816846")
		s.box(root,latch+Vector3(-0.21,-0.42,0.028*side),Vector3(0.37,0.23,0.1),"ad7335")
		s.box(root,latch+Vector3(-0.21,-0.42,0.084*side),Vector3(0.058,0.088,0.021),"342829")

func _reward_board(w: float) -> void:
	for side: float in [-1.0,1.0]:
		s.box(root,Vector3(side*w*0.43,1.26,0),Vector3(0.2,2.52,0.23),"432b20")
	for row: int in 6:
		s.box(root,Vector3(0,0.9+0.27*row,0),Vector3(w-0.14,0.255,0.19),"69412c" if row%2 else "573426")
	s.box(root,Vector3(0,2.42,0),Vector3(w,0.11,0.5),"342323")
	for i: int in 3:
		var page := Node3D.new()
		root.add_child(page)
		page.position = Vector3((i-1)*w*0.28,2.27-0.07*(i%2),0.145)
		page.rotation.z = [0.052,-0.03,-0.089][i]
		s.box(page,Vector3(0,-0.67,0),Vector3(1.03,1.34,0.023),"e5c68f" if i == 1 else "c9ab77")
		s.box(page,Vector3(0,-0.055,0.035),Vector3(0.08,0.08,0.04),"67442b")
		# The paper is pinned at the head. Hair, brows, beard, reward and the official seal.
		s.box(page,Vector3(0,-0.38,0.022),Vector3(0.51,0.38,0.024),"382622")
		s.box(page,Vector3(0,-0.54,0.04),Vector3(0.36,0.38,0.024),"d6b37a")
		for side: float in [-1.0,1.0]:
			s.box(page,Vector3(side*0.11,-0.44,0.062),Vector3(0.105,0.063,0.017),"31211e")
			s.box(page,Vector3(side*0.355,-0.53,0.022),Vector3(0.048,0.56-i*0.069,0.016),"7a5536")
		s.box(page,Vector3(0,-0.66,0.062),Vector3(0.16+0.05*i,0.06+0.089*i,0.016),"472b21")
		for j: int in 5:
			s.box(page,Vector3(-0.36+0.126*j,-1.02,0.023),Vector3(0.059,0.19+0.072*(j%2),0.016),"5b3826")
		s.box(page,Vector3(0.29,-1.12,0.023),Vector3(0.221,0.218,0.02),"b43120")
		if ambience != null and i == 2:
			ambience.sway(page,1.2,0.026)

func _worn_board(w: float, d: float) -> void:
	root.scale = Vector3.ONE*minf(w/3.0,d/1.5)
	for side: float in [-1.0,1.0]:
		var x := side*1.12
		s.box(root,Vector3(x,0.09,0),Vector3(0.32,0.18,1.42),"574236")
		s.box(root,Vector3(x,1.1,0),Vector3(0.23,1.98,0.24),"78533e")
		s.box(root,Vector3(x-side*0.05,0.59,0.122),Vector3(0.04,0.5,0.016),"4a322a")
		for end: float in [-1.0,1.0]:
			s.tilted_box(root,Vector3(x,0.45,0.33*end),Vector3(0.135,0.84,0.14),"906c4c",Vector3(-end*0.68,0,0))
			s.box(root,Vector3(x,0.155,0.59*end),Vector3(0.345,0.08,0.09),"413c38")
		s.box(root,Vector3(x,0.78,0.16),Vector3(0.09,0.11,0.19),"b08557")
		s.box(root,Vector3(x,2.06,0),Vector3(0.13,0.16,0.15),"b08557")
	s.box(root,Vector3(0,0.78,0),Vector3(2.66,0.15,0.33),"674532")
	for i: int in 4:
		s.box(root,Vector3(0,0.97+0.24*i,0),Vector3(2.08,0.227,0.13),["75533d","8b6549","7f614c","966f4e"][i])
	s.box(root,Vector3(0,1.89,0),Vector3(2.94,0.15,0.33),"674532")
	s.box(root,Vector3(-0.04,2.005,0),Vector3(2.81,0.085,0.32),"936d4f")
	s.box(root,Vector3(-1.09,1.955,0.165),Vector3(0.76,0.032,0.016),"3f2f28")
	for i: int in 3:
		s.box(root,Vector3(-1.24+i*0.105,1.93,0),Vector3(0.075,0.28,0.39),"be985e" if i!=1 else "96703e")
	s.tilted_box(root,Vector3(-1.14,1.93,0.204),Vector3(0.35,0.055,0.05),"d6b779",Vector3(0,0,0.45))
	s.box(root,Vector3(1.12,1.91,0.18),Vector3(0.105,0.1,0.08),"af8057")
	# Old sheets still show around the edges of the newer ones.
	s.tilted_box(root,Vector3(-0.43,1.26,0.077),Vector3(0.62,0.7,0.025),"be9365",Vector3(0,0,-0.25))
	s.tilted_box(root,Vector3(0.45,1.44,0.077),Vector3(0.63,0.55,0.025),"bb6344",Vector3(0,0,0.11))
	_posted_sheet(Vector3(-0.65,1.34,0.1),0.13,"e2c593",3)
	_posted_sheet(Vector3(0.65,1.26,0.1),-0.09,"dbc394",2)
	_posted_sheet(Vector3(-0.04,1.27,0.135),0.0,"ffedc2",4,true)
	# The lower edge has come unglued. Fold it away from the wood so a
	# gust can lift it without pushing it back through the planks.
	var flap := Node3D.new()
	flap.position = Vector3(0.05,0.97,0.15)
	root.add_child(flap)
	s.tilted_box(flap,Vector3(0,-0.123,0.103),Vector3(0.42,0.32,0.025),"ffedc2",Vector3(-0.7,0,0))
	if ambience != null:
		ambience.sway(flap,root.position.x+root.position.z,0.15)
	# A reading light on the patched end, out over the papers.
	const Market = preload("res://presentation/voxel/props/voxel_market.gd")
	s.box(root,Vector3(-1.12,2.38,0),Vector3(0.13,0.64,0.13),"6a4331")
	s.box(root,Vector3(-1.12,2.63,0.27),Vector3(0.12,0.105,0.88),"895335")
	s.tilted_box(root,Vector3(-1.12,2.45,0.15),Vector3(0.06,0.43,0.07),"9f754d",Vector3(0.81,0,0))
	Market.silk(s,root,ambience,Vector3(-1.12,2.6,0.58),"b8391e",1.08,true)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(-1.05,2.02,0.9)
	lamp.light_color = Color("ffac50")
	lamp.omni_range = 6.1
	lamp.set_meta("day_energy",0.18)
	lamp.set_meta("night_energy",3.9)
	lamp.set_meta("flicker",0.12)
	root.add_child(lamp)

func _posted_sheet(at: Vector3, turn: float, paper: String, columns: int, stamped: bool = false) -> void:
	var saved := s.frame
	s.frame = saved*Transform3D(Basis(Vector3.BACK,turn),at)
	if not stamped:
		s.frame = s.frame.scaled_local(Vector3(0.84,0.85,1.0))
	s.box(root,Vector3.ZERO,Vector3(0.61,0.74,0.022),paper)
	for i: int in columns:
		var length := 0.24+0.065*i
		s.box(root,Vector3((i+0.5)*0.52/columns-0.26,0.14-length*0.5,0.016),Vector3(0.055,length,0.014),"796347")
	if stamped:
		s.box(root,Vector3(0,0.252,0.016),Vector3(0.36,0.058,0.014),"613a2a")
		s.box(root,Vector3(-0.16,-0.238,0.016),Vector3(0.138,0.136,0.014),"b13728")
	s.frame = saved

## Coarse terracotta, with a spoon across the uneaten millet.
func _leftovers() -> void:
	var vary := Shapes.spot_rng(root.position,65)
	var spot := Vector3(vary.randf_range(-0.68,-0.34),0.055,vary.randf_range(0.46,1.15))
	s.box(root,spot,Vector3(0.23,0.12,0.23),"6e3b26")
	for side: int in [-1,1]:
		s.box(root,spot+Vector3(side*0.14,0.095,0),Vector3(0.046,0.094,0.31),"b7683a")
		s.box(root,spot+Vector3(0,0.095,side*0.14),Vector3(0.24,0.094,0.046),"b7683a")
	s.box(root,spot+Vector3.UP*0.067,Vector3(0.236,0.051,0.238),"d3ae69:gloss")
	s.tilted_box(root,spot+Vector3(0.084,0.144,-0.04),Vector3(0.29,0.037,0.05),"502918",Vector3(0,0.56,0.25))
	for i: int in 8:
		var p := Vector3(vary.randf_range(-0.31,0.18),0.033,vary.randf_range(-0.15,0.23))
		s.box(root,p,Vector3(0.06,0.016,0.044),"612b20")


func _window_light() -> void:
	var light := SpotLight3D.new()
	light.position = Vector3(0,2.4,0.40)
	light.rotation_degrees = Vector3(-35,180,0)
	light.light_color = Color("e1d7ae")
	light.spot_range = 9.0
	light.spot_angle = 52
	light.spot_attenuation = 0.75
	light.set_meta("day_energy",1.2)
	light.set_meta("night_energy",0.10)
	root.add_child(light)

func _seal(w: float) -> void:
	# White light spills through the frame around bronze ring pulls.
	for side: float in [-1.0,1.0]:
		var x := side*(w*0.5+0.13)
		s.box(root,Vector3(x,1.43,0),Vector3(0.14,2.86,0.28),"521925")
		for h: float in [0.24,2.47,2.85]:
			s.box(root,Vector3(x,h,0),Vector3(0.23,0.095,0.34),"c8954f")
		var plate := Vector3(0.19*side,1.24,0.15)
		s.tilted_box(root,plate,Vector3(0.22,0.22,0.07),"c28c41",Vector3(0,0,PI*0.25))
		for i: int in 10:
			var angle := TAU*i/10.0
			var loop := plate+Vector3(sin(angle)*0.098,cos(angle)*0.098-0.09,0.076)
			s.tilted_box(root,loop,Vector3(0.069,0.035,0.034),"fad17f",Vector3(0,0,-angle))
	s.box(root,Vector3(0,2.74,0),Vector3(w+0.65,0.16,0.47),"532021")
	s.box(root,Vector3(0,2.84,0),Vector3(w+0.74,0.051,0.52),"b58544")
	s.box(root,Vector3(0,0.048,0.16),Vector3(w,0.075,0.16),"f0fff6:glow")
	var rim := MeshInstance3D.new()
	var halo := QuadMesh.new()
	halo.size = Vector2((w+0.06)/0.625,2.62/0.727)
	rim.mesh = halo
	rim.position = Vector3(0,1.31,0.192)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://presentation/voxel/shaders/door_halo.gdshader")
	rim.material_override = mat
	rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(rim)


## High lattice lights. The paper is thin enough to read as backlit even
## when an eave or a row of suspended bells shades the lower wall.
func _transom(w: float, data: Dictionary) -> void:
	var wood: String = data["frame"]
	var trim: String = data["trim"]
	var gilt: String = data["gilt"]
	var bays: int = int(data["bays"])
	var step: float = w/bays
	for i: int in bays+1:
		var x := step*i-w*0.5
		s.box(root,Vector3(x,2.04,0.08),Vector3(0.18,4.12,0.22),wood)
		for y: float in [0.28,2.42,3.85]:
			s.box(root,Vector3(x,y,0.10),Vector3(0.25,0.12,0.31),gilt)
		if i==bays:
			break
		var mid := x+step*0.5
		s.box(root,Vector3(mid,3.18,0.075),Vector3(step-0.18,1.08,0.07),String(data["paper"])+":glow")
		for y: float in [2.63,3.73]:
			s.box(root,Vector3(mid,y,0.16),Vector3(step-0.09,0.11,0.08),wood)
		for col: int in 5:
			s.box(root,Vector3(mid+(col-2)*(step-0.12)/6.0,3.18,0.14),Vector3(0.046,1.04,0.06),wood)
		for y: float in [2.88,3.48]:
			s.box(root,Vector3(mid,y,0.18),Vector3(step-0.18,0.045,0.058),wood)
		s.tilted_box(root,Vector3(mid,3.18,0.23),Vector3(0.48,0.48,0.08),trim,Vector3(0,0,PI/4))
		s.tilted_box(root,Vector3(mid,3.18,0.29),Vector3(0.23,0.23,0.06),gilt,Vector3(0,0,PI/4))
	for y: float in [0.48,2.45,3.92]:
		s.box(root,Vector3(0,y,0.13),Vector3(w,0.23,0.25),trim)
		s.box(root,Vector3(0,y-0.05,0.273),Vector3(w,0.037,0.044),gilt)
	if data.get("hook",false):
		s.box(root,Vector3(0,1.77,0.13),Vector3(0.29,0.47,0.11),wood)
		s.box(root,Vector3(0,1.73,0.24),Vector3(0.096,0.21,0.14),gilt)
		s.box(root,Vector3(0,1.63,0.37),Vector3(0.07,0.076,0.28),gilt)
		s.box(root,Vector3(0,1.71,0.5),Vector3(0.07,0.21,0.07),gilt)

## Staggered, broken groups of strokes. The dark bevel below each pale gouge
## catches the flicker from the lamp. The actual words are read by inspecting it.
func _carving(w: float, y: float, cut: String, rows: int) -> void:
	var vary := Shapes.spot_rng(root.position,82)
	for row: int in rows:
		var columns := floori(w / 0.34) - vary.randi_range(0,2)
		var start := Vector3(-w*0.5+0.19+vary.randf_range(0.0,0.15),y+(rows-1)*0.18-row*0.36,0.0)
		for col: int in columns:
			if vary.randf()<0.14:
				continue
			var at := start+Vector3(col*0.34,vary.randf_range(-0.045,0.045),0.0)
			for i: int in vary.randi_range(3,5):
				var mark := at+Vector3(vary.randf_range(-0.08,0.08),vary.randf_range(-0.07,0.07),0.02+i*0.003)
				var tilt := Vector3(0,0,vary.randf_range(-0.65,0.55)+(0.0 if i%2 else PI*0.5))
				var length := vary.randf_range(0.10,0.22)
				s.tilted_box(root,mark+Vector3(0,-0.016,-0.011),Vector3(0.065,length+0.038,0.012),"291918",tilt)
				s.tilted_box(root,mark,Vector3(0.036,length,0.01),cut,tilt)

## A stepped lozenge with four hooked corners, bound edges and frayed warp.
func _woven_rug(w: float, d: float, field: String, border: String, motif: String) -> void:
	var stitch := minf(w,d)/24.0
	for i: int in range(-8,9):
		var half := 8-absi(i)
		s.box(root,Vector3(0,0.036,i*stitch),Vector3((half*2+1)*stitch,0.007,stitch),field)
		for side: int in [-1,1]:
			if side<0 and half==0:
				continue
			s.box(root,Vector3(side*half*stitch,0.043,i*stitch),Vector3(stitch,0.007,stitch),border)
			if half>=3 and (half>3 or side>0):
				s.box(root,Vector3(side*(half-3)*stitch,0.043,i*stitch),Vector3(stitch,0.007,stitch),motif)
	s.tilted_box(root,Vector3(0,0.044,0),Vector3(stitch*4,0.007,stitch*4),border,Vector3(0,PI/4,0))
	for side: float in [-1.0,1.0]:
		for i: int in floori(d/0.10):
			var length := 0.09+0.035*sin(4.6*i+side)
			s.box(root,Vector3(side*(w+length)/2,0.015,-d/2+0.05+i*0.10),Vector3(length,0.012,0.049),border)
		for z: float in [-1.0,1.0]:
			var edge := Vector3(side*(w/2-0.35),0.036,z*(d/2-0.35))
			s.box(root,edge-Vector3(side*0.37,0,0),Vector3(0.87,0.006,0.13),motif)
			s.box(root,edge-Vector3(0,0,z*0.5),Vector3(0.13,0.006,0.87),motif)
			s.tilted_box(root,edge-Vector3(0.45*side,0,0.45*z),Vector3(0.31,0.006,0.31),border,Vector3(0,PI/4,0))

## A window in a wall the view cuts low (lordhouse3.c: 向南...开了两面大窗户): its sill on what is
## left of the wall, the shutters thrown back and lying open outside it.
func _window_sill(w: float) -> void:
	s.box(root,Vector3(0,0.42,0),Vector3(w+0.2,0.1,0.5),"a37c52")
	for leaf: float in [-1.0,1.0]:
		s.tilted_box(root,Vector3(leaf*w*0.25,0.5,0.34),Vector3(w*0.44,0.05,0.5),"6e5038",Vector3(-0.2,0,0))

## Two cells thick. Face each half of the wall towards its own eave, even at
## the returns. Cut sections stop at the dark plinth and its weathered cap.
static func glazed_wall(drawer: Shapes, into: Node3D, p: Vector3, height: float, look: Dictionary, cells: Dictionary[Vector2i, String]) -> void:
	var cell := Vector2i(Vector2(p.x,p.z)*VoxelMapGeometry.UNIT)
	var tag := Shapes.place_seed(cell.x,cell.y,0,7)
	var foot := Color(String(look.get("foot","777471")))
	var plinth := foot.darkened(0.08*float(tag%3)).to_html(false)
	var h := minf(height,0.36)
	drawer.box(into,p+Vector3.UP*(h*0.375),Vector3(0.55,h*0.75,0.55),plinth)
	drawer.box(into,p+Vector3.UP*(h*0.875),Vector3(0.574,h*0.25,0.574),foot.lightened(0.12).to_html(false))
	if height<=1.0:
		return
	var along := floori(p.x*2)
	var across := floori(p.z*2)
	var yaw := 0.0
	if cells.get(cell+Vector2i(0,16),"")=="wall":
		if cells.get(cell-Vector2i(0,16),"")!="wall":
			yaw = PI
		else:
			along = floori(p.z*2)
			across = floori(p.x*2)
			yaw = PI/2 if cells.get(cell+Vector2i(16,0),"")!="wall" else -PI/2
	var saved := drawer.frame
	drawer.frame = saved*Transform3D(Basis(Vector3.UP,yaw),p)
	# Tint and damage follow larger areas of plaster. Sparse, stepped patches
	# expose short courses of brick, with the salt bloom climbing from below.
	var tones: Array = look.get("colors",["a8362a","a7392b","9c3226"])
	var patch := Shapes.place_seed(floori(along/4.0),across,3)
	var paint := String(tones[patch%tones.size()])
	drawer.box(into,Vector3(0,(height+h)*0.5,0),Vector3(0.5,height-h,0.5),paint)
	var salt := Color(String(look.get("alkali","d7bf9c")))
	var band := 0.06+0.052*(patch%6)+0.028*(tag%4)
	drawer.box(into,Vector3(0,h+band*0.5,0.256),Vector3(0.5,band,0.022),Color(paint).lerp(salt,0.45).to_html(false))
	if tag%5!=0:
		var scale := band*(0.5+0.09*(tag%7))
		drawer.box(into,Vector3(0.036*(tag%5-2),h+scale*0.5,0.268),Vector3(0.18+0.045*(tag%4),scale,0.018),salt.to_html(false))
	if patch%5==1 and tag%6!=0:
		var start := 0.58+0.16*((patch>>4)%8)
		var brick := Color(String(look.get("brick","78574b")))
		var rows := 2+(tag>>3)%4
		for row: int in rows:
			var left := 0.056*((tag>>row)%3)
			var span := 0.49-left-0.054*((tag>>(row+4))%4)
			drawer.box(into,Vector3(-0.24+left+span*0.5,start+row*0.135,0.263),Vector3(span,0.12,0.044),brick.darkened(0.12*((tag>>row)%3)).to_html(false))
	# Projecting hollow rolls sit above the pan tiles. Dark soffit, muted
	# copper undersides and the narrow ridge retain a distinct stepped edge.
	var tile := Color(String(look.get("coping","b0862c")).get_slice(":",0))
	var clay := tile.darkened(0.07*(tag%3)).to_html(false)+Shapes.GLAZED_CLAY
	var lip := tile.lightened(0.08).to_html(false)+Shapes.GLAZED_CLAY
	drawer.box(into,Vector3(0,height-0.19,0.25),Vector3(0.5,0.12,0.16),"70362b")
	drawer.box(into,Vector3(0,height-0.07,0.08),Vector3(0.5,0.14,0.66),String(look.get("eave","47544c")))
	drawer.box(into,Vector3(0,height+0.05,0.16),Vector3(0.5,0.11,0.82),clay)
	drawer.box(into,Vector3(0,height+0.17,0.035),Vector3(0.5,0.13,0.57),clay)
	drawer.box(into,Vector3(0,height+0.32,-0.16),Vector3(0.496,0.19,0.18),tile.darkened(0.08).to_html(false)+Shapes.GLAZED_CLAY)
	for roll: float in [-0.125,0.125]:
		drawer.box(into,Vector3(roll,height+0.14,0.46),Vector3(0.107,0.086,0.32),lip)
		drawer.box(into,Vector3(roll,height+0.27,0.135),Vector3(0.11,0.09,0.42),lip)
		drawer.box(into,Vector3(roll,height+0.06,0.607),Vector3(0.14,0.122,0.062),clay)
	drawer.frame = saved

## The passage spans the opening and one cell of jamb on either side. Both
## leaves fold back against the wall, keeping their studs visible on the near
## side of the court, where the lintel is cut away with the rest of the wall.
func _studded_gateway(w: float, d: float, data: Dictionary) -> void:
	var high := float(data.get("height",3.6))
	var leaf := Color(String(data.get("leaf","403735")))
	var rust := Color(String(data.get("studs","995432")))
	var jamb := (w-0.5)*0.5
	var wing := maxf(0.64,jamb-0.48)
	var origin := Vector3.BACK*(d+0.5)
	var saved := s.frame
	s.frame = saved*Transform3D(Basis.IDENTITY,origin)
	var lintel := Node3D.new()
	root.add_child(lintel)
	var geometry := root.get_parent() as VoxelMapGeometry
	if geometry!=null:
		var at := root.transform*origin
		geometry.mounted_props.append({"node":lintel,"at":Vector2(at.x,at.z)*VoxelMapGeometry.UNIT})
	var stud := rust.to_html(false)
	var glint := rust.lightened(0.27).to_html(false)+":gloss"
	var panel := leaf.to_html(false)
	var stile := leaf.darkened(0.24).to_html(false)
	var cols := maxi(3,roundi(wing/0.39))
	var rows := maxi(4,roundi(high/0.45))
	for side: float in [-1.0,1.0]:
		var pivot := Vector3(side*jamb,0,0)
		s.box(root,pivot+Vector3.UP*0.27,Vector3(0.74,0.54,1.35),"766f62")
		s.box(root,pivot+Vector3.UP*0.595,Vector3(0.81,0.13,1.43),"ae9f87")
		s.box(root,pivot+Vector3.UP*(high+0.64)*0.5,Vector3(0.56,high-0.64,1.24),"78251e")
		s.box(root,pivot+Vector3.UP*(high-0.04),Vector3(0.64,0.105,1.32),"593328")
		s.box(root,pivot+Vector3.UP*(high-0.102),Vector3(0.61,0.036,1.297),glint)
		for y: float in [0.76,high-0.25]:
			s.box(root,pivot+Vector3.UP*y,Vector3(0.58,0.116,1.28),"503a2b")
			for x: float in [-0.182,0.182]:
				s.box(root,pivot+Vector3(x,y,0),Vector3(0.062,0.061,1.324),glint)
		for y: float in [0.96,high-0.51]:
			var hinge := pivot+Vector3(side*0.315,y,-0.468)
			s.box(root,hinge,Vector3(0.157,0.32,0.336),stud)
			s.box(root,hinge,Vector3(0.169,0.063,0.359),glint)
		var mid := pivot+Vector3(side*(0.30+wing*0.5),high*0.5,-0.46)
		s.box(root,mid,Vector3(wing,high-0.16,0.245),panel)
		for edge: float in [-1.0,1.0]:
			s.box(root,mid+Vector3.RIGHT*edge*(wing*0.5-0.064),Vector3(0.128,high-0.14,0.28),stile)
		for row: int in rows:
			var y := ((row+0.5)/rows-0.5)*(high-0.23)
			s.box(root,mid+Vector3.UP*y,Vector3(wing-0.22,0.095,0.26),stile)
			for col: int in cols:
				var pin := mid+Vector3(((col+0.5)/cols-0.5)*(wing-0.28),y,0)
				s.box(root,pin,Vector3(0.145,0.143,0.308),stud)
				s.box(root,pin+Vector3.UP*0.026,Vector3(0.084,0.067,0.352),glint)
		# A chased, stepped boss on the free end, with a loose ring below.
		var boss := mid+Vector3(side*(wing*0.5-0.4),0,0)
		s.box(root,boss,Vector3(0.29,0.42,0.36),stile)
		s.box(root,boss,Vector3(0.42,0.28,0.37),stud)
		s.box(root,boss,Vector3(0.2,0.17,0.46),glint)
		for x: float in [-0.096,0.096]:
			s.box(root,boss+Vector3(x,-0.144,0),Vector3(0.054,0.23,0.445),stud)
		s.box(root,boss-Vector3.UP*0.26,Vector3(0.206,0.06,0.44),glint)
	s.box(lintel,Vector3.UP*(high+0.12),Vector3(w+0.16,0.25,1.3),"622420")
	s.box(lintel,Vector3.UP*(high+0.31),Vector3(w+0.52,0.17,1.58),"425548")
	for tier: int in 4:
		s.box(lintel,Vector3.UP*(high+0.46+0.134*tier),Vector3(w+0.72-tier*0.14,0.14,1.86-tier*0.51),"96702f"+Shapes.GLAZED_CLAY)
	var count := ceili((w+0.48)/0.25)
	for i: int in count:
		var x := ((i+0.5)/count-0.5)*(w+0.48)
		for tier: int in 3:
			s.box(lintel,Vector3(x,high+0.55+tier*0.134,0),Vector3(0.112,0.09,1.92-tier*0.51),"b78f45"+Shapes.GLAZED_CLAY)
	s.frame = saved


## 大门 (lordhouse1.c: 一扇漆黑的大门; home.c's 木门): two old leaves in a frame, the paint worn at
## the height of a hand, iron studs (`studs`: false, plain boards) and ring pulls.
func _old_gate(w: float, data: Dictionary) -> void:
	var leaf: String = String(data.get("leaf","26221f"))
	var wide: float = maxf(1.8,w-0.12)
	if data.get("open",false):
		_old_gate_open(wide,leaf,data)
		return
	s.box(root,Vector3(0,1.2,0),Vector3(wide,2.4,0.16),leaf)
	s.box(root,Vector3(0,1.2,0.09),Vector3(0.03,2.36,0.02),"141210")
	s.box(root,Vector3(0,2.46,0),Vector3(wide+0.2,0.14,0.26),"3a342c")
	for side: float in [-1.0,1.0]:
		s.box(root,Vector3(side*(wide/2+0.04),1.22,0),Vector3(0.12,2.5,0.26),"3a342c")
		# A round of paint over the leaves (`panel`) covers their raised panels and rings.
		if not data.has("panel"):
			s.box(root,Vector3(side*wide*0.1,1.1,0.1),Vector3(wide*0.14,0.5,0.012),Color(leaf).lightened(0.16).to_html(false))
			s.box(root,Vector3(side*0.16,1.2,0.1),Vector3(0.1,0.1,0.03),"8a7a52")
	var studs: Variant = data.get("studs",true)
	if studs is String or studs:
		# `studs`: true for iron, or their colour (a red gate's gilt 门钉).
		var stud: String = String(studs) if studs is String else "5a5448"
		for row: int in 4:
			for col: int in maxi(4,roundi(wide/0.36)):
				s.box(root,Vector3(-wide/2+0.2+col*(wide-0.4)/maxf(1,maxi(4,roundi(wide/0.36))-1),0.5+row*0.5,0.095),Vector3(0.05,0.05,0.03),stud)
	# Only the closed gate carries the removable crossbar.
	if data.has("brace"):
		s.box(root, Vector3(0, 1.2, -0.095), Vector3(0.048, 2.38, 0.042), "080b10")
		for side: float in [-1.0, 1.0]:
			_iron_straps(root, side * wide * 0.25, wide * 0.5, side, data["brace"])
		s.box(root, Vector3(0, 1.26, -0.228), Vector3(wide * 0.44, 0.138, 0.132), "ae8450")
	if data.has("text"):
		# A great character painted across the leaves (mstreet3.c: 一扇门上面写著一个大大的「当」字),
		# on a round of pale paint (`panel`), in `letters`, `text_y` up the door (lower, the door's
		# name over the doorway leaves it clear).
		var text_y: float = float(data.get("text_y",1.45))
		var round: float = float(data.get("panel_size",1.0))
		if data.has("panel"):
			s.box(root,Vector3(0,text_y,0.1),Vector3(1.0,1.0,0.02)*Vector3(round,round,1),String(data["panel"]))
			s.box(root,Vector3(0,text_y,0.1),Vector3(1.16,0.8,0.02)*Vector3(round,round,1),String(data["panel"]))
		var title := Label3D.new()
		title.text = TranslationServer.translate(String(data["text"]))
		title.position = Vector3(0,text_y,0.13)
		title.pixel_size = float(data.get("pixel_size",0.016))
		title.font_size = 56
		title.outline_size = 0
		title.modulate = Color(String(data.get("letters","2a2622")))
		root.add_child(title)

func _iron_straps(parent: Node3D, x: float, span: float, side: float, metal: String) -> void:
	for y: float in [0.43, 1.22, 2.04]:
		s.box(parent, Vector3(x, y, -0.109), Vector3(span * 0.94, 0.142, 0.075), "594636")
		for i: int in 4:
			s.box(parent, Vector3(x + (i - 1.5) * span * 0.254, y, -0.165), Vector3.ONE * 0.076, metal)
		s.box(parent, Vector3(x + side * span * 0.484, y, -0.136), Vector3(0.124, 0.278, 0.113), metal)
	s.box(parent, Vector3(x - side * span * 0.26, 1.25, -0.141), Vector3(0.22, 0.35, 0.142), metal)

## The same gate standing open (a door look's `open`, shown while the door is open): its two leaves
## swung out on their hinges past square, their painted faces turned along the street, each with
## the gate's `text` on its round of `panel`, so the great character is still read from the street.
func _old_gate_open(wide: float, leaf: String, data: Dictionary) -> void:
	var span: float = wide/2-0.04
	for side: float in [-1.0,1.0]:
		s.box(root,Vector3(side*(wide/2+0.04),1.22,0),Vector3(0.12,2.5,0.26),"3a342c")
		var hinge := Node3D.new()
		hinge.position = Vector3(side*(wide/2-0.02),0,0.1)
		hinge.rotation.y = side*deg_to_rad(100.0)
		root.add_child(hinge)
		s.box(hinge,Vector3(-side*span/2,1.2,0),Vector3(span,2.4,0.12),leaf)
		if data.has("brace"):
			_iron_straps(hinge, -side * span * 0.5, span, side, data["brace"])
		s.box(hinge,Vector3(-side*span*0.5,1.1,0.065),Vector3(span*0.7,0.5,0.012),Color(leaf).lightened(0.16).to_html(false))
		if data.has("text"):
			if data.has("panel"):
				s.box(hinge,Vector3(-side*span/2,1.5,0.07),Vector3(span*0.82,span*0.82,0.02),String(data["panel"]))
			var title := Label3D.new()
			title.text = TranslationServer.translate(String(data["text"]))
			title.position = Vector3(-side*span/2,1.5,0.085)
			title.pixel_size = minf(float(data.get("pixel_size",0.016))*0.8,0.0135)
			title.font_size = 56
			title.outline_size = 0
			title.modulate = Color(String(data.get("letters","2a2622")))
			hinge.add_child(title)
	s.box(root,Vector3(0,2.46,0),Vector3(wide+0.2,0.14,0.26),"3a342c")

## A lamp's reach and its day and night strength; `flicker` makes its flame waver (灯火摇曳).
## 纯金铸成的长灯架上挂了一排饰丽的宫灯 (晚月庄's corridors): a gilded standard on a square foot,
## its arm hung with two palace lanterns (lacquered frames, glowing paper sides, red tassels);
## one light for the pair.
## A crouching guardian on its plinth, facing +z, in its own greys; `colors` (plinth, body, light,
## dark — an iron lion in blacks) recolours it; `standing` (w_street1.c: 姿势是立著的, 而且大小要
## 大得多): upright on its four legs, head high, half again as tall; `mark`: the character cut in
## its forehead.
func _stone_lion(data: Dictionary) -> void:
	var tones: Array = data.get("colors",[]).duplicate()
	for missing: int in range(tones.size(),4):
		tones.append(["8f8f86","b1b0a4","b8b7ab","9d9c90"][missing])
	if data.has("patina"):
		_bronze_guardian(tones,String(data["patina"]),data.get("mirror",false),data.get("cub",false))
		return
	var plinth: String = String(tones[0])
	var body: String = String(tones[1])
	var light: String = String(tones[2])
	var dark: String = String(tones[3])
	if not data.has("colors") and not data.get("standing",false):
		# The lion every region has had: its eight shades as they were.
		s.box(root,Vector3(0,0.25,0),Vector3(0.9,0.5,0.9),"8f8f86")
		s.box(root,Vector3(0,0.53,0),Vector3(1.0,0.08,1.0),"a3a398")
		s.box(root,Vector3(0,0.95,-0.12),Vector3(0.62,0.72,0.62),"b1b0a4")
		s.box(root,Vector3(0,1.48,0.10),Vector3(0.58,0.52,0.50),"b8b7ab")
		s.box(root,Vector3(0,1.62,0.05),Vector3(0.74,0.36,0.44),"9d9c90")
		s.box(root,Vector3(0,1.40,0.37),Vector3(0.30,0.18,0.10),"8e8d82")
		for x: float in [-0.17,0.17]:
			s.box(root,Vector3(x,0.72,0.26),Vector3(0.18,0.38,0.22),"a9a89c")
		s.box(root,Vector3(-0.24 if data.get("mirror",false) else 0.24,0.70,0.36),Vector3(0.24,0.20,0.24),"9a998d")
		return
	if data.get("standing",false):
		s.box(root,Vector3(0,0.3,0),Vector3(1.1,0.6,1.5),plinth)
		s.box(root,Vector3(0,0.64,0),Vector3(1.2,0.08,1.6),light)
		for x: float in [-0.26,0.26]:
			for z: float in [-0.45,0.4]:
				s.box(root,Vector3(x,1.08,z),Vector3(0.22,0.8,0.24),dark)
		s.box(root,Vector3(0,1.72,-0.08),Vector3(0.78,0.74,1.3),body)
		s.box(root,Vector3(0,2.0,0.0),Vector3(0.62,0.3,0.8),light)
		# The mane in curls, the head raised, the jaw open, the tail curled over the back.
		for curl: int in 8:
			var a: float = curl*TAU/8.0
			s.box(root,Vector3(cos(a)*0.4,2.2+sin(a)*0.34,0.5),Vector3(0.2,0.2,0.2),dark if curl%2 else light)
		s.box(root,Vector3(0,2.32,0.66),Vector3(0.6,0.56,0.5),light)
		s.box(root,Vector3(0,2.1,0.95),Vector3(0.34,0.2,0.16),dark)
		s.box(root,Vector3(0,2.5,0.9),Vector3(0.44,0.2,0.1),body)
		for x: float in [-0.16,0.16]:
			s.box(root,Vector3(x,2.46,0.92),Vector3(0.08,0.08,0.04),"2a2622")
		s.tilted_box(root,Vector3(0,2.3,-0.7),Vector3(0.14,0.7,0.14),dark,Vector3(-0.6,0,0))
		if data.has("mark"):
			var mark := Label3D.new()
			mark.text = tr(String(data["mark"]))
			mark.position = Vector3(0,2.62,0.92)
			mark.pixel_size = 0.004
			mark.font_size = 44
			mark.outline_size = 0
			mark.modulate = Color("3a3a36")
			root.add_child(mark)
		return
	s.box(root,Vector3(0,0.25,0),Vector3(0.9,0.5,0.9),plinth)
	s.box(root,Vector3(0,0.53,0),Vector3(1.0,0.08,1.0),light)
	s.box(root,Vector3(0,0.95,-0.12),Vector3(0.62,0.72,0.62),body)
	s.box(root,Vector3(0,1.48,0.10),Vector3(0.58,0.52,0.50),light)
	s.box(root,Vector3(0,1.62,0.05),Vector3(0.74,0.36,0.44),dark)
	s.box(root,Vector3(0,1.40,0.37),Vector3(0.30,0.18,0.10),dark)
	for x: float in [-0.17,0.17]:
		s.box(root,Vector3(x,0.72,0.26),Vector3(0.18,0.38,0.22),body)
	# The ball under one forepaw; `mirror`: the other paw (the pair either side of a door).
	s.box(root,Vector3(-0.24 if data.get("mirror",false) else 0.24,0.70,0.36),Vector3(0.24,0.20,0.24),dark)

## A cast guardian. The high points of the forehead and nose are polished
## bright by passing hands, the green patina survives between the curls.
func _bronze_guardian(tones: Array, patina: String, mirror: bool, cub: bool) -> void:
	var stone := Color(String(tones[0]))
	var body := String(tones[1])
	var rubbed := String(tones[2])+":gloss"
	var dark := String(tones[3])
	var brass := Color(body).lerp(Color(String(tones[2])),0.54).to_html(false)+":gloss"
	var direction := -1.0 if mirror else 1.0
	var edge := stone.darkened(0.29).to_html(false)
	s.box(root,Vector3(0,0.09,0),Vector3(1.46,0.18,1.46),edge)
	s.box(root,Vector3(0,0.21,0),Vector3(1.39,0.09,1.39),String(tones[0]))
	s.box(root,Vector3(0,0.4,0),Vector3(1.18,0.32,1.18),edge)
	s.box(root,Vector3(0,0.54,0),Vector3(1.31,0.11,1.31),String(tones[0]))
	s.box(root,Vector3(0,0.64,0),Vector3(1.44,0.115,1.44),stone.lightened(0.13).to_html(false))
	for i: int in 4:
		var at := (i-1.5)*0.285
		s.box(root,Vector3(at,0.4,0),Vector3(0.11,0.193,1.24),String(tones[0]))
		s.box(root,Vector3(0,0.4,at),Vector3(1.24,0.193,0.11),String(tones[0]))
	# Haunches, the raised paw on a pierced ball and the curled tail.
	s.box(root,Vector3(0,1.23,-0.13),Vector3(0.71,0.95,0.72),body)
	s.box(root,Vector3(0,1.56,0),Vector3(0.8,0.61,0.64),dark)
	for side: float in [-1.0,1.0]:
		var x := 0.31*side
		s.box(root,Vector3(x,1.02,-0.26),Vector3(0.41,0.57,0.6),dark)
		s.box(root,Vector3(x*1.19,1.17,-0.27),Vector3(0.32,0.39,0.44),body)
		s.box(root,Vector3(x,0.797,-0.04),Vector3(0.43,0.19,0.54),patina)
		var lift := 0.315 if side==direction else 0.0
		if lift>0 and cub:
			# A cub rolling over, little paws up against the guardian.
			var back := Vector3(x,0.826,0.476)
			s.box(root,back,Vector3(0.43,0.245,0.29),patina)
			s.box(root,back+Vector3(direction*0.085,0.04,0.09),Vector3(0.26,0.23,0.18),body)
			var face := back+Vector3(direction*0.174,0.061,0.112)
			s.box(root,face,Vector3(0.277,0.24,0.23),dark)
			for ear: int in [-1,1]:
				s.box(root,face+Vector3(ear*0.118,0.114,0),Vector3(0.092,0.098,0.125),brass)
				s.box(root,face+Vector3(ear*0.065,0.021,0.117),Vector3(0.034,0.037,0.03),rubbed)
				s.box(root,back+Vector3(-direction*0.154,0.102,ear*0.088),Vector3(0.092,0.197,0.08),brass)
			s.box(root,face+Vector3(0,-0.052,0.113),Vector3(0.116,0.089,0.08),body)
		elif lift>0:
			s.box(root,Vector3(x,0.854,0.427),Vector3(0.365,0.27,0.305),patina)
			s.box(root,Vector3(x,0.854,0.427),Vector3(0.293,0.34,0.375),brass)
			s.box(root,Vector3(x,0.854,0.427),Vector3(0.392,0.068,0.39),dark)
		s.box(root,Vector3(x,1.26+lift*0.5,0.24),Vector3(0.25,0.81-lift,0.251),body)
		s.box(root,Vector3(x,0.86+lift,0.362),Vector3(0.317,0.23,0.378),dark)
		for toe: int in 3:
			s.box(root,Vector3(x+(toe-1)*0.109,0.791+lift,0.54),Vector3(0.097,0.158,0.178),brass if toe==1 else body)
	for i: int in 8:
		s.box(root,Vector3(direction*(0.19+i*0.048),0.95+i*0.077,-0.512),Vector3(0.172,0.21,0.16),patina if i<4 else body)
	s.box(root,Vector3(direction*0.495,1.565,-0.468),Vector3(0.255,0.236,0.231),brass)
	var saved := s.frame
	s.frame = saved*Transform3D(Basis(Vector3.UP,direction*0.16),Vector3(0,2.04,0.068))
	s.box(root,Vector3(0,0,-0.13),Vector3(0.912,0.79,0.702),dark)
	s.box(root,Vector3(0,0.04,0.153),Vector3(0.72,0.725,0.5),brass)
	for band: int in 3:
		for i: int in 12:
			var theta := TAU*(i+0.38*band)/12.0
			var rim := Vector3(cos(theta),sin(theta),0)
			var centre := rim*(0.51-0.05*band)+Vector3(0,0,-0.366+0.263*band)
			s.box(root,centre,Vector3(0.235,0.234,0.247),patina if (band+i)%4==1 else body)
			s.box(root,centre+rim*0.109+Vector3.BACK*0.053,Vector3(0.126,0.121,0.149),brass if rim.y>0 else dark)
	s.box(root,Vector3(0,0.315,0.259),Vector3(0.43,0.17,0.349),rubbed)
	s.box(root,Vector3(0,-0.224,0.41),Vector3(0.416,0.177,0.285),"271e1b")
	s.box(root,Vector3(0,-0.349,0.39),Vector3(0.43,0.116,0.298),brass)
	for side: float in [-1.0,1.0]:
		s.box(root,Vector3(side*0.411,0.36,0.025),Vector3(0.158,0.235,0.187),body)
		s.box(root,Vector3(side*0.184,0.147,0.418),Vector3(0.19,0.15,0.099),dark)
		s.box(root,Vector3(side*0.155,0.149,0.473),Vector3(0.084,0.072,0.051),"191a17")
		s.box(root,Vector3(side*0.216,0.257,0.428),Vector3(0.24,0.094,0.14),rubbed)
		s.box(root,Vector3(side*0.148,-0.056,0.441),Vector3(0.246,0.223,0.218),brass)
		s.box(root,Vector3(side*0.151,-0.19,0.532),Vector3(0.068,0.112,0.061),rubbed)
	s.box(root,Vector3(0,0.081,0.485),Vector3(0.158,0.11,0.161),rubbed)
	s.box(root,Vector3(0,0.001,0.554),Vector3(0.207,0.1,0.115),dark)
	s.box(root,Vector3(0,-0.485,0.347),Vector3(0.232,0.173,0.185),patina)
	s.frame = saved

## 大皮鼓 (court1.c: 门口有一面大皮鼓, 让百姓击鼓申冤用的): a great drum on its stand, red body
## with brass studs, the hide pale, a mallet leaning on the frame.
func _drum(w: float, d: float, data: Dictionary) -> void:
	var red: String = String(data.get("body","9a2e24"))
	var frame: String = String(data.get("frame","5a3a28"))
	var r: float = minf(w,d)*0.42
	for x: float in [-w*0.4,w*0.4]:
		s.box(root,Vector3(x,0.5,0),Vector3(0.12,1.0,0.5),frame)
	s.box(root,Vector3(0,0.3,0),Vector3(w*0.9,0.1,0.14),frame)
	for i: int in 3:
		var a: float = i*PI/3.0
		s.tilted_box(root,Vector3(0,1.0,0),Vector3(r*2,0.6,r*2*0.82),red,Vector3(PI/2,a,0))
	s.tilted_box(root,Vector3(0,1.0,0.31),Vector3(r*1.7,r*1.7,0.03),String(data.get("hide","e8d8b0")),Vector3(0,0,PI/4))
	s.tilted_box(root,Vector3(0,1.0,-0.31),Vector3(r*1.7,r*1.7,0.03),String(data.get("hide","e8d8b0")),Vector3(0,0,PI/4))
	for stud: int in 10:
		var a: float = stud*TAU/10.0
		s.box(root,Vector3(cos(a)*r*0.95,1.0+sin(a)*r*0.95,0.3),Vector3(0.05,0.05,0.05),"d6b25a")
	s.tilted_box(root,Vector3(w*0.4,0.7,0.3),Vector3(0.05,0.9,0.05),"c8a870",Vector3(0,0,0.5))
	s.box(root,Vector3(w*0.4-0.2,1.1,0.3),Vector3(0.1,0.12,0.1),"8a2a22")

func _lamp_stand(data: Dictionary) -> void:
	var gold: String = String(data.get("gold","c9a24a"))
	var dark: String = String(data.get("shade","a07a32"))
	s.box(root,Vector3(0,0.08,0),Vector3(0.46,0.16,0.46),dark)
	s.box(root,Vector3(0,0.2,0),Vector3(0.3,0.1,0.3),gold)
	s.box(root,Vector3(0,1.55,0),Vector3(0.1,2.8,0.1),gold)
	for y: float in [0.9,1.9]:
		s.box(root,Vector3(0,y,0),Vector3(0.16,0.08,0.16),dark)
	s.box(root,Vector3(0,2.92,0),Vector3(1.3,0.08,0.08),gold)
	s.box(root,Vector3(0,3.0,0),Vector3(0.14,0.14,0.14),dark)
	var paper: String = String(data.get("paper","f0c878:glow"))
	for side: float in [-0.56,0.56]:
		var at := Vector3(side,2.45,0)
		s.box(root,at+Vector3(0,0.36,0),Vector3(0.03,0.2,0.03),gold)
		s.box(root,at,Vector3(0.36,0.44,0.36),paper)
		for y: float in [-0.25,0.25]:
			s.box(root,at+Vector3(0,y,0),Vector3(0.46,0.06,0.46),"8a2a22")
		for x: float in [-0.2,0.2]:
			for z: float in [-0.2,0.2]:
				s.box(root,at+Vector3(x,0,z),Vector3(0.05,0.5,0.05),"8a2a22")
		s.box(root,at+Vector3(0,-0.42,0),Vector3(0.05,0.3,0.05),"c8382a")
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0,2.4,0)
	lamp.light_color = Color("ffc878")
	root.add_child(lamp)
	_set_lamp(root,0.6,2.4,5.0,float(data.get("flicker",0.04)))

## gate.c: 门口挂著两串灯笼 — a red post with a string of lanterns down from its bracket
## (`count`), the lowest lit at night.
func _lantern_post(data: Dictionary) -> void:
	if data.has("finial"):
		_court_lantern(data)
		return
	if data.has("ribbed"):
		_paper_lamp(data,true)
		return
	if data.has("tie"):
		# The arm faces out from the stall so the silk clears the shade.
		var height: float = float(data["height"])
		var at: Array = data["at"]
		ties[String(data["tie"])] = [at[0],at[1],height]
		s.box(root,Vector3(0,0.19,0),Vector3(0.48,0.38,0.48),"7f6952")
		s.box(root,Vector3(0,0.43,0),Vector3(0.55,0.11,0.55),"a48c6f")
		s.box(root,Vector3(0,height/2,0),Vector3(0.147,height,0.147),"7e3525")
		for y: float in [0.58,0.68,height-0.48,height-0.36,height]:
			s.box(root,Vector3(0,y,0),Vector3(0.193,0.065,0.193),"da9443")
		s.box(root,Vector3(0,height+0.08,0),Vector3(0.22,0.16,0.22),"774231")
		s.box(root,Vector3(-0.22,height-0.42,0),Vector3(0.86,0.095,0.10),"622d22")
		s.tilted_box(root,Vector3(-0.196,height-0.61,0),Vector3(0.052,0.53,0.08),"b4692e",Vector3(0,0,0.79))
		var hook := Vector3(-0.54,height-0.45,0)
		var shade: String = String(data.get("lamp","f75221"))+":glow"
		const Market = preload("res://presentation/voxel/props/voxel_market.gd")
		for i: int in int(data.get("count",2)):
			Market.silk(s,root,ambience,hook-Vector3.UP*i*0.95,shade,1.05)
		var light := OmniLight3D.new()
		light.position = hook-Vector3.UP*1.29
		light.light_color = Color(String(data.get("glow","ffad63")))
		root.add_child(light)
		_set_lamp(root,0.4,2.0,4.5,0.04)
		return
	s.box(root,Vector3(0,0.1,0),Vector3(0.4,0.2,0.4),"6a6258")
	s.box(root,Vector3(0,1.6,0),Vector3(0.14,3.2,0.14),"8a2a22")
	s.box(root,Vector3(0.3,3.15,0),Vector3(0.7,0.1,0.1),"8a2a22")
	var count: int = int(data.get("count",3))
	var paper: String = String(data.get("lamp","d8452f"))+":glow"
	for i: int in count:
		var at := Vector3(0.55,2.75-i*0.52,0)
		s.box(root,at+Vector3(0,0.28,0),Vector3(0.03,0.12,0.03),"594732")
		s.box(root,at,Vector3(0.36,0.38,0.36),paper)
		for y: float in [-0.2,0.2]:
			s.box(root,at+Vector3(0,y,0),Vector3(0.3,0.05,0.3),"2a2420")
		s.box(root,at+Vector3(0,0,0.185),Vector3(0.14,0.18,0.01),"f2d27a")
	s.box(root,Vector3(0.55,2.75-count*0.52+0.2,0),Vector3(0.04,0.22,0.04),String(data.get("tassel","c8382a")))
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0.55,2.2,0)
	lamp.light_color = Color(String(data.get("glow","ff9a68")))
	root.add_child(lamp)
	if data.get("dim",false):
		_set_lamp(root,0.3,1.0,4.0,0.3)
	else:
		_set_lamp(root,0.5,2.0,4.5,0.05)

## A single faceted court light under a gilt finial. The paper is brighter
## in the middle, the four pendant knots answer the wind at different times.
func _court_lantern(data: Dictionary) -> void:
	var high := float(data.get("height",3.35))
	var gold := String(data["finial"])+":gloss"
	var shade := Color(String(data.get("lamp","ffac53")))
	var tassel := String(data.get("tassel","b9301f"))
	var lacquer := "772920"
	var rail := "50251d"
	var cap := Vector3.UP*high
	s.box(root,Vector3.UP*0.12,Vector3(0.788,0.24,0.788),"6b6258")
	s.box(root,Vector3.UP*0.27,Vector3(0.68,0.1,0.68),"afa693")
	s.box(root,Vector3.UP*0.448,Vector3(0.492,0.268,0.492),"74685e")
	s.box(root,Vector3.UP*0.59,Vector3(0.575,0.102,0.575),"b5a993")
	var housing := Node3D.new()
	housing.set_meta("light_fixture",true)
	root.add_child(housing)
	s.box(housing,Vector3.UP*(high-0.75)*0.5,Vector3(0.184,high-0.75,0.184),lacquer)
	for y: float in [0.714,0.85,high-1.33,high-1.205]:
		s.box(housing,Vector3.UP*y,Vector3(0.231,0.064,0.231),gold)
	for i: int in 3:
		var w := 0.322+0.191*i
		s.box(housing,cap-Vector3.UP*(1.166-i*0.093),Vector3(w,0.106,w),rail if i!=1 else gold)
	for i: int in 7:
		var tint := shade.lerp(Color("d75620"),absf(i-3)*0.21)
		s.box(housing,cap-Vector3.UP*(0.875-0.10*i),Vector3(0.575,0.1,0.575),tint.to_html(false)+":glow")
	for y: float in [0.967,0.193]:
		s.box(housing,cap-Vector3.UP*y,Vector3(0.806,0.078,0.806),lacquer)
		s.box(housing,cap-Vector3.UP*(y+0.043),Vector3(0.833,0.032,0.833),gold)
	for x: float in [-1.0,1.0]:
		for z: float in [-1.0,1.0]:
			s.box(housing,cap+Vector3(x*0.292,-0.58,z*0.292),Vector3(0.064,0.745,0.064),rail)
			var cord := Node3D.new()
			cord.position = cap+Vector3(x*0.364,-1.02,z*0.364)
			root.add_child(cord)
			s.box(cord,Vector3.DOWN*0.072,Vector3(0.035,0.148,0.035),tassel)
			s.box(cord,Vector3.DOWN*0.154,Vector3(0.082,0.082,0.082),gold)
			for j: int in 3:
				var length := 0.275-0.04*absf(j-1)
				s.box(cord,Vector3((j-1)*0.032,-0.19-length*0.5,0),Vector3(0.03,length,0.048),tassel)
			if ambience!=null:
				ambience.sway(cord,root.position.x*0.61+root.position.z*0.283+x*0.4+z*0.23,0.26)
	for i: int in 4:
		var w := 0.943-i*0.191
		s.box(housing,cap+Vector3.UP*(-0.124+i*0.081),Vector3(w,0.086,w),rail if i%2==0 else gold)
	s.box(housing,cap+Vector3.UP*0.227,Vector3(0.158,0.204,0.158),gold)
	s.box(housing,cap+Vector3.UP*0.35,Vector3(0.088,0.11,0.088),gold)
	var light := OmniLight3D.new()
	# Shine below the shade, clear of the central post and its shadow.
	light.position = Vector3(0,minf(high-1.31,1.74),0.31)
	light.light_color = Color(String(data.get("glow","ff9346")))
	root.add_child(light)
	_set_lamp(root,0.39,3.15,6.5,0.065)

## A paper shade with dark lacquer hoops. Keep the dyed folds visible after the
## flame goes out. Both the post and ceiling version swing from the same hook.
func _paper_lamp(data: Dictionary, post: bool) -> void:
	var height := float(data.get("height",3.1))
	var hook := Vector3(0,height,0)
	if post:
		s.box(root,Vector3(0,0.21,0),Vector3(0.46,0.42,0.46),"4b4849")
		s.box(root,Vector3(0,height/2,0),Vector3(0.14,height+0.3,0.14),"46191a")
		for y: float in [0.49,0.61,height-0.31,height+0.12]:
			s.box(root,Vector3(0,y,0),Vector3(0.21,0.064,0.21),"96663a")
		s.box(root,hook+Vector3(0.28,0,0),Vector3(1.05,0.1,0.12),"581d1a")
		s.tilted_box(root,hook+Vector3(0.22,-0.24,0),Vector3(0.61,0.08,0.08),"986032",Vector3(0,0,0.79))
		hook.x += 0.67
	else:
		s.box(root,hook+Vector3.UP*0.39,Vector3(0.03,0.84,0.03),"5c3829")
	var lit: bool = data.get("lit",true)
	var shade := Node3D.new()
	root.add_child(shade)
	shade.position = hook
	shade.scale = Vector3.ONE*float(data["ribbed"])
	shade.set_meta("light_fixture",true)
	var dye := Color(String(data.get("paper",data.get("lamp","bc271c"))))
	s.box(shade,Vector3(0,-0.1,0),Vector3(0.032,0.2,0.032),"6f4530")
	for j: int in 9:
		var y := (j-4)/4.0
		var r := 0.53-0.16*y*y
		var tint := dye.lerp(Color("ffad52"),0.49*(1.0-absf(y))) if lit else dye.darkened(0.52)
		s.box(shade,Vector3(0,-0.52+y*0.29,0),Vector3(r,0.069,r),tint.to_html(false)+(":glow" if lit else ""))
	for y: float in [-0.17,-0.87]:
		s.box(shade,Vector3(0,y,0),Vector3(0.37,0.063,0.37),"29191a")
		s.box(shade,Vector3(0,y+0.035,0),Vector3(0.4,0.022,0.4),"d89e55")
	for j: int in 3:
		s.box(shade,Vector3((j-1)*0.041,-1.06,0),Vector3(0.029,0.32-j*0.045,0.034),"a73b24")
	if ambience != null:
		ambience.sway(shade,root.position.x*0.4+root.position.z*0.83,0.072)
	if lit:
		var lamp := OmniLight3D.new()
		root.add_child(lamp)
		lamp.position = hook-Vector3.UP*0.94
		lamp.light_color = Color(String(data.get("glow","ff6533")))
		_set_lamp(root,1.25,2.25,5.8,0.07)

func _set_lamp(node: Node3D, day: float, night: float, radius: float, flicker: float = 0.0) -> void:
	for child: Node in node.get_children():
		if child is OmniLight3D:
			(child as OmniLight3D).omni_range = radius
			child.set_meta("day_energy",day)
			child.set_meta("night_energy",night)
			if flicker > 0.0:
				child.set_meta("flicker",flicker)


## A weathered lock, but a pivot still in use. All the ironwork moves
## with the leaf. The lintel and the tile drip stay on the jamb.
func _oiled_gate(leaf: Node3D, w: float, glaze: String) -> void:
	for side: float in [-1.0,1.0]:
		var x := (w*0.5+0.08)*side
		s.box(root,Vector3(x,1.43,0),Vector3(0.23,2.86,0.4),"703326")
		s.box(root,Vector3(x,0.21,0),Vector3(0.34,0.42,0.47),"686255")
		s.box(root,Vector3(x,2.62,0.14),Vector3(0.42,0.23,0.54),"365951")
	s.box(root,Vector3(0,2.888,0),Vector3(w+0.68,0.24,0.55),"7a3827")
	var cols := ceili((w+0.95)/0.31)
	for i: int in cols:
		var x := (i-(cols-1)*0.5)*0.31
		var lip := Vector3(x,3.02+0.06*maxi(0,2-mini(i,cols-1-i)),0.31)
		s.box(root,lip,Vector3(0.31,0.13,1.16),"453a33")
		s.box(root,lip+Vector3(0,0.115,-0.12),Vector3(0.31,0.14,0.86),glaze+":gloss")
		s.box(root,lip+Vector3(0,0.245,-0.27),Vector3(0.133,0.15,0.69),"a97939:gloss")
		s.box(root,lip+Vector3(0,0.039,0.48),Vector3(0.161,0.19,0.28),"936639:gloss")
	for y: float in [0.44,2.18]:
		var pivot := Vector3(-w*0.475,y,0.18)
		s.box(leaf,pivot,Vector3(0.126,0.38,0.131),"211c1c:gloss")
		s.box(leaf,pivot+Vector3(0.028,0,0.074),Vector3(0.041,0.24,0.016),"d0a360:gloss")
		s.box(leaf,pivot+Vector3(0.29,0,0.014),Vector3(0.52,0.11,0.069),"453328")
		for bolt: int in 3:
			s.box(leaf,pivot+Vector3(0.142+bolt*0.168,0,0.059),Vector3.ONE*0.057,"9a6d37")
	s.box(leaf,Vector3(0,1.19,0.22),Vector3(0.44,0.087,0.084),"786143")
	s.box(leaf,Vector3(0.03,1.039,0.255),Vector3(0.32,0.206,0.14),"9e6934")
	s.box(leaf,Vector3(0.081,1.003,0.332),Vector3(0.192,0.074,0.023),"497461")
	s.box(leaf,Vector3(-0.034,1.066,0.338),Vector3(0.037,0.085,0.031),"3b2821")


## Exposed wood follows the vertical grain in broken islands below
## the lowest rail, thinning to pinholes around the brass bosses.
func _weathered_lacquer(w: float, tints: Array) -> void:
	if tints.is_empty():
		return
	var rng := Shapes.spot_rng(root.global_position,3801)
	for side: float in [-1.0,1.0]:
		for i: int in 13:
			var x := side*rng.randf_range(0.046,w*0.5-0.21)
			var bottom := rng.randf_range(0.029,0.31) if i<9 else rng.randf_range(0.4,1.78)
			for j: int in rng.randi_range(2,6):
				var chip := Vector3(x+rng.randf_range(-0.06,0.06),bottom+j*0.065,0.101+j*0.002)
				s.box(root,chip,Vector3(rng.randf_range(0.047,0.13),0.086,0.012),tints[rng.randi()%tints.size()])
		for row: int in 5:
			for col: int in 3:
				var boss := Vector3(side*(0.105+col*(w-0.8)*0.19),0.596+row*0.345,0.143)
				s.box(root,boss,Vector3.ONE*0.094,"783e1d")
				s.box(root,boss+Vector3.BACK*0.045,Vector3.ONE*0.068,"c48e43:gloss")
		var centre := Vector3(side*0.219,1.149,0.163)
		s.box(root,centre,Vector3(0.224,0.223,0.104),"694e35")
		for i: int in 8:
			var angle := i*PI*0.25
			s.box(root,centre+Vector3(cos(angle)*0.095,sin(angle)*0.095-0.088,0.094),Vector3.ONE*0.074,"cea152:gloss")

