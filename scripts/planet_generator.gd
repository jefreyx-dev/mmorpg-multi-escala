# Gerador do planeta procedural (Opção B do mapa procedural).
# Regras do planeta, sem cena e sem UI: altura, bioma, regiões, lagos,
# cidade inicial, nós de coleta e spawns de mobs. O main.gd só pergunta
# a este gerador; o terreno em si vive em terrain_generator.gd.
# Mesma seed + mesmo tamanho = mesmo planeta, sempre. A ordem de
# geração nunca muda: terreno -> biomas -> água -> cidades -> nós -> mobs.
# RefCounted, funções static, como profession_system.gd.
extends RefCounted

const Inventario = preload("res://scripts/inventory_system.gd")

const ARQUIVO_CIDADES := "res://data/cidades.json"
const ARQUIVO_PLANETAS := "res://data/planetas.json"

# --- Planeta da Opção B ---
const SEED_PADRAO := 20261204
const SEED_MIGRACAO := 12345
const TAMANHO_PADRAO := 1024.0
const NIVEL_MAR := 0.0
const ALTURA_MAXIMA := 16.0

# --- Biomas (os mesmos 5 tipos de areas.json, mais o mar) ---
const BIOMAS := ["campo", "floresta", "deserto", "pantano", "montanha"]
const CORES_BIOMA := {
	"campo": "6aa84f", "floresta": "3f6b3a", "deserto": "d9b96e",
	"pantano": "50685a", "montanha": "c9d6dd", "mar": "3d8fd1",
}
const COR_PRAIA := "d9c9a0"

# --- Nó de coleta por bioma (a pesca não entra aqui: ela é lago) ---
const BIOMA_POR_PROFISSAO := {
	"mineracao": "montanha", "coleta_ervas": "floresta", "lenha": "floresta",
	"agricultura": "campo", "alquimia": "pantano", "extracao_mana": "floresta",
	"caca": "campo", "criacao_animais": "campo",
}

# --- Destruição (Fase 3, GDD v4.4) ---
# Um Supremo destrói o planeta e ele renasce com outra seed. Quem estava
# lá perde 30% do ouro e uma quantidade total aleatória de itens Comum,
# Normal e Raro, com limite máximo. Itens Único, Superior, Lendário e
# Supremo, equipamento, nível e XP ficam. Na destruição parcial (cometa
# enfraquecido), as perdas caem pela metade.
const RARIDADES_PERDIDAS := ["Comum", "Normal", "Raro"]
const PERDA_OURO := 0.3
const PERDA_ITENS_MAXIMO := 5
const PERDA_ITENS_PARCIAL_MAXIMO := 2

static var _cache_cidades: Dictionary = {}
static var _cache_planetas: Dictionary = {}

# Estado do planeta configurado (o ruído é criado uma vez por seed).
static var _seed := SEED_PADRAO
static var _tamanho := TAMANHO_PADRAO
static var _configurado := false
static var _ruido_continente: FastNoiseLite
static var _ruido_detalhe: FastNoiseLite
static var _ruido_umidade: FastNoiseLite
static var _ruido_montanha: FastNoiseLite
static var _rng := RandomNumberGenerator.new()
# Cidade inicial: o centro é achatado para 2 m num raio de 20 m, para a
# praça e a prefeitura nascerem sempre em chão plano.
static var _cidade_centro := Vector2.ZERO
static var _tem_cidade := false
static var _altura_cidade := 2.0


static func carregar_cidades() -> Dictionary:
	if _cache_cidades.is_empty():
		_cache_cidades = _ler_json(ARQUIVO_CIDADES)
	return _cache_cidades


static func carregar_planetas() -> Dictionary:
	if _cache_planetas.is_empty():
		_cache_planetas = _ler_json(ARQUIVO_PLANETAS)
	return _cache_planetas


static func _ler_json(caminho: String) -> Dictionary:
	var arquivo := FileAccess.open(caminho, FileAccess.READ)
	if arquivo == null:
		push_error("Não foi possível abrir " + caminho)
		return {}
	var dados: Variant = JSON.parse_string(arquivo.get_as_text())
	if dados is Dictionary:
		return dados
	push_error("JSON inválido em " + caminho)
	return {}


