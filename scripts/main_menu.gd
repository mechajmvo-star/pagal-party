extends Node3D

const STICKMAN_SCENE: PackedScene = preload("res://scenes/stickman.tscn")

@onready var world_env: WorldEnvironment = $WorldEnvironment
@onready var dir_light: DirectionalLight3D = $DirectionalLight3D
@onready var stage_root: Node3D = $StageRoot
@onready var cam: Camera3D = $Camera3D

var hero_stickman: Stickman
var bg_stickmen: Array[Stickman] = []
var stage_turntable: Node3D
var _t: float = 0.0

# UI references
var ui_layer: CanvasLayer
var modal_layer: CanvasLayer
var coin_label: Label
var win_label: Label
var mode_name_lbl: Label
var mode_desc_lbl: Label
var map_name_lbl: Label
var boss_row: HBoxContainer
var boss_name_lbl: Label
var players_lbl: Label
var title_lbl: Label
var active_modal: Control = null
var loading_overlay: Control = null
var loading_bar: ProgressBar = null
var loading_tip: Label = null


func _ready() -> void:
	Engine.time_scale = 1.0
	PillowfortGamepad.clear_controls()
	MapBuilder.configure_environment(world_env, dir_light, "sky_island")
	_build_3d_stage()
	_build_main_ui()
	_build_loading_overlay()
	GameState.state_changed.connect(_refresh_top_stats)
	AudioManager.play_music("menu")


func _build_3d_stage() -> void:
	stage_turntable = Node3D.new()
	stage_root.add_child(stage_turntable)

	# Colorful floating party island platform with crisp grass tile grid
	var grass_tex := MapBuilder.get_grid_texture(Color(0.22, 0.78, 0.34), Color(0.30, 0.86, 0.40), Color(0.14, 0.56, 0.22), "menu_grass")
	var grass_mat := MapBuilder.make_mat(Color.WHITE, 0.42, 0.02, Color.BLACK, 0.0, false)
	grass_mat.albedo_texture = grass_tex
	grass_mat.uv1_triplanar = true
	grass_mat.uv1_world_triplanar = true
	grass_mat.uv1_scale = Vector3(0.35, 0.35, 0.35)
	grass_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var rock_mat := MapBuilder.make_mat(Color(0.76, 0.48, 0.24), 0.55, 0.04, Color.BLACK, 0.0, true, 0.05)
	var gold_mat := MapBuilder.make_mat(Color(1.0, 0.84, 0.14), 0.26, 0.25, Color.BLACK, 0.0, true, 0.04)

	var top := MeshInstance3D.new()
	var tc := CylinderMesh.new()
	tc.top_radius = 6.2
	tc.bottom_radius = 5.6
	tc.height = 0.9
	tc.radial_segments = 40
	top.mesh = tc
	top.position = Vector3(0, -0.45, 0)
	top.material_override = grass_mat
	stage_turntable.add_child(top)

	var under := MeshInstance3D.new()
	var uc := CylinderMesh.new()
	uc.top_radius = 5.4
	uc.bottom_radius = 2.0
	uc.height = 2.4
	uc.radial_segments = 24
	under.mesh = uc
	under.position = Vector3(0, -2.0, 0)
	under.material_override = rock_mat
	stage_turntable.add_child(under)

	var ring := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 5.8
	tor.outer_radius = 6.28
	tor.rings = 40
	ring.mesh = tor
	ring.position = Vector3(0, 0.02, 0)
	ring.scale = Vector3(1, 0.35, 1)
	ring.material_override = gold_mat
	stage_turntable.add_child(ring)

	# Fluffy multi-puff cartoon clouds in background
	var cloud_mat := MapBuilder.make_mat(Color(0.99, 0.99, 1.0), 0.55, 0.0, Color.BLACK, 0.0, false)
	for pos in [Vector3(-11, 3.0, -12), Vector3(11, 3.8, -13), Vector3(-7, -2.8, -10), Vector3(9, -1.8, -9)]:
		var cloud := Node3D.new()
		cloud.position = pos
		stage_root.add_child(cloud)
		for puff in [Vector3(0, 0, 0), Vector3(-1.6, -0.35, 0.2), Vector3(1.6, -0.25, -0.1)]:
			var c := MeshInstance3D.new()
			var s := SphereMesh.new()
			s.radius = 2.0 if puff == Vector3.ZERO else 1.45
			s.height = s.radius * 1.45
			c.mesh = s
			c.position = puff
			c.material_override = cloud_mat
			cloud.add_child(c)

	# Hero Stickman (live preview of equipped cosmetics!)
	hero_stickman = STICKMAN_SCENE.instantiate()
	hero_stickman.preview_mode = true
	stage_turntable.add_child(hero_stickman)
	hero_stickman.position = Vector3(2.0, 0.0, 1.3)
	hero_stickman.rotation_degrees = Vector3(0, 162, 0)
	hero_stickman.scale = Vector3.ONE * 1.25
	_refresh_hero_preview()

	# 3 background dancing party buddies!
	var buddy_cfg := [
		{"pos": Vector3(-0.6, 0.0, -1.2), "c": "blue", "h": "crown", "g": "shades", "d": "spin"},
		{"pos": Vector3(4.1, 0.0, -0.8), "c": "party", "h": "banana_hat", "g": "star", "d": "wiggle"},
		{"pos": Vector3(1.6, 0.0, -2.8), "c": "green", "h": "viking", "g": "visor", "d": "bounce"},
	]
	for cfg in buddy_cfg:
		var b: Stickman = STICKMAN_SCENE.instantiate()
		b.preview_mode = true
		stage_turntable.add_child(b)
		b.position = cfg["pos"]
		b.rotation_degrees = Vector3(0, 168, 0)
		b.setup("Buddy", false, cfg["c"], cfg["h"], cfg["g"], cfg["d"])
		bg_stickmen.append(b)


