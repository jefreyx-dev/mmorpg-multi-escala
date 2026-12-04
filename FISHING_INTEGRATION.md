# Pesca aprofundada — guia de integração

Sistema pronto para colar no projeto `mmorpg-multi-escala` (Godot 4.7).
Não foi alterado nenhum arquivo existente: os 3 arquivos novos estão em
`scripts/` e este guia mostra, passo a passo, onde colar cada trecho em
`main.gd` e em `camera_rig.gd`.

> Não testado rodando no Godot. Os arquivos foram escritos seguindo o
> código atual do repositório (lido em 2026-12-04). Depois de colar, abra o
> projeto no editor e rode o checklist do passo 12.

## Arquivos novos (já criados)

| Arquivo | O que faz |
| --- | --- |
| `scripts/fishing_system.gd` | Regras: espera 2–6 s, mordida, peixes por ponto, rampa da deriva, entrega do saque com afinidade/vara/achado raro/desgaste. `RefCounted`, funções `static`, como `profession_system.gd`. |
| `scripts/fishing_spot.gd` | Ponto de pesca na água: disco de água, borda, juncos, boia, rótulo, recarga. `StaticBody3D`, mesmo padrão de `farm_node.gd`. Não é um nó de farm em terra. |
| `scripts/fishing_minigame_duplo.gd` | Minigame de duas barras (`Control`, mesmo padrão de `farm_minigame_bar.gd`). Barra do peixe oscila sozinha; barra da puxada deriva para a ponta e só volta com toques no Espaço. |

O Godot cria os arquivos `.uid` desses scripts sozinho na primeira abertura
do projeto. Não crie `.uid` à mão.

## Como a pesca funciona agora

1. **Arremesso** — perto da água, `E`. O jogador trava, olha para a água,
   a câmera vai para trás dele (de costas para o espectador, água na frente)
   e a boia aparece.
2. **Espera** — 2 a 6 s aleatórios, boia balançando.
3. **Mordida** — a boia afunda e aparece `!! FISGOU !!`. Janela de
   0,8 a 1,2 s (peixe raro: 0,8 s) para apertar `E` ou `Espaço`. Se não
   apertar, o peixe vai embora sem desgaste e sem recarga do ponto.
4. **Luta** — duas barras. Barra do peixe oscila sozinha; barra da puxada
   deriva para a ponta. Aperte `Espaço` repetido (não é segurar) para
   empurrar a puxada de volta ao centro. Quando as duas estão no verde ao
   mesmo tempo, o progresso de captura enche. Fora do centro, ele cai devagar.
5. **Fuga** — a deriva começa devagar (`0,05`/s) e acelera até `0,24`/s em
   8 s de luta. Se a bolinha da puxada chegar ao fim (1,0), o peixe escapa:
   sem saque, ponto em recarga e desgaste da vara (falha total, igual à
   coleta). **Captura** — progresso cheio: o peixe vai para o inventário.

Peixes: lago perto do spawn = mais peixe pequeno; Pântano Nebuloso
(`-100, 75`) = mais peixe gordo e escama. Achado raro (pérola, escama
dourada) usa a chance de `Profissoes` e só é confirmado na captura.

## Passo 1 — Preloads no topo de `main.gd`

Depois da linha `const FarmMinigameBar = preload(...)`, acrescente:

```gdscript
const Pesca = preload("res://scripts/fishing_system.gd")
const PontoPesca = preload("res://scripts/fishing_spot.gd")
const BarraPescaDupla = preload("res://scripts/fishing_minigame_duplo.gd")
```

## Passo 2 — Variáveis da pesca em `main.gd`

Depois do bloco do minigame de coleta (variáveis `_minigame_ativo`,
`_no_minigame`, `_dados_minigame`), acrescente:

```gdscript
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
```

## Passo 3 — Criar os pontos de pesca no `_ready()`

Em `_ready()`, logo depois de `_criar_nos_farm()`, acrescente:

```gdscript
	_criar_pontos_pesca()
```

## Passo 4 — Tirar a pesca do círculo de nós de farm

