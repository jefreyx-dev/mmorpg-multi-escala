# Cena de um andar da Masmorra Infinita (Diablo 1: descer sem fim).
# Constrói o andar gerado por infinite_dungeon.gd — salas ligadas por
# corredores, monstros, baú no fim e escada para descer — com o mesmo
# estilo low-poly de dungeon.gd (BoxMesh, tochas, colunas, E para
# interagir, Combat.tscn via meta config_encontro).
#
# Decisão de arquitetura: cena e script NOVOS (InfiniteDungeon.tscn +
# este arquivo), em vez de estender dungeon.gd. A cripta fixa continua
# intacta em Dungeon.tscn/dungeon.gd — só ganhou um segundo portal, que
# é a entrada desta masmorra. Nada da cripta foi removido ou alterado
# no comportamento: guardião, baú e portal de saída continuam iguais.
extends Node3D

const Cfg = preload("res://data/game_config.gd")
const JogadorScript = preload("res://scripts/player.gd")
const CameraScript = preload("res://scripts/camera_rig.gd")
const Progressao = preload("res://scripts/character_progression.gd")
const SistemaInventario = preload("res://scripts/inventory_system.gd")
const SistemaRacas = preload("res://scripts/raca_system.gd")
const SaveSystem = preload("res://scripts/save_system.gd")
const LogSystem = preload("res://scripts/log_system.gd")
const MasmorraInfinita = preload("res://scripts/infinite_dungeon.gd")
const WorldMob = preload("res://scripts/world_mob.gd")
const CENA_MUNDO := "res://scenes/Main.tscn"
const CENA_COMBATE := "res://scenes/Combat.tscn"
const CENA_MASMORRA_INFINITA := "res://scenes/InfiniteDungeon.tscn"

var personagem: Dictionary = {}
var andar_atual := 1
var andar_dados: Dictionary = {}
var jogador: CharacterBody3D
var encontro_ativo := false
var bau_aberto := false

# Interação: um Area3D por monstro, um para o baú, um para a escada e um
# para o portal de saída. O dicionário guarda qual monstro cada área é.
var areas_monstros: Dictionary = {}
var area_bau: Area3D
var area_escada: Area3D
var area_saida: Area3D
var perto_monstro := -1
var perto_bau := false
var perto_escada := false
var perto_saida := false
var bau_visual: Node3D
var bau_tampa: MeshInstance3D
var escada_visual: Node3D
var texto_interacao: Label
var texto_andar: Label
var texto_restantes: Label
var texto_aviso_chefe: Label


func _ready() -> void:
	personagem = SaveSystem.carregar()
	if personagem.is_empty():
		push_error("A masmorra infinita precisa de um personagem salvo.")
		call_deferred("_voltar_ao_mundo")
		return
	# O andar pode vir da meta da árvore (entrada pela cripta) ou do save.
	if get_tree().has_meta("andar_masmorra_infinita"):
		var pedido: Variant = get_tree().get_meta("andar_masmorra_infinita")
		get_tree().remove_meta("andar_masmorra_infinita")
		andar_atual = MasmorraInfinita.entrar(personagem, maxi(1, int(pedido)))
	else:
		andar_atual = MasmorraInfinita.entrar(personagem)
	var estado: Dictionary = MasmorraInfinita.garantir_estado(personagem)
	var progresso: Dictionary = personagem.get("progresso_masmorra", {})
	bau_aberto = bool(progresso.get(MasmorraInfinita.id_bau(andar_atual), false))
	andar_dados = MasmorraInfinita.gerar_andar(
		int(estado.get("seed_base", 0)), andar_atual, int(personagem.get("nivel", 1)))
	SaveSystem.salvar(personagem)
	_criar_ambiente()
	_criar_andar()
	jogador = _criar_jogador()
	_criar_camera()
	_criar_interacoes()
	_criar_hud()
	_atualizar_aparencia_objetivos()
	_atualizar_instrucoes()
	# Por último, para a mensagem de saque não ser apagada por
	# _atualizar_instrucoes().
	_conceder_saques_pendentes()


func _exit_tree() -> void:
	if not personagem.is_empty():
		SaveSystem.salvar(personagem)


