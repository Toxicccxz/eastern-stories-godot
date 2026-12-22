extends RefCounted

## Whole courses of solid tiles. Lay the two slopes on a shared grid so
## that the return slopes, shoulders and caps meet on the same step.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const Facade = preload("res://presentation/voxel/props/voxel_facade.gd")
const Chimes = preload("res://presentation/voxel/props/voxel_chimes.gd")
const COURSE := 0.41
const STEP := 0.105

var shapes: Shapes
var root: Node3D
var facade: Facade
var data: Dictionary
var form: String
var clay: Color
var glaze: String
var material: String
var thatch: String
var glazed_pans: bool
var glazed_eaves: String
var timber: String
var rim: String
var cap: String
var rise: float
var lift: float
var worn: float
var palette: Array
var ridge_top := 0.0
var ridge_length := 0.0
var ridge_z := 0.0
var pendants := PackedVector3Array()
var shoulder_tiles := PackedVector3Array()


func _init(into: Shapes, holder: Node3D, front: Facade, look: Dictionary) -> void:
	shapes = into
	root = holder
	facade = front
	data = look
	form = data.get("roof_form","gable")
	var tint := String(data.get("roof","50626a"))
	clay = shapes.color(tint)
	glaze = Shapes.GLAZED_CLAY if tint.ends_with(":gloss") else ""
	material = data.get("roof_tiles","")
	thatch = data.get("thatch","")
	glazed_pans = material in ["double_glaze","glazed_pan","eagle_pan","dragon_pan","court_pan","kingfisher_pan"]
	glazed_eaves = data.get("glazed_eaves","") if material=="court_pan" else ""
	timber = data.get("timber","79533d")
	rim = clay.darkened(0.30).to_html(false)+glaze
	cap = clay.lightened(0.28).to_html(false)+glaze
	if material=="iron_pan":
		cap = shapes.color(data.get("iron","3c5353")).lightened(0.14).to_html(false)+glaze
	rise = data.get("rise",1.5)
	lift = data.get("eave_lift",0.10)
	worn = data.get("worn",0.0)
	palette = data.get("worn_colors",[])
	if palette.is_empty():
		palette = ["8e9088","7a8a6a"]
	elif glazed_pans:
		cap = shapes.color(palette[0]).lightened(0.09).to_html(false)+glaze


func build(span: Vector2, h: float, air: VoxelAmbience = null, pent: bool = false) -> void:
	# A second eave wraps a recessed, bracketed drum. Both tiers share
	# the building's batches and cutaway. Only the upper has a ridge.
	if material=="double_glaze" and not pent and minf(span.x,span.y)>6.0:
		var inset := minf(2.42,minf(span.x,span.y)*0.19)
		_courses(span,h,air,true,inset)
		shoulder_tiles.clear()
		pendants.clear()
		var drum := span-Vector2.ONE*(2.0*inset-0.16)
		var height := inset*0.46+1.28
		_brackets(drum,h,height)
		span = drum+Vector2.ONE*1.35
		h += height
	_courses(span,h,air,pent)


