class_name EspadaJugador
extends Node3D

signal cambio_cargas_espada(actual: int, maxima: int)
signal cambio_progreso_espada(progreso: float, cargas_actuales: int, cargas_maximas: int)
signal espada_cargada(indice: int)
signal corte_sin_cargas()

const RANGO_CORTE := 5.2
const RANGO_CERCANO := 2.6
const DOT_CONO := 0.15
const DANO_JEFE := 240.0
const DANO_REACTOR := 140.0
const DANO_ENEMIGO := 9999.0
const DANO_COMBO_POR_BAJA := 95.0
const CURA_ABSORCION := 18.0
const POS_INI := Vector3(0.56, 0.28, -0.58)
const ROT_INI := Vector3(-38.0, -32.0, -28.0)
const POS_MED := Vector3(0.02, -0.10, -0.80)
const ROT_MED := Vector3(-78.0, 22.0, 52.0)
const POS_FIN := Vector3(-0.62, -0.44, -0.54)
const ROT_FIN := Vector3(-52.0, 62.0, 118.0)

@export var cargas_max: int = 2
@export var cargas_iniciales: int = 0
@export var bajas_por_espada: int = 4

@onready var modelo: Node3D = get_node_or_null("ModeloEspada") as Node3D
@onready var luz: OmniLight3D = get_node_or_null("LuzEspada") as OmniLight3D
@onready var audio: AudioStreamPlayer = get_node_or_null("AudioEspada") as AudioStreamPlayer
@onready var cam: Camera3D = get_parent() as Camera3D

var cargas: int = 0
var carga_progreso: float = 0.0
var cortando: bool = false
var tw_corte: Tween = null
var _cd_aviso_sin_cargas: float = 0.0

func _ready() -> void:
	var ej := get_node_or_null("/root/EstadoJuego")
	if ej and ej.partida_iniciada:
		cargas = clampi(ej.cargas_espada, 0, cargas_max)
		carga_progreso = clampf(ej.progreso_espada, 0.0, 0.999) if cargas < cargas_max else 0.0
	else:
		cargas = clampi(cargas_iniciales, 0, cargas_max)
		carga_progreso = 0.0
	if modelo:
		modelo.visible = false
	if luz:
		luz.light_color = Color(1.0, 0.14, 0.18)
		luz.light_energy = 0.0
	cambio_cargas_espada.emit(cargas, cargas_max)
	cambio_progreso_espada.emit(carga_progreso, cargas, cargas_max)

func garantizar_carga_minima(minimo: int) -> void:
	var objetivo := clampi(minimo, 0, cargas_max)
	if cargas < objetivo:
		cargas = objetivo
		if cargas >= cargas_max:
			carga_progreso = 0.0
		_sincronizar_estado()
		cambio_cargas_espada.emit(cargas, cargas_max)
		cambio_progreso_espada.emit(carga_progreso, cargas, cargas_max)

func _process(delta: float) -> void:
	if _cd_aviso_sin_cargas > 0.0:
		_cd_aviso_sin_cargas = maxf(0.0, _cd_aviso_sin_cargas - delta)
	if luz and luz.light_energy > 0.0:
		luz.light_energy = move_toward(luz.light_energy, 0.0, delta * 24.0)

func ejecutar_corte(p: Jugador) -> void:
	if cortando:
		return
	if cargas <= 0:
		if _cd_aviso_sin_cargas <= 0.0:
			_cd_aviso_sin_cargas = 0.35
			corte_sin_cargas.emit()
			var ej := get_node_or_null("/root/EstadoJuego")
			if ej and ej.has_method("reproducir_ui_back"):
				ej.reproducir_ui_back()
		return
	cortando = true
	var impactos := _aplicar_dano_corte(p)
	if impactos > 0:
		cargas -= 1
		_sincronizar_estado()
		cambio_cargas_espada.emit(cargas, cargas_max)
		cambio_progreso_espada.emit(carga_progreso, cargas, cargas_max)
		if audio:
			audio.stop()
			audio.pitch_scale = 0.68
			audio.play()
		if luz:
			luz.light_color = Color(1.0, 0.14, 0.18)
			luz.light_energy = 7.5
		if p and p.has_method("agregar_trauma"):
			p.agregar_trauma(0.42)
	else:
		if audio:
			audio.stop()
			audio.pitch_scale = 1.25
			audio.play()
		if luz:
			luz.light_color = Color(0.95, 0.65, 0.2)
			luz.light_energy = 2.0
	_animar_tajo()

