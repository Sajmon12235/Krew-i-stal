class_name Menu
extends Control
# Wszystkie okna: tytuł, wybór bohatera, zapisy, opcje, torba i rozwój, handlarz, pauza, śmierć, zwycięstwo.

const AUTORZY := "Paladyn: model z Meshy AI, zmieniony; we wcześniejszych wersjach „The Forgotten Knight”, dark_igorek (CC BY 4.0)\nDemoniczny Rycerz: model z Meshy AI, zmieniony; we wcześniejszych wersjach „DRAGON NEMESIS // The Infernal Wyrm”, Atahan3D (CC BY 4.0)\nGoblin: Anton 3D (CC BY 4.0), zmieniony\nWilk: iRahulRajput (CC BY 4.0), zmieniony\nMuzyka strażników: „Colossal Boss Battle Theme”, Matthew Pablo, www.matthewpablo.com (CC BY 3.0)\nMuzyka: Juhani Junkala, yd, congusbongus (CC0)\nSilnik: Godot Engine (MIT), godotengine.org"
const GRAF := [["wysoka", "Wysoka", "Najostrzejszy obraz i miękkie cienie. Na mocne telefony."], ["srednia", "Średnia", "Dobry wygląd i płynność. Pasuje do większości telefonów."], ["niska", "Niska", "Najpłynniej i oszczędza baterię."]]
const GLOS := [["ogolna", "Ogólna"], ["muzyka", "Muzyka"], ["otoczenie", "Otoczenie"], ["efekty", "Walka i efekty"], ["kroki", "Kroki"]]
const CECHY := {"orc": [["Życie", 80], ["Siła", 95], ["Zasięg", 35]], "elf": [["Życie", 60], ["Siła", 70], ["Zasięg", 100]], "pal": [["Życie", 100], ["Siła", 75], ["Zasięg", 35]], "dem": [["Życie", 88], ["Siła", 90], ["Zasięg", 55]]}
var G
var ekran := ""
var z_ekranu := ""
var karta := "eq"
var wyb := ""              # wybrany przedmiot: e<miejsce> albo i<numer>
var usun_k := ""
var potw := false
var obr := -1
var dotyk := {}
var rozstaw := 0.0
var przewin := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = _motyw()
	G.akt.zmiana.connect(func():
		if ekran == "aktual" or ekran == "tytul":
			rysuj())


func _pud(tlo: Color, br: Color, g := 2, m := 14) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = tlo
	s.border_color = br
	s.set_border_width_all(g)
	s.set_corner_radius_all(3)
	s.content_margin_left = m
	s.content_margin_right = m
	s.content_margin_top = m * 0.6
	s.content_margin_bottom = m * 0.6
	return s


func _st(n: String, duzy := false) -> StyleBoxTexture: # kute żelazo z grafiki
	var s := StyleBoxTexture.new()
	s.texture = load("res://grafika/g_%s_%s.png" % ["duzy" if duzy else "maly", n])
	var x := 52.0 if duzy else 18.0
	var y := 40.0 if duzy else 18.0
	s.texture_margin_left = x
	s.texture_margin_right = x
	s.texture_margin_top = y
	s.texture_margin_bottom = y
	s.content_margin_left = 40.0 if duzy else 18.0
	s.content_margin_right = s.content_margin_left
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s


func _duzy(t: String, f: Callable, glowny := false, w := 30) -> Button: # przyciski przy ognisku
	var b := _prz(t, f, glowny, 84)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.clip_text = true
	b.add_theme_font_override("font", Dane.czc_b)
	b.add_theme_font_size_override("font_size", w)
	b.add_theme_color_override("font_outline_color", Color(0.05, 0.02, 0.015, 0.95))
	b.add_theme_constant_override("outline_size", 7)
	b.add_theme_color_override("font_color", Color("ffe6b8") if glowny else Color("e8d3a6"))
	for q in ["normal", "hover"]:
		b.add_theme_stylebox_override(q, _st("glowny" if glowny else "zwykly", true))
	b.add_theme_stylebox_override("pressed", _st("wcisniety", true))
	return b


