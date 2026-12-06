# Marco 76: guildas, irmandades e reputação.
# Criação com custo, cargos com permissões, cofre, metas com recompensa e
# reputação com facções. Tudo é local e persiste no save.
extends RefCounted

const ARQUIVO := "res://data/guildas.json"
const Mercado = preload("res://scripts/market_system.gd")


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
	var estado: Dictionary = personagem.get("guildas", {}) if personagem.get("guildas") is Dictionary else {}
	estado["atual"] = estado.get("atual", {}) if estado.get("atual") is Dictionary else {}
	estado["faccoes"] = estado.get("faccoes", {}) if estado.get("faccoes") is Dictionary else {}
	estado["titulos"] = estado.get("titulos", []) if estado.get("titulos") is Array else []
	estado["historico"] = estado.get("historico", []) if estado.get("historico") is Array else []
	for faccao_id in dados.get("faccoes", {}):
		if not estado["faccoes"].has(faccao_id):
			estado["faccoes"][faccao_id] = _numero(dados["faccoes"][faccao_id].get("reputacao_inicial", 0.0))
	personagem["guildas"] = estado


static func atual(personagem: Dictionary) -> Dictionary:
	normalizar_personagem(personagem)
	return personagem["guildas"].get("atual", {})


static func criar_guilda(personagem: Dictionary, nome: String, dados: Dictionary = {}) -> Dictionary:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	if not atual(personagem).is_empty():
		return {"ok": false, "texto": "Você já pertence a uma guilda."}
	var nome_limpo := nome.strip_edges()
	if nome_limpo.is_empty():
		return {"ok": false, "texto": "A guilda precisa de um nome."}
	var custo := roundi(_numero(dados.get("custo_criacao", 300.0)))
	if not Mercado.gastar_ouro(personagem, custo):
		return {"ok": false, "texto": "Ouro insuficiente para fundar a guilda."}
	var estado: Dictionary = personagem["guildas"]
	estado["atual"] = {
		"id": "guilda_%d" % (absi(hash(nome_limpo.to_lower())) % 100000),
		"nome": nome_limpo, "lider": str(personagem.get("nome", "O Deus")),
		"membros": [{"nome": str(personagem.get("nome", "O Deus")), "cargo": "lider"}],
		"cofre": 0, "meta": {}, "criada_em": Time.get_unix_time_from_system(),
	}
	personagem["guildas"] = estado
	_ajustar_reputacao(personagem, "irmandade", 10.0, dados)
	_registrar_historico(personagem, "Guilda %s fundada por %d de ouro." % [nome_limpo, custo], dados)
	return {"ok": true, "guilda": estado["atual"], "texto": "A guilda %s foi fundada." % nome_limpo}


static func _membro(personagem: Dictionary, nome: String) -> Dictionary:
	var guilda := atual(personagem)
	for membro in guilda.get("membros", []):
		if membro is Dictionary and str(membro.get("nome", "")) == nome:
			return membro
	return {}


static func cargo_de(personagem: Dictionary, nome: String = "") -> String:
	var guilda := atual(personagem)
	if guilda.is_empty():
		return ""
	var alvo := nome if not nome.is_empty() else str(personagem.get("nome", "O Deus"))
	var membro := _membro(personagem, alvo)
	if membro.is_empty():
		return ""
	return str(membro.get("cargo", "membro"))


static func tem_permissao(personagem: Dictionary, permissao: String, cargo: String = "",
		dados: Dictionary = {}) -> bool:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	var cargo_atual := cargo if not cargo.is_empty() else cargo_de(personagem)
	if cargo_atual.is_empty():
		return false
	var modelo: Dictionary = dados.get("cargos", {}).get(cargo_atual, {}) if dados.get("cargos", {}).get(cargo_atual) is Dictionary else {}
	var permissoes: Array = modelo.get("permissoes", [])
	return permissoes.has(permissao)


static func convidar(personagem: Dictionary, nome: String, cargo: String = "membro",
		dados: Dictionary = {}) -> Dictionary:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	if atual(personagem).is_empty():
		return {"ok": false, "texto": "Você não tem uma guilda."}
	if not tem_permissao(personagem, "convidar", "", dados):
		return {"ok": false, "texto": "Seu cargo não permite convidar."}
	var nome_limpo := nome.strip_edges()
	if nome_limpo.is_empty():
		return {"ok": false, "texto": "Nome inválido."}
	if not _membro(personagem, nome_limpo).is_empty():
		return {"ok": false, "texto": "Esse membro já pertence à guilda."}
	var estado: Dictionary = personagem["guildas"]
	var guilda: Dictionary = estado["atual"]
	var membros: Array = guilda.get("membros", [])
	if membros.size() >= int(dados.get("limites", {}).get("membros_max", 20)):
		return {"ok": false, "texto": "A guilda está cheia."}
	membros.append({"nome": nome_limpo, "cargo": cargo})
	guilda["membros"] = membros
	estado["atual"] = guilda
	personagem["guildas"] = estado
	return {"ok": true, "texto": "%s entrou como %s." % [nome_limpo, cargo]}


