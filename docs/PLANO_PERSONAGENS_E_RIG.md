# Plano - Finalização dos personagens e rig

**Projeto:** MMORPG multi-escala  
**Data:** 06/12/2026  
**Responsável:** agente de modelagem 3D  
**Escopo:** corpos jogáveis das 9 raças, rig compatível com a Universal Animation Library (UAL), equipamento visível (Marco 32), LODs e validação.

---

## 0. Resumo executivo

A base já existe e não deve ser refeita do zero. O projeto tem hoje **6 corpos riggados** (humano M/F, elfo M/F, orc M/F) com o **mesmo esqueleto de 65 ossos** da UAL, mas só os dois corpos "Superhero" estão integrados ao jogo. Faltam **10 variantes** para fechar as 9 raças, o rig de equipamento (armas, armaduras e sockets) e a padronização de materiais/performance.

O plano é:

1. **Consolidar a fundação:** pipeline Blender + presets Godot + contrato de esqueleto + teste headless.
2. **Integrar o que já existe:** humano, elfo e orc por raça e gênero, com cel-shading e texturas otimizadas.
3. **Completar as raças que faltam:** anão, druida, mago, sereia, fada e povo lagarto (10 variantes) usando kit modular sobre o esqueleto universal.
4. **Fazer o rig de equipamento:** armaduras skinnadas no mesmo esqueleto, armas em sockets, máscaras de slot e tintura por raridade.
5. **Cobrir animação e combate:** mapear os 43 clipes da UAL por raça/classe/arma e validar contato com o chão e empunhadura.
6. **Fechar performance e QA:** 3 LODs, compressão de textura, teste de multidão, documentação e commit.

**Meta final:** 16 variantes (9 raças), 1 contrato de esqueleto, 3 LODs, equipamento visível e todos os testes headless verdes.

---

## 1. Estado atual auditado

| Item | Situação | Evidência |
|---|---|---|
| Jogador | Usa só `Superhero_Male/Female_FullBody`; raça é ignorada no visual | `scripts/animated_character.gd:12-13`; `scripts/player.gd:29`; `scripts/main.gd:2338` |
| Elfo/Orc | 4 corpos riggados importados, ainda não integrados nem versionados | `assets/characters/characters - fantasy races kit Quaternius/` (untracked) |
| Esqueleto | 65 ossos, mesmos nomes e mesma ordem em todos os corpos e na UAL | auditoria dos GLBs |
| Rest pose | Compatível por nome, mas não idêntica: diferença média de 3,3°-3,7°, máxima de ~17° (mãos/pescoço/quadril) | auditoria dos GLBs |
| Animações | UAL com 43 clipes; o jogo usa 11 | `assets/animations/UAL1_Standard.glb` |
| Polígonos | 12,7k-15,1k triângulos por corpo | auditoria dos GLBs |
| Texturas | 2048×2048, base color + normal + roughness; GLB de 10-12 MB por corpo | auditoria dos GLBs |
| Estilo | `cel_shading.gdshader` já aceita textura (`usar_textura`) e contorno | `shaders/cel_shading.gdshader` |
| Orçamento antigo | `estilo_visual.md` fala em 300-600 triângulos para jogador/NPC | `docs/estilo_visual.md` |
| Equipamento | 10 armas, 5 armaduras, 2 acessórios e 9 ferramentas no catálogo; FBX estáticos, sem skin/sockets | `data/itens.json`; `assets/items/Quaternius Equip/` |
| Marco 32 | Equipamento visível no personagem ainda pendente | `docs/GDD_marcos_30_79.txt` |
| Ferramentas | Blender 5.3, Godot 4.7.2, Python 3.12 | ambiente |

### O que isso significa

- **Não é preciso retargetar** no sentido clássico: os nomes/ordem dos ossos batem com a UAL. Mas a rest pose diverge alguns graus, então cada corpo precisa ser **validado clipe a clipe** (pés no chão, mão na arma, pescoço). Se algum corpo distorcer, corrigimos a rest pose no Blender ou usamos retarget com BoneMap.
- **O orçamento de 300-600 triângulos está obsoleto** para os modelos Quaternius. Precisamos decidir entre aceitar 13-15k no herói e usar LODs, ou decimar. Minha recomendação: **LOD0 8-12k para herói/combate, LOD1 3-4k para NPC próximo, LOD2 1-1,5k para multidão**.
- **Só o base color importa** no cel-shading. Podemos descartar normal/roughness e cortar ~60-70% do peso e da VRAM.
- **O esqueleto não deve ser alterado** para não quebrar a UAL. Sockets de arma/capa/quiver entram como `BoneAttachment3D` no Godot, não como ossos novos.

