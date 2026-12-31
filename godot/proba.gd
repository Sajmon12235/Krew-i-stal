class_name Proba
extends Node
# Automatyczny test: przechodzi przez menu, las i lochy każdym bohaterem, robi zrzuty i wypisuje wynik. Tylko z --test.

var G
var w := {"zrzuty": 0, "bledy": []}
var t0 := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	t0 = Time.get_ticks_msec()
	_start()


func kl(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func ostro(tak: bool) -> void: # między zrzutami rysujemy zgrubnie, bo test idzie na procesorze
	get_viewport().scaling_3d_scale = 1.0 if tak else 0.25
	G.slonce.shadow_enabled = tak


func zrzut(n: String) -> void:
	ostro(true)
	await kl(2)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://wyniki/%s.png" % n)
	ostro(false)
	w.zrzuty += 1
	print("ZRZUT %s %d ms kl/s %d" % [n, Time.get_ticks_msec() - t0, Engine.get_frames_per_second()])


func sprawdz(t: bool, co: String) -> void:
	if not t:
		w.bledy.append(co)
		print("BLAD TESTU: ", co)


func ubij(ile: int, limit: int) -> int: # prosty gracz: idzie do wroga i bije
	var k0: int = G.H.kills
	var l := 0
	while G.H.kills - k0 < ile and l < limit and G.P.st != "dead":
		l += 1
		var c: Wrog = null
		var bd := 1e9
		for e: Wrog in G.foes:
			if e.st != "dead":
				var d := Vector2(e.x - G.px, e.z - G.pz).length()
				if d < bd:
					bd = d
					c = e
		if c == null:
			break
		if bd > 9:
			var p: Vector2 = G.L.near(c.x + 1.5, c.z)
			G.px = p.x
			G.pz = p.y
		var v := Vector2(c.x - G.px, c.z - G.pz).normalized()
		G.ster = Vector2(v.x - v.y, v.x + v.y) * 0.7071 if bd > (6.0 if G.HERO == "elf" else 1.9) else Vector2.ZERO
		if not G.uzyj("crit") and not G.uzyj("heavy"):
			G.atk = true
		G.P.hp = maxf(G.P.hp, G.D.hp * 0.7)
		G.P.rage = maxf(G.P.rage, 50)
		await kl(1)
	G.ster = Vector2.ZERO
	G.atk = false
	return G.H.kills - k0


func _portrety() -> void: # wrogowie z bliska, po czterech
	var stare: Array = G.foes
	var nr := 0
	for q in [["skel", "arch", "tarc", "ghoul"], ["cult", "nekro", "widmo", "brute"], ["rozd", "czart", "golem", "pan"], ["oko", "ogar", "pajak", "king"]]:
		G.foes = []
		for i in 4:
			var d := (i - 1.5) * 1.75
			var e: Wrog = G.stworz(q[i], G.px + d * 0.7071 + 1.3, G.pz - d * 0.7071 + 1.3, 1)
			e.a = PI / 4
			e.stun = 9.0
		await kl(6)
		get_tree().paused = true
		await zrzut("04_wrogowie%d" % nr)
		get_tree().paused = false
		for e in G.foes:
			e.fig.queue_free()
		nr += 1
	G.foes = stare


func _nogi() -> void: # postawa i ciosy bohatera z bliska, przodem do kamery
	for h in ["orc", "pal", "elf", "dem"]:
		G.bohater(h)
		G._model_bohatera()
		G.P.a = PI / 4
		G.zblizenie = 3.0
		await kl(3)
		G.P.a = PI / 4
		await kl(1)
		G.set_process(false)
		for q in [["Idle", 0.2], ["Run", 0.1], ["Light_Attack", 0.45], ["Heavy_Attack", 0.6]]:
			G.fig.graj(q[0], 1, 0, false)
			G.fig.t = G.fig.dlug() * q[1]
			G.fig.mix = 1.0
			G.fig.krok(0.0001)
			await zrzut("04_nogi_%s_%s" % [h, q[0]])
		G.set_process(true)
	G.bohater("orc")
	G._model_bohatera()


func _start() -> void:
	DirAccess.make_dir_recursive_absolute("res://wyniki")
	w["karta"] = RenderingServer.get_video_adapter_name()
	Engine.max_fps = 0
	await kl(25)
	Dane.opcje.kl = true
	await zrzut("01_ognisko")
	G.lob_wyb = "pal"
	G.ui.pokaz("wybor")
	await kl(40)
	await zrzut("02_wybor")
	G.lob_wyb = "elf"
	G.ui.pokaz("wybor")
	await kl(40)
	await zrzut("02_wybor_elf")
	# aktualizacja z serwera na maszynie testowej
	G.lob_wyb = ""
	G.akt.test = true
	G.akt.baza = "http://127.0.0.1:8099/"
	G.ui.pokaz("aktual")
	await G.akt.sprawdz()
	sprawdz(G.akt.stan == "jest", "aktualizacja: " + G.akt.stan)
	await zrzut("03_aktualizacja")
	await G.akt.pobierz()
	sprawdz(G.akt.stan == "gotowe", "pobieranie: %s %s" % [G.akt.stan, G.akt.opis])
	G.akt.nowa.sha256 = "zle"
	await G.akt.pobierz()
	sprawdz(G.akt.stan == "blad", "zla suma przeszla")
	G.akt.moja.kod = 9999
	await G.akt.sprawdz()
	sprawdz(G.akt.stan == "brak", "wersja aktualna: " + G.akt.stan)
	G.akt.moja.kod = 3
	G.ui.z_ekranu = "tytul"
	G.ui.pokaz("opcje")
	await kl(5)
	await zrzut("03_opcje")
	# las orkiem
	G.zacznij(Rzeczy.nowy("orc"))
	await kl(40)
	await zrzut("04_las")
	G.zblizenie = 3.0
	await kl(3)
	await _portrety()
	await _nogi()
	G.zblizenie = 1.8
	G.ster = Vector2(-0.7, -0.7)
	await kl(30)
	await zrzut("05_bieg")
	G.ster = Vector2.ZERO
	sprawdz(G.foes.size() > 60, "malo wrogow w lesie: %d" % G.foes.size())
	var n := await ubij(3, 500)
	sprawdz(n >= 3, "las: zabici %d" % n)
	await zrzut("06_las_walka")
	for q in [[29, 30], [22, 28], [41, 21]]:
		var v: Vector2 = G.L.near(q[0] * 2.0, q[1] * 2.0)
		G.px = v.x
		G.pz = v.y
		G.foc = Vector3(G.px, 0, G.pz)
		await kl(8)
		await zrzut("06_las_%d" % q[0])
	for q in [["pod", "07_brama_pod"], ["loch", "08_zamek"], ["otch", "09_otchlan_brama"]]:
		for g in G.L.gates:
			if g.id == q[0]:
				G.px = g.x
				G.pz = g.z + 1.5
				G.foc = Vector3(G.px, 0, G.pz)
		await kl(12)
		await zrzut(q[1])
	# wszystkie piętra: czy się budują, jak wyglądają
	var pary := [["orc", "pod", 1], ["orc", "pod", 2], ["pal", "pod", 3], ["pal", "pod", 4], ["elf", "jas", 1], ["elf", "jas", 2], ["elf", "jas", 3], ["dem", "jas", 4], ["dem", "loch", 1], ["dem", "loch", 2], ["orc", "loch", 3], ["orc", "loch", 4], ["pal", "loch", 5], ["elf", "otch", 1], ["elf", "otch", 2], ["dem", "otch", 3], ["dem", "otch", 4], ["orc", "otch", 5], ["orc", "loch", 7]]
	var i := 10
	for q in pary:
		var h := Rzeczy.nowy(q[0])
		h.lvl = 3 + i
		h.st.str = 20 + i * 2
		h.st.vit = 30
		h.loc = {"d": q[1], "f": q[2]}
		for s in ["axe", "off", "helm", "armor"]:
			h.eq[s] = Rzeczy.zrob(h, h.lvl, i % 4, s)
		var t := Time.get_ticks_msec()
		G.zacznij(h)
		var bud := Time.get_ticks_msec() - t
		sprawdz(G.L.ok, "%s %d nieudany" % [q[1], q[2]])
		await kl(8)
		var ile := await ubij(2, 260)
		sprawdz(ile >= 2, "%s%d: zabici %d" % [q[1], q[2], ile])
		await zrzut("%d_%s%d_%s" % [i, q[1], q[2], q[0]])
		# strażnik
		var b: Wrog = G.boss_e
		if b and b.st != "dead":
			var p: Vector2 = G.L.near(b.x, b.z + 4.5)
			G.px = p.x
			G.pz = p.y
			G.foc = Vector3(p.x, 0, p.y)
			for e: Wrog in G.foes.duplicate():
				if e != b and e.st != "dead" and Vector2(e.x - b.x, e.z - b.z).length() < 12:
					e.x += 60
			b.hp = b.maks * 0.64
			for f in 70:
				G.P.hp = G.D.hp
				await kl(1)
			await zrzut("%d_%s%d_straznik" % [i, q[1], q[2]])
			b.niet = 0
			b.gh = 0
			b.rise = 0
			b.hp = 1
			G.rani(b, 99, {"big": 1, "x": b.x, "z": b.z + 1})
			sprawdz(b.st == "dead" and G.L.portal.on, "straznik %s nie padl" % b.k)
			await kl(20)
			if i % 4 == 0:
				await zrzut("%d_%s%d_po" % [i, q[1], q[2]])
		print("PIETRO %s%d budowa %d ms, wrogow %d, lupow %d" % [q[1], q[2], bud, G.foes.size(), G.drops.size()])
		i += 1
	G.ui.pokaz("")
	# okna
	G.H.inv = []
	for k in 14:
		G.H.inv.append(Rzeczy.zrob(G.H, G.H.lvl, k % 4))
	G.H.pts = 4
	G.H.tp = 1
	G.ui.wyb = "i%d" % G.H.inv[3].id
	G.ui.pokaz("torba")
	await kl(5)
	await zrzut("40_torba")
	var hh: String = G.HERO # ta sama postać w ekwipunku dla każdego bohatera
	var hcc = G.HC
	var rzad := HBoxContainer.new()
	rzad.position = Vector2(20, 20)
	G.ui.add_child(rzad)
	Podglad.yaw = -0.3
	for kk in Dane.D.HEROES:
		G.HERO = kk
		G.HC = Dane.D.HEROES[kk]
		var pp := Podglad.new()
		rzad.add_child(pp)
		pp.zbuduj(G, Vector2(290, 372))
	G.HERO = hh
	G.HC = hcc
	await kl(5)
	await zrzut("41_postacie")
	for x in rzad.get_children():
		x.queue_free()
	var heq: Dictionary = G.H.eq
	for o in [["orc", 1, 1], ["orc", 2, 0], ["orc", 3, 2], ["orc", 4, 3], ["pal", 2, 2], ["dem", 4, 3], ["elf", 4, 1]]: # znajdowane bronie w rękach
		G.HERO = o[0]
		G.HC = Dane.D.HEROES[o[0]]
		G.H.eq = {"axe": {"s": "axe", "r": o[2], "n": G.HC.weapons[o[1]]}, "off": {"s": "off", "r": o[2], "n": G.HC.off[1][mini(o[1], G.HC.off[1].size() - 1)]}}
		var pp := Podglad.new()
		rzad.add_child(pp)
		pp.zbuduj(G, Vector2(195, 372))
		pp.trzyma = true
	G.H.eq = heq
	G.HERO = hh
	G.HC = hcc
	Podglad.yaw = 0.0
	await kl(5)
	await zrzut("41_bronie")
	var dawny := Rzeczy.nowy("orc") # stary zapis z tarczą
	dawny.eq.off = {"s": "off", "r": 1, "n": "Puklerz Wilka", "l": 4, "b": 9, "blk": 80, "a": {"hp": 5}, "id": 0}
	dawny.sk.block = 3
	var kop = Rzeczy.wczytaj("orc")
	Rzeczy.zapisz(dawny)
	var od = Rzeczy.wczytaj("orc")
	sprawdz(od.eq.off.n == "Ciężki topór Wilka" and not od.eq.off.has("blk") and od.eq.off.a.dmg > 0 and int(od.tp) == 2, "stary zapis Siepacza: %s" % [od.eq.off])
	if kop:
		Rzeczy.zapisz(kop)
	else:
		Rzeczy.usun("orc")
	G.ui.karta = "ch"
	G.ui.rysuj()
	await kl(4)
	await zrzut("41_rozwoj")
	G.ui.pokaz("sklep")
	await kl(4)
	await zrzut("42_sklep")
	G.ui.pokaz("menu")
	await kl(4)
	await zrzut("43_pauza")
	G.ui.pokaz("")
	# zapis i odczyt
	Rzeczy.zapisz(G.H)
	var st = Rzeczy.wczytaj("orc")
	sprawdz(st != null and int(st.lvl) == int(G.H.lvl) and st.inv.size() == 14, "zapis")
	G.zacznij(st)
	await kl(5)
	G.ranny(1e6, null)
	await kl(200)
	await zrzut("44_smierc")
	sprawdz(G.P.st == "dead", "smierc")
	w["rysowan"] = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	w["trojkatow"] = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	G.do_tytulu()
	await kl(20)
	await zrzut("45_tytul_z_zapisem")
	w["ok"] = w.bledy.is_empty()
	w["czas_s"] = (Time.get_ticks_msec() - t0) / 1000
	print("WYNIK ", JSON.stringify(w))
	get_tree().quit(0 if w.ok else 1)
