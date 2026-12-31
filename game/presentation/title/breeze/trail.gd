extends RefCounted

## Keep the camera close to the origin. Each post, plant and stone has a
## permanent address along the trail. Only the stretch in view needs drawing.
const LENGTH := 32.0
const SPEED := 1.63
const FOOT_Z := -8.25
const START := -6.0
const SPACING := 0.375
const COUNT := 65
const FREQUENCY := TAU / LENGTH
var distance := 0.0
var progress := 0.0
var samples := PackedVector2Array()


func _init() -> void:
	samples.resize(COUNT)
	advance(0.0, 0.0)


static func _bend(at: float) -> float:
	return 2.65 * sin(at * FREQUENCY - 0.7) + 0.59 * sin(at * 2.0 * FREQUENCY + 0.6)


static func _slope(at: float) -> float:
	return 0.23 + FREQUENCY * (2.65 * cos(at * FREQUENCY - 0.7) + 1.18 * cos(at * 2.0 * FREQUENCY + 0.6))


func advance(delta: float, departure: float) -> void:
	# A step covers arc length, so it advances less along Z on sharper bends.
	var stride := delta * (SPEED + 0.48 * smoothstep(0.0, 0.9, departure))
	distance += stride
	var slope := _slope(progress)
	progress = fposmod(progress + stride / sqrt(1.0 + slope * slope), LENGTH)
	var foot_x := 0.64 + 0.13 * sin(progress * FREQUENCY * 2.0)
	var origin := _bend(progress)
	for i: int in COUNT:
		var ahead := START + i * SPACING
		var at := progress + ahead
		var centre := foot_x + ahead * 0.23 + _bend(at) - origin
		# Behind the last bank, meet the bend painted under the town gate.
		var join := smoothstep(4.8, 11.6, ahead)
		centre = lerpf(centre, 7.53 + 0.77 * (ahead - 11.0), join)
		var grade := _slope(at)
		var width := (1.26 + 0.12 * sin(3.0 * FREQUENCY * at)) * sqrt(1.0 + grade * grade)
		samples[i] = Vector2(centre, lerpf(width, 0.64, join))


## Cross section of the path (centre, half width), in metres.
func section(ahead: float) -> Vector2:
	var t := clampf((ahead - START) / SPACING, 0.0, COUNT - 1.0)
	var index := mini(floori(t), COUNT - 2)
	return samples[index].lerp(samples[index + 1], t - index)


func heading(ahead: float) -> float:
	return -atan2(section(ahead + 0.25).x - section(ahead - 0.25).x, 0.5)


func offset(address: float) -> float:
	return fposmod(address - progress + 12.0, LENGTH) - 12.0


func bind(surface: ShaderMaterial) -> void:
	surface.set_shader_parameter("route", samples)
	surface.set_shader_parameter("course", Vector4(FOOT_Z, LENGTH, START, 1.0 / SPACING))
	surface.set_shader_parameter("progress", progress)