func _criar_ambiente() -> void:
	var ambiente := Environment.new()
	ambiente.background_mode = Environment.BG_COLOR
	# Mais escuro e mais vermelho que a cripta: quanto mais fundo, mais
	# fundo. O tom escurece com o andar, até o limite do preto-azulado.
	var escuridao := minf(0.10 + 0.01 * float(andar_atual), 0.22)
	ambiente.background_color = Color(0.05 + escuridao, 0.06 + escuridao * 0.6, 0.10 + escuridao)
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


# Piso e paredes de cada sala, piso dos corredores, colunas e tochas.
func _criar_andar() -> void:
	var salas: Array = andar_dados.get("salas", [])
	var corredores: Array = andar_dados.get("corredores", [])
	for sala in salas:
		_criar_sala(sala, salas, corredores)
	for corredor in corredores:
		_criar_corredor(corredor)
	# Tochas nas salas e no meio dos corredores, para orientação.
	for sala in salas:
		var centro: Array = sala.get("centro", [0.0, 0.0])
		var tamanho: Array = sala.get("tamanho", [12.0, 12.0])
		_criar_tocha(Vector3(float(centro[0]) - float(tamanho[0]) * 0.5 + 1.0, 1.7, float(centro[1]) - float(tamanho[1]) * 0.5 + 1.0))
		_criar_tocha(Vector3(float(centro[0]) + float(tamanho[0]) * 0.5 - 1.0, 1.7, float(centro[1]) + float(tamanho[1]) * 0.5 - 1.0))
	_criar_escada_visual()
	bau_visual = _criar_bau_visual()
	_criar_monstros()


func _criar_sala(sala: Dictionary, salas: Array, corredores: Array) -> void:
	var centro: Array = sala.get("centro", [0.0, 0.0])
	var tamanho: Array = sala.get("tamanho", [12.0, 12.0])
	var cx := float(centro[0])
	var cz := float(centro[1])
	var lx := float(tamanho[0])
	var lz := float(tamanho[1])
	# Piso da sala (cor mais escura a cada 5 andares, como a descida).
	var tom := 0.30 - minf(0.02 * float(andar_atual / 5), 0.12)
	var piso := StaticBody3D.new()
	piso.collision_layer = Cfg.CAMADA_CHAO
	piso.collision_mask = 0
	piso.position = Vector3(cx, -0.2, cz)
	add_child(piso)
	var piso_malha := MeshInstance3D.new()
	var piso_caixa := BoxMesh.new()
	piso_caixa.size = Vector3(lx, 0.4, lz)
	piso_malha.mesh = piso_caixa
	piso_malha.material_override = _material(Color(tom, tom, tom + 0.02))
	piso.add_child(piso_malha)
	var piso_colisao := CollisionShape3D.new()
	var piso_forma := BoxShape3D.new()
	piso_forma.size = piso_caixa.size
	piso_colisao.shape = piso_forma
	piso.add_child(piso_colisao)
	# Paredes: cada lado deixa um vão de 3 m onde um corredor sai da
	# sala; nos outros lados a parede é inteira. Sem vão, o jogador
	# ficaria preso na sala; sem parede, a sala não teria limite.
	var id_sala := int(sala.get("id", 0))
	var lados := _lados_com_corredor(id_sala, corredores)
	# Norte (-z) e sul (+z): paredes ao longo de X.
	_criar_parede_lado(Vector3(cx, 2.5, cz - lz * 0.5), lx, lados["norte"])
	_criar_parede_lado(Vector3(cx, 2.5, cz + lz * 0.5), lx, lados["sul"])
	# Leste (+x) e oeste (-x): paredes ao longo de Z.
	_criar_parede_lado(Vector3(cx + lx * 0.5, 2.5, cz), lz, lados["leste"], true)
	_criar_parede_lado(Vector3(cx - lx * 0.5, 2.5, cz), lz, lados["oeste"], true)
	# Colunas nos cantos da sala.
	for canto_x in [-1.0, 1.0]:
		for canto_z in [-1.0, 1.0]:
			_criar_coluna(Vector3(cx + canto_x * (lx * 0.5 - 1.0), 0.0, cz + canto_z * (lz * 0.5 - 1.0)))


