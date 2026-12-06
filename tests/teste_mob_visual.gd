# Teste do MobVisual e do mapeamento data/mob_visuals.json.
# Cobre:
# - o catálogo JSON (todos os mobs, cenas e modelos existem);
# - as cenas por mob (MobVisual + modelo filho + AnimationPlayer);
# - as animações reais de idle/attack/hit/defend/death;
# - o cel-shading nos modelos animais/inimigos;
# - as cenas genéricas de cada modelo de inimigo;
# - o comportamento dos animais do mundo e o ponto de interação;
# - a integração com o combate por turnos sem mudar vida/dano/XP.
extends SceneTree

const Cfg = preload("res://data/game_config.gd")
const MobSystem = preload("res://scripts/mob_system.gd")
const SaveSystem = preload("res://scripts/save_system.gd")

# Cenas genéricas: uma por modelo de inimigo. Imp e Puglin não têm
# AnimationPlayer (só esqueleto), então usam o movimento por código.
const MODELOS_INIMIGOS := [
	{"cena": "res://scenes/enemies/Modelo_Imp.tscn", "animado": false},
	{"cena": "res://scenes/enemies/Modelo_Puglin.tscn", "animado": false},
	{"cena": "res://scenes/enemies/Modelo_Frog.tscn", "animado": true},
	{"cena": "res://scenes/enemies/Modelo_Rat.tscn", "animado": true},
	{"cena": "res://scenes/enemies/Modelo_Snake.tscn", "animado": true},
	{"cena": "res://scenes/enemies/Modelo_SnakeAngry.tscn", "animado": true},
	{"cena": "res://scenes/enemies/Modelo_Spider.tscn", "animado": true},
	{"cena": "res://scenes/enemies/Modelo_Wasp.tscn", "animado": true},
]

# Modelos marinhos: só têm a animação Swim. Ficam prontos para a pesca
# futura, mas não são colocados no mundo terrestre.
const MODELOS_MARINHOS := [
	{"cena": "res://scenes/animals/Modelo_Dolphin.tscn", "idle": "Armature|Swim"},
	{"cena": "res://scenes/animals/Modelo_Fish1.tscn", "idle": "Armature|Swim"},
	{"cena": "res://scenes/animals/Modelo_Fish2.tscn", "idle": "Armature|Swim_001"},
	{"cena": "res://scenes/animals/Modelo_Fish3.tscn", "idle": "Armature|Swim"},
	{"cena": "res://scenes/animals/Modelo_MantaRay.tscn", "idle": "Armature|Swim"},
	{"cena": "res://scenes/animals/Modelo_Shark.tscn", "idle": "Armature|Swim"},
	{"cena": "res://scenes/animals/Modelo_Whale.tscn", "idle": "Armature|Swim"},
]

const MOBS_HUMANOIDES := ["mumia_errante", "golem_gelo", "yeti", "guardiao_cripta", ""]

var falhas := 0


func _verificar(condicao: bool, mensagem: String) -> void:
	if condicao:
		print("OK: ", mensagem)
	else:
		falhas += 1
		print("FALHOU: ", mensagem)


func _initialize() -> void:
	await _run()
	print("RESULTADO: %d falha(s)" % falhas)
	quit(1 if falhas > 0 else 0)


func _run() -> void:
	_limpar_save()
	_testar_catalogo()
	_testar_direcao()
	await _testar_cenas_por_mob()
	await _testar_modelos_inimigos()
	await _testar_modelos_marinhos()
	await _testar_animais_mundo()
	await _testar_combate()
	_limpar_save()


# --- Catálogo JSON -------------------------------------------------------

func _testar_catalogo() -> void:
	var dados := MobSystem.carregar_mobs()
	var mobs: Array = dados.get("mobs", [])
	_verificar(mobs.size() == 9, "mobs.json tem os 9 mobs esperados")
	for entrada in mobs:
		if not (entrada is Dictionary):
			continue
		var id := str(entrada.get("id", ""))
		var visual := MobVisuals.dados_para(id)
		_verificar(not visual.is_empty(), "mob_visuals.json tem o mob %s" % id)
		if visual.is_empty():
			continue
		var cena := str(visual.get("scene", ""))
		var modelo := str(visual.get("model", ""))
		_verificar(ResourceLoader.exists(cena),
			"a cena do mob %s existe (%s)" % [id, cena])
		_verificar(ResourceLoader.exists(modelo),
			"o modelo do mob %s existe (%s)" % [id, modelo])
		var anims: Dictionary = visual.get("animations", {})
		for kind in ["idle", "attack", "hit", "defend", "death"]:
			_verificar(anims.has(kind),
				"o mob %s tem a chave de animação '%s'" % [id, kind])
	# O guardião da masmorra e o fallback da Ascensão também precisam existir.
	_verificar(MobVisuals.tem_visual("guardiao_cripta"),
		"o Guardião da Cripta tem visual mapeado")
	_verificar(MobVisuals.tem_visual(""),
		"o fallback (Ascensão) tem visual mapeado")
	_verificar(MobVisuals.caminho_cena("mob_inexistente").ends_with("InimigoHumano.tscn"),
		"mob sem mapeamento cai no humanoide padrão")
	_verificar(not MobVisuals.ids().is_empty(), "o catálogo lista ids")


