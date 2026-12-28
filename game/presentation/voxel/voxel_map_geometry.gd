class_name VoxelMapGeometry
extends Node3D

## Visual geometry only. The authored TileMapLayer remains the collision authority.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const Prisms = preload("res://presentation/voxel/props/voxel_prisms.gd")
const Furniture = preload("res://presentation/voxel/props/voxel_furniture.gd")
const Fixtures = preload("res://presentation/voxel/props/voxel_fixtures.gd")
const TradeProps = preload("res://presentation/voxel/props/voxel_trade_props.gd")
const Wilds = preload("res://presentation/voxel/props/voxel_wilds.gd")
const ShrineProps = preload("res://presentation/voxel/props/voxel_shrine_props.gd")
const Woods = preload("res://presentation/voxel/props/voxel_woods.gd")
const Town = preload("res://presentation/voxel/props/voxel_town.gd")
const Waterside = preload("res://presentation/voxel/props/voxel_waterside.gd")
const Garden = preload("res://presentation/voxel/props/voxel_garden.gd")
const Household = preload("res://presentation/voxel/props/voxel_household.gd")
const Critter = preload("res://presentation/voxel/actors/voxel_critter.gd")
const PetalDrift = preload("res://presentation/voxel/terrain/voxel_petal_drift.gd")
const Canvas = preload("res://presentation/voxel/props/voxel_canvas.gd")
const TiledRoof = preload("res://presentation/voxel/props/voxel_tiled_roof.gd")
const UNIT: float = 32.0
## Kinds hung overhead, between the camera and whoever walks beneath (a lantern over a shop's
## counter covered the head of the player standing there to trade, owner 2026-11-11): they open
## over a person like any occluder (VoxelOcclusion) unless their look says `occludes: false`.
const OVERHEAD_KINDS: Array[String] = ["hanging_lantern","lantern_string","hanging_rope"]
## Gate roofs, screens, tall fittings and even a shop flag can cover a whole face from
## one of the two street views. As with hanging lanterns, a look can opt out explicitly.
## A tree set down by hand is one of them (DECISIONS「手摆的树也透开」): 117 of 499 said nothing
## of `occludes` and never opened, 52 of those hid whoever walked behind them whole.
const SIGHT_BLOCKERS: Array[String] = [
	"gate_tower", "gateway", "compound_wall", "city_wall", "moon_gate", "overhang", "screen_wall",
	"pavilion", "pavilion_post", "pole_eaves", "stair_run", "column", "tent_pole", "post",
	"sign", "pole_banner", "flagpole", "lantern_post", "bookcase", "shelf", "empty_shelf",
	"silk_curtain", "curtain", "shrine_niche", "deity", "temple_bell", "stele", "beast_statue",
	"stone_door", "red_door", "iron_palisade", "fence", "banner", "stall", "cart",
	"lamp_stand", "wall_lantern", "stone_lantern", "brazier", "incense_burner", "altar_terrace",
	"jetty", "ferry", "torch", "brick_shrine", "crack", "vines", "animal_hide",
	"cave_mouth", "cairn", "reeds", "cobweb", "rockery", "standing_rock", "tree",
]
## Kinds always on a wall (else a look's `wall_mounted` says so): hidden with a cut-away wall.
const MOUNTED_KINDS: Array[String] = ["window","wall_scroll","closed_door"]
## Kinds that are a piece of wall standing out from a wall (a gate's cheek): where the wall they
## touch is cut away for the view they are cut down with it, to the same foot.
const WALL_STUB_KINDS: Array[String] = ["gate_cheek"]
## Kinds that hold a crown up over more ground than their own box (a tree set down by hand):
## the roots of those drawn are kept in `crowned`, for whoever asks what stands over the ground
## there (BattleLens: how much of a fighter a crown stands before).
const CROWNED_KINDS: Array[String] = ["tree","great_pine","great_tree"]
var shapes := Shapes.new()
var rng := RandomNumberGenerator.new()
var occluders: Array[Dictionary] = []
## The roots of the CROWNED_KINDS props drawn and of the trees the cliffs grew (_dress_cliffs()).
var crowned: Array[Node3D] = []
var cutaway_roofs: Array[Dictionary] = []
var footprints: Array[Rect2] = []
var _cart_tracks: Array[Dictionary] = []
var indoor: bool = false
var foliage: VoxelFoliage
## 落叶 (DECISIONS「风与落叶」): the leaves the wind takes from the map's trees; null where nothing grows.
var leaf_fall: VoxelLeafFall
var drifts: PetalDrift
var meadow := FastNoiseLite.new()
var flora: Dictionary = {}
## flora `zones`: zone id -> overrides (grown by `margin` px) where a place shades into the
## next region (雪亭镇's north end thinning toward the bare mountain).
var flora_regions: Array[Dictionary] = []
## flora `areas` that lay their own ground (`ground_styles`: kind -> style, over the layout's
## `ground` for that stretch only, whatever else covers it): 水烟阁's maple litter along the
## 官道, 雪亭镇's 青石板 on the highway beyond the town's big slabs.
var ground_areas: Array[Dictionary] = []
## Shapes the wandering seams between road surfaces (`_fray_seams`).
var seam_noise := FastNoiseLite.new()
## Shades a wood's `tree_chance` slowly across the map (`_tree_sites`): thickets, thin
## places and clearings instead of one even scatter.
var grove_noise := FastNoiseLite.new()
var _walls: Node3D
## Cut-away walls are knee height and hide nothing, so they are not occluders.
var _low_walls: Node3D
var ground: VoxelGround
## A compound keeps its room lighting. Only these yards see the sky (world x,z).
var open_air: Array[Rect2] = []
var rain_shelters: Array[AABB] = []
## DECISIONS「夜色与雨后」: the ground wet in the rain.
var wet: VoxelWetGround
var finish: VoxelMapFinish
var _finish_config: Dictionary
## DECISIONS「地图外面」: the land far below and the mist at the map's foot.
var outside: VoxelOutside
## The lowest thing the map shows under itself (a pit's floor, a prop set down by `elevation`).
var lowest: float = 0.0
var tree_shapes := VoxelTree.new()
## Trees by 16-unit chunk: {"node": the grove, "crowns": crown mesh -> transforms}. A big
## forest is a few hundred draws this way, not thousands.
const GROVE: float = 16.0
var _groves: Dictionary[Vector2i, Dictionary] = {}
var landmass: VoxelLandmass
## Raised rock for `cliff`/`chasm` cells (layout `cliffs`); null where a map has none.
var cliffs: VoxelCliffs
## Water surfaces (layout `water`); a map without water cells draws none.
var water: VoxelWater
var water_config: Dictionary = {}
const Paddies = preload("res://presentation/voxel/terrain/voxel_paddies.gd")
var _paddies: Paddies
## Ground kind -> {"style": "scree", "colors": [...]} (layout `ground`); a town keeps its paving.
var ground_styles: Dictionary = {}
var edge_config: Dictionary = {}
## Indoor walls on the camera's near side, cut low (layout `low_walls`: pixel rects).
var low_walls: Array[Rect2] = []
var left_low_walls: Array[Rect2] = []
## Near walls are cut low (indoors, or an outdoor map with low walls of its own).
var cuts: bool = false
var side_walls: Array[Node3D] = []
var _side_high_walls: Array[Node3D] = []
var mounted_props: Array[Dictionary] = []
var passage_props: Array[Dictionary] = []
## Props on the stage only sometimes (`present` / `until` in their look, DECISIONS「舞台道具」): each
## a node of its own, shown or hidden as the stage is judged (WorldVoxelView.restage()).
var staged_props: Array[Dictionary] = []
var palette: Dictionary = {}
## Walls of another stuff inside rects (layout `wall_looks`): "rock" (a room built against
## the mountain) or "earth" (土墙), with their colours.
var wall_looks: Array = []
var _wall_rects: Array[Rect2] = []
## How high the walls stand (`wall_height`, units): a great hall's taller than a room's 3.2.
var wall_height: float = 3.2
var surfaces: Dictionary = {}
var floor_openings: Array[Rect2] = []
## Unlike stairs, an excavated furnishing also cuts the slab under the surface.
var _excavated: Dictionary[Vector2i, bool] = {}
## Prop kinds no props file draws (layout looks and voxel configs); tests require none.
var unknown_kinds: Array[String] = []
var furniture := Furniture.new()
var fixtures := Fixtures.new()
var trade_props := TradeProps.new()
var wilds := Wilds.new()
var shrine_props := ShrineProps.new()
var woods := Woods.new()
var town := Town.new()
var waterside := Waterside.new()
var garden := Garden.new()
var household := Household.new()
## How lived in the rooms look (the scene's RoomLife): worn floors, old walls, things on walls.
var life := VoxelLife.new()
## The ground as drawn: cell -> kind, a zone's `surfaces` applied.
var terrain_cells: Dictionary[Vector2i, String] = {}
## Birds, dust, smoke and drips (layout `ambience`, and the props that make them).
var ambience: VoxelAmbience
## Small animals loose on the map (layout `critters`), for the tests.
var critters: Array[Node3D] = []

## An exit command's compass direction on the map (north is up); zero for any other verb.
static func compass(command: String) -> Vector2:
	var base: String = command.trim_suffix("up").trim_suffix("down") if command not in ["up","down"] else ""
	var directions: Dictionary = {"north":Vector2.UP,"south":Vector2.DOWN,"east":Vector2.RIGHT,"west":Vector2.LEFT,
		"northeast":Vector2(1,-1),"northwest":Vector2(-1,-1),"southeast":Vector2(1,1),"southwest":Vector2(-1,1)}
	return (directions.get(base,Vector2.ZERO) as Vector2).normalized()

## The map's zones and passages; looking them up walks every node of the 2D map.
var areas: Array[Node] = []
## How long the build works per frame behind the loading screen (breathe()); 0: all in one frame.
var slice_usec: int = 0
var _slice_ends: int = 0
## The view's next frame: the build goes on. Its own signal, so a build whose view has left the
## tree simply waits, and one whose world is freed is gone with it.
signal next_slice

static func point(at: Vector2, height: float = 0.0) -> Vector3:
	return Vector3(at.x / UNIT, height, at.y / UNIT)

## The kind of ground drawn under `at` (2D); "" off the map.
func ground_kind(at: Vector2) -> String:
	return terrain_cells.get(Vector2i(floori(at.x/16.0)*16+8, floori(at.y/16.0)*16+8), "")

func _notification(what: int) -> void:
	# A worker thread may still be settling this map's boxes (Shapes.settle_coplanar_in_background).
	if what == NOTIFICATION_PREDELETE:
		shapes.abandon_settling()

func _init() -> void:
	grove_noise.seed = 2741
	grove_noise.frequency = 0.0035

## A region's default flora (data/<region>/voxel/flora.json: its tree, bark, grass and flower
## colours) under a map's own `flora`: the map's keys win, except `crown_colors` and
## `bark_colors`, where the map overrides species one by one.
static func merge_flora(region: Dictionary, own: Dictionary) -> Dictionary:
	var result: Dictionary = region.duplicate(true)
	for key: String in own:
		var value: Variant = own[key]
		if key in ["crown_colors","bark_colors"] and value is Dictionary and result.get(key) is Dictionary:
			var species: Dictionary = (result[key] as Dictionary).duplicate()
			species.merge(value,true)
			result[key] = species
		else:
			result[key] = value.duplicate(true) if value is Dictionary or value is Array else value
	return result

## Lets a frame draw once this frame's share of the build is spent (`now`: at once). With
## `slice_usec` 0 it does nothing and the build stays one long frame. Only this node waits,
## never its RefCounted helpers. Frames change nothing built: the shapes come in the same
## order from the same seed.
func breathe(now: bool = false) -> void:
	if slice_usec <= 0 or (not now and Time.get_ticks_usec() < _slice_ends):
		return
	await next_slice
	_slice_ends = Time.get_ticks_usec() + slice_usec

func _shelter_room(rect: Rect2) -> void:
	var span := rect.size / UNIT
	rain_shelters.append(AABB(point(rect.position, -1.0), Vector3(span.x, wall_height + 1.35, span.y)))


