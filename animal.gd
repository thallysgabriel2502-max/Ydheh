extends CharacterBody3D
# Fauna procedural com anatomia melhor definida, patas articuladas e animação leve.

const DEF = {
	"rabbit": {"hp": 8.0, "speed": 1.6, "run": 6.0, "react": 8.0, "size": Vector3(0.42, 0.34, 0.55), "color": Color(0.88, 0.82, 0.74), "meat": [1, 2], "xp": 6, "hostile": false, "hmin": 1.6, "hmax": 9.0, "ears": true, "tail": true},
	"crab": {"hp": 6.0, "speed": 1.0, "run": 3.5, "react": 4.0, "size": Vector3(0.4, 0.18, 0.35), "color": Color(0.9, 0.3, 0.19), "meat": [1, 1], "xp": 3, "hostile": false, "hmin": 0.2, "hmax": 0.9},
	"boar": {"hp": 35.0, "speed": 1.8, "run": 5.2, "react": 11.0, "dmg": 9.0, "size": Vector3(0.72, 0.62, 1.15), "color": Color(0.42, 0.27, 0.19), "meat": [2, 3], "xp": 15, "hostile": true, "hmin": 2.0, "hmax": 11.0},
	"wolf": {"hp": 50.0, "speed": 2.5, "run": 7.0, "react": 18.0, "dmg": 12.0, "size": Vector3(0.58, 0.66, 1.08), "color": Color(0.48, 0.5, 0.55), "meat": [2, 4], "xp": 30, "hostile": true, "hmin": 9.0, "hmax": 20.0},
	"fox": {"hp": 18.0, "speed": 2.0, "run": 6.8, "react": 10.0, "size": Vector3(0.42, 0.43, 0.78), "color": Color(0.9, 0.38, 0.12), "meat": [1, 2], "xp": 10, "hostile": false, "hmin": 2.0, "hmax": 12.0, "ears": true, "tail": true},
	"deer": {"hp": 28.0, "speed": 2.2, "run": 7.5, "react": 14.0, "size": Vector3(0.48, 0.82, 0.92), "color": Color(0.58, 0.36, 0.2), "meat": [2, 4], "xp": 18, "hostile": false, "hmin": 3.0, "hmax": 18.0, "ears": true, "antlers": true},
	"squirrel": {"hp": 5.0, "speed": 2.0, "run": 7.0, "react": 9.0, "size": Vector3(0.24, 0.27, 0.34), "color": Color(0.62, 0.34, 0.16), "meat": [1, 1], "xp": 4, "hostile": false, "hmin": 2.0, "hmax": 12.0, "ears": true, "tail": true},
	"chicken": {"hp": 7.0, "speed": 1.3, "run": 4.8, "react": 6.0, "size": Vector3(0.3, 0.36, 0.38), "color": Color(0.92, 0.86, 0.68), "meat": [1, 1], "xp": 5, "hostile": false, "hmin": 1.0, "hmax": 8.0, "tail": true},
	"turtle": {"hp": 24.0, "speed": 0.65, "run": 1.2, "react": 3.0, "size": Vector3(0.52, 0.35, 0.65), "color": Color(0.32, 0.52, 0.3), "meat": [1, 2], "xp": 8, "hostile": false, "hmin": 0.1, "hmax": 1.2},
	"goat": {"hp": 22.0, "speed": 1.7, "run": 5.8, "react": 10.0, "size": Vector3(0.46, 0.55, 0.72), "color": Color(0.82, 0.78, 0.68), "meat": [1, 3], "xp": 12, "hostile": false, "hmin": 5.0, "hmax": 19.0, "ears": true},
	"duck": {"hp": 8.0, "speed": 1.1, "run": 3.8, "react": 5.0, "size": Vector3(0.34, 0.32, 0.42), "color": Color(0.9, 0.83, 0.55), "meat": [1, 1], "xp": 5, "hostile": false, "hmin": 0.0, "hmax": 2.0, "tail": true},
	"bear": {"hp": 95.0, "speed": 1.8, "run": 6.0, "react": 16.0, "dmg": 20.0, "size": Vector3(0.9, 0.95, 1.25), "color": Color(0.3, 0.2, 0.14), "meat": [4, 6], "xp": 45, "hostile": true, "hmin": 8.0, "hmax": 22.0},
	"parrot": {"hp": 6.0, "speed": 2.8, "run": 7.0, "react": 10.0, "size": Vector3(0.25, 0.3, 0.32), "color": Color(0.1, 0.72, 0.3), "meat": [1, 1], "xp": 7, "hostile": false, "hmin": 1.0, "hmax": 15.0, "tail": true},
	"penguin": {"hp": 16.0, "speed": 1.0, "run": 3.0, "react": 5.0, "size": Vector3(0.38, 0.52, 0.48), "color": Color(0.12, 0.18, 0.25), "meat": [1, 2], "xp": 9, "hostile": false, "hmin": 0.0, "hmax": 3.0, "tail": true},
}

