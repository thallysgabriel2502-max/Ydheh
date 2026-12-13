extends Node
# Dados do jogo: itens, receitas, construções, missões, notas, configurações e efeitos sonoros.

const ITEMS = {
	"wood": {"name": "Madeira", "cat": "Materiais", "stack": 50, "color": Color(0.55, 0.35, 0.15)},
	"stone": {"name": "Pedra", "cat": "Materiais", "stack": 50, "color": Color(0.5, 0.5, 0.55)},
	"fiber": {"name": "Fibra vegetal", "cat": "Materiais", "stack": 50, "color": Color(0.5, 0.7, 0.3)},
	"clay": {"name": "Argila", "cat": "Materiais", "stack": 30, "color": Color(0.7, 0.4, 0.25)},
	"coal": {"name": "Carvão", "cat": "Materiais", "stack": 30, "color": Color(0.12, 0.12, 0.12)},
	"ore": {"name": "Minério de ferro", "cat": "Materiais", "stack": 30, "color": Color(0.6, 0.35, 0.3)},
	"copper_ore": {"name": "Minério de cobre", "cat": "Materiais", "stack": 30, "color": Color(0.78, 0.38, 0.18)},
	"gold_ore": {"name": "Minério de ouro", "cat": "Materiais", "stack": 20, "color": Color(0.95, 0.72, 0.16)},
	"diamond": {"name": "Diamante", "cat": "Recursos raros", "stack": 10, "color": Color(0.25, 0.9, 0.95)},
	"copper_ingot": {"name": "Barra de cobre", "cat": "Materiais", "stack": 30, "color": Color(0.82, 0.42, 0.22)},
	"gold_ingot": {"name": "Barra de ouro", "cat": "Materiais", "stack": 20, "color": Color(1.0, 0.78, 0.2)},
	"ingot": {"name": "Barra de ferro", "cat": "Materiais", "stack": 30, "color": Color(0.75, 0.78, 0.82)},
	"plank": {"name": "Tábua", "cat": "Materiais", "stack": 50, "color": Color(0.7, 0.5, 0.3)},
	"seed": {"name": "Semente", "cat": "Materiais", "stack": 30, "color": Color(0.8, 0.75, 0.3)},
	"pearl": {"name": "Pérola", "cat": "Recursos raros", "stack": 10, "color": Color(0.95, 0.95, 1.0)},
	"fruit": {"name": "Fruta", "cat": "Alimentos", "stack": 20, "color": Color(0.9, 0.2, 0.2), "food": 12, "water": 4},
	"mushroom": {"name": "Cogumelo", "cat": "Alimentos", "stack": 20, "color": Color(0.8, 0.7, 0.6), "food": 8},
	"crop": {"name": "Milho", "cat": "Alimentos", "stack": 20, "color": Color(0.95, 0.85, 0.2), "food": 22},
	"meat_raw": {"name": "Carne crua", "cat": "Alimentos", "stack": 10, "color": Color(0.8, 0.3, 0.3), "food": 8, "hurt": 6},
	"meat_cooked": {"name": "Carne assada", "cat": "Alimentos", "stack": 10, "color": Color(0.55, 0.3, 0.15), "food": 38},
	"fish": {"name": "Peixe cru", "cat": "Alimentos", "stack": 10, "color": Color(0.5, 0.65, 0.8), "food": 8, "hurt": 3},
	"fish_cooked": {"name": "Peixe assado", "cat": "Alimentos", "stack": 10, "color": Color(0.8, 0.6, 0.35), "food": 30},
	"fish_rare": {"name": "Peixe dourado", "cat": "Alimentos", "stack": 5, "color": Color(1.0, 0.8, 0.2), "food": 45},
	"coconut": {"name": "Coco", "cat": "Bebidas", "stack": 10, "color": Color(0.5, 0.35, 0.2), "water": 25, "food": 3},
	"bandage": {"name": "Bandagem", "cat": "Equipamentos", "stack": 10, "color": Color(0.95, 0.95, 0.9), "heal": 30},
	"axe_stone": {"name": "Machado de pedra", "cat": "Ferramentas", "stack": 1, "color": Color(0.5, 0.5, 0.5), "tool": "axe", "power": 2.0, "dmg": 8.0, "dur": 60},
	"axe_metal": {"name": "Machado de metal", "cat": "Ferramentas", "stack": 1, "color": Color(0.75, 0.78, 0.82), "tool": "axe", "power": 4.0, "dmg": 14.0, "dur": 160},
	"pick_stone": {"name": "Picareta de pedra", "cat": "Ferramentas", "stack": 1, "color": Color(0.5, 0.5, 0.5), "tool": "pick", "power": 2.0, "dmg": 6.0, "dur": 60},
	"pick_metal": {"name": "Picareta de metal", "cat": "Ferramentas", "stack": 1, "color": Color(0.75, 0.78, 0.82), "tool": "pick", "power": 4.0, "dmg": 10.0, "dur": 160},
	"hammer": {"name": "Martelo de construção", "cat": "Ferramentas", "stack": 1, "color": Color(0.6, 0.5, 0.4), "tool": "hammer", "power": 1.0, "dmg": 5.0, "dur": 400},
	"rod": {"name": "Vara de pesca", "cat": "Ferramentas", "stack": 1, "color": Color(0.6, 0.45, 0.25), "tool": "rod", "power": 0.5, "dmg": 1.0, "dur": 80},
	"torch": {"name": "Tocha", "cat": "Equipamentos", "stack": 1, "color": Color(1.0, 0.6, 0.2), "tool": "torch", "power": 0.5, "dmg": 4.0, "dur": 120},
	"club": {"name": "Porrete", "cat": "Armas", "stack": 1, "color": Color(0.5, 0.35, 0.2), "tool": "weapon", "power": 1.0, "dmg": 10.0, "dur": 40},
	"spear": {"name": "Lança", "cat": "Armas", "stack": 1, "color": Color(0.6, 0.5, 0.35), "tool": "weapon", "power": 1.0, "dmg": 16.0, "reach": 3.4, "dur": 70},
	"machete": {"name": "Facão", "cat": "Armas", "stack": 1, "color": Color(0.7, 0.72, 0.75), "tool": "weapon", "power": 1.0, "dmg": 20.0, "reach": 2.6, "dur": 120},
	"sword_metal": {"name": "Espada de ferro", "cat": "Armas", "stack": 1, "color": Color(0.8, 0.82, 0.88), "tool": "weapon", "power": 1.0, "dmg": 28.0, "reach": 2.8, "dur": 160},
	"sword_stone": {"name": "Espada de pedra", "cat": "Armas", "stack": 1, "color": Color(0.55, 0.58, 0.62), "tool": "weapon", "power": 1.0, "dmg": 18.0, "reach": 2.6, "dur": 75},
	"sword_copper": {"name": "Espada de cobre", "cat": "Armas", "stack": 1, "color": Color(0.82, 0.42, 0.22), "tool": "weapon", "power": 1.0, "dmg": 24.0, "reach": 2.7, "dur": 120},
	"sword_diamond": {"name": "Espada de diamante", "cat": "Armas", "stack": 1, "color": Color(0.25, 0.9, 0.95), "tool": "weapon", "power": 1.0, "dmg": 42.0, "reach": 3.0, "dur": 420},
	"portal_jungle": {"name": "Portal da Floresta", "cat": "Portais", "stack": 1, "color": Color(0.2, 0.8, 0.35)},
	"portal_desert": {"name": "Portal do Deserto", "cat": "Portais", "stack": 1, "color": Color(0.9, 0.65, 0.25)},
	"portal_crystal": {"name": "Portal Cristalino", "cat": "Portais", "stack": 1, "color": Color(0.3, 0.85, 1.0)},
	"raft": {"name": "Jangada", "cat": "Itens de construção", "stack": 1, "color": Color(0.6, 0.45, 0.25), "boat": "raft"},
	"boat_small": {"name": "Barco pequeno", "cat": "Itens de construção", "stack": 1, "color": Color(0.5, 0.35, 0.2), "boat": "boat_small"},
	"boat_big": {"name": "Barco avançado", "cat": "Itens de construção", "stack": 1, "color": Color(0.4, 0.3, 0.2), "boat": "boat_big"},
}

