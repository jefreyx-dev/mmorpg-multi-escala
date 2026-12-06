extends Node3D

# Combate lateral de demonstração. O personagem e suas fórmulas vêm da ficha salva.
const Cfg = preload("res://data/game_config.gd")
const CENA_MUNDO := "res://scenes/Main.tscn"
const Progressao = preload("res://scripts/character_progression.gd")
const SaveSystem = preload("res://scripts/save_system.gd")
const SistemaInventario = preload("res://scripts/inventory_system.gd")
const SistemaHabilidades = preload("res://scripts/skill_system.gd")
const SistemaRacas = preload("res://scripts/raca_system.gd")
const Prece = preload("res://scripts/prayer_system.gd")
const Missoes = preload("res://scripts/quest_system.gd")
const LogSystem = preload("res://scripts/log_system.gd")
const Ascensao = preload("res://scripts/ascension_system.gd")
const Furia = preload("res://scripts/furia_system.gd")
const Desafios = preload("res://scripts/desafio_system.gd")
const Animado = preload("res://scripts/animated_character.gd")
const Tatico = preload("res://scripts/tactical_combat_system.gd")
const IconeHabilidade = preload("res://scripts/icone_habilidade.gd")
const EquipVisual = preload("res://scripts/equipment_visual.gd")
const Equipamento = preload("res://scripts/equipment_system.gd")
const ID_POCAO_VIDA := "pocao_menor"

const XP_INIMIGO_TREINO := 100
const DANO_INIMIGO_TREINO := 24
const LIMIAR_CAMERA_INIMIGO_GRANDE := 2.0
# A defesa reduz o dano em curva percentual, sem anular golpes de mobs fortes.
const ESCALA_DEFESA := 50.0
# Mana recuperada no início de cada turno do jogador.
const REGEN_MANA_FRACAO := 0.06
const REGEN_MANA_MINIMO := 2.0

# Ajuste pelo Inspetor na raiz da cena Combat. Em 2.0 ou mais, a câmera
# enquadra a batalha como uma luta contra um chefe de grande porte.
@export_range(0.5, 5.0, 0.1) var escala_inimigo := 1.0

var personagem: Dictionary = {}
var atributos_derivados: Dictionary = {}
var catalogo_itens: Dictionary = {}
var dados_habilidades: Dictionary = {}
var habilidades_combate: Array = []
var mana_jogador := 0.0
var mana_maxima_jogador := 1.0
var recargas: Dictionary = {}
var bonus_proximo_ataque := 0.0
var inimigo_atordoado := false
var vida_jogador := 1
var vida_maxima_jogador := 1
var vida_inimigo := 100
var vida_maxima_inimigo := 100
var dano_inimigo := DANO_INIMIGO_TREINO
var recompensa_xp := XP_INIMIGO_TREINO
var nome_inimigo := "Guardião de treino"
var id_encontro := ""
var mob_id := ""
# Visual do inimigo (Marco 28B visual): mobs.json passa a cor e o tipo;
# os valores de combate continuam vindo dos mesmos campos de sempre.
var cor_inimigo := Color("9e3f3f")
var visual_inimigo := "fera"
var cena_retorno := CENA_MUNDO
# Destino só da derrota (opcional): se o encontro definir "cena_derrota",
# o botão "Voltar ao mundo" depois de uma derrota leva para lá, e não
# para cena_retorno. Sem ela, derrota e vitória voltam para o mesmo lugar.
var cena_derrota := ""
var combate_vencido := false
# Marco 15: encontros do mundo gravam respawn; masmorra grava progresso.
var tipo_encontro := "masmorra"
var respawn_segundos := 0.0
var nivel_inimigo := 0
var defendendo := false
# Defesa opcional do inimigo (config "defende": true). A IA padrão não
# usa; o gancho fica pronto para encontros que queiram um mob defensivo.
var defende_inimigo := false
var defendeu_uma_vez := false
var turno_ocupado := false
var combate_encerrado := false
# Prova de resistência do núcleo (Marco 28B): o Supremo é invencível e o
# jogador vence sobrevivendo ao número de turnos configurado.
var invencivel := false
var turnos_resistencia := 0
var turnos_resistidos := 0

var modelo_jogador: Node3D
var modelo_inimigo: Node3D
var barra_vida_jogador: ProgressBar
var barra_vida_inimigo: ProgressBar
var barra_mana: ProgressBar
var rotulo_vida_jogador: Label
var rotulo_vida_inimigo: Label
var rotulo_mana: Label
var rotulo_estado: Label
var botao_atacar: Button
var botao_defender: Button
var botao_pocao: Button
var botoes_habilidades: Array[Button] = []

# Marcos 38–46: estado tático da masmorra (grade, ações, IA, negociação).
const TIPOS_TATICOS := ["masmorra", "masmorra_infinita"]
var estado_tatico: Dictionary = {}
var dados_taticos: Dictionary = {}
var painel_tatico: PanelContainer
var grade_tatica: GridContainer
var botoes_grade: Dictionary = {}
var rotulo_tatico: Label
var rotulo_mensagem_tatica: Label
var habilidade_tatica := ""
var _tatico_finalizado := false


func _ready() -> void:
	personagem = _carregar_personagem()
	if personagem.is_empty():
		push_error("Não há personagem salvo. Crie um personagem antes de iniciar o combate.")
		get_tree().change_scene_to_file(CENA_MUNDO)
		return
	_aplicar_configuracao_encontro()
	catalogo_itens = SistemaInventario.carregar_catalogo()

	atributos_derivados = Progressao.calcular_derivados(personagem)
	vida_maxima_jogador = maxi(1, roundi(float(atributos_derivados["vida_maxima"])))
	vida_jogador = vida_maxima_jogador
	Prece.normalizar_personagem(personagem)
	mana_maxima_jogador = maxf(1.0, float(atributos_derivados["mana_maxima"]) \
		* SistemaRacas.multiplicador_mana_maxima(_raca_id()) \
		* Prece.multiplicador_mana_maxima(personagem))
	mana_jogador = mana_maxima_jogador
	dados_habilidades = SistemaHabilidades.carregar_dados()
	habilidades_combate = SistemaHabilidades.habilidades_de_combate(personagem, dados_habilidades)
	for entrada in habilidades_combate:
		recargas[str(entrada["habilidade"].get("id", ""))] = 0
	_criar_cenario()
	_criar_interface()
	_atualizar_barras()
	rotulo_estado.text = "Seu turno. Escolha uma ação."
	if _deve_usar_tatico():
		_iniciar_tatico()


# A masmorra define o inimigo e a cena de retorno por metadados da árvore.
func _aplicar_configuracao_encontro() -> void:
	var arvore := get_tree()
	if not arvore.has_meta("config_encontro"):
		return
	var encontro: Variant = arvore.get_meta("config_encontro")
	arvore.remove_meta("config_encontro")
	if not encontro is Dictionary:
		return
	nome_inimigo = str(encontro.get("nome", nome_inimigo))
	vida_maxima_inimigo = maxi(1, int(encontro.get("vida", vida_maxima_inimigo)))
	vida_inimigo = vida_maxima_inimigo
	dano_inimigo = maxi(1, int(encontro.get("dano", dano_inimigo)))
	recompensa_xp = maxi(0, int(encontro.get("recompensa_xp", recompensa_xp)))
	escala_inimigo = clampf(float(encontro.get("escala", escala_inimigo)), 0.5, 5.0)
	id_encontro = str(encontro.get("id", ""))
	mob_id = str(encontro.get("mob_id", ""))
	# Cor e tipo visual são opcionais: encontros antigos continuam usando
	# o humanoide vermelho padrão.
	var cor_texto := str(encontro.get("cor", "9e3f3f"))
	if Color.html_is_valid(cor_texto):
		cor_inimigo = Color(cor_texto)
	visual_inimigo = str(encontro.get("visual", "fera"))
	cena_retorno = str(encontro.get("cena_retorno", CENA_MUNDO))
	cena_derrota = str(encontro.get("cena_derrota", ""))
	tipo_encontro = str(encontro.get("tipo", "masmorra"))
	respawn_segundos = maxf(0.0, float(encontro.get("respawn", 0.0)))
	nivel_inimigo = maxi(0, int(encontro.get("nivel", 0)))
	# Opcional: encontros podem pedir que o mob defenda uma vez antes de
	# atacar. Sem a chave, o comportamento antigo (sempre atacar) continua.
	defende_inimigo = bool(encontro.get("defende", false))
	invencivel = bool(encontro.get("invencivel", false))
	turnos_resistencia = maxi(0, int(encontro.get("turnos_resistencia", 0)))
	turnos_resistidos = 0


