class_name DesiertoTierra
extends Node3D

const CreditosFinalScript := preload("res://scripts/creditos_final.gd")

const REGISTROS: Array[Dictionary] = [
	{
		"etiqueta": "SUPERFICIE TERRESTRE",
		"texto": "Coordenadas confirmadas: Tierra. El aire arrastra polvo y oxido, y el receptor no capta ninguna transmision civil.",
	},
	{
		"etiqueta": "REGISTRO 01 / AUTOPISTA ENTERRADA",
		"texto": "Estructura vial colapsada hace decadas. Quien construyo esto se marcho mucho antes de que el complejo quedara sellado.",
	},
	{
		"etiqueta": "REGISTRO 02 / NAVE DE EVACUACION",
		"texto": "Caja negra de una nave arca caida durante la salida final. Su baliza repite el mismo aviso: superficie abandonada, no regresar.",
	},
	{
		"etiqueta": "REGISTRO 03 / SECTOR INDUSTRIAL",
		"texto": "Cero firmas termicas en el horizonte. El Custodio protegia la salida desde abajo, pero ya no quedaba nadie esperando afuera.",
	},
]

@onready var hud: HUD = get_node_or_null("HUD") as HUD
@onready var jug: Jugador = get_node_or_null("Jugador") as Jugador
@onready var sol: DirectionalLight3D = get_node_or_null("SolDesierto") as DirectionalLight3D
@onready var world_env: WorldEnvironment = get_node_or_null("WorldEnvironment") as WorldEnvironment
@onready var haz_baliza: MeshInstance3D = get_node_or_null("Ruinas/HazBaliza") as MeshInstance3D
@onready var luz_torre: OmniLight3D = get_node_or_null("Balizas/LuzLore4") as OmniLight3D

var _visitados: Array[bool] = [false, false, false]
var _leidos: int = 0
var _en_zona_torre: bool = false
var _tiempo_en_torre: float = 0.0
var _secuencia_iniciada: bool = false
var _t_pulso: float = 0.0
var _t_radio: float = 1.4

var _capa_ui: CanvasLayer
var _panel_sub: PanelContainer
var _lbl_etiqueta: Label
var _lbl_linea: Label
var _panel_prompt: PanelContainer
var _lbl_prompt: Label
var _tw_sub: Tween = null
var _tw_oculta: Tween = null
var _tw_viento: Tween = null

var _sfx_viento: AudioStreamPlayer
var _sfx_pulso: AudioStreamPlayer3D
var _sfx_registro: AudioStreamPlayer

func _ready() -> void:
	var ej := get_node_or_null("/root/EstadoJuego")
	if ej:
		ej.pausa_bloqueada = false
		ej.contar_tiempo = false
		ej.resetear_tiempo()
	if jug:
		jug.establecer_modo_pacifico(true)
	if hud:
		hud.establecer_modo_pacifico(true)

	var mj := get_node_or_null("/root/MusicaJuego")
	if mj:
		mj.reproducir("final", 2.2, -8.5, true)

	_construir_audio_ambiental()
	_construir_ui_narrativa()

	for i in range(3):
		var area := get_node_or_null("Triggers/Lore%d" % (i + 1)) as Area3D
		if area:
			area.body_entered.connect(_on_resto_descubierto.bind(i))

	var area_torre := get_node_or_null("Triggers/Lore4") as Area3D
	if area_torre:
		area_torre.body_entered.connect(_on_torre_entrar)
		area_torre.body_exited.connect(_on_torre_salir)

	_actualizar_hud_distancia()
	_mostrar_subtitulo(REGISTROS[0]["etiqueta"], REGISTROS[0]["texto"], 7.5)

func _process(delta: float) -> void:
	_t_pulso += delta
	if haz_baliza and not _secuencia_iniciada:
		var mat := haz_baliza.get_active_material(0) as StandardMaterial3D
		if mat:
			mat.albedo_color.a = 0.16 + 0.07 * (0.5 + 0.5 * sin(_t_pulso * 2.2))

	if not _secuencia_iniciada:
		_t_radio -= delta
		if _t_radio <= 0.0:
			_t_radio = 3.2
			if _sfx_pulso:
				_sfx_pulso.play()
		_actualizar_hud_distancia()

		if _en_zona_torre:
			_tiempo_en_torre += delta
			if _tiempo_en_torre >= 4.0:
				_iniciar_secuencia_final()

