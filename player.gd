extends CharacterBody3D
# Jogador em primeira pessoa: movimento, sobrevivência, inventário, ferramentas, combate, pesca, construção.

const SLOTS = 24
const Piece = preload("res://scripts/piece.gd")

var main
var hud
var cam: Camera3D
var head: Node3D
var ray: RayCast3D
var iray: RayCast3D
var hand: Node3D
var tool_node: Node3D
var torch_light: OmniLight3D
var shape: CapsuleShape3D

# entrada (preenchida pelo HUD)
var move_vec = Vector2.ZERO
var want_jump = false
var running = false
var crouching = false
var yaw = 0.0
var pitch = 0.0
var look_sens = 0.004
var invert_y = false

# status
var health = 100.0
var hunger = 100.0
var thirst = 100.0
var stamina = 100.0
var level = 1
var xp = 0
var skill_points = 0
var skills = {"gather": 0, "combat": 0, "survival": 0, "fishing": 0, "build": 0}
var inv = []
var selected = 0
var counters = {}
var flags = {}
var notes_found = []

var dead = false
var boat = null
var swimming = false
var swing_t = -1.0
var swing_hit_done = true
var swing_heavy = false
var cooldown = 0.0
var drink_cd = 0.0
var bob_t = 0.0
var running_now = false
var fish_state = "idle"
var fish_t = 0.0
var focus_text = ""
var focus_obj = null
var build_id = ""
var build_rot = 0.0
var build_step = 15.0
var build_snap = true
var build_ok = false
var build_err = ""
var ghost = null
var _wh = false
var _wt = false

func _ready():
	build_step = float(GameData.settings.get("build_angle_step", 15.0))
	build_snap = bool(GameData.settings.get("build_snap", true))
	collision_layer = 1
	collision_mask = 1
	floor_max_angle = deg_to_rad(55.0)
	floor_snap_length = 0.6
	var cs = CollisionShape3D.new()
	shape = CapsuleShape3D.new()
	shape.radius = 0.35
	shape.height = 1.8
	cs.shape = shape
	add_child(cs)
	head = Node3D.new()
	head.position = Vector3(0, 0.7, 0)
	add_child(head)
	cam = Camera3D.new()
	cam.near = 0.05
	cam.far = 250.0
	cam.fov = 75.0
	head.add_child(cam)
	cam.current = true
	ray = RayCast3D.new()
	ray.target_position = Vector3(0, 0, -2.5)
	ray.collision_mask = 3
	ray.add_exception(self)
	cam.add_child(ray)
	iray = RayCast3D.new()
	iray.target_position = Vector3(0, 0, -3.5)
	iray.collision_mask = 3
	iray.add_exception(self)
	cam.add_child(iray)
	hand = Node3D.new()
	hand.position = Vector3(0.38, -0.32, -0.6)
	cam.add_child(hand)
	var arm = MeshInstance3D.new()
	var am = BoxMesh.new()
	am.size = Vector3(0.12, 0.12, 0.5)
	arm.mesh = am
	var skin = StandardMaterial3D.new()
	skin.albedo_color = Color(0.85, 0.65, 0.5)
	arm.material_override = skin
	arm.position = Vector3(0, -0.1, 0.25)
	hand.add_child(arm)
	tool_node = Node3D.new()
	hand.add_child(tool_node)
	torch_light = OmniLight3D.new()
	torch_light.omni_range = 12.0
	torch_light.light_energy = 0.0
	torch_light.light_color = Color(1.0, 0.7, 0.4)
	cam.add_child(torch_light)
	inv.resize(SLOTS)
	inv.fill(null)

func apply_settings() -> void:
	var s = GameData.settings
	look_sens = 0.004 * s["sens"]
	invert_y = s["invert_y"]
	cam.far = s["view"]

# ---------------------------------------------------------------- utilidades
func toast(m: String) -> void:
	if hud:
		hud.toast(m)

func count(key: String, n: int = 1) -> void:
	counters[key] = counters.get(key, 0) + n
	_check_quests()

