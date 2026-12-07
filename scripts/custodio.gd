class_name Custodio
extends CharacterBody3D

signal cambio_vida_boss(actual: float, maxima: float, fase: int, escudo: bool)
signal escudo_activado(num_reactor: int)
signal mortero_activo(en_alerta: bool)
signal ataque_anunciado(etiqueta: String)
signal boss_derrotado()

enum Estado {
	PERSEGUIR,
	GATLING,
	GOLPE_SISMICO,
	EMBESTIDA_AVISO,
	EMBESTIDA_CARGA,
	MORTERO_LANZAR,
	HAZ_CARGA,
	HAZ_BARRIDO,
	ATURDIDO,
}

@export var hp_max: float = 4500.0
@export var bala_scene: PackedScene = preload("res://Proyectil.tscn")
@export var mortero_scene: PackedScene = preload("res://MorteroFision.tscn")

@onready var modelo: Node3D = $Modelo
@onready var escudo_mesh: MeshInstance3D = get_node_or_null("Escudo") as MeshInstance3D
@onready var luz_est: OmniLight3D = $LuzEstado
@onready var audio_hit: AudioStreamPlayer3D = $AudioHit
@onready var audio_disp: AudioStreamPlayer3D = $AudioDisparo

var hp: float = 4500.0
var fase: int = 1
var activo: bool = false
var muerto: bool = false
var escudo_activo: bool = false
var _escudos_usados: int = 0
var p: CharacterBody3D = null
var grav: float = 16.0

var _mat_p2: StandardMaterial3D
var _mat_p3: StandardMaterial3D
var _pierna_i: Node3D = null
var _pierna_d: Node3D = null
var _brazos: Node3D = null
var _hombreras: Node3D = null
var _brazos_pos_base: Vector3 = Vector3.ZERO
var _hombreras_pos_base: Vector3 = Vector3.ZERO
var _modelo_pos_base: Vector3 = Vector3.ZERO

const ALTURA_PLATAFORMA_SUP := 2.6
const TIEMPO_ACOSO_ARRIBA := 4.0

var estado: int = Estado.PERSEGUIR
var _ultimo_ataque: int = -1
var t_estado: float = 0.0
var t_decision: float = 2.0
var t_mortero_pasivo: float = 4.2
var t_paso: float = 0.0
var _paso_signo_ant: float = 1.0

var _t_jugador_arriba: float = 0.0
var _en_modo_arriba: bool = false
var _salva_mortero_id: int = 0
var _lado_rodeo: float = 1.0
var _t_rodeo: float = 0.0
var _t_atasco: float = 0.0
var _pos_atasco_xz: Vector2 = Vector2.ZERO

var _tiros_rest: int = 0
var _tiros_total: int = 6
var _t_tiro: float = 0.0
var _lado_canon: int = -1
var _recoil_brazos: float = 0.0
var _elev_hombreras: float = 0.0
var _aviso_parry_emitido: bool = false

var _dir_embestida: Vector3 = Vector3.FORWARD
var _embestida_impacto: bool = false

var _haz_nodo: Node3D = null
var _haz_mesh: MeshInstance3D = null
var _haz_mat: StandardMaterial3D = null
var _haz_angulo_ini: float = 0.0
var _haz_angulo_fin: float = 0.0
var _haz_dir_barrido: float = 1.0
var _haz_cd_tick: float = 0.0

func _ready() -> void:
	collision_layer = 16
	collision_mask = 1 | 8
	hp = hp_max
	p = get_tree().get_first_node_in_group("jugador") as CharacterBody3D

	_mat_p2 = StandardMaterial3D.new()
	_mat_p2.albedo_color = Color(0.68, 0.34, 0.92)
	_mat_p2.emission_enabled = true
	_mat_p2.emission = Color(0.68, 0.34, 0.92)
	_mat_p2.emission_energy_multiplier = 3.4

	_mat_p3 = StandardMaterial3D.new()
	_mat_p3.albedo_color = Color(1.0, 0.32, 0.18)
	_mat_p3.emission_enabled = true
	_mat_p3.emission = Color(1.0, 0.32, 0.18)
	_mat_p3.emission_energy_multiplier = 4.5

	if modelo:
		_modelo_pos_base = modelo.position
		_pierna_i = modelo.find_child("Pierna_Izq", true, false) as Node3D
		_pierna_d = modelo.find_child("Pierna_Der", true, false) as Node3D
		_brazos = modelo.find_child("Brazos_Gatling", true, false) as Node3D
		_hombreras = modelo.find_child("Hombreras_Morteros", true, false) as Node3D
		if _brazos:
			_brazos_pos_base = _brazos.position
		if _hombreras:
			_hombreras_pos_base = _hombreras.position
	_crear_haz_visual()

