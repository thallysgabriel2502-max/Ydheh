extends CanvasLayer
# Interface mobile: joystick, botões de ação, câmera por toque, barras, hotbar, menus.

const ABTNS = [
	{"n": "attack", "off": Vector2(150, 160), "r": 58, "t": "ATACAR"},
	{"n": "jump", "off": Vector2(110, 300), "r": 40, "t": "PULO"},
	{"n": "interact", "off": Vector2(280, 130), "r": 44, "t": "AGIR"},
	{"n": "run", "off": Vector2(290, 250), "r": 38, "t": "CORRER"},
	{"n": "crouch", "off": Vector2(410, 115), "r": 34, "t": "ABAIX."},
]

var player
var main
var root: Control
var touch_ctrl: Control
var bars = {}
var xp_label: Label
var quest_label: Label
var hotbar: HBoxContainer
var hot_btns = []
var toast_label: Label
var prompt_label: Label
var info_label: Label
var top_bar: HBoxContainer
var build_bar: VBoxContainer
var build_msg: Label
var build_transform_label: Label
var build_snap_button: Button
var build_step_button: Button
var build_rotate_left: Button
var build_rotate_right: Button
var panel: PanelContainer
var panel_title: Label
var panel_body: VBoxContainer
var flash: ColorRect
var death_label: Label
var block_ctrls = []
var panel_open = false
var current = ""
var sel_slot = -1
var stick_idx = -1
var stick_origin = Vector2.ZERO
var stick_cur = Vector2.ZERO
var look_idx = -1
var btn_touch = {}
var attack_t = 0
var toast_t = 0.0
var flash_a = 0.0
var confirm_reset = false
var note_title = ""
var note_text = ""
var s = 1.0
var op = 0.6

func _label(text: String, size: int = 18) -> Label:
	var l = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 5)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _btn(text: String, cb: Callable, w: float = 0.0) -> Button:
	var b = Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", 18)
	if w > 0.0:
		b.custom_minimum_size = Vector2(w, 44)
	b.pressed.connect(cb)
	return b

func setup(p, m) -> void:
	player = p
	main = m
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	touch_ctrl = Control.new()
	touch_ctrl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	touch_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	touch_ctrl.draw.connect(_draw_touch)
	root.add_child(touch_ctrl)
	_build_bars()
	_build_hotbar()
	_build_topbar()
	_build_labels()
	_build_build_bar()
	_build_panel()
	flash = ColorRect.new()
	flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	flash.color = Color(1, 0, 0, 0)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(flash)
	death_label = _label("Você desmaiou... voltando para a praia", 32)
	death_label.visible = false
	root.add_child(death_label)
	apply_settings()

func apply_settings() -> void:
	s = GameData.settings["ui_scale"]
	op = GameData.settings["ui_opacity"]

# ------------------------------------------------------------------ construção da UI
func _build_bars() -> void:
	var vb = VBoxContainer.new()
	vb.position = Vector2(12, 10)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(vb)
	for e in [["Vida", "health", Color(0.85, 0.15, 0.15)], ["Fome", "hunger", Color(0.9, 0.55, 0.1)], ["Sede", "thirst", Color(0.2, 0.55, 0.95)], ["Energia", "stamina", Color(0.95, 0.85, 0.2)]]:
		var hb = HBoxContainer.new()
		hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var l = _label(e[0], 16)
		l.custom_minimum_size = Vector2(70, 0)
		var pb = ProgressBar.new()
		pb.custom_minimum_size = Vector2(190, 16)
		pb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pb.show_percentage = false
		pb.max_value = 100
		pb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var fill = StyleBoxFlat.new()
		fill.bg_color = e[2]
		pb.add_theme_stylebox_override("fill", fill)
		var bg = StyleBoxFlat.new()
		bg.bg_color = Color(0, 0, 0, 0.5)
		pb.add_theme_stylebox_override("background", bg)
		hb.add_child(l)
		hb.add_child(pb)
		vb.add_child(hb)
		bars[e[1]] = pb
	xp_label = _label("", 15)
	vb.add_child(xp_label)
	quest_label = _label("", 15)
	vb.add_child(quest_label)

