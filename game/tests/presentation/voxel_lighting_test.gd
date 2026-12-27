extends RefCounted

const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
var assertions: int = 0
var failures: Array[String] = []

func run_all(tree: SceneTree) -> Dictionary:
	var world := Node3D.new()
	tree.root.add_child(world)
	# Twelve door lamps, more than cast a shadow at once (DECISIONS「灯影」): the old hard swap
	# between lamps exchanging ranks flickered a doorway; all twelve casting cost the frame.
	for i: int in 12:
		var lamp := OmniLight3D.new()
		lamp.position = Vector3((i%4)*2.0,2.0,(i/4)*2.0)
		lamp.light_energy = 0.5
		lamp.set_meta("night_energy",2.0)
		world.add_child(lamp)
	var lighting := VoxelLighting.new()
	lighting.build(world,VoxelOcclusion.new(),false)
	lighting.set_night(true,true)
	lighting.advance(0.05,Vector3(-4.0,0,2))
	_check(lighting.casting.size() == VoxelLighting.LAMP_SHADOWS and _full(lighting) == _nearest(lighting,Vector3(-4.0,0,2)) and _shares(lighting).count(0.0) == 4,"at the first look the eight nearest cast, whole, and the other four not at all: %s" % str(_shares(lighting)))
	var steady: bool = true
	var soft: bool = true
	var paired: bool = true
	var most: int = 0
	var before: Array[float] = _shares(lighting)
	for step: int in 80:
		lighting.advance(0.05,Vector3(-4.0+step*0.15,0,2))
		var now: Array[float] = _shares(lighting)
		for index: int in lighting.lamps.size():
			var lamp: Light3D = lighting.lamps[index]
			steady = steady and lamp.visible and is_equal_approx(lamp.light_energy,2.0)
			# A shadow moves a fade's step at most, and is on exactly while it has any share.
			soft = soft and absf(now[index]-before[index]) <= 0.05/VoxelLighting.LAMP_SHADOW_FADE_SECONDS+0.001
			paired = paired and lamp.shadow_enabled == (now[index] > 0.0)
		most = maxi(most,_full(lighting).size())
		before = now
	_check(steady,"approaching and passing twelve door lamps never changes their brightness")
	_check(soft and paired and most <= VoxelLighting.LAMP_SHADOWS,"and no shadow switches: each fades in or out, never more than eight whole at once (soft %s, paired %s, most %d)" % [soft,paired,most])
	var away := Vector3(-4.0+79*0.15,0,2)
	var swapped: bool = _full(lighting) != _nearest(lighting,Vector3(-4.0,0,2))
	for step: int in 20:
		lighting.advance(0.05,away)
	_check(swapped and _full(lighting) == _nearest(lighting,away) and _shares(lighting).count(0.0) == 4,"having walked past, the eight nearest there cast and the others have faded out: %s" % str(_shares(lighting)))
	# Standing between two lamps alike (the eighth and the ninth by a hair): they do not take turns.
	var held: Array[Light3D] = lighting.casting.duplicate()
	var turns: bool = false
	for step: int in 40:
		lighting.advance(0.05,away+Vector3(0.02 if step%2 == 0 else -0.02,0,0.02 if step%4 < 2 else -0.02))
		turns = turns or _set_of(lighting.casting) != _set_of(held)
	_check(not turns and lighting._shadows_settled,"a step this way and that keeps the same eight")
	var first: Light3D = lighting.lamps[0]
	var previous: float = first.light_energy
	var smooth: bool = true
	for step: int in 61:
		lighting.advance(1.0/30.0,Vector3(-16.0-step*0.2,0,0))
		smooth = smooth and first.light_energy<=previous+0.0001 and previous-first.light_energy<0.08
		previous = first.light_energy
	_check(smooth,"a distant lamp fades its whole light smoothly")
	_check(not first.visible and is_zero_approx(first.light_energy) and not lighting.casting.has(first),"a fully faded lamp is culled from the renderer and casts nothing")
	lighting.advance(0.3,Vector3(-25.8,0,0))
	_check(first.visible and first.light_energy<0.01 and first.shadow_enabled and first.shadow_opacity<=0.5+0.0001,"approaching a culled lamp restores it at near-zero brightness, its shadow fading in with it: %s" % first.shadow_opacity)
	lighting.advance(0.1,Vector3.ZERO)
	_check(first.visible and is_equal_approx(first.light_energy,2.0),"returning restores the authored night brightness")
	lighting.set_night(false)
	lighting.advance(0.45,Vector3.ZERO)
	_check(first.light_energy>0.5 and first.light_energy<2.0 and first.shadow_enabled,"day/night blends brightness without switching doorway shadows")
	lighting.advance(0.45,Vector3.ZERO)
	_check(is_equal_approx(first.light_energy,0.5),"daylight restores the authored day brightness")
	lighting.advance(1.0,Vector3.ZERO)
	_check(lighting.lamp_shadow_count() == 0 and lighting.casting.is_empty() and _shares(lighting).count(0.0) == 12,"out of doors by day no lamp casts: under the sun its shadow cannot be seen")
	lighting.set_frame("dusk",true)
	lighting.advance(1.0,Vector3.ZERO)
	_check(lighting.lamp_shadow_count() == 4 and _full(lighting).size() == 4,"at dusk the shadows are coming up with the lamps: four")
	lighting.set_night(true,true)
	lighting.advance(1.0,Vector3.ZERO)
	_check(lighting.lamp_shadow_count() == VoxelLighting.LAMP_SHADOWS and _full(lighting).size() == VoxelLighting.LAMP_SHADOWS,"by night all eight again")
	# A cut-away parent remains hidden; light updates cannot resurrect its wall window.
	world.visible = false
	lighting.advance(0.1,Vector3.ZERO)
	_check(not first.is_visible_in_tree(),"cut-away or inactive parents still hide their lights")
	world.free()
	var interior := Node3D.new()
	tree.root.add_child(interior)
	var window := SpotLight3D.new()
	window.position = Vector3(40,2,0)
	window.light_energy = 1.2
	interior.add_child(window)
	var indoor := VoxelLighting.new()
	indoor.build(interior,VoxelOcclusion.new(),true)
	indoor.advance(1.0,Vector3.ZERO)
	_check(window.visible and window.shadow_enabled and is_equal_approx(window.light_energy,1.2) and is_zero_approx(indoor.amount) and indoor.lamp_shadow_count() == VoxelLighting.LAMP_SHADOWS,"interior windows retain stable authored lighting across a large compound, and cast by day too (indoors the lamps are the light)")
	interior.free()
	_check_street_fade(tree)
	_check_lamp_light_limit(tree)
	_check_frames(tree)
	_check_cloud(tree)
	_check_finishes(tree)
	_check_far_haze(tree)
	# The headless dummy renderer returns identity for every MultiMesh transform.
	# Check generated mesh bounds/volume in the native windowed rendering pass.
	if DisplayServer.get_name()!="headless":
		await _check_light_batches(tree)
	return {"assertions":assertions,"failures":failures}