func _check_quests() -> void:
	if counters.get("get_ore", 0) >= 1 and not flags.has("metal"):
		flags["metal"] = true
		toast("Nova receita: metalurgia!")
	if counters.get("notes", 0) >= 2 and not flags.has("boats"):
		flags["boats"] = true
		toast("Você aprendeu a construir barcos!")
	for q in GameData.QUESTS:
		var fk = "q_" + q["id"]
		if not flags.has(fk) and counters.get(q["k"], 0) >= q["n"]:
			flags[fk] = true
			toast("Missão concluída: " + q["title"])
			gain_xp(q["xp"])
			var rewards = q.get("reward", {"fruit": 2, "fiber": 2})
			for reward_id in rewards:
				give(reward_id, rewards[reward_id])
			toast("Recompensa recebida!")

func gain_xp(a: int) -> void:
	xp += a
	while xp >= GameData.xp_needed(level):
		xp -= GameData.xp_needed(level)
		level += 1
		skill_points += 1
		toast("Nível %d! Ganhou 1 ponto de habilidade" % level)

func upgrade_skill(k: String) -> void:
	if skill_points > 0 and skills[k] < 5:
		skills[k] += 1
		skill_points -= 1

func damage(a: float) -> void:
	if dead:
		return
	health -= a
	GameData.sfx("hurt")
	if hud:
		hud.flash_red()
	if health <= 0.0:
		_die()

func _die() -> void:
	dead = true
	cancel_build()
	boat = null
	if hud:
		hud.show_death(true)
	await get_tree().create_timer(3.0).timeout
	health = 60.0
	hunger = max(hunger, 50.0)
	thirst = max(thirst, 50.0)
	global_position = main.spawn_point + Vector3(0, 1.5, 0)
	velocity = Vector3.ZERO
	dead = false
	if hud:
		hud.show_death(false)

# ---------------------------------------------------------------- inventário
func count_item(id: String) -> int:
	var c = 0
	for s in inv:
		if s != null and s["id"] == id:
			c += s["n"]
	return c

func add_item(id: String, n: int, dur: float = -1.0) -> int:
	var def = GameData.ITEMS[id]
	var maxs = def.get("stack", 1)
	if dur < 0.0:
		dur = float(def.get("dur", 0))
	var orig = n
	if maxs > 1:
		for s in inv:
			if s != null and s["id"] == id and s["n"] < maxs:
				var a = min(n, maxs - s["n"])
				s["n"] += a
				n -= a
				if n <= 0:
					break
	while n > 0:
		var idx = inv.find(null)
		if idx == -1:
			break
		var a2 = min(n, maxs)
		inv[idx] = {"id": id, "n": a2, "dur": dur}
		n -= a2
	if n > 0:
		toast("Mochila cheia!")
	if orig - n > 0:
		counters["get_" + id] = counters.get("get_" + id, 0) + (orig - n)
		_check_quests()
	_inv_changed()
	return n

func give(id: String, n: int) -> void:
	var left = add_item(id, n)
	if n - left > 0:
		toast("+%d %s" % [n - left, GameData.item_name(id)])
		GameData.sfx("pick")

func remove_item(id: String, n: int) -> bool:
	if count_item(id) < n:
		return false
	for i in SLOTS:
		var s = inv[i]
		if s != null and s["id"] == id:
			var t = min(n, s["n"])
			s["n"] -= t
			n -= t
			if s["n"] <= 0:
				inv[i] = null
			if n <= 0:
				break
	_inv_changed()
	return true

func _inv_changed() -> void:
	refresh_hand()
	if hud:
		hud.refresh_hotbar()

func select(i: int) -> void:
	selected = clamp(i, 0, 5)
	fish_state = "idle"
	refresh_hand()
	if hud:
		hud.refresh_hotbar()

func swap_slots(a: int, b: int) -> void:
	var sa = inv[a]
	var sb = inv[b]
	if sa != null and sb != null and sa["id"] == sb["id"]:
		var maxs = GameData.ITEMS[sa["id"]].get("stack", 1)
		var mv = min(sa["n"], maxs - sb["n"])
		if mv > 0:
			sb["n"] += mv
			sa["n"] -= mv
			if sa["n"] <= 0:
				inv[a] = null
			_inv_changed()
			return
	inv[a] = sb
	inv[b] = sa
	_inv_changed()

func split_slot(i: int) -> void:
	var s = inv[i]
	if s == null or s["n"] < 2:
		return
	var idx = inv.find(null)
	if idx == -1:
		toast("Mochila cheia!")
		return
	var half = s["n"] / 2
	s["n"] -= half
	inv[idx] = {"id": s["id"], "n": half, "dur": s["dur"]}
	_inv_changed()

