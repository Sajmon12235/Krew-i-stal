class_name Wrog
extends RefCounted
# Jeden przeciwnik: stan, zachowanie, ciosy i zdolności strażników. Liczby jak w grze w przeglądarce.

const TRU := Color(0.7, 1.9, 0.25)
const BOS_ := {"ghoul": ["leap", "szarza", "rain", "leap"], "cult": ["rain", "nova", "groby", "spirala"], "brute": ["leap", "lava", "szarza", "fala"], "golem": ["lava", "fala", "cross", "leap"], "oko": ["spojrzenie", "nova", "spirala", "spojrzenie"], "czart": ["leap", "meteory", "szarza", "meteory"],
	"king": [["nova", "rain", "leap"], ["cross", "groby", "leap", "rain"], ["spirala", "groby", "fala", "leap"]], "krolp": [["leap", "plwociny", "siec"], ["szarza", "jaja", "plwociny", "leap", "siec"], ["siec", "leap", "plwociny", "szarza", "jaja"]], "pan": [["ciecia", "szarza", "fala"], ["meteory", "spirala", "szarza", "ciecia", "spojrzenie"], ["fala", "meteory", "ciecia", "spirala", "cross"]],
	"widmo": ["znik", "nova", "rain", "znik"], "ogar": ["szarza", "lava", "szarza", "szarza"], "rozd": ["rain", "leap", "nova", "plwociny"], "tarc": ["szarza", "cross", "szarza"], "nekro": ["groby", "nova", "rain", "groby"], "pajak": ["leap", "plwociny", "leap", "plwociny"]}
const SLUDZY := {"brute": ["ghoul"], "pajak": ["pajak"], "rozd": ["ghoul"], "tarc": ["skel"], "ogar": ["ogar"], "widmo": ["skel"], "golem": ["ghoul"], "oko": ["widmo"], "czart": ["ogar"]}
const BC := {"rozd": [0.9, 2.3, 0.25], "nekro": [0.35, 2.4, 0.75], "tarc": [2.4, 1.2, 0.3], "pajak": [0.8, 2.2, 0.3]}

var G                       # Gra
var k := ""
var b := {}
var x := 0.0
var z := 0.0
var a := 0.0
var fig: Figura
var sc := 1.0               # wzrost względem zwykłego
var fsc := 1.0              # skala modelu
var r := 0.4
var hp := 1.0
var maks := 1.0
var dmg := 1.0
var sp := 1.0
var xp := 1.0
var n := ""
var st := "idle"
var cd := 0.5
var stun := 0.0
var hit := 0.0
var fl := 0.0
var mv := 0.0
var dt_ := 0.0
var side := 1.0
var ml := 1.0
var elite = null
var boss := false
var minion := false
var pan: Wrog = null
var rise := 0.0
var ab := 3.0
var phase := 0
var kx := 0.0
var kz := 0.0
var fear := 0.0
var wx := 0.0
var wz := 0.0
var wt := randf() * 4.0
var gx = null
var gz := 0.0
var at := 0.0
var ad := 1.0
var ah := 0.5
var anim := ""
var adone := true
var act: Callable
var lv := 0.0
var lc = null               # odliczanie umiejętności
var vc = null
var rc = null
var n_ := 0
var gh := 0.0               # widmo rozpłynięte
var niet := 0.0
var brk := 0.0
var bt := -9.0
var tr := 0
var sl := 0.0
var sm := 1.0
var sa := 0.0
var pa := false
var pr := 0.0
var pk := 0.0
var ot := 0.0
var seen := false
var self_ := false
var os := ""
var pcha := Vector2.ZERO
var stan := ""              # co teraz odtwarza model
var t_run := randf()
var t_idle := randf()
var bufA := PackedVector3Array()
var bufB := PackedVector3Array()
var duzy_cios := false
var orb = null


func odl() -> float:
	return maxf(0.001, Vector2(G.px - x, G.pz - z).length())


func do_gracza() -> float:
	return atan2(G.px - x, G.pz - z)


func kat_do(kat: float, v: float, dt: float) -> void:
	a += angle_difference(a, kat) * minf(1.0, dt * v)


func idz(ux: float, uz: float, f: float, dt: float, keep := false) -> void:
	x += ux * sp * f * dt
	z += uz * sp * f * dt
	if not keep:
		kat_do(atan2(ux, uz), float(b.get("tr", 8)), dt)


func zacznij(an: String, d: float, h: float, f: Callable) -> void:
	st = "atk"
	at = 0.0
	ad = d
	ah = h
	anim = an
	adone = false
	act = f


