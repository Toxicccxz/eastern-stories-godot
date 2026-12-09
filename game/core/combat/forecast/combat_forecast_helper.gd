class_name CombatForecastHelper
extends RefCounted

## One who already stands at the player's side and comes in as the fight opens (DECISIONS
## 「预判算上在场的帮手」), as CombatForecast.estimate() reads them: `outgoing[i]` their attack on
## enemy i, `incoming[i]` enemy i's on them (null: it cannot strike them), each side's chance to
## attack at a beat (CombatForecast.attack_chance(); left out: every beat), their 气 now and how
## they spend a round.

var outgoing: Array[CombatAttackInput] = []
var incoming: Array[CombatAttackInput] = []
var outgoing_chance: Array[float] = []
var incoming_chance: Array[float] = []
var kee: int = 0
var fighter: CombatForecastFighter = CombatForecastFighter.plain()


## The chance at `index` of `chances`, every beat when it is not given.
static func chance_at(chances: Array[float], index: int) -> float:
	return chances[index] if index < chances.size() else 1.0
