# Personagem animado reutilizável (Quaternius).
#
# Junta o modelo do Universal Base Characters (Superhero_Female/Male) com a
# Universal Animation Library (UAL1_Standard). Os dois esqueletos usam os
# mesmos nomes de ossos, então as animações são copiadas para um
# AnimationPlayer local e tocam direto no modelo.
#
# Usado na exploração (player.gd) e no combate por turnos (combat.gd).
# A colisão NÃO fica aqui: o player continua usando a cápsula invisível.
extends Node3D

const EstiloPersonagem = preload("res://scripts/personagem_estilo.gd")

const CAMINHO_FEMEA := "res://assets/characters/Superhero_Female_FullBody.gltf"
const CAMINHO_MASCULINO := "res://assets/characters/Superhero_Male_FullBody.gltf"
const CAMINHO_ANIMACOES := "res://assets/animations/UAL1_Standard.glb"
const PASTA_RACAS := "res://assets/characters/characters - fantasy races kit Quaternius"

# Mapa raca -> genero -> modelo. Todas as racas usam o mesmo esqueleto de
# 65 ossos; por isso a UAL toca direto, sem retarget. Racas que ainda nao
# tem corpo proprio caem no humano (fallback) ate a Fase 2 do plano.
const MODELOS := {
	"humanos": {
		"Masculino": CAMINHO_MASCULINO,
		"Feminino": CAMINHO_FEMEA,
	},
	"elfos": {
		"Masculino": PASTA_RACAS + "/Elf_Male.glb",
		"Feminino": PASTA_RACAS + "/Elf_Female.glb",
	},
	"orcs": {
		"Masculino": PASTA_RACAS + "/Orc_Male.glb",
		"Feminino": PASTA_RACAS + "/Orc_Female.glb",
	},
}

# Nomes das animações como o importador do Godot os entrega (o sufixo
# "_Loop" do arquivo original é removido e vira loop_mode no recurso).
const ANIM_IDLE := "Idle"
const ANIM_ANDAR := "Walk"
const ANIM_CORRER := "Sprint"
const ANIM_ATAQUE := "Sword_Attack"
const ANIM_ATAQUE_RAPIDO := "Punch_Jab"
const ANIM_DANO := "Hit_Chest"
const ANIM_MORTE := "Death01"
const ANIM_ITEM := "Interact"
const ANIM_MAGIA := "Spell_Simple_Shoot"
const ANIM_DEFESA := "Spell_Simple_Enter"
const ANIM_AJOELHADO := "Crouch_Idle"

# Cache estático: carregar o GLB de animações e duplicar os recursos uma vez
# só evita repetir o trabalho a cada inimigo criado no combate.
static var _animacoes_cache: Dictionary = {}
static var _modelos_cache: Dictionary = {}

var _modelo: Node3D
var _anim: AnimationPlayer
var _nome_atual := ""
var _velocidade_atual := 1.0


# Atalho para humanos: mantem a assinatura antiga usada por NPCs,
# inimigos e testes.
func configurar(genero: String, escala: float = 1.0, tom: Color = Color.WHITE,
		tingir: bool = false) -> bool:
	return configurar_raca("humanos", genero, escala, tom, tingir)


# Cria o modelo e o AnimationPlayer escolhendo a raca e o genero. "raca_id"
# segue data/racas.json (humanos, elfos, orcs...). Racas sem corpo proprio
# caem no humano por enquanto. "escala" e aplicada no modelo, nao na raiz,
# para o chamador ainda poder usar a escala do no (ex.: tamanho do inimigo).
# "tom" tinge as texturas quando "tingir" e true (usado nos inimigos).
func configurar_raca(raca_id: String, genero: String, escala: float = 1.0,
		tom: Color = Color.WHITE, tingir: bool = false,
		aplicar_estilo: bool = true) -> bool:
	_limpar()
	var feminino := genero.to_lower().begins_with("fem") or genero.to_lower().begins_with("f")
	var caminho := _caminho_modelo(raca_id, feminino)
	var cena := _carregar_modelo(caminho)
	if cena == null:
		push_warning("Modelo animado não encontrado: %s" % caminho)
		return false
	_modelo = cena.instantiate() as Node3D
	if _modelo == null:
		push_warning("Falha ao instanciar o modelo animado: %s" % caminho)
		return false
	# O glTF do Quaternius olha para +Z; a convenção do projeto é -Z.
	_modelo.rotation.y = PI
	_modelo.scale = Vector3.ONE * maxf(0.01, escala)
	add_child(_modelo)
	if aplicar_estilo:
		EstiloPersonagem.aplicar(_modelo, raca_id, escala, tom, tingir)
	elif tingir:
		_tingir(_modelo, tom)
	# O pacote de elfos traz um mesh de chifres opcional. As racas atuais
	# (humano, elfo e orc) nao usam chifres; escondemos para a silhueta
	# ficar limpa. Raca com chifres pode reativar no futuro.
	if raca_id in ["humanos", "elfos", "orcs"]:
		_ocultar_por_nome(_modelo, ["horns"])

	_anim = AnimationPlayer.new()
	_anim.name = "AnimationPlayer"
	_anim.playback_default_blend_time = 0.12
	add_child(_anim)
	# As trilhas das animações são "Armature/Skeleton3D:osso"; o root_node
	# precisa ser a raiz do modelo para o caminho resolver.
	_anim.root_node = _anim.get_path_to(_modelo)
	var animacoes := _carregar_animacoes()
	# No Godot 4 as animações vivem em uma AnimationLibrary; a biblioteca
	# sem nome deixa os clipes acessíveis pelo nome puro ("Idle", "Walk"...).
	var biblioteca := AnimationLibrary.new()
	for nome in animacoes.keys():
		biblioteca.add_animation(str(nome), animacoes[nome] as Animation)
	_anim.add_animation_library("", biblioteca)
	tocar_idle()
	return true


