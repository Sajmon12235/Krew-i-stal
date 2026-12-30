class_name Gracz
extends CharacterBody3D

const CIOSY := {
	"lekki": {"klip": "Light_Attack", "traf": 0.25, "czas": 0.60, "wolny": 0.40, "obr": 14.0, "zas": 2.7, "luk": 0.1, "odrzut": 3.0, "odn": 0.0},
	"ciezki": {"klip": "Heavy_Attack", "traf": 0.52, "czas": 1.08, "wolny": 0.76, "obr": 34.0, "zas": 3.2, "luk": -0.1, "odrzut": 7.0, "odn": 1.4},
	"miazdz": {"klip": "Critical_Attack", "traf": 0.62, "czas": 1.30, "wolny": 0.94, "obr": 62.0, "zas": 4.4, "luk": -1.1, "odrzut": 10.0, "odn": 6.0},
}
const SKALA := 0.62

var main: Node3D
var zycie := 200.0
var zycie_max := 200.0
var model: Node3D
var anim: AnimationPlayer
var peleryna: ShaderMaterial
var cios := ""
var cios_t := 0.0
var trafil := false
var zryw_t := 0.0
var zryw_kier := Vector3.ZERO
var odn := {"lekki": 0.0, "ciezki": 0.0, "miazdz": 0.0, "zryw": 0.0}
var ped := 0.0
var krok_t := 0.0
var kat := PI
var hit_t := 0.0
var ster := Vector2.ZERO # test może sterować tędy


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	var c := CollisionShape3D.new()
	var s := CapsuleShape3D.new()
	s.radius = 0.42
	s.height = 1.8
	c.shape = s
	c.position.y = 0.92
	add_child(c)
	model = load("res://modele/ork.glb").instantiate()
	model.scale = Vector3.ONE * SKALA
	add_child(model)
	anim = model.find_child("AnimationPlayer", true, false)
	for n: String in ["Idle", "Walk", "Run"]:
		anim.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	anim.play("Idle")
	for m: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		m.extra_cull_margin = 1.0
		for i in m.mesh.get_surface_count():
			var mt := m.mesh.surface_get_material(i) as StandardMaterial3D
			if mt == null:
				continue
			mt.vertex_color_use_as_albedo = false
			if mt.albedo_texture == null: # gładkie części topora: twardsza stal
				mt.metallic = minf(mt.metallic, 0.6)
				mt.roughness = maxf(mt.roughness, 0.35)
			if m.name.to_lower().begins_with("cape"):
				peleryna = ShaderMaterial.new()
				peleryna.shader = load("res://shader_peleryna.gdshader")
				peleryna.set_shader_parameter("tex", mt.albedo_texture)
				peleryna.set_shader_parameter("nrm", mt.normal_texture)
				m.set_surface_override_material(i, peleryna)


func przod() -> Vector3:
	return Vector3(sin(kat), 0, cos(kat))


func atak(k: String) -> bool:
	if zycie <= 0 or odn[k] > 0 or zryw_t > 0:
		return false
	if cios != "" and cios_t < CIOSY[cios].wolny:
		return false
	var a: Dictionary = CIOSY[k]
	cios = k
	cios_t = 0.0
	trafil = false
	odn[k] = a.odn
	var g: Node3D = main.najblizszy(5.0)
	if g:
		var d := g.global_position - global_position
		kat = atan2(d.x, d.z)
	anim.play(a.klip, 0.07, anim.get_animation(a.klip).length / a.czas)
	anim.seek(0.0)
	main.graj("zamach_topor", 0, -3.0 if k == "lekki" else 0.0, 1.1 if k == "lekki" else 0.85)
	return true


func zryw() -> void:
	if zycie <= 0 or odn.zryw > 0:
		return
	var w := _wejscie()
	zryw_kier = Vector3(w.x, 0, w.y).normalized() if w.length() > 0.2 else przod()
	kat = atan2(zryw_kier.x, zryw_kier.z)
	zryw_t = 0.24
	odn.zryw = 1.1
	cios = ""
	anim.play("Run", 0.05, 1.7)
	main.graj("dash", 0, -4.0)
	main.pyl(global_position + Vector3(0, 0.2, 0), 8)


