extends Node3D
## Alpine Rush — flowing path course with big-air set pieces and SSX-era color.

signal race_complete(result: Dictionary)

@onready var rider: CharacterBody3D = $Rider
@onready var hud: CanvasLayer = $HUD
@onready var start_marker: Marker3D = $StartMarker
@onready var track_root: Node3D = $Track
@onready var world_env: WorldEnvironment = $WorldEnvironment

var elapsed: float = 0.0
var racing: bool = false
var countdown: float = 3.0
var next_checkpoint: int = 0
var checkpoint_count: int = 0
var finished: bool = false
var _last_countdown_shown: int = -1


func _ready() -> void:
	_style_world()
	_build_alpine_rush()
	_wire_checkpoints()
	if rider:
		rider.add_to_group("rider")
		rider.global_position = start_marker.global_position
		rider.rotation.y = start_marker.rotation.y
		if "input_locked" in rider:
			rider.input_locked = true
		if "_yaw" in rider:
			rider.set("_yaw", start_marker.rotation.y)
		if "_speed" in rider:
			rider.set("_speed", 20.0)
		if hud and hud.has_method("bind_rider"):
			hud.bind_rider(rider)
	racing = false
	countdown = 3.0
	_last_countdown_shown = -1


func _style_world() -> void:
	if world_env == null:
		return
	var env := Environment.new()
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.08
	env.glow_enabled = true
	env.glow_intensity = 0.65
	env.glow_bloom = 0.4
	env.glow_hdr_threshold = 0.65
	env.fog_enabled = true
	env.fog_light_color = Color(0.9, 0.4, 0.55)
	env.fog_density = 0.0011
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.4
	env.adjustment_contrast = 1.1
	env.ssao_enabled = true
	env.ssao_radius = 1.4
	env.ssao_intensity = 1.4
	# Painted pipeline sky when available
	ArtLibrary.apply_panorama_sky(env)
	if env.sky == null:
		env.background_mode = Environment.BG_SKY
		var sky := Sky.new()
		var sky_mat := ProceduralSkyMaterial.new()
		sky_mat.sky_top_color = Color(0.12, 0.05, 0.28)
		sky_mat.sky_horizon_color = Color(0.95, 0.35, 0.45)
		sky_mat.ground_bottom_color = Color(0.15, 0.12, 0.2)
		sky_mat.ground_horizon_color = Color(0.55, 0.25, 0.35)
		sky.sky_material = sky_mat
		env.sky = sky
		env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
		env.ambient_light_energy = 0.7
	world_env.environment = env

	var sun := get_node_or_null("Sun") as DirectionalLight3D
	if sun:
		sun.light_color = Color(1.0, 0.72, 0.55)
		sun.light_energy = 1.55
		sun.shadow_enabled = true


func _process(delta: float) -> void:
	if finished:
		return
	if countdown > 0.0:
		countdown -= delta
		var n: int = maxi(ceili(countdown), 0)
		if n != _last_countdown_shown and hud and hud.has_method("show_countdown"):
			_last_countdown_shown = n
			hud.show_countdown(n if countdown > 0.0 else 0)
		if countdown <= 0.0:
			racing = true
			if rider and "input_locked" in rider:
				rider.input_locked = false
			if hud and hud.has_method("show_countdown"):
				hud.show_countdown(0)
			if hud and hud.has_method("flash_message"):
				hud.flash_message("GO BIG OR GO HOME", Color(1.0, 0.4, 0.8), 1.5)
		else:
			if rider:
				rider.velocity = Vector3.ZERO
		return

	if racing:
		elapsed += delta
		if hud and hud.has_method("set_time"):
			hud.set_time(elapsed)

	if Input.is_action_just_pressed("pause"):
		get_tree().paused = not get_tree().paused


func _wire_checkpoints() -> void:
	var cps := get_tree().get_nodes_in_group("checkpoint")
	checkpoint_count = 0
	for n in cps:
		if n is Area3D and n.has_signal("activated"):
			n.activated.connect(_on_checkpoint)
			checkpoint_count += 1
	checkpoint_count = max(checkpoint_count, 1)


