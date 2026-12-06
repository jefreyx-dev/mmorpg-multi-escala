# Teste dos Marcos 70–79: fundação e escala.
# Cobre save versionado/migrações/backup, áudio adaptativo, clima e mundo vivo,
# NPCs/economia, eventos dinâmicos, leilão/caravanas, guildas, servidor local,
# performance e localização/tutorial/acessibilidade.
extends SceneTree

const SaveSystem = preload("res://scripts/save_system.gd")
const Audio = preload("res://scripts/audio_system.gd")
const Mundo = preload("res://scripts/world_clock_system.gd")
const Vivo = preload("res://scripts/living_world_system.gd")
const Eventos = preload("res://scripts/dynamic_event_system.gd")
const Leilao = preload("res://scripts/auction_system.gd")
const Guildas = preload("res://scripts/guild_system.gd")
const Gateway = preload("res://scripts/multiplayer_gateway.gd")
const Desempenho = preload("res://scripts/performance_system.gd")
const Localizacao = preload("res://scripts/localization_system.gd")
const Mercado = preload("res://scripts/market_system.gd")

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
		"nome": "Aurora", "raca_id": "elfos", "raca": "elfos", "genero": "Feminino",
		"atributos": {
			"forca": 30.0, "destreza": 30.0, "inteligencia": 30.0,
			"vitalidade": 25.0, "sabedoria": 30.0, "carisma": 30.0,
		},
		"atributos_base": {
			"forca": 30.0, "destreza": 30.0, "inteligencia": 30.0,
			"vitalidade": 25.0, "sabedoria": 30.0, "carisma": 30.0,
		},
		"nivel": 50, "xp_atual": 0, "xp_total": 0, "pontos_atributo": 0,
		"pontos_habilidade": 0, "ranks_habilidade": {}, "classe_id": "",
		"historico_classes": [], "inventario": {"madeira_bruta": 10, "pocao_menor": 1},
		"equipamento": {"arma": "", "armadura": "", "acessorio": ""},
		"sorte_profissao": {}, "coletas_profissao": {}, "ferramenta_inicial_entregue": true,
		"desgaste_ferramentas": {}, "estados": {}, "estados_negativos": [], "mobs_respawn": {},
		"ouro": 8000, "gloria": 100, "marco10_migrado": true,
		"planeta": {"id": "planeta_vale", "nome": "Vale de Aether", "seed": 20261204},
		"ascensao": {"concluida": true, "raca_id": "elfos", "deus": "Sylvana", "em": 1, "nivel_deus": 3},
		"deus": true,
		"cosmos": {"fe": 200.0, "planetas": [
			{"id": "planeta_vale", "nome": "Vale de Aether", "vida": 80.0, "populacao": 500.0,
				"templos": 1, "adoracao": 40.0, "estabilidade": 70.0, "destruido": false,
				"bioma_nome": "Planície", "fe": 30.0},
		]},
		"rts": {"recursos": {"madeira": 200.0, "pedra": 200.0, "comida": 10.0, "ouro": 150.0}},
	}


func _run() -> void:
	_limpar_save()
	_testar_save()
	_testar_audio()
	_testar_mundo()
	_testar_mundo_vivo()
	_testar_eventos()
	_testar_leilao()
	_testar_guildas()
	_testar_multiplayer()
	_testar_performance()
	_testar_localizacao()
	await _testar_cena_fundacao()
	_limpar_save()


func _limpar_save() -> void:
	for caminho in ["user://personagem.json", "user://personagem.bak", "user://personagem.tmp"]:
		if FileAccess.file_exists(caminho):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(caminho))


