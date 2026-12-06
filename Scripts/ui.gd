extends Control

@export var duracao_icone_hit: float = 0.8
@export var vida_maxima: int = 10
@export var integridade_maxima: int = 50

@export var atraso_fala_konk3: float = 1.0
@export var duracao_fala_konk3: float = 10.0

@export_group("Controles Mobile")
@export var forcar_exibir_controles_mobile: bool = false

@onready var barra_integridade: Control = $PreenchimentoIntegridade
@onready var label_integridade: Label = $BarraIntegridadeImg/LabelIntegridade

@onready var barra_vida: Control = $PreenchimentoVida
@onready var label_vida: Label = $BarraVidaImg/LabelVida

@onready var icone_vida_alta: TextureRect = $PlayerNormal
@onready var icone_hit: TextureRect = $PlayerHit
@onready var icone_vida_baixa: TextureRect = $PlayerBaixo

@onready var hit_imgs: Array[TextureRect] = [
	$HitImg1,
	$HitImg2,
	$HitImg3
]

@onready var hit_img_4: TextureRect = $HitImg4
@onready var flash_branco: TextureRect = $FlashBranco

@onready var joystick_mobile: Control = get_node_or_null("JoystickMovimento")
@onready var botao_atirar_mobile: BaseButton = get_node_or_null("BotaoAtirar")

var movimento_mobile: Vector2 = Vector2.ZERO
var atirando_mobile: bool = false

var _vida_atual: int = 10
var _integridade_atual: int = 50
var _mostrando_hit: bool = false
var _id_hit: int = 0

var _geracao_acerto: int = 0
var _feedback_ativo: bool = false

var _geracao_fala_boss: int = 0

var _scale_x_inicial_vida: float = 1.0
var _scale_x_inicial_integridade: float = 1.0
var _pos_base_ui: Vector2 = Vector2.ZERO

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pos_base_ui = position
	_integridade_atual = integridade_maxima

	if barra_vida:
		_scale_x_inicial_vida = barra_vida.scale.x
		if barra_vida is Range:
			barra_vida.min_value = 0
			barra_vida.max_value = max(1, vida_maxima)
			barra_vida.value = barra_vida.max_value

	if barra_integridade:
		_scale_x_inicial_integridade = barra_integridade.scale.x
		if barra_integridade is Range:
			barra_integridade.min_value = 0
			barra_integridade.max_value = max(1, integridade_maxima)
			barra_integridade.value = barra_integridade.max_value

	for img in hit_imgs:
		if img:
			img.visible = false

	if hit_img_4:
		hit_img_4.visible = false

	if flash_branco:
		flash_branco.visible = false
		flash_branco.modulate = Color(1.0, 1.0, 1.0, 0.0)

	_atualizar_retrato()
	_conectar_controles_mobile()
	_atualizar_visibilidade_controles_mobile()

	var vp := get_viewport()
	if vp and not vp.size_changed.is_connected(_atualizar_visibilidade_controles_mobile):
		vp.size_changed.connect(_atualizar_visibilidade_controles_mobile)

	if _esta_na_konk3():
		agendar_fala_inicio_boss(atraso_fala_konk3, duracao_fala_konk3)

func _process(_delta: float) -> void:
	if joystick_mobile and is_instance_valid(joystick_mobile) and joystick_mobile.visible and "direcao" in joystick_mobile:
		movimento_mobile = joystick_mobile.direcao
	else:
		movimento_mobile = Vector2.ZERO

func _conectar_controles_mobile() -> void:
	if joystick_mobile and is_instance_valid(joystick_mobile):
		if joystick_mobile.has_signal("direcao_alterada") and not joystick_mobile.direcao_alterada.is_connected(_on_joystick_direcao_alterada):
			joystick_mobile.direcao_alterada.connect(_on_joystick_direcao_alterada)

	if botao_atirar_mobile and is_instance_valid(botao_atirar_mobile):
		if not botao_atirar_mobile.button_down.is_connected(_on_botao_atirar_down):
			botao_atirar_mobile.button_down.connect(_on_botao_atirar_down)
		if not botao_atirar_mobile.button_up.is_connected(_on_botao_atirar_up):
			botao_atirar_mobile.button_up.connect(_on_botao_atirar_up)

