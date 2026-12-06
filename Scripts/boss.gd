extends Area3D

@export var cena_tiro: PackedScene = preload("res://Scenes/EnemyBullet.tscn")
@export var cena_laser: PackedScene = preload("res://Scenes/lazer.tscn")

@export var vida_maxima: float = 50.0
@export var vida_modo_raiva: float = 25.0
@export var multiplicador_raiva: float = 1.5
@export var cor_modo_raiva: Color = Color(1.0, 0.55, 0.55, 1.0)
@export var intensidade_emissao_raiva: float = 0.35

@export var cooldown_tiro: float = 0.9
@export var espessura_laser: float = 0.25
@export var atraso_primeiro_laser: float = 16.5
@export var tempo_laser_ligado: float = 2.0
@export var tempo_laser_desligado: float = 4.0
@export var tempo_aviso_laser: float = 0.7
@export var forca_tremor_aviso_laser: float = 0.08
@export var velocidade_tiro: float = 22.0
@export var rotacao_local_laser_deg: Vector3 = Vector3(90.0, 0.0, 0.0)

@export var multiplicador_alcance_laser: float = 7.2
@export_enum("X", "Y", "Z") var eixo_alcance_laser: String = "Y"
@export var delay_seguimento_vertical: float = 1.5
@export var suavizacao_vertical: float = 2.2
@export var velocidade_maxima_vertical: float = 2.8
@export var limite_vertical_laser: float = 2.5
@export var margem_colisao_parede: float = 0.05

@export_group("Audio do Boss")
@export var som_tiro_stream: AudioStream = preload("res://sounds/Enemy_shot.wav")
@export var variacao_pitch_tiro: float = 0.05
@export var som_morte_stream: AudioStream = preload("res://sounds/BossDeath.wav")
@export var caminho_som_laser: String = "res://sounds/laser.wav"
@export var esticar_som_na_duracao_laser: bool = true
@export var pitch_min_laser: float = 0.25
@export var pitch_max_laser: float = 4.0

@export var numero_fase_boss: int = 3
@export var duracao_clarear_morte: float = 1.4
@export var tempo_tela_branca_morte: float = 2.0
@export var forca_tremor_morte: float = 16.0
@export var cena_apos_derrotar_boss: String = "res://Scenes/cutscene_final.tscn"

@onready var raycast_centro_cima: RayCast3D = $RayCastCentroCima
@onready var raycast_meio_cima: RayCast3D = $RayCastMeioCima
@onready var raycast_meio_baixo: RayCast3D = $RayCastMeioBaixo
@onready var raycast_centro_baixo: RayCast3D = $RayCastCentroBaixo
@onready var raycast_centro: RayCast3D = $RayCastCentro

@onready var marker_2_tiros: Marker3D = $Marker2Tiros
@onready var marker_laser_1: Marker3D = $MarkerLaser1
@onready var marker_laser_2: Marker3D = $MarkerLaser2
@onready var marker_tiro_1: Marker3D = $MarkerTiro1
@onready var marker_tiro_2: Marker3D = $MarkerTiro2
@onready var marker_tiro_3: Marker3D = $MarkerTiro3
@onready var marker_tiro_4: Marker3D = $MarkerTiro4

@onready var som_tiro: AudioStreamPlayer = get_node_or_null("SomTiro")
@onready var som_morte: AudioStreamPlayer = get_node_or_null("SomMorte")
@onready var som_laser: AudioStreamPlayer = get_node_or_null("SomLaser")

var _pares_tiro: Array[Dictionary] = []
var _markers_laser: Array[Marker3D] = []
var _lasers_ativos: Array[Dictionary] = []
var _historico_y_player: Array[Dictionary] = []
var _materiais_originais: Array[Dictionary] = []

