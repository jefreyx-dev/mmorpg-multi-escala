# Teste do Marco 19: Base e farm (zoom médio).
# Cobre as regras puras (normalização, sementes iniciais, plantio,
# crescimento, colheita, rendimento por raça, XP e achado raro), o visual
# da base e a integração no mundo (prompt, tecla E, painel e zoom médio).
extends SceneTree

const Cfg = preload("res://data/game_config.gd")
const BaseSystem = preload("res://scripts/base_system.gd")
const Profissoes = preload("res://scripts/profession_system.gd")
const Treinador = preload("res://scripts/profession_training_system.gd")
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
	await _run()
	print("RESULTADO: %d falha(s)" % falhas)
	quit(1 if falhas > 0 else 0)


func _personagem(raca_id: String = "fadas") -> Dictionary:
	var racas := {
		"fadas": "Fadas",
		"orcs": "Orcs",
		"humanos": "Humanos",
	}
	return {
		"nome": "Teste", "raca_id": raca_id, "raca": str(racas.get(raca_id, "Fadas")),
		"genero": "Feminino",
		"atributos": {"forca": 8, "destreza": 10, "inteligencia": 10, "vitalidade": 8, "sabedoria": 14, "carisma": 10},
		"atributos_base": {"forca": 8, "destreza": 10, "inteligencia": 10, "vitalidade": 8, "sabedoria": 14, "carisma": 10},
		"multiplicadores": {"forca": 1.0, "destreza": 1.25, "inteligencia": 1.5, "vitalidade": 1.0, "sabedoria": 1.5, "carisma": 1.25},
		"nivel": 1, "xp_atual": 0, "xp_total": 0, "pontos_atributo": 0,
		"pontos_habilidade": 0, "ranks_habilidade": {}, "classe_id": "",
		"historico_classes": [], "inventario": {},
		"equipamento": {"arma": "", "armadura": "", "acessorio": ""},
		"sorte_profissao": {}, "coletas_profissao": {}, "ferramenta_inicial_entregue": true,
		"desgaste_ferramentas": {}, "estados": {}, "estados_negativos": [], "mobs_respawn": {},
	}


func _run() -> void:
	var catalogo := Inventario.carregar_catalogo()
	var dados_prof := Profissoes.carregar_dados()
	var dados_base := BaseSystem.carregar_dados()

	_testar_dados(dados_base)
	_testar_normalizacao(catalogo)
	_testar_plantio_e_crescimento(catalogo)
	_testar_colheita(catalogo, dados_prof)
	_testar_rendimento_por_raca(catalogo, dados_prof)
	_testar_achado_raro(catalogo, dados_prof)
	await _testar_visual_base()
	await _testar_mundo(catalogo)


func _testar_dados(dados: Dictionary) -> void:
	_verificar(int(dados.get("canteiros_iniciais", 0)) == 4, "dados definem 4 canteiros iniciais")
	_verificar(BaseSystem.culturas(dados).size() == 3, "dados listam 3 culturas")
	_verificar(not BaseSystem.cultura(dados, "trigo").is_empty(), "trigo é cultura válida")
	_verificar(not BaseSystem.cultura(dados, "cenoura").is_empty(), "cenoura é cultura válida")
	_verificar(not BaseSystem.cultura(dados, "abobora").is_empty(), "abóbora é cultura válida")
	_verificar(BaseSystem.cultura(dados, "uva").is_empty(), "cultura desconhecida devolve vazio")
	var trigo := BaseSystem.cultura(dados, "trigo")
	_verificar(float(trigo.get("tempo", 0.0)) > 0.0, "cultura tem tempo de crescimento")
	_verificar(int(trigo.get("rendimento_base", 0)) >= 1, "cultura tem rendimento base")


