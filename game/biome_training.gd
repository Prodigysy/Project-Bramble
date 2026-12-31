extends RefCounted

const Journey = preload("res://game/biome_journey.gd")
const UI = preload("res://game/hud.gd")
const Style = UI.Thorns
const Symbols = UI.UpgradeCard.Sigils
const NodeKind = UI.UpgradeCard.Profile.NodeKind
const SIGNS: Array[int] = [NodeKind.EDGE, NodeKind.HASTE, NodeKind.ARMOR]
const TINTS: Array[Color] = [Style.ROSE, Style.JADE, Style.GOLD]
const OPEN: int = 25
const BACK: int = 26
const CLEAR: int = 27
const APPLY: int = 28
const DECREASE: int = 3
const ADVANCE: int = 6

class Emblem extends Control:
	var path: int
	var tier: int = 0

	func _init(index: int) -> void:
		path = index
		custom_minimum_size.y = 90.0
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var at: Vector2 = size * 0.5
		var tint: Color = TINTS[path]
		var rim: Color = tint.darkened(0.27)
		for side: float in [-1.0, 1.0]:
			Style.Inlay.sprig(self, at + Vector2.RIGHT * side * 47.0, side, 55.0, rim)
		draw_circle(at, 39.0, Color("#100e15"), true, -1.0, true)
		draw_circle(at, 38.0, rim, false, 1.2, true)
		for i: int in 3:
			var start: float = PI * 0.5 + TAU * i / 3.0
			draw_arc(at, 42.0, start + 0.07, start + TAU / 3.0 - 0.07, 32, tint if tier > i else Color(rim, 0.32), 2.0, true)
		Symbols.draw(self, SIGNS[path], at, 1.60, tint)
		draw_set_transform(Vector2.ZERO)


var original: PackedInt32Array
var preview: Journey = Journey.new()
var total: int
var count: Label
var hint: Label
var save: Button
var clear: Button
var emblems: Array[Emblem] = []
var decrease: Array[Button] = []
var increase: Array[Button] = []
var values: Array[Label] = []
var modifiers: Array[Label] = []
var traits: Array[Label] = []
var effects: Array[Label] = []
var milestones: Array[Label] = []
var advance: Array[Button] = []


func _init(route: Journey) -> void:
	original = route.ranks.duplicate()
	preview.ranks = original.duplicate()
	total = route.allocated()


func available() -> int:
	return total - preview.allocated()


func ready() -> bool:
	return available() == 0 and preview.ranks != original


func jump_amount(path: int) -> int:
	for threshold: int in Journey.UNLOCKS:
		if preview.ranks[path] < threshold:
			return mini(available(), threshold - preview.ranks[path])
	return available()


func change(index: int) -> void:
	if index == CLEAR:
		preview.ranks.fill(0)
	elif index >= 0 and index < DECREASE and available() > 0:
		preview.ranks[index] += 1
	elif index >= ADVANCE and index < ADVANCE + Journey.MASTERIES.size():
		var path: int = index - ADVANCE
		preview.ranks[path] += jump_amount(path)
	elif index >= DECREASE and index < ADVANCE and preview.ranks[index - DECREASE] > 0:
		preview.ranks[index - DECREASE] -= 1
	else:
		return
	if count != null:
		refresh()


