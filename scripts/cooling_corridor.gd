class_name CoolingCorridor
extends Node3D
@export_group("Spawners de Enemigos")
@export var spawner_scrapper: PackedScene
@export var spawner_torreta: PackedScene
@export var total_oleadas_reactor: int = 2
@onready var hud: HUD = get_node_or_null("HUD") as HUD
@onready var barrera_evacuacion: StaticBody3D = get_node_or_null("SectorReactor/BarreraEvacuacion")
@onready var luz_reactor: OmniLight3D = get_node_or_null("SectorReactor/LuzNucleo")
@onready var portal: PortalNivel = get_node_or_null("SectorReactor/PortalTP") as PortalNivel
@onready var jugador: Jugador = get_node_or_null("Jugador") as Jugador
var _oleadas: ControladorOleadas
var _pos_respawn: Vector3 = Vector3(0.0, 0.35, 2.0); var _cd_respawn: float = 0.0
var _avisos: Dictionary = {}
func _ready() -> void:
	var ej := get_node_or_null("/root/EstadoJuego")
	if ej:
		ej.pausa_bloqueada = false
		ej.contar_tiempo = true
		ej.registrar_entrada_sector("res://CoolingCorridor.tscn")
	var mj := get_node_or_null("/root/MusicaJuego")
	if mj:
		mj.reproducir("combate", 0.9)
	if portal: portal.activar(false)
	var nodo_pts := get_node_or_null("SectorReactor/PuntosSpawn")
	var pts: Array[Node] = nodo_pts.get_children() if nodo_pts else []
	_oleadas = ControladorOleadas.new(); add_child(_oleadas)
	_oleadas.configurar(spawner_scrapper, spawner_torreta, pts, [], total_oleadas_reactor, 1.1, 3.0, 2.0, "DEFENSA", "GUARDIAS RESTANTES", _generar_oleada)
	_oleadas.estado_cambiado.connect(_mostrar_texto_hud)
	_oleadas.oleada_superada.connect(func(_n: int): _mostrar_texto_hud("ALERTA: NUCLEO INESTABLE", "REFUERZOS ENEMIGOS EN CAMINO..."))
	_oleadas.sector_despejado.connect(_despejar_sector_reactor)
	_conectar_trigger("Triggers/TriggerEntrada", func():
		if not _avisos.has("entrada"):
			_avisos["entrada"] = true
			_mostrar_texto_hud("DUCTO DE MANTENIMIENTO", "MANTEN [CTRL] PARA DESLIZARTE BAJO LA COMPUERTA")
	)
	_conectar_trigger("Triggers/TriggerVapor", func():
		_pos_respawn = Vector3(0.0, 0.35, -19.5)
		if not _avisos.has("vapor"):
			_avisos["vapor"] = true
			_mostrar_texto_hud("ALERTA: VALVULAS DE VAPOR", "SINCRONIZA TU AVANCE ENTRE LOS CHORROS CRIOGENICOS")
	)
	_conectar_trigger("Triggers/TriggerPasarelas", func():
		_pos_respawn = Vector3(0.0, 0.35, -44.2)
		if not _avisos.has("pasarelas"):
			_avisos["pasarelas"] = true
			_mostrar_texto_hud("FOSO CRIOGENICO", "USA EL PAD DE IMPULSO Y SALTO EXTENDIDO [CTRL + ESPACIO]")
	)
	_conectar_trigger("Triggers/TriggerReactor", func(): _pos_respawn = Vector3(0.0, 5.2, -79.5); _oleadas.iniciar())
	_conectar_trigger("Sector3_FosoPasarelas/ZonaToxicaFoso", func(): _respawnear_jugador(jugador))
	_mostrar_texto_hud("SECTOR 02: ENFRIAMIENTO", "ATRAVIESA LOS DUCTOS HACIA EL NUCLEO")
func _physics_process(delta: float) -> void:
	if _cd_respawn > 0.0: _cd_respawn = maxf(0.0, _cd_respawn - delta)
	if jugador and not jugador.muerto and jugador.global_position.y < -1.6:
		_respawnear_jugador(jugador)
func _respawnear_jugador(j: Jugador) -> void:
	if _cd_respawn > 0.0 or not j: return
	var ej := get_node_or_null("/root/EstadoJuego")
	if ej:
		if not ej.respawnear_jugador_en(j, _pos_respawn, 10.0):
			return
	else:
		if j.muerto: return
		j.cancelar_deslizamiento(); j.velocity = Vector3.ZERO
		j.global_position = _pos_respawn; j.rotation.y = 0.0
		if j.hp > 15.0: j.recibir_dano(10.0)
	_cd_respawn = 0.45
	_mostrar_texto_hud("CAIDA EN EL FOSO CRIOGENICO", "REINICIADO EN EL ULTIMO CHECKPOINT")
func _generar_oleada(num: int, scrap: PackedScene, torr: PackedScene) -> Array[Dictionary]:
	var q: Array[Dictionary] = []
	for i in range(2 + num): q.append({"escena": scrap, "piso": 1})
	for i in range(num): q.append({"escena": torr, "piso": 1})
	return q
func _despejar_sector_reactor() -> void:
	_mostrar_texto_hud("NUCLEO ESTABILIZADO", "PORTAL DE EXTRACCION ACTIVO")
	if barrera_evacuacion: barrera_evacuacion.collision_layer = 0; barrera_evacuacion.visible = false
	if luz_reactor: luz_reactor.light_color = Color(0.15, 0.95, 0.7); luz_reactor.light_energy = 3.5
	if portal: portal.activar(true)
func _conectar_trigger(ruta: String, metodo: Callable) -> void:
	var trig := get_node_or_null(ruta) as Area3D
	if trig:
		trig.collision_layer = 4; trig.collision_mask = 8
		trig.body_entered.connect(func(body: Node3D): if body.is_in_group("jugador"): metodo.call())
func _mostrar_texto_hud(titulo: String, detalle: String) -> void:
	if hud: hud.mostrar_estado(titulo, detalle)
