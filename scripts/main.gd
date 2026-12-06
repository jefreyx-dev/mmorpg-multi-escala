# Cena principal: monta luz, terreno low-poly, jogador, câmera e HUD de ajuda.
extends Node3D

const Cfg = preload("res://data/game_config.gd")
const JogadorScript = preload("res://scripts/player.gd")
const CameraScript = preload("res://scripts/camera_rig.gd")
const Progressao = preload("res://scripts/character_progression.gd")
const SistemaHabilidades = preload("res://scripts/skill_system.gd")
const SistemaInventario = preload("res://scripts/inventory_system.gd")
const Equipamento = preload("res://scripts/equipment_system.gd")
const SistemaRacas = preload("res://scripts/raca_system.gd")
const Profissoes = preload("res://scripts/profession_system.gd")
const FarmNode = preload("res://scripts/farm_node.gd")
const FarmMinigameBar = preload("res://scripts/farm_minigame_bar.gd")
const Pesca = preload("res://scripts/fishing_system.gd")
const PontoPesca = preload("res://scripts/fishing_spot.gd")
const BarraPescaDupla = preload("res://scripts/fishing_minigame_duplo.gd")
const Prece = preload("res://scripts/prayer_system.gd")
const Santuario = preload("res://scripts/sanctuary.gd")
const BarraPrece = preload("res://scripts/prayer_channel_bar.gd")
const Mercado = preload("res://scripts/market_system.gd")
const Treinador = preload("res://scripts/profession_training_system.gd")
const Montaria = preload("res://scripts/mount_system.gd")
const Gloria = preload("res://scripts/glory_system.gd")
const NPC = preload("res://scripts/npc.gd")
const NPCSystem = preload("res://scripts/npc_system.gd")
const Missoes = preload("res://scripts/quest_system.gd")
const GeradorPlaneta = preload("res://scripts/planet_generator.gd")
const GeradorTerreno = preload("res://scripts/terrain_generator.gd")
const Cidade = preload("res://scripts/city.gd")
const BaseSystem = preload("res://scripts/base_system.gd")
const BaseFazenda = preload("res://scripts/base.gd")
const LogSystem = preload("res://scripts/log_system.gd")
const SalaLog = preload("res://scripts/log_room.gd")
const Ascensao = preload("res://scripts/ascension_system.gd")
const AltarAscensao = preload("res://scripts/ascension_altar.gd")
const EstatuaAscensao = preload("res://scripts/ascension_statue.gd")
const Reino = preload("res://scripts/reino_system.gd")
const ColetorNPC = preload("res://scripts/collector_npc.gd")
const Divino = preload("res://scripts/divine_system.gd")
const Climate = preload("res://scripts/climate_power_system.gd")
const EfeitoClima = preload("res://scripts/climate_effect.gd")
const GodTree = preload("res://scripts/god_tree_system.gd")
const ServoDivino = preload("res://scripts/divine_servant.gd")
const Supremo = preload("res://scripts/supremo_system.gd")
const Furia = preload("res://scripts/furia_system.gd")
const Desafios = preload("res://scripts/desafio_system.gd")
const Marco29 = preload("res://scripts/marco29_system.gd")
# Marcos 70-79: fundação e escala.
const AudioSistema = preload("res://scripts/audio_system.gd")
const RelogioMundo = preload("res://scripts/world_clock_system.gd")
const RotinasMundo = preload("res://scripts/living_world_system.gd")
const EventosFundacao = preload("res://scripts/dynamic_event_system.gd")
const LeilaoFundacao = preload("res://scripts/auction_system.gd")
const GuildasFundacao = preload("res://scripts/guild_system.gd")
const Desempenho = preload("res://scripts/performance_system.gd")
const Localizacao = preload("res://scripts/localization_system.gd")
const Nave = preload("res://scripts/ship_system.gd")
const MobSystem = preload("res://scripts/mob_system.gd")
const WorldMob = preload("res://scripts/world_mob.gd")
const IconeItem = preload("res://scripts/icone_item.gd")
const IconeSistema = preload("res://scripts/icone_item_sistema.gd")
const IconeHabilidade = preload("res://scripts/icone_habilidade.gd")
const BarraEstados = preload("res://scripts/barra_estados.gd")
const EquipVisual = preload("res://scripts/equipment_visual.gd")
const Conjuntos = preload("res://scripts/set_bonus_system.gd")
const Armazenamento = preload("res://scripts/storage_system.gd")
const Codex = preload("res://scripts/codex_system.gd")
const CombateModo = preload("res://scripts/combat_mode_system.gd")
const SaveSystem = preload("res://scripts/save_system.gd")
const CENA_COMBATE := "res://scenes/Combat.tscn"
const CENA_MASMORRA := "res://scenes/Dungeon.tscn"
const CENA_NAVE := "res://scenes/ShipFlight.tscn"
const ID_BAU_MASMORRA := "cripta_bau_aberto"
const ID_SAQUE_BAU_MASMORRA := "cripta_fragmento_reivindicado"
const ID_POCAO_BAU_MASMORRA := "cripta_pocao_reivindicada"

var personagem: Dictionary = {}
var jogador_atual: CharacterBody3D
var camera_rig: Node3D
var rotulo_progresso: Label
var painel_ficha: PanelContainer
var rotulo_ficha: Label
var lista_atributos: VBoxContainer
# Marco 10: pontos clicados no "+" ficam pendentes até o jogador confirmar.
var pontos_pendentes: Dictionary = {}
var rotulo_pendentes: Label
var botao_confirmar_pontos: Button
var botao_cancelar_pontos: Button
# Marco 21: redistribuição paga dos pontos de atributo (respec com ouro).
var rotulo_redistribuir: Label
var botao_redistribuir: Button
var rotulo_ficha_aviso: Label
var _redistribuicao_confirmando := false
var dados_habilidades: Dictionary = {}
var painel_habilidades: PanelContainer
var rotulo_pontos_habilidade: Label
var rotulo_habilidade_inata: Label
var rotulo_estado_classe: Label
var seletor_classe: OptionButton
var botao_escolher_classe: Button
var rotulo_previa_classe: Label
# Marco 14 revisado: escolha do ramo no nível 30.
var seletor_evolucao: OptionButton
var botao_evoluir: Button
var lista_habilidades: VBoxContainer
var catalogo_itens: Dictionary = {}
var painel_inventario: PanelContainer
var rotulo_contagem_itens: Label
var rotulo_aviso_inventario: Label
var lista_itens: VBoxContainer
# Marco 30/31: grade de ícones, filtros, ordenação e detalhe do item.
var grade_itens: GridContainer
var rotulo_detalhe_item: Label
var botao_equipar_detalhe: Button
var caixa_filtros_itens: HFlowContainer
var seletor_ordenacao_itens: OptionButton
var _filtro_inventario := "todos"
var _ordenacao_inventario := "nome"
var _item_selecionado_inventario := ""
var _botoes_filtro_inventario: Dictionary = {}
# Marcos 32-37: equipamento visível, conjuntos, baús e codex.
var dados_conjuntos: Dictionary = {}
var dados_armazenamento: Dictionary = {}
var dados_codex: Dictionary = {}
var rotulo_conjuntos: Label
var rotulo_armazenamento: Label
var botao_codex: Button
# Marco 13A: profissões, nós de coleta do mundo e avisos do farm.
var dados_profissoes: Dictionary = {}
var painel_profissoes: PanelContainer
var rotulo_profissoes: Label
var lista_profissoes: VBoxContainer
var rotulo_interacao: Label
var rotulo_mensagem_farm: Label
var _tempo_mensagem_farm := 0.0
var nos_farm: Array = []
# Marco 13A revisado: barra de precisão da coleta.
var painel_minigame: PanelContainer
var barra_minigame: Control
var rotulo_minigame_titulo: Label
var rotulo_minigame_tentativas: Label
var rotulo_minigame_resultado: Label
var _minigame_ativo := false
var _no_minigame: Node = null
var _acertos_parciais := 0
var _pausa_minigame := 0.0
var _dados_minigame: Dictionary = {}
# Pesca aprofundada: estados "livre", "espera", "mordida" e "luta".
var pontos_pesca: Array = []
var painel_pesca: PanelContainer
var barra_pesca: Control
var rotulo_pesca_titulo: Label
var rotulo_pesca_estado: Label
var _pesca_estado := "livre"
var _ponto_pesca: Node = null
var _peixe_atual: Dictionary = {}
var _tempo_espera_pesca := 0.0
var _tempo_mordida_pesca := 0.0
var _dados_pesca: Dictionary = {}
# Prece aos Deuses (Opção B): santuário na Floresta, oferenda e canalização.
var santuarios: Array = []
var painel_prece: PanelContainer
var barra_prece: Control
var rotulo_prece_titulo: Label
var rotulo_prece_status: Label
var rotulo_prece_instrucao: Label
var rotulo_prece_resultado: Label
var lista_ofertas_prece: VBoxContainer
var rotulo_bencao: Label
var barra_estados: Control
var _prece_estado := "livre"   # livre, oferenda, pronta, canalizando, resultado
var _santuario_atual: Node = null
var _oferta_atual: Dictionary = {}
# Mapa procedural (Opção B): planeta 1024 m gerado por seed.
var dados_cidades: Dictionary = {}
var dados_planetas: Dictionary = {}
var dados_planeta: Dictionary = {}
var cidades_mundo: Array = []
var painel_cidade: PanelContainer
var rotulo_cidade: Label
var _cidade_aberta := false
var _cidade_atual: Node = null
var _posicao_inicial := Vector3(0.0, 2.05, 0.0)
# Mercado da cidade (Marco 18): ouro, compra e venda.
var painel_mercado: PanelContainer
var rotulo_mercado_ouro: Label
var rotulo_mercado_aviso: Label
var lista_mercado_compra: VBoxContainer
var lista_mercado_venda: VBoxContainer
var botao_mercado: Button
var _mercado_aberto := false
# Treinador de Profissão (Marco 19): níveis de profissão e treino por ouro.
var painel_treinador: PanelContainer
var rotulo_treinador_info: Label
var rotulo_treinador_aviso: Label
var lista_treinador: VBoxContainer
var botao_treinador: Button
var _treinador_aberto := false
# Estábulo e montaria (Marco 20): comprar, ativar e montar.
var dados_montarias: Dictionary = {}
var painel_estabulo: PanelContainer
var rotulo_estabulo_info: Label
var rotulo_estabulo_aviso: Label
var lista_estabulo: VBoxContainer
var botao_estabulo: Button
var rotulo_montaria: Label
var rotulo_gloria: Label
var _estabulo_aberto := false
var _montaria_montada := false
# Cidade viva (Marco 16): NPCs, diálogos, missões e negociação.
var dados_npcs: Dictionary = {}
var dados_missoes: Dictionary = {}
var npcs_mundo: Array = []
var painel_npc: PanelContainer
var rotulo_npc_nome: Label
var rotulo_npc_dialogo: Label
var rotulo_npc_aviso: Label
var lista_missoes_npc: VBoxContainer
var rotulo_missao: Label
var _npc_aberto := false
var _npc_atual: Node = null
# Marco 15: áreas coloridas do mapa e mobs com respawn persistido.
var dados_areas: Dictionary = {}
var dados_mobs: Dictionary = {}
var areas_mundo: Array = []
var mobs_no_mundo: Array = []
# Animais do mundo: não entram no save; são recriados a cada entrada.
var animais_no_mundo: Array = []
var rotulo_area: Label
var _area_atual_id := ""
# Marco 47: combate em tempo real no mundo aberto. Masmorra, ascensão,
# núcleo e arena continuam abrindo a cena de turnos.
var _acao_ativa := false
var _acao_mob: Node = null
var _acao_vida_mob := 0.0
var _acao_vida_mob_max := 0.0
var _acao_vida_jogador := 0.0
var _acao_vida_jogador_max := 0.0
var _acao_cooldown_jogador := 0.0
var _acao_cooldown_mob := 0.0
var _acao_tempo := 0.0
var rotulo_combate_acao: Label
# Base e farm (Marco 19): base perto da cidade, 4 canteiros e zoom médio.
var base_mundo: Node = null
var painel_base: PanelContainer
var rotulo_base_info: Label
var rotulo_base_aviso: Label
var lista_base_canteiros: VBoxContainer
var _base_aberta := false
var _tempo_atualizacao_base := 0.0
# Sala de Log (Marco 20): diorama, registro persistente e zoom máximo.
var sala_log_mundo: Node = null
var painel_log: PanelContainer
var rotulo_log_info: Label
var rotulo_log_aviso: Label
var lista_log: VBoxContainer
var _log_aberta := false
var _filtro_log := "todos"
# Ascensão (Marco 22): altar na praça, painel e estátua do jogador.
var altar_ascensao: Node = null
var estatua_ascensao: Node = null
var painel_ascensao: PanelContainer
var rotulo_ascensao_info: Label
var rotulo_ascensao_aviso: Label
var botao_ascensao: Button
var _ascensao_aberta := false
var dados_deuses: Dictionary = {}
# Reino do Deus (Marco 23): painel RTS, NPCs coletores e forja.
var painel_reino: PanelContainer
var rotulo_reino_info: Label
var rotulo_reino_recursos: Label
var rotulo_reino_forja: Label
var rotulo_reino_aviso: Label
var lista_reino_coletores: VBoxContainer
var rotulo_reino_hud: Label
# Marcos 70-79: mundo vivo, eventos e fundação no HUD.
var rotulo_mundo_hud: Label
var botao_fundacao: Button
var dados_audio: Dictionary = {}
var dados_mundo: Dictionary = {}
var dados_mundo_vivo: Dictionary = {}
var dados_eventos: Dictionary = {}
var dados_leilao: Dictionary = {}
var dados_guildas: Dictionary = {}
var dados_performance: Dictionary = {}
var dados_localizacao: Dictionary = {}
var _tempo_eventos_fundacao := 0.0
var _bioma_atual := "planicie"
var botao_conselho_guerra: Button
var _reino_aberto := false
var _tempo_atualizacao_reino := 0.0
var coletores_mundo: Array = []
var dados_coletores: Dictionary = {}
# Mana, Adoração e Medo (Marco 24): medidores divinos no painel do reino.
var dados_divino: Dictionary = {}
var rotulo_divino_info: Label
var botao_desastre: Button
var botao_bencao: Button
# Poderes climáticos dos 9 deuses (Marco 25).
var dados_clima: Dictionary = {}
var rotulo_clima_info: Label
var botao_clima_desastre: Button
var botao_clima_bencao: Button
# Árvore dos deuses (Marco 25A): servos, forja divina e mobs globais.
var dados_arvore: Dictionary = {}
var rotulo_arvore_info: Label
var lista_arvore: VBoxContainer
var botoes_arvore: Dictionary = {}
var botao_mob_global: Button
var servos_mundo: Array = []
var mobs_globais_mundo: Array = []
# Nave e voo (Marco 26): dados da Aurora Estelar e liberação pelo Deus.
var dados_nave: Dictionary = {}
# Árvore interna do Supremo NPC (Marco 28A): observatório read-only.
var dados_supremo: Dictionary = {}
var rotulo_supremo_info: Label
# Fúria dos Deuses, Adoração e tributo de clemência (Marco 28).
var dados_furia: Dictionary = {}
var rotulo_furia_info: Label
var rotulo_cometa_info: Label
var botao_tributo: Button
var botao_gloria_supremo: Button
var botao_gloria_deus: Button
var botao_atacar_cometa: Button
# Desafios dos Deuses (Marco 28B): provas, ranking, templos e núcleo.
var dados_desafios: Dictionary = {}
var rotulo_desafios_info: Label
var rotulo_ranking_info: Label
var lista_templos: VBoxContainer
var botao_coletar_cosmos: Button
var botao_nucleo: Button
var botao_recompensa_temporada: Button
# Marco 29 local: NPC offline, súplicas ao Supremo e mercado entre jogadores.
var dados_marco29: Dictionary = {}
var rotulo_marco29_info: Label
var rotulo_mercado_jogadores: Label
var lista_ofertas_jogadores: VBoxContainer
var botao_coletar_offline: Button
var botao_suplica_clemencia: Button
var botao_suplica_prosperidade: Button
var botao_suplica_protecao: Button


func _ready() -> void:
	personagem = _carregar_personagem()
	if not personagem.is_empty():
		_normalizar_dados_progresso()
		Localizacao.aplicar_global(personagem, dados_localizacao)
	dados_profissoes = Profissoes.carregar_dados()
	dados_montarias = Montaria.carregar_dados()
	dados_deuses = Ascensao.carregar_dados()
	dados_coletores = Reino.carregar_dados()
	dados_divino = Divino.carregar_dados()
	dados_clima = Climate.carregar_dados()
	dados_arvore = GodTree.carregar_dados()
	dados_nave = Nave.carregar_dados()
	dados_supremo = Supremo.carregar_dados()
	dados_furia = Furia.carregar_dados()
	dados_desafios = Desafios.carregar_dados()
	dados_marco29 = Marco29.carregar_dados()
	if not personagem.is_empty():
		# Calcula o tempo ausente e prepara a recompensa do NPC offline.
		var entrada_offline := Marco29.registrar_entrada(
			personagem, Time.get_unix_time_from_system(), dados_marco29
		)
		if bool(entrada_offline.get("pendente", false)):
			print(str(entrada_offline.get("texto", "")))
	dados_npcs = NPCSystem.carregar_dados()
	dados_missoes = Missoes.carregar_dados()
	dados_areas = MobSystem.carregar_areas()
	dados_mobs = MobSystem.carregar_mobs()
	dados_cidades = GeradorPlaneta.carregar_cidades()
	dados_planetas = GeradorPlaneta.carregar_planetas()
	# Mapa procedural (Opção B): o planeta é gerado da seed antes de
	# qualquer coisa ser colocada — terreno, áreas, lagos e cidade vêm
	# daqui. O mapa plano antigo de 320 m foi substituído por este
	# gerador (seed 20261204, tamanho 1024 m).
	dados_planeta = GeradorPlaneta.gerar_planeta(_seed_planeta(), Cfg.TAMANHO_TERRENO, dados_areas, dados_cidades)
	areas_mundo = dados_planeta.get("areas", [])
	_posicao_inicial = dados_planeta.get("spawn", Cfg.POSICAO_INICIAL)
	# Preserva a migração da Fase 3 (Marco 28): o gerador sempre devolve o
	# planeta inicial, mas o save pode ter sido migrado para o Refúgio.
	var planeta_salvo: Dictionary = personagem.get("planeta", {}).duplicate(true)
	personagem["planeta"] = dados_planeta.get("planeta", {})
	if not planeta_salvo.is_empty() and bool(planeta_salvo.get("destruido", false)):
		for chave in ["id", "nome", "migrado_de", "migrado_de_nome", "migrado_em", "destruido", "migracao"]:
			if planeta_salvo.has(chave):
				personagem["planeta"][chave] = planeta_salvo[chave]
	# O id do planeta pode ter sido definido agora; garante o estado divino nele.
	if not personagem.is_empty():
		Divino.normalizar_personagem(personagem, dados_divino)
	_criar_acoes_de_input()
	_criar_ambiente()
	_criar_terreno()
	_criar_areas()
	_criar_decoracao()
	_criar_nos_farm()
	_criar_pontos_pesca()
	_criar_santuarios()
	_criar_mobs()
	_criar_mobs_globais()
	_criar_cidade()
	_criar_animais()
	_criar_altar_ascensao()
	_criar_estatua_ascensao()
	_criar_base()
	_criar_coletores_mundo()
	_criar_servos_mundo()
	_criar_sala_log()
	_criar_npcs()
	jogador_atual = _criar_jogador()
	_restaurar_posicao(jogador_atual)
	_criar_camera(jogador_atual)
	_criar_hud()
	_atualizar_hud_progresso()
	_verificar_evolucao_classe(false)
	_atualizar_ficha()
	_atualizar_habilidades()
	_atualizar_inventario()
	_atualizar_painel_profissoes()
	_atualizar_hud_missao()


# Inicializa campos novos para personagens criados antes deste marco.
func _normalizar_dados_progresso() -> void:
	# Prece (Opção B): devoção, bênção, maldição e contadores de prece.
	Prece.normalizar_personagem(personagem)
	# Mercado (Marco 18): todo save passa a ter ouro.
	Mercado.normalizar_ouro(personagem)
	# Treinador (Marco 19): níveis e XP de cada profissão.
	Treinador.normalizar_personagem(personagem)
	# Base e farm (Marco 19): canteiros e as sementes iniciais.
	BaseSystem.normalizar_personagem(personagem)
	# Sala de Log (Marco 20): registro público persistente.
	LogSystem.normalizar_personagem(personagem)
	# Estábulo (Marco 20): montarias compradas e a ativa.
	Montaria.normalizar_personagem(personagem)
	# Glória (Marco 20B): moeda premium, separada do ouro.
	Gloria.normalizar_personagem(personagem)
	# Ascensão (Marco 22): estado do deus e da estátua.
	Ascensao.normalizar_personagem(personagem)
	# Reino do Deus (Marco 23): recursos, coletores e forja.
	Reino.normalizar_personagem(personagem)
	# Árvore dos deuses (Marco 25A): ranks, servos, armas e mobs globais.
	GodTree.normalizar_personagem(personagem)
	# Nave e voo (Marco 26): viagens e distância percorrida no espaço.
	Nave.normalizar_personagem(personagem)
	# Árvore interna do Supremo NPC (Marco 28A): ranks, Glória e eventos.
	Supremo.normalizar_personagem(personagem)
	# Fúria dos Deuses e tributo de clemência (Marco 28).
	Furia.normalizar_personagem(personagem)
	# Desafios dos Deuses (Marco 28B): provas, ranking, templos e núcleo.
	Desafios.normalizar_personagem(personagem)
	# Marco 29 local: NPC offline, súplicas e mercado entre jogadores.
	Marco29.normalizar_personagem(personagem)
	# Mana, Adoração e Medo (Marco 24): medidores por planeta e mana compartilhada.
	Divino.normalizar_personagem(personagem)
	# Missões da cidade (Marco 16): ativas, concluídas e abates.
	Missoes.normalizar_personagem(personagem)
	# Marcos 70-79: áudio, mundo vivo, eventos, leilão, guildas, performance
	# e localização. Todos normalizam suas próprias seções sem apagar dados.
	dados_audio = AudioSistema.carregar_dados()
	dados_mundo = RelogioMundo.carregar_dados()
	dados_mundo_vivo = RotinasMundo.carregar_dados()
	dados_eventos = EventosFundacao.carregar_dados()
	dados_leilao = LeilaoFundacao.carregar_dados()
	dados_guildas = GuildasFundacao.carregar_dados()
	dados_performance = Desempenho.carregar_dados()
	dados_localizacao = Localizacao.carregar_dados()
	AudioSistema.normalizar_personagem(personagem, dados_audio)
	RelogioMundo.normalizar_personagem(personagem, dados_mundo)
	RotinasMundo.normalizar_personagem(personagem, dados_mundo_vivo)
	EventosFundacao.normalizar_personagem(personagem, dados_eventos)
	LeilaoFundacao.normalizar_personagem(personagem, dados_leilao)
	GuildasFundacao.normalizar_personagem(personagem, dados_guildas)
	Desempenho.normalizar_personagem(personagem, dados_performance)
	Localizacao.normalizar_personagem(personagem, dados_localizacao)
	# Marcos 32-37: conjuntos derivados, baús e codex persistente.
	dados_conjuntos = Conjuntos.carregar_dados()
	dados_armazenamento = Armazenamento.carregar_dados()
	dados_codex = Codex.carregar_dados()
	Conjuntos.normalizar_personagem(personagem, dados_conjuntos)
	Armazenamento.normalizar_personagem(personagem, dados_armazenamento)
	Codex.normalizar_personagem(personagem, dados_codex)
	personagem["nivel"] = maxi(1, int(personagem.get("nivel", 1)))
	personagem["xp_atual"] = maxi(0, int(personagem.get("xp_atual", 0)))
	personagem["xp_total"] = maxi(0, int(personagem.get("xp_total", 0)))
	personagem["pontos_atributo"] = maxi(0, int(personagem.get("pontos_atributo", 0)))
	# Concede os pontos que personagens antigos já teriam acumulado até o nível atual.
	if not personagem.has("pontos_habilidade"):
		personagem["pontos_habilidade"] = floori(float(personagem["nivel"]) / 2.0)
	personagem["pontos_habilidade"] = maxi(0, int(personagem["pontos_habilidade"]))
	if not personagem.has("ranks_habilidade"):
		personagem["ranks_habilidade"] = {}
	if not personagem.has("classe_id"):
		personagem["classe_id"] = ""
	if not personagem.has("atributos"):
		personagem["atributos"] = {}
	if not personagem.has("multiplicadores"):
		personagem["multiplicadores"] = {}
	if not personagem.has("inventario"):
		personagem["inventario"] = {}
	# Marco 13A: contadores de coleta e sorte acumulada por profissão.
	if not personagem.has("sorte_profissao"):
		personagem["sorte_profissao"] = {}
	if not personagem.has("coletas_profissao"):
		personagem["coletas_profissao"] = {}
	# Marco 15: instante de retorno de cada spawn derrotado no mundo.
	if not personagem.get("mobs_respawn") is Dictionary:
		personagem["mobs_respawn"] = {}
	# Mapa procedural (Opção B): todo save ganha um planeta com seed.
	# Save antigo (versão 1, sem "planeta"): migra com a seed 12345 —
	# a mesma da decoração antiga — e o spawn é reposicionado no chão
	# novo, porque a posição salva era do mapa plano de 320 m.
	# Save novo: usa a seed padrão do planeta inicial (20261204).
	if not personagem.get("planeta") is Dictionary or personagem.get("planeta", {}).is_empty():
		var seed_planeta := Cfg.PLANETA_SEED_PADRAO
		if int(personagem.get("_versao_save", 1)) < 2:
			seed_planeta = Cfg.PLANETA_SEED_MIGRACAO
		personagem["planeta"] = {
			"id": "planeta_vale", "nome": "Vale de Aether",
			"seed": seed_planeta, "tamanho": Cfg.TAMANHO_TERRENO,
			"deuses": [], "npcs_gerentes": [], "cidades": []
		}
		personagem.erase("posicao_mundo")
	# Marco 13: garante o dicionário de equipamento e a ferramenta da raça.
	Equipamento.equipamento(personagem)
	Equipamento.garantir_ferramenta_inicial(personagem, Equipamento.carregar_catalogo())
	_migrar_marco10()
	# Entrega saque de migração a quem já havia aberto o baú antes destes itens.
	var progresso_masmorra: Dictionary = personagem.get("progresso_masmorra", {})
	if bool(progresso_masmorra.get(ID_BAU_MASMORRA, false)):
		var catalogo := SistemaInventario.carregar_catalogo()
		var alterou_saque := false
		if not bool(progresso_masmorra.get(ID_SAQUE_BAU_MASMORRA, false)):
			if SistemaInventario.adicionar_item(personagem, "fragmento_cripta", 1, catalogo):
				progresso_masmorra[ID_SAQUE_BAU_MASMORRA] = true
				alterou_saque = true
		if not bool(progresso_masmorra.get(ID_POCAO_BAU_MASMORRA, false)):
			if SistemaInventario.adicionar_item(personagem, "pocao_menor", 1, catalogo):
				progresso_masmorra[ID_POCAO_BAU_MASMORRA] = true
				alterou_saque = true
		if alterou_saque:
			personagem["progresso_masmorra"] = progresso_masmorra
	_salvar_personagem()


# Marco 10: garante que personagens antigos recebam os 5 pontos por nível já
# conquistados, descontando o que foi gasto (calculado pela base racial).
# Roda uma única vez por save graças à flag "marco10_migrado".
func _migrar_marco10() -> void:
	if bool(personagem.get("marco10_migrado", false)):
		return

	var valores: Dictionary = personagem.get("atributos", {})
	var multiplicadores: Dictionary = personagem.get("multiplicadores", {})
	var bases: Dictionary = personagem.get("atributos_base", {})

	# Saves antigos não guardavam a base racial; recupera do racas.json.
	if bases.is_empty():
		var arquivo := FileAccess.open("res://data/racas.json", FileAccess.READ)
		if arquivo != null:
			var dados: Variant = JSON.parse_string(arquivo.get_as_text())
			if dados is Dictionary:
				for raca in dados.get("racas", []):
					if str(raca.get("id", "")) == str(personagem.get("raca_id", "")):
						bases = raca.get("atributos", {}).duplicate(true)
						break
		if not bases.is_empty():
			personagem["atributos_base"] = bases

	var gastos := 0
	for atributo in Progressao.ATRIBUTOS:
		var base := float(bases.get(atributo, valores.get(atributo, 0.0)))
		var multiplicador := maxf(float(multiplicadores.get(atributo, 1.0)), 0.01)
		gastos += maxi(0, roundi((float(valores.get(atributo, base)) - base) / multiplicador))

	personagem["pontos_atributo"] = maxi(0, Progressao.pontos_totais_ganhos(personagem) - gastos)
	personagem["marco10_migrado"] = true
	if gastos > 0 or int(personagem["pontos_atributo"]) > 0:
		print("Migração Marco 10: %d pontos devolvidos (gastos: %d)." % [
			int(personagem["pontos_atributo"]), gastos
		])


func _exit_tree() -> void:
	# Salva a posição ao sair do mundo, fechar o jogo ou ir para o combate.
	if not personagem.is_empty() and is_instance_valid(jogador_atual):
		_guardar_posicao_jogador()
		SaveSystem.salvar(personagem)


func _restaurar_posicao(jogador: CharacterBody3D) -> void:
	var posicao: Dictionary = personagem.get("posicao_mundo", {})
	if posicao.is_empty():
		return
	# Mapa procedural: a altura salva do mapa plano não vale mais —
	# o y é recalculado do terreno gerado, para o jogador não nascer
	# dentro de uma colina nem flutuando.
	var x := float(posicao.get("x", _posicao_inicial.x))
	var z := float(posicao.get("z", _posicao_inicial.z))
	# Save antigo (e o spawn da versão anterior) ficava no centro da cidade,
	# dentro da caixa da prefeitura. Isso empurrava o jogador para dentro do
	# terreno e dava a impressão de que o mundo não tinha chão. Qualquer save
	# dentro do raio da prefeitura volta para o spawn seguro da praça.
	var cidade: Dictionary = dados_planeta.get("cidade", {})
	var centro: Array = cidade.get("centro", [])
	if centro.size() >= 2 and Vector2(x, z).distance_to(
			Vector2(float(centro[0]), float(centro[1]))) < 5.0:
		jogador.position = _posicao_inicial
		return
	jogador.position = Vector3(x, GeradorPlaneta.altura(x, z) + 0.05, z)


func _guardar_posicao_jogador() -> void:
	if not is_instance_valid(jogador_atual) or not jogador_atual.is_inside_tree():
		return
	var posicao := jogador_atual.position
	personagem["posicao_mundo"] = {"x": posicao.x, "y": posicao.y, "z": posicao.z}


# Cria as ações de teclado por código (WASD e setas), sem mexer no Project Settings.
func _criar_acoes_de_input() -> void:
	var mapa := {
		"mover_frente": [KEY_W, KEY_UP],
		"mover_tras": [KEY_S, KEY_DOWN],
		"mover_esquerda": [KEY_A, KEY_LEFT],
		"mover_direita": [KEY_D, KEY_RIGHT],
	}
	for acao in mapa:
		if not InputMap.has_action(acao):
			InputMap.add_action(acao)
		for tecla in mapa[acao]:
			var evento := InputEventKey.new()
			evento.physical_keycode = tecla
			InputMap.action_add_event(acao, evento)


# Céu de cor chapada, luz ambiente e sol com sombras.
func _criar_ambiente() -> void:
	var ambiente := Environment.new()
	ambiente.background_mode = Environment.BG_COLOR
	ambiente.background_color = Color("9fd3ee")
	ambiente.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambiente.ambient_light_color = Color.WHITE
	ambiente.ambient_light_energy = 0.5
	var mundo := WorldEnvironment.new()
	mundo.environment = ambiente
	add_child(mundo)

	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-50.0, -30.0, 0.0)
	sol.shadow_enabled = true
	sol.directional_shadow_max_distance = 120.0
	add_child(sol)


# Mapa procedural (Opção B): o terreno plano de 320 m foi substituído
# pelo planeta gerado por seed (1024 m, altura com ruído, mar e paredes
# na borda). A malha, a colisão HeightMapShape3D, o mar e as paredes
# vivem em terrain_generator.gd; aqui só se coloca o mundo na cena.
func _criar_terreno() -> void:
	var mundo := GeradorTerreno.criar_mundo(_seed_planeta(), Cfg.TAMANHO_TERRENO)
	add_child(mundo)


# Mapa procedural: as áreas agora são regiões encontradas pelo gerador
# (centro e raio novos a cada seed). Não há mais disco de cor — o bioma
# já aparece na cor do próprio terreno. Só os props marcam o bioma.
func _criar_areas() -> void:
	for entrada in areas_mundo:
		if not entrada is Dictionary:
			continue
		var area: Dictionary = entrada
		var centro: Array = area.get("centro", [])
		if centro.size() < 2:
			continue
		var x := float(centro[0])
		var z := float(centro[1])
		var pos := Vector3(x, GeradorPlaneta.altura(x, z), z)
		var raio := maxf(8.0, float(area.get("raio", 40.0)))
		_criar_props_area(area, pos, raio)