func _build_hotbar() -> void:
	hotbar = HBoxContainer.new()
	root.add_child(hotbar)
	for i in 6:
		var b = Button.new()
		b.custom_minimum_size = Vector2(84, 64)
		b.clip_text = true
		b.add_theme_font_size_override("font_size", 13)
		b.pressed.connect(func(): player.select(i))
		hotbar.add_child(b)
		hot_btns.append(b)
	block_ctrls.append(hotbar)

func _build_topbar() -> void:
	top_bar = HBoxContainer.new()
	root.add_child(top_bar)
	var defs = [["Mochila", "inventory"], ["Fabricar", "craft"], ["Construir", "build"], ["Status", "skills"], ["Mapa", "map"], ["Opções", "settings"]]
	for d in defs:
		var key = d[1]
		top_bar.add_child(_btn(d[0], func(): open_panel(key), 92))
	block_ctrls.append(top_bar)

func _build_labels() -> void:
	toast_label = _label("", 22)
	toast_label.visible = false
	root.add_child(toast_label)
	prompt_label = _label("", 20)
	root.add_child(prompt_label)
	info_label = _label("", 15)
	root.add_child(info_label)

func _build_build_bar() -> void:
	build_bar = VBoxContainer.new()
	build_bar.visible = false
	build_bar.add_theme_constant_override("separation", 4)
	root.add_child(build_bar)
	build_msg = _label("", 18)
	build_bar.add_child(build_msg)
	build_transform_label = _label("Rotação: 0° | Passo: 15°", 16)
	build_bar.add_child(build_transform_label)
	var rotate_row = HBoxContainer.new()
	rotate_row.add_theme_constant_override("separation", 4)
	build_bar.add_child(rotate_row)
	build_rotate_left = _btn("−15°", func(): player.rotate_build(-player.build_step), 70)
	build_rotate_right = _btn("+15°", func(): player.rotate_build(player.build_step), 70)
	rotate_row.add_child(build_rotate_left)
	rotate_row.add_child(build_rotate_right)
	rotate_row.add_child(_btn("Girar 90°", func(): player.rotate_build(90.0), 96))
	build_step_button = _btn("Passo: 15°", func(): player.cycle_build_step(), 104)
	rotate_row.add_child(build_step_button)
	var action_row = HBoxContainer.new()
	action_row.add_theme_constant_override("separation", 4)
	build_bar.add_child(action_row)
	build_snap_button = _btn("Encaixe: ON", func(): player.toggle_build_snap(), 112)
	action_row.add_child(build_snap_button)
	action_row.add_child(_btn("Confirmar", func(): player.confirm_build(), 104))
	action_row.add_child(_btn("Cancelar", func(): player.cancel_build(), 104))
	block_ctrls.append(build_bar)

func update_build_controls(angle: float, step: float, snap: bool) -> void:
	if build_transform_label:
		build_transform_label.text = "Rotação: %d° | Passo: %d°" % [int(round(angle)) % 360, int(step)]
	if build_step_button:
		build_step_button.text = "Passo: %d°" % int(step)
	if build_rotate_left:
		build_rotate_left.text = "−%d°" % int(step)
	if build_rotate_right:
		build_rotate_right.text = "+%d°" % int(step)
	if build_snap_button:
		build_snap_button.text = "Encaixe: ON" if snap else "Encaixe: LIVRE"

func _build_panel() -> void:
	panel = PanelContainer.new()
	panel.visible = false
	panel.custom_minimum_size = Vector2(920, 540)
	root.add_child(panel)
	var vb = VBoxContainer.new()
	panel.add_child(vb)
	var hb = HBoxContainer.new()
	vb.add_child(hb)
	panel_title = _label("", 24)
	panel_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(panel_title)
	hb.add_child(_btn("Fechar", close_panel, 110))
	var sc = ScrollContainer.new()
	sc.custom_minimum_size = Vector2(0, 460)
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(sc)
	panel_body = VBoxContainer.new()
	panel_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(panel_body)

# ------------------------------------------------------------------ feedback
func toast(m: String) -> void:
	toast_label.text = m
	toast_label.visible = true
	toast_t = 3.0

func flash_red() -> void:
	flash_a = 0.45