func _refresh_hero_preview() -> void:
	if hero_stickman != null:
		hero_stickman.setup(
			GameState.player_name,
			true,
			GameState.equipped_costume,
			GameState.equipped_hat,
			GameState.equipped_glasses,
			GameState.equipped_dance
		)


func _process(delta: float) -> void:
	_t += delta
	if stage_turntable != null:
		stage_turntable.position.y = sin(_t * 1.6) * 0.16
	if title_lbl != null:
		title_lbl.scale = Vector2.ONE * (1.0 + sin(_t * 3.5) * 0.025)


func _build_main_ui() -> void:
	ui_layer = CanvasLayer.new()
	ui_layer.layer = 10
	add_child(ui_layer)

	modal_layer = CanvasLayer.new()
	modal_layer.layer = 20
	add_child(modal_layer)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 18)
	margin.theme = UITheme.get_theme()
	ui_layer.add_child(margin)

	var root_vbox := VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 12)
	margin.add_child(root_vbox)

	# --- TOP BAR (Right-aligned so top-left stays clear of host Play menu) ---
	var top_bar := HBoxContainer.new()
	top_bar.alignment = BoxContainer.ALIGNMENT_END
	top_bar.add_theme_constant_override("separation", 12)
	root_vbox.add_child(top_bar)

	# Coins Pill
	top_bar.add_child(_make_stat_pill("res://assets/icons/coin.png", str(GameState.coins), true))
	# Wins Pill
	top_bar.add_child(_make_stat_pill("res://assets/icons/trophy.png", "%d Wins" % GameState.wins, false))

	var b_rewards := Button.new()
	b_rewards.text = "REWARDS"
	UITheme.style_button(b_rewards, Color(0.98, 0.62, 0.12), Color(0.28, 0.12, 0.02), 18)
	b_rewards.pressed.connect(func() -> void:
		AudioManager.play_sfx("click")
		_open_rewards_modal()
	)
	top_bar.add_child(b_rewards)

	var b_settings := Button.new()
	b_settings.text = "SETTINGS"
	UITheme.style_button(b_settings, Color(0.32, 0.36, 0.56), Color(0.12, 0.14, 0.24), 18)
	b_settings.pressed.connect(func() -> void:
		AudioManager.play_sfx("click")
		_open_settings_modal()
	)
	top_bar.add_child(b_settings)

	# --- MAIN CONTENT ROW (Left column: Title + Mode/Map Selector + Action Buttons; Right side shows live 3D Stickmen!) ---
	var body_hbox := HBoxContainer.new()
	body_hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_hbox.add_theme_constant_override("separation", 20)
	root_vbox.add_child(body_hbox)

	var left_col := VBoxContainer.new()
	left_col.custom_minimum_size = Vector2(540, 0)
	left_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_col.alignment = BoxContainer.ALIGNMENT_CENTER
	left_col.add_theme_constant_override("separation", 12)
	body_hbox.add_child(left_col)

	# Title Block
	title_lbl = Label.new()
	title_lbl.text = "PAGAL PARTY"
	title_lbl.pivot_offset = Vector2(220, 32)
	UITheme.style_title_label(title_lbl, 56, Color(1.0, 0.88, 0.16))
	left_col.add_child(title_lbl)

	var sub_lbl := Label.new()
	sub_lbl.text = "CRAZY STICKMAN BATTLE  •  2-8 PLAYERS"
	UITheme.style_hud_label(sub_lbl, 20, Color(1.0, 1.0, 1.0))
	left_col.add_child(sub_lbl)

	# Mode / Map / Players Selector Card
	var sel_panel := PanelContainer.new()
	sel_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.12, 0.08, 0.26, 0.90), Color(1.0, 0.84, 0.18), 20, 3, 16))
	left_col.add_child(sel_panel)

	var sel_vb := VBoxContainer.new()
	sel_vb.add_theme_constant_override("separation", 8)
	sel_panel.add_child(sel_vb)

	# Mode Picker
	var mode_row := HBoxContainer.new()
	mode_row.add_theme_constant_override("separation", 10)
	sel_vb.add_child(mode_row)
	mode_row.add_child(_make_cycle_btn("<", func() -> void:
		GameState.selected_mode_idx = (GameState.selected_mode_idx - 1 + GameState.MODES.size()) % GameState.MODES.size()
		_refresh_selectors()
	))
	mode_name_lbl = Label.new()
	mode_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mode_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.style_hud_label(mode_name_lbl, 22, Color(1.0, 0.88, 0.22))
	mode_row.add_child(mode_name_lbl)
	mode_row.add_child(_make_cycle_btn(">", func() -> void:
		GameState.selected_mode_idx = (GameState.selected_mode_idx + 1) % GameState.MODES.size()
		_refresh_selectors()
	))

	mode_desc_lbl = Label.new()
	mode_desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mode_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UITheme.style_body_label(mode_desc_lbl, 15, Color(0.88, 0.94, 1.0))
	sel_vb.add_child(mode_desc_lbl)

	# Map Picker
	var map_row := HBoxContainer.new()
	map_row.add_theme_constant_override("separation", 10)
	sel_vb.add_child(map_row)
	map_row.add_child(_make_cycle_btn("<", func() -> void:
		GameState.selected_map_idx = (GameState.selected_map_idx - 1 + GameState.MAPS.size()) % GameState.MAPS.size()
		_refresh_selectors()
	))
	map_name_lbl = Label.new()
	map_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.style_hud_label(map_name_lbl, 18, Color(0.42, 0.92, 1.0))
	map_row.add_child(map_name_lbl)
	map_row.add_child(_make_cycle_btn(">", func() -> void:
		GameState.selected_map_idx = (GameState.selected_map_idx + 1) % GameState.MAPS.size()
		_refresh_selectors()
	))

	# Boss Picker (visible when Boss Party is selected!)
	boss_row = HBoxContainer.new()
	boss_row.add_theme_constant_override("separation", 10)
	sel_vb.add_child(boss_row)
	boss_row.add_child(_make_cycle_btn("<", func() -> void:
		GameState.selected_boss_idx = (GameState.selected_boss_idx - 1 + GameState.BOSSES.size()) % GameState.BOSSES.size()
		_refresh_selectors()
	))
	boss_name_lbl = Label.new()
	boss_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	boss_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.style_hud_label(boss_name_lbl, 17, Color(1.0, 0.45, 0.42))
	boss_row.add_child(boss_name_lbl)
	boss_row.add_child(_make_cycle_btn(">", func() -> void:
		GameState.selected_boss_idx = (GameState.selected_boss_idx + 1) % GameState.BOSSES.size()
		_refresh_selectors()
	))

	# Player Count Picker (2-8 Players)
	var p_row := HBoxContainer.new()
	p_row.add_theme_constant_override("separation", 10)
	sel_vb.add_child(p_row)
	p_row.add_child(_make_cycle_btn("-", func() -> void:
		GameState.player_count = maxi(2, GameState.player_count - 1)
		_refresh_selectors()
	))
	players_lbl = Label.new()
	players_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	players_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.style_hud_label(players_lbl, 17, Color(0.55, 0.98, 0.58))
	p_row.add_child(players_lbl)
	p_row.add_child(_make_cycle_btn("+", func() -> void:
		GameState.player_count = mini(8, GameState.player_count + 1)
		_refresh_selectors()
	))

	# Primary Action Buttons
	var play_btn := Button.new()
	play_btn.text = "PLAY PARTY!"
	play_btn.custom_minimum_size = Vector2(0, 62)
	UITheme.style_button(play_btn, Color(0.16, 0.80, 0.36), Color(0.06, 0.24, 0.12), 28)
	play_btn.pressed.connect(_start_match_with_loading)
	left_col.add_child(play_btn)

	var sub_btns := HBoxContainer.new()
	sub_btns.add_theme_constant_override("separation", 12)
	left_col.add_child(sub_btns)

	var mp_btn := Button.new()
	mp_btn.text = "MULTIPLAYER"
	mp_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.style_button(mp_btn, Color(0.20, 0.58, 0.98), Color(0.06, 0.18, 0.34), 20)
	mp_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("click")
		_open_multiplayer_modal()
	)
	sub_btns.add_child(mp_btn)

	var shop_btn := Button.new()
	shop_btn.text = "SHOP & DRIP"
	shop_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.style_button(shop_btn, Color(0.92, 0.28, 0.62), Color(0.28, 0.06, 0.18), 20)
	shop_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("click")
		_open_shop_modal()
	)
	sub_btns.add_child(shop_btn)

	_refresh_selectors()


