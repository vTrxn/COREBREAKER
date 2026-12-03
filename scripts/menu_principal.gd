class_name MenuPrincipal
extends Node3D

const SECTORES: Array[Dictionary] = [
	{"codigo": "01", "nombre": "SECTOR REACTOR", "desc": "Hordas iniciales y tunel de extraccion.", "escena": "res://Mundo.tscn"},
	{"codigo": "02", "nombre": "CORREDOR DE ENFRIAMIENTO", "desc": "Valvulas de vapor, foso criogenico y defensa del nucleo.", "escena": "res://CoolingCorridor.tscn"},
	{"codigo": "03", "nombre": "CAMARA TARTARUS", "desc": "Combate directo contra Custodio Alpha.", "escena": "res://CustodioArena.tscn"},
	{"codigo": "00", "nombre": "SUPERFICIE TERRESTRE", "desc": "Epilogo en el desierto exterior.", "escena": "res://DesiertoTierra.tscn"},
]

const CONTROLES_MENU: Array = [
	["WASD", "Moverse a velocidad constante"],
	["ESPACIO", "Saltar"],
	["SHIFT", "Dash direccional con freno firme al caer"],
	["CTRL", "Deslizarse y salto extendido con Espacio"],
	["CLIC IZQ", "Disparo primario"],
	["CLIC DER", "Disparo secundario (perforante / doble descarga)"],
	["1 / 2 / Q", "Alternar entre pistola y escopeta"],
	["R", "Recargar (mas rapido con combo alto)"],
	["F", "Parry y desvio de proyectiles"],
	["V", "Corte de espada (absorbe vida al eliminar)"],
	["E", "Interactuar con balizas"],
	["ESC", "Abrir menu de pausa"],
]

@onready var cam: Camera3D = $Escenario3D/Camera3D
@onready var luz_fondo: OmniLight3D = $Escenario3D/LuzAmbar
@onready var musica: AudioStreamPlayer = $MusicaMenu

@onready var panel_izq: PanelContainer = $UI/HBoxRoot/PanelIzq
@onready var lbl_titulo: Label = $UI/HBoxRoot/PanelIzq/VBoxMenu/LabelTitulo
@onready var lbl_sub: Label = $UI/HBoxRoot/PanelIzq/VBoxMenu/LabelSub
@onready var lbl_pie: Label = $UI/HBoxRoot/PanelIzq/VBoxMenu/LabelPie
@onready var btn_jugar: Button = $UI/HBoxRoot/PanelIzq/VBoxMenu/BtnJugar
@onready var btn_sectores: Button = $UI/HBoxRoot/PanelIzq/VBoxMenu/BtnSectores
@onready var btn_controles: Button = $UI/HBoxRoot/PanelIzq/VBoxMenu/BtnControles
@onready var btn_ajustes: Button = $UI/HBoxRoot/PanelIzq/VBoxMenu/BtnAjustes
@onready var btn_salir: Button = $UI/HBoxRoot/PanelIzq/VBoxMenu/BtnSalir

@onready var panel_der: PanelContainer = $UI/HBoxRoot/AreaDerecha/PanelDetalle
@onready var lbl_det_tit: Label = $UI/HBoxRoot/AreaDerecha/PanelDetalle/VBoxDet/HBoxHead/LabelDetTitulo
@onready var btn_cerrar_det: Button = $UI/HBoxRoot/AreaDerecha/PanelDetalle/VBoxDet/HBoxHead/BtnCerrar
@onready var cont_det: VBoxContainer = $UI/HBoxRoot/AreaDerecha/PanelDetalle/VBoxDet/Contenido

var _panel_actual: String = ""
var _t: float = 0.0
var _cam_base: Vector3 = Vector3.ZERO

func _ready() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var ej := get_node_or_null("/root/EstadoJuego")
	if ej:
		ej.resetear_tiempo()
		ej.pausa_bloqueada = true
		ej.contar_tiempo = false
	if cam:
		_cam_base = cam.position
	if musica:
		musica.finished.connect(musica.play)
		musica.play()

	_aplicar_estilo()
	panel_der.visible = false

	btn_jugar.pressed.connect(_on_jugar)
	btn_sectores.pressed.connect(_abrir_panel.bind("sectores"))
	btn_controles.pressed.connect(_abrir_panel.bind("controles"))
	btn_ajustes.pressed.connect(_abrir_panel.bind("ajustes"))
	btn_salir.pressed.connect(func(): get_tree().quit())
	btn_cerrar_det.pressed.connect(_cerrar_panel)
	btn_jugar.grab_focus()