const BOATS = {
	"raft": {"speed": 4.0, "dur": 100.0, "size": Vector3(2.4, 0.3, 3.2), "color": Color(0.6, 0.45, 0.25)},
	"boat_small": {"speed": 7.0, "dur": 200.0, "size": Vector3(1.6, 0.6, 4.0), "color": Color(0.5, 0.33, 0.2)},
	"boat_big": {"speed": 10.0, "dur": 400.0, "size": Vector3(2.4, 0.9, 6.0), "color": Color(0.35, 0.25, 0.18)},
}

const COOK = {"meat_raw": "meat_cooked", "fish": "fish_cooked"}

# station: none / bench / fire ; unlock: flag necessária ; base: nível mínimo da base
const RECIPES = [
	{"id": "axe_stone", "cost": {"wood": 2, "stone": 3, "fiber": 2}},
	{"id": "pick_stone", "cost": {"wood": 2, "stone": 3, "fiber": 2}},
	{"id": "hammer", "cost": {"wood": 2, "stone": 2, "fiber": 1}},
	{"id": "club", "cost": {"wood": 4}},
	{"id": "spear", "cost": {"wood": 3, "stone": 2, "fiber": 2}},
	{"id": "rod", "cost": {"wood": 2, "fiber": 4}},
	{"id": "torch", "cost": {"wood": 1, "coal": 1, "fiber": 1}},
	{"id": "bandage", "cost": {"fiber": 4}},
	{"id": "plank", "n": 2, "cost": {"wood": 2}},
	{"id": "seed", "cost": {"fruit": 2}},
	{"id": "raft", "cost": {"wood": 14, "fiber": 8}},
	{"id": "ingot", "station": "fire", "unlock": "metal", "cost": {"ore": 2, "coal": 1}},
	{"id": "copper_ingot", "station": "fire", "cost": {"copper_ore": 2, "coal": 1}},
	{"id": "gold_ingot", "station": "fire", "cost": {"gold_ore": 2, "coal": 2}},
	{"id": "axe_metal", "station": "bench", "unlock": "metal", "cost": {"wood": 2, "ingot": 3, "fiber": 2}},
	{"id": "pick_metal", "station": "bench", "unlock": "metal", "cost": {"wood": 2, "ingot": 3, "fiber": 2}},
	{"id": "machete", "station": "bench", "unlock": "metal", "cost": {"wood": 1, "ingot": 2, "fiber": 1}},
	{"id": "sword_stone", "station": "factory", "cost": {"wood": 2, "stone": 8, "fiber": 2}},
	{"id": "sword_copper", "station": "factory", "cost": {"wood": 1, "copper_ingot": 4, "fiber": 2}},
	{"id": "sword_metal", "station": "factory", "unlock": "metal", "cost": {"wood": 1, "ingot": 4, "fiber": 1}},
	{"id": "sword_diamond", "station": "factory", "cost": {"wood": 1, "diamond": 3, "gold_ingot": 2}},
	{"id": "portal_jungle", "station": "factory", "cost": {"wood": 20, "stone": 18, "fiber": 12, "copper_ingot": 4}},
	{"id": "portal_desert", "station": "factory", "cost": {"wood": 18, "stone": 24, "gold_ingot": 3, "diamond": 1}},
	{"id": "portal_crystal", "station": "factory", "cost": {"ingot": 8, "diamond": 5, "gold_ingot": 4}},
	{"id": "boat_small", "station": "bench", "unlock": "boats", "base": 2, "cost": {"plank": 14, "fiber": 8, "ingot": 2}},
	{"id": "boat_big", "station": "bench", "unlock": "boats", "base": 4, "cost": {"plank": 30, "fiber": 12, "ingot": 8}},
]

