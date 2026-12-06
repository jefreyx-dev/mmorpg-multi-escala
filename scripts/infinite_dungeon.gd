# Masmorra Infinita, estilo Diablo 1: andares procedurais que descem sem fim.
# Regras do sistema, sem cena e sem UI: geração do andar por seed, escala
# de dificuldade por andar, elites, chefe a cada 5 andares e saque por
# raridade. A cena em si vive em infinite_dungeon_scene.gd; aqui só se
# pergunta ao gerador. RefCounted, funções static, como profession_system.gd
# e planet_generator.gd.
#
# Seed: seed_base = hash(nome + raca_id) do personagem, guardada no save.
# O andar N usa seed_base + N, então voltar ao mesmo andar gera sempre o
# mesmo layout, os mesmos monstros e o mesmo baú — e descer para um andar
# novo gera um layout novo. Mesma seed + mesmo andar = mesmo andar, sempre.
extends RefCounted

const MobSystem = preload("res://scripts/mob_system.gd")
const Inventario = preload("res://scripts/inventory_system.gd")

const CENA_MASMORRA_INFINITA := "res://scenes/InfiniteDungeon.tscn"
const CENA_MUNDO := "res://scenes/Main.tscn"

# --- Escala de dificuldade (multiplicadores por andar, sobre a base do mob) ---
const VIDA_POR_ANDAR := 0.18
const DANO_POR_ANDAR := 0.12
const XP_POR_ANDAR := 0.15
# A cada 2 andares o nível exibido do mob sobe 1 (o mob em si continua o
# mesmo de mobs.json, só mais forte).
const ANDARES_POR_NIVEL_EXTRA := 2

# --- Elites ---
const ANDAR_MINIMO_ELITE := 2
const CHANCE_ELITE_POR_SALA := 0.15
const MULT_VIDA_ELITE := 1.5
const MULT_DANO_ELITE := 1.5
const MULT_XP_ELITE := 2.0
const BONUS_RARIDADE_ELITE := 0.15

# --- Chefe (a cada 5 andares, como o guardião da cripta) ---
const INTERVALO_CHEFE := 5
const MULT_VIDA_CHEFE := 2.0
const MULT_DANO_CHEFE := 1.5
const MULT_XP_CHEFE := 4.0
const ESCALA_CHEFE := 2.2

# --- Layout (grade de salas ligadas por corredores, Diablo 1) ---
const SALAS_BASE := 4
const SALAS_POR_ANDAR := 2  # +1 sala a cada 2 andares, até o máximo
const SALAS_MAXIMAS := 8
const DISTANCIA_MINIMA_SALAS := 20.0  # >= soma das meias-larguras máximas (9 + 9): salas nunca se sobrepõem
const TENTATIVAS_POSICAO_SALA := 40

# --- Saque ---
const CHANCE_SAQUE_MOB_BASE := 0.20
const CHANCE_SAQUE_MOB_POR_ANDAR := 0.01
const BONUS_SAQUE_ELITE := 0.25
# Raridades que nunca caem no saque aleatório: Ferramenta é ferramenta de
# profissão e Único são itens colocados à mão (ex.: Lâmina do Primeiro Rei).
# A regra é aplicada pela lista `ordem` em sortear_item(), que só contém
# as 6 raridades sorteáveis — nunca Ferramenta nem Único.
const RARIDADES_FORA_DO_SAQUE := ["Ferramenta", "Único"]


# --- Seed e progresso no save ---

# Seed fixa do personagem: nome + raça. Sem "id" no save do personagem,
# então a identidade é o nome; dois personagens com o mesmo nome e a mesma
# raça partilham a mesma masmorra — aceitável, porque o save é por
# personagem e o nome é a chave que o jogador vê.
static func seed_base(personagem: Dictionary) -> int:
	var chave := "%s|%s" % [str(personagem.get("nome", "heroi")), str(personagem.get("raca_id", ""))]
	return absi(hash(chave))


