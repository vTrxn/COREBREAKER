extends CanvasLayer

const BLOQUES: Array = [
	["DESARROLLO Y DISENO", "Robinson David Aranda (vTrxn)\nDaniel Alfonso"],
	["PRODUCCION", "N.P.I."],
	["MOTOR Y MODELADO", "Godot Engine\nBlender"],
]

var _tw_scroll: Tween = null
var _box: VBoxContainer
var _acciones: HBoxContainer
var _btn_menu: Button
var _btn_salir: Button
var _lbl_saltar: Label
var _y_fin: float = 96.0
var _terminado: bool = false

func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	var ej := get_node_or_null("/root/EstadoJuego")
	if ej:
		ej.pausa_bloqueada = true
		ej.contar_tiempo = false

	var fondo := ColorRect.new()
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fondo.color = Color(EstiloUI.FONDO.r, EstiloUI.FONDO.g, EstiloUI.FONDO.b, 0.0)
	add_child(fondo)

	_box = VBoxContainer.new()
	_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_box.add_theme_constant_override("separation", 14)
	_box.custom_minimum_size = Vector2(560, 0)
	_box.modulate.a = 0.0
	add_child(_box)

	_agregar_lbl("COREBREAKER", 44, EstiloUI.TEXTO, true)
	_agregar_lbl("SECTOR 00: SUPERFICIE TERRESTRE", 13, EstiloUI.ACENTO, true)

	var div1 := ColorRect.new()
	div1.custom_minimum_size = Vector2(220, 2)
	div1.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	div1.color = EstiloUI.ACENTO
	_box.add_child(div1)

	if ej and ej.partida_iniciada:
		_agregar_resumen_real(ej)

	for b in BLOQUES:
		_agregar_lbl(b[0], 12, EstiloUI.ACENTO, true)
		_agregar_lbl(b[1], 16, EstiloUI.TEXTO, false)

	var esp := Control.new()
	esp.custom_minimum_size = Vector2(0, 12)
	_box.add_child(esp)

	_acciones = HBoxContainer.new()
	_acciones.alignment = BoxContainer.ALIGNMENT_CENTER
	_acciones.add_theme_constant_override("separation", 14)
	_acciones.modulate.a = 0.0
	_box.add_child(_acciones)

	_btn_menu = Button.new()
	_btn_menu.text = "VOLVER AL MENU"
	_btn_menu.custom_minimum_size = Vector2(200, 44)
	_btn_menu.disabled = true
	EstiloUI.estilizar_boton(_btn_menu, true, false, EstiloUI.SONIDO_CLICK)
	_btn_menu.pressed.connect(_on_volver_menu)
	_acciones.add_child(_btn_menu)

	_btn_salir = Button.new()
	_btn_salir.text = "SALIR"
	_btn_salir.custom_minimum_size = Vector2(150, 44)
	_btn_salir.disabled = true
	EstiloUI.estilizar_boton(_btn_salir, false, true, EstiloUI.SONIDO_BACK)
	_btn_salir.pressed.connect(_on_salir)
	_acciones.add_child(_btn_salir)

	_lbl_saltar = Label.new()
	_lbl_saltar.text = "CLIC O [ENTER] PARA SALTAR"
	_lbl_saltar.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_lbl_saltar.offset_left = -260.0
	_lbl_saltar.offset_right = -24.0
	_lbl_saltar.offset_top = -36.0
	_lbl_saltar.offset_bottom = -14.0
	_lbl_saltar.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_lbl_saltar.add_theme_font_override("font", EstiloUI.fuente_datos())
	_lbl_saltar.add_theme_font_size_override("font_size", 11)
	_lbl_saltar.add_theme_color_override("font_color", EstiloUI.TEXTO_SEC)
	_lbl_saltar.modulate.a = 0.0
	_lbl_saltar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_lbl_saltar)

	await get_tree().process_frame
	var vp := get_viewport().get_visible_rect().size
	_box.size = _box.get_combined_minimum_size()
	_box.position = Vector2((vp.x - _box.size.x) * 0.5, vp.y + 36.0)
	_y_fin = maxf(32.0, (vp.y - _box.size.y) * 0.5)

	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var tw := create_tween()
	tw.tween_property(fondo, "color:a", 1.0, 1.4).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(_iniciar_scroll)