func _courses(span: Vector2, h: float, air: VoxelAmbience, pent: bool, inset: float = 0.0) -> void:
	var shed := form=="shed"
	var pyramid := form=="pyramid"
	var boards := material=="bark"
	var pine: bool = boards and form=="gable" and not pent and data.get("roof_stock","")=="pine_cache"
	var plates := material=="slate"
	var swept := material=="swept_slate"
	var straw := material=="thatch"
	var iron := material=="iron_sheet"
	var felt := material=="felt"
	var court := material=="court_pan"
	var spouts := glazed_eaves=="dragon" and data.has("corner_beasts")
	var dragon_toe := Vector3.ZERO
	var split := plates and data.has("slates")
	var drying: bool = plates and form == "gable" and not pent and data.get("roof_stock") == "herbs"
	var upper_rail := Vector3.ZERO
	var lower_rail := Vector3.ZERO
	var vine: bool = straw and not pent and data.get("roof_stock", "") == "vine"
	var tendril := PackedVector3Array()
	var bundles: Array = data.get("straw",[]) if straw else data.get("slates",[])
	var rows := maxi(3,roundi(span.y*0.5/COURSE))
	var depth := rows*2
	# Long slope towards local -Z (west for a north-south ridge).
	var peak := depth-maxi(2,roundi(depth*0.34)) if form=="saltbox" else rows
	var hip := 0
	var slope := rise
	var curl := lift
	if pent:
		# A belt under the upper storey. Stop at the wall, leaving the centre open.
		var run := inset if inset>0.0 else float(data.get("skirt_depth",0.85))+0.1
		hip = clampi(ceili(run/(span.y/depth)),2,rows)
		slope = run*0.46
		curl *= 0.78
	elif form=="hip" or pyramid:
		hip = rows
	elif form=="xieshan":
		hip = maxi(1,roundi(rows*(0.55 if court else 0.42)))
	var cols := depth if pyramid else maxi(2*hip+1,roundi(span.x/COURSE))
	var dx := span.x/cols
	var dz := span.y/depth
	var seed := Shapes.place_seed(roundi(root.global_position.x*8),roundi(h*8),roundi(root.global_position.z*8))
	var cover_tile := clay.lightened(0.225).to_html(false)+glaze
	var reach := rows if court else (hip if pent else rows)
	var tiled := not boards and not plates and not straw
	var trim: bool = data.get("eave_tiles",false)
	var wall: String = data.get("gable",timber)
	var cover := float(data.get("overhang",0.7))
	for j: int in depth:
		var z := (j+0.5)*dz-span.y/2
		var row := depth-1-j if shed or j>=peak else j
		var run := depth if shed else (peak if j<peak else depth-peak)
		var facing := 1.0 if shed or j>=peak else -1.0
		var next_lap := 0
		for i: int in cols:
			var x := (i+0.5)*dx-span.x/2
			var side := mini(i,cols-1-i)
			# Count courses from the nearest eave. Beyond a half-hip the
			# main slope continues above the exposed wooden gable.
			var flank := side<hip and side<row
			var course := side if flank else row
			if pent and course>=hip:
				continue
			var edge := 1.0-float(course)/(hip-1 if pent else run-1)
			var profile := 1.0-edge if straw or split else _profile(edge)
			if court:
				profile = pow(1.0-edge,1.80 if not pent else 1.25)
			var level := _course_height(slope*profile,curl,maxi(side,row),reach)
			var p := Vector3(x,h+level+0.17,z)
			if vine and j < mini(9, rows) and i == 4 + floori(j * 0.5 + sin(j * 0.8) * 1.28):
				tendril.append(p + Vector3.UP * 0.225)
			if drying and i == 0 and j >= peak:
				if row == 2:
					lower_rail = p
				elif row == 5:
					upper_rail = p
			var mark := Shapes.place_seed(i,j,seed)
			var color := rim if straw or split or iron or felt else _tile(mark,p)
			# 剪边: a continuous band of contrasting glaze wraps the eaves
			# and climbs both gable ends, following each solid course.
			var border := glazed_pans and data.has("tile_border") and mini(side,course)<=1
			if border:
				color = shapes.color(data["tile_border"]).lightened(0.023*(mark%5)).to_html(false)+glaze
			# A narrow celadon return on a lotus eave. Each bud steps
			# back up the fall of the roof, including the two short ends.
			var bud := absi((row if flank else side)%5-3) if glazed_eaves=="lotus" else -1
			if bud>=0 and (course==0 or (course==1 and bud<=1)):
				color = timber+glaze
			elif glazed_eaves=="dragon" and course==0:
				color = rim
			# The exposed riser belongs to the upper tile. Close the wall
			# behind it up to the boards, including the high end of a shed.
			var shoulder := side==row and side<hip
			var verge := side==hip and row>=hip and hip<rows and form!="fire_gable" and not pent
			if not swept or verge or shoulder:
				shapes.box(root,p-Vector3.UP*(level+0.17)*0.5,Vector3(dx,level+0.17,dz),color)
			if straw and flank and not thatch.is_empty():
				# The short ends at a hip shed rain across the gable. Turn the
				# sheaves, their frayed tips and the pole that binds them together.
				var saved := shapes.frame
				shapes.frame = saved*Transform3D(Basis(Vector3.UP,signf(x)*PI/2),p)
				_bundle(Vector3.ZERO,Vector2(dz,dx),mark,bundles,1.0,course,rows,j)
				shapes.frame = saved
			elif straw:
				_bundle(p,Vector2(dx,dz),mark,bundles,facing,row,run,i)
			elif split:
				# Break joints by half a slab each course. Never bridge two levels at a hip.
				var start := side<hip or (i-hip+j)%2==0 or i==hip
				if start:
					var pair := side>=hip and (i-hip+j)%2==0 and i+1<cols-hip
					var stone := Vector2(dx*2 if pair else dx,dz)
					var centre := p+Vector3.RIGHT*dx*0.5 if pair else p
					_flag(centre,stone,mark,bundles,Vector3.RIGHT*signf(x) if flank else Vector3.BACK*facing,shoulder)
					if shoulder and course>0 and x>0.0 and z<0.0:
						shoulder_tiles.append(Vector3(x,p.y+0.21,-z))
			elif iron:
				# Stagger laps by a third of a plate on the next course up.
				var start := row%3
				if i==0 or i%3==start:
					var count := mini(cols-i,start if i==0 and start>0 else 3)
					var at := p+Vector3.RIGHT*(count-1)*dx*0.5
					_sheet(at,Vector2(count*dx,dz),facing,mark)
			elif felt:
				var below := snappedf(slope*_profile(minf(1.0,edge+1.0/(run-1))),STEP)
				_felt(p,Vector2(dx,dz),i,row,facing,mark,level-below)
			elif pine:
				# Keep the solid substrate, but stagger joints across each slope.
				if i==next_lap:
					var count := mini(cols-i,1+int(mark%7<4)+int(mark%7==0))
					next_lap += count
					var at := p+Vector3.RIGHT*(count-1)*dx*0.5
					_pine_lap(at,Vector2(dx*count,dz),span,mark,color)
				if i==cols/2 and span.x>5.0 and run>=9 and (row==2 or row==run-4):
					var offset := -0.24 if facing<0 else -0.10
					var rail := Vector3(0 if row==2 else span.x*offset,p.y+0.22,z)
					var above := snappedf(slope*_profile(edge-1.0/(run-1)),STEP)
					_pine_pole(rail,span.x-0.21 if row==2 else span.x*0.45,0.13,above-level)
			elif not tiled:
				_lap(p,Vector2(dx,dz),mark,i,j,color,boards)
			elif verge or shoulder:
				shapes.box(root,p+Vector3.UP*0.058,Vector3(dx,0.12,dz),rim)
				shapes.box(root,p+Vector3.UP*0.162,Vector3(dx*0.67,0.097,dz),cap)
				# The first step already carries a corner beast or a raised tip.
				if court and not pent and x>0 and z<0 and row<rows-1 and not (spouts and row==0):
					# The file starts at the toe and climbs the stepped bevel,
					# leaving the very top step for the ridge-end casting.
					shoulder_tiles.append(Vector3(x,p.y+0.21,-z))
				elif not court and shoulder and course>0 and x>0.0 and z<0.0:
					shoulder_tiles.append(Vector3(x,p.y+0.21,-z))
				if glazed_pans and not court and course>0 and course%3==1:
					shapes.box(root,p+Vector3.UP*0.22,Vector3(dx*0.51,0.055,dz*0.51),data.get("bell","be9150"))
				if material=="iron_pan" and course%3==1:
					# Strap down the caps where the ridge turns into the wind.
					shapes.box(root,p+Vector3.UP*0.185,Vector3(dx*0.78,0.11,dz*0.81),data.get("iron","3c5353"))
					shapes.box(root,p+Vector3.UP*0.255,Vector3(0.11,0.062,0.11),data.get("bell","be9150"))
				if spouts and shoulder and course==0:
					_dragon_spout(p,Vector3(signf(x),0,signf(z)),data["corner_beasts"])
				elif course==0 and data.has("corner_beasts") and not pent:
					if material=="dragon_pan" and shoulder:
						dragon_toe = Vector3(absf(x),p.y+0.21,absf(z))
					else:
						_corner(p,Vector3(signf(x),0,signf(z)),data["corner_beasts"])
				elif shoulder and course==0 and (not court or pent):
					var toe := p+Vector3(signf(x)*0.13,0.24,signf(z)*0.13)
					shapes.box(root,toe,Vector3(0.29,0.20,0.29),rim)
					shapes.box(root,toe+Vector3.UP*0.14,Vector3(0.21,0.12,0.21),cap)
			elif material=="iron_pan":
				# A broad, dark return on one side of each raised seam.
				var along := Vector3.BACK if flank else Vector3.RIGHT
				var length := Vector3.RIGHT*(dx-0.013) if flank else Vector3.BACK*(dz-0.013)
				var welt := p+Vector3.UP*0.037
				shapes.box(root,welt,length+along*0.17+Vector3.UP*0.086,rim)
				shapes.box(root,welt+along*0.026+Vector3.UP*0.046,length+along*0.093+Vector3.UP*0.069,color if mark%7<2 else cover_tile)
			elif court:
				# Deep ochre pans. A line of lighter whole cylinders sits on
				# each joint, flashing at the mouth where the water runs off.
				var fall := Vector3.RIGHT*signf(x) if flank else Vector3.BACK*facing
				var width := Vector3.BACK*dz if flank else Vector3.RIGHT*dx
				var length := fall.abs()*(dx if flank else dz)
				var seam := p+fall*0.028
				shapes.box(root,seam+Vector3.UP*0.034,width*0.53+length+Vector3.UP*0.088,color)
				var crown := color if mark%11<2 else cover_tile
				shapes.box(root,seam+Vector3.UP*0.103,width*0.29+length*0.91+Vector3.UP*0.077,crown)
				if course==0:
					var mouth := seam+fall*(dx if flank else dz)*0.54
					shapes.box(root,mouth,width*0.54+fall.abs()*0.092+Vector3.UP*0.19,cap)
					shapes.box(root,mouth+fall*0.053,width*0.23+fall.abs()*0.045+Vector3.UP*0.085,rim)
					if bud==0:
						_lotus_drip(mouth,fall,width)
			elif glazed_pans:
				# A short convex cap over each pan seam, projecting just
				# beyond the lap. Keep chips in the runs of reflected sky.
				var fall := Vector3.RIGHT*signf(x) if flank else Vector3.BACK*facing
				var rib := Vector3(dx-0.012,0.11,dz*0.36) if flank else Vector3(dx*0.36,0.11,dz-0.012)
				var rib_tint := shapes.color(color).lightened(0.18).to_html(false)+glaze if border else cover_tile
				shapes.box(root,p+fall*0.032+Vector3.UP*0.046,rib,color if mark%9<2 else rib_tint)
				if material=="kingfisher_pan":
					# Staggered fan of pale laps across the first courses.
					# At each mouth the rolled lip projects beyond the eave.
					var seam := course==1+absi((j if flank else i)%4-2)
					var across := Vector3.BACK*dz if flank else Vector3.RIGHT*dx
					var mouth := p+fall*(dx if flank else dz)*0.47
					var colour := cap if seam and mark%11!=0 else color
					shapes.box(root,mouth+Vector3.UP*0.039,across*0.94+fall.abs()*0.098+Vector3.UP*0.084,colour)
					if course==0:
						shapes.box(root,mouth+fall*0.117+Vector3.UP*0.039,across*0.44+fall.abs()*0.22+Vector3.UP*0.123,cover_tile)
						shapes.box(root,mouth+fall*0.23+Vector3.UP*0.035,across*0.19+fall.abs()*0.051+Vector3.UP*0.064,rim)
			elif swept:
				# Break joints by half a slate. Cut a single at a hip or
				# where the eave lifts onto a different step.
				if i>=next_lap:
					var neighbour := mini(i+1,cols-2-i)
					var pair := not flank and (i+j)%2==0 and neighbour>mini(row,hip) and mark%13!=0
					if pair:
						pair = level==_course_height(slope*profile,curl,maxi(neighbour,row),reach)
					next_lap = i+(2 if pair else 1)
					var centre := p+Vector3.RIGHT*dx*0.5 if pair else p
					var fall := Vector3.RIGHT*signf(x) if flank else Vector3.BACK*facing
					_slate_lap(centre,Vector2(2*dx if pair else dx,dz),fall,level+0.17,mark,color,course==0)
				if (j if flank else i)%2==1 and data.has("roof_weeds") and facade!=null:
					facade.roof_tile(root,p-Vector3.UP*0.02,data)
			elif material=="pan_tiles" and (j if flank else i)%2==0:
				var fall := Vector3.RIGHT*signf(x) if flank else Vector3.BACK*facing
				var across := Vector3.BACK*dz if flank else Vector3.RIGHT*dx
				_pan_cover(p,fall,across,dx if flank else dz,mark,color,course==0)
			elif (j if flank else i)%2==0:
				# The cover tiles follow the fall of each roof face. A worn
				# one occasionally breaks the highlight along a run.
				var rib := Vector3(dx,0.108,dz*0.35) if flank else Vector3(dx*0.35,0.108,dz)
				shapes.box(root,p+Vector3.UP*0.052,rib,color if mark%13==0 else cover_tile)
			elif data.has("roof_weeds") and facade!=null:
				facade.roof_tile(root,p-Vector3.UP*0.09,data)
			if course==0:
				var along := signf(x) if flank else signf(z)
				var out := Vector3.RIGHT*along if flank else Vector3.BACK*along
				_eave(p+out*(dx if flank else dz)*0.5,out,dz if flank else dx,trim)
				if data.get("bells",false):
					_pendant(p,out,Vector2(dx,dz),j if flank else i,pent,h,shoulder)
				if shoulder:
					out = Vector3.RIGHT*signf(x)
					_eave(p+out*dx*0.5,out,dz,trim)
			if shed and j==0 and (split or straw):
				# Close the high side of a lean-to with boards and braced posts.
				var board := Vector3(x,h+level*0.5,z-dz*0.5)
				shapes.box(root,board,Vector3(dx-0.012,level+0.03,0.065),wall)
				if i%4==0 or i==cols-1:
					shapes.box(root,board+Vector3.FORWARD*0.05,Vector3(0.13,level+0.14,0.13),timber)
			if verge and level>0.0:
				var face := Vector3(x+signf(x)*dx*0.49,h+level/2,z)
				shapes.box(root,face,Vector3(0.09,level,dz),wall)
				if j%3==0:
					shapes.box(root,face+Vector3.RIGHT*signf(x)*0.055,Vector3(0.09,level,0.11),shapes.color(wall).darkened(0.32).to_html(false))
	if drying and rows >= 7 and span.x > 5.5:
		preload("res://presentation/voxel/props/voxel_herb_loft.gd").stage(shapes, root, -span.x * 0.06, minf(5.82, span.x * 0.78), upper_rail, lower_rail)
	if dragon_toe!=Vector3.ZERO:
		for side: float in [-1.0,1.0]:
			for face: float in [-1.0,1.0]:
				_dragon(dragon_toe,Vector3(side,1,face))
	if not pendants.is_empty():
		var size := 1.34 if material=="dragon_pan" else 0.95
		Chimes.hang(root,air,pendants,"bronze" if pent or glazed_pans or data.has("skirt") else "mixed",size,String(data.get("bell","669282")))
	if not tendril.is_empty():
		const Rack = preload("res://presentation/voxel/props/voxel_eave_rack.gd")
		Rack.trellis(shapes, root, tendril, air)
	if pyramid and split:
		var crown := Vector3.UP*(h+snappedf(rise,STEP)+0.31)
		for tier: int in 3:
			var side := 1.02-0.28*tier
			shapes.box(root,crown+Vector3.UP*tier*0.17,Vector3(side,0.18,side),cap if tier==1 else rim)
		if data.get("roof_stock","") == "votive_lamp":
			_votive_cap(crown + Vector3.UP * 0.48)
	if pent or pyramid:
		return
	if shed and data.get("roof_stock","")=="pelts":
		_drying_frames(span,h)
	if form=="fire_gable":
		for sign_x: float in [-1.0,1.0]:
			_fire_gable(Vector3(sign_x*(span.x-cover)*0.5,h,0),span.y,data.get("wall","c8b999"))
	if form=="juanpeng" or shed:
		return
	ridge_length = span.x-hip*dx*2
	if form=="fire_gable":
		ridge_length -= cover+0.24
	var seat := h+snappedf(rise,STEP)+0.17
	ridge_z = peak*dz-span.y*0.5 if form=="saltbox" else 0.0
	if straw and not thatch.is_empty():
		_straw_ridge(seat,ridge_length+minf(1.0,hip)*dx)
		return
	if pine:
		_pine_ridge(seat,span.x,air)
		return
	if boards or straw:
		_tie_ridge(seat,span.x)
		return
	shapes.box(root,Vector3(0,seat+0.09,ridge_z),Vector3(ridge_length,0.20,0.43),rim)
	ridge_top = seat+0.32
	if court:
		_crest()
	var caps := maxi(1,roundi(ridge_length/0.48))
	var width := ridge_length/caps
	for i: int in caps:
		var x := (i+0.5)*width-ridge_length/2
		shapes.box(root,Vector3(x,ridge_top-0.07,ridge_z),Vector3(width-0.016,0.14,0.52 if split else 0.32),cap)
	if data.get("ridge_tips",false) and not data.has("ridge_ends"):
		for side: float in [-1.0,1.0]:
			var tip := Vector3(side*ridge_length/2,ridge_top,ridge_z)
			shapes.box(root,tip,Vector3(0.38,0.32,0.36),rim)
			shapes.box(root,tip+Vector3(side*0.15,0.21,0),Vector3(0.26,0.18,0.27),cap)
	if form=="vented_gable":
		_ridge_vent(seat-0.17,span.x*0.57,air)
	if data.get("roof_stock","") == "carving" and ridge_length > 2.4:
		_pierced_stone()
	if data.has("ridge_emblem") and ridge_length >= 2.9:
		_ridge_emblem(String(data["ridge_emblem"]))
	if material=="dragon_pan" and ridge_length>1.65:
		_lotus()
	if material=="eagle_pan":
		_ridge_eagle()
	elif glazed_pans and data.has("ridge_ends"):
		_ridge_castings()
	elif material=="iron_pan" and ridge_length>1.5:
		_iron_saddles()


