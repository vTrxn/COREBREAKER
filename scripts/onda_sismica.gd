class_name OndaSismica
extends Node3D

@export var radio_inicial: float = 1.4
@export var radio_max: float = 15.5
@export var velocidad: float = 11.5
@export var grosor_hit: float = 1.15
@export var altura_hit: float = 1.05
@export var dmg: float = 22.0
@export var color_onda: Color = Color(1.0, 0.62, 0.12, 0.92)

var _radio: float = 1.4
var _golpeo_jugador: bool = false
var _mesh: MeshInstance3D = null
var _mat: StandardMaterial3D = null
var _luz: OmniLight3D = null

func _ready() -> void:
	_radio = radio_inicial
	_mat = StandardMaterial3D.new()
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat.albedo_color = color_onda

	var torus := TorusMesh.new()
	torus.inner_radius = 0.88
	torus.outer_radius = 1.0
	torus.rings = 32
	torus.ring_segments = 10
	torus.material = _mat

	_mesh = MeshInstance3D.new()
	_mesh.mesh = torus
	_mesh.position.y = 0.22
	add_child(_mesh)

	_luz = OmniLight3D.new()
	_luz.light_color = Color(color_onda.r, color_onda.g, color_onda.b)
	_luz.light_energy = 4.5
	_luz.omni_range = 10.0
	_luz.position.y = 0.8
	add_child(_luz)
	_actualizar_escala()

func _physics_process(delta: float) -> void:
	_radio += velocidad * delta
	if _radio >= radio_max:
		queue_free()
		return
	_actualizar_escala()
	var frac := clampf((_radio - radio_inicial) / maxf(0.1, radio_max - radio_inicial), 0.0, 1.0)
	if _mat:
		_mat.albedo_color.a = color_onda.a * (1.0 - frac * frac)
	if _luz:
		_luz.light_energy = lerpf(4.5, 0.0, frac)
	if not _golpeo_jugador:
		var jug := get_tree().get_first_node_in_group("jugador") as Jugador
		if jug and is_instance_valid(jug) and not jug.muerto:
			var d_xz := Vector2(jug.global_position.x - global_position.x, jug.global_position.z - global_position.z).length()
			var dy := jug.global_position.y - global_position.y
			if absf(d_xz - _radio) <= grosor_hit and dy >= -0.5 and dy <= altura_hit:
				_golpeo_jugador = true
				jug.recibir_dano(dmg, global_position)
				var empuje := Vector3(jug.global_position.x - global_position.x, 0.0, jug.global_position.z - global_position.z)
				if empuje.length_squared() > 0.01:
					empuje = empuje.normalized()
					jug.velocity += empuje * 6.5 + Vector3.UP * 3.0

func marcar_jugador_golpeado() -> void:
	_golpeo_jugador = true

func _actualizar_escala() -> void:
	if _mesh:
		_mesh.scale = Vector3(_radio, 0.35, _radio)
