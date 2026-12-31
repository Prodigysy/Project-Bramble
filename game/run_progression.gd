extends RefCounted

const GROVE_LIMIT: int = 12
const WATERWORKS_LIMIT: int = 16
const LEVEL_CAP: int = 20
const BIOME_CAP: int = 99
const FAST_MAPS: int = 9
const MAX_SLOTS: int = 4
const MAX_RANK: int = 3
const LATE_GOALS: Array[int] = [40, 50, 60, 70, 58, 68, 78, 88]


static func goal(level: int) -> int:
	if level < GROVE_LIMIT:
		return 19 + level * 6
	return LATE_GOALS[level - GROVE_LIMIT] if level < LEVEL_CAP else 0


static func biome_limit(depth: int) -> int:
	return mini(BIOME_CAP, LEVEL_CAP + depth + mini(depth, FAST_MAPS))


static func biome_goal(level: int) -> int:
	if level < LEVEL_CAP:
		return goal(level)
	var extra: int = level - LEVEL_CAP
	if extra < FAST_MAPS * 2:
		return 178 + extra * 5
	return 348 + mini(124, 4 * (extra - FAST_MAPS * 2)) if level < BIOME_CAP else 0


static func slots(level: int) -> int:
	if level > WATERWORKS_LIMIT:
		return MAX_SLOTS
	return 3 if level > GROVE_LIMIT else 2


static func rank_limit(level: int) -> int:
	return MAX_RANK if level > GROVE_LIMIT else 2
