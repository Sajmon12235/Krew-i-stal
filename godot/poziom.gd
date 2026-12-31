class_name Poziom
extends Node3D
# Poziom gry: losowany loch albo gotowa powierzchnia. Siatka pól, przeszkody, wyposażenie i siatki 3D.

const C := 2.0
const HI := 3.5
const LO := 0.75
const SEK := 15

var gn := 60
var depth := 1
var loc = null          # {d, f} albo null
var th := {}
var las := false
var g := PackedByteArray()
var block := PackedByteArray()
var seen := PackedByteArray()
var cols := {}
var torches: Array = []
var props: Array = []
var rooms: Array = []
var start := {}
var boss_ := {}
var reach := PackedInt32Array()
var ok := true
var portal = null       # {x, z, on, t}
var npc = null
var shrine = null
var shrines: Array = []
var exit_ = null
var gates: Array = []
var mobs: Array = []
var sieci: Array = []
var groby: Array = []
var lands: Array = []
var occ := PackedByteArray()
var gw := PackedByteArray()
var czas := 0.0
var brudna := true
var sp_t := 0.0
var kaw: Array = []     # kawałki powierzchni: [węzeł, x, z, r]
var baza_props: Array = []
var _mm := {}           # sektor -> element -> [Transform3D]
var _dir := {}          # sektor -> bufory siatki
var _rid: Array[RID] = []


static func fr(v: float) -> int:
	return int(floor(v / C))


static func buduj_loch(o: Dictionary) -> Poziom:
	for i in 15:
		var p := Poziom.new()
		p._losuj(o)
		if p.ok or i == 14:
			p._siatki()
			return p
		p.free()
	return null


func _dig(x: int, y: int) -> void:
	if x > 1 and y > 1 and x < gn - 2 and y < gn - 2:
		g[y * gn + x] = 1


func _put(w: int, h: int, x: int, y: int) -> void:
	for r in rooms:
		if x < r.x + r.w + 3 and x + w + 3 > r.x and y < r.y + r.h + 3 and y + h + 3 > r.y:
			return
	rooms.append({"x": x, "y": y, "w": w, "h": h, "cx": x + (w >> 1), "cy": y + (h >> 1), "type": "n"})


func _conn(a: Dictionary, b: Dictionary) -> void:
	var p := [int(a.cx), int(a.cy)]
	var cele := [[b.cx, p[1]], [b.cx, b.cy]] if randf() < 0.5 else [[p[0], b.cy], [b.cx, b.cy]]
	for c in cele:
		while p[0] != int(c[0]) or p[1] != int(c[1]):
			_dig(p[0], p[1])
			_dig(p[0] + 1, p[1])
			_dig(p[0], p[1] + 1)
			_dig(p[0] + 1, p[1] + 1)
			if p[0] != int(c[0]):
				p[0] += signi(int(c[0]) - p[0])
			else:
				p[1] += signi(int(c[1]) - p[1])


