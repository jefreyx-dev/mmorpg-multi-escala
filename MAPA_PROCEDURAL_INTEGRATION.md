# Mapa procedural — Opção B — guia de integração

Planeta de 1024 m gerado por seed (Opção B de `MAPA_PROCEDURAL_DESIGN.md`),
integrado no projeto `mmorpg-multi-escala` (Godot 4.7). O mapa plano antigo
de 320 m foi substituído pelo gerador; nada foi enviado ao GitHub ainda —
as mudanças estão só no clone local, sem commit.

> Não testado rodando no Godot. Não há binário do Godot neste ambiente.
> Os arquivos foram escritos seguindo o código atual do repositório (lido
> em 2026-12-04) e verificados por leitura, validação de JSON e simulação
> da lógica do gerador em Python (ver passo 11). Abra o projeto no editor
> e rode o checklist do passo 10.

## O que muda no jogo

1. **Terreno com altura** — grade 256×256 (257×257 vértices, espaçamento
   4 m), alturas quantizadas em degraus de 1 m, cor por vértice conforme
   o bioma. Colisão `HeightMapShape3D` na mesma grade, camada do chão (1).
2. **Mar e lagos** — plano de água semitransparente em y = 0 ao redor do
   continente (a borda do mapa afunda abaixo do mar) e dois lagos gerados:
   Lago do Vale perto da cidade e Pântano Nebuloso na região de pântano.
   Paredes invisíveis na borda impedem sair do planeta.
3. **Biomas e áreas** — os mesmos 5 tipos de `areas.json` (campo nv 1–4,
   floresta nv 4–8, deserto nv 6–10, pântano nv 6–10, montanha nv 10–15),
   com as mesmas cores e níveis, mas centro e raio são encontrados pelo
   gerador a cada seed. Não há mais disco de cor: o bioma aparece na cor
   do próprio terreno. `MobSystem.area_na_posicao()` continua igual.
4. **Cidade inicial** — Vale do Início (humanos, capital inicial, raio 28),
   com prefeitura, praça e 4 casas, num platô achatado para 2 m. Perto
   dela, com `E`, abre o painel da prefeitura (nome, povo, serviços).
   Mercado, treinador de profissão e estábulo são só texto por enquanto;
   o estábulo já é o gancho da montaria.
5. **Nós e mobs por bioma** — mineração na montanha, ervas e lenha na
   floresta, agricultura/caça/criação no campo, alquimia no pântano,
   extração de mana na floresta. Mobs nascem dentro da área deles, na
   mesma contagem de antes (9 mobs, 12 spawns), com o mesmo id estável
   (`mob:índice`) para o save de respawn.
6. **Pesca nos lagos gerados** — os pontos deixam de ser fixos (14, 12) e
   passam a ser a margem dos lagos gerados. O Lago do Vale continua fácil
   e o Pântano continua avançado; o resto da pesca não mudou.
7. **Save versão 2** — `personagem["planeta"]` guarda `{id, nome, seed,
   tamanho, deuses: [], npcs_gerentes: [], cidades: [{id, centro}]}`.
   Save antigo (versão 1) migra com a seed 12345 e o jogador renasce na
   cidade inicial; save novo usa a seed 20261204.

## Arquivos novos

| Arquivo | O que faz |
| --- | --- |
| `scripts/planet_generator.gd` | Regras do planeta, `RefCounted` com funções `static`: `altura()`, `bioma()`, `cor_bioma()`, `gerar_planeta()`, `encontrar_regioes()`, `encontrar_lagos()`, `colocar_cidade()`, `posicao_no_farm()`, `spawns_para_mob()`, mais `aplicar_perda_destruicao()`, `destruir_planeta()` e `reconstruir_planeta()` (Fase 3, não chamados pelo jogo). |
| `scripts/terrain_generator.gd` | `criar_mundo(seed, tamanho)`: malha em grade com cor por vértice, `HeightMapShape3D`, mar e paredes da borda. |
| `scripts/city.gd` | Cidade no mundo (`StaticBody3D`, mesmo padrão de `farm_node.gd`): praça, prefeitura, casas, rótulo, `texto_painel()`. |
| `data/cidades.json` | `cidade_vale` / Vale do Início, `capital_inicial`, humanos, nv 1–4, raio 28, `centro: null` (o gerador escolhe), serviços `mercado`, `treinador_profissao`, `estabulo`. |
| `data/planetas.json` | `planeta_vale` / Vale de Aether, seed 20261204, tamanho 1024, `deuses: []`, `npcs_gerentes: []`, e a galáxia com `deuses_supremos: []`. |

