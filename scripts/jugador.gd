class_name Jugador
extends CharacterBody3D

signal cambio_salud(actual: float, maxima: float)
signal alerta_sangrado(activo: bool)
signal dano_infligido(cantidad: float)
signal dano_recibido(cantidad: float, origen: Vector3)
signal cambio_dash(cd_actual: float, cd_max: float)

const CD_DASH_MAX := 0.85
const DUR_DASH := 0.16
const VEL_DASH := 13.5

@export var hp_max: float = 100.0
@export var vel_mov: float = 6.5
@export var fuerza_salto: float = 6.5
@export var grav: float = 14.0
@export var mouse_sens: float = 0.002

@onready var cam: Camera3D = $Camera3D
@onready var col: CollisionShape3D = $CollisionShape3D
@onready var arma: ArmaJugador = $Camera3D/Arma
@onready var audio_p: AudioJugador = $AudioJugador
@onready var sis_eventos: SistemaEventos = get_tree().get_first_node_in_group("sistema_eventos") as SistemaEventos
@onready var parry_b: BrazoParry = $Camera3D/BrazoParry
@onready var espada: EspadaJugador = get_node_or_null("Camera3D/Espada") as EspadaJugador

var hp: float = 100.0
var t_quieto: float = 0.0
var cd_dash: float = 0.0
var t_dash: float = 0.0
var dir_dash: Vector3 = Vector3.FORWARD
var t_invul_parry: float = 0.0
var muerto: bool = false
var modo_pacifico: bool = false
var nivel_combo: int = 0

var deslizando: bool = false
var altura_normal: float = 1.8
var altura_slide: float = 0.8
var cam_y_normal: float = 1.6
var cam_y_slide: float = 0.75
var vel_slide_impulso: float = 11.2

var _estaba_en_piso: bool = true
var _estaba_sangrando: bool = false
var _trauma: float = 0.0
var _t_shake: float = 0.0
var _fov_base: float = 75.0
var _fov_extra: float = 0.0

func _ready() -> void:
	hp = hp_max
	if cam:
		_fov_base = cam.fov
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if col and col.shape:
		col.shape = col.shape.duplicate()
	if has_node("ModeloJugador"):
		for m in $ModeloJugador.find_children("*", "VisualInstance3D", true, false):
			if m.name in ["Guante_D", "Antebrazo_D", "Brazalete_D"]:
				m.reparent(arma, true)
			else:
				m.layers = 2
	var ej := get_node_or_null("/root/EstadoJuego")
	if ej:
		mouse_sens = ej.sensibilidad_mouse
		ej.configuracion_cambiada.connect(_sincronizar_config)
	cambio_salud.emit(hp, hp_max)
	cambio_dash.emit(0.0, CD_DASH_MAX)

func _sincronizar_config() -> void:
	var ej := get_node_or_null("/root/EstadoJuego")
	if ej:
		mouse_sens = ej.sensibilidad_mouse

func establecer_modo_pacifico(activo: bool) -> void:
	modo_pacifico = activo
	t_quieto = 0.0
	_estaba_sangrando = false
	alerta_sangrado.emit(false)
	if arma:
		arma.visible = not activo
		arma.set_process(not activo)
		arma.set_process_unhandled_input(not activo)
	if parry_b:
		parry_b.visible = not activo
		parry_b.set_physics_process(not activo)
	if espada:
		espada.visible = not activo
		espada.set_process(not activo)

func _unhandled_input(event: InputEvent) -> void:
	var ej := get_node_or_null("/root/EstadoJuego")
	if ej and ej.intro_activa:
		return
	if not muerto and event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * mouse_sens)
		cam.rotation.x = clampf(cam.rotation.x - event.relative.y * mouse_sens, -1.55, 1.55)

