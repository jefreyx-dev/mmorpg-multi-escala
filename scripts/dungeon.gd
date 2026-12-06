extends Node3D

# Primeira masmorra de demonstração, montada com malhas e colisões por código.
const Cfg = preload("res://data/game_config.gd")
const JogadorScript = preload("res://scripts/player.gd")
const CameraScript = preload("res://scripts/camera_rig.gd")
const Progressao = preload("res://scripts/character_progression.gd")
const SistemaInventario = preload("res://scripts/inventory_system.gd")
const SistemaRacas = preload("res://scripts/raca_system.gd")
const SaveSystem = preload("res://scripts/save_system.gd")
const MasmorraInfinita = preload("res://scripts/infinite_dungeon.gd")
const CombateModo = preload("res://scripts/combat_mode_system.gd")
const CENA_MUNDO := "res://scenes/Main.tscn"
const CENA_COMBATE := "res://scenes/Combat.tscn"
const CENA_MASMORRA_INFINITA := "res://scenes/InfiniteDungeon.tscn"
const ID_GUARDIAO := "cripta_guardiao_derrotado"
const ID_BAU := "cripta_bau_aberto"
const ID_SAQUE_BAU := "cripta_fragmento_reivindicado"
const ID_POCAO_BAU := "cripta_pocao_reivindicada"
const ITEM_BAU := "fragmento_cripta"
const ITEM_POCAO := "pocao_menor"

var personagem: Dictionary = {}
var jogador: CharacterBody3D
var perto_guardiao := false
var perto_bau := false
var perto_portal := false
var perto_portal_infinito := false
var guardiao_derrotado := false
var bau_aberto := false
var encontro_ativo := false

var area_guardiao: Area3D
var area_bau: Area3D
var area_portal: Area3D
var area_portal_infinito: Area3D
var guardiao_visual: Node3D
var bau_tampa: MeshInstance3D
var texto_interacao: Label


func _ready() -> void:
	personagem = SaveSystem.carregar()
	if personagem.is_empty():
		push_error("A masmorra precisa de um personagem salvo.")
		call_deferred("_voltar_ao_mundo")
		return

	var progresso: Dictionary = personagem.get("progresso_masmorra", {})
	guardiao_derrotado = bool(progresso.get(ID_GUARDIAO, false))
	bau_aberto = bool(progresso.get(ID_BAU, false))
	# Migra saves em que o baú foi aberto antes de conceder este saque.
	if bau_aberto:
		var catalogo := SistemaInventario.carregar_catalogo()
		var alterou_saque := false
		if not bool(progresso.get(ID_SAQUE_BAU, false)):
			if SistemaInventario.adicionar_item(personagem, ITEM_BAU, 1, catalogo):
				progresso[ID_SAQUE_BAU] = true
				alterou_saque = true
		if not bool(progresso.get(ID_POCAO_BAU, false)):
			if SistemaInventario.adicionar_item(personagem, ITEM_POCAO, 1, catalogo):
				progresso[ID_POCAO_BAU] = true
				alterou_saque = true
		if alterou_saque:
			personagem["progresso_masmorra"] = progresso
			SaveSystem.salvar(personagem)
	_criar_ambiente()
	_criar_masmorra()
	jogador = _criar_jogador()
	_restaurar_posicao()
	_criar_camera()
	_criar_interacoes()
	_criar_hud()
	_atualizar_aparencia_objetivos()
	_atualizar_instrucoes()


func _exit_tree() -> void:
	_guardar_posicao()
	if not personagem.is_empty():
		SaveSystem.salvar(personagem)


func _criar_ambiente() -> void:
	var ambiente := Environment.new()
	ambiente.background_mode = Environment.BG_COLOR
	ambiente.background_color = Color("171d2a")
	ambiente.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambiente.ambient_light_color = Color("c7c0a7")
	ambiente.ambient_light_energy = 0.28
	var mundo := WorldEnvironment.new()
	mundo.environment = ambiente
	add_child(mundo)

	var luz := DirectionalLight3D.new()
	luz.rotation_degrees = Vector3(-48.0, -25.0, 0.0)
	luz.light_color = Color("c6b895")
	luz.light_energy = 0.35
	luz.shadow_enabled = true
	add_child(luz)


