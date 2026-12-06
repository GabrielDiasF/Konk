extends Area3D

@export var health: int = 10
@export var tempo_ligado: float = 2.0
@export var tempo_intervalo: float = 3.0

@export_group("Audio do Laser")
@export var som_laser_stream: AudioStream = preload("res://sounds/laser.wav")
@export var esticar_som_na_duracao_laser: bool = true
@export var pitch_min_laser: float = 0.25
@export var pitch_max_laser: float = 4.0
@export var exigir_visivel_na_camera: bool = true
@export var distancia_maxima_som: float = 45.0

var bullet_scene: PackedScene = preload("res://Scenes/lazer.tscn")
@onready var ponto_de_disparo: Marker3D = $PontoDeDisparo
@onready var som_laser: AudioStreamPlayer = get_node_or_null("SomLaser")
@onready var screen_notifier: VisibleOnScreenNotifier3D = _buscar_screen_notifier()

var _ciclo_ativo: bool = true
var _laser_ativo_agora: bool = false
var _tempo_restante_laser: float = 0.0

func _buscar_screen_notifier() -> VisibleOnScreenNotifier3D:
	for filho in get_children():
		if filho is VisibleOnScreenNotifier3D:
			return filho as VisibleOnScreenNotifier3D
	return null

func _ready() -> void:
	_preparar_som_laser()
	await get_tree().process_frame
	if is_inside_tree() and _ciclo_ativo:
		ciclo_de_tiro()

func _process(delta: float) -> void:
	if not _ciclo_ativo or not is_inside_tree():
		return

	if _laser_ativo_agora:
		_tempo_restante_laser = maxf(0.0, _tempo_restante_laser - delta)
		if _pode_tocar_som_agora():
			_garantir_som_tocando()
		else:
			_parar_som_laser()

func _preparar_som_laser() -> void:
	if som_laser and is_instance_valid(som_laser) and som_laser.stream == null and som_laser_stream != null:
		som_laser.stream = som_laser_stream

func _obter_stream_laser() -> AudioStream:
	if som_laser and is_instance_valid(som_laser):
		if som_laser.stream == null and som_laser_stream != null:
			som_laser.stream = som_laser_stream
		if som_laser.stream != null:
			return som_laser.stream
	return som_laser_stream

func _calcular_pitch_laser(stream_usar: AudioStream) -> float:
	var pitch: float = 1.0
	var duracao_audio: float = stream_usar.get_length()
	var duracao_laser: float = maxf(0.05, tempo_ligado)

	if esticar_som_na_duracao_laser and duracao_audio > 0.001:
		pitch = clampf(duracao_audio / duracao_laser, pitch_min_laser, pitch_max_laser)

	return pitch

func _esta_visivel_na_camera() -> bool:
	if not exigir_visivel_na_camera:
		return true

	if screen_notifier and is_instance_valid(screen_notifier):
		return screen_notifier.is_on_screen()

	var cam: Camera3D = get_viewport().get_camera_3d()
	if not cam or not is_inside_tree():
		return false

	return cam.is_position_in_frustum(global_position)

func _dentro_da_distancia_som() -> bool:
	if distancia_maxima_som <= 0.0:
		return true

	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam and is_inside_tree():
		return global_position.distance_to(cam.global_position) <= distancia_maxima_som

	return true

func _pode_tocar_som_agora() -> bool:
	return _esta_visivel_na_camera() and _dentro_da_distancia_som()

func _tocar_som_laser() -> void:
	if not _pode_tocar_som_agora():
		_parar_som_laser()
		return

	var stream_usar: AudioStream = _obter_stream_laser()
	if stream_usar == null:
		return

	var pitch: float = _calcular_pitch_laser(stream_usar)

	if som_laser and is_instance_valid(som_laser):
		som_laser.stream = stream_usar
		som_laser.stop()
		som_laser.pitch_scale = pitch
		som_laser.play()
	elif is_inside_tree():
		var pai_cena: Node = get_tree().current_scene if get_tree().current_scene else get_parent()
		if pai_cena:
			var player_temp := AudioStreamPlayer.new()
			player_temp.stream = stream_usar
			player_temp.pitch_scale = pitch
			pai_cena.add_child(player_temp)
			player_temp.play()
			player_temp.finished.connect(player_temp.queue_free)

func _garantir_som_tocando() -> void:
	var stream_usar: AudioStream = _obter_stream_laser()
	if stream_usar == null:
		return

	if som_laser and is_instance_valid(som_laser):
		som_laser.stream = stream_usar
		som_laser.pitch_scale = _calcular_pitch_laser(stream_usar)
		if not som_laser.playing:
			var duracao_laser: float = maxf(0.05, tempo_ligado)
			var decorrido: float = clampf(duracao_laser - _tempo_restante_laser, 0.0, maxf(0.0, stream_usar.get_length() - 0.05))
			som_laser.play(decorrido)

func _parar_som_laser() -> void:
	if som_laser and is_instance_valid(som_laser) and som_laser.playing:
		som_laser.stop()

func ciclo_de_tiro() -> void:
	while _ciclo_ativo and is_inside_tree():
		# 1. Instancia o laser estático e toca o áudio apenas se estiver visível/perto
		var bala_atual = atirar()
		_laser_ativo_agora = true
		_tempo_restante_laser = maxf(0.05, tempo_ligado)
		_tocar_som_laser()

		# Segurança: se o inimigo foi destruído, interrompe o loop
		if not is_inside_tree() or not _ciclo_ativo:
			break

		# 2. Espera o tempo configurado com ele ligado na tela
		await get_tree().create_timer(maxf(0.05, tempo_ligado)).timeout

		# 3. Remove o laser da tela e interrompe o som do laser
		_laser_ativo_agora = false
		_tempo_restante_laser = 0.0
		if is_instance_valid(bala_atual):
			bala_atual.queue_free()
		_parar_som_laser()

		# Segurança novamente antes da próxima espera
		if not is_inside_tree() or not _ciclo_ativo:
			break

		# 4. Espera o intervalo antes de criar outro
		await get_tree().create_timer(maxf(0.05, tempo_intervalo)).timeout

func atirar() -> Node:
	if bullet_scene:
		var nova_bala = bullet_scene.instantiate()

		# ADICIONA A BALA DIRETAMENTE COMO FILHA DO PRÓPRIO INIMIGO
		add_child(nova_bala)

		# Posiciona e orienta exatamente onde está o Marker3D
		if ponto_de_disparo:
			nova_bala.global_transform = ponto_de_disparo.global_transform
		else:
			nova_bala.position = Vector3.ZERO

		return nova_bala
	return null

func take_damage(amount: int) -> void:
	health -= amount
	var main_node = get_tree().current_scene
	if health <= 0:
		die()

func die() -> void:
	_ciclo_ativo = false
	_laser_ativo_agora = false
	_parar_som_laser()
	queue_free()

func _on_visible_on_screen_notifier_3d_screen_exited() -> void:
	_parar_som_laser()
