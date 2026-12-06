# Marco 78: performance, LOD e streaming.
# O sistema não mede a GPU diretamente: ele aplica orçamentos determinísticos
# de LOD, IA, pooling e chunks, e registra métricas de frame para o HUD de
# debug. O teste de estresse usa a mesma matemática em headless.
extends RefCounted

const ARQUIVO := "res://data/performance.json"


static func carregar_dados() -> Dictionary:
	var arquivo := FileAccess.open(ARQUIVO, FileAccess.READ)
	if arquivo == null:
		return {}
	var dados: Variant = JSON.parse_string(arquivo.get_as_text())
	return dados if dados is Dictionary else {}


static func _numero(valor: Variant, padrao: float = 0.0) -> float:
	if valor is int or valor is float:
		return float(valor)
	return padrao


static func normalizar_personagem(personagem: Dictionary, dados: Dictionary = {}) -> void:
	if dados.is_empty():
		dados = carregar_dados()
	var estado: Dictionary = personagem.get("desempenho", {}) if personagem.get("desempenho") is Dictionary else {}
	var metricas: Dictionary = estado.get("metricas", {}) if estado.get("metricas") is Dictionary else {}
	metricas["frames"] = int(metricas.get("frames", 0))
	metricas["fps_soma"] = _numero(metricas.get("fps_soma", 0.0))
	metricas["fps_min"] = _numero(metricas.get("fps_min", 999.0))
	metricas["hitches"] = int(metricas.get("hitches", 0))
	metricas["memoria_max_mb"] = _numero(metricas.get("memoria_max_mb", 0.0))
	metricas["ultimo_delta"] = _numero(metricas.get("ultimo_delta", 0.0))
	estado["metricas"] = metricas
	estado["pool"] = estado.get("pool", {}) if estado.get("pool") is Dictionary else {}
	estado["chunks_carregados"] = estado.get("chunks_carregados", []) if estado.get("chunks_carregados") is Array else []
	personagem["desempenho"] = estado


static func nivel_lod(distancia: float, dados: Dictionary = {}) -> int:
	if dados.is_empty():
		dados = carregar_dados()
	var lod: Dictionary = dados.get("lod", {})
	var distancias: Array = lod.get("distancias", [18.0, 45.0, 90.0])
	for i in distancias.size():
		if distancia <= _numero(distancias[i]):
			return i
	return distancias.size()


static func detalhe_lod(nivel: int, dados: Dictionary = {}) -> Dictionary:
	if dados.is_empty():
		dados = carregar_dados()
	var niveis: Array = dados.get("lod", {}).get("niveis", [])
	if niveis.is_empty():
		return {"nivel": nivel, "detalhe": 1.0, "custo": 1.0}
	var indice := clampi(nivel, 0, niveis.size() - 1)
	return niveis[indice]


static func orcamento_ia(entidades: Array, dados: Dictionary = {}) -> Dictionary:
	if dados.is_empty():
		dados = carregar_dados()
	var limite := int(dados.get("ia", {}).get("orcamento_por_frame", 48))
	var ordenadas: Array = []
	for entidade in entidades:
		if entidade is Dictionary:
			ordenadas.append(entidade)
	ordenadas.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return _numero(a.get("distancia", 0.0)) < _numero(b.get("distancia", 0.0))
	)
	var ativas: Array = []
	for i in mini(limite, ordenadas.size()):
		ativas.append(str(ordenadas[i].get("id", i)))
	return {
		"ativas": ativas, "total": ordenadas.size(), "limite": limite,
		"economizadas": maxi(0, ordenadas.size() - ativas.size()),
	}


static func selecionar_chunks(posicao: Dictionary, chunks: Array, dados: Dictionary = {}) -> Dictionary:
	if dados.is_empty():
		dados = carregar_dados()
	var regras: Dictionary = dados.get("streaming", {})
	var raio := _numero(regras.get("raio_chunks", 3.0)) * _numero(regras.get("tamanho_chunk", 32.0))
	var limite := int(regras.get("chunks_por_frame", 2))
	var px := _numero(posicao.get("x", 0.0))
	var pz := _numero(posicao.get("z", 0.0))
	var candidatos: Array = []
	for chunk in chunks:
		if not chunk is Dictionary:
			continue
		var cx := _numero(chunk.get("x", 0.0))
		var cz := _numero(chunk.get("z", 0.0))
		var distancia := Vector2(cx - px, cz - pz).length()
		if distancia <= raio:
			candidatos.append({"id": chunk.get("id", ""), "distancia": distancia})
	candidatos.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return _numero(a.get("distancia", 0.0)) < _numero(b.get("distancia", 0.0))
	)
	var carregar: Array = []
	for i in mini(limite, candidatos.size()):
		carregar.append(candidatos[i])
	return {"carregar": carregar, "candidatos": candidatos.size(), "raio": raio, "limite": limite}


static func pool_adquirir(personagem: Dictionary, tipo: String, dados: Dictionary = {}) -> Dictionary:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	var estado: Dictionary = personagem["desempenho"]
	var pool: Dictionary = estado.get("pool", {})
	var tipo_pool: Dictionary = pool.get(tipo, {}) if pool.get(tipo) is Dictionary else {}
	var livre: Array = tipo_pool.get("livres", []) if tipo_pool.get("livres") is Array else []
	var usado: Array = tipo_pool.get("usados", []) if tipo_pool.get("usados") is Array else []
	var id := ""
	var reutilizado := not livre.is_empty()
	if reutilizado:
		id = str(livre.pop_back())
	else:
		tipo_pool["criados"] = int(tipo_pool.get("criados", 0)) + 1
		id = "%s_%d" % [tipo, int(tipo_pool["criados"])]
	usado.append(id)
	tipo_pool["livres"] = livre
	tipo_pool["usados"] = usado
	pool[tipo] = tipo_pool
	estado["pool"] = pool
	personagem["desempenho"] = estado
	return {"ok": true, "id": id, "reutilizado": reutilizado}


