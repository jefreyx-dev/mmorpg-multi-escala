# Teste do Marco 22: níveis até 100, Ascensão e estátua do jogador.
# Cobre os 9 deuses, as regras da Ascensão, o altar/painel no mundo, a
# estátua com o nick e o gancho real de combate (vitória e derrota).
extends SceneTree

const Ascensao = preload("res://scripts/ascension_system.gd")
const SaveSystem = preload("res://scripts/save_system.gd")
const LogSystem = preload("res://scripts/log_system.gd")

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


func _personagem(nivel: int = 100) -> Dictionary:
	return {
		"nome": "Aurora", "raca_id": "elfos", "raca": "Elfos", "genero": "Feminino",
		"atributos": {
			"forca": 20.0, "destreza": 40.0, "inteligencia": 30.0,
			"vitalidade": 25.0, "sabedoria": 25.0, "carisma": 20.0,
		},
		"atributos_base": {
			"forca": 20.0, "destreza": 40.0, "inteligencia": 30.0,
			"vitalidade": 25.0, "sabedoria": 25.0, "carisma": 20.0,
		},
		"multiplicadores": {
			"forca": 1.0, "destreza": 2.0, "inteligencia": 1.5,
			"vitalidade": 1.0, "sabedoria": 1.0, "carisma": 1.0,
		},
		"nivel": nivel, "xp_atual": 0, "xp_total": 0, "pontos_atributo": 0,
		"pontos_habilidade": 0, "ranks_habilidade": {}, "classe_id": "",
		"historico_classes": [], "inventario": {},
		"equipamento": {"arma": "", "armadura": "", "acessorio": ""},
		"sorte_profissao": {}, "coletas_profissao": {}, "ferramenta_inicial_entregue": true,
		"desgaste_ferramentas": {}, "estados": {}, "estados_negativos": [], "mobs_respawn": {},
		"ouro": 200, "gloria": 0, "marco10_migrado": true,
	}


func _run() -> void:
	_testar_dados()
	_testar_regras()
	await _testar_mundo()
	await _testar_combate()


func _testar_dados() -> void:
	var dados := Ascensao.carregar_dados()
	var lista := Ascensao.deuses(dados)
	_verificar(lista.size() == 9, "existem 9 deuses NPC")
	var raca_ids: Dictionary = {}
	var ids: Dictionary = {}
	for entrada in lista:
		if not entrada is Dictionary:
			continue
		var deus: Dictionary = entrada
		raca_ids[str(deus.get("raca_id", ""))] = true
		ids[str(deus.get("id", ""))] = true
	_verificar(raca_ids.size() == 9, "cada uma das 9 raças tem um deus")
	_verificar(ids.size() == 9, "os ids dos deuses são únicos")

	var elfos := Ascensao.deus_da_raca({"raca_id": "elfos"}, dados)
	_verificar(str(elfos.get("nome", "")).contains("Sylvana"), "deus dos elfos é Sylvana")
	_verificar(int(elfos.get("vida", 0)) > 0 and int(elfos.get("dano", 0)) > 0,
		"deus tem vida e dano")
	var orcs := Ascensao.deus_da_raca({"raca_id": "orcs"}, dados)
	_verificar(str(orcs.get("nome", "")).contains("Gruum"), "deus dos orcs é Gruum")
	_verificar(Ascensao.deus_da_raca({"raca_id": "inexistente"}, dados).is_empty(),
		"raça sem deus devolve vazio")


