class_name BossEntity
extends CharacterBody3D

signal boss_damaged(hp: float, max_hp: float)
signal boss_defeated(boss_name: String)

var boss_id: String = "angry_chicken"
var boss_name: String = "Giant Angry Chicken"
var boss_level: int = 1
var max_hp: float = 180.0
var hp: float = 180.0
var alive: bool = true

var _arena_ref: Node = null
var _visual: Node3D
var _body_mat: StandardMaterial3D
var _attack_timer: float = 2.5
var _hit_flash: float = 0.0
var _anim_t: float = 0.0
var _charging: bool = false
var _charge_dir: Vector3 = Vector3.FORWARD
var _charge_time: float = 0.0
var _name_label: Label3D


func setup(b_data: Dictionary, level: int, arena: Node) -> void:
	boss_id = str(b_data["id"])
	boss_name = str(b_data["name"])
	boss_level = maxi(1, level)
	_arena_ref = arena
	max_hp = 140.0 + float(boss_level - 1) * 65.0
	hp = max_hp
	if is_inside_tree():
		_build_boss_visual(b_data)


func _ready() -> void:
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 1.45
	cap.height = 3.8
	col.shape = cap
	col.position = Vector3(0, 1.9, 0)
	add_child(col)
	if _visual == null:
		_build_boss_visual(GameState.get_current_boss())


func _make_mat(c: Color, rough: float = 0.36) -> StandardMaterial3D:
	return MapBuilder.make_mat(c, rough, 0.06, Color.BLACK, 0.0, true, 0.055)


func _build_boss_visual(b_data: Dictionary) -> void:
	if _visual != null:
		_visual.queue_free()
	_visual = Node3D.new()
	add_child(_visual)

	var main_col: Color = b_data.get("color", Color.WHITE)
	var acc_col: Color = b_data.get("accent", Color.RED)
	_body_mat = _make_mat(main_col)
	var acc_mat := _make_mat(acc_col)
	var dark_mat := MapBuilder.make_mat(Color(0.06, 0.06, 0.10), 0.2, 0.05, Color.BLACK, 0.0, false)

	match boss_id:
		"angry_chicken":
			var body := MeshInstance3D.new()
			var bs := SphereMesh.new()
			bs.radius = 1.45
			bs.height = 2.6
			body.mesh = bs
			body.position = Vector3(0, 1.7, 0)
			body.material_override = _body_mat
			_visual.add_child(body)
			var comb := MeshInstance3D.new()
			var cb := BoxMesh.new()
			cb.size = Vector3(0.4, 0.9, 1.1)
			comb.mesh = cb
			comb.position = Vector3(0, 3.2, -0.3)
			comb.material_override = acc_mat
			_visual.add_child(comb)
			var beak := MeshInstance3D.new()
			var bk := CylinderMesh.new()
			bk.top_radius = 0.05
			bk.bottom_radius = 0.42
			bk.height = 0.95
			beak.mesh = bk
			beak.rotation_degrees = Vector3(-90, 0, 0)
			beak.position = Vector3(0, 2.2, -1.65)
			beak.material_override = _make_mat(Color(1.0, 0.65, 0.08))
			_visual.add_child(beak)
		"jungle_ape":
			var belly := MeshInstance3D.new()
			var bs := SphereMesh.new()
			bs.radius = 1.65
			bs.height = 2.8
			belly.mesh = bs
			belly.position = Vector3(0, 1.75, 0)
			belly.material_override = _body_mat
			_visual.add_child(belly)
			var head := MeshInstance3D.new()
			var hs := SphereMesh.new()
			hs.radius = 0.95
			hs.height = 1.8
			head.mesh = hs
			head.position = Vector3(0, 3.3, -0.35)
			head.material_override = _body_mat
			_visual.add_child(head)
			var crown := MeshInstance3D.new()
			var cc := CylinderMesh.new()
			cc.top_radius = 0.55
			cc.bottom_radius = 0.45
			cc.height = 0.45
			crown.mesh = cc
			crown.position = Vector3(0, 4.25, -0.35)
			crown.material_override = acc_mat
			_visual.add_child(crown)
		"toilet_monster":
			var bowl := MeshInstance3D.new()
			var bc := CylinderMesh.new()
			bc.top_radius = 1.45
			bc.bottom_radius = 1.05
			bc.height = 1.8
			bowl.mesh = bc
			bowl.position = Vector3(0, 1.0, 0)
			bowl.material_override = _body_mat
			_visual.add_child(bowl)
			var tank := MeshInstance3D.new()
			var tb := BoxMesh.new()
			tb.size = Vector3(2.2, 2.1, 0.85)
			tank.mesh = tb
			tank.position = Vector3(0, 2.35, 0.95)
			tank.material_override = _body_mat
			_visual.add_child(tank)
			var water := MeshInstance3D.new()
			var wc := CylinderMesh.new()
			wc.top_radius = 1.25
			wc.bottom_radius = 1.25
			wc.height = 0.12
			water.mesh = wc
			water.position = Vector3(0, 1.9, 0)
			water.material_override = acc_mat
			_visual.add_child(water)
		_:
			# Giant Dancing Grandma!
			var dress := MeshInstance3D.new()
			var dc := CylinderMesh.new()
			dc.top_radius = 0.85
			dc.bottom_radius = 1.75
			dc.height = 2.4
			dress.mesh = dc
			dress.position = Vector3(0, 1.2, 0)
			dress.material_override = _body_mat
			_visual.add_child(dress)
			var head := MeshInstance3D.new()
			var hs := SphereMesh.new()
			hs.radius = 0.88
			hs.height = 1.76
			head.mesh = hs
			head.position = Vector3(0, 3.05, 0)
			head.material_override = _make_mat(Color(1.0, 0.9, 0.82))
			_visual.add_child(head)
			var bun := MeshInstance3D.new()
			var bns := SphereMesh.new()
			bns.radius = 0.45
			bns.height = 0.9
			bun.mesh = bns
			bun.position = Vector3(0, 4.0, 0.1)
			bun.material_override = _make_mat(Color(0.88, 0.88, 0.92))
			_visual.add_child(bun)
			var glasses := MeshInstance3D.new()
			var gb := BoxMesh.new()
			gb.size = Vector3(1.15, 0.34, 0.18)
			glasses.mesh = gb
			glasses.position = Vector3(0, 3.1, -0.84)
			glasses.material_override = acc_mat
			_visual.add_child(glasses)

	# Angry Cartoon Eyes on every boss
	for side in [-1.0, 1.0]:
		var eye := MeshInstance3D.new()
		var es := SphereMesh.new()
		es.radius = 0.22
		es.height = 0.44
		eye.mesh = es
		eye.material_override = dark_mat
		eye.position = Vector3(side * 0.48, 2.75, -1.15)
		_visual.add_child(eye)

	_name_label = Label3D.new()
	_name_label.text = "%s (LV.%d)" % [boss_name, boss_level]
	_name_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_name_label.position = Vector3(0, 4.85, 0)
	_name_label.font_size = 48
	_name_label.outline_size = 12
	_name_label.modulate = Color(1.0, 0.35, 0.35)
	_name_label.pixel_size = 0.0085
	add_child(_name_label)


