extends RigidBody3D

var _pid := Pid3D.new(0.0, 0.0, 0.0)


@export var pid_vals = Vector3(0,0,0)
@export var target_speed := 20.0
	

func _physics_process(delta: float) -> void:
	_pid._p = pid_vals.x
	_pid._i = pid_vals.y
	_pid._d = pid_vals.z

	var direction = Vector3(
		Input.get_axis("move_left","move_right"),
		0,
		Input.get_axis("move_forward","move_backward")
	).normalized()

	var target_velocity = direction * target_speed
	var velocity_error = target_velocity - linear_velocity
	var correction_impulse = _pid.update(velocity_error, delta) * 0.001
	apply_central_impulse(correction_impulse) 
