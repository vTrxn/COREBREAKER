extends Control
const COL_BORDE := Color(0.04, 0.05, 0.08, 0.9)
var ARMAS: Array[Dictionary] = [
	{
		"nombre": "[1] PISTOLA",
		"color": Color(0.16, 0.85, 1.0, 1.0),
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
		"color": Color(0.22, 0.96, 0.36, 1.0),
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

func actualizar_arma(tipo: int) -> void:
	var idx := clampi(tipo, 0, ARMAS.size() - 1)
	if idx == arma_actual:
		return
	arma_actual = idx
	queue_redraw()

func _trazar(pts: PackedVector2Array, origen: Vector2, area: Vector2, col: Color, grosor: float) -> void:
	var escalados := PackedVector2Array()
	escalados.resize(pts.size())
	for i in range(pts.size()):
		escalados[i] = origen + pts[i] * area
	draw_polyline(escalados, COL_BORDE, grosor + 2.4, true)
	draw_polyline(escalados, col, grosor, true)

func _draw() -> void:
	var cfg: Dictionary = ARMAS[arma_actual]
	var col: Color = cfg["color"]
	var area := Vector2(size.x - 8.0, size.y - 20.0)
	var origen := Vector2(4.0, 2.0)
	_trazar(cfg["contorno"], origen, area, col, 2.0)
	for trazo in cfg["detalles"]:
		_trazar(trazo, origen, area, col.lerp(Color.WHITE, 0.25), 1.4)
	var fuente: Font = get_theme_default_font()
	if not fuente:
		return
	var pos_txt := Vector2(0.0, size.y - 3.0)
	var txt: String = cfg["nombre"]
	draw_string_outline(fuente, pos_txt, txt, HORIZONTAL_ALIGNMENT_RIGHT, size.x, 11, 3, COL_BORDE)
	draw_string(fuente, pos_txt, txt, HORIZONTAL_ALIGNMENT_RIGHT, size.x, 11, col.lerp(Color.WHITE, 0.3))