func _crear_haz_visual() -> void:
	_haz_nodo = Node3D.new()
	_haz_nodo.position = Vector3(0.0, 1.32, 0.0)
	_haz_nodo.visible = false
	add_child(_haz_nodo)

	_haz_mat = StandardMaterial3D.new()
	_haz_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_haz_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_haz_mat.albedo_color = Color(1.0, 0.38, 0.18, 0.88)

	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.24
	cyl.bottom_radius = 0.24
	cyl.height = 1.0
	cyl.radial_segments = 14
	cyl.material = _haz_mat

	_haz_mesh = MeshInstance3D.new()
	_haz_mesh.mesh = cyl
	_haz_mesh.rotation_degrees.x = 90.0
	_haz_mesh.position = Vector3(0.0, 0.0, -0.5)
	_haz_nodo.add_child(_haz_mesh)

func despertar() -> void:
	if activo or muerto:
		return
	t_decision = 1.6
	cambio_vida_boss.emit(hp, hp_max, fase, escudo_activo)
	ParticulasImpacto.iniciar_spawn(self, modelo, Color(1.0, 0.72, 0.02, 1.0), func():
		activo = true
		add_to_group("enemigos")
	)

func desactivar_escudo() -> void:
	escudo_activo = false
	fase = _escudos_usados + 1
	t_decision = 1.1
	t_mortero_pasivo = 2.6
	_ocultar_haz()
	if escudo_mesh:
		escudo_mesh.visible = false
	var mat_fase := _mat_p3 if fase >= 3 else (_mat_p2 if fase == 2 else null)
	if mat_fase and modelo:
		for n_name in ["Nucleo_Emisivo", "Visor_Emisivo"]:
			var mesh := modelo.find_child(n_name, true, false) as MeshInstance3D
			if mesh and mesh.mesh and mesh.mesh.get_surface_count() > 0:
				mesh.set_surface_override_material(0, mat_fase)
	ParticulasImpacto.estallar(self, Color(0.18, 0.92, 1.0, 1.0), 2.4)
	cambio_vida_boss.emit(hp, hp_max, fase, false)
	ataque_anunciado.emit("")

func _physics_process(delta: float) -> void:
	if muerto:
		return
	if not is_on_floor():
		velocity.y -= grav * delta
	if not activo:
		move_and_slide()
		return
	if not p or not is_instance_valid(p):
		p = get_tree().get_first_node_in_group("jugador") as CharacterBody3D
		return

	if escudo_mesh and escudo_activo:
		escudo_mesh.rotate_y(delta * 1.6)

	if p.global_position.y >= ALTURA_PLATAFORMA_SUP:
		_t_jugador_arriba += delta
	else:
		_t_jugador_arriba = 0.0
	var acoso_arriba := _t_jugador_arriba >= TIEMPO_ACOSO_ARRIBA
	if acoso_arriba and not _en_modo_arriba:
		_en_modo_arriba = true
		if estado == Estado.PERSEGUIR:
			t_decision = minf(t_decision, 0.25)
	elif not acoso_arriba:
		_en_modo_arriba = false

	var dist := global_position.distance_to(p.global_position)
	var vec_xz := Vector3(p.global_position.x - global_position.x, 0.0, p.global_position.z - global_position.z)
	var dir_xz := vec_xz.normalized() if vec_xz.length_squared() > 0.001 else -global_transform.basis.z

	match estado:
		Estado.PERSEGUIR:
			_estado_perseguir(delta, dist, dir_xz)
		Estado.GATLING:
			_estado_gatling(delta, dir_xz)
		Estado.GOLPE_SISMICO:
			_estado_golpe_sismico(delta, dist, dir_xz)
		Estado.EMBESTIDA_AVISO:
			_estado_embestida_aviso(delta, dir_xz)
		Estado.EMBESTIDA_CARGA:
			_estado_embestida_carga(delta, dist)
		Estado.MORTERO_LANZAR:
			_estado_mortero(delta)
		Estado.HAZ_CARGA:
			_estado_haz_carga(delta)
		Estado.HAZ_BARRIDO:
			_estado_haz_barrido(delta)
		Estado.ATURDIDO:
			_estado_aturdido(delta)

	if not acoso_arriba and fase >= 2 and estado in [Estado.PERSEGUIR, Estado.GATLING]:
		t_mortero_pasivo -= delta
		if t_mortero_pasivo <= 0.0:
			_lanzar_salva_morteros(3 if fase == 2 else 4)
			t_mortero_pasivo = 6.2 if escudo_activo else (5.4 if fase == 2 else 4.4)

	_animar_chasis(delta)
	move_and_slide()

func _mirar_hacia(objetivo_xz: Vector3, delta: float, vel_giro: float = 8.0) -> void:
	var v := Vector3(objetivo_xz.x - global_position.x, 0.0, objetivo_xz.z - global_position.z)
	if v.length_squared() < 0.04:
		return
	var ang_obj := atan2(-v.x, -v.z)
	rotation.y = lerp_angle(rotation.y, ang_obj, minf(1.0, delta * vel_giro))

