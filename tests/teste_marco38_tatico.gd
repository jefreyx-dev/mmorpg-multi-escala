# Teste dos Marcos 38–46: combate tático por turnos.
# Cobre grade, movimento, economia de ações, iniciativa, surpresa, superfícies,
# cobertura/linha de visão, empurrão, habilidades com área, concentração, IA,
# masmorra com salas/chaves/armadilhas, descanso e negociação.
extends SceneTree

const Tatico = preload("res://scripts/tactical_combat_system.gd")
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
		"historico_classes": [], "inventario": {},
		"equipamento": {"arma": "", "armadura": "", "acessorio": ""},
		"sorte_profissao": {}, "coletas_profissao": {}, "ferramenta_inicial_entregue": true,
		"desgaste_ferramentas": {}, "estados": {}, "estados_negativos": [], "mobs_respawn": {},
		"ouro": 100, "gloria": 0, "marco10_migrado": true,
		"planeta": {"id": "planeta_vale", "nome": "Vale de Aether", "seed": 20261204},
	}


func _dados_abertos() -> Dictionary:
	var dados := Tatico.carregar_dados()
	dados["obstaculos"] = []
	dados["elevacoes"] = []
	dados["superficies"] = {}
	return dados


func _run() -> void:
	_limpar_save()
	_testar_dados()
	_testar_criacao()
	_testar_movimento()
	_testar_acoes()
	_testar_iniciativa_e_surpresa()
	_testar_superficies()
	_testar_cobertura_e_visao()
	_testar_empurrao()
	_testar_habilidades()
	_testar_concentracao()
	_testar_ia()
	_testar_masmorra()
	_testar_negociacao()
	_testar_textos()
	await _testar_painel_combate()
	_limpar_save()


func _testar_dados() -> void:
	var dados := Tatico.carregar_dados()
	_verificar(not dados.is_empty(), "os dados táticos carregam")
	_verificar(Tatico.regra(dados, "tamanho", 0.0) == 7.0, "a grade tem sete células")
	_verificar(Tatico.regra(dados, "movimento", 0.0) >= 3.0, "há pontos de movimento")
	_verificar(dados.get("habilidades", []).size() >= 5, "há habilidades táticas")
	_verificar(dados.get("masmorra", {}).get("salas", []).size() >= 4, "a masmorra tem salas")
	_verificar(not Tatico.habilidades(dados).is_empty(), "a lista de habilidades é exposta")


func _testar_criacao() -> void:
	var estado := Tatico.criar_estado(_personagem(), [], {"seed": 7})
	_verificar(estado.get("unidades", []).size() == 2, "o estado cria herói e inimigo")
	_verificar(estado.get("ordem", []).size() == 2, "a ordem de iniciativa é criada")
	_verificar(int(estado.get("rodada", 0)) == 1, "o combate começa na rodada um")
	var jogador: Dictionary = Tatico._unidade(estado, "jogador")
	_verificar(float(jogador.get("vida", 0.0)) > 0.0, "o herói tem vida")
	_verificar(int(jogador.get("acoes", {}).get("principal", 0)) == 1,
		"o herói começa com uma ação principal")