func show_death(v: bool) -> void:
	death_label.visible = v
	if v:
		flash.color = Color(0, 0, 0, 0.8)
	else:
		flash.color = Color(1, 0, 0, 0)

func show_build_bar(v: bool) -> void:
	build_bar.visible = v
	if v:
		update_build_controls(player.build_rot, player.build_step, player.build_snap)

func set_build_msg(t: String) -> void:
	build_msg.text = t

func show_note(title: String, text: String) -> void:
	note_title = title
	note_text = text
	open_panel("note")

func refresh_hotbar() -> void:
	if hot_btns.is_empty() or player == null:
		return
	for i in 6:
		var it = player.inv[i]
		var b = hot_btns[i]
		if it == null:
			b.text = str(i + 1)
		else:
			var d = GameData.ITEMS[it["id"]]
			var second = ("x%d" % it["n"]) if d.get("stack", 1) > 1 else ("%d%%" % int(100.0 * it["dur"] / max(1.0, float(d.get("dur", 1)))) if d.has("dur") else "")
			b.text = d["name"] + "\n" + second
		b.modulate = Color(1.0, 1.0, 0.4) if i == player.selected else Color.WHITE

# ------------------------------------------------------------------ painéis
func open_panel(name: String) -> void:
	current = name
	panel_open = true
	sel_slot = -1
	confirm_reset = false
	get_tree().paused = true
	_release_all()
	panel.visible = true
	_fill_panel()

func close_panel() -> void:
	panel.visible = false
	panel_open = false
	current = ""
	get_tree().paused = false

func _fill_panel() -> void:
	for c in panel_body.get_children():
		panel_body.remove_child(c)
		c.queue_free()
	match current:
		"inventory": _p_inventory()
		"craft": _p_craft()
		"build": _p_build()
		"skills": _p_skills()
		"map": _p_map()
		"settings": _p_settings()
		"note": _p_note()

func _item_info(it) -> String:
	if it == null:
		return "Slot vazio.\nToque em um item para selecionar e depois em outro slot para mover."
	var d = GameData.ITEMS[it["id"]]
	var t = "%s\nCategoria: %s\nQuantidade: %d" % [d["name"], d["cat"], it["n"]]
	if d.has("dur"):
		t += "\nDurabilidade: %d/%d" % [int(it["dur"]), int(d["dur"])]
	if d.has("food"):
		t += "\nFome +%d" % d["food"]
	if d.has("water"):
		t += "\nSede +%d" % d["water"]
	if d.has("heal"):
		t += "\nVida +%d" % d["heal"]
	if d.has("dmg"):
		t += "\nDano: %d" % int(d["dmg"])
	return t

func _p_inventory() -> void:
	panel_title.text = "Mochila (primeira linha = barra rápida)"
	var hb = HBoxContainer.new()
	panel_body.add_child(hb)
	var grid = GridContainer.new()
	grid.columns = 6
	hb.add_child(grid)
	for i in player.SLOTS:
		var b = Button.new()
		b.custom_minimum_size = Vector2(94, 66)
		b.clip_text = true
		b.add_theme_font_size_override("font_size", 13)
		var it = player.inv[i]
		if it != null:
			b.text = GameData.item_name(it["id"]) + "\nx%d" % it["n"]
		if i == sel_slot:
			b.modulate = Color(1, 1, 0.4)
		elif i == player.selected:
			b.modulate = Color(0.6, 1, 0.6)
		b.pressed.connect(_on_slot.bind(i))
		grid.add_child(b)
	var vb = VBoxContainer.new()
	vb.custom_minimum_size = Vector2(250, 0)
	hb.add_child(vb)
	var info = _label(_item_info(player.inv[sel_slot] if sel_slot >= 0 else null), 15)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.custom_minimum_size = Vector2(250, 150)
	vb.add_child(info)
	vb.add_child(_btn("Usar / Equipar", _inv_use, 230))
	vb.add_child(_btn("Dividir pilha", _inv_split, 230))
	vb.add_child(_btn("Soltar", _inv_drop, 230))
	vb.add_child(_btn("Organizar", _inv_sort, 230))

