extends Node3D
# Krew i Stal: próba w silniku Godot. Jedna sala lochu, ork, fale goblinów, beczki z fizyką.

const SZER := 26.0
const DLUG := 20.0
const WYS := 5.5

var gracz: Gracz
var hud: Hud
var kamera: Camera3D
var swiatlo: OmniLight3D
var gobliny: Array[Goblin] = []
var beczki: Array[Dictionary] = []
var fala := 0
var zabici := 0
var do_fali := 2.5
var wstrzas := 0.0
var czas := 0.0
var ognie: Array[OmniLight3D] = []
var muz_spokoj: AudioStreamPlayer
var muz_walka: AudioStreamPlayer
var odtwarzacze: Array[AudioStreamPlayer] = []
var nr_odtw := 0
var m_sciana: StandardMaterial3D
var m_podloga: StandardMaterial3D
var m_drewno: StandardMaterial3D
var m_zelazo: StandardMaterial3D
var m_krew: StandardMaterial3D
var miekka: GradientTexture2D
var dzwieki := {}


func _ready() -> void:
	randomize()
	_materialy()
	_swiat()
	_sala()
	_dzwiek()
	gracz = Gracz.new()
	gracz.main = self
	add_child(gracz)
	gracz.global_position = Vector3(0, 0.05, 5)
	kamera = Camera3D.new()
	kamera.fov = 44.0
	kamera.far = 70.0
	add_child(kamera)
	swiatlo = OmniLight3D.new() # łagodne światło przy bohaterze, żeby postacie były czytelne
	swiatlo.light_color = Color(1.0, 0.86, 0.68)
	swiatlo.light_energy = 2.6
	swiatlo.omni_range = 9.0
	swiatlo.omni_attenuation = 0.9
	add_child(swiatlo)
	_kamera(1.0)
	kamera.make_current()
	var w := CanvasLayer.new()
	add_child(w)
	hud = Hud.new()
	hud.main = self
	w.add_child(hud)
	if "--test" in OS.get_cmdline_user_args():
		var t := Proba.new()
		t.main = self
		add_child(t)
	print("KREWISTAL_GOTOWE ", RenderingServer.get_video_adapter_name())


func _tekstura(nazwa: String) -> ImageTexture:
	var t: Texture2D = load("res://tekstury/%s.jpg" % nazwa)
	var i := t.get_image()
	if i.is_compressed():
		i.decompress()
	i.generate_mipmaps()
	return ImageTexture.create_from_image(i)


func _mat(nazwa: String, skala: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = _tekstura(nazwa)
	m.normal_enabled = true
	m.normal_texture = _tekstura(nazwa + "_n")
	m.normal_scale = 1.0
	m.roughness_texture = _tekstura(nazwa + "_r")
	m.roughness = 1.0
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * skala
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


func _materialy() -> void:
	m_sciana = _mat("sciana", 0.26)
	m_sciana.albedo_color = Color(0.95, 0.88, 0.78)
	m_podloga = _mat("podloga", 0.17)
	m_podloga.albedo_color = Color(0.80, 0.72, 0.62)
	m_podloga.normal_scale = 0.8
	m_drewno = _mat("drewno", 0.9)
	m_drewno.uv1_world_triplanar = false
	m_zelazo = StandardMaterial3D.new()
	m_zelazo.albedo_color = Color(0.16, 0.14, 0.13)
	m_zelazo.metallic = 0.8
	m_zelazo.roughness = 0.5
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.45), Color(1, 1, 1, 0)])
	miekka = GradientTexture2D.new()
	miekka.gradient = g
	miekka.fill = GradientTexture2D.FILL_RADIAL
	miekka.fill_from = Vector2(0.5, 0.5)
	miekka.fill_to = Vector2(1.0, 0.5)
	miekka.width = 64
	miekka.height = 64
	m_krew = _mat_czastek(false)


func _mat_czastek(swieci: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.vertex_color_is_srgb = true
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = miekka
	if swieci:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	return m


func _swiat() -> void:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.012, 0.011, 0.016)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.62, 0.62, 0.72)
	e.ambient_light_energy = 0.5
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.tonemap_exposure = 1.15
	e.glow_enabled = true
	e.glow_intensity = 0.45
	e.glow_bloom = 0.04
	e.glow_hdr_threshold = 1.1
	e.fog_enabled = true
	e.fog_light_color = Color(0.10, 0.085, 0.10)
	e.fog_density = 0.006
	e.adjustment_enabled = true
	e.adjustment_contrast = 1.06
	e.adjustment_saturation = 1.05
	var we := WorldEnvironment.new()
	we.environment = e
	add_child(we)
	var k := DirectionalLight3D.new()
	k.rotation_degrees = Vector3(-58, 32, 0)
	k.light_color = Color(0.74, 0.80, 1.0)
	k.light_energy = 0.8
	k.shadow_enabled = true
	k.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	k.directional_shadow_max_distance = 34.0
	k.shadow_blur = 1.6
	add_child(k)