func _motyw() -> Theme:
	var t := Theme.new()
	t.default_font = Dane.czc
	t.default_font_size = 20
	t.set_color("font_color", "Label", Color("d9cbb0"))
	t.set_stylebox("normal", "Button", _st("zwykly"))
	t.set_stylebox("hover", "Button", _st("zwykly"))
	t.set_stylebox("pressed", "Button", _st("wcisniety"))
	t.set_stylebox("disabled", "Button", _st("slaby"))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", Color("f0dfb8"))
	t.set_color("font_hover_color", "Button", Color("fff0d0"))
	t.set_color("font_pressed_color", "Button", Color("fff0d0"))
	t.set_color("font_disabled_color", "Button", Color("6d6151"))
	t.set_font_size("font_size", "Button", 21)
	t.set_stylebox("panel", "PanelContainer", _pud(Color(0.055, 0.038, 0.034, 0.97), Color("6b4e2e"), 2, 22))
	var tr := _pud(Color(0.12, 0.09, 0.07), Color("5a4228"), 1, 0)
	tr.content_margin_top = 6
	tr.content_margin_bottom = 6
	t.set_stylebox("slider", "HSlider", tr)
	var pe := _pud(Color("8d1c14"), Color("c0782f"), 1, 0)
	pe.content_margin_top = 6
	pe.content_margin_bottom = 6
	t.set_stylebox("grabber_area", "HSlider", pe)
	t.set_stylebox("grabber_area_highlight", "HSlider", pe)
	var im := Image.create_empty(34, 34, false, Image.FORMAT_RGBA8)
	for y in 34:
		for x in 34:
			var d := Vector2(x - 16.5, y - 16.5).length()
			if d < 16.5:
				im.set_pixel(x, y, Color("e6b765") if d < 13 else Color("5a3a1a"))
	var gr := ImageTexture.create_from_image(im)
	for n in ["grabber", "grabber_highlight", "grabber_disabled"]:
		t.set_icon(n, "HSlider", gr)
	return t


# ---------- klocki ----------
func _nap(t: String, w := 20, k := Color("d9cbb0"), srod := false) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", w)
	l.add_theme_color_override("font_color", k)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if srod:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _prz(t: String, f: Callable, glowny := false, wys := 56) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(0, wys)
	b.focus_mode = Control.FOCUS_NONE
	if glowny:
		b.add_theme_stylebox_override("normal", _st("glowny"))
		b.add_theme_stylebox_override("hover", _st("glowny"))
	b.pressed.connect(func():
		Snd.play("ui")
		f.call())
	return b


func _vb(o := 10) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", o)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return v


func _hb(o := 10) -> HBoxContainer:
	var v := HBoxContainer.new()
	v.add_theme_constant_override("separation", o)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return v


func _okno(szer: float, wys: float, tyt: String, zamk: Callable) -> VBoxContainer: # wyśrodkowane okno z przewijaną treścią
	var tlo := ColorRect.new()
	tlo.color = Color(0, 0, 0, 0.35 if ekran == "smierc" else 0.55)
	add_child(tlo)
	tlo.size = get_viewport_rect().size
	var p := PanelContainer.new()
	var s := get_viewport_rect().size
	var w := minf(szer, s.x - 40)
	var h := minf(wys, s.y - 28)
	p.position = Vector2((s.x - w) / 2, (s.y - h) / 2)
	p.size = Vector2(w, h)
	add_child(p)
	var v := _vb(12)
	p.add_child(v)
	var g := _hb()
	v.add_child(g)
	g.add_child(_nap(tyt, 28, Color("f0d9a8")))
	if zamk.is_valid():
		var x := _prz("×", zamk, false, 48)
		x.custom_minimum_size = Vector2(56, 48)
		x.add_theme_font_size_override("font_size", 28)
		g.add_child(x)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var t := _vb(10)
	sc.add_child(t)
	var kl := ekran + karta
	if przewin.has(kl):
		sc.set_deferred("scroll_vertical", przewin[kl])
	sc.get_v_scroll_bar().value_changed.connect(func(q): przewin[kl] = int(q))
	return t


func pokaz(e: String) -> void:
	if e != ekran:
		przewin.clear()
		potw = false
		usun_k = ""
	ekran = e
	rysuj()
	G.pauza = e != "" and e != "smierc" and G.tryb == "gra"
	mouse_filter = Control.MOUSE_FILTER_STOP if e != "" and e != "wybor" else Control.MOUSE_FILTER_IGNORE


func wstecz() -> void:
	match ekran:
		"":
			if G.tryb == "gra" and G.P.st != "dead":
				pokaz("menu")
		"wybor", "zapisy", "autorzy", "aktual":
			G.lob_wyb = ""
			pokaz("tytul" if G.tryb == "tytul" else "menu")
		"opcje":
			pokaz(z_ekranu)
		"menu", "torba", "sklep", "wygrana":
			pokaz("")
		"tytul":
			get_tree().quit()


