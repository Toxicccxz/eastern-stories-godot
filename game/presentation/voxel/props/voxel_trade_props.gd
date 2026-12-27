extends RefCounted

## Furnishings for shops, workshops and public halls. Positions and blocking boxes
## come from Furnishings; these reusable forms contain no region or gameplay logic.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const Chimes = preload("res://presentation/voxel/props/voxel_chimes.gd")
const Weaver = preload("res://presentation/voxel/props/voxel_weaver.gd")
const Salon = preload("res://presentation/voxel/props/voxel_salon.gd")
const Counting = preload("res://presentation/voxel/props/voxel_counting_desk.gd")
const Fittings = preload("res://presentation/voxel/props/voxel_craft_fittings.gd")
const Mill = preload("res://presentation/voxel/props/voxel_grain_mill.gd")
const Magistrate = preload("res://presentation/voxel/props/voxel_magistrate.gd")
const HotIron = preload("res://presentation/voxel/props/voxel_hot_iron.gd")
const Town = preload("res://presentation/voxel/props/voxel_town.gd")
const Arsenal = preload("res://presentation/voxel/props/voxel_arsenal.gd")
var irons: Array[HotIron] = []
var s: Shapes
var root: Node3D
var rng: RandomNumberGenerator
var ambience: VoxelAmbience

## Whether a shelf's `slot` of `slots` holds one of `books` spread evenly along them: exactly
## `books` slots do.
static func book_at(slot: int, slots: int, books: int) -> bool:
	return floori(float(slot)*books/slots) != floori(float(slot+1)*books/slots)