func drop_slot(i: int) -> void:
	var s = inv[i]
	if s == null:
		return
	var p = global_position - global_transform.basis.z * 1.5
	var gy = main.height_at(p.x, p.z)
	main.place_piece("drop", Vector3(p.x, max(gy, 0.1), p.z), 0.0, {"item": s["id"], "n": s["n"]})
	inv[i] = null
	_inv_changed()

func sort_inv() -> void:
	var items = []
	for i in range(6, SLOTS):
		if inv[i] != null:
			items.append(inv[i])
		inv[i] = null
	items.sort_custom(func(a, b):
		var ca = GameData.ITEMS[a["id"]]["cat"]
		var cb = GameData.ITEMS[b["id"]]["cat"]
		if ca != cb:
			return ca < cb
		return GameData.item_name(a["id"]) < GameData.item_name(b["id"]))
	for k in items.size():
		inv[6 + k] = items[k]
	_inv_changed()

func selected_item():
	return inv[selected]

# ---------------------------------------------------------------- mão / ferramentas
func _add_box(size: Vector3, color: Color, pos: Vector3) -> void:
	var mi = MeshInstance3D.new()
	var bm = BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	var m = StandardMaterial3D.new()
	m.albedo_color = color
	mi.material_override = m
	mi.position = pos
	tool_node.add_child(mi)

func refresh_hand() -> void:
	for c in tool_node.get_children():
		c.queue_free()
	tool_node.rotation_degrees = Vector3(35, 0, 0)
	torch_light.light_energy = 0.0
	var it = inv[selected]
	if it == null:
		return
	var id = it["id"]
	var def = GameData.ITEMS[id]
	var wood = Color(0.5, 0.32, 0.15)
	var hc = Color(0.75, 0.78, 0.85) if id.contains("metal") else Color(0.5, 0.5, 0.52)
	tool_node.position = Vector3(0, 0, 0.1)
	match def.get("tool", ""):
		"axe":
			_add_box(Vector3(0.05, 0.05, 0.6), wood, Vector3(0, 0, -0.2))
			_add_box(Vector3(0.05, 0.2, 0.2), hc, Vector3(0, 0.08, -0.45))
		"pick":
			_add_box(Vector3(0.05, 0.05, 0.6), wood, Vector3(0, 0, -0.2))
			_add_box(Vector3(0.28, 0.05, 0.07), hc, Vector3(0, 0.04, -0.45))
		"hammer":
			_add_box(Vector3(0.05, 0.05, 0.5), wood, Vector3(0, 0, -0.15))
			_add_box(Vector3(0.14, 0.12, 0.12), hc, Vector3(0, 0.04, -0.4))
		"rod":
			_add_box(Vector3(0.03, 0.03, 1.2), wood, Vector3(0, 0, -0.5))
		"torch":
			_add_box(Vector3(0.05, 0.05, 0.5), wood, Vector3(0, 0, -0.15))
			_add_box(Vector3(0.1, 0.1, 0.1), Color(1, 0.6, 0.15), Vector3(0, 0.02, -0.45))
			torch_light.light_energy = 1.8
		"weapon":
			if id == "club":
				_add_box(Vector3(0.09, 0.09, 0.6), wood, Vector3(0, 0, -0.2))
			elif id == "spear":
				_add_box(Vector3(0.03, 0.03, 1.3), wood, Vector3(0, 0, -0.5))
				_add_box(Vector3(0.05, 0.05, 0.15), hc, Vector3(0, 0, -1.2))
			else:
				_add_box(Vector3(0.06, 0.04, 0.85), hc, Vector3(0, 0, -0.45))
				_add_box(Vector3(0.18, 0.04, 0.05), wood, Vector3(0, 0, -0.02))
		_:
			_add_box(Vector3(0.16, 0.16, 0.16), def["color"], Vector3(0, 0.02, -0.15))
			tool_node.rotation_degrees = Vector3(0, 0, 0)

# ---------------------------------------------------------------- ações
func use_selected(heavy: bool = false) -> void:
	if dead:
		return
	if build_id != "":
		confirm_build()
		return
	var it = inv[selected]
	if it == null:
		_start_swing(heavy)
		return
	var def = GameData.ITEMS[it["id"]]
	if def.has("food") or def.has("water") or def.has("heal"):
		eat(selected)
		return
	if def.has("boat"):
		_place_boat(it["id"])
		return
	if def.get("tool", "") == "rod":
		_fish_action()
		return
	_start_swing(heavy)