func _make_stat_pill(icon_path: String, text: String, is_coin: bool) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.12, 0.09, 0.25, 0.88), Color(1.0, 0.84, 0.18), 14, 2, 8))
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	p.add_child(hb)

	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(28, 28)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if ResourceLoader.exists(icon_path):
		icon.texture = load(icon_path)
	hb.add_child(icon)

	var lbl := Label.new()
	lbl.text = text
	UITheme.style_hud_label(lbl, 19, Color(1.0, 0.92, 0.24) if is_coin else Color.WHITE)
	hb.add_child(lbl)
	if is_coin:
		coin_label = lbl
	else:
		win_label = lbl
	return p


func _make_cycle_btn(txt: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(46, 38)
	UITheme.style_button(b, Color(0.28, 0.22, 0.52), Color(0.10, 0.07, 0.22), 18)
	b.pressed.connect(func() -> void:
		AudioManager.play_sfx("click")
		cb.call()
	)
	return b


func _refresh_top_stats() -> void:
	if coin_label != null:
		coin_label.text = str(GameState.coins)
	if win_label != null:
		win_label.text = "%d Wins" % GameState.wins
	_refresh_hero_preview()


func _refresh_selectors() -> void:
	var m: Dictionary = GameState.get_current_mode()
	var mp: Dictionary = GameState.get_current_map()
	var b: Dictionary = GameState.get_current_boss()
	mode_name_lbl.text = "MODE: %s" % str(m["name"]).to_upper()
	mode_desc_lbl.text = str(m["desc"])
	map_name_lbl.text = "MAP: %s" % str(mp["name"])
	boss_row.visible = (str(m["id"]) == "boss_party")
	boss_name_lbl.text = "BOSS LV.%d: %s" % [GameState.boss_level, str(b["name"])]
	players_lbl.text = "CONTESTANTS: %d PLAYERS (You + %d Bots)" % [GameState.player_count, GameState.player_count - 1]
	MapBuilder.configure_environment(world_env, dir_light, str(mp["id"]))


# ---------------------------------------------------------------------------
# LOADING TRANSITION
# ---------------------------------------------------------------------------
func _build_loading_overlay() -> void:
	loading_overlay = ColorRect.new()
	loading_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	loading_overlay.color = Color(0.10, 0.07, 0.24, 0.96)
	loading_overlay.visible = false
	modal_layer.add_child(loading_overlay)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	loading_overlay.add_child(center)

	var vb := VBoxContainer.new()
	vb.custom_minimum_size = Vector2(460, 0)
	vb.add_theme_constant_override("separation", 16)
	center.add_child(vb)

	var lbl := Label.new()
	lbl.text = "LOADING PAGAL PARTY..."
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.style_title_label(lbl, 38, Color(1.0, 0.88, 0.18))
	vb.add_child(lbl)

	loading_bar = ProgressBar.new()
	loading_bar.custom_minimum_size = Vector2(460, 26)
	loading_bar.show_percentage = false
	loading_bar.max_value = 100.0
	loading_bar.value = 0.0
	vb.add_child(loading_bar)

	loading_tip = Label.new()
	loading_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	loading_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UITheme.style_body_label(loading_tip, 17, Color(0.88, 0.94, 1.0))
	vb.add_child(loading_tip)


func _start_match_with_loading() -> void:
	AudioManager.play_sfx("click")
	_close_modal()
	var tips := [
		"Tip: Slap rivals near the edge in Slap Battle for a Slow-Mo KO!",
		"Tip: Press F (Grab) to lift stickmen over your head and hurl them!",
		"Tip: Watch out for bright yellow banana peels in Banana Factory!",
		"Tip: Drag the screen or mouse to rotate the 3D camera!",
	]
	loading_tip.text = tips[randi() % tips.size()]
	loading_bar.value = 10.0
	loading_overlay.visible = true
	var tw := create_tween()
	tw.tween_property(loading_bar, "value", 100.0, 0.55)
	tw.tween_callback(func() -> void:
		if is_inside_tree():
			get_tree().change_scene_to_file("res://scenes/arena.tscn")
	)


# ---------------------------------------------------------------------------
# MODALS: SHOP, MULTIPLAYER, REWARDS, SETTINGS
# ---------------------------------------------------------------------------
func _close_modal() -> void:
	if active_modal != null and is_instance_valid(active_modal):
		active_modal.queue_free()
	active_modal = null


func _create_modal_shell(title_text: String, width: float = 640.0) -> VBoxContainer:
	_close_modal()
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.04, 0.03, 0.10, 0.65)
	modal_layer.add_child(bg)
	active_modal = bg

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(width, 460)
	card.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.13, 0.09, 0.27, 0.96), Color(1.0, 0.84, 0.18), 22, 4, 20))
	center.add_child(card)

	var outer_vb := VBoxContainer.new()
	outer_vb.add_theme_constant_override("separation", 12)
	card.add_child(outer_vb)

	var hdr := HBoxContainer.new()
	outer_vb.add_child(hdr)
	var t := Label.new()
	t.text = title_text
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.style_title_label(t, 32)
	hdr.add_child(t)

	var close_b := Button.new()
	close_b.text = "X"
	close_b.custom_minimum_size = Vector2(48, 42)
	UITheme.style_button(close_b, Color(0.92, 0.25, 0.34), Color(0.28, 0.06, 0.1), 20)
	close_b.pressed.connect(func() -> void:
		AudioManager.play_sfx("click")
		_close_modal()
	)
	hdr.add_child(close_b)

	return outer_vb


