extends RefCounted

## Furniture: what stands on a blocked box of the map layout (its `look`, read from the
## scene's Furnishings nodes). The box is the footprint; these forms only render it.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const VacantStudy = preload("res://presentation/voxel/props/voxel_vacant_study.gd")
const StrawCot = preload("res://presentation/voxel/props/voxel_straw_cot.gd")
const Embroidery = preload("res://presentation/voxel/props/voxel_embroidery.gd")
const Textiles = preload("res://presentation/voxel/props/voxel_textiles.gd")
const TeaHouse = preload("res://presentation/voxel/props/voxel_tea_house.gd")
const Dining = preload("res://presentation/voxel/props/voxel_dining.gd")
const Tableware = preload("res://presentation/voxel/props/voxel_tableware.gd")
var s: Shapes
var root: Node3D
var rng: RandomNumberGenerator
## The tea stove's steam (null where nothing moves).
var ambience: VoxelAmbience

func draw(shapes: Shapes, parent: Node3D, data: Dictionary, w: float, d: float) -> bool:
	s = shapes
	root = parent
	var tone: String = String(data.get("cloth","738a79"))
	match String(data["kind"]):
		"table":
			if data.get("fallen",false):
				var board := String(data["wood"])
				s.tilted_box(root,Vector3(0,d*0.46,0.26),Vector3(w,0.17,d),board,Vector3(-1.31,0,0))
				for x: float in [-w*0.4,w*0.4]:
					for y: float in [0.17,d*0.75]:
						s.tilted_box(root,Vector3(x,y,-0.14),Vector3(0.146,0.14,0.8),board,Vector3(0.26,0,0))
				return true
			# `wood`: the table's own wood (逆灵宫's black lacquer), its frame and legs darker.
			var wood: String = String(data.get("wood",""))
			s.box(root,Vector3(0,0.86,0),Vector3(w,0.18,d),_shade(wood,0.3,"76523a"))
			var boards: Array = ["ae8155","a97c51","b2865a"] if wood.is_empty() else [wood,_shade(wood,0.03,""),_shade(wood,-0.03,"")]
			for board: int in 3:
				s.box(root,Vector3(0,0.96,(board-1)*d/3),Vector3(w-0.05,0.07,d/3-0.012),boards[board])
			for x: float in [-w*0.4,w*0.4]:
				for z: float in [-d*0.35,d*0.35]:
					s.box(root,Vector3(x,0.43,z),Vector3(0.15,0.86,0.15),_shade(wood,0.3,"765138"))
			if data.has("awning"):
				_desk_awning(w, d, data["awning"])
			if data.get("stonework", false):
				_masons_bench(w, d)
				return true
			# Tucked seats remain inside the authored table collision footprint; `askew` (a seed)
			# leaves them pushed back and turned, as the last sitters left them.
			var served: bool = data.get("set","") in Tableware.SETTINGS
			for z: float in [-d*0.34,d*0.34]:
				var seat := Node3D.new()
				seat.position = Vector3(0,0,z)
				if data.has("askew"):
					var turn: int = hash(int(data["askew"])+roundi(z*100))
					seat.position += Vector3(float(turn%9-4)*0.03,0,signf(z)*0.06)
					seat.rotation.y = float(turn%13-6)*0.035
				if served:
					# Keep pushed-back benches between the table legs and inside
					# the footprint, even with an askew setting.
					seat.scale.x = 0.91
					seat.rotation.y = clampf(seat.rotation.y,-0.1,0.1)
					seat.position.x = clampf(seat.position.x,-w*0.03,w*0.03)
					seat.position.z = z*0.86
				root.add_child(seat)
				if s.merged.has(root):
					s.merge(seat,s.merged[root])
				s.box(seat,Vector3(0,0.42,0),Vector3(w*0.69,0.12,d*0.27),_shade(wood,0.12,"987149"))
				for x: float in [-w*0.26,w*0.26]:
					s.box(seat,Vector3(x,0.19,0),Vector3(0.13,0.38,0.17),_shade(wood,0.4,"654933"))
			if data.get("reading", false):
				_book(Vector3(-w*0.24,1.045,-0.12),"365155")
				_book(Vector3(-w*0.21,1.145,-0.096),"b77938")
				# An unrolled letter between a pair of turned wooden rods.
				s.box(root,Vector3(0.24,1.013,0.04),Vector3(0.62,0.035,0.49),"f1dba1")
				for side: int in [-1,1]:
					s.box(root,Vector3(0.24+0.316*side,1.035,0.04),Vector3(0.067,0.068,0.55),"864531")
				for i: int in 5:
					s.box(root,Vector3(0.422-0.088*i,1.036,-0.015),Vector3(0.028,0.011,0.30-0.035*(i%3)),"49382a")
				s.box(root,Vector3(0.09,1.036,0.20),Vector3(0.063,0.01,0.063),"af3017")
				return true
			# `set`: what is on it instead (VoxelLife draws it); a plain setting otherwise.
			if data.has("set"):
				return true
			s.box(root,Vector3(-0.4,1.01,0),Vector3(0.4,0.08,0.3),"d9d8b7")
			s.box(root,Vector3(0.35,1.13,0),Vector3(0.22,0.28,0.22),"72998a")
			s.box(root,Vector3(0.52,1.12,0),Vector3(0.15,0.08,0.07),"72998a")
			s.box(root,Vector3(0.2,1.05,0.2),Vector3(0.13,0.1,0.13),"e4dbb8")
			s.box(root,Vector3(-0.4,1.08,0),Vector3(0.23,0.08,0.18),"c29356")
			s.box(root,Vector3(w*0.32,1.01,-d*0.3),Vector3(0.24,0.03,0.025),"d3b57b")
			s.box(root,Vector3(w*0.32,1.01,-d*0.3+0.055),Vector3(0.24,0.03,0.025),"d3b57b")
		"counter":
			if data.get("serving","")=="tavern":
				_serving_bar(w,d)
				return true
			s.box(root,Vector3(0,0.6,0),Vector3(w,1.2,d),"825b3b")
			s.box(root,Vector3(0,1.25,0),Vector3(w+0.12,0.15,d+0.12),"bc8654")
			for x: int in ceili(w/0.8):
				s.box(root,Vector3(-w/2+0.4+x*0.8,0.6,d/2+0.02),Vector3(0.68,0.8,0.05),"a16c44")
				s.box(root,Vector3(-w/2+0.4+x*0.8,0.6,d/2+0.055),Vector3(0.52,0.60,0.03),"74513a")
				s.box(root,Vector3(-w/2+0.4+x*0.8,0.6,d/2+0.075),Vector3(0.44,0.49,0.02),"94704a")
			for i: int in 4:
				s.box(root,Vector3(-w/2+0.8+i*0.33,1.5,0),Vector3(0.22,0.34,0.22),_pick(["a36d4c","568075","b98b5b"]))
			s.box(root,Vector3(w*0.2,1.37,0),Vector3(1.1,0.09,0.4),"e2d2a8")
			s.box(root,Vector3(w*0.2,1.42,0),Vector3(0.022,0.01,0.38),"9d7a53")
			s.box(root,Vector3(-w*0.23,1.4,0),Vector3(0.8,0.10,0.36),"624632")
			for row: int in 2:
				for bead: int in 7:
					s.box(root,Vector3(-w*0.23-0.30+bead*0.1,1.47,(row-0.5)*0.12),Vector3(0.06,0.06,0.07),"b29462")
		"shelf":
			if data.has("dust_marks"):
				VacantStudy.shelf(s, root, w, d, String(data.get("wood", "462e27")), String(data["dust_marks"]))
				return true
			if data.has("valance"):
				Textiles.new().valance(s,root,w,d,String(data["valance"]))
			# `wood`: the shelves' own wood, the back board darker.
			var wood: String = String(data.get("wood",""))
			s.box(root,Vector3(0,1.4,-d*0.45),Vector3(w,2.8,0.06),_shade(wood,0.12,"674a36"))
			for x: float in [-w*0.5,-w*0.25,0,w*0.25,w*0.5]:
				s.box(root,Vector3(x,1.45,0),Vector3(0.12,2.9,d),_shade(wood,0.0,"775138"))
			for y: float in [0.30,1.12,1.94,2.76]:
				s.box(root,Vector3(0,y,0),Vector3(w,0.1,d),_shade(wood,0.02,"755137"))
				if y>2.5:
					continue
				if data.has("cases"):
					_book_cases(w,d,y,String(data["cases"]))
					continue
				if data.get("boots",false):
					# `boots` (boots.c: 大柜台后面的架子上放满了各式的皮靴): pairs of leather boots, toe out.
					for x: int in floori(w/0.42):
						var pair := Vector3(-w/2+0.26+x*0.42,y+0.05,0)
						var leather: String = _pick(["4a3426","5a3e2a","3a2a20","6a4a32","2e2622"])
						for side: float in [-0.07,0.07]:
							s.box(root,pair+Vector3(side,0.2,-0.04),Vector3(0.11,0.4,0.16),leather)
							s.box(root,pair+Vector3(side,0.05,0.08),Vector3(0.11,0.1,0.18),leather)
							s.box(root,pair+Vector3(side,0.38,-0.04),Vector3(0.12,0.04,0.17),"d7934d" if x%3 else "a85632")
							s.box(root,pair+Vector3(side,0.014,0.025),Vector3(0.118,0.033,0.303),"c58f5e")
					continue
				for x: int in floori(w/0.62):
					var jar := Vector3(-w/2+0.38+x*0.62,y+0.07,0)
					var h: float = rng.randf_range(0.37,0.60)
					# `curios`: a 多宝格 of porcelain, jade and bronze instead of the store's jars.
					var jar_tone: String = _pick(["e8e6dc","4a6a9a","5a8a6a","a8823a","d8c8b0"] if data.get("curios",false) else ["9b6748","b88b5c","5b8178","7b8a72"])
					s.box(root,jar+Vector3(0,h*0.47,0),Vector3(0.34,h*0.62,0.34),jar_tone)
					s.box(root,jar+Vector3(0,h*0.12,0),Vector3(0.25,h*0.24,0.25),jar_tone)
					s.box(root,jar+Vector3(0,h*0.84,0),Vector3(0.23,h*0.20,0.23),jar_tone)
					s.box(root,jar+Vector3(0,h,0),Vector3(0.26,0.08,0.26),"a75b43")
					s.box(root,jar+Vector3(0,h*0.50,0.177),Vector3(0.12,0.18,0.018),"dcc598")
		"bed":
			if data.get("straw_cot",false):
				StrawCot.new().build(s,root,w,d,String(data.get("quilt","72513a")))
				return true
			# Plain guest-room bed inside its authored blocked footprint, head at -x.
			s.box(root,Vector3(0,0.24,0),Vector3(w,0.48,d),"7a573c")
			s.box(root,Vector3(0,0.52,0),Vector3(w-0.16,0.14,d-0.16),"e4d9bf")
			var quilt: String = String(data.get("quilt","6f8f86"))
			s.box(root,Vector3(w*0.12,0.63,0),Vector3(w*0.70,0.10,d-0.10),quilt)
			for z: float in [-d*0.22,d*0.22]:
				s.box(root,Vector3(w*0.12,0.685,z),Vector3(w*0.70,0.012,0.06),"d9c99c")
			s.box(root,Vector3(w*0.47-0.02,0.64,0),Vector3(0.06,0.12,d-0.06),"d9c99c")
			s.box(root,Vector3(-w/2+0.48,0.66,0),Vector3(0.46,0.15,d*0.58),"f0e8d4")
			s.box(root,Vector3(-w/2+0.06,0.82,0),Vector3(0.12,0.96,d),"68472f")
			s.box(root,Vector3(-w/2+0.06,1.33,0),Vector3(0.16,0.08,d+0.08),"8c6644")
			s.box(root,Vector3(w/2-0.06,0.62,0),Vector3(0.12,0.46,d),"68472f")
			for x: float in [-w/2+0.08,w/2-0.08]:
				for z: float in [-d/2+0.08,d/2-0.08]:
					s.box(root,Vector3(x,0.5,z),Vector3(0.16,1.0 if x<0 else 0.86,0.16),"5c3f2b")
			if data.has("stitch"):
				# A doubled cuff with a running lozenge stitch and a rolled blanket at the foot.
				var yarn := String(data["stitch"])
				for i: int in 2:
					s.box(root,Vector3(w*(-0.197+0.052*i),0.71,0),Vector3(0.14,0.057,d-0.16),"e9d9af" if i==0 else yarn)
				for i: int in 7:
					var z := (i-3)*(d-0.28)/7.0
					s.box(root,Vector3(-0.19*w,0.743,z),Vector3(0.102,0.013,0.058),quilt)
					s.box(root,Vector3(-0.19*w,0.742,z),Vector3(0.05,0.013,0.117),quilt)
				var roll := Vector3(w*0.362,0.798,0)
				s.box(root,roll,Vector3(0.32,0.216,d*0.75),quilt)
				s.box(root,roll+Vector3.UP*0.129,Vector3(0.232,0.063,d*0.75),quilt)
				for side: int in [-1,1]:
					s.box(root,roll+Vector3(0,0.018,side*d*0.224),Vector3(0.333,0.30,0.065),yarn)
					s.box(root,roll+Vector3(0,0,side*d*0.38),Vector3(0.19,0.10,0.025),"efe0c3")
				for slat: int in 9:
					var z := (slat-4)*(d-0.34)/9.0
					s.box(root,Vector3(-w/2+0.134,1.09,z),Vector3(0.047,0.368,0.081),"ae7541")
			if data.has("drape"):
				Textiles.new().bed(s,root,w,d,String(data["drape"]))
			elif data.has("canopy"):
				# 帐幔: four posts, a frame on top and gauze hung on the sides, open at the front.
				var gauze: String = String(data["canopy"])
				for x: float in [-w/2+0.08,w/2-0.08]:
					for z: float in [-d/2+0.08,d/2-0.08]:
						s.box(root,Vector3(x,1.25,z),Vector3(0.07,2.5,0.07),"5c3f2b")
				s.box(root,Vector3(0,2.5,0),Vector3(w,0.08,d),"5c3f2b")
				s.box(root,Vector3(0,1.6,-d/2+0.06),Vector3(w-0.2,1.7,0.03),gauze)
				for x: float in [-w/2+0.06,w/2-0.06]:
					s.box(root,Vector3(x,1.6,0),Vector3(0.03,1.7,d-0.2),gauze)
				for x: float in [-w*0.35,w*0.35]:
					s.box(root,Vector3(x,1.8,d/2-0.06),Vector3(w*0.22,1.3,0.03),gauze)
		"embroidery_frame":
			Embroidery.new().desk(s,root,data,w,d)
		"writing_desk":
			# `wood`: the desk's and its stool's own wood.
			var wood: String = String(data.get("wood",""))
			_table(w,d,1.12,wood)
			if data.has("cloth"):
				s.box(root,Vector3(0,1.251,-d*0.15),Vector3(w*0.96,0.025,d*0.65),tone)
			# A tucked stool, open paper, stitched books, inkstone and two brushes.
			_stool(Vector3(0,0,d*0.34),0.64,_shade(wood,0.1,"896b49"),_shade(wood,0.3,"71513a"))
			if data.has("brush_rest"):
				VacantStudy.desk(s, root, w, d, String(data["brush_rest"]), ambience)
				return true
			if data.has("pulse_pillow"):
				_consultation(w, d, 1.264 if data.has("cloth") else 1.245, String(data["pulse_pillow"]))
				return true
			if data.get("lots",false):
				preload("res://presentation/voxel/props/voxel_shrine_props.gd").divination(s,root,w,d)
				return true
			if data.get("register",false):
				_register(w,d)
				return true
			if data.get("storyteller",false):
				_storyteller(w,d)
				return true
			if data.get("memorials",false):
				_memorials(w,d)
				return true
			if data.get("copying",false):
				_copy_roll(w,d,data.get("lamp",false))
				return true
			if data.get("tea_pair",false):
				Tableware.new(s,root,ambience).tea_pair(Vector3(0,1.245,-d*0.15))
				return true
			s.box(root,Vector3(-w*0.15,1.25,-d*0.16),Vector3(w*0.4,0.035,d*0.40),"e4d8af")
			for x: float in [-w*0.34,w*0.04]:
				s.box(root,Vector3(x,1.28,-d*0.16),Vector3(0.06,0.06,d*0.46),"95714b")
			for i: int in 5:
				s.box(root,Vector3(-w*0.27+i*0.13,1.274,-d*0.2),Vector3(0.025,0.012,0.19+0.06*(i%2)),"746a54")
			_book(Vector3(w*0.30,1.24,-d*0.27),"4e6967")
			_book(Vector3(w*0.29,1.35,-d*0.29),"ad8055")
			if data.get("gavel",false):
				# yamen.c: 书案上放着…惊堂木 — the magistrate's gavel block.
				s.box(root,Vector3(w*0.3,1.3,0.1),Vector3(0.26,0.07,0.1),"3a2a22")
			if data.get("incense",false):
				# latebook.c: 上面摆著一座小小的香炉.
				s.box(root,Vector3(-w*0.36,1.32,-d*0.25),Vector3(0.18,0.14,0.18),"7a6a46")
				s.box(root,Vector3(-w*0.36,1.42,-d*0.25),Vector3(0.12,0.05,0.12),"8a7a52")
			if data.has("vase"):
				# moroom.c: 案上一个土定瓶, 中供著数枝菊花.
				_vase(Vector3(-w*0.36,1.25,-d*0.25),String(data["vase"]),data.get("flowers",["e8c84a"]))
			s.box(root,Vector3(w*0.12,1.28,0.12),Vector3(0.29,0.075,0.21),"414745")
			s.box(root,Vector3(w*0.12,1.32,0.12),Vector3(0.18,0.018,0.12),"242f31")
			for x: float in [0.24,0.34]:
				s.tilted_box(root,Vector3(x,1.28,0.36),Vector3(0.035,0.035,0.48),"b99b68",Vector3(0,0.18,0))
		"tea_table":
			_table(w,d,0.62)
			for x: float in [-w*0.32,w*0.32]:
				s.box(root,Vector3(x,0.11,d*0.30),Vector3(0.70,0.20,0.66),tone)
				s.box(root,Vector3(x,0.215,d*0.30),Vector3(0.57,0.025,0.53),"b2a884")
			s.box(root,Vector3(0,0.75,-d*0.12),Vector3(1.22,0.07,0.70),"594934")
			if data.get("books",false):
				# club.c: 矮几上摊有书卷放着一支朱砂笔, 一房歙砚, 另几张上好生宣.
				_book(Vector3(-0.3,0.8,-d*0.12),"4e6967")
				_book(Vector3(-0.1,0.8,-d*0.14),"7a6a5a")
				s.box(root,Vector3(0.3,0.79,-d*0.1),Vector3(0.36,0.025,0.28),"e8dcbc")
				s.box(root,Vector3(0.32,0.82,-d*0.2),Vector3(0.22,0.05,0.16),"2a2a2e")
				s.tilted_box(root,Vector3(0.1,0.82,-d*0.02),Vector3(0.03,0.03,0.34),"b83a2a",Vector3(0,0.4,0))
			else:
				_teapot(Vector3(-0.22,0.80,-d*0.13),"6c9690")
			for x: float in [-0.42,0.28,0.48]:
				s.box(root,Vector3(x,0.85,0.05),Vector3(0.14,0.12,0.14),"e3d5b4")
				s.box(root,Vector3(x,0.914,0.05),Vector3(0.085,0.012,0.085),"756248")
		"travel_chest":
			if data.has("empty_box"):
				VacantStudy.case_open(s, root, w, d, String(data["empty_box"]))
				return true
			_chest(w,d)
			if data.get("packed",true):
				s.box(root,Vector3(-w*0.15,0.94,0),Vector3(w*0.48,0.30,d*0.65),tone)
				s.box(root,Vector3(-w*0.15,1.11,0),Vector3(w*0.32,0.05,d*0.5),tone)
				for x: float in [-w*0.27,-w*0.03]:
					s.box(root,Vector3(x,1.145,0),Vector3(0.045,0.03,d*0.66),"c8b78e")
				s.box(root,Vector3(w*0.27,0.98,0),Vector3(w*0.20,0.38,d*0.56),"b79b6c")
				s.box(root,Vector3(w*0.27,1.18,0),Vector3(0.07,0.04,d*0.56),"66543c")
		"ice_chest":
			# 第四章: the 冰匣 of the second 密室 — a knee-high chest cut from dark ice, frost on
			# its lid (`ice`, `frost`, `rim` colours), the one line cut into its face.
			var ice: String = String(data.get("ice","9ab8c4"))
			var frost: String = String(data.get("frost","e8f2f6"))
			var rim: String = String(data.get("rim","6e8ea0"))
			s.box(root,Vector3(0,0.30,0),Vector3(w,0.52,d),ice)
			s.box(root,Vector3(0,0.58,0),Vector3(w+0.04,0.08,d+0.04),rim)
			s.box(root,Vector3(0,0.635,0),Vector3(w*0.92,0.03,d*0.88),frost)
			for x: float in [-w*0.3,w*0.3]:
				s.box(root,Vector3(x,0.655,-d*0.1),Vector3(w*0.18,0.012,d*0.3),frost)
			s.box(root,Vector3(0,0.42,d/2+0.012),Vector3(w*0.6,0.05,0.025),rim)
			s.box(root,Vector3(0,0.12,0),Vector3(w*0.9,0.1,d*0.9),"5a7482")
		"linen_cabinet":
			_chest(w,d)
			for i: int in 3:
				s.box(root,Vector3(-w*0.18,0.86+i*0.13,0),Vector3(w*0.48,0.12,d*0.72),["d9cda8",tone,"d9cda8"][i])
				s.box(root,Vector3(-w*0.18,0.89+i*0.13,d*0.36+0.006),Vector3(w*0.39,0.025,0.014),"b4a380")
			_teapot(Vector3(w*0.29,0.84,0),"a0835b")
		"washstand":
			for x: float in [-w*0.37,w*0.37]:
				for z: float in [-d*0.36,d*0.36]:
					s.box(root,Vector3(x,0.50,z),Vector3(0.12,1.0,0.12),"795c40")
			s.box(root,Vector3(0,0.30,0),Vector3(w*0.86,0.09,d*0.83),"9a7951")
			s.box(root,Vector3(0,1.01,0),Vector3(w,0.12,d),"a38156")
			s.box(root,Vector3(0,1.13,0),Vector3(w*0.65,0.16,d*0.60),"57787b")
			s.box(root,Vector3(0,1.215,0),Vector3(w*0.53,0.018,d*0.48),"a3b6a5")
			for x: float in [-w*0.37,w*0.37]:
				s.box(root,Vector3(x,1.62,-d*0.39),Vector3(0.09,1.18,0.09),"715438")
			s.box(root,Vector3(0,2.16,-d*0.39),Vector3(w*0.86,0.09,0.10),"99774d")
			s.box(root,Vector3(w*0.12,1.83,-d*0.34),Vector3(w*0.43,0.59,0.045),"ded6b9")
			s.box(root,Vector3(w*0.12,1.58,-d*0.31),Vector3(w*0.43,0.055,0.018),tone)
			s.box(root,Vector3(-w*0.18,0.48,0),Vector3(w*0.42,0.25,d*0.44),tone)
		"clothes_rack":
			for x: float in [-w*0.38,w*0.38]:
				s.box(root,Vector3(x,1.18,0),Vector3(0.11,2.36,0.12),"73543c")
				s.box(root,Vector3(x,0.075,0),Vector3(0.25,0.15,d),"886646")
			s.box(root,Vector3(0,2.30,0),Vector3(w,0.13,0.14),"a07b51")
			s.box(root,Vector3(0,1.46,0.03),Vector3(w*0.37,1.13,0.15),tone)
			s.box(root,Vector3(0,1.91,0.03),Vector3(w*0.70,0.36,0.15),tone)
			s.box(root,Vector3(-w*0.06,1.68,0.12),Vector3(0.065,0.72,0.035),"c8b89a")
			s.box(root,Vector3(0,1.36,0.12),Vector3(w*0.38,0.09,0.04),"545e57")
			s.box(root,Vector3(0,2.10,0),Vector3(0.08,0.28,0.08),"b49b6c")
		"folding_screen":
			# `panels` leaves of `panel` silk in a `wood` frame, `height` tall, a spray painted on
			# each in `cloth`.
			var leaves: int = int(data.get("panels",3))
			var tall: float = float(data.get("height",2.0))
			var frame: String = String(data.get("wood","71563e"))
			for i: int in leaves:
				var panel := Node3D.new()
				panel.position.x = (i-(leaves-1)/2.0)*w*0.96/leaves
				panel.rotation.y = 0.14 if i%2==0 else -0.14
				root.add_child(panel)
				if s.merged.has(root):
					s.merge(panel,s.merged[root])
				var pw: float = w*0.99/leaves
				s.box(panel,Vector3(0,0.23+tall/2,0),Vector3(pw,tall,0.10),frame)
				s.box(panel,Vector3(0,0.28+tall/2,0.07),Vector3(pw-0.13,tall*0.88,0.055),String(data.get("panel","c9c3a2")))
				for side: float in [-1,1]:
					s.box(panel,Vector3(side*pw*0.4,0.16,0),Vector3(0.09,0.32,0.19),frame)
				for shoot: int in 2:
					var stem: float = (shoot-0.5)*pw*0.35
					s.box(panel,Vector3(stem,0.18+tall/2,0.105),Vector3(0.035,tall*0.6,0.02),tone)
					for leaf: int in 3:
						s.tilted_box(panel,Vector3(stem+0.08,tall*0.4+leaf*tall*0.17,0.115),Vector3(pw*0.28,0.055,0.02),tone,Vector3(0,0,-0.45))
		"wall_scroll":
			if data.has("terrain"):
				_terrain_chart(w,String(data["terrain"]),String(data.get("marker","")))
				return true
			if data.get("aureole",false):
				_gilt_portrait(w,data)
				return true
			if data.get("rope",false):
				# center.c: 整幅字画是用一条很粗的绳子挂起来的 — a thick cord from the roller's ends up
				# to an iron hook under the beam.
				var half: float = w*0.45
				var rise: float = 0.12
				s.box(root,Vector3(0,3.03+rise,0.05),Vector3(0.1,0.1,0.1),"3a3633")
				for side: float in [-1.0,1.0]:
					s.tilted_box(root,Vector3(side*half/2,3.03+rise/2,0.07),Vector3(sqrt(half*half+rise*rise),0.07,0.07),"a88a5a",Vector3(0,0,-side*atan2(rise,half)))
			s.box(root,Vector3(0,2.15,0.02),Vector3(w,1.7,0.04),"b29c75")
			s.box(root,Vector3(0,2.17,0.05),Vector3(w*0.76,1.46,0.025),"ddd3af")
			for y: float in [1.27,3.03]:
				s.box(root,Vector3(0,y,0.04),Vector3(w+0.16,0.07,0.09),"71563c")
			if data.get("evening_peaks", false):
				_evening_peaks(w)
				return true
			if data.has("ink"):
				_ink_wash(w,data)
				return true
			if data.get("portrait",false):
				# `robe`, `hat` and a `beard` (an old master's long white one) from the data.
				s.box(root,Vector3(0,1.93,0.073),Vector3(w*0.40,0.70,0.015),String(data.get("robe","9b607a")))
				s.box(root,Vector3(0,2.47,0.073),Vector3(w*0.24,0.33,0.015),"d4ad83")
				s.box(root,Vector3(0,2.66,0.074),Vector3(w*0.32,0.16,0.015),String(data.get("hat","393c3b")))
				s.box(root,Vector3(0,2.18,0.084),Vector3(w*0.12,0.27,0.015),"d4c18e")
				if data.has("beard"):
					s.box(root,Vector3(0,2.24,0.086),Vector3(w*0.12,0.34,0.015),String(data["beard"]))
			elif data.get("steps",false):
				# 舞步图 (latemoon8.c: 玄天玉女翩然起舞的美妙步法; uproom2.c: 各种基本步法): a dancer
				# with flying sleeves, the footprints of the steps winding round her in ink.
				var robe: String = String(data.get("robe","d87a9a"))
				s.box(root,Vector3(0,2.45,0.073),Vector3(w*0.1,0.14,0.012),"d4ad83")
				s.box(root,Vector3(0,2.12,0.073),Vector3(w*0.14,0.5,0.012),robe)
				s.box(root,Vector3(w*0.04,1.8,0.073),Vector3(w*0.22,0.2,0.012),robe)
				for side: float in [-1.0,1.0]:
					s.tilted_box(root,Vector3(side*w*0.16,2.3,0.076),Vector3(w*0.24,0.05,0.01),"e8d8e0",Vector3(0,0,side*0.5))
				for step: int in 8:
					var a: float = step*0.8+0.4
					s.box(root,Vector3(cos(a)*w*0.3,1.95+sin(a)*0.5,0.08),Vector3(0.05,0.08,0.01),"2a2420")
			elif data.get("birds",false):
				# 翎毛丹青 (latemoon1.c: 各式鸟兽虫鱼): a flowering branch across the paper, a bird on it.
				s.tilted_box(root,Vector3(0,2.0,0.073),Vector3(w*0.62,0.035,0.012),"5a4a3a",Vector3(0,0,0.5))
				for bloom: int in 4:
					s.box(root,Vector3((bloom-1.5)*w*0.14,1.86+bloom*0.09,0.078),Vector3(0.07,0.07,0.012),String(data.get("bloom","d8607a")))
				s.box(root,Vector3(w*0.08,2.2,0.08),Vector3(w*0.18,0.1,0.012),String(data.get("bird","3a6a8a")))
				s.box(root,Vector3(w*0.17,2.25,0.08),Vector3(w*0.07,0.07,0.012),String(data.get("bird","3a6a8a")))
				s.box(root,Vector3(-w*0.03,2.17,0.08),Vector3(w*0.1,0.04,0.012),"e8c84a")
			elif data.get("chart",false):
				# 经脉穴道图: a figure in outline, the meridians in red and the points dotted along them.
				s.box(root,Vector3(0,2.5,0.073),Vector3(w*0.16,0.2,0.012),"8a7a64")
				s.box(root,Vector3(0,2.08,0.073),Vector3(w*0.26,0.6,0.012),"8a7a64")
				for side: float in [-1.0,1.0]:
					s.box(root,Vector3(side*w*0.2,2.1,0.073),Vector3(w*0.06,0.5,0.012),"8a7a64")
					s.box(root,Vector3(side*w*0.07,1.6,0.073),Vector3(w*0.08,0.42,0.012),"8a7a64")
					s.box(root,Vector3(side*w*0.06,1.85,0.08),Vector3(0.02,1.1,0.01),"b8342a")
				s.box(root,Vector3(0,2.1,0.08),Vector3(0.02,0.9,0.01),"2f4a8a")
				for point: int in 9:
					s.box(root,Vector3(((point%3)-1)*w*0.06,1.5+point*0.12,0.085),Vector3(0.03,0.03,0.01),"1e1a18")
			elif data.get("calligraphy",false):
				for col: int in 3:
					for row: int in 4:
						var at := Vector3((col-1)*w*0.23,2.65-row*0.28,0.075)
						s.box(root,at,Vector3(w*0.12,0.035,0.015),"515a50")
						s.box(root,at+Vector3(w*0.03,-0.05,0),Vector3(0.025,0.18,0.015),"515a50")
			else:
				for i: int in 7:
					var h: float = [0.25,0.48,0.66,0.52,0.34,0.43,0.27][i]
					s.box(root,Vector3(-w*0.30+i*w*0.10,1.54+h/2,0.071),Vector3(w*0.11,h,0.012),"7f9385")
				s.box(root,Vector3(w*0.15,2.57,0.076),Vector3(0.20,0.20,0.015),"b88b65")
		"slippers":
			for x: float in [-0.17,0.17]:
				s.box(root,Vector3(x,0.045,0),Vector3(0.22,0.07,0.43),"5c4a3a")
				s.box(root,Vector3(x,0.095,-0.10),Vector3(0.22,0.07,0.23),tone)
		"square_table": _square_table(w,d,data)
		"chess_table": _chess_table(w,d,data)
		"zither_table": _zither_table(w,d,data)
		"dressing_table": _dressing_table(w,d,tone)
		"tea_stove": _tea_stove(w,d,data.get("kettle",[]))
		"tea_baskets": _tea_baskets(w,d,data)
		"couch": _couch(w,d,tone,data)
		"flower_stand": _flower_stand(w,data)
		"ceremony_table": _ceremony_table(w,d,data)
		"wardrobe": _wardrobe(w,d,data)
		"bench_seat": _bench_seat(w,d,data)
		"clutter": _clutter(w,d,data)
		"stool":
			if data.has("reading"):
				_reading_stone(minf(w,d),String(data["reading"]))
				return true
			_stool(Vector3.ZERO,minf(w,d)*0.85,_wood(data,"wood",tone))
			if data.has("diner"):
				Dining.sit(root, ambience, data["diner"])
		"long_bed": _long_bed(w,d,data)
		"kang": _kang(w,d,data)
		"grand_chair": _grand_chair(w,d,data)
		"saw_horse":
			var saddles: Array = data.get("saddles",[])
			if saddles.is_empty():
				_saw_horse(w,d)
			else:
				_saddle_board(w,d,saddles,String(data.get("leather","743920")))
		"hearth": _hearth(w,d,data)
		"stone_bed": _stone_bed(w,d,data)
		"stone_seat": _stone_seat(w,d,data)
		"round_table": _round_table(w,d,data)
		"table_row": _table_row(w,d,data)
		"chair_row": _chair_row(w,d,data)
		"side_table": _side_table(w,d,data)
		"spinning_wheel": _spinning_wheel(w, d, String(data.get("yarn", "efe6d0")))
		_:
			return false
	return true