func draw(shapes: Shapes, parent: Node3D, data: Dictionary, w: float, d: float) -> bool:
	s = shapes
	root = parent
	var wood: String = String(data.get("wood","806044"))
	var cloth: String = String(data.get("cloth","728478"))
	match String(data["kind"]):
		"shop_counter":
			if data.get("counting",false):
				Counting.new(s,root).draw(w,d,wood,cloth,String(data.get("goods","coins")))
				return true
			s.box(root,Vector3(0,0.57,0),Vector3(w,1.14,d),wood)
			s.box(root,Vector3(0,1.18,0),Vector3(w+0.06,0.13,d+0.06),"ad875c")
			for i: int in maxi(1,floori(w/0.8)):
				s.box(root,Vector3(-w/2+0.40+i*0.8,0.58,d/2+0.014),Vector3(0.62,0.77,0.028),"654a36")
			if data.get("goods","") == "joss":
				_joss_counter(w,d)
				return true
			# Ledger, abacus, sign and a working surface suited to the business.
			_book(Vector3(-w*0.25,1.30,0),cloth)
			s.box(root,Vector3(w*0.25,1.30,0),Vector3(0.75,0.06,d*0.70),"4b4031")
			for i: int in 7:
				for j: int in 2:
					s.box(root,Vector3(w*0.25-0.29+i*0.095,1.35,(j-0.5)*0.12),Vector3(0.055,0.055,0.07),"b79c66")
			var goods: String = String(data.get("goods","coins"))
			for i: int in 3:
				var p := Vector3(-0.38+i*0.35,1.27,0)
				if goods=="herbs":
					s.box(root,p+Vector3(0,0.06,0),Vector3(0.28,0.12,0.32),"cbbb8f")
					s.box(root,p+Vector3(0,0.13,0),Vector3(0.18,0.04,0.21),"738256")
				elif goods=="tea":
					s.box(root,p+Vector3(0,0.12,0),Vector3(0.18,0.24,0.18),["5d7f78","8b5440","3f5a52"][i])
					s.box(root,p+Vector3(0,0.26,0),Vector3(0.1,0.04,0.1),"3d3530")
				elif goods=="books":
					s.box(root,p+Vector3(0,0.05+i*0.03,0),Vector3(0.3,0.1+i*0.06,0.22),["4e6967","ad8055","c9b98e"][i])
				elif goods=="meat":
					s.box(root,p+Vector3(0,0.06,0),Vector3(0.3,0.1,0.24),["9e3a32","b5473b","c4655a"][i])
					s.box(root,p+Vector3(0.05,0.12,0),Vector3(0.1,0.03,0.2),"e6d6c2")
				elif goods=="cloth":
					s.box(root,p+Vector3(0,0.05+i*0.02,0),Vector3(0.3,0.1,0.36),["4a6f8f","b4473a","d6b862"][i])
				elif goods=="boots":
					# A pair of boots set out on the counter (boots.c).
					for side: float in [-0.07,0.07]:
						s.box(root,p+Vector3(side,0.18,0),Vector3(0.11,0.36,0.16),["4a3426","5a3e2a","3a2a20"][i])
						s.box(root,p+Vector3(side,0.05,0.1),Vector3(0.11,0.1,0.14),["4a3426","5a3e2a","3a2a20"][i])
				elif goods=="wine":
					# Wine jars along the counter, their red paper seals.
					s.box(root,p+Vector3(0,0.16,0),Vector3(0.24,0.32,0.24),["6a4a32","7a5a3e","5a3e2a"][i])
					s.box(root,p+Vector3(0,0.34,0),Vector3(0.16,0.06,0.16),"b8402e")
				elif goods=="blades":
					s.box(root,p+Vector3(0,0.03,0),Vector3(0.08,0.04,0.55),"b9c2bf")
					s.box(root,p+Vector3(0,0.04,-0.32),Vector3(0.14,0.06,0.1),"5b4433")
				elif goods=="mail":
					s.box(root,p+Vector3(0,0.04,0),Vector3(0.29,0.08,0.36),"d6c79d")
					s.box(root,p+Vector3(0,0.09,0),Vector3(0.07,0.02,0.08),"a15339")
				else:
					s.box(root,p+Vector3(0,0.04+i*0.025,0),Vector3(0.22,0.08+i*0.05,0.22),"ba9b53" if goods=="coins" else "aea99b")
		"strongbox":
			if data.has("bindings"):
				Counting.new(s,root).strongbox(w,d,data["bindings"])
				return true
			s.box(root,Vector3(0,0.47,0),Vector3(w,0.90,d),"625a4b")
			s.box(root,Vector3(0,0.96,0),Vector3(w+0.03,0.10,d+0.03),"897b5b")
			for x: float in [-w*0.34,w*0.34]:
				s.box(root,Vector3(x,0.49,d/2+0.015),Vector3(0.09,0.89,0.03),"3e4542")
				s.box(root,Vector3(x,1.02,0),Vector3(0.09,0.02,d),"414941")
			s.box(root,Vector3(0,0.66,d/2+0.035),Vector3(0.22,0.28,0.07),"c1a158")
			s.box(root,Vector3(0,0.64,d/2+0.073),Vector3(0.04,0.09,0.012),"4d4435")
		"herb_cabinet":
			if data.get("cedar",false):
				Fittings.apothecary(s,root,w,d,data.get("dried_herbs",[]))
				return true
			if data.get("jars",false):
				_jar_rack(w,d)
				return true
			s.box(root,Vector3(0,1.65,0),Vector3(w,3.3,d),"573d32")
			var cols: int = maxi(3,floori(w/0.34))
			for y: int in 12:
				for x: int in cols:
					var p := Vector3(-w/2+(x+0.5)*w/cols,0.22+y*0.25,d/2+0.025)
					s.box(root,p,Vector3(w/cols-0.035,0.215,0.05),["82573f","906348","774d38"][(x+y*3)%3])
					s.box(root,p+Vector3(0,0,0.04),Vector3(0.07,0.035,0.04),"b29b64")
			s.box(root,Vector3(0,3.34,0),Vector3(w+0.10,0.13,d+0.10),"805b40" if s.room_wash != null else "936a49")
		"bookcase", "empty_shelf", "weapon_rack":
			var kind: String = String(data["kind"])
			if kind == "weapon_rack" and data.has("arsenal"):
				Arsenal.rack(s, root, w, d, wood, String(data["arsenal"]))
				return true
			if kind == "bookcase" and data.has("inlay"):
				Arsenal.niche(s, root, w, d, wood, String(data["inlay"]))
				return true
			if kind == "bookcase" and data.get("volumes",false):
				_archive(w, d)
				return true
			if kind == "weapon_rack" and data.has("open_rack"):
				_open_rack(w, d, wood, data["open_rack"])
				return true
			var height: float = 2.35 if kind=="weapon_rack" else 2.8
			for x: float in [-w/2+0.07,w/2-0.07]:
				s.box(root,Vector3(x,height/2,0),Vector3(0.14,height,d),wood)
			for y: float in [0.18,height*0.49,height]:
				s.box(root,Vector3(0,y,0),Vector3(w,0.12,d),"866444" if s.room_wash != null else "9b7851")
			if kind=="bookcase":
				# `books`: only so many on the shelves (lordhouse3.c: 上面很摆了几本书), spaced out.
				var shelved: int = int(data.get("books",0))
				# Between the posts: a row of w/0.28 ran its last book out through the end post, its
				# end flush with the side (and fighting it for the pixels as the camera moved).
				var across: int = maxi(2,floori((w-0.44)/0.28)+1)
				for row: int in 2:
					for col: int in across:
						if shelved > 0 and not book_at(row*across+col,2*across,shelved):
							continue
						var p := Vector3(-w/2+0.21+col*0.28,0.27+row*height*0.49,0)
						s.box(root,p+Vector3(0,0.34,0),Vector3(0.18,0.67-0.07*(col%3),d*0.82),(["5a7a9a:glow","6a8aaa","4a6a8a:glow","7a9aba"] if data.get("stone",false) else ["698079","ab8a5c","65738a","b7ac83"])[col%4])
						s.box(root,p+Vector3(0,0.39,d*0.42),Vector3(0.13,0.05,0.012),"d0c1a2")
			elif kind=="weapon_rack":
				for i: int in maxi(2,floori(w/0.38)):
					var p := Vector3(-w/2+0.22+i*0.38,0,0)
					s.box(root,p+Vector3(0,1.15,0),Vector3(0.055,2.2,0.055),"92704c")
					s.box(root,p+Vector3(0,2.2,0),Vector3(0.14,0.42,0.055),"bcc3b7")
					if i%3==1:
						s.box(root,p+Vector3(0.08,2.14,0),Vector3(0.25,0.25,0.07),"899a9b")
		"forge":
			if data.get("bellows",false):
				Fittings.hearth(s,root,ambience,w,d)
				_lamp(Vector3(0,1.13,d*0.34),"ff6b29",2.45,2.84,8.4,"forge")
				return true
			s.box(root,Vector3(0,0.28,0),Vector3(w,0.55,d),"555b54")
			for x: float in [-w*0.38,w*0.38]:
				s.box(root,Vector3(x,1.0,-d*0.12),Vector3(w*0.24,1.0,d*0.75),"746c5b")
			s.box(root,Vector3(0,1.0,-d*0.39),Vector3(w,1.0,d*0.22),"5e5e53")
			s.box(root,Vector3(0,1.62,-d*0.17),Vector3(w*0.9,0.22,d*0.6),"767263")
			s.box(root,Vector3(0,2.2,-d*0.30),Vector3(w*0.37,1.0,d*0.34),"686758")
			for i: int in 5:
				s.box(root,Vector3((i-2)*w*0.105,0.68+(i%2)*0.07,d*0.12),Vector3(w*0.105,0.2+(i%2)*0.14,d*0.32),"ffb858")
			_lamp(Vector3(0,1.0,d*0.39),"ff984c",1.4,2.2,8)
		"anvil":
			if data.get("horseshoe",false):
				var iron := HotIron.new()
				iron.build(s,root)
				irons.append(iron)
				return true
			s.box(root,Vector3(0,0.37,0),Vector3(w*0.72,0.74,d*0.75),"64503a")
			s.box(root,Vector3(0,0.84,0),Vector3(w*0.64,0.20,d*0.65),"424b4c")
			s.box(root,Vector3(0,1.05,0),Vector3(w*0.36,0.32,d*0.45),"667274")
			s.box(root,Vector3(0,1.26,0),Vector3(w*0.85,0.18,d*0.66),"9da9a4")
			s.box(root,Vector3(w*0.46,1.26,0),Vector3(w*0.23,0.11,d*0.25),"889696")
			s.tilted_box(root,Vector3(-w*0.1,1.40,0.04),Vector3(0.10,0.10,0.70),"ad8856",Vector3(0,0.30,0))
			s.box(root,Vector3(-w*0.05,1.44,-0.22),Vector3(0.33,0.22,0.19),"4e5b5c")
		"tool_rack":
			s.box(root,Vector3(0,0.10,0),Vector3(w,0.20,d),wood)
			for i: int in maxi(2,floori(w/0.45)):
				var x: float = -w/2+0.25+i*0.45
				s.tilted_box(root,Vector3(x,0.78,0),Vector3(0.065,1.40,0.065),"b29462",Vector3(0,0,0.06))
				s.box(root,Vector3(x,1.42,0),Vector3(0.27,0.30 if i%2==0 else 0.14,0.09),"839596")
		"grain_sacks":
			var cols: int = maxi(1,floori(w/0.70))
			for i: int in cols:
				var p := Vector3(-w/2+(i+0.5)*w/cols,0,0)
				s.box(root,p+Vector3(0,0.38,0),Vector3(w/cols*0.85,0.72,d*0.80),cloth)
				s.box(root,p+Vector3(0,0.78,0),Vector3(w/cols*0.63,0.11,d*0.63),"c4af79")
				s.box(root,p+Vector3(0,0.87,0),Vector3(0.18,0.10,0.17),"79684a")
				if i%2==0:
					s.box(root,p+Vector3(0,0.40,d*0.405),Vector3(0.035,0.58,0.012),"907b54")
		"millstone":
			if data.has("milling"):
				Mill.new().build(s,root,minf(w,d),ambience,data["milling"])
				return true
			_disk(Vector3(0,0.22,0),minf(w,d)*0.48,0.44,"827e66")
			_disk(Vector3(0,0.60,0),minf(w,d)*0.39,0.28,"aaa78a")
			_disk(Vector3(0,0.83,0),minf(w,d)*0.36,0.17,"b9b599")
			s.box(root,Vector3(0,1.07,0),Vector3(0.15,0.38,0.15),"6c5438")
			s.box(root,Vector3(w*0.20,1.21,0),Vector3(w*0.52,0.13,0.13),"a18251")
			s.box(root,Vector3(w*0.43,1.40,0),Vector3(0.10,0.45,0.10),"705635")
			for i: int in 8:
				var a: float = i*TAU/8
				s.box(root,Vector3(cos(a)*w*0.21,0.925,sin(a)*d*0.21),Vector3(0.10,0.02,0.08),"777961")
		"punishment_tools":
			# yamen.c: 堂下摆着各式刑具, 你从未见过 — a rack of rods, a cangue leaning on it, chains,
			# a pair of leg-screws, a plank with its pegs (`variant` turns the set round).
			var flip: float = -1.0 if int(data.get("variant",0))%2 else 1.0
			s.box(root,Vector3(0,0.06,0),Vector3(w,0.12,d),"5a4a3a")
			for x: float in [-w*0.44,w*0.44]:
				s.box(root,Vector3(x,0.8,-d*0.3),Vector3(0.1,1.6,0.1),wood)
			s.box(root,Vector3(0,1.5,-d*0.3),Vector3(w*0.92,0.08,0.08),wood)
			for rod: int in 6:
				s.tilted_box(root,Vector3(-w*0.36+rod*w*0.14,0.8,-d*0.3+0.06),Vector3(0.05,1.5,0.04),["a08a5a","8a7a4a"][rod%2],Vector3(0,0,0.05*(rod%3)))
			s.tilted_box(root,Vector3(flip*w*0.1,0.5,d*0.1),Vector3(0.9,0.9,0.08),"8a7050",Vector3(0.5,0,0))
			s.box(root,Vector3(flip*w*0.1,0.6,d*0.14),Vector3(0.28,0.3,0.03),"1a1816")
			for link: int in 8:
				s.box(root,Vector3(-flip*w*0.2+link*0.08*flip,0.16,d*0.3-link%2*0.05),Vector3(0.1,0.05,0.05),"3a3a3e")
			for peg: int in 3:
				s.tilted_box(root,Vector3(-flip*w*0.32,0.5,d*0.1+peg*0.1),Vector3(0.06,0.8,0.06),"6a5a3a",Vector3(0,0,0.12*peg-0.1))
			s.box(root,Vector3(flip*w*0.34,0.25,d*0.3),Vector3(0.3,0.26,0.3),"4a4a4e")
		"chair":
			s.box(root,Vector3(0,0.63,0),Vector3(w*0.90,0.16,d*0.88),wood)
			for x: float in [-w*0.36,w*0.36]:
				for z: float in [-d*0.34,d*0.34]:
					s.box(root,Vector3(x,0.30,z),Vector3(0.11,0.60,0.11),wood)
				s.box(root,Vector3(x,0.95,0),Vector3(0.10,0.10,d*0.84),"aa855b")
				s.box(root,Vector3(x,0.80,d*0.28),Vector3(0.09,0.32,0.09),wood)
			s.box(root,Vector3(0,1.22,-d*0.34),Vector3(w*0.85,1.10,0.13),wood)
			s.box(root,Vector3(0,1.27,-d*0.25),Vector3(w*0.54,0.66,0.05),"a58355")
			s.box(root,Vector3(0,0.73,0),Vector3(w*0.69,0.06,d*0.64),cloth)
		"stone_pillar":
			s.box(root,Vector3(0,0.18,0),Vector3(w,0.36,d),"88958a")
			s.box(root,Vector3(0,1.75,0),Vector3(w*0.64,2.8,d*0.64),"acb3a0")
			s.box(root,Vector3(0,3.20,0),Vector3(w*0.88,0.18,d*0.88),"8f9f92")
			for i: int in 8:
				s.box(root,Vector3(-0.12+(i%2)*0.20,2.75-floori(i/2.0)*0.36,d*0.325),Vector3(0.08,0.17,0.018),"697a73")
		"altar":
			if data.get("magistrate",false):
				Magistrate.draw(s,root,ambience,w,d)
				_lamp(Vector3(0,2.24,d*0.64),"ffab5c",0.94,1.48,6.3,"altar")
				return true
			s.box(root,Vector3(0,0.59,0),Vector3(w,1.18,d),"4b372e")
			s.box(root,Vector3(0,1.23,0),Vector3(w+0.08,0.15,d+0.08),"806344")
			s.box(root,Vector3(0,1.65,-d*0.13),Vector3(1.25,0.64,0.8),"8f6545")
			s.box(root,Vector3(0,2.20,-d*0.13),Vector3(0.85,0.85,0.64),"9d7449")
			s.box(root,Vector3(0,2.90,-d*0.13),Vector3(0.55,0.52,0.47),"b06345")
			s.box(root,Vector3(0,3.21,-d*0.13),Vector3(0.69,0.20,0.56),"403d34")
			for x: float in [-0.13,0.13]:
				s.box(root,Vector3(x,2.98,-d*0.13+0.245),Vector3(0.08,0.055,0.022),"352c26")
			s.box(root,Vector3(0,2.74,-d*0.13+0.25),Vector3(0.28,0.25,0.05),"42382b")
			for x: float in [-w*0.35,w*0.35]:
				s.box(root,Vector3(x,1.51,0.08),Vector3(0.15,0.48,0.15),"a85f3c")
				s.box(root,Vector3(x,1.80,0.08),Vector3(0.075,0.13,0.075),"ffd88a")
			_lamp(Vector3(0,2.3,d*0.68),"ffc27d",0.6,1.1,6.0)
		"flower_bed":
			var flowers: Array = data.get("flowers",["d5b86b","d3b5a6","bd8194","e3d6ab"])
			s.box(root,Vector3(0,0.10,0),Vector3(w,0.20,d),"7b7459")
			s.box(root,Vector3(0,0.22,0),Vector3(w-0.14,0.07,d-0.14),"625b40")
			for i: int in maxi(4,floori(w*d*9)):
				var p := Vector3(sin(i*12.31)*w*0.40,0.32,cos(i*7.71)*d*0.38)
				var h: float = 0.22+(i%4)*0.09
				s.box(root,p+Vector3(0,h/2,0),Vector3(0.045,h,0.045),"658058")
				s.box(root,p+Vector3(0.07,h*0.5,0),Vector3(0.19,0.065,0.14),"80955a")
				s.box(root,p+Vector3(0,h,0),Vector3(0.15,0.08,0.15),String(flowers[i%flowers.size()]))
		"meat_rack": _meat_rack(w,d,data)
		"chopping_block": _chopping_block(w,data)
		"ox_head": _ox_head(data)
		"coffin": _coffin(w,d,data)
		"cloth_shelf": _cloth_shelf(w,d,data)
		"cutting_table": _cutting_table(w,d,data)
		"gaming_table": _gaming_table(w,d,data)
		"sundry_shelf": _sundry_shelf(w,d,data)
		"herb_mortar": _herb_mortar(w,data)
		"armor_stand": _armor_stand(data)
		"tea_shelf": _tea_shelf(w,d,data)
		"steelyard": _steelyard(data)
		"cauldron": _cauldron(w,d,data)
		"training_post": _training_post(data, d)
		"shield_rack": _shield_rack(w,d,data)
		"stone_weights": _stone_weights(data, w, d)
		"stone_goods": _stone_goods(w,d,data)
		"book_stall": _book_stall(w,d,data)
		_:
			return false
	return true

