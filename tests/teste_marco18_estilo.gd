# Teste do Marco 18: estilo visual.
# Verifica a paleta central, o material cel-shading com contorno, a água
# transparente e os modelos low-poly de jogador, NPC e mobs (sem cápsula
# visual, mantendo a colisão).
extends SceneTree

const Cfg = preload("res://data/game_config.gd")
const Estilo = preload("res://scripts/visual_style.gd")
const JogadorScript = preload("res://scripts/player.gd")
const NpcScript = preload("res://scripts/npc.gd")
const WorldMob = preload("res://scripts/world_mob.gd")
const Terreno = preload("res://scripts/terrain_generator.gd")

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


func _run() -> void:
	_testar_paleta()
	_testar_material_cel()
	_testar_agua()
	_testar_brilho()
	await _testar_jogador()
	await _testar_npc()
	await _testar_mobs()


func _testar_paleta() -> void:
	var obrigatorias := [
		"grama", "terra", "areia", "pedra", "tronco", "folha",
		"agua", "agua_profunda", "jogador", "jogador_pele", "destaque",
		"contorno", "raca_humanos", "raca_orcs", "raca_elfos", "raca_anoes",
	]
	for chave in obrigatorias:
		_verificar(Estilo.PALETA.has(chave), "paleta tem a cor '%s'" % chave)
	_verificar(Estilo.cor("grama") is Color, "Estilo.cor devolve Color")
	_verificar(Estilo.cor("nao_existe", Color.RED) == Color.RED,
		"cor inexistente devolve o padrão")
	_verificar(Estilo.cor_raca("elfos") == Estilo.cor("raca_elfos"),
		"cor_raca encontra a cor da raça")
	_verificar(Estilo.cor_raca("raca_inexistente") == Color("b8a88a"),
		"cor_raca usa fallback neutro")
	_verificar(Estilo.cor("agua").a < 1.0, "água da paleta é transparente")


func _testar_material_cel() -> void:
	var material := Cfg.criar_material(Color("3b6fd4"))
	_verificar(material is ShaderMaterial, "Cfg.criar_material devolve ShaderMaterial")
	_verificar(material.shader != null, "material cel tem shader")
	var contorno := material.next_pass
	_verificar(contorno is ShaderMaterial, "material cel tem next_pass de contorno")
	if contorno is ShaderMaterial:
		var shader_contorno := (contorno as ShaderMaterial).shader
		_verificar(shader_contorno != null, "contorno tem shader próprio")
		if shader_contorno != null:
			var codigo := shader_contorno.code
			_verificar(codigo.contains("cull_front"), "contorno usa cull_front")
			_verificar(codigo.contains("VERTEX += NORMAL"),
				"contorno cresce pelo normal (inverted hull)")
			_verificar(codigo.contains("unshaded"), "contorno é unshaded")
	_verificar(Cfg.criar_material(Color("3b6fd4")) == material,
		"materiais são cacheados por cor")
	_verificar(Cfg.criar_material(Color("5a9e4b")) != material,
		"cores diferentes geram materiais diferentes")


func _testar_agua() -> void:
	var agua := Cfg.criar_material_agua(Color(0.24, 0.56, 0.82, 0.75))
	_verificar(agua is ShaderMaterial, "material de água é ShaderMaterial")
	_verificar(agua.shader != null, "água tem shader próprio")
	_verificar(agua.next_pass == null, "água não recebe contorno")
	var cor_agua: Color = agua.get_shader_parameter("albedo")
	_verificar(cor_agua.a < 1.0, "água configurada é transparente")

	var mar := Terreno._criar_mar(100.0)
	_verificar(mar.material_override is ShaderMaterial, "mar usa ShaderMaterial")
	_verificar(not _tem_capsula(mar), "mar não usa cápsula")
	mar.free()


func _testar_brilho() -> void:
	var brilho := Cfg.criar_material_brilhante(Color("ffe08a"), 1.8)
	_verificar(brilho is ShaderMaterial, "material brilhante é ShaderMaterial")
	var forca: float = brilho.get_shader_parameter("forca_brilho")
	_verificar(is_equal_approx(forca, 1.8), "material brilhante guarda a força")
	_verificar(brilho.next_pass != null, "material brilhante mantém o contorno")
	_verificar(brilho != Cfg.criar_material(Color("ffe08a")),
		"material brilhante não contamina o cache comum")


