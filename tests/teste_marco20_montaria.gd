# Teste do Marco 20: Estábulo e Montaria.
# Cobre regras puras (compra, ativação, velocidade), o painel da cidade,
# a montaria visual e a persistência no save.
extends SceneTree

const Montaria = preload("res://scripts/mount_system.gd")
const SaveSystem = preload("res://scripts/save_system.gd")

var falhas := 0


func _verificar(condicao: bool, mensagem: String) -> void:
	if condicao:
		print("OK: ", mensagem)
	else:
		falhas += 1
		print("FALHOU: ", mensagem)


func _initialize() -> void:
	_run()


func _personagem() -> Dictionary:
	return {
		"nome": "Borin", "raca_id": "anoes", "raca": "Anões", "genero": "Masculino",
		"atributos": {"forca": 15, "destreza": 8, "inteligencia": 8, "vitalidade": 16, "sabedoria": 8, "carisma": 5},
		"atributos_base": {"forca": 15, "destreza": 8, "inteligencia": 8, "vitalidade": 16, "sabedoria": 8, "carisma": 5},
		"multiplicadores": {"forca": 1.5, "destreza": 1.0, "inteligencia": 1.0, "vitalidade": 2.0, "sabedoria": 1.0, "carisma": 1.0},
		"nivel": 12, "xp_atual": 0, "xp_total": 0, "pontos_atributo": 0,
		"pontos_habilidade": 0, "ranks_habilidade": {}, "classe_id": "",
		"historico_classes": [], "inventario": {"madeira_bruta": 3},
		"equipamento": {"arma": "picareta", "armadura": "", "acessorio": ""},
		"sorte_profissao": {}, "coletas_profissao": {}, "ferramenta_inicial_entregue": true,
		"desgaste_ferramentas": {}, "estados": {}, "estados_negativos": [], "mobs_respawn": {}
	}


