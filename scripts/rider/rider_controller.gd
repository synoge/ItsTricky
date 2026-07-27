extends CharacterBody3D
## Arcade snowboarder — momentum, carve, big air, boost from style.
## Tuned for early-2000s extreme-sports *feel*, not sim realism.

signal speed_changed(speed_kmh: float)
signal boost_changed(ratio: float)
signal state_changed(state_name: String)
signal style_burst(text: String)

const GRAVITY := 28.0
const AIR_GRAVITY := 16.0 # floatier air (SSX-style hang time)
const BASE_DRIVE := 38.0
const MAX_SPEED := 52.0
const BOOST_MAX_SPEED := 72.0
const STEER_BASE := 2.8
const JUMP_VELOCITY := 14.5
const BOOST_ACCEL := 55.0
const LATERAL_GRIP := 6.5
const MIN_SPEED := 12.0 # never dead-stop on snow
const AUTO_DOWNHILL := 18.0

@export var camera_path: NodePath
@export var mesh_path: NodePath = ^"RiderMesh"

@onready var trick_system: TrickSystem = $TrickSystem
@onready var ground_ray: RayCast3D = $GroundRay
@onready var rail_area: Area3D = $RailDetector

var character: CharacterData
var camera: Camera3D
var mesh: Node3D

var boost_meter: float = 0.5
var is_boosting: bool = false
var wipeout_timer: float = 0.0
var was_on_floor: bool = true
var grind_active: bool = false
var grind_rail: Node3D = null

var _visual_spin: float = 0.0
var _visual_flip: float = 0.0
var _yaw: float = 0.0
var _finished: bool = false
var input_locked: bool = false
var _speed: float = 18.0
var _cam_shake: float = 0.0
var _bank: float = 0.0
var _trail: GPUParticles3D
var _spray: GPUParticles3D
var _jump_charge: float = 0.0


func _ready() -> void:
	character = CharacterData.from_id(GameState.selected_character_id)
	trick_system.setup(character)
	if camera_path != NodePath():
		camera = get_node_or_null(camera_path) as Camera3D
	mesh = get_node_or_null(mesh_path) as Node3D
	_build_rider_look()
	_build_vfx()
	floor_snap_length = 0.55
	floor_max_angle = deg_to_rad(60.0)
	motion_mode = MOTION_MODE_GROUNDED
	up_direction = Vector3.UP
	# Face downhill (-Z)
	_yaw = 0.0
	rotation.y = _yaw
	boost_changed.emit(boost_meter)


func _build_rider_look() -> void:
	if mesh == null:
		return
	for c in mesh.get_children():
		c.queue_free()

	# Board under feet
	var board := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.5, 0.09, 1.9)
	board.mesh = bm
	board.material_override = ArtLibrary.mat_board(character.color)
	board.position = Vector3(0, 0.05, 0)
	board.name = "Board"
	mesh.add_child(board)

	# Full art character card (pipeline asset) as billboard-style quad
	var card_tex: Texture2D = ArtLibrary.character_card(character.id)
	if card_tex:
		var body := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(1.55, 2.25)
		body.mesh = quad
		var mat := StandardMaterial3D.new()
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		mat.alpha_scissor_threshold = 0.15
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_texture = card_tex
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		body.material_override = mat
		body.position = Vector3(0, 1.15, 0)
		body.name = "ArtCard"
		mesh.add_child(body)
	else:
		# Fallback blocky rider
		var suit := StandardMaterial3D.new()
		suit.albedo_color = character.color
		suit.emission_enabled = true
		suit.emission = character.color * 0.3
		var torso := MeshInstance3D.new()
		var tm := BoxMesh.new()
		tm.size = Vector3(0.55, 1.1, 0.38)
		torso.mesh = tm
		torso.material_override = suit
		torso.position = Vector3(0, 1.0, 0)
		mesh.add_child(torso)


