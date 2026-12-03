class_name HudEstadoVital
extends Control

const SEGMENTOS := 10

var hp_actual: float = 100.0
var hp_max: float = 100.0
var hp_visual: float = 100.0
var dash_cd: float = 0.0
var dash_max: float = 0.85

func _ready() -> void:
	custom_minimum_size = Vector2(236.0, 82.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func actualizar_vida(act: float, max_v: float) -> void:
	hp_actual = clampf(act, 0.0, maxf(1.0, max_v))
	hp_max = maxf(1.0, max_v)
	queue_redraw()

func actualizar_dash(cd: float, max_cd: float) -> void:
	dash_cd = maxf(0.0, cd)
	dash_max = maxf(0.01, max_cd)
	queue_redraw()

func _process(delta: float) -> void:
	if not is_equal_approx(hp_visual, hp_actual):
		hp_visual = move_toward(hp_visual, hp_actual, delta * 90.0)
		queue_redraw()

func _draw() -> void:
	var r_hp := clampf(hp_actual / hp_max, 0.0, 1.0)
	var critico := r_hp <= 0.30
	var col_hp := EstiloUI.PELIGRO if critico else EstiloUI.TEXTO
	var col_acento := EstiloUI.PELIGRO if critico else EstiloUI.ACENTO

	var rect := Rect2(Vector2.ZERO, size)
	EstiloUI.dibujar_placa_chaflan(self, rect, 12.0, EstiloUI.PLACA, EstiloUI.BORDE, col_acento)

	var f_tit := EstiloUI.fuente_titulo()
	var f_dat := EstiloUI.fuente_datos()

	var hp_num := "%03d" % int(ceilf(hp_actual))
	draw_string(f_dat, Vector2(14.0, 34.0), hp_num, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, col_hp)
	var etiqueta := "INTEGRIDAD CRITICA" if critico else "INTEGRIDAD"
	draw_string(f_tit, Vector2(74.0, 21.0), etiqueta, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, EstiloUI.PELIGRO if critico else EstiloUI.TEXTO_SEC)

	var seg_x := 74.0
	var seg_y := 26.0
	var seg_w := (size.x - 90.0)
	var gap := 3.0
	var w_uno := (seg_w - gap * float(SEGMENTOS - 1)) / float(SEGMENTOS)
	var llenos := hp_actual / hp_max * float(SEGMENTOS)
	var trail := hp_visual / hp_max * float(SEGMENTOS)

	for i in range(SEGMENTOS):
		var sx := seg_x + float(i) * (w_uno + gap)
		var r_seg := Rect2(sx, seg_y, w_uno, 10.0)
		draw_rect(r_seg, EstiloUI.FONDO)
		if float(i) < trail and float(i) >= llenos:
			draw_rect(r_seg, EstiloUI.TEXTO_SEC)
		var frac := clampf(llenos - float(i), 0.0, 1.0)
		if frac > 0.01:
			var col_seg := EstiloUI.PELIGRO if critico else (EstiloUI.ACENTO if r_hp <= 0.55 else EstiloUI.TEXTO)
			draw_rect(Rect2(sx, seg_y, w_uno * frac, 10.0), col_seg)

	draw_line(Vector2(14.0, 46.0), Vector2(size.x - 14.0, 46.0), EstiloUI.BORDE_SUTIL, 1.0)

	var dash_listo := dash_cd <= 0.001
	var dash_frac := 1.0 if dash_listo else clampf(1.0 - dash_cd / dash_max, 0.0, 1.0)
	var col_dash := EstiloUI.ACENTO if dash_listo else EstiloUI.TEXTO_SEC
	draw_string(f_tit, Vector2(14.0, 62.0), "DASH [SHIFT]", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, EstiloUI.TEXTO_SEC)
	var estado_dash := "LISTO" if dash_listo else ("%.1fs" % dash_cd)
	draw_string(f_dat, Vector2(size.x - 74.0, 62.0), estado_dash, HORIZONTAL_ALIGNMENT_RIGHT, 60.0, 11, col_dash)

	var bar_dash := Rect2(14.0, 67.0, size.x - 28.0, 6.0)
	draw_rect(bar_dash, EstiloUI.FONDO)
	draw_rect(Rect2(bar_dash.position.x, bar_dash.position.y, bar_dash.size.x * dash_frac, bar_dash.size.y), col_dash)
