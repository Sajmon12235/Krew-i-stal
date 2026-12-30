class_name Iskry
extends Node3D
# Cząstki (pierścień miejsc w pamięci karty), ślady na ziemi, płomienie i obrazki rysowane co klatkę.

const N := 1000
const ND := 90
const NS := 420
var mm: MultiMesh
var md: MultiMesh
var ms: MultiMesh
var mp: MultiMesh
var i_ := 0
var id_ := 0
var ile := 1.0
var czas := 0.0
var mat: ShaderMaterial
var bufor := PackedFloat32Array()
var ns := 0
var swiatla: Array = []   # [poz, promień, kolor, życie, t]


func _ready() -> void:
	mat = ShaderMaterial.new()
	mat.shader = load("res://szejdery/iskry.gdshader")
	mat.set_shader_parameter("u_tex", Dane.u_tex)
	md = _nowy(ND, 0)
	mp = _nowy(1, 1)
	mm = _nowy(N, 2)
	ms = _nowy(NS, 1)
	bufor.resize(NS * 20)


func _nowy(n: int, pr: int) -> MultiMesh:
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_colors = true
	m.use_custom_data = true
	var q := ArrayMesh.new()
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-1, -1, 0), Vector3(1, -1, 0), Vector3(1, 1, 0), Vector3(-1, 1, 0)])
	a[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	q.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	m.mesh = q
	m.instance_count = n
	for i in n:
		m.set_instance_transform(i, Transform3D(Vector3.ZERO, Vector3(0, 0, -100), Vector3(0.001, 0, 0), Vector3(0, -900, 0)))
		m.set_instance_color(i, Color(0, 0, 0, 0))
		m.set_instance_custom_data(i, Color(0, 0, 0, 0))
	var w := MultiMeshInstance3D.new()
	w.multimesh = m
	var mt := mat.duplicate() as ShaderMaterial
	mt.render_priority = pr
	w.material_override = mt
	w.custom_aabb = AABB(Vector3(-500, -50, -500), Vector3(1000, 200, 1000))
	w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(w)
	return m


# o: v, g, dr, zycie, s0, s1, a, k, add, rot, vr, st, fl, fi
func dodaj(p: Vector3, c: Color, o := {}) -> void:
	if ile < 1.0 and randf() > ile:
		return
	var kod: int = int(o.get("k", 0)) + int(o.get("fl", 0)) * 16 + (64 if o.has("fi") else 0) + (128 if o.get("add", 1) else 0)
	mm.set_instance_transform(i_, Transform3D(o.get("v", Vector3.ZERO), Vector3(o.get("g", 0.0), o.get("dr", 0.0), czas), Vector3(o.get("zycie", 1.0), o.get("s0", 0.1), o.get("s1", 0.0)), p))
	c.a = o.get("a", 1.0)
	mm.set_instance_color(i_, c)
	mm.set_instance_custom_data(i_, Color(kod, o.get("rot", 0.0), o.get("vr", 0.0), o.get("st", 0.0)))
	i_ = (i_ + 1) % N


func wybuch(n: int, p: Vector3, sp: float, c: Color, o := {}) -> void:
	for i in n:
		var a := randf() * TAU
		var u := randf_range(-0.3, 1.0)
		var r := sqrt(maxf(0.0, 1.0 - u * u))
		var v := sp * randf_range(0.35, 1.0)
		var q := o.duplicate()
		q["v"] = o.get("v", Vector3(cos(a) * r * v, u * v, sin(a) * r * v))
		q["zycie"] = float(o.get("zycie", 1.0)) * randf_range(0.6, 1.2)
		q["s0"] = float(o.get("s0", 0.1)) * randf_range(0.6, 1.3)
		dodaj(p, c, q)


func swiatlo(p: Vector3, r: float, c: Color, zycie: float) -> void:
	swiatla.append([p, r, c, zycie, 0.0])


func slad(x: float, z: float, s: float, c: Color, a: float, k := 4, zycie := 60.0, add := 0) -> void:
	md.set_instance_transform(id_, Transform3D(Vector3.ZERO, Vector3(0, 0, czas), Vector3(zycie, s, s), Vector3(x, 0.035, z)))
	md.set_instance_color(id_, Color(c.r, c.g, c.b, a))
	md.set_instance_custom_data(id_, Color(k + 16 + 1024 + (128 if add else 0), randf() * TAU, 0, 0))
	id_ = (id_ + 1) % ND


func krew(p: Vector3, n: int, c: Color) -> void:
	wybuch(n, p, 4.5, c, {"a": 0.9, "add": 0, "g": 13.0, "zycie": 0.7, "s0": 0.085, "s1": 0.05})
	wybuch(n >> 2, p, 1.2, c, {"a": 0.4, "add": 0, "zycie": 0.5, "s0": 0.35, "s1": 0.7, "k": 3})
	slad(p.x + randf_range(-0.5, 0.5), p.z + randf_range(-0.5, 0.5), randf_range(0.5, 1.1), c * 0.45, 0.85)


func pierscien(x: float, z: float, r: float, c: Color) -> void:
	dodaj(Vector3(x, 0.09, z), c, {"s0": 0.4, "s1": r, "zycie": 0.5, "k": 2, "fl": 1, "a": 1.2})


func kurz(x: float, z: float, n: int) -> void:
	for i in n:
		var a := randf() * TAU
		var v := randf_range(1, 4.5)
		dodaj(Vector3(x, randf_range(0.1, 0.4), z), Color(0.1, 0.09, 0.085), {"v": Vector3(cos(a) * v, randf_range(0.3, 1.4), sin(a) * v), "dr": 2.6, "zycie": randf_range(0.6, 1.4), "s0": randf_range(0.3, 0.6), "s1": randf_range(1, 1.9), "a": 0.5, "add": 0, "k": 3, "rot": randf() * TAU, "vr": randf_range(-0.6, 0.6)})


# obrazek na jedną klatkę
func spr(p: Vector3, w: float, h: float, rot: float, fl: int, r: float, g: float, b: float, a: float, k: int, add: float) -> void:
	if ns >= NS:
		return
	var o := ns * 20
	ns += 1
	bufor[o] = 0; bufor[o + 1] = 0; bufor[o + 2] = 1; bufor[o + 3] = p.x
	bufor[o + 4] = 0; bufor[o + 5] = 0; bufor[o + 6] = w; bufor[o + 7] = p.y
	bufor[o + 8] = 0; bufor[o + 9] = 0; bufor[o + 10] = h; bufor[o + 11] = p.z
	bufor[o + 12] = r; bufor[o + 13] = g; bufor[o + 14] = b; bufor[o + 15] = a
	bufor[o + 16] = k + fl * 16 + 512; bufor[o + 17] = rot; bufor[o + 18] = 0; bufor[o + 19] = add


func wyslij() -> void:
	ms.visible_instance_count = ns
	if ns > 0:
		ms.buffer = bufor
	ns = 0


func plomienie(tor: Array, kol: Color) -> void: # pochodnie i misy na cały poziom
	var l := []
	for T in tor:
		if T.get("cd", 0) or T.get("camp", 0):
			continue
		var s := 1.9 if T.get("big", 0) else 1.0
		for i in 6:
			var p := Vector3(T.x, T.y - 0.12, T.z)
			if T.get("big", 0):
				p += Vector3(cos(i * 2.4) * 0.17, 0, sin(i * 2.4) * 0.17)
			l.append([Transform3D(Vector3.ZERO, Vector3(s, i / 6.0 + float(T.s), 0), Vector3(0.667, 0.17 * s, 0.27 * s), p), Color(kol.r, kol.g, kol.b, 0.75), Color(128 + 256, 0, 0, 0)])
	mp.instance_count = maxi(1, l.size())
	if l.is_empty():
		mp.set_instance_transform(0, Transform3D(Vector3.ZERO, Vector3.ZERO, Vector3(1, 0, 0), Vector3(0, -900, 0)))
	for i in l.size():
		mp.set_instance_transform(i, l[i][0])
		mp.set_instance_color(i, l[i][1])
		mp.set_instance_custom_data(i, l[i][2])


func czysc() -> void:
	swiatla.clear()
	for m: MultiMesh in [mm, md]:
		for i in m.instance_count:
			m.set_instance_transform(i, Transform3D(Vector3.ZERO, Vector3(0, 0, -1000), Vector3(0.001, 0, 0), Vector3(0, -900, 0)))