func _testar_save() -> void:
	_limpar_save()
	var antigo := _personagem()
	antigo.erase("raca_id")
	antigo.erase("_versao_save")
	var arquivo := FileAccess.open("user://personagem.json", FileAccess.WRITE)
	arquivo.store_string(JSON.stringify(antigo))
	arquivo.close()
	var carregado := SaveSystem.carregar()
	_verificar(not carregado.is_empty(), "save antigo abre")
	_verificar(int(carregado.get("_versao_save", 0)) == 3, "save antigo é migrado para a versão 3")
	_verificar(str(carregado.get("raca_id", "")) == "elfos", "migração preenche raca_id")
	_verificar((carregado.get("_migracoes", []) as Array).has("1->2"), "migração 1->2 é registrada")
	var uma_vez := SaveSystem.migrar(carregado)
	var duas_vezes := SaveSystem.migrar(uma_vez)
	_verificar(JSON.stringify(uma_vez) == JSON.stringify(duas_vezes), "migração é idempotente")
	_verificar(SaveSystem.salvar(carregado), "personagem migrado é salvo")
	_verificar(SaveSystem.salvar(carregado), "segundo salvamento cria o backup")
	_verificar(FileAccess.file_exists("user://personagem.bak"), "backup automático existe")
	var corromper := FileAccess.open("user://personagem.json", FileAccess.WRITE)
	corromper.store_string("{corrompido")
	corromper.close()
	var recuperado := SaveSystem.carregar()
	_verificar(not recuperado.is_empty(), "save corrompido recupera o backup")
	_verificar(str(recuperado.get("nome", "")) == "Aurora", "backup recuperado tem o personagem")
	_limpar_save()


func _testar_audio() -> void:
	var heroi := _personagem()
	var dados := Audio.carregar_dados()
	Audio.normalizar_personagem(heroi, dados)
	_verificar(Audio.faixa_para_estado("cosmos") == "cosmos", "fase cosmos escolhe a faixa cósmica")
	_verificar(Audio.faixa_para_estado("mundo", "floresta") == "mundo_floresta", "bioma escolhe a faixa do mundo")
	_verificar(Audio.faixa_para_estado("mundo", "floresta", true) == "combate", "combate sobrepõe a faixa")
	var ambiente := Audio.atualizar_ambiente(heroi, "masmorra", "", true, 1.0, dados)
	_verificar(bool(ambiente.get("mudou", false)), "trocar de estado muda a faixa")
	_verificar(float(ambiente.get("intensidade", 0.0)) >= 1.0, "combate intensifica a música")
	_verificar((ambiente.get("camadas", []) as Array).has("combate"), "camada de combate entra")
	var volume_antes := float(heroi["audio"]["canais"].get("Musica", 0.0))
	var ajuste := Audio.ajustar_canal(heroi, "Musica", -3.0, dados)
	_verificar(bool(ajuste.get("ok", false)), "volume do canal é ajustado")
	_verificar(float(heroi["audio"]["canais"].get("Musica", 0.0)) < volume_antes, "o volume diminui")
	Audio.alternar_mudo(heroi, dados)
	_verificar(bool(heroi["audio"].get("mudo", false)), "mute é ativado")
	var sfx := Audio.registrar_sfx(heroi, "coleta", dados)
	_verificar(bool(sfx.get("ok", false)), "SFX de coleta é registrado")
	_verificar(int(heroi["audio"]["sfx"].get("coleta", 0)) == 1, "contador de SFX persiste")
	SaveSystem.salvar(heroi)
	var salvo := SaveSystem.carregar()
	Audio.normalizar_personagem(salvo, dados)
	_verificar(bool(salvo["audio"].get("mudo", false)), "mute sobrevive ao save")
	_verificar(float(salvo["audio"]["canais"].get("Musica", 0.0)) < volume_antes, "volume sobrevive ao save")
	_limpar_save()


func _testar_mundo() -> void:
	var heroi := _personagem()
	var dados := Mundo.carregar_dados()
	Mundo.normalizar_personagem(heroi, dados)
	heroi["mundo"]["tempo"] = 7.0
	heroi["mundo"]["dia"] = 1
	var passo := Mundo.avancar(heroi, 12.0 / float(dados.get("relogio", {}).get("horas_por_segundo", 0.02)), "floresta", dados)
	_verificar(bool(passo.get("ok", false)), "o relógio avança")
	_verificar(is_equal_approx(float(heroi["mundo"].get("tempo", 0.0)), 19.0), "doze horas viram noite")
	_verificar(Mundo.periodo(heroi, dados) == "noite", "o período noturno é detectado")
	_verificar(not (heroi["mundo"].get("previsao", []) as Array).is_empty(), "há previsão do tempo")
	Mundo.definir_clima(heroi, "chuva", dados)
	_verificar(Mundo.fator_coleta(heroi, dados) < 1.0, "chuva reduz a coleta")
	_verificar(Mundo.visibilidade(heroi, dados) < 1.0, "chuva reduz a visibilidade")
	heroi["mundo"]["dia"] = 29
	Mundo.normalizar_personagem(heroi, dados)
	_verificar(Mundo.estacao_para_dia(29, dados) == "verao", "a estação muda com os dias")
	SaveSystem.salvar(heroi)
	var salvo := SaveSystem.carregar()
	Mundo.normalizar_personagem(salvo, dados)
	_verificar(int(salvo["mundo"].get("dia", 0)) == 29, "o ciclo do mundo sobrevive ao save")
	_verificar(str(salvo["mundo"].get("clima", "")) == "chuva", "o clima sobrevive ao save")
	_verificar(Mundo.hud(salvo, dados).contains("Dia 29"), "o HUD mostra dia e clima")
	_limpar_save()