func eat(slot: int) -> void:
	var it = inv[slot]
	if it == null:
		return
	var def = GameData.ITEMS[it["id"]]
	if def.has("heal") and not def.has("food") and health >= 100.0:
		toast("Vida cheia")
		return
	hunger = min(100.0, hunger + def.get("food", 0))
	thirst = min(100.0, thirst + def.get("water", 0))
	health = clamp(health + def.get("heal", 0) - def.get("hurt", 0), 1.0, 100.0)
	it["n"] -= 1
	if it["n"] <= 0:
		inv[slot] = null
	GameData.sfx("pick")
	toast("Você usou " + def["name"])
	_inv_changed()

func _start_swing(heavy: bool) -> void:
	if swing_t >= 0.0 or cooldown > 0.0:
		return
	var cost = 18.0 if heavy else 8.0
	if stamina < cost:
		toast("Sem energia")
		return
	stamina -= cost
	swing_t = 0.0
	swing_hit_done = false
	swing_heavy = heavy

func _do_hit() -> void:
	swing_hit_done = true
	var it = inv[selected]
	var tk = ""
	var power = 0.5
	var dmg = 3.0
	var reach = 2.4
	if it != null:
		var def = GameData.ITEMS[it["id"]]
		tk = def.get("tool", "")
		power = def.get("power", 0.5)
		dmg = def.get("dmg", 3.0)
		reach = def.get("reach", 2.4)
	ray.target_position = Vector3(0, 0, -reach)
	ray.force_raycast_update()
	if not ray.is_colliding():
		return
	var c = ray.get_collider()
	var m = 2.0 if swing_heavy else 1.0
	if c and c.has_method("hit"):
		var ok = c.hit(tk, power * m, dmg * m * (1.0 + 0.15 * skills["combat"]), self)
		if ok and it != null and GameData.ITEMS[it["id"]].has("dur"):
			it["dur"] -= 1.0
			if it["dur"] <= 0.0:
				toast(GameData.item_name(it["id"]) + " quebrou!")
				inv[selected] = null
				_inv_changed()

func interact() -> void:
	if dead:
		return
	if boat != null:
		_dismount()
		return
	if focus_obj != null and is_instance_valid(focus_obj):
		focus_obj.interact(self)
		return
	var wt = water_target()
	if wt != null and drink_cd <= 0.0:
		drink_cd = 0.8
		if main.is_sea(wt):
			thirst = max(0.0, thirst - 5.0)
			toast("Água salgada! Beba nos lagos.")
		else:
			thirst = min(100.0, thirst + 25.0)
			toast("Você bebeu água doce")
		GameData.sfx("splash")

func water_target():
	var from = cam.global_position
	var dir = -cam.global_transform.basis.z
	if dir.y >= -0.02 or from.y <= 0.0:
		return null
	var t = -from.y / dir.y
	if t < 0.2 or t > 6.0:
		return null
	var p = from + dir * t
	if main.height_at(p.x, p.z) < -0.15:
		return p
	return null

func _place_boat(id: String) -> void:
	var wt = water_target()
	if wt == null or main.height_at(wt.x, wt.z) > -1.0:
		toast("Mire na água funda para colocar a embarcação")
		return
	var type = GameData.ITEMS[id]["boat"]
	main.spawn_boat(type, wt, yaw, GameData.BOATS[type]["dur"])
	remove_item(id, 1)
	count("boat_placed")
	gain_xp(15)

func _dismount() -> void:
	var b = boat
	for r in [3.0, 4.0, 5.5]:
		for k in 12:
			var a = k * TAU / 12.0
			var p = b.global_position + Vector3(cos(a) * r, 0, sin(a) * r)
			var h = main.height_at(p.x, p.z)
			if h > -0.4:
				global_position = Vector3(p.x, h + 1.2, p.z)
				boat = null
				return
	toast("Aproxime-se da margem para desembarcar")