func _losuj(o: Dictionary) -> void:
	depth = o.depth
	loc = o.loc
	th = o.th.duplicate(true)
	for t in [g, block, seen]:
		pass
	g.resize(gn * gn)
	block.resize(gn * gn)
	seen.resize(gn * gn)
	var krol: bool = th.boss == "king" or th.boss == "pan"
	var want := 10 if krol else 10 + mini(3, depth)
	_put(15 if krol else 12, 15 if krol else 11, randi_range(4, gn - 20), randi_range(4, gn - 20))
	var tr := 0
	while rooms.size() < want and tr < 900:
		tr += 1
		var w := randi_range(5, 10)
		var h := randi_range(5, 10)
		_put(w, h, randi_range(3, gn - w - 4), randi_range(3, gn - h - 4))
	var cave: bool = th.get("cave", 0)
	for r in rooms:
		var cut := randi_range(1, 2) if randf() < 0.45 and r.w > 6 and r.h > 6 else 0
		for y in int(r.h):
			for x in int(r.w):
				if cave and Vector2((x + 0.5) / r.w * 2 - 1, (y + 0.5) / r.h * 2 - 1).length() > 1.02 + randf() * 0.2:
					continue
				if mini(x, r.w - 1 - x) + mini(y, r.h - 1 - y) >= cut:
					_dig(r.x + x, r.y + y)
	var inn := [rooms[0]]
	var out := rooms.slice(1)
	while not out.is_empty():
		var bd := 1e9
		var bi := 0
		var bj := 0
		for i in inn.size():
			for j in out.size():
				var d := absf(inn[i].cx - out[j].cx) + absf(inn[i].cy - out[j].cy)
				if d < bd:
					bd = d
					bi = i
					bj = j
		_conn(inn[bi], out[bj])
		inn.append(out[bj])
		out.remove_at(bj)
	for i in 2:
		_conn(rooms[randi_range(1, rooms.size() - 1)], rooms[randi_range(1, rooms.size() - 1)])
	if cave:
		for p in [0.3, 0.0, 0.0]:
			var old := g.duplicate()
			for y in range(2, gn - 2):
				for x in range(2, gn - 2):
					if old[y * gn + x]:
						continue
					var n := 0
					for j in range(-1, 2):
						for i in range(-1, 2):
							n += old[(y + j) * gn + x + i]
					if n >= 5 or (n > 1 and randf() < p):
						_dig(x, y)
	boss_ = rooms[0]
	boss_.type = "boss"
	var d := bfs(boss_.cx, boss_.cy)
	var far: Dictionary = rooms[1]
	for r in rooms:
		if d[r.cy * gn + r.cx] > d[far.cy * gn + far.cx]:
			far = r
	far.type = "start"
	start = far
	var rest := rooms.filter(func(r): return r.type == "n")
	rest.shuffle()
	if rest.size() > 0:
		rest[0].type = "shrine"
	if rest.size() > 1:
		rest[1].type = "chest"
	if rest.size() > 2 and depth > 1:
		rest[2].type = "chest"
	_buduj()
	reach = bfs(far.cx, far.cy)
	var miss := 0
	for i in gn * gn:
		if g[i] == 1 and not block[i] and reach[i] < 0:
			miss += 1
	ok = reach[boss_.cy * gn + boss_.cx] >= 0 and miss < 9


func podloze(x: float, z: float) -> String:
	if las:
		return ["trawa", "ziemia", "liscie", "kamien"][gw[clampi(roundi(z), 0, gn * 2) * (gn * 2 + 1) + clampi(roundi(x), 0, gn * 2)]]
	return "zwir" if th.get("cave", 0) else "kamien"


