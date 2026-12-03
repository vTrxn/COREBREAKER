extends Node

const RUTA_CFG := "user://corebreaker_cfg.cfg"

signal configuracion_cambiada()

var volumen_master: float = 1.0
var sensibilidad_mouse: float = 0.002
var atenuacion_vida_db: float = 0.0

var intro_activa: bool = false
var pausa_bloqueada: bool = false

var cargas_espada: int = 0
var progreso_espada: float = 0.0
var arma_actual: int = 0

var partida_iniciada: bool = false
var tiempo_partida: float = 0.0
var bajas_totales: int = 0
var parries_totales: int = 0
var dano_recibido_total: float = 0.0
var contar_tiempo: bool = false

var _hitstop_id: int = 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	cargar_configuracion()
	aplicar_audio()

func _process(delta: float) -> void:
	if contar_tiempo and not get_tree().paused and not intro_activa:
		tiempo_partida += delta

func cargar_configuracion() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(RUTA_CFG) == OK:
		volumen_master = clampf(float(cfg.get_value("audio", "volumen_master", 1.0)), 0.0, 1.0)
		sensibilidad_mouse = clampf(float(cfg.get_value("controles", "sensibilidad_mouse", 0.002)), 0.0005, 0.006)

func guardar_configuracion() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "volumen_master", volumen_master)
	cfg.set_value("controles", "sensibilidad_mouse", sensibilidad_mouse)
	cfg.save(RUTA_CFG)

func set_volumen_master(val: float) -> void:
	volumen_master = clampf(val, 0.0, 1.0)
	aplicar_audio()
	guardar_configuracion()
	configuracion_cambiada.emit()

func set_sensibilidad_mouse(val: float) -> void:
	sensibilidad_mouse = clampf(val, 0.0005, 0.006)
	guardar_configuracion()
	configuracion_cambiada.emit()

func set_atenuacion_vida(db: float) -> void:
	var clamped := clampf(db, -14.0, 0.0)
	if is_equal_approx(atenuacion_vida_db, clamped):
		return
	atenuacion_vida_db = clamped
	aplicar_audio()

func aplicar_audio() -> void:
	var bus_idx := AudioServer.get_bus_index("Master")
	if bus_idx < 0:
		return
	var silencio := volumen_master <= 0.001
	AudioServer.set_bus_mute(bus_idx, silencio)
	if not silencio:
		AudioServer.set_bus_volume_db(bus_idx, linear_to_db(volumen_master) + atenuacion_vida_db)

func aplicar_hitstop(escala: float, duracion: float) -> void:
	if get_tree().paused:
		return
	_hitstop_id += 1
	var mio := _hitstop_id
	Engine.time_scale = clampf(escala, 0.02, 1.0)
	var timer := get_tree().create_timer(maxf(0.01, duracion), true, false, true)
	timer.timeout.connect(func():
		if _hitstop_id == mio:
			Engine.time_scale = 1.0
	)

func resetear_tiempo() -> void:
	_hitstop_id += 1
	Engine.time_scale = 1.0
	atenuacion_vida_db = 0.0
	aplicar_audio()

func iniciar_nueva_partida() -> void:
	cargas_espada = 0
	progreso_espada = 0.0
	arma_actual = 0
	partida_iniciada = true
	tiempo_partida = 0.0
	bajas_totales = 0
	parries_totales = 0
	dano_recibido_total = 0.0
	contar_tiempo = true
	pausa_bloqueada = false
	resetear_tiempo()

func guardar_estado_jugador(jug: Node) -> void:
	if not jug:
		return
	if "arma" in jug and jug.arma:
		arma_actual = jug.arma.arma_actual
	if "espada" in jug and jug.espada:
		cargas_espada = jug.espada.cargas
		progreso_espada = jug.espada.carga_progreso

func registrar_baja() -> void:
	if partida_iniciada:
		bajas_totales += 1

func registrar_parry() -> void:
	if partida_iniciada:
		parries_totales += 1

func registrar_dano_recibido(cantidad: float) -> void:
	if partida_iniciada and cantidad > 0.0:
		dano_recibido_total += cantidad
