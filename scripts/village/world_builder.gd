extends Node3D
## Seamless Open-World Village Builder: ಸಿದ್ದನಹಳ್ಳಿ (Siddanahalli) & ಪುರವರ (Puravara)
## Uses real-world OSM road coordinates (ODbL) & Open-Meteo elevation (675–701 m ASL) from world_layout.json.

var world_env: WorldEnvironment
var sun_light: DirectionalLight3D
var sky_mat: ShaderMaterial
var ambience_day: AudioStreamPlayer
var ambience_night: AudioStreamPlayer
var player: CharacterBody3D
var hud: CanvasLayer
var birds: Array[Node3D] = []
var world_layout: Dictionary = {}
var base_elev_min := 675.0
var elev_pts: Array = []
var elev_nlat := 9
var elev_nlon := 11
var elev_lat_min := 13.683
var elev_lat_max := 13.694
var elev_lon_min := 77.293
var elev_lon_max := 77.310
var origin_lat := 13.6889
var origin_lon := 77.3016
var m_per_lat := 110640.0
var m_per_lon := 108156.0
var celebration_banner_node: Node3D = null
var puravara_triggered := false
var rakesh_house: Node3D = null
var street_lamps: Array[OmniLight3D] = []
var street_bulbs: Array[StandardMaterial3D] = []
var tank_water_mat: ShaderMaterial = null
var tank_mirror_vp: SubViewport = null
var tank_mirror_cam: Camera3D = null

# Cached assets
var scene_cache: Dictionary = {}

func _load_glb(path: String) -> PackedScene:
	if not scene_cache.has(path):
		scene_cache[path] = load(path)
	return scene_cache[path] as PackedScene

func _ready() -> void:
	_load_world_layout()
	_setup_atmosphere()
	_setup_terrain_and_roads()
	_build_siddanahalli()
	_build_puravara()
	_build_sports_ground()
	_build_village_tank()
	_build_hero_farmstead()
	_build_power_line()
	_populate_fields_and_vegetation()
	_spawn_vehicles_and_birds()
	_spawn_player_and_npcs()
	_setup_hud_and_audio()
	apply_time_of_day(int(SaveManager.settings.get("time_of_day", 0)))
	_enable_foliage_alpha_double_sided(self)

func _enable_foliage_alpha_double_sided(node: Node) -> void:
	if node is MeshInstance3D and node.mesh:
		for si in range(node.mesh.get_surface_count()):
			var mt: Material = node.get_active_material(si)
			if mt is BaseMaterial3D:
				var nm: String = mt.resource_name.to_lower()
				if "leaf" in nm or "frond" in nm or "grass" in nm:
					mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
					mt.alpha_scissor_threshold = 0.35
					mt.cull_mode = BaseMaterial3D.CULL_DISABLED
				elif "temple_white" in nm:
					mt.albedo_color = Color(0.80, 0.76, 0.68)
					mt.roughness = 0.92
				elif "utility_timberpole" in nm:
					mt.albedo_color = Color(0.32, 0.27, 0.21)
					mt.roughness = 0.92
				elif "hut_thatch" in nm:
					mt.albedo_color = Color(0.76, 0.68, 0.56)
					mt.roughness = 0.96
	for ch in node.get_children():
		_enable_foliage_alpha_double_sided(ch)

func _load_world_layout() -> void:
	var f := FileAccess.open("res://documentation/world_layout.json", FileAccess.READ)
	if f:
		var parsed = JSON.parse_string(f.get_as_text())
		if typeof(parsed) == TYPE_DICTIONARY:
			world_layout = parsed
			origin_lat = float(world_layout.get("origin_lat", origin_lat))
			origin_lon = float(world_layout.get("origin_lon", origin_lon))
			m_per_lat = float(world_layout.get("m_per_lat", m_per_lat))
			m_per_lon = float(world_layout.get("m_per_lon", m_per_lon))
			var eg: Dictionary = world_layout.get("elevation_grid", {})
			elev_pts = eg.get("elevation_m", [])
			elev_nlat = int(eg.get("n_lat", 9))
			elev_nlon = int(eg.get("n_lon", 11))
			elev_lat_min = float(eg.get("lat_min", elev_lat_min))
			elev_lat_max = float(eg.get("lat_max", elev_lat_max))
			elev_lon_min = float(eg.get("lon_min", elev_lon_min))
			elev_lon_max = float(eg.get("lon_max", elev_lon_max))
			if elev_pts.size() > 0:
				base_elev_min = float(elev_pts[0])
				for v in elev_pts:
					if float(v) < base_elev_min: base_elev_min = float(v)
		f.close()

func road_center_z(x: float) -> float:
	# Smooth curve aligned to real OSM ROAD 318745821 (Siddanahalli -324,11 -> Puravara +328,-34)
	var t := clampf((x + 380.0) / 760.0, 0.0, 1.0)
	return lerpf(16.0, -34.0, t) + sin(t * PI * 1.4) * 5.0

func get_height(x: float, z: float) -> float:
	# Real-world gentle rolling plateau elevation (attenuated near flat road & village squares for clean building seating!)
	var raw_h := 0.0
	if elev_pts.size() == elev_nlat * elev_nlon:
		var lat := origin_lat - z / m_per_lat
		var lon := origin_lon + x / m_per_lon
		var u := clampf((lon - elev_lon_min) / (elev_lon_max - elev_lon_min), 0.0, 1.0) * (elev_nlon - 1)
		var v := clampf((lat - elev_lat_min) / (elev_lat_max - elev_lat_min), 0.0, 1.0) * (elev_nlat - 1)
		var j0 := mini(int(u), elev_nlon - 2)
		var i0 := mini(int(v), elev_nlat - 2)
		var fu := u - j0; var fv := v - i0
		var h00 := float(elev_pts[i0 * elev_nlon + j0])
		var h10 := float(elev_pts[i0 * elev_nlon + j0 + 1])
		var h01 := float(elev_pts[(i0 + 1) * elev_nlon + j0])
		var h11 := float(elev_pts[(i0 + 1) * elev_nlon + j0 + 1])
		raw_h = ((h00 * (1.0 - fu) + h10 * fu) * (1.0 - fv) + (h01 * (1.0 - fu) + h11 * fu) * fv - base_elev_min) * 0.22
	# Flatten road corridor, village cores, and sports ground smoothly
	var d_road := absf(z - road_center_z(x))
	var road_flat := smoothstep(4.5, 22.0, d_road)
	var d_pur_road := absf(x - 332.0)
	var pur_flat := smoothstep(5.0, 22.0, d_pur_road)
	var d_spg := Vector2(x, z - 42.0).length()
	var spg_flat := smoothstep(32.0, 52.0, d_spg)
	var d_sid := Vector2(x + 320.0, z - 12.0).length()
	var sid_flat := smoothstep(48.0, 88.0, d_sid)
	var d_pur := Vector2(x - 332.0, z - 10.0).length()
	var pur_core_flat := smoothstep(52.0, 92.0, d_pur)
	# Subtle tank depression south-west of Siddanahalli
	var d_tank := Vector2(x + 280.0, z - 125.0).length()
	var tank_dip := -1.8 * (1.0 - smoothstep(14.0, 32.0, d_tank))
	# Distant scenic Madhugiri rocky hills framing the horizon!
	var rim := smoothstep(320.0, 560.0, maxf(absf(x) * 0.85, absf(z) * 1.45))
	var hills := rim * (14.0 + 10.0 * sin(x * 0.015) * cos(z * 0.019) + 6.0 * sin((x + z) * 0.025))
	return raw_h * road_flat * pur_flat * spg_flat * sid_flat * pur_core_flat + tank_dip + hills

func _setup_atmosphere() -> void:
	world_env = WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new()
	var sh := Shader.new()
	sh.code = """
shader_type sky;
uniform vec3 sky_top : source_color = vec3(0.18, 0.44, 0.80);
uniform vec3 sky_horizon : source_color = vec3(0.84, 0.90, 0.96);
uniform vec3 ground_col : source_color = vec3(0.32, 0.25, 0.16);
uniform vec3 sun_col : source_color = vec3(1.0, 0.94, 0.80);
uniform vec3 cloud_lit : source_color = vec3(1.0, 0.98, 0.95);
uniform vec3 cloud_shade : source_color = vec3(0.68, 0.74, 0.84);
uniform float cloud_cov = 0.52;
float h21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}
float vnoise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = h21(i); float b = h21(i + vec2(1.0, 0.0));
	float c = h21(i + vec2(0.0, 1.0)); float d = h21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}
float fbm(vec2 p) {
	float v = 0.0; float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * vnoise(p);
		p = p * 2.06 + vec2(13.1, 7.7);
		a *= 0.5;
	}
	return v;
}
void sky() {
	vec3 dir = normalize(EYEDIR);
	float elev = clamp(dir.y, 0.0, 1.0);
	vec3 col = mix(sky_horizon, sky_top, pow(elev, 0.52));
	if (dir.y > 0.015) {
		vec2 cuv = dir.xz / (dir.y + 0.22) * 1.45 + vec2(TIME * 0.008, TIME * 0.004);
		float n = fbm(cuv);
		float n2 = fbm(cuv + vec2(0.25, -0.18));
		float c = smoothstep(1.0 - cloud_cov, 1.0 - cloud_cov + 0.24, n);
		float lit = clamp(0.50 + (n - n2) * 2.2, 0.0, 1.0);
		vec3 cc = mix(cloud_shade, cloud_lit, lit);
		float fade = smoothstep(0.01, 0.12, dir.y);
		col = mix(col, cc, c * fade * 0.92);
	} else {
		col = mix(sky_horizon, ground_col, smoothstep(0.015, -0.22, dir.y));
	}
	if (LIGHT0_ENABLED) {
		float sd = max(dot(dir, LIGHT0_DIRECTION), 0.0);
		col += sun_col * pow(sd, 620.0) * 1.8;
		col += sun_col * pow(sd, 18.0) * 0.10;
	}
	COLOR = col;
}
"""
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = sh
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.tonemap_exposure = 1.04
	# Image-Based Lighting (IBL) from live Cumulus Cloud Sky radiance!
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.ssao_enabled = true
	e.ssao_radius = 1.4
	e.ssao_intensity = 1.65
	# Crisp restrained HDR Bloom around sunlit highlights, lamps & TV
	e.glow_enabled = true
	e.glow_hdr_threshold = 1.05
	e.glow_intensity = 0.28
	e.glow_bloom = 0.10
	e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	# Rich photorealistic Karnataka Morning Color Grading!
	e.adjustment_enabled = true
	e.adjustment_brightness = 1.00
	e.adjustment_contrast = 1.12
	e.adjustment_saturation = 1.18
	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color(0.02, 0.02, 0.03), Color(0.51, 0.49, 0.44), Color(1.0, 0.98, 0.92)])
	grad.offsets = PackedFloat32Array([0.0, 0.50, 1.0])
	var gtex := GradientTexture1D.new()
	gtex.gradient = grad; gtex.width = 64
	e.adjustment_color_correction = gtex
	e.fog_enabled = true
	e.fog_density = 0.00048
	e.fog_aerial_perspective = 0.45
	e.volumetric_fog_enabled = false
	world_env.environment = e
	add_child(world_env)

	sun_light = DirectionalLight3D.new()
	sun_light.shadow_enabled = true
	sun_light.directional_shadow_max_distance = 165.0
	sun_light.directional_shadow_blend_splits = true
	sun_light.light_angular_distance = 0.38
	add_child(sun_light)

