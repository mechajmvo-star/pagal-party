class_name MapBuilder
extends RefCounted

static var _tex_cache: Dictionary = {}
static var _outline_mat_thin: StandardMaterial3D = null
static var _outline_mat_med: StandardMaterial3D = null


static func get_outline_mat(thickness: float = 0.026) -> StandardMaterial3D:
	if thickness <= 0.03:
		if _outline_mat_thin == null:
			_outline_mat_thin = StandardMaterial3D.new()
			_outline_mat_thin.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			_outline_mat_thin.cull_mode = BaseMaterial3D.CULL_FRONT
			_outline_mat_thin.albedo_color = Color(0.06, 0.05, 0.12)
			_outline_mat_thin.grow = true
			_outline_mat_thin.grow_amount = 0.026
		return _outline_mat_thin
	if _outline_mat_med == null:
		_outline_mat_med = StandardMaterial3D.new()
		_outline_mat_med.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_outline_mat_med.cull_mode = BaseMaterial3D.CULL_FRONT
		_outline_mat_med.albedo_color = Color(0.06, 0.05, 0.12)
		_outline_mat_med.grow = true
		_outline_mat_med.grow_amount = 0.055
	return _outline_mat_med


static func make_mat(
	col: Color,
	rough: float = 0.42,
	metallic: float = 0.05,
	emission: Color = Color.BLACK,
	em_energy: float = 0.0,
	outlined: bool = false,
	outline_thickness: float = 0.026
) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metallic
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_TOON
	m.rim_enabled = true
	m.rim = 0.34
	m.rim_tint = 0.5
	if em_energy > 0.0:
		m.emission_enabled = true
		m.emission = emission
		m.emission_energy_multiplier = em_energy
	if outlined:
		m.next_pass = get_outline_mat(outline_thickness)
	return m


static func _make_textured_mat(
	tex: ImageTexture,
	uv_scale: Vector3,
	rough: float = 0.45,
	metallic: float = 0.04,
	triplanar: bool = true
) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.roughness = rough
	m.metallic = metallic
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_TOON
	m.rim_enabled = true
	m.rim = 0.22
	m.rim_tint = 0.4
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if triplanar:
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
	m.uv1_scale = uv_scale
	return m


static func get_grid_texture(base_col: Color, alt_col: Color, line_col: Color, key: String) -> ImageTexture:
	if _tex_cache.has(key):
		return _tex_cache[key]
	var sz := 256
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var half := sz / 2
	for y in range(sz):
		for x in range(sz):
			var is_border: bool = (x < 5 or x >= sz - 5 or y < 5 or y >= sz - 5 or absi(x - half) < 3 or absi(y - half) < 3)
			if is_border:
				img.set_pixel(x, y, line_col)
			else:
				var checker := ((x / half) + (y / half)) % 2 == 0
				var c := base_col if checker else alt_col
				# Subtle crisp top-left inner bevel highlight
				var lx := x % half
				var ly := y % half
				if lx >= 5 and lx <= 9 and ly >= 5 and ly < half - 5:
					c = c.lightened(0.08)
				elif ly >= 5 and ly <= 9 and lx >= 5 and lx < half - 5:
					c = c.lightened(0.08)
				img.set_pixel(x, y, c)
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_tex_cache[key] = tex
	return tex


static func get_hazard_stripe_texture(col_a: Color, col_b: Color, key: String) -> ImageTexture:
	if _tex_cache.has(key):
		return _tex_cache[key]
	var sz := 128
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	for y in range(sz):
		for x in range(sz):
			var stripe := ((x + y) / 24) % 2 == 0
			img.set_pixel(x, y, col_a if stripe else col_b)
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_tex_cache[key] = tex
	return tex