func _on_slot(i: int) -> void:
	if sel_slot == -1:
		if player.inv[i] != null:
			sel_slot = i
		elif i < 6:
			player.select(i)
	elif sel_slot == i:
		sel_slot = -1
	else:
		player.swap_slots(sel_slot, i)
		sel_slot = -1
	_fill_panel()

func _inv_use() -> void:
	if sel_slot < 0 or player.inv[sel_slot] == null:
		return
	var d = GameData.ITEMS[player.inv[sel_slot]["id"]]
	if d.has("food") or d.has("water") or d.has("heal"):
		player.eat(sel_slot)
		if player.inv[sel_slot] == null:
			sel_slot = -1
	elif player.inv[sel_slot]["id"].begins_with("portal_"):
		var portal_id = player.inv[sel_slot]["id"]
		main.travel_to_world(portal_id)
		player.remove_item(portal_id, 1)
		sel_slot = -1
	elif sel_slot < 6:
		player.select(sel_slot)
	else:
		player.swap_slots(sel_slot, player.selected)
		sel_slot = -1
	_fill_panel()

func _inv_split() -> void:
	if sel_slot >= 0:
		player.split_slot(sel_slot)
	_fill_panel()

func _inv_drop() -> void:
	if sel_slot >= 0:
		player.drop_slot(sel_slot)
		sel_slot = -1
	_fill_panel()

func _inv_sort() -> void:
	player.sort_inv()
	sel_slot = -1
	_fill_panel()

func _cost_text(cost: Dictionary) -> String:
	var parts = []
	for k in cost:
		parts.append("%s %d/%d" % [GameData.item_name(k), player.count_item(k), cost[k]])
	return ", ".join(parts)

func _p_craft() -> void:
	panel_title.text = "Fabricação"
	panel_body.add_child(_label("Fique perto da fogueira, bancada ou fábrica para fabricar. Espadas e portais especiais exigem a fábrica.", 15))
	for r in GameData.RECIPES:
		if r.has("unlock") and not player.flags.has(r["unlock"]):
			continue
		var st = r.get("station", "none")
		var extra = ""
		if st == "bench":
			extra += " [Bancada]"
		elif st == "factory":
			extra += " [Fábrica/Forja]"
		elif st == "fire":
			extra += " [Fogueira]"
		if r.has("base"):
			extra += " [Base nv %d]" % r["base"]
		var b = Button.new()
		b.custom_minimum_size = Vector2(860, 56)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 16)
		b.text = "%s x%d%s\n%s" % [GameData.item_name(r["id"]), r.get("n", 1), extra, _cost_text(r["cost"])]
		b.disabled = not player.can_craft(r)
		b.pressed.connect(func():
			player.craft(r)
			_fill_panel())
		panel_body.add_child(b)

func _p_build() -> void:
	panel_title.text = "Construção (precisa de martelo)"
	panel_body.add_child(_label("Parede, porta, janela, fundação, telhado e outras peças. Na prévia, gire pelos botões ou pela tecla Q; escolha passos de 15°, 45° ou 90° e alterne entre encaixe e posicionamento livre.", 15))
	panel_body.add_child(_label("Base: Nível %d — %s. Construa mais para evoluir a base." % [main.base_lv, GameData.BASE_NAMES[main.base_lv - 1]], 16))
	for id in GameData.BUILD_LIST:
		var cost = player.scaled_cost(id)
		var b = Button.new()
		b.custom_minimum_size = Vector2(860, 56)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 16)
		b.text = "%s\n%s" % [GameData.BUILDS[id]["name"], _cost_text(cost)]
		b.pressed.connect(func():
			close_panel()
			player.start_build(id))
		panel_body.add_child(b)