func _check_street_fade(tree: SceneTree) -> void:
	var world := Node3D.new()
	tree.root.add_child(world)
	var light := VoxelLighting.new()
	light.build(world, VoxelOcclusion.new(), false, {
		"ambient_energy": [0.4, 0.3], "sun": ["ffffff", "ccccff"],
		"areas": [{"rect": [32, 0, 320, 320], "fade": 64, "white": 3.0,
			"fog": {"depth": [30, 92], "depth_density": 0.48},
			"bloom": {"day": 0.8, "intensity": 1.2, "threshold": 0.4},
			"ambient_energy": [0.8, 0.5], "sun": ["ffbb88", "8899ff"]}]
	})
	light.set_frame("day", true)
	var white: float = light.environment.tonemap_white
	for px: int in [0, 32, 64, 96, 160, 288, 320]:
		light.advance(0.1, VoxelMapGeometry.point(Vector2(px, 160)))
		var share: float = 0.5 if px in [64, 288] else (1.0 if px in [96, 160] else 0.0)
		_check(is_equal_approx(light.environment.ambient_light_energy, 0.4 + share * 0.4)
			and light.sun.light_color.is_equal_approx(Color.WHITE.lerp(Color("ffbb88"), share))
			and is_equal_approx(light.environment.tonemap_white, lerpf(white, 3.0, share)),
			"on either approach the light blends with the street at %d" % px)
		_check(light.environment.glow_enabled == (share > 0.0)
			and (share == 0.0 or is_equal_approx(light.environment.glow_intensity, share * 0.8)),
			"daylight glow fades out with the street at %d" % px)
		var density: float = light.environment.fog_density if light.environment.fog_enabled else 0.0
		_check(is_equal_approx(density, 0.48 * share), "the mist fades into clear air on both approaches at %d" % px)
	light.advance(0.1, VoxelMapGeometry.point(Vector2(160, 160)))
	light.set_frame("night", true)
	_check(is_equal_approx(light.environment.glow_intensity, 1.2) and is_equal_approx(light.environment.glow_hdr_threshold, 0.4), "lantern glow at night")
	light.halo = false
	_check(not light.environment.glow_enabled, "a street respects the glow setting")
	world.free()


