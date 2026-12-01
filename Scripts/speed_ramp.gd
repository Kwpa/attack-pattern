extends Area3D


@onready var col : CollisionShape3D = $area_force_col
@export var force := 0.1
@export var disabled := false

func _on_body_exited(body: Node3D) -> void:
	if body is CharacterBody3D && disabled == false:
		body.extra_force = Vector3.ZERO
		body.apply_extra_force = false
	

func _on_body_entered(body: Node3D) -> void:
	if body is CharacterBody3D && disabled == false:
		print(global_basis.z)
		body.extra_force = force * -$"..".global_basis.z
		body.apply_extra_force = true 