## The pulse pillow rests at the patient's edge. Behind it lie the balance,
## its little brass pan and weight, wrapped medicine and a signed prescription.
func _consultation(w: float, d: float, top: float, pillow: String) -> void:
	var tray := Node3D.new()
	tray.position = Vector3(0, top, -0.15 * d)
	tray.scale = Vector3.ONE * minf(w / 2.96, d / 1.48)
	root.add_child(tray)
	if s.merged.has(root):
		s.merge(tray, s.merged[root])
	var pad := Vector3(0, 0.072, 0.196)
	s.box(tray, pad, Vector3(0.82, 0.144, 0.394), pillow)
	s.box(tray, pad + Vector3.UP * 0.089, Vector3(0.77, 0.051, 0.293), pillow)
	for side: int in [-1, 1]:
		s.box(tray, pad + Vector3.RIGHT * 0.352 * side, Vector3(0.032, 0.158, 0.403), "e6b262")
		s.box(tray, pad + Vector3(0.352 * side, 0.096, 0), Vector3(0.032, 0.054, 0.306), "f4d283")
	# The beam lies flat. Brass graduations on one arm, the pan on the other.
	s.box(tray, Vector3(0, 0.036, -0.313), Vector3(1.087, 0.072, 0.061), "53321e")
	for i: int in 7:
		s.box(tray, Vector3(0.471 - i * 0.076, 0.076, -0.313), Vector3(0.017, 0.014, 0.055), "f9d68e")
	s.box(tray, Vector3(0.224, 0.053, -0.152), Vector3(0.115, 0.106, 0.121), "ba8135")
	s.box(tray, Vector3(-0.427, 0.073, -0.248), Vector3(0.277, 0.052, 0.272), "ebaf58")
	s.box(tray, Vector3(-0.427, 0.106, -0.248), Vector3(0.195, 0.021, 0.188), "a76b27")
	for i: int in 3:
		var bundle := Vector3(-1.146 + i * 0.184, 0.086, -0.213 + i * 0.227)
		s.box(tray, bundle, Vector3(0.397, 0.172, 0.219), ["d2a059", "b97e36", "e7bb72"][i])
		s.box(tray, bundle + Vector3.UP * 0.094, Vector3(0.31, 0.039, 0.155), "f4cc88")
		s.box(tray, bundle, Vector3(0.031, 0.24, 0.225), "853727")
	var sheet := Vector3(0.877, 0.014, -0.024)
	s.box(tray, sheet, Vector3(0.594, 0.028, 0.756), "f3dbad")
	for i: int in 5:
		var length := 0.427 - (i % 3) * 0.074
		s.box(tray, sheet + Vector3(0.194 - i * 0.093, 0.022, length * 0.5 - 0.29), Vector3(0.027, 0.016, length), "654333")
	s.box(tray, sheet + Vector3(-0.138, 0.023, 0.235), Vector3(0.097, 0.02, 0.104), "b44228")
	s.tilted_box(tray, Vector3(1.263, 0.039, -0.013), Vector3(0.049, 0.068, 0.694), "754d2d", Vector3(0, 0.19, 0))