func _process(delta: float) -> void:
	_t += delta
	if cam:
		cam.position.x = _cam_base.x + sin(_t * 0.28) * 0.65
		cam.position.y = _cam_base.y + cos(_t * 0.21) * 0.18
		cam.look_at(Vector3(0.4, 2.3, -6.5), Vector3.UP)
	if luz_fondo:
		luz_fondo.light_energy = 5.4 + sin(_t * 1.9) * 0.45

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not _panel_actual.is_empty():
		_cerrar_panel()
		get_viewport().set_input_as_handled()

func _aplicar_estilo() -> void:
	var f_tit := EstiloUI.fuente_titulo()
	var f_cue := EstiloUI.fuente_cuerpo()

	var sb_izq := StyleBoxFlat.new()
	sb_izq.bg_color = EstiloUI.PLACA
	sb_izq.border_color = EstiloUI.BORDE
	sb_izq.border_width_right = 2
	sb_izq.content_margin_left = 36.0
	sb_izq.content_margin_right = 32.0
	sb_izq.content_margin_top = 42.0
	sb_izq.content_margin_bottom = 28.0
	panel_izq.add_theme_stylebox_override("panel", sb_izq)

	panel_der.add_theme_stylebox_override("panel", EstiloUI.crear_panel_solido(EstiloUI.PLACA, EstiloUI.BORDE, 4, EstiloUI.ACENTO, 28, 24))

	lbl_titulo.add_theme_font_override("font", f_tit)
	lbl_titulo.add_theme_font_size_override("font_size", 46)
	lbl_titulo.add_theme_color_override("font_color", EstiloUI.TEXTO)

	lbl_sub.add_theme_font_override("font", f_cue)
	lbl_sub.add_theme_font_size_override("font_size", 14)
	lbl_sub.add_theme_color_override("font_color", EstiloUI.TEXTO_SEC)

	lbl_pie.add_theme_font_override("font", f_cue)
	lbl_pie.add_theme_font_size_override("font_size", 12)
	lbl_pie.add_theme_color_override("font_color", EstiloUI.TEXTO_SEC)

	lbl_det_tit.add_theme_font_override("font", f_tit)
	lbl_det_tit.add_theme_font_size_override("font_size", 22)
	lbl_det_tit.add_theme_color_override("font_color", EstiloUI.ACENTO)

	EstiloUI.estilizar_boton(btn_jugar, true, false)
	EstiloUI.estilizar_boton(btn_sectores, false, false)
	EstiloUI.estilizar_boton(btn_controles, false, false)
	EstiloUI.estilizar_boton(btn_ajustes, false, false)
	EstiloUI.estilizar_boton(btn_salir, false, true)
	EstiloUI.estilizar_boton(btn_cerrar_det, false, false)
	btn_cerrar_det.custom_minimum_size = Vector2(90.0, 36.0)

func _on_jugar() -> void:
	var ej := get_node_or_null("/root/EstadoJuego")
	if ej:
		ej.iniciar_nueva_partida()
	_ir_a_escena("res://Mundo.tscn", "SECTOR 01: REACTOR", "Atraviesa el complejo hasta el nucleo")

func _ir_a_escena(ruta: String, titulo: String, sub: String) -> void:
	var ej := get_node_or_null("/root/EstadoJuego")
	if ej:
		ej.pausa_bloqueada = false
	var tn := get_node_or_null("/root/TransicionNivel")
	if tn and tn.has_method("viajar_a"):
		tn.viajar_a(ruta, titulo, sub)
	else:
		get_tree().change_scene_to_file(ruta)

func _abrir_panel(cual: String) -> void:
	if _panel_actual == cual:
		_cerrar_panel()
		return
	_panel_actual = cual
	for ch in cont_det.get_children():
		ch.queue_free()

	if cual == "sectores":
		lbl_det_tit.text = "SELECCIONAR SECTOR"
		_poblar_sectores()
	elif cual == "controles":
		lbl_det_tit.text = "CONTROLES"
		_poblar_controles()
	elif cual == "ajustes":
		lbl_det_tit.text = "AJUSTES"
		_poblar_ajustes()

	panel_der.visible = true

func _cerrar_panel() -> void:
	_panel_actual = ""
	panel_der.visible = false
	btn_jugar.grab_focus()