static func definir_cargo(personagem: Dictionary, nome: String, cargo: String,
		dados: Dictionary = {}) -> Dictionary:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	if not tem_permissao(personagem, "cargo", "", dados):
		return {"ok": false, "texto": "Seu cargo não permite mudar cargos."}
	if not dados.get("cargos", {}).has(cargo):
		return {"ok": false, "texto": "Cargo desconhecido."}
	var membro := _membro(personagem, nome)
	if membro.is_empty():
		return {"ok": false, "texto": "Membro não encontrado."}
	var estado: Dictionary = personagem["guildas"]
	var guilda: Dictionary = estado["atual"]
	for entrada in guilda.get("membros", []):
		if entrada is Dictionary and str(entrada.get("nome", "")) == nome:
			entrada["cargo"] = cargo
	estado["atual"] = guilda
	personagem["guildas"] = estado
	return {"ok": true, "texto": "%s agora é %s." % [nome, str(dados["cargos"][cargo].get("nome", cargo))]}


static func depositar_cofre(personagem: Dictionary, valor: int, dados: Dictionary = {}) -> Dictionary:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	if atual(personagem).is_empty():
		return {"ok": false, "texto": "Você não tem uma guilda."}
	if not tem_permissao(personagem, "cofre", "", dados):
		return {"ok": false, "texto": "Seu cargo não permite mexer no cofre."}
	var quantia := maxi(1, valor)
	if not Mercado.gastar_ouro(personagem, quantia):
		return {"ok": false, "texto": "Ouro insuficiente."}
	var estado: Dictionary = personagem["guildas"]
	var guilda: Dictionary = estado["atual"]
	guilda["cofre"] = int(guilda.get("cofre", 0)) + quantia
	estado["atual"] = guilda
	personagem["guildas"] = estado
	return {"ok": true, "texto": "Cofre da guilda: %d de ouro." % int(guilda["cofre"])}


static func sacar_cofre(personagem: Dictionary, valor: int, dados: Dictionary = {}) -> Dictionary:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	if not tem_permissao(personagem, "cofre", "", dados):
		return {"ok": false, "texto": "Seu cargo não permite mexer no cofre."}
	var estado: Dictionary = personagem["guildas"]
	var guilda: Dictionary = estado["atual"]
	var quantia := clampi(valor, 1, int(guilda.get("cofre", 0)))
	if quantia <= 0:
		return {"ok": false, "texto": "O cofre está vazio."}
	guilda["cofre"] = int(guilda.get("cofre", 0)) - quantia
	estado["atual"] = guilda
	personagem["guildas"] = estado
	Mercado.adicionar_ouro(personagem, quantia)
	return {"ok": true, "texto": "Saque de %d de ouro do cofre." % quantia}


static func iniciar_meta(personagem: Dictionary, meta_id: String, dados: Dictionary = {}) -> Dictionary:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	if not tem_permissao(personagem, "meta", "", dados):
		return {"ok": false, "texto": "Seu cargo não permite iniciar metas."}
	for meta in dados.get("metas", []):
		if meta is Dictionary and str(meta.get("id", "")) == meta_id:
			var estado: Dictionary = personagem["guildas"]
			var guilda: Dictionary = estado["atual"]
			guilda["meta"] = {"id": meta_id, "nome": str(meta.get("nome", meta_id)), "progresso": 0, "alvo": int(meta.get("alvo", 100)), "concluida": false}
			estado["atual"] = guilda
			personagem["guildas"] = estado
			return {"ok": true, "texto": "Meta iniciada: %s." % str(meta.get("nome", meta_id))}
	return {"ok": false, "texto": "Meta desconhecida."}


static func contribuir_meta(personagem: Dictionary, valor: int, dados: Dictionary = {}) -> Dictionary:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	var guilda := atual(personagem)
	var meta: Dictionary = guilda.get("meta", {}) if guilda.get("meta") is Dictionary else {}
	if meta.is_empty() or bool(meta.get("concluida", false)):
		return {"ok": false, "texto": "Não há meta em andamento."}
	meta["progresso"] = int(meta.get("progresso", 0)) + maxi(1, valor)
	var concluiu := int(meta["progresso"]) >= int(meta.get("alvo", 100))
	if concluiu:
		meta["concluida"] = true
		_aplicar_recompensa_meta(personagem, str(meta.get("id", "")), dados)
	var estado: Dictionary = personagem["guildas"]
	var guilda_atual: Dictionary = estado["atual"]
	guilda_atual["meta"] = meta
	estado["atual"] = guilda_atual
	personagem["guildas"] = estado
	return {
		"ok": true, "concluida": concluiu,
		"texto": "Meta concluída!" if concluiu else "Progresso da meta: %d/%d." % [int(meta["progresso"]), int(meta.get("alvo", 100))],
	}


