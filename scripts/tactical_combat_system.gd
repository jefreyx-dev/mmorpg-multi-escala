# Marcos 38–46: combate tático por turnos, em grade, para masmorras.
# O sistema é puro e determinístico para rodar headless: grade, movimento,
# economia de ações, iniciativa, superfícies, cobertura, linha de visão,
# empurrão, habilidades com área/concentração, IA tática, salas de masmorra
# com armadilhas e negociação. A cena de combate consome este estado.
extends RefCounted

const ARQUIVO := "res://data/tatico.json"
const LogSystem = preload("res://scripts/log_system.gd")
const Progressao = preload("res://scripts/character_progression.gd")

const DIRECOES := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
const PERFIS := ["agressivo", "cauteloso", "suporte", "comandante"]


static func carregar_dados() -> Dictionary:
	var arquivo := FileAccess.open(ARQUIVO, FileAccess.READ)
	if arquivo == null:
		push_error("Não foi possível abrir res://data/tatico.json")
		return {}
	var dados: Variant = JSON.parse_string(arquivo.get_as_text())
	if dados is Dictionary:
		return dados
	push_error("O arquivo data/tatico.json contém JSON inválido.")
	return {}


static func regra(dados: Dictionary, chave: String, padrao: float = 0.0) -> float:
	var regras: Dictionary = dados.get("regras", {})
	return float(regras.get(chave, padrao))


static func _numero(valor: Variant, padrao: float = 0.0) -> float:
	if valor is int or valor is float:
		return float(valor)
	return padrao


static func _chave(x: int, y: int) -> String:
	return "%d,%d" % [x, y]


static func _par(chave: String) -> Vector2i:
	var partes := chave.split(",")
	if partes.size() != 2:
		return Vector2i(-1, -1)
	return Vector2i(int(partes[0]), int(partes[1]))


static func _rolar(estado: Dictionary, chance: float) -> bool:
	var semente := int(estado.get("rng", 12345))
	semente = (semente * 1103515245 + 12345) % 2147483648
	estado["rng"] = semente
	var valor := float(semente) / 2147483648.0
	return valor < clampf(chance, 0.0, 1.0)


static func _d20(estado: Dictionary) -> int:
	var semente := int(estado.get("rng", 12345))
	semente = (semente * 1103515245 + 12345) % 2147483648
	estado["rng"] = semente
	return (semente % 20) + 1


static func _log(estado: Dictionary, texto: String) -> void:
	var registros: Array = estado.get("log", [])
	registros.append(texto)
	while registros.size() > 40:
		registros.pop_front()
	estado["log"] = registros


static func _unidade(estado: Dictionary, unidade_id: String) -> Dictionary:
	for unidade in estado.get("unidades", []):
		if unidade is Dictionary and str(unidade.get("id", "")) == unidade_id:
			return unidade
	return {}


static func _viva(unidade: Dictionary) -> bool:
	return not unidade.is_empty() and not bool(unidade.get("caido", false)) \
		and not bool(unidade.get("rendido", false)) and _numero(unidade.get("vida", 0.0)) > 0.0


static func _unidades_vivas(estado: Dictionary, time: String = "") -> Array:
	var resultado: Array = []
	for unidade in estado.get("unidades", []):
		if not unidade is Dictionary:
			continue
		if not time.is_empty() and str(unidade.get("time", "")) != time:
			continue
		if _viva(unidade):
			resultado.append(unidade)
	return resultado


static func _ocupante(estado: Dictionary, x: int, y: int, ignorar_id: String = "") -> Dictionary:
	for unidade in estado.get("unidades", []):
		if not unidade is Dictionary or not _viva(unidade):
			continue
		if str(unidade.get("id", "")) == ignorar_id:
			continue
		if int(unidade.get("x", -1)) == x and int(unidade.get("y", -1)) == y:
			return unidade
	return {}


static func _obstaculo(estado: Dictionary, x: int, y: int) -> bool:
	for celula in estado.get("obstaculos", []):
		if celula is Array and celula.size() >= 2 \
			and int(celula[0]) == x and int(celula[1]) == y:
			return true
	return false


static func _elevado(estado: Dictionary, x: int, y: int) -> bool:
	for celula in estado.get("elevacoes", []):
		if celula is Array and celula.size() >= 2 \
			and int(celula[0]) == x and int(celula[1]) == y:
			return true
	return false


static func superficie(estado: Dictionary, x: int, y: int) -> String:
	var superficies: Dictionary = estado.get("superficies", {})
	return str(superficies.get(_chave(x, y), ""))


static func _custo_celula(estado: Dictionary, x: int, y: int) -> float:
	if _obstaculo(estado, x, y):
		return INF
	var custo := 1.0
	if _elevado(estado, x, y):
		custo += 1.0
	match superficie(estado, x, y):
		"agua", "lama":
			custo += 1.0
		"gelo":
			custo += 1.0
		"fogo", "veneno":
			custo += 0.0
	return custo


static func _dentro(estado: Dictionary, x: int, y: int) -> bool:
	var tamanho := int(estado.get("tamanho", 7))
	return x >= 0 and y >= 0 and x < tamanho and y < tamanho


static func _distancia(a: Dictionary, b: Dictionary) -> int:
	var dx := absi(int(a.get("x", 0)) - int(b.get("x", 0)))
	var dy := absi(int(a.get("y", 0)) - int(b.get("y", 0)))
	return maxi(dx, dy)


