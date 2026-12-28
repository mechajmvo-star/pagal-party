class_name Stickman
extends CharacterBody3D

signal slapped_target(attacker: Stickman, target: Node3D)
signal slipped_on_banana(victim: Stickman)
signal knocked_out(victim: Stickman, last_hitter: Stickman)
signal passed_bomb(from_player: Stickman, to_player: Stickman)

@export var move_speed: float = 8.4
@export var jump_velocity: float = 10.2
@export var gravity: float = 24.0
@export var is_player: bool = false
@export var preview_mode: bool = false

var display_name: String = "Stickman"
var costume_id: String = "red"
var hat_id: String = "none"
var glasses_id: String = "none"
var dance_id: String = "disco"

var score: float = 0.0
var kos: int = 0
var alive: bool = true
var finished_race: bool = false
var finish_time: float = 0.0
var on_ice: bool = false
var has_bomb: bool = false
var bomb_pass_cooldown: float = 0.0
var holding_chicken: Node3D = null
var grabbed_target: Stickman = null
var grabbed_by: Stickman = null
var last_hitter: Stickman = null
var last_hit_time: float = 0.0

# Combat / physics timers
var ragdoll_timer: float = 0.0
var slap_cooldown: float = 0.0
var slap_anim_timer: float = 0.0
var emote_timer: float = 0.0
var expression_timer: float = 0.0
var current_expression: String = "happy"
var hit_flash_timer: float = 0.0
var external_vel: Vector3 = Vector3.ZERO
var _walk_phase: float = 0.0
var _bubble_timer: float = 0.0
var _ai_think_timer: float = 0.0
var _ai_wander_dir: Vector3 = Vector3.FORWARD

# Visual rig references
var visual_root: Node3D
var torso_mesh: MeshInstance3D
var head_node: Node3D
var head_mesh: MeshInstance3D
var left_arm: Node3D
var right_arm: Node3D
var left_leg: Node3D
var right_leg: Node3D
var hat_mount: Node3D
var glasses_mount: Node3D
var cape_mesh: MeshInstance3D
var face_root: Node3D
var eye_l: MeshInstance3D
var eye_r: MeshInstance3D
var brow_l: MeshInstance3D
var brow_r: MeshInstance3D
var mouth_mesh: MeshInstance3D
var teeth_mesh: MeshInstance3D
var stars_pivot: Node3D
var bomb_visual: Node3D
var crown_indicator: Node3D
var name_label: Label3D
var bubble_label: Label3D

var _body_mat: StandardMaterial3D
var _accent_mat: StandardMaterial3D
var _head_mat: StandardMaterial3D
var _arena_ref: Node = null


func _ready() -> void:
	_build_visual_rig()
	apply_cosmetics(costume_id, hat_id, glasses_id, dance_id)
	if name_label != null:
		name_label.text = display_name


func setup(p_name: String, p_is_player: bool, p_costume: String, p_hat: String, p_glasses: String, p_dance: String, p_arena: Node = null) -> void:
	display_name = p_name
	is_player = p_is_player
	costume_id = p_costume
	hat_id = p_hat
	glasses_id = p_glasses
	dance_id = p_dance
	_arena_ref = p_arena
	if is_inside_tree():
		if name_label != null:
			name_label.text = display_name
		apply_cosmetics(costume_id, hat_id, glasses_id, dance_id)


func _make_mat(col: Color, rough: float = 0.36, metallic: float = 0.06, outlined: bool = true) -> StandardMaterial3D:
	return MapBuilder.make_mat(col, rough, metallic, Color.BLACK, 0.0, outlined, 0.025)


