class_name BattleWound
extends RefCounted

## How hurt one is, in status_msg()'s four bands (combatd.c: the 80 / 60 / 20 lines of 气 over
## its most): the word a short battle line gives the one hit, and the band's colour. Words and
## colours only: nothing here reads or changes a rule.

enum Band { UNHURT, LIGHT, HEAVY, DYING }

## The bands' thresholds, status_msg()'s own (the 80 / 60 / 20 lines).
const LIGHT_BELOW: int = 80
const HEAVY_BELOW: int = 60
const DYING_BELOW: int = 20

const BAND_COLORS: Dictionary[Band, Color] = {
	Band.UNHURT: Color("a45650"),
	Band.LIGHT: Color("d9b24a"),
	Band.HEAVY: Color("d9772e"),
	Band.DYING: Color("d93a3a"),
}

## TRANSLATORS: the four bands of a 气 bar and the word a short battle line gives the one hit: unhurt, lightly hurt, badly hurt, near death.
const BAND_WORDS: Dictionary[Band, String] = {
	Band.UNHURT: "无碍",
	Band.LIGHT: "受伤不轻",
	Band.HEAVY: "伤势沉重",
	Band.DYING: "濒死",
}


## The band of `current` out of `maximum`, by status_msg()'s percent (kee * 100 / max_kee).
static func band(current: int, maximum: int) -> Band:
	if maximum <= 0:
		return Band.UNHURT
	@warning_ignore("integer_division")
	var ratio: int = current * 100 / maximum
	return band_of_ratio(ratio)


static func band_of_ratio(ratio: int) -> Band:
	if ratio > LIGHT_BELOW:
		return Band.UNHURT
	if ratio > HEAVY_BELOW:
		return Band.LIGHT
	if ratio > DYING_BELOW:
		return Band.HEAVY
	return Band.DYING


static func band_color(current: int, maximum: int) -> Color:
	return BAND_COLORS[band(current, maximum)]


## The one word for the one hit, after a blow whose status_msg() ratio is `ratio`.
static func band_word(ratio: int) -> String:
	return TranslationServer.translate(BAND_WORDS[band_of_ratio(ratio)])
