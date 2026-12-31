extends RefCounted

const Heroes = preload("res://game/heroes.gd")
const Build = preload("res://game/class_build.gd")
const Skills = preload("res://game/run_skills.gd")
const Journey = preload("res://game/biome_journey.gd")
const Kind = Skills.Kind
const KITS: Array[String] = ["После рывка", "Гроза", "Ближний бой"]
const BACK: int = 20
const MANUAL: int = 21
const ACCEPT: int = 22
const FINISH: int = 23
const CHANGE: int = 24

var hero: Heroes.Kind = Heroes.Kind.VESPER
var branches: Array[Build.Branch] = []
var chosen: Array[Kind] = []
var route: Journey = Journey.new()
var manual: bool = false


func available() -> Array[Build.Branch]:
	var options: Array[Build.Branch] = Build.branches(hero)
	for branch: Build.Branch in branches:
		options.erase(branch)
	return options


func toggle(skill: Kind) -> void:
	if skill in chosen:
		chosen.erase(skill)
	elif chosen.size() < Skills.SLOT_COUNT:
		chosen.append(skill)


static func kit(index: int) -> Array[Kind]:
	match index:
		0:
			return [Kind.VOLLEY, Kind.BREAKTHROUGH, Kind.MINE, Kind.GALE]
		1:
			return [Kind.CHAIN, Kind.SPORES, Kind.LEECH, Kind.FROST]
	return [Kind.ORBIT, Kind.MIRROR, Kind.LEECH, Kind.SUNDER]