func _eh_ambiente_mobile() -> bool:
	if forcar_exibir_controles_mobile:
		return true
	return (
		OS.has_feature("mobile")
		or OS.has_feature("android")
		or OS.has_feature("ios")
		or OS.has_feature("web_android")
		or OS.has_feature("web_ios")
	)

func _atualizar_visibilidade_controles_mobile() -> void:
	var visivel: bool = _eh_ambiente_mobile() if is_inside_tree() else false

	for ctrl in [joystick_mobile, botao_atirar_mobile]:
		if ctrl and is_instance_valid(ctrl):
			ctrl.visible = visivel
			ctrl.process_mode = Node.PROCESS_MODE_INHERIT if visivel else Node.PROCESS_MODE_DISABLED

	if not visivel:
		movimento_mobile = Vector2.ZERO
		atirando_mobile = false

func _on_joystick_direcao_alterada(vetor: Vector2) -> void:
	movimento_mobile = vetor

func _on_botao_atirar_down() -> void:
	atirando_mobile = true

func _on_botao_atirar_up() -> void:
	atirando_mobile = false

func _esta_na_konk3() -> bool:
	var raiz: Node = get_tree().current_scene
	if raiz and raiz.scene_file_path.to_lower().contains("konk3"):
		return true
	return false

func _aplicar_valor_barra(barra: Control, atual: int, maximo: int, scale_x_base: float) -> void:
	if not barra:
		return

	var max_efetivo: int = max(1, maximo)
	if atual > max_efetivo:
		max_efetivo = atual

	if barra is Range:
		if atual > barra.max_value:
			barra.max_value = atual
		barra.value = atual
	else:
		var proporcao: float = clampf(float(atual) / float(max_efetivo), 0.0, 1.0)
		barra.scale.x = scale_x_base * proporcao

func _notificar_player_perda_integridade() -> void:
	if not is_inside_tree():
		return

	for node in get_tree().get_nodes_in_group("player"):
		if node and is_instance_valid(node) and node.has_method("tocar_som_integridade"):
			node.call("tocar_som_integridade")
			return

	var raiz: Node = get_tree().current_scene
	if raiz:
		var player := raiz.find_child("*Player*", true, false)
		if player and is_instance_valid(player) and player.has_method("tocar_som_integridade"):
			player.call("tocar_som_integridade")

func atualizar_textos(integrity: int, lives: int) -> void:
	atualizar_integridade(integrity)
	atualizar_vidas(lives)

func atualizar_integridade(integrity: int) -> void:
	var perdeu_integridade: bool = integrity < _integridade_atual
	_integridade_atual = integrity

	if label_integridade:
		label_integridade.text = str(integrity)
	_aplicar_valor_barra(barra_integridade, integrity, integridade_maxima, _scale_x_inicial_integridade)

	if perdeu_integridade:
		_notificar_player_perda_integridade()

func obter_integridade_atual() -> int:
	return _integridade_atual

func atualizar_vidas(lives: int) -> void:
	_vida_atual = lives
	if label_vida:
		label_vida.text = str(lives)
	_aplicar_valor_barra(barra_vida, lives, vida_maxima, _scale_x_inicial_vida)
	_atualizar_retrato()

func notificar_hit_player(duracao: float = duracao_icone_hit) -> void:
	if not is_inside_tree():
		return

	_mostrando_hit = true
	_id_hit += 1
	var meu_id: int = _id_hit
	_atualizar_retrato()

	await get_tree().create_timer(duracao).timeout

	if meu_id == _id_hit and is_inside_tree():
		_mostrando_hit = false
		_atualizar_retrato()

func _atualizar_retrato() -> void:
	var ver_hit: bool = _mostrando_hit
	var ver_baixa: bool = (not ver_hit) and _vida_atual <= 3
	var ver_alta: bool = (not ver_hit) and _vida_atual > 3

	if icone_hit:
		icone_hit.visible = ver_hit
	if icone_vida_baixa:
		icone_vida_baixa.visible = ver_baixa
	if icone_vida_alta:
		icone_vida_alta.visible = ver_alta

