class_name MiraCombo
extends Control

const COLORES: Array[Color] = [
	Color("#44D176"),
	Color("#E59A1A"),
	Color("#F07428"),
	Color("#FF6154"),
]
const ETIQUETAS: Array[String] = ["x1", "x2", "x3", "MAX"]
const BARRA_W := 4.0
const BARRA_H := 40.0
const CAP_NIVEL := 100.0

var combo: float = 0.0
var pausa_decaer: float = 0.0
var hit_pop: float = 0.0
var parry_pulso: float = 0.0
var parry_flash: float = 0.0
var parry_ref: BrazoParry = null
var jug_ref: Jugador = null

var _danos_dir: Array[Dictionary] = []

func _ready() -> void:
	custom_minimum_size = Vector2(220.0, 160.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var jug := get_tree().get_first_node_in_group("jugador") as Jugador
	if not jug:
		await get_tree().process_frame
		if not is_inside_tree():
			return
		jug = get_tree().get_first_node_in_group("jugador") as Jugador
	if jug:
		jug_ref = jug
		jug.dano_infligido.connect(registrar_dano)
		jug.dano_recibido.connect(_on_dano_recibido)
		parry_ref = jug.parry_b
		if not parry_ref:
			parry_ref = jug.get_node_or_null("Camera3D/BrazoParry") as BrazoParry
		if parry_ref:
			parry_ref.parry_activado.connect(func(): parry_pulso = 1.0; queue_redraw())
			parry_ref.parry_conectado.connect(func(fuerte: bool): parry_flash = 1.0 if fuerte else 0.7; hit_pop = 1.0; queue_redraw())

func registrar_dano(cantidad: float) -> void:
	combo = minf(CAP_NIVEL * COLORES.size(), combo + maxf(0.0, cantidad) * 1.15)
	pausa_decaer = 0.65
	hit_pop = 1.0
	_sincronizar_nivel_combo()
	queue_redraw()

func _on_dano_recibido(_cantidad: float, origen: Vector3) -> void:
	if origen == Vector3.INF or not jug_ref or not is_instance_valid(jug_ref):
		return
	_danos_dir.append({"origen": origen, "t": 0.65})
	if _danos_dir.size() > 4:
		_danos_dir.pop_front()
	queue_redraw()

func _sincronizar_nivel_combo() -> void:
	if jug_ref and is_instance_valid(jug_ref):
		jug_ref.nivel_combo = 0 if combo <= 0.0 else mini(COLORES.size() - 1, int(combo / CAP_NIVEL))

func _process(delta: float) -> void:
	if jug_ref and is_instance_valid(jug_ref) and jug_ref.muerto:
		return
	var cambio := parry_ref != null and not parry_ref.can_parry
	if hit_pop > 0.0:
		hit_pop = maxf(0.0, hit_pop - delta * 6.5)
		cambio = true
	if parry_pulso > 0.0:
		parry_pulso = maxf(0.0, parry_pulso - delta * 4.5)
		cambio = true
	if parry_flash > 0.0:
		parry_flash = maxf(0.0, parry_flash - delta * 4.0)
		cambio = true
	if pausa_decaer > 0.0:
		pausa_decaer -= delta
	elif combo > 0.0:
		var nivel := mini(COLORES.size() - 1, int(combo / CAP_NIVEL))
		combo = maxf(0.0, combo - (20.0 + nivel * 6.0) * delta)
		_sincronizar_nivel_combo()
		cambio = true
	if not _danos_dir.is_empty():
		for i in range(_danos_dir.size() - 1, -1, -1):
			_danos_dir[i]["t"] = float(_danos_dir[i]["t"]) - delta
			if float(_danos_dir[i]["t"]) <= 0.0:
				_danos_dir.remove_at(i)
		cambio = true
	if cambio:
		queue_redraw()

func _draw() -> void:
	var c := size * 0.5
	var gap := 5.0 + hit_pop * 4.0 + parry_pulso * 3.0
	var largo := 7.0
	var col_mira := EstiloUI.ACENTO.lerp(EstiloUI.TEXTO, maxf(parry_pulso, parry_flash)).lerp(Color.WHITE, hit_pop * 0.55)
	var col_borde := Color(0.05, 0.05, 0.06, 0.9)

	for d: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		var p0: Vector2 = c + d * gap
		var p1: Vector2 = c + d * (gap + largo)
		draw_line(p0, p1, col_borde, 3.4)
		draw_line(p0, p1, col_mira, 1.8)
	draw_circle(c, 2.4, col_borde)
	draw_circle(c, 1.4, col_mira)

	if parry_flash > 0.05:
		draw_arc(c, 11.0 + (1.0 - parry_flash) * 14.0, 0.0, TAU, 24, Color(0.93, 0.92, 0.89, parry_flash * 0.9), 2.0)

	if parry_ref and not parry_ref.can_parry and not parry_ref.is_parrying:
		var prog := clampf(1.0 - parry_ref.t_cooldown / maxf(parry_ref.cd_max, 0.01), 0.0, 1.0)
		var col_cd := EstiloUI.OPERATIVO if parry_ref.cd_max < 1.0 else EstiloUI.PELIGRO
		draw_rect(Rect2(c.x - 13.0, c.y + 19.0, 26.0, 4.0), col_borde)
		draw_rect(Rect2(c.x - 12.0, c.y + 20.0, 24.0 * prog, 2.0), col_cd)

	if hit_pop > 0.05:
		var hc := Color(1.0, 1.0, 1.0, hit_pop * 0.9)
		for diag: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			var n: Vector2 = diag.normalized()
			draw_line(c + n * 4.5, c + n * 9.5, hc, 1.6)

	if jug_ref and is_instance_valid(jug_ref) and not _danos_dir.is_empty():
		var fwd := -jug_ref.global_transform.basis.z
		var right := jug_ref.global_transform.basis.x
		var f2 := Vector2(fwd.x, fwd.z).normalized()
		var r2 := Vector2(right.x, right.z).normalized()
		for item in _danos_dir:
			var orig: Vector3 = item["origen"]
			var v := Vector2(orig.x - jug_ref.global_position.x, orig.z - jug_ref.global_position.z)
			if v.length_squared() < 0.01:
				continue
			v = v.normalized()
			var local_x := v.dot(r2)
			var local_y := -v.dot(f2)
			var ang := atan2(local_y, local_x)
			var alpha := clampf(float(item["t"]) / 0.65, 0.0, 1.0)
			var col_dir := Color(EstiloUI.PELIGRO.r, EstiloUI.PELIGRO.g, EstiloUI.PELIGRO.b, alpha * 0.92)
			draw_arc(c, 52.0, ang - 0.34, ang + 0.34, 12, col_dir, 4.5)

	var bx := c.x + 24.0
	var by := c.y - BARRA_H * 0.5
	draw_rect(Rect2(bx - 1.0, by - 1.0, BARRA_W + 2.0, BARRA_H + 2.0), col_borde)
	var max_combo := CAP_NIVEL * COLORES.size()
	if combo <= 0.0:
		draw_rect(Rect2(bx, by, BARRA_W, BARRA_H), Color(0.12, 0.13, 0.15, 0.72))
		return
	var tier := mini(COLORES.size() - 1, int(floorf((combo - 0.001) / CAP_NIVEL)))
	var fondo: Color = Color(0.12, 0.13, 0.15, 0.88) if tier == 0 else COLORES[tier - 1]
	var frente: Color = COLORES[tier]
	var frac := 1.0 if combo >= max_combo else fmod(combo, CAP_NIVEL) / CAP_NIVEL
	if frac == 0.0 and combo > 0.0:
		frac = 1.0
	var fill_h := BARRA_H * clampf(frac, 0.0, 1.0)
	draw_rect(Rect2(bx, by, BARRA_W, BARRA_H), fondo)
	draw_rect(Rect2(bx, by + BARRA_H - fill_h, BARRA_W, fill_h), frente)
	var f_dat := EstiloUI.fuente_datos()
	draw_string_outline(f_dat, Vector2(bx + 8.0, by + BARRA_H - 1.0), ETIQUETAS[tier], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 3, col_borde)
	draw_string(f_dat, Vector2(bx + 8.0, by + BARRA_H - 1.0), ETIQUETAS[tier], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, frente)
