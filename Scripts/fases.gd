extends Control

@export var cenas_das_fases: Dictionary = {
	1: "res://Scenes/konk.tscn",
	2: "res://Scenes/konk2.tscn",
	3: "res://Scenes/konk3.tscn"
}

@export var cor_fase_bloqueada: Color = Color(0.45, 0.45, 0.45, 1.0)
@export var cor_fase_desbloqueada: Color = Color(1.0, 1.0, 1.0, 1.0)

@export var tecla_cheat: Key = KEY_U
@export var exigir_ctrl_no_cheat: bool = true
@export var exigir_shift_no_cheat: bool = true

@export_group("Fundo Responsivo")
@export var preencher_sem_cortar_fundo: bool = false

@onready var botoes_fases: Dictionary = {
	1: $BotaoFase1,
	2: $BotaoFase2,
	3: $BotaoFase3
}

@onready var _sprite_fundo: Sprite2D = get_node_or_null("Fases") as Sprite2D

func _ready() -> void:
	_configurar_fundo_responsivo()
	atualizar_botoes()

func _configurar_fundo_responsivo() -> void:
	_ajustar_fundo_tela()
	var vp := get_viewport()
	if vp and not vp.size_changed.is_connected(_ajustar_fundo_tela):
		vp.size_changed.connect(_ajustar_fundo_tela)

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

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode != tecla_cheat:
			return
		if exigir_ctrl_no_cheat and not event.ctrl_pressed:
			return
		if exigir_shift_no_cheat and not event.shift_pressed:
			return

		alternar_cheat_fases()
		accept_event()

func alternar_cheat_fases() -> void:
	if GameProgress.todas_fases_desbloqueadas:
		GameProgress.desativar_cheat_fases(true)
	else:
		GameProgress.ativar_cheat_fases(true)
	atualizar_botoes()

func atualizar_botoes() -> void:
	for fase_num in botoes_fases.keys():
		var botao: TextureButton = botoes_fases[fase_num] as TextureButton
		if not botao:
			continue
		var desbloqueada := GameProgress.fase_esta_desbloqueada(fase_num)
		botao.disabled = not desbloqueada
		botao.modulate = cor_fase_desbloqueada if desbloqueada else cor_fase_bloqueada
		if not botao.pressed.is_connected(_on_botao_fase_pressed):
			botao.pressed.connect(_on_botao_fase_pressed.bind(fase_num))

func _on_botao_fase_pressed(fase_num: int) -> void:
	if not is_inside_tree():
		return
	if not GameProgress.fase_esta_desbloqueada(fase_num):
		return
	var caminho: String = cenas_das_fases.get(fase_num, "")
	if caminho == "" or not ResourceLoader.exists(caminho):
		print("ERRO: Caminho da fase %d inválido ou cena inexistente: %s" % [fase_num, caminho])
		return
	var tree := get_tree()
	if tree:
		tree.change_scene_to_file(caminho)