func _on_checkpoint(cp: Area3D, body: Node3D) -> void:
	if body != rider or finished or not racing:
		return
	var idx := 0
	var is_finish := false
	if "index" in cp:
		idx = cp.index
	if "is_finish" in cp:
		is_finish = cp.is_finish
	if is_finish:
		if next_checkpoint >= 1 or checkpoint_count <= 1:
			_finish()
		elif hud and hud.has_method("flash_message"):
			hud.flash_message("HIT THE GATES!", Color(1.0, 0.7, 0.3))
		return
	if idx >= next_checkpoint:
		next_checkpoint = idx + 1
		if hud and hud.has_method("flash_message"):
			hud.flash_message("GATE %d" % next_checkpoint, Color(0.4, 1.0, 0.95))
		if rider and rider.has_method("add_boost"):
			rider.add_boost(0.08)


func _finish() -> void:
	finished = true
	racing = false
	if rider and rider.has_method("finish_race"):
		rider.finish_race()
	var trick_score := 0
	if rider and rider.has_method("get_trick_score"):
		trick_score = rider.get_trick_score()
	var result := {
		"time": elapsed,
		"trick_score": trick_score,
		"character": GameState.selected_character_id,
		"track": "Alpine Rush",
	}
	GameState.record_finish(result)
	if hud and hud.has_method("show_results"):
		hud.show_results(result)
	race_complete.emit(result)


func _build_alpine_rush() -> void:
	for c in track_root.get_children():
		c.queue_free()

	# Pipeline materials (generated albedo maps)
	var snow: Material = ArtLibrary.mat_world(&"snow", 3.0)
	var ice: Material = ArtLibrary.mat_world(&"ice", 2.5)
	var hot: Material = ArtLibrary.mat_world(&"neon_pink", 1.5)
	var cyan: Material = ArtLibrary.mat_world(&"neon_cyan", 1.5)
	var rock: Material = ArtLibrary.mat_world(&"rock", 2.0)
	var rail_mat: Material = ArtLibrary.mat_world(&"metal", 1.2)

	# Path points: flowing S-curve mountain (x, y, z) — downhill -Z
	var pts: Array[Vector3] = [
		Vector3(0, 8, 20),
		Vector3(0, 7, 0),
		Vector3(8, 5, -25),
		Vector3(14, 3, -55),
		Vector3(6, 1, -85),
		Vector3(-8, -2, -115),
		Vector3(-14, -6, -150),
		Vector3(-4, -10, -185),
		Vector3(10, -14, -220),
		Vector3(4, -18, -255),
		Vector3(-6, -22, -290),
		Vector3(0, -26, -330),
		Vector3(0, -28, -360),
	]

	start_marker.global_position = pts[0] + Vector3(0, 1.5, 0)
	start_marker.rotation.y = 0.0

	# Continuous track ribbons
	for i in range(pts.size() - 1):
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var mid: Vector3 = (a + b) * 0.5
		var dir: Vector3 = b - a
		var length: float = dir.length()
		var width: float = 22.0 if i % 3 != 2 else 18.0
		_add_snow_slab(mid, dir, width, length + 2.0, snow if i % 2 == 0 else ice)

		# Side banks
		var side := Vector3(-dir.z, 0, dir.x).normalized()
		if side.length_squared() < 0.01:
			side = Vector3.RIGHT
		_add_bank(mid + side * (width * 0.5 + 1.2), dir, length, rock, 1.0)
		_add_bank(mid - side * (width * 0.5 + 1.2), dir, length, rock, -1.0)

	# Set pieces
	_add_kicker(pts[2] + Vector3(0, 0.5, -4), hot, 1.15)
	_add_kicker(pts[5] + Vector3(0, 0.5, -3), cyan, 1.35)
	_add_kicker(pts[8] + Vector3(0, 0.5, -2), hot, 1.5)

	_add_rail(pts[3] + Vector3(-5, 1.2, 0), pts[3] + Vector3(-5, 0.8, -22), rail_mat)
	_add_rail(pts[3] + Vector3(5, 1.2, 0), pts[3] + Vector3(5, 0.8, -22), rail_mat)
	_add_rail(pts[7] + Vector3(0, 1.4, 0), pts[7] + Vector3(0, 1.0, -28), rail_mat)

	_add_halfpipe(pts[6], cyan)

	# Neon gates / checkpoints
	var cp_i := 0
	for gi in [2, 4, 6, 8, 10]:
		_add_gate(pts[gi], cp_i, false, hot if gi % 4 == 0 else cyan)
		cp_i += 1
	_add_gate(pts[pts.size() - 1], cp_i, true, hot)

	# Distant peaks + trees for silhouette
	for t in 40:
		var ang := randf() * TAU
		var rad := 40.0 + randf() * 90.0
		var tz := -randf() * 360.0
		var tx := cos(ang) * rad
		if absf(tx) < 18.0:
			tx = signf(tx if tx != 0.0 else 1.0) * (18.0 + randf() * 20.0)
		_add_tree(Vector3(tx, -8.0 + tz * 0.04, tz))

	for p in 8:
		_add_peak(Vector3(-70 + p * 22.0, -5 + randf() * 10.0, -80 - p * 35.0), rock)

	# Start banner
	_add_banner(pts[0] + Vector3(0, 3, 2), "DROP", cyan)
	_add_banner(pts[pts.size() - 1] + Vector3(0, 3, 0), "FINISH", hot)

	# Accent lights on kickers
	_add_point_light(pts[2] + Vector3(0, 6, -4), Color(1.0, 0.3, 0.6), 18.0)
	_add_point_light(pts[5] + Vector3(0, 6, -3), Color(0.2, 0.9, 1.0), 18.0)
	_add_point_light(pts[8] + Vector3(0, 8, -2), Color(1.0, 0.5, 0.2), 22.0)