func krok(dt: float) -> void:
	fl = maxf(0.0, fl - dt * 7)
	if st == "dead":
		dt_ += dt
		if pcha != Vector2.ZERO:
			var p: Vector2 = G.L.collide(Vector2(x, z) + pcha * dt, 0.3)
			x = p.x
			z = p.y
			pcha *= exp(-6 * dt)
		poza(dt)
		return
	var dx: float = G.px - x
	var dz: float = G.pz - z
	var dist := maxf(0.001, sqrt(dx * dx + dz * dz))
	if dist > 32 and st == "idle":
		fig.visible = false
		return
	hit = maxf(0.0, hit - dt)
	cd -= dt
	fear = maxf(0.0, fear - dt)
	brk = maxf(0.0, brk - dt)
	niet = maxf(0.0, niet - dt)
	if rise > 0:
		rise = maxf(0.0, rise - dt * 1.4)
		if randf() < 0.3:
			G.fx.kurz(x, z, 1)
	if absf(kx) + absf(kz) > 0.05:
		x += kx * dt
		z += kz * dt
		var f := exp(-7 * dt)
		kx *= f
		kz *= f
	var m := 0.0
	var pd: bool = G.P.st == "dead"
	if gh > 0:
		_duch(dt)
		poza(dt)
		return
	if stun > 0:
		stun -= dt
	elif st == "idle":
		if not pd and dist < (10.0 if boss else 9.5) and G.L.los(x, z, G.px, G.pz):
			G.alarm(self)
		else:
			wt -= dt
			if wt < 0:
				wt = randf_range(2, 6)
				gx = wx + randf_range(-2, 2)
				gz = wz + randf_range(-2, 2)
			if gx != null and not boss:
				var v := Vector2(gx - x, gz - z)
				var d := v.length()
				if d > 0.3 and wt > 1:
					idz(v.x / d, v.y / d, 0.35, dt)
					m = 0.4
	elif st == "atk":
		m = _w_ataku(dt, dx, dz)
	elif not pd:
		m = _pogon(dt, dx, dz, dist)
	for o: Wrog in G.foes:
		if o != self and o.st != "dead":
			var ax := x - o.x
			var az := z - o.z
			var mm := (r + o.r) * 0.95
			if absf(ax) < mm and absf(az) < mm:
				var d := sqrt(ax * ax + az * az)
				if d < mm and d > 0.001:
					var f := (mm - d) * (0.0 if boss else 0.5)
					x += ax / d * f
					z += az / d * f
	var p: Vector2 = G.L.collide(Vector2(x, z), r * 0.85)
	x = p.x
	z = p.y
	mv = lerpf(mv, m, minf(1.0, dt * 9))
	poza(dt)


func _w_ataku(dt: float, dx: float, dz: float) -> float:
	at += dt
	var s := at / ad
	if s < ah * 0.8 and not (anim == "leap" and s > 0.28):
		kat_do(atan2(dx, dz), 6, dt)
	if anim == "leap" and s > 0.28 and s < 0.585:
		x += sin(a) * lv * dt
		z += cos(a) * lv * dt
	if anim == "szarza":
		_szarza(s, dt)
	if anim == "promien":
		_promien(s, dt)
	if not adone and s >= ah:
		adone = true
		act.call()
	if at >= ad and st == "atk":
		st = "chase"
		cd = float(b.cd) * randf_range(0.7, 1.3) * (0.7 if boss else 1.0)
		pr = 0.0
	return 0.0


func _pogon(dt: float, dx: float, dz: float, dist: float) -> float:
	var los: bool = G.L.los(x, z, G.px, G.pz)
	if boss:
		_boss(dist, dx, dz, dt)
		if st == "atk":
			return 0.0
	if fear > 0:
		idz(-dx / dist, -dz / dist, 1, dt)
		return 1.0
	if b.has("ai") and not boss:
		var q := _ai(b.ai, dist, dx, dz, los, dt)
		if q >= 0:
			return q
	var wilk: bool = b.has("wolf")
	if wilk and los:
		lc = (randf_range(0.5, 3) if lc == null else float(lc)) - dt
		if lc <= 0 and dist > 2.9 and dist < 6 and G.wataha() < 2:
			lc = randf_range(3.5, 6.5)
			a = atan2(dx, dz)
			lv = minf(dist - 0.9, 4.6) / 0.32
			Snd.sfx("wilk", 0.5, 0, 1.1)
			zacznij("leap", 1.05, 0.58, func():
				if odl() < 1.7 + r and absf(angle_difference(a, do_gracza())) < 1.3:
					Snd.sfx("wilk_gryz", 0.7)
					G.ranny(dmg * 1.35, self))
			return 0.0
	var rng := float(b.rng)
	if dist < rng + (0.8 if boss else 0.0) + r * 0.4 and los and cd <= 0 and rise <= 0 and not (wilk and G.wataha() > 2):
		_atak(dist, dx, dz)
		return 0.0
	if wilk and los and (cd > 0.15 or G.wataha() > 2) and dist < 4:
		return _krazy(clampf((dist - 2.7) * 0.9, -1, 1), dx / dist, dz / dist, 0.55, dt, 0.25, false)
	if b.has("ranged") and los and dist < rng:
		if dist < 4:
			idz(-dx / dist, -dz / dist, 0.8, dt)
			a = atan2(dx, dz)
			return 0.8
		kat_do(atan2(dx, dz), 6, dt)
		idz(dz / dist * side, -dx / dist * side, 0.3, dt, true)
		return 0.3
	if dist > rng * 0.75 or not los:
		var ux := dx / dist
		var uz := dz / dist
		var fw: PackedInt32Array = G.flow
		if not los and not fw.is_empty():
			var L: Poziom = G.L
			var cx := Poziom.fr(x)
			var cy := Poziom.fr(z)
			var i0 := cy * L.gn + cx
			var v := fw[i0] if i0 >= 0 and i0 < fw.size() else -1
			if v > 0:
				var bv := v
				var bx := 0
				var by := 0
				for q in [[1, 0], [-1, 0], [0, 1], [0, -1]]:
					var i: int = i0 + q[1] * L.gn + q[0]
					if i >= 0 and i < fw.size() and fw[i] >= 0 and fw[i] < bv:
						bv = fw[i]
						bx = q[0]
						by = q[1]
				var t := Vector2((cx + bx + 0.5) * 2.0 - x, (cy + by + 0.5) * 2.0 - z).normalized()
				ux = t.x
				uz = t.y
			elif v < 0:
				return 0.0
		if ux or uz:
			idz(ux, uz, 1, dt)
			return 1.0
		return 0.0
	kat_do(atan2(dx, dz), float(b.get("tr", 7)), dt)
	return 0.0


