# Câmera 3/4 (isométrica) que segue o alvo suavemente e dá zoom em 3 níveis.
# Marco 10: zoom automático de perfil, exclusivo da tela de atributos (tecla C).
extends Node3D

const Cfg = preload("res://data/game_config.gd")

var alvo: Node3D                         # Quem a câmera segue (definido pelo main.gd)
var nivel := Cfg.NIVEL_ZOOM_INICIAL      # 0 = próximo, 1 = médio, 2 = afastado

var _pivo: Node3D                        # Controla a inclinação (ângulo vertical)
var _camera: Camera3D                    # Câmera de fato, afastada do pivô
var _distancia_atual := 16.0
var _angulo_atual := 45.0

# --- Zoom de perfil (Marco 10) ---
# nivel_guardado guarda o zoom escolhido pelo jogador. -1 significa "fora da ficha".
var _nivel_guardado := -1
var _deslocamento := Vector3.ZERO        # Deslocamento lateral atual (suavizado)
var _deslocamento_alvo := Vector3.ZERO   # Para onde o deslocamento deve ir

# --- Zoom de coleta (Marco 13A revisado) ---
# A câmera fica do outro lado do nó, na mesma linha personagem → objeto.
# O espectador vê o personagem de frente, com o objeto entre os dois.
var _zoom_coleta_ativo := false
var _alvo_guardado: Node3D = null
var _giro_guardado := 0.0
var _foco_temporario: Node3D = null

# --- Zoom de pesca ---
# DIFERENTE da coleta: não vira a câmera. O jogador fica de costas para o
# espectador e o ponto de pesca fica na frente dele.
var _zoom_pesca_ativo := false

# --- Zoom da prece ---
# Igual ao da coleta: a câmera fica além do altar, no eixo
# personagem → altar, vendo o personagem de frente e ajoelhado.
var _zoom_prece_ativo := false

# --- Zoom da base (Marco 19) ---
# O painel da base usa o nível médio (1), sem deslocamento lateral.
var _zoom_base_ativo := false
var _nivel_base_guardado := -1

# --- Zoom da Sala de Log (Marco 20) ---
# O painel mira o diorama e usa o zoom máximo (aproximado, nível 0).
var _zoom_log_ativo := false
var _nivel_log_guardado := -1

# --- Zoom do Reino / RTS (Marco 23) ---
# O painel do reino mira a base do Deus com uma câmera alta e afastada,
# lembrando a visão de um RTS. Guarda o nível para devolver ao fechar.
var _zoom_reino_ativo := false
var _nivel_reino_guardado := -1
var _angulo_reino_forcado := -1.0


func _ready() -> void:
	rotation_degrees.y = Cfg.CAMERA_GUINADA      # Giro fixo estilo isométrico

	_pivo = Node3D.new()
	add_child(_pivo)

	_camera = Camera3D.new()
	_camera.fov = Cfg.CAMERA_FOV
	_pivo.add_child(_camera)
	_camera.make_current()

	# Começa já no nível inicial e colada no alvo (sem "voar" na primeira tela).
	var n: Dictionary = Cfg.NIVEIS_ZOOM[nivel]
	_distancia_atual = n["distancia"]
	_angulo_atual = n["angulo"]
	if alvo:
		global_position = alvo.global_position + Vector3(0.0, Cfg.ALTURA_FOCO, 0.0)
	_aplicar_zoom()


# Roda do mouse: para cima aproxima, para baixo afasta (um nível por "clique").
func _unhandled_input(event: InputEvent) -> void:
	# Durante a ficha o zoom fica travado para não perder o nível salvo.
	# A Sala de Log e o Reino também travam a roda enquanto estão abertos.
	if _nivel_guardado >= 0 or _zoom_log_ativo or _zoom_reino_ativo:
		return
	var botao := event as InputEventMouseButton
	if botao == null or not botao.pressed:
		return
	if botao.button_index == MOUSE_BUTTON_WHEEL_UP:
		nivel = maxi(nivel - 1, 0)
	elif botao.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		nivel = mini(nivel + 1, Cfg.NIVEIS_ZOOM.size() - 1)