## Arquivos alterados

| Arquivo | O que mudou |
| --- | --- |
| `data/game_config.gd` | `TAMANHO_TERRENO` 320 → 1024; novas constantes `PLANETA_SEED_PADRAO` (20261204), `PLANETA_SEED_MIGRACAO` (12345), `NIVEL_MAR` (0), `ALTURA_MAXIMA_MONTANHA` (16), `GRADE_TERRENO` (256); 4º nível de zoom "Mapa (planeta)" (70 m / 60°). `POSICAO_INICIAL` fica só como fallback — o spawn de verdade é o centro da cidade inicial. |
| `scripts/save_system.gd` | `VERSAO_SAVE` 1 → 2. |
| `scripts/main.gd` | Preloads do gerador/terreno/cidade; `_ready()` gera o planeta antes de colocar qualquer coisa; `_criar_terreno()` usa `GeradorTerreno.criar_mundo()`; `_criar_areas()` sem discos (só props, com y do terreno); `_criar_decoracao()` por densidade e bioma com a seed do planeta; `_criar_nos_farm()`, `_criar_mobs()` e `_criar_pontos_pesca()` por regra de bioma; `_criar_cidade()` + painel da prefeitura; `_normalizar_dados_progresso()` com a migração do planeta; `_restaurar_posicao()` recalcula o y do terreno; `_criar_jogador()` nasce na cidade inicial; prompt e prioridade `E`: mob > pesca > cidade > farm. |
| `scripts/player.gd` | Queda passa de `y < -20` fixo para `altura(x, z) - 20`, e o retorno vai para a cidade inicial (não para a origem). O destino do clique já usava o y do raycast — conferido, não precisou mudar. Sem pulo, sem nado, sem montaria. |
| `scripts/camera_rig.gd` | Sem mudança de código — o 4º nível de zoom vem de `game_config.gd` e a roda do mouse já usa `NIVEIS_ZOOM.size()`. |

## Como o planeta é gerado (ordem, não trocar)

Terreno → biomas → água (lagos) → cidade → nós de coleta → mobs → pesca.
Um POI nunca é colocado antes de o terreno dele existir.

- **Altura:** `FastNoiseLite` (sem plugin) — continental (freq. 0,0015),
  detalhe (0,008), umidade (0,003) e montanha (0,002, só acima de 0,45,
  ×22). Mar < 0; praia 0–1; campo 1–4; colina 4–9; montanha 9–16; neve
  acima de 14. Queda para o mar na borda a partir de 30% do raio.
- **Cidade:** o melhor ponto num raio de 200 m da origem, por pontuação
  (campo +40, altura 1,5–9 +30, plano +20, até 150 m da origem +15,
  até 80 m da água +20). Depois de escolhida, o terreno num raio de 20 m
  é achatado para 2 m, para a praça e a prefeitura nascerem planas.
- **Regiões:** varredura em grade de 32 m; cada bioma vira uma área com o
  formato de `areas.json`. Se um bioma quase não aparece com a seed, a
  região vai para o ponto mais extremo dele (mais alto para montanha,
  mais seco para deserto, mais úmido para floresta/pântano) — o jogo
  nunca fica sem uma área.
- **Determinismo:** mesma seed + mesmo tamanho = mesmo planeta. O gerador
  é configurado uma vez em `_ready()`; `terrain_generator` não reconfigura
  (reconfigurar apagaria o platô da cidade — ver `configurado_para()`).

## Destruição e reconstrução (Fase 3, já no código, não ligado ao jogo)

Só um deus supremo pode destruir um planeta (máx. 3, Fase 3). Em
`planet_generator.gd`, `destruir_planeta()` aplica a regra do Jeferson e
`reconstruir_planeta()` gera o planeta novo com outra seed:

- Perdem: todos os itens **Comum** e **Normal** da mochila, **30% do
  Gold** e **30% dos materiais coletados** (Raro ou melhores).
- Mantêm: itens Raro, Superior, Lendário, Supremo e Único, o que está
  **equipado** (equipar tira o item da mochila, então ele nem entra na
  conta), nível, XP, habilidades e devoção.