static func criar_estado(personagem: Dictionary, inimigos: Array = [], opcoes: Dictionary = {}) -> Dictionary:
	var dados: Dictionary = opcoes.get("dados", {}) if opcoes.get("dados") is Dictionary else carregar_dados()
	if dados.is_empty():
		dados = carregar_dados()
	var tamanho := int(opcoes.get("tamanho", regra(dados, "tamanho", 7.0)))
	var obstaculos: Array = dados.get("obstaculos", [])
	var elevacoes: Array = dados.get("elevacoes", [])
	var superficies: Dictionary = dados.get("superficies", {})
	var estado := {
		"tamanho": tamanho,
		"obstaculos": obstaculos.duplicate(true),
		"elevacoes": elevacoes.duplicate(true),
		"superficies": superficies.duplicate(true),
		"unidades": [],
		"ordem": [],
		"turno": -1,
		"rodada": 1,
		"pulados": [],
		"encerrado": false,
		"vitoria": false,
		"negociado": false,
		"fuga": false,
		"rng": int(opcoes.get("seed", Time.get_unix_time_from_system())),
		"log": [],
		"xp_total": 0,
	}

	var atributos: Dictionary = personagem.get("atributos", {})
	var derivados: Dictionary = Progressao.calcular_derivados(personagem)
	var vida_jogador := maxi(1, roundi(_numero(derivados.get("vida_maxima", 60.0), 60.0)))
	var jogador := {
		"id": "jogador",
		"nome": str(personagem.get("nome", "Herói")),
		"time": "jogador",
		"x": int(opcoes.get("jogador_x", 1)),
		"y": int(opcoes.get("jogador_y", tamanho / 2)),
		"vida": float(vida_jogador),
		"vida_maxima": float(vida_jogador),
		"destreza": _numero(atributos.get("destreza", 20.0), 20.0),
		"forca": _numero(atributos.get("forca", 20.0), 20.0),
		"sabedoria": _numero(atributos.get("sabedoria", 20.0), 20.0),
		"carisma": _numero(atributos.get("carisma", 20.0), 20.0),
		"dano": 8.0 + _numero(atributos.get("forca", 20.0), 20.0) * 0.25,
		"defesa": 0.0,
		"movimento_max": regra(dados, "movimento", 3.0),
		"movimento": regra(dados, "movimento", 3.0),
		"acoes": {"principal": 1, "bonus": 1, "reacao": 1},
		"mana": 40.0,
		"mana_maxima": 40.0,
		"recargas": {},
		"perfil": "jogador",
		"moral": regra(dados, "moral_inicial", 60.0),
		"concentracao": {},
		"defendendo": false,
		"escondido": false,
		"ajuda_bonus": 0.0,
		"xp": 0,
	}
	estado["unidades"].append(jogador)

	var modelos: Array = inimigos if not inimigos.is_empty() else [{
		"nome": "Guardião da Cripta", "vida": 42.0, "dano": 7.0, "destreza": 18.0,
		"perfil": "agressivo", "xp": 80,
	}]
	var indice := 0
	for entrada in modelos:
		if not entrada is Dictionary:
			continue
		indice += 1
		var modelo: Dictionary = entrada
		var x := int(modelo.get("x", tamanho - 1 - (indice % 2)))
		var y := int(modelo.get("y", 1 + ((indice - 1) * 2) % tamanho))
		var vida := maxf(1.0, _numero(modelo.get("vida", 40.0), 40.0))
		var perfil := str(modelo.get("perfil", "agressivo"))
		if not PERFIS.has(perfil):
			perfil = "agressivo"
		estado["unidades"].append({
			"id": str(modelo.get("id", "inimigo_%d" % indice)),
			"nome": str(modelo.get("nome", "Inimigo %d" % indice)),
			"time": "inimigo",
			"x": x,
			"y": y,
			"vida": vida,
			"vida_maxima": vida,
			"destreza": _numero(modelo.get("destreza", 16.0), 16.0),
			"forca": _numero(modelo.get("forca", 16.0), 16.0),
			"sabedoria": _numero(modelo.get("sabedoria", 14.0), 14.0),
			"carisma": _numero(modelo.get("carisma", 12.0), 12.0),
			"dano": maxf(1.0, _numero(modelo.get("dano", 6.0), 6.0)),
			"defesa": 0.0,
			"movimento_max": regra(dados, "movimento", 3.0),
			"movimento": regra(dados, "movimento", 3.0),
			"acoes": {"principal": 1, "bonus": 1, "reacao": 1},
			"mana": 20.0,
			"mana_maxima": 20.0,
			"recargas": {},
			"perfil": perfil,
			"moral": _numero(modelo.get("moral", regra(dados, "moral_inicial", 60.0))),
			"concentracao": {},
			"defendendo": false,
			"escondido": false,
			"ajuda_bonus": 0.0,
			"xp": int(modelo.get("xp", 60)),
		})
		estado["xp_total"] = int(estado.get("xp_total", 0)) + int(modelo.get("xp", 60))

	var surpresa := str(opcoes.get("surpresa", ""))
	if surpresa == "jogador":
		for unidade in estado["unidades"]:
			if unidade is Dictionary and str(unidade.get("time", "")) == "inimigo":
				estado["pulados"].append(str(unidade.get("id", "")))
		_log(estado, "Emboscada: os inimigos perdem o primeiro turno.")
	elif surpresa == "inimigo":
		estado["pulados"].append("jogador")
		_log(estado, "Emboscada: o herói perde o primeiro turno.")
	estado["ordem"] = iniciativa(estado)
	_log(estado, "Iniciativa definida: %s" % ", ".join(estado["ordem"]))
	return estado


static func iniciativa(estado: Dictionary) -> Array:
	var lista: Array = []
	for unidade in estado.get("unidades", []):
		if unidade is Dictionary and _viva(unidade):
			lista.append(unidade)
	lista.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var da := _numero(a.get("destreza", 0.0))
		var db := _numero(b.get("destreza", 0.0))
		if not is_equal_approx(da, db):
			return da > db
		return str(a.get("id", "")) < str(b.get("id", ""))
	)
	var ordem: Array = []
	for unidade in lista:
		ordem.append(str(unidade.get("id", "")))
	return ordem


static func alcance_movimento(estado: Dictionary, unidade_id: String) -> Dictionary:
	var unidade := _unidade(estado, unidade_id)
	if not _viva(unidade):
		return {}
	var inicio := Vector2i(int(unidade.get("x", 0)), int(unidade.get("y", 0)))
	var limite := _numero(unidade.get("movimento", 0.0))
	var custos := {_chave(inicio.x, inicio.y): 0.0}
	var fila: Array = [[0.0, inicio.x, inicio.y]]
	while not fila.is_empty():
		fila.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
		var atual: Array = fila.pop_front()
		var custo_atual := float(atual[0])
		var x := int(atual[1])
		var y := int(atual[2])
		for direcao: Vector2i in DIRECOES:
			var nx: int = x + direcao.x
			var ny: int = y + direcao.y
			if not _dentro(estado, nx, ny) or _obstaculo(estado, nx, ny):
				continue
			if not _ocupante(estado, nx, ny, unidade_id).is_empty():
				continue
			var novo := custo_atual + _custo_celula(estado, nx, ny)
			if novo > limite + 0.001:
				continue
			var chave := _chave(nx, ny)
			if not custos.has(chave) or novo < float(custos[chave]) - 0.001:
				custos[chave] = novo
				fila.append([novo, nx, ny])
	return custos


static func caminho(estado: Dictionary, unidade_id: String, destino: Vector2i) -> Array:
	var unidade := _unidade(estado, unidade_id)
	if not _viva(unidade):
		return []
	if not _dentro(estado, destino.x, destino.y) or _obstaculo(estado, destino.x, destino.y):
		return []
	if not _ocupante(estado, destino.x, destino.y, unidade_id).is_empty():
		return []
	var inicio := Vector2i(int(unidade.get("x", 0)), int(unidade.get("y", 0)))
	var custos := {_chave(inicio.x, inicio.y): 0.0}
	var anterior := {}
	var fila: Array = [[0.0, inicio.x, inicio.y]]
	while not fila.is_empty():
		fila.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
		var atual: Array = fila.pop_front()
		var custo_atual := float(atual[0])
		var x := int(atual[1])
		var y := int(atual[2])
		if x == destino.x and y == destino.y:
			break
		for direcao: Vector2i in DIRECOES:
			var nx: int = x + direcao.x
			var ny: int = y + direcao.y
			if not _dentro(estado, nx, ny) or _obstaculo(estado, nx, ny):
				continue
			if not _ocupante(estado, nx, ny, unidade_id).is_empty():
				continue
			var novo := custo_atual + _custo_celula(estado, nx, ny)
			var chave := _chave(nx, ny)
			if not custos.has(chave) or novo < float(custos[chave]) - 0.001:
				custos[chave] = novo
				anterior[chave] = _chave(x, y)
				fila.append([novo, nx, ny])
	var alvo := _chave(destino.x, destino.y)
	if not custos.has(alvo):
		return []
	var passos: Array = []
	var atual_chave := alvo
	while atual_chave != _chave(inicio.x, inicio.y):
		var ponto := _par(atual_chave)
		passos.push_front(ponto)
		if not anterior.has(atual_chave):
			return []
		atual_chave = str(anterior[atual_chave])
	return passos


