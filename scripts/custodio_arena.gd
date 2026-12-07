class_name CustodioArena
extends Node3D

@export var scrapper_scene: PackedScene = preload("res://Scrapper.tscn")
@export var torreta_scene: PackedScene = preload("res://Torreta.tscn")

const PTS_APOYO := [Vector3(-10.5, 0.3, -8.5), Vector3(10.5, 0.3, -8.5), Vector3(-10.5, 0.3, -23.5), Vector3(10.5, 0.3, -23.5)]

@onready var hud: HUD = get_node_or_null("HUD") as HUD
@onready var boss: Custodio = get_node_or_null("Custodio") as Custodio
@onready var reactor1: ReactorEscudo = get_node_or_null("ReactorEscudo1") as ReactorEscudo
@onready var reactor2: ReactorEscudo = get_node_or_null("ReactorEscudo2") as ReactorEscudo
@onready var luz_alarma: LuzParpadeante = get_node_or_null("LuzAlarma") as LuzParpadeante
@onready var barrera_entrada: StaticBody3D = get_node_or_null("CompuertaEntrada") as StaticBody3D
@onready var barrera_salida: StaticBody3D = get_node_or_null("BarreraEvacuacion") as StaticBody3D
@onready var portal: PortalNivel = get_node_or_null("PortalTP") as PortalNivel
@onready var boss_hud: CanvasLayer = get_node_or_null("BossHUD") as CanvasLayer
@onready var boss_barra_ctrl: BossHUDControl = get_node_or_null("BossHUD/BossBarraControl") as BossHUDControl

var _iniciado: bool = false
var _escudo_activo: bool = false
var _derrotado: bool = false
var _lado_reactor_act: String = ""
var _ataque_act: String = ""
var _t_spawn: float = 0.0

func _ready() -> void:
	var ej := get_node_or_null("/root/EstadoJuego")
	if ej:
		ej.pausa_bloqueada = false
		ej.contar_tiempo = true
	var jug := get_node_or_null("Jugador") as Jugador
	if jug and jug.espada:
		jug.espada.garantizar_carga_minima(1)
	if ej:
		ej.registrar_entrada_sector("res://CustodioArena.tscn")
	var mj := get_node_or_null("/root/MusicaJuego")
	if mj:
		mj.reproducir("menu", 1.2, -13.5)
	if portal:
		portal.activar(false)
	if boss_hud:
		boss_hud.visible = false
	if barrera_entrada:
		barrera_entrada.collision_layer = 0
		barrera_entrada.visible = false
	var trig := get_node_or_null("TriggerCombate") as Area3D
	if trig:
		trig.body_entered.connect(_on_entrar_arena)
	if boss:
		boss.cambio_vida_boss.connect(_on_boss_vida)
		boss.escudo_activado.connect(_on_escudo_activado)
		boss.mortero_activo.connect(_on_mortero_alerta)
		boss.ataque_anunciado.connect(_on_boss_ataque)
		boss.boss_derrotado.connect(_on_boss_derrotado)
	if reactor1:
		reactor1.reactor_destruido.connect(_on_reactor_destruido)
	if reactor2:
		reactor2.reactor_destruido.connect(_on_reactor_destruido)
	if hud:
		hud.mostrar_estado("SECTOR 03: CAMARA TARTARUS", "Avanza hacia la sala del Custodio")

func _process(delta: float) -> void:
	if not _escudo_activo or _derrotado:
		return
	_t_spawn -= delta
	if _t_spawn <= 0.0:
		_t_spawn = 3.4
		_spawnear_refuerzo()

func _spawnear_refuerzo() -> void:
	var pequenos := 0
	for e in get_tree().get_nodes_in_group("enemigos"):
		if is_instance_valid(e) and not (e is Custodio) and not (e is ReactorEscudo):
			pequenos += 1
	if pequenos >= 4:
		return
	var esc := torreta_scene if (randf() < 0.28 and torreta_scene) else scrapper_scene
	if not esc:
		return
	var en := esc.instantiate() as Node3D
	add_child(en)
	en.global_position = PTS_APOYO[randi() % PTS_APOYO.size()]
	OptimizadorGraficos.aplicar_a_subarbol(en, get_tree())

