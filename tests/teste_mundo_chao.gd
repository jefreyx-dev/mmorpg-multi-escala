# Teste do chão do mundo: terreno visível, colisão alinhada e spawn seguro.
#
# O bug que motivou este teste: os triângulos do terreno estavam no sentido
# anti-horário para o Godot, então o topo era descartado (backface culling).
# O mundo renderizava só o mar e os objetos flutuando - "parece que não tem
# chão". Além disso, o spawn ficava dentro da prefeitura e afundava o jogador
# 0,675 m no terreno.
extends SceneTree

const Cfg = preload("res://data/game_config.gd")
const SaveSystem = preload("res://scripts/save_system.gd")
const GeradorPlaneta = preload("res://scripts/planet_generator.gd")
const GeradorTerreno = preload("res://scripts/terrain_generator.gd")
const MobSystem = preload("res://scripts/mob_system.gd")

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


func _limpar_save() -> void:
	for caminho in ["user://personagem.json", "user://personagem.bak"]:
		if FileAccess.file_exists(caminho):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(caminho))


func _personagem() -> Dictionary:
	return {
		"nome": "Aurora", "raca_id": "elfos", "raca": "elfos", "genero": "Feminino",
		"atributos": {
			"forca": 30.0, "destreza": 40.0, "inteligencia": 30.0,
			"vitalidade": 30.0, "sabedoria": 25.0, "carisma": 20.0,
		},
		"atributos_base": {
			"forca": 30.0, "destreza": 40.0, "inteligencia": 30.0,
			"vitalidade": 30.0, "sabedoria": 25.0, "carisma": 20.0,
		},
		"nivel": 20, "xp_atual": 0, "xp_total": 0, "pontos_atributo": 0,
		"pontos_habilidade": 0, "ranks_habilidade": {}, "classe_id": "",
		"historico_classes": [],
		"inventario": {"espada_ferro": 1, "armadura_couro": 1, "anel_ferro": 1, "pocao_menor": 2},
		"equipamento": {"arma": "espada_ferro", "armadura": "armadura_couro", "acessorio": "anel_ferro"},
		"sorte_profissao": {}, "coletas_profissao": {}, "ferramenta_inicial_entregue": true,
		"desgaste_ferramentas": {}, "estados": {}, "estados_negativos": [], "mobs_respawn": {},
		"ouro": 5000, "gloria": 100, "marco10_migrado": true,
		"planeta": {"id": "planeta_vale", "nome": "Vale de Aether", "seed": Cfg.PLANETA_SEED_PADRAO},
	}


func _altura_colisao(espaco: PhysicsDirectSpaceState3D, x: float, z: float) -> float:
	var consulta := PhysicsRayQueryParameters3D.create(
		Vector3(x, 50.0, z), Vector3(x, -20.0, z)
	)
	consulta.collision_mask = Cfg.CAMADA_CHAO
	var resultado := espaco.intersect_ray(consulta)
	if resultado.is_empty():
		return NAN
	return float((resultado.get("position", Vector3.ZERO) as Vector3).y)


func _testar_geracao() -> Array:
	var dados := GeradorPlaneta.gerar_planeta(
		Cfg.PLANETA_SEED_PADRAO, Cfg.TAMANHO_TERRENO,
		MobSystem.carregar_areas(), GeradorPlaneta.carregar_cidades()
	)
	var cidade: Dictionary = dados.get("cidade", {})
	var centro: Array = cidade.get("centro", [])
	_verificar(centro.size() >= 2, "o planeta gerado tem cidade inicial")
	var spawn: Vector3 = dados.get("spawn", Vector3.ZERO)
	var distancia := Vector2(spawn.x, spawn.z).distance_to(
		Vector2(float(centro[0]), float(centro[1]))
	)
	_verificar(distancia >= 5.0, "o spawn fica fora da colisão da prefeitura")
	_verificar(is_equal_approx(spawn.y, GeradorPlaneta.altura(spawn.x, spawn.z) + 0.05),
		"o spawn nasce na altura do terreno")
	var mundo := GeradorTerreno.criar_mundo(Cfg.PLANETA_SEED_PADRAO, Cfg.TAMANHO_TERRENO)
	var malha := mundo.get_node_or_null("Terreno/MalhaTerreno") as MeshInstance3D
	var colisao := mundo.get_node_or_null("Terreno/ColisaoTerreno") as CollisionShape3D
	_verificar(malha != null and malha.mesh is ArrayMesh,
		"o mundo cria a malha do terreno")
	_verificar(colisao != null and colisao.shape is HeightMapShape3D,
		"o mundo cria a colisão do terreno")
	if malha != null and malha.mesh is ArrayMesh:
		var arrays := malha.mesh.surface_get_arrays(0)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		_verificar(vertices.size() > 1000 and indices.size() >= 6,
			"a malha do terreno tem triângulos")
		# No Godot a frente é o sentido horário; por isso o produto vetorial
		# (b-a)x(c-a) de uma face voltada para cima aponta para -Y.
		var faces_para_cima := true
		var amostras := mini(indices.size(), 900)
		for i in range(0, amostras - 2, 3):
			var a := vertices[indices[i]]
			var b := vertices[indices[i + 1]]
			var c := vertices[indices[i + 2]]
			if (b - a).cross(c - a).y >= 0.0:
				faces_para_cima = false
				break
		_verificar(faces_para_cima,
			"as faces do terreno apontam para cima (não são descartadas)")
		var material := malha.mesh.surface_get_material(0) as StandardMaterial3D
		_verificar(material != null and material.cull_mode == BaseMaterial3D.CULL_BACK,
			"o terreno usa o culling padrão, provando que a ordem é a correta")
	mundo.free()
	return [centro, spawn]