Em `_criar_nos_farm()`, a pesca hoje vira um nó em terra. No início do
`for i in coletaveis.size():`, depois de `var prof: Dictionary = coletaveis[i]`,
acrescente:

```gdscript
		if str(prof.get("id", "")) == "pesca":
			continue
```

Sem isso, o jogo teria a pesca duas vezes: nó em terra e ponto na água.

Depois de `_criar_nos_farm()`, cole esta função:

```gdscript
# Pontos de pesca na água: lago perto do spawn e Pântano Nebuloso.
func _criar_pontos_pesca() -> void:
	for entrada in Pesca.pontos_pesca():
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
		var pos: Vector3 = ponto.get("posicao", Vector3.ZERO)
		no.position = pos
		add_child(no)
		pontos_pesca.append(no)
```

## Passo 5 — Painel da pesca no HUD

Em `_criar_hud()`, troque o texto de ajuda para incluir a pesca:

```gdscript
	texto.text = "WASD: mover  |  Clique: andar  |  E: coletar/pescar/lutar  |  C/K/I/P: painéis  |  N: masmorra  |  B: combate  |  Roda: zoom"
```

Ainda em `_criar_hud()`, depois de `_criar_painel_minigame(camada)`,
acrescente:

```gdscript
	_criar_painel_pesca(camada)
```

Depois de `_criar_painel_minigame()`, cole esta função (mesmo formato do
painel de coleta, só que mais alto, porque são duas barras + progresso):

```gdscript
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
```

## Passo 6 — `E` e `Espaço` com prioridade para a pesca

Em `_unhandled_input()`, substitua os dois ramos de `E` e de
`Espaço/Enter` por estes (a pesca é checada antes do minigame de coleta):

```gdscript
	elif event.keycode == KEY_E:
		if _pesca_estado == "mordida":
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
		if _pesca_estado == "mordida":
			_fisgar()
		elif _pesca_estado == "luta":
			if barra_pesca != null:
				barra_pesca.call("puxar")
		elif _minigame_ativo:
			_parar_minigame()
		get_viewport().set_input_as_handled()
```

Notas:

- Na espera, `E` e `Espaço` não fazem nada de propósito: é para não
  cancelar o arremesso sem querer.
- Na luta, `E` também puxa, igual ao `Espaço`. O botão oficial da força é
  o `Espaço`, apertado repetido.
- Não mude o ramo `KEY_E` da coleta para outro lugar: a ordem acima é o
  que impede o `E` da pesca de abrir o minigame de coleta.

## Passo 7 — `E` perto da água antes do nó de farm

Em `_ao_pressionar_coletar()`, depois do bloco do mob (`if mob != null: ... return`),
e antes de `var no := _no_farm_proximo()`, acrescente:

```gdscript
	var ponto := _ponto_pesca_proximo()
	if ponto != null:
		_iniciar_pesca(ponto)
		return
```

Assim a ordem fica: mob > pesca > nó de farm.

## Passo 8 — Prompt da pesca e atualização por frame

Em `_process()`, depois de `_atualizar_prompt_farm()`, acrescente:

```gdscript
	_atualizar_pesca(delta)
```

Em `_atualizar_prompt_farm()`, troque o início da função por este (a pesca
ativa limpa o prompt, e o ponto de pesca aparece antes do nó de farm):

```gdscript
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
	var no := _no_farm_proximo()
	# ... o restante da função continua igual ...
```

Em `_definir_interacao_aba()`, no início, antes de
`_aplicar_bloqueio_e_rotulos(ativa)`, acrescente:

```gdscript
	if ativa and _pesca_estado != "livre":
		_encerrar_pesca()
```

Isso faz abrir `C/K/I/P` no meio da pesca cancelar a pesca (sem saque),
igual ao que já acontece com o minigame de coleta.

Em `_aplicar_bloqueio_e_rotulos()`, depois do laço dos `nos_farm`,
acrescente:

```gdscript
	for ponto in pontos_pesca:
		if is_instance_valid(ponto):
			ponto.call("definir_rotulo_visivel", not ativa)
```