func _animar_tajo() -> void:
	if tw_corte and tw_corte.is_valid():
		tw_corte.kill()
	tw_corte = create_tween()
	if modelo:
		modelo.visible = true
		modelo.position = POS_INI
		modelo.rotation_degrees = ROT_INI
		tw_corte.set_parallel(true)
		tw_corte.tween_property(modelo, "position", POS_MED, 0.13).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		tw_corte.tween_property(modelo, "rotation_degrees", ROT_MED, 0.13).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		tw_corte.chain().set_parallel(true)
		tw_corte.tween_property(modelo, "position", POS_FIN, 0.14).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		tw_corte.tween_property(modelo, "rotation_degrees", ROT_FIN, 0.14).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		tw_corte.chain().tween_property(modelo, "position", POS_FIN + Vector3(-0.14, -0.22, 0.12), 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	else:
		tw_corte.tween_interval(0.34)
	tw_corte.chain().tween_callback(_fin_corte)

func _fin_corte() -> void:
	if modelo:
		modelo.visible = false
	cortando = false

func _aplicar_dano_corte(p: Jugador) -> int:
	if not is_inside_tree():
		return 0
	var origen := cam.global_position if cam else global_position
	var fwd := (-cam.global_transform.basis.z if cam else -global_transform.basis.z).normalized()
	var impactos := 0
	var dmg_combo := 0.0
	var pos_hit := origen + fwd * 2.0
	for e in get_tree().get_nodes_in_group("enemigos"):
		if not (e is Node3D) or not is_instance_valid(e) or e.get("muerto") == true:
			continue
		var e3 := e as Node3D
		var centro := e3.global_position + Vector3.UP * 0.9
		var vec := centro - origen
		var dist := vec.length()
		if dist > RANGO_CORTE:
			continue
		if dist > RANGO_CERCANO and (dist <= 0.001 or fwd.dot(vec / dist) <= DOT_CONO):
			continue
		var es_jefe := e is Custodio or e.has_signal("boss_derrotado")
		var es_reactor := e is ReactorEscudo
		if es_jefe:
			ParticulasImpacto.estallar(e3, Color(1.0, 0.16, 0.16), 1.5)
			if e.has_method("recibir_dano"):
				e.recibir_dano(DANO_JEFE)
			dmg_combo += DANO_JEFE * 0.65
		elif es_reactor:
			ParticulasImpacto.estallar(e3, Color(1.0, 0.52, 0.12), 1.4)
			if e.has_method("recibir_dano"):
				e.recibir_dano(DANO_REACTOR)
			dmg_combo += DANO_REACTOR * 0.6
		else:
			ParticulasImpacto.estallar(e3, Color(1.0, 0.16, 0.16), 1.8)
			if e.has_method("recibir_dano"):
				e.recibir_dano(DANO_ENEMIGO)
			if p:
				p.curar(CURA_ABSORCION)
			dmg_combo += DANO_COMBO_POR_BAJA
		impactos += 1
		pos_hit = centro
	if impactos > 0:
		if p:
			p.notificar_impacto(pos_hit, minf(dmg_combo, 240.0), true)
		var ej := get_node_or_null("/root/EstadoJuego")
		if ej:
			ej.aplicar_hitstop(0.08, 0.065)
	return impactos

func registrar_baja(peso: float = 1.0) -> void:
	if cargas >= cargas_max:
		carga_progreso = 0.0
		_sincronizar_estado()
		return
	var paso := maxf(0.0, peso) / float(maxi(bajas_por_espada, 1))
	carga_progreso += paso
	while carga_progreso >= 0.9999 and cargas < cargas_max:
		carga_progreso = maxf(0.0, carga_progreso - 1.0)
		var idx_llenada := cargas
		cargas += 1
		espada_cargada.emit(idx_llenada)
		cambio_cargas_espada.emit(cargas, cargas_max)
	if cargas >= cargas_max:
		carga_progreso = 0.0
	_sincronizar_estado()
	cambio_progreso_espada.emit(carga_progreso, cargas, cargas_max)

func _sincronizar_estado() -> void:
	var ej := get_node_or_null("/root/EstadoJuego")
	if ej:
		ej.cargas_espada = cargas
		ej.progreso_espada = carga_progreso
