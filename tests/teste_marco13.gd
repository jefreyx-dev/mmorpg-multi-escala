# Teste do Marco 13: equipamentos, raridades, bônus e habilidades de item.
extends SceneTree

const Inventario = preload("res://scripts/inventory_system.gd")
const Equipamento = preload("res://scripts/equipment_system.gd")
const Progressao = preload("res://scripts/character_progression.gd")
const SistemaHabilidades = preload("res://scripts/skill_system.gd")

var falhas := 0


func _verificar(condicao: bool, mensagem: String) -> void:
	if condicao:
		print("OK: ", mensagem)
	else:
		falhas += 1
		print("FALHOU: ", mensagem)


func _initialize() -> void:
	_run()


func _personagem_base() -> Dictionary:
	return {
		"nome": "Teste", "raca_id": "humanos", "raca": "Humanos", "genero": "Masculino",
		"atributos": {"forca": 10, "destreza": 10, "inteligencia": 10, "vitalidade": 10, "sabedoria": 10, "carisma": 10},
		"multiplicadores": {"forca": 1.2, "destreza": 1.2, "inteligencia": 1.2, "vitalidade": 1.2, "sabedoria": 1.2, "carisma": 1.5},
		"nivel": 10, "xp_atual": 0, "xp_total": 0, "pontos_atributo": 0,
		"pontos_habilidade": 0, "ranks_habilidade": {}, "classe_id": "",
		"inventario": {}, "equipamento": {"arma": "", "armadura": "", "acessorio": ""}
	}


