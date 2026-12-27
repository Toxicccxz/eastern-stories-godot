class_name VoxelLighting
extends RefCounted

## A presentation-only light of the day (DECISIONS「昼夜」). It never advances the authored
## game clock: the view gives it the DayClock's minute (set_time()) or holds a frame
## (set_frame(): the 昼夜 setting's 一直白天 / 一直夜晚, a test's night).
##
## Five keyframes, DayPhaseDefinition.FRAMES: dawn (微曦 + 日出), day (上午 / 正午 / 下午),
## dusk (傍晚), night (夜晚), midnight (午夜). Each phase's frame holds through its middle and
## blends into the next across the phase boundary, so no phase change jumps.
const FRAMES: Array[String] = DayPhaseDefinition.FRAMES
## Where on the 1440-minute day each frame is purely itself: a profile that leaves a frame
## out gets it interpolated between the written frames on either side by these.
const FRAME_MINUTES: Dictionary[String, float] = {"dawn": 180.0, "day": 630.0, "dusk": 990.0, "night": 1140.0, "midnight": 1320.0}
## How far into night each frame is: the lamps' energy, the windows' glow, the moonlight
## and fireflies (night_only, haze), the occlusion's night tint. The lamps come up from dusk.
const FRAME_NIGHT: Dictionary[String, float] = {"dawn": 0.5, "day": 0.0, "dusk": 0.45, "night": 1.0, "midnight": 1.0}
## The sun's (or moon's) [pitch, yaw] per frame: low in the east at dawn, high by day, low
## in the west at dusk, the moon up by night. A profile's `sun_angle` frames override.
const SUN_ANGLES: Dictionary[String, Array] = {"dawn": [-36.0, -74.0], "day": [-55.0, -32.0], "dusk": [-36.0, 24.0], "night": [-43.0, -55.0], "midnight": [-52.0, -62.0]}
## A frame's margin: how much of a phase group blends into its neighbours (a quarter of the
## group, at most this many minutes each side).
const BLEND_MINUTES: float = 60.0
## How long a held frame (a setting's switch) takes to blend in, in real seconds.
const FRAME_FADE_SECONDS: float = 0.9
## What a pane that glows by night alone glows at when the night is full (its emission's energy).
const WINDOW_ENERGY: float = 0.9
const LAMP_FADE_BEGIN: float = 18.0
const LAMP_FADE_END: float = 26.0
## Lamp shadows (DECISIONS「灯影」): only the LAMP_SHADOWS lit lamps nearest the player cast
## one — every lamp casting cost a town's night half its frame, and beyond the nearest few
## the picture hardly differs. A lamp entering or leaving that set fades its shadow over
## LAMP_SHADOW_FADE_SECONDS and never switches it: the hard swap between lamps exchanging
## ranks flickered a lit doorway. One already casting keeps its place until another is nearer
## by LAMP_SHADOW_HOLD of its distance (two lamps alike do not take turns), and the set is
## read again every LAMP_SHADOW_RANK_SECONDS. Out of doors the shadows come up with the night
## as the lamps do (lamp_shadow_count()): under the sun a lamp's shadow cannot be seen.
const LAMP_SHADOWS: int = 8
const LAMP_SHADOW_FADE_SECONDS: float = 0.6
const LAMP_SHADOW_HOLD: float = 0.8
const LAMP_SHADOW_RANK_SECONDS: float = 0.2
## Keys that are not frame maps: merged whole (merge_profile()).
const WHOLE_KEYS: Array[String] = ["carried", "areas", "note", "overcast", "bloom", "diffusion"]
## The cloud (DECISIONS「天气」): how far each SkyState level greys the day (0 clear .. 1
## 乌云密布), how long a change blends over in real seconds, and the cloud shadow: at the
## levels where 白云在天空中飘来飘去, the sun dims and brightens as the clouds pass over,
## by this much at most.
const CLOUD_AMOUNTS: Array[float] = [0.0, 0.15, 0.42, 0.72, 1.0]
const CLOUD_SHADOWS: Array[float] = [0.0, 0.0, 0.16, 0.22, 0.0]
const CLOUD_FADE_SECONDS: float = 20.0
## The cloud shadow's drift: the noise's scale over the map (units) and its speed.
const CLOUD_SHADOW_SCALE: float = 0.05
const CLOUD_SHADOW_SPEED: float = 0.045
## What a map's light becomes under full cloud when its region writes no `overcast`: a
## grey-teal sky and ambient, a white sun. A region's own keeps its tint (美术规划 §2).
const OVERCAST_DEFAULT: Dictionary[String, String] = {"sky": "8e9aa0", "ambient": "9aa6ac", "sun": "d8dde0"}

var environment: Environment
var sun: DirectionalLight3D
var occlusion: VoxelOcclusion
var lamps: Array[Light3D] = []
## Reflected light belongs to its fixture, including when that wall is cut away.
## It counts towards the light budget but never competes for a shadow.
var _reflections: Array[Light3D] = []
var _changing: Dictionary[Light3D, Dictionary] = {}
var _paper: Dictionary[ShaderMaterial, Color] = {}
var _fire: Array[StandardMaterial3D] = []
var _last_amount: float = -1.0
## How many lamps may cast at most: LAMP_SHADOWS, or fewer at a lower 画质 (DECISIONS「画质」;
## the view sets it). A change is read at the next advance().
var lamp_shadow_limit: int = LAMP_SHADOWS:
	set(value):
		if value != lamp_shadow_limit:
			lamp_shadow_limit = value
			_rank_in = 0.0
## The lamps casting a shadow now (lamp_shadow_limit), nearest first.
var casting: Array[Light3D] = []
## Lamps lit at all out of doors (DECISIONS「手机画质」; the view sets it from the 画质): -1 every
## one; otherwise the nearest that give light now (a window lamp is dark by day, one on a cut-away
## wall is hidden with it). A light changing hands fades out before the next fades in, over
## LAMP_LIGHT_FADE_SECONDS; on entering a map or a switch at once they light at once. Rooms keep
## every lamp. A lamp's meta `presence` (0 .. 1) scales its energy.
var lamp_light_limit: int = -1:
	set(value):
		if value != lamp_light_limit:
			lamp_light_limit = value
			_lamps_chosen = false