# Arena lateral simples feita com formas 3D e materiais de cor chapada.
func _criar_cenario() -> void:
	var ambiente := Environment.new()
	ambiente.background_mode = Environment.BG_COLOR
	ambiente.background_color = Color("a9c4d4")
	ambiente.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambiente.ambient_light_color = Color.WHITE
	ambiente.ambient_light_energy = 0.65
	var mundo := WorldEnvironment.new()
	mundo.environment = ambiente
	add_child(mundo)

	var luz := DirectionalLight3D.new()
	luz.rotation_degrees = Vector3(-35.0, -25.0, 0.0)
	luz.shadow_enabled = true
	add_child(luz)

	var camera := Camera3D.new()
	add_child(camera)

	var chao := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(24.0, 18.0)
	chao.mesh = plano
	chao.material_override = _material(Color("687d52"))
	chao.position.y = -0.05
	add_child(chao)

	# Jogador de frente para o inimigo (+X) e inimigo de frente para o
	# jogador (-X). O modelo do Quaternius olha para -Z internamente.
	modelo_jogador = _criar_personagem_animado(
		Vector3(-3.2, 0.0, 0.0), -PI * 0.5, _genero_jogador(),
		1.2, Color.WHITE, false, Color("3b6fd4"), Color("f2c14e"), _raca_id()
	)
	# Marco 32 no combate: a arma/armadura equipada aparece também na cena
	# de turnos, não só no mundo aberto.
	EquipVisual.aplicar(modelo_jogador, personagem, SistemaInventario.carregar_catalogo())
	modelo_inimigo = _criar_inimigo_animado(Vector3(3.2, 0.0, 0.0), PI * 0.5)
	modelo_inimigo.scale = Vector3.ONE * escala_inimigo
	_configurar_camera(camera)


# A câmera elevada serve para grupos comuns; inimigos grandes usam plano
# próximo, baixo e por cima do ombro do personagem, mirando o alvo.
func _configurar_camera(camera: Camera3D) -> void:
	if escala_inimigo >= LIMIAR_CAMERA_INIMIGO_GRANDE:
		camera.position = Vector3(-7.0, 2.3, 6.5)
		camera.fov = 52.0
		camera.look_at(Vector3(2.5, 1.2 * escala_inimigo, 0.0), Vector3.UP)
	else:
		camera.position = Vector3(-5.0, 9.5, 13.5)
		camera.fov = 50.0
		camera.look_at(Vector3(0.0, 0.8, 0.0), Vector3.UP)
	camera.current = true


# Gênero salvo na ficha define o modelo do jogador no combate.
func _genero_jogador() -> String:
	var genero := str(personagem.get("genero", "Masculino")).to_lower()
	if genero.begins_with("fem") or genero.begins_with("f"):
		return "Feminino"
	return "Masculino"


# Cria o nó animado já na árvore (o AnimationPlayer precisa estar dentro
# dela para tocar) e usa a figura de caixas como fallback se o GLB falhar.
func _criar_personagem_animado(posicao: Vector3, rotacao_y: float, genero: String,
		escala: float, tom: Color, tingir: bool,
		cor_fallback: Color, cor_cabeca_fallback: Color,
		raca_id: String = "humanos") -> Node3D:
	var figura := Animado.new()
	figura.position = posicao
	figura.rotation.y = rotacao_y
	add_child(figura)
	if not figura.configurar_raca(raca_id, genero, escala, tom, tingir):
		var fallback := _criar_figura(cor_fallback, cor_cabeca_fallback)
		figura.add_child(fallback)
	return figura


# O inimigo usa a cena específica do mob (animal ou humanoide). A cena já
# traz o AnimationPlayer e o cel-shading; o combate só aplica a escala do
# encontro. Se a cena não carregar, mantém o humanoide animado antigo.
func _criar_inimigo_animado(posicao: Vector3, rotacao_y: float) -> Node3D:
	# O catálogo lê data/mob_visuals.json e devolve um MobVisual com o
	# modelo, a escala, a cor e as animações reais do mob.
	var visual := MobVisuals.instanciar(mob_id, cor_inimigo)
	if visual != null:
		visual.position = posicao
		visual.rotation.y = rotacao_y
		add_child(visual)
		return visual
	# Fallback: se o JSON/cena falhar, mantém o humanoide animado antigo.
	return _criar_personagem_animado(
		posicao, rotacao_y, "Masculino", 1.2, cor_inimigo, true,
		cor_inimigo.darkened(0.3), Color("d9b58c")
	)


# --- Atalhos de animação (funcionam mesmo se o modelo for o fallback) ---

func _tocar_idle(modelo: Node3D) -> void:
	if modelo == null:
		return
	if modelo.has_method("play_idle"):
		modelo.call("play_idle")
	elif modelo.has_method("tocar_idle"):
		modelo.call("tocar_idle")


func _tocar_morte(modelo: Node3D) -> void:
	if modelo == null:
		return
	if modelo.has_method("play_death"):
		modelo.call("play_death")
	elif modelo.has_method("tocar_morte"):
		modelo.call("tocar_morte")


func _tocar_item(modelo: Node3D) -> void:
	if modelo != null and modelo.has_method("tocar_item"):
		modelo.call("tocar_item")


func _tocar_magia(modelo: Node3D) -> void:
	if modelo != null and modelo.has_method("tocar_magia"):
		modelo.call("tocar_magia")


func _tocar_defesa(modelo: Node3D) -> void:
	if modelo == null:
		return
	if modelo.has_method("play_defend"):
		modelo.call("play_defend")
	elif modelo.has_method("tocar_defesa"):
		modelo.call("tocar_defesa")


# Gancho de defesa do mob. A IA atual sempre ataca; quando uma IA de
# defesa for adicionada, ela chama este método e o clipe real do modelo
# (ou o movimento por código) toca antes de voltar ao idle.
func _defender_inimigo() -> void:
	if modelo_inimigo != null and modelo_inimigo.has_method("play_defend"):
		await modelo_inimigo.call("play_defend")


# Espera a duração do clipe no modelo; sem modelo animado, usa um tempo curto.
func _esperar_animacao(modelo: Node3D, nome: String, velocidade: float = 1.0) -> void:
	var tempo := 0.3
	if modelo != null and modelo.has_method("duracao"):
		tempo = float(modelo.call("duracao", nome, velocidade))
	await get_tree().create_timer(maxf(0.15, tempo)).timeout


# Ataque corpo a corpo: avanço curto + clipe. O MobVisual cuida do
# ataque e do alvo; o jogador humanoide continua usando o tween antigo.
func _animar_golpe(modelo: Node3D, posicao_avanco: float, rapido: bool = false,
		alvo: Node3D = null) -> void:
	if modelo == null:
		return
	if modelo.has_method("play_attack"):
		# 1.4 acompanha o ritmo antigo do inimigo (Punch_Jab a 1.4x);
		# "rapido" escolhe a variante attack_rapido quando existir.
		await modelo.call("play_attack", alvo, 1.4 if rapido else 1.0, rapido)
		return
	if modelo.has_method("tocar_ataque"):
		modelo.call("tocar_ataque", rapido)
	var posicao_inicial := modelo.position.x
	var animacao := create_tween()
	animacao.tween_property(modelo, "position:x", posicao_avanco, 0.12)
	animacao.tween_property(modelo, "position:x", posicao_inicial, 0.16)
	var nome := "Punch_Jab" if rapido else "Sword_Attack"
	if modelo.has_method("nome_ataque"):
		nome = str(modelo.call("nome_ataque", rapido))
	await _esperar_animacao(modelo, nome, 1.4)
	_tocar_idle(modelo)


