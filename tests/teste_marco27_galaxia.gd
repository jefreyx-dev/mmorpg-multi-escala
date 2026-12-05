# Teste do Marco 27: mapa galáctico e rota ao núcleo (Fase 3).
# Cobre os dados da galáxia, a normalização do estado, a liberação do mapa,
# o registro da rota, a cena do mapa (nós, rota, viagem e chegada ao núcleo)
# e a integração com o voo da nave (tecla M).
extends SceneTree

const Nave = preload("res://scripts/ship_system.gd")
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


func _personagem(deus: bool = true) -> Dictionary:
	var personagem := {
		"nome": "Aurora", "raca_id": "elfos", "raca": "elfos", "genero": "Feminino",
		"atributos": {
			"forca": 20.0, "destreza": 40.0, "inteligencia": 30.0,
			"vitalidade": 25.0, "sabedoria": 25.0, "carisma": 20.0,
		},
		"atributos_base": {
			"forca": 20.0, "destreza": 40.0, "inteligencia": 30.0,
			"vitalidade": 25.0, "sabedoria": 25.0, "carisma": 20.0,
		},
		"nivel": 100, "xp_atual": 0, "xp_total": 0, "pontos_atributo": 0,
		"pontos_habilidade": 0, "ranks_habilidade": {}, "classe_id": "",
		"historico_classes": [], "inventario": {},
		"equipamento": {"arma": "", "armadura": "", "acessorio": ""},
		"sorte_profissao": {}, "coletas_profissao": {}, "ferramenta_inicial_entregue": true,
		"desgaste_ferramentas": {}, "estados": {}, "estados_negativos": [], "mobs_respawn": {},
		"ouro": 200, "gloria": 0, "marco10_migrado": true,
		"planeta": {"id": "planeta_vale", "nome": "Vale de Aether", "seed": 20261204},
	}
	if deus:
		personagem["ascensao"] = {
			"concluida": true, "raca_id": "elfos",
			"deus": "Sylvana, a Flecheira", "em": 1, "nivel_deus": 1,
		}
		personagem["deus"] = true
	return personagem


func _run() -> void:
	_limpar_save()
	_testar_dados()
	_testar_normalizacao()
	_testar_liberacao()
	_testar_rota()
	_testar_persistencia()
	await _testar_cena_mapa()
	await _testar_integracao_voo()
	_limpar_save()


func _testar_dados() -> void:
	var dados := Nave.carregar_galaxia()
	_verificar(not dados.is_empty(), "os dados da galáxia carregam")
	var g := Nave.galaxia(dados)
	_verificar(str(g.get("nome", "")) == "Via Láctea", "a galáxia é a Via Láctea")
	var nucleo: Dictionary = g.get("nucleo", {})
	_verificar(str(nucleo.get("id", "")) == "nucleo", "o núcleo existe nos dados")
	_verificar(str(nucleo.get("tipo", "")) == "nucleo", "o núcleo tem tipo próprio")
	_verificar(Nave.regra_galaxia(dados, "tempo_viagem", 0.0) > 0.0,
		"há tempo de viagem definido")
	_verificar(Nave.regra_galaxia(dados, "distancia_total", 0.0) > 0.0,
		"há distância total definida")
	_verificar(not Nave.texto_galaxia(dados, "titulo").is_empty(), "há título do mapa")
	_verificar(not Nave.texto_galaxia(dados, "chegada").is_empty(), "há texto de chegada")
	_verificar(Nave.texto_galaxia(dados, "subtitulo").contains("Supremo"),
		"o texto deixa claro que o Supremo não é jogável")

	var nos := Nave.nos_galaxia(dados)
	_verificar(nos.size() == 6, "o mapa tem 6 nós (planeta, 4 paradas e núcleo)")
	_verificar(nos.has("planeta_vale"), "o planeta inicial aparece no mapa")
	_verificar(nos.has("orbita_aether"), "a órbita de Aether aparece no mapa")
	_verificar(nos.has("cinturao_poeira"), "o cinturão de poeira aparece no mapa")
	_verificar(nos.has("mar_estrelas"), "o mar de estrelas aparece no mapa")
	_verificar(nos.has("portal_nucleo"), "o portal do núcleo aparece no mapa")
	_verificar(nos.has("nucleo"), "o núcleo aparece no mapa")

	var rota := Nave.rota_nucleo(dados)
	_verificar(rota.size() == 6, "a rota tem 6 pontos")
	_verificar(str(rota[0]) == "planeta_vale", "a rota começa no planeta inicial")
	_verificar(str(rota[rota.size() - 1]) == "nucleo", "a rota termina no núcleo")