func _testar_mundo(centro: Array, spawn: Vector3) -> void:
	var heroi := _personagem()
	# Save da versão anterior: posição no centro exato da cidade, dentro da
	# prefeitura. O jogo deve mover o jogador para o spawn seguro.
	heroi["posicao_mundo"] = {
		"x": float(centro[0]), "y": 1.325, "z": float(centro[1]),
	}
	SaveSystem.salvar(heroi)
	var cena: Node = load("res://scenes/Main.tscn").instantiate()
	root.add_child(cena)
	await process_frame
	await process_frame
	for i in 10:
		await physics_frame

	var jogador := cena.get("jogador_atual") as CharacterBody3D
	_verificar(jogador != null, "o mundo cria o jogador")
	if jogador == null:
		cena.queue_free()
		await process_frame
		return
	var chao := cena.get_node_or_null("Planeta/Terreno") as StaticBody3D
	_verificar(chao != null, "o chão existe na árvore do mundo")
	var malha := cena.get_node_or_null("Planeta/Terreno/MalhaTerreno") as MeshInstance3D
	_verificar(malha != null and malha.is_visible_in_tree(),
		"a malha do chão está visível")

	var espaco := jogador.get_world_3d().direct_space_state
	var chao_spawn := _altura_colisao(espaco, spawn.x, spawn.z)
	_verificar(not is_nan(chao_spawn), "há colisão de chão no spawn")
	_verificar(Vector2(jogador.global_position.x, jogador.global_position.z).distance_to(
			Vector2(spawn.x, spawn.z)) < 1.0,
		"o save antigo é levado ao spawn seguro")
	_verificar(abs(jogador.global_position.y - chao_spawn) <= 0.1,
		"o jogador fica em cima do chão, não dentro dele")
	_verificar(jogador.is_on_floor(), "o jogador reconhece o chão como piso")

	# O chão precisa ser sólido longe da cidade também.
	for alvo in [Vector2(0.0, 0.0), Vector2(-200.0, 100.0), Vector2(250.0, -180.0)]:
		var altura := GeradorPlaneta.altura(alvo.x, alvo.y)
		jogador.global_position = Vector3(alvo.x, altura + 3.0, alvo.y)
		jogador.velocity = Vector3.ZERO
		for i in 90:
			await physics_frame
		var altura_colisao := _altura_colisao(espaco, alvo.x, alvo.y)
		_verificar(not is_nan(altura_colisao),
			"o chão tem colisão em (%d, %d)" % [int(alvo.x), int(alvo.y)])
		if not is_nan(altura_colisao):
			_verificar(abs(jogador.global_position.y - altura_colisao) <= 0.15,
				"o jogador para em cima do chão em (%d, %d)" % [int(alvo.x), int(alvo.y)])
		_verificar(jogador.is_on_floor(),
			"o jogador está apoiado em (%d, %d)" % [int(alvo.x), int(alvo.y)])

	cena.queue_free()
	await process_frame


func _testar_esfera_planeta() -> void:
	# O Observatório também desenha a esfera do planeta por código. Ela sofre
	# do mesmo risco de culling invertido do terreno.
	var vista: Node = load("res://scripts/planet_space_view.gd").new()
	var raiz := Node3D.new()
	vista.set("_planeta", raiz)
	var textura := ImageTexture.create_from_image(
		Image.create(1, 1, false, Image.FORMAT_RGB8)
	)
	vista.call("_criar_esfera", textura)
	var no := raiz.get_node_or_null("EsferaPlaneta") as MeshInstance3D
	_verificar(no != null and no.mesh is ArrayMesh, "o Observatório cria a esfera do planeta")
	if no != null and no.mesh is ArrayMesh:
		var arrays := no.mesh.surface_get_arrays(0)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var faces_para_fora := true
		for i in range(0, mini(indices.size(), 900), 3):
			var a := vertices[indices[i]]
			var b := vertices[indices[i + 1]]
			var c := vertices[indices[i + 2]]
			# Frente horária: a normal do produto vetorial aponta para
			# dentro da esfera quando a face visível é a de fora.
			if (b - a).cross(c - a).dot(a) >= 0.0:
				faces_para_fora = false
				break
		_verificar(faces_para_fora,
			"as faces da esfera apontam para fora (não são descartadas)")
	vista.free()
	raiz.free()


func _run() -> void:
	_limpar_save()
	var geracao := _testar_geracao()
	_testar_esfera_planeta()
	await _testar_mundo(geracao[0] as Array, geracao[1] as Vector3)
	_limpar_save()
