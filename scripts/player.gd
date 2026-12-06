# Personagem jogador: modelo animado do Quaternius que anda com WASD/setas
# ou clicando no chão. A colisão continua sendo uma cápsula invisível.
extends CharacterBody3D

const Cfg = preload("res://data/game_config.gd")
const Animado = preload("res://scripts/animated_character.gd")
const EquipVisual = preload("res://scripts/equipment_visual.gd")
const GeradorPlaneta = preload("res://scripts/planet_generator.gd")

var _destino := Vector3.ZERO            # Ponto clicado no chão
var _indo_para_destino := false         # Está andando até o ponto clicado?
var _tempo_travado := 0.0               # Detecta quando bate em obstáculo e para
var _marcador: MeshInstance3D           # Marcador visual do ponto clicado
var interacao_bloqueada := false        # Ficha/habilidades/inventário abertos
var multiplicador_velocidade := 1.0     # Passiva racial (fadas +12%)
# Marco de teste: V liga a super velocidade de exploração (×4).
var multiplicador_teste := 1.0
# Mapa procedural: o spawn de verdade (centro da cidade inicial), definido
# pelo main.gd. É para cá que o jogador volta se cair do mapa.
var posicao_inicial := Vector3(0.0, 2.05, 0.0)
# Marco 13A revisado: durante a coleta o personagem encara o objeto.
var _ponto_olhar := Vector3.ZERO
var _tem_ponto_olhar := false
# Prece: o personagem ajoelha de frente para o altar (visual apenas; a
# colisão continua de pé para não afundar no chão).
var ajoelhado := false
var _corpo: Node3D
# Gênero e raça usados para escolher o modelo Quaternius.
# O main.gd define antes de adicionar o jogador à árvore.
var genero_visual := "Masculino"
var raca_visual := "humanos"
var _animado: Node3D
# Estábulo e montaria (Marco 20): visual simples e multiplicador de velocidade.
var multiplicador_montaria := 1.0
var _montaria_visual: Node3D
var _montaria_partes: Array[MeshInstance3D] = []


func _ready() -> void:
	# Colisão: o jogador é da camada "jogador" e colide com chão e obstáculos.
	collision_layer = Cfg.CAMADA_JOGADOR
	collision_mask = Cfg.CAMADA_CHAO | Cfg.CAMADA_OBSTACULOS
	# Mapa procedural: o terreno tem degraus de 1 m a cada 4 m. O
	# floor_snap padrão (0,1 m) soltava o jogador do chão a cada
	# descida e ele caía/flutuava — 0,5 m mantém ele grudado na ladeira.
	floor_snap_length = 0.5

	# Corpo animado (Quaternius): o modelo e o AnimationPlayer ficam neste
	# nó. A colisão abaixo continua sendo a cápsula invisível.
	var visual := Animado.new()
	visual.name = "VisualJogador"
	add_child(visual)
	_corpo = visual
	_animado = visual
	if not visual.configurar_raca(raca_visual, genero_visual, 1.0):
		# Fallback mínimo: se o GLB não carregar, o jogo continua jogável.
		var marcador := MeshInstance3D.new()
		var caixa := BoxMesh.new()
		caixa.size = Vector3(0.55, 1.7, 0.35)
		marcador.mesh = caixa
		marcador.material_override = Cfg.criar_material(Color("3b6fd4"))
		marcador.position.y = 0.85
		visual.add_child(marcador)

	_construir_montaria()

	# Forma de colisão da cápsula.
	var colisao := CollisionShape3D.new()
	var forma := CapsuleShape3D.new()
	forma.radius = 0.4
	forma.height = 1.8
	colisao.shape = forma
	colisao.position.y = 0.9
	add_child(colisao)

	# Marcador do clique (disco amarelo achatado). top_level = ignora a posição do jogador.
	_marcador = MeshInstance3D.new()
	var disco := CylinderMesh.new()
	disco.top_radius = 0.4
	disco.bottom_radius = 0.4
	disco.height = 0.05
	disco.radial_segments = 8
	_marcador.mesh = disco
	_marcador.material_override = Cfg.criar_material(Color("ffd23f"))
	add_child(_marcador)
	_marcador.top_level = true
	_marcador.visible = false


func _construir_montaria() -> void:
	var raiz := Node3D.new()
	raiz.name = "MontariaVisual"
	raiz.visible = false
	add_child(raiz)
	_montaria_visual = raiz

	var corpo := MeshInstance3D.new()
	var caixa := BoxMesh.new()
	caixa.size = Vector3(1.1, 0.5, 2.0)
	corpo.mesh = caixa
	corpo.position = Vector3(0.0, 0.55, 0.05)
	raiz.add_child(corpo)
	_montaria_partes.append(corpo)

	var cabeca := MeshInstance3D.new()
	var caixa_cabeca := BoxMesh.new()
	caixa_cabeca.size = Vector3(0.55, 0.55, 0.7)
	cabeca.mesh = caixa_cabeca
	cabeca.position = Vector3(0.0, 1.0, -1.05)
	raiz.add_child(cabeca)
	_montaria_partes.append(cabeca)

	var xs := PackedFloat32Array([-0.38, 0.38])
	var zs := PackedFloat32Array([-0.65, 0.65])
	for x in xs:
		for z in zs:
			var perna := MeshInstance3D.new()
			var caixa_perna := BoxMesh.new()
			caixa_perna.size = Vector3(0.16, 0.55, 0.16)
			perna.mesh = caixa_perna
			perna.position = Vector3(x, 0.27, z)
			raiz.add_child(perna)
			_montaria_partes.append(perna)
	_aplicar_cor_montaria(Color("8a5a33"))