const LAMP_LIGHT_FADE_SECONDS: float = 0.4
var _lamps_chosen: bool = false
var _lights_limited: bool = false
## The lamps lamp_light_limit lights, read again every LAMP_SHADOW_RANK_SECONDS, and those whose
## `presence` is above 0 now (lit or fading).
var _lit_near: Array[Light3D] = []
var _present: Array[Light3D] = []
var _light_rank_in: float = 0.0
var _rank_in: float = 0.0
var _shadows_ranked: bool = false
var _shadows_settled: bool = false
var windows: Array[StandardMaterial3D] = []
## Translucent light (a moonbeam through the pines): materials whose meta `haze` holds
## their [day, night] opacity. One with meta `day_color` is no light but a far thing no light
## reaches (unshaded: hills in the mist, the ground far below a balcony): by night its colour
## darkens as the land's does (night_light_share()), or it would stand pale against the dark.
var hazes: Array[StandardMaterial3D] = []
## How far into night the light is now (0 day .. 1 night): the frames' FRAME_NIGHT by weight.
var amount: float = 0.0
var indoor: bool = false
## The cloud now (0 clear .. 1 overcast), where it goes and the shadow's reach (set_cloud_level()).
var cloud: float = 0.0
var _cloud_target: float = 0.0
var _shadow: float = 0.0
var _shadow_target: float = 0.0
var _cloud_noise: FastNoiseLite = FastNoiseLite.new()
## The light profile (the region's light.json merged with the layout's `light`): each of
## "sky", "ambient", "ambient_energy", "sun", "sun_energy", "sun_angle" either a frame map
## {"dawn": .., "day": .., ..} (a frame left out is interpolated) or the older [day, night]
## pair (read as day and night, midnight as night); "carried": a soft light that goes with
## the player (a dark cave); "fog": {"color", "density" (frame maps or pairs), "height",
## "height_density", "depth", "depth_density" (a frame map or a number: the depth fog's
## opacity, 水烟阁's dawn mist that is gone by day)}: haze that thickens below `height` (the
## depths of a gorge, the ground far under a tree); "overcast": {"sky", "ambient", "sun"}: what
## the light tends to under full cloud (OVERCAST_DEFAULT without); "areas": [{"rect": px, any
## of the keys above}]: parts of the map under skies of their own (迷阵's illusions, each its
## own weather), the first holding the player winning over the map's.
## DECISIONS「夜色与雨后」: "overcast" may hold "night": {"sky", "ambient", "sun"}, what the
## light tends to under full cloud by night (without it the region's own clear night: a
## rainy night keeps its colour, it does not go grey-black); "window_glow" / "lamp_glow": how
## much brighter the windows and the lamps are by night; "bloom": {"intensity", "strength",
## "threshold", "bloom"}: the lights' halo by night. An area may override it and add "day"
## for the intensity by day. Both respect the quality setting (`halo`).
var profile: Dictionary = {}
## Whether the lights' halo by night (`bloom`) is drawn at all (画质: GraphicsQuality.night_halo()).
var halo: bool = true:
	set(value):
		halo = value
		if environment != null:
			_apply_bloom()
## The frames' weights now and where they go (set_time(), set_frame()).
var weights: Dictionary[String, float] = {"dawn": 0.0, "day": 1.0, "dusk": 0.0, "night": 0.0, "midnight": 0.0}
var _target: Dictionary[String, float] = weights.duplicate()
var _area: int = -1
var _area_mix: float = 1.0
var _white: float = 1.0
var carried: OmniLight3D
var _player: Vector3 = Vector3.ZERO
## Fire and candle lights (meta `flicker`: how much their energy wavers).
var flickering: Array[Light3D] = []
var _clock: float = 0.0
## The phases set_time() reads (the catalog's; a test may give its own).
var phases: Array[DayPhaseDefinition] = []
## Resolved frame maps by area and key (cleared with the profile).
var _resolved: Dictionary[String, Dictionary] = {}

func build(world: Node3D, reveal: VoxelOcclusion, interior: bool, settings: Dictionary = {}) -> void:
	indoor = interior
	profile = settings
	_resolved.clear()
	occlusion = reveal
	_cloud_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_cloud_noise.frequency = 1.0
	_cloud_noise.seed = 7
	if phases.is_empty():
		phases = GameContent.catalog().day_phases()
	var sky := WorldEnvironment.new()
	environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	_white = environment.tonemap_white
	sky.environment = environment
	world.add_child(sky)
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 80
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_blend_splits = true
	sun.shadow_bias = 0.15
	sun.shadow_normal_bias = 0.65
	world.add_child(sun)
	for node: Node in world.find_children("*","Light3D",true,false):
		if not (node is OmniLight3D or node is SpotLight3D):
			continue
		var light := node as Light3D
		light.set_meta("day_energy",light.get_meta("day_energy",light.light_energy))
		light.set_meta("night_energy",light.get_meta("night_energy",light.light_energy*1.7))
		light.shadow_bias = 0.06
		light.shadow_normal_bias = 0.45
		light.shadow_blur = 1.5
		# The nearest few cast a shadow (LAMP_SHADOWS), chosen at the first advance().
		light.shadow_enabled = false
		lamps.append(light)
		if light.has_meta("flicker"):
			flickering.append(light)
	# A flash of lightning keeps its own energy (VoxelAmbience).
	for light: Light3D in lamps.duplicate():
		if light.has_meta("own_energy"):
			light.shadow_enabled = false
			lamps.erase(light)
			flickering.erase(light)
	if profile.has("diffusion"):
		_prepare_diffusion(world, profile["diffusion"])
	var seen: Dictionary[int,bool] = {}
	for node: Node in world.find_children("*","GeometryInstance3D",true,false):
		var mat := (node as GeometryInstance3D).material_override as StandardMaterial3D
		if mat != null and mat.get_meta("night_only",false) and not seen.has(mat.get_instance_id()):
			seen[mat.get_instance_id()] = true
			windows.append(mat)
		if mat != null and mat.has_meta("haze") and not seen.has(mat.get_instance_id()):
			seen[mat.get_instance_id()] = true
			hazes.append(mat)
	if profile.has("carried"):
		# Moves every frame: no shadow (its cube map would re-render the whole map each frame).
		var lamp: Dictionary = profile["carried"]
		carried = OmniLight3D.new()
		carried.light_color = Color(String(lamp.get("color","ffc78a")))
		carried.omni_range = float(lamp.get("range",5.0))
		carried.omni_attenuation = float(lamp.get("attenuation",1.4))
		carried.shadow_enabled = false
		if profile.has("diffusion"):
			carried.light_specular = float(profile["diffusion"].get("specular", 0.13))
		carried.set_meta("day_energy",float(lamp.get("day",0.8)))
		carried.set_meta("night_energy",float(lamp.get("night",1.2)))
		world.add_child(carried)
		lamps.append(carried)
	_apply()

