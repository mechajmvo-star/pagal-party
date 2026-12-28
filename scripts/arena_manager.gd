extends Node3D

const STICKMAN_SCENE: PackedScene = preload("res://scenes/stickman.tscn")

@onready var world_env: WorldEnvironment = $WorldEnvironment
@onready var dir_light: DirectionalLight3D = $DirectionalLight3D
@onready var level_root: Node3D = $LevelRoot
@onready var actors_root: Node3D = $ActorsRoot
@onready var fx_root: Node3D = $FXRoot
@onready var cam_pivot: Node3D = $CameraPivot
@onready var cam: Camera3D = $CameraPivot/Camera3D

# Match state
var mode_id: String = "crazy_race"
var map_id: String = "crazy_city"
var time_left: float = 50.0
var match_active: bool = true
var match_ended: bool = false
var players: Array[Stickman] = []
var human_player: Stickman = null
var level_data: Dictionary = {}
var giant_chicken: GiantChicken = null
var active_boss: BossEntity = null

# Bomb Pass state
var bomb_holder: Stickman = null
var bomb_timer: float = 10.0
var _bomb_tick_accum: float = 0.0

# King of Hill state
var hill_move_timer: float = 7.0
var hill_target_pos: Vector3 = Vector3(0, 2.26, 0)

# Slow-motion replay state
var _slowmo_timer: float = 0.0
var _cam_yaw: float = 0.0
var _cam_pitch: float = -0.34
var _dragging_cam: bool = false
var _last_drag_pos: Vector2 = Vector2.ZERO
var _cam_look_touch_id: int = -1
var _virtual_stick: Vector2 = Vector2.ZERO

# HUD references
var hud_layer: CanvasLayer
var modal_layer: CanvasLayer
var mode_label: Label
var timer_label: Label
var objective_label: Label
var scoreboard_box: VBoxContainer
var banner_label: Label
var boss_bar_panel: PanelContainer
var boss_bar: ProgressBar
var boss_bar_label: Label
var pause_overlay: Control
var results_overlay: Control
var _banner_timer: float = 0.0
var _podium_confetti: Array[Dictionary] = []


func _ready() -> void:
	Engine.time_scale = 1.0
	var m_data: Dictionary = GameState.get_current_mode()
	var map_data: Dictionary = GameState.get_current_map()
	mode_id = str(m_data["id"])
	map_id = str(map_data["id"])
	time_left = float(m_data["duration"])

	MapBuilder.configure_environment(world_env, dir_light, map_id)
	level_data = MapBuilder.build_level(level_root, mode_id, map_id)

	_spawn_contestants(bool(map_data.get("slippery", false)))
	_setup_mode_actors()
	_build_hud()
	_build_pause_overlay()
	_setup_mobile_gamepad()

	AudioManager.play_music("party")
	AudioManager.play_comedy_voice("start", true)
	show_banner("%s - GO!" % str(m_data["name"]).to_upper(), 1.8)


func _exit_tree() -> void:
	Engine.time_scale = 1.0
	PillowfortGamepad.clear_controls()


func _setup_mobile_gamepad() -> void:
	PillowfortGamepad.set_controls({
		"dpad": "wasd",
		"a": {"label": "Jump", "key": "Space"},
		"b": {"label": "Slap", "key": "E"},
		"x": {"label": "Grab", "key": "F"},
		"y": {"label": "Dance", "key": "Q"},
	}, Callable(self, "_on_gamepad_look"))


func _on_gamepad_look(dx: float, dy: float) -> void:
	var sens := 0.0055 * GameState.camera_sensitivity
	_cam_yaw -= dx * sens
	_cam_pitch = clampf(_cam_pitch - dy * sens, -0.78, -0.10)


func get_camera_yaw() -> float:
	return _cam_yaw


func get_virtual_stick() -> Vector2:
	return _virtual_stick


func _spawn_contestants(is_slippery: bool) -> void:
	var spawns: Array = level_data.get("spawn_points", [])
	var count := clampi(GameState.player_count, 2, 8)
	var bot_names := GameState.BOT_NAMES.duplicate()
	bot_names.shuffle()

	for i in range(count):
		var s: Stickman = STICKMAN_SCENE.instantiate()
		actors_root.add_child(s)
		var sp: Vector3 = spawns[i % spawns.size()] if not spawns.is_empty() else Vector3(i * 2.0, 0.5, 0)
		s.global_position = sp
		s.on_ice = is_slippery
		if i == 0:
			human_player = s
			s.setup(
				GameState.player_name,
				true,
				GameState.equipped_costume,
				GameState.equipped_hat,
				GameState.equipped_glasses,
				GameState.equipped_dance,
				self
			)
		else:
			var rand_costume: String = str(GameState.COSTUMES[i % GameState.COSTUMES.size()]["id"])
			var rand_hat: String = str(GameState.HATS[randi() % GameState.HATS.size()]["id"])
			var rand_glasses: String = str(GameState.GLASSES[randi() % GameState.GLASSES.size()]["id"])
			var rand_dance: String = str(GameState.DANCES[randi() % GameState.DANCES.size()]["id"])
			s.setup(bot_names[i % bot_names.size()], false, rand_costume, rand_hat, rand_glasses, rand_dance, self)

		s.slipped_on_banana.connect(_on_stickman_slipped)
		s.knocked_out.connect(_on_stickman_ko)
		players.append(s)


