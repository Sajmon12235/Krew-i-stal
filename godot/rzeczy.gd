class_name Rzeczy
# Przedmioty, zapisy i wyliczenia bohatera. H to słownik zapisywany na dysku.


static func hc(kto: String) -> Dictionary:
	return Dane.D.HEROES[kto]


static func plik(kto: String) -> String:
	return "user://zapis_%s.json" % kto


static func zapisz(H: Dictionary) -> bool:
	H.kiedy = Time.get_unix_time_from_system()
	var f := FileAccess.open(plik(H.cls) + ".tmp", FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(H))
	f.close()
	return DirAccess.rename_absolute(plik(H.cls) + ".tmp", plik(H.cls)) == OK


static func wczytaj(kto: String):
	if not FileAccess.file_exists(plik(kto)):
		return null
	var h = JSON.parse_string(FileAccess.get_file_as_string(plik(kto)))
	if not h is Dictionary or not h.has("eq"):
		return null
	if kto == "orc":
		_dwa_topory(h)
	if hc(kto).get("nosh", false) and h.sk.get("block", 1) > 1: # bez tarczy punkty z bloku wracają do rozdania
		h.tp += int(h.sk.block) - 1
		h.sk.block = 1
	return h


static func _dwa_topory(h: Dictionary) -> void: # tarcze ze starszych zapisów Siepacza stają się drugim toporem
	var naz := {"Kolczasta tarcza": "Drugi topór", "Puklerz": "Ciężki topór", "Pawęż": "Berdysz"}
	for it in [h.eq.off] + h.inv:
		if not it or it.s != "off" or not it.has("blk"):
			continue
		it.erase("blk")
		it.erase("b")
		it.a.dmg = it.a.get("dmg", 0) + roundi((4 + it.l * 1.2) * (1 + it.r * 0.12))
		for k: String in naz:
			it.n = String(it.n).replace(k, naz[k])
		if it.has("p"):
			it.n = hc("orc").leg[2].n
			it.d = hc("orc").leg[2].d


static func usun(kto: String) -> void:
	DirAccess.remove_absolute(plik(kto))


static func offhand(kto: String) -> Dictionary:
	var c := hc(kto)
	if c.get("nosh", false):
		return {"s": "off", "r": 0, "n": c.off[1][0], "l": 1, "a": {"dmg": 4}, "id": 0}
	return {"s": "off", "r": 0, "n": c.off[1][0], "l": 1, "b": 5, "blk": 55, "a": {}, "id": 0}


static func nowy(kto: String) -> Dictionary:
	var c := hc(kto)
	return {"v": 1, "cls": kto, "lvl": 1, "xp": 0, "pts": 0, "tp": 0, "st": {"str": 5, "vit": 5, "dex": 5, "spi": 5}, "sk": {"light": 1, "heavy": 1, "crit": 1, "dash": 1, "roar": 1, "block": 1}, "gold": 40, "pot": 3, "inv": [],
		"eq": {"axe": {"s": "axe", "r": 0, "n": c.start[0], "l": 1, "b": [c.start[1], c.start[2]], "a": {}, "id": 1}, "off": offhand(kto), "helm": null, "armor": {"s": "armor", "r": 0, "n": "Skórzany kaftan", "l": 1, "b": 6, "a": {}, "id": 2}, "boots": null, "amulet": null, "ring": null},
		"loc": null, "done": {}, "reach": {}, "odk": {}, "skt": 0, "best": 1, "kills": 0, "time": 0.0, "won": false, "won2": false, "id": 3}


static func need(l: int) -> int:
	return roundi(70 * pow(l, 1.55) + 30 * l)


static func stat(H: Dictionary, k: String) -> float:
	var s := 0.0
	for e: String in H.eq:
		if H.eq[e]:
			s += float(H.eq[e].a.get(k, 0))
	return s


static func ma(H: Dictionary, p: String) -> bool:
	for e: String in H.eq:
		if H.eq[e] and H.eq[e].get("p", "") == p:
			return true
	return false