## A role supplies the defaults, the fixture's own spill can override them. All pairs
## below run from day to night. Keep the original flicker on the source, never on a
## second shadow map. Offsets are in the fixture's own axes and units.
func _prepare_diffusion(world: Node3D, finish: Dictionary) -> void:
	sun.light_specular = float(finish.get("sun_specular", 0.33))
	for lamp: Light3D in lamps:
		lamp.light_specular = float(finish.get("specular", 0.13))
		var role: String = lamp.get_meta("light_role", "")
		var tint := lamp.light_color
		var warm: bool = tint.r > tint.b + 0.1 and tint.r > tint.g
		var settings: Dictionary = finish.get(role, finish.get("warm" if warm else "cool", {}))
		# Leave a story light its colour even where the furniture or wall carries a lamp.
		if settings.has("near"):
			var near_light: Dictionary = settings["near"]
			for source: Light3D in lamps:
				if source.get_meta("light_role", "") == near_light["role"] and source.global_position.distance_to(lamp.global_position) < float(near_light["radius"]):
					settings = near_light
					break
		if lamp.has_meta("spill"):
			settings = settings.merged(lamp.get_meta("spill"), true)
		# A null tint on a fixture keeps its own authored colour (e.g. forge fire).
		if settings.get("tint") is String:
			lamp.light_color = tint.lerp(Color(String(settings["tint"])), 0.63)
		if settings.has("scale"):
			var scale: Array = settings["scale"]
			lamp.set_meta("day_energy", float(lamp.get_meta("day_energy")) * float(scale[0]))
			lamp.set_meta("night_energy", float(lamp.get_meta("night_energy")) * float(scale[1]))
		if settings.has("energy"):
			lamp.set_meta("day_energy", float(settings["energy"][0]))
			lamp.set_meta("night_energy", float(settings["energy"][1]))
		if settings.has("colors") or settings.has("range") or settings.has("turn"):
			_changing[lamp] = settings
		for bounce: Dictionary in settings.get("bounce", []):
			var offset: Array = bounce["offset"]
			var fill := OmniLight3D.new()
			# Siblings share the fixture's visibility. The source itself can be
			# dark by day even where the same opening admits reflected sunlight.
			fill.position = lamp.transform * Vector3(offset[0], offset[1], offset[2])
			fill.light_specular = 0.0
			fill.light_color = Color(String(bounce["color"]))
			fill.omni_range = float(bounce["range"])
			fill.omni_attenuation = float(bounce.get("attenuation", 1.32))
			fill.set_meta("day_energy", float(bounce.get("day", 0.0)))
			fill.set_meta("night_energy", float(bounce["night"]) / maxf(0.001, float(profile.get("lamp_glow", 1.0))))
			if bounce.has("colors"):
				_changing[fill] = {"colors": bounce["colors"]}
			lamp.get_parent().add_child(fill)
			_reflections.append(fill)
	lamps.append_array(_reflections)
	if not finish.has("paper"):
		return
	for node: Node in world.find_children("*", "GeometryInstance3D", true, false):
		if not node.get_parent().has_meta("light_fixture"):
			continue
		var surface: Material = (node as GeometryInstance3D).material_override
		if surface is ShaderMaterial:
			var color: Variant = surface.get_shader_parameter("tint")
			if color is Color and color.r > 0.64 and color.b < 0.76:
				_paper[surface as ShaderMaterial] = color
		elif surface is StandardMaterial3D and surface.emission_enabled and not _fire.has(surface):
			_fire.append(surface as StandardMaterial3D)

## Only light-of-day changes touch the fixtures. Passing clouds, walking, and lamp
## flicker do not rewrite the paper, the window angles or the attenuation radii.
func _tint_lights(finish: Dictionary) -> void:
	for lamp: Light3D in _changing:
		var settings: Dictionary = _changing[lamp]
		if settings.has("colors"):
			var colors: Array = settings["colors"]
			lamp.light_color = Color(String(colors[0])).lerp(Color(String(colors[1])), amount)
		if lamp is OmniLight3D and settings.has("range"):
			var reach: Array = settings["range"]
			lamp.omni_range = lerpf(float(reach[0]), float(reach[1]), amount)
		if lamp is SpotLight3D and settings.has("turn"):
			lamp.rotation_degrees.y = 180.0 + float(settings["turn"]) * amount
			lamp.spot_angle = lerpf(52.0, float(settings["angle"]), amount)
	for material: ShaderMaterial in _paper:
		var dye: Color = _paper[material]
		var day := dye.lerp(Color("b49257" if dye.g > 0.53 else "a42f21"), float(finish["paper"][2]))
		var tint := day.lerp(dye, amount)
		material.set_shader_parameter("tint", tint)
		material.set_shader_parameter("emission_tint", tint * lerpf(float(finish["paper"][0]), float(finish["paper"][1]), amount))
	for material: StandardMaterial3D in _fire:
		material.emission_energy_multiplier = lerpf(0.11, 1.2, amount)