func _poblar_sectores() -> void:
	var f_cue := EstiloUI.fuente_cuerpo()
	var primer_btn: Button = null
	for sec in SECTORES:
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 4)
		var btn := Button.new()
		btn.text = "%s  %s" % [sec["codigo"], sec["nombre"]]
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		EstiloUI.estilizar_boton(btn, false, false)
		btn.pressed.connect(func():
			var ej := get_node_or_null("/root/EstadoJuego")
			if ej:
				if sec["escena"] == "res://Mundo.tscn":
					ej.iniciar_nueva_partida()
				else:
					ej.partida_iniciada = false
					ej.cargas_espada = 1 if sec["escena"] == "res://CustodioArena.tscn" else 0
					ej.progreso_espada = 0.0
					ej.contar_tiempo = false
			_ir_a_escena(sec["escena"], "SECTOR %s: %s" % [sec["codigo"], sec["nombre"]], sec["desc"])
		)
		var desc := Label.new()
		desc.text = sec["desc"]
		desc.add_theme_font_override("font", f_cue)
		desc.add_theme_font_size_override("font_size", 12)
		desc.add_theme_color_override("font_color", EstiloUI.TEXTO_SEC)
		box.add_child(btn)
		box.add_child(desc)
		cont_det.add_child(box)
		if not primer_btn:
			primer_btn = btn
	if primer_btn:
		primer_btn.grab_focus()

func _poblar_controles() -> void:
	var f_dat := EstiloUI.fuente_datos()
	var f_cue := EstiloUI.fuente_cuerpo()
	for par in CONTROLES_MENU:
		var fila := HBoxContainer.new()
		fila.add_theme_constant_override("separation", 14)
		var k := Label.new()
		k.text = par[0]
		k.custom_minimum_size = Vector2(94.0, 0.0)
		k.add_theme_font_override("font", f_dat)
		k.add_theme_font_size_override("font_size", 13)
		k.add_theme_color_override("font_color", EstiloUI.ACENTO)
		var d := Label.new()
		d.text = par[1]
		d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		d.add_theme_font_override("font", f_cue)
		d.add_theme_font_size_override("font_size", 13)
		d.add_theme_color_override("font_color", EstiloUI.TEXTO)
		fila.add_child(k)
		fila.add_child(d)
		cont_det.add_child(fila)

func _poblar_ajustes() -> void:
	var ej := get_node_or_null("/root/EstadoJuego")
	var vol_act: float = ej.volumen_master if ej else 1.0
	var sens_act: float = ej.sensibilidad_mouse if ej else 0.002
	var f_cue := EstiloUI.fuente_cuerpo()

	var lbl_v := Label.new()
	lbl_v.text = "Volumen general: %d%%" % int(roundf(vol_act * 100.0))
	lbl_v.add_theme_font_override("font", f_cue)
	lbl_v.add_theme_font_size_override("font_size", 14)
	lbl_v.add_theme_color_override("font_color", EstiloUI.TEXTO)
	var sl_v := HSlider.new()
	sl_v.min_value = 0.0
	sl_v.max_value = 1.0
	sl_v.step = 0.01
	sl_v.value = vol_act
	sl_v.custom_minimum_size = Vector2(0, 26)
	EstiloUI.estilizar_slider(sl_v)
	sl_v.value_changed.connect(func(v: float):
		lbl_v.text = "Volumen general: %d%%" % int(roundf(v * 100.0))
		if ej:
			ej.set_volumen_master(v)
	)
	cont_det.add_child(lbl_v)
	cont_det.add_child(sl_v)

	var sep := Control.new()
	sep.custom_minimum_size = Vector2(0, 10)
	cont_det.add_child(sep)

	var lbl_s := Label.new()
	lbl_s.text = "Sensibilidad del mouse: %.2fx" % (sens_act / 0.002)
	lbl_s.add_theme_font_override("font", f_cue)
	lbl_s.add_theme_font_size_override("font_size", 14)
	lbl_s.add_theme_color_override("font_color", EstiloUI.TEXTO)
	var sl_s := HSlider.new()
	sl_s.min_value = 0.0005
	sl_s.max_value = 0.0055
	sl_s.step = 0.0001
	sl_s.value = sens_act
	sl_s.custom_minimum_size = Vector2(0, 26)
	EstiloUI.estilizar_slider(sl_s)
	sl_s.value_changed.connect(func(v: float):
		lbl_s.text = "Sensibilidad del mouse: %.2fx" % (v / 0.002)
		if ej:
			ej.set_sensibilidad_mouse(v)
	)
	cont_det.add_child(lbl_s)
	cont_det.add_child(sl_s)
	sl_v.grab_focus()