func at(x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < gn and y < gn and g[y * gn + x] == 1


func walk(x: int, y: int) -> bool:
	return at(x, y) and not block[y * gn + x]


func otw(x: int, y: int) -> bool:
	return walk(x, y) and (reach.is_empty() or reach[y * gn + x] >= 0)


func bfs(sx: int, sy: int, maks := 1000000) -> PackedInt32Array:
	var d := PackedInt32Array()
	d.resize(gn * gn)
	d.fill(-1)
	var q := PackedInt32Array([sy * gn + sx])
	d[q[0]] = 0
	var h := 0
	var kier := [1, -1, gn, -gn]
	while h < q.size():
		var c := q[h]
		h += 1
		var v := d[c]
		if v >= maks:
			break
		for o: int in kier:
			var n := c + o
			if n >= 0 and n < d.size() and d[n] < 0 and g[n] == 1 and not block[n]:
				d[n] = v + 1
				q.append(n)
	return d


func los(ax: float, az: float, bx: float, bz: float) -> bool:
	var n := ceili(Vector2(bx - ax, bz - az).length() / 0.5)
	for i in range(1, n):
		var t := float(i) / n
		var x := int(floor(lerpf(ax, bx, t) / C))
		var y := int(floor(lerpf(az, bz, t) / C))
		if x < 0 or y < 0 or x >= gn or y >= gn or g[y * gn + x] != 1 or block[y * gn + x]:
			return false
	return true


func solid(x: float, z: float, r: float) -> Array:
	var i := fr(z) * gn + fr(x)
	var o := [x, z, r]
	if i < 0 or i >= block.size():
		return o
	if not cols.has(i):
		cols[i] = []
	cols[i].append(o)
	block[i] = 1
	return o


func unsolid(o: Array) -> void:
	var i := fr(o[1]) * gn + fr(o[0])
	if not cols.has(i):
		return
	cols[i].erase(o)
	if cols[i].is_empty():
		cols.erase(i)
		block[i] = 0


func collide(p: Vector2, r: float) -> Vector2:
	var cx := fr(p.x)
	var cy := fr(p.y)
	for y in range(cy - 1, cy + 2):
		for x in range(cx - 1, cx + 2):
			if not at(x, y):
				var n := Vector2(clampf(p.x, x * C, x * C + C), clampf(p.y, y * C, y * C + C))
				var v := p - n
				var d := v.length()
				if d < r:
					if d > 0.0001:
						p = n + v / d * r
					else:
						p += (near(p.x, p.y) - p) * 0.3
			else:
				var a = cols.get(y * gn + x)
				if a:
					for o in a:
						var v := p - Vector2(o[0], o[1])
						var d := v.length()
						var m: float = r + o[2]
						if d < m and d > 0.0001:
							p = Vector2(o[0], o[1]) + v / d * m
	return p


func near(x: float, z: float) -> Vector2:
	var b := 1e9
	var o := Vector2(x, z)
	var cx := fr(x)
	var cy := fr(z)
	for j in range(-4, 5):
		for i in range(-4, 5):
			if otw(cx + i, cy + j):
				var q := Vector2((cx + i + 0.5) * C, (cy + j + 0.5) * C)
				var d := q.distance_to(Vector2(x, z))
				if d < b:
					b = d
					o = q
	return o


func wolne(r: Dictionary) -> Vector2:
	for i in 30:
		var x := randi_range(r.x, r.x + r.w - 1)
		var y := randi_range(r.y, r.y + r.h - 1)
		if otw(x, y):
			return Vector2((x + 0.5) * C, (y + 0.5) * C)
	return near((r.cx + 0.5) * C, (r.cy + 0.5) * C)


# ---------- budowa lochu ----------
func _sek(x: float, z: float) -> int:
	return clampi(fr(z) / SEK, 0, 9) * 10 + clampi(fr(x) / SEK, 0, 9)


func _el(k: String, x: float, y: float, z: float, ry := 0.0, s := 1.0) -> void: # element z zestawu
	var sk := _sek(x, z)
	if not _mm.has(sk):
		_mm[sk] = {}
	if not _mm[sk].has(k):
		_mm[sk][k] = []
	_mm[sk][k].append(Transform3D(Basis(Vector3.UP, ry).scaled(Vector3(s, s, s)), Vector3(x, y, z)))
	var o: Dictionary = Dane.kit[k]
	var cs := cos(ry)
	var sn := sin(ry)
	for t in o.tor:
		var q: Dictionary = t.duplicate()
		q.x = x + (cs * t.x + sn * t.z) * s
		q.z = z + (-sn * t.x + cs * t.z) * s
		q.y = y + t.y * s
		q.s = randf() * 9.0
		torches.append(q)
	for c in o.sol:
		solid(x + (cs * c.x + sn * c.z) * s, z + (-sn * c.x + cs * c.z) * s, c.r * s)


func _bufor(x: float, z: float) -> Dictionary:
	var sk := _sek(x, z)
	if not _dir.has(sk):
		_dir[sk] = {"p": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray(), "m": PackedByteArray(), "i": PackedInt32Array()}
	return _dir[sk]


func _quad(b: Dictionary, p: Array, n: Vector3, kol: Array, ro: float, tx: int) -> void:
	var s: int = b.p.size()
	for i in 4:
		b.p.append(p[i])
		b.n.append(n)
		b.c.append(kol[i])
		b.m.append(int(ro * 255))
		b.m.append(0)
		b.m.append(0)
		b.m.append(tx)
	b.i.append_array(PackedInt32Array([s, s + 1, s + 2, s, s + 2, s + 3]))


static func _barwa(k: int, f: float) -> Color: # 10 ściana, 20 kamień; f = mnożnik barwy motywu
	var v := sqrt(maxf(0.0, f * 0.5))
	return Color(v, v, v, k / 255.0)


func _daleko(x: float, z: float, d: float) -> bool:
	for t in torches:
		if Vector2(t.x - x, t.z - z).length() <= d:
			return false
	return true


func _buduj() -> void:
	var cave: bool = th.get("cave", 0)
	var H := PackedFloat32Array()
	H.resize(gn * gn)
	for y in gn:
		for x in gn:
			if at(x, y):
				continue
			var n := false
			for j in range(-1, 2):
				for i in range(-1, 2):
					if at(x + i, y + j):
						n = true
			if not n:
				continue
			H[y * gn + x] = LO if at(x - 1, y) or at(x, y - 1) or (at(x - 1, y - 1) and not at(x + 1, y) and not at(x, y + 1)) else HI
	for y in range(1, gn - 1):
		for x in range(1, gn - 1):
			var X := x * C
			var Z := y * C
			var b := _bufor(X, Z)
			if at(x, y):
				var k := []
				for c in [[0, 1], [1, 1], [1, 0], [0, 0]]:
					var s := 1.0
					for a in [[0, 0], [-1, 0], [0, -1], [-1, -1]]:
						if not at(x + c[0] + a[0], y + c[1] + a[1]):
							s -= 0.2
					s = maxf(0.4, s)
					var v := sqrt(0.8 * s)
					k.append(Color(v, v, v, 1) if cave else _barwa(20, 0.5 * s))
				_quad(b, [Vector3(X, 0, Z + C), Vector3(X + C, 0, Z + C), Vector3(X + C, 0, Z), Vector3(X, 0, Z)], Vector3.UP, k, 0.92 if cave else 0.82, 9 if cave else 1)
				continue
			var h := H[y * gn + x]
			if h == 0:
				continue
			for q in [[1, 0, X + C, Z + C, X + C, Z], [0, 1, X, Z + C, X + C, Z + C], [-1, 0, X, Z, X, Z + C], [0, -1, X + C, Z, X, Z]]:
				var i: int = q[0]
				var j: int = q[1]
				var bz := 0.0
				if not at(x + i, y + j):
					bz = H[(y + j) * gn + x + i]
					if bz == 0:
						continue
				if bz >= h:
					continue
				var mx: float = (q[2] + q[4]) / 2.0
				var mz: float = (q[3] + q[5]) / 2.0
				if bz > 0:
					_quad(b, [Vector3(q[2], bz, q[3]), Vector3(q[4], bz, q[5]), Vector3(q[4], h, q[5]), Vector3(q[2], h, q[3])], Vector3(i, 0, j), [_barwa(10, 0.5), _barwa(10, 0.5), _barwa(10, 1), _barwa(10, 1)], 0.85, 3 if cave else 2)
					continue
				var ry := atan2(i, j)
				if cave:
					_el(("sk_hi%d" if h > 2 else "sk_lo%d") % (randi() % 4), mx, 0, mz, ry)
				elif h > 2:
					_el("sc_pil%d" % (randi() % 2) if (x * 3 + y * 5) % 4 == 0 else "sc_hi%d" % (randi() % 4), mx, 0, mz, ry)
				else:
					_el("sc_lo%d" % (randi() % 3), mx, 0, mz, ry)
			var gora := [Vector3(X, h, Z + C), Vector3(X + C, h, Z + C), Vector3(X + C, h, Z), Vector3(X, h, Z)]
			if h == LO:
				var kk := _barwa(10, 0.55)
				_quad(b, gora, Vector3.UP, [kk, kk, kk, kk], 0.9, 3)
				_el("%s%d" % ["sk_g" if cave else "sc_g", randi() % 3], X + 1, h, Z + 1, (randi() % 4) * PI / 2)
				if randf() < 0.3:
					_el("glaz", X + randf_range(0.4, 1.6), h, Z + randf_range(0.4, 1.6), randf() * 3.0)
			else:
				var tp: Array = th.top
				var kt := Color(sqrt(tp[0]), sqrt(tp[1]), sqrt(tp[2]), 1)
				_quad(b, gora, Vector3.UP, [kt, kt, kt, kt], 0.95, 0)
	# pochodnie, łańcuchy i sztandary na wysokich ścianach
	for y in range(1, gn - 1):
		for x in range(1, gn - 1):
			if H[y * gn + x] != HI:
				continue
			for q in [[1, 0], [0, 1]]:
				if not at(x + q[0], y + q[1]):
					continue
				var tx: float = (x + 0.5 + q[0] * 0.5) * C
				var tz: float = (y + 0.5 + q[1] * 0.5) * C
				var ry := PI / 2 if q[0] else 0.0
				if _daleko(tx, tz, 8.5):
					_el("j_swiatlo%d" % (randi() % 2) if cave else "pochodnia", tx + q[0] * 0.28, 0, tz + q[1] * 0.28, ry)
				elif cave:
					continue
				elif th.get("cells", 0) and randf() < 0.2:
					_el("lancuch", tx, 0, tz, ry)
				elif _daleko(tx, tz, 2.6) and randf() < 0.13:
					_el("sztandar", tx, 0, tz, ry)
				elif th.boss == "cult" and randf() < 0.3:
					_el("czaszki", tx, 0, tz, ry)
	_schody()
	for r in rooms:
		_urzadz(r)
	for k in 260:
		var x := randi_range(1, gn - 2)
		var y := randi_range(1, gn - 2)
		if not at(x, y):
			continue
		var t := randf()
		_el("gruz%d" % (randi() % 5) if t < 0.55 else ("kosci%d" % (randi() % 4) if t < 0.85 else "czaszka"), (x + randf()) * C, 0, (y + randf()) * C, randf() * TAU)


func _schody() -> void:
	var r := start
	var best = null
	for w in 2:
		for i in range(1, int(r.h if w else r.w) - 1):
			var x: int = r.x if w else r.x + i
			var y: int = r.y + i if w else r.y
			var dx := 0 if w else 1
			var dy := 1 if w else 0
			var dobre := true
			for k in [-1, 0, 1]:
				if not walk(x + dx * k, y + dy * k) or at(x + dx * k - (1 if w else 0), y + dy * k - (0 if w else 1)):
					dobre = false
			if not dobre:
				continue
			var d := absf(i - (r.h if w else r.w) / 2.0) + w * 0.5
			if best == null or d < best[3]:
				best = [x, y, w, d]
	if best == null:
		var p := near((r.x + r.w - 1.5) * C, (r.y + 1.5) * C)
		exit_ = {"x": p.x, "z": p.y, "sx": p.x, "sz": p.y}
		return
	var X: float = (best[0] + 0.5) * C
	var Z: float = (best[1] + 0.5) * C
	var a := PI / 2 if best[2] else 0.0
	_el("schody", X, 0, Z, a)
	exit_ = {"x": X + sin(a) * 1.3, "z": Z + cos(a) * 1.3, "sx": X - sin(a) * 0.5, "sz": Z - cos(a) * 0.5}


func _filar(x: int, y: int, zl := false) -> void:
	var o := "o_" if th.get("otch", 0) else ("j_" if th.get("cave", 0) else "f_")
	_el(o + ("zlamany%d" % (randi() % 3) if zl else "filar%d" % (randi() % 2)), (x + 0.5) * C, 0, (y + 0.5) * C)


func _swiece(x: float, z: float) -> void:
	if th.get("otch", 0):
		_el("krysztal%d" % (randi() % 3), x, 0, z, randf() * TAU, 0.5)
		torches.append({"x": x, "y": 0.5, "z": z, "s": randf() * 9.0, "p": 0.4, "cd": 1, "r": 4.5})
	else:
		_el("j_swiece%d" % (randi() % 2) if th.get("cave", 0) else "swiece%d" % (randi() % 3), x, 0, z)


func _urzadz(r: Dictionary) -> void:
	var okk := func(x: int, y: int) -> bool:
		return walk(x, y) and not (exit_ and Vector2((x + 0.5) * C - exit_.x, (y + 0.5) * C - exit_.z).length() < 2.9) and not (absi(x - r.cx) < 2 and absi(y - r.cy) < 2)
	var srx: float = (r.cx + 0.5) * C
	var srz: float = (r.cy + 0.5) * C
	if r.type == "boss":
		var m := 3 if r.w > 13 else 2
		for p in [[r.x + m, r.y + m], [r.x + r.w - 1 - m, r.y + m], [r.x + m, r.y + r.h - 1 - m], [r.x + r.w - 1 - m, r.y + r.h - 1 - m]]:
			_filar(p[0], p[1])
		for p in [[r.cx, r.y + 1], [r.x + 1, r.cy], [r.cx, r.y + r.h - 2], [r.x + r.w - 2, r.cy]]:
			if randf() < 0.8 or r.w > 13:
				_el("j_misa" if th.get("cave", 0) else "misa", (p[0] + 0.5) * C, 0, (p[1] + 0.5) * C)
		if th.boss == "king":
			_el("tron", srx, 0, (r.y + 0.5) * C)
		portal = {"x": srx, "z": srz, "on": false, "t": 0.0}
		return
	if r.type == "start":
		_swiece((r.x + 1.5) * C - 0.4, (r.y + 1.5) * C - 0.4)
		npc = {"x": (r.x + 1.5) * C + 1, "z": (r.y + 1.5) * C + 1.2}
	if r.type == "shrine":
		_el("oltarz", srx, 0, srz)
		shrine = {"x": srx, "z": srz, "kind": ["blood", "bone", "fury"].pick_random(), "used": false}
		_swiece(srx + 1.2, srz + 0.5)
	if r.type == "chest":
		props.append({"k": "chest", "x": srx, "z": srz, "ry": PI / 4, "hp": 1, "s": solid(srx, srz, 0.55)})
	if r.w >= 7 and r.h >= 7 and r.type != "shrine":
		var b := randf() < 0.35
		for p in [[r.x + 1, r.y + 1], [r.x + r.w - 2, r.y + 1], [r.x + 1, r.y + r.h - 2], [r.x + r.w - 2, r.y + r.h - 2]]:
			if okk.call(p[0], p[1]) and randf() < 0.8 and not (r.type == "start" and p[0] == r.x + 1 and p[1] == r.y + 1):
				_filar(p[0], p[1], b and randf() < 0.7)
	if th.get("cells", 0) and r.type != "start":
		for i in randi_range(1, 3):
			var x := randi_range(r.x + 1, r.x + r.w - 2)
			var y := randi_range(r.y + 1, r.y + r.h - 2)
			if okk.call(x, y) and okk.call(x + 1, y) and okk.call(x, y + 1) and okk.call(x - 1, y) and okk.call(x, y - 1):
				_el("klatka%d" % (randi() % 2), (x + 0.5) * C, 0, (y + 0.5) * C)
	for i in randi_range(0, 3):
		var x := randi_range(r.x + 1, r.x + r.w - 2)
		var y := randi_range(r.y + 1, r.y + r.h - 2)
		if r.type != "start" and okk.call(x, y) and okk.call(x + 1, y) and okk.call(x, y + 1):
			_el(("o_grob%d" if th.get("otch", 0) else ("j_grob%d" if th.get("cave", 0) else "f_grob%d")) % (randi() % 2), (x + 0.5) * C, 0, (y + 0.5) * C, 0.0 if randf() < 0.5 else PI / 2)
	var sr := Vector2(srx, srz)
	if r.type != "start" and randf() < 0.4:
		var p := wolne(r)
		if p.distance_to(sr) > 4:
			_el("j_misa" if th.get("cave", 0) else "misa", p.x, 0, p.y)
	if randf() < 0.5:
		var p := wolne(r)
		_swiece(p.x, p.y)
	for i in randi_range(1, 4):
		var p := wolne(r)
		if p.distance_to(sr) < 3:
			continue
		_rzecz(p.x + randf_range(-0.4, 0.4), p.y + randf_range(-0.4, 0.4))
		if randf() < 0.5:
			_rzecz(p.x + randf_range(0.7, 0.9) * [-1, 1].pick_random(), p.y + randf_range(-0.6, 0.6))


func _rzecz(x: float, z: float) -> void:
	if at(fr(x), fr(z)):
		props.append({"k": "urn" if randf() < 0.5 else "barrel", "x": x, "z": z, "ry": randf() * TAU, "hp": 1, "s": null})


func _siatki() -> void: # po udanym losowaniu: siatki na karcie graficznej
	for sk: int in _dir:
		var b: Dictionary = _dir[sk]
		if b.p.is_empty():
			continue
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = b.p
		a[Mesh.ARRAY_NORMAL] = b.n
		a[Mesh.ARRAY_COLOR] = b.c
		a[Mesh.ARRAY_CUSTOM0] = b.m
		a[Mesh.ARRAY_INDEX] = b.i
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		var n := MeshInstance3D.new()
		n.mesh = m
		n.material_override = Dane.mat_loch
		add_child(n)
		kaw.append([n, (sk % 10 + 0.5) * SEK * C, (sk / 10 + 0.5) * SEK * C, SEK * C * 0.75])
	for sk: int in _mm:
		for k: String in _mm[sk]:
			var l: Array = _mm[sk][k]
			var m := MultiMesh.new()
			m.transform_format = MultiMesh.TRANSFORM_3D
			m.mesh = Dane.kit[k].m
			m.instance_count = l.size()
			for i in l.size():
				m.set_instance_transform(i, l[i])
			var n := MultiMeshInstance3D.new()
			n.multimesh = m
			n.material_override = Dane.mat_loch
			if k.begins_with("gruz") or k.begins_with("kosci") or k == "czaszka" or k.begins_with("swiece"):
				n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(n)
			kaw.append([n, (sk % 10 + 0.5) * SEK * C, (sk / 10 + 0.5) * SEK * C, SEK * C * 0.75])
	_mm.clear()
	_dir.clear()
	baza_props = []


# ---------- powierzchnia ----------
static func wczytaj_las() -> Poziom:
	var p := Poziom.new()
	var q = Dane.Paczka.new("res://dane/las.bin")
	var h: Dictionary = q.h
	p.las = true
	p.gn = 100
	p.th = h.th
	p.g = q.daj(h.g)
	p.occ = q.daj(h.occ)
	p.block = q.daj(h.block)
	p.gw = q.daj(h.gw)
	p.seen.resize(p.gn * p.gn)
	for c in h.cols:
		var i := fr(c[1]) * p.gn + fr(c[0])
		if not p.cols.has(i):
			p.cols[i] = []
		p.cols[i].append([float(c[0]), float(c[1]), float(c[2])])
	p.start = {"cx": int(h.start.cx), "cy": int(h.start.cy)}
	p.torches = h.torches
	p.gates = h.gates
	p.mobs = h.mobs
	p.npc = {"x": float(h.npc.x), "z": float(h.npc.z)}
	p.shrines = h.shrines
	p.lands = h.lands
	p.baza_props = h.props
	var mat := ShaderMaterial.new()
	mat.shader = Dane.sz_swiat
	mat.set_shader_parameter("u_tex", Dane.u_tex)
	mat.set_shader_parameter("u_gr", Dane.u_gr)
	mat.set_shader_parameter("u_gn", Dane.u_gn)
	mat.set_shader_parameter("loch", false)
	var mr: ShaderMaterial = mat.duplicate()
	var tx: Array = Dane.obrazy(q, h.tex, 1024 if Dane.opcje.graf == "niska" else 2048)
	mr.set_shader_parameter("u_map", tx[0])
	mr.set_shader_parameter("u_nmap", tx[1])
	var RS := RenderingServer
	for c in h.ch:
		var fmt: int = RS.ARRAY_FORMAT_VERTEX | RS.ARRAY_FORMAT_NORMAL | RS.ARRAY_FORMAT_COLOR | RS.ARRAY_FORMAT_CUSTOM0 | RS.ARRAY_FORMAT_INDEX
		if c.uv:
			fmt |= RS.ARRAY_FORMAT_TEX_UV
		fmt |= RS.ARRAY_FLAG_FORMAT_CURRENT_VERSION
		var bb := AABB(Vector3(c.bb[0], c.bb[1], c.bb[2]), Vector3(c.bb[3], c.bb[4], c.bb[5]))
		var m := RS.mesh_create()
		RS.mesh_add_surface(m, {"primitive": RS.PRIMITIVE_TRIANGLES, "format": fmt, "vertex_data": q.daj(c.v), "attribute_data": q.daj(c.a), "vertex_count": int(c.n), "index_data": q.daj(c.i), "index_count": int(c.ni), "aabb": bb})
		var n := Kawalek.new()
		n.siatka = m
		n.mat = mr if c.uv else mat
		n.bb = bb
		p.add_child(n)
		p.kaw.append([n, float(c.x), float(c.z), maxf(float(c.r), 14.2)])
	p._rosliny(q, mat)
	p._trawnik(q)
	for r in p.baza_props:
		if r.sol:
			var i := fr(r.z) * p.gn + fr(r.x)
			for o in p.cols.get(i, []):
				if absf(o[0] - r.x) < 0.02 and absf(o[1] - r.z) < 0.02:
					p.unsolid(o)
					break
	p.reach = p.bfs(p.start.cx, p.start.cy)
	return p


func _rosliny(q, mat: ShaderMaterial) -> void: # drzewa, krzewy, głazy i trawa: wspólne siatki, tysiące egzemplarzy
	var im := Image.new()
	im.load_webp_from_buffer(q.daj(q.h.lis))
	im.convert(Image.FORMAT_RGBA8)
	im.generate_mipmaps()
	mat.set_shader_parameter("u_lis", ImageTexture.create_from_image(im))
	var sm := {}
	for k: String in q.h.ros:
		sm[k] = Dane.siatka(q, q.h.ros[k], 0)
	var slabo: bool = Dane.opcje.graf == "niska"
	for r in q.h.roz:
		var k: String = r[1]
		var niskie: bool = k.begins_with("tuft") or k.begins_with("fern")
		var m := MultiMesh.new()
		m.transform_format = MultiMesh.TRANSFORM_3D
		m.use_colors = true
		m.mesh = sm[k]
		m.instance_count = int(r[2])
		m.buffer = q.daj(r[3]).to_float32_array()
		if slabo and niskie:
			m.visible_instance_count = ceili(int(r[2]) * 0.5)
		var n := MultiMeshInstance3D.new()
		n.multimesh = m
		n.material_override = mat
		if niskie or (slabo and k.begins_with("bush")):
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)
		kaw.append([n, (int(r[0]) % 10 + 0.5) * 20.0, (int(r[0]) / 10 + 0.5) * 20.0, 12.5])