# ---------------------------------------------------------------- pesca
func _fish_action() -> void:
	var it = inv[selected]
	match fish_state:
		"idle":
			if water_target() == null:
				toast("Mire na água para lançar a linha")
				return
			fish_state = "wait"
			fish_t = randf_range(2.5, 6.0) / (1.0 + 0.2 * skills["fishing"])
			swing_t = 0.0
			swing_hit_done = true
			toast("Linha lançada...")
			GameData.sfx("splash")
		"wait":
			fish_state = "idle"
			toast("Você puxou cedo demais")
		"bite":
			fish_state = "idle"
			var r = randf()
			var fid = "fish"
			if r < 0.04 + 0.01 * skills["fishing"]:
				fid = "pearl"
			elif r < 0.25 + 0.04 * skills["fishing"]:
				fid = "fish_rare"
			give(fid, 1)
			count("fish")
			gain_xp(10)
			it["dur"] -= 1.0
			if it["dur"] <= 0.0:
				inv[selected] = null
				toast("A vara quebrou!")
				_inv_changed()

# ---------------------------------------------------------------- fabricação
func near_group(g: String, dist: float) -> bool:
	for n in get_tree().get_nodes_in_group(g):
		if n.global_position.distance_to(global_position) <= dist:
			return true
	return false

func can_craft(r: Dictionary) -> bool:
	for k in r["cost"]:
		if count_item(k) < r["cost"][k]:
			return false
	var st = r.get("station", "none")
	if st != "none" and not near_group(st, 6.0):
		return false
	if main.base_lv < r.get("base", 1):
		return false
	return true

func craft(r: Dictionary) -> void:
	if not can_craft(r):
		toast("Faltam requisitos")
		return
	for k in r["cost"]:
		remove_item(k, r["cost"][k])
	add_item(r["id"], r.get("n", 1))
	count("craft_" + r["id"])
	gain_xp(6)
	GameData.sfx("craft")
	toast("Fabricou: " + GameData.item_name(r["id"]))

# ---------------------------------------------------------------- construção
func scaled_cost(id: String) -> Dictionary:
	var c = {}
	var base = GameData.BUILDS[id]["cost"]
	for k in base:
		c[k] = max(1, int(ceil(base[k] * (1.0 - 0.1 * skills["build"]))))
	return c

func start_build(id: String) -> void:
	if count_item("hammer") <= 0:
		toast("Você precisa de um martelo de construção")
		return
	cancel_build()
	build_id = id
	build_rot = 0.0
	ghost = Piece.new()
	ghost.id = id
	ghost.ghost = true
	ghost.main = main
	main.add_child(ghost)
	hud.show_build_bar(true)

func cancel_build() -> void:
	if ghost != null and is_instance_valid(ghost):
		ghost.queue_free()
	ghost = null
	build_id = ""
	if hud:
		hud.show_build_bar(false)

func rotate_build(delta_degrees: float = 90.0) -> void:
	build_rot = fposmod(build_rot + delta_degrees, 360.0)
	if hud:
		hud.update_build_controls(build_rot, build_step, build_snap)

func cycle_build_step() -> void:
	if is_equal_approx(build_step, 15.0):
		build_step = 45.0
	elif is_equal_approx(build_step, 45.0):
		build_step = 90.0
	else:
		build_step = 15.0
	GameData.settings["build_angle_step"] = build_step
	GameData.save_settings()
	if hud:
		hud.update_build_controls(build_rot, build_step, build_snap)

func toggle_build_snap() -> void:
	build_snap = not build_snap
	GameData.settings["build_snap"] = build_snap
	GameData.save_settings()
	if hud:
		hud.update_build_controls(build_rot, build_step, build_snap)
		hud.set_build_msg("Encaixe ativado" if build_snap else "Posicionamento livre ativado")

func _update_build() -> void:
	ray.target_position = Vector3(0, 0, -9.0)
	ray.force_raycast_update()
	var hit_pos = cam.global_position - cam.global_transform.basis.z * 6.0
	var hitting = ray.is_colliding()
	if hitting:
		hit_pos = ray.get_collision_point()
	var info = main.compute_place(build_id, hit_pos, build_rot, build_snap)
	ghost.global_position = info["pos"]
	ghost.rotation.y = info["rot"]
	var err = info["err"]
	if not hitting:
		err = "Aponte para o chão"
	if err == "":
		var cost = scaled_cost(build_id)
		var miss = []
		for k in cost:
			if count_item(k) < cost[k]:
				miss.append("%s %d/%d" % [GameData.item_name(k), count_item(k), cost[k]])
		if miss.size() > 0:
			err = "Faltam: " + ", ".join(miss)
	build_err = err
	build_ok = err == ""
	ghost.set_valid(build_ok)
	hud.set_build_msg("Pode construir" if build_ok else err)
	hud.update_build_controls(build_rot, build_step, build_snap)

