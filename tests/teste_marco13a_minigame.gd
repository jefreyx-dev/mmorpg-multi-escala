# Teste da revisão do Marco 13A: barra de precisão, acertos parciais e desgaste.
extends SceneTree

const Profissoes = preload("res://scripts/profession_system.gd")
const Inventario = preload("res://scripts/inventory_system.gd")
const SaveSystem = preload("res://scripts/save_system.gd")
const FarmMinigameBar = preload("res://scripts/farm_minigame_bar.gd")

var falhas := 0


func _verificar(condicao: bool, mensagem: String) -> void:
	if condicao:
		print("OK: ", mensagem)
	else:
		falhas += 1
		print("FALHOU: ", mensagem)


func _initialize() -> void:
	_run()


func _personagem(raca_id: String = "anoes") -> Dictionary:
	return {
		"nome": "Borin", "raca_id": raca_id, "raca": "Anões", "genero": "Masculino",
		"atributos": {"forca": 15, "destreza": 8, "inteligencia": 8, "vitalidade": 16, "sabedoria": 8, "carisma": 5},
		"atributos_base": {"forca": 15, "destreza": 8, "inteligencia": 8, "vitalidade": 16, "sabedoria": 8, "carisma": 5},
		"multiplicadores": {"forca": 1.5, "destreza": 1.0, "inteligencia": 1.0, "vitalidade": 2.0, "sabedoria": 1.0, "carisma": 1.0},
		"nivel": 12, "xp_atual": 0, "xp_total": 0, "pontos_atributo": 0,
		"pontos_habilidade": 0, "ranks_habilidade": {}, "classe_id": "",
		"historico_classes": [], "inventario": {}, "equipamento": {"arma": "picareta", "armadura": "", "acessorio": ""},
		"sorte_profissao": {}, "coletas_profissao": {}, "ferramenta_inicial_entregue": true,
		"desgaste_ferramentas": {}, "estados": {}, "estados_negativos": [], "mobs_respawn": {}
	}


func _total_itens(personagem: Dictionary) -> int:
	var total := 0
	for quantidade in personagem.get("inventario", {}).values():
		total += int(quantidade)
	return total


func _no_mineracao(cena: Node) -> Node:
	for no in cena.get("nos_farm"):
		if is_instance_valid(no) and str(no.get("profissao_id")) == "mineracao":
			return no
	return null


