# Voo da nave em terceira pessoa (Marco 26).
# Cena autônoma, no estilo Everspace: a nave fica no centro da ação, a
# câmera persegue por trás e o jogador acelera, freia, gira, inclina e
# usa boost. O planeta Vale de Aether é gerado pelo mesmo planet_generator
# da Fase 1, mas com uma textura menor para o voo ser leve.
# Esc volta ao Main.tscn e registra a viagem no save.
extends Node3D

const Cfg = preload("res://data/game_config.gd")
const Estilo = preload("res://scripts/visual_style.gd")
const GeradorPlaneta = preload("res://scripts/planet_generator.gd")
const SaveSystem = preload("res://scripts/save_system.gd")
const Nave = preload("res://scripts/ship_system.gd")
const CENA_MUNDO := "res://scenes/Main.tscn"
const CENA_MAPA := "res://scenes/GalaxyMap.tscn"

const RAIO_PLANETA := 90.0
const TEXTURA_LARGURA := 128
const TEXTURA_ALTURA := 64
const SEGMENTOS_ESFERA := 64
const ANEIS_ESFERA := 32
const SENSIBILIDADE_MOUSE := 0.16
const SUAVIZACAO_CAMERA := 5.0
const INCLINACAO_MAXIMA := 55.0
const TEMPO_AVISO := 3.5

var personagem: Dictionary = {}
var dados_nave: Dictionary = {}
var _nave: Node3D
var _modelo: Node3D
var _camera: Camera3D
var _planeta: Node3D
var _farol_nucleo: Node3D
var _luz_motor: OmniLight3D
var _chamas: Array[MeshInstance3D] = []

var _velocidade := 0.0
var _velocidade_maxima := 34.0
var _velocidade_boost := 82.0
var _aceleracao := 24.0
var _freio := 46.0
var _giro := 64.0
var _distancia_camera := 11.0
var _altura_camera := 3.4
var _limite_espaco := 1200.0
var _limite_orbita := 24.0

var _yaw := 35.0
var _pitch := -8.0
var _roll := 0.0
var _em_boost := false
var _distancia_percorrida := 0.0
var _velocidade_maxima_atingida := 0.0
var _viagem_registrada := false
var _saindo := false
var _tempo_aviso := 0.0

var _rotulo_velocidade: Label
var _rotulo_controles: Label
var _rotulo_info: Label
var _rotulo_aviso: Label
var _reticeulo: Label


func _ready() -> void:
	personagem = SaveSystem.carregar()
	dados_nave = Nave.carregar_dados()
	Nave.normalizar_personagem(personagem)
	if personagem.is_empty() or not Nave.disponivel(personagem):
		call_deferred("_voltar_sem_nave")
		return
	_configurar_parametros()
	_criar_ambiente()
	_criar_planeta()
	_criar_estrelas()
	_criar_farol_nucleo()
	_criar_nave()
	_criar_camera()
	_criar_hud()
	_atualizar_hud(0.0)


func _configurar_parametros() -> void:
	var info := Nave.nave(dados_nave)
	_velocidade_maxima = maxf(1.0, float(info.get("velocidade", 34.0)))
	_velocidade_boost = maxf(_velocidade_maxima, float(info.get("velocidade_boost", 82.0)))
	_aceleracao = maxf(1.0, float(info.get("aceleracao", 24.0)))
	_freio = maxf(1.0, float(info.get("freio", 46.0)))
	_giro = maxf(1.0, float(info.get("giro", 64.0)))
	_distancia_camera = maxf(2.0, float(info.get("distancia_camera", 11.0)))
	_altura_camera = float(info.get("altura_camera", 3.4))
	_limite_espaco = maxf(300.0, Nave.regra(dados_nave, "limite_espaco", 1200.0))
	_limite_orbita = maxf(5.0, Nave.regra(dados_nave, "limite_orbita", 24.0))
	_yaw = Nave.regra(dados_nave, "yaw_inicial", 35.0)
	_pitch = Nave.regra(dados_nave, "pitch_inicial", -8.0)