static func seed_andar(seed_base_valor: int, andar: int) -> int:
	return absi(seed_base_valor + maxi(1, andar) * 7919)


static func eh_andar_chefe(andar: int) -> bool:
	return maxi(1, andar) % INTERVALO_CHEFE == 0


# Cria (ou devolve) personagem["masmorra_infinita"]:
# {andar_atual, maior_andar, seed_base}. Não zera nada que já exista.
static func garantir_estado(personagem: Dictionary) -> Dictionary:
	var estado: Dictionary = personagem.get("masmorra_infinita", {})
	if estado.is_empty():
		estado = {
			"andar_atual": 1,
			"maior_andar": 0,
			"seed_base": seed_base(personagem),
		}
		personagem["masmorra_infinita"] = estado
	if int(estado.get("seed_base", 0)) == 0:
		estado["seed_base"] = seed_base(personagem)
	estado["andar_atual"] = maxi(1, int(estado.get("andar_atual", 1)))
	estado["maior_andar"] = maxi(0, int(estado.get("maior_andar", 0)))
	personagem["masmorra_infinita"] = estado
	return estado


# Entrada na masmorra: andar pedido, ou o andar atual salvo, ou 1.
# Atualiza maior_andar e devolve o andar de entrada.
static func entrar(personagem: Dictionary, andar: int = 0) -> int:
	var estado := garantir_estado(personagem)
	var destino := maxi(1, andar) if andar > 0 else maxi(1, int(estado.get("andar_atual", 1)))
	estado["andar_atual"] = destino
	estado["maior_andar"] = maxi(int(estado.get("maior_andar", 0)), destino)
	personagem["masmorra_infinita"] = estado
	return destino


# Descida pela escada: andar + 1, maior_andar atualizado. Devolve o novo andar.
static func descer(personagem: Dictionary) -> int:
	var estado := garantir_estado(personagem)
	var novo := int(estado.get("andar_atual", 1)) + 1
	estado["andar_atual"] = novo
	estado["maior_andar"] = maxi(int(estado.get("maior_andar", 0)), novo)
	personagem["masmorra_infinita"] = estado
	return novo


# Derrota: o jogador volta ao mundo (Main.tscn) no andar em que entrou —
# o andar_atual NÃO muda e o maior_andar NÃO é zerado. A regra vive aqui
# para a cena e o combate a usarem; ver MASMORRA_INFINITA.md.
static func registrar_derrota(personagem: Dictionary) -> Dictionary:
	return garantir_estado(personagem)


static func id_encontro(andar: int, indice: int) -> String:
	return "masmorra_infinita:%d:mob:%d" % [maxi(1, andar), indice]


static func id_bau(andar: int) -> String:
	return "masmorra_infinita:%d:bau" % maxi(1, andar)


static func id_chefe(andar: int) -> String:
	return "masmorra_infinita:%d:chefe" % maxi(1, andar)


# --- Pool de mobs por andar ---

# O teto de nível do pool sobe com o andar e com o nível do jogador:
# andar 1 com jogador nível 1 só libera nível até 3 (javali); andar 10 com
# jogador nível 5 libera até 15, ou seja, todos os 9 mobs de mobs.json.
static func nivel_maximo_pool(andar: int, nivel_jogador: int) -> int:
	return maxi(3, maxi(1, nivel_jogador) + maxi(1, andar))


static func pool_por_andar(mobs: Array, andar: int, nivel_jogador: int) -> Array:
	var teto := nivel_maximo_pool(andar, nivel_jogador)
	var pool: Array = []
	for entrada in mobs:
		if entrada is Dictionary and int(entrada.get("nivel", 1)) <= teto:
			pool.append(entrada)
	if pool.is_empty():
		pool = mobs.duplicate()
	pool.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("nivel", 1)) < int(b.get("nivel", 1)))
	return pool


# --- Escala de um mob para o andar ---