- O personagem renasce na cidade inicial do planeta reconstruído; o
  respawn dos mobs e a posição salva são limpos.

**Atenção — Gold:** o jogo hoje não tem moeda — não existe campo `ouro`
em nenhum script ou dado. `aplicar_perda_destruicao()` lê
`personagem.get("ouro", 0)`, então hoje a perda de ouro é 0. Quando a
moeda existir, a perda de 30% já funciona sem mudar o gerador.

## Passo 10 — Como testar no Godot

1. Abra o projeto no Godot 4.7 e rode a cena `Main.tscn` (crie um
   personagem antes, se o save estiver vazio).
2. **Spawn:** o jogador nasce na praça de Vale do Início, em chão plano,
   com a prefeitura na frente. O rótulo deve dizer
   `Vale do Início / Prefeitura — E: entrar`.
3. **Cidade:** chegue perto da prefeitura e aperte `E`. O painel abre
   com nome, povo (humanos) e os 3 serviços. Feche com `E` e confira que
   a câmera volta ao zoom anterior. Abrir `C/K/I/P` com o painel da
   cidade aberto deve fechar a cidade sem travar o zoom.
4. **Terreno e altura:** ande e clique em colinas — o jogador sobe e
   desce, o clique funciona em ladeira e o marcador fica no chão. Suba
   numa montanha: acima de ~45° o `move_and_slide()` deve barrar.
5. **Biomas:** rode com o zoom 3 (70 m) e confira campo verde, floresta
   escura, deserto amarelo, pântano esverdeado e montanha clara/neve.
   O rótulo de área (canto superior direito) deve mudar conforme a região.
6. **Mar:** ande até a borda — o terreno desce para baixo da água, o mar
   cobre a beirada e a parede invisível impede sair do mapa.
7. **Lagos e pesca:** ache o Lago do Vale perto da cidade (disco de água
   com juncos) e pesque com `E` — o fluxo é o mesmo de antes. Vá ao
   Pântano Nebuloso e repita.
8. **Nós e mobs:** confira um nó de mineração na montanha, ervas na
   floresta e um mob dentro da área do nível dele (ex.: javali em Campos
   do Vale, golem na montanha). Derrote um mob e confira que o respawn
   continua funcionando.
9. **Save antigo:** com um save da versão 1, abra o jogo — o personagem
   deve renascer na cidade inicial (não na posição antiga do mapa plano)
   e o save passa a ter `planeta` com seed 12345. Feche e reabra: o
   planeta deve ser o mesmo (mesma cidade, mesmos lagos).
10. **Determinismo:** feche e reabra duas vezes sem mudar nada — cidade,
    lagos, regiões e nós devem nascer nos mesmos lugares.

## Passo 11 — O que já foi verificado sem o Godot

- Todos os JSON novos e alterados são válidos (`cidades.json`,
  `planetas.json`, `areas.json`, `mobs.json`, `profissoes.json`,
  `itens.json`).
- Todos os `.gd` passam no teste de balanceamento de `()`, `[]`, `{}` e
  não têm indentação com espaços.
- Simulação em Python da lógica do gerador (ruído de valor com FBM,
  modelo do `FastNoiseLite`): os 5 biomas aparecem nas amostras (campo
  235, floresta 149, deserto 13, pântano 19, montanha 29, numa grade de
  32 m); a cidade é encontrada em campo, plana, perto do lago; o platô
  achata a altura para 2 m; a borda é mar (altura -4); alturas dentro de
  -4 a 16; 12 spawns de mobs e 8 profissões coletáveis (menos pesca).
- Dois problemas achados e corrigidos na revisão, antes de qualquer
  teste: (a) `terrain_generator` reconfigurava o gerador e apagava o
  platô da cidade — agora só configura se a seed mudou; (b) o Lago do
  Vale podia nascer abaixo do nível do mar — agora prefere terra seca.
- O clique do mouse já usava o y do raycast — conferido em `player.gd`,
  não precisou mudar.

## Pontos para conferir primeiro no Godot (riscos conhecidos)

1. **Colisão do terreno:** corrigida em 2026-12-04 — a escala era
   `tamanho / (DIVISOES + 1)` = 3,984 e passou a `tamanho / DIVISOES`
   = 4,0, para a colisão `HeightMapShape3D` cobrir −512..512 igual
   à malha. Se o jogador ainda afundar ou flutuar, conferir
   `terrain_generator.gd`, `_criar_colisao_terreno()`.