# Props simples por bioma: flores, cactos, juncos, gelo e árvores extras.
func _criar_props_area(area: Dictionary, centro: Vector3, raio: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = absi(hash(str(area.get("id", "area"))))
	match str(area.get("tipo", "")):
		"campo":
			var cores_flor: Array[Color] = [Color("f2e36b"), Color("f7a8c8"), Color("f2f2f2")]
			for i in 18:
				var ponto := _ponto_dentro_area(rng, centro, raio * 0.85)
				var cor := cores_flor[i % cores_flor.size()]
				_criar_malha_area(_cilindro_malha(0.06, 0.45, 5), cor, ponto + Vector3(0.0, 0.22, 0.0))
		"floresta":
			for i in 9:
				var ponto := _ponto_dentro_area(rng, centro, raio * 0.8)
				if Vector2(ponto.x - centro.x, ponto.z - centro.z).length() < 10.0:
					continue
				_criar_arvore(ponto, rng.randf_range(0.9, 1.5))
		"deserto":
			for i in 12:
				var ponto := _ponto_dentro_area(rng, centro, raio * 0.8)
				if i % 3 == 0:
					_criar_malha_area(_cilindro_malha(0.18, 1.4, 6), Color("5f8a3f"), ponto + Vector3(0.0, 0.7, 0.0))
					_criar_malha_area(_cilindro_malha(0.12, 0.7, 6), Color("5f8a3f"), ponto + Vector3(0.4, 0.9, 0.0), Vector3(0.0, 0.0, -35.0))
				else:
					_criar_malha_area(_caixa_malha(Vector3(2.6, 0.35, 1.6)), Color("d9b96e").lightened(0.08), ponto + Vector3(0.0, 0.17, 0.0), Vector3(0.0, rng.randf_range(0.0, TAU), 0.0))
		"pantano":
			for i in 10:
				var ponto := _ponto_dentro_area(rng, centro, raio * 0.75)
				_criar_malha_area(_cilindro_malha(rng.randf_range(1.2, 2.6), 0.03, 12), Color("3d5a4a"), ponto + Vector3(0.0, 0.06, 0.0))
				if i % 2 == 0:
					for j in 3:
						var deslocamento := Vector3(rng.randf_range(-0.6, 0.6), 0.0, rng.randf_range(-0.6, 0.6))
						_criar_malha_area(_cilindro_malha(0.05, 1.1, 5), Color("7a8f4a"), ponto + deslocamento + Vector3(0.0, 0.55, 0.0), Vector3(rng.randf_range(-10.0, 10.0), 0.0, rng.randf_range(-10.0, 10.0)))
		"montanha":
			for i in 14:
				var ponto := _ponto_dentro_area(rng, centro, raio * 0.8)
				if i % 2 == 0:
					var altura := rng.randf_range(1.8, 4.5)
					_criar_malha_area(_cone_malha(0.7, altura, 5), Color("bff1ff"), ponto + Vector3(0.0, altura * 0.5, 0.0), Vector3(rng.randf_range(-8.0, 8.0), 0.0, rng.randf_range(-8.0, 8.0)))
				else:
					_criar_pedra(ponto, rng.randf_range(1.0, 2.4), rng.randf_range(0.0, TAU))


func _ponto_dentro_area(rng: RandomNumberGenerator, centro: Vector3, raio: float) -> Vector3:
	var angulo := rng.randf_range(0.0, TAU)
	var distancia := sqrt(rng.randf()) * raio
	var x := centro.x + cos(angulo) * distancia
	var z := centro.z + sin(angulo) * distancia
	# Mapa procedural: o ponto senta na altura do terreno, não em y = 0.
	return Vector3(x, GeradorPlaneta.altura(x, z), z)


func _cilindro_malha(raio: float, altura: float, lados: int) -> CylinderMesh:
	var malha := CylinderMesh.new()
	malha.top_radius = raio
	malha.bottom_radius = raio
	malha.height = altura
	malha.radial_segments = lados
	malha.rings = 1
	return malha


func _caixa_malha(tamanho: Vector3) -> BoxMesh:
	var malha := BoxMesh.new()
	malha.size = tamanho
	return malha


func _cone_malha(raio: float, altura: float, lados: int) -> CylinderMesh:
	var malha := CylinderMesh.new()
	malha.top_radius = 0.0
	malha.bottom_radius = raio
	malha.height = altura
	malha.radial_segments = lados
	malha.rings = 1
	return malha


func _criar_malha_area(malha: Mesh, cor: Color, pos: Vector3, giro: Vector3 = Vector3.ZERO) -> void:
	var instancia := MeshInstance3D.new()
	instancia.mesh = malha
	instancia.material_override = Cfg.criar_material(cor)
	instancia.position = pos
	instancia.rotation_degrees = giro
	add_child(instancia)


# Cria todos os spawns do mobs.json. O id do spawn é estável para o save.
# Mapa procedural: os spawns deixam de ser coordenadas fixas e passam a
# ser sorteados dentro da área do mob (mesma contagem de antes, mesmo id
# estável para o save de respawn).
func _criar_mobs() -> void:
	for entrada in MobSystem.listar_mobs(dados_mobs):
		if not entrada is Dictionary:
			continue
		var mob: Dictionary = entrada
		var pontos := GeradorPlaneta.spawns_para_mob(mob, areas_mundo, _seed_planeta())
		for i in pontos.size():
			var id_spawn := MobSystem.id_spawn(str(mob.get("id", "")), i)
			var no := WorldMob.new() as StaticBody3D
			no.call("configurar", mob, id_spawn)
			var pos_spawn: Vector3 = pontos[i]
			no.position = pos_spawn
			add_child(no)
			mobs_no_mundo.append(no)
			if _respawn_pendente(id_spawn):
				no.call("definir_disponivel", false)


# Animais espalhados ao redor da cidade inicial. Eles não entram no save:
# a cada entrada no mundo os mesmos pontos são recriados, e o passeio usa
# uma seed derivada do nome da cena (sem gravar posição).
func _criar_animais() -> void:
	var definicoes := [
		{"cena": "res://scenes/animals/Alpaca.tscn", "offset": Vector2(22.0, 16.0)},
		{"cena": "res://scenes/animals/Cow.tscn", "offset": Vector2(-24.0, 18.0)},
		{"cena": "res://scenes/animals/Deer.tscn", "offset": Vector2(32.0, -14.0)},
		{"cena": "res://scenes/animals/Fox.tscn", "offset": Vector2(-30.0, -22.0)},
		{"cena": "res://scenes/animals/Husky.tscn", "offset": Vector2(18.0, -30.0)},
		{"cena": "res://scenes/animals/ShibaInu.tscn", "offset": Vector2(-18.0, 30.0)},
		{"cena": "res://scenes/animals/Stag.tscn", "offset": Vector2(38.0, 8.0)},
		{"cena": "res://scenes/animals/Horse.tscn", "offset": Vector2(-36.0, 6.0)},
	]
	for definicao in definicoes:
		var caminho := str(definicao.get("cena", ""))
		var cena := load(caminho) as PackedScene
		if cena == null:
			continue
		var offset: Vector2 = definicao.get("offset", Vector2.ZERO)
		var x := _posicao_inicial.x + offset.x
		var z := _posicao_inicial.z + offset.y
		var altura := GeradorPlaneta.altura(x, z)
		if altura < 0.2:
			# Caiu no mar ou numa praia muito baixa: deixa este animal fora.
			continue
		var no := cena.instantiate() as Node3D
		if no == null:
			continue
		var rng := RandomNumberGenerator.new()
		rng.seed = absi(hash(caminho))
		no.position = Vector3(x, altura, z)
		no.rotation.y = rng.randf_range(0.0, TAU)
		add_child(no)
		animais_no_mundo.append(no)


# Mobs globais criados pela árvore dos deuses (Marco 25A). Ficam no save com
# a posição e são recriados a cada entrada no mundo.
func _criar_mobs_globais() -> void:
	for no in mobs_globais_mundo:
		if is_instance_valid(no):
			no.queue_free()
	mobs_globais_mundo.clear()
	for entrada in GodTree.lista_mobs_globais(personagem):
		if not entrada is Dictionary:
			continue
		var inst: Dictionary = entrada
		var template := GodTree.template_por_id(dados_arvore, str(inst.get("template_id", "")))
		if template.is_empty():
			continue
		var no := WorldMob.new() as StaticBody3D
		var dados := template.duplicate(true)
		dados["respawn"] = maxf(60.0, float(template.get("respawn", 120.0)))
		var id_spawn := "global:%s" % str(inst.get("id", ""))
		no.call("configurar", dados, id_spawn)
		var x := float(inst.get("x", 0.0))
		var z := float(inst.get("z", 0.0))
		no.position = Vector3(x, GeradorPlaneta.altura(x, z), z)
		add_child(no)
		mobs_no_mundo.append(no)
		mobs_globais_mundo.append(no)
		if _respawn_pendente(id_spawn):
			no.call("definir_disponivel", false)


# Um spawn derrotado só volta quando o instante salvo no personagem passa.
func _respawn_pendente(id_spawn: String) -> bool:
	var respawns: Dictionary = personagem.get("mobs_respawn", {})
	return float(respawns.get(id_spawn, 0.0)) > Time.get_unix_time_from_system()


func _atualizar_respawn_mobs() -> void:
	if personagem.is_empty():
		return
	var agora := Time.get_unix_time_from_system()
	var respawns: Dictionary = personagem.get("mobs_respawn", {})
	var alterou := false
	for no in mobs_no_mundo:
		if not is_instance_valid(no) or bool(no.call("disponivel")):
			continue
		var id_spawn := str(no.get("spawn_id"))
		if float(respawns.get(id_spawn, 0.0)) <= agora:
			no.call("definir_disponivel", true)
			if respawns.has(id_spawn):
				respawns.erase(id_spawn)
				alterou = true
	if alterou:
		personagem["mobs_respawn"] = respawns
		_salvar_personagem()


# HUD da área atual e mobilidade do bioma.
func _atualizar_area() -> void:
	if rotulo_area == null or not is_instance_valid(jogador_atual):
		return
	var area := MobSystem.area_na_posicao(areas_mundo, jogador_atual.global_position)
	var id := str(area.get("id", ""))
	if id == _area_atual_id:
		return
	_area_atual_id = id
	if area.is_empty():
		rotulo_area.text = "Área: Terras selvagens"
		return
	rotulo_area.text = "Área: %s  (níveis %d–%d)" % [
		str(area.get("nome", "")), int(area.get("nivel_min", 1)), int(area.get("nivel_max", 1))
	]


# Decoração por densidade e por bioma, com a seed do planeta.
# Árvore só em floresta (e rala em campo), pedra em qualquer lugar seco,
# grama em campo e floresta. A área da cidade fica livre.
func _criar_decoracao() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed_planeta()
	var limite := Cfg.TAMANHO_TERRENO * 0.45
	var spawn := Vector2(_posicao_inicial.x, _posicao_inicial.z)
	# Abre uma clareira no santuário para nenhuma árvore ou pedra bloquear
	# a chegada do jogador. A posição é a mesma que _criar_santuarios usa.
	var area_floresta: Dictionary = {}
	for entrada in areas_mundo:
		if entrada is Dictionary and str(entrada.get("id", "")) == Prece.AREA_ID:
			area_floresta = entrada
			break
	var pos_santuario := Vector2.ZERO
	var tem_santuario := not area_floresta.is_empty()
	if tem_santuario:
		var p := _posicao_santuario(area_floresta)
		pos_santuario = Vector2(p.x, p.z)

	# Manchas de grama (caixas finíssimas, sem colisão).
	var cores_grama := [Color("5b9744"), Color("78b85c"), Color("8bc46a")]
	var colocadas := 0
	var tentativas := 0
	while colocadas < 120 and tentativas < 600:
		tentativas += 1
		var x := rng.randf_range(-limite, limite)
		var z := rng.randf_range(-limite, limite)
		var b := GeradorPlaneta.bioma(x, z)
		if b != "campo" and b != "floresta":
			continue
		if Vector2(x, z).distance_to(spawn) < 12.0:
			continue
		if tem_santuario and Vector2(x, z).distance_to(pos_santuario) < 6.0:
			continue
		var mancha := MeshInstance3D.new()
		var caixa := BoxMesh.new()
		caixa.size = Vector3(rng.randf_range(4.0, 14.0), 0.02, rng.randf_range(4.0, 14.0))
		mancha.mesh = caixa
		mancha.material_override = Cfg.criar_material(cores_grama[rng.randi() % cores_grama.size()])
		mancha.position = Vector3(x, GeradorPlaneta.altura(x, z) + 0.011, z)
		mancha.rotation.y = rng.randf_range(0.0, TAU)
		add_child(mancha)
		colocadas += 1

	# Árvores (tronco + copa em cone com poucos lados).
	colocadas = 0
	tentativas = 0
	while colocadas < 220 and tentativas < 1500:
		tentativas += 1
		var x := rng.randf_range(-limite, limite)
		var z := rng.randf_range(-limite, limite)
		var b := GeradorPlaneta.bioma(x, z)
		var pode := false
		if b == "floresta":
			pode = true
		elif b == "campo" and rng.randf() < 0.15:
			pode = true
		if not pode:
			continue
		if Vector2(x, z).distance_to(spawn) < 12.0:
			continue
		if tem_santuario and Vector2(x, z).distance_to(pos_santuario) < 6.0:
			continue
		_criar_arvore(Vector3(x, GeradorPlaneta.altura(x, z), z), rng.randf_range(0.8, 1.4))
		colocadas += 1

	# Pedras (caixas cinzas giradas).
	colocadas = 0
	tentativas = 0
	while colocadas < 120 and tentativas < 800:
		tentativas += 1
		var x := rng.randf_range(-limite, limite)
		var z := rng.randf_range(-limite, limite)
		if GeradorPlaneta.altura(x, z) < 0.0:
			continue
		if Vector2(x, z).distance_to(spawn) < 10.0:
			continue
		if tem_santuario and Vector2(x, z).distance_to(pos_santuario) < 5.0:
			continue
		_criar_pedra(Vector3(x, GeradorPlaneta.altura(x, z), z), rng.randf_range(0.8, 2.2), rng.randf_range(0.0, TAU))
		colocadas += 1


# Um nó de coleta por profissão coletável, no bioma da profissão.
func _criar_nos_farm() -> void:
	var coletaveis := Profissoes.profissoes_coletaveis(dados_profissoes)
	for i in coletaveis.size():
		var prof: Dictionary = coletaveis[i]
		if str(prof.get("id", "")) == "pesca":
			continue
		var no := FarmNode.new() as StaticBody3D
		no.call("configurar", str(prof.get("id", "")), str(prof.get("nome", "")), Color(str(prof.get("cor", "8d8d95"))), float(prof.get("recarga", 20.0)))
		# Mapa procedural: cada nó nasce no bioma da profissão
		# (mineração na montanha, ervas na floresta...), não mais num
		# círculo ao redor do spawn.
		no.position = GeradorPlaneta.posicao_no_farm(str(prof.get("id", "")), areas_mundo, _seed_planeta())
		add_child(no)
		nos_farm.append(no)


# Pontos de pesca nos lagos gerados: Lago do Vale perto da cidade e
# Pântano Nebuloso na região de pântano. Se o gerador não devolver
# lagos, usa os pontos fixos antigos como fallback.
func _criar_pontos_pesca() -> void:
	var lagos: Array = dados_planeta.get("lagos", [])
	if lagos.is_empty():
		lagos = Pesca.pontos_pesca()
	for entrada in lagos:
		if not entrada is Dictionary:
			continue
		var ponto: Dictionary = entrada
		var no := PontoPesca.new() as StaticBody3D
		no.call("configurar",
			str(ponto.get("id", "")), str(ponto.get("nome", "")),
			str(ponto.get("tipo_ponto", "lago")),
			Color(str(ponto.get("cor", "3d8fd1"))),
			float(ponto.get("recarga", 18.0)),
			float(ponto.get("raio_agua", 4.0)))
		var px := 0.0
		var pz := 0.0
		if ponto.has("centro"):
			var c: Array = ponto.get("centro", [])
			if c.size() >= 2:
				px = float(c[0])
				pz = float(c[1])
		else:
			var p0: Vector3 = ponto.get("posicao", Vector3.ZERO)
			px = p0.x
			pz = p0.z
		no.position = Vector3(px, GeradorPlaneta.altura(px, pz), pz)
		add_child(no)
		pontos_pesca.append(no)


# Santuário da prece (Opção B): um altar na Floresta Sombria, no centro
# gerado da área. A posição é determinística pela seed do planeta.
func _criar_santuarios() -> void:
	var area_floresta: Dictionary = {}
	for entrada in areas_mundo:
		if entrada is Dictionary and str(entrada.get("id", "")) == Prece.AREA_ID:
			area_floresta = entrada
			break
	for dados in Prece.santuarios():
		var no := Santuario.new() as StaticBody3D
		no.call("configurar", dados)
		no.position = _posicao_santuario(area_floresta)
		add_child(no)
		santuarios.append(no)


func _posicao_santuario(area: Dictionary) -> Vector3:
	var centro := Vector2.ZERO
	var raio := 45.0
	if not area.is_empty():
		var c: Array = area.get("centro", [])
		if c.size() >= 2:
			centro = Vector2(float(c[0]), float(c[1]))
		raio = float(area.get("raio", 45.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = absi(_seed_planeta()) + absi(hash(str(Prece.SANTUARIO_ID)))
	for _tentativa in 60:
		var angulo := rng.randf_range(0.0, TAU)
		var distancia := rng.randf_range(8.0, raio * 0.55)
		var x := centro.x + cos(angulo) * distancia
		var z := centro.y + sin(angulo) * distancia
		var h := GeradorPlaneta.altura(x, z)
		if h >= 0.5:
			return Vector3(x, h, z)
	var x_final := centro.x
	var z_final := centro.y
	return Vector3(x_final, GeradorPlaneta.altura(x_final, z_final), z_final)


# --- Cidade inicial (mapa procedural, Opção B) ---

func _criar_cidade() -> void:
	var cidade_dados: Dictionary = dados_planeta.get("cidade", {})
	if cidade_dados.is_empty():
		return
	var no := Cidade.new() as StaticBody3D
	no.call("configurar", cidade_dados)
	var centro: Array = cidade_dados.get("centro", [])
	if centro.size() < 2:
		return
	var x := float(centro[0])
	var z := float(centro[1])
	no.position = Vector3(x, GeradorPlaneta.altura(x, z), z)
	add_child(no)
	cidades_mundo.append(no)


# Altar da Ascensão (Marco 22): fica na praça, ao norte da prefeitura.
func _criar_altar_ascensao() -> void:
	var cidade_dados: Dictionary = dados_planeta.get("cidade", {})
	if cidade_dados.is_empty():
		return
	var centro: Array = cidade_dados.get("centro", [])
	if centro.size() < 2:
		return
	var x := float(centro[0])
	var z := float(centro[1]) + 7.5
	var no := AltarAscensao.new()
	no.position = Vector3(x, GeradorPlaneta.altura(x, z), z)
	add_child(no)
	altar_ascensao = no


# Estátua da Ascensão (Marco 22): recriada do save na praça, ao sul.
func _criar_estatua_ascensao() -> void:
	if not Ascensao.concluida(personagem):
		return
	var cidade_dados: Dictionary = dados_planeta.get("cidade", {})
	if cidade_dados.is_empty():
		return
	var centro: Array = cidade_dados.get("centro", [])
	if centro.size() < 2:
		return
	var x := float(centro[0])
	var z := float(centro[1]) - 7.5
	var no := EstatuaAscensao.new()
	no.call(
		"configurar",
		str(personagem.get("nome", "Herói")),
		str(personagem.get("raca", "")),
		Ascensao.deus_nome(personagem, dados_deuses)
	)
	no.position = Vector3(x, GeradorPlaneta.altura(x, z), z)
	add_child(no)
	estatua_ascensao = no


# Base do jogador (Marco 19): fica no platô da cidade inicial, a leste,
# dentro do raio achatado de 20 m. Casa + cerca + 4 canteiros.
func _criar_base() -> void:
	var cidade_dados: Dictionary = dados_planeta.get("cidade", {})
	if cidade_dados.is_empty():
		return
	var centro: Array = cidade_dados.get("centro", [])
	if centro.size() < 2:
		return
	var x := float(centro[0]) + 15.0
	var z := float(centro[1]) + 10.0
	var no := BaseFazenda.new()
	no.position = Vector3(x, GeradorPlaneta.altura(x, z), z)
	add_child(no)
	base_mundo = no
	no.call("atualizar", personagem, Time.get_unix_time_from_system())


# Coletores do reino (Marco 23): pequenos NPCs ao redor da base do Deus.
# O visual é recriado a partir do save; a produção fica em reino_system.gd.
func _criar_coletores_mundo() -> void:
	for no in coletores_mundo:
		if is_instance_valid(no):
			no.queue_free()
	coletores_mundo.clear()
	if not is_instance_valid(base_mundo):
		return
	var lista := Reino.lista_coletores(personagem)
	if lista.is_empty():
		return
	var origem: Vector3 = base_mundo.global_position
	for i in lista.size():
		var entrada: Variant = lista[i]
		if not entrada is Dictionary:
			continue
		var c: Dictionary = entrada
		var tipo := Reino.coletor_tipo(dados_coletores, str(c.get("tipo", "")))
		if tipo.is_empty():
			continue
		var no := ColetorNPC.new()
		no.call("configurar", tipo, i)
		var angulo := TAU * float(i) / float(maxi(1, lista.size())) + PI * 0.25
		var raio := 4.2 + 0.5 * float(i % 2)
		var x := origem.x + cos(angulo) * raio
		var z := origem.z + sin(angulo) * raio
		no.position = Vector3(x, GeradorPlaneta.altura(x, z), z)
		add_child(no)
		coletores_mundo.append(no)


func _sincronizar_coletores_mundo() -> void:
	_criar_coletores_mundo()


# Servos divinos (Marco 25A): NPCs criados pela árvore dos deuses. Ficam ao
# redor da base e concedem bônus de farm e forja.
func _criar_servos_mundo() -> void:
	for no in servos_mundo:
		if is_instance_valid(no):
			no.queue_free()
	servos_mundo.clear()
	if not is_instance_valid(base_mundo):
		return
	var lista := GodTree.lista_servos(personagem)
	if lista.is_empty():
		return
	var origem: Vector3 = base_mundo.global_position
	for i in lista.size():
		var entrada: Variant = lista[i]
		if not entrada is Dictionary:
			continue
		var servo: Dictionary = entrada
		var no := ServoDivino.new()
		no.call("configurar", servo, i)
		var angulo := TAU * float(i) / float(maxi(1, lista.size())) + PI
		var raio := 3.4
		var x := origem.x + cos(angulo) * raio
		var z := origem.z + sin(angulo) * raio
		no.position = Vector3(x, GeradorPlaneta.altura(x, z), z)
		add_child(no)
		servos_mundo.append(no)


func _sincronizar_servos_mundo() -> void:
	_criar_servos_mundo()


# Sala de Log (Marco 20): fica a oeste da cidade, espelhando a base a leste.
# É uma sala aberta com um diorama giratório do mundo e o registro público.
func _criar_sala_log() -> void:
	var cidade_dados: Dictionary = dados_planeta.get("cidade", {})
	if cidade_dados.is_empty():
		return
	var centro: Array = cidade_dados.get("centro", [])
	if centro.size() < 2:
		return
	var x := float(centro[0]) - 15.0
	var z := float(centro[1]) + 10.0
	var no := SalaLog.new()
	no.position = Vector3(x, GeradorPlaneta.altura(x, z), z)
	add_child(no)
	sala_log_mundo = no


# Cria os NPCs da cidade inicial ao redor da praça, fora do raio da
# prefeitura para o E continuar abrindo a cidade quando o jogador está nela.
func _criar_npcs() -> void:
	var cidade_dados: Dictionary = dados_planeta.get("cidade", {})
	if cidade_dados.is_empty():
		return
	var centro: Array = cidade_dados.get("centro", [])
	if centro.size() < 2:
		return
	var cidade_id := str(cidade_dados.get("id", ""))
	var base_x := float(centro[0])
	var base_z := float(centro[1])
	for dados in NPCSystem.da_cidade(dados_npcs, cidade_id):
		if not dados is Dictionary:
			continue
		var no := NPC.new() as Node3D
		no.call("configurar", dados)
		var rel: Array = dados.get("posicao", [0.0, 0.0])
		var x := base_x + (float(rel[0]) if rel.size() > 0 else 0.0)
		var z := base_z + (float(rel[1]) if rel.size() > 1 else 0.0)
		no.position = Vector3(x, GeradorPlaneta.altura(x, z), z)
		add_child(no)
		npcs_mundo.append(no)


func _npc_proximo() -> Node:
	if not is_instance_valid(jogador_atual):
		return null
	var melhor: Node = null
	var melhor_distancia := 3.0
	for npc in npcs_mundo:
		if not is_instance_valid(npc):
			continue
		var distancia := jogador_atual.global_position.distance_to(npc.global_position)
		if distancia < melhor_distancia:
			melhor = npc
			melhor_distancia = distancia
	return melhor


func _cidade_proxima() -> Node:
	if not is_instance_valid(jogador_atual):
		return null
	var melhor: Node = null
	var melhor_distancia := 3.4
	for cidade in cidades_mundo:
		if not is_instance_valid(cidade):
			continue
		var distancia := jogador_atual.global_position.distance_to(cidade.global_position)
		if distancia < melhor_distancia:
			melhor = cidade
			melhor_distancia = distancia
	return melhor


func _abrir_cidade(cidade: Node) -> void:
	if _cidade_aberta or not is_instance_valid(cidade):
		return
	_cidade_atual = cidade
	_cidade_aberta = true
	# Reabrir a prefeitura sempre começa nela, nunca nos serviços.
	_mercado_aberto = false
	_treinador_aberto = false
	_estabulo_aberto = false
	if painel_mercado != null:
		painel_mercado.visible = false
	if painel_treinador != null:
		painel_treinador.visible = false
	if painel_estabulo != null:
		painel_estabulo.visible = false
	if painel_cidade != null:
		painel_cidade.visible = true
	_atualizar_botoes_cidade(cidade)
	if rotulo_cidade != null:
		rotulo_cidade.text = str(cidade.call("texto_painel"))
	_aplicar_bloqueio_e_rotulos(true)
	if jogador_atual != null:
		jogador_atual.call("definir_olhar_para", cidade.global_position + Vector3(0.0, 1.5, 0.0))
	if camera_rig != null:
		camera_rig.call("entrar_zoom_perfil")
	if rotulo_interacao != null:
		rotulo_interacao.text = ""


func _fechar_cidade() -> void:
	if not _cidade_aberta:
		return
	_cidade_aberta = false
	_cidade_atual = null
	_mercado_aberto = false
	_treinador_aberto = false
	_estabulo_aberto = false
	if painel_mercado != null:
		painel_mercado.visible = false
	if painel_treinador != null:
		painel_treinador.visible = false
	if painel_estabulo != null:
		painel_estabulo.visible = false
	if painel_cidade != null:
		painel_cidade.visible = false
	# Se outro painel já abriu por cima (C/K/I/P), o zoom de perfil é
	# dele — só devolve o zoom quando não há mais painel aberto.
	if camera_rig != null and not _algum_painel_aberto():
		camera_rig.call("sair_zoom_perfil")
	if jogador_atual != null:
		jogador_atual.call("limpar_olhar")
	_aplicar_bloqueio_e_rotulos(_algum_painel_aberto())


# --- Base e farm (Marco 19) ---

func _base_proxima() -> Node:
	if not is_instance_valid(jogador_atual) or not is_instance_valid(base_mundo):
		return null
	var distancia := jogador_atual.global_position.distance_to(base_mundo.global_position)
	return base_mundo if distancia < 4.6 else null


func _abrir_base() -> void:
	if _base_aberta or not is_instance_valid(base_mundo):
		return
	_base_aberta = true
	if painel_base != null:
		painel_base.visible = true
	if rotulo_base_aviso != null:
		rotulo_base_aviso.text = ""
	_atualizar_painel_base()
	_atualizar_base_visual()
	_aplicar_bloqueio_e_rotulos(true)
	if jogador_atual != null:
		jogador_atual.call("definir_olhar_para", base_mundo.global_position + Vector3(0.0, 1.5, 0.0))
	if camera_rig != null:
		camera_rig.call("entrar_zoom_base")
	if rotulo_interacao != null:
		rotulo_interacao.text = ""


func _fechar_base() -> void:
	if not _base_aberta:
		return
	_base_aberta = false
	if painel_base != null:
		painel_base.visible = false
	# Se outro painel já abriu por cima (C/K/I/P), o zoom é dele.
	if camera_rig != null and not _algum_painel_aberto():
		camera_rig.call("sair_zoom_base")
	if jogador_atual != null:
		jogador_atual.call("limpar_olhar")
	_aplicar_bloqueio_e_rotulos(_algum_painel_aberto())


# --- Sala de Log (Marco 20) ---

func _sala_log_proxima() -> Node:
	if not is_instance_valid(jogador_atual) or not is_instance_valid(sala_log_mundo):
		return null
	var distancia := jogador_atual.global_position.distance_to(sala_log_mundo.global_position)
	return sala_log_mundo if distancia < 4.6 else null


func _abrir_log() -> void:
	if _log_aberta or not is_instance_valid(sala_log_mundo):
		return
	_log_aberta = true
	if painel_log != null:
		painel_log.visible = true
	if rotulo_log_aviso != null:
		rotulo_log_aviso.text = ""
	_atualizar_painel_log()
	_aplicar_bloqueio_e_rotulos(true)
	if jogador_atual != null:
		jogador_atual.call("definir_olhar_para", sala_log_mundo.global_position + Vector3(0.0, 1.5, 0.0))
	if camera_rig != null:
		camera_rig.call("entrar_zoom_log", sala_log_mundo.call("posicao_diorama"))
	if rotulo_interacao != null:
		rotulo_interacao.text = ""


func _fechar_log() -> void:
	if not _log_aberta:
		return
	_log_aberta = false
	if painel_log != null:
		painel_log.visible = false
	# Se outro painel já abriu por cima (C/K/I/P), o zoom é dele.
	if camera_rig != null and not _algum_painel_aberto():
		camera_rig.call("sair_zoom_log")
	if jogador_atual != null:
		jogador_atual.call("limpar_olhar")
	_aplicar_bloqueio_e_rotulos(_algum_painel_aberto())


# Mostra só os botões dos serviços que esta cidade realmente oferece.
func _atualizar_botoes_cidade(cidade: Node) -> void:
	var servicos: Array = []
	if is_instance_valid(cidade):
		var valor: Variant = cidade.get("servicos")
		if valor is Array:
			servicos = valor
	if botao_mercado != null:
		botao_mercado.visible = servicos.has("mercado")
	if botao_treinador != null:
		botao_treinador.visible = servicos.has("treinador_profissao")
	if botao_estabulo != null:
		botao_estabulo.visible = servicos.has("estabulo")


# Painel da prefeitura: nome, povo, serviços. Fase 1 é só texto.
func _criar_painel_cidade(camada: CanvasLayer) -> void:
	painel_cidade = PanelContainer.new()
	painel_cidade.anchor_left = 0.0
	painel_cidade.anchor_top = 0.0
	painel_cidade.anchor_right = 0.0
	painel_cidade.anchor_bottom = 1.0
	painel_cidade.offset_left = 18.0
	painel_cidade.offset_right = 388.0
	painel_cidade.offset_top = 92.0
	painel_cidade.offset_bottom = -18.0
	painel_cidade.custom_minimum_size = Vector2(370.0, 0.0)
	painel_cidade.visible = false
	camada.add_child(painel_cidade)

	var rolagem := ScrollContainer.new()
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rolagem.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	painel_cidade.add_child(rolagem)

	var coluna := VBoxContainer.new()
	coluna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	coluna.add_theme_constant_override("separation", 8)
	rolagem.add_child(coluna)

	var titulo := Label.new()
	titulo.text = "Prefeitura"
	titulo.add_theme_font_size_override("font_size", 22)
	coluna.add_child(titulo)

	rotulo_cidade = Label.new()
	rotulo_cidade.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coluna.add_child(rotulo_cidade)

	botao_mercado = Button.new()
	botao_mercado.text = "Abrir mercado"
	botao_mercado.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	botao_mercado.pressed.connect(_abrir_mercado)
	coluna.add_child(botao_mercado)

	botao_treinador = Button.new()
	botao_treinador.text = "Abrir treinador de profissão"
	botao_treinador.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	botao_treinador.pressed.connect(_abrir_treinador)
	coluna.add_child(botao_treinador)

	botao_estabulo = Button.new()
	botao_estabulo.text = "Abrir estábulo"
	botao_estabulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	botao_estabulo.pressed.connect(_abrir_estabulo)
	coluna.add_child(botao_estabulo)

	var dica := Label.new()
	dica.text = "Feche com E, ou abra C/K/I/P."
	dica.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coluna.add_child(dica)


# --- Cidade viva: NPCs, diálogos e missões (Marco 16) ---

func _abrir_npc(npc: Node) -> void:
	if _npc_aberto or not is_instance_valid(npc):
		return
	_npc_atual = npc
	_npc_aberto = true
	# Um NPC sempre abre por cima da prefeitura/serviços.
	_cidade_aberta = false
	_mercado_aberto = false
	_treinador_aberto = false
	_estabulo_aberto = false
	if painel_cidade != null:
		painel_cidade.visible = false
	if painel_mercado != null:
		painel_mercado.visible = false
	if painel_treinador != null:
		painel_treinador.visible = false
	if painel_estabulo != null:
		painel_estabulo.visible = false
	if painel_npc != null:
		painel_npc.visible = true
	if rotulo_npc_aviso != null:
		rotulo_npc_aviso.text = ""
	_atualizar_painel_npc()
	_aplicar_bloqueio_e_rotulos(true)
	if jogador_atual != null:
		jogador_atual.call("definir_olhar_para", npc.global_position + Vector3(0.0, 1.4, 0.0))
	if camera_rig != null:
		camera_rig.call("entrar_zoom_perfil")
	if rotulo_interacao != null:
		rotulo_interacao.text = ""


func _fechar_npc() -> void:
	if not _npc_aberto:
		return
	_npc_aberto = false
	_npc_atual = null
	if painel_npc != null:
		painel_npc.visible = false
	if camera_rig != null and not _algum_painel_aberto():
		camera_rig.call("sair_zoom_perfil")
	if jogador_atual != null:
		jogador_atual.call("limpar_olhar")
	_aplicar_bloqueio_e_rotulos(_algum_painel_aberto())


func _criar_painel_npc(camada: CanvasLayer) -> void:
	painel_npc = PanelContainer.new()
	painel_npc.anchor_left = 0.5
	painel_npc.anchor_right = 0.5
	painel_npc.anchor_top = 0.0
	painel_npc.anchor_bottom = 1.0
	painel_npc.offset_left = -360.0
	painel_npc.offset_right = 360.0
	painel_npc.offset_top = 92.0
	painel_npc.offset_bottom = -18.0
	painel_npc.custom_minimum_size = Vector2(720.0, 0.0)
	painel_npc.visible = false
	camada.add_child(painel_npc)

	var rolagem := ScrollContainer.new()
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rolagem.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	painel_npc.add_child(rolagem)

	var coluna := VBoxContainer.new()
	coluna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	coluna.add_theme_constant_override("separation", 8)
	rolagem.add_child(coluna)

	rotulo_npc_nome = Label.new()
	rotulo_npc_nome.add_theme_font_size_override("font_size", 22)
	coluna.add_child(rotulo_npc_nome)

	rotulo_npc_dialogo = Label.new()
	rotulo_npc_dialogo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coluna.add_child(rotulo_npc_dialogo)

	var separador := HSeparator.new()
	coluna.add_child(separador)

	var titulo_missoes := Label.new()
	titulo_missoes.text = "Missões"
	titulo_missoes.add_theme_font_size_override("font_size", 18)
	coluna.add_child(titulo_missoes)

	lista_missoes_npc = VBoxContainer.new()
	lista_missoes_npc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista_missoes_npc.add_theme_constant_override("separation", 6)
	coluna.add_child(lista_missoes_npc)

	rotulo_npc_aviso = Label.new()
	rotulo_npc_aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rotulo_npc_aviso.add_theme_color_override("font_color", Color("ffe08a"))
	coluna.add_child(rotulo_npc_aviso)

	var dica := Label.new()
	dica.text = "Feche com E. As missões de abate contam só vitórias no mundo."
	dica.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coluna.add_child(dica)


func _atualizar_painel_npc() -> void:
	if not is_instance_valid(_npc_atual):
		return
	if rotulo_npc_nome != null:
		rotulo_npc_nome.text = "%s — %s" % [
			str(_npc_atual.get("nome_npc")), str(_npc_atual.get("cargo"))
		]
	if rotulo_npc_dialogo != null:
		rotulo_npc_dialogo.text = "%s\n\n%s" % [
			str(_npc_atual.get("saudacao")), str(_npc_atual.get("dialogo"))
		]
	if lista_missoes_npc == null:
		return
	for filho in lista_missoes_npc.get_children():
		filho.queue_free()
	var ids: Array = _npc_atual.get("missoes")
	for chave in ids:
		var missao_id := str(chave)
		var missao := Missoes.obter(dados_missoes, missao_id)
		if missao.is_empty():
			continue
		var estado := Missoes.estado(personagem, dados_missoes, missao_id)
		var titulo := Label.new()
		titulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		titulo.text = "%s — %s\n%s" % [
			str(missao.get("titulo", missao_id)),
			Missoes.texto_objetivo(personagem, missao, catalogo_itens),
			str(missao.get("descricao", ""))
		]
		lista_missoes_npc.add_child(titulo)
		var botao := Button.new()
		botao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		match estado:
			"disponivel":
				botao.text = "Aceitar missão"
				botao.pressed.connect(_ao_aceitar_missao.bind(missao_id))
			"ativa":
				botao.text = "Em andamento"
				botao.disabled = true
			"pronta":
				botao.text = "Entregar missão"
				botao.pressed.connect(_ao_entregar_missao.bind(missao_id))
			_:
				botao.text = "Concluída"
				botao.disabled = true
		lista_missoes_npc.add_child(botao)


func _ao_aceitar_missao(missao_id: String) -> void:
	var resultado := Missoes.aceitar(personagem, dados_missoes, missao_id)
	if rotulo_npc_aviso != null:
		rotulo_npc_aviso.text = str(resultado.get("texto", ""))
	if bool(resultado.get("ok", false)):
		_registrar_log("missoes", str(resultado.get("texto", "")))
	_atualizar_painel_npc()
	_atualizar_hud_missao()
	_salvar_personagem()


func _ao_entregar_missao(missao_id: String) -> void:
	var resultado := Missoes.entregar(personagem, dados_missoes, missao_id, catalogo_itens)
	if rotulo_npc_aviso != null:
		rotulo_npc_aviso.text = str(resultado.get("texto", ""))
	if bool(resultado.get("ok", false)):
		_registrar_log("missoes", str(resultado.get("texto", "")))
	_atualizar_painel_npc()
	_atualizar_hud_missao()
	_atualizar_hud_progresso()
	_atualizar_hud_gloria()
	_atualizar_inventario()
	_salvar_personagem()


func _atualizar_hud_missao() -> void:
	if rotulo_missao == null:
		return
	if personagem.is_empty():
		rotulo_missao.text = ""
		return
	rotulo_missao.text = Missoes.texto_hud(personagem, dados_missoes, catalogo_itens)


# --- Mercado da cidade (Marco 18) ---

func _abrir_mercado() -> void:
	if not _cidade_aberta or _mercado_aberto:
		return
	_mercado_aberto = true
	if painel_cidade != null:
		painel_cidade.visible = false
	if painel_mercado != null:
		painel_mercado.visible = true
	if rotulo_mercado_aviso != null:
		rotulo_mercado_aviso.text = ""
	_atualizar_mercado()
	if rotulo_interacao != null:
		rotulo_interacao.text = ""


func _fechar_mercado() -> void:
	if not _mercado_aberto:
		return
	_mercado_aberto = false
	if painel_mercado != null:
		painel_mercado.visible = false
	if _cidade_aberta:
		if painel_cidade != null:
			painel_cidade.visible = true
		if rotulo_cidade != null and is_instance_valid(_cidade_atual):
			rotulo_cidade.text = str(_cidade_atual.call("texto_painel"))
		_atualizar_hud_progresso()
	else:
		_aplicar_bloqueio_e_rotulos(_algum_painel_aberto())


# Painel do mercado: duas colunas, comprar à esquerda e vender à direita.
func _criar_painel_mercado(camada: CanvasLayer) -> void:
	painel_mercado = PanelContainer.new()
	painel_mercado.anchor_left = 0.5
	painel_mercado.anchor_right = 0.5
	painel_mercado.anchor_top = 0.5
	painel_mercado.anchor_bottom = 0.5
	painel_mercado.offset_left = -430.0
	painel_mercado.offset_right = 430.0
	painel_mercado.offset_top = -300.0
	painel_mercado.offset_bottom = 300.0
	painel_mercado.custom_minimum_size = Vector2(860.0, 600.0)
	painel_mercado.visible = false
	camada.add_child(painel_mercado)

	var margem := MarginContainer.new()
	margem.add_theme_constant_override("margin_left", 18)
	margem.add_theme_constant_override("margin_right", 18)
	margem.add_theme_constant_override("margin_top", 12)
	margem.add_theme_constant_override("margin_bottom", 12)
	painel_mercado.add_child(margem)

	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 8)
	margem.add_child(coluna)

	var titulo := Label.new()
	titulo.text = "Mercado de Vale do Início"
	titulo.add_theme_font_size_override("font_size", 22)
	coluna.add_child(titulo)

	rotulo_mercado_ouro = Label.new()
	rotulo_mercado_ouro.text = "Ouro: 0"
	coluna.add_child(rotulo_mercado_ouro)

	rotulo_mercado_aviso = Label.new()
	rotulo_mercado_aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coluna.add_child(rotulo_mercado_aviso)

	var colunas := HBoxContainer.new()
	colunas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	colunas.add_theme_constant_override("separation", 16)
	coluna.add_child(colunas)

	# Coluna de compra.
	var compra := VBoxContainer.new()
	compra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	compra.size_flags_vertical = Control.SIZE_EXPAND_FILL
	colunas.add_child(compra)
	var titulo_compra := Label.new()
	titulo_compra.text = "Comprar"
	titulo_compra.add_theme_font_size_override("font_size", 18)
	compra.add_child(titulo_compra)
	var rolagem_compra := ScrollContainer.new()
	rolagem_compra.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rolagem_compra.size_flags_vertical = Control.SIZE_EXPAND_FILL
	compra.add_child(rolagem_compra)
	lista_mercado_compra = VBoxContainer.new()
	lista_mercado_compra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista_mercado_compra.add_theme_constant_override("separation", 4)
	rolagem_compra.add_child(lista_mercado_compra)

	# Coluna de venda.
	var venda := VBoxContainer.new()
	venda.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	venda.size_flags_vertical = Control.SIZE_EXPAND_FILL
	colunas.add_child(venda)
	var titulo_venda := Label.new()
	titulo_venda.text = "Vender"
	titulo_venda.add_theme_font_size_override("font_size", 18)
	venda.add_child(titulo_venda)
	var rolagem_venda := ScrollContainer.new()
	rolagem_venda.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rolagem_venda.size_flags_vertical = Control.SIZE_EXPAND_FILL
	venda.add_child(rolagem_venda)
	lista_mercado_venda = VBoxContainer.new()
	lista_mercado_venda.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista_mercado_venda.add_theme_constant_override("separation", 4)
	rolagem_venda.add_child(lista_mercado_venda)

	var botao_sair := Button.new()
	botao_sair.text = "Voltar à prefeitura (E)"
	botao_sair.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	botao_sair.pressed.connect(_fechar_mercado)
	coluna.add_child(botao_sair)


func _atualizar_mercado() -> void:
	if lista_mercado_compra == null or lista_mercado_venda == null:
		return
	for filho in lista_mercado_compra.get_children():
		filho.queue_free()
	for filho in lista_mercado_venda.get_children():
		filho.queue_free()
	var saldo := Mercado.ouro(personagem)
	if rotulo_mercado_ouro != null:
		var desconto := roundi(Mercado.desconto_negociacao(personagem) * 100.0)
		rotulo_mercado_ouro.text = "Ouro: %d  |  Glória: %d  |  Negociação: -%d%% (Carisma)" % [
			saldo, Gloria.gloria(personagem), desconto
		]

	for entrada in Mercado.estoque(catalogo_itens, personagem, true):
		var item_id := str(entrada.get("item_id", ""))
		var preco := int(entrada.get("preco", 0))
		var botao := Button.new()
		botao.text = "Comprar %s — %d ouro" % [str(entrada.get("nome", item_id)), preco]
		botao.tooltip_text = str(entrada.get("descricao", ""))
		botao.alignment = HORIZONTAL_ALIGNMENT_LEFT
		botao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		botao.disabled = saldo < preco
		botao.pressed.connect(_ao_comprar.bind(item_id))
		lista_mercado_compra.add_child(botao)

	var itens := SistemaInventario.listar_itens(personagem, catalogo_itens)
	if itens.is_empty():
		var vazio := Label.new()
		vazio.text = "Mochila vazia."
		lista_mercado_venda.add_child(vazio)
	else:
		for item in itens:
			var item_id := str(item.get("id", ""))
			var preco := Mercado.preco_venda(item)
			var botao := Button.new()
			botao.text = "Vender 1× %s (×%d) — %d ouro" % [
				str(item.get("nome", item_id)), int(item.get("quantidade", 0)), preco
			]
			botao.tooltip_text = str(item.get("descricao", ""))
			botao.alignment = HORIZONTAL_ALIGNMENT_LEFT
			botao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			botao.pressed.connect(_ao_vender.bind(item_id))
			lista_mercado_venda.add_child(botao)


func _ao_comprar(item_id: String) -> void:
	if not _mercado_aberto:
		return
	var resultado := Mercado.comprar(personagem, item_id, catalogo_itens, 1, true)
	if rotulo_mercado_aviso != null:
		rotulo_mercado_aviso.text = str(resultado.get("texto", ""))
		rotulo_mercado_aviso.add_theme_color_override(
			"font_color", Color("9fe6b0") if bool(resultado.get("ok", false)) else Color("ff9b9b")
		)
	if bool(resultado.get("ok", false)):
		_registrar_log("mercado", str(resultado.get("texto", "")))
		_atualizar_mercado()
		_atualizar_inventario()
		_atualizar_hud_progresso()
		_salvar_personagem()


func _ao_vender(item_id: String) -> void:
	if not _mercado_aberto:
		return
	var resultado := Mercado.vender(personagem, item_id, catalogo_itens)
	if rotulo_mercado_aviso != null:
		rotulo_mercado_aviso.text = str(resultado.get("texto", ""))
		rotulo_mercado_aviso.add_theme_color_override(
			"font_color", Color("9fe6b0") if bool(resultado.get("ok", false)) else Color("ff9b9b")
		)
	if bool(resultado.get("ok", false)):
		_registrar_log("mercado", str(resultado.get("texto", "")))
		_atualizar_mercado()
		_atualizar_inventario()
		_atualizar_hud_progresso()
		_salvar_personagem()


# --- Treinador de Profissão (Marco 19) ---

func _abrir_treinador() -> void:
	if not _cidade_aberta or _treinador_aberto:
		return
	_treinador_aberto = true
	if painel_cidade != null:
		painel_cidade.visible = false
	if painel_treinador != null:
		painel_treinador.visible = true
	if rotulo_treinador_aviso != null:
		rotulo_treinador_aviso.text = ""
	_atualizar_treinador()
	if rotulo_interacao != null:
		rotulo_interacao.text = ""


func _fechar_treinador() -> void:
	if not _treinador_aberto:
		return
	_treinador_aberto = false
	if painel_treinador != null:
		painel_treinador.visible = false
	if _cidade_aberta:
		if painel_cidade != null:
			painel_cidade.visible = true
		if rotulo_cidade != null and is_instance_valid(_cidade_atual):
			rotulo_cidade.text = str(_cidade_atual.call("texto_painel"))
		_atualizar_hud_progresso()
	else:
		_aplicar_bloqueio_e_rotulos(_algum_painel_aberto())


func _criar_painel_treinador(camada: CanvasLayer) -> void:
	painel_treinador = PanelContainer.new()
	painel_treinador.anchor_left = 0.5
	painel_treinador.anchor_right = 0.5
	painel_treinador.anchor_top = 0.5
	painel_treinador.anchor_bottom = 0.5
	painel_treinador.offset_left = -380.0
	painel_treinador.offset_right = 380.0
	painel_treinador.offset_top = -290.0
	painel_treinador.offset_bottom = 290.0
	painel_treinador.custom_minimum_size = Vector2(760.0, 580.0)
	painel_treinador.visible = false
	camada.add_child(painel_treinador)

	var margem := MarginContainer.new()
	margem.add_theme_constant_override("margin_left", 18)
	margem.add_theme_constant_override("margin_right", 18)
	margem.add_theme_constant_override("margin_top", 12)
	margem.add_theme_constant_override("margin_bottom", 12)
	painel_treinador.add_child(margem)

	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 8)
	margem.add_child(coluna)

	var titulo := Label.new()
	titulo.text = "Treinador de Profissão"
	titulo.add_theme_font_size_override("font_size", 22)
	coluna.add_child(titulo)

	rotulo_treinador_info = Label.new()
	rotulo_treinador_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coluna.add_child(rotulo_treinador_info)

	rotulo_treinador_aviso = Label.new()
	rotulo_treinador_aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coluna.add_child(rotulo_treinador_aviso)

	var rolagem := ScrollContainer.new()
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	coluna.add_child(rolagem)

	lista_treinador = VBoxContainer.new()
	lista_treinador.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista_treinador.add_theme_constant_override("separation", 8)
	rolagem.add_child(lista_treinador)

	var botao_sair := Button.new()
	botao_sair.text = "Voltar à prefeitura (E)"
	botao_sair.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	botao_sair.pressed.connect(_fechar_treinador)
	coluna.add_child(botao_sair)


func _atualizar_treinador() -> void:
	if lista_treinador == null or rotulo_treinador_info == null:
		return
	for filho in lista_treinador.get_children():
		filho.queue_free()
	if personagem.is_empty():
		rotulo_treinador_info.text = "Crie um personagem para treinar profissões."
		return

	var raca_id := str(personagem.get("raca_id", ""))
	var bloco := Profissoes.bloco_raca(dados_profissoes, raca_id)
	var principal := str(bloco.get("principal", ""))
	var secundaria := str(bloco.get("secundaria", ""))
	var nome_principal := str(Profissoes.obter_profissao(dados_profissoes, principal).get("nome", "—"))
	var nome_secundaria := str(Profissoes.obter_profissao(dados_profissoes, secundaria).get("nome", "—"))
	var povo := ""
	var povo_principal := ""
	var povo_secundaria := ""
	if is_instance_valid(_cidade_atual):
		povo = str(_cidade_atual.get("raca_povo"))
		var bloco_povo := Profissoes.bloco_raca(dados_profissoes, povo)
		povo_principal = str(Profissoes.obter_profissao(dados_profissoes, str(bloco_povo.get("principal", ""))).get("nome", "—"))
		povo_secundaria = str(Profissoes.obter_profissao(dados_profissoes, str(bloco_povo.get("secundaria", ""))).get("nome", "—"))
	rotulo_treinador_info.text = "Povo da cidade: %s — principal: %s, secundária: %s\nSua raça: %s — principal: %s, secundária: %s\nOuro: %d  |  Glória: %d  |  Cada nível dá +5%% de coleta e +0,5%% de achado raro. Treinar custa ouro." % [
		povo, povo_principal, povo_secundaria,
		str(personagem.get("raca", raca_id)), nome_principal, nome_secundaria,
		Mercado.ouro(personagem), Gloria.gloria(personagem)
	]

	var saldo := Mercado.ouro(personagem)
	for entrada in dados_profissoes.get("profissoes", []):
		if not entrada is Dictionary:
			continue
		var prof: Dictionary = entrada
		if not bool(prof.get("coletavel", false)):
			continue
		var prof_id := str(prof.get("id", ""))
		var nivel_atual := Treinador.nivel(personagem, prof_id)
		var linha := VBoxContainer.new()
		linha.add_theme_constant_override("separation", 2)

		var nome := Label.new()
		nome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nome.text = "%s — %s" % [
			str(prof.get("nome", prof_id)),
			Profissoes.texto_afinidade(dados_profissoes, raca_id, prof_id)
		]
		nome.add_theme_color_override("font_color", Profissoes.cor_afinidade(dados_profissoes, raca_id, prof_id))
		linha.add_child(nome)

		var progresso := Label.new()
		progresso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		progresso.text = Treinador.texto_progresso(personagem, prof_id)
		progresso.add_theme_color_override("font_color", Color("c8d6c0"))
		linha.add_child(progresso)

		if nivel_atual >= Treinador.NIVEL_MAX:
			var maximo := Label.new()
			maximo.text = "Nível máximo alcançado."
			maximo.add_theme_color_override("font_color", Color("9fe6b0"))
			linha.add_child(maximo)
		else:
			var custo := Treinador.custo_treino(nivel_atual)
			var ganho := Treinador.xp_treino(nivel_atual)
			var botao := Button.new()
			botao.text = "Treinar — %d ouro (+%d XP)" % [custo, ganho]
			botao.alignment = HORIZONTAL_ALIGNMENT_LEFT
			botao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			botao.disabled = saldo < custo
			botao.pressed.connect(_ao_treinar.bind(prof_id))
			linha.add_child(botao)

		lista_treinador.add_child(linha)


func _ao_treinar(prof_id: String) -> void:
	if not _treinador_aberto:
		return
	var resultado := Treinador.treinar(personagem, prof_id, dados_profissoes)
	if rotulo_treinador_aviso != null:
		rotulo_treinador_aviso.text = str(resultado.get("texto", ""))
		rotulo_treinador_aviso.add_theme_color_override(
			"font_color", Color("9fe6b0") if bool(resultado.get("ok", false)) else Color("ff9b9b")
		)
	if bool(resultado.get("ok", false)):
		_registrar_log("profissoes", str(resultado.get("texto", "")))
		_atualizar_treinador()
		_atualizar_painel_profissoes()
		_atualizar_hud_progresso()
		_salvar_personagem()


# --- Estábulo e montaria (Marco 20) ---

func _abrir_estabulo() -> void:
	if not _cidade_aberta or _estabulo_aberto:
		return
	_estabulo_aberto = true
	if painel_cidade != null:
		painel_cidade.visible = false
	if painel_estabulo != null:
		painel_estabulo.visible = true
	if rotulo_estabulo_aviso != null:
		rotulo_estabulo_aviso.text = ""
	_atualizar_estabulo()
	if rotulo_interacao != null:
		rotulo_interacao.text = ""


func _fechar_estabulo() -> void:
	if not _estabulo_aberto:
		return
	_estabulo_aberto = false
	if painel_estabulo != null:
		painel_estabulo.visible = false
	if _cidade_aberta:
		if painel_cidade != null:
			painel_cidade.visible = true
		if rotulo_cidade != null and is_instance_valid(_cidade_atual):
			rotulo_cidade.text = str(_cidade_atual.call("texto_painel"))
		_atualizar_hud_progresso()
	else:
		_aplicar_bloqueio_e_rotulos(_algum_painel_aberto())


func _criar_painel_estabulo(camada: CanvasLayer) -> void:
	painel_estabulo = PanelContainer.new()
	painel_estabulo.anchor_left = 0.5
	painel_estabulo.anchor_right = 0.5
	painel_estabulo.anchor_top = 0.5
	painel_estabulo.anchor_bottom = 0.5
	painel_estabulo.offset_left = -350.0
	painel_estabulo.offset_right = 350.0
	painel_estabulo.offset_top = -270.0
	painel_estabulo.offset_bottom = 270.0
	painel_estabulo.custom_minimum_size = Vector2(700.0, 540.0)
	painel_estabulo.visible = false
	camada.add_child(painel_estabulo)

	var margem := MarginContainer.new()
	margem.add_theme_constant_override("margin_left", 18)
	margem.add_theme_constant_override("margin_right", 18)
	margem.add_theme_constant_override("margin_top", 12)
	margem.add_theme_constant_override("margin_bottom", 12)
	painel_estabulo.add_child(margem)

	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 8)
	margem.add_child(coluna)

	var titulo := Label.new()
	titulo.text = "Estábulo"
	titulo.add_theme_font_size_override("font_size", 22)
	coluna.add_child(titulo)

	rotulo_estabulo_info = Label.new()
	rotulo_estabulo_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coluna.add_child(rotulo_estabulo_info)

	rotulo_estabulo_aviso = Label.new()
	rotulo_estabulo_aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coluna.add_child(rotulo_estabulo_aviso)

	var rolagem := ScrollContainer.new()
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	coluna.add_child(rolagem)

	lista_estabulo = VBoxContainer.new()
	lista_estabulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista_estabulo.add_theme_constant_override("separation", 10)
	rolagem.add_child(lista_estabulo)

	var botao_sair := Button.new()
	botao_sair.text = "Voltar à prefeitura (E)"
	botao_sair.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	botao_sair.pressed.connect(_fechar_estabulo)
	coluna.add_child(botao_sair)