var main
var player
var kind = "rabbit"
var hp = 10.0
var dir = Vector3.ZERO
var timer = 0.0
var atk_cd = 0.0
var dead = false
var provoked = false
var leg_pivots: Array[Node3D] = []
var gait_phase = 0.0
var visual_root: Node3D
var tail_pivot: Node3D
var head_pivot: Node3D
var move_speed = 0.0
static var MATERIAL_CACHE = {}
static var SPHERE_MESH: SphereMesh

func _ready() -> void:
	var d: Dictionary = DEF[kind]
	hp = d["hp"]
	var sz: Vector3 = d["size"]
	floor_snap_length = 0.55
	floor_max_angle = deg_to_rad(50.0)
	floor_stop_on_slope = true
	visual_root = Node3D.new()
	visual_root.name = "VisualModel"
	add_child(visual_root)
	var fur = _mat(d["color"], 0.88)
	var fur_dark = _mat(d["color"].darkened(0.22), 0.92)
	var cream = _mat(Color(0.94, 0.87, 0.73), 0.9)
	var dark = _mat(Color(0.055, 0.045, 0.04), 0.48)
	var white = _mat(Color(1.0, 0.97, 0.88), 0.42)
	var pink = _mat(Color(0.86, 0.42, 0.43), 0.82)

	# Tronco com peito e ancas, em vez de uma única esfera uniforme.
	_ellipsoid(Vector3(sz.x * 1.72, sz.y * 1.18, sz.z * 1.52), Vector3(0, sz.y * 0.72, 0), fur)
	_ellipsoid(Vector3(sz.x * 1.12, sz.y * 0.92, sz.z * 0.54), Vector3(0, sz.y * 0.73, -sz.z * 0.38), fur)
	if kind in ["wolf", "fox", "deer", "goat", "rabbit"]:
		_ellipsoid(Vector3(sz.x * 0.72, sz.y * 0.84, sz.z * 0.45), Vector3(0, sz.y * 0.82, sz.z * 0.34), fur_dark)

	# Cabeça e focinho têm pivô próprio para pequenos movimentos naturais.
	head_pivot = Node3D.new()
	head_pivot.position = Vector3(0, sz.y * 1.10, -sz.z * 0.48)
	visual_root.add_child(head_pivot)
	_ellipsoid(Vector3(sz.x * 0.78, sz.y * 0.82, sz.x * 0.92), Vector3.ZERO, fur, head_pivot)
	var muzzle = Vector3(sz.x * 0.48, sz.y * 0.31, sz.x * 0.50)
	if kind in ["wolf", "fox", "boar", "bear"]:
		muzzle = Vector3(sz.x * 0.48, sz.y * 0.30, sz.x * 0.72)
	if kind == "duck":
		muzzle = Vector3(sz.x * 0.78, sz.y * 0.18, sz.x * 0.58)
	if kind == "parrot":
		muzzle = Vector3(sz.x * 0.38, sz.y * 0.42, sz.x * 0.65)
	_ellipsoid(muzzle, Vector3(0, -sz.y * 0.16, -sz.x * 0.60), cream if kind not in ["duck", "parrot", "boar"] else fur, head_pivot)

	# Olhos encaixados nas laterais da cabeça, com brilho discreto.
	var eye_r = max(0.025, sz.x * 0.12)
	for side in [-1.0, 1.0]:
		var eye_pos = Vector3(side * sz.x * 0.34, sz.y * 0.10, -sz.x * 0.46)
		_ellipsoid(Vector3(eye_r * 1.35, eye_r * 1.25, eye_r * 0.7), eye_pos, dark, head_pivot)
		_ellipsoid(Vector3(eye_r * 0.40, eye_r * 0.40, eye_r * 0.24), eye_pos + Vector3(-side * eye_r * 0.16, eye_r * 0.18, -eye_r * 0.20), white, head_pivot)

	if kind == "rabbit":
		for side in [-1.0, 1.0]:
			var ear_pos = Vector3(side * sz.x * 0.38, sz.y * 0.92, 0)
			_ellipsoid(Vector3(sz.x * 0.23, sz.y * 1.20, sz.x * 0.25), ear_pos, fur, head_pivot)
			_ellipsoid(Vector3(sz.x * 0.12, sz.y * 0.82, sz.x * 0.10), ear_pos + Vector3(0, 0, -sz.x * 0.09), pink, head_pivot)
	elif kind in ["fox", "wolf", "bear", "cat"]:
		for side in [-1.0, 1.0]:
			var ear_size = Vector3(sz.x * 0.26, sz.y * 0.42, sz.x * 0.25)
			_ellipsoid(ear_size, Vector3(side * sz.x * 0.48, sz.y * 0.68, 0), fur_dark, head_pivot)
			if kind == "fox":
				_ellipsoid(ear_size * Vector3(0.48, 0.65, 0.55), Vector3(side * sz.x * 0.48, sz.y * 0.68, -sz.x * 0.08), pink, head_pivot)
	elif kind in ["deer", "goat"]:
		for side in [-1.0, 1.0]:
			_ellipsoid(Vector3(sz.x * 0.26, sz.y * 0.16, sz.x * 0.38), Vector3(side * sz.x * 0.55, sz.y * 0.34, 0.02), fur, head_pivot)

	# Focinho, bico e dentes distinguem as espécies.
	if kind in ["wolf", "fox", "boar", "bear"]:
		_ellipsoid(Vector3(sz.x * 0.17, sz.y * 0.12, sz.x * 0.15), Vector3(0, -sz.y * 0.13, -sz.x * 0.98), dark, head_pivot)
	if kind == "boar":
		for side in [-1.0, 1.0]:
			_ellipsoid(Vector3(sz.x * 0.13, sz.y * 0.16, sz.x * 0.12), Vector3(side * sz.x * 0.48, -sz.y * 0.20, -sz.x * 0.75), cream, head_pivot)
	if kind == "duck":
		_ellipsoid(Vector3(sz.x * 0.48, sz.y * 0.12, sz.x * 0.40), Vector3(0, -sz.y * 0.16, -sz.x * 0.95), _mat(Color(1.0, 0.52, 0.08), 0.72), head_pivot)
	if kind == "parrot":
		_ellipsoid(Vector3(sz.x * 0.28, sz.y * 0.34, sz.x * 0.30), Vector3(0, -sz.y * 0.18, -sz.x * 0.88), _mat(Color(0.96, 0.66, 0.12), 0.65), head_pivot)
	if kind == "chicken":
		_ellipsoid(Vector3(sz.x * 0.18, sz.y * 0.24, sz.x * 0.12), Vector3(0, sz.y * 0.62, -sz.x * 0.05), pink, head_pivot)
		_ellipsoid(Vector3(sz.x * 0.10, sz.y * 0.15, sz.x * 0.10), Vector3(0, -sz.y * 0.28, -sz.x * 0.55), pink, head_pivot)
	if kind == "deer":
		for side in [-1.0, 1.0]:
			_add_rod(Vector3(side * sz.x * 0.28, sz.y * 0.48, 0), Vector3(side * sz.x * 0.42, sz.y * 0.98, 0.02), max(0.025, sz.x * 0.055), fur_dark, head_pivot)
			_add_rod(Vector3(side * sz.x * 0.42, sz.y * 0.98, 0.02), Vector3(side * sz.x * 0.62, sz.y * 1.12, -0.02), max(0.018, sz.x * 0.04), fur_dark, head_pivot)
			_add_rod(Vector3(side * sz.x * 0.40, sz.y * 0.82, 0.02), Vector3(side * sz.x * 0.62, sz.y * 0.88, 0.02), max(0.018, sz.x * 0.04), fur_dark, head_pivot)
	if kind == "goat":
		for side in [-1.0, 1.0]:
			_add_rod(Vector3(side * sz.x * 0.34, sz.y * 0.38, 0.02), Vector3(side * sz.x * 0.43, sz.y * 0.82, 0.10), max(0.02, sz.x * 0.06), cream, head_pivot)

	# Marcas corporais: barriga, carapaça, asas e plumagem.
	if kind == "penguin":
		_ellipsoid(Vector3(sz.x * 1.18, sz.y * 1.50, sz.z * 0.20), Vector3(0, sz.y * 0.73, -sz.z * 0.48), cream)
		for side in [-1.0, 1.0]:
			_ellipsoid(Vector3(sz.x * 0.30, sz.y * 0.85, sz.z * 0.16), Vector3(side * sz.x * 0.72, sz.y * 0.75, 0), fur_dark)
		_ellipsoid(Vector3(sz.x * 0.20, sz.y * 0.12, sz.x * 0.24), Vector3(0, sz.y * 1.13, -sz.z * 0.92), _mat(Color(0.95, 0.56, 0.10), 0.72), head_pivot)
	if kind == "turtle":
		_ellipsoid(Vector3(sz.x * 1.72, sz.y * 0.74, sz.z * 1.30), Vector3(0, sz.y * 1.05, 0.05), _mat(Color(0.20, 0.27, 0.16), 0.9))
		_ellipsoid(Vector3(sz.x * 1.84, sz.y * 0.18, sz.z * 1.40), Vector3(0, sz.y * 0.78, 0.05), _mat(Color(0.44, 0.33, 0.19), 0.94))
		for spot in [Vector3(0, 1.28, 0), Vector3(0.42, 1.15, 0.35), Vector3(-0.42, 1.15, 0.35), Vector3(0.42, 1.15, -0.30), Vector3(-0.42, 1.15, -0.30)]:
			_ellipsoid(Vector3(sz.x * 0.22, sz.y * 0.07, sz.x * 0.22), Vector3(spot.x, sz.y * spot.y, spot.z * sz.z), _mat(Color(0.30, 0.23, 0.14), 0.94))
	if kind in ["chicken", "duck", "parrot"]:
		var wing_col = _mat(Color(0.74, 0.28, 0.18), 0.9) if kind == "parrot" else cream
		for side in [-1.0, 1.0]:
			_ellipsoid(Vector3(sz.x * 0.58, sz.y * 0.45, sz.z * 0.48), Vector3(side * sz.x * 0.63, sz.y * 0.78, 0.02), wing_col)
	if kind == "bear":
		_ellipsoid(Vector3(sz.x * 0.82, sz.y * 0.48, sz.z * 0.28), Vector3(0, sz.y * 0.62, -sz.z * 0.66), cream)
	if kind == "parrot":
		_ellipsoid(Vector3(sz.x * 0.42, sz.y * 0.54, sz.z * 0.16), Vector3(0, sz.y * 0.66, sz.z * 0.72), _mat(Color(0.05, 0.34, 0.82), 0.82))

	# Cauda articulada para raposas, coelhos, aves e esquilos.
	if d.get("tail", false) or kind in ["fox", "wolf", "boar", "deer"]:
		tail_pivot = Node3D.new()
		tail_pivot.position = Vector3(0, sz.y * 0.78, sz.z * 0.69)
		visual_root.add_child(tail_pivot)
		var tail_dim = Vector3(sz.x * 0.55, sz.y * 0.55, sz.z * 0.72)
		if kind == "fox" or kind == "squirrel":
			tail_dim = Vector3(sz.x * 0.88, sz.y * 0.92, sz.z * 1.10)
		if kind == "rabbit":
			tail_dim = Vector3(sz.x * 0.48, sz.y * 0.52, sz.z * 0.36)
		_ellipsoid(tail_dim, Vector3(0, sz.y * 0.16, sz.z * 0.32), cream if kind in ["rabbit", "fox"] else fur, tail_pivot)
		if kind in ["fox", "squirrel"]:
			_ellipsoid(tail_dim * Vector3(0.72, 0.72, 0.36), Vector3(0, sz.y * 0.22, sz.z * 0.66), cream, tail_pivot)

	# Patas: pivôs ancorados sob o tronco. Quatro para quadrúpedes, duas para aves,
	# seis para caranguejos. Os pés sempre terminam na altura zero do modelo.
	if kind == "crab":
		for side in [-1.0, 1.0]:
			for leg_i in range(3):
				var leg_pivot = Node3D.new()
				leg_pivot.position = Vector3(side * sz.x * 0.38, sz.y * 0.50, (float(leg_i) - 1.0) * sz.z * 0.48)
				visual_root.add_child(leg_pivot)
				var leg_len = max(0.085, sz.y * 0.48)
				var leg_rad = max(0.022, sz.x * 0.075)
				_add_limb(leg_pivot, leg_len, leg_rad, fur_dark, Vector3(side * leg_len * 0.36, -leg_len * 0.50, 0), -side * 0.38)
				leg_pivots.append(leg_pivot)
	else:
		var bird = kind in ["chicken", "duck", "parrot", "penguin"]
		var leg_attach = max(0.10, sz.y * (0.32 if bird else 0.42))
		var leg_len = leg_attach
		var leg_rad = max(0.035, min(sz.x * (0.13 if bird else 0.18), sz.y * 0.10))
		var count_legs = 2 if bird else 4
		for i in count_legs:
			var side = -1.0 if i % 2 == 0 else 1.0
			var row = 0.0 if bird else (-1.0 if i < 2 else 1.0)
			var leg_pivot = Node3D.new()
			leg_pivot.position = Vector3(side * sz.x * (0.30 if bird else 0.35), leg_attach, row * sz.z * (0.28 if bird else 0.31))
			visual_root.add_child(leg_pivot)
			var this_len = leg_len
			var this_rad = leg_rad * (1.0 if bird else (1.12 if row > 0 else 0.92))
			var limb_mat = _mat(Color(0.92, 0.45, 0.12), 0.72) if bird else fur_dark
			if kind == "penguin":
				limb_mat = _mat(Color(0.95, 0.47, 0.12), 0.72)
			_add_limb(leg_pivot, this_len, this_rad, limb_mat, Vector3(0, -this_len * 0.50, 0), 0.0 if bird else 0.12)
			leg_pivots.append(leg_pivot)

	# Colisão segue a silhueta, mas deixa espaço para as patas tocarem o terreno.
	var cs = CollisionShape3D.new()
	var capsule = CapsuleShape3D.new()
	capsule.radius = max(0.12, sz.x * 0.54)
	capsule.height = max(capsule.radius * 2.1, sz.y * 1.48)
	cs.shape = capsule
	cs.position.y = capsule.height * 0.50
	add_child(cs)
	add_to_group("animal")
	var names = {"rabbit": "Coelho", "crab": "Caranguejo", "boar": "Javali", "wolf": "Lobo", "fox": "Raposa", "deer": "Cervo", "squirrel": "Esquilo", "chicken": "Galinha", "turtle": "Tartaruga", "goat": "Cabra", "duck": "Pato", "bear": "Urso", "parrot": "Papagaio", "penguin": "Pinguim"}
	var name_tag = Label3D.new()
	name_tag.text = names.get(kind, kind.capitalize())
	name_tag.font_size = 24
	name_tag.outline_size = 5
	name_tag.modulate = Color(1.0, 0.96, 0.84)
	name_tag.position = Vector3(0, sz.y * 2.35 + 0.18, 0)
	name_tag.visibility_range_end = 115.0
	name_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(name_tag)