# Cria os 3 ruídos com a seed do planeta. Chamar antes de qualquer
# altura/bioma; gerar_planeta() já chama sozinho.
static func configurar(seed: int, tamanho: float) -> void:
	_seed = seed
	_tamanho = maxf(64.0, tamanho)
	_ruido_continente = _novo_ruido(seed, 0.0025, 4)
	_ruido_detalhe = _novo_ruido(seed + 101, 0.008, 3)
	_ruido_umidade = _novo_ruido(seed + 202, 0.003, 3)
	_ruido_montanha = _novo_ruido(seed + 303, 0.0025, 3)
	_rng = RandomNumberGenerator.new()
	_rng.seed = absi(seed)
	_tem_cidade = false
	_cidade_centro = Vector2.ZERO
	_configurado = true


static func _novo_ruido(seed: int, frequencia: float, oitavas: int) -> FastNoiseLite:
	var ruido := FastNoiseLite.new()
	ruido.seed = seed
	ruido.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	ruido.fractal_type = FastNoiseLite.FRACTAL_FBM
	ruido.fractal_octaves = oitavas
	ruido.frequency = frequencia
	return ruido


static func _garantir_configurado() -> void:
	if not _configurado:
		configurar(SEED_PADRAO, TAMANHO_PADRAO)


# Verdadeiro quando o gerador já está configurado com esta seed/tamanho.
# O terrain_generator usa isto para não reconfigurar (configurar apaga
# o platô achatado da cidade inicial, que só existe depois de gerada).
static func configurado_para(seed: int, tamanho: float) -> bool:
	return _configurado and _seed == seed and is_equal_approx(_tamanho, tamanho)


# Altura do terreno num ponto, em metros (y = 0 é o nível do mar).
# Mar < 0; praia 0 a 1; campo 1 a 4; colina 4 a 9; montanha 9 a 16.
# Quantizada em degraus de 1 m, para manter o visual low-poly.
# Função pura para uma seed configurada: o resto do jogo só pergunta.
#
# CORREÇÃO 2026-12-04 — mar sem fim (o Jeferson testou e só via mar):
# a fórmula antiga era continente*7 + detalhe*2 + 1,5, com a queda
# para o mar começando já a 30% do raio. O ruído FBM concentra os
# valores perto de 0, então a base típica ficava em ~1,5 ± 2,5 m e
# ~27% do interior já nascia abaixo de 0; e a queda da borda cobria
# 64% da área do mapa (tudo fora de 307 m de raio). Simulação em
# Python da fórmula antiga: 57% de mar no mapa todo (seed 20261204)
# e 53% (seed 12345), montanha 0%, altura máx. 4-5 m — por isso não
# havia montanha nem vale, só o plano do mar em y = 0. A fórmula
# nova levanta a terra (+4,5 de base, continente ×9) e empurra a
# queda para a borda (só começa a 42% do raio, 430 m, e o mar fica
# no anel externo): simulação 32%/30% de mar no total (quase todo
# no anel da borda), 0% de mar no interior (raio < 400 m), montanha
# 1,8%/8,1% e altura máx. 11-13 m. As faixas de altura não mudaram.
static func altura(x: float, z: float) -> float:
	_garantir_configurado()
	var continente := _ruido_continente.get_noise_2d(x, z)
	var detalhe := _ruido_detalhe.get_noise_2d(x, z)
	var base := continente * 9.0 + detalhe * 2.5 + 4.5
	# Cordilheiras: o ruído FBM concentra os valores perto de 0, então
	# o continente sozinho quase nunca chega a 9 m. Um ruído próprio de
	# montanha, só acima de 0,30 (antes 0,45), ergue cordilheiras de
	# verdade — com o corte antigo a montanha era 0% do mapa na
	# simulação, e a mineração (que exige altura >= 9) não acharia
	# veio nenhum.
	var elevacao := maxf(0.0, _ruido_montanha.get_noise_2d(x, z) - 0.30) * 20.0
	base += elevacao
	# Queda para o mar na borda: começa a afundar a 42% do raio (antes
	# 30%) e chega ao fundo na borda. Antes, tudo fora de 307 m já
	# afundava — 64% do mapa — e era isso que fazia o "mar sem fim".
	var distancia := Vector2(x, z).length()
	var borda := clampf((distancia - _tamanho * 0.42) / (_tamanho * 0.08), 0.0, 1.0)
	base -= borda * borda * 12.0
	# Platô da cidade inicial: chão plano onde fica a prefeitura.
	if _tem_cidade:
		var dist_cidade := Vector2(x, z).distance_to(_cidade_centro)
		if dist_cidade < 20.0:
			var t := clampf(dist_cidade / 20.0, 0.0, 1.0)
			base = _altura_cidade + (base - _altura_cidade) * t
	return clampf(float(roundi(base)), -4.0, ALTURA_MAXIMA)