func _atualizar_estabulo() -> void:
	if lista_estabulo == null or rotulo_estabulo_info == null:
		return
	for filho in lista_estabulo.get_children():
		filho.queue_free()
	if personagem.is_empty():
		rotulo_estabulo_info.text = "Crie um personagem para comprar montarias."
		return

	var nome_cidade := "a cidade"
	if is_instance_valid(_cidade_atual):
		nome_cidade = str(_cidade_atual.get("nome_cidade"))
	var nome_ativa := Montaria.nome_ativa(personagem, dados_montarias)
	if nome_ativa.is_empty():
		nome_ativa = "nenhuma"
	rotulo_estabulo_info.text = "Estábulo de %s  |  Ouro: %d  |  Glória: %d  |  Montaria ativa: %s\nCompre uma montaria para andar mais rápido. A primeira comprada já fica ativa." % [
		nome_cidade, Mercado.ouro(personagem), Gloria.gloria(personagem), nome_ativa
	]

	var saldo := Mercado.ouro(personagem)
	var ativa := Montaria.ativa(personagem)
	for entrada in dados_montarias.get("montarias", []):
		if not entrada is Dictionary:
			continue
		var montaria: Dictionary = entrada
		var montaria_id := str(montaria.get("id", ""))
		var preco := int(montaria.get("preco", 0))
		var linha := VBoxContainer.new()
		linha.add_theme_constant_override("separation", 2)

		var nome := Label.new()
		nome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nome.text = "%s — velocidade ×%.2f" % [
			str(montaria.get("nome", montaria_id)), float(montaria.get("velocidade", 1.0))
		]
		nome.add_theme_font_size_override("font_size", 16)
		linha.add_child(nome)

		var descricao := Label.new()
		descricao.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		descricao.text = str(montaria.get("descricao", ""))
		descricao.add_theme_color_override("font_color", Color("c8d6c0"))
		linha.add_child(descricao)

		if Montaria.possui(personagem, montaria_id):
			if ativa == montaria_id:
				var rotulo_ativa := Label.new()
				rotulo_ativa.text = "Montaria ativa."
				rotulo_ativa.add_theme_color_override("font_color", Color("9fe6b0"))
				linha.add_child(rotulo_ativa)
			else:
				var botao_usar := Button.new()
				botao_usar.text = "Usar esta montaria"
				botao_usar.alignment = HORIZONTAL_ALIGNMENT_LEFT
				botao_usar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				botao_usar.pressed.connect(_ao_usar_montaria.bind(montaria_id))
				linha.add_child(botao_usar)
		else:
			var botao_comprar := Button.new()
			botao_comprar.text = "Comprar — %d ouro" % preco
			botao_comprar.alignment = HORIZONTAL_ALIGNMENT_LEFT
			botao_comprar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			botao_comprar.disabled = saldo < preco
			botao_comprar.pressed.connect(_ao_comprar_montaria.bind(montaria_id))
			linha.add_child(botao_comprar)

		lista_estabulo.add_child(linha)


func _ao_comprar_montaria(montaria_id: String) -> void:
	if not _estabulo_aberto:
		return
	var resultado := Montaria.comprar(personagem, montaria_id, dados_montarias)
	if rotulo_estabulo_aviso != null:
		rotulo_estabulo_aviso.text = str(resultado.get("texto", ""))
		rotulo_estabulo_aviso.add_theme_color_override(
			"font_color", Color("9fe6b0") if bool(resultado.get("ok", false)) else Color("ff9b9b")
		)
	if bool(resultado.get("ok", false)):
		_registrar_log("montaria", str(resultado.get("texto", "")))
		_atualizar_estabulo()
		_atualizar_hud_montaria()
		_atualizar_hud_progresso()
		_salvar_personagem()


func _ao_usar_montaria(montaria_id: String) -> void:
	if not _estabulo_aberto:
		return
	var resultado := Montaria.definir_ativa(personagem, montaria_id, dados_montarias)
	if rotulo_estabulo_aviso != null:
		rotulo_estabulo_aviso.text = str(resultado.get("texto", ""))
		rotulo_estabulo_aviso.add_theme_color_override(
			"font_color", Color("9fe6b0") if bool(resultado.get("ok", false)) else Color("ff9b9b")
		)
	if bool(resultado.get("ok", false)):
		_registrar_log("montaria", str(resultado.get("texto", "")))
		_atualizar_estabulo()
		_atualizar_hud_montaria()
		_aplicar_montaria_ativa()
		_salvar_personagem()


# Liga/desliga a montaria com M, desde que não haja painel ou minijogo ativo.
func _alternar_montaria() -> void:
	if personagem.is_empty():
		return
	if _algum_painel_aberto() or _minigame_ativo or _pesca_estado != "livre" or _prece_estado != "livre":
		return
	if _montaria_montada:
		_desmontar()
	else:
		_montar()


func _montar() -> void:
	var montaria_id := Montaria.ativa(personagem)
	if montaria_id.is_empty():
		_mostrar_mensagem_farm("Nenhuma montaria ativa. Visite o estábulo na cidade.", Color("ffd8a8"))
		return
	if not Montaria.possui(personagem, montaria_id):
		_mostrar_mensagem_farm("Você ainda não comprou essa montaria.", Color("ffd8a8"))
		return
	_montaria_montada = true
	_aplicar_montaria_ativa()
	_atualizar_hud_montaria()
	_mostrar_mensagem_farm(
		"Montou %s (×%.2f). E desmonta." % [
			Montaria.nome_ativa(personagem, dados_montarias),
			Montaria.multiplicador_velocidade(personagem, dados_montarias)
		],
		Color("9fe6b0")
	)


func _desmontar() -> void:
	if not _montaria_montada:
		return
	_montaria_montada = false
	if is_instance_valid(jogador_atual):
		jogador_atual.set("multiplicador_montaria", 1.0)
		jogador_atual.call("definir_montaria", false)
	_atualizar_hud_montaria()
	_mostrar_mensagem_farm("Desmontou.", Color("c8d6c0"))


func _aplicar_montaria_ativa() -> void:
	if not _montaria_montada or not is_instance_valid(jogador_atual):
		return
	jogador_atual.set("multiplicador_montaria", Montaria.multiplicador_velocidade(personagem, dados_montarias))
	jogador_atual.call("definir_montaria", true, Montaria.cor_ativa(personagem, dados_montarias))


func _atualizar_hud_montaria() -> void:
	if rotulo_montaria == null:
		return
	if personagem.is_empty():
		rotulo_montaria.text = ""
		return
	var nome := Montaria.nome_ativa(personagem, dados_montarias)
	if nome.is_empty():
		rotulo_montaria.text = "Montaria: nenhuma — visite o estábulo"
	elif _montaria_montada:
		rotulo_montaria.text = "Montaria: %s (×%.2f) — montada (M desmonta)" % [
			nome, Montaria.multiplicador_velocidade(personagem, dados_montarias)
		]
	else:
		rotulo_montaria.text = "Montaria: %s (×%.2f) — M monta" % [
			nome, Montaria.multiplicador_velocidade(personagem, dados_montarias)
		]


func _atualizar_hud_gloria() -> void:
	if rotulo_gloria == null:
		return
	if personagem.is_empty():
		rotulo_gloria.text = ""
		return
	rotulo_gloria.text = Gloria.texto(personagem)


func _criar_arvore(posicao: Vector3, escala: float) -> void:
	var arvore := StaticBody3D.new()
	arvore.collision_layer = Cfg.CAMADA_OBSTACULOS
	arvore.collision_mask = 0
	arvore.position = posicao
	arvore.scale = Vector3.ONE * escala
	add_child(arvore)

	var tronco := MeshInstance3D.new()
	var cil_tronco := CylinderMesh.new()
	cil_tronco.top_radius = 0.2
	cil_tronco.bottom_radius = 0.3
	cil_tronco.height = 1.2
	cil_tronco.radial_segments = 6
	cil_tronco.rings = 1
	tronco.mesh = cil_tronco
	tronco.material_override = Cfg.criar_material(Color("7a4e2d"))
	tronco.position.y = 0.6
	arvore.add_child(tronco)

	var copa := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 1.4
	cone.height = 3.0
	cone.radial_segments = 6
	cone.rings = 1
	copa.mesh = cone
	copa.material_override = Cfg.criar_material(Color("2f6b3a"))
	copa.position.y = 2.6
	arvore.add_child(copa)

	var colisao := CollisionShape3D.new()
	var forma := CylinderShape3D.new()
	forma.radius = 0.4
	forma.height = 3.0
	colisao.shape = forma
	colisao.position.y = 1.5
	arvore.add_child(colisao)


func _criar_pedra(posicao: Vector3, tamanho: float, giro: float) -> void:
	var pedra := StaticBody3D.new()
	pedra.collision_layer = Cfg.CAMADA_OBSTACULOS
	pedra.collision_mask = 0
	pedra.position = posicao + Vector3(0.0, tamanho * 0.4, 0.0)
	pedra.rotation.y = giro
	add_child(pedra)

	var dimensoes := Vector3(tamanho, tamanho * 0.8, tamanho * 1.2)
	var malha := MeshInstance3D.new()
	var caixa := BoxMesh.new()
	caixa.size = dimensoes
	malha.mesh = caixa
	malha.material_override = Cfg.criar_material(Color("8d8d95"))
	pedra.add_child(malha)

	var colisao := CollisionShape3D.new()
	var forma := BoxShape3D.new()
	forma.size = dimensoes
	colisao.shape = forma
	pedra.add_child(colisao)


func _criar_jogador() -> CharacterBody3D:
	var jogador := JogadorScript.new() as CharacterBody3D
	jogador.position = _posicao_inicial
	jogador.set("posicao_inicial", _posicao_inicial)
	jogador.set("genero_visual", str(personagem.get("genero", "Masculino")))
	jogador.set("raca_visual", str(personagem.get("raca_id", "humanos")))
	jogador.set("multiplicador_velocidade", SistemaRacas.multiplicador_velocidade(str(personagem.get("raca_id", ""))))
	add_child(jogador)
	return jogador


func _criar_camera(jogador: Node3D) -> void:
	var rig := CameraScript.new() as Node3D
	rig.set("alvo", jogador)        # Define o alvo antes de entrar na árvore
	add_child(rig)
	camera_rig = rig


# Texto de ajuda no canto da tela.
func _criar_hud() -> void:
	var camada := CanvasLayer.new()
	add_child(camada)
	var resumo := Label.new()
	if personagem.is_empty():
		resumo.text = "Personagem: ainda não criado"
	else:
		resumo.text = "%s — %s (%s)" % [
			str(personagem.get("nome", "")),
			str(personagem.get("raca", "")),
			str(personagem.get("genero", ""))
		]
	resumo.position = Vector2(12.0, 10.0)
	resumo.add_theme_color_override("font_outline_color", Color.BLACK)
	resumo.add_theme_constant_override("outline_size", 6)
	camada.add_child(resumo)

	var texto := Label.new()
	texto.text = "WASD: mover  |  Clique: andar  |  E: interagir/desafiar  |  F: atacar no mundo  |  C/K/I/P: painéis  |  M: montaria  |  L: nave (Deus)  |  N: masmorra  |  B: combate  |  V: super velocidade (teste)  |  Roda: zoom"
	texto.position = Vector2(12.0, 34.0)
	texto.add_theme_color_override("font_outline_color", Color.BLACK)
	texto.add_theme_constant_override("outline_size", 6)
	camada.add_child(texto)

	rotulo_progresso = Label.new()
	rotulo_progresso.position = Vector2(12.0, 58.0)
	rotulo_progresso.add_theme_color_override("font_outline_color", Color.BLACK)
	rotulo_progresso.add_theme_constant_override("outline_size", 6)
	camada.add_child(rotulo_progresso)

	# Aviso do nó mais próximo e resultado da última coleta.
	rotulo_interacao = Label.new()
	rotulo_interacao.position = Vector2(12.0, 82.0)
	rotulo_interacao.add_theme_color_override("font_outline_color", Color.BLACK)
	rotulo_interacao.add_theme_constant_override("outline_size", 6)
	camada.add_child(rotulo_interacao)

	rotulo_mensagem_farm = Label.new()
	rotulo_mensagem_farm.position = Vector2(12.0, 106.0)
	rotulo_mensagem_farm.add_theme_color_override("font_outline_color", Color.BLACK)
	rotulo_mensagem_farm.add_theme_constant_override("outline_size", 6)
	camada.add_child(rotulo_mensagem_farm)

	# Marco 47: HUD do combate em tempo real no mundo aberto.
	rotulo_combate_acao = Label.new()
	rotulo_combate_acao.visible = false
	rotulo_combate_acao.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rotulo_combate_acao.anchor_left = 0.5
	rotulo_combate_acao.anchor_right = 0.5
	rotulo_combate_acao.offset_left = -330.0
	rotulo_combate_acao.offset_right = 330.0
	rotulo_combate_acao.offset_top = 150.0
	rotulo_combate_acao.offset_bottom = 220.0
	rotulo_combate_acao.add_theme_font_size_override("font_size", 16)
	rotulo_combate_acao.add_theme_color_override("font_color", Color("ffe1a8"))
	rotulo_combate_acao.add_theme_color_override("font_outline_color", Color.BLACK)
	rotulo_combate_acao.add_theme_constant_override("outline_size", 7)
	camada.add_child(rotulo_combate_acao)

	# Marco 15: nome da área atual no canto superior direito.
	rotulo_area = Label.new()
	rotulo_area.text = "Área: …"
	rotulo_area.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	rotulo_area.anchor_left = 1.0
	rotulo_area.anchor_right = 1.0
	rotulo_area.offset_left = -460.0
	rotulo_area.offset_right = -16.0
	rotulo_area.offset_top = 10.0
	rotulo_area.offset_bottom = 40.0
	rotulo_area.add_theme_color_override("font_outline_color", Color.BLACK)
	rotulo_area.add_theme_constant_override("outline_size", 6)
	camada.add_child(rotulo_area)

	# Estado da prece: bênção/maldição ativa, no canto superior direito.
	rotulo_bencao = Label.new()
	rotulo_bencao.text = ""
	rotulo_bencao.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	rotulo_bencao.anchor_left = 1.0
	rotulo_bencao.anchor_right = 1.0
	rotulo_bencao.offset_left = -620.0
	rotulo_bencao.offset_right = -16.0
	rotulo_bencao.offset_top = 42.0
	rotulo_bencao.offset_bottom = 72.0
	rotulo_bencao.add_theme_color_override("font_outline_color", Color.BLACK)
	rotulo_bencao.add_theme_constant_override("outline_size", 6)
	camada.add_child(rotulo_bencao)

	# Marco 35: fichas de estado (ícone + nome + tempo) logo abaixo da prece.
	# A barra se esconde sozinha quando não há nenhum estado ativo.
	barra_estados = BarraEstados.new()
	barra_estados.name = "BarraEstados"
	barra_estados.anchor_left = 1.0
	barra_estados.anchor_right = 1.0
	barra_estados.offset_left = -660.0
	barra_estados.offset_right = -16.0
	barra_estados.offset_top = 74.0
	barra_estados.offset_bottom = 102.0
	barra_estados.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	barra_estados.mouse_filter = Control.MOUSE_FILTER_IGNORE
	barra_estados.visible = false
	camada.add_child(barra_estados)

	# Estábulo (Marco 20): montaria ativa, no canto superior direito.
	rotulo_montaria = Label.new()
	rotulo_montaria.text = ""
	rotulo_montaria.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	rotulo_montaria.anchor_left = 1.0
	rotulo_montaria.anchor_right = 1.0
	rotulo_montaria.offset_left = -620.0
	rotulo_montaria.offset_right = -16.0
	rotulo_montaria.offset_top = 74.0
	rotulo_montaria.offset_bottom = 104.0
	rotulo_montaria.add_theme_color_override("font_outline_color", Color.BLACK)
	rotulo_montaria.add_theme_constant_override("outline_size", 6)
	camada.add_child(rotulo_montaria)

	# Glória (Marco 20B): moeda premium no canto superior direito.
	rotulo_gloria = Label.new()
	rotulo_gloria.text = "Glória: 0"
	rotulo_gloria.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	rotulo_gloria.anchor_left = 1.0
	rotulo_gloria.anchor_right = 1.0
	rotulo_gloria.offset_left = -620.0
	rotulo_gloria.offset_right = -16.0
	rotulo_gloria.offset_top = 106.0
	rotulo_gloria.offset_bottom = 136.0
	rotulo_gloria.add_theme_color_override("font_outline_color", Color.BLACK)
	rotulo_gloria.add_theme_constant_override("outline_size", 6)
	camada.add_child(rotulo_gloria)

	# Reino do Deus (Marco 23): atalho e resumo no canto superior direito.
	rotulo_reino_hud = Label.new()
	rotulo_reino_hud.text = ""
	rotulo_reino_hud.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	rotulo_reino_hud.anchor_left = 1.0
	rotulo_reino_hud.anchor_right = 1.0
	rotulo_reino_hud.offset_left = -620.0
	rotulo_reino_hud.offset_right = -16.0
	rotulo_reino_hud.offset_top = 138.0
	rotulo_reino_hud.offset_bottom = 286.0
	rotulo_reino_hud.add_theme_color_override("font_outline_color", Color.BLACK)
	rotulo_reino_hud.add_theme_constant_override("outline_size", 6)
	camada.add_child(rotulo_reino_hud)

	# Marcos 70–79: relógio, clima, eventos e tutorial no HUD.
	rotulo_mundo_hud = Label.new()
	rotulo_mundo_hud.text = ""
	rotulo_mundo_hud.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	rotulo_mundo_hud.anchor_left = 1.0
	rotulo_mundo_hud.anchor_right = 1.0
	rotulo_mundo_hud.offset_left = -620.0
	rotulo_mundo_hud.offset_right = -16.0
	rotulo_mundo_hud.offset_top = 292.0
	rotulo_mundo_hud.offset_bottom = 430.0
	rotulo_mundo_hud.add_theme_color_override("font_outline_color", Color.BLACK)
	rotulo_mundo_hud.add_theme_constant_override("outline_size", 6)
	camada.add_child(rotulo_mundo_hud)

	# Missão ativa (Marco 16): primeira missão e progresso, à esquerda.
	rotulo_missao = Label.new()
	rotulo_missao.text = ""
	rotulo_missao.position = Vector2(12.0, 130.0)
	rotulo_missao.add_theme_color_override("font_outline_color", Color.BLACK)
	rotulo_missao.add_theme_constant_override("outline_size", 6)
	camada.add_child(rotulo_missao)

	dados_habilidades = SistemaHabilidades.carregar_dados()
	catalogo_itens = SistemaInventario.carregar_catalogo()
	# Marcos 32-37: o que o jogador já carrega entra no codex e o modelo
	# recebe as peças equipadas assim que o jogador existe na cena.
	Codex.sincronizar_inventario(personagem, catalogo_itens, dados_codex)
	_atualizar_visual_equipamento()
	_criar_ficha(camada)
	_criar_painel_habilidades(camada)
	_criar_painel_inventario(camada)
	_criar_painel_profissoes(camada)
	_criar_painel_minigame(camada)
	_criar_painel_pesca(camada)
	_criar_painel_prece(camada)
	_criar_painel_cidade(camada)
	_criar_painel_npc(camada)
	_criar_painel_mercado(camada)
	_criar_painel_treinador(camada)
	_criar_painel_estabulo(camada)
	_criar_painel_base(camada)
	_criar_painel_log(camada)
	_criar_painel_ascensao(camada)
	_criar_painel_reino(camada)
	_atualizar_hud_montaria()
	_atualizar_hud_gloria()
	_atualizar_hud_reino()
	_atualizar_hud_mundo()


# Ficha simples para consultar os atributos e gastar pontos recebidos por nível.
func _criar_ficha(camada: CanvasLayer) -> void:
	painel_ficha = PanelContainer.new()
	painel_ficha.anchor_left = 0.0
	painel_ficha.anchor_top = 0.0
	painel_ficha.anchor_right = 0.0
	painel_ficha.anchor_bottom = 1.0
	painel_ficha.offset_left = 18.0
	painel_ficha.offset_right = 388.0
	painel_ficha.offset_top = 92.0
	painel_ficha.offset_bottom = -18.0
	painel_ficha.custom_minimum_size = Vector2(370.0, 0.0)
	painel_ficha.visible = false
	camada.add_child(painel_ficha)

	# Rolagem vertical: em telas baixas a ficha continua acessível e nunca
	# estica o painel para fora da tela.
	var rolagem_ficha := ScrollContainer.new()
	rolagem_ficha.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rolagem_ficha.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rolagem_ficha.size_flags_vertical = Control.SIZE_EXPAND_FILL
	painel_ficha.add_child(rolagem_ficha)

	var coluna := VBoxContainer.new()
	coluna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	coluna.add_theme_constant_override("separation", 8)
	rolagem_ficha.add_child(coluna)

	var titulo := Label.new()
	titulo.text = "Ficha do personagem (C)"
	titulo.add_theme_font_size_override("font_size", 20)
	coluna.add_child(titulo)

	rotulo_ficha = Label.new()
	rotulo_ficha.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coluna.add_child(rotulo_ficha)

	var titulo_atributos := Label.new()
	titulo_atributos.text = "Atributos — o + deixa o ponto na prévia"
	coluna.add_child(titulo_atributos)

	lista_atributos = VBoxContainer.new()
	lista_atributos.add_theme_constant_override("separation", 4)
	coluna.add_child(lista_atributos)

	rotulo_pendentes = Label.new()
	rotulo_pendentes.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coluna.add_child(rotulo_pendentes)

	var linha_confirmar := HBoxContainer.new()
	linha_confirmar.add_theme_constant_override("separation", 8)
	coluna.add_child(linha_confirmar)
	botao_confirmar_pontos = Button.new()
	botao_confirmar_pontos.text = "Confirmar pontos"
	botao_confirmar_pontos.custom_minimum_size.y = 36.0
	botao_confirmar_pontos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	botao_confirmar_pontos.pressed.connect(_confirmar_pontos_pendentes)
	linha_confirmar.add_child(botao_confirmar_pontos)
	botao_cancelar_pontos = Button.new()
	botao_cancelar_pontos.text = "Cancelar"
	botao_cancelar_pontos.custom_minimum_size.y = 36.0
	botao_cancelar_pontos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	botao_cancelar_pontos.pressed.connect(_cancelar_pontos_pendentes)
	linha_confirmar.add_child(botao_cancelar_pontos)

	# Redistribuição paga (Marco 21): devolve todos os pontos por ouro.
	rotulo_redistribuir = Label.new()
	rotulo_redistribuir.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coluna.add_child(rotulo_redistribuir)
	botao_redistribuir = Button.new()
	botao_redistribuir.text = "Redistribuir pontos"
	botao_redistribuir.custom_minimum_size.y = 36.0
	botao_redistribuir.pressed.connect(_ao_redistribuir_pontos)
	coluna.add_child(botao_redistribuir)
	rotulo_ficha_aviso = Label.new()
	rotulo_ficha_aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coluna.add_child(rotulo_ficha_aviso)

	var dica := Label.new()
	dica.text = "Fechar a ficha confirma a prévia.  |  F5: salvar  |  F6/F7: XP de demonstração"
	dica.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coluna.add_child(dica)
	var botao_salvar := Button.new()
	botao_salvar.text = "Salvar jogo agora"
	botao_salvar.pressed.connect(_salvar_manualmente)
	coluna.add_child(botao_salvar)