func apply_time_of_day(tod: int) -> void:
	var e := world_env.environment
	match tod:
		0: # Morning (vivid golden-blue photorealistic Karnataka morning matching reference!)
			sun_light.rotation_degrees = Vector3(-22, 56, 0)
			sun_light.light_color = Color(1.0, 0.90, 0.72)
			sun_light.light_energy = 2.65
			sky_mat.set_shader_parameter("sky_top", Color(0.10, 0.34, 0.78))
			sky_mat.set_shader_parameter("sky_horizon", Color(0.56, 0.74, 0.92))
			sky_mat.set_shader_parameter("ground_col", Color(0.30, 0.22, 0.14))
			sky_mat.set_shader_parameter("sun_col", Color(1.0, 0.94, 0.80))
			sky_mat.set_shader_parameter("cloud_lit", Color(0.98, 0.97, 0.94))
			sky_mat.set_shader_parameter("cloud_shade", Color(0.54, 0.64, 0.78))
			sky_mat.set_shader_parameter("cloud_cov", 0.44)
			e.ambient_light_energy = 0.46
			e.fog_light_color = Color(0.64, 0.78, 0.92)
			e.fog_density = 0.00042
		1: # Noon (bright crisp blue sky Deccan midday sun)
			sun_light.rotation_degrees = Vector3(-68, 22, 0)
			sun_light.light_color = Color(1.0, 0.98, 0.94)
			sun_light.light_energy = 3.05
			sky_mat.set_shader_parameter("sky_top", Color(0.14, 0.40, 0.82))
			sky_mat.set_shader_parameter("sky_horizon", Color(0.78, 0.87, 0.96))
			sky_mat.set_shader_parameter("cloud_cov", 0.42)
			sky_mat.set_shader_parameter("cloud_lit", Color(1.0, 1.0, 1.0))
			sky_mat.set_shader_parameter("cloud_shade", Color(0.72, 0.78, 0.88))
			e.ambient_light_energy = 0.58
			e.fog_light_color = Color(0.78, 0.86, 0.94)
			e.fog_density = 0.00042
		2: # Evening / Golden Sunset (dramatic amber Tumakuru sunset!)
			sun_light.rotation_degrees = Vector3(-13, -64, 0)
			sun_light.light_color = Color(1.0, 0.58, 0.28)
			sun_light.light_energy = 2.4
			sky_mat.set_shader_parameter("sky_top", Color(0.18, 0.24, 0.52))
			sky_mat.set_shader_parameter("sky_horizon", Color(0.98, 0.52, 0.28))
			sky_mat.set_shader_parameter("cloud_lit", Color(1.0, 0.72, 0.45))
			sky_mat.set_shader_parameter("cloud_shade", Color(0.42, 0.26, 0.34))
			sky_mat.set_shader_parameter("cloud_cov", 0.56)
			e.ambient_light_energy = 0.42
			e.fog_light_color = Color(0.94, 0.58, 0.36)
			e.fog_density = 0.0012
		3: # Night (moonlit rural sky + warm village lamps)
			sun_light.rotation_degrees = Vector3(-42, 130, 0)
			sun_light.light_color = Color(0.45, 0.58, 0.86)
			sun_light.light_energy = 0.42
			sky_mat.set_shader_parameter("sky_top", Color(0.02, 0.04, 0.10))
			sky_mat.set_shader_parameter("sky_horizon", Color(0.08, 0.11, 0.18))
			sky_mat.set_shader_parameter("cloud_lit", Color(0.16, 0.20, 0.30))
			sky_mat.set_shader_parameter("cloud_shade", Color(0.05, 0.07, 0.12))
			sky_mat.set_shader_parameter("cloud_cov", 0.38)
			e.ambient_light_energy = 0.18
			e.fog_light_color = Color(0.06, 0.08, 0.14)
			e.fog_density = 0.0016
	if ambience_day and ambience_night:
		ambience_day.volume_db = -80.0 if tod == 3 else -12.0
		ambience_night.volume_db = -10.0 if tod == 3 else -80.0
	# WebGL 2.0 Compatibility renderer runs brighter without Forward+ exposure parity; dial exposure gently on Web only.
	if OS.has_feature("web"):
		e.tonemap_exposure = 0.92 if tod == 3 else 0.72
		if tod != 3:
			sun_light.light_energy *= 0.78
			e.ambient_light_energy *= 0.75
	else:
		e.tonemap_exposure = 1.05
	# Per-time-of-day Color Grading mood!
	match tod:
		0: e.adjustment_contrast = 1.08; e.adjustment_saturation = 1.12; e.adjustment_brightness = 1.00
		1: e.adjustment_contrast = 1.10; e.adjustment_saturation = 1.06; e.adjustment_brightness = 0.98
		2: e.adjustment_contrast = 1.14; e.adjustment_saturation = 1.20; e.adjustment_brightness = 0.98
		3: e.adjustment_contrast = 1.12; e.adjustment_saturation = 0.92; e.adjustment_brightness = 1.04
	# Update emissive village street lamps & temple diya + Rakesh House porch bulb
	for l in street_lamps:
		l.light_energy = 4.6 if tod == 3 else (2.4 if tod == 2 else 0.0)
	for bm in street_bulbs:
		bm.emission_energy_multiplier = 4.5 if tod == 3 else (2.8 if tod == 2 else 0.2)
	if rakesh_house and rakesh_house.has_method("update_time_of_day"):
		rakesh_house.update_time_of_day(tod)

func _setup_terrain_and_roads() -> void:
	# Continuous 1280m x 880m Terrain Mesh with red laterite Tumakuru soil & real elevation!
	var nx := 120
	var nz := 88
	var sx := 1280.0
	var sz := 880.0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for iz in range(nz + 1):
		var z := (float(iz) / nz - 0.5) * sz
		for ix in range(nx + 1):
			var x := (float(ix) / nx - 0.5) * sx
			var y := get_height(x, z)
			st.set_uv(Vector2(x * 0.08, z * 0.08))
			st.add_vertex(Vector3(x, y, z))
	for iz in range(nz):
		for ix in range(nx):
			var a := iz * (nx + 1) + ix
			var b := a + 1
			var c := a + (nx + 1)
			var d := c + 1
			st.add_index(a); st.add_index(b); st.add_index(c)
			st.add_index(b); st.add_index(d); st.add_index(c)
	st.generate_normals()
	var t_mesh := st.commit()
	var t_inst := MeshInstance3D.new()
	t_inst.mesh = t_mesh
	var tm := StandardMaterial3D.new()
	tm.albedo_texture = load("res://assets/textures/env/wet_mud_soil_albedo.png")
	tm.normal_enabled = true
	tm.normal_texture = load("res://assets/textures/env/wet_mud_soil_normal.png")
	tm.normal_scale = 0.40
	tm.roughness = 0.96
	tm.metallic_specular = 0.18
	t_inst.material_override = tm
	add_child(t_inst)

	# Static trimesh collision for terrain
	var t_body := StaticBody3D.new()
	var t_col := CollisionShape3D.new()
	t_col.shape = t_mesh.create_trimesh_shape()
	t_body.add_child(t_col)
	add_child(t_body)

	# Green agricultural field strips along both sides of the connecting road
	_add_field_patch(Vector3(-120, 0, -48), Vector2(200, 74))
	_add_field_patch(Vector3(-148, 0, 72), Vector2(160, 76))
	_add_field_patch(Vector3(135, 0, -72), Vector2(190, 76))
	_add_field_patch(Vector3(148, 0, 62), Vector2(170, 78))
	_add_field_patch(Vector3(-232, 0, 48), Vector2(68, 46)) # Thimmanna's ragi plot!
	_add_field_patch(Vector3(0, 0, -64), Vector2(140, 56))
	_add_field_patch(Vector3(240, 0, 54), Vector2(110, 52))

	# Continuous Rural Tar Connecting Road: Siddanahalli -> Puravara (real OSM alignment!)
	var pts_main := PackedVector3Array()
	for i in range(65):
		var x := lerpf(-440.0, 460.0, float(i) / 64.0)
		var z := road_center_z(x)
		pts_main.append(Vector3(x, get_height(x, z) + 0.26, z))
	_build_road_ribbon(pts_main, 7.2)

	# Puravara North-South primary road (real OSM ROAD 98005579!)
	var pts_ns := PackedVector3Array()
	for i in range(36):
		var z := lerpf(-220.0, 220.0, float(i) / 35.0)
		var x := 332.0 + sin(z * 0.014) * 8.0
		pts_ns.append(Vector3(x, get_height(x, z) + 0.28, z))
	_build_road_ribbon(pts_ns, 7.2)

	# Siddanahalli village side lane heading south past Aralikatte & tank
	var pts_lane := PackedVector3Array()
	for i in range(18):
		var z := lerpf(10.0, 120.0, float(i) / 17.0)
		var x := -290.0 + sin(z * 0.04) * 4.0
		pts_lane.append(Vector3(x, get_height(x, z) + 0.24, z))
	_build_road_ribbon(pts_lane, 4.6)

	# Flat sandy-ochre compacted Sports Ground patch + crisp white chalk court lines!
	var sg := MeshInstance3D.new()
	var sgm := PlaneMesh.new(); sgm.size = Vector2(64, 42)
	sg.mesh = sgm
	sg.position = Vector3(0, get_height(0, 42) + 0.08, 42)
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(1.08, 0.96, 0.80)
	sm.albedo_texture = load("res://assets/textures/env/red_soil_albedo.png")
	sm.uv1_scale = Vector3(9, 6, 1)
	sm.roughness = 0.96
	sg.material_override = sm
	add_child(sg)
	var chalk := StandardMaterial3D.new(); chalk.albedo_color = Color(0.95, 0.93, 0.88); chalk.roughness = 0.95
	for line_spec in [[Vector3(0,0.11,25), Vector3(52,0.04,0.35)], [Vector3(0,0.11,59), Vector3(52,0.04,0.35)],
					  [Vector3(-26,0.11,42), Vector3(0.35,0.04,34)], [Vector3(26,0.11,42), Vector3(0.35,0.04,34)],
					  [Vector3(0,0.11,42), Vector3(0.30,0.04,34)]]:
		var ln := MeshInstance3D.new(); var bx := BoxMesh.new(); bx.size = line_spec[1]
		ln.mesh = bx; ln.position = Vector3(line_spec[0].x, get_height(0, 42) + line_spec[0].y, line_spec[0].z)
		ln.material_override = chalk; add_child(ln)

