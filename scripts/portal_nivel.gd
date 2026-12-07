class_name PortalNivel
extends Area3D

const MODELO_PORTAL: PackedScene = preload("res://modelos/portal_corebreaker.glb")
const SHADER_VORTEX_CODE := """shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

uniform vec4 color_ext : source_color = vec4(0.08, 0.88, 1.0, 1.0);
uniform vec4 color_int : source_color = vec4(0.75, 0.98, 1.0, 1.0);
uniform vec4 color_centro : source_color = vec4(0.03, 0.16, 0.28, 1.0);
uniform float intensidad : hint_range(0.0, 2.0) = 1.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	if (r > 1.0) {
		discard;
	}
	float ang = atan(p.y, p.x);
	float espiral_a = sin(ang * 4.0 - r * 11.0 + TIME * 3.6) * 0.5 + 0.5;
	float espiral_b = sin(ang * 7.0 + r * 16.0 - TIME * 2.4) * 0.5 + 0.5;
	float ondas = sin(r * 18.0 - TIME * 5.2) * 0.5 + 0.5;
	float energia = espiral_a * 0.55 + espiral_b * 0.25 + ondas * 0.20;
	float borde = smoothstep(0.58, 0.98, r);
	float borde_suave = 1.0 - smoothstep(0.92, 1.0, r);
	float nucleo = 1.0 - smoothstep(0.0, 0.42, r);
	vec3 col = mix(color_centro.rgb, color_ext.rgb, energia * 0.72 + borde * 0.85);
	col = mix(col, color_int.rgb, clamp(pow(energia, 2.6) * 0.7 + borde * 0.55 + nucleo * 0.35, 0.0, 1.0));
	float alfa = clamp((0.34 + energia * 0.42 + borde * 0.52) * borde_suave * intensidad, 0.0, 0.94);
	ALBEDO = col * (1.25 + borde * 0.9) * intensidad;
	ALPHA = alfa;
}
"""

@export var escena_destino: String = "res://CoolingCorridor.tscn"
@export var titulo_sector: String = "SECTOR 02: CORREDOR DE ENFRIAMIENTO"
@export var subtitulo: String = "Estabiliza el nucleo de enfriamiento"
@export var radio_portal: float = 1.9
@export var activo: bool = true

static var _shader_vortex_cache: Shader = null

var _disparado: bool = false
var _t: float = 0.0
var _vel_extra: float = 0.0
var _escala_portal: float = 1.0
var _modelo: Node3D
var _anillo_ext: Node3D
var _anillo_int: Node3D
var _nucleo_emis: MeshInstance3D
var _mat_estado: StandardMaterial3D
var _vortex: MeshInstance3D
var _mat_vortex: ShaderMaterial
var _pts: CPUParticles3D
var _luz: OmniLight3D