func _testar_jogador() -> void:
	var jogador := JogadorScript.new()
	get_root().add_child(jogador)
	await process_frame
	_verificar(not _tem_capsula(jogador), "jogador não usa CapsuleMesh visual")
	_verificar(_malhas(jogador).size() >= 1, "jogador tem malhas do modelo animado")
	var forma := _primeira_colisao(jogador)
	_verificar(forma is CapsuleShape3D, "colisão do jogador continua em cápsula")
	var corpo: Node = jogador.get("_corpo")
	_verificar(corpo is Node3D, "corpo visual do jogador é um nó 3D")
	# O visual agora é o modelo Quaternius com esqueleto e AnimationPlayer;
	# o cel-shading das caixas antigas não se aplica a ele.
	var esqueleto: Skeleton3D = jogador.find_child("Skeleton3D", true, false)
	_verificar(esqueleto != null, "jogador tem esqueleto animado")
	var anim: AnimationPlayer = jogador.find_child("AnimationPlayer", true, false)
	_verificar(anim != null, "jogador tem AnimationPlayer")
	if anim != null:
		for clipe in ["Idle", "Walk", "Sprint", "Sword_Attack", "Hit_Chest", "Death01", "Interact"]:
			_verificar(anim.has_animation(clipe), "jogador tem a animação %s" % clipe)
	jogador.free()


func _testar_npc() -> void:
	var npc := NpcScript.new()
	npc.configurar({
		"id": "teste", "nome": "Teste", "cargo": "Morador",
		"raca": "elfos", "cor": "c8a2c8"
	})
	get_root().add_child(npc)
	await process_frame
	_verificar(not _tem_capsula(npc), "NPC não usa CapsuleMesh visual")
	_verificar(_malhas(npc).size() >= 6, "NPC tem várias peças low-poly")
	npc.free()


func _testar_mobs() -> void:
	var fera := WorldMob.new()
	fera.configurar({
		"id": "teste_fera", "nome": "Fera", "nivel": 1,
		"visual": "fera", "cor": "9e3f3f"
	}, "spawn_fera")
	get_root().add_child(fera)
	await process_frame
	_verificar(not _tem_capsula(fera), "fera não usa CapsuleMesh visual")
	_verificar(_malhas(fera).size() >= 6, "fera tem várias peças low-poly")
	fera.free()

	var humanoide := WorldMob.new()
	humanoide.configurar({
		"id": "teste_humanoide", "nome": "Humanoide", "nivel": 1,
		"visual": "humanoide", "cor": "6f9a4a"
	}, "spawn_humanoide")
	get_root().add_child(humanoide)
	await process_frame
	_verificar(not _tem_capsula(humanoide), "humanoide não usa CapsuleMesh visual")
	_verificar(_malhas(humanoide).size() >= 5, "humanoide tem várias peças low-poly")
	humanoide.free()

	var golem := WorldMob.new()
	golem.configurar({
		"id": "teste_golem", "nome": "Golem", "nivel": 1,
		"visual": "golem", "cor": "8d8d95"
	}, "spawn_golem")
	get_root().add_child(golem)
	await process_frame
	_verificar(not _tem_capsula(golem), "golem não usa CapsuleMesh visual")
	golem.free()


# --- Utilidades de inspeção -------------------------------------------

func _malhas(no: Node) -> Array[MeshInstance3D]:
	var lista: Array[MeshInstance3D] = []
	_coletar_malhas(no, lista)
	return lista


func _coletar_malhas(no: Node, lista: Array[MeshInstance3D]) -> void:
	if no is MeshInstance3D:
		lista.append(no as MeshInstance3D)
	for filho in no.get_children():
		_coletar_malhas(filho, lista)


func _tem_capsula(no: Node) -> bool:
	if no is MeshInstance3D:
		var malha: Mesh = (no as MeshInstance3D).mesh
		if malha is CapsuleMesh:
			return true
	for filho in no.get_children():
		if _tem_capsula(filho):
			return true
	return false


func _primeira_colisao(no: Node) -> Shape3D:
	if no is CollisionShape3D:
		return (no as CollisionShape3D).shape
	for filho in no.get_children():
		var forma := _primeira_colisao(filho)
		if forma != null:
			return forma
	return null
