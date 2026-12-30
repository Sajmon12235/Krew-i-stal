class_name Proba
extends Node
# Automatyczny test: chodzi, bije, robi zrzuty i wypisuje wynik. Uruchamiany tylko z --test.

var main: Node3D
var w := {}


func _ready() -> void:
	_start()


func _klatki(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _zrzut(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://wyniki/%s.png" % n)
	print("ZRZUT ", n)


func _start() -> void:
	var g: Gracz = main.gracz
	DirAccess.make_dir_recursive_absolute("res://wyniki")
	w["karta"] = RenderingServer.get_video_adapter_name()
	w["klipy"] = Array(g.anim.get_animation_list())
	w["peleryna"] = g.peleryna != null
	await _klatki(40)
	await _zrzut("1_stoi")
	var p0 := g.global_position
	g.ster = Vector2(1, -0.3)
	await _klatki(45)
	await _zrzut("2_bieg")
	g.ster = Vector2(-1, 0)
	await _klatki(60)
	g.ster = Vector2.ZERO
	w["droga"] = snappedf(g.global_position.distance_to(p0), 0.01)
	main.do_fali = 5.0
	# beczka
	for b in main.beczki:
		if b.cala and b.cialo.global_position.distance_to(Vector3(3.2, 0, 1.2)) < 1.0:
			g.global_position = b.cialo.global_position + Vector3(0, -0.5, 1.6)
	g.kat = PI
	await _klatki(5)
	g.atak("ciezki")
	await _klatki(44)
	await _zrzut("3_beczka")
	# walka
	var limit := 0
	while main.fala < 1 and limit < 400:
		limit += 1
		await _klatki(1)
	await _klatki(70)
	await _zrzut("4_gobliny")
	limit = 0
	var zr := false
	while main.zabici < 7 and limit < 2600:
		limit += 1
		var c: Goblin = main.najblizszy(30.0)
		if c:
			var d := c.global_position - g.global_position
			g.ster = Vector2(d.x, d.z).normalized() if Vector2(d.x, d.z).length() > 1.9 else Vector2.ZERO
			if d.length() < 2.6:
				if not g.atak("miazdz") and not g.atak("ciezki"):
					g.atak("lekki")
		else:
			g.ster = Vector2.ZERO
		g.zycie = maxf(g.zycie, 60.0)
		await _klatki(1)
		if not zr and g.cios != "" and g.trafil:
			zr = true
			await _zrzut("5_cios")
	g.ster = Vector2.ZERO
	w["zabici"] = main.zabici
	w["beczki_rozbite"] = main.beczki.filter(func(b): return not b.cala).size()
	w["fala"] = main.fala
	w["zycie"] = int(g.zycie)
	await _klatki(20)
	await _zrzut("6_po_walce")
	g.zycie = 1.0
	g.oberwij(50, g.global_position + Vector3(0, 0, 1))
	await _klatki(90)
	await _zrzut("7_smierc")
	w["obiekty_rysowane"] = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	w["trojkaty"] = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	var ok: bool = w.zabici >= 7 and w.beczki_rozbite >= 1 and w.droga > 0.5 and g.zycie == 0
	w["ok"] = ok
	print("WYNIK ", JSON.stringify(w))
	get_tree().quit(0 if ok else 1)
