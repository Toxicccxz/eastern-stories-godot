class_name TrainingMoves
extends RefCounted

## 练功演出 (DECISIONS「跟师父学」): which move of the art each beat of the show is, for the tile that
## lights in the row and the ones over the heads. The show picks them, no rule does: nothing was
## drawn or reckoned for a practice, so the student's strokes take the art's moves in turn, an
## answer the art's own of its kind (架开 a 守), and the blow a master feeds is of the kind that
## answer beats (守克虚), as in a fight. Presentation only.

## How far each art's turn has come (skill ID -> strokes), so that the next run goes on from there.
static var _turns: Dictionary[StringName, int] = {}

var skill: SkillDefinition
## The art's moves in the fight's order (BattleMoveRow.moves_of()); empty: an art without any.
var pieces: Array[BattleMoveRow.Piece] = []
## The student's strokes with it so far (a school that wins its beat by changing its move needs one
## to change from).
var strokes: int = 0
var _by_tag: Dictionary[StringName, int] = {}


## The moves of `p_skill` as `state` has them.
static func of(p_skill: SkillDefinition, state: CharacterState, catalog: ContentCatalog) -> TrainingMoves:
	var moves := TrainingMoves.new()
	moves.skill = p_skill
	if p_skill == null:
		return moves
	moves.pieces = BattleMoveRow.moves_of(BattleMoveRow.school_moves(p_skill, catalog), state, catalog, BattlePictures.shared().basic_of(p_skill), true)
	for piece: BattleMoveRow.Piece in moves.pieces:
		# Nothing in this row is pressed: no key on it.
		piece.number = ""
	return moves


## The art's moves with the gold tile of `perform_id`, a 绝招 of it, at their end: the row a scroll
## carries as it is taught (MomentBanner).
static func with_perform(p_skill: SkillDefinition, state: CharacterState, catalog: ContentCatalog, perform_id: StringName) -> Array[BattleMoveRow.Piece]:
	var out: Array[BattleMoveRow.Piece] = of(p_skill, state, catalog).pieces
	var perform: PerformFunction = SpecialFunctions.perform(perform_id)
	var piece := BattleMoveRow.Piece.new()
	piece.id = perform_id
	piece.tag = BattleHudPaint.PERFORM
	piece.picture = BattlePictures.shared().of_special(BattlePictures.PERFORM, perform_id)
	piece.name = TranslationServer.translate(perform.label) if perform != null else ""
	out.append(piece)
	return out


## The moves of an art a master would teach: all of them, dark unless the art is theirs already.
static func offered(p_skill: SkillDefinition, state: CharacterState, catalog: ContentCatalog) -> Array[BattleMoveRow.Piece]:
	var out: Array[BattleMoveRow.Piece] = of(p_skill, state, catalog).pieces
	for piece: BattleMoveRow.Piece in out:
		piece.owned = state.skills.raw_level(p_skill.skill_id) > 0
	return out


func any() -> bool:
	return not pieces.is_empty()


## The school's way of winning a beat: its seal beside the row (null: a school without one).
func skeleton() -> CombatSchoolSkeleton:
	return skill.skeleton if skill != null and skill.skeleton != null and not skill.skeleton.earn.is_empty() else null


## The move the student strikes with next: the art's in turn, those of `tag` alone where it is
## given and the art has one. `answers`: the art's 守 moves are what the student answers with, so
## they are left out of the strokes.
func strike(tag: StringName = &"", answers: bool = false) -> BattleMoveRow.Piece:
	if pieces.is_empty():
		return null
	strokes += 1
	if not tag.is_empty() and _of(tag).size() > 0:
		return _next_of(tag)
	var order: Array[BattleMoveRow.Piece] = _order().filter(func(piece: BattleMoveRow.Piece) -> bool: return not answers or piece.tag != CombatMoveTags.GUARD)
	if order.is_empty():
		order = pieces
	var turn: int = int(_turns.get(skill.skill_id, 0))
	_turns[skill.skill_id] = (turn + 1) % maxi(1, order.size())
	return order[turn % order.size()]


## The move of `tag` the student answers with (null: the art has none).
func answer(tag: StringName) -> BattleMoveRow.Piece:
	return _next_of(tag) if not tag.is_empty() and not _of(tag).is_empty() else null


## The blow a master feeds to be answered with a move of `mine`: one of the kind that move beats
## (null: the art has none of it).
func fed(mine: StringName) -> BattleMoveRow.Piece:
	var tag: StringName = CombatMoveTags.BEATS.get(mine, &"")
	return _next_of(tag, "fed") if not tag.is_empty() and not _of(tag).is_empty() else null


## The order strokes are taken in: the row's, left to right; a school that wins its beat by changing
## its move (连) goes from one kind to the next.
func _order() -> Array[BattleMoveRow.Piece]:
	var school: CombatSchoolSkeleton = skeleton()
	if school == null or school.earn != CombatSchoolSkeleton.EARN_CHAIN_CHANGED_MOVE:
		return pieces.duplicate()
	var out: Array[BattleMoveRow.Piece] = []
	var lap: int = 0
	while out.size() < pieces.size():
		for tag: StringName in BattleHudPaint.TAGS:
			var kind: Array[BattleMoveRow.Piece] = _of(tag)
			if lap < kind.size():
				out.append(kind[lap])
		lap += 1
	return out


func _of(tag: StringName) -> Array[BattleMoveRow.Piece]:
	return pieces.filter(func(piece: BattleMoveRow.Piece) -> bool: return piece.tag == tag)


func _next_of(tag: StringName, side: String = "") -> BattleMoveRow.Piece:
	var kind: Array[BattleMoveRow.Piece] = _of(tag)
	var key := StringName(side + String(tag))
	var turn: int = int(_by_tag.get(key, 0))
	_by_tag[key] = turn + 1
	return kind[turn % kind.size()]