## A half-copied text on a silk-backed roll, with ink and a vermilion seal.
func _copy_roll(w: float, d: float, lamp: bool) -> void:
	var p := Vector3(0,1.26,-d*0.15)
	s.box(root,p,Vector3(w*0.5,0.03,d*0.53),"ba8541")
	s.box(root,p+Vector3(0,0.026,0),Vector3(w*0.46,0.023,d*0.46),"f3dba5")
	for side: int in [-1,1]:
		var at := p+Vector3(side*w*0.25,0.06,0)
		s.box(root,at,Vector3(0.083,0.083,d*0.63),"40201a")
		s.box(root,at,Vector3(0.15,0.15,d*0.52),"e3c08b")
	for i: int in 6:
		for j: int in (2 if i==5 else 5):
			s.box(root,p+Vector3(w*(0.17-i*0.048),0.045,d*(j-2)*0.075),Vector3(0.044+0.022*((i+j)%2),0.014,0.071),"503826")
	s.box(root,p+Vector3(-w*0.17,0.045,d*0.12),Vector3(0.129,0.014,0.129),"c01d0f")
	for i: int in 3:
		_book(p+Vector3(-w*0.383,0.036+0.102*i,-0.06+i*0.045 - (0.22 if lamp else 0.0)),"215059" if i%2 else "2e3858")
	if lamp:
		_oil_lamp(Vector3(-w*0.36,1.245,d*0.035))
	var cup := p+Vector3(w*0.36,0,-d*0.143)
	s.box(root,cup+Vector3(0,0.12,0),Vector3(0.22,0.26,0.22),"846032")
	for i: int in 3:
		var at := cup+Vector3((i-1)*0.073,0.38-i*0.043,0)
		s.tilted_box(root,at,Vector3(0.044,0.47,0.044),"d29857",Vector3(0,0,(1-i)*0.17))
		s.box(root,at+Vector3((i-1)*0.04,0.24,0),Vector3(0.049,0.089,0.049),"231e1c")
	s.box(root,p+Vector3(w*0.36,0.02,0.184),Vector3(0.36,0.068,0.24),"485250")
	s.box(root,p+Vector3(w*0.36,0.06,0.184),Vector3(0.24,0.017,0.17),"181c21")


## Brocade hanging: the halo, cap and beard are bands of colour in the paper.
func _gilt_portrait(w: float, data: Dictionary) -> void:
	var robe := String(data.get("robe","354a73"))
	var hat := String(data.get("hat","201e1f"))
	var beard := String(data.get("beard","f1e3c8"))
	s.box(root,Vector3(0,2.43,0.03),Vector3(w,2.74,0.06),"296063")
	s.box(root,Vector3(0,2.5,0.08),Vector3(w*0.84,2.25,0.046),"f2d399")
	for y: float in [1.06,3.8]:
		s.box(root,Vector3(0,y,0.05),Vector3(w+0.09,0.091,0.11),"532216")
		for side: int in [-1,1]:
			s.box(root,Vector3(side*(w*0.5+0.06),y,0.05),Vector3(0.12,0.13,0.13),"c79c49")
	var width: Array[int] = [3,6,8,9,9,9,8,6,3]
	for i: int in width.size():
		s.box(root,Vector3(0,2.47+i*0.126,0.118),Vector3(w*width[i]*0.062,0.126,0.033),"d89430")
	s.box(root,Vector3(0,2.91,0.151),Vector3(w*0.25,0.55,0.047),"ba6637")
	s.box(root,Vector3(0,3.15,0.18),Vector3(w*0.32,0.14,0.041),hat)
	s.box(root,Vector3(0,3.32,0.18),Vector3(w*0.18,0.21,0.041),hat)
	s.box(root,Vector3(0,3.24,0.211),Vector3(0.081,0.11,0.025),"edc264")
	for i: int in 5:
		s.box(root,Vector3(0,2.537-i*0.227,0.161),Vector3(w*(0.34+minf(i,3)*0.107),0.227,0.039),robe)
	for side: int in [-1,1]:
		s.box(root,Vector3(side*w*0.068,2.93,0.189),Vector3(w*0.077,0.06,0.033),hat)
		s.box(root,Vector3(side*w*0.10,2.58,0.204),Vector3(w*0.061,0.41,0.035),beard)
		s.box(root,Vector3(side*w*0.173,2.13,0.203),Vector3(w*0.048,0.52,0.032),"d69844")
	for i: int in 3:
		s.box(root,Vector3(0,2.63-i*0.257,0.225),Vector3(w*(0.18-i*0.057),0.257,0.036),beard)
	s.box(root,Vector3(-w*0.333,1.54,0.128),Vector3(0.135,0.14,0.04),"c02e13")


## 纺车 (farmhouse1.c: 屋角落里的纺车): a low bench, the big spoked wheel upright at one end, the
## spindle and a hank of thread at the other, a bobbin basket beside it.
func _spinning_wheel(w: float, d: float, yarn: String) -> void:
	# Treadle, forked axle and a double rim. The drive loop kisses both rims.
	var hub := Vector3(-w * 0.125, 1.002, 0)
	var radius := minf(0.605, w * 0.37)
	s.box(root,Vector3(0,0.29,0),Vector3(w * 0.91,0.12,0.437),"896039")
	for x: float in [-w * 0.35, w * 0.35]:
		for z: float in [-0.164,0.164]:
			s.box(root,Vector3(x,0.126,z),Vector3(0.092,0.254,0.093),"5d3821")
	s.tilted_box(root,Vector3(0,0.12,0.325),Vector3(w * 0.69,0.063,0.17),"aa7041",Vector3(0,0,0.064))
	for i: int in 12:
		var a := i * TAU / 12
		var ray := Vector3(cos(a), sin(a), 0)
		s.tilted_box(root, hub + ray * radius * 0.5, Vector3(radius,0.038,0.04),"c6874a",Vector3(0,0,a))
		for h: float in [-0.055,0.055]:
			var rim := hub + ray * radius + Vector3.BACK * h
			s.tilted_box(root, rim, Vector3(0.065,radius * 0.55,0.045),"774028",Vector3(0,0,a))
			s.box(root, rim, Vector3(0.055,0.055,0.084),"cd9c5c")
	for z: float in [-0.14,0.14]:
		s.box(root,Vector3(hub.x,0.69,z),Vector3(0.079,0.76,0.077),"744323")
	s.box(root,hub,Vector3(0.117,0.127,0.474),"583021")
	s.box(root,hub + Vector3.BACK * 0.244,Vector3(0.077,0.081,0.046),"d69749")
	var spindle := Vector3(w * 0.346,0.57,0.013)
	s.box(root, spindle - Vector3.UP * 0.114, Vector3(0.086,0.27,0.075),"643b21")
	s.box(root, spindle, Vector3(0.064,0.065,0.356),"b88048")
	s.box(root, spindle + Vector3.BACK * 0.111, Vector3(0.141,0.136,0.161), yarn)
	for k: int in [-1,1]:
		var a := hub + Vector3(0.095,radius * k,0)
		var b := spindle + Vector3(0,0.055 * k,0.051)
		s.tilted_box(root,(a+b)*0.5,Vector3(a.distance_to(b),0.018,0.018),yarn,Vector3(0,0,atan2(b.y-a.y,b.x-a.x)))
	var basket := Vector3(w * 0.269, 0.098, d * 0.315)
	s.box(root, basket, Vector3(0.43,0.19,0.34),"ba8449")
	s.box(root, basket + Vector3.UP * 0.092, Vector3(0.48,0.045,0.38),"88542a")
	for i: int in 4:
		s.box(root,basket + Vector3(i%2*0.19-0.096,0.14+i*0.011,(i>>1)*0.139-0.068),Vector3(0.179,0.143,0.135),[yarn,"c34f31","407787",yarn][i])

## A short, patched awning over the back of a recorder's desk. Both
## uprights belong to the same footprint as the table.
func _desk_awning(w: float, d: float, cloth: Array) -> void:
	var back := -d * 0.42
	for side: int in [-1,1]:
		var x := side * (w * 0.5 - 0.09)
		s.box(root,Vector3(x,1.42,back),Vector3(0.12,2.84,0.12),"612f21")
		s.box(root,Vector3(x,2.81,back),Vector3(0.155,0.15,0.16),"c5a057")
		s.tilted_box(root,Vector3(x,2.29,back+0.4),Vector3(0.072,1.08,0.082),"72422a",Vector3(0.83,0,0))
		s.box(root,Vector3(x,2.68,0),Vector3(0.081,0.08,d+0.61),"9a6b3d")
	var width := w + 0.56
	for stripe: int in 9:
		var x := (stripe-4)*width/9.0
		var colour := String(cloth[stripe%cloth.size()])
		for row: int in 5:
			var z := (row-2) * (d+0.6)/5.0
			var sag := (4-absf(stripe-4))*0.027
			s.box(root,Vector3(x,2.92-0.046*row-sag,z),Vector3(width/9.0,0.073,(d+0.6)/5.0),colour)
		var drop := 0.19 if stripe%2 else 0.28
		s.box(root,Vector3(x,2.77-drop*0.5,d*0.5+0.26),Vector3(width/9.0,drop,0.052),colour)
		s.box(root,Vector3(x,2.77-drop,d*0.5+0.28),Vector3(width/9.0,0.051,0.058),"eeb651")
	# A brass-bound cash box at one end, beside the ledger.
	var box := Vector3(-w*0.34,1.14,-0.08)
	s.box(root,box,Vector3(0.57,0.28,0.42),"64281c")
	for side: int in [-1,1]:
		s.box(root,box+Vector3.RIGHT*side*0.17,Vector3(0.046,0.298,0.434),"ca883c")
	s.box(root,box+Vector3.BACK*0.22,Vector3(0.096,0.106,0.031),"fac262")


## The colours of a lacquered or plain piece: `top`, `legs`, `trim` (defaults plain wood).
func _wood(look: Dictionary, key: String, fallback: String) -> String:
	return String(look.get(key,fallback))

func _pick(colors: Array) -> String:
	return String(colors[rng.randi_range(0,colors.size()-1)])

## `wood`: one colour for the whole piece (its planks that, the rest shaded from it); plain wood otherwise.
func _table(w: float, d: float, h: float, wood: String = "") -> void:
	s.box(root,Vector3(0,h,-d*0.15),Vector3(w,0.16,d*0.65),_shade(wood,0.15,"8d6744"))
	var planks: Array = ["a88255","b08a5d","a17b51"] if wood.is_empty() else [wood,_shade(wood,-0.04,""),_shade(wood,0.03,"")]
	for plank: int in 3:
		s.box(root,Vector3(0,h+0.10,-d*0.37+plank*d*0.22),Vector3(w-0.04,0.05,d*0.21),planks[plank])
	for x: float in [-w*0.4,w*0.4]:
		for z: float in [-d*0.38,d*0.08]:
			s.box(root,Vector3(x,h/2,z),Vector3(0.12,h,0.12),_shade(wood,0.3,"71513a"))

## A wine merchant's bar. Fit whole panels between the end posts and hang
## a brass pull on each pair of cupboard doors.
func _serving_bar(w: float, d: float) -> void:
	var aged := s.room_wash != null
	var inset := ["7b4c36", "865839"] if aged else ["974528", "a3542e"]
	s.box(root,Vector3(0,0.59,0),Vector3(w,1.18,d),"49352c" if aged else "55281c")
	s.box(root,Vector3(0,1.216,0),Vector3(w+0.046,0.105,d+0.063),"694730" if aged else "7d3923")
	s.box(root,Vector3(0,1.282,0),Vector3(w+0.12,0.086,d+0.12),"936845" if aged else "ad6134")
	for side: float in [-1.0,1.0]:
		s.box(root,Vector3(0,1.198,d*0.5*side+side*0.038),Vector3(w,0.034,0.026),"ba8a53" if aged else "d7924d")
		s.box(root,Vector3(side*(w*0.5-0.07),0.586,0),Vector3(0.132,1.172,d+0.074),"674231" if aged else "78402b")
	var count := maxi(1,roundi(w/1.58))
	var step := (w-0.28)/count
	for i: int in count:
		var x := (i-(count-1)*0.5)*step
		for side: float in [-1.0,1.0]:
			var mid := x+side*step*0.25
			s.box(root,Vector3(mid,0.658,d*0.5),Vector3(step*0.47,0.91,0.074),"745139" if aged else "884327")
			s.box(root,Vector3(mid,0.658,d*0.5+0.039),Vector3(step*0.37,0.76,0.028),"523729" if aged else "64311e")
			s.box(root,Vector3(mid,0.658,d*0.5+0.056),Vector3(step*0.33,0.68,0.028),inset[1 if i % 3 else 0])
			s.box(root,Vector3(x+side*step*0.094,0.767,d*0.5+0.08),Vector3(0.098,0.119,0.034),"d69441")
			s.box(root,Vector3(x+side*step*0.094,0.717,d*0.5+0.103),Vector3(0.046,0.104,0.039),"fad28a")
	Tableware.new(s,root,ambience).counter(1.325,w,d)

func _stool(at: Vector3, w: float, tone: String, legs: String = "71513a") -> void:
	s.box(root,at+Vector3(0,0.48,0),Vector3(w,0.13,w),tone)
	for x: float in [-w*0.34,w*0.34]:
		for z: float in [-w*0.34,w*0.34]:
			s.box(root,at+Vector3(x,0.22,z),Vector3(0.10,0.44,0.10),legs)

## A piece's `wood` darkened by `by` (lightened where negative), or `plain` where it has none.
static func _shade(wood: String, by: float, plain: String) -> String:
	if wood.is_empty():
		return plain
	var tone := Color(wood)
	return (tone.darkened(by) if by >= 0.0 else tone.lightened(-by)).to_html(false)

func _book(at: Vector3, tone: String) -> void:
	s.box(root,at,Vector3(0.52,0.10,0.37),tone)
	s.box(root,at+Vector3(0.015,0,0.012),Vector3(0.49,0.055,0.36),"d8ccaa")
	s.box(root,at+Vector3(-0.20,0.056,0),Vector3(0.055,0.015,0.35),tone)

func _teapot(at: Vector3, tone: String) -> void:
	s.box(root,at+Vector3(0,0.15,0),Vector3(0.30,0.26,0.30),tone)
	s.box(root,at+Vector3(0,0.30,0),Vector3(0.23,0.045,0.23),tone)
	s.box(root,at+Vector3(0,0.35,0),Vector3(0.07,0.06,0.07),"b2ba9c")
	s.tilted_box(root,at+Vector3(0.20,0.18,0),Vector3(0.22,0.10,0.10),tone,Vector3(0,0,0.35))
	s.box(root,at+Vector3(-0.20,0.18,0),Vector3(0.10,0.20,0.065),tone)

func _chest(w: float, d: float) -> void:
	s.box(root,Vector3(0,0.41,0),Vector3(w,0.70,d),"886447")
	s.box(root,Vector3(0,0.78,0),Vector3(w+0.035,0.10,d+0.035),"a78055")
	for x: float in [-w*0.32,w*0.32]:
		s.box(root,Vector3(x,0.42,d/2+0.015),Vector3(0.07,0.68,0.035),"574b37")
		s.box(root,Vector3(x,0.837,0),Vector3(0.07,0.02,d),"6f6044")
	s.box(root,Vector3(0,0.61,d/2+0.03),Vector3(0.17,0.24,0.06),"c2a666")

## 八仙桌: a square table for eight, its apron and corner brackets; black lacquer inlaid with
## gold where a grand house has it (`top`, `legs`, `trim`), a tea set or wine on it (`set`).
func _square_table(w: float, d: float, look: Dictionary) -> void:
	var span := Vector2(w, d)
	var service := look.has("tea_service")
	if service or look.has("banquet"):
		# Keep the stools in the same footprint but leave room to sit.
		w *= 0.48
		d *= 0.48
	var top: String = _wood(look,"top","8d6744")
	var legs: String = _wood(look,"legs","6e4d37")
	var trim: String = _wood(look,"trim","a88255")
	s.box(root,Vector3(0,0.86,0),Vector3(w,0.1,d),top)
	s.box(root,Vector3(0,0.92,0),Vector3(w-0.06,0.025,d-0.06),trim)
	s.box(root,Vector3(0,0.93,0),Vector3(w-0.16,0.026,d-0.16),top)
	if look.has("cloth"):
		# latemoon3.c: 一块大红镶金桌巾 — a cloth over the top, hanging down the front, gold-edged.
		var cloth: String = String(look["cloth"])
		s.box(root,Vector3(0,0.955,0),Vector3(w-0.02,0.02,d-0.02),cloth)
		s.box(root,Vector3(0,0.78,d/2+0.01),Vector3(w*0.7,0.36,0.02),cloth)
		s.box(root,Vector3(0,0.61,d/2+0.015),Vector3(w*0.7,0.04,0.02),String(look.get("border","c9a24a")))
	for x: float in [-w/2+0.08,w/2-0.08]:
		for z: float in [-d/2+0.08,d/2-0.08]:
			s.box(root,Vector3(x,0.42,z),Vector3(0.11,0.84,0.11),legs)
	for side: float in [-1.0,1.0]:
		s.box(root,Vector3(0,0.74,side*(d/2-0.05)),Vector3(w-0.2,0.12,0.04),legs)
		s.box(root,Vector3(side*(w/2-0.05),0.74,0),Vector3(0.04,0.12,d-0.2),legs)
		s.box(root,Vector3(0,0.75,side*(d/2-0.03)),Vector3(w*0.3,0.05,0.02),trim)
	if service or look.has("banquet"):
		for stool: Array in look.get("stools", []):
			var x := float(stool[0]) * span.x
			var z := float(stool[1]) * span.y
			_stool(Vector3(x, 0, z), 0.49, _wood(look,"stool","69331f"))
			if look.has("banquet") and look.has("diner") and stool == look["stools"][0]:
				Dining.sit(root, ambience, look["diner"], Vector3(x, 0, z), String(look["banquet"]))
		if look.has("banquet"):
			_banquet(minf(w, d), 0.965 if look.has("cloth") else 0.943, String(look["banquet"]))
			return
		_teapot(Vector3(-0.17,0.992,-0.276),String(look.get("teapot","6c9690")))
		TeaHouse.new(s,root,ambience).serve(look,span)
		return
	# `stools`: [[x, z], ...] as fractions of the table's size (outside it: inside its box).
	for stool: Array in look.get("stools",[]):
		_stool(Vector3(float(stool[0])*w,0,float(stool[1])*d),0.45,_wood(look,"stool","896b49"))
	if look.has("meal"):
		Dining.meal(s, root, ambience, span, look)
		return
	match String(look.get("set","tea")):
		"offerings":
			for i: int in 3:
				var tray := Vector3((i-1)*w*0.287,0.975,0.052)
				s.box(root,tray,Vector3(0.683,0.065,0.635),"301e1a")
				s.box(root,tray+Vector3.UP*0.041,Vector3(0.616,0.03,0.572),"ac6230")
				for k: int in 5:
					var fruit := Vector3(0,0.306,0) if k == 4 else Vector3((k%2-0.5)*0.242,0.141,((k>>1)-0.5)*0.238)
					s.box(root,tray+fruit,Vector3(0.207,0.183,0.201),["de8228","f5e3b2","b7432b"][i])
					if i != 1:
						s.box(root,tray+fruit+Vector3.UP*0.101,Vector3(0.085,0.025,0.057),"648c39")
		"lamp":
			_oil_lamp(Vector3(w*0.22,0.94,-d*0.2))
			Tableware.new(s,root,ambience).tea_pair(Vector3(-w*0.12,0.94,0))
		"tea":
			_teapot(Vector3(-0.15,0.94,0.0),String(look.get("teapot","6c9690")))
			for c: int in 4:
				var a: float = c*TAU/4.0+0.5
				s.box(root,Vector3(cos(a)*w*0.3,0.99,sin(a)*d*0.3),Vector3(0.1,0.1,0.1),"e3d5b4")
		"wine":
			s.box(root,Vector3(0,1.08,0),Vector3(0.2,0.3,0.2),"6b4a35")
			s.box(root,Vector3(0,1.26,0),Vector3(0.1,0.06,0.1),"b23a2b")
			for c: int in 3:
				s.box(root,Vector3(-0.3+c*0.3,0.97,0.25),Vector3(0.08,0.07,0.08),"d9cfb4")
			s.box(root,Vector3(0.25,0.95,-0.25),Vector3(0.36,0.03,0.36),"d8d2c2")
			s.box(root,Vector3(0.25,0.98,-0.25),Vector3(0.24,0.04,0.24),String(look.get("dish","b8743a")))
		"incense":
			s.box(root,Vector3(0,1.0,-0.1),Vector3(0.3,0.12,0.24),"7a6a4a")
			s.box(root,Vector3(0,1.15,-0.1),Vector3(0.02,0.2,0.02),"c9a35e")