static func _course_height(base: float, curl: float, distance: int, reach: int) -> float:
	var tip := pow(maxf(0.0,1.0-float(distance)/reach),3.0)
	return snappedf(base+curl*tip,STEP)


## A thin slate projects over a dark riser. Share the riser across the
## whole stone, keeping the same solid step underneath a chipped edge.
func _slate_lap(p: Vector3, size: Vector2, fall: Vector3, depth: float, mark: int, color: String, eave: bool) -> void:
	shapes.box(root,p-Vector3.UP*depth*0.5,Vector3(size.x,depth,size.y),rim)
	var lip := 0.062+0.017*(mark%4) if eave else 0.04+0.006*(mark%5)
	var at := p+fall*lip+Vector3.UP*(0.026+0.005*((mark>>4)%4))
	var extent := Vector3(size.x-0.031,0.092,size.y-0.031)
	shapes.box(root,at,extent,color)
	if (mark>>5)%5==0:
		var along := Vector3(fall.z,0,-fall.x)
		var edge := at+fall*(extent.dot(fall.abs())*0.5-0.026)+Vector3.UP*0.033
		var width := extent.dot(along.abs())
		var fleck := edge+along*width*0.072*((mark>>9)%7-3)
		shapes.box(root,fleck,along.abs()*width*(0.29+0.06*(mark%5))+fall.abs()*0.064+Vector3.UP*0.068,cap)


## Two widths to the round of a 筒瓦. The seams stay dark at the overlaps,
## and the last cover ends with a thick rolled mouth over the fascia.
func _pan_cover(p: Vector3, fall: Vector3, across: Vector3, pitch: float, mark: int, color: String, eave: bool) -> void:
	var run := fall.abs()*pitch
	var seat := p+fall*0.045
	shapes.box(root,seat+Vector3.UP*0.038,across*0.62+run*0.98+Vector3.UP*0.096,rim)
	var length := 0.72 if mark%11==0 else 0.90
	var crown := color if mark%7<2 else cap
	shapes.box(root,seat+Vector3.UP*0.117,across*0.33+run*length+Vector3.UP*0.078,crown)
	if eave:
		var mouth := seat+fall*pitch*0.52
		shapes.box(root,mouth+Vector3.UP*0.048,across*0.68+fall.abs()*0.11+Vector3.UP*0.196,crown)
		shapes.box(root,mouth+fall*0.067+Vector3.UP*0.042,across*0.39+fall.abs()*0.048+Vector3.UP*0.103,rim)


## The centre casting sits on the finished ridge, so it follows hip trims,
## a shortened upper eave, or a pitched roof without a separate occluder.
func _ridge_emblem(motif: String) -> void:
	var foot := Vector3(0,ridge_top,ridge_z)
	var bronze := String(data.get("bell","c59952"))
	var patina := "26625f"
	shapes.box(root,foot+Vector3.UP*0.09,Vector3(1.44,0.19,0.55),patina)
	shapes.box(root,foot+Vector3.UP*0.215,Vector3(1.19,0.075,0.62),bronze)
	match motif:
		"gourd":
			preload("res://presentation/voxel/props/voxel_herb_loft.gd").gourd(shapes, root, foot, bronze)
		"pearl":
			# Three open tiers over the book repository, each with its own drip edge.
			for i: int in 3:
				var p := foot+Vector3.UP*(0.25+0.34*i)
				var w := 0.58-0.118*i
				shapes.box(root,p+Vector3.UP*0.11,Vector3(w,0.23,w),"573722")
				for side: float in [-1.0,1.0]:
					shapes.box(root,p+Vector3(0,0.11,side*w*0.51),Vector3(w*0.48,0.15,0.035),"ffbf60:glow")
				shapes.box(root,p+Vector3.UP*0.235,Vector3(w+0.42,0.061,w+0.42),bronze)
				shapes.box(root,p+Vector3.UP*0.31,Vector3(w+0.27,0.10,w+0.27),"254456")
			shapes.box(root,foot+Vector3.UP*1.45,Vector3(0.16,0.42,0.16),bronze)
			shapes.box(root,foot+Vector3.UP*1.56,Vector3(0.24,0.20,0.24),"ffe09a")
		"mirror":
			# A gilt sun between two stepped cloud scrolls, open sky between the curls.
			var centre := foot+Vector3.UP*0.878
			for i: int in 9:
				var cells: int = [3,5,7,9,9,9,7,5,3][i]
				var p := centre+Vector3.UP*(i-4)*0.16
				shapes.box(root,p,Vector3(0.16*cells,0.16,0.24),bronze)
				if cells>3:
					shapes.box(root,p,Vector3(0.16*(cells-2),0.16,0.29),patina)
				if cells>5:
					shapes.box(root,p,Vector3(0.16*(cells-4),0.16,0.36),"ffcf67")
			for side: float in [-1.0,1.0]:
				for i: int in 5:
					var p := foot+Vector3(side*(0.47+i*0.224),0.30+0.056*i*i,0)
					shapes.box(root,p,Vector3(0.235,0.16+0.083*i,0.27),patina)
					shapes.box(root,p+Vector3.UP*(0.104+0.041*i),Vector3(0.231,0.061,0.3),bronze)
				shapes.box(root,foot+Vector3(1.125*side,1.40,0),Vector3(0.26,0.20,0.28),bronze)
		"seal":
			# Low, stepped sword rest with seven bronze studs on each face.
			for i: int in 7:
				var height := 0.22+0.15*(3-absi(i-3))
				var p := foot+Vector3((i-3)*0.37,0.24,0)
				shapes.box(root,p+Vector3.UP*height*0.5,Vector3(0.372,height,0.32),"334a44")
				shapes.box(root,p+Vector3.UP*height,Vector3(0.37,0.073,0.43),patina)
				shapes.box(root,p+Vector3.UP*(height-0.13),Vector3(0.099,0.101,0.358),bronze)


## A carved stone lamp on a shrine's square cap. Open faces under the
## shelter catch the last light; the four slate feet sit on the top course.
func _votive_cap(foot: Vector3) -> void:
	var bronze := String(data.get("bell", "b58243"))
	shapes.box(root, foot, Vector3(0.58,0.16,0.58), "73897c")
	shapes.box(root, foot + Vector3.UP*0.14, Vector3(0.69,0.12,0.69), bronze)
	shapes.box(root, foot + Vector3.UP*0.46, Vector3(0.32,0.51,0.32), "ffa942:glow")
	for x: float in [-0.221,0.221]:
		for z: float in [-0.221,0.221]:
			shapes.box(root, foot + Vector3(x,0.46,z), Vector3(0.099,0.54,0.099), "714a32")
			shapes.box(root, foot + Vector3(x*1.49,0.83,z*1.49), Vector3(0.23,0.106,0.23), cap)
	for i: int in 4:
		var side := 0.81 - 0.194*i
		shapes.box(root, foot + Vector3.UP*(0.764+i*0.115), Vector3(side,0.116,side), bronze if i==3 else rim)
	shapes.box(root, foot + Vector3.UP*1.28, Vector3(0.14,0.24,0.14), bronze)


## Pairs of slate uprights frame a pierced ornament cut from a single slab.
func _pierced_stone() -> void:
	var at := Vector3(0,ridge_top,ridge_z)
	for i: int in 2:
		shapes.box(root, at + Vector3.UP*(0.07+i*0.14), Vector3(1.68-0.31*i,0.14,0.45), rim if i==0 else cap)
	for side: int in [-1,1]:
		shapes.box(root, at + Vector3(side*0.425,0.47,0), Vector3(0.187,0.47,0.296), rim)
		shapes.box(root, at + Vector3(side*0.49,0.53,0), Vector3(0.288,0.104,0.316), "bf8742")
		shapes.box(root, at + Vector3(side*0.255,0.624,0), Vector3(0.18,0.14,0.23), cap)
		for i: int in 3:
			shapes.box(root, at + Vector3(side*(0.71+i*0.23),0.14,0), Vector3(0.22,0.47-i*0.1,0.274), rim)
	shapes.box(root, at + Vector3.UP*0.74, Vector3(0.94,0.134,0.31), rim)
	shapes.box(root, at + Vector3.UP*0.86, Vector3(0.53,0.12,0.346), cap)


## A low wall of glazed relief tiles between the two fish jaws. Leave
## small gaps in the gold leaf rather than interrupt the ridge bar.
func _crest() -> void:
	var n := maxi(1,roundi(ridge_length/0.56))
	var width := ridge_length/n
	var land := Vector3(0,ridge_top+0.029,ridge_z)
	shapes.box(root,land,Vector3(ridge_length,0.38,0.38),rim)
	for i: int in n:
		var p := land+Vector3.RIGHT*((i+0.5)*width-ridge_length*0.5)
		shapes.box(root,p,Vector3(width-0.04,0.23,0.427),_tile(Shapes.place_seed(i,0),p))
		if i%2==1:
			shapes.box(root,p,Vector3(0.14,0.14,0.47),cap)
	shapes.box(root,land+Vector3.UP*0.183,Vector3(ridge_length,0.084,0.49),cap)
	ridge_top += 0.34


## Keep all four files on their own hip caps, including the birds
## standing at the outer corners. Turn the heads with the bevel.
func procession(info: Dictionary) -> void:
	var n := mini(shoulder_tiles.size(),int(info.get("count",5)))
	var hide := String(info.get("color","bf8631"))
	for sign_x: float in [-1.0,1.0]:
		for sign_z: float in [-1.0,1.0]:
			for i: int in n:
				var step := floori(i*shoulder_tiles.size()/float(n))
				var p := shoulder_tiles[step]*Vector3(sign_x,1,sign_z)
				var out := Vector3(sign_x,0,sign_z)
				if step>0 and is_equal_approx(shoulder_tiles[step].x,shoulder_tiles[step-1].x):
					out.x = 0.0
				var high := 0.37 if i==0 else (0.24 if i%2 else 0.29)
				shapes.box(root,p+Vector3.UP*0.063,Vector3(0.22,0.14,0.24),hide)
				shapes.box(root,p+out*0.074+Vector3.UP*(high*0.5+0.061),Vector3(0.14,high-0.1,0.132),hide)
				shapes.box(root,p+out*0.107+Vector3.UP*high,Vector3(0.154,0.11,0.162),cap)
				if i%2==0:
					shapes.box(root,p-out*0.131+Vector3.UP*0.163,Vector3(0.078,0.18,0.08),cap)
				if i==0:
					shapes.box(root,p+out*0.21+Vector3.UP*high,Vector3(0.146,0.065,0.131),rim)
					shapes.box(root,p-out*0.166+Vector3.UP*0.32,Vector3(0.116,0.166,0.105),hide)


