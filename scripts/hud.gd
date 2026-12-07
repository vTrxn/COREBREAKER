class_name HUD
extends CanvasLayer

const PreviewArmaScript := preload("res://scripts/preview_arma.gd")
const HudEspadasScript := preload("res://scripts/hud_espadas.gd")

@onready var sangrado_panel: PanelContainer = $MarginContainer/VBoxIzquierda/PanelSangrado
@onready var sangrado_aviso: Label = $MarginContainer/VBoxIzquierda/PanelSangrado/LabelSangrado
@onready var hud_espadas: HudEspadasScript = $MarginContainer/VBoxIzquierda/HudEspadas as HudEspadasScript
@onready var hud_vital: HudEstadoVital = $MarginContainer/VBoxIzquierda/HudEstadoVital as HudEstadoVital
@onready var panel_horda: PanelContainer = $MarginContainer/PanelHorda
@onready var label_horda: Label = $MarginContainer/PanelHorda/VBoxHorda/LabelHorda
@onready var label_restantes: Label = $MarginContainer/PanelHorda/VBoxHorda/LabelRestantes
@onready var preview_arma: PreviewArmaScript = $MarginContainer/VBoxMunicion/PreviewArma as PreviewArmaScript
@onready var mira_box: Control = $CenterContainer
@onready var box_izq: Control = $MarginContainer/VBoxIzquierda
@onready var box_der: Control = $MarginContainer/VBoxMunicion
@onready var flash_dano: ColorRect = $FlashDano
@onready var filtro_vida: ColorRect = $FiltroVida
@onready var muerte_overlay: ColorRect = $MuerteOverlay
@onready var muerte_panel: PanelContainer = $MuerteOverlay/CenterMuerte/PanelMuerte
@onready var label_game_over: Label = $MuerteOverlay/CenterMuerte/PanelMuerte/VBoxMuerte/LabelGameOver
@onready var label_sub_muerte: Label = $MuerteOverlay/CenterMuerte/PanelMuerte/VBoxMuerte/LabelSubMuerte
@onready var btn_reiniciar: Button = $MuerteOverlay/CenterMuerte/PanelMuerte/VBoxMuerte/BtnReiniciar
@onready var btn_menu: Button = $MuerteOverlay/CenterMuerte/PanelMuerte/VBoxMuerte/BtnMenu

var hp_ant: float = -1.0
var tw_dano: Tween = null
var muerto: bool = false
var modo_pacifico: bool = false

func _ready() -> void:
	_aplicar_estilo()
	var p := get_tree().get_first_node_in_group("jugador") as Jugador
	if not p:
		await get_tree().process_frame
		p = get_tree().get_first_node_in_group("jugador") as Jugador
	if p:
		p.cambio_salud.connect(_on_salud)
		p.alerta_sangrado.connect(_on_sangrado)
		p.cambio_dash.connect(_on_dash)
		if hud_vital:
			hud_vital.actualizar_vida(p.hp, p.hp_max)
			hud_vital.actualizar_dash(p.cd_dash, Jugador.CD_DASH_MAX)
		if p.parry_b:
			p.parry_b.parry_conectado.connect(_mostrar_flash_parry)
		if p.arma:
			p.arma.cambio_municion.connect(_on_municion)
			_on_municion(p.arma.balas, p.arma.balas_max, p.arma.recargando)
			if preview_arma:
				p.arma.cambio_arma.connect(preview_arma.actualizar_arma)
				preview_arma.actualizar_arma(p.arma.arma_actual)
		if p.espada and hud_espadas:
			p.espada.cambio_progreso_espada.connect(hud_espadas.actualizar_estado)
			p.espada.espada_cargada.connect(hud_espadas.activar_parpadeo)
			hud_espadas.actualizar_estado(p.espada.carga_progreso, p.espada.cargas, p.espada.cargas_max)
	if sangrado_panel:
		sangrado_panel.visible = false
	if muerte_overlay:
		muerte_overlay.visible = false
	if btn_reiniciar:
		btn_reiniciar.pressed.connect(_on_reiniciar)
	if btn_menu:
		btn_menu.pressed.connect(_on_ir_menu)

func _aplicar_estilo() -> void:
	var f_tit := EstiloUI.fuente_titulo()
	var f_cue := EstiloUI.fuente_cuerpo()

	if panel_horda:
		panel_horda.add_theme_stylebox_override("panel", EstiloUI.crear_panel_solido(EstiloUI.PLACA, EstiloUI.BORDE, 3, EstiloUI.ACENTO, 16, 10))
	if label_horda:
		label_horda.add_theme_font_override("font", f_tit)
		label_horda.add_theme_font_size_override("font_size", 16)
		label_horda.add_theme_color_override("font_color", EstiloUI.TEXTO)
	if label_restantes:
		label_restantes.add_theme_font_override("font", f_cue)
		label_restantes.add_theme_font_size_override("font_size", 13)
		label_restantes.add_theme_color_override("font_color", EstiloUI.TEXTO_SEC)

	if sangrado_panel:
		sangrado_panel.add_theme_stylebox_override("panel", EstiloUI.crear_panel_solido(EstiloUI.FONDO, EstiloUI.PELIGRO, 4, EstiloUI.PELIGRO, 12, 7))
	if sangrado_aviso:
		sangrado_aviso.add_theme_font_override("font", f_tit)
		sangrado_aviso.add_theme_font_size_override("font_size", 12)
		sangrado_aviso.add_theme_color_override("font_color", EstiloUI.PELIGRO)

	if muerte_panel:
		var sb_m := StyleBoxFlat.new()
		sb_m.bg_color = EstiloUI.PLACA
		sb_m.border_color = EstiloUI.PELIGRO
		sb_m.border_width_top = 4
		sb_m.border_width_left = 1
		sb_m.border_width_right = 1
		sb_m.border_width_bottom = 1
		sb_m.content_margin_left = 36.0
		sb_m.content_margin_right = 36.0
		sb_m.content_margin_top = 30.0
		sb_m.content_margin_bottom = 30.0
		muerte_panel.add_theme_stylebox_override("panel", sb_m)
	if label_game_over:
		label_game_over.add_theme_font_override("font", f_tit)
		label_game_over.add_theme_font_size_override("font_size", 38)
		label_game_over.add_theme_color_override("font_color", EstiloUI.PELIGRO)
	if label_sub_muerte:
		label_sub_muerte.add_theme_font_override("font", f_cue)
		label_sub_muerte.add_theme_font_size_override("font_size", 14)
		label_sub_muerte.add_theme_color_override("font_color", EstiloUI.TEXTO_SEC)
	EstiloUI.estilizar_boton(btn_reiniciar, true, false, EstiloUI.SONIDO_CLICK)
	EstiloUI.estilizar_boton(btn_menu, false, false, EstiloUI.SONIDO_BACK)

