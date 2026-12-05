# Vista do espaço — Fase 2 (protótipo).
# O planeta Vale de Aether visto do espaço: gira com o mouse e dá zoom
# com a roda. Protótipo isolado da Fase 2 — não mexe no jogo da Fase 1
# (Main.tscn / main.gd continuam iguais). Para rodar: abrir
# scenes/PlanetSpaceView.tscn no Godot 4.7 e apertar F6 (Run Current Scene).
#
# Como funciona:
# - A textura do planeta é gerada na hora, a partir do MESMO gerador da
#   Fase 1 (planet_generator.gd, seed 20261204): cada texel da textura
#   equiretangular vira um ponto (x, z) do mapa plano de 1024 m, e a cor
#   é o bioma/altura daquele ponto (cor_bioma()). É o mesmo planeta que
#   o jogador anda na Fase 1, só que enrolado numa esfera.
# - A esfera é gerada por código (ArrayMesh), e NÃO é um SphereMesh:
#   o SphereMesh do Godot não documenta a orientação do UV dele, e o
#   marcador da cidade precisa cair exatamente no mesmo lugar que o
#   texel da textura que veio daquela cidade. Com a malha feita aqui,
#   textura e marcadores usam a MESMA fórmula (_plano_para_esfera),
#   então a cidade nunca nasce no continente errado.
extends Node3D

const Cfg = preload("res://data/game_config.gd")
const GeradorPlaneta = preload("res://scripts/planet_generator.gd")
const MobSystem = preload("res://scripts/mob_system.gd")

# --- Planeta ---
const RAIO_PLANETA := 10.0
const TEXTURA_LARGURA := 512
const TEXTURA_ALTURA := 256
const SEGMENTOS := 64          # Volta completa da esfera (longitude)
const ANEIS := 32              # Do polo norte ao polo sul (latitude)
const COR_CIDADE := Color(1.0, 0.82, 0.25)   # Amarelo, como o marcador de clique
const COR_LAGO := Color(0.5, 0.83, 1.0)      # Azul claro

# --- Câmera / zoom ---
const DISTANCIA_INICIAL := 30.0
const DISTANCIA_MIN := 15.0
const DISTANCIA_MAX := 60.0
const LIMITE_GERENCIAMENTO := 18.0   # Abaixo disto, mostra o gancho da Fase 2
const PASSO_ZOOM := 2.5
const SENSIBILIDADE_GIRO := 0.006
const INCLINACAO_INICIAL := 0.35     # Pivô da câmera inclinado, para ver o planeta em 3/4
const CENA_VOLTAR := "res://scenes/CharacterCreation.tscn"

var _planeta: Node3D
var _pivo_camera: Node3D
var _camera: Camera3D
var _distancia_alvo := DISTANCIA_INICIAL
var _distancia_atual := DISTANCIA_INICIAL
var _rotulo_info: Label
var _rotulo_gerenciamento: Label
var _rotulo_carregando: Label


func _ready() -> void:
	_criar_ambiente()
	_criar_camera()
	_criar_hud()
	# A textura demora alguns segundos a gerar (512×256 texels, cada um
	# com várias chamadas ao ruído). Mostra o "Gerando..." por um frame
	# antes de travar na geração, para a tela não ficar preta sem aviso.
	_rotulo_carregando.visible = true
	await get_tree().process_frame
	_iniciar()


# Gera o planeta (dados + textura + marcadores) depois do 1º frame.
func _iniciar() -> void:
	var dados_planeta: Dictionary = GeradorPlaneta.gerar_planeta(
		Cfg.PLANETA_SEED_PADRAO, Cfg.TAMANHO_TERRENO,
		MobSystem.carregar_areas(), GeradorPlaneta.carregar_cidades())
	var textura := _gerar_textura()
	_planeta = Node3D.new()
	_planeta.name = "Planeta"
	add_child(_planeta)
	_criar_esfera(textura)
	_criar_atmosfera()
	_criar_estrelas()
	_criar_marcadores(dados_planeta)
	_rotulo_carregando.visible = false