var _vida_atual: float = 50.0
var _modo_raiva: bool = false
var _derrotado: bool = false
var _tempo_decorrido: float = 0.0
var _timer_ciclo_laser: float = 0.0
var _laser_ligado: bool = false
var _primeiro_laser_disparado: bool = false
var _y_base_boss: float = 0.0
var _offset_tremor_aviso: Vector3 = Vector3.ZERO
var _som_laser_carregado: AudioStream = null

func _ready() -> void:
	_vida_atual = vida_maxima
	_modo_raiva = false
	_derrotado = false
	_tempo_decorrido = 0.0
	_y_base_boss = global_position.y
	_offset_tremor_aviso = Vector3.ZERO
	_historico_y_player.clear()
	_preparar_audios_boss()
	_preparar_materiais_visual()

	_pares_tiro = [
		{"ray": raycast_centro_cima, "marker": marker_tiro_1},
		{"ray": raycast_meio_cima, "marker": marker_tiro_2},
		{"ray": raycast_meio_baixo, "marker": marker_tiro_3},
		{"ray": raycast_centro_baixo, "marker": marker_tiro_4},
		{"ray": raycast_centro, "marker": marker_2_tiros},
	]

	for item in _pares_tiro:
		item["cooldown"] = 0.0

	_markers_laser = [marker_laser_1, marker_laser_2, marker_2_tiros]

	_laser_ligado = false
	_primeiro_laser_disparado = false
	_timer_ciclo_laser = maxf(0.0, atraso_primeiro_laser)

func _preparar_audios_boss() -> void:
	if som_tiro and som_tiro.stream == null and som_tiro_stream != null:
		som_tiro.stream = som_tiro_stream
	if som_morte and som_morte.stream == null and som_morte_stream != null:
		som_morte.stream = som_morte_stream

	if caminho_som_laser != "" and ResourceLoader.exists(caminho_som_laser):
		var res: Resource = load(caminho_som_laser)
		if res is AudioStream:
			_som_laser_carregado = res as AudioStream
			if som_laser and som_laser.stream == null:
				som_laser.stream = _som_laser_carregado

func _tocar_som_tiro_boss() -> void:
	if not is_inside_tree():
		return

	var pitch: float = 1.0
	if variacao_pitch_tiro > 0.0:
		pitch = randf_range(1.0 - variacao_pitch_tiro, 1.0 + variacao_pitch_tiro)

	if som_tiro and is_instance_valid(som_tiro):
		if som_tiro.stream == null and som_tiro_stream != null:
			som_tiro.stream = som_tiro_stream
		if som_tiro.stream != null:
			som_tiro.pitch_scale = pitch
			som_tiro.play()
			return

	if som_tiro_stream != null:
		var player_temp := AudioStreamPlayer.new()
		player_temp.stream = som_tiro_stream
		player_temp.pitch_scale = pitch
		add_child(player_temp)
		player_temp.play()
		player_temp.finished.connect(player_temp.queue_free)

func _tocar_som_morte_boss() -> void:
	if not is_inside_tree():
		return

	var pai_cena: Node = get_tree().current_scene if get_tree().current_scene else get_parent()

	if som_morte and is_instance_valid(som_morte):
		if som_morte.stream == null and som_morte_stream != null:
			som_morte.stream = som_morte_stream
		if som_morte.stream != null:
			if pai_cena and som_morte.get_parent() == self:
				som_morte.reparent(pai_cena)
			som_morte.play()
			if not som_morte.finished.is_connected(som_morte.queue_free):
				som_morte.finished.connect(som_morte.queue_free)
			return

	if som_morte_stream != null and pai_cena:
		var player_temp := AudioStreamPlayer.new()
		player_temp.stream = som_morte_stream
		pai_cena.add_child(player_temp)
		player_temp.play()
		player_temp.finished.connect(player_temp.queue_free)

