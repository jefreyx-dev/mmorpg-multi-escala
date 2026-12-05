# Teste do Marco 26: nave e voo em terceira pessoa (Fase 2).
# Cobre os dados da nave, a liberação pela Ascensão, o registro e a
# persistência da viagem, a cena de voo (planeta, estrelas, câmera, HUD,
# movimento, boost e retorno) e a integração no mundo (tecla L).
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
		"multiplicadores": {
			"forca": 1.0, "destreza": 2.0, "inteligencia": 1.5,
			"vitalidade": 1.0, "sabedoria": 1.0, "carisma": 1.0,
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
	_testar_registro()
	_testar_persistencia()
	await _testar_cena_voo()
	await _testar_mundo()
	_limpar_save()


func _testar_dados() -> void:
	var dados := Nave.carregar_dados()
	_verificar(not dados.is_empty(), "os dados da nave carregam")
	var info := Nave.nave(dados)
	_verificar(str(info.get("nome", "")) == "Aurora Estelar", "a nave é a Aurora Estelar")
	_verificar(float(info.get("velocidade_boost", 0.0)) > float(info.get("velocidade", 0.0)),
		"o boost é mais rápido que o voo normal")
	_verificar(float(info.get("giro", 0.0)) > 0.0, "a nave tem giro")
	_verificar(float(info.get("distancia_camera", 0.0)) > 0.0, "a câmera fica atrás da nave")
	_verificar(Nave.regra(dados, "limite_espaco", 0.0) > 0.0, "há limite do espaço atual")
	_verificar(Nave.regra(dados, "limite_orbita", 0.0) > 0.0, "há limite de órbita")
	_verificar(not Nave.texto(dados, "bloqueada").is_empty(), "há aviso de nave bloqueada")
	_verificar(Nave.texto(dados, "controles").contains("Shift"), "os controles citam o boost")


func _testar_normalizacao() -> void:
	var heroi := _personagem(true)
	Nave.normalizar_personagem(heroi)
	var estado := Nave.estado(heroi)
	_verificar(int(estado.get("viagens", -1)) == 0, "save novo começa sem viagens")
	_verificar(is_zero_approx(float(estado.get("distancia_total", -1.0))),
		"save novo começa sem distância")
	_verificar(int(estado.get("ultima_viagem_em", -1)) == 0, "save novo não tem última viagem")
	_verificar(is_zero_approx(float(estado.get("velocidade_maxima", -1.0))),
		"save novo não tem velocidade máxima")
	_verificar(Nave.disponivel(heroi), "Deus pode pilotar a nave")

	var comum := _personagem(false)
	Nave.normalizar_personagem(comum)
	_verificar(not Nave.disponivel(comum), "não-Deus não pode pilotar a nave")
	_verificar(Nave.estado(comum).has("viagens"), "o estado da nave existe em qualquer save")


func _testar_liberacao() -> void:
	var comum := _personagem(false)
	var bloqueado := Nave.pode_lancar(comum)
	_verificar(not bool(bloqueado.get("ok", true)), "não-Deus não lança")
	_verificar(str(bloqueado.get("texto", "")).contains("Ascensão"),
		"o aviso explica que falta a Ascensão")

	var heroi := _personagem(true)
	var pronto := Nave.pode_lancar(heroi)
	_verificar(bool(pronto.get("ok", false)), "Deus lança a nave")
	_verificar(str(pronto.get("texto", "")).contains("Aurora Estelar"),
		"o aviso nomeia a nave")

	var vazio := Nave.pode_lancar({})
	_verificar(not bool(vazio.get("ok", true)), "sem personagem não lança")


func _testar_registro() -> void:
	var heroi := _personagem(true)
	Nave.registrar_viagem(heroi, 120.5, 1000, 55.0)
	var estado := Nave.estado(heroi)
	_verificar(int(estado.get("viagens", 0)) == 1, "a primeira viagem é contada")
	_verificar(is_equal_approx(float(estado.get("distancia_total", 0.0)), 120.5),
		"a distância da primeira viagem é somada")
	_verificar(is_equal_approx(float(estado.get("ultima_distancia", 0.0)), 120.5),
		"a última distância é guardada")
	_verificar(int(estado.get("ultima_viagem_em", 0)) == 1000, "o instante da viagem é guardado")
	_verificar(is_equal_approx(float(estado.get("velocidade_maxima", 0.0)), 55.0),
		"a velocidade máxima é guardada")

	Nave.registrar_viagem(heroi, 80.0, 2000, 40.0)
	estado = Nave.estado(heroi)
	_verificar(int(estado.get("viagens", 0)) == 2, "a segunda viagem é contada")
	_verificar(is_equal_approx(float(estado.get("distancia_total", 0.0)), 200.5),
		"as distâncias são acumuladas")
	_verificar(is_equal_approx(float(estado.get("ultima_distancia", 0.0)), 80.0),
		"a última distância é atualizada")
	_verificar(is_equal_approx(float(estado.get("velocidade_maxima", 0.0)), 55.0),
		"o recorde de velocidade é mantido")

	var hud := Nave.texto_hud(heroi, Nave.carregar_dados())
	_verificar(hud.contains("Nave (L)"), "o HUD mostra o atalho da nave")
	_verificar(hud.contains("viagens: 2"), "o HUD mostra as viagens")
	_verificar(Nave.formatar_distancia(1500.0).contains("1.5 km"),
		"a distância longa é formatada em km")


func _testar_persistencia() -> void:
	var heroi := _personagem(true)
	Nave.registrar_viagem(heroi, 321.0, 1234, 77.0)
	SaveSystem.salvar(heroi)
	var salvo := SaveSystem.carregar()
	Nave.normalizar_personagem(salvo)
	var estado := Nave.estado(salvo)
	_verificar(int(estado.get("viagens", 0)) == 1, "o save guarda as viagens")
	_verificar(is_equal_approx(float(estado.get("distancia_total", 0.0)), 321.0),
		"o save guarda a distância total")
	_verificar(int(estado.get("ultima_viagem_em", 0)) == 1234,
		"o save guarda o instante da viagem")
	_verificar(is_equal_approx(float(estado.get("velocidade_maxima", 0.0)), 77.0),
		"o save guarda a velocidade máxima")


func _testar_cena_voo() -> void:
	var heroi := _personagem(true)
	SaveSystem.salvar(heroi)
	var cena: Node = load("res://scenes/ShipFlight.tscn").instantiate()
	root.add_child(cena)
	await process_frame
	await process_frame

	_verificar(cena.get("_nave") != null, "a cena cria a nave")
	_verificar(cena.get("_camera") != null, "a cena cria a câmera em terceira pessoa")
	_verificar(cena.get("_planeta") != null, "a cena cria o planeta")
	_verificar(cena.get("_farol_nucleo") != null, "a cena cria o farol do núcleo")
	var controles: Label = cena.get("_rotulo_controles") as Label
	_verificar(controles != null and controles.text.contains("W/S"),
		"o HUD mostra os controles de voo")
	var rotulo_velocidade: Label = cena.get("_rotulo_velocidade") as Label
	_verificar(rotulo_velocidade != null and rotulo_velocidade.text.contains("Velocidade"),
		"o HUD mostra a velocidade")

	var nave_no: Node3D = cena.get("_nave") as Node3D
	_verificar(nave_no != null, "a nave é um nó 3D")
	if nave_no == null:
		cena.queue_free()
		await process_frame
		return
	var posicao_inicial := nave_no.position
	var velocidade_inicial := float(cena.get("_velocidade"))
	cena.call("_atualizar_voo", 0.5, true, false, false, 1.0, 0.0)
	_verificar(float(cena.get("_velocidade")) > velocidade_inicial,
		"W acelera a nave")
	_verificar(not is_equal_approx(float(cena.get("_yaw")), 35.0),
		"A/D gira a nave")
	_verificar(nave_no.position.distance_to(posicao_inicial) > 0.0,
		"a nave se move no espaço")

	var velocidade_antes := float(cena.get("_velocidade"))
	cena.call("_atualizar_voo", 1.0, false, true, false, 0.0, 0.0)
	_verificar(float(cena.get("_velocidade")) < velocidade_antes,
		"S freia a nave")

	cena.call("_atualizar_voo", 0.5, true, false, true, 0.0, 0.0)
	_verificar(bool(cena.get("_em_boost")), "Shift liga o boost")
	cena.call("_atualizar_hud", 0.0)
	_verificar(rotulo_velocidade.text.contains("ligado"), "o HUD mostra o boost ligado")

	cena.call("_registrar_viagem")
	var salvo := SaveSystem.carregar()
	Nave.normalizar_personagem(salvo)
	_verificar(int(Nave.estado(salvo).get("viagens", 0)) == 1,
		"a cena registra a viagem ao voltar")
	_verificar(bool(cena.get("_viagem_registrada")), "a viagem é registrada uma única vez")

	cena.queue_free()
	await process_frame
	_limpar_save()


func _testar_mundo() -> void:
	var heroi := _personagem(true)
	SaveSystem.salvar(heroi)
	var cena: Node = load("res://scenes/Main.tscn").instantiate()
	root.add_child(cena)
	await process_frame
	await process_frame

	var dados_nave: Dictionary = cena.get("dados_nave") as Dictionary
	_verificar(not dados_nave.is_empty(), "o mundo carrega os dados da nave")
	var hud_reino: Label = cena.get("rotulo_reino_hud") as Label
	_verificar(hud_reino != null and hud_reino.text.contains("Nave (L)"),
		"o HUD do reino mostra a nave para o Deus")
	_verificar(bool(cena.call("_preparar_lancamento_nave")),
		"o Deus prepara o lançamento da nave")
	var salvo := SaveSystem.carregar()
	Nave.normalizar_personagem(salvo)
	_verificar(Nave.disponivel(salvo), "o save continua com o Deus após preparar o voo")

	# Não-Deus: a tecla L mostra o aviso e não troca de cena.
	cena.set("personagem", _personagem(false))
	var preparou: bool = bool(cena.call("_preparar_lancamento_nave"))
	_verificar(not preparou, "não-Deus não prepara o lançamento")
	var mensagem: Label = cena.get("rotulo_mensagem_farm") as Label
	_verificar(mensagem != null and mensagem.text.contains("Ascensão"),
		"o mundo avisa que falta a Ascensão")
	cena.call("_unhandled_input", _tecla(KEY_L))
	await process_frame
	_verificar(mensagem != null and mensagem.text.contains("Ascensão"),
		"a tecla L mantém o aviso para não-Deus")
	_verificar(cena.is_inside_tree(), "o mundo não troca de cena para não-Deus")

	cena.queue_free()
	await process_frame
	_limpar_save()


func _tecla(codigo: Key) -> InputEventKey:
	var evento := InputEventKey.new()
	evento.keycode = codigo
	evento.pressed = true
	return evento


func _limpar_save() -> void:
	var caminho := "user://personagem.json"
	if FileAccess.file_exists(caminho):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(caminho))