func _criar_masmorra() -> void:
	# Piso contínuo: entrada, corredor estreito e sala final.
	var piso := StaticBody3D.new()
	piso.collision_layer = Cfg.CAMADA_CHAO
	piso.collision_mask = 0
	piso.position = Vector3(0.0, -0.2, -7.0)
	add_child(piso)
	var piso_malha := MeshInstance3D.new()
	var piso_caixa := BoxMesh.new()
	piso_caixa.size = Vector3(16.0, 0.4, 44.0)
	piso_malha.mesh = piso_caixa
	piso_malha.material_override = _material(Color("4c4a48"))
	piso.add_child(piso_malha)
	var piso_colisao := CollisionShape3D.new()
	var piso_forma := BoxShape3D.new()
	piso_forma.size = piso_caixa.size
	piso_colisao.shape = piso_forma
	piso.add_child(piso_colisao)

	# Paredes fazem uma entrada larga, corredor e câmara do guardião.
	_criar_parede(Vector3(-6.0, 2.5, 8.5), Vector3(0.5, 5.0, 7.0))
	_criar_parede(Vector3(6.0, 2.5, 8.5), Vector3(0.5, 5.0, 7.0))
	_criar_parede(Vector3(-4.0, 2.5, -3.5), Vector3(0.5, 5.0, 18.0))
	_criar_parede(Vector3(4.0, 2.5, -3.5), Vector3(0.5, 5.0, 18.0))
	_criar_parede(Vector3(-8.0, 2.5, -21.0), Vector3(0.5, 5.0, 16.0))
	_criar_parede(Vector3(8.0, 2.5, -21.0), Vector3(0.5, 5.0, 16.0))
	_criar_parede(Vector3(0.0, 2.5, -29.0), Vector3(16.0, 5.0, 0.5))

	# Colunas e tochas dão escala e pontos de orientação sem usar assets externos.
	for z in [10.0, 4.0, -2.0, -8.0, -15.0, -27.0]:
		var margem := 5.0 if z > -12.0 else 7.0
		_criar_coluna(Vector3(-margem, 0.0, z))
		_criar_coluna(Vector3(margem, 0.0, z))
	for z in [6.0, 0.0, -6.0, -17.0, -25.0]:
		_criar_tocha(Vector3(-3.35, 1.7, z))
		_criar_tocha(Vector3(3.35, 1.7, z))

	_criar_portal_visual()
	_criar_portal_infinito_visual()
	guardiao_visual = _criar_guardiao_visual()
	guardiao_visual.position = Vector3(0.0, 0.0, -8.0)
	guardiao_visual.scale = Vector3.ONE * 1.7
	add_child(guardiao_visual)
	_criar_bau_visual()


func _criar_parede(posicao: Vector3, tamanho: Vector3) -> void:
	var parede := StaticBody3D.new()
	parede.collision_layer = Cfg.CAMADA_OBSTACULOS
	parede.collision_mask = 0
	parede.position = posicao
	add_child(parede)
	var malha := MeshInstance3D.new()
	var caixa := BoxMesh.new()
	caixa.size = tamanho
	malha.mesh = caixa
	malha.material_override = _material(Color("68645d"))
	parede.add_child(malha)
	var colisao := CollisionShape3D.new()
	var forma := BoxShape3D.new()
	forma.size = tamanho
	colisao.shape = forma
	parede.add_child(colisao)


func _criar_coluna(posicao: Vector3) -> void:
	var corpo := MeshInstance3D.new()
	var malha := CylinderMesh.new()
	malha.top_radius = 0.48
	malha.bottom_radius = 0.62
	malha.height = 4.2
	malha.radial_segments = 6
	malha.rings = 1
	corpo.mesh = malha
	corpo.material_override = _material(Color("777168"))
	corpo.position = posicao + Vector3(0.0, 2.1, 0.0)
	add_child(corpo)