func _testar_normalizacao(catalogo: Dictionary) -> void:
	var vazio := {}
	BaseSystem.normalizar_personagem(vazio)
	_verificar(vazio.is_empty(), "personagem vazio continua vazio")

	var heroi := _personagem("fadas")
	BaseSystem.normalizar_personagem(heroi, catalogo)
	_verificar(BaseSystem.canteiros(heroi).size() == 4, "normalização cria 4 canteiros")
	_verificar(int(heroi["inventario"].get("trigo", 0)) == 1, "primeira normalização entrega 1 trigo")
	_verificar(int(heroi["inventario"].get("cenoura", 0)) == 1, "primeira normalização entrega 1 cenoura")
	_verificar(int(heroi["inventario"].get("abobora", 0)) == 1, "primeira normalização entrega 1 abóbora")
	_verificar(int(heroi["base"].get("nivel", 0)) == 1, "base começa no nível 1")

	BaseSystem.normalizar_personagem(heroi, catalogo)
	_verificar(int(heroi["inventario"].get("trigo", 0)) == 1, "normalizar de novo não duplica sementes")

	# Canteiro corrompido volta ao estado válido.
	heroi["base"]["canteiros"][0] = {"estado": "estranho", "cultura": 5, "plantado_em": -3.0}
	BaseSystem.normalizar_personagem(heroi, catalogo)
	var estado := BaseSystem.estado_canteiro(heroi, 0, 0.0)
	_verificar(str(estado.get("estado", "")) == "vazio", "canteiro corrompido volta a vazio")
	_verificar(str(heroi["base"]["canteiros"][0].get("cultura", "x")) == "",
		"cultura inválida do canteiro é limpa")


func _testar_plantio_e_crescimento(catalogo: Dictionary) -> void:
	var heroi := _personagem("fadas")
	BaseSystem.normalizar_personagem(heroi, catalogo)
	var agora := 1000.0
	var tempo := float(BaseSystem.cultura(BaseSystem.carregar_dados(), "trigo").get("tempo", 45.0))

	var plantio := BaseSystem.plantar(heroi, 0, "trigo", catalogo, agora)
	_verificar(bool(plantio.get("ok", false)), "plantar trigo funciona")
	_verificar(int(heroi["inventario"].get("trigo", 0)) == 0, "plantar consome 1 unidade da colheita")
	var estado := BaseSystem.estado_canteiro(heroi, 0, agora)
	_verificar(str(estado.get("estado", "")) == "crescendo", "canteiro plantado fica crescendo")
	_verificar(str(estado.get("cultura", "")) == "trigo", "canteiro guarda a cultura plantada")

	var ocupado := BaseSystem.plantar(heroi, 0, "cenoura", catalogo, agora)
	_verificar(not bool(ocupado.get("ok", true)), "canteiro ocupado recusa novo plantio")

	var desconhecida := BaseSystem.plantar(heroi, 1, "uva", catalogo, agora)
	_verificar(not bool(desconhecida.get("ok", true)), "cultura desconhecida recusa plantio")

	var no_meio := BaseSystem.estado_canteiro(heroi, 0, agora + tempo * 0.5)
	_verificar(str(no_meio.get("estado", "")) == "crescendo", "no meio do tempo ainda está crescendo")
	_verificar(absf(float(no_meio.get("progresso", 0.0)) - 0.5) < 0.05,
		"progresso acompanha o relógio")
	_verificar(float(no_meio.get("restante", 0.0)) > 0.0, "canteiro em crescimento mostra o tempo restante")

	var pronto := BaseSystem.estado_canteiro(heroi, 0, agora + tempo + 1.0)
	_verificar(str(pronto.get("estado", "")) == "pronto", "canteiro fica pronto no tempo")
	_verificar(float(pronto.get("restante", 1.0)) <= 0.0, "canteiro pronto zera o tempo restante")
	_verificar(absf(float(pronto.get("progresso", 0.0)) - 1.0) < 0.001, "progresso chega a 100%")

	# Sem semente: cenoura foi plantada? Não. Só há 1 cenoura, então plantar
	# duas vezes deve falhar na segunda.
	var p1 := BaseSystem.plantar(heroi, 1, "cenoura", catalogo, agora)
	_verificar(bool(p1.get("ok", false)), "plantar cenoura funciona com a semente inicial")
	var p2 := BaseSystem.plantar(heroi, 2, "cenoura", catalogo, agora)
	_verificar(not bool(p2.get("ok", true)), "plantar sem semente falha")
	_verificar(str(p2.get("texto", "")).contains("semente"), "falha explica a semente necessária")

	_verificar(BaseSystem.formatar_tempo(45.0) == "45s", "formatar tempo em segundos")
	_verificar(BaseSystem.formatar_tempo(75.0) == "1m 15s", "formatar tempo em minutos")
	_verificar(BaseSystem.formatar_tempo(0.0) == "0s", "formatar tempo zero")