func _open_shop_modal(initial_tab: String = "costume") -> void:
	var vb := _create_modal_shell("STICKMAN SHOP  (Coins: %d)" % GameState.coins, 720.0)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	vb.add_child(tabs)

	var grid_scroll := ScrollContainer.new()
	grid_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(grid_scroll)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 10)
	grid_scroll.add_child(grid)

	var tab_defs := [
		{"id": "costume", "label": "COSTUMES"},
		{"id": "hat", "label": "HATS"},
		{"id": "glasses", "label": "GLASSES"},
		{"id": "dance", "label": "DANCES"},
	]
	for td in tab_defs:
		var tb := Button.new()
		tb.text = td["label"]
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var is_sel: bool = (str(td["id"]) == initial_tab)
		UITheme.style_button(tb, Color(0.98, 0.60, 0.14) if is_sel else Color(0.26, 0.20, 0.48), Color(0.12, 0.08, 0.22), 16)
		var cat: String = td["id"]
		tb.pressed.connect(func() -> void:
			AudioManager.play_sfx("click")
			_open_shop_modal(cat)
		)
		tabs.add_child(tb)

	var items: Array[Dictionary] = []
	var owned: Array[String] = []
	var equipped: String = ""
	match initial_tab:
		"costume":
			items = GameState.COSTUMES
			owned = GameState.unlocked_costumes
			equipped = GameState.equipped_costume
		"hat":
			items = GameState.HATS
			owned = GameState.unlocked_hats
			equipped = GameState.equipped_hat
		"glasses":
			items = GameState.GLASSES
			owned = GameState.unlocked_glasses
			equipped = GameState.equipped_glasses
		"dance":
			items = GameState.DANCES
			owned = GameState.unlocked_dances
			equipped = GameState.equipped_dance

	for item in items:
		var id: String = str(item["id"])
		var price: int = int(item["price"])
		var is_owned := owned.has(id)
		var is_eq := (equipped == id)

		var row := PanelContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.18, 0.14, 0.36, 0.95), Color(0.45, 0.85, 1.0) if is_eq else Color(1, 1, 1, 0.2), 14, 2, 10))
		grid.add_child(row)

		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 10)
		row.add_child(hb)

		var nm := Label.new()
		nm.text = str(item["name"])
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UITheme.style_hud_label(nm, 17, Color.WHITE)
		hb.add_child(nm)

		var act := Button.new()
		if is_eq:
			act.text = "EQUIPPED"
			UITheme.style_button(act, Color(0.22, 0.72, 0.42), Color(0.08, 0.24, 0.12), 15)
		elif is_owned:
			act.text = "EQUIP"
			UITheme.style_button(act, Color(0.24, 0.58, 0.96), Color(0.08, 0.18, 0.34), 15)
		else:
			act.text = "%d COINS" % price
			var can_buy := GameState.coins >= price
			UITheme.style_button(act, Color(0.96, 0.62, 0.14) if can_buy else Color(0.35, 0.32, 0.42), Color(0.2, 0.1, 0.04), 15)
		act.pressed.connect(func() -> void:
			if GameState.buy_or_equip(initial_tab, id, price):
				AudioManager.play_sfx("coin")
				_open_shop_modal(initial_tab)
			else:
				AudioManager.play_sfx("slap")
		)
		hb.add_child(act)


