extends RefCounted

enum NodeKind { REROLL, BANISH, CHOICE, MAGNET, PULL, HARVEST, VITALITY, ARMOR, STRIDE, EDGE, HASTE, SALVAGE }

const TreeData = preload("res://game/root_tree.gd")
const Atlas = preload("res://game/expedition_atlas.gd")
const Study = preload("res://game/mira_study.gd")
const Bonds = preload("res://game/refuge_bonds.gd")
const FILE: String = "user://altar_roots.cfg"
const VERSION: int = 1
const LIMIT: int = 999999
const NAMES: Array[String] = [
	"Второй шанс", "Изгнание", "Четвёртая грань", "Притяжение", "Быстрый сбор", "Жатва",
	"Живица", "Дубовая кора", "Лёгкий шаг", "Острие", "Передышка", "Запасы",
]
const DESCRIPTIONS: Array[String] = [
	"Меняй предложенные общие навыки. Классовая ветка останется на месте.",
	"Меняй карту на новую. Изгнанный навык не вернётся в этом забеге.",
	"Четвёртая карта на уровнях с общими навыками. На втором всегда три.",
	"Герой притягивает опыт с большего расстояния.",
	"Притянутые осколки опыта летят к герою быстрее.",
	"Захват Алтаря Жатвы идёт быстрее, пока герой в круге.",
	"Герой начинает забег с большим запасом здоровья.",
	"Снижает урон каждого попадания. Удар всегда наносит хотя бы единицу урона.",
	"Увеличивает скорость бега. Дальность рывка сохраняется.",
	"Повышает базовый урон героя и зависящих от него навыков.",
	"Способность на пробеле восстанавливается быстрее.",
	"В разбитых бочках остаётся больше опыта.",
]
const MAX_RANK: Array[int] = [3, 3, 3, 3, 3, 3, 4, 3, 3, 4, 4, 3]
const COST: Array[int] = [5, 6, 12, 4, 4, 6, 8, 12, 8, 10, 8, 4]
const STEPS: Array[int] = [1, 1, 1, 15, 15, 5, 10, 1, 5, 5, 3, 1]

var tree: TreeData = TreeData.new()
var atlas: Atlas = Atlas.new()
var refund: Vector2i = Vector2i.ZERO
var path: String
var resin: int = 0
var hearts: int = 0
var ranks: Array[int] = []
var receipts: PackedStringArray = []
var problem: String = ""
var locked: bool = false
var bonds: Bonds = Bonds.new()
var study: Study.Kind = Study.Kind.NONE


func _init(save_path: String = FILE) -> void:
	path = save_path
	ranks.resize(MAX_RANK.size())
	ranks.fill(0)


static func value_text(kind: int, rank: int) -> String:
	var amount: int = STEPS[kind] * rank
	match kind:
		NodeKind.REROLL, NodeKind.BANISH:
			return "%d за забег" % amount
		NodeKind.CHOICE:
			return ["Три карты", "Уровень 3", "Уровни 3 и 6", "Все общие навыки"][rank]
		NodeKind.VITALITY:
			return "+%d HP" % amount
		NodeKind.ARMOR:
			return "+%d брони" % amount
		NodeKind.SALVAGE:
			return "+%d опыта" % amount
		NodeKind.HASTE:
			return "−%d%%" % amount
		_:
			return "+%d%%" % amount


static func valid_ranks(values: Variant) -> bool:
	if not values is PackedInt32Array or values.size() != MAX_RANK.size():
		return false
	for i: int in MAX_RANK.size():
		if values[i] < 0 or values[i] > MAX_RANK[i]:
			return false
	return true


func load_state() -> void:
	if not FileAccess.file_exists(path):
		return
	var config: ConfigFile = ConfigFile.new()
	locked = true
	problem = "Профиль недоступен. Исходный файл сохранён."
	if config.load(path) != OK:
		return
	if config.get_value("altar", "version", 0) != VERSION:
		problem = "Эту версию профиля нельзя открыть."
		return
	var balance: Variant = config.get_value("altar", "resin", -1)
	var trophies: Variant = config.get_value("altar", "hearts", -1)
	var nodes: Variant = config.get_value("altar", "ranks", PackedInt32Array())
	var recent: Variant = config.get_value("altar", "receipts", PackedStringArray())
	if not balance is int or balance < 0 or balance > LIMIT or not trophies is int or trophies < 0 or trophies > LIMIT:
		return
	if not valid_ranks(nodes) or not recent is PackedStringArray or recent.size() > 32:
		return
	var extras: Bonds = Bonds.new()
	if config.has_section_key("refuge", "bonds") and not extras.restore(config.get_value("refuge", "bonds")):
		return
	var order: Variant = config.get_value("refuge", "study", Study.Kind.NONE)
	study = order as Study.Kind if order is int and order in Study.Kind.values() else Study.Kind.NONE
	var grove: TreeData = TreeData.new()
	var chart: Atlas = Atlas.new()
	if config.has_section_key("altar", "tree") and not grove.restore(config.get_value("altar", "tree")):
		return
	if config.has_section_key("refuge", "atlas") and not chart.restore(config.get_value("refuge", "atlas")):
		return
	tree = grove
	atlas = chart
	bonds = extras
	resin = balance
	hearts = trophies
	ranks.assign(nodes)
	receipts = recent
	refund = Vector2i.ZERO
	if not config.has_section_key("altar", "tree"):
		for i: int in ranks.size():
			for rank: int in ranks[i]:
				refund += Vector2i(COST[i] * (rank + 1), rank if i in [NodeKind.CHOICE, NodeKind.ARMOR, NodeKind.EDGE] else maxi(0, rank - 1))
		resin = mini(LIMIT, resin + refund.x)
		hearts = mini(LIMIT, hearts + refund.y)
		ranks.fill(0)
	locked = false
	problem = ""


