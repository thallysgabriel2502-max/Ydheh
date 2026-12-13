extends Node3D
# Mundo: terreno procedural, oceano, ciclo dia/noite, clima, população, construção, mapa e salvamento.

const SIZE = 160
const CELL = 2.0
const HALF = 160.0
const ISLAND_R = 130.0
const DAY_LENGTH = 600.0
const MAP_RES = 128
const MAP_HALF = 360.0

const ResourceNode = preload("res://scripts/resource_node.gd")
const Piece = preload("res://scripts/piece.gd")
const Animal = preload("res://scripts/animal.gd")
const Boat = preload("res://scripts/boat.gd")
const PlayerScript = preload("res://scripts/player.gd")
const HudScript = preload("res://scripts/hud.gd")

var noise = FastNoiseLite.new()
var rng = RandomNumberGenerator.new()
var player
var hud
var sun: DirectionalLight3D
var env: Environment
var sky_mat: ProceduralSkyMaterial
var rain: CPUParticles3D
var water_material: ShaderMaterial
var terrain_material: ShaderMaterial
var grass_mmi: MultiMeshInstance3D
var grass_material: ShaderMaterial
var grass_total = 0
var firefly_mmi: MultiMeshInstance3D
var firefly_total = 0

var time_of_day = 0.30
var day = 1
var rain_level = 0.0
var fog_level = 0.0
var weather = "clear"
var weather_timer = 60.0

var pieces = []
var found_pos = {}
var wall_tops = {}
var roof_pos = {}
var boats = []
var pois = []
var spawn_point = Vector3.ZERO
var base_pos = null
var base_lv = 1

var map_img: Image
var map_tex: ImageTexture
var revealed = PackedByteArray()
var _acc = 0.0
var autosave_t = 0.0
var no_save = false

func _ready():
	noise.seed = 1337
	noise.frequency = 0.012
	noise.fractal_octaves = 3
	rng.seed = 4242
	_build_environment()
	_build_terrain()
	_build_ocean()
	_build_extra_islands()
	spawn_point = _find_spawn()
	_build_grasslands()
	_build_cave_and_factory()
	_populate()
	player = PlayerScript.new()
	player.main = self
	add_child(player)
	hud = HudScript.new()
	add_child(hud)
	player.hud = hud
	hud.setup(player, self)
	_populate_animals()
	for island_animal in [["parrot", Vector3(225, 0, 25)], ["duck", Vector3(-235, 0, -45)], ["goat", Vector3(35, 0, 235)], ["penguin", Vector3(-35, 0, -245)]]:
		var island_creature = Animal.new()
		island_creature.kind = island_animal[0]
		island_creature.main = self
		island_creature.player = player
		add_child(island_creature)
		island_creature.global_position = Vector3(island_animal[1].x, height_at(island_animal[1].x, island_animal[1].z), island_animal[1].z)
	_init_map()
	var data = SaveSystem.load_data()
	if data.is_empty():
		player.global_position = spawn_point + Vector3(0, 1.5, 0)
		hud.toast("Você naufragou! Procure recursos e sobreviva.")
	else:
		_load(data)
	apply_settings()
	hud.refresh_hotbar()

# ------------------------------------------------------------------ terreno
func height_at(x: float, z: float) -> float:
	var p = Vector2(x, z)
	for island_info in [[Vector2(225, 25), 42.0, 5.0], [Vector2(-235, -45), 48.0, 7.0], [Vector2(35, 235), 38.0, 9.0], [Vector2(-35, -245), 44.0, 6.0]]:
		var island_d = p.distance_to(island_info[0]) / island_info[1]
		if island_d < 1.08:
			var edge_noise = noise.get_noise_2d(x * 0.08, z * 0.08) * 0.5
			return -2.0 + smoothstep(1.0, 0.12, island_d) * island_info[2] + edge_noise * (1.0 - island_d)
	var d = p.length() / ISLAND_R
	var island = smoothstep(1.0, 0.3, d)
	var n = noise.get_noise_2d(x, z)
	var h = island * 11.0 - 3.0 + n * 3.5 * (0.4 + island)
	h += 18.0 * smoothstep(60.0, 5.0, p.distance_to(Vector2(35, -35))) * (0.7 + 0.3 * n)
	h -= 9.0 * smoothstep(18.0, 7.0, p.distance_to(Vector2(-35, 38)))
	h += 8.0 * smoothstep(30.0, 6.0, p.distance_to(Vector2(-135, -110)))
	h += 7.0 * smoothstep(26.0, 5.0, p.distance_to(Vector2(125, 120)))
	return h

func is_sea(p: Vector3) -> bool:
	return Vector2(p.x, p.z).distance_to(Vector2(-35, 38)) > 22.0

func _terrain_color(h: float, ny: float, x: float, z: float) -> Color:
	var n = noise.get_noise_2d(x * 3.1, z * 3.1) * 0.5 + 0.5
	var sand = Color(0.82, 0.74, 0.5).lerp(Color(0.75, 0.68, 0.45), n)
	if h < 0.5:
		return sand
	if ny < 0.72 or h > 17.0:
		return Color(0.45, 0.44, 0.43).lerp(Color(0.38, 0.37, 0.36), n)
	if h < 1.3:
		return sand.lerp(Color(0.3, 0.55, 0.22), (h - 0.5) / 0.8)
	return Color(0.22, 0.5, 0.18).lerp(Color(0.32, 0.58, 0.22), n)

func _build_terrain() -> void:
	var n = SIZE + 1
	var verts = PackedVector3Array()
	var norms = PackedVector3Array()
	var cols = PackedColorArray()
	var idx = PackedInt32Array()
	for j in range(n):
		for i in range(n):
			var x = i * CELL - HALF
			var z = j * CELL - HALF
			var h = height_at(x, z)
			verts.append(Vector3(x, h, z))
			var nm = Vector3(height_at(x - CELL, z) - height_at(x + CELL, z), 2.0 * CELL, height_at(x, z - CELL) - height_at(x, z + CELL)).normalized()
			norms.append(nm)
			cols.append(_terrain_color(h, nm.y, x, z))
	for j in range(SIZE):
		for i in range(SIZE):
			var a = j * n + i
			var b = a + 1
			var c = a + n
			var d = c + 1
			idx.append_array(PackedInt32Array([a, b, c, b, d, c]))
	var arr = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	if terrain_material == null:
		terrain_material = _make_terrain_material()
	mesh.surface_set_material(0, terrain_material)
	var mi = MeshInstance3D.new()
	mi.mesh = mesh
	add_child(mi)
	var body = StaticBody3D.new()
	var cs = CollisionShape3D.new()
	cs.shape = mesh.create_trimesh_shape()
	body.add_child(cs)
	add_child(body)