func _wejscie() -> Vector2:
	var v: Vector2 = main.hud.galka + ster
	if Input.is_physical_key_pressed(KEY_A): v.x -= 1
	if Input.is_physical_key_pressed(KEY_D): v.x += 1
	if Input.is_physical_key_pressed(KEY_W): v.y -= 1
	if Input.is_physical_key_pressed(KEY_S): v.y += 1
	return v.limit_length(1.0)


func oberwij(ile: float, od: Vector3) -> void:
	if zycie <= 0 or zryw_t > 0:
		return
	zycie -= ile
	hit_t = 0.25
	main.wstrzas = maxf(main.wstrzas, 0.45)
	main.graj("hurt", 0, -4.0)
	main.rozprysk(global_position + Vector3(0, 1.3, 0), (global_position - od).normalized(), 10, Color(0.16, 0.24, 0.05))
	main.liczba(global_position + Vector3(0, 2.3, 0), str(int(ile)), Color(1, 0.35, 0.25))
	if zycie <= 0:
		zycie = 0
		cios = ""
		anim.play("Death", 0.1)
		main.hud.napis("Poległeś. Dotknij, aby zacząć od nowa", true)


func _physics_process(dt: float) -> void:
	for k: String in odn:
		odn[k] = maxf(0.0, odn[k] - dt)
	hit_t = maxf(0.0, hit_t - dt)
	velocity.y = -6.0
	velocity.x = 0
	velocity.z = 0
	if zycie <= 0:
		move_and_slide()
		return
	var w := _wejscie()
	var ile := w.length()
	if Input.is_physical_key_pressed(KEY_J): atak("lekki")
	if Input.is_physical_key_pressed(KEY_K): atak("ciezki")
	if Input.is_physical_key_pressed(KEY_L): atak("miazdz")
	if Input.is_physical_key_pressed(KEY_SPACE): zryw()
	if zryw_t > 0:
		zryw_t -= dt
		velocity.x = zryw_kier.x * 17.0
		velocity.z = zryw_kier.z * 17.0
	elif cios != "":
		var a: Dictionary = CIOSY[cios]
		cios_t += dt
		var krok := 2.6 if cios_t < a.traf and main.najblizszy(1.3) == null else 0.0
		velocity.x = przod().x * krok
		velocity.z = przod().z * krok
		if not trafil and cios_t >= a.traf:
			trafil = true
			var n: int = main.uderz(a.zas, a.luk, a.obr, a.odrzut)
			if n > 0:
				main.graj("topor", 0, -2.0)
				main.zatrzymaj(0.045 if cios == "lekki" else 0.09)
			if cios != "lekki":
				main.wstrzas = 0.9 if cios == "miazdz" else 0.6
				main.graj("boom", 0, -4.0)
				main.pyl(global_position + przod() * 1.6 + Vector3(0, 0.15, 0), 18)
		if cios_t >= a.czas or (cios_t >= a.wolny and ile > 0.3):
			cios = ""
	if cios == "" and zryw_t <= 0:
		if ile > 0.12:
			kat = rotate_toward(kat, atan2(w.x, w.y), dt * 13.0)
			ped = move_toward(ped, 1.0, dt * 7.0)
			var bieg := ile > 0.6
			var v := (5.6 if bieg else 2.8) * lerpf(0.45, 1.0, ped)
			velocity.x = w.normalized().x * v
			velocity.z = w.normalized().y * v
			anim.play("Run" if bieg else "Walk", 0.14, v / (5.6 if bieg else 2.8))
			krok_t -= dt * v / 5.6
			if krok_t <= 0:
				krok_t = 0.307
				main.graj("stopa_orc", 0, -14.0)
				main.graj("grunt_kamien", 0, -15.0)
		else:
			ped = 0.0
			krok_t = 0.1
			anim.play("Idle", 0.2)
	move_and_slide()
	model.rotation.y = lerp_angle(model.rotation.y, kat, 1.0 - exp(-dt * 22.0))
	if peleryna:
		var cel := clampf(Vector2(velocity.x, velocity.z).length() / 5.6, 0.0, 1.3)
		var b: float = peleryna.get_shader_parameter("bieg") if peleryna.get_shader_parameter("bieg") != null else 0.0
		peleryna.set_shader_parameter("bieg", lerpf(b, cel, 1.0 - exp(-dt * 5.0)))