func _testar_normalizacao() -> void:
	var heroi := _personagem(true)
	Nave.normalizar_personagem(heroi)
	var estado := Nave.estado(heroi)
	_verificar(not bool(estado.get("nucleo_alcancado", true)),
		"save novo ainda não alcançou o núcleo")
	_verificar(str(estado.get("rota", "x")) == "", "save novo não tem rota registrada")
	_verificar(int(estado.get("ultima_rota_em", -1)) == 0,
		"save novo não tem instante de rota")
	var visitados: Array = estado.get("nos_visitados", [])
	_verificar(visitados.is_empty(), "save novo não tem nós visitados")

	var comum := _personagem(false)
	Nave.normalizar_personagem(comum)
	_verificar(Nave.estado(comum).has("nos_visitados"),
		"o estado da galáxia existe em qualquer save")


func _testar_liberacao() -> void:
	var heroi := _personagem(true)
	_verificar(Nave.pode_abrir_mapa(heroi), "Deus pode abrir o mapa galáctico")
	var comum := _personagem(false)
	_verificar(not Nave.pode_abrir_mapa(comum), "não-Deus não abre o mapa")
	_verificar(not Nave.pode_abrir_mapa({}), "sem personagem não abre o mapa")

	var hud_deus := Nave.texto_mapa_hud(heroi)
	_verificar(hud_deus.contains("Mapa galáctico (M)"), "o HUD do Deus cita o mapa")
	_verificar(hud_deus.contains("rota ao núcleo"), "o HUD mostra a rota pendente")
	_verificar(Nave.texto_mapa_hud(comum).is_empty(), "o HUD do não-Deus não cita o mapa")


func _testar_rota() -> void:
	var heroi := _personagem(true)
	Nave.registrar_rota(heroi, "orbita_aether", 500)
	var estado := Nave.estado(heroi)
	_verificar(str(estado.get("rota", "")) == "orbita_aether", "a parada é registrada")
	_verificar(int(estado.get("ultima_rota_em", 0)) == 500, "o instante da rota é guardado")
	_verificar(not bool(estado.get("nucleo_alcancado", true)),
		"parada intermediária não marca o núcleo")
	var visitados: Array = estado.get("nos_visitados", [])
	_verificar(visitados.has("orbita_aether"), "a parada entra nos nós visitados")

	Nave.registrar_rota(heroi, "orbita_aether", 600)
	visitados = Nave.estado(heroi).get("nos_visitados", [])
	_verificar(visitados.size() == 1, "visitar a mesma parada não duplica")

	Nave.registrar_rota(heroi, "nucleo", 700)
	estado = Nave.estado(heroi)
	_verificar(bool(estado.get("nucleo_alcancado", false)), "chegar ao núcleo marca a flag")
	_verificar(str(estado.get("rota", "")) == "nucleo", "a rota final é o núcleo")
	_verificar(Nave.texto_mapa_hud(heroi).contains("núcleo alcançado"),
		"o HUD muda depois de alcançar o núcleo")


func _testar_persistencia() -> void:
	var heroi := _personagem(true)
	Nave.registrar_rota(heroi, "nucleo", 900)
	SaveSystem.salvar(heroi)
	var salvo := SaveSystem.carregar()
	Nave.normalizar_personagem(salvo)
	var estado := Nave.estado(salvo)
	_verificar(bool(estado.get("nucleo_alcancado", false)),
		"o save guarda o núcleo alcançado")
	_verificar(str(estado.get("rota", "")) == "nucleo", "o save guarda a rota final")
	var visitados: Array = estado.get("nos_visitados", [])
	_verificar(visitados.has("nucleo"), "o save guarda os nós visitados")


