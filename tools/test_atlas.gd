extends SceneTree

const Haven = preload("res://game/biome_haven.gd")
const Profile = Haven.Profile
const TreeData = Profile.TreeData
const Journey = Haven.Journey
const Atlas = Profile.Atlas
const Run = Haven.Roots
var checks: int = 0
var failed: int = 0


func _initialize() -> void:
	var path: String = "user://atlas_test_%d.cfg" % Time.get_ticks_usec()
	_legacy(path)
	_tree(path)
	_map(path)
	_routes()
	DirAccess.remove_absolute(path)
	print("Atlas checks %d   Failed %d" % [checks, failed])
	quit(int(failed > 0))


func _check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failed += 1
		if failed < 10:
			push_error(label)


func _legacy(path: String) -> void:
	var old: ConfigFile = ConfigFile.new()
	old.set_value("altar", "version", 1)
	old.set_value("altar", "resin", 5000)
	old.set_value("altar", "hearts", 500)
	old.set_value("altar", "ranks", PackedInt32Array(Profile.MAX_RANK))
	_check(old.save(path) == OK, "legacy write")
	var p: Profile = Profile.new(path)
	p.load_state()
	print("Refund ",p.refund)
	_check(p.refund == Vector2i(626,25), "legacy refund")
	_check(p.save_bonds(p.edit_bonds()), "migrated")
	p.load_state()
	_check(not p.locked and p.resin == 5626 and p.hearts == 525 and p.refund == Vector2i.ZERO, "credit once")


func _tree(path: String) -> void:
	var p: Profile = Profile.new(path)
	p.load_state()
	_check(not p.change_node(23), "no shortcut")
	for i: int in TreeData.SIZE:
		if i % 60 == 0:
			p.tree.hero = floori(i / 60.0)
		if i == 60:
			_check(not p.change_node(60), "requires trunk")
			for j: int in range(48,60):
				_check(p.change_node(j), "reuse prior nodes")
		if i == 108:
			_check(not p.change_node(i), "limit")
			_check(p.change_node(-1), "reset")
			for j: int in range(96,108):
				_check(p.change_node(j), "reactivation")
		_check(p.change_node(i), "node %d" % i)
	_check(not p.change_node(96), "keep connected")
	p.load_state()
	_check(p.tree.owned.size() == TreeData.SIZE and p.tree.builds[0].size() == 60, "all nodes")
	var run: Run = Run.new()
	run.start(p, 0)
	_check(run.perks[Run.Perk.REBIRTH] == 1 and run.bonus(Profile.NodeKind.VITALITY) >= 40, "equipped")
	_check(run.incoming(1.0, false) < run.incoming(1.0, false), "first strike")
	run.escaped = true
	var copy: Run = Run.new()
	copy.restore(run.snapshot(),"test")
	_check(copy.perks == run.perks and copy.struck and copy.escaped, "checkpoint")
	var before: Vector2i = Vector2i(p.resin,p.hearts)
	p.tree.hero = 4
	_check(p.change_node(0) and before == Vector2i(p.resin,p.hearts), "shared unlock")
	run.start(p,5)
	_check(run.active.is_empty() and run.bonus(Profile.NodeKind.VITALITY) == 0, "sixth hero independent")


func _map(path: String) -> void:
	var p: Profile = Profile.new(path)
	p.load_state()
	var route: Journey = Journey.new()
	route.start(71)
	_check(p.chart_paths(route.run_seed,route.options()), "create sheet")
	route.atlas = p.atlas
	route.choose(0)
	var restored: Journey = Journey.new()
	_check(restored.restore(route.snapshot(),route.region,20) and restored.map_seed() == route.map_seed() and restored.property == route.property, "same map")
	var haven: Haven = Haven.new()
	var roots: Run = Run.new()
	roots.start(p,5)
	roots.reward("cargo",5,2)
	for i: int in Journey.MAPS:
		route.advance()
	haven.arrive(route,false)
	var before: int = p.resin
	_check(haven.store(roots,p) and haven.store(roots,p), "settle")
	p.load_state()
	_check(p.resin == before + 5 + Atlas.RESIN[route.property] and p.atlas.done(0) and p.atlas.available().size() == 3, "paid once")
	route.atlas = p.atlas
	route.choose(0)
	var snapshot: Dictionary = p.atlas.snapshot()
	roots.reward("lost",25,1)
	before = p.resin
	haven.lose(route,roots,p,89)
	p.load_state()
	_check(p.resin == before and roots.banked == roots.earned, "loss")
	_check(p.atlas.sites[1] != route.region and p.atlas.tokens[1] != route.token and p.atlas.done(0), "reroll")
	_check(p.atlas.tokens[2] == snapshot.tokens[2] and p.atlas.tokens[3] == snapshot.tokens[3], "other routes unchanged")


func _routes() -> void:
	for roll: int in range(1,101):
		var atlas: Atlas = Atlas.new()
		atlas.begin(roll,PackedInt32Array([1,0]))
		for step: int in Atlas.PARENT.size():
			var slots: PackedInt32Array = atlas.available()
			_check(slots.size() >= 1 and slots.size() <= 4, "frontier")
			var seen: Array[Vector2i] = []
			for id: int in slots:
				var key: Vector2i = Vector2i(atlas.sites[id],atlas.traits[id])
				_check(not seen.has(key), "duplicate modifiers")
				seen.append(key)
			var slot: int = slots[(roll+step) % slots.size()]
			atlas.resolve(atlas.tokens[slot],true)
		_check(atlas.page == 2 and atlas.cleared == 0 and atlas.available().size() == 2, "next sheet")