---

## 2. Contrato técnico (não negociável)

### 2.1 Esqueleto

- 65 ossos com os nomes e a ordem do rig Quaternius/UAL.
- `root` na origem, personagem em pé, frente para **+Z** no GLB (o código já gira `PI` para a convenção -Z do projeto).
- 1 unidade = 1 metro; altura entre 1,70 m e 1,95 m (anão/fada terão escala própria).
- Sem transformações aplicadas no nó raiz; sem câmeras/luzes no GLB.
- Não renomear, reordenar ou remover ossos.
- Ossos extras (cauda de lagarto, asas de fada, cauda de sereia) só se forem **folhas** e com animação própria; caso contrário, usar procedimental no Godot.

### 2.2 Animação

- Nomes de clipe iguais aos da UAL (`Idle`, `Walk`, `Sprint`, `Sword_Attack`, `Hit_Chest`, `Death01`, `Interact`, `Spell_Simple_Shoot`, `Crouch_Idle`, etc.).
- 30 fps, loops marcados, **sem root motion** no gameplay.
- Blend padrão de 0,12 s.
- Validação obrigatória: pés sem deslizar, mão direita na empunhadura, pescoço sem quebrar.

### 2.3 Materiais

- Todo material de personagem usa `cel_shading.gdshader` com `usar_textura = true`.
- `next_pass` com `cel_outline.gdshader` (inverted hull).
- Nada de `StandardMaterial3D` em personagem do mundo.
- Base color em 1024×1024 (herói) ou 512×512 (NPC/multidão), sRGB, compressão VRAM.
- Normal/roughness descartados no estilo cel; se algum detalhe precisar, entra no base color.
- Um material por atlas; olhos/cabelo podem ter material separado.

### 2.4 Nomenclatura de arquivos

```
assets/characters/<raca>_<genero>.glb
assets/characters/lod/<raca>_<genero>_LOD1.glb
assets/characters/lod/<raca>_<genero>_LOD2.glb
assets/characters/equip/armadura_<conjunto>_<peca>.glb
assets/characters/equip/arma_<tipo>.glb
```

Exemplos: `elfo_feminino.glb`, `anao_masculino_LOD2.glb`, `armadura_placas_torso.glb`, `arma_machado_runico.glb`.

### 2.5 Sockets (Godot, não no esqueleto)

Nomes fixos via `BoneAttachment3D`:

| Socket | Osso pai | Uso |
|---|---|---|
| `socket_mao_d` | `hand_r` | arma principal |
| `socket_mao_e` | `hand_l` | escudo/off-hand |
| `socket_costas` | `spine_03` | arco, cajado, capa |
| `socket_cintura` | `pelvis` | bolsa, machado |
| `socket_cabeca` | `Head` | elmo, chapéu |
| `socket_peito` | `spine_02` | amuleto, insígnia |

Offsets por raça em `data/sockets.json` (posição/rotação/escala), porque o tamanho da mão varia.

### 2.6 Exportação

- glTF 2.0 binário (`.glb`), +Y up, transforms aplicados.
- Apenas malha + armature; sem animação embutida (a UAL é compartilhada).
- Nome do nó raiz = nome do arquivo.
- Escala 1.0; sem `Armature` duplicada.

---

## 3. Fases de execução

### Fase 0 - Pipeline e baseline (1-2 dias)

**Entregas**
- `tools/blender/` com scripts:
  - `importar_limpar.py`: importa GLB/FBX, aplica transforms, renomeia, valida 65 ossos.
  - `exportar_glb.py`: exporta com as opções do contrato.
  - `validar_personagem.py`: conta triângulos, checa ossos, materiais, escala e texturas.
- `tools/godot/validar_personagens.gd`: teste headless que abre cada GLB, confere `Skeleton3D`, nomes de ossos, `AnimationPlayer` e clipes.
- Cena `tests/preview_personagens.tscn`: turntable, luz, botões de clipe e troca de raça/gênero.
- `docs/CONTRATO_ESQUELETO.md` com a lista dos 65 ossos e sockets.

**Aceite**
- Os 6 corpos existentes passam no validador.
- A cena de preview abre e troca entre eles.
- Comando documentado:
  ```
  & "C:\Program Files\Godot\Godot_v4.7.2-stable_win64.exe" --headless ^
    --path "C:\Users\User\Desktop\mmorpg-multi-escala" ^
    --script res://tests/teste_personagens_rig.gd
  ```

