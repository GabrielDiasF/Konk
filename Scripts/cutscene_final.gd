extends Control

@export_group("Integridade e Rotas")
@export var integridade_jogador: int = 10
@export var limite_integridade_bom: int = 10

@export var sequencia_integridade_alta: Array[Texture2D] = []
@export var sequencia_integridade_baixa: Array[Texture2D] = []

@export_group("Navegacao e Final")
@export var cooldown_tecla: float = 0.15
@export var texto_avancar: String = "Clique ou toque para avançar"
@export var tempo_minimo_tela_final: float = 5.0
@export var cena_tela_inicial: String = "res://Scenes/tela_inicial.tscn"

@export_group("Responsividade")
@export var esticar_sem_cortar: bool = false

@onready var imagem_sequencia: TextureRect = $ImagemSequencia
@onready var label_avancar: Label = $LabelAvancar

var _fila_imagens: Array[Texture2D] = []
var _indice_atual: int = 0
var _pode_avancar: bool = true
var _aguardando_final: bool = false
var _finalizada: bool = false

func _ready() -> void:
	set_process(false)
	set_process_input(true)

	_sincronizar_integridade_global_se_existir()
	_montar_sequencia()
	_configurar_imagem_responsiva()
	_garantir_label_visivel_na_tela()
	_mostrar_imagem_atual()

	var vp := get_viewport()
	if vp and not vp.size_changed.is_connected(_ajustar_imagem_sequencia):
		vp.size_changed.connect(_ajustar_imagem_sequencia)

func _configurar_imagem_responsiva() -> void:
	if not imagem_sequencia or not is_instance_valid(imagem_sequencia):
		return

	imagem_sequencia.set_anchors_preset(Control.PRESET_FULL_RECT)
	imagem_sequencia.offset_left = 0.0
	imagem_sequencia.offset_top = 0.0
	imagem_sequencia.offset_right = 0.0
	imagem_sequencia.offset_bottom = 0.0
	_ajustar_imagem_sequencia()

func _ajustar_imagem_sequencia() -> void:
	if not imagem_sequencia or not is_instance_valid(imagem_sequencia) or not is_inside_tree():
		return

	imagem_sequencia.stretch_mode = (
		TextureRect.STRETCH_SCALE if esticar_sem_cortar else TextureRect.STRETCH_KEEP_ASPECT_COVERED
	)

func _garantir_label_visivel_na_tela() -> void:
	if not label_avancar or not is_instance_valid(label_avancar):
		return

	label_avancar.text = texto_avancar
	label_avancar.visible = true
	label_avancar.modulate = Color(1, 1, 1, 1)
	label_avancar.z_index = 50
	label_avancar.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Coloca a label dentro de um CanvasLayer para ficar acima de qualquer Control/TextureRect
	if not (label_avancar.get_parent() is CanvasLayer):
		var layer_hud := CanvasLayer.new()
		layer_hud.name = "LayerLabelCutscene"
		layer_hud.layer = 20
		add_child(layer_hud)
		label_avancar.reparent(layer_hud)

	if label_avancar.size.x < 10.0 or label_avancar.size.y < 10.0:
		var vp_size: Vector2 = get_viewport_rect().size
		label_avancar.position = Vector2(32.0, maxf(24.0, vp_size.y - 72.0))
		label_avancar.size = Vector2(maxf(200.0, vp_size.x - 64.0), 48.0)

func configurar_integridade(valor: int) -> void:
	integridade_jogador = valor
	_indice_atual = 0
	_aguardando_final = false
	_finalizada = false
	_montar_sequencia()
	_configurar_imagem_responsiva()
	_garantir_label_visivel_na_tela()
	_mostrar_imagem_atual()

func _sincronizar_integridade_global_se_existir() -> void:
	var tree := get_tree()
	if not tree:
		return

	if tree.has_meta("integridade_cutscene_final"):
		integridade_jogador = int(tree.get_meta("integridade_cutscene_final"))
		tree.remove_meta("integridade_cutscene_final")
		return

	var raiz: Node = tree.root
	if not raiz:
		return

	for filho in raiz.get_children():
		if filho == tree.current_scene:
			continue
		for nome_prop in ["integridade", "integrity", "integridade_atual", "player_integrity"]:
			if nome_prop in filho:
				var val = filho.get(nome_prop)
				if typeof(val) in [TYPE_INT, TYPE_FLOAT]:
					integridade_jogador = int(val)
					return

func _montar_sequencia() -> void:
	_fila_imagens.clear()
	_indice_atual = 0

	var origem: Array[Texture2D] = sequencia_integridade_alta if integridade_jogador >= limite_integridade_bom else sequencia_integridade_baixa
	for tex in origem:
		if tex != null:
			_fila_imagens.append(tex)

func _mostrar_imagem_atual() -> void:
	if not imagem_sequencia or not is_instance_valid(imagem_sequencia):
		return

	imagem_sequencia.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ajustar_imagem_sequencia()

	if _fila_imagens.is_empty():
		_iniciar_contagem_final()
		return

	_indice_atual = clampi(_indice_atual, 0, _fila_imagens.size() - 1)
	imagem_sequencia.texture = _fila_imagens[_indice_atual]
	imagem_sequencia.visible = true

	# Se já chegou na última imagem da sequência, inicia os 5 segundos mínimos na tela final
	if _indice_atual == _fila_imagens.size() - 1:
		_iniciar_contagem_final()

func _input(event: InputEvent) -> void:
	if _finalizada or _aguardando_final or not _pode_avancar:
		return

	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_avancar_proxima_imagem()
	elif event is InputEventScreenTouch and event.pressed:
		_avancar_proxima_imagem()

func _avancar_proxima_imagem() -> void:
	if _finalizada or _aguardando_final or not _pode_avancar:
		return

	if _indice_atual < _fila_imagens.size() - 1:
		_pode_avancar = false
		_indice_atual += 1
		_mostrar_imagem_atual()

		if cooldown_tecla > 0.0 and is_inside_tree():
			await get_tree().create_timer(cooldown_tecla).timeout
			if is_inside_tree():
				_pode_avancar = true
		else:
			_pode_avancar = true
	else:
		_iniciar_contagem_final()

func _iniciar_contagem_final() -> void:
	if _aguardando_final or _finalizada:
		return
	_aguardando_final = true
	_pode_avancar = false

	if label_avancar and is_instance_valid(label_avancar):
		label_avancar.visible = false

	var espera: float = maxf(5.0, tempo_minimo_tela_final)
	if is_inside_tree():
		await get_tree().create_timer(espera).timeout

	if not is_inside_tree() or _finalizada:
		return

	_ir_para_tela_inicial()

func _resolver_caminho_tela_inicial() -> String:
	var caminho: String = cena_tela_inicial.strip_edges()
	if caminho != "" and ResourceLoader.exists(caminho):
		return caminho

	var candidatos: Array[String] = [
		"res://Scenes/tela_inicial.tscn",
		"res://Scenes/TelaInicial.tscn",
		"res://scenes/tela_inicial.tscn",
		"res://tela_inicial.tscn",
		"res://TelaInicial.tscn"
	]
	for cand in candidatos:
		if ResourceLoader.exists(cand):
			return cand

	return ""

func _ir_para_tela_inicial() -> void:
	if _finalizada:
		return
	_finalizada = true

	var destino: String = _resolver_caminho_tela_inicial()
	if destino != "":
		get_tree().change_scene_to_file(destino)
	else:
		push_warning("Cena tela_inicial não encontrada.")
		get_tree().quit()
