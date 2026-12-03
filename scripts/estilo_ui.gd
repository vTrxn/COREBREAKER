class_name EstiloUI
extends RefCounted

const FONDO := Color("#0C0D0E")
const PLACA := Color("#16181A")
const SUPERFICIE := Color("#222529")
const SUPERFICIE_HOVER := Color("#2D3136")
const SUPERFICIE_PRES := Color("#121416")
const BORDE := Color("#6A707A")
const BORDE_SUTIL := Color("#3B4047")
const TEXTO := Color("#ECEAE4")
const TEXTO_SEC := Color("#B0ACA3")
const TINTA_OSCURA := Color("#0C0D0E")
const ACENTO := Color("#E59A1A")
const ACENTO_HOVER := Color("#F2AE30")
const PELIGRO := Color("#FF6154")
const OPERATIVO := Color("#44D176")

const SONIDO_CLICK := "click"
const SONIDO_BACK := "back"
const SONIDO_NINGUNO := "ninguno"

static var _f_titulo: SystemFont = null
static var _f_cuerpo: SystemFont = null
static var _f_datos: SystemFont = null

static func fuente_titulo() -> Font:
	if not _f_titulo:
		_f_titulo = SystemFont.new()
		_f_titulo.font_names = PackedStringArray(["Bahnschrift", "DIN Condensed", "Arial Narrow", "Segoe UI", "Arial"])
		_f_titulo.font_weight = 700
	return _f_titulo

static func fuente_cuerpo() -> Font:
	if not _f_cuerpo:
		_f_cuerpo = SystemFont.new()
		_f_cuerpo.font_names = PackedStringArray(["Segoe UI", "Bahnschrift", "Arial"])
		_f_cuerpo.font_weight = 400
	return _f_cuerpo

static func fuente_datos() -> Font:
	if not _f_datos:
		_f_datos = SystemFont.new()
		_f_datos.font_names = PackedStringArray(["Bahnschrift", "Consolas", "Segoe UI"])
		_f_datos.font_weight = 600
	return _f_datos

static func crear_panel_solido(bg: Color = PLACA, borde: Color = BORDE, ancho_izq: int = 2, color_izq: Color = Color(-1, 0, 0, 0), margen_h: int = 20, margen_v: int = 16) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = borde
	sb.border_width_left = ancho_izq
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1
	if color_izq.r >= 0.0:
		sb.border_color = color_izq
	sb.content_margin_left = float(margen_h)
	sb.content_margin_right = float(margen_h)
	sb.content_margin_top = float(margen_v)
	sb.content_margin_bottom = float(margen_v)
	return sb

static func estilizar_boton(btn: Button, primario: bool = false, peligro: bool = false, sonido_accion: String = "") -> void:
	if not btn:
		return
	btn.add_theme_font_override("font", fuente_titulo())
	btn.add_theme_font_size_override("font_size", 16)
	btn.custom_minimum_size.y = maxf(btn.custom_minimum_size.y, 44.0)

	var sb_n := StyleBoxFlat.new()
	var sb_h := StyleBoxFlat.new()
	var sb_p := StyleBoxFlat.new()
	var sb_f := StyleBoxFlat.new()
	for sb: StyleBoxFlat in [sb_n, sb_h, sb_p, sb_f]:
		sb.content_margin_left = 18.0
		sb.content_margin_right = 18.0
		sb.content_margin_top = 10.0
		sb.content_margin_bottom = 10.0

	if primario:
		sb_n.bg_color = ACENTO
		sb_n.border_color = ACENTO
		sb_n.set_border_width_all(1)
		sb_h.bg_color = ACENTO_HOVER
		sb_h.border_color = TEXTO
		sb_h.set_border_width_all(2)
		sb_p.bg_color = Color("#C27E12")
		sb_p.border_color = TEXTO
		sb_p.set_border_width_all(2)
		sb_f.bg_color = ACENTO_HOVER
		sb_f.border_color = TEXTO
		sb_f.set_border_width_all(2)
		btn.add_theme_color_override("font_color", TINTA_OSCURA)
		btn.add_theme_color_override("font_hover_color", TINTA_OSCURA)
		btn.add_theme_color_override("font_pressed_color", TINTA_OSCURA)
		btn.add_theme_color_override("font_focus_color", TINTA_OSCURA)
	else:
		var col_acc := PELIGRO if peligro else ACENTO
		sb_n.bg_color = SUPERFICIE
		sb_n.border_color = BORDE
		sb_n.border_width_left = 3
		sb_n.border_width_top = 1
		sb_n.border_width_right = 1
		sb_n.border_width_bottom = 1

		sb_h.bg_color = SUPERFICIE_HOVER
		sb_h.border_color = col_acc
		sb_h.border_width_left = 5
		sb_h.border_width_top = 1
		sb_h.border_width_right = 1
		sb_h.border_width_bottom = 1

		sb_p.bg_color = SUPERFICIE_PRES
		sb_p.border_color = col_acc
		sb_p.border_width_left = 5
		sb_p.border_width_top = 1
		sb_p.border_width_right = 1
		sb_p.border_width_bottom = 1

		sb_f.bg_color = SUPERFICIE_HOVER
		sb_f.border_color = col_acc
		sb_f.border_width_left = 5
		sb_f.border_width_top = 2
		sb_f.border_width_right = 2
		sb_f.border_width_bottom = 2

		btn.add_theme_color_override("font_color", TEXTO)
		btn.add_theme_color_override("font_hover_color", col_acc if peligro else TEXTO)
		btn.add_theme_color_override("font_pressed_color", col_acc)
		btn.add_theme_color_override("font_focus_color", col_acc if peligro else ACENTO)

	btn.add_theme_stylebox_override("normal", sb_n)
	btn.add_theme_stylebox_override("hover", sb_h)
	btn.add_theme_stylebox_override("pressed", sb_p)
	btn.add_theme_stylebox_override("focus", sb_f)

	var tipo_sonido := sonido_accion
	if tipo_sonido.is_empty():
		tipo_sonido = SONIDO_BACK if peligro else SONIDO_CLICK
	conectar_sonido_boton(btn, tipo_sonido)