func _physics_process(delta: float) -> void:
	if muerto:
		return
	var ej := get_node_or_null("/root/EstadoJuego")
	if ej and ej.intro_activa:
		velocity.x = 0.0
		velocity.z = 0.0
		if not is_on_floor():
			velocity.y -= grav * delta
		move_and_slide()
		return

	var en_piso := is_on_floor()
	if not en_piso:
		velocity.y -= grav * delta

	if modo_pacifico:
		t_quieto = 0.0
		if _estaba_sangrando:
			_estaba_sangrando = false
			alerta_sangrado.emit(false)
	else:
		t_quieto += delta
		var sangrando := t_quieto > 15.0
		if sangrando != _estaba_sangrando:
			_estaba_sangrando = sangrando
			alerta_sangrado.emit(sangrando)
		if sangrando:
			recibir_dano(2.0 * delta)

	var cd_prev := cd_dash
	cd_dash = maxf(0.0, cd_dash - delta)
	if cd_prev != cd_dash:
		cambio_dash.emit(cd_dash, CD_DASH_MAX)
	t_invul_parry = maxf(0.0, t_invul_parry - delta)

	var in_dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var dir := (transform.basis * Vector3(in_dir.x, 0.0, in_dir.y)).normalized()

	var quiere_deslizar := Input.is_action_pressed("deslizar") and not modo_pacifico
	var bloqueado_arriba := deslizando and col and col.shape is CapsuleShape3D and test_move(global_transform, Vector3(0.0, altura_normal - altura_slide, 0.0))

	if not modo_pacifico and Input.is_action_just_pressed("dash") and cd_dash <= 0.0:
		cd_dash = CD_DASH_MAX
		t_dash = DUR_DASH
		dir_dash = dir if dir.length_squared() > 0.01 else -transform.basis.z
		dir_dash.y = 0.0
		dir_dash = dir_dash.normalized()
		if not bloqueado_arriba:
			deslizando = false
		velocity.x = dir_dash.x * VEL_DASH
		velocity.z = dir_dash.z * VEL_DASH
		_fov_extra = maxf(_fov_extra, 8.5)
		cambio_dash.emit(cd_dash, CD_DASH_MAX)
		if audio_p:
			audio_p.dash()

	if (quiere_deslizar or bloqueado_arriba) and en_piso and t_dash <= 0.0:
		if not deslizando:
			deslizando = true
			var d_slide := dir if dir.length_squared() > 0.01 else -transform.basis.z
			if not bloqueado_arriba and in_dir.length_squared() > 0.01:
				velocity.x = d_slide.x * vel_slide_impulso
				velocity.z = d_slide.z * vel_slide_impulso
				if audio_p:
					audio_p.dash()
	elif not bloqueado_arriba:
		deslizando = false

	if col and col.shape is CapsuleShape3D:
		var cap := col.shape as CapsuleShape3D
		var target_h := altura_slide if deslizando else altura_normal
		cap.height = target_h
		col.position.y = target_h * 0.5

	cam.position.y = lerpf(cam.position.y, cam_y_slide if deslizando else cam_y_normal, delta * 15.0)
	_mover_horizontal(delta, dir, en_piso)

	if Input.is_action_just_pressed("saltar") and en_piso and not bloqueado_arriba:
		if deslizando:
			velocity.y = fuerza_salto * 1.15
			var vh_jump := Vector2(velocity.x, velocity.z)
			if vh_jump.length() > 0.1:
				vh_jump = vh_jump.normalized() * vel_slide_impulso
				velocity.x = vh_jump.x
				velocity.z = vh_jump.y
			_fov_extra = maxf(_fov_extra, 5.5)
			deslizando = false
		else:
			velocity.y = fuerza_salto
		if audio_p:
			audio_p.salto()

	_actualizar_camara_efectos(delta, in_dir.x)

	var moviendo := en_piso and dir.length_squared() > 0.01 and Vector2(velocity.x, velocity.z).length() > 0.5 and not deslizando and t_dash <= 0.0
	if audio_p:
		audio_p.actualizar(moviendo, hp, hp_max)

	if not modo_pacifico:
		if Input.is_action_pressed("disparo_primario") and arma:
			arma.intentar_disparar(self)
		if Input.is_action_just_pressed("disparo_secundario") and arma:
			arma.intentar_disparo_secundario(self)
		if Input.is_action_just_pressed("parry") and parry_b:
			parry_b.ejecutar_parry()
		if Input.is_action_just_pressed("espada") and espada:
			espada.ejecutar_corte(self)

	_estaba_en_piso = en_piso
	move_and_slide()

func cancelar_deslizamiento() -> void:
	deslizando = false

func _mover_horizontal(delta: float, dir: Vector3, en_piso: bool) -> void:
	var vh := Vector2(velocity.x, velocity.z)
	var d2 := Vector2(dir.x, dir.z)

	if t_dash > 0.0:
		t_dash = maxf(0.0, t_dash - delta)
		vh = Vector2(dir_dash.x, dir_dash.z) * VEL_DASH
		if t_dash <= 0.0:
			if en_piso and not deslizando:
				vh = d2 * vel_mov if d2.length_squared() > 0.01 else vh.limit_length(vel_mov * 0.45)
			else:
				vh = vh.limit_length(10.5)
		velocity.x = vh.x
		velocity.z = vh.y
		return

	if en_piso:
		if deslizando:
			var vel_gateo := vel_mov * 0.58
			vh = vh.move_toward(d2 * vel_gateo, delta * (6.5 if vh.length() > vel_mov else 28.0))
		else:
			if not _estaba_en_piso:
				if d2.length_squared() > 0.01:
					vh = d2 * minf(vh.length(), vel_mov)
				else:
					vh *= 0.2
			var tasa := 75.0 if d2.length_squared() > 0.01 else 95.0
			vh = vh.move_toward(d2 * vel_mov, delta * tasa)
	elif d2.length_squared() > 0.01:
		if vh.length() <= vel_mov:
			vh = vh.move_toward(d2 * vel_mov, delta * 20.0)
		else:
			vh = vh.normalized().lerp(d2, clampf(delta * 2.4, 0.0, 1.0)).normalized() * vh.length()

	vh = vh.limit_length(16.0)
	velocity.x = vh.x
	velocity.z = vh.y

