class_name Podglad
extends SubViewportContainer
# Obracany bohater w oknie ekwipunku: ta sama figura i założony sprzęt, we własnym świetle.

static var yaw := 0.35
static var zegar := 0.0
var fig: Figura
var bron: MeshInstance3D
var tarcz: MeshInstance3D
var trzyma := false
var bezruch := 9.0


func zbuduj(G, roz: Vector2) -> void:
	custom_minimum_size = roz
	stretch = true
	process_mode = Node.PROCESS_MODE_ALWAYS
	var sv := SubViewport.new()
	sv.own_world_3d = true
	sv.transparent_bg = true
	sv.msaa_3d = Viewport.MSAA_2X
	sv.handle_input_locally = false
	add_child(sv)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0, 0, 0, 0)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.tonemap_exposure = 1.33
	e.tonemap_white = 12.0
	we.environment = e
	sv.add_child(we)
	fig = Figura.new()
	sv.add_child(fig)
	fig.ustaw(Dane.figura(G.HERO))
	fig.scale = Vector3.ONE * float(G.HC.sc)
	fig.graj("Idle", 1, 0)
	fig.t = zegar
	var H: Dictionary = G.H
	var wr: int = int(H.eq.axe.r) if H.eq.axe else 0
	var zar := Dane.v3(Dane.D.RAR[wr].g) * 0.2 if wr else Vector3.ZERO
	var k := Rzeczy.klucz(G.HERO, H.eq.axe)
	if G.HERO == "elf":
		fig.czesci[1].visible = false
		fig.dodaj(Dane.przed[k].m, Dane.mat_kosci).set_instance_shader_parameter("i_zar", zar)
	else:
		if Dane.przed.has(k):
			fig.czesci[1].visible = false
			bron = _rzecz(sv, k)
			bron.set_instance_shader_parameter("i_zar", zar)
		if fig.czesci.size() > 2:
			k = Rzeczy.klucz(G.HERO, H.eq.off)
			if Dane.przed.has(k):
				fig.czesci[2].visible = false
				tarcz = _rzecz(sv, k)
				if G.HERO == "orc" and int(H.eq.off.r):
					tarcz.set_instance_shader_parameter("i_zar", Dane.v3(Dane.D.RAR[int(H.eq.off.r)].g) * 0.2)
	fig.param("i_studio", 1.0)
	var c := Camera3D.new()
	sv.add_child(c)
	c.fov = 35.0 if G.HERO == "orc" else 29.0 # dwa topory potrzebują miejsca
	c.look_at_from_position(Vector3(0, 1.45, 5.9), Vector3(0, 1.08, 0))
	_ustaw(0.0)


func _rzecz(sv: Node, k: String) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = Dane.przed[k].m
	n.material_override = Dane.mat_bez
	n.set_instance_shader_parameter("i_studio", 1.0)
	sv.add_child(n)
	return n


func _ustaw(dt: float) -> void:
	fig.rotation.y = yaw
	fig.krok(dt)
	zegar = fposmod(fig.t, fig.dlug())
	if bron:
		bron.transform = fig.transform * fig.kosc(24)
	if tarcz:
		tarcz.transform = fig.transform * fig.kosc(25)


func _process(dt: float) -> void:
	bezruch += dt
	if not trzyma and bezruch > 5.0: # powolny obrót, dopóki nikt go nie rusza
		yaw += dt * 0.35
	_ustaw(dt)


func _gui_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch or e is InputEventMouseButton:
		trzyma = e.pressed
		bezruch = 0.0
		accept_event()
	elif e is InputEventScreenDrag or (e is InputEventMouseMotion and e.button_mask != 0):
		yaw += e.relative.x * 0.011
		bezruch = 0.0
		accept_event()
