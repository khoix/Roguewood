extends RefCounted
## W21-9 (E18-C50, Nature's item rules): the year. Every frame is a season, in every
## League, and it comes from the schedule, not from the frames thrown, because a match can
## be won in one frame: with matches counted from 0 across the run, a frame's season is
## (match × 2 + frame in the match) mod 4. So a two-frame match is Spring then Summer, the
## next Autumn then Winter. Leap Year moves it on by one for the rest of the run
## (RunInventory.season_shift). Pure.
const ORDER := ["spring", "summer", "autumn", "winter"]
## The schedule's frames in a match, and the matches that make a year.
const PER_MATCH := 2
const YEAR_MATCHES := 2

## match_index: the run's match, from 0. frame: the frame in it, from 1.
static func at(match_index: int, frame: int, shift: int = 0) -> String:
	return ORDER[posmod(match_index * PER_MATCH + frame - 1 + shift, ORDER.size())]

static func name_of(season: String) -> String:
	return season.capitalize()

## The whole years in a number of finished matches (the Heartwood Ball's age).
static func years(matches: int) -> int:
	return maxi(matches, 0) / YEAR_MATCHES

## The season after this one.
static func after(season: String) -> String:
	return ORDER[(ORDER.find(season) + 1) % ORDER.size()]

## The season a pin's own effects pay the most in (Evergreen): the most Value, then the
## most Mult; the earliest on a tie, and `now` when no effect asks for a season.
static func best(effects: Array, now: String) -> String:
	var out := now
	var most := [0.0, 0.0]
	for season in ORDER:
		var pays := [0.0, 0.0]
		for effect in effects:
			if season in effect.get("condition", {}).get("season", []):
				if effect.op == "add_value": pays[0] += float(effect.amount)
				elif effect.op == "add_mult": pays[1] += float(effect.amount)
		if pays[0] > most[0] or (pays[0] == most[0] and pays[1] > most[1]):
			most = pays
			out = season
	return out

## Whether an item reads the season, so the player is shown it (Evergreen does as well).
static func reads(item: Dictionary) -> bool:
	return bool(item.get("evergreen", false)) or item.get("effects", []).any(func(e): return e.get("condition", {}).has("season"))