# Chamado pelo main.gd quando a ficha de atributos (C) abre.
# Guarda o nível atual e aproxima a câmera; se já estiver no modo perfil, não faz nada.
func entrar_zoom_perfil() -> void:
	# Se a base estava com o zoom médio, devolve o nível do jogador antes
	# de guardar o nível para a ficha. Assim os dois modos não se misturam.
	if _zoom_base_ativo:
		sair_zoom_base()
	if _zoom_log_ativo:
		sair_zoom_log()
	if _nivel_guardado >= 0:
		return
	_nivel_guardado = nivel
	nivel = Cfg.NIVEL_ZOOM_PERFIL
	_deslocamento_alvo = Vector3(-Cfg.DESLOCAMENTO_PERFIL, 0.0, 0.0)


# Chamado quando a ficha fecha ou quando outra tela (K/I) assume.
# Devolve exatamente o nível de zoom que o jogador tinha antes.
func sair_zoom_perfil() -> void:
	if _nivel_guardado < 0:
		return
	nivel = _nivel_guardado
	_nivel_guardado = -1
	_deslocamento_alvo = Vector3.ZERO


# Base e farm (Marco 19): abre o painel no zoom médio, guardando o nível
# que o jogador tinha escolhido. Não entra se outro zoom já estiver ativo.
func entrar_zoom_base() -> void:
	if _zoom_base_ativo or _zoom_log_ativo or _zoom_coleta_ativo or _zoom_pesca_ativo or _zoom_prece_ativo or _nivel_guardado >= 0:
		return
	_zoom_base_ativo = true
	_nivel_base_guardado = nivel
	nivel = 1
	_deslocamento_alvo = Vector3.ZERO


func sair_zoom_base() -> void:
	if not _zoom_base_ativo:
		return
	_zoom_base_ativo = false
	nivel = _nivel_base_guardado if _nivel_base_guardado >= 0 else nivel
	_nivel_base_guardado = -1
	_deslocamento_alvo = Vector3.ZERO


# Sala de Log (Marco 20): zoom máximo (aproximado) para apresentar o
# diorama. A câmera mira o ponto do diorama, não o personagem.
func entrar_zoom_log(ponto: Vector3) -> void:
	if _zoom_log_ativo or _zoom_base_ativo or _zoom_coleta_ativo or _zoom_pesca_ativo or _zoom_prece_ativo or _nivel_guardado >= 0:
		return
	if alvo == null:
		return
	_zoom_log_ativo = true
	_nivel_log_guardado = nivel
	_alvo_guardado = alvo
	_foco_temporario = Node3D.new()
	var pai := get_parent()
	if pai != null:
		pai.add_child(_foco_temporario)
	else:
		add_child(_foco_temporario)
	_foco_temporario.global_position = ponto
	alvo = _foco_temporario
	nivel = 0
	_deslocamento_alvo = Vector3.ZERO


func sair_zoom_log() -> void:
	if not _zoom_log_ativo:
		return
	_zoom_log_ativo = false
	nivel = _nivel_log_guardado if _nivel_log_guardado >= 0 else nivel
	_nivel_log_guardado = -1
	alvo = _alvo_guardado
	_alvo_guardado = null
	if is_instance_valid(_foco_temporario):
		_foco_temporario.queue_free()
	_foco_temporario = null


