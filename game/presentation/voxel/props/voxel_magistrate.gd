extends RefCounted

## Seated city magistrate in an official's winged cap. The soot-dark
## altar carries two small candles and an incense cup between the fruit.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const BLACK := "211c26"
const GOLD := "d29a48:gloss"
const JADE := "206160"
const VERMILION := "c03826"


static func draw(s: Shapes, root: Node3D, air: VoxelAmbience, w: float, d: float) -> void:
	s.box(root,Vector3(0,0.49,0),Vector3(w-0.14,0.98,d-0.11),"301d19")
	for i: int in 3:
		s.box(root,Vector3(0,1.0+0.076*i,0),Vector3(w+0.06*i,0.08,d+0.056*i),["653d28","b98541","33211e"][i])
	for i: int in 5:
		var x := (i-2)*w*0.193
		s.box(root,Vector3(x,0.53,d/2-0.045),Vector3(w*0.175,0.58,0.064),"693022")
		s.box(root,Vector3(x,0.54,d/2-0.002),Vector3(w*0.152,0.49,0.039),"481b17")
		for j: int in 3:
			s.box(root,Vector3(x,0.54,d/2+0.024),Vector3(0.1+j*0.104,0.308-j*0.104,0.036),"b47a35")
	s.box(root,Vector3(0,1.397,-d*0.15),Vector3(1.63,0.42,1.08),"76281e")
	s.box(root,Vector3(0,2.18,-d*0.414),Vector3(1.85,1.97,0.18),"641f1c")
	s.box(root,Vector3(0,3.187,-d*0.414),Vector3(2.04,0.105,0.24),GOLD)
	var seat := Vector3(0,1.6,-d*0.16)
	s.box(root,seat+Vector3.UP*0.453,Vector3(1.16,0.904,0.72),JADE)
	s.box(root,seat+Vector3(0,0.14,0.205),Vector3(1.41,0.275,0.75),"144341")
	s.box(root,seat+Vector3(0,0.14,0.588),Vector3(1.42,0.078,0.049),GOLD)
	s.box(root,seat+Vector3(0,0.83,0.351),Vector3(0.71,0.148,0.092),"e2b66c")
	for sign_x: float in [-1.0,1.0]:
		var hand := seat+Vector3(sign_x*0.355,0.534,0.521)
		s.box(root,hand,Vector3(0.515,0.457,0.52),JADE)
		s.box(root,hand+Vector3(0,0,0.19),Vector3(0.535,0.466,0.055),GOLD)
		s.box(root,hand+Vector3(-0.21*sign_x,0.05,0.19),Vector3(0.218,0.14,0.15),VERMILION)
		var post := Vector3(0.898*sign_x,2.2,-d*0.407)
		s.box(root,post,Vector3(0.096,2.12,0.23),GOLD)
		s.box(root,post+Vector3(0,1.128,0),Vector3(0.2,0.151,0.24),"fbd477")
	s.tilted_box(root,seat+Vector3(0,0.689,0.743),Vector3(0.17,0.531,0.068),"eed795",Vector3(0.13,0,0))
	_head(s,root,seat+Vector3(0,1.24,0.065))
	for side: float in [-1.0,1.0]:
		var candle := Vector3(side*w*0.425,1.19,d*0.29)
		s.box(root,candle+Vector3.UP*0.12,Vector3(0.233,0.24,0.235),"b4803f")
		s.box(root,candle+Vector3.UP*0.47,Vector3(0.12,0.57,0.12),"cc3220")
		var wick := Node3D.new()
		root.add_child(wick)
		wick.position = candle+Vector3.UP*0.754
		s.box(wick,Vector3.UP*0.06,Vector3(0.081,0.15,0.081),"ffca5a:glow")
		s.box(wick,Vector3.UP*0.15,Vector3(0.045,0.083,0.045),"fff3ad:glow")
		if air != null:
			air.flame(wick)
		var plate := Vector3(w*0.277*side,1.248,d*0.28)
		s.box(root,plate,Vector3(0.554,0.103,0.524),"86ac99:gloss")
		for i: int in 5:
			var p := plate+Vector3((i%2-0.5)*0.214,0.142,(floori(i/2.0)-0.5)*0.218)
			if i==4:
				p = plate+Vector3.UP*0.314
			s.box(root,p,Vector3.ONE*0.202,["d4792e","ffb432","ca4a1f"][i%3])
			s.box(root,p+Vector3.UP*0.104,Vector3(0.061,0.034,0.05),"5c6429")
	var cup := Vector3(0,1.302,d*0.426)
	s.box(root,cup,Vector3(0.53,0.22,0.302),"815638:gloss")
	s.box(root,cup+Vector3.UP*0.106,Vector3(0.596,0.04,0.336),GOLD)
	for i: int in 3:
		var tip := cup+Vector3((i-1)*0.073,0.493-i*0.03,0)
		s.box(root,tip-Vector3.UP*0.19,Vector3(0.024,0.38,0.024),"9c432e")
		s.box(root,tip,Vector3.ONE*0.031,"ff8537:glow")
	if air != null:
		air.smoke(root,cup+Vector3.UP*0.54,"dfceae",5,0.065)


static func _head(s: Shapes, root: Node3D, head: Vector3) -> void:
	s.box(root,head,Vector3(0.65,0.649,0.6),VERMILION)
	s.box(root,head+Vector3(0,-0.026,0.319),Vector3(0.086,0.111,0.085),"eb6440")
	for side: float in [-1.0,1.0]:
		var eye := head+Vector3(0.15*side,0.038,0.315)
		s.box(root,eye,Vector3(0.134,0.041,0.054),"f9d199")
		s.box(root,eye+Vector3(0,0,0.028),Vector3(0.054,0.056,0.026),BLACK)
		s.tilted_box(root,eye+Vector3.UP*0.094,Vector3(0.213,0.066,0.063),BLACK,Vector3(0,0,side*0.266))
		s.tilted_box(root,eye+Vector3(-side*0.039,-0.181,0.028),Vector3(0.255,0.093,0.08),BLACK,Vector3(0,0,-side*0.24))
		s.box(root,head+Vector3(side*0.332,0,0),Vector3(0.08,0.492,0.4),BLACK)
		s.box(root,head+Vector3(side*0.554,0.407,-0.133),Vector3(0.468,0.105,0.143),BLACK)
		s.box(root,head+Vector3(side*0.771,0.424,-0.133),Vector3(0.099,0.151,0.153),GOLD)
	for i: int in 5:
		var length := 0.395-absf(i-2)*0.083
		s.box(root,head+Vector3((i-2)*0.079,-0.197-length/2,0.329),Vector3(0.08,length,0.126),BLACK)
	s.box(root,head+Vector3.UP*0.342,Vector3(0.825,0.1,0.713),GOLD)
	s.box(root,head+Vector3(0,0.484,-0.043),Vector3(0.765,0.273,0.678),BLACK)
	s.box(root,head+Vector3(0,0.488,0.31),Vector3(0.195,0.206,0.055),GOLD)
	s.box(root,head+Vector3(0,0.49,0.346),Vector3(0.116,0.14,0.053),"57b0a0:gloss")