func _limpar() -> void:
	_modelo = null
	_anim = null
	_nome_atual = ""
	for filho in get_children():
		remove_child(filho)
		filho.free()


# Resolve o caminho do modelo pela raca e genero. Racas ainda sem corpo
# proprio usam o humano; isso mantem o jogo jogavel durante a Fase 2.
static func _caminho_modelo(raca_id: String, feminino: bool) -> String:
	var genero := "Feminino" if feminino else "Masculino"
	var modelos: Dictionary = MODELOS.get(raca_id, MODELOS["humanos"])
	return str(modelos.get(genero, modelos["Masculino"]))


static func _carregar_modelo(caminho: String) -> PackedScene:
	if _modelos_cache.has(caminho):
		return _modelos_cache[caminho] as PackedScene
	var cena := load(caminho) as PackedScene
	_modelos_cache[caminho] = cena
	return cena


static func _carregar_animacoes() -> Dictionary:
	if not _animacoes_cache.is_empty():
		return _animacoes_cache
	var cena := load(CAMINHO_ANIMACOES) as PackedScene
	if cena == null:
		return _animacoes_cache
	var raiz := cena.instantiate()
	var ap := raiz.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap != null:
		for nome in ap.get_animation_list():
			var anim := ap.get_animation(nome)
			if anim != null:
				_animacoes_cache[str(nome)] = anim.duplicate()
	raiz.free()
	return _animacoes_cache


# Esconde malhas opcionais por nome (ex.: chifres do pacote de elfos).
func _ocultar_por_nome(no: Node, termos: Array) -> void:
	if no is MeshInstance3D:
		var nome := str(no.name).to_lower()
		for termo in termos:
			if nome.contains(str(termo).to_lower()):
				(no as MeshInstance3D).visible = false
	for filho in no.get_children():
		_ocultar_por_nome(filho, termos)


# Tingir preserva a textura: o albedo_color multiplica a cor original.
func _tingir(no: Node, tom: Color) -> void:
	if no is MeshInstance3D:
		var malha := no as MeshInstance3D
		if malha.mesh != null:
			for i in malha.mesh.get_surface_count():
				var material := malha.get_active_material(i)
				if material is BaseMaterial3D:
					var copia := (material as BaseMaterial3D).duplicate() as BaseMaterial3D
					copia.albedo_color = tom
					malha.set_surface_override_material(i, copia)
	for filho in no.get_children():
		_tingir(filho, tom)


# --- Controle de animações -------------------------------------------

func tocar(nome: String, velocidade: float = 1.0, reiniciar: bool = false) -> void:
	if _anim == null or not _anim.has_animation(nome):
		return
	if _nome_atual == nome and not reiniciar:
		return
	_nome_atual = nome
	_velocidade_atual = maxf(0.01, velocidade)
	_anim.play(nome, 0.12, _velocidade_atual)


func tocar_idle() -> void:
	tocar(ANIM_IDLE)


func tocar_movimento(correndo: bool) -> void:
	tocar(ANIM_CORRER if correndo else ANIM_ANDAR)


func tocar_ataque(rapido: bool = false) -> void:
	tocar(ANIM_ATAQUE_RAPIDO if rapido else ANIM_ATAQUE, 1.4, true)


func tocar_dano() -> void:
	tocar(ANIM_DANO, 1.0, true)


func tocar_morte() -> void:
	tocar(ANIM_MORTE, 1.0, true)


func tocar_item() -> void:
	tocar(ANIM_ITEM, 2.0, true)


func tocar_magia() -> void:
	tocar(ANIM_MAGIA, 1.2, true)


func tocar_defesa() -> void:
	tocar(ANIM_DEFESA, 1.2, true)


func tocar_ajoelhado() -> void:
	tocar(ANIM_AJOELHADO)


# Nomes reais dos clipes, usados pelo combate para esperar a duração certa
# sem precisar saber qual modelo (personagem ou criatura) está em cena.
func nome_idle() -> String:
	return ANIM_IDLE


func nome_ataque(rapido: bool = false) -> String:
	return ANIM_ATAQUE_RAPIDO if rapido else ANIM_ATAQUE


func nome_dano() -> String:
	return ANIM_DANO


func nome_morte() -> String:
	return ANIM_MORTE


# Duração real da animação considerando a velocidade de reprodução.
func duracao(nome: String, velocidade: float = 1.0) -> float:
	if _anim == null or not _anim.has_animation(nome):
		return 0.0
	var anim := _anim.get_animation(nome)
	if anim == null:
		return 0.0
	return maxf(0.0, anim.length / maxf(0.01, velocidade))


# Espera a animação atual terminar. Usa timer em vez do sinal
# animation_finished para não travar se a animação for interrompida.
func esperar_animacao(nome: String, velocidade: float = 1.0) -> void:
	var tempo := duracao(nome, velocidade)
	if tempo <= 0.0:
		tempo = 0.25
	await get_tree().create_timer(tempo).timeout


func nome_atual() -> String:
	return _nome_atual


func anim_player() -> AnimationPlayer:
	return _anim


func modelo() -> Node3D:
	return _modelo