## Lets go of a freed world's nodes and materials (WorldVoxelView.release_world()); the
## phases and the frame weights stay, so the next build() lights the same hour the same way.
func release() -> void:
	environment = null
	sun = null
	occlusion = null
	carried = null
	lamps.clear()
	_reflections.clear()
	_changing.clear()
	_paper.clear()
	_fire.clear()
	_last_amount = -1.0
	casting.clear()
	_shadows_ranked = false
	_shadows_settled = false
	_lamps_chosen = false
	_lights_limited = false
	_lit_near.clear()
	_present.clear()
	windows.clear()
	hazes.clear()
	flickering.clear()
	profile = {}
	_resolved.clear()
	_area = -1
	_area_mix = 1.0

## Holds one frame: 一直白天 / 一直夜晚, or a test's night. Blends over FRAME_FADE_SECONDS
## unless `immediate`.
func set_frame(frame: String, immediate: bool = false) -> void:
	for name: String in FRAMES:
		_target[name] = 1.0 if name == frame else 0.0
	if immediate:
		weights = _target.duplicate()
		_lamps_chosen = false
		_apply()

## Day or night at once (the older two-frame call, kept for the suites and kits).
func set_night(enabled: bool, immediate: bool = false) -> void:
	set_frame("night" if enabled else "day", immediate)

## The cloud's level (SkyState, 0 .. 4): the light greys and dims toward it over
## CLOUD_FADE_SECONDS, at once when `immediate`. Indoors nothing changes.
func set_cloud_level(level: int, immediate: bool = false) -> void:
	var index: int = 0 if indoor else clampi(level, 0, CLOUD_AMOUNTS.size() - 1)
	_cloud_target = CLOUD_AMOUNTS[index]
	_shadow_target = CLOUD_SHADOWS[index]
	if immediate:
		cloud = _cloud_target
		_shadow = _shadow_target
		_apply()

## Follows the day: the light `minutes` into it (DayClock.day_minutes()). The first call
## after a build snaps; later ones move with the clock.
func set_time(minutes: float, immediate: bool = false) -> void:
	_target = frame_weights_at(minutes, phases)
	if immediate:
		weights = _target.duplicate()
		_apply()

## The frames' weights `minutes` into a day of `day_phases`: the phase's frame, pure through
## the middle of its run of phases, blending linearly into the next frame's over the margins
## either side of the boundary (BLEND_MINUTES at most). Without phases: day.
static func frame_weights_at(minutes: float, day_phases: Array[DayPhaseDefinition]) -> Dictionary[String, float]:
	var result: Dictionary[String, float] = {"dawn": 0.0, "day": 0.0, "dusk": 0.0, "night": 0.0, "midnight": 0.0}
	if day_phases.is_empty():
		result["day"] = 1.0
		return result
	# Runs of phases of one frame: [frame, start, end] in minutes.
	var groups: Array[Array] = []
	var at: float = 0.0
	for phase: DayPhaseDefinition in day_phases:
		if not groups.is_empty() and groups[-1][0] == phase.frame:
			groups[-1][2] += float(phase.minutes)
		else:
			groups.append([phase.frame, at, at + float(phase.minutes)])
		at += float(phase.minutes)
	var day: float = at
	if groups.size() > 1 and groups[0][0] == groups[-1][0]:
		groups[0][1] = groups[-1][1] - day
		groups.remove_at(groups.size() - 1)
	var m: float = fposmod(minutes, day)
	if m < groups[0][1]:
		m += day
	var count: int = groups.size()
	for index: int in count:
		var group: Array = groups[index]
		if m < group[1] or m >= group[2]:
			continue
		var margin: float = minf((group[2] - group[1]) / 4.0, BLEND_MINUTES)
		var previous: Array = groups[(index - 1 + count) % count]
		var next: Array = groups[(index + 1) % count]
		var previous_margin: float = minf((previous[2] - previous[1]) / 4.0, BLEND_MINUTES)
		var next_margin: float = minf((next[2] - next[1]) / 4.0, BLEND_MINUTES)
		if count > 1 and m < group[1] + margin:
			var t: float = (m - (group[1] - previous_margin)) / (previous_margin + margin)
			result[previous[0]] += 1.0 - t
			result[group[0]] += t
		elif count > 1 and m >= group[2] - margin:
			var t: float = (m - (group[2] - margin)) / (margin + next_margin)
			result[group[0]] += 1.0 - t
			result[next[0]] += t
		else:
			result[group[0]] = 1.0
		return result
	result["day"] = 1.0
	return result

## The layout's `light` over the region's default: a frame map over a frame map merges
## frame by frame (a map writing only "dusk" keeps the region's other frames); a [day, night]
## pair, a number, "carried", "areas" or "fog"'s plain keys replace the region's whole key.
static func merge_profile(base: Dictionary, over: Dictionary) -> Dictionary:
	var result: Dictionary = base.duplicate(true)
	for key: String in over:
		var value: Variant = over[key]
		if key == "fog" and value is Dictionary and result.get("fog") is Dictionary:
			result["fog"] = merge_profile(result["fog"], value)
		elif value is Dictionary and result.get(key) is Dictionary and not WHOLE_KEYS.has(key):
			var frames: Dictionary = (result[key] as Dictionary).duplicate()
			frames.merge(value, true)
			result[key] = frames
		else:
			result[key] = value.duplicate(true) if value is Dictionary or value is Array else value
	return result