static func mover(estado: Dictionary, unidade_id: String, destino: Vector2i) -> Dictionary:
	if bool(estado.get("encerrado", false)):
		return {"ok": false, "texto": "O combate já terminou."}
	var unidade := _unidade(estado, unidade_id)
	if not _viva(unidade):
		return {"ok": false, "texto": "Unidade inválida."}
	var passos := caminho(estado, unidade_id, destino)
	if passos.is_empty():
		return {"ok": false, "texto": "Movimento insuficiente ou célula bloqueada."}
	var custo := 0.0
	for passo in passos:
		custo += _custo_celula(estado, passo.x, passo.y)
	if custo > _numero(unidade.get("movimento", 0.0)) + 0.001:
		return {"ok": false, "texto": "Movimento insuficiente ou célula bloqueada."}
	unidade["x"] = destino.x
	unidade["y"] = destino.y
	unidade["movimento"] = maxf(0.0, _numero(unidade.get("movimento", 0.0)) - custo)
	_log(estado, "%s moveu-se para (%d,%d)." % [str(unidade.get("nome", "Unidade")), destino.x, destino.y])
	var efeito := _aplicar_efeito_celula(estado, unidade)
	var resultado := {
		"ok": true, "custo": custo,
		"texto": "%s moveu-se." % str(unidade.get("nome", "Unidade")),
	}
	if not efeito.is_empty():
		resultado["efeito"] = efeito
	return resultado


static func _aplicar_efeito_celula(estado: Dictionary, unidade: Dictionary) -> Dictionary:
	var x := int(unidade.get("x", 0))
	var y := int(unidade.get("y", 0))
	var tipo := superficie(estado, x, y)
	if tipo.is_empty():
		return {}
	var resultado := {"superficie": tipo}
	match tipo:
		"fogo":
			var dano := regra(carregar_dados(), "dano_fogo", 4.0) * (1.0 + int(estado.get("rodada", 1)) * 0.1)
			_aplicar_dano(estado, unidade, dano)
			resultado["dano"] = dano
			resultado["texto"] = "As chamas queimam %s." % str(unidade.get("nome", "a unidade"))
		"veneno":
			_aplicar_dano(estado, unidade, 3.0)
			resultado["dano"] = 3.0
			resultado["texto"] = "O veneno corrói %s." % str(unidade.get("nome", "a unidade"))
		"gelo":
			if _rolar(estado, 0.35):
				unidade["movimento"] = 0.0
				resultado["escorregou"] = true
				resultado["texto"] = "%s escorrega no gelo." % str(unidade.get("nome", "A unidade"))
		"lama":
			unidade["movimento"] = maxf(0.0, _numero(unidade.get("movimento", 0.0)) - 1.0)
			resultado["lentidao"] = true
		"agua":
			resultado["texto"] = "A água dificulta o avanço."
		"sombra":
			unidade["escondido"] = true
			resultado["texto"] = "A sombra oculta %s." % str(unidade.get("nome", "a unidade"))
	return resultado


static func aplicar_superficie(estado: Dictionary, x: int, y: int, tipo: String) -> void:
	if not _dentro(estado, x, y) or _obstaculo(estado, x, y):
		return
	var superficies: Dictionary = estado.get("superficies", {})
	var chave := _chave(x, y)
	var atual := str(superficies.get(chave, ""))
	if atual == tipo:
		return
	if (atual == "agua" and tipo == "gelo") or (atual == "gelo" and tipo == "agua"):
		superficies[chave] = "gelo"
		_log(estado, "Água e gelo formam uma placa escorregadia.")
	elif (atual == "fogo" and tipo == "oleo") or (atual == "oleo" and tipo == "fogo"):
		superficies.erase(chave)
		_log(estado, "Fogo e óleo explodem na célula (%d,%d)." % [x, y])
		for unidade in estado.get("unidades", []):
			if unidade is Dictionary and _viva(unidade):
				var dx := absi(int(unidade.get("x", 0)) - x)
				var dy := absi(int(unidade.get("y", 0)) - y)
				if maxi(dx, dy) <= 1:
					_aplicar_dano(estado, unidade, 10.0)
	elif (atual == "fogo" and tipo == "agua") or (atual == "agua" and tipo == "fogo"):
		superficies[chave] = "vapor"
		_log(estado, "O vapor cobre a célula (%d,%d)." % [x, y])
	else:
		superficies[chave] = tipo
	estado["superficies"] = superficies


static func remover_superficie(estado: Dictionary, x: int, y: int) -> void:
	var superficies: Dictionary = estado.get("superficies", {})
	superficies.erase(_chave(x, y))
	estado["superficies"] = superficies


static func _aplicar_dano(estado: Dictionary, alvo: Dictionary, dano: float) -> float:
	if not _viva(alvo):
		return 0.0
	var defesa := _numero(alvo.get("defesa", 0.0))
	var final := maxf(0.0, dano - defesa)
	if bool(alvo.get("defendendo", false)):
		final *= 0.5
	alvo["vida"] = maxf(0.0, _numero(alvo.get("vida", 0.0)) - final)
	if _numero(alvo.get("vida", 0.0)) <= 0.0:
		alvo["caido"] = true
		_log(estado, "%s cai." % str(alvo.get("nome", "Unidade")))
	var concentracao: Dictionary = alvo.get("concentracao", {})
	if not concentracao.is_empty() and final > 0.0:
		quebrar_concentracao(estado, alvo, final)
	return final


static func quebrar_concentracao(estado: Dictionary, unidade: Dictionary, dano: float) -> bool:
	var concentracao: Dictionary = unidade.get("concentracao", {})
	if concentracao.is_empty():
		return false
	var dificuldade := 10 + roundi(dano / 2.0)
	var rolagem := _d20(estado) + roundi(_numero(unidade.get("sabedoria", 10.0)) / 4.0)
	if rolagem < dificuldade:
		unidade["concentracao"] = {}
		_log(estado, "A concentração de %s foi quebrada pelo dano." % str(unidade.get("nome", "unidade")))
		return true
	return false


static func _linha_livre(estado: Dictionary, de: Vector2i, ate: Vector2i) -> bool:
	var dx := absi(ate.x - de.x)
	var dy := absi(ate.y - de.y)
	var sx := 1 if de.x < ate.x else -1
	var sy := 1 if de.y < ate.y else -1
	var erro := dx - dy
	var x := de.x
	var y := de.y
	while true:
		if not (x == de.x and y == de.y) and not (x == ate.x and y == ate.y):
			if _obstaculo(estado, x, y):
				return false
		if x == ate.x and y == ate.y:
			break
		var e2 := erro * 2
		if e2 > -dy:
			erro -= dy
			x += sx
		if e2 < dx:
			erro += dx
			y += sy
	return true