# Recebeu dano sem morrer: toca o clipe de dano do modelo e volta ao idle.
func _animar_dano(modelo: Node3D) -> void:
	if modelo == null:
		return
	if modelo.has_method("play_hit"):
		await modelo.call("play_hit")
		return
	if modelo.has_method("tocar_dano"):
		modelo.call("tocar_dano")
	var nome := "Hit_Chest"
	if modelo.has_method("nome_dano"):
		nome = str(modelo.call("nome_dano"))
	await _esperar_animacao(modelo, nome, 1.0)
	_tocar_idle(modelo)


# Morte: toca o clipe real e espera terminar antes de mostrar o resultado.
func _animar_morte(modelo: Node3D) -> void:
	if modelo == null:
		return
	if modelo.has_method("play_death"):
		await modelo.call("play_death")
		return
	_tocar_morte(modelo)
	var nome := "Death01"
	if modelo.has_method("nome_morte"):
		nome = str(modelo.call("nome_morte"))
	await _esperar_animacao(modelo, nome, 1.0)


func _criar_figura(cor_corpo: Color, cor_cabeca: Color) -> Node3D:
	# Figura low-poly (Marco 18): torso e quadril em caixas, sem cápsula.
	var figura := Node3D.new()
	var torso := MeshInstance3D.new()
	var caixa := BoxMesh.new()
	caixa.size = Vector3(0.80, 1.05, 0.50)
	torso.mesh = caixa
	torso.material_override = _material(cor_corpo)
	torso.position.y = 1.05
	figura.add_child(torso)

	var quadril := MeshInstance3D.new()
	var caixa_quadril := BoxMesh.new()
	caixa_quadril.size = Vector3(0.64, 0.48, 0.46)
	quadril.mesh = caixa_quadril
	quadril.material_override = _material(cor_corpo.darkened(0.15))
	quadril.position.y = 0.46
	figura.add_child(quadril)

	var cabeca := MeshInstance3D.new()
	var esfera := SphereMesh.new()
	esfera.radius = 0.34
	esfera.height = 0.68
	esfera.radial_segments = 8
	esfera.rings = 4
	cabeca.mesh = esfera
	cabeca.material_override = _material(cor_cabeca)
	cabeca.position.y = 1.90
	figura.add_child(cabeca)
	return figura


func _criar_interface() -> void:
	var camada := CanvasLayer.new()
	add_child(camada)
	var raiz := Control.new()
	raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	camada.add_child(raiz)

	var coluna := VBoxContainer.new()
	coluna.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	coluna.offset_left = 22.0
	coluna.offset_top = 16.0
	coluna.offset_right = -22.0
	coluna.offset_bottom = -18.0
	coluna.add_theme_constant_override("separation", 10)
	raiz.add_child(coluna)

	var titulo := Label.new()
	titulo.text = "Combate no mundo" if tipo_encontro == "mundo" else "Combate de treino"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 28)
	coluna.add_child(titulo)

	var nomes := HBoxContainer.new()
	var nome_jogador := Label.new()
	nome_jogador.text = "%s — %s" % [personagem.get("nome", "Herói"), personagem.get("raca", "Raça")]
	nome_jogador.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nomes.add_child(nome_jogador)
	var nome_inimigo := Label.new()
	nome_inimigo.text = self.nome_inimigo
	if nivel_inimigo > 0:
		nome_inimigo.text += " — Nível %d" % nivel_inimigo
	nome_inimigo.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	nome_inimigo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nomes.add_child(nome_inimigo)
	coluna.add_child(nomes)

	var barras := HBoxContainer.new()
	barra_vida_jogador = _criar_barra(vida_maxima_jogador)
	barra_vida_jogador.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	barra_vida_inimigo = _criar_barra(vida_maxima_inimigo)
	barra_vida_inimigo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	barras.add_child(barra_vida_jogador)
	barras.add_child(barra_vida_inimigo)
	coluna.add_child(barras)
	_colorir_barra(barra_vida_jogador, Color("43c463"))
	_colorir_barra(barra_vida_inimigo, Color("c04343"))

	var numeros_vida := HBoxContainer.new()
	rotulo_vida_jogador = Label.new()
	rotulo_vida_jogador.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	numeros_vida.add_child(rotulo_vida_jogador)
	rotulo_vida_inimigo = Label.new()
	rotulo_vida_inimigo.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	rotulo_vida_inimigo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	numeros_vida.add_child(rotulo_vida_inimigo)
	coluna.add_child(numeros_vida)

	barra_mana = _criar_barra(int(mana_maxima_jogador))
	barra_mana.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	coluna.add_child(barra_mana)
	_colorir_barra(barra_mana, Color("3f7fe0"))
	rotulo_mana = Label.new()
	coluna.add_child(rotulo_mana)

	var espaco := Control.new()
	espaco.size_flags_vertical = Control.SIZE_EXPAND_FILL
	coluna.add_child(espaco)

	var painel_acoes := PanelContainer.new()
	coluna.add_child(painel_acoes)
	var caixa_acoes := VBoxContainer.new()
	caixa_acoes.add_theme_constant_override("separation", 8)
	painel_acoes.add_child(caixa_acoes)

	rotulo_estado = Label.new()
	rotulo_estado.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rotulo_estado.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caixa_acoes.add_child(rotulo_estado)

	var botoes := HBoxContainer.new()
	botoes.alignment = BoxContainer.ALIGNMENT_CENTER
	caixa_acoes.add_child(botoes)
	botao_atacar = Button.new()
	botao_atacar.text = "Atacar"
	botao_atacar.custom_minimum_size = Vector2(150.0, 42.0)
	botao_atacar.pressed.connect(_ao_atacar)
	botoes.add_child(botao_atacar)
	botao_defender = Button.new()
	botao_defender.text = "Defender"
	botao_defender.custom_minimum_size = Vector2(150.0, 42.0)
	botao_defender.pressed.connect(_ao_defender)
	botoes.add_child(botao_defender)
	botao_pocao = Button.new()
	botao_pocao.custom_minimum_size = Vector2(190.0, 42.0)
	botao_pocao.pressed.connect(_ao_usar_pocao)
	botoes.add_child(botao_pocao)
	var sair := Button.new()
	sair.text = "Voltar ao mundo"
	sair.custom_minimum_size = Vector2(170.0, 42.0)
	sair.pressed.connect(_voltar_ao_mundo)
	botoes.add_child(sair)

	var dica := Label.new()
	dica.text = "A defesa reduz o dano recebido; Defesa corta o próximo golpe pela metade. A poção recupera 40 de vida e consome o turno."
	dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caixa_acoes.add_child(dica)

	var titulo_habilidades := Label.new()
	titulo_habilidades.text = "Habilidades de combate (gastam mana e têm recarga)"
	titulo_habilidades.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caixa_acoes.add_child(titulo_habilidades)

	var rolagem_habilidades := ScrollContainer.new()
	rolagem_habilidades.custom_minimum_size = Vector2(0.0, 120.0)
	rolagem_habilidades.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rolagem_habilidades.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	caixa_acoes.add_child(rolagem_habilidades)
	var lista_habilidades := VBoxContainer.new()
	lista_habilidades.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista_habilidades.add_theme_constant_override("separation", 6)
	rolagem_habilidades.add_child(lista_habilidades)
	botoes_habilidades.clear()
	for i in habilidades_combate.size():
		var botao := Button.new()
		botao.custom_minimum_size.y = 34.0
		botao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_aplicar_icone_habilidade(botao, habilidades_combate[i]["habilidade"])
		botao.pressed.connect(_ao_usar_habilidade.bind(i))
		lista_habilidades.add_child(botao)
		botoes_habilidades.append(botao)
	if habilidades_combate.is_empty():
		var vazio := Label.new()
		vazio.text = "Nenhuma habilidade de combate desbloqueada neste nível."
		lista_habilidades.add_child(vazio)


