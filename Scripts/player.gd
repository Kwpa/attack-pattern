extends CharacterBody3D

# How fast the player moves in meters per second.
@export var speed = 14
# The downward acceleration when in the air, in meters per second squared.
@export var fall_acceleration = 75
@export var invert_y := false

var target_velocity = Vector3.ZERO

@export var can_player_move: bool = false
var last_dir := Vector3.ZERO
var set_last_dir := false

var extra_force :Vector3
var apply_extra_force := false

@export var push_force := 80.00

@export var debug := false

@export var debug_velocity_ray := false
@export var debug_slope_ray := false

@export var start_ragdoll := false
var ragdoll := false

@export_group("Foot IK")
@export var visual_for_IK: Node3D
@export var ik_leg_left: TwoBoneIK3D
@export var ik_leg_right: TwoBoneIK3D
@export var ray_leg_left_front: RayCast3D
@export var ray_leg_left_back: RayCast3D
@export var ray_leg_right_front: RayCast3D
@export var ray_leg_right_back: RayCast3D
@export var target_leg_left: Marker3D
@export var target_leg_right: Marker3D
@export var ik_is_enabled: bool = false
@export_range(0.0, 1.0, 0.05) var front_ray_weight: float = 0.5
@export_range(-1, 1, 0.01) var pos_y_height_up: float = 0.11  
@export_range(-1, 1, 0.01) var pos_y_height_flat: float = 0.11  
@export_range(-1, 1, 0.01) var pos_y_height_down: float = 0.1  
@export_range(-1, 1, 0.01) var slope_threshold: float = -0.02
@export_range(0, 100, 1.0) var ik_lerp_speed: float = 10.0
@export_range(0, 1, 0.01) var active_ik_influence: float = 1.0
var inactive_ik_influence: float = 0.0
var last_offset_l: float = 0.0
var last_offset_r: float = 0.0


# Foot Rotation
@export_group("Foot rotation")
@export var rotate_foot_active: bool = true
@export var copy_left_foot: SkeletonModifier3D
@export var copy_right_foot: SkeletonModifier3D
@export var copy_rotate_left: Marker3D
@export var copy_rotate_right: Marker3D
@export var ray_foot_left_front: RayCast3D
@export var ray_foot_left_back: RayCast3D
@export var ray_foot_right_front: RayCast3D
@export var ray_foot_right_back: RayCast3D
@export var rotation_speed: float = 10.0
@export var rotation_influence: float = 1.0
@export var left_foot_rotate_offset: Vector3 = Vector3(1, 0, 0)
@export var right_foot_rotate_offset: Vector3 = Vector3(-5, 5, 0)


var cam_starting_rotation : Vector2 = Vector2(0.0,0.0)


func ragdoll_check():
	if start_ragdoll:
		$character_capsule.disabled = true
		axis_lock_linear_x = true
		axis_lock_linear_y = true
		axis_lock_linear_z = true
	else:
		$character_capsule.disabled = false
		axis_lock_linear_x = false
		axis_lock_linear_y = false
		axis_lock_linear_z = false

func _ready():	
	ragdoll_check()
	$pivot/models/ManCharacterAnimations5.custom_init(start_ragdoll)


func add_camera_rotation(cam_rotation : Vector2, delta):
	$outer_gimbal.rotate_object_local(Vector3.UP, cam_rotation.x * 1 * delta)
	cam_rotation = Vector2(cam_rotation.x, -cam_rotation.y) if invert_y else Vector2(cam_rotation.x, cam_rotation.y)
	$outer_gimbal/inner_gimbal.rotate_object_local(Vector3.RIGHT, cam_rotation.y * 1 * delta)


func tween_cam_rotation(degrees : Vector3):
	$outer_gimbal.rotation_degrees = degrees


func set_camera_rotation():
	set_last_dir = true
	var tween = create_tween()
	tween.tween_method(tween_cam_rotation,$outer_gimbal.rotation_degrees, Vector3(0, $pivot.rotation_degrees.y,0), 0.4)
	await tween.finished
	set_last_dir = false


