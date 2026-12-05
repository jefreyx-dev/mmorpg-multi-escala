# Teste do Marco 20B: Glória (moeda premium) e ferramenta como arma +2.
extends SceneTree

const Gloria = preload("res://scripts/glory_system.gd")
const Equipamento = preload("res://scripts/equipment_system.gd")
const Inventario = preload("res://scripts/inventory_system.gd")
const Progressao = preload("res://scripts/character_progression.gd")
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
		"historico_classes": [], "inventario": {},
		"equipamento": {"arma": "picareta", "armadura": "", "acessorio": ""},
		"sorte_profissao": {}, "coletas_profissao": {}, "ferramenta_inicial_entregue": true,
		"desgaste_ferramentas": {}, "estados": {}, "estados_negativos": [], "mobs_respawn": {}
	}


func _run() -> void:
	var catalogo := Inventario.carregar_catalogo()

	# 1) Normalização da Glória.
	var vazio := {}
	Gloria.normalizar_personagem(vazio)
	_verificar(vazio.is_empty(), "personagem vazio continua vazio")

	var heroi := _personagem()
	Gloria.normalizar_personagem(heroi)
	_verificar(int(heroi.get("gloria", -1)) == 0, "save sem Glória começa em 0")
	heroi["gloria"] = -10
	Gloria.normalizar_personagem(heroi)
	_verificar(int(heroi.get("gloria", -1)) == 0, "Glória negativa é limitada a 0")

	# 2) Adicionar e gastar.
	Gloria.adicionar(heroi, 30)
	_verificar(Gloria.gloria(heroi) == 30, "adicionar Glória funciona")
	_verificar(Gloria.gastar(heroi, 12), "gastar Glória com saldo funciona")
	_verificar(Gloria.gloria(heroi) == 18, "gasto desconta a Glória")
	_verificar(not Gloria.gastar(heroi, 99), "gastar mais do que tem falha")
	_verificar(Gloria.gloria(heroi) == 18, "gasto falho não altera o saldo")

	# 3) Ferramenta no slot de arma conta como +2 de dano.
	var derivados := Progressao.calcular_derivados(heroi)
	var forca := float(heroi["atributos"]["forca"])
	_verificar(is_equal_approx(float(derivados["dano_corpo_a_corpo"]), forca * 2.0 + 2.0),
		"picareta equipada dá +2 de dano corpo a corpo")

	heroi["equipamento"]["arma"] = ""
	var sem_arma := Progressao.calcular_derivados(heroi)
	_verificar(is_equal_approx(float(sem_arma["dano_corpo_a_corpo"]), forca * 2.0),
		"sem arma o dano volta a FOR × 2")

	heroi["equipamento"]["arma"] = "espada_ferro"
	var com_espada := Progressao.calcular_derivados(heroi)
	var espada := Inventario.buscar_item(catalogo, "espada_ferro")
	var dano_espada := float(espada.get("dano", 0.0))
	_verificar(is_equal_approx(float(com_espada["dano_corpo_a_corpo"]), forca * 2.0 + dano_espada),
		"arma de verdade usa o dano do item, sem o +2 da ferramenta")

	# 4) Save persiste a Glória.
	heroi["gloria"] = 45
	SaveSystem.salvar(heroi)
	var salvo := SaveSystem.carregar()
	_verificar(int(salvo.get("gloria", -1)) == 45, "save grava o campo gloria")

	# 5) HUD mostra a Glória.
	var cena: Node = load("res://scenes/Main.tscn").instantiate()
	root.add_child(cena)
	await process_frame
	await process_frame
	_verificar(cena.rotulo_gloria != null, "HUD tem o rótulo da Glória")
	_verificar(str(cena.rotulo_gloria.text).contains("Glória: 45"),
		"HUD mostra o saldo de Glória")
	_verificar(str(cena.rotulo_gloria.text).contains("Glória"),
		"moeda premium aparece com o nome Glória")

	cena.queue_free()
	await process_frame

	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://personagem.json"))
	print("RESULTADO: %d falha(s)" % falhas)
	quit(0 if falhas == 0 else 1)