# Para cada lado da sala, diz se há corredor saindo por ali. O lado é o
# do TRECHO encostado na sala: o primeiro trecho (origem -> cotovelo) é
# horizontal e sai da sala "de"; o último trecho (cotovelo -> destino)
# é vertical e entra na sala "para". Usar o delta total errava o lado
# da sala de destino quando o corredor era mais largo que comprido.
func _lados_com_corredor(id_sala: int, corredores: Array) -> Dictionary:
	var lados := {"norte": false, "sul": false, "leste": false, "oeste": false}
	for corredor in corredores:
		var de := int(corredor.get("de", -1))
		var para := int(corredor.get("para", -1))
		var pontos: Array = corredor.get("pontos", [])
		if pontos.size() < 3:
			continue
		var dx := 0.0
		var dz := 0.0
		if de == id_sala:
			var origem: Array = pontos[0]
			var meio: Array = pontos[1]
			dx = float(meio[0]) - float(origem[0])
			dz = float(meio[1]) - float(origem[1])
		elif para == id_sala:
			var meio: Array = pontos[1]
			var destino: Array = pontos[2]
			dx = float(destino[0]) - float(meio[0])
			dz = float(destino[1]) - float(meio[1])
		else:
			continue
		if absf(dx) >= absf(dz):
			if dx != 0.0:
				lados["leste" if dx > 0.0 else "oeste"] = true
		else:
			if dz != 0.0:
				lados["sul" if dz > 0.0 else "norte"] = true
	return lados


# Uma parede inteira, ou duas metades com um vão de 3 m no meio.
func _criar_parede_lado(posicao: Vector3, comprimento: float, com_vao: bool, vertical: bool = false) -> void:
	if not com_vao:
		var tamanho := Vector3(0.5, 5.0, comprimento) if vertical else Vector3(comprimento, 5.0, 0.5)
		_criar_parede(posicao, tamanho)
		return
	var metade := (comprimento - 3.0) * 0.5
	if metade <= 0.5:
		return
	var deslocamento := comprimento * 0.5 - metade * 0.5
	for sinal in [-1.0, 1.0]:
		var desvio := Vector3(0.0, 0.0, sinal * deslocamento) if vertical else Vector3(sinal * deslocamento, 0.0, 0.0)
		var tamanho := Vector3(0.5, 5.0, metade) if vertical else Vector3(metade, 5.0, 0.5)
		_criar_parede(posicao + desvio, tamanho)


func _criar_corredor(corredor: Dictionary) -> void:
	var pontos: Array = corredor.get("pontos", [])
	if pontos.size() < 3:
		return
	# O corredor em L tem dois trechos retos: origem -> cotovelo e
	# cotovelo -> destino. Cada trecho ganha um piso de 3 m de largura.
	_criar_trecho_corredor(pontos[0], pontos[1])
	_criar_trecho_corredor(pontos[1], pontos[2])


func _criar_trecho_corredor(inicio: Array, fim: Array) -> void:
	var x0 := float(inicio[0])
	var z0 := float(inicio[1])
	var x1 := float(fim[0])
	var z1 := float(fim[1])
	var comprimento := Vector2(x1 - x0, z1 - z0).length()
	if comprimento < 0.5:
		return
	var piso := StaticBody3D.new()
	piso.collision_layer = Cfg.CAMADA_CHAO
	piso.collision_mask = 0
	piso.position = Vector3((x0 + x1) * 0.5, -0.2, (z0 + z1) * 0.5)
	add_child(piso)
	var malha := MeshInstance3D.new()
	var caixa := BoxMesh.new()
	if absf(x1 - x0) >= absf(z1 - z0):
		caixa.size = Vector3(comprimento + 3.0, 0.4, 3.0)
	else:
		caixa.size = Vector3(3.0, 0.4, comprimento + 3.0)
	malha.mesh = caixa
	malha.material_override = _material(Color("3a3835"))
	piso.add_child(malha)
	var colisao := CollisionShape3D.new()
	var forma := BoxShape3D.new()
	forma.size = caixa.size
	colisao.shape = forma
	piso.add_child(colisao)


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


