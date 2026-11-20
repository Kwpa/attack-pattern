extends RigidBody3D

@export var suspension_rest_dist := 0.5
@export var spring_strength := 10.0
@export var spring_damper := 1.0
@export var wheel_radius := 0.33
@export var engine_power := 0

@export var debug := false

var accel_input := 0

func _process(delta):
	accel_input = Input.get_axis("move_forward","move_backward")
