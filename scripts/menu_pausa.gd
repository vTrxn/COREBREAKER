class_name MenuPausa
extends CanvasLayer

const CONTROLES_LISTA: Array = [
	["WASD", "Moverse"],
	["ESPACIO", "Saltar"],
	["SHIFT", "Dash direccional"],
	["CTRL", "Deslizarse"],
	["CLIC IZQ", "Disparo primario"],
	["CLIC DER", "Disparo secundario"],
	["1 / 2 / Q", "Cambiar arma"],
	["R", "Recargar"],
	["F", "Parry / desviar"],
	["V", "Corte de espada"],
]

@onready var control_raiz: Control = $ControlRaiz
@onready var panel_cont: PanelContainer = $ControlRaiz/CenterContainer/PanelContenedor
@onready var lbl_titulo: Label = find_child("LabelTitulo") as Label
@onready var lbl_sub: Label = find_child("LabelSub") as Label
@onready var lbl_sec_aj: Label = find_child("LabelSeccionAjustes") as Label
@onready var lbl_sec_ct: Label = find_child("LabelSeccionControles") as Label
@onready var slider_vol: HSlider = find_child("SliderVolumen") as HSlider
@onready var label_vol: Label = find_child("LabelVolumen") as Label
@onready var slider_mus: HSlider = find_child("SliderVolMusica") as HSlider
@onready var label_mus: Label = find_child("LabelVolMusica") as Label
@onready var slider_sens: HSlider = find_child("SliderSens") as HSlider
@onready var label_sens: Label = find_child("LabelSens") as Label
@onready var grid_controles: GridContainer = find_child("GridControles") as GridContainer
@onready var btn_reanudar: Button = find_child("BotonReanudar") as Button
@onready var btn_reiniciar: Button = find_child("BotonReiniciar") as Button
@onready var btn_menu: Button = find_child("BotonMenu") as Button
@onready var btn_salir: Button = find_child("BotonSalir") as Button
@onready var btn_calidad: Button = find_child("BotonCalidad") as Button
@onready var btn_vsync: Button = find_child("BotonVsync") as Button
@onready var btn_limite_fps: Button = find_child("BotonLimiteFPS") as Button
@onready var btn_fps: Button = find_child("BotonFPS") as Button

const CICLOS_FPS: Array[int] = [0, 60, 120]

var bus_idx: int = 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	bus_idx = AudioServer.get_bus_index("Master")
	if control_raiz:
		control_raiz.visible = false
	_aplicar_estilo()
	_llenar_controles()

	if btn_reanudar:
		btn_reanudar.pressed.connect(_on_reanudar)
	if btn_reiniciar:
		btn_reiniciar.pressed.connect(_on_reiniciar)
	if btn_menu:
		btn_menu.pressed.connect(_on_menu)
	if btn_salir:
		btn_salir.pressed.connect(_on_salir)
	if btn_calidad:
		btn_calidad.pressed.connect(_on_ciclar_calidad)
	if btn_vsync:
		btn_vsync.pressed.connect(_on_toggle_vsync)
	if btn_limite_fps:
		btn_limite_fps.pressed.connect(_on_ciclar_limite_fps)
	if btn_fps:
		btn_fps.pressed.connect(_on_toggle_fps)
	_refrescar_botones_graficos()

	var ej := get_node_or_null("/root/EstadoJuego")
	if slider_vol:
		slider_vol.value_changed.connect(_on_volumen_cambiado)
		var lin_act: float = ej.volumen_master if ej else 1.0
		slider_vol.set_value_no_signal(lin_act)
		_actualizar_texto_volumen(lin_act)

	if slider_mus:
		slider_mus.value_changed.connect(_on_musica_cambiada)
		var mus_act: float = ej.volumen_musica if ej else 1.0
		slider_mus.set_value_no_signal(mus_act)
		_actualizar_texto_musica(mus_act)

	if slider_sens:
		slider_sens.value_changed.connect(_on_sens_cambiada)
		var sens_act: float = ej.sensibilidad_mouse if ej else 0.002
		slider_sens.set_value_no_signal(sens_act)
		_actualizar_texto_sens(sens_act)