func _actualizar_camara_efectos(delta: float, strafe_x: float) -> void:
	if not cam:
		return
	var target_fov := _fov_base + _fov_extra
	if deslizando and Vector2(velocity.x, velocity.z).length() > vel_mov:
		target_fov = maxf(target_fov, _fov_base + 4.5)
	cam.fov = lerpf(cam.fov, target_fov, minf(1.0, delta * 12.0))
	_fov_extra = move_toward(_fov_extra, 0.0, delta * 24.0)

	var tilt_objetivo := -strafe_x * (0.045 if deslizando else 0.012)
	if _trauma > 0.001:
		_t_shake += delta * 46.0
		var fuerza := _trauma * _trauma
		cam.h_offset = sin(_t_shake * 1.13) * 0.055 * fuerza
		cam.v_offset = cos(_t_shake * 1.41) * 0.055 * fuerza
		cam.rotation.z = lerpf(cam.rotation.z, tilt_objetivo + sin(_t_shake * 0.87) * 0.032 * fuerza, minf(1.0, delta * 24.0))
		_trauma = maxf(0.0, _trauma - delta * 2.4)
	else:
		cam.h_offset = 0.0
		cam.v_offset = 0.0
		cam.rotation.z = lerpf(cam.rotation.z, tilt_objetivo, minf(1.0, delta * 12.0))

func agregar_trauma(cantidad: float) -> void:
	_trauma = clampf(_trauma + cantidad, 0.0, 1.0)

func notificar_impacto(_pos_hit: Vector3, dmg: float, es_fuerte: bool = false) -> void:
	t_quieto = 0.0
	if _estaba_sangrando:
		_estaba_sangrando = false
		alerta_sangrado.emit(false)
	dano_infligido.emit(dmg)
	if audio_p:
		audio_p.hitmarker(es_fuerte)

func aplicar_parry_jugador(cura: float, dmg: float, pos_hit: Vector3, invul: bool = false) -> void:
	if invul or cura > 0.0:
		t_invul_parry = 0.25
	if cura > 0.0:
		curar(cura)
	notificar_impacto(pos_hit, dmg, invul)

func curar(cantidad: float) -> void:
	hp = clampf(hp + cantidad, 0.0, hp_max)
	cambio_salud.emit(hp, hp_max)
	if sis_eventos:
		sis_eventos.disparar_destello(global_position)

func recibir_dano(cantidad: float, origen: Vector3 = Vector3.INF) -> void:
	if muerto or modo_pacifico or t_invul_parry > 0.0:
		return
	hp = clampf(hp - cantidad, 0.0, hp_max)
	cambio_salud.emit(hp, hp_max)
	var ej := get_node_or_null("/root/EstadoJuego")
	if ej:
		ej.registrar_dano_recibido(cantidad)
	if cantidad >= 1.0:
		if audio_p:
			audio_p.dano()
		agregar_trauma(clampf(cantidad / 36.0, 0.16, 0.55))
		dano_recibido.emit(cantidad, origen)
	if hp <= 0.0:
		muerto = true
		_trauma = 0.0
		_fov_extra = 0.0
		if _estaba_sangrando:
			_estaba_sangrando = false
			alerta_sangrado.emit(false)
		if cam:
			cam.h_offset = 0.0
			cam.v_offset = 0.0
			cam.rotation.z = 0.0
			cam.fov = _fov_base
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		if arma and arma.has_method("cancelar_recarga"):
			arma.cancelar_recarga()
		if audio_p:
			audio_p.actualizar(false, 0.0, hp_max)
		if ej:
			ej.resetear_tiempo()

func registrar_enemigo_muerto(peso: float = 1.0) -> void:
	if espada:
		var mult := 1.25 if nivel_combo >= 2 else 1.0
		espada.registrar_baja(peso * mult)