func _blok(roz: Vector3, poz: Vector3, m: Material, kolizja := true, siatka: Mesh = null) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.position = poz
	b.collision_layer = 1
	b.collision_mask = 0
	var mi := MeshInstance3D.new()
	if siatka == null:
		var bm := BoxMesh.new()
		bm.size = roz
		siatka = bm
	mi.mesh = siatka
	mi.material_override = m
	b.add_child(mi)
	if kolizja:
		var c := CollisionShape3D.new()
		var s := BoxShape3D.new()
		s.size = roz
		c.shape = s
		b.add_child(c)
	add_child(b)
	return b


func _sala() -> void:
	# podłoga w kaflach, żeby każdy kafel dostał własny zestaw świateł
	var bx := 4
	var bz := 3
	for i in bx:
		for j in bz:
			_blok(Vector3(SZER / bx, 1, DLUG / bz), Vector3((i + 0.5) * SZER / bx - SZER / 2, -0.5, (j + 0.5) * DLUG / bz - DLUG / 2), m_podloga)
	for i in bx:
		_blok(Vector3(SZER / bx, WYS, 1), Vector3((i + 0.5) * SZER / bx - SZER / 2, WYS / 2, -DLUG / 2 - 0.5), m_sciana)
	for s: float in [-1.0, 1.0]:
		for j in bz:
			_blok(Vector3(1, WYS, DLUG / bz), Vector3(s * (SZER / 2 + 0.5), WYS / 2, (j + 0.5) * DLUG / bz - DLUG / 2), m_sciana)
	# przednia ściana jest niska, żeby nie zasłaniała widoku; blokada jest wyższa
	_blok(Vector3(SZER, 0.7, 1), Vector3(0, 0.35, DLUG / 2 + 0.5), m_sciana)
	var bl := StaticBody3D.new()
	var bc := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(SZER, 6, 1)
	bc.shape = bs
	bl.add_child(bc)
	bl.position = Vector3(0, 3, DLUG / 2 + 0.5)
	add_child(bl)
	# podest z tronem
	_blok(Vector3(9, 0.25, 4.2), Vector3(0, 0.125, -8.0), m_sciana, false)
	_blok(Vector3(7, 0.5, 3.0), Vector3(0, 0.25, -8.5), m_sciana)
	_blok(Vector3(1.7, 0.7, 1.2), Vector3(0, 0.85, -8.9), m_sciana)
	_blok(Vector3(1.7, 2.9, 0.4), Vector3(0, 1.95, -9.6), m_sciana)
	for s: float in [-1.0, 1.0]:
		_blok(Vector3(0.35, 1.2, 1.2), Vector3(s * 0.95, 1.1, -8.9), m_sciana)
	# filary z bazą i głowicą
	for x: float in [-7.5, -2.8, 2.8, 7.5]:
		for z: float in [-4.2, 3.0]:
			if z > 0 and absf(x) < 4.0:
				continue
			var h := WYS if z < 0 else 2.2
			var c := CylinderMesh.new()
			c.top_radius = 0.42
			c.bottom_radius = 0.5
			c.height = h
			c.radial_segments = 14
			_blok(Vector3(0.9, h, 0.9), Vector3(x, h / 2, z), m_sciana, true, c)
			_blok(Vector3(1.35, 0.45, 1.35), Vector3(x, 0.22, z), m_sciana)
			_blok(Vector3(1.25, 0.4, 1.25), Vector3(x, h - 0.1, z), m_sciana, false)
	# pochodnie i misy ognia
	for p: Vector3 in [Vector3(-9.8, 2.5, -9.75), Vector3(-4.6, 2.5, -9.75), Vector3(4.6, 2.5, -9.75), Vector3(9.8, 2.5, -9.75), Vector3(-12.75, 2.5, 0.5), Vector3(12.75, 2.5, 0.5)]:
		_ogien(p, 0.75, false)
	_ogien(Vector3(-5.0, 0.95, 6.6), 1.15, true)
	_ogien(Vector3(5.0, 0.95, 6.6), 1.15, true)
	for p: Vector3 in [Vector3(-11.6, 0, -8.4), Vector3(-10.5, 0, -8.9), Vector3(-11.9, 0, -7.2), Vector3(11.6, 0, -8.4), Vector3(10.6, 0, -8.8), Vector3(-11.8, 0, 6.0), Vector3(-10.8, 0, 6.9), Vector3(11.7, 0, 5.6), Vector3(3.2, 0, 1.2), Vector3(-3.6, 0, 0.4)]:
		_beczka(p)


