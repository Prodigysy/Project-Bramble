extends RefCounted

const HUD = preload("res://game/hud.gd")
const Thorns = HUD.Thorns
const Map = preload("res://game/wake_map.gd")
const Journey = preload("res://game/biome_journey.gd")
const Prep = preload("res://game/biome_preparation.gd")
const Heroes = Prep.Heroes
const Build = Prep.Build
const Skills = Prep.Skills
const Catalog = HUD.Glossary.WakeCatalog
const Portrait = preload("res://game/biome_portrait.gd")
const Sigil = HUD.UpgradeCard.Profile.NodeKind
const Relics = preload("res://game/wake_relics.gd")

var ui: HUD


func _init(view: HUD) -> void:
	ui = view


func branches(prep: Prep) -> void:
	var second: bool = not prep.branches.is_empty()
	var hero: Heroes.Profile = Heroes.profile(prep.hero)
	var hint: String = hero.name + "   ·   Выбери первую ветку. Обе ветки сразу получат III ранг."
	if second:
		hint = hero.name + "   ·   " + Build.BRANCH_NAMES[prep.branches[0]] + "   ·   Вторая ветка определит мутацию."
	var cards: HBoxContainer = ui._draft("Подготовка к походу", hint)
	var options: Array[Build.Branch] = prep.available()
	for id: Build.Branch in options:
		var fusion: Build.Fusion = Build.recipe(prep.branches[0], id) if second else Build.Fusion.NONE
		var card: HUD.UpgradeCard = ui._offer(cards, options.size(), hero.color, "Мутация" if second else "Первая ветка", second)
		card.branch(id, Build.MAX_RANK, fusion, ui._branch_medallion(card.button, id, hero.color), true)
	ui._action(ui.sheet, Prep.BACK, "Назад", 212, false, 44)
	ui._open_options()


func _icon(parent: Control, kind: Skills.Kind, size: int) -> void:
	var icon: TextureRect = TextureRect.new()
	icon.texture = ui._skill_icon(Skills.icon_index(kind, Skills.Growth.MAX_RANK))
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2.ONE * size
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(icon)


func _skill_row(parent: Control, kind: Skills.Kind, selected: bool, manual: bool) -> void:
	var row: HBoxContainer = Thorns.row(parent, 11)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if manual:
		Thorns.cover(row, Vector2(16, 8))
	else:
		row.tooltip_text = Skills.AWAKENED[kind]
		row.mouse_filter = Control.MOUSE_FILTER_STOP
	_icon(row, kind, 42)
	Thorns.label(row, Skills.NAMES[kind], 18, Thorns.JADE if selected else Thorns.IVORY).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if manual:
		Thorns.label(row, "III" if selected else "+", 18, Thorns.JADE if selected else Thorns.BRASS, true)


func kits(prep: Prep) -> void:
	var fusion: Build.Fusion = Build.recipe(prep.branches[0], prep.branches[1])
	var hint: String = "%s   ·   %s   ·   Уровень %d   ·   Выбери четыре пробуждённых навыка" % [Heroes.profile(prep.hero).name, Build.fusion_name(fusion), Skills.Growth.LEVEL_CAP]
	ui._page("Снаряжение", hint, true)
	var row: HBoxContainer = Thorns.row(ui.sheet, 18)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	for i: int in Prep.KITS.size():
		var panel: PanelContainer = Thorns.panel(Vector2(325, 358), Vector2(22, 18))
		row.add_child(panel)
		var stack: VBoxContainer = Thorns.column(panel, 12)
		stack.alignment = BoxContainer.ALIGNMENT_CENTER
		Thorns.label(stack, Prep.KITS[i], 26, Thorns.GOLD, true, true)
		Thorns.rule(stack)
		for kind: Skills.Kind in Prep.kit(i):
			_skill_row(stack, kind, false, false)
		Thorns.rule(stack)
		ui._action(stack, i, "%d    Выбрать" % (i + 1), 242)
	ui._action(ui.sheet, Prep.MANUAL, "Собрать свой набор", 330, true, 55)
	ui._action(ui.sheet, Prep.BACK, "Назад", 212, false, 44)
	ui._open_options()