func _physics_process(delta):
	ragdoll_check()
	if start_ragdoll && ragdoll == false:
		$pivot/models/ManCharacterAnimations5.check_for_ragdoll()
		ragdoll = true
	
	
	var direction = Vector3.ZERO

	if set_last_dir == false:
		var cam_rotation := Input.get_vector("cam_rotate_x_left", "cam_rotate_x_right", "cam_rotate_y_up", "cam_rotate_y_down")
		add_camera_rotation(cam_rotation, delta)

	var player_movement := Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	direction = Vector3(player_movement.x, 0, player_movement.y).rotated(Vector3.UP, $outer_gimbal.rotation.y)
	
	if player_movement.length() > 0:		can_player_move = true
	else:
		can_player_move = false

	
	Events.emit_signal("send_direction", direction)
	
	var slope_modify = 0.0
	
	if is_on_floor():
		var normal = get_floor_normal()
		var up = Vector3.UP
		var right = normal.cross(up)
		var slope = right.cross(normal)
		if debug_slope_ray:
			DebugDraw3D.draw_arrow(global_position + Vector3(0,0.3,0), global_position + Vector3(0,0.3,0) + slope * 1.0)
		slope_modify = rad_to_deg(acos(normal.dot(up)))

	if direction != Vector3.ZERO:
		direction = direction.normalized()
		# Setting the basis property will affect the rotation of the node.
		$pivot.basis = Basis.looking_at(direction)
		#DebugDraw3D.draw_arrow($pivot.global_position + Vector3(0,0.3,0), $pivot.global_position + Vector3(0,0.3,0) + $pivot.basis.z * -1.0)
		
		#$pins.basis = Basis.looking_at(direction)
		#$anim_player.speed_scale = 4
	##else:
		#$anim_player.speed_scale = 1
	
	## SLOPE MODIFY
	#$pivot.rotation_degrees.x = slope_modify
		
	# Ground Velocity 
	if is_on_floor():
		target_velocity.x = direction.x * speed
		target_velocity.z = direction.z * speed
		last_dir = direction
	else:
		if last_dir != Vector3.ZERO:
			target_velocity.x = last_dir.x * speed
			target_velocity.z = last_dir.z * speed
			
	# Vertical Velocity
	if not is_on_floor(): # If in the air, fall towards the floor and maintain previous velocity. Literally gravity
		target_velocity.y = target_velocity.y - (fall_acceleration * delta)
	else:
		target_velocity.y = 0.0

	# Moving the Character
	if apply_extra_force:
		target_velocity = velocity.move_toward(speed*extra_force, delta)
	velocity = target_velocity
	if debug_velocity_ray:
		DebugDraw3D.config.geometry_render_layers = 2
		DebugDraw3D.draw_arrow(global_position + Vector3(0,2,0), global_position + Vector3(0,2,0) + velocity*0.02,Color.CYAN,0.2)
	else:
		DebugDraw3D.config.geometry_render_layers = 1
	move_and_slide()
	
	
	# Push things
	for i in get_slide_collision_count():
		var collision = get_slide_collision(i)
		var collider = collision.get_collider()
		# print(collider.name)
		if collider is RigidBody3D:
			collider.apply_central_impulse(-collision.get_normal() * push_force)
		if collider.name == "ramp":
			var c = get_floor_normal()
	
	#$pivot.rotation.x = PI / 6 * velocity.y
	#$pins.rotation.x = PI / 6 * velocity.y 
	#$character_capsule.global_position = $pins/character_pin.global_position
	#$character_capsule.global_rotation = $pins/character_pin.global_rotation
	#$wheelbarrow_capsule.global_position = $pins/wheelbarrow_pin.global_position
	#$wheelbarrow_capsule.global_rotation = $pins/wheelbarrow_pin.global_rotation
	
	handle_leg_ik(delta)
	handle_foot_rotation(delta)
	
	if debug:
		DebugDraw3D.draw_sphere($pins/character_pin.global_position,0.1)
		DebugDraw3D.draw_sphere($pins/wheelbarrow_pin.global_position,0.1)
		
	

func _process(delta) -> void:
	if Input.is_action_just_pressed("reset_view"):
		print("done") 
		set_last_dir = true
		set_camera_rotation()

func handle_leg_ik(delta: float) -> void:
	var should_ik_be_active: bool = is_on_floor() and (ik_is_enabled or !can_player_move)
	ik_leg_left.active = should_ik_be_active
	ik_leg_right.active = should_ik_be_active

	if should_ik_be_active:
		last_offset_l = _process_leg_ik(ray_leg_left_front, ray_leg_left_back, target_leg_left, ik_leg_left, delta)
		last_offset_r = _process_leg_ik(ray_leg_right_front, ray_leg_right_back, target_leg_right, ik_leg_right, delta)
		choose_lowest_gap(delta)

	else:
		visual_for_IK.position.y = lerp(visual_for_IK.position.y, 0.0, 15.0 * delta)
		ik_leg_left.influence = 0.0
		ik_leg_right.influence = 0.0


func choose_lowest_gap(delta: float) -> void:
	var lowest_gap: float = min(last_offset_l, last_offset_r)

	if lowest_gap < 0.0:
		visual_for_IK.position.y = lerp(visual_for_IK.position.y, lowest_gap, 10.0 * delta)
	else:
		visual_for_IK.position.y = lerp(visual_for_IK.position.y, 0.0, 10.0 * delta)


