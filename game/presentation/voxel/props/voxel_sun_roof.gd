extends RefCounted

## A copper sun above a double-eaved gate. The gate, the taller
## half-hipped hall behind it and the wall caps share the same fired tiles.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const Facade = preload("res://presentation/voxel/props/voxel_facade.gd")
const SteppedRoof = preload("res://presentation/voxel/props/voxel_stepped_roof.gd")

var s: Shapes
var root: Node3D
var data: Dictionary
var wood: String
var bronze: String
var slate: String


func _init(shapes: Shapes, holder: Node3D, look: Dictionary) -> void:
	s = shapes
	root = holder
	data = look
	wood = data.get("timber","9a3226")
	bronze = data.get("bell","c79248")
	slate = data.get("ridge_ends","37484d")


func build(span: Vector2, height: float, facade: Facade, air: VoxelAmbience) -> void:
	var form := String(data.get("roof_form","hip"))
	if form=="cope":
		_coping(span,height)
		return
	var tile := data.merged({"roof_tiles":"glazed_pan"},true)
	var gate := form=="hip" and minf(span.x,span.y)>3.0
	if gate:
		# Only the lower skirt carries bells. The smaller eave steps
		# back far enough to leave a band of lit lattice between them.
		var inset := minf(1.04,span.y*0.245)
		tile["skirt_depth"] = inset-0.10
		SteppedRoof.new(s,root,facade,tile).build(span,height,air,true)
		var drum := span-Vector2.ONE*(inset*2.0-0.09)
		height += 1.43
		_screens(drum,height)
		span = drum+Vector2.ONE*0.94
		tile["bells"] = false
		tile["eave_lift"] = float(tile.get("eave_lift",0.4))*0.68
	var roof := SteppedRoof.new(s,root,facade,tile)
	roof.build(span,height,air)
	# The little gate has one gilded crest. The long ridge of the
	# hall carries a run of low glazed plaques between the end castings.
	var seat := Vector3(0,roof.ridge_top,roof.ridge_z)
	if gate and roof.ridge_length>1.6:
		_sun(seat)
	elif roof.ridge_length>3.0:
		var n := maxi(1,roundi((roof.ridge_length-1.22)/0.54))
		var pitch := (roof.ridge_length-1.22)/n
		for i: int in n:
			var p := seat+Vector3((i+0.5-n*0.5)*pitch,0.071,0)
			s.box(root,p,Vector3(pitch-0.015,0.16,0.29),slate)
			s.box(root,p+Vector3.UP*0.11,Vector3(pitch,0.08,0.35),roof.cap)
			if i%3==1:
				s.box(root,p,Vector3(0.098,0.10,0.32),bronze)


## Window lights show through the thin strip under the upper rafters.
## Each short post carries two tiers of interlocking cantilevers.
func _screens(span: Vector2, top: float) -> void:
	var beam := s.color(wood).darkened(0.43).to_html(false)
	s.box(root,Vector3.UP*(top-0.72),Vector3(span.x,1.45,span.y),beam)
	for out: Vector3 in [Vector3.BACK,Vector3.FORWARD,Vector3.LEFT,Vector3.RIGHT]:
		var along := Vector3(out.z,0,-out.x)
		var horizontal := along.abs()
		var depth := out.abs()
		var run := (span.x if out.z!=0.0 else span.y)-0.17
		var face := Vector3.UP*top+out*(span.y if out.z!=0.0 else span.x)*0.5
		var bays := maxi(1,roundi(run/1.16))
		var pitch := run/bays
		s.box(root,face+out*0.26-Vector3.UP*0.07,horizontal*(run+0.86)+depth*0.27+Vector3.UP*0.14,wood)
		for i: int in bays+1:
			var p := face+along*(i*pitch-run*0.5)
			s.box(root,p-Vector3.UP*0.46,Vector3(0.193,0.92,0.193),wood)
			s.box(root,p-Vector3.UP*0.55+out*0.10,Vector3(0.23,0.12,0.23),bronze)
			s.box(root,p-Vector3.UP*0.39+out*0.15,horizontal*0.56+depth*0.24+Vector3.UP*0.19,"285a60")
			for side: float in [-1.0,1.0]:
				var arm := p+along*side*0.205+out*0.23-Vector3.UP*0.24
				s.box(root,arm,horizontal*0.17+depth*0.45+Vector3.UP*0.17,wood)
				s.box(root,arm+out*0.23,horizontal*0.11+depth*0.045+Vector3.UP*0.11,bronze)
			if i==bays:
				continue
			var mid := p+along*pitch*0.5+out*0.013-Vector3.UP*0.645
			s.window(root,mid,horizontal*(pitch-0.23)+Vector3.UP*0.4+depth*0.052)
			for rail: int in range(-2,3):
				s.box(root,mid+along*rail*(pitch-0.23)/5.0+out*0.039,horizontal*0.052+Vector3.UP*0.41+depth*0.05,beam)


