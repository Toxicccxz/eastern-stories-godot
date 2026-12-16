class_name VoxelWind
extends RefCounted

## 风 (DECISIONS「风与落叶」): the air over a map, for the eye only — one wind that the grass, the crowns of the
## trees, the leaves they shed, what hangs and flies, smoke and rain all move on, so a gust is seen crossing the place. It breathes
## by itself: mostly a light air, a breeze that swells and dies away, now and then a gust; under a
## dark sky it blows harder. Where the map has a guiding wind (DECISIONS「风」: 寻风地带) that
## wind is the one shown. Indoors the air is all but still.
## Presentation only: it reads the clock it is given, draws no gameplay random number, changes no
## rule and is not saved.

## How hard it blows at each named level (0 still .. 1 a gale).
const LEVELS: Dictionary = {"calm": 0.05, "breeze": 0.32, "storm": 1.0}
## Where the wind of the land blows to when nothing guides it (the meadow's own heading).
const PREVAILING := Vector2(0.8, 0.6)
## Dev (kits, suites): a level of LEVELS held instead of the wind's own breathing ("": its own).
static var forced: String = ""

var clock: float = 0.0
## 0 still .. 1 a gale, eased.
var strength: float = 0.0
## Where it blows to: a unit vector on the ground (x, z).
var direction: Vector2 = PREVAILING
## The prevailing direction on open ground (flora.prevailing). A guiding wind takes precedence.
var prevailing: Vector2 = PREVAILING
var indoor: bool = false

## `guiding`: the map's guiding wind as shown (ZERO: none), `gusty` whether it is in a gust;
## `sky`: how dark the sky is (0 clear .. 1 its darkest).
func advance(delta: float, guiding: Vector2 = Vector2.ZERO, gusty: bool = false, sky: float = 0.0) -> void:
	clock += delta
	var target: float = level_at(clock)+0.3*sky
	var heading: Vector2 = prevailing.rotated(0.45*sin(clock*0.031)+0.15*sin(clock*0.17))
	if indoor:
		target = 0.03
	if guiding.length() > 0.05:
		target = maxf(target, guiding.length()*(1.0 if gusty else 0.6))
		heading = guiding.normalized()
	if LEVELS.has(forced):
		target = float(LEVELS[forced])
	strength = lerpf(strength, clampf(target, 0.0, 1.0), clampf(delta*0.9, 0.0, 1.0))
	direction = direction.lerp(heading, clampf(delta*1.2, 0.0, 1.0)).normalized()

## The wind's own breathing at `time`: a light air that swells into a breeze and dies away, and
## a gust every half minute or so.
static func level_at(time: float) -> float:
	var breeze: float = 0.16+0.10*sin(time*0.07+1.3)+0.05*sin(time*0.23)
	var gust: float = pow(maxf(0.0, sin(time*0.21+1.9*sin(time*0.05))), 5.0)*0.5
	return breeze+gust

## How hard it blows at a place now: the share of `strength` the wave crossing the map has
## brought there (the very wave the crowns and the grass bend to: crown_sway.gdshaderinc).
func at(place: Vector3) -> float:
	var wave: float = sin(clock*1.25-Vector2(place.x, place.z).dot(direction)*0.6)
	return strength*(0.25+0.75*smoothstep(-0.3, 1.0, wave))