func _add_field_patch(center: Vector3, sz: Vector2) -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new(); pm.size = sz
	mi.mesh = pm
	mi.position = Vector3(center.x, get_height(center.x, center.z) + 0.05, center.z)
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/textures/env/grass_ground_albedo.png")
	m.normal_enabled = true
	m.normal_texture = load("res://assets/textures/env/grass_ground_normal.png")
	m.uv1_scale = Vector3(sz.x * 0.14, sz.y * 0.14, 1.0)
	m.roughness = 0.92
	mi.material_override = m
	add_child(mi)

func _build_road_ribbon(pts: PackedVector3Array, width: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hw := width * 0.5
	var dist_acc := 0.0
	for i in range(pts.size()):
		var p := pts[i]
		var fwd: Vector3
		if i < pts.size() - 1: fwd = (pts[i + 1] - p).normalized()
		else: fwd = (p - pts[i - 1]).normalized()
		var side := Vector3(-fwd.z, 0, fwd.x).normalized()
		if i > 0: dist_acc += pts[i].distance_to(pts[i - 1])
		st.set_uv(Vector2(0.0, dist_acc * 0.12))
		st.add_vertex(p - side * hw)
		st.set_uv(Vector2(1.0, dist_acc * 0.12))
		st.add_vertex(p + side * hw)
	for i in range(pts.size() - 1):
		var a := i * 2
		st.add_index(a); st.add_index(a + 2); st.add_index(a + 1)
		st.add_index(a + 1); st.add_index(a + 2); st.add_index(a + 3)
	st.generate_normals()
	var m := st.commit()
	var mi := MeshInstance3D.new()
	mi.mesh = m
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load("res://assets/textures/env/rural_road_albedo.png")
	mat.normal_enabled = true
	mat.normal_texture = load("res://assets/textures/env/rural_road_normal.png")
	mat.normal_scale = 0.45
	mat.roughness_texture = load("res://assets/textures/env/rural_road_roughness.png")
	mat.roughness = 0.88
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	add_child(mi)
	# Solid trimesh collision on road surface so motorcycle & player ride ON the asphalt cleanly!
	var rbody := StaticBody3D.new()
	var rcol := CollisionShape3D.new()
	rcol.shape = m.create_trimesh_shape()
	rbody.add_child(rcol)
	add_child(rbody)

func _place_building(glb_path: String, x: float, z: float, yaw_deg: float, add_col := true, col_sz := Vector3(8, 5, 7)) -> Node3D:
	var ps := _load_glb(glb_path)
	if not ps: return null
	var n := ps.instantiate() as Node3D
	n.position = Vector3(x, get_height(x, z), z)
	n.rotation_degrees.y = yaw_deg
	add_child(n)
	if add_col:
		var sb := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new(); bx.size = col_sz
		cs.shape = bx; cs.position = Vector3(0, col_sz.y * 0.5, 0)
		sb.add_child(cs)
		n.add_child(sb)
	return n

func _build_village_arch(x: float, z: float, yaw_deg: float, text_kn: String) -> void:
	var root := Node3D.new()
	root.position = Vector3(x, get_height(x, z), z)
	root.rotation_degrees.y = yaw_deg
	add_child(root)
	var mat_p := StandardMaterial3D.new(); mat_p.albedo_color = Color(0.84, 0.78, 0.68); mat_p.roughness = 0.86
	var mat_top := StandardMaterial3D.new(); mat_top.albedo_color = Color(0.56, 0.16, 0.18); mat_top.roughness = 0.78
	for sx in [-4.5, 4.5]:
		var pil := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.65, 5.4, 0.65)
		pil.mesh = bm; pil.position = Vector3(sx, 2.7, 0); pil.material_override = mat_p
		root.add_child(pil)
	var beam := MeshInstance3D.new(); var bb := BoxMesh.new(); bb.size = Vector3(10.2, 1.35, 0.72)
	beam.mesh = bb; beam.position = Vector3(0, 5.55, 0); beam.material_override = mat_top
	root.add_child(beam)
	# Crisp HarfBuzz Kannada signage on BOTH front and back!
	for side_z in [-0.42, 0.42]:
		var lbl := Label3D.new()
		lbl.text = text_kn
		lbl.font = I18n.font_bold
		lbl.font_size = 76
		lbl.pixel_size = 0.0082
		lbl.position = Vector3(0, 5.58, side_z)
		lbl.rotation_degrees.y = 0.0 if side_z > 0 else 180.0
		lbl.modulate = Color(1.0, 0.92, 0.62)
		lbl.outline_modulate = Color(0.18, 0.04, 0.04)
		lbl.outline_size = 10
		root.add_child(lbl)

func _build_siddanahalli() -> void:
	# Welcome arch facing east road entry to Siddanahalli
	_build_village_arch(-242, road_center_z(-242), 90, "ಸಿದ್ದನಹಳ್ಳಿಗೆ ಸುಸ್ವಾಗತ")
	# Traditional & RCC houses lining Siddanahalli street!
	_place_building("res://assets/buildings/house_mangalore_cream.glb", -340, 2, 0)
	_place_building("res://assets/buildings/house_mangalore_ochre.glb", -320, -4, 0)
	_place_building("res://assets/buildings/house_rcc_blue.glb", -300, -4, -4)
	_place_building("res://assets/buildings/shop_kirana.glb", -280, -4, 0, true, Vector3(6.8, 4.2, 5.4))
	# Kannada Kirana Store Signboard rendered with native HarfBuzz shaping!
	var shop_lbl := Label3D.new()
	shop_lbl.text = "ಮಂಜಣ್ಣ ಕಿರಾಣಿ ಅಂಗಡಿ"
	shop_lbl.font = I18n.font_bold; shop_lbl.font_size = 48; shop_lbl.pixel_size = 0.0068
	shop_lbl.position = Vector3(-280, get_height(-280, -4) + 3.68, -1.60)
	shop_lbl.modulate = Color(0.45, 0.06, 0.06)
	add_child(shop_lbl)

	_place_building("res://assets/buildings/house_mangalore_ochre.glb", -346, 30, 180)
	# Rakesh's House (ರಾಕೇಶ್ ಮನೆ) — walkable living room w/ sofa, desk, remote & Smart TV right facing spawn!
	rakesh_house = Node3D.new()
	rakesh_house.name = "RakeshHouse"
	rakesh_house.set_script(load("res://scripts/village/rakesh_house_controller.gd"))
	rakesh_house.position = Vector3(-322.0, get_height(-322.0, 31.0), 31.0)
	rakesh_house.rotation_degrees.y = 180.0
	add_child(rakesh_house)
	_place_building("res://assets/buildings/village_temple_shrine.glb", -304, 34, 180, true, Vector3(6.4, 6.2, 7.6))
	# Glowing Temple Brass Diya Oil Lamp (emissive + warm point light!)
	var diya_l := OmniLight3D.new()
	diya_l.position = Vector3(-304.0, get_height(-304.0, 31.0) + 1.4, 30.8)
	diya_l.light_color = Color(1.0, 0.72, 0.30); diya_l.light_energy = 1.8; diya_l.omni_range = 6.5
	add_child(diya_l)
	var diya_m := MeshInstance3D.new(); var dsm := SphereMesh.new(); dsm.radius = 0.08; dsm.height = 0.14
	diya_m.mesh = dsm; diya_m.position = diya_l.position
	var dmat := StandardMaterial3D.new(); dmat.albedo_color = Color(1.0, 0.85, 0.40)
	dmat.emission_enabled = true; dmat.emission = Color(1.0, 0.65, 0.20); dmat.emission_energy_multiplier = 4.2
	diya_m.material_override = dmat; add_child(diya_m)
	# Outdoor ReflectionProbe in Siddanahalli main square for realistic sky/building IBL!
	var sid_rp := ReflectionProbe.new()
	sid_rp.position = Vector3(-316.0, get_height(-316.0, 14.0) + 4.0, 14.0)
	sid_rp.size = Vector3(58.0, 18.0, 52.0)
	sid_rp.update_mode = ReflectionProbe.UPDATE_ONCE
	add_child(sid_rp)
	_place_building("res://assets/buildings/bus_stop_shelter.glb", -254, 1, 0, true, Vector3(4.6, 3.0, 2.4))
	# Aralikatte sacred peepal platform
	_place_building("res://assets/buildings/aralikatte_platform.glb", -265, 22, 0, true, Vector3(6.2, 1.1, 6.2))
	_place_building("res://assets/environments/tree_peepal.glb", -265, 22, 18, false)
	# Mission 2: Sports Kit Bag beside Aralikatte
	var kit := _load_glb("res://assets/environments/sports_kit_bag.glb").instantiate() as Node3D
	kit.position = Vector3(-261.2, get_height(-261.2, 20.5) + 0.02, 20.5)
	kit.set_script(load("res://scripts/missions/interactable_item.gd"))
	kit.flag_name = "picked_sports_kit"
	kit.toast_key = "items.sports_kit_picked"
	kit.label_key = "items.sports_kit"
	kit.hide_after_use = true
	add_child(kit)

	var bs_lbl := Label3D.new()
	bs_lbl.text = "ಸಿದ್ದನಹಳ್ಳಿ ಬಸ್ ನಿಲ್ದಾಣ"
	bs_lbl.font = I18n.font_bold; bs_lbl.font_size = 44; bs_lbl.pixel_size = 0.0058
	bs_lbl.position = Vector3(-254, get_height(-254, 1) + 2.94, 2.65)
	bs_lbl.modulate = Color(1.0, 0.92, 0.45)
	add_child(bs_lbl)