func _setup_mode_actors() -> void:
	match mode_id:
		"bomb_pass":
			_assign_new_bomb()
		"chicken_chase":
			giant_chicken = GiantChicken.new()
			giant_chicken.arena_radius = float(level_data.get("arena_radius", 15.5))
			actors_root.add_child(giant_chicken)
			giant_chicken.global_position = Vector3(0, 1.5, 0)
		"boss_party":
			active_boss = BossEntity.new()
			var b_data: Dictionary = GameState.get_current_boss()
			actors_root.add_child(active_boss)
			active_boss.setup(b_data, GameState.boss_level, self)
			active_boss.global_position = Vector3(0, 0.5, -5.0)
			active_boss.boss_damaged.connect(_on_boss_damaged)
			active_boss.boss_defeated.connect(_on_boss_defeated)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and not match_ended:
		_toggle_pause()
		return

	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.button_index == MOUSE_BUTTON_RIGHT or mb.button_index == MOUSE_BUTTON_LEFT:
			_dragging_cam = mb.pressed
			_last_drag_pos = mb.position
	elif event is InputEventMouseMotion and _dragging_cam:
		var mm: InputEventMouseMotion = event
		var sens := 0.0055 * GameState.camera_sensitivity
		_cam_yaw -= mm.relative.x * sens
		_cam_pitch = clampf(_cam_pitch - mm.relative.y * sens, -0.78, -0.10)
	elif event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event
		var vp_w := get_viewport().get_visible_rect().size.x
		if st.pressed and st.position.x > vp_w * 0.45 and _cam_look_touch_id == -1:
			_cam_look_touch_id = st.index
		elif not st.pressed and st.index == _cam_look_touch_id:
			_cam_look_touch_id = -1
	elif event is InputEventScreenDrag:
		var sd: InputEventScreenDrag = event
		if sd.index == _cam_look_touch_id:
			var sens := 0.006 * GameState.camera_sensitivity
			_cam_yaw -= sd.relative.x * sens
			_cam_pitch = clampf(_cam_pitch - sd.relative.y * sens, -0.78, -0.10)


func _process(delta: float) -> void:
	# Slow-motion timer uses unscaled real time
	var real_dt := delta / maxf(Engine.time_scale, 0.05)
	if _slowmo_timer > 0.0:
		_slowmo_timer -= real_dt
		if _slowmo_timer <= 0.0:
			Engine.time_scale = 1.0

	if _banner_timer > 0.0:
		_banner_timer -= real_dt
		if _banner_timer <= 0.0 and banner_label != null:
			banner_label.visible = false

	_update_camera(real_dt)
	_update_podium_confetti(delta)

	if not match_active or match_ended:
		return

	_update_level_hazards(delta)
	_update_mode_logic(delta)
	_update_hud()


func _update_camera(dt: float) -> void:
	if match_ended:
		# Orbit around victory podium!
		_cam_yaw += dt * 0.35
		cam_pivot.global_position = cam_pivot.global_position.lerp(Vector3(0, 2.2, 0), clampf(dt * 4.0, 0.0, 1.0))
		var offset := Basis(Vector3.UP, _cam_yaw) * Vector3(0, 3.4, 9.2)
		cam.global_position = cam_pivot.global_position + offset
		cam.look_at(cam_pivot.global_position + Vector3(0, 1.2, 0))
		return

	var focus_target: Stickman = human_player
	if focus_target == null or not is_instance_valid(focus_target) or not focus_target.alive:
		for p in players:
			if is_instance_valid(p) and p.alive:
				focus_target = p
				break
	if focus_target == null:
		return

	var desired_pivot := focus_target.global_position + Vector3(0, 1.8, 0)
	cam_pivot.global_position = cam_pivot.global_position.lerp(desired_pivot, clampf(dt * 10.0, 0.0, 1.0))
	var dist := 7.6 if _slowmo_timer > 0.0 else 9.8
	var rot_basis := Basis(Vector3.UP, _cam_yaw) * Basis(Vector3.RIGHT, _cam_pitch)
	var desired_cam_pos := cam_pivot.global_position + rot_basis * Vector3(0, 0, dist)
	cam.global_position = cam.global_position.lerp(desired_cam_pos, clampf(dt * 12.0, 0.0, 1.0))
	cam.look_at(cam_pivot.global_position + Vector3(0, 0.4, 0))


func _update_level_hazards(delta: float) -> void:
	# Spinning sweeper bars
	for bar in level_data.get("spinning_bars", []):
		if not is_instance_valid(bar):
			continue
		bar.rotate_y(delta * 1.9)
		for p in players:
			if not p.alive or p.ragdoll_timer > 0.25:
				continue
			var local_p: Vector3 = bar.to_local(p.global_position)
			if absf(local_p.y) < 1.1 and absf(local_p.z) < 0.7 and absf(local_p.x) < 4.8:
				var push_dir: Vector3 = (p.global_position - bar.global_position).normalized()
				push_dir.y = 0.0
				p.apply_knockback(push_dir * 12.5 + Vector3(0, 6.5, 0), 0.85, null, "hit")
				AudioManager.play_sfx("slap", 0.12)

	# Moving blocks
	var t_sec := Time.get_ticks_msec() / 1000.0
	for mb in level_data.get("moving_blocks", []):
		var node: Node3D = mb["node"]
		if is_instance_valid(node):
			node.position.x = sin(t_sec * float(mb["speed"])) * float(mb["amp"])

	# Jump pads
	for jp in level_data.get("jump_pads", []):
		for p in players:
			if p.alive and p.global_position.distance_to(jp) < 1.45 and p.velocity.y < 8.0:
				p.velocity.y = 16.5
				if p.is_player:
					AudioManager.play_sfx("jump", 0.08)

	# Banana peels
	var peels: Array = level_data.get("banana_peels", [])
	for peel in peels:
		if not is_instance_valid(peel) or not peel.visible:
			continue
		peel.rotate_y(delta * 1.5)
		for p in players:
			if p.alive and p.ragdoll_timer <= 0.0 and p.global_position.distance_to(peel.global_position) < 1.15:
				p.slip_on_banana()
				peel.visible = false
				# Respawn peel after 5 seconds so chaos never stops!
				get_tree().create_timer(5.0).timeout.connect(func() -> void:
					if is_instance_valid(peel):
						peel.visible = true
				)
				break