func _krazy(q: float, ux: float, uz: float, f: float, dt: float, zm: float, keep := true) -> float:
	var v := Vector2(ux * q + uz * side, uz * q - ux * side).normalized()
	if randf() < dt * zm:
		side *= -1
	idz(v.x, v.y, f, dt, keep)
	return f


func _ai(ai: String, dist: float, dx: float, dz: float, los: bool, dt: float) -> float: # -1 = zwykłe zachowanie
	var ux := dx / dist
	var uz := dz / dist
	match ai:
		"golem":
			lc = (randf_range(0.8, 2.5) if lc == null else float(lc)) - dt
			if los and lc <= 0 and dist > 3 and dist < 9.5 and rise <= 0:
				lc = randf_range(4, 6)
				_kolce(atan2(dx, dz), 6, Dane.kol(b.bc), 0.85)
				return 0.0
		"oko":
			if los and dist < 9.5 and dist > 2 and cd <= 0 and rise <= 0:
				_patrz()
				return 0.0
			if los and dist < 6:
				var v := Vector2(-ux + uz * side * 0.5, -uz - ux * side * 0.5).normalized()
				if randf() < dt * 0.4:
					side *= -1
				idz(v.x, v.y, 0.9, dt, true)
				kat_do(atan2(dx, dz), 6, dt)
				return 0.8
		"czart":
			lc = (randf_range(0.4, 1.6) if lc == null else float(lc)) - dt
			if not los or rise > 0:
				return -1.0
			if lc <= 0 and dist < 9:
				n_ += 1
				if n_ % 3 == 0 and dist > 2.4:
					lc = randf_range(1.6, 2.6)
					a = atan2(dx, dz)
					lv = minf(dist - 0.8, 7) / 0.36
					Snd.play("dash")
					zacznij("leap", 1.15, 0.58, func():
						if odl() < 1.6 + r:
							G.ranny(dmg * 1.3, self))
					return 0.0
				lc = randf_range(1.9, 3)
				zacznij("cast", 1, 0.5, func(): bomba(G.px + randf_range(-0.5, 0.5), G.pz + randf_range(-0.5, 0.5), 1.6, 0.85))
				return 0.0
			if cd > 0 or dist > 2.2:
				_krazy(-0.8 if dist < 4 else (0.8 if dist > 6.5 else 0.0), ux, uz, 0.75, dt, 0.35)
				kat_do(atan2(dx, dz), 8, dt)
				return 0.7
		"widmo":
			vc = (randf_range(0.8, 2.6) if vc == null else float(vc)) - dt
			if vc <= 0 and dist < 9.5 and rise <= 0:
				vc = randf_range(4.2, 6.5)
				_znik(0.95)
				return 0.0
		"ogar":
			lc = (randf_range(0.6, 2.4) if lc == null else float(lc)) - dt
			if los and lc <= 0 and dist > 3 and dist < 8 and rise <= 0:
				lc = randf_range(4, 6.5)
				Snd.sfx("wilk", 0.6, 0, 0.7)
				_szarzuj(atan2(dx, dz), minf(dist + 2.5, 8.5), Color(2.8, 0.6, 0.06), 1.3, 0.5, 1.5)
				return 0.0
		"rozd":
			if dist < 2.1 + r * 0.3 and los and cd <= 0 and rise <= 0:
				Snd.sfx("pecznieje")
				G.strefa({"x": x, "z": z, "r": 2.7, "d": 1.0, "c": TRU, "e": self, "mark": 1})
				zacznij("pek", 1.1, 0.9, func():
					G.wybuch_jadu(self, 1.5, 2.7)
					self_ = true
					hp = 0
					G.zabij(self, 0, true))
				return 0.0
		"pajak":
			lc = (randf_range(0.4, 2) if lc == null else float(lc)) - dt
			if los and lc <= 0 and dist > 2.6 and dist < 6.5 and rise <= 0:
				lc = randf_range(2.6, 4.6)
				a = atan2(dx, dz)
				lv = minf(dist - 0.8, 5) / 0.3
				Snd.sfx("skok")
				zacznij("leap", 0.98, 0.58, func():
					if odl() < 1.5 + r:
						Snd.sfx("wilk_gryz", 0.5, 0, 1.5)
						G.ranny(dmg * 1.2, self))
				return 0.0
			if los and cd > 0.1 and dist < 3.6:
				_krazy(-1.0 if dist < 2.4 else 0.2, ux, uz, 0.7, dt, 0.5)
				kat_do(atan2(dx, dz), 9, dt)
				return 0.7
		"nekro":
			rc = (randf_range(1, 2.5) if rc == null else float(rc)) - dt
			if rc <= 0 and dist < 13 and rise <= 0:
				rc = 1.0
				var ile := 0
				for o: Wrog in G.foes:
					if o.pan == self and o.st != "dead":
						ile += 1
				var gr := []
				for q in G.L.groby:
					if gr.size() < 3 - ile and G.L.czas - q.t > 1.2 and Vector2(q.x - x, q.z - z).length() < 10:
						gr.append(q)
				if gr.size():
					rc = randf_range(6, 8.5)
					for q in gr:
						G.L.groby.erase(q)
					_wskrzes(gr)
					return 0.0
			if los and dist < 5.2:
				idz(-ux, -uz, 0.95, dt)
				a = atan2(dx, dz)
				if cd > 0:
					return 0.9
	return -1.0