func _build_vfx() -> void:
	_spray = GPUParticles3D.new()
	_spray.amount = 48
	_spray.lifetime = 0.45
	_spray.emitting = false
	var spray_mat := ParticleProcessMaterial.new()
	spray_mat.direction = Vector3(0, 0.4, 1)
	spray_mat.spread = 35.0
	spray_mat.initial_velocity_min = 2.0
	spray_mat.initial_velocity_max = 7.0
	spray_mat.gravity = Vector3(0, -4, 0)
	spray_mat.scale_min = 0.05
	spray_mat.scale_max = 0.18
	spray_mat.color = Color(0.95, 0.97, 1.0, 0.85)
	_spray.process_material = spray_mat
	var spray_mesh := SphereMesh.new()
	spray_mesh.radius = 0.08
	spray_mesh.height = 0.16
	_spray.draw_pass_1 = spray_mesh
	add_child(_spray)

	_trail = GPUParticles3D.new()
	_trail.amount = 64
	_trail.lifetime = 0.35
	_trail.emitting = false
	var trail_mat := ParticleProcessMaterial.new()
	trail_mat.direction = Vector3(0, 0, 1)
	trail_mat.spread = 12.0
	trail_mat.initial_velocity_min = 1.0
	trail_mat.initial_velocity_max = 3.0
	trail_mat.gravity = Vector3.ZERO
	trail_mat.scale_min = 0.08
	trail_mat.scale_max = 0.25
	trail_mat.color = character.color if character else Color(1, 0.5, 0.2)
	_trail.process_material = trail_mat
	var trail_mesh := SphereMesh.new()
	trail_mesh.radius = 0.12
	trail_mesh.height = 0.24
	_trail.draw_pass_1 = trail_mesh
	add_child(_trail)