func _update_mode_logic(delta: float) -> void:
	time_left = maxf(0.0, time_left - delta)

	match mode_id:
		"crazy_race":
			var finish_z: float = float(level_data.get("finish_z", -78.0))
			for p in players:
				if not p.alive:
					continue
				p.score = maxf(p.score, clampf((-p.global_position.z + 6.0) / 84.0 * 100.0, 0.0, 100.0))
				if p.global_position.z <= finish_z and not p.finished_race:
					p.finished_race = true
					p.score = 100.0 + time_left
					_end_match(p)
					return
			if time_left <= 0.0:
				_end_match(_get_highest_scorer())

		"slap_battle":
			var alive_list := _get_alive_players()
			if alive_list.size() <= 1:
				_end_match(alive_list[0] if alive_list.size() == 1 else _get_highest_scorer())
				return
			if time_left <= 0.0:
				_end_match(_get_highest_scorer())

		"bomb_pass":
			var alive_list := _get_alive_players()
			if alive_list.size() <= 1:
				_end_match(alive_list[0] if alive_list.size() == 1 else _get_highest_scorer())
				return
			if bomb_holder == null or not is_instance_valid(bomb_holder) or not bomb_holder.alive:
				_assign_new_bomb()
			else:
				bomb_timer -= delta
				_bomb_tick_accum -= delta
				var tick_interval := clampf(bomb_timer * 0.08, 0.12, 0.65)
				if _bomb_tick_accum <= 0.0:
					_bomb_tick_accum = tick_interval
					AudioManager.play_sfx("tick", 0.06)
				if bomb_timer <= 0.0:
					_explode_bomb_holder()
			if time_left <= 0.0:
				_end_match(_get_highest_scorer())

		"chicken_chase":
			if giant_chicken != null and is_instance_valid(giant_chicken):
				if giant_chicken.holder != null and is_instance_valid(giant_chicken.holder):
					giant_chicken.holder.score += delta * 10.0
				else:
					for p in players:
						if p.alive and p.ragdoll_timer <= 0.0 and p.global_position.distance_to(giant_chicken.global_position) < 1.55:
							giant_chicken.pick_up(p)
							p.show_callout("GOT IT!", 1.0)
							break
			if time_left <= 0.0:
				_end_match(_get_highest_scorer())

		"king_of_hill":
			var hill: Node3D = level_data.get("hill_zone", null)
			if hill != null and is_instance_valid(hill):
				hill_move_timer -= delta
				if hill_move_timer <= 0.0:
					hill_move_timer = 7.5
					var ang := randf() * TAU
					hill_target_pos = Vector3(cos(ang) * 3.0, 2.26, sin(ang) * 3.0)
				hill.position = hill.position.lerp(hill_target_pos, clampf(delta * 2.2, 0.0, 1.0))
				for p in players:
					if p.alive and p.global_position.y > 1.8 and p.global_position.distance_to(hill.global_position) < 4.2:
						p.score += delta * 10.0
			if time_left <= 0.0:
				_end_match(_get_highest_scorer())

		"boss_party":
			if time_left <= 0.0 and active_boss != null and active_boss.alive:
				show_banner("TIME UP! BOSS ESCAPED!", 2.0)
				_end_match(_get_highest_scorer())

	# Update crown on current leader
	var leader := _get_highest_scorer()
	for p in players:
		p.set_leader(p == leader and p.score > 0.0)


func resolve_slap(attacker: Stickman, hit_center: Vector3, fwd: Vector3) -> void:
	var hit_any := false
	for p in players:
		if p == attacker or not p.alive:
			continue
		if p.global_position.distance_to(hit_center) < 2.25:
			var push_dir := (p.global_position - attacker.global_position)
			push_dir.y = 0.0
			push_dir = push_dir.normalized() if push_dir.length() > 0.1 else fwd
			var power := 16.0 if mode_id == "slap_battle" else 12.5
			p.apply_knockback(push_dir * power + Vector3(0, 7.2, 0), 0.75, attacker, "hit")
			var victim_line := "AIYOO!"
			if p.is_player or randf() < 0.45:
				victim_line = AudioManager.play_comedy_voice("slap_victim", p.is_player)
			p.show_callout(victim_line, 1.15)
			_spawn_impact_ring(p.global_position + Vector3(0, 1.1, 0), Color(1.0, 0.85, 0.15))
			hit_any = true
			if attacker.has_bomb and p.bomb_pass_cooldown <= 0.0:
				_transfer_bomb(attacker, p)

	# Hit Boss in Boss Party!
	if active_boss != null and is_instance_valid(active_boss) and active_boss.alive:
		if active_boss.global_position.distance_to(hit_center) < 3.6:
			active_boss.take_damage(16.0, attacker)
			_spawn_impact_ring(active_boss.global_position + Vector3(0, 1.8, 0), Color(1.0, 0.3, 0.25))
			hit_any = true

	if hit_any and attacker.is_player:
		GameState.slaps_landed += 1
		if randf() < 0.55:
			var atk_line := AudioManager.play_comedy_voice("slap_hit")
			attacker.show_callout(atk_line, 1.1)


