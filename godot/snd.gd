extends Node
# Dźwięk: nagrane odgłosy w kilku wersjach, muzyka z płynnym przejściem, osobne głośności.

const SZYNY := {"ogolna": "Master", "muzyka": "Muzyka", "otoczenie": "Otoczenie", "efekty": "Efekty", "kroki": "Kroki"}
var bank := {}
var ost := {}
var gracze: Array[AudioStreamPlayer] = []
var nr := 0
var scena_ := ""
var muz: AudioStreamPlayer
var tlo: AudioStreamPlayer
var war: AudioStreamPlayer
var war_k := ""
var czas := 0.0
var opozn: Array = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for s in ["Muzyka", "Otoczenie", "Efekty", "Kroki"]:
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, s)
		AudioServer.set_bus_send(i, "Master")
	var li := AudioEffectHardLimiter.new()
	li.ceiling_db = -0.8
	AudioServer.add_bus_effect(0, li)
	var pliki := {}
	for f in DirAccess.get_files_at("res://dzwieki"):
		var n := f.trim_suffix(".import").trim_suffix(".remap")
		if n.ends_with(".mp3"):
			pliki[n] = 1
	for n: String in pliki:
		var k := n.trim_suffix(".mp3").rstrip("0123456789")
		if not bank.has(k):
			bank[k] = []
		bank[k].append(load("res://dzwieki/" + n))
	for i in 28:
		var p := AudioStreamPlayer.new()
		p.bus = "Efekty"
		add_child(p)
		gracze.append(p)
	muz = _pl("Muzyka")
	tlo = _pl("Otoczenie")
	war = _pl("Muzyka")
	poziomy()


func _pl(b: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = b
	p.volume_db = -80.0
	add_child(p)
	return p


func poziomy() -> void:
	for k: String in SZYNY:
		var v: float = float(Dane.opcje.v[k]) / 100.0
		var i := AudioServer.get_bus_index(SZYNY[k])
		var baza: float = {"ogolna": 1.0, "muzyka": 0.62, "otoczenie": 0.55, "efekty": 0.95, "kroki": 0.95}[k]
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(0.0001, v * v * baza)))
		if k == "ogolna":
			AudioServer.set_bus_mute(i, bool(Dane.opcje.cisza) or v <= 0.0)
		else:
			AudioServer.set_bus_mute(i, v <= 0.0)


func _process(dt: float) -> void:
	czas += dt
	for i in range(opozn.size() - 1, -1, -1):
		opozn[i][0] -= dt
		if opozn[i][0] <= 0:
			var o = opozn[i]
			opozn.remove_at(i)
			sfx(o[1], o[2], 0.0, o[3], o[4])


func sfx(k: String, g := 1.0, op := 0.0, rate := 1.0, szyna := "Efekty") -> void:
	if op > 0.02:
		opozn.append([op, k, g, rate, szyna])
		return
	var v = bank.get(k)
	if v == null or czas - float(ost.get(k, -1.0)) < 0.035:
		return
	ost[k] = czas
	var i := randi() % int(v.size())
	if v.size() > 1 and i == int(ost.get(k + "#", -1)):
		i = (i + 1) % int(v.size())
	ost[k + "#"] = i
	var p := gracze[nr]
	nr = (nr + 1) % gracze.size()
	p.stream = v[i]
	p.bus = szyna
	p.pitch_scale = maxf(0.05, rate * randf_range(0.94, 1.06))
	p.volume_db = linear_to_db(maxf(0.001, g * randf_range(0.88, 1.05)))
	p.play()


func play(k: String) -> void:
	sfx(k, {"ui": 0.6, "holy": 0.8}.get(k, 1.0))


func krok(kto: String, grunt: String, a: float, b: float, q := 1.0, qg := 1.0) -> void:
	sfx("stopa_" + kto, a * 0.5, 0.0, q, "Kroki")
	sfx("grunt_" + grunt, b * 0.5, 0.0, qg, "Kroki")


func _glos(p: AudioStreamPlayer, do_: float, t: float, stop := false) -> void:
	if p.has_meta("tw"):
		var s: Tween = p.get_meta("tw")
		if s:
			s.kill()
	var tw := create_tween()
	tw.tween_property(p, "volume_db", do_, t).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT if do_ > -40.0 else Tween.EASE_IN)
	if stop:
		tw.tween_callback(p.stop)
	p.set_meta("tw", tw)


func _petla(n: String) -> AudioStream:
	var s: AudioStreamOggVorbis = load("res://dzwieki/%s.ogg" % n)
	s.loop = true
	return s


func scena(n: String) -> void:
	if scena_ == n:
		return
	scena_ = n
	muz.stream = _petla("muz_" + n)
	muz.volume_db = -50.0
	muz.play()
	_glos(muz, -80.0 if war_k != "" else 0.0, 3.0)
	tlo.stream = _petla("tlo_las" if n == "las" else "tlo_lochy")
	tlo.volume_db = -50.0
	tlo.play()
	_glos(tlo, -1.0, 3.0)


func walka(on: bool, boss := false) -> void:
	var k := ("muz_boss" if boss else "muz_walka") if on else ""
	if on and war_k == "muz_boss":
		return
	if k == war_k:
		return
	war_k = k
	if on:
		war.stream = _petla(k)
		war.volume_db = -50.0
		war.play()
		_glos(war, 0.0, 0.9)
		_glos(muz, -80.0, 1.4)
	else:
		_glos(war, -60.0, 3.5, true)
		_glos(muz, 0.0, 4.0)


func uspij(tak: bool) -> void: # gra w tle milczy
	AudioServer.set_bus_mute(0, tak or bool(Dane.opcje.cisza))
	for p in [muz, tlo, war]:
		p.stream_paused = tak