func _build_visual_rig() -> void:
	if visual_root != null:
		return
	visual_root = Node3D.new()
	visual_root.name = "VisualRoot"
	add_child(visual_root)

	_body_mat = _make_mat(Color(0.95, 0.25, 0.3), 0.34, 0.06, true)
	_accent_mat = _make_mat(Color(1.0, 0.85, 0.2), 0.30, 0.12, true)
	_head_mat = _make_mat(Color(1.0, 0.94, 0.86), 0.32, 0.02, true)
	var dark_mat := _make_mat(Color(0.06, 0.06, 0.10), 0.18, 0.05, false)

	# Torso (stylized capsule stickman body)
	torso_mesh = MeshInstance3D.new()
	var t_cap := CapsuleMesh.new()
	t_cap.radius = 0.24
	t_cap.height = 0.88
	torso_mesh.mesh = t_cap
	torso_mesh.material_override = _body_mat
	torso_mesh.position = Vector3(0, 1.02, 0)
	visual_root.add_child(torso_mesh)

	# Belly belt / accent stripe
	var belt := MeshInstance3D.new()
	var b_cyl := CylinderMesh.new()
	b_cyl.top_radius = 0.258
	b_cyl.bottom_radius = 0.258
	b_cyl.height = 0.14
	belt.mesh = b_cyl
	belt.material_override = _accent_mat
	belt.position = Vector3(0, 0.86, 0)
	visual_root.add_child(belt)

	# Optional superhero cape (shown on "hero" costume)
	cape_mesh = MeshInstance3D.new()
	var cape_box := BoxMesh.new()
	cape_box.size = Vector3(0.54, 0.78, 0.05)
	cape_mesh.mesh = cape_box
	cape_mesh.material_override = _accent_mat
	cape_mesh.position = Vector3(0, 0.96, 0.26)
	cape_mesh.rotation_degrees = Vector3(14, 0, 0)
	cape_mesh.visible = false
	visual_root.add_child(cape_mesh)

	# Head
	head_node = Node3D.new()
	head_node.position = Vector3(0, 1.66, 0)
	visual_root.add_child(head_node)

	head_mesh = MeshInstance3D.new()
	var h_sph := SphereMesh.new()
	h_sph.radius = 0.34
	h_sph.height = 0.68
	head_mesh.mesh = h_sph
	head_mesh.material_override = _head_mat
	head_node.add_child(head_mesh)

	# Sharp Expressive Cartoon Face (facing -Z forward)
	face_root = Node3D.new()
	face_root.position = Vector3(0, 0.0, -0.305)
	head_node.add_child(face_root)

	var eye_white_mat := _make_mat(Color(1.0, 1.0, 1.0), 0.15, 0.0, false)
	var shine_mat := StandardMaterial3D.new()
	shine_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shine_mat.albedo_color = Color.WHITE
	var cheek_mat := _make_mat(Color(1.0, 0.56, 0.62), 0.4, 0.0, false)

	for side in [-1.0, 1.0]:
		# Crisp dark eye rim
		var eye_rim := MeshInstance3D.new()
		var er := SphereMesh.new()
		er.radius = 0.094
		er.height = 0.188
		eye_rim.mesh = er
		eye_rim.scale = Vector3(1.0, 1.08, 0.42)
		eye_rim.material_override = dark_mat
		eye_rim.position = Vector3(side * 0.115, 0.055, -0.002)
		face_root.add_child(eye_rim)

		# Bright white sclera
		var eye_bg := MeshInstance3D.new()
		var es := SphereMesh.new()
		es.radius = 0.082
		es.height = 0.164
		eye_bg.mesh = es
		eye_bg.scale = Vector3(1.0, 1.08, 0.45)
		eye_bg.material_override = eye_white_mat
		eye_bg.position = Vector3(side * 0.115, 0.055, -0.015)
		face_root.add_child(eye_bg)

		# Sharp dark pupil
		var pupil := MeshInstance3D.new()
		var ps := SphereMesh.new()
		ps.radius = 0.044
		ps.height = 0.088
		pupil.mesh = ps
		pupil.scale = Vector3(1.0, 1.08, 0.55)
		pupil.material_override = dark_mat
		pupil.position = Vector3(side * 0.112, 0.052, -0.046)
		face_root.add_child(pupil)

		# Glossy specular catchlight dot in pupil!
		var glint := MeshInstance3D.new()
		var gs := SphereMesh.new()
		gs.radius = 0.016
		gs.height = 0.032
		glint.mesh = gs
		glint.material_override = shine_mat
		glint.position = Vector3(0.016, 0.018, -0.024)
		pupil.add_child(glint)

		# Expressive Cartoon Eyebrow!
		var brow := MeshInstance3D.new()
		var bcap := CapsuleMesh.new()
		bcap.radius = 0.022
		bcap.height = 0.15
		brow.mesh = bcap
		brow.material_override = dark_mat
		brow.rotation_degrees = Vector3(0, 0, 90.0 + side * 8.0)
		brow.position = Vector3(side * 0.115, 0.175, -0.024)
		face_root.add_child(brow)

		# Subtle rosy cheek dot
		var cheek := MeshInstance3D.new()
		var ch := SphereMesh.new()
		ch.radius = 0.042
		ch.height = 0.084
		cheek.mesh = ch
		cheek.scale = Vector3(1.2, 0.72, 0.35)
		cheek.material_override = cheek_mat
		cheek.position = Vector3(side * 0.195, -0.042, 0.018)
		face_root.add_child(cheek)

		if side < 0:
			eye_l = pupil
			brow_l = brow
		else:
			eye_r = pupil
			brow_r = brow

	# Clean expressive cartoon mouth (dark rounded mouth + bright white smile teeth!)
	mouth_mesh = MeshInstance3D.new()
	var m_sph := SphereMesh.new()
	m_sph.radius = 0.078
	m_sph.height = 0.156
	mouth_mesh.mesh = m_sph
	mouth_mesh.scale = Vector3(1.32, 0.66, 0.35)
	mouth_mesh.material_override = _make_mat(Color(0.22, 0.04, 0.08), 0.25, 0.0, false)
	mouth_mesh.position = Vector3(0, -0.098, -0.018)
	face_root.add_child(mouth_mesh)

	teeth_mesh = MeshInstance3D.new()
	var t_cap_m := CapsuleMesh.new()
	t_cap_m.radius = 0.024
	t_cap_m.height = 0.12
	teeth_mesh.mesh = t_cap_m
	teeth_mesh.rotation_degrees = Vector3(0, 0, 90)
	teeth_mesh.material_override = eye_white_mat
	teeth_mesh.position = Vector3(0, 0.022, -0.048)
	mouth_mesh.add_child(teeth_mesh)

	hat_mount = Node3D.new()
	hat_mount.position = Vector3(0, 0.31, 0)
	head_node.add_child(hat_mount)

	glasses_mount = Node3D.new()
	glasses_mount.position = Vector3(0, 0.055, -0.35)
	head_node.add_child(glasses_mount)

	# Dizzy stars (shown when slipped/stunned)
	stars_pivot = Node3D.new()
	stars_pivot.position = Vector3(0, 0.48, 0)
	stars_pivot.visible = false
	head_node.add_child(stars_pivot)
	var star_mat := MapBuilder.make_mat(Color(1.0, 0.92, 0.15), 0.2, 0.0, Color(1.0, 0.85, 0.1), 1.0, true, 0.02)
	for i in range(3):
		var st := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.075
		sm.height = 0.15
		st.mesh = sm
		st.material_override = star_mat
		var ang := i * TAU / 3.0
		st.position = Vector3(cos(ang) * 0.36, 0, sin(ang) * 0.36)
		stars_pivot.add_child(st)

	# Arms
	left_arm = _build_limb(Vector3(-0.34, 1.24, 0), 0.09, 0.54, true)
	right_arm = _build_limb(Vector3(0.34, 1.24, 0), 0.09, 0.54, true)
	# Legs
	left_leg = _build_limb(Vector3(-0.14, 0.62, 0), 0.10, 0.58, false)
	right_leg = _build_limb(Vector3(0.14, 0.62, 0), 0.10, 0.58, false)

	# Bomb overhead visual (hidden unless has_bomb)
	bomb_visual = Node3D.new()
	bomb_visual.position = Vector3(0, 2.55, 0)
	bomb_visual.visible = false
	add_child(bomb_visual)
	var b_sph := MeshInstance3D.new()
	var bs := SphereMesh.new()
	bs.radius = 0.38
	bs.height = 0.76
	b_sph.mesh = bs
	b_sph.material_override = _make_mat(Color(0.12, 0.12, 0.16), 0.25, 0.3)
	bomb_visual.add_child(b_sph)
	var spark := MeshInstance3D.new()
	var ss := SphereMesh.new()
	ss.radius = 0.14
	ss.height = 0.28
	spark.mesh = ss
	var sp_mat := _make_mat(Color(1.0, 0.35, 0.1))
	sp_mat.emission_enabled = true
	sp_mat.emission = Color(1.0, 0.45, 0.05)
	sp_mat.emission_energy_multiplier = 2.0
	spark.material_override = sp_mat
	spark.position = Vector3(0, 0.44, 0)
	bomb_visual.add_child(spark)

	# Leader crown floating indicator
	crown_indicator = Node3D.new()
	crown_indicator.position = Vector3(0, 2.38, 0)
	crown_indicator.visible = false
	add_child(crown_indicator)
	var cr_cyl := MeshInstance3D.new()
	var cc := CylinderMesh.new()
	cc.top_radius = 0.22
	cc.bottom_radius = 0.16
	cc.height = 0.18
	cr_cyl.mesh = cc
	var cr_mat := _make_mat(Color(1.0, 0.84, 0.12), 0.2, 0.5)
	cr_mat.emission_enabled = true
	cr_mat.emission = Color(1.0, 0.78, 0.1)
	cr_mat.emission_energy_multiplier = 0.5
	cr_cyl.material_override = cr_mat
	crown_indicator.add_child(cr_cyl)

	# Floating Nameplate
	name_label = Label3D.new()
	name_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	name_label.position = Vector3(0, 2.32, 0)
	name_label.font_size = 38
	name_label.outline_size = 10
	name_label.modulate = Color(1.0, 0.96, 0.55) if is_player else Color.WHITE
	name_label.outline_modulate = Color(0.06, 0.04, 0.14)
	name_label.no_depth_test = false
	name_label.pixel_size = 0.0065
	add_child(name_label)

	# Comedy Speech Bubble
	bubble_label = Label3D.new()
	bubble_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	bubble_label.position = Vector3(0, 2.75, 0)
	bubble_label.font_size = 44
	bubble_label.outline_size = 12
	bubble_label.modulate = Color(1.0, 0.9, 0.15)
	bubble_label.outline_modulate = Color(0.12, 0.04, 0.2)
	bubble_label.pixel_size = 0.0075
	bubble_label.visible = false
	add_child(bubble_label)


