@tool
extends Node3D

const FIELD_SHADER: Shader = preload("res://game/models/props/portal_field-v2.gdshader")

var _field_material: ShaderMaterial

@export_range(0.0, 2.0, 0.01) var animation_speed: float = 0.32:
    set(value):
        animation_speed = value
        if _field_material != null:
            _field_material.set_shader_parameter("flow_speed", value)

@export_range(0.0, 1.0, 0.01) var opacity: float = 0.60:
    set(value):
        opacity = value
        if _field_material != null:
            _field_material.set_shader_parameter("opacity", value)

func _ready() -> void:
    _field_material = ShaderMaterial.new()
    _field_material.shader = FIELD_SHADER
    _field_material.set_shader_parameter("flow_speed", animation_speed)
    _field_material.set_shader_parameter("opacity", opacity)
    _apply_material(self)

func _apply_material(node: Node) -> void:
    if node is MeshInstance3D:
        (node as MeshInstance3D).material_override = _field_material
    for child in node.get_children():
        _apply_material(child)
