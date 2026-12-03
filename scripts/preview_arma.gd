extends Control

var ARMAS: Array[Dictionary] = [
	{
		"nombre": "[1] PISTOLA",
		"secundario": "RMB: PERFORANTE (2)",
		"color": EstiloUI.ACENTO,
		"contorno": PackedVector2Array([
			Vector2(0.22, 0.16), Vector2(0.24, 0.08), Vector2(0.30, 0.08), Vector2(0.31, 0.16),
			Vector2(0.84, 0.16), Vector2(0.88, 0.22), Vector2(0.88, 0.42), Vector2(0.84, 0.48),
			Vector2(0.47, 0.48), Vector2(0.44, 0.44), Vector2(0.42, 0.44), Vector2(0.42, 0.61),
			Vector2(0.32, 0.61), Vector2(0.30, 0.48), Vector2(0.28, 0.86), Vector2(0.15, 0.86),
			Vector2(0.14, 0.81), Vector2(0.21, 0.46), Vector2(0.18, 0.30), Vector2(0.22, 0.16),
		]),
		"detalles": [
			PackedVector2Array([Vector2(0.34, 0.29), Vector2(0.46, 0.29)]),
			PackedVector2Array([Vector2(0.52, 0.29), Vector2(0.80, 0.29)]),
			PackedVector2Array([Vector2(0.36, 0.46), Vector2(0.35, 0.55), Vector2(0.38, 0.57)]),
		],
	},
	{
		"nombre": "[2] ESCOPETA",
		"secundario": "RMB: DOBLE DESCARGA (2)",
		"color": EstiloUI.OPERATIVO,
		"contorno": PackedVector2Array([
			Vector2(0.05, 0.32), Vector2(0.20, 0.24), Vector2(0.23, 0.15), Vector2(0.27, 0.15),
			Vector2(0.28, 0.22), Vector2(0.92, 0.22), Vector2(0.96, 0.27), Vector2(0.96, 0.40),
			Vector2(0.92, 0.44), Vector2(0.84, 0.44), Vector2(0.84, 0.54), Vector2(0.76, 0.54),
			Vector2(0.74, 0.62), Vector2(0.50, 0.62), Vector2(0.48, 0.54), Vector2(0.38, 0.54),
			Vector2(0.38, 0.64), Vector2(0.29, 0.64), Vector2(0.28, 0.55), Vector2(0.24, 0.85),
			Vector2(0.14, 0.85), Vector2(0.19, 0.55), Vector2(0.05, 0.57), Vector2(0.05, 0.32),
		]),
		"detalles": [
			PackedVector2Array([Vector2(0.34, 0.33), Vector2(0.87, 0.33)]),
			PackedVector2Array([Vector2(0.51, 0.53), Vector2(0.75, 0.53)]),
			PackedVector2Array([Vector2(0.34, 0.53), Vector2(0.33, 0.59), Vector2(0.35, 0.61)]),
		],
	},
]

var arma_actual: int = 0
var mun_actual: int = 8
var mun_max: int = 8
var recargando: bool = false

func _ready() -> void:
	custom_minimum_size = Vector2(236.0, 96.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func actualizar_arma(tipo: int) -> void:
	var idx := clampi(tipo, 0, ARMAS.size() - 1)
	if idx == arma_actual:
		return
	arma_actual = idx
	queue_redraw()

func actualizar_municion(act: int, max_v: int, rec: bool) -> void:
	mun_actual = act
	mun_max = maxi(1, max_v)
	recargando = rec
	queue_redraw()

func _trazar(pts: PackedVector2Array, origen: Vector2, area: Vector2, col: Color, grosor: float) -> void:
	var escalados := PackedVector2Array()
	escalados.resize(pts.size())
	for i in range(pts.size()):
		escalados[i] = origen + pts[i] * area
	draw_polyline(escalados, EstiloUI.FONDO, grosor + 2.0, true)
	draw_polyline(escalados, col, grosor, true)

func _draw() -> void:
	var cfg: Dictionary = ARMAS[arma_actual]
	var col: Color = cfg["color"]
	EstiloUI.dibujar_placa_chaflan(self, Rect2(Vector2.ZERO, size), 12.0, EstiloUI.PLACA, EstiloUI.BORDE, col)

	var f_tit := EstiloUI.fuente_titulo()
	var f_dat := EstiloUI.fuente_datos()

	var area := Vector2(104.0, 48.0)
	var origen := Vector2(14.0, 10.0)
	_trazar(cfg["contorno"], origen, area, EstiloUI.TEXTO, 1.8)
	for trazo in cfg["detalles"]:
		_trazar(trazo, origen, area, col, 1.3)

	if recargando:
		draw_string(f_tit, Vector2(120.0, 38.0), "RECARGA", HORIZONTAL_ALIGNMENT_RIGHT, size.x - 134.0, 16, EstiloUI.ACENTO)
	else:
		var num_col := EstiloUI.PELIGRO if mun_actual <= 1 else EstiloUI.TEXTO
		draw_string(f_dat, Vector2(120.0, 42.0), "%d" % mun_actual, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 166.0, 32, num_col)
		draw_string(f_dat, Vector2(size.x - 44.0, 42.0), "/%d" % mun_max, HORIZONTAL_ALIGNMENT_LEFT, 36.0, 16, EstiloUI.TEXTO_SEC)

	draw_line(Vector2(14.0, 62.0), Vector2(size.x - 14.0, 62.0), EstiloUI.BORDE_SUTIL, 1.0)
	draw_string(f_tit, Vector2(14.0, 77.0), cfg["nombre"], HORIZONTAL_ALIGNMENT_LEFT, 105.0, 11, col)
	draw_string(f_tit, Vector2(100.0, 77.0), "[Q] CAMBIAR", HORIZONTAL_ALIGNMENT_RIGHT, size.x - 114.0, 10, EstiloUI.TEXTO_SEC)
	draw_string(f_tit, Vector2(14.0, 90.0), cfg["secundario"], HORIZONTAL_ALIGNMENT_LEFT, size.x - 28.0, 10, EstiloUI.TEXTO_SEC)