func _build_limb(pivot_pos: Vector3, radius: float, length: float, is_arm: bool) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = pivot_pos
	visual_root.add_child(pivot)

	var mesh_inst := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = radius
	cap.height = length
	mesh_inst.mesh = cap
	mesh_inst.material_override = _body_mat
	mesh_inst.position = Vector3(0, -length * 0.45, 0)
	pivot.add_child(mesh_inst)

	var end_inst := MeshInstance3D.new()
	if is_arm:
		var glove := SphereMesh.new()
		glove.radius = 0.135
		glove.height = 0.27
		end_inst.mesh = glove
		end_inst.material_override = _accent_mat
		end_inst.position = Vector3(0, -length * 0.92, 0)
	else:
		var shoe := CapsuleMesh.new()
		shoe.radius = 0.095
		shoe.height = 0.30
		end_inst.mesh = shoe
		end_inst.rotation_degrees = Vector3(90, 0, 0)
		end_inst.material_override = _accent_mat
		end_inst.position = Vector3(0, -length * 0.94, -0.05)
	pivot.add_child(end_inst)
	return pivot


func apply_cosmetics(p_costume: String, p_hat: String, p_glasses: String, p_dance: String) -> void:
	costume_id = p_costume
	hat_id = p_hat
	glasses_id = p_glasses
	dance_id = p_dance
	if visual_root == null:
		return

	var cdata: Dictionary = GameState.get_costume_data(costume_id)
	_body_mat.albedo_color = cdata["color"]
	_accent_mat.albedo_color = cdata["accent"]
	_head_mat.albedo_color = Color(0.98, 0.98, 1.0) if costume_id == "panda" else Color(1.0, 0.92, 0.82)
	cape_mesh.visible = (costume_id == "hero")
	if name_label != null:
		name_label.modulate = Color(1.0, 0.94, 0.28) if is_player else Color.WHITE

	# Rebuild Hat
	for c in hat_mount.get_children():
		c.queue_free()
	match hat_id:
		"party_cone":
			var m := MeshInstance3D.new()
			var cone := CylinderMesh.new()
			cone.top_radius = 0.02
			cone.bottom_radius = 0.24
			cone.height = 0.44
			m.mesh = cone
			m.material_override = _make_mat(Color(0.98, 0.25, 0.65))
			m.position = Vector3(0, 0.18, 0)
			hat_mount.add_child(m)
			var pom := MeshInstance3D.new()
			var ps := SphereMesh.new()
			ps.radius = 0.08
			ps.height = 0.16
			pom.mesh = ps
			pom.material_override = _make_mat(Color(1.0, 0.92, 0.18))
			pom.position = Vector3(0, 0.42, 0)
			hat_mount.add_child(pom)
		"crown":
			var base := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.26
			cyl.bottom_radius = 0.21
			cyl.height = 0.22
			base.mesh = cyl
			base.material_override = _make_mat(Color(1.0, 0.82, 0.12), 0.2, 0.6)
			base.position = Vector3(0, 0.09, 0)
			hat_mount.add_child(base)
			var gem := MeshInstance3D.new()
			var gs := SphereMesh.new()
			gs.radius = 0.06
			gs.height = 0.12
			gem.mesh = gs
			gem.material_override = _make_mat(Color(0.95, 0.15, 0.25), 0.15)
			gem.position = Vector3(0, 0.12, -0.23)
			hat_mount.add_child(gem)
		"cowboy":
			var brim := MeshInstance3D.new()
			var bc := CylinderMesh.new()
			bc.top_radius = 0.44
			bc.bottom_radius = 0.44
			bc.height = 0.06
			brim.mesh = bc
			brim.material_override = _make_mat(Color(0.55, 0.32, 0.14))
			hat_mount.add_child(brim)
			var top := MeshInstance3D.new()
			var tc := CylinderMesh.new()
			tc.top_radius = 0.22
			tc.bottom_radius = 0.26
			tc.height = 0.26
			top.mesh = tc
			top.material_override = _make_mat(Color(0.48, 0.26, 0.10))
			top.position = Vector3(0, 0.14, 0)
			hat_mount.add_child(top)
		"chef":
			var puff := MeshInstance3D.new()
			var ps := SphereMesh.new()
			ps.radius = 0.28
			ps.height = 0.42
			puff.mesh = ps
			puff.material_override = _make_mat(Color(0.98, 0.98, 1.0))
			puff.position = Vector3(0, 0.24, 0)
			hat_mount.add_child(puff)
			var band := MeshInstance3D.new()
			var bc := CylinderMesh.new()
			bc.top_radius = 0.23
			bc.bottom_radius = 0.23
			bc.height = 0.16
			band.mesh = bc
			band.material_override = _make_mat(Color(0.92, 0.92, 0.96))
			band.position = Vector3(0, 0.06, 0)
			hat_mount.add_child(band)
		"banana_hat":
			var ban := MeshInstance3D.new()
			var cap := CapsuleMesh.new()
			cap.radius = 0.12
			cap.height = 0.56
			ban.mesh = cap
			ban.material_override = _make_mat(Color(1.0, 0.88, 0.12))
			ban.rotation_degrees = Vector3(0, 0, 58)
			ban.position = Vector3(0, 0.14, 0)
			hat_mount.add_child(ban)
		"viking":
			var helm := MeshInstance3D.new()
			var hs := SphereMesh.new()
			hs.radius = 0.34
			hs.height = 0.34
			helm.mesh = hs
			helm.material_override = _make_mat(Color(0.55, 0.58, 0.64), 0.3, 0.5)
			helm.position = Vector3(0, -0.02, 0)
			hat_mount.add_child(helm)
			for side in [-1.0, 1.0]:
				var horn := MeshInstance3D.new()
				var hc := CylinderMesh.new()
				hc.top_radius = 0.02
				hc.bottom_radius = 0.08
				hc.height = 0.34
				horn.mesh = hc
				horn.material_override = _make_mat(Color(0.98, 0.94, 0.8))
				horn.position = Vector3(side * 0.32, 0.12, 0)
				horn.rotation_degrees = Vector3(0, 0, -side * 42)
				hat_mount.add_child(horn)
		"halo":
			var halo := MeshInstance3D.new()
			var tor := TorusMesh.new()
			tor.inner_radius = 0.20
			tor.outer_radius = 0.28
			halo.mesh = tor
			var hm := _make_mat(Color(1.0, 0.92, 0.25), 0.15)
			hm.emission_enabled = true
			hm.emission = Color(1.0, 0.88, 0.2)
			hm.emission_energy_multiplier = 1.2
			halo.material_override = hm
			halo.position = Vector3(0, 0.24, 0)
			hat_mount.add_child(halo)

	# Rebuild Glasses
	for c in glasses_mount.get_children():
		c.queue_free()
	match glasses_id:
		"shades":
			var bar := MeshInstance3D.new()
			var b := BoxMesh.new()
			b.size = Vector3(0.42, 0.12, 0.06)
			bar.mesh = b
			bar.material_override = _make_mat(Color(0.06, 0.06, 0.1), 0.1, 0.4)
			glasses_mount.add_child(bar)
		"nerd":
			var mat := _make_mat(Color(0.12, 0.12, 0.16))
			for side in [-1.0, 1.0]:
				var ring := MeshInstance3D.new()
				var tm := TorusMesh.new()
				tm.inner_radius = 0.06
				tm.outer_radius = 0.095
				ring.mesh = tm
				ring.material_override = mat
				ring.rotation_degrees = Vector3(90, 0, 0)
				ring.position = Vector3(side * 0.12, 0, 0)
				glasses_mount.add_child(ring)
		"star":
			var mat := _make_mat(Color(1.0, 0.86, 0.12))
			for side in [-1.0, 1.0]:
				var lens := MeshInstance3D.new()
				var bm := BoxMesh.new()
				bm.size = Vector3(0.15, 0.15, 0.05)
				lens.mesh = bm
				lens.material_override = mat
				lens.rotation_degrees = Vector3(0, 0, 45)
				lens.position = Vector3(side * 0.12, 0, 0)
				glasses_mount.add_child(lens)
		"visor":
			var vis := MeshInstance3D.new()
			var vb := BoxMesh.new()
			vb.size = Vector3(0.44, 0.11, 0.07)
			vis.mesh = vb
			var vm := _make_mat(Color(0.15, 0.92, 1.0), 0.1)
			vm.emission_enabled = true
			vm.emission = Color(0.1, 0.85, 1.0)
			vm.emission_energy_multiplier = 1.2
			vis.material_override = vm
			glasses_mount.add_child(vis)