func _criar_tocha(posicao: Vector3) -> void:
	var suporte := MeshInstance3D.new()
	var haste := CylinderMesh.new()
	haste.top_radius = 0.08
	haste.bottom_radius = 0.13
	haste.height = 0.9
	haste.radial_segments = 5
	suporte.mesh = haste
	suporte.material_override = _material(Color("49382d"))
	suporte.position = posicao - Vector3(0.0, 0.4, 0.0)
	add_child(suporte)
	var chama := MeshInstance3D.new()
	var esfera := SphereMesh.new()
	esfera.radius = 0.18
	esfera.height = 0.36
	esfera.radial_segments = 6
	esfera.rings = 3
	chama.mesh = esfera
	chama.material_override = _material(Color("ffad45"))
	chama.position = posicao + Vector3(0.0, 0.25, 0.0)
	add_child(chama)
	var luz := OmniLight3D.new()
	luz.light_color = Color("ff9b45")
	luz.light_energy = 1.3
	luz.omni_range = 6.0
	luz.position = posicao + Vector3(0.0, 0.25, 0.0)
	add_child(luz)


func _criar_portal_visual() -> void:
	var cor := _material(Color("37b9b5"))
	var pilar_1 := MeshInstance3D.new()
	var caixa_1 := BoxMesh.new()
	caixa_1.size = Vector3(0.35, 2.5, 0.45)
	pilar_1.mesh = caixa_1
	pilar_1.material_override = cor
	pilar_1.position = Vector3(-1.25, 1.25, 11.3)
	add_child(pilar_1)
	var pilar_2 := MeshInstance3D.new()
	var caixa_2 := BoxMesh.new()
	caixa_2.size = caixa_1.size
	pilar_2.mesh = caixa_2
	pilar_2.material_override = cor
	pilar_2.position = Vector3(1.25, 1.25, 11.3)
	add_child(pilar_2)
	var topo := MeshInstance3D.new()
	var caixa_topo := BoxMesh.new()
	caixa_topo.size = Vector3(2.8, 0.35, 0.45)
	topo.mesh = caixa_topo
	topo.material_override = cor
	topo.position = Vector3(0.0, 2.5, 11.3)
	add_child(topo)


func _criar_guardiao_visual() -> Node3D:
	# Guardião low-poly (Marco 18): blocos de pedra no lugar da cápsula.
	var guardiao := Node3D.new()
	var corpo := MeshInstance3D.new()
	var caixa_corpo := BoxMesh.new()
	caixa_corpo.size = Vector3(1.35, 2.05, 1.05)
	corpo.mesh = caixa_corpo
	corpo.material_override = _material(Color("654b55"))
	corpo.position.y = 1.35
	guardiao.add_child(corpo)

	var ombros := MeshInstance3D.new()
	var caixa_ombros := BoxMesh.new()
	caixa_ombros.size = Vector3(1.75, 0.45, 1.15)
	ombros.mesh = caixa_ombros
	ombros.material_override = _material(Color("5a4450"))
	ombros.position.y = 2.20
	guardiao.add_child(ombros)

	var cabeca := MeshInstance3D.new()
	var pedra := SphereMesh.new()
	pedra.radius = 0.72
	pedra.height = 1.3
	pedra.radial_segments = 7
	pedra.rings = 4
	cabeca.mesh = pedra
	cabeca.material_override = _material(Color("80715f"))
	cabeca.position.y = 2.85
	guardiao.add_child(cabeca)
	var letreiro := Label3D.new()
	letreiro.text = "GUARDIÃO DA CRIPTA"
	letreiro.font_size = 32
	letreiro.position.y = 4.0
	guardiao.add_child(letreiro)
	return guardiao