func change_node(id: int) -> bool:
	if locked or (id != -1 and not tree.reason(id).is_empty()):
		return false
	var cost: Vector2i = Vector2i.ZERO if id == -1 or id in tree.owned else TreeData.price(id)
	if resin < cost.x or hearts < cost.y:
		return false
	var previous: Dictionary = tree.snapshot()
	if id == -1:
		tree.builds[tree.hero].clear()
	else:
		tree.toggle(id)
	var display: Array[int] = ranks.duplicate()
	display.fill(0)
	for node: int in tree.owned:
		var slot: int = floori(node / 10.0)
		display[slot] = mini(MAX_RANK[slot], display[slot] + 1)
	if _store(resin - cost.x, hearts - cost.y, display, receipts):
		refund = Vector2i.ZERO
		return true
	tree.restore(previous)
	return false


func chart_paths(roll: int, choices: PackedInt32Array) -> bool:
	if locked:
		return false
	if atlas.seed_id > 0:
		return true
	atlas.begin(roll, choices)
	if _store(resin, hearts, ranks, receipts):
		return true
	atlas = Atlas.new()
	return false


func select_study(choice: Study.Kind) -> bool:
	if locked or choice not in Study.Kind.values():
		return false
	var previous: Study.Kind = study
	study = choice
	if _store(resin, hearts, ranks, receipts):
		return true
	study = previous
	return false


func edit_bonds() -> Bonds:
	var draft: Bonds = Bonds.new()
	draft.restore(bonds.snapshot())
	return draft


func save_bonds(draft: Bonds, failed: int = 0, roll: int = 0) -> bool:
	if locked or draft == null or not Bonds.new().restore(draft.snapshot()):
		return false
	var previous: Dictionary = atlas.snapshot()
	atlas.resolve(failed, false, roll)
	if _store(resin, hearts, ranks, receipts, draft):
		return true
	atlas.restore(previous)
	return false


func deposit(receipt: String, reward: Vector2i, region: int = -1, gifts: int = 0, cleared: int = 0) -> bool:
	if locked or receipt.is_empty() or reward.x < 0 or reward.y < 0:
		return false
	if region < -1 or region >= Bonds.GIFTS.size() or gifts < 0 or gifts > 6 or (region == -1 and gifts != 0):
		return false
	if receipt in receipts or (reward == Vector2i.ZERO and region == -1):
		return true
	var draft: Bonds = null
	if region >= 0:
		draft = edit_bonds()
		draft.receive(region, gifts)
	var updated: PackedStringArray = receipts.duplicate()
	updated.append(receipt)
	if updated.size() > 32:
		updated.remove_at(0)
	var previous: Dictionary = atlas.snapshot()
	if region >= 0:
		atlas.resolve(cleared, true)
	if _store(mini(LIMIT, resin + reward.x), mini(LIMIT, hearts + reward.y), ranks, updated, draft):
		return true
	atlas.restore(previous)
	return false


func _store(balance: int, trophies: int, nodes: Array[int], recent: PackedStringArray, draft: Bonds = null) -> bool:
	var config: ConfigFile = ConfigFile.new()
	config.set_value("altar", "tree", tree.snapshot())
	config.set_value("refuge", "atlas", atlas.snapshot())
	config.set_value("altar", "version", VERSION)
	config.set_value("altar", "resin", balance)
	config.set_value("altar", "hearts", trophies)
	config.set_value("altar", "ranks", PackedInt32Array(nodes))
	config.set_value("altar", "receipts", recent)
	config.set_value("refuge", "study", study)
	config.set_value("refuge", "bonds", (draft if draft != null else bonds).snapshot())
	var temp: String = path + ".tmp"
	var result: Error = config.save(temp)
	if result == OK:
		result = DirAccess.rename_absolute(temp, path)
	if result != OK:
		problem = "Не удалось записать профиль. Попробуй ещё раз."
		return false
	resin = balance
	hearts = trophies
	ranks = nodes
	receipts = recent
	if draft != null:
		bonds = draft
	problem = ""
	return true
