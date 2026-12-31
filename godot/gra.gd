class_name Gra
extends Node3D
# Krew i Stal: główna pętla gry w silniku Godot.

const AR := {"light": {"sp": 27.0, "max": 13.0, "home": 4.0, "c": Color(0.3, 1.7, 2)}, "heavy": {"sp": 32.0, "max": 17.0, "home": 0.0, "c": Color(2.4, 1.5, 0.3)}, "crit": {"sp": 23.0, "max": 14.0, "home": 3.0, "c": Color(1.5, 0.45, 2.6)}}
const CIECIE := {"Light_Attack": [0.13, 0.33], "Light_Attack2": [0.14, 0.33], "Heavy_Attack": [0.39, 0.62], "Critical_Attack": [0.47, 0.73]}
const JAK := {"wysoka": {"skala": 1.0, "maks": 1300, "msaa": 2, "cien": 2048, "fx": 1.0, "sw": 8, "zas": 18.0, "glow": true}, "srednia": {"skala": 0.8, "maks": 860, "msaa": 1, "cien": 1536, "fx": 1.0, "sw": 7, "zas": 17.0, "glow": true}, "niska": {"skala": 0.6, "maks": 620, "msaa": 0, "cien": 1024, "fx": 0.45, "sw": 5, "zas": 16.0, "glow": false}}
const XPK := 0.58

var H = null               # zapis bohatera
var D := {}                # wyliczenia
var P := {}                # stan bohatera na poziomie
var HC := {}
var SK := {}
var HERO := "orc"
var L: Poziom
var las: Poziom
var foes: Array = []
var shots: Array = []
var zones: Array = []
var fires: Array = []
var drops: Array = []
var later: Array = []
var nums: Array = []
var arrows: Array = []
var px := 0.0
var pz := 0.0
var foc := Vector3.ZERO
var flow := PackedInt32Array()
var flow_t := 0.0
var czas := 0.0
var tryb := "wczyt"        # wczyt, tytul, gra
var pauza := false
var slow := 0.0
var drg := 0.0
var zblizenie := 1.8       # stałe przybliżenie kamery (test może je zmienić)
var fade := 0.0
var fade_do := 1.0
var bol := 0.0
var war_t := 0.0
var boss_e: Wrog = null
var ctx = null             # {n, f} czynność obok bohatera
var ster := Vector2.ZERO
var atk := false
var blok_p := false
var fig: Figura            # bohater
var bron: MeshInstance3D
var tarcz: MeshInstance3D
var luk: MeshInstance3D
var npc_f: Figura
var fx: Iskry
var kam: Camera3D
var slonce: DirectionalLight3D
var env: Environment
var ui: Menu
var akt: Aktual
var hud: Hud
var gl: Array = []         # światła tej klatki
var smugi: Array = []      # ślad ostrza: [t, a, b]
var smugi2: Array = []     # drugi topór Siepacza
var smuga_m: ImmediateMesh
var smuga_n: MeshInstance3D
var strzaly_n: Array = []
var lob: Dictionary = {}   # sceneria ogniska
var lob_k := 0.0
var lob_yaw := PI / 4
var lob_pit := 0.1
var lob_d := 4.6
var lob_wyb := ""
var wycie := -99.0
var wyj_t := 50.0
var land_t := 0.0
var land_c = null
var sklep: Array = []
var wczyt_l: Label


func _ready() -> void:
	randomize()
	process_mode = Node.PROCESS_MODE_ALWAYS
	var cl := CanvasLayer.new()
	cl.layer = 9
	add_child(cl)
	var tlo := ColorRect.new()
	tlo.color = Color(0.02, 0.014, 0.014)
	tlo.set_anchors_preset(Control.PRESET_FULL_RECT)
	cl.add_child(tlo)
	var logo := TextureRect.new()
	logo.texture = load("res://grafika/logo.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.anchor_left = 0.25
	logo.anchor_right = 0.75
	logo.anchor_top = 0.15
	logo.anchor_bottom = 0.6
	cl.add_child(logo)
	wczyt_l = Label.new()
	wczyt_l.anchor_right = 1
	wczyt_l.anchor_top = 0.72
	wczyt_l.anchor_bottom = 0.8
	wczyt_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wczyt_l.add_theme_font_override("font", Dane.czc)
	wczyt_l.add_theme_font_size_override("font_size", 28)
	wczyt_l.add_theme_color_override("font_color", Color(0.85, 0.72, 0.5))
	cl.add_child(wczyt_l)
	for k in [["Rozpalam ognisko", func(): Dane.podstawa()], ["Sadzę martwy las", func(): las = Poziom.wczytaj_las()], ["Budzę bohaterów", func(): _swiat()], ["Ostrzę broń", func():
			for c in Dane.CAST:
				Dane.figura(c)]]:
		wczyt_l.text = k[0] + "…"
		await get_tree().process_frame
		await get_tree().process_frame
		k[1].call()
	add_child(las)
	las.visible = false
	_lobby_buduj()
	akt = Aktual.new()
	add_child(akt)
	ui = Menu.new()
	ui.G = self
	hud = Hud.new()
	hud.G = self
	var c2 := CanvasLayer.new()
	c2.layer = 2
	add_child(c2)
	c2.add_child(hud)
	var c3 := CanvasLayer.new()
	c3.layer = 3
	add_child(c3)
	c3.add_child(ui)
	HERO = Dane.opcje.bohater
	jakosc()
	do_tytulu()
	await get_tree().process_frame
	await get_tree().process_frame
	cl.queue_free()
	print("KREWISTAL_GOTOWE")
	if not "--test" in OS.get_cmdline_user_args():
		akt.sprawdz(true)
	if "--test" in OS.get_cmdline_user_args():
		var t := Proba.new()
		t.G = self
		add_child(t)


func _swiat() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.01, 0.01, 0.012)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.33
	env.tonemap_white = 12.0
	env.glow_enabled = true
	env.glow_intensity = 0.38
	env.glow_strength = 0.95
	env.glow_bloom = 0.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.glow_hdr_threshold = 1.0
	env.glow_hdr_scale = 1.6
	env.adjustment_enabled = true
	env.adjustment_saturation = 0.94
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	kam = Camera3D.new()
	kam.fov = rad_to_deg(0.66)
	kam.near = 0.2
	kam.far = 90.0
	add_child(kam)
	kam.make_current()
	slonce = DirectionalLight3D.new()
	slonce.look_at_from_position(Vector3(0.42, 0.8, -0.12), Vector3.ZERO)
	slonce.shadow_enabled = true
	slonce.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	slonce.directional_shadow_max_distance = 42.0
	slonce.directional_shadow_fade_start = 0.95
	slonce.shadow_bias = 0.1
	slonce.shadow_normal_bias = 2.0
	slonce.shadow_blur = 1.3
	add_child(slonce)
	fx = Iskry.new()
	add_child(fx)
	smuga_m = ImmediateMesh.new()
	smuga_n = MeshInstance3D.new()
	smuga_n.mesh = smuga_m
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	smuga_n.material_override = m
	smuga_n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	smuga_n.custom_aabb = AABB(Vector3(-500, -50, -500), Vector3(1000, 100, 1000))
	add_child(smuga_n)


func ui_st(n: String) -> StyleBoxTexture:
	return ui._st(n)


func jakosc() -> void:
	var q: Dictionary = JAK[Dane.opcje.graf]
	var v := get_viewport()
	var h := float(DisplayServer.window_get_size().y)
	v.scaling_3d_scale = clampf(minf(q.skala, float(q.maks) / maxf(1.0, h)), 0.3, 1.0)
	v.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][q.msaa]
	RenderingServer.directional_shadow_atlas_set_size(q.cien, false)
	slonce.shadow_blur = 1.3 if q.msaa else 0.0
	fx.ile = q.fx
	env.glow_enabled = q.glow


# ---------- pomoc ----------
func pozniej(t: float, f: Callable) -> void:
	later.append([t, f])


func strefa(z: Dictionary) -> void:
	z["t"] = 0.0
	zones.append(z)


func wstrzas(v: float) -> void:
	drg = minf(1.1, maxf(drg, v))


func napis(x: float, y: float, z: float, s: String, c: Color, sz: float) -> void:
	nums.append({"p": Vector3(x, y, z), "s": s, "c": c, "sz": sz, "t": 0.0, "vx": randf_range(-0.5, 0.5)})
	if nums.size() > 40:
		nums.pop_front()


func baner(a: String, b: String) -> void:
	hud.baner(a, b)


func swiatlo(p: Vector3, r: float, c: Color, m := 1.0) -> void:
	var d := Vector2(p.x - foc.x, p.z - foc.z).length()
	if d < 19 + r * 0.3:
		gl.append([d - m * 4, p, r, c * m])


func ma(p: String) -> bool:
	return Rzeczy.ma(H, p)


func licz() -> void:
	D = Rzeczy.licz(H)
	if P.has("hp"):
		P.hp = minf(P.hp, D.hp)


func wataha() -> int:
	var n := 0
	for o: Wrog in foes:
		if o.b.has("wolf") and o.st == "atk" and o.anim != "howl":
			n += 1
	return n


# ---------- wejście na poziom ----------
func bohater(k: String) -> void:
	HERO = k
	HC = Rzeczy.hc(k)
	SK = HC.sk


func _model_bohatera() -> void:
	if fig:
		fig.queue_free()
	fig = Figura.new()
	add_child(fig)
	var f = Dane.figura(HERO)
	fig.ustaw(f)
	fig.scale = Vector3.ONE * float(HC.sc)
	fig.graj("Idle", 1, 0)
	bron = MeshInstance3D.new()
	tarcz = MeshInstance3D.new()
	for n in [bron, tarcz]:
		n.material_override = Dane.mat_bez
		add_child(n)
		n.top_level = true
	luk = null
	fig.tree_exited.connect(bron.queue_free)
	fig.tree_exited.connect(tarcz.queue_free)
	ubierz()


func ubierz() -> void: # broń i tarcza w rękach takie, jakie są założone
	var wr: int = int(H.eq.axe.r) if H.eq.axe else 0
	var zar := Dane.v3(Dane.D.RAR[wr].g) * (0.3 if HERO == "elf" else 0.2) if wr else Vector3.ZERO
	var k := Rzeczy.klucz(HERO, H.eq.axe)
	bron.visible = false
	tarcz.visible = false
	if HERO == "elf":
		fig.czesci[1].visible = false
		if luk:
			fig.czesci.erase(luk)
			luk.queue_free()
		luk = fig.dodaj(Dane.przed[k].m, Dane.mat_kosci)
		luk.set_instance_shader_parameter("i_zar", zar)
		return
	var wlasna: bool = not Dane.przed.has(k)
	fig.czesci[1].visible = wlasna
	fig.czesci[1].set_instance_shader_parameter("i_zar", zar)
	if not wlasna:
		bron.mesh = Dane.przed[k].m
		bron.visible = true
		bron.set_instance_shader_parameter("i_zar", zar)
	if fig.czesci.size() > 2:
		k = Rzeczy.klucz(HERO, H.eq.off)
		wlasna = not Dane.przed.has(k)
		fig.czesci[2].visible = wlasna
		zar = Dane.v3(Dane.D.RAR[int(H.eq.off.r)].g) * 0.2 if HERO == "orc" and int(H.eq.off.r) else Vector3.ZERO
		fig.czesci[2].set_instance_shader_parameter("i_zar", zar)
		if not wlasna:
			tarcz.mesh = Dane.przed[k].m
			tarcz.visible = true
			tarcz.set_instance_shader_parameter("i_zar", zar)


func sprzataj() -> void:
	for e: Wrog in foes:
		e.fig.queue_free()
	foes = []
	shots = []
	zones = []
	fires = []
	for d in drops:
		if d.n:
			d.n.queue_free()
	drops = []
	later = []
	nums = []
	for a in arrows:
		a.n.queue_free()
	arrows = []
	for i in strzaly_n:
		i.queue_free()
	strzaly_n = []
	smugi = []
	boss_e = null
	ctx = null
	flow = PackedInt32Array()
	flow_t = 0.0
	land_c = null
	fx.czysc()
	if npc_f:
		npc_f.queue_free()
		npc_f = null
	if L:
		for p in L.props:
			if p.get("w"):
				p.w.queue_free()
				p.w = null
		if L != las:
			L.queue_free()
		else:
			las.visible = false
	L = null


func wejdz(loc) -> void:
	var z_dolu = H.loc
	sprzataj()
	var o = Rzeczy.pietro(H, loc) if loc else null
	if o:
		Dane.zwolnij(["orc", "elf", "pal", "dem", "npc"] + o.th.foes + [o.th.boss, "skel", "ghoul"])
		L = Poziom.buduj_loch(o)
		add_child(L)
	else:
		L = las
		las.odnow()
		las.depth = clampi(roundi((H.lvl * 0.8 + 1.4) / 2.4), 1, 5)
		las.visible = true
		if H.skt > H.time:
			for p in las.props.duplicate():
				if p.k == "chest":
					las.unsolid(p.s)
					las.props.erase(p)
	var br = null
	if not loc and z_dolu:
		for g in L.gates:
			if g.id == z_dolu.d:
				br = g
	px = br.x if br else (L.start.cx + 0.5) * 2.0
	pz = br.z + 1.6 if br else (L.start.cy + 0.5) * 2.0
	P = {"a": 0.0 if br else PI / 4, "hp": 1.0, "rage": 0.0, "st": "idle", "cd": {}, "buf": null, "inv": 0.0, "buff": {}, "combat": 0.0, "at": 0.0, "guard": false, "gT": 0.0, "sh": 0.0, "shB": 0.0, "shW": 0.0, "bash": 0.0, "slow": 0.0, "psn": null, "fl": 0.0, "vr": 0.0, "k": "", "done": true, "aim": null, "lunge": 0.0, "rate": 1.0, "c2": -9.0, "cut3": 0, "gk": 0.0}
	licz()
	P.hp = D.hp
	P.sh = D.blk
	H.loc = loc
	_kolory(L.th, loc != null)
	fx.plomienie(L.torches, Dane.kol(L.th.torch))
	_rzeczy_na_ziemi()
	if loc:
		H.best = maxi(H.best, L.depth)
		H.reach[loc.d] = maxi(int(H.reach.get(loc.d, 1)), int(loc.f))
		_zaludnij(o)
	else:
		for m in L.mobs:
			if Vector2(m[1] - px, m[2] - pz).length() > 9:
				var q: Dictionary = {}
				if m.size() > 3 and m[3] is Dictionary:
					q = m[3]
				elif randf() < 0.05:
					q = {"elite": Dane.D.ELI.pick_random()}
				stworz(m[0], m[1], m[2], maxf(1, H.lvl * 0.7 - 0.8 + (float(m[4]) if m.size() > 4 and m[4] != null else 0.0)), q)
	if L.npc:
		npc_f = Figura.new()
		add_child(npc_f)
		npc_f.ustaw(Dane.figura("npc"))
		npc_f.position = Vector3(L.npc.x, 0, L.npc.z)
		npc_f.graj("idle", 1, 0)
	foc = Vector3(px, 0, pz)
	widac()
	_model_bohatera()
	sklep = []
	Rzeczy.zapisz(H)
	baner(L.th.name, (Rzeczy.miejsce(loc) + " · " if loc else "") + L.th.lore)
	Snd.scena("las" if L.las else ("jaskinie" if L.th.get("cave", 0) else "lochy"))
	war_t = 0.0
	Snd.walka(false)
	hud.nowy_poziom()


