class_name ParticulasImpacto
extends CPUParticles3D

const ESCENA_PART: PackedScene = preload("res://ParticulasImpacto.tscn")

static var _cache_mallas: Dictionary = {}
static var _activas: int = 0

@onready var luz: OmniLight3D = $LuzImpacto
var _contabilizada: bool = false

func _ready() -> void:
	emitting = false

func _exit_tree() -> void:
	if _contabilizada:
		_contabilizada = false
		_activas = maxi(0, _activas - 1)

func activar(pos: Vector3, dir_n: Vector3, col: Color = Color(0.15, 1.0, 0.3, 1.0), con_luz: bool = true) -> void:
	var ej := get_node_or_null("/root/EstadoJuego")
	var cal := int(ej.calidad_grafica) if ej else 1
	var max_act := 5 if cal == 0 else (9 if cal == 1 else 14)
	if _activas >= max_act:
		queue_free()
		return
	if not _contabilizada:
		_contabilizada = true
		_activas += 1
	var mult_amt := 0.45 if cal == 0 else (0.75 if cal == 1 else 1.0)
	amount = maxi(6, int(roundf(float(amount) * mult_amt)))
	global_position = pos
	direction = dir_n
	mesh = _obtener_malla_color(col)
	restart()
	emitting = true
	if luz:
		if con_luz and cal > 0:
			luz.visible = true
			luz.light_color = col
			var tw := create_tween()
			tw.tween_property(luz, "light_energy", 0.0, 0.24)
		else:
			luz.visible = false
			luz.light_energy = 0.0
	if is_inside_tree():
		var t := get_tree().create_timer(lifetime + 0.1)
		t.timeout.connect(queue_free)
	else:
		queue_free()

static func _obtener_malla_color(col: Color) -> BoxMesh:
	var clave := col.to_html(false)
	if _cache_mallas.has(clave):
		return _cache_mallas[clave] as BoxMesh
	var m := BoxMesh.new()
	m.size = Vector3(0.09, 0.09, 0.09)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = col
	m.material = mat
	_cache_mallas[clave] = m
	return m

static func estallar(origen: Node3D, col: Color, escala: float = 1.6) -> void:
	if not origen or not origen.is_inside_tree():
		return
	var p := ESCENA_PART.instantiate() as ParticulasImpacto
	var cont := origen.get_tree().current_scene if origen.get_tree().current_scene else origen.get_parent()
	if not cont:
		p.queue_free()
		return
	cont.add_child(p)
	p.scale = Vector3.ONE * escala
	p.amount = 28
	p.activar(origen.global_position + Vector3.UP * 0.85, Vector3.UP, col, true)
	if p.luz:
		p.luz.light_energy = 5.2

static func flash_malla(modelo: Node3D, col: Color = Color(1.0, 1.0, 1.0, 1.0), dur: float = 0.065) -> void:
	if not modelo or not is_instance_valid(modelo) or not modelo.is_inside_tree():
		return
	var tree := modelo.get_tree()
	if not tree:
		return
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = col
	var id := int(modelo.get_meta("_fid", 0)) + 1
	modelo.set_meta("_fid", id)
	var mallas := modelo.find_children("*", "MeshInstance3D", true, false)
	for m in mallas:
		var mi := m as MeshInstance3D
		if mi:
			if not mi.has_meta("_flash_mat_prev"):
				mi.set_meta("_flash_mat_prev", mi.material_override)
			mi.material_override = mat
	await tree.create_timer(dur).timeout
	if is_instance_valid(modelo) and int(modelo.get_meta("_fid", 0)) == id:
		for m in mallas:
			if is_instance_valid(m) and m is MeshInstance3D:
				var mi := m as MeshInstance3D
				var prev := mi.get_meta("_flash_mat_prev", null) as Material
				mi.material_override = prev
				if mi.has_meta("_flash_mat_prev"):
					mi.remove_meta("_flash_mat_prev")

static func morir_enemigo(enemigo: Node3D, col: Color, player: Node, audio: AudioStreamPlayer3D) -> void:
	estallar(enemigo, col, 1.6)
	var ej := enemigo.get_node_or_null("/root/EstadoJuego")
	if ej:
		ej.registrar_baja()
	if player and player.has_method("registrar_enemigo_muerto"):
		player.registrar_enemigo_muerto(1.0)
	if audio and enemigo.get_parent():
		enemigo.remove_child(audio)
		enemigo.get_parent().add_child(audio)
		audio.global_position = enemigo.global_position
		audio.finished.connect(audio.queue_free)
	enemigo.queue_free()