func mostrar_feedback_acerto(duracao: float = 3.0) -> void:
	if _feedback_ativo or hit_imgs.is_empty() or not is_inside_tree():
		return

	_feedback_ativo = true
	_geracao_acerto += 1
	var minha_geracao: int = _geracao_acerto

	for img in hit_imgs:
		if img:
			img.visible = false

	var indice: int = randi() % hit_imgs.size()
	var escolhida: TextureRect = hit_imgs[indice]
	if escolhida:
		escolhida.visible = true

	await get_tree().create_timer(duracao).timeout

	if minha_geracao == _geracao_acerto and is_inside_tree():
		if escolhida and is_instance_valid(escolhida):
			escolhida.visible = false
		_feedback_ativo = false

func agendar_fala_inicio_boss(atraso: float = 1.0, duracao: float = 10.0) -> void:
	if not hit_img_4 or not is_inside_tree():
		return

	_geracao_fala_boss += 1
	var minha_geracao: int = _geracao_fala_boss
	hit_img_4.visible = false

	if atraso > 0.0:
		await get_tree().create_timer(atraso).timeout
		if minha_geracao != _geracao_fala_boss or not is_inside_tree():
			return
		if not hit_img_4 or not is_instance_valid(hit_img_4):
			return

	hit_img_4.visible = true

	if duracao > 0.0:
		await get_tree().create_timer(duracao).timeout
		if minha_geracao == _geracao_fala_boss and is_inside_tree():
			if hit_img_4 and is_instance_valid(hit_img_4):
				hit_img_4.visible = false

func mostrar_fala_inicio_boss(duracao: float = 10.0) -> void:
	agendar_fala_inicio_boss(0.0, duracao)

func ocultar_fala_boss() -> void:
	_geracao_fala_boss += 1
	if hit_img_4 and is_instance_valid(hit_img_4):
		hit_img_4.visible = false

func tocar_explosao_tela_branca(duracao_subida: float = 1.4, tempo_branco_cheio: float = 2.0, forca_tremor: float = 16.0) -> void:
	if not is_inside_tree():
		return

	if flash_branco and is_instance_valid(flash_branco):
		flash_branco.visible = true
		flash_branco.modulate = Color(1.0, 1.0, 1.0, 0.0)

	var cam: Camera3D = get_viewport().get_camera_3d()
	var h_ofs_orig: float = cam.h_offset if cam else 0.0
	var v_ofs_orig: float = cam.v_offset if cam else 0.0

	var tempo_passado: float = 0.0
	var duracao_efetiva: float = maxf(0.05, duracao_subida)

	while tempo_passado < duracao_efetiva and is_inside_tree():
		var dt: float = get_process_delta_time()
		tempo_passado += dt
		var t: float = clampf(tempo_passado / duracao_efetiva, 0.0, 1.0)

		if flash_branco and is_instance_valid(flash_branco):
			flash_branco.modulate = Color(1.0, 1.0, 1.0, t)

		var intensidade: float = forca_tremor * lerpf(0.35, 1.0, t)
		position = _pos_base_ui + Vector2(
			randf_range(-intensidade, intensidade),
			randf_range(-intensidade, intensidade)
		)

		if cam and is_instance_valid(cam):
			var tremor_cam: float = intensidade * 0.014
			cam.h_offset = h_ofs_orig + randf_range(-tremor_cam, tremor_cam)
			cam.v_offset = v_ofs_orig + randf_range(-tremor_cam, tremor_cam)

		await get_tree().process_frame

	position = _pos_base_ui
	if cam and is_instance_valid(cam):
		cam.h_offset = h_ofs_orig
		cam.v_offset = v_ofs_orig

	if flash_branco and is_instance_valid(flash_branco):
		flash_branco.modulate = Color(1.0, 1.0, 1.0, 1.0)
		flash_branco.visible = true

	if tempo_branco_cheio > 0.0 and is_inside_tree():
		await get_tree().create_timer(tempo_branco_cheio).timeout
