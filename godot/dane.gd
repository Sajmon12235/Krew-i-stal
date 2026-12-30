extends Node
# Wczytywanie paczek danych wyciągniętych z gry w przeglądarce: modele, animacje, tekstury i tabele.

var D := {}            # tabele z gry
var paczki := {}
var u_tex: Texture2DArray
var u_gr: Texture2DArray
var sz_postac: Shader
var sz_swiat: Shader
var mat_bez: ShaderMaterial    # rzeczy bez kości i bez tekstury
var mat_kosci: ShaderMaterial  # postacie bez tekstury
var mat_loch: ShaderMaterial
var fig := {}          # rodzaj -> wczytana postać
var przed := {}        # klucz -> siatka przedmiotu
var ik := {}           # klucz -> miniatura
var kit := {}          # elementy lochów
var ikony: Texture2D
var czc: Font
var czc_b: Font
var opcje := {"graf": "srednia", "v": {"ogolna": 100, "muzyka": 100, "otoczenie": 100, "efekty": 100, "kroki": 100}, "cisza": false, "kl": false, "widok": 1.0, "bohater": "orc"}

const IK := ["light", "heavy", "crit", "dash", "roar", "block", "pot", "axe", "off", "helm", "armor", "boots", "amulet", "ring", "bag", "menu", "snd", "mut", "exit", "film"]
const WIDOKI := [1.0, 1.5, 2.0, 3.0]   # przybliżenia przycisku View
const CAST := ["orc", "elf", "pal", "dem"]


class Paczka:
	var h: Dictionary
	var b: PackedByteArray
	var baza := 0

	func _init(plik: String) -> void:
		var f := FileAccess.open(plik, FileAccess.READ)
		if f == null:
			push_error("Brak pliku " + plik)
			return
		var n := f.get_32()
		b = f.get_buffer(f.get_length() - 4).decompress(n, FileAccess.COMPRESSION_DEFLATE)
		var m := b.decode_u32(0)
		h = JSON.parse_string(b.slice(4, 4 + m).get_string_from_utf8())
		baza = 4 + m

	func daj(o) -> PackedByteArray:
		return b.slice(baza + int(o[0]), baza + int(o[0]) + int(o[1]))


class Fig:
	var k := ""
	var sc := 1.0
	var nb := 24
	var klipy := {}     # nazwa -> {d, n, b: PackedVector3Array}
	var siatki: Array[ArrayMesh] = []
	var mat: ShaderMaterial
	var gr: AABB
	var bind := PackedVector3Array()   # ustawienie kości w spoczynku (nowe modele)
	var kula = null                    # świecący koniec kostura


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	D = JSON.parse_string(FileAccess.get_file_as_string("res://dane/dane.json"))
	var cf := ConfigFile.new()
	if cf.load("user://opcje.cfg") == OK:
		opcje.graf = cf.get_value("o", "graf", "srednia")
		opcje.cisza = cf.get_value("o", "cisza", false)
		opcje.widok = float(cf.get_value("o", "widok", 1.0))
		if not opcje.widok in WIDOKI:
			opcje.widok = 1.0
		opcje.kl = cf.get_value("o", "kl", false)
		opcje.bohater = cf.get_value("o", "bohater", "orc")
		for q: String in opcje.v:
			opcje.v[q] = cf.get_value("v", q, 100)
	var s := SystemFont.new()
	s.font_names = PackedStringArray(["Noto Serif", "serif", "DejaVu Serif"])
	s.font_weight = 600
	czc = s
	var s2 := SystemFont.new()
	s2.font_names = s.font_names
	s2.font_weight = 800
	czc_b = s2
	ikony = load("res://grafika/ikony.png")
	sz_postac = load("res://szejdery/postac.gdshader")
	sz_swiat = load("res://szejdery/swiat.gdshader")


func zapisz_opcje() -> void:
	var cf := ConfigFile.new()
	for q in ["graf", "cisza", "bohater", "kl", "widok"]:
		cf.set_value("o", q, opcje[q])
	for q: String in opcje.v:
		cf.set_value("v", q, opcje.v[q])
	cf.save("user://opcje.cfg")


func podstawa() -> void: # tekstury wspólne, elementy lochów i przedmioty
	if u_tex:
		return
	var p := Paczka.new("res://dane/tekstury.bin")
	u_tex = _tablica(p, p.h.t)
	u_gr = _tablica(p, p.h.g)
	mat_bez = material(false, null)
	mat_kosci = material(true, null)
	mat_loch = ShaderMaterial.new()
	mat_loch.shader = sz_swiat
	mat_loch.set_shader_parameter("u_tex", u_tex)
	mat_loch.set_shader_parameter("u_gr", u_gr)
	mat_loch.set_shader_parameter("loch", true)
	p = Paczka.new("res://dane/lochy.bin")
	for k: String in p.h:
		var q: Dictionary = p.h[k]
		kit[k] = {"m": siatka(p, q, 0), "tor": q.tor, "sol": q.sol, "gr": q.gr}
	p = Paczka.new("res://dane/itemy.bin")
	for k: String in p.h.s:
		var q: Dictionary = p.h.s[k]
		przed[k] = {"m": siatka(p, q, 24), "c": Vector3(q.c0[0], q.c0[1], q.c0[2]), "r": float(q.r)}
	for k: String in p.h.ik:
		var im := Image.new()
		im.load_webp_from_buffer(p.daj(p.h.ik[k]))
		ik[k] = ImageTexture.create_from_image(im)