func _aplicar_estilo() -> void:
	var f_tit := EstiloUI.fuente_titulo()
	var f_cue := EstiloUI.fuente_cuerpo()

	if panel_cont:
		panel_cont.add_theme_stylebox_override("panel", EstiloUI.crear_panel_solido(EstiloUI.PLACA, EstiloUI.BORDE, 4, EstiloUI.ACENTO, 28, 24))
	if lbl_titulo:
		lbl_titulo.add_theme_font_override("font", f_tit)
		lbl_titulo.add_theme_font_size_override("font_size", 30)
		lbl_titulo.add_theme_color_override("font_color", EstiloUI.TEXTO)
	if lbl_sub:
		lbl_sub.add_theme_font_override("font", f_cue)
		lbl_sub.add_theme_font_size_override("font_size", 13)
		lbl_sub.add_theme_color_override("font_color", EstiloUI.TEXTO_SEC)

	for sec: Label in [lbl_sec_aj, lbl_sec_ct]:
		if sec:
			sec.add_theme_font_override("font", f_tit)
			sec.add_theme_font_size_override("font_size", 13)
			sec.add_theme_color_override("font_color", EstiloUI.ACENTO)

	for lbl: Label in [label_vol, label_mus, label_sens]:
		if lbl:
			lbl.add_theme_font_override("font", f_cue)
			lbl.add_theme_font_size_override("font_size", 13)
			lbl.add_theme_color_override("font_color", EstiloUI.TEXTO)

	EstiloUI.estilizar_boton(btn_reanudar, true, false, EstiloUI.SONIDO_CLICK)
	EstiloUI.estilizar_boton(btn_reiniciar, false, false, EstiloUI.SONIDO_CLICK)
	EstiloUI.estilizar_boton(btn_menu, false, false, EstiloUI.SONIDO_BACK)
	EstiloUI.estilizar_boton(btn_salir, false, true, EstiloUI.SONIDO_BACK)
	EstiloUI.estilizar_boton(btn_calidad, false, false)
	EstiloUI.estilizar_boton(btn_vsync, false, false)
	EstiloUI.estilizar_boton(btn_limite_fps, false, false)
	EstiloUI.estilizar_boton(btn_fps, false, false)
	for b: Button in [btn_calidad, btn_vsync, btn_limite_fps, btn_fps]:
		if b:
			b.add_theme_font_size_override("font_size", 13)
			b.custom_minimum_size.y = 38.0
	EstiloUI.estilizar_slider(slider_vol)
	EstiloUI.estilizar_slider(slider_mus)
	EstiloUI.estilizar_slider(slider_sens)

func _llenar_controles() -> void:
	if not grid_controles:
		return
	for ch in grid_controles.get_children():
		ch.queue_free()
	var f_dat := EstiloUI.fuente_datos()
	var f_cue := EstiloUI.fuente_cuerpo()
	for par in CONTROLES_LISTA:
		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 8)
		var l_key := Label.new()
		l_key.text = par[0]
		l_key.custom_minimum_size = Vector2(74.0, 0.0)
		l_key.add_theme_font_override("font", f_dat)
		l_key.add_theme_font_size_override("font_size", 12)
		l_key.add_theme_color_override("font_color", EstiloUI.TEXTO)
		var l_desc := Label.new()
		l_desc.text = par[1]
		l_desc.add_theme_font_override("font", f_cue)
		l_desc.add_theme_font_size_override("font_size", 12)
		l_desc.add_theme_color_override("font_color", EstiloUI.TEXTO_SEC)
		hbox.add_child(l_key)
		hbox.add_child(l_desc)
		grid_controles.add_child(hbox)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if _pausa_permitida():
			alternar_pausa()
			get_viewport().set_input_as_handled()

func _pausa_permitida() -> bool:
	var tn := get_node_or_null("/root/TransicionNivel")
	if tn and tn.has_method("esta_ocupado") and tn.esta_ocupado():
		return false
	var ej := get_node_or_null("/root/EstadoJuego")
	if ej and (ej.intro_activa or ej.pausa_bloqueada):
		return false
	var jug := get_tree().get_first_node_in_group("jugador")
	if jug and "muerto" in jug and jug.muerto:
		return false
	return true

func alternar_pausa() -> void:
	var nueva_pausa := not get_tree().paused
	get_tree().paused = nueva_pausa
	if control_raiz:
		control_raiz.visible = nueva_pausa
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if nueva_pausa else Input.MOUSE_MODE_CAPTURED
	var ej := get_node_or_null("/root/EstadoJuego")
	if nueva_pausa:
		if ej:
			if ej.has_method("reproducir_ui_click"):
				ej.reproducir_ui_click()
			if slider_vol:
				slider_vol.set_value_no_signal(ej.volumen_master)
				_actualizar_texto_volumen(ej.volumen_master)
			if slider_mus:
				slider_mus.set_value_no_signal(ej.volumen_musica)
				_actualizar_texto_musica(ej.volumen_musica)
			if slider_sens:
				slider_sens.set_value_no_signal(ej.sensibilidad_mouse)
				_actualizar_texto_sens(ej.sensibilidad_mouse)
			_refrescar_botones_graficos()
		if btn_reanudar:
			EstiloUI.enfocar_sin_sonido(btn_reanudar)
	elif ej and ej.has_method("reproducir_ui_back"):
		ej.reproducir_ui_back()

