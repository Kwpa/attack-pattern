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
		apply_z_force(collision_point)
		#apply_x_force(delta,collision_point)

func acceleration(collision_point):
	var accel_dir = -global_basis.z
	var torque = vehicle.accel_input * vehicle.engine_power
	var point = Vector3(collision_point.x, collision_point.y * vehicle.wheel_radius, collision_point.z)
	vehicle.apply_force(accel_dir * torque, point - vehicle.global_position)


func get_point_velocity(point : Vector3) -> Vector3:
	return vehicle.linear_velocity + vehicle.angular_velocity.cross(point - vehicle.global_position)


func apply_x_force(delta, collision_point):
	var dir :Vector3 = global_basis.x
	var tire_world_vel := get_point_velocity(global_position)
	var lateral_vel := dir.dot(tire_world_vel)
	print( lateral_vel)
	var grip = vehicle.wheel_grip
	var desired_vel_change : float = -lateral_vel * grip
	var x_force = desired_vel_change + delta
	vehicle.apply_force(dir * x_force, collision_point - vehicle.global_position)
	
	if vehicle.debug:
		DebugDraw3D.draw_arrow(global_position, global_position + (dir * x_force), Color.RED, 0.1, true)


func apply_z_force(collision_point):
	var dir: Vector3 = global_basis.z
	var tire_world_vel = get_point_velocity(global_position)
	var z_force = dir.dot(tire_world_vel) * vehicle.mass
	vehicle.apply_force(-dir * z_force, collision_point - vehicle.global_position)
	var point = Vector3(collision_point.x, collision_point.y * vehicle.wheel_radius, collision_point.z)
	
	if vehicle.debug:
		DebugDraw3D.draw_arrow(point, point + (-dir * z_force * 2), Color.GREEN, 0.1, true)
	
	
	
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