func _estado_perseguir(delta: float, dist: float, dir_xz: Vector3) -> void:
	_mirar_hacia(p.global_position, delta, 6.5)
	if _en_modo_arriba:
		velocity.x = move_toward(velocity.x, 0.0, delta * 14.0)
		velocity.z = move_toward(velocity.z, 0.0, delta * 14.0)
		if luz_est:
			luz_est.light_energy = move_toward(luz_est.light_energy, 0.0, delta * 14.0)
		t_decision -= delta
		if t_decision <= 0.0:
			_iniciar_mortero_dedicado()
		return

	var spd := 2.15 if fase == 1 else (2.75 if fase == 2 else 3.35)
	if escudo_activo:
		spd *= 0.75
	var dist_xz := Vector2(p.global_position.x - global_position.x, p.global_position.z - global_position.z).length()
	var linea_bloqueada := _hay_obstaculo_en_dir(dir_xz, minf(dist_xz, 4.5))
	if dist > 4.2 or linea_bloqueada:
		var dir_mov := _calcular_dir_persecucion(dir_xz, delta)
		velocity.x = lerpf(velocity.x, dir_mov.x * spd, minf(1.0, delta * 7.5))
		velocity.z = lerpf(velocity.z, dir_mov.z * spd, minf(1.0, delta * 7.5))
	else:
		_t_atasco = 0.0
		_t_rodeo = 0.0
		velocity.x = move_toward(velocity.x, 0.0, delta * 14.0)
		velocity.z = move_toward(velocity.z, 0.0, delta * 14.0)

	if luz_est:
		luz_est.light_energy = move_toward(luz_est.light_energy, 0.0, delta * 14.0)

	t_decision -= delta
	if dist < 4.5 and not linea_bloqueada and not escudo_activo and t_decision <= 0.6:
		_iniciar_golpe_sismico()
		return
	if t_decision <= 0.0:
		_elegir_siguiente_ataque(dist)

func _hay_obstaculo_en_dir(dir_norm: Vector3, largo: float) -> bool:
	if largo <= 0.1 or not is_inside_tree():
		return false
	var espacio := get_world_3d().direct_space_state
	var base := Vector3(global_position.x, global_position.y + 0.75, global_position.z)
	var lat := Vector3(-dir_norm.z, 0.0, dir_norm.x)
	for off: float in [0.0, -1.15, 1.15]:
		var orig := base + lat * off
		var q := PhysicsRayQueryParameters3D.create(orig, orig + dir_norm * largo, 1)
		q.collide_with_areas = false
		q.collide_with_bodies = true
		if espacio.intersect_ray(q):
			return true
	return false

func _distancia_libre_en_dir(dir_norm: Vector3, max_largo: float) -> float:
	if not is_inside_tree():
		return max_largo
	var espacio := get_world_3d().direct_space_state
	var base := Vector3(global_position.x, global_position.y + 0.75, global_position.z)
	var lat := Vector3(-dir_norm.z, 0.0, dir_norm.x)
	var min_d := max_largo
	for off: float in [0.0, -1.1, 1.1]:
		var orig := base + lat * off
		var q := PhysicsRayQueryParameters3D.create(orig, orig + dir_norm * max_largo, 1)
		q.collide_with_areas = false
		q.collide_with_bodies = true
		var hit := espacio.intersect_ray(q)
		if hit:
			min_d = minf(min_d, orig.distance_to(hit.position))
	return min_d

func _elegir_lado_libre(dir_objetivo: Vector3) -> float:
	var d_izq := _distancia_libre_en_dir(dir_objetivo.rotated(Vector3.UP, deg_to_rad(60.0)), 6.0)
	var d_der := _distancia_libre_en_dir(dir_objetivo.rotated(Vector3.UP, deg_to_rad(-60.0)), 6.0)
	if absf(d_izq - d_der) > 0.35:
		return 1.0 if d_izq > d_der else -1.0
	return _lado_rodeo

func _calcular_dir_persecucion(dir_objetivo: Vector3, delta: float) -> Vector3:
	var pos_xz := Vector2(global_position.x, global_position.z)
	if _pos_atasco_xz == Vector2.ZERO:
		_pos_atasco_xz = pos_xz
	_t_atasco += delta
	if _t_atasco >= 0.32:
		var avance := pos_xz.distance_to(_pos_atasco_xz)
		_pos_atasco_xz = pos_xz
		_t_atasco = 0.0
		if avance < 0.22:
			if _t_rodeo > 0.35:
				_lado_rodeo = -_lado_rodeo
			else:
				_lado_rodeo = _elegir_lado_libre(dir_objetivo)
			_t_rodeo = 1.25

	if is_on_wall() and _t_rodeo <= 0.15:
		_lado_rodeo = _elegir_lado_libre(dir_objetivo)
		_t_rodeo = 1.0

	if _t_rodeo > 0.0:
		_t_rodeo = maxf(0.0, _t_rodeo - delta)
		if _t_rodeo < 0.7 and not _hay_obstaculo_en_dir(dir_objetivo, 3.0):
			_t_rodeo = 0.0
			return dir_objetivo
	elif not _hay_obstaculo_en_dir(dir_objetivo, 3.1):
		return dir_objetivo
	else:
		_lado_rodeo = _elegir_lado_libre(dir_objetivo)
		_t_rodeo = 0.95

	var mejor_dir := dir_objetivo.rotated(Vector3.UP, deg_to_rad(75.0 * _lado_rodeo))
	var mejor_dist := -1.0
	for ang_deg: float in [42.0, 68.0, 95.0, 125.0]:
		var cand := dir_objetivo.rotated(Vector3.UP, deg_to_rad(ang_deg * _lado_rodeo)).normalized()
		var libre := _distancia_libre_en_dir(cand, 5.5)
		if libre >= 3.0:
			return cand
		if libre > mejor_dist:
			mejor_dist = libre
			mejor_dir = cand
	for ang_deg: float in [55.0, 90.0, 130.0]:
		var cand := dir_objetivo.rotated(Vector3.UP, deg_to_rad(-ang_deg * _lado_rodeo)).normalized()
		var libre := _distancia_libre_en_dir(cand, 5.5)
		if libre > mejor_dist:
			mejor_dist = libre
			mejor_dir = cand
	return mejor_dir