func _on_entrar_arena(body: Node3D) -> void:
	if _iniciado or not body.is_in_group("jugador"):
		return
	_iniciado = true
	if barrera_entrada:
		barrera_entrada.collision_layer = 1
		barrera_entrada.visible = true
	if boss_hud:
		boss_hud.visible = true
	if boss:
		boss.despertar()
	var mj := get_node_or_null("/root/MusicaJuego")
	if mj:
		mj.reproducir("jefe", 0.35, -7.5, true)
	if hud:
		hud.mostrar_estado("CUSTODIO ALPHA", "Fase I: usa columnas o parrea [F]")

func _on_escudo_activado(num_reactor: int) -> void:
	_escudo_activo = true
	_t_spawn = 1.6
	var r := reactor1 if num_reactor == 1 else reactor2
	if r:
		r.activar_objetivo()
	_lado_reactor_act = "IZQUIERDO" if num_reactor == 1 else "DERECHO"
	if hud:
		hud.mostrar_estado("ESCUDO ACTIVO", "Destruye el reactor del balcon " + _lado_reactor_act)
	_spawnear_refuerzo()
	_spawnear_refuerzo()

func _on_reactor_destruido(_indice: int) -> void:
	_escudo_activo = false
	_lado_reactor_act = ""
	if boss:
		boss.desactivar_escudo()
	if hud:
		hud.mostrar_estado("ESCUDO DESTRUIDO", "Custodio vulnerable: ataca ahora")

func _on_boss_ataque(etiqueta: String) -> void:
	_ataque_act = etiqueta
	if boss and is_instance_valid(boss):
		_on_boss_vida(boss.hp, boss.hp_max, boss.fase, boss.escudo_activo)

func _on_boss_vida(actual: float, maxima: float, fase: int, escudo: bool) -> void:
	if not boss_barra_ctrl:
		return
	var txt_fase := ""
	var txt_escudo := ""
	if escudo:
		txt_fase = "ESCUDO ACTIVO"
		txt_escudo = "Objetivo: destruye el reactor del balcon " + _lado_reactor_act
	elif not _ataque_act.is_empty():
		txt_fase = _ataque_act
	elif fase == 1:
		txt_fase = "FASE I: ARTILLERIA Y EMBESTIDA"
	elif fase == 2:
		txt_fase = "FASE II: MORTEROS DE FISION"
	else:
		txt_fase = "FASE III: SOBRECARGA DEL NUCLEO"
	boss_barra_ctrl.actualizar_boss(actual, maxima, fase, escudo, txt_fase, txt_escudo)

func _on_mortero_alerta(en_alerta: bool) -> void:
	if luz_alarma and not _derrotado:
		luz_alarma.velocidad = 8.0 if en_alerta else 3.5
		luz_alarma.energia_base = 6.0 if en_alerta else 3.0

func _on_boss_derrotado() -> void:
	_derrotado = true
	_escudo_activo = false
	if boss_hud:
		boss_hud.visible = false
	var mj := get_node_or_null("/root/MusicaJuego")
	if mj:
		mj.detener(2.4)
	for e in get_tree().get_nodes_in_group("enemigos"):
		if is_instance_valid(e) and not (e is Custodio) and not (e is ReactorEscudo) and e.has_method("recibir_dano"):
			e.recibir_dano(9999.0)
	for pr in get_tree().get_nodes_in_group("proyectiles"):
		if is_instance_valid(pr) and not (pr is Proyectil and (pr as Proyectil).parreado):
			pr.queue_free()
	for ch in get_children():
		if is_instance_valid(ch) and (ch is MorteroFision or ch is OndaSismica):
			ch.queue_free()
	if hud:
		hud.mostrar_estado("CUSTODIO DESTRUIDO", "Colapso del nucleo en curso...")
	await get_tree().create_timer(2.15).timeout
	if not is_inside_tree():
		return
	if barrera_salida:
		barrera_salida.collision_layer = 0
		barrera_salida.visible = false
	if luz_alarma:
		luz_alarma.light_color = Color(0.22, 1.0, 0.55)
		luz_alarma.energia_base = 2.8
		luz_alarma.velocidad = 1.2
	if portal:
		portal.activar(true)
	if hud:
		hud.mostrar_estado("SECTOR CERO ABIERTO", "Cruza el portal hacia la superficie")