func _criar_bau_visual() -> void:
	var bau := Node3D.new()
	bau.position = Vector3(0.0, 0.0, -23.5)
	add_child(bau)
	var base := MeshInstance3D.new()
	var caixa := BoxMesh.new()
	caixa.size = Vector3(1.5, 0.75, 1.0)
	base.mesh = caixa
	base.material_override = _material(Color("74522c"))
	base.position.y = 0.4
	bau.add_child(base)
	bau_tampa = MeshInstance3D.new()
	var tampa := BoxMesh.new()
	tampa.size = Vector3(1.55, 0.35, 1.05)
	bau_tampa.mesh = tampa
	bau_tampa.material_override = _material(Color("c79b45"))
	bau_tampa.position = Vector3(0.0, 0.9, -0.05)
	bau.add_child(bau_tampa)


func _criar_jogador() -> CharacterBody3D:
	var novo_jogador := JogadorScript.new() as CharacterBody3D
	novo_jogador.position = Vector3(0.0, 0.05, 8.0)
	novo_jogador.set("genero_visual", str(personagem.get("genero", "Masculino")))
	novo_jogador.set("multiplicador_velocidade", SistemaRacas.multiplicador_velocidade(str(personagem.get("raca_id", ""))))
	add_child(novo_jogador)
	return novo_jogador


func _criar_camera() -> void:
	var rig := CameraScript.new() as Node3D
	rig.set("alvo", jogador)
	add_child(rig)


func _criar_interacoes() -> void:
	area_guardiao = _criar_area(Vector3(0.0, 0.0, -8.0), 2.2)
	area_guardiao.body_entered.connect(_ao_entrar_area_guardiao)
	area_guardiao.body_exited.connect(_ao_sair_area_guardiao)
	area_bau = _criar_area(Vector3(0.0, 0.0, -23.5), 2.0)
	area_bau.body_entered.connect(_ao_entrar_area_bau)
	area_bau.body_exited.connect(_ao_sair_area_bau)
	area_portal = _criar_area(Vector3(0.0, 0.0, 11.4), 1.4)
	area_portal.body_entered.connect(_ao_entrar_area_portal)
	area_portal.body_exited.connect(_ao_sair_area_portal)
	# Segundo portal, na mesma entrada: leva à Masmorra Infinita.
	area_portal_infinito = _criar_area(Vector3(3.8, 0.0, 11.4), 1.4)
	area_portal_infinito.body_entered.connect(_ao_entrar_area_portal_infinito)
	area_portal_infinito.body_exited.connect(_ao_sair_area_portal_infinito)


func _criar_area(posicao: Vector3, raio: float) -> Area3D:
	var area := Area3D.new()
	area.position = posicao
	area.collision_layer = 0
	area.collision_mask = Cfg.CAMADA_JOGADOR
	add_child(area)
	var colisao := CollisionShape3D.new()
	var esfera := SphereShape3D.new()
	esfera.radius = raio
	colisao.shape = esfera
	area.add_child(colisao)
	return area


func _criar_hud() -> void:
	var camada := CanvasLayer.new()
	add_child(camada)
	var fundo := PanelContainer.new()
	fundo.position = Vector2(14.0, 14.0)
	fundo.custom_minimum_size = Vector2(440.0, 72.0)
	camada.add_child(fundo)
	texto_interacao = Label.new()
	texto_interacao.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fundo.add_child(texto_interacao)
	var instrucoes := Label.new()
	instrucoes.text = "Clique no chão para andar  |  E: interagir  |  Roda do mouse: zoom"
	instrucoes.position = Vector2(14.0, 96.0)
	instrucoes.add_theme_color_override("font_outline_color", Color.BLACK)
	instrucoes.add_theme_constant_override("outline_size", 5)
	camada.add_child(instrucoes)


