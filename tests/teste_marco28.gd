# Teste do Marco 28 (Fase 3): Fúria dos Deuses, Adoração, tributo de
# clemência, envio de Glória, Cometa Destruidor, destruição e migração.
# Cobre os dados, a normalização, as mortes, as ações, o tributo, o envio de
# Glória, o bloqueio/liberação do cometa, o ataque ao cometa, a destruição
# com perda de ouro/itens, a devolução de atributos, os textos, a persistência
# e a integração no painel do reino/HUD.
extends SceneTree

const Furia = preload("res://scripts/furia_system.gd")
const Divino = preload("res://scripts/divine_system.gd")
const Gloria = preload("res://scripts/glory_system.gd")
const LogSystem = preload("res://scripts/log_system.gd")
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


func _personagem(deus: bool = true) -> Dictionary:
	var personagem := {
		"nome": "Aurora", "raca_id": "elfos", "raca": "elfos", "genero": "Feminino",
		"atributos": {
			"forca": 20.0, "destreza": 40.0, "inteligencia": 30.0,
			"vitalidade": 25.0, "sabedoria": 25.0, "carisma": 20.0,
		},
		"atributos_base": {
			"forca": 20.0, "destreza": 40.0, "inteligencia": 30.0,
			"vitalidade": 25.0, "sabedoria": 25.0, "carisma": 20.0,
		},
		"nivel": 100, "xp_atual": 0, "xp_total": 0, "pontos_atributo": 0,
		"pontos_habilidade": 0, "ranks_habilidade": {}, "classe_id": "",
		"historico_classes": [], "inventario": {},
		"equipamento": {"arma": "", "armadura": "", "acessorio": ""},
		"sorte_profissao": {}, "coletas_profissao": {}, "ferramenta_inicial_entregue": true,
		"desgaste_ferramentas": {}, "estados": {}, "estados_negativos": [], "mobs_respawn": {},
		"ouro": 1000, "gloria": 100, "marco10_migrado": true,
		"planeta": {"id": "planeta_vale", "nome": "Vale de Aether", "seed": 20261204},
	}
	if deus:
		personagem["ascensao"] = {
			"concluida": true, "raca_id": "elfos",
			"deus": "Sylvana, a Flecheira", "em": 1, "nivel_deus": 1,
		}
		personagem["deus"] = true
	return personagem


func _run() -> void:
	_limpar_save()
	_testar_dados()
	_testar_normalizacao()
	_testar_mortes()
	_testar_acoes()
	_testar_gloria()
	_testar_tributo()
	_testar_cometa()
	_testar_destruicao()
	_testar_textos()
	_testar_persistencia()
	await _testar_mundo()
	_limpar_save()


func _testar_dados() -> void:
	var dados := Furia.carregar_dados()
	_verificar(not dados.is_empty(), "os dados da Fúria carregam")
	_verificar(Furia.regra(dados, "furia_maxima", 0.0) > 0.0, "há teto de Fúria")
	_verificar(Furia.regra(dados, "limiar_cometa", 0.0) > 1.0, "o cometa exige Fúria acima da Adoração")
	var lista := Furia.perfis(dados)
	_verificar(lista.size() == 9, "há um perfil por raça (nove Deuses)")
	var racas: Dictionary = {}
	for entrada in lista:
		if not entrada is Dictionary:
			continue
		var perfil: Dictionary = entrada
		var rid := str(perfil.get("raca_id", ""))
		racas[rid] = true
		_verificar(not str(perfil.get("nome", "")).is_empty(), "o perfil %s tem nome" % rid)
		_verificar((perfil.get("furia", []) as Array).size() > 0, "o perfil %s tem fontes de Fúria" % rid)
	for esperado in ["humanos", "orcs", "elfos", "druidas", "magos", "anoes", "sereias", "fadas", "povo_lagarto"]:
		_verificar(racas.has(esperado), "há perfil para %s" % esperado)