func _p_skills() -> void:
	panel_title.text = "STATUS — Diário de habilidades"
	var head = _label("NÍVEL %d     EXPERIÊNCIA %d/%d     PONTOS %d" % [player.level, player.xp, GameData.xp_needed(player.level), player.skill_points], 23)
	head.add_theme_color_override("font_color", Color(1.0, 0.84, 0.35))
	panel_body.add_child(head)
	var stat_grid = GridContainer.new()
	stat_grid.columns = 2
	panel_body.add_child(stat_grid)
	var stats = [["FORÇA", "Dano de combate", player.skills["combat"], Color(0.95, 0.35, 0.25), "NÍVEL %d/5"], ["VELOCIDADE", "Energia disponível para correr", int(player.stamina), Color(0.35, 0.75, 1.0), "%d%% ENERGIA"], ["FOME", "Reserva de alimento atual", int(player.hunger), Color(1.0, 0.65, 0.2), "%d%% FOME"], ["SOBREVIVÊNCIA", "Menor gasto de fome e sede", player.skills["survival"], Color(0.3, 0.82, 0.45), "NÍVEL %d/5"], ["PESCA", "Peixes raros e mordida rápida", player.skills["fishing"], Color(0.3, 0.8, 0.9), "NÍVEL %d/5"], ["COLETA", "Mais materiais por recurso", player.skills["gather"], Color(0.65, 0.8, 0.3), "NÍVEL %d/5"], ["CONSTRUÇÃO", "Economia de materiais", player.skills["build"], Color(0.75, 0.55, 1.0), "NÍVEL %d/5"]]
	for st in stats:
		var card = PanelContainer.new()
		var style = StyleBoxFlat.new()
		style.bg_color = st[3].darkened(0.68)
		style.border_color = st[3]
		style.set_border_width_all(2)
		style.set_corner_radius_all(10)
		style.content_margin_left = 12
		style.content_margin_right = 12
		style.content_margin_top = 8
		style.content_margin_bottom = 8
		card.add_theme_stylebox_override("panel", style)
		var box = VBoxContainer.new()
		var title = _label(st[0], 22)
		title.add_theme_color_override("font_color", st[3].lightened(0.25))
		box.add_child(title)
		box.add_child(_label(st[4] % st[2], 18))
		box.add_child(_label(st[1], 14))
		card.add_child(box)
		stat_grid.add_child(card)
	panel_body.add_child(_label("\nAPERFEIÇOAR HABILIDADES", 20))
	for k in GameData.SKILLS:
		var hb = HBoxContainer.new()
		var l = _label("%s (nv %d/5) — %s" % [GameData.SKILLS[k]["name"], player.skills[k], GameData.SKILLS[k]["desc"]], 16)
		l.custom_minimum_size = Vector2(700, 0)
		hb.add_child(l)
		var b = _btn("+", func():
			player.upgrade_skill(k)
			_fill_panel(), 70)
		b.disabled = player.skill_points <= 0 or player.skills[k] >= 5
		hb.add_child(b)
		panel_body.add_child(hb)
	panel_body.add_child(_label("\nMissões:", 18))
	for q in GameData.QUESTS:
		var c = min(player.counters.get(q["k"], 0), q["n"])
		var mark = "[x]" if player.flags.has("q_" + q["id"]) else "[ ]"
		var reward_text = "Recompensa: "
		var reward_data = q.get("reward", {"fruit": 2, "fiber": 2})
		var reward_parts = []
		for reward_id in reward_data:
			reward_parts.append("%s x%d" % [GameData.item_name(reward_id), reward_data[reward_id]])
		reward_text += ", ".join(reward_parts)
		panel_body.add_child(_label("%s %s (%d/%d)\n%s" % [mark, q["title"], c, q["n"], reward_text], 15))
	panel_body.add_child(_label("\nDocumentos encontrados:", 18))
	if player.notes_found.is_empty():
		panel_body.add_child(_label("Nenhum ainda. Explore as ruínas da ilha.", 15))
	for n in player.notes_found:
		var t = _label(GameData.NOTES[n]["title"] + ":\n" + GameData.NOTES[n]["text"], 15)
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.custom_minimum_size = Vector2(860, 0)
		panel_body.add_child(t)

func _p_note() -> void:
	panel_title.text = note_title
	var t = _label(note_text, 20)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.custom_minimum_size = Vector2(860, 0)
	panel_body.add_child(t)