# Marco 35: ícone da escola no botão; o texto continua sendo a fonte principal.
func _aplicar_icone_habilidade(botao: Button, habilidade: Dictionary) -> void:
	var escola := IconeHabilidade.tipo_de_habilidade(habilidade)
	var textura := IconeHabilidade.textura_tipo(escola)
	if textura == null:
		return
	botao.icon = textura
	botao.expand_icon = false
	botao.add_theme_constant_override("icon_max_width", 22)


func _criar_barra(valor_maximo: int) -> ProgressBar:
	var barra := ProgressBar.new()
	barra.min_value = 0.0
	barra.max_value = float(valor_maximo)
	barra.show_percentage = false
	barra.custom_minimum_size.y = 22.0
	return barra


func _colorir_barra(barra: ProgressBar, cor: Color) -> void:
	var fundo := StyleBoxFlat.new()
	fundo.bg_color = Color(0.0, 0.0, 0.0, 0.35)
	var preenchimento := StyleBoxFlat.new()
	preenchimento.bg_color = cor
	barra.add_theme_stylebox_override("background", fundo)
	barra.add_theme_stylebox_override("fill", preenchimento)


# Aplica o dano no inimigo. No encontro do núcleo (Marco 28B) o Supremo é
# invencível: o golpe é absorvido e nenhum ponto de vida é perdido.
func _aplicar_dano_inimigo(dano: int) -> int:
	if invencivel:
		return 0
	var aplicado := maxi(0, dano)
	vida_inimigo = maxi(0, vida_inimigo - aplicado)
	return aplicado


func _ao_atacar():
	if not estado_tatico.is_empty():
		if _tatico_ativo():
			_tatico_atacar()
		return
	if turno_ocupado or combate_encerrado:
		return
	turno_ocupado = true
	_botao_ativar_acoes(false)
	var dano := maxi(1, roundi(float(atributos_derivados["dano_corpo_a_corpo"])))
	dano = maxi(1, roundi(float(dano) * SistemaRacas.multiplicador_dano(
		_raca_id(), false, float(vida_jogador), float(vida_maxima_jogador))))
	if bonus_proximo_ataque > 0.0:
		dano = maxi(1, roundi(float(dano) * (1.0 + bonus_proximo_ataque)))
		bonus_proximo_ataque = 0.0
	var aplicado := _aplicar_dano_inimigo(dano)
	rotulo_estado.text = "%s ataca e causa %d de dano." % [personagem.get("nome", "Você"), aplicado]
	if invencivel:
		rotulo_estado.text = "%s ataca, mas o Supremo absorve o golpe. Resista por mais %d turno(s)." % [
			personagem.get("nome", "Você"), maxi(0, turnos_resistencia - turnos_resistidos)
		]
	_atualizar_barras()
	await _animar_golpe(modelo_jogador, -2.25, false, modelo_inimigo)
	if vida_inimigo <= 0:
		await _animar_morte(modelo_inimigo)
		_finalizar_combate(true, false)
		return
	await _animar_dano(modelo_inimigo)
	await get_tree().create_timer(0.2).timeout
	await _turno_inimigo()


func _ao_defender():
	if not estado_tatico.is_empty():
		if _tatico_ativo():
			_tatico_defender()
		return
	if turno_ocupado or combate_encerrado:
		return
	turno_ocupado = true
	_botao_ativar_acoes(false)
	defendendo = true
	rotulo_estado.text = "%s se prepara para bloquear o próximo golpe." % personagem.get("nome", "Você")
	_tocar_defesa(modelo_jogador)
	await _esperar_animacao(modelo_jogador, "Spell_Simple_Enter", 1.2)
	_tocar_idle(modelo_jogador)
	await _turno_inimigo()


func _ao_usar_pocao():
	if not estado_tatico.is_empty():
		if _tatico_ativo():
			_tatico_usar_item()
		return
	if turno_ocupado or combate_encerrado:
		return
	if vida_jogador >= vida_maxima_jogador:
		rotulo_estado.text = "Sua vida já está cheia; guarde a poção."
		return
	var item := SistemaInventario.buscar_item(catalogo_itens, ID_POCAO_VIDA)
	var quantidade := int(personagem.get("inventario", {}).get(ID_POCAO_VIDA, 0))
	var cura := int(item.get("cura_vida", 0))
	if item.is_empty() or cura <= 0 or quantidade <= 0:
		rotulo_estado.text = "Você não tem uma Poção de Vida Menor."
		_atualizar_barras()
		return
	if not SistemaInventario.remover_item(personagem, ID_POCAO_VIDA, 1):
		return
	turno_ocupado = true
	_botao_ativar_acoes(false)
	var vida_anterior := vida_jogador
	vida_jogador = mini(vida_maxima_jogador, vida_jogador + cura)
	var recuperada := vida_jogador - vida_anterior
	rotulo_estado.text = "Poção usada: recuperou %d de vida. A poção foi consumida." % recuperada
	_atualizar_barras()
	_salvar_personagem()
	# Animação de usar item (a Poção de Vida é consumida no inventário).
	_tocar_item(modelo_jogador)
	await _esperar_animacao(modelo_jogador, "Interact", 2.0)
	_tocar_idle(modelo_jogador)
	await _turno_inimigo()


func _turno_inimigo():
	if combate_encerrado:
		return
	# Habilidades de controle impedem o inimigo de agir neste turno.
	if inimigo_atordoado:
		inimigo_atordoado = false
		rotulo_estado.text = "%s está impedido e perde o turno." % nome_inimigo
		_atualizar_barras()
		await get_tree().create_timer(0.5).timeout
		_iniciar_turno_jogador()
		return
	# Defesa opcional: só acontece se o encontro pedir "defende": true.
	if defende_inimigo and not defendeu_uma_vez:
		defendeu_uma_vez = true
		rotulo_estado.text = "%s se prepara para defender." % nome_inimigo
		_atualizar_barras()
		await _defender_inimigo()
		await get_tree().create_timer(0.2).timeout
		_iniciar_turno_jogador()
		return
	await _animar_golpe(modelo_inimigo, 2.25, true, modelo_jogador)
	var defesa := maxf(0.0, float(atributos_derivados["defesa"]))
	var reducao := defesa / (defesa + ESCALA_DEFESA)
	var dano := maxi(1, roundi(float(dano_inimigo) * (1.0 - reducao)))
	if defendendo:
		dano = maxi(1, ceili(float(dano) * 0.5))
		defendendo = false
	vida_jogador = maxi(0, vida_jogador - dano)
	rotulo_estado.text = "%s ataca e causa %d de dano." % [nome_inimigo, dano]
	_atualizar_barras()
	if vida_jogador <= 0:
		if _tentar_reviver_bencao():
			await get_tree().create_timer(0.5).timeout
			_iniciar_turno_jogador()
			return
		await _animar_morte(modelo_jogador)
		_finalizar_combate(false, false)
		return
	await _animar_dano(modelo_jogador)
	_iniciar_turno_jogador()


# Bênção rara da Deusa da Natureza: revive uma vez por dia com metade da mana.
func _tentar_reviver_bencao() -> bool:
	if not Prece.consumir_reviver(personagem):
		return false
	vida_jogador = maxi(1, roundi(float(vida_maxima_jogador) * 0.5))
	mana_jogador = minf(mana_maxima_jogador, maxf(mana_jogador, mana_maxima_jogador * 0.5))
	rotulo_estado.text = "A Deusa da Natureza revive você com metade da mana!"
	_salvar_personagem()
	_atualizar_barras()
	return true