## Passo 9 — Câmera da pesca em `camera_rig.gd`

**Não reutilize `entrar_zoom_coleta()` para a pesca.** A coleta vira a
câmera para o outro lado do nó, e o jogador fica de frente para o
espectador. Na pesca é o contrário: a câmera fica atrás do jogador, ele
fica de costas e a água fica na frente dele.

Em `camera_rig.gd`, depois do bloco do zoom de coleta (variáveis
`_zoom_coleta_ativo`, `_alvo_guardado`, `_giro_guardado`,
`_foco_temporario`), acrescente só esta variável — `_nivel_guardado`,
`_alvo_guardado` e `_foco_temporario` já existem e são reaproveitados,
porque coleta e pesca nunca estão ativas ao mesmo tempo:

```gdscript
# --- Zoom de pesca ---
# DIFERENTE da coleta: não vira a câmera. O jogador fica de costas para o
# espectador e o ponto de pesca fica na frente dele.
var _zoom_pesca_ativo := false
```

Depois de `sair_zoom_coleta()`, cole estas duas funções:

```gdscript
# Aproxima a câmera no ponto entre jogador e água, SEM virar a câmera.
# O jogador continua de costas para o espectador, olhando para a água.
func entrar_zoom_pesca(objeto: Node3D) -> void:
	if _zoom_pesca_ativo or _zoom_coleta_ativo or alvo == null or objeto == null:
		return
	_zoom_pesca_ativo = true
	_nivel_guardado = nivel
	_alvo_guardado = alvo
	# Não há _giro_guardado aqui de propósito: rotation.y não é mudado.
	var meio := (alvo.global_position + objeto.global_position) * 0.5
	meio.y = 0.0
	_foco_temporario = Node3D.new()
	var pai := get_parent()
	if pai != null:
		pai.add_child(_foco_temporario)
	else:
		add_child(_foco_temporario)
	_foco_temporario.global_position = meio
	alvo = _foco_temporario
	nivel = Cfg.NIVEL_ZOOM_PERFIL
	_deslocamento_alvo = Vector3.ZERO


func sair_zoom_pesca() -> void:
	if not _zoom_pesca_ativo:
		return
	_zoom_pesca_ativo = false
	nivel = _nivel_guardado if _nivel_guardado >= 0 else nivel
	_nivel_guardado = -1
	# rotation.y não é restaurado: ele nunca foi mudado na pesca.
	alvo = _alvo_guardado
	_alvo_guardado = null
	if is_instance_valid(_foco_temporario):
		_foco_temporario.queue_free()
	_foco_temporario = null
```

Opcional, mas recomendado: na guarda de `entrar_zoom_coleta()`, troque
`if _zoom_coleta_ativo or alvo == null ...` por
`if _zoom_coleta_ativo or _zoom_pesca_ativo or alvo == null ...`, para a
coleta nunca entrar no meio de uma pesca.

O travamento do zoom do mouse já funciona: `_unhandled_input()` da câmera
trava a roda quando `_nivel_guardado >= 0`, e a pesca guarda o nível igual
à coleta.

## Passo 10 — A máquina de estados da pesca em `main.gd`

Cole todas as funções abaixo em `main.gd`, logo depois de `_coletar_no()`
(antes de `_mostrar_mensagem_farm()`). Elas usam só funções que já
existem no projeto (`definir_interacao_ativa`, `definir_olhar_para`,
`limpar_olhar`, `_aplicar_bloqueio_e_rotulos`, `_salvar_personagem`,
`_atualizar_inventario`, `_atualizar_painel_profissoes`).

```gdscript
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
```

## Passo 11 — O que NÃO mudar

- Não apague `_criar_nos_farm()`, `_iniciar_minigame()` nem
  `FarmMinigameBar`: a coleta das outras profissões continua igual.
- Não chame `entrar_zoom_coleta()` na pesca: a câmera da pesca é outra
  (passo 9).
- Não mude `profissoes.json` nem `itens.json`: os peixes, a vara
  (`fragilidade 0.16`) e as afinidades (sereias +25%, anões −25%) já estão
  lá e são lidos por `fishing_system.gd`.