func _testar_movimento() -> void:
	var dados := _dados_abertos()
	var estado := Tatico.criar_estado(_personagem(), [], {
		"seed": 11, "dados": dados, "jogador_x": 0, "jogador_y": 0,
	})
	var jogador: Dictionary = Tatico._unidade(estado, "jogador")
	_verificar(int(jogador.get("x", -1)) == 0 and int(jogador.get("y", -1)) == 0,
		"o herói começa na posição definida")
	var alcance := Tatico.alcance_movimento(estado, "jogador")
	_verificar(alcance.has("3,0"), "o alcance inclui três células de distância")
	_verificar(not alcance.has("4,0"), "o alcance respeita os pontos de movimento")
	var resultado := Tatico.mover(estado, "jogador", Vector2i(2, 0))
	_verificar(bool(resultado.get("ok", false)), "o herói pode mover-se")
	jogador = Tatico._unidade(estado, "jogador")
	_verificar(int(jogador.get("x", -1)) == 2, "a posição é atualizada")
	_verificar(float(jogador.get("movimento", 9.0)) == 1.0, "o custo do movimento é descontado")

	var bloqueado := Tatico.criar_estado(_personagem(), [], {
		"seed": 12, "dados": dados, "jogador_x": 0, "jogador_y": 0,
	})
	bloqueado["obstaculos"] = [[1, 0]]
	var sem_caminho := Tatico.caminho(bloqueado, "jogador", Vector2i(2, 0))
	_verificar(sem_caminho.size() > 2, "o caminho contorna a parede em vez de atravessá-la")
	var na_parede := Tatico.mover(bloqueado, "jogador", Vector2i(1, 0))
	_verificar(not bool(na_parede.get("ok", true)), "não é possível entrar na parede")

	var ocupado := Tatico.criar_estado(_personagem(), [
		{"nome": "Sentinela", "x": 1, "y": 0, "vida": 20.0},
	], {"seed": 13, "dados": dados, "jogador_x": 0, "jogador_y": 0})
	var colisao := Tatico.mover(ocupado, "jogador", Vector2i(1, 0))
	_verificar(not bool(colisao.get("ok", true)), "não é possível terminar o movimento sobre outra unidade")


func _testar_acoes() -> void:
	var dados := _dados_abertos()
	var estado := Tatico.criar_estado(_personagem(), [
		{"nome": "Rato", "x": 1, "y": 0, "vida": 200.0, "destreza": 5.0, "dano": 1.0},
	], {"seed": 21, "dados": dados, "jogador_x": 0, "jogador_y": 0})
	Tatico.proximo_turno(estado)
	var primeiro := Tatico.atacar(estado, "jogador", "inimigo_1")
	_verificar(bool(primeiro.get("ok", false)), "a primeira ação principal é permitida")
	var segundo := Tatico.atacar(estado, "jogador", "inimigo_1")
	_verificar(not bool(segundo.get("ok", true)), "não é possível usar duas ações principais")
	var defesa := Tatico.defender(estado, "jogador")
	_verificar(not bool(defesa.get("ok", true)), "defender também consome a ação principal")
	var jogador: Dictionary = Tatico._unidade(estado, "jogador")
	_verificar(int(jogador.get("acoes", {}).get("bonus", 0)) == 1,
		"a ação bônus continua disponível")
	var item := Tatico.usar_item(estado, "jogador")
	_verificar(bool(item.get("ok", false)), "a ação bônus usa um item")
	var segundo_item := Tatico.usar_item(estado, "jogador")
	_verificar(not bool(segundo_item.get("ok", true)), "a ação bônus também é única")


func _testar_iniciativa_e_surpresa() -> void:
	var dados := _dados_abertos()
	var estado := Tatico.criar_estado(_personagem(), [
		{"nome": "Lento", "x": 5, "y": 5, "destreza": 5.0, "vida": 20.0},
	], {"seed": 31, "dados": dados})
	_verificar(str(estado["ordem"][0]) == "jogador", "maior destreza age primeiro")

	var surpresa := Tatico.criar_estado({
		"nome": "Aurora", "atributos": {"destreza": 5.0, "forca": 10.0, "sabedoria": 10.0, "carisma": 10.0},
	}, [
		{"nome": "Emboscador", "x": 5, "y": 5, "destreza": 40.0, "vida": 20.0},
	], {"seed": 32, "dados": dados, "surpresa": "jogador"})
	var primeiro := Tatico.proximo_turno(surpresa)
	_verificar(primeiro == "jogador", "a emboscada pula o primeiro turno inimigo")
	_verificar(surpresa.get("pulados", []).is_empty(), "a surpresa é consumida uma única vez")

	var fuga := Tatico.criar_estado(_personagem(), [
		{"nome": "Perseguidor", "x": 5, "y": 5, "vida": 20.0},
	], {"seed": 33, "dados": dados, "jogador_x": 0, "jogador_y": 0})
	Tatico.proximo_turno(fuga)
	var fugiu := false
	for i in 20:
		var tentativa := Tatico.fugir(fuga, "jogador")
		if bool(tentativa.get("fuga", false)):
			fugiu = true
			break
		fuga["unidades"][0]["acoes"]["principal"] = 1
	_verificar(fugiu, "a fuga encerra o encontro")
	_verificar(bool(fuga.get("encerrado", false)), "o combate termina após a fuga")


