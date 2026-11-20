extends RayCast3D

@onready var vehicle : RigidBody3D = get_parent().get_parent()

var prev_spring_length := 0.0

func _ready():
	add_exception(vehicle)

func _physics_process(delta):
	
	if is_colliding():
		var collision_point = get_collision_point()
		suspension(delta, collision_point)
		acceleration(collision_point)


func acceleration(collision_point):
	var accel_dir = -global_basis.z
	var torque = vehicle.accel_input * vehicle.engine_power
	var point = Vector3(collision_point.x, collision_point.y * vehicle.wheel_radius, collision_point.z)
	vehicle.apply_force(accel_dir * torque, point - vehicle.global_position)

func suspension(delta, collision_point):
	var susp_dir = global_basis.y
	var raycast_origin = global_position
	var raycast_dest = collision_point
	var distance = raycast_dest.distance_to(raycast_origin)
	
	var contact = collision_point - vehicle.global_position
	var spring_length = clamp(distance - vehicle.wheel_radius, 0, vehicle.suspension_rest_dist)
	var spring_force = vehicle.spring_strength * (vehicle.suspension_rest_dist - spring_length)
	var spring_velocity = (prev_spring_length - spring_length)/delta
	
	var damper_force = vehicle.spring_damper * spring_velocity
	var suspension_force = basis.y * (spring_force + damper_force)
	prev_spring_length = spring_length
	
	var point = Vector3(collision_point.x, collision_point.y * vehicle.wheel_radius, collision_point.z)
	vehicle.apply_force(susp_dir * suspension_force, point - vehicle.global_position)
	
	if vehicle.debug:
		DebugDraw3D.draw_sphere(point, 0.1)
		DebugDraw3D.draw_arrow(global_position, to_global(position + Vector3(-position.x, (suspension_force.y / 4), -position.z)), Color.GREEN, 0.1, true)
		DebugDraw3D.draw_line_hit_offset(global_position, to_global(position + Vector3(-position.x, -1, -position.z)), true, distance, 0.2, Color.RED, Color.RED)