# Umidade de 0 a 1 num ponto: decide floresta contra deserto e pântano.
static func umidade(x: float, z: float) -> float:
	_garantir_configurado()
	return clampf((_ruido_umidade.get_noise_2d(x, z) + 1.0) * 0.5, 0.0, 1.0)


# Bioma num ponto, pelos mesmos 5 tipos de areas.json (mar é barreira).
# Praia (altura 0 a 1) conta como campo para áreas e mobs; só a cor muda.
static func bioma(x: float, z: float) -> String:
	var h := altura(x, z)
	if h < NIVEL_MAR:
		return "mar"
	if h >= 14.0 or h >= 9.0:
		return "montanha"
	var u := umidade(x, z)
	if h <= 2.0 and u >= 0.68:
		return "pantano"
	if h <= 6.0 and u >= 0.55:
		return "floresta"
	# Deserto usa 0,32 e não 0,25: o ruído FBM concentra a umidade perto
	# de 0,5, então o limite mais apertado quase nunca gerava deserto.
	# Se no teste o deserto ficar grande demais, volte para 0,25.
	if h <= 6.0 and u <= 0.32:
		return "deserto"
	return "campo"


# Cor do terreno num ponto: a cor do bioma, com areia na praia.
# Color.html() aceita "RRGGBB" sem "#", segundo a documentação do
# Godot (Color(String) também aceitaria, mas html() é explícito e
# não depende do nome da cor — "6aa84f" não é um nome de cor).
static func cor_bioma(bioma_id: String, h: float) -> Color:
	if bioma_id == "campo" and h < 1.0:
		return Color.html(COR_PRAIA)
	return Color.html(str(CORES_BIOMA.get(bioma_id, "6aa84f")))


# Gera o planeta inteiro, na ordem certa. Devolve:
# { seed, tamanho, areas, lagos, cidade, spawn, planeta }.
# "areas" usa o formato de areas.json (id, nome, centro, raio, cor,
# nivel_min, nivel_max, tipo, descricao), com centro e raio novos.
# "spawn" é o centro da cidade inicial, já com a altura do terreno.
static func gerar_planeta(seed: int, tamanho: float, dados_areas: Dictionary, dados_cidades: Dictionary) -> Dictionary:
	configurar(seed, tamanho)
	var areas := encontrar_regioes(dados_areas)
	var lagos := encontrar_lagos(areas)
	var cidade := colocar_cidade(dados_cidades, lagos, areas)
	# A região de campo é a da cidade inicial: centro e raio fixos nela.
	for area in areas:
		if area is Dictionary and str(area.get("tipo", "")) == "campo":
			var centro_cidade: Array = cidade.get("centro", [0.0, 0.0])
			area["centro"] = centro_cidade.duplicate()
			area["raio"] = 70.0
			break
	var centro_cidade: Array = cidade.get("centro", [0.0, 0.0])
	var cx := float(centro_cidade[0])
	var cz := float(centro_cidade[1])
	# O spawn fica na praça, 8 m a oeste da prefeitura. Nascer no centro
	# colocava o jogador dentro da caixa de colisão da prefeitura e o
	# empurrava 0,675 m para dentro do terreno - parecia não haver chão.
	var spawn_x := cx - 8.0
	var spawn_z := cz
	var spawn := Vector3(spawn_x, altura(spawn_x, spawn_z) + 0.05, spawn_z)
	var planeta := {
		"id": "planeta_vale", "nome": "Vale de Aether",
		"seed": seed, "tamanho": tamanho,
		"deuses": [], "npcs_gerentes": [],
		"cidades": [{"id": str(cidade.get("id", "cidade_vale")), "centro": centro_cidade.duplicate()}],
	}
	return {
		"seed": seed, "tamanho": tamanho, "areas": areas,
		"lagos": lagos, "cidade": cidade, "spawn": spawn, "planeta": planeta,
	}