func advance(delta: float, player: Vector3) -> void:
	_player = player
	var area: int = _area_at(player)
	var changed: bool = false
	if area != _area:
		_area = area
		changed = true
	# Blend the street light into a square over its outer margin, in map pixels.
	var blend: float = 1.0
	if area >= 0:
		var patch: Dictionary = profile["areas"][area]
		var fade: float = float(patch.get("fade", 0.0))
		if fade > 0.0:
			var r: Array = patch["rect"]
			var px := Vector2(player.x, player.z) * VoxelMapGeometry.UNIT
			blend = smoothstep(0.0, fade, minf(minf(px.x-r[0], r[2]-px.x), minf(px.y-r[1], r[3]-px.y)))
	if not is_equal_approx(_area_mix, blend):
		_area_mix = blend
		changed = true
	if carried != null:
		carried.position = player+Vector3(0.3,1.9,0.3)
	var step: float = delta/FRAME_FADE_SECONDS
	for name: String in FRAMES:
		var goal: float = _target[name]
		if not is_equal_approx(weights[name],goal):
			weights[name] = move_toward(weights[name],goal,step)
			changed = true
	if not indoor:
		var cloud_step: float = delta/CLOUD_FADE_SECONDS
		if not is_equal_approx(cloud,_cloud_target):
			cloud = move_toward(cloud,_cloud_target,cloud_step)
			changed = true
		if not is_equal_approx(_shadow,_shadow_target):
			_shadow = move_toward(_shadow,_shadow_target,cloud_step)
			changed = true
		# Clouds passing over: the sun's energy follows the drifting noise every frame.
		if _shadow > 0.0:
			changed = true
	_limit_lamps(delta)
	if changed:
		_apply()
	elif not indoor or not flickering.is_empty():
		_apply_lamps(amount)
	_advance_lamp_shadows(delta)
	_clock += delta

## Which lamps cast a shadow (LAMP_SHADOWS): the set read again now and then, each lamp's
## shadow faded toward being in it or out of it. The first reading sets them at once.
func _advance_lamp_shadows(delta: float) -> void:
	var first: bool = not _shadows_ranked
	_rank_in -= delta
	if first or _rank_in <= 0.0:
		_rank_in = LAMP_SHADOW_RANK_SECONDS
		_shadows_ranked = true
		var nearest: Array[Light3D] = _nearest_lamps()
		if nearest != casting:
			casting = nearest
			_shadows_settled = false
	if _shadows_settled:
		return
	var step: float = 1.0 if first else delta/LAMP_SHADOW_FADE_SECONDS
	_shadows_settled = true
	for lamp: Light3D in lamps:
		if lamp == carried:
			continue
		var goal: float = 1.0 if casting.has(lamp) else 0.0
		var share: float = lamp.shadow_opacity if lamp.shadow_enabled else 0.0
		if is_equal_approx(share,goal):
			continue
		share = move_toward(share,goal,step)
		# A lamp gone dark (faded with distance, hidden with its wall) has no shadow to fade.
		if share < 0.001 or (goal == 0.0 and not lamp.is_visible_in_tree()):
			share = 0.0
		if share > 0.0:
			lamp.shadow_opacity = share
		if lamp.shadow_enabled != (share > 0.0):
			lamp.shadow_enabled = share > 0.0
		if not is_equal_approx(share,goal):
			_shadows_settled = false

## How many lamps cast a shadow now: lamp_shadow_limit indoors, where the lamps are the light;
## out of doors as far as the night has come (none by day, half at dusk, all by night).
func lamp_shadow_count() -> int:
	return lamp_shadow_limit if indoor else ceili(lamp_shadow_limit*clampf(amount,0.0,1.0)-0.0001)

## The lamp_shadow_count() lit lamps nearest the player (on the ground plane, as the lamps'
## own fade), nearest first; one casting now counts as nearer by LAMP_SHADOW_HOLD. Never the
## carried light, and never one that is dark or hidden with its wall.
func _nearest_lamps() -> Array[Light3D]:
	var found: Array[Light3D] = []
	var reach: PackedFloat32Array = []
	var count: int = lamp_shadow_count()
	if count <= 0:
		return found
	for lamp: Light3D in lamps:
		if lamp == carried or not lamp.is_visible_in_tree() or _reflections.has(lamp):
			continue
		var offset: Vector3 = lamp.global_position-_player
		var far: float = Vector2(offset.x,offset.z).length()
		if casting.has(lamp):
			far *= LAMP_SHADOW_HOLD
		var at: int = reach.size()
		while at > 0 and reach[at-1] > far:
			at -= 1
		if at >= count:
			continue
		found.insert(at,lamp)
		reach.insert(at,far)
		if found.size() > count:
			found.resize(count)
			reach.resize(count)
	return found

## lamp_light_limit's choice, out of doors: each lamp's `presence` toward 1 for the nearest that
## give light now, toward 0 for the rest, never more lit than the limit while one fades.
func _limit_lamps(delta: float) -> void:
	if lamp_light_limit < 0 or indoor:
		if _lights_limited:
			_lights_limited = false
			for lamp: Light3D in lamps:
				lamp.set_meta("presence",1.0)
		return
	if not _lights_limited:
		# Every lamp was lit: they fade out from there (or go at once, a first choice).
		_lights_limited = true
		_present.clear()
		for lamp: Light3D in lamps:
			if lamp != carried and float(lamp.get_meta("presence",0.0)) > 0.0:
				_present.append(lamp)
	_light_rank_in -= delta
	if not _lamps_chosen or _light_rank_in <= 0.0:
		_light_rank_in = LAMP_SHADOW_RANK_SECONDS
		_lit_near = _nearest_giving(lamp_light_limit)
	var step: float = delta/LAMP_LIGHT_FADE_SECONDS if _lamps_chosen else INF
	_lamps_chosen = true
	for lamp: Light3D in _present.duplicate():
		if not _lit_near.has(lamp):
			var fading: float = move_toward(float(lamp.get_meta("presence",0.0)),0.0,step)
			lamp.set_meta("presence",fading)
			if fading <= 0.0:
				_present.erase(lamp)
	for lamp: Light3D in _lit_near:
		var presence: float = float(lamp.get_meta("presence",0.0))
		if presence > 0.0 or _present.size() < lamp_light_limit:
			if not _present.has(lamp):
				_present.append(lamp)
			lamp.set_meta("presence",move_toward(presence,1.0,step))

