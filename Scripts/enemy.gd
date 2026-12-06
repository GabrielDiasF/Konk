extends Area3D

@export var health: int = 1

var bullet_scene: PackedScene = preload("res://Scenes/EnemyBullet.tscn")

@export_group("Audio do Inimigo")
@export var som_tiro_inimigo_stream: AudioStream = preload("res://sounds/Enemy_shot.wav")
@export var variacao_pitch_tiro: float = 0.05

@onready var raycast: RayCast3D = $RayCast3D
@onready var ponto_de_disparo: Marker3D = $PontoDeDisparo
@onready var som_inimigo: AudioStreamPlayer = get_node_or_null("SomInimigo")

var pode_atirar: bool = true

func _ready() -> void:
	if som_inimigo and som_inimigo.stream == null and som_tiro_inimigo_stream != null:
		som_inimigo.stream = som_tiro_inimigo_stream

func _physics_process(delta: float) -> void:
	if raycast and raycast.is_colliding():
		var objeto_atingido = raycast.get_collider()
		if objeto_atingido != null:
			if objeto_atingido.name == "Player" or objeto_atingido.is_in_group("Player"):
				if pode_atirar:
					atirar()

func _tocar_som_tiro_inimigo() -> void:
	if not is_inside_tree():
		return

	var pitch: float = 1.0
	if variacao_pitch_tiro > 0.0:
		pitch = randf_range(1.0 - variacao_pitch_tiro, 1.0 + variacao_pitch_tiro)

	var pai_cena: Node = get_tree().current_scene if get_tree().current_scene else get_parent()

	if som_inimigo and is_instance_valid(som_inimigo):
		if som_inimigo.stream == null and som_tiro_inimigo_stream != null:
			som_inimigo.stream = som_tiro_inimigo_stream
		if som_inimigo.stream != null:
			if pai_cena and som_inimigo.get_parent() == self:
				som_inimigo.reparent(pai_cena)
			som_inimigo.pitch_scale = pitch
			som_inimigo.play()
			if not som_inimigo.finished.is_connected(som_inimigo.queue_free):
				som_inimigo.finished.connect(som_inimigo.queue_free)
			return

	if som_tiro_inimigo_stream != null and pai_cena:
		var player_temp := AudioStreamPlayer.new()
		player_temp.stream = som_tiro_inimigo_stream
		player_temp.pitch_scale = pitch
		pai_cena.add_child(player_temp)
		player_temp.play()
		player_temp.finished.connect(player_temp.queue_free)

func atirar() -> void:
	pode_atirar = false
	
	if bullet_scene:
		var nova_bala = bullet_scene.instantiate()
		get_tree().current_scene.add_child(nova_bala)
		nova_bala.global_position = ponto_de_disparo.global_position
		_tocar_som_tiro_inimigo()
		print("DEBUG: O tiro foi instanciado com sucesso!")
	else:
		print("ERRO CRÍTICO: O ficheiro EnemyBullet.tscn não foi encontrado pelo script!")
	
	await get_tree().create_timer(1.0).timeout
	
	# Segurança: garante que o inimigo ainda existe antes de liberar o tiro de novo
	if is_inside_tree():
		pode_atirar = true

func take_damage(amount: int) -> void:
	health -= amount
	print("DEBUG: Inimigo levou tiro!")
	
	if not is_inside_tree():
		return
		
	var tree := get_tree()
	var main_node := tree.current_scene if tree else null
	
	if main_node and main_node.has_method("perde_integridade"):
		main_node.perde_integridade()
	
	if health <= 0:
		die()

func die() -> void:
	queue_free()

func _on_visible_on_screen_notifier_3d_screen_exited() -> void:
	queue_free()