func _testar_colheita(catalogo: Dictionary, dados_prof: Dictionary) -> void:
	var heroi := _personagem("fadas")
	BaseSystem.normalizar_personagem(heroi, catalogo)
	var agora := 2000.0
	var tempo := float(BaseSystem.cultura(BaseSystem.carregar_dados(), "trigo").get("tempo", 45.0))
	BaseSystem.plantar(heroi, 0, "trigo", catalogo, agora)

	var cedo := BaseSystem.colher(heroi, 0, dados_prof, catalogo, agora + tempo * 0.5)
	_verificar(not bool(cedo.get("ok", true)), "colher antes do tempo falha")
	_verificar(str(cedo.get("texto", "")).contains("Faltam"), "colher cedo mostra o tempo restante")

	var antes_xp := Treinador.xp(heroi, "agricultura")
	var colheita := BaseSystem.colher(heroi, 0, dados_prof, catalogo, agora + tempo + 1.0)
	_verificar(bool(colheita.get("ok", false)), "colher no tempo funciona")
	var quantidade := int(colheita.get("quantidade", 0))
	_verificar(quantidade >= 2, "colheita rende ao menos o rendimento base (2)")
	_verificar(int(heroi["inventario"].get("trigo", 0)) == quantidade,
		"colheita vai para o inventário")
	_verificar(str(BaseSystem.estado_canteiro(heroi, 0, agora + tempo + 1.0).get("estado", "")) == "vazio",
		"colher esvazia o canteiro")
	_verificar(Treinador.xp(heroi, "agricultura") > antes_xp or Treinador.nivel(heroi, "agricultura") > 1,
		"colheita rende XP de Agricultura")

	var vazio := BaseSystem.colher(heroi, 0, dados_prof, catalogo, agora + tempo + 1.0)
	_verificar(not bool(vazio.get("ok", true)), "colher canteiro vazio falha")

	var invalido := BaseSystem.colher(heroi, 99, dados_prof, catalogo, agora)
	_verificar(not bool(invalido.get("ok", true)), "índice inválido de colheita falha")


func _testar_rendimento_por_raca(catalogo: Dictionary, dados_prof: Dictionary) -> void:
	var fada := _personagem("fadas")
	var orc := _personagem("orcs")
	BaseSystem.normalizar_personagem(fada, catalogo)
	BaseSystem.normalizar_personagem(orc, catalogo)

	var mult_fada := Profissoes.multiplicador_coleta(fada, dados_prof, "agricultura")
	var mult_orc := Profissoes.multiplicador_coleta(orc, dados_prof, "agricultura")
	_verificar(mult_fada > mult_orc, "fada (principal) colhe mais que orc (fraca)")
	_verificar(mult_fada > 1.0, "afinidade principal passa de 1.0")
	_verificar(mult_orc < 1.0, "afinidade fraca fica abaixo de 1.0")
	_verificar(str(Profissoes.texto_afinidade(dados_prof, "fadas", "agricultura")).contains("Principal"),
		"texto de afinidade da fada é Principal")

	var agora := 3000.0
	var tempo := float(BaseSystem.cultura(BaseSystem.carregar_dados(), "trigo").get("tempo", 45.0))
	BaseSystem.plantar(fada, 0, "trigo", catalogo, agora)
	BaseSystem.plantar(orc, 0, "trigo", catalogo, agora)
	var col_fada := BaseSystem.colher(fada, 0, dados_prof, catalogo, agora + tempo + 1.0)
	var col_orc := BaseSystem.colher(orc, 0, dados_prof, catalogo, agora + tempo + 1.0)
	_verificar(int(col_fada.get("quantidade", 0)) >= int(col_orc.get("quantidade", 0)),
		"colheita da fada não é menor que a do orc")
	_verificar(is_equal_approx(float(col_fada.get("multiplicador", 0.0)), mult_fada),
		"colheita devolve o multiplicador usado")