func _testar_mundo_vivo() -> void:
	var heroi := _personagem()
	var dados := Vivo.carregar_dados()
	Vivo.normalizar_personagem(heroi, dados)
	var trabalho := Vivo.atividade_npc(heroi, "prefeito_valdo", 10.0, dados)
	_verificar(str(trabalho.get("atividade", "")) == "trabalho", "o NPC vai ao trabalho de manhã")
	_verificar(str(trabalho.get("local", "")) == "praça", "o NPC trabalha na praça")
	var sono := Vivo.atividade_npc(heroi, "prefeito_valdo", 23.0, dados)
	_verificar(str(sono.get("atividade", "")) == "sono", "o NPC dorme à noite")
	Vivo.atualizar(heroi, 10.0, 1000.0, dados)
	var estoque_antes := int(heroi["mundo_vivo"]["lojas"]["mercado_vale"]["estoque"].get("pocao_menor", 0))
	Vivo.atualizar(heroi, 12.0, 1000.0 + 7200.0, dados)
	var estoque_depois := int(heroi["mundo_vivo"]["lojas"]["mercado_vale"]["estoque"].get("pocao_menor", 0))
	_verificar(estoque_depois >= estoque_antes, "a loja reabastece com o tempo")
	var ouro_antes := Mercado.ouro(heroi)
	var preco_antes := Vivo.preco(heroi, "mercado_vale", "pocao_menor", dados)
	var compra := Vivo.comprar(heroi, "mercado_vale", "pocao_menor", 2, dados)
	_verificar(bool(compra.get("ok", false)), "a compra na loja viva funciona")
	_verificar(Mercado.ouro(heroi) < ouro_antes, "a compra gasta ouro")
	_verificar(int(heroi["inventario"].get("pocao_menor", 0)) >= 3, "o item entra no inventário")
	_verificar(Vivo.preco(heroi, "mercado_vale", "pocao_menor", dados) >= preco_antes, "o preço reage ao estoque")
	_verificar(not Vivo.fofoca(heroi, dados).is_empty(), "há fofoca na cidade")
	SaveSystem.salvar(heroi)
	var salvo := SaveSystem.carregar()
	Vivo.normalizar_personagem(salvo, dados)
	_verificar(not (salvo["mundo_vivo"].get("memoria", []) as Array).is_empty(), "a memória dos NPCs persiste")
	_limpar_save()


func _testar_eventos() -> void:
	var heroi := _personagem()
	var dados := Eventos.carregar_dados()
	Eventos.normalizar_personagem(heroi, dados)
	var gerado := Eventos.gerar(heroi, {"comida": 5.0}, 1000.0, dados)
	_verificar(bool(gerado.get("ok", false)), "evento nasce de condição real")
	var evento: Dictionary = gerado.get("evento", {})
	_verificar(str(evento.get("modelo", "")) == "colheita_escassa", "evento de colheita é gerado")
	_verificar(int(evento.get("escolhas", []).size()) == 3, "evento oferece escolhas")
	var comida_antes := float(heroi["rts"]["recursos"].get("comida", 0.0))
	var escolha := Eventos.escolher(heroi, str(evento.get("id", "")), "racionar", dados)
	_verificar(bool(escolha.get("ok", false)), "a escolha é aplicada")
	_verificar(float(heroi["rts"]["recursos"].get("comida", 0.0)) > comida_antes, "a escolha altera o resultado")
	_verificar((heroi["eventos_dinamicos"]["ativos"] as Array).is_empty(), "o evento resolvido sai dos ativos")
	_verificar((heroi["eventos_dinamicos"]["historico"] as Array).size() == 1, "o evento entra no histórico")
	var segundo := Eventos.gerar(heroi, {"comida": 2.0}, 2000.0, dados)
	var ativo: Dictionary = segundo.get("evento", {})
	ativo["expira_em"] = 2500.0
	heroi["eventos_dinamicos"]["ativos"] = [ativo]
	var expirou := Eventos.expirar(heroi, 3000.0, dados)
	_verificar(int(expirou.get("expirados", 0)) == 1, "evento expira no prazo")
	_verificar(Eventos.texto_painel(heroi, dados).contains("Eventos ativos"), "o painel lista os eventos")
	SaveSystem.salvar(heroi)
	var salvo := SaveSystem.carregar()
	Eventos.normalizar_personagem(salvo, dados)
	_verificar((salvo["eventos_dinamicos"]["historico"] as Array).size() >= 2, "o histórico de eventos persiste")
	_limpar_save()