## 棋桌: a low table with a Go board ruled on it, bowls of black and white stones, a game
## half played.
func _chess_table(w: float, d: float, look: Dictionary) -> void:
	_table(w,d,float(look.get("height",0.72)))
	var y: float = float(look.get("height",0.72))+0.13
	if look.get("inlaid",false):
		TeaHouse.new(s,root,ambience).board(w,d,y)
		return
	var board: float = minf(w,d)*0.62
	s.box(root,Vector3(0,y,-d*0.15),Vector3(board,0.06,board),"c9a96a")
	for i: int in 7:
		var t: float = -board/2+0.05+i*(board-0.1)/6.0
		s.box(root,Vector3(t,y+0.032,-d*0.15),Vector3(0.012,0.006,board-0.1),"5a4632")
		s.box(root,Vector3(0,y+0.032,-d*0.15+t),Vector3(board-0.1,0.006,0.012),"5a4632")
	for i: int in 14:
		var at := Vector3(rng.randf_range(-0.42,0.42)*board,y+0.045,-d*0.15+rng.randf_range(-0.42,0.42)*board)
		s.box(root,at,Vector3(0.05,0.025,0.05),"2a2622" if i%2 else "efe8d6")
	for x: float in [-board*0.65,board*0.65]:
		s.box(root,Vector3(x,y+0.05,-d*0.15),Vector3(0.18,0.12,0.18),"6b4a35")
		s.box(root,Vector3(x,y+0.11,-d*0.15),Vector3(0.12,0.02,0.12),"2a2622" if x<0 else "efe8d6")

## 琴桌: a long low table with a seven-stringed 琴 laid along it, an incense burner at its end.
func _zither_table(w: float, d: float, look: Dictionary) -> void:
	if look.has("player"):
		_stool(Vector3(0,0,-d*0.325), 0.49, "6a3727")
		Dining.strings(s, root, ambience, w, d, look)
		return
	_table(w,d,float(look.get("height",0.7)))
	var y: float = float(look.get("height",0.7))+0.15
	var long_x: bool = w>=d
	var length: float = maxf(w,d)*0.78
	s.box(root,Vector3(-0.05,y+0.04,-d*0.15),Vector3(length,0.07,0.32) if long_x else Vector3(0.32,0.07,length),String(look.get("zither","5a3b2c")))
	for string: int in 7:
		var offset: float = -0.12+string*0.04
		s.box(root,Vector3(-0.05,y+0.085,-d*0.15+offset) if long_x else Vector3(offset,y+0.085,-d*0.15),Vector3(length*0.9,0.006,0.008) if long_x else Vector3(0.008,0.006,length*0.9),"e8e0cc")
	s.box(root,Vector3(w*0.4,y+0.08,-d*0.15) if long_x else Vector3(0,y+0.08,d*0.32),Vector3(0.18,0.16,0.18),"8b6f45")

## 梳妆台: a small table with a round bronze mirror on a stand, a comb box and a powder jar.
func _dressing_table(w: float, d: float, tone: String) -> void:
	_table(w,d,0.82)
	s.box(root,Vector3(0,1.05,-d*0.3),Vector3(0.08,0.36,0.08),"6a4c33")
	s.box(root,Vector3(0,1.42,-d*0.3),Vector3(0.62,0.62,0.05),"b89548")
	s.box(root,Vector3(0,1.42,-d*0.3+0.03),Vector3(0.5,0.5,0.02),"d9d2b8:gloss")
	s.box(root,Vector3(-w*0.3,0.98,0),Vector3(0.3,0.16,0.22),tone)
	s.box(root,Vector3(w*0.28,0.99,0.05),Vector3(0.14,0.16,0.14),"e3d5b4")
	_stool(Vector3(0,0,d*0.55),0.5,"896b49")

## 茶炉: a clay stove with its charcoal glowing, a kettle steaming on top, a fan and a
## basket of charcoal beside it.
func _tea_stove(w: float, d: float, iron: Array) -> void:
	s.box(root,Vector3(0,0.38,0),Vector3(w*0.62,0.76,d*0.62),"8a5a3e")
	s.box(root,Vector3(0,0.78,0),Vector3(w*0.7,0.06,d*0.7),"6b4a35")
	s.box(root,Vector3(0,0.3,d*0.31+0.01),Vector3(0.24,0.2,0.02),"ff8a3a:glow")
	if iron.size() >= 3:
		# Iron belly, copper band and a handle high enough to clear the lid.
		s.box(root,Vector3(0,0.98,0),Vector3(0.36,0.33,0.36),iron[0])
		s.box(root,Vector3(0,0.97,0),Vector3(0.4,0.2,0.4),iron[0])
		s.box(root,Vector3(0,1.07,0),Vector3(0.41,0.034,0.41),iron[2])
		s.box(root,Vector3(0,1.16,0),Vector3(0.29,0.04,0.29),iron[1])
		s.box(root,Vector3(0,1.2,0),Vector3(0.08,0.054,0.08),iron[2])
		for side: float in [-1.0,1.0]:
			s.box(root,Vector3(0,1.19,side*0.19),Vector3(0.046,0.24,0.038),iron[1])
			s.box(root,Vector3(0,1.325,side*0.158),Vector3(0.046,0.042,0.1),iron[1])
		s.box(root,Vector3(0,1.36,0),Vector3(0.06,0.05,0.25),"956132")
		for i: int in 3:
			s.box(root,Vector3(0.214+i*0.061,1.026+i*0.055,0),Vector3(0.086,0.1,0.082),iron[i%2])
		s.box(root,Vector3(0.36,1.19,0),Vector3(0.1,0.036,0.09),iron[2])
		for i: int in 4:
			s.box(root,Vector3(-0.084+i*0.055,0.24+0.025*(i%3),d*0.31+0.026),Vector3(0.05,0.065,0.045),"7c3124")
	else:
		s.box(root,Vector3(0,0.98,0),Vector3(0.38,0.32,0.38),"4a4440")
		s.box(root,Vector3(0,1.16,0),Vector3(0.12,0.06,0.12),"6a625a")
		s.tilted_box(root,Vector3(0.24,1.04,0),Vector3(0.22,0.07,0.07),"4a4440",Vector3(0,0,0.5))
	s.box(root,Vector3(-w*0.42,0.16,d*0.25),Vector3(0.3,0.3,0.3),"a68a55")
	s.box(root,Vector3(-w*0.42,0.32,d*0.25),Vector3(0.24,0.04,0.24),"2a2622")
	s.tilted_box(root,Vector3(w*0.35,0.81,d*0.25),Vector3(0.24,0.02,0.3),"c9b98e",Vector3(0,0.6,0))
	var glow := OmniLight3D.new()
	glow.position = Vector3(0,0.4,d*0.5)
	glow.light_color = Color("ff9a4a")
	glow.omni_range = 2.4
	glow.set_meta("day_energy",0.3)
	glow.set_meta("night_energy",0.7)
	glow.set_meta("flicker",0.15)
	root.add_child(glow)
	if ambience != null:
		if iron.size()>=3:
			Tableware.steam(root,Vector3(0.36,1.21,0),0.61,1.32)
		else:
			ambience.smoke(root,Vector3(0.3,1.15,0),"eeece6",4,0.12)

## 大竹箩: great round bamboo baskets brimming with tea, a scoop in one.
func _tea_baskets(w: float, d: float, look: Dictionary) -> void:
	if look.get("woven",false):
		TeaHouse.new(s,root,ambience).leaf_baskets(w,d,look)
		return
	var count: int = int(look.get("count",maxi(1,floori(w/0.9))))
	var leaves: Array = look.get("leaves",["4f5a32","5c6b38","6f7c42","3f4a2c"])
	for i: int in count:
		var at := Vector3(-w/2+(i+0.5)*w/count,0,0)
		var size: float = minf(w/count,d)*0.92
		s.box(root,at+Vector3(0,0.42,0),Vector3(size,0.84,size),"a68a55")
		for band: float in [0.18,0.5,0.8]:
			s.box(root,at+Vector3(0,band,0),Vector3(size+0.03,0.05,size+0.03),"8a7044")
		s.box(root,at+Vector3(0,0.86,0),Vector3(size*0.88,0.08,size*0.88),String(leaves[i%leaves.size()]))
		s.box(root,at+Vector3(0,0.92,0),Vector3(size*0.5,0.06,size*0.5),String(leaves[(i+1)%leaves.size()]))
	s.tilted_box(root,Vector3(-w/2+0.5,0.95,0.1),Vector3(0.08,0.06,0.5),"8a6a45",Vector3(0.5,0.3,0))

## 罗汉床: a broad couch with railed back and sides, a low table on it, cushions.
func _couch(w: float, d: float, tone: String, look: Dictionary) -> void:
	var wood: String = _wood(look,"wood","5c3f2b")
	s.box(root,Vector3(0,0.28,0),Vector3(w,0.12,d),wood)
	for x: float in [-w/2+0.08,w/2-0.08]:
		for z: float in [-d/2+0.08,d/2-0.08]:
			s.box(root,Vector3(x,0.12,z),Vector3(0.12,0.24,0.12),wood)
	s.box(root,Vector3(0,0.37,0),Vector3(w-0.1,0.08,d-0.1),tone)
	s.box(root,Vector3(0,0.75,-d/2+0.06),Vector3(w,0.75,0.08),wood)
	for x: float in [-w/2+0.06,w/2-0.06]:
		s.box(root,Vector3(x,0.58,0),Vector3(0.08,0.45,d),wood)
	s.box(root,Vector3(0,0.75,-d/2+0.11),Vector3(w*0.7,0.5,0.03),_wood(look,"panel","8d6744"))
	s.box(root,Vector3(0,0.55,0.05),Vector3(w*0.28,0.16,d*0.42),_wood(look,"table","6e4d37"))
	_teapot(Vector3(0,0.63,0.05),"6c9690")
	for x: float in [-w*0.32,w*0.32]:
		s.box(root,Vector3(x,0.52,-d*0.2),Vector3(0.5,0.22,0.3),_wood(look,"cushion","9b4a3a"))

## 花架: a tall slender stand with a potted orchid (or another flower: `flower`).
func _flower_stand(w: float, look: Dictionary) -> void:
	var wood: String = _wood(look,"wood","5c3f2b")
	for x: float in [-w*0.3,w*0.3]:
		for z: float in [-w*0.3,w*0.3]:
			s.box(root,Vector3(x,0.5,z),Vector3(0.06,1.0,0.06),wood)
	s.box(root,Vector3(0,1.0,0),Vector3(w*0.75,0.06,w*0.75),wood)
	s.box(root,Vector3(0,1.15,0),Vector3(0.26,0.24,0.26),String(look.get("pot","d8d2c2")))
	for leaf: int in 5:
		var a: float = leaf*TAU/5.0
		s.tilted_box(root,Vector3(cos(a)*0.12,1.4,sin(a)*0.12),Vector3(0.04,0.4,0.02),"4f7a3c",Vector3(sin(a)*0.6,a,-cos(a)*0.6))
	s.box(root,Vector3(0.05,1.62,0),Vector3(0.1,0.08,0.1),String(look.get("flower","e8dcef")))

## 喜案 (红娘庄): a table under red silk, a pair of red candles, a double-happiness card,
## red thread on spools, a wedding register and a brush.
func _ceremony_table(w: float, d: float, look: Dictionary) -> void:
	_table(w,d,0.84)
	var red: String = String(look.get("cloth","b8322a"))
	s.box(root,Vector3(0,0.96,-d*0.15),Vector3(w+0.04,0.03,d*0.66),red)
	s.box(root,Vector3(0,0.66,d*0.18),Vector3(w*0.8,0.6,0.03),red)
	s.box(root,Vector3(0,0.7,d*0.2),Vector3(0.3,0.3,0.02),"e6c66e")
	for x: float in [-w*0.35,w*0.35]:
		s.box(root,Vector3(x,1.05,-d*0.3),Vector3(0.12,0.12,0.12),"b89548")
		s.box(root,Vector3(x,1.25,-d*0.3),Vector3(0.07,0.3,0.07),"c0392b")
		s.box(root,Vector3(x,1.44,-d*0.3),Vector3(0.04,0.08,0.04),"ffd88a")
	s.box(root,Vector3(0,1.1,-d*0.38),Vector3(0.36,0.36,0.03),"c0392b")
	s.box(root,Vector3(0,1.1,-d*0.36),Vector3(0.2,0.2,0.01),"e6c66e")
	s.box(root,Vector3(-w*0.12,1.0,0.0),Vector3(0.5,0.06,0.36),"d8ccaa")
	for spool: int in 3:
		s.box(root,Vector3(w*0.2+spool*0.13,1.03,0.05),Vector3(0.09,0.1,0.09),"c0392b")
	var candle := OmniLight3D.new()
	candle.position = Vector3(0,1.5,-d*0.1)
	candle.light_color = Color("ffc27d")
	candle.omni_range = 3.5
	candle.set_meta("day_energy",0.4)
	candle.set_meta("night_energy",1.0)
	candle.set_meta("flicker",0.12)
	root.add_child(candle)

## 衣柜: a tall two-door cabinet with brass plates, something folded on top.
func _wardrobe(w: float, d: float, look: Dictionary) -> void:
	var wood: String = _wood(look,"wood","6a4a34")
	var height: float = float(look.get("height",2.3))
	# `count` cupboards side by side along the box (a changing room's row of them).
	var count: int = maxi(1,int(look.get("count",1)))
	var each: float = w/count
	for i: int in count:
		var cx: float = -w/2+each*(i+0.5)
		var cw: float = each-0.06
		s.box(root,Vector3(cx,height/2,0),Vector3(cw,height-0.04*(i%2),d),wood)
		s.box(root,Vector3(cx,height+0.05-0.04*(i%2),0),Vector3(cw+0.08,0.1,d+0.08),_wood(look,"trim","8d6744"))
		for x: float in [-cw*0.25,cw*0.25]:
			s.box(root,Vector3(cx+x,height*0.55,d/2+0.015),Vector3(cw*0.44,height*0.7,0.03),_wood(look,"panel","7d573d"))
			s.box(root,Vector3(cx+x*0.25,height*0.55,d/2+0.035),Vector3(0.1,0.16,0.02),"c9a35e")
		s.box(root,Vector3(cx,height*0.12,d/2+0.015),Vector3(cw*0.9,height*0.14,0.03),_wood(look,"panel","7d573d"))
	if look.has("cloth"):
		s.box(root,Vector3(w*0.1,height+0.18,0),Vector3(w*0.6,0.16,d*0.7),String(look["cloth"]))

## 长凳 against a wall, for waiting customers or gamblers, a cushion on it (`cloth`).
func _bench_seat(w: float, d: float, look: Dictionary) -> void:
	var wood: String = _wood(look,"wood","6e4d37")
	s.box(root,Vector3(0,0.46,0),Vector3(w,0.08,d),wood)
	for x: float in [-w/2+0.1,w/2-0.1]:
		s.box(root,Vector3(x,0.22,0),Vector3(0.08,0.44,d*0.8),wood)
	if look.has("cloth"):
		s.box(root,Vector3(0,0.52,0),Vector3(w*0.85,0.05,d*0.85),String(look["cloth"]))