func _atualizar_som_laser(ligar: bool) -> void:
	if not is_inside_tree():
		return

	var stream_usar: AudioStream = null
	if som_laser and is_instance_valid(som_laser):
		if som_laser.stream == null and _som_laser_carregado != null:
			som_laser.stream = _som_laser_carregado
		stream_usar = som_laser.stream

	if stream_usar == null and _som_laser_carregado != null:
		stream_usar = _som_laser_carregado

	if ligar:
		if stream_usar == null:
			return
		if som_laser and is_instance_valid(som_laser):
			som_laser.stream = stream_usar
			som_laser.stop()

			var pitch: float = 1.0
			var duracao_audio: float = stream_usar.get_length()
			var duracao_laser: float = maxf(0.05, tempo_laser_ligado)

			if esticar_som_na_duracao_laser and duracao_audio > 0.001:
				pitch = clampf(duracao_audio / duracao_laser, pitch_min_laser, pitch_max_laser)

			som_laser.pitch_scale = pitch
			som_laser.play()
	else:
		if som_laser and is_instance_valid(som_laser) and som_laser.playing:
			som_laser.stop()

func _physics_process(delta: float) -> void:
	if _derrotado:
		return

	_tempo_decorrido += delta
	_registrar_y_player()
	_atualizar_seguimento_vertical_boss(delta)
	_processar_raycasts_tiro(delta)
	_processar_ciclo_lasers(delta)

	if _laser_ligado:
		_atualizar_lasers_ativos()

func _preparar_materiais_visual() -> void:
	_materiais_originais.clear()
	var fila: Array[Node] = [self]

	while not fila.is_empty():
		var atual: Node = fila.pop_front()
		for filho in atual.get_children():
			fila.append(filho)

		if atual is MeshInstance3D:
			var mesh_inst: MeshInstance3D = atual as MeshInstance3D
			var mesh: Mesh = mesh_inst.mesh
			if mesh:
				for surf_idx in range(mesh.get_surface_count()):
					var mat_base: Material = mesh_inst.get_surface_override_material(surf_idx)
					if not mat_base:
						mat_base = mesh.surface_get_material(surf_idx)

					if mat_base is StandardMaterial3D:
						var mat_duplicado: StandardMaterial3D = mat_base.duplicate() as StandardMaterial3D
						mesh_inst.set_surface_override_material(surf_idx, mat_duplicado)
						_materiais_originais.append({
							"mat": mat_duplicado,
							"albedo": mat_duplicado.albedo_color,
							"emission_enabled": mat_duplicado.emission_enabled,
							"emission": mat_duplicado.emission,
							"emission_energy": mat_duplicado.emission_energy_multiplier
						})

func _aplicar_visual_modo_raiva() -> void:
	for item in _materiais_originais:
		var mat: StandardMaterial3D = item.get("mat")
		if not mat or not is_instance_valid(mat):
			continue

		var albedo_orig: Color = item.get("albedo", Color.WHITE)
		mat.albedo_color = albedo_orig.lerp(cor_modo_raiva, 0.22)
		mat.emission_enabled = true
		mat.emission = cor_modo_raiva
		mat.emission_energy_multiplier = intensidade_emissao_raiva

func _encontrar_player() -> Node3D:
	var jogadores: Array[Node] = get_tree().get_nodes_in_group("player")
	for node in jogadores:
		if node is Node3D and is_instance_valid(node):
			return node as Node3D

	var raiz: Node = get_tree().current_scene
	if raiz:
		var encontrado: Node = raiz.find_child("*Player*", true, false)
		if encontrado is Node3D:
			return encontrado as Node3D

	return null

func _registrar_y_player() -> void:
	var player: Node3D = _encontrar_player()
	if not player:
		return

	_historico_y_player.append({
		"t": _tempo_decorrido,
		"y": player.global_position.y
	})

	var limite_antigo: float = _tempo_decorrido - maxf(2.0, delay_seguimento_vertical + 1.0)
	while _historico_y_player.size() > 1 and float(_historico_y_player[0]["t"]) < limite_antigo:
		_historico_y_player.remove_at(0)

