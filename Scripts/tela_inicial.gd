extends Control

@export var preencher_sem_cortar_fundo: bool = false

@onready var _sprite_fundo: Sprite2D = _achar_sprite_fundo()

func _ready() -> void:
	_configurar_fundo_responsivo()

func _configurar_fundo_responsivo() -> void:
	_ajustar_fundo_tela()
	var vp := get_viewport()
	if vp and not vp.size_changed.is_connected(_ajustar_fundo_tela):
		vp.size_changed.connect(_ajustar_fundo_tela)

func _achar_sprite_fundo() -> Sprite2D:
	for filho in get_children():
		if filho is Sprite2D:
			return filho as Sprite2D
	return find_child("*Sprite2D*", true, false) as Sprite2D

func _ajustar_fundo_tela() -> void:
	if not _sprite_fundo or not is_instance_valid(_sprite_fundo) or not _sprite_fundo.texture or not is_inside_tree():
		return

	var tam_tex: Vector2 = _sprite_fundo.texture.get_size()
	var tam_vp: Vector2 = get_viewport_rect().size
	if tam_tex.x <= 0.0 or tam_tex.y <= 0.0 or tam_vp.x <= 0.0 or tam_vp.y <= 0.0:
		return

	var escala_x: float = tam_vp.x / tam_tex.x
	var escala_y: float = tam_vp.y / tam_tex.y

	if preencher_sem_cortar_fundo:
		_sprite_fundo.scale = Vector2(escala_x, escala_y)
	else:
		var escala_uniforme: float = maxf(escala_x, escala_y)
		_sprite_fundo.scale = Vector2(escala_uniforme, escala_uniforme)

	_sprite_fundo.position = tam_vp * 0.5

func _on_jogar_btn_pressed() -> void:
	if not is_inside_tree():
		return
	var tree := get_tree()
	if tree:
		tree.change_scene_to_file("res://Scenes/introducao.tscn")



func _on_creditos_btn_pressed() -> void:
	if not is_inside_tree():
		return
	var tree := get_tree()
	if tree:
		tree.change_scene_to_file("res://Scenes/creditos.tscn")


func _on_fases_btn_pressed() -> void:
	if not is_inside_tree():
		return
	var tree := get_tree()
	if tree:
		tree.change_scene_to_file("res://Scenes/fases.tscn")