func make(map: WorldMapController, layout: Dictionary) -> void:
	for node: Node in map.find_children("*","Area2D",true,false):
		if node is WorldPhysicalZoneArea2D or node is WorldPassageArea2D:
			areas.append(node)
	rng.seed = 7819
	furniture.rng = rng
	shapes.spatial_batching = true
	shapes.settle_for_map = true
	indoor = layout.get("indoor", false)
	_finish_config = layout.get("finish", {})
	if not _finish_config.is_empty():
		finish = VoxelMapFinish.new(map, _finish_config)
		if layout.get("courtyard", false):
			open_air = VoxelWeather.courts(map, _finish_config)
			# Some roof openings occupy just part of a hall or lie between
			# rooms. Use the existing terrace or light well's paving bounds.
			for patch: Dictionary in layout.get("reshape", []):
				if patch.get("open_air", false):
					var rect: Array = patch["rect"]
					var corner := Vector2(rect[0], rect[1]) / UNIT
					open_air.append(Rect2(corner, Vector2(rect[2], rect[3]) / UNIT - corner))
		if _finish_config.has("shelters"):
			rain_shelters = VoxelWeather.roof_boxes(layout.get("props", []), _finish_config["shelters"], map.get_node_or_null("Furnishings"))
	rain_shelters.append_array(VoxelWeather.dry_boxes(layout.get("dry", [])))
	shapes.spatial_cell_size = 6.0 if indoor else 12.0
	flora = layout.get("flora", {})
	tree_shapes.palettes = flora.get("crown_colors",{})
	tree_shapes.barks = flora.get("bark_colors",{})
	tree_shapes.jade_bamboo = bool(flora.get("jade_bamboo",false))
	# flora `areas`: [{"rect": px, overrides}] for a stretch inside a zone (npath3's starved
	# pines); they come before the zones, so the smaller patch wins. An area's or zone's
	# `crown_colors` override the map's species by species (`merge_flora`).
	# An area may cover several stretches (`rects` instead of `rect`).
	for area: Dictionary in flora.get("areas",[]):
		var merged: Dictionary = merge_flora(flora,area)
		for r: Array in area.get("rects",[area.get("rect")]):
			flora_regions.append({"rect":Rect2(r[0],r[1],r[2]-r[0],r[3]-r[1]),"style":merged})
			if area.has("ground_styles"):
				ground_areas.append({"rect":Rect2(r[0],r[1],r[2]-r[0],r[3]-r[1]),"styles":area["ground_styles"]})
	for node: Node in areas:
		var zone := node as WorldPhysicalZoneArea2D
		if zone != null and flora.get("zones",{}).has(String(zone.zone_id)):
			var settings: Dictionary = flora["zones"][String(zone.zone_id)]
			var merged: Dictionary = merge_flora(flora,settings)
			flora_regions.append({"rect":zone.global_rect().grow(float(settings.get("margin",0))),"style":merged})
	palette = layout.get("palette", {})
	surfaces = layout.get("surfaces", {})
	wall_looks = layout.get("wall_looks", [])
	wall_height = float(layout.get("wall_height", 3.2))
	# A roofed room inside an outdoor map uses its physical zone, including
	# where the camera has cut the walls low.
	for id: String in _finish_config.get("roofed_zones", []):
		_shelter_room(map.physical_zone(StringName(id)).global_rect())
	# Use the same room outline for the masonry, the lifted roof and the
	# ground beneath it. The rain mask is laid before any wall cells are drawn.
	for look: Dictionary in wall_looks:
		var r: Array = look["rect"]
		var rect := Rect2(r[0], r[1], r[2]-r[0], r[3]-r[1])
		_wall_rects.append(rect)
		if finish != null and layout.get("cutaway_rooms", false) and look.has("tile_roof"):
			_shelter_room(rect)
	edge_config = layout.get("edge", {})
	ground_styles = layout.get("ground", {})
	water_config = layout.get("water", {})
	if water_config.get("kinds",{}).has("paddy"):
		_paddies = Paddies.new(layout.get("props",[]))
	if layout.has("cliffs"):
		cliffs = VoxelCliffs.new(layout["cliffs"])
	for a: Array in layout.get("low_walls", []):
		low_walls.append(Rect2(Vector2(a[0],a[1]), Vector2(a[2]-a[0],a[3]-a[1])))
	for a: Array in layout.get("low_walls_left", layout.get("low_walls", [])):
		left_low_walls.append(Rect2(Vector2(a[0],a[1]), Vector2(a[2]-a[0],a[3]-a[1])))
	if layout.get("cutaway_rooms",false):
		for node: Node in areas:
			if node is WorldPhysicalZoneArea2D:
				var room: Rect2 = (node as WorldPhysicalZoneArea2D).global_rect()
				var south := Rect2(Vector2(room.position.x,room.end.y-32),Vector2(room.size.x,32))
				low_walls.append(south)
				left_low_walls.append(south)
				low_walls.append(Rect2(Vector2(room.end.x-32,room.position.y),Vector2(32,room.size.y)))
				left_low_walls.append(Rect2(room.position,Vector2(32,room.size.y)))
	for prop: Dictionary in layout.get("props", []):
		if prop.has("verge") and prop.get("ruts",false):
			_cart_tracks.append(prop)
		if prop.get("kind","") == "dry_shaft":
			# The passage is both the mouth and the hole under its masonry.
			for area: Node in areas:
				if area is WorldPassageArea2D and area.portal_id == StringName(prop["on_passage"]):
					floor_openings.append(area.global_rect())
					break
		elif prop.get("kind","") in ["stairwell","drop"]:
			var at: Array = prop["at"]
			var size: Array = prop["size"]
			var extent := Vector2(size[0],size[1])
			floor_openings.append(Rect2(Vector2(at[0],at[1])-extent/2,extent))
	meadow.seed = 8147
	seam_noise.seed = 3511
	seam_noise.frequency = 0.03
	meadow.frequency = 0.009
	meadow.fractal_octaves = 2
	_walls = _node()
	occluders.append({"node": _walls})
	_low_walls = _node()
	# Outdoors too a room's near walls are cut low when the layout asks (湘园's little rooms
	# among the trees: `cutaway_rooms` on an outdoor map).
	cuts = indoor or not low_walls.is_empty()
	for side: int in 2 if cuts else 0:
		var group: Node3D = _node()
		side_walls.append(group)
		var high: Node3D = _node(Vector3.ZERO,group)
		_side_high_walls.append(high)
		occluders.append({"node":high})
	if not indoor or layout.get("courtyard",false):
		foliage = VoxelFoliage.new()
		foliage.greens = flora.get("grass_colors",foliage.greens)
		foliage.petals = flora.get("flower_colors",foliage.petals)
		foliage.gust = float(flora.get("wind",0.0))
		foliage.butterfly_count = int(flora.get("butterflies",8))
		foliage.density = GraphicsQuality.grass()
		add_child(foliage)
		leaf_fall = VoxelLeafFall.new()
		add_child(leaf_fall)
		if flora.has("petal_drifts"):
			drifts = PetalDrift.new()
			drifts.scatter(flora["petal_drifts"])
			add_child(drifts)
	for building: Dictionary in layout.get("buildings", []):
		var a: Array = building["rect"]
		footprints.append(Rect2(Vector2(a[0],a[1]), Vector2(a[2]-a[0],a[3]-a[1])))
	ground = VoxelGround.new()
	ground.bank_shine = float(_finish_config.get("bank_shine", 1.0))
	waterside.bank_shine = ground.bank_shine
	wilds.bank_shine = ground.bank_shine
	ground.parent = self
	set_meta("flat",true)
	if not indoor or not open_air.is_empty() or (layout.get("courtyard",false) and layout.get("sunbreaks",{}).get("stone_wear",0.0)>0.0):
		var district: Dictionary = layout.get("street_life", layout.get("sunbreaks", {}))
		wet = VoxelWetGround.new(float(district.get("stone_wear", 0.0)), float(_finish_config.get("wet_shine", 1.0)))
		wet.paving_only = _finish_config.get("paving_only", false)
		shapes.ground_material = wet.material
	elif finish != null:
		# Bind the same surface with wetness fixed at zero under a roof.
		var dry := ShaderMaterial.new()
		dry.shader = VoxelWetGround.GROUND
		shapes.ground_material = dry
	ground.root_ferns = flora.get("root_ferns",true)
	ground.shapes = shapes
	ground.rng = rng
	ground.noise = meadow
	ground.foliage = foliage
	ground.footprints = footprints
	ground.weather = layout.get("weather",[])
	ground.tints = layout.get("ground_tints",{})
	for trail: Dictionary in _cart_tracks:
		if trail.has("axle"):
			ground.press_wheels(trail.get("points",[]),float(trail["axle"]))
	ground.style_at = func(cell: Vector2i, kind: String) -> Dictionary: return _ground_style(Vector2(cell),kind)
	for kind: String in ground_styles:
		if ground_styles[kind].get("style","")=="scree":
			ground.loose.append(kind)
	ambience = VoxelAmbience.new()
	ambience.name = "Ambience"
	add_child(ambience)
	ambience.configure(layout.get("ambience",{}))
	wilds.ambience = ambience
	wilds.rng = rng
	shrine_props.ambience = ambience
	woods.ambience = ambience
	fixtures.ambience = ambience
	woods.rng = rng
	woods.tree_shapes = tree_shapes
	woods.leaf_fall = leaf_fall
	furniture.ambience = ambience
	trade_props.rng = rng
	trade_props.ambience = ambience
	town.rng = rng
	town.ambience = ambience
	waterside.rng = rng
	waterside.ambience = ambience
	garden.rng = rng
	garden.ambience = ambience
	garden.ties = fixtures.ties
	household.ambience = ambience
	life.prepare(self,map,layout)
	# Read the furnishings before sowing the grass. Dress them at the usual
	# point below so their own random stream and the terrain's stay unchanged.
	var furnishings: Node = map.get_node_or_null("Furnishings")
	var pieces: Array[Dictionary] = []
	woods.pillar_tops.clear()
	town.hitching_posts.clear()
	if furnishings != null:
		for node: Node in furnishings.get_children():
			var piece := furnishing(node as Node2D)
			pieces.append(piece)
			if piece.has("paving_ring"):
				ground.set_ring((node as Node2D).global_position, piece["paving_ring"])
			if (piece["kind"] == "dig_pit" and piece.has("strata")) or (piece["kind"] == "derrick" and piece.get("haul", false)):
				var extent: Vector2 = node.get_meta("footprint")
				# Keep one cell beneath the broken rim. The shaft lines the cut.
				var mouth := Rect2((node as Node2D).global_position - extent / 2, extent).grow(-16.0)
				for cell: Vector2i in cells_within(mouth):
					_excavated[cell] = true
				lowest = minf(lowest, -float(piece.get("depth", 1.5)))
			# A banyan can precede its supporting roots in the draw order.
			if piece.get("kind") == "pillar_root":
				woods.pillar_tops.append(point((node as Node2D).global_position, float(piece.get("height",6.0))))
			elif piece.get("kind") == "post":
				town.hitching_posts.append(point((node as Node2D).global_position, float(piece.get("height",3.1))*0.82))
	if foliage != null and flora.has("sward"):
		foliage.sward = VoxelFoliage.Sward.new(flora["sward"], layout, pieces)
	await breathe()
	await _terrain(map, layout.get("reshape",[]), layout.get("exit_trails",{}), VoxelOutside.kind_of(layout))
	# Roofs lift before the player can reach anyone inside. The walls
	# supply their dimensions and position for both cloth and tile.
	for i: int in _wall_rects.size():
		var look: Dictionary = wall_looks[i]
		if not look.has("canopy") and not look.has("tile_roof"):
			continue
		var rect := _wall_rects[i]
		var span := rect.size / UNIT
		var frame := _node(point(rect.get_center()) + Vector3.UP * (wall_height + 0.35))
		var roof := _node(Vector3.ZERO, frame)
		if look.has("tile_roof"):
			TiledRoof.build(shapes, roof, span, look, ambience)
		else:
			Canvas.fly(shapes, roof, span, look)
		occluders.append({"node":frame})
		cutaway_roofs.append({"node":roof, "half":span * 0.5 + Vector2.ONE * 3.25, "enclosure":rect})
		await breathe()
	if leaf_fall != null:
		# Use the same landing test for litter under trees and windblown leaves.
		leaf_fall.lands = _leaf_lands
	for building: Dictionary in layout.get("buildings", []):
		_building(map, building)
		await breathe()
	# Strings tied to named posts need the furnishings' actual positions first.
	var strings: Array[Dictionary] = []
	for prop: Dictionary in layout.get("props", []):
		if prop["kind"]=="dry_stream" and prop.get("silt",false):
			ground.loess.channel(prop)
		if prop["kind"]=="lantern_string" and prop.has("posts"):
			strings.append(prop)
			continue
		# Pin close-up details to the interaction. The atlas has no bound areas.
		if prop.has("on_passage"):
			for area: Node in areas:
				var passage := area as WorldPassageArea2D
				if passage == null or passage.portal_id != StringName(prop["on_passage"]):
					continue
				var bounds := passage.global_rect()
				var middle := map.to_local(bounds.get_center())
				var portal: PortalDefinition = GameContent.catalog().portal(passage.portal_id)
				var facing := compass(portal.legacy_command)
				_prop(prop.merged({"at":[middle.x,middle.y],
					"size":[maxf(bounds.size.x,bounds.size.y),minf(bounds.size.x,bounds.size.y)],
					"rotation":rad_to_deg(atan2(facing.x,facing.y))},true))
				break
		elif prop.has("on_landmark"):
			var area: Area2D = map.landmark_areas.get(StringName(prop["on_landmark"]))
			if area != null:
				var local := map.to_local(area.global_position)
				_prop(prop.merged({"at":[local.x,local.y]},true))
		else:
			_prop(prop)
		await breathe()
	for data: Dictionary in pieces:
		life.dress(data)
		_prop(data)
		await breathe()
	for string: Dictionary in strings:
		var points: Array[Array] = []
		for tie: String in string["posts"]:
			points.append(fixtures.ties[tie])
		var look: Dictionary = string.duplicate()
		look["at"] = points[0].slice(0,2)
		look["points"] = points
		_prop(look)
		await breathe()
	life.finish(map,terrain_cells)
	ground.finish_surfaces(wet)
	await breathe()
	_critters(map,layout)
	_plant_groves()
	# Split only batches exceeding Mobile's eight local omni lights. Making every
	# street tile batch smaller needlessly multiplies draw calls away from doorways.
	var light_bounds: Array[AABB] = []
	for lamp: Node in find_children("*","OmniLight3D",true,false):
		var light := lamp as OmniLight3D
		light_bounds.append(light.global_transform*light.get_aabb())
	# Faces of two colours in one plane step apart (Shapes.settle_coplanar), on worker threads
	# while the loading screen goes on.
	if shapes.settle_coplanar_in_background():
		# A room's are done within this frame's share; a big map's take a few frames.
		while slice_usec > 0 and not shapes.settling_done():
			if Time.get_ticks_usec() < _slice_ends:
				OS.delay_usec(200)
			else:
				await breathe(true)
		shapes.finish_settling()
	shapes.pool_plain_colours()
	for key: Variant in shapes.batches:
		shapes.flush_one(key,light_bounds)
		await breathe()
	shapes.batches.clear()
	if foliage != null:
		foliage.finish()
		if finish != null and foliage.material != null:
			finish.apply(foliage.material)
		await breathe()
	if leaf_fall != null:
		leaf_fall.finish(200 if GraphicsQuality.level == GraphicsQuality.Value.LOW else 600)
	if outside != null:
		# Over a cave lip, a cloud sea or an elemental sky, retain the
		# authored backdrop instead of adding a second warm veil.
		if finish != null and _finish_config["style"] != "clear" and not _finish_config.get("keep_sky", false):
			outside.soften()
		outside.lower(lowest)
	set_view_side(false)
	sync_passages(map)