func _testar_superficies() -> void:
	var dados := _dados_abertos()
	var estado := Tatico.criar_estado(_personagem(), [
		{"nome": "Alvo", "x": 2, "y": 0, "vida": 100.0},
	], {"seed": 41, "dados": dados, "jogador_x": 0, "jogador_y": 0})
	Tatico.aplicar_superficie(estado, 1, 0, "fogo")
	_verificar(Tatico.superficie(estado, 1, 0) == "fogo", "a superfície de fogo é criada")
	var jogador: Dictionary = Tatico._unidade(estado, "jogador")
	var vida_antes := float(jogador.get("vida", 0.0))
	var movimento := Tatico.mover(estado, "jogador", Vector2i(1, 0))
	_verificar(bool(movimento.get("ok", false)), "entrar no fogo é permitido")
	_verificar(float(Tatico._unidade(estado, "jogador").get("vida", 0.0)) < vida_antes,
		"entrar em chamas causa dano")

	var gelo := Tatico.criar_estado(_personagem(), [
		{"nome": "Alvo", "x": 2, "y": 0, "vida": 100.0},
	], {"seed": 42, "dados": dados, "jogador_x": 0, "jogador_y": 0})
	Tatico.aplicar_superficie(gelo, 1, 0, "gelo")
	var entrou := Tatico.mover(gelo, "jogador", Vector2i(1, 0))
	_verificar(bool(entrou.get("ok", false)), "o gelo pode ser atravessado")
	_verificar(int(gelo.get("superficies", {}).size()) >= 1, "o gelo permanece no tabuleiro")

	var combos := Tatico.criar_estado(_personagem(), [], {"seed": 43, "dados": dados})
	Tatico.aplicar_superficie(combos, 0, 1, "agua")
	Tatico.aplicar_superficie(combos, 0, 1, "gelo")
	_verificar(Tatico.superficie(combos, 0, 1) == "gelo", "água e gelo formam uma placa")
	Tatico.aplicar_superficie(combos, 0, 2, "oleo")
	Tatico.aplicar_superficie(combos, 0, 2, "fogo")
	_verificar(Tatico.superficie(combos, 0, 2) == "", "fogo e óleo explodem e removem a superfície")
	_verificar("\n".join(combos.get("log", [])).contains("explodem"),
		"a combinação de superfícies é registrada")


func _testar_cobertura_e_visao() -> void:
	var dados := _dados_abertos()
	var estado := Tatico.criar_estado(_personagem(), [
		{"nome": "Arqueiro", "x": 2, "y": 0, "vida": 50.0},
	], {"seed": 51, "dados": dados, "jogador_x": 0, "jogador_y": 0})
	_verificar(Tatico.linha_de_visao(estado, "jogador", "inimigo_1"),
		"o campo aberto tem linha de visão")
	estado["obstaculos"] = [[1, 0]]
	_verificar(not Tatico.linha_de_visao(estado, "jogador", "inimigo_1"),
		"uma parede bloqueia a linha de visão")

	var cobertura := Tatico.criar_estado(_personagem(), [
		{"nome": "Covarde", "x": 2, "y": 0, "vida": 50.0},
	], {"seed": 52, "dados": dados, "jogador_x": 0, "jogador_y": 0})
	cobertura["obstaculos"] = [[2, 1]]
	_verificar(Tatico.cobertura(cobertura, "jogador", "inimigo_1") != "nenhuma",
		"um obstáculo próximo concede cobertura")