func rysuj() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	match ekran:
		"tytul": _tytul()
		"wybor": _wybor()
		"zapisy": _zapisy()
		"opcje": _opcje()
		"menu": _menu()
		"torba": _torba()
		"sklep": _sklep()
		"smierc": _smierc()
		"wygrana": _wygrana()
		"autorzy": _autorzy()
		"aktual": _aktual()


# ---------- tytuł ----------
func _lewa(szer: float) -> VBoxContainer:
	var g := GradientTexture2D.new()
	var gr := Gradient.new()
	gr.colors = PackedColorArray([Color(0.015, 0.01, 0.01, 0.86), Color(0, 0, 0, 0)])
	g.gradient = gr
	var t := TextureRect.new()
	t.texture = g
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(t)
	t.size = get_viewport_rect().size * Vector2(0.72, 1)
	var v := _vb(12)
	v.position = Vector2(56, 24)
	v.size = Vector2(szer, get_viewport_rect().size.y - 48)
	add_child(v)
	return v


func _odstep() -> Control:
	var c := Control.new()
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


func _tytul() -> void:
	var v := _lewa(minf(660, get_viewport_rect().size.x * 0.52))
	var l := TextureRect.new()
	l.texture = load("res://grafika/logo.png")
	l.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	l.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	l.custom_minimum_size = Vector2(v.size.x, v.size.x * 0.33)
	v.add_child(l)
	v.add_child(_odstep())
	var naj = null
	for c: String in Dane.CAST:
		var h = Rzeczy.wczytaj(c)
		if h and (naj == null or h.get("kiedy", 0) > naj.get("kiedy", 0)):
			naj = h
	if naj:
		v.add_child(_duzy("Kontynuuj: %s, poziom %d" % [Dane.D.HEROES[naj.cls].n, naj.lvl], func(): G.zacznij(naj), true, 27))
	var rz := [["Nowa gra", func():
		G.lob_wyb = Dane.opcje.bohater
		pokaz("wybor"), naj == null]]
	if naj:
		rz.append(["Zapisane gry", func(): pokaz("zapisy"), false])
	_rzad(v, rz, 28)
	var nw: bool = G.akt.stan in ["jest", "gotowe"]
	_rzad(v, [["Opcje", func():
		z_ekranu = "tytul"
		pokaz("opcje"), false], ["Nowa wersja!" if nw else "Aktualizacja", func():
		pokaz("aktual")
		if not G.akt.stan in ["jest", "gotowe"]:
			G.akt.sprawdz(), nw]], 28)
	_rzad(v, [["Autorzy", func(): pokaz("autorzy"), false], ["Wyjdź z gry", func(): get_tree().quit(), false]], 28)


func _rzad(v: VBoxContainer, l: Array, w: int) -> void:
	var h := _hb(12)
	v.add_child(h)
	for q in l:
		h.add_child(_duzy(q[0], q[1], q[2], w))


func _wybor() -> void:
	var k: String = G.lob_wyb
	var c: Dictionary = Dane.D.HEROES[k]
	var s := get_viewport_rect().size
	var v := _lewa(450)
	v.add_child(_odstep())
	v.add_child(_nap(c.n, 38, Color("f0d9a8")))
	v.add_child(_nap(c.sub, 19, Color("b9a98c")))
	for q in CECHY[k]:
		var h := _hb()
		var n := _nap(q[0], 18)
		n.size_flags_horizontal = Control.SIZE_FILL
		n.custom_minimum_size.x = 80
		h.add_child(n)
		var p := ProgressBar.new()
		p.value = q[1]
		p.show_percentage = false
		p.custom_minimum_size.y = 12
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		p.add_theme_stylebox_override("background", _pud(Color(0.1, 0.07, 0.06), Color("4a3622"), 1, 0))
		p.add_theme_stylebox_override("fill", _pud(Color("a3281a"), Color("d08a4a"), 1, 0))
		h.add_child(p)
		v.add_child(h)
	v.add_child(_nap(c.intro, 17, Color("cbbd9f")))
	var st = Rzeczy.wczytaj(k)
	if st:
		v.add_child(_duzy("Kontynuuj, poziom %d" % st.lvl, func(): G.zacznij(st), true, 26))
	v.add_child(_duzy("Zacznij grę" if not potw else "Usunąć stary zapis?", func():
		if st and not potw:
			potw = true
			rysuj()
			return
		G.zacznij(Rzeczy.nowy(k)), st == null, 26))
	v.add_child(_duzy("Wróć do ogniska", wstecz, false, 26))
	for q in [["‹", -1, 0.48], ["›", 1, 0.94]]:
		var b := _prz(q[0], func():
			potw = false
			G.lob_wyb = Dane.CAST[(Dane.CAST.find(k) + q[1] + 4) % 4]
			rysuj(), false, 84)
		b.add_theme_font_size_override("font_size", 40)
		b.position = Vector2(s.x * q[2] - 32, s.y / 2 - 42)
		b.size = Vector2(64, 84)
		add_child(b)