func _atak(dist: float, dx: float, dz: float) -> void:
	var s := 0.8 if elite and elite.k == "fast" else 1.0
	var rg = b.get("ranged", "")
	if rg == "arrow":
		zacznij("bow", b.ad * s, b.ah, func():
			Snd.play("arrow")
			strzel(do_gracza(), 13, Color(0.8, 0.75, 0.5), {"ar": 1}))
	elif rg != "":
		zacznij("cast", b.ad * s, b.ah, func():
			Snd.play("fire")
			var q := do_gracza()
			var kl := Dane.kol(b.sc_) if b.has("sc_") else (Color(0.5, 2.6, 0.4) if G.L.th.boss == "cult" else Color(3, 0.7, 0.12))
			for o in ([-0.3, 0.0, 0.3] if boss else [0.0]):
				strzel(q + o, 7.5, kl))
	elif b.has("slam"):
		var rr: float = b.slam * (1.35 if boss else 1.0) * pow(sc, 0.3)
		var ang := atan2(dx, dz)
		var zas := minf(dist, 2.2 * sc)
		a = ang
		G.strefa({"x": x + sin(ang) * zas, "z": z + cos(ang) * zas, "r": rr, "d": b.ad * b.ah * s, "dmg": dmg, "c": Color(2, 0.35, 0.08), "e": self, "slam": 1})
		zacznij("swing", b.ad * s, b.ah, func(): pass)
	else:
		zacznij(b.anim, b.ad * s, b.ah, func():
			if b.has("wolf"):
				Snd.sfx("wilk_gryz", 0.6, 0, 0.8 if k == "wilka" else 1.0)
			if odl() < b.rng * (1.7 if boss else 1.0) + 0.65 and absf(angle_difference(a, do_gracza())) < 1.1:
				G.ranny(dmg, self))


func strzel(kat: float, v: float, c: Color, o := {}) -> void:
	G.shots.append({"x": x + sin(kat) * 0.6, "y": o.get("y", 1.3), "z": z + cos(kat) * 0.6, "vx": sin(kat) * v, "vz": cos(kat) * v, "a": kat, "c": c, "dmg": dmg * o.get("m", 1.0), "zycie": 4.0, "ar": o.get("ar", 0), "jad": o.get("jad", 0), "e": self, "ref": false})