# Céu preto, luz ambiente fraca (o lado da noite não fica preto total)
# e o sol, que dá o lado do dia e o lado da noite no planeta.
func _criar_ambiente() -> void:
	var ambiente := Environment.new()
	ambiente.background_mode = Environment.BG_COLOR
	ambiente.background_color = Color(0.005, 0.008, 0.02)
	ambiente.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambiente.ambient_light_color = Color(0.35, 0.45, 0.65)
	ambiente.ambient_light_energy = 0.25
	var mundo := WorldEnvironment.new()
	mundo.environment = ambiente
	add_child(mundo)

	var sol := DirectionalLight3D.new()
	sol.name = "Sol"
	sol.rotation_degrees = Vector3(-30.0, -40.0, 0.0)
	sol.light_energy = 1.1
	sol.shadow_enabled = false
	add_child(sol)


# A câmera fica num pivô na origem: o pivô orbita (botão direito) e a
# câmera só anda para a frente e para trás no eixo Z local (roda do
# mouse). Como o pivô gira ao redor da origem, a câmera mira sempre
# no centro do planeta, sem precisar de look_at por frame.
func _criar_camera() -> void:
	_pivo_camera = Node3D.new()
	_pivo_camera.name = "PivoCamera"
	_pivo_camera.rotation.x = INCLINACAO_INICIAL
	add_child(_pivo_camera)

	_camera = Camera3D.new()
	_camera.name = "CameraEspaco"
	_camera.fov = 50.0
	_camera.position = Vector3(0.0, 0.0, DISTANCIA_INICIAL)
	_camera.make_current()
	_pivo_camera.add_child(_camera)


# Mapeamento plano -> esfera, usado pela textura E pelos marcadores.
# Longitude -180..180 vira x -512..512 no mapa plano; latitude -90..90
# vira z +512..-512 (norte é -Z, como no mapa da Fase 1). Na esfera:
# longitude 0, latitude 0 fica em (0, 0, +R), de frente para a câmera;
# a costura (longitude ±180) fica atrás, em (0, 0, -R).
func _plano_para_esfera(x: float, z: float, raio: float) -> Vector3:
	var metade := Cfg.TAMANHO_TERRENO * 0.5
	var lon := deg_to_rad(x / metade * 180.0)
	var lat := deg_to_rad(-z / metade * 90.0)
	return Vector3(
		raio * cos(lat) * sin(lon),
		raio * sin(lat),
		raio * cos(lat) * cos(lon))


# Textura equiretangular 512×256, gerada do gerador da Fase 1.
# Para cada texel: longitude/latitude -> ponto (x, z) do mapa plano ->
# bioma() e altura() daquele ponto -> cor do bioma. As calotas polares
# viram neve (branco), para esconder a distorção do polo, onde todas
# as longitudes se encontram num ponto só.
func _gerar_textura() -> ImageTexture:
	var imagem := Image.create(TEXTURA_LARGURA, TEXTURA_ALTURA, false, Image.FORMAT_RGB8)
	var metade := Cfg.TAMANHO_TERRENO * 0.5
	for iy in TEXTURA_ALTURA:
		var lat := 90.0 - float(iy) / float(TEXTURA_ALTURA - 1) * 180.0
		for ix in TEXTURA_LARGURA:
			var lon := float(ix) / float(TEXTURA_LARGURA - 1) * 360.0 - 180.0
			var x := lon / 180.0 * metade
			var z := -lat / 90.0 * metade
			var cor := _cor_texel(x, z, lat)
			# Costura: perto da longitude ±180 o ruído do lado esquerdo
			# (x = -512) é diferente do lado direito (x = +512), e a
			# textura teria uma linha reta no meridiano de trás. Mistura
			# com a cor da borda oposta nos últimos 10° para suavizar.
			if absf(lon) > 170.0:
				var t := clampf((absf(lon) - 170.0) / 10.0, 0.0, 1.0)
				var x_oposto := -signf(x) * metade
				var cor_oposta := _cor_texel(x_oposto, z, lat)
				cor = cor.lerp(cor_oposta, t)
			imagem.set_pixel(ix, iy, cor)
	return ImageTexture.create_from_image(imagem)


# Cor de um texel: bioma + altura, com sombreado leve pelo relevo
# (montanha mais clara, mar mais escuro no fundo) e neve nos polos.
func _cor_texel(x: float, z: float, lat: float) -> Color:
	var h := GeradorPlaneta.altura(x, z)
	var cor := GeradorPlaneta.cor_bioma(GeradorPlaneta.bioma(x, z), h)
	if h < 0.0:
		# Mar: mais escuro onde é mais fundo.
		cor *= 0.8 + clampf((h + 4.0) / 4.0, 0.0, 1.0) * 0.2
	else:
		# Terra: mais clara onde é mais alta.
		cor *= 0.88 + clampf(h, 0.0, 16.0) / 16.0 * 0.24
	if absf(lat) >= 78.0:
		# Calota polar: neve, para esconder a distorção do polo.
		cor = cor.lerp(Color.html("eef4f8"), clampf((absf(lat) - 78.0) / 6.0, 0.0, 1.0))
	return cor


