class_name OldPineRuntimeSaveLoadResult
extends RefCounted

enum Outcome {
	SUCCESS,
	REQUEST_REJECTED,
	NO_CURRENT_SESSION,
	SAVE_BLOCKED,
	CAPTURE_FAILED,
	REPOSITORY_FAILED,
	RESTORE_FAILED,
	SESSION_SUSPEND_FAILED,
	ACTIVATION_FAILED,
	ROLLBACK_FAILED,
	NEW_GAME_FAILED,
	SESSION_INVARIANT_FAILED,
}

var outcome: int
var eligibility: OldPineSaveEligibilityResult
var capture: OldPineWorldCaptureResult
var repository: GameSaveResult
var restore: OldPineWorldRestoreResult
var session: WorldSessionController


func _init(p_outcome: int = Outcome.REQUEST_REJECTED) -> void:
	outcome = p_outcome


func succeeded() -> bool:
	return outcome == Outcome.SUCCESS


## Why a Save failed, as the log keeps it (DECISIONS「存档没成要说清楚」): what stopped it, where
## in the save, and which values did not agree. "" for one that did not fail.
func save_failure() -> String:
	if succeeded():
		return ""
	var parts: PackedStringArray = [Outcome.keys()[outcome]]
	if outcome == Outcome.SAVE_BLOCKED and eligibility != null:
		parts.append_array([OldPineSaveEligibilityResult.Outcome.keys()[eligibility.outcome], String(eligibility.subject_id), eligibility.detail])
	elif outcome == Outcome.CAPTURE_FAILED and capture != null:
		parts.append_array([OldPineWorldCaptureResult.Outcome.keys()[capture.outcome], capture.path, capture.detail])
	elif outcome == Outcome.REPOSITORY_FAILED and repository != null:
		parts.append_array([GameSaveResult.Outcome.keys()[repository.outcome], repository.path, repository.detail])
	return " ".join(parts)


static func success(value: WorldSessionController) -> OldPineRuntimeSaveLoadResult:
	var result := OldPineRuntimeSaveLoadResult.new(Outcome.SUCCESS)
	result.session = value
	return result


static func failure(value: int) -> OldPineRuntimeSaveLoadResult:
	return OldPineRuntimeSaveLoadResult.new(value)