func _criar_escada_visual() -> void:
	var salas: Array = andar_dados.get("salas", [])
	var ultima: Dictionary = salas[salas.size() - 1] if not salas.is_empty() else {}
	var saida: Array = andar_dados.get("saida", [0.0, 0.0])
	var tamanho: Array = ultima.get("tamanho", [12.0, 12.0])
	# A escada fica no canto noroeste da sala final; o baú fica no meio
	# da borda sul — os dois nunca se sobrepõem.
	var pos_escada := Vector3(
		float(saida[0]) - float(tamanho[0]) * 0.5 + 2.0, 0.0,
		float(saida[1]) - float(tamanho[1]) * 0.5 + 2.0)
	escada_visual = Node3D.new()
	escada_visual.position = pos_escada
	add_child(escada_visual)
	for i in 5:
		var degrau := MeshInstance3D.new()
		var caixa := BoxMesh.new()
		caixa.size = Vector3(3.0, 0.35, 0.7)
		degrau.mesh = caixa
		degrau.material_override = _material(Color("4c4a48"))
		degrau.position = Vector3(0.0, -0.35 * float(i + 1) + 0.9, 0.8 + 0.7 * float(i))
		escada_visual.add_child(degrau)
	var letreiro := Label3D.new()
	letreiro.text = "ESCADA — ANDAR %d" % (andar_atual + 1)
	letreiro.font_size = 32
	letreiro.position = Vector3(0.0, 3.2, 0.0)
	escada_visual.add_child(letreiro)
	# Portal de saída ao mundo, na sala de entrada (como na cripta).
	_criar_portal_saida()


func _criar_portal_saida() -> void:
	var entrada: Array = andar_dados.get("entrada", [0.0, 0.0])
	var cor := _material(Color("37b9b5"))
	for x in [-1.25, 1.25]:
		var pilar := MeshInstance3D.new()
		var caixa := BoxMesh.new()
		caixa.size = Vector3(0.35, 2.5, 0.45)
		pilar.mesh = caixa
		pilar.material_override = cor
		pilar.position = Vector3(float(entrada[0]) + x, 1.25, float(entrada[1]) - 5.0)
		add_child(pilar)
	var topo := MeshInstance3D.new()
	var caixa_topo := BoxMesh.new()
	caixa_topo.size = Vector3(2.8, 0.35, 0.45)
	topo.mesh = caixa_topo
	topo.material_override = cor
	topo.position = Vector3(float(entrada[0]), 2.5, float(entrada[1]) - 5.0)
	add_child(topo)


func _criar_bau_visual() -> Node3D:
	var bau: Dictionary = andar_dados.get("bau", {})
	var posicao: Array = bau.get("posicao", [0.0, 0.0])
	var no := Node3D.new()
	no.position = Vector3(float(posicao[0]), 0.0, float(posicao[1]))
	add_child(no)
	var base := MeshInstance3D.new()
	var caixa := BoxMesh.new()
	caixa.size = Vector3(1.5, 0.75, 1.0)
	base.mesh = caixa
	base.material_override = _material(Color("74522c"))
	base.position.y = 0.4
	no.add_child(base)
	bau_tampa = MeshInstance3D.new()
	var tampa := BoxMesh.new()
	tampa.size = Vector3(1.55, 0.35, 1.05)
	bau_tampa.mesh = tampa
	bau_tampa.material_override = _material(Color("c79b45"))
	bau_tampa.position = Vector3(0.0, 0.9, -0.05)
	no.add_child(bau_tampa)
	return no


func _criar_monstros() -> void:
	var monstros: Array = andar_dados.get("monstros", [])
	var progresso: Dictionary = personagem.get("progresso_masmorra", {})
	for i in monstros.size():
		var mob: Dictionary = monstros[i]
		var id := str(mob.get("id_encontro", ""))
		var no := WorldMob.new() as StaticBody3D
		no.call("configurar", mob, id)
		var posicao: Array = mob.get("posicao", [0.0, 0.0])
		no.position = Vector3(float(posicao[0]), 0.0, float(posicao[1]))
		add_child(no)
		# Monstro já derrotado neste andar: some, como o guardião da
		# cripta depois de derrotado. O saque dele já foi entregue na
		# volta do combate (ver _conceder_saques_pendentes()).
		if bool(progresso.get(id, false)):
			no.call("definir_disponivel", false)


func _criar_jogador() -> CharacterBody3D:
	var novo_jogador := JogadorScript.new() as CharacterBody3D
	var entrada: Array = andar_dados.get("entrada", [0.0, 0.0])
	novo_jogador.position = Vector3(float(entrada[0]), 0.05, float(entrada[1]) + 2.0)
	novo_jogador.set("genero_visual", str(personagem.get("genero", "Masculino")))
	novo_jogador.set("multiplicador_velocidade", SistemaRacas.multiplicador_velocidade(str(personagem.get("raca_id", ""))))
	add_child(novo_jogador)
	return novo_jogador