## Flat black iron sheets over a dark bed. The fold and the rivets catch
## light on their downhill edge, with rust spreading from the odd head.
func _sheet(p: Vector3, size: Vector2, side: float, mark: int) -> void:
	var colour := _tile(mark,p)
	var seam := String(data.get("iron","2e2927"))
	var lip := p+Vector3(0,0.072,side*(size.y*0.5+0.031))
	shapes.box(root,p+Vector3.UP*0.033,Vector3(size.x-0.015,0.075,size.y+0.05),colour)
	shapes.box(root,lip,Vector3(size.x-0.026,0.039,0.054),seam)
	shapes.box(root,p+Vector3(-size.x*0.5,0.082,0),Vector3(0.063,0.052,size.y+0.039),seam)
	var pin := lip+Vector3(0.12-size.x*0.5,0.013,-side*0.126)
	if mark%5==1:
		shapes.box(root,pin+Vector3.RIGHT*0.054,Vector3(0.234,0.024,0.14),palette[mark%palette.size()])
	shapes.box(root,pin,Vector3(0.071,0.053,0.084),cap)
	if size.x>0.65 and mark%3==0:
		shapes.box(root,lip+Vector3(size.x*0.18,0.008,side*0.025),Vector3(size.x*0.44,0.028,0.021),cap)


## Wool sewn in long panels. Hide straps cross the barrel vault and
## buckle above a woven border, with uneven tassels along the hem.
func _felt(p: Vector3, size: Vector2, col: int, row: int, side: float, mark: int, drop: float) -> void:
	var dye := "af4930" if mark%11==0 else "982f22"
	var stripe := col%5
	var wool := clay.lightened(0.026*((col/5+mark%2)%4)).to_html(false)
	var cloth := dye if row==0 or row==2 and absi(stripe-2)==1 else wool
	var at := p+Vector3.UP*0.049
	shapes.box(root,at,Vector3(size.x,0.102,size.y+0.017),cloth)
	if row==1:
		shapes.box(root,at+Vector3.UP*0.064,Vector3(size.x,0.034,size.y*0.54),dye if stripe==2 else cap)
	# Small repairs between the straps, sewn from old felt. Keep the
	# patches on different panels on either side of the ridge.
	if row==4 and stripe==2 and (col/5)%5==(1 if side<0 else 3):
		var patch := at+Vector3.UP*0.064
		shapes.box(root,patch,Vector3(size.x*1.7,0.036,size.y*0.94),clay.darkened(0.19).to_html(false))
		for stitch: int in [-1,0,1]:
			var thread := patch+Vector3(stitch*size.x*0.48,0.021,side*size.y*0.41)
			shapes.box(root,thread,Vector3(0.056,0.031,0.109),cap)
	if stripe==0:
		var tie := at+Vector3.UP*0.088
		shapes.box(root,tie,Vector3(0.127,0.094,size.y+0.069),timber)
		if drop>0.0:
			var turn := tie+Vector3(0,-drop*0.5,side*size.y*0.5)
			shapes.box(root,turn,Vector3(0.123,drop,0.062),timber)
		if row==1:
			shapes.box(root,tie+Vector3.UP*0.039,Vector3(0.225,0.06,0.2),"c2893e")
			shapes.box(root,tie+Vector3.UP*0.074,Vector3(0.105,0.023,0.093),timber)
	if row==0:
		var hem := at+Vector3.BACK*side*(size.y*0.5+0.077)
		shapes.box(root,hem-Vector3.UP*0.097,Vector3(size.x,0.28,0.17),dye)
		shapes.box(root,hem+Vector3(0,-0.117,side*0.088),Vector3(size.x,0.065,0.024),cap)
		for j: int in 3:
			var fringe := 0.105+0.04*((mark>>(j*3))%5)
			var knot := hem+Vector3((j-1)*size.x/3,-0.228-fringe*0.5,side*0.071)
			shapes.box(root,knot,Vector3(0.076,fringe,0.094),wool if j==1 else dye)


## Four legs sunk through the shingles support each stretcher. The
## fleece is pulled to the bars at its neck, flanks and four feet.
func _drying_frames(span: Vector2, h: float) -> void:
	var count := maxi(1,floori(span.x/3.1))
	var step := span.x/count
	var high := rise+0.46
	for i: int in count:
		var frame := minf(2.64,minf(step,span.y)*0.75)*(1.0-0.09*(i%3))
		var offset := (0.14 if i%2 else -0.08)*span.y
		var top := Vector3(step*(i+0.5)-span.x*0.5,h+high,offset)
		var fleece := Color(["edcf97","985733","f2e6c5"][i%3])
		var fur := fleece.to_html(false)
		var edge := fleece.darkened(0.26).to_html(false)
		var unit := frame/16
		for end: float in [-1.0,1.0]:
			var bar := top+Vector3.BACK*end*0.5*frame
			shapes.box(root,bar,Vector3(frame*0.81+0.24,0.14,0.138),timber)
			shapes.box(root,top+Vector3.RIGHT*end*0.405*frame,Vector3(0.105,0.133,frame+0.32),timber)
			for side: float in [-1.0,1.0]:
				var post := bar+Vector3.RIGHT*side*frame*0.405
				shapes.box(root,post-Vector3.UP*high*0.5,Vector3(0.113,high,0.113),timber)
				shapes.box(root,post,Vector3(0.16,0.173,0.105),"bc8b50")
				shapes.box(root,bar+Vector3.RIGHT*side*4.5*unit,Vector3(0.069,0.106,unit*2.5),"c7955a")
			for z: int in [-3,0,3]:
				var lace := top+Vector3(end*5*unit,0,z*unit)
				shapes.box(root,lace,Vector3(unit*3.6,0.054,0.064),"c7955a")
			for x: int in [-4,4]:
				var foot := top+Vector3(x*unit,0,end*6*unit)
				shapes.box(root,foot,Vector3(2.2*unit,0.125,2.4*unit),fur)
		shapes.box(root,top,Vector3(4*unit,0.11,14*unit),edge)
		shapes.box(root,top+Vector3.BACK*7*unit,Vector3(0.081,0.086,unit*2.3),"c7955a")
		for j: int in 12:
			var width := float([10,9,8,8,9,10,10,9,8,7,9,10][j])*unit
			var strip := top+Vector3.BACK*(j-5.5)*unit
			shapes.box(root,strip,Vector3(width,0.14,unit),edge)
			shapes.box(root,strip+Vector3.UP*0.066,Vector3(width-unit,0.054,unit),fur)
			if (j+i)%3!=0:
				shapes.box(root,strip+Vector3(0,0.103,0),Vector3(unit*(2+j%3),0.036,unit),fleece.lightened(0.22).to_html(false))


## The serpent follows the actual hip caps. The neck turns out along
## the eave so the mouth, antlers and whiskers read in either view.
func _dragon(toe: Vector3, mirror: Vector3) -> void:
	var gilt := shapes.color(data["corner_beasts"])
	var gold := gilt.to_html(false)+glaze
	var light := gilt.lightened(0.54).to_html(false)+glaze
	var copper := gilt.lerp(Color("963811"),0.56).to_html(false)
	var shade := gilt.lerp(Color("421619"),0.8).to_html(false)
	var out := Vector3.RIGHT*mirror.x
	var neck := toe*mirror
	var last := neck+Vector3.UP*0.14
	for i: int in mini(4,shoulder_tiles.size()):
		var rise_y := 0.29 if i==0 or i==3 else 0.11
		var scale := shoulder_tiles[i]*mirror+Vector3.UP*rise_y
		var width := 0.44-0.061*i
		var middle := (last+scale)*0.5
		# A dark belly runs under overlapping gilt scales.
		var link := Vector3(width,absf(last.y-scale.y)+0.24,width)
		shapes.box(root,middle,link,shade)
		shapes.box(root,middle+Vector3.UP*0.11,link-Vector3.UP*0.05,copper)
		shapes.box(root,scale,Vector3(width,0.37,width),gold)
		shapes.box(root,scale+Vector3.UP*0.22,Vector3(width*0.43,0.15,width*0.43),light)
		last = scale
	shapes.box(root,neck+Vector3.UP*0.31,Vector3(0.46,0.66,0.45),copper)
	for plate: int in 3:
		var chin := neck+out*(0.17+0.03*plate)+Vector3.UP*(0.17+0.135*plate)
		shapes.box(root,chin,Vector3(0.18,0.108,0.32),gold)
	var brow := neck+out*0.14+Vector3.UP*0.82
	shapes.box(root,brow,Vector3(0.54,0.49,0.51),gold)
	shapes.box(root,brow+out*0.39,Vector3(0.55,0.18,0.37),gold)
	shapes.box(root,brow+out*0.65+Vector3.UP*0.055,Vector3(0.16,0.20,0.42),light)
	shapes.box(root,brow+out*0.31-Vector3.UP*0.17,Vector3(0.21,0.18,0.30),shade)
	shapes.box(root,brow+out*0.35-Vector3.UP*0.29,Vector3(0.54,0.11,0.31),copper)
	for flank: float in [-1.0,1.0]:
		var cheek := Vector3.BACK*flank
		var eye := brow+out*0.162+cheek*0.256+Vector3.UP*0.081
		shapes.box(root,eye,Vector3(0.139,0.138,0.054),"371411")
		shapes.box(root,eye+out*0.03+cheek*0.03+Vector3.UP*0.02,Vector3(0.042,0.042,0.016),"fff4be")
		shapes.box(root,eye-out*0.065+Vector3.UP*0.112,Vector3(0.29,0.086,0.109),light)
		shapes.box(root,brow+out*0.661+cheek*0.119+Vector3.UP*0.156,Vector3(0.085,0.023,0.08),shade)
		shapes.box(root,brow+out*0.556+cheek*0.135-Vector3.UP*0.143,Vector3(0.07,0.135,0.075),light)
		# Forked horns and the three locks of a swept mane.
		var horn := brow-out*0.105+cheek*0.164
		shapes.box(root,horn+Vector3.UP*0.331,Vector3(0.127,0.207,0.125),copper)
		shapes.box(root,horn-out*0.162+Vector3.UP*0.448,Vector3(0.434,0.104,0.123),gold)
		for tine: int in 2:
			var tip := horn-out*(0.123+0.245*tine)+Vector3.UP*(0.531+0.068*tine)
			shapes.box(root,tip,Vector3(0.086,0.153+0.15*tine,0.092),light)
		for tuft: int in 3:
			var hair := brow+cheek*0.206-out*(0.20+tuft*0.062)+Vector3.UP*(0.156-0.174*tuft)
			shapes.box(root,hair,Vector3(0.48,0.18,0.163),copper)
			shapes.box(root,hair-out*0.24+Vector3.UP*0.051,Vector3(0.165,0.114,0.125),gold)
		var wisp := brow+out*0.487+cheek*0.304
		shapes.box(root,wisp,Vector3(0.062,0.068,0.281),gold)
		shapes.box(root,wisp-out*0.156+cheek*0.128,Vector3(0.35,0.067,0.071),light)
		shapes.box(root,wisp-out*0.31+cheek*0.128+Vector3.UP*0.059,Vector3(0.067,0.162,0.069),gold)