func _obter_y_player_com_delay() -> Variant:
	if _historico_y_player.is_empty():
		return null

	var alvo_tempo: float = _tempo_decorrido - maxf(0.0, delay_seguimento_vertical)
	if alvo_tempo <= float(_historico_y_player[0]["t"]):
		return _historico_y_player[0]["y"]

	for i in range(_historico_y_player.size() - 1):
		var a: Dictionary = _historico_y_player[i]
		var b: Dictionary = _historico_y_player[i + 1]
		var ta: float = float(a["t"])
		var tb: float = float(b["t"])
		if ta <= alvo_tempo and alvo_tempo <= tb:
			var span: float = maxf(0.0001, tb - ta)
			var peso: float = clampf((alvo_tempo - ta) / span, 0.0, 1.0)
			return lerpf(float(a["y"]), float(b["y"]), peso)

	return _historico_y_player[_historico_y_player.size() - 1]["y"]

func _eh_no_de_parede(obj: Object) -> bool:
	if not obj or not (obj is Node):
		return false
	var atual: Node = obj as Node
	while atual != null:
		var n: String = atual.name.to_lower()
		if n.contains("parede") or n.contains("wall") or n.contains("walss"):
			return true
		if atual.is_in_group("wall") or atual.is_in_group("parede"):
			return true
		atual = atual.get_parent()
	return false

func _colide_com_parede_na_posicao(pos_teste: Vector3) -> bool:
	var space_state: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	if not space_state:
		return false

	for filho in get_children():
		if filho is CollisionShape3D:
			var cs: CollisionShape3D = filho as CollisionShape3D
			if not cs.shape:
				continue

			var query := PhysicsShapeQueryParameters3D.new()
			query.shape = cs.shape
			query.collision_mask = collision_mask
			query.exclude = [get_rid()]

			var rel_transform: Transform3D = global_transform.affine_inverse() * cs.global_transform
			var target_origin: Vector3 = pos_teste + (rel_transform.origin - global_position)
			var tf := Transform3D(rel_transform.basis, target_origin).scaled_local(cs.scale)
			query.transform = tf

			var resultados: Array[Dictionary] = space_state.intersect_shape(query, 8)
			for res in resultados:
				var collider: Object = res.get("collider")
				if _eh_no_de_parede(collider) or (collision_mask != 0 and collider != self):
					return true
	return false

func _mover_y_sem_entrar_na_parede(delta_y: float) -> void:
	if absf(delta_y) <= 0.00001:
		return

	var pos_atual: Vector3 = global_position
	var y_min: float = _y_base_boss - maxf(0.0, limite_vertical_laser)
	var y_max: float = _y_base_boss + maxf(0.0, limite_vertical_laser)
	var y_limitado: float = clampf(pos_atual.y + delta_y, y_min, y_max)
	var passo_efetivo: float = y_limitado - pos_atual.y

	if absf(passo_efetivo) <= 0.00001:
		return

	var pos_desejada := Vector3(pos_atual.x, y_limitado, pos_atual.z)

	if not _colide_com_parede_na_posicao(pos_desejada):
		global_position = pos_desejada
		return

	var baixo: float = 0.0
	var alto: float = passo_efetivo
	for _i in range(8):
		var meio: float = (baixo + alto) * 0.5
		var candidato := Vector3(pos_atual.x, pos_atual.y + meio, pos_atual.z)
		if not _colide_com_parede_na_posicao(candidato):
			baixo = meio
		else:
			alto = meio

	var recuo: float = maxf(0.0, absf(baixo) - margem_colisao_parede) * signf(passo_efetivo)
	var y_final: float = clampf(pos_atual.y + recuo, y_min, y_max)
	global_position = Vector3(pos_atual.x, y_final, pos_atual.z)

