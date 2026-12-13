extends StaticBody3D
# Peças construídas (fundação, parede, porta, telhado, fogueira, bancada, horta)
# e objetos fixos do mundo (documentos, caixote, itens soltos). Também serve de "fantasma" da construção.

const GROW = 90.0
const WOOD = Color(0.55, 0.38, 0.2)
const DARK = Color(0.35, 0.22, 0.12)
const STONE = Color(0.5, 0.5, 0.52)

var main
var id = ""
var ghost = false
var state = {}
var prompt = ""
var mats = []
var leaf: MeshInstance3D
var leaf_col: CollisionShape3D
var plant: MeshInstance3D
var plant_mat: StandardMaterial3D

func _ready():
	_build()
	if ghost:
		return
	match id:
		"campfire":
			add_to_group("fire")
			prompt = "Cozinhar"
		"workbench":
			add_to_group("bench")
			prompt = "Bancada"
		"door":
			prompt = "Abrir/Fechar porta"
		"drop":
			prompt = "Pegar " + GameData.item_name(state.get("item", "wood"))
		"note":
			prompt = "Ler documento"
		"crate":
			prompt = "Abrir caixote de suprimentos"
		"farm":
			_farm_visual()
	set_process(id == "farm")

func _box(size: Vector3, pos: Vector3, color: Color, collide: bool = true) -> MeshInstance3D:
	var mi = MeshInstance3D.new()
	var bm = BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.position = pos
	var mat = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.9
	if ghost:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color.a = 0.5
	mi.material_override = mat
	mats.append(mat)
	add_child(mi)
	if collide and not ghost:
		var cs = CollisionShape3D.new()
		var bs = BoxShape3D.new()
		bs.size = size
		cs.shape = bs
		cs.position = pos
		add_child(cs)
	return mi

func _wall_boxes(open_w: float, y0: float, y1: float) -> void:
	var side = (4.0 - open_w) / 2.0
	_box(Vector3(side, 3.2, 0.3), Vector3(-(2.0 - side / 2.0), 1.0, 0), WOOD)
	_box(Vector3(side, 3.2, 0.3), Vector3((2.0 - side / 2.0), 1.0, 0), WOOD)
	if y1 < 2.6:
		_box(Vector3(open_w, 2.6 - y1, 0.3), Vector3(0, (y1 + 2.6) / 2.0, 0), WOOD)
	if y0 > -0.6:
		_box(Vector3(open_w, y0 + 0.6, 0.3), Vector3(0, (y0 - 0.6) / 2.0, 0), WOOD)

func _build() -> void:
	match id:
		"foundation":
			_box(Vector3(4, 1.55, 4), Vector3(0, -0.525, 0), Color(0.6, 0.45, 0.28))
		"wall":
			_box(Vector3(4, 3.2, 0.3), Vector3(0, 1.0, 0), WOOD)
		"window":
			_wall_boxes(1.4, 1.0, 2.0)
		"door":
			_wall_boxes(1.2, -0.6, 2.1)
			leaf = _box(Vector3(1.2, 2.1, 0.12), Vector3(0, 1.05, 0), DARK, false)
			if not ghost:
				leaf_col = CollisionShape3D.new()
				var bs = BoxShape3D.new()
				bs.size = Vector3(1.2, 2.1, 0.12)
				leaf_col.shape = bs
				leaf_col.position = Vector3(0, 1.05, 0)
				add_child(leaf_col)
				_apply_door()
		"roof":
			_box(Vector3(4.2, 0.25, 4.2), Vector3(0, 0.125, 0), DARK)
		"campfire":
			_box(Vector3(0.9, 0.3, 0.9), Vector3(0, 0.15, 0), STONE)
			_box(Vector3(0.12, 0.12, 0.7), Vector3(0, 0.35, 0), DARK, false)
			_box(Vector3(0.7, 0.12, 0.12), Vector3(0, 0.4, 0), DARK, false)
			if not ghost:
				var l = OmniLight3D.new()
				l.light_color = Color(1.0, 0.65, 0.3)
				l.light_energy = 2.0
				l.omni_range = 10.0
				l.position = Vector3(0, 1.0, 0)
				add_child(l)
				var ps = CPUParticles3D.new()
				ps.amount = 14
				ps.lifetime = 0.8
				ps.direction = Vector3.UP
				ps.spread = 15.0
				ps.initial_velocity_min = 0.8
				ps.initial_velocity_max = 1.4
				ps.gravity = Vector3.ZERO
				ps.position = Vector3(0, 0.45, 0)
				var sm = SphereMesh.new()
				sm.radius = 0.07
				sm.height = 0.14
				var fm = StandardMaterial3D.new()
				fm.albedo_color = Color(1.0, 0.5, 0.1)
				fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				sm.material = fm
				ps.mesh = sm
				add_child(ps)
		"workbench":
			_box(Vector3(1.9, 0.12, 0.9), Vector3(0, 0.9, 0), WOOD)
			_box(Vector3(0.12, 0.9, 0.12), Vector3(-0.8, 0.45, -0.35), DARK)
			_box(Vector3(0.12, 0.9, 0.12), Vector3(0.8, 0.45, -0.35), DARK)
			_box(Vector3(0.12, 0.9, 0.12), Vector3(-0.8, 0.45, 0.35), DARK)
			_box(Vector3(0.12, 0.9, 0.12), Vector3(0.8, 0.45, 0.35), DARK)
		"farm":
			_box(Vector3(2, 0.2, 2), Vector3(0, 0.0, 0), Color(0.35, 0.22, 0.12))
			plant = MeshInstance3D.new()
			var sm2 = SphereMesh.new()
			sm2.radius = 0.4
			sm2.height = 0.8
			plant.mesh = sm2
			plant_mat = StandardMaterial3D.new()
			plant_mat.albedo_color = Color(0.2, 0.6, 0.2)
			plant.material_override = plant_mat
			plant.position = Vector3(0, 0.4, 0)
			plant.visible = false
			add_child(plant)
		"drop":
			var c = GameData.ITEMS[state.get("item", "wood")]["color"]
			_box(Vector3(0.3, 0.3, 0.3), Vector3(0, 0.15, 0), c)
		"note":
			_box(Vector3(0.5, 0.8, 0.12), Vector3(0, 0.4, 0), Color(0.8, 0.78, 0.65))
		"crate":
			_box(Vector3(0.9, 0.7, 0.9), Vector3(0, 0.35, 0), WOOD)