func _ogien(p: Vector3, moc: float, misa: bool) -> void:
	if misa:
		var c := CylinderMesh.new()
		c.top_radius = 0.55
		c.bottom_radius = 0.28
		c.height = 0.4
		_blok(Vector3(0.8, 0.9, 0.8), p + Vector3(0, -0.25, 0), m_zelazo, true, c)
		var n := CylinderMesh.new()
		n.top_radius = 0.09
		n.bottom_radius = 0.3
		n.height = 0.7
		_blok(Vector3.ONE, p + Vector3(0, -0.62, 0), m_zelazo, false, n)
	else:
		var c := CylinderMesh.new()
		c.top_radius = 0.13
		c.bottom_radius = 0.05
		c.height = 0.6
		_blok(Vector3.ONE, p + Vector3(0, -0.3, 0), m_zelazo, false, c)
	var f := CPUParticles3D.new()
	f.amount = 44 if misa else 26
	f.lifetime = 0.75
	f.preprocess = 1.0
	f.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	f.emission_sphere_radius = 0.26 if misa else 0.09
	f.direction = Vector3.UP
	f.spread = 12.0
	f.gravity = Vector3(0, 1.6, 0)
	f.initial_velocity_min = 0.6
	f.initial_velocity_max = 1.3
	f.scale_amount_min = 0.22 * moc
	f.scale_amount_max = 0.55 * moc
	var kr := Curve.new()
	kr.add_point(Vector2(0, 0.6))
	kr.add_point(Vector2(0.25, 1.0))
	kr.add_point(Vector2(1, 0.05))
	f.scale_amount_curve = kr
	var gr := Gradient.new()
	gr.offsets = PackedFloat32Array([0.0, 0.35, 0.75, 1.0])
	gr.colors = PackedColorArray([Color(1.0, 0.70, 0.28, 0.55), Color(1.0, 0.42, 0.10, 0.5), Color(0.75, 0.14, 0.03, 0.28), Color(0.15, 0.03, 0.0, 0.0)])
	f.color_ramp = gr
	var q := QuadMesh.new()
	q.material = _mat_czastek(true)
	f.mesh = q
	f.position = p + Vector3(0, 0.14 if misa else 0.0, 0)
	add_child(f)
	var o := OmniLight3D.new()
	o.position = p + Vector3(0, 1.25 if misa else 0.55, 0.5 if p.z < -9 else 0.0)
	if absf(p.x) > 12:
		o.position.x -= signf(p.x) * 0.5
	o.light_color = Color(1.0, 0.52, 0.22)
	o.light_energy = 3.4 * moc
	o.omni_range = 8.5 if misa else 7.5
	o.omni_attenuation = 1.2
	o.shadow_enabled = misa
	o.set_meta("moc", o.light_energy)
	o.set_meta("f", randf() * 9.0)
	add_child(o)
	ognie.append(o)


func _beczka(p: Vector3) -> void:
	var c := CylinderMesh.new()
	c.top_radius = 0.40
	c.bottom_radius = 0.40
	c.height = 1.05
	c.radial_segments = 16
	var b := _blok(Vector3(0.75, 1.05, 0.75), p + Vector3(0, 0.525, 0), m_drewno, true, c)
	b.rotation.y = randf() * TAU
	for y: float in [-0.36, 0.0, 0.36]:
		var t := MeshInstance3D.new()
		var o := CylinderMesh.new()
		var r := 0.415 if y != 0.0 else 0.425
		o.top_radius = r
		o.bottom_radius = r
		o.height = 0.07
		o.radial_segments = 16
		t.mesh = o
		t.material_override = m_zelazo
		t.position.y = y
		b.add_child(t)
	beczki.append({"cialo": b, "cala": true})


