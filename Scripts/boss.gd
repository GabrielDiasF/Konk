extends Area3D

@export var cena_tiro: PackedScene = preload("res://Scenes/EnemyBullet.tscn")
@export var cena_laser: PackedScene = preload("res://Scenes/lazer.tscn")

@export var vida_maxima: float = 50.0
@export var cooldown_tiro: float = 0.9
@export var atraso_primeiro_laser: float = 15.0
@export var tempo_laser_ligado: float = 2.0
@export var tempo_laser_desligado: float = 3.0
@export var velocidade_tiro: float = 22.0
@export var rotacao_local_laser_deg: Vector3 = Vector3(90.0, 0.0, 0.0)

@export var multiplicador_alcance_laser: float = 3.6
@export_enum("X", "Y", "Z") var eixo_alcance_laser: String = "Y"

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

var _pares_tiro: Array[Dictionary] = []
var _markers_laser: Array[Marker3D] = []
var _lasers_ativos: Array[Node3D] = []

var _vida_atual: float = 50.0
var _derrotado: bool = false
var _timer_ciclo_laser: float = 0.0
var _laser_ligado: bool = false
var _primeiro_laser_disparado: bool = false

func _ready() -> void:
	_vida_atual = vida_maxima
	_derrotado = false

	_pares_tiro = [
		{"ray": raycast_centro_cima, "marker": marker_tiro_1},
		{"ray": raycast_meio_cima, "marker": marker_tiro_2},
		{"ray": raycast_meio_baixo, "marker": marker_tiro_3},
		{"ray": raycast_centro_baixo, "marker": marker_tiro_4},
		{"ray": raycast_centro, "marker": marker_2_tiros},
	]

	for item in _pares_tiro:
		item["cooldown"] = 0.0

	# Inclui as pontas extremas + a ponta central no mesmo ciclo de laser
	_markers_laser = [marker_laser_1, marker_laser_2, marker_2_tiros]

	_laser_ligado = false
	_primeiro_laser_disparado = false
	_timer_ciclo_laser = max(0.0, atraso_primeiro_laser)

func _physics_process(delta: float) -> void:
	if _derrotado:
		return
	_processar_raycasts_tiro(delta)
	_processar_ciclo_lasers(delta)

func receber_dano(quantidade: float = 1.0) -> void:
	if _derrotado or quantidade <= 0.0:
		return

	_vida_atual = max(0.0, _vida_atual - quantidade)
	perde_integridade()

	if _vida_atual <= 0.0:
		_derrotar_boss()

func take_damage(quantidade: float = 1.0) -> void:
	receber_dano(quantidade)

func aplicar_dano(quantidade: float = 1.0) -> void:
	receber_dano(quantidade)

func perde_integridade() -> void:
	# Se existir um nó/sistema com perde_integridade na árvore ou no GameProgress, repassa para ele também
	var pai := get_parent()
	if pai and pai != self and pai.has_method("perde_integridade"):
		pai.perde_integridade()

	var cena_atual := get_tree().current_scene
	if cena_atual and cena_atual != self and cena_atual.has_method("perde_integridade"):
		cena_atual.perde_integridade()

func _derrotar_boss() -> void:
	if _derrotado:
		return
	_derrotado = true
	_limpar_lasers_ativos()
	get_tree().quit()

func _processar_raycasts_tiro(delta: float) -> void:
	for item in _pares_tiro:
		var ray: RayCast3D = item.get("ray")
		var cd_atual: float = item.get("cooldown", 0.0)
		if cd_atual > 0.0:
			item["cooldown"] = max(0.0, cd_atual - delta)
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
		var node := obj as Node
		if node.is_in_group("player"):
			return true
		if node.name.to_lower().contains("player"):
			return true
	return false

func _disparar_tiro(origem: Node3D, ray: RayCast3D) -> void:
	if not cena_tiro or not origem or not is_inside_tree():
		return

	var tiro := cena_tiro.instantiate()
	var pai := get_tree().current_scene if get_tree().current_scene else get_parent()
	pai.add_child(tiro)

	if tiro is Node3D:
		var tiro_3d := tiro as Node3D
		tiro_3d.global_position = origem.global_position

		# Direção baseada no forward (-Z) do raycast ou do marker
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
		_timer_ciclo_laser = max(0.1, tempo_laser_ligado)
		_spawnar_lasers()
	else:
		_timer_ciclo_laser = max(0.1, tempo_laser_desligado)

func _aplicar_alcance_laser(laser_3d: Node3D) -> void:
	var fator: float = max(0.01, multiplicador_alcance_laser)
	var escala_local: Vector3 = laser_3d.scale

	match eixo_alcance_laser:
		"X":
			escala_local.x *= fator
		"Y":
			escala_local.y *= fator
		"Z":
			escala_local.z *= fator

	laser_3d.scale = escala_local

func _spawnar_lasers() -> void:
	if not cena_laser or not is_inside_tree():
		return

	var pai := get_tree().current_scene if get_tree().current_scene else get_parent()
	for marker in _markers_laser:
		if not marker:
			continue
		var inst := cena_laser.instantiate()
		pai.add_child(inst)
		if inst is Node3D:
			var laser_3d := inst as Node3D
			laser_3d.global_transform = marker.global_transform
			laser_3d.rotate_object_local(Vector3.RIGHT, deg_to_rad(rotacao_local_laser_deg.x))
			laser_3d.rotate_object_local(Vector3.UP, deg_to_rad(rotacao_local_laser_deg.y))
			laser_3d.rotate_object_local(Vector3.FORWARD, deg_to_rad(rotacao_local_laser_deg.z))
			_aplicar_alcance_laser(laser_3d)
			_lasers_ativos.append(laser_3d)

func _limpar_lasers_ativos() -> void:
	for laser in _lasers_ativos:
		if laser and is_instance_valid(laser):
			laser.queue_free()
	_lasers_ativos.clear()