func _unhandled_input(event: InputEvent) -> void:
	if not _secuencia_iniciada and _en_zona_torre and event.is_action_pressed("interactuar"):
		get_viewport().set_input_as_handled()
		_iniciar_secuencia_final()

func _actualizar_hud_distancia() -> void:
	if not hud or not jug:
		return
	var dist := int(roundf(jug.global_position.distance_to(Vector3(0.0, jug.global_position.y, -96.0))))
	hud.mostrar_estado("SECTOR 00: SUPERFICIE", "Torre de senal: %d m  |  Restos: %d / 3" % [maxi(dist, 0), _leidos])

func _on_resto_descubierto(body: Node3D, idx: int) -> void:
	if _secuencia_iniciada or not body.is_in_group("jugador") or _visitados[idx]:
		return
	_visitados[idx] = true
	_leidos += 1
	var luz := get_node_or_null("Balizas/LuzLore%d" % (idx + 1)) as OmniLight3D
	if luz:
		luz.light_color = Color(0.86, 0.85, 0.80)
		luz.light_energy = 1.4
	if _sfx_registro:
		_sfx_registro.play()
	var reg := REGISTROS[idx + 1]
	_mostrar_subtitulo(reg["etiqueta"], reg["texto"], 8.0)

func _on_torre_entrar(body: Node3D) -> void:
	if _secuencia_iniciada or not body.is_in_group("jugador"):
		return
	_en_zona_torre = true
	_tiempo_en_torre = 0.0
	if _panel_prompt:
		_panel_prompt.visible = true

func _on_torre_salir(body: Node3D) -> void:
	if not body.is_in_group("jugador"):
		return
	_en_zona_torre = false
	_tiempo_en_torre = 0.0
	if _panel_prompt:
		_panel_prompt.visible = false

func _iniciar_secuencia_final() -> void:
	if _secuencia_iniciada:
		return
	_secuencia_iniciada = true
	if _panel_prompt:
		_panel_prompt.visible = false
	if hud:
		hud.visible = false
	var ej := get_node_or_null("/root/EstadoJuego")
	if ej:
		ej.pausa_bloqueada = true
	if jug:
		jug.set_physics_process(false)
		jug.set_process_unhandled_input(false)
		if jug.audio_p:
			jug.audio_p.actualizar(false, 100.0, 100.0)

	var cam_cine := Camera3D.new()
	cam_cine.fov = 62.0
	add_child(cam_cine)
	if jug and jug.cam:
		cam_cine.global_transform = jug.cam.global_transform
	else:
		cam_cine.global_position = Vector3(0.0, 2.2, -88.0)
	cam_cine.current = true

	if _sfx_pulso:
		_sfx_pulso.pitch_scale = 0.78
		_sfx_pulso.volume_db = -2.0
		_sfx_pulso.play()

	var mj := get_node_or_null("/root/MusicaJuego")
	if mj:
		mj.reproducir("final", 3.2, -6.5)

	var tw_cam := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw_cam.tween_property(cam_cine, "global_position", Vector3(11.5, 9.5, -77.0), 11.5)
	tw_cam.tween_property(cam_cine, "fov", 54.0, 11.5)
	if sol:
		tw_cam.tween_property(sol, "light_energy", 0.45, 11.0)
		tw_cam.tween_property(sol, "light_color", Color(0.85, 0.44, 0.24), 11.0)
	if world_env and world_env.environment:
		tw_cam.tween_property(world_env.environment, "ambient_light_energy", 0.28, 11.0)
		tw_cam.tween_property(world_env.environment, "fog_light_color", Color(0.32, 0.20, 0.14), 11.0)

	var tw_look := create_tween()
	tw_look.tween_method(func(_v: float):
		if is_instance_valid(cam_cine):
			cam_cine.look_at(Vector3(0.0, 4.2, -96.0), Vector3.UP)
	, 0.0, 1.0, 11.5)

	if luz_torre:
		var tw_luz := create_tween()
		tw_luz.tween_property(luz_torre, "light_energy", 12.0, 0.7).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		tw_luz.tween_interval(3.0)
		tw_luz.tween_property(luz_torre, "light_energy", 0.2, 5.5).set_trans(Tween.TRANS_SINE)

	if haz_baliza:
		var mat := haz_baliza.get_active_material(0) as StandardMaterial3D
		if mat:
			var tw_haz := create_tween()
			tw_haz.tween_property(mat, "albedo_color:a", 0.72, 0.6)
			tw_haz.tween_interval(3.0)
			tw_haz.tween_property(mat, "albedo_color:a", 0.0, 5.2)

	_mostrar_subtitulo("BALIZA DE BARRIDO PLANETARIO", "Enviando senal de identificacion en todas las bandas abiertas...", 3.4)
	await get_tree().create_timer(3.7).timeout
	if not is_inside_tree():
		return

	var linea_segunda := "Barrido completado. Ninguna respuesta desde la superficie ni desde orbita."
	if _leidos >= 3:
		linea_segunda = "Las ruinas y la nave arca confirman el barrido: no queda poblacion humana en la Tierra."
	_mostrar_subtitulo("RESULTADO DEL BARRIDO", linea_segunda, 4.0)
	await get_tree().create_timer(4.3).timeout
	if not is_inside_tree():
		return

	_mostrar_subtitulo("COREBREAKER", "Protocolo de combate desactivado. Fin de la transmision.", 3.4)
	await get_tree().create_timer(3.6).timeout
	if not is_inside_tree():
		return

	if _panel_sub:
		if _tw_sub and _tw_sub.is_valid():
			_tw_sub.kill()
		if _tw_oculta and _tw_oculta.is_valid():
			_tw_oculta.kill()
		_tw_oculta = create_tween()
		_tw_oculta.tween_property(_panel_sub, "modulate:a", 0.0, 0.6)
	if _sfx_viento:
		if _tw_viento and _tw_viento.is_valid():
			_tw_viento.kill()
		_tw_viento = create_tween()
		_tw_viento.tween_property(_sfx_viento, "volume_db", -36.0, 2.0)

	add_child(CreditosFinalScript.new())

