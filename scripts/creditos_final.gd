extends CanvasLayer
var BLOQUES: Array = [
	["DESARROLLO Y DISENO", "Robinson David Aranda (vTrxn)\nDaniel Alfonso"],
	["PRODUCCION", "N.P.I."],
	["HERRAMIENTAS", "Godot Engine\nBlender"],
	["EPILOGO", "SECTOR 00 // TIERRA\nFIN DE LA TRANSMISION"],
]

var _tw_scroll: Tween = null
var _box: VBoxContainer
var _btn_salir: Button
var _y_fin: float = 120.0
var _terminado: bool = false

func _ready() -> void:
	layer = 50; process_mode = Node.PROCESS_MODE_ALWAYS
	var fondo := ColorRect.new(); fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fondo.color = Color(0.02, 0.02, 0.03, 0.0); add_child(fondo)
	_box = VBoxContainer.new(); _box.alignment = BoxContainer.ALIGNMENT_CENTER
	_box.add_theme_constant_override("separation", 14); _box.custom_minimum_size = Vector2(620, 0)
	_box.modulate.a = 0.0; add_child(_box)
	_agregar_lbl("COREBREAKER", 38, Color(0.96, 0.72, 0.24))
	_agregar_lbl("YA NO QUEDA NADIE EN LA TIERRA", 13, Color(0.22, 0.9, 1.0))
	for b in BLOQUES:
		_agregar_lbl(b[0], 12, Color(0.96, 0.72, 0.24))
		_agregar_lbl(b[1], 16, Color(0.92, 0.94, 0.97))
	_btn_salir = Button.new(); _btn_salir.text = "SALIR"; _btn_salir.custom_minimum_size = Vector2(180, 38)
	_btn_salir.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; _btn_salir.modulate.a = 0.0
	_btn_salir.disabled = true; _btn_salir.pressed.connect(func(): get_tree().quit()); _box.add_child(_btn_salir)
	await get_tree().process_frame
	var vp := get_viewport().get_visible_rect().size
	_box.size = _box.get_combined_minimum_size()
	_box.position = Vector2((vp.x - _box.size.x) * 0.5, vp.y + 40.0)
	_y_fin = maxf(36.0, (vp.y - _box.size.y) * 0.5)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var tw := create_tween()
	tw.tween_property(fondo, "color:a", 1.0, 1.5).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(_iniciar_scroll)

func _iniciar_scroll() -> void:
	_box.modulate.a = 1.0
	_tw_scroll = create_tween()
	_tw_scroll.tween_property(_box, "position:y", _y_fin, 8.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tw_scroll.tween_callback(_al_finalizar)

func _al_finalizar() -> void:
	if _terminado: return
	_terminado = true; _btn_salir.disabled = false
	var tw := create_tween(); tw.tween_property(_btn_salir, "modulate:a", 1.0, 0.6)
	_btn_salir.grab_focus()

func _unhandled_input(event: InputEvent) -> void:
	if _terminado or not _tw_scroll or not _tw_scroll.is_valid(): return
	if event.is_action_pressed("ui_accept") or (event is InputEventMouseButton and event.pressed):
		_tw_scroll.kill(); _box.position.y = _y_fin; _al_finalizar()

func _agregar_lbl(txt: String, sz: int, col: Color) -> void:
	var l := Label.new(); l.text = txt; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", sz); l.add_theme_color_override("font_color", col); _box.add_child(l)