func _mat(c: Color, rough: float = 0.9) -> StandardMaterial3D:
	var cache_key = str(c) + "_" + str(rough)
	if MATERIAL_CACHE.has(cache_key):
		return MATERIAL_CACHE[cache_key]
	var m = StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	MATERIAL_CACHE[cache_key] = m
	return m

func _ellipsoid(dim: Vector3, pos: Vector3, mat: Material, parent: Node = null) -> MeshInstance3D:
	var mi = MeshInstance3D.new()
	if SPHERE_MESH == null:
		SPHERE_MESH = SphereMesh.new()
		SPHERE_MESH.radius = 0.5
		SPHERE_MESH.height = 1.0
		SPHERE_MESH.radial_segments = 16
		SPHERE_MESH.rings = 8
	mi.mesh = SPHERE_MESH
	mi.scale = dim
	mi.position = pos
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	if parent == null:
		visual_root.add_child(mi)
	else:
		parent.add_child(mi)
	return mi

func _add_limb(parent: Node3D, length: float, radius: float, mat: Material, offset: Vector3, splay: float) -> void:
	# Uma cápsula contínua evita emendas entre coxa, canela e pata.
	var limb = MeshInstance3D.new()
	var capsule = CapsuleMesh.new()
	capsule.radius = min(radius, length * 0.43)
	capsule.height = max(length, capsule.radius * 2.1)
	capsule.radial_segments = 10
	capsule.rings = 5
	limb.mesh = capsule
	limb.position = offset
	limb.material_override = mat
	limb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	limb.visibility_range_end = 115.0
	parent.add_child(limb)
	parent.rotation.z = splay