func set_view_side(left: bool) -> void:
	if side_walls.size()==2:
		side_walls[0].visible = not left
		side_walls[1].visible = left
	for entry: Dictionary in mounted_props:
		var cut: bool = _box_cut(entry["box"],left) if entry.has("box") else _mounted_cut(entry["at"],left)
		(entry["node"] as Node3D).visible = not cut
		if entry.has("low"):
			(entry["low"] as Node3D).visible = cut

func _mounted_cut(at: Vector2, left: bool) -> bool:
	for rect: Rect2 in left_low_walls if left else low_walls:
		if rect.grow(12).has_point(at):
			return true
	return false

func _box_cut(box: Rect2, left: bool) -> bool:
	for rect: Rect2 in left_low_walls if left else low_walls:
		if rect.grow(4).intersects(box):
			return true
	return false

## The hidden passage's original state decides whether its floor is closed.
func sync_passages(map: WorldMapController) -> void:
	for entry: Dictionary in passage_props:
		var open: bool = map.is_portal_open(entry["portal"])
		(entry["node"] as Node3D).visible = open
		(entry["cover"] as Node3D).visible = not open

## A layout furnishing as prop data: its look, standing on its blocked box. The visual size
## defaults to the box (in the prop's own axes, so turned a quarter it swaps).
static func furnishing(node: Node2D) -> Dictionary:
	var data: Dictionary = (node.get_meta("look") as Dictionary).duplicate()
	data["at"] = [node.global_position.x,node.global_position.y]
	if node.has_meta("staged_off"):
		data["staged_off"] = node.get_meta("staged_off")
	if not data.has("size"):
		var box: Vector2 = node.get_meta("footprint")
		var turned: bool = posmod(roundi(float(data.get("rotation",0))),180)==90
		data["size"] = [box.y,box.x] if turned else [box.x,box.y]
	return data

func _node(at: Vector3 = Vector3.ZERO, parent: Node3D = null) -> Node3D:
	if parent == null:
		parent = self
	var node := Node3D.new()
	node.position = at
	parent.add_child(node)
	return node

func _pick(colors: Array) -> String:
	return String(colors[rng.randi_range(0,colors.size()-1)])

## How many ground cells between two looks at the clock: a cell takes microseconds.
const BREATHE_CELLS: int = 64
const BLOCKING: Array[String] = ["cliff","chasm","forest","boundary","wall","wall_wood","shutter","shop_front","blocked","water","deep_water"]
## The ground kinds drawn as walls, and how high one cut low for the view stands (units).
const WALLS: Array[String] = ["wall", "wall_wood", "shutter", "shop_front"]
const LOW_WALL: float = 0.36

func _terrain(map: WorldMapController, reshape: Array = [], exit_trails: Dictionary = {}, outside_kind: String = "land") -> void:
	var cells: Dictionary[Vector2i, String] = {}
	for node: Node in map.find_children("*", "TileMapLayer", true, false):
		var layer := node as TileMapLayer
		for cell: Vector2i in layer.get_used_cells():
			var tile: TileData = layer.get_cell_tile_data(cell)
			if tile != null:
				var at: Vector2 = layer.to_global(layer.map_to_local(cell))
				cells[Vector2i(at)] = String(tile.get_custom_data("terrain"))
	for node: Node in areas:
		if node is WorldPhysicalZoneArea2D and surfaces.has(String((node as WorldPhysicalZoneArea2D).zone_id)):
			var zone := node as WorldPhysicalZoneArea2D
			for cell: Vector2i in cells_within(zone.global_rect()):
				if cells.has(cell) and cells[cell] in ["floor_wood","floor_shop","floor_yard","blocked","rock"]:
					cells[cell] = String(surfaces[String(zone.zone_id)])
	# Visual only: what a stretch of ground shows (the road running on past an exit).
	for entry: Dictionary in reshape:
		var r: Array = entry["rect"]
		for cell: Vector2i in cells_within(Rect2(r[0],r[1],r[2]-r[0],r[3]-r[1])):
			if cells.has(cell) and (not entry.has("from") or cells[cell] in entry["from"]):
				cells[cell] = String(entry["to"])
	# Visual only: a road runs on past an exit to another map (layout `exit_trails`: portal id
	# -> length in cells, four cells of "path" wide; or {"cells", "kind", "width"}: a paved
	# road its own width), the way its command points.
	for node: Node in areas:
		var passage := node as WorldPassageArea2D
		if passage == null or not exit_trails.has(String(passage.portal_id)):
			continue
		var portal: PortalDefinition = GameContent.catalog().portal(passage.portal_id)
		var toward: Vector2 = compass(portal.legacy_command) if portal != null else Vector2.ZERO
		if toward == Vector2.ZERO:
			continue
		var across := Vector2(-toward.y,toward.x)
		var trail: Variant = exit_trails[String(passage.portal_id)]
		var length: int = int(trail.get("cells",8)) if trail is Dictionary else int(trail)
		var road: String = String(trail.get("kind","path")) if trail is Dictionary else "path"
		var wide: int = int(trail.get("width",4)) if trail is Dictionary else 4
		# One cell further each step on the long axis (a diagonal steps without gaps), `wide`
		# cells about the passage's middle, starting past its mouth.
		var stride: float = 16.0/maxf(absf(toward.x),absf(toward.y))
		for step: int in range(1,length+1):
			for lane: int in wide:
				var at: Vector2 = passage.global_position+toward*step*stride+across*(lane-(wide-1)/2.0)*16
				cells[Vector2i(floori(at.x/16)*16+8,floori(at.y/16)*16+8)] = road
	await breathe()
	if cliffs != null:
		cliffs.prepare(cells,BLOCKING)
		await breathe()
	if not indoor:
		var required: Array[Rect2] = footprints.duplicate()
		for node: Node in areas:
			if node is WorldPhysicalZoneArea2D:
				required.append((node as WorldPhysicalZoneArea2D).global_rect())
		landmass = VoxelLandmass.new()
		landmass.build(cells,required,edge_config)
		await breathe()
		cells = landmass.terrain(cells)
		_open_sea(cells)
		await breathe()
		_ground_under_blocks(cells)
		await breathe()
		_fray_seams(cells)
		await breathe()
	if cliffs != null:
		cliffs.shape(cells)
		await breathe()
		cliffs.remember(cells)
	for cell: Vector2i in _excavated:
		cells.erase(cell)
	water = VoxelWater.new(water_config, float(_finish_config.get("water_shine", 1.0)))
	waterside.water = water
	woods.water = water
	garden.canal_water = water
	var beds: Dictionary = {}
	if cliffs != null and cliffs.sink.has("bed"):
		# A stream along the bottom of a gorge, a little above its floor.
		for cell: Vector2i in cliffs.holes():
			beds[cell] = {"kind":String(cliffs.sink["bed"]),"level":cliffs.heights[cell]+float(cliffs.sink.get("bed_level",0.25))}
	var painted: Dictionary[Vector2i, bool] = {}
	if _paddies != null:
		# Collect flooded plots before the landmass seals the beds. Keep the
		# original ground kinds for route finding, foliage and the atlas.
		var level := float(water_config["kinds"]["paddy"]["level"])
		var scanned := 0
		for cell: Vector2i in cells:
			scanned += 1
			if scanned%BREATHE_CELLS == 0:
				await breathe()
			var field := _ground_style(Vector2(cell),cells[cell])
			if field.get("style","") != "paddy":
				continue
			if ground.covered(cell) or cliffs != null and cliffs.heights.has(cell) or _floor_opening(Vector2(cell)):
				continue
			if _paddies.plant(ground,cell,field,level):
				beds[cell] = {"kind":"paddy","level":level}
			painted[cell] = true
	water.collect(cells,beds)
	# A map in the air (the great pine's boughs) has no ground slab under it.
	if landmass != null and not edge_config.get("none",false):
		var holes: Dictionary[Vector2i, bool] = {}
		if cliffs != null:
			holes = cliffs.holes()
			cliffs.base_depth = landmass.depth
		# No water is covered by the slab: its bed lies below the slab's top, seen through it.
		for cell: Vector2i in water.levels:
			holes[cell] = true
		water.base_depth = landmass.depth
		holes.merge(_excavated)
		landmass.make_base(self,holes)
		await breathe()
	# DECISIONS「地图外面」: what lies past the map's edge. A map with no landmass (a room) stands
	# on its own cells.
	outside = VoxelOutside.new()
	add_child(outside)
	outside.setup(landmass.patches if landmass != null else VoxelOutside.patches_of(cells),landmass.depth if landmass != null else 1.0,VoxelOutside.land_under(map.map_id()) if outside_kind == "land" else Vector2.INF,landmass == null or not edge_config.get("none",false))
	if cliffs != null:
		lowest = minf(lowest,cliffs.lowest())
	await breathe()
	var sites: Dictionary = {}
	# Merged paving and boards must also see the hole, not bridge over a skipped cell.
	for cell: Vector2i in cells.keys():
		if _floor_opening(Vector2(cell)):
			cells.erase(cell)
	var step: int = 0
	terrain_cells = cells
	if finish != null:
		var surface := shapes.ground_material as ShaderMaterial
		finish.apply(surface, true)
		if not finish.dust_sources.is_empty():
			surface.set_shader_parameter("settled_dust", finish.dust_colour)
		if indoor or not finish.bounds.is_empty() or finish.district_map != null or not finish.dust_sources.is_empty():
			var contacts := VoxelInteriorFinish.new(finish, map.get_node_or_null("Furnishings"), cells, WALLS, UNIT)
			contacts.bind_contact(surface)
			ground.loess.contacts = contacts
			if indoor:
				shapes.interior_finish = contacts
	if indoor and not ground_styles.has("blocked"):
		for floor_kind: String in ["floor_wood","floor_shop"]:
			if ground_styles.get(floor_kind,{}).get("style","")=="slabs":
				# Extend each room's stone under its own furniture. Keep the blocked
				# cells for life and movement, even when the paving is continuous.
				cells = cells.duplicate()
				_ground_under_blocks(cells)
				break
	for cell: Vector2i in cells:
		step += 1
		if step%BREATHE_CELLS == 0:
			await breathe()
		if painted.has(cell):
			continue
		var pos: Vector2 = Vector2(cell)
		if _floor_opening(pos):
			continue
		var p: Vector3 = point(pos)
		var kind: String = cells[cell]
		if ground.covered(cell) or cliffs != null and cliffs.heights.has(cell) or water.levels.has(cell):
			continue
		var style: Dictionary = _ground_style(pos,kind)
		if style.get("style","")=="void":
			continue
		var wood: bool = kind in ["floor_wood", "floor_shop", "blocked"] and indoor
		if wood and kind == "blocked" and style.is_empty():
			var floor_style := _ground_style(pos,"floor_wood")
			if floor_style.get("style","") == "planks":
				style = floor_style
		if wood and style.get("style","") == "planks":
			ground.plank(cell,style.get("colors",[]))
			continue
		var road: bool = kind in ["town_ground", "street", "floor_yard", "rock"]
		var wall: bool = kind in WALLS
		var growth: float = meadow.get_noise_2d(pos.x, pos.y)
		var palette: Array = ["68814e", "718a50", "799456"] if growth>0 else ["56754b", "60804b", "688550"]
		if not flora_regions.is_empty() and kind in ["grass","forest_floor","forest","boundary"]:
			# A flora zone's own ground (`ground`: dark to light), as a town gives way to bare hills.
			palette = _flora_at(pos).get("ground",palette)
		if wood:
			palette = self.palette.get("wood",["9f7953", "a37e57", "a7815b", "99754f"])
		elif road:
			palette = ["acac98", "a0a695", "9ba492", "b6b49b"]
		elif kind in ["path", "riverbank"]:
			palette = ["b4a077", "beab7e", "b6a37b"]
		elif wall:
			palette = ["7b806d", "848773"]
		if style.has("colors"):
			palette = style["colors"]
		var size := Vector3(0.5,0.12,0.5)
		# Only a plank can reserve neighbouring cells ahead of the stone courses.
		if wood and style.get("style","")!="slabs":
			var boards: int = 1
			for next: int in range(1,rng.randi_range(2,5)):
				var neighbor := cell+Vector2i(16*next,0)
				if painted.has(neighbor) or _floor_opening(Vector2(neighbor)) or not cells.get(neighbor,"") in ["floor_wood","floor_shop","blocked"]:
					break
				if _ground_style(Vector2(neighbor),cells[neighbor]).get("style","")=="slabs":
					break
				painted[neighbor] = true
				boards += 1
			size.x = boards*0.5-0.015
			p.x += (boards-1)*0.25
			size.z = 0.47
		if style.get("style","")=="scree":
			ground.scree(cell,p,palette,growth,style,cells)
		elif style.get("style","")=="litter":
			ground.litter(cell,p,palette,growth,style)
		elif style.get("style","")=="bark":
			ground.bark(cell,p,palette,cells,style)
		elif style.get("style","")=="slabs":
			ground.slabs(cell,cells,painted,style)
		elif style.get("style","")=="mosaic":
			ground.mosaic(cell,style)
		elif style.get("style","")=="paddy":
			ground.paddy(cell,p,style)
		elif style.get("style","")=="ice":
			ground.ice(cell,p,palette,growth,style)
		elif style.get("style","")=="paving" or road and not style.has("colors"):
			ground.paving(cell,cells,painted,style)
		else:
			# Ground colour changes in broad patches, not independently on every tile.
			var tint: String = _pick(palette) if indoor or wall else String(palette[clampi(roundi((growth+0.5)*2),0,palette.size()-1)])
			shapes.box(self,p-Vector3(0,0.06,0),size,tint)
			if wood and self.palette.has("plank_wear"):
				life.plank_grain(p,size.x,tint,float(self.palette["plank_wear"]))
		if wall:
			var right_low: bool = cuts and low_wall(pos)
			var left_low: bool = cuts and low_wall(pos,true)
			var horizontal: bool = cells.get(cell+Vector2i(16,0),"") in ["wall","wall_wood"] or cells.get(cell-Vector2i(16,0),"") in ["wall","wall_wood"]
			if right_low==left_low:
				_wall_cell(_low_walls if right_low else _walls,p,LOW_WALL if right_low else wall_height,horizontal)
			else:
				_wall_cell(side_walls[0] if right_low else _side_high_walls[0],p,LOW_WALL if right_low else wall_height,horizontal)
				_wall_cell(side_walls[1] if left_low else _side_high_walls[1],p,LOW_WALL if left_low else wall_height,horizontal)
		elif kind in flora.get("tree_kinds",["forest", "boundary"]) and not indoor and not _treeless(pos) and landmass.supports(pos,64):
			# A cell a tree may stand on, grouped with its neighbours by `tree_spacing` (the
			# area's or zone's own, else the map's); `_plant_trees` picks one per group.
			var spacing: float = float(_flora_at(pos).get("tree_spacing",120))
			var cluster := Vector3i(floori(pos.x/spacing),floori(pos.y/spacing),roundi(spacing))
			if not sites.has(cluster):
				sites[cluster] = []
			(sites[cluster] as Array).append(cell)
		if foliage != null and not wall and (not indoor or kind in ["grass","forest","forest_floor"]):
			_dress_ground(cell, p, kind, growth, cells)
	ground.finish_glacier()
	_plant_trees(sites)
	await breathe()
	# Indoor floors keep their cutaway plinth. Outdoors has only the finite,
	# contoured landmass above, with no rectangle spanning its gaps or surroundings.
	if indoor:
		_plinth(cells)
	if cliffs != null:
		await cliffs.build(self,breathe)
		occluders.append({"node":cliffs.root})
		await breathe()
		_dress_cliffs()
		await breathe()
	await water.build(self,cells,cliffs,shapes,rng,breathe,ambience)
	if water_config.has("floes") and not water.levels.is_empty():
		Prisms.new(shapes,water.root,water_config["floes"]).floes(water.levels)
	await breathe()
	if foliage != null:
		for edge_cell: Vector2i in cells:
			step += 1
			if step%BREATHE_CELLS == 0:
				await breathe()
			if not ground.covered(edge_cell):
				ground.edge(edge_cell,cells)
				# Trodden dirt on paths and banks, unless the ground is kept clean (`clean`: a floor).
				if cells[edge_cell] in ["path","riverbank"] and not ground_styles.get(cells[edge_cell],{}).get("clean",false):
					ground.dirt(edge_cell)
		ground.puddles(float(_finish_config.get("puddle_shine", 1.0)))
	if wet != null:
		wet.lay(cells, ground.style_at, open_air, rain_shelters)