static func licz(H: Dictionary) -> Dictionary:
	var c := hc(H.cls)
	var sr: float = H.st.str + stat(H, "str")
	var vit: float = H.st.vit + stat(H, "vit")
	var dex: float = H.st.dex + stat(H, "dex")
	var spi: float = H.st.spi + stat(H, "spi")
	var w: Array = H.eq.axe.b if H.eq.axe else [4, 6]
	var arm: float = vit + stat(H, "arm")
	for s in ["off", "helm", "armor", "boots"]:
		if H.eq[s]:
			arm += float(H.eq[s].get("b", 0))
	var blk: float = float(H.eq.off.get("blk", 0)) if H.eq.off else 0.0
	return {"str": sr, "vit": vit, "dex": dex, "spi": spi, "lo": float(w[0]), "hi": float(w[1]), "dm": (1 + sr * 0.03) * (1 + stat(H, "dmg") / 100.0), "hp": roundf((55 + vit * 7 + H.lvl * 11 + stat(H, "hp")) * c.hp),
		"crit": minf(75, 5 + c.crit + dex * 0.5 + stat(H, "crit")), "cdm": 1.75 + stat(H, "cdm") / 100.0, "arm": arm, "blk": roundf(blk * (1 + sr * 0.012) * (1 + (H.sk.block - 1) * 0.2)), "red": arm / (arm + 45 + H.lvl * 11), "aspd": 1 + minf(0.7, dex * 0.005 + stat(H, "spd") / 100.0),
		"mov": 5.6 * (1 + minf(0.45, stat(H, "mov") / 100.0)), "leech": stat(H, "leech") / 100.0, "reg": 0.4 + spi * 0.15 + stat(H, "reg"), "rage": 1 + spi * 0.03, "gold": 1 + stat(H, "gold") / 100.0}


static func bazy(kto: String, s: String) -> Array:
	if s == "axe":
		return hc(kto).weapons
	if s == "off":
		return hc(kto).off[1]
	return Dane.D.BASES[s]


static func nazwa_miejsca(kto: String, s: String) -> String:
	return hc(kto).off[0] if s == "off" else Dane.D.SLOTS[s]


static func zrob(H: Dictionary, l: int, rmin := 0, slot := "") -> Dictionary:
	var kto: String = H.cls
	var c := hc(kto)
	var nosh: bool = c.get("nosh", false)
	var los := randf()
	var q := 3 if los < 0.035 else (2 if los < 0.19 else (1 if los < 0.6 else 0))
	q = maxi(q, rmin)
	var lg = null
	if q == 3:
		var li := []
		for i in Dane.D.LEG.size():
			var x: Dictionary = Dane.D.LEG[i].duplicate()
			if i < c.leg.size():
				x.n = c.leg[i].n
				x.d = c.leg[i].d
			if slot == "" or x.s == slot:
				li.append(x)
		lg = li.pick_random()
		slot = lg.s
	if slot == "":
		slot = Dane.D.SLOTS.keys().pick_random()
	H.id += 1
	var it := {"id": H.id, "s": slot, "r": q, "l": l, "a": {}}
	var m := 1 + q * 0.12
	var pw := pow(1.17, l - 1)
	if slot == "axe":
		var b := randf_range(9.5, 12) * pw * m
		it.b = [roundi(b * 0.82), roundi(b * 1.25)]
	elif slot == "off" and not nosh:
		it.b = roundi(7 * (1 + l * 0.32) * m * randf_range(0.85, 1.15))
		it.blk = roundi(randf_range(52, 62) * pw * m)
	elif slot in ["helm", "armor", "boots"]:
		it.b = roundi({"helm": 5, "armor": 9, "boots": 4}[slot] * (1 + l * 0.32) * m * randf_range(0.85, 1.15))
	var ks: Array = Dane.D.AFF.keys()
	ks.shuffle()
	var ile: int = [0, randi_range(1, 2), randi_range(3, 4), 4][q]
	if q == 0 and (slot == "ring" or slot == "amulet"):
		ile = 1
	for k: String in ks.slice(0, ile):
		var z: Array = Dane.D.AFF[k][2]
		it.a[k] = maxi(1, roundi(randf_range(z[0], z[1]) * (1 + l * (0.03 if Dane.D.FIXED.has(k) else 0.22))))
	if slot == "off" and nosh:
		it.a.dmg = it.a.get("dmg", 0) + roundi((4 + l * 1.2) * m)
	var bz: Array = bazy(kto, slot)
	it.n = lg.n if lg else (bz.pick_random() + " " + Dane.D.SUF.pick_random() if q else bz.pick_random())
	if lg:
		it.p = lg.p
		it.d = lg.d
	return it