func _build_ocean() -> void:
	var mi = MeshInstance3D.new()
	var pm = PlaneMesh.new()
	pm.size = Vector2(3000, 3000)
	mi.mesh = pm
	pm.subdivide_width = 100
	pm.subdivide_depth = 100
	var water_shader = Shader.new()
	water_shader.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled;
uniform vec4 deep_color : source_color = vec4(0.012, 0.105, 0.20, 0.98);
uniform vec4 shallow_color : source_color = vec4(0.075, 0.39, 0.46, 0.96);
uniform float wave_strength = 0.14;
uniform float gloss = 0.16;
uniform float foam_strength = 0.45;
varying vec3 world_pos;
varying float wave_signal;
void vertex() {
 float t = TIME;
 float p = VERTEX.x * 0.075 + t * 0.82;
 float q = VERTEX.z * 0.058 + t * 0.58;
 float r = (VERTEX.x + VERTEX.z) * 0.115 - t * 0.62;
 float h1 = sin(p) * cos(q);
 float h2 = sin(r) * 0.32;
 VERTEX.y += (h1 + h2) * wave_strength;
 float dx = cos(p) * 0.075 * cos(q) * wave_strength + cos(r) * 0.115 * 0.32 * wave_strength;
 float dz = -sin(p) * sin(q) * 0.058 * wave_strength + cos(r) * 0.115 * 0.32 * wave_strength;
 NORMAL = normalize(vec3(-dx, 1.0, -dz));
 world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
 wave_signal = h1 + h2;
}
void fragment() {
 vec3 view_dir = normalize(VIEW);
 float fresnel = pow(1.0 - clamp(dot(normalize(NORMAL), view_dir), 0.0, 1.0), 3.0);
 float fine_ripple = sin(world_pos.x * 2.3 + TIME * 0.7) * cos(world_pos.z * 1.8 - TIME * 0.55);
 float depth_mix = clamp(0.30 + fresnel * 0.48 + fine_ripple * 0.035, 0.0, 1.0);
 float foam = smoothstep(0.56, 0.92, wave_signal + fine_ripple * 0.09) * foam_strength;
 vec3 water = mix(deep_color.rgb, shallow_color.rgb, depth_mix);
 water = mix(water, vec3(0.66, 0.82, 0.80), foam * 0.11);
 ALBEDO = water;
 ROUGHNESS = gloss;
 METALLIC = 0.12;
 SPECULAR = 0.92;
 ALPHA = 0.97;
}
"""
	water_material = ShaderMaterial.new()
	water_material.shader = water_shader
	mi.material_override = water_material
	add_child(mi)
	var fl = MeshInstance3D.new()
	var fm = PlaneMesh.new()
	fm.size = Vector2(3000, 3000)
	fl.mesh = fm
	var fmat = StandardMaterial3D.new()
	fmat.albedo_color = Color(0.45, 0.5, 0.42)
	fl.material_override = fmat
	fl.position.y = -8.0
	add_child(fl)

func _make_terrain_material() -> ShaderMaterial:
	var shader = Shader.new()
	shader.code = """
shader_type spatial;
render_mode cull_disabled;
varying vec3 world_p;
varying vec3 world_n;
float hash3(vec3 p) {
 return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}