## A lotus bud on a stepped seat at the centre of the high ridge.
func _lotus() -> void:
	var base := Vector3(0,ridge_top,ridge_z)
	var metal := String(data.get("bell","d8ad47"))
	shapes.box(root,base,Vector3(1.13,0.20,0.63),rim)
	shapes.box(root,base+Vector3.UP*0.14,Vector3(0.93,0.13,0.56),metal)
	shapes.box(root,base+Vector3.UP*0.316,Vector3(0.54,0.25,0.49),rim)
	for side: Vector3 in [Vector3.RIGHT,Vector3.BACK,Vector3.LEFT,Vector3.FORWARD]:
		var petal := base+Vector3.UP*0.45+side*0.238
		shapes.box(root,petal,Vector3(0.31,0.20,0.31),cap)
		shapes.box(root,petal+side*0.144+Vector3.UP*0.15,Vector3(0.183,0.15,0.183),metal)
	shapes.box(root,base+Vector3.UP*0.72,Vector3(0.397,0.42,0.397),"418780"+glaze)
	shapes.box(root,base+Vector3.UP*0.969,Vector3(0.29,0.142,0.29),metal)
	shapes.box(root,base+Vector3.UP*1.134,Vector3(0.132,0.212,0.132),cap)


## Hammered copper eagle anchored astride a glazed ridge. Each wing
## sweeps up in three tiers, with daylight between the longest flight feathers.
func _ridge_eagle() -> void:
	var gilt := shapes.color(data.get("bell","cb9142"))
	var bronze := gilt.darkened(0.39).to_html(false)
	var gold := gilt.to_html(false)
	var shine := gilt.lightened(0.41).to_html(false)
	var seat := Vector3(0,ridge_top,ridge_z)
	shapes.box(root,seat,Vector3(1.12,0.21,0.61),rim)
	shapes.box(root,seat+Vector3.UP*0.14,Vector3(0.94,0.096,0.51),gold)
	shapes.box(root,seat+Vector3.UP*0.57,Vector3(0.43,0.71,0.46),bronze)
	shapes.box(root,seat+Vector3(0,0.59,0.144),Vector3(0.36,0.49,0.31),gold)
	shapes.box(root,seat+Vector3(0,1.005,0.118),Vector3(0.376,0.32,0.42),shine)
	shapes.box(root,seat+Vector3(0,0.95,0.413),Vector3(0.19,0.135,0.207),gold)
	shapes.box(root,seat+Vector3(0,0.848,0.494),Vector3(0.125,0.115,0.088),bronze)
	for side: float in [-1.0,1.0]:
		shapes.box(root,seat+Vector3(0.19*side,1.034,0.219),Vector3(0.029,0.072,0.079),rim)
		for j: int in 3:
			var foot := seat+Vector3((0.177+j*0.071)*side,0.247,0.137)
			shapes.box(root,foot,Vector3(0.06,0.16-j*0.025,0.27),gold)
		for i: int in 7:
			var pin := seat+Vector3(side*(0.292+i*0.198),0.851+i*0.098,0)
			var length := 0.47 if i<3 else 0.68-0.107*(i-3)
			shapes.box(root,pin-Vector3.UP*length*0.5,Vector3(0.161,length,0.18),bronze)
			shapes.box(root,pin,Vector3(0.224,0.164,0.25),gold)
			shapes.box(root,pin+Vector3.UP*0.087,Vector3(0.197,0.032,0.15),shine)
			for front: float in [-1.0,1.0]:
				var barb := pin+Vector3(0,-length*0.47,0.096*front)
				shapes.box(root,barb,Vector3(0.083,length*0.74,0.064),gold)


## Iron saddles grip the ridge. The terminal plates carry a small gilt
## pine on each cheek and sweep up into a pair of wind-split branches.
func _iron_saddles() -> void:
	var plate := String(data.get("iron","3c5353"))
	var gilt := String(data.get("bell","be9150"))
	var crest := Vector3(0,ridge_top,ridge_z)
	var bays := maxi(1,roundi(ridge_length/1.6))
	for i: int in range(1,bays):
		var strap := crest+Vector3.RIGHT*(float(i)/bays-0.5)*ridge_length
		shapes.box(root,strap-Vector3.UP*0.12,Vector3(0.16,0.35,0.48),plate)
		shapes.box(root,strap+Vector3.UP*0.073,Vector3(0.08,0.065,0.17),gilt)
	for end: float in [-1.0,1.0]:
		var out := Vector3.RIGHT*end
		var foot := crest+out*(ridge_length/2-0.15)
		shapes.box(root,foot-Vector3.UP*0.11,Vector3(0.82,0.37,0.55),rim)
		shapes.box(root,foot+Vector3.UP*0.30,Vector3(0.59,0.56,0.43),plate)
		shapes.box(root,foot+Vector3.UP*0.56,Vector3(0.73,0.12,0.49),cap)
		for side: float in [-1.0,1.0]:
			var cheek := foot+Vector3(0,0.14,0.222*side)
			shapes.box(root,cheek+Vector3.UP*0.15,Vector3(0.067,0.37,0.04),gilt)
			for i: int in 3:
				shapes.box(root,cheek+Vector3.UP*(0.067+i*0.12),Vector3(0.43-0.125*i,0.07,0.049),gilt)
		for i: int in 4:
			var branch := foot+out*(0.13+i*0.106)+Vector3.UP*(0.68+0.154*i)
			shapes.box(root,branch,Vector3(0.38-i*0.071,0.18,0.33-i*0.05),plate if i<3 else gilt)
			if i<2:
				shapes.box(root,branch-out*0.38,Vector3(0.18,0.19,0.20),cap)


func _profile(t: float) -> float:
	if material=="kingfisher_pan":
		return pow(1.0-t,1.93)
	return 1.0-smoothstep(0.0,1.0,t) if form=="juanpeng" else pow(1.0-t,1.46)


## Short red posts between the lower roof and the upper rafters. Each
## projecting arm supports a wider pair of blocks under the next beam.
func _brackets(span: Vector2, h: float, height: float) -> void:
	var gold := String(data.get("bell","bf914a"))
	var centre := Vector3.UP*(h+height)
	shapes.box(root,centre-Vector3.UP*height*0.5,Vector3(span.x,height,span.y),shapes.color(timber).darkened(0.54).to_html(false))
	for out: Vector3 in [Vector3.RIGHT,Vector3.LEFT,Vector3.BACK,Vector3.FORWARD]:
		var along := Vector3(out.z,0,-out.x)
		var width := span.x if out.z!=0 else span.y
		var depth := span.y if out.z!=0 else span.x
		var n := maxi(2,roundi(width/1.48))
		var face := centre+out*depth*0.5
		var a := along.abs()
		var b := out.abs()
		shapes.box(root,face-Vector3.UP*0.17+out*0.17,a*(width+0.66)+b*0.39+Vector3.UP*0.31,timber)
		shapes.box(root,face-Vector3.UP*0.96+out*0.07,a*(width+0.26)+b*0.18+Vector3.UP*0.11,cap)
		for i: int in n+1:
			var p := face+along*(float(i)/n-0.5)*(width-0.31)
			shapes.box(root,p-Vector3.UP*0.69,Vector3(0.26,1.05,0.26),timber)
			shapes.box(root,p-Vector3.UP*0.83,Vector3(0.30,0.075,0.30),gold)
			shapes.box(root,p-Vector3.UP*0.68+out*0.17,a*0.54+b*0.36+Vector3.UP*0.19,cap)
			shapes.box(root,p-Vector3.UP*0.56+out*0.23,a*0.18+b*0.59+Vector3.UP*0.26,timber)
			for side: float in [-1.0,1.0]:
				shapes.box(root,p-Vector3.UP*0.45+along*0.29*side+out*0.24,a*0.26+b*0.27+Vector3.UP*0.28,gold)


## A pendant lotus cast into the drip tile. The outside petals climb
## back towards the eave, leaving a single point to shed the water.
func _lotus_drip(mouth: Vector3, fall: Vector3, across: Vector3) -> void:
	var at := mouth+fall*0.101-Vector3.UP*0.136
	var depth := fall.abs()
	shapes.box(root,at,across*1.32+depth*0.14+Vector3.UP*0.18,timber)
	shapes.box(root,at-Vector3.UP*0.12,across*0.68+depth*0.17+Vector3.UP*0.20,timber+glaze)
	shapes.box(root,at+fall*0.082-Vector3.UP*0.19,across*0.35+depth*0.10+Vector3.UP*0.26,cap)
	for side: float in [-1.0,1.0]:
		var petal := at+across*0.51*side+fall*0.074
		shapes.box(root,petal,across*0.43+depth*0.088+Vector3.UP*0.14,cap)
		shapes.box(root,petal-across*0.21*side-Vector3.UP*0.10,across*0.24+depth*0.095+Vector3.UP*0.11,cap)


## The first hip cap carries the open jaws. Start the file of smaller
## beasts one course higher so no animal stands inside the casting.
func _dragon_spout(p: Vector3, out: Vector3, metal: String) -> void:
	var side := Vector3(out.x,0,-out.z)
	var neck := p+Vector3.UP*0.36
	var jaw := neck+out*0.325
	shapes.box(root,neck,Vector3(0.47,0.35,0.47),rim)
	shapes.box(root,neck+out*0.12+Vector3.UP*0.15,Vector3(0.49,0.22,0.49),metal)
	shapes.box(root,jaw,Vector3(0.39,0.25,0.39),timber)
	shapes.box(root,jaw+Vector3.UP*0.145,Vector3(0.46,0.145,0.46),cap)
	shapes.box(root,jaw-Vector3.UP*0.113,Vector3(0.43,0.085,0.43),metal)
	for sign_x: float in [-1.0,1.0]:
		var eye := neck+out*0.14+sign_x*side*0.233+Vector3.UP*0.23
		shapes.box(root,eye,Vector3(0.123,0.136,0.123),timber)
		shapes.box(root,eye+Vector3.UP*0.089,Vector3(0.18,0.083,0.18),cap)
		var horn := eye-out*0.16+Vector3.UP*0.114
		shapes.box(root,horn,Vector3(0.188,0.245,0.188),metal)
		shapes.box(root,horn-out*0.076+Vector3.UP*0.15,Vector3(0.135,0.148,0.135),cap)