func _open_multiplayer_modal() -> void:
	var vb := _create_modal_shell("MULTIPLAYER PARTY (2-8 PLAYERS)", 660.0)

	var status_lbl := Label.new()
	status_lbl.text = "Status: %s" % GameState.lan_status
	status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UITheme.style_hud_label(status_lbl, 17, Color(0.55, 0.96, 0.68))
	vb.add_child(status_lbl)

	var info := Label.new()
	info.text = "Play immediately with 2-8 contestants (You + AI Bots fill any open slots), or host/join a Local Wi-Fi LAN room on Android & Desktop!"
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UITheme.style_body_label(info, 15, Color(0.9, 0.94, 1.0))
	vb.add_child(info)

	var ip_row := HBoxContainer.new()
	ip_row.add_theme_constant_override("separation", 10)
	vb.add_child(ip_row)

	var ip_input := LineEdit.new()
	ip_input.text = "127.0.0.1"
	ip_input.placeholder_text = "Host IP (e.g. 192.168.1.5)"
	ip_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ip_row.add_child(ip_input)

	var b_host := Button.new()
	b_host.text = "HOST LAN"
	UITheme.style_button(b_host, Color(0.18, 0.76, 0.42), Color(0.06, 0.24, 0.12), 16)
	b_host.pressed.connect(func() -> void:
		AudioManager.play_sfx("click")
		GameState.host_lan_room(7777)
		status_lbl.text = "Status: %s" % GameState.lan_status
	)
	ip_row.add_child(b_host)

	var b_join := Button.new()
	b_join.text = "JOIN LAN"
	UITheme.style_button(b_join, Color(0.22, 0.56, 0.96), Color(0.06, 0.18, 0.34), 16)
	b_join.pressed.connect(func() -> void:
		AudioManager.play_sfx("click")
		GameState.join_lan_room(ip_input.text, 7777)
		status_lbl.text = "Status: %s" % GameState.lan_status
	)
	ip_row.add_child(b_join)

	var start_b := Button.new()
	start_b.text = "START %d-PLAYER PARTY NOW!" % GameState.player_count
	start_b.custom_minimum_size = Vector2(0, 56)
	UITheme.style_button(start_b, Color(0.98, 0.56, 0.14), Color(0.28, 0.12, 0.02), 22)
	start_b.pressed.connect(_start_match_with_loading)
	vb.add_child(start_b)


