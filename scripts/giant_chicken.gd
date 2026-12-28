class_name GiantChicken
extends CharacterBody3D

var holder: Stickman = null
var pickup_cooldown: float = 0.0
var arena_radius: float = 16.0
var _dir: Vector3 = Vector3(1, 0, 0)
var _turn_timer: float = 0.0
var _scream_timer: float = 2.0
var _flap_phase: float = 0.0
var _wing_l: Node3D
var _wing_r: Node3D
var _visual: Node3D


func _ready() -> void:
	_build_chicken_mesh()
	var col := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 0.75
	col.shape = sph
	col.position = Vector3(0, 0.85, 0)
	add_child(col)


func _make_mat(c: Color) -> StandardMaterial3D:
	return MapBuilder.make_mat(c, 0.35, 0.04, Color.BLACK, 0.0, true, 0.03)


func _build_chicken_mesh() -> void:
	_visual = Node3D.new()
	add_child(_visual)

	var white := _make_mat(Color(1.0, 0.98, 0.92))
	var red := _make_mat(Color(0.96, 0.16, 0.18))
	var orange := _make_mat(Color(1.0, 0.62, 0.08))
	var black := _make_mat(Color(0.08, 0.08, 0.12))

	# Plump cartoon chicken body
	var body := MeshInstance3D.new()
	var bs := SphereMesh.new()
	bs.radius = 0.62
	bs.height = 1.05
	body.mesh = bs
	body.scale = Vector3(0.95, 0.9, 1.25)
	body.position = Vector3(0, 0.85, 0)
	body.material_override = white
	_visual.add_child(body)

	# Head + Comb + Beak
	var head := MeshInstance3D.new()
	var hs := SphereMesh.new()
	hs.radius = 0.36
	hs.height = 0.72
	head.mesh = hs
	head.position = Vector3(0, 1.52, -0.45)
	head.material_override = white
	_visual.add_child(head)

	var comb := MeshInstance3D.new()
	var cb := BoxMesh.new()
	cb.size = Vector3(0.14, 0.32, 0.42)
	comb.mesh = cb
	comb.position = Vector3(0, 1.88, -0.42)
	comb.material_override = red
	_visual.add_child(comb)

	var beak := MeshInstance3D.new()
	var bk := CylinderMesh.new()
	bk.top_radius = 0.02
	bk.bottom_radius = 0.14
	bk.height = 0.34
	beak.mesh = bk
	beak.rotation_degrees = Vector3(-90, 0, 0)
	beak.position = Vector3(0, 1.48, -0.92)
	beak.material_override = orange
	_visual.add_child(beak)

	for side in [-1.0, 1.0]:
		var eye := MeshInstance3D.new()
		var es := SphereMesh.new()
		es.radius = 0.075
		es.height = 0.15
		eye.mesh = es
		eye.material_override = black
		eye.position = Vector3(side * 0.22, 1.60, -0.72)
		_visual.add_child(eye)

	# Flapping Wings
	_wing_l = Node3D.new()
	_wing_l.position = Vector3(-0.56, 0.96, 0)
	_visual.add_child(_wing_l)
	var wl := MeshInstance3D.new()
	var wb := BoxMesh.new()
	wb.size = Vector3(0.46, 0.12, 0.56)
	wl.mesh = wb
	wl.position = Vector3(-0.22, 0, 0)
	wl.material_override = white
	_wing_l.add_child(wl)

	_wing_r = Node3D.new()
	_wing_r.position = Vector3(0.56, 0.96, 0)
	_visual.add_child(_wing_r)
	var wr := MeshInstance3D.new()
	wr.mesh = wb
	wr.position = Vector3(0.22, 0, 0)
	wr.material_override = white
	_wing_r.add_child(wr)

	# Label
	var lbl := Label3D.new()
	lbl.text = "GIANT CHICKEN!"
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.position = Vector3(0, 2.35, 0)
	lbl.font_size = 40
	lbl.outline_size = 10
	lbl.modulate = Color(1.0, 0.88, 0.15)
	lbl.pixel_size = 0.007
	add_child(lbl)


func pick_up(by_stickman: Stickman) -> void:
	if pickup_cooldown > 0.0 or holder == by_stickman:
		return
	if holder != null and is_instance_valid(holder):
		holder.holding_chicken = null
	holder = by_stickman
	by_stickman.holding_chicken = self
	pickup_cooldown = 0.45
	AudioManager.play_sfx("chicken", 0.14)


func drop_from_holder(launch_vel: Vector3) -> void:
	holder = null
	pickup_cooldown = 0.65
	velocity = launch_vel
	AudioManager.play_sfx("chicken", 0.18)


func _physics_process(delta: float) -> void:
	_flap_phase += delta * 18.0
	if _wing_l != null and _wing_r != null:
		_wing_l.rotation.z = sin(_flap_phase) * 0.8
		_wing_r.rotation.z = -sin(_flap_phase) * 0.8

	if pickup_cooldown > 0.0:
		pickup_cooldown = maxf(0.0, pickup_cooldown - delta)

	if holder != null and is_instance_valid(holder) and holder.alive:
		global_position = holder.global_position + Vector3(0, 2.35, 0)
		rotation.y = holder.rotation.y
		_scream_timer -= delta
		if _scream_timer <= 0.0:
			_scream_timer = randf_range(2.2, 3.8)
			AudioManager.play_sfx("chicken", 0.16)
		return
	elif holder != null:
		holder = null

	if not is_on_floor():
		velocity.y -= 22.0 * delta

	_turn_timer -= delta
	if _turn_timer <= 0.0 or global_position.length() > arena_radius * 0.82:
		_turn_timer = randf_range(0.7, 1.5)
		if global_position.length() > arena_radius * 0.78:
			_dir = (-global_position).normalized()
			_dir.y = 0.0
		else:
			var ang := randf() * TAU
			_dir = Vector3(cos(ang), 0.0, sin(ang))
		if is_on_floor() and randf() < 0.45:
			velocity.y = 7.8
			AudioManager.play_sfx("chicken", 0.15)

	velocity.x = lerpf(velocity.x, _dir.x * 7.2, 8.0 * delta)
	velocity.z = lerpf(velocity.z, _dir.z * 7.2, 8.0 * delta)
	if _dir.length_squared() > 0.01:
		rotation.y = lerp_angle(rotation.y, atan2(-_dir.x, -_dir.z), 10.0 * delta)

	move_and_slide()

	if global_position.y < -6.0:
		global_position = Vector3(0, 3.0, 0)
		velocity = Vector3.ZERO