static func get_building_texture(wall_col: Color, win_col: Color, key: String) -> ImageTexture:
	if _tex_cache.has(key):
		return _tex_cache[key]
	var sz := 256
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var frame_col := wall_col.darkened(0.28)
	for y in range(sz):
		for x in range(sz):
			var cx := x % 64
			var cy := y % 64
			if cx >= 12 and cx < 52 and cy >= 10 and cy < 50:
				if cx < 16 or cx >= 48 or cy < 14 or cy >= 46:
					img.set_pixel(x, y, frame_col)
				else:
					# Glossy diagonal reflection on crisp window pane
					var shine := ((cx + cy) > 48 and (cx + cy) < 58)
					img.set_pixel(x, y, win_col.lightened(0.32) if shine else win_col)
			else:
				img.set_pixel(x, y, wall_col)
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_tex_cache[key] = tex
	return tex


static func get_map_palette(map_id: String) -> Dictionary:
	match map_id:
		"crazy_city":
			return {
				"sky_top": Color(0.14, 0.48, 0.96),
				"sky_horizon": Color(0.64, 0.86, 1.0),
				"ground_bottom": Color(0.20, 0.34, 0.56),
				"ambient": Color(0.70, 0.80, 0.96),
				"floor": Color(0.24, 0.28, 0.36),
				"floor_alt": Color(0.30, 0.35, 0.44),
				"floor_line": Color(0.14, 0.17, 0.24),
				"trim": Color(1.0, 0.78, 0.12),
				"prop_a": Color(0.96, 0.28, 0.36),
				"prop_b": Color(0.16, 0.70, 0.98),
				"indoor": false,
			}
		"sky_island":
			return {
				"sky_top": Color(0.10, 0.52, 0.98),
				"sky_horizon": Color(0.66, 0.90, 1.0),
				"ground_bottom": Color(0.32, 0.64, 0.92),
				"ambient": Color(0.72, 0.88, 1.0),
				"floor": Color(0.22, 0.76, 0.32),
				"floor_alt": Color(0.30, 0.84, 0.38),
				"floor_line": Color(0.14, 0.54, 0.22),
				"trim": Color(0.84, 0.54, 0.24),
				"prop_a": Color(0.98, 0.98, 1.0),
				"prop_b": Color(0.98, 0.54, 0.18),
				"indoor": false,
			}
		"banana_factory":
			return {
				"sky_top": Color(0.95, 0.62, 0.16),
				"sky_horizon": Color(1.0, 0.88, 0.54),
				"ground_bottom": Color(0.45, 0.32, 0.14),
				"ambient": Color(0.98, 0.86, 0.62),
				"floor": Color(0.84, 0.66, 0.14),
				"floor_alt": Color(0.92, 0.74, 0.20),
				"floor_line": Color(0.20, 0.18, 0.16),
				"trim": Color(0.16, 0.16, 0.20),
				"prop_a": Color(1.0, 0.90, 0.10),
				"prop_b": Color(0.96, 0.42, 0.12),
				"indoor": false,
			}
		"haunted_house":
			return {
				"sky_top": Color(0.12, 0.08, 0.24),
				"sky_horizon": Color(0.24, 0.16, 0.42),
				"ground_bottom": Color(0.08, 0.05, 0.16),
				"ambient": Color(0.46, 0.36, 0.68),
				"floor": Color(0.26, 0.18, 0.38),
				"floor_alt": Color(0.34, 0.24, 0.48),
				"floor_line": Color(0.14, 0.09, 0.22),
				"trim": Color(1.0, 0.52, 0.10),
				"prop_a": Color(1.0, 0.54, 0.08),
				"prop_b": Color(0.48, 0.90, 0.34),
				"indoor": true,
			}
		"giant_kitchen":
			return {
				"sky_top": Color(0.96, 0.68, 0.56),
				"sky_horizon": Color(1.0, 0.92, 0.84),
				"ground_bottom": Color(0.76, 0.58, 0.48),
				"ambient": Color(0.96, 0.90, 0.84),
				"floor": Color(0.94, 0.90, 0.84),
				"floor_alt": Color(0.26, 0.30, 0.38),
				"floor_line": Color(0.16, 0.16, 0.22),
				"trim": Color(0.96, 0.24, 0.32),
				"prop_a": Color(0.18, 0.68, 0.96),
				"prop_b": Color(1.0, 0.78, 0.14),
				"indoor": false,
			}
		_:
			# ice_arena
			return {
				"sky_top": Color(0.18, 0.58, 0.96),
				"sky_horizon": Color(0.76, 0.94, 1.0),
				"ground_bottom": Color(0.32, 0.62, 0.86),
				"ambient": Color(0.76, 0.92, 1.0),
				"floor": Color(0.62, 0.88, 0.98),
				"floor_alt": Color(0.76, 0.94, 1.0),
				"floor_line": Color(0.30, 0.64, 0.88),
				"trim": Color(0.18, 0.54, 0.94),
				"prop_a": Color(0.88, 0.97, 1.0),
				"prop_b": Color(0.24, 0.72, 0.98),
				"indoor": false,
			}