func _mostrar_subtitulo(etiqueta: String, texto: String, duracion: float) -> void:
	if not _panel_sub:
		return
	if _tw_sub and _tw_sub.is_valid():
		_tw_sub.kill()
	if _tw_oculta and _tw_oculta.is_valid():
		_tw_oculta.kill()
	_lbl_etiqueta.text = etiqueta
	_lbl_linea.text = texto
	_panel_sub.visible = true
	_panel_sub.modulate.a = 0.0
	_tw_sub = create_tween()
	_tw_sub.tween_property(_panel_sub, "modulate:a", 1.0, 0.35).set_trans(Tween.TRANS_SINE)
	if duracion > 0.0:
		_tw_oculta = create_tween()
		_tw_oculta.tween_interval(duracion)
		_tw_oculta.tween_property(_panel_sub, "modulate:a", 0.0, 0.55).set_trans(Tween.TRANS_SINE)

func _construir_ui_narrativa() -> void:
	_capa_ui = CanvasLayer.new()
	_capa_ui.layer = 4
	add_child(_capa_ui)

	_panel_prompt = PanelContainer.new()
	_panel_prompt.add_theme_stylebox_override("panel", EstiloUI.crear_panel_solido(EstiloUI.PLACA, EstiloUI.ACENTO, 4, EstiloUI.ACENTO, 18, 10))
	_panel_prompt.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_panel_prompt.offset_left = -210.0
	_panel_prompt.offset_right = 210.0
	_panel_prompt.offset_top = -176.0
	_panel_prompt.offset_bottom = -132.0
	_panel_prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel_prompt.visible = false
	_capa_ui.add_child(_panel_prompt)

	_lbl_prompt = Label.new()
	_lbl_prompt.text = "[E] ACTIVAR BALIZA DE BARRIDO"
	_lbl_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_prompt.add_theme_font_override("font", EstiloUI.fuente_titulo())
	_lbl_prompt.add_theme_font_size_override("font_size", 15)
	_lbl_prompt.add_theme_color_override("font_color", EstiloUI.ACENTO)
	_panel_prompt.add_child(_lbl_prompt)

	_panel_sub = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.047, 0.051, 0.055, 0.90)
	sb.border_color = EstiloUI.ACENTO
	sb.border_width_top = 2
	sb.content_margin_left = 26.0
	sb.content_margin_right = 26.0
	sb.content_margin_top = 14.0
	sb.content_margin_bottom = 16.0
	_panel_sub.add_theme_stylebox_override("panel", sb)
	_panel_sub.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_panel_sub.offset_left = -380.0
	_panel_sub.offset_right = 380.0
	_panel_sub.offset_top = -124.0
	_panel_sub.offset_bottom = -28.0
	_panel_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel_sub.visible = false
	_capa_ui.add_child(_panel_sub)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel_sub.add_child(vbox)

	_lbl_etiqueta = Label.new()
	_lbl_etiqueta.add_theme_font_override("font", EstiloUI.fuente_titulo())
	_lbl_etiqueta.add_theme_font_size_override("font_size", 12)
	_lbl_etiqueta.add_theme_color_override("font_color", EstiloUI.ACENTO)
	vbox.add_child(_lbl_etiqueta)

	_lbl_linea = Label.new()
	_lbl_linea.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_linea.add_theme_font_override("font", EstiloUI.fuente_cuerpo())
	_lbl_linea.add_theme_font_size_override("font_size", 15)
	_lbl_linea.add_theme_color_override("font_color", EstiloUI.TEXTO)
	vbox.add_child(_lbl_linea)