func set_expression(expr: String, duration: float = 1.0) -> void:
	current_expression = expr
	expression_timer = duration
	if mouth_mesh == null or eye_l == null or eye_r == null:
		return
	match expr:
		"hit", "dizzy":
			mouth_mesh.scale = Vector3(0.95, 1.35, 0.35)
			if teeth_mesh != null:
				teeth_mesh.visible = false
			eye_l.scale = Vector3(1.4, 0.55, 0.55)
			eye_r.scale = Vector3(1.4, 0.55, 0.55)
			if brow_l != null and brow_r != null:
				brow_l.rotation_degrees = Vector3(0, 0, 112.0)
				brow_r.rotation_degrees = Vector3(0, 0, 68.0)
				brow_l.position.y = 0.20
				brow_r.position.y = 0.20
		"angry":
			mouth_mesh.scale = Vector3(1.45, 0.92, 0.35)
			if teeth_mesh != null:
				teeth_mesh.visible = true
			eye_l.scale = Vector3(1.15, 0.78, 0.55)
			eye_r.scale = Vector3(1.15, 0.78, 0.55)
			if brow_l != null and brow_r != null:
				brow_l.rotation_degrees = Vector3(0, 0, 66.0)
				brow_r.rotation_degrees = Vector3(0, 0, 114.0)
				brow_l.position.y = 0.165
				brow_r.position.y = 0.165
		_:
			mouth_mesh.scale = Vector3(1.32, 0.66, 0.35)
			if teeth_mesh != null:
				teeth_mesh.visible = true
			eye_l.scale = Vector3(1.0, 1.08, 0.55)
			eye_r.scale = Vector3(1.0, 1.08, 0.55)
			if brow_l != null and brow_r != null:
				brow_l.rotation_degrees = Vector3(0, 0, 82.0)
				brow_r.rotation_degrees = Vector3(0, 0, 98.0)
				brow_l.position.y = 0.178
				brow_r.position.y = 0.178


