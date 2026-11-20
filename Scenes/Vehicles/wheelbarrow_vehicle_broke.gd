extends VehicleBody3D

@export var MAX_STEER = 0.9
@export var ENGINE_POWER = 2000

func _physics_process(delta):
	steering = move_toward(steering, Input.get_axis("move_left", "move_right") * MAX_STEER, delta * 10)
	engine_force = Input.get_axis("move_backward","move_forward")*ENGINE_POWER
	print(engine_force)
