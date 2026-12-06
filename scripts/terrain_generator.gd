# Malha do planeta procedural (Opção B).
# Gera a grade do terreno com a altura do planet_generator, a colisão
# HeightMapShape3D, o mar e as paredes da borda. O main.gd só chama
# criar_mundo(seed, tamanho) e coloca o nó na cena.
# RefCounted, funções static, como profession_system.gd.
extends RefCounted

const GeradorPlaneta = preload("res://scripts/planet_generator.gd")
const Cfg = preload("res://data/game_config.gd")

# Grade 256 x 256 divisões = 257 x 257 vértices (~66 mil), espaçamento 4 m.
const DIVISOES := 256


# Mundo completo do planeta: terreno com colisão + mar + paredes da borda.
static func criar_mundo(seed: int, tamanho: float) -> Node3D:
	# Não reconfigura se o planeta já foi gerado com esta seed: configurar
	# apagaria o platô achatado da cidade inicial (ver planet_generator).
	if not GeradorPlaneta.configurado_para(seed, tamanho):
		GeradorPlaneta.configurar(seed, tamanho)
	var mundo := Node3D.new()
	mundo.name = "Planeta"

	var corpo := StaticBody3D.new()
	corpo.name = "Terreno"
	corpo.collision_layer = Cfg.CAMADA_CHAO
	corpo.collision_mask = 0
	mundo.add_child(corpo)

	var malha_no := MeshInstance3D.new()
	malha_no.name = "MalhaTerreno"
	malha_no.mesh = _criar_malha_terreno(tamanho)
	corpo.add_child(malha_no)

	var colisao := CollisionShape3D.new()
	colisao.name = "ColisaoTerreno"
	colisao.shape = _criar_colisao_terreno(tamanho)
	# HeightMapShape3D: grade centrada na origem, pontos espaçados de
	# 1 m, ordem linha por linha em z com x mais rápido — a mesma da
	# malha (conferido na documentação do Godot 4). A grade tem
	# DIVISOES + 1 = 257 pontos, então o vão é (257 - 1) × escala:
	# escala 4,0 mapeia -128..128 para -512..512, exatamente a malha.
	# A escala antiga era tamanho / (DIVISOES + 1) = 3,984, que
	# encolhia a colisão ~2 m nas bordas e desalinhava malha e chão
	# no interior — corrigido para tamanho / DIVISOES = 4,0.
	# A escala é não-uniforme (Y = 1, para a altura em metros não
	# mudar), o que o projeto suporta porque usa Jolt Physics
	# (project.godot: 3d/physics_engine = "Jolt Physics").
	colisao.scale = Vector3(tamanho / float(DIVISOES), 1.0, tamanho / float(DIVISOES))
	corpo.add_child(colisao)

	mundo.add_child(_criar_mar(tamanho))
	_criar_paredes_borda(mundo, tamanho)
	return mundo