static func escalar_mob(mob: Dictionary, andar: int, elite: bool = false, chefe: bool = false) -> Dictionary:
	var n := maxi(1, andar)
	var mult_vida := 1.0 + VIDA_POR_ANDAR * float(n - 1)
	var mult_dano := 1.0 + DANO_POR_ANDAR * float(n - 1)
	var mult_xp := 1.0 + XP_POR_ANDAR * float(n - 1)
	if elite:
		mult_vida *= MULT_VIDA_ELITE
		mult_dano *= MULT_DANO_ELITE
		mult_xp *= MULT_XP_ELITE
	if chefe:
		mult_vida *= MULT_VIDA_CHEFE
		mult_dano *= MULT_DANO_CHEFE
		mult_xp *= MULT_XP_CHEFE
	var nome := str(mob.get("nome", "Monstro"))
	if chefe:
		nome = "Chefe do Andar %d: %s" % [n, nome]
	elif elite:
		nome = "%s (Elite)" % nome
	return {
		"id": str(mob.get("id", "")),
		"nome": nome,
		"nivel": maxi(1, int(mob.get("nivel", 1)) + (n - 1) / ANDARES_POR_NIVEL_EXTRA),
		"vida": maxi(1, roundi(float(mob.get("vida", 50)) * mult_vida)),
		"dano": maxi(1, roundi(float(mob.get("dano", 10)) * mult_dano)),
		"recompensa_xp": maxi(0, roundi(float(mob.get("recompensa_xp", 0)) * mult_xp)),
		"escala": ESCALA_CHEFE if chefe else clampf(float(mob.get("escala", 1.0)) * (1.25 if elite else 1.0), 0.5, 5.0),
		"cor": str(mob.get("cor", "9e3f3f")),
		"visual": str(mob.get("visual", "fera")),
		"elite": elite,
		"chefe": chefe,
	}


# --- Geração do andar ---

# Gera o andar completo, determinístico por (seed_base, andar).
# Retorno: {andar, seed, chefe, salas, corredores, entrada, saida,
# monstros, bau}. Salas e monstros usam [x, z] (como os spawns de
# mobs.json), para o dicionário continuar serializável em JSON.
static func gerar_andar(seed_base_valor: int, andar: int, nivel_jogador: int) -> Dictionary:
	var n := maxi(1, andar)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_andar(seed_base_valor, n)
	var dados_mobs := MobSystem.carregar_mobs()
	var todos_mobs: Array = MobSystem.listar_mobs(dados_mobs)
	var pool := pool_por_andar(todos_mobs, n, nivel_jogador)
	var chefe := eh_andar_chefe(n)

	var num_salas := mini(SALAS_BASE + n / SALAS_POR_ANDAR, SALAS_MAXIMAS)
	var salas: Array = []
	var corredores: Array = []
	# Sala 1: entrada, sempre na origem, para o jogador saber onde está.
	salas.append({
		"id": 0, "centro": [0.0, 0.0], "tamanho": [14.0, 14.0], "tipo": "entrada",
	})
	# As outras salas nascem ao lado de uma sala já existente, numa das
	# 4 direções, até caber sem encostar nas outras. Se não couber em 40
	# tentativas, a sala é pulada — o andar fica menor, nunca inválido.
	for i in range(1, num_salas):
		var colocada := false
		for tentativa in TENTATIVAS_POSICAO_SALA:
			var pai: Dictionary = salas[rng.randi_range(0, salas.size() - 1)]
			var centro_pai: Array = pai.get("centro", [0.0, 0.0])
			var direcao := rng.randi_range(0, 3)
			var distancia := rng.randf_range(16.0, 24.0)
			var dx := 0.0
			var dz := 0.0
			if direcao == 0:
				dx = distancia
			elif direcao == 1:
				dx = -distancia
			elif direcao == 2:
				dz = distancia
			else:
				dz = -distancia
			var cx := float(centro_pai[0]) + dx
			var cz := float(centro_pai[1]) + dz
			var cabe := true
			for outra in salas:
				var co: Array = outra.get("centro", [0.0, 0.0])
				if Vector2(cx - float(co[0]), cz - float(co[1])).length() < DISTANCIA_MINIMA_SALAS:
					cabe = false
					break
			if not cabe:
				continue
			var tamanho := [rng.randf_range(10.0, 18.0), rng.randf_range(10.0, 16.0)]
			var tipo := "normal"
			if i == num_salas - 1:
				tipo = "chefe" if chefe else "tesouro"
			salas.append({"id": i, "centro": [cx, cz], "tamanho": tamanho, "tipo": tipo})
			# Corredor em L: vai reto num eixo e depois no outro, com o
			# cotovelo no meio do caminho, como os corredores de Diablo 1.
			var meio := [float(centro_pai[0]) + dx, float(centro_pai[1])]
			corredores.append({
				"de": int(pai.get("id", 0)), "para": i,
				"pontos": [centro_pai, meio, [cx, cz]],
			})
			colocada = true
			break
		if not colocada:
			break
	if salas.size() < 2:
		# Nunca devolve um andar de uma sala só: força uma segunda sala.
		salas.append({"id": 1, "centro": [20.0, 0.0], "tamanho": [12.0, 12.0], "tipo": "tesouro"})
		corredores.append({"de": 0, "para": 1, "pontos": [[0.0, 0.0], [10.0, 0.0], [20.0, 0.0]]})

	var ultima: Dictionary = salas[salas.size() - 1]
	var monstros := _gerar_monstros(rng, salas, pool, n, chefe)
	var bau := _gerar_bau(rng, ultima, n, chefe)
	return {
		"andar": n,
		"seed": seed_andar(seed_base_valor, n),
		"chefe": chefe,
		"salas": salas,
		"corredores": corredores,
		"entrada": salas[0].get("centro", [0.0, 0.0]),
		"saida": ultima.get("centro", [0.0, 0.0]),
		"monstros": monstros,
		"bau": bau,
	}