## A phone's lamp light limit (DECISIONS「手机画质」): out of doors only the nearest lamps that give
## light now light at all; a light changing hands fades out before the next fades in, so never
## more than the limit light and none pops; a window lamp dark by day takes no place; rooms and
## no limit keep every lamp.
func _check_lamp_light_limit(tree: SceneTree) -> void:
	var world := Node3D.new()
	tree.root.add_child(world)
	for i: int in 12:
		var lamp := OmniLight3D.new()
		lamp.position = Vector3((i%4)*2.0,2.0,(i/4)*2.0)
		lamp.light_energy = 0.5
		lamp.set_meta("night_energy",2.0)
		world.add_child(lamp)
	# Nearest of all to where the walk starts, but a window: dark by day.
	var window := OmniLight3D.new()
	window.position = Vector3(-3.0,2.0,2.0)
	window.set_meta("day_energy",0.0)
	window.set_meta("night_energy",1.5)
	world.add_child(window)
	var lighting := VoxelLighting.new()
	lighting.lamp_light_limit = 2
	lighting.build(world,VoxelOcclusion.new(),false)
	lighting.set_night(true,true)
	var start := Vector3(-4.0,0,2)
	lighting.advance(0.05,start)
	_check(_lit(lighting) == _nearest_lit(lighting,start,2) and _lit(lighting).size() == 2 and is_equal_approx(window.light_energy,1.5),"at night the two nearest lamps light at once, the window among them, the rest are dark: %s" % str(_lit(lighting)))
	var most: int = 0
	var soft: bool = true
	var before: Array[float] = _presences(lighting)
	for step: int in 80:
		lighting.advance(0.05,start+Vector3(step*0.15,0,0))
		var now: Array[float] = _presences(lighting)
		for index: int in now.size():
			soft = soft and absf(now[index]-before[index]) <= 0.05/VoxelLighting.LAMP_LIGHT_FADE_SECONDS+0.001
		before = now
		most = maxi(most,_lit(lighting).size())
	var away: Vector3 = start+Vector3(79*0.15,0,0)
	for step: int in 20:
		lighting.advance(0.05,away)
	_check(soft and most <= 2 and _lit(lighting) == _nearest_lit(lighting,away,2),"walking along the lamps, lights change hands by fading, never more than two at once (most %d, soft %s)" % [most,soft])
	lighting.set_night(false,true)
	lighting.advance(0.05,start)
	_check(not _lit(lighting).has(window) and _lit(lighting).size() == 2 and _lit(lighting) == _nearest_lit(lighting,start,2),"by day the dark window takes no place: the two nearest lamps that give light do")
	lighting.lamp_light_limit = -1
	lighting.advance(0.05,start)
	_check(_lit(lighting).size() == 12,"without a limit every lamp lights again (the desktop): %d" % _lit(lighting).size())
	world.free()
	var room := Node3D.new()
	tree.root.add_child(room)
	for i: int in 5:
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(i*3.0,2.0,0)
		lamp.light_energy = 1.0
		room.add_child(lamp)
	var indoor := VoxelLighting.new()
	indoor.lamp_light_limit = 2
	indoor.build(room,VoxelOcclusion.new(),true)
	indoor.advance(0.1,Vector3.ZERO)
	_check(_lit(indoor).size() == 5,"a room keeps every lamp: the lamps are its light")
	room.free()

## The lamps giving light now (not the carried one), in the lamps' order.
func _lit(lighting: VoxelLighting) -> Array[Light3D]:
	var result: Array[Light3D] = []
	for lamp: Light3D in lighting.lamps:
		if lamp != lighting.carried and lamp.visible and lamp.light_energy > 0.0:
			result.append(lamp)
	return result

## The `count` lamps nearest `at` (on the ground plane) whose light is on now, in the lamps' order.
func _nearest_lit(lighting: VoxelLighting, at: Vector3, count: int) -> Array[Light3D]:
	var giving: Array[Light3D] = []
	for lamp: Light3D in lighting.lamps:
		if lamp != lighting.carried and lighting._unlimited_energy(lamp,lighting.amount) > 0.0:
			giving.append(lamp)
	giving.sort_custom(func(a: Light3D, b: Light3D) -> bool: return Vector2(a.position.x-at.x,a.position.z-at.z).length() < Vector2(b.position.x-at.x,b.position.z-at.z).length())
	var chosen: Array[Light3D] = giving.slice(0,count)
	var result: Array[Light3D] = []
	for lamp: Light3D in lighting.lamps:
		if chosen.has(lamp):
			result.append(lamp)
	return result

func _presences(lighting: VoxelLighting) -> Array[float]:
	var result: Array[float] = []
	for lamp: Light3D in lighting.lamps:
		result.append(float(lamp.get_meta("presence",0.0)))
	return result