# Árvore racial e escolha da classe no nível 10.
func _criar_painel_habilidades(camada: CanvasLayer) -> void:
	painel_habilidades = PanelContainer.new()
	painel_habilidades.anchor_left = 0.0
	painel_habilidades.anchor_top = 0.0
	painel_habilidades.anchor_right = 0.0
	painel_habilidades.anchor_bottom = 1.0
	painel_habilidades.offset_left = 18.0
	painel_habilidades.offset_top = 92.0
	painel_habilidades.offset_right = 518.0
	painel_habilidades.offset_bottom = -18.0
	painel_habilidades.custom_minimum_size = Vector2(500.0, 0.0)
	painel_habilidades.visible = false
	camada.add_child(painel_habilidades)

	# Uma única rolagem envolve todo o painel: nada estica para fora da tela.
	var rolagem := ScrollContainer.new()
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rolagem.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	painel_habilidades.add_child(rolagem)

	var coluna := VBoxContainer.new()
	coluna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	coluna.add_theme_constant_override("separation", 8)
	rolagem.add_child(coluna)
	var titulo := Label.new()
	titulo.text = "Habilidades (K)"
	titulo.add_theme_font_size_override("font_size", 22)
	coluna.add_child(titulo)

	rotulo_pontos_habilidade = Label.new()
	rotulo_pontos_habilidade.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coluna.add_child(rotulo_pontos_habilidade)
	rotulo_habilidade_inata = Label.new()
	rotulo_habilidade_inata.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coluna.add_child(rotulo_habilidade_inata)

	# Escolha do ramo no nível 30: fica no topo para não exigir rolagem.
	seletor_evolucao = OptionButton.new()
	seletor_evolucao.fit_to_longest_item = false
	seletor_evolucao.clip_text = true
	seletor_evolucao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	seletor_evolucao.visible = false
	seletor_evolucao.item_selected.connect(_ao_selecionar_evolucao)
	coluna.add_child(seletor_evolucao)
	botao_evoluir = Button.new()
	botao_evoluir.text = "Escolher este estágio"
	botao_evoluir.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	botao_evoluir.visible = false
	botao_evoluir.pressed.connect(_evoluir_classe)
	coluna.add_child(botao_evoluir)

	seletor_classe = OptionButton.new()
	seletor_classe.fit_to_longest_item = false
	seletor_classe.clip_text = true
	seletor_classe.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	seletor_classe.add_item("Selecione uma das 3 linhagens da raça")
	seletor_classe.set_item_metadata(0, "")
	seletor_classe.item_selected.connect(_ao_selecionar_classe)
	coluna.add_child(seletor_classe)
	botao_escolher_classe = Button.new()
	botao_escolher_classe.text = "Iniciar linhagem"
	botao_escolher_classe.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	botao_escolher_classe.pressed.connect(_escolher_classe)
	coluna.add_child(botao_escolher_classe)

	# Prévia da classe escolhida no seletor, antes de confirmar.
	rotulo_previa_classe = Label.new()
	rotulo_previa_classe.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rotulo_previa_classe.visible = false
	coluna.add_child(rotulo_previa_classe)

	rotulo_estado_classe = Label.new()
	rotulo_estado_classe.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coluna.add_child(rotulo_estado_classe)

	lista_habilidades = VBoxContainer.new()
	lista_habilidades.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista_habilidades.add_theme_constant_override("separation", 6)
	coluna.add_child(lista_habilidades)


func _criar_painel_inventario(camada: CanvasLayer) -> void:
	painel_inventario = PanelContainer.new()
	painel_inventario.anchor_left = 0.0
	painel_inventario.anchor_top = 0.0
	painel_inventario.anchor_right = 0.0
	painel_inventario.anchor_bottom = 1.0
	painel_inventario.offset_left = 18.0
	painel_inventario.offset_top = 92.0
	painel_inventario.offset_right = 638.0
	painel_inventario.offset_bottom = -18.0
	painel_inventario.custom_minimum_size = Vector2(620.0, 0.0)
	painel_inventario.visible = false
	camada.add_child(painel_inventario)

	var rolagem := ScrollContainer.new()
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rolagem.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	painel_inventario.add_child(rolagem)

	var coluna := VBoxContainer.new()
	coluna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	coluna.add_theme_constant_override("separation", 8)
	rolagem.add_child(coluna)
	var titulo := Label.new()
	titulo.text = "Inventário (I)"
	titulo.add_theme_font_size_override("font_size", 22)
	coluna.add_child(titulo)
	rotulo_contagem_itens = Label.new()
	rotulo_contagem_itens.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coluna.add_child(rotulo_contagem_itens)
	rotulo_aviso_inventario = Label.new()
	rotulo_aviso_inventario.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coluna.add_child(rotulo_aviso_inventario)

	# Marco 30: filtros por categoria. HFlowContainer quebra a linha em telas
	# menores sem esconder nenhum filtro.
	var rotulo_filtros := Label.new()
	rotulo_filtros.text = "Filtrar por categoria"
	coluna.add_child(rotulo_filtros)
	caixa_filtros_itens = HFlowContainer.new()
	caixa_filtros_itens.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	caixa_filtros_itens.add_theme_constant_override("h_separation", 6)
	caixa_filtros_itens.add_theme_constant_override("v_separation", 6)
	coluna.add_child(caixa_filtros_itens)
	_botoes_filtro_inventario.clear()
	for entrada in [
		["Todos", "todos"], ["Armas", "arma"], ["Armaduras", "armadura"],
		["Acessórios", "acessorio"], ["Consumíveis", "consumivel"],
		["Materiais", "material"], ["Ferramentas", "ferramenta"],
		["Achados", "achado"],
	]:
		var botao_filtro := Button.new()
		botao_filtro.text = str(entrada[0])
		botao_filtro.toggle_mode = true
		botao_filtro.button_pressed = str(entrada[1]) == _filtro_inventario
		botao_filtro.add_theme_font_size_override("font_size", 12)
		botao_filtro.pressed.connect(_ao_filtrar_inventario.bind(str(entrada[1])))
		caixa_filtros_itens.add_child(botao_filtro)
		_botoes_filtro_inventario[str(entrada[1])] = botao_filtro

	# Marco 30: ordenação sem sair do painel.
	var linha_ordem := HBoxContainer.new()
	linha_ordem.add_theme_constant_override("separation", 8)
	var rotulo_ordem := Label.new()
	rotulo_ordem.text = "Ordenar:"
	linha_ordem.add_child(rotulo_ordem)
	seletor_ordenacao_itens = OptionButton.new()
	seletor_ordenacao_itens.add_item("Nome", 0)
	seletor_ordenacao_itens.add_item("Raridade", 1)
	seletor_ordenacao_itens.add_item("Quantidade", 2)
	seletor_ordenacao_itens.add_item("Categoria", 3)
	seletor_ordenacao_itens.selected = _indice_ordenacao(_ordenacao_inventario)
	seletor_ordenacao_itens.item_selected.connect(_ao_ordenar_inventario)
	linha_ordem.add_child(seletor_ordenacao_itens)
	coluna.add_child(linha_ordem)

	lista_itens = VBoxContainer.new()
	lista_itens.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista_itens.add_theme_constant_override("separation", 10)
	coluna.add_child(lista_itens)

	var divisor := HSeparator.new()
	coluna.add_child(divisor)

	var titulo_mochila := Label.new()
	titulo_mochila.text = "Mochila"
	titulo_mochila.add_theme_font_size_override("font_size", 17)
	coluna.add_child(titulo_mochila)
	grade_itens = GridContainer.new()
	grade_itens.columns = 7
	grade_itens.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grade_itens.add_theme_constant_override("h_separation", 6)
	grade_itens.add_theme_constant_override("v_separation", 6)
	coluna.add_child(grade_itens)

	# Marco 31: detalhe do item selecionado, com comparação e botão de equipar.
	var painel_detalhe := PanelContainer.new()
	painel_detalhe.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	coluna.add_child(painel_detalhe)
	var margem := MarginContainer.new()
	margem.add_theme_constant_override("margin_left", 10)
	margem.add_theme_constant_override("margin_right", 10)
	margem.add_theme_constant_override("margin_top", 8)
	margem.add_theme_constant_override("margin_bottom", 8)
	painel_detalhe.add_child(margem)
	var coluna_detalhe := VBoxContainer.new()
	coluna_detalhe.add_theme_constant_override("separation", 6)
	margem.add_child(coluna_detalhe)
	rotulo_detalhe_item = Label.new()
	rotulo_detalhe_item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rotulo_detalhe_item.text = "Selecione um item da mochila para ver os detalhes."
	coluna_detalhe.add_child(rotulo_detalhe_item)
	botao_equipar_detalhe = Button.new()
	botao_equipar_detalhe.text = "Equipar item selecionado"
	botao_equipar_detalhe.visible = false
	botao_equipar_detalhe.pressed.connect(_ao_equipar_selecionado)
	coluna_detalhe.add_child(botao_equipar_detalhe)

	# Marco 33: conjuntos ativos no rodapé do inventário.
	var divisor_conjuntos := HSeparator.new()
	coluna.add_child(divisor_conjuntos)
	var titulo_conjuntos := Label.new()
	titulo_conjuntos.text = "Conjuntos e sinergias"
	titulo_conjuntos.add_theme_font_size_override("font_size", 17)
	coluna.add_child(titulo_conjuntos)
	rotulo_conjuntos = Label.new()
	rotulo_conjuntos.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coluna.add_child(rotulo_conjuntos)

	# Marco 34: baús, envio e retirada sem sair do inventário.
	var divisor_baus := HSeparator.new()
	coluna.add_child(divisor_baus)
	var titulo_baus := Label.new()
	titulo_baus.text = "Baús e logística"
	titulo_baus.add_theme_font_size_override("font_size", 17)
	coluna.add_child(titulo_baus)
	rotulo_armazenamento = Label.new()
	rotulo_armazenamento.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coluna.add_child(rotulo_armazenamento)
	var linha_baus := HFlowContainer.new()
	linha_baus.add_theme_constant_override("h_separation", 6)
	linha_baus.add_theme_constant_override("v_separation", 6)
	var botao_guardar := Button.new()
	botao_guardar.text = "Guardar selecionado (1) no baú da base"
	botao_guardar.pressed.connect(_ao_guardar_bau)
	linha_baus.add_child(botao_guardar)
	var botao_retirar := Button.new()
	botao_retirar.text = "Retirar último item do baú"
	botao_retirar.pressed.connect(_ao_retirar_bau)
	linha_baus.add_child(botao_retirar)
	var botao_transferir := Button.new()
	botao_transferir.text = "Transferir base → refúgio"
	botao_transferir.pressed.connect(_ao_transferir_bau)
	linha_baus.add_child(botao_transferir)
	coluna.add_child(linha_baus)


func _criar_painel_profissoes(camada: CanvasLayer) -> void:
	painel_profissoes = PanelContainer.new()
	painel_profissoes.anchor_left = 0.0
	painel_profissoes.anchor_top = 0.0
	painel_profissoes.anchor_right = 0.0
	painel_profissoes.anchor_bottom = 1.0
	painel_profissoes.offset_left = 18.0
	painel_profissoes.offset_top = 92.0
	painel_profissoes.offset_right = 518.0
	painel_profissoes.offset_bottom = -18.0
	painel_profissoes.custom_minimum_size = Vector2(500.0, 0.0)
	painel_profissoes.visible = false
	camada.add_child(painel_profissoes)

	var rolagem := ScrollContainer.new()
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rolagem.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	painel_profissoes.add_child(rolagem)

	var coluna := VBoxContainer.new()
	coluna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	coluna.add_theme_constant_override("separation", 8)
	rolagem.add_child(coluna)

	var titulo := Label.new()
	titulo.text = "Profissões (P)"
	titulo.add_theme_font_size_override("font_size", 22)
	coluna.add_child(titulo)

	rotulo_profissoes = Label.new()
	rotulo_profissoes.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coluna.add_child(rotulo_profissoes)

	lista_profissoes = VBoxContainer.new()
	lista_profissoes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista_profissoes.add_theme_constant_override("separation", 6)
	coluna.add_child(lista_profissoes)


# Marco 13A revisado: painel grande da barra de precisão da coleta.
func _criar_painel_minigame(camada: CanvasLayer) -> void:
	painel_minigame = PanelContainer.new()
	painel_minigame.anchor_left = 0.5
	painel_minigame.anchor_right = 0.5
	painel_minigame.anchor_top = 1.0
	painel_minigame.anchor_bottom = 1.0
	painel_minigame.offset_left = -410.0
	painel_minigame.offset_right = 410.0
	painel_minigame.offset_top = -270.0
	painel_minigame.offset_bottom = -24.0
	painel_minigame.custom_minimum_size = Vector2(800.0, 230.0)
	painel_minigame.visible = false
	camada.add_child(painel_minigame)

	var margem := MarginContainer.new()
	margem.add_theme_constant_override("margin_left", 18)
	margem.add_theme_constant_override("margin_right", 18)
	margem.add_theme_constant_override("margin_top", 12)
	margem.add_theme_constant_override("margin_bottom", 12)
	painel_minigame.add_child(margem)

	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 8)
	margem.add_child(coluna)

	rotulo_minigame_titulo = Label.new()
	rotulo_minigame_titulo.text = "Coleta"
	rotulo_minigame_titulo.add_theme_font_size_override("font_size", 22)
	coluna.add_child(rotulo_minigame_titulo)

	rotulo_minigame_tentativas = Label.new()
	rotulo_minigame_tentativas.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coluna.add_child(rotulo_minigame_tentativas)

	barra_minigame = FarmMinigameBar.new()
	barra_minigame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	coluna.add_child(barra_minigame)

	rotulo_minigame_resultado = Label.new()
	rotulo_minigame_resultado.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rotulo_minigame_resultado.text = "Pare a bolinha no centro para coletar. Os pontos +2 devolvem duas tentativas."
	coluna.add_child(rotulo_minigame_resultado)


# Painel da pesca: duas barras + progresso de captura.
func _criar_painel_pesca(camada: CanvasLayer) -> void:
	painel_pesca = PanelContainer.new()
	painel_pesca.anchor_left = 0.5
	painel_pesca.anchor_right = 0.5
	painel_pesca.anchor_top = 1.0
	painel_pesca.anchor_bottom = 1.0
	painel_pesca.offset_left = -410.0
	painel_pesca.offset_right = 410.0
	painel_pesca.offset_top = -380.0
	painel_pesca.offset_bottom = -24.0
	painel_pesca.custom_minimum_size = Vector2(800.0, 340.0)
	painel_pesca.visible = false
	camada.add_child(painel_pesca)

	var margem := MarginContainer.new()
	margem.add_theme_constant_override("margin_left", 18)
	margem.add_theme_constant_override("margin_right", 18)
	margem.add_theme_constant_override("margin_top", 12)
	margem.add_theme_constant_override("margin_bottom", 12)
	painel_pesca.add_child(margem)

	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 8)
	margem.add_child(coluna)

	rotulo_pesca_titulo = Label.new()
	rotulo_pesca_titulo.text = "Pesca"
	rotulo_pesca_titulo.add_theme_font_size_override("font_size", 22)
	coluna.add_child(rotulo_pesca_titulo)

	rotulo_pesca_estado = Label.new()
	rotulo_pesca_estado.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coluna.add_child(rotulo_pesca_estado)

	barra_pesca = BarraPescaDupla.new()
	barra_pesca.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	coluna.add_child(barra_pesca)


# Painel da prece: lista de oferendas do inventário e barra de canalização.
func _criar_painel_prece(camada: CanvasLayer) -> void:
	painel_prece = PanelContainer.new()
	painel_prece.anchor_left = 0.5
	painel_prece.anchor_right = 0.5
	painel_prece.anchor_top = 1.0
	painel_prece.anchor_bottom = 1.0
	painel_prece.offset_left = -410.0
	painel_prece.offset_right = 410.0
	painel_prece.offset_top = -450.0
	painel_prece.offset_bottom = -24.0
	painel_prece.custom_minimum_size = Vector2(800.0, 410.0)
	painel_prece.visible = false
	camada.add_child(painel_prece)

	var margem := MarginContainer.new()
	margem.add_theme_constant_override("margin_left", 18)
	margem.add_theme_constant_override("margin_right", 18)
	margem.add_theme_constant_override("margin_top", 12)
	margem.add_theme_constant_override("margin_bottom", 12)
	painel_prece.add_child(margem)

	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 7)
	margem.add_child(coluna)

	rotulo_prece_titulo = Label.new()
	rotulo_prece_titulo.text = "Prece — Deusa da Natureza"
	rotulo_prece_titulo.add_theme_font_size_override("font_size", 22)
	coluna.add_child(rotulo_prece_titulo)

	rotulo_prece_status = Label.new()
	rotulo_prece_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coluna.add_child(rotulo_prece_status)

	rotulo_prece_instrucao = Label.new()
	rotulo_prece_instrucao.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rotulo_prece_instrucao.text = "Escolha uma oferenda. Só itens de mana agradam a Deusa; os outros trazem maldição."
	coluna.add_child(rotulo_prece_instrucao)

	var rolagem := ScrollContainer.new()
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rolagem.custom_minimum_size = Vector2(0.0, 120.0)
	coluna.add_child(rolagem)

	lista_ofertas_prece = VBoxContainer.new()
	lista_ofertas_prece.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista_ofertas_prece.add_theme_constant_override("separation", 5)
	rolagem.add_child(lista_ofertas_prece)

	barra_prece = BarraPrece.new()
	barra_prece.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	barra_prece.visible = false
	coluna.add_child(barra_prece)

	rotulo_prece_resultado = Label.new()
	rotulo_prece_resultado.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coluna.add_child(rotulo_prece_resultado)

	var botao_sair := Button.new()
	botao_sair.text = "Sair do santuário (E)"
	botao_sair.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	botao_sair.pressed.connect(_fechar_prece)
	coluna.add_child(botao_sair)


# Lista os itens do inventário e marca o que é oferenda, o que é raro e o
# que é impróprio. O botão chama _ao_oferecer com o id do item.
func _atualizar_ofertas_prece() -> void:
	if lista_ofertas_prece == null:
		return
	for filho in lista_ofertas_prece.get_children():
		filho.queue_free()
	var itens := SistemaInventario.listar_itens(personagem, catalogo_itens)
	if itens.is_empty():
		var vazio := Label.new()
		vazio.text = "Inventário vazio. Colete mana na profissão Extração de Mana."
		lista_ofertas_prece.add_child(vazio)
		return
	var dev := Prece.devocao(personagem)
	for entrada in itens:
		var item_id := str(entrada.get("id", ""))
		var nome := str(entrada.get("nome", item_id))
		var quantidade := int(entrada.get("quantidade", 0))
		var oferta := Prece.oferta_por_item(item_id)
		var texto := ""
		var cor := Color("e8eef5")
		if oferta.is_empty():
			texto = "Oferecer 1× %s (×%d) — imprópria: maldição" % [nome, quantidade]
			cor = Color("ff9b9b")
		elif bool(oferta.get("rara", false)) and dev < Prece.DEVOCAO_MAXIMA:
			texto = "Oferecer 1× %s (×%d) — rara: precisa de devoção 5" % [nome, quantidade]
			cor = Color("ffd27a")
		else:
			texto = "Oferecer 1× %s (×%d) — %s" % [nome, quantidade, str(oferta.get("tier", "fraca"))]
			if bool(oferta.get("rara", false)):
				cor = Color("ffd23f")
			else:
				cor = Color("9fe6b0")
		var botao := Button.new()
		botao.text = texto
		botao.alignment = HORIZONTAL_ALIGNMENT_LEFT
		botao.add_theme_color_override("font_color", cor)
		botao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		botao.pressed.connect(_ao_oferecer.bind(item_id))
		lista_ofertas_prece.add_child(botao)


func _atualizar_estado_prece() -> void:
	if not personagem.is_empty():
		Prece.limpar_expirados(personagem)
	if rotulo_prece_status != null:
		rotulo_prece_status.text = Prece.texto_status(personagem)
	if rotulo_bencao != null:
		rotulo_bencao.text = Prece.texto_estado_curto(personagem)
	if barra_estados != null:
		barra_estados.call("atualizar", personagem)


# C abre/fecha a ficha; F6 concede XP para visualizar o sistema antes do combate.
func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey:
		return
	# A canalização é segurar/soltar: o release precisa ser lido mesmo sem
	# o evento de press. Só E, Espaço e Enter valem para o ritual.
	if _prece_estado == "canalizando":
		if event.keycode == KEY_E or event.keycode == KEY_SPACE or event.keycode == KEY_ENTER:
			if not event.pressed and not event.echo:
				_soltar_canalizacao()
			get_viewport().set_input_as_handled()
		return
	if not event.pressed or event.echo:
		return
	# Abrir um painel de aba fecha o Reino antes, para os zooms não se misturarem.
	if _reino_aberto and event.keycode in [KEY_C, KEY_K, KEY_I, KEY_P]:
		_fechar_reino()
	if event.keycode == KEY_C:
		_alternar_ficha()
		get_viewport().set_input_as_handled()
	elif event.keycode == KEY_K:
		_alternar_habilidades()
		get_viewport().set_input_as_handled()
	elif event.keycode == KEY_I:
		_alternar_inventario()
		get_viewport().set_input_as_handled()
	elif event.keycode == KEY_P:
		_alternar_profissoes()
		get_viewport().set_input_as_handled()
	elif event.keycode == KEY_F:
		# Marco 47: ataque do hack-and-slash. Só vale durante o combate no mundo.
		if _acao_ativa and not _algum_painel_aberto():
			_atacar_combate_acao()
		get_viewport().set_input_as_handled()
	elif event.keycode == KEY_E:
		if _prece_estado == "pronta":
			_iniciar_canalizacao()
		elif _prece_estado != "livre":
			_fechar_prece()
		elif _treinador_aberto:
			_fechar_treinador()
		elif _estabulo_aberto:
			_fechar_estabulo()
		elif _base_aberta:
			_fechar_base()
		elif _log_aberta:
			_fechar_log()
		elif _ascensao_aberta:
			_fechar_ascensao()
		elif _reino_aberto:
			_fechar_reino()
		elif _mercado_aberto:
			_fechar_mercado()
		elif _npc_aberto:
			_fechar_npc()
		elif _cidade_aberta:
			_fechar_cidade()
		elif _montaria_montada:
			_desmontar()
		elif _pesca_estado == "mordida":
			_fisgar()
		elif _pesca_estado == "luta":
			if barra_pesca != null:
				barra_pesca.call("puxar")
		elif _minigame_ativo:
			_parar_minigame()
		else:
			_ao_pressionar_coletar()
		get_viewport().set_input_as_handled()
	elif event.keycode == KEY_SPACE or event.keycode == KEY_ENTER:
		if _prece_estado == "pronta":
			_iniciar_canalizacao()
		elif _pesca_estado == "mordida":
			_fisgar()
		elif _pesca_estado == "luta":
			if barra_pesca != null:
				barra_pesca.call("puxar")
		elif _minigame_ativo:
			_parar_minigame()
		get_viewport().set_input_as_handled()
	elif event.keycode == KEY_F6:
		_conceder_xp(100)
		get_viewport().set_input_as_handled()
	elif event.keycode == KEY_F7:
		_conceder_xp(12000)
		get_viewport().set_input_as_handled()
	elif event.keycode == KEY_F5:
		_salvar_manualmente()
		get_viewport().set_input_as_handled()
	elif event.keycode == KEY_M:
		_alternar_montaria()
		get_viewport().set_input_as_handled()
	elif event.keycode == KEY_V:
		if is_instance_valid(jogador_atual):
			var rapido: bool = bool(jogador_atual.call("alternar_velocidade_teste"))
			_mostrar_mensagem_farm(
				"Super velocidade de teste: %s (×%.0f)" % [
					"ligada" if rapido else "desligada",
					float(Cfg.VELOCIDADE_TESTE_MULTIPLICADOR)
				],
				Color("8fe3ff")
			)
		get_viewport().set_input_as_handled()
	elif event.keycode == KEY_B and not personagem.is_empty():
		get_viewport().set_input_as_handled()
		# Troca de cena depois que o evento terminar, evitando remover este nó
		# da árvore enquanto _unhandled_input ainda está sendo executado.
		call_deferred("_abrir_cena_combate")
	elif event.keycode == KEY_N and not personagem.is_empty():
		get_viewport().set_input_as_handled()
		call_deferred("_abrir_cena_masmorra")
	elif event.keycode == KEY_G and not personagem.is_empty():
		_alternar_reino()
		get_viewport().set_input_as_handled()
	elif event.keycode == KEY_L and not personagem.is_empty():
		get_viewport().set_input_as_handled()
		# Troca de cena depois do evento, como em B/N.
		call_deferred("_abrir_cena_nave")


# --- Ficha de atributos: abertura, prévia e zoom de perfil (Marco 10) ---

func _alternar_ficha() -> void:
	if painel_ficha.visible:
		_fechar_ficha()
		return
	painel_habilidades.visible = false
	painel_inventario.visible = false
	painel_profissoes.visible = false
	_redistribuicao_confirmando = false
	if rotulo_ficha_aviso != null:
		rotulo_ficha_aviso.text = ""
	painel_ficha.visible = true
	_atualizar_ficha()
	if camera_rig:
		camera_rig.call("entrar_zoom_perfil")
	_definir_interacao_aba(true)


# Fechar a ficha confirma a prévia (nenhum ponto é perdido) e devolve o zoom.
func _fechar_ficha() -> void:
	if not painel_ficha.visible:
		return
	_confirmar_pontos_pendentes()
	_redistribuicao_confirmando = false
	if rotulo_ficha_aviso != null:
		rotulo_ficha_aviso.text = ""
	painel_ficha.visible = false
	if camera_rig:
		camera_rig.call("sair_zoom_perfil")
	_definir_interacao_aba(false)


# Trava/destrava o personagem enquanto uma aba está aberta.
func _definir_interacao_aba(ativa: bool) -> void:
	if ativa and _minigame_ativo:
		_encerrar_minigame()
	if ativa and _pesca_estado != "livre":
		_encerrar_pesca()
	if ativa and _prece_estado != "livre":
		_fechar_prece()
	if ativa and _cidade_aberta:
		_fechar_cidade()
	if ativa and _base_aberta:
		_fechar_base()
	if ativa and _log_aberta:
		_fechar_log()
	if ativa and _ascensao_aberta:
		_fechar_ascensao()
	if ativa and _reino_aberto:
		_fechar_reino()
	if ativa and _npc_aberto:
		_fechar_npc()
	_aplicar_bloqueio_e_rotulos(ativa)
	if ativa:
		_tempo_mensagem_farm = 0.0
		if rotulo_mensagem_farm != null:
			rotulo_mensagem_farm.text = ""
		if rotulo_interacao != null:
			rotulo_interacao.text = ""


func _aplicar_bloqueio_e_rotulos(ativa: bool) -> void:
	if is_instance_valid(jogador_atual):
		jogador_atual.call("definir_interacao_ativa", ativa)
	for animal in animais_no_mundo:
		if is_instance_valid(animal):
			animal.call("definir_rotulo_visivel", not ativa)
	for no in nos_farm:
		if is_instance_valid(no):
			no.call("definir_rotulo_visivel", not ativa)
	for ponto in pontos_pesca:
		if is_instance_valid(ponto):
			ponto.call("definir_rotulo_visivel", not ativa)
	for santuario in santuarios:
		if is_instance_valid(santuario):
			santuario.call("definir_rotulo_visivel", not ativa)
	for cidade in cidades_mundo:
		if is_instance_valid(cidade):
			cidade.call("definir_rotulo_visivel", not ativa)
	if is_instance_valid(base_mundo):
		base_mundo.call("definir_rotulo_visivel", not ativa)
	if is_instance_valid(sala_log_mundo):
		sala_log_mundo.call("definir_rotulo_visivel", not ativa)
	if is_instance_valid(altar_ascensao):
		altar_ascensao.call("definir_rotulo_visivel", not ativa)
	if is_instance_valid(estatua_ascensao):
		estatua_ascensao.call("definir_rotulo_visivel", not ativa)
	for coletor in coletores_mundo:
		if is_instance_valid(coletor):
			coletor.call("definir_rotulo_visivel", not ativa)
	for servo in servos_mundo:
		if is_instance_valid(servo):
			servo.call("definir_rotulo_visivel", not ativa)
	for npc in npcs_mundo:
		if is_instance_valid(npc):
			npc.call("definir_rotulo_visivel", not ativa)
	for mob in mobs_no_mundo:
		if is_instance_valid(mob):
			mob.call("definir_rotulo_visivel", not ativa)


func _alternar_habilidades() -> void:
	if painel_habilidades.visible:
		painel_habilidades.visible = false
		if camera_rig:
			camera_rig.call("sair_zoom_perfil")
		_definir_interacao_aba(false)
		return
	_fechar_ficha()
	painel_inventario.visible = false
	painel_profissoes.visible = false
	painel_habilidades.visible = true
	if camera_rig:
		camera_rig.call("entrar_zoom_perfil")
	_definir_interacao_aba(true)


func _alternar_inventario() -> void:
	if painel_inventario.visible:
		painel_inventario.visible = false
		if camera_rig:
			camera_rig.call("sair_zoom_perfil")
		_definir_interacao_aba(false)
		return
	_fechar_ficha()
	painel_habilidades.visible = false
	painel_profissoes.visible = false
	painel_inventario.visible = true
	if camera_rig:
		camera_rig.call("entrar_zoom_perfil")
	_definir_interacao_aba(true)


func _alternar_profissoes() -> void:
	if painel_profissoes.visible:
		painel_profissoes.visible = false
		if camera_rig:
			camera_rig.call("sair_zoom_perfil")
		_definir_interacao_aba(false)
		return
	_fechar_ficha()
	painel_habilidades.visible = false
	painel_inventario.visible = false
	painel_profissoes.visible = true
	_atualizar_painel_profissoes()
	if camera_rig:
		camera_rig.call("entrar_zoom_perfil")
	_definir_interacao_aba(true)


# --- Farm e profissões (Marco 13A) ---

func _process(delta: float) -> void:
	if _tempo_mensagem_farm > 0.0:
		_tempo_mensagem_farm = maxf(0.0, _tempo_mensagem_farm - delta)
		if _tempo_mensagem_farm <= 0.0 and rotulo_mensagem_farm != null:
			rotulo_mensagem_farm.text = ""
	if _minigame_ativo and _pausa_minigame > 0.0:
		_pausa_minigame = maxf(0.0, _pausa_minigame - delta)
		if _pausa_minigame <= 0.0 and barra_minigame != null:
			barra_minigame.call("reiniciar")
			if rotulo_minigame_resultado != null:
				rotulo_minigame_resultado.text = "Pare a bolinha no centro para coletar."
	_atualizar_area()
	_atualizar_respawn_mobs()
	_atualizar_combate_acao(delta)
	_atualizar_prompt_farm()
	_atualizar_pesca(delta)
	_atualizar_estado_prece()
	# Base e farm: o visual cresce mesmo com o painel fechado; o painel
	# aberto é atualizado uma vez por segundo para não reconstruir à toa.
	_tempo_atualizacao_base += delta
	if _tempo_atualizacao_base >= 1.0:
		_tempo_atualizacao_base = 0.0
		_atualizar_base_visual()
		if _base_aberta:
			_atualizar_painel_base()
	# Reino do Deus (Marco 23) e medidores divinos (Marco 24): produção e
	# regeneração continuam mesmo com o painel fechado.
	_tempo_atualizacao_reino += delta
	if _tempo_atualizacao_reino >= 1.0:
		_tempo_atualizacao_reino = 0.0
		if not personagem.is_empty():
			var agora := Time.get_unix_time_from_system()
			Divino.atualizar(personagem, agora, dados_divino)
			Reino.produzir(
				personagem, agora, dados_coletores, Divino.bonus_producao(personagem, "", dados_divino)
			)
			# O Supremo decide sozinho (Marco 28A); o jogador só observa.
			var decisao_supremo := Supremo.tomar_decisao(personagem, agora, dados_supremo)
			if bool(decisao_supremo.get("ok", false)):
				_salvar_personagem()
			# Fúria dos Deuses e Cometa Destruidor (Marco 28): o Supremo
			# também age sozinho quando a Fúria supera a Adoração.
			var resultado_furia := Furia.atualizar(personagem, agora, dados_furia)
			var resultado_desafios := Desafios.atualizar(personagem, agora, dados_desafios)
			if bool(resultado_furia.get("novo_cometa", false)):
				_mostrar_mensagem_farm(str(resultado_furia.get("texto", "")), Color("ff8a5c"))
				_salvar_personagem()
			elif bool(resultado_furia.get("cometa_resolvido", false)):
				var resultado_cometa := str(resultado_furia.get("resultado", ""))
				if resultado_cometa == "salvo":
					Desafios.registrar_progresso(
						personagem, "cometa", 1.0, agora, dados_desafios, "salvo"
					)
				_mostrar_mensagem_farm(
					str(resultado_furia.get("texto", "")),
					Color("9fe6b0") if resultado_cometa == "salvo" else Color("ff6b6b")
				)
				_salvar_personagem()
				if resultado_cometa != "salvo":
					# O planeta foi destruído/parcialmente destruído: recarrega
					# o mundo para gerar o Refúgio com a nova seed.
					_recarregar_mundo_apos_destruicao()
			if bool(resultado_desafios.get("nova_semana", false)):
				_mostrar_mensagem_farm("Nova temporada de provas divinas iniciada.", Color("8fd3ff"))
				_salvar_personagem()
			# Marcos 70-79: o mundo continua vivo a cada segundo.
			if dados_mundo.is_empty():
				dados_mundo = RelogioMundo.carregar_dados()
			if dados_mundo_vivo.is_empty():
				dados_mundo_vivo = RotinasMundo.carregar_dados()
			if dados_eventos.is_empty():
				dados_eventos = EventosFundacao.carregar_dados()
			var ciclo_mundo := RelogioMundo.avancar(personagem, 1.0, _bioma_atual, dados_mundo)
			RotinasMundo.atualizar(
				personagem, float(ciclo_mundo.get("tempo", 8.0)), agora, dados_mundo_vivo
			)
			_tempo_eventos_fundacao += 1.0
			if _tempo_eventos_fundacao >= 30.0:
				_tempo_eventos_fundacao = 0.0
				EventosFundacao.expirar(personagem, agora, dados_eventos)
				EventosFundacao.gerar(personagem, {}, agora, dados_eventos)
			_atualizar_hud_reino()
			_atualizar_hud_mundo()
			if _reino_aberto:
				_atualizar_painel_reino()


func _algum_painel_aberto() -> bool:
	if painel_ficha != null and painel_ficha.visible:
		return true
	if painel_habilidades != null and painel_habilidades.visible:
		return true
	if painel_inventario != null and painel_inventario.visible:
		return true
	if painel_profissoes != null and painel_profissoes.visible:
		return true
	if painel_cidade != null and painel_cidade.visible:
		return true
	if painel_mercado != null and painel_mercado.visible:
		return true
	if painel_treinador != null and painel_treinador.visible:
		return true
	if painel_estabulo != null and painel_estabulo.visible:
		return true
	if painel_base != null and painel_base.visible:
		return true
	if painel_log != null and painel_log.visible:
		return true
	if painel_ascensao != null and painel_ascensao.visible:
		return true
	if painel_reino != null and painel_reino.visible:
		return true
	if painel_prece != null and painel_prece.visible:
		return true
	if painel_npc != null and painel_npc.visible:
		return true
	return false


# Nó disponível mais próximo do jogador, dentro do alcance de coleta.
func _no_farm_proximo() -> Node:
	if not is_instance_valid(jogador_atual):
		return null
	var melhor: Node = null
	var melhor_distancia := 2.9
	for no in nos_farm:
		if not is_instance_valid(no) or not bool(no.call("disponivel")):
			continue
		var distancia := jogador_atual.global_position.distance_to(no.global_position)
		if distancia < melhor_distancia:
			melhor = no
			melhor_distancia = distancia
	return melhor