static func linha_de_visao(estado: Dictionary, origem_id: String, alvo_id: String) -> bool:
	var origem := _unidade(estado, origem_id)
	var alvo := _unidade(estado, alvo_id)
	if origem.is_empty() or alvo.is_empty():
		return false
	return _linha_livre(
		estado,
		Vector2i(int(origem.get("x", 0)), int(origem.get("y", 0))),
		Vector2i(int(alvo.get("x", 0)), int(alvo.get("y", 0)))
	)


static func cobertura(estado: Dictionary, atacante_id: String, alvo_id: String) -> String:
	var atacante := _unidade(estado, atacante_id)
	var alvo := _unidade(estado, alvo_id)
	if atacante.is_empty() or alvo.is_empty():
		return "nenhuma"
	var ax := int(atacante.get("x", 0))
	var ay := int(atacante.get("y", 0))
	var tx := int(alvo.get("x", 0))
	var ty := int(alvo.get("y", 0))
	var dir_x := signi(tx - ax)
	var dir_y := signi(ty - ay)
	var protecoes := 0
	# Obstáculos imediatamente à frente/ao lado do alvo, na direção do ataque.
	for celula in [[tx - dir_x, ty - dir_y], [tx - dir_y, ty - dir_x], [tx + dir_y, ty + dir_x]]:
		if _obstaculo(estado, int(celula[0]), int(celula[1])):
			protecoes += 1
	if _elevado(estado, tx, ty):
		protecoes += 1
	if protecoes >= 2:
		return "forte"
	if protecoes == 1:
		return "leve"
	return "nenhuma"


static func atacar(estado: Dictionary, atacante_id: String, alvo_id: String) -> Dictionary:
	if bool(estado.get("encerrado", false)):
		return {"ok": false, "texto": "O combate já terminou."}
	var atacante := _unidade(estado, atacante_id)
	var alvo := _unidade(estado, alvo_id)
	if not _viva(atacante) or not _viva(alvo):
		return {"ok": false, "texto": "Alvo inválido."}
	if str(atacante.get("time", "")) == str(alvo.get("time", "")):
		return {"ok": false, "texto": "Não se ataca um aliado."}
	var acoes: Dictionary = atacante.get("acoes", {})
	if int(acoes.get("principal", 0)) <= 0:
		return {"ok": false, "texto": "A ação principal deste turno já foi usada."}
	if _distancia(atacante, alvo) > 1:
		return {"ok": false, "texto": "O alvo está longe demais."}
	if not _linha_livre(estado, Vector2i(int(atacante.get("x", 0)), int(atacante.get("y", 0))),
			Vector2i(int(alvo.get("x", 0)), int(alvo.get("y", 0)))):
		return {"ok": false, "texto": "Não há linha de visão."}
	acoes["principal"] = int(acoes.get("principal", 0)) - 1
	atacante["acoes"] = acoes
	var cobertura_alvo := cobertura(estado, atacante_id, alvo_id)
	var chance := regra(carregar_dados(), "chance_acerto", 0.78)
	chance += (_numero(atacante.get("destreza", 10.0)) - _numero(alvo.get("destreza", 10.0))) * 0.004
	chance += _numero(atacante.get("ajuda_bonus", 0.0)) * 0.02
	if bool(atacante.get("escondido", false)):
		chance += 0.15
		atacante["escondido"] = false
	if cobertura_alvo == "leve":
		chance -= 0.15
	elif cobertura_alvo == "forte":
		chance -= 0.30
	if bool(alvo.get("defendendo", false)):
		chance -= 0.10
	chance = clampf(chance, 0.05, 0.95)
	var acertou := _rolar(estado, chance)
	var dano := 0.0
	var critico := false
	if acertou:
		dano = _numero(atacante.get("dano", 1.0))
		if _elevado(estado, int(atacante.get("x", 0)), int(atacante.get("y", 0))):
			dano *= 1.0 + regra(carregar_dados(), "bonus_altura", 0.15)
		dano += _numero(atacante.get("ajuda_bonus", 0.0))
		if _rolar(estado, 0.12):
			critico = true
			dano *= 1.5
		dano = _aplicar_dano(estado, alvo, dano)
	atacante["ajuda_bonus"] = 0.0
	_log(estado, "%s ataca %s%s." % [
		str(atacante.get("nome", "Unidade")), str(alvo.get("nome", "alvo")),
		(" e causa %d de dano" % roundi(dano)) if acertou else " e erra"
	])
	var resultado := {
		"ok": true, "acertou": acertou, "dano": dano, "critico": critico,
		"cobertura": cobertura_alvo,
		"texto": "%s %s %s%s." % [
			str(atacante.get("nome", "Unidade")),
			"acerta" if acertou else "erra",
			str(alvo.get("nome", "o alvo")),
			(" (%d de dano%s)" % [roundi(dano), ", crítico" if critico else ""]) if acertou else "",
		],
	}
	_verificar_fim(estado)
	return resultado


static func defender(estado: Dictionary, unidade_id: String) -> Dictionary:
	var unidade := _unidade(estado, unidade_id)
	if not _viva(unidade):
		return {"ok": false, "texto": "Unidade inválida."}
	var acoes: Dictionary = unidade.get("acoes", {})
	if int(acoes.get("principal", 0)) <= 0:
		return {"ok": false, "texto": "A ação principal deste turno já foi usada."}
	acoes["principal"] = int(acoes.get("principal", 0)) - 1
	unidade["acoes"] = acoes
	unidade["defendendo"] = true
	_log(estado, "%s assume uma guarda defensiva." % str(unidade.get("nome", "Unidade")))
	return {"ok": true, "texto": "%s está na defensiva." % str(unidade.get("nome", "Unidade"))}


static func ajudar(estado: Dictionary, unidade_id: String, aliado_id: String) -> Dictionary:
	var unidade := _unidade(estado, unidade_id)
	var aliado := _unidade(estado, aliado_id)
	if not _viva(unidade) or not _viva(aliado):
		return {"ok": false, "texto": "Aliado inválido."}
	if str(unidade.get("time", "")) != str(aliado.get("time", "")):
		return {"ok": false, "texto": "Só é possível ajudar um aliado."}
	var acoes: Dictionary = unidade.get("acoes", {})
	if int(acoes.get("principal", 0)) <= 0:
		return {"ok": false, "texto": "A ação principal deste turno já foi usada."}
	acoes["principal"] = int(acoes.get("principal", 0)) - 1
	unidade["acoes"] = acoes
	aliado["ajuda_bonus"] = _numero(aliado.get("ajuda_bonus", 0.0)) + 2.0
	_log(estado, "%s ajuda %s." % [str(unidade.get("nome", "Unidade")), str(aliado.get("nome", "aliado"))])
	return {"ok": true, "texto": "%s recebe ajuda." % str(aliado.get("nome", "Aliado"))}