## Books lie flat in open bays, next to tied cases and rolls. The ends of the
## paper have gone yellow; the cloth covers reach just beyond their edges.
func _archive(w: float, d: float) -> void:
	var bays := maxi(1, floori(w / 1.02))
	var pitch := (w - 0.14) / bays
	var oak := "683223"
	for col: int in bays+1:
		s.box(root, Vector3(-w/2+0.07+pitch*col,1.4,0), Vector3(0.105,2.78,d), oak)
	for row: int in 4:
		var y := 0.18+row*0.87
		s.box(root, Vector3(0,y,0), Vector3(w,0.10,d*0.982), "895032")
		if row == 3:
			break
		# Low rails keep the paper on the shelves, still visible from the back.
		s.box(root,Vector3(0,y+0.13,-d*0.447),Vector3(w-0.11,0.075,0.06),"5c2b1e")
		for col: int in bays:
			var roll := col * 5 + row * 3 + bays
			var p := Vector3((col-(bays-1)*0.5)*pitch,y+0.05,0)
			var breadth := pitch*0.74
			var binding: String = ["315162","37585a","9a5230","474157","77522d"][(roll+col)%5]
			if roll%4 == 1:
				for i: int in 3:
					var half := 0.24+0.052*((i+row)%3)
					var centre := p + Vector3((i-1)*pitch*0.25,half,0)
					s.box(root,centre,Vector3(0.19,half*2,0.20),"dac08b")
					s.box(root,centre,Vector3(0.22,0.089,0.22),binding)
				continue
			if roll%3 == 1:
				s.box(root,p+Vector3(0,0.235,0),Vector3(breadth,0.47,d*0.72),binding)
				for side: int in [-1,1]:
					s.box(root,p+Vector3(side*breadth*0.31,0.24,0),Vector3(0.048,0.49,d*0.735),"bd944d")
				s.box(root,p+Vector3(0,0.28,d*0.37),Vector3(breadth*0.25,0.23,0.045),"f5dfaa")
				continue
			for i: int in 2 + roll%3:
				var at := p + Vector3(0.038*sin(roll+i),0.08+i*0.16,d*0.041*cos(roll+i))
				s.box(root,at,Vector3(breadth-0.04,0.13,d*0.68),"c29965" if (i+row)%2 else "e6c88c")
				s.box(root,at+Vector3(0,0.079,0),Vector3(breadth,0.03,d*0.71),binding)
				s.box(root,at+Vector3(breadth*0.29,0,d*0.339),Vector3(0.11,0.14,0.043),"7b2e20")
	s.box(root,Vector3(0,2.87,0),Vector3(w,0.09,d),"492019")
	s.box(root,Vector3(0,2.83,d*0.502),Vector3(w*0.95,0.025,0.035),"c5964e")

## 书摊 (w_street1.c: 南边则是一间书肆): a low board on two trestles before the shop, stacks of
## stitched books in their blue and brown covers, a few scrolls in a crock at one end, one book
## open on top, a brush and ink stone, a paperweight holding a sheet down. `covers`: the colours.
func _book_stall(w: float, d: float, data: Dictionary) -> void:
	var wood: String = String(data.get("wood","7a5a3e"))
	var covers: Array = data.get("covers",["4e6a8a","3a4a6a","8a6a46","c9b98e","5a7a6a","6a4a3a"])
	var top: float = 0.62
	for x: float in [-w/2+0.18,w/2-0.18]:
		s.box(root,Vector3(x,top/2,0),Vector3(0.08,top,d*0.7),wood)
		s.box(root,Vector3(x,0.05,0),Vector3(0.12,0.1,d*0.86),wood)
	s.box(root,Vector3(0,top,0),Vector3(w,0.06,d),String(data.get("board","a07a52")))
	var seed: int = Shapes.place_seed(roundi(root.position.x*8),0,roundi(root.position.z*8),5)
	var stacks: int = maxi(2,floori(w/0.36))
	for i: int in stacks:
		var x: float = -w/2+0.26+i*(w-0.52)/maxf(1,stacks-1)
		var high: int = 2+(seed/(i+1))%4
		for layer: int in high:
			var tone: String = String(covers[(seed/7+i*3+layer)%covers.size()])
			s.box(root,Vector3(x+((seed/(layer+3))%5-2)*0.012,top+0.03+0.045+layer*0.045,-d*0.18+((seed/(layer+5))%5-2)*0.012),Vector3(0.26,0.045,0.19),tone)
			s.box(root,Vector3(x-0.1,top+0.03+0.045+layer*0.045,-d*0.18),Vector3(0.012,0.047,0.17),"e8dcc0")
	# The open book, its pages pale, a brush and stone beside it; a paperweight on a loose sheet.
	s.box(root,Vector3(-w*0.1,top+0.05,d*0.22),Vector3(0.34,0.03,0.22),"e8e0c8")
	s.box(root,Vector3(-w*0.1,top+0.07,d*0.22),Vector3(0.012,0.02,0.2),"3a3430")
	s.box(root,Vector3(w*0.16,top+0.045,d*0.24),Vector3(0.1,0.03,0.07),"2e2c2a")
	s.tilted_box(root,Vector3(w*0.26,top+0.04,d*0.2),Vector3(0.012,0.012,0.22),"8a6a46",Vector3(0,0.4,0))
	s.box(root,Vector3(w*0.34,top+0.035,-d*0.2),Vector3(0.22,0.006,0.16),"ece6d4")
	s.box(root,Vector3(w*0.34,top+0.06,-d*0.22),Vector3(0.14,0.04,0.04),"6a6a62")
	# Scrolls standing in a crock at the end.
	s.box(root,Vector3(w/2-0.1,top+0.14,d*0.16),Vector3(0.16,0.22,0.16),"6b4a35")
	for roll: int in 4:
		s.tilted_box(root,Vector3(w/2-0.1+(roll%2-0.5)*0.06,top+0.36,d*0.16+(roll/2-0.5)*0.06),Vector3(0.03,0.42,0.03),["d8ccb0","c8b890"][roll%2],Vector3((roll-1.5)*0.05,0,(roll%2-0.5)*0.1))

## Low slotted rails leave the heads clear from either side. A drill rack
## has empty slots and red tassels, an armoury groups blades by length.
func _open_rack(w: float, d: float, wood: String, stock: String) -> void:
	var drill := stock == "drill"
	var blades := stock == "blades"
	var bays := maxi(1, roundi(w / 4.4))
	var span := (w - 0.24) / bays
	var slots := maxi(1, floori(span / 0.56))
	s.box(root, Vector3(0, 0.23, 0), Vector3(w, 0.16, d * 0.64), wood)
	for z: float in [-0.14, 0.14]:
		s.box(root, Vector3(0, 1.18, z), Vector3(w, 0.17, 0.1), wood)
		s.box(root, Vector3(0, 1.27, z), Vector3(w, 0.035, 0.106), "9c6038")
	for i: int in bays + 1:
		var x := (i - bays * 0.5) * span
		s.box(root, Vector3(x, 0.08, 0), Vector3(0.24, 0.16, d), "423132")
		s.box(root, Vector3(x, 0.83, 0), Vector3(0.19, 1.36, 0.42), wood)
		s.box(root, Vector3(x, 1.48, 0), Vector3(0.23, 0.09, 0.45), "c59750")
		s.box(root, Vector3(x, 1.18, 0), Vector3(0.1, 0.1, 0.46), "b78a4e")
	if stock == "paired":
		# On each pair of hooks, a sabre above a straight sword.
		for i: int in bays:
			var centre := (i+0.5-bays*0.5)*span
			for upper: bool in [false,true]:
				var y := 1.34 if upper else 0.65
				for side: int in [-1,1]:
					s.box(root, Vector3(centre+side*span*0.26,y-0.08,0.15), Vector3(0.077,0.105,0.53), "ae7b3c")
				var hilt := Vector3(centre-span*0.26,y,0.31)
				s.box(root, hilt-Vector3.RIGHT*span*0.1, Vector3(span*0.22,0.098,0.1), "843827" if upper else "2d4548")
				s.box(root, hilt, Vector3(0.075,0.28,0.18), "deab54")
				s.box(root, hilt-Vector3.RIGHT*span*0.208, Vector3(0.08,0.127,0.12), "c78a41")
				for part: int in 10:
					var t := float(part)/10.0
					var rise := maxf(0,t-0.5) if upper else 0.0
					var edge := hilt+Vector3((t+0.05)*span*0.73,rise*rise*0.91,0)
					var thick := 0.149 if upper else 0.094
					s.box(root,edge,Vector3(span*0.073,thick,0.068),"97a8ae:gloss" if upper else "275158")
					s.box(root,edge-Vector3.UP*thick*0.46,Vector3(span*0.073,0.028,0.075),"e3eddf" if upper else "c18b47")
		return
	for i: int in bays * slots:
		var x := (i + 0.5) * span / slots - span * bays * 0.5
		s.box(root, Vector3(x, 0.31, 0), Vector3(0.19, 0.02, 0.2), "241923")
		if blades:
			# Leave a spare slot. Grip and guard are below the long bright edge.
			if i == slots - 2 and slots > 3:
				continue
			var start := Vector3(x,0.61,0)
			s.box(root,start-Vector3.UP*0.144,Vector3(0.1,0.334,0.109),"4b2923")
			for wrap: int in 3:
				s.box(root,start-Vector3.UP*(0.05+wrap*0.098),Vector3(0.112,0.041,0.118),"ad7942")
			s.box(root,start,Vector3(0.32,0.074,0.17),"d6a449")
			var count := 8 + i % 3
			for step: int in count:
				var bright := step >= count-3
				var dx := 0.031 * maxi(0,step-count+4)
				var steel := start + Vector3(dx,0.13+step*0.176,0)
				s.box(root,steel,Vector3(0.104 if bright else 0.15,0.18,0.064),"899ca4:gloss")
				s.box(root,steel-Vector3.RIGHT*(0.052 if bright else 0.074),Vector3(0.037,0.18,0.074),"f8efce:gloss")
			continue
		if drill and i % 8 == 4:
			continue
		var halberd := i % 5 == 0 if drill else i % slots < slots / 2.0
		var length := 1.84 + 0.12 * (i % 3) if drill else 2.41 - 0.84 * (i % slots) / slots
		var neck := Vector3(x, 0.31 + length, 0)
		var shaft := "a46a39" if drill else "80382a"
		s.box(root, neck - Vector3.UP * length * 0.5, Vector3(0.094, length, 0.094), shaft)
		s.box(root, neck - Vector3.UP * 0.08, Vector3(0.129, 0.17, 0.13), "d9ab62")
		s.box(root, neck + Vector3.UP * 0.17, Vector3(0.166, 0.35, 0.08), "8ca3ae")
		s.box(root, neck + Vector3.UP * 0.24, Vector3(0.075, 0.46, 0.092), "e3e7da")
		if halberd:
			s.box(root, neck + Vector3(0.117, 0.11, 0), Vector3(0.21, 0.27, 0.072), "8ca3ae")
			s.box(root, neck + Vector3(0.223, 0.11, 0), Vector3(0.064, 0.36, 0.077), "dbe4e4")
		if drill:
			s.box(root, neck - Vector3.UP * 0.16, Vector3(0.18, 0.1, 0.18), "cf2924")
			for sign_z: int in [-1, 1]:
				s.box(root, neck + Vector3(-0.056, -0.313, sign_z * 0.081), Vector3(0.12, 0.26 + 0.07 * sign_z, 0.064), "b1221f")


