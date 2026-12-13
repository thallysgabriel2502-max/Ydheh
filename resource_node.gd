extends StaticBody3D
# Recursos naturais coletáveis: árvores, rochas, minérios, arbustos, etc.

static var cache = {}

const DEFS = {
	"tree": {"need": "axe", "hp": 8.0, "min": 1.0, "drops": [["wood", 2, 4]], "xp": 4, "respawn": 240.0},
	"palm": {"need": "", "hp": 4.0, "drops": [["wood", 1, 2], ["coconut", 1, 2]], "xp": 3, "respawn": 240.0},
	"rock": {"need": "pick", "hp": 8.0, "min": 1.0, "drops": [["stone", 2, 4]], "xp": 4, "respawn": 300.0},
	"pebble": {"need": "", "hand": true, "hp": 1.0, "drops": [["stone", 1, 2]], "xp": 1, "respawn": 180.0, "prompt": "Pegar pedrinha"},
	"coal": {"need": "pick", "hp": 9.0, "min": 2.0, "drops": [["coal", 1, 3]], "xp": 6, "respawn": 400.0},
	"ore": {"need": "pick", "hp": 12.0, "min": 2.0, "drops": [["ore", 1, 3]], "xp": 8, "respawn": 400.0},
	"copper": {"need": "pick", "hp": 11.0, "min": 1.5, "drops": [["copper_ore", 2, 4]], "xp": 7, "respawn": 420.0},
	"gold": {"need": "pick", "hp": 15.0, "min": 2.5, "drops": [["gold_ore", 1, 2]], "xp": 12, "respawn": 520.0},
	"diamond": {"need": "pick", "hp": 18.0, "min": 3.0, "drops": [["diamond", 1, 2]], "xp": 18, "respawn": 700.0},
	"clay": {"need": "", "hand": true, "hp": 3.0, "drops": [["clay", 2, 4]], "xp": 2, "respawn": 300.0, "prompt": "Coletar argila"},
	"bush": {"need": "", "hand": true, "hp": 2.0, "drops": [["fiber", 1, 3], ["fruit", 0, 2], ["seed", 0, 1]], "xp": 2, "respawn": 200.0, "prompt": "Colher do arbusto"},
	"mushroom": {"need": "", "hand": true, "hp": 1.0, "drops": [["mushroom", 1, 2]], "xp": 2, "respawn": 300.0, "prompt": "Colher cogumelo"},
}

var kind = "tree"
var hp = 1.0
var alive = true
var respawn_t = 0.0
var prompt = ""
var meshes = []
var col: CollisionShape3D
var base_scale = Vector3.ONE

func _ready():
	var d = DEFS[kind]
	hp = d["hp"]
	prompt = d.get("prompt", "")
	base_scale = scale
	add_to_group("resource")
	set_process(false)
	if d.get("hand", false):
		collision_layer = 2
	var brown = Color(0.4, 0.26, 0.12)
	var green = Color(0.15, 0.45, 0.15)
	var gray = Color(0.5, 0.5, 0.52)
	match kind:
		"tree":
			_cyl(0.22, 0.32, 3.6, brown, Vector3(0, 1.8, 0))
			_cone(2.0, 2.25, Color(0.12, 0.38, 0.13), Vector3(0, 3.85, 0))
			_cone(1.8, 3.2, green, Vector3(0, 4.6, 0))
			_cone(1.3, 2.4, Color(0.2, 0.52, 0.18), Vector3(0, 6.0, 0))
			_col_cyl(0.4, 4.0, Vector3(0, 2.0, 0))
		"palm":
			_cyl(0.15, 0.22, 4.5, Color(0.55, 0.42, 0.25), Vector3(0, 2.25, 0))
			_sph(1.3, 0.7, Color(0.2, 0.55, 0.2), Vector3(0, 4.6, 0))
			_sph(0.3, 0.3, Color(0.4, 0.28, 0.15), Vector3(0.3, 4.2, 0.2))
			_col_cyl(0.3, 4.5, Vector3(0, 2.25, 0))
		"pebble":
			_sph(0.18, 0.12, Color(0.52, 0.54, 0.56), Vector3(-0.12, 0.10, 0.0))
			_sph(0.14, 0.10, Color(0.68, 0.67, 0.62), Vector3(0.10, 0.08, 0.08))
			_sph(0.11, 0.08, Color(0.40, 0.43, 0.46), Vector3(0.02, 0.07, -0.12))
			_col_box(Vector3(0.48, 0.22, 0.42), Vector3(0, 0.10, 0))
		"rock":
			_sph(0.9, 1.3, gray, Vector3(0, 0.5, 0))
			_col_box(Vector3(1.4, 1.1, 1.4), Vector3(0, 0.5, 0))
		"coal":
			_sph(0.9, 1.2, Color(0.15, 0.15, 0.17), Vector3(0, 0.45, 0))
			_col_box(Vector3(1.4, 1.0, 1.4), Vector3(0, 0.45, 0))
		"ore", "copper", "gold", "diamond":
			_sph(0.9, 1.3, Color(0.34, 0.35, 0.37), Vector3(0, 0.5, 0))
			var vein = Color(0.85, 0.45, 0.25)
			if kind == "copper": vein = Color(0.9, 0.42, 0.18)
			if kind == "gold": vein = Color(1.0, 0.76, 0.12)
			if kind == "diamond": vein = Color(0.2, 0.92, 1.0)
			_sph(0.25, 0.25, vein, Vector3(0.5, 0.8, 0.3))
			_sph(0.22, 0.22, vein, Vector3(-0.4, 0.6, 0.5))
			_sph(0.18, 0.2, vein, Vector3(0.1, 0.95, -0.5))
			_col_box(Vector3(1.4, 1.1, 1.4), Vector3(0, 0.5, 0))
		"clay":
			_cyl(0.7, 0.75, 0.25, Color(0.72, 0.42, 0.28), Vector3(0, 0.1, 0))
			_col_box(Vector3(1.3, 0.4, 1.3), Vector3(0, 0.15, 0))
		"bush":
			_sph(0.7, 0.9, Color(0.18, 0.5, 0.18), Vector3(0, 0.4, 0))
			_sph(0.12, 0.12, Color(0.9, 0.15, 0.15), Vector3(0.4, 0.5, 0.3))
			_sph(0.12, 0.12, Color(0.9, 0.15, 0.15), Vector3(-0.3, 0.6, 0.4))
			_col_box(Vector3(1.0, 0.8, 1.0), Vector3(0, 0.4, 0))
		"mushroom":
			_cyl(0.06, 0.08, 0.3, Color(0.9, 0.88, 0.8), Vector3(0, 0.15, 0))
			_sph(0.2, 0.15, Color(0.75, 0.25, 0.2), Vector3(0, 0.32, 0))
			_col_box(Vector3(0.4, 0.4, 0.4), Vector3(0, 0.2, 0))