## Lived-in odds and ends in a little heap by a wall (`items`: jar, bowls, basket, books,
## sandals, umbrella, broom, bucket, cups, bundle, gourd, abacus). Small finds laid flat on
## a street cloth (coppers, snuff_bottle, chipped_bowl, inkstone) barely rise above the weave.
func _clutter(w: float, d: float, look: Dictionary) -> void:
	var items: Array = look.get("items",["jar","basket","bowls"])
	for i: int in items.size():
		var at := Vector3((float(i)/maxf(1,items.size()-1)-0.5)*w*0.7 if items.size()>1 else 0.0,0,sin(i*2.7)*d*0.25)
		match String(items[i]):
			"coppers":
				for coin: int in 5:
					var p := at + Vector3(0.072 * (coin % 2), 0.009, (coin - 2) * 0.066)
					s.tilted_box(root, p, Vector3(0.088, 0.018, 0.088), "dca052" if coin % 2 else "b77835", Vector3(0, 0.37 * coin, 0))
					s.box(root, p + Vector3.UP * 0.011, Vector3(0.029, 0.005, 0.029), "573826")
			"snuff_bottle":
				var glaze := _pick(["6bb7a2", "dbad69", "81adb8", "69a483"])
				s.box(root, at + Vector3.UP * 0.038, Vector3(0.133, 0.076, 0.17), glaze)
				s.box(root, at + Vector3(0, 0.04, -0.109), Vector3(0.07, 0.054, 0.05), "eed394")
				s.box(root, at + Vector3(0, 0.041, -0.143), Vector3(0.079, 0.068, 0.036), "aa3823")
				s.box(root, at + Vector3.UP * 0.078, Vector3(0.056, 0.012, 0.073), "f7e5c1")
			"chipped_bowl":
				s.box(root, at + Vector3.UP * 0.019, Vector3(0.17, 0.038, 0.17), "8bb7c3")
				for rim: int in 7:
					var a := rim * PI / 4.0
					s.tilted_box(root, at + Vector3(sin(a)*0.095, 0.052, cos(a)*0.095), Vector3(0.083, 0.061, 0.034), "eee8da", Vector3(0.2, a, 0))
			"inkstone":
				s.box(root, at + Vector3.UP * 0.024, Vector3(0.21, 0.048, 0.23), "514d4b")
				s.box(root, at + Vector3(-0.03, 0.024, 0.138), Vector3(0.15, 0.048, 0.05), "6b6362")
				s.box(root, at + Vector3(0, 0.05, -0.014), Vector3(0.141, 0.009, 0.13), "23212a")
			"jar":
				s.box(root,at+Vector3(0,0.2,0),Vector3(0.3,0.38,0.3),_pick(["6b4a35","7b5a3e","5d7f78","8b5440"]))
				s.box(root,at+Vector3(0,0.42,0),Vector3(0.18,0.06,0.18),"b23a2b")
			"bowls":
				for b: int in 3:
					s.box(root,at+Vector3(0,0.03+b*0.05,0),Vector3(0.2,0.045,0.2),"d8d2c2")
			"basket":
				s.box(root,at+Vector3(0,0.15,0),Vector3(0.36,0.28,0.36),"a68a55")
				s.box(root,at+Vector3(0,0.3,0),Vector3(0.28,0.05,0.28),_pick(["d28a3a","6f9a4e","c9b98e"]))
			"books":
				for b: int in 3:
					s.box(root,at+Vector3(0.02*b,0.04+b*0.07,0),Vector3(0.32,0.06,0.24),["4e6967","ad8055","c9b98e"][b])
			"sandals":
				for x: float in [-0.08,0.08]:
					s.box(root,at+Vector3(x,0.02,0),Vector3(0.12,0.03,0.3),"b39a5c")
			"umbrella":
				s.tilted_box(root,at+Vector3(0,0.55,0),Vector3(0.14,1.1,0.14),"c9a24e",Vector3(0.2,0,0))
			"broom":
				s.tilted_box(root,at+Vector3(0,0.6,0),Vector3(0.04,1.2,0.04),"8a7044",Vector3(0.22,0,0))
				s.box(root,at+Vector3(0,0.1,-0.12),Vector3(0.22,0.2,0.08),"c4ad72")
			"bucket":
				s.box(root,at+Vector3(0,0.17,0),Vector3(0.3,0.32,0.3),"8a6a45")
				s.box(root,at+Vector3(0,0.32,0),Vector3(0.24,0.02,0.24),"3e5f63:gloss")
				s.box(root,at+Vector3(0,0.42,0),Vector3(0.3,0.03,0.03),"5a4130")
			"cups":
				s.box(root,at+Vector3(0,0.02,0),Vector3(0.3,0.03,0.2),"6a4c33")
				for c: int in 3:
					s.box(root,at+Vector3(-0.09+c*0.09,0.07,0),Vector3(0.06,0.07,0.06),"e3d5b4")
			"bundle":
				s.shard(root,at+Vector3(0,0.13,0),Vector3(0.4,0.26,0.32),_pick(["6b5a4a","4a6f8f","8a3a3a"]),i)
				s.box(root,at+Vector3(0,0.27,0),Vector3(0.06,0.04,0.34),"b09a6c")
			"gourd":
				s.box(root,at+Vector3(0,0.12,0),Vector3(0.2,0.22,0.2),"c9a24e")
				s.box(root,at+Vector3(0,0.28,0),Vector3(0.13,0.13,0.13),"c9a24e")
			"abacus":
				s.box(root,at+Vector3(0,0.03,0),Vector3(0.44,0.05,0.24),"4b4031")
				for bead: int in 6:
					s.box(root,at+Vector3(-0.15+bead*0.06,0.07,0),Vector3(0.04,0.04,0.18),"b79c66")

## 大通铺: a long raised sleeping platform for a household's servants, a row of folded quilts
## (`quilts`) and pillows along it, a step board in front, shoes left under the edge.
func _long_bed(w: float, d: float, look: Dictionary) -> void:
	var wood: String = _wood(look,"wood","6e5038")
	var along_x: bool = w>=d
	var length: float = maxf(w,d)
	var depth: float = minf(w,d)
	var frame := Node3D.new()
	frame.rotation.y = 0.0 if along_x else PI/2
	root.add_child(frame)
	if s.merged.has(root):
		s.merge(frame,s.merged[root])
	s.box(frame,Vector3(0,0.24,0),Vector3(length,0.48,depth),wood)
	s.box(frame,Vector3(0,0.5,0),Vector3(length-0.08,0.06,depth-0.08),"b49a6c")
	s.box(frame,Vector3(0,0.12,depth/2+0.12),Vector3(length*0.96,0.08,0.24),_wood(look,"step","7d5c3e"))
	var quilts: Array = look.get("quilts",["5a6e86","8a5a48","6f7f5a","a08a5a"])
	var places: int = maxi(2,floori(length/0.85))
	for i: int in places:
		var x: float = -length/2+(i+0.5)*length/places
		s.box(frame,Vector3(x,0.6,-depth*0.12),Vector3(0.62,0.16,depth*0.42),String(quilts[i%quilts.size()]))
		s.box(frame,Vector3(x,0.6,-depth*0.4),Vector3(0.36,0.12,0.18),"d8ccaa")
		if i%3==1:
			for side: float in [-0.09,0.09]:
				s.box(frame,Vector3(x+side,0.05,depth/2+0.34),Vector3(0.12,0.06,0.24),"4a3a2c")

## Stitched blue cases. The yellow titles hang down the exposed ends,
## including a few cases pushed back half a palm into their compartment.
func _book_cases(w: float, d: float, y: float, title: String) -> void:
	for cell: int in 4:
		var count := 3+posmod(cell+roundi(y*11),3)
		for i: int in count:
			var back := 0.07 if (cell+i)%4==0 else 0.0
			var at := Vector3(w*(cell-1.5)*0.25,y+0.114+i*0.129,d*0.024-back)
			var color: String = ["243442","335e71","354e59","943e2c"][(i+cell)%4]
			s.box(root,at,Vector3(w*0.198,0.122,d*0.71),color)
			s.box(root,at+Vector3(0,0,d*0.36),Vector3(w*0.145,0.059,0.015),"d2b882")
			s.box(root,at+Vector3(-w*0.047,0.01,d*0.374),Vector3(0.076,0.107,0.022),title)

## An accordion-fold memorial has been opened on top of the bundle.
## The brush is still on the inkstone, its tip red with dried cinnabar.
# A low brass saucer and a charred wick. The flame moves independently of the light.
func _oil_lamp(at: Vector3) -> void:
	s.box(root,at+Vector3.UP*0.045,Vector3(0.36,0.09,0.36),"644831")
	s.box(root,at+Vector3.UP*0.18,Vector3(0.12,0.24,0.12),"a9793e")
	s.box(root,at+Vector3.UP*0.33,Vector3(0.32,0.1,0.32),"6f5035")
	s.box(root,at+Vector3.UP*0.4,Vector3(0.43,0.065,0.43),"bc8e4e")
	s.box(root,at+Vector3.UP*0.44,Vector3(0.34,0.028,0.34),"72401b")
	s.box(root,at+Vector3(0.1,0.49,0),Vector3(0.035,0.095,0.035),"302123")
	var wick := Node3D.new()
	root.add_child(wick)
	wick.position = at+Vector3(0.1,0.53,0)
	s.box(wick,Vector3.UP*0.07,Vector3(0.095,0.15,0.095),"ffdb82:glow")
	s.box(wick,Vector3(0.02,0.18,0),Vector3(0.053,0.08,0.052),"ff912a:glow")
	if ambience != null:
		ambience.flame(wick)
	var light := OmniLight3D.new()
	root.add_child(light)
	light.name = "OilLamp"
	light.position = wick.position+Vector3.UP*0.24
	light.light_color = Color("ffb962")
	light.omni_range = 5.1
	light.set_meta("day_energy",0.75)
	light.set_meta("night_energy",1.65)
	light.set_meta("flicker",0.10)

func _register(w: float, d: float) -> void:
	# Two leaves bowed up against the binding, red thumbprints and a weighted file.
	var at := Vector3(-0.08*w,1.27,-0.1*d)
	for side: float in [-1.0,1.0]:
		s.box(root,at+Vector3(0.41*side,0.04,0),Vector3(0.79,0.08,0.91),"b0976a")
		s.box(root,at+Vector3(0.39*side,0.09,0),Vector3(0.75,0.04,0.88),"e4cf99")
		s.box(root,at+Vector3(0.08*side,0.12,0),Vector3(0.12,0.035,0.88),"d6b883")
		for i: int in 4:
			var x: float = side*(0.21+i*0.15)
			for j: int in 3+i%2:
				s.box(root,at+Vector3(x,0.116,-0.29+j*0.14),Vector3(0.045,0.012,0.079+0.01*i),"453538")
			if i%3 == 0:
				s.box(root,at+Vector3(x,0.118,0.31),Vector3(0.087,0.014,0.105),"b32c20")
	for i: int in 3:
		s.box(root,Vector3(-w*0.36,1.33+i*0.135,-0.16*d+i*0.042),Vector3(0.68,0.13,0.85),"ab8452" if i%2 else "835332")
	s.box(root,Vector3(-w*0.36,1.68,-0.16*d+0.084),Vector3(0.66,0.04,0.074),"d7b57f")
	s.box(root,Vector3(0.21*w,1.32,0),Vector3(0.36,0.13,0.41),"2b2625")
	s.box(root,Vector3(0.21*w,1.39,0),Vector3(0.27,0.02,0.28),"151213")
	_oil_lamp(Vector3(0.36*w,1.27,-d*0.19))

func _storyteller(w: float, d: float) -> void:
	# A half-open bamboo fan and a polished jujube-wood 醒木 within arm's reach.
	var at := Vector3(-w*0.17,1.28,0.08*d)
	for i: int in 11:
		var a: float = (i-5)*0.125+0.19
		var ray := Vector3(sin(a),0,-cos(a))
		var turn := Vector3(0,-a,0)
		var offset: Vector3 = at+Vector3.UP*i*0.004
		s.tilted_box(root,offset+ray*0.62,Vector3(0.125,0.018,0.46),"eccb85" if i%2 else "ce9b51",turn)
		s.tilted_box(root,offset+ray*0.47+Vector3.UP*0.014,Vector3(0.025,0.016,0.9),"87502a",turn)
		s.tilted_box(root,offset+ray*0.77+Vector3.UP*0.028,Vector3(0.113,0.014,0.064),"9c3723",turn)
	s.box(root,Vector3(0.13*w,1.36,-0.08*d),Vector3(0.68,0.19,0.28),"853122")
	s.box(root,Vector3(0.13*w,1.458,-0.08*d),Vector3(0.63,0.02,0.23),"b95223")
	_teapot(Vector3(0.34*w,1.27,-0.17*d),"b2bb91")

func _memorials(w: float, d: float) -> void:
	var top := Vector3(0,1.245,-d*0.15)
	for file: int in 6:
		var paper := top+Vector3(-w*0.33+0.02*(file%3),0.042+file*0.083,0.015*(file%2))
		s.box(root,paper,Vector3(0.45,0.082,0.52),"d59939" if file%3 else "983228")
		s.box(root,paper+Vector3(0.012,0,0.011),Vector3(0.43,0.041,0.511),"e7ce9f")
	for page: int in 5:
		var at := top+Vector3(-0.347+page*0.172,0.019,0)
		s.box(root,at,Vector3(0.165,0.037,0.515),"f3daa8" if page%2 else "e2c48d")
		for i: int in 2:
			s.box(root,at+Vector3(i*0.081-0.04,0.024,-0.047),Vector3(0.019,0.011,0.21+0.044*((i+page)%3)),"4a3523")
	s.box(root,top+Vector3(-0.336,0.044,0.176),Vector3(0.083,0.015,0.079),"be2c21")
	var stone := top+Vector3(w*0.353,0.045,0.019)
	s.box(root,stone,Vector3(0.323,0.09,0.349),"282629")
	s.box(root,stone+Vector3.UP*0.049,Vector3(0.215,0.014,0.199),"84381d")
	s.box(root,stone+Vector3(0,0.078,-0.102),Vector3(0.47,0.048,0.047),"c79042")
	s.box(root,stone+Vector3(-0.261,0.077,-0.102),Vector3(0.082,0.051,0.05),"b1241f")

## A pinned survey. The ink follows the river down between stepped
## mountains. Red octagonal annotations mark a place, not a quest icon.
func _terrain_chart(w: float, paper: String, marker: String) -> void:
	var at := Vector3(0,2.06,0.036)
	s.box(root,at,Vector3(w,2.19,0.058),"74512b")
	s.box(root,at+Vector3(0,0,0.044),Vector3(w-0.12,2.08,0.046),paper)
	for side: int in [-1,1]:
		s.box(root,at+Vector3(0,side*1.105,0.021),Vector3(w+0.15,0.097,0.112),"513223")
		for edge: int in [-1,1]:
			s.box(root,at+Vector3(edge*(w*0.5-0.11),side*0.967,0.084),Vector3(0.076,0.073,0.044),"574027")
	var eastern := marker=="east"
	var river: Array[int] = [-8,-7,-6,-6,-5,-5,-4,-3,-3,-4,-4,-5,-4,-3,-2,-1,-1,0,1,1,2,3,3]
	var scale := w/34.0
	for i: int in river.size():
		var left := river[i] if eastern else -river[i]
		s.box(root,at+Vector3(left*scale,0.917-i*0.082,0.076),Vector3(1.27*scale,0.084,0.017),"496c71")
	for i: int in 9:
		var ridge := at+Vector3((-12+i*3)*scale,(-0.74 if eastern else 0.51)+0.035*(i%3),0.081)
		for j: int in (2+i%3):
			s.box(root,ridge+Vector3(0,0.063*j,0),Vector3(scale*(2.98-j*0.72),0.063,0.024),"857039" if eastern else "547366")
	if eastern:
		s.box(root,at+Vector3(0,0,0.079),Vector3(0.35,0.264,0.021),"58402a")
		s.box(root,at+Vector3(0,0,0.098),Vector3(0.226,0.155,0.022),paper)
		for i: int in 6:
			s.box(root,at+Vector3(scale*(3+i*2),0.45-0.094*(i%3),0.084),Vector3(0.136,0.043,0.021),"7a8144")
	if marker.is_empty():
		return
	var site := at+Vector3(w*0.321,0.0,0.112) if eastern else at+Vector3(-w*0.258,-0.49,0.112)
	for side: int in [-1,1]:
		for edge: int in [-1,1]:
			s.box(root,site+Vector3(side*0.134,edge*0.134,0),Vector3(0.096,0.096,0.025),"af261d")
		s.box(root,site+Vector3(0,side*0.181,0),Vector3(0.213,0.061,0.024),"af261d")
		s.box(root,site+Vector3(side*0.181,0,0),Vector3(0.061,0.207,0.024),"af261d")
	for i: int in (3 if eastern else 2):
		s.box(root,site+Vector3((0.262+i*0.09)*(-1 if eastern else 1),-0.09,0),Vector3(0.039,0.143-i*0.023,0.021),"562e23")

## An open book on a low garden seat, its outer corner darkened by dew.
func _reading_stone(w: float, cloth: String) -> void:
	s.box(root,Vector3.UP*0.195,Vector3(w*0.64,0.39,w*0.64),"89867d")
	s.box(root,Vector3.UP*0.428,Vector3(w,0.104,w),"b2afa2")
	s.box(root,Vector3.UP*0.493,Vector3(w*0.91,0.027,w*0.68),cloth)
	for side: int in [-1,1]:
		var at := Vector3(w*0.216*side,0.531,0)
		s.box(root,at,Vector3(w*0.404,0.048,w*0.626),"ddd0a2" if side>0 else "f3dda9")
		for line: int in 3:
			s.box(root,at+Vector3(w*0.089*(line-1),0.029,-0.018),Vector3(0.014,0.012,w*0.35-line*0.026),"654531")
	s.box(root,Vector3(w*0.318,0.562,w*0.216),Vector3(w*0.187,0.012,0.064),"c7b17e:gloss")

## 炕: a brick sleeping platform warmed from beneath, its fire mouth at one end (cold: the
## servants are home for the winter only on frosty nights), a reed mat and a quilt chest on it.
func _kang(w: float, d: float, look: Dictionary) -> void:
	var brick: Array = look.get("colors",["8a6a54","7d5e4a","96755c"])
	for course: int in 4:
		s.box(root,Vector3(0,0.08+course*0.15,0),Vector3(w,0.15,d),String(brick[course%brick.size()]))
	s.box(root,Vector3(0,0.66,0),Vector3(w-0.06,0.05,d-0.06),"c2a876")
	for strip: int in floori((w-0.1)/0.12):
		s.box(root,Vector3(-w/2+0.1+strip*0.12,0.69,0),Vector3(0.02,0.012,d-0.1),"a88c5c")
	s.box(root,Vector3(w/2+0.02,0.25,0),Vector3(0.06,0.3,0.36),"1e1a17")
	s.box(root,Vector3(-w*0.25,0.86,-d*0.3),Vector3(w*0.38,0.3,d*0.3),"7a573c")
	s.box(root,Vector3(-w*0.25,1.04,-d*0.3),Vector3(w*0.34,0.08,d*0.26),"6b5a8a")
	if look.has("supper"):
		# Quilt, brass corners on the pillow chest, a low table at the foot.
		s.box(root,Vector3(-w*0.248,0.756,d*0.16),Vector3(w*0.416,0.116,d*0.52),String(look["supper"]))
		for side: int in [-1,1]:
			s.box(root,Vector3(-w*0.248,0.82,d*0.16+side*d*0.2),Vector3(w*0.416,0.014,0.025),"d7ac57")
			s.box(root,Vector3(-w*0.25+side*w*0.136,0.86,-d*0.144),Vector3(0.045,0.3,0.021),"c99948")
		var table := Vector3(w*0.193,1.071,-0.054)
		s.box(root,table,Vector3(1.198,0.077,0.836),"75352a")
		for side: int in [-1,1]:
			s.box(root,table+Vector3(0.482*side,-0.19,0),Vector3(0.114,0.347,0.614),"502621")
		_book(table+Vector3(-0.258,0.09,-0.072),"394860")
		_book(table+Vector3(-0.216,0.201,-0.056),"967441")
		var bowl := table+Vector3(0.295,0.074,0.038)
		s.box(root,bowl,Vector3(0.209,0.073,0.209),"487071")
		s.box(root,bowl+Vector3.UP*0.092,Vector3(0.329,0.116,0.329),"83b0a1")
		s.box(root,bowl+Vector3.UP*0.153,Vector3(0.256,0.015,0.256),"d2a963")
		for i: int in 3:
			s.box(root,bowl+Vector3((i-1)*0.055,0.169,0.041-i%2*0.071),Vector3(0.046,0.024,0.042),"fff2cc")

