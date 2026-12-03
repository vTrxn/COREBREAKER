class_name BossHUDControl
extends Control

var nombre_jefe: String = "CUSTODIO ALPHA"
var subestado: String = "FASE I: ARTILLERIA PESADA"
var aviso_escudo: String = ""
var hp_actual: float = 4500.0
var hp_max: float = 4500.0
var hp_trail: float = 4500.0
var fase: int = 1
var escudo_activo: bool = false

func _ready() -> void:
	custom_minimum_size = Vector2(580.0, 86.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func actualizar_boss(actual: float, maxima: float, nueva_fase: int, con_escudo: bool, texto_estado: String, texto_escudo: String = "") -> void:
	hp_actual = clampf(actual, 0.0, maxf(1.0, maxima))
	hp_max = maxf(1.0, maxima)
	fase = nueva_fase
	escudo_activo = con_escudo
	subestado = texto_estado
	aviso_escudo = texto_escudo
	if hp_trail < hp_actual:
		hp_trail = hp_actual
	queue_redraw()

func _process(delta: float) -> void:
	if hp_trail > hp_actual:
		hp_trail = move_toward(hp_trail, hp_actual, delta * hp_max * 0.16)
		queue_redraw()

func _draw() -> void:
	var col_barra := Color("#38B6D9") if escudo_activo else (Color("#B468E8") if fase >= 2 else EstiloUI.ACENTO)
	var alto_placa := 82.0 if not aviso_escudo.is_empty() else 64.0
	var rect := Rect2(0.0, 0.0, size.x, alto_placa)
	EstiloUI.dibujar_placa_chaflan(self, rect, 14.0, EstiloUI.PLACA, EstiloUI.BORDE, col_barra)

	var f_tit := EstiloUI.fuente_titulo()
	var f_dat := EstiloUI.fuente_datos()
	var f_cue := EstiloUI.fuente_cuerpo()

	draw_string(f_tit, Vector2(18.0, 24.0), nombre_jefe, HORIZONTAL_ALIGNMENT_LEFT, 240.0, 17, EstiloUI.TEXTO)
	draw_string(f_tit, Vector2(210.0, 24.0), subestado, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 232.0, 12, col_barra)

	var bar := Rect2(18.0, 34.0, size.x - 36.0, 14.0)
	draw_rect(bar, EstiloUI.FONDO)
	var frac_trail := clampf(hp_trail / hp_max, 0.0, 1.0)
	var frac_hp := clampf(hp_actual / hp_max, 0.0, 1.0)
	if frac_trail > frac_hp:
		draw_rect(Rect2(bar.position.x, bar.position.y, bar.size.x * frac_trail, bar.size.y), EstiloUI.TEXTO_SEC)
	draw_rect(Rect2(bar.position.x, bar.position.y, bar.size.x * frac_hp, bar.size.y), col_barra)

	# Marcas exactas de los umbrales de escudo en 66.6% y 33.3%.
	for u: float in [1.0 / 3.0, 2.0 / 3.0]:
		var mx := bar.position.x + bar.size.x * u
		draw_line(Vector2(mx, bar.position.y - 2.0), Vector2(mx, bar.end.y + 2.0), EstiloUI.FONDO, 2.5)
		draw_line(Vector2(mx, bar.position.y - 2.0), Vector2(mx, bar.end.y + 2.0), EstiloUI.TEXTO, 1.0)

	var pct := "%d%%" % int(ceilf(frac_hp * 100.0))
	draw_string(f_dat, Vector2(bar.position.x, bar.end.y + 12.0), pct, HORIZONTAL_ALIGNMENT_RIGHT, bar.size.x, 11, EstiloUI.TEXTO_SEC)

	if not aviso_escudo.is_empty():
		draw_string(f_cue, Vector2(18.0, 74.0), aviso_escudo, HORIZONTAL_ALIGNMENT_LEFT, size.x - 36.0, 12, EstiloUI.TEXTO)
