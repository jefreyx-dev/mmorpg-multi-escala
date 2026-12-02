# Teste do Marco 12: 9 raças completas e passivas inatas.
extends SceneTree

const SaveSystem = preload("res://scripts/save_system.gd")
const Progressao = preload("res://scripts/character_progression.gd")
const SistemaRacas = preload("res://scripts/raca_system.gd")

var falhas := 0


func _verificar(condicao: bool, mensagem: String) -> void:
	if condicao:
		print("OK: ", mensagem)
	else:
		falhas += 1
		print("FALHOU: ", mensagem)


func _initialize() -> void:
	_run()


func _ler_json(caminho: String) -> Dictionary:
	var arquivo := FileAccess.open(caminho, FileAccess.READ)
	if arquivo == null:
		return {}
	var dados: Variant = JSON.parse_string(arquivo.get_as_text())
	return dados if dados is Dictionary else {}


func _run() -> void:
	var racas: Array = _ler_json("res://data/racas.json").get("racas", [])
	var habs := _ler_json("res://data/habilidades.json")

	_verificar(racas.size() == 9, "9 raças no racas.json (obtido: %d)" % racas.size())

	var base_ok := true
	var mult_ok := true
	for raca in racas:
		var soma := 0
		for valor in raca.get("atributos", {}).values():
			soma += int(valor)
		if soma != 60:
			base_ok = false
			print("  base errada em ", raca.get("id", "?"), ": ", soma)
		var soma_mult := 0.0
		for valor in raca.get("multiplicadores", {}).values():
			soma_mult += float(valor)
		if absf(soma_mult - 7.5) > 0.001:
			mult_ok = false
			print("  multiplicadores errados em ", raca.get("id", "?"), ": ", soma_mult)
	_verificar(base_ok, "todas as bases somam 60")
	_verificar(mult_ok, "todos os multiplicadores somam 7,5")

	var generos_ok := true
	for raca in racas:
		var id := str(raca.get("id", ""))
		var generos: Array = raca.get("generos", [])
		if id == "druidas" and generos != ["Masculino"]:
			generos_ok = false
		if id == "sereias" and generos != ["Feminino"]:
			generos_ok = false
	_verificar(generos_ok, "druida só masculino e sereia só feminino")

	var dados_racas: Dictionary = habs.get("racas", {})
	var completas := true
	for raca in racas:
		var id := str(raca.get("id", ""))
		var bloco: Dictionary = dados_racas.get(id, {})
		if bloco.is_empty():
			completas = false
			print("  sem dados de habilidade: ", id)
			continue
		if not bloco.has("inata"):
			completas = false
			print("  sem inata: ", id)
		if bloco.get("habilidades", []).size() != 5:
			completas = false
			print("  skills != 5 em ", id, ": ", bloco.get("habilidades", []).size())
		for h in bloco.get("habilidades", []):
			if not h.has("custo_mana") or not h.has("efeito"):
				completas = false
				print("  habilidade incompleta em ", id, ": ", h.get("nome", "?"))
	_verificar(completas, "cada raça tem 1 inata + 5 habilidades completas")

	# Passivas inatas.
	_verificar(is_equal_approx(SistemaRacas.multiplicador_xp("humanos"), 1.10), "humano: +10% XP")
	_verificar(is_equal_approx(SistemaRacas.multiplicador_mana_maxima("magos"), 1.15), "mago: +15% mana máxima")
	_verificar(is_equal_approx(SistemaRacas.multiplicador_regen_mana("magos"), 1.30), "mago: +30% regen de mana")
	_verificar(is_equal_approx(SistemaRacas.multiplicador_dano("orcs", false, 20.0, 100.0), 1.25), "orc com 20% de vida: +25% dano")
	_verificar(is_equal_approx(SistemaRacas.multiplicador_dano("orcs", false, 80.0, 100.0), 1.0), "orc com vida cheia: sem bônus")
	_verificar(is_equal_approx(SistemaRacas.multiplicador_dano("elfos", true, 80.0, 100.0), 1.10), "elfo: +10% à distância")
	_verificar(is_equal_approx(SistemaRacas.multiplicador_cura("druidas"), 1.15), "druida: +15% cura")
	_verificar(is_equal_approx(SistemaRacas.multiplicador_velocidade("fadas"), 1.12), "fada: +12% velocidade")
	_verificar(is_equal_approx(SistemaRacas.regeneracao_turno("povo_lagarto"), 0.03), "lagarto: 3% de vida por turno")
	_verificar(is_equal_approx(SistemaRacas.regeneracao_turno("sereias"), 0.02), "sereia: 2% de vida por turno")

	# Humano recebe 110 de XP quando entram 100.
	var humano := {"raca_id": "humanos", "nivel": 1, "xp_atual": 0, "xp_total": 0, "pontos_atributo": 0}
	Progressao.conceder_xp(humano, 100)
	_verificar(int(humano["xp_total"]) == 110, "XP humana aplicado (+10%)")

	# Combate: mana do mago com bônus racial e regeneração do lagarto.
	var mago := {
		"nome": "Teste", "raca_id": "magos", "raca": "Magos", "genero": "Feminino",
		"atributos": {"forca": 5, "destreza": 8, "inteligencia": 17, "vitalidade": 7, "sabedoria": 15, "carisma": 8},
		"multiplicadores": {"forca": 1.0, "destreza": 1.0, "inteligencia": 2.0, "vitalidade": 1.0, "sabedoria": 1.5, "carisma": 1.0},
		"nivel": 5, "xp_atual": 0, "xp_total": 0, "pontos_atributo": 0,
		"pontos_habilidade": 0, "ranks_habilidade": {}, "classe_id": "", "inventario": {}
	}
	SaveSystem.salvar(mago)
	var combate: Node = load("res://scenes/Combat.tscn").instantiate()
	root.add_child(combate)
	await process_frame
	var derivados: Dictionary = Progressao.calcular_derivados(mago)
	_verificar(is_equal_approx(combate.mana_maxima_jogador, float(derivados["mana_maxima"]) * 1.15), "combate aplica mana do mago")
	combate.queue_free()
	await process_frame

	var lagarto := mago.duplicate(true)
	lagarto["raca_id"] = "povo_lagarto"
	lagarto["raca"] = "Povo Lagarto"
	lagarto["atributos"] = {"forca": 12, "destreza": 12, "inteligencia": 6, "vitalidade": 14, "sabedoria": 8, "carisma": 8}
	lagarto["multiplicadores"] = {"forca": 1.5, "destreza": 1.5, "inteligencia": 1.0, "vitalidade": 1.5, "sabedoria": 1.0, "carisma": 1.0}
	SaveSystem.salvar(lagarto)
	var combate2: Node = load("res://scenes/Combat.tscn").instantiate()
	root.add_child(combate2)
	await process_frame
	var vida_antes: int = combate2.vida_jogador
	combate2.vida_jogador = vida_antes - 30
	var esperado := 30 + maxi(1, roundi(float(vida_antes) * 0.03))
	combate2._iniciar_turno_jogador()
	_verificar(combate2.vida_jogador == maxi(vida_antes - 30, 0) + maxi(1, roundi(float(combate2.vida_maxima_jogador) * 0.03)), "lagarto regenera 3% no turno")
	combate2.queue_free()
	await process_frame

	# Fada anda mais rápido no mundo.
	var fada := mago.duplicate(true)
	fada["raca_id"] = "fadas"
	fada["raca"] = "Fadas"
	fada["genero"] = "Feminino"
	SaveSystem.salvar(fada)
	var mundo: Node = load("res://scenes/Main.tscn").instantiate()
	root.add_child(mundo)
	await process_frame
	_verificar(is_equal_approx(float(mundo.jogador_atual.get("multiplicador_velocidade")), 1.12), "fada com velocidade aplicada no mundo")
	mundo.queue_free()
	await process_frame

	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://personagem.json"))
	print("RESULTADO: %d falha(s)" % falhas)
	quit(0 if falhas == 0 else 1)