func _kolory(th: Dictionary, loch: bool) -> void:
	var RS := RenderingServer
	RS.global_shader_parameter_set("g_wl", Dane.v3(th.wl) * (0.62 if loch else 1.0))
	RS.global_shader_parameter_set("g_st", Dane.v3(th.st))
	RS.global_shader_parameter_set("g_cloth", Dane.v3(th.cloth))
	RS.global_shader_parameter_set("g_torch", Dane.v3(th.torch))
	RS.global_shader_parameter_set("g_top", Dane.v3(th.top))
	RS.global_shader_parameter_set("g_sky", Dane.v3(th.sky) * 1.1)
	RS.global_shader_parameter_set("g_gnd", Dane.v3(th.gnd))
	RS.global_shader_parameter_set("g_fog", Dane.v3(th.fog))
	RS.global_shader_parameter_set("g_lava", Dane.v3(th.lava))
	RS.global_shader_parameter_set("g_slonce", Dane.v3(th.sun) * 1.15)
	RS.global_shader_parameter_set("g_fogr", Vector2(7, 21) if loch else Vector2(12, 29))
	RS.global_shader_parameter_set("g_ciecie", 1.0)
	env.background_color = Dane.kol(th.fog).linear_to_srgb()


func _zaludnij(o: Dictionary) -> void:
	var dep: int = L.depth
	var m: float = o.lv * 2.4 - 1.4
	var bs: String = L.th.boss
	for r in L.rooms:
		if r.type == "start":
			continue
		if r.type == "boss":
			var gora := -3.5 if bs == "king" or bs == "pan" else -1.5
			boss_e = stworz(bs, (r.cx + 0.5) * 2, (r.cy + gora + 0.5) * 2, m + 1, {"boss": 1})
			if bs != "king" and bs != "pan":
				for i in 2 + mini(4, dep):
					var c := L.wolne(r)
					stworz(L.th.foes.pick_random(), c.x, c.y, m)
			continue
		var n := roundi(clampf(r.w * r.h / 15.0, 2, 7) * (1 + minf(0.3, dep * 0.06)))
		if randf() < 0.2 + mini(5, dep) * 0.02:
			var c := L.wolne(r)
			stworz(L.th.foes.pick_random(), c.x, c.y, m, {"elite": Dane.D.ELI.pick_random()})
			n -= 1
		for i in n:
			var c := L.wolne(r)
			stworz(L.th.foes.pick_random(), c.x + randf_range(-0.4, 0.4), c.y + randf_range(-0.4, 0.4), m)


func stworz(k: String, x: float, z: float, ml: float, o := {}) -> Wrog:
	var e := Wrog.new()
	var b: Dictionary = Dane.D.ED[k]
	var bs := o.has("boss")
	var el = o.get("elite")
	var hs := pow(1.25, ml - 1)
	var ds := pow(1.175, ml - 1)
	var s := 1.0
	if b.has("gob"):
		s = 0.9 if k == "gobw" else 0.73
	elif k == "wilka":
		s = 1.3
	if bs:
		s *= 1.0 if k == "king" else float(b.get("bsc", 1.5 if k == "brute" else 1.7))
	elif el:
		s *= 1.22
	else:
		s *= randf_range(0.94, 1.06)
	e.G = self
	e.k = k
	e.b = b
	e.x = x
	e.z = z
	e.wx = x
	e.wz = z
	e.a = randf() * TAU
	e.sc = s
	e.r = b.r * (1.5 if bs and k != "king" else 1.0)
	e.dmg = b.dmg * 1.4 * ds * ((1.0 if k == "king" else (0.8 if k == "pan" else 1.3)) if bs else (1.35 if el else 1.0))
	e.sp = b.sp * (1.45 if el and el.get("k", "") == "fast" else 1.0) * randf_range(0.92, 1.08)
	e.xp = (1.0 if L.las else (XPK * 0.78 if L.th.get("otch", 0) else XPK)) * b.xp * pow(1.17, ml - 1) * (9.0 if bs else (3.5 if el else 1.0))
	e.cd = randf_range(0.3, 1)
	e.side = [-1.0, 1.0].pick_random()
	e.ml = ml
	e.elite = el
	e.boss = bs
	var h: float = b.hp * hs
	if bs:
		var mc: float = 1.6 + ml * 0.06
		if k == "king":
			mc = 2.2
		elif k == "pan":
			mc = 2.5
		elif L.loc and int(L.loc.f) == Rzeczy.pieter(L.loc.d):
			mc = 0.4 + ml * 0.4
		h *= (7.0 if k == "king" else (9.0 if k == "brute" else float(b.get("bh", 25)))) * mc
	elif el:
		h *= 5.0 if el.get("k", "") == "stone" else 3.2
	e.hp = h
	e.maks = h
	e.n = o.get("name", L.th.bname if bs else ((el.n + " " + String(b.n).to_lower()) if el and el.has("n") else b.n))
	if o.has("rise"):
		e.rise = 1.0
		e.st = "chase"
	var f = Dane.figura(k)
	e.fig = Figura.new()
	add_child(e.fig)
	e.fig.ustaw(f)
	e.fsc = float(f.sc) * s
	e.fig.scale = Vector3.ONE * e.fsc
	e.fig.param("i_obrys", 0.3 if b.has("wolf") else (0.45 if k == "king" or k == "krolp" else 0.8))
	e.orb = Dane.D.DIMH.get(k, {}).get("orb")
	foes.append(e)
	return e


func _rzeczy_na_ziemi() -> void:
	for p in L.props:
		_rzecz_model(p)


func _rzecz_model(p: Dictionary) -> void:
	if p.get("w"):
		p.w.queue_free()
	var n := MeshInstance3D.new()
	n.mesh = Dane.kit["p_open" if p.get("open") else "p_" + p.k].m
	n.material_override = Dane.mat_bez
	n.position = Vector3(p.x, 0, p.z)
	n.rotation.y = p.ry
	n.set_instance_shader_parameter("i_obrys", 0.2)
	add_child(n)
	p["w"] = n


func widac() -> bool:
	var cx := Poziom.fr(px)
	var cy := Poziom.fr(pz)
	var ch := false
	for j in range(-6, 7):
		for i in range(-6, 7):
			if i * i + j * j > 38:
				continue
			var x := cx + i
			var y := cy + j
			if x < 0 or y < 0 or x >= L.gn or y >= L.gn:
				continue
			if not L.seen[y * L.gn + x]:
				L.seen[y * L.gn + x] = 1
				ch = true
	return ch


# ---------- walka ----------
func cd_max(k: String) -> float:
	return float(SK[k].cd) * (0.5 if k == "dash" and ma("dash") else 1.0)


func koszt(k: String) -> float:
	return 0.0 if P.buff.get("fury", 0.0) > 0 else float(SK[k].cost)


func cel(rng: float, kier = null) -> Wrog:
	var b: Wrog = null
	var bs := 1e9
	for e: Wrog in foes:
		if e.st == "dead" or e.rise > 0.5 or e.gh > 0:
			continue
		var d := Vector2(e.x - px, e.z - pz).length() - e.r
		if d > rng or (HERO == "elf" and d > 1.5 and not L.los(px, pz, e.x, e.z)):
			continue
		var s := d
		if kier != null:
			s += absf(angle_difference(kier, atan2(e.x - px, e.z - pz))) * 1.6
		if s < bs:
			bs = s
			b = e
	return b


func uzyj(k: String) -> bool:
	if P.st == "dead" or pauza or tryb != "gra" or not SK.has(k) and k != "pot":
		return false
	var s: Dictionary = SK[k]
	if P.cd.get(k, 0.0) > 0:
		return false
	if P.rage < koszt(k):
		if czas - P.get("noT", -9.0) > 1.2:
			P.noT = czas
			napis(px, 2.6, pz, "Za mało Furii", Color("c9603a"), 15)
			Snd.play("no")
		return false
	if P.guard and k == "light":
		return _tarcza_uderz()
	if P.guard and k != "dash" and k != "roar":
		P.guard = false
	if P.st == "atk" and not ((P.done or P.at < P.s.hit * 0.6) if k == "dash" else P.at > P.s.free):
		P.buf = [k, 0.45]
		return false
	if P.st == "dash":
		P.buf = [k, 0.3]
		return false
	var mv = _ruch()
	var kier: float = atan2(mv.x, mv.y) if mv else P.a
	if k == "dash":
		P.a = kier
		P.st = "dash"
		P.at = 0.0
		P.hity = []
		P.inv = maxf(P.inv, 0.42)
		fig.graj("Run", 2.4, 0.05)
		Snd.play("dash")
		P.cd.dash = cd_max("dash")
		return true
	var c := Dane.kol(HC.c)
	var c2 := Dane.kol(HC.c2)
	if k == "roar":
		P.cd.roar = float(s.cd)
		P.buff.roar = 8.0
		lecz(D.hp * ((0.26 if HERO == "pal" else 0.16) + H.sk.roar * 0.04))
		P.rage = minf(100, P.rage + 25)
		Snd.play("shrine" if HERO == "elf" or HERO == "pal" else "roar")
		wstrzas(0.35)
		fx.pierscien(px, pz, 6, c)
		fx.swiatlo(Vector3(px, 2, pz), 10, c * 4, 0.6)
		fx.wybuch(40, Vector3(px, 1.4, pz), 7, c2, {"zycie": 0.7, "s0": 0.12, "dr": 2.0, "st": 2.4})
		for e: Wrog in foes:
			if e.st != "dead" and Vector2(e.x - px, e.z - pz).length() < 6.5:
				if e.st == "idle":
					e.st = "chase"
				if not e.boss:
					e.fear = 1.6
					e.st = "chase"
		return true
	var zas := float(HC.reach)
	var g := cel(zas, kier)
	if g:
		kier = atan2(g.x - px, g.z - pz)
	P.a = kier
	P.st = "atk"
	P.s = s
	P.k = k
	P.at = 0.0
	P.done = false
	P.rage -= koszt(k)
	if s.cd:
		P.cd[k] = float(s.cd)
	P.rate = float(s.rate) * D.aspd
	P.aim = g
	P.lunge = 0.0 if HERO == "elf" else (clampf(Vector2(g.x - px, g.z - pz).length() - g.r - 1.25, 0, 3.2) if g else 0.5)
	P.buf = null
	var kl: String = s.clip
	if k == "light" and HERO != "elf":
		if czas - P.c2 > 0.9:
			P.c2 = czas
		else:
			P.c2 = -9.0
			kl = "Light_Attack2"
	if HERO == "elf":
		var bok: bool = "Attack" in fig.klip and fig.t < {"L": 0.82, "H": 1.36, "C": 1.62}[fig.klip[0]]
		fig.klip = ""
		fig.graj(kl + ("_S" if bok else ""), P.rate, 0.09 if bok else 0.07, false)
		Snd.sfx("elf_" + String(s.clip).to_lower(), 0.85, 0, P.rate)
	else:
		fig.klip = "" if fig.klip == kl else fig.klip
		fig.stara = fig.poza.duplicate()
		fig.graj(kl, P.rate, 0.05, false)
		fig.mix = 0.0
		var miecz := HERO != "orc"
		Snd.sfx("zamach_miecz" if miecz else "zamach_topor", 0.8 if k == "light" else 1.0, maxf(0, s.hit / P.rate - (0.17 if miecz else 0.22)), 1.0 if k == "light" else 0.84)
	smugi = []
	smugi2 = []
	return true


func _tarcza_uderz() -> bool:
	if P.cd.get("bash", 0.0) > 0:
		return false
	P.cd.bash = 1.1
	P.bash = 0.3
	var sn := sin(P.a)
	var cs := cos(P.a)
	px += sn * 0.7
	pz += cs * 0.7
	Snd.play("clang")
	wstrzas(0.3)
	var n := 0
	for e: Wrog in foes:
		if e.st != "dead" and Vector2(e.x - px, e.z - pz).length() < 2.3 + e.r and absf(angle_difference(P.a, atan2(e.x - px, e.z - pz))) < 1.1:
			n += 1
			rani(e, randf_range(D.lo, D.hi) * 0.9 * (1 + (H.sk.block - 1) * 0.2), {"kb": 9, "stun": 1.1, "x": px - sn, "z": pz - cs, "big": 1})
	if n:
		P.rage = minf(100, P.rage + 8 * D.rage)
		slow = 0.05
	uderz_rzeczy(px, pz, 2, P.a)
	fx.wybuch(14, Vector3(px + sn, 1.2, pz + cs), 6, Color(2.2, 1.5, 0.6), {"zycie": 0.35, "s0": 0.07, "st": 3.0, "g": 5.0})
	return true


func _garda(dt: float) -> void:
	var mozna: bool = not HC.get("nosh", false) and blok_p and P.st == "idle" and not P.shB > 0 and P.sh > 0
	if mozna and not P.guard:
		P.gT = 0.0
		Snd.play("raise")
		var e := cel(7)
		if e:
			P.a = atan2(e.x - px, e.z - pz)
	P.guard = mozna
	P.gT += dt
	P.shB = maxf(0, P.shB - dt)
	P.bash = maxf(0, P.bash - dt)
	P.shW = maxf(0, P.shW - dt)
	if not P.guard and P.shW <= 0 and P.sh < D.blk:
		P.sh = minf(D.blk, P.sh + D.blk * 0.22 * dt)


func _blok(d: float, e: Wrog, o) -> float: # ile obrażeń przechodzi przez tarczę
	if not P.guard or (e == null and o == null):
		return 1.0
	var kier := atan2(-o.vx, -o.vz) if o else atan2(e.x - px, e.z - pz)
	if absf(angle_difference(P.a, kier)) > 1.35:
		return 1.0
	var sn := sin(kier)
	var cs := cos(kier)
	var p := Vector3(px + sn * 0.8, 1.3, pz + cs * 0.8)
	P.combat = 5.0
	P.shW = 1.2
	if P.gT < 0.28 + H.sk.block * 0.015:
		napis(px, 2.7, pz, "Idealny blok", Color("ffd36a"), 22)
		Snd.play("perfect")
		fx.wybuch(26, p, 6, Color(3, 2.2, 0.7), {"zycie": 0.4, "s0": 0.07, "st": 3.0, "g": 6.0})
		fx.swiatlo(p, 7, Color(6, 4.2, 1.4), 0.3)
		slow = 0.09
		wstrzas(0.3)
		P.rage = minf(100, P.rage + 18 * D.rage)
		P.gT = 0.0
		if e:
			if not e.boss:
				e.stun = maxf(e.stun, 1.6)
				e.st = "chase"
			rani(e, randf_range(D.lo, D.hi) * 0.6, {"kb": 5, "x": px, "z": pz})
		if o:
			o.ref = true
			var t := atan2(o.e.x - o.x, o.e.z - o.z) if o.e and o.e.st != "dead" else kier
			var v := Vector2(o.vx, o.vz).length() * 1.5
			o.vx = sin(t) * v
			o.vz = cos(t) * v
			o.zycie = 3.0
		if ma("wall"):
			fx.pierscien(px, pz, 4.2, Color(2.2, 1.2, 0.3))
			for q: Wrog in foes:
				if q != e and q.st != "dead" and Vector2(q.x - px, q.z - pz).length() < 3.6 + q.r:
					rani(q, randf_range(D.lo, D.hi) * 1.2, {"kb": 7, "x": px, "z": pz, "big": 1})
		return 0.0
	P.sh -= d
	Snd.play("clang")
	fx.wybuch(12, p, 6, Color(2, 1.4, 0.6), {"zycie": 0.4, "s0": 0.07, "st": 3.0, "g": 6.0})
	px -= sn * 0.18
	pz -= cs * 0.18
	wstrzas(0.18)
	P.rage = minf(100, P.rage + 3)
	if P.sh <= 0:
		P.sh = 0.0
		P.shB = 4.0
		P.guard = false
		napis(px, 2.8, pz, "Garda przełamana", Color("ff7a4a"), 22)
		Snd.play("break")
		wstrzas(0.5)
		return 0.5
	napis(px, 2.6, pz, "Blok", Color("c9d3dc"), 17)
	return 0.0