static func clear_cache() -> void:
	_tex_cache.clear()
	_outline_mat_thin = null
	_outline_mat_med = null


static func configure_environment(world_env: WorldEnvironment, dir_light: DirectionalLight3D, map_id: String) -> void:
	var pal := get_map_palette(map_id)
	var env := Environment.new()
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 0.96

	if pal["indoor"]:
		env.background_mode = Environment.BG_COLOR
		env.background_color = pal["sky_top"]
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = pal["ambient"]
		env.ambient_light_energy = 0.36
	else:
		var sky_mat := ProceduralSkyMaterial.new()
		sky_mat.sky_top_color = pal["sky_top"]
		sky_mat.sky_horizon_color = pal["sky_horizon"]
		sky_mat.sky_curve = 0.18
		sky_mat.ground_bottom_color = pal["ground_bottom"]
		sky_mat.ground_horizon_color = pal["sky_horizon"].darkened(0.08)
		sky_mat.ground_curve = 0.16
		sky_mat.sun_angle_max = 18.0
		sky_mat.sun_curve = 0.12
		var sky := Sky.new()
		sky.sky_material = sky_mat
		env.background_mode = Environment.BG_SKY
		env.sky = sky
		env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
		env.ambient_light_sky_contribution = 0.48
		env.ambient_light_color = pal["ambient"]
		env.ambient_light_energy = 0.32

	# Keep distant objects crystal clear (no hazy gray fog!)
	env.fog_enabled = false

	# Subtle crisp glow for neon jump pads, crowns, and impact rings
	env.glow_enabled = true
	env.glow_intensity = 0.20
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 1.2

	world_env.environment = env

	# Crisp Key Sun Light with tight, clean shadows
	dir_light.light_energy = 0.88 if pal["indoor"] else 0.96
	dir_light.light_color = Color(0.98, 0.88, 0.78) if pal["indoor"] else Color(1.0, 0.98, 0.92)
	dir_light.shadow_enabled = true
	dir_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	dir_light.directional_shadow_max_distance = 82.0
	dir_light.shadow_bias = 0.03
	dir_light.shadow_normal_bias = 1.2
	dir_light.shadow_blur = 0.65

	# Add a crisp cool rim/fill DirectionalLight3D (no shadows) so 3D depth pops!
	var parent_node := dir_light.get_parent()
	if parent_node != null:
		var rim_light: DirectionalLight3D = parent_node.get_node_or_null("RimLight3D")
		if rim_light == null:
			rim_light = DirectionalLight3D.new()
			rim_light.name = "RimLight3D"
			parent_node.add_child(rim_light)
		rim_light.shadow_enabled = false
		rim_light.light_energy = 0.25
		rim_light.light_color = Color(0.72, 0.86, 1.0)
		rim_light.rotation_degrees = Vector3(-28.0, 145.0, 0.0)