## Five frames (DECISIONS「昼夜」): a frame map, the older [day, night] pair reading as before,
## a missing frame interpolated, the time of day blending frames, the lamps up from dusk.
func _check_frames(tree: SceneTree) -> void:
	var world := Node3D.new()
	tree.root.add_child(world)
	var lamp := OmniLight3D.new()
	lamp.light_energy = 0.5
	lamp.set_meta("night_energy",2.0)
	world.add_child(lamp)
	var legacy := VoxelLighting.new()
	legacy.build(world,VoxelOcclusion.new(),false,{"sky":["9cb5ac","111e35"],"ambient_energy":[0.38,0.30]})
	legacy.set_night(true,true)
	_check(legacy.environment.background_color.is_equal_approx(Color("111e35")) and is_equal_approx(legacy.environment.ambient_light_energy,0.30) and is_equal_approx(legacy.amount,1.0) and is_equal_approx(lamp.light_energy,2.0),"a [day, night] pair by night: as before")
	legacy.set_night(false,true)
	_check(legacy.environment.background_color.is_equal_approx(Color("9cb5ac")) and is_equal_approx(legacy.environment.ambient_light_energy,0.38) and is_zero_approx(legacy.amount) and is_equal_approx(lamp.light_energy,0.5),"by day: as before")
	legacy.set_frame("midnight",true)
	_check(legacy.environment.background_color.is_equal_approx(Color("111e35")) and is_equal_approx(lamp.light_energy,2.0),"a pair's midnight is its night")
	legacy.set_frame("dusk",true)
	_check(is_equal_approx(legacy.amount,0.45) and is_equal_approx(lamp.light_energy,lerpf(0.5,2.0,0.45)) and is_equal_approx(legacy.sun.rotation_degrees.y,24.0),"at dusk the lamps are coming up and the sun is low in the west")
	legacy.set_frame("dawn",true)
	_check(is_equal_approx(legacy.sun.rotation_degrees.y,-74.0) and is_equal_approx(legacy.sun.rotation_degrees.x,-36.0),"at dawn the sun is low in the east")
	world.free()
	var framed := Node3D.new()
	tree.root.add_child(framed)
	var five := VoxelLighting.new()
	five.phases = GameContent.catalog().day_phases()
	five.build(framed,VoxelOcclusion.new(),false,{"sky":{"dawn":"ff0000","day":"00ff00","dusk":"0000ff","night":"000000","midnight":"ffffff"},"sun_energy":{"day":1.0,"night":0.0}})
	var colors: Dictionary = {"dawn":Color.RED,"day":Color.GREEN,"dusk":Color.BLUE,"night":Color.BLACK,"midnight":Color.WHITE}
	var each: bool = true
	for frame: String in VoxelLighting.FRAMES:
		five.set_frame(frame,true)
		each = each and five.environment.background_color.is_equal_approx(colors[frame])
	_check(each,"each frame's own sky")
	five.set_frame("dusk",true)
	_check(is_equal_approx(five.sun.light_energy,1.0-360.0/510.0),"a missing frame is interpolated between its neighbours")
	five.set_time(360.0,true)
	_check(five.environment.background_color.is_equal_approx(Color(0.5,0.5,0.0)) and is_equal_approx(five.amount,0.25),"6:00 is half dawn, half day")
	five.set_time(630.0,true)
	five.set_time(990.0)
	five.advance(0.3,Vector3.ZERO)
	_check(five.environment.background_color.g>0.6 and five.environment.background_color.b>0.3 and five.environment.background_color.b<0.4,"a held frame blends over 0.9 s, not at once")
	five.advance(1.0,Vector3.ZERO)
	_check(five.environment.background_color.is_equal_approx(Color.BLUE),"and arrives")
	framed.free()