## Open ebony racks, several courses of pots in one batch of turned clay.
## The two columns of ink read as place and date. The landmark gives the words.
func _jar_rack(w: float, d: float) -> void:
	var vary := Shapes.spot_rng(root.position,80)
	var lathe := Chimes.Turning.new()
	var tone := "422d28"
	var brass := "aa7842"
	for side: float in [-1,1]:
		for edge: float in [-1,1]:
			var at := Vector3(side*(w*0.5-0.07),0,edge*(d*0.5-0.11))
			s.box(root,at+Vector3.UP*1.13,Vector3(0.112,2.26,0.115),tone)
			for h: float in [0.14,1.60,2.21]:
				s.box(root,at+Vector3.UP*h,Vector3(0.132,0.062,0.142),brass)
	var usable := w-0.31
	for row: int in 3:
		# The upper shelves step back, so the lower pots show below them.
		var y := 0.22+row*0.78
		var setback := d*row*0.053
		s.box(root,Vector3(0,y,-setback*0.5),Vector3(w,0.094,d*0.9-setback),"51332b")
		s.box(root,Vector3(0,y-0.05,d*0.45-setback),Vector3(w-0.24,0.049,0.035),"916043")
		s.box(root,Vector3(0,y+0.21,-d*0.4),Vector3(w-0.14,0.083,0.08),tone)
		# Larger pots stand low. A few gaps open up towards the top.
		var count := maxi(1,floori(usable/(0.48-row*0.054)))
		var pitch := usable/count
		var gap := vary.randi_range(0,count-1)
		for col: int in count:
			if row>0 and col==gap and count>3:
				continue
			var r := minf(d*0.30,pitch*vary.randf_range(0.35,0.46))
			var h := vary.randf_range(0.48,0.59)-row*0.045
			var front := d*vary.randf_range(0.33,0.42)-setback
			var at := Vector3((col+0.5)*pitch-usable*0.5,y+0.047,front-r)
			_sealed_jar(lathe,at,r,h,vary)
	var pots := MeshInstance3D.new()
	pots.mesh = lathe.mesh()
	var glaze := StandardMaterial3D.new()
	glaze.vertex_color_use_as_albedo = true
	glaze.roughness = 0.35
	pots.material_override = glaze
	root.add_child(pots)


func _sealed_jar(lathe: Chimes.Turning, at: Vector3, r: float, h: float, vary: RandomNumberGenerator) -> void:
	var body := Color(["75958b","687e68","b37146","c7b68a","6d7e9b"][vary.randi_range(0,4)])
	var cover := Color(["a23a2c","904633","9c753e","5e3e34"][vary.randi_range(0,3)])
	lathe.course(at,0.69*r,r,h*0.22,body.darkened(0.11))
	lathe.course(at+Vector3.UP*h*0.22,r,r,h*0.43,body)
	lathe.course(at+Vector3.UP*h*0.65,r,0.56*r,h*0.15,body.lightened(0.09))
	lathe.course(at+Vector3.UP*h*0.80,0.78*r,0.6*r,h*0.09,cover)
	lathe.course(at+Vector3.UP*h*0.89,0.63*r,0.63*r,h*0.05,Color("deb879"))
	lathe.course(at+Vector3.UP*h*0.94,0.7*r,0.6*r,h*0.06,cover)
	lathe.course(at+Vector3.UP*h,0.6*r,0,0.008,cover)
	# The two loose ends of a cord, tied off at the shoulder.
	var knot := at+Vector3(0.43*r,h*0.91,0.46*r)
	for tail: int in 2:
		var end := at+Vector3((0.72+tail*0.28)*r,h*(0.64-tail*0.16),0.86*r)
		var thread := Basis.looking_at(end-knot).scaled_local(Vector3(0.021,0.021,knot.distance_to(end)))
		s._instance(root,Transform3D(thread,(knot+end)*0.5),"d9ae69",s.cube)
	var slip := at+Vector3(-0.04*r,h*0.45,r)
	s.box(root,slip,Vector3(r*0.76,h*0.44,0.013),"eed6a3")
	for line: float in [-1,1]:
		for stroke: int in 3:
			var ink := slip+Vector3(line*r*0.14,h*(0.14-stroke*0.109),0.01)
			s.box(root,ink,Vector3(vary.randf_range(0.015,0.043),h*0.065,0.012),"402a1c")
	s.box(root,slip+Vector3(0.11*r,-h*0.157,0.012),Vector3(0.044,0.044,0.014),"bd3828")


func _book(at: Vector3, tone: String) -> void:
	s.box(root,at,Vector3(0.65,0.10,0.42),tone)
	s.box(root,at+Vector3(0.02,0,0.015),Vector3(0.61,0.055,0.41),"e0d2ae")

func _disk(at: Vector3, r: float, h: float, tone: String) -> void:
	var step: float = r/5
	for row: int in 10:
		var z: float = (row-4.5)*step
		var half: float = floorf(sqrt(maxf(0,r*r-z*z))/step)*step
		s.box(root,at+Vector3(0,0,z),Vector3(half*2,h,step-0.002),tone)

func _lamp(at: Vector3, tone: String, day: float, night: float, reach: float, role: String = "") -> void:
	var light := OmniLight3D.new()
	if not role.is_empty():
		light.set_meta("light_role", role)
	light.position = at
	light.light_color = Color(tone)
	light.light_energy = day
	light.omni_range = reach
	light.set_meta("day_energy",day)
	light.set_meta("night_energy",night)
	root.add_child(light)

func _pick(colors: Array) -> String:
	return String(colors[rng.randi_range(0,colors.size()-1)])

## 肉架: a beam on posts hung with hooks of raw meat, red and running (肉架上挂满了血淋淋的
## 生肉), drips on the boards beneath.
func _meat_rack(w: float, d: float, data: Dictionary) -> void:
	var wood: String = String(data.get("wood","5a4130"))
	var height: float = float(data.get("height",2.3))
	var along_x: bool = w>=d
	var length: float = maxf(w,d)
	for t: float in [-length/2+0.08,length/2-0.08]:
		s.box(root,Vector3(t,height/2,0) if along_x else Vector3(0,height/2,t),Vector3(0.14,height,0.14),wood)
	s.box(root,Vector3(0,height,0),Vector3(length,0.12,0.12) if along_x else Vector3(0.12,0.12,length),wood)
	var meat: Array = data.get("colors",["9e3a32","b5473b","8a2f2a","c4655a"])
	var count: int = maxi(2,floori(length/0.32))
	for i: int in count:
		var t: float = -length/2+0.25+i*(length-0.5)/maxf(1,count-1)
		var hang := Vector3(t,height-0.08,0) if along_x else Vector3(0,height-0.08,t)
		var drop: float = rng.randf_range(0.55,1.0)
		s.box(root,hang-Vector3(0,0.08,0),Vector3(0.02,0.16,0.02),"8a8d82")
		var piece := Node3D.new()
		piece.position = hang-Vector3(0,0.16,0)
		root.add_child(piece)
		s.box(piece,Vector3(0,-drop/2,0),Vector3(rng.randf_range(0.18,0.3),drop,rng.randf_range(0.12,0.2)),_pick(meat))
		s.box(piece,Vector3(0.04,-drop*0.4,0.06),Vector3(0.1,drop*0.5,0.03),"e6d6c2")
		if i%3==0:
			s.box(root,Vector3(hang.x,0.01,hang.z),Vector3(0.16,0.012,0.12),"6e2622")
		if ambience != null:
			ambience.sway(piece,t*1.3,0.03)

## 砧板: a thick round block on a stump, a cleaver bitten into it, a joint beside it.
func _chopping_block(w: float, data: Dictionary) -> void:
	s.box(root,Vector3(0,0.4,0),Vector3(w*0.62,0.8,w*0.62),"6b5039")
	s.box(root,Vector3(0,0.84,0),Vector3(w*0.72,0.1,w*0.72),"b49b72")
	s.box(root,Vector3(0,0.9,0),Vector3(w*0.62,0.02,w*0.62),"8a3530")
	s.tilted_box(root,Vector3(0.05,1.02,0),Vector3(0.36,0.2,0.03),"aab3b0",Vector3(0,0.4,0.2))
	s.tilted_box(root,Vector3(-0.15,1.14,0.1),Vector3(0.05,0.05,0.26),"5a4130",Vector3(0,0.4,0))
	s.box(root,Vector3(-w*0.2,0.95,-w*0.15),Vector3(0.3,0.12,0.22),String(data.get("meat","b5473b")))

## 牛头: an ox's head hung up as the shop's sign (西首铺子外挂着个牛头), horns and all.
func _ox_head(data: Dictionary) -> void:
	var y: float = float(data.get("height",2.4))
	s.box(root,Vector3(0,y,0),Vector3(0.2,0.2,0.2),"5a4130")
	s.box(root,Vector3(0,y-0.3,0.12),Vector3(0.56,0.55,0.5),String(data.get("hide","6b4a33")))
	s.box(root,Vector3(0,y-0.58,0.36),Vector3(0.4,0.3,0.32),String(data.get("hide","6b4a33")))
	s.box(root,Vector3(0,y-0.66,0.53),Vector3(0.32,0.16,0.04),"3a2a22")
	for side: float in [-1.0,1.0]:
		s.box(root,Vector3(side*0.18,y-0.24,0.38),Vector3(0.08,0.06,0.02),"1e1a18")
		s.tilted_box(root,Vector3(side*0.42,y-0.04,0.12),Vector3(0.36,0.09,0.09),"d8ccaa",Vector3(0,0,side*-0.6))
		s.tilted_box(root,Vector3(side*0.62,y+0.14,0.12),Vector3(0.18,0.07,0.07),"b8ab88",Vector3(0,0,side*-1.2))
		s.box(root,Vector3(side*0.34,y-0.26,0.08),Vector3(0.12,0.18,0.08),String(data.get("hide","6b4a33")))
	s.box(root,Vector3(0,y-0.7,0.3),Vector3(0.12,0.12,0.04),"8a2f2a")

## 棺材: a coffin on two trestles, thick-ended and lacquered; `open` slides its lid aside.
func _coffin(w: float, d: float, data: Dictionary) -> void:
	var lacquer: String = String(data.get("lacquer","2c2420"))
	var along_x: bool = w>=d
	var length: float = maxf(w,d)
	var span: float = minf(w,d)
	var body := Node3D.new()
	root.add_child(body)
	if not along_x:
		body.rotation.y = PI/2
	for x: float in [-length*0.32,length*0.32]:
		s.box(body,Vector3(x,0.22,0),Vector3(0.12,0.44,span*0.95),"5a4130")
	for i: int in 6:
		var t: float = (i+0.5)/6.0
		var x: float = -length/2+t*length
		var swell: float = lerpf(0.75,1.0,t)
		s.box(body,Vector3(x,0.44+0.3*swell,0),Vector3(length/6+0.01,0.6*swell,span*0.8*swell),lacquer)
	s.box(body,Vector3(length/2-0.02,0.76,0),Vector3(0.04,0.46,span*0.62),String(data.get("end","8a2f2a")))
	s.box(body,Vector3(length/2+0.005,0.76,0),Vector3(0.02,0.18,0.18),"c9a35e")
	if data.get("open",false):
		s.box(body,Vector3(0,1.07,0),Vector3(length*0.9,0.02,span*0.62),"14110f")
		s.tilted_box(body,Vector3(length*0.15,1.12,span*0.35),Vector3(length*0.95,0.1,span*0.75),lacquer,Vector3(0,0.15,0.08))
	else:
		s.box(body,Vector3(0,1.1,0),Vector3(length+0.04,0.1,span*0.85),lacquer)