func _testar_direcao() -> void:
	_verificar(MobVisuals.facing_para("+Z") == Vector3(0.0, 0.0, 1.0),
		"facing_forward +Z vira Vector3(0,0,1)")
	_verificar(MobVisuals.facing_para("-Z") == Vector3(0.0, 0.0, -1.0),
		"facing_forward -Z vira Vector3(0,0,-1)")
	_verificar(MobVisuals.facing_para([0.0, 0.0, 1.0]) == Vector3(0.0, 0.0, 1.0),
		"facing_forward aceita array [x,y,z]")


# --- Cenas por mob -------------------------------------------------------

func _testar_cenas_por_mob() -> void:
	var dados := MobSystem.carregar_mobs()
	for entrada in dados.get("mobs", []):
		if not (entrada is Dictionary):
			continue
		var id := str(entrada.get("id", ""))
		var cor := Color(str(entrada.get("cor", "9e3f3f")))
		var no := MobVisuals.instanciar(id, cor)
		_verificar(no is MobVisual, "o mob %s instancia um MobVisual" % id)
		if not (no is MobVisual):
			continue
		root.add_child(no)
		await process_frame
		var visual := no as MobVisual
		var visual_dados := MobVisuals.dados_para(id)
		var anims: Dictionary = visual_dados.get("animations", {})
		_verificar(visual.anim_player() != null,
			"%s tem AnimationPlayer" % id)
		_verificar(visual.find_child("Skeleton3D", true, false) != null,
			"%s tem esqueleto" % id)
		for kind in ["idle", "attack", "hit", "defend", "death"]:
			var esperado := str(anims.get(kind, ""))
			if esperado.is_empty():
				_verificar(visual.nome_animacao(kind) == "",
					"%s não força '%s' quando o modelo não tem o clipe" % [id, kind])
			else:
				_verificar(visual.nome_animacao(kind) == esperado,
					"%s mapeia '%s' para %s" % [id, kind, esperado])
				_verificar(visual.anim_player().has_animation(esperado),
					"%s tem o clipe real %s" % [id, esperado])
		# A escala do JSON é aplicada ao modelo filho.
		var escala_esperada := float(visual_dados.get("scale", 1.0))
		var modelo := visual.get("model_root") as Node3D
		_verificar(modelo != null and absf(modelo.scale.y - escala_esperada) < 0.02,
			"%s aplica a escala %.3f (obtido: %.3f)" % [
				id, escala_esperada, modelo.scale.y if modelo != null else -1.0])
		# Os modelos +Z são virados em PI; os humanoides já estão em -Z.
		var giro_esperado := PI if str(visual_dados.get("facing_forward", "")) == "+Z" else 0.0
		var diferenca := wrapf(modelo.rotation.y - giro_esperado, -PI, PI) if modelo != null else 99.0
		_verificar(modelo != null and absf(diferenca) < 0.02,
			"%s fica virado para -Z (giro %.2f)" % [id, giro_esperado])
		# Cel-shading nos modelos animais/inimigos; humanoides mantêm textura.
		if not (id in MOBS_HUMANOIDES):
			_verificar(_tem_cel_shading(no), "%s usa o cel-shading do projeto" % id)
		_verificar(visual.anim_player().current_animation == visual.nome_animacao("idle"),
			"%s começa no idle" % id)
		no.queue_free()
		await process_frame


# --- Cenas genéricas de cada modelo de inimigo --------------------------