func _physics_process(delta: float) -> void:
	if _finished:
		_speed = move_toward(_speed, 0.0, 25.0 * delta)
		velocity = -global_transform.basis.z * _speed
		velocity.y = 0.0
		move_and_slide()
		_update_camera(delta)
		return

	if input_locked:
		velocity = Vector3.ZERO
		move_and_slide()
		_update_camera(delta)
		return

	if wipeout_timer > 0.0:
		wipeout_timer -= delta
		velocity.y -= GRAVITY * delta
		velocity.x = move_toward(velocity.x, 0.0, 14.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 14.0 * delta)
		if mesh:
			mesh.rotation.x += 8.0 * delta
			mesh.rotation.z += 6.0 * delta
		move_and_slide()
		_update_camera(delta)
		if wipeout_timer <= 0.0 and mesh:
			mesh.rotation = Vector3.ZERO
		return

	var on_floor := is_on_floor() or (ground_ray.is_colliding() and velocity.y <= 2.0)
	# Centralized controls — deadzones handled in Controls autoload
	var steer := Controls.steer()
	var lean := Controls.lean()
	var spin_in := Controls.spin()
	var flip_in := Controls.flip()

	# Air / ground transitions
	if not on_floor and was_on_floor:
		trick_system.enter_air()
		state_changed.emit("air")
	elif on_floor and not was_on_floor:
		_resolve_landing()
		state_changed.emit("ground")

	if not on_floor:
		# Right stick + grabs only matter in air
		var vis: Vector2 = trick_system.process_air(delta, spin_in, flip_in, boost_meter)
		_visual_spin = vis.x
		_visual_flip = vis.y
	else:
		_visual_spin = move_toward(_visual_spin, 0.0, 900.0 * delta)
		_visual_flip = move_toward(_visual_flip, 0.0, 900.0 * delta)

	# Boost — RT or B (same action)
	var want_boost := Controls.boosting() and boost_meter > 0.02
	is_boosting = want_boost
	if is_boosting:
		var drain := 0.22 if on_floor else 0.12
		boost_meter = maxf(0.0, boost_meter - drain * delta)
		boost_changed.emit(boost_meter)
		_cam_shake = maxf(_cam_shake, 0.25)

	# Jump — single press only (no charge double-fire)
	if on_floor and Controls.jump_pressed():
		var jump_pow := JUMP_VELOCITY * character.air_mult
		velocity.y = jump_pow
		_speed += 4.0
		_jump_charge = 0.0
		trick_system.enter_air()
		_cam_shake = 0.3

	# Steering — tighter at speed when carving (lean forward = commit)
	var carve := clampf(1.0 + lean * 0.35, 0.7, 1.4)
	var steer_rate := STEER_BASE * character.edge_mult * carve
	steer_rate *= clampf(_speed / 25.0, 0.55, 1.35)

	if on_floor and not grind_active:
		_yaw -= steer * steer_rate * delta
		rotation.y = _yaw
		_bank = lerpf(_bank, -steer * 0.55, 1.0 - exp(-10.0 * delta))
		if mesh:
			mesh.rotation.z = _bank
			mesh.rotation.x = lean * 0.15 - _jump_charge * 0.2
	elif not on_floor:
		# Air yaw from spin stick (board points for landing)
		_yaw -= spin_in * 3.4 * character.air_mult * delta
		_yaw -= steer * 1.2 * delta
		rotation.y = _yaw

	var forward := Vector3(-sin(_yaw), 0.0, -cos(_yaw)).normalized()

	if grind_active:
		_process_grind(delta, steer)
	elif on_floor:
		# --- Arcade snow drive ---
		var max_spd := MAX_SPEED * character.speed_mult
		if is_boosting:
			max_spd = BOOST_MAX_SPEED * character.speed_mult * character.boost_power_mult

		# Always pull downhill so the mountain plays you forward
		var downhill := Vector3(0, 0, -1)
		var down_align := clampf(forward.dot(downhill), -0.2, 1.0)
		var drive := BASE_DRIVE * character.speed_mult
		drive += AUTO_DOWNHILL * (0.45 + down_align)
		drive += lean * 10.0 # tuck = faster
		if is_boosting:
			drive += BOOST_ACCEL

		_speed = move_toward(_speed, max_spd, drive * delta)
		# Drag if steering hard (carve tax)
		_speed -= absf(steer) * 4.5 * delta
		_speed = maxf(_speed, MIN_SPEED * character.speed_mult)

		var planar := forward * _speed
		# Soft lateral blend so turn feels snappy not ice-slide forever
		var current := Vector3(velocity.x, 0.0, velocity.z)
		var grip := LATERAL_GRIP * character.edge_mult
		planar = current.lerp(planar, 1.0 - exp(-grip * delta))
		velocity.x = planar.x
		velocity.z = planar.z
		if velocity.y < 0.0:
			velocity.y = -1.0

		_spray.emitting = _speed > 20.0 and absf(steer) > 0.25
		_trail.emitting = is_boosting
	else:
		# Air — preserve horizontal speed, floaty gravity, slight boost rocket
		var planar := Vector3(velocity.x, 0.0, velocity.z)
		var target_dir := forward
		planar = planar.lerp(target_dir * maxf(planar.length(), _speed * 0.9), 2.2 * delta)
		if is_boosting:
			planar += forward * 12.0 * delta
			_speed = maxf(_speed, planar.length())
		velocity.x = planar.x
		velocity.z = planar.z
		velocity.y -= AIR_GRAVITY * delta
		_spray.emitting = false
		_trail.emitting = is_boosting

	if not on_floor:
		# slightly less heavy hang-time when boosting
		if is_boosting:
			velocity.y += 4.0 * delta

	move_and_slide()
	was_on_floor = is_on_floor() or (ground_ray.is_colliding() and velocity.y <= 1.0)
	_speed = maxf(_speed, Vector3(velocity.x, 0.0, velocity.z).length() * 0.98)

	if mesh and trick_system.air_state == TrickSystem.AirState.AIR:
		mesh.rotation.y = deg_to_rad(_visual_spin)
		mesh.rotation.x = deg_to_rad(_visual_flip * 0.85)
		mesh.rotation.z = deg_to_rad(_visual_spin * 0.15)

	speed_changed.emit(_speed * 3.6)
	_update_camera(delta)
	_cam_shake = move_toward(_cam_shake, 0.0, delta * 1.8)


func _resolve_landing() -> void:
	# Arcade landings: more forgiving — style game, not sim
	var pitch_err := absf(deg_to_rad(fmod(_visual_flip, 360.0)))
	if pitch_err > PI:
		pitch_err = absf(pitch_err - TAU)
	pitch_err *= 0.45 # forgiveness
	var roll_err := 0.15
	var land: Dictionary = trick_system.land(pitch_err, roll_err, velocity.y)
	if bool(land.get("wipeout", false)):
		wipeout_timer = 0.9
		_speed *= 0.35
		velocity *= 0.35
		boost_meter = maxf(0.0, boost_meter - 0.12)
		boost_changed.emit(boost_meter)
		_cam_shake = 0.6
	else:
		var gain := float(land.get("boost_gain", 0.0))
		# Extra juice so tricks → boost → speed loop is obvious
		gain *= 1.35
		if gain > 0.0:
			boost_meter = clampf(boost_meter + gain, 0.0, 1.0)
			boost_changed.emit(boost_meter)
		var pts := int(land.get("points", 0))
		if pts > 0:
			_speed = minf(_speed + 3.0 + float(pts) * 0.001, BOOST_MAX_SPEED)
			_cam_shake = 0.2
	if mesh:
		mesh.rotation = Vector3.ZERO
	_visual_spin = 0.0
	_visual_flip = 0.0
	_jump_charge = 0.0