func _testar_leilao() -> void:
	var heroi := _personagem()
	var dados := Leilao.carregar_dados()
	Leilao.normalizar_personagem(heroi, dados)
	var madeira_antes := int(heroi["inventario"].get("madeira_bruta", 0))
	var ouro_antes := Mercado.ouro(heroi)
	var venda := Leilao.criar_ordem(heroi, "venda", "madeira_bruta", 2, 10, dados)
	_verificar(bool(venda.get("ok", false)), "ordem de venda é criada")
	_verificar(Mercado.ouro(heroi) < ouro_antes, "a taxa da ordem é cobrada")
	_verificar(int(heroi["inventario"].get("madeira_bruta", 0)) == madeira_antes - 2, "a venda retira o item")
	var ordem_id := str((venda.get("ordem", {}) as Dictionary).get("id", ""))
	var ouro_pos_taxa := Mercado.ouro(heroi)
	var executou := Leilao.executar_ordem(heroi, ordem_id, dados)
	_verificar(bool(executou.get("ok", false)), "a ordem de venda executa")
	_verificar(Mercado.ouro(heroi) > ouro_pos_taxa, "a venda rende ouro")
	_verificar(not Leilao.historico_precos(heroi, "madeira_bruta").is_empty(), "o histórico de preços é gravado")
	var compra := Leilao.criar_ordem(heroi, "compra", "pocao_menor", 1, 30, dados)
	_verificar(bool(compra.get("ok", false)), "ordem de compra é criada")
	var compra_id := str((compra.get("ordem", {}) as Dictionary).get("id", ""))
	var antes_item := int(heroi["inventario"].get("pocao_menor", 0))
	Leilao.executar_ordem(heroi, compra_id, dados)
	_verificar(int(heroi["inventario"].get("pocao_menor", 0)) == antes_item + 1, "a compra entrega o item")
	var caravana := Leilao.enviar_caravana(heroi, "cidade_vale", "refugio", "madeira_bruta", 2, 5000.0, dados)
	_verificar(bool(caravana.get("ok", false)), "a caravana parte")
	var caravana_id := str((caravana.get("caravana", {}) as Dictionary).get("id", ""))
	var entrega := Leilao.avancar_caravana(heroi, caravana_id, 5000.0 + 10000.0, dados)
	_verificar(bool(entrega.get("ok", false)), "a caravana chega ao destino")
	_verificar((heroi["leilao"]["caravanas"] as Array).is_empty(), "a caravana concluída sai da estrada")
	SaveSystem.salvar(heroi)
	var salvo := SaveSystem.carregar()
	Leilao.normalizar_personagem(salvo, dados)
	_verificar(not (salvo["leilao"]["historico"] as Array).is_empty(), "o histórico do leilão persiste")
	_limpar_save()