func _criar_ambiente() -> void:
	var ambiente := Environment.new()
	ambiente.background_mode = Environment.BG_COLOR
	ambiente.background_color = Color(0.004, 0.006, 0.016)
	ambiente.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambiente.ambient_light_color = Color(0.35, 0.45, 0.65)
	ambiente.ambient_light_energy = 0.32
	ambiente.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var mundo := WorldEnvironment.new()
	mundo.name = "AmbienteEspacial"
	mundo.environment = ambiente
	add_child(mundo)

	var sol := DirectionalLight3D.new()
	sol.name = "Sol"
	sol.rotation_degrees = Vector3(-32.0, -42.0, 0.0)
	sol.light_energy = 1.2
	sol.shadow_enabled = false
	add_child(sol)


func _criar_planeta() -> void:
	_planeta = Node3D.new()
	_planeta.name = "PlanetaValeDeAether"
	add_child(_planeta)

	var esfera := SphereMesh.new()
	esfera.radius = RAIO_PLANETA
	esfera.height = RAIO_PLANETA * 2.0
	esfera.radial_segments = SEGMENTOS_ESFERA
	esfera.rings = ANEIS_ESFERA
	var material := StandardMaterial3D.new()
	material.albedo_texture = _gerar_textura_planeta()
	material.roughness = 1.0
	material.metallic_specular = 0.0
	var no := MeshInstance3D.new()
	no.name = "Esfera"
	no.mesh = esfera
	no.material_override = material
	_planeta.add_child(no)

	var atmosfera := SphereMesh.new()
	atmosfera.radius = RAIO_PLANETA * 1.08
	atmosfera.height = RAIO_PLANETA * 2.16
	atmosfera.radial_segments = 48
	atmosfera.rings = 24
	var material_atmosfera := StandardMaterial3D.new()
	material_atmosfera.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material_atmosfera.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material_atmosfera.albedo_color = Color(0.45, 0.7, 1.0, 0.16)
	material_atmosfera.cull_mode = BaseMaterial3D.CULL_DISABLED
	var no_atmosfera := MeshInstance3D.new()
	no_atmosfera.name = "Atmosfera"
	no_atmosfera.mesh = atmosfera
	no_atmosfera.material_override = material_atmosfera
	_planeta.add_child(no_atmosfera)


# Textura equiretangular pequena: a mesma fórmula da vista do planeta
# (planet_space_view.gd), com 128×64 em vez de 512×256 para o voo ser leve.
func _gerar_textura_planeta() -> ImageTexture:
	var imagem := Image.create(TEXTURA_LARGURA, TEXTURA_ALTURA, false, Image.FORMAT_RGB8)
	var metade := Cfg.TAMANHO_TERRENO * 0.5
	for iy in TEXTURA_ALTURA:
		var lat := 90.0 - float(iy) / float(TEXTURA_ALTURA - 1) * 180.0
		for ix in TEXTURA_LARGURA:
			var lon := float(ix) / float(TEXTURA_LARGURA - 1) * 360.0 - 180.0
			var x := lon / 180.0 * metade
			var z := -lat / 90.0 * metade
			var cor := _cor_planeta(x, z, lat)
			# Suaviza a costura do meridiano de trás, como na vista do planeta.
			if absf(lon) > 170.0:
				var t := clampf((absf(lon) - 170.0) / 10.0, 0.0, 1.0)
				var x_oposto := -signf(x) * metade
				var cor_oposta := _cor_planeta(x_oposto, z, lat)
				cor = cor.lerp(cor_oposta, t)
			imagem.set_pixel(ix, iy, cor)
	return ImageTexture.create_from_image(imagem)


func _cor_planeta(x: float, z: float, lat: float) -> Color:
	var h := GeradorPlaneta.altura(x, z)
	var cor := GeradorPlaneta.cor_bioma(GeradorPlaneta.bioma(x, z), h)
	if h < 0.0:
		cor *= 0.8 + clampf((h + 4.0) / 4.0, 0.0, 1.0) * 0.2
	else:
		cor *= 0.88 + clampf(h, 0.0, 16.0) / 16.0 * 0.24
	if absf(lat) >= 78.0:
		cor = cor.lerp(Color.html("eef4f8"), clampf((absf(lat) - 78.0) / 6.0, 0.0, 1.0))
	return cor