func try_grab_near(grabber: Stickman) -> void:
	# Grab Giant Chicken first if nearby!
	if giant_chicken != null and is_instance_valid(giant_chicken) and giant_chicken.holder == null:
		if grabber.global_position.distance_to(giant_chicken.global_position) < 2.5:
			giant_chicken.pick_up(grabber)
			return
	var best: Stickman = null
	var best_d := 2.35
	for p in players:
		if p == grabber or not p.alive or p.grabbed_by != null:
			continue
		var d := grabber.global_position.distance_to(p.global_position)
		if d < best_d:
			best_d = d
			best = p
	if best != null:
		grabber.grab_stickman(best)


func check_bomb_touch(holder: Stickman) -> void:
	if mode_id != "bomb_pass" or not holder.has_bomb:
		return
	for p in players:
		if p == holder or not p.alive or p.bomb_pass_cooldown > 0.0:
			continue
		if p.global_position.distance_to(holder.global_position) < 1.35:
			_transfer_bomb(holder, p)
			return


func _assign_new_bomb() -> void:
	var alive_list := _get_alive_players()
	if alive_list.is_empty():
		return
	for p in players:
		p.has_bomb = false
	bomb_holder = alive_list[randi() % alive_list.size()]
	bomb_holder.has_bomb = true
	bomb_holder.bomb_pass_cooldown = 0.6
	bomb_timer = 9.0
	var line := AudioManager.play_comedy_voice("bomb_pass", bomb_holder.is_player)
	bomb_holder.show_callout(line, 1.3)


func _transfer_bomb(from_p: Stickman, to_p: Stickman) -> void:
	from_p.has_bomb = false
	from_p.bomb_pass_cooldown = 0.65
	to_p.has_bomb = true
	to_p.bomb_pass_cooldown = 0.55
	bomb_holder = to_p
	var line := AudioManager.play_comedy_voice("bomb_pass", to_p.is_player or from_p.is_player)
	to_p.show_callout(line, 1.2)
	AudioManager.play_sfx("grab", 0.1)


func _explode_bomb_holder() -> void:
	if bomb_holder == null or not is_instance_valid(bomb_holder):
		return
	var victim := bomb_holder
	victim.has_bomb = false
	bomb_holder = null
	AudioManager.play_sfx("explosion", 0.08)
	var line := AudioManager.play_comedy_voice("explosion", true)
	_spawn_impact_ring(victim.global_position + Vector3(0, 1.0, 0), Color(1.0, 0.35, 0.1), 4.2)
	victim.apply_knockback(Vector3(randf_range(-6, 6), 24.0, randf_range(-6, 6)), 2.5, null, "hit")
	victim.show_callout(line, 1.5)
	_trigger_slowmo("KABOOM! %s OUT!" % victim.display_name)
	# Eliminate after funny sky launch
	get_tree().create_timer(0.65).timeout.connect(func() -> void:
		if is_instance_valid(victim):
			victim.alive = false
			victim.visible = false
		if match_active and not match_ended and mode_id == "bomb_pass":
			var alive_list := _get_alive_players()
			if alive_list.size() > 1:
				_assign_new_bomb()
	)


func _on_stickman_slipped(victim: Stickman) -> void:
	AudioManager.play_sfx("slip", 0.1)
	if victim.is_player or randf() < 0.55:
		var line := AudioManager.play_comedy_voice("slip", victim.is_player)
		victim.show_callout(line, 1.25)


func _on_stickman_ko(victim: Stickman, hitter: Stickman) -> void:
	if not victim.alive or match_ended:
		return
	AudioManager.play_sfx("fall", 0.08)
	if hitter != null and is_instance_valid(hitter) and hitter != victim:
		hitter.kos += 1
		hitter.score += 25.0

	if mode_id == "slap_battle":
		victim.alive = false
		victim.visible = false
		_trigger_slowmo("SLOW-MO KO! %s!" % victim.display_name)
		AudioManager.play_comedy_voice("ko", true)
		if hitter != null and is_instance_valid(hitter):
			hitter.show_callout("BABAL!", 1.3)
	else:
		# Respawn on platform for Race / Chicken / Hill / Boss Party!
		var spawns: Array = level_data.get("spawn_points", [])
		var sp: Vector3 = spawns[randi() % spawns.size()] if not spawns.is_empty() else Vector3(0, 2.0, 0)
		if mode_id == "crazy_race":
			sp = Vector3(0, 2.5, clampf(victim.global_position.z + 6.0, -72.0, 3.0))
		victim.global_position = sp + Vector3(0, 1.5, 0)
		victim.velocity = Vector3.ZERO
		victim.external_vel = Vector3.ZERO
		victim.ragdoll_timer = 0.0
		if victim.is_player:
			var line := AudioManager.play_comedy_voice("ko", true)
			victim.show_callout(line, 1.2)
		else:
			victim.show_callout("HAIT!", 1.0)


func _trigger_slowmo(msg: String) -> void:
	Engine.time_scale = 0.32
	_slowmo_timer = 0.72
	show_banner(msg, 1.5)