## 鸱吻. The jaws close round the last coping tile. A stepped fan
## sweeps up behind each eye and curls back over the gilded brow.
func _chiwen(p: Vector3, out: Vector3, dark: String, gold: String) -> void:
	var jaw := p+out*0.109
	shapes.box(root,jaw,Vector3(0.67,0.81,0.68),rim)
	shapes.box(root,p-out*0.28+Vector3.UP*0.07,Vector3(0.84,0.20,0.72),gold)
	shapes.box(root,p-out*0.28-Vector3.UP*0.36,Vector3(0.74,0.14,0.65),cap)
	for side: float in [-1.0,1.0]:
		var face := Vector3.BACK*side
		var cheek := jaw+face*0.343
		shapes.box(root,cheek+Vector3.UP*0.08,Vector3(0.59,0.52,0.112),cap)
		shapes.box(root,cheek-out*0.55-Vector3.UP*0.05,Vector3(0.14,0.23,0.10),gold)
		shapes.box(root,cheek+face*0.07+Vector3.UP*0.17,Vector3(0.175,0.18,0.111),dark)
		shapes.box(root,cheek+face*0.054+Vector3.UP*0.316,Vector3(0.49,0.109,0.16),gold)
	for i: int in 7:
		var x := 0.53-0.053*(i-2)*(i-2)
		var plume := p+out*x+Vector3.UP*(0.24+0.20*i)
		var breadth := 0.61-0.055*i
		shapes.box(root,plume,Vector3(0.64,0.212,breadth),rim)
		shapes.box(root,plume-out*0.075,Vector3(0.37,0.183,breadth+0.09),cap)
		shapes.box(root,plume+out*0.324+Vector3.UP*0.074,Vector3(0.142,0.23,breadth*0.7),gold)


## Give the two ridge tails a fish's jaw, flared cheeks and scales.
## The casting wraps around the standard ridge ends, facing inwards.
func _ridge_castings() -> void:
	var metal := shapes.color(data["ridge_ends"])
	var dark := metal.darkened(0.44).to_html(false)
	var gold := metal.lightened(0.36).to_html(false)
	var base := Vector3(0,ridge_top,ridge_z)
	for end: float in [-1.0,1.0]:
		var p := base+Vector3.RIGHT*end*ridge_length*0.5
		if glazed_eaves=="dragon" and ridge_length>3.2:
			_chiwen(p,Vector3.RIGHT*end,dark,gold)
			continue
		shapes.box(root,p+Vector3(-end*0.12,0.09,0),Vector3(0.66,0.18,0.46),dark)
		shapes.box(root,p+Vector3(-end*0.34,0.23,0),Vector3(0.26,0.16,0.38),gold)
		shapes.box(root,p+Vector3(end*0.16,0.36,0),Vector3(0.16,0.38,0.34),cap)
		for side: float in [-1.0,1.0]:
			shapes.box(root,p+Vector3(-end*0.055,0.31,side*0.155),Vector3(0.36,0.27,0.15),gold)
			shapes.box(root,p+Vector3(-end*0.125,0.30,side*0.24),Vector3(0.095,0.099,0.04),dark)
			shapes.box(root,p+Vector3(end*0.088,0.49,side*0.16),Vector3(0.16,0.16,0.11),metal.to_html(false))
		for i: int in 3:
			shapes.box(root,p+Vector3(end*(0.19-0.15*i),0.56+0.155*i,0),Vector3(0.17,0.23,0.18),gold)


## Split stone. A thin light arris on the downhill edge, lichen in damp
## patches on the uphill lap. Only the exposed face takes the stone colour.
func _flag(p: Vector3, size: Vector2, mark: int, stones: Array, out: Vector3, shoulder: bool) -> void:
	var tint := shapes.color(stones[mark%stones.size()]) if not stones.is_empty() else clay
	var along := Vector3(out.z,0,-out.x)
	var offset := out*(0.014+0.017*(mark%5))
	var at := p+offset+Vector3.UP*(0.032+0.005*((mark/7)%5))
	var extent := Vector3(size.x-0.015,0.112,size.y-0.015)+out.abs()*0.087
	shapes.box(root,at,extent,tint.to_html(false))
	var width := extent.dot(along.abs())
	if shoulder:
		shapes.box(root,at+Vector3.UP*0.11,Vector3(size.x,0.13,size.y),cap)
	elif mark%5<3:
		var lip := at+out*(extent.dot(out.abs())*0.5)+Vector3.UP*0.022
		shapes.box(root,lip,along.abs()*width*0.72+Vector3.UP*0.046+out.abs()*0.021,tint.lightened(0.19).to_html(false))
	# Weigh down the odd loose slab or splint a split with two offcuts.
	if not shoulder and width>0.6 and mark%19==0:
		shapes.box(root,at+Vector3.UP*0.105,Vector3(0.30,0.13,0.21),rim)
		shapes.box(root,at+Vector3(0.06,0.175,0),Vector3(0.18,0.05,0.16),cap)
	elif form=="saltbox" and width>0.6 and mark%11==0:
		for sign_x: float in [-1.0,1.0]:
			shapes.box(root,at+Vector3(0.12*sign_x,0.081,0),Vector3(0.19,0.06,size.y+0.03),"ae8455")
	if shoulder or facade==null or facade.noise==null:
		return
	var world := root.global_transform*p
	var damp := facade.noise.get_noise_2d(world.x*17.0,world.z*17.0)
	if damp+0.26*float((mark/5)%13)/13.0>0.61-float(data.get("mossy",0.18)):
		var moss := shapes.color(data.get("moss","657a3c"))
		var tuft := at+along*(mark%5-2)*width*0.095-out*0.063+Vector3.UP*0.07
		var pad := along.abs()*width*(0.23+0.11*(mark%4))+out.abs()*0.17+Vector3.UP*0.05
		shapes.box(root,tuft,pad,moss.darkened(0.065*(mark%5)).to_html(false))
		if mark%3!=0:
			shapes.box(root,tuft+along*width*0.11+out*0.085,Vector3(0.11,0.077,0.12),moss.lightened(0.10).to_html(false))
		if mark%8==0:
			shapes.box(root,tuft+along*0.07+Vector3.UP*0.1,Vector3(0.05,0.2,0.05),"8c9b4a")


## Straw in overlapping sheaves, with a binding pole partway up each face.
## A worn patch exposes the supporting lath instead of a floating straw end.
func _bundle(p: Vector3, size: Vector2, mark: int, straw: Array, side: float, row: int, run: int, col: int) -> void:
	var hue := shapes.color(straw[mark%straw.size()]) if not straw.is_empty() else clay
	# Fresh straw replacing a few neighbouring bundles at the sunward eave.
	if data.has("patch") and not thatch.is_empty() and p.z>0.0 and row<3 and p.x>size.x*0.75 and p.x<size.x*(5-row):
		hue = shapes.color(data["patch"]).darkened(0.05*(mark%3))
	var binding := row==run/2
	if not binding and row>0 and row<run-1 and mark%997<float(data.get("holes",0.0))*997:
		shapes.box(root,p,Vector3(size.x,0.04,size.y),"2b2119")
		shapes.box(root,p+Vector3.UP*0.05,Vector3(0.08,0.08,size.y),timber)
		return
	var centre := p+Vector3(0,0.046,side*(0.042+0.015*(mark%4)))
	shapes.box(root,centre,Vector3(size.x,0.146,size.y+0.085),hue.to_html(false))
	var fringe := centre+Vector3(0,-0.065,side*size.y*0.5)
	shapes.box(root,fringe,Vector3(size.x*0.82,0.15 if row>0 else 0.27,0.115),hue.darkened(0.17).to_html(false))
	var weighted: bool = thatch=="poles" or data.get("ballast",false)
	if weighted:
		# Short logs across the slope hold the thatch against the wind.
		# The gaps follow the timber ends, independent of the bundle joints.
		if col%5==1 or col%5==2 and mark%7==3:
			var x := -0.09 if col%5==1 else -size.x*0.5
			var at := centre+Vector3(x,0.14,0)
			var wood := "78432a" if col%5==1 else "955e34"
			shapes.box(root,at,Vector3(0.13,0.14,size.y+0.11),wood)
			shapes.box(root,at+Vector3(0,0.064,0),Vector3(0.056,0.043,size.y+0.08),"b87941")
			if binding or row==1:
				shapes.box(root,at,Vector3(0.166,0.202,0.08),"dfa960")
		if mark%7==0 and row>0:
			var rock := centre+Vector3(0,0.122,0)
			shapes.box(root,rock,Vector3(0.30,0.124,0.23),"785744")
			shapes.box(root,rock+Vector3(0.02,0.064,0),Vector3(0.206,0.061,0.148),"9b8265")
		if row==0:
			for k: int in 5:
				var drop := 0.10+0.05*((mark>>(3*k))%6)
				var at := fringe+Vector3((k-2)*size.x*0.189,-drop*0.5,side*0.089)
				var tone: String = hue.to_html(false) if straw.is_empty() else straw[(mark+k)%straw.size()]
				shapes.box(root,at,Vector3(size.x*0.17,drop,0.086),tone)
				if k%2==0:
					shapes.box(root,at+Vector3(0,-drop*0.3,side*0.046),Vector3(0.022,drop*0.83,0.036),"f4c566")
	var frayed: bool = not thatch.is_empty() or data.get("construction","")=="open_shed"
	if frayed and (row>0 or not weighted):
		# Uneven cut ends overhang each lap. Some strands break short
		# before the lashings, others fold over the riser into the shade.
		for k: int in 4:
			var fibre := (mark>>(4*k))%16
			if fibre<5 and row>0:
				continue
			var x := (k-1.5)*size.x*0.247
			var reach := size.y*0.52+0.013*fibre
			var shade := hue.lightened(0.076*(fibre%4))
			var at := centre+Vector3(x,0.081+0.011*(fibre%3),side*(reach-0.06)*0.5)
			shapes.box(root,at,Vector3(size.x*0.20,0.056,reach+0.12),shade.to_html(false))
			if fibre>9 or row==0:
				var drop := 0.12+0.035*(fibre%6) if row==0 else 0.075+0.027*(fibre%4)
				var tail := at+Vector3(0,-drop*0.5,side*reach*0.5)
				shapes.box(root,tail,Vector3(size.x*0.19,drop,0.095),shade.darkened(0.105).to_html(false))
	if binding:
		shapes.box(root,p+Vector3.UP*0.16,Vector3(size.x,0.10,0.12),timber)
		if col%4==1:
			shapes.box(root,p+Vector3.UP*0.16,Vector3(0.095,0.16,0.17),"c59856")
	elif mark%3!=0 and not frayed:
		var straw_at := centre+Vector3(((mark/4)%3-1)*0.095,0.076,0.05*side)
		shapes.box(root,straw_at,Vector3(0.055,0.018,size.y*0.87),hue.lightened(0.22).to_html(false))