func confirm_build() -> void:
	if not build_ok:
		toast(build_err)
		return
	var cost = scaled_cost(build_id)
	for k in cost:
		remove_item(k, cost[k])
	main.place_piece(build_id, ghost.global_position, ghost.rotation.y)
	count("build_" + build_id)
	gain_xp(5)
	GameData.sfx("craft")

# ---------------------------------------------------------------- câmera
func look(rel: Vector2) -> void:
	if dead:
		return
	yaw -= rel.x * look_sens
	var dy = rel.y * look_sens
	pitch = clamp(pitch + (dy if invert_y else -dy), -1.45, 1.45)
	rotation.y = yaw
	head.rotation.x = pitch

func _input_vec() -> Vector2:
	var v = move_vec
	if v == Vector2.ZERO:
		if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
			v.y -= 1.0
		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
			v.y += 1.0
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
			v.x -= 1.0
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
			v.x += 1.0
		v = v.normalized()
	return v

# ---------------------------------------------------------------- loop
func _update_stats(delta: float) -> void:
	if dead:
		return
	var sv = 1.0 - 0.15 * skills["survival"]
	var mult = 1.4 if running_now else 1.0
	hunger = max(0.0, hunger - 0.11 * sv * mult * delta)
	thirst = max(0.0, thirst - 0.16 * sv * mult * delta)
	if hunger <= 0.0 or thirst <= 0.0:
		health -= 1.2 * delta
		if health <= 0.0:
			_die()
	elif hunger > 50.0 and thirst > 50.0 and health < 100.0:
		health = min(100.0, health + 0.6 * delta)
	if not running_now:
		stamina = min(100.0, stamina + 18.0 * delta)
	if hunger < 25.0 and not _wh:
		_wh = true
		toast("Você está com fome!")
	elif hunger >= 25.0:
		_wh = false
	if thirst < 25.0 and not _wt:
		_wt = true
		toast("Você está com sede!")
	elif thirst >= 25.0:
		_wt = false

func _physics_process(delta):
	_update_stats(delta)
	if dead:
		return
	cooldown = max(0.0, cooldown - delta)
	drink_cd -= delta
	if build_id != "" and ghost != null:
		_update_build()
	_update_focus()
	if boat != null:
		if want_jump or Input.is_key_pressed(KEY_SPACE):
			want_jump = false
			var b = boat
			boat = null
			global_position = b.global_position + Vector3(1.8, 1.0, 0)
			return
		boat.drive(_input_vec(), yaw, delta)
		global_position = boat.global_position + Vector3(0, 1.0, 0)
		velocity = Vector3.ZERO
		return
	var mv = _input_vec()
	var h_ground = main.height_at(global_position.x, global_position.z)
	swimming = h_ground < -1.0
	var want_run = running or Input.is_key_pressed(KEY_SHIFT)
	var want_crouch = crouching or Input.is_key_pressed(KEY_CTRL)
	var spd = 4.5
	running_now = false
	if want_crouch:
		spd = 2.2
	elif want_run and stamina > 3.0 and mv.length() > 0.1 and not swimming:
		spd = 7.5
		running_now = true
		stamina = max(0.0, stamina - 14.0 * delta)
	if swimming:
		spd = 3.2
	elif h_ground < 0.0:
		spd *= 0.75
	var dir = transform.basis * Vector3(mv.x, 0, mv.y)
	velocity.x = lerp(velocity.x, dir.x * spd, min(1.0, 10.0 * delta))
	velocity.z = lerp(velocity.z, dir.z * spd, min(1.0, 10.0 * delta))
	var jump = want_jump or Input.is_key_pressed(KEY_SPACE)
	if swimming:
		velocity.y = (-0.2 - global_position.y) * 4.0
		if jump:
			velocity.y = 3.0
	else:
		if not is_on_floor():
			velocity.y -= 22.0 * delta
		elif jump and stamina > 10.0 and not want_crouch:
			velocity.y = 7.2
			stamina -= 8.0
			want_jump = false
	shape.height = lerp(shape.height, 1.0 if want_crouch else 1.8, min(1.0, 12.0 * delta))
	head.position.y = lerp(head.position.y, 0.2 if want_crouch else 0.7, min(1.0, 12.0 * delta))
	move_and_slide()
	if global_position.y < -30.0:
		global_position = main.spawn_point + Vector3(0, 1.5, 0)
		velocity = Vector3.ZERO
	if mv.length() > 0.1 and is_on_floor():
		bob_t += delta * spd * 1.4