func _atualizar_seguimento_vertical_boss(delta: float) -> void:
	if _offset_tremor_aviso != Vector3.ZERO:
		global_position -= _offset_tremor_aviso
		_offset_tremor_aviso = Vector3.ZERO

	var y_alvo_raw: Variant = _obter_y_player_com_delay()
	if y_alvo_raw != null:
		var fator_vel: float = multiplicador_raiva if _modo_raiva else 1.0
		var vel_max_atual: float = velocidade_maxima_vertical * fator_vel
		var suavizacao_atual: float = suavizacao_vertical * fator_vel

		var y_min: float = _y_base_boss - maxf(0.0, limite_vertical_laser)
		var y_max: float = _y_base_boss + maxf(0.0, limite_vertical_laser)
		var y_alvo: float = clampf(float(y_alvo_raw), y_min, y_max)

		var fator_lerp: float = clampf(delta * suavizacao_atual, 0.0, 1.0)
		var y_suave: float = lerpf(global_position.y, y_alvo, fator_lerp)

		var delta_y: float = y_suave - global_position.y
		var passo_maximo: float = maxf(0.05, vel_max_atual) * delta
		delta_y = clampf(delta_y, -passo_maximo, passo_maximo)

		_mover_y_sem_entrar_na_parede(delta_y)

	if not _laser_ligado and tempo_aviso_laser > 0.0 and _timer_ciclo_laser <= tempo_aviso_laser and _timer_ciclo_laser > 0.0:
		var progresso_aviso: float = clampf(1.0 - (_timer_ciclo_laser / tempo_aviso_laser), 0.0, 1.0)
		var amp: float = forca_tremor_aviso_laser * lerpf(0.35, 1.0, progresso_aviso)
		var tremor_cand := Vector3(
			randf_range(-amp, amp),
			randf_range(-amp, amp),
			randf_range(-amp, amp)
		)
		var pos_tremor: Vector3 = global_position + tremor_cand
		var y_min: float = _y_base_boss - maxf(0.0, limite_vertical_laser)
		var y_max: float = _y_base_boss + maxf(0.0, limite_vertical_laser)
		pos_tremor.y = clampf(pos_tremor.y, y_min, y_max)
		if not _colide_com_parede_na_posicao(pos_tremor):
			_offset_tremor_aviso = pos_tremor - global_position
			global_position = pos_tremor

func _verificar_modo_raiva() -> void:
	if not _modo_raiva and _vida_atual <= vida_modo_raiva and _vida_atual > 0.0:
		_modo_raiva = true
		_aplicar_visual_modo_raiva()

func receber_dano(quantidade: float = 1.0) -> void:
	if _derrotado or quantidade <= 0.0:
		return

	_vida_atual = maxf(0.0, _vida_atual - quantidade)
	_verificar_modo_raiva()

	if _vida_atual <= 0.0:
		_derrotar_boss()

func take_damage(quantidade: float = 1.0) -> void:
	receber_dano(quantidade)

func aplicar_dano(quantidade: float = 1.0) -> void:
	receber_dano(quantidade)

func _encontrar_ui() -> Node:
	var raiz: Node = get_tree().current_scene
	if not raiz:
		return null

	var fila: Array[Node] = [raiz]
	while not fila.is_empty():
		var atual: Node = fila.pop_front()
		if atual.has_method("tocar_explosao_tela_branca"):
			return atual
		for filho in atual.get_children():
			fila.append(filho)

	return raiz.find_child("*UI*", true, false)

func _obter_integridade_para_cutscene(ui: Node) -> int:
	if ui and is_instance_valid(ui):
		if ui.has_method("obter_integridade_atual"):
			return int(ui.call("obter_integridade_atual"))
		if "_integridade_atual" in ui:
			return int(ui.get("_integridade_atual"))

	var raiz: Node = get_tree().current_scene
	if raiz:
		for prop in ["integrity", "integridade", "integridade_atual"]:
			if prop in raiz:
				return int(raiz.get(prop))

	return 10