## Stepped disk on a pair of cloud scrolls, with oxidised bronze in
## the recess around the sun and just the edge catching the light.
func _sun(seat: Vector3) -> void:
	var gilt := s.color(bronze).lightened(0.38).to_html(false)+":gloss"
	var wheel := seat+Vector3.UP*0.64
	for level: int in range(-4,5):
		var r := absi(level)
		var p := wheel+Vector3.UP*level*0.117
		var half_width: float = [0.555,0.555,0.444,0.444,0.222][r]
		s.box(root,p,Vector3(2.0*half_width,0.118,0.216),bronze)
		if r<4:
			s.box(root,p,Vector3(2.0*half_width-0.22,0.113,0.245),"296160")
		if r<3:
			s.box(root,p,Vector3(0.4 if r==2 else 0.6,0.108,0.31),gilt)
	s.box(root,seat+Vector3.UP*0.08,Vector3(1.31,0.20,0.36),slate)
	for side: float in [-1.0,1.0]:
		var foot := seat+Vector3(side*0.48,0.18,0)
		s.box(root,foot,Vector3(0.48,0.12,0.27),bronze)
		s.box(root,foot+Vector3(side*0.235,0.09,0),Vector3(0.12,0.25,0.215),bronze)
		s.box(root,foot+Vector3(side*0.155,0.22,0),Vector3(0.255,0.107,0.18),gilt)


## Short runs of coping rise in steps towards their end piers. The
## joints of the cover tiles break beneath each little saddle.
func _coping(span: Vector2, h: float) -> void:
	var clay := s.color(data.get("roof","606a71"))
	var rise := float(data.get("rise",0.36))
	var cols := maxi(6,roundi(span.x/0.34))
	var rows := maxi(2,roundi(span.y/0.74))
	var dx := span.x/cols
	var dz := span.y/(rows*2)
	var seed := Shapes.spot_rng(root.global_position)
	var glaze := clay.lightened(0.15).to_html(false)
	for i: int in cols:
		var x := (i+0.5)*dx-span.x*0.5
		var end := mini(i,cols-1-i)
		var step := 0.13 if end<2 else (0.065 if end<4 else 0.0)
		for side: float in [-1.0,1.0]:
			for j: int in rows:
				var up := step+0.085+j*rise/(rows-1)
				var p := Vector3(x,h+up,side*(span.y*0.5-(j+0.5)*dz))
				var pan := Shapes.tinted(clay.to_html(false),seed,0.075)
				s.box(root,p-Vector3.UP*up*0.5,Vector3(dx,up,dz),pan)
				s.box(root,p+Vector3(0,0.032,side*0.017),Vector3(dx*0.39,0.094,dz),glaze if seed.randf()>0.25 else pan)
				if j==0:
					s.box(root,p+Vector3(0,-0.04,side*dz*0.5),Vector3(0.15,0.16,0.118),slate)
		var ridge := Vector3(x,h+rise+step+0.155,0)
		s.box(root,ridge,Vector3(dx-0.008,0.19,0.34),slate)
		s.box(root,ridge+Vector3.UP*0.102,Vector3(dx,0.064,0.26),glaze)