static func build_level(parent: Node3D, mode_id: String, map_id: String) -> Dictionary:
	var pal := get_map_palette(map_id)
	var result := {
		"spawn_points": [] as Array[Vector3],
		"spinning_bars": [] as Array[Node3D],
		"moving_blocks": [] as Array[Dictionary],
		"banana_peels": [] as Array[Node3D],
		"jump_pads": [] as Array[Vector3],
		"finish_z": -78.0,
		"hill_zone": null,
		"arena_radius": 15.0,
	}

	var floor_tex := get_grid_texture(pal["floor"], pal["floor_alt"], pal["floor_line"], "grid_" + map_id)
	var floor_mat := _make_textured_mat(floor_tex, Vector3(0.28, 0.28, 0.28), 0.18 if map_id == "ice_arena" else 0.48)
	var trim_mat := make_mat(pal["trim"], 0.34, 0.1)
	var prop_a_mat := make_mat(pal["prop_a"], 0.36, 0.06)
	var prop_b_mat := make_mat(pal["prop_b"], 0.36, 0.06)

	if mode_id == "crazy_race":
		_build_race_course(parent, floor_mat, trim_mat, prop_a_mat, prop_b_mat, result)
	elif mode_id == "king_of_hill":
		_build_hill_arena(parent, floor_mat, trim_mat, prop_a_mat, result)
	elif mode_id == "slap_battle":
		_build_slap_arena(parent, floor_mat, trim_mat, prop_a_mat, prop_b_mat, result)
	else:
		# Bomb Pass, Chicken Chase, Boss Party -> wide colorful battle arena
		var rad := 17.0 if mode_id == "boss_party" else 15.5
		result["arena_radius"] = rad
		_add_cylinder_platform(parent, Vector3(0, -0.5, 0), rad, 1.0, floor_mat)
		_add_ring_trim(parent, Vector3(0, 0.03, 0), rad - 0.35, rad + 0.30, trim_mat)
		# Crisp inner arena guide ring for distance reading
		_add_ring_trim(parent, Vector3(0, 0.015, 0), rad * 0.48, rad * 0.51, make_mat(Color(1.0, 1.0, 1.0), 0.3))
		# Add 4 fun jump pads around the arena
		for i in range(4):
			var ang := i * PI * 0.5 + PI * 0.25
			var jp := Vector3(cos(ang) * (rad * 0.62), 0.05, sin(ang) * (rad * 0.62))
			_add_jump_pad(parent, jp)
			result["jump_pads"].append(jp)
		# Add 4 cartoon bumper pillars for Bomb Pass / Chicken Chase
		if mode_id != "boss_party":
			for i in range(4):
				var ang := i * PI * 0.5
				var bp := Vector3(cos(ang) * (rad * 0.48), 1.0, sin(ang) * (rad * 0.48))
				_add_box_platform(parent, bp, Vector3(1.8, 2.0, 1.8), prop_a_mat if i % 2 == 0 else prop_b_mat)
		# Spawn points in circle
		for i in range(8):
			var ang := i * TAU / 8.0
			result["spawn_points"].append(Vector3(cos(ang) * 7.0, 0.4, sin(ang) * 7.0))
		# Banana peels
		var peel_count := 9 if map_id == "banana_factory" else 5
		for i in range(peel_count):
			var ang := randf() * TAU
			var dist := randf_range(3.5, rad * 0.78)
			result["banana_peels"].append(_spawn_banana_peel(parent, Vector3(cos(ang) * dist, 0.12, sin(ang) * dist)))

	# Add thematic perimeter scenery so each of the 6 maps feels alive and iconic!
	_build_map_scenery(parent, map_id, mode_id, prop_a_mat, prop_b_mat, trim_mat)
	return result