func _add_sign_label(txt: String, pos: Vector3, yaw_deg: float, col := Color(1.0, 0.94, 0.62), px := 0.0072) -> void:
	var lbl := Label3D.new()
	lbl.text = txt
	lbl.font = I18n.font_bold
	lbl.font_size = 52
	lbl.pixel_size = px
	lbl.position = pos
	lbl.rotation_degrees.y = yaw_deg
	lbl.modulate = col
	lbl.outline_modulate = Color(0.08, 0.08, 0.14)
	lbl.outline_size = 8
	add_child(lbl)

func _build_puravara() -> void:
	# Welcome arch entering Puravara along connecting road!
	_build_village_arch(260, road_center_z(260), -90, "ಪುರವರಕ್ಕೆ ಸುಸ್ವಾಗತ")
	# Terrain-hugging paved cross streets turning Puravara into a lively mini-city!
	var pts_cross_n := PackedVector3Array()
	var pts_cross_s := PackedVector3Array()
	var pts_ew_ext := PackedVector3Array()
	for i in range(17):
		var cx := lerpf(274.0, 424.0, float(i) / 16.0)
		pts_cross_n.append(Vector3(cx, get_height(cx, -92.0) + 0.24, -92.0))
		pts_cross_s.append(Vector3(cx, get_height(cx, 68.0) + 0.24, 68.0))
		pts_ew_ext.append(Vector3(cx, get_height(cx, -34.0) + 0.23, -34.0))
	_build_road_ribbon(pts_cross_n, 6.2)
	_build_road_ribbon(pts_cross_s, 6.2)
	_build_road_ribbon(pts_ew_ext, 6.4)

	# --- WEST BLOCK (North & South of E-W road, facing main town square) ---
	_place_building("res://assets/buildings/city_shop_2floor.glb",      290, -50, 0,   true, Vector3(10.6, 7.2, 8.2))
	_place_building("res://assets/buildings/city_apartment_3floor.glb", 312, -52, 0,   true, Vector3(12.6, 10.6, 9.6))
	_place_building("res://assets/buildings/house_rcc_cream.glb",       288, -74, 0)
	_place_building("res://assets/buildings/house_mangalore_cream.glb", 308, -76, 0)
	_place_building("res://assets/buildings/city_complex_4floor.glb",   306, -110, 0,  true, Vector3(14.4, 14.2, 11.2))
	_place_building("res://assets/buildings/city_shop_2floor.glb",      286, -110, 0,  true, Vector3(10.6, 7.2, 8.2))
	_place_building("res://assets/buildings/city_apartment_3floor.glb", 308, -142, 0,  true, Vector3(12.6, 10.6, 9.6))
	_place_building("res://assets/buildings/house_rcc_blue.glb",        286, -142, 0)
	_place_building("res://assets/buildings/village_temple_shrine.glb", 312, 18,  90,  true, Vector3(6.4, 6.2, 7.6))
	_place_building("res://assets/buildings/city_school_hall.glb",      298, 46,  90,  true, Vector3(16.5, 8.0, 9.8))
	_place_building("res://assets/buildings/city_apartment_3floor.glb", 304, 88,  180, true, Vector3(12.6, 10.6, 9.6))
	_place_building("res://assets/buildings/city_shop_2floor.glb",      286, 88,  180, true, Vector3(10.6, 7.2, 8.2))
	_place_building("res://assets/buildings/house_mangalore_ochre.glb", 302, 120, 180)
	_place_building("res://assets/buildings/house_rcc_cream.glb",       284, 120, 180)

	# --- EAST MAIN COMMERCIAL BOULEVARD (Dense Karnataka Town / Mini-City!) ---
	_place_building("res://assets/buildings/city_complex_4floor.glb",   354, -52, -90, true, Vector3(14.4, 14.2, 11.2))
	_place_building("res://assets/buildings/city_shop_2floor.glb",      352, -24, -90, true, Vector3(10.6, 7.2, 8.2))
	_place_building("res://assets/buildings/city_apartment_3floor.glb", 354,   2, -90, true, Vector3(12.6, 10.6, 9.6))
	_place_building("res://assets/buildings/city_shop_2floor.glb",      352,  26, -90, true, Vector3(10.6, 7.2, 8.2))
	_place_building("res://assets/buildings/city_complex_4floor.glb",   354,  50, -90, true, Vector3(14.4, 14.2, 11.2))
	_place_building("res://assets/buildings/city_apartment_3floor.glb", 354, -74, -90, true, Vector3(12.6, 10.6, 9.6))
	_place_building("res://assets/buildings/city_shop_2floor.glb",      352, -110,-90, true, Vector3(10.6, 7.2, 8.2))
	_place_building("res://assets/buildings/city_complex_4floor.glb",   356, -138,-90, true, Vector3(14.4, 14.2, 11.2))
	_place_building("res://assets/buildings/city_shop_2floor.glb",      354,  88, -90, true, Vector3(10.6, 7.2, 8.2))
	_place_building("res://assets/buildings/city_apartment_3floor.glb", 356, 116, -90, true, Vector3(12.6, 10.6, 9.6))

	# --- SECOND EASTERN CITY ROW (Full Skyline Depth!) ---
	_place_building("res://assets/buildings/city_apartment_3floor.glb", 384, -52, 180, true, Vector3(12.6, 10.6, 9.6))
	_place_building("res://assets/buildings/city_complex_4floor.glb",   406, -54, 180, true, Vector3(14.4, 14.2, 11.2))
	_place_building("res://assets/buildings/city_shop_2floor.glb",      382, -18, 0,   true, Vector3(10.6, 7.2, 8.2))
	_place_building("res://assets/buildings/city_apartment_3floor.glb", 406, -16, 0,   true, Vector3(12.6, 10.6, 9.6))
	_place_building("res://assets/buildings/city_complex_4floor.glb",   386, -110, 0,  true, Vector3(14.4, 14.2, 11.2))
	_place_building("res://assets/buildings/city_apartment_3floor.glb", 408, -110, 0,  true, Vector3(12.6, 10.6, 9.6))
	_place_building("res://assets/buildings/city_shop_2floor.glb",      386,  20, 180, true, Vector3(10.6, 7.2, 8.2))
	_place_building("res://assets/buildings/city_apartment_3floor.glb", 408,  20, 180, true, Vector3(12.6, 10.6, 9.6))
	_place_building("res://assets/buildings/city_shop_2floor.glb",      386,  86, 180, true, Vector3(10.6, 7.2, 8.2))
	_place_building("res://assets/buildings/house_rcc_blue.glb",        408,  86, 180)
	_place_building("res://assets/buildings/shop_kirana.glb",           382,  52, 0,   true, Vector3(6.8, 4.2, 5.4))

	# Kannada City Landmark Signboards (HarfBuzz crisp text!)
	_add_sign_label("ಪುರವರ ಬ್ಯಾಂಕ್", Vector3(346.2, get_height(354,-52)+4.0, -52), -90, Color(1.0, 0.92, 0.56))
	_add_sign_label("ಹೋಟೆಲ್ ಸಾಗರ್", Vector3(346.2, get_height(352,-24)+4.0, -24), -90, Color(1.0, 0.92, 0.56))
	_add_sign_label("ಮಾರುಕಟ್ಟೆ ಸಂಕೀರ್ಣ", Vector3(346.2, get_height(354,50)+4.0, 50), -90, Color(1.0, 0.92, 0.56))
	_add_sign_label("ವಸ್ತ್ರಾಲಯ", Vector3(346.2, get_height(352,26)+4.0, 26), -90, Color(1.0, 0.92, 0.56))
	_add_sign_label("ವೈದ್ಯಕೀಯ ಮಳಿಗೆ", Vector3(306, get_height(306,-110)+4.0, -104.2), 0, Color(0.75, 1.0, 0.85))
	_add_sign_label("ಪುರವರ ಶಾಲೆ", Vector3(303.6, get_height(298,46)+6.8, 46), 90, Color(1.0, 0.96, 0.82))

	# Bus stand, Aralikatte & extra parked auto-rickshaws for town bustle!
	_place_building("res://assets/buildings/bus_stop_shelter.glb", 316, -8, 90, true, Vector3(4.6, 3.0, 2.4))
	_place_building("res://assets/buildings/aralikatte_platform.glb", 308, -2, 0, true, Vector3(6.2, 1.1, 6.2))
	_place_building("res://assets/environments/tree_peepal.glb", 308, -2, 42, false)
	_place_building("res://assets/vehicles/auto_rickshaw.glb", 342, 12, 178, true, Vector3(1.4, 1.7, 2.4))
	_place_building("res://assets/vehicles/auto_rickshaw.glb", 342, -38, 12, true, Vector3(1.4, 1.7, 2.4))

	# Town LED Street Lamps flanking Puravara Main Road (auto-lit at Evening/Night!)
	var lp_m := StandardMaterial3D.new(); lp_m.albedo_color = Color(0.22, 0.24, 0.26); lp_m.metallic = 0.7
	for lspec in [[-100, -1], [-60, 1], [-18, -1], [18, 1], [58, -1], [98, 1]]:
		var lz: float = float(lspec[0])
		var lx: float = 332.0 + sin(lz * 0.014) * 8.0 + float(lspec[1]) * 5.2
		var gy := get_height(lx, lz)
		var pole := MeshInstance3D.new(); var pbx := BoxMesh.new(); pbx.size = Vector3(0.14, 6.8, 0.14)
		pole.mesh = pbx; pole.position = Vector3(lx, gy + 3.4, lz); pole.material_override = lp_m; add_child(pole)
		var bulb := MeshInstance3D.new(); var bbx := BoxMesh.new(); bbx.size = Vector3(0.32, 0.12, 0.50)
		bulb.mesh = bbx; bulb.position = Vector3(lx - float(lspec[1]) * 0.45, gy + 6.75, lz)
		var bm := StandardMaterial3D.new(); bm.albedo_color = Color(1.0, 0.92, 0.70)
		bm.emission_enabled = true; bm.emission = Color(1.0, 0.84, 0.48); bm.emission_energy_multiplier = 0.2
		bulb.material_override = bm; add_child(bulb); street_bulbs.append(bm)
		var ol := OmniLight3D.new(); ol.position = Vector3(lx - float(lspec[1]) * 0.5, gy + 6.4, lz)
		ol.light_color = Color(1.0, 0.84, 0.52); ol.light_energy = 0.0; ol.omni_range = 18.0
		add_child(ol); street_lamps.append(ol)

	var bs_lbl := Label3D.new()
	bs_lbl.text = "ಪುರವರ ಬಸ್ ನಿಲ್ದಾಣ"
	bs_lbl.font = I18n.font_bold; bs_lbl.font_size = 44; bs_lbl.pixel_size = 0.0058
	bs_lbl.position = Vector3(314.3, get_height(314.3, -8) + 2.94, -8)
	bs_lbl.rotation_degrees.y = -90
	bs_lbl.modulate = Color(1.0, 0.92, 0.45)
	add_child(bs_lbl)

