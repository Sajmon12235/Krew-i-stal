class_name Hud
extends Control
# Ekran w grze: życie, furia, umiejętności, drążek, mapa, podpisy nad głowami.

const UM := ["light", "heavy", "crit", "dash", "roar", "block", "pot"]
var G
var palec := -1
var srodek := Vector2.ZERO
var galka := Vector2.ZERO
var wc := {}               # palec -> przycisk
var ban := ["", "", 99.0]
var toast := ["", Color.WHITE, 99.0]
var nowe := false
var mapa: ImageTexture
var mapa_im: Image
var mapa_t := 0.0
var duza := false
var winieta: Texture2D
var ik := {}
var t_kolo: Texture2D = load("res://grafika/g_kolo.png")
var t_kolo_cz: Texture2D = load("res://grafika/g_kolo_cz.png")
var t_kolo_wc: Texture2D = load("res://grafika/g_kolo_wc.png")
var st_z: StyleBoxTexture
var st_g: StyleBoxTexture
var lw := 0.0               # wcięcia ekranu (aparat, zaokrąglenia)
var pw := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.12), Color(1, 1, 1, 1)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.12, 1.0)
	t.width = 256
	t.height = 256
	winieta = t
	st_z = G.ui_st("zwykly")
	st_g = G.ui_st("glowny")


func nowy_poziom() -> void:
	ik.clear()
	for n: String in Dane.IK:
		ik[n] = Dane.ikona(n, G.HERO)
	mapa_im = Image.create_empty(G.L.gn * 4, G.L.gn * 4, false, Image.FORMAT_RGBA8)
	mapa = ImageTexture.create_from_image(mapa_im)
	G.L.brudna = true
	wc.clear()
	palec = -1
	galka = Vector2.ZERO
	G.ster = Vector2.ZERO


func baner(a: String, b: String) -> void:
	ban = [a, b, 0.0]


func powiedz(s: String, c := Color("e9dfc9")) -> void:
	toast = [s, c, 0.0]


func _uklad() -> Dictionary: # przyciski: środek, promień
	var s := size - Vector2(pw, 0)
	var r := {
		"light": [Vector2(s.x - 118, s.y - 112), 74.0],
		"heavy": [Vector2(s.x - 262, s.y - 82), 52.0],
		"crit": [Vector2(s.x - 234, s.y - 206), 52.0],
		"dash": [Vector2(s.x - 100, s.y - 258), 50.0],
		"roar": [Vector2(s.x - 388, s.y - 76), 44.0],
		"pot": [Vector2(s.x - 344, s.y - 178), 40.0],
	}
	if G.HC.get("nosh", false) == false:
		r["block"] = [Vector2(s.x - 214, s.y - 322), 46.0]
	return r


func _r_torba() -> Rect2:
	return Rect2(size.x - pw - 72, 226, 56, 56)


func _r_menu() -> Rect2:
	return Rect2(size.x - pw - 138, 226, 56, 56)


func _r_widok() -> Rect2:
	return Rect2(size.x - pw - 338, 14, 120, 58)


func _r_mapa() -> Rect2:
	return Rect2(size.x / 2 - 220, size.y / 2 - 220, 440, 440) if duza else Rect2(size.x - pw - 206, 14, 192, 192)


func _r_ctx() -> Rect2:
	return Rect2(size.x / 2 - 150, size.y - 158, 300, 62)


func _input(e: InputEvent) -> void:
	if not visible or G.tryb != "gra" or G.pauza:
		return
	if e is InputEventScreenTouch:
		if e.pressed:
			var p: Vector2 = e.position
			if _r_torba().grow(8).has_point(p):
				nowe = false
				G.ui.pokaz("torba")
				return
			if _r_menu().grow(6).has_point(p):
				if G.P.st != "dead":
					G.ui.pokaz("menu")
				return
			if not duza and _r_widok().grow(8).has_point(p):
				Dane.opcje.widok = Dane.WIDOKI[(Dane.WIDOKI.find(float(Dane.opcje.widok)) + 1) % Dane.WIDOKI.size()]
				Dane.zapisz_opcje()
				Snd.play("ui")
				return
			if _r_mapa().has_point(p):
				duza = not duza
				return
			if G.ctx and _r_ctx().grow(8).has_point(p):
				G.ctx.f.call()
				return
			var u := _uklad()
			var naj := ""
			var bd := 1e9
			for k: String in u:
				var d: float = p.distance_to(u[k][0]) / u[k][1]
				if d < 1.18 and d < bd:
					bd = d
					naj = k
			if naj != "":
				wc[e.index] = naj
				if naj == "pot":
					G.mikstura()
				elif naj != "light" and naj != "block":
					G.uzyj(naj)
				return
			if p.x < size.x * 0.55 and palec < 0:
				palec = e.index
				srodek = p
				galka = Vector2.ZERO
		else:
			wc.erase(e.index)
			if e.index == palec:
				palec = -1
				galka = Vector2.ZERO
				G.ster = Vector2.ZERO
	elif e is InputEventScreenDrag and e.index == palec:
		var d: Vector2 = e.position - srodek
		if d.length() > 84:
			srodek = e.position - d.normalized() * 84
			d = e.position - srodek
		galka = d / 84.0
		G.ster = galka


