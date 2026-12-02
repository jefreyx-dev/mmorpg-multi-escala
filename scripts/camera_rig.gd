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
	if _nivel_guardado >= 0:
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
	_distancia_atual = lerpf(_distancia_atual, n["distancia"], t)
	_angulo_atual = lerpf(_angulo_atual, n["angulo"], t)
	_aplicar_zoom()


# Posiciona a câmera: inclina o pivô e afasta a câmera pelo eixo Z local.
func _aplicar_zoom() -> void:
	_pivo.rotation.x = deg_to_rad(-_angulo_atual)
	_camera.position = Vector3(0.0, 0.0, _distancia_atual)
