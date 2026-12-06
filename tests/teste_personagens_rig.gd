# Teste do contrato de esqueleto e do estilo dos personagens.
#
# Confere os 6 corpos existentes (humano, elfo e orc, masculino e feminino):
# - o GLB carrega e tem Skeleton3D com os 65 ossos do contrato;
# - as malhas skinnadas existem;
# - a UAL entrega os 43 clipes e os 9 clipes usados no jogo;
# - o estilo cartoon troca os materiais por ShaderMaterial com contorno;
# - o componente Animated resolve raca + genero.
#
# Roda headless:
#   godot --headless --path . --script res://tests/teste_personagens_rig.gd
extends SceneTree

const EstiloPersonagem = preload("res://scripts/personagem_estilo.gd")
const Animado = preload("res://scripts/animated_character.gd")

const CAMINHO_ANIMACOES := "res://assets/animations/UAL1_Standard.glb"
const CAMINHO_CONTRATO := "res://data/contrato_esqueleto.json"

const MODELOS := [
	{"raca": "humanos", "genero": "Masculino", "caminho": "res://assets/characters/Superhero_Male_FullBody.gltf"},
	{"raca": "humanos", "genero": "Feminino", "caminho": "res://assets/characters/Superhero_Female_FullBody.gltf"},
	{"raca": "elfos", "genero": "Masculino", "caminho": "res://assets/characters/characters - fantasy races kit Quaternius/Elf_Male.glb"},
	{"raca": "elfos", "genero": "Feminino", "caminho": "res://assets/characters/characters - fantasy races kit Quaternius/Elf_Female.glb"},
	{"raca": "orcs", "genero": "Masculino", "caminho": "res://assets/characters/characters - fantasy races kit Quaternius/Orc_Male.glb"},
	{"raca": "orcs", "genero": "Feminino", "caminho": "res://assets/characters/characters - fantasy races kit Quaternius/Orc_Female.glb"},
]

const CLIPES_JOGO := [
	"Idle", "Walk", "Sprint", "Sword_Attack", "Hit_Chest",
	"Death01", "Interact", "Spell_Simple_Shoot", "Crouch_Idle",
]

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
	var contrato := _carregar_contrato()
	_verificar(not contrato.is_empty(), "o contrato de esqueleto carrega")
	var ossos: Array = contrato.get("ossos", [])
	_verificar(ossos.size() == 65, "o contrato tem 65 ossos")

	await _testar_animacoes()
	for modelo in MODELOS:
		await _testar_modelo(modelo, ossos)
	await _testar_componente()


func _carregar_contrato() -> Dictionary:
	var arquivo := FileAccess.open(CAMINHO_CONTRATO, FileAccess.READ)
	if arquivo == null:
		return {}
	var dados: Variant = JSON.parse_string(arquivo.get_as_text())
	return dados as Dictionary if dados is Dictionary else {}


func _testar_animacoes() -> void:
	var cena := load(CAMINHO_ANIMACOES) as PackedScene
	_verificar(cena != null, "a UAL carrega")
	if cena == null:
		return
	var raiz := cena.instantiate()
	root.add_child(raiz)
	var ap := raiz.find_child("AnimationPlayer", true, false) as AnimationPlayer
	_verificar(ap != null, "a UAL tem AnimationPlayer")
	if ap != null:
		_verificar(ap.get_animation_list().size() >= 43,
			"a UAL tem os 43 clipes (encontrados: %d)" % ap.get_animation_list().size())
		for clipe in CLIPES_JOGO:
			_verificar(ap.has_animation(clipe), "a UAL tem o clipe %s" % clipe)
	raiz.queue_free()
	await process_frame


func _testar_modelo(modelo: Dictionary, ossos_contrato: Array) -> void:
	var rotulo := "%s %s" % [modelo["raca"], modelo["genero"]]
	var cena := load(modelo["caminho"]) as PackedScene
	_verificar(cena != null, "%s: o GLB carrega" % rotulo)
	if cena == null:
		return
	var raiz := cena.instantiate()
	root.add_child(raiz)

	var esqueleto := raiz.find_child("Skeleton3D", true, false) as Skeleton3D
	_verificar(esqueleto != null, "%s: tem Skeleton3D" % rotulo)
	if esqueleto != null:
		_verificar(esqueleto.get_bone_count() == ossos_contrato.size(),
			"%s: tem %d ossos" % [rotulo, ossos_contrato.size()])
		var nomes: Array[String] = []
		for i in esqueleto.get_bone_count():
			nomes.append(esqueleto.get_bone_name(i))
		var faltando: Array[String] = []
		for osso in ossos_contrato:
			if not nomes.has(str(osso)):
				faltando.append(str(osso))
		_verificar(faltando.is_empty(),
			"%s: todos os ossos do contrato existem (%s)" % [rotulo, ", ".join(faltando)])
		# O AnimationPlayer referencia os ossos por nome; a ordem pode mudar
		# depois de uma reexportacao no Blender (LODs), entao nao e falha.
		if nomes != ossos_contrato:
			print("INFO: %s: ordem dos ossos diferente do contrato" % rotulo)

	var malhas := raiz.find_children("*", "MeshInstance3D", true, false)
	_verificar(malhas.size() >= 1, "%s: tem malhas" % rotulo)

	var aplicadas := EstiloPersonagem.aplicar(raiz, str(modelo["raca"]), 1.0)
	_verificar(aplicadas > 0, "%s: o estilo aplica material nas superficies" % rotulo)
	if not malhas.is_empty():
		var material := (malhas[0] as MeshInstance3D).get_surface_override_material(0)
		_verificar(material is ShaderMaterial, "%s: a superficie usa ShaderMaterial" % rotulo)
		if material is ShaderMaterial:
			var shader_material := material as ShaderMaterial
			_verificar(shader_material.shader != null, "%s: o shader carrega" % rotulo)
			_verificar(shader_material.next_pass is ShaderMaterial,
				"%s: o material tem contorno (next_pass)" % rotulo)

	raiz.queue_free()
	await process_frame


func _testar_componente() -> void:
	var componente := Animado.new()
	root.add_child(componente)
	var ok: bool = componente.configurar_raca("orcs", "Feminino", 1.0)
	_verificar(ok, "o componente configura a raca orc feminina")
	_verificar(componente.modelo() != null, "o componente tem modelo")
	_verificar(componente.anim_player() != null, "o componente tem AnimationPlayer")
	if componente.anim_player() != null:
		_verificar(componente.anim_player().has_animation("Idle"),
			"o componente toca a UAL no modelo da raca")
	componente.queue_free()
	await process_frame