func _p_map() -> void:
	panel_title.text = "Mapa do arquipélago"
	var hb = HBoxContainer.new()
	panel_body.add_child(hb)
	var mc = Control.new()
	mc.custom_minimum_size = Vector2(440, 440)
	mc.draw.connect(func(): _draw_map(mc))
	hb.add_child(mc)
	var found = 0
	for p in main.pois:
		if p["found"]:
			found += 1
	var t = _label("Você: triângulo vermelho\nBase: quadrado verde\nLocais: losango amarelo\n\nLocais descobertos: %d/%d\nÁreas escuras = inexploradas.\n\nQuatro novas ilhas: floresta, deserto, selva e cristal/neve. Use os portais fabricados para viajar entre os mundos." % [found, main.pois.size()], 16)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.custom_minimum_size = Vector2(380, 0)
	hb.add_child(t)

func _w2m(mc: Control, x: float, z: float) -> Vector2:
	return Vector2((x + main.MAP_HALF) / (2.0 * main.MAP_HALF) * mc.size.x, (z + main.MAP_HALF) / (2.0 * main.MAP_HALF) * mc.size.y)

func _draw_map(mc: Control) -> void:
	mc.draw_texture_rect(main.map_tex, Rect2(Vector2.ZERO, mc.size), false)
	for p in main.pois:
		if p["found"]:
			var c = _w2m(mc, p["pos"].x, p["pos"].z)
			mc.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -7), c + Vector2(6, 0), c + Vector2(0, 7), c + Vector2(-6, 0)]), Color(1, 0.9, 0.2))
	if main.base_pos != null:
		var b = _w2m(mc, main.base_pos.x, main.base_pos.z)
		mc.draw_rect(Rect2(b - Vector2(5, 5), Vector2(10, 10)), Color(0.2, 1, 0.3))
	var pc = _w2m(mc, player.global_position.x, player.global_position.z)
	var f = Vector2(-sin(player.yaw), -cos(player.yaw))
	var r = Vector2(-f.y, f.x)
	mc.draw_colored_polygon(PackedVector2Array([pc + f * 9.0, pc - f * 6.0 + r * 6.0, pc - f * 6.0 - r * 6.0]), Color(1, 0.15, 0.15))
	mc.draw_rect(Rect2(Vector2.ZERO, mc.size), Color(1, 1, 1, 0.5), false, 2.0)

func _slider(label: String, key: String, mn: float, mx: float, step: float) -> void:
	var hb = HBoxContainer.new()
	var l = _label(label, 17)
	l.custom_minimum_size = Vector2(280, 0)
	hb.add_child(l)
	var sl = HSlider.new()
	sl.min_value = mn
	sl.max_value = mx
	sl.step = step
	sl.value = GameData.settings[key]
	sl.custom_minimum_size = Vector2(400, 30)
	sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sl.value_changed.connect(func(v):
		GameData.settings[key] = v
		GameData.save_settings()
		main.apply_settings())
	hb.add_child(sl)
	panel_body.add_child(hb)

func _p_settings() -> void:
	panel_title.text = "Configurações"
	_slider("Sensibilidade da câmera", "sens", 0.2, 3.0, 0.05)
	_slider("Sensibilidade do joystick", "stick", 0.5, 1.5, 0.05)
	_slider("Volume geral", "volume", 0.0, 1.0, 0.05)
	_slider("Efeitos sonoros", "sfx", 0.0, 1.0, 0.05)
	_slider("Distância de renderização", "view", 80.0, 400.0, 10.0)
	_slider("Tamanho dos controles", "ui_scale", 0.7, 1.5, 0.05)
	_slider("Opacidade dos botões", "ui_opacity", 0.2, 1.0, 0.05)
	var hb = HBoxContainer.new()
	hb.add_child(_label("Estilo gráfico", 17))
	var ob = OptionButton.new()
	ob.add_item("Ultra realista")
	ob.add_item("Semi realista alto")
	ob.add_item("Semi realista baixo")
	ob.selected = clampi(int(GameData.settings["quality"]), 0, 2)
	ob.item_selected.connect(func(i):
		GameData.settings["quality"] = i
		GameData.save_settings()
		main.apply_settings())
	hb.add_child(ob)
	panel_body.add_child(hb)
	var quality_hint = _label("Ultra realista: melhor imagem, maior uso de bateria. Semi alto: equilíbrio. Semi baixo: mais leve para celulares modestos.", 14)
	quality_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel_body.add_child(quality_hint)
	var c1 = CheckButton.new()
	c1.text = "Sombras"
	c1.button_pressed = GameData.settings["shadows"]
	c1.toggled.connect(func(v):
		GameData.settings["shadows"] = v
		GameData.save_settings()
		main.apply_settings())
	panel_body.add_child(c1)
	var c2 = CheckButton.new()
	c2.text = "Inverter câmera vertical"
	c2.button_pressed = GameData.settings["invert_y"]
	c2.toggled.connect(func(v):
		GameData.settings["invert_y"] = v
		GameData.save_settings()
		main.apply_settings())
	panel_body.add_child(c2)
	panel_body.add_child(_btn("Salvar jogo agora", func():
		main.save_game()
		toast("Jogo salvo!"), 260))
	var rb = _btn("Novo jogo (apaga o progresso)", func(): pass, 360)
	rb.pressed.connect(func():
		if confirm_reset:
			main.new_game()
		else:
			confirm_reset = true
			rb.text = "Toque de novo para CONFIRMAR")
	panel_body.add_child(rb)