static func esconder(estado: Dictionary, unidade_id: String) -> Dictionary:
	var unidade := _unidade(estado, unidade_id)
	if not _viva(unidade):
		return {"ok": false, "texto": "Unidade inválida."}
	var acoes: Dictionary = unidade.get("acoes", {})
	if int(acoes.get("principal", 0)) <= 0:
		return {"ok": false, "texto": "A ação principal deste turno já foi usada."}
	acoes["principal"] = int(acoes.get("principal", 0)) - 1
	unidade["acoes"] = acoes
	unidade["escondido"] = true
	_log(estado, "%s esconde-se nas sombras." % str(unidade.get("nome", "Unidade")))
	return {"ok": true, "texto": "%s está oculto." % str(unidade.get("nome", "Unidade"))}


static func usar_item(estado: Dictionary, unidade_id: String) -> Dictionary:
	var unidade := _unidade(estado, unidade_id)
	if not _viva(unidade):
		return {"ok": false, "texto": "Unidade inválida."}
	var acoes: Dictionary = unidade.get("acoes", {})
	if int(acoes.get("bonus", 0)) <= 0:
		return {"ok": false, "texto": "A ação bônus deste turno já foi usada."}
	acoes["bonus"] = int(acoes.get("bonus", 0)) - 1
	unidade["acoes"] = acoes
	var antes := _numero(unidade.get("vida", 0.0))
	unidade["vida"] = minf(
		_numero(unidade.get("vida_maxima", antes)),
		antes + _numero(unidade.get("vida_maxima", 60.0)) * 0.25
	)
	var curado := _numero(unidade.get("vida", 0.0)) - antes
	_log(estado, "%s usa um preparado e recupera %d de vida." % [
		str(unidade.get("nome", "Unidade")), roundi(curado)
	])
	return {"ok": true, "texto": "Recuperou %d de vida." % roundi(curado)}


static func empurrar(estado: Dictionary, atacante_id: String, alvo_id: String) -> Dictionary:
	var atacante := _unidade(estado, atacante_id)
	var alvo := _unidade(estado, alvo_id)
	if not _viva(atacante) or not _viva(alvo):
		return {"ok": false, "texto": "Alvo inválido."}
	if _distancia(atacante, alvo) > 1:
		return {"ok": false, "texto": "O alvo está longe demais para empurrar."}
	var acoes: Dictionary = atacante.get("acoes", {})
	if int(acoes.get("principal", 0)) <= 0:
		return {"ok": false, "texto": "A ação principal deste turno já foi usada."}
	acoes["principal"] = int(acoes.get("principal", 0)) - 1
	atacante["acoes"] = acoes
	var dir := Vector2i(
		signi(int(alvo.get("x", 0)) - int(atacante.get("x", 0))),
		signi(int(alvo.get("y", 0)) - int(atacante.get("y", 0)))
	)
	var passos := maxi(1, roundi(_numero(atacante.get("forca", 10.0)) / 8.0))
	var movidos := 0
	var altura_origem := _elevado(estado, int(alvo.get("x", 0)), int(alvo.get("y", 0)))
	for i in passos:
		var nx := int(alvo.get("x", 0)) + dir.x
		var ny := int(alvo.get("y", 0)) + dir.y
		if not _dentro(estado, nx, ny) or _obstaculo(estado, nx, ny):
			break
		if not _ocupante(estado, nx, ny, alvo_id).is_empty():
			break
		alvo["x"] = nx
		alvo["y"] = ny
		movidos += 1
	var dano := 0.0
	if movidos > 0 and altura_origem and not _elevado(estado, int(alvo.get("x", 0)), int(alvo.get("y", 0))):
		dano = _aplicar_dano(estado, alvo, 6.0)
		_log(estado, "%s cai da altura e sofre dano de impacto." % str(alvo.get("nome", "O alvo")))
	_log(estado, "%s empurra %s por %d célula(s)." % [
		str(atacante.get("nome", "Unidade")), str(alvo.get("nome", "alvo")), movidos
	])
	_verificar_fim(estado)
	return {
		"ok": true, "movidos": movidos, "dano": dano,
		"texto": "Empurrou %s por %d célula(s)%s." % [
			str(alvo.get("nome", "o alvo")), movidos,
			(" e causou %d de impacto" % roundi(dano)) if dano > 0.0 else "",
		],
	}


static func usar_habilidade(estado: Dictionary, unidade_id: String,
		habilidade_id: String, alvo_celula: Vector2i, dados: Dictionary = {}) -> Dictionary:
	if dados.is_empty():
		dados = carregar_dados()
	var unidade := _unidade(estado, unidade_id)
	if not _viva(unidade):
		return {"ok": false, "texto": "Unidade inválida."}
	var habilidade := _habilidade(dados, habilidade_id)
	if habilidade.is_empty():
		return {"ok": false, "texto": "Habilidade desconhecida."}
	var acao := str(habilidade.get("acao", "principal"))
	var acoes: Dictionary = unidade.get("acoes", {})
	if int(acoes.get(acao, 0)) <= 0:
		return {"ok": false, "texto": "Ação indisponível neste turno."}
	var recargas: Dictionary = unidade.get("recargas", {})
	if int(recargas.get(habilidade_id, 0)) > 0:
		return {"ok": false, "texto": "A habilidade ainda está em recarga."}
	var custo_mana := _numero(habilidade.get("mana", 0.0))
	if _numero(unidade.get("mana", 0.0)) < custo_mana:
		return {"ok": false, "texto": "Mana insuficiente para conjurar."}
	var alcance := int(habilidade.get("alcance", 1))
	var dx := absi(int(unidade.get("x", 0)) - alvo_celula.x)
	var dy := absi(int(unidade.get("y", 0)) - alvo_celula.y)
	if maxi(dx, dy) > alcance:
		return {"ok": false, "texto": "O alvo está longe demais."}
	if not _linha_livre(estado, Vector2i(int(unidade.get("x", 0)), int(unidade.get("y", 0))), alvo_celula):
		return {"ok": false, "texto": "Não há linha de visão."}
	# Células da área precisam existir e não podem ser paredes.
	var area := int(habilidade.get("area", 0))
	var celulas: Array = []
	for oy in range(-area, area + 1):
		for ox in range(-area, area + 1):
			var cx := alvo_celula.x + ox
			var cy := alvo_celula.y + oy
			if _dentro(estado, cx, cy) and not _obstaculo(estado, cx, cy):
				celulas.append(Vector2i(cx, cy))
	if celulas.is_empty():
		return {"ok": false, "texto": "Área inválida."}
	acoes[acao] = int(acoes.get(acao, 0)) - 1
	unidade["acoes"] = acoes
	unidade["mana"] = maxf(0.0, _numero(unidade.get("mana", 0.0)) - custo_mana)
	var recarga := int(habilidade.get("recarga", 0))
	if recarga > 0:
		recargas[habilidade_id] = recarga + 1
	unidade["recargas"] = recargas

	var tipo := str(habilidade.get("tipo", "dano"))
	var afetados := 0
	var dano_total := 0.0
	if tipo == "dano":
		for celula in celulas:
			for alvo in estado.get("unidades", []):
				if not alvo is Dictionary or not _viva(alvo):
					continue
				if str(alvo.get("time", "")) == str(unidade.get("time", "")):
					continue
				if int(alvo.get("x", -1)) != celula.x or int(alvo.get("y", -1)) != celula.y:
					continue
				var dano := _aplicar_dano(estado, alvo, _numero(habilidade.get("dano", 0.0)))
				dano_total += dano
				afetados += 1
	elif tipo == "cura":
		for celula in celulas:
			for aliado in estado.get("unidades", []):
				if not aliado is Dictionary or not _viva(aliado):
					continue
				if str(aliado.get("time", "")) != str(unidade.get("time", "")):
					continue
				if int(aliado.get("x", -1)) != celula.x or int(aliado.get("y", -1)) != celula.y:
					continue
				aliado["vida"] = minf(
					_numero(aliado.get("vida_maxima", 1.0)),
					_numero(aliado.get("vida", 0.0)) + _numero(habilidade.get("cura", 0.0))
				)
				afetados += 1
	elif tipo == "controle":
		for celula in celulas:
			for alvo in estado.get("unidades", []):
				if not alvo is Dictionary or not _viva(alvo):
					continue
				if str(alvo.get("time", "")) == str(unidade.get("time", "")):
					continue
				if int(alvo.get("x", -1)) == celula.x and int(alvo.get("y", -1)) == celula.y:
					alvo["escondido"] = false
					alvo["defendendo"] = false
					alvo["movimento"] = 0.0
					afetados += 1

	var superficie_id := str(habilidade.get("superficie", ""))
	if not superficie_id.is_empty():
		for celula in celulas:
			aplicar_superficie(estado, celula.x, celula.y, superficie_id)
	var concentracao := int(habilidade.get("concentracao", 0))
	if concentracao > 0:
		unidade["concentracao"] = {"habilidade": habilidade_id, "turnos": concentracao}
		_log(estado, "%s concentra-se em %s." % [
			str(unidade.get("nome", "Unidade")), str(habilidade.get("nome", habilidade_id))
		])
	_log(estado, "%s usa %s em (%d,%d)." % [
		str(unidade.get("nome", "Unidade")), str(habilidade.get("nome", habilidade_id)),
		alvo_celula.x, alvo_celula.y
	])
	_verificar_fim(estado)
	return {
		"ok": true, "afetados": afetados, "dano": dano_total,
		"texto": "%s usa %s e afeta %d alvo(s)." % [
			str(unidade.get("nome", "Unidade")), str(habilidade.get("nome", habilidade_id)), afetados
		],
	}


