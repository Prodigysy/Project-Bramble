extends RefCounted

const HUD = preload("res://game/hud.gd")
const Thorns = HUD.Thorns
const Map = preload("res://game/wake_map.gd")
const Journey = preload("res://game/biome_journey.gd")
const Prep = preload("res://game/biome_preparation.gd")
const Training = preload("res://game/biome_training.gd")
const Heroes = Prep.Heroes
const Build = Prep.Build
const Skills = Prep.Skills
const Trail = preload("res://game/biome_trail.gd")
const Portrait = preload("res://game/biome_portrait.gd")
const Sigil = HUD.UpgradeCard.Profile.NodeKind
const Relics = preload("res://game/wake_relics.gd")

const Profile = preload("res://game/root_profile.gd")
const AtlasView = preload("res://game/atlas_view.gd")
var atlas_view: AtlasView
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


func path(route: Journey, caption: String, current: bool, can_switch: bool, profile: Profile) -> void:
	ui._page("")
	ui.title.hide()
	atlas_view = AtlasView.new()
	ui.sheet.add_child(atlas_view)
	atlas_view.setup(route, caption, current, can_switch, profile, ui.choice_selected.emit)
	ui._open_options()


func select_site(digit: int) -> bool:
	if not is_instance_valid(atlas_view) or digit < 0 or digit >= atlas_view.options.size():
		return false
	atlas_view.select(digit)
	return true


func confirm(prep: Prep, overwrite: bool) -> void:
	var region: int = prep.route.region
	var fusion: Build.Fusion = Build.recipe(prep.branches[0], prep.branches[1])
	var caption: String = "%s   ·   Ур. %d   ·   %s" % [Heroes.profile(prep.hero).name, Skills.Growth.LEVEL_CAP, Build.fusion_name(fusion)]
	var slot: int = prep.route.atlas.tokens.find(prep.route.token) if prep.route.atlas != null else -1
	ui._page(prep.route.atlas.title(slot) + "  ·  " + Map.TITLES[region] if slot >= 0 else Map.TITLES[region], caption, true)
	var row: HBoxContainer = Thorns.row(ui.sheet, 18)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var left: PanelContainer = Thorns.panel(Vector2(468, 326), Vector2(20, 16))
	row.add_child(left)
	var route: VBoxContainer = Thorns.column(left, 15)
	var art: Portrait = Portrait.new(region)
	route.add_child(art)
	route.add_child(Trail.new(prep.route, region))
	var right: PanelContainer = Thorns.panel(Vector2(360, 326), Vector2(20, 16))
	row.add_child(right)
	var list: VBoxContainer = Thorns.column(right, 15)
	Thorns.label(list, "Навыки   ·   III ранг", 23, Thorns.IVORY, true, true)
	Thorns.rule(list)
	for skill: Skills.Kind in prep.chosen:
		_skill_row(list, skill, true, false)
	var note: String = "Начнётся новый забег. Текущее сохранение забега будет заменено." if overwrite else "Три карты. После победы над боссом ты вернёшься в убежище."
	Thorns.label(ui.sheet, note, 18, Thorns.GOLD if overwrite else Thorns.PALE, false, true)
	art.button = ui._action(ui.sheet, Prep.ACCEPT, "Отправиться", 315, true, 56)
	ui._action(ui.sheet, Prep.BACK, "Изменить набор", 285, false, 46)
	ui._open_options()


func mastery(route: Journey, level: int) -> void:
	var cards: HBoxContainer = ui._draft("Уровень %d  ·  Мастерство" % level, "На 3-м ранге открывается приём. На 7-м и 12-м он становится сильнее.")
	var signs: Array[int] = [Sigil.EDGE, Sigil.HASTE, Sigil.ARMOR]
	var tints: Array[Color] = [Thorns.ROSE, Thorns.JADE, Thorns.GOLD]
	for i: int in Journey.MASTERIES.size():
		var tier: int = route.grade(i, 1)
		var heading: String = Journey.TRAITS[i]
		if tier == 0:
			heading += "  ·  с ранга %d" % Journey.UNLOCKS[0]
		elif tier > route.grade(i):
			heading += "  ·  Новый приём" if tier == 1 else "  ·  Усиление"
		elif tier < Journey.UNLOCKS.size():
			heading += "  ·  %s с ранга %d" % ["II" if tier == 1 else "III", Journey.UNLOCKS[tier]]
		else:
			heading += "  ·  III"
		var card: HUD.UpgradeCard = ui._offer(cards, 3, tints[i], "Ранг %d" % (route.ranks[i] + 1))
		card.mastery(Journey.MASTERIES[i], route.change(i), heading, route.trait_text(i, maxi(1, tier)), tier, signs[i])
	ui._action(ui.sheet, 3, "Улучшить или сменить навык", 407, false, 46)
	ui._open_options()
