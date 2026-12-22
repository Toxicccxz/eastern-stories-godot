class_name ActionBusyState
extends RefCounted

## Integer-only projection of feature/action.c. Function busy actions and
## function interrupt handlers are deliberately not representable here.
var _busy_value: int = 0
var _interrupt_threshold: int = 0
## 师娘彩蛋第二批 B1 (DECISIONS「顾停云与回锋」): the perform whose own busy this is (after
## 「玄羽乱舞」: hasten.c's 3, the game's 2), &"" for any other busy or once that opening is spent; a perform that
## may be played in it (PerformFunction.in_busy_of) asks it. Not saved: Continue starts no fight.
## 师娘线修补二 甲 (DECISIONS「师娘线修补二 · 甲」): BY_FOE for a busy an enemy put them in (a 重 that
## landed: 失衡; SpecialContext.restrain(): 封, 困), which 「寂识·止念」 answers.
var left_by: StringName = &""

## left_by for a busy an enemy's blow or special left (not the fighter's own doing).
const BY_FOE: StringName = &"@foe"

var busy_value: int:
	get:
		return _busy_value

var interrupt_threshold: int:
	get:
		return _interrupt_threshold


func is_busy() -> bool:
	return _busy_value != 0


## start_busy(0, ...) is a complete no-op. Any non-zero integer replaces both
## current integer facts, including negative busy values.
func start_busy(value: int, threshold: int = 0) -> bool:
	if value == 0:
		return false
	_busy_value = value
	_interrupt_threshold = threshold
	left_by = &""
	return true


## Continue: both facts as they were saved, a spent busy whose interrupt value still
## stands included (continue_action() runs only while busy, so it stays until the next
## start_busy(), harmless: try_interrupt() needs a busy).
func restore(value: int, threshold: int) -> void:
	_busy_value = value
	_interrupt_threshold = threshold
	left_by = &""


## Returns whether either stored fact changed. Positive values decrement and
## return immediately; non-positive values clear both facts.
func advance() -> bool:
	if _busy_value > 0:
		_busy_value -= 1
		return true
	var changed: bool = _busy_value != 0 or _interrupt_threshold != 0
	_busy_value = 0
	_interrupt_threshold = 0
	left_by = &""
	return changed


## 师娘线修补二 甲: a move played in this busy (PerformFunction / ConjureFunction.in_busy_of) takes
## `beats` off it, never below none, and spends the opening it was played in. A busy of ES2's
## negative kind is left as it is.
func ease(beats: int) -> void:
	if _busy_value > 0 and beats > 0:
		_busy_value = maxi(_busy_value - beats, 0)
	left_by = &""


## feature/action.c uses a strict busy < interrupt comparison and clears only
## busy on the integer path, leaving the interrupt value untouched.
func try_interrupt() -> bool:
	if _busy_value == 0:
		return false
	if _busy_value < _interrupt_threshold:
		_busy_value = 0
		return true
	return false