func _run() -> void:
	var dados := Profissoes.carregar_dados()
	var catalogo := Inventario.carregar_catalogo()

	# 1) Zonas da barra: centro 25%, amarelo dos dois lados e erro nas pontas.
	var barra_teste: Control = FarmMinigameBar.new()
	root.add_child(barra_teste)
	_verificar(str(barra_teste.call("zona", 0.10)) == "erro", "ponta esquerda é erro")
	_verificar(str(barra_teste.call("zona", 0.30)) == "acerto", "área amarela esquerda é acerto parcial")
	_verificar(str(barra_teste.call("zona", 0.50)) == "coleta", "centro coleta na hora")
	_verificar(str(barra_teste.call("zona", 0.70)) == "acerto", "área amarela direita é acerto parcial")
	_verificar(str(barra_teste.call("zona", 0.90)) == "erro", "ponta direita é erro")
	barra_teste.queue_free()

	# 2) Escala de velocidade 1-7: 4.5 afinidade, 5 neutra, 6 fraca, 6.8 negativa.
	var anao := _personagem("anoes")
	var com_ferramenta := Profissoes.parametros_minigame(anao, dados, "mineracao", catalogo)
	_verificar(bool(com_ferramenta.get("usa_ferramenta", false)), "picareta equipada é reconhecida")
	_verificar(bool(com_ferramenta.get("tem_afinidade", false)), "anão tem afinidade na mineração")
	_verificar(is_equal_approx(float(com_ferramenta.get("velocidade", 0.0)), 4.5),
		"afinidade usa velocidade 4.5")
	_verificar(is_equal_approx(float(com_ferramenta.get("velocidade_barra", 0.0)), 1.5 * 4.5 / 3.0),
		"barra converte a escala 4.5 para a velocidade real")

	var humano := _personagem("humanos")
	var humano_params := Profissoes.parametros_minigame(humano, dados, "mineracao", catalogo)
	_verificar(not bool(humano_params.get("tem_afinidade", true)), "humano não tem afinidade na mineração")
	_verificar(is_equal_approx(float(humano_params.get("velocidade", 0.0)), 5.0),
		"personagem neutro com ferramenta usa velocidade 5.0")
	_verificar(is_equal_approx(float(humano_params.get("velocidade_barra", 0.0)), 2.5),
		"velocidade real neutra é 2.5")

	humano["equipamento"]["arma"] = ""
	var fraco := Profissoes.parametros_minigame(humano, dados, "mineracao", catalogo)
	_verificar(is_equal_approx(float(fraco.get("velocidade", 0.0)), 6.0),
		"personagem fraco sem ferramenta usa velocidade 6.0")

	humano["equipamento"]["arma"] = "picareta"
	humano["estados"] = {"sangramento": true}
	var negativo := Profissoes.parametros_minigame(humano, dados, "mineracao", catalogo)
	_verificar(bool(negativo.get("estado_negativo", false)), "estado negativo é detectado")
	_verificar(is_equal_approx(float(negativo.get("velocidade", 0.0)), 6.8),
		"estado negativo usa velocidade 6.8")
	_verificar(float(negativo.get("velocidade", 0.0)) < 7.0, "velocidade 7 é impossível")
	humano["estados"] = {}
	_verificar(int(com_ferramenta.get("acertos_parciais", 0)) == 3, "são necessários 3 acertos parciais")
	_verificar(is_equal_approx(float(com_ferramenta.get("meia_faixa_central", 0.0)), 0.125),
		"centro de coleta tem 25% de largura total")

	# 3) Desgaste: 5% a 100%, quebra garantida ao chegar em 100%.
	anao["equipamento"]["arma"] = "picareta"
	anao["desgaste_ferramentas"] = {"picareta": 0.0}
	var desgaste1 := Profissoes.aplicar_desgaste(anao, dados, "mineracao", catalogo, 0.0)
	_verificar(not bool(desgaste1.get("quebrou", true)), "desgaste não quebra quando a chance é zero")
	_verificar(float(desgaste1.get("desgaste", 0.0)) >= 5.0, "erro desgasta pelo menos 5%")
	_verificar(str(anao["equipamento"]["arma"]) == "picareta", "ferramenta continua equipada após desgaste")
	anao["desgaste_ferramentas"] = {"picareta": 95.0}
	var desgaste2 := Profissoes.aplicar_desgaste(anao, dados, "mineracao", catalogo, 0.0)
	_verificar(bool(desgaste2.get("quebrou", false)), "ao chegar em 100% a ferramenta quebra")
	_verificar(str(anao["equipamento"]["arma"]).is_empty(), "ferramenta quebrada sai do equipamento")
	_verificar(int(anao.get("ferramentas_quebradas", 0)) == 1, "quebra foi registrada no personagem")

	# 4) Mundo: E abre o minijogo, câmera de perfil e personagem encarando o nó.
	var heroi := _personagem("anoes")
	heroi["raca"] = "Anões"
	SaveSystem.salvar(heroi)
	var cena: Node = load("res://scenes/Main.tscn").instantiate()
	root.add_child(cena)
	await process_frame
	await process_frame
	var no := _no_mineracao(cena)
	_verificar(no != null, "nó de mineração encontrado")
	if no == null:
		cena.queue_free()
		await process_frame
		quit(1)
		return

	cena.jogador_atual.position = no.global_position + Vector3(1.2, 0.0, 0.0)
	await process_frame
	# No mapa procedural os mobs nascem por bioma e podem ficar ao lado do nó;
	# como o E prioriza combate, desliga os mobs para isolar a coleta.
	for mob in cena.get("mobs_no_mundo"):
		if is_instance_valid(mob):
			mob.call("definir_disponivel", false)
	cena.call("_ao_pressionar_coletar")
	await process_frame
	_verificar(bool(cena.get("_minigame_ativo")), "E abre o minijogo")
	_verificar(cena.painel_minigame.visible, "painel grande do minijogo aparece")
	_verificar(bool(cena.jogador_atual.get("interacao_bloqueada")), "movimento fica bloqueado durante a coleta")
	_verificar(bool(cena.jogador_atual.get("_tem_ponto_olhar")), "personagem encara o objeto coletado")
	_verificar(bool(cena.camera_rig.get("_zoom_coleta_ativo")), "câmera entra no zoom da coleta")
	var direcao_camera: Vector3 = no.global_position - cena.jogador_atual.global_position
	direcao_camera.y = 0.0
	var angulo_esperado := atan2(direcao_camera.x, direcao_camera.z)
	_verificar(is_equal_approx(float(cena.camera_rig.rotation.y), angulo_esperado),
		"câmera fica no eixo personagem → objeto, com o nó entre os dois")
	_verificar(str(cena.rotulo_minigame_titulo.text).contains("Mineração"), "título mostra a profissão")
	var barra: Control = cena.get("barra_minigame")
	_verificar(bool(barra.get("ativa")), "bolinha começa correndo")
	_verificar(float(barra.get("velocidade_escala")) >= 1.0 and float(barra.get("velocidade_escala")) < 7.0,
		"escala da bolinha fica entre 1 e 7 (obtido: %.2f)" % float(barra.get("velocidade_escala")))
	_verificar(is_equal_approx(float(barra.get("velocidade")), 1.5 * float(barra.get("velocidade_escala")) / 3.0),
		"velocidade real da barra acompanha a escala")

	# Centro coleta na hora.
	var antes := _total_itens(cena.personagem)
	barra.set("progresso", 0.5)
	cena.call("_parar_minigame")
	await process_frame
	_verificar(not bool(cena.get("_minigame_ativo")), "centro encerra o minijogo")
	_verificar(not cena.painel_minigame.visible, "painel fecha depois da coleta")
	_verificar(not bool(no.call("disponivel")), "nó entra em recarga depois da coleta")
	_verificar(_total_itens(cena.personagem) > antes, "material entrou no inventário")
	_verificar(not bool(cena.camera_rig.get("_zoom_coleta_ativo")), "câmera volta ao normal")
	_verificar(not bool(cena.jogador_atual.get("_tem_ponto_olhar")), "personagem deixa de encarar o nó")

	# 5) Área amarela exige 3 acertos; erro no meio perde um acerto sem dano.
	no.call("avancar_tempo", 999.0)
	cena.call("_iniciar_minigame", no)
	await process_frame
	barra.set("progresso", 0.30)
	cena.call("_parar_minigame")
	_verificar(int(cena.get("_acertos_parciais")) == 1, "primeiro acerto parcial conta")
	_verificar(bool(cena.get("_minigame_ativo")), "um acerto parcial não coleta ainda")
	barra.set("progresso", 0.70)
	cena.call("_parar_minigame")
	_verificar(int(cena.get("_acertos_parciais")) == 2, "segundo acerto parcial conta")
	barra.set("progresso", 0.30)
	cena.call("_parar_minigame")
	await process_frame
	_verificar(not bool(cena.get("_minigame_ativo")), "terceiro acerto parcial coleta")
	_verificar(not bool(no.call("disponivel")), "nó entra em recarga no terceiro acerto")

	no.call("avancar_tempo", 999.0)
	cena.call("_iniciar_minigame", no)
	await process_frame
	barra.set("progresso", 0.30)
	cena.call("_parar_minigame")
	barra.set("progresso", 0.10)
	cena.call("_parar_minigame")
	await process_frame
	_verificar(not bool(cena.get("_minigame_ativo")), "erro com acerto parcial zera e encerra")
	_verificar(str(cena.personagem["equipamento"]["arma"]) == "picareta", "erro sem acertos não danifica a ferramenta")
	_verificar(str(cena.rotulo_mensagem_farm.text).contains("sem dano"), "mensagem avisa que não houve dano")

	# 6) Erro total na ponta desgasta e pode quebrar ao chegar em 100%.
	no.call("avancar_tempo", 999.0)
	cena.personagem["desgaste_ferramentas"] = {"picareta": 95.0}
	cena.call("_iniciar_minigame", no)
	await process_frame
	barra.set("progresso", 0.0)
	cena.call("_parar_minigame")
	await process_frame
	_verificar(not bool(cena.get("_minigame_ativo")), "erro total encerra o minijogo")
	_verificar(str(cena.personagem["equipamento"]["arma"]).is_empty(), "erro total em 100% quebrou a picareta")
	_verificar(int(cena.personagem.get("ferramentas_quebradas", 0)) == 1, "quebra foi contabilizada no save")
	_verificar(str(cena.rotulo_mensagem_farm.text).contains("quebrou"), "mensagem avisa que a ferramenta quebrou")

	cena.queue_free()
	await process_frame

	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://personagem.json"))
	print("RESULTADO: %d falha(s)" % falhas)
	quit(0 if falhas == 0 else 1)