func _resolver_caminho_cutscene() -> String:
	var caminho: String = cena_apos_derrotar_boss.strip_edges()
	if caminho != "" and ResourceLoader.exists(caminho):
		return caminho

	var candidatos: Array[String] = [
		"res://Scenes/cutscene_final.tscn",
		"res://Scenes/CutsceneFinal.tscn",
		"res://scenes/cutscene_final.tscn",
		"res://cutscene_final.tscn",
		"res://CutsceneFinal.tscn"
	]
	for cand in candidatos:
		if ResourceLoader.exists(cand):
			return cand

	return ""

func _esconder_visual_boss() -> void:
	if _offset_tremor_aviso != Vector3.ZERO:
		global_position -= _offset_tremor_aviso
		_offset_tremor_aviso = Vector3.ZERO

	for filho in get_children():
		if filho is Node3D:
			(filho as Node3D).visible = false
		elif filho is CanvasItem:
			(filho as CanvasItem).visible = false

func _derrotar_boss() -> void:
	if _derrotado:
		return
	_derrotado = true
	_laser_ligado = false
	_atualizar_som_laser(false)
	_limpar_lasers_ativos()
	_tocar_som_morte_boss()
	_esconder_visual_boss()

	if Engine.has_singleton("GameProgress") or has_node("/root/GameProgress"):
		var gp: Node = get_node_or_null("/root/GameProgress")
		if gp and gp.has_method("concluir_fase"):
			gp.concluir_fase(numero_fase_boss)

	var ui: Node = _encontrar_ui()
	var integridade_final: int = _obter_integridade_para_cutscene(ui)
	get_tree().set_meta("integridade_cutscene_final", integridade_final)

	if ui and ui.has_method("tocar_explosao_tela_branca"):
		await ui.tocar_explosao_tela_branca(duracao_clarear_morte, tempo_tela_branca_morte, forca_tremor_morte)
	else:
		await get_tree().create_timer(duracao_clarear_morte + tempo_tela_branca_morte).timeout

	if not is_inside_tree():
		return

	var caminho_cutscene: String = _resolver_caminho_cutscene()
	if caminho_cutscene != "":
		get_tree().change_scene_to_file(caminho_cutscene)
	else:
		push_warning("Não foi possível localizar a cena da cutscene final.")
		get_tree().quit()

func _processar_raycasts_tiro(delta: float) -> void:
	for item in _pares_tiro:
		var ray: RayCast3D = item.get("ray")
		var cd_atual: float = float(item.get("cooldown", 0.0))
		if cd_atual > 0.0:
			item["cooldown"] = maxf(0.0, cd_atual - delta)
			continue

		if ray and ray.is_colliding():
			var collider: Object = ray.get_collider()
			if _eh_player(collider):
				var origem: Node3D = item.get("marker")
				if not origem:
					origem = ray
				_disparar_tiro(origem, ray)
				item["cooldown"] = cooldown_tiro

func _eh_player(obj: Object) -> bool:
	if not obj:
		return false
	if obj is Node:
		var node: Node = obj as Node
		if node.is_in_group("player"):
			return true
		if node.name.to_lower().contains("player"):
			return true
	return false

func _disparar_tiro(origem: Node3D, ray: RayCast3D) -> void:
	if not cena_tiro or not origem or not is_inside_tree():
		return

	var tiro: Node = cena_tiro.instantiate()
	var pai: Node = get_tree().current_scene if get_tree().current_scene else get_parent()
	pai.add_child(tiro)

	if tiro is Node3D:
		var tiro_3d: Node3D = tiro as Node3D
		tiro_3d.global_position = origem.global_position

		var dir: Vector3 = -ray.global_transform.basis.z.normalized()
		if dir.length_squared() < 0.0001:
			dir = -origem.global_transform.basis.z.normalized()

		if tiro.has_method("set_direction"):
			tiro.set_direction(dir)
		elif "direction" in tiro:
			tiro.direction = dir

		if "speed" in tiro:
			tiro.speed = velocidade_tiro
		elif "velocidade" in tiro:
			tiro.velocidade = velocidade_tiro

		_tocar_som_tiro_boss()