func _trawnik(q) -> void: # niska trawa: ten sam wzór kępek w każdym kawałku 10 m, gdzie mapa pokazuje trawę
	var im := Image.new()
	im.load_png_from_buffer(q.daj(q.h.tm))
	im.convert(Image.FORMAT_R8)
	var mt := ShaderMaterial.new()
	mt.shader = load("res://szejdery/trawa.gdshader")
	mt.set_shader_parameter("u_maska", ImageTexture.create_from_image(im))
	mt.set_shader_parameter("u_tex", Dane.u_tex)
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_colors = true
	m.mesh = Dane.siatka(q, q.h.tk, 0)
	m.instance_count = int(q.h.tn)
	m.buffer = q.daj(q.h.tw).to_float32_array()
	m.visible_instance_count = int(q.h.tn * {"wysoka": 1.0, "srednia": 0.75, "niska": 0.4}[Dane.opcje.graf])
	for z in 20:
		for x in 20:
			if q.h.tg[z * 20 + x] == 0:
				continue
			var n := MultiMeshInstance3D.new()
			n.multimesh = m
			n.material_override = mt
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.custom_aabb = AABB(Vector3(-0.3, -0.6, -0.3), Vector3(10.6, 1.4, 10.6))
			n.position = Vector3(x * 10.0, 0, z * 10.0)
			add_child(n)
			kaw.append([n, x * 10.0 + 5.0, z * 10.0 + 5.0, 5.3])