static func conectar_sonido_boton(btn: BaseButton, sonido_accion: String = SONIDO_CLICK) -> void:
	if not btn:
		return
	btn.set_meta("_ui_sfx_accion", sonido_accion)
	if btn.has_meta("_ui_sfx_conectado"):
		return
	btn.set_meta("_ui_sfx_conectado", true)

	btn.mouse_entered.connect(func():
		if not is_instance_valid(btn) or btn.disabled or not btn.is_visible_in_tree():
			return
		var ej := _obtener_estado_juego(btn)
		if ej and ej.has_method("reproducir_ui_hover"):
			ej.reproducir_ui_hover()
	)

	btn.focus_entered.connect(func():
		if not is_instance_valid(btn) or btn.disabled or not btn.is_visible_in_tree():
			return
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			return
		var ej := _obtener_estado_juego(btn)
		if ej and ej.has_method("reproducir_ui_hover"):
			ej.reproducir_ui_hover()
	)

	btn.pressed.connect(func():
		if not is_instance_valid(btn):
			return
		var tipo := str(btn.get_meta("_ui_sfx_accion", SONIDO_CLICK))
		if tipo == SONIDO_NINGUNO:
			return
		var ej := _obtener_estado_juego(btn)
		if ej and ej.has_method("reproducir_sonido_ui"):
			ej.reproducir_sonido_ui(tipo)
	)

static func enfocar_sin_sonido(ctrl: Control) -> void:
	if not is_instance_valid(ctrl):
		return
	var ej := _obtener_estado_juego(ctrl)
	if ej and ej.has_method("silenciar_hover_ui"):
		ej.silenciar_hover_ui(120)
	ctrl.grab_focus()

static func _obtener_estado_juego(nodo: Node) -> Node:
	if not is_instance_valid(nodo) or not nodo.is_inside_tree():
		return null
	return nodo.get_node_or_null("/root/EstadoJuego")

static func estilizar_slider(sl: HSlider) -> void:
	if not sl:
		return
	var riel := StyleBoxFlat.new()
	riel.bg_color = FONDO
	riel.border_color = BORDE
	riel.set_border_width_all(1)
	riel.content_margin_top = 4.0
	riel.content_margin_bottom = 4.0

	var llena := StyleBoxFlat.new()
	llena.bg_color = ACENTO
	llena.content_margin_top = 4.0
	llena.content_margin_bottom = 4.0

	var llena_h := StyleBoxFlat.new()
	llena_h.bg_color = ACENTO_HOVER
	llena_h.content_margin_top = 4.0
	llena_h.content_margin_bottom = 4.0

	sl.add_theme_stylebox_override("slider", riel)
	sl.add_theme_stylebox_override("grabber_area", llena)
	sl.add_theme_stylebox_override("grabber_area_highlight", llena_h)

	var img := Image.create(10, 20, false, Image.FORMAT_RGBA8)
	img.fill(TEXTO)
	var tex := ImageTexture.create_from_image(img)
	var img_h := Image.create(12, 22, false, Image.FORMAT_RGBA8)
	img_h.fill(ACENTO)
	var tex_h := ImageTexture.create_from_image(img_h)
	sl.add_theme_icon_override("grabber", tex)
	sl.add_theme_icon_override("grabber_highlight", tex_h)

static func dibujar_placa_chaflan(canvas: CanvasItem, rect: Rect2, corte: float = 10.0, fondo: Color = PLACA, borde: Color = BORDE, acento_izq: Color = Color(-1, 0, 0, 0)) -> void:
	var x0 := rect.position.x
	var y0 := rect.position.y
	var x1 := rect.end.x
	var y1 := rect.end.y
	var c := clampf(corte, 0.0, minf(rect.size.x, rect.size.y) * 0.45)
	var pts := PackedVector2Array([
		Vector2(x0, y0),
		Vector2(x1 - c, y0),
		Vector2(x1, y0 + c),
		Vector2(x1, y1),
		Vector2(x0, y1),
	])
	canvas.draw_colored_polygon(pts, fondo)
	var contorno := PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[4], pts[0]])
	canvas.draw_polyline(contorno, borde, 1.4, false)
	if acento_izq.r >= 0.0:
		canvas.draw_rect(Rect2(x0, y0, 3.0, rect.size.y), acento_izq)