# Reino / RTS (Marco 23): visão alta e afastada sobre a base do Deus.
# Reaproveita o foco temporário da Sala de Log, mas com o nível do mapa e
# um ângulo quase de cima para dar a leitura de estratégia.
func entrar_zoom_reino(ponto: Vector3) -> void:
	if _zoom_reino_ativo or _zoom_log_ativo or _zoom_base_ativo or _zoom_coleta_ativo \
			or _zoom_pesca_ativo or _zoom_prece_ativo or _nivel_guardado >= 0:
		return
	if alvo == null:
		return
	_zoom_reino_ativo = true
	_nivel_reino_guardado = nivel
	_alvo_guardado = alvo
	_foco_temporario = Node3D.new()
	var pai := get_parent()
	if pai != null:
		pai.add_child(_foco_temporario)
	else:
		add_child(_foco_temporario)
	_foco_temporario.global_position = ponto
	alvo = _foco_temporario
	nivel = 3
	_angulo_reino_forcado = 78.0
	_deslocamento_alvo = Vector3.ZERO


func sair_zoom_reino() -> void:
	if not _zoom_reino_ativo:
		return
	_zoom_reino_ativo = false
	nivel = _nivel_reino_guardado if _nivel_reino_guardado >= 0 else nivel
	_nivel_reino_guardado = -1
	_angulo_reino_forcado = -1.0
	alvo = _alvo_guardado
	_alvo_guardado = null
	if is_instance_valid(_foco_temporario):
		_foco_temporario.queue_free()
	_foco_temporario = null


# Aproxima a câmera no lado oposto ao personagem, além do objeto.
# Assim o personagem encara a câmera e o nó fica entre os dois.
func entrar_zoom_coleta(objeto: Node3D) -> void:
	if _zoom_coleta_ativo or _zoom_log_ativo or _zoom_pesca_ativo or _zoom_prece_ativo or alvo == null or objeto == null:
		return
	_zoom_coleta_ativo = true
	_nivel_guardado = nivel
	_alvo_guardado = alvo
	_giro_guardado = rotation.y
	var meio := (alvo.global_position + objeto.global_position) * 0.5
	# O ALTURA_FOCO do _process já sobe o olhar; aqui basta o chão.
	meio.y = 0.0
	_foco_temporario = Node3D.new()
	var pai := get_parent()
	if pai != null:
		pai.add_child(_foco_temporario)
	else:
		add_child(_foco_temporario)
	_foco_temporario.global_position = meio
	alvo = _foco_temporario
	var direcao := objeto.global_position - _alvo_guardado.global_position
	direcao.y = 0.0
	if direcao.length_squared() < 0.0001:
		direcao = Vector3(0.0, 0.0, 1.0)
	# A câmera fica no eixo personagem → objeto, além do objeto.
	rotation.y = atan2(direcao.x, direcao.z)
	nivel = Cfg.NIVEL_ZOOM_PERFIL
	_deslocamento_alvo = Vector3.ZERO


func sair_zoom_coleta() -> void:
	if not _zoom_coleta_ativo:
		return
	_zoom_coleta_ativo = false
	nivel = _nivel_guardado if _nivel_guardado >= 0 else nivel
	_nivel_guardado = -1
	rotation.y = _giro_guardado
	alvo = _alvo_guardado
	_alvo_guardado = null
	if is_instance_valid(_foco_temporario):
		_foco_temporario.queue_free()
	_foco_temporario = null


# Aproxima a câmera no ponto entre jogador e água, SEM virar a câmera.
# O jogador continua de costas para o espectador, olhando para a água.
func entrar_zoom_pesca(objeto: Node3D) -> void:
	if _zoom_pesca_ativo or _zoom_log_ativo or _zoom_coleta_ativo or _zoom_prece_ativo or alvo == null or objeto == null:
		return
	_zoom_pesca_ativo = true
	_nivel_guardado = nivel
	_alvo_guardado = alvo
	# Não há _giro_guardado aqui de propósito: rotation.y não é mudado.
	var meio := (alvo.global_position + objeto.global_position) * 0.5
	meio.y = 0.0
	_foco_temporario = Node3D.new()
	var pai := get_parent()
	if pai != null:
		pai.add_child(_foco_temporario)
	else:
		add_child(_foco_temporario)
	_foco_temporario.global_position = meio
	alvo = _foco_temporario
	nivel = Cfg.NIVEL_ZOOM_PERFIL
	_deslocamento_alvo = Vector3.ZERO