## The `count` lamps nearest the player (on the ground plane) that give light now and are not
## hidden with their wall, nearest first; never the carried light.
func _nearest_giving(count: int) -> Array[Light3D]:
	var found: Array[Light3D] = []
	var reach: PackedFloat32Array = []
	if count <= 0:
		return found
	for lamp: Light3D in lamps:
		if lamp == carried:
			continue
		var far: float = _planar_distance(lamp)
		if far >= LAMP_FADE_END or not lamp.get_parent().is_visible_in_tree() or _unlimited_energy(lamp,amount) <= 0.0:
			continue
		var at: int = reach.size()
		while at > 0 and reach[at-1] > far:
			at -= 1
		if at >= count:
			continue
		found.insert(at,lamp)
		reach.insert(at,far)
		if found.size() > count:
			found.resize(count)
			reach.resize(count)
	return found

## A lamp's day/night energy, faded with its distance out of doors: before any limit or flicker.
func _unlimited_energy(lamp: Light3D, blend: float) -> float:
	var fade: float = 1.0
	if not indoor:
		fade = 1.0-smoothstep(LAMP_FADE_BEGIN,LAMP_FADE_END,_planar_distance(lamp))
	return lerpf(float(lamp.get_meta("day_energy")),float(lamp.get_meta("night_energy"))*float(profile.get("lamp_glow",1.0)),blend)*fade

func _planar_distance(lamp: Light3D) -> float:
	var offset: Vector3 = lamp.global_position-_player
	return Vector2(offset.x,offset.z).length()

func _apply_lamps(blend: float) -> void:
	for lamp: Light3D in lamps:
		var energy: float = _unlimited_energy(lamp,blend)
		if lamp != carried and _lights_limited:
			energy *= float(lamp.get_meta("presence",0.0))
		if lamp.has_meta("flicker"):
			var phase: float = lamp.global_position.x*3.1+lamp.global_position.z*1.7
			energy *= 1.0+float(lamp.get_meta("flicker"))*(sin(_clock*13.0+phase)*0.5+sin(_clock*7.3+phase*2.0)*0.35+sin(_clock*29.0)*0.15)
		if not is_equal_approx(lamp.light_energy,energy):
			lamp.light_energy = energy
		var emitting: bool = energy>0.0
		if lamp.visible!=emitting:
			lamp.visible = emitting

## The weights as a share each (they drift off one while blending).
func _shares() -> Dictionary[String, float]:
	var total: float = 0.0
	for name: String in FRAMES:
		total += weights[name]
	var shares: Dictionary[String, float] = {}
	for name: String in FRAMES:
		shares[name] = weights[name]/total if total > 0.0 else (1.0 if name == "day" else 0.0)
	return shares

