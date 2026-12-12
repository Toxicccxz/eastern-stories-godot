class_name MusicContext
extends RefCounted

## 声音底座 (DECISIONS「声音底座」): what MusicRules picks a track from — read off the shell and
## the session by MusicDirector, or set by a test.

enum Screen {
	## No game on: the title, the slot list, the new-game page.
	TITLE,
	## A game being built or loaded: the music fades out.
	LOADING,
	## In the world (also under the 系统 page and the settings opened from it).
	WORLD,
}

var screen: int = Screen.TITLE
## A shell page over the world (系统, settings, saving): the music under it.
var paused: bool = false
var region_id: StringName = &""
var map_id: StringName = &""
## The zone or its map is a room, a building, a cave.
var indoors: bool = false
## DayPhaseDefinition.frame: dawn, day, dusk, night, midnight.
var frame: String = "day"
## CombatEncounterMode.Value of the fight on, or -1.
var battle_mode: int = -1
## The ending plays.
var epilogue: bool = false