const BUILD_LIST = ["foundation", "wall", "door", "window", "roof", "campfire", "workbench", "farm"]
const BUILDS = {
	"foundation": {"name": "Fundação", "cost": {"wood": 6, "stone": 4}},
	"wall": {"name": "Parede", "cost": {"plank": 3}},
	"door": {"name": "Porta", "cost": {"plank": 4, "fiber": 2}},
	"window": {"name": "Janela", "cost": {"plank": 2}},
	"roof": {"name": "Telhado", "cost": {"plank": 4, "fiber": 2}},
	"campfire": {"name": "Fogueira", "cost": {"wood": 4, "stone": 4}},
	"workbench": {"name": "Bancada de trabalho", "cost": {"plank": 6, "stone": 4}},
	"farm": {"name": "Horta", "cost": {"wood": 4, "fiber": 2}},
}

const SKILLS = {
	"gather": {"name": "Coleta", "desc": "+25% de recursos por nível"},
	"combat": {"name": "Combate", "desc": "+15% de dano por nível"},
	"survival": {"name": "Sobrevivência", "desc": "-15% de fome e sede por nível"},
	"fishing": {"name": "Pesca", "desc": "Peixes mordem mais rápido e mais raros"},
	"build": {"name": "Construção", "desc": "-10% de materiais por nível"},
}

const BASE_NAMES = ["Acampamento básico", "Pequeno abrigo de madeira", "Casa reforçada", "Base avançada", "Fortaleza de sobrevivência"]