static func _build_race_course(parent: Node3D, floor_mat: Material, trim_mat: Material, prop_a: Material, prop_b: Material, result: Dictionary) -> void:
	# 3 connected colorful race segments from z = +7 to z = -85
	_add_box_platform(parent, Vector3(0, -0.5, -10), Vector3(13.0, 1.0, 34.0), floor_mat)
	_add_box_platform(parent, Vector3(0, -0.5, -40), Vector3(10.5, 1.0, 26.0), trim_mat)
	_add_box_platform(parent, Vector3(0, -0.5, -69), Vector3(13.0, 1.0, 32.0), floor_mat)

	# Crisp red-white racing curbs along the edges for crystal-clear lane & edge readability
	var curb_tex := get_hazard_stripe_texture(Color(0.96, 0.20, 0.24), Color(0.98, 0.98, 1.0), "curb_rw")
	var curb_mat := _make_textured_mat(curb_tex, Vector3(0.45, 0.45, 0.45), 0.35)
	_add_box_platform(parent, Vector3(-6.75, 0.18, -10.0), Vector3(0.55, 0.36, 34.0), curb_mat)
	_add_box_platform(parent, Vector3(6.75, 0.18, -10.0), Vector3(0.55, 0.36, 34.0), curb_mat)
	_add_box_platform(parent, Vector3(-5.5, 0.18, -40.0), Vector3(0.55, 0.36, 26.0), curb_mat)
	_add_box_platform(parent, Vector3(5.5, 0.18, -40.0), Vector3(0.55, 0.36, 26.0), curb_mat)
	_add_box_platform(parent, Vector3(-6.75, 0.18, -69.0), Vector3(0.55, 0.36, 32.0), curb_mat)
	_add_box_platform(parent, Vector3(6.75, 0.18, -69.0), Vector3(0.55, 0.36, 32.0), curb_mat)

	# Crisp dashed center lane markers down the race course
	var dash_mat := make_mat(Color(1.0, 0.96, 0.72), 0.3)
	for i in range(18):
		var dz := 3.0 - float(i) * 4.5
		var dash := MeshInstance3D.new()
		var db := BoxMesh.new()
		db.size = Vector3(0.28, 0.03, 2.2)
		dash.mesh = db
		dash.material_override = dash_mat
		dash.position = Vector3(0, 0.015, dz)
		parent.add_child(dash)

	# Bold Hazard-Striped Spinning Sweeper Bars!
	var haz_tex := get_hazard_stripe_texture(Color(1.0, 0.84, 0.08), Color(0.12, 0.12, 0.16), "hazard_yb")
	var haz_mat := _make_textured_mat(haz_tex, Vector3(0.7, 0.7, 0.7), 0.3)
	haz_mat.next_pass = get_outline_mat(0.035)
	for sz in [-14.0, -38.0, -60.0]:
		var pivot := Node3D.new()
		pivot.position = Vector3(0, 0.85, sz)
		parent.add_child(pivot)
		var hub := MeshInstance3D.new()
		var hc := CylinderMesh.new()
		hc.top_radius = 0.72
		hc.bottom_radius = 0.84
		hc.height = 1.65
		hub.mesh = hc
		hub.material_override = make_mat(Color(0.95, 0.22, 0.28), 0.3, 0.15, Color.BLACK, 0.0, true, 0.035)
		pivot.add_child(hub)
		var bar := MeshInstance3D.new()
		var bb := BoxMesh.new()
		bb.size = Vector3(9.4, 0.58, 0.58)
		bar.mesh = bb
		bar.material_override = haz_mat
		pivot.add_child(bar)
		result["spinning_bars"].append(pivot)

	# Moving sliding gates with bold hazard stripes!
	for mz in [-26.0, -49.0]:
		var mb := _add_box_platform(parent, Vector3(0, 1.1, mz), Vector3(4.2, 2.2, 1.4), haz_mat)
		result["moving_blocks"].append({"node": mb, "base_z": mz, "speed": 2.4 if mz == -26.0 else -2.9, "amp": 3.8})

	# Jump pads!
	for jp in [Vector3(-3.2, 0.05, -7.0), Vector3(3.2, 0.05, -21.0), Vector3(0.0, 0.05, -44.0), Vector3(-2.5, 0.05, -66.0)]:
		_add_jump_pad(parent, jp)
		result["jump_pads"].append(jp)

	# Banana peels scattered along course!
	for i in range(10):
		var bz := -5.0 - float(i) * 7.0
		var bx := randf_range(-4.0, 4.0)
		result["banana_peels"].append(_spawn_banana_peel(parent, Vector3(bx, 0.12, bz)))

	# Checkered Finish Strip & Finish Arch at z = -78
	result["finish_z"] = -78.0
	var check_tex := get_grid_texture(Color(0.98, 0.98, 1.0), Color(0.10, 0.10, 0.14), Color(0.10, 0.10, 0.14), "checker_bw")
	var check_mat := _make_textured_mat(check_tex, Vector3(0.6, 0.6, 0.6), 0.35)
	var strip := MeshInstance3D.new()
	var sb := BoxMesh.new()
	sb.size = Vector3(12.6, 0.04, 2.2)
	strip.mesh = sb
	strip.material_override = check_mat
	strip.position = Vector3(0, 0.02, -78.0)
	parent.add_child(strip)

	var f_mat := make_mat(Color(1.0, 0.88, 0.15), 0.25, 0.2, Color(1.0, 0.8, 0.1), 0.45, true, 0.04)
	_add_box_platform(parent, Vector3(-5.8, 3.0, -78.0), Vector3(1.1, 6.0, 1.1), f_mat)
	_add_box_platform(parent, Vector3(5.8, 3.0, -78.0), Vector3(1.1, 6.0, 1.1), f_mat)
	_add_box_platform(parent, Vector3(0.0, 5.8, -78.0), Vector3(12.8, 1.25, 1.25), check_mat)
	var flbl := Label3D.new()
	flbl.text = "FINISH LINE!"
	flbl.position = Vector3(0, 5.8, -77.3)
	flbl.font_size = 76
	flbl.outline_size = 16
	flbl.modulate = Color(1.0, 0.96, 0.2)
	flbl.outline_modulate = Color(0.08, 0.04, 0.16)
	parent.add_child(flbl)

	# 8 spawn points at start line
	for i in range(8):
		var col_i := i % 4
		var row_i := i / 4
		result["spawn_points"].append(Vector3(-3.6 + col_i * 2.4, 0.4, 3.0 + row_i * 2.2))


