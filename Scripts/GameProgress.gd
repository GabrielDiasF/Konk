extends Node

const SAVE_PATH := "user://progresso.cfg"
const FASE_INICIAL := "res://Scenes/konk.tscn"

# Dicionário: chave = número da fase, valor = true se já foi concluída
var fases_concluidas: Dictionary = {}

# -1 indica que ainda não há integridade herdada de uma fase anterior (usa o padrão da fase)
var integridade_atual: int = -1

# Cheat global para liberar todas as fases
var todas_fases_desbloqueadas: bool = false

# Caminho da última fase jogada para tentar novamente após a morte
var ultima_fase_caminho: String = FASE_INICIAL

var _ultima_cena_observada: String = ""

func _ready() -> void:
	carregar_progresso()

func _process(_delta: float) -> void:
	var cena := get_tree().current_scene
	if not cena:
		return
	var caminho := cena.scene_file_path
	if caminho == "" or caminho == _ultima_cena_observada:
		return
	_ultima_cena_observada = caminho

	# Ignora telas de menu, seleção de fases e tela de morte
	if _eh_cena_de_fase(caminho):
		definir_fase_atual(caminho)

func _eh_cena_de_fase(caminho: String) -> bool:
	var nome := caminho.get_file().to_lower()
	if nome.contains("morte") or nome.contains("game_over") or nome.contains("gameover"):
		return false
	if nome.contains("inicial") or nome.contains("menu") or nome == "fases.tscn":
		return false
	return caminho.begins_with("res://Scenes/")

func fase_esta_desbloqueada(numero_fase: int) -> bool:
	if todas_fases_desbloqueadas:
		return true
	# A Fase 1 sempre começa liberada
	if numero_fase <= 1:
		return true
	# Para ir para a fase N, é preciso ter concluído a fase N - 1
	return bool(fases_concluidas.get(numero_fase - 1, false))

func concluir_fase(numero_fase: int) -> void:
	fases_concluidas[numero_fase] = true
	salvar_progresso()

func definir_fase_atual(caminho_cena: String) -> void:
	if caminho_cena == "":
		return
	ultima_fase_caminho = caminho_cena
	salvar_progresso()

func obter_fase_tentar_novamente(fallback: String = FASE_INICIAL) -> String:
	if ultima_fase_caminho != "" and ResourceLoader.exists(ultima_fase_caminho):
		return ultima_fase_caminho
	if fallback != "" and ResourceLoader.exists(fallback):
		return fallback
	return FASE_INICIAL

func ativar_cheat_fases(salvar: bool = true) -> void:
	todas_fases_desbloqueadas = true
	if salvar:
		salvar_progresso()

func desativar_cheat_fases(salvar: bool = true) -> void:
	todas_fases_desbloqueadas = false
	if salvar:
		salvar_progresso()

func salvar_integridade(valor: int) -> void:
	integridade_atual = max(0, valor)
	salvar_progresso()

func resetar_integridade() -> void:
	integridade_atual = -1
	salvar_progresso()

func salvar_progresso() -> void:
	var config := ConfigFile.new()
	for fase_num in fases_concluidas.keys():
		config.set_value("fases", str(fase_num), fases_concluidas[fase_num])
	config.set_value("status", "integridade_atual", integridade_atual)
	config.set_value("status", "ultima_fase_caminho", ultima_fase_caminho)
	config.set_value("cheat", "todas_fases_desbloqueadas", todas_fases_desbloqueadas)
	config.save(SAVE_PATH)

func carregar_progresso() -> void:
	fases_concluidas.clear()
	integridade_atual = -1
	todas_fases_desbloqueadas = false
	ultima_fase_caminho = FASE_INICIAL
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) == OK:
		if config.has_section("fases"):
			for key in config.get_section_keys("fases"):
				fases_concluidas[int(key)] = bool(config.get_value("fases", key, false))
		integridade_atual = int(config.get_value("status", "integridade_atual", -1))
		ultima_fase_caminho = str(config.get_value("status", "ultima_fase_caminho", FASE_INICIAL))
		todas_fases_desbloqueadas = bool(config.get_value("cheat", "todas_fases_desbloqueadas", false))