func _apply() -> void:
	if environment==null:
		return
	var shares: Dictionary[String, float] = _shares()
	amount = 0.0
	for name: String in FRAMES:
		amount += shares[name]*FRAME_NIGHT[name]
	var sky_color: Color = _color("sky",["9cb5ac","111e35"],shares)
	var ambient_color: Color = _ambient_color(shares)
	var ambient_energy: float = _ambient_energy(shares)
	var sun_color: Color = _sun_color(shares)
	var sun_energy: float = _sun_energy(shares)
	var blur: float = 1.0
	if profile.has("diffusion"):
		var softness: Array = profile["diffusion"]["blur"]
		blur = lerpf(float(softness[0]), float(softness[1]), amount)
	if not indoor and cloud > 0.0:
		# Under cloud (DECISIONS「天气」): the sky and the ambient go toward the region's
		# overcast tint, the sun whitens, weakens and casts a softer shadow; the ambient comes
		# up a little so that 乌云密布 is the darkest day but the road still reads. By night
		# (DECISIONS「夜色与雨后」) the cloud takes the moon's light, not the night's colour: the
		# tint goes to the region's `overcast.night`, or stays its own clear night. The lamps
		# follow the night alone.
		var over: Dictionary = _source("overcast").get("overcast",{})
		# Dawn and dusk take most of the day's tint; the night its own.
		var deep: float = amount*amount
		var by_night: Dictionary = over["night"] if over.get("night") is Dictionary else {}
		var over_sky: Color = Color(String(over.get("sky",OVERCAST_DEFAULT["sky"]))).lerp(Color(String(by_night["sky"])) if by_night.has("sky") else sky_color,deep)
		var over_ambient: Color = Color(String(over.get("ambient",OVERCAST_DEFAULT["ambient"]))).lerp(Color(String(by_night["ambient"])) if by_night.has("ambient") else ambient_color,deep)
		var over_sun: Color = Color(String(over.get("sun",OVERCAST_DEFAULT["sun"]))).lerp(Color(String(by_night["sun"])) if by_night.has("sun") else sun_color,deep)
		sky_color = sky_color.lerp(over_sky,cloud*0.85)
		ambient_color = ambient_color.lerp(over_ambient,cloud*0.8)
		ambient_energy *= 1.0+0.12*cloud
		sun_color = sun_color.lerp(over_sun,cloud*0.6)
		sun_energy *= 1.0-0.6*cloud
		blur += 2.5*cloud
	if not indoor and _shadow > 0.0:
		sun_energy *= 1.0-_shadow*cloud_shadow_at(_player,_clock)
	environment.background_color = sky_color
	environment.ambient_light_color = ambient_color
	environment.ambient_light_energy = ambient_energy
	sun.light_color = sun_color
	sun.light_energy = sun_energy
	if not is_equal_approx(sun.shadow_blur,blur):
		sun.shadow_blur = blur
	var angle := Vector3.ZERO
	var angles: Dictionary = _frames("sun_angle",SUN_ANGLES)
	for name: String in FRAMES:
		var pair: Array = angles[name]
		var frame_angle := Vector3(float(pair[0]),float(pair[1]),0.0)
		if _area_mix < 1.0:
			var base: Array = _resolve("sun_angle.-1",profile.get("sun_angle",SUN_ANGLES))[name]
			frame_angle = Vector3(base[0],base[1],0.0).lerp(frame_angle,_area_mix)
		angle += frame_angle*shares[name]
	environment.tonemap_white = lerpf(_white, float(_source("white").get("white", _white)), _area_mix)
	sun.rotation_degrees = angle
	if profile.has("diffusion") and not is_equal_approx(_last_amount, amount):
		_tint_lights(profile["diffusion"])
		_last_amount = amount
	_apply_lamps(amount)
	var window_glow: float = float(profile.get("window_glow",1.0))
	for mat: StandardMaterial3D in windows:
		mat.emission_energy_multiplier = amount*WINDOW_ENERGY*window_glow
	_apply_bloom()
	# Worked out for the first far thing only: most maps have none.
	var night_light := Color.WHITE
	var night_light_known: bool = false
	for mat: StandardMaterial3D in hazes:
		var opacity: Array = mat.get_meta("haze")
		var alpha: float = lerpf(float(opacity[0]),float(opacity[1]),amount)
		if not mat.has_meta("day_color"):
			mat.albedo_color.a = alpha
			continue
		if not night_light_known:
			night_light = night_light_share(shares)
			night_light_known = true
		var day_color: Color = mat.get_meta("day_color")
		# Its own colour untouched while no night is in the light (no round trip through linear).
		var shown: Color = day_color if night_light == Color.WHITE else (day_color.srgb_to_linear()*night_light).linear_to_srgb()
		mat.albedo_color = Color(shown,alpha)
	var fog_source: Dictionary = _source("fog")
	if fog_source.has("fog"):
		var fog: Dictionary = fog_source["fog"]
		environment.fog_enabled = true
		# `depth`: [begin, end] units from the camera — what lies far behind the place (another of
		# the 迷阵's illusions on the same line of sight) fades out into the fog by `depth_density`.
		# The mode goes first, and only when it changes: assigning `fog_mode` in Godot 4.7.2 resets
		# `fog_density` to 1.0, which set after the density here fogged every outdoor map solid.
		var depth_fog: bool = fog.has("depth")
		var mode: Environment.FogMode = Environment.FOG_MODE_DEPTH if depth_fog else Environment.FOG_MODE_EXPONENTIAL
		if environment.fog_mode != mode:
			environment.fog_mode = mode
		environment.fog_light_color = _blend_color(_resolve("fog.color.%d" % _area,fog.get("color",["9fb0a8","1c2433"])),shares)
		if depth_fog:
			var depth: Array = fog["depth"]
			environment.fog_depth_begin = float(depth[0])
			environment.fog_depth_end = float(depth[1])
			var depth_density: Variant = fog.get("depth_density",1.0)
			if depth_density is Dictionary or depth_density is Array:
				environment.fog_density = _blend_amount(_resolve("fog.depth_density.%d" % _area,depth_density),shares)
			else:
				environment.fog_density = float(depth_density)
		else:
			environment.fog_density = _blend_amount(_resolve("fog.density.%d" % _area,fog.get("density",[0.0,0.0])),shares)
		# A local bank of mist on an otherwise clear map should not pop in
		# at full density on crossing the edge of the light's fade margin.
		if _area_mix < 1.0 and not profile.has("fog"):
			environment.fog_density *= _area_mix
		environment.fog_height = float(fog.get("height",-1.0))
		environment.fog_height_density = float(fog.get("height_density",0.4))
		environment.fog_sky_affect = 0.0
	elif environment.fog_enabled:
		environment.fog_enabled = false
	occlusion.set_night(amount,window_glow)

## A street may catch a little light even by day. Ease its halo in over
## the same margin as the sun, keeping the region's night-only default.
func _apply_bloom() -> void:
	var base: Dictionary = profile.get("bloom", {})
	var patch: Dictionary = profile["areas"][_area].get("bloom", {}) if _area >= 0 else {}
	var share: float = 0.0 if patch.is_empty() else _area_mix
	var intensity: float = 0.0 if base.is_empty() else float(base.get("intensity", 0.5)) * amount
	if share > 0.0:
		var local := lerpf(float(patch.get("day", 0.0)), float(patch.get("intensity", base.get("intensity", 0.5))), amount)
		intensity = lerpf(intensity, local, share)
	var active: bool = not base.is_empty() and amount > 0.01
	var on: bool = halo and (intensity > 0.01 if share > 0.0 else active)
	if environment.glow_enabled != on:
		environment.glow_enabled = on
	if not on:
		return
	environment.glow_intensity = intensity
	var strength := float(base.get("strength", 1.0))
	var scatter := float(base.get("bloom", 0.0))
	var threshold := float(base.get("threshold", 1.0))
	environment.glow_strength = lerpf(strength, float(patch.get("strength", strength)), share)
	environment.glow_bloom = lerpf(scatter, float(patch.get("bloom", scatter)), share)
	environment.glow_hdr_threshold = lerpf(threshold, float(patch.get("threshold", threshold)), share)

## How much of the sun a passing cloud takes at `at` at `seconds` (0 none .. 1 all of the
## shadow's reach): one low-frequency field drifting over the map, so the whole screen
## darkens and brightens as a cloud goes over, never a hard edge.
func cloud_shadow_at(at: Vector3, seconds: float) -> float:
	var x: float = at.x*CLOUD_SHADOW_SCALE+seconds*CLOUD_SHADOW_SPEED
	var z: float = at.z*CLOUD_SHADOW_SCALE+seconds*CLOUD_SHADOW_SPEED*0.6
	return clampf(_cloud_noise.get_noise_2d(x,z)*0.5+0.5,0.0,1.0)

