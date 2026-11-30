extends Control

const TEX_ESPADA: Texture2D = preload("res://texturas/sword.png")
const COLORES_PARPADEO: Array[Color] = [
	Color(0.15, 0.95, 1.0, 1.0),
	Color(1.0, 0.22, 0.58, 1.0),
	Color(1.0, 0.88, 0.15, 1.0),
	Color(0.22, 1.0, 0.38, 1.0),
	Color(1.0, 0.32, 0.15, 1.0),
	Color(0.74, 0.35, 1.0, 1.0),
]

const TAM_ESPADA: float = 54.0
const ESPACIO_ESPADAS: float = 10.0
const ALTURA_BARRA: float = 10.0
const SEPARACION_BARRA: float = 6.0
const DURACION_PARPADEO: float = 3.2
const VEL_PARPADEO: float = 11.0

var cargas: int = 0
var cargas_max: int = 2
var progreso_obj: float = 0.0
var progreso_visual: float = 0.0
var flash_timers: PackedFloat32Array = PackedFloat32Array([0.0, 0.0])
var _t_anim: float = 0.0

var _tex_borde: ImageTexture = null
var _tex_relleno: ImageTexture = null

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	custom_minimum_size = Vector2(TAM_ESPADA * 2.0 + ESPACIO_ESPADAS + 26.0, TAM_ESPADA + SEPARACION_BARRA + ALTURA_BARRA + 6.0)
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

func _process(delta: float) -> void:
	var necesita_redibujar := false
	_t_anim += delta

	var objetivo := 1.0 if cargas >= cargas_max else progreso_obj
	if not is_equal_approx(progreso_visual, objetivo):
		progreso_visual = move_toward(progreso_visual, objetivo, delta * 2.4)
		necesita_redibujar = true

	for i in range(flash_timers.size()):
		if flash_timers[i] > 0.0:
			flash_timers[i] = maxf(0.0, flash_timers[i] - delta)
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

	# 1px transparent padding around bounding box so flood-fill covers all exterior pixels.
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
				var sx := ox + cx
				var sy := oy + cy
				var a := src.get_pixel(sx, sy).a
				img_borde.set_pixel(cx, cy, Color(1.0, 1.0, 1.0, a))
			elif exterior[idx] == 0:
				img_relleno.set_pixel(cx, cy, Color(1.0, 1.0, 1.0, 1.0))

	_tex_borde = ImageTexture.create_from_image(img_borde)
	_tex_relleno = ImageTexture.create_from_image(img_relleno)

func _draw() -> void:
	var ancho_espadas := TAM_ESPADA * float(cargas_max) + ESPACIO_ESPADAS * float(maxi(0, cargas_max - 1))
	for i in range(cargas_max):
		var sx := float(i) * (TAM_ESPADA + ESPACIO_ESPADAS)
		var sy := 2.0
		_dibujar_espada(i, Rect2(sx, sy, TAM_ESPADA, TAM_ESPADA))

	var bar_y := 2.0 + TAM_ESPADA + SEPARACION_BARRA
	var bar_rect := Rect2(0.0, bar_y, ancho_espadas, ALTURA_BARRA)
	var fill_frac := 1.0 if cargas >= cargas_max else clampf(progreso_visual, 0.0, 1.0)

	draw_rect(Rect2(bar_rect.position - Vector2.ONE, bar_rect.size + Vector2(2.0, 2.0)), Color(0.02, 0.03, 0.05, 0.95))
	draw_rect(bar_rect, Color(0.07, 0.10, 0.13, 0.88))

	if fill_frac > 0.001:
		var fw := bar_rect.size.x * fill_frac
		var col_barra := Color(0.14, 0.92, 0.34, 1.0)
		var col_brillo := Color(0.55, 1.0, 0.68, 0.85)
		draw_rect(Rect2(bar_rect.position.x, bar_rect.position.y, fw, bar_rect.size.y), col_barra)
		draw_rect(Rect2(bar_rect.position.x, bar_rect.position.y, fw, 2.0), col_brillo)

	var fuente := get_theme_default_font()
	if fuente:
		var pos_txt := Vector2(ancho_espadas + 6.0, bar_y + ALTURA_BARRA - 1.0)
		var col_txt := Color(0.32, 1.0, 0.55, 0.95) if cargas > 0 else Color(0.58, 0.64, 0.70, 0.85)
		draw_string_outline(fuente, pos_txt, "[V]", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 3, Color(0.02, 0.03, 0.05, 0.95))
		draw_string(fuente, pos_txt, "[V]", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, col_txt)

func _dibujar_espada(indice: int, rect: Rect2) -> void:
	if not _tex_borde or not _tex_relleno:
		if TEX_ESPADA:
			draw_texture_rect(TEX_ESPADA, rect, false, Color.WHITE if indice < cargas else Color(0.4, 0.4, 0.4, 0.7))
		return

	var llena := indice < cargas
	var parpadeando := llena and indice < flash_timers.size() and flash_timers[indice] > 0.0
	var cargando := (not llena) and indice == cargas

	var draw_rect_final := rect
	if parpadeando:
		var pulso := 0.5 + 0.5 * sin(_t_anim * 22.0)
		var extra := 3.0 * pulso
		draw_rect_final = Rect2(rect.position - Vector2(extra, extra), rect.size + Vector2(extra * 2.0, extra * 2.0))

	if llena:
		if parpadeando:
			var paso := int(floorf(_t_anim * VEL_PARPADEO))
			var col_flash := COLORES_PARPADEO[paso % COLORES_PARPADEO.size()]
			var col_borde_flash := COLORES_PARPADEO[(paso + 2) % COLORES_PARPADEO.size()]
			var alterna := (paso % 2) == 0
			var col_int := col_flash if alterna else col_flash.lerp(Color.WHITE, 0.45)
			draw_texture_rect(_tex_relleno, draw_rect_final, false, col_int)
			draw_texture_rect(_tex_borde, draw_rect_final, false, col_borde_flash if not alterna else Color(0.04, 0.05, 0.08, 1.0))
		else:
			draw_texture_rect(_tex_relleno, draw_rect_final, false, Color(0.32, 0.96, 0.52, 0.96))
			draw_texture_rect(_tex_borde, draw_rect_final, false, Color(0.04, 0.06, 0.09, 1.0))
	else:
		draw_texture_rect(_tex_relleno, draw_rect_final, false, Color(0.07, 0.09, 0.13, 0.68))
		if cargando and progreso_visual > 0.001:
			var frac := clampf(progreso_visual, 0.0, 1.0)
			var tw := float(_tex_relleno.get_width())
			var th := float(_tex_relleno.get_height())
			var src_h := th * frac
			var dst_h := draw_rect_final.size.y * frac
			var src_reg := Rect2(0.0, th - src_h, tw, src_h)
			var dst_reg := Rect2(draw_rect_final.position.x, draw_rect_final.position.y + draw_rect_final.size.y - dst_h, draw_rect_final.size.x, dst_h)
			draw_texture_rect_region(_tex_relleno, dst_reg, src_reg, Color(0.16, 0.92, 0.36, 0.95))
		var col_borde := Color(0.45, 0.72, 0.52, 0.92) if cargando else Color(0.36, 0.41, 0.48, 0.82)
		draw_texture_rect(_tex_borde, draw_rect_final, false, col_borde)
