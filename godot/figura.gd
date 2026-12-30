class_name Figura
extends Node3D
# Postać na szkielecie: klatki animacji wprost z gry, przejścia między ruchami, własne ustawienie kości.

var f                       # Dane.Fig
var skel: RID
var czesci: Array[MeshInstance3D] = []
var poza := PackedVector3Array()
var stara := PackedVector3Array()
var klip := ""
var t := 0.0
var tempo := 1.0
var petla := true
var mix := 1.0
var mix_t := 0.16
var nb := 24
# rozpad na kości
var lot: Array = []
var lot_baza := PackedVector3Array()


func ustaw(ff) -> void:
	f = ff
	nb = f.nb
	poza.resize(nb * 4)
	skel = RenderingServer.skeleton_create()
	RenderingServer.skeleton_allocate_data(skel, nb, false)
	for i in f.siatki.size():
		dodaj(f.siatki[i], f.mat)


func dodaj(m: Mesh, mat: Material) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = m
	n.material_override = mat
	n.custom_aabb = f.gr
	add_child(n)
	RenderingServer.instance_attach_skeleton(n.get_instance(), skel)
	czesci.append(n)
	return n


func _notification(w: int) -> void:
	if w == NOTIFICATION_PREDELETE and skel.is_valid():
		RenderingServer.free_rid(skel)


func param(n: StringName, v: Variant) -> void:
	for c in czesci:
		c.set_instance_shader_parameter(n, v)


func graj(k: String, sp := 1.0, przej := 0.16, zap := true) -> void:
	tempo = sp
	if k == klip and zap:
		return
	if klip != "" and przej > 0.0:
		stara = poza.duplicate()
		mix = 0.0
		mix_t = przej
	klip = k
	petla = zap
	t = 0.0


func dlug() -> float:
	return f.klipy[klip].d


static func probka(kl: Dictionary, u: float, n4: int, out: PackedVector3Array) -> PackedVector3Array:
	var b: PackedVector3Array = kl.b
	var x: float = clampf(u, 0.0, 1.0) * (int(kl.n) - 1)
	var i0 := int(x)
	var fr := x - i0
	var o0 := i0 * n4
	if fr < 0.02 or i0 >= int(kl.n) - 1:
		return b.slice(o0, o0 + n4)
	var o1 := o0 + n4
	for i in n4:
		out[i] = b[o0 + i].lerp(b[o1 + i], fr)
	return out


func krok(dt: float) -> void: # zwykłe odtwarzanie klipu
	var kl: Dictionary = f.klipy[klip]
	t += dt * tempo
	var u: float = t / float(kl.d)
	u = fposmod(u, 1.0) if petla else minf(u, 1.0)
	poza = probka(kl, u, nb * 4, poza)
	miksuj(dt)
	wyslij()


func miksuj(dt: float) -> void:
	if mix >= 1.0:
		return
	mix = minf(1.0, mix + dt / mix_t)
	var w := mix * mix * (3.0 - 2.0 * mix)
	for i in nb * 4:
		poza[i] = stara[i].lerp(poza[i], w)


func wyslij() -> void:
	for b in nb:
		var i := b * 4
		RenderingServer.skeleton_bone_set_transform(skel, b, Transform3D(poza[i], poza[i + 1], poza[i + 2], poza[i + 3]))


func kosc(b: int) -> Transform3D:
	var i := b * 4
	return Transform3D(poza[i], poza[i + 1], poza[i + 2], poza[i + 3])


func punkt(b: int, p: Vector3) -> Vector3: # punkt w układzie kości -> układ postaci
	return kosc(b) * (_bind(b) * p)


func _bind(b: int) -> Transform3D:
	if f.bind.is_empty():
		return Transform3D.IDENTITY
	var i := b * 4
	return Transform3D(f.bind[i], f.bind[i + 1], f.bind[i + 2], f.bind[i + 3])


func rozsyp(dx: float, dz: float, s: float) -> void: # kierunek w świecie
	lot_baza = poza.duplicate()
	lot.clear()
	for i in nb:
		lot.append([Vector3.ZERO, Vector3(dx * randf_range(0.4, 1) * s + randf_range(-2, 2), randf_range(1.5, 5), dz * randf_range(0.4, 1) * s + randf_range(-2, 2)), 0.0, randf_range(-9, 9)])


func lec(dt: float) -> void:
	var sk := scale.x
	var inw := global_transform.basis.orthonormalized().inverse()
	for b in nb:
		var l = lot[b]
		var v: Vector3 = l[1]
		var p: Vector3 = l[0]
		v.y -= 14.0 * dt
		p += v * dt
		l[2] += l[3] * dt
		var piv := _bind(b).origin
		var bz := Basis(lot_baza[b * 4], lot_baza[b * 4 + 1], lot_baza[b * 4 + 2])
		var o := lot_baza[b * 4 + 3] + bz * piv
		if o.y * sk + p.y < 0.12 and v.y < 0:
			v *= Vector3(0.6, -0.35, 0.6)
			l[3] *= 0.5
			p.y = 0.12 - o.y * sk
		l[0] = p
		l[1] = v
		var obr := Basis.from_euler(Vector3(l[2], l[2] * 0.6, 0))
		bz = bz * obr
		RenderingServer.skeleton_bone_set_transform(skel, b, Transform3D(bz, o - bz * piv + inw * p / sk))