void vertex() {
 world_p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
 world_n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz + vec3(0.0, 0.0001, 0.0));
}
void fragment() {
 float fine_grain = hash3(floor(world_p * 3.4));
 float broad_grain = hash3(floor(world_p * 0.38));
 float slope = 1.0 - clamp(world_n.y, 0.0, 1.0);
 float variation = (fine_grain - 0.5) * 0.085 + (broad_grain - 0.5) * 0.13;
 vec3 base = COLOR.rgb * (0.96 + variation);
 base = mix(base, base * vec3(0.72, 0.75, 0.78), smoothstep(0.12, 0.78, slope) * 0.16);
 ALBEDO = base;
 ROUGHNESS = mix(0.98, 0.82, slope);
}
"""
	var material = ShaderMaterial.new()
	material.shader = shader
	return material

func _build_grasslands() -> void:
	# Uma única malha instanciada mantém milhares de folhas animadas com poucos draw calls.
	var blade_vertices = PackedVector3Array([
		Vector3(-0.035, 0.0, 0.0), Vector3(0.035, 0.0, 0.0), Vector3(0.012, 0.56, 0.0),
		Vector3(-0.035, 0.0, 0.0), Vector3(0.012, 0.56, 0.0), Vector3(-0.018, 0.34, 0.0),
		Vector3(0.0, 0.0, -0.035), Vector3(0.0, 0.0, 0.035), Vector3(0.0, 0.56, 0.012),
		Vector3(0.0, 0.0, -0.035), Vector3(0.0, 0.56, 0.012), Vector3(0.0, 0.34, -0.018)
	])
	var blade_normals = PackedVector3Array()
	for i in 6:
		blade_normals.append(Vector3(0, 0, 1))
	for i in 6:
		blade_normals.append(Vector3(1, 0, 0))
	var blade_indices = PackedInt32Array()
	for i in 12:
		blade_indices.append(i)
	var arrays = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = blade_vertices
	arrays[Mesh.ARRAY_NORMAL] = blade_normals
	arrays[Mesh.ARRAY_INDEX] = blade_indices
	var blade_mesh = ArrayMesh.new()
	blade_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var grass_shader = Shader.new()
	grass_shader.code = """
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
uniform float wind_strength = 0.75;
varying float blade_y;
varying vec4 instance_data;
void vertex() {
 blade_y = VERTEX.y;
 instance_data = INSTANCE_CUSTOM;
 float phase = INSTANCE_CUSTOM.g * 6.28318 + MODEL_MATRIX[3].x * 0.065 + MODEL_MATRIX[3].z * 0.045;
 float sway = sin(TIME * 1.55 + phase) * VERTEX.y * 0.105 * wind_strength;
 float gust = cos(TIME * 0.92 + phase * 0.63) * VERTEX.y * 0.045 * wind_strength;
 VERTEX.x += sway;
 VERTEX.z += gust;
}
void fragment() {
 vec3 lush = vec3(0.10, 0.34, 0.085);
 vec3 dry = vec3(0.39, 0.36, 0.15);
 vec3 frost = vec3(0.47, 0.61, 0.62);
 vec3 biome = mix(lush, dry, smoothstep(0.42, 0.58, instance_data.b));
 biome = mix(biome, frost, smoothstep(0.86, 0.98, instance_data.b));
 vec3 tip = mix(vec3(0.25, 0.48, 0.13), vec3(0.72, 0.74, 0.48), smoothstep(0.42, 0.58, instance_data.b));
 ALBEDO = mix(biome, tip, clamp(blade_y / 0.56, 0.0, 1.0)) * (0.90 + instance_data.r * 0.18);
 ROUGHNESS = 0.96;
}
"""
	grass_material = ShaderMaterial.new()
	grass_material.shader = grass_shader
	blade_mesh.surface_set_material(0, grass_material)
	var multi = MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_custom_data = true
	multi.mesh = blade_mesh
	var rr = RandomNumberGenerator.new()
	rr.seed = 74291
	var transforms: Array[Transform3D] = []
	var custom: Array[Color] = []
	var zones = [
		[Vector2(0, 0), 114.0, 1120, 0.18],
		[Vector2(225, 25), 35.0, 190, 0.28],
		[Vector2(-235, -45), 39.0, 190, 0.66],
		[Vector2(35, 235), 31.0, 190, 0.38],
		[Vector2(-35, -245), 36.0, 190, 0.94]
	]
	for zone in zones:
		var center: Vector2 = zone[0]
		var radius: float = zone[1]
		var wanted: int = zone[2]
		var biome: float = zone[3]
		var placed = 0
		var attempts = 0
		while placed < wanted and attempts < wanted * 18:
			attempts += 1
			var x = center.x + rr.randf_range(-radius, radius)
			var z = center.y + rr.randf_range(-radius, radius)
			if Vector2(x - center.x, z - center.y).length() > radius:
				continue
			var h = height_at(x, z)
			if h < 0.95 or not _flat(x, z, h, 2.2):
				continue
			if center == Vector2.ZERO and Vector2(x, z).length() > 120.0:
				continue
			if Vector2(x, z).distance_to(Vector2(spawn_point.x, spawn_point.z)) < 7.0:
				continue
			var size = rr.randf_range(0.72, 1.34)
			var basis = Basis(Vector3.UP, rr.randf() * TAU).scaled(Vector3(size, size * rr.randf_range(0.75, 1.35), size))
			transforms.append(Transform3D(basis, Vector3(x, h - 0.015, z)))
			custom.append(Color(rr.randf(), rr.randf(), biome, 1.0))
			placed += 1
	multi.instance_count = transforms.size()
	for i in transforms.size():
		multi.set_instance_transform(i, transforms[i])
		multi.set_instance_custom_data(i, custom[i])
	grass_total = transforms.size()
	grass_mmi = MultiMeshInstance3D.new()
	grass_mmi.name = "WindAnimatedGrass"
	grass_mmi.multimesh = multi
	grass_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	grass_mmi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(grass_mmi)
	_build_fireflies(rr)

func _build_fireflies(rr: RandomNumberGenerator) -> void:
	var firefly_shader = Shader.new()
	firefly_shader.code = """
shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled;
varying float phase;
void vertex() {
 phase = INSTANCE_CUSTOM.r;
 VERTEX.y += sin(TIME * 1.4 + phase * 6.28318) * 0.11;
 VERTEX.x += cos(TIME * 0.85 + phase * 6.28318) * 0.045;
}
void fragment() {
 float pulse = 0.28 + 0.72 * (0.5 + 0.5 * sin(TIME * 2.4 + phase * 6.28318));
 vec3 glow = vec3(0.48, 1.0, 0.30);
 ALBEDO = glow;
 EMISSION = glow * (1.8 + pulse * 2.2);
 ALPHA = pulse * 0.92;
}
"""
	var glow_mat = ShaderMaterial.new()
	glow_mat.shader = firefly_shader
	var orb = SphereMesh.new()
	orb.radius = 0.035
	orb.height = 0.07
	orb.radial_segments = 8
	orb.rings = 4
	orb.material = glow_mat
	var multi = MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_custom_data = true
	multi.mesh = orb
	var instances: Array[Transform3D] = []
	var phases: Array[Color] = []
	var areas = [[Vector2(0, 0), 90.0], [Vector2(35, 235), 25.0], [Vector2(225, 25), 28.0]]
	for area in areas:
		var center: Vector2 = area[0]
		for i in 28:
			var x = center.x + rr.randf_range(-area[1], area[1])
			var z = center.y + rr.randf_range(-area[1], area[1])
			var h = height_at(x, z)
			if h < 1.2:
				continue
			var size = rr.randf_range(0.65, 1.25)
			var basis = Basis().scaled(Vector3.ONE * size)
			instances.append(Transform3D(basis, Vector3(x, h + rr.randf_range(0.35, 1.7), z)))
			phases.append(Color(rr.randf(), 0, 0, 1))
	multi.instance_count = instances.size()
	for i in instances.size():
		multi.set_instance_transform(i, instances[i])
		multi.set_instance_custom_data(i, phases[i])
	firefly_total = instances.size()
	firefly_mmi = MultiMeshInstance3D.new()
	firefly_mmi.name = "NightFireflies"
	firefly_mmi.multimesh = multi
	firefly_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	firefly_mmi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	firefly_mmi.visible = false
	add_child(firefly_mmi)

func _build_extra_islands() -> void:
	# Quatro ilhas navegáveis; malhas simples e leves para manter FPS no Android.
	_create_island(Vector2(225, 25), 42.0, 5.0, Color(0.24, 0.48, 0.2), 101)
	_create_island(Vector2(-235, -45), 48.0, 7.0, Color(0.72, 0.57, 0.31), 202)
	_create_island(Vector2(35, 235), 38.0, 9.0, Color(0.2, 0.42, 0.34), 303)
	_create_island(Vector2(-35, -245), 44.0, 6.0, Color(0.68, 0.82, 0.88), 404)
	_create_portal_gate(Vector3(35, 0, 235), Color(0.15, 0.95, 0.42), "PORTAL DA SELVA")
	_create_portal_gate(Vector3(-235, 0, -45), Color(1.0, 0.65, 0.18), "PORTAL DO DESERTO")
	_create_portal_gate(Vector3(-35, 0, -245), Color(0.2, 0.85, 1.0), "PORTAL CRISTALINO")

func _create_portal_gate(center: Vector3, glow: Color, gate_name: String) -> void:
	var gate = Node3D.new()
	gate.position = Vector3(center.x, height_at(center.x, center.z), center.z)
	add_child(gate)
	var glow_mat = StandardMaterial3D.new()
	glow_mat.albedo_color = Color(glow.r, glow.g, glow.b, 0.42)
	glow_mat.emission_enabled = true
	glow_mat.emission = glow
	glow_mat.emission_energy_multiplier = 1.8
	glow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for side in [-1.0, 1.0]:
		var pillar = MeshInstance3D.new()
		var pm = CylinderMesh.new()
		pm.top_radius = 0.32
		pm.bottom_radius = 0.48
		pm.height = 3.8
		pillar.mesh = pm
		pillar.material_override = glow_mat
		pillar.position = Vector3(side * 1.5, 1.9, 0)
		gate.add_child(pillar)
	var lintel = MeshInstance3D.new()
	var lm = BoxMesh.new()
	lm.size = Vector3(3.5, 0.55, 0.6)
	lintel.mesh = lm
	lintel.material_override = glow_mat
	lintel.position = Vector3(0, 3.75, 0)
	gate.add_child(lintel)
	var shimmer = MeshInstance3D.new()
	var plane = PlaneMesh.new()
	plane.size = Vector2(2.7, 3.2)
	shimmer.mesh = plane
	shimmer.material_override = glow_mat
	shimmer.position = Vector3(0, 1.8, 0.08)
	shimmer.rotation.x = deg_to_rad(90.0)
	gate.add_child(shimmer)
	var gate_label = Label3D.new()
	gate_label.text = gate_name
	gate_label.font_size = 32
	gate_label.outline_size = 8
	gate_label.modulate = glow.lightened(0.25)
	gate_label.position = Vector3(0, 4.7, 0)
	gate_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	gate.add_child(gate_label)

func _create_island(center: Vector2, radius: float, peak: float, tint: Color, seed_value: int) -> void:
	var verts = PackedVector3Array()
	var cols = PackedColorArray()
	var norms = PackedVector3Array()
	var indices = PackedInt32Array()
	var steps = 32
	var extent = radius * 1.35
	for z in range(steps + 1):
		for x in range(steps + 1):
			var lx = (float(x) / steps * 2.0 - 1.0) * extent
			var lz = (float(z) / steps * 2.0 - 1.0) * extent
			var d = Vector2(lx, lz).length() / radius
			# A mesma função define a malha, a colisão, a vegetação e os animais.
			var y = height_at(center.x + lx, center.y + lz)
			verts.append(Vector3(center.x + lx, y, center.y + lz))
			var c = Color(0.78, 0.7, 0.48).lerp(tint, smoothstep(0.78, 0.45, d))
			if d > 0.9: c = Color(0.68, 0.62, 0.46)
			cols.append(c)
	for z in range(steps + 1):
		for x in range(steps + 1):
			var left = verts[z * (steps + 1) + max(x - 1, 0)]
			var right = verts[z * (steps + 1) + min(x + 1, steps)]
			var back = verts[max(z - 1, 0) * (steps + 1) + x]
			var front = verts[min(z + 1, steps) * (steps + 1) + x]
			norms.append(Vector3(left.y - right.y, 2.0 * extent / steps, back.y - front.y).normalized())
	for z in range(steps):
		for x in range(steps):
			var a = z * (steps + 1) + x
			indices.append_array(PackedInt32Array([a, a + 1, a + steps + 1, a + 1, a + steps + 2, a + steps + 1]))
	var arrays = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	if terrain_material == null:
		terrain_material = _make_terrain_material()
	mesh.surface_set_material(0, terrain_material)
	var island_mesh = MeshInstance3D.new()
	island_mesh.mesh = mesh
	add_child(island_mesh)
	var body = StaticBody3D.new()
	var collision = CollisionShape3D.new()
	collision.shape = mesh.create_trimesh_shape()
	body.add_child(collision)
	add_child(body)
	# Recursos temáticos próximos ao centro de cada ilha.
	var rr = RandomNumberGenerator.new()
	rr.seed = seed_value
	for i in range(9):
		var ang = rr.randf() * TAU
		var dist = rr.randf_range(8.0, radius * 0.58)
		var px = center.x + cos(ang) * dist
		var pz = center.y + sin(ang) * dist
		var node = ResourceNode.new()
		node.kind = "bush" if seed_value != 404 else "rock"
		node.position = Vector3(px, height_at(px, pz), pz)
		add_child(node)

func _build_cave_and_factory() -> void:
	# Entrada de caverna com interior escuro e veios minerais visíveis.
	var cave_pos = Vector3(-62.0, height_at(-62.0, -82.0), -82.0)
	var cave = Node3D.new()
	cave.position = cave_pos
	add_child(cave)
	var dark = MeshInstance3D.new()
	var mouth = SphereMesh.new()
	mouth.radius = 3.4
	mouth.height = 5.2
	dark.mesh = mouth
	var black = StandardMaterial3D.new()
	black.albedo_color = Color(0.025, 0.035, 0.045)
	black.roughness = 1.0
	dark.material_override = black
	dark.position = Vector3(0, 2.3, -1.5)
	dark.scale = Vector3(1.3, 0.8, 0.45)
	cave.add_child(dark)
	for side in [-1.0, 1.0]:
		var rock = MeshInstance3D.new()
		var rm = SphereMesh.new()
		rm.radius = 1.7
		rm.height = 3.2
		rock.mesh = rm
		var stone_mat = StandardMaterial3D.new()
		stone_mat.albedo_color = Color(0.28, 0.29, 0.3)
		rock.material_override = stone_mat
		rock.position = Vector3(side * 3.0, 1.2, 0)
		cave.add_child(rock)
	for spec in [["coal", Vector3(-4.0, 0.3, -3.0)], ["copper", Vector3(4.0, 0.3, -4.0)], ["gold", Vector3(-2.0, 0.3, -7.0)], ["diamond", Vector3(2.0, 0.3, -8.0)]]:
		var ore_node = ResourceNode.new()
		ore_node.kind = spec[0]
		ore_node.position = cave_pos + spec[1]
		add_child(ore_node)
	# Fábrica/forja como estação de fabricação avançada.
	var factory = StaticBody3D.new()
	factory.position = _find_spawn() + Vector3(4, 0, -3)
	factory.position.y = height_at(factory.position.x, factory.position.z)
	factory.add_to_group("factory")
	var base_mesh = MeshInstance3D.new()
	var box = BoxMesh.new()
	box.size = Vector3(4.5, 1.0, 3.0)
	base_mesh.mesh = box
	var metal = StandardMaterial3D.new()
	metal.albedo_color = Color(0.22, 0.27, 0.31)
	metal.metallic = 0.65
	metal.roughness = 0.35
	base_mesh.material_override = metal
	base_mesh.position.y = 0.55
	factory.add_child(base_mesh)
	var chimney = MeshInstance3D.new()
	var cyl = CylinderMesh.new()
	cyl.top_radius = 0.35
	cyl.bottom_radius = 0.48
	cyl.height = 3.2
	chimney.mesh = cyl
	chimney.material_override = metal
	chimney.position = Vector3(1.4, 2.4, -0.6)
	factory.add_child(chimney)
	var cs = CollisionShape3D.new()
	var shape = BoxShape3D.new()
	shape.size = Vector3(4.5, 1.0, 3.0)
	cs.shape = shape
	cs.position.y = 0.55
	factory.add_child(cs)
	add_child(factory)

func travel_to_world(world_id: String) -> void:
	var destinations = {
		"portal_jungle": Vector3(35, 16, 235),
		"portal_desert": Vector3(-235, 14, -45),
		"portal_crystal": Vector3(-35, 13, -245)
	}
	if not destinations.has(world_id): return
	player.global_position = destinations[world_id]
	player.velocity = Vector3.ZERO
	hud.toast("Portal ativado! Novo território descoberto.")

func _find_spawn() -> Vector3:
	for r in range(125, 0, -1):
		var h = height_at(0, r)
		if h > 0.9:
			return Vector3(0, h, r - 3)
	return Vector3(0, 2, 0)

# ------------------------------------------------------------------ ambiente
func _build_environment() -> void:
	sky_mat = ProceduralSkyMaterial.new()
	var sky = Sky.new()
	sky.sky_material = sky_mat
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ambient_light_energy = 0.82
	env.fog_enabled = true
	env.fog_density = 0.0016
	var we = WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 70.0
	sun.light_color = Color(1.0, 0.91, 0.78)
	sun.light_energy = 1.1
	add_child(sun)
	rain = CPUParticles3D.new()
	rain.amount = 350
	rain.lifetime = 0.7
	rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	rain.emission_box_extents = Vector3(12, 0.1, 12)
	rain.direction = Vector3(0, -1, 0)
	rain.spread = 2.0
	rain.initial_velocity_min = 22.0
	rain.initial_velocity_max = 26.0
	rain.gravity = Vector3.ZERO
	rain.local_coords = false
	rain.emitting = false
	var bm = BoxMesh.new()
	bm.size = Vector3(0.02, 0.5, 0.02)
	var rm = StandardMaterial3D.new()
	rm.albedo_color = Color(0.7, 0.8, 1.0, 0.6)
	rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.material = rm
	rain.mesh = bm
	add_child(rain)

func weather_name() -> String:
	match weather:
		"rain":
			return "Chuva"
		"fog":
			return "Neblina"
	return "Limpo"

func _update_sky(delta: float) -> void:
	var nt = time_of_day + delta / DAY_LENGTH
	if nt >= 1.0:
		day += 1
	time_of_day = fposmod(nt, 1.0)
	var a = time_of_day * TAU
	sun.rotation = Vector3(a - 1.5 * PI, 0.6, 0.0)
	var h = sin(a - PI / 2.0)
	var dayk = clamp(h * 2.0 + 0.3, 0.0, 1.0)
	var dawn = clamp(1.0 - abs(h) * 3.0, 0.0, 1.0)
	weather_timer -= delta
	if weather_timer <= 0.0:
		weather_timer = randf_range(90.0, 240.0)
		var r = randf()
		weather = "clear" if r < 0.55 else ("rain" if r < 0.8 else "fog")
		if weather != "clear":
			hud.toast("O tempo mudou: " + weather_name())
	rain_level = move_toward(rain_level, 1.0 if weather == "rain" else 0.0, delta * 0.2)
	fog_level = move_toward(fog_level, 1.0 if weather == "fog" else (0.4 if weather == "rain" else 0.0), delta * 0.2)
	sun.light_energy = dayk * (1.0 - 0.6 * rain_level) * 1.18
	sun.light_color = Color(1.0, 0.72, 0.48).lerp(Color(0.91, 0.96, 1.0), dayk)
	var gray = Color(0.45, 0.48, 0.52)
	var top = Color(0.02, 0.03, 0.08).lerp(Color(0.25, 0.5, 0.85), dayk).lerp(gray * dayk, max(rain_level, fog_level) * 0.7)
	var hor = Color(0.05, 0.06, 0.12).lerp(Color(0.65, 0.78, 0.9), dayk).lerp(Color(0.95, 0.55, 0.3), dawn * 0.6).lerp(gray * dayk, max(rain_level, fog_level) * 0.7)
	sky_mat.sky_top_color = top
	sky_mat.sky_horizon_color = hor
	sky_mat.ground_horizon_color = hor
	sky_mat.ground_bottom_color = Color(0.03, 0.04, 0.06)
	env.ambient_light_energy = 0.3 + 0.7 * dayk
	env.fog_light_color = hor
	env.fog_density = 0.0015 + 0.012 * fog_level
	if grass_material != null:
		grass_material.set_shader_parameter("wind_strength", 0.75 + rain_level * 1.8)
	if firefly_mmi != null:
		firefly_mmi.visible = dayk < 0.20
	rain.global_position = player.global_position + Vector3(0, 12, 0)
	rain.emitting = rain_level > 0.4

func apply_settings() -> void:
	var s = GameData.settings
	# Perfis gráficos: 0 = ultra, 1 = semi alto, 2 = semi baixo.
	var q = clampi(int(s["quality"]), 0, 2)
	var render_scales = [1.0, 0.85, 0.68]
	var shadow_distances = [110.0, 72.0, 32.0]
	sun.shadow_enabled = bool(s["shadows"]) and q < 2
	sun.directional_shadow_max_distance = shadow_distances[q]
	get_viewport().scaling_3d_scale = render_scales[q]
	if water_material != null:
		water_material.set_shader_parameter("wave_strength", [0.19, 0.14, 0.09][q])
		water_material.set_shader_parameter("gloss", [0.11, 0.17, 0.24][q])
		water_material.set_shader_parameter("foam_strength", [0.62, 0.44, 0.24][q])
	if grass_mmi != null and grass_mmi.multimesh != null:
		grass_mmi.multimesh.visible_instance_count = int(grass_total * [1.0, 0.72, 0.38][q])
	if firefly_mmi != null and firefly_mmi.multimesh != null:
		firefly_mmi.multimesh.visible_instance_count = int(firefly_total * [1.0, 0.78, 0.52][q])
	if player != null and player.cam != null:
		player.cam.far = max(120.0, float(s["view"]))
	if env != null:
		env.fog_density = [0.0010, 0.00165, 0.0026][q]
		env.ambient_light_energy = [0.92, 0.82, 0.72][q]
	if rain != null:
		rain.amount = [500, 300, 160][q]
	AudioServer.set_bus_volume_db(0, linear_to_db(max(s["volume"], 0.001)))
	player.apply_settings()
	hud.apply_settings()

# ------------------------------------------------------------------ população
func _flat(x: float, z: float, h: float, lim: float) -> bool:
	return abs(height_at(x + 1.5, z) - h) < lim and abs(height_at(x, z + 1.5) - h) < lim

func _find_spot(center: Vector2, rmin: float, rmax: float, hmin: float, hmax: float) -> Vector3:
	for i in 300:
		var a = rng.randf() * TAU
		var r = rng.randf_range(rmin, rmax)
		var x = center.x + cos(a) * r
		var z = center.y + sin(a) * r
		if abs(x) > 148.0 or abs(z) > 148.0:
			continue
		var h = height_at(x, z)
		if h >= hmin and h <= hmax and _flat(x, z, h, 1.4):
			if player != null and Vector2(x, z).distance_to(Vector2(player.global_position.x, player.global_position.z)) < 25.0:
				continue
			return Vector3(x, h, z)
	return Vector3(center.x, max(height_at(center.x, center.y), 0.5), center.y)

func _scatter(kind: String, count: int, hmin: float, hmax: float) -> void:
	var placed = 0
	var tries = 0
	while placed < count and tries < count * 40:
		tries += 1
		var x = rng.randf_range(-148.0, 148.0)
		var z = rng.randf_range(-148.0, 148.0)
		var h = height_at(x, z)
		if h < hmin or h > hmax:
			continue
		if Vector2(x, z).distance_to(Vector2(spawn_point.x, spawn_point.z)) < 5.0:
			continue
		if not _flat(x, z, h, 1.8):
			continue
		var n = ResourceNode.new()
		n.kind = kind
		n.position = Vector3(x, h, z)
		n.rotation.y = rng.randf() * TAU
		var sc = rng.randf_range(0.8, 1.3)
		if kind == "rock" or kind == "ore" or kind == "coal":
			sc = rng.randf_range(0.7, 1.5)
		n.scale = Vector3(sc, sc, sc)
		add_child(n)
		placed += 1

func _populate() -> void:
	_scatter("tree", 260, 1.6, 12.0)
	_scatter("palm", 50, 0.5, 1.6)
	_scatter("rock", 90, 0.6, 20.0)
	_scatter("pebble", 190, 0.2, 1.5)
	_scatter("ore", 30, 6.0, 22.0)
	_scatter("copper", 24, 2.0, 15.0)
	_scatter("gold", 12, 8.0, 22.0)
	_scatter("diamond", 6, 10.0, 23.0)
	_scatter("coal", 24, 4.0, 18.0)
	_scatter("clay", 20, -0.1, 0.6)
	_scatter("bush", 80, 1.6, 10.0)
	_scatter("mushroom", 40, 1.6, 9.0)
	_make_ruin(_find_spot(Vector2(35, -35), 8, 25, 9.0, 18.0), 0, "Ruínas da montanha")
	_make_ruin(_find_spot(Vector2(-135, -110), 0, 8, 1.0, 9.0), 1, "Ilhota do noroeste")
	_make_ruin(_find_spot(Vector2(125, 120), 0, 8, 1.0, 9.0), 2, "Ilhota do sudeste")
	_make_ruin(_find_spot(Vector2(-35, 38), 20, 30, 1.0, 7.0), 3, "Ruínas do lago")
	_static_piece("crate", spawn_point + Vector3(4, 0, 0), {})

func _static_piece(id: String, pos: Vector3, st: Dictionary) -> void:
	var p = Piece.new()
	p.id = id
	p.main = self
	p.state = st
	add_child(p)
	p.global_position = Vector3(pos.x, height_at(pos.x, pos.z), pos.z)

func _make_ruin(c: Vector3, idx: int, pname: String) -> void:
	for k in 4:
		var a = k * PI / 2.0 + 0.4
		var x = c.x + cos(a) * 3.5
		var z = c.z + sin(a) * 3.5
		var body = StaticBody3D.new()
		var mi = MeshInstance3D.new()
		var bm = BoxMesh.new()
		bm.size = Vector3(0.7, 3.0 - (k % 2) * 1.2, 0.7)
		mi.mesh = bm
		var mat = StandardMaterial3D.new()
		mat.albedo_color = Color(0.55, 0.55, 0.5)
		mi.material_override = mat
		mi.position.y = bm.size.y / 2.0 - 0.3
		body.add_child(mi)
		var cs = CollisionShape3D.new()
		var bs = BoxShape3D.new()
		bs.size = bm.size
		cs.shape = bs
		cs.position.y = mi.position.y
		body.add_child(cs)
		body.position = Vector3(x, height_at(x, z), z)
		add_child(body)
	_static_piece("note", c, {"idx": idx})
	pois.append({"name": pname, "pos": Vector3(c.x, c.y, c.z), "found": false})

func _populate_animals() -> void:
	for k in [["rabbit", 14], ["crab", 12], ["boar", 8], ["wolf", 4], ["fox", 7], ["deer", 8], ["squirrel", 10], ["chicken", 8], ["turtle", 6], ["goat", 7], ["duck", 8], ["bear", 3], ["parrot", 8], ["penguin", 5]]:
		for i in k[1]:
			_spawn_animal(k[0])

func _spawn_animal(kind: String) -> void:
	var d = Animal.DEF[kind]
	var pos = _find_spot(Vector2.ZERO, 0.0, 140.0, d["hmin"], d["hmax"])
	var a = Animal.new()
	a.kind = kind
	a.main = self
	a.player = player
	add_child(a)
	a.global_position = pos

func animal_died(kind: String) -> void:
	await get_tree().create_timer(150.0).timeout
	if is_inside_tree():
		_spawn_animal(kind)

func spawn_boat(type: String, pos: Vector3, rot: float, dur: float):
	var b = Boat.new()
	b.main = self
	b.type = type
	b.dur = dur
	add_child(b)
	b.global_position = Vector3(pos.x, 0.12, pos.z)
	b.rotation.y = rot
	boats.append(b)
	return b

# ------------------------------------------------------------------ construção
func key(x: float, z: float) -> String:
	return "%d,%d" % [round(x), round(z)]

func compute_place(id: String, hit: Vector3, rot_deg: float, snap: bool = true) -> Dictionary:
	var rot = deg_to_rad(fposmod(rot_deg, 360.0))
	var pos = hit
	var err = ""
	match id:
		"foundation":
			var foundation_spacing = 4.0 if snap else 0.5
			var foundation_x = round(hit.x / foundation_spacing) * foundation_spacing if snap else hit.x
			var foundation_z = round(hit.z / foundation_spacing) * foundation_spacing if snap else hit.z
			var foundation_heights = [height_at(foundation_x - 2, foundation_z - 2), height_at(foundation_x + 2, foundation_z - 2), height_at(foundation_x - 2, foundation_z + 2), height_at(foundation_x + 2, foundation_z + 2), height_at(foundation_x, foundation_z)]
			var foundation_max = foundation_heights.max()
			var foundation_min = foundation_heights.min()
			pos = Vector3(foundation_x, foundation_max, foundation_z)
			if foundation_min < 0.0:
				err = "Terreno alagado"
			elif foundation_max - foundation_min > 2.2:
				err = "Terreno muito inclinado"
			else:
				for foundation_piece in pieces:
					if foundation_piece.id == "foundation" and Vector2(foundation_piece.global_position.x - foundation_x, foundation_piece.global_position.z - foundation_z).length() < 2.8:
						err = "Já existe uma fundação muito perto"
						break
		"wall", "door", "window":
			var wall_grid_step = 0.5
			var wall_x = round(hit.x / wall_grid_step) * wall_grid_step if snap else hit.x
			var wall_z = round(hit.z / wall_grid_step) * wall_grid_step if snap else hit.z
			var wall_y = height_at(wall_x, wall_z)
			# Se a peça estiver sobre uma fundação, alinha a base à altura dela.
			var nearest_foundation_distance = 999.0
			for support_piece in pieces:
				if support_piece.id == "foundation":
					var support_distance = Vector2(support_piece.global_position.x - wall_x, support_piece.global_position.z - wall_z).length()
					if support_distance < 2.9 and support_distance < nearest_foundation_distance:
						nearest_foundation_distance = support_distance
						wall_y = support_piece.global_position.y + 0.25
			pos = Vector3(wall_x, wall_y, wall_z)
			if wall_y < 0.0:
				err = "Terreno alagado"
			else:
				for existing_wall in pieces:
					if ["wall", "door", "window"].has(existing_wall.id) and existing_wall.global_position.distance_to(pos) < 0.8:
						err = "Já existe uma parede neste local"
						break
		"roof":
			var roof_grid_step = 4.0 if snap else 0.5
			var roof_x = round(hit.x / roof_grid_step) * roof_grid_step if snap else hit.x
			var roof_z = round(hit.z / roof_grid_step) * roof_grid_step if snap else hit.z
			var roof_top = -1000.0
			# Compatibilidade com paredes já construídas no encaixe antigo.
			if snap:
				for roof_key in [key(roof_x, roof_z - 2), key(roof_x, roof_z + 2), key(roof_x - 2, roof_z), key(roof_x + 2, roof_z)]:
					if wall_tops.has(roof_key):
						roof_top = max(roof_top, wall_tops[roof_key])
			# Também aceita paredes posicionadas livremente e giradas em qualquer ângulo.
			if roof_top < -999.0:
				for nearby_wall in pieces:
					if ["wall", "door", "window"].has(nearby_wall.id):
						var nearby_wall_distance = Vector2(nearby_wall.global_position.x - roof_x, nearby_wall.global_position.z - roof_z).length()
						if nearby_wall_distance <= 3.2:
							roof_top = max(roof_top, nearby_wall.global_position.y + 2.6)
			pos = Vector3(roof_x, roof_top if roof_top > -999.0 else hit.y, roof_z)
			if roof_top < -999.0:
				err = "Aproxime o telhado de uma parede ou porta"
			elif roof_pos.has(key(roof_x, roof_z)):
				err = "Já existe um telhado aqui"
			elif roof_top < 0.0:
				err = "Altura inválida para o telhado"
		_:
			var object_grid_step = 0.5
			var object_x = round(hit.x / object_grid_step) * object_grid_step if snap else hit.x
			var object_z = round(hit.z / object_grid_step) * object_grid_step if snap else hit.z
			if id == "farm" and snap:
				object_x = round(hit.x / 2.0) * 2.0
				object_z = round(hit.z / 2.0) * 2.0
			pos = Vector3(object_x, height_at(object_x, object_z), object_z)
			if pos.y < 0.15:
				err = "Não é possível construir na água"
			else:
				for nearby_piece in pieces:
					if nearby_piece.id != "drop" and nearby_piece.id != "foundation" and nearby_piece.id != "roof" and nearby_piece.id != "wall" and nearby_piece.id != "door" and nearby_piece.id != "window":
						if nearby_piece.global_position.distance_to(pos) < 1.6:
							err = "Muito perto de outra construção"
							break
	return {"pos": pos, "rot": rot, "err": err}

func place_piece(id: String, pos: Vector3, rot_y: float, st: Dictionary = {}):
	var p = Piece.new()
	p.id = id
	p.main = self
	p.state = st
	add_child(p)
	p.global_position = pos
	p.rotation.y = rot_y
	pieces.append(p)
	match id:
		"foundation":
			found_pos[key(pos.x, pos.z)] = pos.y
		"wall", "door", "window":
			wall_tops[key(pos.x, pos.z)] = pos.y + 2.6
		"roof":
			roof_pos[key(pos.x, pos.z)] = pos.y
	if base_pos == null and (id == "campfire" or id == "foundation" or id == "workbench" or id == "farm"):
		base_pos = pos
	_recalc_base()
	return p

func remove_piece(p) -> void:
	pieces.erase(p)
	p.queue_free()

func _recalc_base() -> void:
	var walls = 0
	var roofs = 0
	var total = 0
	var bench = false
	for p in pieces:
		if p.id == "drop":
			continue
		total += 1
		if p.id == "wall" or p.id == "door" or p.id == "window":
			walls += 1
		elif p.id == "roof":
			roofs += 1
		elif p.id == "workbench":
			bench = true
	var lv = 1
	if total >= 3:
		lv = 2
	if walls >= 4 and roofs >= 1:
		lv = 3
	if total >= 20 and roofs >= 2 and bench:
		lv = 4
	if total >= 40 and roofs >= 4 and bench:
		lv = 5
	base_lv = lv

# ------------------------------------------------------------------ mapa
func _map_color(ix: int, iz: int) -> Color:
	var cell = 2.0 * MAP_HALF / MAP_RES
	var x = ix * cell - MAP_HALF + cell / 2.0
	var z = iz * cell - MAP_HALF + cell / 2.0
	var h = height_at(x, z)
	if h < -1.5:
		return Color(0.1, 0.3, 0.5)
	if h < 0.0:
		return Color(0.2, 0.5, 0.65)
	if h < 0.8:
		return Color(0.85, 0.77, 0.5)
	if h < 12.0:
		return Color(0.25, 0.55, 0.22)
	return Color(0.5, 0.48, 0.45)

func _init_map() -> void:
	map_img = Image.create(MAP_RES, MAP_RES, false, Image.FORMAT_RGBA8)
	map_img.fill(Color(0.08, 0.08, 0.1))
	revealed.resize(MAP_RES * MAP_RES)
	revealed.fill(0)
	map_tex = ImageTexture.create_from_image(map_img)

func reveal_around(p: Vector3) -> void:
	var cell = 2.0 * MAP_HALF / MAP_RES
	var cx = int((p.x + MAP_HALF) / cell)
	var cz = int((p.z + MAP_HALF) / cell)
	var changed = false
	for dz in range(-7, 8):
		for dx in range(-7, 8):
			if dx * dx + dz * dz > 49:
				continue
			var ix = cx + dx
			var iz = cz + dz
			if ix < 0 or iz < 0 or ix >= MAP_RES or iz >= MAP_RES:
				continue
			var i = iz * MAP_RES + ix
			if revealed[i] == 0:
				revealed[i] = 1
				map_img.set_pixel(ix, iz, _map_color(ix, iz))
				changed = true
	if changed:
		map_tex.update(map_img)

func _check_pois() -> void:
	for p in pois:
		if not p["found"] and player.global_position.distance_to(p["pos"]) < 12.0:
			p["found"] = true
			hud.toast("Local descoberto: " + p["name"])
			player.count("poi")
			player.gain_xp(20)

# ------------------------------------------------------------------ loop
func _process(delta):
	_update_sky(delta)
	_acc += delta
	if _acc >= 0.5:
		_acc = 0.0
		reveal_around(player.global_position)
		_check_pois()
	autosave_t += delta
	if autosave_t >= 60.0:
		autosave_t = 0.0
		save_game()

func _notification(what):
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_WM_GO_BACK_REQUEST:
		save_game()

# ------------------------------------------------------------------ save / load
func save_game() -> void:
	if no_save or player == null or player.dead:
		return
	var pl = []
	for p in pieces:
		pl.append(p.to_dict())
	var bl = []
	for b in boats:
		bl.append({"type": b.type, "pos": [b.global_position.x, b.global_position.z], "rot": b.rotation.y, "dur": b.dur})
	var found = []
	for p in pois:
		found.append(p["found"])
	var d = {
		"time": time_of_day, "day": day, "player": player.to_dict(), "pieces": pl, "boats": bl,
		"revealed": Marshalls.raw_to_base64(revealed), "pois": found,
	}
	SaveSystem.save(d)

func _load(d: Dictionary) -> void:
	time_of_day = float(d.get("time", 0.3))
	day = int(d.get("day", 1))
	for pd in d.get("pieces", []):
		var p = pd["pos"]
		place_piece(pd["id"], Vector3(p[0], p[1], p[2]), float(pd["rot"]), pd.get("state", {}))
	for bd in d.get("boats", []):
		spawn_boat(bd["type"], Vector3(bd["pos"][0], 0, bd["pos"][1]), float(bd["rot"]), float(bd["dur"]))
	var fl = d.get("pois", [])
	for i in min(fl.size(), pois.size()):
		pois[i]["found"] = fl[i]
	if d.has("revealed"):
		var raw = Marshalls.base64_to_raw(d["revealed"])
		if raw.size() == MAP_RES * MAP_RES:
			revealed = raw
			for iz in MAP_RES:
				for ix in MAP_RES:
					if revealed[iz * MAP_RES + ix] == 1:
						map_img.set_pixel(ix, iz, _map_color(ix, iz))
			map_tex.update(map_img)
	player.from_dict(d["player"])
	hud.toast("Jogo carregado. Bem-vindo de volta!")

func new_game() -> void:
	no_save = true
	SaveSystem.delete()
	get_tree().paused = false
	get_tree().reload_current_scene()