func _testar_regras() -> void:
	var vazio := {}
	Ascensao.normalizar_personagem(vazio)
	_verificar(vazio.is_empty(), "personagem vazio continua vazio")

	var heroi := _personagem(50)
	Ascensao.normalizar_personagem(heroi)
	_verificar(heroi.get("ascensao") is Dictionary, "normalização cria o estado da Ascensão")
	_verificar(not Ascensao.concluida(heroi), "personagem novo não é Deus")
	_verificar(not bool(heroi.get("deus", false)), "flag de Deus começa falsa")
	var texto_baixo := Ascensao.texto_status(heroi)
	_verificar(texto_baixo.contains("nível 100") and texto_baixo.contains("Sylvana"),
		"status abaixo do 100 pede o nível 100")

	heroi["nivel"] = 100
	var texto_pronto := Ascensao.texto_status(heroi)
	_verificar(texto_pronto.contains("Enfrente") and texto_pronto.contains("Sylvana"),
		"status no 100 chama o combate")

	var config := Ascensao.config_encontro(heroi)
	_verificar(str(config.get("tipo", "")) == "ascensao", "encontro é do tipo ascensão")
	_verificar(str(config.get("cena_retorno", "")) == "res://scenes/Main.tscn",
		"combate volta para o mundo")
	_verificar(int(config.get("nivel", 0)) == 100, "deus é nível 100")
	_verificar(str(config.get("nome", "")).contains("Sylvana"), "encontro usa o deus da raça")
	_verificar(int(config.get("recompensa_xp", -1)) == 0, "Ascensão não dá XP comum")
	_verificar(Ascensao.config_encontro({"raca_id": "inexistente"}).is_empty(),
		"raça sem deus não monta encontro")

	var estado := Ascensao.concluir(heroi, "Sylvana, a Flecheira")
	_verificar(bool(estado.get("concluida", false)), "concluir marca a Ascensão")
	_verificar(Ascensao.concluida(heroi), "personagem agora é Deus")
	_verificar(bool(heroi.get("deus", false)), "flag de Deus fica verdadeira")
	_verificar(str(estado.get("raca_id", "")) == "elfos", "estado guarda a raça")
	_verificar(int(estado.get("em", 0)) > 0, "estado guarda o instante")
	_verificar(Ascensao.deus_nome(heroi).contains("Sylvana"), "nome do deus é preservado")
	_verificar(Ascensao.texto_status(heroi).contains("Ascensão concluída"),
		"status após a Ascensão confirma o feito")

	# Persistência no save.
	SaveSystem.salvar(heroi)
	var salvo := SaveSystem.carregar()
	Ascensao.normalizar_personagem(salvo)
	_verificar(Ascensao.concluida(salvo), "save guarda a Ascensão")
	_verificar(bool(salvo.get("deus", false)), "save guarda a flag de Deus")
	_verificar(Ascensao.deus_nome(salvo).contains("Sylvana"), "save guarda o deus")