func _testar_modelos_inimigos() -> void:
	for entrada in MODELOS_INIMIGOS:
		var caminho := str(entrada.get("cena", ""))
		var cena := load(caminho) as PackedScene
		_verificar(cena != null, "a cena genérica %s existe" % caminho.get_file())
		if cena == null:
			continue
		var no := cena.instantiate() as MobVisual
		_verificar(no != null, "%s tem raiz MobVisual" % caminho.get_file())
		if no == null:
			continue
		root.add_child(no)
		await process_frame
		_verificar(no.get("model_root") is Node3D,
			"%s tem o modelo como filho" % caminho.get_file())
		if bool(entrada.get("animado", false)):
			_verificar(no.anim_player() != null,
				"%s tem AnimationPlayer" % caminho.get_file())
			_verificar(no.nome_animacao("idle") != "",
				"%s encontrou a animação de idle" % caminho.get_file())
			_verificar(no.nome_animacao("attack") != "",
				"%s encontrou a animação de ataque" % caminho.get_file())
			_verificar(_tem_cel_shading(no),
				"%s usa o cel-shading do projeto" % caminho.get_file())
		else:
			# Imp/Puglin não têm AnimationPlayer: o MobVisual usa Tween.
			_verificar(no.anim_player() == null,
				"%s não tem AnimationPlayer (fallback por código)" % caminho.get_file())
			_verificar(_tem_cel_shading(no),
				"%s usa o cel-shading do projeto" % caminho.get_file())
			await no.play_attack(null)
			await no.play_death()
			_verificar(no.esta_morto(),
				"%s completa o ataque/morte por código" % caminho.get_file())
		no.queue_free()
		await process_frame


# --- Modelos marinhos (pesca futura) ------------------------------------

func _testar_modelos_marinhos() -> void:
	for entrada in MODELOS_MARINHOS:
		var caminho := str(entrada.get("cena", ""))
		var cena := load(caminho) as PackedScene
		_verificar(cena != null, "a cena marinha %s existe" % caminho.get_file())
		if cena == null:
			continue
		var no := cena.instantiate() as MobVisual
		_verificar(no != null, "%s tem raiz MobVisual" % caminho.get_file())
		if no == null:
			continue
		root.add_child(no)
		await process_frame
		_verificar(no.anim_player() != null,
			"%s tem AnimationPlayer" % caminho.get_file())
		_verificar(no.nome_animacao("idle") == str(entrada.get("idle", "")),
			"%s usa a animação de natação %s" % [
				caminho.get_file(), str(entrada.get("idle", ""))])
		_verificar(_tem_cel_shading(no),
			"%s usa o cel-shading do projeto" % caminho.get_file())
		no.queue_free()
		await process_frame


# --- Animais do mundo e interação ---------------------------------------

func _testar_animais_mundo() -> void:
	var cena := load("res://scenes/animals/Alpaca.tscn") as PackedScene
	_verificar(cena != null, "a cena da alpaca existe")
	if cena == null:
		return
	var animal := cena.instantiate() as Node3D
	root.add_child(animal)
	await process_frame
	_verificar(animal.find_child("AnimationPlayer", true, false) != null,
		"a alpaca tem AnimationPlayer")
	_verificar(animal.find_child("AreaInteracao", true, false) is Area3D,
		"a alpaca tem Area3D de interação")
	_verificar(animal.find_child("PontoInteracao", true, false) is Marker3D,
		"a alpaca tem Marker3D do ponto de interação")
	_verificar(str(animal.get("_estado")) == "parado",
		"o animal começa parado")
	animal.call("_escolher_andar")
	_verificar(str(animal.get("_estado")) == "andando",
		"o animal escolhe um destino de passeio")
	_verificar(str(animal.call("nome_atual")) == "Walk",
		"o passeio toca Walk")
	var ponto: Variant = animal.call("ponto_interacao")
	_verificar(ponto is Vector3, "ponto_interacao devolve Vector3")
	_verificar(str(animal.call("texto_interacao")).contains("caça"),
		"o texto do animal menciona a caça")
	var resultado: Dictionary = animal.call("interagir")
	_verificar(bool(resultado.get("ok", false)), "interagir devolve ok")
	_verificar(str(resultado.get("tipo", "")) == "caça",
		"interagir identifica a caça")
	# Simula a entrada/saída do jogador na Area3D.
	var jogador := CharacterBody3D.new()
	jogador.collision_layer = Cfg.CAMADA_JOGADOR
	root.add_child(jogador)
	animal.call("_ao_entrar_area", jogador)
	_verificar(bool(animal.call("rotulo_visivel")),
		"o rótulo do animal aparece com o jogador perto")
	animal.call("_ao_sair_area", jogador)
	_verificar(not bool(animal.call("rotulo_visivel")),
		"o rótulo do animal some quando o jogador sai")
	jogador.queue_free()
	animal.queue_free()
	await process_frame


# --- Integração com o combate por turnos --------------------------------