# ---------- strażnicy ----------
func _boss(dist: float, dx: float, dz: float, dt: float) -> void:
	ab -= dt
	var h := hp / maks
	if phase < 2 and h < [0.66, 0.33][phase]:
		phase += 1
		G.wypadnij("pot", x, z, {})
		if k == "krolp":
			_ryk()
			G.baner(n, "Ściany oblepia świeża nić." if phase > 1 else "Z odwłoka sypią się młode.")
			_mlode(3 + phase)
			if phase > 1:
				for i in 5:
					G.siec(x + sin(i / 5.0 * TAU) * 4.6, z + cos(i / 5.0 * TAU) * 4.6, 1.9, 12)
		elif k == "pan":
			_faza_pana()
		else:
			_przywolaj(2 + phase + (1 if k == "king" else 0))
		ab = 2.0
		return
	if ab > 0 or rise > 0 or dist > 13:
		return
	ab = randf_range(3.6, 5.2) - phase * 0.6
	var o: Array = BOS_.get(k, ["leap", "nova", "rain"])
	if o[0] is Array:
		o = o[phase]
	var wyb := o.filter(func(q): return q != os)
	var kk: String = (wyb if wyb.size() else o).pick_random()
	var bs: String = G.L.th.boss
	var c := Color(2.6, 0.6, 0.08)
	if b.has("bc"):
		c = Dane.kol(b.bc)
	elif BC.has(k):
		c = Dane.kol(BC[k])
	elif bs == "cult":
		c = Color(0.4, 2.4, 0.35)
	elif bs == "king":
		c = Color(0.25, 2, 1.75)
	os = kk
	var zyje := func() -> bool: return st != "dead" and G.foes.has(self)
	match kk:
		"siec":
			zacznij("cast", 1.7, 0.42, func(): pass)
			for i in 3 + (2 if phase > 1 else 0):
				G.pozniej(0.62 + i * 0.2, func():
					if not zyje.call():
						return
					var tx: float = G.px + (randf_range(-3, 3) if i else 0.0)
					var tz: float = G.pz + (randf_range(-3, 3) if i else 0.0)
					Snd.sfx("siec")
					G.strefa({"x": tx, "z": tz, "r": 1.8, "d": 0.75, "dmg": dmg * 0.45, "c": Color(1.3, 1.4, 1.45), "e": self})
					_lob(tx, tz, 0.75, 3.0, Color(0.8, 0.85, 0.88), 0)
					G.pozniej(0.76, func(): G.siec(tx, tz, 1.9, 9)))
		"jaja":
			zacznij("cast", 1.6, 0.5, func():
				Snd.sfx("jaja")
				_mlode(2 + phase))
		"spojrzenie":
			a = atan2(dx, dz)
			_patrz(3.0)
		"fala":
			zacznij("swing", 1.7, 0.5, func():
				Snd.play("boom")
				G.wstrzas(0.5))
			var gg: float = atan2(dx, dz) + [-1.0, 1.0].pick_random() * randf_range(0.7, 1.3)
			for q in 4:
				var rr := 2 + q * 1.95
				var ile := roundi(TAU * rr / 1.75)
				for i in ile:
					var kt := float(i) / ile * TAU
					if absf(angle_difference(kt, gg)) < 0.5:
						continue
					var X := x + sin(kt) * rr
					var Z := z + cos(kt) * rr
					if G.L.at(Poziom.fr(X), Poziom.fr(Z)):
						G.strefa({"x": X, "z": Z, "r": 0.98, "d": 0.9 + q * 0.36, "dmg": dmg * 0.85, "c": c, "e": self, "spike": 1})
		"spirala":
			var ile := 20 + phase * 4
			var q := randf() * TAU
			var s: float = [-1.0, 1.0].pick_random()
			var m := 3 if phase > 1 else 2
			zacznij("cast", 0.5 + ile * 0.085, 0.3, func(): Snd.play("fire"))
			for i in ile:
				G.pozniej(0.5 + i * 0.085, func():
					if zyje.call():
						for j in m:
							strzel(q + s * i * 0.33 + j * TAU / m, 5.4, c, {"m": 0.55}))
		"meteory":
			zacznij("cast", 1.9, 0.35, func(): pass)
			for i in 5 + phase:
				G.pozniej(0.4 + i * 0.42, func():
					if zyje.call():
						bomba(G.px + (randf_range(-2.5, 2.5) if i % 2 else 0.0), G.pz + (randf_range(-2.5, 2.5) if i % 2 else 0.0), 1.9, 1.0, 0.9))
		"ciecia":
			zacznij("sweep", 2.5, 0.3, func(): pass)
			for i in 3:
				G.pozniej(0.12 + i * 0.62, func():
					if not zyje.call():
						return
					var kt := do_gracza()
					a = kt
					Snd.sfx("zamach_miecz", 0.8, 0.4, 0.6)
					if i:
						at = 0.0
						adone = false
						ad = 1.2
					for q in [[-0.62, 2.5], [0, 2.7], [0.62, 2.5], [-0.3, 4.4], [0.3, 4.4]]:
						G.strefa({"x": x + sin(kt + q[0]) * q[1], "z": z + cos(kt + q[0]) * q[1], "r": 1.15, "d": 0.62, "dmg": dmg * 0.8, "c": c, "e": self, "spike": 1}))
		"znik":
			_znik(1.1)
			ab = randf_range(2.4, 3.6)
		"szarza":
			_szarzuj(atan2(dx, dz), 10, c)
		"plwociny":
			zacznij("cast", 1.7, 0.35, func(): pass)
			for i in 3 + (1 if phase > 1 else 0):
				G.pozniej(0.55 + i * 0.32, func():
					if not zyje.call():
						return
					Snd.sfx("plwocina")
					var kt := do_gracza()
					var ile := 5 + i % 2
					for j in ile:
						strzel(kt + (j - (ile - 1) / 2.0) * 0.27, 8, c, {"m": 0.6, "y": 0.9, "jad": 1}))
		"groby":
			zacznij("cast", 1.7, 0.45, func(): Snd.play("shrine"))
			for j in 2 + (1 if phase > 0 else 0):
				for i in 9:
					var kt := i / 9.0 * TAU + j * 0.35
					var rr := 1.9 + j * 1.9
					G.strefa({"x": G.px + cos(kt) * rr, "z": G.pz + sin(kt) * rr, "r": 0.95, "d": 1.05 + j * 0.28, "dmg": dmg * 0.8, "c": c, "spike": 1})
			G.strefa({"x": G.px, "z": G.pz, "r": 1.2, "d": 1.9, "dmg": dmg * 0.8, "c": c, "spike": 1})
		"leap":
			var tx: float = G.px
			var tz: float = G.pz
			var sx := x
			var sz := z
			G.strefa({"x": tx, "z": tz, "r": 2.7, "d": 0.95, "dmg": dmg * 1.25, "c": c, "e": self, "slam": 1})
			zacznij("claw", 1.3, 0.73, func(): pass)
			a = atan2(dx, dz)
			for i in range(1, 21):
				G.pozniej(0.35 + i * 0.03, func():
					if st != "dead":
						x = lerpf(sx, tx - sin(a) * 0.8, i / 20.0)
						z = lerpf(sz, tz - cos(a) * 0.8, i / 20.0))
		"rain":
			zacznij("cast", 1.7, 0.4, func(): Snd.play("fire"))
			for i in 6 + phase * 3:
				var kt := randf() * TAU
				var rr := randf_range(1, 5.5) if i else 0.0
				G.pozniej(0.35 + i * 0.16, func(): G.strefa({"x": G.px + cos(kt) * rr, "z": G.pz + sin(kt) * rr, "r": 1.5, "d": 1.0, "dmg": dmg * 0.9, "c": c, "spike": 1}))
		"nova":
			zacznij("cast", 1.5, 0.5, func():
				Snd.play("fire")
				G.wstrzas(0.3)
				var ile := 14 + phase * 4
				var q := randf() * TAU
				for i in ile:
					strzel(q + i * TAU / ile, 5.6, c, {"m": 0.8}))
		"lava":
			zacznij("swing", 1.6, 0.55, func():
				G.wstrzas(0.5)
				Snd.play("boom"))
			var kt := atan2(dx, dz)
			for q in [-0.45, 0.0, 0.45]:
				for i in range(1, 7):
					G.strefa({"x": x + sin(kt + q) * i * 1.75, "z": z + cos(kt + q) * i * 1.75, "r": 1.05, "d": 0.85 + i * 0.09, "dmg": dmg * 0.85, "c": c, "spike": 1})
		_: # krzyż
			zacznij("sweep", 1.7, 0.5, func(): pass)
			var q := randf() * TAU
			for j in 4 + phase:
				for i in range(1, 8):
					var kt := q + j * TAU / (4 + phase)
					G.strefa({"x": x + sin(kt) * i * 1.6, "z": z + cos(kt) * i * 1.6, "r": 1.0, "d": 0.9 + i * 0.07, "dmg": dmg * 0.9, "c": c, "spike": 1})