# Começo do turno do jogador: mana volta um pouco e recargas diminuem.
func _iniciar_turno_jogador() -> void:
	if combate_encerrado:
		return
	# Prova de resistência do núcleo (Marco 28B): cada turno sobrevivido conta.
	# Ao completar o número configurado, o Supremo recua e o jogador vence.
	if invencivel and turnos_resistencia > 0:
		turnos_resistidos += 1
		if turnos_resistidos >= turnos_resistencia:
			_finalizar_combate(true, false)
			return
	var regeneracao := maxf(REGEN_MANA_MINIMO, mana_maxima_jogador * REGEN_MANA_FRACAO) \
		* SistemaRacas.multiplicador_regen_mana(_raca_id())
	mana_jogador = minf(mana_maxima_jogador, mana_jogador + regeneracao)
	# Regeneração racial (sereia 2%, povo lagarto 3% da vida máxima por turno).
	var fracao_vida := SistemaRacas.regeneracao_turno(_raca_id())
	if fracao_vida > 0.0 and vida_jogador > 0 and vida_jogador < vida_maxima_jogador:
		vida_jogador = mini(vida_maxima_jogador, vida_jogador + maxi(1, roundi(float(vida_maxima_jogador) * fracao_vida)))
	for id in recargas.keys():
		recargas[id] = maxi(0, int(recargas[id]) - 1)
	turno_ocupado = false
	_botao_ativar_acoes(true)
	_atualizar_barras()
	# Garante que os dois voltem ao idle no começo do turno do jogador.
	_tocar_idle(modelo_jogador)
	_tocar_idle(modelo_inimigo)


func _raca_id() -> String:
	return str(personagem.get("raca_id", ""))


func _finalizar_combate(vitoria: bool, animar_morte: bool = true) -> void:
	combate_encerrado = true
	combate_vencido = vitoria
	turno_ocupado = false
	_botao_ativar_acoes(false)
	# A bênção dura até o fim deste combate (ou 5 minutos, o que vier antes).
	Prece.concluir_combate(personagem)
	if vitoria:
		var niveis_ganhos: int = Progressao.conceder_xp(personagem, recompensa_xp)
		var evolucoes := SistemaHabilidades.evoluir_se_possivel(personagem, dados_habilidades)
		if not id_encontro.is_empty():
			if tipo_encontro == "mundo":
				# Mob do mundo: fica fora de combate até o instante de respawn.
				var respawns: Dictionary = personagem.get("mobs_respawn", {}).duplicate(true)
				respawns[id_encontro] = Time.get_unix_time_from_system() + maxf(1.0, respawn_segundos)
				personagem["mobs_respawn"] = respawns
				# Missões de abate (Marco 16): conta a vitória no mundo.
				if not mob_id.is_empty():
					Missoes.registrar_abate(personagem, mob_id)
			elif tipo_encontro == "ascensao":
				Ascensao.concluir(personagem, nome_inimigo)
			elif tipo_encontro == "nucleo":
				# A prova do núcleo não grava progresso de masmorra; ela é
				# registrada no sistema de desafios (Marco 28B).
				pass
			else:
				var progresso: Dictionary = personagem.get("progresso_masmorra", {}).duplicate(true)
				progresso[id_encontro] = true
				personagem["progresso_masmorra"] = progresso
		if tipo_encontro == "ascensao":
			LogSystem.registrar(personagem, "combate", "Venceu %s na Ascensão." % nome_inimigo)
			LogSystem.registrar(personagem, "geral", "Concluiu a Ascensão e virou Deus ao vencer %s." % nome_inimigo)
		elif tipo_encontro == "nucleo":
			Desafios.registrar_vitoria_nucleo(personagem, Time.get_unix_time_from_system(), Desafios.carregar_dados())
			LogSystem.registrar(personagem, "combate", "Resistiu ao Supremo no núcleo galáctico.")
		else:
			# Mortes de mobs alimentam a Fúria dos Deuses (Marco 28).
			Furia.registrar_morte(
				personagem, "mob", Time.get_unix_time_from_system(), mob_id if not mob_id.is_empty() else nome_inimigo
			)
			LogSystem.registrar(personagem, "combate", "Venceu %s e recebeu %d XP." % [nome_inimigo, recompensa_xp])
		if niveis_ganhos > 0:
			LogSystem.registrar(personagem, "geral", "Subiu para o nível %d." % int(personagem["nivel"]))
		if not evolucoes.is_empty():
			LogSystem.registrar(personagem, "geral", "Classe evoluída para %s." % str(evolucoes[evolucoes.size() - 1]))
		_salvar_personagem()
		if tipo_encontro == "ascensao":
			rotulo_estado.text = "Vitória! A Ascensão foi concluída: você agora é um Deus."
		elif tipo_encontro == "nucleo":
			rotulo_estado.text = "Você resistiu ao Supremo! Ele recua e deixa o núcleo por um tempo."
		else:
			rotulo_estado.text = "Vitória! Você recebeu %d XP." % recompensa_xp
			if tipo_encontro == "mundo" and respawn_segundos > 0.0:
				rotulo_estado.text += " O inimigo volta em %d s." % roundi(respawn_segundos)
			if niveis_ganhos > 0:
				rotulo_estado.text += " Subiu para o nível %d e ganhou %d pontos de atributo." % [
					personagem["nivel"], niveis_ganhos * Progressao.PONTOS_POR_NIVEL
				]
			if not evolucoes.is_empty():
				rotulo_estado.text += " Classe evoluída para %s!" % str(evolucoes[evolucoes.size() - 1])
			elif SistemaHabilidades.evolucao_pendente(dados_habilidades, personagem):
				rotulo_estado.text += " Escolha seu ramo no painel K."
	else:
		if tipo_encontro == "ascensao":
			rotulo_estado.text = "Você foi derrotado. A Ascensão pode ser tentada de novo."
		elif tipo_encontro == "nucleo":
			# A derrota no núcleo não tira o título de Deus (GDD v4.4).
			Desafios.registrar_derrota_nucleo(personagem, Time.get_unix_time_from_system(), Desafios.carregar_dados())
			rotulo_estado.text = "O Supremo é invencível. A derrota não tira o seu título de Deus."
		else:
			rotulo_estado.text = "Você foi derrotado. O treino não aplica penalidade."
		if tipo_encontro != "nucleo":
			# Mortes de jogadores também alimentam a Fúria dos Deuses.
			Furia.registrar_morte(personagem, "jogador", Time.get_unix_time_from_system(), nome_inimigo)
		LogSystem.registrar(personagem, "combate", "Foi derrotado por %s." % nome_inimigo)
		_salvar_personagem()

	# Quem perdeu fica caído; quem venceu volta ao idle.
	if animar_morte:
		if vitoria:
			_tocar_morte(modelo_inimigo)
		else:
			_tocar_morte(modelo_jogador)
	_tocar_idle(modelo_jogador if vitoria else modelo_inimigo)


func _botao_ativar_acoes(ativar: bool) -> void:
	if botao_atacar != null:
		botao_atacar.disabled = not ativar
	if botao_defender != null:
		botao_defender.disabled = not ativar
	_atualizar_botao_pocao()
	_atualizar_botoes_habilidades()


func _atualizar_barras() -> void:
	if barra_vida_jogador == null:
		return
	barra_vida_jogador.value = vida_jogador
	barra_vida_inimigo.value = vida_inimigo
	rotulo_vida_jogador.text = "Vida: %d / %d" % [vida_jogador, vida_maxima_jogador]
	rotulo_vida_inimigo.text = "Vida: %d / %d" % [vida_inimigo, vida_maxima_inimigo]
	if barra_mana != null:
		barra_mana.max_value = mana_maxima_jogador
		barra_mana.value = mana_jogador
		rotulo_mana.text = "Mana: %.0f / %.0f" % [mana_jogador, mana_maxima_jogador]
	_atualizar_botao_pocao()
	_atualizar_botoes_habilidades()