func _testar_guildas() -> void:
	var heroi := _personagem()
	var dados := Guildas.carregar_dados()
	Guildas.normalizar_personagem(heroi, dados)
	var ouro_antes := Mercado.ouro(heroi)
	var criada := Guildas.criar_guilda(heroi, "Irmandade da Aurora", dados)
	_verificar(bool(criada.get("ok", false)), "a guilda é fundada")
	_verificar(Mercado.ouro(heroi) < ouro_antes, "fundar a guilda custa ouro")
	_verificar(Guildas.cargo_de(heroi) == "lider", "o fundador é líder")
	_verificar(Guildas.tem_permissao(heroi, "meta", "", dados), "o líder pode iniciar metas")
	_verificar(not Guildas.tem_permissao(heroi, "cargo", "membro", dados), "o membro não muda cargos")
	var convite := Guildas.convidar(heroi, "Bardo", "membro", dados)
	_verificar(bool(convite.get("ok", false)), "o líder convida um membro")
	var promovido := Guildas.definir_cargo(heroi, "Bardo", "oficial", dados)
	_verificar(bool(promovido.get("ok", false)), "o líder promove o membro")
	_verificar(Guildas.cargo_de(heroi, "Bardo") == "oficial", "o cargo do membro muda")
	var cofre := Guildas.depositar_cofre(heroi, 100, dados)
	_verificar(bool(cofre.get("ok", false)), "o cofre recebe ouro")
	_verificar(int(Guildas.atual(heroi).get("cofre", 0)) == 100, "o cofre guarda o valor")
	var meta := Guildas.iniciar_meta(heroi, "cofre_de_guerra", dados)
	_verificar(bool(meta.get("ok", false)), "a meta é iniciada")
	var gloria_antes := int(heroi.get("gloria", 0))
	var concluiu := Guildas.contribuir_meta(heroi, 500, dados)
	_verificar(bool(concluiu.get("concluida", false)), "a meta é concluída")
	_verificar(int(heroi.get("gloria", 0)) > gloria_antes, "a meta concede glória")
	_verificar(Guildas.reputacao(heroi, "irmandade") >= 10.0, "a reputação da irmandade sobe")
	_verificar(Guildas.texto_painel(heroi, dados).contains("Irmandade da Aurora"), "o painel mostra a guilda")
	SaveSystem.salvar(heroi)
	var salvo := SaveSystem.carregar()
	Guildas.normalizar_personagem(salvo, dados)
	_verificar(not Guildas.atual(salvo).is_empty(), "a guilda persiste no save")
	_limpar_save()


func _testar_multiplayer() -> void:
	var servidor := Gateway.criar_servidor()
	var conta_a := Gateway.criar_conta(servidor, "aurora", "segredo1")
	var conta_b := Gateway.criar_conta(servidor, "bardo", "segredo2")
	_verificar(bool(conta_a.get("ok", false)) and bool(conta_b.get("ok", false)), "duas contas são criadas")
	_verificar(not bool(Gateway.criar_conta(servidor, "aurora", "outra").get("ok", true)), "usuário duplicado é recusado")
	_verificar(not bool(Gateway.autenticar(servidor, "aurora", "errada").get("ok", true)), "senha errada é recusada")
	var auth_a := Gateway.autenticar(servidor, "aurora", "segredo1")
	var auth_b := Gateway.autenticar(servidor, "bardo", "segredo2")
	var sessao := Gateway.criar_sessao(servidor, _personagem(), 4)
	var sessao_id := str(sessao.get("sessao", ""))
	var entrada_a := Gateway.entrar(servidor, sessao_id, auth_a.get("conta", {}))
	var entrada_b := Gateway.entrar(servidor, sessao_id, auth_b.get("conta", {}))
	_verificar(bool(entrada_a.get("ok", false)) and bool(entrada_b.get("ok", false)), "dois clientes entram")
	var conta_a_id := str((auth_a.get("conta", {}) as Dictionary).get("id", ""))
	var conta_b_id := str((auth_b.get("conta", {}) as Dictionary).get("id", ""))
	var acao := Gateway.aplicar_acao(servidor, sessao_id, conta_a_id, {"tipo": "mover", "x": 12.0, "y": 1.0, "z": -4.0})
	_verificar(bool(acao.get("ok", false)), "o cliente A move no servidor")
	var sync_b := Gateway.sincronizar(servidor, sessao_id, conta_b_id)
	_verificar(is_equal_approx(float((sync_b.get("estado", {}) as Dictionary).get("posicao", {}).get("x", 0.0)), 12.0),
		"o cliente B vê o mesmo estado")
	var fala := Gateway.aplicar_acao(servidor, sessao_id, conta_b_id, {"tipo": "dizer", "texto": "Saudações!"})
	_verificar(bool(fala.get("ok", false)), "o chat é replicado")
	var anti_cheat := Gateway.aplicar_acao(servidor, sessao_id, conta_a_id, {"tipo": "gastar_ouro", "valor": 999999})
	_verificar(not bool(anti_cheat.get("ok", true)), "o anti-cheat rejeita valor absurdo")
	_verificar((servidor.get("moderacao", []) as Array).size() > 0, "a moderação registra a tentativa")
	Gateway.desconectar(servidor, sessao_id, conta_b_id)
	var reconexao := Gateway.reconectar(servidor, sessao_id, auth_b.get("conta", {}))
	_verificar(bool(reconexao.get("ok", false)), "o cliente B reconecta")
	_verificar(int(reconexao.get("versao", 0)) >= int(acao.get("versao", 0)), "a reconexão recebe a versão atual")
	var offline := Gateway.modo_offline()
	_verificar(bool(offline.get("offline", false)), "o fallback offline existe")
	var heroi := _personagem()
	_verificar(Gateway.salvar_offline(heroi), "o modo offline salva localmente")
	_limpar_save()


