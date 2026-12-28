extends RefCounted

const Heroes = preload("res://game/heroes.gd")
const GarrukVisual = preload("res://game/garruk_3d_visual.gd")
const HeroVisual = preload("res://game/quaternius_hero_visual.gd")
const WitnessVisual = preload("res://game/witness_visual.gd")
const CLIPS: Dictionary[String, String] = {
	"female_idle": "idle", "female_run": "run", "female_punch": "throw",
	"female_runningjump": "dash", "female_death": "death",
}


static func create(parent: Node3D, kind: Heroes.Kind) -> Node3D:
	if kind >= Heroes.Kind.LON:
		var witness: WitnessVisual = WitnessVisual.new()
		parent.add_child(witness)
		witness.setup(kind, true)
		return witness
	if kind == Heroes.Kind.GARRUK:
		var warrior: GarrukVisual = GarrukVisual.new()
		parent.add_child(warrior)
		if warrior.motion != null and warrior.motion.crescent != null:
			warrior.motion.crescent.hide()
		return warrior
	var woman: HeroVisual = HeroVisual.new()
	parent.add_child(woman)
	var name_on_disk: String = "mira" if kind == Heroes.Kind.MIRA else "vesper"
	var path: String = "res://art/heroes/%s/%s.glb" % [name_on_disk, name_on_disk]
	if not woman.load_model(path, CLIPS, 0.81):
		var backup: String = "res://art/prototype/quaternius-women/%s.glb" % name_on_disk.capitalize()
		woman.load_model(backup)
	return woman


static func facing(direction: Vector2) -> float:
	return atan2(-direction.x, -direction.y)
