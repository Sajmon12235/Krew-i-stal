class_name Hud
extends Control

var main: Node3D
var galka := Vector2.ZERO
var palec := -1
var srodek := Vector2.ZERO
var wcisniete := {}
var tekst := ""
var tekst_t := 0.0
var staly := false
var jakosc := 2
var fps_t := 0.0
var fps := 0
var nr_log := 0
var czcionka: Font


func _ready() -> void:
	size = get_viewport_rect().size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	czcionka = ThemeDB.fallback_font


func napis(t: String, st := false) -> void:
	tekst = t
	tekst_t = 2.2
	staly = st


func przyciski() -> Dictionary:
	var s := size
	return {
		"lekki": [Vector2(s.x - 130, s.y - 125), 78.0, "Cios"],
		"ciezki": [Vector2(s.x - 290, s.y - 95), 58.0, "Mocny"],
		"miazdz": [Vector2(s.x - 255, s.y - 235), 58.0, "Młot"],
		"zryw": [Vector2(s.x - 105, s.y - 290), 54.0, "Zryw"],
	}


func p_jakosc() -> Rect2:
	return Rect2(size.x - 250, 18, 230, 48)


func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed:
			if staly:
				main.od_nowa()
				return
			if p_jakosc().has_point(e.position):
				jakosc = (jakosc + 1) % 3
				ustaw_jakosc()
				return
			var pr := przyciski()
			for k: String in pr:
				if e.position.distance_to(pr[k][0]) < pr[k][1] * 1.15:
					wcisniete[e.index] = k
					return
			if e.position.x < size.x * 0.5 and palec < 0:
				palec = e.index
				srodek = e.position
				galka = Vector2.ZERO
		else:
			wcisniete.erase(e.index)
			if e.index == palec:
				palec = -1
				galka = Vector2.ZERO
	elif e is InputEventScreenDrag and e.index == palec:
		var d: Vector2 = e.position - srodek
		if d.length() > 95.0:
			srodek = e.position - d.normalized() * 95.0
		galka = (d / 80.0).limit_length(1.0)


func ustaw_jakosc() -> void:
	var v := get_viewport()
	v.scaling_3d_scale = [0.55, 0.75, 1.0][jakosc]
	v.msaa_3d = Viewport.MSAA_2X if jakosc == 2 else Viewport.MSAA_DISABLED


func _process(dt: float) -> void:
	size = get_viewport_rect().size
	for k: String in wcisniete.values():
		if k == "zryw":
			main.gracz.zryw()
		else:
			main.gracz.atak(k)
	tekst_t = maxf(0.0, tekst_t - dt)
	fps_t -= dt
	if fps_t <= 0:
		fps_t = 0.4
		fps = int(Engine.get_frames_per_second())
		if Engine.get_process_frames() < 4000:
			nr_log += 1
			if nr_log % (3 if "SwiftShader" in RenderingServer.get_video_adapter_name() else 12) == 0:
				print("KLATKI/S ", fps, " narysowane ", Engine.get_frames_drawn())
				if "SwiftShader" in RenderingServer.get_video_adapter_name(): # tylko na emulatorze
					var im := get_viewport().get_texture().get_image()
					im.resize(12, 5, Image.INTERPOLATE_LANCZOS)
					var opis := ""
					for y in 5:
						for x in 12:
							opis += "%02d " % int(im.get_pixel(x, y).get_luminance() * 99.0)
						opis += "| "
					print("OBRAZ ", opis)
	queue_redraw()


func _pisz(p: Vector2, t: String, w: int, k: Color, wys := HORIZONTAL_ALIGNMENT_LEFT, sz := -1.0) -> void:
	draw_string_outline(czcionka, p, t, wys, sz, w, 7, Color(0, 0, 0, 0.8))
	draw_string(czcionka, p, t, wys, sz, w, k)


