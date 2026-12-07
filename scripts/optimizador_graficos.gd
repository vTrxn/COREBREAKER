class_name OptimizadorGraficos
extends RefCounted

const NOMBRES_CALIDAD: Array[String] = ["BAJA", "MEDIA", "ALTA"]
const ESCALAS_3D: Array[float] = [0.72, 0.86, 1.0]
const LUCES_DINAMICAS_CLAVE := [
	"LuzDisparo", "LuzParry", "LuzEspada", "LuzJugador",
	"LuzEstado", "LuzAlarma", "LuzAviso", "LuzImpacto", "LuzSalida", "LuzNucleo",
]

static func aplicar_global(tree: SceneTree, calidad: int, vsync: bool, fps_max: int) -> void:
	if not tree:
		return
	var c := clampi(calidad, 0, 2)
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_vsync_mode(
			DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED
		)
	Engine.max_fps = maxi(0, fps_max)

	var vp := tree.root
	if vp:
		vp.scaling_3d_scale = ESCALAS_3D[c]
		vp.msaa_3d = Viewport.MSAA_2X if c == 2 else Viewport.MSAA_DISABLED
		vp.mesh_lod_threshold = 2.6 if c == 0 else (1.5 if c == 1 else 1.0)

	var atlas_sz := 512 if c == 0 else (1024 if c == 1 else 2048)
	RenderingServer.directional_shadow_atlas_set_size(atlas_sz, true)

static func aplicar_a_escena(raiz: Node, calidad: int) -> void:
	if not raiz or not is_instance_valid(raiz):
		return
	var c := clampi(calidad, 0, 2)
	var cont_omni := _contar_omnis(raiz)
	_procesar_nodo(raiz, c, cont_omni, false)

static func aplicar_a_subarbol(nodo: Node, tree: SceneTree = null) -> void:
	if not nodo or not is_instance_valid(nodo):
		return
	var t := tree if tree else (nodo.get_tree() if nodo.is_inside_tree() else null)
	var ej := t.root.get_node_or_null("EstadoJuego") if t and t.root else null
	var cal := clampi(int(ej.calidad_grafica), 0, 2) if ej else 1
	var raiz := t.current_scene if t and t.current_scene else nodo
	_procesar_nodo(nodo, cal, _contar_omnis(raiz), false)

static func _contar_omnis(nodo: Node) -> int:
	var n := 1 if nodo is OmniLight3D else 0
	for ch in nodo.get_children():
		n += _contar_omnis(ch)
	return n

static func _procesar_nodo(nodo: Node, c: int, total_omnis: int, en_entidad_activa: bool) -> void:
	var es_entidad := en_entidad_activa or nodo.is_in_group("jugador") or nodo.is_in_group("enemigos") or nodo.name in ["Jugador", "Custodio", "CustodioSilueta"]

	if nodo is WorldEnvironment:
		var env := (nodo as WorldEnvironment).environment
		if env:
			if not env.has_meta("_opt_glow"):
				env.set_meta("_opt_glow", env.glow_enabled)
				env.set_meta("_opt_bloom", env.glow_bloom)
			var orig_glow := bool(env.get_meta("_opt_glow"))
			var orig_bloom := float(env.get_meta("_opt_bloom"))
			if c == 0:
				env.glow_enabled = false
			elif c == 1:
				env.glow_enabled = orig_glow
				env.glow_bloom = minf(orig_bloom, 0.05)
			else:
				env.glow_enabled = orig_glow
				env.glow_bloom = orig_bloom

	elif nodo is DirectionalLight3D:
		var dl := nodo as DirectionalLight3D
		if not dl.has_meta("_opt_shadow"):
			dl.set_meta("_opt_shadow", dl.shadow_enabled)
			dl.set_meta("_opt_dist", dl.directional_shadow_max_distance)
		var orig_sh := bool(dl.get_meta("_opt_shadow"))
		var orig_dist := float(dl.get_meta("_opt_dist"))
		dl.shadow_enabled = false if c == 0 else orig_sh
		dl.directional_shadow_max_distance = 36.0 if c == 1 else orig_dist

	elif nodo is OmniLight3D:
		var ol := nodo as OmniLight3D
		var es_clave := es_entidad or (ol.name in LUCES_DINAMICAS_CLAVE) or ol.name.begins_with("LuzLore")
		if not ol.has_meta("_opt_vis"):
			ol.set_meta("_opt_vis", ol.visible)
			ol.set_meta("_opt_sh", ol.shadow_enabled)
		if not es_clave:
			ol.shadow_enabled = false if c < 2 else bool(ol.get_meta("_opt_sh"))
			ol.distance_fade_enabled = true
			if c == 0:
				ol.distance_fade_begin = 11.5
				ol.distance_fade_length = 5.5
				var apagar_decor := total_omnis > 12 and ol.omni_range <= 5.2 and ol.light_energy <= 2.2
				ol.visible = false if apagar_decor else bool(ol.get_meta("_opt_vis"))
			elif c == 1:
				ol.distance_fade_begin = 21.0
				ol.distance_fade_length = 8.0
				ol.visible = bool(ol.get_meta("_opt_vis"))
			else:
				ol.distance_fade_begin = 34.0
				ol.distance_fade_length = 10.0
				ol.visible = bool(ol.get_meta("_opt_vis"))

	elif nodo is CPUParticles3D:
		var cp := nodo as CPUParticles3D
		if not cp.has_meta("_opt_amt"):
			cp.set_meta("_opt_amt", cp.amount)
		var orig_amt := int(cp.get_meta("_opt_amt"))
		var mult := 0.45 if c == 0 else (0.75 if c == 1 else 1.0)
		var nuevo := maxi(6, int(roundf(float(orig_amt) * mult)))
		if cp.amount != nuevo:
			cp.amount = nuevo

	elif nodo is MeshInstance3D and not es_entidad:
		var mi := nodo as MeshInstance3D
		if not mi.has_meta("_opt_vis_end"):
			mi.set_meta("_opt_vis_end", mi.visibility_range_end)
			mi.set_meta("_opt_cast", mi.cast_shadow)
		var orig_end := float(mi.get_meta("_opt_vis_end"))
		var orig_cast := int(mi.get_meta("_opt_cast"))
		if orig_end > 0.0:
			var mult_v := 0.65 if c == 0 else (0.85 if c == 1 else 1.0)
			mi.visibility_range_end = orig_end * mult_v
		if c == 0:
			var aabb := mi.get_aabb()
			if orig_end > 0.0 or aabb.size.length() < 3.6:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		else:
			mi.cast_shadow = orig_cast as GeometryInstance3D.ShadowCastingSetting

	for ch in nodo.get_children():
		_procesar_nodo(ch, c, total_omnis, es_entidad)
