# Marco 77: multiplayer opcional e servidor.
# Este arquivo é um adaptador autoritativo local, não um servidor de internet.
# Ele prova o contrato que o online real deve cumprir: contas, sessões,
# replicação, reconexão, anti-cheat, moderação e fallback offline. Quando um
# servidor real existir, basta trocar o transporte mantendo estas operações.
extends RefCounted

const SaveSystem = preload("res://scripts/save_system.gd")
const Mercado = preload("res://scripts/market_system.gd")

const MAX_OURO_POR_ACAO := 5000
const MAX_CHAT := 240


static func criar_servidor() -> Dictionary:
	return {
		"autoritativo": true, "versao": 1, "contas": {}, "sessoes": {},
		"banidos": [], "moderacao": [], "acoes_processadas": 0,
	}


static func _hash_senha(senha: String) -> String:
	return str(hash("aether:" + senha)).sha256_text()


static func criar_conta(servidor: Dictionary, usuario: String, senha: String) -> Dictionary:
	var nome := usuario.strip_edges().to_lower()
	if nome.length() < 3:
		return {"ok": false, "texto": "Usuário muito curto."}
	if senha.length() < 4:
		return {"ok": false, "texto": "Senha muito curta."}
	var contas: Dictionary = servidor.get("contas", {})
	if contas.has(nome):
		return {"ok": false, "texto": "Usuário já existe."}
	var conta := {"id": "conta_%d" % (contas.size() + 1), "usuario": nome, "senha": _hash_senha(senha), "banida": false}
	contas[nome] = conta
	servidor["contas"] = contas
	return {"ok": true, "conta": conta, "texto": "Conta criada."}


static func _conta(servidor: Dictionary, usuario: String) -> Dictionary:
	var contas: Dictionary = servidor.get("contas", {})
	return contas.get(usuario.strip_edges().to_lower(), {}) if contas.get(usuario.strip_edges().to_lower()) is Dictionary else {}


static func autenticar(servidor: Dictionary, usuario: String, senha: String) -> Dictionary:
	var conta := _conta(servidor, usuario)
	if conta.is_empty() or str(conta.get("senha", "")) != _hash_senha(senha):
		return {"ok": false, "texto": "Credenciais inválidas."}
	if bool(conta.get("banida", false)):
		return {"ok": false, "texto": "Conta banida pela moderação."}
	return {"ok": true, "conta": conta, "texto": "Autenticado."}


static func criar_sessao(servidor: Dictionary, personagem: Dictionary, maximo: int = 4) -> Dictionary:
	var sessoes: Dictionary = servidor.get("sessoes", {})
	var sessao_id := "sessao_%d" % (sessoes.size() + 1)
	var estado := personagem.duplicate(true)
	var sessao := {
		"id": sessao_id, "maximo": maxi(1, maximo), "versao": 1,
		"estado": estado, "clientes": {}, "log": [],
	}
	sessoes[sessao_id] = sessao
	servidor["sessoes"] = sessoes
	return {"ok": true, "sessao": sessao_id, "versao": 1, "texto": "Sessão autoritativa criada."}


static func entrar(servidor: Dictionary, sessao_id: String, conta: Dictionary) -> Dictionary:
	var sessoes: Dictionary = servidor.get("sessoes", {})
	if not sessoes.has(sessao_id):
		return {"ok": false, "texto": "Sessão inexistente."}
	var sessao: Dictionary = sessoes[sessao_id]
	var clientes: Dictionary = sessao.get("clientes", {})
	var conta_id := str(conta.get("id", ""))
	if conta_id.is_empty() or bool(conta.get("banida", false)):
		return {"ok": false, "texto": "Conta inválida."}
	if clientes.size() >= int(sessao.get("maximo", 4)) and not clientes.has(conta_id):
		return {"ok": false, "texto": "Sessão cheia."}
	clientes[conta_id] = {"online": true, "ultima_versao": int(sessao.get("versao", 1)), "reconexoes": int(clientes.get(conta_id, {}).get("reconexoes", 0))}
	sessao["clientes"] = clientes
	sessoes[sessao_id] = sessao
	servidor["sessoes"] = sessoes
	return {
		"ok": true, "versao": int(sessao.get("versao", 1)),
		"estado": (sessao.get("estado", {}) as Dictionary).duplicate(true),
		"texto": "Cliente conectado.",
	}


static func sincronizar(servidor: Dictionary, sessao_id: String, conta_id: String) -> Dictionary:
	var sessao: Dictionary = servidor.get("sessoes", {}).get(sessao_id, {}) if servidor.get("sessoes", {}).get(sessao_id) is Dictionary else {}
	if sessao.is_empty():
		return {"ok": false, "texto": "Sessão inexistente."}
	var clientes: Dictionary = sessao.get("clientes", {})
	if not clientes.has(conta_id):
		return {"ok": false, "texto": "Cliente não conectado."}
	return {
		"ok": true, "versao": int(sessao.get("versao", 1)),
		"estado": (sessao.get("estado", {}) as Dictionary).duplicate(true),
		"online": bool(clientes[conta_id].get("online", false)),
	}


static func _autorizado(sessao: Dictionary, conta_id: String) -> bool:
	var clientes: Dictionary = sessao.get("clientes", {})
	return clientes.has(conta_id) and bool(clientes[conta_id].get("online", false))