func _atualizar_instrucoes() -> void:
	if perto_guardiao and not guardiao_derrotado:
		texto_interacao.text = "Guardião da Cripta bloqueia o corredor. Pressione E para iniciar o combate."
	elif perto_bau and guardiao_derrotado and not bau_aberto:
		texto_interacao.text = "O baú da cripta está ao alcance. Pressione E para abrir."
	elif perto_portal_infinito:
		texto_interacao.text = "Portal da Masmorra Infinita. Pressione E para descer ao andar %d." % MasmorraInfinita.garantir_estado(personagem).get("andar_atual", 1)
	elif perto_portal:
		texto_interacao.text = "Portal de saída. Pressione E para voltar ao mundo."
	elif guardiao_derrotado and bau_aberto:
		texto_interacao.text = "Masmorra concluída. Volte ao portal na entrada para sair."
	else:
		texto_interacao.text = "Explore a cripta, derrote o Guardião e abra o baú."


func _ao_entrar_area_guardiao(corpo: Node3D) -> void:
	if corpo == jogador:
		perto_guardiao = true
		_atualizar_instrucoes()


func _ao_sair_area_guardiao(corpo: Node3D) -> void:
	if corpo == jogador:
		perto_guardiao = false
		_atualizar_instrucoes()


func _ao_entrar_area_bau(corpo: Node3D) -> void:
	if corpo == jogador:
		perto_bau = true
		_atualizar_instrucoes()


func _ao_sair_area_bau(corpo: Node3D) -> void:
	if corpo == jogador:
		perto_bau = false
		_atualizar_instrucoes()


func _ao_entrar_area_portal_infinito(corpo: Node3D) -> void:
	if corpo == jogador:
		perto_portal_infinito = true
		_atualizar_instrucoes()


func _ao_sair_area_portal_infinito(corpo: Node3D) -> void:
	if corpo == jogador:
		perto_portal_infinito = false
		_atualizar_instrucoes()


func _ao_entrar_area_portal(corpo: Node3D) -> void:
	if corpo == jogador:
		perto_portal = true
		_atualizar_instrucoes()


func _ao_sair_area_portal(corpo: Node3D) -> void:
	if corpo == jogador:
		perto_portal = false
		_atualizar_instrucoes()


func _unhandled_input(event: InputEvent) -> void:
	var tecla := event as InputEventKey
	if tecla == null or not tecla.pressed or tecla.echo or tecla.keycode != KEY_E:
		return
	get_viewport().set_input_as_handled()
	if perto_guardiao and not guardiao_derrotado and not encontro_ativo:
		call_deferred("_iniciar_combate_do_guardiao")
	elif perto_bau and guardiao_derrotado and not bau_aberto:
		_abrir_bau()
	elif perto_portal_infinito:
		call_deferred("_entrar_masmorra_infinita")
	elif perto_portal:
		call_deferred("_voltar_ao_mundo")


func _iniciar_combate_do_guardiao() -> void:
	if not is_inside_tree() or encontro_ativo or guardiao_derrotado:
		return
	# Marco 47: dentro da masmorra o combate é sempre tático, por turnos.
	# O mundo aberto é que usa o hack-and-slash; esta cena não muda de modo.
	if not CombateModo.deve_abrir_cena_turnos("masmorra"):
		return
	_guardar_posicao()
	SaveSystem.salvar(personagem)
	get_tree().set_meta("config_encontro", {
		"id": ID_GUARDIAO,
		"mob_id": "guardiao_cripta",
		"cor": "654b55",
		"visual": "golem",
		"nome": "Guardião da Cripta",
		"vida": 150,
		"dano": 28,
		"recompensa_xp": 200,
		"escala": 2.2,
		"cena_retorno": "res://scenes/Dungeon.tscn"
	})
	encontro_ativo = true
	get_tree().change_scene_to_file(CENA_COMBATE)