func _build_sports_ground() -> void:
	# Joint Siddanahalli-Puravara sports ground banner (revealed on Mission 5 interaction!)
	celebration_banner_node = _load_glb("res://assets/environments/sports_stage_banner.glb").instantiate() as Node3D
	celebration_banner_node.position = Vector3(0, get_height(0, 30), 30)
	celebration_banner_node.visible = false
	var blbl := Label3D.new()
	blbl.text = "ಸಿದ್ದನಹಳ್ಳಿ – ಪುರವರ ಜಂಟಿ ಕ್ರೀಡಾಕೂಟ"
	blbl.font = I18n.font_bold; blbl.font_size = 54; blbl.pixel_size = 0.0078
	blbl.position = Vector3(0, 3.68, 0.14)
	blbl.modulate = Color(1, 0.96, 0.85)
	blbl.outline_size = 8; blbl.outline_modulate = Color(0.4, 0.05, 0.05)
	celebration_banner_node.add_child(blbl)
	add_child(celebration_banner_node)

	# Interactable setup marker in center of sports ground
	var marker := Node3D.new()
	marker.position = Vector3(0, get_height(0, 38), 38)
	marker.set_script(load("res://scripts/missions/interactable_item.gd"))
	marker.flag_name = "banner_placed"
	marker.toast_key = "items.stage_banner_done"
	marker.label_key = "items.stage_banner"
	marker.hide_after_use = false
	marker.reveal_node = celebration_banner_node
	add_child(marker)

func _build_village_tank() -> void:
	# Realistic Planar Reflection / Fresnel Animated Water Surface on Village Tank (ಗ್ರಾಮದ ಕೆರೆ)!
	var water := MeshInstance3D.new()
	var pm := PlaneMesh.new(); pm.size = Vector2(58, 46); pm.subdivide_width = 24; pm.subdivide_depth = 24
	water.mesh = pm
	var wy := get_height(-280, 125) + 1.05
	water.position = Vector3(-280, wy, 125)
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode specular_schlick_ggx, cull_back;
uniform sampler2D refl_tex : hint_default_black;
uniform float use_planar = 0.0;
uniform vec4 shallow_col : source_color = vec4(0.08, 0.24, 0.26, 0.88);
uniform vec4 sky_col : source_color = vec4(0.46, 0.66, 0.82, 1.0);
void fragment() {
	float w1 = sin(UV.x * 28.0 + TIME * 1.15) * cos(UV.y * 22.0 + TIME * 0.85);
	float w2 = sin(UV.x * 46.0 - TIME * 1.45 + UV.y * 31.0);
	vec2 rip = vec2(w1, w2) * 0.015;
	NORMAL = normalize(vec3(w1 * 0.08, 1.0, w2 * 0.08));
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	vec3 rcol = sky_col.rgb;
	if (use_planar > 0.5) {
		rcol = texture(refl_tex, clamp(SCREEN_UV * vec2(1.0, -1.0) + vec2(0.0, 1.0) + rip, 0.02, 0.98)).rgb;
	}
	ALBEDO = mix(shallow_col.rgb, rcol, clamp(0.28 + fres * 0.72, 0.0, 0.94));
	ROUGHNESS = 0.04;
	METALLIC = 0.22;
	SPECULAR = 0.95;
}
"""
	tank_water_mat = ShaderMaterial.new()
	tank_water_mat.shader = sh
	if not OS.has_feature("web"):
		# Desktop Forward+: live planar reflection SubViewport camera!
		tank_mirror_vp = SubViewport.new()
		tank_mirror_vp.size = Vector2i(512, 288)
		tank_mirror_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(tank_mirror_vp)
		tank_mirror_cam = Camera3D.new()
		tank_mirror_cam.fov = 60.0; tank_mirror_cam.far = 900.0
		tank_mirror_vp.add_child(tank_mirror_cam)
		tank_water_mat.set_shader_parameter("refl_tex", tank_mirror_vp.get_texture())
		tank_water_mat.set_shader_parameter("use_planar", 1.0)
	water.material_override = tank_water_mat
	add_child(water)

func _build_hero_farmstead() -> void:
	# Photorealistic Karnataka rural paddy farmstead right beside Siddanahalli / Thimmanna's field!
	# Matches the user's reference photo layout: mud-thatch hut (left), wet reflective flooded paddy
	# yard + wooden bullock cart + mud bund ridges + conical haystack (center), peeling wooden fence
	# + utility pole + red tractor (right), lush sunlit coconut palm backdrop + tall feathery grass!
	var cx := -220.0
	var cz := 46.0
	var fy := get_height(cx, cz)
	# 1. Wet glistening mud yard + reflective shallow flooded paddy water puddles!
	var mud_y := MeshInstance3D.new()
	var mpm := PlaneMesh.new(); mpm.size = Vector2(36, 30)
	mud_y.mesh = mpm; mud_y.position = Vector3(cx, fy + 0.04, cz + 2.0)
	var mud_mat := StandardMaterial3D.new()
	mud_mat.albedo_texture = load("res://assets/textures/env/wet_mud_soil_albedo.png")
	mud_mat.normal_enabled = true
	mud_mat.normal_texture = load("res://assets/textures/env/wet_mud_soil_normal.png")
	mud_mat.normal_scale = 0.65
	mud_mat.roughness_texture = load("res://assets/textures/env/wet_mud_soil_roughness.png")
	mud_mat.uv1_scale = Vector3(8, 7, 1)
	mud_mat.albedo_color = Color(0.68, 0.56, 0.48)
	mud_y.material_override = mud_mat; add_child(mud_y)

	# Animated sky-mirroring puddle & flooded paddy water shader (works fast on Desktop & WebGL2!)
	var psh := Shader.new()
	psh.code = """