# Encontra uma região por bioma, varrendo o mapa em grade de 32 m.
# Se um bioma quase não aparece com esta seed, a região vai para o ponto
# mais extremo dele (mais alto para montanha, mais úmido para floresta),
# para os mobs daquele bioma sempre terem onde nascer.
static func encontrar_regioes(dados_areas: Dictionary) -> Array:
	_garantir_configurado()
	var modelos := {}
	for entrada in dados_areas.get("areas", []):
		if entrada is Dictionary:
			modelos[str(entrada.get("tipo", ""))] = entrada
	var passo := 32.0
	var metade := _tamanho * 0.5
	var pontos_por_bioma := {"campo": [], "floresta": [], "deserto": [], "pantano": [], "montanha": []}
	var ponto_mais_alto := Vector2.ZERO
	var maior_altura := -100.0
	var ponto_mais_umido := Vector2.ZERO
	var maior_umidade := -1.0
	var ponto_mais_seco := Vector2.ZERO
	var menor_umidade := 2.0
	var gx := -metade
	while gx <= metade:
		var gz := -metade
		while gz <= metade:
			var b := bioma(gx, gz)
			if pontos_por_bioma.has(b):
				pontos_por_bioma[b].append(Vector2(gx, gz))
			var h := altura(gx, gz)
			var u := umidade(gx, gz)
			if h > maior_altura:
				maior_altura = h
				ponto_mais_alto = Vector2(gx, gz)
			if u > maior_umidade:
				maior_umidade = u
				ponto_mais_umido = Vector2(gx, gz)
			if u < menor_umidade:
				menor_umidade = u
				ponto_mais_seco = Vector2(gx, gz)
			gz += passo
		gx += passo

	var areas: Array = []
	for tipo in BIOMAS:
		var modelo: Dictionary = modelos.get(tipo, {})
		if modelo.is_empty():
			continue
		var pontos: Array = pontos_por_bioma.get(tipo, [])
		var centro := Vector2.ZERO
		var raio := 45.0
		if pontos.size() >= 5:
			var soma := Vector2.ZERO
			for p in pontos:
				var ponto_soma: Vector2 = p
				soma += ponto_soma
			centro = soma / float(pontos.size())
			# Se a região for o campo, prefere o ponto mais perto do
			# spawn (a cidade inicial vai para lá depois).
			if tipo == "campo":
				# "pontos" é Array sem tipo, então pontos[0] é Variant:
				# "var melhor := pontos[0]" não compila no Godot 4.7
				# ("Cannot infer the type"). Tipo explícito aqui e no
				# "d" abaixo (o 2º erro do print era na linha do d).
				var melhor: Vector2 = pontos[0]
				var melhor_dist := INF
				for p in pontos:
					var ponto_campo: Vector2 = p
					var d: float = ponto_campo.length()
					if d < melhor_dist:
						melhor_dist = d
						melhor = ponto_campo
				centro = melhor
			var dispersao := 0.0
			for p in pontos:
				var ponto_disp: Vector2 = p
				dispersao += ponto_disp.distance_to(centro)
			dispersao /= float(pontos.size())
			raio = clampf(dispersao * 1.2, 35.0, 90.0)
		else:
			# Bioma raro nesta seed: usa o ponto extremo dele.
			if tipo == "montanha":
				centro = ponto_mais_alto
			elif tipo == "deserto":
				centro = ponto_mais_seco
			else:
				centro = ponto_mais_umido
			raio = 45.0
		var area: Dictionary = modelo.duplicate(true)
		area["centro"] = [centro.x, centro.y]
		area["raio"] = raio
		areas.append(area)
	return areas