func _agregar_resumen_real(ej: Node) -> void:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", EstiloUI.crear_panel_solido(EstiloUI.PLACA, EstiloUI.BORDE, 3, EstiloUI.ACENTO, 22, 14))
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	panel.custom_minimum_size = Vector2(460, 0)
	_box.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	panel.add_child(vb)

	var tit := Label.new()
	tit.text = "REGISTRO DE OPERACION"
	tit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tit.add_theme_font_override("font", EstiloUI.fuente_titulo())
	tit.add_theme_font_size_override("font_size", 12)
	tit.add_theme_color_override("font_color", EstiloUI.ACENTO)
	vb.add_child(tit)

	var mins := int(ej.tiempo_partida) / 60
	var segs := int(ej.tiempo_partida) % 60
	var fila := HBoxContainer.new()
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	fila.add_theme_constant_override("separation", 34)
	vb.add_child(fila)

	_agregar_dato(fila, "TIEMPO", "%02d:%02d" % [mins, segs])
	_agregar_dato(fila, "BAJAS", str(ej.bajas_totales))
	_agregar_dato(fila, "PARRIES", str(ej.parries_totales))

func _agregar_dato(parent: Node, etiq: String, valor: String) -> void:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 2)
	var lv := Label.new()
	lv.text = valor
	lv.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lv.add_theme_font_override("font", EstiloUI.fuente_datos())
	lv.add_theme_font_size_override("font_size", 24)
	lv.add_theme_color_override("font_color", EstiloUI.TEXTO)
	var le := Label.new()
	le.text = etiq
	le.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	le.add_theme_font_override("font", EstiloUI.fuente_titulo())
	le.add_theme_font_size_override("font_size", 11)
	le.add_theme_color_override("font_color", EstiloUI.TEXTO_SEC)
	vb.add_child(lv)
	vb.add_child(le)
	parent.add_child(vb)

func _iniciar_scroll() -> void:
	_box.modulate.a = 1.0
	if _lbl_saltar:
		var tw_hint := create_tween()
		tw_hint.tween_property(_lbl_saltar, "modulate:a", 0.72, 0.45)
	_tw_scroll = create_tween()
	_tw_scroll.tween_property(_box, "position:y", _y_fin, 7.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tw_scroll.tween_callback(_al_finalizar)

func _al_finalizar() -> void:
	if _terminado:
		return
	_terminado = true
	_btn_menu.disabled = false
	_btn_salir.disabled = false
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_acciones, "modulate:a", 1.0, 0.5)
	if _lbl_saltar:
		tw.tween_property(_lbl_saltar, "modulate:a", 0.0, 0.25)
	EstiloUI.enfocar_sin_sonido(_btn_menu)

func _on_salir() -> void:
	var ej := get_node_or_null("/root/EstadoJuego")
	if ej and ej.has_method("salir_del_juego"):
		ej.salir_del_juego()
	else:
		get_tree().quit()

func _on_volver_menu() -> void:
	var tn := get_node_or_null("/root/TransicionNivel")
	if tn and tn.has_method("esta_ocupado") and tn.esta_ocupado():
		return
	_btn_menu.disabled = true
	_btn_salir.disabled = true
	if tn and tn.has_method("viajar_a"):
		tn.viajar_a("res://MenuPrincipal.tscn", "COREBREAKER", "")
	else:
		get_tree().change_scene_to_file("res://MenuPrincipal.tscn")

func _unhandled_input(event: InputEvent) -> void:
	if _terminado or not _tw_scroll or not _tw_scroll.is_valid():
		return
	if event.is_action_pressed("ui_accept") or (event is InputEventMouseButton and event.pressed):
		get_viewport().set_input_as_handled()
		_tw_scroll.kill()
		_box.position.y = _y_fin
		_al_finalizar()

func _agregar_lbl(txt: String, sz: int, col: Color, es_titulo: bool) -> void:
	var l := Label.new()
	l.text = txt
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", EstiloUI.fuente_titulo() if es_titulo else EstiloUI.fuente_cuerpo())
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	_box.add_child(l)