func _cios() -> void:
	if HERO == "elf":
		_wypusc()
		return
	var k: String = P.k
	var s: Dictionary = P.s
	var sn := sin(P.a)
	var cs := cos(P.a)
	var lv: float = 1 + (H.sk[k] - 1) * 0.18
	P.done = true
	var n := 0
	var mr := (0.0 if HERO == "orc" else -0.35) if HC.get("mir", false) or HERO == "orc" else 0.35
	var ix := px + sn * 1.7 + cs * mr
	var iz := pz + cs * 1.7 - sn * mr
	var R0: float = {"light": 2.5, "heavy": 2.7, "crit": 4.1}[k]
	var lek := k == "light"
	var cx := px if lek else ix
	var cz := pz if lek else iz
	for e: Wrog in foes.duplicate():
		if e.st == "dead":
			continue
		var d := Vector2(e.x - cx, e.z - cz).length() - e.r
		if d > R0:
			continue
		if lek and absf(angle_difference(P.a, atan2(e.x - px, e.z - pz))) > 1.15 and d > 0.5:
			continue
		n += 1
		rani(e, randf_range(D.lo, D.hi) * s.mul * lv * (1.6 if HERO == "pal" and k == "crit" and e.b.has("bone") else 1.0), {"kb": {"light": 2.2, "heavy": 7, "crit": 9}[k], "stun": {"light": 0.0, "heavy": 0.45, "crit": 1.5}[k], "x": cx, "z": cz, "big": 0 if lek else 1, "leech": 1})
	uderz_rzeczy(cx, cz, R0, P.a if lek else null)
	if lek:
		if (HERO == "dem" or HERO == "orc") and ma("wall"):
			P.cut3 = (P.cut3 + 1) % 3
			if P.cut3 == 0:
				fx.pierscien(px, pz, 4, Color(2.4, 0.4, 0.08))
				Snd.play("fire" if HERO == "dem" else "boom")
				for e: Wrog in foes.duplicate():
					if e.st != "dead" and Vector2(e.x - px, e.z - pz).length() < 3.5 + e.r:
						rani(e, randf_range(D.lo, D.hi) * 0.8, {"kb": 4, "x": px, "z": pz, "big": 1})
		if n:
			P.rage = minf(100, P.rage + (8 + n * 2) * D.rage * (2 if ma("fury") else 1))
			slow = 0.045
			wstrzas(0.12)
		return
	var c := k == "crit"
	wstrzas(0.75 if c else 0.42)
	slow = 0.11 if c else 0.07
	Snd.play("boom")
	if HERO != "pal":
		fx.swiatlo(Vector3(ix, 1, iz), 12 if c else 8, Color(7, 2.3, 0.5) if c else Color(4.5, 1.7, 0.45), 0.55 if c else 0.35)
		fx.slad(ix, iz, 2.0 if c else 1.2, Color(0.9, 0.17, 0.02), 0.7, 4, 1.6, 1)
	fx.slad(ix, iz, 2.4 if c else 1.6, Color(0.004, 0.003, 0.003), 0.85, 4, 25)
	fx.kurz(ix, iz, 26 if c else 14)
	if c and HERO != "pal":
		fx.pierscien(ix, iz, 5, Color(1, 0.34, 0.08))
		fx.wybuch(36, Vector3(ix, 0.3, iz), 9, Color(3, 1.1, 0.25), {"g": 12.0, "zycie": 0.8, "s0": 0.09, "st": 3.0})
	if HERO == "pal":
		_swiete(ix, iz, c, lv)
	if HERO == "dem":
		_piekielne(ix, iz, c, lv)
	if k == "heavy" and ma("burn") and HERO != "dem":
		fires.append({"x": ix, "z": iz, "r": 2.2, "t": 0.0, "zycie": 4.0, "dmg": (D.lo + D.hi) / 2 * D.dm * 0.5, "tk": 0.0})
	if c and ma("echo") and HERO != "dem":
		pozniej(0.35, func():
			fx.pierscien(ix, iz, 5, Color(2.2, 0.5, 0.2))
			Snd.play("boom")
			wstrzas(0.5)
			fx.swiatlo(Vector3(ix, 1, iz), 10, Color(9, 2, 0.6), 0.4)
			fx.kurz(ix, iz, 16)
			for e: Wrog in foes.duplicate():
				if e.st != "dead" and Vector2(e.x - ix, e.z - iz).length() < 4.4 + e.r:
					rani(e, randf_range(D.lo, D.hi) * 2.2 * lv, {"kb": 5, "x": ix, "z": iz, "big": 1}))


func _swiete(x: float, z: float, duze: bool, lv: float) -> void:
	Snd.play("holy")
	if not duze:
		fires.append({"x": x, "z": z, "r": 2.4, "t": 0.0, "zycie": 4.0, "dmg": (D.lo + D.hi) / 2 * D.dm * 0.22 * lv, "tk": 0.3, "holy": 1})
		fx.pierscien(x, z, 3, Color(0.9, 0.65, 0.25))
		fx.swiatlo(Vector3(x, 1, z), 7, Color(2.6, 1.9, 0.9), 0.35)
		fx.slad(x, z, 2.4, Color(0.8, 0.55, 0.18), 0.7, 8, 4.5, 1)
		return
	fx.pierscien(x, z, 5.6, Color(1, 0.75, 0.3))
	fx.swiatlo(Vector3(x, 2.4, z), 13, Color(3.6, 2.8, 1.5), 0.7)
	fx.slad(x, z, 3.6, Color(0.9, 0.65, 0.25), 0.7, 8, 3.2, 1)
	for i in 34:
		var a := randf() * TAU
		var r := sqrt(randf()) * 1.5
		fx.dodaj(Vector3(x + cos(a) * r, randf_range(0.2, 4), z + sin(a) * r), Color(1.3, 1, 0.48), {"v": Vector3(0, randf_range(5, 12), 0), "zycie": randf_range(0.35, 0.8), "s0": randf_range(0.08, 0.18), "st": randf_range(7, 13), "a": 0.55})


func _erupcja(X: float, Z: float, r: float, m: float, lv: float, o := {}) -> void:
	Snd.play("fire")
	fx.swiatlo(Vector3(X, 1.2, Z), r * 3.2, Color(7, 1.7, 0.3), 0.4)
	fx.slad(X, Z, r * 0.95, Color(0.8, 0.12, 0.02), 0.7, 4, 1.5, 1)
	for i in 12:
		var a := randf() * TAU
		var q := sqrt(randf()) * r * 0.8
		fx.dodaj(Vector3(X + cos(a) * q, randf_range(0.1, 0.5), Z + sin(a) * q), Color(2.8, randf_range(0.5, 1), 0.12), {"v": Vector3(0, randf_range(3, 7.5), 0), "zycie": randf_range(0.3, 0.7), "s0": randf_range(0.14, 0.34), "s1": 0.04, "st": randf_range(1.4, 2.6), "a": 0.8})
	for e: Wrog in foes.duplicate():
		if e.st != "dead" and Vector2(e.x - X, e.z - Z).length() < r + e.r:
			rani(e, (D.lo + D.hi) / 2 * m * lv, {"kb": o.get("kb", 3), "x": o.get("x", X), "z": o.get("z", Z), "big": 1})


func _piekielne(x: float, z: float, duze: bool, lv: float) -> void:
	if not duze:
		var s := sin(P.a)
		var c := cos(P.a)
		var x0 := px
		var z0 := pz
		var dm: float = (D.lo + D.hi) / 2 * D.dm * 0.3 * lv
		var zyc := 6.0 if ma("burn") else 2.0
		for i in 4:
			pozniej(0.07 + i * 0.09, func():
				var d := 3 + i * 1.45
				var X := x0 + s * d
				var Z := z0 + c * d
				if L.los(x0, z0, X, Z):
					_erupcja(X, Z, 1.25, 0.8, lv, {"x": x0, "z": z0})
					fires.append({"x": X, "z": Z, "r": 1.3, "t": 0.0, "zycie": zyc, "dmg": dm, "tk": 0.3}))
		return
	for e: Wrog in foes:
		if e.st != "dead" and not e.boss:
			var d := Vector2(e.x - x, e.z - z).length()
			if d > 1.2 and d < 6.5:
				e.kx = (x - e.x) * 3.2
				e.kz = (z - e.z) * 3.2
	var fala := func(m: float) -> void:
		fx.pierscien(x, z, 6, Color(2.4, 0.25, 0.06))
		Snd.play("boom")
		wstrzas(0.55)
		_erupcja(x, z, 4.3, m, lv, {"kb": 8})
		for i in 10:
			var a := i / 10.0 * TAU
			fx.wybuch(5, Vector3(x + cos(a) * 3.2, 0.3, z + sin(a) * 3.2), 3, Color(2.6, 0.6, 0.1), {"g": -4.0, "zycie": 0.7, "s0": 0.16})
	pozniej(0.45, fala.bind(1.5))
	if ma("echo"):
		pozniej(0.95, fala.bind(1.5))


# ---------- łuk ----------
func _wypusc() -> void:
	var k: String = P.k
	var s := float(HC.sc)
	var sn := sin(P.a)
	var cs := cos(P.a)
	P.done = true
	var lx := -0.22 * s
	var lz := 0.85 * s
	var g: Wrog = P.aim if P.aim and P.aim.st != "dead" else null
	var o := {"k": k, "x": px + cs * lx + sn * lz, "y": 2.55 * s, "z": pz - sn * lx + cs * lz, "a": P.a, "d": 0.0, "hit": [], "tgt": g, "lv": 1 + (H.sk[k] - 1) * 0.18, "w": 0}
	if g:
		o.a = atan2(g.x - o.x, g.z - o.z)
	_strzala(o)
	if k == "light" and ma("wall"):
		for q in [-0.22, 0.22]:
			var o2: Dictionary = o.duplicate()
			o2.a = o.a + q
			o2.hit = []
			o2.tgt = null
			o2.lv = o.lv * 0.5
			_strzala(o2)
	var c: Color = AR[k].c
	fx.swiatlo(Vector3(o.x, 1.5, o.z), 4 if k == "light" else 7, c * 1.5, 0.2)
	fx.wybuch(4 if k == "light" else 12, Vector3(o.x, o.y, o.z), 3, c, {"zycie": 0.3, "s0": 0.07})
	if k != "light":
		wstrzas(0.25)
		px -= sn * 0.25
		pz -= cs * 0.25


func _strzala(o: Dictionary) -> void:
	var n := MeshInstance3D.new()
	var m := CylinderMesh.new()
	m.top_radius = 0.004
	m.bottom_radius = 0.022 if o.k == "light" else 0.034
	m.height = 0.95
	m.radial_segments = 6
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.albedo_color = AR[o.k].c
	m.material = mt
	n.mesh = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	o["n"] = n
	arrows.append(o)


func _trafienie(o: Dictionary, x: float, z: float) -> void:
	var c: Color = AR[o.k].c
	fx.swiatlo(Vector3(x, 1.3, z), 4 if o.k == "light" else 7, c * 1.6, 0.25)
	fx.wybuch(8 if o.k == "light" else 18, Vector3(x, o.y, z), 5, c, {"zycie": 0.35, "s0": 0.07, "st": 3.0})
	fx.dodaj(Vector3(x, o.y, z), c, {"s0": 0.15, "s1": 0.7 if o.k == "light" else 1.2, "zycie": 0.22, "k": 2})


func _ksiezyc(x: float, z: float, m: float, lv: float) -> void:
	fx.pierscien(x, z, 4.6, Color(0.7, 0.18, 1.2))
	Snd.play("boom")
	wstrzas(0.6)
	slow = 0.07
	fx.swiatlo(Vector3(x, 1.2, z), 12, Color(4.5, 1.4, 8), 0.55)
	fx.wybuch(40, Vector3(x, 0.8, z), 8, Color(1.6, 0.6, 2.8), {"zycie": 0.8, "s0": 0.1, "dr": 1.5, "st": 2.6})
	fx.slad(x, z, 2.2, Color(0.35, 0.08, 0.7), 0.7, 4, 1.8, 1)
	fx.kurz(x, z, 14)
	uderz_rzeczy(x, z, 3.4, null)
	for e: Wrog in foes.duplicate():
		if e.st != "dead" and Vector2(e.x - x, e.z - z).length() < 3.9 + e.r:
			rani(e, randf_range(D.lo, D.hi) * m * lv, {"kb": 7, "stun": 1.4, "x": x, "z": z, "big": 1, "leech": 1})