static func morir_jefe(jefe: Node3D, modelo: Node3D, luz_j: OmniLight3D, player: Node, audio_hit: AudioStreamPlayer3D, audio_disp: AudioStreamPlayer3D) -> void:
	if not jefe or not jefe.is_inside_tree():
		return
	if jefe is CollisionObject3D:
		(jefe as CollisionObject3D).collision_layer = 0
		(jefe as CollisionObject3D).collision_mask = 0
	var ej := jefe.get_node_or_null("/root/EstadoJuego")
	if ej:
		ej.registrar_baja()
		ej.aplicar_hitstop(0.22, 0.26)
	if player and player.has_method("registrar_enemigo_muerto"):
		player.registrar_enemigo_muerto(4.0)
	if player and player.has_method("agregar_trauma"):
		player.agregar_trauma(0.75)
	if modelo:
		flash_malla(modelo, Color(0.35, 0.95, 1.0, 1.0), 0.22)
	if luz_j:
		luz_j.light_color = Color(0.62, 0.31, 0.87)
		luz_j.light_energy = 10.0
	for i in range(4):
		jefe.get_tree().create_timer(float(i) * 0.42).timeout.connect(func():
			if not is_instance_valid(jefe) or not jefe.is_inside_tree():
				return
			estallar(jefe, Color(0.62, 0.31, 0.87, 1.0) if i % 2 == 0 else Color(1.0, 0.72, 0.02, 1.0), 2.1)
			if player and is_instance_valid(player) and player.has_method("agregar_trauma"):
				player.agregar_trauma(0.35)
			var snd := audio_disp if (i % 2 == 1 and audio_disp) else audio_hit
			if snd:
				snd.pitch_scale = 0.55 + float(i) * 0.08
				snd.play()
		)
	var tw := jefe.create_tween()
	if modelo:
		tw.set_parallel(true)
		tw.tween_property(modelo, "rotation_degrees:x", -14.0, 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(modelo, "rotation_degrees:z", 9.0, 0.35)
		tw.chain().set_parallel(true)
		tw.tween_property(modelo, "rotation_degrees:x", 78.0, 1.15).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
		tw.tween_property(modelo, "rotation_degrees:z", -11.0, 1.15)
		tw.tween_property(modelo, "position:y", -0.85, 1.15).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
		tw.chain().set_parallel(true)
		tw.tween_property(modelo, "scale", Vector3(0.04, 0.04, 0.04), 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		if luz_j:
			tw.tween_property(luz_j, "light_energy", 0.0, 0.45)
	else:
		tw.tween_interval(1.95)
	tw.chain().tween_callback(func():
		if not is_instance_valid(jefe) or not jefe.is_inside_tree():
			return
		estallar(jefe, Color(0.22, 0.95, 1.0, 1.0), 3.2)
		if player and is_instance_valid(player) and player.has_method("agregar_trauma"):
			player.agregar_trauma(0.65)
		if audio_hit and jefe.get_parent():
			jefe.remove_child(audio_hit)
			jefe.get_parent().add_child(audio_hit)
			audio_hit.global_position = jefe.global_position
			audio_hit.pitch_scale = 0.45
			audio_hit.play()
			audio_hit.finished.connect(audio_hit.queue_free)
		jefe.queue_free()
	)

static func iniciar_spawn(enemigo: Node3D, modelo: Node3D, col: Color, on_fin: Callable) -> void:
	if not modelo:
		on_fin.call()
		return
	modelo.scale = Vector3(0.05, 0.05, 0.05)
	var luz_s := OmniLight3D.new()
	luz_s.position = Vector3(0.0, 0.8, 0.0)
	luz_s.light_color = col
	luz_s.light_energy = 2.5
	luz_s.omni_range = 3.5
	enemigo.add_child(luz_s)
	var tw := enemigo.create_tween().set_parallel(true)
	tw.tween_property(modelo, "scale", Vector3.ONE, 1.0).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(luz_s, "light_energy", 0.0, 1.0)
	var cb := func():
		on_fin.call()
		if is_instance_valid(luz_s):
			luz_s.queue_free()
	tw.chain().tween_callback(cb)