## 太师椅: a black lacquered armchair, its tall back with a carved panel, the arms stepped down,
## a footrest in front; set on a low dais (`dais`, its colour `dais_color`) in a hall.
func _grand_chair(w: float, d: float, look: Dictionary) -> void:
	if look.has("carved_stone"):
		_carved_chair(w, d, String(look["carved_stone"]), String(look.get("cushion", "")))
		return
	var lacquer: String = _wood(look,"wood","1f1b19")
	var trim: String = _wood(look,"trim","b8923e")
	if look.get("dais",true):
		s.box(root,Vector3(0,0.08,0),Vector3(w,0.16,d),_wood(look,"dais_color","5c3f2b"))
	var y: float = 0.16 if look.get("dais",true) else 0.0
	s.box(root,Vector3(0,y+0.62,0),Vector3(w*0.72,0.12,d*0.62),lacquer)
	for x: float in [-w*0.32,w*0.32]:
		for z: float in [-d*0.26,d*0.26]:
			s.box(root,Vector3(x,y+0.3,z),Vector3(0.11,0.6,0.11),lacquer)
		s.box(root,Vector3(x,y+0.9,-d*0.02),Vector3(0.1,0.1,d*0.6),lacquer)
		s.box(root,Vector3(x,y+0.78,d*0.24),Vector3(0.09,0.3,0.09),lacquer)
	s.box(root,Vector3(0,y+1.25,-d*0.3),Vector3(w*0.72,1.15,0.12),lacquer)
	s.box(root,Vector3(0,y+1.3,-d*0.23),Vector3(w*0.36,0.62,0.04),"3a2a22")
	s.box(root,Vector3(0,y+1.3,-d*0.205),Vector3(w*0.2,0.3,0.02),trim)
	s.box(root,Vector3(0,y+1.87,-d*0.3),Vector3(w*0.82,0.1,0.16),lacquer)
	s.box(root,Vector3(0,y+0.7,0.02),Vector3(w*0.55,0.05,d*0.5),_wood(look,"cushion","7a2a24"))
	s.box(root,Vector3(0,y+0.08,d*0.38),Vector3(w*0.6,0.1,d*0.18),lacquer)
	if String(look.get("hide",""))=="tiger":
		# 虎皮披于军椅 (camp7.c): a tiger's skin thrown over the back and seat, its stripes, the
		# tail hanging down beside the leg.
		var fur: String = String(look.get("fur","c87a2a"))
		s.box(root,Vector3(0,y+0.74,0.02),Vector3(w*0.6,0.06,d*0.56),fur)
		s.box(root,Vector3(0,y+1.35,-d*0.2),Vector3(w*0.62,0.9,0.06),fur)
		for stripe: int in 4:
			s.box(root,Vector3(-w*0.22+stripe*w*0.15,y+0.775,0.0),Vector3(0.05,0.02,d*0.5),"1e1812")
			s.box(root,Vector3(0,y+1.0+stripe*0.2,-d*0.2+0.035),Vector3(w*0.5,0.04,0.02),"1e1812")
		s.tilted_box(root,Vector3(w*0.3,y+0.5,d*0.22),Vector3(0.06,0.5,0.06),fur,Vector3(0,0,0.3))


## A seat cut in one piece. Weather takes the corners off the high back
## but the palms have left pale, polished hollows in the armrests.
func _carved_chair(w: float, d: float, stone: String, cushion: String) -> void:
	var base := s.color(stone)
	var edge := base.lightened(0.24).to_html(false)
	var dark := base.darkened(0.26).to_html(false)
	var rng_local := Shapes.spot_rng(root.position, 489)
	s.box(root, Vector3(0, 0.12, 0), Vector3(w, 0.24, d), dark)
	s.box(root, Vector3(0, 0.26, 0), Vector3(w * 0.96, 0.095, d * 0.96), edge)
	s.box(root, Vector3(0, 0.49, -d * 0.06), Vector3(w * 0.79, 0.39, d * 0.72), stone)
	s.box(root, Vector3(0, 0.67, -d * 0.04), Vector3(w * 0.85, 0.103, d * 0.81), edge)
	var back := -d * 0.34
	for rib: int in range(-6, 7):
		var h := 1.28 - floorf(absf(rib) * 0.45) * 0.106
		var x := rib * w * 0.064
		s.box(root, Vector3(x, 0.71 + h / 2, back), Vector3(w * 0.064, h, 0.283), stone)
		s.box(root, Vector3(x, 0.73 + h, back), Vector3(w * 0.064, 0.066, 0.303), edge)
		if absi(rib) < 5:
			for side: int in [-1, 1]:
				var y := 1.41 + (2 - absi(rib)) * 0.076
				s.box(root, Vector3(x, y, back + side * 0.15), Vector3(0.121, 0.087, 0.035), dark)
				s.box(root, Vector3(x, y + 0.052, back + side * 0.181), Vector3(0.119, 0.075, 0.038), edge)
	for side: int in [-1, 1]:
		var x := w * 0.361 * side
		s.box(root, Vector3(x, 0.883, -0.041), Vector3(w * 0.121, 0.348, d * 0.708), stone)
		s.box(root, Vector3(x, 1.081, -0.078), Vector3(w * 0.156, 0.081, d * 0.701), edge)
		s.box(root, Vector3(x, 1.124, 0.219), Vector3(0.15, 0.009, 0.156), "97aaa4:gloss")
		for j: int in 4:
			s.box(root, Vector3(x + (j - 1.5) * 0.034, 1.124, 0.325), Vector3(0.024, 0.008, 0.081 - absf(j - 1.5) * 0.023), "96a9a3:gloss")
	if not cushion.is_empty():
		# Fitted seat pad with piping and a row of short tassels down the front edge.
		s.box(root, Vector3(0, 0.765, d * 0.072), Vector3(w * 0.58, 0.091, d * 0.56), cushion)
		s.box(root, Vector3(0, 0.797, d * 0.355), Vector3(w * 0.56, 0.022, 0.021), "d7aa59")
		for i: int in range(-3, 4):
			var x := w * 0.081 * i
			s.box(root, Vector3(x, 0.719, d * 0.369), Vector3(w * 0.047, 0.13, 0.035), "d99b44" if i % 2 else cushion)
		return
	for j: int in 11:
		var leaf := Vector3(rng_local.randf_range(-0.5, 0.48), 0.732 + j * 0.002, rng_local.randf_range(-0.31, 0.33))
		s.tilted_box(root, leaf, Vector3(0.13, 0.018, 0.071), ["ae4824", "ce8029", "884623"][j % 3], Vector3(0, j * 1.47, 0.12))
	for i: int in 7:
		var sprig := Vector3(-0.72 + i * 0.031, 0.39, 0.54)
		s.tilted_box(root, sprig, Vector3(0.036, 0.24 + 0.11 * sin(i * 2.6), 0.061), "6f813d" if i % 2 else "939549", Vector3(0.31, 0, 0.69 - i * 0.21))


## 锯木架: a saw-horse with a log across it half cut through, the saw left in the cut, sawdust.
func _saw_horse(w: float, d: float) -> void:
	for x: float in [-w*0.3,w*0.3]:
		for side: float in [-1.0,1.0]:
			s.tilted_box(root,Vector3(x,0.32,side*0.12),Vector3(0.08,0.66,0.08),"7a5f43",Vector3(side*0.35,0,0))
	s.box(root,Vector3(0,0.62,0),Vector3(w*0.8,0.08,0.1),"6a5039")
	s.tilted_box(root,Vector3(0,0.78,0),Vector3(w*1.05,0.24,0.24),"8c6e4c",Vector3(0,0.2,0))
	s.box(root,Vector3(w*0.1,0.92,0),Vector3(0.02,0.28,0.5),"9aa0a0")
	s.box(root,Vector3(w*0.1,0.92,0.32),Vector3(0.05,0.08,0.18),"6a4c33")
	s.box(root,Vector3(0,0.012,0.1),Vector3(w*0.6,0.02,d*0.5),"c9ad7c")

## 马鞍: a removed door on trestles, one saddle per blanket colour. Keep each
## blanket's fringes and both stirrups within its share of the blocked box.
func _saddle_board(w: float, d: float, blankets: Array, leather: String) -> void:
	for x: float in [-w*0.37,w*0.37]:
		for side: float in [-1.0,1.0]:
			s.tilted_box(root,Vector3(x,0.4,side*d*0.23),Vector3(0.11,0.85,0.12),"60412b",Vector3(-side*0.29,0,0))
		s.box(root,Vector3(x,0.36,0),Vector3(0.081,0.1,d*0.57),"956236")
	for plank: int in 3:
		s.box(root,Vector3(0,0.83,(plank-1)*d*0.18),Vector3(w*0.995,0.095,d*0.177),"986234" if plank%2 else "ab7643")
	var saved := s.frame
	var spacing := w/blankets.size()
	for i: int in blankets.size():
		var at := Vector3((i+0.5)*spacing-w/2,0.875,0)
		s.frame = saved*Transform3D(Basis.from_scale(Vector3(minf(1.32,spacing),1,d)),at)
		_show_saddle(String(blankets[i]),leather)
	s.frame = saved


func _show_saddle(felt: String, leather: String) -> void:
	const BRASS := "e5ab4b:gloss"
	var seat := _shade(leather,-0.14,"")
	s.box(root,Vector3(0,0.05,0),Vector3(0.9,0.1,0.64),felt)
	s.box(root,Vector3(0,0.14,0),Vector3(0.73,0.105,0.43),leather)
	s.box(root,Vector3(0,0.21,0),Vector3(0.48,0.062,0.346),seat)
	for x: float in [-0.39,0.39]:
		s.box(root,Vector3(x,0.104,0),Vector3(0.04,0.024,0.685),"ffd274")
	for side: float in [-1.0,1.0]:
		# High pommel, lower cantle, both capped in brass.
		var height := 0.48 if side<0.0 else 0.385
		var lift := (height-0.17)/3.0
		for step: int in 3:
			var end := Vector3(side*(0.266+step*0.029),0.17+lift*(step+0.5),0)
			s.box(root,end,Vector3(0.104,lift,0.45-step*0.08),leather if step%2 else seat)
		s.box(root,Vector3(side*0.324,height,0),Vector3(0.12,0.044,0.255),BRASS)
		# The felt falls over both edges. Leave the gold diamonds clear of the leathers.
		s.box(root,Vector3(0,-0.115,side*0.316),Vector3(0.9,0.41,0.076),felt)
		s.box(root,Vector3(0,-0.273,side*0.316),Vector3(0.92,0.04,0.093),"ffd274")
		for x: float in [-0.39,0.39]:
			s.box(root,Vector3(x,-0.076,side*0.316),Vector3(0.04,0.365,0.093),"ffd274")
			var knot := Vector3(x*0.573,-0.105,side*0.357)
			s.tilted_box(root,knot,Vector3(0.129,0.129,0.023),"ffd274",Vector3(0,0,PI/4))
			s.box(root,knot+Vector3.BACK*side*0.017,Vector3(0.062,0.062,0.025),leather)
		for i: int in 6:
			s.box(root,Vector3(-0.375+0.15*i,-0.36,side*0.315),Vector3(0.055,0.11,0.056),"be8546" if i%2 else felt)
		var gear := Vector3(-0.04,0,side*0.397)
		s.box(root,gear+Vector3(0,0.105,-side*0.11),Vector3(0.085,0.056,0.28),"3c2118")
		s.box(root,gear-Vector3.UP*0.126,Vector3(0.085,0.49,0.061),"3c2118")
		s.box(root,gear-Vector3.UP*0.091,Vector3(0.108,0.074,0.083),BRASS)
		for edge: float in [-1.0,1.0]:
			s.tilted_box(root,gear+Vector3(edge*0.065,-0.449,0),Vector3(0.044,0.207,0.052),BRASS,Vector3(0,0,edge*0.5))
		s.box(root,gear-Vector3.UP*0.545,Vector3(0.265,0.05,0.119),BRASS)
	# Reins loop over the pommel and hang loose beneath the board.
	s.box(root,Vector3(-0.325,0.425,0),Vector3(0.064,0.041,0.422),"472519")
	for side: float in [-1.0,1.0]:
		s.tilted_box(root,Vector3(-0.325,0.26,side*0.303),Vector3(0.048,0.414,0.045),"472519",Vector3(-side*0.537,0,0))
		s.box(root,Vector3(-0.325,-0.17,side*0.411),Vector3(0.048,0.514,0.045),"472519")
		s.box(root,Vector3(-0.325,-0.231,side*0.411),Vector3(0.06,0.065,0.064),BRASS)
	s.box(root,Vector3(-0.325,-0.43,0),Vector3(0.048,0.044,0.856),"472519")

## Ink on silk. The same vermilion seal binds together a flowering branch,
## columns of brush marks and three washes of successively nearer peaks.
func _ink_wash(w: float, data: Dictionary) -> void:
	var ink := Color(String(data["ink"]))
	var stroke := ink.to_html(false)
	var pale := ink.lerp(Color("ddd3af"),0.52).to_html(false)
	s.box(root,Vector3(-0.3*w,1.58,0.11),Vector3(0.12,0.14,0.01),"b43428")
	if data.has("reeds"):
		# Reflections in the marsh and brush-white plumes leaning in the wind.
		for i: int in 5:
			var x := w * (0.072 if i % 2 else -0.043)
			s.box(root, Vector3(x, 1.61 + 0.058 * i, 0.071), Vector3(w * (0.58 - 0.063 * i), 0.035, 0.01), pale)
		for i: int in 7:
			var foot := Vector3((i - 3.75) * w * 0.072, 1.64, 0.083 + i * 0.004)
			var rise := 0.62 + 0.13 * cos(1.87 * i) + 0.12 * sin(0.57 * i)
			var tip := Vector3(w * (0.056 + 0.033 * sin(i * 1.6)), rise, 0)
			s.tilted_box(root, foot + tip * 0.5, Vector3(0.021, tip.length(), 0.007), stroke, Vector3(0, 0, -atan2(tip.x, rise)))
			for j: int in 4:
				var fluff := foot + tip + Vector3(w * 0.019 * j, 0.042 * j, 0.01)
				s.box(root, fluff, Vector3(0.092, 0.06 if j == 3 else 0.094, 0.008), String(data["reeds"]))
	elif data.get("birds",false):
		for i: int in 8:
			var branch := Vector3((i-3.5)*w*0.082,1.75+i*0.084+0.06*sin(i*1.9),0.082)
			s.tilted_box(root,branch,Vector3(w*0.15,0.078-i*0.006,0.016),stroke,Vector3(0,0,0.61))
			if i%2:
				s.tilted_box(root,branch+Vector3(-0.065,0.19,0.014),Vector3(0.024,0.48,0.012),stroke,Vector3(0,0,0.32))
				for j: int in 3:
					s.box(root,branch+Vector3(-0.09+j*0.043,0.33+0.07*sin(j*2.4),0.023),Vector3(0.08,0.08,0.01),String(data.get("bloom","bc4141")))
		s.tilted_box(root,Vector3(0,2.19,0.12),Vector3(0.37,0.12,0.02),stroke,Vector3(0,0,0.52))
		s.box(root,Vector3(0.13,2.31,0.13),Vector3(0.14,0.13,0.01),stroke)
	elif data.get("calligraphy",false):
		var vary := Shapes.spot_rng(root.position,52)
		for col: int in 3:
			for row: int in (3 if col==0 else 4):
				var at := Vector3((col-1)*w*0.22,2.68-row*0.31,0.08)
				for i: int in 4:
					var pen := at+Vector3(vary.randf_range(-0.072,0.072),vary.randf_range(-0.06,0.06),i*0.008)
					var tilt := vary.randf_range(-0.55,0.52)+(0.0 if i%2 else PI*0.5)
					s.tilted_box(root,pen,Vector3(0.03+i*0.008,vary.randf_range(0.08,0.21),0.008),stroke,Vector3(0,0,tilt))
	else:
		s.box(root,Vector3(0.19*w,2.61,0.071),Vector3(0.21,0.21,0.012),"b74927")
		for layer: int in 3:
			var wash := ink.lerp(Color("ddd3af"),0.56-0.25*layer).to_html(false)
			var base := 1.53+0.21*(2-layer)
			for i: int in 26:
				var ridge := absf(cos(i*0.18+layer*1.3))+0.26*sin(i*0.63)
				var high := 0.067+(0.51-0.14*layer)*ridge
				if high<=0.02:
					continue
				s.box(root,Vector3((i-12.5)*w*0.028,base+high/2,0.08+0.012*layer),Vector3(w*0.028,high,0.011),wash)
		for i: int in 3:
			s.box(root,Vector3(w*(0.24-0.10*i),1.68+i*0.21,0.12),Vector3(w*0.23,0.037,0.01),pale)

## 壁炉: a soot-black fireback, the two jambs corbelled in under the mantel,
## a stepped throat and flue. The fire and its light still belong to the hearth.
func _chimney(w: float, d: float, stone: Array) -> void:
	s.box(root,Vector3(0,0.72,-d*0.4),Vector3(w*0.96,1.44,d*0.2),"322629")
	s.box(root,Vector3(0,0.055,0),Vector3(w,0.11,d),"494044")
	for side: float in [-1.0,1.0]:
		for row: int in 6:
			var span := 0.15+0.04*maxi(row-3,0)
			var block := String(stone[(row+int(side)+1)%stone.size()])
			s.box(root,Vector3(side*w*(0.49-span/2),0.22+row*0.22,d*0.07),Vector3(w*span,0.21,d*0.76),block)
	s.box(root,Vector3(0,1.51,0),Vector3(w,0.18,d),"967057")
	s.box(root,Vector3(0,1.65,0),Vector3(w*0.95,0.11,d*0.96),"473435")
	for row: int in 7:
		var span := w*maxf(0.45,0.89-0.12*row)
		var depth := d*maxf(0.45,0.8-0.1*row)
		var split := 0.34 if row%2 else 0.66
		var at := Vector3(0,1.81+0.21*row,(depth-d)*0.5)
		s.box(root,at+Vector3.LEFT*span*(1.0-split)/2,Vector3(span*split-0.01,0.205,depth),String(stone[row%stone.size()]))
		s.box(root,at+Vector3.RIGHT*span*split/2,Vector3(span*(1.0-split)-0.01,0.205,depth),String(stone[(row+1)%stone.size()]))
	s.box(root,Vector3(0,3.23,-d*0.275),Vector3(w*0.52,0.12,d*0.55),"463b38")