func _unhandled_input(e: InputEvent) -> void: # obracanie i przybliżanie bohatera
	if ekran != "wybor":
		return
	if e is InputEventScreenTouch:
		if e.pressed:
			dotyk[e.index] = e.position
		else:
			dotyk.erase(e.index)
		rozstaw = 0.0
	elif e is InputEventScreenDrag and dotyk.has(e.index):
		if dotyk.size() == 1:
			G.lob_yaw -= e.relative.x * 0.0085
			G.lob_pit = clampf(G.lob_pit + e.relative.y * 0.004, -0.12, 1.1)
		dotyk[e.index] = e.position
		if dotyk.size() == 2:
			var q := dotyk.values()
			var d: float = q[0].distance_to(q[1])
			if rozstaw > 8:
				G.lob_d = clampf(G.lob_d * rozstaw / d, 1.6, 8)
			rozstaw = d


func _czas(t: float) -> String:
	var m := int(t / 60)
	return "%d min gry" % m if m < 60 else "%d godz. %d min gry" % [m / 60, m % 60]


func _zapisy() -> void:
	var v := _okno(760, 600, "Zapisane gry", wstecz)
	for c: String in Dane.CAST:
		var h := _hb(12)
		v.add_child(h)
		var st = Rzeczy.wczytaj(c)
		var o := _vb(2)
		o.add_child(_nap(Dane.D.HEROES[c].n, 23, Color("f0d9a8")))
		o.add_child(_nap("Poziom %d · %s · %s · %d zł" % [st.lvl, Rzeczy.miejsce(st.loc), _czas(st.time), st.gold] if st else "Brak zapisu", 17, Color("a99a80")))
		h.add_child(o)
		if st and usun_k == c:
			h.add_child(_prz("Usuń na zawsze", func():
				Rzeczy.usun(c)
				usun_k = ""
				rysuj(), true))
			h.add_child(_prz("Nie", func():
				usun_k = ""
				rysuj()))
		elif st:
			h.add_child(_prz("Graj", func(): G.zacznij(st), true))
			h.add_child(_prz("Usuń", func():
				usun_k = c
				rysuj()))
		else:
			h.add_child(_prz("Nowa gra", func():
				G.lob_wyb = c
				pokaz("wybor")))


func _opcje() -> void:
	var v := _okno(820, 660, "Opcje", wstecz)
	v.add_child(_nap("Jakość grafiki", 22, Color("e6cf9c")))
	var h := _hb()
	v.add_child(h)
	var opis := ""
	for g in GRAF:
		var a: bool = Dane.opcje.graf == g[0]
		if a:
			opis = g[2]
		var b := _prz(g[1], func():
			Dane.opcje.graf = g[0]
			Dane.zapisz_opcje()
			G.jakosc()
			rysuj(), a)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(b)
	v.add_child(_nap(opis, 17, Color("a99a80")))
	v.add_child(_nap("Głośność", 22, Color("e6cf9c")))
	for g in GLOS:
		var w := _hb(14)
		v.add_child(w)
		var n := _nap(g[1], 19)
		n.size_flags_horizontal = Control.SIZE_FILL
		n.custom_minimum_size.x = 160
		w.add_child(n)
		var s := HSlider.new()
		s.max_value = 100
		s.step = 5
		s.value = Dane.opcje.v[g[0]]
		s.custom_minimum_size = Vector2(200, 44)
		s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		w.add_child(s)
		var pr := _nap("%d%%" % s.value, 19)
		pr.size_flags_horizontal = Control.SIZE_FILL
		pr.custom_minimum_size.x = 64
		w.add_child(pr)
		s.value_changed.connect(func(q: float):
			Dane.opcje.v[g[0]] = int(q)
			pr.text = "%d%%" % q
			Snd.poziomy())
		s.drag_ended.connect(func(_z):
			Dane.zapisz_opcje()
			if g[0] == "kroki":
				Snd.krok("orc", "ziemia", 1, 0.8)
			elif g[0] == "efekty":
				Snd.sfx("miecz", 0.7)
			elif g[0] == "ogolna":
				Snd.play("ui"))
	v.add_child(_prz("Dźwięk: wyłączony" if Dane.opcje.cisza else "Dźwięk: włączony", func():
		Dane.opcje.cisza = not Dane.opcje.cisza
		Dane.zapisz_opcje()
		Snd.poziomy()
		rysuj()))
	v.add_child(_prz("Licznik klatek: włączony" if Dane.opcje.kl else "Licznik klatek: wyłączony", func():
		Dane.opcje.kl = not Dane.opcje.kl
		Dane.zapisz_opcje()
		rysuj()))