func _elegir_siguiente_ataque(dist: float) -> void:
	if _en_modo_arriba:
		_iniciar_mortero_dedicado()
		return
	if escudo_activo:
		if fase >= 2 and randf() < 0.45:
			_iniciar_mortero_dedicado()
		else:
			_iniciar_gatling()
		return

	var candidatos: Array[int] = []
	if dist < 6.0:
		candidatos.append(Estado.GOLPE_SISMICO)
	if dist >= 6.5:
		candidatos.append(Estado.EMBESTIDA_AVISO)
	candidatos.append(Estado.GATLING)
	if fase >= 2:
		candidatos.append(Estado.MORTERO_LANZAR)
	if fase >= 3 and dist >= 4.5:
		candidatos.append(Estado.HAZ_CARGA)
		candidatos.append(Estado.HAZ_CARGA)

	var filtrados: Array[int] = []
	for c in candidatos:
		if c != _ultimo_ataque:
			filtrados.append(c)
	var elegido := filtrados[randi() % filtrados.size()] if not filtrados.is_empty() else Estado.GATLING
	_ultimo_ataque = elegido

	match elegido:
		Estado.GOLPE_SISMICO:
			_iniciar_golpe_sismico()
		Estado.EMBESTIDA_AVISO:
			_iniciar_embestida()
		Estado.MORTERO_LANZAR:
			_iniciar_mortero_dedicado()
		Estado.HAZ_CARGA:
			_iniciar_haz_barrido()
		_:
			_iniciar_gatling()

func _iniciar_gatling() -> void:
	estado = Estado.GATLING
	_tiros_total = 6 if fase == 1 else (9 if fase == 2 else 12)
	if escudo_activo:
		_tiros_total = 5
	_tiros_rest = _tiros_total
	_t_tiro = 0.38
	ataque_anunciado.emit("RAFAGA GATLING")

func _estado_gatling(delta: float, _dir_xz: Vector3) -> void:
	velocity.x = move_toward(velocity.x, 0.0, delta * 14.0)
	velocity.z = move_toward(velocity.z, 0.0, delta * 14.0)
	_mirar_hacia(p.global_position, delta, 5.5)
	_t_tiro -= delta
	if luz_est and _tiros_rest > 0:
		luz_est.light_color = Color(1.0, 0.72, 0.02)
		luz_est.light_energy = 5.0
	if _t_tiro <= 0.0:
		_disparar_gatling()
		_tiros_rest -= 1
		if _tiros_rest <= 0:
			_volver_a_perseguir(1.65 if fase == 1 else (1.35 if fase == 2 else 1.1))
		else:
			_t_tiro = 0.13 if fase == 1 else (0.105 if fase == 2 else 0.085)

func _disparar_gatling() -> void:
	if not bala_scene or not p:
		return
	_lado_canon = -_lado_canon
	_recoil_brazos = 0.24
	var origen := global_transform * Vector3(1.55 * float(_lado_canon), 2.25, -1.9)
	var dir_base := (p.global_position + Vector3.UP * 1.05 - origen).normalized()
	var spread := deg_to_rad(1.6)
	var abanico := 0.0
	if fase >= 2:
		var progreso := float(_tiros_total - _tiros_rest) / maxf(1.0, float(_tiros_total - 1))
		abanico = deg_to_rad(lerpf(-9.0, 9.0, progreso) * (1.0 if _lado_canon > 0 else -0.4))
	if luz_est:
		luz_est.light_color = Color(1.0, 0.72, 0.02)
		luz_est.light_energy = 6.5
	if audio_disp:
		audio_disp.pitch_scale = 0.85 + randf_range(-0.08, 0.08)
		audio_disp.play()

	var b := bala_scene.instantiate() as Proyectil
	b.configurar_perforante(false)
	get_parent().add_child(b)
	b.global_position = origen
	b.origen_disparo = origen
	b.dir = dir_base.rotated(Vector3.UP, abanico + randf_range(-spread, spread)).rotated(global_transform.basis.x, randf_range(-spread * 0.4, spread * 0.4)).normalized()
	b.vel = 27.0 if fase == 1 else (30.5 if fase == 2 else 34.0)
	b.dmg = 12.0