func _testar_normalizacao() -> void:
	var heroi := _personagem()
	Furia.normalizar_personagem(heroi)
	var estado := Furia.estado(heroi)
	_verificar(estado.has("valor"), "save novo cria o medidor de Fúria")
	_verificar(estado.has("bencao"), "save novo cria o medidor de Bênção")
	_verificar(estado.has("cometa"), "save novo cria o estado do cometa")
	_verificar(int(estado.get("dia", -1)) >= 0, "save novo tem dia")
	_verificar((estado.get("historico", []) as Array).is_empty(), "save novo começa sem histórico")

	heroi["furia"] = {"valor": 999.0, "bencao": -5.0, "cometa": {"forca": -1.0}}
	Furia.normalizar_personagem(heroi)
	_verificar(is_equal_approx(Furia.valor(heroi), Furia.furia_maxima()),
		"a Fúria é limitada ao teto")
	_verificar(is_zero_approx(Furia.bencao(heroi)), "a Bênção não fica negativa")


func _testar_mortes() -> void:
	var heroi := _personagem()
	Furia.normalizar_personagem(heroi)
	var antes := Furia.valor(heroi)
	var morte := Furia.registrar_morte(heroi, "mob", 1000.0, "lobo")
	_verificar(bool(morte.get("ok", false)), "a morte de mob é registrada")
	_verificar(Furia.valor(heroi) > antes, "a morte de mob aumenta a Fúria")
	var registros := LogSystem.registros_por_categoria(heroi, "furia")
	_verificar(registros.size() >= 1, "a Sala de Log registra a Fúria")

	var antes_jogador := Furia.valor(heroi)
	Furia.registrar_morte(heroi, "jogador", 1001.0, "jogador")
	_verificar(Furia.valor(heroi) > antes_jogador, "a morte de jogador também aumenta a Fúria")

	# A morte de mob alinhada ao perfil também rende Bênção.
	var bencao_antes := Furia.bencao(heroi)
	Furia.registrar_morte(heroi, "mob", 1002.0, "mob")
	_verificar(Furia.bencao(heroi) >= bencao_antes, "a morte alinhada rende Bênção")


func _testar_acoes() -> void:
	var heroi := _personagem()
	Furia.normalizar_personagem(heroi)
	var antes := Furia.bencao(heroi)
	var acao := Furia.registrar_acao(heroi, "caca", 1000.0)
	_verificar(bool(acao.get("ok", false)), "a ação de caça é aceita pelo perfil dos elfos")
	_verificar(Furia.bencao(heroi) > antes, "a ação alinhada aumenta a Bênção")

	var antes_furia := Furia.valor(heroi)
	var ruim := Furia.registrar_acao(heroi, "desperdicio", 1001.0)
	_verificar(bool(ruim.get("ok", false)), "a ação de desperdício é aceita")
	_verificar(Furia.valor(heroi) > antes_furia, "a ação de desperdício aumenta a Fúria")

	var neutra := Furia.registrar_acao(heroi, "dancar", 1002.0)
	_verificar(not bool(neutra.get("ok", true)), "ação fora do perfil não altera medidores")


func _testar_gloria() -> void:
	var heroi := _personagem()
	Furia.normalizar_personagem(heroi)
	# Sobe a Fúria antes para o envio ao Supremo ter o que reduzir.
	for i in 20:
		Furia.registrar_morte(heroi, "mob", 1000.0 + float(i), "mob")
	var antes := Furia.valor(heroi)
	var envio_deus := Furia.enviar_gloria(heroi, 10, "deus", 1100.0)
	_verificar(bool(envio_deus.get("ok", false)), "envia Glória ao Deus")
	_verificar(Furia.valor(heroi) > antes, "a Glória ao Deus aumenta a Fúria")
	_verificar(Gloria.gloria(heroi) < 100, "a Glória é gasta no envio")

	var antes_sup := Furia.valor(heroi)
	var envio_sup := Furia.enviar_gloria(heroi, 10, "supremo", 1101.0)
	_verificar(bool(envio_sup.get("ok", false)), "envia Glória ao Supremo")
	_verificar(Furia.valor(heroi) < antes_sup, "a Glória ao Supremo reduz a Fúria")

	var sem_gloria := _personagem()
	sem_gloria["gloria"] = 0
	Furia.normalizar_personagem(sem_gloria)
	var falha := Furia.enviar_gloria(sem_gloria, 10, "deus", 1102.0)
	_verificar(not bool(falha.get("ok", true)), "sem Glória o envio é bloqueado")