## The split shakes are as wide as the bark that came off each trunk.
## New wood runs in a short patch below one of the binding poles.
func _pine_lap(p: Vector3, size: Vector2, span: Vector2, mark: int, color: String) -> void:
	var out := signf(p.z)
	var bark := shapes.color(color)
	var repair := Vector2(p.x+span.x*0.17,p.z-span.y*0.24)
	if absf(repair.x)+absf(repair.y)*1.4<1.22+0.09*(mark%5):
		bark = shapes.color(data.get("patch","b77c46")).darkened(0.058*(mark%5))
	elif mark%7<3:
		bark = bark.darkened(0.065*(1+mark%3))
	var lip := 0.065+0.022*((mark>>5)%6)
	var thick := 0.092+0.012*((mark>>9)%5)
	var top := p+Vector3(0,thick-0.012,out*lip*0.5)
	var width := size.x-0.017
	var depth := size.y+lip
	shapes.box(root,top-Vector3.UP*thick*0.5,Vector3(width,thick,depth),bark.to_html(false))
	# A ragged, darker return, broken away in places to reveal the pale split.
	if mark%4!=1:
		var edge := top+Vector3(width*0.072,-thick*0.75,out*depth*0.5)
		shapes.box(root,edge,Vector3(width*0.77,thick*1.27,0.072),bark.darkened(0.28).to_html(false))
	if mark%5!=2:
		var split := top+Vector3(width*0.061*((mark>>6)%9-4),0.013,out*depth*0.1)
		var grain := bark.darkened(0.36) if mark%3 else bark.lightened(0.17)
		shapes.box(root,split,Vector3(width*0.13,0.036,depth*0.79),grain.to_html(false))
	if facade==null or facade.noise==null:
		return
	var spot := root.global_transform*p
	var wet := facade.noise.get_noise_2d(spot.x*24.0,spot.z*26.0)
	if wet+0.053*(mark%5)>0.74-float(data.get("mossy",0.21)):
		var moss := shapes.color(data.get("moss","717c40"))
		var clump := top+Vector3(0,0.035,-out*0.044)
		shapes.box(root,clump,Vector3(width*0.88,0.082,0.31),moss.darkened(0.23).to_html(false))
		shapes.box(root,clump+Vector3(width*0.15,0.057,out*0.06),Vector3(width*0.49,0.074,0.19),moss.to_html(false))
		if mark%3==1:
			shapes.box(root,clump+Vector3(-width*0.23,0.11,0),Vector3(0.065,0.19,0.062),"a9a04e")


## Cut ends and paired turns of hemp. The lower poles stop the stones
## from sliding downhill. The short upper poles leave the flue clear.
func _pine_pole(at: Vector3, length: float, radius: float, step_up: float = 0.0) -> void:
	var wood := shapes.color(timber)
	var d := radius*2.0
	shapes.box(root,at,Vector3(length,d,d*0.73),wood.lightened(0.15).to_html(false))
	shapes.box(root,at,Vector3(length+0.037,d*0.68,d),timber)
	for end: float in [-1.0,1.0]:
		var cut := at+Vector3.RIGHT*end*(length*0.5+0.024)
		shapes.box(root,cut,Vector3(0.058,d*0.73,d*0.71),"bc8a56")
		shapes.box(root,cut+Vector3.RIGHT*end*0.032,Vector3(0.023,radius,radius),"7e482c")
	var ties := maxi(2,roundi(length/2.5)+1)
	for i: int in ties:
		var knot := at+Vector3.RIGHT*(float(i)/(ties-1)-0.5)*(length-0.82)
		for turn: float in [-1.0,1.0]:
			var loop := knot+Vector3.RIGHT*turn*0.064
			shapes.box(root,loop,Vector3(0.091,d+0.049,d+0.044),"bb8e53" if turn>0 else "926439")
		shapes.box(root,knot+Vector3(0,radius+0.027,0.065),Vector3(0.154,0.102,0.123),"d5ad6f")
		if i==ties-1:
			continue
		var gap := (length-0.82)/(ties-1)
		var mark := Shapes.place_seed(i,roundi(at.z*10.0))
		if mark%3!=1:
			var peel := knot+Vector3(gap*0.41,radius,0)
			shapes.box(root,peel,Vector3(gap*(0.17+0.064*(mark%5)),0.026,d*0.32),"a5693d")
		if at.z==ridge_z or mark%5==3:
			continue
		# Sit the weight on the next lap, whose rise is greater near the ridge.
		var stone := knot+Vector3(gap*(0.26+0.096*(mark%6)),step_up-0.041,-signf(at.z)*0.31)
		var width := 0.37+0.072*((mark>>5)%5)
		shapes.box(root,stone,Vector3(width,0.21,0.349),"706352")
		shapes.box(root,stone+Vector3(0.04,0.13,0),Vector3(width*0.69,0.105,0.24),"958773")


## A horned trophy on the projecting end of the ridge. Just the two
## torn strips of cloth move. The skull cuts away with the gable.
func _pine_ridge(seat: float, span: float, air: VoxelAmbience) -> void:
	var beam := Vector3(0,seat+0.30,ridge_z)
	for side: float in [-1.0,1.0]:
		shapes.box(root,beam+Vector3(0,-0.134,side*0.208),Vector3(span+0.25,0.221,0.24),timber)
	_pine_pole(beam,span+0.86,0.237)
	ridge_top = beam.y + 0.237
	var brow := beam+Vector3(-span*0.5-0.44,0.20,0)
	shapes.box(root,brow,Vector3(0.48,0.44,0.69),"c5a779")
	shapes.box(root,brow+Vector3(0,0.22,0),Vector3(0.38,0.167,0.53),"ead5a6")
	shapes.box(root,brow+Vector3(-0.24,-0.153,0),Vector3(0.322,0.382,0.32),"dfc48e")
	shapes.box(root,brow+Vector3(-0.277,-0.36,0),Vector3(0.262,0.132,0.254),"b89163")
	for side: float in [-1.0,1.0]:
		var eye := brow+Vector3(-0.24,0.0,side*0.241)
		shapes.box(root,eye,Vector3(0.097,0.165,0.138),"2c1e19")
		shapes.box(root,eye+Vector3(0,0.134,0),Vector3(0.164,0.126,0.224),"f0d6a2")
		shapes.box(root,brow+Vector3(-0.406,-0.255,side*0.072),Vector3(0.038,0.119,0.058),"51331e")
		var horn := brow+Vector3(0.063,0.122,side*0.414)
		shapes.box(root,horn,Vector3(0.227,0.194,0.36),"987251")
		shapes.box(root,horn+Vector3(0.059,0.113,side*0.23),Vector3(0.19,0.22,0.252),"d3af72")
		shapes.box(root,horn+Vector3(0.124,0.277,side*0.327),Vector3(0.13,0.232,0.144),"f2d29a")
		shapes.box(root,horn,Vector3(0.315,0.275,0.153),"b33e28")
		var rag := Node3D.new()
		rag.position = horn-Vector3.UP*0.106
		root.add_child(rag)
		var drop := 0.83+side*0.147
		shapes.box(rag,Vector3(0,-drop*0.48,0),Vector3(0.077,drop,0.211),"a22c24")
		shapes.box(rag,Vector3(-0.04,-drop*0.54,0.046),Vector3(0.037,drop*1.19,0.085),"cf4d2e")
		if air!=null:
			air.flutter(rag,side*1.06)


## Overlap the lower row, staggering the joints of bark shingles and split stone.
func _lap(p: Vector3, size: Vector2, mark: int, i: int, j: int, color: String, boards: bool) -> void:
	var out := 1.0 if form=="shed" else signf(p.z)
	var lip := 0.022*(mark%4)
	var center := p+Vector3(0,0.035,out*(0.04+lip))
	shapes.box(root,center,Vector3(size.x-0.015,0.084,size.y+0.10),color)
	if boards:
		if mark%3!=0:
			var grain := center+Vector3(size.x*((mark%5)-2)*0.15,0.044,0.04*out)
			shapes.box(root,grain,Vector3(0.045,0.014,size.y*0.79),rim)
		if j%5==1:
			shapes.box(root,p+Vector3.UP*0.12,Vector3(size.x,0.105,0.14),timber)
			if i%6==1:
				shapes.box(root,p+Vector3.UP*0.12,Vector3(0.074,0.15,0.18),"947452")
	elif mark%7==0:
		shapes.box(root,center+Vector3.UP*0.07,Vector3(size.x*0.68,0.074,0.20),rim)


## Rolled straw protects the join where two slopes meet. On exposed
## roofs crossed poles straddle the roll and pinch the ridge beam.
func _straw_ridge(seat: float, span: float) -> void:
	var anchor := Vector3(0,seat,ridge_z)
	var forks := thatch=="forks"
	var count := maxi(2,ceili(span/0.42))
	var step := span/count
	var ties := maxi(2,roundi(span/1.8))
	for i: int in count:
		var p := anchor+Vector3.RIGHT*((i+0.5)*step-span*0.5)
		var straw := clay.lightened(0.08*(i%3))
		shapes.box(root,p+Vector3.UP*0.18,Vector3(step,0.25,0.63),straw.to_html(false))
		shapes.box(root,p+Vector3.UP*0.32,Vector3(step,0.13,0.46),straw.lightened(0.12).to_html(false))
		if not forks and i%2==0:
			shapes.box(root,p+Vector3.UP*0.22,Vector3(0.074,0.37,0.67),timber)
	var beam := anchor+Vector3.UP*0.42
	shapes.box(root,beam,Vector3(span+0.29,0.14,0.19),timber)
	if not forks:
		return
	for i: int in ties:
		var knot := beam+Vector3.RIGHT*((float(i)/(ties-1)-0.5)*(span-0.45))
		for side: float in [-1.0,1.0]:
			# Cut ends rise above the binding just a few voxel steps.
			for k: int in range(-4,4):
				var p := knot+Vector3(side*0.058,k*0.12,k*0.115*side)
				shapes.box(root,p,Vector3(0.14,0.19,0.18),timber)
		shapes.box(root,knot,Vector3(0.31,0.23,0.29),"b18b54")
		shapes.box(root,knot+Vector3.UP*0.068,Vector3(0.33,0.042,0.315),"e6ba70")


func _tie_ridge(seat: float, span: float) -> void:
	shapes.box(root,Vector3(0,seat+0.18,ridge_z),Vector3(span+0.36,0.26,0.32),timber)
	var ties := maxi(2,ceili(span/1.42))
	for i: int in ties:
		var p := Vector3(((i+0.5)/ties-0.5)*span,seat+0.18,ridge_z)
		shapes.box(root,p,Vector3(0.13,0.30,0.37),"95714a")
		shapes.box(root,p+Vector3.UP*0.13,Vector3(0.20,0.12,0.12),"c19d63")


