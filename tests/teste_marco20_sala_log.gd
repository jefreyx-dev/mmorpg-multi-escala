# Teste do Marco 20: Sala de Log (zoom máximo, estilo diorama).
# Cobre as regras puras do registro (normalização, limite, categorias,
# persistência), o diorama da sala, o painel no mundo, o zoom máximo e um
# gancho real de evento (plantio na base).
extends SceneTree

const Cfg = preload("res://data/game_config.gd")
const LogSystem = preload("res://scripts/log_system.gd")
const BaseSystem = preload("res://scripts/base_system.gd")
const Inventario = preload("res://scripts/inventory_system.gd")
const SaveSystem = preload("res://scripts/save_system.gd")

var falhas := 0


func _verificar(condicao: bool, mensagem: String) -> void:
	if condicao:
		print("OK: ", mensagem)
	else:
		falhas += 1
		print("FALHOU: ", mensagem)


func _initialize() -> void:
	await _run()
	print("RESULTADO: %d falha(s)" % falhas)
	quit(1 if falhas > 0 else 0)


func _personagem() -> Dictionary:
	return {
		"nome": "Teste", "raca_id": "fadas", "raca": "Fadas", "genero": "Feminino",
		"atributos": {"forca": 8, "destreza": 10, "inteligencia": 10, "vitalidade": 8, "sabedoria": 14, "carisma": 10},
		"atributos_base": {"forca": 8, "destreza": 10, "inteligencia": 10, "vitalidade": 8, "sabedoria": 14, "carisma": 10},
		"multiplicadores": {"forca": 1.0, "destreza": 1.25, "inteligencia": 1.5, "vitalidade": 1.0, "sabedoria": 1.5, "carisma": 1.25},
		"nivel": 1, "xp_atual": 0, "xp_total": 0, "pontos_atributo": 0,
		"pontos_habilidade": 0, "ranks_habilidade": {}, "classe_id": "",
		"historico_classes": [], "inventario": {},
		"equipamento": {"arma": "", "armadura": "", "acessorio": ""},
		"sorte_profissao": {}, "coletas_profissao": {}, "ferramenta_inicial_entregue": true,
		"desgaste_ferramentas": {}, "estados": {}, "estados_negativos": [], "mobs_respawn": {},
	}


func _run() -> void:
	var dados := LogSystem.carregar_dados()
	_testar_dados(dados)
	_testar_normalizacao(dados)
	_testar_registro(dados)
	_testar_persistencia(dados)
	await _testar_visual()
	await _testar_mundo()


func _testar_dados(dados: Dictionary) -> void:
	_verificar(int(dados.get("limite", 0)) == 200, "limite do registro é 200")
	_verificar(LogSystem.categorias(dados).size() == 15, "registro tem 15 categorias")
	_verificar(not LogSystem.categoria(dados, "combate").is_empty(), "combate é categoria válida")
	_verificar(not LogSystem.categoria(dados, "supremo").is_empty(), "supremo é categoria válida")
	_verificar(LogSystem.categoria(dados, "inexistente").is_empty(), "categoria desconhecida devolve vazio")
	_verificar(LogSystem.nome_categoria(dados, "missoes") == "Missões", "nome da categoria de missões")
	_verificar(LogSystem.cor_categoria(dados, "base") == Color("a8d08d"), "cor da categoria base")
	_verificar(LogSystem.nome_categoria(dados, "inexistente") == "Geral", "categoria desconhecida usa Geral")
	_verificar(LogSystem.limite({}) == 200, "limite padrão quando o dado falta")