static func pool_devolver(personagem: Dictionary, tipo: String, id: String) -> bool:
	normalizar_personagem(personagem)
	var estado: Dictionary = personagem["desempenho"]
	var pool: Dictionary = estado.get("pool", {})
	var tipo_pool: Dictionary = pool.get(tipo, {}) if pool.get(tipo) is Dictionary else {}
	var usado: Array = tipo_pool.get("usados", []) if tipo_pool.get("usados") is Array else []
	var livres: Array = tipo_pool.get("livres", []) if tipo_pool.get("livres") is Array else []
	var indice := usado.find(id)
	if indice < 0:
		return false
	usado.remove_at(indice)
	livres.append(id)
	tipo_pool["usados"] = usado
	tipo_pool["livres"] = livres
	pool[tipo] = tipo_pool
	estado["pool"] = pool
	personagem["desempenho"] = estado
	return true


static func registrar_frame(personagem: Dictionary, delta: float, memoria_mb: float = -1.0,
		dados: Dictionary = {}) -> Dictionary:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	if delta <= 0.0:
		return {"ok": false, "texto": "Delta inválido."}
	var estado: Dictionary = personagem["desempenho"]
	var metricas: Dictionary = estado["metricas"]
	var limite := int(dados.get("metricas", {}).get("frames_para_media", 120))
	var fps := 1.0 / delta
	metricas["frames"] = int(metricas.get("frames", 0)) + 1
	metricas["fps_soma"] = _numero(metricas.get("fps_soma", 0.0)) + fps
	metricas["fps_min"] = minf(_numero(metricas.get("fps_min", 999.0)), fps)
	metricas["ultimo_delta"] = delta
	var hitch_ms := _numero(dados.get("metricas", {}).get("hitch_ms", 50.0))
	if delta * 1000.0 >= hitch_ms:
		metricas["hitches"] = int(metricas.get("hitches", 0)) + 1
	if memoria_mb >= 0.0:
		metricas["memoria_max_mb"] = maxf(_numero(metricas.get("memoria_max_mb", 0.0)), memoria_mb)
	if int(metricas["frames"]) > limite:
		# Janela deslizante simples para não crescer sem limite.
		metricas["fps_soma"] = _numero(metricas["fps_soma"]) * 0.9
		metricas["frames"] = int(limite * 0.9)
	estado["metricas"] = metricas
	personagem["desempenho"] = estado
	return {"ok": true, "fps": fps, "hitch": delta * 1000.0 >= hitch_ms}


static func resumo(personagem: Dictionary, dados: Dictionary = {}) -> Dictionary:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	var metricas: Dictionary = personagem["desempenho"]["metricas"]
	var frames := maxi(1, int(metricas.get("frames", 0)))
	var medio := _numero(metricas.get("fps_soma", 0.0)) / float(frames)
	var alvo := _numero(dados.get("metricas", {}).get("fps_alvo", 60.0))
	return {
		"fps_medio": medio, "fps_min": _numero(metricas.get("fps_min", 0.0)),
		"alvo": alvo, "hitches": int(metricas.get("hitches", 0)),
		"memoria_max_mb": _numero(metricas.get("memoria_max_mb", 0.0)),
		"saudavel": medio >= _numero(dados.get("metricas", {}).get("fps_minimo", 45.0)),
	}


static func texto_hud(personagem: Dictionary, dados: Dictionary = {}) -> String:
	var r := resumo(personagem, dados)
	return "FPS %d (mín %d, alvo %d) | Hitches %d | Memória %d MB | %s" % [
		roundi(_numero(r.get("fps_medio", 0.0))), roundi(_numero(r.get("fps_min", 0.0))),
		roundi(_numero(r.get("alvo", 60.0))), int(r.get("hitches", 0)),
		roundi(_numero(r.get("memoria_max_mb", 0.0))),
		"estável" if bool(r.get("saudavel", false)) else "atenção",
	]


static func teste_estresse(personagem: Dictionary, dados: Dictionary = {}) -> Dictionary:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	var regras: Dictionary = dados.get("estresse", {})
	var entidades := int(regras.get("entidades", 240))
	var ciclos := int(regras.get("ciclos", 60))
	var lista: Array = []
	for i in entidades:
		lista.append({"id": i, "distancia": float(i % 120)})
	var ativos := 0
	var hitches := 0
	for ciclo in ciclos:
		var orcamento := orcamento_ia(lista, dados)
		ativos = maxi(ativos, (orcamento.get("ativas", []) as Array).size())
		# Frame sintético: 16,6 ms é o alvo de 60 FPS. A cada 20 ciclos
		# simulamos um pico de 40 ms para provar que o contador reage.
		var delta := 1.0 / 60.0
		if ciclo % 20 == 19:
			delta = 0.04
		registrar_frame(personagem, delta, 256.0 + entidades * 0.5, dados)
		if delta * 1000.0 >= _numero(dados.get("metricas", {}).get("hitch_ms", 50.0)):
			hitches += 1
	return {
		"ok": true, "entidades": entidades, "ciclos": ciclos, "ia_ativa": ativos,
		"hitches": hitches, "resumo": resumo(personagem, dados),
		"texto": "Estresse: %d entidades, %d ciclos, %d IA ativa." % [entidades, ciclos, ativos],
	}