func establecer_modo_pacifico(activo: bool) -> void:
	modo_pacifico = activo
	if mira_box:
		mira_box.visible = not activo
	if box_izq:
		box_izq.visible = not activo
	if box_der:
		box_der.visible = not activo
	if filtro_vida:
		filtro_vida.visible = false

func _on_salud(act: float, max_v: float) -> void:
	if hud_vital:
		hud_vital.actualizar_vida(act, max_v)
	var ratio := clampf(act / maxf(max_v, 1.0), 0.0, 1.0)
	if filtro_vida and not modo_pacifico:
		filtro_vida.visible = ratio < 0.72
		var mat := filtro_vida.material as ShaderMaterial
		if mat:
			mat.set_shader_parameter("ratio", clampf(ratio / 0.72, 0.0, 1.0))
	if hp_ant >= 0.0 and act < hp_ant - 1.0:
		_mostrar_flash()
	hp_ant = act
	if act <= 0.0 and not muerto:
		_mostrar_game_over()

func _on_dash(cd: float, max_cd: float) -> void:
	if hud_vital:
		hud_vital.actualizar_dash(cd, max_cd)

func _mostrar_game_over() -> void:
	muerto = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var mj := get_node_or_null("/root/MusicaJuego")
	if mj:
		mj.atenuar_temporal(-11.0)
	if mira_box:
		mira_box.visible = false
	if muerte_overlay:
		muerte_overlay.visible = true
	if btn_reiniciar:
		EstiloUI.enfocar_sin_sonido(btn_reiniciar)

func _on_reiniciar() -> void:
	var tn := get_node_or_null("/root/TransicionNivel")
	if tn and tn.has_method("esta_ocupado") and tn.esta_ocupado():
		return
	get_tree().paused = false
	var ej := get_node_or_null("/root/EstadoJuego")
	if ej:
		ej.restaurar_sector()
	get_tree().reload_current_scene()

func _on_ir_menu() -> void:
	var tn := get_node_or_null("/root/TransicionNivel")
	if tn and tn.has_method("esta_ocupado") and tn.esta_ocupado():
		return
	if muerte_overlay:
		muerte_overlay.visible = false
	var ej := get_node_or_null("/root/EstadoJuego")
	if ej:
		ej.resetear_tiempo()
		ej.contar_tiempo = false
		ej.limpiar_snapshot_sector()
	if tn and tn.has_method("viajar_a"):
		tn.viajar_a("res://MenuPrincipal.tscn", "COREBREAKER", "Volviendo al menu principal")
	else:
		get_tree().change_scene_to_file("res://MenuPrincipal.tscn")

func _mostrar_flash_parry(es_fuerte: bool) -> void:
	if not flash_dano:
		return
	if tw_dano and tw_dano.is_valid():
		tw_dano.kill()
	flash_dano.color = Color(0.92, 0.91, 0.88, 0.22 if es_fuerte else 0.10)
	tw_dano = create_tween()
	tw_dano.tween_property(flash_dano, "color:a", 0.0, 0.2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _mostrar_flash() -> void:
	if not flash_dano:
		return
	if tw_dano and tw_dano.is_valid():
		tw_dano.kill()
	var a_act := flash_dano.color.a
	var a_nuevo := clampf(maxf(a_act + 0.14, 0.28), 0.28, 0.50)
	flash_dano.color = Color(0.88, 0.14, 0.12, a_nuevo)
	tw_dano = create_tween()
	tw_dano.tween_interval(0.10)
	tw_dano.tween_property(flash_dano, "color:a", 0.0, 0.65).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _on_sangrado(on: bool) -> void:
	if sangrado_panel:
		sangrado_panel.visible = on and not modo_pacifico

func actualizar_horda(num: int, restantes: int) -> void:
	if label_horda:
		label_horda.text = "HORDA %d" % num
	if label_restantes:
		label_restantes.text = "Enemigos restantes: %d" % restantes

func mostrar_estado(titulo: String, detalle: String) -> void:
	if label_horda:
		label_horda.text = titulo
	if label_restantes:
		label_restantes.text = detalle

func _on_municion(act: int, max_v: int, rec: bool) -> void:
	if preview_arma:
		preview_arma.actualizar_municion(act, max_v, rec)