static func aplicar_acao(servidor: Dictionary, sessao_id: String, conta_id: String, acao: Dictionary) -> Dictionary:
	var sessoes: Dictionary = servidor.get("sessoes", {})
	var sessao: Dictionary = sessoes.get(sessao_id, {}) if sessoes.get(sessao_id) is Dictionary else {}
	if sessao.is_empty() or not _autorizado(sessao, conta_id):
		return {"ok": false, "texto": "Sem autorização para agir nesta sessão."}
	var tipo := str(acao.get("tipo", ""))
	var estado: Dictionary = sessao.get("estado", {})
	if tipo == "dizer":
		var texto := str(acao.get("texto", "")).strip_edges()
		if texto.length() > MAX_CHAT:
			texto = texto.substr(0, MAX_CHAT)
		var log: Array = sessao.get("log", [])
		log.push_front({"tipo": "chat", "conta": conta_id, "texto": texto})
		while log.size() > 60:
			log.pop_back()
		sessao["log"] = log
	elif tipo == "mover":
		estado["posicao"] = {
			"x": clampf(float(acao.get("x", 0.0)), -1000.0, 1000.0),
			"y": clampf(float(acao.get("y", 0.0)), -20.0, 200.0),
			"z": clampf(float(acao.get("z", 0.0)), -1000.0, 1000.0),
		}
	elif tipo == "gastar_ouro":
		var valor := int(acao.get("valor", 0))
		if valor < 0 or valor > MAX_OURO_POR_ACAO:
			_moderar(servidor, conta_id, "valor de ouro suspeito")
			return {"ok": false, "texto": "Ação rejeitada pelo anti-cheat."}
		if not Mercado.gastar_ouro(estado, valor):
			return {"ok": false, "texto": "Ouro insuficiente no estado autoritativo."}
	else:
		_moderar(servidor, conta_id, "ação desconhecida: " + tipo)
		return {"ok": false, "texto": "Ação desconhecida."}
	sessao["estado"] = estado
	sessao["versao"] = int(sessao.get("versao", 1)) + 1
	var clientes: Dictionary = sessao.get("clientes", {})
	for cliente_id in clientes:
		clientes[cliente_id]["ultima_versao"] = int(sessao["versao"])
	sessao["clientes"] = clientes
	sessoes[sessao_id] = sessao
	servidor["sessoes"] = sessoes
	servidor["acoes_processadas"] = int(servidor.get("acoes_processadas", 0)) + 1
	return {"ok": true, "versao": sessao["versao"], "texto": "Ação replicada."}


static func _moderar(servidor: Dictionary, conta_id: String, motivo: String) -> void:
	var moderacao: Array = servidor.get("moderacao", [])
	moderacao.push_front({"conta": conta_id, "motivo": motivo, "em": Time.get_unix_time_from_system()})
	while moderacao.size() > 50:
		moderacao.pop_back()
	servidor["moderacao"] = moderacao


static func desconectar(servidor: Dictionary, sessao_id: String, conta_id: String) -> Dictionary:
	var sessoes: Dictionary = servidor.get("sessoes", {})
	var sessao: Dictionary = sessoes.get(sessao_id, {}) if sessoes.get(sessao_id) is Dictionary else {}
	if sessao.is_empty():
		return {"ok": false, "texto": "Sessão inexistente."}
	var clientes: Dictionary = sessao.get("clientes", {})
	if not clientes.has(conta_id):
		return {"ok": false, "texto": "Cliente não conectado."}
	clientes[conta_id]["online"] = false
	sessao["clientes"] = clientes
	sessoes[sessao_id] = sessao
	servidor["sessoes"] = sessoes
	return {"ok": true, "texto": "Cliente desconectado; a sessão continua."}


static func reconectar(servidor: Dictionary, sessao_id: String, conta: Dictionary) -> Dictionary:
	var sessoes: Dictionary = servidor.get("sessoes", {})
	var sessao: Dictionary = sessoes.get(sessao_id, {}) if sessoes.get(sessao_id) is Dictionary else {}
	if sessao.is_empty():
		return {"ok": false, "texto": "Sessão encerrada."}
	var clientes: Dictionary = sessao.get("clientes", {})
	var conta_id := str(conta.get("id", ""))
	if not clientes.has(conta_id):
		return {"ok": false, "texto": "Esta conta nunca esteve na sessão."}
	clientes[conta_id]["online"] = true
	clientes[conta_id]["reconexoes"] = int(clientes[conta_id].get("reconexoes", 0)) + 1
	sessao["clientes"] = clientes
	sessoes[sessao_id] = sessao
	servidor["sessoes"] = sessoes
	return {
		"ok": true, "versao": int(sessao.get("versao", 1)),
		"estado": (sessao.get("estado", {}) as Dictionary).duplicate(true),
		"texto": "Reconectado ao estado autoritativo.",
	}


static func banir(servidor: Dictionary, usuario: String, motivo: String) -> Dictionary:
	var conta := _conta(servidor, usuario)
	if conta.is_empty():
		return {"ok": false, "texto": "Conta não encontrada."}
	conta["banida"] = true
	var contas: Dictionary = servidor.get("contas", {})
	contas[str(conta.get("usuario", usuario))] = conta
	servidor["contas"] = contas
	_moderar(servidor, str(conta.get("id", "")), "banimento: " + motivo)
	return {"ok": true, "texto": "Conta banida."}


static func modo_offline() -> Dictionary:
	return {
		"ok": true, "offline": true, "autoritativo": false,
		"texto": "Sem servidor: o jogo continua em modo offline e salva localmente.",
	}


static func salvar_offline(personagem: Dictionary) -> bool:
	return SaveSystem.salvar(personagem)


static func texto_status(servidor: Dictionary) -> String:
	return "Servidor local: %d conta(s), %d sessão(ões), %d ação(ões), %d registro(s) de moderação." % [
		servidor.get("contas", {}).size(), servidor.get("sessoes", {}).size(),
		int(servidor.get("acoes_processadas", 0)), servidor.get("moderacao", []).size(),
	]