func _testar_combate() -> void:
	SaveSystem.salvar(_personagem())
	var dados := MobSystem.carregar_mobs()
	var lobo := _mob_por_id(dados, "lobo_cinzento")
	_verificar(not lobo.is_empty(), "lobo_cinzento existe em mobs.json")
	if lobo.is_empty():
		return
	var config := MobSystem.config_encontro(lobo, "lobo_cinzento:0",
		"res://scenes/Main.tscn")
	# Nenhum valor de combate pode mudar por causa do visual.
	_verificar(int(config.get("vida", 0)) == int(lobo.get("vida", 0)),
		"o encontro preserva a vida do lobo")
	_verificar(int(config.get("dano", 0)) == int(lobo.get("dano", 0)),
		"o encontro preserva o dano do lobo")
	_verificar(int(config.get("recompensa_xp", 0)) == int(lobo.get("recompensa_xp", 0)),
		"o encontro preserva o XP do lobo")
	_verificar(is_equal_approx(float(config.get("escala", 0.0)),
		float(lobo.get("escala", 0.0))), "o encontro preserva a escala do lobo")
	_verificar(is_equal_approx(float(config.get("respawn", 0.0)),
		float(lobo.get("respawn", 0.0))), "o encontro preserva o respawn do lobo")
	_verificar(str(config.get("mob_id", "")) == "lobo_cinzento",
		"o encontro leva o mob_id para o combate")

	set_meta("config_encontro", config)
	var combate: Node = load("res://scenes/Combat.tscn").instantiate()
	root.add_child(combate)
	await process_frame
	await process_frame

	var inimigo := combate.get("modelo_inimigo") as MobVisual
	_verificar(inimigo != null, "o combate cria um MobVisual para o lobo")
	if inimigo != null:
		_verificar(inimigo.nome_animacao("attack") == "Attack",
			"o lobo do combate usa o clipe Attack")
		_verificar(inimigo.nome_animacao("death") == "Death",
			"o lobo do combate usa o clipe Death")
		_verificar(inimigo.nome_animacao("hit") == "Idle_HitReact1",
			"o lobo do combate usa o clipe de dano")
		_verificar(inimigo.has_method("play_attack")
			and inimigo.has_method("play_hit")
			and inimigo.has_method("play_defend")
			and inimigo.has_method("play_death"),
			"o inimigo expõe as quatro ações visuais")
		var jogador := combate.get("modelo_jogador") as Node3D
		_verificar(jogador != null, "o combate cria o modelo do jogador")
		# Ataque do lobo no jogador, dano, defesa e morte.
		await combate.call("_animar_golpe", inimigo, 2.25, true, jogador)
		_verificar(not inimigo.esta_morto(), "o lobo sobrevive ao próprio ataque")
		await combate.call("_animar_dano", inimigo)
		_verificar(not inimigo.esta_morto(), "o lobo sobrevive ao dano")
		await combate.call("_defender_inimigo")
		_verificar(not inimigo.esta_morto(), "o lobo sobrevive à defesa")
		await combate.call("_animar_morte", inimigo)
		_verificar(inimigo.esta_morto(), "a morte do lobo é concluída")
		combate.call("_finalizar_combate", true, false)
		_verificar(bool(combate.get("combate_encerrado")),
			"o combate é encerrado depois da morte")
	combate.queue_free()
	await process_frame


# --- Utilidades ---------------------------------------------------------

func _mob_por_id(dados: Dictionary, id: String) -> Dictionary:
	for entrada in dados.get("mobs", []):
		if entrada is Dictionary and str(entrada.get("id", "")) == id:
			return entrada
	return {}


func _tem_cel_shading(no: Node) -> bool:
	var encontrou := false
	for filho in no.find_children("*", "MeshInstance3D", true, false):
		var malha := filho as MeshInstance3D
		if malha.mesh == null:
			continue
		for i in malha.mesh.get_surface_count():
			var material := malha.get_surface_override_material(i)
			if not (material is ShaderMaterial):
				return false
			if (material as ShaderMaterial).shader != Cfg.SHADER_CEL:
				return false
			encontrou = true
	return encontrou


func _personagem() -> Dictionary:
	return {
		"nome": "Borin", "raca_id": "anoes", "raca": "Anões", "genero": "Masculino",
		"atributos": {"forca": 15, "destreza": 8, "inteligencia": 8,
			"vitalidade": 16, "sabedoria": 8, "carisma": 5},
		"multiplicadores": {"forca": 1.5, "destreza": 1.0, "inteligencia": 1.0,
			"vitalidade": 2.0, "sabedoria": 1.0, "carisma": 1.0},
		"nivel": 12, "xp_atual": 0, "xp_total": 0, "pontos_atributo": 0,
		"pontos_habilidade": 4, "ranks_habilidade": {}, "classe_id": "guerreiro",
		"inventario": {"pocao_menor": 2},
		"equipamento": {"arma": "picareta", "armadura": "armadura_couro", "acessorio": ""},
		"sorte_profissao": {}, "coletas_profissao": {}, "ferramenta_inicial_entregue": true,
		"mobs_respawn": {},
	}


func _limpar_save() -> void:
	var caminho := "user://personagem.json"
	if FileAccess.file_exists(caminho):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(caminho))
