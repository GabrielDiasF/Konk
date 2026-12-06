extends Area3D

@export var health: int = 10
@export var atraso_explosao: float = 0.25
@export var onda_choque_scene: PackedScene = preload("res://Scenes/explosao.tscn")

@export_group("Audio da Explosao")
@export var som_explosao_stream: AudioStream = preload("res://sounds/explosion.wav")
@export var variacao_pitch_explosao: float = 0.06

# Ajuste este ângulo no Inspector se o anel ainda ficar deitado ou de lado (ex: Vector3(0, 0, 90) ou Vector3(90, 0, 0))
@export var rotacao_anel_graus: Vector3 = Vector3(0, 0, 90)

@onready var area_deteccao: Area3D = $AreaDeteccao
@onready var som_explosao: AudioStreamPlayer = get_node_or_null("SomExplosao")

var ja_explodiu: bool = false

func _ready() -> void:
	if area_deteccao:
		area_deteccao.body_entered.connect(_on_area_deteccao_body_entered)
	if som_explosao and som_explosao.stream == null and som_explosao_stream != null:
		som_explosao.stream = som_explosao_stream

func _on_area_deteccao_body_entered(body: Node3D) -> void:
	if ja_explodiu:
		return

	if body.name == "Player" or body.is_in_group("Player"):
		ja_explodiu = true
		print("DEBUG: Player se aproximou da bomba!")

		if atraso_explosao > 0.0:
			await get_tree().create_timer(atraso_explosao).timeout

		if is_inside_tree():
			explodir()

func _tocar_som_explosao() -> void:
	if not is_inside_tree():
		return

	var pitch: float = 1.0
	if variacao_pitch_explosao > 0.0:
		pitch = randf_range(1.0 - variacao_pitch_explosao, 1.0 + variacao_pitch_explosao)

	var pai_cena: Node = get_tree().current_scene if get_tree().current_scene else get_parent()

	if som_explosao and is_instance_valid(som_explosao):
		if som_explosao.stream == null and som_explosao_stream != null:
			som_explosao.stream = som_explosao_stream
		if som_explosao.stream != null:
			if pai_cena and som_explosao.get_parent() == self:
				som_explosao.reparent(pai_cena)
			som_explosao.pitch_scale = pitch
			som_explosao.play()
			if not som_explosao.finished.is_connected(som_explosao.queue_free):
				som_explosao.finished.connect(som_explosao.queue_free)
			return

	if som_explosao_stream != null and pai_cena:
		var player_temp := AudioStreamPlayer.new()
		player_temp.stream = som_explosao_stream
		player_temp.pitch_scale = pitch
		pai_cena.add_child(player_temp)
		player_temp.play()
		player_temp.finished.connect(player_temp.queue_free)

func explodir() -> void:
	print("DEBUG: Bomba detonou! Spawnando anel de onda de choque.")
	_tocar_som_explosao()

	if onda_choque_scene:
		var onda = onda_choque_scene.instantiate()
		get_tree().current_scene.add_child(onda)
		onda.global_position = global_position
		onda.rotation_degrees = rotacao_anel_graus
	else:
		print("ERRO CRÍTICO: Cena OndaDeChoque não atribuída!")

	queue_free()

func take_damage(amount: int) -> void:
	health -= amount
	print("DEBUG: Bomba levou tiro! Vida: ", health)
	if health <= 0 and not ja_explodiu:
		ja_explodiu = true
		explodir()

func _on_visible_on_screen_notifier_3d_screen_exited() -> void:
	queue_free()
