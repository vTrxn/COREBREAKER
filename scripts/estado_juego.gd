extends Node

const RUTA_CFG := "user://corebreaker_cfg.cfg"
const SFX_UI_HOVER_RUTA := "res://audio/ui_hover.mp3"
const SFX_UI_CLICK_RUTA := "res://audio/ui_click.mp3"
const SFX_UI_BACK_RUTA := "res://audio/ui_back.mp3"

signal configuracion_cambiada()

var volumen_master: float = 1.0
var volumen_musica: float = 1.0
var sensibilidad_mouse: float = 0.002
var atenuacion_vida_db: float = 0.0

var calidad_grafica: int = 1
var vsync: bool = true
var fps_limite: int = 0
var mostrar_fps: bool = false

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
var _ultima_escena_id: int = 0
var _capa_fps: CanvasLayer = null
var _lbl_fps: Label = null
var _t_fps: float = 0.0
var _sfx_ui_hover: AudioStreamPlayer = null
var _sfx_ui_click: AudioStreamPlayer = null
var _sfx_ui_back: AudioStreamPlayer = null
var _ultimo_hover_ui_ms: int = -1000
var _hover_ui_bloqueado_hasta_ms: int = 0
var _saliendo_juego: bool = false
var _snapshot_sector: Dictionary = {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	cargar_configuracion()
	aplicar_audio()
	_construir_audio_ui()
	_construir_overlay_fps()
	aplicar_graficos_actuales.call_deferred()

func _process(delta: float) -> void:
	if contar_tiempo and not get_tree().paused and not intro_activa:
		tiempo_partida += delta

	var esc := get_tree().current_scene
	if esc and esc.get_instance_id() != _ultima_escena_id:
		_ultima_escena_id = esc.get_instance_id()
		OptimizadorGraficos.aplicar_a_escena(esc, calidad_grafica)

	if _capa_fps and _capa_fps.visible:
		_t_fps += delta
		if _t_fps >= 0.25:
			_t_fps = 0.0
			var fps := Engine.get_frames_per_second()
			var nom := OptimizadorGraficos.NOMBRES_CALIDAD[clampi(calidad_grafica, 0, 2)]
			_lbl_fps.text = "%d FPS  |  %s" % [fps, nom]

func _construir_overlay_fps() -> void:
	_capa_fps = CanvasLayer.new()
	_capa_fps.layer = 90
	_capa_fps.visible = mostrar_fps
	add_child(_capa_fps)

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", EstiloUI.crear_panel_solido(EstiloUI.FONDO, EstiloUI.BORDE, 2, EstiloUI.ACENTO, 10, 5))
	panel.offset_left = 14.0
	panel.offset_top = 14.0
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_capa_fps.add_child(panel)

	_lbl_fps = Label.new()
	_lbl_fps.text = "-- FPS"
	_lbl_fps.add_theme_font_override("font", EstiloUI.fuente_datos())
	_lbl_fps.add_theme_font_size_override("font_size", 12)
	_lbl_fps.add_theme_color_override("font_color", EstiloUI.TEXTO)
	_lbl_fps.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(_lbl_fps)

func cargar_configuracion() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(RUTA_CFG) == OK:
		volumen_master = clampf(float(cfg.get_value("audio", "volumen_master", 1.0)), 0.0, 1.0)
		volumen_musica = clampf(float(cfg.get_value("audio", "volumen_musica", 1.0)), 0.0, 1.0)
		sensibilidad_mouse = clampf(float(cfg.get_value("controles", "sensibilidad_mouse", 0.002)), 0.0005, 0.006)
		calidad_grafica = clampi(int(cfg.get_value("graficos", "calidad_grafica", 1)), 0, 2)
		vsync = bool(cfg.get_value("graficos", "vsync", true))
		fps_limite = int(cfg.get_value("graficos", "fps_limite", 0))
		mostrar_fps = bool(cfg.get_value("graficos", "mostrar_fps", false))

func guardar_configuracion() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "volumen_master", volumen_master)
	cfg.set_value("audio", "volumen_musica", volumen_musica)
	cfg.set_value("controles", "sensibilidad_mouse", sensibilidad_mouse)
	cfg.set_value("graficos", "calidad_grafica", calidad_grafica)
	cfg.set_value("graficos", "vsync", vsync)
	cfg.set_value("graficos", "fps_limite", fps_limite)
	cfg.set_value("graficos", "mostrar_fps", mostrar_fps)
	cfg.save(RUTA_CFG)