func _process_grind(delta: float, steer: float) -> void:
	if grind_rail == null or not is_instance_valid(grind_rail):
		grind_active = false
		return
	var rail_forward := -grind_rail.global_transform.basis.z
	rail_forward.y = 0.0
	if rail_forward.length_squared() < 0.001:
		rail_forward = Vector3(0, 0, -1)
	rail_forward = rail_forward.normalized()
	_speed = maxf(_speed, MAX_SPEED * 0.9)
	if is_boosting:
		_speed = minf(_speed + 20.0 * delta, BOOST_MAX_SPEED)
	velocity = rail_forward * _speed
	velocity.y = 0.0
	global_position.y = grind_rail.global_position.y + 0.7
	_yaw = atan2(-rail_forward.x, -rail_forward.z)
	rotation.y = _yaw
	# Grind score trickle
	boost_meter = clampf(boost_meter + 0.08 * delta * character.boost_gain_mult, 0.0, 1.0)
	boost_changed.emit(boost_meter)
	if mesh:
		mesh.rotation.z = -steer * 0.4
	if absf(steer) > 0.92:
		grind_active = false
		grind_rail = null
		velocity += global_transform.basis.x * steer * 6.0
	if Controls.jump_pressed():
		grind_active = false
		grind_rail = null
		velocity.y = JUMP_VELOCITY * 1.15 * character.air_mult
		trick_system.enter_air()
		_cam_shake = 0.3


func _update_camera(delta: float) -> void:
	if camera == null:
		return
	var speed_factor := clampf(_speed / MAX_SPEED, 0.0, 1.5)
	var back_dist := 6.5 + speed_factor * 2.5
	var height := 2.6 + speed_factor * 0.6
	if trick_system.air_state == TrickSystem.AirState.AIR:
		back_dist += 1.5
		height += 1.2

	var back := Vector3(sin(_yaw), 0.0, cos(_yaw)) * back_dist + Vector3.UP * height
	var target_pos := global_position + back
	if _cam_shake > 0.01:
		target_pos += Vector3(
			randf_range(-1, 1),
			randf_range(-0.5, 0.5),
			randf_range(-1, 1)
		) * _cam_shake * 0.35

	var follow := 8.0 if not is_boosting else 12.0
	camera.global_position = camera.global_position.lerp(target_pos, 1.0 - exp(-follow * delta))

	var look := global_position + Vector3.UP * 1.4 + Vector3(-sin(_yaw), 0, -cos(_yaw)) * 5.0
	if trick_system.air_state == TrickSystem.AirState.AIR:
		look.y += 1.0
	camera.look_at(look, Vector3.UP)

	var target_fov := 68.0
	if is_boosting:
		target_fov = 88.0
	elif trick_system.air_state == TrickSystem.AirState.AIR:
		target_fov = 78.0
	elif _speed > 40.0:
		target_fov = 74.0
	camera.fov = lerpf(camera.fov, target_fov, 1.0 - exp(-5.0 * delta))


func add_boost(amount: float) -> void:
	boost_meter = clampf(boost_meter + amount, 0.0, 1.0)
	boost_changed.emit(boost_meter)


func on_rail_entered(rail: Node3D) -> void:
	if wipeout_timer > 0.0 or _finished or input_locked:
		return
	if not is_on_floor() and velocity.y > 4.0:
		return
	grind_active = true
	grind_rail = rail
	state_changed.emit("grind")


func on_rail_exited(rail: Node3D) -> void:
	if grind_rail == rail:
		grind_active = false
		grind_rail = null


func finish_race() -> void:
	_finished = true
	state_changed.emit("finished")
	_trail.emitting = false
	_spray.emitting = false


func get_trick_score() -> int:
	return trick_system.total_trick_score