static func _habilidade(dados: Dictionary, habilidade_id: String) -> Dictionary:
	for entrada in dados.get("habilidades", []):
		if entrada is Dictionary and str(entrada.get("id", "")) == habilidade_id:
			return entrada
	return {}


static func habilidades(dados: Dictionary = {}) -> Array:
	if dados.is_empty():
		dados = carregar_dados()
	return dados.get("habilidades", [])


static func fugir(estado: Dictionary, unidade_id: String) -> Dictionary:
	if bool(estado.get("encerrado", false)):
		return {"ok": false, "texto": "O combate já terminou."}
	var unidade := _unidade(estado, unidade_id)
	if not _viva(unidade):
		return {"ok": false, "texto": "Unidade inválida."}
	var acoes: Dictionary = unidade.get("acoes", {})
	if int(acoes.get("principal", 0)) <= 0:
		return {"ok": false, "texto": "A ação principal deste turno já foi usada."}
	acoes["principal"] = int(acoes.get("principal", 0)) - 1
	unidade["acoes"] = acoes
	var chance := 0.5 + (_numero(unidade.get("destreza", 10.0)) - 14.0) * 0.02
	if _rolar(estado, clampf(chance, 0.15, 0.9)):
		estado["encerrado"] = true
		estado["fuga"] = true
		estado["vitoria"] = false
		_log(estado, "A fuga foi bem-sucedida; o encontro termina.")
		return {"ok": true, "fuga": true, "texto": "A fuga foi bem-sucedida; o encontro termina."}
	_log(estado, "A fuga falhou.")
	return {"ok": true, "fuga": false, "texto": "A fuga falhou; ainda é preciso lutar."}


static func proximo_turno(estado: Dictionary) -> String:
	if bool(estado.get("encerrado", false)):
		return ""
	var ordem: Array = estado.get("ordem", [])
	if ordem.is_empty():
		return ""
	var tentativas := 0
	while tentativas < ordem.size() * 2:
		tentativas += 1
		var indice := int(estado.get("turno", -1)) + 1
		if indice >= ordem.size():
			indice = 0
			estado["rodada"] = int(estado.get("rodada", 1)) + 1
			estado["pulados"] = []
		estado["turno"] = indice
		var unidade_id := str(ordem[indice])
		var unidade := _unidade(estado, unidade_id)
		if not _viva(unidade):
			continue
		var pulados: Array = estado.get("pulados", [])
		if pulados.has(unidade_id):
			pulados.erase(unidade_id)
			estado["pulados"] = pulados
			_log(estado, "%s perde o turno por surpresa." % str(unidade.get("nome", "Unidade")))
			continue
		# Início do turno: recargas, ações, defesa e efeitos de superfície.
		var recargas: Dictionary = unidade.get("recargas", {})
		for chave in recargas.keys():
			recargas[chave] = maxi(0, int(recargas[chave]) - 1)
		unidade["recargas"] = recargas
		unidade["movimento"] = _numero(unidade.get("movimento_max", 3.0))
		unidade["acoes"] = {"principal": 1, "bonus": 1, "reacao": 1}
		unidade["defendendo"] = false
		unidade["ajuda_bonus"] = 0.0
		var concentracao: Dictionary = unidade.get("concentracao", {})
		if not concentracao.is_empty():
			concentracao["turnos"] = int(concentracao.get("turnos", 0)) - 1
			if int(concentracao["turnos"]) <= 0:
				unidade["concentracao"] = {}
		_aplicar_efeito_celula(estado, unidade)
		_verificar_fim(estado)
		if bool(estado.get("encerrado", false)):
			return ""
		return unidade_id
	return ""


static func turno_atual(estado: Dictionary) -> Dictionary:
	var ordem: Array = estado.get("ordem", [])
	var indice := int(estado.get("turno", -1))
	if indice < 0 or indice >= ordem.size():
		return {}
	return _unidade(estado, str(ordem[indice]))