## A blocked box takes the nearest open ground along the four axes. Indoors
## only continue stone floors. An explicit stone course takes precedence.
func _ground_under_blocks(cells: Dictionary[Vector2i, String]) -> void:
	var under: Dictionary[Vector2i, String] = {}
	for cell: Vector2i in cells:
		if cells[cell] != "blocked" or _ground_style(Vector2(cell),"blocked").get("style","")=="slabs":
			continue
		if not indoor:
			under[cell] = "town_ground"
		for reach: int in range(1,8):
			var found: String = ""
			for shift: Vector2i in [Vector2i(-16,0),Vector2i(16,0),Vector2i(0,-16),Vector2i(0,16)]:
				var kind: String = cells.get(cell+shift*reach,"")
				if indoor and kind=="boundary":
					continue
				if found.is_empty() and not kind.is_empty() and not kind in ["blocked","wall","wall_wood","shutter","shop_front"]:
					found = kind
			if not found.is_empty():
				if _paddies != null and _ground_style(Vector2(cell), found).get("style", "") == "paddy":
					found = "grass"
				if not indoor or _ground_style(Vector2(cell),found).get("style","")=="slabs":
					under[cell] = found
				break
	for cell: Vector2i in under:
		cells[cell] = under[cell]

## Layout `water.open_sea` ({"kind", "rects": [[x0, y0, x1, y1], ...]}, pixels on the 16 px
## grid): a sea that runs on past the map's edge (番坊's coast). Its rects' cells that the
## landmass left bare become open water, and a landmass patch that is all water carries no slab,
## so the view looks out over the sea to the sky instead of a cut-away edge. The picture only.
## A list of these entries gives separate shores their own water and reflections.
func _open_sea(cells: Dictionary[Vector2i, String]) -> void:
	if not water_config.has("open_sea"):
		return
	var sea: Variant = water_config["open_sea"]
	var shores: Array = sea if sea is Array else [sea]
	for shore: Dictionary in shores:
		_extend_shore(cells, shore)
	# A sea in a pit (the 海崖道's drop: cliffs `sink` with the sea at its foot) is open sea too.
	var open: Array[String] = VoxelWater.KINDS.duplicate()
	if cliffs != null:
		for sunk: Variant in cliffs.sink.get("kinds",[]):
			open.append(String(sunk))
	landmass.drop_water(cells,open)

func _extend_shore(cells: Dictionary[Vector2i, String], sea: Dictionary) -> void:
	var kind: String = String(sea.get("kind","deep_water"))
	for r: Array in sea.get("rects",[]):
		# Snapped onto the 16 px grid, so every cell it makes is a real cell's centre.
		for y: int in range(floori(float(r[1])/16.0)*16,int(r[3]),16):
			for x: int in range(floori(float(r[0])/16.0)*16,int(r[2]),16):
				var at := Vector2i(x+8,y+8)
				if String(cells.get(at,"boundary")) == "boundary":
					cells[at] = kind

## Ground kinds a way is surfaced with: where two meet, their seam wanders (`_fray_seams`).
const SURFACES: Array[String] = ["town_ground","street","floor_yard","rock","path","riverbank","gravel"]

## Two road surfaces (青石 and 黄土, flags and scree) never meet along a ruled line: within two
## cells of the seam a cell takes the other side's surface in clumps along a noise field, the
## seam pushed into one side where the field is high and into the other where it is low, so the
## two interlock. A strip one cell wide (a rut) keeps its line. The picture only: the 2D map
## keeps its tiles and collision.
func _fray_seams(cells: Dictionary[Vector2i, String]) -> void:
	var near: Dictionary[Vector2i, bool] = {}
	for cell: Vector2i in cells:
		if cells[cell] in SURFACES:
			for shift: Vector2i in [Vector2i(16,0),Vector2i(0,16)]:
				var other: String = cells.get(cell+shift,"")
				if other != cells[cell] and other in SURFACES and VoxelGround.broad(cells,cell) and VoxelGround.broad(cells,cell+shift):
					for y: int in range(-2,3):
						for x: int in range(-2,3):
							near[cell+Vector2i(x,y)*16] = true
							near[cell+shift+Vector2i(x,y)*16] = true
	var frayed: Dictionary[Vector2i, String] = {}
	for cell: Vector2i in near:
		var kind: String = cells.get(cell,"")
		if not kind in SURFACES or not VoxelGround.broad(cells,cell):
			continue
		var best: String = ""
		var reach: int = 3
		for y: int in range(-2,3):
			for x: int in range(-2,3):
				var other: String = cells.get(cell+Vector2i(x,y)*16,"")
				var d: int = maxi(absi(x),absi(y))
				if other != kind and other in SURFACES and d < reach and VoxelGround.broad(cells,cell+Vector2i(x,y)*16):
					best = other
					reach = d
		if best.is_empty():
			continue
		var field: float = seam_noise.get_noise_2d(cell.x,cell.y)*(1.0 if kind < best else -1.0)
		if field > (0.0 if reach == 1 else 0.32):
			frayed[cell] = best
	for cell: Vector2i in frayed:
		cells[cell] = frayed[cell]

## The grid's cells whose centres lie in `rect`, row by row.
static func cells_within(rect: Rect2) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for y: int in range(floori((rect.position.y-8.0)/16.0),ceili((rect.end.y-8.0)/16.0)):
		for x: int in range(floori((rect.position.x-8.0)/16.0),ceili((rect.end.x-8.0)/16.0)):
			var cell := Vector2i(x*16+8,y*16+8)
			if rect.has_point(Vector2(cell)):
				result.append(cell)
	return result

func _floor_opening(at: Vector2) -> bool:
	for rect: Rect2 in floor_openings:
		if rect.has_point(at):
			return true
	return false

func low_wall(at: Vector2, left: bool = false) -> bool:
	for rect: Rect2 in left_low_walls if left else low_walls:
		if rect.has_point(at):
			return true
	return false

func _wall_cell(into: Node3D, p: Vector3, height: float, horizontal: bool) -> void:
	if indoor and height>3.3 and palette.has("beam"):
		_cornice(into,p,height,horizontal,String(palette["beam"]))
	var at: Vector2 = Vector2(p.x,p.z)*UNIT
	for i: int in _wall_rects.size():
		if _wall_rects[i].has_point(at):
			_styled_wall_cell(into,p,height,wall_looks[i],horizontal)
			return
	shapes.box(into,p+Vector3(0,height/2,0),Vector3(0.5,height,0.5),String(palette.get("wall","c9b997" if indoor else "83917b")))
	shapes.box(into,p+Vector3(0,height+0.05,0),Vector3(0.53,0.12,0.53),"78513b" if indoor else "607a60")
	if indoor:
		_interior_wall(into,p,height,horizontal)