2. **Biomas com a seed real:** a distribuição de umidade/altura do
   `FastNoiseLite` real pode diferir da simulação. Se o deserto não
   aparecer, baixar o limite de umidade do deserto em `bioma()` (hoje
   0,32); se a montanha sumir, subir o multiplicador do ruído de
   montanha (hoje ×20) ou baixar o corte (hoje 0,30).
3. **Sombras:** `directional_shadow_max_distance` continua 120 m — num
   mapa de 1024 m, as sombras somem longe da câmera. Se incomodar, subir
   em `_criar_ambiente()`.
4. **Água rasa da borda:** o jogador pode andar na água rasa da beirada
   (não há nado na Fase 1) — é conhecido e aceito por enquanto.
5. **Performance:** ~460 nós de decoração + ~63 props de área + terreno
   de ~66 mil vértices. Se a abertura ficar lenta, baixar as contagens
   em `_criar_decoracao()` (hoje 120 gramas, 220 árvores, 120 pedras).

## Valores para ajustar

| O que muda | Onde | Valor atual |
| --- | --- | --- |
| Tamanho do planeta | `game_config.gd`, `TAMANHO_TERRENO` | 1024 m |
| Seed do planeta inicial | `game_config.gd`, `PLANETA_SEED_PADRAO` | 20261204 |
| Seed da migração (saves v1) | `game_config.gd`, `PLANETA_SEED_MIGRACAO` | 12345 |
| Grade do terreno | `game_config.gd`, `GRADE_TERRENO` / `terrain_generator.gd`, `DIVISOES` | 256 (257×257 vértices, 4 m) |
| Frequência continental / detalhe / umidade / montanha | `planet_generator.gd`, `configurar()` | 0,0025 / 0,008 / 0,003 / 0,0025 |
| Corte e força da montanha | `planet_generator.gd`, `altura()` | acima de 0,30, ×20 |
| Base da altura / queda da borda | `planet_generator.gd`, `altura()` | +4,5 m / queda a 42% do raio, 12 m |
| Limite de umidade do deserto | `planet_generator.gd`, `bioma()` | 0,32 |
| Raio da cidade inicial | `data/cidades.json`, `raio` | 28 m |
| Decoração | `main.gd`, `_criar_decoracao()` | 120 gramas, 220 árvores, 120 pedras |
| Zoom de mapa | `game_config.gd`, `NIVEIS_ZOOM[3]` | 70 m / 60° |
| Perda na destruição | `planet_generator.gd`, `PERDA_OURO` / `PERDA_MATERIAIS` | 30% / 30% |

Se o mapa ficar fácil ou difícil demais de atravessar, o próximo passo é
a montaria (gancho já pronto no estábulo) — não mudar o tamanho do planeta
antes de testar a pé.

## Correção 2026-12-04 — erro de parser no Godot 4.7.2

- **Erro que o Jeferson viu ao rodar o jogo:** `Parser Error: Cannot
  infer the type of "melhor" variable because the value doesn't have a
  set type`, em `res://scripts/planet_generator.gd`, linhas 279 e 282
  (o jogo nem abria; 2 erros no total, mais 7 avisos).
- **Causa:** em `encontrar_regioes()`, `pontos` é um `Array` sem tipo
  (vem de `pontos_por_bioma.get(tipo, [])`), então `pontos[0]` é
  `Variant` e o Godot não consegue inferir o tipo de
  `var melhor := pontos[0]` (erro 1). O mesmo acontecia no laço:
  `p` também é `Variant`, então `var d := p.length()` também não
  inferia (erro 2, a segunda linha em vermelho no print).
- **Correção:** tipo explícito em vez de `:=` nesses pontos, em
  `encontrar_regioes()`: `var melhor: Vector2 = pontos[0]`,
  `var d: float = ponto_campo.length()` (com
  `var ponto_campo: Vector2 = p`), e o mesmo nos outros dois laços
  sobre `pontos` (`var ponto_soma: Vector2 = p`,
  `var ponto_disp: Vector2 = p`). Por prevenção, também com tipo
  explícito: `modelo.duplicate(true)` nas linhas de `area` e `cidade`
  (`var area: Dictionary = ...`, `var cidade: Dictionary = ...`),
  `servicos` em `city.gd` (`(dados.get("servicos", []) as Array)`) e
  a posição do spawn em `main.gd` (`var pos_spawn: Vector3 = pontos[i]`).