func set_valid(ok: bool) -> void:
	for m in mats:
		m.albedo_color = Color(0.2, 1.0, 0.3, 0.5) if ok else Color(1.0, 0.2, 0.2, 0.5)

func _apply_door() -> void:
	var o = state.get("open", false)
	if leaf:
		leaf.visible = not o
	if leaf_col:
		leaf_col.disabled = o

func _farm_visual() -> void:
	if plant == null:
		return
	if not state.get("planted", false):
		plant.visible = false
		prompt = "Plantar semente"
		return
	var t = state.get("t", 0.0)
	plant.visible = true
	var k = clamp(t / GROW, 0.0, 1.0)
	plant.scale = Vector3.ONE * (0.2 + 0.8 * k)
	plant.position.y = 0.1 + 0.4 * (0.2 + 0.8 * k)
	plant_mat.albedo_color = Color(0.2, 0.6, 0.2).lerp(Color(0.95, 0.8, 0.15), k)
	if t >= GROW:
		prompt = "Colher plantação"
	elif not state.get("watered", false):
		prompt = "Regar plantação"
	else:
		prompt = "Crescendo..."

func _process(delta):
	if id == "farm" and state.get("planted", false) and state.get("t", 0.0) < GROW:
		state["t"] = state.get("t", 0.0) + delta * (2.0 if state.get("watered", false) else 1.0)
		_farm_visual()

func can_interact() -> bool:
	if id == "crate":
		return not main.player.flags.has("crate")
	return true

func interact(p) -> void:
	match id:
		"door":
			state["open"] = not state.get("open", false)
			_apply_door()
			GameData.sfx("pick")
		"campfire":
			var done = false
			for raw in GameData.COOK.keys():
				if p.count_item(raw) > 0:
					p.remove_item(raw, 1)
					p.add_item(GameData.COOK[raw], 1)
					p.toast("Você cozinhou " + GameData.item_name(raw))
					p.gain_xp(2)
					GameData.sfx("craft")
					done = true
					break
			if not done:
				p.toast("Nada para cozinhar (carne ou peixe cru)")
		"workbench":
			p.toast("Fique perto da bancada para fabricar receitas avançadas")
		"farm":
			if not state.get("planted", false):
				if p.remove_item("seed", 1):
					state = {"planted": true, "t": 0.0, "watered": false}
					p.toast("Semente plantada")
				else:
					p.toast("Você precisa de sementes")
			elif state.get("t", 0.0) >= GROW:
				p.give("crop", randi_range(2, 3))
				p.give("seed", randi_range(1, 2))
				p.count("harvest")
				p.gain_xp(8)
				state = {"planted": false, "t": 0.0, "watered": false}
			elif not state.get("watered", false):
				state["watered"] = true
				p.toast("Você regou a plantação (cresce 2x mais rápido)")
				GameData.sfx("splash")
			else:
				p.toast("Ainda crescendo...")
			_farm_visual()
		"drop":
			var left = p.add_item(state["item"], int(state["n"]))
			if left <= 0:
				main.remove_piece(self)
			else:
				state["n"] = left
		"note":
			var idx = int(state.get("idx", 0))
			if not p.notes_found.has(idx):
				p.notes_found.append(idx)
				p.count("notes")
				p.gain_xp(40)
			p.hud.show_note(GameData.NOTES[idx]["title"], GameData.NOTES[idx]["text"])
		"crate":
			p.flags["crate"] = true
			p.give("fruit", 3)
			p.give("fiber", 3)
			p.give("seed", 2)
			p.give("wood", 2)

func to_dict() -> Dictionary:
	return {"id": id, "pos": [global_position.x, global_position.y, global_position.z], "rot": rotation.y, "state": state}