func _testar_achado_raro(catalogo: Dictionary, dados_prof: Dictionary) -> void:
	var sortudo := _personagem("fadas")
	BaseSystem.normalizar_personagem(sortudo, catalogo)
	# Sorte alta leva a chance ao teto (60%). Com 60 tentativas, a chance de
	# nenhum achado é praticamente nula.
	sortudo["sorte_profissao"] = {"agricultura": 100}
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261204
	var achou := false
	var item_achado := ""
	for _i in 60:
		var lista := BaseSystem.canteiros(sortudo)
		lista[0] = {
			"estado": "pronto", "cultura": "trigo",
			"plantado_em": 0.0, "pronto_em": 1.0,
		}
		sortudo["base"]["canteiros"] = lista
		var resultado := BaseSystem.colher(sortudo, 0, dados_prof, catalogo, 100.0, rng)
		if bool(resultado.get("ok", false)):
			var achado: Dictionary = resultado.get("achado", {})
			if not achado.is_empty():
				achou = true
				item_achado = str(achado.get("id", ""))
				break
	_verificar(achou, "colheita pode gerar achado raro")
	if achou:
		_verificar(int(sortudo["inventario"].get(item_achado, 0)) >= 1,
			"achado raro vai para o inventário (%s)" % item_achado)


func _testar_visual_base() -> void:
	var base: Node = load("res://scripts/base.gd").new()
	get_root().add_child(base)
	await process_frame
	var canteiros: Array = base.get("_canteiros")
	_verificar(canteiros.size() == 4, "base tem 4 canteiros visuais")
	_verificar(_malhas(base).size() >= 20, "base tem casa, cerca e canteiros em low-poly")
	_verificar(_primeira_colisao(base) != null, "base tem colisão")
	_verificar(_tem_rotulo(base), "base tem rótulo flutuante")

	# Atualizar com um save real deixa os canteiros plantados visíveis.
	var heroi := _personagem("fadas")
	BaseSystem.normalizar_personagem(heroi, Inventario.carregar_catalogo())
	BaseSystem.plantar(heroi, 0, "trigo", Inventario.carregar_catalogo(), 5000.0)
	base.call("atualizar", heroi, 5000.0)
	var partes: Dictionary = canteiros[0]
	var planta: Node3D = partes.get("planta") as Node3D
	_verificar(planta != null and planta.visible, "canteiro plantado aparece no visual")
	if planta != null:
		_verificar(planta.scale.y < 1.0, "planta cresce a partir de uma escala pequena")

	base.call("atualizar", heroi, 5000.0 + 1000.0)
	var brilho: MeshInstance3D = partes.get("brilho") as MeshInstance3D
	_verificar(brilho != null and brilho.visible, "canteiro pronto ganha brilho")
	base.free()