func _aplicar_cor_montaria(cor: Color) -> void:
	for parte in _montaria_partes:
		parte.material_override = Cfg.criar_material(cor)


# Chamado pelo main.gd ao montar/desmontar. O visual é só decoração:
# a colisão continua a mesma cápsula de sempre.
func definir_montaria(ativa: bool, cor: Color = Color("8a5a33")) -> void:
	if _montaria_visual != null:
		_montaria_visual.visible = ativa
	_aplicar_cor_montaria(cor)


# Teste de exploração: liga/desliga a super velocidade. Devolve true quando ligada.
func alternar_velocidade_teste() -> bool:
	if multiplicador_teste > 1.0:
		multiplicador_teste = 1.0
	else:
		multiplicador_teste = Cfg.VELOCIDADE_TESTE_MULTIPLICADOR
	return multiplicador_teste > 1.0


# Chamado pelo main.gd ao abrir/fechar C, K ou I.
# Trava o movimento e faz o personagem olhar para a câmera.
func definir_interacao_ativa(ativa: bool) -> void:
	interacao_bloqueada = ativa
	if ativa:
		_indo_para_destino = false
		velocity.x = 0.0
		velocity.z = 0.0
		_marcador.visible = false
	else:
		_tem_ponto_olhar = false


# Faz o personagem encarar um ponto do mundo (usado na coleta).
func definir_olhar_para(ponto: Vector3) -> void:
	_ponto_olhar = ponto
	_tem_ponto_olhar = true


func limpar_olhar() -> void:
	_tem_ponto_olhar = false


# Ajoelha no santuário usando a animação de agachamento do Quaternius,
# sem mexer na colisão. Ao levantar, volta ao idle.
func definir_ajoelhado(ativo: bool) -> void:
	ajoelhado = ativo
	if _animado != null:
		if ativo:
			_animado.call("tocar_ajoelhado")
		else:
			_animado.call("tocar_idle")


# Escolhe a animação de acordo com o estado. "correndo" usa Sprint; o
# padrão é Walk. Ajoelhado tem prioridade (prece).
func _atualizar_animacao(movendo: bool, correndo: bool) -> void:
	if _animado == null:
		return
	if ajoelhado:
		_animado.call("tocar_ajoelhado")
	elif movendo:
		_animado.call("tocar_movimento", correndo)
	else:
		_animado.call("tocar_idle")


# Marco 47: o combate de ação no mundo usa as animações do modelo Quaternius.
# São wrappers públicos para o main.gd não depender do nó interno _animado.
func tocar_ataque(rapido: bool = false) -> void:
	if _animado != null:
		_animado.call("tocar_ataque", rapido)


func tocar_dano() -> void:
	if _animado != null:
		_animado.call("tocar_dano")


func tocar_morte() -> void:
	if _animado != null:
		_animado.call("tocar_morte")


func tocar_idle() -> void:
	if _animado != null:
		_animado.call("tocar_idle")


# Marco 32: prende as peças visuais do equipamento ao esqueleto do modelo.
# Retorna um resumo (tipo de arma, armadura, acessório) para a UI/teste.
func atualizar_equipamento_visual(personagem: Dictionary, catalogo: Dictionary) -> Dictionary:
	if _animado == null:
		return {}
	return EquipVisual.aplicar(_animado, personagem, catalogo)


# Clique esquerdo no chão = definir novo destino.
func _unhandled_input(event: InputEvent) -> void:
	if interacao_bloqueada:
		return
	var clique := event as InputEventMouseButton
	if clique and clique.pressed and clique.button_index == MOUSE_BUTTON_LEFT:
		_definir_destino_pelo_mouse(clique.position)


func _definir_destino_pelo_mouse(posicao_tela: Vector2) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	# Raio da câmera através do ponto clicado; só colide com a camada do chão.
	# O y do destino já vem do raycast no terreno gerado (não é zerado):
	# é ele que faz o clique funcionar em colinas e montanhas.
	var origem := camera.project_ray_origin(posicao_tela)
	var fim := origem + camera.project_ray_normal(posicao_tela) * 1000.0
	var consulta := PhysicsRayQueryParameters3D.create(origem, fim, Cfg.CAMADA_CHAO)
	var resultado := get_world_3d().direct_space_state.intersect_ray(consulta)
	if resultado.is_empty():
		return
	_destino = resultado["position"]
	_indo_para_destino = true
	_tempo_travado = 0.0
	_marcador.global_position = _destino + Vector3(0.0, 0.03, 0.0)
	_marcador.visible = true