func _przywolaj(ile: int) -> void:
	Snd.play("roar")
	G.wstrzas(0.5)
	zacznij("cast", 1.6, 0.5, func(): pass)
	G.fx.pierscien(x, z, 7, Color(2, 0.3, 0.2))
	for i in ile:
		var kt := float(i) / ile * TAU + randf() * 0.5
		var p: Vector2 = G.L.near(x + cos(kt) * 3.4, z + sin(kt) * 3.4)
		var m: Wrog = G.stworz(SLUDZY.get(k, ["skel", "ghoul"]).pick_random(), p.x + randf_range(-0.5, 0.5), p.y + randf_range(-0.5, 0.5), maxf(1, ml - 1.5), {"rise": 1})
		m.minion = true
		G.fx.kurz(m.x, m.z, 8)


func _mlode(ile: int) -> void:
	for o: Wrog in G.foes:
		if o.minion and o.st != "dead":
			ile = mini(ile, 6)
	ile = mini(ile, 6 - G.foes.filter(func(o): return o.minion and o.st != "dead").size())
	for i in maxi(0, ile):
		var kt := a + PI + (i - (ile - 1) / 2.0) * 0.7
		var p: Vector2 = G.L.near(x + sin(kt) * 3.4, z + cos(kt) * 3.4)
		var m: Wrog = G.stworz("pajak", p.x + randf_range(-0.4, 0.4), p.y + randf_range(-0.4, 0.4), maxf(1, ml - 2), {"rise": 1})
		m.minion = true


func _ryk() -> void:
	Snd.sfx("gl_krolp")
	Snd.sfx("wilk_gryz", 0.8, 0.1, 0.45)
	Snd.play("roar")
	Snd.play("boss")
	G.wstrzas(0.8)
	niet = 1.2
	zacznij("ryk", 1.9, 0.4, func(): G.fx.pierscien(x, z, 9, Dane.kol(b.bc)))


func _faza_pana() -> void:
	niet = 2.1
	Snd.play("roar")
	Snd.play("boss")
	G.wstrzas(0.9)
	G.baner(n, "Płomień wypełza z pęknięć jego zbroi." if phase > 1 else "Skrzydła zasłaniają światło.")
	zacznij("cast", 2.1, 0.5, func():
		Snd.play("boom")
		G.wstrzas(0.8)
		G.fx.pierscien(x, z, 11, Dane.kol(b.bc))
		G.fx.swiatlo(Vector3(x, 2, z), 14, Color(8, 1, 3), 0.8))
	for i in 18:
		var kt := i / 18.0 * TAU
		G.strefa({"x": x + sin(kt) * 3, "z": z + cos(kt) * 3, "r": 1.2, "d": 1.05, "dmg": dmg * 0.6, "c": Dane.kol(b.bc), "spike": 1})
	for i in 2:
		var p: Vector2 = G.L.near(x + (4.5 if i else -4.5), z + 2.5)
		var m: Wrog = G.stworz("czart" if phase > 1 else "ogar", p.x, p.y, maxf(1, ml - 2), {"rise": 1})
		m.minion = true


func _kolce(kt: float, ile: int, c: Color, m: float) -> void:
	zacznij("cast", 1.7, 0.5, func():
		Snd.play("boom")
		G.wstrzas(0.3))
	for i in range(1, ile + 1):
		G.strefa({"x": x + sin(kt) * (r + i * 1.35), "z": z + cos(kt) * (r + i * 1.35), "r": 0.95, "d": 0.85 + i * 0.1, "dmg": dmg * m, "c": c, "e": self, "spike": 1})