func _criar_camera() -> void:
	var rig := CameraScript.new() as Node3D
	rig.set("alvo", jogador)
	add_child(rig)


func _criar_interacoes() -> void:
	var monstros: Array = andar_dados.get("monstros", [])
	var progresso: Dictionary = personagem.get("progresso_masmorra", {})
	for i in monstros.size():
		var mob: Dictionary = monstros[i]
		if bool(progresso.get(str(mob.get("id_encontro", "")), false)):
			continue
		var posicao: Array = mob.get("posicao", [0.0, 0.0])
		var area := _criar_area(Vector3(float(posicao[0]), 0.0, float(posicao[1])), 2.2)
		area.body_entered.connect(_ao_entrar_area_monstro.bind(i))
		area.body_exited.connect(_ao_sair_area_monstro.bind(i))
		areas_monstros[area] = i
	var bau: Dictionary = andar_dados.get("bau", {})
	var pos_bau: Array = bau.get("posicao", [0.0, 0.0])
	area_bau = _criar_area(Vector3(float(pos_bau[0]), 0.0, float(pos_bau[1])), 2.0)
	area_bau.body_entered.connect(_ao_entrar_area_bau)
	area_bau.body_exited.connect(_ao_sair_area_bau)
	var saida: Array = andar_dados.get("saida", [0.0, 0.0])
	var salas_finais: Array = andar_dados.get("salas", [])
	var ultima_sala: Dictionary = salas_finais[salas_finais.size() - 1] if not salas_finais.is_empty() else {}
	var tamanho_final: Array = ultima_sala.get("tamanho", [12.0, 12.0])
	var pos_escada := Vector3(
		float(saida[0]) - float(tamanho_final[0]) * 0.5 + 2.0, 0.0,
		float(saida[1]) - float(tamanho_final[1]) * 0.5 + 2.0)
	area_escada = _criar_area(pos_escada, 2.0)
	area_escada.body_entered.connect(_ao_entrar_area_escada)
	area_escada.body_exited.connect(_ao_sair_area_escada)
	var entrada: Array = andar_dados.get("entrada", [0.0, 0.0])
	area_saida = _criar_area(Vector3(float(entrada[0]), 0.0, float(entrada[1]) - 5.0), 1.6)
	area_saida.body_entered.connect(_ao_entrar_area_saida)
	area_saida.body_exited.connect(_ao_sair_area_saida)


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
	fundo.custom_minimum_size = Vector2(460.0, 96.0)
	camada.add_child(fundo)
	var coluna := VBoxContainer.new()
	fundo.add_child(coluna)
	texto_andar = Label.new()
	texto_andar.text = "Masmorra Infinita — Andar %d" % andar_atual
	texto_andar.add_theme_font_size_override("font_size", 20)
	coluna.add_child(texto_andar)
	texto_restantes = Label.new()
	coluna.add_child(texto_restantes)
	texto_interacao = Label.new()
	texto_interacao.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coluna.add_child(texto_interacao)
	texto_aviso_chefe = Label.new()
	if bool(andar_dados.get("chefe", false)):
		texto_aviso_chefe.text = "ATENCAO — ANDAR DE CHEFE: derrote o Chefe do Andar %d para limpar o andar!" % andar_atual
		texto_aviso_chefe.position = Vector2(14.0, 122.0)
		texto_aviso_chefe.add_theme_color_override("font_color", Color("ff8080"))
		texto_aviso_chefe.add_theme_color_override("font_outline_color", Color.BLACK)
		texto_aviso_chefe.add_theme_constant_override("outline_size", 5)
		camada.add_child(texto_aviso_chefe)
	var instrucoes := Label.new()
	instrucoes.text = "WASD/click: mover  |  E: interagir  |  Roda do mouse: zoom"
	instrucoes.position = Vector2(14.0, 148.0)
	instrucoes.add_theme_color_override("font_outline_color", Color.BLACK)
	instrucoes.add_theme_constant_override("outline_size", 5)
	camada.add_child(instrucoes)
	_atualizar_restantes()