## The cloud (DECISIONS「天气」): each level greys and dims the day toward the region's
## overcast (or the default), softens the shadow, blends over twenty seconds, passes over as
## a drifting shadow at the 白云 levels, changes nothing indoors; a depth fog's density by frame.
func _check_cloud(tree: SceneTree) -> void:
	var world := Node3D.new()
	tree.root.add_child(world)
	var lighting := VoxelLighting.new()
	lighting.phases = GameContent.catalog().day_phases()
	lighting.build(world,VoxelOcclusion.new(),false,{"sky":{"day":"80c0a0","night":"102030"},"ambient_energy":{"day":0.4,"night":0.3},"sun_energy":{"day":1.0,"night":0.3},"overcast":{"sky":"8090a0","ambient":"90a0a8","sun":"e0e0e0"}})
	lighting.set_frame("day",true)
	var clear_sky: Color = lighting.environment.background_color
	var clear_sun: float = lighting.sun.light_energy
	var clear_ambient: float = lighting.environment.ambient_light_energy
	_check(is_zero_approx(lighting.cloud) and is_equal_approx(clear_sun,1.0) and clear_sky.is_equal_approx(Color("80c0a0")),"clear by day: the day's own light")
	lighting.set_cloud_level(4,true)
	_check(is_equal_approx(lighting.cloud,1.0) and is_equal_approx(lighting.sun.light_energy,0.4) and lighting.environment.background_color.is_equal_approx(Color("80c0a0").lerp(Color("8090a0"),0.85)) and lighting.sun.light_color.is_equal_approx(Color("fff0d6").lerp(Color("e0e0e0"),0.6)),"乌云密布 by day: the sun at two fifths, the sky toward the region's overcast, the sun whitened: %s %s" % [lighting.sun.light_energy,lighting.environment.background_color])
	_check(is_equal_approx(lighting.environment.ambient_light_energy,clear_ambient*1.12) and is_equal_approx(lighting.sun.shadow_blur,3.5),"the ambient up a little, the shadow soft")
	lighting.set_cloud_level(2,true)
	_check(is_equal_approx(lighting.cloud,0.42) and lighting.sun.light_energy<clear_sun*(1.0-0.6*0.42)+0.001 and lighting.sun.light_energy>clear_sun*(1.0-0.6*0.42)*(1.0-0.16)-0.001,"白云飘来飘去: the sun under its cloud and a passing shadow: %s" % lighting.sun.light_energy)
	var here: float = lighting.cloud_shadow_at(Vector3.ZERO,0.0)
	var there: float = lighting.cloud_shadow_at(Vector3(40,0,40),0.0)
	var later: float = lighting.cloud_shadow_at(Vector3.ZERO,120.0)
	_check(here>=0.0 and here<=1.0 and there>=0.0 and there<=1.0 and not is_equal_approx(here,there) and not is_equal_approx(here,later),"the shadow differs across the map and drifts with time: %s %s %s" % [here,there,later])
	lighting.set_cloud_level(0,true)
	_check(is_zero_approx(lighting.cloud) and is_equal_approx(lighting.sun.light_energy,clear_sun) and lighting.environment.background_color.is_equal_approx(clear_sky) and is_equal_approx(lighting.sun.shadow_blur,1.0),"clear again: as before")
	lighting.set_cloud_level(4)
	lighting.advance(1.0,Vector3.ZERO)
	_check(is_equal_approx(lighting.cloud,0.05) and lighting.sun.light_energy<clear_sun and lighting.sun.light_energy>clear_sun*0.9,"a change blends over twenty seconds: %s" % lighting.cloud)
	lighting.advance(30.0,Vector3.ZERO)
	_check(is_equal_approx(lighting.cloud,1.0),"and arrives")
	lighting.set_frame("night",true)
	var night_sky: Color = lighting.environment.background_color
	_check(night_sky.r<0.2 and night_sky.g<0.2 and night_sky.b<0.25 and is_equal_approx(lighting.sun.light_energy,0.12),"by night the cloud darkens the sky further and takes most of the moon: %s" % night_sky)
	world.free()
	var plain := Node3D.new()
	tree.root.add_child(plain)
	var bare := VoxelLighting.new()
	bare.build(plain,VoxelOcclusion.new(),false,{"sky":["80c0a0","102030"]})
	bare.set_frame("day",true)
	bare.set_cloud_level(4,true)
	_check(bare.environment.background_color.is_equal_approx(Color("80c0a0").lerp(Color(VoxelLighting.OVERCAST_DEFAULT["sky"]),0.85)),"without an overcast of its own a map greys to the default")
	plain.free()
	var interior := Node3D.new()
	tree.root.add_child(interior)
	var indoor := VoxelLighting.new()
	indoor.build(interior,VoxelOcclusion.new(),true,{"sky":["c0b0a0","202030"]})
	indoor.set_frame("day",true)
	var inside_sun: float = indoor.sun.light_energy
	indoor.set_cloud_level(4,true)
	indoor.advance(30.0,Vector3.ZERO)
	_check(is_zero_approx(indoor.cloud) and is_equal_approx(indoor.sun.light_energy,inside_sun) and indoor.environment.background_color.is_equal_approx(Color("c0b0a0")) and is_equal_approx(indoor.sun.shadow_blur,1.0),"indoors the cloud changes nothing")
	interior.free()
	var misty := Node3D.new()
	tree.root.add_child(misty)
	var fogged := VoxelLighting.new()
	fogged.phases = GameContent.catalog().day_phases()
	fogged.build(misty,VoxelOcclusion.new(),false,{"fog":{"color":{"dawn":"e6eef0","day":"d6e0e4","dusk":"d6dce0","night":"141c2a","midnight":"101828"},"depth":[44,84],"depth_density":{"dawn":0.6,"day":0.0,"dusk":0.0,"night":0.0,"midnight":0.0}}})
	fogged.set_frame("dawn",true)
	_check(fogged.environment.fog_enabled and fogged.environment.fog_mode==Environment.FOG_MODE_DEPTH and is_equal_approx(fogged.environment.fog_density,0.6) and is_equal_approx(fogged.environment.fog_depth_begin,44.0) and fogged.environment.fog_light_color.is_equal_approx(Color("e6eef0")),"the morning mist at dawn, past the player, cold white: %s" % fogged.environment.fog_density)
	fogged.set_frame("day",true)
	_check(is_zero_approx(fogged.environment.fog_density),"gone by day")
	fogged.set_time(330.0,true)
	_check(fogged.environment.fog_density>0.0 and fogged.environment.fog_density<0.6,"thinning as 日出 ends: %s" % fogged.environment.fog_density)
	fogged.set_frame("night",true)
	_check(is_zero_approx(fogged.environment.fog_density) and fogged.environment.fog_height<0.0,"none by night, and no height fog unless written")
	misty.free()