func _process_leg_ik(ray_f: RayCast3D, ray_b: RayCast3D, target_marker: Marker3D, ik: TwoBoneIK3D, delta: float) -> float:
	var is_f_colliding: bool = ray_f.is_colliding()
	var is_b_colliding: bool = ray_b.is_colliding()

	if not (is_f_colliding or is_b_colliding):
		ik.influence = lerpf(ik.influence, inactive_ik_influence, ik_lerp_speed * delta)
		return 0.0

	
	var avg_hit_y: float

	if ray_f.is_colliding() and ray_b.is_colliding():
		var w_f: float = front_ray_weight
		var w_b: float = 1.0 - front_ray_weight

		avg_hit_y = (ray_f.get_collision_point().y * w_f) + (ray_b.get_collision_point().y * w_b)
	elif is_f_colliding:
		avg_hit_y = ray_f.get_collision_point().y
	else:
		avg_hit_y = ray_b.get_collision_point().y

	var height_diff: float = avg_hit_y - global_position.y

	var current_pos_y: float = 0.0

	if height_diff > slope_threshold:
		# 1. Climbing up
		current_pos_y = pos_y_height_up
	elif height_diff < -slope_threshold:
		# 2. Climbing down
		current_pos_y = pos_y_height_down
	else:
		# 3. Walk on flat surface
		current_pos_y = pos_y_height_flat

	target_marker.global_position.y = avg_hit_y + current_pos_y

	ik.influence = lerpf(ik.influence, active_ik_influence, ik_lerp_speed * delta)
	
	return height_diff

func handle_foot_rotation(delta: float) -> void:
	if rotate_foot_active:
		copy_left_foot.active = true
		copy_right_foot.active = true

		var is_idle_or_ik_forced: bool = is_on_floor() and (ik_is_enabled or !can_player_move)

		if is_idle_or_ik_forced:
			# Calculate left foot rotation based on the average of two raycasts
			_process_foot_alignment(delta, ray_foot_left_front, ray_foot_left_back, copy_rotate_left, left_foot_rotate_offset)
			# Calculate right foot rotation based on the average of two raycasts
			_process_foot_alignment(delta, ray_foot_right_front, ray_foot_right_back, copy_rotate_right, right_foot_rotate_offset)

			# Toggle CopyTransformModifier3D influence: 0.0 when running, 1.0 when idle
			_update_influence(delta, rotation_influence)
		else:
			_update_influence(delta, 0.0)
	else:
		copy_left_foot.active = false
		copy_right_foot.active = false


func _update_influence(delta: float, target: float) -> void:
	copy_left_foot.influence = lerpf(copy_left_foot.influence, target, 15.0 * delta)
	copy_right_foot.influence = lerpf(copy_right_foot.influence, target, 15.0 * delta)


# Calculating the rotation of Foot (Target node)
func _process_foot_alignment(delta: float, ray_front: RayCast3D, ray_back: RayCast3D, target_box: Node3D, offset: Vector3) -> void:
	var is_f_colliding: bool = ray_front.is_colliding()
	var is_b_colliding: bool = ray_back.is_colliding()

	if not (is_f_colliding or is_b_colliding):
		return  # If RayCast3D touch nothing, return no value

	# --- 1. Calculate the average value ---
	var final_normal: Vector3
	var final_hit_y: float

	if is_f_colliding and is_b_colliding:
		final_normal = (ray_front.get_collision_normal() + ray_back.get_collision_normal()).normalized()
		final_hit_y = (ray_front.get_collision_point().y + ray_back.get_collision_point().y) / 2.0
	elif is_f_colliding:
		final_normal = ray_front.get_collision_normal().normalized()
		final_hit_y = ray_front.get_collision_point().y
	else:
		final_normal = ray_back.get_collision_normal().normalized()
		final_hit_y = ray_back.get_collision_point().y

	# --- 2. Apply rotation on foot (Target node) ---
	target_box.global_position.y = lerp(target_box.global_position.y, final_hit_y, delta * 20.0)

	var real_foot_forward: Vector3 = -visual_for_IK.global_transform.basis.z.normalized()
	var lateral_right_axis: Vector3 = real_foot_forward.cross(final_normal).normalized()
	if abs(real_foot_forward.dot(final_normal)) > 0.99:
		lateral_right_axis = visual_for_IK.global_transform.basis.x.normalized()

	var final_forward_z: Vector3 = final_normal.cross(lateral_right_axis).normalized()
	var target_basis: Basis = Basis(lateral_right_axis, final_normal, final_forward_z).orthonormalized()

	# --- 3. Rotation offset for foot due to different rig has different offset ---
	var target_quat: Quaternion = target_basis.get_rotation_quaternion()
	var current_quat: Quaternion = target_box.global_transform.basis.orthonormalized().get_rotation_quaternion()
	var smoothed_quat: Quaternion = current_quat.slerp(target_quat, 15.0 * delta)
	var offset_quat: Quaternion = Quaternion.from_euler(Vector3(deg_to_rad(offset.x), deg_to_rad(offset.y), deg_to_rad(offset.z)))

	target_box.global_transform.basis = Basis(smoothed_quat * offset_quat)