func _abrir_bau() -> void:
	if bau_aberto or not guardiao_derrotado:
		return
	var catalogo := SistemaInventario.carregar_catalogo()
	if not SistemaInventario.adicionar_item(personagem, ITEM_BAU, 1, catalogo):
		texto_interacao.text = "O item do baú não está definido em data/itens.json."
		return
	if not SistemaInventario.adicionar_item(personagem, ITEM_POCAO, 1, catalogo):
		SistemaInventario.remover_item(personagem, ITEM_BAU, 1)
		texto_interacao.text = "A poção do baú não está definida em data/itens.json."
		return
	bau_aberto = true
	var progresso: Dictionary = personagem.get("progresso_masmorra", {}).duplicate(true)
	progresso[ID_BAU] = true
	progresso[ID_SAQUE_BAU] = true
	progresso[ID_POCAO_BAU] = true
	personagem["progresso_masmorra"] = progresso
	Progressao.conceder_xp(personagem, 250)
	bau_tampa.rotation.x = deg_to_rad(-45.0)
	SaveSystem.salvar(personagem)
	texto_interacao.text = "Baú aberto! Recebeu 250 XP, 1 Fragmento da Cripta e 1 Poção de Vida Menor."
	_atualizar_aparencia_objetivos()


func _atualizar_aparencia_objetivos() -> void:
	if is_instance_valid(guardiao_visual):
		guardiao_visual.visible = not guardiao_derrotado
	if is_instance_valid(area_guardiao):
		area_guardiao.monitoring = not guardiao_derrotado
	if is_instance_valid(bau_tampa) and bau_aberto:
		bau_tampa.rotation.x = deg_to_rad(-45.0)


func _restaurar_posicao() -> void:
	var posicao: Dictionary = personagem.get("posicao_masmorra", {})
	if not posicao.is_empty():
		jogador.position = Vector3(
			float(posicao.get("x", 0.0)),
			float(posicao.get("y", 0.05)),
			float(posicao.get("z", 8.0))
		)


func _guardar_posicao() -> void:
	if not is_instance_valid(jogador) or not jogador.is_inside_tree():
		return
	var posicao := jogador.position
	personagem["posicao_masmorra"] = {"x": posicao.x, "y": posicao.y, "z": posicao.z}


# Entrada da Masmorra Infinita: o andar é o salvo (1 na primeira vez).
# O guardião e o baú da cripta não são exigidos para entrar — a masmorra
# infinita é um desafio à parte, não a recompensa da cripta.
func _entrar_masmorra_infinita() -> void:
	if not is_inside_tree():
		return
	var andar := MasmorraInfinita.entrar(personagem)
	_guardar_posicao()
	SaveSystem.salvar(personagem)
	get_tree().set_meta("andar_masmorra_infinita", andar)
	get_tree().change_scene_to_file(CENA_MASMORRA_INFINITA)


func _criar_portal_infinito_visual() -> void:
	# Portal roxo, ao lado do portal de saída (teal), na entrada.
	var cor := _material(Color("9b59d0"))
	for x in [2.55, 5.05]:
		var pilar := MeshInstance3D.new()
		var caixa := BoxMesh.new()
		caixa.size = Vector3(0.35, 2.5, 0.45)
		pilar.mesh = caixa
		pilar.material_override = cor
		pilar.position = Vector3(x, 1.25, 11.3)
		add_child(pilar)
	var topo := MeshInstance3D.new()
	var caixa_topo := BoxMesh.new()
	caixa_topo.size = Vector3(2.8, 0.35, 0.45)
	topo.mesh = caixa_topo
	topo.material_override = cor
	topo.position = Vector3(3.8, 2.5, 11.3)
	add_child(topo)
	var letreiro := Label3D.new()
	letreiro.text = "MASMORRA INFINITA"
	letreiro.font_size = 28
	letreiro.position = Vector3(3.8, 3.1, 11.3)
	add_child(letreiro)


func _voltar_ao_mundo() -> void:
	if not is_inside_tree():
		return
	_guardar_posicao()
	SaveSystem.salvar(personagem)
	get_tree().change_scene_to_file(CENA_MUNDO)


func _material(cor: Color) -> ShaderMaterial:
	# Marco 18: toda a cena usa o cel-shading com contorno.
	return Cfg.criar_material(cor)