func _ambient_color(shares: Dictionary[String, float]) -> Color:
	return _color("ambient",["c7bdac","929bac"] if indoor else ["b4c4c9","738db8"],shares)

func _ambient_energy(shares: Dictionary[String, float]) -> float:
	return _amount("ambient_energy",[0.55,0.43] if indoor else [0.38,0.30],shares)

func _sun_color(shares: Dictionary[String, float]) -> Color:
	return _color("sun",["fff0d6","91b3ee"],shares)

func _sun_energy(shares: Dictionary[String, float]) -> float:
	return _amount("sun_energy",[0.40,0.10] if indoor else [0.85,0.32],shares)

## The light that falls on the land at `shares`, linear: the ambient and the sun together.
func _land_light(shares: Dictionary[String, float]) -> Color:
	return _ambient_color(shares).srgb_to_linear()*_ambient_energy(shares)+_sun_color(shares).srgb_to_linear()*_sun_energy(shares)

## What the night leaves of the day's light at `shares`, per channel (linear; white by dawn,
## day and dusk): the night frames' light over the day frame's, by the night frames' share.
## What no light reaches (a haze's `day_color`) takes it, so a far hill darkens with the land
## and in the region's own night colour. Where the frames are all one (a cave) it stays white.
func night_light_share(shares: Dictionary[String, float]) -> Color:
	var night: float = shares["night"]+shares["midnight"]
	if night <= 0.0:
		return Color.WHITE
	var day_only: Dictionary[String, float] = {}
	var night_only: Dictionary[String, float] = {}
	for name: String in FRAMES:
		day_only[name] = 1.0 if name == "day" else 0.0
		night_only[name] = shares[name]/night if name == "night" or name == "midnight" else 0.0
	var by_day: Color = _land_light(day_only)
	var by_night: Color = _land_light(night_only)
	var left := Color.WHITE
	for channel: int in 3:
		if by_day[channel] > 0.0:
			left[channel] = clampf(by_night[channel]/by_day[channel],0.0,1.0)
	return Color.WHITE.lerp(left,night)

func _color(key: String, fallback: Array, shares: Dictionary[String, float]) -> Color:
	var color: Color = _blend_color(_frames(key,fallback),shares)
	if _area_mix < 1.0:
		return _blend_color(_resolve(key+".-1",profile.get(key,fallback)),shares).lerp(color,_area_mix)
	return color

func _amount(key: String, fallback: Array, shares: Dictionary[String, float]) -> float:
	var energy: float = _blend_amount(_frames(key,fallback),shares)
	if _area_mix < 1.0:
		return lerpf(_blend_amount(_resolve(key+".-1",profile.get(key,fallback)),shares),energy,_area_mix)
	return energy

static func _blend_color(frames: Dictionary, shares: Dictionary[String, float]) -> Color:
	var result := Color(0,0,0,0)
	for name: String in FRAMES:
		result += Color(String(frames[name]))*shares[name]
	return result

static func _blend_amount(frames: Dictionary, shares: Dictionary[String, float]) -> float:
	var result: float = 0.0
	for name: String in FRAMES:
		result += float(frames[name])*shares[name]
	return result

## `key`'s five frames from where the player is (the area's or the map's; `fallback` when
## neither writes it), resolved and cached.
func _frames(key: String, fallback: Variant) -> Dictionary:
	var source: Dictionary = _source(key)
	return _resolve("%s.%d" % [key,_area],source.get(key,fallback))

## A written value as five frames: a frame map (missing frames interpolated by FRAME_MINUTES
## between the written ones), or a [day, night] pair (midnight as night).
func _resolve(cache_key: String, value: Variant) -> Dictionary:
	if _resolved.has(cache_key):
		return _resolved[cache_key]
	var frames: Dictionary = resolve_frames(value)
	_resolved[cache_key] = frames
	return frames

static func resolve_frames(value: Variant) -> Dictionary:
	var known: Dictionary = {}
	if value is Dictionary:
		for name: String in FRAMES:
			if (value as Dictionary).has(name):
				known[name] = value[name]
	elif value is Array and (value as Array).size() >= 2:
		known = {"day": value[0], "night": value[1], "midnight": value[1]}
	if known.is_empty():
		return {}
	var result: Dictionary = {}
	for name: String in FRAMES:
		if known.has(name):
			result[name] = known[name]
			continue
		# The nearest written frames before and after on the day's circle.
		var at: float = FRAME_MINUTES[name]
		var before: String = ""
		var before_gap: float = INF
		var after: String = ""
		var after_gap: float = INF
		for other: String in known:
			var gap_before: float = fposmod(at-FRAME_MINUTES[other],1440.0)
			var gap_after: float = fposmod(FRAME_MINUTES[other]-at,1440.0)
			if gap_before < before_gap:
				before_gap = gap_before
				before = other
			if gap_after < after_gap:
				after_gap = gap_after
				after = other
		var t: float = before_gap/(before_gap+after_gap) if before != after else 0.0
		var a: Variant = known[before]
		var b: Variant = known[after]
		if a is String:
			result[name] = Color(String(a)).lerp(Color(String(b)),t).to_html(false)
		elif a is Array:
			var mixed: Array = []
			for index: int in (a as Array).size():
				mixed.append(lerpf(float(a[index]),float(b[index]),t))
			result[name] = mixed
		else:
			result[name] = lerpf(float(a),float(b),t)
	return result

## Where a key's values come from: the player's area if it sets the key, else the map.
func _source(key: String) -> Dictionary:
	if _area >= 0:
		var area: Dictionary = profile["areas"][_area]
		if area.has(key):
			return area
	return profile

func _area_at(at: Vector3) -> int:
	var areas: Array = profile.get("areas",[])
	for i: int in areas.size():
		var r: Array = areas[i]["rect"]
		if Rect2(r[0],r[1],r[2]-r[0],r[3]-r[1]).has_point(Vector2(at.x,at.z)*32.0):
			return i
	return -1