## A cloudy sky softens the window onto the tiles. The brazier beside it
## follows the hour alone. Reuse the same lighting as when changing maps.
func _check_finishes(tree: SceneTree) -> void:
	var light := VoxelLighting.new()
	for finish: Dictionary in [{"style": "clear"}, {}]:
		var world := Node3D.new()
		tree.root.add_child(world)
		var window := SpotLight3D.new()
		window.light_energy = 1.2
		window.set_meta("night_energy", 0.1)
		world.add_child(window)
		var fire := OmniLight3D.new()
		fire.light_color = Color("ff8c34")
		fire.light_energy = 1.0
		fire.light_specular = 0.7
		fire.set_meta("night_energy", 2.0)
		world.add_child(fire)
		light.build(world, VoxelOcclusion.new(), true, {"bloom": {"intensity": 0.52}}, finish)
		light.set_frame("day", true)
		light.set_cloud_level(0, true)
		var sun := light.sun.light_energy
		var clear := window.light_energy
		if finish.is_empty():
			light.set_cloud_level(4, true)
			_check(is_equal_approx(clear, 1.2) and is_equal_approx(window.light_energy, clear)
				and is_equal_approx(fire.light_energy, 1.0) and is_equal_approx(fire.light_specular, 0.7)
				and is_equal_approx(light.sun.shadow_blur, 1.0), "the next room without a finish keeps its original lights in any weather")
		else:
			_check(is_equal_approx(clear, 1.2 * 0.855) and is_equal_approx(light.sun.shadow_blur, 1.70)
				and is_equal_approx(light.sun.light_specular, 0.225) and is_equal_approx(fire.light_specular, 0.108)
				and not light.environment.glow_enabled, "清爽 keeps the window shadow soft and the fire matte by day")
			light.set_cloud_level(2)
			light.advance(VoxelLighting.CLOUD_FADE_SECONDS * 0.5, Vector3.ZERO)
			var midway := window.light_energy
			light.advance(VoxelLighting.CLOUD_FADE_SECONDS * 0.5, Vector3.ZERO)
			_check(clear > midway and midway > window.light_energy and is_equal_approx(window.light_energy, 1.2 * 0.654)
				and is_zero_approx(light.cloud) and is_equal_approx(light.sun.light_energy, sun)
				and is_equal_approx(fire.light_energy, 0.48), "clouds fade the window light alone indoors")
			light.set_frame("night")
			light.advance(VoxelLighting.FRAME_FADE_SECONDS * 0.5, Vector3.ZERO)
			_check(is_equal_approx(fire.light_energy, 1.5 * lerpf(0.48, 0.775, 0.5)), "the lamp's strength follows the same blend as the hour")
			light.advance(VoxelLighting.FRAME_FADE_SECONDS * 0.5, Vector3.ZERO)
			_check(light.environment.glow_enabled and is_equal_approx(fire.light_energy, 2.0 * 0.775)
				and fire.light_color.is_equal_approx(Color("ff8c34")), "at night the original fire colour comes through")
			light.halo = false
			_check(not light.environment.glow_enabled and is_equal_approx(fire.light_energy, 2.0 * 0.775),
				"switching off the halo leaves the source alone")
			light.halo = true
		light.release()
		world.free()

	var yard := Node3D.new()
	tree.root.add_child(yard)
	light.build(yard, VoxelOcclusion.new(), false, {
		"sun_energy": [1.0, 0.3], "areas": [{"rect": [32, 0, 320, 320], "fade": 64, "sun_energy": [0.6, 0.2]}]
	}, {"style": "rough"})
	light.set_frame("day", true)
	light.advance(0.1, VoxelMapGeometry.point(Vector2(64, 160)))
	_check(is_equal_approx(light.sun.light_energy, 0.8) and is_equal_approx(light.sun.shadow_blur, 1.46),
		"粗粝 keeps the halfway light on the way into a shaded yard")
	light.set_cloud_level(4, true)
	_check(is_equal_approx(light.sun.light_energy, 0.8 * 0.4) and is_equal_approx(light.sun.shadow_blur, 3.5),
		"the original overcast still softens the local sunlight")
	yard.free()