# Lagos de verdade: Lago do Vale perto do spawn e Pântano Nebuloso na
# região de pântano. Cada lago vira um ponto de pesca em fishing_spot.gd.
# O lago fica em terra baixa (altura 0 a 2), nunca abaixo do mar: o ponto
# mais baixo só é aceito se não houver ponto seco no raio de busca.
static func encontrar_lagos(areas: Array) -> Array:
	_garantir_configurado()
	# Lago do Vale: o ponto mais baixo num raio de 120 m do spawn,
	# preferindo terra seca (altura >= 0) para o disco não ficar debaixo
	# do mar.
	var melhor_lago := Vector2.ZERO
	var menor_altura := INF
	var melhor_lago_seco := Vector2.ZERO
	var menor_altura_seca := INF
	var raio_busca := 120.0
	var passo := 8.0
	var gx := -raio_busca
	while gx <= raio_busca:
		var gz := -raio_busca
		while gz <= raio_busca:
			if Vector2(gx, gz).length() > raio_busca:
				gz += passo
				continue
			var h := altura(gx, gz)
			if h < menor_altura:
				menor_altura = h
				melhor_lago = Vector2(gx, gz)
			if h >= 0.0 and h < menor_altura_seca:
				menor_altura_seca = h
				melhor_lago_seco = Vector2(gx, gz)
			gz += passo
		gx += passo
	if menor_altura_seca < INF:
		melhor_lago = melhor_lago_seco
	var lagos: Array = [{
		"id": "lago_inicio", "nome": "Lago do Vale", "tipo_ponto": "lago",
		"centro": [melhor_lago.x, melhor_lago.y],
		"posicao": Vector3(melhor_lago.x, altura(melhor_lago.x, melhor_lago.y), melhor_lago.y),
		"cor": "3d8fd1", "recarga": 18.0, "raio_agua": 6.0,
	}]
	# Pântano Nebuloso: o ponto de pântano mais perto do centro da região
	# de pântano (um ponto real do bioma, não a média, que pode cair no mar).
	var centro_pantano := Vector2.ZERO
	for area in areas:
		if area is Dictionary and str(area.get("tipo", "")) == "pantano":
			var c: Array = area.get("centro", [])
			if c.size() >= 2:
				centro_pantano = Vector2(float(c[0]), float(c[1]))
			break
	var ponto_pantano := centro_pantano
	var melhor_dist := INF
	var px := -_tamanho * 0.5
	while px <= _tamanho * 0.5:
		var pz := -_tamanho * 0.5
		while pz <= _tamanho * 0.5:
			if bioma(px, pz) == "pantano":
				var d := Vector2(px, pz).distance_to(centro_pantano)
				if d < melhor_dist:
					melhor_dist = d
					ponto_pantano = Vector2(px, pz)
			pz += 16.0
		px += 16.0
	lagos.append({
		"id": "pantano", "nome": "Pântano Nebuloso", "tipo_ponto": "pantano",
		"centro": [ponto_pantano.x, ponto_pantano.y],
		"posicao": Vector3(ponto_pantano.x, altura(ponto_pantano.x, ponto_pantano.y), ponto_pantano.y),
		"cor": "50685a", "recarga": 18.0, "raio_agua": 5.0,
	})
	return lagos