func _iniciar_golpe_sismico() -> void:
	estado = Estado.GOLPE_SISMICO
	t_estado = 0.68
	_aviso_parry_emitido = false
	velocity.x = 0.0
	velocity.z = 0.0
	if audio_disp:
		audio_disp.pitch_scale = 0.52
		audio_disp.play()
	ataque_anunciado.emit("ONDA SISMICA: SALTA O PARREA [F]")

func _estado_golpe_sismico(delta: float, dist: float, dir_xz: Vector3) -> void:
	velocity.x = move_toward(velocity.x, 0.0, delta * 18.0)
	velocity.z = move_toward(velocity.z, 0.0, delta * 18.0)
	if t_estado > 0.28:
		_mirar_hacia(p.global_position, delta, 7.0)
	if luz_est:
		luz_est.light_color = Color(1.0, 0.82, 0.14)
		luz_est.light_energy = 6.5 if t_estado <= 0.38 else 3.2
	if t_estado <= 0.38 and not _aviso_parry_emitido:
		_aviso_parry_emitido = true
		if modelo:
			ParticulasImpacto.flash_malla(modelo, Color(1.0, 0.86, 0.18), 0.12)
	t_estado -= delta
	if t_estado <= 0.0:
		if audio_hit:
			audio_hit.pitch_scale = 0.45
			audio_hit.play()
		if p and p.has_method("agregar_trauma"):
			p.agregar_trauma(0.55 if dist < 12.0 else 0.25)
		var golpe_directo := false
		if dist <= 4.3 and p.has_method("recibir_dano"):
			golpe_directo = true
			p.recibir_dano(22.0, global_position)
			p.velocity += dir_xz * 9.5 + Vector3.UP * 3.8
		var onda := OndaSismica.new()
		onda.velocidad = 10.8 if fase == 1 else (12.4 if fase == 2 else 14.0)
		onda.dmg = 20.0 if fase < 3 else 24.0
		onda.color_onda = Color(1.0, 0.62, 0.12, 0.92) if fase == 1 else (Color(0.72, 0.36, 0.95, 0.92) if fase == 2 else Color(1.0, 0.28, 0.18, 0.94))
		if golpe_directo:
			onda.marcar_jugador_golpeado()
		get_parent().add_child(onda)
		onda.global_position = Vector3(global_position.x, global_position.y + 0.06, global_position.z)
		ParticulasImpacto.estallar(self, Color(1.0, 0.65, 0.12), 1.9)
		_volver_a_perseguir(1.65 if fase < 3 else 1.25)

func _iniciar_embestida() -> void:
	estado = Estado.EMBESTIDA_AVISO
	t_estado = 0.66
	_aviso_parry_emitido = false
	_embestida_impacto = false
	velocity.x = 0.0
	velocity.z = 0.0
	if audio_disp:
		audio_disp.pitch_scale = 0.62
		audio_disp.play()
	ataque_anunciado.emit("EMBESTIDA BLINDADA: ESQUIVA O PARREA [F]")

func _estado_embestida_aviso(delta: float, dir_xz: Vector3) -> void:
	velocity.x = move_toward(velocity.x, 0.0, delta * 18.0)
	velocity.z = move_toward(velocity.z, 0.0, delta * 18.0)
	if t_estado > 0.22:
		_mirar_hacia(p.global_position, delta, 10.0)
		_dir_embestida = dir_xz
	if luz_est:
		luz_est.light_color = Color(1.0, 0.34, 0.18)
		luz_est.light_energy = 7.0
	if t_estado <= 0.32 and not _aviso_parry_emitido:
		_aviso_parry_emitido = true
		if modelo:
			ParticulasImpacto.flash_malla(modelo, Color(1.0, 0.45, 0.18), 0.12)
	t_estado -= delta
	if t_estado <= 0.0:
		estado = Estado.EMBESTIDA_CARGA
		t_estado = 0.78
		if audio_hit:
			audio_hit.pitch_scale = 0.58
			audio_hit.play()

func _estado_embestida_carga(delta: float, dist: float) -> void:
	var vel_carga := 16.5 if fase == 1 else (19.0 if fase == 2 else 21.5)
	velocity.x = _dir_embestida.x * vel_carga
	velocity.z = _dir_embestida.z * vel_carga
	if luz_est:
		luz_est.light_color = Color(1.0, 0.34, 0.18)
		luz_est.light_energy = 6.5

	if not _embestida_impacto and dist <= 2.75 and absf(p.global_position.y - global_position.y) <= 2.4:
		_embestida_impacto = true
		if p.has_method("recibir_dano"):
			p.recibir_dano(26.0, global_position)
		p.velocity += _dir_embestida * 11.5 + Vector3.UP * 4.2
		_volver_a_perseguir(1.45)
		return

	t_estado -= delta
	if is_on_wall() and t_estado < 0.65:
		ParticulasImpacto.estallar(self, Color(1.0, 0.72, 0.14), 1.8)
		if p and p.has_method("agregar_trauma"):
			p.agregar_trauma(0.35)
		velocity.x = 0.0
		velocity.z = 0.0
		_volver_a_perseguir(1.35)
		return

	if t_estado <= 0.0:
		velocity.x *= 0.25
		velocity.z *= 0.25
		_volver_a_perseguir(1.45 if fase < 3 else 1.15)