func _atualizar_prompt_farm() -> void:
	if rotulo_interacao == null:
		return
	if personagem.is_empty() or _algum_painel_aberto() or _minigame_ativo or _pesca_estado != "livre":
		rotulo_interacao.text = ""
		return
	var mob := _mob_proximo()
	if mob != null:
		var dados: Dictionary = mob.get("dados_mob")
		rotulo_interacao.text = "E — lutar contra %s (nível %d)" % [
			str(dados.get("nome", "Monstro")), int(dados.get("nivel", 1))
		]
		return
	var ponto := _ponto_pesca_proximo()
	if ponto != null:
		rotulo_interacao.text = Pesca.texto_prompt(personagem, dados_profissoes, str(ponto.get("nome_ponto")))
		return
	var cidade := _cidade_proxima()
	if cidade != null:
		rotulo_interacao.text = "E — entrar na Prefeitura de %s" % str(cidade.get("nome_cidade"))
		return
	var altar := _altar_proximo()
	if altar != null:
		if Ascensao.concluida(personagem):
			rotulo_interacao.text = "E — Altar da Ascensão (concluída)"
		elif int(personagem.get("nivel", 1)) < Ascensao.NIVEL_ASCENSAO:
			rotulo_interacao.text = "E — Altar da Ascensão (requer nível %d)" % Ascensao.NIVEL_ASCENSAO
		else:
			rotulo_interacao.text = "E — Altar da Ascensão"
		return
	var base_no := _base_proxima()
	if base_no != null:
		rotulo_interacao.text = "E — cuidar da base e da fazenda"
		return
	var log_no := _sala_log_proxima()
	if log_no != null:
		rotulo_interacao.text = "E — abrir a Sala de Log"
		return
	var npc := _npc_proximo()
	if npc != null:
		rotulo_interacao.text = "E — conversar com %s (%s)" % [
			str(npc.get("nome_npc")), str(npc.get("cargo"))
		]
		return
	var santuario := _santuario_proximo()
	if santuario != null:
		rotulo_interacao.text = Prece.texto_prompt(personagem)
		return
	var no := _no_farm_proximo()
	if no != null:
		var prof_id := str(no.get("profissao_id"))
		var raca_id := str(personagem.get("raca_id", ""))
		var multiplicador := Profissoes.multiplicador_coleta(personagem, dados_profissoes, prof_id)
		rotulo_interacao.text = "E — coletar %s  (%s, ×%.2f)" % [
			str(no.get("nome_profissao")),
			Profissoes.texto_afinidade(dados_profissoes, raca_id, prof_id),
			multiplicador
		]
		return
	# Animal é a interação de menor prioridade: só aparece se não houver
	# mob, pesca, cidade, NPC, santuário ou nó de coleta por perto.
	var animal := _animal_proximo()
	if animal != null:
		rotulo_interacao.text = str(animal.call("texto_interacao"))
		return
	rotulo_interacao.text = ""


# Mob vivo mais próximo dentro do alcance de combate.
func _mob_proximo() -> Node:
	if not is_instance_valid(jogador_atual):
		return null
	var melhor: Node = null
	var melhor_distancia := 3.4
	for mob in mobs_no_mundo:
		if not is_instance_valid(mob) or not bool(mob.call("disponivel")):
			continue
		var distancia := jogador_atual.global_position.distance_to(mob.global_position)
		if distancia < melhor_distancia:
			melhor = mob
			melhor_distancia = distancia
	return melhor


# Animal mais próximo dentro do alcance de observação/interação.
func _animal_proximo() -> Node:
	if not is_instance_valid(jogador_atual):
		return null
	var melhor: Node = null
	var melhor_distancia := 3.2
	for animal in animais_no_mundo:
		if not is_instance_valid(animal):
			continue
		var distancia := jogador_atual.global_position.distance_to(animal.global_position)
		if distancia < melhor_distancia:
			melhor = animal
			melhor_distancia = distancia
	return melhor


func _ao_pressionar_coletar() -> void:
	if personagem.is_empty() or _algum_painel_aberto():
		return
	if _minigame_ativo:
		_parar_minigame()
		return
	var mob := _mob_proximo()
	if mob != null:
		# Troca de cena adiada: o evento de tecla ainda está percorrendo a árvore.
		call_deferred("_iniciar_combate_mob", mob)
		return
	var ponto := _ponto_pesca_proximo()
	if ponto != null:
		_iniciar_pesca(ponto)
		return
	var cidade := _cidade_proxima()
	if cidade != null:
		_abrir_cidade(cidade)
		return
	var altar := _altar_proximo()
	if altar != null:
		_abrir_ascensao()
		return
	var base_no := _base_proxima()
	if base_no != null:
		_abrir_base()
		return
	var log_no := _sala_log_proxima()
	if log_no != null:
		_abrir_log()
		return
	var npc := _npc_proximo()
	if npc != null:
		_abrir_npc(npc)
		return
	var santuario := _santuario_proximo()
	if santuario != null:
		_abrir_prece(santuario)
		return
	var no := _no_farm_proximo()
	if no != null:
		_iniciar_minigame(no)
		return
	var animal := _animal_proximo()
	if animal != null:
		_observar_animal(animal)
		return
	_mostrar_mensagem_farm("Nenhum nó de coleta ao alcance. Chegue perto e tente de novo.", Color("ffd8a8"))


# Gancho de interação com animal: não dá item nem XP, só mostra o ponto
# de caça/pesca que será usado no futuro. Nada é gravado no save.
func _observar_animal(animal: Node) -> void:
	if not is_instance_valid(animal):
		return
	var resultado: Dictionary = animal.call("interagir")
	_mostrar_mensagem_farm(str(resultado.get("mensagem", "Animal observado.")), Color("d9f7cf"))


# Abre a barra de precisão. A velocidade considera afinidade, ferramenta e
# fragilidade. O personagem encara o nó e a câmera vai para o perfil.
func _iniciar_minigame(no: Node) -> void:
	if _minigame_ativo or not is_instance_valid(no):
		return
	var prof_id := str(no.get("profissao_id"))
	_dados_minigame = Profissoes.parametros_minigame(personagem, dados_profissoes, prof_id, catalogo_itens)
	_no_minigame = no
	_acertos_parciais = 0
	_pausa_minigame = 0.0
	_minigame_ativo = true
	if painel_minigame != null:
		painel_minigame.visible = true
	if rotulo_minigame_titulo != null:
		rotulo_minigame_titulo.text = "Coleta — %s" % str(no.get("nome_profissao"))
	_atualizar_rotulo_minigame()
	if rotulo_minigame_resultado != null:
		rotulo_minigame_resultado.text = "Centro: coleta na hora. Áreas amarelas: 3 acertos. Pontas: erro e desgaste."
	if barra_minigame != null:
		barra_minigame.call("configurar", float(_dados_minigame.get("velocidade", 5.0)))
	_aplicar_bloqueio_e_rotulos(true)
	if jogador_atual != null:
		jogador_atual.call("definir_olhar_para", no.global_position + Vector3(0.0, 0.9, 0.0))
	if camera_rig != null:
		camera_rig.call("entrar_zoom_coleta", no)
	if rotulo_interacao != null:
		rotulo_interacao.text = ""


func _atualizar_rotulo_minigame() -> void:
	if rotulo_minigame_tentativas == null:
		return
	var ferramenta := str(_dados_minigame.get("ferramenta_nome", "Mãos nuas"))
	var desgaste := float(_dados_minigame.get("desgaste_atual", 0.0))
	var alvo := int(_dados_minigame.get("acertos_parciais", 3))
	rotulo_minigame_tentativas.text = "Acertos parciais: %d/%d  |  Ferramenta: %s  |  Desgaste: %.0f%%  |  Velocidade: %.2f" % [
		_acertos_parciais, alvo, ferramenta, desgaste,
		float(_dados_minigame.get("velocidade", 5.0))
	]


func _parar_minigame() -> void:
	if not _minigame_ativo or barra_minigame == null:
		return
	barra_minigame.call("parar")
	var progresso := float(barra_minigame.get("progresso"))
	var zona := str(barra_minigame.call("zona", progresso))
	var no := _no_minigame
	if zona == "coleta":
		_encerrar_minigame()
		if no != null:
			_coletar_no(no)
		return
	if zona == "acerto":
		_acertos_parciais += 1
		var alvo := int(_dados_minigame.get("acertos_parciais", 3))
		if _acertos_parciais >= alvo:
			_encerrar_minigame()
			if no != null:
				_coletar_no(no)
			return
		_atualizar_rotulo_minigame()
		if rotulo_minigame_resultado != null:
			rotulo_minigame_resultado.text = "Acerto parcial %d/%d. Continue na área amarela." % [
				_acertos_parciais, alvo
			]
		_pausa_minigame = 0.65
		return
	# Pontas: erro. Se havia acertos parciais, perde um; se zerar, falha sem dano.
	if _acertos_parciais > 0:
		_acertos_parciais -= 1
		if _acertos_parciais <= 0:
			_falhar_minigame(false)
			return
		_atualizar_rotulo_minigame()
		if rotulo_minigame_resultado != null:
			rotulo_minigame_resultado.text = "Errou! Perdeu um acerto parcial. Restam %d." % _acertos_parciais
		_pausa_minigame = 0.65
		return
	_falhar_minigame(true)


func _falhar_minigame(erro_total: bool) -> void:
	var texto := "A coleta falhou."
	var cor := Color("ffd8a8")
	var prof_id := str(_no_minigame.get("profissao_id")) if _no_minigame != null else ""
	if erro_total:
		texto = "Erro total! Nada foi coletado."
		cor = Color("ff9090")
		if bool(_dados_minigame.get("usa_ferramenta", false)):
			var resultado := Profissoes.aplicar_desgaste(personagem, dados_profissoes, prof_id, catalogo_itens)
			_dados_minigame["desgaste_atual"] = float(resultado.get("desgaste", 0.0))
			if bool(resultado.get("quebrou", false)):
				texto += " Sua %s quebrou!" % str(resultado.get("nome", "ferramenta"))
				cor = Color("ff5c5c")
				_atualizar_inventario()
			else:
				texto += " A ferramenta sofreu %.0f%% de desgaste (agora %.0f%%)." % [
					float(resultado.get("incremento", 0.0)), float(resultado.get("desgaste", 0.0))
				]
			_salvar_personagem()
			_atualizar_painel_profissoes()
		else:
			texto += " Sem ferramenta, o erro é ainda mais grave."
	else:
		texto = "Você perdeu os acertos parciais. Nada foi coletado e a ferramenta ficou sem dano."
	_encerrar_minigame()
	_mostrar_mensagem_farm(texto, cor)


func _encerrar_minigame() -> void:
	_minigame_ativo = false
	_no_minigame = null
	_pausa_minigame = 0.0
	_dados_minigame = {}
	if barra_minigame != null:
		barra_minigame.call("parar")
	if painel_minigame != null:
		painel_minigame.visible = false
	if rotulo_minigame_resultado != null:
		rotulo_minigame_resultado.text = ""
	if camera_rig != null:
		camera_rig.call("sair_zoom_coleta")
	if jogador_atual != null:
		jogador_atual.call("limpar_olhar")
	_aplicar_bloqueio_e_rotulos(_algum_painel_aberto())


# Monta o encontro de um mob do mundo. O combate consome a meta ao abrir.
func _config_combate_mob(mob: Node) -> Dictionary:
	if not is_instance_valid(mob):
		return {}
	var dados: Dictionary = mob.get("dados_mob")
	return MobSystem.config_encontro(dados, str(mob.get("spawn_id")), "res://scenes/Main.tscn")


func _iniciar_combate_mob(mob: Node) -> void:
	var config := _config_combate_mob(mob)
	if config.is_empty():
		return
	# Marco 47: mundo aberto é ação em tempo real. Masmorra, ascensão, núcleo
	# e arena continuam usando a cena de turnos (dungeon.gd / combat.gd).
	if CombateModo.modo_para_contexto("mundo") == CombateModo.MODO_ACAO:
		_iniciar_combate_acao(mob, config)
		return
	get_tree().set_meta("config_encontro", config)
	_salvar_personagem()
	get_tree().change_scene_to_file(CENA_COMBATE)


# --- Combate em tempo real (Marco 47) ---------------------------------------
# O mundo aberto usa um combate simples e legível: o inimigo persegue, ataca
# por contato e desiste se o jogador se afastar. F ataca em arco curto. A
# masmorra continua sendo o lugar do combate tático por turnos.

func _iniciar_combate_acao(mob: Node, config: Dictionary) -> void:
	if _acao_ativa or not is_instance_valid(mob):
		return
	if not bool(mob.call("disponivel")):
		return
	_acao_ativa = true
	_acao_mob = mob
	_acao_vida_mob_max = maxf(1.0, float(config.get("vida", 50)))
	_acao_vida_mob = _acao_vida_mob_max
	var derivados := Progressao.calcular_derivados(personagem)
	_acao_vida_jogador_max = maxf(1.0, float(derivados.get("vida_maxima", 100.0)))
	_acao_vida_jogador = _acao_vida_jogador_max
	_acao_cooldown_jogador = 0.0
	_acao_cooldown_mob = 1.2
	_acao_tempo = 0.0
	if rotulo_combate_acao != null:
		rotulo_combate_acao.visible = true
	_atualizar_hud_combate_acao()
	_mostrar_mensagem_farm(
		"Combate em tempo real contra %s. Pressione F para atacar." % str(config.get("nome", "inimigo")),
		Color("ffd27f")
	)
	LogSystem.registrar(
		personagem, "combate",
		"Enfrentou %s em combate de ação no mundo." % str(config.get("nome", "inimigo"))
	)


func _atualizar_combate_acao(delta: float) -> void:
	if not _acao_ativa:
		return
	if not is_instance_valid(_acao_mob) or not bool(_acao_mob.call("disponivel")):
		_encerrar_combate_acao(false)
		return
	if jogador_atual == null or not is_instance_valid(jogador_atual):
		return
	_atualizar_hud_combate_acao()
	if _algum_painel_aberto():
		return
	_acao_tempo += delta
	_acao_cooldown_jogador = maxf(0.0, _acao_cooldown_jogador - delta)
	_acao_cooldown_mob = maxf(0.0, _acao_cooldown_mob - delta)
	var pos_jogador: Vector3 = jogador_atual.global_position
	var pos_mob: Vector3 = _acao_mob.global_position
	var distancia := pos_jogador.distance_to(pos_mob)
	if distancia > 24.0:
		_mostrar_mensagem_farm("O inimigo desistiu e voltou ao seu posto.", Color("c8d6c0"))
		_encerrar_combate_acao(false)
		return

	# Perseguição: o mob anda na direção do jogador e para no alcance de golpe.
	if distancia > 2.2:
		var dados: Dictionary = _acao_mob.get("dados_mob")
		var velocidade := 2.2 + float(dados.get("nivel", 1)) * 0.03
		var destino := pos_jogador
		destino.y = GeradorPlaneta.altura(destino.x, destino.z)
		_acao_mob.global_position = pos_mob.move_toward(destino, velocidade * delta)
		if pos_jogador.distance_to(_acao_mob.global_position) > 0.1:
			_acao_mob.look_at(Vector3(pos_jogador.x, _acao_mob.global_position.y, pos_jogador.z), Vector3.UP)

	# Ataque do inimigo: dano reduzido pela defesa, com variação leve.
	if distancia <= 2.8 and _acao_cooldown_mob <= 0.0:
		_acao_cooldown_mob = 1.5
		var dano := _dano_mob_acao()
		_acao_vida_jogador = maxf(0.0, _acao_vida_jogador - dano)
		_mostrar_mensagem_farm(
			"%s acertou você: -%d de vida." % [_nome_mob_acao(), dano], Color("ff9a8a")
		)
		if jogador_atual.has_method("tocar_dano"):
			jogador_atual.call("tocar_dano")
		_atualizar_hud_combate_acao()
		if _acao_vida_jogador <= 0.0:
			_derrota_combate_acao()
			return

	if jogador_atual.has_method("definir_olhar_para"):
		jogador_atual.call("definir_olhar_para", _acao_mob.global_position)


func _dano_mob_acao() -> int:
	var dados: Dictionary = _acao_mob.get("dados_mob") if _acao_mob != null else {}
	var base := float(dados.get("dano", 10))
	var derivados := Progressao.calcular_derivados(personagem)
	var defesa := float(derivados.get("defesa", 0.0))
	var dano := maxf(1.0, base - defesa * 0.12)
	var diferenca_nivel := float(int(dados.get("nivel", 1)) - int(personagem.get("nivel", 1)))
	if diferenca_nivel > 0.0:
		dano *= 1.0 + minf(0.5, diferenca_nivel * 0.02)
	return maxi(1, roundi(dano * randf_range(0.85, 1.15)))


func _atacar_combate_acao() -> void:
	if not _acao_ativa or _acao_mob == null or not is_instance_valid(_acao_mob):
		return
	if _acao_cooldown_jogador > 0.0:
		return
	var distancia := jogador_atual.global_position.distance_to(_acao_mob.global_position) if jogador_atual != null else 999.0
	if distancia > 3.6:
		_mostrar_mensagem_farm("O inimigo está longe demais. Aproxime-se para atacar.", Color("ffd8a8"))
		return
	_acao_cooldown_jogador = 0.55
	var derivados := Progressao.calcular_derivados(personagem)
	var base := float(derivados.get("dano_corpo_a_corpo", 10.0)) * 0.35 + 6.0
	var multiplicador := SistemaRacas.multiplicador_dano(
		str(personagem.get("raca_id", "")), false, _acao_vida_jogador, _acao_vida_jogador_max
	)
	var dano := maxi(1, roundi(base * multiplicador * randf_range(0.85, 1.15)))
	_acao_vida_mob = maxf(0.0, _acao_vida_mob - dano)
	if jogador_atual != null and jogador_atual.has_method("tocar_ataque"):
		jogador_atual.call("tocar_ataque", false)
	_mostrar_mensagem_farm(
		"Você acertou %s: -%d de vida." % [_nome_mob_acao(), dano], Color("d9f7cf")
	)
	_atualizar_hud_combate_acao()
	if _acao_vida_mob <= 0.0:
		_vitoria_combate_acao()


func _vitoria_combate_acao() -> void:
	if _acao_mob == null:
		return
	var dados: Dictionary = _acao_mob.get("dados_mob")
	var nome := str(dados.get("nome", "inimigo"))
	var xp := maxi(0, int(dados.get("recompensa_xp", 0)))
	var niveis := Progressao.conceder_xp(personagem, xp)
	var evolucoes := SistemaHabilidades.evoluir_se_possivel(personagem, dados_habilidades)
	var spawn_id := str(_acao_mob.get("spawn_id"))
	var respawn := maxf(1.0, float(dados.get("respawn", 30.0)))
	if not spawn_id.is_empty():
		var respawns: Dictionary = personagem.get("mobs_respawn", {}).duplicate(true)
		respawns[spawn_id] = Time.get_unix_time_from_system() + respawn
		personagem["mobs_respawn"] = respawns
	Missoes.registrar_abate(personagem, str(dados.get("id", "")))
	Codex.registrar_mob(personagem, str(dados.get("id", "")), dados_codex)
	Furia.registrar_morte(
		personagem, "mob", Time.get_unix_time_from_system(),
		str(dados.get("id", "")) if not str(dados.get("id", "")).is_empty() else nome
	)
	LogSystem.registrar(personagem, "combate", "Venceu %s em ação e recebeu %d XP." % [nome, xp])
	if niveis > 0:
		LogSystem.registrar(personagem, "geral", "Subiu para o nível %d." % int(personagem.get("nivel", 1)))
	if not evolucoes.is_empty():
		LogSystem.registrar(personagem, "geral", "Classe evoluída para %s." % str(evolucoes[evolucoes.size() - 1]))
	_acao_mob.call("definir_disponivel", false)
	_mostrar_mensagem_farm(
		"Derrotou %s! +%d XP. Volta em %d s." % [nome, xp, roundi(respawn)], Color("9fe6b0")
	)
	_salvar_personagem()
	_atualizar_hud_progresso()
	_atualizar_hud_missao()
	_encerrar_combate_acao(true)


func _derrota_combate_acao() -> void:
	var nome := _nome_mob_acao()
	Furia.registrar_morte(personagem, "jogador", Time.get_unix_time_from_system(), nome)
	LogSystem.registrar(personagem, "combate", "Foi derrotado por %s em combate de ação." % nome)
	_mostrar_mensagem_farm(
		"Você caiu. Acordou no acampamento com metade da vida.", Color("ff6b6b")
	)
	if jogador_atual != null and is_instance_valid(jogador_atual):
		jogador_atual.global_position = _posicao_inicial
		jogador_atual.velocity = Vector3.ZERO
	_acao_vida_jogador = maxf(1.0, _acao_vida_jogador_max * 0.5)
	_salvar_personagem()
	_encerrar_combate_acao(false)


func _encerrar_combate_acao(vitoria: bool) -> void:
	var mob := _acao_mob
	_acao_ativa = false
	_acao_mob = null
	_acao_cooldown_jogador = 0.0
	_acao_cooldown_mob = 0.0
	if rotulo_combate_acao != null:
		rotulo_combate_acao.visible = false
	if mob != null and is_instance_valid(mob) and not vitoria:
		mob.call("definir_rotulo_visivel", true)
		mob.call("definir_disponivel", true)


func _nome_mob_acao() -> String:
	if _acao_mob == null or not is_instance_valid(_acao_mob):
		return "Inimigo"
	var dados: Dictionary = _acao_mob.get("dados_mob")
	return str(dados.get("nome", "Inimigo"))


func _atualizar_hud_combate_acao() -> void:
	if rotulo_combate_acao == null:
		return
	if not _acao_ativa or _acao_mob == null or not is_instance_valid(_acao_mob):
		rotulo_combate_acao.visible = false
		return
	var distancia := 0.0
	if jogador_atual != null:
		distancia = jogador_atual.global_position.distance_to(_acao_mob.global_position)
	rotulo_combate_acao.visible = true
	rotulo_combate_acao.text = "%s  [%d/%d]\nVocê: %d/%d  |  F: atacar  |  %.1f m" % [
		_nome_mob_acao(), roundi(_acao_vida_mob), roundi(_acao_vida_mob_max),
		roundi(_acao_vida_jogador), roundi(_acao_vida_jogador_max), distancia,
	]


func _coletar_no(no: Node) -> void:
	var prof_id := str(no.get("profissao_id"))
	var resultado := Profissoes.coletar(personagem, dados_profissoes, prof_id, catalogo_itens)
	if not bool(resultado.get("ok", false)):
		_mostrar_mensagem_farm(str(resultado.get("mensagem", "Não foi possível coletar.")), Color("ff9090"))
		return
	no.call("usar")
	var material: Dictionary = resultado.get("material_item", {})
	var texto := "Coletou %d× %s." % [
		int(resultado.get("quantidade", 1)), str(material.get("nome", "material"))
	]
	var cor := Color("d9f7cf")
	var achado: Dictionary = resultado.get("achado", {})
	if not achado.is_empty():
		texto += "  Achado raro: %s!" % str(achado.get("nome", ""))
		cor = Equipamento.cor_raridade(str(achado.get("raridade", "")))
	# Treinador (Marco 19): toda coleta rende XP de profissão.
	var treino := Treinador.adicionar_xp(personagem, prof_id, Treinador.XP_BASE_COLETA)
	if bool(treino.get("subiu", false)):
		texto += "  Profissão subiu para o nível %d!" % int(treino.get("nivel", 1))
		cor = Color("9fe6b0")
	_mostrar_mensagem_farm(texto, cor)
	_registrar_log("profissoes", texto)
	_salvar_personagem()
	_atualizar_inventario()
	_atualizar_painel_profissoes()
	_atualizar_treinador()
	_atualizar_hud_missao()
	_codex_apos_item()


# --- Prece aos Deuses (Opção B) ---

# Santuário mais próximo dentro do alcance do ritual.
func _santuario_proximo() -> Node:
	if not is_instance_valid(jogador_atual):
		return null
	var melhor: Node = null
	var melhor_distancia := Prece.ALCANCE_SANTUARIO
	for santuario in santuarios:
		if not is_instance_valid(santuario):
			continue
		var distancia := jogador_atual.global_position.distance_to(santuario.global_position)
		if distancia < melhor_distancia:
			melhor = santuario
			melhor_distancia = distancia
	return melhor


# Abre o altar: ajoelha de frente para a pedra, câmera do lado da deusa
# olhando para o personagem, e lista as oferendas do inventário.
func _abrir_prece(santuario: Node) -> void:
	if _prece_estado != "livre" or not is_instance_valid(santuario):
		return
	_santuario_atual = santuario
	_oferta_atual = {}
	_prece_estado = "oferenda"
	if painel_prece != null:
		painel_prece.visible = true
	if rotulo_prece_titulo != null:
		rotulo_prece_titulo.text = "Prece — %s" % str(santuario.get("deus_nome"))
	if rotulo_prece_instrucao != null:
		rotulo_prece_instrucao.text = "Escolha uma oferenda. Só itens de mana agradam a Deusa; os outros trazem maldição."
	if rotulo_prece_resultado != null:
		rotulo_prece_resultado.text = ""
		rotulo_prece_resultado.add_theme_color_override("font_color", Color.WHITE)
	if lista_ofertas_prece != null:
		lista_ofertas_prece.visible = true
	if barra_prece != null:
		barra_prece.visible = false
		barra_prece.call("parar")
	_atualizar_ofertas_prece()
	_atualizar_estado_prece()
	_aplicar_bloqueio_e_rotulos(true)
	if jogador_atual != null:
		jogador_atual.call("definir_ajoelhado", true)
		jogador_atual.call("definir_olhar_para", santuario.call("ponto_altar"))
	if camera_rig != null:
		camera_rig.call("entrar_zoom_prece", santuario)
	if rotulo_interacao != null:
		rotulo_interacao.text = ""


# Fecha o altar, levanta o personagem e devolve a câmera. Se estava
# canalizando, a prece é cancelada sem devolver a oferenda.
func _fechar_prece() -> void:
	if _prece_estado == "livre":
		return
	_prece_estado = "livre"
	_santuario_atual = null
	_oferta_atual = {}
	if barra_prece != null:
		barra_prece.call("parar")
		barra_prece.visible = false
	if painel_prece != null:
		painel_prece.visible = false
	if camera_rig != null:
		camera_rig.call("sair_zoom_prece")
	if is_instance_valid(jogador_atual):
		jogador_atual.call("definir_ajoelhado", false)
		jogador_atual.call("limpar_olhar")
	_aplicar_bloqueio_e_rotulos(_algum_painel_aberto())


# O botão da oferenda chama isto. Oferenda imprópria consome o item e aplica
# a maldição; oferenda rara antes da devoção 5 é recusada sem consumir.
func _ao_oferecer(item_id: String) -> void:
	if _prece_estado != "oferenda":
		return
	var avaliacao := Prece.avaliar_oferta(personagem, item_id)
	if not bool(avaliacao.get("ok", false)):
		if bool(avaliacao.get("maldicao", false)):
			if not SistemaInventario.remover_item(personagem, item_id, 1):
				return
			var maldicao := Prece.aplicar_maldicao(personagem)
			_prece_estado = "resultado"
			if lista_ofertas_prece != null:
				lista_ofertas_prece.visible = false
			if rotulo_prece_instrucao != null:
				rotulo_prece_instrucao.text = "A Deusa rejeitou a oferenda."
			if rotulo_prece_resultado != null:
				rotulo_prece_resultado.text = str(maldicao.get("texto", avaliacao.get("texto", "")))
			_mostrar_mensagem_farm(str(maldicao.get("texto", "Maldição aplicada.")), Color("ff8a8a"))
			_atualizar_estado_prece()
			_salvar_personagem()
			_atualizar_inventario()
		elif rotulo_prece_resultado != null:
			rotulo_prece_resultado.text = str(avaliacao.get("texto", "Oferenda recusada."))
		return
	_oferta_atual = avaliacao.get("oferta", {})
	if not SistemaInventario.remover_item(personagem, item_id, 1):
		_oferta_atual = {}
		return
	if lista_ofertas_prece != null:
		lista_ofertas_prece.visible = false
	if barra_prece != null:
		barra_prece.visible = true
		barra_prece.call("configurar", Prece.parametros_canalizacao(_oferta_atual))
	_prece_estado = "pronta"
	if rotulo_prece_instrucao != null:
		rotulo_prece_instrucao.text = "Oferenda aceita: %s. Segure E (ou Espaço) e solte no verde." % str(_oferta_atual.get("nome", "oferenda"))
	if rotulo_prece_resultado != null:
		rotulo_prece_resultado.text = ""
	_atualizar_estado_prece()
	_atualizar_inventario()


# Segurou o botão: a bolinha começa a subir e descer.
func _iniciar_canalizacao() -> void:
	if _prece_estado != "pronta" or barra_prece == null:
		return
	_prece_estado = "canalizando"
	barra_prece.visible = true
	barra_prece.call("configurar", Prece.parametros_canalizacao(_oferta_atual))
	barra_prece.call("iniciar")
	if rotulo_prece_instrucao != null:
		rotulo_prece_instrucao.text = "Solte E (ou Espaço) quando a bolinha estiver no verde."
	if rotulo_prece_resultado != null:
		rotulo_prece_resultado.text = ""


# Soltou o botão: verde conclui; fora do verde consome a oferenda e falha.
func _soltar_canalizacao() -> void:
	if _prece_estado != "canalizando" or barra_prece == null:
		return
	var resultado := str(barra_prece.call("soltar"))
	var sucesso := resultado == "verde"
	var conclusao := Prece.concluir_prece(personagem, _oferta_atual, sucesso)
	_prece_estado = "resultado"
	_oferta_atual = {}
	if rotulo_prece_instrucao != null:
		rotulo_prece_instrucao.text = "E — sair do santuário." if sucesso else "E — sair. A oferenda foi consumida."
	if rotulo_prece_resultado != null:
		rotulo_prece_resultado.text = str(conclusao.get("texto", ""))
		rotulo_prece_resultado.add_theme_color_override(
			"font_color", Color("9fe6b0") if sucesso else Color("ff9b9b")
		)
	var cor := Color("9fe6b0") if sucesso else Color("ff9b9b")
	_mostrar_mensagem_farm(str(conclusao.get("texto", "Prece encerrada.")), cor)
	_registrar_log("prece", str(conclusao.get("texto", "Prece encerrada.")))
	_atualizar_estado_prece()
	_salvar_personagem()
	_atualizar_inventario()
	_atualizar_painel_profissoes()
	_atualizar_ficha()


# --- Pesca aprofundada ---

# Ponto de pesca disponível mais próximo, dentro do alcance da margem.
func _ponto_pesca_proximo() -> Node:
	if not is_instance_valid(jogador_atual):
		return null
	var melhor: Node = null
	var melhor_distancia := Pesca.ALCANCE_PESCA
	for ponto in pontos_pesca:
		if not is_instance_valid(ponto) or not bool(ponto.call("disponivel")):
			continue
		var distancia := jogador_atual.global_position.distance_to(ponto.global_position)
		if distancia < melhor_distancia:
			melhor = ponto
			melhor_distancia = distancia
	return melhor


# Arremesso: trava o jogador, olha para a água, câmera por trás dele.
func _iniciar_pesca(ponto: Node) -> void:
	if _pesca_estado != "livre" or not is_instance_valid(ponto):
		return
	_ponto_pesca = ponto
	_peixe_atual = {}
	_dados_pesca = {}
	_tempo_espera_pesca = Pesca.sortear_espera()
	_pesca_estado = "espera"
	if painel_pesca != null:
		painel_pesca.visible = true
	if rotulo_pesca_titulo != null:
		rotulo_pesca_titulo.text = "Pesca — %s" % str(ponto.get("nome_ponto"))
	if rotulo_pesca_estado != null:
		rotulo_pesca_estado.text = "Linha na água... aguarde a mordida."
	_aplicar_bloqueio_e_rotulos(true)
	if jogador_atual != null:
		jogador_atual.call("definir_olhar_para", ponto.global_position + Vector3(0.0, 0.9, 0.0))
	if camera_rig != null:
		camera_rig.call("entrar_zoom_pesca", ponto)
	if ponto != null:
		ponto.call("mostrar_boia")
	if rotulo_interacao != null:
		rotulo_interacao.text = ""


# Roda todo frame: espera -> mordida -> luta.
func _atualizar_pesca(delta: float) -> void:
	if _pesca_estado == "livre":
		return
	if _pesca_estado == "espera":
		_tempo_espera_pesca -= delta
		if _tempo_espera_pesca <= 0.0:
			_ao_morder()
		return
	if _pesca_estado == "mordida":
		_tempo_mordida_pesca -= delta
		if rotulo_pesca_estado != null:
			rotulo_pesca_estado.text = "!! FISGOU !!  Aperte E ou ESPAÇO agora!  (%.1fs)" % maxf(0.0, _tempo_mordida_pesca)
		if _tempo_mordida_pesca <= 0.0:
			_pescar_escapou("mordida")
		return
	if _pesca_estado == "luta":
		if barra_pesca == null:
			return
		if bool(barra_pesca.call("escapou")):
			_pescar_escapou("linha")
			return
		if bool(barra_pesca.call("capturado")):
			_pescar_capturado()
			return
		if rotulo_pesca_estado != null:
			rotulo_pesca_estado.text = "Aperte ESPAÇO repetido para puxar. Duas barras no verde = captura %.0f%%." % (float(barra_pesca.call("progresso")) * 100.0)


# A mordida: sorteia o peixe e abre a janela de fisgada.
func _ao_morder() -> void:
	if not is_instance_valid(_ponto_pesca):
		_encerrar_pesca()
		return
	_peixe_atual = Pesca.sortear_peixe(personagem, dados_profissoes, catalogo_itens, str(_ponto_pesca.get("tipo_ponto")))
	_tempo_mordida_pesca = float(_peixe_atual.get("janela_fisgada", 1.0))
	_pesca_estado = "mordida"
	_ponto_pesca.call("mostrar_mordida")
	if rotulo_pesca_estado != null:
		rotulo_pesca_estado.text = "!! FISGOU !!  Aperte E ou ESPAÇO agora!"


# Fisgada dentro da janela: começa a luta nas duas barras.
func _fisgar() -> void:
	if _pesca_estado != "mordida" or barra_pesca == null:
		return
	if is_instance_valid(_ponto_pesca):
		_ponto_pesca.call("limpar_mordida")
	_dados_pesca = Pesca.parametros_luta(_peixe_atual)
	_pesca_estado = "luta"
	barra_pesca.call("configurar", _dados_pesca)
	if rotulo_pesca_titulo != null:
		rotulo_pesca_titulo.text = "Pesca — peixe na linha!"
	if rotulo_pesca_estado != null:
		rotulo_pesca_estado.text = "Aperte ESPAÇO repetido para puxar. Duas barras no verde = captura."


# Encerra a pesca sem saque (cancelar com C/K/I/P ou sair da luta).
func _encerrar_pesca() -> void:
	if _pesca_estado == "livre":
		return
	_pesca_estado = "livre"
	_peixe_atual = {}
	_dados_pesca = {}
	if barra_pesca != null:
		barra_pesca.call("parar")
	if painel_pesca != null:
		painel_pesca.visible = false
	if camera_rig != null:
		camera_rig.call("sair_zoom_pesca")
	if jogador_atual != null:
		jogador_atual.call("limpar_olhar")
	if is_instance_valid(_ponto_pesca):
		_ponto_pesca.call("esconder_boia")
	_ponto_pesca = null
	_aplicar_bloqueio_e_rotulos(_algum_painel_aberto())


# Captura: entrega o peixe e põe o ponto em recarga.
func _pescar_capturado() -> void:
	var ponto := _ponto_pesca
	var resultado := Pesca.entregar_peixe(personagem, dados_profissoes, catalogo_itens, _peixe_atual)
	if is_instance_valid(ponto):
		ponto.call("usar")
	_encerrar_pesca()
	if not bool(resultado.get("ok", false)):
		_mostrar_mensagem_farm(str(resultado.get("texto", "Não foi possível guardar o peixe.")), Color("ff9090"))
		return
	var cor := Color("d9f7cf")
	if bool(resultado.get("achado", false)):
		cor = Color("ffd23f")
	_mostrar_mensagem_farm(str(resultado.get("texto", "Pescou!")), cor)
	_registrar_log("profissoes", str(resultado.get("texto", "")))
	_salvar_personagem()
	_atualizar_inventario()
	_atualizar_painel_profissoes()


# Fuga: "mordida" = perdeu a janela, sem desgaste e sem recarga.
# "linha" = a bolinha chegou à ponta, falha total: recarga + desgaste da vara.
func _pescar_escapou(motivo: String) -> void:
	var ponto := _ponto_pesca
	var texto := ""
	var cor := Color("ffd8a8")
	if motivo == "mordida":
		texto = "O peixe mordeu e foi embora. Arremesse de novo."
	else:
		texto = "O peixe escapou! A linha foi até a ponta."
		var desgaste := Pesca.aplicar_desgaste_falha(personagem, dados_profissoes, catalogo_itens)
		if bool(desgaste.get("quebrou", false)):
			texto += " Sua %s quebrou!" % str(desgaste.get("nome", "vara"))
			cor = Color("ff5c5c")
			_atualizar_inventario()
		else:
			texto += " A vara sofreu %.0f%% de desgaste (agora %.0f%%)." % [
				float(desgaste.get("incremento", 0.0)), float(desgaste.get("desgaste", 0.0))
			]
			cor = Color("ff9090")
		if is_instance_valid(ponto):
			ponto.call("usar")
	_encerrar_pesca()
	_mostrar_mensagem_farm(texto, cor)
	_salvar_personagem()
	_atualizar_painel_profissoes()


func _mostrar_mensagem_farm(texto: String, cor: Color) -> void:
	if rotulo_mensagem_farm == null:
		return
	rotulo_mensagem_farm.text = texto
	rotulo_mensagem_farm.add_theme_color_override("font_color", cor)
	_tempo_mensagem_farm = 5.0