func _processar_ciclo_lasers(delta: float) -> void:
	_timer_ciclo_laser -= delta
	if _timer_ciclo_laser <= 0.0:
		if not _primeiro_laser_disparado:
			_primeiro_laser_disparado = true
			_set_estado_laser(true)
		else:
			_set_estado_laser(not _laser_ligado)

func _set_estado_laser(ligar: bool) -> void:
	_laser_ligado = ligar
	_limpar_lasers_ativos()

	if _laser_ligado:
		_timer_ciclo_laser = maxf(0.1, tempo_laser_ligado)
		_atualizar_som_laser(true)
		_spawnar_lasers()
	else:
		_timer_ciclo_laser = maxf(0.1, tempo_laser_desligado)
		_atualizar_som_laser(false)

func _aplicar_escala_laser(laser_3d: Node3D) -> void:
	var alcance: float = maxf(0.01, multiplicador_alcance_laser)
	var grossura: float = maxf(0.02, espessura_laser)
	var escala_local := Vector3(grossura, grossura, grossura)

	match eixo_alcance_laser:
		"X":
			escala_local.x = alcance
		"Y":
			escala_local.y = alcance
		"Z":
			escala_local.z = alcance

	laser_3d.scale = escala_local

func _obter_direcao_reta_para_player(origem: Vector3, marker: Marker3D) -> Vector3:
	var player: Node3D = _encontrar_player()
	if player:
		var alvo: Vector3 = Vector3(player.global_position.x, origem.y, player.global_position.z)
		var dir_player: Vector3 = alvo - origem
		if dir_player.length_squared() > 0.0001:
			return dir_player.normalized()

	var dir_marker: Vector3 = -marker.global_transform.basis.z
	dir_marker.y = 0.0
	if dir_marker.length_squared() > 0.0001:
		return dir_marker.normalized()

	return Vector3.LEFT

func _posicionar_e_orientar_laser(laser_3d: Node3D, marker: Marker3D) -> void:
	var pos_origem: Vector3 = marker.global_position
	laser_3d.global_position = pos_origem

	var dir_reta: Vector3 = _obter_direcao_reta_para_player(pos_origem, marker)
	laser_3d.look_at(pos_origem + dir_reta, Vector3.UP)

	laser_3d.rotate_object_local(Vector3.RIGHT, deg_to_rad(rotacao_local_laser_deg.x))
	laser_3d.rotate_object_local(Vector3.UP, deg_to_rad(rotacao_local_laser_deg.y))
	laser_3d.rotate_object_local(Vector3.FORWARD, deg_to_rad(rotacao_local_laser_deg.z))
	_aplicar_escala_laser(laser_3d)

func _spawnar_lasers() -> void:
	if not cena_laser or not is_inside_tree():
		return

	var pai: Node = get_tree().current_scene if get_tree().current_scene else get_parent()
	for marker in _markers_laser:
		if not marker:
			continue
		var inst: Node = cena_laser.instantiate()
		pai.add_child(inst)
		if inst is Node3D:
			var laser_3d: Node3D = inst as Node3D
			_posicionar_e_orientar_laser(laser_3d, marker)
			_lasers_ativos.append({
				"laser": laser_3d,
				"marker": marker
			})

func _atualizar_lasers_ativos() -> void:
	for item in _lasers_ativos:
		var laser_3d: Node3D = item.get("laser")
		var marker: Marker3D = item.get("marker")
		if laser_3d and is_instance_valid(laser_3d) and marker and is_instance_valid(marker):
			_posicionar_e_orientar_laser(laser_3d, marker)

func _limpar_lasers_ativos() -> void:
	for item in _lasers_ativos:
		var laser: Node3D = item.get("laser")
		if laser and is_instance_valid(laser):
			laser.queue_free()
	_lasers_ativos.clear()