## A wall cell of rock (rough courses proud of each other) or rammed earth (bands); indoors also
## plaster of a room's own colour, upright boards or 青砖 courses (a room's life, VoxelLife).
func _styled_wall_cell(into: Node3D, p: Vector3, height: float, look: Dictionary, horizontal: bool = true) -> void:
	var colors: Array = look.get("colors",["7c6e58","8b7c63","6e6250","978869"])
	match String(look.get("style","rock")):
		"plaster":
			shapes.box(into,p+Vector3(0,height/2,0),Vector3(0.5,height,0.5),String(look["wall"]))
			shapes.box(into,p+Vector3(0,height+0.05,0),Vector3(0.53,0.12,0.53),"78513b")
			_interior_wall(into,p,height,horizontal)
			return
		"palace":
			if look.get("glazed",false):
				Fixtures.glazed_wall(shapes,into,p,height,look,terrain_cells)
				return
			# 宫墙 (native:imperial/gate_court: 高得望不到头的红墙，墙帽上一溜暗金的琉璃瓦，墙根返着一圈
			# 白碱，灰皮剥了几块，露出里面的砖): red plaster in close shades on a grey brick foot, white
			# bloom (`alkali`) crept up from the foot to its own height cell by cell, a patch of
			# plaster gone here and there (`brick` under it), a coping of glazed tiles (`coping`)
			# sloped both ways under a ridge. A wall cut low keeps only its foot.
			var tag: int = Shapes.place_seed(roundi(p.x*2),0,roundi(p.z*2),7)
			var foot := Color(String(look.get("foot","8a8478")))
			if height <= 1.0:
				shapes.box(into,p+Vector3(0,height/2,0),Vector3(0.5,height,0.5),foot.darkened(0.05*float(tag%3)).to_html(false))
				return
			shapes.box(into,p+Vector3(0,height/2,0),Vector3(0.5,height,0.5),String(colors[tag%colors.size()]))
			shapes.box(into,p+Vector3(0,0.17,0),Vector3(0.55,0.34,0.55),foot.darkened(0.05*float(tag%3)).to_html(false))
			var bloom: float = 0.12+0.5*float(tag/7%100)/100.0
			shapes.box(into,p+Vector3(0,0.34+bloom/2,0),Vector3(0.512,bloom,0.512),String(look.get("alkali","c4b0a0")))
			if tag/700%6 == 0:
				var gone: float = 0.3+0.4*float(tag/4200%100)/100.0
				shapes.box(into,p+Vector3(0,0.9+float(tag/97%100)/100.0*maxf(0.1,height-2.2),0),Vector3(0.515,gone,0.515) if tag%2 else Vector3(0.515,gone*0.6,0.515),String(look.get("brick","8e8478")))
			var tile := Color(String(look.get("coping","b0862c")).get_slice(":",0))
			var glaze: String = ":gloss" if String(look.get("coping","b0862c:gloss")).contains(":") else ""
			var shade: String = tile.darkened(0.06*float(tag/13%3)).to_html(false)+glaze
			shapes.box(into,p+Vector3(0,height+0.03,0),Vector3(0.5,0.06,0.72) if horizontal else Vector3(0.72,0.06,0.5),String(look.get("eave","5a6a58")))
			shapes.box(into,p+Vector3(0,height+0.12,0),Vector3(0.5,0.12,0.84) if horizontal else Vector3(0.84,0.12,0.5),shade)
			shapes.box(into,p+Vector3(0,height+0.24,0),Vector3(0.5,0.12,0.52) if horizontal else Vector3(0.52,0.12,0.5),tile.darkened(0.04*float(tag/29%3)).to_html(false)+glaze)
			shapes.box(into,p+Vector3(0,height+0.36,0),Vector3(0.5,0.12,0.2) if horizontal else Vector3(0.2,0.12,0.5),tile.darkened(0.12).to_html(false)+glaze)
			return
		"boards":
			# Upright planks, two to a cell, of slightly different lengths and shades, a dark seam
			# between; the skirting and top rail as on plaster.
			shapes.box(into,p+Vector3(0,height/2,0),Vector3(0.48,height,0.48),"4a3a2c")
			for plank: int in 2:
				var offset: float = -0.125+plank*0.25
				var at := p+(Vector3(offset,0,0) if horizontal else Vector3(0,0,offset))
				shapes.box(into,at+Vector3(0,height/2,0),Vector3(0.235 if horizontal else 0.5,height,0.5 if horizontal else 0.235),_pick(colors))
			shapes.box(into,p+Vector3(0,0.16,0),Vector3(0.54,0.30,0.54),"654b38")
			shapes.box(into,p+Vector3(0,height+0.05,0),Vector3(0.53,0.12,0.53),"78513b")
			if height>1.0:
				shapes.box(into,p+Vector3(0,2.9,0),Vector3(0.55,0.09,0.55),"72503a")
			return
		"brick":
			# 青砖 in running bond, the courses offset by half a brick, mortar showing between.
			shapes.box(into,p+Vector3(0,height/2,0),Vector3(0.48,height,0.48),String(look.get("mortar","9a9888")))
			var course: int = 0
			var y: float = 0.0
			while y < height-0.01:
				var h: float = minf(0.17,height-y)
				var shift: float = 0.125 if course%2 else 0.0
				for brick: int in 2:
					var offset: float = -0.125+brick*0.25+shift
					if offset>0.25:
						offset -= 0.5
					var at := p+(Vector3(offset,0,0) if horizontal else Vector3(0,0,offset))
					shapes.box(into,at+Vector3(0,y+h/2,0),Vector3(0.235 if horizontal else 0.5,h-0.02,0.5 if horizontal else 0.235),_pick(colors))
				y += 0.17
				course += 1
			if look.has("cornice") and height>1.0:
				_brick_cornice(into,p,height,horizontal,look["cornice"])
				return
			if look.has("capstones"):
				var caps: Array = look["capstones"]
				var chips := Shapes.spot_rng(p, 793)
				var top := p + Vector3.UP * (height + chips.randf_range(0.035, 0.058))
				shapes.box(into,top,Vector3(0.491,0.139,0.491),String(caps[chips.randi_range(0,caps.size()-1)]))
				for i: int in chips.randi_range(0, 4):
					var at := top + Vector3(chips.randf_range(-0.16,0.16),0.071,chips.randf_range(-0.18,0.18))
					shapes.box(into,at,Vector3(0.102,0.012,0.064),String(caps[chips.randi_range(0,caps.size()-1)]))
				return
			shapes.box(into,p+Vector3(0,height+0.05,0),Vector3(0.53,0.12,0.53),"5c5a52")
			return
	if look.has("canopy"):
		Canvas.curtain(shapes, into, p, height, look, horizontal)
		return
	if look.get("style","rock")=="cloth":
		# 粗略的布料所搭成的营帐 (camp3.c): a tent's wall — coarse cloth between poles, sagging a
		# little, a seam across it, a patch here and there, a rope along the top.
		var cloth: String = String(colors[absi(int(p.x*2+p.z*2))%colors.size()])
		var sag: float = 0.1*absf(sin(p.x*3.1+p.z*2.3))
		shapes.box(into,p+Vector3(0,height/2-sag/2,0),Vector3(0.5,height-sag,0.3) if horizontal else Vector3(0.3,height-sag,0.5),cloth)
		shapes.box(into,p+Vector3(0,height*0.55,0),Vector3(0.52,0.025,0.32) if horizontal else Vector3(0.32,0.025,0.52),String(look.get("seam","5a4a3a")))
		var tag: int = absi(int(p.x*7+p.z*13))
		if tag%4==1:
			shapes.box(into,p+Vector3(0,0.5+float(tag%5)*0.3,0),Vector3(0.3,0.26,0.33) if horizontal else Vector3(0.33,0.26,0.3),String(look.get("patch","7a6a4e")))
		if tag%3==0:
			shapes.box(into,p+(Vector3(0.22,height/2,0) if horizontal else Vector3(0,height/2,0.22)),Vector3(0.1,height+0.1,0.1),String(look.get("poles","6a5038")))
		shapes.box(into,p+Vector3(0,height+0.02,0),Vector3(0.54,0.06,0.34) if horizontal else Vector3(0.34,0.06,0.54),String(look.get("rope","a08e62")))
		return
	if look.get("style","rock")=="iron_bars":
		# 铁栅 (canyon3.c): iron bars close set, spiked, rusting, on a stone sill, two rails through them.
		shapes.box(into,p+Vector3(0,0.1,0),Vector3(0.5,0.2,0.5),String(look.get("sill","7d7262")))
		if look.get("braced",false):
			var line := Vector3.RIGHT if horizontal else Vector3.BACK
			var face := Vector3.BACK if horizontal else Vector3.RIGHT
			var high := height > 1.0
			Canvas.verge(shapes, into, p, line, face)
			var rail: String = look["rail"]
			shapes.box(into,p+Vector3.UP*0.29,line*0.5+face*0.46+Vector3.UP*0.18,rail)
			if posmod(floori(line.dot(p)*2.0),6)==0:
				var y := height+0.39
				shapes.box(into,p+Vector3.UP*y*0.5,Vector3(0.28,y,0.28),"47291f")
				for at: float in [0.38,y-0.18]:
					shapes.box(into,p+Vector3.UP*at,Vector3(0.33,0.12,0.33),"ae7946")
			if not high:
				return
		for bar: int in 2:
			var offset: float = -0.125+bar*0.25
			var at := p+(Vector3(offset,0,0) if horizontal else Vector3(0,0,offset))
			var tall: float = height*(0.94+0.05*float(absi(int(p.x*5+p.z*3+bar))%3))
			var tone: String = String(colors[absi(int(p.x*3+p.z*7+bar))%colors.size()])
			shapes.box(into,at+Vector3(0,0.2+tall/2,0),Vector3(0.1,tall,0.1),tone)
			shapes.box(into,at+Vector3(0,0.3+tall,0),Vector3(0.06,0.2,0.06),String(look.get("tips","2e2c2a")))
		for rail: float in [0.9,height-0.5]:
			shapes.box(into,p+Vector3(0,rail,0),Vector3(0.52,0.08,0.14) if horizontal else Vector3(0.14,0.08,0.52),String(look.get("rail","46423e")))
		return
	if look.get("smooth",false):
		# 光滑的山壁 (canyon4.c: 在西边的山壁似乎过于平滑, 不太自然): rock dressed flat, its courses true.
		var level: float = 0.0
		var row: int = 0
		while level < height-0.01:
			var h: float = minf(0.6,height-level)
			shapes.box(into,p+Vector3(0,level+h/2,0),Vector3(0.5,h-0.01,0.5),String(colors[(row+absi(int(p.x*2)))%colors.size()]))
			level += h
			row += 1
		return
	if look.get("style","rock")=="posts":
		# 竹竿作架 (melonguard.c): no wall at all, a bamboo pole every few cells and a low rail lashed
		# between them, so the shed's outline stands and the fields show through.
		if posmod(roundi((p.x if horizontal else p.z)*2.0),int(look.get("every",4))) == 0:
			shapes.box(into,p+Vector3(0,height/2,0),Vector3(0.14,height,0.14),String(colors[absi(int(p.x*2+p.z*2))%colors.size()]))
			for joint: float in [0.8,1.6,2.4]:
				if joint < height:
					shapes.box(into,p+Vector3(0,joint,0),Vector3(0.17,0.04,0.17),String(look.get("joint","7a7a3e")))
		shapes.box(into,p+Vector3(0,0.75,0),Vector3(0.52,0.05,0.06) if horizontal else Vector3(0.06,0.05,0.52),String(look.get("rail","a09a58")))
		return
	if look.get("style","rock")=="palisade":
		# 老松寨's wall: logs stood side by side, sharpened, lashed at two heights.
		for log_index: int in 2:
			var offset := Vector3(-0.125+log_index*0.25,0,0) if horizontal else Vector3(0,0,-0.125+log_index*0.25)
			var tall: float = height*rng.randf_range(0.85,1.05)
			shapes.box(into,p+offset+Vector3(0,tall/2,0),Vector3(0.24,tall,0.24),_pick(colors))
			shapes.box(into,p+offset+Vector3(0,tall+0.09,0),Vector3(0.14,0.18,0.14),String(look.get("tips","8a7254")))
		for band: float in [0.9,height-0.7]:
			shapes.box(into,p+Vector3(0,band,0),Vector3(0.52 if horizontal else 0.27,0.07,0.27 if horizontal else 0.52),String(look.get("rope","8e7c55")))
		return
	if look.get("style","rock")=="earth":
		for band: int in ceili(height/0.35):
			var h: float = minf(0.35,height-band*0.35)
			shapes.box(into,p+Vector3(0,band*0.35+h/2,0),Vector3(0.5,h,0.5),String(colors[(band+absi(int(p.x*2+p.z*2)))%colors.size()]))
		return
	var y: float = 0.0
	var course: int = 0
	while y < height-0.01:
		var h: float = minf(rng.randf_range(0.3,0.55),height-y)
		var wobble := Vector3(rng.randf_range(-0.05,0.05),0,rng.randf_range(-0.05,0.05))
		shapes.shard(into,p+wobble+Vector3(0,y+h/2,0),Vector3(rng.randf_range(0.5,0.62),h,rng.randf_range(0.5,0.62)),_pick(colors),rng.randi(),rng.randf_range(-0.2,0.2))
		y += h
		course += 1
	if height>1.0 and rng.randf()<0.25:
		shapes.box(into,p+Vector3(0,rng.randf_range(0.8,height-0.4),0),Vector3(0.56,0.06,0.56),String(look.get("seam","5c5144")))