# Coloca a cidade inicial por regra (tipo fixo, lugar por regra):
# campo, altura 1,5 a 9, terreno plano (variação até 1,5 m em 20 m),
# a no máximo 150 m do spawn e 80 m da água. O melhor ponto vence;
# o achatamento garante o chão plano mesmo se o ponto não for perfeito.
# CORREÇÃO 2026-12-04 — mar sem fim: antes, um ponto abaixo do mar
# só perdia 30 pontos e ainda podia vencer se tudo ao redor fosse
# mar — aí a cidade nascia numa ilha de platô de 20 m no meio do
# mar. Agora ponto com altura < 1,0 é rejeitado de vez (continue),
# e se nenhum ponto passar, o fallback é o ponto mais alto num raio
# de 200 m, achatado para 2 m — nunca mais cidade no mar.
static func colocar_cidade(dados_cidades: Dictionary, lagos: Array, _areas: Array) -> Dictionary:
	_garantir_configurado()
	var modelo: Dictionary = {}
	for entrada in dados_cidades.get("cidades", []):
		if entrada is Dictionary:
			modelo = entrada
			break
	if modelo.is_empty():
		modelo = {
			"id": "cidade_vale", "nome": "Vale do Início", "tipo": "capital_inicial",
			"raca_povo": "humanos", "nivel_min": 1, "nivel_max": 4, "raio": 28.0,
			"prefeitura": true, "servicos": ["mercado", "treinador_profissao", "estabulo"],
			"descricao": "Cidade inicial, no campo, perto da água.",
		}
	var melhor := Vector2.ZERO
	var melhor_pontos := -INF
	var achou_ponto := false
	var r := 0.0
	while r <= 200.0:
		var passos := 1 if r <= 0.0 else maxi(8, int(TAU * r / 10.0))
		for i in passos:
			var angulo := TAU * float(i) / float(passos)
			var p := Vector2(cos(angulo) * r, sin(angulo) * r)
			var h := altura(p.x, p.y)
			# Regra dura: abaixo de 1 m é mar/praia — nem entra na disputa.
			if h < 1.0:
				continue
			var b := bioma(p.x, p.y)
			var variacao := _variacao_altura(p, 20.0)
			var pontos := 0.0
			if b == "campo":
				pontos += 40.0
			elif b == "floresta":
				pontos += 10.0
			if h >= 1.5 and h <= 9.0:
				pontos += 30.0
			elif h >= 0.0:
				pontos += 10.0
			else:
				pontos -= 30.0
			pontos -= variacao * 8.0
			if variacao <= 1.5:
				pontos += 20.0
			var dist_origem := p.length()
			if dist_origem <= 150.0:
				pontos += 15.0
			else:
				pontos -= (dist_origem - 150.0) * 0.1
			var dist_agua := INF
			for lago in lagos:
				if lago is Dictionary:
					var c: Array = lago.get("centro", [])
					if c.size() >= 2:
						var d := p.distance_to(Vector2(float(c[0]), float(c[1]))) - float(lago.get("raio_agua", 5.0))
						dist_agua = minf(dist_agua, d)
			if dist_agua <= 80.0:
				pontos += 20.0
			elif dist_agua < INF:
				pontos -= (dist_agua - 80.0) * 0.05
			if pontos > melhor_pontos:
				melhor_pontos = pontos
				melhor = p
				achou_ponto = true
		r += 10.0
	# Fallback: nenhum ponto passou na regra dura — usa o ponto mais
	# alto num raio de 200 m (o platô achata para 2 m depois).
	if not achou_ponto:
		var maior_h := -INF
		var fr := 0.0
		while fr <= 200.0:
			var passos_f := 1 if fr <= 0.0 else maxi(8, int(TAU * fr / 10.0))
			for i in passos_f:
				var angulo_f := TAU * float(i) / float(passos_f)
				var pf := Vector2(cos(angulo_f) * fr, sin(angulo_f) * fr)
				var hf := altura(pf.x, pf.y)
				if hf > maior_h:
					maior_h = hf
					melhor = pf
			fr += 10.0
	_cidade_centro = melhor
	_tem_cidade = true
	_altura_cidade = 2.0
	var cidade: Dictionary = modelo.duplicate(true)
	cidade["centro"] = [melhor.x, melhor.y]
	return cidade


# Maior menos menor altura num círculo (para o teste de terreno plano).
static func _variacao_altura(centro: Vector2, raio: float) -> float:
	var menor := INF
	var maior := -INF
	for i in 8:
		var angulo := TAU * float(i) / 8.0
		var h := altura(centro.x + cos(angulo) * raio, centro.y + sin(angulo) * raio)
		menor = minf(menor, h)
		maior = maxf(maior, h)
	var h_centro := altura(centro.x, centro.y)
	menor = minf(menor, h_centro)
	maior = maxf(maior, h_centro)
	return maior - menor