func _run() -> void:
	var catalogo := Inventario.carregar_catalogo()
	var itens: Array = catalogo.get("itens", [])
	_verificar(not itens.is_empty(), "catálogo de itens carregado (%d itens)" % itens.size())

	# 1) As 7 raridades existem no catálogo.
	var raridades := {}
	for item in itens:
		raridades[str(item.get("raridade", ""))] = true
	var faltando: PackedStringArray = []
	for raridade in Equipamento.ORDEM_RARIDADE:
		if not raridades.has(raridade):
			faltando.append(raridade)
	_verificar(faltando.is_empty(), "7 raridades presentes (faltando: %s)" % ", ".join(faltando))

	# Cores distintas para cada raridade.
	var cores := {}
	for raridade in Equipamento.ORDEM_RARIDADE:
		cores[Equipamento.cor_raridade(raridade).to_html()] = true
	_verificar(cores.size() == 7, "cada raridade tem uma cor própria")

	# 2) Habilidades de item só em Único, Lendário ou Supremo.
	var invalidas: PackedStringArray = []
	var com_habilidade := 0
	for item in itens:
		var habilidades: Array = item.get("habilidades", [])
		if habilidades.is_empty():
			continue
		com_habilidade += 1
		if not ["Único", "Lendário", "Supremo"].has(str(item.get("raridade", ""))):
			invalidas.append(str(item.get("id", "?")))
	_verificar(invalidas.is_empty() and com_habilidade >= 3,
		"habilidades só em Único+ (%d itens, inválidos: %s)" % [com_habilidade, ", ".join(invalidas)])

	# 3) Uma ferramenta por raça, equipável como arma e com dano 2.
	var racas := ["humanos", "orcs", "elfos", "druidas", "magos", "anoes", "sereias", "fadas", "povo_lagarto"]
	var ferramentas_ok := true
	var ids_ferramentas := {}
	for raca_id in racas:
		var ferramenta := Equipamento.ferramenta_da_raca(raca_id, catalogo)
		if ferramenta.is_empty():
			ferramentas_ok = false
			print("  sem ferramenta para ", raca_id)
			continue
		ids_ferramentas[str(ferramenta.get("id", ""))] = true
		if str(ferramenta.get("slot", "")) != "arma" or float(ferramenta.get("dano", 0.0)) <= 0.0:
			ferramentas_ok = false
			print("  ferramenta inválida em ", raca_id)
	_verificar(ferramentas_ok and ids_ferramentas.size() == 9,
		"9 ferramentas distintas, uma por raça, com dano")

	# 4) Ferramenta inicial entra equipada uma única vez.
	var anao := _personagem_base()
	anao["raca_id"] = "anoes"
	anao["raca"] = "Anões"
	var entregou := Equipamento.garantir_ferramenta_inicial(anao, catalogo)
	_verificar(entregou and str(anao["equipamento"]["arma"]) == "picareta",
		"ferramenta do anão equipada na criação")
	_verificar(not Equipamento.garantir_ferramenta_inicial(anao, catalogo),
		"ferramenta inicial não é entregue duas vezes")

	# 5) Equipar, trocar e desequipar sem duplicar nem perder item.
	var heroi := _personagem_base()
	heroi["inventario"] = {"espada_ferro": 1, "lamina_prata": 1}
	_verificar(Equipamento.equipar(heroi, "espada_ferro", catalogo).is_empty(),
		"equipou a Espada de Ferro")
	_verificar(str(heroi["equipamento"]["arma"]) == "espada_ferro"
		and int(heroi["inventario"].get("espada_ferro", 0)) == 0,
		"item equipado saiu da mochila")
	_verificar(Equipamento.equipar(heroi, "lamina_prata", catalogo).is_empty(),
		"trocou pela Lâmina de Prata")
	_verificar(str(heroi["equipamento"]["arma"]) == "lamina_prata"
		and int(heroi["inventario"].get("espada_ferro", 0)) == 1
		and int(heroi["inventario"].get("lamina_prata", 0)) == 0,
		"arma anterior voltou para a mochila")
	_verificar(Equipamento.desequipar(heroi, "arma", catalogo)
		and str(heroi["equipamento"]["arma"]).is_empty()
		and int(heroi["inventario"].get("lamina_prata", 0)) == 1,
		"desequipar devolve o item para a mochila")

	# 6) Requisito de nível bloqueia o equipamento.
	var novato := _personagem_base()
	novato["nivel"] = 1
	novato["inventario"] = {"espada_cosmos": 1}
	var erro := Equipamento.equipar(novato, "espada_cosmos", catalogo)
	_verificar(not erro.is_empty()
		and str(novato["equipamento"]["arma"]).is_empty()
		and int(novato["inventario"].get("espada_cosmos", 0)) == 1,
		"nível insuficiente impede equipar e mantém o item")

	# 7) Bônus entram nos valores derivados (dano, defesa e atributo).
	var comparacao := _personagem_base()
	var sem_bonus: Dictionary = Progressao.calcular_derivados(comparacao)
	comparacao["inventario"] = {"lamina_prata": 1, "armadura_couro": 1, "anel_ferro": 1}
	Equipamento.equipar(comparacao, "lamina_prata", catalogo)
	Equipamento.equipar(comparacao, "armadura_couro", catalogo)
	Equipamento.equipar(comparacao, "anel_ferro", catalogo)
	var com_bonus: Dictionary = Progressao.calcular_derivados(comparacao)
	_verificar(is_equal_approx(float(com_bonus["dano_corpo_a_corpo"]),
		float(sem_bonus["dano_corpo_a_corpo"]) + 10.0), "arma soma +10 de dano corpo a corpo")
	_verificar(is_equal_approx(float(com_bonus["defesa"]),
		float(sem_bonus["defesa"]) + 1.5 + 4.0 + 2.0),
		"armadura e anel somam defesa, vitalidade e o conjunto de 2 peças")
	_verificar(is_equal_approx(float(com_bonus["vida_maxima"]),
		float(sem_bonus["vida_maxima"]) + 10.0), "anel de vitalidade aumenta a vida máxima")

	# 8) Habilidades do item só aparecem enquanto ele está equipado.
	var portador := _personagem_base()
	portador["nivel"] = 50
	portador["inventario"] = {"espada_cosmos": 1}
	var dados := SistemaHabilidades.carregar_dados()
	var antes: Array = SistemaHabilidades.habilidades_de_combate(portador, dados)
	var tinha_antes := false
	for entrada in antes:
		if str(entrada["habilidade"].get("id", "")) == "eq_corte_estelar":
			tinha_antes = true
	_verificar(not tinha_antes, "sem a espada, a habilidade do item não aparece")

	Equipamento.equipar(portador, "espada_cosmos", catalogo)
	var depois: Array = SistemaHabilidades.habilidades_de_combate(portador, dados)
	var achou := false
	var marca_equipamento := true
	for entrada in depois:
		if str(entrada["habilidade"].get("id", "")) == "eq_corte_estelar":
			achou = true
			if str(entrada.get("tipo", "")) != "equipamento":
				marca_equipamento = false
	_verificar(achou and marca_equipamento,
		"habilidade do item entra no combate marcada como equipamento")

	var so_do_item: Array = Equipamento.habilidades_equipamento(portador, catalogo)
	_verificar(so_do_item.size() == 1
		and str(so_do_item[0]["habilidade"].get("id", "")) == "eq_corte_estelar",
		"lista de habilidades do equipamento tem só o Corte Estelar")

	# 9) Item comum não concede habilidade.
	var comum := _personagem_base()
	comum["inventario"] = {"faca_enferrujada": 1}
	Equipamento.equipar(comum, "faca_enferrujada", catalogo)
	_verificar(Equipamento.habilidades_equipamento(comum, catalogo).is_empty(),
		"arma comum não concede habilidade")

	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://personagem.json"))
	print("RESULTADO: %d falha(s)" % falhas)
	quit(0 if falhas == 0 else 1)