func _on_reanudar() -> void:
	get_tree().paused = false
	if control_raiz:
		control_raiz.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _on_reiniciar() -> void:
	var tn := get_node_or_null("/root/TransicionNivel")
	if tn and tn.has_method("esta_ocupado") and tn.esta_ocupado():
		return
	get_tree().paused = false
	var ej := get_node_or_null("/root/EstadoJuego")
	if ej:
		ej.restaurar_sector()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	get_tree().reload_current_scene()

func _on_menu() -> void:
	var tn := get_node_or_null("/root/TransicionNivel")
	if tn and tn.has_method("esta_ocupado") and tn.esta_ocupado():
		return
	if control_raiz:
		control_raiz.visible = false
	get_tree().paused = false
	var ej := get_node_or_null("/root/EstadoJuego")
	if ej:
		ej.resetear_tiempo()
		ej.contar_tiempo = false
		ej.limpiar_snapshot_sector()
	if tn and tn.has_method("viajar_a"):
		tn.viajar_a("res://MenuPrincipal.tscn", "COREBREAKER", "Volviendo al menu principal")
	else:
		get_tree().change_scene_to_file("res://MenuPrincipal.tscn")

func _on_salir() -> void:
	var ej := get_node_or_null("/root/EstadoJuego")
	if ej and ej.has_method("salir_del_juego"):
		ej.salir_del_juego()
	else:
		get_tree().quit()

func _on_volumen_cambiado(val: float) -> void:
	var ej := get_node_or_null("/root/EstadoJuego")
	if ej:
		ej.set_volumen_master(val)
	else:
		var silencio := val <= 0.001
		AudioServer.set_bus_mute(bus_idx, silencio)
		if not silencio:
			AudioServer.set_bus_volume_db(bus_idx, linear_to_db(val))
	_actualizar_texto_volumen(val)

func _on_musica_cambiada(val: float) -> void:
	var ej := get_node_or_null("/root/EstadoJuego")
	if ej:
		ej.set_volumen_musica(val)
	_actualizar_texto_musica(val)

func _on_sens_cambiada(val: float) -> void:
	var ej := get_node_or_null("/root/EstadoJuego")
	if ej:
		ej.set_sensibilidad_mouse(val)
	_actualizar_texto_sens(val)

func _actualizar_texto_volumen(val: float) -> void:
	if label_vol:
		label_vol.text = "Volumen general: %d%%" % int(roundf(val * 100.0))

func _actualizar_texto_musica(val: float) -> void:
	if label_mus:
		label_mus.text = "Volumen musica: %d%%" % int(roundf(val * 100.0))

func _actualizar_texto_sens(val: float) -> void:
	if label_sens:
		label_sens.text = "Sensibilidad del mouse: %.2fx" % (val / 0.002)

func _on_ciclar_calidad() -> void:
	var ej := get_node_or_null("/root/EstadoJuego")
	if ej:
		ej.set_calidad_grafica((ej.calidad_grafica + 1) % 3)
	_refrescar_botones_graficos()

func _on_toggle_vsync() -> void:
	var ej := get_node_or_null("/root/EstadoJuego")
	if ej:
		ej.set_vsync(not ej.vsync)
	_refrescar_botones_graficos()

func _on_ciclar_limite_fps() -> void:
	var ej := get_node_or_null("/root/EstadoJuego")
	if ej:
		var idx := CICLOS_FPS.find(ej.fps_limite)
		ej.set_fps_limite(CICLOS_FPS[(idx + 1) % CICLOS_FPS.size()])
	_refrescar_botones_graficos()

func _on_toggle_fps() -> void:
	var ej := get_node_or_null("/root/EstadoJuego")
	if ej:
		ej.set_mostrar_fps(not ej.mostrar_fps)
	_refrescar_botones_graficos()

func _refrescar_botones_graficos() -> void:
	var ej := get_node_or_null("/root/EstadoJuego")
	var cal := int(ej.calidad_grafica) if ej else 1
	var vs := bool(ej.vsync) if ej else true
	var lim := int(ej.fps_limite) if ej else 0
	var mfps := bool(ej.mostrar_fps) if ej else false
	if btn_calidad:
		btn_calidad.text = "CALIDAD: " + OptimizadorGraficos.NOMBRES_CALIDAD[clampi(cal, 0, 2)]
	if btn_vsync:
		btn_vsync.text = "VSYNC: " + ("SI" if vs else "NO")
	if btn_limite_fps:
		btn_limite_fps.text = "LIMITE FPS: " + ("LIBRE" if lim == 0 else str(lim))
	if btn_fps:
		btn_fps.text = "CONTADOR FPS: " + ("SI" if mfps else "NO")