# Posição de um nó de coleta dentro da região do bioma da profissão.
# Se não achar ponto válido em 40 tentativas, cai perto da cidade.
static func posicao_no_farm(prof_id: String, areas: Array, seed: int) -> Vector3:
	_garantir_configurado()
	var tipo := str(BIOMA_POR_PROFISSAO.get(prof_id, "campo"))
	var area := {}
	for entrada in areas:
		if entrada is Dictionary and str(entrada.get("tipo", "")) == tipo:
			area = entrada
			break
	var rng := RandomNumberGenerator.new()
	rng.seed = absi(seed) + absi(hash(prof_id))
	if not area.is_empty():
		var centro: Array = area.get("centro", [0.0, 0.0])
		var raio := float(area.get("raio", 40.0))
		for _tentativa in 40:
			var angulo := rng.randf_range(0.0, TAU)
			var distancia := sqrt(rng.randf()) * raio * 0.7
			var x := float(centro[0]) + cos(angulo) * distancia
			var z := float(centro[1]) + sin(angulo) * distancia
			var h := altura(x, z)
			if h < 0.0:
				continue
			if tipo == "montanha" and h < 9.0:
				continue
			if tipo == "pantano" and h > 2.0:
				continue
			return Vector3(x, h, z)
	var base := _cidade_centro if _tem_cidade else Vector2.ZERO
	var angulo2 := rng.randf_range(0.0, TAU)
	var distancia2 := rng.randf_range(12.0, 25.0)
	var x2 := base.x + cos(angulo2) * distancia2
	var z2 := base.y + sin(angulo2) * distancia2
	return Vector3(x2, altura(x2, z2), z2)


# Spawns de um mob dentro da área dele, na mesma contagem do mobs.json.
# O id do spawn continua estável (mob:índice) para o save de respawn.
static func spawns_para_mob(mob: Dictionary, areas: Array, seed: int) -> Array:
	_garantir_configurado()
	var area_id := str(mob.get("area", ""))
	var area := {}
	for entrada in areas:
		if entrada is Dictionary and str(entrada.get("id", "")) == area_id:
			area = entrada
			break
	var quantidade := int(mob.get("spawns", []).size())
	if quantidade <= 0:
		quantidade = 1
	var rng := RandomNumberGenerator.new()
	rng.seed = absi(seed) + absi(hash(str(mob.get("id", ""))))
	var pontos: Array = []
	var centro := Vector2.ZERO
	var raio := 40.0
	if not area.is_empty():
		var c: Array = area.get("centro", [0.0, 0.0])
		if c.size() >= 2:
			centro = Vector2(float(c[0]), float(c[1]))
		raio = float(area.get("raio", 40.0))
	elif _tem_cidade:
		centro = _cidade_centro
	for _i in quantidade:
		var colocado := false
		for _tentativa in 40:
			var angulo := rng.randf_range(0.0, TAU)
			var distancia := sqrt(rng.randf()) * raio * 0.75
			var x := centro.x + cos(angulo) * distancia
			var z := centro.y + sin(angulo) * distancia
			var h := altura(x, z)
			if h < 0.0:
				continue
			pontos.append(Vector3(x, h, z))
			colocado = true
			break
		if not colocado:
			pontos.append(Vector3(centro.x, altura(centro.x, centro.y), centro.y))
	return pontos


# --- Destruição e reconstrução (Fase 3) ---
# NÃO chamado pelo jogo hoje: só um deus supremo (máx. 3) pode destruir
# um planeta, e isso só existe na Fase 3. A função já aplica a regra do
# Jeferson para não precisar mudar o save depois.