func _testar_performance() -> void:
	var heroi := _personagem()
	var dados := Desempenho.carregar_dados()
	Desempenho.normalizar_personagem(heroi, dados)
	_verificar(Desempenho.nivel_lod(10.0, dados) == 0, "perto usa LOD 0")
	_verificar(Desempenho.nivel_lod(30.0, dados) == 1, "médio usa LOD 1")
	_verificar(Desempenho.nivel_lod(60.0, dados) == 2, "longe usa LOD 2")
	_verificar(Desempenho.nivel_lod(300.0, dados) == 3, "muito longe é descartado")
	var entidades: Array = []
	for i in 100:
		entidades.append({"id": i, "distancia": float(i)})
	var orcamento := Desempenho.orcamento_ia(entidades, dados)
	_verificar((orcamento.get("ativas", []) as Array).size() == 48, "a IA respeita o orçamento")
	_verificar(int(orcamento.get("economizadas", 0)) == 52, "as entidades distantes economizam IA")
	var chunks: Array = []
	for i in 10:
		chunks.append({"id": i, "x": float(i * 32), "z": 0.0})
	var streaming := Desempenho.selecionar_chunks({"x": 64.0, "z": 0.0}, chunks, dados)
	_verificar((streaming.get("carregar", []) as Array).size() == 2, "o streaming limita chunks por frame")
	var pool_a := Desempenho.pool_adquirir(heroi, "projeteis", dados)
	var pool_b := Desempenho.pool_adquirir(heroi, "projeteis", dados)
	Desempenho.pool_devolver(heroi, "projeteis", str(pool_a.get("id", "")))
	var pool_c := Desempenho.pool_adquirir(heroi, "projeteis", dados)
	_verificar(str(pool_c.get("id", "")) == str(pool_a.get("id", "")), "o pool reutiliza objetos devolvidos")
	for i in 120:
		Desempenho.registrar_frame(heroi, 1.0 / 60.0, 300.0, dados)
	var resumo := Desempenho.resumo(heroi, dados)
	_verificar(float(resumo.get("fps_medio", 0.0)) >= 55.0, "as métricas registram 60 FPS")
	_verificar(bool(resumo.get("saudavel", false)), "o desempenho é saudável")
	var estresse := Desempenho.teste_estresse(heroi, dados)
	_verificar(bool(estresse.get("ok", false)), "o teste de estresse roda")
	_verificar(int(estresse.get("ia_ativa", 999)) <= 48, "o estresse mantém o orçamento de IA")
	_verificar(Desempenho.texto_hud(heroi, dados).contains("FPS"), "o HUD de performance é gerado")
	_limpar_save()