func _open_rewards_modal() -> void:
	var vb := _create_modal_shell("DAILY REWARDS & ACHIEVEMENTS", 680.0)

	# Daily Reward Card
	var d_panel := PanelContainer.new()
	d_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.22, 0.14, 0.38), Color(1.0, 0.84, 0.18), 16, 2, 12))
	vb.add_child(d_panel)
	var d_hb := HBoxContainer.new()
	d_panel.add_child(d_hb)
	var d_lbl := Label.new()
	d_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var next_r := 50 + ((GameState.daily_streak % 7) + 1) * 25
	d_lbl.text = "Daily Bonus (Day %d Streak): +%d Coins" % [GameState.daily_streak + 1, next_r]
	UITheme.style_hud_label(d_lbl, 18, Color(1.0, 0.92, 0.24))
	d_hb.add_child(d_lbl)

	var d_btn := Button.new()
	var can_daily := GameState.can_claim_daily()
	d_btn.text = "CLAIM!" if can_daily else "CLAIMED"
	d_btn.disabled = not can_daily
	UITheme.style_button(d_btn, Color(0.18, 0.80, 0.38), Color(0.06, 0.24, 0.12), 16)
	d_btn.pressed.connect(func() -> void:
		var got := GameState.claim_daily_reward()
		if got > 0:
			AudioManager.play_sfx("coin")
			_open_rewards_modal()
	)
	d_hb.add_child(d_btn)

	# Achievements List
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(sc)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	sc.add_child(list)

	for ach in GameState.ACHIEVEMENTS:
		var aid: String = str(ach["id"])
		var cur: int = GameState.get_stat_value(str(ach["stat"]))
		var tgt: int = int(ach["target"])
		var claimed := GameState.claimed_achievements.has(aid)

		var row := PanelContainer.new()
		row.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.16, 0.12, 0.32), Color(1, 1, 1, 0.2), 12, 2, 10))
		list.add_child(row)
		var hb := HBoxContainer.new()
		row.add_child(hb)

		var txt_vb := VBoxContainer.new()
		txt_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(txt_vb)
		var nm := Label.new()
		nm.text = "%s (%d/%d)" % [str(ach["name"]), mini(cur, tgt), tgt]
		UITheme.style_hud_label(nm, 16, Color.WHITE)
		txt_vb.add_child(nm)
		var ds := Label.new()
		ds.text = str(ach["desc"])
		UITheme.style_body_label(ds, 14, Color(0.82, 0.88, 0.98))
		txt_vb.add_child(ds)

		var cb := Button.new()
		if claimed:
			cb.text = "DONE"
			cb.disabled = true
		elif cur >= tgt:
			cb.text = "+%d COINS" % int(ach["reward"])
		else:
			cb.text = "%d COINS" % int(ach["reward"])
			cb.disabled = true
		UITheme.style_button(cb, Color(0.96, 0.62, 0.14), Color(0.24, 0.1, 0.04), 15)
		cb.pressed.connect(func() -> void:
			if GameState.claim_achievement(aid) > 0:
				AudioManager.play_sfx("coin")
				_open_rewards_modal()
		)
		hb.add_child(cb)


