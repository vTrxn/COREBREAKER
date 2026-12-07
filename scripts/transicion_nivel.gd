extends CanvasLayer

var _ocupado: bool = false
var _abriendo: bool = false
var _bloqueador: ColorRect
var _top: ColorRect
var _bot: ColorRect
var _linea_top: ColorRect
var _linea_bot: ColorRect
var _box: VBoxContainer
var _lbl_tit: Label
var _lbl_sub: Label
var _sfx: AudioStreamPlayer

func _ready() -> void:
	layer = 128
	process_mode = Node.PROCESS_MODE_ALWAYS
	_bloqueador = _rect(Color(0.0, 0.0, 0.0, 0.0), Vector2.ZERO, Vector2.ONE)
	_top = _rect(EstiloUI.FONDO, Vector2(0, -0.55), Vector2(1, 0))
	_bot = _rect(EstiloUI.FONDO, Vector2(0, 1.0), Vector2(1, 1.55))
	_linea_top = _rect(EstiloUI.ACENTO, Vector2(0, 0.992), Vector2(1, 1.0), _top)
	_linea_bot = _rect(EstiloUI.ACENTO, Vector2(0, 0.0), Vector2(1, 0.008), _bot)

	_box = VBoxContainer.new()
	_box.set_anchors_preset(Control.PRESET_CENTER)
	_box.offset_left = -380
	_box.offset_right = 380
	_box.offset_top = -56
	_box.offset_bottom = 56
	_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_box.add_theme_constant_override("separation", 6)
	_box.modulate.a = 0.0
	add_child(_box)

	_lbl_tit = _label("SECTOR 01", 34, EstiloUI.TEXTO, true)
	_lbl_sub = _label("Transfiriendo sector", 15, EstiloUI.TEXTO_SEC, false)

	_sfx = AudioStreamPlayer.new()
	_sfx.stream = load("res://audio/dash.mp3")
	_sfx.volume_db = -5.0
	add_child(_sfx)
	visible = false

func _rect(col: Color, a_min: Vector2, a_max: Vector2, parent: Node = self) -> ColorRect:
	var r := ColorRect.new()
	r.color = col
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.anchor_left = a_min.x
	r.anchor_top = a_min.y
	r.anchor_right = a_max.x
	r.anchor_bottom = a_max.y
	parent.add_child(r)
	return r

func _label(txt: String, sz: int, col: Color, es_titulo: bool) -> Label:
	var l := Label.new()
	l.text = txt
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", EstiloUI.fuente_titulo() if es_titulo else EstiloUI.fuente_cuerpo())
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	_box.add_child(l)
	return l

func _input(_event: InputEvent) -> void:
	if _ocupado and not _abriendo:
		get_viewport().set_input_as_handled()

func esta_ocupado() -> bool:
	return _ocupado

func viajar_a(ruta: String, titulo: String, subtitulo: String = "") -> void:
	if _ocupado or ruta.is_empty():
		return
	_ocupado = true
	_abriendo = false
	if _bloqueador:
		_bloqueador.mouse_filter = Control.MOUSE_FILTER_STOP
	visible = true
	get_tree().paused = true
	var ej := get_node_or_null("/root/EstadoJuego")
	if ej:
		ej.pausa_bloqueada = true
		ej.resetear_tiempo()
	else:
		Engine.time_scale = 1.0

	_lbl_tit.text = titulo
	_lbl_sub.text = subtitulo
	_lbl_sub.visible = not subtitulo.is_empty()
	_linea_top.modulate.a = 1.0
	_linea_bot.modulate.a = 1.0

	if _sfx:
		_sfx.pitch_scale = 0.85
		_sfx.play()

	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(_top, "anchor_top", 0.0, 0.30)
	tw.tween_property(_top, "anchor_bottom", 0.502, 0.30)
	tw.tween_property(_bot, "anchor_top", 0.498, 0.30)
	tw.tween_property(_bot, "anchor_bottom", 1.0, 0.30)
	await tw.finished

	var tw_ui := create_tween().set_parallel(true)
	tw_ui.tween_property(_linea_top, "modulate:a", 0.0, 0.10)
	tw_ui.tween_property(_linea_bot, "modulate:a", 0.0, 0.10)
	tw_ui.tween_property(_box, "modulate:a", 1.0, 0.16)
	await tw_ui.finished
	await get_tree().create_timer(0.32, true, false, true).timeout

	var err := get_tree().change_scene_to_file(ruta)
	if err != OK:
		_restaurar(true, false)
		return
	get_tree().paused = false
	await get_tree().process_frame
	await get_tree().process_frame
	var es_menu := ruta.ends_with("MenuPrincipal.tscn")
	if es_menu:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif not get_tree().paused:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	await _restaurar(false, es_menu)

func _restaurar(despausar: bool, es_menu: bool = false) -> void:
	_abriendo = true
	if _bloqueador:
		_bloqueador.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tw_out := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw_out.tween_property(_box, "modulate:a", 0.0, 0.14)
	tw_out.tween_property(_linea_top, "modulate:a", 1.0, 0.08)
	tw_out.tween_property(_linea_bot, "modulate:a", 1.0, 0.08)
	tw_out.tween_property(_top, "anchor_top", -0.55, 0.38).set_delay(0.08)
	tw_out.tween_property(_top, "anchor_bottom", 0.0, 0.38).set_delay(0.08)
	tw_out.tween_property(_bot, "anchor_top", 1.0, 0.38).set_delay(0.08)
	tw_out.tween_property(_bot, "anchor_bottom", 1.55, 0.38).set_delay(0.08)
	await tw_out.finished
	if despausar:
		get_tree().paused = false
	if despausar or not es_menu:
		var ej := get_node_or_null("/root/EstadoJuego")
		if ej:
			ej.pausa_bloqueada = false
	visible = false
	_abriendo = false
	_ocupado = false