static func _build_slap_arena(parent: Node3D, floor_mat: Material, trim_mat: Material, prop_a: Material, prop_b: Material, result: Dictionary) -> void:
	result["arena_radius"] = 13.5
	_add_cylinder_platform(parent, Vector3(0, -0.5, 0), 13.2, 1.0, floor_mat)
	_add_ring_trim(parent, Vector3(0, 0.03, 0), 12.6, 13.45, trim_mat)
	_add_ring_trim(parent, Vector3(0, 0.015, 0), 6.2, 6.55, make_mat(Color(1.0, 1.0, 1.0), 0.3))

	# 4 small floating satellite platforms with jump pads back to center!
	for i in range(4):
		var ang := i * PI * 0.5
		var pos := Vector3(cos(ang) * 17.5, -0.3, sin(ang) * 17.5)
		_add_cylinder_platform(parent, pos, 3.2, 0.8, prop_a if i % 2 == 0 else prop_b)
		var jp := pos + Vector3(0, 0.45, 0)
		_add_jump_pad(parent, jp)
		result["jump_pads"].append(jp)

	for i in range(8):
		var ang := i * TAU / 8.0
		result["spawn_points"].append(Vector3(cos(ang) * 6.5, 0.4, sin(ang) * 6.5))

	for i in range(6):
		var ang := i * TAU / 6.0 + 0.3
		result["banana_peels"].append(_spawn_banana_peel(parent, Vector3(cos(ang) * 8.2, 0.12, sin(ang) * 8.2)))