## What no light reaches (":haze": far hills in the mist, the ground far below a balcony, drawn
## unshaded) darkens by night as the land does and in the night's own colour, or it stands pale
## against the dark (黑松山堡楼上's 山脚, a pale rectangle in the night); the day, the dusk and
## the dawn keep its colour. A moonbeam and a lit mist are left alone, and a cave's unchanging
## light changes nothing.
func _check_far_haze(tree: SceneTree) -> void:
	var world := Node3D.new()
	tree.root.add_child(world)
	var shapes := Shapes.new()
	shapes.box(world,Vector3(0,0,-20),Vector3(8,4,1),"c8c8c0:haze")
	shapes.box(world,Vector3(10,0,-20),Vector3(8,1,8),"e6ecef:mist")
	shapes.flush()
	var ray := StandardMaterial3D.new()
	ray.albedo_color = Color("c6d6ff",0.0)
	ray.set_meta("haze",[0.0,0.22])
	var beam := MeshInstance3D.new()
	beam.mesh = BoxMesh.new()
	beam.material_override = ray
	world.add_child(beam)
	var hill: StandardMaterial3D = shapes.material("c8c8c0:haze")
	var mist: StandardMaterial3D = shapes.material("e6ecef:mist")
	var lighting := VoxelLighting.new()
	lighting.build(world,VoxelOcclusion.new(),false,{"ambient":["b4c4c9","5884bf"],"ambient_energy":[0.4,0.3],"sun":["fff0d6","a4c8eb"],"sun_energy":[0.8,0.3]})
	_check(lighting.hazes.has(hill) and lighting.hazes.has(mist) and lighting.hazes.has(ray),"a far hill, a mist and a moonbeam all follow the light")
	var pale := Color("c8c8c0")
	var kept: bool = true
	for frame: String in ["day","dusk","dawn"]:
		lighting.set_frame(frame,true)
		kept = kept and _same_rgb(hill.albedo_color,pale)
	_check(kept and lighting.night_light_share({"dawn":0.0,"day":0.0,"dusk":1.0,"night":0.0,"midnight":0.0}) == Color.WHITE,"by day, at dusk and at dawn a far hill keeps its colour: %s" % hill.albedo_color)
	lighting.set_frame("day",true)
	_check(is_equal_approx(hill.albedo_color.a,0.5),"seen through by day")
	lighting.set_frame("night",true)
	var by_day: Color = Color("b4c4c9").srgb_to_linear()*0.4+Color("fff0d6").srgb_to_linear()*0.8
	var by_night: Color = Color("5884bf").srgb_to_linear()*0.3+Color("a4c8eb").srgb_to_linear()*0.3
	var lit: Color = pale.srgb_to_linear()
	var expected: Color = Color(lit.r*by_night.r/by_day.r,lit.g*by_night.g/by_day.g,lit.b*by_night.b/by_day.b).linear_to_srgb()
	var dark: Color = hill.albedo_color
	_check(_same_rgb(dark,expected) and is_equal_approx(dark.a,0.22),"by night it takes what the night leaves of the day's light, and is fainter: %s, expected %s" % [dark,expected])
	_check(dark.get_luminance() < pale.get_luminance()*0.6 and dark.b > dark.r*1.2,"darker than by day and in the night's blue, not pale against the dark: %s" % dark)
	lighting.set_frame("midnight",true)
	_check(_same_rgb(hill.albedo_color,expected),"the same in the small hours of a [day, night] pair")
	_check(_same_rgb(mist.albedo_color,Color("e6ecef")) and not mist.has_meta("day_color"),"a mist is lit like the land: its colour is its own")
	_check(_same_rgb(ray.albedo_color,Color("c6d6ff")) and is_equal_approx(ray.albedo_color.a,0.22),"a moonbeam is light: only its opacity follows the night")
	var half: Color = lighting.night_light_share({"dawn":0.0,"day":0.0,"dusk":0.5,"night":0.5,"midnight":0.0})
	_check(half.r < 1.0 and half.r > by_night.r/by_day.r and is_equal_approx(half.r,lerpf(1.0,by_night.r/by_day.r,0.5)),"between dusk and night it darkens by the night's share: %s" % half)
	world.free()
	var cave := Node3D.new()
	tree.root.add_child(cave)
	var ice := Shapes.new()
	ice.box(cave,Vector3.ZERO,Vector3(2,3,2),"b8e4f4:haze")
	ice.flush()
	var under := VoxelLighting.new()
	under.build(cave,VoxelOcclusion.new(),false,{"ambient":["94b8d2","94b8d2"],"ambient_energy":[0.48,0.48],"sun":["a8cae4","a8cae4"],"sun_energy":[0.12,0.12]})
	under.set_frame("night",true)
	_check(_same_rgb(ice.material("b8e4f4:haze").albedo_color,Color("b8e4f4")),"where the light is the same day and night (a cave's ice) nothing darkens: %s" % ice.material("b8e4f4:haze").albedo_color)
	cave.free()