func _criar_estrelas() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = Cfg.PLANETA_SEED_PADRAO + 26
	var ponto := SphereMesh.new()
	ponto.radius = 1.4
	ponto.height = 2.8
	ponto.radial_segments = 4
	ponto.rings = 2
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color.WHITE
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.mesh = ponto
	multi.instance_count = 650
	var cores: Array[Color] = [
		Color(1.0, 1.0, 1.0),
		Color(0.8, 0.9, 1.0),
		Color(1.0, 0.95, 0.8),
	]
	for i in 650:
		var y := rng.randf_range(-1.0, 1.0)
		var angulo := rng.randf_range(0.0, TAU)
		var r := sqrt(1.0 - y * y)
		var direcao := Vector3(r * cos(angulo), y, r * sin(angulo))
		var escala := rng.randf_range(0.6, 2.4)
		var posicao := direcao * rng.randf_range(1300.0, 2400.0)
		var transformacao := Transform3D(Basis().scaled(Vector3.ONE * escala), posicao)
		multi.set_instance_transform(i, transformacao)
		var brilho := rng.randf_range(0.55, 1.0)
		var cor: Color = cores[rng.randi() % cores.size()]
		multi.set_instance_color(i, cor * brilho)
	var no := MultiMeshInstance3D.new()
	no.name = "Estrelas"
	no.multimesh = multi
	no.material_override = material
	add_child(no)


# Gancho visual da Fase 3: o núcleo aparece ao longe e abre o mapa
# galáctico (Marco 27) com a tecla M. A viagem ao núcleo é feita no mapa.
func _criar_farol_nucleo() -> void:
	_farol_nucleo = Node3D.new()
	_farol_nucleo.name = "FarolDoNucleo"
	_farol_nucleo.position = Vector3(-680.0, 210.0, 640.0)
	add_child(_farol_nucleo)

	var esfera := SphereMesh.new()
	esfera.radius = 5.0
	esfera.height = 10.0
	esfera.radial_segments = 16
	esfera.rings = 8
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color("ffd23f")
	var no := MeshInstance3D.new()
	no.name = "LuzDoNucleo"
	no.mesh = esfera
	no.material_override = material
	_farol_nucleo.add_child(no)

	var rotulo := Label3D.new()
	rotulo.text = "Núcleo galáctico — abra o mapa com M"
	rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	rotulo.no_depth_test = true
	rotulo.pixel_size = 0.02
	rotulo.font_size = 48
	rotulo.outline_size = 10
	rotulo.outline_modulate = Color(0.0, 0.0, 0.0, 0.9)
	rotulo.position = Vector3(0.0, 12.0, 0.0)
	_farol_nucleo.add_child(rotulo)

	var luz := OmniLight3D.new()
	luz.light_color = Color("ffd23f")
	luz.light_energy = 2.0
	luz.omni_range = 30.0
	_farol_nucleo.add_child(luz)


func _criar_nave() -> void:
	_nave = Node3D.new()
	_nave.name = "Nave"
	add_child(_nave)
	_modelo = Node3D.new()
	_modelo.name = "Modelo"
	_nave.add_child(_modelo)

	var casco := Estilo.cor("pedra")
	var acento := Estilo.cor("destaque")
	var azul := Estilo.cor("jogador")
	var escuro := Estilo.cor("pedra_escura")

	Estilo.caixa(_modelo, Vector3(1.8, 0.5, 3.4), casco, Vector3.ZERO)
	Estilo.cone(_modelo, 0.55, 1.6, acento, Vector3(0.0, 0.0, -2.2), Vector3(-90.0, 0.0, 0.0), 6)
	Estilo.caixa(_modelo, Vector3(4.0, 0.12, 1.15), azul, Vector3(0.0, -0.05, 0.35))
	Estilo.caixa(_modelo, Vector3(1.1, 0.14, 0.8), acento, Vector3(-1.75, 0.02, 0.55), Vector3(0.0, 0.0, -12.0))
	Estilo.caixa(_modelo, Vector3(1.1, 0.14, 0.8), acento, Vector3(1.75, 0.02, 0.55), Vector3(0.0, 0.0, 12.0))
	Estilo.esfera(_modelo, 0.38, azul, Vector3(0.0, 0.34, -0.7), 10, 6)
	Estilo.cilindro(_modelo, 0.22, 0.9, escuro, Vector3(-0.55, 0.0, 1.55), Vector3(90.0, 0.0, 0.0), 8)
	Estilo.cilindro(_modelo, 0.22, 0.9, escuro, Vector3(0.55, 0.0, 1.55), Vector3(90.0, 0.0, 0.0), 8)

	var material_chama := Cfg.criar_material_brilhante(Color("8fe3ff"), 2.4)
	var lados: Array[float] = [-1.0, 1.0]
	for lado in lados:
		var chama := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = 0.18
		cone.height = 1.0
		cone.radial_segments = 8
		cone.rings = 1
		chama.mesh = cone
		chama.material_override = material_chama
		chama.position = Vector3(lado * 0.55, 0.0, 2.2)
		chama.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		_modelo.add_child(chama)
		_chamas.append(chama)

	_luz_motor = OmniLight3D.new()
	_luz_motor.light_color = Color("8fe3ff")
	_luz_motor.light_energy = 1.2
	_luz_motor.omni_range = 8.0
	_luz_motor.position = Vector3(0.0, 0.0, 2.4)
	_modelo.add_child(_luz_motor)

	var altura := Nave.regra(dados_nave, "altura_inicial", 30.0)
	var distancia := Nave.regra(dados_nave, "distancia_inicial", 190.0)
	_nave.position = Vector3(0.0, altura, distancia)
	_nave.rotation_degrees = Vector3(_pitch, _yaw, 0.0)


