extends Node3D

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("jump"):
		print("rotate")
		$barrow_rb.rotate_z(deg_to_rad(30))