func _iniciar_mortero_dedicado() -> void:
	estado = Estado.MORTERO_LANZAR
	t_estado = 0.55
	_elev_hombreras = 0.32
	velocity.x = 0.0
	velocity.z = 0.0
	ataque_anunciado.emit("MORTEROS EN PLATAFORMA SUPERIOR" if _en_modo_arriba else "SALVA DE MORTEROS DE FISION")

func _estado_mortero(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, delta * 14.0)
	velocity.z = move_toward(velocity.z, 0.0, delta * 14.0)
	_mirar_hacia(p.global_position, delta, 5.0)
	if luz_est:
		luz_est.light_color = Color(0.68, 0.34, 0.92)
		luz_est.light_energy = 5.5
	t_estado -= delta
	if t_estado <= 0.0:
		var cant := 3 if fase < 3 else 4
		if _en_modo_arriba:
			cant = 3 if fase == 1 else 4
		_lanzar_salva_morteros(cant)
		_volver_a_perseguir(1.35 if _en_modo_arriba else (1.6 if fase == 2 else 1.25))

func _resolver_punto_mortero(pt: Vector3, ref_y: float) -> Vector3:
	var px := clampf(pt.x, -15.2, 15.2)
	var pz := clampf(pt.z, -30.0, -2.0)
	var y_suelo := 0.0
	if is_inside_tree():
		var y_ini := clampf(ref_y + 3.0, 5.5, 11.2) if ref_y >= ALTURA_PLATAFORMA_SUP else 2.8
		var q := PhysicsRayQueryParameters3D.create(Vector3(px, y_ini, pz), Vector3(px, -1.0, pz), 1)
		q.collide_with_areas = false
		q.collide_with_bodies = true
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if hit:
			y_suelo = hit.position.y
	return Vector3(px, y_suelo + 0.02, pz)

func _lanzar_salva_morteros(cantidad: int) -> void:
	if not mortero_scene or not p:
		return
	_elev_hombreras = 0.34
	mortero_activo.emit(true)
	if audio_disp:
		audio_disp.pitch_scale = 0.48
		audio_disp.play()

	var puntos: Array[Vector3] = []
	var jugador_arriba := p.global_position.y >= ALTURA_PLATAFORMA_SUP
	if jugador_arriba:
		var x_obj := p.global_position.x
		if absf(x_obj) >= 11.2:
			x_obj = clampf(x_obj, -14.8, -12.4) if x_obj < 0.0 else clampf(x_obj, 12.4, 14.8)
		var z_base := clampf(p.global_position.z, -24.2, -7.8)
		var z_pred := clampf(p.global_position.z + p.velocity.z * 0.5, -24.2, -7.8)
		puntos = [
			Vector3(x_obj, 0.0, z_pred),
			Vector3(x_obj, 0.0, clampf(z_base + 3.6, -24.2, -7.8)),
			Vector3(x_obj, 0.0, clampf(z_base - 3.6, -24.2, -7.8)),
			Vector3(x_obj, 0.0, clampf(z_base + (6.8 if z_base < -16.0 else -6.8), -24.2, -7.8)),
		]
	else:
		var base := Vector3(p.global_position.x, 0.0, p.global_position.z)
		var pred := base + Vector3(p.velocity.x, 0.0, p.velocity.z) * 0.55
		var lat := Vector3(-p.velocity.z, 0.0, p.velocity.x)
		lat = lat.normalized() if lat.length_squared() > 0.04 else Vector3.RIGHT
		var fwd := Vector3(lat.z, 0.0, -lat.x)
		puntos = [pred, base + lat * 4.6, base - lat * 4.6]
		if cantidad >= 4:
			puntos.append(base + fwd * 4.6)
			puntos.append(base - fwd * 4.6)

	for i in range(mini(cantidad, puntos.size())):
		var destino := _resolver_punto_mortero(puntos[i], p.global_position.y)
		var m := mortero_scene.instantiate() as Node3D
		m.position = destino
		get_parent().add_child(m)
		m.global_position = destino

	_salva_mortero_id += 1
	var mi_salva := _salva_mortero_id
	get_tree().create_timer(2.0).timeout.connect(func():
		if is_inside_tree() and _salva_mortero_id == mi_salva:
			mortero_activo.emit(false)
	)

func _iniciar_haz_barrido() -> void:
	estado = Estado.HAZ_CARGA
	t_estado = 0.90
	velocity.x = 0.0
	velocity.z = 0.0
	var v := Vector3(p.global_position.x - global_position.x, 0.0, p.global_position.z - global_position.z)
	var ang_centro := atan2(-v.x, -v.z) if v.length_squared() > 0.04 else rotation.y
	_haz_dir_barrido = 1.0 if randf() < 0.5 else -1.0
	var media_amplitud := deg_to_rad(56.0)
	_haz_angulo_ini = ang_centro - media_amplitud * _haz_dir_barrido
	_haz_angulo_fin = ang_centro + media_amplitud * _haz_dir_barrido
	rotation.y = _haz_angulo_ini
	_haz_cd_tick = 0.0
	if audio_disp:
		audio_disp.pitch_scale = 0.42
		audio_disp.play()
	ataque_anunciado.emit("HAZ DEL NUCLEO: CUBRETE O DESLIZA [CTRL]")