func _mat(color: Color) -> StandardMaterial3D:
	var k = "mat" + str(color)
	if not cache.has(k):
		var m = StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = 1.0
		cache[k] = m
	return cache[k]

func _inst(mesh: Mesh, pos: Vector3) -> void:
	var mi = MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.visibility_range_end = 170.0
	add_child(mi)
	meshes.append(mi)

func _cyl(top: float, bot: float, h: float, color: Color, pos: Vector3) -> void:
	var key = "c%s_%s_%s_%s" % [top, bot, h, color]
	if not cache.has(key):
		var m = CylinderMesh.new()
		m.top_radius = top
		m.bottom_radius = bot
		m.height = h
		m.radial_segments = 8
		m.rings = 1
		m.material = _mat(color)
		cache[key] = m
	_inst(cache[key], pos)

func _cone(r: float, h: float, color: Color, pos: Vector3) -> void:
	var key = "k%s_%s_%s" % [r, h, color]
	if not cache.has(key):
		var m = CylinderMesh.new()
		m.top_radius = 0.0
		m.bottom_radius = r
		m.height = h
		m.radial_segments = 8
		m.rings = 1
		m.material = _mat(color)
		cache[key] = m
	_inst(cache[key], pos)

func _sph(r: float, h: float, color: Color, pos: Vector3) -> void:
	var key = "s%s_%s_%s" % [r, h, color]
	if not cache.has(key):
		var m = SphereMesh.new()
		m.radius = r
		m.height = h
		m.radial_segments = 10
		m.rings = 5
		m.material = _mat(color)
		cache[key] = m
	_inst(cache[key], pos)

func _col_cyl(r: float, h: float, pos: Vector3) -> void:
	var key = "cc%s_%s" % [r, h]
	if not cache.has(key):
		var s = CylinderShape3D.new()
		s.radius = r
		s.height = h
		cache[key] = s
	col = CollisionShape3D.new()
	col.shape = cache[key]
	col.position = pos
	add_child(col)

func _col_box(size: Vector3, pos: Vector3) -> void:
	var key = "cb%s" % [size]
	if not cache.has(key):
		var s = BoxShape3D.new()
		s.size = size
		cache[key] = s
	col = CollisionShape3D.new()
	col.shape = cache[key]
	col.position = pos
	add_child(col)

func can_interact() -> bool:
	return alive and DEFS[kind].get("hand", false)

func interact(p) -> void:
	hit("", 99.0, 0.0, p)

func hit(tool_kind: String, power: float, dmg: float, p) -> bool:
	if not alive:
		return false
	var d = DEFS[kind]
	if d["need"] != "" and tool_kind != d["need"]:
		p.toast("Precisa de " + ("um machado" if d["need"] == "axe" else "uma picareta"))
		return false
	if power < d.get("min", 0.0):
		p.toast("Ferramenta fraca demais")
		return false
	hp -= max(power, 1.0)
	GameData.sfx("hit")
	var tw = create_tween()
	tw.tween_property(self, "scale", base_scale * 1.06, 0.05)
	tw.tween_property(self, "scale", base_scale, 0.08)
	if hp <= 0.0:
		_deplete(p)
	return true

func _deplete(p) -> void:
	var d = DEFS[kind]
	for dr in d["drops"]:
		var n = randi_range(dr[1], dr[2])
		if n > 0:
			n = int(ceil(n * (1.0 + 0.25 * p.skills["gather"])))
			p.give(dr[0], n)
	p.gain_xp(d["xp"])
	alive = false
	for m in meshes:
		m.visible = false
	if col:
		col.set_deferred("disabled", true)
	respawn_t = d["respawn"]
	set_process(true)

func _process(delta):
	respawn_t -= delta
	if respawn_t <= 0.0:
		alive = true
		hp = DEFS[kind]["hp"]
		for m in meshes:
			m.visible = true
		if col:
			col.disabled = false
		set_process(false)
