extends AnimatableBody3D

@export var health: int = 5
@export var efeito_quebra_scene: PackedScene

@export_group("Audio da Parede")
@export var som_quebra_parede_stream: AudioStream = preload("res://sounds/wall_break.wav")
@export var variacao_pitch_quebra: float = 0.05

@onready var som_parede: AudioStreamPlayer = get_node_or_null("SomParede")

var _quebrada: bool = false

func _ready() -> void:
	if som_parede and som_parede.stream == null and som_quebra_parede_stream != null:
		som_parede.stream = som_quebra_parede_stream

func _tocar_som_quebra() -> void:
	if not is_inside_tree():
		return

	var pitch: float = 1.0
	if variacao_pitch_quebra > 0.0:
		pitch = randf_range(1.0 - variacao_pitch_quebra, 1.0 + variacao_pitch_quebra)

	var pai_cena: Node = get_tree().current_scene if get_tree().current_scene else get_parent()

	if som_parede and is_instance_valid(som_parede):
		if som_parede.stream == null and som_quebra_parede_stream != null:
			som_parede.stream = som_quebra_parede_stream
		if som_parede.stream != null:
			if pai_cena and som_parede.get_parent() == self:
				som_parede.reparent(pai_cena)
			som_parede.pitch_scale = pitch
			som_parede.play()
			if not som_parede.finished.is_connected(som_parede.queue_free):
				som_parede.finished.connect(som_parede.queue_free)
			return

	if som_quebra_parede_stream != null and pai_cena:
		var player_temp := AudioStreamPlayer.new()
		player_temp.stream = som_quebra_parede_stream
		player_temp.pitch_scale = pitch
		pai_cena.add_child(player_temp)
		player_temp.play()
		player_temp.finished.connect(player_temp.queue_free)

func take_damage(amount: int) -> void:
	if _quebrada:
		return

	health -= amount
	if health <= 0:
		quebrar()

func quebrar() -> void:
	if _quebrada:
		return
	_quebrada = true
	_tocar_som_quebra()

	if efeito_quebra_scene:
		var efeito = efeito_quebra_scene.instantiate()
		get_tree().current_scene.add_child(efeito)
		if "global_position" in efeito:
			efeito.global_position = global_position

	queue_free()