func _testar_empurrao() -> void:
	var dados := _dados_abertos()
	var estado := Tatico.criar_estado(_personagem(), [
		{"nome": "Alvo", "x": 1, "y": 0, "vida": 100.0, "destreza": 1.0},
	], {"seed": 61, "dados": dados, "jogador_x": 0, "jogador_y": 0})
	Tatico.proximo_turno(estado)
	var resultado := Tatico.empurrar(estado, "jogador", "inimigo_1")
	_verificar(bool(resultado.get("ok", false)), "o empurrão é resolvido")
	_verificar(int(resultado.get("movidos", 0)) > 0, "o alvo é movido")
	var alvo: Dictionary = Tatico._unidade(estado, "inimigo_1")
	_verificar(int(alvo.get("x", 0)) > 1, "a posição do alvo muda")

	var queda := Tatico.criar_estado(_personagem(), [
		{"nome": "No Alto", "x": 1, "y": 0, "vida": 100.0, "destreza": 1.0},
	], {"seed": 62, "dados": dados, "jogador_x": 0, "jogador_y": 0})
	queda["elevacoes"] = [[1, 0]]
	Tatico.proximo_turno(queda)
	var empurrado := Tatico.empurrar(queda, "jogador", "inimigo_1")
	_verificar(float(empurrado.get("dano", 0.0)) > 0.0, "cair de altura causa dano de impacto")


func _testar_habilidades() -> void:
	var dados := _dados_abertos()
	var estado := Tatico.criar_estado(_personagem(), [
		{"nome": "A", "x": 2, "y": 0, "vida": 100.0, "destreza": 1.0},
		{"nome": "B", "x": 2, "y": 1, "vida": 100.0, "destreza": 1.0},
	], {"seed": 71, "dados": dados, "jogador_x": 0, "jogador_y": 0})
	Tatico.proximo_turno(estado)
	var resultado := Tatico.usar_habilidade(estado, "jogador", "onda_ignea", Vector2i(2, 0), dados)
	_verificar(bool(resultado.get("ok", false)), "a habilidade de área é conjurada")
	_verificar(int(resultado.get("afetados", 0)) >= 2, "a área atinge os dois inimigos válidos")
	_verificar(Tatico.superficie(estado, 2, 0) == "fogo", "a habilidade deixa fogo no chão")
	var jogador: Dictionary = Tatico._unidade(estado, "jogador")
	_verificar(float(jogador.get("mana", 99.0)) < 40.0, "conjurar gasta mana")
	var segunda := Tatico.usar_habilidade(estado, "jogador", "onda_ignea", Vector2i(2, 0), dados)
	_verificar(not bool(segunda.get("ok", true)), "a mesma ação principal não é usada duas vezes")

	var sem_mana := Tatico.criar_estado(_personagem(), [
		{"nome": "Alvo", "x": 2, "y": 0, "vida": 100.0},
	], {"seed": 72, "dados": dados, "jogador_x": 0, "jogador_y": 0})
	sem_mana["unidades"][0]["mana"] = 0.0
	Tatico.proximo_turno(sem_mana)
	var bloqueada := Tatico.usar_habilidade(sem_mana, "jogador", "onda_ignea", Vector2i(2, 0), dados)
	_verificar(not bool(bloqueada.get("ok", true)), "sem mana a habilidade é bloqueada")