func _testar_cena_mapa() -> void:
	var heroi := _personagem(true)
	SaveSystem.salvar(heroi)
	var cena: Node = load("res://scenes/GalaxyMap.tscn").instantiate()
	root.add_child(cena)
	await process_frame
	await process_frame

	_verificar(cena is Control, "a cena do mapa é um Control")
	_verificar(cena.get("_painel") != null, "a cena cria o painel lateral")
	var botao_tracar: Button = cena.get("_botao_tracar") as Button
	var botao_viajar: Button = cena.get("_botao_viajar") as Button
	var botao_voltar: Button = cena.get("_botao_voltar") as Button
	_verificar(botao_tracar != null, "a cena cria o botão de traçar rota")
	_verificar(botao_viajar != null, "a cena cria o botão de viajar")
	_verificar(botao_voltar != null, "a cena cria o botão de voltar")

	var botoes: Dictionary = cena.get("_botoes") as Dictionary
	_verificar(botoes.size() == 6, "a cena cria um botão para cada nó")
	var rota: Array = cena.get("_rota") as Array
	_verificar(rota.size() == 6, "a cena carrega a rota do núcleo")
	_verificar(not bool(cena.get("_bloqueado")), "o Deus entra com o mapa liberado")

	# Traçar a rota libera a viagem.
	cena.call("_tracar_rota")
	_verificar(bool(cena.get("_rota_tracada")), "traçar a rota marca a rota como pronta")
	_verificar(not botao_viajar.disabled, "traçar a rota libera o botão de viajar")

	# Viajar: o progresso chega ao fim e o núcleo é registrado.
	cena.call("_iniciar_viagem")
	_verificar(bool(cena.get("_viagem_em_andamento")), "a viagem começa")
	cena.call("_process", 10.0)
	await process_frame
	_verificar(not bool(cena.get("_viagem_em_andamento")), "a viagem termina")
	_verificar(is_equal_approx(float(cena.get("_progresso")), 1.0),
		"o progresso chega a 100%")
	var rotulo_status: Label = cena.get("_rotulo_status") as Label
	_verificar(rotulo_status != null and rotulo_status.text.contains("Núcleo"),
		"o status anuncia a chegada ao núcleo")

	var salvo := SaveSystem.carregar()
	Nave.normalizar_personagem(salvo)
	_verificar(bool(Nave.estado(salvo).get("nucleo_alcancado", false)),
		"a viagem do mapa grava o núcleo no save")

	cena.queue_free()
	await process_frame
	_limpar_save()


func _testar_integracao_voo() -> void:
	var heroi := _personagem(true)
	SaveSystem.salvar(heroi)
	var cena: Node = load("res://scenes/ShipFlight.tscn").instantiate()
	root.add_child(cena)
	await process_frame
	await process_frame

	var controles: Label = cena.get("_rotulo_controles") as Label
	_verificar(controles != null and controles.text.contains("M: mapa galáctico"),
		"os controles do voo citam a tecla M")
	var info: Label = cena.get("_rotulo_info") as Label
	cena.call("_atualizar_hud", 0.0)
	_verificar(info != null and info.text.contains("Mapa galáctico (M)"),
		"o HUD do voo mostra o atalho do mapa")
	_verificar(cena.get("CENA_MAPA") != null, "o voo conhece a cena do mapa")

	# Não-Deus: a tecla M não troca de cena e mantém o aviso.
	cena.set("personagem", _personagem(false))
	cena.call("_abrir_mapa")
	await process_frame
	var aviso: Label = cena.get("_rotulo_aviso") as Label
	_verificar(aviso != null and aviso.text.contains("Deus"),
		"o voo avisa que só um Deus abre o mapa")
	_verificar(not bool(cena.get("_saindo")), "não-Deus não sai do voo")

	cena.queue_free()
	await process_frame
	_limpar_save()


func _limpar_save() -> void:
	var caminho := "user://personagem.json"
	if FileAccess.file_exists(caminho):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(caminho))