# 1–2 monstros por sala normal; a entrada não tem monstro; a sala final
# tem o chefe (andar de chefe) ou 1 monstro guardando o baú. A partir do
# andar 2, cada sala tem 15% de chance de ter um elite; se nenhum sair,
# o primeiro monstro do andar vira elite — há sempre ao menos 1 por andar.
static func _gerar_monstros(rng: RandomNumberGenerator, salas: Array, pool: Array, andar: int, chefe: bool) -> Array:
	var monstros: Array = []
	var indice := 0
	var tem_elite := false
	for sala in salas:
		var tipo := str(sala.get("tipo", "normal"))
		if tipo == "entrada":
			continue
		var centro: Array = sala.get("centro", [0.0, 0.0])
		var tamanho: Array = sala.get("tamanho", [12.0, 12.0])
		if tipo == "chefe":
			var base_chefe: Dictionary = pool[pool.size() - 1]
			var boss := escalar_mob(base_chefe, andar, false, true)
			boss["posicao"] = [float(centro[0]), float(centro[1])]
			boss["id_encontro"] = id_chefe(andar)
			boss["sala"] = int(sala.get("id", 0))
			monstros.append(boss)
			continue
		var quantidade := rng.randi_range(1, 2)
		for j in quantidade:
			var base: Dictionary = pool[rng.randi_range(0, pool.size() - 1)]
			var elite := false
			if andar >= ANDAR_MINIMO_ELITE and rng.randf() < CHANCE_ELITE_POR_SALA:
				elite = true
				tem_elite = true
			var mob := escalar_mob(base, andar, elite, false)
			var margem_x := maxf(1.0, float(tamanho[0]) * 0.5 - 2.0)
			var margem_z := maxf(1.0, float(tamanho[1]) * 0.5 - 2.0)
			mob["posicao"] = [
				float(centro[0]) + rng.randf_range(-margem_x, margem_x),
				float(centro[1]) + rng.randf_range(-margem_z, margem_z),
			]
			mob["id_encontro"] = id_encontro(andar, indice)
			mob["sala"] = int(sala.get("id", 0))
			monstros.append(mob)
			indice += 1
	if andar >= ANDAR_MINIMO_ELITE and not tem_elite:
		for mob in monstros:
			if not bool(mob.get("chefe", false)):
				var refeito := escalar_mob(_base_por_id(pool, str(mob.get("id", ""))), andar, true, false)
				for chave in ["posicao", "id_encontro", "sala"]:
					refeito[chave] = mob.get(chave)
				monstros[monstros.find(mob)] = refeito
				break
	return monstros