func _process(dt: float) -> void:
	if not visible or not G.L:
		return
	size = get_viewport_rect().size
	var ob := DisplayServer.get_display_safe_area()
	var ek := DisplayServer.window_get_size()
	if OS.has_feature("mobile") and ek.x > 0:
		var m := size.x / ek.x
		lw = clampf(ob.position.x * m, 0, 90)
		pw = clampf((ek.x - ob.end.x) * m, 0, 90)
	if G.pauza:
		wc.clear()
		palec = -1
		G.ster = Vector2.ZERO
	if not "--test" in OS.get_cmdline_user_args():
		G.atk = "light" in wc.values()
		G.blok_p = "block" in wc.values()
	ban[2] += dt
	toast[2] += dt
	mapa_t -= dt
	if G.L.brudna and mapa_t <= 0:
		mapa_t = 0.4
		G.L.brudna = false
		_rysuj_mape()
	queue_redraw()


func _rysuj_mape() -> void:
	var L: Poziom = G.L
	var n := L.gn
	mapa_im.fill(Color(0, 0, 0, 0))
	var a := Color(0.59, 0.5, 0.38, 0.42)
	var b := Color("c3a878")
	for y in n:
		for x in n:
			if not L.seen[y * n + x] or L.g[y * n + x] != 1:
				continue
			mapa_im.fill_rect(Rect2i(x * 4, y * 4, 4, 4), a)
			if not L.at(x - 1, y):
				mapa_im.fill_rect(Rect2i(x * 4, y * 4, 1, 4), b)
			if not L.at(x + 1, y):
				mapa_im.fill_rect(Rect2i(x * 4 + 3, y * 4, 1, 4), b)
			if not L.at(x, y - 1):
				mapa_im.fill_rect(Rect2i(x * 4, y * 4, 4, 1), b)
			if not L.at(x, y + 1):
				mapa_im.fill_rect(Rect2i(x * 4, y * 4 + 3, 4, 1), b)
	mapa.update(mapa_im)


func pisz(p: Vector2, t: String, w: int, k: Color, wys := HORIZONTAL_ALIGNMENT_LEFT, sz := -1.0) -> void:
	draw_string_outline(Dane.czc, p, t, wys, sz, w, 6, Color(0, 0, 0, 0.8 * k.a))
	draw_string(Dane.czc, p, t, wys, sz, w, k)


func _nad(p: Vector3, t: String, w: int, k: Color) -> void:
	var kam: Camera3D = G.kam
	if kam.is_position_behind(p):
		return
	var q := kam.unproject_position(p)
	if q.x < -80 or q.x > size.x + 80 or q.y < -30 or q.y > size.y + 30:
		return
	pisz(q - Vector2(200, 0), t, w, k, HORIZONTAL_ALIGNMENT_CENTER, 400)


func _kula(c: Vector2, r: float, f: float, k: Color, t: String) -> void:
	draw_circle(c, r + 5, Color(0.08, 0.05, 0.04, 0.92))
	draw_circle(c, r, Color(0.05, 0.02, 0.02, 0.95))
	f = clampf(f, 0, 1)
	if f > 0.01:
		var pts := PackedVector2Array()
		var y := 1 - 2 * f
		var a0 := asin(clampf(y, -1, 1))
		for i in 33:
			var a := lerpf(a0, PI - a0, i / 32.0)
			pts.append(c + Vector2(cos(a), sin(a)) * r)
		if pts.size() > 2 and f > 0.02:
			draw_colored_polygon(pts, k)
	draw_circle(c - Vector2(r * 0.3, r * 0.38), r * 0.26, Color(1, 1, 1, 0.09))
	draw_arc(c, r + 3, 0, TAU, 48, Color(0.55, 0.4, 0.22), 3, true)
	pisz(c + Vector2(-r, 7), t, 19, Color(1, 0.93, 0.85), HORIZONTAL_ALIGNMENT_CENTER, r * 2)