- **Os 7 avisos:** não bloqueiam o jogo de abrir — aviso é diferente
  de erro. Eram acessos inseguros a `Variant` nos mesmos laços sobre
  `Array` sem tipo (somar `p` direto, chamar `p.length()` /
  `p.distance_to()` sem tipar), mais atribuições de `Variant` para
  variável tipada (`servicos`, posição do spawn). As correções acima
  tipam esses acessos, então os avisos desse trecho devem sumir ou
  cair; se algum aviso sobrar no editor, ele não impede de rodar.
- **Re-teste:** extrair o zip corrigido por cima da pasta do projeto
  (mesmo procedimento do teste anterior) e rodar de novo. Se outro
  erro de parser aparecer, anotar o arquivo e a linha do print, como
  desta vez.

## Correção 2026-12-04 — mar sem fim, sem montanhas nem vales

- **O que o Jeferson viu no teste:** o jogo abria, mas o personagem
  parecia voar num mar sem fim, sem montanhas nem vales.
- **Causa, com conta:** `altura()` era
  `continente × 7 + detalhe × 2 + 1,5` e a queda para o mar
  começava a 30% do raio. O FBM concentra os valores perto de 0,
  então a base típica era ~1,5 ± 2,5 m (~27% do interior abaixo
  de 0) e tudo fora de 307 m — 64% da área do mapa — afundava.
  Simulação em Python da fórmula antiga (ruído de valor
  aproximando o `FastNoiseLite`, `/tmp/sim_mapa2.py`): mar 57%
  do mapa (seed 20261204) e 53% (seed 12345), montanha 0%,
  altura máxima 4–5 m, altura média da terra 1,3–2,3 m.
- **Correção em `planet_generator.gd`:**
  - `altura()`: `continente × 9 + detalhe × 2,5 + 4,5`;
    frequência continental 0,0015 → 0,0025; montanha corte
    0,45 → 0,30, ×22 → ×20, frequência 0,002 → 0,0025;
    queda para o mar só a partir de 42% do raio (430 m),
    largura 8% do tamanho, profundidade 12 m (antes 30% /
    20% / 14 m). Faixas de altura sem mudança.
  - `colocar_cidade()`: ponto com altura < 1,0 é rejeitado
    de vez (antes só perdia 30 pontos e podia vencer no mar);
    fallback é o ponto mais alto num raio de 200 m.
  - `cor_bioma()`: `Color(...)` → `Color.html(...)` explícito.
- **Correção em `terrain_generator.gd`:** escala da colisão
  `tamanho / (DIVISOES + 1)` = 3,984 → `tamanho / DIVISOES`
  = 4,0. A grade tem 257 pontos, então o vão é
  (257 − 1) × 4 = 1024 m e a colisão centrada cobre
  −512..512, igual à malha. A ordem dos dados (`z` por
  linha, `x` mais rápido) foi conferida na documentação
  do Godot 4 e já estava certa — nenhum bug de ordem.
- **Correção em `player.gd`:** `floor_snap_length` 0,1
  (padrão) → 0,5, para o jogador não soltar do chão a cada
  descida de 1 m nas ladeiras.
- **Simulação da fórmula nova, mesmas seeds:** mar 32%
  (20261204) e 30% (12345) do mapa todo — quase todo no
  anel da borda — e 0% de mar no interior (raio < 400 m);
  montanha 1,8% / 8,1%; altura máxima 11 m / 13 m; altura
  média da terra 4,4 m / 5,4 m; cidade em campo (altura
  8 m / 5 m); lago mais baixo seco a 2 m / 4 m. A simulação
  usa ruído de valor, não o simplex do Godot — os números
  reais podem variar um pouco.
- **Re-teste:** extrair o zip corrigido por cima da pasta
  do projeto e rodar. O esperado: nascer na praça da cidade
  em terra verde, ver colinas e montanhas ao redor, e o mar
  só na borda do mapa. Se ainda houver muito mar no interior
  ou pouca montanha, anotar em que direção andou e o que viu
  — o próximo ajuste é subir a base (+4,5 → +5,5) ou baixar
  o corte da montanha (0,30 → 0,25).