const QUESTS = [
	{"id": "q1", "title": "Reúna 10 de madeira", "k": "get_wood", "n": 10, "xp": 30},
	{"id": "q2", "title": "Fabrique um machado de pedra", "k": "craft_axe_stone", "n": 1, "xp": 30},
	{"id": "q3", "title": "Construa uma fogueira (martelo)", "k": "build_campfire", "n": 1, "xp": 40},
	{"id": "q4", "title": "Erga 4 paredes", "k": "build_wall", "n": 4, "xp": 50},
	{"id": "q5", "title": "Pesque 3 peixes", "k": "fish", "n": 3, "xp": 50},
	{"id": "q6", "title": "Cace 3 animais", "k": "kills", "n": 3, "xp": 50},
	{"id": "q7", "title": "Colha 3 plantações", "k": "harvest", "n": 3, "xp": 60},
	{"id": "q8", "title": "Minere 5 minérios", "k": "get_ore", "n": 5, "xp": 60, "reward": {"copper_ore": 4, "stone": 8}},
	{"id": "q9", "title": "Forje 3 barras de ferro", "k": "craft_ingot", "n": 3, "xp": 70, "reward": {"gold_ore": 2, "diamond": 1}},
	{"id": "q10", "title": "Descubra 4 locais", "k": "poi", "n": 4, "xp": 80, "reward": {"diamond": 2, "gold_ingot": 1}},
	{"id": "q11", "title": "Coloque uma embarcação na água", "k": "boat_placed", "n": 1, "xp": 80},
	{"id": "q12", "title": "HISTÓRIA: ache os 4 documentos", "k": "notes", "n": 4, "xp": 250, "reward": {"diamond": 3, "ingot": 5}},
]

const NOTES = [
	{"title": "Diário do Dr. Almeida — pág. 1", "text": "Dia 3. A Estação Maré foi abandonada às pressas. A tempestade levou nosso barco principal e o rádio parou de responder. Quem chegar aqui: a ilha não é um lugar natural. Tudo cresce rápido demais."},
	{"title": "Relatório de pesquisa", "text": "O reator de maré sob a montanha alimentava o experimento de crescimento acelerado. Quando foi desligado, a ilha 'acordou' e as criaturas ficaram agressivas. A causa não foi um acidente: alguém cortou os cabos."},
	{"title": "Lista de embarque — navio Aurora", "text": "Passageiro 17: técnico de manutenção, contratado na última hora. Observação do capitão: 'Ele não deve chegar à ilha.' Seu navio naufragou de propósito. Você era uma testemunha incômoda."},
	{"title": "Última mensagem", "text": "Há um farol de resgate no horizonte, ligado a um barco com motor. Construa uma embarcação avançada e navegue para fora da ilha. Conte ao mundo o que aconteceu na Estação Maré. — A.  (FIM da história principal por enquanto.)"},
]

var settings = {
	"sens": 1.0, "stick": 1.0, "volume": 0.8, "sfx": 1.0, "quality": 0,
	"shadows": true, "view": 220.0, "ui_scale": 1.0, "ui_opacity": 0.6, "invert_y": false,
	"build_angle_step": 15.0, "build_snap": true,
}

var _sfx = {}
var _players = []
var _pi = 0

func _ready():
	load_settings()
	for i in 6:
		var p = AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_sfx["hit"] = _make_sound(110.0, 0.14, true)
	_sfx["pick"] = _make_sound(900.0, 0.08, false)
	_sfx["craft"] = _make_sound(520.0, 0.16, false)
	_sfx["splash"] = _make_sound(260.0, 0.22, true)
	_sfx["hurt"] = _make_sound(150.0, 0.2, false)

func xp_needed(l: int) -> int:
	return 50 + 40 * l

func item_name(id: String) -> String:
	return ITEMS[id]["name"]

func sfx(n: String) -> void:
	if not _sfx.has(n):
		return
	var p = _players[_pi]
	_pi = (_pi + 1) % _players.size()
	p.stream = _sfx[n]
	p.volume_db = linear_to_db(max(settings["sfx"], 0.001))
	p.play()

func _make_sound(freq: float, length: float, noise: bool) -> AudioStreamWAV:
	var rate = 22050
	var n = int(rate * length)
	var data = PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var env = 1.0 - float(i) / n
		var s = randf_range(-1.0, 1.0) if noise else sin(TAU * freq * float(i) / rate)
		data.encode_s16(i * 2, int(clamp(s * env * 0.4, -1.0, 1.0) * 32767.0))
	var w = AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = data
	return w

func load_settings() -> void:
	var cf = ConfigFile.new()
	if cf.load("user://settings.cfg") == OK:
		for k in settings.keys():
			settings[k] = cf.get_value("s", k, settings[k])

func save_settings() -> void:
	var cf = ConfigFile.new()
	for k in settings.keys():
		cf.set_value("s", k, settings[k])
	cf.save("user://settings.cfg")