func _lob(tx: float, tz: float, d: float, h: float, c: Color, add: int) -> void: # pocisk lecący łukiem
	var sx := x
	var sz := z
	for i in 13:
		var u := i / 12.0
		G.pozniej(d * u, func():
			for q in 2:
				G.fx.dodaj(Vector3(lerpf(sx, tx, u), h * (1 - u) + sin(u * PI) * 2.4, lerpf(sz, tz, u)), c, {"zycie": 0.35, "s0": 0.32, "s1": 0.05, "add": add}))


func bomba(tx: float, tz: float, rr: float, d: float, m := 1.0) -> void:
	Snd.play("fire")
	var c := Dane.kol(b.bc) if b.has("bc") else Color(2.6, 0.6, 0.1)
	_lob(tx, tz, d, 2 * sc, c, 1)
	var q := {"x": tx, "z": tz, "r": rr, "d": d, "dmg": dmg * m, "c": c}
	q["slam" if rr > 1.8 else "spike"] = 1
	G.strefa(q)
	G.pozniej(d + 0.02, func(): G.fires.append({"x": tx, "z": tz, "r": rr * 0.75, "t": 0.0, "zycie": 3.0, "dmg": 0.0, "tk": 0.5, "foe": dmg * 0.28}))


func _patrz(d := 2.4) -> void:
	Snd.sfx("patrz")
	zacznij("promien", d, 0.38, func(): Snd.sfx("promien"))
	pk = 0.0


func _promien(s: float, dt: float) -> void:
	pa = s > ah and s < 0.92
	if s >= 0.92:
		pr = 0.0
		return
	var w := angle_difference(a, do_gracza())
	var v := ((0.85 + phase * 0.12) if boss else 0.7) if pa else 0.0
	a += clampf(w, -v * dt, v * dt)
	var sn := sin(a)
	var c := cos(a)
	var l := 0.5
	while l < 11 and G.L.at(Poziom.fr(x + sn * l), Poziom.fr(z + c * l)):
		l += 0.4
	pr = l
	pk -= dt
	if not pa or pk > 0:
		return
	var ox: float = G.px - x
	var oz: float = G.pz - z
	var f := ox * sn + oz * c
	if f > 0 and f < l + 0.3 and absf(ox * c - oz * sn) < 0.55:
		pk = 0.3
		G.ranny(dmg * 0.55, self)


func _szarzuj(kt: float, dl: float, c: Color, d := 1.7, h := 0.48, m := 1.4) -> void:
	a = kt
	lv = dl / 0.45
	tr = 0
	var i := 1
	while i * 1.5 <= dl:
		G.strefa({"x": x + sin(kt) * i * 1.5, "z": z + cos(kt) * i * 1.5, "r": r + 0.35, "d": d * h, "c": c, "e": self, "mark": 1})
		i += 1
	zacznij("szarza", d, h, func():
		Snd.play("dash")
		G.wstrzas(0.2))
	sl = 0.45 / d
	sm = m
	sa = kt


func _szarza(s: float, dt: float) -> void:
	a = sa
	if s < ah or s > ah + sl:
		return
	x += sin(a) * lv * dt
	z += cos(a) * lv * dt
	if randf() < 0.5:
		G.fx.kurz(x, z, 1)
	if k == "ogar":
		ot -= dt
		if ot < 0:
			ot = 0.085
			G.fires.append({"x": x, "z": z, "r": 0.7, "t": 0.0, "zycie": 2.4, "dmg": 0.0, "tk": 0.25, "foe": dmg * 0.3})
	if not tr and odl() < r + 0.85:
		tr = 1
		G.ranny(dmg * sm, self)


func _znik(t: float) -> void:
	gh = t
	kx = 0
	kz = 0
	Snd.sfx("znik")
	G.fx.wybuch(18, Vector3(x, 1.1, z), 2.5, Color(0.4, 1, 1.8), {"zycie": 0.8, "s0": 0.16, "g": -1.0})


func _duch(dt: float) -> void: # nic go nie trafia, przechodzi przez ściany
	gh -= dt
	var kt: float = G.P.a + PI
	var t: float = minf(1.0, dt / maxf(dt, gh))
	x += (G.px + sin(kt) * (1.3 + r) - x) * t
	z += (G.pz + cos(kt) * (1.3 + r) - z) * t
	for i in 2:
		G.fx.dodaj(Vector3(x + randf_range(-0.3, 0.3), randf_range(0.3, 1.8), z + randf_range(-0.3, 0.3)), Color(0.25, 0.65, 1.2), {"v": Vector3(0, 0.6, 0), "zycie": 0.55, "s0": 0.3, "s1": 0.08, "a": 0.55})
	if gh <= 0:
		gh = 0.0
		if not G.L.walk(Poziom.fr(x), Poziom.fr(z)):
			var p: Vector2 = G.L.near(x, z)
			x = p.x
			z = p.y
		a = do_gracza()
		cd = 0.1
		G.fx.wybuch(16, Vector3(x, 1.1, z), 3, Color(0.4, 1, 1.8), {"zycie": 0.5, "s0": 0.12})
		Snd.sfx("zjawa")
		if boss:
			G.strefa({"x": x, "z": z, "r": 3.0, "d": 0.75, "dmg": dmg, "c": Dane.kol(b.bc), "e": self, "slam": 1})