func _testar_tributo() -> void:
	var heroi := _personagem()
	Furia.normalizar_personagem(heroi)
	Divino.normalizar_personagem(heroi)
	var ador_antes := Divino.adoracao(heroi)
	var ouro_antes := int(heroi.get("ouro", 0))
	var tributo := Furia.registrar_tributo_clemencia(heroi, 100, 1000.0)
	_verificar(bool(tributo.get("ok", false)), "o tributo de clemência é aceito")
	_verificar(Divino.adoracao(heroi) > ador_antes, "o tributo aumenta a Adoração")
	_verificar(int(heroi.get("ouro", 0)) < ouro_antes, "o tributo gasta ouro")
	_verificar(int(Furia.estado(heroi).get("tributos_hoje", 0)) == 1, "o tributo conta no dia")

	var limite := int(Furia.regra(Furia.carregar_dados(), "limite_tributo_dia", 3.0))
	for i in range(1, limite):
		Furia.registrar_tributo_clemencia(heroi, 100, 1001.0 + float(i))
	var bloqueado := Furia.pode_doar_tributo(heroi, 1002.0)
	_verificar(not bool(bloqueado.get("ok", true)), "o limite diário bloqueia novo tributo")

	var sem_ouro := _personagem()
	sem_ouro["ouro"] = 0
	Furia.normalizar_personagem(sem_ouro)
	var sem_recurso := Furia.registrar_tributo_clemencia(sem_ouro, 100, 1000.0)
	_verificar(not bool(sem_recurso.get("ok", true)), "sem ouro o tributo é bloqueado")


func _testar_cometa() -> void:
	var heroi := _personagem()
	Furia.normalizar_personagem(heroi)
	Divino.normalizar_personagem(heroi)
	# Adoração inicial 50 e Fúria inicial 20: o cometa fica bloqueado.
	var bloqueado := Furia.pode_lancar_cometa(heroi, 1000.0)
	_verificar(not bool(bloqueado.get("ok", true)), "sem Fúria suficiente o cometa é bloqueado")

	# Sobe a Fúria acima de 1,25× a Adoração.
	for i in 120:
		Furia.registrar_morte(heroi, "mob", 1000.0 + float(i), "mob")
	var liberado := Furia.pode_lancar_cometa(heroi, 2000.0)
	_verificar(bool(liberado.get("ok", false)), "com Fúria alta o cometa é liberado")
	_verificar(float(liberado.get("forca", 0.0)) > 0.0, "o cometa tem força calculada")

	var lancamento := Furia.lancar_cometa(heroi, 2000.0)
	_verificar(bool(lancamento.get("ok", false)), "o Supremo lança o cometa")
	var status := Furia.status_cometa(heroi, 2001.0)
	_verificar(bool(status.get("ativo", false)), "o cometa fica em rota")
	_verificar(float(status.get("restante", 0.0)) > 0.0, "o cometa tem contagem regressiva")

	var forca_antes := float(status.get("forca", 0.0))
	var ataque := Furia.atacar_cometa(heroi, 2002.0)
	_verificar(bool(ataque.get("ok", false)), "o jogador ataca o cometa com mana divina")
	_verificar(float(ataque.get("forca", forca_antes)) < forca_antes, "o ataque enfraquece o cometa")

	# Força o fim do prazo e resolve a destruição.
	var estado := Furia.estado(heroi)
	var cometa: Dictionary = estado.get("cometa", {})
	cometa["fim"] = 2003.0
	heroi["furia"]["cometa"] = cometa
	var resolucao := Furia.atualizar_cometa(heroi, 2004.0)
	_verificar(bool(resolucao.get("resolvido", false)), "o cometa é resolvido ao fim do prazo")
	_verificar(str(resolucao.get("resultado", "")) in ["destruido", "parcial", "salvo"],
		"o resultado do cometa é coerente")