# Aplica a perda da destruição no personagem e devolve o resumo.
# A quantidade total de itens perdidos é aleatória, limitada pelo máximo
# configurado; só entram itens Comum, Normal e Raro da mochila. O que está
# equipado não é tocado: equipar tira o item do inventário.
# Gold: -30% do campo "ouro" (ou -15% na destruição parcial).
static func aplicar_perda_destruicao(personagem: Dictionary, catalogo: Dictionary,
		parcial: bool = false, semente: int = 0) -> Dictionary:
	var candidatos: Array = []
	var total_disponivel := 0
	var inventario: Dictionary = personagem.get("inventario", {})
	for item_id in inventario:
		var quantidade := int(inventario[item_id])
		if quantidade <= 0:
			continue
		var item := Inventario.buscar_item(catalogo, str(item_id))
		if item.is_empty() or not RARIDADES_PERDIDAS.has(str(item.get("raridade", ""))):
			continue
		candidatos.append({"id": str(item_id), "quantidade": quantidade})
		total_disponivel += quantidade
	var rng := RandomNumberGenerator.new()
	if semente != 0:
		rng.seed = semente
	else:
		rng.randomize()
	var maximo := PERDA_ITENS_PARCIAL_MAXIMO if parcial else PERDA_ITENS_MAXIMO
	var perder := rng.randi_range(0, mini(maximo, total_disponivel))
	var removidos := 0
	while perder > 0 and not candidatos.is_empty():
		var indice := rng.randi_range(0, candidatos.size() - 1)
		var entrada: Dictionary = candidatos[indice]
		var quantidade_atual := int(entrada.get("quantidade", 0))
		if quantidade_atual <= 1:
			candidatos.remove_at(indice)
		else:
			entrada["quantidade"] = quantidade_atual - 1
		var item_id := str(entrada.get("id", ""))
		var atual := int(inventario.get(item_id, 0))
		if atual <= 1:
			inventario.erase(item_id)
		else:
			inventario[item_id] = atual - 1
		removidos += 1
		perder -= 1
	personagem["inventario"] = inventario
	var fracao_ouro := PERDA_OURO * (0.5 if parcial else 1.0)
	var ouro_antes := int(personagem.get("ouro", 0))
	var ouro_perdido := floori(float(ouro_antes) * fracao_ouro)
	personagem["ouro"] = ouro_antes - ouro_perdido
	return {
		"itens_removidos": removidos,
		"ouro_perdido": ouro_perdido,
		"ouro_restante": int(personagem.get("ouro", 0)),
		"parcial": parcial,
	}


# Destrói o planeta do personagem: aplica a perda, limpa o respawn dos
# mobs e a posição salva, troca a seed e migra para o Refúgio de Aether.
# O mundo novo só é gerado quando o jogo chamar reconstruir_planeta() com
# a seed nova.
static func destruir_planeta(personagem: Dictionary, catalogo: Dictionary,
		nova_seed: int = -1, parcial: bool = false, semente: int = 0) -> Dictionary:
	var perda := aplicar_perda_destruicao(personagem, catalogo, parcial, semente)
	var seed_nova := nova_seed
	if seed_nova < 0:
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		seed_nova = rng.randi()
	personagem["mobs_respawn"] = {}
	personagem.erase("posicao_mundo")
	var planeta: Dictionary = personagem.get("planeta", {}).duplicate(true)
	var antigo_id := str(planeta.get("id", "planeta_vale"))
	var antigo_nome := str(planeta.get("nome", "Vale de Aether"))
	planeta["id"] = "planeta_refugio"
	planeta["nome"] = "Refúgio de Aether"
	planeta["seed"] = seed_nova
	planeta["cidades"] = []
	planeta["migrado_de"] = antigo_id
	planeta["migrado_de_nome"] = antigo_nome
	planeta["migrado_em"] = int(Time.get_unix_time_from_system())
	planeta["destruido"] = true
	planeta["migracao"] = {"destino": "Refúgio de Aether", "em": planeta["migrado_em"]}
	personagem["planeta"] = planeta
	return {"nova_seed": seed_nova, "perda": perda, "planeta": planeta}


# Gera os dados do planeta reconstruído com a seed nova. Fase 3.
static func reconstruir_planeta(nova_seed: int, tamanho: float, dados_areas: Dictionary, dados_cidades: Dictionary) -> Dictionary:
	return gerar_planeta(nova_seed, tamanho, dados_areas, dados_cidades)