func _atualizar_painel_profissoes() -> void:
	if lista_profissoes == null or rotulo_profissoes == null:
		return
	for filho in lista_profissoes.get_children():
		filho.queue_free()
	if personagem.is_empty():
		rotulo_profissoes.text = "Crie um personagem para ver suas profissões."
		return

	var raca_id := str(personagem.get("raca_id", ""))
	var bloco := Profissoes.bloco_raca(dados_profissoes, raca_id)
	var principal := str(bloco.get("principal", ""))
	var secundaria := str(bloco.get("secundaria", ""))
	var nome_principal := str(Profissoes.obter_profissao(dados_profissoes, principal).get("nome", "—"))
	var nome_secundaria := str(Profissoes.obter_profissao(dados_profissoes, secundaria).get("nome", "—"))
	var ferramenta := Profissoes.ferramenta_da_profissao(dados_profissoes, principal)
	var nome_ferramenta := ferramenta if not ferramenta.is_empty() else "—"
	var equipada := Profissoes.ferramenta_equipada(personagem, dados_profissoes, principal)
	rotulo_profissoes.text = "%s — Principal: %s  |  Secundária: %s\nFerramenta inicial: %s (%s)\nPrincipal: +25%% e 2× achado raro. Secundária: +10%%. Fraca: -10%% a -25%%. Ferramenta equipada: +20%% de coleta." % [
		str(personagem.get("raca", raca_id)), nome_principal, nome_secundaria,
		nome_ferramenta, "equipada" if equipada else "não equipada"
	]

	var cabecalho := Label.new()
	cabecalho.text = "Coleta por profissão — chegue perto de um nó no mundo e aperte E"
	cabecalho.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cabecalho.add_theme_font_size_override("font_size", 16)
	lista_profissoes.add_child(cabecalho)

	for entrada in dados_profissoes.get("profissoes", []):
		if not entrada is Dictionary:
			continue
		var prof: Dictionary = entrada
		var prof_id := str(prof.get("id", ""))
		var linha := VBoxContainer.new()

		var nome := Label.new()
		nome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nome.text = "%s — %s" % [
			str(prof.get("nome", "")),
			Profissoes.texto_afinidade(dados_profissoes, raca_id, prof_id)
		]
		nome.add_theme_color_override("font_color", Profissoes.cor_afinidade(dados_profissoes, raca_id, prof_id))
		linha.add_child(nome)

		var detalhe := Label.new()
		detalhe.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if bool(prof.get("coletavel", false)):
			var chance := Profissoes.chance_achado(personagem, dados_profissoes, prof_id)
			var coletas: Dictionary = personagem.get("coletas_profissao", {})
			var params := Profissoes.parametros_minigame(personagem, dados_profissoes, prof_id, catalogo_itens)
			detalhe.text = "%s\nColeta ×%.2f  |  Achado raro %.0f%%  |  Coletas: %d  |  %s\nMinijogo: velocidade %.2f, fragilidade %.0f%%, desgaste %.0f%%, quebra %.0f%%" % [
				Treinador.texto_progresso(personagem, prof_id),
				Profissoes.multiplicador_coleta(personagem, dados_profissoes, prof_id),
				chance * 100.0, int(coletas.get(prof_id, 0)),
				"ferramenta equipada" if Profissoes.ferramenta_equipada(personagem, dados_profissoes, prof_id) else "sem ferramenta",
				float(params.get("velocidade", 5.0)), float(params.get("fragilidade", 0.0)) * 100.0,
				float(params.get("desgaste_atual", 0.0)), float(params.get("chance_quebra", 0.0)) * 100.0
			]
			detalhe.add_theme_color_override("font_color", Color("c8d6c0"))
		else:
			detalhe.text = "Fora dos nós de coleta por enquanto. " + str(prof.get("descricao", ""))
			detalhe.add_theme_color_override("font_color", Color("a8a8a8"))
		linha.add_child(detalhe)
		lista_profissoes.add_child(linha)


# Aplica de uma vez todos os pontos que estavam só na prévia.
func _confirmar_pontos_pendentes() -> void:
	_redistribuicao_confirmando = false
	if pontos_pendentes.is_empty() or personagem.is_empty():
		return
	for atributo in pontos_pendentes.keys():
		var quantidade := int(pontos_pendentes[atributo])
		for i in quantidade:
			if not Progressao.distribuir_ponto(personagem, str(atributo)):
				break
	pontos_pendentes.clear()
	_salvar_personagem()
	_atualizar_hud_progresso()
	_atualizar_ficha()


func _cancelar_pontos_pendentes() -> void:
	_redistribuicao_confirmando = false
	pontos_pendentes.clear()
	_atualizar_ficha()


# Redistribuição paga (Marco 21): dois toques para confirmar, porque a ação
# devolve todos os pontos gastos e restaura os atributos à base racial.
func _ao_redistribuir_pontos() -> void:
	if personagem.is_empty():
		return
	if not _redistribuicao_confirmando:
		if Progressao.pontos_gastos(personagem) <= 0:
			_avisar_ficha("Nenhum ponto gasto para redistribuir.", Color("ff9b9b"))
			return
		_redistribuicao_confirmando = true
		_avisar_ficha(
			"Confirmar? Os atributos voltam à base racial e todos os pontos ficam livres.",
			Color("ffd23f")
		)
		_atualizar_ficha()
		return
	_redistribuicao_confirmando = false
	var custo := Progressao.custo_redistribuicao(personagem)
	if Mercado.ouro(personagem) < custo:
		_avisar_ficha(
			"Ouro insuficiente. Você tem %d e precisa de %d." % [Mercado.ouro(personagem), custo],
			Color("ff9b9b")
		)
		_atualizar_ficha()
		return
	if not Mercado.gastar_ouro(personagem, custo):
		_avisar_ficha("Não foi possível pagar a redistribuição.", Color("ff9b9b"))
		return
	pontos_pendentes.clear()
	var devolvidos := Progressao.redistribuir_pontos(personagem)
	_registrar_log("geral", "Redistribuiu %d ponto(s) de atributo por %d de ouro." % [devolvidos, custo])
	_salvar_personagem()
	_atualizar_hud_progresso()
	_atualizar_ficha()
	_avisar_ficha("Redistribuição concluída: %d ponto(s) devolvido(s)." % devolvidos, Color("9fe6b0"))


func _avisar_ficha(texto: String, cor: Color) -> void:
	if rotulo_ficha_aviso == null:
		return
	rotulo_ficha_aviso.text = texto
	rotulo_ficha_aviso.add_theme_color_override("font_color", cor)


func _total_pontos_pendentes() -> int:
	var total := 0
	for quantidade in pontos_pendentes.values():
		total += int(quantidade)
	return total


# Cópia do personagem com a prévia aplicada, usada só para exibir números.
func _personagem_previa() -> Dictionary:
	var previa := personagem.duplicate(true)
	if pontos_pendentes.is_empty():
		return previa
	var valores: Dictionary = previa.get("atributos", {}).duplicate(true)
	var multiplicadores: Dictionary = previa.get("multiplicadores", {})
	for atributo in pontos_pendentes:
		valores[atributo] = float(valores.get(atributo, 0.0)) \
			+ float(multiplicadores.get(atributo, 1.0)) * float(pontos_pendentes[atributo])
	previa["atributos"] = valores
	return previa


func _abrir_cena_combate() -> void:
	if is_inside_tree() and not personagem.is_empty():
		_salvar_personagem()
		get_tree().change_scene_to_file(CENA_COMBATE)


func _abrir_cena_masmorra() -> void:
	if is_inside_tree() and not personagem.is_empty():
		_salvar_personagem()
		get_tree().change_scene_to_file(CENA_MASMORRA)


# Marco 26: o Deus lança a nave para o voo em terceira pessoa. A checagem
# fica separada da troca de cena para o teste conseguir exercitá-la.
func _abrir_cena_nave() -> void:
	if not is_inside_tree():
		return
	if _preparar_lancamento_nave():
		get_tree().change_scene_to_file(CENA_NAVE)


func _preparar_lancamento_nave() -> bool:
	if personagem.is_empty():
		return false
	var checagem := Nave.pode_lancar(personagem, dados_nave)
	if not bool(checagem.get("ok", false)):
		_mostrar_mensagem_farm(str(checagem.get("texto", "")), Color("ff9b9b"))
		return false
	_salvar_personagem()
	return true


func _conceder_xp(quantidade: int) -> void:
	if personagem.is_empty():
		return
	var niveis_ganhos: int = Progressao.conceder_xp(personagem, quantidade)
	var evolucoes := _verificar_evolucao_classe(true)
	_salvar_personagem()
	_atualizar_hud_progresso()
	_atualizar_ficha()
	_atualizar_habilidades()
	if niveis_ganhos > 0:
		print("Subiu %d nível(is)! Agora está no nível %d." % [niveis_ganhos, personagem["nivel"]])
		_registrar_log("geral", "Subiu para o nível %d." % int(personagem["nivel"]))
	if not evolucoes.is_empty():
		print("Classe evoluída para %s." % str(evolucoes[evolucoes.size() - 1]))


# Marco 14 revisado: no nível 30 o jogador escolhe o ramo no painel K;
# no nível 60 a forma final é automática. Devolve os nomes alcançados.
func _verificar_evolucao_classe(mostrar_aviso: bool) -> Array:
	if personagem.is_empty():
		return []
	var nomes := SistemaHabilidades.evoluir_se_possivel(personagem, dados_habilidades)
	if not nomes.is_empty():
		_salvar_personagem()
		if mostrar_aviso:
			_mostrar_mensagem_farm(
				"Classe evoluída para %s! Atributos bônus aplicados." % str(nomes[nomes.size() - 1]),
				Color("ffd23f")
			)
			_registrar_log("geral", "Classe evoluída para %s." % str(nomes[nomes.size() - 1]))
		return nomes
	if mostrar_aviso and not bool(personagem.get("aviso_ramo_mostrado", false)):
		var atual := SistemaHabilidades.obter_classe(dados_habilidades, str(personagem.get("classe_id", "")))
		var opcoes := SistemaHabilidades.opcoes_evolucao(dados_habilidades, personagem)
		if not opcoes.is_empty():
			personagem["aviso_ramo_mostrado"] = true
			_salvar_personagem()
			_mostrar_mensagem_farm(
				"Nível %d: escolha seu próximo estágio no painel K (tecla K)." % int(atual.get("proximo_nivel", 0)),
				Color("ffd23f")
			)
	return []


func _ao_pedir_ponto(atributo: String) -> void:
	if personagem.is_empty() or not Progressao.ATRIBUTOS.has(atributo):
		return
	if _total_pontos_pendentes() >= int(personagem.get("pontos_atributo", 0)):
		return
	pontos_pendentes[atributo] = int(pontos_pendentes.get(atributo, 0)) + 1
	_atualizar_ficha()


# Marco 14: monta o seletor só com as 3 classes da raça.
func _montar_seletor_classes() -> void:
	if seletor_classe == null or personagem.is_empty():
		return
	seletor_classe.clear()
	seletor_classe.add_item("Selecione uma das 3 linhagens da raça")
	seletor_classe.set_item_metadata(0, "")
	var raca_id := str(personagem.get("raca_id", ""))
	for classe_id in SistemaHabilidades.classes_da_raca(dados_habilidades, raca_id):
		var classe := SistemaHabilidades.obter_classe(dados_habilidades, str(classe_id))
		if classe.is_empty():
			continue
		seletor_classe.add_item(str(classe.get("nome", "Classe")))
		seletor_classe.set_item_metadata(seletor_classe.item_count - 1, str(classe.get("id", "")))
	seletor_classe.select(0)


func _ao_selecionar_classe(indice: int) -> void:
	if rotulo_previa_classe == null:
		return
	var classe_id := ""
	if seletor_classe != null and indice >= 0 and indice < seletor_classe.item_count:
		classe_id = str(seletor_classe.get_item_metadata(indice))
	var classe := SistemaHabilidades.obter_classe(dados_habilidades, classe_id)
	if classe.is_empty():
		rotulo_previa_classe.visible = false
		rotulo_previa_classe.text = ""
		if botao_escolher_classe != null:
			botao_escolher_classe.disabled = true
		return
	rotulo_previa_classe.visible = true
	rotulo_previa_classe.text = _texto_previa_classe(classe)
	if botao_escolher_classe != null:
		botao_escolher_classe.disabled = not SistemaHabilidades.pode_escolher_classe(personagem, dados_habilidades)


func _texto_previa_classe(classe: Dictionary) -> String:
	var nomes := {
		"forca": "Força", "destreza": "Destreza", "inteligencia": "Inteligência",
		"vitalidade": "Vitalidade", "sabedoria": "Sabedoria", "carisma": "Carisma"
	}
	var atributos: PackedStringArray = []
	for atributo in classe.get("atributos_principais", []):
		atributos.append(str(nomes.get(str(atributo), atributo)))
	var afinidade := SistemaHabilidades.tem_afinidade(personagem, classe)
	var caminho := SistemaHabilidades.caminho_linhagem(dados_habilidades, str(classe.get("id", "")))
	var estagios: PackedStringArray = []
	for etapa in caminho:
		if etapa is Dictionary:
			estagios.append("%s (nv %d)" % [str(etapa.get("nome", "")), int(etapa.get("nivel", 0))])
	var arvore := SistemaHabilidades.arvore_linhagem(dados_habilidades, str(classe.get("linhagem", "")))
	var texto_arvore := ""
	var niveis: Array = arvore.get("niveis", [])
	if not niveis.is_empty():
		var contagens: PackedStringArray = []
		for nivel in niveis:
			if nivel is Array:
				contagens.append(str(nivel.size()))
		texto_arvore = "\nÁrvore da linhagem: %d nós (%s por estágio)" % [
			int(arvore.get("total", 0)), " / ".join(contagens)
		]
	var opcoes: PackedStringArray = []
	for filho_id in classe.get("opcoes_evolucao", []):
		var filho := SistemaHabilidades.obter_classe(dados_habilidades, str(filho_id))
		if not filho.is_empty():
			opcoes.append(str(filho.get("nome", "")))
	var texto_opcoes := ""
	if opcoes.is_empty():
		texto_opcoes = "\nEsta é uma forma final da linhagem."
	else:
		texto_opcoes = "\nPróximas opções (nível %d): %s" % [
			int(classe.get("proximo_nivel", 0)), " ou ".join(opcoes)
		]
	var foco := str(classe.get("foco", ""))
	var linhas := PackedStringArray()
	for habilidade in classe.get("habilidades", []):
		var marca := ""
		if habilidade.has("substitui_nome"):
			marca = " (substitui %s)" % str(habilidade.get("substitui_nome", ""))
		linhas.append("• %s (nível %d) — %s, %d mana, recarga %d%s" % [
			str(habilidade.get("nome", "")), int(habilidade.get("nivel_desbloqueio", 1)),
			_tipo_habilidade_texto(str(habilidade.get("tipo", ""))),
			SistemaHabilidades.custo_mana(habilidade), SistemaHabilidades.recarga(habilidade), marca
		])
	var bonus: Dictionary = classe.get("bonus_atributos", {})
	var texto_bonus := ""
	if not bonus.is_empty():
		var partes: PackedStringArray = []
		for atributo in bonus:
			partes.append("+%d %s" % [int(bonus[atributo]), str(nomes.get(str(atributo), atributo))])
		texto_bonus = "\nBônus deste estágio: " + ", ".join(partes)
	var estagio := int(classe.get("estagio", 0)) + 1
	var total_estagios := maxi(1, int(classe.get("total_estagios", 5)))
	return "%s — %s\nEstágio: %d/%d | Caminho: %s\nFoco: %s | Atributos principais: %s%s%s%s%s\n%d habilidades ativas\n%s" % [
		str(classe.get("nome", "")), str(classe.get("tipo", "")),
		estagio, total_estagios, " → ".join(estagios),
		_nome_foco(foco) if not foco.is_empty() else "—",
		", ".join(atributos), "  |  afinidade racial +10%" if afinidade else "",
		texto_bonus, texto_arvore, texto_opcoes,
		classe.get("habilidades", []).size(), "\n".join(linhas)
	]


func _nome_foco(foco: String) -> String:
	match foco:
		"dano": return "Dano"
		"defesa": return "Defesa"
		"cura": return "Cura"
		"magia": return "Magia"
		"controle": return "Controle"
		"suporte": return "Suporte"
		_: return "—"


func _escolher_classe() -> void:
	if seletor_classe == null or seletor_classe.selected < 0:
		return
	var classe_id := str(seletor_classe.get_item_metadata(seletor_classe.selected))
	var erro := SistemaHabilidades.escolher_classe(personagem, dados_habilidades, classe_id)
	if not erro.is_empty():
		rotulo_estado_classe.text = erro
		return
	_salvar_personagem()
	_atualizar_habilidades()


# Preenche o seletor com os 2 próximos estágios da linhagem.
func _montar_seletor_evolucao(opcoes: Array) -> void:
	if seletor_evolucao == null:
		return
	var selecionado := ""
	if seletor_evolucao.selected >= 0 and seletor_evolucao.selected < seletor_evolucao.item_count:
		selecionado = str(seletor_evolucao.get_item_metadata(seletor_evolucao.selected))
	var nivel := 0
	if not opcoes.is_empty() and opcoes[0] is Dictionary:
		nivel = int(opcoes[0].get("nivel", 0))
	seletor_evolucao.clear()
	seletor_evolucao.add_item("Selecione o próximo estágio (nível %d)" % nivel)
	seletor_evolucao.set_item_metadata(0, "")
	var indice_selecionado := 0
	for opcao in opcoes:
		if not opcao is Dictionary:
			continue
		var classe: Dictionary = opcao
		seletor_evolucao.add_item("%s — foco %s" % [
			str(classe.get("nome", "Estágio")), _nome_foco(str(classe.get("foco", "")))
		])
		seletor_evolucao.set_item_metadata(seletor_evolucao.item_count - 1, str(classe.get("id", "")))
		if str(classe.get("id", "")) == selecionado:
			indice_selecionado = seletor_evolucao.item_count - 1
	seletor_evolucao.select(indice_selecionado)


func _ao_selecionar_evolucao(indice: int) -> void:
	if rotulo_previa_classe == null or seletor_evolucao == null:
		return
	var classe_id := ""
	if indice >= 0 and indice < seletor_evolucao.item_count:
		classe_id = str(seletor_evolucao.get_item_metadata(indice))
	var classe := SistemaHabilidades.obter_classe(dados_habilidades, classe_id)
	if classe.is_empty():
		rotulo_previa_classe.visible = false
		rotulo_previa_classe.text = ""
		if botao_evoluir != null:
			botao_evoluir.disabled = true
		return
	rotulo_previa_classe.visible = true
	rotulo_previa_classe.text = _texto_previa_classe(classe)
	if botao_evoluir != null:
		botao_evoluir.disabled = false


func _evoluir_classe() -> void:
	if seletor_evolucao == null or seletor_evolucao.selected < 0:
		return
	var classe_id := str(seletor_evolucao.get_item_metadata(seletor_evolucao.selected))
	var erro := SistemaHabilidades.evoluir_classe(personagem, dados_habilidades, classe_id)
	if not erro.is_empty():
		rotulo_estado_classe.text = erro
		return
	_salvar_personagem()
	_atualizar_habilidades()
	var classe := SistemaHabilidades.obter_classe(dados_habilidades, classe_id)
	_mostrar_mensagem_farm(
		"Ramo escolhido: %s (%s)." % [
			str(classe.get("nome", "Ramo")), _nome_foco(str(classe.get("foco", "")))
		],
		Color("ffd23f")
	)


func _ao_subir_rank(habilidade_id: String, tipo: String) -> void:
	var habilidade := _buscar_habilidade(habilidade_id, tipo)
	if SistemaHabilidades.subir_rank(personagem, habilidade, tipo):
		_salvar_personagem()
		_atualizar_habilidades()


func _buscar_habilidade(habilidade_id: String, tipo: String) -> Dictionary:
	var habilidades: Array = []
	if tipo == "racial":
		var raca: Dictionary = dados_habilidades.get("racas", {}).get(str(personagem.get("raca_id", "")), {})
		habilidades = raca.get("habilidades", [])
	else:
		var classe := SistemaHabilidades.obter_classe(dados_habilidades, str(personagem.get("classe_id", "")))
		habilidades = classe.get("habilidades", [])
	for habilidade in habilidades:
		if str(habilidade.get("id", "")) == habilidade_id:
			return habilidade
	return {}


func _atualizar_habilidades() -> void:
	if lista_habilidades == null or personagem.is_empty():
		return
	for filho in lista_habilidades.get_children():
		filho.queue_free()

	var nivel := int(personagem.get("nivel", 1))
	var pontos := int(personagem.get("pontos_habilidade", 0))
	rotulo_pontos_habilidade.text = "Nível %d  |  Pontos de habilidade: %d" % [nivel, pontos]
	var raca_id := str(personagem.get("raca_id", ""))
	var raca: Dictionary = dados_habilidades.get("racas", {}).get(raca_id, {})
	var inata: Dictionary = raca.get("inata", {})
	rotulo_habilidade_inata.text = "Inata — %s: %s\nEfeito: %s" % [
		inata.get("nome", "—"), inata.get("descricao", ""),
		SistemaRacas.efeito_texto(raca_id)
	]

	var classe_id := str(personagem.get("classe_id", ""))
	var classe: Dictionary = SistemaHabilidades.obter_classe(dados_habilidades, classe_id)
	if classe_id.is_empty() or classe.is_empty():
		if seletor_classe.item_count <= 1:
			_montar_seletor_classes()
		seletor_classe.visible = true
		botao_escolher_classe.visible = true
		seletor_evolucao.visible = false
		botao_evoluir.visible = false
		rotulo_previa_classe.visible = false
		if nivel < 10:
			rotulo_estado_classe.text = "As 3 linhagens da sua raça estão no seletor. A escolha fica disponível no nível 10."
		else:
			rotulo_estado_classe.text = "Escolha uma das 3 linhagens da sua raça. A escolha é definitiva; as evoluções vêm nos níveis 30, 50, 70 e 90."
		_ao_selecionar_classe(seletor_classe.selected)
	else:
		seletor_classe.visible = false
		botao_escolher_classe.visible = false
		var opcoes := SistemaHabilidades.opcoes_evolucao(dados_habilidades, personagem)
		if not opcoes.is_empty():
			_montar_seletor_evolucao(opcoes)
			seletor_evolucao.visible = true
			botao_evoluir.visible = true
			rotulo_previa_classe.visible = false
			rotulo_previa_classe.text = ""
			_ao_selecionar_evolucao(seletor_evolucao.selected)
		else:
			seletor_evolucao.visible = false
			botao_evoluir.visible = false
			rotulo_previa_classe.visible = false
			rotulo_previa_classe.text = ""
		var afinidade := SistemaHabilidades.tem_afinidade(personagem, classe)
		var estagio := int(classe.get("estagio", 0)) + 1
		var total := maxi(1, int(classe.get("total_estagios", 5)))
		var caminho := SistemaHabilidades.caminho_linhagem(dados_habilidades, classe_id)
		var nomes_caminho: PackedStringArray = []
		for etapa in caminho:
			if etapa is Dictionary:
				nomes_caminho.append(str(etapa.get("nome", "")))
		var texto_status := "Classe: %s — estágio %d/%d | foco: %s | afinidade racial: %s\nCaminho: %s" % [
			str(classe.get("nome", "")), estagio, total,
			_nome_foco(str(classe.get("foco", ""))), "+10%" if afinidade else "não",
			" → ".join(nomes_caminho)
		]
		if classe.get("opcoes_evolucao", []).is_empty():
			texto_status += "\nForma final da linhagem."
		elif nivel < int(classe.get("proximo_nivel", 0)):
			texto_status += "\nPróxima evolução no nível %d." % int(classe.get("proximo_nivel", 0))
		else:
			texto_status += "\nEscolha um dos 2 próximos estágios abaixo."
		rotulo_estado_classe.text = texto_status

	if classe.is_empty():
		_adicionar_titulo_habilidade("Habilidade básica racial")
		var basica := SistemaHabilidades.habilidade_basica(personagem, dados_habilidades)
		if not basica.is_empty():
			_adicionar_linha_habilidade(basica, "classe", {})
	elif str(classe.get("tipo", "")) == "evolutiva":
		_adicionar_titulo_habilidade("Habilidades de classe")
		for habilidade in classe.get("habilidades", []):
			_adicionar_linha_habilidade(habilidade, "classe", classe)
	else:
		# Arquétipos antigos continuam mostrando as habilidades raciais.
		_adicionar_titulo_habilidade("Habilidades raciais")
		for habilidade in raca.get("habilidades", []):
			_adicionar_linha_habilidade(habilidade, "racial", {})
		_adicionar_titulo_habilidade("Habilidades de classe")
		for habilidade in classe.get("habilidades", []):
			_adicionar_linha_habilidade(habilidade, "classe", classe)

	# Marco 13: habilidades que vêm dos itens equipados (só único, lendário e supremo).
	var do_equipamento: Array = Equipamento.habilidades_equipamento(personagem, catalogo_itens)
	if not do_equipamento.is_empty():
		_adicionar_titulo_habilidade("Habilidades do equipamento")
		for entrada in do_equipamento:
			var habilidade_item: Dictionary = entrada["habilidade"]
			_adicionar_linha_habilidade(habilidade_item, "equipamento", {})


func _tipo_habilidade_texto(tipo: String) -> String:
	match tipo:
		"dano": return "Dano"
		"cura": return "Cura"
		"defesa": return "Defesa"
		"buff": return "Suporte"
		_: return "Fora de combate"


func _adicionar_titulo_habilidade(texto: String) -> void:
	var titulo := Label.new()
	titulo.text = texto
	titulo.add_theme_font_size_override("font_size", 17)
	lista_habilidades.add_child(titulo)


# Marco 35: ícone da escola ao lado do nome da habilidade. Se o SVG não
# carregar, devolve o próprio Label para a lista continuar igual.
func _cabecalho_habilidade(habilidade: Dictionary, nome: Label) -> Control:
	var escola := IconeHabilidade.tipo_de_habilidade(habilidade)
	var textura := IconeHabilidade.textura_tipo(escola)
	if textura == null:
		return nome
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 8)
	var selo := TextureRect.new()
	selo.texture = textura
	selo.custom_minimum_size = Vector2(26.0, 26.0)
	selo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	selo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	selo.tooltip_text = IconeHabilidade.rotulo_tipo(escola)
	linha.add_child(selo)
	linha.add_child(nome)
	return linha


func _adicionar_linha_habilidade(habilidade: Dictionary, tipo: String, classe: Dictionary) -> void:
	var id := str(habilidade.get("id", ""))
	var ranks: Dictionary = personagem.get("ranks_habilidade", {})
	var rank := int(ranks.get(id, 0))
	var requisito := int(habilidade.get("nivel_desbloqueio", 1))
	var desbloqueada := int(personagem.get("nivel", 1)) >= requisito
	var efeito := SistemaHabilidades.efeito_percentual(personagem, habilidade, tipo, classe)
	var vinda_de_item := tipo == "equipamento"
	var bloco := VBoxContainer.new()
	var nome := Label.new()
	nome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if vinda_de_item:
		nome.text = "%s — habilidade do item" % str(habilidade.get("nome", "Habilidade"))
	else:
		nome.text = "%s — Rank %d/%d%s" % [
			str(habilidade.get("nome", "Habilidade")), rank, SistemaHabilidades.MAXIMO_RANK,
			" — efeito %d%%" % efeito if rank > 0 else " — sem rank"
		]
	bloco.add_child(_cabecalho_habilidade(habilidade, nome))
	var descricao := Label.new()
	descricao.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	descricao.text = str(habilidade.get("descricao", ""))
	var atributos: PackedStringArray = []
	var nomes_atributos := {
		"forca":"Força", "destreza":"Destreza", "inteligencia":"Inteligência",
		"vitalidade":"Vitalidade", "sabedoria":"Sabedoria", "carisma":"Carisma"
	}
	for atributo in habilidade.get("atributos", []):
		atributos.append(str(nomes_atributos.get(str(atributo), atributo)))
	descricao.text += "\nEscala com: %s" % ", ".join(atributos)
	descricao.text += "\nMana: %d  |  Recarga: %d turno(s)  |  %s" % [
		SistemaHabilidades.custo_mana(habilidade),
		SistemaHabilidades.recarga(habilidade),
		_tipo_habilidade_texto(str(habilidade.get("tipo", "")))
	]
	if not desbloqueada:
		descricao.text += "  |  Desbloqueia no nível %d" % requisito
	if tipo == "classe" and SistemaHabilidades.tem_afinidade(personagem, classe):
		descricao.text += "  |  Afinidade: +10%"
	bloco.add_child(descricao)
	if vinda_de_item:
		# Habilidades de item não evoluem com pontos de habilidade.
		var aviso := Label.new()
		aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		aviso.text = "Habilidade do item — não usa pontos de habilidade."
		aviso.add_theme_color_override("font_color", Color("c8b6ff"))
		bloco.add_child(aviso)
	else:
		var botao := Button.new()
		botao.text = "Aumentar rank (1 ponto)"
		botao.disabled = not SistemaHabilidades.pode_subir_rank(personagem, habilidade, tipo)
		botao.pressed.connect(_ao_subir_rank.bind(id, tipo))
		bloco.add_child(botao)
	lista_habilidades.add_child(bloco)


func _atualizar_inventario() -> void:
	if lista_itens == null or personagem.is_empty():
		return
	# remove_child antes de queue_free: o teste e o próximo frame não veem
	# células antigas duplicadas enquanto a exclusão é adiada.
	for filho in lista_itens.get_children():
		lista_itens.remove_child(filho)
		filho.queue_free()
	if grade_itens != null:
		for filho in grade_itens.get_children():
			grade_itens.remove_child(filho)
			filho.queue_free()
	if rotulo_aviso_inventario != null:
		rotulo_aviso_inventario.text = ""

	_adicionar_titulo_inventario("Equipado")
	for slot in Equipamento.SLOTS:
		_adicionar_linha_equipada(slot)

	var itens := SistemaInventario.listar_itens(personagem, catalogo_itens)
	var total := 0
	for item in itens:
		total += int(item.get("quantidade", 0))
	rotulo_contagem_itens.text = "Equipados: %d/3  |  Tipos na mochila: %d  |  Itens totais: %d  |  Filtro: %s" % [
		_quantidade_equipada(), itens.size(), total,
		IconeSistema.rotulo_categoria(_filtro_inventario) if _filtro_inventario != "todos" else "Todos",
	]

	var filtrados := IconeSistema.ordenar_itens(
		IconeSistema.filtrar_itens(itens, _filtro_inventario), _ordenacao_inventario
	)
	_atualizar_botoes_filtro()
	if grade_itens != null:
		if filtrados.is_empty():
			var vazio := Label.new()
			vazio.text = "Nenhum item neste filtro. Explore a masmorra ou troque de categoria."
			vazio.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			grade_itens.add_child(vazio)
		else:
			for item in filtrados:
				_adicionar_celula_item(item)

	# Mantém uma seleção válida mesmo depois de filtrar ou equipar.
	if not _item_selecionado_inventario.is_empty():
		var ainda_existe := false
		for item in itens:
			if str(item.get("id", "")) == _item_selecionado_inventario:
				ainda_existe = true
				break
		if not ainda_existe:
			_item_selecionado_inventario = ""
	if _item_selecionado_inventario.is_empty() and not filtrados.is_empty():
		_item_selecionado_inventario = str(filtrados[0].get("id", ""))
	_atualizar_detalhe_item(itens)
	_atualizar_resumo_conjuntos()
	_atualizar_resumo_armazenamento()


func _indice_ordenacao(modo: String) -> int:
	match modo:
		"raridade":
			return 1
		"quantidade":
			return 2
		"categoria":
			return 3
	return 0


# Marcos 32: reaplica as peças visuais quando o equipamento muda. O jogador
# pode ser nulo em cenas de teste que só montam a UI.
func _atualizar_visual_equipamento() -> void:
	if not is_instance_valid(jogador_atual) or personagem.is_empty():
		return
	if jogador_atual.has_method("atualizar_equipamento_visual"):
		jogador_atual.call("atualizar_equipamento_visual", personagem, catalogo_itens)


func _atualizar_resumo_conjuntos() -> void:
	if rotulo_conjuntos == null:
		return
	rotulo_conjuntos.text = Conjuntos.texto_painel(personagem, catalogo_itens, dados_conjuntos)


func _atualizar_resumo_armazenamento() -> void:
	if rotulo_armazenamento == null:
		return
	rotulo_armazenamento.text = Armazenamento.texto_painel(personagem, catalogo_itens, dados_armazenamento)


func _ao_guardar_bau() -> void:
	if rotulo_aviso_inventario == null:
		return
	if _item_selecionado_inventario.is_empty():
		rotulo_aviso_inventario.text = "Selecione um item da mochila primeiro."
		return
	var resultado := Armazenamento.guardar(
		personagem, "base", _item_selecionado_inventario, 1, catalogo_itens, dados_armazenamento
	)
	rotulo_aviso_inventario.text = str(resultado.get("texto", ""))
	if bool(resultado.get("ok", false)):
		_codex_apos_item()
		_salvar_personagem()
		_atualizar_inventario()


func _ao_retirar_bau() -> void:
	if rotulo_aviso_inventario == null:
		return
	var itens := Armazenamento.itens_bau(personagem, "base")
	var escolhido := ""
	for item_id in itens:
		if int(itens[item_id]) > 0:
			escolhido = str(item_id)
			break
	if escolhido.is_empty():
		rotulo_aviso_inventario.text = "O baú da base está vazio."
		return
	var resultado := Armazenamento.retirar(
		personagem, "base", escolhido, 1, catalogo_itens, dados_armazenamento
	)
	rotulo_aviso_inventario.text = str(resultado.get("texto", ""))
	if bool(resultado.get("ok", false)):
		_codex_apos_item()
		_salvar_personagem()
		_atualizar_inventario()


func _ao_transferir_bau() -> void:
	if rotulo_aviso_inventario == null:
		return
	var itens := Armazenamento.itens_bau(personagem, "base")
	var escolhido := ""
	for item_id in itens:
		if int(itens[item_id]) > 0:
			escolhido = str(item_id)
			break
	if escolhido.is_empty():
		rotulo_aviso_inventario.text = "O baú da base está vazio."
		return
	var resultado := Armazenamento.transferir(
		personagem, "base", "refugio", escolhido, 1, catalogo_itens, dados_armazenamento
	)
	rotulo_aviso_inventario.text = str(resultado.get("texto", ""))
	if bool(resultado.get("ok", false)):
		_salvar_personagem()
		_atualizar_inventario()


# O codex registra o que entra na mochila. Depois de qualquer troca de baú
# sincronizamos a mochila inteira; é barato e cobre coletas antigas.
func _codex_apos_item() -> void:
	Codex.sincronizar_inventario(personagem, catalogo_itens, dados_codex)


func _ao_filtrar_inventario(filtro: String) -> void:
	_filtro_inventario = filtro
	_item_selecionado_inventario = ""
	_atualizar_inventario()


func _ao_ordenar_inventario(indice: int) -> void:
	var modos := ["nome", "raridade", "quantidade", "categoria"]
	_ordenacao_inventario = modos[clampi(indice, 0, modos.size() - 1)]
	_atualizar_inventario()


func _atualizar_botoes_filtro() -> void:
	for chave in _botoes_filtro_inventario:
		var botao: Button = _botoes_filtro_inventario[chave]
		if botao != null:
			botao.button_pressed = str(chave) == _filtro_inventario


# Uma célula da grade: ícone vetorial, nome curto e quantidade. O tooltip
# repete os dados completos para leitores de tela e para quem prefere texto.
func _adicionar_celula_item(item: Dictionary) -> void:
	if grade_itens == null:
		return
	var item_id := str(item.get("id", ""))
	var quantidade := int(item.get("quantidade", 0))
	var celula := VBoxContainer.new()
	celula.custom_minimum_size = Vector2(78.0, 86.0)
	celula.mouse_filter = Control.MOUSE_FILTER_STOP
	celula.tooltip_text = IconeSistema.texto_tooltip(item, quantidade)
	celula.add_theme_constant_override("separation", 2)
	celula.gui_input.connect(_ao_clicar_celula_item.bind(item_id))

	var moldura := PanelContainer.new()
	moldura.custom_minimum_size = Vector2(56.0, 56.0)
	moldura.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var estilo := StyleBoxFlat.new()
	var selecionado := item_id == _item_selecionado_inventario
	estilo.bg_color = Color(0.10, 0.12, 0.16, 0.85) if not selecionado else Color(0.18, 0.24, 0.34, 0.95)
	estilo.border_color = Equipamento.cor_raridade(str(item.get("raridade", "")))
	estilo.set_border_width_all(2 if selecionado else 1)
	estilo.set_corner_radius_all(6)
	moldura.add_theme_stylebox_override("panel", estilo)
	var icone := IconeItem.new()
	icone.configurar(item, quantidade)
	icone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	moldura.add_child(icone)
	celula.add_child(moldura)

	var nome := Label.new()
	nome.text = str(item.get("nome", "Item"))
	nome.custom_minimum_size = Vector2(74.0, 0.0)
	nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nome.add_theme_font_size_override("font_size", 10)
	nome.add_theme_color_override("font_color", Equipamento.cor_raridade(str(item.get("raridade", ""))))
	nome.mouse_filter = Control.MOUSE_FILTER_IGNORE
	celula.add_child(nome)
	if quantidade > 1:
		var qtd := Label.new()
		qtd.text = "×%d" % quantidade
		qtd.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		qtd.add_theme_font_size_override("font_size", 10)
		qtd.mouse_filter = Control.MOUSE_FILTER_IGNORE
		celula.add_child(qtd)
	grade_itens.add_child(celula)


func _ao_clicar_celula_item(evento: InputEvent, item_id: String) -> void:
	var clique := evento as InputEventMouseButton
	if clique == null or not clique.pressed or clique.button_index != MOUSE_BUTTON_LEFT:
		return
	_item_selecionado_inventario = item_id
	_atualizar_inventario()
	get_viewport().set_input_as_handled()