func _wskrzes(gr: Array) -> void:
	Snd.sfx("wskrzes")
	for q in gr:
		G.fx.pierscien(q.x, q.z, 2, Color(0.3, 1.9, 0.6))
		G.fx.slad(q.x, q.z, 1.1, Color(0.1, 0.6, 0.2), 0.8, 8, 2.2, 1)
	zacznij("cast", 1.7, 0.55, func():
		Snd.play("shrine")
		for q in gr:
			var p: Vector2 = G.L.near(q.x, q.z)
			var m: Wrog = G.stworz("skel", p.x, p.y, maxf(1, ml - 1), {"rise": 1})
			m.minion = true
			m.xp = 0
			m.pan = self
			m.n = "Wskrzeszony"
			G.fx.kurz(m.x, m.z, 6)
			G.fx.wybuch(14, Vector3(m.x, 0.4, m.z), 2.5, Color(0.4, 2.2, 0.7), {"g": -3.0, "zycie": 0.9, "s0": 0.11}))


func tarcza(o: Dictionary) -> float: # tarcza z przodu zatrzymuje lekkie ciosy
	if st == "atk" or st == "idle" or brk > 0 or stun > 0.1 or rise > 0 or absf(angle_difference(a, do_gracza())) > 1.15:
		return 1.0
	G.fx.wybuch(9, Vector3(x + sin(a) * 0.6, 1.2, z + cos(a) * 0.6), 5, Color(2.2, 1.5, 0.6), {"zycie": 0.35, "s0": 0.06, "st": 3.0, "g": 6.0})
	Snd.play("clang")
	if o.get("big", 0):
		brk = 2.4 if boss else 3.4
		if not boss:
			stun = maxf(stun, 0.9)
		G.napis(x, 2.5 * sc, z, "Tarcza odtrącona", Color("ffd36a"), 18)
		return 0.7
	o["blok"] = 1
	if G.czas - bt > 0.7:
		bt = G.czas
		G.napis(x, 2.5 * sc, z, "Blok", Color("c9d3dc"), 16)
	return 0.45 if boss else 0.22


# ---------- model ----------
func poza(dt: float) -> void:
	var daleko := Vector2(G.foc.x - x, G.foc.z - z).length() > 23
	fig.visible = not daleko and gh <= 0
	if not fig.visible and st != "dead":
		return
	fig.position = Vector3(x, -maxf(0, rise) * 2.4, z)
	fig.rotation.y = a
	var F = fig.f
	var kl: Dictionary = F.klipy
	var nowy := stan
	var gob: bool = b.has("gob")
	if st == "dead":
		if fig.lot.size():
			fig.lec(dt)
			fig.param("i_blysk", Vector3(1.0, 0.86, 0.7) * fl)
			return
		nowy = "death"
	elif st == "atk" and kl.has("a_" + anim):
		nowy = "a_" + anim
		if stan != nowy or at < dt * 1.5:
			if stan == nowy and at < dt * 1.5:
				stan = ""
			if gob and stan != nowy:
				duzy_cios = k == "gobw" or randf() < 0.3
	elif hit > 0 and kl.has("hit"):
		nowy = "hit"
	else:
		nowy = "ruch"
	if nowy != stan:
		if stan != "":
			fig.stara = fig.poza.duplicate()
			fig.mix = 0.0
			fig.mix_t = 0.06 if nowy == "hit" else 0.11
		stan = nowy
	var n4 := fig.nb * 4
	if nowy == "ruch":
		var i: Dictionary = kl.idle
		t_idle = fposmod(t_idle + dt / float(i.d), 1.0)
		if mv < 0.04:
			fig.poza = Figura.probka(i, t_idle, n4, fig.poza)
		else:
			var q: Dictionary = kl.run
			t_run = fposmod(t_run + dt / float(q.d) * clampf(mv * sp / float(b.sp), 0.35, 1.6), 1.0)
			if mv > 0.93:
				fig.poza = Figura.probka(q, t_run, n4, fig.poza)
			else:
				if bufA.size() != n4:
					bufA.resize(n4)
					bufB.resize(n4)
				bufA = Figura.probka(i, t_idle, n4, bufA)
				bufB = Figura.probka(q, t_run, n4, bufB)
				for j in n4:
					fig.poza[j] = bufA[j].lerp(bufB[j], mv)
	elif nowy == "death":
		fig.poza = Figura.probka(kl.death, dt_ * (1.5 if gob else 1.0) / float(kl.death.d), n4, fig.poza)
	elif nowy == "hit":
		fig.poza = Figura.probka(kl.hit, 1.0 - hit / 0.22, n4, fig.poza)
	else:
		var q := at / ad
		var c: Dictionary = kl[nowy]
		var u := q
		if gob:
			if duzy_cios:
				c = kl.a_heavy
			u = at * (0.8 if duzy_cios else 0.317) / (ad * ah) / float(c.d)
		else:
			u = 0.5 * q / ah if q < ah else 0.5 + 0.5 * (q - ah) / (1.0 - ah)
		fig.poza = Figura.probka(c, u, n4, fig.poza)
	fig.miksuj(dt)
	fig.wyslij()
	var bl := Vector3.ZERO
	if elite:
		var pu := 0.11 + 0.04 * sin(G.czas * 4)
		bl = Dane.v3(elite.g) * pu
	bl += Vector3(1.0, 0.86, 0.7) * fl
	fig.param("i_blysk", bl)


func glowa(bn: int, p: Vector3) -> Vector3: # punkt związany z kością, w świecie
	return fig.transform * (fig.kosc(bn) * p)
