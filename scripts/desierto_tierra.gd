class_name DesiertoTierra
extends Node3D
const CreditosFinalScript := preload("res://scripts/creditos_final.gd")
var HITOS: Array[Dictionary] = [
	{"color": "#38E5FF", "lineas": ["[CORE-OS v4.7] SENSORES DE SUPERFICIE EN LINEA", "Llegue a la superficie... Coordenadas confirmadas: Tierra.", "Solo hay arena, viento y oxido. No escucho ni una voz."]},
	{"color": "#38E5FF", "lineas": ["[ESCANEO ESTRUCTURAL] Esto fue una autopista humana.", "El concreto lleva siglos enterrado bajo estas dunas.", "Sigo avanzando... alguien tuvo que quedarse atras."]},
	{"color": "#F5B83D", "lineas": ["[CAJA NEGRA // NAVE ARCA] Cayo durante la ultima evacuacion.", "Su baliza repite en bucle: \"NO REGRESAR. SUPERFICIE PERDIDA.\"", "Mis armas siguen listas... pero ya no hay nadie a quien defender."]},
	{"color": "#F5B83D", "lineas": ["[BARRIDO DE FRECUENCIAS] Cero transmisiones. Cero calor humano.", "El Custodio protegia un nucleo vacio y yo luche por salir a la nada.", "Camino hacia la baliza central para confirmar el ultimo registro."]},
	{"color": "#FF6B4A", "lineas": ["[ESCANEO PLANETARIO COMPLETO] Poblacion humana en la Tierra: 0.", "Llegue demasiado tarde. Ya no queda nadie.", "Desactivando protocolo de combate... Soy el ultimo eco del mundo."]},
]
@onready var hud: HUD = get_node_or_null("HUD") as HUD
@onready var jug: Jugador = get_node_or_null("Jugador") as Jugador
var _visitados: Array[bool] = [false, false, false, false]; var _leidos: int = 0
var _panel_term: PanelContainer; var _rtl: RichTextLabel
var _sfx_tick: AudioStreamPlayer; var _tick_cd: float = 0.0
var _cola: String = ""; var _mostrado: String = ""; var _color_act: String = "#38E5FF"
var _t_char: float = 0.0; var _t_blink: float = 0.0; var _es_final: bool = false; var _fin_mostrado: bool = false

func _ready() -> void:
	_crear_audio_tick(); _construir_ui()
	for i in range(4):
		var area := get_node_or_null("Triggers/Lore%d" % (i + 1)) as Area3D
		if area: area.body_entered.connect(_on_hito.bind(i))
	if hud: hud.mostrar_estado("SECTOR 00 // TIERRA", "SENALES DETECTADAS: 0 / 4")
	_reproducir_hito(0)

func _process(delta: float) -> void:
	if jug: jug.t_quieto = 0.0
	_t_blink += delta; _tick_cd = maxf(0.0, _tick_cd - delta)
	if not _cola.is_empty():
		_t_char += delta
		while _t_char >= 0.022 and not _cola.is_empty():
			_t_char -= 0.022
			var ch := _cola.substr(0, 1); _cola = _cola.substr(1); _mostrado += ch
			if ch != " " and ch != "\n" and _tick_cd <= 0.0 and _sfx_tick:
				_sfx_tick.pitch_scale = randf_range(0.95, 1.08); _sfx_tick.play(); _tick_cd = 0.045
		_refrescar_texto()
		if _cola.is_empty() and _es_final and not _fin_mostrado:
			_fin_mostrado = true
			get_tree().create_timer(3.2).timeout.connect(_lanzar_creditos)
	elif (int(_t_blink * 2.4) % 2 == 0) != bool(_rtl.get_meta("b", false)):
		_rtl.set_meta("b", int(_t_blink * 2.4) % 2 == 0); _refrescar_texto()

func _lanzar_creditos() -> void:
	if not is_inside_tree(): return
	if jug: jug.set_physics_process(false); jug.set_process_unhandled_input(false)
	if _panel_term: create_tween().tween_property(_panel_term, "modulate:a", 0.0, 0.7)
	add_child(CreditosFinalScript.new())

func _on_hito(body: Node3D, idx: int) -> void:
	if not body.is_in_group("jugador") or _visitados[idx]: return
	_visitados[idx] = true; _leidos += 1
	var luz := get_node_or_null("Balizas/LuzLore%d" % (idx + 1)) as OmniLight3D
	if luz: luz.light_color = Color(0.22, 0.88, 1.0); luz.light_energy = 1.6
	if hud: hud.mostrar_estado("SECTOR 00 // TIERRA", "REGISTROS: %d / 4" % _leidos)
	if idx == 3: _es_final = true
	_reproducir_hito(idx + 1)

func _reproducir_hito(idx_hito: int) -> void:
	var d := HITOS[idx_hito]; _color_act = d["color"]
	var sb := _panel_term.get_theme_stylebox("panel") as StyleBoxFlat
	if sb: sb.border_color = Color.html(_color_act)
	_mostrado = ""; _cola = "> " + "\n> ".join(d["lineas"]); _t_char = 0.0; _refrescar_texto()

func _refrescar_texto() -> void:
	var cursor := "[color=%s]█[/color]" % _color_act if (not _cola.is_empty() or int(_t_blink * 2.4) % 2 == 0) else " "
	_rtl.text = "[color=%s]%s[/color]%s" % [_color_act, _mostrado, cursor]

func _crear_audio_tick() -> void:
	var wav := AudioStreamWAV.new(); wav.format = AudioStreamWAV.FORMAT_8_BITS; wav.mix_rate = 22050
	var bytes := PackedByteArray(); bytes.resize(320)
	for i in range(320):
		bytes[i] = int(clampf(sin(float(i) * 0.34) * exp(-float(i) / 70.0) * 55.0, -127.0, 127.0)) & 0xFF
	wav.data = bytes; _sfx_tick = AudioStreamPlayer.new(); _sfx_tick.stream = wav; _sfx_tick.volume_db = -14.0; add_child(_sfx_tick)

func _construir_ui() -> void:
	var cl := CanvasLayer.new(); cl.layer = 2; add_child(cl)
	_panel_term = PanelContainer.new(); var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.04, 0.06, 0.88); sb.border_color = Color(0.22, 0.9, 1.0)
	sb.border_width_left = 3; sb.border_width_top = 1; sb.set_corner_radius_all(2); sb.set_content_margin_all(12)
	_panel_term.add_theme_stylebox_override("panel", sb)
	_panel_term.offset_left = 20; _panel_term.offset_top = 20; _panel_term.offset_right = 610; _panel_term.offset_bottom = 172
	_panel_term.mouse_filter = Control.MOUSE_FILTER_IGNORE; cl.add_child(_panel_term)
	_rtl = RichTextLabel.new(); _rtl.bbcode_enabled = true; _rtl.scroll_active = false; _rtl.fit_content = false
	_rtl.add_theme_font_size_override("normal_font_size", 14); _rtl.mouse_filter = Control.MOUSE_FILTER_IGNORE; _panel_term.add_child(_rtl)