## Hook the bells onto the last solid course, even where the corners lift.
func _pendant(p: Vector3, out: Vector3, size: Vector2, index: int, pent: bool, h: float, shoulder: bool) -> void:
	if glazed_pans:
		if material=="dragon_pan" and shoulder and not pent:
			# A short crossbar under each jaw, three bells on individual cords.
			var rail := p+out*size.y*0.42-Vector3.UP*0.392
			shapes.box(root,rail,Vector3(1.03,0.104,0.14),timber)
			for hook: int in range(-1,2):
				var at := rail+Vector3.RIGHT*hook*0.435
				shapes.box(root,at,Vector3(0.088,0.154,0.155),data.get("bell","d8ad47"))
				pendants.append(at-Vector3.UP*0.057)
			return
		if not shoulder and (not pent or index%6!=3):
			return
	else:
		var spacing := 0.61 if pent or form=="shed" or data.has("skirt") else 1.18
		var pitch := size.x if out.z!=0 else size.y
		if floori((index+1)*pitch/spacing)==floori(index*pitch/spacing):
			return
	if out.z>0 and absf(p.x)<1.62 and data.has("signboard") and pent and h<4.0:
		return
	pendants.append(p+out*0.5*(size.y if out.z!=0 else size.x)-Vector3.UP*0.34)


func _corner(p: Vector3, out: Vector3, metal: String) -> void:
	shapes.box(root,p+Vector3.UP*0.26,Vector3(0.37,0.16,0.36),metal)
	shapes.box(root,p+out*0.15+Vector3.UP*0.43,Vector3(0.19,0.26,0.19),metal)
	shapes.box(root,p+out*0.22+Vector3.UP*0.55,Vector3(0.24,0.12,0.23),metal)
	shapes.box(root,p-out*0.19+Vector3.UP*0.35,Vector3(0.095,0.20,0.10),metal)


func _tile(mark: int, p: Vector3) -> String:
	var color := clay.lightened(0.04+0.025*(mark%5))
	if worn>0.0:
		var spot := root.global_transform*p
		var patch := facade.noise.get_noise_2d(spot.x*9+400,spot.z*9) if facade!=null else 0.0
		if mark%997 < 997*worn*clampf(1.0+patch*2.0,0.0,2.5):
			color = color.lerp(shapes.color(palette[(mark/1000)%palette.size()]),0.69)
	return color.to_html(false)+glaze


func _eave(at: Vector3, out: Vector3, width: float, trim: bool) -> void:
	var front := out.z!=0
	var fascia := Vector3(width,0.23,0.23) if front else Vector3(0.23,0.23,width)
	shapes.box(root,at-out*0.115-Vector3.UP*0.28,fascia,timber)
	var rafter := Vector3(0.14,0.135,0.44) if front else Vector3(0.44,0.135,0.14)
	shapes.box(root,at-out*0.13-Vector3.UP*0.44,rafter,timber)
	if trim:
		var edge := Vector3(width,0.13,0.12) if front else Vector3(0.12,0.13,width)
		shapes.box(root,at-Vector3.UP*0.11,edge,rim)
		var band := Vector3(width,0.045,0.055) if front else Vector3(0.055,0.045,width)
		shapes.box(root,at-Vector3.UP*0.24,band,data.get("bell","aa7546"))
		shapes.box(root,at+out*0.065-Vector3.UP*0.095,Vector3(0.125,0.125,0.125),cap)

## Stepped plaster fire walls. Each shoulder starts high enough to clear
## the tiles at its uphill edge and wears its own courses of coping.
func _fire_gable(at: Vector3, deep: float, plaster: String) -> void:
	var step := deep/5.0
	for i: int in range(-2,3):
		var t := maxf(0.0,(absi(i)-0.5)*0.4)
		var high := rise*_profile(t)+0.68
		var base := at+Vector3.BACK*i*step
		shapes.box(root,base+Vector3.UP*high*0.5,Vector3(0.32,high,step+0.005),plaster)
		var top := base+Vector3.UP*high
		shapes.box(root,top-Vector3.UP*0.12,Vector3(0.37,0.072,step),rim)
		shapes.box(root,top,Vector3(0.52,0.14,step+0.13),rim)
		var count := ceili(step/0.31)
		for j: int in count:
			var seat := top+Vector3(0,0.11,((j+0.5)/count-0.5)*step)
			shapes.box(root,seat,Vector3(0.55,0.10,step/count-0.012),cap)
		if i==0:
			# Three narrow brick vents under the highest coping.
			var vent := top+Vector3(signf(at.x)*0.16,-0.69,0)
			for slot: int in range(-1,2):
				shapes.box(root,vent+Vector3.BACK*slot*0.23,Vector3(0.045,0.37,0.105),rim)
			shapes.box(root,vent+Vector3.DOWN*0.22,Vector3(0.18,0.09,0.85),cap)
		else:
			var end := top+Vector3.BACK*signi(i)*(step/2+0.05)
			shapes.box(root,end+Vector3.UP*0.13,Vector3(0.34,0.30,0.21),rim)
			shapes.box(root,end+Vector3.UP*0.30,Vector3(0.42,0.09,0.26),cap)


## A short, raised smoke hood over the ridge, with soot behind the louvres
## and a broad drip edge on either side.
func _ridge_vent(h: float, span: float, air: VoxelAmbience) -> void:
	var bays := maxi(2,roundi(span/0.88))
	var seat := Vector3.UP*h
	shapes.box(root,seat+Vector3.UP*0.42,Vector3(span,1.0,0.94),"251f1b")
	var count := ceili((span+0.56)/0.34)
	var pitch := (span+0.56)/count
	for side: float in [-1.0,1.0]:
		for i: int in bays+1:
			var x := span*(float(i)/bays-0.5)
			shapes.box(root,seat+Vector3(x,0.48,side*0.53),Vector3(0.13,1.14,0.15),timber)
		for j: int in 3:
			shapes.box(root,seat+Vector3(0,0.35+0.21*j,0.53*side),Vector3(span,0.085,0.24),timber)
		for course: int in 3:
			var centre := seat+Vector3(0,1.26-0.135*course,(course+0.5)*0.32*side)
			shapes.box(root,centre,Vector3(span+0.56,0.16,0.32),rim)
			for j: int in count:
				var at := centre+Vector3((j+0.5-count*0.5)*pitch,0.11,0)
				var tone := cap
				if material=="iron_sheet":
					# Soot is thickest above the central louvres. Two iron
					# straps hold the hood down across all three courses.
					var mark := Shapes.place_seed(j,course,int(side))
					var soot := 0.37*(1.0-absf(at.x)/span*1.8)
					tone = shapes.color(_tile(mark,at)).darkened(soot).to_html(false)
					if mini(j,count-1-j)==count/5:
						var steel := String(data.get("iron","2e2927"))
						shapes.box(root,at+Vector3.UP*0.019,Vector3(0.17,0.164,0.352),steel)
						shapes.box(root,at+Vector3.UP*0.12,Vector3(0.093,0.059,0.098),cap)
						if course==0 and side>0:
							shapes.box(root,seat+Vector3(at.x,1.45,0),Vector3(0.17,0.234,0.31),steel)
				shapes.box(root,at,Vector3(pitch*0.90,0.08,0.32),tone)
	shapes.box(root,seat+Vector3.UP*1.44,Vector3(span+0.68,0.18,0.25),rim)
	if data.get("roof_stock","") == "roost":
		# Two birds share the hood. The third settles lower on the exposed ridge.
		var rail := seat+Vector3.UP*1.53
		_pigeon(air,rail+Vector3.LEFT*span*0.19,1.18,"bec1ba",0)
		if span>2.65:
			_pigeon(air,rail+Vector3.RIGHT*span*0.07,-1.91,"808c9e",1)
		var end := (span+0.68)*0.5
		if ridge_length*0.5-end>0.88:
			_pigeon(air,Vector3(-end-0.39,ridge_top,ridge_z),0.52,"aab3bc",2)


## Folded wings and feet stay in the roof batch. Only the heads move.
func _pigeon(air: VoxelAmbience, foot: Vector3, yaw: float, plumage: String, index: int) -> void:
	var saved := shapes.frame
	shapes.frame = saved*Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3.ONE*1.12),foot)
	shapes.box(root,Vector3(0,0.147,0),Vector3(0.182,0.168,0.279),plumage)
	shapes.box(root,Vector3(0,0.167,-0.198),Vector3(0.145,0.043,0.167),"41495f")
	for side: float in [-1.0,1.0]:
		shapes.box(root,Vector3(side*0.049,0.044,0),Vector3(0.022,0.088,0.033),"bf6946")
		shapes.box(root,Vector3(side*0.049,0.012,0.028),Vector3(0.047,0.023,0.082),"ce8350")
		shapes.box(root,Vector3(side*0.108,0.161,-0.052),Vector3(0.057,0.115,0.24),plumage)
		for stripe: int in 2:
			shapes.box(root,Vector3(side*0.112,0.166,-0.123+stripe*0.056),Vector3(0.061,0.117,0.026),"475365")
	var head := PigeonHead.new()
	head.name = "RidgePigeon%d" % index
	head.air = air
	head.index = index
	head.transform = shapes.frame.translated_local(Vector3(0,0.2,0.047))
	head.rest = head.basis
	root.add_child(head)
	shapes.frame = Transform3D.IDENTITY
	shapes.box(head,Vector3(0,0.027,0.04),Vector3(0.132,0.134,0.122),"366360")
	shapes.box(head,Vector3(0,0.104,0.071),Vector3(0.142,0.121,0.133),"536076")
	shapes.box(head,Vector3(0,0.086,0.162),Vector3(0.052,0.041,0.078),"e3aa69")
	shapes.box(head,Vector3(0,0.121,0.098),Vector3(0.154,0.028,0.024),"271d1a")
	shapes.frame = saved


class PigeonHead extends Node3D:
	var air: VoxelAmbience
	var rest: Basis
	var index: int
	var centre: Vector3
	var last := -1.0

	func _ready() -> void:
		if is_instance_valid(air) and air.is_inside_tree():
			centre = air.to_local(global_position)

	func _process(_delta: float) -> void:
		if not is_instance_valid(air) or air.clock == last or not is_visible_in_tree():
			return
		last = air.clock
		if air._watching and not air._seen(centre,0.6):
			return
		# Glance about, turn back to preen one wing, then tuck in at dusk.
		var t := last*(0.89+index*0.077)+index*3.13
		var phase := fposmod(t,8.6)
		var turn := smoothstep(4.6,5.2,phase)*(1.0-smoothstep(6.8,7.23,phase))
		var sleep := smoothstep(0.58,0.98,air.night)
		var side := -1.0 if index==1 else 1.0
		var yaw := lerpf(0.44*sin(t*1.86),side*2.14,maxf(turn,sleep))
		var nod := lerpf(turn*(0.53+0.34*sin(t*11.4)),0.69,sleep)
		basis = rest*Basis.from_euler(Vector3(nod,yaw,0))
