class_name AudioJugador
extends Node

@onready var a_salto: AudioStreamPlayer = get_node("../AudioSalto") as AudioStreamPlayer
@onready var a_dash: AudioStreamPlayer = get_node("../AudioDash") as AudioStreamPlayer
@onready var a_pasos: AudioStreamPlayer = get_node("../AudioPasos") as AudioStreamPlayer
@onready var a_dano: AudioStreamPlayer = get_node("../AudioDano") as AudioStreamPlayer

var p: CharacterBody3D = null
var _a_hit: AudioStreamPlayer = null
var _cd_hit: float = 0.0

func _ready() -> void:
	p = get_parent() as CharacterBody3D
	var ej := get_node_or_null("/root/EstadoJuego")
	if ej:
		ej.set_atenuacion_vida(0.0)
	if a_pasos and a_pasos.stream is AudioStreamMP3:
		(a_pasos.stream as AudioStreamMP3).loop = true
	if a_pasos:
		a_pasos.finished.connect(_on_pasos_fin)
	_crear_sonido_hitmarker()

func _exit_tree() -> void:
	var ej := get_node_or_null("/root/EstadoJuego")
	if ej:
		ej.set_atenuacion_vida(0.0)

func _process(delta: float) -> void:
	if _cd_hit > 0.0:
		_cd_hit = maxf(0.0, _cd_hit - delta)

func salto() -> void:
	if a_salto:
		a_salto.play()

func dash() -> void:
	if a_dash:
		a_dash.play()

func dano() -> void:
	if a_dano:
		a_dano.play()

func hitmarker(es_fuerte: bool = false) -> void:
	if not _a_hit or _cd_hit > 0.0:
		return
	_cd_hit = 0.045
	_a_hit.pitch_scale = 1.28 if es_fuerte else randf_range(0.95, 1.08)
	_a_hit.volume_db = -5.5 if es_fuerte else -9.0
	_a_hit.play()

func actualizar(moviendo: bool, hp: float, hp_max: float) -> void:
	var r := clampf(hp / maxf(hp_max, 1.0), 0.0, 1.0)
	var atten_db := lerpf(-10.0, 0.0, clampf(r / 0.45, 0.0, 1.0)) if r > 0.0 else 0.0
	var ej := get_node_or_null("/root/EstadoJuego")
	if ej:
		ej.set_atenuacion_vida(atten_db)
	if a_pasos:
		if moviendo and not a_pasos.playing:
			a_pasos.play()
		elif not moviendo and a_pasos.playing:
			a_pasos.stop()

func _on_pasos_fin() -> void:
	if p and p.get("muerto") != true and p.get("modo_pacifico") != true and p.get("deslizando") != true and p.is_on_floor() and a_pasos and Vector2(p.velocity.x, p.velocity.z).length() > 0.5:
		a_pasos.play()

func _crear_sonido_hitmarker() -> void:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_8_BITS
	wav.mix_rate = 22050
	var n := 760
	var bytes := PackedByteArray()
	bytes.resize(n)
	for i in range(n):
		var env := exp(-float(i) / 145.0)
		var sig := (sin(float(i) * 0.48) * 0.65 + sin(float(i) * 0.92) * 0.35) * env * 95.0
		bytes[i] = int(clampf(sig, -127.0, 127.0)) & 0xFF
	wav.data = bytes
	_a_hit = AudioStreamPlayer.new()
	_a_hit.stream = wav
	_a_hit.volume_db = -9.0
	add_child(_a_hit)