static func cena(i: Dictionary) -> int:
	return roundi((6 + i.l * 4) * [1, 2.2, 5, 14][int(i.r)])


static func rodzaj(kto: String, s: String) -> String: # jak wygląda przedmiot
	if s == "axe":
		return {"orc": "axe", "elf": "bow", "pal": "sword", "dem": "sword"}[kto]
	if s == "off":
		return {"orc": "axe", "elf": "quiver", "pal": "crest", "dem": "relic"}[kto]
	return s


static func odmiana(kto: String, it: Dictionary) -> int:
	if int(it.r) == 3 and it.has("p"):
		return {"axe": 4 if it.p == "burn" else 1, "off": 1 if kto == "orc" else 2, "helm": 2}.get(it.s, 0)
	var v := 0
	var l := 0
	var b := bazy(kto, it.s)
	for i in b.size():
		if String(it.n).begins_with(b[i]) and String(b[i]).length() > l:
			l = String(b[i]).length()
			v = i
	return v


static func klucz(kto: String, it: Dictionary) -> String:
	return "%s%d%d" % [rodzaj(kto, it.s), odmiana(kto, it), int(it.r)]


static func obraz(kto: String, it: Dictionary) -> Texture2D:
	var k := klucz(kto, it)
	if it.s == "axe" and rodzaj(kto, "axe") == "sword":
		k += kto
	return Dane.ik.get(k)


static func znak(it: Dictionary) -> float:
	if it.s == "axe":
		return (it.b[0] + it.b[1]) / 2.0
	return float(it.get("b", 0))


static func moc(it: Dictionary) -> int:
	var s := 0.0
	if it.s == "axe":
		s = znak(it) * 4
	else:
		s = float(it.get("b", 0)) * 2.2 + float(it.get("blk", 0)) * 0.5
	var w := {"str": 3, "vit": 3, "dex": 2.6, "spi": 2, "dmg": 2.2, "hp": 0.7, "crit": 4, "cdm": 0.9, "leech": 9, "arm": 1, "spd": 3, "mov": 2.4, "reg": 5, "gold": 0.4}
	for k: String in it.a:
		s += float(it.a[k]) * float(w[k])
	return roundi(s + (40 if it.has("p") else 0))


static func lepszy(H: Dictionary, it: Dictionary) -> bool:
	return not H.eq[it.s] or moc(it) > moc(H.eq[it.s])


# ---------- miejsca ----------
static func pieter(d: String) -> int:
	return Dane.D.DUN[d].fl.size()


static func pietro(H: Dictionary, loc: Dictionary) -> Dictionary: # motyw i siła piętra; lochy ciągną się bez końca
	var U: Dictionary = Dane.D.DUN
	var d: Dictionary = U[loc.d]
	var n: int = d.fl.size()
	var i := int(loc.f) - 1
	var k: Dictionary
	if i < n:
		k = d.fl[i]
	elif i % 5 == 4:
		k = d.fl[4]
	else:
		k = (U.pod.fl + U.loch.fl.slice(0, 4) + U.otch.fl.slice(0, 4))[(i - n) * 5 % 12]
	var b: float = k.m if i < n else d.fl[n - 1].m + (i - n + 1) * 1.2
	var m: float = maxf(b, H.lvl * 0.8) if H.done.get(loc.d) else b
	var lv := (m + 1.4) / 2.4
	var th: Dictionary = Dane.D.THEMES[int(k.t)].duplicate(true)
	if not k.has("lore") and int(k.t) < hc(H.cls).lore.size():
		th.lore = hc(H.cls).lore[int(k.t)]
	th.merge(k, true)
	return {"th": th, "lv": lv, "depth": maxi(1, roundi(lv)), "loc": loc}


static func ostatnie(l) -> bool:
	return l != null and l.d != "loch" and int(l.f) >= pieter(l.d)


static func miejsce(l) -> String:
	return "%s, piętro %d" % [Dane.D.DUN[l.d].n, int(l.f)] if l else "Martwy Las"


static func otwarte(H: Dictionary, id: String) -> bool:
	return id != "otch" or H.won or H.done.get("loch", false)