func _testar_mundo(catalogo: Dictionary) -> void:
	var heroi := _personagem("fadas")
	SaveSystem.salvar(heroi)
	var cena: Node = load("res://scenes/Main.tscn").instantiate()
	root.add_child(cena)
	await process_frame
	await process_frame

	var base_no: Node = cena.get("base_mundo")
	_verificar(base_no != null, "base foi criada no mundo")
	if base_no == null:
		cena.queue_free()
		await process_frame
		return

	_verificar(int(cena.personagem["inventario"].get("trigo", 0)) >= 1,
		"personagem do mundo recebeu as sementes iniciais")

	for mob in cena.get("mobs_no_mundo"):
		if is_instance_valid(mob):
			mob.call("definir_disponivel", false)
	cena.jogador_atual.position = base_no.global_position + Vector3(2.0, 0.0, 0.0)
	await process_frame

	_verificar(cena.call("_base_proxima") != null, "jogador perto da base é reconhecido")
	cena.call("_atualizar_prompt_farm")
	_verificar(str(cena.rotulo_interacao.text).contains("base"), "prompt mostra a base")

	cena.call("_ao_pressionar_coletar")
	await process_frame
	_verificar(bool(cena.get("_base_aberta")), "E abre a base")
	_verificar(cena.painel_base.visible, "painel da base aparece")
	_verificar(cena.lista_base_canteiros.get_child_count() == 4, "painel lista os 4 canteiros")

	# O zoom da base é o médio (nível 1). Fecha, muda o zoom do jogador
	# para afastado e reabre: a base precisa assumir o nível médio.
	cena.call("_fechar_base")
	await process_frame
	cena.camera_rig.set("nivel", 2)
	cena.jogador_atual.position = base_no.global_position + Vector3(2.0, 0.0, 0.0)
	cena.call("_abrir_base")
	await process_frame
	_verificar(int(cena.camera_rig.get("nivel")) == 1, "painel da base usa o zoom médio")
	_verificar(bool(cena.camera_rig.get("_zoom_base_ativo")), "zoom da base fica marcado como ativo")

	# Plantio pelo painel consome a semente e deixa o canteiro crescendo.
	var antes_trigo := int(cena.personagem["inventario"].get("trigo", 0))
	cena.call("_ao_plantar", 0, "trigo")
	await process_frame
	_verificar(int(cena.personagem["inventario"].get("trigo", 0)) == antes_trigo - 1,
		"plantar pelo painel consome 1 trigo")
	_verificar(str(BaseSystem.estado_canteiro(cena.personagem, 0,
			Time.get_unix_time_from_system()).get("estado", "")) == "crescendo",
		"canteiro do painel fica crescendo")

	# Força o canteiro a ficar pronto e colhe pelo painel.
	var agora := Time.get_unix_time_from_system()
	var lista := BaseSystem.canteiros(cena.personagem)
	lista[0] = {
		"estado": "pronto", "cultura": "trigo",
		"plantado_em": agora - 100.0, "pronto_em": agora - 1.0,
	}
	cena.personagem["base"]["canteiros"] = lista
	cena.call("_ao_colher", 0)
	await process_frame
	_verificar(str(BaseSystem.estado_canteiro(cena.personagem, 0,
			Time.get_unix_time_from_system()).get("estado", "")) == "vazio",
		"colher pelo painel esvazia o canteiro")
	_verificar(int(cena.personagem["inventario"].get("trigo", 0)) >= antes_trigo - 1,
		"colher pelo painel devolve trigo")
	_verificar(str(cena.rotulo_base_aviso.text).contains("Colheu"), "painel avisa a colheita")

	# E fecha a base e devolve o zoom.
	cena.call("_unhandled_input", _tecla_e())
	await process_frame
	_verificar(not bool(cena.get("_base_aberta")), "E fecha a base")
	_verificar(not cena.painel_base.visible, "painel da base some com E")
	_verificar(not bool(cena.camera_rig.get("_zoom_base_ativo")), "fechar a base sai do zoom médio")

	cena.queue_free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://personagem.json"))


func _tecla_e() -> InputEventKey:
	var evento := InputEventKey.new()
	evento.keycode = KEY_E
	evento.pressed = true
	return evento


func _malhas(no: Node) -> Array[MeshInstance3D]:
	var lista: Array[MeshInstance3D] = []
	_coletar_malhas(no, lista)
	return lista


func _coletar_malhas(no: Node, lista: Array[MeshInstance3D]) -> void:
	if no is MeshInstance3D:
		lista.append(no as MeshInstance3D)
	for filho in no.get_children():
		_coletar_malhas(filho, lista)


func _primeira_colisao(no: Node) -> Shape3D:
	if no is CollisionShape3D:
		return (no as CollisionShape3D).shape
	for filho in no.get_children():
		var forma := _primeira_colisao(filho)
		if forma != null:
			return forma
	return null


func _tem_rotulo(no: Node) -> bool:
	if no is Label3D:
		return true
	for filho in no.get_children():
		if _tem_rotulo(filho):
			return true
	return false