func _spawn_impact_ring(pos: Vector3, col: Color, max_scale: float = 2.2) -> void:
	var mi := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 0.74
	tor.outer_radius = 0.88
	mi.mesh = tor
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(col.r, col.g, col.b, 0.92)
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 1.4
	mi.material_override = mat
	mi.scale = Vector3(0.4, 0.25, 0.4)
	fx_root.add_child(mi)
	mi.global_position = pos
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3(max_scale, 0.2, max_scale), 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.28)
	tw.chain().tween_callback(mi.queue_free)


func spawn_boss_shockwave(pos: Vector3, _boss_id: String) -> void:
	AudioManager.play_sfx("explosion", 0.15)
	_spawn_impact_ring(pos + Vector3(0, 0.3, 0), Color(1.0, 0.25, 0.55), 7.5)
	for p in players:
		if p.alive and p.global_position.distance_to(pos) < 6.8:
			var d := (p.global_position - pos)
			d.y = 0.0
			d = d.normalized() if d.length() > 0.1 else Vector3.FORWARD
			p.apply_knockback(d * 14.5 + Vector3(0, 9.0, 0), 0.9, null, "hit")


func boss_contact_check(boss: BossEntity, is_charging: bool) -> void:
	for p in players:
		if p.alive and p.ragdoll_timer <= 0.1 and p.global_position.distance_to(boss.global_position) < 2.2:
			var d := (p.global_position - boss.global_position)
			d.y = 0.0
			d = d.normalized() if d.length() > 0.1 else Vector3.FORWARD
			var force := 16.5 if is_charging else 9.0
			p.apply_knockback(d * force + Vector3(0, 7.0, 0), 0.75, null, "hit")
			AudioManager.play_sfx("slap", 0.1)


func get_nearest_stickman(pos: Vector3) -> Stickman:
	var best: Stickman = null
	var best_d := 999.0
	for p in players:
		if p.alive:
			var d := p.global_position.distance_to(pos)
			if d < best_d:
				best_d = d
				best = p
	return best


func get_ai_goal(bot: Stickman) -> Dictionary:
	var goal := {"target": Vector3.ZERO, "slap": false, "grab": false, "jump": false}
	match mode_id:
		"crazy_race":
			var tgt := Vector3(clampf(bot.global_position.x + randf_range(-2.2, 2.2), -4.5, 4.5), 0, bot.global_position.z - 12.0)
			goal["target"] = tgt
			goal["jump"] = randf() < 0.22
			var near := _get_nearest_rival(bot, 2.2)
			if near != null:
				goal["slap"] = randf() < 0.4
		"slap_battle":
			var near := _get_nearest_rival(bot, 25.0)
			if near != null:
				goal["target"] = near.global_position
				if bot.global_position.distance_to(near.global_position) < 2.4:
					goal["slap"] = true
					goal["grab"] = randf() < 0.25
			if bot.global_position.length() > 10.5:
				goal["target"] = Vector3.ZERO
		"bomb_pass":
			if bot.has_bomb:
				var near := _get_nearest_rival(bot, 30.0)
				if near != null:
					goal["target"] = near.global_position
					if bot.global_position.distance_to(near.global_position) < 2.2:
						goal["slap"] = true
			elif bomb_holder != null and is_instance_valid(bomb_holder):
				var away := (bot.global_position - bomb_holder.global_position)
				away.y = 0.0
				away = away.normalized() if away.length() > 0.1 else Vector3.RIGHT
				var dest := bot.global_position + away * 7.0
				if dest.length() > 13.0:
					dest = -dest.normalized() * 6.0
				goal["target"] = dest
		"chicken_chase":
			if bot.holding_chicken != null:
				# Run away from nearest rival!
				var near := _get_nearest_rival(bot, 20.0)
				if near != null:
					var away := (bot.global_position - near.global_position).normalized()
					var dest := bot.global_position + away * 8.0
					if dest.length() > 13.0:
						dest = Vector3.ZERO
					goal["target"] = dest
			elif giant_chicken != null and is_instance_valid(giant_chicken):
				goal["target"] = giant_chicken.global_position
				if giant_chicken.holder != null and bot.global_position.distance_to(giant_chicken.holder.global_position) < 2.4:
					goal["slap"] = true
		"king_of_hill":
			var hill: Node3D = level_data.get("hill_zone", null)
			if hill != null:
				goal["target"] = hill.global_position
				if bot.global_position.y < 1.8 and randf() < 0.35:
					goal["jump"] = true
				var near := _get_nearest_rival(bot, 2.3)
				if near != null:
					goal["slap"] = true
		"boss_party":
			if active_boss != null and is_instance_valid(active_boss) and active_boss.alive:
				goal["target"] = active_boss.global_position
				if bot.global_position.distance_to(active_boss.global_position) < 3.6:
					goal["slap"] = true
	return goal


func _get_nearest_rival(who: Stickman, max_dist: float) -> Stickman:
	var best: Stickman = null
	var best_d := max_dist
	for p in players:
		if p == who or not p.alive:
			continue
		var d := who.global_position.distance_to(p.global_position)
		if d < best_d:
			best_d = d
			best = p
	return best


func _get_alive_players() -> Array[Stickman]:
	var out: Array[Stickman] = []
	for p in players:
		if is_instance_valid(p) and p.alive:
			out.append(p)
	return out


func _get_highest_scorer() -> Stickman:
	var best: Stickman = players[0] if not players.is_empty() else null
	for p in players:
		if p.score > best.score:
			best = p
	return best


func _on_boss_damaged(hp: float, max_hp: float) -> void:
	if boss_bar != null:
		boss_bar.max_value = max_hp
		boss_bar.value = hp


