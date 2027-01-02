extends RefCounted

const PARENT: Array[int] = [-1,-1, 0,0,1,1, 2,3,4,5]
const SITES: Array = [
	["Северный причал","Соляная гавань","Бухта чаек","Старый маяк","Серый берег","Лунная отмель","Мыс штормов","Риф сирен","Тихий пролив","Соляной форт"],
	["Пепельный горн","Печи стеклодувов","Чёрный тигель","Красная кузня","Плавильня","Огненный разлом","Жерло земли","Город шлака","Стекольный двор","Гора искр"],
	["Своды грозы","Библиотека дождя","Зал шёпотов","Мокрый архив","Синий скрипторий","Затонувший зал","Башня чернил","Крипта книг","Забытый фонд","Хранилище ливня"],
]
const TRAITS: Array[String] = ["Тихая долина","Густой туман","Проклятие","Золотая жила"]
const DETAILS: Array[String] = ["Урон врагов −8%", "Здоровье врагов +12%", "Урон врагов +10%", "Здоровье врагов +20%"]
const RESIN: Array[int] = [0,5,7,10]

var seed_id: int = 0
var page: int = 1
var cleared: int = 0
var sites: PackedInt32Array = []
var tokens: PackedInt32Array = []
var traits: PackedInt32Array = []


func begin(roll: int, choices: PackedInt32Array) -> void:
	seed_id = roll
	cleared = 0
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = roll
	sites.clear()
	tokens.clear()
	traits.clear()
	for i: int in PARENT.size():
		sites.append(choices[i] if i < 2 else dice.randi_range(0, SITES.size() - 1))
		tokens.append(dice.randi_range(1, 2147483646))
		traits.append(_trait(dice, i))


func _trait(dice: RandomNumberGenerator, index: int) -> int:
	var result: int = dice.randi_range(0, TRAITS.size() - 1)
	for offset: int in TRAITS.size():
		var conflict: bool = false
		for other: int in traits.size():
			if other != index and not done(other) and revealed(other) and sites[index] == sites[other] and traits[other] == result:
				conflict = true
				break
		if not conflict:
			break
		result = (result + 1) % TRAITS.size()
	return result


func done(index: int) -> bool:
	return index >= 0 and (cleared & (1 << index)) != 0


func revealed(index: int) -> bool:
	return PARENT[index] < 0 or done(PARENT[index])


func available() -> PackedInt32Array:
	var result: PackedInt32Array = []
	for i: int in sites.size():
		if revealed(i) and not done(i):
			result.append(i)
	return result


func title(index: int) -> String:
	return SITES[sites[index]][index]


func resolve(token: int, victory: bool, roll: int = 0) -> void:
	var index: int = tokens.find(token)
	if index < 0 or index not in available():
		return
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = hash([seed_id, token, roll])
	if victory:
		cleared |= 1 << index
		if available().is_empty():
			page += 1
			var first: int = dice.randi_range(0, SITES.size() - 1)
			begin(dice.randi_range(1, 2147483646), PackedInt32Array([first, (first + 1) % SITES.size()]))
		else:
			for i: int in available():
				if PARENT[i] == index:
					traits[i] = _trait(dice, i)
	else:
		sites[index] = (sites[index] + dice.randi_range(1, SITES.size() - 1)) % SITES.size()
		tokens[index] = dice.randi_range(1, 2147483646)
		traits[index] = _trait(dice, index)


func snapshot() -> Dictionary:
	return {"seed": seed_id, "page": page, "cleared": cleared, "sites": sites.duplicate(), "tokens": tokens.duplicate(), "traits": traits.duplicate()}


func restore(data: Variant) -> bool:
	if not data is Dictionary or not data.get("seed") is int or not data.get("page") is int or not data.get("cleared") is int:
		return false
	if data.seed < 0 or data.page < 1 or data.cleared < 0 or data.cleared >= (1 << PARENT.size()) - 1:
		return false
	var length: int = PARENT.size() if data.seed > 0 else 0
	for key: String in ["sites","tokens","traits"]:
		if not data.get(key) is PackedInt32Array or data[key].size() != length:
			return false
	for i: int in length:
		if data.sites[i] < 0 or data.sites[i] >= SITES.size() or data.tokens[i] <= 0 or data.tokens.find(data.tokens[i]) != i:
			return false
		if data.traits[i] < 0 or data.traits[i] >= TRAITS.size():
			return false
		if data.cleared & (1 << i) and PARENT[i] >= 0 and not data.cleared & (1 << PARENT[i]):
			return false
	seed_id = data.seed
	page = data.page
	cleared = data.cleared
	sites = data.sites
	traits = data.traits
	tokens = data.tokens
	return true