func _testar_mundo() -> void:
	# Personagem nível 100, ainda não Deus: altar e painel disponíveis.
	var heroi := _personagem(100)
	SaveSystem.salvar(heroi)
	var cena: Node = load("res://scenes/Main.tscn").instantiate()
	root.add_child(cena)
	await process_frame
	await process_frame

	var altar: Node = cena.get("altar_ascensao")
	_verificar(altar != null, "altar da Ascensão foi criado no mundo")
	var cidade: Node = cena.cidades_mundo[0] if cena.cidades_mundo.size() > 0 else null
	if altar != null and cidade != null:
		_verificar(altar.global_position.distance_to(cidade.global_position) < 12.0,
			"altar fica na praça da cidade")
		cena.jogador_atual.position = altar.global_position + Vector3(1.5, 0.0, 0.0)
		await process_frame
		_verificar(cena.call("_altar_proximo") != null, "jogador perto do altar é reconhecido")
		cena.call("_atualizar_prompt_farm")
		_verificar(str(cena.rotulo_interacao.text).contains("Altar da Ascensão"),
			"prompt mostra o altar")
		cena.call("_ao_pressionar_coletar")
		await process_frame
		_verificar(bool(cena.get("_ascensao_aberta")), "E abre o painel da Ascensão")
		_verificar(cena.painel_ascensao.visible, "painel da Ascensão aparece")
		_verificar(not cena.botao_ascensao.disabled, "botão de Ascensão habilitado no nível 100")
		_verificar(str(cena.rotulo_ascensao_info.text).contains("Sylvana"),
			"painel mostra o deus da raça")

		# Abaixo do nível 100 o botão fica desabilitado.
		cena.personagem["nivel"] = 50
		cena.call("_atualizar_painel_ascensao")
		_verificar(cena.botao_ascensao.disabled, "botão desabilitado abaixo do nível 100")
		_verificar(str(cena.rotulo_ascensao_info.text).contains("nível 100"),
			"painel pede o nível 100")
		cena.personagem["nivel"] = 100
		cena.call("_atualizar_painel_ascensao")
		cena.call("_fechar_ascensao")
		await process_frame
		_verificar(not cena.painel_ascensao.visible, "painel da Ascensão fecha")
		_verificar(not bool(cena.get("_ascensao_aberta")), "estado da Ascensão é limpo")

	cena.queue_free()
	await process_frame

	# Personagem já Deus: estátua com o nick na praça.
	var deus := _personagem(100)
	Ascensao.normalizar_personagem(deus)
	Ascensao.concluir(deus, "Sylvana, a Flecheira")
	SaveSystem.salvar(deus)
	var cena_deus: Node = load("res://scenes/Main.tscn").instantiate()
	root.add_child(cena_deus)
	await process_frame
	await process_frame
	var estatua: Node = cena_deus.get("estatua_ascensao")
	_verificar(estatua != null, "estátua do jogador foi criada")
	if estatua != null:
		_verificar(_contem_label3d(estatua, "Aurora"), "estátua mostra o nick do jogador")
		_verificar(_contem_label3d(estatua, "Sylvana"), "estátua mostra o deus alcançado")
		if cena_deus.cidades_mundo.size() > 0:
			var cidade_deus: Node = cena_deus.cidades_mundo[0]
			_verificar(estatua.global_position.distance_to(cidade_deus.global_position) < 12.0,
				"estátua fica na praça da cidade")
	cena_deus.queue_free()
	await process_frame


func _testar_combate() -> void:
	# Vitória: o gancho real do combate marca o personagem como Deus.
	var heroi := _personagem(100)
	SaveSystem.salvar(heroi)
	set_meta("config_encontro", Ascensao.config_encontro(heroi))
	var combate: Node = load("res://scenes/Combat.tscn").instantiate()
	root.add_child(combate)
	await process_frame
	await process_frame
	combate.call("_finalizar_combate", true)
	await process_frame
	var salvo := SaveSystem.carregar()
	_verificar(Ascensao.concluida(salvo), "vitória na Ascensão marca o personagem como Deus")
	_verificar(bool(salvo.get("deus", false)), "vitória grava a flag de Deus")
	_verificar(Ascensao.deus_nome(salvo).contains("Sylvana"), "vitória grava o deus vencido")
	_verificar(LogSystem.registros_por_categoria(salvo, "geral").size() >= 1,
		"Ascensão grava no log geral")
	combate.queue_free()
	await process_frame

	# Derrota: não marca a Ascensão e permite tentar de novo.
	var derrotado := _personagem(100)
	SaveSystem.salvar(derrotado)
	set_meta("config_encontro", Ascensao.config_encontro(derrotado))
	var combate_perdido: Node = load("res://scenes/Combat.tscn").instantiate()
	root.add_child(combate_perdido)
	await process_frame
	await process_frame
	combate_perdido.call("_finalizar_combate", false)
	await process_frame
	var salvo_perdido := SaveSystem.carregar()
	_verificar(not Ascensao.concluida(salvo_perdido), "derrota não conclui a Ascensão")
	_verificar(not bool(salvo_perdido.get("deus", false)), "derrota não marca Deus")
	combate_perdido.queue_free()
	await process_frame

	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://personagem.json"))


func _contem_label3d(no: Node, texto: String) -> bool:
	if no is Label3D and (no as Label3D).text.contains(texto):
		return true
	for filho in no.get_children():
		if _contem_label3d(filho, texto):
			return true
	return false
