# Teste do Marco 11: mana, custo, recarga e ranks.
extends SceneTree

const SaveSystem = preload("res://scripts/save_system.gd")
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


func _run() -> void:
	var dados := SistemaHabilidades.carregar_dados()
	var todas: Array = []
	for raca in dados.get("racas", {}).values():
		todas.append_array(raca.get("habilidades", []))
	for classe in dados.get("classes", []):
		# As linhagens evolutivas geram versões novas; a base são os 14 arquétipos.
		if str(classe.get("tipo", "")) != "evolutiva":
			todas.append_array(classe.get("habilidades", []))
	var unicas := {}
	for habilidade in todas:
		if habilidade is Dictionary:
			unicas[str(habilidade.get("id", ""))] = true
	_verificar(unicas.size() == 101, "101 habilidades únicas carregadas (obtido: %d)" % unicas.size())

	var completas := true
	for h in todas:
		if int(h.get("custo_mana", 0)) <= 0 or int(h.get("recarga", 0)) < 1 \
				or not h.has("tipo") or not h.has("efeito") or not h.has("em_combate"):
			completas = false
			print("  incompleta: ", h.get("nome", "?"))
	_verificar(completas, "todas têm custo, recarga, tipo e efeito")

	var personagem := {
		"nome": "Teste", "raca_id": "magos", "raca": "Magos", "genero": "Feminino",
		"atributos": {"forca": 5, "destreza": 8, "inteligencia": 17, "vitalidade": 7, "sabedoria": 15, "carisma": 8},
		"multiplicadores": {"forca": 1.0, "destreza": 1.0, "inteligencia": 2.0, "vitalidade": 1.0, "sabedoria": 1.5, "carisma": 1.0},
		"nivel": 10, "xp_atual": 0, "xp_total": 0, "pontos_atributo": 0,
		"pontos_habilidade": 5, "ranks_habilidade": {}, "classe_id": "arcanista", "inventario": {}
	}

	var hab := {"id": "teste", "nome": "Teste", "custo_mana": 10, "recarga": 2, "poder": 1.0}
	personagem["ranks_habilidade"] = {}
	_verificar(is_equal_approx(SistemaHabilidades.multiplicador_rank(personagem, hab, "racial"), 1.0), "rank 0 = 100%")
	personagem["ranks_habilidade"] = {"teste": 5}
	_verificar(is_equal_approx(SistemaHabilidades.multiplicador_rank(personagem, hab, "racial"), 1.32), "rank 5 = 132%")

	var combate := SistemaHabilidades.habilidades_de_combate(personagem, dados)
	_verificar(combate.size() >= 2, "mago nível 10 tem habilidades de combate (obtido: %d)" % combate.size())

	_verificar(SaveSystem.salvar(personagem), "save de teste criado")
	var cena: Node = load("res://scenes/Combat.tscn").instantiate()
	root.add_child(cena)
	await process_frame

	_verificar(cena.mana_maxima_jogador > 0.0, "mana máxima calculada")
	_verificar(is_equal_approx(cena.mana_jogador, cena.mana_maxima_jogador), "começa com mana cheia")
	_verificar(cena.botoes_habilidades.size() == cena.habilidades_combate.size(), "um botão por habilidade")

	var mana_antes: float = cena.mana_jogador
	cena._ao_usar_habilidade(0)
	await process_frame
	_verificar(cena.mana_jogador < mana_antes, "habilidade consumiu mana")
	var id := str(cena.habilidades_combate[0]["habilidade"].get("id", ""))
	_verificar(int(cena.recargas.get(id, 0)) >= 1, "recarga registrada")
	_verificar(cena.turno_ocupado, "turno travado durante a habilidade")

	await create_timer(2.0).timeout
	_verificar(not cena.turno_ocupado, "turno volta após a habilidade e o inimigo")
	_verificar(cena.mana_jogador >= 0.0 and cena.mana_jogador <= cena.mana_maxima_jogador, "mana dentro dos limites")

	cena.queue_free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://personagem.json"))
	print("RESULTADO: %d falha(s)" % falhas)
	quit(0 if falhas == 0 else 1)