func _tablica(p: Paczka, l: Array) -> Texture2DArray:
	var a: Array[Image] = []
	for o in l:
		var im: Image
		if int(o[1]) == 1048576:
			im = Image.create_from_data(512, 512, false, Image.FORMAT_RGBA8, p.daj(o))
		else:
			im = Image.new()
			im.load_webp_from_buffer(p.daj(o))
			im.convert(Image.FORMAT_RGBA8)
			if opcje.graf == "niska":
				im.resize(512, 512, Image.INTERPOLATE_BILINEAR)
		im.generate_mipmaps()
		a.append(im)
	var t := Texture2DArray.new()
	t.create_from_images(a)
	return t


func material(kosci: bool, tx) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = sz_postac
	m.set_shader_parameter("u_tex", u_tex)
	m.set_shader_parameter("kosci", kosci)
	if tx:
		m.set_shader_parameter("u_map", tx[0])
		m.set_shader_parameter("u_nmap", tx[1])
	return m


func obrazy(p: Paczka, l: Array, maks := 2048) -> Array:
	var r := []
	for o in l:
		var im := Image.new()
		if o.f == "webp":
			im.load_webp_from_buffer(p.daj(o.b))
		else:
			im.load_jpg_from_buffer(p.daj(o.b))
		if im.get_width() > maks:
			im.resize(maks, maks * im.get_height() / im.get_width(), Image.INTERPOLATE_BILINEAR)
		im.generate_mipmaps()
		r.append(ImageTexture.create_from_image(im))
	return r


func siatka(p: Paczka, q: Dictionary, off: int) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	var poz := p.daj(q.p)
	a[Mesh.ARRAY_VERTEX] = poz.to_vector3_array()
	a[Mesh.ARRAY_NORMAL] = p.daj(q.nr).to_vector3_array()
	a[Mesh.ARRAY_COLOR] = p.daj(q.c).to_color_array()
	a[Mesh.ARRAY_CUSTOM0] = p.daj(q.m)
	a[Mesh.ARRAY_INDEX] = p.daj(q.i).to_int32_array()
	if q.has("uv"):
		a[Mesh.ARRAY_TEX_UV] = p.daj(q.uv).to_vector2_array()
	var fl := Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	if q.has("j"):
		var j := p.daj(q.j).to_int32_array()
		if off > 0:
			for i in j.size():
				j[i] += off
		a[Mesh.ARRAY_BONES] = j
		a[Mesh.ARRAY_WEIGHTS] = p.daj(q.w).to_float32_array()
		a[Mesh.ARRAY_CUSTOM1] = poz.to_float32_array()
		fl |= Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, fl)
	return m


func figura(k: String) -> Fig:
	if fig.has(k):
		return fig[k]
	var zr := "wilk" if k == "wilka" else ("gob" if k == "gobw" else k)
	if zr != k and k == "gobw":
		fig[k] = figura(zr)
		return fig[k]
	var p := Paczka.new("res://dane/%s.bin" % k)
	var f := Fig.new()
	f.k = k
	f.sc = p.h.sc
	f.nb = int(p.h.nb)
	for c: String in p.h.klipy:
		var q: Dictionary = p.h.klipy[c]
		f.klipy[c] = {"d": float(q.d), "n": int(q.n), "b": p.daj(q.b).to_vector3_array()}
	for q in p.h.siatki:
		f.siatki.append(siatka(p, q, 0))
	if p.h.tex.size() > 0:
		f.mat = material(true, obrazy(p, p.h.tex, 1024 if opcje.graf == "niska" else 2048))
	elif k == "wilka":
		f.mat = figura("wilk").mat
	else:
		f.mat = mat_kosci
	if p.h.has("bind"):
		f.bind = p.daj(p.h.bind).to_vector3_array()
	f.kula = p.h.get("kula")
	f.gr = AABB(Vector3(-3, -1, -3), Vector3(6, 7, 6))
	fig[k] = f
	return f


func zwolnij(zostaw: Array) -> void: # postacie, których na tym piętrze nie ma
	for k: String in fig.keys():
		if not k in zostaw:
			fig.erase(k)


func ikona(n: String, h: String) -> AtlasTexture:
	var t := AtlasTexture.new()
	t.atlas = ikony
	t.region = Rect2(IK.find(n) * 96, CAST.find(h) * 96, 96, 96)
	return t


static func kol(a) -> Color:
	return Color(a[0], a[1], a[2])


static func v3(a) -> Vector3:
	return Vector3(a[0], a[1], a[2])
