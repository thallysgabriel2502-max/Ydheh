extends StaticBody3D
# Embarcações: jangada, barco pequeno e barco avançado.

var main
var type = "raft"
var dur = 100.0
var speed = 0.0
var t = 0.0
var prompt = "Embarcar"

func _ready():
	var d = GameData.BOATS[type]
	var sz = d["size"]
	var mi = MeshInstance3D.new()
	var bm = BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	var mat = StandardMaterial3D.new()
	mat.albedo_color = d["color"]
	mat.roughness = 0.9
	mi.material_override = mat
	add_child(mi)
	if type != "raft":
		var mast = MeshInstance3D.new()
		var cm = CylinderMesh.new()
		cm.top_radius = 0.05
		cm.bottom_radius = 0.07
		cm.height = 2.0
		mast.mesh = cm
		mast.material_override = mat
		mast.position = Vector3(0, sz.y / 2 + 1.0, -sz.z * 0.1)
		add_child(mast)
	var cs = CollisionShape3D.new()
	var bs = BoxShape3D.new()
	bs.size = sz
	cs.shape = bs
	add_child(cs)
	add_to_group("boat")

func can_interact() -> bool:
	return true

func interact(p) -> void:
	p.boat = self
	p.hud.toast("A bordo! Joystick navega. AGIR desce. PULO salta na água.")

func drive(mv: Vector2, cam_yaw: float, delta: float) -> void:
	var d = GameData.BOATS[type]
	var mag = clamp(mv.length(), 0.0, 1.0)
	if mag > 0.1:
		var want = Vector3(mv.x, 0, mv.y).rotated(Vector3.UP, cam_yaw)
		rotation.y = lerp_angle(rotation.y, atan2(-want.x, -want.z), 2.0 * delta)
		speed = lerp(speed, d["speed"] * mag, 1.5 * delta)
	else:
		speed = lerp(speed, 0.0, 1.0 * delta)
	var np = global_position - global_transform.basis.z * speed * delta
	if main.height_at(np.x, np.z) < -0.9 and abs(np.x) < 150.0 and abs(np.z) < 150.0:
		global_position.x = np.x
		global_position.z = np.z
	else:
		speed *= 0.3
	t += delta
	global_position.y = 0.12 + sin(t * 1.5) * 0.05
	dur -= speed * delta * 0.06
	if dur <= 0.0:
		sink()

func sink() -> void:
	if main.player.boat == self:
		main.player.boat = null
		main.player.hud.toast("A embarcação afundou!")
	main.boats.erase(self)
	queue_free()
