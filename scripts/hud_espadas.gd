extends Control

const TEX_ESPADA: Texture2D = preload("res://texturas/sword.png")

const TAM_ESPADA: float = 42.0
const ESPACIO_ESPADAS: float = 10.0
const ALTURA_BARRA: float = 7.0
const DURACION_PARPADEO: float = 1.6

var cargas: int = 0
var cargas_max: int = 2
var progreso_obj: float = 0.0
var progreso_visual: float = 0.0
var flash_timers: PackedFloat32Array = PackedFloat32Array([0.0, 0.0])
var _t_anim: float = 0.0
var _aviso_sin_cargas: float = 0.0

var _tex_borde: ImageTexture = null
var _tex_relleno: ImageTexture = null

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	custom_minimum_size = Vector2(236.0, 72.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preparar_texturas_espada()

func actualizar_estado(progreso: float, act: int, max_v: int) -> void:
	cargas_max = maxi(1, max_v)
	cargas = clampi(act, 0, cargas_max)
	progreso_obj = 1.0 if cargas >= cargas_max else clampf(progreso, 0.0, 1.0)
	if flash_timers.size() != cargas_max:
		flash_timers.resize(cargas_max)
	if cargas >= cargas_max:
		progreso_visual = 1.0
	queue_redraw()

func activar_parpadeo(indice: int) -> void:
	if indice < 0 or indice >= cargas_max:
		return
	if flash_timers.size() != cargas_max:
		flash_timers.resize(cargas_max)
	flash_timers[indice] = DURACION_PARPADEO
	queue_redraw()

func activar_aviso_sin_cargas() -> void:
	_aviso_sin_cargas = 0.45
	queue_redraw()

func _process(delta: float) -> void:
	var necesita_redibujar := false
	_t_anim += delta

	var objetivo := 1.0 if cargas >= cargas_max else progreso_obj
	if not is_equal_approx(progreso_visual, objetivo):
		progreso_visual = move_toward(progreso_visual, objetivo, delta * 2.6)
		necesita_redibujar = true

	for i in range(flash_timers.size()):
		if flash_timers[i] > 0.0:
			flash_timers[i] = maxf(0.0, flash_timers[i] - delta)
			necesita_redibujar = true

	if _aviso_sin_cargas > 0.0:
		_aviso_sin_cargas = maxf(0.0, _aviso_sin_cargas - delta)
		necesita_redibujar = true

	if necesita_redibujar:
		queue_redraw()

func _preparar_texturas_espada() -> void:
	if not TEX_ESPADA:
		return
	var src := TEX_ESPADA.get_image()
	if not src:
		return
	if src.is_compressed():
		src.decompress()

	var w := src.get_width()
	var h := src.get_height()
	var min_x := w
	var min_y := h
	var max_x := -1
	var max_y := -1

	for y in range(h):
		for x in range(w):
			if src.get_pixel(x, y).a >= 0.5:
				min_x = mini(min_x, x)
				min_y = mini(min_y, y)
				max_x = maxi(max_x, x)
				max_y = maxi(max_y, y)

	if max_x < min_x or max_y < min_y:
		return

	var cw := (max_x - min_x + 1) + 2
	var ch := (max_y - min_y + 1) + 2
	var ox := min_x - 1
	var oy := min_y - 1

	var solido := PackedByteArray()
	solido.resize(cw * ch)
	var exterior := PackedByteArray()
	exterior.resize(cw * ch)

	for cy in range(ch):
		for cx in range(cw):
			var sx := ox + cx
			var sy := oy + cy
			if sx >= 0 and sx < w and sy >= 0 and sy < h and src.get_pixel(sx, sy).a >= 0.5:
				solido[cy * cw + cx] = 1

	var cola: Array[Vector2i] = [Vector2i(0, 0)]
	exterior[0] = 1
	var head := 0
	while head < cola.size():
		var p := cola[head]
		head += 1
		for d: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
			var nx := p.x + d.x
			var ny := p.y + d.y
			if nx >= 0 and nx < cw and ny >= 0 and ny < ch:
				var idx := ny * cw + nx
				if exterior[idx] == 0 and solido[idx] == 0:
					exterior[idx] = 1
					cola.append(Vector2i(nx, ny))

	var img_borde := Image.create(cw, ch, false, Image.FORMAT_RGBA8)
	var img_relleno := Image.create(cw, ch, false, Image.FORMAT_RGBA8)

	for cy in range(ch):
		for cx in range(cw):
			var idx := cy * cw + cx
			if solido[idx] == 1:
				var a := src.get_pixel(ox + cx, oy + cy).a
				img_borde.set_pixel(cx, cy, Color(1.0, 1.0, 1.0, a))
			elif exterior[idx] == 0:
				img_relleno.set_pixel(cx, cy, Color(1.0, 1.0, 1.0, 1.0))

	_tex_borde = ImageTexture.create_from_image(img_borde)
	_tex_relleno = ImageTexture.create_from_image(img_relleno)

func _draw() -> void:
	var en_aviso := _aviso_sin_cargas > 0.0 and cargas <= 0
	var pulso_aviso := 0.5 + 0.5 * sin(_aviso_sin_cargas * 28.0) if en_aviso else 0.0
	var col_izq := EstiloUI.OPERATIVO if cargas > 0 else (EstiloUI.BORDE.lerp(EstiloUI.PELIGRO, pulso_aviso) if en_aviso else EstiloUI.BORDE)
	var col_borde_panel := EstiloUI.BORDE.lerp(EstiloUI.PELIGRO, pulso_aviso * 0.85) if en_aviso else EstiloUI.BORDE
	EstiloUI.dibujar_placa_chaflan(self, Rect2(Vector2.ZERO, size), 10.0, EstiloUI.PLACA, col_borde_panel, col_izq)

	var f_tit := EstiloUI.fuente_titulo()
	var f_dat := EstiloUI.fuente_datos()

	for i in range(cargas_max):
		var sx := 14.0 + float(i) * (TAM_ESPADA + ESPACIO_ESPADAS)
		_dibujar_espada(i, Rect2(sx, 10.0, TAM_ESPADA, TAM_ESPADA))

	var info_x := 14.0 + float(cargas_max) * (TAM_ESPADA + ESPACIO_ESPADAS) + 6.0
	var info_w := maxf(60.0, size.x - info_x - 12.0)
	draw_string(f_tit, Vector2(info_x, 22.0), "FILO [V]", HORIZONTAL_ALIGNMENT_LEFT, info_w, 11, EstiloUI.TEXTO_SEC)
	var estado := "LISTO %d/%d" % [cargas, cargas_max] if cargas > 0 else ("SIN CARGAS" if en_aviso else "CARGANDO")
	var col_estado := EstiloUI.OPERATIVO if cargas > 0 else (EstiloUI.PELIGRO if en_aviso else EstiloUI.TEXTO)
	draw_string(f_dat, Vector2(info_x, 38.0), estado, HORIZONTAL_ALIGNMENT_LEFT, info_w, 13, col_estado)

	var bar_rect := Rect2(14.0, size.y - 14.0, size.x - 28.0, ALTURA_BARRA)
	var fill_frac := 1.0 if cargas >= cargas_max else clampf(progreso_visual, 0.0, 1.0)
	draw_rect(bar_rect, EstiloUI.FONDO)
	if fill_frac > 0.001:
		draw_rect(Rect2(bar_rect.position.x, bar_rect.position.y, bar_rect.size.x * fill_frac, bar_rect.size.y), EstiloUI.OPERATIVO)

func _dibujar_espada(indice: int, rect: Rect2) -> void:
	if not _tex_borde or not _tex_relleno:
		if TEX_ESPADA:
			draw_texture_rect(TEX_ESPADA, rect, false, EstiloUI.OPERATIVO if indice < cargas else EstiloUI.BORDE)
		return

	var llena := indice < cargas
	var parpadeando := llena and indice < flash_timers.size() and flash_timers[indice] > 0.0
	var cargando := (not llena) and indice == cargas

	var draw_rect_final := rect
	if parpadeando:
		var pulso := 0.5 + 0.5 * sin(_t_anim * 18.0)
		var extra := 2.0 * pulso
		draw_rect_final = Rect2(rect.position - Vector2(extra, extra), rect.size + Vector2(extra * 2.0, extra * 2.0))

	if llena:
		var col_int := EstiloUI.OPERATIVO.lerp(EstiloUI.TEXTO, 0.55 if (parpadeando and int(_t_anim * 10.0) % 2 == 0) else 0.0)
		draw_texture_rect(_tex_relleno, draw_rect_final, false, col_int)
		draw_texture_rect(_tex_borde, draw_rect_final, false, EstiloUI.TINTA_OSCURA)
	else:
		draw_texture_rect(_tex_relleno, draw_rect_final, false, EstiloUI.FONDO)
		if cargando and progreso_visual > 0.001:
			var frac := clampf(progreso_visual, 0.0, 1.0)
			var tw := float(_tex_relleno.get_width())
			var th := float(_tex_relleno.get_height())
			var src_h := th * frac
			var dst_h := draw_rect_final.size.y * frac
			var src_reg := Rect2(0.0, th - src_h, tw, src_h)
			var dst_reg := Rect2(draw_rect_final.position.x, draw_rect_final.position.y + draw_rect_final.size.y - dst_h, draw_rect_final.size.x, dst_h)
			draw_texture_rect_region(_tex_relleno, dst_reg, src_reg, EstiloUI.OPERATIVO)
		var col_borde := EstiloUI.TEXTO_SEC if cargando else EstiloUI.BORDE_SUTIL
		draw_texture_rect(_tex_borde, draw_rect_final, false, col_borde)