class Kawalek:
	extends Node3D
	var siatka: RID
	var mat: Material
	var bb: AABB
	var inst: RID

	func _enter_tree() -> void:
		if not inst.is_valid():
			inst = RenderingServer.instance_create2(siatka, get_world_3d().scenario)
			RenderingServer.instance_geometry_set_material_override(inst, mat.get_rid())
		else:
			RenderingServer.instance_set_scenario(inst, get_world_3d().scenario)
		RenderingServer.instance_set_visible(inst, is_visible_in_tree())

	func _exit_tree() -> void:
		RenderingServer.instance_set_scenario(inst, RID())

	func _notification(w: int) -> void:
		if w == NOTIFICATION_VISIBILITY_CHANGED and inst.is_valid():
			RenderingServer.instance_set_visible(inst, is_visible_in_tree())
		elif w == NOTIFICATION_PREDELETE:
			if inst.is_valid():
				RenderingServer.free_rid(inst)
			if siatka.is_valid():
				RenderingServer.free_rid(siatka)


func odnow() -> void: # powierzchnia zostaje w pamięci, wracają beczki i kapliczki
	for p in props:
		if p.get("s"):
			unsolid(p.s)
	props = []
	for p in baza_props:
		props.append({"k": p.k, "x": float(p.x), "z": float(p.z), "ry": float(p.ry), "hp": 1, "s": solid(p.x, p.z, 0.55) if p.sol else null})
	for s in shrines:
		s.used = false
		s.kind = ["blood", "bone", "fury"].pick_random()
	shrine = shrines[0] if shrines.size() else null
	sieci = []
	groby = []
	czas = 0.0
	brudna = true


func pokaz(x: float, z: float, zasieg: float) -> void: # rysujemy tylko to, co w zasięgu
	for k in kaw:
		var w: bool = absf(k[1] - x) < zasieg + k[3] and absf(k[2] - z) < zasieg + k[3]
		if k[0].visible != w:
			k[0].visible = w