func _estado_haz_carga(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, delta * 18.0)
	velocity.z = move_toward(velocity.z, 0.0, delta * 18.0)
	if luz_est:
		luz_est.light_color = Color(1.0, 0.28, 0.16)
		luz_est.light_energy = 7.5
	_actualizar_haz_raycast(true)
	t_estado -= delta
	if t_estado <= 0.0:
		estado = Estado.HAZ_BARRIDO
		t_estado = 1.35
		if audio_hit:
			audio_hit.pitch_scale = 0.65
			audio_hit.play()

func _estado_haz_barrido(delta: float) -> void:
	velocity.x = 0.0
	velocity.z = 0.0
	t_estado -= delta
	var prog := clampf(1.0 - t_estado / 1.35, 0.0, 1.0)
	rotation.y = lerp(_haz_angulo_ini, _haz_angulo_fin, prog)
	if _haz_cd_tick > 0.0:
		_haz_cd_tick = maxf(0.0, _haz_cd_tick - delta)
	_actualizar_haz_raycast(false)
	if t_estado <= 0.0:
		_ocultar_haz()
		_disparar_abanico_final()
		_volver_a_perseguir(1.65)

func _actualizar_haz_raycast(solo_guia: bool) -> void:
	if not _haz_nodo or not _haz_mesh or not _haz_mat:
		return
	_haz_nodo.visible = true
	var origen := _haz_nodo.global_position
	var fwd := -global_transform.basis.z
	var largo := 30.0
	var query := PhysicsRayQueryParameters3D.create(origen, origen + fwd * largo, 1 | 8)
	query.collide_with_areas = false
	query.collide_with_bodies = true
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit:
		largo = maxf(0.5, origen.distance_to(hit.position))
		if not solo_guia and _haz_cd_tick <= 0.0 and hit.collider and hit.collider.is_in_group("jugador"):
			var jug := hit.collider as Jugador
			if jug and not jug.deslizando:
				_haz_cd_tick = 0.22
				jug.recibir_dano(16.0, origen)
	var grosor := 0.28 if solo_guia else 1.25
	_haz_mat.albedo_color = Color(1.0, 0.72, 0.2, 0.42) if solo_guia else Color(1.0, 0.26, 0.16, 0.92)
	_haz_mesh.scale = Vector3(grosor, largo, grosor)
	_haz_mesh.position = Vector3(0.0, 0.0, -largo * 0.5)

func _ocultar_haz() -> void:
	if _haz_nodo:
		_haz_nodo.visible = false

func _disparar_abanico_final() -> void:
	if not bala_scene or not p:
		return
	var origen := global_position + Vector3.UP * 2.1 - global_transform.basis.z * 1.4
	var base := (p.global_position + Vector3.UP * 1.0 - origen).normalized()
	for i in range(-2, 3):
		var b := bala_scene.instantiate() as Proyectil
		b.configurar_perforante(false)
		get_parent().add_child(b)
		b.global_position = origen
		b.origen_disparo = origen
		b.dir = base.rotated(Vector3.UP, deg_to_rad(float(i) * 11.0)).normalized()
		b.vel = 26.0
		b.dmg = 14.0

func _estado_aturdido(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, delta * 18.0)
	velocity.z = move_toward(velocity.z, 0.0, delta * 18.0)
	if luz_est:
		luz_est.light_color = Color(0.25, 0.92, 1.0)
		luz_est.light_energy = 4.2
	t_estado -= delta
	if t_estado <= 0.0:
		_volver_a_perseguir(1.1)

func _volver_a_perseguir(espera: float) -> void:
	_ocultar_haz()
	estado = Estado.PERSEGUIR
	t_decision = espera
	ataque_anunciado.emit("")