func _ready() -> void:
	collision_layer = 4
	collision_mask = 8
	_escala_portal = clampf(radio_portal / 1.9, 0.88, 1.12)

	var col := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = 1.65 * _escala_portal
	sh.height = 3.8 * _escala_portal
	col.shape = sh
	col.position = Vector3(0.0, 1.9 * _escala_portal, 0.0)
	add_child(col)

	if MODELO_PORTAL:
		_modelo = MODELO_PORTAL.instantiate() as Node3D
		_modelo.scale = Vector3.ONE * _escala_portal
		add_child(_modelo)
		_anillo_ext = _modelo.find_child("Anillo_Exterior", true, false) as Node3D
		_anillo_int = _modelo.find_child("Anillo_Interior", true, false) as Node3D
		_nucleo_emis = _modelo.find_child("Nucleo_Emisivo", true, false) as MeshInstance3D
		if _nucleo_emis and _nucleo_emis.mesh and _nucleo_emis.mesh.get_surface_count() > 0:
			var base_mat := _nucleo_emis.get_active_material(0)
			if base_mat is StandardMaterial3D:
				_mat_estado = (base_mat as StandardMaterial3D).duplicate() as StandardMaterial3D
			else:
				_mat_estado = StandardMaterial3D.new()
				_mat_estado.emission_enabled = true
			_nucleo_emis.set_surface_override_material(0, _mat_estado)

	if not _shader_vortex_cache:
		_shader_vortex_cache = Shader.new()
		_shader_vortex_cache.code = SHADER_VORTEX_CODE
	_mat_vortex = ShaderMaterial.new()
	_mat_vortex.shader = _shader_vortex_cache

	var quad := QuadMesh.new()
	var diam := 2.74 * _escala_portal
	quad.size = Vector2(diam, diam)
	_vortex = MeshInstance3D.new()
	_vortex.mesh = quad
	_vortex.material_override = _mat_vortex
	_vortex.position = Vector3(0.0, 2.14 * _escala_portal, 0.0)
	_vortex.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_vortex)

	_pts = CPUParticles3D.new()
	_pts.amount = 34
	_pts.lifetime = 1.35
	var pm := SphereMesh.new()
	pm.radius = 0.055
	pm.height = 0.11
	var pmat := StandardMaterial3D.new()
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.albedo_color = Color(0.32, 0.96, 1.0, 0.92)
	pm.material = pmat
	_pts.mesh = pm
	_pts.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_pts.emission_ring_radius = 1.48 * _escala_portal
	_pts.emission_ring_inner_radius = 0.95 * _escala_portal
	_pts.emission_ring_height = 0.25
	_pts.direction = Vector3.UP
	_pts.spread = 10.0
	_pts.gravity = Vector3.ZERO
	_pts.initial_velocity_min = 1.6
	_pts.initial_velocity_max = 3.1
	_pts.position = Vector3(0.0, 0.22 * _escala_portal, 0.0)
	add_child(_pts)

	_luz = OmniLight3D.new()
	_luz.name = "LuzSalida"
	_luz.light_color = Color(0.14, 0.92, 1.0)
	_luz.light_energy = 3.4
	_luz.omni_range = 9.0
	_luz.position = Vector3(0.0, 2.14 * _escala_portal, 0.35)
	add_child(_luz)

	body_entered.connect(_on_body_entered)
	activar(activo)

func activar(estado: bool = true) -> void:
	activo = estado
	set_deferred("monitoring", estado)
	if _vortex:
		_vortex.visible = estado
	if _pts:
		_pts.emitting = estado
	if _mat_estado:
		if estado:
			_mat_estado.albedo_color = Color(0.14, 0.92, 1.0)
			_mat_estado.emission = Color(0.14, 0.92, 1.0)
			_mat_estado.emission_energy_multiplier = 4.8
		else:
			_mat_estado.albedo_color = Color(0.85, 0.48, 0.08)
			_mat_estado.emission = Color(0.85, 0.48, 0.08)
			_mat_estado.emission_energy_multiplier = 0.7
	if _luz:
		_luz.visible = true
		if estado:
			_luz.light_color = Color(0.14, 0.92, 1.0)
			_luz.light_energy = 3.4
		else:
			_luz.light_color = Color(0.92, 0.56, 0.12)
			_luz.light_energy = 0.8

func _process(delta: float) -> void:
	_t += delta
	if _vel_extra > 0.0:
		_vel_extra = move_toward(_vel_extra, 0.0, delta * 3.0)
	var vel_ext := (0.85 + _vel_extra) if activo else 0.10
	var vel_int := (-1.95 - _vel_extra * 1.6) if activo else -0.18
	if _anillo_ext:
		_anillo_ext.rotate_z(delta * vel_ext)
	if _anillo_int:
		_anillo_int.rotate_z(delta * vel_int)
	if _luz:
		if activo:
			_luz.light_energy = 3.4 + sin(_t * 4.5) * 0.65 + _vel_extra * 0.8
		else:
			_luz.light_energy = 0.75 + sin(_t * 2.0) * 0.15

func _on_body_entered(body: Node3D) -> void:
	if not activo or _disparado or not body.is_in_group("jugador"):
		return
	if "muerto" in body and body.muerto:
		return
	var tn := get_node_or_null("/root/TransicionNivel")
	if tn and tn.has_method("esta_ocupado") and tn.esta_ocupado():
		return
	_disparado = true
	_vel_extra = 5.5
	var ej := get_node_or_null("/root/EstadoJuego")
	if ej:
		ej.guardar_estado_jugador(body)
	if _luz:
		_luz.light_energy = 7.5
	if tn and tn.has_method("viajar_a"):
		tn.viajar_a(escena_destino, titulo_sector, subtitulo)
	else:
		get_tree().change_scene_to_file(escena_destino)