# A esfera do planeta, gerada por código (ver o comentário no topo do
# arquivo sobre por que não é um SphereMesh). Grade 64×32, normais
# para fora, UV equiretangular (u = longitude, v = latitude).
func _criar_esfera(textura: Texture2D) -> void:
	var vertices := PackedVector3Array()
	var normais := PackedVector3Array()
	var uvs := PackedVector2Array()
	for iy in ANEIS + 1:
		var lat := deg_to_rad(90.0 - float(iy) / float(ANEIS) * 180.0)
		for ix in SEGMENTOS + 1:
			var lon := deg_to_rad(float(ix) / float(SEGMENTOS) * 360.0 - 180.0)
			var p := Vector3(
				RAIO_PLANETA * cos(lat) * sin(lon),
				RAIO_PLANETA * sin(lat),
				RAIO_PLANETA * cos(lat) * cos(lon))
			vertices.append(p)
			normais.append(p.normalized())
			uvs.append(Vector2(float(ix) / float(SEGMENTOS), float(iy) / float(ANEIS)))
	# Triângulos com a face para fora: (a, c, b) e (b, c, d).
	var indices := PackedInt32Array()
	var n := SEGMENTOS + 1
	for iy in ANEIS:
		for ix in SEGMENTOS:
			var a := iy * n + ix
			var b := a + 1
			var c := a + n
			var d := c + 1
			indices.append(a)
			indices.append(c)
			indices.append(b)
			indices.append(b)
			indices.append(c)
			indices.append(d)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normais
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var material := StandardMaterial3D.new()
	material.albedo_texture = textura
	material.roughness = 1.0
	material.metallic_specular = 0.0
	malha.surface_set_material(0, material)
	var no := MeshInstance3D.new()
	no.name = "EsferaPlaneta"
	no.mesh = malha
	_planeta.add_child(no)


# Atmosfera: uma esfera um pouco maior, transparente e sem sombra,
# com as duas faces visíveis — dá o brilho azul ao redor do planeta.
func _criar_atmosfera() -> void:
	var esfera := SphereMesh.new()
	esfera.radius = RAIO_PLANETA * 1.08
	esfera.height = RAIO_PLANETA * 2.16
	esfera.radial_segments = 48
	esfera.rings = 24
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(0.45, 0.7, 1.0, 0.16)
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var no := MeshInstance3D.new()
	no.name = "Atmosfera"
	no.mesh = esfera
	no.material_override = material
	_planeta.add_child(no)


# Estrelas: 700 pontinhos brancos numa casca ao redor de tudo, com
# brilho e tamanho variados (seed fixa, para o céu ser sempre igual).
func _criar_estrelas() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = Cfg.PLANETA_SEED_PADRAO
	var ponto := SphereMesh.new()
	ponto.radius = 0.15
	ponto.height = 0.3
	ponto.radial_segments = 6
	ponto.rings = 3
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color.WHITE
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.mesh = ponto
	multi.instance_count = 700
	var cores := [Color(1.0, 1.0, 1.0), Color(0.8, 0.9, 1.0), Color(1.0, 0.95, 0.8)]
	for i in 700:
		var y := rng.randf_range(-1.0, 1.0)
		var angulo := rng.randf_range(0.0, TAU)
		var r := sqrt(1.0 - y * y)
		var direcao := Vector3(r * cos(angulo), y, r * sin(angulo))
		var escala := rng.randf_range(0.5, 2.0)
		var t := Transform3D(Basis().scaled(Vector3.ONE * escala), direcao * rng.randf_range(120.0, 220.0))
		multi.set_instance_transform(i, t)
		var brilho := rng.randf_range(0.5, 1.0)
		multi.set_instance_color(i, cores[rng.randi() % cores.size()] * brilho)
	var no := MultiMeshInstance3D.new()
	no.name = "Estrelas"
	no.multimesh = multi
	no.material_override = material
	add_child(no)