func _monstros_restantes() -> int:
	var progresso: Dictionary = personagem.get("progresso_masmorra", {})
	var restantes := 0
	for mob in andar_dados.get("monstros", []):
		if not bool(progresso.get(str(mob.get("id_encontro", "")), false)):
			restantes += 1
	return restantes


func _atualizar_restantes() -> void:
	if texto_restantes != null:
		var total := int(andar_dados.get("monstros", []).size())
		texto_restantes.text = "Monstros restantes: %d / %d" % [_monstros_restantes(), total]


func _atualizar_instrucoes() -> void:
	_atualizar_restantes()
	if perto_monstro >= 0:
		var mob: Dictionary = andar_dados.get("monstros", [])[perto_monstro]
		texto_interacao.text = "%s (nível %d). Pressione E para iniciar o combate." % [
			str(mob.get("nome", "Monstro")), int(mob.get("nivel", 1))]
	elif perto_bau and not bau_aberto:
		texto_interacao.text = "O baú do andar está ao alcance. Pressione E para abrir."
	elif perto_escada:
		if bool(andar_dados.get("chefe", false)) and _monstros_restantes() > 0:
			texto_interacao.text = "Escada para o andar %d. O chefe ainda vive — descer agora deixa o saque dele para trás." % (andar_atual + 1)
		else:
			texto_interacao.text = "Escada para o andar %d. Pressione E para descer." % (andar_atual + 1)
	elif perto_saida:
		texto_interacao.text = "Portal de saída. Pressione E para voltar ao mundo (seu andar é guardado)."
	elif bau_aberto and _monstros_restantes() == 0:
		texto_interacao.text = "Andar limpo! Desça pela escada ou volte ao mundo pelo portal."
	else:
		texto_interacao.text = "Explore as salas, derrote os monstros e abra o baú do fim do andar."


func _ao_entrar_area_monstro(corpo: Node3D, indice: int) -> void:
	if corpo == jogador:
		perto_monstro = indice
		_atualizar_instrucoes()


func _ao_sair_area_monstro(corpo: Node3D, indice: int) -> void:
	if corpo == jogador and perto_monstro == indice:
		perto_monstro = -1
		_atualizar_instrucoes()


func _ao_entrar_area_bau(corpo: Node3D) -> void:
	if corpo == jogador:
		perto_bau = true
		_atualizar_instrucoes()


func _ao_sair_area_bau(corpo: Node3D) -> void:
	if corpo == jogador:
		perto_bau = false
		_atualizar_instrucoes()


func _ao_entrar_area_escada(corpo: Node3D) -> void:
	if corpo == jogador:
		perto_escada = true
		_atualizar_instrucoes()


func _ao_sair_area_escada(corpo: Node3D) -> void:
	if corpo == jogador:
		perto_escada = false
		_atualizar_instrucoes()


func _ao_entrar_area_saida(corpo: Node3D) -> void:
	if corpo == jogador:
		perto_saida = true
		_atualizar_instrucoes()


func _ao_sair_area_saida(corpo: Node3D) -> void:
	if corpo == jogador:
		perto_saida = false
		_atualizar_instrucoes()


func _unhandled_input(event: InputEvent) -> void:
	var tecla := event as InputEventKey
	if tecla == null or not tecla.pressed or tecla.echo or tecla.keycode != KEY_E:
		return
	get_viewport().set_input_as_handled()
	if perto_monstro >= 0 and not encontro_ativo:
		call_deferred("_iniciar_combate_monstro", perto_monstro)
	elif perto_bau and not bau_aberto:
		_abrir_bau()
	elif perto_escada:
		call_deferred("_descer_escada")
	elif perto_saida:
		call_deferred("_voltar_ao_mundo")


func _iniciar_combate_monstro(indice: int) -> void:
	if not is_inside_tree() or encontro_ativo:
		return
	var monstros: Array = andar_dados.get("monstros", [])
	if indice < 0 or indice >= monstros.size():
		return
	var mob: Dictionary = monstros[indice]
	var progresso: Dictionary = personagem.get("progresso_masmorra", {})
	if bool(progresso.get(str(mob.get("id_encontro", "")), false)):
		return
	SaveSystem.salvar(personagem)
	get_tree().set_meta("config_encontro", MasmorraInfinita.config_encontro(mob, andar_atual))
	encontro_ativo = true
	get_tree().change_scene_to_file(CENA_COMBATE)