func _strzaly(dt: float) -> void:
	for i in range(arrows.size() - 1, -1, -1):
		var o: Dictionary = arrows[i]
		var A: Dictionary = AR[o.k]
		var n := maxi(1, ceili(A.sp * dt / 0.35))
		var h := dt / n
		var kon := false
		for j in n:
			if A.home > 0 and o.tgt and o.tgt.st != "dead":
				var q := angle_difference(o.a, atan2(o.tgt.x - o.x, o.tgt.z - o.z))
				if absf(q) < 1.2:
					o.a += clampf(q, -A.home * h, A.home * h)
			o.x += sin(o.a) * A.sp * h
			o.z += cos(o.a) * A.sp * h
			o.d += A.sp * h
			uderz_rzeczy(o.x, o.z, 0.25, null)
			for e: Wrog in foes.duplicate():
				if e.st == "dead" or e.rise > 0.6 or e.gh > 0 or e in o.hit or Vector2(e.x - o.x, e.z - o.z).length() > e.r + 0.36:
					continue
				o.hit.append(e)
				var bx: float = o.x - sin(o.a)
				var bz: float = o.z - cos(o.a)
				_trafienie(o, o.x, o.z)
				if o.k == "light":
					rani(e, randf_range(D.lo, D.hi) * SK.light.mul * o.lv, {"kb": 2, "x": bx, "z": bz, "leech": 1})
					P.rage = minf(100, P.rage + 10 * D.rage * (2 if ma("fury") else 1))
					kon = true
				elif o.k == "heavy":
					rani(e, randf_range(D.lo, D.hi) * SK.heavy.mul * o.lv, {"kb": 5, "stun": 0.35, "x": bx, "z": bz, "big": 1, "leech": 1})
					wstrzas(0.25)
					if o.hit.size() == 1 and ma("burn"):
						fires.append({"x": e.x, "z": e.z, "r": 2.2, "t": 0.0, "zycie": 4.0, "dmg": (D.lo + D.hi) / 2 * D.dm * 0.5, "tk": 0.0})
				else:
					kon = true
				if kon:
					break
			o.w = 0 if L.at(Poziom.fr(o.x), Poziom.fr(o.z)) else o.w + 1
			if not kon and (o.d > A.max or o.w > 2):
				kon = true
				if o.d <= A.max:
					o.x -= sin(o.a) * 0.4
					o.z -= cos(o.a) * 0.4
				if o.k != "crit":
					_trafienie(o, o.x, o.z)
			if kon:
				break
		var p := Vector3(o.x, o.y, o.z)
		if randf() < 0.8:
			fx.dodaj(p, A.c, {"v": Vector3(randf_range(-0.4, 0.4), randf_range(-0.3, 0.6), randf_range(-0.4, 0.4)), "zycie": 0.35, "s0": 0.09 if o.k == "light" else 0.17, "a": 0.8})
		o.n.transform = Transform3D(Basis(Vector3.UP, o.a) * Basis(Vector3.RIGHT, PI / 2), p - Vector3(sin(o.a), 0, cos(o.a)) * 0.4)
		if kon:
			o.n.queue_free()
			arrows.remove_at(i)
			if o.k == "crit":
				var X: float = o.x
				var Z: float = o.z
				var lv: float = o.lv
				_ksiezyc(X, Z, SK.crit.mul, lv)
				if ma("echo"):
					pozniej(0.4, func(): _ksiezyc(X, Z, 2.0, lv))


# ---------- obrażenia ----------
func rani(e: Wrog, baza: float, o := {}) -> void:
	if e.st == "dead" or e.rise > 0.6 or e.gh > 0 or e.niet > 0:
		return
	var raw: bool = o.has("raw")
	var d: float = baza * (1.0 if raw else D.dm) * (1.25 + H.sk.roar * 0.05 if P.buff.get("roar", 0.0) > 0 else 1.0) * (1.5 if P.buff.get("blood", 0.0) > 0 else 1.0)
	var cr: bool = not raw and randf() * 100 < D.crit
	if cr:
		d *= D.cdm
	var ek: String = e.elite.get("k", "") if e.elite else ""
	if ek == "stone":
		d *= 0.75
	if e.b.has("tarcza") and not raw:
		d *= e.tarcza(o)
	if e.st == "idle":
		alarm(e)
	e.hp -= d
	e.fl = 1.0
	if ma("exec") and not e.boss and e.hp > 0 and e.hp < e.maks * 0.18:
		e.hp = 0
	var big: bool = o.get("big", 0) > 0
	napis(e.x + randf_range(-0.3, 0.3), 1.9 * e.sc + 0.3, e.z, str(roundi(d)), Color("ffb02e") if cr else (Color("ff8a50") if raw else Color("f2ead8")), 30 if cr else (24 if big else 19))
	var bone: bool = e.b.has("bone")
	if raw:
		Snd.sfx("kosc" if bone else "cialo", 0.3)
	else:
		if cr:
			Snd.sfx("crit", 0.95)
		else:
			Snd.sfx({"elf": "strzala", "orc": "topor"}.get(HERO, "miecz"), 1.0 if big else 0.85)
		if bone:
			Snd.sfx("kosc", 0.6)
	P.combat = 5.0
	if o.has("leech") and D.leech > 0:
		lecz(d * D.leech, true)
	if HERO == "dem" and P.buff.get("roar", 0.0) > 0:
		lecz(d * 0.07, true)
	var ox: float = o.get("x", px)
	var oz: float = o.get("z", pz)
	var a := atan2(e.x - ox, e.z - oz)
	var blok: bool = o.has("blok")
	if o.has("x"):
		var kb: float = o.get("kb", 0) * (0.08 if e.boss else (0.15 if blok else (0.35 if e.k == "brute" else float(e.b.get("kb", 1)))))
		e.kx = sin(a) * kb
		e.kz = cos(a) * kb
	if not e.boss and not blok:
		e.stun = maxf(e.stun, float(o.get("stun", 0)) * (0.5 if e.k == "brute" else 1.0))
		if e.k != "brute" or big:
			e.hit = 0.22
			if e.st == "atk" and not e.adone and (big or randf() < 0.45):
				e.st = "chase"
				e.cd = 0.5
	if bone:
		fx.wybuch(7, Vector3(e.x, 1.1 * e.sc, e.z), 4, Color(0.4, 0.36, 0.26), {"add": 0, "g": 13.0, "zycie": 0.7, "s0": 0.07, "s1": 0.05})
		fx.wybuch(5, Vector3(e.x, 1.2, e.z), 6, Color(2.5, 1.4, 0.5), {"g": 8.0, "zycie": 0.3, "s0": 0.05, "st": 3.0})
	else:
		fx.krew(Vector3(e.x, 1.1 * e.sc, e.z), 18 if big else 10, Dane.kol(Dane.D.BLOOD.get(e.k, [0.28, 0.008, 0.005])))
	if e.hp <= 0:
		zabij(e, a, big or cr)


func zabij(e: Wrog, a: float, big: bool) -> void:
	if e.st == "dead":
		return
	e.st = "dead"
	e.dt_ = 0.0
	H.kills += 1
	var bone: bool = e.b.has("bone")
	if e.b.has("gob") or e.b.has("wolf"):
		var q := (5.0 if big else 2.4) * 1.5
		if big:
			e.pcha = Vector2(sin(a), cos(a)) * q
	elif e.k != "king" and e.k != "krolp" and (big or bone):
		e.fig.rozsyp(sin(a), cos(a), 5.0 if big else 2.4)
	if not bone and not e.boss and e.k != "golem" and e.k != "widmo":
		Snd.sfx("kill", 0.4)
	var sm = Dane.D.SMK.get(e.k, [e.k, 1])
	var gk: String = sm[0] if "_" in sm[0] else "sm_" + sm[0]
	Snd.sfx(gk, 1.05 if e.boss else (0.85 if e.elite else 0.72), 0, float(sm[1]) * (0.72 if e.boss and not e.k in ["king", "pan", "krolp"] else (0.86 if e.elite else 1.0)))
	if not bone:
		fx.krew(Vector3(e.x, 0.8, e.z), 24, Dane.kol(Dane.D.BLOOD.get(e.k, [0.28, 0.008, 0.005])))
	fx.wybuch(8, Vector3(e.x, 1, e.z), 0.6, Color(0.25, 0.5, 0.9), {"v": Vector3(0, 1.4, 0), "zycie": 1.4, "s0": 0.13, "g": -1.2, "a": 0.6})
	if not e.minion and not e.boss and not e.b.has("wolf") and not e.b.has("gob"):
		L.groby.append({"x": e.x, "z": e.z, "t": L.czas})
		if L.groby.size() > 14:
			L.groby.pop_front()
	if e.k == "rozd" and not e.self_:
		strefa({"x": e.x, "z": e.z, "r": 2.4, "d": 0.8, "c": Wrog.TRU, "mark": 1})
		pozniej(0.8, func(): wybuch_jadu(e, 1, 2.4))
	if e.k == "krolp":
		for s in L.sieci:
			s.zycie = minf(s.zycie, s.t + 1)
		pozniej(1.02, func():
			wstrzas(0.7)
			Snd.play("boom")
			fx.kurz(e.x, e.z, 14))
	if e.k == "nekro":
		for o: Wrog in foes.duplicate():
			if o.pan == e and o.st != "dead":
				o.hp = 0
				zabij(o, randf() * TAU, true)
	_pd(e.xp * (0.6 if e.self_ else 1.0))
	if e.elite and e.elite.get("k", "") == "fire":
		strefa({"x": e.x, "z": e.z, "r": 2.4, "d": 0.9, "dmg": e.dmg * 1.3, "c": Color(2.4, 0.6, 0.08)})
	if ma("nova") and randf() < 0.3:
		pozniej(0.12, func():
			fx.pierscien(e.x, e.z, 3, Color(2, 0.4, 0.1))
			Snd.play("boom")
			for o: Wrog in foes.duplicate():
				if o != e and o.st != "dead" and Vector2(o.x - e.x, o.z - e.z).length() < 3:
					rani(o, randf_range(D.lo, D.hi) * 1.2, {"kb": 4, "x": e.x, "z": e.z, "big": 1}))
	var il := maxi(1, roundi(e.ml * 0.55 + H.lvl * 0.45))
	var zl := func(n: float) -> void: wypadnij("gold", e.x, e.z, {"n_": roundi(n * (1 + e.ml * 0.28) * D.gold)})
	if e.boss:
		_padl_straznik(e, il, zl)
	elif e.elite:
		zl.call(12.0)
		zl.call(8.0)
		wypadnij("item", e.x, e.z, {"it": Rzeczy.zrob(H, il, 1)})
		if randf() < 0.4:
			wypadnij("item", e.x, e.z, {"it": Rzeczy.zrob(H, il)})
		if randf() < 0.3:
			wypadnij("pot", e.x, e.z, {})
	elif not e.minion:
		if randf() < 0.42:
			zl.call(randf_range(3, 8))
		if randf() < 0.13:
			wypadnij("item", e.x, e.z, {"it": Rzeczy.zrob(H, il)})
		if randf() < 0.045:
			wypadnij("pot", e.x, e.z, {})


func _padl_straznik(e: Wrog, il: int, zl: Callable) -> void:
	slow = 0.5
	wstrzas(1)
	for i in 8:
		zl.call(randf_range(10, 22))
	wypadnij("item", e.x, e.z, {"it": Rzeczy.zrob(H, il + 1, 3 if e.k == "king" else 2)})
	wypadnij("item", e.x, e.z, {"it": Rzeczy.zrob(H, il + 1, 1)})
	wypadnij("item", e.x, e.z, {"it": Rzeczy.zrob(H, il, 1)})
	wypadnij("pot", e.x, e.z, {})
	for o: Wrog in foes.duplicate():
		if o != e and o.st != "dead" and o.minion:
			o.hp = 0
			zabij(o, 0, true)
	L.portal.on = true
	L.portal.t = 0.0
	var loc: Dictionary = L.loc
	var pw: bool = e.k == "pan" and not H.get("won2", false)
	var kw: bool = e.k == "king" and not H.won
	if pw:
		H.won2 = true
	if kw:
		H.won = true
	pozniej(1.2, func():
		Snd.play("portal")
		if kw or pw:
			pozniej(2.0, func(): ui.zwyciestwo(pw))
		elif Rzeczy.ostatnie(loc):
			baner(Dane.D.DUN[loc.d].n + " oczyszczone", "Krąg prowadzi na powierzchnię.")
		else:
			baner("Zejście otwarte", "Krąg w komnacie strażnika prowadzi głębiej."))
	if int(loc.f) == Rzeczy.pieter(loc.d):
		H.done[loc.d] = 1
	Rzeczy.zapisz(H)


func uderz_rzeczy(x: float, z: float, r: float, kier) -> void:
	for i in range(L.props.size() - 1, -1, -1):
		var p: Dictionary = L.props[i]
		if p.hp <= 0 or p.k == "chest":
			continue
		if absf(p.x - x) > r + 0.3 or Vector2(p.x - x, p.z - z).length() > r + 0.3:
			continue
		if kier != null and absf(angle_difference(kier, atan2(p.x - px, p.z - pz))) > 1.2:
			continue
		p.hp = 0
		Snd.sfx("urna" if p.k == "urn" else "break", 0.95)
		fx.wybuch(16, Vector3(p.x, 0.5, p.z), 4, Color(0.2, 0.12, 0.08) if p.k == "urn" else Color(0.13, 0.075, 0.04), {"add": 0, "g": 13.0, "zycie": 0.9, "s0": 0.1, "s1": 0.08})
		fx.kurz(p.x, p.z, 4)
		if p.get("w"):
			p.w.queue_free()
			p.w = null
		if p.get("s"):
			L.unsolid(p.s)
		L.props.remove_at(i)
		var q := randf()
		if q < 0.4:
			wypadnij("gold", p.x, p.z, {"n_": roundi(randf_range(3, 9) * (1 + L.depth * 0.5) * D.gold)})
		elif q < 0.47:
			wypadnij("pot", p.x, p.z, {})
		elif q < 0.56:
			wypadnij("item", p.x, p.z, {"it": Rzeczy.zrob(H, H.lvl)})


func ranny(d: float, e: Wrog, o = null) -> void:
	if P.inv > 0 or P.st == "dead" or tryb != "gra":
		return
	d *= _blok(d, e, o)
	if d <= 0:
		return
	d *= (1 - D.red) * (0.5 if P.buff.get("bone", 0.0) > 0 else 1.0) * (0.6 if HERO == "pal" and P.buff.get("roar", 0.0) > 0 else 1.0) * randf_range(0.85, 1.15)
	if (e and e.boss) or (o and o.e and o.e.boss):
		d = minf(d, D.hp * 0.42)
	P.hp -= d
	bol = minf(1, bol + 0.25 + d / D.hp * 1.6)
	P.combat = 5.0
	wstrzas(0.16 + d / D.hp)
	if HERO == "elf":
		Snd.sfx("elf_hit", 0.8, 0, 1.1)
	else:
		Snd.play("hurt")
	napis(px, 2.5, pz, "-%d" % roundi(d), Color("ff4a3a"), 20)
	fx.krew(Vector3(px, 1.3, pz), 8, Dane.kol(HC.blood))
	P.rage = minf(100, P.rage + 3)
	P.fl = 1.0
	if e:
		if ma("thorn"):
			rani(e, randf_range(D.lo, D.hi) * 0.6, {})
		if e.b.has("furia"):
			P.rage = maxf(0, P.rage - e.b.furia)
		var ek: String = e.elite.get("k", "") if e.elite else ""
		if e.b.has("jad") or ek == "jad":
			otruj(e.dmg * 0.11)
		if ek == "mroz":
			if P.slow <= 0:
				napis(px, 2.9, pz, "Zmarznięcie", Color("9fd8f0"), 18)
			P.slow = 2.2
		if ek == "vamp":
			e.hp = minf(e.maks, e.hp + e.maks * 0.06)
	if P.hp <= 0:
		P.hp = 0.0
		P.st = "dead"
		fig.graj("Death", 1, 0.1, false)
		if HERO == "elf":
			Snd.sfx("elf_death", 0.9)
		else:
			Snd.play("die")
		slow = 0.6
		H.gold = floori(H.gold * 0.9)
		Rzeczy.zapisz(H)
		get_tree().create_timer(2.1).timeout.connect(func():
			if tryb == "gra" and P.st == "dead":
				ui.pokaz("smierc"))
	elif d > D.hp * 0.14 and P.st != "atk" and P.st != "dash":
		P.st = "hit"
		P.at = 0.0
		fig.klip = ""
		fig.graj("Hit", 1.8, 0.06, false)