func _on_boss_defeated(b_name: String) -> void:
	GameState.bosses_defeated += 1
	GameState.boss_level += 1
	GameState.selected_boss_idx = (GameState.selected_boss_idx + 1) % GameState.BOSSES.size()
	_trigger_slowmo("%s DEFEATED!" % b_name.to_upper())
	get_tree().create_timer(1.4).timeout.connect(func() -> void:
		if is_inside_tree() and not match_ended:
			_end_match(human_player if human_player != null else _get_highest_scorer(), true)
	)


func _end_match(winner: Stickman, boss_victory: bool = false) -> void:
	if match_ended:
		return
	match_ended = true
	match_active = false
	Engine.time_scale = 1.0
	PillowfortGamepad.clear_controls()

	# Sort rankings
	var ranked := players.duplicate()
	ranked.sort_custom(func(a: Stickman, b: Stickman) -> bool:
		if a == winner:
			return true
		if b == winner:
			return false
		if a.alive != b.alive:
			return a.alive
		return a.score > b.score
	)

	# Reward coins!
	var player_won := (winner == human_player) or boss_victory
	var reward := 85 if player_won else 35
	if boss_victory:
		reward = int(GameState.get_current_boss().get("reward", 120)) + GameState.boss_level * 15
	if player_won:
		GameState.wins += 1
	GameState.add_coins(reward)

	AudioManager.play_sfx("victory", 0.02)
	var win_line := AudioManager.play_comedy_voice("win", true)
	if winner != null and is_instance_valid(winner):
		winner.show_callout(win_line, 3.5)
	_build_winner_podium(ranked)
	_show_results_overlay(ranked, reward, player_won, boss_victory)


func _build_winner_podium(ranked: Array) -> void:
	# Clear old hazards & spawn a celebratory 3-step podium at origin
	var pod_root := Node3D.new()
	fx_root.add_child(pod_root)
	var heights := [2.2, 1.4, 0.8]
	var xs := [0.0, -2.6, 2.6]
	var cols := [Color(1.0, 0.82, 0.14), Color(0.78, 0.82, 0.90), Color(0.86, 0.50, 0.24)]

	for i in range(mini(3, ranked.size())):
		var h: float = heights[i]
		var x: float = xs[i]
		var block := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(2.2, h, 2.2)
		block.mesh = bm
		block.material_override = MapBuilder.make_mat(cols[i], 0.3, 0.2)
		block.position = Vector3(x, h * 0.5, 0)
		pod_root.add_child(block)

		var st: Stickman = ranked[i]
		st.alive = true
		st.visible = true
		st.preview_mode = true
		st.global_position = Vector3(x, h, 0)
		st.rotation_degrees = Vector3(0, 180, 0)
		st.set_expression("happy", 99.0)

	# Hide non-podium stickmen
	for i in range(3, ranked.size()):
		ranked[i].visible = false

	# Spawn celebratory confetti!
	var conf_cols := [Color(1, 0.25, 0.35), Color(1, 0.88, 0.15), Color(0.2, 0.85, 1), Color(0.3, 0.95, 0.4), Color(0.95, 0.35, 0.9)]
	for i in range(42):
		var c := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.22, 0.22, 0.04)
		c.mesh = b
		c.material_override = MapBuilder.make_mat(conf_cols[i % conf_cols.size()], 0.2, 0.0, conf_cols[i % conf_cols.size()], 0.5)
		fx_root.add_child(c)
		c.global_position = Vector3(randf_range(-5.5, 5.5), randf_range(3.5, 9.5), randf_range(-4.0, 4.0))
		_podium_confetti.append({"node": c, "vy": randf_range(1.6, 3.2), "spin": randf_range(3.0, 8.0)})


func _update_podium_confetti(delta: float) -> void:
	for item in _podium_confetti:
		var n: Node3D = item["node"]
		if not is_instance_valid(n):
			continue
		n.position.y -= float(item["vy"]) * delta
		n.rotate_x(float(item["spin"]) * delta)
		n.rotate_y(float(item["spin"]) * 0.7 * delta)
		if n.position.y < 0.2:
			n.position.y = randf_range(7.0, 10.0)


func show_banner(text: String, duration: float = 1.4) -> void:
	if banner_label == null:
		return
	banner_label.text = text
	banner_label.visible = true
	_banner_timer = duration