func _mat(albedo: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = albedo
	m.roughness = roughness
	m.metallic = metallic
	return m


func _add_snow_slab(mid: Vector3, dir: Vector3, width: float, length: float, mat: Material) -> void:
	var body := StaticBody3D.new()
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(width, 1.4, length)
	mi.mesh = box
	mi.material_override = mat
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = box.size
	col.shape = shape
	body.add_child(mi)
	body.add_child(col)
	body.position = mid - Vector3(0, 0.7, 0)
	# Orient slab along direction
	var yaw := atan2(dir.x, dir.z)
	var pitch := -asin(clampf(dir.normalized().y, -1.0, 1.0))
	body.rotation = Vector3(pitch, yaw, 0.0)
	track_root.add_child(body)


func _add_bank(pos: Vector3, dir: Vector3, length: float, mat: Material, side_sign: float) -> void:
	var body := StaticBody3D.new()
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(2.2, 4.5, length)
	mi.mesh = box
	mi.material_override = mat
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = box.size
	col.shape = shape
	body.add_child(mi)
	body.add_child(col)
	body.position = pos + Vector3(0, 1.2, 0)
	body.rotation.y = atan2(dir.x, dir.z)
	body.rotation.z = side_sign * 0.35
	track_root.add_child(body)


func _add_kicker(pos: Vector3, mat: Material, scale_k: float) -> void:
	var body := StaticBody3D.new()
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(12.0 * scale_k, 3.2 * scale_k, 10.0 * scale_k)
	mi.mesh = box
	mi.material_override = mat
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = box.size
	col.shape = shape
	body.add_child(mi)
	body.add_child(col)
	body.position = pos
	body.rotation.x = -0.55
	track_root.add_child(body)
	# Lip marker
	var lip := MeshInstance3D.new()
	var lb := BoxMesh.new()
	lb.size = Vector3(12.0 * scale_k, 0.35, 0.5)
	lip.mesh = lb
	lip.material_override = mat
	lip.position = pos + Vector3(0, 2.5 * scale_k, -4.0 * scale_k)
	track_root.add_child(lip)


func _add_rail(from: Vector3, to: Vector3, mat: Material) -> void:
	var mid := (from + to) * 0.5
	var dir := to - from
	var length := dir.length()
	var rail := Area3D.new()
	rail.set_script(load("res://scripts/track/rail.gd"))
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.4, 0.35, length)
	mi.mesh = box
	mi.material_override = mat
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.6, 1.4, length)
	col.shape = shape
	rail.add_child(mi)
	rail.add_child(col)
	rail.position = mid
	rail.rotation.y = atan2(dir.x, dir.z)
	rail.collision_layer = 4
	rail.collision_mask = 2
	track_root.add_child(rail)

	for p in 4:
		var pole := MeshInstance3D.new()
		var pb := BoxMesh.new()
		pb.size = Vector3(0.18, 1.4, 0.18)
		pole.mesh = pb
		pole.material_override = mat
		var t := float(p) / 3.0
		pole.position = from.lerp(to, t) + Vector3(0, -0.9, 0)
		track_root.add_child(pole)