func otruj(d: float) -> void:
	if P.st == "dead":
		return
	if P.psn == null:
		napis(px, 2.9, pz, "Trucizna", Color("a8d84a"), 18)
	P.psn = {"t": 3.2, "d": d, "k": 0.4}


func wybuch_jadu(e: Wrog, m: float, r: float) -> void:
	Snd.play("boom")
	Snd.sfx("pek")
	wstrzas(0.45)
	fx.pierscien(e.x, e.z, r * 1.5, Wrog.TRU)
	fx.swiatlo(Vector3(e.x, 1, e.z), 8, Wrog.TRU * 3, 0.4)
	fx.wybuch(34, Vector3(e.x, 0.8, e.z), 7, Color(0.3, 0.55, 0.06), {"add": 0, "g": 11.0, "zycie": 0.9, "s0": 0.13, "s1": 0.07})
	fx.slad(e.x, e.z, r * 0.8, Color(0.06, 0.1, 0.01), 0.85, 4, 20)
	if Vector2(px - e.x, pz - e.z).length() < r + 0.2:
		var h: float = P.hp
		ranny(e.dmg * m, null, null)
		if P.hp < h:
			otruj(e.dmg * 0.15)
	for o: Wrog in foes.duplicate():
		if o != e and o.st != "dead" and not o.boss and Vector2(o.x - e.x, o.z - e.z).length() < r:
			rani(o, e.dmg * 1.5, {"raw": 1})


func siec(x: float, z: float, r: float, zycie: float) -> void:
	if not L.at(Poziom.fr(x), Poziom.fr(z)):
		return
	L.sieci.append({"x": x, "z": z, "r": r, "zycie": zycie, "t": 0.0, "a": randf() * TAU})
	if L.sieci.size() > 12:
		L.sieci.pop_front()


func lecz(n: float, cicho := false) -> void:
	var b: float = P.hp
	P.hp = minf(D.hp, P.hp + n)
	if not cicho and P.hp - b > 1:
		napis(px, 2.7, pz, "+%d" % roundi(P.hp - b), Color("8fd36a"), 20)


func mikstura() -> void:
	if P.st == "dead" or P.cd.get("pot", 0.0) > 0 or tryb != "gra" or pauza:
		return
	if H.pot <= 0 or P.hp >= D.hp:
		Snd.play("no")
		return
	H.pot -= 1
	P.cd.pot = 1.2
	lecz(D.hp * 0.45)
	Snd.play("potion")
	fx.wybuch(22, Vector3(px, 0.8, pz), 1.6, Color(1.8, 0.12, 0.1), {"g": -2.5, "zycie": 1.0, "s0": 0.12})
	fx.swiatlo(Vector3(px, 1.5, pz), 6, Color(4, 0.4, 0.3), 0.5)


func _pd(n: float) -> void:
	H.xp += roundi(n)
	while H.xp >= Rzeczy.need(int(H.lvl)):
		H.xp -= Rzeczy.need(int(H.lvl))
		H.lvl += 1
		H.pts += 4
		H.tp += 1
		licz()
		P.hp = D.hp
		P.rage = 100.0
		Snd.play("lvl")
		baner("Poziom %d" % H.lvl, "Zyskujesz 4 punkty cech i punkt umiejętności.")
		fx.pierscien(px, pz, 5, Color(2.4, 1.6, 0.4))
		fx.swiatlo(Vector3(px, 2, pz), 13, Color(9, 6, 1.8), 1.3)
		fx.wybuch(60, Vector3(px, 0.2, pz), 3, Color(2.4, 1.6, 0.4), {"g": -5.0, "zycie": 1.4, "s0": 0.1, "st": 3.0})
		Rzeczy.zapisz(H)


# ---------- łupy ----------
func wypadnij(k: String, x: float, z: float, o: Dictionary) -> void:
	var a := randf() * TAU
	var d := {"k": k, "x": x, "y": 0.8, "z": z, "vy": randf_range(3, 5), "vx": cos(a) * randf_range(0.6, 2), "vz": sin(a) * randf_range(0.6, 2), "t": 0.0, "sn": false, "n": null, "f": randf() * TAU}
	d.merge(o)
	var m = null
	if k == "item":
		m = Dane.przed.get(Rzeczy.klucz(HERO, d.it))
		if m == null: # własna broń bohatera z jego modelu: na ziemi wygląda jak zwykła
			m = Dane.przed.get(Rzeczy.rodzaj(HERO, d.it.s) + "10")
	elif k == "pot":
		m = Dane.przed.get("pot")
	if m:
		var n := MeshInstance3D.new()
		n.mesh = m.m
		n.material_override = Dane.mat_kosci if String(Rzeczy.rodzaj(HERO, "axe")) == "bow" and k == "item" and d.it.s == "axe" else Dane.mat_bez
		if k == "item" and d.it.r:
			n.set_instance_shader_parameter("i_zar", Dane.v3(Dane.D.RAR[int(d.it.r)].g) * 0.16)
		add_child(n)
		d.n = n
		d["m"] = m
	drops.append(d)
	if k == "item" and int(d.it.r) == 3:
		pozniej(0.4, func():
			Snd.play("legend")
			fx.swiatlo(Vector3(d.x, 1, d.z), 10, Color(9, 3, 0.4), 1.2)
			wstrzas(0.3))


func _dzwiek_lupu(d: Dictionary) -> String:
	if d.k == "gold":
		return "spadl_zloto"
	if d.k == "pot":
		return "spadl_szklo"
	var el := HERO == "elf"
	return {"axe": "spadl_drewno" if el else "spadl_metal", "off": "spadl_drewno" if el else ("spadl_pierscien" if HERO == "dem" else "spadl_metal"), "helm": "spadl_metal", "armor": "spadl_zbroja", "boots": "spadl_zbroja"}.get(d.it.s, "spadl_pierscien")


func _wez(d: Dictionary) -> bool:
	if d.k == "gold":
		H.gold += d.n_ if d.has("n_") else 0
		napis(px, 2.4, pz, "+%d" % d.n_, Color("e8c25a"), 16)
		Snd.play("gold")
		return true
	if d.k == "pot":
		if H.pot >= 9:
			return false
		H.pot += 1
		Snd.play("item")
		return true
	if H.inv.size() >= 24:
		if czas - P.get("fullT", -9.0) > 4:
			P.fullT = czas
			hud.powiedz("Torba jest pełna. Rozbij coś na złoto.")
		return false
	H.inv.append(d.it)
	Snd.play("item")
	hud.powiedz(d.it.n, Color(Dane.D.RAR[int(d.it.r)].c))
	hud.nowe = true
	Rzeczy.zapisz(H)
	return true


func alarm(e: Wrog) -> void:
	e.st = "chase"
	if Snd.bank.has("gl_" + e.k):
		Snd.sfx("gl_" + e.k, 0.9)
	if e.k == "pan":
		Snd.play("roar")
	if e.k == "ogar":
		Snd.sfx("wilk", 0.7, 0, 0.62)
	if e.b.has("gob"):
		Snd.sfx("goblin", 0.55, 0, 0.78 if e.k == "gobw" else 1.0)
	if e.b.has("wolf"):
		if e.k == "wilka":
			e.zacznij("howl", 1.9, 0.3, func(): pass)
			Snd.sfx("wilk_wycie", 0.8, 0, 0.86)
			baner(e.n, "Matka watahy")
			for o: Wrog in foes:
				if o.b.has("wolf") and o.st == "idle" and Vector2(o.x - e.x, o.z - e.z).length() < 9:
					o.st = "chase"
		elif czas - wycie > 14:
			wycie = czas
			Snd.sfx("wilk_wycie", 0.4)
		else:
			Snd.sfx("wilk", 0.5)
	for o: Wrog in foes:
		if o.st == "idle" and Vector2(o.x - e.x, o.z - e.z).length() < 5:
			o.st = "chase"
	if e.boss and not e.seen:
		e.seen = true
		Snd.play("boss")
		wstrzas(0.6)
		baner(e.n, "Strażnik · " + Rzeczy.miejsce(L.loc))


# ---------- bohater ----------
func _ruch(): # kierunek w świecie albo null
	var v := ster
	if v == Vector2.ZERO:
		v = Vector2(Input.get_axis("ui_left", "ui_right"), Input.get_axis("ui_up", "ui_down"))
	var l := v.length()
	if l < 0.18:
		return null
	var u := v / l
	return Vector2(0.7071 * (u.x + u.y), 0.7071 * (-u.x + u.y))


func _bohater(dt: float) -> void:
	for k: String in P.cd:
		P.cd[k] = maxf(0, P.cd[k] - dt)
	for k: String in P.buff:
		P.buff[k] = maxf(0, P.buff[k] - dt)
	P.inv = maxf(0, P.inv - dt)
	P.fl = maxf(0, P.fl - dt * 5)
	P.combat = maxf(0, P.combat - dt)
	if P.buf:
		P.buf[1] -= dt
		if P.buf[1] <= 0:
			P.buf = null
	if P.st == "dead":
		return
	lecz(D.reg * dt * (1.0 if P.combat > 0 else 3.0), true)
	if P.combat <= 0:
		P.rage = maxf(0, P.rage - 3 * dt)
	P.slow = maxf(0, P.slow - dt)
	for i in range(L.sieci.size() - 1, -1, -1):
		var s: Dictionary = L.sieci[i]
		s.t += dt
		if s.t > s.zycie:
			L.sieci.remove_at(i)
		elif s.t > 0.2 and Vector2(px - s.x, pz - s.z).length() < s.r:
			P.slow = maxf(P.slow, 0.25)
	if P.psn:
		P.psn.t -= dt
		P.psn.k -= dt
		if P.psn.k <= 0:
			P.psn.k = 0.5
			var d: float = minf(P.psn.d * (1 - D.red * 0.5), P.hp - 1)
			if d > 0:
				P.hp -= d
				napis(px, 2.4, pz, "-%d" % maxi(1, roundi(d)), Color("a8d84a"), 16)
		if P.psn.t <= 0:
			P.psn = null
	_garda(dt)
	var mv = _ruch()
	var sila: float = minf(1.0, ster.length()) if ster != Vector2.ZERO else 1.0
	if P.st == "atk":
		P.at += dt * P.rate
		if not P.done and P.at < P.s.hit and P.at > P.s.hit * 0.35 and P.lunge > 0:
			var v: float = P.lunge / (P.s.hit * 0.65) * P.rate * dt
			px += sin(P.a) * v
			pz += cos(P.a) * v
		if not P.done and P.at >= P.s.hit:
			_cios()
		if P.at > P.s.free and (P.buf or mv or blok_p):
			P.st = "idle"
		elif P.at >= P.s.dur - 0.03:
			P.st = "idle"
		if P.st == "idle" and P.buf:
			var b: String = P.buf[0]
			P.buf = null
			uzyj(b)
	elif P.st == "dash":
		P.at += dt
		var v := 19 * dt
		px += sin(P.a) * v
		pz += cos(P.a) * v
		fx.dodaj(Vector3(px + randf_range(-0.4, 0.4), randf_range(0.3, 1.8), pz + randf_range(-0.4, 0.4)), Dane.kol(HC.c2), {"v": Vector3(-sin(P.a) * 3, 0, -cos(P.a) * 3), "zycie": 0.35, "s0": 0.16, "st": 4.0})
		if randf() < 0.5:
			fx.kurz(px, pz, 1)
		for e: Wrog in foes.duplicate():
			if e.st != "dead" and not e in P.hity and Vector2(e.x - px, e.z - pz).length() < e.r + 1.1:
				P.hity.append(e)
				rani(e, randf_range(D.lo, D.hi) * SK.dash.mul * (1 + (H.sk.dash - 1) * 0.25) * (2 if ma("dash") else 1), {"kb": 6, "stun": 0.5, "x": px - sin(P.a), "z": pz - cos(P.a), "big": 1})
		uderz_rzeczy(px, pz, 1, null)
		if P.at > 0.3:
			P.st = "idle"
			if P.buf:
				var b: String = P.buf[0]
				P.buf = null
				uzyj(b)
	elif P.st == "hit":
		P.at += dt
		if P.at > 0.3 or mv:
			P.st = "idle"
	if P.st == "idle" and atk:
		uzyj("light")
	if P.st == "idle" and P.guard and not mv:
		var e := cel(6)
		if e:
			P.a += angle_difference(P.a, atan2(e.x - px, e.z - pz)) * minf(1, dt * 10)
	if P.st == "idle":
		var sp := 0.0
		if mv:
			sp = D.mov * (0.62 if P.slow > 0 else 1.0) * (0.42 if P.guard else (0.5 if sila < 0.55 else 1.0))
			P.vr = minf(1, P.vr + dt * 7)
			sp *= lerpf(0.45, 1, P.vr)
			P.a += angle_difference(P.a, atan2(mv.x, mv.y)) * minf(1, dt * 14)
			px += mv.x * sp * dt
			pz += mv.y * sp * dt
		else:
			P.vr = 0.0
		var sc := 1.0
		if P.guard or P.bash > 0.12:
			if sp > 0:
				fig.graj("GuardWalk", sp / 2.35, 0.12)
			else:
				fig.graj("Guard", 1, 0.1)
		elif sp > D.mov * 0.6:
			fig.graj("Run", sp / 5.6, 0.16)
		elif sp > 0:
			fig.graj("Walk", sp / 2.8 * sc, 0.16)
		else:
			fig.graj("Idle", 1, 0.16)
	for i in 2:
		var p := L.collide(Vector2(px, pz), 0.5)
		px = p.x
		pz = p.y
		if i:
			break
		for e: Wrog in foes:
			if e.st != "dead" and P.st != "dash" and e.gh <= 0:
				var dx := px - e.x
				var dz := pz - e.z
				var d := sqrt(dx * dx + dz * dz)
				var m := 0.4 + e.r * 0.9
				if d < m and d > 0.001:
					var f := 1.0 if e.boss or e.k == "brute" else 0.5
					px += dx / d * (m - d) * f
					pz += dz / d * (m - d) * f
					if f < 1:
						e.x -= dx / d * (m - d) * 0.5
						e.z -= dz / d * (m - d) * 0.5
	for i in range(drops.size() - 1, -1, -1):
		var d: Dictionary = drops[i]
		if d.t > 0.55 and Vector2(d.x - px, d.z - pz).length() < (2.6 if d.k == "gold" else 2.0) and _wez(d):
			if d.n is Node:
				d.n.queue_free()
			drops.remove_at(i)
	_czynnosc()


func _kolo(o, r: float) -> bool:
	return Vector2(o.x - px, o.z - pz).length() < r