func _atualizar_botoes_habilidades() -> void:
	for i in botoes_habilidades.size():
		var botao := botoes_habilidades[i]
		var entrada: Dictionary = habilidades_combate[i]
		var habilidade: Dictionary = entrada["habilidade"]
		var id := str(habilidade.get("id", ""))
		var custo := SistemaHabilidades.custo_mana(habilidade)
		var espera := int(recargas.get(id, 0))
		var rank := int(personagem.get("ranks_habilidade", {}).get(id, 0))
		var sufixo := ""
		if espera > 0:
			sufixo = " — recarga: %d" % espera
		elif mana_jogador < float(custo):
			sufixo = " — sem mana"
		botao.text = "%s  (R%d)  — %d mana%s" % [
			str(habilidade.get("nome", "Habilidade")), rank, custo, sufixo
		]
		botao.disabled = (
			turno_ocupado or combate_encerrado
			or espera > 0 or mana_jogador < float(custo)
		)


# Executa a habilidade escolhida: cobra mana, aplica o efeito e passa o turno.
func _ao_usar_habilidade(indice: int) -> void:
	if not estado_tatico.is_empty():
		rotulo_mensagem_tatica.text = "Use as habilidades do painel tático à direita."
		return
	if turno_ocupado or combate_encerrado:
		return
	if indice < 0 or indice >= habilidades_combate.size():
		return
	var entrada: Dictionary = habilidades_combate[indice]
	var habilidade: Dictionary = entrada["habilidade"]
	var tipo := str(entrada["tipo"])
	var classe: Dictionary = entrada["classe"]
	var id := str(habilidade.get("id", ""))
	var custo := SistemaHabilidades.custo_mana(habilidade)
	if int(recargas.get(id, 0)) > 0 or mana_jogador < float(custo):
		return

	turno_ocupado = true
	_botao_ativar_acoes(false)
	mana_jogador -= float(custo)
	recargas[id] = SistemaHabilidades.recarga(habilidade)
	var multiplicador := SistemaHabilidades.multiplicador_rank(personagem, habilidade, tipo, classe)
	var efeito := str(habilidade.get("efeito", "dano"))
	var poder := SistemaHabilidades.poder(habilidade)
	var nome := str(habilidade.get("nome", "Habilidade"))
	# Habilidades de inteligência/sabedoria/carisma usam a animação de magia;
	# as demais usam o golpe corpo a corpo.
	var escala_magica := str(habilidade.get("escala", "")) in ["inteligencia", "sabedoria", "carisma"]

	match efeito:
		"dano":
			var dano := maxi(1, roundi(_dano_base_habilidade(habilidade) * poder * multiplicador))
			var distancia := str(habilidade.get("escala", "")) == "destreza"
			dano = maxi(1, roundi(float(dano) * SistemaRacas.multiplicador_dano(
				_raca_id(), distancia, float(vida_jogador), float(vida_maxima_jogador))))
			if bonus_proximo_ataque > 0.0:
				dano = maxi(1, roundi(float(dano) * (1.0 + bonus_proximo_ataque)))
				bonus_proximo_ataque = 0.0
			var aplicado := _aplicar_dano_inimigo(dano)
			rotulo_estado.text = "%s usa %s e causa %d de dano." % [personagem.get("nome", "Você"), nome, aplicado]
			if invencivel:
				rotulo_estado.text += " O Supremo absorve o golpe."
			if escala_magica:
				_tocar_magia(modelo_jogador)
				await _esperar_animacao(modelo_jogador, "Spell_Simple_Shoot", 1.2)
				_tocar_idle(modelo_jogador)
			else:
				await _animar_golpe(modelo_jogador, -2.25, false, modelo_inimigo)
		"cura":
			var cura := maxi(1, roundi(float(atributos_derivados["cura"]) * poder * multiplicador \
				* SistemaRacas.multiplicador_cura(_raca_id())))
			var antes := vida_jogador
			vida_jogador = mini(vida_maxima_jogador, vida_jogador + cura)
			rotulo_estado.text = "%s usa %s e recupera %d de vida." % [
				personagem.get("nome", "Você"), nome, vida_jogador - antes
			]
			_tocar_magia(modelo_jogador)
			await _esperar_animacao(modelo_jogador, "Spell_Simple_Shoot", 1.2)
			_tocar_idle(modelo_jogador)
		"mana":
			var recuperado := maxi(1.0, mana_maxima_jogador * poder * multiplicador)
			var antes := mana_jogador
			mana_jogador = minf(mana_maxima_jogador, mana_jogador + recuperado)
			rotulo_estado.text = "%s usa %s e recupera %.0f de mana." % [
				personagem.get("nome", "Você"), nome, mana_jogador - antes
			]
			_tocar_magia(modelo_jogador)
			await _esperar_animacao(modelo_jogador, "Spell_Simple_Shoot", 1.2)
			_tocar_idle(modelo_jogador)
		"defesa":
			defendendo = true
			rotulo_estado.text = "%s usa %s e prepara uma defesa." % [personagem.get("nome", "Você"), nome]
			_tocar_defesa(modelo_jogador)
			await _esperar_animacao(modelo_jogador, "Spell_Simple_Enter", 1.2)
			_tocar_idle(modelo_jogador)
		"ataque":
			bonus_proximo_ataque = maxf(bonus_proximo_ataque, poder * multiplicador)
			rotulo_estado.text = "%s usa %s: próximo ataque +%d%%." % [
				personagem.get("nome", "Você"), nome, roundi(bonus_proximo_ataque * 100.0)
			]
			_tocar_defesa(modelo_jogador)
			await _esperar_animacao(modelo_jogador, "Spell_Simple_Enter", 1.2)
			_tocar_idle(modelo_jogador)
		"atordoar":
			inimigo_atordoado = true
			rotulo_estado.text = "%s usa %s: %s fica impedido de agir." % [
				personagem.get("nome", "Você"), nome, nome_inimigo
			]
			_tocar_magia(modelo_jogador)
			await _esperar_animacao(modelo_jogador, "Spell_Simple_Shoot", 1.2)
			_tocar_idle(modelo_jogador)
		_:
			rotulo_estado.text = "Essa habilidade não funciona em combate."

	_atualizar_barras()
	_salvar_personagem()
	if vida_inimigo <= 0:
		await _animar_morte(modelo_inimigo)
		_finalizar_combate(true, false)
		return
	if efeito == "dano":
		await _animar_dano(modelo_inimigo)
	await get_tree().create_timer(0.2).timeout
	await _turno_inimigo()


# Dano base da habilidade conforme o atributo de escala dela.
func _dano_base_habilidade(habilidade: Dictionary) -> float:
	match str(habilidade.get("escala", "forca")):
		"destreza":
			return float(atributos_derivados["dano_distancia"])
		"inteligencia", "sabedoria", "carisma":
			return float(atributos_derivados["dano_magico"])
		_:
			return float(atributos_derivados["dano_corpo_a_corpo"])


func _atualizar_botao_pocao() -> void:
	if botao_pocao == null:
		return
	var quantidade := int(personagem.get("inventario", {}).get(ID_POCAO_VIDA, 0))
	botao_pocao.text = "Poção de Vida (×%d)" % quantidade
	botao_pocao.disabled = (
		turno_ocupado or combate_encerrado or quantidade <= 0 or vida_jogador >= vida_maxima_jogador
	)


func _voltar_ao_mundo() -> void:
	# Derrota com destino próprio (ex.: masmorra infinita volta ao mundo,
	# sem perder o andar): só vale depois do combate encerrado. Desistir
	# no meio da luta continua voltando para cena_retorno.
	if combate_encerrado and not combate_vencido and not cena_derrota.is_empty():
		get_tree().change_scene_to_file(cena_derrota)
		return
	get_tree().change_scene_to_file(cena_retorno)