## The plinth under an interior follows its drawn cells, so an L- or T-shaped floor
## leaves its empty corners open. Rows with the same runs merge into one slab.
func _plinth(cells: Dictionary[Vector2i, String]) -> void:
	var rows: Dictionary[int, Array] = {}
	var masonry: Array = palette.get("footing", [])
	var footprint: Dictionary[Vector2i, bool] = {}
	for cell: Vector2i in cells:
		# A pool indoors (晚月庄's 小花池) sinks below the floor: no plinth over it.
		if _floor_opening(Vector2(cell)) or water.levels.has(cell):
			continue
		if not masonry.is_empty():
			footprint[cell] = true
		if not rows.has(cell.y):
			rows[cell.y] = []
		rows[cell.y].append(cell.x)
	var slabs: Array[Rect2] = []
	var open: Dictionary[Vector2i, int] = {}
	var ys: Array = rows.keys()
	ys.sort()
	for y: int in ys:
		var xs: Array = rows[y]
		xs.sort()
		var runs: Array[Vector2i] = []
		for x: int in xs:
			if not runs.is_empty() and x-runs[-1].y==16:
				runs[-1].y = x
			else:
				runs.append(Vector2i(x,x))
		var still: Dictionary[Vector2i, int] = {}
		for run: Vector2i in runs:
			var index: int = open.get(run,-1)
			if index>=0 and is_equal_approx(slabs[index].end.y,float(y-8)):
				slabs[index].size.y += 16
			else:
				index = slabs.size()
				slabs.append(Rect2(Vector2(run.x-8,y-8),Vector2(run.y-run.x+16,16)))
			still[run] = index
		open = still
	for slab: Rect2 in slabs:
		shapes.box(self,point(slab.get_center())-Vector3(0,0.18,0),Vector3(slab.size.x/UNIT,0.14,slab.size.y/UNIT),"776b51")

	# The heavy first course follows the perimeter of the painted floor,
	# including a nook or a recessed entry. Keep the original clearance
	# around stairwells and pools, with no ledge running across a hole.
	if not masonry.is_empty():
		_courses(footprint,masonry)


func _courses(footprint: Dictionary[Vector2i, bool], stone: Array) -> void:
	for pos: Vector2i in footprint:
		for side: Vector2i in [Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP]:
			if footprint.has(pos+side*16):
				continue
			var stride := Vector2i(-side.y,side.x)
			var previous := pos-stride*16
			if footprint.has(previous) and not footprint.has(previous+side*16):
				continue
			var count := 1
			var next := pos+stride*16
			while footprint.has(next) and not footprint.has(next+side*16):
				count += 1
				next += stride*16
			_footing(pos,side,stride,count,stone)


func _footing(pos: Vector2i, side: Vector2i, stride: Vector2i, count: int, stone: Array) -> void:
	var front := Vector3(side.x,0,side.y)
	var along := Vector3(stride.x,0,stride.y)
	var start := point(Vector2(pos))-along*0.25+front*0.25
	var vary := Shapes.spot_rng(start, 201)
	# Dark mortar behind two staggered rows and a more even coping.
	var mid := start+along*(count*0.25)
	shapes.box(self,mid-front*0.075-Vector3.UP*0.55,along.abs()*(count*0.5)+front.abs()*0.08+Vector3.UP*0.64,stone[0])
	for row: int in 2:
		var offset := 0
		while offset < count:
			var units := mini(vary.randi_range(2,4) if offset>0 else 1+row,count-offset)
			var size := units*0.5
			var center := start+along*(offset*0.5+size*0.5)-Vector3.UP*(0.388+row*0.314)
			var depth := vary.randf_range(0.078,0.119)
			shapes.box(self,center-front*0.023,along.abs()*(size-0.014)+front.abs()*depth+Vector3.UP*0.299,stone[vary.randi_range(0,stone.size()-1)])
			offset += units
	shapes.box(self,mid-Vector3.UP*0.153,along.abs()*(count*0.5-0.008)+front.abs()*0.145+Vector3.UP*0.15,stone[-1])


## A narrow tiled cap on the high sections alone. The brackets, end tiles
## and uprights are part of the wall, so they disappear with the near side.
func _brick_cornice(wall: Node3D, p: Vector3, height: float, horizontal: bool, colors: Array) -> void:
	var beam := String(colors[0])
	var tile := String(colors[1])
	var stud := String(colors[2])
	var axis := Vector3.RIGHT if horizontal else Vector3.BACK
	var along := roundi(p.dot(axis)*2)
	var cap := p+Vector3.UP*height
	var size := Vector3(0.5,0.15,0.72) if horizontal else Vector3(0.72,0.15,0.5)
	shapes.box(wall,cap-Vector3.UP*0.16,size,beam)
	shapes.box(wall,cap,size+Vector3.UP*0.016,tile)
	shapes.box(wall,cap+Vector3.UP*0.13,Vector3(0.5,0.13,0.22) if horizontal else Vector3(0.22,0.13,0.5),tile)
	for side: float in [-1,1]:
		var out := Vector3.BACK*side if horizontal else Vector3.RIGHT*side
		var edge := cap+out*0.4
		shapes.tilted_box(wall,edge,size,Color(tile).lightened(0.036*posmod(along,3)).to_html(false),axis*(0.29*side if horizontal else -0.29*side))
		shapes.box(wall,edge+out*0.33-Vector3.UP*0.095,Vector3(0.12,0.17,0.12),tile)
		if posmod(along,8)==0:
			shapes.box(wall,edge-Vector3.UP*0.25,Vector3(0.34,0.13,0.34),stud)
			shapes.box(wall,edge-Vector3.UP*0.38,Vector3(0.28,0.16,0.28),beam)
	if posmod(along,8)==0:
		shapes.box(wall,p+Vector3.UP*(height*0.5),Vector3(0.59,height,0.59),beam)
		for y: float in [0.26,0.4,height-0.57]:
			shapes.box(wall,p+Vector3.UP*y,Vector3(0.63,0.055,0.63),stud)

## The beam and its projecting timber brackets belong to the high wall,
## so that switching sides takes them away with the wall below.
func _cornice(walls: Node3D, p: Vector3, h: float, horizontal: bool, wood: String) -> void:
	var beam := p+Vector3.UP*(h-0.06)
	shapes.box(walls,beam,Vector3(0.50,0.23,0.64) if horizontal else Vector3(0.64,0.23,0.50),wood)
	shapes.box(walls,beam-Vector3.UP*0.13,Vector3(0.50,0.033,0.58) if horizontal else Vector3(0.58,0.033,0.50),"b57944")
	var along := p.x if horizontal else p.z
	if posmod(roundi((along-0.25)*32),128)!=0:
		return
	shapes.box(walls,beam-Vector3.UP*0.33,Vector3(0.32,0.52,0.68) if horizontal else Vector3(0.68,0.52,0.32),wood)
	shapes.box(walls,beam-Vector3.UP*0.22,Vector3(0.98,0.105,0.78) if horizontal else Vector3(0.78,0.105,0.98),"834129")
	shapes.box(walls,beam-Vector3.UP*0.48,Vector3(0.59,0.094,0.72) if horizontal else Vector3(0.72,0.094,0.59),"b67539")


func _interior_wall(walls: Node3D, p: Vector3, height: float, horizontal: bool) -> void:
	# These reliefs stay within the existing wall thickness and add no obstacle.
	shapes.box(walls,p+Vector3(0,0.16,0),Vector3(0.54,0.30,0.54),"654b38")
	if height<1.0:
		return
	shapes.box(walls,p+Vector3(0,0.67,0),Vector3(0.52,0.69,0.52),"93704e")
	for level: float in [1.02,2.9]:
		shapes.box(walls,p+Vector3(0,level,0),Vector3(0.55,0.09,0.55),"72503a")
	var along: float = p.x if horizontal else p.z
	if posmod(roundi((along-0.25)*32),128)==0:
		shapes.box(walls,p+Vector3(0,1.60,0),Vector3(0.58,3.20,0.58),"6e4d37")

func _dress_ground(cell: Vector2i, p: Vector3, kind: String, growth: float, cells: Dictionary[Vector2i,String]) -> void:
	var grassy: bool = kind in ["grass", "forest_floor", "forest", "boundary"]
	var roadside: bool = false
	for shift: Vector2i in [Vector2i(-16,0),Vector2i(16,0),Vector2i(0,-16),Vector2i(0,16)]:
		if (cells.get(cell+shift, "") in ["grass", "forest_floor", "forest", "boundary"]) != grassy:
			roadside = true
	if grassy and foliage.sward != null:
		foliage.sward.scatter(foliage,cell,p,roadside,kind=="boundary")
		return
	var local: Dictionary = _flora_at(Vector2(cell))
	var density: float = float(local.get("grass_density",0.72)) if grassy else (0.38 if roadside else 0.025)
	density = float(local.get("density",{}).get(kind,density))
	# Small flowers spread from the verge into the tread. Seed them separately
	# so a change in flower density never moves the rest of the planting.
	if kind == "path" and local.has("trail_flowers"):
		var flowers := Shapes.spot_rng(p, 344)
		var chance := float(local["trail_flowers"]) * (1.0 if roadside else 0.11)
		if flowers.randf() < chance:
			var bud := p + Vector3(flowers.randf_range(-0.2, 0.2), 0.025, flowers.randf_range(-0.2, 0.2))
			foliage.plant(bud, flowers.randi_range(1, 4), flowers.randf_range(0.52, 0.81), flowers.randf() * TAU)
	var tall: Dictionary = _meadow(Vector2(cell),kind)
	if not tall.is_empty():
		# Long grass (layout flora `meadows`): taller tufts, thick enough to read as a sward.
		var sizes: Array = tall.get("scale",[1.6,2.4])
		var height_scale := _verge(Vector2(cell), growth)
		for i: int in int(tall.get("tufts",2)):
			if rng.randf() < float(tall.get("density",0.9))*height_scale:
				foliage.plant(p+Vector3(rng.randf_range(-0.22,0.22),0.025,rng.randf_range(-0.22,0.22)),VoxelFoliage.PLUME if tall.get("plumes",false) else 0,rng.randf_range(float(sizes[0]),float(sizes[1]))*height_scale,rng.randf()*TAU)
		return
	if rng.randf() < density:
		var at: Vector3 = p+Vector3(rng.randf_range(-0.19,0.19),0.025,rng.randf_range(-0.19,0.19))
		var flower: bool = growth>float(local.get("flower_threshold",0.08)) and rng.randf()<0.28
		var kind_index: int = 1+rng.randi_range(0,3) if flower and grassy else 0
		if grassy and growth< -0.15 and rng.randf()<0.2:
			kind_index = 5
		foliage.plant(at, kind_index, rng.randf_range(0.65,1.25) if grassy else rng.randf_range(0.23,0.48),rng.randf()*TAU)
	if roadside and rng.randf()<0.42:
		var at: Vector3 = p+Vector3(rng.randf_range(-0.24,0.24),0.015,rng.randf_range(-0.24,0.24))
		shapes.box(self,at,Vector3(rng.randf_range(0.08,0.25),0.04,rng.randf_range(0.07,0.18)),_pick(local.get("verge_chips",["8b9672","7d8961","aaae8e"])))
	if not grassy and growth>0.18 and rng.randf()<0.10:
		# Small petals and moss in irregular clusters, leaving the main walking line clear
		# (flora `petals`: the region's own, 雪亭镇's blossom by default).
		shapes.box(self,p+Vector3(rng.randf_range(-0.2,0.2),0.025,rng.randf_range(-0.2,0.2)),Vector3(0.09,0.025,0.07),_pick(local.get("petals",["d3a6ad","c98c9f","9d9f69"])))

