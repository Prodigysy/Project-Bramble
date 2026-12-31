extends RefCounted

const Profile = preload("res://game/root_profile.gd")
const NodeKind = Profile.NodeKind
const Growth = preload("res://game/run_progression.gd")
const Skills = preload("res://game/run_skills.gd")

var id: String = ""
var ranks: Array[int] = []
var rerolls: int = 0
var banishes: int = 0
var excluded: Array[Skills.Kind] = []
var earned: Vector2i = Vector2i.ZERO
var banked: Vector2i = Vector2i.ZERO
var step: int = -1
var lesson: int = 0
var inspired: bool = false
var elite_count: int = 0
var overflow_map: int = 0
var overflow: int = 0
var collected: PackedStringArray = []


func _init() -> void:
	ranks.resize(Profile.MAX_RANK.size())
	ranks.fill(0)


func start(profile: Profile) -> void:
	id = "%d-%d" % [int(Time.get_unix_time_from_system()), Time.get_ticks_usec()]
	earned = Vector2i.ZERO
	banked = Vector2i.ZERO
	elite_count = 0
	overflow_map = 0
	overflow = 0
	collected.clear()
	prepare(profile)


func prepare(profile: Profile) -> void:
	ranks = profile.ranks.duplicate()
	step = profile.bonds.active
	lesson = profile.bonds.lessons[step] if step >= 0 else 0
	inspired = false
	if profile.bonds.inspired and step >= 0:
		var draft: Profile.Bonds = profile.edit_bonds()
		draft.inspired = false
		inspired = profile.save_bonds(draft)
	rerolls = ranks[NodeKind.REROLL]
	banishes = ranks[NodeKind.BANISH]
	excluded.clear()


func bonus(kind: int) -> int:
	return ranks[kind] * Profile.STEPS[kind]


func factor(kind: int) -> float:
	return 1.0 + bonus(kind) * 0.01


func card_count(level: int) -> int:
	var rank: int = ranks[NodeKind.CHOICE]
	if rank == 3 or (rank >= 1 and level == 3) or (rank >= 2 and level == 6):
		return 4
	return 3


func reward(source: String, resin: int, hearts: int = 0) -> void:
	if id.is_empty() or source in collected:
		return
	collected.append(source)
	earned += Vector2i(resin, hearts)


func collect_surplus(map_id: int, level: int, amount: int) -> void:
	if map_id <= 0 or amount <= 0 or id.is_empty():
		return
	if overflow_map != map_id:
		overflow_map = map_id
		overflow = 0
	var cost: int = Growth.resin_cost(level)
	var paid: int = floori(float(overflow) / cost)
	overflow = mini(overflow + amount, cost * Growth.resin_limit(level))
	var units: int = floori(float(overflow) / cost)
	if units > paid:
		earned.x += units - paid


func elite() -> void:
	if elite_count < 5 and not id.is_empty():
		elite_count += 1
		earned.x += 1


func forfeit() -> Vector2i:
	var lost: Vector2i = earned - banked
	earned = banked
	return lost


func settle(profile: Profile, area: String, region: int = -1, gifts: int = 0) -> bool:
	if earned == banked and region < 0:
		return true
	if not profile.deposit(id + "/" + area, earned - banked, region, gifts):
		return false
	banked = earned
	return true


func snapshot() -> Dictionary:
	return {
		"id": id, "ranks": PackedInt32Array(ranks), "rerolls": rerolls, "banishes": banishes,
		"excluded": PackedInt32Array(excluded), "earned": earned, "banked": banked,
		"step": step, "lesson": lesson, "inspired": inspired,
		"collected": collected.duplicate(), "elite_count": elite_count,
		"overflow_map": overflow_map, "overflow": overflow,
	}


func restore(data: Variant, checkpoint_id: String) -> void:
	id = checkpoint_id
	if not data is Dictionary or not Profile.valid_ranks(data.get("ranks")):
		return
	var saved_id: Variant = data.get("id")
	if saved_id is String and not saved_id.is_empty():
		id = saved_id
	ranks.assign(data["ranks"])
	var saved_rerolls: Variant = data.get("rerolls")
	var saved_banishes: Variant = data.get("banishes")
	var saved_excluded: Variant = data.get("excluded")
	if saved_rerolls is int:
		rerolls = clampi(saved_rerolls, 0, ranks[NodeKind.REROLL])
	if saved_banishes is int:
		banishes = clampi(saved_banishes, 0, ranks[NodeKind.BANISH])
	if saved_excluded is PackedInt32Array:
		for kind: int in saved_excluded:
			if excluded.size() >= ranks[NodeKind.BANISH] - banishes:
				break
			if kind in Skills.Kind.values() and kind not in excluded:
				excluded.append(kind as Skills.Kind)
	var move: Variant = data.get("step")
	var grade: Variant = data.get("lesson")
	if move is int and move in Profile.Bonds.Step.values() and grade is int and grade > 0 and grade <= Profile.Bonds.MAX_LESSON:
		step = move
		lesson = grade
		inspired = data.get("inspired", false) == true
	var saved_earned: Variant = data.get("earned")
	var saved_banked: Variant = data.get("banked")
	if saved_earned is Vector2i and saved_banked is Vector2i:
		earned = saved_earned.clampi(0, 100000000)
		banked = saved_banked.clamp(Vector2i.ZERO, earned)
	var saved_sources: Variant = data.get("collected")
	if saved_sources is PackedStringArray:
		collected = saved_sources.duplicate()
	var chapter: Variant = data.get("overflow_map")
	var progress: Variant = data.get("overflow")
	if chapter is int and progress is int:
		overflow_map = maxi(0, chapter)
		overflow = clampi(progress, 0, Growth.resin_cost(overflow_map) * Growth.resin_limit(overflow_map))
	var saved_elites: Variant = data.get("elite_count")
	if saved_elites is int:
		elite_count = clampi(saved_elites, 0, 5)