func _physics_process(delta: float) -> void:
	# Com uma aba aberta o personagem fica parado, encarando a câmera.
	if interacao_bloqueada:
		_indo_para_destino = false
		velocity.x = 0.0
		velocity.z = 0.0
		if is_on_floor():
			velocity.y = 0.0
		else:
			velocity.y -= Cfg.GRAVIDADE * delta
		if _tem_ponto_olhar:
			_olhar_para_ponto(_ponto_olhar, delta)
		else:
			_olhar_para_camera(delta)
		move_and_slide()
		_atualizar_animacao(false, false)
		_marcador.visible = false
		return

	var direcao := Vector3.ZERO
	var entrada := Input.get_vector("mover_esquerda", "mover_direita", "mover_frente", "mover_tras")

	if entrada.length() > 0.01:
		# WASD tem prioridade e cancela o clique. O movimento é relativo à câmera.
		_indo_para_destino = false
		var camera := get_viewport().get_camera_3d()
		if camera:
			var direita := camera.global_basis.x
			var frente_tras := camera.global_basis.z
			direita.y = 0.0
			frente_tras.y = 0.0
			direcao = (direita.normalized() * entrada.x + frente_tras.normalized() * entrada.y).normalized()
	elif _indo_para_destino:
		var ate_destino := _destino - global_position
		ate_destino.y = 0.0
		if ate_destino.length() < 0.15:
			_indo_para_destino = false          # Chegou
		else:
			direcao = ate_destino.normalized()

	# Aceleração suave no plano horizontal.
	var alvo := direcao * Cfg.VELOCIDADE_JOGADOR * multiplicador_velocidade * multiplicador_teste * multiplicador_montaria
	velocity.x = move_toward(velocity.x, alvo.x, Cfg.ACELERACAO_JOGADOR * delta)
	velocity.z = move_toward(velocity.z, alvo.z, Cfg.ACELERACAO_JOGADOR * delta)

	# Gravidade.
	if is_on_floor():
		velocity.y = 0.0
	else:
		velocity.y -= Cfg.GRAVIDADE * delta

	# Gira o corpo suavemente para a direção do movimento (frente = -Z).
	if direcao.length() > 0.01:
		var angulo_alvo := atan2(-direcao.x, -direcao.z)
		rotation.y = lerp_angle(rotation.y, angulo_alvo, clampf(Cfg.VELOCIDADE_GIRO * delta, 0.0, 1.0))

	move_and_slide()

	# Animação de exploração: idle parado, walk andando e sprint em
	# super velocidade/montaria. O limiar evita piscar entre clipes.
	var velocidade_horizontal := Vector2(velocity.x, velocity.z).length()
	var movendo := velocidade_horizontal > 0.15
	var correndo := multiplicador_teste > 1.0 or multiplicador_montaria > 1.0 \
		or velocidade_horizontal > Cfg.VELOCIDADE_JOGADOR * 1.4
	_atualizar_animacao(movendo, correndo)

	# Se o clique levou a um obstáculo e ele ficou parado, desiste do destino.
	if _indo_para_destino:
		var real := get_real_velocity()
		if Vector2(real.x, real.z).length() < 0.5:
			_tempo_travado += delta
			if _tempo_travado > 0.4:
				_indo_para_destino = false
		else:
			_tempo_travado = 0.0
	_marcador.visible = _indo_para_destino

	# Segurança: se cair do mapa, volta ao início (cidade inicial).
	# Mapa procedural: o chão aqui tem altura, então o limite é relativo
	# ao terreno, não um -20 fixo.
	if global_position.y < GeradorPlaneta.altura(global_position.x, global_position.z) - 20.0:
		global_position = Vector3(posicao_inicial.x, GeradorPlaneta.altura(posicao_inicial.x, posicao_inicial.z) + 0.05, posicao_inicial.z)
		velocity = Vector3.ZERO


# Gira o personagem para encarar a câmera no plano horizontal.
func _olhar_para_camera(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var para_camera := camera.global_position - global_position
	para_camera.y = 0.0
	if para_camera.length_squared() < 0.0001:
		return
	# Mesma convenção do movimento: a frente do corpo é -Z.
	var angulo_alvo := atan2(-para_camera.x, -para_camera.z)
	rotation.y = lerp_angle(rotation.y, angulo_alvo, clampf(Cfg.VELOCIDADE_GIRO * delta, 0.0, 1.0))


# Gira o personagem para encarar um ponto fixo (objeto da coleta).
func _olhar_para_ponto(ponto: Vector3, delta: float) -> void:
	var direcao := ponto - global_position
	direcao.y = 0.0
	if direcao.length_squared() < 0.0001:
		return
	var angulo_alvo := atan2(-direcao.x, -direcao.z)
	rotation.y = lerp_angle(rotation.y, angulo_alvo, clampf(Cfg.VELOCIDADE_GIRO * delta, 0.0, 1.0))