func _autorzy() -> void:
	var v := _okno(860, 520, "Autorzy", wstecz)
	v.add_child(_nap(AUTORZY, 18, Color("cbbd9f")))


var _pasek: ProgressBar


func _aktual() -> void:
	var a: Aktual = G.akt
	var v := _okno(620, 440, "Aktualizacja", wstecz)
	v.add_child(_nap("Masz wersję %s" % a.moja.nazwa, 20))
	match a.stan:
		"sprawdza":
			v.add_child(_nap("Sprawdzam na GitHubie…", 20, Color("e6cf9c")))
		"brak":
			v.add_child(_nap("To najnowsza wersja.", 22, Color("8fd36a")))
		"jest", "gotowe":
			v.add_child(_nap("Jest nowa wersja %s" % a.nowa.nazwa, 24, Color("8fd36a")))
			v.add_child(_nap(String(a.nowa.get("co", "")), 18, Color("cbbd9f")))
			if a.stan == "jest":
				v.add_child(_prz("Pobierz i zainstaluj (%d MB)" % roundi(float(a.nowa.get("bajty", 0)) / 1e6), a.pobierz, true))
			else:
				v.add_child(_prz("Zainstaluj", a.instaluj, true))
			v.add_child(_nap("Za pierwszym razem telefon zapyta o zgodę na instalowanie z tej aplikacji. Zezwól, wróć tu i naciśnij Zainstaluj. Zapisy zostają.", 17, Color("a99a80")))
		"pobiera":
			v.add_child(_nap("Pobieram wersję %s. Nie zamykaj gry." % a.nowa.nazwa, 20, Color("e6cf9c")))
			_pasek = ProgressBar.new()
			_pasek.max_value = 1.0
			_pasek.custom_minimum_size.y = 34
			_pasek.add_theme_stylebox_override("background", _pud(Color(0.1, 0.07, 0.06), Color("4a3622"), 1, 0))
			_pasek.add_theme_stylebox_override("fill", _pud(Color("a3281a"), Color("d08a4a"), 1, 0))
			v.add_child(_pasek)
		"blad":
			v.add_child(_nap(a.opis, 20, Color("e2674f")))
			v.add_child(_prz("Sprawdź jeszcze raz", a.sprawdz, true))
			v.add_child(_prz("Pobierz w przeglądarce", a.przegladarka))


func _process(_dt: float) -> void:
	if ekran == "aktual" and is_instance_valid(_pasek) and G.akt.stan == "pobiera":
		_pasek.value = G.akt.postep


func _menu() -> void:
	var v := _okno(480, 520, "Pauza", wstecz)
	v.add_child(_prz("Wróć do gry", func(): pokaz(""), true))
	var z := _prz("Zapisz grę", func(): pass)
	z.pressed.connect(func(): z.text = "Zapisano: " + String(G.HC.n) if Rzeczy.zapisz(G.H) else "Nie udało się zapisać")
	v.add_child(z)
	v.add_child(_prz("Opcje", func():
		z_ekranu = "menu"
		pokaz("opcje")))
	v.add_child(_prz("Autorzy", func(): pokaz("autorzy")))
	v.add_child(_prz("Zakończ i wróć do ogniska", func(): G.do_tytulu()))
	v.add_child(_nap("Gra zapisuje się też sama: przy wejściu na piętro, po awansie i po znalezieniu przedmiotu.", 16, Color("a99a80"), true))


# ---------- torba ----------
func _fmt(x: float) -> String:
	return ("%.1f" % x).replace(".0", "").replace(".", ",")


