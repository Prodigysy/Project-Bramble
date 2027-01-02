extends RefCounted

enum Kind { NONE, HARVEST, SCOUT, HUNT }

const TITLES: Array[String] = ["Без задания", "Первая жатва", "Полевой сбор", "Сердцевина"]
const TASKS: Array[String] = ["", "Захвати Алтарь Жатвы", "Зачисти два разных района", "Убей шипастого голема"]
const DEADLINES: Array[int] = [0, 55, 125, 140]
const RESIN: Array[int] = [0, 4, 8, 6]

var kind: Kind = Kind.NONE
var passed: bool = false
var finished_at: float = 0.0


static func objective(index: int) -> String:
	var limit: int = DEADLINES[index]
	return "%s до %02d:%02d" % [TASKS[index], floori(limit / 60.0), limit % 60]


func complete(event: Kind, elapsed: float) -> bool:
	if passed or kind == Kind.NONE or event != kind or elapsed >= DEADLINES[kind]:
		return false
	passed = true
	finished_at = elapsed
	return true


func ends_at() -> float:
	return finished_at if passed else float(DEADLINES[kind])


func progress(elapsed: float, districts: int) -> String:
	if kind == Kind.NONE:
		return ""
	if passed:
		return "%s  ·  Смола +%d" % [TITLES[kind], RESIN[kind]]
	if elapsed >= DEADLINES[kind]:
		return "%s  ·  время вышло" % TITLES[kind]
	var count: String = "  %d/2" % districts if kind == Kind.SCOUT else ""
	return "%s%s  ·  %d с" % [TASKS[kind], count, ceili(DEADLINES[kind] - elapsed)]