static func _aplicar_recompensa_meta(personagem: Dictionary, meta_id: String, dados: Dictionary) -> void:
	for meta in dados.get("metas", []):
		if not meta is Dictionary or str(meta.get("id", "")) != meta_id:
			continue
		var recompensa: Dictionary = meta.get("recompensa", {}) if meta.get("recompensa") is Dictionary else {}
		if recompensa.has("ouro"):
			Mercado.adicionar_ouro(personagem, int(recompensa["ouro"]))
		if recompensa.has("gloria"):
			personagem["gloria"] = maxi(0, int(personagem.get("gloria", 0)) + int(recompensa["gloria"]))
		if recompensa.has("fe"):
			var cosmos: Dictionary = personagem.get("cosmos", {}) if personagem.get("cosmos") is Dictionary else {}
			cosmos["fe"] = _numero(cosmos.get("fe", 0.0)) + _numero(recompensa["fe"])
			personagem["cosmos"] = cosmos
		if recompensa.has("reputacao"):
			_ajustar_reputacao(personagem, "irmandade", _numero(recompensa["reputacao"]), dados)
		_registrar_historico(personagem, "Meta %s concluída." % meta_id, dados)
		return


static func reputacao(personagem: Dictionary, faccao_id: String) -> float:
	normalizar_personagem(personagem)
	var faccoes: Dictionary = personagem["guildas"].get("faccoes", {})
	return _numero(faccoes.get(faccao_id, 0.0))


static func _ajustar_reputacao(personagem: Dictionary, faccao_id: String, delta: float,
		dados: Dictionary = {}) -> void:
	normalizar_personagem(personagem, dados)
	var estado: Dictionary = personagem["guildas"]
	var faccoes: Dictionary = estado["faccoes"]
	faccoes[faccao_id] = clampf(_numero(faccoes.get(faccao_id, 0.0)) + delta, -100.0, 100.0)
	estado["faccoes"] = faccoes
	var titulos: Array = estado.get("titulos", [])
	for titulo in dados.get("titulos", []):
		if titulo is Dictionary and _numero(faccoes[faccao_id]) >= _numero(titulo.get("reputacao_min", 0.0)):
			var titulo_id := str(titulo.get("id", ""))
			if not titulos.has(titulo_id):
				titulos.append(titulo_id)
	estado["titulos"] = titulos
	personagem["guildas"] = estado


static func ajustar_reputacao(personagem: Dictionary, faccao_id: String, delta: float,
		dados: Dictionary = {}) -> Dictionary:
	if dados.is_empty():
		dados = carregar_dados()
	_ajustar_reputacao(personagem, faccao_id, delta, dados)
	return {"ok": true, "reputacao": reputacao(personagem, faccao_id), "texto": "Reputação com %s: %d." % [faccao_id, roundi(reputacao(personagem, faccao_id))]}


static func _registrar_historico(personagem: Dictionary, texto: String, dados: Dictionary) -> void:
	normalizar_personagem(personagem, dados)
	var estado: Dictionary = personagem["guildas"]
	var historico: Array = estado.get("historico", [])
	historico.push_front({"texto": texto, "em": Time.get_unix_time_from_system()})
	while historico.size() > int(dados.get("limites", {}).get("historico_max", 40)):
		historico.pop_back()
	estado["historico"] = historico
	personagem["guildas"] = estado


static func texto_painel(personagem: Dictionary, dados: Dictionary = {}) -> String:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	var guilda := atual(personagem)
	var linhas: PackedStringArray = []
	if guilda.is_empty():
		linhas.append("Sem guilda. Fundar custa %d de ouro." % roundi(_numero(dados.get("custo_criacao", 300.0))))
	else:
		linhas.append("Guilda: %s | Cofre: %d | Cargo: %s" % [
			str(guilda.get("nome", "")), int(guilda.get("cofre", 0)), cargo_de(personagem).capitalize()
		])
		var meta: Dictionary = guilda.get("meta", {})
		if not meta.is_empty():
			linhas.append("Meta: %s %d/%d%s" % [
				str(meta.get("nome", "")), int(meta.get("progresso", 0)), int(meta.get("alvo", 100)),
				" (concluída)" if bool(meta.get("concluida", false)) else "",
			])
	var faccoes: Dictionary = personagem["guildas"]["faccoes"]
	for faccao_id in faccoes:
		linhas.append("%s: %d" % [str(faccao_id).capitalize(), roundi(_numero(faccoes[faccao_id]))])
	return "\n".join(linhas)