func _slot(it, id: String, s: String, w := 78) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(w, w)
	b.focus_mode = Control.FOCUS_NONE
	var kr := Color("4a3826")
	if it:
		kr = Color(Dane.D.RAR[int(it.r)].c)
	var zazn := wyb == id
	for n in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(n, _pud(Color(kr.r * 0.16, kr.g * 0.14, kr.b * 0.13, 0.95) if it else Color(0.07, 0.05, 0.045, 0.9), Color("ffe2a0") if zazn else kr.darkened(0.0 if it else 0.2), 3 if zazn else 2, 4))
	var t := TextureRect.new()
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.set_anchors_preset(Control.PRESET_FULL_RECT)
	t.offset_left = 6
	t.offset_top = 6
	t.offset_right = -6
	t.offset_bottom = -6
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if it:
		t.texture = Rzeczy.obraz(G.HERO, it)
	elif s != "":
		t.texture = Dane.ikona(s, G.HERO)
		t.modulate = Color(0.6, 0.48, 0.34, 0.45)
		t.offset_left = 20
		t.offset_top = 20
		t.offset_right = -20
		t.offset_bottom = -20
	b.add_child(t)
	if it and id[0] == "i" and Rzeczy.lepszy(G.H, it):
		var l := Label.new()
		l.text = "▲"
		l.position = Vector2(w - 26, 2)
		l.add_theme_font_size_override("font_size", 16)
		l.add_theme_color_override("font_color", Color("8fd36a"))
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(l)
	b.pressed.connect(func():
		if it:
			wyb = id
			Snd.play("ui")
			rysuj())
	return b


func _opis(v: VBoxContainer, it: Dictionary, zal: bool, cz := true) -> void:
	var r: Dictionary = Dane.D.RAR[int(it.r)]
	if cz:
		v.add_child(_nap(it.n, 23, Color(r.c)))
	v.add_child(_nap("%s · %s · poziom %d · moc %d" % [r.n, Rzeczy.nazwa_miejsca(G.HERO, it.s), it.l, Rzeczy.moc(it)], 16, Color("a99a80")))
	var l := []
	if it.s == "axe":
		l.append("%d–%d obrażeń" % [it.b[0], it.b[1]])
	elif it.has("b"):
		l.append("%d pancerza" % it.b)
	if it.has("blk"):
		l.append("%d wytrzymałości bloku" % it.blk)
	for k: String in it.a:
		l.append("%s +%d%s" % [Dane.D.AFF[k][0], it.a[k], Dane.D.AFF[k][1]])
	v.add_child(_nap("\n".join(l), 18))
	if it.has("d"):
		v.add_child(_nap(it.d, 17, Color("ef9a56")))
	var c = G.H.eq[it.s]
	if not zal and c and Rzeczy.znak(it) > 0:
		var d := Rzeczy.znak(it) - Rzeczy.znak(c)
		v.add_child(_nap("%s%s %s względem noszonego" % ["+" if d >= 0 else "", _fmt(d), "średnich obrażeń" if it.s == "axe" else "pancerza"], 17, Color("8fd36a") if d >= 0 else Color("e2674f")))


