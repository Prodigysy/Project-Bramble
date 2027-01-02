extends RefCounted

const Journey = preload("res://game/biome_journey.gd")
const Profile = preload("res://game/root_profile.gd")
const Roots = preload("res://game/root_run.gd")
const Bonds = Profile.Bonds
const Map = Journey.Map

var expedition: Journey
var fresh: Journey
var saved: bool = true
var message: String = ""


func arrive(route: Journey, restored: bool) -> void:
	expedition = route
	fresh = null
	saved = restored
	message = ""


func store(roots: Roots, profile: Profile) -> bool:
	var id: int = expedition.region
	var cargo: int = expedition.cargo
	if id >= 0 and expedition.property >= 0:
		roots.reward("territory_%d" % expedition.token, Journey.Atlas.RESIN[expedition.property])
	var loot: Vector2i = roots.earned - roots.banked
	var receipt: String = "cradle" if id < 0 else "biome_%d" % expedition.completed
	if not roots.settle(profile, receipt, id, cargo, expedition.token):
		return false
	expedition.cargo = 0
	if message.is_empty():
		message = "Смола +%d   ·   Сердца +%d" % [loot.x, loot.y]
		if id >= 0:
			message += "\n%s  × %d" % [Bonds.GIFTS[id], cargo]
	return true


func prepare(roll: int, bonds: Bonds) -> Journey:
	if fresh == null:
		fresh = Journey.new()
		if expedition != null:
			fresh.start(roll, expedition.region if expedition.region >= 0 else expedition.skip_first)
		elif bonds.offer_seed > 0:
			fresh.start(bonds.offer_seed, bonds.lost_region)
		else:
			fresh.start(roll)
	return fresh


func lose(route: Journey, roots: Roots, profile: Profile, roll: int) -> String:
	var lost: Vector2i = roots.forfeit()
	var draft: Bonds = profile.edit_bonds()
	draft.reroll(route.region, roll)
	var rerolled: bool = profile.save_bonds(draft, route.token, roll)
	expedition = null
	fresh = Journey.new()
	fresh.start(roll, route.region)
	message = "Карта обновлена. На месте гибели открылся новый путь."
	if not rerolled:
		message += " Не удалось сохранить маршрут."
	var details: String = "Потеряно в биоме   ·   Смола %d   ·   Сердца %d" % [lost.x, lost.y]
	if route.cargo > 0:
		details += "   ·   %s × %d" % [Bonds.GIFTS[route.region], route.cargo]
	route.cargo = 0
	return details