func _update_focus() -> void:
	focus_obj = null
	focus_text = ""
	if boat != null:
		focus_text = "Descer da embarcação"
		return
	if fish_state == "wait":
		focus_text = "Pescando... (ATACAR recolhe)"
		return
	if fish_state == "bite":
		focus_text = "PUXE AGORA! (ATACAR)"
		return
	if build_id != "":
		return
	if iray.is_colliding():
		var c = iray.get_collider()
		if c and c.has_method("interact") and c.has_method("can_interact") and c.can_interact():
			focus_obj = c
			focus_text = c.prompt
			return
	var wt = water_target()
	if wt != null:
		focus_text = "Água salgada" if main.is_sea(wt) else "Beber água"

func _process(delta):
	if dead:
		return
	if swing_t >= 0.0:
		swing_t += delta * (2.0 if swing_heavy else 3.0)
		hand.rotation.x = -sin(clamp(swing_t, 0.0, 1.0) * PI) * 1.0
		if swing_t >= 0.5 and not swing_hit_done:
			_do_hit()
		if swing_t >= 1.0:
			swing_t = -1.0
			cooldown = 0.1
			hand.rotation.x = 0.0
	else:
		hand.position.y = -0.32 + sin(bob_t * 2.0) * 0.012
		hand.position.x = 0.38 + cos(bob_t) * 0.008
	if fish_state == "wait":
		fish_t -= delta
		if fish_t <= 0.0:
			fish_state = "bite"
			fish_t = 1.3
			toast("Mordeu! Puxe agora!")
			GameData.sfx("splash")
	elif fish_state == "bite":
		fish_t -= delta
		hand.rotation.x = sin(Time.get_ticks_msec() * 0.03) * 0.12
		if fish_t <= 0.0:
			fish_state = "idle"
			hand.rotation.x = 0.0
			toast("O peixe escapou")
	var it = inv[selected]
	if it != null and it["id"] == "torch":
		it["dur"] -= delta * 0.5
		if it["dur"] <= 0.0:
			inv[selected] = null
			toast("A tocha apagou")
			_inv_changed()

# ---------------------------------------------------------------- save
func to_dict() -> Dictionary:
	return {
		"pos": [global_position.x, global_position.y, global_position.z],
		"yaw": yaw, "pitch": pitch,
		"stats": [health, hunger, thirst, stamina],
		"level": level, "xp": xp, "sp": skill_points,
		"skills": skills, "inv": inv, "selected": selected,
		"counters": counters, "flags": flags, "notes": notes_found,
	}

func from_dict(d: Dictionary) -> void:
	var p = d["pos"]
	global_position = Vector3(p[0], p[1] + 0.3, p[2])
	yaw = float(d.get("yaw", 0.0))
	pitch = float(d.get("pitch", 0.0))
	rotation.y = yaw
	head.rotation.x = pitch
	var st = d["stats"]
	health = float(st[0])
	hunger = float(st[1])
	thirst = float(st[2])
	stamina = float(st[3])
	level = int(d["level"])
	xp = int(d["xp"])
	skill_points = int(d["sp"])
	for k in skills.keys():
		skills[k] = int(d["skills"].get(k, 0))
	inv.fill(null)
	var arr = d["inv"]
	for i in min(arr.size(), SLOTS):
		var s = arr[i]
		if s != null and GameData.ITEMS.has(s["id"]):
			inv[i] = {"id": s["id"], "n": int(s["n"]), "dur": float(s["dur"])}
	selected = int(d.get("selected", 0))
	counters = {}
	for k in d["counters"].keys():
		counters[k] = int(d["counters"][k])
	flags = d["flags"]
	notes_found = []
	for n in d["notes"]:
		notes_found.append(int(n))
	refresh_hand()