### Fase 1 - Integrar os 6 corpos existentes (2-3 dias)

**Entregas**
- Mover/elfo/orc para `assets/characters/` com a nomenclatura do contrato.
- `scripts/animated_character.gd` passa a receber `raca` + `genero` (mapa de modelos), mantendo fallback.
- `main.gd` e `player.gd` passam a enviar `raca_id`; `combat.gd` idem para o jogador.
- Conversão dos materiais para cel + contorno; textura 1024; remoção de normal/roughness.
- Validação dos 43 clipes nos 6 corpos (ou pelo menos os 11 usados no jogo).

**Aceite**
- Criar personagem com cada raça/gênero e ver o modelo correto no mundo e no combate.
- Teste `teste_animacoes_personagem.gd` continua verde.
- Novo teste cobre o mapa raça → modelo.

### Fase 2 - Completar as 9 raças (7-10 dias)

**Variantes faltantes (10)**

| Raça | Gêneros | Estratégia |
|---|---|---|
| Druida | M | base humano + barba/robe + cajado |
| Mago | M/F | base humano/elfo + robe + cetro |
| Anão | M/F | base humano com proporções curtas/robustas + barba + armadura pesada |
| Sereia | F | base feminina + cauda + nadadeiras (sem pernas) |
| Fada | M/F | base pequena + asas + orelhas |
| Povo Lagarto | M/F | base + cabeça/cauda/escamas |

**Entregas**
- Kit modular no Blender:
  - morphs de corpo (altura, largura, barriga, ombro);
  - biblioteca de partes: orelhas élficas, presas orc, barba anã, chifres, cauda, asas, nadadeiras, escamas;
  - roupas por raça/classe (robe, armadura, trapos).
- 10 GLBs finais com o mesmo esqueleto; texturas base color 1024.
- Ajuste de escala/colisão por raça (anão 1,3 m; fada 0,6 m; sereia sem cápsula de pernas).
- Preview de criação de personagem com o modelo 3D.

**Aceite**
- 16 variantes carregam, animam e cabem na câmera.
- Sem interpenetração grosseira em idle/walk/attack.
- Sereia e fada têm tratamento próprio de movimento (natação/voo).

**Risco:** sereia/fada/lagarto exigem ossos extras ou animação procedimental. Se exigirem, o escopo cresce; decidir antes de modelar.

### Fase 3 - Rig de equipamento e sockets (4-6 dias)

**Entregas**
- Armaduras: 5 conjuntos (pano, couro, malha, placas, manto) divididos em torso/braços/pernas.
- Skin das armaduras no mesmo esqueleto (transferência de pesos do corpo).
- Máscaras de slot: esconder a superfície do corpo coberta pela armadura (malha dividida por região ou shader de máscara).
- Armas: 10 tipos + ferramentas; attach via `socket_mao_d`/`socket_mao_e`.
- `data/sockets.json` com offsets por raça.
- Tintura por raridade no material cel (sem quebrar o contorno).
- Integração no mundo e no combate (Marco 32): equipar/desequipar atualiza o visual; save preserva.
- Elmo/capa/acessório conforme o catálogo.

**Aceite**
- Trocar arma muda o visual no mundo e no combate.
- Trocar armadura esconde/mostra as partes corretas.
- Nenhum item flutua ou atravessa o corpo nos clipes principais.
- Teste cobre equipar/desequipar e persistência.

### Fase 4 - Animação e combate (3-5 dias)

**Entregas**
- Mapa de clipes por classe/arma:
  - espada/machado: `Sword_Attack`, `Sword_Idle`;
  - arco: `Pistol_Aim_*` adaptado ou clipe novo;
  - cajado/magia: `Spell_Simple_*`;
  - desarmado: `Punch_*`.
- Clipes novos apenas se a UAL não cobrir (2H, arco, staff).
- Blend de ataque/dano/morte; `Hit_Chest`, `Hit_Head`; `Interact`; `Crouch_Idle` para prece.
- Ajuste de root motion e velocidade de walk/sprint por raça.
- Validação de pés no chão e mão na arma em todos os corpos.

**Aceite**
- Combate completo sem T-pose e sem deslize visível.
- Teste `teste_animacoes_personagem.gd` verde nos 16 corpos (ou nos 6 + amostra).

### Fase 5 - LOD e performance (2-3 dias)