func _add_rod(a: Vector3, b: Vector3, radius: float, mat: Material, parent: Node3D) -> void:
	var rod = MeshInstance3D.new()
	var cm = CylinderMesh.new()
	cm.top_radius = radius * 0.72
	cm.bottom_radius = radius
	cm.height = a.distance_to(b)
	cm.radial_segments = 8
	rod.mesh = cm
	rod.position = (a + b) * 0.5
	var direction = (b - a).normalized()
	rod.basis = Basis(Quaternion(Vector3.UP, direction))
	rod.material_override = mat
	parent.add_child(rod)

func _physics_process(delta: float) -> void:
	if dead or player == null:
		return
	var tp = player.global_position - global_position
	var flat = Vector3(tp.x, 0, tp.z)
	var dist = flat.length()
	if dist > 110.0:
		return
	var d: Dictionary = DEF[kind]
	if not is_on_floor():
		velocity.y -= 22.0 * delta
	else:
		velocity.y = min(velocity.y, 0.0)
	timer -= delta
	atk_cd -= delta
	var mv = Vector3.ZERO
	var sp = d["speed"]
	if d["hostile"] and (dist < d["react"] or provoked) and not player.dead and player.boat == null:
		mv = flat.normalized()
		sp = d["run"]
		if dist < 1.9 and atk_cd <= 0.0:
			player.damage(d["dmg"])
			atk_cd = 1.3
	elif not d["hostile"] and dist < d["react"]:
		mv = -flat.normalized()
		sp = d["run"]
	else:
		if timer <= 0.0:
			timer = randf_range(1.5, 4.0)
			if randf() < 0.4:
				dir = Vector3.ZERO
			else:
				dir = Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized()
		mv = dir
	if mv != Vector3.ZERO:
		var ahead = global_position + mv * 1.6
		var lim = -0.1 if kind == "crab" or kind == "turtle" else 0.3
		if main.height_at(ahead.x, ahead.z) < lim:
			mv = -mv
			dir = -dir
		rotation.y = lerp_angle(rotation.y, atan2(-mv.x, -mv.z), 7.0 * delta)
	velocity.x = mv.x * sp
	velocity.z = mv.z * sp
	move_and_slide()
	move_speed = Vector2(velocity.x, velocity.z).length()
	if move_speed > 0.22:
		gait_phase += delta * (8.0 + move_speed * 1.4)
		visual_root.position.y = sin(gait_phase * 2.0) * 0.018
		for i in leg_pivots.size():
			var phase_offset = 0.0 if i % 2 == 0 else PI
			if leg_pivots.size() == 4 and i >= 2:
				phase_offset += PI
			leg_pivots[i].rotation.x = sin(gait_phase + phase_offset) * (0.34 if kind != "crab" else 0.18)
	else:
		visual_root.position.y = move_toward(visual_root.position.y, 0.0, delta * 0.04)
		for leg in leg_pivots:
			leg.rotation.x = move_toward(leg.rotation.x, 0.0, delta * 1.8)
	if head_pivot != null:
		head_pivot.rotation.x = sin(gait_phase * 0.5) * 0.025 if move_speed > 0.22 else sin(Time.get_ticks_msec() * 0.0012) * 0.012
	if tail_pivot != null:
		tail_pivot.rotation.x = sin(gait_phase * 0.7) * 0.18
		tail_pivot.rotation.y = sin(Time.get_ticks_msec() * 0.002) * 0.12

func hit(tool_kind: String, power: float, dmg: float, p) -> bool:
	if dead:
		return false
	hp -= dmg
	provoked = true
	GameData.sfx("hit")
	var away = global_position - p.global_position
	away.y = 0
	velocity += away.normalized() * 4.0
	if hp <= 0.0:
		_die(p)
	return true

func _die(p) -> void:
	dead = true
	var d: Dictionary = DEF[kind]
	var n = randi_range(d["meat"][0], d["meat"][1])
	p.give("meat_raw", n)
	if kind == "boar" or kind == "wolf" or kind == "fox" or kind == "bear":
		p.give("fiber", 1)
	p.gain_xp(d["xp"])
	p.count("kills")
	main.animal_died(kind)
	queue_free()