func _czynnosc() -> void:
	var a = null
	for p in L.props:
		if p.k == "chest" and p.hp > 0 and _kolo(p, 2.3):
			a = {"n": "Otwórz skrzynię", "f": _skrzynia.bind(p)}
	if L.las:
		for s in L.shrines:
			if _kolo(s, 4.0):
				L.shrine = s
	if L.shrine and not L.shrine.used and _kolo(L.shrine, 2.6):
		a = {"n": "Dotknij kapliczki", "f": _kapliczka.bind(L.shrine)}
	if L.npc and _kolo(L.npc, 2.6):
		a = {"n": "Handluj", "f": func(): ui.pokaz("sklep")}
	if L.portal and L.portal.on and L.portal.t > 1 and _kolo(L.portal, 2.2):
		var loc: Dictionary = L.loc
		if Rzeczy.ostatnie(loc):
			a = {"n": "Wróć na powierzchnię", "f": podroz.bind(null)}
		else:
			a = {"n": "Zejdź głębiej", "f": podroz.bind({"d": loc.d, "f": int(loc.f) + 1})}
	if L.exit_ and _kolo(L.exit_, 1.7):
		a = {"n": "Wyjdź na powierzchnię", "f": podroz.bind(null)}
	for g in L.gates:
		if _kolo(g, 2.3):
			if not Rzeczy.otwarte(H, g.id):
				a = {"n": "Zbadaj pieczęć", "f": func():
					Snd.play("no")
					baner("Brama jest zapieczętowana", "Pęknie, gdy zginie Król Kości.")}
			else:
				var f: int = int(H.reach.get(g.id, 1))
				if H.done.get(g.id) and not (g.id == "loch" and f > Rzeczy.pieter("loch")):
					f = 1
				a = {"n": Dane.D.DUN[g.id].go, "f": podroz.bind({"d": g.id, "f": f})}
	ctx = a


func _skrzynia(p: Dictionary) -> void:
	p.hp = 0
	p["open"] = true
	_rzecz_model(p)
	if L.las:
		H.skt = H.time + 600
	Snd.play("chest")
	pozniej(0.25, func():
		fx.swiatlo(Vector3(p.x, 1, p.z), 8, Color(7, 4, 1), 0.8)
		fx.wybuch(30, Vector3(p.x, 0.7, p.z), 4, Color(2.4, 1.4, 0.3), {"g": 7.0, "zycie": 0.9, "s0": 0.08, "st": 2.0})
		var g := randf_range(12, 22) * (1 + L.depth * 0.4)
		for i in 3:
			wypadnij("gold", p.x, p.z, {"n_": roundi(g / 2 * D.gold)})
		wypadnij("item", p.x, p.z, {"it": Rzeczy.zrob(H, int(H.lvl) + 1, 1)})
		if randf() < 0.6:
			wypadnij("item", p.x, p.z, {"it": Rzeczy.zrob(H, H.lvl)})
		wypadnij("pot", p.x, p.z, {}))


func _kapliczka(s: Dictionary) -> void:
	s.used = true
	Snd.play("shrine")
	var t: Array = {"blood": ["Kapliczka Krwi", "+50% obrażeń przez 40 s", Color(3, 0.15, 0.1)], "bone": ["Kapliczka Kości", "Połowa otrzymywanych obrażeń przez 40 s", Color(1.5, 1.4, 1)], "fury": ["Kapliczka Furii", "Umiejętności nie zużywają Furii przez 25 s", Color(3, 1.2, 0.1)]}[s.kind]
	P.buff[s.kind] = 25.0 if s.kind == "fury" else 40.0
	baner(t[0], t[1])
	fx.pierscien(s.x, s.z, 5, t[2])
	fx.swiatlo(Vector3(s.x, 2, s.z), 10, t[2] * 3, 1)
	fx.wybuch(40, Vector3(s.x, 1.5, s.z), 3, t[2], {"g": -3.0, "zycie": 1.3, "s0": 0.12})


func podroz(loc) -> void:
	if fade_do == 0:
		return
	Snd.play("portal")
	fade_do = 0.0
	ctx = null
	get_tree().create_timer(0.7).timeout.connect(func():
		if tryb == "gra":
			wejdz(loc)
			fade_do = 1.0)


# ---------- pętla ----------
func _process(dt: float) -> void:
	if tryb == "wczyt":
		return
	dt = minf(dt, 0.05)
	fade = move_toward(fade, fade_do, dt * 1.7)
	var kr := 0.0 if pauza else dt
	if tryb == "gra" and not pauza:
		_krok(dt)
	elif tryb == "tytul":
		czas += dt
		fx.czas += dt
		_lobby(dt)
	RenderingServer.global_shader_parameter_set("g_czas", fx.czas)
	_rysuj(kr)


func _krok(dt: float) -> void:
	czas += dt
	if slow > 0:
		slow -= dt
		dt *= 0.12
	fx.czas += dt
	H.time += dt
	L.czas += dt
	var teraz := L
	for i in range(later.size() - 1, -1, -1):
		if i >= later.size():
			continue
		later[i][0] -= dt
		if later[i][0] <= 0:
			var f: Callable = later[i][1]
			later.remove_at(i)
			f.call()
			if L != teraz:
				return
	if L.las:
		_kraina(dt)
	_bohater(dt)
	flow_t -= dt
	if flow_t <= 0:
		flow_t = 0.3
		flow = L.bfs(Poziom.fr(px), Poziom.fr(pz), 22)
		if widac():
			L.brudna = true
	var n := 0
	var bs := false
	for e: Wrog in foes:
		if e.st == "chase" or e.st == "atk":
			bs = bs or e.boss
			n += 9 if e.boss else (3 if e.elite else (1 if Vector2(e.x - px, e.z - pz).length() < 13 else 0))
	war_t = clampf(war_t + (-dt * 2 if P.st == "dead" else (dt * 4 if n >= 9 else (dt if n >= 4 else (0.0 if n else -dt * 0.35)))), 0, 2.2)
	if war_t > 1.4 or bs:
		Snd.walka(true, bs)
	elif war_t <= 0:
		Snd.walka(false)
	for e: Wrog in foes.duplicate():
		e.krok(dt)
	for i in range(foes.size() - 1, -1, -1):
		if foes[i].st == "dead" and foes[i].dt_ > 2.6:
			foes[i].fig.queue_free()
			foes.remove_at(i)
	_pociski(dt)
	_strzaly(dt)
	_strefy(dt)
	for d in drops:
		d.t += dt
		if d.y > 0.12 or d.vy > 0:
			d.vy -= 14 * dt
			d.x += d.vx * dt
			d.y += d.vy * dt
			d.z += d.vz * dt
			if d.y < 0.12:
				d.y = 0.12
				if not d.sn:
					d.sn = true
					Snd.sfx(_dzwiek_lupu(d), clampf(1.25 - Vector2(d.x - px, d.z - pz).length() / 14, 0.15, 1))
				d.vy = -d.vy * 0.3 if absf(d.vy) > 2 else 0.0
				d.vx *= 0.4
				d.vz *= 0.4
			var p := L.collide(Vector2(d.x, d.z), 0.3)
			d.x = p.x
			d.z = p.y
	for i in range(nums.size() - 1, -1, -1):
		nums[i].t += dt
		if nums[i].t > 0.95:
			nums.remove_at(i)
	if L.portal and L.portal.on:
		L.portal.t += dt
	bol = maxf(0, bol - dt * 1.6)
	# model bohatera
	var t0 := fig.t
	fig.krok(dt)
	fig.position = Vector3(px, 0, pz)
	fig.rotation.y = P.a
	_kroki(t0)
	_ostrze(t0)
	if npc_f:
		npc_f.krok(dt)
		npc_f.rotation.y = lerp_angle(npc_f.rotation.y, atan2(px - L.npc.x, pz - L.npc.z), minf(1, dt * 4))


func _kroki(t0: float) -> void:
	if P.st != "idle" or not fig.klip in ["Run", "Walk", "GuardWalk"]:
		return
	var d := fig.dlug() / 2
	if int(t0 / d + 0.6) != int(fig.t / d + 0.6):
		var run := fig.klip == "Run"
		var v := 0.7 if P.guard else (1.0 if run else 0.72)
		var q := randf_range(0.97, 1.03) * (1.04 if run else 0.96)
		Snd.krok(HERO, L.podloze(px, pz), v * {"orc": 0.5, "elf": 0.42, "pal": 0.42, "dem": 0.46}[HERO], v * {"orc": 0.5, "elf": 0.3, "pal": 0.42, "dem": 0.34}[HERO], q, q * {"orc": 0.86, "elf": 1.1, "dem": 0.88}.get(HERO, 1.0))
		if run and randf() < 0.6:
			fx.dodaj(Vector3(px, 0.12, pz), Color(0.1, 0.09, 0.08), {"v": Vector3(0, 0.4, 0), "zycie": 0.7, "s0": 0.2, "s1": 0.6, "a": 0.3, "add": 0, "k": 3, "rot": randf() * 9})


func _ostrze(t0: float) -> void: # świetlny ślad dokładnie po torze broni
	if not CIECIE.has(fig.klip) or HERO == "elf":
		return
	var c: Array = CIECIE[fig.klip]
	var kl: Dictionary = fig.f.klipy[fig.klip]
	var b: PackedVector3Array = kl.b
	var t := maxf(t0, c[0])
	var kon := minf(fig.t, c[1])
	var gl_ := 0.55 if HERO == "orc" else 0.45
	var gh_ := 1.75 if HERO == "orc" else 2.1
	var rece := [[24, smugi]] # Siepacz: na zmianę, ciężkie ciosy oburącz
	if HERO == "orc":
		rece = {"Light_Attack": [[24, smugi]], "Light_Attack2": [[25, smugi2]]}.get(fig.klip, [[24, smugi], [25, smugi2]])
	while t < kon:
		var x: float = clampf(t / float(kl.d), 0, 1) * (int(kl.n) - 1)
		var i := mini(int(x), int(kl.n) - 2)
		var fr := x - i
		for r in rece:
			var o: int = (i * fig.nb + r[0]) * 4
			var o2 := o + fig.nb * 4
			var y := b[o + 1].lerp(b[o2 + 1], fr)
			var p := b[o + 3].lerp(b[o2 + 3], fr)
			r[1].append([czas - (fig.t - t) / fig.tempo, fig.transform * (p + y * gl_), fig.transform * (p + y * gh_)])
		t += 0.008


func _kraina(dt: float) -> void: # nazwane miejsca na powierzchni
	wyj_t -= dt
	if wyj_t < 0:
		wyj_t = randf_range(45, 100)
		if czas - wycie > 14 and war_t <= 0:
			Snd.sfx("wilk_wycie", 0.16, 0, 1, "Otoczenie")
	land_t -= dt
	if land_t > 0:
		return
	land_t = 0.4
	var q = null
	for l in L.lands:
		if Vector2(px / 2 - l.x, pz / 2 - l.y).length() < l.r * 0.8:
			q = l
			break
	if q == null or q == land_c:
		return
	var pierwszy: bool = not H.get("odk", {}).has(q.id)
	if not H.has("odk"):
		H.odk = {}
	var start_: bool = land_c == null and q.id == "ruiny" and L.czas < 3
	land_c = q
	if start_:
		H.odk.ruiny = 1
		return
	if pierwszy:
		H.odk[q.id] = 1
		var x := roundi(Rzeczy.need(int(H.lvl)) * 0.09) + 8
		baner(q.n, "Odkryto nowe miejsce · +%d dośw." % x)
		_pd(x)
		Rzeczy.zapisz(H)
	elif q.has("d"):
		baner(q.n, q.d)


func _pociski(dt: float) -> void:
	for i in range(shots.size() - 1, -1, -1):
		var s: Dictionary = shots[i]
		s.x += s.vx * dt
		s.z += s.vz * dt
		s.zycie -= dt
		if not s.ar:
			fx.dodaj(Vector3(s.x + randf_range(-0.1, 0.1), s.y + randf_range(-0.1, 0.1), s.z + randf_range(-0.1, 0.1)), s.c, {"v": Vector3(0, 0.5, 0), "zycie": 0.4, "s0": 0.24, "a": 0.7})
		var k: bool = s.zycie <= 0 or not L.at(Poziom.fr(s.x), Poziom.fr(s.z))
		if not k and not s.ref and Vector2(s.x - px, s.z - pz).length() < 0.62 and P.st != "dead" and P.inv <= 0:
			var h: float = P.hp
			ranny(s.dmg, null, s)
			if s.jad and P.hp < h:
				otruj(s.dmg * 0.15)
			k = not s.ref
		if s.ref:
			for e: Wrog in foes.duplicate():
				if not k and e.st != "dead" and Vector2(s.x - e.x, s.z - e.z).length() < e.r + 0.4:
					rani(e, randf_range(D.lo, D.hi) * 1.6, {"kb": 4, "stun": 0.6, "x": s.x - s.vx, "z": s.z - s.vz, "big": 1})
					k = true
		if k:
			fx.wybuch(12, Vector3(s.x, s.y, s.z), 4, Color(0.5, 0.4, 0.2) if s.ar else s.c, {"zycie": 0.4, "s0": 0.1, "g": 6.0})
			shots.remove_at(i)


func _strefy(dt: float) -> void:
	for i in range(zones.size() - 1, -1, -1):
		var z: Dictionary = zones[i]
		z.t += dt
		if z.get("e") and z.e.st == "dead":
			zones.remove_at(i)
			continue
		if z.t < z.d:
			continue
		zones.remove_at(i)
		if z.has("mark"):
			continue
		if Vector2(px - z.x, pz - z.z).length() < z.r + 0.25:
			ranny(z.dmg, z.get("e"))
		var c: Color = z.c
		fx.swiatlo(Vector3(z.x, 0.8, z.z), z.r * 3, c * 2.4, 0.35)
		if z.has("slam"):
			wstrzas(0.35)
			Snd.play("boom")
			fx.kurz(z.x, z.z, 12)
		elif czas - L.sp_t > 0.09:
			L.sp_t = czas
			Snd.play("spike")
		fx.wybuch(14 if z.has("spike") else 24, Vector3(z.x, 0.15, z.z), 5, c, {"g": 7.0, "zycie": 0.6, "s0": 0.1, "st": 3.0})
		fx.dodaj(Vector3(z.x, 0.9, z.z), c, {"s0": z.r * 0.8, "s1": z.r * 1.2, "zycie": 0.28, "k": 5, "a": 1.3, "fl": 2})
		fx.slad(z.x, z.z, z.r * 0.8, Color(0.004, 0.003, 0.003), 0.7, 4, 10)
	for i in range(fires.size() - 1, -1, -1):
		var f: Dictionary = fires[i]
		f.t += dt
		f.tk -= dt
		if f.tk <= 0:
			f.tk = 0.5
			if f.has("holy") and P.st != "dead" and Vector2(px - f.x, pz - f.z).length() < f.r + 0.5:
				lecz(D.hp * 0.015, true)
			if f.has("foe"):
				if Vector2(px - f.x, pz - f.z).length() < f.r + 0.15:
					ranny(f.foe, null)
			else:
				for e: Wrog in foes.duplicate():
					if e.st != "dead" and Vector2(e.x - f.x, e.z - f.z).length() < f.r + e.r:
						rani(e, f.dmg, {"raw": 1})
		if Vector2(foc.x - f.x, foc.z - f.z).length() < 20:
			for k in 2:
				var a := randf() * TAU
				var r: float = sqrt(randf()) * f.r
				fx.dodaj(Vector3(f.x + cos(a) * r, 0.1, f.z + sin(a) * r), Color(2, 1.5, 0.6) if f.has("holy") else Color(2.4, 0.7, 0.1), {"v": Vector3(0, randf_range(1, 2.4), 0), "zycie": 0.6, "s0": 0.32, "s1": 0.05, "a": 0.7})
		if f.t > f.zycie:
			fires.remove_at(i)