func _atualizar_detalhe_item(itens: Array) -> void:
	if rotulo_detalhe_item == null:
		return
	var item := {}
	for entrada in itens:
		if entrada is Dictionary and str(entrada.get("id", "")) == _item_selecionado_inventario:
			item = entrada
			break
	if item.is_empty():
		rotulo_detalhe_item.text = "Selecione um item da mochila para ver os detalhes."
		if botao_equipar_detalhe != null:
			botao_equipar_detalhe.visible = false
		return
	var texto := IconeSistema.texto_tooltip(item, int(item.get("quantidade", 0)))
	if Equipamento.eh_equipavel(item):
		texto += "\n\n" + _texto_comparacao(item)
		var texto_conjunto := Conjuntos.texto_item(personagem, item, catalogo_itens, dados_conjuntos)
		if not texto_conjunto.is_empty():
			texto += "\n\n" + texto_conjunto
	rotulo_detalhe_item.text = texto
	rotulo_detalhe_item.add_theme_color_override(
		"font_color", Equipamento.cor_raridade(str(item.get("raridade", "")))
	)
	if botao_equipar_detalhe != null:
		botao_equipar_detalhe.visible = Equipamento.eh_equipavel(item)
		botao_equipar_detalhe.disabled = int(personagem.get("nivel", 1)) < int(item.get("requisito_nivel", 1))
		botao_equipar_detalhe.set_meta("item_id", str(item.get("id", "")))


# Compara o candidato com o item já equipado no mesmo slot. A comparação é
# textual e soma apenas os campos que o jogo realmente usa em combate.
func _texto_comparacao(item: Dictionary) -> String:
	var slot := str(item.get("slot", ""))
	if slot.is_empty():
		return "Este item não ocupa slot de equipamento."
	var equipado := Equipamento.item_equipado(personagem, slot, catalogo_itens)
	if equipado.is_empty():
		return "Nenhum item equipado em %s." % str(Equipamento.NOMES_SLOTS.get(slot, slot))
	var partes: PackedStringArray = []
	var dano := float(item.get("dano", 0.0)) - float(equipado.get("dano", 0.0))
	if not is_zero_approx(dano):
		partes.append("Dano %+d" % roundi(dano))
	var defesa := float(item.get("defesa", 0.0)) - float(equipado.get("defesa", 0.0))
	if not is_zero_approx(defesa):
		partes.append("Defesa %+d" % roundi(defesa))
	var atributos: Dictionary = item.get("bonus_atributos", {})
	var atributos_atuais: Dictionary = equipado.get("bonus_atributos", {})
	var chaves: Array = atributos.keys()
	for chave in atributos_atuais:
		if not chaves.has(chave):
			chaves.append(chave)
	for chave in chaves:
		var diferenca := float(atributos.get(chave, 0.0)) - float(atributos_atuais.get(chave, 0.0))
		if not is_zero_approx(diferenca):
			partes.append("%s %+d" % [str(chave).capitalize(), roundi(diferenca)])
	if partes.is_empty():
		return "Bônus equivalentes ao item equipado."
	return "Comparado a %s: %s" % [str(equipado.get("nome", "equipado")), ", ".join(partes)]


func _ao_equipar_selecionado() -> void:
	if botao_equipar_detalhe == null:
		return
	var item_id := str(botao_equipar_detalhe.get_meta("item_id", ""))
	if not item_id.is_empty():
		_ao_equipar(item_id)


func _quantidade_equipada() -> int:
	var total := 0
	for slot in Equipamento.SLOTS:
		if not Equipamento.item_equipado(personagem, slot, catalogo_itens).is_empty():
			total += 1
	return total


func _adicionar_titulo_inventario(texto: String) -> void:
	var titulo := Label.new()
	titulo.text = texto
	titulo.add_theme_font_size_override("font_size", 17)
	lista_itens.add_child(titulo)


func _adicionar_linha_equipada(slot: String) -> void:
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 8)
	var item := Equipamento.item_equipado(personagem, slot, catalogo_itens)
	if not item.is_empty():
		var icone := IconeItem.new()
		icone.configurar(item, 1)
		icone.custom_minimum_size = Vector2(44.0, 44.0)
		icone.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		linha.add_child(icone)
	else:
		var vazio_icone := PanelContainer.new()
		vazio_icone.custom_minimum_size = Vector2(44.0, 44.0)
		var estilo := StyleBoxFlat.new()
		estilo.bg_color = Color(0.08, 0.09, 0.12, 0.7)
		estilo.border_color = Color(0.3, 0.34, 0.4, 0.8)
		estilo.set_border_width_all(1)
		estilo.set_corner_radius_all(4)
		vazio_icone.add_theme_stylebox_override("panel", estilo)
		linha.add_child(vazio_icone)
	var texto := Label.new()
	texto.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texto.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	texto.text = "%s: %s" % [
		str(Equipamento.NOMES_SLOTS.get(slot, slot)),
		str(item.get("nome", "—")) if not item.is_empty() else "vazio"
	]
	if not item.is_empty():
		texto.add_theme_color_override("font_color", Equipamento.cor_raridade(str(item.get("raridade", ""))))
	linha.add_child(texto)
	if not item.is_empty():
		var botao := Button.new()
		botao.text = "Desequipar"
		botao.pressed.connect(_ao_desequipar.bind(slot))
		linha.add_child(botao)
	lista_itens.add_child(linha)


func _texto_bonus_item(item: Dictionary) -> String:
	var partes: PackedStringArray = []
	var dano := float(item.get("dano", 0.0))
	if dano > 0.0:
		partes.append("Dano +%d" % roundi(dano))
	var defesa := float(item.get("defesa", 0.0))
	if defesa > 0.0:
		partes.append("Defesa +%d" % roundi(defesa))
	var nomes := {
		"forca": "Força", "destreza": "Destreza", "inteligencia": "Inteligência",
		"vitalidade": "Vitalidade", "sabedoria": "Sabedoria", "carisma": "Carisma"
	}
	var atributos: Dictionary = item.get("bonus_atributos", {})
	for atributo in atributos:
		partes.append("+%d %s" % [roundi(float(atributos[atributo])), str(nomes.get(atributo, atributo))])
	if int(item.get("requisito_nivel", 1)) > 1:
		partes.append("Nível %d" % int(item.get("requisito_nivel", 1)))
	for habilidade in item.get("habilidades", []):
		partes.append("Habilidade: %s" % str(habilidade.get("nome", "")))
	return "  |  ".join(partes)


func _ao_equipar(item_id: String) -> void:
	var erro := Equipamento.equipar(personagem, item_id, catalogo_itens)
	if not erro.is_empty():
		rotulo_aviso_inventario.text = erro
		return
	_salvar_personagem()
	_atualizar_visual_equipamento()
	_atualizar_inventario()
	_atualizar_ficha()
	_atualizar_habilidades()


func _ao_desequipar(slot: String) -> void:
	if Equipamento.desequipar(personagem, slot, catalogo_itens):
		_salvar_personagem()
		_atualizar_visual_equipamento()
		_atualizar_inventario()
		_atualizar_ficha()
		_atualizar_habilidades()


# --- Painel da base e fazenda (Marco 19) ---

func _criar_painel_base(camada: CanvasLayer) -> void:
	painel_base = PanelContainer.new()
	painel_base.anchor_left = 0.5
	painel_base.anchor_right = 0.5
	painel_base.anchor_top = 0.5
	painel_base.anchor_bottom = 0.5
	painel_base.offset_left = -430.0
	painel_base.offset_right = 430.0
	painel_base.offset_top = -300.0
	painel_base.offset_bottom = 300.0
	painel_base.custom_minimum_size = Vector2(860.0, 600.0)
	painel_base.visible = false
	camada.add_child(painel_base)

	var margem := MarginContainer.new()
	margem.add_theme_constant_override("margin_left", 18)
	margem.add_theme_constant_override("margin_right", 18)
	margem.add_theme_constant_override("margin_top", 12)
	margem.add_theme_constant_override("margin_bottom", 12)
	painel_base.add_child(margem)

	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 8)
	margem.add_child(coluna)

	var titulo := Label.new()
	titulo.text = "Base e fazenda"
	titulo.add_theme_font_size_override("font_size", 22)
	coluna.add_child(titulo)

	rotulo_base_info = Label.new()
	rotulo_base_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coluna.add_child(rotulo_base_info)

	var dica := Label.new()
	dica.text = "Plante 1 unidade da colheita como semente. A colheita rende conforme a Agricultura (raça, ferramenta e nível)."
	dica.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coluna.add_child(dica)

	rotulo_base_aviso = Label.new()
	rotulo_base_aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coluna.add_child(rotulo_base_aviso)

	var rolagem := ScrollContainer.new()
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	coluna.add_child(rolagem)

	lista_base_canteiros = VBoxContainer.new()
	lista_base_canteiros.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista_base_canteiros.add_theme_constant_override("separation", 10)
	rolagem.add_child(lista_base_canteiros)

	var botao_sair := Button.new()
	botao_sair.text = "Fechar (E)"
	botao_sair.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	botao_sair.pressed.connect(_fechar_base)
	coluna.add_child(botao_sair)


func _atualizar_painel_base() -> void:
	if lista_base_canteiros == null or personagem.is_empty():
		return
	for filho in lista_base_canteiros.get_children():
		filho.queue_free()
	var agora := Time.get_unix_time_from_system()
	var multiplicador := Profissoes.multiplicador_coleta(personagem, dados_profissoes, "agricultura")
	var raca_id := str(personagem.get("raca_id", ""))
	if rotulo_base_info != null:
		rotulo_base_info.text = "Agricultura: %s  |  Multiplicador de colheita: ×%.2f  |  Ouro: %d" % [
			Profissoes.texto_afinidade(dados_profissoes, raca_id, "agricultura"),
			multiplicador, Mercado.ouro(personagem),
		]
	var dados_base := BaseSystem.carregar_dados()
	var lista_culturas := BaseSystem.culturas(dados_base)
	var inventario: Dictionary = personagem.get("inventario", {}) if personagem.get("inventario") is Dictionary else {}
	var lista := BaseSystem.canteiros(personagem)
	for i in lista.size():
		var estado := BaseSystem.estado_canteiro(personagem, i, agora)
		var bloco := VBoxContainer.new()
		bloco.add_theme_constant_override("separation", 4)
		var titulo := Label.new()
		var estado_txt := str(estado.get("estado", "vazio"))
		match estado_txt:
			"crescendo":
				titulo.text = "Canteiro %d — %s crescendo (faltam %s)" % [
					i + 1, str(estado.get("nome", "?")),
					BaseSystem.formatar_tempo(float(estado.get("restante", 0.0))),
				]
			"pronto":
				titulo.text = "Canteiro %d — %s pronto para colher" % [
					i + 1, str(estado.get("nome", "?")),
				]
				titulo.add_theme_color_override("font_color", Color("ffe08a"))
			_:
				titulo.text = "Canteiro %d — vazio" % [i + 1]
		bloco.add_child(titulo)
		if estado_txt == "vazio":
			var acoes := HBoxContainer.new()
			acoes.add_theme_constant_override("separation", 6)
			for cultura in lista_culturas:
				var cultura_dict: Dictionary = cultura if cultura is Dictionary else {}
				if cultura_dict.is_empty():
					continue
				var cultura_id := str(cultura_dict.get("id", ""))
				var quantidade := int(inventario.get(cultura_id, 0))
				var botao := Button.new()
				botao.text = "Plantar %s (×%d)" % [str(cultura_dict.get("nome", cultura_id)), quantidade]
				botao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				botao.disabled = quantidade <= 0
				botao.pressed.connect(_ao_plantar.bind(i, cultura_id))
				acoes.add_child(botao)
			bloco.add_child(acoes)
		elif estado_txt == "pronto":
			var botao := Button.new()
			botao.text = "Colher %s" % str(estado.get("nome", "cultura"))
			botao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			botao.pressed.connect(_ao_colher.bind(i))
			bloco.add_child(botao)
		lista_base_canteiros.add_child(bloco)


func _ao_plantar(indice: int, cultura_id: String) -> void:
	if not _base_aberta:
		return
	var resultado := BaseSystem.plantar(
		personagem, indice, cultura_id, catalogo_itens, Time.get_unix_time_from_system()
	)
	_avisar_base(resultado)
	if bool(resultado.get("ok", false)):
		_registrar_log("base", str(resultado.get("texto", "")))
		_atualizar_painel_base()
		_atualizar_base_visual()
		_atualizar_inventario()
		_salvar_personagem()


func _ao_colher(indice: int) -> void:
	if not _base_aberta:
		return
	var resultado := BaseSystem.colher(
		personagem, indice, dados_profissoes, catalogo_itens,
		Time.get_unix_time_from_system()
	)
	_avisar_base(resultado)
	if bool(resultado.get("ok", false)):
		_registrar_log("base", str(resultado.get("texto", "")))
		_atualizar_painel_base()
		_atualizar_base_visual()
		_atualizar_inventario()
		_atualizar_hud_progresso()
		_salvar_personagem()


func _avisar_base(resultado: Dictionary) -> void:
	if rotulo_base_aviso == null:
		return
	rotulo_base_aviso.text = str(resultado.get("texto", ""))
	rotulo_base_aviso.add_theme_color_override(
		"font_color", Color("9fe6b0") if bool(resultado.get("ok", false)) else Color("ff9b9b")
	)


func _atualizar_base_visual() -> void:
	if is_instance_valid(base_mundo):
		base_mundo.call("atualizar", personagem, Time.get_unix_time_from_system())


# --- Reino do Deus: planeta em estilo RTS e NPCs coletores (Marco 23) ---

func _alternar_reino() -> void:
	if _reino_aberto:
		_fechar_reino()
		return
	if personagem.is_empty():
		return
	if not Ascensao.concluida(personagem):
		_mostrar_mensagem_farm(
			"Apenas um Deus governa o planeta. Conclua a Ascensão no nível 100.",
			Color("ff9b9b")
		)
		return
	# Não abre por cima de minigame, pesca ou prece em andamento.
	if _minigame_ativo or _pesca_estado != "livre" or _prece_estado != "livre":
		return
	if _algum_painel_aberto():
		return
	_abrir_reino()


func _abrir_reino() -> void:
	if _reino_aberto:
		return
	_reino_aberto = true
	var agora := Time.get_unix_time_from_system()
	Divino.atualizar(personagem, agora, dados_divino)
	Reino.produzir(
		personagem, agora, dados_coletores, Divino.bonus_producao(personagem, "", dados_divino)
	)
	if painel_reino != null:
		painel_reino.visible = true
	if rotulo_reino_aviso != null:
		rotulo_reino_aviso.text = ""
	_atualizar_painel_reino()
	_aplicar_bloqueio_e_rotulos(true)
	if jogador_atual != null:
		jogador_atual.call("limpar_olhar")
	if camera_rig != null and is_instance_valid(base_mundo):
		camera_rig.call("entrar_zoom_reino", base_mundo.global_position)
	if rotulo_interacao != null:
		rotulo_interacao.text = ""


func _fechar_reino() -> void:
	if not _reino_aberto:
		return
	_reino_aberto = false
	if painel_reino != null:
		painel_reino.visible = false
	if camera_rig != null and not _algum_painel_aberto():
		camera_rig.call("sair_zoom_reino")
	if jogador_atual != null:
		jogador_atual.call("limpar_olhar")
	_aplicar_bloqueio_e_rotulos(_algum_painel_aberto())


func _atualizar_painel_reino() -> void:
	if lista_reino_coletores == null or personagem.is_empty():
		return
	var agora := Time.get_unix_time_from_system()
	Divino.atualizar(personagem, agora, dados_divino)
	var bonus_medo := Divino.bonus_producao(personagem, "", dados_divino)
	Reino.produzir(personagem, agora, dados_coletores, bonus_medo)
	if rotulo_reino_info != null:
		rotulo_reino_info.text = "Planeta do Deus — visão RTS. Coletores trabalham em tempo real e abastecem a forja."
	if rotulo_reino_recursos != null:
		rotulo_reino_recursos.text = Reino.texto_status(personagem, dados_coletores)
	if rotulo_reino_forja != null:
		rotulo_reino_forja.text = Reino.texto_forja(personagem, dados_coletores)
	if rotulo_divino_info != null:
		rotulo_divino_info.text = "%s\n%s" % [
			Divino.texto_status(personagem, dados_divino),
			Divino.texto_efeito(personagem, dados_divino),
		]
	var pronto_desastre := Divino.disponivel(personagem, "desastre", agora, dados_divino)
	if botao_desastre != null:
		botao_desastre.disabled = not bool(pronto_desastre.get("ok", false))
		botao_desastre.tooltip_text = str(pronto_desastre.get("texto", ""))
	var pronto_bencao := Divino.disponivel(personagem, "bencao", agora, dados_divino)
	if botao_bencao != null:
		botao_bencao.disabled = not bool(pronto_bencao.get("ok", false))
		botao_bencao.tooltip_text = str(pronto_bencao.get("texto", ""))
	if rotulo_clima_info != null:
		rotulo_clima_info.text = Climate.texto_status(personagem, dados_clima)
	if botao_clima_desastre != null:
		var pronto_clima_desastre := Climate.disponivel(personagem, "desastre", agora, dados_clima)
		botao_clima_desastre.text = Climate.texto_botao(personagem, "desastre", dados_clima)
		botao_clima_desastre.disabled = not bool(pronto_clima_desastre.get("ok", false))
		botao_clima_desastre.tooltip_text = str(pronto_clima_desastre.get("texto", ""))
	if botao_clima_bencao != null:
		var pronto_clima_bencao := Climate.disponivel(personagem, "bencao", agora, dados_clima)
		botao_clima_bencao.text = Climate.texto_botao(personagem, "bencao", dados_clima)
		botao_clima_bencao.disabled = not bool(pronto_clima_bencao.get("ok", false))
		botao_clima_bencao.tooltip_text = str(pronto_clima_bencao.get("texto", ""))
	if rotulo_arvore_info != null:
		rotulo_arvore_info.text = GodTree.texto_status(personagem, dados_arvore)
	if rotulo_supremo_info != null:
		rotulo_supremo_info.text = "%s\n%s" % [
			Supremo.texto_status(personagem, dados_supremo),
			Supremo.texto_perfil(dados_supremo),
		]
	# Fúria dos Deuses e tributo de clemência (Marco 28).
	if rotulo_furia_info != null:
		rotulo_furia_info.text = "%s\n%s" % [
			Furia.texto_status(personagem, dados_furia),
			Furia.texto_perfil(personagem, dados_furia),
		]
	var pode_tributo := Furia.pode_doar_tributo(personagem, agora, dados_furia)
	if botao_tributo != null:
		botao_tributo.disabled = not bool(pode_tributo.get("ok", false))
		botao_tributo.tooltip_text = str(pode_tributo.get("texto", ""))
	if botao_gloria_supremo != null:
		botao_gloria_supremo.disabled = Gloria.gloria(personagem) < 10
		botao_gloria_supremo.tooltip_text = "Envia 10 de Glória ao Supremo e reduz a Fúria."
	if botao_gloria_deus != null:
		botao_gloria_deus.disabled = Gloria.gloria(personagem) < 10
		botao_gloria_deus.tooltip_text = "Envia 10 de Glória ao seu Deus e aumenta a Fúria."
	var status_cometa := Furia.status_cometa(personagem, agora, dados_furia)
	if rotulo_cometa_info != null:
		rotulo_cometa_info.text = str(status_cometa.get("texto", ""))
	if botao_atacar_cometa != null:
		var custo_mana := Furia.regra(dados_furia, "cometa_custo_mana_ataque", 20.0)
		botao_atacar_cometa.disabled = not bool(status_cometa.get("ativo", false)) \
			or Divino.mana(personagem) < custo_mana
		botao_atacar_cometa.tooltip_text = "Gasta %s de mana divina e enfraquece o cometa." % Furia.formatar(custo_mana)
	# Desafios dos Deuses (Marco 28B).
	if rotulo_desafios_info != null:
		rotulo_desafios_info.text = "%s\n%s" % [
			Desafios.texto_status(personagem, dados_desafios),
			Desafios.texto_provas(personagem, dados_desafios),
		]
	if rotulo_ranking_info != null:
		rotulo_ranking_info.text = Desafios.texto_ranking(personagem, dados_desafios, agora)
	var pode_coleta := Desafios.pode_coletar_cosmos(personagem, agora, dados_desafios)
	if botao_coletar_cosmos != null:
		botao_coletar_cosmos.disabled = not bool(pode_coleta.get("ok", false))
		botao_coletar_cosmos.tooltip_text = str(pode_coleta.get("texto", ""))
	var preparo_nucleo := Desafios.config_encontro_nucleo(personagem, agora, dados_desafios)
	if botao_nucleo != null:
		botao_nucleo.disabled = not bool(preparo_nucleo.get("ok", false))
		botao_nucleo.tooltip_text = str(preparo_nucleo.get("texto", ""))
	if botao_recompensa_temporada != null:
		var estado_desafios := Desafios.estado(personagem)
		botao_recompensa_temporada.disabled = int(estado_desafios.get("recompensa_semana", -1)) \
			>= Desafios.semana_atual(agora, dados_desafios)
	_atualizar_lista_templos()
	# Marco 29 local: NPC offline, súplicas e mercado entre jogadores.
	if rotulo_marco29_info != null:
		rotulo_marco29_info.text = "%s\n%s\n%s" % [
			Marco29.texto_status(personagem, agora, dados_marco29),
			Marco29.texto_offline(personagem, dados_marco29),
			Marco29.texto_multiplayer(dados_marco29),
		]
	if botao_coletar_offline != null:
		var pode_offline := Marco29.pode_coletar_offline(personagem)
		botao_coletar_offline.disabled = not bool(pode_offline.get("ok", false))
		botao_coletar_offline.tooltip_text = str(pode_offline.get("texto", ""))
	for par in [["clemencia", botao_suplica_clemencia],
			["prosperidade", botao_suplica_prosperidade],
			["protecao", botao_suplica_protecao]]:
		var botao_suplica := par[1] as Button
		if botao_suplica == null:
			continue
		var checagem_suplica := Marco29.pode_suplicar(
			personagem, str(par[0]), agora, dados_marco29
		)
		botao_suplica.disabled = not bool(checagem_suplica.get("ok", false))
		botao_suplica.tooltip_text = str(checagem_suplica.get("texto", ""))
	if rotulo_mercado_jogadores != null:
		rotulo_mercado_jogadores.text = Marco29.texto_mercado(
			personagem, agora, dados_marco29, catalogo_itens
		)
	_atualizar_lista_ofertas()
	for rid in botoes_arvore:
		var botao_ramo := botoes_arvore[rid] as Button
		if botao_ramo == null:
			continue
		var ramo_id := str(rid)
		botao_ramo.text = GodTree.texto_botao(personagem, ramo_id, dados_arvore)
		var checagem_ramo := GodTree.pode_comprar(personagem, ramo_id, dados_arvore)
		botao_ramo.disabled = not bool(checagem_ramo.get("ok", false))
		botao_ramo.tooltip_text = str(checagem_ramo.get("texto", ""))
	if botao_mob_global != null:
		var checagem_mob := GodTree.pode_criar_mob(personagem, dados_arvore)
		botao_mob_global.text = "Criar mob global — %d/%d" % [
			GodTree.mobs_criados(personagem),
			GodTree.capacidade_mobs(personagem, dados_arvore),
		]
		botao_mob_global.disabled = not bool(checagem_mob.get("ok", false))
		botao_mob_global.tooltip_text = str(checagem_mob.get("texto", ""))
	for filho in lista_reino_coletores.get_children():
		filho.queue_free()
	var producao := Reino.producao_por_minuto(personagem, dados_coletores, bonus_medo)
	for entrada in Reino.coletores_disponiveis(dados_coletores):
		if not entrada is Dictionary:
			continue
		var tipo: Dictionary = entrada
		var tipo_id := str(tipo.get("id", ""))
		var recurso_id := str(tipo.get("recurso", ""))
		var quantidade := 0
		for c in Reino.lista_coletores(personagem):
			if c is Dictionary and str((c as Dictionary).get("tipo", "")) == tipo_id:
				quantidade += 1
		var bloco := VBoxContainer.new()
		bloco.add_theme_constant_override("separation", 3)
		var titulo := Label.new()
		titulo.text = "%s ×%d — +%s %s/min" % [
			str(tipo.get("nome", tipo_id)), quantidade,
			Reino.formatar_quantidade(float(producao.get(recurso_id, 0.0))),
			Reino.nome_recurso(dados_coletores, recurso_id),
		]
		bloco.add_child(titulo)
		var descricao := Label.new()
		descricao.text = str(tipo.get("descricao", ""))
		descricao.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		bloco.add_child(descricao)
		var botao := Button.new()
		botao.text = "Criar %s — custo: %s" % [
			str(tipo.get("nome", tipo_id)), Reino.texto_custo(dados_coletores, tipo)
		]
		botao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var checagem := Reino.pode_criar(personagem, tipo_id, dados_coletores)
		botao.disabled = not bool(checagem.get("ok", false))
		botao.tooltip_text = str(checagem.get("texto", ""))
		botao.pressed.connect(_ao_criar_coletor.bind(tipo_id))
		bloco.add_child(botao)
		lista_reino_coletores.add_child(bloco)


# --- Fúria dos Deuses e tributo de clemência (Marco 28) ---

func _ao_doar_tributo() -> void:
	if not _reino_aberto:
		return
	var agora := Time.get_unix_time_from_system()
	var custo := int(Furia.regra(dados_furia, "tributo_ouro", 100.0))
	var resultado := Furia.registrar_tributo_clemencia(
		personagem, custo, agora, dados_furia, catalogo_itens
	)
	_avisar_reino(resultado)
	if bool(resultado.get("ok", false)):
		Desafios.registrar_progresso(personagem, "tributo", float(custo), agora, dados_desafios)
		_atualizar_painel_reino()
		_atualizar_hud_reino()
		_salvar_personagem()


func _ao_enviar_gloria_supremo() -> void:
	_enviar_gloria("supremo")


func _ao_enviar_gloria_deus() -> void:
	_enviar_gloria("deus")


func _enviar_gloria(destino: String) -> void:
	if not _reino_aberto:
		return
	var agora := Time.get_unix_time_from_system()
	var quantidade := int(Furia.regra(dados_furia, "gloria_por_envio", 10.0))
	var resultado := Furia.enviar_gloria(personagem, quantidade, destino, agora, dados_furia)
	_avisar_reino(resultado)
	if bool(resultado.get("ok", false)):
		_atualizar_painel_reino()
		_atualizar_hud_reino()
		_salvar_personagem()


func _ao_atacar_cometa() -> void:
	if not _reino_aberto:
		return
	var agora := Time.get_unix_time_from_system()
	var resultado := Furia.atacar_cometa(personagem, agora, dados_furia)
	_avisar_reino(resultado)
	if bool(resultado.get("ok", false)):
		_atualizar_painel_reino()
		_atualizar_hud_reino()
		_salvar_personagem()


# --- Desafios dos Deuses (Marco 28B) ---

func _atualizar_lista_templos() -> void:
	if lista_templos == null:
		return
	for filho in lista_templos.get_children():
		filho.queue_free()
	var agora := Time.get_unix_time_from_system()
	for entrada in Desafios.templos(dados_desafios):
		if not entrada is Dictionary:
			continue
		var templo: Dictionary = entrada
		var tid := str(templo.get("id", ""))
		var estado_t := Desafios.estado_templo(personagem, tid, dados_desafios)
		var botao := Button.new()
		botao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		botao.pressed.connect(_ao_avancar_templo.bind(tid))
		if not bool(estado_t.get("construido", false)):
			botao.text = "Construir %s — %d ouro, %d Glória" % [
				str(templo.get("nome", tid)),
				int(Desafios.regra(dados_desafios, "templo_custo_ouro", 500.0)),
				int(Desafios.regra(dados_desafios, "templo_custo_gloria", 10.0)),
			]
		elif str(estado_t.get("controle", "")) != "jogador":
			botao.text = "Retomar %s — %d ouro" % [
				str(templo.get("nome", tid)),
				int(Desafios.regra(dados_desafios, "templo_custo_ouro", 500.0)),
			]
		elif not bool(estado_t.get("reliquia", false)):
			botao.text = "Coletar %s — %s cosmos, %s poeira" % [
				str(templo.get("reliquia", tid)),
				Desafios.formatar(Desafios.regra(dados_desafios, "reliquia_custo_cosmos", 5.0)),
				Desafios.formatar(Desafios.regra(dados_desafios, "reliquia_custo_poeira", 5.0)),
			]
		elif float(estado_t.get("disputa_ate", 0.0)) > 0.0:
			botao.text = "Defender %s — %d ouro (%.0f s)" % [
				str(templo.get("nome", tid)),
				int(Desafios.regra(dados_desafios, "defesa_custo_ouro", 200.0)),
				maxf(0.0, float(estado_t.get("disputa_ate", 0.0)) - agora),
			]
		else:
			botao.text = "%s — relíquia coletada" % str(templo.get("nome", tid))
			botao.disabled = true
		botao.tooltip_text = str(templo.get("descricao", ""))
		lista_templos.add_child(botao)


func _ao_avancar_templo(templo_id: String) -> void:
	if not _reino_aberto:
		return
	var agora := Time.get_unix_time_from_system()
	var estado_t := Desafios.estado_templo(personagem, templo_id, dados_desafios)
	var resultado: Dictionary = {}
	if not bool(estado_t.get("construido", false)):
		resultado = Desafios.construir_templo(personagem, templo_id, agora, dados_desafios)
	elif str(estado_t.get("controle", "")) != "jogador":
		resultado = Desafios.tomar_templo(personagem, templo_id, agora, dados_desafios)
	elif not bool(estado_t.get("reliquia", false)):
		resultado = Desafios.coletar_reliquia(personagem, templo_id, agora, dados_desafios)
	elif float(estado_t.get("disputa_ate", 0.0)) > 0.0:
		resultado = Desafios.defender_templo(personagem, templo_id, agora, dados_desafios)
	else:
		return
	_avisar_reino(resultado)
	if bool(resultado.get("ok", false)):
		_atualizar_painel_reino()
		_atualizar_hud_reino()
		_salvar_personagem()


func _ao_coletar_cosmos() -> void:
	if not _reino_aberto:
		return
	var agora := Time.get_unix_time_from_system()
	var resultado := Desafios.coletar_cosmos(personagem, agora, dados_desafios)
	_avisar_reino(resultado)
	if bool(resultado.get("ok", false)):
		_atualizar_painel_reino()
		_atualizar_hud_reino()
		_salvar_personagem()


func _ao_recompensa_temporada() -> void:
	if not _reino_aberto:
		return
	var agora := Time.get_unix_time_from_system()
	var resultado := Desafios.reclamar_recompensa_temporada(personagem, agora, dados_desafios)
	_avisar_reino(resultado)
	_atualizar_painel_reino()
	_atualizar_hud_reino()
	_salvar_personagem()


func _ao_enfrentar_supremo() -> void:
	if personagem.is_empty():
		return
	var agora := Time.get_unix_time_from_system()
	var preparo := Desafios.config_encontro_nucleo(personagem, agora, dados_desafios)
	if not bool(preparo.get("ok", false)):
		_avisar_reino(preparo)
		return
	var config_variant: Variant = preparo.get("config", {})
	if not config_variant is Dictionary:
		return
	get_tree().set_meta("config_encontro", config_variant)
	_salvar_personagem()
	get_tree().change_scene_to_file(CENA_COMBATE)


# --- Marco 29 local: NPC offline, súplicas e mercado entre jogadores ---

func _ao_coletar_offline() -> void:
	if not _reino_aberto:
		return
	var agora := Time.get_unix_time_from_system()
	var resultado := Marco29.coletar_offline(personagem, agora, dados_marco29)
	_avisar_reino(resultado)
	if bool(resultado.get("ok", false)):
		_atualizar_painel_reino()
		_atualizar_hud_reino()
		_salvar_personagem()


func _ao_suplicar(suplica_id: String) -> void:
	if not _reino_aberto:
		return
	var agora := Time.get_unix_time_from_system()
	var resultado := Marco29.suplicar(personagem, suplica_id, agora, dados_marco29)
	_avisar_reino(resultado)
	if bool(resultado.get("ok", false)):
		_atualizar_painel_reino()
		_atualizar_hud_reino()
		_salvar_personagem()


func _ao_comprar_oferta(indice: int) -> void:
	if not _reino_aberto:
		return
	var agora := Time.get_unix_time_from_system()
	var resultado := Marco29.comprar_oferta(
		personagem, indice, agora, dados_marco29, catalogo_itens
	)
	_avisar_reino(resultado)
	if bool(resultado.get("ok", false)):
		_atualizar_painel_reino()
		_atualizar_hud_reino()
		_salvar_personagem()


func _ao_vender_item(item_id: String) -> void:
	if not _reino_aberto:
		return
	var agora := Time.get_unix_time_from_system()
	var resultado := Marco29.vender_item(
		personagem, item_id, agora, dados_marco29, catalogo_itens
	)
	_avisar_reino(resultado)
	if bool(resultado.get("ok", false)):
		_atualizar_painel_reino()
		_atualizar_hud_reino()
		_salvar_personagem()


func _atualizar_lista_ofertas() -> void:
	if lista_ofertas_jogadores == null:
		return
	for filho in lista_ofertas_jogadores.get_children():
		filho.queue_free()
	var agora := Time.get_unix_time_from_system()
	var mercado := Marco29.atualizar_mercado(
		personagem, agora, dados_marco29, catalogo_itens
	)
	var ofertas: Array = mercado.get("ofertas", [])
	for i in ofertas.size():
		var oferta: Dictionary = ofertas[i]
		var botao := Button.new()
		botao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		botao.text = "Comprar %s (x%d) — %d ouro de %s" % [
			str(oferta.get("nome", "")), int(oferta.get("quantidade", 1)),
			int(oferta.get("preco", 0)), str(oferta.get("vendedor", "Jogador")),
		]
		botao.disabled = Mercado.ouro(personagem) < int(oferta.get("preco", 0))
		botao.pressed.connect(_ao_comprar_oferta.bind(i))
		lista_ofertas_jogadores.add_child(botao)
	var titulo_venda := Label.new()
	titulo_venda.text = "Vender do seu inventário para jogadores simulados:"
	lista_ofertas_jogadores.add_child(titulo_venda)
	var vendidos := 0
	for item_id in personagem.get("inventario", {}):
		if vendidos >= 6:
			break
		var item := SistemaInventario.buscar_item(catalogo_itens, str(item_id))
		if item.is_empty() or int(personagem.get("inventario", {}).get(item_id, 0)) <= 0:
			continue
		var botao_venda := Button.new()
		botao_venda.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		botao_venda.text = "Vender %s (x%d) — %d ouro" % [
			str(item.get("nome", item_id)),
			int(personagem.get("inventario", {}).get(item_id, 0)),
			Marco29.preco_venda_simulado(item, dados_marco29),
		]
		botao_venda.pressed.connect(_ao_vender_item.bind(str(item_id)))
		lista_ofertas_jogadores.add_child(botao_venda)
		vendidos += 1


# Depois do Cometa Destruidor, o mundo é recarregado com a nova seed do
# Refúgio de Aether. O atraso deixa a mensagem de destruição aparecer.
func _recarregar_mundo_apos_destruicao() -> void:
	await get_tree().create_timer(3.0).timeout
	get_tree().change_scene_to_file("res://scenes/Main.tscn")


func _ao_abrir_conselho_guerra() -> void:
	if personagem.is_empty():
		return
	_salvar_personagem()
	get_tree().change_scene_to_file("res://scenes/RtsWarCouncil.tscn")


func _ao_abrir_fundacao() -> void:
	if personagem.is_empty():
		return
	_salvar_personagem()
	get_tree().change_scene_to_file("res://scenes/FundacaoPainel.tscn")


func _ao_abrir_codex() -> void:
	if personagem.is_empty():
		return
	Codex.sincronizar_inventario(personagem, catalogo_itens, dados_codex)
	_salvar_personagem()
	get_tree().change_scene_to_file("res://scenes/CodexPainel.tscn")


func _ao_criar_coletor(tipo_id: String) -> void:
	if not _reino_aberto:
		return
	var agora := Time.get_unix_time_from_system()
	var resultado := Reino.criar_coletor(
		personagem, tipo_id, agora, dados_coletores,
		Divino.bonus_producao(personagem, "", dados_divino)
	)
	_avisar_reino(resultado)
	if bool(resultado.get("ok", false)):
		_registrar_log("reino", str(resultado.get("texto", "")))
		_sincronizar_coletores_mundo()
		_atualizar_painel_reino()
		_atualizar_hud_reino()
		_salvar_personagem()


# Desastre básico (Marco 24): gera medo e reduz a Adoração. Os poderes
# completos de cada deus ficam em climate_power_system.gd (Marco 25).
func _ao_desastre() -> void:
	if not _reino_aberto:
		return
	var resultado := Divino.registrar_desastre(
		personagem, Time.get_unix_time_from_system(), dados_divino
	)
	_avisar_reino(resultado)
	if bool(resultado.get("ok", false)):
		_registrar_log("reino", str(resultado.get("texto", "")))
		_atualizar_painel_reino()
		_atualizar_hud_reino()
		_salvar_personagem()


# Bênção básica (Marco 24): reduz o medo e recupera a Adoração.
func _ao_bencao() -> void:
	if not _reino_aberto:
		return
	var resultado := Divino.registrar_bencao(
		personagem, Time.get_unix_time_from_system(), dados_divino
	)
	_avisar_reino(resultado)
	if bool(resultado.get("ok", false)):
		_registrar_log("reino", str(resultado.get("texto", "")))
		_atualizar_painel_reino()
		_atualizar_hud_reino()
		_salvar_personagem()


# --- Poderes climáticos dos 9 deuses (Marco 25) ---

func _ao_clima_desastre() -> void:
	_usar_poder_climatico("desastre")


func _ao_clima_bencao() -> void:
	_usar_poder_climatico("bencao")


func _usar_poder_climatico(modo: String) -> void:
	if not _reino_aberto:
		return
	var resultado := Climate.usar(
		personagem, modo, Time.get_unix_time_from_system(), dados_clima
	)
	_avisar_reino(resultado)
	if bool(resultado.get("ok", false)):
		_registrar_log("reino", str(resultado.get("texto", "")))
		_sincronizar_coletores_mundo()
		_criar_efeito_climatico(resultado)
		_atualizar_painel_reino()
		_atualizar_hud_reino()
		_salvar_personagem()