static func _base_por_id(pool: Array, mob_id: String) -> Dictionary:
	for entrada in pool:
		if entrada is Dictionary and str(entrada.get("id", "")) == mob_id:
			return entrada
	return pool[0] if not pool.is_empty() else {}


static func _gerar_bau(rng: RandomNumberGenerator, sala_final: Dictionary, andar: int, chefe: bool) -> Dictionary:
	var centro: Array = sala_final.get("centro", [0.0, 0.0])
	var tamanho: Array = sala_final.get("tamanho", [12.0, 12.0])
	var posicao := [float(centro[0]), float(centro[1]) + float(tamanho[1]) * 0.5 - 2.0]
	return {
		"posicao": posicao,
		"xp": 50 + 25 * maxi(1, andar),
		"itens": loot_por_andar(andar, chefe, {}, rng),
	}


# --- Saque ---

# Sorteia uma raridade para o andar. Pesos: Comum e Normal dominam no
# começo; Raro cresce com o andar; Superior só a partir do 5; Lendário
# só a partir do 10; Supremo só a partir do 20.
static func sortear_raridade(andar: int, rng: RandomNumberGenerator, bonus: float = 0.0) -> String:
	var n := maxi(1, andar)
	var peso_raro := 10.0 + 2.0 * float(n) + bonus * 100.0
	var peso_superior := (5.0 + float(n)) if n >= 5 else 0.0
	var peso_lendario := float(n) if n >= 10 else 0.0
	var peso_supremo := float(n) * 0.5 if n >= 20 else 0.0
	var total := 50.0 + 30.0 + peso_raro + peso_superior + peso_lendario + peso_supremo
	var sorteio := rng.randf() * total
	if sorteio < 50.0:
		return "Comum"
	sorteio -= 50.0
	if sorteio < 30.0:
		return "Normal"
	sorteio -= 30.0
	if sorteio < peso_raro:
		return "Raro"
	sorteio -= peso_raro
	if sorteio < peso_superior:
		return "Superior"
	sorteio -= peso_superior
	if sorteio < peso_lendario:
		return "Lendário"
	return "Supremo"


# Sorteia um item do catálogo com a raridade pedida, respeitando a raça
# (itens com exclusivo_raca de outra raça não caem). Se não houver item
# da raridade, desce um degrau até achar um.
static func sortear_item(raridade: String, catalogo: Dictionary, rng: RandomNumberGenerator, raca_id: String = "") -> Dictionary:
	var ordem: Array[String] = ["Supremo", "Lendário", "Superior", "Raro", "Normal", "Comum"]
	var indice := ordem.find(raridade)
	if indice < 0:
		indice = ordem.size() - 1
	while indice < ordem.size():
		var alvo := ordem[indice]
		var candidatos: Array = []
		for item in catalogo.get("itens", []):
			if not item is Dictionary:
				continue
			if str(item.get("raridade", "")) != alvo:
				continue
			var exclusiva := str(item.get("exclusivo_raca", ""))
			if not exclusiva.is_empty() and not raca_id.is_empty() and exclusiva != raca_id:
				continue
			candidatos.append(item)
		if not candidatos.is_empty():
			return candidatos[rng.randi_range(0, candidatos.size() - 1)]
		indice += 1
	return {}


