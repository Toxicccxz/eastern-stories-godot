class_name StreetSchedule
extends RefCounted

## Native street traffic. The path and the clock decide each departure, never a random
## stream or a camera. No actor here belongs to a roster or a save.
class Role:
	## Centre of a carried basket from the shoulder, in map pixels.
	const BASKET := Vector2(9.28, 33.92)

	var title: String
	var card: String
	var lines: Array[String] = []
	var emote: bool
	var load_kind: String
	var chair: Dictionary
	var bodies: int = 1

	## Half of a pair's spacing in map pixels: beside each other on patrol,
	## one in front of the other carrying a chair.
	func offset_px() -> Vector2:
		if bodies == 1:
			return Vector2.ZERO
		return Vector2(20.48, 0) if chair.is_empty() else Vector2(0, 52.48)


class Route:
	var key: String
	var points: PackedVector2Array
	var distances: PackedFloat32Array = [0.0]
	var length: float = 0.0
	var speed: float
	var interval: float
	var phases: Array[StringName] = []
	var roles: Array[Role] = []
	var loop: bool = false

	func point(distance: float) -> Vector2:
		var along: float = fposmod(distance, length) if loop else clampf(distance, 0, length)
		var i: int = clampi(distances.bsearch(along), 1, points.size() - 1)
		return points[i - 1].lerp(points[i], inverse_lerp(distances[i - 1], distances[i], along))


class Walker:
	var id: StringName
	var route: Route
	var role: Role
	var distance: float
	var line: String
	var at: Vector2
	var facing: Vector2

	func place(along: float) -> void:
		distance = along
		at = route.point(along)
		facing = (route.point(along + 18.0) - route.point(along - 18.0)).normalized()


class Call:
	var zone: StringName
	var phases: Array[StringName] = []
	var line: String


class Exchange:
	var first: StringName
	var second: StringName
	var ask: String
	var answer: String
	var phases: Array[StringName] = []


class Show:
	var point: StringName
	var skill: StringName
	var weapon: String
	var beat: float
	var mark: String
	var tip: int
	var opening: String
	var finish: String
	var learn: String
	var paid: String
	var short: String

	func _init(data: Dictionary) -> void:
		point = StringName(data.point)
		skill = StringName(data.skill)
		weapon = data.weapon
		beat = float(data.beat)
		mark = data.once_mark
		tip = int(data.tip)
		opening = data.opening
		finish = data.finish
		learn = data.learn
		paid = data.paid
		short = data.short


var show: Show
var challenge: String
var routes: Array[Route] = []
var calls: Array[Call] = []
var exchanges: Array[Exchange] = []
var limit: int
var radius: float
var greetings: Array[String] = []
var guard: StringName
var warning: String
var cries: Array[String] = []
var chimes: Dictionary = {}


## A region shares its roles and hours. A shift, call or exchange can belong
## to just one map. Resolve it there, against that map's painted walks.
static func read(data: Dictionary, paths: Dictionary[String, PackedVector2Array], map_id: StringName) -> StreetSchedule:
	var book := StreetSchedule.new()
	if data.has("show"):
		book.show = Show.new(data.show)
	book.challenge = data.get("challenge", "")
	book.limit = int(data.limit)
	book.radius = float(data.radius)
	book.greetings.assign(data.greetings)
	book.guard = StringName(data.guard)
	book.warning = data.warning
	book.cries.assign(data.cries)
	book.chimes = data.chimes
	var roles: Dictionary[String, Role] = {}
	for key: String in data.roles:
		var row: Dictionary = data.roles[key]
		var role := Role.new()
		role.title = row.name
		role.card = row.card
		role.lines.assign(row.lines)
		role.emote = row.get("emote", false)
		role.load_kind = row.get("load", "")
		role.chair = row.get("chair", {})
		role.bodies = 2 if not role.chair.is_empty() else int(row.get("pair", 1))
		roles[key] = role
	for row: Dictionary in data.shifts:
		if row.has("map") and StringName(row.map) != map_id:
			continue
		var route := Route.new()
		route.key = row.id
		route.points = paths[row.path].duplicate()
		if row.get("reverse", false):
			route.points.reverse()
		route.loop = route.points[0] == route.points[-1]
		for i: int in range(1, route.points.size()):
			route.length += route.points[i - 1].distance_to(route.points[i])
			route.distances.append(route.length)
		route.speed = maxf(1.0, float(row.speed))
		route.interval = maxf(1.0, float(row.interval))
		route.phases.assign(data.hours[row.hours])
		for key: String in row.roles:
			route.roles.append(roles[key])
		book.routes.append(route)
	for row: Dictionary in data.get("calls", []):
		if row.has("map") and StringName(row.map) != map_id:
			continue
		var cry := Call.new()
		cry.zone = StringName(row.zone)
		cry.phases.assign(data.hours[row.hours])
		cry.line = row.line
		book.calls.append(cry)
	for row: Dictionary in data.exchanges:
		if row.has("map") and StringName(row.map) != map_id:
			continue
		var pair := Exchange.new()
		pair.first = StringName(row.first)
		pair.second = StringName(row.second)
		pair.ask = row.ask
		pair.answer = row.answer
		pair.phases.assign(data.hours[row.hours])
		book.exchanges.append(pair)
	return book


## Seconds in walking time, scaled with the configured game day. A complete circuit has
## no end where a patrol would vanish between laps.
func walkers(phase: StringName, seconds: float, seed: int) -> Array[Walker]:
	var result: Array[Walker] = []
	for route: Route in routes:
		if not route.phases.has(phase):
			continue
		var salt: int = absi(hash([seed, route.key]))
		var spacing: float = route.speed * route.interval
		if route.loop:
			spacing = route.length / maxf(1, roundf(route.length / spacing))
		var travelled: float = seconds * route.speed + spacing * float(salt % 1009) / 1009.0
		var index: int = floori(travelled / spacing)
		var along: float = fposmod(travelled, spacing)
		while along < route.length:
			var walker := Walker.new()
			var number: int = posmod(index, maxi(1, roundi(route.length / spacing))) if route.loop else index
			walker.id = StringName("street/%s/%d" % [route.key, number])
			walker.route = route
			walker.role = route.roles[posmod(number + salt, route.roles.size())]
			var pick: int = absi(hash([seed, walker.id]))
			var lines: Array[String] = greetings if not walker.role.emote and walker.role.chair.is_empty() and pick % 3 == 0 else walker.role.lines
			walker.line = lines[(pick / 3) % lines.size()]
			walker.place(along)
			result.append(walker)
			along += spacing
			index -= 1
	return result
