extends Control

@export var duracao_icone_hit: float = 0.8
@export var vida_maxima: int = 10
@export var integridade_maxima: int = 50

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

var _vida_atual: int = 10
var _mostrando_hit: bool = false
var _id_hit: int = 0

var _geracao_acerto: int = 0
var _feedback_ativo: bool = false

var _scale_x_inicial_vida: float = 1.0
var _scale_x_inicial_integridade: float = 1.0

func _ready() -> void:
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
	_atualizar_retrato()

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
		var proporcao: float = clamp(float(atual) / float(max_efetivo), 0.0, 1.0)
		barra.scale.x = scale_x_base * proporcao

func atualizar_textos(integrity: int, lives: int) -> void:
	atualizar_integridade(integrity)
	atualizar_vidas(lives)

func atualizar_integridade(integrity: int) -> void:
	if label_integridade:
		label_integridade.text = str(integrity)
	_aplicar_valor_barra(barra_integridade, integrity, integridade_maxima, _scale_x_inicial_integridade)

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
	var meu_id := _id_hit
	_atualizar_retrato()

	await get_tree().create_timer(duracao).timeout

	if meu_id == _id_hit and is_inside_tree():
		_mostrando_hit = false
		_atualizar_retrato()

func _atualizar_retrato() -> void:
	var ver_hit := _mostrando_hit
	var ver_baixa := (not ver_hit) and _vida_atual <= 3
	var ver_alta := (not ver_hit) and _vida_atual > 3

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
	var minha_geracao := _geracao_acerto

	for img in hit_imgs:
		if img:
			img.visible = false

	var indice := randi() % hit_imgs.size()
	var escolhida := hit_imgs[indice]
	if escolhida:
		escolhida.visible = true

	await get_tree().create_timer(duracao).timeout

	if minha_geracao == _geracao_acerto and is_inside_tree():
		if escolhida and is_instance_valid(escolhida):
			escolhida.visible = false
		_feedback_ativo = false
