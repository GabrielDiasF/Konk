extends Control

@export var cobrir_tela_sem_faixas: bool = true
@export var cena_tela_inicial: String = "res://Scenes/tela_inicial.tscn"

@onready var sprite_creditos: Sprite2D = get_node_or_null("Creditos")

func _ready() -> void:
	_ajustar_sprite_tela()
	var vp := get_viewport()
	if vp and not vp.size_changed.is_connected(_ajustar_sprite_tela):
		vp.size_changed.connect(_ajustar_sprite_tela)

func _ajustar_sprite_tela() -> void:
	if not sprite_creditos or not is_instance_valid(sprite_creditos) or not is_inside_tree():
		return
	if sprite_creditos.texture == null:
		return

	var tam_vp: Vector2 = get_viewport_rect().size
	var tam_tex: Vector2 = sprite_creditos.texture.get_size()
	if tam_tex.x <= 0.0 or tam_tex.y <= 0.0 or tam_vp.x <= 0.0 or tam_vp.y <= 0.0:
		return

	var escala_x: float = tam_vp.x / tam_tex.x
	var escala_y: float = tam_vp.y / tam_tex.y

	# maxf cobre a tela inteira sem bordas (corta sobra); minf encaixa tudo sem cortar
	var escala_final: float = maxf(escala_x, escala_y) if cobrir_tela_sem_faixas else minf(escala_x, escala_y)

	sprite_creditos.centered = true
	sprite_creditos.position = tam_vp * 0.5
	sprite_creditos.scale = Vector2(escala_final, escala_final)

func _on_button_pressed() -> void:
	get_tree().change_scene_to_file(cena_tela_inicial)