## 布架: pigeonholes of folded bolts, every colour a cloth shop sells, one bolt unrolled down the front.
func _cloth_shelf(w: float, d: float, data: Dictionary) -> void:
	var wood: String = String(data.get("wood","6a4a34"))
	var height: float = float(data.get("height",2.6))
	s.box(root,Vector3(0,height/2,-d*0.42),Vector3(w,height,0.08),wood)
	var cols: int = maxi(2,floori(w/0.5))
	var rows: int = 4
	for x: int in cols+1:
		s.box(root,Vector3(-w/2+x*w/cols,height/2,0),Vector3(0.07,height,d),wood)
	for y: int in rows+1:
		s.box(root,Vector3(0,0.1+y*(height-0.2)/rows,0),Vector3(w,0.07,d),wood)
	var cloth: Array = data.get("colors",["4a6f8f","b4473a","d6b862","5d8160","a77ba0","e8e0cc","3d4a5c","c98a4a","7a3a4a"])
	for x: int in cols:
		for y: int in rows:
			var at := Vector3(-w/2+(x+0.5)*w/cols,0.14+y*(height-0.2)/rows,0)
			var hex: String = String(cloth[(x*3+y*5)%cloth.size()])
			for fold: int in 3:
				s.box(root,at+Vector3(0,0.06+fold*0.12,0.02),Vector3(w/cols-0.14,0.11,d*0.78),hex)
			s.box(root,at+Vector3(0,0.17,d*0.4),Vector3(w/cols-0.18,0.01,0.01),Color(hex).darkened(0.25).to_html(false))
	s.box(root,Vector3(-w*0.2,height+0.07,0),Vector3(w*0.25,0.08,d*0.7),String(cloth[1]))
	s.tilted_box(root,Vector3(-w*0.2,height-0.25,d*0.42),Vector3(w*0.22,0.6,0.02),String(cloth[1]),Vector3(0.05,0,0))

## 裁衣案: a long cutting table, a length of cloth spread on it, the ruler, shears, chalk and a
## pincushion; a finished robe folded at its end.
func _cutting_table(w: float, d: float, data: Dictionary) -> void:
	if data.has("winding"):
		Weaver.new().build(s,root,w,d,ambience,data)
		return
	_cutting_top(w,d)
	match String(data.get("workpiece", "")):
		"roast":
			_carving_board(w, d)
			return
		"cobbler":
			_cobblers_last(w, d)
			return
		"brocade":
			_silk_patterns(w, d, String(data.get("cloth", "1c6962")), String(data.get("robe", "b73147")))
			return
	s.box(root,Vector3(-w*0.1,0.92,0),Vector3(w*0.7,0.015,d*0.8),String(data.get("cloth","4a6f8f")))
	s.box(root,Vector3(-w*0.1,0.94,-d*0.3),Vector3(w*0.6,0.02,0.06),"c9a96a")
	s.tilted_box(root,Vector3(w*0.2,0.95,0.1),Vector3(0.22,0.02,0.06),"8a8d82",Vector3(0,0.5,0))
	s.tilted_box(root,Vector3(w*0.2,0.95,0.16),Vector3(0.22,0.02,0.06),"8a8d82",Vector3(0,-0.5,0))
	s.box(root,Vector3(w*0.38,0.98,-d*0.2),Vector3(0.14,0.1,0.14),"b8412f")
	s.box(root,Vector3(w*0.38,0.98,d*0.2),Vector3(0.36,0.14,0.3),String(data.get("robe","8a3a3a")))

## A butcher's block, cleaver and the first slices set out on celadon.
func _carving_board(w: float, d: float) -> void:
	var board := Vector3(-w*0.167, 0.973, 0)
	s.box(root, board, Vector3(w*0.52, 0.134, d*0.61), "d09955")
	for i: int in 13:
		var cut := board+Vector3(-0.24+sin(i*1.86)*w*0.13, 0.07, d*0.14*sin(i*3.4))
		s.tilted_box(root, cut, Vector3(0.014, 0.008, 0.42), "955332", Vector3(0, 0.4*sin(i), 0))
	s.box(root, board+Vector3(-0.37, 0.201, 0.11), Vector3(0.58, 0.266, 0.641), "af481d")
	s.box(root, board+Vector3(-0.37, 0.35, 0.11), Vector3(0.548, 0.09, 0.51), "d3691d")
	s.box(root, board+Vector3(-0.071, 0.212, 0.11), Vector3(0.024, 0.246, 0.522), "eeb58f")
	s.tilted_box(root, board+Vector3(0.46, 0.177, 0.06), Vector3(0.057, 0.252, 0.46), "a6a797", Vector3(0.29, 0, 0))
	s.tilted_box(root, board+Vector3(0.46, 0.332, 0.43), Vector3(0.084, 0.086, 0.38), "673624", Vector3(-0.16, 0, 0))
	var plate := Vector3(w*0.278, 0.956, -0.132)
	s.box(root, plate, Vector3(1.043, 0.086, 0.914), "60927c")
	s.box(root, plate+Vector3.UP*0.055, Vector3(0.953, 0.051, 0.823), "b3d3ad")
	for i: int in 6:
		var p := plate+Vector3((i-2.5)*0.139, 0.141, sin(i)*0.04)
		s.box(root, p, Vector3(0.12, 0.134, 0.51), "eac099")
		s.box(root, p+Vector3.UP*0.08, Vector3(0.121, 0.052, 0.54), "bb5327")
		s.box(root, p+Vector3(0, 0.127, sin(i*2.4)*0.17), Vector3(0.088, 0.042, 0.068), "78902c")


## A shoe part-way around its wooden last, the other sole still being stitched.
func _cobblers_last(w: float, d: float) -> void:
	var top := Vector3.UP * 0.91
	for i: int in 6:
		var strip := top + Vector3(-w*0.14, 0.016, (i-2.5)*d*0.133)
		s.box(root, strip, Vector3(w*(0.52 if i == 1 or i == 4 else 0.43), 0.032, d*0.133), "9b4926")
	for i: int in 2:
		var heel := top + Vector3(-w*0.27, 0.065, (i-0.5)*d*0.33)
		s.box(root, heel+Vector3.RIGHT*0.253, Vector3(0.72,0.066,0.284), "38211c")
		s.box(root, heel+Vector3(0.283,0.055,0), Vector3(0.696,0.049,0.295), "d09b54")
		if i == 0:
			s.box(root, heel+Vector3(0.25,0.136,0), Vector3(0.65,0.123,0.249), "d8a568")
			s.box(root, heel+Vector3(0.078,0.253,0), Vector3(0.336,0.135,0.246), "efc589")
			s.box(root, heel+Vector3(0.022,0.37,0), Vector3(0.207,0.104,0.217), "c99054")
			s.box(root, heel+Vector3(0.452,0.153,0), Vector3(0.326,0.156,0.308), "482625")
			s.box(root, heel+Vector3(0.324,0.179,0), Vector3(0.056,0.184,0.324), "c18039")
		else:
			for stitch: int in 6:
				for side: int in [-1,1]:
					s.box(root, heel+Vector3(0.014+stitch*0.102,0.084,0.118*side), Vector3(0.059,0.012,0.027), "fff0ba")
	# A dark iron mallet, bone-handled awl and two reels of waxed thread.
	var handle := top + Vector3(w*0.27,0.047,0.16)
	s.box(root, handle, Vector3(0.077,0.086,0.72), "573124")
	s.box(root, handle+Vector3(0,0.067,-0.28), Vector3(0.421,0.198,0.191), "424042")
	s.box(root, handle+Vector3(0.2,0.067,-0.28), Vector3(0.072,0.202,0.199), "a3acc0:gloss")
	s.box(root, handle+Vector3(0.224,0,0.191), Vector3(0.095,0.094,0.262), "ebce97")
	s.box(root, handle+Vector3(0.224,0,-0.039), Vector3(0.035,0.035,0.199), "ccd6dd:gloss")
	for i: int in 2:
		var spool := top + Vector3(w*0.228+i*0.227,0.1,-d*0.336)
		s.box(root, spool, Vector3(0.187,0.2,0.187), "fde3a3" if i == 0 else "51271a")
		s.box(root, spool+Vector3.UP*0.106, Vector3(0.103,0.059,0.103), "65422c")

## The pattern continues over the edge of the board onto the loose end.
func _silk_patterns(w: float, d: float, silk: String, robe: String) -> void:
	var top := Vector3(-w*0.154, 0.931, 0)
	var width := w*0.517
	s.box(root, top, Vector3(width,0.042,d), silk)
	s.box(root, top+Vector3(0,-0.318,d*0.5+0.019), Vector3(width,0.678,0.038), silk)
	for side: int in [-1,1]:
		var trim := top + Vector3.RIGHT * (side*(width*0.5-0.076))
		s.box(root, trim+Vector3.UP*0.026, Vector3(0.051,0.012,d), "ffc764")
		s.box(root, trim+Vector3(0,-0.315,d*0.5+0.044), Vector3(0.051,0.67,0.012), "edaa4f")
	for i: int in 5:
		var bloom := top + Vector3((i-2)*width*0.155, -0.35 if i%2 else -0.235, d*0.5+0.049)
		s.tilted_box(root,bloom,Vector3(0.149,0.149,0.032),"ffcc77",Vector3(0,0,PI/4))
		s.box(root,bloom+Vector3.BACK*0.02,Vector3(0.067,0.067,0.019),robe)
	for i: int in 15:
		s.box(root,top+Vector3((i-7)*width/15,-0.703,d*0.5+0.019),Vector3(0.059,0.092,0.033),"dfad62")
	# Brocade rolled onto a bamboo rod, a tailor's ruler and open shears.
	var roll := top + Vector3(0,0.204,-d*0.31)
	s.box(root,roll,Vector3(width+0.38,0.094,0.094),"77412c")
	s.box(root,roll,Vector3(width,0.366,0.384),robe)
	for side: int in [-1,1]:
		s.box(root,roll+Vector3.RIGHT*side*(width*0.5-0.097),Vector3(0.059,0.377,0.396),"efc686")
	s.box(root,top+Vector3(0,0.043,0),Vector3(width*0.88,0.043,0.11),"f4d399")
	for tick: int in 13:
		s.box(root,top+Vector3((tick-6)*width*0.065,0.069,-0.018),Vector3(0.022,0.011,0.069 if tick%3 == 0 else 0.036),"542e1e")
	var pivot := top + Vector3(0,0.067,d*0.26)
	for side: int in [-1,1]:
		s.tilted_box(root,pivot+Vector3(-0.082,0.019*side,0.02*side),Vector3(0.67,0.036,0.062),"cfeef4:gloss",Vector3(0,side*0.259,0))
		var grip := pivot+Vector3(0.31,0.036,-0.092*side)
		s.box(root,grip,Vector3(0.198,0.069,0.148),"d48b32")
		s.box(root,grip+Vector3.UP*0.036,Vector3(0.108,0.012,0.072),"68331f")
	s.box(root,pivot+Vector3.UP*0.043,Vector3(0.08,0.044,0.076),"fbd364")
	for i: int in 3:
		var bundle := Vector3(w*0.288,0.983+0.146*i,0.031*(i-1))
		s.box(root,bundle,Vector3(w*0.22,0.146,d*0.61),[robe,"e9b994","3b446a"][i])
	s.box(root, Vector3(w*0.288,1.357,0),Vector3(w*0.223,0.023,0.164),"ffd997")