## 半成品。一半莲瓣还只划了线，靠近手边的几瓣已经凿出高低。
func _masons_bench(w: float, d: float) -> void:
	var span := minf(w * 0.76, d * 0.44)
	var block := Vector3(0, 1.11, -d * 0.15)
	s.box(root, block, Vector3(span, 0.23, span), "77817a")
	s.box(root, block + Vector3.UP * 0.12, Vector3(span * 0.94, 0.044, span * 0.94), "abb09e")
	for i: int in 8:
		var a := i * TAU / 8.0
		var at := block + Vector3(sin(a) * span * 0.27, 0.148, cos(a) * span * 0.27)
		var height := 0.078 if i < 3 or i > 6 else 0.012
		s.tilted_box(root, at + Vector3.UP * (height * 0.5 - 0.005), Vector3(span * 0.125, height, span * 0.23), "c3cab7" if height > 0.02 else "6c776e", Vector3(0, a, 0))
	s.box(root, block + Vector3.UP * 0.18, Vector3(span * 0.19, 0.083, span * 0.19), "dae0c9")
	# A boxwood mallet and two flat chisels, steel tips facing away from the hand.
	var hammer := Vector3(-0.16 * w, 1.107, d * 0.21)
	s.box(root, hammer, Vector3(w * 0.37, 0.22, 0.212), "9e622d")
	s.box(root, hammer + Vector3(0, 0, d * 0.13), Vector3(0.08, 0.084, d * 0.25), "d79245")
	for i: int in 2:
		var p := Vector3(w * (0.17 + i * 0.115), 1.033, d * (0.22 + i * 0.05))
		s.box(root, p, Vector3(0.075, 0.075, d * 0.18), "444748")
		s.box(root, p + Vector3.FORWARD * d * 0.11, Vector3(0.099, 0.053, d * 0.044), "c1d3d3:gloss")
	for i: int in 9:
		var x := (0.397 + 0.024 * sin(i * 2.7)) * w
		s.box(root, Vector3(x, 1.018, d * (-0.32 + i * 0.048)), Vector3(0.075, 0.045, 0.046 + 0.02 * cos(i * 4.1)), "c9c5ae")

## A square ash bed with stones bonded across the corners and brass staples on the cap.
func _hewn_hearth(w: float, d: float, stone: Array) -> void:
	s.box(root, Vector3(0, 0.054, 0), Vector3(w * 0.95, 0.108, d * 0.95), "3d3631")
	for row: int in 3:
		var y := 0.19 + row * 0.16
		for i: int in 4:
			var axis := Vector3.RIGHT if i % 2 == 0 else Vector3.BACK
			var normal := Vector3.BACK if i % 2 == 0 else Vector3.RIGHT
			var across := w if i % 2 == 0 else d
			var depth := d if i % 2 == 0 else w
			var reaches_edge := i % 2 == row % 2
			var span := across * (0.96 if reaches_edge else 0.68)
			var centre := normal * depth * (0.41 if i < 2 else -0.41) + Vector3.UP * y
			for k: int in 3:
				var p := centre + axis * (k - 1) * span / 3
				var size := normal * depth * 0.138 + axis * (span / 3 - 0.016) + Vector3.UP * 0.156
				s.box(root, p, size, String(stone[(k + i + row) % stone.size()]))
			if row == 2:
				for side: float in [-1, 1]:
					var p := centre + axis * span * side / 6
					s.box(root, p + Vector3.UP * 0.084, normal * 0.062 + axis * 0.18 + Vector3.UP * 0.026, "c58a47:gloss")
	for i: int in 5:
		var p := Vector3(0, 0.255 + i * 0.058, 0)
		s.tilted_box(root, p, Vector3(w * 0.54, 0.132, 0.16), "441f16" if i % 2 else "782d16", Vector3(0, 1.43 * i, 0))

## The lacquer roller carries a sunset landscape. Distant ridges rise
## behind a strip of water. The last three columns leave room for the seal.
func _evening_peaks(w: float) -> void:
	for side: int in [-1, 1]:
		s.box(root, Vector3(side*w*0.426, 2.15, 0.051), Vector3(w*0.077, 1.682, 0.023), "274946")
		for y: float in [1.27, 3.03]:
			s.box(root, Vector3(side*w*0.49, y, 0.04), Vector3(0.11, 0.111, 0.111), "c89241")
		for i: int in 9:
			s.box(root, Vector3(side*w*0.427, 1.45+i*0.178, 0.067), Vector3(w*0.032, 0.053, 0.012), "b59c58")
	var sun := Vector3(-0.177*w, 2.522, 0.076)
	s.box(root, sun, Vector3(0.279, 0.196, 0.02), "d35d2e")
	s.box(root, sun, Vector3(0.192, 0.273, 0.017), "d35d2e")
	for i: int in 25:
		var x := (0.1-i*0.018)*w
		var h := snappedf(0.49+0.21*sin(i*0.441)+0.113*cos(i*0.86), 0.063)
		s.box(root, Vector3(x, 1.76+h*0.5, 0.095), Vector3(w*0.0181, h, 0.012), "7f9d8e")
		h = snappedf(0.31+0.198*cos(i*0.285)+0.091*sin(i*1.12), 0.056)
		s.box(root, Vector3(x, 1.7+h*0.5, 0.113), Vector3(w*0.0182, h, 0.014), "35574d")
	for i: int in 6:
		s.box(root, Vector3(w*(-0.17+0.132*cos(i*3.5)), 1.672-0.036*i, 0.09), Vector3(0.31+sin(i)*0.12, 0.022, 0.011), "af885a")
	for col: int in 3:
		var x := (0.314-0.067*col)*w
		for row: int in (7 if col == 0 else 5):
			var at := Vector3(x, 2.735-row*0.173, 0.078)
			s.box(root, at, Vector3(0.132, 0.027, 0.012), "483328")
			s.box(root, at+Vector3(sin(row+col)*0.033, -0.018, 0), Vector3(0.031, 0.128, 0.014), "342825")
			s.box(root, at+Vector3(0, -0.055, 0), Vector3(0.094, 0.024, 0.012), "473625")
	s.box(root, Vector3(0.18*w, 1.675, 0.078), Vector3(0.118, 0.139, 0.018), "b73324")


## An iron pot with a stepped belly, two ears and an open broth.
func _stew() -> void:
	for side: float in [-1.0, 1.0]:
		s.box(root, Vector3(side * 0.3, 0.487, 0), Vector3(0.079, 0.11, 1.39), "433b37")
		s.box(root, Vector3(side * 0.505, 0.844, 0), Vector3(0.19, 0.08, 0.17), "6e6661:gloss")
	s.box(root, Vector3(0, 0.603, 0), Vector3(0.7, 0.124, 0.65), "381f1c")
	s.box(root, Vector3(0, 0.754, 0), Vector3(0.84, 0.19, 0.79), "262834")
	s.box(root, Vector3(0, 0.865, 0), Vector3(0.902, 0.042, 0.84), "70625a:gloss")
	s.box(root, Vector3(0, 0.897, 0), Vector3(0.764, 0.027, 0.702), "b96928:gloss")
	for i: int in 11:
		var p := Vector3(0.25 * sin(i * 2.1), 0.912, 0.25 * cos(i * 2.8))
		s.box(root, p, Vector3(0.098, 0.045, 0.085), ["e4bf78", "829448", "d78232"][i % 3])
	if ambience != null:
		ambience.smoke(root, Vector3(0, 0.97, 0), "ffedcf", 7, 0.261)

## 石炉: a hearth of stacked stones with the fire in it (`fire`: "low" a few embers and a weak
## flame, "high" a blaze that lights the room 像白天似的, "none" cold ash and charred sticks).
## `pot`: true for a kettle, "stew" for an open iron pot, "vinegar_fish" for 西湖醋鱼.
func _hearth(w: float, d: float, look: Dictionary) -> void:
	var stone: Array = look.get("colors",["6f6a5e","7c766a","666257","88816f"])
	var chimney: bool = look.get("chimney",false)
	var courses: bool = look.get("courses", false)
	if chimney:
		_chimney(w,d,stone)
	elif courses:
		_hewn_hearth(w, d, stone)
	else:
		var ring: int = maxi(8,roundi((w+d)*3.0))
		for i: int in ring:
			var a: float = i*TAU/ring
			for course: int in 2:
				s.shard(root,Vector3(cos(a)*w*0.4,0.14+course*0.24,sin(a)*d*0.4),Vector3(0.3,0.26,0.26),String(stone[(i+course)%stone.size()]),i+course,a)
		s.box(root,Vector3(0,0.05,0),Vector3(w*0.62,0.08,d*0.62),"2e2925")
	var high: bool = String(look.get("fire","low"))=="high"
	var cold: bool = String(look.get("fire","low"))=="none"
	for stick: int in 4:
		s.tilted_box(root,Vector3(0,0.16,0),Vector3(0.09,0.09,w*0.5),"2a2420" if cold else "4a3626",Vector3(0.3,stick*PI/4,0))
	if cold:
		s.box(root,Vector3(0,0.1,0),Vector3(w*0.45,0.05,d*0.45),"8e8a84")
		return
	for ember: int in 7:
		s.box(root,Vector3(sin(ember*2.3)*w*0.18,0.12,cos(ember*1.7)*d*0.18),Vector3(0.1,0.05,0.1),"e2703a:glow" if ember%2 else "b8452a:glow")
	var flames := Node3D.new()
	flames.position = Vector3(0,0.16,0)
	var pot: Variant = look.get("pot",false)
	var fish: bool = pot is String and pot == "vinegar_fish"
	var stew: bool = pot is String and pot == "stew"
	if courses:
		flames.position.y = 0.37
		flames.scale = Vector3(2.53, 1.62, 2.19)
	elif stew:
		flames.scale = Vector3(1.52, 1.38, 1.5)
	elif chimney:
		flames.scale = Vector3(1.6,2.1 if not high else 1.0,1.0)
		flames.position.z = d*0.17
	elif fish:
		# Spread the flame under the iron bath. Its highest flicker just meets the bottom.
		flames.scale = Vector3(1.7,0.58 if high else 1.0,1.25)
	root.add_child(flames)
	for tongue: int in 7 if high else 3:
		var a: float = tongue*1.7
		var flame := Node3D.new()
		flame.position = Vector3(cos(a)*0.12,0,sin(a)*0.12)
		flames.add_child(flame)
		var tall: float = (0.75-tongue*0.06) if high else (0.26-tongue*0.04)
		s.box(flame,Vector3(0,tall/2,0),Vector3(0.14,tall,0.14),"ffb858:glow" if tongue%2 else "ffd88a:glow")
		if ambience != null:
			ambience.flame(flame)
	var light := OmniLight3D.new()
	light.position = Vector3(0,0.9,0)
	light.light_color = Color("ffa860")
	light.omni_range = 9.0 if high else 3.5
	light.set_meta("day_energy",1.6 if high else 0.35)
	light.set_meta("night_energy",3.0 if high else 0.9)
	light.set_meta("flicker",0.16 if high else 0.25)
	if chimney:
		# Cast the shadows from just inside the mouth, clear of the masonry.
		light.position = Vector3(0,0.85,d*0.44)
		light.light_color = Color("ff9e47")
		light.omni_range = 13.0
		light.set_meta("day_energy",3.4)
		light.set_meta("night_energy",3.4)
	root.add_child(light)
	if look.get("spit", false):
		var spit := preload("res://presentation/voxel/props/voxel_roasting_spit.gd").new()
		root.add_child(spit)
		spit.build(s, w, ambience)
	elif fish:
		_vinegar_fish(w,d)
	elif stew:
		_stew()
	elif pot:
		for leg: int in 3:
			var a: float = leg*TAU/3.0
			s.tilted_box(root,Vector3(cos(a)*w*0.34,0.55,sin(a)*d*0.34),Vector3(0.05,1.0,0.05),"3d3530",Vector3(-sin(a)*0.3,0,cos(a)*0.3))
		s.box(root,Vector3(0,0.62,0),Vector3(0.46,0.34,0.46),"2f2b28")
		s.box(root,Vector3(0,0.8,0),Vector3(0.5,0.04,0.5),"3a3632")
		if ambience != null:
			ambience.smoke(root,Vector3(0,0.9,0),"d8d4c8",4,0.18)
	for ash: int in 3:
		s.box(root,Vector3(w*0.45+ash*0.08,0.015,-d*0.2+ash*0.17),Vector3(0.16,0.02,0.12),"8a857c")
	if ambience != null and high and not chimney and not fish:
		ambience.smoke(root,Vector3(0,1.4,0),"8d877c",5,0.26)

## A whole carp kept hot in a blue-rimmed porcelain dish above the coals.
func _vinegar_fish(w: float, d: float) -> void:
	var span := minf(w*0.5,d)
	var bath := Node3D.new()
	bath.position.y = 0.71
	bath.scale = Vector3.ONE*span
	root.add_child(bath)
	if s.merged.has(root):
		s.merge(bath,s.merged[root])
	for side: float in [-1.0,1.0]:
		s.box(root,Vector3(side*span*0.48,0.59,0),Vector3(span*0.09,0.25,d*0.79),"393535")
		for end: float in [-1.0,1.0]:
			s.box(bath,Vector3(side*0.89,0.15,end*0.115),Vector3(0.18,0.06,0.05),"3a3032")
		s.box(bath,Vector3(side*0.97,0.15,0),Vector3(0.06,0.08,0.28),"856040")
	# Stepped oval sections leave a fine cobalt line inside the white lip.
	_platter(bath,0.00,0.10,1.44,0.74,"342c2b")
	_platter(bath,0.10,0.08,1.76,0.97,"484145")
	_platter(bath,0.18,0.07,1.67,0.89,"f4edda")
	_platter(bath,0.25,0.01,1.57,0.79,"357489")
	_platter(bath,0.26,0.01,1.51,0.73,"fff1d3")
	_platter(bath,0.27,0.02,1.37,0.61,"8b3113:gloss")
	# The forked tail and paired fins stand out against the dark sauce.
	for side: float in [-1.0,1.0]:
		s.tilted_box(bath,Vector3(-0.53,0.335,side*0.089),Vector3(0.31,0.08,0.105),"d27328",Vector3(0,side*0.60,0))
		s.tilted_box(bath,Vector3(0.16,0.34,side*0.202),Vector3(0.22,0.055,0.105),"ef9840",Vector3(0,side*0.4,0))
	s.box(bath,Vector3(-0.31,0.356,0),Vector3(0.28,0.134,0.205),"c46121")
	s.box(bath,Vector3(0,0.37,0),Vector3(0.60,0.16,0.36),"e99b43")
	s.box(bath,Vector3(0.44,0.359,0),Vector3(0.28,0.138,0.27),"bc541b")
	s.box(bath,Vector3(0.61,0.334,0),Vector3(0.06,0.09,0.155),"da7029")
	s.box(bath,Vector3(0.482,0.44,0.058),Vector3(0.085,0.024,0.085),"fff0af")
	s.box(bath,Vector3(0.482,0.46,0.058),Vector3(0.050,0.018,0.050),"301e17")
	# Scored skin, amber glaze, fresh scallion and ginger slivers.
	for i: int in 4:
		s.box(bath,Vector3(-0.225+0.15*i,0.461,0),Vector3(0.131,0.022,0.328),"cb5716:gloss")
		s.box(bath,Vector3(-0.209+0.15*i,0.475,-0.127),Vector3(0.077,0.007,0.024),"ffcd78")
	for i: int in 5:
		s.tilted_box(bath,Vector3(0.094*(i-2),0.488,0.037*sin(i*2.0)),Vector3(0.043,0.031,0.237),
			"84bf43" if i%2 else "ffe398",Vector3(0,-0.52+0.8*(i%2),0))
	if ambience != null:
		Tableware.steam(bath,Vector3(-0.14,0.49,-0.04),0.84,1.28)


func _platter(bath: Node3D, base: float, thick: float, length: float, depth: float, tone: String) -> void:
	s.box(bath,Vector3.UP*(base+thick*0.5),Vector3(length*0.66,thick,depth),tone)
	for side: float in [-1.0,1.0]:
		s.box(bath,Vector3(side*length*0.38,base+thick*0.5,0),Vector3(length*0.1,thick,depth*0.81),tone)
		s.box(bath,Vector3(side*length*0.465,base+thick*0.5,0),Vector3(length*0.07,thick,depth*0.51),tone)


## 石床: a platform of dressed stone, a mat of straw on it (`mat` false: bare and dusty).
func _stone_bed(w: float, d: float, look: Dictionary) -> void:
	var stone: Array = look.get("colors",["7a7668","857f70","6e6b5f"])
	s.box(root,Vector3(0,0.24,0),Vector3(w,0.48,d),String(stone[0]))
	for block: int in maxi(2,roundi(w/0.7)):
		var x: float = -w/2+(block+0.5)*w/maxi(2,roundi(w/0.7))
		s.box(root,Vector3(x,0.24,d/2+0.01),Vector3(w/maxi(2,roundi(w/0.7))-0.04,0.42,0.03),String(stone[1+block%2]))
	s.box(root,Vector3(0,0.5,0),Vector3(w-0.06,0.05,d-0.06),String(stone[1]))
	if look.get("mat",true):
		s.box(root,Vector3(0,0.54,0),Vector3(w*0.84,0.04,d*0.8),"a4936a")
		s.box(root,Vector3(-w*0.34,0.6,0),Vector3(w*0.14,0.1,d*0.6),"8a7a58")
	else:
		for i: int in 6:
			s.box(root,Vector3(sin(i*2.1)*w*0.35,0.53,cos(i*1.3)*d*0.3),Vector3(0.2,0.012,0.14),"9a968a")

## 石椅: a seat cut from one stone, a slab for its back (`back` false: a block to sit on).
func _stone_seat(w: float, d: float, look: Dictionary) -> void:
	var stone: Array = look.get("colors",["7d7a6c","878274","716e62"])
	s.shard(root,Vector3(0,0.22,0),Vector3(w*0.82,0.44,d*0.72),String(stone[0]),int(look.get("seed",1)))
	s.box(root,Vector3(0,0.46,0.02),Vector3(w*0.76,0.06,d*0.64),String(stone[1]))
	if look.get("back",true):
		s.box(root,Vector3(0,0.92,-d*0.3),Vector3(w*0.8,0.9,0.14),String(stone[2]))
		s.box(root,Vector3(0,1.39,-d*0.3),Vector3(w*0.9,0.08,0.18),String(stone[1]))