## The track and the trampled verge follow the same bends, including forks.
func _verge(at: Vector2, growth: float) -> float:
	var scale_factor := 1.0
	for track: Dictionary in _cart_tracks:
		var route: Array = track["points"]
		var width := float(track["verge"])
		for i: int in route.size()-1:
			var a := Vector2(route[i][0],route[i][1])
			var b := Vector2(route[i+1][0],route[i+1][1])
			var distance := at.distance_to(Geometry2D.get_closest_point_to_segment(at,a,b))
			scale_factor = minf(scale_factor,smoothstep(width*0.6,width,distance+growth*25.0))
	return scale_factor

func _meadow(at: Vector2, kind: String) -> Dictionary:
	for entry: Dictionary in flora.get("meadows",[]):
		var r: Array = entry["rect"]
		if Rect2(r[0],r[1],r[2]-r[0],r[3]-r[1]).has_point(at) and kind in entry.get("on",["grass","boundary"]):
			return entry
	return {}

## Rock the cliffs raise: outcrops and tufts on the faces beside the road, dry growth,
## boulders and the odd stunted tree on the tops. The stones and trees are parented to the
## rock so they fade with it; grass tufts stay in the shared foliage (small, they hide nobody).
func _dress_cliffs() -> void:
	if cliffs.config.has("icicles"):
		Prisms.new(shapes,cliffs.root,cliffs.config["icicles"]).fringe(cliffs)
	var rock: Array = flora.get("outcrop_colors",["8a7b62","9b8a6d","7a6c57"])
	var on_top: float = float(flora.get("cliff_tufts",0.18))
	var tree_chance: float = float(flora.get("cliff_trees",0.0))
	for cell: Vector2i in cliffs.heights:
		var h: float = cliffs.heights[cell]
		if h <= 0.0:
			continue
		var p: Vector3 = point(Vector2(cell))
		for shift: Vector2i in cliffs.faces_open(cell):
			var out := Vector3(shift.x,0,shift.y)/16.0
			if rng.randf()<0.35:
				var size: float = rng.randf_range(0.16,0.34)
				shapes.shard(cliffs.root,p+out*0.25+Vector3(0,rng.randf_range(0.1,maxf(0.2,h-0.3)),0),Vector3(size,size*0.8,size*1.2),_pick(rock),rng.randi(),rng.randf()*TAU)
			# `cliff_foot_tufts` (0: bare ice): grass at the rock's foot.
			if foliage != null and rng.randf()<float(flora.get("cliff_foot_tufts",0.5)):
				foliage.plant(p+out*rng.randf_range(0.28,0.42)+Vector3(rng.randf_range(-0.2,0.2),0.02,rng.randf_range(-0.2,0.2)),0,rng.randf_range(0.5,1.0),rng.randf()*TAU)
		var tall: Dictionary = _meadow(Vector2(cell),"cliff") if foliage != null else {}
		if not tall.is_empty() and h<=float(tall.get("below",1.6)):
			# Long grass over the low banks beside a road, as on the road's own verges.
			var sizes: Array = tall.get("scale",[1.6,2.4])
			for i: int in int(tall.get("tufts",2)):
				if rng.randf() < float(tall.get("density",0.9)):
					foliage.plant(p+Vector3(rng.randf_range(-0.22,0.22),h+0.01,rng.randf_range(-0.22,0.22)),VoxelFoliage.PLUME if tall.get("plumes",false) else 0,rng.randf_range(float(sizes[0]),float(sizes[1])),rng.randf()*TAU)
		elif foliage != null and rng.randf()<on_top:
			var kind_index: int = 1+rng.randi_range(0,3) if rng.randf()<float(flora.get("cliff_flowers",0.0)) else 0
			foliage.plant(p+Vector3(rng.randf_range(-0.2,0.2),h,rng.randf_range(-0.2,0.2)),kind_index,rng.randf_range(0.6,1.3),rng.randf()*TAU)
		if rng.randf()<0.025:
			var size: float = rng.randf_range(0.3,0.6)
			shapes.shard(cliffs.root,p+Vector3(rng.randf_range(-0.1,0.1),h+size*0.3,rng.randf_range(-0.1,0.1)),Vector3(size*1.3,size*0.8,size),_pick(rock),rng.randi(),rng.randf()*TAU)
		# Seeded by its place, as the woods are: relaying a floor never moves a tree.
		var growth := Shapes.spot_rng(p,911)
		if tree_chance>0.0 and growth.randf()<tree_chance:
			var choices: Array = flora.get("cliff_tree_types",["shrub"])
			# A cliff can rise right beside a house. Keep only low growth under wide eaves.
			var margin := float(flora.get("eave_clearance",0.0))
			if margin>0.0:
				for house: Rect2 in footprints:
					if house.grow(margin).has_point(Vector2(cell)):
						choices = ["shrub"]
						break
			var tree: Node3D = _node(p+Vector3(0,h,0),cliffs.root)
			var size: float = growth.randf_range(0.6,1.0)
			tree.scale = Vector3.ONE*size
			tree.rotation.y = growth.randf()*TAU
			tree_shapes.build(tree,shapes,String(choices[growth.randi_range(0,choices.size()-1)]),growth.randi_range(0,5))
			crowned.append(tree)

## A building's operable gate shares its jambs with the facade: local x
## from -0.5 to 0.5 spans the opening. The 2D passage stays out in front.
var portal_frames: Dictionary[StringName,Transform3D] = {}

## Round arches drawn in buildings' walls (`arches`: those portal ids found on the map).
var arches_built: int = 0

func _building(map: WorldMapController, data: Dictionary) -> void:
	var a: Array = data["rect"]
	var rect := Rect2(Vector2(a[0],a[1]),Vector2(a[2]-a[0],a[3]-a[1]))
	var center: Vector3 = point(rect.get_center())
	var w: float = rect.size.x/UNIT
	var d: float = rect.size.y/UNIT
	var entrances: Array[Vector3] = []
	var arches: Array[Vector3] = []
	for portal_id: String in data.get("portals",[])+data.get("arches",[]):
		for passage: Node in areas:
			if passage is WorldPassageArea2D and String((passage as WorldPassageArea2D).portal_id) == portal_id:
				entrances.append(point((passage as Node2D).global_position)-center)
				var frame := VoxelArchitecture.door_frame(entrances[-1],w,d).translated(center)
				portal_frames[StringName(portal_id)] = frame.scaled_local(Vector3(VoxelArchitecture.doorway_width(data),1,1))
				if portal_id in data.get("arches",[]):
					arches.append(entrances[-1])
	arches_built += arches.size()
	# A door nobody goes through (no room behind it in the source): drawn, not entered.
	for at: Array in data.get("doors",[]):
		entrances.append(point(Vector2(at[0],at[1]))-center)
	# `yard`: the ground inside the walls where no mass stands (a block of houses round yards).
	shapes.box(self,center-Vector3(0,0.025,0),Vector3(w,0.10,d),String(data.get("yard","91836a")))
	var architecture := VoxelArchitecture.new()
	architecture.parent = self
	architecture.shapes = shapes
	architecture.rng = rng
	architecture.noise = meadow
	architecture.ambience = ambience
	architecture.build(center,w,d,data,entrances,arches)
	occluders.append_array(architecture.occluders)
	unknown_kinds.append_array(architecture.facade.unknown)

var _band_hit: bool = false

## The tree kinds of the first flora band the cell lies within (see _terrain); `_band_hit`
## says whether any band applied (an empty list then means: no tree here).
func _band(local: Dictionary, cell: Vector2i) -> Array:
	_band_hit = false
	if cliffs == null:
		return []
	var near: float = cliffs.distances.get(cell,INF)
	# Both views look from the south: a tree south of the open ground stands between it and the
	# camera, so there the bands reach further (flora `south_reach`, a factor).
	if cliffs.distances.get(cell-Vector2i(0,16),INF) < cliffs.distances.get(cell+Vector2i(0,16),INF):
		near /= float(local.get("south_reach",1.0))
	for band: Dictionary in local.get("bands",[]):
		if near < float(band["within"]):
			_band_hit = true
			return band.get("types",[])
	return []

## Trees stand in clumps with grass between them (owner: 树成丛、丛间留草地). The cells a
## tree may stand on come grouped by `tree_spacing` (`sites`: cluster -> cells) and each
## group gets at most one tree: a roll seeded by the group's place picks the cell, so a tree
## is not always in the group's first row and the same map plants the same trees every time.
## `tree_chance` is each cell's chance, so a group's is that of any of its cells passing (a
## group cut by a path, with fewer cells, is emptier, as it always was); it is then shaded by a
## slow noise (flora `grove_contrast`, 0 an even scatter .. 1 thickets and clearings) so a
## wood has thick places, thin places and open ground. Returns cluster -> the tree's cell.
func _tree_sites(sites: Dictionary) -> Dictionary:
	var chosen: Dictionary = {}
	for cluster: Vector3i in sites:
		var random := RandomNumberGenerator.new()
		random.seed = Shapes.place_seed(cluster.x,cluster.y,cluster.z)
		var cells: Array = sites[cluster]
		var cell: Vector2i = cells[random.randi_range(0,cells.size()-1)]
		var local: Dictionary = _flora_at(Vector2(cell))
		var any: float = 1.0-pow(1.0-float(local.get("tree_chance",0.15)),cells.size())
		var middle := Vector2(cluster.x+0.5,cluster.y+0.5)*float(cluster.z)
		var shade: float = clampf(1.0+grove_noise.get_noise_2d(middle.x,middle.y)*float(local.get("grove_contrast",0.8))*1.6,0.0,2.0)
		if random.randf() < any*shade:
			chosen[cluster] = cell
	return chosen

func _plant_trees(sites: Dictionary) -> void:
	var chosen: Dictionary = _tree_sites(sites)
	for cluster: Vector3i in chosen:
		var cell: Vector2i = chosen[cluster]
		var local: Dictionary = _flora_at(Vector2(cell))
		# Close to a path only low growth (flora `bands`: [{"within": px of open ground,
		# "types": [...]}], nearest first): a tall pine there would wall the way off
		# from the camera. An empty band plants nothing.
		var band: Array = _band(local,cell)
		if _band_hit:
			local = local.duplicate()
			local["tree_types"] = band
		if local.get("tree_types",[0]).is_empty():
			continue
		var random := RandomNumberGenerator.new()
		random.seed = Shapes.place_seed(cluster.x,cluster.y,cluster.z,1)
		_tree(point(Vector2(cell)), random.randf()<float(local.get("blossom_trees",0.35)), local, random)

## flora `no_trees`: rects (px) where no tree is planted (a landmark's own ground).
func _treeless(at: Vector2) -> bool:
	for r: Array in flora.get("no_trees",[]):
		if Rect2(r[0],r[1],r[2]-r[0],r[3]-r[1]).has_point(at):
			return true
	return false

func _plant_groves() -> void:
	for chunk: Vector2i in _groves:
		var grove: Node3D = _groves[chunk]["node"]
		var crowns: Dictionary = _groves[chunk]["crowns"]
		for crown: ArrayMesh in crowns:
			var placed: Array = crowns[crown]
			var multi := MultiMesh.new()
			multi.transform_format = MultiMesh.TRANSFORM_3D
			multi.mesh = crown
			multi.instance_count = placed.size()
			for i: int in placed.size():
				multi.set_instance_transform(i,placed[i])
			var instance := MultiMeshInstance3D.new()
			instance.multimesh = multi
			instance.material_override = tree_shapes.material()
			grove.add_child(instance)

## Where a falling leaf comes to rest at a place (local units): the ground, the top of the rock
## there; NAN off the land's edge, where it falls on out of sight.
func _leaf_lands(at: Vector3) -> float:
	var px := Vector2(at.x,at.z)*UNIT
	# An indoor courtyard has no landmass. Leaves fall past its rim and down open shafts.
	if indoor and ground_kind(px).is_empty():
		return NAN
	if landmass != null and not landmass.contains(px):
		return NAN
	return cliffs.height(Vector2i(floori(px.x/16.0)*16+8,floori(px.y/16.0)*16+8)) if cliffs != null else 0.0