func _torba() -> void:
	var H: Dictionary = G.H
	G.licz()
	var D: Dictionary = G.D
	var v := _okno(1240, 700, "Ekwipunek" if karta == "eq" else "Rozwój", wstecz)
	var t := _hb()
	v.add_child(t)
	for q in [["eq", "Ekwipunek"], ["ch", "Rozwój" + (" (%d)" % (H.pts + H.tp) if H.pts + H.tp > 0 else "")]]:
		var b := _prz(q[1], func():
			karta = q[0]
			rysuj(), karta == q[0], 46)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.add_child(b)
	if karta == "ch":
		_rozwoj(v, H, D)
		return
	var d := _hb(20)
	v.add_child(d)
	var lewa := _vb(8)
	lewa.size_flags_horizontal = Control.SIZE_FILL
	lewa.custom_minimum_size.x = 372
	var ram := PanelContainer.new() # postać z założonym sprzętem, do obracania palcem
	var rs := StyleBoxFlat.new()
	rs.bg_color = Color(0.085, 0.07, 0.065)
	rs.border_color = Color(0.36, 0.27, 0.17)
	rs.set_border_width_all(2)
	rs.set_corner_radius_all(6)
	rs.set_content_margin_all(3)
	ram.add_theme_stylebox_override("panel", rs)
	ram.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	d.add_child(ram)
	var pod := Podglad.new()
	ram.add_child(pod)
	pod.zbuduj(G, Vector2(320, 372))
	d.add_child(lewa)
	var gr := GridContainer.new()
	gr.columns = 4
	gr.add_theme_constant_override("h_separation", 12)
	lewa.add_child(gr)
	for s in ["axe", "off", "helm", "armor", "boots", "amulet", "ring"]:
		var o := VBoxContainer.new()
		o.add_child(_slot(H.eq[s], "e" + s, s, 80))
		o.add_child(_nap(Rzeczy.nazwa_miejsca(G.HERO, s), 14, Color("a99a80"), true))
		gr.add_child(o)
	lewa.add_child(_nap("Obrażenia %s–%s\nŻycie %d     Złoto %d\nPancerz %d (−%d%%)\nKrytyk %s%%%s" % [_fmt(D.lo * D.dm), _fmt(D.hi * D.dm), D.hp, H.gold, D.arm, roundi(D.red * 100), _fmt(D.crit), "" if G.HC.get("nosh", false) else "     Blok %d" % D.blk], 17))
	var pr := _vb(8)
	pr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	d.add_child(pr)
	var it = null
	var nr := -1
	if wyb.begins_with("e"):
		it = H.eq.get(wyb.substr(1))
	elif wyb.begins_with("i"):
		for i in H.inv.size():
			if "i%d" % int(H.inv[i].id) == wyb:
				it = H.inv[i]
				nr = i
	if it:
		_opis(pr, it, nr < 0)
		var h := _hb()
		pr.add_child(h)
		if nr >= 0:
			h.add_child(_prz("Załóż", func():
				var st = H.eq[it.s]
				H.eq[it.s] = it
				if st:
					H.inv[nr] = st
				else:
					H.inv.remove_at(nr)
				wyb = "e" + String(it.s)
				_zmiana("item"), true))
			h.add_child(_prz("Rozbij za %d zł" % Rzeczy.cena(it), func():
				H.gold += Rzeczy.cena(it)
				H.inv.remove_at(nr)
				wyb = ""
				_zmiana("gold")))
		elif it.s != "axe" and it.s != "off":
			h.add_child(_prz("Zdejmij", func():
				if H.inv.size() < 24:
					H.inv.append(it)
					H.eq[it.s] = null
					wyb = "i%d" % int(it.id)
					_zmiana("item")))
		else:
			pr.add_child(_nap("Tego nie da się zdjąć, tylko wymienić.", 16, Color("a99a80")))
	else:
		pr.add_child(_nap("Wybierz przedmiot, żeby zobaczyć jego cechy. Strzałka ▲ oznacza lepszy od noszonego.", 18, Color("a99a80")))
	v.add_child(_nap("Torba, %d z 24" % H.inv.size(), 20, Color("e6cf9c")))
	var g2 := GridContainer.new()
	g2.columns = 12
	g2.add_theme_constant_override("h_separation", 8)
	g2.add_theme_constant_override("v_separation", 8)
	v.add_child(g2)
	for i in 24:
		var x = H.inv[i] if i < H.inv.size() else null
		g2.add_child(_slot(x, "i%d" % int(x.id) if x else "x%d" % i, "", 78))
	v.add_child(_prz("Rozbij zwykłe i magiczne", func():
		var z := 0
		var zost := []
		for x in H.inv:
			if int(x.r) > 1:
				zost.append(x)
			else:
				z += Rzeczy.cena(x)
		if z:
			H.inv = zost
			H.gold += z
			wyb = ""
			_zmiana("gold"), false, 50))


func _zmiana(dz: String) -> void:
	Snd.play(dz)
	var m: float = G.D.hp
	G.licz()
	if G.D.hp > m:
		G.P.hp += G.D.hp - m
	G.ubierz()
	Rzeczy.zapisz(G.H)
	rysuj()


func _rozwoj(v: VBoxContainer, H: Dictionary, D: Dictionary) -> void:
	var d := _hb(26)
	v.add_child(d)
	var a := _vb(8)
	var b := _vb(8)
	d.add_child(a)
	d.add_child(b)
	a.size_flags_stretch_ratio = 0.72
	a.add_child(_nap("Cechy, %d pkt do rozdania" % H.pts, 20, Color("e6cf9c")))
	for k: String in Dane.D.ST:
		_wiersz(a, null, "%s %d" % [Dane.D.ST[k][0], D[k]], Dane.D.ST[k][1], H.pts > 0, func():
			H.pts -= 1
			H.st[k] += 1
			_zmiana("item"))
	b.add_child(_nap("Umiejętności, %d pkt do rozdania" % H.tp, 20, Color("e6cf9c")))
	for k: String in G.SK:
		var s: Dictionary = G.SK[k]
		_wiersz(b, Dane.ikona(k, G.HERO), "%s · ranga %d" % [s.n, H.sk[k]], s.d + (" Koszt: %d Furii." % s.cost if s.cost else ""), H.tp > 0 and H.sk[k] < 10, func():
			H.tp -= 1
			H.sk[k] += 1
			_zmiana("item"))