func rozbij(b: Dictionary, od: Vector3) -> void:
	b.cala = false
	var c: StaticBody3D = b.cialo
	var p := c.global_position
	c.queue_free()
	graj("break", 5, -2.0)
	pyl(p, 14, Color(0.45, 0.36, 0.26, 0.5))
	# deski jako prawdziwe bryły fizyczne
	for i in 9:
		var r := RigidBody3D.new()
		r.collision_layer = 4
		r.collision_mask = 5
		r.mass = 1.2
		var a := i * TAU / 9.0
		var roz := Vector3(0.24, randf_range(0.6, 1.0), 0.05)
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = roz
		mi.mesh = bm
		mi.material_override = m_drewno
		r.add_child(mi)
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = roz
		cs.shape = sh
		r.add_child(cs)
		r.position = p + Vector3(sin(a) * 0.36, randf_range(-0.1, 0.1), cos(a) * 0.36)
		r.rotation.y = a
		add_child(r)
		var k := (p - od)
		k.y = 0
		k = k.normalized() * randf_range(1.5, 4.0) + Vector3(sin(a), 0, cos(a)) * 1.6 + Vector3.UP * randf_range(1.5, 4.0)
		r.apply_central_impulse(k * r.mass)
		r.apply_torque_impulse(Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.25)
		var tw := create_tween()
		tw.tween_interval(7.0 + randf() * 2.0)
		tw.tween_property(mi, "scale", Vector3.ONE * 0.02, 0.5)
		tw.tween_callback(r.queue_free)


func _dzwiek() -> void:
	for n: String in ["stopa_orc", "grunt_kamien", "zamach_topor", "topor", "kill", "goblin", "goblin_smierc", "hurt", "break", "boom", "dash"]:
		var l: Array[AudioStream] = []
		for i in 6:
			var s := "res://dzwieki/%s%d.mp3" % [n, i]
			if ResourceLoader.exists(s):
				l.append(load(s))
		dzwieki[n] = l
	for i in 14:
		var o := AudioStreamPlayer.new()
		add_child(o)
		odtwarzacze.append(o)
	muz_spokoj = _muzyka("muz_lochy", -6.0)
	muz_walka = _muzyka("muz_walka", -60.0)


func _muzyka(n: String, db: float) -> AudioStreamPlayer:
	var s: AudioStreamOggVorbis = load("res://dzwieki/%s.ogg" % n)
	s.loop = true
	var o := AudioStreamPlayer.new()
	o.stream = s
	o.volume_db = db
	add_child(o)
	o.play()
	return o


func graj(n: String, _ile := 0, db := 0.0, wys := 1.0) -> void:
	var l: Array = dzwieki.get(n, [])
	if l.is_empty():
		return
	var o := odtwarzacze[nr_odtw]
	nr_odtw = (nr_odtw + 1) % odtwarzacze.size()
	o.stream = l.pick_random()
	o.volume_db = db
	o.pitch_scale = wys * randf_range(0.94, 1.06)
	o.play()


func rozprysk(p: Vector3, kier: Vector3, ile: int, kolor: Color) -> void:
	var f := CPUParticles3D.new()
	f.one_shot = true
	f.explosiveness = 0.95
	f.amount = ile
	f.lifetime = 0.6
	f.direction = (kier + Vector3.UP * 0.6).normalized()
	f.spread = 38.0
	f.initial_velocity_min = 2.0
	f.initial_velocity_max = 6.0
	f.gravity = Vector3(0, -13, 0)
	f.scale_amount_min = 0.07
	f.scale_amount_max = 0.20
	f.color = kolor
	var q := QuadMesh.new()
	q.material = m_krew
	f.mesh = q
	f.position = p
	add_child(f)
	f.emitting = true
	get_tree().create_timer(1.2).timeout.connect(f.queue_free)


func pyl(p: Vector3, ile: int, kolor := Color(0.4, 0.36, 0.32, 0.35)) -> void:
	var f := CPUParticles3D.new()
	f.one_shot = true
	f.explosiveness = 0.9
	f.amount = ile
	f.lifetime = 0.9
	f.direction = Vector3.UP
	f.spread = 85.0
	f.initial_velocity_min = 0.6
	f.initial_velocity_max = 2.6
	f.gravity = Vector3(0, 0.2, 0)
	f.damping_min = 2.0
	f.damping_max = 3.0
	f.scale_amount_min = 0.4
	f.scale_amount_max = 1.1
	var gr := Gradient.new()
	gr.offsets = PackedFloat32Array([0.0, 1.0])
	gr.colors = PackedColorArray([kolor, Color(kolor.r, kolor.g, kolor.b, 0)])
	f.color_ramp = gr
	var q := QuadMesh.new()
	q.material = m_krew
	f.mesh = q
	f.position = p
	add_child(f)
	f.emitting = true
	get_tree().create_timer(1.6).timeout.connect(f.queue_free)