# Anel low-poly no ponto do poder, com a largura calculada pelo nível do deus.
func _criar_efeito_climatico(resultado: Dictionary) -> void:
	if not is_instance_valid(base_mundo):
		return
	var poder_variant: Variant = resultado.get("poder", {})
	var poder: Dictionary = poder_variant if poder_variant is Dictionary else {}
	var efeito := EfeitoClima.new()
	efeito.call(
		"configurar",
		float(resultado.get("largura", 10.0)),
		Climate.cor_poder(poder),
		2.5
	)
	add_child(efeito)
	efeito.global_position = base_mundo.global_position + Vector3(0.0, 0.25, 0.0)


func _avisar_reino(resultado: Dictionary) -> void:
	if rotulo_reino_aviso == null:
		return
	rotulo_reino_aviso.text = str(resultado.get("texto", ""))
	rotulo_reino_aviso.add_theme_color_override(
		"font_color", Color("9fe6b0") if bool(resultado.get("ok", false)) else Color("ff9b9b")
	)


# --- Árvore dos deuses (Marco 25A) ---

func _ao_comprar_rank(ramo_id: String) -> void:
	if not _reino_aberto:
		return
	var resultado := GodTree.comprar_rank(
		personagem, ramo_id, Time.get_unix_time_from_system(), dados_arvore, catalogo_itens
	)
	_avisar_reino(resultado)
	if bool(resultado.get("ok", false)):
		_registrar_log("reino", str(resultado.get("texto", "")))
		_sincronizar_servos_mundo()
		_atualizar_painel_reino()
		_atualizar_hud_reino()
		_salvar_personagem()


func _ao_criar_mob_global() -> void:
	if not _reino_aberto:
		return
	var posicao := _posicao_mob_global()
	var resultado := GodTree.criar_mob_global(
		personagem, dados_arvore, [posicao.x, posicao.z]
	)
	_avisar_reino(resultado)
	if bool(resultado.get("ok", false)):
		_registrar_log("reino", str(resultado.get("texto", "")))
		_instanciar_mob_global(resultado)
		_atualizar_painel_reino()
		_atualizar_hud_reino()
		_salvar_personagem()


func _posicao_mob_global() -> Vector3:
	if is_instance_valid(base_mundo):
		var origem: Vector3 = base_mundo.global_position
		var indice := GodTree.mobs_criados(personagem)
		var angulo := float(indice) * 1.7
		var raio := 8.0 + float(indice % 4) * 2.0
		var x := origem.x + cos(angulo) * raio
		var z := origem.z + sin(angulo) * raio
		return Vector3(x, GeradorPlaneta.altura(x, z), z)
	return _posicao_inicial


func _instanciar_mob_global(resultado: Dictionary) -> void:
	var template_variant: Variant = resultado.get("template", {})
	var template: Dictionary = template_variant if template_variant is Dictionary else {}
	var inst_variant: Variant = resultado.get("instancia", {})
	var inst: Dictionary = inst_variant if inst_variant is Dictionary else {}
	if template.is_empty() or inst.is_empty():
		return
	var dados := template.duplicate(true)
	dados["respawn"] = maxf(60.0, float(template.get("respawn", 120.0)))
	var id_spawn := "global:%s" % str(inst.get("id", ""))
	var no := WorldMob.new() as StaticBody3D
	no.call("configurar", dados, id_spawn)
	var x := float(inst.get("x", 0.0))
	var z := float(inst.get("z", 0.0))
	no.position = Vector3(x, GeradorPlaneta.altura(x, z), z)
	add_child(no)
	mobs_no_mundo.append(no)
	mobs_globais_mundo.append(no)


func _atualizar_hud_reino() -> void:
	if rotulo_reino_hud == null:
		return
	if personagem.is_empty() or not Ascensao.concluida(personagem):
		rotulo_reino_hud.text = ""
		return
	rotulo_reino_hud.text = "Reino (G): %d/%d coletores  |  Farm +%d%%\nAdoração %s  |  Medo %s  |  Mana %s/%s" % [
		Reino.populacao(personagem), Reino.populacao_maxima(personagem),
		roundi(Reino.bonus_farm(personagem, dados_coletores) * 100.0),
		Divino.formatar(Divino.adoracao(personagem)),
		Divino.formatar(Divino.medo(personagem)),
		Divino.formatar(Divino.mana(personagem)),
		Divino.formatar(Divino.mana_maxima(personagem, dados_divino)),
	]
	var linha_nave := Nave.texto_hud(personagem, dados_nave)
	if not linha_nave.is_empty():
		rotulo_reino_hud.text += "\n" + linha_nave
	var linha_supremo := Supremo.texto_hud(personagem, dados_supremo)
	if not linha_supremo.is_empty():
		rotulo_reino_hud.text += "\n" + linha_supremo
	var linha_furia := Furia.texto_hud(personagem, dados_furia)
	if not linha_furia.is_empty():
		rotulo_reino_hud.text += "\n" + linha_furia
	var linha_cometa := Furia.texto_cometa_hud(
		personagem, Time.get_unix_time_from_system(), dados_furia
	)
	if not linha_cometa.is_empty():
		rotulo_reino_hud.text += "\n" + linha_cometa
	var linha_desafios := Desafios.texto_hud(personagem, dados_desafios)
	if not linha_desafios.is_empty():
		rotulo_reino_hud.text += "\n" + linha_desafios
	var linha_marco29 := Marco29.texto_hud(personagem, dados_marco29)
	if not linha_marco29.is_empty():
		rotulo_reino_hud.text += "\n" + linha_marco29


# Marcos 70–79: linha do HUD com relógio, clima, eventos e tutorial.
func _atualizar_hud_mundo() -> void:
	if rotulo_mundo_hud == null:
		return
	if personagem.is_empty():
		rotulo_mundo_hud.text = ""
		return
	if dados_mundo.is_empty():
		dados_mundo = RelogioMundo.carregar_dados()
	if dados_eventos.is_empty():
		dados_eventos = EventosFundacao.carregar_dados()
	if dados_localizacao.is_empty():
		dados_localizacao = Localizacao.carregar_dados()
	var partes: PackedStringArray = [RelogioMundo.hud(personagem, dados_mundo)]
	var eventos: Dictionary = personagem.get("eventos_dinamicos", {}) if personagem.get("eventos_dinamicos") is Dictionary else {}
	var ativos: Array = eventos.get("ativos", []) if eventos.get("ativos") is Array else []
	partes.append(Localizacao.t("evento", Localizacao.idioma(personagem)) + ": %d" % ativos.size())
	var passo := Localizacao.tutorial_passo(personagem, "mundo", dados_localizacao)
	if not passo.is_empty():
		partes.append(Localizacao.t("tutorial", Localizacao.idioma(personagem)) + ": " + str(passo.get("titulo", "")))
	rotulo_mundo_hud.text = "\n".join(partes)


func _criar_painel_reino(camada: CanvasLayer) -> void:
	painel_reino = PanelContainer.new()
	painel_reino.anchor_left = 0.5
	painel_reino.anchor_right = 0.5
	painel_reino.anchor_top = 0.5
	painel_reino.anchor_bottom = 0.5
	painel_reino.offset_left = -460.0
	painel_reino.offset_right = 460.0
	painel_reino.offset_top = -320.0
	painel_reino.offset_bottom = 320.0
	painel_reino.custom_minimum_size = Vector2(920.0, 640.0)
	painel_reino.visible = false
	camada.add_child(painel_reino)

	var margem := MarginContainer.new()
	margem.add_theme_constant_override("margin_left", 18)
	margem.add_theme_constant_override("margin_right", 18)
	margem.add_theme_constant_override("margin_top", 12)
	margem.add_theme_constant_override("margin_bottom", 12)
	painel_reino.add_child(margem)

	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 8)
	margem.add_child(coluna)

	var titulo := Label.new()
	titulo.text = "Reino do Deus — Planeta em estilo RTS"
	titulo.add_theme_font_size_override("font_size", 22)
	coluna.add_child(titulo)

	# Marcos 48–53: o Conselho de Guerra abre a camada RTS da Fase 2.
	botao_conselho_guerra = Button.new()
	botao_conselho_guerra.text = "Conselho de Guerra (RTS)"
	botao_conselho_guerra.tooltip_text = "Construir, recrutar, produzir e defender a província."
	botao_conselho_guerra.pressed.connect(_ao_abrir_conselho_guerra)
	coluna.add_child(botao_conselho_guerra)

	# Marcos 70-79: crônicas do mundo, guildas, leilão, eventos e opções.
	botao_fundacao = Button.new()
	botao_fundacao.text = "Crônicas do Mundo (fundação)"
	botao_fundacao.tooltip_text = "Eventos, guildas, leilão, mundo vivo, áudio, tutorial e acessibilidade."
	botao_fundacao.pressed.connect(_ao_abrir_fundacao)
	coluna.add_child(botao_fundacao)

	# Marco 37: codex, bestiário e enciclopédia.
	botao_codex = Button.new()
	botao_codex.text = "Codex e Bestiário"
	botao_codex.tooltip_text = "Itens, monstros, deuses, planetas e receitas descobertos."
	botao_codex.pressed.connect(_ao_abrir_codex)
	coluna.add_child(botao_codex)

	rotulo_reino_info = Label.new()
	rotulo_reino_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coluna.add_child(rotulo_reino_info)

	rotulo_reino_recursos = Label.new()
	rotulo_reino_recursos.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coluna.add_child(rotulo_reino_recursos)

	rotulo_reino_forja = Label.new()
	rotulo_reino_forja.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coluna.add_child(rotulo_reino_forja)

	rotulo_divino_info = Label.new()
	rotulo_divino_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coluna.add_child(rotulo_divino_info)

	var linha_poderes := HBoxContainer.new()
	linha_poderes.add_theme_constant_override("separation", 8)
	coluna.add_child(linha_poderes)

	botao_desastre = Button.new()
	botao_desastre.text = "Desastre (+25 medo, -10 Adoração)"
	botao_desastre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	botao_desastre.pressed.connect(_ao_desastre)
	linha_poderes.add_child(botao_desastre)

	botao_bencao = Button.new()
	botao_bencao.text = "Bênção (-25 medo, +5 Adoração)"
	botao_bencao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	botao_bencao.pressed.connect(_ao_bencao)
	linha_poderes.add_child(botao_bencao)

	var separador_clima := HSeparator.new()
	coluna.add_child(separador_clima)

	rotulo_clima_info = Label.new()
	rotulo_clima_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coluna.add_child(rotulo_clima_info)

	var linha_clima := HBoxContainer.new()
	linha_clima.add_theme_constant_override("separation", 8)
	coluna.add_child(linha_clima)

	botao_clima_desastre = Button.new()
	botao_clima_desastre.text = "Desastre climático"
	botao_clima_desastre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	botao_clima_desastre.pressed.connect(_ao_clima_desastre)
	linha_clima.add_child(botao_clima_desastre)

	botao_clima_bencao = Button.new()
	botao_clima_bencao.text = "Bênção climática"
	botao_clima_bencao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	botao_clima_bencao.pressed.connect(_ao_clima_bencao)
	linha_clima.add_child(botao_clima_bencao)

	var dica := Label.new()
	dica.text = "Cada coletor produz em tempo real e aumenta o farm. Madeira, ouro e mana também abastecem a forja do reino. O medo acelera madeira, comida e ouro, mas reduz a Adoração e a mana; só a bênção o diminui."
	dica.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coluna.add_child(dica)

	rotulo_reino_aviso = Label.new()
	rotulo_reino_aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coluna.add_child(rotulo_reino_aviso)

	var separador_arvore := HSeparator.new()
	coluna.add_child(separador_arvore)

	rotulo_arvore_info = Label.new()
	rotulo_arvore_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coluna.add_child(rotulo_arvore_info)

	var rolagem := ScrollContainer.new()
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	coluna.add_child(rolagem)

	var conteudo_rolagem := VBoxContainer.new()
	conteudo_rolagem.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	conteudo_rolagem.add_theme_constant_override("separation", 10)
	rolagem.add_child(conteudo_rolagem)

	lista_arvore = VBoxContainer.new()
	lista_arvore.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista_arvore.add_theme_constant_override("separation", 4)
	conteudo_rolagem.add_child(lista_arvore)

	var titulo_arvore := Label.new()
	titulo_arvore.text = "Árvore dos deuses"
	titulo_arvore.add_theme_font_size_override("font_size", 16)
	lista_arvore.add_child(titulo_arvore)

	for entrada in GodTree.ramos(dados_arvore):
		if not entrada is Dictionary:
			continue
		var ramo: Dictionary = entrada
		var ramo_id := str(ramo.get("id", ""))
		if ramo_id.is_empty():
			continue
		var botao_ramo := Button.new()
		botao_ramo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		botao_ramo.pressed.connect(_ao_comprar_rank.bind(ramo_id))
		lista_arvore.add_child(botao_ramo)
		botoes_arvore[ramo_id] = botao_ramo

	botao_mob_global = Button.new()
	botao_mob_global.text = "Criar mob global"
	botao_mob_global.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	botao_mob_global.pressed.connect(_ao_criar_mob_global)
	lista_arvore.add_child(botao_mob_global)

	var separador_supremo := HSeparator.new()
	conteudo_rolagem.add_child(separador_supremo)

	var titulo_supremo := Label.new()
	titulo_supremo.text = "Supremo (NPC) — observatório read-only"
	titulo_supremo.add_theme_font_size_override("font_size", 16)
	conteudo_rolagem.add_child(titulo_supremo)

	rotulo_supremo_info = Label.new()
	rotulo_supremo_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	conteudo_rolagem.add_child(rotulo_supremo_info)

	# Fúria dos Deuses e tributo de clemência (Marco 28).
	var separador_furia := HSeparator.new()
	conteudo_rolagem.add_child(separador_furia)

	var titulo_furia := Label.new()
	titulo_furia.text = "Fúria dos Deuses e tributo de clemência"
	titulo_furia.add_theme_font_size_override("font_size", 16)
	conteudo_rolagem.add_child(titulo_furia)

	rotulo_furia_info = Label.new()
	rotulo_furia_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	conteudo_rolagem.add_child(rotulo_furia_info)

	var linha_furia := HBoxContainer.new()
	linha_furia.add_theme_constant_override("separation", 8)
	conteudo_rolagem.add_child(linha_furia)

	botao_tributo = Button.new()
	botao_tributo.text = "Doar tributo"
	botao_tributo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	botao_tributo.pressed.connect(_ao_doar_tributo)
	linha_furia.add_child(botao_tributo)

	botao_gloria_supremo = Button.new()
	botao_gloria_supremo.text = "Glória ao Supremo"
	botao_gloria_supremo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	botao_gloria_supremo.pressed.connect(_ao_enviar_gloria_supremo)
	linha_furia.add_child(botao_gloria_supremo)

	botao_gloria_deus = Button.new()
	botao_gloria_deus.text = "Glória ao Deus"
	botao_gloria_deus.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	botao_gloria_deus.pressed.connect(_ao_enviar_gloria_deus)
	linha_furia.add_child(botao_gloria_deus)

	rotulo_cometa_info = Label.new()
	rotulo_cometa_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	conteudo_rolagem.add_child(rotulo_cometa_info)

	botao_atacar_cometa = Button.new()
	botao_atacar_cometa.text = "Atacar o cometa"
	botao_atacar_cometa.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	botao_atacar_cometa.pressed.connect(_ao_atacar_cometa)
	conteudo_rolagem.add_child(botao_atacar_cometa)

	# Desafios dos Deuses (Marco 28B).
	var separador_desafios := HSeparator.new()
	conteudo_rolagem.add_child(separador_desafios)

	var titulo_desafios := Label.new()
	titulo_desafios.text = "Desafios dos Deuses — provas, ranking, templos e núcleo"
	titulo_desafios.add_theme_font_size_override("font_size", 16)
	conteudo_rolagem.add_child(titulo_desafios)

	rotulo_desafios_info = Label.new()
	rotulo_desafios_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	conteudo_rolagem.add_child(rotulo_desafios_info)

	rotulo_ranking_info = Label.new()
	rotulo_ranking_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	conteudo_rolagem.add_child(rotulo_ranking_info)

	var linha_desafios := HBoxContainer.new()
	linha_desafios.add_theme_constant_override("separation", 8)
	conteudo_rolagem.add_child(linha_desafios)

	botao_coletar_cosmos = Button.new()
	botao_coletar_cosmos.text = "Coletar cosmos e poeira"
	botao_coletar_cosmos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	botao_coletar_cosmos.pressed.connect(_ao_coletar_cosmos)
	linha_desafios.add_child(botao_coletar_cosmos)

	botao_nucleo = Button.new()
	botao_nucleo.text = "Enfrentar o Supremo no núcleo"
	botao_nucleo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	botao_nucleo.pressed.connect(_ao_enfrentar_supremo)
	linha_desafios.add_child(botao_nucleo)

	botao_recompensa_temporada = Button.new()
	botao_recompensa_temporada.text = "Recompensa da temporada"
	botao_recompensa_temporada.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	botao_recompensa_temporada.pressed.connect(_ao_recompensa_temporada)
	linha_desafios.add_child(botao_recompensa_temporada)

	lista_templos = VBoxContainer.new()
	lista_templos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista_templos.add_theme_constant_override("separation", 4)
	conteudo_rolagem.add_child(lista_templos)

	# Marco 29 local: NPC offline, súplicas e mercado entre jogadores.
	var separador_marco29 := HSeparator.new()
	conteudo_rolagem.add_child(separador_marco29)

	var titulo_marco29 := Label.new()
	titulo_marco29.text = "Marco 29 — NPC offline, súplicas e mercado entre jogadores"
	titulo_marco29.add_theme_font_size_override("font_size", 16)
	conteudo_rolagem.add_child(titulo_marco29)

	rotulo_marco29_info = Label.new()
	rotulo_marco29_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	conteudo_rolagem.add_child(rotulo_marco29_info)

	var linha_offline := HBoxContainer.new()
	linha_offline.add_theme_constant_override("separation", 8)
	conteudo_rolagem.add_child(linha_offline)

	botao_coletar_offline = Button.new()
	botao_coletar_offline.text = "Coletar recompensa do NPC offline"
	botao_coletar_offline.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	botao_coletar_offline.pressed.connect(_ao_coletar_offline)
	linha_offline.add_child(botao_coletar_offline)

	var linha_suplicas := HBoxContainer.new()
	linha_suplicas.add_theme_constant_override("separation", 8)
	conteudo_rolagem.add_child(linha_suplicas)

	botao_suplica_clemencia = Button.new()
	botao_suplica_clemencia.text = "Súplica de Clemência"
	botao_suplica_clemencia.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	botao_suplica_clemencia.pressed.connect(_ao_suplicar.bind("clemencia"))
	linha_suplicas.add_child(botao_suplica_clemencia)

	botao_suplica_prosperidade = Button.new()
	botao_suplica_prosperidade.text = "Súplica de Prosperidade"
	botao_suplica_prosperidade.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	botao_suplica_prosperidade.pressed.connect(_ao_suplicar.bind("prosperidade"))
	linha_suplicas.add_child(botao_suplica_prosperidade)

	botao_suplica_protecao = Button.new()
	botao_suplica_protecao.text = "Súplica de Proteção"
	botao_suplica_protecao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	botao_suplica_protecao.pressed.connect(_ao_suplicar.bind("protecao"))
	linha_suplicas.add_child(botao_suplica_protecao)

	rotulo_mercado_jogadores = Label.new()
	rotulo_mercado_jogadores.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	conteudo_rolagem.add_child(rotulo_mercado_jogadores)

	lista_ofertas_jogadores = VBoxContainer.new()
	lista_ofertas_jogadores.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista_ofertas_jogadores.add_theme_constant_override("separation", 4)
	conteudo_rolagem.add_child(lista_ofertas_jogadores)

	var separador_lista := HSeparator.new()
	conteudo_rolagem.add_child(separador_lista)

	lista_reino_coletores = VBoxContainer.new()
	lista_reino_coletores.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista_reino_coletores.add_theme_constant_override("separation", 10)
	conteudo_rolagem.add_child(lista_reino_coletores)

	var botao_sair := Button.new()
	botao_sair.text = "Fechar (G)"
	botao_sair.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	botao_sair.pressed.connect(_fechar_reino)
	coluna.add_child(botao_sair)


# --- Painel da Sala de Log (Marco 20) ---

# Atalho usado pelos sistemas para gravar uma ação no registro público.
func _registrar_log(categoria_id: String, texto: String) -> void:
	if personagem.is_empty():
		return
	LogSystem.registrar(personagem, categoria_id, texto)


func _criar_painel_log(camada: CanvasLayer) -> void:
	painel_log = PanelContainer.new()
	painel_log.anchor_left = 0.5
	painel_log.anchor_right = 0.5
	painel_log.anchor_top = 0.5
	painel_log.anchor_bottom = 0.5
	painel_log.offset_left = -450.0
	painel_log.offset_right = 450.0
	painel_log.offset_top = -320.0
	painel_log.offset_bottom = 320.0
	painel_log.custom_minimum_size = Vector2(900.0, 640.0)
	painel_log.visible = false
	camada.add_child(painel_log)

	var margem := MarginContainer.new()
	margem.add_theme_constant_override("margin_left", 18)
	margem.add_theme_constant_override("margin_right", 18)
	margem.add_theme_constant_override("margin_top", 12)
	margem.add_theme_constant_override("margin_bottom", 12)
	painel_log.add_child(margem)

	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 8)
	margem.add_child(coluna)

	var titulo := Label.new()
	titulo.text = "Sala de Log"
	titulo.add_theme_font_size_override("font_size", 22)
	coluna.add_child(titulo)

	rotulo_log_info = Label.new()
	rotulo_log_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coluna.add_child(rotulo_log_info)

	var dica := Label.new()
	dica.text = "Registro público das ações do personagem. Use os filtros para navegar; as entradas mais recentes aparecem primeiro."
	dica.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dica.add_theme_color_override("font_color", Color("b8b8b8"))
	coluna.add_child(dica)

	var dados_log := LogSystem.carregar_dados()
	var filtros := HFlowContainer.new()
	filtros.add_theme_constant_override("h_separation", 6)
	filtros.add_theme_constant_override("v_separation", 6)
	coluna.add_child(filtros)

	var grupo := ButtonGroup.new()
	var botao_todos := Button.new()
	botao_todos.text = "Todos"
	botao_todos.toggle_mode = true
	botao_todos.button_group = grupo
	botao_todos.button_pressed = true
	botao_todos.pressed.connect(_ao_filtrar_log.bind("todos"))
	filtros.add_child(botao_todos)
	for entrada in LogSystem.categorias(dados_log):
		var info: Dictionary = entrada if entrada is Dictionary else {}
		if info.is_empty():
			continue
		var categoria_id := str(info.get("id", ""))
		var botao := Button.new()
		botao.text = str(info.get("nome", categoria_id))
		botao.toggle_mode = true
		botao.button_group = grupo
		botao.pressed.connect(_ao_filtrar_log.bind(categoria_id))
		filtros.add_child(botao)

	rotulo_log_aviso = Label.new()
	rotulo_log_aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coluna.add_child(rotulo_log_aviso)

	var rolagem := ScrollContainer.new()
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	coluna.add_child(rolagem)

	lista_log = VBoxContainer.new()
	lista_log.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista_log.add_theme_constant_override("separation", 6)
	rolagem.add_child(lista_log)

	var botao_sair := Button.new()
	botao_sair.text = "Fechar (E)"
	botao_sair.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	botao_sair.pressed.connect(_fechar_log)
	coluna.add_child(botao_sair)


func _atualizar_painel_log() -> void:
	if lista_log == null or personagem.is_empty():
		return
	for filho in lista_log.get_children():
		filho.queue_free()
	var dados_log := LogSystem.carregar_dados()
	if rotulo_log_info != null:
		rotulo_log_info.text = "Registro público de %s — %d entrada(s) (limite %d)." % [
			str(personagem.get("nome", "personagem")),
			LogSystem.total(personagem),
			LogSystem.limite(dados_log),
		]
	var mostradas := 0
	for entrada in LogSystem.registros_recentes(personagem):
		if not entrada is Dictionary:
			continue
		var e: Dictionary = entrada
		var categoria_id := str(e.get("categoria", "geral"))
		if _filtro_log != "todos" and categoria_id != _filtro_log:
			continue
		mostradas += 1
		var linha := HBoxContainer.new()
		linha.add_theme_constant_override("separation", 8)
		var quando := Label.new()
		quando.text = str(e.get("quando", "--/-- --:--"))
		quando.custom_minimum_size = Vector2(94.0, 0.0)
		quando.add_theme_color_override("font_color", Color("9a9a9a"))
		linha.add_child(quando)
		var etiqueta := Label.new()
		etiqueta.text = LogSystem.nome_categoria(dados_log, categoria_id)
		etiqueta.custom_minimum_size = Vector2(96.0, 0.0)
		etiqueta.add_theme_color_override("font_color", LogSystem.cor_categoria(dados_log, categoria_id))
		linha.add_child(etiqueta)
		var texto := Label.new()
		texto.text = str(e.get("texto", ""))
		texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		texto.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		linha.add_child(texto)
		lista_log.add_child(linha)
	if mostradas == 0:
		var vazio := Label.new()
		vazio.text = "Nenhum registro nesta categoria ainda."
		vazio.add_theme_color_override("font_color", Color("9a9a9a"))
		lista_log.add_child(vazio)


func _ao_filtrar_log(categoria_id: String) -> void:
	_filtro_log = categoria_id
	_atualizar_painel_log()


# --- Ascensão (Marco 22) ---

func _altar_proximo() -> Node:
	if not is_instance_valid(jogador_atual) or not is_instance_valid(altar_ascensao):
		return null
	var distancia := jogador_atual.global_position.distance_to(altar_ascensao.global_position)
	return altar_ascensao if distancia < 3.6 else null


func _abrir_ascensao() -> void:
	if _ascensao_aberta or not is_instance_valid(altar_ascensao):
		return
	_ascensao_aberta = true
	if painel_ascensao != null:
		painel_ascensao.visible = true
	if rotulo_ascensao_aviso != null:
		rotulo_ascensao_aviso.text = ""
	_atualizar_painel_ascensao()
	_aplicar_bloqueio_e_rotulos(true)
	if jogador_atual != null:
		jogador_atual.call("definir_olhar_para", altar_ascensao.call("posicao_foco"))
	if rotulo_interacao != null:
		rotulo_interacao.text = ""


func _fechar_ascensao() -> void:
	if not _ascensao_aberta:
		return
	_ascensao_aberta = false
	if painel_ascensao != null:
		painel_ascensao.visible = false
	if jogador_atual != null:
		jogador_atual.call("limpar_olhar")
	_aplicar_bloqueio_e_rotulos(_algum_painel_aberto())


func _atualizar_painel_ascensao() -> void:
	if rotulo_ascensao_info == null or personagem.is_empty():
		return
	var deus := Ascensao.deus_da_raca(personagem, dados_deuses)
	var nome := str(deus.get("nome", "o deus da sua raça"))
	var nivel := int(personagem.get("nivel", 1))
	var linhas: PackedStringArray = []
	linhas.append("Deus da sua raça: %s" % nome)
	var titulo := str(deus.get("titulo", ""))
	if not titulo.is_empty():
		linhas.append(titulo)
	var descricao := str(deus.get("descricao", ""))
	if not descricao.is_empty():
		linhas.append(descricao)
	if not deus.is_empty():
		linhas.append("Vida do deus: %d  |  Dano: %d" % [
			int(deus.get("vida", 0)), int(deus.get("dano", 0))
		])
	if Ascensao.concluida(personagem):
		linhas.append("Ascensão concluída. Você é %s." % Ascensao.deus_nome(personagem, dados_deuses))
		if botao_ascensao != null:
			botao_ascensao.disabled = true
			botao_ascensao.text = "Ascensão concluída"
	elif nivel < Ascensao.NIVEL_ASCENSAO:
		linhas.append("Alcance o nível %d para enfrentar o deus. Nível atual: %d." % [
			Ascensao.NIVEL_ASCENSAO, nivel
		])
		if botao_ascensao != null:
			botao_ascensao.disabled = true
			botao_ascensao.text = "Requer nível %d" % Ascensao.NIVEL_ASCENSAO
	else:
		linhas.append("Nível %d. Enfrente o deus para virar Deus." % Ascensao.NIVEL_ASCENSAO)
		if botao_ascensao != null:
			botao_ascensao.disabled = false
			botao_ascensao.text = "Iniciar Ascensão"
	rotulo_ascensao_info.text = "\n".join(linhas)


func _ao_iniciar_ascensao() -> void:
	if personagem.is_empty() or Ascensao.concluida(personagem):
		return
	if int(personagem.get("nivel", 1)) < Ascensao.NIVEL_ASCENSAO:
		if rotulo_ascensao_aviso != null:
			rotulo_ascensao_aviso.text = "É preciso chegar ao nível %d." % Ascensao.NIVEL_ASCENSAO
			rotulo_ascensao_aviso.add_theme_color_override("font_color", Color("ff9b9b"))
		return
	var config := Ascensao.config_encontro(personagem, dados_deuses)
	if config.is_empty():
		if rotulo_ascensao_aviso != null:
			rotulo_ascensao_aviso.text = "Não foi possível encontrar o deus da sua raça."
			rotulo_ascensao_aviso.add_theme_color_override("font_color", Color("ff9b9b"))
		return
	get_tree().set_meta("config_encontro", config)
	_salvar_personagem()
	get_tree().change_scene_to_file(CENA_COMBATE)


func _criar_painel_ascensao(camada: CanvasLayer) -> void:
	painel_ascensao = PanelContainer.new()
	painel_ascensao.anchor_left = 0.5
	painel_ascensao.anchor_right = 0.5
	painel_ascensao.anchor_top = 0.5
	painel_ascensao.anchor_bottom = 0.5
	painel_ascensao.offset_left = -370.0
	painel_ascensao.offset_right = 370.0
	painel_ascensao.offset_top = -250.0
	painel_ascensao.offset_bottom = 250.0
	painel_ascensao.custom_minimum_size = Vector2(740.0, 500.0)
	painel_ascensao.visible = false
	camada.add_child(painel_ascensao)

	var margem := MarginContainer.new()
	margem.add_theme_constant_override("margin_left", 18)
	margem.add_theme_constant_override("margin_right", 18)
	margem.add_theme_constant_override("margin_top", 12)
	margem.add_theme_constant_override("margin_bottom", 12)
	painel_ascensao.add_child(margem)

	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 8)
	margem.add_child(coluna)

	var titulo := Label.new()
	titulo.text = "Altar da Ascensão"
	titulo.add_theme_font_size_override("font_size", 22)
	coluna.add_child(titulo)

	rotulo_ascensao_info = Label.new()
	rotulo_ascensao_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rotulo_ascensao_info.size_flags_vertical = Control.SIZE_EXPAND_FILL
	coluna.add_child(rotulo_ascensao_info)

	rotulo_ascensao_aviso = Label.new()
	rotulo_ascensao_aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coluna.add_child(rotulo_ascensao_aviso)

	botao_ascensao = Button.new()
	botao_ascensao.text = "Iniciar Ascensão"
	botao_ascensao.custom_minimum_size.y = 42.0
	botao_ascensao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	botao_ascensao.pressed.connect(_ao_iniciar_ascensao)
	coluna.add_child(botao_ascensao)

	var botao_sair := Button.new()
	botao_sair.text = "Fechar (E)"
	botao_sair.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	botao_sair.pressed.connect(_fechar_ascensao)
	coluna.add_child(botao_sair)


func _atualizar_hud_progresso() -> void:
	if rotulo_progresso == null:
		return
	if personagem.is_empty():
		rotulo_progresso.text = "Sem personagem carregado"
		return
	var nivel := int(personagem.get("nivel", 1))
	var atual := int(personagem.get("xp_atual", 0))
	var necessario := Progressao.xp_para_proximo_nivel(nivel)
	var ouro := Mercado.ouro(personagem)
	if nivel >= Progressao.NIVEL_MAXIMO:
		rotulo_progresso.text = "Nível %d - nível máximo  |  Ouro: %d" % [nivel, ouro]
	else:
		rotulo_progresso.text = "Nível %d - XP: %d / %d - pontos livres: %d  |  Ouro: %d" % [
			nivel, atual, necessario, int(personagem.get("pontos_atributo", 0)), ouro
		]


func _atualizar_ficha() -> void:
	if rotulo_ficha == null or personagem.is_empty():
		return
	var nivel := int(personagem.get("nivel", 1))
	var xp_atual := int(personagem.get("xp_atual", 0))
	var xp_necessario := Progressao.xp_para_proximo_nivel(nivel)
	var pontos := int(personagem.get("pontos_atributo", 0))
	var pendentes := _total_pontos_pendentes()
	# Os derivados usam a prévia: os números reagem ao "+" antes de confirmar.
	var previa := _personagem_previa()
	var derivados: Dictionary = Progressao.calcular_derivados(previa)
	var sufixo_previa := "  (prévia)" if pendentes > 0 else ""
	rotulo_ficha.text = "Nível %d  |  XP %d / %d  |  XP total %d  |  Pontos livres %d%s\nVida máx. %.0f  |  Mana máx. %.0f\nDano FOR %.1f  |  distância DES %.1f  |  mágico INT %.1f\nDefesa %.1f  |  esquiva %.1f%%  |  cura SAB %.1f" % [
		nivel, xp_atual, xp_necessario, int(personagem.get("xp_total", 0)), pontos, sufixo_previa,
		float(derivados["vida_maxima"]), float(derivados["mana_maxima"]),
		float(derivados["dano_corpo_a_corpo"]), float(derivados["dano_distancia"]),
		float(derivados["dano_magico"]), float(derivados["defesa"]),
		float(derivados["esquiva"]), float(derivados["cura"])
	]
	if Ascensao.concluida(personagem):
		rotulo_ficha.text += "\nDeus: %s" % Ascensao.deus_nome(personagem, dados_deuses)
	if rotulo_pendentes != null:
		rotulo_pendentes.text = "Livres: %d  |  prévia: %d" % [pontos, pendentes]
	if botao_confirmar_pontos != null:
		botao_confirmar_pontos.disabled = pendentes <= 0
	if botao_cancelar_pontos != null:
		botao_cancelar_pontos.disabled = pendentes <= 0

	# Redistribuição paga (Marco 21): mostra o custo e o total a devolver.
	var custo_redistribuicao := Progressao.custo_redistribuicao(personagem)
	var gastos_atuais := Progressao.pontos_gastos(personagem)
	if rotulo_redistribuir != null:
		if gastos_atuais <= 0:
			rotulo_redistribuir.text = "Nenhum ponto gasto para redistribuir."
		else:
			rotulo_redistribuir.text = "Redistribuir %d ponto(s) por %d de ouro. Os atributos voltam à base racial." % [
				gastos_atuais, custo_redistribuicao
			]
	if botao_redistribuir != null:
		botao_redistribuir.disabled = gastos_atuais <= 0 or Mercado.ouro(personagem) < custo_redistribuicao
		if _redistribuicao_confirmando:
			botao_redistribuir.text = "Confirmar redistribuição — %d ouro" % custo_redistribuicao
		else:
			botao_redistribuir.text = "Redistribuir pontos — %d ouro" % custo_redistribuicao

	for filho in lista_atributos.get_children():
		filho.queue_free()
	var valores: Dictionary = personagem.get("atributos", {})
	var valores_previa: Dictionary = previa.get("atributos", {})
	var multiplicadores: Dictionary = personagem.get("multiplicadores", {})
	var nomes := {
		"forca": "Força", "destreza": "Destreza", "inteligencia": "Inteligência",
		"vitalidade": "Vitalidade", "sabedoria": "Sabedoria", "carisma": "Carisma"
	}
	for atributo in Progressao.ATRIBUTOS:
		var linha := HBoxContainer.new()
		var valor := float(valores.get(atributo, 0.0))
		var valor_previa := float(valores_previa.get(atributo, valor))
		var multiplicador := float(multiplicadores.get(atributo, 1.0))
		var adicionados := int(pontos_pendentes.get(atributo, 0))
		var texto := Label.new()
		if adicionados > 0:
			texto.text = "%s: %.1f → %.1f  (×%.2f)  [+%d]" % [
				nomes[atributo], valor, valor_previa, multiplicador, adicionados
			]
			texto.add_theme_color_override("font_color", Color("8ee06a"))
		else:
			texto.text = "%s: %.1f  (×%.2f)" % [nomes[atributo], valor, multiplicador]
		texto.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		linha.add_child(texto)
		var botao := Button.new()
		botao.text = "+"
		botao.custom_minimum_size = Vector2(38.0, 30.0)
		botao.disabled = pontos <= 0 or pendentes >= pontos
		botao.pressed.connect(_ao_pedir_ponto.bind(atributo))
		linha.add_child(botao)
		lista_atributos.add_child(linha)


# O resumo só demonstra que os dados escolhidos chegaram ao jogo.
func _carregar_personagem() -> Dictionary:
	return SaveSystem.carregar()


# Seed do planeta do save atual (a migração já garantiu o campo "planeta").
func _seed_planeta() -> int:
	var planeta: Dictionary = personagem.get("planeta", {})
	return int(planeta.get("seed", Cfg.PLANETA_SEED_PADRAO))


func _salvar_personagem() -> void:
	_guardar_posicao_jogador()
	if not personagem.is_empty():
		# Marco 29: guarda o instante online para o NPC automático offline.
		Marco29.marcar_online(personagem, Time.get_unix_time_from_system())
	SaveSystem.salvar(personagem)


func _salvar_manualmente() -> void:
	_guardar_posicao_jogador()
	if SaveSystem.salvar(personagem):
		print("Jogo salvo em user://personagem.json")
