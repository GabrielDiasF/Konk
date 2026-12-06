extends Control

@export var tempo_espera: float = 5.0
@export var preencher_sem_cortar: bool = false

@onready var botao: BaseButton = _encontrar_botao()
@onready var sprite_fundo: Sprite2D = _encontrar_sprite_2d()

var _liberado: bool = false

func _ready() -> void:
	_liberado = false
	if botao and is_instance_valid(botao):
		botao.disabled = true
		if not botao.pressed.is_connected(_on_button_pressed):
			botao.pressed.connect(_on_button_pressed)

	_ajustar_sprite_tela()
	var vp := get_viewport()
	if vp and not vp.size_changed.is_connected(_ajustar_sprite_tela):
		vp.size_changed.connect(_ajustar_sprite_tela)

	await get_tree().create_timer(tempo_espera).timeout

	if not is_inside_tree():
		return

	_liberado = true
	if botao and is_instance_valid(botao):
		botao.disabled = false

func _encontrar_botao() -> BaseButton:
	for filho in get_children():
		if filho is BaseButton:
			return filho as BaseButton
	return find_child("*Button*", true, false) as BaseButton

func _encontrar_sprite_2d() -> Sprite2D:
	for filho in get_children():
		if filho is Sprite2D:
			return filho as Sprite2D
	return find_child("*Sprite2D*", true, false) as Sprite2D

func _ajustar_sprite_tela() -> void:
	if not sprite_fundo or not is_instance_valid(sprite_fundo) or not sprite_fundo.texture or not is_inside_tree():
		return

	var tam_tex: Vector2 = sprite_fundo.texture.get_size()
	if tam_tex.x <= 0.0 or tam_tex.y <= 0.0:
		return

	var tam_vp: Vector2 = get_viewport_rect().size
	if tam_vp.x <= 0.0 or tam_vp.y <= 0.0:
		return

	var escala_x: float = tam_vp.x / tam_tex.x
	var escala_y: float = tam_vp.y / tam_tex.y

	if preencher_sem_cortar:
		sprite_fundo.scale = Vector2(escala_x, escala_y)
	else:
		var escala_uniforme: float = maxf(escala_x, escala_y)
		sprite_fundo.scale = Vector2(escala_uniforme, escala_uniforme)

	sprite_fundo.position = tam_vp * 0.5

func _on_button_pressed() -> void:
	if not _liberado or not is_inside_tree():
		return
	get_tree().change_scene_to_file("res://Scenes/konk.tscn")