# Malha em grade com cor por vértice (a cor é o bioma). Normais calculadas
# pelo gradiente da altura, para a luz do sol marcar colinas e montanhas.
static func _criar_malha_terreno(tamanho: float) -> ArrayMesh:
	var n := DIVISOES + 1
	var esp := tamanho / float(DIVISOES)
	var metade := tamanho * 0.5
	var vertices := PackedVector3Array()
	var normais := PackedVector3Array()
	var cores := PackedColorArray()
	var alturas := PackedFloat32Array()
	vertices.resize(n * n)
	normais.resize(n * n)
	cores.resize(n * n)
	alturas.resize(n * n)
	for iz in n:
		for ix in n:
			var x := -metade + float(ix) * esp
			var z := -metade + float(iz) * esp
			var h := GeradorPlaneta.altura(x, z)
			var i := iz * n + ix
			vertices[i] = Vector3(x, h, z)
			alturas[i] = h
			cores[i] = GeradorPlaneta.cor_bioma(GeradorPlaneta.bioma(x, z), h)
	for iz in n:
		for ix in n:
			var i := iz * n + ix
			var hx0 := alturas[iz * n + maxi(0, ix - 1)]
			var hx1 := alturas[iz * n + mini(n - 1, ix + 1)]
			var hz0 := alturas[maxi(0, iz - 1) * n + ix]
			var hz1 := alturas[mini(n - 1, iz + 1) * n + ix]
			var dhdx := (hx1 - hx0) / (2.0 * esp)
			var dhdz := (hz1 - hz0) / (2.0 * esp)
			normais[i] = Vector3(-dhdx, 1.0, -dhdz).normalized()
	# Triângulos com a face para cima. O Godot considera frente o sentido
	# horário visto de fora; a ordem (a, b, c) / (b, d, c) deixa o topo
	# visível de cima (antes o terreno era culled e o mundo parecia vazio).
	var indices := PackedInt32Array()
	for iz in DIVISOES:
		for ix in DIVISOES:
			var a := iz * n + ix
			var b := a + 1
			var c := a + n
			var d := c + 1
			indices.append(a)
			indices.append(b)
			indices.append(c)
			indices.append(b)
			indices.append(d)
			indices.append(c)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normais
	arrays[Mesh.ARRAY_COLOR] = cores
	arrays[Mesh.ARRAY_INDEX] = indices
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 1.0
	material.metallic_specular = 0.0
	malha.surface_set_material(0, material)
	return malha


# Colisão do terreno, com a mesma grade da malha. Os dados são guardados
# linha por linha (z), com x variando mais rápido — a mesma ordem da malha.
static func _criar_colisao_terreno(tamanho: float) -> HeightMapShape3D:
	var n := DIVISOES + 1
	var esp := tamanho / float(DIVISOES)
	var metade := tamanho * 0.5
	var forma := HeightMapShape3D.new()
	forma.map_width = n
	forma.map_depth = n
	var dados := PackedFloat32Array()
	dados.resize(n * n)
	for iz in n:
		for ix in n:
			var x := -metade + float(ix) * esp
			var z := -metade + float(iz) * esp
			dados[iz * n + ix] = GeradorPlaneta.altura(x, z)
	forma.map_data = dados
	return forma


# Mar: plano semitransparente no nível y = 0, sem colisão. O terreno
# afunda abaixo dele na borda, então o mar cobre as beiradas do planeta.
static func _criar_mar(tamanho: float) -> MeshInstance3D:
	var mar := MeshInstance3D.new()
	mar.name = "Mar"
	var plano := PlaneMesh.new()
	plano.size = Vector2(tamanho * 1.6, tamanho * 1.6)
	mar.mesh = plano
	var material := Cfg.criar_material_agua(Color(0.24, 0.56, 0.82, 0.75))
	mar.material_override = material
	mar.position.y = 0.0
	return mar


# Paredes invisíveis na borda do mapa: o jogador não sai do planeta.
# A água rasa da beirada continua andável na Fase 1 (não há nado ainda).
static func _criar_paredes_borda(mundo: Node3D, tamanho: float) -> void:
	var metade := tamanho * 0.5 + 2.0
	var muros: Array = [
		[Vector3(0.0, -1.0, -metade), Vector3(tamanho + 8.0, 6.0, 4.0)],
		[Vector3(0.0, -1.0, metade), Vector3(tamanho + 8.0, 6.0, 4.0)],
		[Vector3(-metade, -1.0, 0.0), Vector3(4.0, 6.0, tamanho + 8.0)],
		[Vector3(metade, -1.0, 0.0), Vector3(4.0, 6.0, tamanho + 8.0)],
	]
	for muro in muros:
		var corpo := StaticBody3D.new()
		corpo.name = "ParedeBorda"
		corpo.collision_layer = Cfg.CAMADA_OBSTACULOS
		corpo.collision_mask = 0
		var pos: Vector3 = muro[0]
		var tam: Vector3 = muro[1]
		corpo.position = pos
		var colisao := CollisionShape3D.new()
		var caixa := BoxShape3D.new()
		caixa.size = tam
		colisao.shape = caixa
		corpo.add_child(colisao)
		mundo.add_child(corpo)