# ---------------------------------------------------------------------------
# HUD & OVERLAYS
# ---------------------------------------------------------------------------
func _build_hud() -> void:
	hud_layer = CanvasLayer.new()
	hud_layer.layer = 10
	add_child(hud_layer)

	var root_margin := MarginContainer.new()
	root_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_margin.add_theme_constant_override("margin_left", 20)
	root_margin.add_theme_constant_override("margin_right", 20)
	root_margin.add_theme_constant_override("margin_top", 16)
	root_margin.add_theme_constant_override("margin_bottom", 16)
	root_margin.theme = UITheme.get_theme()
	hud_layer.add_child(root_margin)

	var overlay := Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_margin.add_child(overlay)

	# Top-Center Mode & Timer Pill (clear of top-left host Play menu!)
	var top_panel := PanelContainer.new()
	top_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	top_panel.offset_left = -220
	top_panel.offset_right = 220
	top_panel.offset_top = 0
	top_panel.offset_bottom = 86
	top_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.11, 0.08, 0.24, 0.86), Color(1.0, 0.84, 0.18), 18, 3, 10))
	overlay.add_child(top_panel)

	var top_vbox := VBoxContainer.new()
	top_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	top_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_panel.add_child(top_vbox)

	var top_row := HBoxContainer.new()
	top_row.alignment = BoxContainer.ALIGNMENT_CENTER
	top_row.add_theme_constant_override("separation", 18)
	top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_vbox.add_child(top_row)

	mode_label = Label.new()
	mode_label.text = str(GameState.get_current_mode()["name"]).to_upper()
	UITheme.style_hud_label(mode_label, 22, Color(1.0, 0.88, 0.2))
	top_row.add_child(mode_label)

	timer_label = Label.new()
	timer_label.text = "00:50"
	UITheme.style_hud_label(timer_label, 24, Color.WHITE)
	top_row.add_child(timer_label)

	objective_label = Label.new()
	objective_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	objective_label.text = str(GameState.get_current_map()["name"])
	UITheme.style_body_label(objective_label, 14, Color(0.84, 0.92, 1.0))
	top_vbox.add_child(objective_label)

	# Top-Right Scoreboard + Pause button
	var right_vbox := VBoxContainer.new()
	right_vbox.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	right_vbox.offset_left = -235
	right_vbox.offset_right = 0
	right_vbox.offset_top = 0
	right_vbox.offset_bottom = 260
	right_vbox.add_theme_constant_override("separation", 8)
	right_vbox.mouse_filter = Control.MOUSE_FILTER_PASS
	overlay.add_child(right_vbox)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_END
	btn_row.add_theme_constant_override("separation", 8)
	right_vbox.add_child(btn_row)

	var pause_btn := Button.new()
	pause_btn.text = "PAUSE"
	UITheme.style_button(pause_btn, Color(0.95, 0.34, 0.24), Color(0.18, 0.06, 0.1), 16)
	pause_btn.pressed.connect(_toggle_pause)
	btn_row.add_child(pause_btn)

	var score_panel := PanelContainer.new()
	score_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	score_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.10, 0.08, 0.22, 0.78), Color(0.35, 0.78, 1.0), 14, 2, 10))
	right_vbox.add_child(score_panel)

	scoreboard_box = VBoxContainer.new()
	scoreboard_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scoreboard_box.add_theme_constant_override("separation", 4)
	score_panel.add_child(scoreboard_box)

	# Boss HP Bar (only visible in Boss Party)
	boss_bar_panel = PanelContainer.new()
	boss_bar_panel.visible = (mode_id == "boss_party")
	boss_bar_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_bar_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	boss_bar_panel.offset_left = -240
	boss_bar_panel.offset_right = 240
	boss_bar_panel.offset_top = 96
	boss_bar_panel.offset_bottom = 152
	boss_bar_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.22, 0.06, 0.12, 0.88), Color(1.0, 0.35, 0.35), 14, 2, 8))
	overlay.add_child(boss_bar_panel)

	var bv := VBoxContainer.new()
	bv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_bar_panel.add_child(bv)
	boss_bar_label = Label.new()
	boss_bar_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_bar_label.text = "%s (LV.%d)" % [str(GameState.get_current_boss()["name"]), GameState.boss_level]
	UITheme.style_hud_label(boss_bar_label, 16, Color(1.0, 0.86, 0.28))
	bv.add_child(boss_bar_label)
	boss_bar = ProgressBar.new()
	boss_bar.show_percentage = false
	boss_bar.custom_minimum_size = Vector2(0, 18)
	boss_bar.max_value = active_boss.max_hp if active_boss != null else 180.0
	boss_bar.value = boss_bar.max_value
	bv.add_child(boss_bar)

	# Comic Action Banner (center screen)
	banner_label = Label.new()
	banner_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	banner_label.offset_left = -360
	banner_label.offset_right = 360
	banner_label.offset_top = -90
	banner_label.offset_bottom = -10
	banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	banner_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.style_title_label(banner_label, 46, Color(1.0, 0.9, 0.18))
	banner_label.visible = false
	overlay.add_child(banner_label)

	# Bottom-center controls hint (only on desktop; touch uses PillowfortGamepad)
	if not UITheme.is_touch():
		var hint := Label.new()
		hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
		hint.offset_left = -360
		hint.offset_right = 360
		hint.offset_top = -34
		hint.offset_bottom = 0
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hint.text = "WASD: Move  |  SPACE: Jump  |  E / Shift: Slap  |  F: Grab & Throw  |  Q: Dance  |  Drag Mouse: Camera"
		UITheme.style_hud_label(hint, 15, Color(0.95, 0.98, 1.0))
		overlay.add_child(hint)


func _update_hud() -> void:
	if timer_label != null:
		var secs := int(ceilf(time_left))
		timer_label.text = "%02d:%02d" % [secs / 60, secs % 60]
		if mode_id == "bomb_pass" and bomb_holder != null:
			objective_label.text = "BOMB: %s (%.1fs)" % [bomb_holder.display_name, maxf(0.0, bomb_timer)]
		elif mode_id == "chicken_chase" and giant_chicken != null and giant_chicken.holder != null:
			objective_label.text = "CHICKEN HOLDER: %s" % giant_chicken.holder.display_name
		else:
			objective_label.text = str(GameState.get_current_map()["name"])

	if scoreboard_box != null:
		for c in scoreboard_box.get_children():
			c.queue_free()
		var sorted := players.duplicate()
		sorted.sort_custom(func(a: Stickman, b: Stickman) -> bool:
			if a.alive != b.alive:
				return a.alive
			return a.score > b.score
		)
		var show_n := mini(5, sorted.size())
		for i in range(show_n):
			var st: Stickman = sorted[i]
			var row := Label.new()
			var status := "" if st.alive else " [OUT]"
			row.text = "%d. %s: %d%s" % [i + 1, st.display_name, int(st.score), status]
			var col := Color(1.0, 0.92, 0.28) if st.is_player else Color(0.95, 0.96, 1.0)
			if not st.alive:
				col = Color(0.65, 0.55, 0.65)
			UITheme.style_hud_label(row, 15, col)
			scoreboard_box.add_child(row)


