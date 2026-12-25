class_name CultivationEstimate
extends RefCounted

## Native (请教一页 三; DECISIONS「打坐的气由游戏挑」): what 打坐, 冥思 or 修行 to a goal comes to,
## told before it begins (CultivationOffer.estimate()). The formulas draw nothing, so the maximum,
## the sittings and what they take are the run's own; the time is the average its rests take.

## The maximum it comes to, and the current value then.
var maximum: int = 0
var current: int = 0
var sittings: int = 0
## The rests on the way (the one it ends with too, where it ends rested) and the game minutes
## they likely take.
var rests: int = 0
var minutes: int = 0
## What the run stops for short of its goal (neither: it is reached, or the bottleneck is):
## `thirsty`, the water gave out in a rest; `tired`, what was at hand gave out with no rest to take
## (or one that brings nothing).
var thirsty: bool = false
var tired: bool = false
## What the rests leave to drink or to eat, whichever is less, where nobody feeds the player; -1
## where somebody does, or it takes no rest.
var supplies: int = -1
