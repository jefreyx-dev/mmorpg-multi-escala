# Teste das animações de personagem (Quaternius).
# Cobre o componente reutilizável, o jogador da exploração e os dois
# lutadores do combate por turnos: idle, walk/run, ataque, dano, morte e
# uso de item. Também confere que a colisão do jogador continua em cápsula.
extends SceneTree

const Animado = preload("res://scripts/animated_character.gd")
const JogadorScript = preload("res://scripts/player.gd")
const SaveSystem = preload("res://scripts/save_system.gd")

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


func _personagem(genero: String = "Masculino") -> Dictionary:
	return {
		"nome": "Borin", "raca_id": "anoes", "raca": "Anões", "genero": genero,
		"atributos": {"forca": 15, "destreza": 8, "inteligencia": 8, "vitalidade": 16, "sabedoria": 8, "carisma": 5},
		"multiplicadores": {"forca": 1.5, "destreza": 1.0, "inteligencia": 1.0, "vitalidade": 2.0, "sabedoria": 1.0, "carisma": 1.0},
		"nivel": 12, "xp_atual": 0, "xp_total": 0, "pontos_atributo": 0,
		"pontos_habilidade": 4, "ranks_habilidade": {}, "classe_id": "guerreiro",
		"inventario": {"pocao_menor": 2},
		"equipamento": {"arma": "picareta", "armadura": "armadura_couro", "acessorio": ""},
		"sorte_profissao": {}, "coletas_profissao": {}, "ferramenta_inicial_entregue": true,
		"mobs_respawn": {},
	}


func _run() -> void:
	_limpar_save()
	await _testar_componente()
	await _testar_jogador()
	await _testar_combate()
	_limpar_save()


func _testar_componente() -> void:
	var a = Animado.new()
	root.add_child(a)
	var ok: bool = a.configurar("Feminino", 1.0)
	_verificar(ok, "o componente animado carrega o modelo")
	_verificar(a.modelo() != null, "o componente tem modelo 3D")
	_verificar(a.anim_player() != null, "o componente tem AnimationPlayer")
	var esqueleto: Skeleton3D = a.find_child("Skeleton3D", true, false)
	_verificar(esqueleto != null, "o modelo tem esqueleto")
	for clipe in ["Idle", "Walk", "Sprint", "Sword_Attack", "Hit_Chest", "Death01", "Interact", "Spell_Simple_Shoot"]:
		_verificar(a.anim_player() != null and a.anim_player().has_animation(clipe),
			"o componente tem a animação %s" % clipe)
	_verificar(a.nome_atual() == "Idle", "o componente começa em idle")
	_verificar(a.duracao("Idle") > 0.0, "idle tem duração")
	_verificar(a.duracao("Sword_Attack") > 0.0, "ataque tem duração")

	# O modelo do Quaternius olha para +Z; o componente gira para -Z.
	if a.modelo() != null:
		_verificar(absf(a.modelo().rotation.y - PI) < 0.01,
			"o modelo é virado para a frente -Z do projeto")

	# Troca de clipes por estado.
	a.tocar_movimento(false)
	_verificar(a.nome_atual() == "Walk", "andar usa Walk")
	a.tocar_movimento(true)
	_verificar(a.nome_atual() == "Sprint", "correr usa Sprint")
	a.tocar_ataque()
	_verificar(a.nome_atual() == "Sword_Attack", "atacar usa Sword_Attack")
	a.tocar_dano()
	_verificar(a.nome_atual() == "Hit_Chest", "receber dano usa Hit_Chest")
	a.tocar_item()
	_verificar(a.nome_atual() == "Interact", "usar item usa Interact")
	a.tocar_morte()
	_verificar(a.nome_atual() == "Death01", "morrer usa Death01")

	# A pose do esqueleto realmente muda quando a animação roda.
	if esqueleto != null:
		var indice := esqueleto.find_bone("pelvis")
		if indice >= 0:
			var antes := esqueleto.get_bone_pose_position(indice)
			var rotacao_antes := esqueleto.get_bone_pose_rotation(indice)
			a.tocar_movimento(false)
			await create_timer(0.35).timeout
			var depois := esqueleto.get_bone_pose_position(indice)
			var rotacao_depois := esqueleto.get_bone_pose_rotation(indice)
			# O importador pode remover trilhas de posição para preservar a
			# proporção das raças; nesse caso a prova é a rotação do osso.
			_verificar(antes.distance_to(depois) > 0.0001
				or rotacao_antes.angle_to(rotacao_depois) > 0.0001,
				"a animação move os ossos do esqueleto")

	# Tingir o inimigo preserva a malha e muda a cor do material.
	var inimigo = Animado.new()
	root.add_child(inimigo)
	_verificar(inimigo.configurar("Masculino", 1.0, Color(1.0, 0.5, 0.5), true),
		"o componente aceita modelo tingido para inimigos")
	var tingido := false
	for malha in inimigo.find_children("*", "MeshInstance3D", true, false):
		var material := (malha as MeshInstance3D).get_surface_override_material(0)
		var cor := Color.WHITE
		if material is BaseMaterial3D:
			cor = (material as BaseMaterial3D).albedo_color
		elif material is ShaderMaterial:
			var valor: Variant = (material as ShaderMaterial).get_shader_parameter("albedo")
			if valor is Color:
				cor = valor as Color
		if cor != Color.WHITE:
			tingido = true
	_verificar(tingido, "o tingimento do inimigo aplica cor no material")

	a.queue_free()
	inimigo.queue_free()
	await process_frame