func _cutting_top(w: float, d: float) -> void:
	s.box(root,Vector3(0,0.86,0),Vector3(w,0.1,d),"9a7a52")
	for x: float in [-w/2+0.1,w/2-0.1]:
		for z: float in [-d/2+0.1,d/2-0.1]:
			s.box(root,Vector3(x,0.4,z),Vector3(0.1,0.8,0.1),"6a4c33")
	s.box(root,Vector3(0,0.3,0),Vector3(w-0.2,0.06,d-0.2),"7a5a3e")

## 赌桌: a gaming table, its top marked out for 大 and 小, a dice cup and bowl, strings of
## cash, dominoes and the croupier's rake (赌，胜者赢双).
func _gaming_table(w: float, d: float, data: Dictionary) -> void:
	if data.has("guests"):
		Salon.new().build(s,root,w,d,ambience,data)
		return
	_cutting_top(w,d)
	s.box(root,Vector3(0,0.92,0),Vector3(w-0.12,0.02,d-0.12),String(data.get("felt","2f4a3a")))
	for side: float in [-1.0,1.0]:
		s.box(root,Vector3(side*w*0.22,0.935,0),Vector3(w*0.36,0.01,d*0.6),String(data.get("marks","8a3a2c")))
		var title := Label3D.new()
		title.text = TranslationServer.translate("大" if side<0 else "小")
		title.position = Vector3(side*w*0.22,0.95,0)
		title.rotation.x = -PI/2
		title.pixel_size = 0.006
		title.font_size = 48
		title.outline_size = 0
		title.modulate = Color("e6c66e")
		VoxelLettering.lay(title,Vector2(w*0.33,d*0.56))
		root.add_child(title)
	s.box(root,Vector3(0,1.0,-d*0.32),Vector3(0.3,0.14,0.3),"d8d2c2")
	s.box(root,Vector3(0,1.15,-d*0.32),Vector3(0.2,0.24,0.2),"3a2a22")
	for die: int in 3:
		s.box(root,Vector3(-0.05+die*0.06,1.08,-d*0.32+0.04),Vector3(0.045,0.045,0.045),"efe8d6")
	for pile: int in 6:
		var at := Vector3(rng.randf_range(-0.4,0.4)*w,0.95,rng.randf_range(-0.1,0.4)*d)
		for coin: int in rng.randi_range(1,4):
			s.box(root,at+Vector3(0,coin*0.025,0),Vector3(0.09,0.02,0.09),"c9a35e")
	for tile: int in 5:
		s.box(root,Vector3(-w*0.4+tile*0.07,0.96,d*0.35),Vector3(0.05,0.03,0.1),"e8e0cc")
	s.tilted_box(root,Vector3(w*0.35,0.97,-d*0.2),Vector3(0.04,0.03,0.6),"8a6a45",Vector3(0,0.7,0))
	for stool: int in int(data.get("stools",4)):
		var a: float = stool*TAU/float(data.get("stools",4))+0.3
		var at := Vector3(cos(a)*w*0.42,0,sin(a)*d*0.42)
		s.box(root,at+Vector3(0,0.42,0),Vector3(0.36,0.06,0.36),"6b4e36")
		s.box(root,at+Vector3(0,0.2,0),Vector3(0.26,0.4,0.26),"4f3a29")

## 香烛冥纸. Bundles of joss paper, one torn open to show the foil, and a wooden price board.
func _joss_counter(w: float, d: float) -> void:
	var top := Vector3(0,1.245,0)
	s.box(root,top+Vector3(0,0.012,0),Vector3(w*0.94,0.024,d*0.83),"335253")
	for side: float in [-1,1]:
		s.box(root,top+Vector3(0,0.027,side*d*0.37),Vector3(w*0.94,0.008,0.034),"cd914d")
		s.box(root,Vector3(side*(w/2-0.07),0.55,d/2+0.02),Vector3(0.08,1.10,0.05),"c18b48")
	for i: int in 3:
		var stack := top+Vector3(-w*0.36+i*0.56,0.024,(i%2-0.5)*0.29)
		var count := 6-i*2
		for layer: int in count:
			s.box(root,stack+Vector3(0.023*(layer%3),layer*0.064+0.032,0),Vector3(0.48,0.064,0.63),["dfbb67","f3d78f"][layer%2])
		s.box(root,stack+Vector3(0,count*0.064+0.006,0),Vector3(0.27,0.012,0.32),"d89238:gloss")
		if i < 2:
			s.box(root,stack+Vector3(0,count*0.032+0.012,0),Vector3(0.045,count*0.064+0.024,0.65),"ab3928")
	# The board's ink strokes are on the customer side.
	var board := top+Vector3(w*0.036,0.024,d*0.24)
	s.box(root,board+Vector3(0,0.03,0),Vector3(0.65,0.06,0.26),"492922")
	s.box(root,board+Vector3(0,0.27,0),Vector3(0.57,0.43,0.08),"99602e")
	for i: int in 4:
		for line: int in 3:
			s.box(root,board+Vector3((i-1.5)*0.12,0.39-line*0.096,0.045),Vector3(0.046+(line+i)%3*0.022,0.04,0.011),"341e1b")
	s.box(root,board+Vector3(0.18,0.135,0.05),Vector3(0.067,0.067,0.021),"b73320")
	# Unlit candles and incense tied up in red paper.
	for i: int in 2:
		var jar := top+Vector3(w*0.245+i*0.55,0.024,i*0.24-0.14)
		s.box(root,jar+Vector3(0,0.18,0),Vector3(0.43,0.36,0.43),"693128")
		s.box(root,jar+Vector3(0,0.36,0),Vector3(0.46,0.043,0.46),"d19744")
		for j: int in 9:
			var stalk := jar+Vector3((j%3-1)*0.11,0.38,(floori(j/3.0)-1)*0.11)
			var h := 0.46+0.036*(j%4)-i*0.21
			s.box(root,stalk+Vector3(0,h/2,0),Vector3(0.084,h,0.084),"b46932" if i == 0 else "cf3625")
			s.box(root,stalk+Vector3(0,h+0.018,0),Vector3(0.026,0.038,0.026),"f6cd80")
		s.box(root,jar+Vector3(0,0.49,0),Vector3(0.34,0.062,0.34),"eb9f36")

## 杂货架: a general store's shelves — baskets, brooms, oil jars, rope, lamps, bowls, sandals.
func _sundry_shelf(w: float, d: float, data: Dictionary) -> void:
	var wood: String = String(data.get("wood","6e5038"))
	var height: float = float(data.get("height",2.5))
	for x: float in [-w/2+0.06,w/2-0.06]:
		s.box(root,Vector3(x,height/2,0),Vector3(0.1,height,d),wood)
	for y: float in [0.1,height*0.36,height*0.68,height]:
		s.box(root,Vector3(0,y,0),Vector3(w,0.07,d),wood)
	var cols: int = maxi(2,floori(w/0.42))
	# At the steep camera angle a deep shelf hides stock against the back.
	var hanging: bool = data.get("brooms",false)
	var lip := maxf(0.0,d/2-0.19) if hanging else 0.0
	for row: int in 3:
		var y: float = [0.14,height*0.36+0.04,height*0.68+0.04][row]
		for col: int in cols:
			var at := Vector3(-w/2+(col+0.5)*w/cols,y,lip)
			match (col+row*2)%6:
				0:
					s.box(root,at+Vector3(0,0.15,0),Vector3(0.28,0.3,0.28),"a68a55")
				1:
					s.box(root,at+Vector3(0,0.18,0),Vector3(0.2,0.36,0.2),"5b3f2f")
					s.box(root,at+Vector3(0,0.4,0),Vector3(0.12,0.06,0.12),"b23a2b")
				2:
					s.box(root,at+Vector3(0,0.06,0),Vector3(0.3,0.12,0.3),"b09a6c")
					s.box(root,at+Vector3(0,0.13,0),Vector3(0.14,0.04,0.14),"8a7044")
				3:
					for bowl: int in 3:
						s.box(root,at+Vector3(0,0.04+bowl*0.06,0),Vector3(0.22,0.05,0.22),"d8d2c2")
				4:
					s.box(root,at+Vector3(0,0.03,0),Vector3(0.26,0.05,0.34),"c4ad72")
				5:
					s.box(root,at+Vector3(0,0.14,0),Vector3(0.16,0.24,0.16),"8a6a3e")
					s.box(root,at+Vector3(0,0.28,0),Vector3(0.1,0.05,0.1),"ffb858")
	if hanging:
		# Bundles stacked high, leaving one end free for a stock tally.
		for i: int in 3:
			var bale := Vector3((i-1)*0.81-0.41,height+0.036,0.04)
			var tall := 0.27+0.092*i
			s.box(root,bale+Vector3.UP*tall/2,Vector3(0.69,tall,0.77),["ae793f","95532f","c8a162"][i])
			for side: float in [-1,1]:
				s.box(root,bale+Vector3(0.196*side,tall/2+0.009,0),Vector3(0.049,tall+0.018,0.81),"704124")
			s.box(root,bale+Vector3(0,tall/2,0.39),Vector3(0.17,0.17,0.018),"e2c288")
			s.box(root,bale+Vector3(0,tall/2,0.405),Vector3(0.061,0.103,0.015),"a4371d")
		# Bamboo handles hung from pegs along the high shelf, split straw bound in twine.
		for i: int in 3:
			var peg := Vector3(w*0.085+i*0.55,height,d/2)
			s.box(root,peg+Vector3(0,0,0.085),Vector3(0.074,0.094,0.22),"b08a54")
			var h := 1.19+i*0.084
			s.box(root,peg+Vector3(0,-h/2,0.14),Vector3(0.064,h,0.064),"ad934f")
			for band: int in 3:
				s.box(root,peg+Vector3(0,-h*0.27*(band+1),0.14),Vector3(0.072,0.043,0.072),"80612e")
			for strip: int in 7:
				var delta := strip-3
				s.tilted_box(root,peg+Vector3(0.045*delta,-h-0.28,0.14),Vector3(0.047,0.68+strip%3*0.044,0.09),["dbac63","b9863b","ce933b"][strip%3],Vector3(0,0,delta*0.069))
			s.box(root,peg+Vector3(0,-h+0.025,0.14),Vector3(0.23,0.098,0.12),"a3341e")
		return
	for broom: int in 2:
		s.tilted_box(root,Vector3(w/2+0.12,0.75,-d*0.2+broom*0.25),Vector3(0.04,1.4,0.04),"8a7044",Vector3(0,0,-0.12))
		s.box(root,Vector3(w/2+0.2,0.12,-d*0.2+broom*0.25),Vector3(0.16,0.26,0.12),"c4ad72")

## 药碾: the boat-shaped iron trough and its wheel for grinding herbs, on a low stand.
func _herb_mortar(w: float, data: Dictionary) -> void:
	s.box(root,Vector3(0,0.2,0),Vector3(w*0.8,0.4,w*0.4),String(data.get("wood","6a4c33")))
	s.box(root,Vector3(0,0.5,0),Vector3(w*0.75,0.2,0.26),"4a4440")
	s.box(root,Vector3(0,0.6,0),Vector3(w*0.6,0.02,0.12),"7d8a52")
	s.box(root,Vector3(0.05,0.66,0),Vector3(0.06,0.3,0.3),"5a5450")
	s.box(root,Vector3(0.05,0.66,0),Vector3(0.5,0.04,0.04),"8a6a45")