func _criar_camera() -> void:
	_camera = Camera3D.new()
	_camera.name = "CameraPerseguicao"
	_camera.fov = 62.0
	_camera.near = 0.1
	_camera.far = 6000.0
	add_child(_camera)
	_camera.make_current()
	_camera.global_position = _nave.global_transform * Vector3(0.0, _altura_camera, _distancia_camera)
	_camera.look_at(
		_nave.global_position - _nave.global_transform.basis.z * 10.0,
		_nave.global_transform.basis.y
	)


func _criar_hud() -> void:
	var camada := CanvasLayer.new()
	camada.name = "HUD"
	add_child(camada)

	var info := Nave.nave(dados_nave)
	var nome := str(info.get("nome", "Nave"))
	var titulo := _rotulo_hud(camada, "%s — voo em terceira pessoa (Marco 26)" % nome, Vector2(14.0, 10.0))
	titulo.add_theme_font_size_override("font_size", 20)
	_rotulo_controles = _rotulo_hud(camada, Nave.texto(dados_nave, "controles"), Vector2(14.0, 40.0))
	_rotulo_controles.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rotulo_controles.size = Vector2(980.0, 48.0)
	_rotulo_velocidade = _rotulo_hud(camada, "", Vector2(14.0, 96.0))
	_rotulo_velocidade.add_theme_font_size_override("font_size", 18)
	_rotulo_info = _rotulo_hud(camada, "", Vector2(14.0, 122.0))
	_rotulo_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rotulo_info.size = Vector2(980.0, 48.0)

	_reticeulo = Label.new()
	_reticeulo.text = "+"
	_reticeulo.add_theme_font_size_override("font_size", 28)
	_reticeulo.add_theme_color_override("font_color", Color(0.65, 0.9, 1.0, 0.85))
	_reticeulo.add_theme_color_override("font_outline_color", Color.BLACK)
	_reticeulo.add_theme_constant_override("outline_size", 4)
	_reticeulo.anchor_left = 0.5
	_reticeulo.anchor_right = 0.5
	_reticeulo.anchor_top = 0.5
	_reticeulo.anchor_bottom = 0.5
	_reticeulo.offset_left = -12.0
	_reticeulo.offset_right = 12.0
	_reticeulo.offset_top = -18.0
	_reticeulo.offset_bottom = 18.0
	_reticeulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_reticeulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	camada.add_child(_reticeulo)

	_rotulo_aviso = Label.new()
	_rotulo_aviso.text = ""
	_rotulo_aviso.anchor_left = 0.5
	_rotulo_aviso.anchor_right = 0.5
	_rotulo_aviso.anchor_top = 1.0
	_rotulo_aviso.anchor_bottom = 1.0
	_rotulo_aviso.offset_left = -420.0
	_rotulo_aviso.offset_right = 420.0
	_rotulo_aviso.offset_top = -70.0
	_rotulo_aviso.offset_bottom = -40.0
	_rotulo_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rotulo_aviso.add_theme_color_override("font_outline_color", Color.BLACK)
	_rotulo_aviso.add_theme_constant_override("outline_size", 6)
	camada.add_child(_rotulo_aviso)


func _rotulo_hud(pai: CanvasLayer, texto_rotulo: String, posicao: Vector2) -> Label:
	var rotulo := Label.new()
	rotulo.text = texto_rotulo
	rotulo.position = posicao
	rotulo.add_theme_color_override("font_outline_color", Color.BLACK)
	rotulo.add_theme_constant_override("outline_size", 6)
	pai.add_child(rotulo)
	return rotulo