func _carregar_personagem() -> Dictionary:
	return SaveSystem.carregar()


func _salvar_personagem() -> void:
	SaveSystem.salvar(personagem)


func _material(cor: Color) -> ShaderMaterial:
	# Marco 18: toda a cena usa o cel-shading com contorno.
	return Cfg.criar_material(cor)


# --- Marcos 38–46: painel tático da masmorra ---

func _deve_usar_tatico() -> bool:
	# Encontros reais de masmorra trazem um id; cenas abertas por testes ou
	# por outros fluxos antigos continuam no combate clássico.
	return TIPOS_TATICOS.has(tipo_encontro) and not id_encontro.is_empty() and not invencivel


func _tatico_ativo() -> bool:
	return not estado_tatico.is_empty() and not bool(estado_tatico.get("encerrado", false)) \
		and not _tatico_finalizado


func _iniciar_tatico() -> void:
	dados_taticos = Tatico.carregar_dados()
	if dados_taticos.is_empty():
		return
	var perfil := "agressivo"
	if tipo_encontro == "arena":
		perfil = "comandante"
	elif nivel_inimigo >= 6:
		perfil = "cauteloso"
	var inimigos: Array = [{
		"id": "inimigo_1",
		"nome": nome_inimigo,
		"vida": float(maxi(1, vida_maxima_inimigo)),
		"dano": float(maxi(1, dano_inimigo)),
		"destreza": float(12 + nivel_inimigo * 2),
		"perfil": perfil,
		"xp": maxi(1, recompensa_xp),
		"x": 6,
		"y": 3,
	}]
	estado_tatico = Tatico.criar_estado(personagem, inimigos, {
		"seed": int(Time.get_unix_time_from_system()) + nivel_inimigo * 37,
		"dados": dados_taticos,
		"jogador_x": 0,
		"jogador_y": 3,
	})
	_criar_painel_tatico()
	Tatico.proximo_turno(estado_tatico)
	_tatico_processar_inimigos()
	_tatico_sincronizar()
	rotulo_estado.text = "Combate tático: clique no tabuleiro para mover ou atacar."
	_atualizar_tatico()


func _criar_painel_tatico() -> void:
	var camada := CanvasLayer.new()
	camada.layer = 5
	add_child(camada)
	painel_tatico = PanelContainer.new()
	painel_tatico.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	painel_tatico.offset_left = -392.0
	painel_tatico.offset_right = -12.0
	painel_tatico.offset_top = 78.0
	painel_tatico.offset_bottom = -12.0
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.035, 0.045, 0.06, 0.96)
	estilo.border_color = Color("d9b45a")
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(8)
	painel_tatico.add_theme_stylebox_override("panel", estilo)
	camada.add_child(painel_tatico)
	var margem := MarginContainer.new()
	margem.add_theme_constant_override("margin_left", 10)
	margem.add_theme_constant_override("margin_right", 10)
	margem.add_theme_constant_override("margin_top", 8)
	margem.add_theme_constant_override("margin_bottom", 8)
	painel_tatico.add_child(margem)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 6)
	margem.add_child(coluna)

	var titulo := Label.new()
	titulo.text = "Tabuleiro Tático"
	titulo.add_theme_font_size_override("font_size", 18)
	titulo.add_theme_color_override("font_color", Color("e7c56b"))
	coluna.add_child(titulo)
	rotulo_tatico = Label.new()
	rotulo_tatico.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rotulo_tatico.custom_minimum_size = Vector2(0.0, 72.0)
	coluna.add_child(rotulo_tatico)

	grade_tatica = GridContainer.new()
	grade_tatica.columns = int(Tatico.regra(dados_taticos, "tamanho", 7.0))
	grade_tatica.add_theme_constant_override("h_separation", 2)
	grade_tatica.add_theme_constant_override("v_separation", 2)
	coluna.add_child(grade_tatica)
	botoes_grade.clear()
	var tamanho := int(Tatico.regra(dados_taticos, "tamanho", 7.0))
	for y in tamanho:
		for x in tamanho:
			var botao := Button.new()
			botao.custom_minimum_size = Vector2(38.0, 34.0)
			botao.text = "·"
			botao.pressed.connect(_ao_celula_tatica.bind(x, y))
			grade_tatica.add_child(botao)
			botoes_grade["%d,%d" % [x, y]] = botao

	var acoes := HFlowContainer.new()
	acoes.add_theme_constant_override("h_separation", 4)
	acoes.add_theme_constant_override("v_separation", 4)
	_adicionar_botao_tatico(acoes, "Atacar", _tatico_atacar)
	_adicionar_botao_tatico(acoes, "Defender", _tatico_defender)
	_adicionar_botao_tatico(acoes, "Empurrar", _tatico_empurrar)
	_adicionar_botao_tatico(acoes, "Item", _tatico_usar_item)
	_adicionar_botao_tatico(acoes, "Fugir", _tatico_fugir)
	_adicionar_botao_tatico(acoes, "Negociar", _tatico_negociar)
	_adicionar_botao_tatico(acoes, "Encerrar turno", _tatico_encerrar_turno)
	coluna.add_child(acoes)

	var titulo_habilidades := Label.new()
	titulo_habilidades.text = "Habilidades táticas (clique e depois no alvo)"
	titulo_habilidades.add_theme_font_size_override("font_size", 12)
	coluna.add_child(titulo_habilidades)
	var habilidades := HFlowContainer.new()
	habilidades.add_theme_constant_override("h_separation", 4)
	habilidades.add_theme_constant_override("v_separation", 4)
	for entrada in Tatico.habilidades(dados_taticos):
		if not entrada is Dictionary:
			continue
		var hab: Dictionary = entrada
		var botao := Button.new()
		botao.text = str(hab.get("nome", hab.get("id", "Habilidade")))
		_aplicar_icone_habilidade(botao, hab)
		botao.tooltip_text = "%s\nAlcance %d, área %d, mana %d" % [
			str(hab.get("descricao", "")), int(hab.get("alcance", 1)),
			int(hab.get("area", 0)), roundi(float(hab.get("mana", 0.0))),
		]
		botao.pressed.connect(_selecionar_habilidade_tatica.bind(str(hab.get("id", ""))))
		habilidades.add_child(botao)
	coluna.add_child(habilidades)

	rotulo_mensagem_tatica = Label.new()
	rotulo_mensagem_tatica.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rotulo_mensagem_tatica.add_theme_color_override("font_color", Color("ffe1a8"))
	rotulo_mensagem_tatica.custom_minimum_size = Vector2(0.0, 54.0)
	coluna.add_child(rotulo_mensagem_tatica)


func _adicionar_botao_tatico(pai: Control, texto: String, acao: Callable) -> Button:
	var botao := Button.new()
	botao.text = texto
	botao.pressed.connect(acao)
	pai.add_child(botao)
	return botao


func _selecionar_habilidade_tatica(habilidade_id: String) -> void:
	habilidade_tatica = habilidade_id
	var nome := habilidade_id
	for entrada in Tatico.habilidades(dados_taticos):
		if entrada is Dictionary and str(entrada.get("id", "")) == habilidade_id:
			nome = str(entrada.get("nome", habilidade_id))
	rotulo_mensagem_tatica.text = "Habilidade %s selecionada; clique no alvo." % nome


func _ao_celula_tatica(x: int, y: int) -> void:
	if not _tatico_ativo():
		return
	var atual := Tatico.turno_atual(estado_tatico)
	if atual.is_empty() or str(atual.get("id", "")) != "jogador":
		rotulo_mensagem_tatica.text = "Aguarde o turno dos inimigos."
		return
	var resultado: Dictionary
	if not habilidade_tatica.is_empty():
		resultado = Tatico.usar_habilidade(
			estado_tatico, "jogador", habilidade_tatica, Vector2i(x, y), dados_taticos
		)
		habilidade_tatica = ""
	else:
		var ocupante := Tatico._ocupante(estado_tatico, x, y, "jogador")
		if not ocupante.is_empty() and str(ocupante.get("time", "")) == "inimigo":
			resultado = Tatico.atacar(estado_tatico, "jogador", str(ocupante.get("id", "")))
		else:
			resultado = Tatico.mover(estado_tatico, "jogador", Vector2i(x, y))
	_tatico_aplicar(resultado)