func _testar_destruicao() -> void:
	var heroi := _personagem()
	heroi["ouro"] = 1000
	heroi["inventario"] = {
		"pedra_bruta": 3, "madeira_bruta": 2, "fragmento_cripta": 1, "gema_lunar": 1,
	}
	Furia.normalizar_personagem(heroi)
	var resultado := Furia.destruir_planeta(heroi, 3000.0, false)
	_verificar(bool(resultado.get("ok", false)), "a destruição total é aplicada")
	var perda: Dictionary = resultado.get("perda", {})
	_verificar(int(perda.get("ouro_perdido", 0)) == 300, "a destruição total perde 30% do ouro")
	_verificar(int(perda.get("itens_removidos", -1)) >= 0, "a destruição informa os itens removidos")
	_verificar(int(perda.get("itens_removidos", 0)) <= 5, "a perda de itens respeita o limite")
	var planeta: Dictionary = heroi.get("planeta", {})
	_verificar(bool(planeta.get("destruido", false)), "o planeta é marcado como destruído")
	_verificar(str(planeta.get("id", "")) == "planeta_refugio", "o jogador migra para o Refúgio de Aether")
	_verificar(str(planeta.get("migrado_de", "")) == "planeta_vale", "a migração guarda a origem")
	_verificar(int(resultado.get("devolvidos", -1)) >= 0, "os pontos de atributo são devolvidos")
	_verificar(int(heroi.get("pontos_atributo", 0)) >= int(resultado.get("devolvidos", 0)),
		"os pontos devolvidos ficam disponíveis")

	var parcial_heroi := _personagem()
	parcial_heroi["ouro"] = 1000
	Furia.normalizar_personagem(parcial_heroi)
	var parcial := Furia.destruir_planeta(parcial_heroi, 3000.0, true)
	var perda_parcial: Dictionary = parcial.get("perda", {})
	_verificar(int(perda_parcial.get("ouro_perdido", 0)) == 150,
		"a destruição parcial perde 15% do ouro")
	_verificar(int(perda_parcial.get("itens_removidos", 99)) <= 2,
		"a destruição parcial perde no máximo dois itens")


func _testar_textos() -> void:
	var heroi := _personagem()
	Furia.normalizar_personagem(heroi)
	var status := Furia.texto_status(heroi)
	_verificar(status.contains("Fúria"), "o status mostra a Fúria")
	_verificar(status.contains("Bênção"), "o status mostra a Bênção")
	_verificar(status.contains("Adoração"), "o status mostra a Adoração")
	var hud := Furia.texto_hud(heroi)
	_verificar(hud.contains("Fúria"), "o HUD mostra a Fúria")
	var perfil := Furia.texto_perfil(heroi)
	_verificar(perfil.contains("Sylvana"), "o perfil mostra o Deus da raça")
	var inativo := Furia.texto_cometa(heroi, 1000.0)
	_verificar(not inativo.is_empty(), "o texto do cometa inativo existe")


func _testar_persistencia() -> void:
	var heroi := _personagem()
	Furia.normalizar_personagem(heroi)
	Furia.registrar_morte(heroi, "mob", 1000.0, "lobo")
	Furia.registrar_tributo_clemencia(heroi, 100, 1000.0)
	SaveSystem.salvar(heroi)
	var salvo := SaveSystem.carregar()
	Furia.normalizar_personagem(salvo)
	_verificar(Furia.valor(salvo) > 0.0, "o save guarda a Fúria")
	_verificar((Furia.estado(salvo).get("historico", []) as Array).size() >= 1,
		"o save guarda o histórico da Fúria")
	_limpar_save()


func _testar_mundo() -> void:
	var heroi := _personagem(true)
	SaveSystem.salvar(heroi)
	var cena: Node = load("res://scenes/Main.tscn").instantiate()
	root.add_child(cena)
	await process_frame
	await process_frame

	var dados_furia: Dictionary = cena.get("dados_furia") as Dictionary
	_verificar(not dados_furia.is_empty(), "o mundo carrega os dados da Fúria")
	var rotulo: Label = cena.get("rotulo_furia_info") as Label
	_verificar(rotulo != null, "o painel do reino cria a seção da Fúria")
	if rotulo != null:
		cena.call("_atualizar_painel_reino")
		_verificar(rotulo.text.contains("Fúria"), "a seção da Fúria mostra o medidor")
	var hud: Label = cena.get("rotulo_reino_hud") as Label
	cena.call("_atualizar_hud_reino")
	_verificar(hud != null and hud.text.contains("Fúria"),
		"o HUD do reino mostra a Fúria")
	var botao: Button = cena.get("botao_tributo") as Button
	_verificar(botao != null, "o painel do reino cria o botão de tributo")
	var categoria := LogSystem.nome_categoria(LogSystem.carregar_dados(), "furia")
	_verificar(categoria == "Fúria", "a Sala de Log tem a categoria Fúria")

	cena.queue_free()
	await process_frame
	_limpar_save()


func _limpar_save() -> void:
	var caminho := "user://personagem.json"
	if FileAccess.file_exists(caminho):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(caminho))