static func turno_ia(estado: Dictionary, dados: Dictionary = {}) -> Array:
	if dados.is_empty():
		dados = carregar_dados()
	var unidade := turno_atual(estado)
	if unidade.is_empty() or str(unidade.get("time", "")) != "inimigo":
		return []
	var acoes: Array = []
	var perfil := str(unidade.get("perfil", "agressivo"))
	var vida_fracao := _numero(unidade.get("vida", 0.0)) / maxf(1.0, _numero(unidade.get("vida_maxima", 1.0)))
	var aliados := _unidades_vivas(estado, "inimigo")
	var herois := _unidades_vivas(estado, "jogador")
	if herois.is_empty():
		return acoes
	# Fuga com vida baixa para perfis cautelosos.
	if vida_fracao <= regra(dados, "vida_baixa", 0.32) and perfil == "cauteloso":
		var fuga := fugir(estado, str(unidade.get("id", "")))
		acoes.append(fuga)
		return acoes
	# Suporte: cura o aliado mais ferido.
	if perfil == "suporte":
		var ferido: Dictionary = {}
		for aliado in aliados:
			if _numero(aliado.get("vida", 0.0)) < _numero(aliado.get("vida_maxima", 1.0)) * 0.6:
				if ferido.is_empty() or _numero(aliado.get("vida", 0.0)) < _numero(ferido.get("vida", 0.0)):
					ferido = aliado
		if not ferido.is_empty():
			var cura := usar_habilidade(
				estado, str(unidade.get("id", "")), "prece_restauradora",
				Vector2i(int(ferido.get("x", 0)), int(ferido.get("y", 0))), dados
			)
			if bool(cura.get("ok", false)):
				acoes.append(cura)
				return acoes
	# Comandante: ajuda um aliado próximo antes de atacar.
	if perfil == "comandante" and aliados.size() > 1:
		var aliado: Dictionary = aliados[0]
		if str(aliado.get("id", "")) != str(unidade.get("id", "")):
			var ajuda := ajudar(estado, str(unidade.get("id", "")), str(aliado.get("id", "")))
			if bool(ajuda.get("ok", false)):
				acoes.append(ajuda)
	# Alvo: mais próximo; agressivo prefere o mais ferido.
	var alvo := _escolher_alvo(unidade, herois, perfil)
	if alvo.is_empty():
		return acoes
	# Move em direção ao alvo respeitando o alcance.
	if _distancia(unidade, alvo) > 1:
		var alcance_celulas := alcance_movimento(estado, str(unidade.get("id", "")))
		var melhor := Vector2i(-1, -1)
		var melhor_distancia := 9999
		for chave in alcance_celulas.keys():
			var ponto := _par(str(chave))
			var d := maxi(absi(ponto.x - int(alvo.get("x", 0))), absi(ponto.y - int(alvo.get("y", 0))))
			if d < melhor_distancia:
				melhor_distancia = d
				melhor = ponto
		if melhor.x >= 0 and melhor_distancia < _distancia(unidade, alvo):
			var movimento := mover(estado, str(unidade.get("id", "")), melhor)
			if bool(movimento.get("ok", false)):
				acoes.append(movimento)
	if _distancia(unidade, alvo) <= 1:
		var ataque := atacar(estado, str(unidade.get("id", "")), str(alvo.get("id", "")))
		acoes.append(ataque)
	else:
		# Sem alcance corpo a corpo, tenta uma habilidade à distância.
		var hab := _habilidade(dados, "onda_ignea")
		if not hab.is_empty() and _distancia(unidade, alvo) <= int(hab.get("alcance", 1)):
			var hab_resultado := usar_habilidade(
				estado, str(unidade.get("id", "")), "onda_ignea",
				Vector2i(int(alvo.get("x", 0)), int(alvo.get("y", 0))), dados
			)
			acoes.append(hab_resultado)
	return acoes


static func _escolher_alvo(unidade: Dictionary, alvos: Array, perfil: String) -> Dictionary:
	var melhor: Dictionary = {}
	var melhor_valor := INF
	for alvo in alvos:
		if not alvo is Dictionary or not _viva(alvo):
			continue
		var distancia := float(_distancia(unidade, alvo))
		var valor := distancia
		if perfil == "agressivo":
			valor += _numero(alvo.get("vida", 0.0)) * 0.05
		if valor < melhor_valor:
			melhor_valor = valor
			melhor = alvo
	return melhor


static func _verificar_fim(estado: Dictionary) -> void:
	if bool(estado.get("encerrado", false)):
		return
	var herois := _unidades_vivas(estado, "jogador")
	var inimigos := _unidades_vivas(estado, "inimigo")
	if inimigos.is_empty():
		estado["encerrado"] = true
		estado["vitoria"] = true
		_log(estado, "O encontro foi vencido.")
	elif herois.is_empty():
		estado["encerrado"] = true
		estado["vitoria"] = false
		_log(estado, "O herói caiu.")


static func resultado(estado: Dictionary) -> Dictionary:
	var herois := _unidades_vivas(estado, "jogador")
	var inimigos := _unidades_vivas(estado, "inimigo")
	var jogador := _unidade(estado, "jogador")
	return {
		"encerrado": bool(estado.get("encerrado", false)),
		"vitoria": bool(estado.get("vitoria", false)),
		"fuga": bool(estado.get("fuga", false)),
		"negociado": bool(estado.get("negociado", false)),
		"rodada": int(estado.get("rodada", 1)),
		"vivos_jogador": herois.size(),
		"vivos_inimigos": inimigos.size(),
		"xp": int(estado.get("xp_total", 0)) if bool(estado.get("vitoria", false)) else 0,
		"vida_jogador": _numero(jogador.get("vida", 0.0)),
		"log": estado.get("log", []),
	}


static func resumo(estado: Dictionary) -> String:
	var unidade := turno_atual(estado)
	var linhas: PackedStringArray = []
	linhas.append("Rodada %d — turno de %s" % [
		int(estado.get("rodada", 1)),
		str(unidade.get("nome", "ninguém")) if not unidade.is_empty() else "ninguém",
	])
	linhas.append("Iniciativa: %s" % ", ".join(estado.get("ordem", [])))
	for u in estado.get("unidades", []):
		if not u is Dictionary:
			continue
		var marcador := "◆" if str(u.get("id", "")) == str(unidade.get("id", "")) else "•"
		var estado_texto := "caído" if bool(u.get("caido", false)) else "%d/%d" % [
			roundi(_numero(u.get("vida", 0.0))), roundi(_numero(u.get("vida_maxima", 1.0)))
		]
		linhas.append("%s %s (%s) — %s" % [
			marcador, str(u.get("nome", "Unidade")), str(u.get("time", "")), estado_texto
		])
	return "\n".join(linhas)


# --- Marcos 45: masmorra como tabuleiro, salas, chaves e armadilhas ---

static func criar_masmorra(semente: int, dados: Dictionary = {}) -> Dictionary:
	if dados.is_empty():
		dados = carregar_dados()
	var modelo: Dictionary = dados.get("masmorra", {})
	var salas_modelo: Array = modelo.get("salas", [])
	var salas: Array = []
	var indice := 0
	for entrada in salas_modelo:
		if not entrada is Dictionary:
			continue
		var sala: Dictionary = entrada
		var armadilha: Dictionary = sala.get("armadilha", {})
		salas.append({
			"id": str(sala.get("id", "sala_%d" % indice)),
			"nome": str(sala.get("nome", "Sala %d" % indice)),
			"chave": str(sala.get("chave", "")),
			"armadilha": armadilha.duplicate(true),
			"armadilha_armada": not armadilha.is_empty(),
			"visitada": false,
			"concluida": false,
			"inimigos": 1 + (indice % 2),
		})
		indice += 1
	return {
		"salas": salas,
		"sala_atual": 0,
		"chaves": [],
		"seed": semente,
		"rng": semente,
		"descansos_curtos": 0,
		"resolvida": false,
	}