# Marcadores: cidade inicial (amarelo, com nome) e lagos (azul claro,
# com nome). A posição usa _plano_para_esfera — a MESMA fórmula da
# textura — então o marcador cai no continente certo, no lugar certo.
func _criar_marcadores(dados_planeta: Dictionary) -> void:
	var cidade: Dictionary = dados_planeta.get("cidade", {})
	var centro_cidade: Array = cidade.get("centro", [])
	if centro_cidade.size() >= 2:
		_criar_marcador(
			Vector2(float(centro_cidade[0]), float(centro_cidade[1])),
			COR_CIDADE, str(cidade.get("nome", "Vale do Início")))
	for lago in dados_planeta.get("lagos", []):
		if lago is Dictionary:
			var centro: Array = lago.get("centro", [])
			if centro.size() >= 2:
				_criar_marcador(
					Vector2(float(centro[0]), float(centro[1])),
					COR_LAGO, str(lago.get("nome", "Lago")))


func _criar_marcador(pos_plano: Vector2, cor: Color, nome: String) -> void:
	var esfera := SphereMesh.new()
	esfera.radius = 0.18
	esfera.height = 0.36
	esfera.radial_segments = 12
	esfera.rings = 6
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = cor
	var no := MeshInstance3D.new()
	no.mesh = esfera
	no.material_override = material
	no.position = _plano_para_esfera(pos_plano.x, pos_plano.y, RAIO_PLANETA + 0.18)
	_planeta.add_child(no)
	if nome != "":
		var rotulo := Label3D.new()
		rotulo.text = nome
		rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		rotulo.no_depth_test = true
		rotulo.pixel_size = 0.01
		rotulo.font_size = 48
		rotulo.outline_size = 10
		rotulo.outline_modulate = Color(0.0, 0.0, 0.0, 0.9)
		rotulo.position = _plano_para_esfera(pos_plano.x, pos_plano.y, RAIO_PLANETA + 0.9)
		_planeta.add_child(rotulo)


func _criar_hud() -> void:
	var camada := CanvasLayer.new()
	add_child(camada)

	var titulo := _rotulo_hud(camada, "Vale de Aether — vista do espaço (Fase 2)", Vector2(12.0, 10.0))
	titulo.add_theme_font_size_override("font_size", 20)
	_rotulo_hud(camada, "Arraste com o botão esquerdo: girar o planeta  •  Roda do mouse: zoom  •  Botão direito: orbitar a câmera  •  R: voltar à vista inicial  •  Esc: voltar", Vector2(12.0, 38.0))
	_rotulo_info = _rotulo_hud(camada, "", Vector2(12.0, 62.0))
	_rotulo_hud(camada, "Verde: campo  •  Verde escuro: floresta  •  Amarelo: deserto  •  Verde-acinzentado: pântano  •  Branco: montanha/neve  •  Azul: mar  •  Amarelo (ponto): Vale do Início  •  Azul claro (ponto): lagos", Vector2(12.0, 86.0))

	# Gancho da Fase 2: só aparece quando o zoom passa do limite.
	_rotulo_gerenciamento = _rotulo_hud(camada, "Zoom de gerenciamento — aqui entra a vista da Fase 2: NPCs, cidades e coleta no planeta", Vector2(12.0, 116.0))
	_rotulo_gerenciamento.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	_rotulo_gerenciamento.visible = false

	_rotulo_carregando = _rotulo_hud(camada, "Gerando o planeta...", Vector2(12.0, 150.0))
	_rotulo_carregando.visible = false

	var botoes := HBoxContainer.new()
	botoes.anchor_left = 1.0
	botoes.anchor_right = 1.0
	botoes.anchor_top = 1.0
	botoes.anchor_bottom = 1.0
	botoes.offset_left = -380.0
	botoes.offset_right = -12.0
	botoes.offset_top = -52.0
	botoes.offset_bottom = -12.0
	botoes.alignment = BoxContainer.ALIGNMENT_END
	botoes.add_theme_constant_override("separation", 8)
	camada.add_child(botoes)
	var botao_menos := Button.new()
	botao_menos.text = "Zoom −"
	botao_menos.pressed.connect(_ao_clicar_zoom.bind(PASSO_ZOOM))
	botoes.add_child(botao_menos)
	var botao_mais := Button.new()
	botao_mais.text = "Zoom +"
	botao_mais.pressed.connect(_ao_clicar_zoom.bind(-PASSO_ZOOM))
	botoes.add_child(botao_mais)
	var botao_recentralizar := Button.new()
	botao_recentralizar.text = "Recentrar (R)"
	botao_recentralizar.pressed.connect(_vista_inicial)
	botoes.add_child(botao_recentralizar)
	var botao_voltar := Button.new()
	botao_voltar.text = "Voltar (Esc)"
	botao_voltar.pressed.connect(_voltar)
	botoes.add_child(botao_voltar)