func _open_settings_modal() -> void:
	var vb := _create_modal_shell("SETTINGS", 560.0)

	# Player Name
	var n_row := HBoxContainer.new()
	n_row.add_theme_constant_override("separation", 12)
	vb.add_child(n_row)
	var n_lbl := Label.new()
	n_lbl.text = "Player Name:"
	n_lbl.custom_minimum_size = Vector2(160, 0)
	UITheme.style_hud_label(n_lbl, 18)
	n_row.add_child(n_lbl)
	var n_edit := LineEdit.new()
	n_edit.text = GameState.player_name
	n_edit.max_length = 16
	n_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	n_edit.text_changed.connect(func(new_t: String) -> void:
		var clean := new_t.strip_edges()
		if not clean.is_empty():
			GameState.player_name = clean
			GameState.save_now()
	)
	n_row.add_child(n_edit)

	# Music Volume
	vb.add_child(_make_slider_row("Music Volume", GameState.music_volume, 0.0, 1.0, func(v: float) -> void:
		GameState.music_volume = v
		AudioManager.apply_volumes()
		GameState.save_now()
	))

	# SFX Volume
	vb.add_child(_make_slider_row("SFX & Voices", GameState.sfx_volume, 0.0, 1.0, func(v: float) -> void:
		GameState.sfx_volume = v
		AudioManager.apply_volumes()
		GameState.save_now()
	))

	# Camera Sensitivity
	vb.add_child(_make_slider_row("Camera Speed", GameState.camera_sensitivity, 0.4, 2.2, func(v: float) -> void:
		GameState.camera_sensitivity = v
		GameState.save_now()
	))


func _make_slider_row(label_text: String, cur_val: float, min_v: float, max_v: float, on_change: Callable) -> HBoxContainer:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	var l := Label.new()
	l.text = label_text
	l.custom_minimum_size = Vector2(160, 0)
	UITheme.style_hud_label(l, 18)
	hb.add_child(l)
	var sl := HSlider.new()
	sl.min_value = min_v
	sl.max_value = max_v
	sl.step = 0.05
	sl.value = cur_val
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sl.value_changed.connect(on_change)
	hb.add_child(sl)
	return hb