# ---------- obraz ----------
func _kamera(dt: float) -> void:
	var vs := get_viewport().get_visible_rect().size
	var asp := vs.x / maxf(1, vs.y)
	var far := clampf(7.4 / (tan(0.33) * asp), 17.5, 25)
	far /= zblizenie
	var la := 0.0 if P.st == "dead" else 0.6
	var e := minf(1, dt * 6)
	foc.x += (px + sin(P.a) * la - foc.x) * e
	foc.z += (pz + cos(P.a) * la - foc.z) * e
	drg = maxf(0, drg - dt * 2.2)
	var sh := drg * drg * 0.55 / zblizenie
	var sx := sin(czas * 61) * sh
	var sy := sin(czas * 73 + 1) * sh
	var t := Vector3(foc.x + sx, 0.9 + 0.08 * (zblizenie - 1) + sy, foc.z - sx)
	var pit := 0.92 - 0.09 * (zblizenie - 1)
	kam.look_at_from_position(t + Vector3(sin(PI / 4) * cos(pit), sin(pit), cos(PI / 4) * cos(pit)) * far, t)


func _rysuj(dt: float) -> void:
	gl.clear()
	if tryb == "gra":
		_kamera(dt)
		L.pokaz(foc.x, foc.z, JAK[Dane.opcje.graf].zas)
		_obiekty(dt)
	_pochodnie(dt)
	for i in range(fx.swiatla.size() - 1, -1, -1):
		var l = fx.swiatla[i]
		l[4] += dt
		if l[4] >= l[3]:
			fx.swiatla.remove_at(i)
			continue
		var f: float = 1 - l[4] / l[3]
		swiatlo(l[0], l[1], l[2], f * f)
	fx.wyslij()
	_smuga()
	gl.sort_custom(func(a, b): return a[0] < b[0])
	var RS := RenderingServer
	var glowne := [Vector3(px + 0.7, 3, pz + 0.7), 8.6, Color(1.95, 1.4, 0.95)]
	if tryb == "tytul":
		var kd: float = lerpf(3.4, 2.3, lob_k)
		glowne = [Vector3(foc.x + sin(lob_yaw + 0.7) * kd, 2.9, foc.z + cos(lob_yaw + 0.7) * kd), lerpf(9, 7, lob_k), Color(1.5, 1.25, 1.2).lerp(Color(3.1, 2.5, 2.0), lob_k)]
	var n := mini(JAK[Dane.opcje.graf].sw, gl.size() + 1)
	for i in n:
		var p: Vector3 = glowne[0] if i == 0 else gl[i - 1][1]
		var r: float = glowne[1] if i == 0 else gl[i - 1][2]
		var c: Color = glowne[2] if i == 0 else gl[i - 1][3]
		RS.global_shader_parameter_set("g_lp%d" % i, Vector4(p.x, p.y, p.z, r))
		RS.global_shader_parameter_set("g_lc%d" % i, Vector4(c.r, c.g, c.b, 0))
	RS.global_shader_parameter_set("g_nl", n)
	RS.global_shader_parameter_set("g_cel", Vector3(foc.x, 0.9, foc.z))


func _pochodnie(dt: float) -> void:
	var tor: Array = las.torches if tryb == "tytul" else L.torches
	var tk := Dane.kol(las.th.torch if tryb == "tytul" else L.th.torch)
	for T in tor:
		var dx: float = T.x - foc.x
		var dz: float = T.z - foc.z
		if absf(dx) > 22 or absf(dz) > 22:
			continue
		var s: float = T.s
		var fl := 0.84 + 0.1 * sin(czas * 11 + s * 7) + 0.09 * sin(czas * 23 + s * 3)
		var c: Color = Dane.kol(T.c) if T.get("c") else tk
		var p := Vector3(T.x, T.y, T.z)
		var camp: bool = T.get("camp", 0)
		var big: bool = T.get("big", 0)
		var cd: bool = T.get("cd", 0)
		var r: float = float(T.r) if T.get("r") else (10.5 if big else (4.0 if cd else 9.0))
		swiatlo(p + Vector3(0, 0.2, 0), r, c, fl * float(T.p) * ((0.5 if tryb == "tytul" else 0.92) if camp else 1.15))
		if cd:
			fx.spr(p - Vector3(0, 0.1, 0), 0.5, 0.5, 0, 0, c.r * 0.4, c.g * 0.4, c.b * 0.4, 0.35 * fl, 0, 1)
			continue
		if camp:
			var g: float = float(T.p) / 1.5
			var k := 0.92 + 0.08 * sin(czas * 7.3 + s)
			fx.spr(p + Vector3(0, 0.2, 0), 1.5 * g, 1.35 * g, 0, 0, 0.6, 0.075, 0.01, 0.17 * fl, 0, 1)
			for q in [[0.02, -0.18, 0.46, 0.56], [0, 0, 0.58, 0.66], [-0.18, 0.1, 0.4, 0.46], [0.2, 0.06, 0.38, 0.5]]:
				fx.spr(Vector3(p.x + q[0] * g, p.y - 0.3 + q[3] * g * k, p.z + q[1] * g), q[2] * g, q[3] * g * k, 0, 2, 1, 1, 1, 0.8, 9, 0.3)
			if randf() < dt * 3.2:
				fx.dodaj(p + Vector3(randf_range(-0.25, 0.25), 0.3, randf_range(-0.25, 0.25)), Color(1.9, 0.42, 0.05), {"v": Vector3(randf_range(-0.3, 0.3), randf_range(0.9, 2.1), randf_range(-0.3, 0.3)), "zycie": randf_range(0.9, 2), "s0": 0.028, "s1": 0.008})
			continue
		var w := 1.9 if big else 1.0
		fx.spr(p + Vector3(0, 0.1 * w, 0), 1.1 * w, 1.1 * w, 0, 0, c.r * 0.3, c.g * 0.3, c.b * 0.3, 0.34 * fl, 0, 1)
		if randf() < dt * 3:
			fx.dodaj(p, c * 0.8, {"v": Vector3(randf_range(-0.4, 0.4), randf_range(0.8, 2), randf_range(-0.4, 0.4)), "zycie": randf_range(1, 2.2), "s0": 0.035, "s1": 0.01})


func _smuga() -> void:
	smuga_m.clear_surfaces()
	for l: Array in [smugi, smugi2]:
		while l.size() and czas - l[0][0] > 0.17:
			l.pop_front()
	if maxi(smugi.size(), smugi2.size()) < 2 or tryb != "gra":
		return
	var c := Color(1, 0.6, 0.25)
	if P.buff.get("roar", 0.0) > 0:
		c = Dane.kol(HC.tint) * 0.6
	elif HC.has("vt"):
		c = Dane.kol(HC.vt) * 1.2
	smuga_m.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for l: Array in [smugi, smugi2]:
		for i in l.size() - 1:
			var a = l[i]
			var b = l[i + 1]
			var fa := pow(1 - clampf((czas - a[0]) / 0.17, 0, 1), 1.6) * 0.6
			var fb := pow(1 - clampf((czas - b[0]) / 0.17, 0, 1), 1.6) * 0.6
			for q in [[a[1], fa * 0.1], [a[2], fa], [b[2], fb], [a[1], fa * 0.1], [b[2], fb], [b[1], fb * 0.1]]:
				smuga_m.surface_set_color(Color(c.r, c.g, c.b, q[1]))
				smuga_m.surface_add_vertex(q[0])
	smuga_m.surface_end()


func _obiekty(dt: float) -> void:
	# bohater
	var fb := Vector3(P.fl * 1.2, 0, 0)
	if P.fl <= 0 and P.buff.get("bone", 0.0) > 0:
		fb = Vector3(0.12, 0.12, 0.1)
	fig.param("i_blysk", fb)
	if bron.visible:
		bron.transform = fig.transform * fig.kosc(24)
		bron.set_instance_shader_parameter("i_blysk", fb)
	if tarcz.visible:
		tarcz.transform = fig.transform * fig.kosc(25)
		tarcz.set_instance_shader_parameter("i_blysk", fb)
	var c := Dane.kol(HC.c)
	if P.buff.get("roar", 0.0) > 0 or P.buff.get("blood", 0.0) > 0:
		fx.spr(Vector3(px, 0.05, pz), 1.15, 1.15, czas * 1.2, 1, c.r, c.g, c.b, 0.45 if HERO == "pal" else 0.6, 8 if HERO == "pal" else 6, 1)
		if randf() < dt * 30:
			fx.dodaj(Vector3(px + randf_range(-0.5, 0.5), randf_range(0.1, 1.4), pz + randf_range(-0.5, 0.5)), Dane.kol(HC.c2), {"v": Vector3(0, 1.6, 0), "zycie": 0.6, "s0": 0.12})
	for e: Wrog in foes:
		_ozdoby(e, dt)
	for d in drops:
		_lup(d)
	for p in L.props:
		if p.get("open"):
			swiatlo(Vector3(p.x, 1, p.z), 4, Color(3, 1.8, 0.4), 0.7)
	if L.npc:
		swiatlo(Vector3(L.npc.x, 1.1, L.npc.z), 6, Color(3, 1.6, 0.5), 0.9)
	for s in L.sieci:
		fx.spr(Vector3(s.x, 0.06, s.z), s.r, s.r, s.a, 1, 0.75, 0.82, 0.85, 0.8 * smoothstep(0, 0.25, s.t) * (1 - smoothstep(s.zycie - 0.8, s.zycie, s.t)), 10, 0)
	for z in zones:
		var f: float = z.t / z.d
		fx.spr(Vector3(z.x, 0.05, z.z), z.r, z.r, 0, 1, z.c.r * 0.3, z.c.g * 0.3, z.c.b * 0.3, 0.4, 7, 0.7)
		fx.spr(Vector3(z.x, 0.055, z.z), z.r * f, z.r * f, 0, 1, z.c.r * 0.55, z.c.g * 0.55, z.c.b * 0.55, 0.28, 7, 1)
	for s in shots:
		var p := Vector3(s.x, s.y, s.z)
		if s.ar:
			fx.dodaj(p, Color(0.7, 0.6, 0.35), {"v": Vector3(s.vx, 0, s.vz) * 0.01, "zycie": 0.09, "s0": 0.1, "st": 5.0})
		else:
			fx.spr(p, 0.34, 0.34, 0, 0, s.c.r * 1.3, s.c.g * 1.3, s.c.b * 1.3, 1, 0, 1)
			fx.spr(p, 0.9, 0.9, 0, 0, s.c.r * 0.4, s.c.g * 0.4, s.c.b * 0.4, 0.5, 0, 1)
			swiatlo(p, 6, s.c, 1.1)
	for o in arrows:
		var a: Color = AR[o.k].c
		fx.spr(Vector3(o.x, o.y, o.z), 0.35, 0.35, 0, 0, a.r, a.g, a.b, 0.7, 0, 1)
		swiatlo(Vector3(o.x, o.y, o.z), 5 if o.k == "light" else 8, a, 1.2)
	for f in fires:
		swiatlo(Vector3(f.x, 0.8, f.z), 6, Color(3, 2.3, 1.1) if f.has("holy") else Color(4, 1.2, 0.2), 1)
	var bc := Dane.kol(L.th.torch)
	if L.exit_:
		swiatlo(Vector3(L.exit_.x, 2.2, L.exit_.z), 6, Color(0.7, 1.1, 1.8), 1)
		fx.spr(Vector3(L.exit_.sx, 2, L.exit_.sz), 0.9, 2, 0, 2, 0.12, 0.2, 0.34, 0.55, 5, 1)
	for g in L.gates:
		if Vector2(g.x - foc.x, g.z - foc.z).length() > 23:
			continue
		var otw: bool = Rzeczy.otwarte(H, g.id)
		var gc: Color = {"pod": Color(1.6, 0.75, 0.2), "jas": Color(0.2, 1.2, 1.5), "loch": Color(1.7, 0.3, 0.12), "otch": Color(1.1, 0.25, 1.6) if otw else Color(0.25, 0.2, 0.32)}[g.id]
		var q := 0.75 + 0.25 * sin(czas * 2 + g.t)
		fx.spr(Vector3(g.x, 0.05, g.z), 1.25, 1.25, czas * 0.2, 1, gc.r, gc.g, gc.b, 0.4 * q, 6, 1)
		swiatlo(Vector3(g.x, 1.4, g.z - 1), 6, gc, 1.3 * q)
		if g.id == "otch" and otw:
			for i in 3:
				fx.spr(Vector3(g.x, 1.55, g.z - 1.88 + i * 0.02), 1.15 - i * 0.22, 1.5 - i * 0.3, 0, 0, 0.5 + i * 0.15, 0.08, 0.9 + i * 0.2, 0.5, 0, 1)
	if L.portal:
		var O: Dictionary = L.portal
		var on: float = smoothstep(0, 1.6, O.t) if O.on else 0.0
		fx.spr(Vector3(O.x, 0.045, O.z), 1.9, 1.9, czas * 0.15, 1, 0.1 + bc.r * 0.55 * on, 0.06 + bc.g * 0.55 * on, 0.05 + bc.b * 0.55 * on, 0.35 + 0.6 * on, 6, 0.5 + 0.5 * on)
		if on > 0:
			swiatlo(Vector3(O.x, 1.2, O.z), 9, bc, on * 1.8)
			fx.spr(Vector3(O.x, 2.2, O.z), 1.5, 2.6, 0, 2, bc.r * 0.35, bc.g * 0.35, bc.b * 0.35, 0.6 * on, 5, 1)
			if randf() < dt * 40:
				var a := randf() * TAU
				fx.dodaj(Vector3(O.x + cos(a) * 1.7, 0.1, O.z + sin(a) * 1.7), bc, {"v": Vector3(-sin(a) * 1.6, randf_range(1, 2.6), cos(a) * 1.6), "zycie": 1.5, "s0": 0.1})
	var kap: Array = L.shrines if L.las else ([L.shrine] if L.shrine else [])
	for s in kap:
		if s.used or Vector2(s.x - foc.x, s.z - foc.z).length() > 23:
			continue
		var kc: Color = {"blood": Color(3, 0.12, 0.08), "bone": Color(1.5, 1.35, 0.9), "fury": Color(3, 1.1, 0.1)}[s.kind]
		swiatlo(Vector3(s.x, 2.6, s.z), 7, kc, 1 + 0.25 * sin(czas * 2))
		fx.spr(Vector3(s.x, 2.1, s.z), 1.2, 1.2, 0, 0, kc.r * 0.35, kc.g * 0.35, kc.b * 0.35, 0.7, 0, 1)
	# mgła i pył w powietrzu
	var sk := Dane.kol(L.th.sky)
	for i in 26:
		var h := fmod(i * 0.61803, 1.0)
		var x := fposmod(h * 36 + czas * (h - 0.5) * 0.5 - foc.x, 36) - 18
		var z := fposmod(fmod(i * 0.41421, 1.0) * 36 - foc.z, 36) - 18
		var a := 0.2 * smoothstep(18, 11, sqrt(x * x + z * z))
		if a > 0.01:
			var s := 2.2 + h * 2.4
			fx.spr(Vector3(foc.x + x, 0.35, foc.z + z), s, s * 0.55, h * TAU, 0, sk.r * 0.42 + 0.004, sk.g * 0.42 + 0.004, sk.b * 0.42 + 0.004, a, 3, 0.35)
	if randf() < dt * 30:
		var lawa: bool = L.th.lava[0] > 0
		var kl := Color(0.4, 0.38, 0.36)
		if lawa:
			kl = bc * 0.6 if L.th.get("otch", 0) else Color(2, 0.5, 0.1)
		fx.dodaj(Vector3(foc.x + randf_range(-11, 11), 0.1 if lawa else randf_range(0.5, 4), foc.z + randf_range(-11, 11)), kl, {"v": Vector3(randf_range(-0.3, 0.3), randf_range(0.5, 1.5) if lawa else randf_range(-0.12, 0.12), randf_range(-0.3, 0.3)), "zycie": randf_range(2, 5), "s0": 0.045 if lawa else 0.03, "s1": 0.02, "a": 1.0 if lawa else 0.5, "fi": 1})