func set_volumen_master(val: float) -> void:
	volumen_master = clampf(val, 0.0, 1.0)
	aplicar_audio()
	guardar_configuracion()
	configuracion_cambiada.emit()

func set_volumen_musica(val: float) -> void:
	volumen_musica = clampf(val, 0.0, 1.0)
	aplicar_audio()
	guardar_configuracion()
	configuracion_cambiada.emit()

func set_sensibilidad_mouse(val: float) -> void:
	sensibilidad_mouse = clampf(val, 0.0005, 0.006)
	guardar_configuracion()
	configuracion_cambiada.emit()

func set_calidad_grafica(nivel: int) -> void:
	calidad_grafica = clampi(nivel, 0, 2)
	aplicar_graficos_actuales()
	guardar_configuracion()
	configuracion_cambiada.emit()

func set_vsync(activo: bool) -> void:
	vsync = activo
	OptimizadorGraficos.aplicar_global(get_tree(), calidad_grafica, vsync, fps_limite)
	guardar_configuracion()
	configuracion_cambiada.emit()

func set_fps_limite(limite: int) -> void:
	fps_limite = maxi(0, limite)
	OptimizadorGraficos.aplicar_global(get_tree(), calidad_grafica, vsync, fps_limite)
	guardar_configuracion()
	configuracion_cambiada.emit()

func set_mostrar_fps(activo: bool) -> void:
	mostrar_fps = activo
	if _capa_fps:
		_capa_fps.visible = activo
	guardar_configuracion()
	configuracion_cambiada.emit()

func aplicar_graficos_actuales() -> void:
	OptimizadorGraficos.aplicar_global(get_tree(), calidad_grafica, vsync, fps_limite)
	var esc := get_tree().current_scene
	if esc:
		_ultima_escena_id = esc.get_instance_id()
		OptimizadorGraficos.aplicar_a_escena(esc, calidad_grafica)
	if _capa_fps:
		_capa_fps.visible = mostrar_fps

func set_atenuacion_vida(db: float) -> void:
	var clamped := clampf(db, -14.0, 0.0)
	if is_equal_approx(atenuacion_vida_db, clamped):
		return
	atenuacion_vida_db = clamped
	aplicar_audio()

func aplicar_audio() -> void:
	var bus_idx := AudioServer.get_bus_index("Master")
	if bus_idx >= 0:
		var silencio := volumen_master <= 0.001
		AudioServer.set_bus_mute(bus_idx, silencio)
		if not silencio:
			AudioServer.set_bus_volume_db(bus_idx, linear_to_db(volumen_master) + atenuacion_vida_db)
	var mj := get_node_or_null("/root/MusicaJuego")
	if mj and mj.has_method("set_volumen_usuario"):
		mj.set_volumen_usuario(volumen_musica)

func _construir_audio_ui() -> void:
	_sfx_ui_hover = _crear_sfx_ui("SfxUiHover", SFX_UI_HOVER_RUTA, -7.0, 3)
	_sfx_ui_click = _crear_sfx_ui("SfxUiClick", SFX_UI_CLICK_RUTA, -3.5, 4)
	_sfx_ui_back = _crear_sfx_ui("SfxUiBack", SFX_UI_BACK_RUTA, -3.5, 4)

func _crear_sfx_ui(nombre: String, ruta: String, db: float, polifonia: int) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.name = nombre
	p.bus = "Master"
	p.volume_db = db
	p.max_polyphony = polifonia
	p.process_mode = Node.PROCESS_MODE_ALWAYS
	var st := load(ruta) as AudioStream
	if st is AudioStreamMP3:
		(st as AudioStreamMP3).loop = false
	p.stream = st
	add_child(p)
	return p

func silenciar_hover_ui(duracion_ms: int = 120) -> void:
	_hover_ui_bloqueado_hasta_ms = maxi(_hover_ui_bloqueado_hasta_ms, Time.get_ticks_msec() + duracion_ms)

func reproducir_ui_hover() -> void:
	if not _sfx_ui_hover or not _sfx_ui_hover.stream:
		return
	var ahora := Time.get_ticks_msec()
	if ahora < _hover_ui_bloqueado_hasta_ms or ahora - _ultimo_hover_ui_ms < 45:
		return
	_ultimo_hover_ui_ms = ahora
	_sfx_ui_hover.pitch_scale = randf_range(0.98, 1.02)
	_sfx_ui_hover.play()