func _testar_concentracao() -> void:
	var dados := _dados_abertos()
	var estado := Tatico.criar_estado(_personagem(), [
		{"nome": "Alvo", "x": 5, "y": 5, "vida": 100.0},
	], {"seed": 81, "dados": dados})
	var jogador: Dictionary = Tatico._unidade(estado, "jogador")
	jogador["concentracao"] = {"habilidade": "prece_restauradora", "turnos": 2}
	var quebrou := Tatico.quebrar_concentracao(estado, jogador, 100.0)
	_verificar(quebrou, "dano alto quebra a concentração")
	_verificar((jogador.get("concentracao", {}) as Dictionary).is_empty(),
		"a concentração é limpa ao quebrar")
	var fraco := Tatico.criar_estado(_personagem(), [], {"seed": 82, "dados": dados})
	var outro: Dictionary = Tatico._unidade(fraco, "jogador")
	outro["concentracao"] = {"habilidade": "prece_restauradora", "turnos": 2}
	var manteve := not Tatico.quebrar_concentracao(fraco, outro, 1.0)
	_verificar(manteve, "dano leve pode preservar a concentração")


func _testar_ia() -> void:
	var dados := _dados_abertos()
	var estado := Tatico.criar_estado(_personagem(), [
		{"nome": "Brutamontes", "x": 4, "y": 0, "vida": 40.0, "destreza": 40.0,
			"perfil": "agressivo", "dano": 5.0},
	], {"seed": 91, "dados": dados, "jogador_x": 0, "jogador_y": 0})
	_verificar(Tatico.proximo_turno(estado) == "inimigo_1", "a iniciativa alta dá o turno à IA")
	var acoes := Tatico.turno_ia(estado, dados)
	_verificar(not acoes.is_empty(), "a IA executa ao menos uma ação")
	var travou := false
	for i in 30:
		if bool(estado.get("encerrado", false)):
			break
		var atual := Tatico.turno_atual(estado)
		if atual.is_empty():
			travou = true
			break
		if str(atual.get("time", "")) == "inimigo":
			Tatico.turno_ia(estado, dados)
		else:
			Tatico.atacar(estado, "jogador", str(atual.get("id", "")))
			Tatico.atacar(estado, "jogador", "inimigo_1")
		Tatico.proximo_turno(estado)
	_verificar(not travou, "a IA não trava o loop de turnos")


func _testar_masmorra() -> void:
	var dados := Tatico.carregar_dados()
	var masmorra := Tatico.criar_masmorra(123, dados)
	_verificar(masmorra.get("salas", []).size() >= 4, "a masmorra é criada com salas")
	var primeira := Tatico.entrar_sala(masmorra, 0, dados)
	_verificar(bool(primeira.get("ok", false)), "a primeira sala é acessível")
	_verificar(float(primeira.get("dano", 0.0)) > 0.0, "a armadilha da primeira sala dispara")
	var segunda := Tatico.entrar_sala(masmorra, 1, dados)
	_verificar(bool(segunda.get("ok", false)), "a segunda sala é acessível")
	var terceira := Tatico.entrar_sala(masmorra, 2, dados)
	_verificar(not bool(terceira.get("ok", true)), "a sala trancada exige a chave")
	Tatico.adicionar_chave(masmorra, "chave_cripta")
	terceira = Tatico.entrar_sala(masmorra, 2, dados)
	_verificar(bool(terceira.get("ok", false)), "com a chave a sala é aberta")

	var desarme := Tatico.criar_masmorra(124, dados)
	var tentativa := Tatico.desarmar_armadilha(desarme, 0, 100.0)
	_verificar(bool(tentativa.get("ok", false)), "destreza alta desarma a armadilha")
	var repetida := Tatico.desarmar_armadilha(desarme, 0, 100.0)
	_verificar(not bool(repetida.get("ok", true)), "não se desarma a mesma armadilha duas vezes")

	var vida := Tatico.descanso_curto(10.0, 100.0, dados)
	_verificar(vida > 10.0, "o descanso curto recupera vida")
	var cheia := Tatico.descanso_longo(10.0, 100.0, dados)
	_verificar(cheia >= 100.0, "o descanso longo recupera toda a vida")

	var heroi := _personagem()
	Tatico.salvar_progresso(heroi, masmorra)
	var carregada := Tatico.carregar_progresso(heroi)
	_verificar(int(carregada.get("sala_atual", -1)) == 2, "o progresso da masmorra é salvo")