func manual(prep: Prep, focus: int = 0) -> void:
	ui._page("Свой набор", "Выбрано %d/4   ·   Нажми ещё раз, чтобы снять навык. Наведи курсор для описания." % prep.chosen.size(), true)
	var grid: GridContainer = GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 13)
	grid.add_theme_constant_override("v_separation", 13)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ui.sheet.add_child(grid)
	for skill: Skills.Kind in Skills.Kind.values():
		var selected: bool = skill in prep.chosen
		var button: Button = ui._new_button(skill, "", Thorns.JADE)
		grid.add_child(button)
		button.custom_minimum_size = Vector2(326, 77)
		button.tooltip_text = Skills.AWAKENED[skill]
		button.accessibility_name = Skills.NAMES[skill]
		Thorns.dress(button, HUD.Finish.PRIMARY if selected else HUD.Finish.ROW)
		_skill_row(button, skill, selected, true)
	var accept: Button = ui._action(grid, Prep.ACCEPT, "Дальше   ·   %d/4" % prep.chosen.size(), 326, true, 77)
	accept.disabled = prep.chosen.size() != Skills.SLOT_COUNT
	ui._action(ui.sheet, Prep.BACK, "Назад", 212, false, 44)
	ui._open_options()
	ui.buttons[focus].grab_focus()


func path(route: Journey, fresh: bool, overwrite: bool, saved: bool = true) -> void:
	var hint: String = "Три карты   ·   Две печати на второй   ·   Босс на третьей"
	if route.completed > 0:
		hint = "Пройдено биомов  %d   ·   Выбери следующие три карты или забери награды" % route.completed
	ui._page("Выбери биом", hint, true)
	var row: HBoxContainer = Thorns.row(ui.sheet, 24)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var choices: PackedInt32Array = route.options()
	for i: int in choices.size():
		var id: int = choices[i]
		var panel: PanelContainer = Thorns.panel(Vector2(453, 413), Vector2(18, 15))
		row.add_child(panel)
		var stack: VBoxContainer = Thorns.column(panel, 8)
		stack.alignment = BoxContainer.ALIGNMENT_CENTER
		var boss: Catalog.Kind = (3 * id + 2) as Catalog.Kind
		var art: Portrait = Portrait.new(id)
		stack.add_child(art)
		Thorns.label(stack, Map.TITLES[id], 28, Thorns.IVORY, true, true)
		Thorns.label(stack, "Босс   ·   " + Catalog.NAMES[boss], 19, Map.TINT[id], true, true)
		Thorns.rule(stack)
		var detail: String = [
			"Уходи от прилива. На последней карте выбери один из двух причалов.",
			"Уклоняйся от искр. Остуди стекло или рискни пройти через раскалённый жёлоб.",
			"Не стой в следах звёзд. Поверни небесную сферу, чтобы проявить мост.",
		][id]
		var body: Label = Thorns.label(stack, detail, 18, Thorns.PALE, false, true)
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.custom_minimum_size.y = 68
		art.button = ui._action(stack, i, "%d    Войти" % (i + 1), 264, true, 55)
	var note: String = "Билд сохранён. Продолжить можно из главного меню." if saved else "Запись не удалась. Доступно предыдущее сохранение."
	if fresh:
		note = "Вход заменит текущее сохранение забега." if overwrite else "Вход в биом начнёт новый забег."
	Thorns.label(ui.sheet, note, 18, Thorns.GOLD if (fresh and overwrite) or not saved else Thorns.PALE, false, true)
	ui._action(ui.sheet, Prep.BACK, "Изменить набор" if fresh else "Завершить забег", 296, false, 46)
	ui._open_options()


func mastery(route: Journey, level: int) -> void:
	var cards: HBoxContainer = ui._draft("Уровень %d  ·  Мастерство" % level, "Усиление останется до конца забега, в том числе в следующем биоме.")
	var signs: Array[int] = [Sigil.EDGE, Sigil.HASTE, Sigil.ARMOR]
	var tints: Array[Color] = [Thorns.ROSE, Thorns.JADE, Thorns.GOLD]
	var text: Array[String] = ["Усиливает все атаки и навыки.", "Ускоряет атаки и откат способности героя.", "Снижает урон от всех противников."]
	for i: int in Journey.MASTERIES.size():
		var card: HUD.UpgradeCard = ui._offer(cards, 3, tints[i], "Ранг %d" % (route.ranks[i] + 1))
		card.reward(Journey.MASTERIES[i], text[i] + "\n\n" + route.effect(i, 1).replace(".", ","), signs[i])
	ui._action(ui.sheet, 3, "Улучшить или сменить навык", 407, false, 46)
	ui._open_options()
