# Teste da revisão do Marco 13A: minijogo de precisão do farm.
extends SceneTree

const Profissoes = preload("res://scripts/profession_system.gd")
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
	_run()


func _personagem() -> Dictionary:
	return {
		"nome": "Borin", "raca_id": "anoes", "raca": "Anões", "genero": "Masculino",
		"atributos": {"forca": 15, "destreza": 8, "inteligencia": 8, "vitalidade": 16, "sabedoria": 8, "carisma": 5},
		"atributos_base": {"forca": 15, "destreza": 8, "inteligencia": 8, "vitalidade": 16, "sabedoria": 8, "carisma": 5},
		"multiplicadores": {"forca": 1.5, "destreza": 1.0, "inteligencia": 1.0, "vitalidade": 2.0, "sabedoria": 1.0, "carisma": 1.0},
		"nivel": 12, "xp_atual": 0, "xp_total": 0, "pontos_atributo": 0,
		"pontos_habilidade": 0, "ranks_habilidade": {}, "classe_id": "",
		"inventario": {}, "equipamento": {"arma": "picareta", "armadura": "", "acessorio": ""},
		"sorte_profissao": {}, "coletas_profissao": {}, "ferramenta_inicial_entregue": true,
		"mobs_respawn": {}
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

	# 1) Parâmetros: ferramenta deixa a bolinha mais lenta e dá chance de quebra.
	var anao := _personagem()
	var com_ferramenta := Profissoes.parametros_minigame(anao, dados, "mineracao", catalogo)
	_verificar(bool(com_ferramenta.get("usa_ferramenta", false)), "picareta equipada é reconhecida no minijogo")
	_verificar(str(com_ferramenta.get("ferramenta_nome", "")) == "Picareta", "nome da ferramenta aparece no HUD")
	_verificar(is_equal_approx(float(com_ferramenta.get("fragilidade", 0.0)), 0.10), "picareta tem fragilidade 10%")
	_verificar(float(com_ferramenta.get("chance_quebra", 0.0)) > 0.0, "ferramenta tem chance de quebrar no erro total")
	_verificar(is_equal_approx(float(com_ferramenta.get("faixa_acerto", 0.0)), 0.075), "faixa de acerto com ferramenta")

	anao["equipamento"]["arma"] = ""
	var maos_nuas := Profissoes.parametros_minigame(anao, dados, "mineracao", catalogo)
	_verificar(not bool(maos_nuas.get("usa_ferramenta", false)), "mãos nuas são detectadas")
	_verificar(float(maos_nuas.get("velocidade", 0.0)) > float(com_ferramenta.get("velocidade", 0.0)),
		"mãos nuas deixam a bolinha mais rápida")
	_verificar(float(maos_nuas.get("faixa_acerto", 0.0)) < float(com_ferramenta.get("faixa_acerto", 0.0)),
		"mãos nuas deixam a faixa de acerto menor")
	_verificar(is_equal_approx(float(maos_nuas.get("chance_quebra", 0.0)), 0.0), "mãos nuas não quebram ferramenta")

	# 2) Quebra da ferramenta remove a arma equipada e registra o evento.
	anao["equipamento"]["arma"] = "picareta"
	var quebrada := Profissoes.quebrar_ferramenta(anao, dados, "mineracao", catalogo)
	_verificar(quebrada == "Picareta", "quebra devolve o nome da ferramenta")
	_verificar(str(anao["equipamento"]["arma"]).is_empty(), "arma quebrada sai do equipamento")
	_verificar(int(anao.get("ferramentas_quebradas", 0)) == 1, "quebra foi registrada no personagem")

	# 3) Mundo: E abre a barra, +2 tentativas e centro coleta.
	var heroi := _personagem()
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
	cena.call("_ao_pressionar_coletar")
	await process_frame
	_verificar(bool(cena.get("_minigame_ativo")), "E abre o minijogo em vez de coletar na hora")
	_verificar(cena.painel_minigame.visible, "painel grande do minijogo aparece")
	_verificar(bool(cena.jogador_atual.get("interacao_bloqueada")), "movimento fica bloqueado durante a coleta")
	_verificar(str(cena.rotulo_minigame_titulo.text).contains("Mineração"), "título mostra a profissão")
	_verificar(int(cena.get("_tentativas_minigame")) == 3, "começa com 3 tentativas")
	var barra: Control = cena.get("barra_minigame")
	_verificar(bool(barra.get("ativa")), "bolinha começa correndo")
	_verificar(float(barra.get("velocidade")) > 0.0, "velocidade da bolinha foi configurada")

	# Ponto +2: consome a tentativa atual e devolve duas.
	barra.set("progresso", 0.25)
	cena.call("_parar_minigame")
	_verificar(bool(cena.get("_minigame_ativo")), "ponto +2 mantém o minijogo ativo")
	_verificar(int(cena.get("_tentativas_minigame")) == 4, "+2 tentativas entram no contador")
	_verificar(float(cena.get("_pausa_minigame")) > 0.0, "há uma pausa antes da bolinha voltar")
	_verificar(str(cena.rotulo_minigame_resultado.text).contains("+2"), "aviso confirma as tentativas extras")

	# Centro: coleta na hora e fecha o painel.
	var antes := _total_itens(cena.personagem)
	barra.set("progresso", 0.5)
	cena.call("_parar_minigame")
	await process_frame
	_verificar(not bool(cena.get("_minigame_ativo")), "centro encerra o minijogo")
	_verificar(not cena.painel_minigame.visible, "painel fecha depois da coleta")
	_verificar(not bool(no.call("disponivel")), "nó entra em recarga depois da coleta")
	_verificar(_total_itens(cena.personagem) > antes, "material entrou no inventário")
	_verificar(not bool(cena.jogador_atual.get("interacao_bloqueada")), "movimento volta ao normal")

	# 4) Erro total com chance forçada quebra a ferramenta.
	no.call("avancar_tempo", 999.0)
	cena.call("_iniciar_minigame", no)
	await process_frame
	var dados_minigame: Dictionary = cena.get("_dados_minigame")
	dados_minigame["chance_quebra"] = 1.0
	cena.set("_dados_minigame", dados_minigame)
	barra.set("progresso", 0.0)
	cena.call("_parar_minigame")
	await process_frame
	_verificar(not bool(cena.get("_minigame_ativo")), "erro total encerra o minijogo")
	_verificar(str(cena.personagem["equipamento"]["arma"]).is_empty(), "erro total quebrou a picareta")
	_verificar(int(cena.personagem.get("ferramentas_quebradas", 0)) == 1, "quebra foi contabilizada no save")
	_verificar(str(cena.rotulo_mensagem_farm.text).contains("quebrou"), "mensagem avisa que a ferramenta quebrou")

	cena.queue_free()
	await process_frame

	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://personagem.json"))
	print("RESULTADO: %d falha(s)" % falhas)
	quit(0 if falhas == 0 else 1)
