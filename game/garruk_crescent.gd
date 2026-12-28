extends MeshInstance3D

const MODEL: Mesh = preload("res://art/heroes/garruk/crescent.res")


func _init() -> void:
	mesh = MODEL