func _animar_chasis(delta: float) -> void:
	var vel_h := Vector2(velocity.x, velocity.z).length()
	var caminando := (estado == Estado.PERSEGUIR or estado == Estado.EMBESTIDA_CARGA) and vel_h > 0.35
	var freq_paso := 7.2 if estado == Estado.EMBESTIDA_CARGA else 3.8
	if caminando:
		t_paso += delta * freq_paso
		var signo := 1.0 if sin(t_paso) >= 0.0 else -1.0
		if signo != _paso_signo_ant:
			_paso_signo_ant = signo
			if p and is_instance_valid(p) and global_position.distance_to(p.global_position) < 13.0 and p.has_method("agregar_trauma"):
				p.agregar_trauma(0.11 if estado == Estado.EMBESTIDA_CARGA else 0.045)

	var ang_pierna := sin(t_paso) * (0.42 if estado == Estado.EMBESTIDA_CARGA else 0.30)
	if _pierna_i:
		_pierna_i.rotation.x = ang_pierna if caminando else lerp_angle(_pierna_i.rotation.x, 0.0, delta * 10.0)
	if _pierna_d:
		_pierna_d.rotation.x = -ang_pierna if caminando else lerp_angle(_pierna_d.rotation.x, 0.0, delta * 10.0)

	_recoil_brazos = move_toward(_recoil_brazos, 0.0, delta * 1.9)
	_elev_hombreras = move_toward(_elev_hombreras, 0.0, delta * 1.2)
	if _brazos:
		_brazos.position = _brazos_pos_base + Vector3(0.0, 0.0, -_recoil_brazos)
	if _hombreras:
		_hombreras.position = _hombreras_pos_base + Vector3(0.0, _elev_hombreras, 0.0)

	if modelo:
		var rot_x_obj := 0.0
		var rot_z_obj := sin(t_paso) * 0.035 if caminando else 0.0
		var pos_y_obj := _modelo_pos_base.y + (absf(sin(t_paso)) * 0.08 if caminando else 0.0)
		match estado:
			Estado.GOLPE_SISMICO:
				rot_x_obj = -0.22 if t_estado > 0.16 else 0.32
				pos_y_obj = _modelo_pos_base.y + (0.28 if t_estado > 0.16 else -0.18)
			Estado.EMBESTIDA_AVISO:
				rot_x_obj = 0.22
				pos_y_obj = _modelo_pos_base.y - 0.14
			Estado.EMBESTIDA_CARGA:
				rot_x_obj = 0.30
			Estado.ATURDIDO:
				rot_x_obj = -0.24
				rot_z_obj = sin(Time.get_ticks_msec() * 0.02) * 0.06
			Estado.HAZ_CARGA, Estado.HAZ_BARRIDO:
				rot_x_obj = -0.10
		modelo.rotation.x = lerp_angle(modelo.rotation.x, rot_x_obj, minf(1.0, delta * 11.0))
		modelo.rotation.z = lerp_angle(modelo.rotation.z, rot_z_obj, minf(1.0, delta * 11.0))
		modelo.position.y = lerpf(modelo.position.y, pos_y_obj, minf(1.0, delta * 11.0))

func recibir_parry(dir_empuje: Vector3) -> bool:
	if muerto or not activo or escudo_activo:
		return false
	var en_ataque_parreable := estado in [Estado.GOLPE_SISMICO, Estado.EMBESTIDA_AVISO, Estado.EMBESTIDA_CARGA]
	if en_ataque_parreable:
		_ocultar_haz()
		velocity.x = dir_empuje.x * 10.5
		velocity.z = dir_empuje.z * 10.5
		ParticulasImpacto.estallar(self, Color(0.25, 0.95, 1.0), 2.0)
		recibir_dano(140.0, true)
		if not muerto and not escudo_activo:
			estado = Estado.ATURDIDO
			t_estado = 1.75
			ataque_anunciado.emit("ATURDIDO: DANO CRITICO ACTIVO")
		return true
	recibir_dano(30.0, false)
	return false

func recibir_dano(cantidad: float, es_parry: bool = false) -> void:
	if muerto or not activo:
		return
	if audio_hit:
		audio_hit.pitch_scale = 1.45 if escudo_activo else (0.9 if estado == Estado.ATURDIDO else 0.7)
		audio_hit.play()
	if escudo_activo:
		return

	var mult := 1.35 if (estado == Estado.ATURDIDO and not es_parry) else 1.0
	var umbral := hp_max * (2.0 / 3.0) if _escudos_usados == 0 else (hp_max * (1.0 / 3.0) if _escudos_usados == 1 else -1.0)
	hp = maxf(0.0, hp - cantidad * mult)

	if umbral > 0.0 and hp <= umbral:
		hp = umbral
		_escudos_usados += 1
		escudo_activo = true
		_ocultar_haz()
		_tiros_rest = 0
		_t_tiro = 0.0
		_embestida_impacto = false
		velocity.x = 0.0
		velocity.z = 0.0
		estado = Estado.PERSEGUIR
		t_decision = 1.4
		ataque_anunciado.emit("")
		escudo_activado.emit(_escudos_usados)
		cambio_vida_boss.emit(hp, hp_max, fase, true)
		if escudo_mesh:
			escudo_mesh.visible = true
		return

	cambio_vida_boss.emit(hp, hp_max, fase, false)
	if hp > 0.0:
		if modelo:
			ParticulasImpacto.flash_malla(modelo, Color(0.25, 0.95, 1.0, 1.0) if es_parry else Color.WHITE, 0.08 if es_parry else 0.05)
		return

	muerto = true
	activo = false
	_tiros_rest = 0
	velocity = Vector3.ZERO
	_ocultar_haz()
	remove_from_group("enemigos")
	ataque_anunciado.emit("")
	mortero_activo.emit(false)
	boss_derrotado.emit()
	if escudo_mesh:
		escudo_mesh.visible = false
	ParticulasImpacto.morir_jefe(self, modelo, luz_est, p, audio_hit, audio_disp)