static func entrar_sala(masmorra: Dictionary, indice: int, dados: Dictionary = {}) -> Dictionary:
	if dados.is_empty():
		dados = carregar_dados()
	var salas: Array = masmorra.get("salas", [])
	if indice < 0 or indice >= salas.size():
		return {"ok": false, "texto": "Sala inexistente."}
	var sala: Dictionary = salas[indice]
	var chave := str(sala.get("chave", ""))
	var chaves: Array = masmorra.get("chaves", [])
	if not chave.is_empty() and not chaves.has(chave):
		return {"ok": false, "texto": "A porta está trancada; falta a %s." % chave}
	sala["visitada"] = true
	masmorra["sala_atual"] = indice
	var resultado := {"ok": true, "sala": sala, "dano": 0.0}
	if bool(sala.get("armadilha_armada", false)):
		var armadilha: Dictionary = sala.get("armadilha", {})
		var dano := _numero(armadilha.get("dano", 5.0))
		sala["armadilha_armada"] = false
		resultado["dano"] = dano
		resultado["texto"] = "A armadilha de %s dispara e causa %d de dano." % [
			str(sala.get("nome", "sala")), roundi(dano)
		]
	else:
		resultado["texto"] = "A sala %s está silenciosa." % str(sala.get("nome", "sala"))
	if indice == salas.size() - 1:
		masmorra["resolvida"] = true
	return resultado


static func desarmar_armadilha(masmorra: Dictionary, indice: int, destreza: float) -> Dictionary:
	var salas: Array = masmorra.get("salas", [])
	if indice < 0 or indice >= salas.size():
		return {"ok": false, "texto": "Sala inexistente."}
	var sala: Dictionary = salas[indice]
	if not bool(sala.get("armadilha_armada", false)):
		return {"ok": false, "texto": "Não há armadilha armada nesta sala."}
	var armadilha: Dictionary = sala.get("armadilha", {})
	var dificuldade := int(armadilha.get("dificuldade", 12))
	var rolagem := _d20(masmorra) + roundi(destreza / 5.0)
	if rolagem >= dificuldade:
		sala["armadilha_armada"] = false
		return {"ok": true, "texto": "A armadilha foi desarmada."}
	return {"ok": false, "texto": "A armadilha resiste aos dedos do herói."}


static func adicionar_chave(masmorra: Dictionary, chave: String) -> void:
	var chaves: Array = masmorra.get("chaves", [])
	if not chaves.has(chave):
		chaves.append(chave)
	masmorra["chaves"] = chaves


static func descanso_curto(vida: float, vida_maxima: float, dados: Dictionary = {}) -> float:
	if dados.is_empty():
		dados = carregar_dados()
	var modelo: Dictionary = dados.get("masmorra", {})
	var fracao := _numero(modelo.get("descanso_curto_fracao", 0.3))
	return minf(vida_maxima, vida + vida_maxima * fracao)


static func descanso_longo(vida: float, vida_maxima: float, dados: Dictionary = {}) -> float:
	if dados.is_empty():
		dados = carregar_dados()
	var modelo: Dictionary = dados.get("masmorra", {})
	return minf(vida_maxima, vida + vida_maxima * _numero(modelo.get("descanso_longo_fracao", 1.0)))


static func salvar_progresso(personagem: Dictionary, masmorra: Dictionary) -> void:
	personagem["masmorra_tatica"] = masmorra.duplicate(true)


static func carregar_progresso(personagem: Dictionary) -> Dictionary:
	var progresso: Variant = personagem.get("masmorra_tatica", {})
	return progresso if progresso is Dictionary else {}


# --- Marco 46: negociação e rendição ---

static func negociar(estado: Dictionary, opcao: String, personagem: Dictionary, dados: Dictionary = {}) -> Dictionary:
	if dados.is_empty():
		dados = carregar_dados()
	if bool(estado.get("encerrado", false)):
		return {"ok": false, "texto": "O encontro já terminou."}
	var jogador := _unidade(estado, "jogador")
	if not _viva(jogador):
		return {"ok": false, "texto": "O herói não pode negociar caído."}
	var modelo: Dictionary = dados.get("negociacao", {})
	var opcoes: Array = modelo.get("opcoes", [])
	if not opcoes.has(opcao):
		return {"ok": false, "texto": "Opção de negociação desconhecida."}
	var base := 0.35
	match opcao:
		"intimidacao":
			base += _numero(jogador.get("forca", 10.0)) * 0.005
		"persuasao":
			base += _numero(jogador.get("carisma", 10.0)) * 0.006
		"barganha":
			base += _numero(jogador.get("carisma", 10.0)) * 0.004 \
				+ _numero(jogador.get("sabedoria", 10.0)) * 0.003
	var moral_media := 0.0
	var inimigos := _unidades_vivas(estado, "inimigo")
	for inimigo in inimigos:
		moral_media += _numero(inimigo.get("moral", 60.0))
	if not inimigos.is_empty():
		moral_media /= float(inimigos.size())
	base += (60.0 - moral_media) * 0.004
	if _rolar(estado, clampf(base, 0.1, 0.9)):
		for inimigo in estado.get("unidades", []):
			if inimigo is Dictionary and str(inimigo.get("time", "")) == "inimigo":
				inimigo["rendido"] = true
				inimigo["caido"] = false
		estado["encerrado"] = true
		estado["vitoria"] = true
		estado["negociado"] = true
		var fracao := _numero(modelo.get("recompensa_negociada_fracao", 0.5))
		estado["xp_total"] = roundi(int(estado.get("xp_total", 0)) * fracao)
		var reputacao := int(modelo.get("reputacao_base", 5))
		var faccoes: Dictionary = personagem.get("faccoes", {}) if personagem.get("faccoes") is Dictionary else {}
		faccoes["masmorra"] = int(faccoes.get("masmorra", 0)) + reputacao
		personagem["faccoes"] = faccoes
		LogSystem.registrar(personagem, "tatico", "Negociou a rendição na masmorra e ganhou reputação.")
		_log(estado, "Negociação bem-sucedida: os inimigos se rendem.")
		return {
			"ok": true, "negociado": true,
			"texto": "Os inimigos se rendem; a recompensa é menor, mas a masmorra recorda sua misericórdia.",
		}
	_log(estado, "A negociação falha e o inimigo endurece.")
	for inimigo in inimigos:
		inimigo["moral"] = _numero(inimigo.get("moral", 60.0)) + 10.0
	return {"ok": true, "negociado": false, "texto": "A negociação falha; a tensão aumenta."}


static func reputacao(personagem: Dictionary, faccao: String) -> int:
	var faccoes: Dictionary = personagem.get("faccoes", {}) if personagem.get("faccoes") is Dictionary else {}
	return int(faccoes.get(faccao, 0))


static func texto_tatico(estado: Dictionary) -> String:
	var linhas: PackedStringArray = [resumo(estado)]
	var registros: Array = estado.get("log", [])
	var inicio := maxi(0, registros.size() - 4)
	for i in range(inicio, registros.size()):
		linhas.append("· %s" % str(registros[i]))
	return "\n".join(linhas)