# Saque do baú do fim do andar: 1 item sempre, 2 no andar de chefe.
# O chefe garante ao menos Raro: se o sorteio cair em Comum/Normal, o
# item é sorteado de novo como Raro.
static func loot_por_andar(andar: int, chefe: bool = false, catalogo: Dictionary = {}, rng: RandomNumberGenerator = null) -> Array:
	var n := maxi(1, andar)
	var gerador: RandomNumberGenerator = rng if rng != null else RandomNumberGenerator.new()
	if rng == null:
		gerador.randomize()
	var itens_catalogo: Dictionary = catalogo if not catalogo.is_empty() else Inventario.carregar_catalogo()
	var quantidade := 2 if chefe else 1
	var saque: Array = []
	for i in quantidade:
		var raridade := sortear_raridade(n, gerador, BONUS_RARIDADE_ELITE if chefe else 0.0)
		if chefe and (raridade == "Comum" or raridade == "Normal"):
			raridade = "Raro"
		var item := sortear_item(raridade, itens_catalogo, gerador)
		if item.is_empty():
			continue
		saque.append({
			"id": str(item.get("id", "")),
			"nome": str(item.get("nome", "")),
			"raridade": str(item.get("raridade", "")),
			"quantidade": 1,
		})
	return saque


# Saque de um monstro derrotado: chance base 20% + 1% por andar
# (+25% se elite, 100% se chefe), com o bônus de raridade do andar.
# A cena chama isto ao voltar do combate, com o rng do id do encontro,
# para o saque ser o mesmo em toda revisita ao andar.
static func sortear_saque_mob(monstro: Dictionary, andar: int, catalogo: Dictionary = {}, rng: RandomNumberGenerator = null) -> Dictionary:
	var gerador: RandomNumberGenerator = rng if rng != null else RandomNumberGenerator.new()
	if rng == null:
		gerador.randomize()
	var chance := CHANCE_SAQUE_MOB_BASE + CHANCE_SAQUE_MOB_POR_ANDAR * float(maxi(1, andar))
	if bool(monstro.get("elite", false)):
		chance += BONUS_SAQUE_ELITE
	if bool(monstro.get("chefe", false)):
		chance = 1.0
	if gerador.randf() >= chance:
		return {}
	var itens_catalogo: Dictionary = catalogo if not catalogo.is_empty() else Inventario.carregar_catalogo()
	var bonus := BONUS_RARIDADE_ELITE if bool(monstro.get("elite", false)) else 0.0
	var raridade := sortear_raridade(andar, gerador, bonus)
	if bool(monstro.get("chefe", false)) and (raridade == "Comum" or raridade == "Normal"):
		raridade = "Raro"
	var item := sortear_item(raridade, itens_catalogo, gerador)
	if item.is_empty():
		return {}
	return {
		"id": str(item.get("id", "")),
		"nome": str(item.get("nome", "")),
		"raridade": str(item.get("raridade", "")),
		"quantidade": 1,
	}


# Configuração de combate de um monstro do andar, no formato que
# combat.gd lê em _aplicar_configuracao_encontro(). O retorno é a
# própria cena da masmorra infinita; a DERROTA é tratada à parte (ver
# cena_derrota): sem vitória, o botão "Voltar ao mundo" do combate leva
# ao mundo, não de volta ao andar — e o andar atual é mantido.
static func config_encontro(monstro: Dictionary, andar: int) -> Dictionary:
	return {
		"id": str(monstro.get("id_encontro", id_encontro(andar, 0))),
		# O id do mob base escolhe a cena animada; os números continuam
		# vindo dos campos já escalados pelo andar.
		"mob_id": str(monstro.get("id", "")),
		"cor": str(monstro.get("cor", "9e3f3f")),
		"visual": str(monstro.get("visual", "fera")),
		"nome": str(monstro.get("nome", "Monstro")),
		"vida": maxi(1, int(monstro.get("vida", 50))),
		"dano": maxi(1, int(monstro.get("dano", 10))),
		"recompensa_xp": maxi(0, int(monstro.get("recompensa_xp", 0))),
		"escala": clampf(float(monstro.get("escala", 1.0)), 0.5, 5.0),
		"nivel": maxi(1, int(monstro.get("nivel", 1))),
		"tipo": "masmorra",
		"cena_retorno": CENA_MASMORRA_INFINITA,
		"cena_derrota": CENA_MUNDO,
	}