# ------------------------------------------------------------------ entrada
func _blocked(pos: Vector2) -> bool:
	for c in block_ctrls:
		if c.visible and c.get_global_rect().has_point(pos):
			return true
	return false

func _btn_at(pos: Vector2) -> String:
	for b in ABTNS:
		var c = root.size - b["off"] * s
		if pos.distance_to(c) <= b["r"] * s * 1.15:
			return b["n"]
	return ""

func _update_stick() -> void:
	var R = 100.0 * s
	var v = (stick_cur - stick_origin) / R
	if v.length() > 1.0:
		v = v.normalized()
	if v.length() < 0.12:
		v = Vector2.ZERO
	player.move_vec = (v * GameData.settings["stick"]).limit_length(1.0)

func _press(n: String, down: bool) -> void:
	match n:
		"attack":
			if down:
				attack_t = Time.get_ticks_msec()
			else:
				player.use_selected((Time.get_ticks_msec() - attack_t) > 600)
		"jump":
			player.want_jump = down
		"interact":
			if down:
				player.interact()
		"run":
			if down:
				player.running = not player.running
		"crouch":
			if down:
				player.crouching = not player.crouching

func _release_all() -> void:
	stick_idx = -1
	look_idx = -1
	btn_touch.clear()
	player.move_vec = Vector2.ZERO
	player.want_jump = false

func _release_idx(i: int) -> void:
	if i == stick_idx:
		stick_idx = -1
		player.move_vec = Vector2.ZERO
	if i == look_idx:
		look_idx = -1
	if btn_touch.has(i):
		_press(btn_touch[i], false)
		btn_touch.erase(i)

func _key(code: int) -> void:
	if code == KEY_ESCAPE:
		if panel_open:
			close_panel()
		else:
			player.cancel_build()
		return
	if panel_open:
		return
	match code:
		KEY_E: player.interact()
		KEY_F: player.use_selected(false)
		KEY_Q: player.rotate_build(player.build_step)
		KEY_I: open_panel("inventory")
		KEY_C: open_panel("craft")
		KEY_B: open_panel("build")
		KEY_M: open_panel("map")
		KEY_J: open_panel("skills")
		KEY_1: player.select(0)
		KEY_2: player.select(1)
		KEY_3: player.select(2)
		KEY_4: player.select(3)
		KEY_5: player.select(4)
		KEY_6: player.select(5)

func _input(e):
	if e is InputEventKey and e.pressed and not e.echo:
		_key(e.keycode)
	if panel_open:
		return
	if e is InputEventScreenTouch:
		if e.pressed:
			if _blocked(e.position):
				return
			var b = _btn_at(e.position)
			if b != "":
				btn_touch[e.index] = b
				_press(b, true)
				return
			if e.position.x < root.size.x * 0.4:
				if stick_idx == -1:
					stick_idx = e.index
					stick_origin = e.position
					stick_cur = e.position
			elif look_idx == -1:
				look_idx = e.index
		else:
			_release_idx(e.index)
	elif e is InputEventScreenDrag:
		if e.index == stick_idx:
			stick_cur = e.position
			_update_stick()
		elif e.index == look_idx:
			player.look(e.relative)