## `critters`: [{"kind": "chicken"|"dog"|"sheep"|"pig", "rect": [x0, y0, x1, y1] px, "count", "colors", "speed",
## "scale"}]: they wander the open ground within their rect (walkable cells no building or
## furnishing stands on), presentation only (VoxelCritter). `penned`: a sty, every cell of the rect
## theirs though the 2D map blocks it (the pen is a blocked box: nobody walks in).
func _critters(map: WorldMapController, layout: Dictionary) -> void:
	var index: int = 0
	# The terrain relabels a blocked box's cells as the ground around it (`_terrain`), so the
	# furnishings' own boxes (every authored blocked prop) are kept out here.
	var taken: Array[Rect2] = footprints.duplicate()
	for data: Dictionary in life._blocked_props:
		var size: Array = data.get("size",[32,32])
		var box := Vector2(float(size[0]),float(size[1]))
		taken.append(Rect2(Vector2(data["at"][0],data["at"][1])-box/2.0,box))
	for spec: Dictionary in layout.get("critters",[]):
		var a: Array = spec["rect"]
		var rect := Rect2(a[0],a[1],a[2]-a[0],a[3]-a[1])
		var kind: String = String(spec.get("kind","chicken"))
		# Keep the grazing paths clear of people standing inside the pasture.
		var people := PackedVector2Array()
		if kind == "sheep":
			for npc: NpcRuntimeState in map.npc_runtimes():
				var body: WorldCharacterBody2D = map.runtime_body_for_character(npc.character_id)
				if body != null and rect.grow(25.0).has_point(body.global_position):
					people.append(body.global_position)
		var open: Array[Vector2] = []
		for cell: Vector2i in terrain_cells:
			if not rect.has_point(Vector2(cell)):
				continue
			var occupied := false
			for person: Vector2 in people:
				if person.distance_squared_to(Vector2(cell)) < 25.0*25.0:
					occupied = true
					break
			if occupied:
				continue
			if spec.get("penned",false):
				open.append(Vector2(cell))
				continue
			if terrain_cells[cell] in VoxelLife.WALKABLE_NOT:
				continue
			var under: bool = false
			for footprint: Rect2 in taken:
				if footprint.grow(8).has_point(Vector2(cell)):
					under = true
					break
			if not under:
				open.append(Vector2(cell))
		if open.is_empty():
			continue
		for i: int in int(spec.get("count",1)):
			var critter := Critter.new()
			critter.kind = kind
			critter.colors = spec.get("colors",[])
			critter.cells = open
			critter.seed = Shapes.place_seed(int(a[0]),int(a[1]),index*31+i,9)
			critter.speed = float(spec.get("speed",1.4 if kind=="dog" else 0.6 if kind in ["sheep","pig"] else 0.9))
			critter.scale = Vector3.ONE*float(spec.get("scale",1.0))
			if kind == "sheep":
				critter.neighbours = critters
			add_child(critter)
			critters.append(critter)
		index += 1

var _static_chunks: Dictionary[Vector3i, Node3D] = {}

## The shared node the still props of a neighbourhood (a GROVE square) batch in.
## Keep long runs of courtyard walls batched, separate from the solid ground clutter.
func _static_chunk(at: Vector3, reveal: bool = false) -> Node3D:
	var chunk := Vector3i(floori(at.x/GROVE), floori(at.z/GROVE), int(reveal))
	if not _static_chunks.has(chunk):
		_static_chunks[chunk] = _node()
		if reveal:
			occluders.append({"node": _static_chunks[chunk]})
	return _static_chunks[chunk]

## The ground style at a spot; an area's edge wanders like a seam between kinds.
func _ground_style(at: Vector2, kind: String) -> Dictionary:
	if not ground_areas.is_empty():
		at += Vector2(seam_noise.get_noise_2d(at.x,at.y),seam_noise.get_noise_2d(at.y+977.0,at.x))*40.0
	for entry: Dictionary in ground_areas:
		if (entry["rect"] as Rect2).has_point(at) and (entry["styles"] as Dictionary).has(kind):
			var styles: Dictionary = entry["styles"]
			if _paddies != null and styles[kind].get("style", "") == "paddy":
				# A dry apron under the eaves, including the racks and firewood.
				for house: Rect2 in footprints:
					if house.grow(54.0).has_point(at):
						return styles.get("grass", {})
			return styles[kind]
	return ground_styles.get(kind,{})

func _flora_at(at: Vector2) -> Dictionary:
	for entry: Dictionary in flora_regions:
		if (entry["rect"] as Rect2).has_point(at):
			return entry["style"]
	return flora

## One tree at `at`, its species, size and turn drawn from `random` (the planting's own,
## seeded by its place; the map's shared `rng` when none), its crown in the colours of the
## flora it stands in (`crown_colors`: an area's own, else the map's).
func _tree(at: Vector3, pink: bool, local: Dictionary = {}, random: RandomNumberGenerator = null) -> void:
	if local.is_empty():
		local = flora
	if random == null:
		random = rng
	var choices: Array = local.get("tree_types",["pine","broadleaf","broadleaf","slender","shrub"])
	var species: String = "blossom" if pink else String(choices[random.randi_range(0,choices.size()-1)])
	var size: float = random.randf_range(0.82,1.32) * float(local.get("tree_scale",1.0))
	var scale := Vector3(size*random.randf_range(0.86,1.18),size*random.randf_range(0.90,1.23),size)
	scale.y *= float(local.get("tree_height_scale",1.0))
	var frame := Transform3D(Basis(Vector3.UP,random.randf()*TAU)*Basis.from_scale(scale),at)
	# Trees near each other share one grove node: one batch per colour and one crown
	# MultiMesh per silhouette instead of a handful of draws for every tree.
	var chunk := Vector2i(floori(at.x/GROVE),floori(at.z/GROVE))
	if not _groves.has(chunk):
		var grove: Node3D = _node()
		_groves[chunk] = {"node":grove,"crowns":{}}
		occluders.append({"node":grove})
	var colors: Array = (local.get("crown_colors",{}) as Dictionary).get(species,[])
	var variant: int = random.randi_range(0,5)
	tree_shapes.build(_groves[chunk]["node"],shapes,species,variant,frame,_groves[chunk]["crowns"],colors)
	if leaf_fall != null:
		leaf_fall.plant(at,species,tree_shapes.leaf_scale(species,scale),tree_shapes.leaf_tones(species,variant,colors))
	if ground != null and species!="shrub":
		ground.roots(at,size)
	for petal: int in 10 if pink else 3:
		var drop := Vector3(random.randf_range(-1.8,1.8),0.032+petal*0.001,random.randf_range(-1.8,1.8))
		if landmass == null or landmass.contains(Vector2(at.x+drop.x,at.z+drop.z)*UNIT):
			shapes.box(self,at+drop,Vector3(0.1,0.025,0.08),"d095ae" if pink else "9c995e")

## Draws a look (a door's closed state, a floor item) into a node of the view's own; false
## if no props file knows its kind, which is then recorded in `unknown_kinds` (`what` says whose
## look it was) as a prop's is.
func draw_look(into: Shapes, parent: Node3D, data: Dictionary, what: String = "") -> bool:
	var size: Array = data.get("size",[32,32])
	parent.rotation.y = deg_to_rad(float(data.get("rotation",0)))
	if _draw_kind(into,parent,data,float(size[0])/UNIT,float(size[1])/UNIT):
		return true
	unknown_kinds.append(String(data.get("kind","")))
	push_error("Voxel map: unknown look kind \"%s\" for %s" % [data.get("kind",""),what])
	return false

func _draw_kind(into: Shapes, root: Node3D, data: Dictionary, w: float, d: float) -> bool:
	return furniture.draw(into,root,data,w,d) or fixtures.draw(into,root,data,w,d) or trade_props.draw(into,root,data,w,d) or wilds.draw(into,root,data,w,d) \
		or shrine_props.draw(into,root,data,w,d) or woods.draw(into,root,data,w,d) or town.draw(into,root,data,w,d) \
		or waterside.draw(into,root,data,w,d) or garden.draw(into,root,data,w,d) or household.draw(into,root,data,w,d)

func _prop(data: Dictionary) -> void:
	# Alternate finishes share the prop's single footprint, reach and cover.
	# Only their meshes are staged. Keep the 2D furnishing itself in place.
	if data.has("stages"):
		var base := data.duplicate()
		base.erase("stages")
		for finish: Dictionary in data["stages"]:
			_prop(base.merged(finish,true))
		return
	var a: Array = data.get("at",[0,0])
	var at: Vector3 = point(Vector2(a[0],a[1]))
	if data.get("on_cliff",false) and cliffs != null:
		# Stands on the rock's top where the cliffs raised it (a boulder, a flag on a shelf):
		# the lowest rock under its footprint, so no part of it hangs over open ground.
		var extent: Array = data.get("size",[16,16])
		var box := Vector2(float(extent[0]),float(extent[1]))
		at.y = cliffs.footing(Rect2(Vector2(a[0],a[1])-box/2.0,box),data.get("perch","")=="highest")
	# `elevation`: up or down from there (what is seen far below a ledge, a pad in the air).
	at.y += float(data.get("elevation",0.0))
	lowest = minf(lowest,at.y)
	var root: Node3D = _node(at)
	root.rotation.y = deg_to_rad(float(data.get("rotation",0)))
	var size: Array = data.get("size",[64,32])
	var w: float = float(size[0])/UNIT
	var d: float = float(size[1])/UNIT
	# A prop that never fades, hides or moves as a whole batches with its neighbours (its
	# swaying, glowing and smoking parts are nodes of their own and stay so).
	var staged: bool = data.has("present") or data.has("until")
	var cutaway: bool = data["kind"]=="pavilion_roof" and bool(data.get("cutaway",false))
	var blocker: bool = data["kind"] in SIGHT_BLOCKERS and not data.has("occludes")
	var occludes: bool = cutaway or blocker or data.get("occludes", data["kind"] in OVERHEAD_KINDS)
	var stub: bool = data["kind"] in WALL_STUB_KINDS
	var shown_alone: bool = staged or (occludes and not blocker) or stub or data.get("wall_mounted",false) or data.has("portal") or data["kind"] in MOUNTED_KINDS
	if not shown_alone:
		shapes.merge(root, _static_chunk(at, occludes))
	if staged:
		# Judged against the player before the build (WorldStoryPresence); with nobody to judge for
		# (the 沙盘's bake, the preview) what waits for a `present` is off, what lasts `until` is on.
		root.visible = not data.get("staged_off",data.has("present"))
		staged_props.append({"node":root,"look":data})
	var drawing := root
	if cutaway:
		drawing = Node3D.new()
		root.add_child(drawing)
		var overhang := float(data.get("overhang",0.0))
		cutaway_roofs.append({"node":drawing,"half":Vector2(w,d)*0.5+Vector2.ONE*overhang})
	if _draw_kind(shapes,drawing,data,w,d):
		if staged:
			# A fixed reflection would remain after the prop and its light depart.
			for lamp: Light3D in root.find_children("*", "Light3D", true, false):
				lamp.set_meta("wet_streak", false)
		if (staged or data.has("awning")) and data["kind"]=="table" and data.has("set") and not data.get("fallen",false):
			life.set_table(data,root)
		if stub:
			# Its foot alone, shown in its place where its wall is cut away.
			var low := _node(at)
			low.rotation = root.rotation
			low.visible = false
			shapes.box(low,Vector3(0,0.18,0),Vector3(w,0.36,d*0.86),"8a8478")
			var turned: bool = posmod(roundi(float(data.get("rotation",0))),180)==90
			var span := Vector2(float(size[1]),float(size[0])) if turned else Vector2(float(size[0]),float(size[1]))
			mounted_props.append({"node":root,"low":low,"box":Rect2(Vector2(a[0],a[1])-span/2.0,span)})
		elif data.get("wall_mounted",false) or data["kind"] in MOUNTED_KINDS:
			var mounted: Dictionary = {"node":root,"at":Vector2(a[0],a[1])}
			if data.has("light"):
				# The watch sees further whoever stands in this light (WorldMapWatches): its pool
				# stays on the ground when the wall it hangs on is cut away.
				var kept := _node(at)
				kept.rotation = root.rotation
				for lamp: Node in root.find_children("*","Light3D",true,false):
					# Wherever in the prop it hangs (a lamp inside its housing): at the same spot.
					var placed: Transform3D = (lamp as Node3D).transform
					var holder: Node = lamp.get_parent()
					while holder != root:
						placed = (holder as Node3D).transform*placed
						holder = holder.get_parent()
					lamp.get_parent().remove_child(lamp)
					kept.add_child(lamp)
					(lamp as Node3D).transform = placed
				if staged:
					# It comes and goes with the prop it hangs on.
					kept.visible = root.visible
					staged_props.append({"node":kept,"look":data})
				mounted["light"] = kept
			mounted_props.append(mounted)
		if data.has("portal"):
			var cover := _node(at)
			for i: int in 3:
				shapes.box(cover,Vector3(0,-0.045,(i-1)*d/3),Vector3(w,0.09,d/3-0.015),"9f7953")
			passage_props.append({"node":root,"cover":cover,"portal":StringName(data["portal"])})
		if occludes:
			occluders.append({"node":root})
		if data["kind"] in CROWNED_KINDS:
			crowned.append(root)
	else:
		# A misspelt kind would otherwise leave a silent gap on the map.
		unknown_kinds.append(String(data.get("kind","")))
		push_error("Voxel map: unknown prop kind \"%s\" at %s" % [data.get("kind",""),a])
