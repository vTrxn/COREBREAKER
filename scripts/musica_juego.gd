extends Node

const PISTAS: Dictionary = {
	"menu": {
		"ruta": "res://audio/musica_menu.mp3",
		"db": -10.0,
		"fin_util": 178.0,
		"cruce_bucle": 1.6,
	},
	"combate": {
		"ruta": "res://audio/musica_combate.mp3",
		"db": -8.5,
		"fin_util": 179.4,
		"cruce_bucle": 1.2,
	},
	"jefe": {
		"ruta": "res://audio/musica_jefe.mp3",
		"db": -7.5,
		"fin_util": 179.5,
		"cruce_bucle": 1.2,
	},
	"final": {
		"ruta": "res://audio/musica_final.mp3",
		"db": -8.5,
		"fin_util": 176.2,
		"cruce_bucle": 2.0,
	},
}

var _canal_a: AudioStreamPlayer
var _canal_b: AudioStreamPlayer
var _usa_a: bool = true
var _nivel_a: float = 0.0
var _nivel_b: float = 0.0
var _db_base_a: float = -10.0
var _db_base_b: float = -10.0

var _pista_actual: String = ""
var _db_actual: float = -10.0
var _en_cruce: bool = false
var _tw_cruce: Tween = null
var _tw_db: Tween = null

var _volumen_usuario: float = 1.0
var _pausa_atten_db: float = 0.0
var _extra_atten_db: float = 0.0
var _extra_atten_objetivo: float = 0.0
var _cache_streams: Dictionary = {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_canal_a = _crear_canal("CanalMusicaA")
	_canal_b = _crear_canal("CanalMusicaB")
	var ej := get_node_or_null("/root/EstadoJuego")
	if ej and "volumen_musica" in ej:
		_volumen_usuario = clampf(float(ej.volumen_musica), 0.0, 1.0)

func _crear_canal(nombre: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.name = nombre
	p.bus = "Master"
	p.volume_db = -80.0
	add_child(p)
	return p

func _process(delta: float) -> void:
	var obj_pausa := -6.5 if get_tree().paused else 0.0
	_pausa_atten_db = lerpf(_pausa_atten_db, obj_pausa, clampf(delta * 6.5, 0.0, 1.0))
	_extra_atten_db = lerpf(_extra_atten_db, _extra_atten_objetivo, clampf(delta * 3.5, 0.0, 1.0))

	if not _pista_actual.is_empty() and not _en_cruce and PISTAS.has(_pista_actual):
		var activo := _canal_a if _usa_a else _canal_b
		if activo and activo.playing:
			var cfg: Dictionary = PISTAS[_pista_actual]
			var fin_util := float(cfg["fin_util"])
			var cruce_bucle := float(cfg["cruce_bucle"])
			if activo.get_playback_position() >= fin_util - cruce_bucle:
				_iniciar_cruce(_pista_actual, _db_actual, cruce_bucle)

	_aplicar_volumen_canal(_canal_a, _nivel_a, _db_base_a)
	_aplicar_volumen_canal(_canal_b, _nivel_b, _db_base_b)

func reproducir(clave: String, dur_cruce: float = 1.2, db_override: float = NAN, reiniciar: bool = false) -> void:
	if not PISTAS.has(clave):
		return
	var cfg: Dictionary = PISTAS[clave]
	var db_obj := float(cfg["db"]) if is_nan(db_override) else db_override
	_extra_atten_objetivo = 0.0

	var activo := _canal_a if _usa_a else _canal_b
	if clave == _pista_actual and not reiniciar and activo and activo.playing:
		_db_actual = db_obj
		_ajustar_db_activo(db_obj, maxf(0.25, dur_cruce))
		return

	_pista_actual = clave
	_db_actual = db_obj
	_iniciar_cruce(clave, db_obj, maxf(0.05, dur_cruce))

func detener(dur_fade: float = 1.8) -> void:
	_pista_actual = ""
	_extra_atten_objetivo = 0.0
	_cancelar_tweens()
	_en_cruce = true
	_tw_cruce = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tw_cruce.tween_property(self, "_nivel_a", 0.0, maxf(0.05, dur_fade))
	_tw_cruce.tween_property(self, "_nivel_b", 0.0, maxf(0.05, dur_fade))
	_tw_cruce.chain().tween_callback(func():
		if _canal_a:
			_canal_a.stop()
		if _canal_b:
			_canal_b.stop()
		_en_cruce = false
	)

func atenuar_temporal(db: float) -> void:
	_extra_atten_objetivo = clampf(db, -24.0, 6.0)

func set_volumen_usuario(val: float) -> void:
	_volumen_usuario = clampf(val, 0.0, 1.0)
	_aplicar_volumen_canal(_canal_a, _nivel_a, _db_base_a)
	_aplicar_volumen_canal(_canal_b, _nivel_b, _db_base_b)

func pista_actual() -> String:
	return _pista_actual

func _obtener_stream(clave: String) -> AudioStream:
	if _cache_streams.has(clave):
		return _cache_streams[clave] as AudioStream
	var ruta: String = PISTAS[clave]["ruta"]
	var res := load(ruta) as AudioStream
	if res is AudioStreamMP3:
		(res as AudioStreamMP3).loop = true
	if res:
		_cache_streams[clave] = res
	return res

func _iniciar_cruce(clave: String, db_obj: float, dur: float) -> void:
	var st := _obtener_stream(clave)
	if not st:
		return
	_cancelar_tweens()
	_en_cruce = true

	var nuevo_es_a := not _usa_a
	var canal_nuevo := _canal_a if nuevo_es_a else _canal_b
	var canal_viejo := _canal_b if nuevo_es_a else _canal_a

	if nuevo_es_a:
		_db_base_a = db_obj
		_nivel_a = 0.0
	else:
		_db_base_b = db_obj
		_nivel_b = 0.0

	canal_nuevo.stream = st
	canal_nuevo.volume_db = -80.0
	canal_nuevo.play(0.0)
	_usa_a = nuevo_es_a

	var prop_nuevo := "_nivel_a" if nuevo_es_a else "_nivel_b"
	var prop_viejo := "_nivel_b" if nuevo_es_a else "_nivel_a"

	_tw_cruce = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tw_cruce.tween_property(self, prop_nuevo, 1.0, dur)
	_tw_cruce.tween_property(self, prop_viejo, 0.0, dur)
	_tw_cruce.chain().tween_callback(func():
		if canal_viejo:
			canal_viejo.stop()
		_en_cruce = false
	)

func _ajustar_db_activo(db_obj: float, dur: float) -> void:
	if _tw_db and _tw_db.is_valid():
		_tw_db.kill()
	var prop := "_db_base_a" if _usa_a else "_db_base_b"
	_tw_db = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tw_db.tween_property(self, prop, db_obj, dur)

func _cancelar_tweens() -> void:
	if _tw_cruce and _tw_cruce.is_valid():
		_tw_cruce.kill()
	if _tw_db and _tw_db.is_valid():
		_tw_db.kill()

func _aplicar_volumen_canal(canal: AudioStreamPlayer, nivel: float, db_base: float) -> void:
	if not canal:
		return
	if nivel <= 0.0005 or _volumen_usuario <= 0.001:
		canal.volume_db = -80.0
		return
	var gain_db := linear_to_db(nivel * _volumen_usuario)
	canal.volume_db = clampf(db_base + gain_db + _pausa_atten_db + _extra_atten_db, -80.0, 6.0)