# ------------------------------------------------------------------ desenho / loop
func _draw_touch() -> void:
	var sz = touch_ctrl.size
	var font = ThemeDB.fallback_font
	var base = stick_origin if stick_idx != -1 else Vector2(180.0 * s, sz.y - 170.0 * s)
	touch_ctrl.draw_circle(base, 100.0 * s, Color(1, 1, 1, 0.12 * op))
	touch_ctrl.draw_arc(base, 100.0 * s, 0, TAU, 40, Color(1, 1, 1, op * 0.7), 3.0)
	var knob = base
	if stick_idx != -1:
		knob = base + (stick_cur - base).limit_length(100.0 * s)
	touch_ctrl.draw_circle(knob, 42.0 * s, Color(1, 1, 1, op * 0.7))
	for b in ABTNS:
		var c = sz - b["off"] * s
		var active = (b["n"] == "run" and player.running) or (b["n"] == "crouch" and player.crouching)
		touch_ctrl.draw_circle(c, b["r"] * s, Color(0.9, 0.7, 0.1, op * 0.8) if active else Color(0.1, 0.1, 0.1, op * 0.7))
		touch_ctrl.draw_arc(c, b["r"] * s, 0, TAU, 32, Color(1, 1, 1, op), 3.0)
		touch_ctrl.draw_string(font, c + Vector2(-b["r"] * s, 6), b["t"], HORIZONTAL_ALIGNMENT_CENTER, b["r"] * s * 2.0, 15, Color(1, 1, 1, min(1.0, op + 0.3)))
	touch_ctrl.draw_circle(sz / 2.0, 2.5, Color(1, 1, 1, 0.9))

func _process(delta):
	var vs = root.size
	for k in bars:
		bars[k].value = player.get(k)
	xp_label.text = "Nv %d  XP %d/%d%s" % [player.level, player.xp, GameData.xp_needed(player.level), ("  (+%d pts)" % player.skill_points) if player.skill_points > 0 else ""]
	var lines = ["Missões:"]
	var shown = 0
	for q in GameData.QUESTS:
		if not player.flags.has("q_" + q["id"]) and shown < 3:
			lines.append("• %s %d/%d" % [q["title"], min(player.counters.get(q["k"], 0), q["n"]), q["n"]])
			shown += 1
	quest_label.text = "\n".join(lines)
	var hh = int(main.time_of_day * 24.0)
	var mm = int(fmod(main.time_of_day * 24.0, 1.0) * 60.0)
	info_label.text = "Dia %d  %02d:%02d  %s\nBase nv %d: %s" % [main.day, hh, mm, main.weather_name(), main.base_lv, GameData.BASE_NAMES[main.base_lv - 1]]
	prompt_label.text = ("[AGIR] " + player.focus_text) if player.focus_text != "" and not player.focus_text.begins_with("Pescando") and not player.focus_text.begins_with("PUXE") else player.focus_text
	if toast_t > 0.0:
		toast_t -= delta
		if toast_t <= 0.0:
			toast_label.visible = false
	if flash_a > 0.0:
		flash_a = max(0.0, flash_a - delta)
		if not player.dead:
			flash.color = Color(1, 0, 0, flash_a)
	# layout
	top_bar.position = Vector2(vs.x - top_bar.size.x - 8, 8)
	hotbar.position = Vector2((vs.x - hotbar.size.x) / 2.0, vs.y - hotbar.size.y - 8)
	toast_label.position = Vector2((vs.x - toast_label.size.x) / 2.0, 70)
	prompt_label.position = Vector2((vs.x - prompt_label.size.x) / 2.0, vs.y - hotbar.size.y - 50)
	info_label.position = Vector2(vs.x - info_label.size.x - 12, 62)
	build_bar.position = Vector2(12, vs.y * 0.35)
	death_label.position = Vector2((vs.x - death_label.size.x) / 2.0, vs.y / 2.0 - 20)
	panel.size = Vector2(920, 540)
	panel.position = (vs - panel.size) / 2.0
	touch_ctrl.queue_redraw()