func _rotulo_hud(pai: CanvasLayer, texto: String, posicao: Vector2) -> Label:
	var rotulo := Label.new()
	rotulo.text = texto
	rotulo.position = posicao
	rotulo.add_theme_color_override("font_outline_color", Color.BLACK)
	rotulo.add_theme_constant_override("outline_size", 6)
	pai.add_child(rotulo)
	return rotulo


func _ao_clicar_zoom(delta: float) -> void:
	_distancia_alvo = clampf(_distancia_alvo + delta, DISTANCIA_MIN, DISTANCIA_MAX)


func _vista_inicial() -> void:
	if _planeta != null:
		_planeta.rotation = Vector3.ZERO
	_pivo_camera.rotation = Vector3(INCLINACAO_INICIAL, 0.0, 0.0)
	_distancia_alvo = DISTANCIA_INICIAL


func _voltar() -> void:
	get_tree().change_scene_to_file(CENA_VOLTAR)


# Controles: arrastar com o esquerdo gira o PLANETA (a luz fica parada,
# então o lado do dia e da noite não giram junto); arrastar com o direito
# orbita a CÂMERA ao redor do planeta; a roda dá zoom suave (como no
# camera_rig.gd, que também interpola a distância por frame). No celular,
# arrastar com o dedo gira o planeta, e os botões "Zoom − / +" dão zoom.
func _unhandled_input(evento: InputEvent) -> void:
	var mouse := evento as InputEventMouseMotion
	if mouse != null:
		if (mouse.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0 and _planeta != null:
			_planeta.rotation.y += mouse.relative.x * SENSIBILIDADE_GIRO
			_planeta.rotation.x = clampf(_planeta.rotation.x + mouse.relative.y * SENSIBILIDADE_GIRO, -1.1, 1.1)
		elif (mouse.button_mask & MOUSE_BUTTON_MASK_RIGHT) != 0:
			_pivo_camera.rotation.y -= mouse.relative.x * SENSIBILIDADE_GIRO
			_pivo_camera.rotation.x = clampf(_pivo_camera.rotation.x - mouse.relative.y * SENSIBILIDADE_GIRO, -0.9, 0.9)
		return
	var arrastar := evento as InputEventScreenDrag
	if arrastar != null and _planeta != null:
		_planeta.rotation.y += arrastar.relative.x * SENSIBILIDADE_GIRO * 1.5
		_planeta.rotation.x = clampf(_planeta.rotation.x + arrastar.relative.y * SENSIBILIDADE_GIRO * 1.5, -1.1, 1.1)
		return
	var botao := evento as InputEventMouseButton
	if botao != null and botao.pressed:
		if botao.button_index == MOUSE_BUTTON_WHEEL_UP:
			_ao_clicar_zoom(-PASSO_ZOOM)
		elif botao.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_ao_clicar_zoom(PASSO_ZOOM)
		return
	var tecla := evento as InputEventKey
	if tecla != null and tecla.pressed and not tecla.echo:
		if tecla.keycode == KEY_R:
			_vista_inicial()
		elif tecla.keycode == KEY_ESCAPE:
			_voltar()


func _process(delta: float) -> void:
	# Zoom suave, igual ao camera_rig.gd (exp(-7 * delta)).
	var t := 1.0 - exp(-7.0 * delta)
	_distancia_atual = lerpf(_distancia_atual, _distancia_alvo, t)
	_camera.position = Vector3(0.0, 0.0, _distancia_atual)
	if _rotulo_info != null:
		_rotulo_info.text = "Seed %d  •  Zoom: %.0f m (15–60 m)  •  Gire o planeta para ver os continentes" % [
			Cfg.PLANETA_SEED_PADRAO, _distancia_atual]
	if _rotulo_gerenciamento != null:
		_rotulo_gerenciamento.visible = _distancia_atual < LIMITE_GERENCIAMENTO