func sair_zoom_pesca() -> void:
	if not _zoom_pesca_ativo:
		return
	_zoom_pesca_ativo = false
	nivel = _nivel_guardado if _nivel_guardado >= 0 else nivel
	_nivel_guardado = -1
	# rotation.y não é restaurado: ele nunca foi mudado na pesca.
	alvo = _alvo_guardado
	_alvo_guardado = null
	if is_instance_valid(_foco_temporario):
		_foco_temporario.queue_free()
	_foco_temporario = null


# Prece: mesma linha da coleta (câmera além do altar, personagem de frente),
# para o jogador ver a personagem ajoelhada diante da divindade.
func entrar_zoom_prece(objeto: Node3D) -> void:
	if _zoom_prece_ativo or _zoom_log_ativo or _zoom_coleta_ativo or _zoom_pesca_ativo or alvo == null or objeto == null:
		return
	_zoom_prece_ativo = true
	_nivel_guardado = nivel
	_alvo_guardado = alvo
	_giro_guardado = rotation.y
	var meio := (alvo.global_position + objeto.global_position) * 0.5
	meio.y = 0.0
	_foco_temporario = Node3D.new()
	var pai := get_parent()
	if pai != null:
		pai.add_child(_foco_temporario)
	else:
		add_child(_foco_temporario)
	_foco_temporario.global_position = meio
	alvo = _foco_temporario
	var direcao := objeto.global_position - _alvo_guardado.global_position
	direcao.y = 0.0
	if direcao.length_squared() < 0.0001:
		direcao = Vector3(0.0, 0.0, 1.0)
	rotation.y = atan2(direcao.x, direcao.z)
	nivel = Cfg.NIVEL_ZOOM_PERFIL
	_deslocamento_alvo = Vector3.ZERO


func sair_zoom_prece() -> void:
	if not _zoom_prece_ativo:
		return
	_zoom_prece_ativo = false
	nivel = _nivel_guardado if _nivel_guardado >= 0 else nivel
	_nivel_guardado = -1
	rotation.y = _giro_guardado
	alvo = _alvo_guardado
	_alvo_guardado = null
	if is_instance_valid(_foco_temporario):
		_foco_temporario.queue_free()
	_foco_temporario = null


func _process(delta: float) -> void:
	# Seguimento suave (independe do FPS graças ao exp()).
	if alvo:
		var meta := alvo.global_position + Vector3(0.0, Cfg.ALTURA_FOCO, 0.0)
		# Deslocamento lateral em espaço local, para o personagem sair de trás do painel.
		meta += global_transform.basis * _deslocamento
		global_position = global_position.lerp(meta, 1.0 - exp(-Cfg.SUAVIDADE_SEGUIR * delta))

	# Deslocamento do perfil (suave, para não "pular" ao abrir/fechar a ficha).
	var t_deslocamento := 1.0 - exp(-Cfg.SUAVIDADE_ZOOM_PERFIL * delta)
	_deslocamento = _deslocamento.lerp(_deslocamento_alvo, t_deslocamento)

	# Transição suave de distância e ângulo até o nível escolhido.
	var n: Dictionary = Cfg.NIVEIS_ZOOM[nivel]
	var t := 1.0 - exp(-Cfg.SUAVIDADE_ZOOM * delta)
	var angulo_alvo := float(n["angulo"])
	if _angulo_reino_forcado >= 0.0:
		angulo_alvo = _angulo_reino_forcado
	_distancia_atual = lerpf(_distancia_atual, float(n["distancia"]), t)
	_angulo_atual = lerpf(_angulo_atual, angulo_alvo, t)
	_aplicar_zoom()


# Posiciona a câmera: inclina o pivô e afasta a câmera pelo eixo Z local.
func _aplicar_zoom() -> void:
	_pivo.rotation.x = deg_to_rad(-_angulo_atual)
	_camera.position = Vector3(0.0, 0.0, _distancia_atual)