func open(ui: UI) -> void:
	ui._page("Перераспределение мастерства", "Верни очки с одного пути и вложи в другой. Навыки и мутация сохранятся.", true)
	count = Style.label(ui.sheet, "", 23, Style.GOLD, true, true)
	var row: HBoxContainer = Style.row(ui.sheet, 18)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	for i: int in Journey.MASTERIES.size():
		var panel: PanelContainer = Style.panel(Vector2(333, 374), Vector2(17, 15))
		row.add_child(panel)
		var stack: VBoxContainer = Style.column(panel, 5)
		stack.alignment = BoxContainer.ALIGNMENT_CENTER
		var emblem: Emblem = Emblem.new(i)
		emblems.append(emblem)
		stack.add_child(emblem)
		Style.label(stack, Journey.MASTERIES[i], 25, TINTS[i], true, true)
		modifiers.append(Style.label(stack, "", 17, Style.PALE, false, true))
		var controls: HBoxContainer = Style.row(stack, 7)
		controls.alignment = BoxContainer.ALIGNMENT_CENTER
		var minus: Button = ui._action(controls, DECREASE + i, "−", 86, false, 43)
		minus.accessibility_name = "Снять очко · " + Journey.MASTERIES[i]
		decrease.append(minus)
		var value: Label = Style.label(controls, "", 21, Style.IVORY, true, true)
		value.custom_minimum_size.x = 100.0
		values.append(value)
		var plus: Button = ui._action(controls, i, "+", 86, false, 43)
		plus.accessibility_name = "Добавить очко · " + Journey.MASTERIES[i]
		increase.append(plus)
		Style.rule(stack)
		traits.append(Style.label(stack, "", 20, Style.IVORY, true, true))
		var effect: Label = Style.label(stack, "", 17, Style.PALE, false, true)
		effect.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		effect.custom_minimum_size.y = 68
		effects.append(effect)
		var next: Label = Style.label(stack, "", 16, TINTS[i], false, true)
		next.custom_minimum_size.y = 42.0
		milestones.append(next)
		var step: Button = ui._action(stack, ADVANCE + i, "", 260, false, 42)
		step.add_theme_font_size_override("font_size", 17)
		advance.append(step)
	hint = Style.label(ui.sheet, "", 18, Style.PALE, false, true)
	var actions: HBoxContainer = Style.row(ui.sheet, 14)
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	ui._action(actions, BACK, "Отмена", 200, false, 46)
	clear = ui._action(actions, CLEAR, "Снять все", 217, false, 46)
	save = ui._action(actions, APPLY, "Применить", 250, true, 46)
	refresh()
	ui._open_options()
	for button: Button in decrease:
		if not button.disabled:
			button.grab_focus()
			break


func refresh() -> void:
	var free: int = available()
	count.text = "Свободно очков   %d / %d" % [free, total]
	hint.text = "Клавиши 1–3 добавляют очко. Shift + 1–3 снимают его. Изменения бесплатны."
	hint.add_theme_color_override("font_color", Style.PALE)
	save.disabled = not ready()
	clear.disabled = free == total
	for i: int in Journey.MASTERIES.size():
		var tier: int = preview.grade(i)
		emblems[i].tier = tier
		emblems[i].queue_redraw()
		decrease[i].disabled = preview.ranks[i] == 0
		increase[i].disabled = free == 0
		values[i].text = "Ранг %d" % preview.ranks[i]
		if preview.ranks[i] != original[i]:
			values[i].text = "%d → %d" % [original[i], preview.ranks[i]]
		modifiers[i].text = "%s   %s" % [Journey.STATS[i], preview.modifier(i)]
		traits[i].text = Journey.TRAITS[i] + ["", "  I", "  II", "  III"][tier]
		traits[i].add_theme_color_override("font_color", TINTS[i] if tier > 0 else Style.PALE)
		effects[i].text = preview.trait_text(i, maxi(1, tier))
		effects[i].modulate.a = 1.0 if tier > 0 else 0.75
		if tier == 0:
			milestones[i].text = "Откроется на ранге %d" % Journey.UNLOCKS[0]
		elif tier < Journey.UNLOCKS.size():
			milestones[i].text = "Усиление на ранге %d" % Journey.UNLOCKS[tier]
		else:
			milestones[i].text = "Приём полностью изучен"
		var jump: int = jump_amount(i)
		advance[i].visible = jump > 1
		milestones[i].visible = jump <= 1
		if jump > 1:
			var goal: int = preview.ranks[i] + jump
			var action: String = "Вложить все" if goal not in Journey.UNLOCKS else "До ранга %d" % goal
			advance[i].text = "%s   +%d" % [action, jump]
			advance[i].tooltip_text = "%s. %s" % [milestones[i].text, preview.trait_text(i, mini(tier + 1, Journey.UNLOCKS.size()))]
			advance[i].accessibility_name = Journey.MASTERIES[i] + " · " + advance[i].text
	if free > 0:
		hint.text = "Распредели все свободные очки, чтобы применить изменения."


func save_failed() -> void:
	hint.text = "Не удалось сохранить. Прежние ранги в силе. Повтори попытку или отмени изменения."
	hint.add_theme_color_override("font_color", Style.ROSE)