func _testar_normalizacao(dados: Dictionary) -> void:
	var vazio := {}
	LogSystem.normalizar_personagem(vazio, dados)
	_verificar(vazio.is_empty(), "personagem vazio continua vazio")

	var heroi := {"nome": "Teste"}
	LogSystem.normalizar_personagem(heroi, dados)
	_verificar(heroi.get("log") is Array, "normalização cria o registro")
	_verificar(LogSystem.total(heroi) == 0, "registro começa vazio")

	heroi["log"] = [
		{"categoria": "base", "texto": "  "},
		"lixo",
		{"categoria": "base", "texto": "Plantou trigo", "em": 123, "quando": "01/01 10:00"},
	]
	LogSystem.normalizar_personagem(heroi, dados)
	_verificar(LogSystem.total(heroi) == 1, "entradas inválidas são descartadas")
	_verificar(str(LogSystem.registros(heroi)[0].get("texto", "")) == "Plantou trigo",
		"entrada válida é mantida")

	# Limite: registra mais que o teto e confere o corte dos mais antigos.
	heroi["log"] = []
	var maximo := LogSystem.limite(dados)
	for i in maximo + 5:
		LogSystem.registrar(heroi, "geral", "Entrada %d" % i, dados)
	_verificar(LogSystem.total(heroi) == maximo, "registro respeita o limite")
	var recente: Dictionary = LogSystem.registros_recentes(heroi, 1)[0]
	_verificar(str(recente.get("texto", "")).contains("%d" % (maximo + 4)),
		"registros recentes vêm primeiro")


func _testar_registro(dados: Dictionary) -> void:
	var heroi := {"log": []}
	var entrada := LogSystem.registrar(heroi, "combate", "Venceu uma fera.", dados)
	_verificar(not entrada.is_empty(), "registrar devolve a entrada")
	_verificar(LogSystem.total(heroi) == 1, "registrar acrescenta ao log")
	_verificar(str(entrada.get("categoria", "")) == "combate", "entrada guarda a categoria")
	_verificar(not str(entrada.get("quando", "")).is_empty(), "entrada guarda a data")
	_verificar(int(entrada.get("em", 0)) > 0, "entrada guarda o instante")

	var vazia := LogSystem.registrar(heroi, "geral", "   ", dados)
	_verificar(vazia.is_empty(), "texto vazio não é registrado")
	_verificar(LogSystem.total(heroi) == 1, "texto vazio não altera o log")

	LogSystem.registrar(heroi, "base", "Plantou cenoura.", dados)
	_verificar(LogSystem.registros_por_categoria(heroi, "base").size() == 1,
		"filtro por categoria funciona")
	_verificar(LogSystem.registros_por_categoria(heroi, "mercado").is_empty(),
		"filtro de categoria sem entradas fica vazio")

	LogSystem.limpar(heroi)
	_verificar(LogSystem.total(heroi) == 0, "limpar zera o registro")


func _testar_persistencia(dados: Dictionary) -> void:
	var heroi := _personagem()
	heroi["log"] = []
	LogSystem.registrar(heroi, "missoes", "Missão de teste concluída.", dados)
	SaveSystem.salvar(heroi)
	var recarregado := SaveSystem.carregar()
	_verificar(LogSystem.total(recarregado) == 1, "registro persiste no save")
	_verificar(str(LogSystem.registros(recarregado)[0].get("texto", "")).contains("Missão de teste"),
		"texto do registro persiste")


func _testar_visual() -> void:
	var sala: Node = load("res://scripts/log_room.gd").new()
	get_root().add_child(sala)
	await process_frame
	var diorama: Node3D = sala.get("_diorama") as Node3D
	_verificar(diorama != null, "sala tem diorama")
	_verificar(_malhas(sala).size() >= 30, "sala tem diorama low-poly detalhado")
	_verificar(_primeira_colisao(sala) != null, "sala tem colisão")
	_verificar(_tem_rotulo(sala), "sala tem rótulo flutuante")
	var ponto: Vector3 = sala.call("posicao_diorama")
	_verificar(ponto.y > sala.global_position.y, "ponto do diorama fica acima do chão")
	if diorama != null:
		var antes := diorama.rotation.y
		sala.call("_process", 1.0)
		_verificar(diorama.rotation.y > antes, "diorama gira devagar")
	sala.queue_free()
	await process_frame


