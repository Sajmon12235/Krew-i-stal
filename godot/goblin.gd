class_name Goblin
extends CharacterBody3D

var main: Node3D
var duzy := false
var martwy := false
var zycie := 42.0
var zycie_max := 42.0
var model: Node3D
var anim: AnimationPlayer
var stan := "idzie"
var t := 0.0
var zadal := false
var odn := 0.5
var pchniecie := Vector3.ZERO
var kat := 0.0
var bok := 1.0


func _ready() -> void:
	collision_layer = 2
	collision_mask = 3
	bok = 1.0 if randf() < 0.5 else -1.0
	var sk := 0.43 * (1.32 if duzy else randf_range(0.95, 1.08))
	if duzy:
		zycie = 105.0
	zycie_max = zycie
	var c := CollisionShape3D.new()
	var s := CapsuleShape3D.new()
	s.radius = 0.36
	s.height = 1.3
	c.shape = s
	c.position.y = 0.67
	add_child(c)
	model = load("res://modele/goblin.glb").instantiate()
	model.scale = Vector3.ONE * sk
	add_child(model)
	anim = model.find_child("AnimationPlayer", true, false)
	for n: String in ["Idle", "Run"]:
		anim.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	anim.play("Run")
	anim.seek(randf() * 0.5)


func oberwij(ile: float, kier: Vector3, odrzut: float, kryt: bool) -> void:
	zycie -= ile
	pchniecie = kier * odrzut * (0.6 if duzy else 1.0)
	main.rozprysk(global_position + Vector3(0, 0.9, 0), kier, 16, Color(0.30, 0.015, 0.01))
	main.liczba(global_position + Vector3(0, 1.7, 0), str(int(ile)) + ("!" if kryt else ""), Color(1, 0.8, 0.25) if kryt else Color(1, 1, 1), 84 if kryt else 60)
	if zycie <= 0:
		martwy = true
		collision_layer = 0
		collision_mask = 1
		main.zabici += 1
		anim.play("Death", 0.06, 1.15)
		main.graj("goblin_smierc", 0, -1.0, 0.8 if duzy else 1.0)
		main.graj("kill", 0, -8.0)
		var tw := create_tween()
		tw.tween_interval(3.2)
		tw.tween_property(model, "position:y", -0.8, 1.2)
		tw.tween_callback(_usun)
	elif not duzy or odrzut > 5.0:
		stan = "oberwal"
		t = 0.0
		anim.play("Hit", 0.05, 1.4)


func _usun() -> void:
	main.gobliny.erase(self)
	queue_free()


func _physics_process(dt: float) -> void:
	pchniecie = pchniecie.lerp(Vector3.ZERO, 1.0 - exp(-dt * 7.0))
	velocity = pchniecie
	velocity.y = -6.0
	if martwy:
		move_and_slide()
		return
	var g: Gracz = main.gracz
	var d := g.global_position - global_position
	d.y = 0
	var l := d.length()
	var kier := d / maxf(l, 0.001)
	odn -= dt
	t += dt
	var zas := 1.7 if duzy else 1.4
	if stan == "oberwal":
		if t > 0.42:
			stan = "idzie"
	elif stan == "atak":
		var czas := 1.35 if duzy else 0.95
		if not zadal and t >= czas * 0.47:
			zadal = true
			if l < zas + 0.45 and kier.dot(Vector3(sin(kat), 0, cos(kat))) > 0.3:
				g.oberwij(13.0 if duzy else 6.0, global_position)
		if t >= czas:
			stan = "idzie"
			odn = randf_range(0.5, 1.1)
	elif g.zycie <= 0:
		anim.play("Idle", 0.25)
	elif l > zas:
		# prosto do gracza, a przy ścianie lub tłoku obejście bokiem
		var k := kier
		for o: Goblin in main.gobliny:
			if o != self and not o.martwy:
				var s := global_position - o.global_position
				s.y = 0
				if s.length() < 1.15 and s.length() > 0.01:
					k += s.normalized() * (1.15 - s.length()) * 1.6
		if is_on_wall():
			k += Vector3(kier.z, 0, -kier.x) * bok * 1.5
		k = k.normalized()
		var v := 2.9 if duzy else 3.7
		velocity.x += k.x * v
		velocity.z += k.z * v
		kat = rotate_toward(kat, atan2(k.x, k.z), dt * 9.0)
		anim.play("Run", 0.15, v / 3.7)
	else:
		kat = rotate_toward(kat, atan2(kier.x, kier.z), dt * 9.0)
		if odn <= 0:
			stan = "atak"
			t = 0.0
			zadal = false
			var n := "Heavy_Attack" if duzy else "Light_Attack"
			anim.play(n, 0.08, anim.get_animation(n).length / (1.35 if duzy else 0.95))
			if randf() < 0.4:
				main.graj("goblin", 0, -8.0)
		else:
			anim.play("Idle", 0.2)
	move_and_slide()
	model.rotation.y = kat