func _add_halfpipe(center: Vector3, mat: Material) -> void:
	for side in [-1.0, 1.0]:
		var body := StaticBody3D.new()
		var mi := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(3.0, 12.0, 36.0)
		mi.mesh = box
		mi.material_override = mat
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = box.size
		col.shape = shape
		body.add_child(mi)
		body.add_child(col)
		body.position = center + Vector3(side * 12.0, 3.0, 0)
		body.rotation.z = side * 0.65
		track_root.add_child(body)


func _add_gate(pos: Vector3, index: int, is_finish: bool, mat: Material) -> void:
	var cp := Area3D.new()
	cp.set_script(load("res://scripts/track/checkpoint.gd"))
	cp.set("index", index)
	cp.set("is_finish", is_finish)
	cp.add_to_group("checkpoint")
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(24, 10, 5)
	col.shape = shape
	cp.add_child(col)
	cp.position = pos + Vector3(0, 3, 0)
	track_root.add_child(cp)

	for side in [-1.0, 1.0]:
		var post := MeshInstance3D.new()
		var pb := BoxMesh.new()
		pb.size = Vector3(0.5, 9, 0.5)
		post.mesh = pb
		post.material_override = mat
		post.position = pos + Vector3(side * 11.0, 3.5, 0)
		track_root.add_child(post)
	var bar := MeshInstance3D.new()
	var bb := BoxMesh.new()
	bb.size = Vector3(22.5, 0.45, 0.45)
	bar.mesh = bb
	bar.material_override = mat
	bar.position = pos + Vector3(0, 8.0, 0)
	track_root.add_child(bar)


func _add_banner(pos: Vector3, _text: String, mat: Material) -> void:
	var bar := MeshInstance3D.new()
	var bb := BoxMesh.new()
	bb.size = Vector3(20, 1.2, 0.3)
	bar.mesh = bb
	bar.material_override = mat
	bar.position = pos
	track_root.add_child(bar)


func _add_tree(pos: Vector3) -> void:
	var trunk_m := _mat(Color(0.35, 0.2, 0.12), 0.9, 0.0)
	var leaf_m := _mat(Color(0.08, 0.28, 0.18), 0.85, 0.0)
	var trunk := MeshInstance3D.new()
	var tb := CylinderMesh.new()
	tb.top_radius = 0.2
	tb.bottom_radius = 0.35
	tb.height = 2.2
	trunk.mesh = tb
	trunk.material_override = trunk_m
	trunk.position = pos
	track_root.add_child(trunk)
	var leaves := MeshInstance3D.new()
	var lb := CylinderMesh.new()
	lb.top_radius = 0.05
	lb.bottom_radius = 1.8
	lb.height = 4.0
	leaves.mesh = lb
	leaves.material_override = leaf_m
	leaves.position = pos + Vector3(0, 2.8, 0)
	track_root.add_child(leaves)


func _add_peak(pos: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var p := PrismMesh.new()
	p.size = Vector3(28 + randf() * 20.0, 40 + randf() * 30.0, 28 + randf() * 16.0)
	mi.mesh = p
	mi.material_override = mat
	mi.position = pos
	track_root.add_child(mi)


func _add_point_light(pos: Vector3, color: Color, energy: float) -> void:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = color
	l.light_energy = energy
	l.omni_range = 35.0
	l.shadow_enabled = false
	track_root.add_child(l)