func _testar_negociacao() -> void:
	var dados := _dados_abertos()
	var heroi := _personagem()
	heroi["atributos"]["carisma"] = 200.0
	var sucesso := false
	var estado: Dictionary = {}
	for semente in range(100, 140):
		estado = Tatico.criar_estado(heroi, [
			{"nome": "Rendido", "x": 2, "y": 0, "vida": 30.0, "moral": 0.0, "xp": 100},
		], {"seed": semente, "dados": dados, "jogador_x": 0, "jogador_y": 0})
		var resultado := Tatico.negociar(estado, "persuasao", heroi, dados)
		if bool(resultado.get("negociado", false)):
			sucesso = true
			break
	_verificar(sucesso, "a negociação pode encerrar o encontro")
	_verificar(bool(estado.get("encerrado", false)), "negociar encerra o combate")
	_verificar(int(estado.get("xp_total", 0)) == 50, "a recompensa negociada é menor")
	_verificar(Tatico.reputacao(heroi, "masmorra") > 0, "a negociação rende reputação")
	_verificar(LogSystem.registros_por_categoria(heroi, "tatico").size() >= 1,
		"a negociação é registrada no log tático")


func _testar_textos() -> void:
	var estado := Tatico.criar_estado(_personagem(), [], {"seed": 7})
	var texto := Tatico.texto_tatico(estado)
	_verificar(texto.contains("Rodada"), "o texto tático mostra a rodada")
	_verificar(texto.contains("Iniciativa"), "o texto tático mostra a iniciativa")
	_verificar(Tatico.resumo(estado).contains("jogador"), "o resumo lista as unidades")


func _testar_painel_combate() -> void:
	var heroi := _personagem()
	heroi["ascensao"] = {"concluida": false}
	SaveSystem.salvar(heroi)
	set_meta("config_encontro", {
		"id": "guardiao_cripta", "nome": "Guardião da Cripta", "vida": 60, "dano": 8,
		"recompensa_xp": 90, "tipo": "masmorra", "nivel": 3,
		"cena_retorno": "res://scenes/Main.tscn",
	})
	var cena: Node = load("res://scenes/Combat.tscn").instantiate()
	root.add_child(cena)
	await process_frame
	await process_frame
	await process_frame
	var painel: PanelContainer = cena.get("painel_tatico") as PanelContainer
	var grade: GridContainer = cena.get("grade_tatica") as GridContainer
	var estado: Dictionary = cena.get("estado_tatico")
	_verificar(painel != null, "a cena de combate cria o painel tático")
	_verificar(grade != null and grade.get_child_count() == 49,
		"a grade tática tem sete por sete células")
	_verificar(not estado.is_empty(), "a cena de masmorra inicia o estado tático")
	var dados_cena: Dictionary = cena.get("dados_taticos")
	_verificar(not dados_cena.is_empty(), "a cena carrega os dados táticos")
	if not estado.is_empty():
		var jogador: Dictionary = Tatico._unidade(estado, "jogador")
		var x_antes := int(jogador.get("x", -1))
		cena.call("_ao_celula_tatica", x_antes + 1, int(jogador.get("y", 0)))
		var x_depois := int(Tatico._unidade(estado, "jogador").get("x", -1))
		_verificar(x_depois != x_antes, "clicar no tabuleiro move o herói")
	cena.queue_free()
	await process_frame
	_limpar_save()


func _limpar_save() -> void:
	var caminho := "user://personagem.json"
	if FileAccess.file_exists(caminho):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(caminho))