**Entregas**
- 3 LODs por corpo: LOD0 herói, LOD1 NPC, LOD2 multidão.
- Geração de LOD no importador Godot ou decimação no Blender; validar pesos.
- Compressão de textura (VRAM), 1024/512.
- Consolidação de materiais e atlas.
- Cena de estresse: 30-50 NPCs animados.
- Medição de FPS, triângulos e draw calls.

**Aceite**
- 60 fps a 1080p na cena de estresse (ou meta acordada).
- Transição de LOD sem "pop" evidente a 16-70 m.
- Orçamento documentado em `docs/estilo_visual.md`.

### Fase 6 - QA, documentação e handoff (2 dias)

**Entregas**
- Atualizar `docs/estilo_visual.md` (orçamento de polígonos e texturas de personagem).
- `docs/BIBLIA_PERSONAGENS.md`: raças, silhuetas, paleta, partes, sockets, clipes.
- Atualizar créditos (CC0 Quaternius) se necessário.
- Rodar todos os testes headless; commit com mensagem clara.
- Screenshots/turntables para revisão.

**Aceite**
- Todos os testes verdes.
- Documentação e créditos atualizados.
- Handoff pronto para o agente de integração/Godot.

---

## 4. Critérios de aceite globais

- [ ] 16 variantes (9 raças) jogáveis.
- [ ] 1 contrato de esqueleto (65 ossos) respeitado por todos.
- [ ] 43 clipes da UAL compatíveis; 11 clipes do jogo validados em todos os corpos.
- [ ] Cel-shading + contorno em todos os personagens; nenhum `StandardMaterial3D`.
- [ ] Equipamento visível (armas, armaduras, acessórios) com persistência no save.
- [ ] 3 LODs e orçamento de textura documentados.
- [ ] Testes headless verdes.
- [ ] Nada de conteúdo copiado de outros jogos; apenas assets CC0 com crédito.

---

## 5. Riscos e mitigação

| Risco | Impacto | Mitigação |
|---|---|---|
| Rest pose diverge ~3-17° entre corpos | Distorção em pescoço/mãos/pés | Validar clipe a clipe; alinhar rest pose no Blender ou usar BoneMap |
| Orçamento antigo (300-600 tri) vs 13-15k | Performance e expectativa de estilo | Definir novo orçamento + LODs; atualizar doc |
| 10 raças novas em pouco tempo | Qualidade inconsistente | Kit modular + priorização; entregar 6 corpos primeiro |
| Sereia/fada/lagarto exigem ossos/animações novas | Escopo e quebra do contrato | Decidir entre ossos-folha + procedimental ou adiar |
| Texturas 2048 e GLBs de 10-12 MB | VRAM e download | Base color 1024/512 + compressão; descartar normal/roughness |
| Armaduras estáticas sem skin | Rig de equipamento complexo | Transferência de pesos no Blender; validar em poses extremas |
| Mistura de estilos (Quaternius realista vs cel) | Personagem "colado" no cenário | Converter tudo para cel + contorno; teste visual lado a lado |

---

## 6. Decisões aprovadas (06/12/2026)

1. **Escopo da primeira entrega:** todas as 9 raças, priorizando as 16 variantes antes do equipamento. Qualidade acima de prazo.
2. **Direção de arte:** kitbash sobre a base Quaternius, com cel-shading cartoon estilizado, cores saturadas e sombreamento em bandas como a referência visual enviada.
3. **Orçamento de polígonos:** 8-12k no herói, com LODs para NPCs e multidão.
4. **Sereia/fada/lagarto:** ossos-folha + animação procedimental no Godot, sem quebrar a UAL.
5. **Referência visual:** paleta vibrante, contorno escuro, 3-4 bandas de luz com sombra deslocada para tons frios e brilho quente; silhuetas simples e legíveis.

---

## 7. Ordem recomendada (revisada)

```
Fase 0 (pipeline + contrato + auditoria + preview)
   ↓
Fase 1 (6 corpos + cel da referência + raça/gênero)
   ↓
Fase 2 (10 variantes)                  ← completar as 9 raças
   ↓
Fase 3 (equipamento/sockets)           ← Marco 32
   ↓
Fase 4 (animação/combate)
   ↓
Fase 5 (LOD/performance)
   ↓
Fase 6 (QA/docs)
```

A Fase 2 pode rodar em paralelo com a Fase 3 se houver dois modeladores. Com um agente só, a ordem acima entrega primeiro o visual e depois o equipamento, conforme a decisão do usuário.