## 甲架: armour on a stand — a scaled coat, helmet and a round shield leaned against it.
func _armor_stand(data: Dictionary) -> void:
	s.box(root,Vector3(0,0.05,0),Vector3(0.6,0.1,0.5),"5b4433")
	s.box(root,Vector3(0,0.9,0),Vector3(0.08,1.7,0.08),"5b4433")
	s.box(root,Vector3(0,1.5,0),Vector3(0.7,0.08,0.08),"5b4433")
	var scales: String = String(data.get("scales","6f7a7a"))
	s.box(root,Vector3(0,1.15,0),Vector3(0.6,0.7,0.32),scales)
	for row: int in 4:
		s.box(root,Vector3(0,0.86+row*0.16,0.17),Vector3(0.62,0.04,0.02),Color(scales).lightened(0.18).to_html(false))
	s.box(root,Vector3(0,1.72,0),Vector3(0.34,0.3,0.34),scales)
	s.box(root,Vector3(0,1.92,0),Vector3(0.06,0.14,0.06),"b8412f")
	s.tilted_box(root,Vector3(0.36,0.4,0.15),Vector3(0.6,0.6,0.06),String(data.get("shield","7a4a32")),Vector3(-0.2,0.4,0))

## 茶叶架: shelves of tea jars and paper-wrapped bricks, each with its red label.
func _tea_shelf(w: float, d: float, data: Dictionary) -> void:
	var wood: String = String(data.get("wood","5c3f2b"))
	var height: float = float(data.get("height",2.4))
	for x: float in [-w/2+0.06,w/2-0.06]:
		s.box(root,Vector3(x,height/2,0),Vector3(0.1,height,d),wood)
	s.box(root,Vector3(0,height/2,-d/2+0.03),Vector3(w,height,0.06),wood)
	var jars: Array = data.get("colors",["5d7f78","8b5440","3f5a52","b08a5e","6b5a3e"])
	# Keep the labels at the front lip, clear of the shelf above in the high view.
	var front := maxf(0.0,d*0.5-0.17) if data.get("front",false) else 0.0
	for row: int in 4:
		var y: float = 0.1+row*(height-0.2)/4.0
		s.box(root,Vector3(0,y,0),Vector3(w,0.06,d),wood)
		var count: int = maxi(2,floori(w/0.3))
		for i: int in count:
			var at := Vector3(-w/2+0.2+i*(w-0.4)/maxf(1,count-1),y+0.03,front)
			if (i+row)%3==2:
				s.box(root,at+Vector3(0,0.08,0),Vector3(0.24,0.16,0.18),"d8ccaa")
				s.box(root,at+Vector3(0,0.08,0.092),Vector3(0.08,0.1,0.01),"b8412f")
			else:
				s.box(root,at+Vector3(0,0.14,0),Vector3(0.2,0.28,0.2),String(jars[(i+row)%jars.size()]))
				s.box(root,at+Vector3(0,0.3,0),Vector3(0.12,0.05,0.12),"3d3530")
				s.box(root,at+Vector3(0,0.15,0.102),Vector3(0.1,0.12,0.01),"c0392b")
	s.box(root,Vector3(0,height+0.05,0),Vector3(w+0.08,0.1,d+0.08),wood)

## 秤: a steelyard hung from a beam or hook, its pan and sliding weight.
func _steelyard(data: Dictionary) -> void:
	var y: float = float(data.get("height",2.2))
	if data.has("frame"):
		var wood := String(data["frame"])
		for sign_x: int in [-1,1]:
			var x := sign_x * 0.43
			s.box(root,Vector3(x,y*0.5+0.08,-0.28),Vector3(0.083,y+0.16,0.09),wood)
			s.box(root,Vector3(x,0.07,-0.08),Vector3(0.132,0.14,1.04),wood)
			s.box(root,Vector3(x,y-0.075,-0.28),Vector3(0.116,0.086,0.12),"dcac63")
		s.box(root,Vector3(0,y+0.16,-0.28),Vector3(1.0,0.081,0.09),wood)
		s.box(root,Vector3(0,y+0.16,-0.12),Vector3(0.078,0.085,0.48),"976137")
		for i: int in 6:
			s.box(root,Vector3(0.048*i,y-0.177+0.003*i,0.019),Vector3(0.014,0.042,0.009),"efc57a")
		s.box(root,Vector3(-0.35,y-0.7,0),Vector3(0.23,0.075,0.17),"d7a04f")
	s.box(root,Vector3(0,y,0),Vector3(0.03,0.3,0.03),"8a8d82")
	s.tilted_box(root,Vector3(0,y-0.2,0),Vector3(0.9,0.03,0.03),"8a6a45",Vector3(0,0,0.06))
	s.box(root,Vector3(-0.35,y-0.5,0),Vector3(0.02,0.5,0.02),"8a8d82")
	s.box(root,Vector3(-0.35,y-0.76,0),Vector3(0.36,0.04,0.36),"8a8d82")
	s.box(root,Vector3(0.3,y-0.3,0),Vector3(0.08,0.12,0.08),"3d3d3a")

## 大锅灶: a brick stove with a great iron pot of rice gruel, its fire showing under it, steam
## rising, a ladle and a stack of bowls by it (斋院's kitchen).
func _cauldron(w: float, d: float, data: Dictionary) -> void:
	if data.get("firebox", false):
		preload("res://presentation/voxel/props/voxel_masonry_stove.gd").new(s, root).build(w, d, data, ambience)
		return
	if data.get("suspended", false):
		# A broad stone pit in a low room. Keep the bail below the beams.
		var fire := preload("res://presentation/voxel/props/voxel_cookfire.gd").new()
		root.add_child(fire)
		fire.build(s, ambience, minf(minf(w, d), 1.53), 4.2)
		return
	s.box(root,Vector3(0,0.45,0),Vector3(w*0.9,0.9,w*0.8),String(data.get("brick","8a6a54")))
	s.box(root,Vector3(0,0.92,0),Vector3(w*0.95,0.06,w*0.85),"6e5646")
	s.box(root,Vector3(0,0.28,w*0.4+0.01),Vector3(0.4,0.3,0.02),"ff8a3a:glow")
	s.box(root,Vector3(0,1.02,0),Vector3(w*0.62,0.22,w*0.58),"2f2c2a")
	s.box(root,Vector3(0,1.14,0),Vector3(w*0.52,0.02,w*0.48),String(data.get("gruel","e2d8bc")))
	# A bamboo steamer stacked on the pot (`steamer`: kitchen.c's 蒸笼), its lid on.
	if data.get("steamer",false):
		for ring: int in 3:
			s.box(root,Vector3(0,1.24+ring*0.2,0),Vector3(w*0.54,0.18,w*0.5),["c8a868","b89858","c4a462"][ring])
			s.box(root,Vector3(0,1.24+ring*0.2,w*0.25+0.005),Vector3(w*0.54,0.03,0.01),"8a6a3a")
		s.box(root,Vector3(0,1.86,0),Vector3(w*0.5,0.08,w*0.46),"d4b878")
		s.box(root,Vector3(0,1.92,0),Vector3(0.18,0.06,0.06),"8a6a3a")
	if not data.get("steamer",false):
		s.tilted_box(root,Vector3(w*0.2,1.3,0),Vector3(0.05,0.6,0.05),"8a6a45",Vector3(0,0,0.5))
	for bowl: int in 4:
		s.box(root,Vector3(-w*0.35,0.98+bowl*0.06,w*0.25),Vector3(0.22,0.05,0.22),"d8d2c2")
	var fire := OmniLight3D.new()
	fire.position = Vector3(0,0.3,w*0.6)
	fire.light_color = Color("ff9a4a")
	fire.omni_range = 2.6
	fire.set_meta("day_energy",0.3)
	fire.set_meta("night_energy",0.8)
	fire.set_meta("flicker",0.18)
	root.add_child(fire)
	if ambience != null:
		ambience.smoke(root,Vector3(0,1.95 if data.get("steamer",false) else 1.2,0),"eeece6",5,0.18)

## 木人桩: a post with three stubby arms and a leg, the wood worn pale where it is struck.
## 铁盾会's shield rack (native:fanfang/shield_yard, 番坊 B: 北墙下一排盾牌架，架上的圆盾一面挨一面): two
## posts and a rail along the back, the round shields (`shields`, else as many as fit) leaning on
## it rim to rim, each a red face (`face`) with a bronze boss, a few scarred paler where sword
## points landed. `wood` the rack's.
func _shield_rack(w: float, d: float, data: Dictionary) -> void:
	var wood: String = String(data.get("wood","5a4434"))
	var face: String = String(data.get("face","8a2a22"))
	var boss: String = String(data.get("boss","b89040"))
	var rim: String = String(data.get("rim","3e3a36"))
	for x: float in [-w/2+0.1,w/2-0.1]:
		s.box(root,Vector3(x,0.7,-d/2+0.08),Vector3(0.14,1.4,0.14),wood)
	s.box(root,Vector3(0,1.3,-d/2+0.08),Vector3(w,0.1,0.12),wood)
	s.box(root,Vector3(0,0.06,-d/2+0.2),Vector3(w,0.1,0.24),wood)
	var count: int = int(data.get("shields",maxi(2,floori(w/0.82))))
	var step: float = (w-0.4)/maxf(count-1,1)
	for i: int in count:
		var x: float = -w/2+0.2+i*step if count>1 else 0.0
		var shield := Node3D.new()
		shield.position = Vector3(x,0.12,-d/2+0.46)
		shield.rotation.x = -0.32
		root.add_child(shield)
		var radius: float = 0.38
		var tone: String = face if i%4!=2 else Color(face).lightened(0.12).to_html(false)
		# A round face stepped out of boxes, its rim a shade of iron.
		for ring: int in 4:
			var rr: float = radius*(1.0-ring*0.22)
			var y: float = radius+(ring-1.5)*radius*0.44
			s.box(shield,Vector3(0,y,0),Vector3(rr*2.0,radius*0.46,0.06),tone if ring>0 and ring<3 else rim)
		s.box(shield,Vector3(0,radius,0.04),Vector3(0.18,0.18,0.06),boss)
		if i%3==1:
			s.box(shield,Vector3(0.1,radius+0.14,0.035),Vector3(0.05,0.14,0.02),"c8b08a")

## A laced striking pad over a square core, with worn dowels projecting
## through the bindings. Keep even the toe inside the one-tile plinth.
func _padded_post(wood: String, wrap: String) -> void:
	s.box(root,Vector3(0,0.075,0),Vector3(0.9,0.15,0.87),"484343")
	s.box(root,Vector3(0,0.192,0),Vector3(0.73,0.09,0.70),"7c7261")
	for side: int in [-1,1]:
		s.box(root,Vector3(side*0.28,0.28,-0.08),Vector3(0.09,0.14,0.39),"392a20")
		s.box(root,Vector3(side*0.18,1.47,0.14),Vector3(0.109,0.115,0.58),"b87c43")
		s.box(root,Vector3(side*0.18,1.47,0.435),Vector3(0.09,0.096,0.022),"d5a874")
	s.box(root,Vector3(0,1.08,-0.092),Vector3(0.36,1.78,0.34),wood)
	s.box(root,Vector3(0,1.986,-0.092),Vector3(0.31,0.032,0.29),"ba8653")
	for y: float in [0.40,0.81,1.63,1.85]:
		s.box(root,Vector3(0,y,-0.092),Vector3(0.39,0.072,0.37),"473127")
	for i: int in 7:
		s.box(root,Vector3(0,0.91+0.077*i,-0.09),Vector3(0.43,0.075,0.42),
			"cd9c68" if i==0 or i==6 else wrap)
	for j: int in 3:
		s.box(root,Vector3(-0.115,1.023+0.083*j,0.127),Vector3(0.078,0.023,0.017),"e1be84")
	s.box(root,Vector3(0,0.662,0.23),Vector3(0.11,0.11,0.47),"ae7038")
	s.box(root,Vector3(0,0.505,0.409),Vector3(0.113,0.24,0.114),"8f582f")


