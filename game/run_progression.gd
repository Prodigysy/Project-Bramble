extends RefCounted

const GROVE_LIMIT: int = 12
const WATERWORKS_LIMIT: int = 16
const LEVEL_CAP: int = 20
const MAX_SLOTS: int = 4
const MAX_RANK: int = 3
const LATE_GOALS: Array[int] = [40, 50, 60, 70, 58, 68, 78, 88]


static func goal(level: int) -> int:
	if level < GROVE_LIMIT:
		return 19 + level * 6
	return LATE_GOALS[level - GROVE_LIMIT] if level < LEVEL_CAP else 0


static func slots(level: int) -> int:
	if level > WATERWORKS_LIMIT:
		return MAX_SLOTS
	return 3 if level > GROVE_LIMIT else 2


static func rank_limit(level: int) -> int:
	return MAX_RANK if level > GROVE_LIMIT else 2