func _process(delta: float) -> void:
	if _nave == null:
		return
	var acelerando := Input.is_key_pressed(KEY_W)
	var freando := Input.is_key_pressed(KEY_S)
	var boost := Input.is_key_pressed(KEY_SHIFT)
	var eixo_giro := 0.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		eixo_giro += 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		eixo_giro -= 1.0
	var eixo_inclinacao := 0.0
	if Input.is_key_pressed(KEY_UP):
		eixo_inclinacao += 1.0
	if Input.is_key_pressed(KEY_DOWN):
		eixo_inclinacao -= 1.0
	_atualizar_voo(delta, acelerando, freando, boost, eixo_giro, eixo_inclinacao)
	_atualizar_camera(delta)
	_atualizar_hud(delta)
	if _planeta != null:
		_planeta.rotate_y(0.008 * delta)
	if _farol_nucleo != null:
		_farol_nucleo.rotate_y(0.15 * delta)


# Atualiza a física do voo. Recebe as entradas por parâmetro para o teste
# conseguir simular o voo sem depender do teclado.
func _atualizar_voo(delta: float, acelerando: bool, freando: bool, boost: bool,
		eixo_giro: float, eixo_inclinacao: float) -> void:
	if _nave == null:
		return
	_em_boost = boost and acelerando
	if acelerando:
		var alvo := _velocidade_boost if boost else _velocidade_maxima
		_velocidade = move_toward(_velocidade, alvo, _aceleracao * delta)
	elif freando:
		_velocidade = move_toward(_velocidade, 0.0, _freio * delta)
	elif _velocidade > _velocidade_maxima:
		_velocidade = move_toward(_velocidade, _velocidade_maxima, _freio * 0.35 * delta)

	_yaw = wrapf(_yaw + eixo_giro * _giro * delta, -180.0, 180.0)
	_pitch = clampf(
		_pitch + eixo_inclinacao * _giro * 0.65 * delta,
		-INCLINACAO_MAXIMA,
		INCLINACAO_MAXIMA
	)
	var inclinacao_alvo := -eixo_giro * 28.0
	_roll = lerpf(_roll, inclinacao_alvo, 1.0 - exp(-4.0 * delta))
	_nave.rotation_degrees = Vector3(_pitch, _yaw, _roll)

	var anterior := _nave.position
	var direcao := -_nave.transform.basis.z
	_nave.position += direcao * _velocidade * delta

	var distancia := _nave.position.length()
	var raio_minimo := RAIO_PLANETA + _limite_orbita
	if distancia < raio_minimo:
		_nave.position = _nave.position.normalized() * raio_minimo
		_velocidade *= 0.35
		_mostrar_aviso("Muito perto do planeta — a nave foi afastada.", Color("ffb86b"))
		distancia = raio_minimo
	if distancia > _limite_espaco:
		_nave.position = _nave.position.normalized() * _limite_espaco
		_velocidade *= 0.5
		_mostrar_aviso(
			"Limite do espaço local — pressione M para abrir o mapa galáctico.",
			Color("8fe3ff")
		)
	_distancia_percorrida += anterior.distance_to(_nave.position)
	_velocidade_maxima_atingida = maxf(_velocidade_maxima_atingida, _velocidade)

	if _luz_motor != null:
		var forca := clampf(_velocidade / maxf(_velocidade_boost, 1.0), 0.0, 1.0)
		_luz_motor.light_energy = 0.6 + forca * 2.4
		for chama in _chamas:
			if is_instance_valid(chama):
				chama.scale = Vector3(1.0, 0.7 + forca * 1.8, 1.0)


func _atualizar_camera(delta: float) -> void:
	if _camera == null or _nave == null:
		return
	var desejada := _nave.global_transform * Vector3(0.0, _altura_camera, _distancia_camera)
	var t := 1.0 - exp(-SUAVIZACAO_CAMERA * delta)
	_camera.global_position = _camera.global_position.lerp(desejada, t)
	var alvo := _nave.global_position - _nave.global_transform.basis.z * 10.0
	_camera.look_at(alvo, _nave.global_transform.basis.y)
	var fov_alvo := 62.0 + clampf(_velocidade / maxf(_velocidade_boost, 1.0), 0.0, 1.0) * 12.0
	_camera.fov = lerpf(_camera.fov, fov_alvo, t)