shader_type spatial;
render_mode specular_schlick_ggx, cull_back, blend_mix;
void fragment() {
	float w1 = sin(UV.x * 42.0 + TIME * 1.1) * cos(UV.y * 36.0 + TIME * 0.85);
	float w2 = sin(UV.x * 78.0 - TIME * 1.4 + UV.y * 54.0);
	NORMAL = normalize(vec3(w1 * 0.045, 1.0, w2 * 0.045));
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.4);
	vec3 sky_r = mix(vec3(0.42, 0.60, 0.80), vec3(0.16, 0.38, 0.70), clamp(NORMAL.y * 0.75, 0.0, 1.0));
	vec3 mud_b = vec3(0.16, 0.11, 0.08);
	ALBEDO = mix(mud_b, sky_r, clamp(0.40 + fres * 0.54, 0.0, 0.92));
	ROUGHNESS = 0.06;
	METALLIC = 0.12;
	SPECULAR = 0.78;
	ALPHA = 0.84;
}
"""
	var p_mat := ShaderMaterial.new(); p_mat.shader = psh
	for pud in [
		[Vector3(cx - 2.2, fy + 0.075, cz - 1.5), Vector2(8.8, 7.2)],   # center puddle under bullock cart!
		[Vector3(cx + 3.2, fy + 0.072, cz + 2.8), Vector2(10.5, 8.2)],  # flooded paddy cell behind cart!
		[Vector3(cx - 4.8, fy + 0.072, cz + 6.5), Vector2(12.0, 7.6)],  # second paddy cell toward palms!
	]:
		var wi := MeshInstance3D.new(); var wp := PlaneMesh.new(); wp.size = pud[1]
		wi.mesh = wp; wi.position = pud[0]; wi.material_override = p_mat; add_child(wi)

	# 2. Raised Dark Red-Brown Mud Bund Ridges (ಬದು) framing paddy cells!
	var bund_mat := StandardMaterial3D.new()
	bund_mat.albedo_color = Color(0.34, 0.20, 0.13); bund_mat.roughness = 0.88
	bund_mat.albedo_texture = load("res://assets/textures/env/wet_mud_soil_albedo.png")
	bund_mat.normal_enabled = true; bund_mat.normal_texture = load("res://assets/textures/env/wet_mud_soil_normal.png")
	for bspec in [
		[Vector3(cx + 1.8, fy + 0.16, cz - 0.8), Vector3(18.0, 0.28, 0.95), 0.0],
		[Vector3(cx + 2.8, fy + 0.16, cz + 4.2), Vector3(1.05, 0.28, 13.5), 14.0],
		[Vector3(cx - 2.6, fy + 0.16, cz + 4.8), Vector3(1.05, 0.28, 13.0), -8.0],
		[Vector3(cx, fy + 0.16, cz + 11.2), Vector3(30.0, 0.28, 1.1), 0.0],
	]:
		var bm := MeshInstance3D.new(); var bx := BoxMesh.new(); bx.size = bspec[1]
		bm.mesh = bx; bm.position = bspec[0]; bm.rotation_degrees.y = bspec[2]
		bm.material_override = bund_mat; add_child(bm)

	# 3. Hero Rural Farm Props: Thatch Mud Hut (left), Wooden Bullock Cart (center), Haystack (right-mid), Peeling Fence (fg right)!
	_place_building("res://assets/buildings/hut_thatch_mud.glb", cx - 9.2, cz - 0.5, 18.0, true, Vector3(5.6, 3.6, 4.6))
	_place_building("res://assets/environments/bullock_cart_wooden.glb", cx - 1.2, cz - 0.6, 128.0, true, Vector3(1.9, 1.5, 3.6))
	_place_building("res://assets/environments/haystack_mound.glb", cx + 4.8, cz + 2.4, 24.0, true, Vector3(2.8, 3.0, 2.8))
	_place_building("res://assets/environments/wooden_fence_post.glb", cx + 5.8, cz - 7.8, 196.0, true, Vector3(2.6, 2.4, 0.8))

	# Distant sunlit village compound wall + blue rural tarp shed right behind paddy fields (adds photographic depth!)
	var w_mat := StandardMaterial3D.new(); w_mat.albedo_color = Color(0.90, 0.80, 0.62); w_mat.roughness = 0.88
	var cw := MeshInstance3D.new(); var cbx := BoxMesh.new(); cbx.size = Vector3(12.0, 2.0, 0.45)
	cw.mesh = cbx; cw.position = Vector3(cx - 8.5, fy + 1.0, cz + 22.0); cw.material_override = w_mat; add_child(cw)
	var tarp_m := StandardMaterial3D.new(); tarp_m.albedo_color = Color(0.08, 0.46, 0.72); tarp_m.roughness = 0.55
	var tp := MeshInstance3D.new(); var tbx := BoxMesh.new(); tbx.size = Vector3(4.8, 2.6, 4.2)
	tp.mesh = tbx; tp.position = Vector3(cx + 12.5, fy + 1.3, cz + 23.0); tp.material_override = tarp_m; add_child(tp)

	# 4. Dense Lush Sunlit Paddy Grass Clumps filling the entire flooded field behind the hut/cart!
	var rng := RandomNumberGenerator.new(); rng.seed = 202612
	var paddy_xf: Array[Transform3D] = []
	for i in range(1800):
		var px := cx + rng.randf_range(-24.0, 26.0)
		var pz := cz + rng.randf_range(3.5, 21.5)
		if px > cx + 2.8 and px < cx + 7.2 and pz < cz + 5.5: continue # clear haystack!
		var sc := rng.randf_range(0.75, 1.38)
		paddy_xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc, sc * rng.randf_range(0.85, 1.25), sc)), Vector3(px, get_height(px, pz) + 0.02, pz)))
	_spawn_multimesh_glb("res://assets/environments/paddy_lush_clump.glb", paddy_xf, 0.34, Color(1.06, 1.10, 0.88), false)

	# 5. Tall Feathery Meadow Grass + Broadleaf Weeds in foreground verges around hut, cart & fence!
	var fg_grass_xf: Array[Transform3D] = []
	var fg_weed_xf: Array[Transform3D] = []
	for i in range(420):
		var gx := cx + rng.randf_range(-16.0, 14.0)
		var gz := cz + rng.randf_range(-12.5, 4.5)
		if gx > cx - 6.6 and gx < cx + 3.4 and gz > cz - 5.2 and gz < cz + 2.8: continue # keep center wet puddle & bullock cart clear!
		if absf(gx - (cx - 9.2)) < 3.4 and absf(gz - (cz - 0.5)) < 2.9: continue # keep hut clear
		var sc := rng.randf_range(0.72, 1.45)
		fg_grass_xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc, sc, sc)), Vector3(gx, get_height(gx, gz), gz)))
	for i in range(70):
		var wx := cx + rng.randf_range(-12.0, 10.0)
		var wz := cz + rng.randf_range(-11.0, 1.0)
		if wx > cx - 6.2 and wx < cx + 3.0 and wz > cz - 4.8 and wz < cz + 2.4: continue # keep puddle clear!
		var sc := rng.randf_range(0.8, 1.5)
		fg_weed_xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc, sc, sc)), Vector3(wx, get_height(wx, wz), wz)))
	_spawn_multimesh_glb("res://assets/environments/grass_tall_lush.glb", fg_grass_xf, 0.34, Color(1.02, 1.04, 0.88), false)
	_spawn_multimesh_glb("res://assets/environments/weed_broadleaf.glb", fg_weed_xf, 0.34, Color(1.0, 1.08, 0.90), false)

	# 6. Lush Wall of Sunlit Coconut Palms + Shadow-Casting Flanking Neem Trees right behind & around hut!
	var pal_xf: Array[Transform3D] = []
	for i in range(30):
		var px := cx - 22.0 + i * 1.65 + rng.randf_range(-0.6, 0.6)
		var pz := cz + 21.5 + rng.randf_range(-1.5, 6.5)
		var sc := rng.randf_range(0.85, 1.38)
		pal_xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc, sc, sc)), Vector3(px, get_height(px, pz) - 0.1, pz)))
	_spawn_multimesh_glb("res://assets/environments/tree_coconut_lush.glb", pal_xf, 0.32, Color(1.06, 1.08, 0.90), true)
	# Flanking shady trees right behind camera/hut so crisp dappled branch shadows sweep across mud hut & Rakesh!
	var shade_xf: Array[Transform3D] = [
		Transform3D(Basis(Vector3.UP, 0.8).scaled(Vector3.ONE * 1.25), Vector3(cx - 12.0, get_height(cx - 12.0, cz - 12.5) - 0.1, cz - 12.5)),
		Transform3D(Basis(Vector3.UP, 2.2).scaled(Vector3.ONE * 1.18), Vector3(cx - 3.5,  get_height(cx - 3.5,  cz - 15.5) - 0.1, cz - 15.5)),
		Transform3D(Basis(Vector3.UP, 1.4).scaled(Vector3.ONE * 1.22), Vector3(cx - 16.5, get_height(cx - 16.5, cz + 2.0)  - 0.1, cz + 2.0)),
	]
	_spawn_multimesh_glb("res://assets/environments/tree_neem_lush.glb", shade_xf, 0.34, Color(1.0, 1.02, 0.92), true)
	print("HERO FARMSTEAD READY: paddy=1800 fg_grass=420 weeds=70 palms=30")

func _build_power_line() -> void:
	# Classic Karnataka concrete BESCOM poles, sagging overhead cables & emissive LED street lamps!
	var prev_top := Vector3.ZERO
	var has_prev := false
	var lamp_mat_pole := StandardMaterial3D.new(); lamp_mat_pole.albedo_color = Color(0.25, 0.26, 0.28); lamp_mat_pole.metallic = 0.7; lamp_mat_pole.roughness = 0.45
	for i in range(18):
		var x := -350.0 + i * 42.0
		var z := road_center_z(x) - 5.2
		_place_building("res://assets/environments/electric_pole.glb", x, z, 90, true, Vector3(0.4, 8.6, 0.4))
		var top := Vector3(x, get_height(x, z) + 8.15, z)
		if has_prev:
			for off in [-0.72, 0.0, 0.72]:
				_add_cable(prev_top + Vector3(0, 0, off), top + Vector3(0, 0, off))
		prev_top = top
		has_prev = true
		# Add glowing warm village street lamps on key poles along Siddanahalli -> Puravara!
		if i in [0, 1, 2, 7, 13, 16]:
			var arm := MeshInstance3D.new(); var ab := BoxMesh.new(); ab.size = Vector3(0.10, 0.08, 1.45)
			arm.mesh = ab; arm.position = Vector3(x, get_height(x, z) + 6.45, z + 0.70); arm.material_override = lamp_mat_pole
			add_child(arm)
			var bulb := MeshInstance3D.new(); var bb := BoxMesh.new(); bb.size = Vector3(0.24, 0.10, 0.42)
			bulb.mesh = bb; bulb.position = Vector3(x, get_height(x, z) + 6.38, z + 1.38)
			var bm := StandardMaterial3D.new(); bm.albedo_color = Color(1.0, 0.90, 0.65)
			bm.emission_enabled = true; bm.emission = Color(1.0, 0.80, 0.42); bm.emission_energy_multiplier = 0.2
			bulb.material_override = bm; add_child(bulb); street_bulbs.append(bm)
			var ol := OmniLight3D.new(); ol.position = Vector3(x, get_height(x, z) + 6.15, z + 1.38)
			ol.light_color = Color(1.0, 0.82, 0.48); ol.light_energy = 0.0; ol.omni_range = 16.0
			add_child(ol); street_lamps.append(ol)

func _add_cable(a: Vector3, b: Vector3) -> void:
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	for k in range(9):
		var t := float(k) / 8.0
		var p := a.lerp(b, t)
		p.y -= sin(t * PI) * 0.65
		im.surface_add_vertex(p)
	im.surface_end()
	var mi := MeshInstance3D.new(); mi.mesh = im
	var cm := StandardMaterial3D.new(); cm.albedo_color = Color(0.06, 0.06, 0.07); cm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = cm
	add_child(mi)

func _is_clear_for_tree(x: float, z: float, min_road_d := 5.5) -> bool:
	# Keep road asphalt clear while letting lush canopies frame BOTH sides tightly!
	if absf(z - road_center_z(x)) < min_road_d:
		return false
	if absf(x - (332.0 + sin(z * 0.014) * 8.0)) < min_road_d:
		return false
	if z >= 8.0 and z <= 125.0 and absf(x - (-290.0 + sin(z * 0.04) * 4.0)) < min_road_d * 0.85:
		return false
	# Sports ground & village tank
	if absf(x) < 36.0 and z > 16.0 and z < 66.0:
		return false
	if Vector2(x + 280.0, z - 125.0).length() < 30.0:
		return false
	# Player spawn, bike & sightline
	if x > -326.0 and x < -305.0 and z > 6.0 and z < 26.0:
		return false
	# Hero rural paddy farmstead diorama & Thimmanna's ragi stalks
	if x > -246.0 and x < -194.0 and z > 32.0 and z < 74.0:
		return false
	# Building exclusion boxes (Rakesh House, houses, kirana shops, temples, bus stops, arches, aralikatte)
	var excl := [
		[-348.0, -248.0, -12.0, 6.0],    # Siddanahalli north row
		[-354.0, -296.0, 22.0, 42.0],    # Siddanahalli south row incl. Rakesh House & temple
		[-273.0, -257.0, 14.0, 30.0],    # Siddanahalli aralikatte
		[-248.0, -236.0, 4.0, 21.0],     # Siddanahalli welcome arch
		[274.0, 422.0, -156.0, 134.0],   # Expanded Puravara mini-city urban district!
		[253.0, 267.0, -35.0, -17.0],    # Puravara welcome arch
	]
	for r in excl:
		if x > r[0] and x < r[1] and z > r[2] and z < r[3]:
			return false
	return true

func _spawn_multimesh_glb(glb_path: String, xforms: Array[Transform3D], alpha_cut := 0.34, tint := Color.WHITE, cast_shad := true) -> void:
	if xforms.is_empty():
		return
	var ps := _load_glb(glb_path)
	if not ps:
		return
	var tmp := ps.instantiate()
	var src_mi := _first_mesh_inst(tmp)
	if src_mi and src_mi.mesh:
		var mesh_copy := src_mi.mesh.duplicate() as ArrayMesh
		for si in range(mesh_copy.get_surface_count()):
			var mt: Material = mesh_copy.surface_get_material(si)
			if not mt:
				mt = src_mi.get_active_material(si)
			if mt is BaseMaterial3D:
				var mdup := mt.duplicate() as BaseMaterial3D
				var nm: String = mdup.resource_name.to_lower()
				if "leaf" in nm or "frond" in nm or "bush" in nm or "grass" in nm:
					mdup.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
					mdup.alpha_scissor_threshold = alpha_cut
					mdup.cull_mode = BaseMaterial3D.CULL_DISABLED
					mdup.roughness = 0.64
					if tint != Color.WHITE:
						mdup.albedo_color = tint
				mesh_copy.surface_set_material(si, mdup)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh_copy
		mm.instance_count = xforms.size()
		for i in range(xforms.size()):
			mm.set_instance_transform(i, xforms[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shad else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mmi)
	tmp.queue_free()

func _populate_fields_and_vegetation() -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = 572175 # Puravara PIN code!
	var rock_ps := _load_glb("res://assets/environments/granite_boulder.glb")
	var neem_xf: Array[Transform3D] = []
	var banyan_xf: Array[Transform3D] = []
	var coco_xf: Array[Transform3D] = []
	var bush_xf: Array[Transform3D] = []

	var add_tree := func(kind: int, x: float, z: float, sc_min: float, sc_max: float):
		var sc := rng.randf_range(sc_min, sc_max)
		var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc, sc * rng.randf_range(0.92, 1.08), sc))
		var xf := Transform3D(basis, Vector3(x, get_height(x, z) - 0.08, z))
		if kind == 0: neem_xf.append(xf)
		elif kind == 1: banyan_xf.append(xf)
		else: coco_xf.append(xf)

	# 1. FULL LUSH AVENUE: Main Siddanahalli <-> Puravara road (BOTH LEFT & RIGHT sides!)
	var x := -440.0
	var row_idx := 0
	while x <= 460.0:
		for side_v in [-1.0, 1.0]:
			var side: float = float(side_v)
			# Inner dense shady canopy row right beside both road shoulders!
			var tx: float = x + rng.randf_range(-1.8, 1.8)
			var tz: float = road_center_z(tx) + side * rng.randf_range(6.4, 9.2)
			if _is_clear_for_tree(tx, tz, 5.8):
				add_tree.call(0 if ((row_idx + (1 if side > 0.0 else 0)) % 3 != 0) else 1, tx, tz, 0.90, 1.30)
			# Second row behind avenue: tall Karnataka Coconut Palms + Neem mix!
			if row_idx % 2 == 0 or rng.randf() < 0.65:
				var tx2: float = x + rng.randf_range(-3.0, 3.0)
				var tz2: float = road_center_z(tx2) + side * rng.randf_range(13.2, 22.5)
				if _is_clear_for_tree(tx2, tz2, 6.0):
					add_tree.call(2 if rng.randf() < 0.52 else (0 if rng.randf() < 0.6 else 1), tx2, tz2, 0.88, 1.28)
		x += 8.8
		row_idx += 1

	# 2. Continuous Roadside Leafy Bushes lining BOTH left & right road edges!
	var bx := -435.0
	while bx <= 455.0:
		for side_v in [-1.0, 1.0]:
			var side: float = float(side_v)
			var ux: float = bx + rng.randf_range(-1.2, 1.2)
			var uz: float = road_center_z(ux) + side * rng.randf_range(4.8, 6.8)
			if _is_clear_for_tree(ux, uz, 4.4) and rng.randf() < 0.82:
				var bsc := rng.randf_range(0.85, 1.45)
				var bb := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(bsc, bsc * rng.randf_range(0.75, 1.15), bsc))
				bush_xf.append(Transform3D(bb, Vector3(ux, get_height(ux, uz) - 0.05, uz)))
		bx += 4.2

	# 3. Puravara North-South Primary Road (BOTH West & East sides full of trees + bushes!)
	var pz_loop := -215.0
	var pi_row := 0
	while pz_loop <= 215.0:
		var rcx := 332.0 + sin(pz_loop * 0.014) * 8.0
		for side_v in [-1.0, 1.0]:
			var side: float = float(side_v)
			var tx: float = rcx + side * rng.randf_range(6.8, 11.8)
			var tz: float = pz_loop + rng.randf_range(-1.8, 1.8)
			if _is_clear_for_tree(tx, tz, 5.8):
				add_tree.call(2 if (pi_row % 3 == 0) else (0 if pi_row % 2 == 0 else 1), tx, tz, 0.88, 1.24)
			var ubx: float = rcx + side * rng.randf_range(4.8, 6.4)
			if _is_clear_for_tree(ubx, pz_loop, 4.4) and rng.randf() < 0.72:
				var bsc2 := rng.randf_range(0.85, 1.35)
				bush_xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * bsc2), Vector3(ubx, get_height(ubx, pz_loop) - 0.05, pz_loop)))
		pz_loop += 10.0
		pi_row += 1

	# 4. Siddanahalli South Lane (heading past Aralikatte to village tank!)
	var sz_loop := 26.0
	while sz_loop <= 118.0:
		var lx := -290.0 + sin(sz_loop * 0.04) * 4.0
		for side_v in [-1.0, 1.0]:
			var side: float = float(side_v)
			var tx: float = lx + side * rng.randf_range(5.8, 10.2)
			if _is_clear_for_tree(tx, sz_loop, 5.2):
				add_tree.call(2 if rng.randf() < 0.55 else 0, tx, sz_loop, 0.85, 1.22)
		sz_loop += 11.0

	# 5. Lush Outer Rural Groves framing fields & distant Madhugiri hills!
	for i in range(180):
		var gx := rng.randf_range(-445.0, 465.0)
		var side := -1.0 if (i % 2 == 0) else 1.0
		var gz := road_center_z(gx) + side * rng.randf_range(26.0, 108.0)
		if _is_clear_for_tree(gx, gz, 6.5):
			add_tree.call(2 if rng.randf() < 0.34 else (0 if rng.randf() < 0.6 else 1), gx, gz, 0.88, 1.38)

	_spawn_multimesh_glb("res://assets/environments/tree_neem_lush.glb", neem_xf, 0.34, Color(1.0, 1.0, 1.0), true)
	_spawn_multimesh_glb("res://assets/environments/tree_banyan_shady.glb", banyan_xf, 0.34, Color(0.76, 0.90, 0.72), true)
	_spawn_multimesh_glb("res://assets/environments/tree_coconut_lush.glb", coco_xf, 0.32, Color(1.0, 1.0, 1.0), true)
	_spawn_multimesh_glb("res://assets/environments/roadside_bush.glb", bush_xf, 0.36, Color(0.95, 1.0, 0.90), not OS.has_feature("web"))
	print("VEG INSTANCED: neem=", neem_xf.size(), " banyan=", banyan_xf.size(), " coco=", coco_xf.size(), " bush=", bush_xf.size())

	# Iconic Madhugiri granite boulders around rocky outskirts
	for i in range(28):
		var rx := rng.randf_range(-460.0, 470.0)
		var rz := (-1.0 if rng.randf() < 0.5 else 1.0) * rng.randf_range(58.0, 210.0)
		var r := rock_ps.instantiate() as Node3D
		r.position = Vector3(rx, get_height(rx, rz) - 0.15, rz)
		r.rotation_degrees.y = rng.randf_range(0, 360)
		var sc := rng.randf_range(0.9, 3.2)
		r.scale = Vector3(sc, sc * rng.randf_range(0.7, 1.3), sc)
		add_child(r)

	# MultiMesh tall lush meadow grass framing BOTH road verges for natural green ground cover!
	var tg_xf: Array[Transform3D] = []
	for i in range(950):
		var gx := rng.randf_range(-420, 440)
		var gz := road_center_z(gx) + (-1.0 if rng.randf() < 0.5 else 1.0) * rng.randf_range(4.4, 14.0)
		if absf(gx - 332.0) < 6.0: continue
		if gx > -246.0 and gx < -194.0 and gz > 32.0 and gz < 74.0: continue
		var sc := rng.randf_range(0.68, 1.38)
		tg_xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc, sc, sc)), Vector3(gx, get_height(gx, gz), gz)))
	_spawn_multimesh_glb("res://assets/environments/grass_tall_lush.glb", tg_xf, 0.34, Color(0.98, 1.02, 0.86), false)

	# MultiMesh grass tufts for crisp organic Deccan ground cover (single draw call — super fast!)
	var g_ps := _load_glb("res://assets/environments/grass_tuft.glb")
	if g_ps:
		var tmp := g_ps.instantiate()
		var src_mi: MeshInstance3D = _first_mesh_inst(tmp)
		if src_mi:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = src_mi.mesh
			mm.instance_count = 1600
			for i in range(1600):
				var gx := rng.randf_range(-420, 440)
				var gz := road_center_z(gx) + (-1.0 if rng.randf() < 0.5 else 1.0) * rng.randf_range(5.6, 72.0)
				if absf(gx - 332.0) < 6.2: continue # keep Puravara N-S asphalt road clean!
				var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.8, 1.7))
				mm.set_instance_transform(i, Transform3D(basis, Vector3(gx, get_height(gx, gz), gz)))
			var mmi := MultiMeshInstance3D.new()
			mmi.multimesh = mm
			var gm := src_mi.get_active_material(0)
			if gm is BaseMaterial3D:
				gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				gm.alpha_scissor_threshold = 0.4
				gm.cull_mode = BaseMaterial3D.CULL_DISABLED
			mmi.material_override = gm
			add_child(mmi)
		tmp.queue_free()

	# Procedural Instancing #2: Roadside Pebbles / Deccan Gravel Stones (450 instances, 1 draw call!)
	var peb_mm := MultiMesh.new(); peb_mm.transform_format = MultiMesh.TRANSFORM_3D
	var peb_m := SphereMesh.new(); peb_m.radius = 0.14; peb_m.height = 0.14; peb_m.radial_segments = 6; peb_m.rings = 3
	var peb_mat := StandardMaterial3D.new(); peb_mat.albedo_color = Color(0.46, 0.40, 0.36); peb_mat.roughness = 0.92
	peb_m.material = peb_mat; peb_mm.mesh = peb_m; peb_mm.instance_count = 450
	for i in range(450):
		var px := rng.randf_range(-420, 440)
		var pz := road_center_z(px) + (-1.0 if i % 2 == 0 else 1.0) * rng.randf_range(3.9, 6.2)
		var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(rng.randf_range(0.6, 1.8), rng.randf_range(0.35, 0.75), rng.randf_range(0.6, 1.8)))
		peb_mm.set_instance_transform(i, Transform3D(b, Vector3(px, get_height(px, pz) + 0.02, pz)))
	var peb_i := MultiMeshInstance3D.new(); peb_i.multimesh = peb_mm; add_child(peb_i)

	# Procedural Instancing #3: Rural Marigold / Wildflower Clusters (320 instances, 1 draw call!)
	var fl_mm := MultiMesh.new(); fl_mm.transform_format = MultiMesh.TRANSFORM_3D
	var fl_m := SphereMesh.new(); fl_m.radius = 0.09; fl_m.height = 0.10; fl_m.radial_segments = 5; fl_m.rings = 2
	var fl_mat := StandardMaterial3D.new(); fl_mat.albedo_color = Color(0.95, 0.72, 0.14); fl_mat.roughness = 0.85
	fl_m.material = fl_mat; fl_mm.mesh = fl_m; fl_mm.instance_count = 320
	for i in range(320):
		var fx := rng.randf_range(-400, 420)
		var fz := road_center_z(fx) + (-1.0 if rng.randf() < 0.5 else 1.0) * rng.randf_range(6.8, 48.0)
		var b := Basis.IDENTITY.scaled(Vector3.ONE * rng.randf_range(0.8, 1.7))
		fl_mm.set_instance_transform(i, Transform3D(b, Vector3(fx, get_height(fx, fz) + 0.22, fz)))
	var fl_i := MultiMeshInstance3D.new(); fl_i.multimesh = fl_mm; add_child(fl_i)

	# Procedural Instancing #4: Thimmanna's Ragi Crop Stalk Rows (720 stalks, 1 draw call!)
	var cr_mm := MultiMesh.new(); cr_mm.transform_format = MultiMesh.TRANSFORM_3D
	var cr_m := CylinderMesh.new(); cr_m.top_radius = 0.03; cr_m.bottom_radius = 0.045; cr_m.height = 0.95; cr_m.radial_segments = 5
	var cr_mat := StandardMaterial3D.new(); cr_mat.albedo_color = Color(0.28, 0.42, 0.16); cr_mat.roughness = 0.88
	cr_m.material = cr_mat; cr_mm.mesh = cr_m; cr_mm.instance_count = 720
	var ci := 0
	for row in range(18):
		for col in range(40):
			var cx := -258.0 + col * 1.4 + rng.randf_range(-0.15, 0.15)
			var cz := 34.0 + row * 1.7 + rng.randf_range(-0.12, 0.12)
			if cx > -244.0 and cx < -196.0 and cz > 32.0 and cz < 70.0:
				cx = -272.0 + (col % 16) * 1.5
			var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(1.0, rng.randf_range(0.82, 1.22), 1.0))
			cr_mm.set_instance_transform(ci, Transform3D(b, Vector3(cx, get_height(cx, cz) + 0.45, cz)))
			ci += 1
	var cr_i := MultiMeshInstance3D.new(); cr_i.multimesh = cr_mm; add_child(cr_i)

	# GPU Particles: Golden Sunlit Village Dust Motes & Drifting Neem Leaves!
	var dust := GPUParticles3D.new()
	dust.position = Vector3(-312.0, get_height(-312.0, 18.0) + 3.0, 18.0)
	dust.amount = 90; dust.lifetime = 8.0
	var dm_p := ParticleProcessMaterial.new()
	dm_p.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	dm_p.emission_box_extents = Vector3(28.0, 3.5, 22.0)
	dm_p.gravity = Vector3(0.0, -0.04, 0.0)
	dm_p.initial_velocity_min = 0.25; dm_p.initial_velocity_max = 0.65
	dm_p.direction = Vector3(1.0, 0.1, 0.25)
	dm_p.color = Color(1.0, 0.90, 0.65, 0.42)
	dust.process_material = dm_p
	var dq := QuadMesh.new(); dq.size = Vector2(0.08, 0.08)
	var dqm := StandardMaterial3D.new(); dqm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dqm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; dqm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dqm.albedo_color = Color(1.0, 0.92, 0.70, 0.55); dq.material = dqm
	dust.draw_pass_1 = dq; add_child(dust)

func _first_mesh_inst(n: Node) -> MeshInstance3D:
	if n is MeshInstance3D: return n
	for c in n.get_children():
		var r := _first_mesh_inst(c)
		if r: return r
	return null

func _spawn_vehicles_and_birds() -> void:
	# Drivable 125cc Motorcycle parked cleanly on the Siddanahalli road facing EAST (+90 -> +Z=+X)!
	var bike := CharacterBody3D.new()
	bike.set_script(load("res://scripts/vehicles/vehicle_controller.gd"))
	bike.position = Vector3(-316, get_height(-316, 12) + 0.30, 12)
	bike.rotation_degrees.y = 90
	add_child(bike)

	# Parked Karnataka Green-Yellow Auto-Rickshaw near Puravara junction
	_place_building("res://assets/vehicles/auto_rickshaw.glb", 324, -18, 165, true, Vector3(1.4, 1.7, 2.4))
	# Rural Red Tractor parked right beside the peeling wooden fence at the hero farmstead!
	_place_building("res://assets/vehicles/tractor_rural.glb", -210.5, 41.5, 118, true, Vector3(2.1, 2.2, 3.2))

	# Flying village birds circling sky
	var bm := BoxMesh.new(); bm.size = Vector3(0.9, 0.06, 0.25)
	var bmat := StandardMaterial3D.new(); bmat.albedo_color = Color(0.12, 0.11, 0.10)
	for i in range(10):
		var bird := MeshInstance3D.new(); bird.mesh = bm; bird.material_override = bmat
		bird.set_meta("phase", i * 0.63)
		bird.set_meta("rad", 45.0 + i * 16.0)
		bird.set_meta("h", 24.0 + (i % 4) * 6.0)
		bird.set_meta("cx", -180.0 if i < 5 else 240.0)
		add_child(bird)
		birds.append(bird)

func _spawn_player_and_npcs() -> void:
	# Player Rakesh (ರಾಕೇಶ್) — spawn right in Siddanahalli street facing the welcome arch & village!
	player = CharacterBody3D.new()
	player.name = "RakeshPlayer"
	player.set_script(load("res://scripts/player/player_controller.gd"))
	var spawn_x := -318.0
	var spawn_z := 18.0
	if SaveManager.has_save() and GameState.current_mission_idx > 0:
		var sd := SaveManager.load_game()
		spawn_x = float(sd.get("player_x", spawn_x))
		spawn_z = float(sd.get("player_z", spawn_z))
	player.position = Vector3(spawn_x, get_height(spawn_x, spawn_z) + 0.01, spawn_z)
	player.cam_yaw = -PI * 0.5
	add_child(player)
	if player.model_root:
		player.model_root.rotation.y = PI * 0.5

	# Spawn all 5 photorealistic human Karnataka village NPCs!
	var npc_defs := [
		["shivanna", "res://assets/characters/npc_shivanna.glb", -310, 22, 0.0],
		["manjanna", "res://assets/characters/npc_manjanna.glb", -280, -0.2, 0.0],
		["thimmanna", "res://assets/characters/npc_thimmanna.glb", -232, 44, 3.8],
		["karthik", "res://assets/characters/npc_karthik.glb", 315, -18, 2.5],
		["kavya", "res://assets/characters/npc_kavya.glb", 346, 16, 2.2],
	]
	for d in npc_defs:
		var npc := Node3D.new()
		npc.set_script(load("res://scripts/npc/npc_controller.gd"))
		npc.npc_id = d[0]
		npc.model_path = d[1]
		npc.position = Vector3(d[2], get_height(d[2], d[3]), d[3])
		npc.wander_radius = d[4]
		add_child(npc)

func _setup_hud_and_audio() -> void:
	hud = CanvasLayer.new()
	hud.set_script(load("res://scripts/ui/hud_controller.gd"))
	add_child(hud)
	hud.bind_player(player)
	if rakesh_house and hud.has_method("bind_house"):
		hud.bind_house(rakesh_house)
	hud.time_of_day_changed.connect(apply_time_of_day)

	ambience_day = _mk_loop("res://assets/audio/ambience_day.wav", -12.0)
	ambience_night = _mk_loop("res://assets/audio/ambience_night.wav", -80.0)

func _mk_loop(path: String, vol: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	if ResourceLoader.exists(path):
		var s := load(path) as AudioStreamWAV
		if s:
			s.loop_mode = AudioStreamWAV.LOOP_FORWARD
			s.loop_end = int(s.get_length() * s.mix_rate)
			p.stream = s
	p.volume_db = vol
	p.autoplay = true
	add_child(p)
	return p

func _process(delta: float) -> void:
	# Ambient flying birds
	var t := Time.get_ticks_msec() * 0.00025
	for b in birds:
		var ph := float(b.get_meta("phase"))
		var rad := float(b.get_meta("rad"))
		var h := float(b.get_meta("h"))
		var cx := float(b.get_meta("cx"))
		b.position = Vector3(cx + cos(t + ph) * rad, h + sin(t * 2.5 + ph) * 2.2, sin(t + ph) * rad * 0.7)
		b.rotation.y = -(t + ph)
	# Update planar reflection mirror camera for Village Tank (Desktop Forward+)
	if tank_mirror_cam and player and player.is_inside_tree():
		var active_cam := get_viewport().get_camera_3d()
		if active_cam and active_cam != tank_mirror_cam:
			var wy := get_height(-280, 125) + 1.05
			var cp := active_cam.global_position
			tank_mirror_cam.global_position = Vector3(cp.x, wy - (cp.y - wy), cp.z)
			tank_mirror_cam.global_rotation = Vector3(-active_cam.global_rotation.x, active_cam.global_rotation.y, 0.0)
	# Auto-trigger Mission 3 arrival when player enters Puravara!
	if not puravara_triggered and player and player.is_inside_tree() and player.global_position.x > 255.0 and GameState.current_mission_idx >= 2:
		puravara_triggered = true
		GameState.set_flag("reached_puravara", true)
		GameState.toast_requested.emit("ಪುರವರಕ್ಕೆ ಸುಸ್ವಾಗತ! ಕಾರ್ತಿಕ್ ಮತ್ತು ಕಾವ್ಯ ಅವರನ್ನು ಭೇಟಿ ಮಾಡಿ.")