func take_damage(amount: float, attacker: Stickman) -> void:
	if not alive:
		return
	hp = maxf(0.0, hp - amount)
	_hit_flash = 0.18
	boss_damaged.emit(hp, max_hp)
	if attacker != null:
		attacker.score += amount
	if hp <= 0.0:
		alive = false
		AudioManager.play_sfx("explosion", 0.05)
		boss_defeated.emit(boss_name)
		var tw := create_tween()
		tw.tween_property(self, "scale", Vector3(0.05, 0.05, 0.05), 0.55)
		tw.tween_callback(queue_free)


func _physics_process(delta: float) -> void:
	if not alive:
		return
	_anim_t += delta

	if _hit_flash > 0.0:
		_hit_flash -= delta
		if _body_mat != null:
			_body_mat.emission_enabled = _hit_flash > 0.0
			_body_mat.emission = Color(1.0, 0.8, 0.3)
			_body_mat.emission_energy_multiplier = 1.5 if _hit_flash > 0.0 else 0.0

	if not is_on_floor():
		velocity.y -= 24.0 * delta

	var target: Stickman = null
	if _arena_ref != null and _arena_ref.has_method("get_nearest_stickman"):
		target = _arena_ref.get_nearest_stickman(global_position)

	var speed := 4.4 + float(boss_level) * 0.45

	if _charging:
		_charge_time -= delta
		velocity.x = _charge_dir.x * (speed * 2.4)
		velocity.z = _charge_dir.z * (speed * 2.4)
		if _visual != null:
			_visual.rotate_y(delta * 12.0)
		if _charge_time <= 0.0:
			_charging = false
			if _visual != null:
				_visual.rotation.y = 0.0
	else:
		if target != null:
			var to_t := target.global_position - global_position
			to_t.y = 0.0
			if to_t.length() > 1.8:
				var d := to_t.normalized()
				velocity.x = lerpf(velocity.x, d.x * speed, 5.0 * delta)
				velocity.z = lerpf(velocity.z, d.z * speed, 5.0 * delta)
				rotation.y = lerp_angle(rotation.y, atan2(-d.x, -d.z), 6.0 * delta)
		if _visual != null:
			_visual.position.y = absf(sin(_anim_t * 6.0)) * 0.25
			if boss_id == "dancing_grandma":
				_visual.rotation.z = sin(_anim_t * 8.0) * 0.22

	_attack_timer -= delta
	if _attack_timer <= 0.0:
		_attack_timer = maxf(1.8, 3.4 - float(boss_level) * 0.2)
		_perform_special_attack(target)

	move_and_slide()

	# Bump nearby stickmen away if charging or very close
	if _arena_ref != null and _arena_ref.has_method("boss_contact_check"):
		_arena_ref.boss_contact_check(self, _charging)

	# Keep boss inside arena
	if global_position.y < -6.0:
		global_position = Vector3(0, 3.0, 0)
		velocity = Vector3.ZERO


func _perform_special_attack(target: Stickman) -> void:
	if target == null:
		return
	var roll := randi() % 2
	if roll == 0:
		# Wild spinning charge!
		_charging = true
		_charge_time = 1.15
		_charge_dir = (target.global_position - global_position)
		_charge_dir.y = 0.0
		_charge_dir = _charge_dir.normalized() if _charge_dir.length() > 0.1 else Vector3.FORWARD
		AudioManager.play_sfx("chicken" if boss_id == "angry_chicken" else "laugh", 0.12)
	else:
		# Shockwave Jump Slam!
		velocity.y = 9.5
		if _arena_ref != null and _arena_ref.has_method("spawn_boss_shockwave"):
			_arena_ref.spawn_boss_shockwave(global_position, boss_id)