static func _build_hill_arena(parent: Node3D, floor_mat: Material, trim_mat: Material, prop_a: Material, result: Dictionary) -> void:
	result["arena_radius"] = 17.5
	# Tier 1 base
	_add_cylinder_platform(parent, Vector3(0, -0.5, 0), 17.5, 1.0, floor_mat)
	_add_ring_trim(parent, Vector3(0, 0.02, 0), 17.0, 17.65, trim_mat)
	# Tier 2 mid mountain
	_add_cylinder_platform(parent, Vector3(0, 0.5, 0), 12.2, 1.2, trim_mat)
	# Tier 3 summit
	_add_cylinder_platform(parent, Vector3(0, 1.6, 0), 7.4, 1.2, prop_a)

	# 4 Jump pads on tier 1 to launch onto summit!
	for i in range(4):
		var ang := i * PI * 0.5
		var jp := Vector3(cos(ang) * 14.5, 0.05, sin(ang) * 14.5)
		_add_jump_pad(parent, jp)
		result["jump_pads"].append(jp)

	# Glowing golden Hill Zone Ring on summit
	var hill := Node3D.new()
	hill.position = Vector3(0, 2.26, 0)
	parent.add_child(hill)
	var ring := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 3.55
	tor.outer_radius = 3.95
	ring.mesh = tor
	ring.material_override = make_mat(Color(1.0, 0.90, 0.14), 0.18, 0.25, Color(1.0, 0.84, 0.1), 1.35)
	hill.add_child(ring)
	result["hill_zone"] = hill

	for i in range(8):
		var ang := i * TAU / 8.0
		result["spawn_points"].append(Vector3(cos(ang) * 13.5, 0.5, sin(ang) * 13.5))

	for i in range(5):
		var ang := i * TAU / 5.0
		result["banana_peels"].append(_spawn_banana_peel(parent, Vector3(cos(ang) * 9.5, 1.15, sin(ang) * 9.5)))


static func _add_box_platform(parent: Node3D, pos: Vector3, sz: Vector3, mat: Material) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.position = pos
	sb.collision_layer = 1
	parent.add_child(sb)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	sb.add_child(mi)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = sz
	cs.shape = bs
	sb.add_child(cs)
	return sb


static func _add_cylinder_platform(parent: Node3D, pos: Vector3, radius: float, height: float, mat: Material) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.position = pos
	sb.collision_layer = 1
	parent.add_child(sb)
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius * 0.96
	cm.height = height
	cm.radial_segments = 36
	mi.mesh = cm
	mi.material_override = mat
	sb.add_child(mi)
	var cs := CollisionShape3D.new()
	var cy := CylinderShape3D.new()
	cy.radius = radius
	cy.height = height
	cs.shape = cy
	sb.add_child(cs)
	return sb


static func _add_ring_trim(parent: Node3D, pos: Vector3, inner_r: float, outer_r: float, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = inner_r
	tor.outer_radius = outer_r
	tor.rings = 36
	mi.mesh = tor
	mi.material_override = mat
	mi.position = pos
	mi.scale = Vector3(1, 0.35, 1)
	parent.add_child(mi)


static func _add_jump_pad(parent: Node3D, pos: Vector3) -> void:
	var base := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.25
	cm.bottom_radius = 1.45
	cm.height = 0.24
	base.mesh = cm
	base.material_override = make_mat(Color(0.12, 0.16, 0.22), 0.3, 0.2, Color.BLACK, 0.0, true, 0.03)
	base.position = pos
	parent.add_child(base)

	var glow_disc := MeshInstance3D.new()
	var dm := CylinderMesh.new()
	dm.top_radius = 0.96
	dm.bottom_radius = 1.02
	dm.height = 0.08
	glow_disc.mesh = dm
	glow_disc.material_override = make_mat(Color(0.16, 0.98, 0.44), 0.2, 0.1, Color(0.12, 0.96, 0.40), 1.15)
	glow_disc.position = pos + Vector3(0, 0.12, 0)
	parent.add_child(glow_disc)


static func _spawn_banana_peel(parent: Node3D, pos: Vector3) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)
	var y_mat := make_mat(Color(1.0, 0.90, 0.08), 0.25, 0.0, Color.BLACK, 0.0, true, 0.025)
	for i in range(3):
		var petal := MeshInstance3D.new()
		var cap := CapsuleMesh.new()
		cap.radius = 0.11
		cap.height = 0.56
		petal.mesh = cap
		petal.material_override = y_mat
		var ang := i * TAU / 3.0
		petal.position = Vector3(cos(ang) * 0.22, 0.08, sin(ang) * 0.22)
		petal.rotation_degrees = Vector3(68, -rad_to_deg(ang), 0)
		root.add_child(petal)
	# Crisp dark stem tip
	var tip := MeshInstance3D.new()
	var tc := CylinderMesh.new()
	tc.top_radius = 0.05
	tc.bottom_radius = 0.08
	tc.height = 0.14
	tip.mesh = tc
	tip.material_override = make_mat(Color(0.32, 0.20, 0.08), 0.5)
	tip.position = Vector3(0, 0.26, 0)
	root.add_child(tip)
	return root