func _testar_jogador() -> void:
	var jogador := JogadorScript.new()
	jogador.set("genero_visual", "Feminino")
	root.add_child(jogador)
	await process_frame

	_verificar(jogador.get("_animado") != null, "o jogador tem o componente animado")
	_verificar(jogador.get("_corpo") is Node3D, "o corpo visual do jogador é um nó 3D")
	var anim: AnimationPlayer = jogador.find_child("AnimationPlayer", true, false)
	_verificar(anim != null, "o jogador tem AnimationPlayer")
	_verificar(jogador.find_child("Skeleton3D", true, false) != null, "o jogador tem esqueleto")
	if anim != null:
		_verificar(anim.has_animation("Idle"), "o jogador tem idle")
		_verificar(anim.has_animation("Walk"), "o jogador tem walk")
		_verificar(anim.has_animation("Sprint"), "o jogador tem run")

	var forma := _primeira_colisao(jogador)
	_verificar(forma is CapsuleShape3D, "a colisão do jogador continua em cápsula")

	# A exploração escolhe idle/walk/sprint e a prece usa o agachamento.
	jogador.call("_atualizar_animacao", true, false)
	var componente = jogador.get("_animado")
	if componente != null:
		_verificar(str(componente.call("nome_atual")) == "Walk", "mover toca walk")
		jogador.call("_atualizar_animacao", true, true)
		_verificar(str(componente.call("nome_atual")) == "Sprint", "correr toca sprint")
		jogador.call("_atualizar_animacao", false, false)
		_verificar(str(componente.call("nome_atual")) == "Idle", "parar volta ao idle")
		jogador.call("definir_ajoelhado", true)
		_verificar(str(componente.call("nome_atual")) == "Crouch_Idle",
			"ajoelhar usa a animação de agachamento")
		jogador.call("definir_ajoelhado", false)
		_verificar(str(componente.call("nome_atual")) == "Idle", "levantar volta ao idle")

	jogador.queue_free()
	await process_frame


func _testar_combate() -> void:
	SaveSystem.salvar(_personagem("Feminino"))
	var combate: Node = load("res://scenes/Combat.tscn").instantiate()
	root.add_child(combate)
	await process_frame
	await process_frame

	var jogador: Node3D = combate.get("modelo_jogador")
	var inimigo: Node3D = combate.get("modelo_inimigo")
	_verificar(jogador != null, "o combate cria o modelo do jogador")
	_verificar(inimigo != null, "o combate cria o modelo do inimigo")
	for rotulo in ["jogador", "inimigo"]:
		var modelo: Node3D = jogador if rotulo == "jogador" else inimigo
		if modelo == null:
			continue
		var anim: AnimationPlayer = modelo.find_child("AnimationPlayer", true, false)
		_verificar(anim != null, "o %s tem AnimationPlayer" % rotulo)
		_verificar(modelo.find_child("Skeleton3D", true, false) != null,
			"o %s tem esqueleto" % rotulo)
		if anim != null:
			for clipe in ["Idle", "Sword_Attack", "Hit_Chest", "Death01"]:
				_verificar(anim.has_animation(clipe), "o %s tem %s" % [rotulo, clipe])

	# O combate continua funcionando: finalizar vitória toca a morte do
	# inimigo e devolve o jogador ao idle.
	if jogador != null and inimigo != null:
		combate.call("_finalizar_combate", true)
		_verificar(str(inimigo.call("nome_atual")) == "Death01",
			"vitória toca a morte do inimigo")
		_verificar(str(jogador.call("nome_atual")) == "Idle",
			"vitória devolve o jogador ao idle")
		_verificar(bool(combate.get("combate_encerrado")), "o combate é encerrado")
		_verificar(bool(combate.get("combate_vencido")), "a vitória é registrada")

	combate.queue_free()
	await process_frame


func _primeira_colisao(no: Node) -> Shape3D:
	if no is CollisionShape3D:
		return (no as CollisionShape3D).shape
	for filho in no.get_children():
		var forma := _primeira_colisao(filho)
		if forma != null:
			return forma
	return null


func _limpar_save() -> void:
	var caminho := "user://personagem.json"
	if FileAccess.file_exists(caminho):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(caminho))