func _draw() -> void:
	var g: Gracz = main.gracz
	draw_rect(Rect2(24, 22, 344, 32), Color(0, 0, 0, 0.65))
	draw_rect(Rect2(28, 26, 336.0 * g.zycie / g.zycie_max, 24), Color(0.62, 0.06, 0.04))
	draw_rect(Rect2(28, 26, 336.0 * g.zycie / g.zycie_max, 8), Color(0.85, 0.2, 0.14))
	draw_rect(Rect2(24, 22, 344, 32), Color(0.55, 0.4, 0.22), false, 2.0)
	_pisz(Vector2(24, 48), "%d / %d" % [int(g.zycie), int(g.zycie_max)], 20, Color(1, 0.93, 0.85), HORIZONTAL_ALIGNMENT_CENTER, 344)
	_pisz(Vector2(26, 84), "Fala %d   Zabici %d" % [main.fala, main.zabici], 22, Color(0.92, 0.82, 0.62))
	_pisz(Vector2(26, 112), "%d klatek/s" % fps, 20, Color(0.5, 1, 0.5) if fps >= 50 else (Color(1, 0.85, 0.4) if fps >= 28 else Color(1, 0.4, 0.3)))
	var r := p_jakosc()
	draw_rect(r, Color(0.08, 0.05, 0.04, 0.7))
	draw_rect(r, Color(0.55, 0.4, 0.22), false, 2.0)
	_pisz(r.position + Vector2(0, 32), "Grafika: " + ["niska", "średnia", "wysoka"][jakosc], 22, Color(0.95, 0.86, 0.7), HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	if g.zycie > 0:
		var c := srodek if palec >= 0 else Vector2(170, size.y - 165)
		draw_circle(c, 92, Color(0, 0, 0, 0.28))
		draw_arc(c, 92, 0, TAU, 48, Color(0.6, 0.45, 0.28, 0.7), 3.0, true)
		draw_circle(c + galka * 62.0, 38, Color(0.7, 0.54, 0.36, 0.75))
		var pr := przyciski()
		for k: String in pr:
			var p: Vector2 = pr[k][0]
			var ro: float = pr[k][1]
			var w: bool = k in wcisniete.values()
			draw_circle(p, ro, Color(0.42, 0.07, 0.05, 0.85) if w else Color(0.12, 0.06, 0.05, 0.72))
			var pel: float = {"lekki": 1.0, "ciezki": 1.4, "miazdz": 6.0, "zryw": 1.1}[k]
			var o: float = g.odn[k] / pel
			if o > 0.01:
				draw_arc(p, ro * 0.5, -PI / 2, -PI / 2 + TAU * o, 40, Color(0, 0, 0, 0.6), ro)
			draw_arc(p, ro, 0, TAU, 48, Color(0.72, 0.5, 0.28, 0.9), 3.0, true)
			_pisz(p + Vector2(-ro, 8), pr[k][2], 24 if ro > 70 else 20, Color(1, 0.92, 0.8), HORIZONTAL_ALIGNMENT_CENTER, ro * 2)
	if staly:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.1, 0, 0, 0.45))
	if tekst_t > 0 or staly:
		var a := 1.0 if staly else minf(1.0, tekst_t * 1.5)
		_pisz(Vector2(0, size.y * 0.3), tekst, 46, Color(0.95, 0.75, 0.45, a), HORIZONTAL_ALIGNMENT_CENTER, size.x)
	# paski życia rannych goblinów
	var kam: Camera3D = main.kamera
	for o: Goblin in main.gobliny:
		if o.martwy or o.zycie >= o.zycie_max:
			continue
		var q := kam.unproject_position(o.global_position + Vector3(0, 1.9 if o.duzy else 1.5, 0))
		draw_rect(Rect2(q.x - 28, q.y, 56, 7), Color(0, 0, 0, 0.7))
		draw_rect(Rect2(q.x - 27, q.y + 1, 54.0 * maxf(0, o.zycie / o.zycie_max), 5), Color(0.8, 0.1, 0.06))