func liczba(p: Vector3, tekst: String, kolor: Color, wiel := 64) -> void:
	var l := Label3D.new()
	l.text = tekst
	l.modulate = kolor
	l.font_size = wiel
	l.outline_size = 14
	l.pixel_size = 0.0075
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.position = p
	add_child(l)
	var t := create_tween()
	t.tween_property(l, "position", p + Vector3(randf_range(-0.4, 0.4), 1.2, 0), 0.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.parallel().tween_property(l, "modulate:a", 0.0, 0.7).set_ease(Tween.EASE_IN)
	t.tween_callback(l.queue_free)


func zatrzymaj(s: float) -> void: # krótki przystanek przy mocnym trafieniu
	Engine.time_scale = 0.08
	await get_tree().create_timer(s, true, false, true).timeout
	Engine.time_scale = 1.0


# cios gracza: obrażenia w zasięgu i łuku przed postacią
func uderz(zasieg: float, luk: float, obr: float, odrzut: float) -> int:
	var n := 0
	var p := gracz.global_position
	var f := gracz.przod()
	for g in gobliny:
		if g.martwy:
			continue
		var d := g.global_position - p
		d.y = 0
		var l := d.length()
		if l > zasieg + 0.4 or (l > 0.6 and d.normalized().dot(f) < luk):
			continue
		var kryt := randf() < 0.15
		g.oberwij(obr * randf_range(0.85, 1.15) * (1.9 if kryt else 1.0), d.normalized() if l > 0.01 else f, odrzut, kryt)
		n += 1
	for b in beczki:
		if not b.cala:
			continue
		var d: Vector3 = b.cialo.global_position - p
		d.y = 0
		if d.length() < zasieg + 0.3 and (d.length() < 0.7 or d.normalized().dot(f) > luk):
			rozbij(b, p)
			n += 1
	return n


func najblizszy(zas: float) -> Goblin:
	var w: Goblin = null
	for g in gobliny:
		if not g.martwy:
			var d := g.global_position.distance_to(gracz.global_position)
			if d < zas:
				zas = d
				w = g
	return w


func zywe() -> int:
	var n := 0
	for g in gobliny:
		if not g.martwy:
			n += 1
	return n


func _nowa_fala() -> void:
	fala += 1
	for i in mini(3 + fala, 9):
		var g := Goblin.new()
		g.main = self
		g.duzy = fala > 1 and i % 4 == 0
		add_child(g)
		var a := randf() * TAU
		var p := Vector3(sin(a) * 9.5, 0.05, clampf(cos(a) * 7.5, -5.0, 7.5))
		if p.distance_to(gracz.global_position) < 5.0:
			p.x = -signf(gracz.global_position.x + 0.01) * 9.0
		g.global_position = p
		gobliny.append(g)
	graj("goblin", 0, 0.0)
	hud.napis("Fala %d" % fala)


func _physics_process(dt: float) -> void:
	czas += dt
	if gracz.zycie <= 0:
		return
	if zywe() == 0:
		do_fali -= dt
		if do_fali <= 0:
			do_fali = 4.0
			_nowa_fala()


func _process(dt: float) -> void:
	_kamera(1.0 - exp(-dt * 7.0))
	swiatlo.global_position = gracz.global_position + Vector3(0.8, 3.6, 2.4)
	var t := Time.get_ticks_msec() * 0.001
	for o in ognie:
		var f: float = o.get_meta("f")
		o.light_energy = o.get_meta("moc") * (0.88 + 0.09 * sin(t * 9.0 + f) + 0.07 * sin(t * 23.0 + f * 3.0))
	var w := zywe() > 0 and gracz.zycie > 0
	muz_walka.volume_db = move_toward(muz_walka.volume_db, -7.0 if w else -60.0, dt * (60.0 if w else 22.0))
	muz_spokoj.volume_db = move_toward(muz_spokoj.volume_db, -40.0 if w else -6.0, dt * 25.0)


func _kamera(k: float) -> void:
	var c := gracz.global_position
	c.x = clampf(c.x, -8.5, 8.5)
	c.z = clampf(c.z, -6.5, 6.5)
	var cel := c + Vector3(0, 7.9, 7.0)
	if k >= 1.0:
		kamera.global_position = cel
	else:
		kamera.global_position = kamera.global_position.lerp(cel, k)
	kamera.look_at(kamera.global_position + Vector3(0, -7.0, -7.0))
	wstrzas = maxf(0.0, wstrzas - get_process_delta_time() * 2.6)
	kamera.h_offset = randf_range(-1, 1) * wstrzas * 0.14
	kamera.v_offset = randf_range(-1, 1) * wstrzas * 0.14


func od_nowa() -> void:
	Engine.time_scale = 1.0
	get_tree().reload_current_scene()
