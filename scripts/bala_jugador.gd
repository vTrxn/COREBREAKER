class_name BalaJugador
extends Area3D

@export var vel: float = 135.0
@export var dmg: float = 25.0
@export var rango_max: float = 30.0
@export var escena_particulas: PackedScene = preload("res://ParticulasImpacto.tscn")

var dir: Vector3 = Vector3.FORWARD
var dist_viajada: float = 0.0
var p: CharacterBody3D = null
var impactado: bool = false
var perforaciones: int = 0
var es_fuerte: bool = false
var con_luz_impacto: bool = true
var color_personalizado: Color = Color(0.0, 0.0, 0.0, 0.0)
var _golpeados: Array[RID] = []

func _ready() -> void:
	collision_layer = 2
	collision_mask = 1 | 16
	body_entered.connect(_on_hit)
	var l := get_node_or_null("LuzBala") as OmniLight3D
	var ej := get_node_or_null("/root/EstadoJuego")
	var cal := int(ej.calidad_grafica) if ej else 1
	if l and (not con_luz_impacto or cal == 0):
		l.visible = false
	if color_personalizado.a > 0.01:
		var m := get_node_or_null("MeshCubo") as MeshInstance3D
		if m:
			var mat := StandardMaterial3D.new()
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.albedo_color = color_personalizado
			m.material_override = mat
		if l and l.visible:
			l.light_color = color_personalizado
			l.light_energy = 3.2

func _physics_process(delta: float) -> void:
	if impactado or not is_inside_tree():
		return
	var w3d := get_world_3d()
	if not w3d:
		return
	var pos_ant := global_position
	var paso := vel * delta
	var pos_sig := pos_ant + dir * paso
	var origen_seg := pos_ant
	var espacio := w3d.direct_space_state
	for _i in range(6):
		var query := PhysicsRayQueryParameters3D.create(origen_seg, pos_sig, collision_mask)
		query.collide_with_areas = false
		query.collide_with_bodies = true
		query.hit_from_inside = (_i > 0)
		if not _golpeados.is_empty():
			query.exclude = _golpeados
		var hit := espacio.intersect_ray(query)
		if not hit:
			break
		_procesar_impacto(hit.collider, hit.position, hit.normal)
		if impactado:
			return
		origen_seg = hit.position + dir * 0.02
		if (pos_sig - origen_seg).dot(dir) <= 0.01:
			break
	global_position = pos_sig
	dist_viajada += paso
	if dist_viajada >= rango_max:
		queue_free()

func _on_hit(cuerpo: Node) -> void:
	if not impactado:
		_procesar_impacto(cuerpo, global_position, -dir)

func _procesar_impacto(cuerpo: Node, pos_hit: Vector3, normal_hit: Vector3) -> void:
	if impactado:
		return
	if cuerpo is CollisionObject3D:
		var rid := (cuerpo as CollisionObject3D).get_rid()
		if rid in _golpeados:
			return
		_golpeados.append(rid)

	if cuerpo and cuerpo.is_in_group("enemigos"):
		if cuerpo.has_method("recibir_dano"):
			cuerpo.recibir_dano(dmg)
		if p and p.has_method("notificar_impacto"):
			p.notificar_impacto(pos_hit, dmg, es_fuerte)
		var col := _color_impacto(cuerpo)
		_crear_particulas(pos_hit, normal_hit, col)
		if perforaciones > 0:
			perforaciones -= 1
			dmg *= 0.82
			return
	impactado = true
	queue_free()

func _color_impacto(cuerpo: Node) -> Color:
	if color_personalizado.a > 0.01:
		return color_personalizado
	if cuerpo is Custodio:
		return Color(1.0, 0.72, 0.14, 1.0)
	if cuerpo is ReactorEscudo:
		return Color(1.0, 0.45, 0.12, 1.0)
	if cuerpo is Torreta:
		return Color(0.68, 0.28, 1.0, 1.0)
	return Color(0.15, 1.0, 0.3, 1.0)

func _crear_particulas(pos_hit: Vector3, normal_hit: Vector3, col: Color) -> void:
	if not escena_particulas or not is_inside_tree():
		return
	var cont := get_tree().current_scene if get_tree().current_scene else get_parent()
	if not cont:
		return
	var part := escena_particulas.instantiate() as ParticulasImpacto
	var n := normal_hit if normal_hit.length_squared() > 0.01 else -dir
	var spawn_pos := pos_hit + n * 0.05
	part.position = spawn_pos
	cont.add_child(part)
	part.activar(spawn_pos, n, col, con_luz_impacto)