func _construir_audio_ambiental() -> void:
	var rate := 16000
	var dur := 3.2
	var n := int(rate * dur)
	var bytes_v := PackedByteArray()
	bytes_v.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 407
	var filt := 0.0
	for i in range(n):
		var t := float(i) / float(n)
		var rafaga := 0.55 + 0.45 * sin(t * TAU)
		var white := rng.randf_range(-1.0, 1.0)
		filt = filt * 0.94 + white * 0.06
		var val := filt * rafaga * 160.0
		bytes_v[i] = int(clampf(val, -127.0, 127.0)) & 0xFF
	var wav_v := AudioStreamWAV.new()
	wav_v.format = AudioStreamWAV.FORMAT_8_BITS
	wav_v.mix_rate = rate
	wav_v.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav_v.loop_end = n
	wav_v.data = bytes_v
	_sfx_viento = AudioStreamPlayer.new()
	_sfx_viento.stream = wav_v
	_sfx_viento.volume_db = -18.5
	add_child(_sfx_viento)
	_sfx_viento.play()

	var np := 11000
	var bytes_p := PackedByteArray()
	bytes_p.resize(np)
	for i in range(np):
		var ts := float(i) / 22050.0
		var freq := 440.0 if ts < 0.22 else 330.0
		var env := exp(-ts * 4.5)
		var s := sin(ts * TAU * freq) * env * 72.0
		bytes_p[i] = int(clampf(s, -127.0, 127.0)) & 0xFF
	var wav_p := AudioStreamWAV.new()
	wav_p.format = AudioStreamWAV.FORMAT_8_BITS
	wav_p.mix_rate = 22050
	wav_p.data = bytes_p
	_sfx_pulso = AudioStreamPlayer3D.new()
	_sfx_pulso.stream = wav_p
	_sfx_pulso.unit_size = 18.0
	_sfx_pulso.max_distance = 130.0
	_sfx_pulso.volume_db = -6.0
	_sfx_pulso.position = Vector3(0.0, 4.5, -96.0)
	add_child(_sfx_pulso)

	var nr := 4400
	var bytes_r := PackedByteArray()
	bytes_r.resize(nr)
	for i in range(nr):
		var ts := float(i) / 22050.0
		var s := sin(ts * TAU * (520.0 + ts * 240.0)) * exp(-ts * 12.0) * 65.0
		bytes_r[i] = int(clampf(s, -127.0, 127.0)) & 0xFF
	var wav_r := AudioStreamWAV.new()
	wav_r.format = AudioStreamWAV.FORMAT_8_BITS
	wav_r.mix_rate = 22050
	wav_r.data = bytes_r
	_sfx_registro = AudioStreamPlayer.new()
	_sfx_registro.stream = wav_r
	_sfx_registro.volume_db = -10.0
	add_child(_sfx_registro)