func _build_pause_overlay() -> void:
	modal_layer = CanvasLayer.new()
	modal_layer.layer = 20
	modal_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(modal_layer)

	pause_overlay = ColorRect.new()
	pause_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_overlay.color = Color(0.05, 0.04, 0.12, 0.72)
	pause_overlay.visible = false
	modal_layer.add_child(pause_overlay)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_overlay.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(360, 0)
	card.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.14, 0.10, 0.28, 0.96), Color(1.0, 0.84, 0.2), 20, 4, 24))
	center.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	card.add_child(vb)

	var ttl := Label.new()
	ttl.text = "PAUSED"
	ttl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.style_title_label(ttl, 36)
	vb.add_child(ttl)

	var b_resume := Button.new()
	b_resume.text = "RESUME PARTY"
	UITheme.style_button(b_resume, Color(0.18, 0.78, 0.38))
	b_resume.pressed.connect(_toggle_pause)
	vb.add_child(b_resume)

	var b_restart := Button.new()
	b_restart.text = "RESTART MATCH"
	UITheme.style_button(b_restart, Color(0.96, 0.58, 0.14))
	b_restart.pressed.connect(func() -> void:
		get_tree().paused = false
		get_tree().reload_current_scene()
	)
	vb.add_child(b_restart)

	var b_menu := Button.new()
	b_menu.text = "MAIN MENU"
	UITheme.style_button(b_menu, Color(0.92, 0.25, 0.36))
	b_menu.pressed.connect(func() -> void:
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	)
	vb.add_child(b_menu)


func _toggle_pause() -> void:
	if match_ended:
		return
	var next_p := not get_tree().paused
	get_tree().paused = next_p
	pause_overlay.visible = next_p
	if next_p:
		PillowfortGamepad.clear_controls()
	else:
		_setup_mobile_gamepad()


func _show_results_overlay(ranked: Array, reward: int, player_won: bool, boss_victory: bool) -> void:
	results_overlay = Control.new()
	results_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	results_overlay.mouse_filter = Control.MOUSE_FILTER_PASS
	modal_layer.add_child(results_overlay)

	var card := PanelContainer.new()
	card.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	card.offset_left = -310
	card.offset_right = 310
	card.offset_top = -285
	card.offset_bottom = -20
	card.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.12, 0.08, 0.26, 0.92), Color(1.0, 0.84, 0.18), 22, 4, 18))
	results_overlay.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	card.add_child(vb)

	var title := Label.new()
	if boss_victory:
		title.text = "BOSS CRUSHED! VICTORY!"
	elif player_won:
		title.text = "CHAMPION! YOU WIN!"
	else:
		var w_name: String = ranked[0].display_name if not ranked.is_empty() else "Winner"
		title.text = "%s WINS!" % w_name.to_upper()
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.style_title_label(title, 34, Color(1.0, 0.88, 0.18) if player_won else Color(0.98, 0.55, 0.3))
	vb.add_child(title)

	var reward_lbl := Label.new()
	reward_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	reward_lbl.text = "Reward: +%d Coins  (Total: %d Coins)" % [reward, GameState.coins]
	UITheme.style_hud_label(reward_lbl, 20, Color(0.42, 0.96, 0.52))
	vb.add_child(reward_lbl)

	var top3_lbl := Label.new()
	top3_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var lines: Array[String] = []
	for i in range(mini(3, ranked.size())):
		lines.append("#%d %s (%d pts)" % [i + 1, ranked[i].display_name, int(ranked[i].score)])
	top3_lbl.text = "   |   ".join(lines)
	UITheme.style_body_label(top3_lbl, 16, Color(0.94, 0.96, 1.0))
	vb.add_child(top3_lbl)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 14)
	vb.add_child(btn_row)

	var b_again := Button.new()
	b_again.text = "PLAY AGAIN"
	UITheme.style_button(b_again, Color(0.18, 0.78, 0.38), Color(0.08, 0.25, 0.12), 18)
	b_again.pressed.connect(func() -> void:
		AudioManager.play_sfx("click")
		get_tree().reload_current_scene()
	)
	btn_row.add_child(b_again)

	var b_next := Button.new()
	b_next.text = "NEXT MODE"
	UITheme.style_button(b_next, Color(0.96, 0.58, 0.14), Color(0.3, 0.14, 0.04), 18)
	b_next.pressed.connect(func() -> void:
		AudioManager.play_sfx("click")
		GameState.selected_mode_idx = (GameState.selected_mode_idx + 1) % GameState.MODES.size()
		GameState.selected_map_idx = (GameState.selected_map_idx + 1) % GameState.MAPS.size()
		get_tree().reload_current_scene()
	)
	btn_row.add_child(b_next)

	var b_menu := Button.new()
	b_menu.text = "MAIN MENU"
	UITheme.style_button(b_menu, Color(0.24, 0.56, 0.96), Color(0.08, 0.18, 0.36), 18)
	b_menu.pressed.connect(func() -> void:
		AudioManager.play_sfx("click")
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	)
	btn_row.add_child(b_menu)