func _tatico_atacar() -> void:
	if not _tatico_ativo():
		return
	var jogador := Tatico._unidade(estado_tatico, "jogador")
	var alvo: Dictionary = {}
	for unidade in estado_tatico.get("unidades", []):
		if not unidade is Dictionary or str(unidade.get("time", "")) != "inimigo":
			continue
		if not Tatico._viva(unidade):
			continue
		if Tatico._distancia(jogador, unidade) <= 1:
			alvo = unidade
			break
	if alvo.is_empty():
		rotulo_mensagem_tatica.text = "Nenhum inimigo adjacente para atacar."
		return
	_tatico_aplicar(Tatico.atacar(estado_tatico, "jogador", str(alvo.get("id", ""))))


func _tatico_defender() -> void:
	if _tatico_ativo():
		_tatico_aplicar(Tatico.defender(estado_tatico, "jogador"))


func _tatico_empurrar() -> void:
	if not _tatico_ativo():
		return
	var jogador := Tatico._unidade(estado_tatico, "jogador")
	for unidade in estado_tatico.get("unidades", []):
		if unidade is Dictionary and str(unidade.get("time", "")) == "inimigo" \
			and Tatico._viva(unidade) and Tatico._distancia(jogador, unidade) <= 1:
			_tatico_aplicar(Tatico.empurrar(estado_tatico, "jogador", str(unidade.get("id", ""))))
			return
	rotulo_mensagem_tatica.text = "Nenhum inimigo adjacente para empurrar."


func _tatico_usar_item() -> void:
	if not _tatico_ativo():
		return
	var item := SistemaInventario.buscar_item(catalogo_itens, ID_POCAO_VIDA)
	var quantidade := int(personagem.get("inventario", {}).get(ID_POCAO_VIDA, 0))
	if item.is_empty() or quantidade <= 0:
		rotulo_mensagem_tatica.text = "Você não tem um preparado de cura."
		return
	if not SistemaInventario.remover_item(personagem, ID_POCAO_VIDA, 1):
		return
	_salvar_personagem()
	_tatico_aplicar(Tatico.usar_item(estado_tatico, "jogador"))


func _tatico_fugir() -> void:
	if _tatico_ativo():
		_tatico_aplicar(Tatico.fugir(estado_tatico, "jogador"))


func _tatico_negociar() -> void:
	if not _tatico_ativo():
		return
	_tatico_aplicar(Tatico.negociar(estado_tatico, "persuasao", personagem, dados_taticos))


func _tatico_encerrar_turno() -> void:
	if not _tatico_ativo():
		return
	Tatico.proximo_turno(estado_tatico)
	_tatico_processar_inimigos()
	_tatico_sincronizar()
	_atualizar_tatico()
	if not _tatico_ativo():
		_tatico_concluir()


func _tatico_processar_inimigos() -> void:
	if not _tatico_ativo():
		return
	for i in 24:
		var atual := Tatico.turno_atual(estado_tatico)
		if atual.is_empty() or str(atual.get("time", "")) == "jogador":
			break
		Tatico.turno_ia(estado_tatico, dados_taticos)
		if bool(estado_tatico.get("encerrado", false)):
			break
		Tatico.proximo_turno(estado_tatico)


func _tatico_aplicar(resultado: Dictionary) -> void:
	rotulo_mensagem_tatica.text = str(resultado.get("texto", ""))
	_tatico_sincronizar()
	_atualizar_tatico()
	if not _tatico_ativo():
		_tatico_concluir()


func _tatico_sincronizar() -> void:
	var jogador := Tatico._unidade(estado_tatico, "jogador")
	if not jogador.is_empty():
		vida_maxima_jogador = maxi(1, roundi(float(jogador.get("vida_maxima", 1.0))))
		vida_jogador = clampi(roundi(float(jogador.get("vida", 0.0))), 0, vida_maxima_jogador)
	var inimigo: Dictionary = {}
	for unidade in estado_tatico.get("unidades", []):
		if unidade is Dictionary and str(unidade.get("time", "")) == "inimigo":
			inimigo = unidade
			break
	if not inimigo.is_empty():
		vida_maxima_inimigo = maxi(1, roundi(float(inimigo.get("vida_maxima", 1.0))))
		vida_inimigo = clampi(roundi(float(inimigo.get("vida", 0.0))), 0, vida_maxima_inimigo)
	_atualizar_barras()


func _atualizar_tatico() -> void:
	if estado_tatico.is_empty() or grade_tatica == null:
		return
	rotulo_tatico.text = Tatico.resumo(estado_tatico)
	var tamanho := int(estado_tatico.get("tamanho", 7))
	for y in tamanho:
		for x in tamanho:
			var chave := "%d,%d" % [x, y]
			var botao: Button = botoes_grade.get(chave)
			if botao == null:
				continue
			var texto := "·"
			var cor := Color("9aa4b2")
			var ocupante := Tatico._ocupante(estado_tatico, x, y)
			if Tatico._obstaculo(estado_tatico, x, y):
				texto = "▦"
				cor = Color("7a6f63")
			else:
				var superf := Tatico.superficie(estado_tatico, x, y)
				match superf:
					"fogo":
						texto = "✹"
						cor = Color("ff8a5c")
					"gelo":
						texto = "❄"
						cor = Color("9fe6ff")
					"agua":
						texto = "≈"
						cor = Color("6fa8ff")
					"veneno":
						texto = "☣"
						cor = Color("9fd66f")
					"lama":
						texto = "▒"
						cor = Color("a68a5c")
					"sombra":
						texto = "◒"
						cor = Color("9d8ec9")
				if Tatico._elevado(estado_tatico, x, y) and texto == "·":
					texto = "▲"
					cor = Color("c8b98a")
			if not ocupante.is_empty():
				if str(ocupante.get("id", "")) == "jogador":
					texto = "@"
					cor = Color("7fd6ff")
				elif bool(ocupante.get("rendido", false)):
					texto = "R"
					cor = Color("c8c8c8")
				elif bool(ocupante.get("caido", false)):
					texto = "†"
					cor = Color("8a5a5a")
				else:
					texto = "E"
					cor = Color("ff8a7a")
			botao.text = texto
			botao.add_theme_color_override("font_color", cor)
			botao.tooltip_text = "Célula (%d,%d)%s" % [
				x, y, (" — obstáculo" if Tatico._obstaculo(estado_tatico, x, y) else "")
			]


func _tatico_concluir() -> void:
	if _tatico_finalizado:
		return
	_tatico_finalizado = true
	var resultado := Tatico.resultado(estado_tatico)
	_tatico_sincronizar()
	if bool(resultado.get("fuga", false)):
		_salvar_personagem()
		rotulo_estado.text = "Você escapa do encontro."
		await get_tree().create_timer(0.8).timeout
		get_tree().change_scene_to_file(cena_retorno)
		return
	if bool(resultado.get("vitoria", false)):
		recompensa_xp = maxi(1, int(resultado.get("xp", recompensa_xp)))
		rotulo_estado.text = "O tabuleiro está vencido. Recompensa: %d XP." % recompensa_xp
		if bool(resultado.get("negociado", false)):
			rotulo_estado.text = "Rendição aceita: a masmorra recorda sua misericórdia."
		_finalizar_combate(true, true)
	else:
		vida_jogador = 0
		rotulo_estado.text = "O tabuleiro foi perdido."
		_finalizar_combate(false, true)