func _lup(d: Dictionary) -> void:
	if Vector2(d.x - foc.x, d.z - foc.z).length() > 22:
		return
	var b := sin(czas * 4 + d.f) * 0.05
	if d.k == "gold":
		for i in 3:
			fx.spr(Vector3(d.x + cos(i * 2.1) * 0.12, d.y + 0.02 + i * 0.03, d.z + sin(i * 2.1) * 0.12), 0.1, 0.1, 0, 0, 1.3, 0.85, 0.2, 1, 0, 0.5)
		fx.spr(Vector3(d.x, d.y + 0.1, d.z), 0.35, 0.35, 0, 0, 0.8, 0.5, 0.1, 0.35 + 0.2 * sin(czas * 5 + d.z), 0, 1)
		return
	var pot: bool = d.k == "pot"
	if d.n is Node3D:
		var s: float = (0.26 if pot else 0.44) / d.m.r
		var n: Node3D = d.n
		n.basis = Basis(Vector3.UP, czas * 0.8 + d.f).scaled(Vector3(s, s, s))
		n.position = Vector3(d.x, d.y + b + (0.2 if pot else 0.5), d.z) - n.basis * d.m.c
	if pot:
		fx.spr(Vector3(d.x, d.y + 0.18 + b, d.z), 0.5, 0.5, 0, 0, 1, 0.06, 0.04, 0.4, 0, 1)
		return
	var r := int(d.it.r)
	var g: Array = Dane.D.RAR[r].g
	fx.spr(Vector3(d.x, 0.05, d.z), 0.55 + r * 0.14, 0.55 + r * 0.14, 0, 1, g[0], g[1], g[2], 0.55, 0, 1)
	if r:
		var h := 1.2 + r * 0.75
		fx.spr(Vector3(d.x, h, d.z), 0.13 + r * 0.05, h, 0, 2, g[0], g[1], g[2], 0.65, 5, 1)
		if r > 1:
			swiatlo(Vector3(d.x, 1, d.z), 4.5, Dane.kol(g), 1.2)


func _ozdoby(e: Wrog, dt: float) -> void: # oczy, kule, promienie, błyski elit, znikanie ciał
	if Vector2(e.x - foc.x, e.z - foc.z).length() > 23:
		return
	var p := Vector3(e.x, 0, e.z)
	if e.gh > 0:
		fx.spr(p + Vector3(0, 1.2, 0), 0.55, 1, 0, 0, 0.12, 0.3, 0.55, 0.6, 0, 1)
		swiatlo(p + Vector3(0, 1, 0), 4, Color(0.4, 1, 1.8), 0.7)
		return
	if e.st == "dead":
		var od := 1.75 if e.k == "krolp" else (1.55 if e.k == "king" else (1.1 if e.fig.lot.size() else 0.9))
		e.fig.param("i_znik", smoothstep(od, 2.6, e.dt_))
		return
	if e.elite:
		var g := Dane.kol(e.elite.g)
		swiatlo(p + Vector3(0, 1.6, 0), 5, g, 0.9)
		if randf() < dt * 15:
			fx.dodaj(p + Vector3(randf_range(-0.5, 0.5), randf_range(0.2, 1.6), randf_range(-0.5, 0.5)), g, {"v": Vector3(0, 1, 0), "zycie": 0.8, "s0": 0.1})
	var at_: bool = e.st == "atk"
	if e.b.has("wolf"):
		var q := [0.5, 0.8, 1.5] if e.k == "wilka" else [1.5, 0.95, 0.2]
		var gl_ := e.glowa(4, Vector3(0, 0, 0))
		if gl_.y > 0.2:
			pass
		fx.spr(p + Vector3(sin(e.a), 0, cos(e.a)) * 0.85 * e.fsc + Vector3(0, 1.12 * e.fsc, 0), 0.1, 0.05, 0, 0, q[0], q[1], q[2], 0.35, 0, 1)
	if e.k == "cult":
		var o := e.glowa(4, Vector3(0, float(e.fig.f.kula[2]) if e.fig.f.kula else 0.76, 0))
		var q := 1.6 if at_ else 0.8
		fx.spr(o, 0.4 * q, 0.4 * q, 0, 0, 2.2, 0.5, 0.1, 0.8, 0, 1)
		if at_:
			swiatlo(o, 5, Color(4, 1, 0.2), 1)
	if e.orb:
		var o := e.glowa(int(e.orb[0]), Vector3(e.orb[1], float(e.fig.f.kula[2]) if e.fig.f.kula else float(e.orb[2]), e.orb[3]))
		var c := Dane.kol(e.orb[4])
		var q := 1.6 if at_ else 0.8
		fx.spr(o, 0.4 * q * e.sc, 0.4 * q * e.sc, 0, 0, c.r, c.g, c.b, 0.75, 0, 1)
		if at_:
			swiatlo(o, 5.5, c * 1.7, 1)
	if e.pr > 0:
		var s := sin(e.a)
		var c := cos(e.a)
		var y := (1.35 * e.sc) if e.k == "oko" else 2.6
		var k := 1.0 if e.pa else 0.22
		var x0 := e.x + s * 0.45 * e.sc
		var z0 := e.z + c * 0.45 * e.sc
		var i := 0.0
		while i < e.pr:
			var yy := lerpf(y, 0.55, minf(1, i / e.pr * 1.6))
			fx.spr(Vector3(x0 + s * i, yy, z0 + c * i), 0.3 * k + 0.04, 0.3 * k + 0.04, 0, 0, 1.6, 0.3, 2.1, 0.75 if e.pa else 0.3, 0, 1)
			if e.pa:
				fx.spr(Vector3(x0 + s * i, yy, z0 + c * i), 0.11, 0.11, 0, 0, 2.4, 1.6, 2.6, 0.9, 0, 1)
			i += 0.42
		if e.pa:
			swiatlo(Vector3(x0 + s * e.pr * 0.5, 1.2, z0 + c * e.pr * 0.5), 7, Color(2, 0.5, 2.8), 1)
			fx.dodaj(Vector3(x0 + s * e.pr, 0.4, z0 + c * e.pr), Color(2, 0.5, 2.6), {"v": Vector3(randf_range(-2, 2), randf_range(1, 3), randf_range(-2, 2)), "zycie": 0.35, "s0": 0.1})
	if e.k == "pan":
		swiatlo(p + Vector3(0, 2.6, 0), 8, Color(2.2, 0.25, 0.7), 0.8 + 0.2 * sin(czas * 3))
	if e.k == "king":
		swiatlo(p + Vector3(0, 2.4, 0), 7, Color(0.25, 2, 1.75), 0.8)
	if e.k == "krolp":
		swiatlo(Vector3(e.x + sin(e.a) * 2.4, 1.7, e.z + cos(e.a) * 2.4), 6, Color(1.7, 0.5, 0.25), 0.8)
		swiatlo(p + Vector3(0, 4.4, 0), 9, Color(0.75, 0.95, 0.8), 0.7)
	if e.k == "rozd" and at_:
		var f := e.at / e.ad
		swiatlo(p + Vector3(0, 1, 0), 3 + f * 4, Wrog.TRU, f * 1.8)
		e.fl = maxf(e.fl, f * (0.35 + 0.35 * sin(czas * (14 + f * 26))))


# ---------- ognisko ----------
func _lobby_buduj() -> void:
	var p = Dane.Paczka.new("res://dane/lobby.bin")
	lob = {"fire": Vector2(p.h.fire[0], p.h.fire[1]), "h": {}}
	for k: String in p.h.h:
		var q: Dictionary = p.h.h[k]
		var f := Figura.new()
		add_child(f)
		f.ustaw(Dane.figura(k))
		if k == "elf":
			f.czesci[1].visible = false
			f.dodaj(Dane.przed.bow00.m, Dane.mat_kosci)
		var s: Dictionary = p.h.seats[k]
		lob.h[k] = {"f": f, "kl": {"d": q.d, "n": int(q.n), "b": p.daj(q.b).to_vector3_array()}, "s": s, "t": randf() * float(q.d), "nb": int(q.nb), "stoi": false}
		for cz in f.czesci:
			cz.custom_aabb = AABB(Vector3(-10, -5, -10), Vector3(200, 20, 200))


func do_tytulu() -> void:
	if H and tryb == "gra":
		Rzeczy.zapisz(H)
		sprzataj()
	if fig:
		fig.queue_free()
		fig = null
	tryb = "tytul"
	pauza = false
	H = null
	las.visible = true
	_kolory(las.th, false)
	RenderingServer.global_shader_parameter_set("g_fogr", Vector2(12, 40))
	RenderingServer.global_shader_parameter_set("g_ciecie", 0.0)
	fx.czysc()
	fx.plomienie([], Color.WHITE)
	lob_wyb = ""
	lob_k = 0.0
	for k: String in lob.h:
		lob.h[k].f.visible = true
	Snd.scena("las")
	Snd.walka(false)
	bohater(Dane.opcje.bohater)
	fade = 0.0
	fade_do = 1.0
	hud.visible = false
	ui.pokaz("tytul")


func zacznij(h: Dictionary) -> void:
	bohater(h.cls)
	Dane.opcje.bohater = h.cls
	Dane.zapisz_opcje()
	H = h
	for k: String in lob.h:
		lob.h[k].f.visible = false
	tryb = "gra"
	pauza = false
	fade = 0.0
	fade_do = 1.0
	hud.visible = true
	ui.pokaz("")
	wejdz(H.loc)


func _lobby(dt: float) -> void:
	var vs := get_viewport().get_visible_rect().size
	var asp := vs.x / maxf(1, vs.y)
	var F: Vector2 = lob.fire
	var CAMP := PI / 4
	var st := F + Vector2(sin(CAMP), cos(CAMP)) * 3.3
	lob_k = move_toward(lob_k, 1.0 if lob_wyb != "" else 0.0, dt * 1.6)
	var k := smoothstep(0, 1, lob_k)
	for q: String in lob.h:
		var o: Dictionary = lob.h[q]
		var f: Figura = o.f
		if q == lob_wyb:
			if not o.stoi:
				o.stoi = true
				f.klip = ""
				f.graj("Idle", 1, 0)
			f.position = Vector3(st.x, 0, st.y)
			f.rotation.y = CAMP
			f.scale = Vector3.ONE * float(Dane.D.HEROES[q].sc)
			f.krok(dt)
			f.param("i_obrys", 1.0)
		else:
			o.stoi = false
			o.t = fmod(o.t + dt, float(o.kl.d))
			f.position = Vector3.ZERO
			f.rotation.y = 0
			f.scale = Vector3.ONE
			f.poza = Figura.probka(o.kl, o.t / float(o.kl.d), f.nb * 4, f.poza)
			f.wyslij()
	var land := asp > 1
	var far := clampf(12.5 / asp * 1.15, 8.2, 10.5) if land else clampf(5.15 / (2 * tan(0.33) * asp), 9, 18)
	var yaw := lerp_angle(CAMP + sin(czas * 0.14) * 0.12, lob_yaw, k)
	var pit := lerpf(0.02, lob_pit, k)
	var dist := lerpf(far, lob_d, k)
	var cy := lerpf(2.25, 1.15, k)
	var off := lerpf(-0.205, -0.13, k) * dist * tan(0.33) * 2 * asp * 0.9 if land else 0.0
	foc = Vector3(lerpf(F.x, st.x, k), 0, lerpf(F.y, st.y, k))
	var t := Vector3(foc.x + cos(yaw) * off, cy, foc.z - sin(yaw) * off)
	var cp := cos(pit)
	kam.look_at_from_position(Vector3(t.x + sin(yaw) * cp * dist, maxf(0.22, cy + sin(pit) * dist), t.z + cos(yaw) * cp * dist), t)
	las.pokaz(foc.x, foc.z, 34)
	swiatlo(Vector3(F.x - 3, 9, F.y + 5), 26, Color(1.5, 1.72, 2.15), 2.9 * (1 - k * 0.6))
	if randf() < dt * 4:
		fx.dodaj(Vector3(F.x + randf_range(-0.35, 0.35), randf_range(0.4, 0.9), F.y + randf_range(-0.35, 0.35)), Color(1.9, 0.42, 0.05), {"v": Vector3(randf_range(-0.3, 0.3), randf_range(1.2, 2.8), randf_range(-0.3, 0.3)), "zycie": randf_range(1.2, 2.6), "s0": 0.028, "s1": 0.01})
	if randf() < dt * 3:
		fx.dodaj(Vector3(F.x, 1.5, F.y), Color(0.09, 0.085, 0.08), {"v": Vector3(randf_range(-0.12, 0.2), randf_range(0.5, 0.8), randf_range(-0.12, 0.12)), "zycie": 3.5, "s0": 0.35, "s1": 1.2, "a": 0.16, "add": 0, "k": 3, "rot": randf() * 9})


func _notification(w: int) -> void:
	if w == NOTIFICATION_APPLICATION_PAUSED or w == NOTIFICATION_APPLICATION_FOCUS_OUT:
		Snd.uspij(true)
		if tryb == "gra" and H:
			Rzeczy.zapisz(H)
			if ui and ui.ekran == "" and P.st != "dead" and not "--test" in OS.get_cmdline_user_args():
				ui.pokaz("menu")
	elif w == NOTIFICATION_APPLICATION_RESUMED or w == NOTIFICATION_APPLICATION_FOCUS_IN:
		Snd.uspij(false)
	elif w == NOTIFICATION_WM_GO_BACK_REQUEST:
		if ui:
			ui.wstecz()
	elif w == NOTIFICATION_WM_CLOSE_REQUEST:
		if tryb == "gra" and H:
			Rzeczy.zapisz(H)