func show_callout(text: String, duration: float = 1.2) -> void:
	if bubble_label == null:
		return
	bubble_label.text = text
	bubble_label.visible = true
	bubble_label.scale = Vector3(0.35, 0.35, 0.35)
	_bubble_timer = duration
	if is_inside_tree():
		var tw := create_tween()
		tw.tween_property(bubble_label, "scale", Vector3(1.15, 1.15, 1.15), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(bubble_label, "scale", Vector3.ONE, 0.10)


func trigger_emote() -> void:
	if ragdoll_timer > 0.0:
		return
	emote_timer = 2.0
	set_expression("happy", 2.0)
	if is_player:
		var line := AudioManager.play_comedy_voice("emote", true)
		show_callout(line, 1.5)
	else:
		show_callout(GameState.COMEDY_CALLOUTS[randi() % GameState.COMEDY_CALLOUTS.size()], 1.3)


func apply_knockback(impulse: Vector3, stun_time: float = 0.75, attacker: Stickman = null, expr: String = "hit") -> void:
	if grabbed_by != null:
		grabbed_by.release_grab(false)
	if grabbed_target != null:
		release_grab(false)
	external_vel += impulse
	velocity.y = maxf(velocity.y, impulse.y)
	ragdoll_timer = maxf(ragdoll_timer, stun_time)
	hit_flash_timer = 0.22
	set_expression(expr, stun_time + 0.4)
	if attacker != null and attacker != self:
		last_hitter = attacker
		last_hit_time = Time.get_ticks_msec() / 1000.0
	# Drop chicken if holding it!
	if holding_chicken != null and is_instance_valid(holding_chicken):
		if holding_chicken.has_method("drop_from_holder"):
			holding_chicken.drop_from_holder(impulse.normalized() * 6.0 + Vector3(0, 5.0, 0))
		holding_chicken = null


func slip_on_banana() -> void:
	if ragdoll_timer > 0.4:
		return
	var fwd := -global_transform.basis.z
	apply_knockback(fwd * 9.5 + Vector3(0, 7.5, 0), 1.15, null, "dizzy")
	show_callout("AIYOO!", 1.25)
	slipped_on_banana.emit(self)
	if is_player:
		GameState.banana_slips += 1


func do_slap() -> void:
	if slap_cooldown > 0.0 or ragdoll_timer > 0.0 or not alive:
		return
	if grabbed_target != null:
		release_grab(true)
		return
	slap_cooldown = 0.48
	slap_anim_timer = 0.28
	set_expression("angry", 0.4)
	AudioManager.play_sfx("slap", 0.14)

	var fwd := -global_transform.basis.z.normalized()
	# Slight lunge forward
	external_vel += fwd * 4.2

	if _arena_ref != null and _arena_ref.has_method("resolve_slap"):
		_arena_ref.resolve_slap(self, global_position + fwd * 1.15, fwd)


func do_grab_or_throw() -> void:
	if ragdoll_timer > 0.0 or not alive:
		return
	if grabbed_target != null:
		release_grab(true)
		return
	if holding_chicken != null:
		# Throw chicken or keep holding
		return
	if _arena_ref != null and _arena_ref.has_method("try_grab_near"):
		_arena_ref.try_grab_near(self)


func grab_stickman(target: Stickman) -> void:
	if target == null or target == self or target.grabbed_by != null:
		return
	grabbed_target = target
	target.grabbed_by = self
	target.set_expression("hit", 2.0)
	var line := "BACHAU!"
	if is_player or target.is_player:
		line = AudioManager.play_comedy_voice("grab", true)
	target.show_callout(line, 1.2)
	AudioManager.play_sfx("grab", 0.1)


func release_grab(do_throw: bool) -> void:
	if grabbed_target == null or not is_instance_valid(grabbed_target):
		grabbed_target = null
		return
	var target := grabbed_target
	grabbed_target = null
	target.grabbed_by = null
	if do_throw:
		var fwd := -global_transform.basis.z.normalized()
		target.global_position = global_position + fwd * 1.1 + Vector3(0, 1.4, 0)
		target.apply_knockback(fwd * 16.5 + Vector3(0, 9.0, 0), 1.0, self, "hit")
		target.show_callout("DHOKA BHAYO!", 1.25)
		AudioManager.play_sfx("throw", 0.12)
		if is_player:
			var line := AudioManager.play_comedy_voice("throw", true)
			show_callout(line, 1.15)
	else:
		target.global_position = global_position + Vector3(0, 1.0, 0)


func set_leader(is_leader: bool) -> void:
	if crown_indicator != null:
		crown_indicator.visible = is_leader and not has_bomb


func _physics_process(delta: float) -> void:
	if preview_mode:
		_animate_preview(delta)
		return
	if not alive:
		return

	# Timers
	if slap_cooldown > 0.0:
		slap_cooldown = maxf(0.0, slap_cooldown - delta)
	if slap_anim_timer > 0.0:
		slap_anim_timer = maxf(0.0, slap_anim_timer - delta)
	if bomb_pass_cooldown > 0.0:
		bomb_pass_cooldown = maxf(0.0, bomb_pass_cooldown - delta)
	if emote_timer > 0.0:
		emote_timer = maxf(0.0, emote_timer - delta)
	if expression_timer > 0.0:
		expression_timer -= delta
		if expression_timer <= 0.0:
			set_expression("happy", 0.0)
	if _bubble_timer > 0.0:
		_bubble_timer -= delta
		if _bubble_timer <= 0.0 and bubble_label != null:
			bubble_label.visible = false
	if hit_flash_timer > 0.0:
		hit_flash_timer -= delta
		_body_mat.emission_enabled = hit_flash_timer > 0.0
		_body_mat.emission = Color(1.0, 0.85, 0.4)
		_body_mat.emission_energy_multiplier = 1.4 if hit_flash_timer > 0.0 else 0.0

	# Bomb visual
	if bomb_visual != null:
		bomb_visual.visible = has_bomb
		if has_bomb:
			var pulse := 1.0 + 0.16 * sin(Time.get_ticks_msec() * 0.025)
			bomb_visual.scale = Vector3.ONE * pulse

	# If currently grabbed by someone else, stay overhead!
	if grabbed_by != null and is_instance_valid(grabbed_by) and grabbed_by.alive:
		global_position = grabbed_by.global_position + Vector3(0, 2.25, 0)
		velocity = Vector3.ZERO
		visual_root.rotation.z = sin(Time.get_ticks_msec() * 0.02) * 0.35
		return
	elif grabbed_by != null:
		grabbed_by = null

	# Gravity
	if not is_on_floor():
		velocity.y -= gravity * delta

	var move_dir := Vector3.ZERO
	var want_jump := false

	if ragdoll_timer > 0.0:
		ragdoll_timer -= delta
		if stars_pivot != null:
			stars_pivot.visible = true
			stars_pivot.rotate_y(delta * 6.5)
	else:
		if stars_pivot != null:
			stars_pivot.visible = false
		if is_player:
			move_dir = _get_player_move_dir()
			want_jump = Input.is_action_just_pressed("jump")
			if Input.is_action_just_pressed("slap"):
				do_slap()
			if Input.is_action_just_pressed("grab"):
				do_grab_or_throw()
			if Input.is_action_just_pressed("emote"):
				trigger_emote()
		else:
			var ai_cmd: Dictionary = _compute_ai_input(delta)
			move_dir = ai_cmd["dir"]
			want_jump = ai_cmd["jump"]
			if ai_cmd["slap"]:
				do_slap()
			if ai_cmd["grab"]:
				do_grab_or_throw()

	var spd := move_speed
	if grabbed_target != null or holding_chicken != null:
		spd *= 0.82
	if has_bomb:
		spd *= 1.12

	var accel := 3.2 if on_ice else 14.0
	var target_vx := move_dir.x * spd + external_vel.x
	var target_vz := move_dir.z * spd + external_vel.z
	velocity.x = lerpf(velocity.x, target_vx, clampf(accel * delta, 0.0, 1.0))
	velocity.z = lerpf(velocity.z, target_vz, clampf(accel * delta, 0.0, 1.0))
	external_vel = external_vel.move_toward(Vector3.ZERO, (8.0 if on_ice else 19.0) * delta)

	if want_jump and is_on_floor() and ragdoll_timer <= 0.0:
		velocity.y = jump_velocity
		emote_timer = 0.0
		if is_player:
			AudioManager.play_sfx("jump", 0.1)

	# Face movement direction smoothly
	if move_dir.length_squared() > 0.04 and ragdoll_timer <= 0.0:
		var target_yaw := atan2(-move_dir.x, -move_dir.z)
		rotation.y = lerp_angle(rotation.y, target_yaw, clampf(12.0 * delta, 0.0, 1.0))

	move_and_slide()

	# Check bomb pass on body touch
	if has_bomb and bomb_pass_cooldown <= 0.0 and _arena_ref != null and _arena_ref.has_method("check_bomb_touch"):
		_arena_ref.check_bomb_touch(self)

	# Update procedural animations
	_animate_gameplay(delta, move_dir)

	# Ring-out check
	if global_position.y < -8.5:
		knocked_out.emit(self, last_hitter)


func _get_player_move_dir() -> Vector3:
	var input_vec := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if _arena_ref != null and _arena_ref.has_method("get_virtual_stick"):
		var vstick: Vector2 = _arena_ref.get_virtual_stick()
		if vstick.length_squared() > 0.02:
			input_vec = vstick
	if input_vec.length_squared() < 0.01:
		return Vector3.ZERO
	var cam_yaw: float = 0.0
	if _arena_ref != null and _arena_ref.has_method("get_camera_yaw"):
		cam_yaw = _arena_ref.get_camera_yaw()
	var basis := Basis(Vector3.UP, cam_yaw)
	var dir := (basis * Vector3(input_vec.x, 0.0, input_vec.y)).normalized()
	return dir


func _compute_ai_input(delta: float) -> Dictionary:
	var res := {"dir": Vector3.ZERO, "jump": false, "slap": false, "grab": false}
	if _arena_ref == null or not _arena_ref.has_method("get_ai_goal"):
		return res
	_ai_think_timer -= delta
	if _ai_think_timer <= 0.0:
		_ai_think_timer = randf_range(0.14, 0.32)
		var goal: Dictionary = _arena_ref.get_ai_goal(self)
		var target_pos: Vector3 = goal.get("target", Vector3.ZERO)
		var to_target := target_pos - global_position
		to_target.y = 0.0
		if to_target.length() > 0.35:
			_ai_wander_dir = to_target.normalized()
		else:
			_ai_wander_dir = Vector3.ZERO
		if goal.get("slap", false) and randf() < 0.55:
			res["slap"] = true
		if goal.get("grab", false) and randf() < 0.3:
			res["grab"] = true
		if goal.get("jump", false) or (is_on_wall() and is_on_floor()):
			res["jump"] = true
	res["dir"] = _ai_wander_dir
	return res


func _animate_gameplay(delta: float, move_dir: Vector3) -> void:
	if visual_root == null:
		return
	if ragdoll_timer > 0.0:
		# Hilarious tumbling ragdoll spin!
		visual_root.rotation.x += delta * 11.0
		visual_root.rotation.z = sin(Time.get_ticks_msec() * 0.018) * 0.8
		left_arm.rotation.x = -2.4
		right_arm.rotation.x = -2.4
		left_leg.rotation.x = 0.8
		right_leg.rotation.x = -0.8
		return

	visual_root.rotation.x = lerp_angle(visual_root.rotation.x, 0.0, clampf(12.0 * delta, 0.0, 1.0))
	visual_root.rotation.z = lerp_angle(visual_root.rotation.z, 0.0, clampf(12.0 * delta, 0.0, 1.0))
	visual_root.position.y = lerpf(visual_root.position.y, 0.0, clampf(12.0 * delta, 0.0, 1.0))

	if emote_timer > 0.0 and move_dir.length_squared() < 0.05:
		_animate_dance(delta)
		return

	var horiz_speed := Vector2(velocity.x, velocity.z).length()
	if not is_on_floor():
		left_arm.rotation.x = -2.1
		right_arm.rotation.x = -2.1
		left_leg.rotation.x = 0.45
		right_leg.rotation.x = -0.35
	elif horiz_speed > 0.6:
		_walk_phase += delta * horiz_speed * 2.1
		var swing := sin(_walk_phase) * 0.85
		left_leg.rotation.x = swing
		right_leg.rotation.x = -swing
		if grabbed_target != null or holding_chicken != null:
			left_arm.rotation.x = -2.7
			right_arm.rotation.x = -2.7
		else:
			left_arm.rotation.x = -swing * 0.85
			right_arm.rotation.x = swing * 0.85
		visual_root.position.y = absf(sin(_walk_phase)) * 0.09
	else:
		_walk_phase += delta * 3.0
		var idle_bob := sin(_walk_phase) * 0.04
		visual_root.position.y = idle_bob
		left_leg.rotation.x = lerpf(left_leg.rotation.x, 0.0, 10.0 * delta)
		right_leg.rotation.x = lerpf(right_leg.rotation.x, 0.0, 10.0 * delta)
		if grabbed_target != null or holding_chicken != null:
			left_arm.rotation.x = -2.7
			right_arm.rotation.x = -2.7
		else:
			left_arm.rotation.x = lerpf(left_arm.rotation.x, 0.08, 10.0 * delta)
			right_arm.rotation.x = lerpf(right_arm.rotation.x, -0.08, 10.0 * delta)

	# Cartoon slap swing override
	if slap_anim_timer > 0.0:
		var t := slap_anim_timer / 0.28
		right_arm.rotation.x = -1.7
		right_arm.rotation.z = lerpf(-1.2, 1.1, 1.0 - t)
		torso_mesh.rotation.y = lerpf(0.5, -0.6, 1.0 - t)
	else:
		right_arm.rotation.z = lerpf(right_arm.rotation.z, 0.0, 14.0 * delta)
		torso_mesh.rotation.y = lerpf(torso_mesh.rotation.y, 0.0, 14.0 * delta)


func _animate_dance(delta: float) -> void:
	_walk_phase += delta * 9.0
	match dance_id:
		"spin":
			visual_root.rotate_y(delta * 10.0)
			left_arm.rotation.z = -1.3
			right_arm.rotation.z = 1.3
		"wiggle":
			visual_root.rotation.z = sin(_walk_phase * 1.4) * 0.35
			left_arm.rotation.z = -0.9 + sin(_walk_phase * 1.4) * 0.5
			right_arm.rotation.z = 0.9 + sin(_walk_phase * 1.4) * 0.5
			left_leg.rotation.x = sin(_walk_phase) * 0.4
			right_leg.rotation.x = -sin(_walk_phase) * 0.4
		"bounce":
			visual_root.position.y = absf(sin(_walk_phase)) * 0.48
			left_arm.rotation.x = -2.4
			right_arm.rotation.x = -2.4
		_:
			# Disco fever!
			visual_root.position.y = absf(sin(_walk_phase)) * 0.14
			visual_root.rotation.z = sin(_walk_phase * 0.5) * 0.18
			left_arm.rotation.x = -2.2 if sin(_walk_phase) > 0.0 else -0.4
			right_arm.rotation.x = -0.4 if sin(_walk_phase) > 0.0 else -2.2
			left_leg.rotation.x = sin(_walk_phase) * 0.45
			right_leg.rotation.x = -sin(_walk_phase) * 0.45


func _animate_preview(delta: float) -> void:
	if visual_root == null:
		return
	if name_label != null:
		name_label.visible = false
	_animate_dance(delta)