## Passo 12 — Como testar no Godot

1. Abra o projeto no Godot 4.7 e rode a cena `Main.tscn` (crie um
   personagem antes, se o save estiver vazio).
2. Ande até o lago em `(14, 12)`, a leste do spawn. O prompt deve mostrar
   `E — pescar em Lago do Vale`. Aperte `E`.
3. Confira: jogador de costas, água na frente, boia na água, painel da
   pesca aberto. Espere a mordida (`!! FISGOU !!`, boia afunda).
4. Aperte `E` rápido: o painel muda para a luta, com as duas barras.
5. Aperte `Espaço` repetido. Com as duas bolinhas no verde, o progresso
   sobe; largando o `Espaço`, a bolinha da puxada vai para a ponta.
6. **Teste da fuga:** não aperte nada na luta. A bolinha deve ir devagar
   no início e acelerar depois; ao chegar ao fim, aparece
   `O peixe escapou!` e o ponto entra em recarga.
7. **Teste da captura:** alinhe as duas barras no verde até 100%.
   Confira o peixe no inventário (`I`) e a contagem de coletas no painel
   de profissões (`P`).
8. Vá ao Pântano Nebuloso (`-100, 75`) e repita: deve aparecer mais peixe
   gordo e, às vezes, pérola ou escama dourada.
9. Abra `C`, `K`, `I` ou `P` no meio da pesca: a pesca cancela sem saque
   e a câmera volta ao zoom anterior.
10. Para forçar a quebra da vara no teste, use um save com a vara já
    desgastada ou chame `Pesca.aplicar_desgaste_falha()` várias vezes e
    confira a mensagem `Sua Vara de Pesca quebrou!`.

## Valores para ajustar (tudo em `fishing_system.gd`)

| O que muda | Constante | Valor atual |
| --- | --- | --- |
| Espera até morder | `ESPERA_MINIMA` / `ESPERA_MAXIMA` | 2,0 s / 6,0 s |
| Alcance da margem | `ALCANCE_PESCA` | 5,8 m |
| Deriva no início da luta | `DERIVA_INICIAL` | 0,05/s (devagar) |
| Deriva no fim da luta | `DERIVA_FINAL` | 0,24/s |
| Tempo até a deriva máxima | `TEMPO_DERIVA_MAXIMA` | 8,0 s |
| Força de cada toque no Espaço | `IMPULSO_TOQUE` | 0,085 |
| Queda do progresso fora do centro | `DECAIMENTO_CAPTURA` | 0,05/s (corrigido em 2026-12-04: 0,35/s tornava a captura impossível — ver nota abaixo) |
| Peixe pequeno / gordo / escama | `tabela_peixes()` | velocidade 0,55 / 0,85 / 0,70; captura 1,5 / 2,0 / 1,8 s |
| Peixe raro | `VELOCIDADE_PEIXE_RARO` etc. | velocidade 1,25; captura 2,0 s (corrigido de 2,5 s); janela 0,8 s |

**Correção de equilíbrio (2026-12-04):** com `DECAIMENTO_CAPTURA = 0,35/s`, o progresso caía mais rápido do que conseguia subir: a barra do peixe só fica no verde ~20–28% do tempo (a largura do centro dividida pelo trajeto), e o ponto de equilíbrio exigia 34–47% de alinhamento. Simulação da luta com toques ritmados (puxada mantida no centro) confirmou que nenhum peixe era capturável em 120 s — o progresso ficava em 0,00–0,10. Com `0,05/s`, os tempos simulados são: peixe pequeno ~7 s, gordo ~11 s, escama ~10 s e raro ~17 s. Sem apertar nada, o peixe continua escapando em ~4,7 s, então a fuga não mudou.

Se a luta estiver fácil demais, suba `DERIVA_FINAL` ou `VELOCIDADE_PEIXE_RARO`;
se estiver impossível, suba `IMPULSO_TOQUE` ou baixe `DERIVA_INICIAL`.