func _atualizar_hud(delta: float) -> void:
	if _rotulo_velocidade != null:
		var estado_boost := "ligado" if _em_boost else "desligado"
		_rotulo_velocidade.text = "Velocidade: %.1f m/s  |  Boost: %s  |  Máxima: %.0f m/s" % [
			_velocidade, estado_boost, _velocidade_boost
		]
	if _rotulo_info != null and _nave != null:
		var estado_atual := Nave.estado(personagem)
		_rotulo_info.text = "Distância do planeta: %s  |  Viagens: %d  |  Distância total: %s\n%s" % [
			Nave.formatar_distancia(_nave.position.length()),
			int(estado_atual.get("viagens", 0)),
			Nave.formatar_distancia(float(estado_atual.get("distancia_total", 0.0))),
			Nave.texto_mapa_hud(personagem),
		]
	if _tempo_aviso > 0.0:
		_tempo_aviso -= delta
		if _tempo_aviso <= 0.0 and _rotulo_aviso != null:
			_rotulo_aviso.text = ""


func _mostrar_aviso(texto_aviso: String, cor: Color) -> void:
	if _rotulo_aviso == null:
		return
	_rotulo_aviso.text = texto_aviso
	_rotulo_aviso.add_theme_color_override("font_color", cor)
	_tempo_aviso = TEMPO_AVISO


func _unhandled_input(evento: InputEvent) -> void:
	var tecla := evento as InputEventKey
	if tecla != null and tecla.pressed and not tecla.echo:
		if tecla.keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			_voltar_ao_mundo()
		elif tecla.keycode == KEY_R:
			_reposicionar()
			get_viewport().set_input_as_handled()
		elif tecla.keycode == KEY_M:
			get_viewport().set_input_as_handled()
			_abrir_mapa()
		elif tecla.keycode == KEY_H and _rotulo_controles != null:
			_rotulo_controles.visible = not _rotulo_controles.visible
			get_viewport().set_input_as_handled()
		return
	var mouse := evento as InputEventMouseMotion
	if mouse != null and (mouse.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		_yaw = wrapf(_yaw - mouse.relative.x * SENSIBILIDADE_MOUSE, -180.0, 180.0)
		_pitch = clampf(
			_pitch - mouse.relative.y * SENSIBILIDADE_MOUSE,
			-INCLINACAO_MAXIMA,
			INCLINACAO_MAXIMA
		)


func _reposicionar() -> void:
	if _nave == null:
		return
	var altura := Nave.regra(dados_nave, "altura_inicial", 30.0)
	var distancia := Nave.regra(dados_nave, "distancia_inicial", 190.0)
	_nave.position = Vector3(0.0, altura, distancia)
	_yaw = Nave.regra(dados_nave, "yaw_inicial", 35.0)
	_pitch = Nave.regra(dados_nave, "pitch_inicial", -8.0)
	_roll = 0.0
	_velocidade = 0.0
	_nave.rotation_degrees = Vector3(_pitch, _yaw, _roll)
	_mostrar_aviso("Nave reposicionada na órbita do planeta.", Color("8fe3ff"))


func _voltar_ao_mundo() -> void:
	if _saindo:
		return
	_saindo = true
	_registrar_viagem()
	if is_inside_tree():
		get_tree().change_scene_to_file(CENA_MUNDO)


# Marco 27: o mapa galáctico abre a partir do voo. A viagem atual é
# registrada antes da troca para o save não perder a distância percorrida.
func _abrir_mapa() -> void:
	if _saindo:
		return
	if personagem.is_empty() or not Nave.pode_abrir_mapa(personagem):
		_mostrar_aviso("Só um Deus pode abrir o mapa galáctico.", Color("ff9b9b"))
		return
	_saindo = true
	_registrar_viagem()
	if is_inside_tree():
		get_tree().change_scene_to_file(CENA_MAPA)


func _voltar_sem_nave() -> void:
	if is_inside_tree():
		get_tree().change_scene_to_file(CENA_MUNDO)


func _registrar_viagem() -> void:
	if _viagem_registrada or personagem.is_empty():
		return
	_viagem_registrada = true
	Nave.registrar_viagem(
		personagem,
		_distancia_percorrida,
		int(Time.get_unix_time_from_system()),
		_velocidade_maxima_atingida
	)
	SaveSystem.salvar(personagem)


func _exit_tree() -> void:
	if not _viagem_registrada and not personagem.is_empty():
		_registrar_viagem()