# Saque dos monstros derrotados: combat.gd marca progresso_masmorra[id]
# = true na vitória, mas não entrega item. Ao voltar para o andar, esta
# função entrega o saque de cada monstro derrotado que ainda não foi
# pago (lista masmorra_infinita["saques_entregues"]). O sorteio usa a
# seed do id do encontro, então revisitar o andar não muda o saque nem
# paga duas vezes.
func _conceder_saques_pendentes() -> void:
	var progresso: Dictionary = personagem.get("progresso_masmorra", {})
	var estado: Dictionary = MasmorraInfinita.garantir_estado(personagem)
	var entregues: Array = estado.get("saques_entregues", [])
	var catalogo := SistemaInventario.carregar_catalogo()
	var alterou := false
	var mensagens: Array = []
	for mob in andar_dados.get("monstros", []):
		var id := str(mob.get("id_encontro", ""))
		if id.is_empty() or not bool(progresso.get(id, false)):
			continue
		if entregues.has(id):
			continue
		var rng := RandomNumberGenerator.new()
		rng.seed = absi(hash(id))
		var saque := MasmorraInfinita.sortear_saque_mob(mob, andar_atual, catalogo, rng)
		entregues.append(id)
		alterou = true
		if not saque.is_empty() and SistemaInventario.adicionar_item(personagem, str(saque.get("id", "")), 1, catalogo):
			mensagens.append("%s derrubou %s (%s)." % [
				str(mob.get("nome", "Monstro")), str(saque.get("nome", "")), str(saque.get("raridade", ""))])
	if alterou:
		estado["saques_entregues"] = entregues
		personagem["masmorra_infinita"] = estado
		SaveSystem.salvar(personagem)
	if not mensagens.is_empty() and texto_interacao != null:
		texto_interacao.text = " ".join(mensagens)


func _abrir_bau() -> void:
	if bau_aberto:
		return
	var bau: Dictionary = andar_dados.get("bau", {})
	var catalogo := SistemaInventario.carregar_catalogo()
	var nomes: Array = []
	for item in bau.get("itens", []):
		if not SistemaInventario.adicionar_item(personagem, str(item.get("id", "")), int(item.get("quantidade", 1)), catalogo):
			texto_interacao.text = "Um item do baú não está definido em data/itens.json."
			return
		nomes.append("%s (%s)" % [str(item.get("nome", "")), str(item.get("raridade", ""))])
	bau_aberto = true
	var progresso: Dictionary = personagem.get("progresso_masmorra", {}).duplicate(true)
	progresso[MasmorraInfinita.id_bau(andar_atual)] = true
	personagem["progresso_masmorra"] = progresso
	Progressao.conceder_xp(personagem, int(bau.get("xp", 50)))
	if is_instance_valid(bau_tampa):
		bau_tampa.rotation.x = deg_to_rad(-45.0)
	LogSystem.registrar(personagem, "masmorra", "Abriu o baú do andar %d: %s (+%d XP)." % [
		andar_atual, ", ".join(nomes), int(bau.get("xp", 50))
	])
	SaveSystem.salvar(personagem)
	texto_interacao.text = "Baú aberto! Recebeu %d XP e: %s." % [int(bau.get("xp", 50)), ", ".join(nomes)]
	_atualizar_aparencia_objetivos()


func _atualizar_aparencia_objetivos() -> void:
	if is_instance_valid(bau_tampa) and bau_aberto:
		bau_tampa.rotation.x = deg_to_rad(-45.0)
	if is_instance_valid(area_bau):
		area_bau.monitoring = not bau_aberto


func _descer_escada() -> void:
	if not is_inside_tree():
		return
	var proximo := MasmorraInfinita.descer(personagem)
	LogSystem.registrar(personagem, "masmorra", "Desceu para o andar %d da Masmorra Infinita." % proximo)
	SaveSystem.salvar(personagem)
	get_tree().set_meta("andar_masmorra_infinita", proximo)
	get_tree().change_scene_to_file(CENA_MASMORRA_INFINITA)


func _voltar_ao_mundo() -> void:
	if not is_inside_tree():
		return
	SaveSystem.salvar(personagem)
	get_tree().change_scene_to_file(CENA_MUNDO)


func _material(cor: Color) -> ShaderMaterial:
	# Marco 18: toda a cena usa o cel-shading com contorno.
	return Cfg.criar_material(cor)