static func _build_map_scenery(parent: Node3D, map_id: String, mode_id: String, prop_a: Material, prop_b: Material, trim_mat: Material) -> void:
	var city_mat_a: Material = null
	var city_mat_b: Material = null
	if map_id == "crazy_city":
		var tex_a := get_building_texture(Color(0.94, 0.34, 0.42), Color(1.0, 0.95, 0.65), "bldg_a")
		var tex_b := get_building_texture(Color(0.18, 0.68, 0.94), Color(0.85, 0.98, 1.0), "bldg_b")
		city_mat_a = _make_textured_mat(tex_a, Vector3(0.26, 0.26, 0.26), 0.4)
		city_mat_b = _make_textured_mat(tex_b, Vector3(0.26, 0.26, 0.26), 0.4)

	var count := 12
	for i in range(count):
		var px: float
		var pz: float
		if mode_id == "crazy_race":
			var side := -1.0 if i % 2 == 0 else 1.0
			var row_idx := i / 2
			px = side * randf_range(16.5, 22.0)
			pz = -4.0 - float(row_idx) * 14.5
		else:
			var ang := i * TAU / float(count)
			px = cos(ang) * 28.0
			pz = sin(ang) * 28.0
		var prop := MeshInstance3D.new()
		match map_id:
			"crazy_city":
				var b := BoxMesh.new()
				var h := randf_range(14.0, 28.0)
				b.size = Vector3(randf_range(5.0, 8.0), h, randf_range(5.0, 8.0))
				prop.mesh = b
				prop.position = Vector3(px, h * 0.3 - 6.0, pz)
				prop.material_override = city_mat_a if i % 2 == 0 else city_mat_b
			"sky_island":
				var s := SphereMesh.new()
				s.radius = randf_range(3.2, 5.5)
				s.height = s.radius * 1.05
				prop.mesh = s
				prop.position = Vector3(px, randf_range(-4.0, 4.0), pz)
				prop.material_override = prop_a
			"banana_factory":
				var c := CylinderMesh.new()
				c.top_radius = 2.4
				c.bottom_radius = 2.4
				c.height = 14.0
				prop.mesh = c
				prop.position = Vector3(px, 2.0, pz)
				prop.material_override = prop_a if i % 2 == 0 else trim_mat
			"haunted_house":
				var p := SphereMesh.new()
				p.radius = 2.4
				p.height = 4.2
				prop.mesh = p
				prop.position = Vector3(px, 0.5, pz)
				prop.material_override = make_mat(Color(0.98, 0.52, 0.08), 0.35, 0.0, Color(1.0, 0.45, 0.05), 0.85, true, 0.05) if i % 2 == 0 else prop_b
			"giant_kitchen":
				var mug := CylinderMesh.new()
				mug.top_radius = 3.0
				mug.bottom_radius = 2.8
				mug.height = 9.0
				prop.mesh = mug
				prop.position = Vector3(px, 1.0, pz)
				prop.material_override = prop_a if i % 2 == 0 else prop_b
			_:
				# ice_arena glacier spires
				var cone := CylinderMesh.new()
				cone.top_radius = 0.25
				cone.bottom_radius = 3.6
				cone.height = randf_range(10.0, 18.0)
				prop.mesh = cone
				prop.position = Vector3(px, 2.0, pz)
				prop.material_override = prop_a if i % 2 == 0 else prop_b
		parent.add_child(prop)