func _testar_localizacao() -> void:
	var heroi := _personagem()
	var dados := Localizacao.carregar_dados()
	Localizacao.normalizar_personagem(heroi, dados)
	_verificar(Localizacao.t("saudacao", "pt", {"nome": "Aurora"}).contains("Bem-vindo"), "texto em português")
	_verificar(Localizacao.t("saudacao", "en", {"nome": "Aurora"}).contains("Welcome"), "texto em inglês")
	_verificar(Localizacao.t("saudacao", "es", {"nome": "Aurora"}).contains("Bienvenido"), "texto em espanhol")
	_verificar(Localizacao.t("chave_inexistente", "en") == "chave_inexistente", "chave ausente cai no próprio nome")
	_verificar(Localizacao.plural("item", 1, "pt").contains("1 item"), "plural singular")
	_verificar(Localizacao.plural("item", 3, "pt").contains("3 itens"), "plural correto")
	_verificar(Localizacao.formatar_numero(1234.0, "pt") == "1.234", "formatação de número em português")
	_verificar(Localizacao.formatar_numero(1234.0, "en") == "1,234", "formatação de número em inglês")
	var invalido := Localizacao.definir_idioma(heroi, "fr")
	_verificar(not bool(invalido.get("ok", true)), "idioma indisponível é recusado")
	Localizacao.definir_idioma(heroi, "en")
	_verificar(Localizacao.idioma(heroi) == "en", "o idioma é trocado")
	var escala := Localizacao.definir_acessibilidade(heroi, "escala_ui", 2.0, dados)
	_verificar(bool(escala.get("ok", false)), "a escala de UI é ajustada")
	_verificar(is_equal_approx(Localizacao.escala_ui(heroi), 1.5), "a escala respeita o máximo")
	Localizacao.remapear(heroi, "atacar", "g")
	_verificar(Localizacao.tecla(heroi, "atacar") == "G", "a tecla é remapeada")
	var passo := Localizacao.tutorial_passo(heroi, "mundo", dados)
	_verificar(str(passo.get("id", "")) == "mover", "o tutorial começa no movimento")
	Localizacao.concluir_passo(heroi, "mover")
	var proximo := Localizacao.tutorial_passo(heroi, "mundo", dados)
	_verificar(str(proximo.get("id", "")) == "interagir", "o tutorial avança")
	var progresso := Localizacao.progresso_tutorial(heroi, dados)
	_verificar(int(progresso.get("concluidos", 0)) >= 1, "o progresso do tutorial é contado")
	_verificar(Localizacao.texto_config(heroi, dados).contains("EN"), "o resumo de configuração mostra o idioma")
	SaveSystem.salvar(heroi)
	var salvo := SaveSystem.carregar()
	Localizacao.normalizar_personagem(salvo, dados)
	_verificar(Localizacao.idioma(salvo) == "en", "o idioma persiste no save")
	_verificar(is_equal_approx(Localizacao.escala_ui(salvo), 1.5), "a acessibilidade persiste no save")
	_verificar((salvo["configuracoes"]["tutorial"]["concluidos"] as Array).has("mover"), "o tutorial persiste no save")
	_limpar_save()


func _testar_cena_fundacao() -> void:
	var heroi := _personagem()
	var dados_guilda := Guildas.carregar_dados()
	Guildas.normalizar_personagem(heroi, dados_guilda)
	Guildas.criar_guilda(heroi, "Irmandade da Aurora", dados_guilda)
	var dados_evento := Eventos.carregar_dados()
	Eventos.normalizar_personagem(heroi, dados_evento)
	Eventos.gerar(heroi, {"comida": 3.0}, 1000.0, dados_evento)
	SaveSystem.salvar(heroi)
	var cena: Node = load("res://scenes/FundacaoPainel.tscn").instantiate()
	root.add_child(cena)
	await process_frame
	await process_frame
	var rotulo_mundo: Label = cena.get("rotulo_mundo") as Label
	var rotulo_guilda: Label = cena.get("rotulo_guilda") as Label
	var rotulo_eventos: Label = cena.get("rotulo_eventos") as Label
	var lista: VBoxContainer = cena.get("lista_eventos") as VBoxContainer
	var rotulo_config: Label = cena.get("rotulo_tutorial") as Label
	_verificar(rotulo_mundo != null and rotulo_mundo.text.contains("Dia"), "a cena mostra o relógio do mundo")
	_verificar(rotulo_guilda != null and rotulo_guilda.text.contains("Irmandade da Aurora"), "a cena mostra a guilda")
	_verificar(rotulo_eventos != null and rotulo_eventos.text.contains("Eventos ativos"), "a cena mostra os eventos")
	_verificar(lista != null and lista.get_child_count() >= 1, "a cena lista as escolhas do evento")
	_verificar(rotulo_config != null and rotulo_config.text.contains("Idioma"), "a cena mostra idioma e tutorial")
	cena.queue_free()
	await process_frame
	_limpar_save()