func _draw() -> void:
	if not G.L or G.P.is_empty():
		return
	var P: Dictionary = G.P
	var D: Dictionary = G.D
	var H: Dictionary = G.H
	var ca := Rect2(Vector2.ZERO, size)
	draw_texture_rect(winieta, ca, false, Color(0, 0, 0, 0.62))
	var low: float = P.hp / D.hp
	var bol: float = minf(1, G.bol * 0.8 + ((0.3 - low) * 1.6 * (0.7 + 0.3 * sin(G.czas * 5)) if low < 0.3 and P.st != "dead" else 0.0))
	if bol > 0.01:
		draw_texture_rect(winieta, ca, false, Color(0.5, 0.0, 0.0, bol * 0.9))
	if P.st == "dead":
		draw_rect(ca, Color(0.08, 0.0, 0.0, 0.25))
	_podpisy()
	# kule życia i furii
	_kula(Vector2(lw + 66, 66), 46, low, Color(0.66, 0.05, 0.035), "%d" % ceili(P.hp))
	_kula(Vector2(lw + 170, 56), 34, P.rage / 100.0, Color(0.78, 0.4, 0.05), "%d" % int(P.rage))
	pisz(Vector2(lw + 220, 42), "Poziom %d" % H.lvl, 21, Color("e6cf9c"))
	pisz(Vector2(lw + 220, 68), "%d zł" % H.gold, 19, Color("e8c25a"))
	draw_rect(Rect2(lw + 220, 78, 170, 6), Color(0, 0, 0, 0.6))
	draw_rect(Rect2(lw + 220, 78, 170.0 * H.xp / Rzeczy.need(int(H.lvl)), 6), Color("b98b3c"))
	var bf := []
	for k: String in P.buff:
		if P.buff[k] > 0:
			bf.append({"roar": G.SK.roar.n, "blood": "Krew", "bone": "Kość", "fury": "Furia"}[k] + " %d s" % ceili(P.buff[k]))
	if P.psn:
		bf.append("Trucizna")
	if P.slow > 0:
		bf.append("Spowolnienie")
	pisz(Vector2(lw + 24, 142), "  ·  ".join(bf), 18, Color("d8c08c"))
	# strażnik albo cel
	var be: Wrog = G.boss_e
	if be and be.seen and be.st != "dead":
		var w := minf(520, size.x * 0.4)
		var x := size.x / 2 - w / 2
		pisz(Vector2(x, 34), be.n, 24, Color("f0d9a8"), HORIZONTAL_ALIGNMENT_CENTER, w)
		draw_rect(Rect2(x - 2, 44, w + 4, 16), Color(0.03, 0.02, 0.02, 0.9))
		draw_rect(Rect2(x, 46, w * clampf(be.hp / be.maks, 0, 1), 12), Color("a51d16"))
		draw_rect(Rect2(x - 2, 44, w + 4, 16), Color(0.55, 0.4, 0.22), false, 2)
	else:
		var c := _zadanie()
		pisz(Vector2(size.x / 2 - 260, 30), c[0], 20, Color("e6cf9c"), HORIZONTAL_ALIGNMENT_CENTER, 520)
		pisz(Vector2(size.x / 2 - 260, 52), c[1], 16, Color("a99a80"), HORIZONTAL_ALIGNMENT_CENTER, 520)
	_mapka()
	if Dane.opcje.kl:
		pisz(Vector2(lw + 400, 42), "%d kl./s" % Engine.get_frames_per_second(), 17, Color("9fd36a"))
	for q in [[_r_torba(), "bag", nowe or H.pts + H.tp > 0], [_r_menu(), "menu", false]]:
		draw_style_box(st_g if q[2] else st_z, q[0])
		draw_texture_rect(ik[q[1]], (q[0] as Rect2).grow(-9), false, Color("f0dfb8"))
	if not duza:
		var rw := _r_widok()
		draw_style_box(st_g if float(Dane.opcje.widok) > 1.0 else st_z, rw)
		pisz(rw.position + Vector2(0, 37), "View X" + String.num(Dane.opcje.widok, 1).trim_suffix(".0"), 22, Color("ffe6b8"), HORIZONTAL_ALIGNMENT_CENTER, rw.size.x)
	if P.st != "dead":
		_przyciski(P, D, H)
		var c := srodek if palec >= 0 else Vector2(lw + 150, size.y - 140)
		var al := 1.0 if palec >= 0 else 0.45
		draw_circle(c, 84, Color(0, 0, 0, 0.25 * al))
		draw_arc(c, 84, 0, TAU, 48, Color(0.6, 0.45, 0.28, 0.7 * al), 3, true)
		draw_circle(c + galka * 56, 34, Color(0.7, 0.54, 0.36, 0.7 * al))
	if G.ctx and P.st != "dead":
		var r := _r_ctx()
		draw_style_box(st_g, r)
		pisz(r.position + Vector2(0, 40), G.ctx.n, 24, Color("fff0d6"), HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	if ban[2] < 3.6:
		var a: float = minf(1, ban[2] * 4) * clampf((3.6 - ban[2]) * 1.4, 0, 1)
		pisz(Vector2(0, size.y * 0.27), ban[0], 42, Color(0.96, 0.84, 0.6, a), HORIZONTAL_ALIGNMENT_CENTER, size.x)
		pisz(Vector2(size.x * 0.15, size.y * 0.27 + 34), ban[1], 21, Color(0.8, 0.74, 0.64, a), HORIZONTAL_ALIGNMENT_CENTER, size.x * 0.7)
	if toast[2] < 2.2:
		var k: Color = toast[1]
		k.a = clampf((2.2 - toast[2]) * 2, 0, 1)
		pisz(Vector2(0, size.y - 178), toast[0], 22, k, HORIZONTAL_ALIGNMENT_CENTER, size.x)
	if G.fade < 1:
		draw_rect(ca, Color(0, 0, 0, 1 - G.fade))


func _zadanie() -> Array:
	var H: Dictionary = G.H
	var loc = G.L.loc
	if loc:
		if G.L.portal and G.L.portal.on:
			return ["Droga powrotna otwarta" if Rzeczy.ostatnie(loc) else "Zejście otwarte", "Wejdź w krąg w komnacie strażnika"]
		return [G.L.th.bname, "Zabij strażnika" if Rzeczy.ostatnie(loc) else "Zabij strażnika i otwórz zejście"]
	if H.won:
		return ["Otchłań milczy", "Lochy nie mają dna. Zejdź głębiej"] if H.done.get("otch") else ["Otchłań się otworzyła", "Przejdź przez bramę w Zapomnianej Świątyni na południu"]
	return ["Znajdź Króla Kości", "Oczyść podziemia pod cmentarną kaplicą" if not H.done.get("pod") else ("Oczyść jaskinie w Mokrych Skałach" if not H.done.get("jas") else "Zejdź do lochów pod zamkiem")]


func _przyciski(P: Dictionary, D: Dictionary, H: Dictionary) -> void:
	var u := _uklad()
	for k: String in u:
		var p: Vector2 = u[k][0]
		var r: float = u[k][1]
		var dn: bool = k in wc.values()
		var c: float = P.cd.get(k, 0.0)
		var m: float = 1.2 if k == "pot" else (1.0 if k == "block" else G.cd_max(k))
		var slab: bool = H.pot < 1 if k == "pot" else (false if k == "block" else P.rage < G.koszt(k))
		draw_texture_rect(t_kolo_wc if dn else (t_kolo_cz if k == "light" else t_kolo), Rect2(p - Vector2.ONE * r * 1.1, Vector2.ONE * r * 2.2), false)
		var rk := Rect2(p - Vector2.ONE * r * 0.56, Vector2.ONE * r * 1.12)
		draw_texture_rect(ik[k], rk, false, Color(0.55, 0.5, 0.45, 0.7) if slab else Color(1, 0.93, 0.8))
		var f := 0.0
		if k == "block":
			f = P.shB / 4.0 if P.shB > 0 else 1.0 - P.sh / maxf(1, D.blk)
			c = P.shB
		elif m > 0:
			f = c / m
		if f > 0.01:
			draw_arc(p, r * 0.45, -PI / 2, -PI / 2 + TAU * minf(1, f), 40, Color(0, 0, 0, 0.62), r * 0.9)
		if c > 0.95:
			pisz(p + Vector2(-r, 10), "%d" % ceili(c), 28, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, r * 2)
		if k == "pot":
			pisz(p + Vector2(8, r - 2), "%d" % H.pot, 21, Color("ffd9a0"))
		elif k != "light" and k != "block":
			pisz(p + Vector2(-70, r + 17), G.SK[k].n, 13, Color(0.85, 0.77, 0.64, 0.85), HORIZONTAL_ALIGNMENT_CENTER, 140)


func _podpisy() -> void:
	var kam: Camera3D = G.kam
	var P: Dictionary = G.P
	for e: Wrog in G.foes:
		if e.st == "dead" or e.gh > 0 or e.boss or (e.hp >= e.maks and not e.elite):
			continue
		if absf(e.x - G.px) > 18 or absf(e.z - G.pz) > 18 or (e.st == "idle" and Vector2(e.x - G.px, e.z - G.pz).length() > 11):
			continue
		var q := kam.unproject_position(Vector3(e.x, float(e.b.get("hy", 2.15)) * e.sc + (0.45 if e.k == "brute" else 0.0), e.z))
		var w := 84.0 if e.elite else 56.0
		draw_rect(Rect2(q.x - w / 2 - 1, q.y - 1, w + 2, 8), Color(0.02, 0.015, 0.015, 0.85))
		draw_rect(Rect2(q.x - w / 2, q.y, w * clampf(e.hp / e.maks, 0, 1), 6), Color("d08b2c") if e.elite else Color("a51d16"))
		if e.elite:
			pisz(q - Vector2(150, 8), e.n, 17, Color("e0ab58"), HORIZONTAL_ALIGNMENT_CENTER, 300)
	if not G.HC.get("nosh", false) and P.st != "dead" and (P.guard or P.sh < G.D.blk or P.shB > 0):
		var q := kam.unproject_position(Vector3(G.px, 2.75, G.pz))
		draw_rect(Rect2(q.x - 37, q.y - 1, 74, 9), Color(0.02, 0.015, 0.015, 0.85))
		var f: float = 1 - P.shB / 4.0 if P.shB > 0 else P.sh / maxf(1, G.D.blk)
		draw_rect(Rect2(q.x - 36, q.y, 72 * f, 7), Color("6b2a1c") if P.shB > 0 else (Color("ffe9a8") if P.guard and P.gT < 0.3 else Color("8fa7bd")))
	for d in G.drops:
		if d.k == "item" and d.t > 0.5 and absf(d.x - G.px) < 14 and absf(d.z - G.pz) < 14:
			var q := kam.unproject_position(Vector3(d.x, 0.75, d.z))
			var w := Dane.czc.get_string_size(d.it.n, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 16
			draw_rect(Rect2(q.x - w / 2, q.y - 19, w, 26), Color(0.03, 0.024, 0.024, 0.82))
			pisz(Vector2(q.x - w / 2, q.y), d.it.n, 17, Color(Dane.D.RAR[int(d.it.r)].c), HORIZONTAL_ALIGNMENT_CENTER, w)
	if G.L.npc and Vector2(G.L.npc.x - G.px, G.L.npc.z - G.pz).length() < 9:
		_nad(Vector3(G.L.npc.x, 2.5, G.L.npc.z), "Ślepy Handlarz", 18, Color("a9c4d6"))
	for g in G.L.gates:
		if Vector2(g.x - G.px, g.z - G.pz).length() < 15:
			var U: Dictionary = Dane.D.DUN[g.id]
			var otw: bool = Rzeczy.otwarte(G.H, g.id)
			_nad(Vector3(g.x, 3.2, g.z), U.n, 26, Color(U.c))
			_nad(Vector3(g.x, 2.75, g.z), "brama zapieczętowana" if not otw else ("oczyszczone" if G.H.done.get(g.id) else "zalecany poziom %d" % U.rec), 17, Color("c9bda3") if G.H.lvl >= U.rec or G.H.done.get(g.id) else Color("e2674f"))
	for n in G.nums:
		var f: float = n.t / 0.95
		var q := kam.unproject_position(n.p + Vector3(n.vx * f, f * 1.3, 0))
		var k: Color = n.c
		k.a = 1 - f * f * f
		pisz(q - Vector2(150, 0), n.s, int(n.sz * 1.25 * (1 + 0.5 * maxf(0, 1 - n.t * 8))), k, HORIZONTAL_ALIGNMENT_CENTER, 300)


func _mapka() -> void:
	var L: Poziom = G.L
	var r := _r_mapa()
	draw_rect(r, Color(0.03, 0.022, 0.02, 0.8 if duza else 0.55))
	draw_rect(r, Color(0.5, 0.37, 0.22, 0.9), false, 2)
	var z := (2.0 if not L.las else 1.5) if duza else 1.5
	var c := r.get_center()
	var S := 2.0 * z
	var rr := r.size.x / 2 - 3
	# obrócony wycinek mapy: wielokąt z teksturą
	var pts := PackedVector2Array()
	var uv := PackedVector2Array()
	for q in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var o: Vector2 = q * rr
		pts.append(c + o)
		var w := Vector2(o.x + o.y, -o.x + o.y) * 0.70711 / S
		uv.append((Vector2(G.px, G.pz) + w) / (L.gn * 2.0))
	draw_colored_polygon(pts, Color.WHITE, uv, mapa)
	var pkt := func(x: float, zz: float, ro: float, k: Color, brzeg := false) -> void:
		var d := Vector2(x - G.px, zz - G.pz) * S
		var o := Vector2(d.x - d.y, d.x + d.y) * 0.70711
		var m := maxf(absf(o.x), absf(o.y))
		if m > rr - 6:
			if not brzeg:
				return
			o *= (rr - 6) / m
		draw_circle(c + o, ro, k)
	var wid := func(x: float, zz: float) -> bool:
		return L.seen[clampi(Poziom.fr(zz), 0, L.gn - 1) * L.gn + clampi(Poziom.fr(x), 0, L.gn - 1)] == 1
	for e: Wrog in G.foes:
		if e.st != "dead" and e.st != "idle":
			pkt.call(e.x, e.z, 4.0 if e.elite else 3.0, Color("e09a35") if e.elite else Color("c4281c"))
	if L.npc and wid.call(L.npc.x, L.npc.z):
		pkt.call(L.npc.x, L.npc.z, 4.0, Color("8fc1de"))
	for s in (L.shrines if L.las else ([L.shrine] if L.shrine else [])):
		if not s.used and wid.call(s.x, s.z):
			pkt.call(s.x, s.z, 4.0, Color("e3d6b0"))
	if L.exit_ and wid.call(L.exit_.x, L.exit_.z):
		pkt.call(L.exit_.x, L.exit_.z, 4.0, Color("7fb2ff"))
	for p in L.props:
		if p.k == "chest" and p.hp > 0 and wid.call(p.x, p.z):
			pkt.call(p.x, p.z, 3.6, Color("e8c25a"))
	if duza and L.las:
		for l in L.lands:
			var d := Vector2(l.x * 2 - G.px, l.y * 2 - G.pz) * S
			var o := Vector2(d.x - d.y, d.x + d.y) * 0.70711
			if absf(o.x) > rr - 30 or absf(o.y) > rr - 14:
				continue
			var zn: bool = G.H.get("odk", {}).has(l.id)
			pisz(c + o - Vector2(80, 0), l.n if zn else "?", 15, Color("f0dfb8") if zn else Color("a08f78"), HORIZONTAL_ALIGNMENT_CENTER, 160)
	for g in L.gates:
		pkt.call(g.x, g.z, 5.0, Color(Dane.D.DUN[g.id].c), true)
	if L.portal:
		pkt.call(L.portal.x, L.portal.z, 5.0, Color("ffb347") if L.portal.on else Color("e23a28"), true)
	var a: float = PI - G.P.a + PI / 4
	var t := PackedVector2Array()
	for q in [Vector2(0, -9), Vector2(6, 7), Vector2(0, 4), Vector2(-6, 7)]:
		t.append(c + q.rotated(a))
	draw_colored_polygon(PackedVector2Array([t[0], t[1], t[2]]), Color("f3ead4"))
	draw_colored_polygon(PackedVector2Array([t[0], t[2], t[3]]), Color("f3ead4"))
