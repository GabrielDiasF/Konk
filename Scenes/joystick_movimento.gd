extends Control

signal direcao_alterada(vetor: Vector2)

@export var raio_base: float = 75.0
@export var raio_knob: float = 28.0
@export var zona_morta: float = 0.12
@export var cor_base: Color = Color(1.0, 1.0, 1.0, 0.25)
@export var cor_borda: Color = Color(1.0, 1.0, 1.0, 0.70)
@export var cor_knob: Color = Color(1.0, 1.0, 1.0, 0.90)

var direcao: Vector2 = Vector2.ZERO
var _offset_knob: Vector2 = Vector2.ZERO
var _dedo_id: int = -1
var _arrastando: bool = false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	if size == Vector2.ZERO:
		size = Vector2(raio_base * 2.0, raio_base * 2.0)
	queue_redraw()

func _draw() -> void:
	var centro: Vector2 = size * 0.5
	draw_circle(centro, raio_base, cor_base)
	draw_arc(centro, raio_base, 0.0, TAU, 48, cor_borda, 3.0)
	draw_circle(centro + _offset_knob, raio_knob, cor_knob)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and not _arrastando:
			_dedo_id = event.index
			_arrastando = true
			_atualizar_pelo_ponto_local(event.position)
			accept_event()
		elif not event.pressed and event.index == _dedo_id:
			_resetar()
			accept_event()
	elif event is InputEventScreenDrag and _arrastando and event.index == _dedo_id:
		_atualizar_pelo_ponto_local(event.position)
		accept_event()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_arrastando = true
			_atualizar_pelo_ponto_local(event.position)
			accept_event()
		elif _arrastando:
			_resetar()
			accept_event()
	elif event is InputEventMouseMotion and _arrastando:
		_atualizar_pelo_ponto_local(event.position)
		accept_event()

func _atualizar_pelo_ponto_local(ponto: Vector2) -> void:
	var centro: Vector2 = size * 0.5
	var limite: float = maxf(10.0, raio_base - raio_knob * 0.5)
	var delta: Vector2 = ponto - centro

	if delta.length() > limite:
		delta = delta.normalized() * limite

	_offset_knob = delta
	var vetor_norm: Vector2 = delta / limite
	direcao = Vector2.ZERO if vetor_norm.length() < zona_morta else vetor_norm.limit_length(1.0)

	direcao_alterada.emit(direcao)
	queue_redraw()

func _resetar() -> void:
	_dedo_id = -1
	_arrastando = false
	_offset_knob = Vector2.ZERO
	direcao = Vector2.ZERO
	direcao_alterada.emit(direcao)
	queue_redraw()