func _wiersz(v: VBoxContainer, ik, a: String, b: String, moze: bool, f: Callable) -> void:
	var h := _hb(12)
	v.add_child(h)
	if ik:
		var t := TextureRect.new()
		t.texture = ik
		t.custom_minimum_size = Vector2(44, 44)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.modulate = Color("e0b56c")
		t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(t)
	var o := _vb(0)
	o.add_child(_nap(a, 19, Color("f0dfb8")))
	o.add_child(_nap(b, 15, Color("a99a80")))
	h.add_child(o)
	var p := _prz("+", f, moze, 52)
	p.custom_minimum_size.x = 56
	p.disabled = not moze
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(p)


# ---------- handlarz ----------
func _sklep() -> void:
	var H: Dictionary = G.H
	var dep: int = G.L.depth
	if G.sklep.is_empty():
		for i in 5:
			G.sklep.append(Rzeczy.zrob(H, maxi(int(H.lvl), roundi(dep * 1.5)), 2 if i < 1 else (1 if i < 4 else 0)))
		G.sklep.append(null)
	var v := _okno(900, 680, "Ślepy Handlarz · masz %d zł" % H.gold, wstecz)
	var cm := 14 + dep * 6
	_towar(v, Dane.ik.pot, "Mikstura życia", "Leczy 45%%. Masz %d z 9." % H.pot, Color("f0dfb8"), cm, H.gold >= cm and H.pot < 9, func():
		H.gold -= cm
		H.pot += 1
		_zmiana("gold"))
	var w: Dictionary = H.eq.axe
	var up: int = int(w.get("up", 0))
	var cu := roundi(45 * pow(1.5, up) * (1 + dep * 0.4))
	_towar(v, Rzeczy.obraz(G.HERO, w), "Przekucie broni" + (" (+%d)" % up if up else ""), "%s: +12%% obrażeń" % w.n, Color("f0dfb8"), cu, H.gold >= cu, func():
		H.gold -= cu
		w.up = up + 1
		w.b = [ceili(w.b[0] * 1.12), ceili(w.b[1] * 1.12)]
		_zmiana("gold"))
	for i in G.sklep.size():
		var it = G.sklep[i]
		if it == null:
			continue
		var c := roundi(Rzeczy.cena(it) * 3.2)
		var o := _towar(v, Rzeczy.obraz(G.HERO, it), it.n, "", Color(Dane.D.RAR[int(it.r)].c), c, H.gold >= c and H.inv.size() < 24, func():
			H.gold -= c
			H.inv.append(it)
			G.sklep[i] = null
			G.hud.nowe = true
			_zmiana("gold"))
		_opis(o, it, false, false)


func _towar(v: VBoxContainer, ob, a: String, b: String, k: Color, cena: int, moze: bool, f: Callable) -> VBoxContainer:
	var h := _hb(14)
	v.add_child(h)
	var t := TextureRect.new()
	t.texture = ob
	t.custom_minimum_size = Vector2(74, 74)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	h.add_child(t)
	var o := _vb(2)
	o.add_child(_nap(a, 21, k))
	if b != "":
		o.add_child(_nap(b, 17, Color("a99a80")))
	h.add_child(o)
	var p := _prz("%d zł" % cena, f, moze)
	p.custom_minimum_size.x = 120
	p.disabled = not moze
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(p)
	return o


# ---------- koniec ----------
func _smierc() -> void:
	var v := _okno(520, 330, String(G.HC.dead), Callable())
	v.add_child(_nap("Tracisz dziesiątą część złota. Doświadczenie i przedmioty zostają.", 18, Color("a99a80"), true))
	v.add_child(_prz("Wstań i walcz dalej", func():
		pokaz("")
		G.fade = 0.0
		G.wejdz(G.H.loc), true))
	v.add_child(_prz("Wróć do ogniska", func(): G.do_tytulu()))


var _o2 := false


func zwyciestwo(otch: bool) -> void:
	_o2 = otch
	pokaz("wygrana")
	Snd.play("legend")


func _wygrana() -> void:
	var H: Dictionary = G.H
	var v := _okno(720, 480, "Pan Otchłani nie żyje" if _o2 else "Król Kości nie żyje", wstecz)
	v.add_child(_nap("Azgaroth rozsypał się w popiół, a brama za tobą gaśnie. Tylko lochy pod zamkiem wciąż schodzą coraz niżej." if _o2 else String(G.HC.win) + " A daleko na południu, w Zapomnianej Świątyni, pękła pieczęć: brama Otchłani stoi otworem.", 20))
	v.add_child(_nap("Poziom postaci %d\nZabitych wrogów %d\nCzas %d min" % [H.lvl, H.kills, int(H.time / 60)], 18, Color("e6cf9c")))
	v.add_child(_prz("Graj dalej", func(): pokaz(""), true))