func _same_rgb(a: Color, b: Color) -> bool:
	return absf(a.r-b.r) < 0.004 and absf(a.g-b.g) < 0.004 and absf(a.b-b.b) < 0.004

func _check_light_batches(tree: SceneTree) -> void:
	var holder := Node3D.new()
	tree.root.add_child(holder)
	holder.position = Vector3(10,0,-12)
	holder.rotation.y = 0.4
	var shapes := Shapes.new()
	shapes.box(holder,Vector3(0,1,0),Vector3(36,0.2,1),"91836a")
	var lights: Array[AABB] = []
	for i: int in 12:
		lights.append(holder.global_transform*AABB(Vector3(-18.5+i*3.0,-1,-2),Vector3(4,5,4)))
	shapes.flush(lights)
	await RenderingServer.frame_post_draw
	_check(holder.get_child_count()>1,"a long plinth is split when its original batch spans more than eight lights")
	var within_budget: bool = true
	var volume: float = 0.0
	var combined := AABB()
	var first: bool = true
	for child: Node in holder.get_children():
		var mesh := child as MultiMeshInstance3D
		var bounds: AABB = mesh.global_transform*mesh.get_aabb()
		var count: int = 0
		for light: AABB in lights:
			count += int(bounds.intersects(light))
		within_budget = within_budget and count<=8
		for i: int in mesh.multimesh.instance_count:
			var part: AABB = mesh.multimesh.get_instance_transform(i)*mesh.multimesh.mesh.get_aabb()
			volume += part.get_volume()
			combined = part if first else combined.merge(part)
			first = false
	_check(within_budget,"rotated building batches stay within Mobile's eight-light limit")
	_check(is_equal_approx(volume,7.2) and combined.is_equal_approx(AABB(Vector3(-18,0.9,-0.5),Vector3(36,0.2,1))),"light-aware splits preserve the original plinth's extent and volume: %s, %s" % [volume,combined])
	holder.free()
	var plain := Node3D.new()
	tree.root.add_child(plain)
	shapes.box(plain,Vector3.ZERO,Vector3(36,0.2,1),"91836a")
	shapes.flush()
	_check(plain.get_child_count()==1,"geometry without excess lights keeps its original batching")
	plain.free()

## Each lamp's share of shadow, in the lamps' order: its opacity while it casts, else 0.
static func _shares(lighting: VoxelLighting) -> Array[float]:
	var shares: Array[float] = []
	for lamp: Light3D in lighting.lamps:
		shares.append(lamp.shadow_opacity if lamp.shadow_enabled else 0.0)
	return shares

## The lamps casting a whole shadow, as a set (their indices in order).
static func _full(lighting: VoxelLighting) -> Array[int]:
	var whole: Array[int] = []
	for index: int in lighting.lamps.size():
		if lighting.lamps[index].shadow_enabled and is_equal_approx(lighting.lamps[index].shadow_opacity,1.0):
			whole.append(index)
	return whole

## The eight lamps nearest `player` on the ground plane, as a set (their indices in order).
static func _nearest(lighting: VoxelLighting, player: Vector3) -> Array[int]:
	var order: Array[int] = []
	for index: int in lighting.lamps.size():
		order.append(index)
	order.sort_custom(func(a: int, b: int) -> bool:
		var to_a: Vector3 = lighting.lamps[a].global_position-player
		var to_b: Vector3 = lighting.lamps[b].global_position-player
		return Vector2(to_a.x,to_a.z).length() < Vector2(to_b.x,to_b.z).length())
	var nearest: Array[int] = order.slice(0,VoxelLighting.LAMP_SHADOWS)
	nearest.sort()
	return nearest

static func _set_of(lamps: Array[Light3D]) -> Array[int]:
	var ids: Array[int] = []
	for lamp: Light3D in lamps:
		ids.append(lamp.get_instance_id())
	ids.sort()
	return ids

func _check(ok: bool, label: String) -> void:
	assertions += 1
	if not ok:
		failures.append(label)