func _run() -> void:
	var dados := Montaria.carregar_dados()
	_verificar(not dados.get("montarias", []).is_empty(), "catálogo de montarias carregou")

	# 1) Normalização: campos novos, valores inválidos e ativa sem posse.
	var vazio := {}
	Montaria.normalizar_personagem(vazio)
	_verificar(vazio.is_empty(), "personagem vazio continua vazio")

	var heroi := _personagem()
	Montaria.normalizar_personagem(heroi)
	_verificar(heroi.get("montarias") is Dictionary, "save ganha o dicionário de montarias")
	_verificar(str(heroi.get("montaria_ativa", "x")) == "", "save começa sem montaria ativa")

	heroi["montaria_ativa"] = "cavalo_vale"
	Montaria.normalizar_personagem(heroi)
	_verificar(str(heroi.get("montaria_ativa", "x")) == "",
		"montaria ativa que não foi comprada é limpa")

	# 2) Compra: desconta ouro, marca a posse e ativa a primeira.
	heroi["ouro"] = 500
	var compra := Montaria.comprar(heroi, "cavalo_vale", dados)
	_verificar(bool(compra.get("ok", false)), "compra de montaria com ouro funciona")
	_verificar(int(heroi.get("ouro", 0)) == 420, "compra desconta o preço (80)")
	_verificar(Montaria.possui(heroi, "cavalo_vale"), "montaria comprada fica na posse")
	_verificar(Montaria.ativa(heroi) == "cavalo_vale", "primeira montaria vira a ativa")

	var repetida := Montaria.comprar(heroi, "cavalo_vale", dados)
	_verificar(not bool(repetida.get("ok", true)), "não compra a mesma montaria duas vezes")
	_verificar(int(heroi.get("ouro", 0)) == 420, "compra repetida não cobra")

	var pobre := _personagem()
	pobre["ouro"] = 10
	Montaria.normalizar_personagem(pobre)
	var sem_ouro := Montaria.comprar(pobre, "lobo_cinza", dados)
	_verificar(not bool(sem_ouro.get("ok", true)), "compra sem ouro falha")
	_verificar(not Montaria.possui(pobre, "lobo_cinza"), "compra sem ouro não entrega")
	_verificar(int(pobre.get("ouro", 0)) == 10, "compra sem ouro não cobra")

	# 3) Ativação: só montarias compradas e existentes.
	var desconhecida := Montaria.definir_ativa(heroi, "dragao", dados)
	_verificar(not bool(desconhecida.get("ok", true)), "montaria desconhecida não ativa")
	var nao_comprada := Montaria.definir_ativa(heroi, "lobo_cinza", dados)
	_verificar(not bool(nao_comprada.get("ok", true)), "montaria não comprada não ativa")

	Montaria.comprar(heroi, "lobo_cinza", dados)
	var usar := Montaria.definir_ativa(heroi, "lobo_cinza", dados)
	_verificar(bool(usar.get("ok", false)), "montaria comprada pode ser ativada")
	_verificar(Montaria.ativa(heroi) == "lobo_cinza", "montaria ativa foi trocada")

	# 4) Velocidade, cor e texto do HUD.
	_verificar(is_equal_approx(Montaria.multiplicador_velocidade(heroi, dados), 1.80),
		"lobo cinzento dá velocidade ×1.80")
	_verificar(Montaria.nome_ativa(heroi, dados) == "Lobo Cinzento", "nome da ativa está correto")
	_verificar(Montaria.cor_ativa(heroi, dados) == Color("6f7480"), "cor da ativa está correta")
	var sem_ativa := _personagem()
	Montaria.normalizar_personagem(sem_ativa)
	_verificar(is_equal_approx(Montaria.multiplicador_velocidade(sem_ativa, dados), 1.0),
		"sem montaria a velocidade é ×1.00")
	_verificar(Montaria.texto_hud(sem_ativa, dados).contains("nenhuma"),
		"HUD avisa quando não há montaria")

	# 5) Mundo: prefeitura abre o estábulo, compra, monta e salva.
	var heroi_mundo := _personagem()
	heroi_mundo["ouro"] = 500
	SaveSystem.salvar(heroi_mundo)
	var cena: Node = load("res://scenes/Main.tscn").instantiate()
	root.add_child(cena)
	await process_frame
	await process_frame

	var cidade: Node = null
	for entrada in cena.get("cidades_mundo"):
		if is_instance_valid(entrada):
			cidade = entrada
			break
	_verificar(cidade != null, "cidade foi criada no mundo")
	if cidade == null:
		cena.queue_free()
		await process_frame
		quit(1)
		return

	for mob in cena.get("mobs_no_mundo"):
		if is_instance_valid(mob):
			mob.call("definir_disponivel", false)
	cena.jogador_atual.position = cidade.global_position + Vector3(2.2, 0.0, 0.0)
	await process_frame
	cena.call("_ao_pressionar_coletar")
	await process_frame
	_verificar(cena.painel_cidade.visible, "E abre a prefeitura")
	_verificar(cena.botao_estabulo != null and cena.botao_estabulo.visible,
		"prefeitura mostra o botão do estábulo")
	_verificar(str(cena.rotulo_cidade.text).contains("Estábulo"),
		"texto da prefeitura lista o estábulo")
	_verificar(not str(cena.rotulo_cidade.text).contains("gancho para a montaria"),
		"estábulo não aparece mais como gancho")

	cena.call("_abrir_estabulo")
	await process_frame
	_verificar(bool(cena.get("_estabulo_aberto")), "estábulo fica marcado como aberto")
	_verificar(cena.painel_estabulo.visible, "painel do estábulo aparece")
	_verificar(not cena.painel_cidade.visible, "prefeitura some com o estábulo aberto")
	_verificar(str(cena.rotulo_estabulo_info.text).contains("Ouro: 500"),
		"estábulo mostra o saldo")
	_verificar(cena.lista_estabulo.get_child_count() == 3, "estábulo lista as 3 montarias")

	cena.call("_ao_comprar_montaria", "cavalo_vale")
	await process_frame
	_verificar(int(cena.personagem.get("ouro", 0)) == 420, "compra pelo painel desconta o ouro")
	_verificar(Montaria.possui(cena.personagem, "cavalo_vale"), "compra pelo painel entrega a montaria")
	_verificar(Montaria.ativa(cena.personagem) == "cavalo_vale", "compra pelo painel ativa a montaria")
	_verificar(str(cena.rotulo_estabulo_aviso.text).contains("Comprou"),
		"painel avisa a compra")
	_verificar(int(SaveSystem.carregar().get("ouro", -1)) == 420, "save grava o ouro após comprar")
	_verificar(SaveSystem.carregar().get("montarias") is Dictionary,
		"save grava as montarias compradas")
	_verificar(str(cena.rotulo_montaria.text).contains("Cavalo do Vale"),
		"HUD mostra a montaria ativa")

	# 6) Fecha o estábulo com E e volta à prefeitura; depois fecha a cidade.
	cena.call("_unhandled_input", _tecla(KEY_E))
	await process_frame
	_verificar(not bool(cena.get("_estabulo_aberto")), "E fecha o estábulo")
	_verificar(cena.painel_cidade.visible, "E devolve o jogador à prefeitura")
	cena.call("_unhandled_input", _tecla(KEY_E))
	await process_frame
	_verificar(not bool(cena.get("_cidade_aberta")), "segundo E fecha a prefeitura")

	# 7) M monta: velocidade aplicada e visual aparece.
	cena.call("_unhandled_input", _tecla(KEY_M))
	await process_frame
	_verificar(bool(cena.get("_montaria_montada")), "M monta a montaria ativa")
	_verificar(is_equal_approx(float(cena.jogador_atual.get("multiplicador_montaria")), 1.55),
		"montaria aplica velocidade ×1.55 no jogador")
	var visual: Node = cena.jogador_atual.get("_montaria_visual")
	_verificar(visual != null and bool(visual.get("visible")), "visual da montaria aparece")
	_verificar(str(cena.rotulo_montaria.text).contains("montada"),
		"HUD avisa que está montado")

	# 8) E desmonta antes de qualquer interação.
	cena.call("_unhandled_input", _tecla(KEY_E))
	await process_frame
	_verificar(not bool(cena.get("_montaria_montada")), "E desmonta")
	_verificar(is_equal_approx(float(cena.jogador_atual.get("multiplicador_montaria")), 1.0),
		"desmontar devolve a velocidade normal")
	_verificar(not bool(visual.get("visible")), "visual da montaria some")

	# 9) Compra uma segunda montaria e troca a ativa.
	cena.call("_unhandled_input", _tecla(KEY_E))
	await process_frame
	_verificar(bool(cena.get("_cidade_aberta")), "E reabre a prefeitura")
	cena.call("_abrir_estabulo")
	await process_frame
	cena.call("_ao_comprar_montaria", "lobo_cinza")
	await process_frame
	_verificar(int(cena.personagem.get("ouro", 0)) == 240, "segunda compra desconta 180")
	_verificar(Montaria.ativa(cena.personagem) == "cavalo_vale",
		"segunda compra não troca a ativa sozinha")
	cena.call("_ao_usar_montaria", "lobo_cinza")
	await process_frame
	_verificar(Montaria.ativa(cena.personagem) == "lobo_cinza", "painel troca a montaria ativa")
	_verificar(str(SaveSystem.carregar().get("montaria_ativa", "")) == "lobo_cinza",
		"save grava a montaria ativa")
	_verificar(str(cena.rotulo_montaria.text).contains("Lobo Cinzento"),
		"HUD atualiza a montaria ativa")

	# 10) M monta a nova montaria com a velocidade dela.
	cena.call("_fechar_estabulo")
	cena.call("_fechar_cidade")
	await process_frame
	cena.call("_unhandled_input", _tecla(KEY_M))
	await process_frame
	_verificar(is_equal_approx(float(cena.jogador_atual.get("multiplicador_montaria")), 1.80),
		"lobo montado aplica velocidade ×1.80")

	cena.queue_free()
	await process_frame

	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://personagem.json"))
	print("RESULTADO: %d falha(s)" % falhas)
	quit(0 if falhas == 0 else 1)


func _tecla(codigo: int) -> InputEventKey:
	var evento := InputEventKey.new()
	evento.keycode = codigo
	evento.pressed = true
	return evento