## A vase with a spray of flowers standing at `at` (its foot): white jade (`vase`) holding peonies,
## chrysanthemums or 琼花 (`flowers`, a few colours).
func _vase(at: Vector3, vase: String, flowers: Array, tall: float = 0.42) -> void:
	s.box(root,at+Vector3(0,tall*0.3,0),Vector3(0.2,tall*0.6,0.2),vase)
	s.box(root,at+Vector3(0,tall*0.72,0),Vector3(0.12,tall*0.3,0.12),vase)
	s.box(root,at+Vector3(0,tall*0.9,0),Vector3(0.16,0.04,0.16),vase)
	for i: int in 5:
		var a: float = i*TAU/5.0
		var bloom := at+Vector3(cos(a)*0.14,tall+0.12+0.08*(i%2),sin(a)*0.12)
		s.box(root,bloom-Vector3(0,0.08,0),Vector3(0.03,0.16,0.03),"5a7a3a")
		s.box(root,bloom,Vector3(0.13,0.1,0.13),String(flowers[i%flowers.size()]))
	s.box(root,at+Vector3(0,tall+0.26,0),Vector3(0.12,0.1,0.12),String(flowers[0]))

## 大圆桌 (eat1.c, eat2.c): a round top of carved wood under its silk cloth (`cloth`, `border`),
## `seats` chairs round it turned to the middle (cane seats: `cane`), and on it `set`: "feast"
## (purple jade plates, porcelain bowls, gold chopsticks) or "meal" (bowls and a pot).
func _round_table(w: float, d: float, look: Dictionary) -> void:
	if look.has("banquet"):
		_lacquer_table(minf(w, d), look)
		return
	var wood: Array = look.get("colors",["8a5a3a","9a6640","7a4e32"])
	var r: float = minf(w,d)*0.31
	var top: float = 0.82
	s.box(root,Vector3(0,top*0.5,0),Vector3(0.3,top,0.3),String(wood[2]))
	s.box(root,Vector3(0,0.06,0),Vector3(r,0.12,r),String(wood[2]))
	for turn: float in [0.0,PI/4]:
		s.tilted_box(root,Vector3(0,top,0),Vector3(r*1.84,0.1,r*0.78),String(wood[0]),Vector3(0,turn,0))
		s.tilted_box(root,Vector3(0,top,0),Vector3(r*0.78,0.1,r*1.84),String(wood[0]),Vector3(0,turn,0))
	if look.has("cloth"):
		var cloth: String = String(look["cloth"])
		for turn: float in [0.0,PI/4]:
			s.tilted_box(root,Vector3(0,top+0.065,0),Vector3(r*1.7,0.03,r*0.72),cloth,Vector3(0,turn,0))
			s.tilted_box(root,Vector3(0,top+0.065,0),Vector3(r*0.72,0.03,r*1.7),cloth,Vector3(0,turn,0))
		for i: int in 8:
			var a: float = i*TAU/8.0+PI/8
			s.tilted_box(root,Vector3(cos(a)*r*0.92,top-0.06,sin(a)*r*0.92),Vector3(0.05,0.2,r*0.72),String(look.get("border","c9a24a")),Vector3(0,-a,0))
	var seats: int = int(look.get("seats",8))
	for i: int in seats:
		var a: float = i*TAU/seats
		var seat := Node3D.new()
		seat.position = Vector3(cos(a)*(r+0.42),0,sin(a)*(r+0.42))
		seat.rotation.y = -a-PI/2
		root.add_child(seat)
		if s.merged.has(root):
			s.merge(seat,s.merged[root])
		s.box(seat,Vector3(0,0.45,0),Vector3(0.42,0.08,0.4),String(look.get("cane",wood[1])))
		for x: float in [-0.16,0.16]:
			s.box(seat,Vector3(x,0.22,0.12),Vector3(0.06,0.44,0.06),String(wood[2]))
			s.box(seat,Vector3(x,0.62,-0.17),Vector3(0.06,0.82,0.06),String(wood[2]))
		s.box(seat,Vector3(0,0.86,-0.17),Vector3(0.4,0.12,0.05),String(wood[1]))
	var places: int = maxi(4,seats/2)
	var feast: bool = String(look.get("set","meal"))=="feast"
	for i: int in places:
		var a: float = i*TAU/places
		var at := Vector3(cos(a)*r*0.7,top+0.09,sin(a)*r*0.7)
		if feast:
			s.box(root,at,Vector3(0.24,0.025,0.24),"7a5a8a")
			s.box(root,at+Vector3(0,0.05,0),Vector3(0.13,0.07,0.13),"eeece6")
			s.tilted_box(root,at+Vector3(0.12,0.03,0),Vector3(0.02,0.015,0.24),"d8b04a",Vector3(0,a,0))
		else:
			s.box(root,at+Vector3(0,0.04,0),Vector3(0.14,0.08,0.14),"e2dccb")
	if feast:
		for i: int in 3:
			var a: float = i*TAU/3.0
			s.box(root,Vector3(cos(a)*r*0.28,top+0.12,sin(a)*r*0.28),Vector3(0.3,0.06,0.3),["eeece6","d8c8a8","c8d8d0"][i])
			s.box(root,Vector3(cos(a)*r*0.28,top+0.17,sin(a)*r*0.28),Vector3(0.18,0.06,0.18),["c84a2a","8a6a3a","5a8a4a"][i])
	else:
		_teapot(Vector3(0,top+0.07,0),"6c8a80")

## The narrow table by the door still has to fit both stools inside its box.
func _lacquer_table(span: float, look: Dictionary) -> void:
	var diameter := span * 0.60
	var gold := String(look.get("border", "d8a952"))
	var cloth := String(look.get("cloth", "53241d"))
	var timber := "4b211d"
	s.box(root, Vector3(0, 0.40, 0), Vector3(0.24, 0.80, 0.24), timber)
	for y: float in [0.09, 0.69]:
		s.box(root, Vector3.UP * y, Vector3(0.31, 0.04, 0.31), gold)
	for yaw: float in [0.0, PI * 0.5]:
		s.tilted_box(root, Vector3.UP * 0.05, Vector3(diameter * 0.81, 0.10, 0.13), timber, Vector3.UP * yaw)
	_platter(root, 0.76, 0.086, diameter, diameter, timber)
	_platter(root, 0.846, 0.029, diameter, diameter, gold)
	_platter(root, 0.875, 0.025, diameter * 0.93, diameter * 0.93, cloth)
	var count := int(look.get("seats", 4))
	for i: int in count:
		var angle := i * TAU / count
		var feet := Vector3(cos(angle), 0, sin(angle)) * span * 0.40
		_stool(feet, span * 0.19, "9d582b", timber)
		s.box(root, feet + Vector3.UP * 0.559, Vector3(span * 0.17, 0.028, span * 0.17), cloth)
	_banquet(diameter, 0.90, String(look["banquet"]))


## A service scales with its tabletop. The fish uses the same whole carp,
## hot glaze and steam as a meal elsewhere. The other dishes share the
## blue-rimmed china, chopstick rests and gilt chopsticks.
func _banquet(span: float, top: float, course: String) -> void:
	var tray := Node3D.new()
	tray.position.y = top
	tray.scale = Vector3.ONE * span / 1.5
	root.add_child(tray)
	if s.merged.has(root):
		s.merge(tray, s.merged[root])
	if course == "vinegar_fish":
		Dining.fish(s, tray, 0.0)
		return
	for side: float in [-1.0, 1.0]:
		var cup := Vector3(side * 0.494, 0, side * 0.19)
		s.box(tray, cup + Vector3.UP * 0.032, Vector3(0.126, 0.064, 0.126), "306475")
		s.box(tray, cup + Vector3.UP * 0.094, Vector3(0.177, 0.060, 0.177), "f4efd9")
		s.box(tray, cup + Vector3.UP * 0.130, Vector3(0.132, 0.012, 0.132), "bf5d1a:gloss")
		var rest := Vector3(-0.047 * side, 0.022, 0.417 * side)
		s.box(tray, rest, Vector3(0.064, 0.044, 0.145), "83ad97")
		for stick: float in [-0.026, 0.026]:
			s.box(tray, rest + Vector3(side * 0.14, 0.034, stick), Vector3(0.49, 0.024, 0.025), "f0bd5b:gloss")
	match course:
		"snow_cakes":
			# Snow-white squares on a stepped celadon platter, one taken.
			_platter(tray, 0, 0.06, 0.82, 0.62, "29647a")
			_platter(tray, 0.06, 0.023, 0.76, 0.56, "8bc8bc")
			for i: int in 5:
				var cake := Vector3((i % 3 - 1) * 0.201, 0.155, (i / 3 - 0.5) * 0.20)
				s.box(tray, cake, Vector3(0.18, 0.144, 0.17), "ffebc5")
				s.box(tray, cake + Vector3.UP * 0.084, Vector3(0.163, 0.024, 0.152), "fffdf4")
				s.box(tray, cake + Vector3.UP * 0.106, Vector3(0.055, 0.020, 0.047), "c33220")
		"red_wine":
			_platter(tray, 0.0, 0.072, 0.36, 0.36, "41231f")
			_platter(tray, 0.072, 0.33, 0.46, 0.46, "75311b:gloss")
			_platter(tray, 0.402, 0.09, 0.37, 0.37, "984d28")
			_platter(tray, 0.492, 0.065, 0.24, 0.24, "4c221b")
			s.box(tray, Vector3.UP * 0.589, Vector3(0.304, 0.064, 0.304), "cf261e")
			for side: float in [-1.0, 1.0]:
				var patch := Vector3(0, 0.245, side * 0.24)
				s.tilted_box(tray, patch, Vector3(0.214, 0.214, 0.02), "cf261e", Vector3.BACK * PI / 4)
				s.box(tray, patch + Vector3.BACK * side * 0.017, Vector3(0.082, 0.106, 0.014), "fac364")
		"letter":
			# The folded calling card between two cups of wine.
			s.box(tray, Vector3.UP * 0.017, Vector3(0.70, 0.034, 0.46), "ac3722")
			s.box(tray, Vector3.UP * 0.042, Vector3(0.64, 0.016, 0.4), "ffdda0")
			for i: int in 4:
				s.box(tray, Vector3(0.235 - i * 0.094, 0.055, -0.018), Vector3(0.034, 0.01, 0.26 - 0.053 * (i%3)), "392121")
			s.box(tray, Vector3(-0.199, 0.058, 0.088), Vector3(0.10, 0.016, 0.10), "d53722")


## 紫檀雕案 in a row along a wall (latemoon1.c: 东西两面各设著七张): `count` carved tables,
## each with a white jade vase of flowers (`vase`, `flowers`); dark wood (`colors`), gilt `trim`.
func _table_row(w: float, d: float, look: Dictionary) -> void:
	var wood: Array = look.get("colors",["5a2e24","6a3828","4e2820"])
	var count: int = maxi(1,int(look.get("count",3)))
	var step: float = w/count
	for i: int in count:
		var x: float = -w/2+step*(i+0.5)
		var long: float = step-0.18
		s.box(root,Vector3(x,0.9,0),Vector3(long,0.08,d*0.86),String(wood[0]))
		s.box(root,Vector3(x,0.95,0),Vector3(long+0.06,0.04,d*0.92),String(wood[1]))
		for side: float in [-1.0,1.0]:
			s.box(root,Vector3(x+side*(long/2-0.06),0.45,0),Vector3(0.08,0.9,d*0.7),String(wood[2]))
			s.box(root,Vector3(x+side*(long/2-0.06),0.74,0),Vector3(0.1,0.04,d*0.82),String(look.get("trim","b8923e")))
		s.box(root,Vector3(x,0.78,d*0.4),Vector3(long-0.18,0.14,0.03),String(wood[1]))
		s.box(root,Vector3(x,0.78,d*0.42),Vector3(long*0.4,0.05,0.01),String(look.get("trim","b8923e")))
		var flowers: Array = look.get("flowers",["e8a0b4","f2c0cc"])
		var vase := String(look.get("vase","eeece4"))
		if look.get("peonies",false):
			for side: float in [-1.0,1.0]:
				s.tilted_box(root,Vector3(x+side*(long*0.5-0.18),0.65,0),Vector3(0.07,0.44,d*0.5),String(wood[1]),Vector3(0,0,-side*0.72))
			_peony_vase(Vector3(x,0.97,0),vase,flowers)
		else:
			_vase(Vector3(x,0.97,0),vase,flowers)


## Carved stand, stepped shoulders of white jade and a loose spray of peonies.
func _peony_vase(at: Vector3, vase: String, flowers: Array) -> void:
	var vary := Shapes.spot_rng(root.position+at,54)
	for band: Array in [[0.04,0.35,"643826"],[0.105,0.23,"c5d0bc"],[0.204,0.31,vase],[0.334,0.36,vase],[0.437,0.29,vase],[0.53,0.145,"d9e2d4"],[0.594,0.205,vase]]:
		for turn: float in [0.0,PI/4]:
			s.tilted_box(root,at+Vector3.UP*float(band[0]),Vector3(band[1],0.085 if band[0]<0.2 or band[0]>0.5 else 0.143,band[1]),band[2],Vector3(0,turn,0))
	var phase := vary.randf()*TAU
	for i: int in 3:
		var yaw := phase+i*TAU/3
		var lean := 0.17 if i==0 else vary.randf_range(0.49,0.73)
		var stem := Vector3.UP.rotated(Vector3.RIGHT,lean).rotated(Vector3.UP,yaw)*(0.52 if i==0 else 0.41)
		var tip := at+Vector3.UP*0.6+stem
		s.tilted_box(root,tip-stem*0.5,Vector3(0.026,stem.length(),0.026),"4c713a",Vector3(lean,yaw,0))
		for side: float in [-1.0,1.0]:
			var leaf := Vector3(0,0,0.11).rotated(Vector3.UP,yaw+side)
			s.tilted_box(root,tip-stem*0.56+leaf,Vector3(0.088,0.033,0.21),"61833d" if side>0 else "365832",Vector3(-0.38,yaw+side,0.3))
		for petal: int in 5:
			var a := yaw+petal*TAU/5.0
			s.tilted_box(root,tip+Vector3(sin(a),0,cos(a))*0.087,Vector3(0.121,0.122,0.135),flowers[petal%flowers.size()],Vector3(-0.48,a,0))
		s.tilted_box(root,tip+Vector3.UP*0.047,Vector3(0.157,0.15,0.153),flowers[0],Vector3(0.2,yaw,0))

## Chairs in a row (`count`, facing local +z): lacquered (`colors`), a cushion on each
## (`cushion`), a small tea table after every second chair (`tables`).
func _chair_row(w: float, d: float, look: Dictionary) -> void:
	var wood: Array = look.get("colors",["7a2a22","8a3226","6a241e"])
	var count: int = maxi(1,int(look.get("count",2)))
	var tables: bool = look.get("tables",false)
	# A table follows chairs 0, 2, 4… unless that chair is the last.
	var slots: int = count+(count/2 if tables else 0)
	var step: float = w/slots
	var slot: int = 0
	for i: int in count:
		var x: float = -w/2+step*(slot+0.5)
		var seat: float = minf(step*0.85,0.72)
		s.box(root,Vector3(x,0.5,0),Vector3(seat,0.08,d*0.7),String(wood[0]))
		for side: float in [-1.0,1.0]:
			s.box(root,Vector3(x+side*seat*0.4,0.25,d*0.25),Vector3(0.07,0.5,0.07),String(wood[2]))
			s.box(root,Vector3(x+side*seat*0.4,0.62,-d*0.3),Vector3(0.07,1.24,0.07),String(wood[2]))
			s.box(root,Vector3(x+side*seat*0.42,0.74,0),Vector3(0.06,0.06,d*0.6),String(wood[1]))
		s.box(root,Vector3(x,1.2,-d*0.3),Vector3(seat,0.1,0.07),String(wood[1]))
		s.box(root,Vector3(x,0.86,-d*0.31),Vector3(seat*0.5,0.6,0.04),String(wood[1]))
		if look.has("cushion"):
			s.box(root,Vector3(x,0.57,0.02),Vector3(seat*0.82,0.06,d*0.56),String(look["cushion"]))
			s.box(root,Vector3(x,0.82,-d*0.26),Vector3(seat*0.6,0.4,0.05),String(look["cushion"]))
		slot += 1
		if tables and i%2==0 and i<count-1:
			var tx: float = -w/2+step*(slot+0.5)
			s.box(root,Vector3(tx,0.64,-d*0.05),Vector3(step*0.7,0.06,d*0.6),String(wood[1]))
			for side: float in [-1.0,1.0]:
				s.box(root,Vector3(tx+side*step*0.28,0.32,-d*0.05),Vector3(0.06,0.64,d*0.5),String(wood[2]))
			s.box(root,Vector3(tx,0.72,-d*0.05),Vector3(0.1,0.1,0.1),"e2dccb")
			slot += 1

## 高几 / 小几: a small stand (`tall`: a high one) with what it holds (`holds`): "vase" (a vase of
## `flowers`), "ding" (文王鼎, a spoon and an incense box) or "tea"; `plum`: a top shaped like a
## plum blossom (梅花式), five round lobes.
func _side_table(w: float, d: float, look: Dictionary) -> void:
	var wood: Array = look.get("colors",["5a2e24","6a3828","4e2820"])
	var h: float = 1.1 if look.get("tall",false) else 0.62
	var top: float = minf(w,d)*0.8
	if look.get("plum",false):
		for i: int in 5:
			var a: float = i*TAU/5.0
			s.box(root,Vector3(cos(a)*top*0.22,h,sin(a)*top*0.22),Vector3(top*0.5,0.06,top*0.5),String(wood[0]))
	else:
		s.box(root,Vector3(0,h,0),Vector3(top,0.06,top),String(wood[0]))
	s.box(root,Vector3(0,h-0.07,0),Vector3(top*0.86,0.08,top*0.86),String(wood[1]))
	for x: float in [-top*0.36,top*0.36]:
		for z: float in [-top*0.36,top*0.36]:
			s.box(root,Vector3(x,h/2,z),Vector3(0.06,h,0.06),String(wood[2]))
	match String(look.get("holds","vase")):
		"ding":
			s.box(root,Vector3(0,h+0.18,0),Vector3(0.26,0.22,0.26),"6a5a3a")
			for i: int in 3:
				var a: float = i*TAU/3.0
				s.box(root,Vector3(cos(a)*0.09,h+0.06,sin(a)*0.09),Vector3(0.04,0.1,0.04),"5a4a30")
			for side: float in [-1.0,1.0]:
				s.box(root,Vector3(side*0.1,h+0.33,0),Vector3(0.03,0.1,0.08),"6a5a3a")
			s.box(root,Vector3(0.2,h+0.06,0.12),Vector3(0.12,0.08,0.1),"8a3226")
		"tea":
			_teapot(Vector3(0,h+0.03,0),"6c8a80")
		_:
			_vase(Vector3(0,h+0.03,0),String(look.get("vase","eeece4")),look.get("flowers",["e8a0b4"]),0.5 if look.get("tall",false) else 0.36)