func _testar_mundo() -> void:
	var heroi := _personagem()
	SaveSystem.salvar(heroi)
	var cena: Node = load("res://scenes/Main.tscn").instantiate()
	root.add_child(cena)
	await process_frame
	await process_frame

	var sala_no: Node = cena.get("sala_log_mundo")
	_verificar(sala_no != null, "Sala de Log foi criada no mundo")
	if sala_no == null:
		cena.queue_free()
		await process_frame
		return

	for mob in cena.get("mobs_no_mundo"):
		if is_instance_valid(mob):
			mob.call("definir_disponivel", false)
	cena.jogador_atual.position = sala_no.global_position + Vector3(2.0, 0.0, 0.0)
	await process_frame

	_verificar(cena.call("_sala_log_proxima") != null, "jogador perto da Sala de Log é reconhecido")
	cena.call("_atualizar_prompt_farm")
	_verificar(str(cena.rotulo_interacao.text).contains("Sala de Log"),
		"prompt mostra a Sala de Log")

	cena.camera_rig.set("nivel", 2)
	cena.call("_ao_pressionar_coletar")
	await process_frame
	_verificar(bool(cena.get("_log_aberta")), "E abre a Sala de Log")
	_verificar(cena.painel_log.visible, "painel do registro aparece")
	_verificar(int(cena.camera_rig.get("nivel")) == 0, "Sala de Log usa o zoom máximo (nível 0)")
	_verificar(bool(cena.camera_rig.get("_zoom_log_ativo")), "zoom da Sala de Log fica ativo")
	_verificar(cena.lista_log.get_child_count() >= 1, "painel lista o registro ou o aviso de vazio")

	# Registro direto + filtro: o painel mostra a entrada e respeita a categoria.
	cena.call("_registrar_log", "missoes", "Missão de teste no painel.")
	cena.call("_atualizar_painel_log")
	await process_frame
	_verificar(_contem_texto(cena.lista_log, "Missão de teste no painel."),
		"painel mostra a entrada registrada")
	cena.call("_ao_filtrar_log", "mercado")
	await process_frame
	_verificar(not _contem_texto(cena.lista_log, "Missão de teste no painel."),
		"filtro de mercado esconde a entrada de missão")
	cena.call("_ao_filtrar_log", "missoes")
	await process_frame
	_verificar(_contem_texto(cena.lista_log, "Missão de teste no painel."),
		"filtro de missões mostra a entrada")
	cena.call("_ao_filtrar_log", "todos")

	# E fecha e devolve o zoom que o jogador tinha.
	cena.call("_unhandled_input", _tecla_e())
	await process_frame
	_verificar(not bool(cena.get("_log_aberta")), "E fecha a Sala de Log")
	_verificar(not cena.painel_log.visible, "painel do registro some com E")
	_verificar(not bool(cena.camera_rig.get("_zoom_log_ativo")), "fechar sai do zoom da Sala de Log")
	_verificar(int(cena.camera_rig.get("nivel")) == 2, "zoom anterior é devolvido ao fechar")

	# Gancho real: plantar na base grava uma entrada na categoria base.
	cena.jogador_atual.position = cena.base_mundo.global_position + Vector3(2.0, 0.0, 0.0)
	await process_frame
	cena.call("_ao_pressionar_coletar")
	await process_frame
	cena.call("_ao_plantar", 0, "trigo")
	await process_frame
	_verificar(LogSystem.registros_por_categoria(cena.personagem, "base").size() >= 1,
		"plantar na base grava no registro")
	cena.call("_unhandled_input", _tecla_e())
	await process_frame

	cena.queue_free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://personagem.json"))


func _tecla_e() -> InputEventKey:
	var evento := InputEventKey.new()
	evento.keycode = KEY_E
	evento.pressed = true
	return evento


func _malhas(no: Node) -> Array[MeshInstance3D]:
	var lista: Array[MeshInstance3D] = []
	_coletar_malhas(no, lista)
	return lista


func _coletar_malhas(no: Node, lista: Array[MeshInstance3D]) -> void:
	if no is MeshInstance3D:
		lista.append(no as MeshInstance3D)
	for filho in no.get_children():
		_coletar_malhas(filho, lista)


func _primeira_colisao(no: Node) -> Shape3D:
	if no is CollisionShape3D:
		return (no as CollisionShape3D).shape
	for filho in no.get_children():
		var forma := _primeira_colisao(filho)
		if forma != null:
			return forma
	return null


func _tem_rotulo(no: Node) -> bool:
	if no is Label3D:
		return true
	for filho in no.get_children():
		if _tem_rotulo(filho):
			return true
	return false


func _contem_texto(no: Node, texto: String) -> bool:
	if no is Label and (no as Label).text.contains(texto):
		return true
	for filho in no.get_children():
		if _contem_texto(filho, texto):
			return true
	return false