func reproducir_ui_click() -> void:
	if not _sfx_ui_click or not _sfx_ui_click.stream:
		return
	silenciar_hover_ui(120)
	_sfx_ui_click.pitch_scale = 1.0
	_sfx_ui_click.play()

func reproducir_ui_back() -> void:
	if not _sfx_ui_back or not _sfx_ui_back.stream:
		return
	silenciar_hover_ui(120)
	_sfx_ui_back.pitch_scale = 1.0
	_sfx_ui_back.play()

func reproducir_sonido_ui(tipo: String) -> void:
	match tipo:
		"hover":
			reproducir_ui_hover()
		"click":
			reproducir_ui_click()
		"back":
			reproducir_ui_back()

func salir_del_juego() -> void:
	if _saliendo_juego:
		return
	_saliendo_juego = true
	var timer := get_tree().create_timer(0.18, true, false, true)
	timer.timeout.connect(func():
		get_tree().quit()
	)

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
	var mj := get_node_or_null("/root/MusicaJuego")
	if mj and mj.has_method("atenuar_temporal"):
		mj.atenuar_temporal(0.0)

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
	_snapshot_sector.clear()
	resetear_tiempo()

func registrar_entrada_sector(ruta_escena: String) -> void:
	if ruta_escena.is_empty():
		return
	if str(_snapshot_sector.get("escena", "")) == ruta_escena:
		return
	_snapshot_sector = {
		"escena": ruta_escena,
		"cargas_espada": cargas_espada,
		"progreso_espada": progreso_espada,
		"arma_actual": arma_actual,
		"partida_iniciada": partida_iniciada,
		"tiempo_partida": tiempo_partida,
		"bajas_totales": bajas_totales,
		"parries_totales": parries_totales,
		"dano_recibido_total": dano_recibido_total,
	}

func restaurar_sector() -> void:
	resetear_tiempo()
	if _snapshot_sector.is_empty():
		return
	cargas_espada = int(_snapshot_sector.get("cargas_espada", 0))
	progreso_espada = float(_snapshot_sector.get("progreso_espada", 0.0))
	arma_actual = int(_snapshot_sector.get("arma_actual", 0))
	partida_iniciada = bool(_snapshot_sector.get("partida_iniciada", false))
	tiempo_partida = float(_snapshot_sector.get("tiempo_partida", 0.0))
	bajas_totales = int(_snapshot_sector.get("bajas_totales", 0))
	parries_totales = int(_snapshot_sector.get("parries_totales", 0))
	dano_recibido_total = float(_snapshot_sector.get("dano_recibido_total", 0.0))

func limpiar_snapshot_sector() -> void:
	_snapshot_sector.clear()

func transicion_ocupada() -> bool:
	var tn := get_node_or_null("/root/TransicionNivel")
	return tn != null and tn.has_method("esta_ocupado") and tn.esta_ocupado()

func reiniciar_sector_actual(capturar_mouse: bool = false) -> void:
	if transicion_ocupada():
		return
	get_tree().paused = false
	restaurar_sector()
	if capturar_mouse:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	get_tree().reload_current_scene()

func ir_al_menu_principal(subtitulo: String = "Volviendo al menu principal") -> void:
	if transicion_ocupada():
		return
	get_tree().paused = false
	resetear_tiempo()
	contar_tiempo = false
	limpiar_snapshot_sector()
	var tn := get_node_or_null("/root/TransicionNivel")
	if tn and tn.has_method("viajar_a"):
		tn.viajar_a("res://MenuPrincipal.tscn", "COREBREAKER", subtitulo)
	else:
		get_tree().change_scene_to_file("res://MenuPrincipal.tscn")

func respawnear_jugador_en(jug: Jugador, pos_respawn: Vector3, dano_caida: float = 10.0) -> bool:
	if not jug or not is_instance_valid(jug) or jug.muerto:
		return false
	jug.cancelar_deslizamiento()
	jug.velocity = Vector3.ZERO
	jug.global_position = pos_respawn
	jug.rotation.y = 0.0
	if dano_caida > 0.0 and jug.hp > dano_caida + 5.0:
		jug.recibir_dano(dano_caida)
	return true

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