## Mounted sabre practice. The left shoulder of the target faces the viewer's
## right. Fresh cuts climb the shoulder, exposing heartwood under the bark.
func _sabre_target(wood: String, at: Vector3) -> void:
	var wear := Shapes.spot_rng(root.position + at, 82)
	s.box(root, at + Vector3(0,0.075,0), Vector3(0.85,0.15,0.75), "584136")
	s.box(root, at + Vector3(0,0.19,0), Vector3(0.59,0.10,0.56), "917457")
	s.box(root, at + Vector3(0,1.02,0), Vector3(0.27,1.63,0.26), wood)
	s.box(root, at + Vector3(0,1.11,0), Vector3(0.44,0.78,0.41), wood)
	s.box(root, at + Vector3(0,1.80,0), Vector3(0.335,0.39,0.32), wood)
	s.box(root, at + Vector3(0,2.01,0), Vector3(0.32,0.03,0.31), "d29a53")
	s.box(root, at + Vector3(0,1.82,0), Vector3(0.35,0.094,0.34), "9a3d25")
	s.box(root, at + Vector3(-0.325,1.40,0), Vector3(0.21,0.26,0.34), wood)
	s.box(root, at + Vector3(-0.33,1.40,0.175), Vector3(0.054,0.24,0.027), "362623")
	for band: int in 5:
		s.box(root, at + Vector3(0,0.79+0.064*band,0), Vector3(0.47,0.057,0.435),
			"9a6335" if band%2 else "c99856")
	for i: int in 4:
		var h := 0.185 - 0.042 * i
		var x := 0.246 + 0.058 * i
		s.box(root, at + Vector3(x,1.25+h*0.5,0), Vector3(0.058,h,0.32), wood)
		s.box(root, at + Vector3(x,1.263+h,0), Vector3(0.058,0.03,0.325), "f2c179" if i%2 else "da9346")
	for i: int in 3:
		s.tilted_box(root, at + Vector3(0.11,1.19+i*0.1,0.216), Vector3(0.22,0.037,0.018),
			"eec688" if i==1 else "d59656", Vector3(0,0,-0.40))
	for i: int in 19:
		var p := Vector3(wear.randf_range(-0.21,0.84),0.028,wear.randf_range(0.40,0.97))
		s.tilted_box(root, at + p, Vector3(wear.randf_range(0.055,0.143),0.028,0.038),
			["bf7a42","864723","eec285"][i%3], Vector3(0,wear.randf_range(0,PI),0))


func _training_post(data: Dictionary, depth: float) -> void:
	if data.get("sword_cuts", false):
		var count := maxi(1,roundi(depth))
		for i: int in count:
			var offset := ((i+0.5)/count-0.5)*depth
			_sabre_target(String(data.get("wood", "7a4b2a")),Vector3(0,0,offset))
		return
	if data.has("wrap"):
		_padded_post(String(data.get("wood","845033")),String(data["wrap"]))
		return
	var wood: String = String(data.get("wood","7a5a3e"))
	s.box(root,Vector3(0,0.1,0),Vector3(0.6,0.2,0.6),"6a5a48")
	s.box(root,Vector3(0,1.0,0),Vector3(0.3,1.8,0.3),wood)
	s.box(root,Vector3(0,1.25,0.15),Vector3(0.22,0.4,0.04),"b49b72")
	for arm: Vector3 in [Vector3(-0.12,1.45,0.3),Vector3(0.12,1.45,0.3),Vector3(0,1.1,0.32)]:
		s.tilted_box(root,arm,Vector3(0.08,0.08,0.4),"8a6a45",Vector3(-0.2,0,0))
	s.tilted_box(root,Vector3(0,0.55,0.3),Vector3(0.09,0.09,0.42),"8a6a45",Vector3(0.6,0,0))

## 石锁: the small pair sits to one side when someone practises with a two-handed lock.
func _stone_weights(data: Dictionary, w: float, d: float) -> void:
	var training := data.has("lifter") and w >= 1.5 and d >= 1.0
	for i: int in 2:
		var at := Vector3(-0.2+i*0.42,0,0.05*i)
		if training:
			at = Vector3(0.55, 0, -0.26 + 0.49 * i)
		s.box(root,at+Vector3(0,0.14,0),Vector3(0.32,0.26,0.2),["8a8a7e","9a998c"][i])
		s.box(root,at+Vector3(0,0.33,0),Vector3(0.2,0.08,0.06),"7c7b70")
		for side: float in [-0.1,0.1]:
			s.box(root,at+Vector3(side,0.31,0),Vector3(0.05,0.12,0.06),"7c7b70")
	if not training:
		return
	var lifter := StoneLifter.new()
	lifter.name = "StoneLifter"
	lifter.configure(data["lifter"])
	lifter.air = ambience
	lifter.position = Vector3(-0.15, 0, -0.30)
	lifter.centre = root.transform * (lifter.position + Vector3.UP)
	lifter.delay = Shapes.spot_rng(root.position, 58).randf_range(0.1, 4.2)
	# Keep the hollow stone lock in the yard after the trainee leaves.
	var weight := Node3D.new()
	weight.name = "TrainingLock"
	weight.position = lifter.position + StoneLifter.REST
	root.add_child(weight)
	s.box(weight, Vector3(0, -0.44, 0), Vector3(0.78, 0.245, 0.29), "6c7178")
	s.box(weight, Vector3(0, -0.298, 0), Vector3(0.71, 0.06, 0.24), "a6aa9e")
	s.box(weight, Vector3(0, -0.435, 0.15), Vector3(0.158, 0.158, 0.026), "934429")
	for side: int in [-1, 1]:
		s.box(weight, Vector3(0.322 * side, -0.145, 0), Vector3(0.087, 0.31, 0.12), "81847c")
		s.box(weight, Vector3(0.19 * side, 0, 0), Vector3(0.183, 0.104, 0.1), "9d7240")
	s.box(weight, Vector3.ZERO, Vector3(0.725, 0.086, 0.094), "aba794")
	lifter.weight = weight
	root.add_child(lifter)


class StoneLifter extends Town.Bystander:
	# The position of the handle with the lock on the ground, relative to the feet.
	const REST := Vector3(0, 0.566, 0.357)
	var weight: Node3D

	func _process(delta: float) -> void:
		super._process(delta)
		if not visible:
			weight.position = position + REST

	func _work() -> void:
		# Two pulls, a longer hold on the second, then release and catch breath.
		var t := fposmod(clock + 0.34 * sin(clock * 0.8), 8.1)
		var grip := smoothstep(0.0, 0.93, t) - smoothstep(5.94, 6.82, t)
		var lift := smoothstep(1.2, 2.05, t) - smoothstep(2.37, 3.24, t) \
			+ smoothstep(3.56, 4.3, t) - smoothstep(4.96, 5.75, t)
		var angle := 0.3 + 0.4 * grip - 0.34 * lift
		var hip := _y(0.57)
		var height := hip * cos(angle)
		torso.rotation.x = 0.08 + 0.40 * grip - 0.44 * lift
		torso.position = Vector3.UP * (height + _breath() * (1.0 - grip)) - torso.basis.y * hip
		for i: int in 2:
			var side := 2 * i - 1
			# Pivot about the ankles so the shoes keep their wide stance.
			legs[i].rotation.z = side * angle
			legs[i].position = Vector3(side * (0.36 - (hip - 0.14) * sin(angle)), height, 0)
			arms[i].rotation = Vector3(-0.18 - 0.5 * grip - 1.11 * lift, 0, -side * 0.42 * grip)
		# Symmetric grips. Follow the height and depth of the fists, keeping the bar level.
		var fist := torso.transform * arms[0].transform * Vector3(0, -0.406 * _torso_k, 0.03)
		weight.position = position + (Vector3(0, maxf(REST.y, fist.y), fist.z) if lift > 0 else REST)

## 石匠的成品及半成品 (house1.c: 石桌、石椅、墓碑等): a round stone table on its drum, a stool or two,
## a tombstone dressed and lettered, another only roughed out, the mason's chips round them
## (`items`: which, in order along the footprint's long side).
func _stone_goods(w: float, d: float, look: Dictionary) -> void:
	var stones: Array = look.get("colors",["8f9084","9b9b8e","85877b","a3a294"])
	var items: Array = look.get("items",["tombstone","table","stool","rough"])
	var long: float = maxf(w,d)
	for i: int in items.size():
		var t: float = -long/2+(i+0.5)*long/items.size()
		var at := Vector3(t,0,0) if w >= d else Vector3(0,0,t)
		var hex: String = String(stones[i%stones.size()])
		match String(items[i]):
			"tombstone":
				s.box(root,at+Vector3(0,0.08,0),Vector3(0.6,0.16,0.36),Color(hex).darkened(0.1).to_html(false))
				s.box(root,at+Vector3(0,0.66,0),Vector3(0.5,1.0,0.14),hex)
				s.box(root,at+Vector3(0,1.2,0),Vector3(0.56,0.12,0.18),hex)
				for line: int in 4:
					s.box(root,at+Vector3(0,0.95-line*0.17,0.075),Vector3(0.05,0.1,0.01),"4a4840")
			"rough":
				s.shard(root,at+Vector3(0,0.45,0),Vector3(0.55,0.9,0.3),hex,i,0.1)
				s.box(root,at+Vector3(0,0.75,0.12),Vector3(0.4,0.3,0.06),Color(hex).lightened(0.12).to_html(false))
			"table":
				s.box(root,at+Vector3(0,0.3,0),Vector3(0.34,0.6,0.34),hex)
				s.box(root,at+Vector3(0,0.66,0),Vector3(0.8,0.12,0.8),hex)
				s.box(root,at+Vector3(0,0.66,0),Vector3(0.62,0.13,0.95),hex)
				s.box(root,at+Vector3(0,0.66,0),Vector3(0.95,0.13,0.62),hex)
			"stool":
				s.box(root,at+Vector3(0,0.2,0),Vector3(0.36,0.4,0.36),hex)
				s.box(root,at+Vector3(0,0.42,0),Vector3(0.42,0.06,0.42),Color(hex).lightened(0.06).to_html(false))
			"mortar":
				s.box(root,at+Vector3(0,0.22,0),Vector3(0.5,0.44,0.5),hex)
				s.box(root,at+Vector3(0,0.43,0),Vector3(0.32,0.03,0.32),"3e3c36")
		for chip: int in 3:
			s.box(root,at+Vector3(sin(i*3.1+chip)*0.3,0.01,cos(i*1.7+chip)*0.25),Vector3(0.07,0.02,0.05),"a8a798")
