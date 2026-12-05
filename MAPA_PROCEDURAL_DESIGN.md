# Mapa procedural — planeta gerado por seed (rascunho para escolha, não enviado ao repo)

Data: 2026-12-04. Origem: Jeferson pediu para reestabelecer mapa e áreas
antes de avançar com montaria/mana, e escolheu criar o desenho do mapa
procedural (2026-12-04). A pesca já foi integrada e enviada
(commit 325668137bbc6507782dfd0af3e372a31096a0ad); este é o próximo
reestabelecimento, no mesmo esquema: Kaiju cria, integra e envia;
Jeferson só testa depois. Nada deste desenho foi construído nem enviado.

**Atualização 2026-12-04:** a Opção B foi construída e integrada no clone
local (não enviada ao GitHub, sem commit). Arquivos:
`scripts/planet_generator.gd`, `scripts/terrain_generator.gd`,
`scripts/city.gd`, `data/cidades.json`, `data/planetas.json`, e integração
em `main.gd`, `player.gd`, `game_config.gd` e `save_system.gd` (versão 2).
Guia: `MAPA_PROCEDURAL_INTEGRATION.md`. Duas decisões de ajuste na
construção, fora do desenho original: (1) um 4º ruído só de montanha
(corte 0,30, ×20, depois da correção do "mar sem fim" em 2026-12-04 —
antes era corte 0,45, ×22, e ainda assim a montanha era 0% do mapa);
(2) o limite de umidade do deserto subiu de
0,25 para 0,32 pelo mesmo motivo (o FBM concentra a umidade perto de 0,5).
Não testado no Godot.

## Visão do jogo (como o Jeferson descreveu)

- **Fase 1 (atual):** RPG, personagem visto por cima, anda pelo mundo,
  coleta, enfrenta mobs, entra em masmorra com luta de turno e visita
  cidades e prefeituras.
- **Fase 2:** o jogador ascende a deus e administra um planeta, numa
  visão de gerenciamento como Spore / Age of Empires: dá zoom, chega
  perto, gerencia NPCs para coleta e produção, cria mais mundos ou
  destrói e recria. Até 9 jogadores podem ascender a deus e governar
  planetas juntos, com os jogadores abaixo deles ajudando a gerenciar.
- **Fase 3:** até 3 deuses supremos, do núcleo do universo, enxergam a
  galáxia e vários planetas ao mesmo tempo. Dali mandam coisas, criam
  monstros, criam buracos negros e gerenciam o universo.
- **Regra do mapa, dita pelo Jeferson:** o mapa tem de ser muito grande,
  quase global, e procedural. Quando um planeta é construído, montanhas,
  mares, florestas e desertos surgem aleatoriamente, com uma seed, para
  o mesmo planeta ser o mesmo ao voltar. Os locais/áreas **não** são
  aleatórios no tipo: a Cidade A sempre tem prefeitura, um tipo de povo
  e uma função, mas **onde** ela nasce pode ser aleatório, seguindo regras.

## O que já existe (verificado no repo local, espelho da main)

- Terreno plano (`scripts/main.gd`, `_criar_terreno()`): um único
  `PlaneMesh` de `Cfg.TAMANHO_TERRENO = 320.0` m
  (`data/game_config.gd`), com uma `BoxShape3D` de 320 × 1 × 320 m
  e o topo em y = 0. Um só `StaticBody3D`, camada `CAMADA_CHAO = 1`,
  material verde chapado `6aa84f`. Não há altura, relevo, mar, rio
  nem montanha de verdade — "montanha" hoje é só um disco de cor.
- 5 áreas fixas (`data/areas.json`, lidas por `scripts/mob_system.gd`):
  Campos do Vale (0, 0, raio 70, nv 1–4), Floresta Sombria (0, −90,
  raio 60, nv 4–8), Deserto Escaldante (95, 0, raio 60, nv 6–10),
  Pântano Nebuloso (−100, 75, raio 55, nv 6–10), Montanhas Geladas
  (−95, −95, raio 60, nv 10–15). Em `main.gd`, `_criar_areas()`
  desenha cada área como um disco (`CylinderMesh`, altura 0,05,
  y = 0,025) sobre o terreno plano. A função que decide a área atual,
  `MobSystem.area_na_posicao()`, só mede distância 2D ao centro.
- Decoração (`scripts/main.gd`, `_criar_decoracao()`): seed fixa
  `rng.seed = 12345`, limite `320 × 0,45 = 144` m, 30 manchas de
  grama, 60 árvores e 30 pedras, todas com y = 0 (ou y fixo).
  Os props de cada área (`_criar_props_area()`) usam
  `rng.seed = absi(hash(id da área))`, ou seja, determinísticos por
  área, mas as áreas em si são fixas.
- Jogador (`scripts/player.gd`, `data/game_config.gd`):
  `VELOCIDADE_JOGADOR = 7,0`, `GRAVIDADE = 25,0`, cápsula de 1,8 m
  com os pés em y = 0. O clique no chão usa raycast só na camada
  do chão e **ignora y** (`ate_destino.y = 0.0`). Se cair abaixo de
  y = −20, volta para `POSICAO_INICIAL = (0, 0,05, 0)`. Não há
  pulo, escalada, nado nem montaria.
- Câmera (`scripts/camera_rig.gd`, `data/game_config.gd`): isométrica,
  guinada fixa 45°, FOV 50, 3 níveis de zoom — 7 m / 30°,
  16 m / 45°, 38 m / 55° — e segue o alvo + `ALTURA_FOCO = 1,0`.
  Não há zoom de mapa-múndi nem visão de gerenciamento.
- Nós de coleta (`scripts/main.gd`, `_criar_nos_farm()`): um nó por
  profissão coletável, em círculo de raio `7,6 + (i % 3) × 0,8` m
  ao redor do spawn, y = 0. A pesca foi separada disso:
  `scripts/fishing_system.gd`, `pontos_pesca()` — Lago do Vale
  (14, 12), raio de água 4, e Pântano Nebuloso (−100, 75), raio 5 —
  com alcance de pesca 5,8 m a partir da margem.
- Mobs (`data/mobs.json`, `scripts/mob_system.gd`,
  `scripts/world_mob.gd`): 9 mobs, 12 spawns no total, todos com
  coordenadas fixas `[x, z]` e y = 0 em `main.gd`, `_criar_mobs()`.
  O id de spawn é estável (`mob:índice`) e o respawn fica no save
  em `personagem["mobs_respawn"]`.
- Save (`scripts/save_system.gd`): um só arquivo,
  `user://personagem.json`, `VERSAO_SAVE = 1`, guarda o dicionário
  `personagem` inteiro, incluindo `posicao_mundo`. Não há campo de
  planeta, seed, cidade, deus ou galáxia no save hoje.
- Raças (`data/racas.json`): 9 raças — humanos, orcs, elfos, druidas,
  magos, anões, sereias, fadas, povo_lagarto — com atributos,
  multiplicadores e habilidade inata. São o "tipo de povo" que uma
  cidade pode ter.
- Não existe no jogo, hoje: nenhuma cidade, prefeitura, mar, rio,
  altura de terreno, `FastNoiseLite`, geração procedural, chunk,
  streaming, planeta, galáxia, deus ou NPC gerenciável. Os nomes
  "Deus da Guerra" / "Deus Menor da Magia" aparecem só como nomes
  de habilidades em `trilhas_classes.json`, não como divindades.

## O desenho

### 1. Modelo de planeta: seed por planeta

Um planeta é um dado, não uma cena fixa:

```json
{
  "id": "planeta_vale",
  "nome": "Vale de Aether",
  "seed": 20261204,
  "tamanho": 1024.0,
  "nivel_mar": 0.0,
  "biomas": ["campo", "floresta", "deserto", "pantano", "montanha"]
}
```

- A seed fica no save, em `personagem["planeta"]` (novo campo).
  Sem ela, o planeta não é o mesmo ao voltar. Com ela, o mesmo
  planeta é sempre o mesmo: o gerador usa a seed para o ruído e
  para o `RandomNumberGenerator` de tudo o resto, sempre na mesma
  ordem (terreno → biomas → água → cidades → santuários →
  masmorras → nós de coleta → mobs → pesca).
- Um planeta por save na Fase 1. A Fase 2/3 usa o **mesmo**
  gerador com outra seed/tamanho para criar outros planetas —
  nada de um segundo gerador.
- Migração de saves antigos (sem `planeta`): dar a eles a seed
  `12345` — a mesma que a decoração usa hoje — e o tamanho
  escolhido na opção (1024 m na opção B). O spawn é
  reposicionado para o chão novo, não para y = 0,05 fixo.
  Subir `VERSAO_SAVE` de 1 para 2 quando o campo for criado.

### 2. Tamanho: por que 1024 m na opção recomendada (e não infinito)

- Hoje: 320 m. A 7 m/s, atravessar o mapa leva ~46 s.
  É um quintal, não um planeta.
- 1024 m: atravessar leva ~146 s (~2,5 min) a pé, ~1 min com
  uma montaria futura a ~15 m/s. Cabe a pé na Fase 1 e ainda
  dá para ver o mapa inteiro com o zoom afastado (38 m) sem
  perder a noção de lugar. É o tamanho que cabe gerar de uma
  vez, sem streaming.
- 2048 m: atravessar leva ~293 s (~5 min) a pé. Já exige
  montaria ou viagem rápida para não ficar cansativo, e o
  terreno precisa de mais subdivisões para não ficar liso.
- 4096 m: ~10 min a pé. Não cabe na Fase 1 sem streaming
  (gerar e mostrar só perto do jogador) e sem viagem rápida.
  Fica para depois, quando a montaria existir.
- **Não é infinito.** "Quase global" aqui significa: grande o
  bastante para o jogador não ver a borda com facilidade,
  com mar ao redor como limite natural, e não um mundo sem fim.

### 3. Altura: ruído, nível do mar e terreno andável

- Usar `FastNoiseLite`, que já existe no Godot 4, sem plugin:
  - Ruído continental (frequência 0,0025, amplitude 9):
    decide onde há continente e onde há mar.
  - Ruído de detalhe (frequência ~0,008, amplitude 2,5):
    colinas e vales dentro do continente.
  - Ruído de umidade (frequência ~0,003): decide floresta
    contra deserto, pântano contra campo.
  - Ruído de montanha (frequência 0,0025, corte 0,30, ×20):
    ergue cordilheiras onde o continente sozinho não chega.
  - Base da altura: +4,5 m. Queda para o mar só a partir de
    42% do raio (430 m), chegando ao fundo na borda (512 m),
    com profundidade 12 m. Valores corrigidos em 2026-12-04
    após o teste do Jeferson ("mar sem fim") — ver a seção
    "Correção 2026-12-04 — mar sem fim" no fim do documento:
    a fórmula original (+1,5, continente ×7, queda a 30%)
    deixava 57% do mapa abaixo do mar e 0% de montanha.
- Altura proposta (em metros, y = 0 é o nível do mar):
  mar < 0; praia 0 a 1; campo/planície 1 a 4; colina 4 a 9;
  montanha 9 a 16; pico com neve acima de 14. A altura final é
  `altura(x, z)` em `planet_generator.gd`, uma função pura —
  o resto do jogo só pergunta a altura de um ponto, nunca
  recalcula o ruído.
- Para manter o visual low-poly do jogo, quantizar a altura
  em degraus de 1 m (altura arredondada para o inteiro mais
  próximo). O terreno continua chapado por face, sem parecer
  liso demais, e a colisão bate com o visual.
- Malha do terreno: gerar uma `ArrayMesh` em grade, não um
  `PlaneMesh` plano. Resolução proposta para 1024 m: grade
  256 × 256 vértices (espaçamento 4 m, ~65 mil vértices).
  Para 2048 m, a mesma grade dá espaçamento 8 m — aceitável
  para montanhas, ruim para colinas; aí a grade sobe para
  512 × 512 (~260 mil vértices) ou o terreno é dividido em
  blocos. Colisão com `HeightMapShape3D` gerado da mesma
  grade, na mesma camada `CAMADA_CHAO = 1` de hoje.
- O que o jogador sente: `player.gd` precisa mudar em 3
  pontos, e só neles — (a) o destino do clique passa a usar
  o y do raycast, não `y = 0`; (b) o spawn e o
  `_restaurar_posicao()` passam a usar `altura(x, z) + 0,05`;
  (c) a segurança de queda passa de `y < −20` fixo para
  `y < altura(x, z) − 20`. Andar em ladeira usa o
  `move_and_slide()` que já existe; ladeiras acima de ~45°
  viram parede (montanha intransitável sem escalada — o que
  já prepara a escalada pedida antes, sem construí-la agora).

### 4. Biomas: altura + umidade, mantendo os 5 tipos de hoje

| Bioma | Regra (altura + umidade) | Nível | Cor de hoje |
|---|---|---|---|
| Mar | altura < 0 | — (barreira) | azul `3d8fd1` |
| Praia | 0 a 1, perto do mar | 1–4 | areia clara |
| Campo | 1 a 4, umidade média | 1–4 | `6aa84f` |
| Floresta | 1 a 6, umidade alta | 4–8 | `3f6b3a` |
| Deserto | 1 a 6, umidade baixa | 6–10 | `d9b96e` |
| Pântano | 0 a 2, umidade muito alta | 6–10 | `50685a` |
| Montanha / neve | acima de 9 / acima de 14 | 10–15 | `c9d6dd` |

- Os 5 tipos de `areas.json` continuam existindo, com os mesmos
  níveis e as mesmas cores. O que muda é que o **centro e o
  raio deixam de ser fixos**: o gerador encontra regiões
  contíguas de cada bioma e registra cada uma como uma área
  (`centro`, `raio`, `tipo`, `nivel_min`, `nivel_max`), no
  mesmo formato de hoje. `MobSystem.area_na_posicao()` continua
  funcionando sem mudar, porque continua medindo distância 2D
  ao centro.
- O nível de uma região passa a crescer com a distância do
  spawn e com a altitude, não só com o bioma: perto do spawn
  é nv 1–4 mesmo que seja floresta; longe e alto é nv 10–15
  mesmo que seja campo. Isso impede o jogador novo de cair
  numa montanha nv 14 ao lado do spawn.
- Decoração passa a ser por bioma e por altura, não por disco
  fixo: árvore só onde há floresta e altura 1–6, cacto só no
  deserto, junco só no pântano, gelo só acima de 14, pedra em
  qualquer lugar com altura acima de 9. A contagem de hoje
  (30 gramas, 60 árvores, 30 pedras) vira densidade por
  quilômetro quadrado, para o mapa maior não ficar vazio nem
  lotado.

### 5. Água: mar e lagos de verdade, não discos de cor

- O mar é uma malha de água ao nível y = 0 (um plano
  semitransparente azul, sem colisão de chão), ao redor do
  continente. É a borda do planeta: o jogador não atravessa
  a nado na Fase 1 — a água é barreira, como uma parede
  invisível na linha da praia. Nadar fica para depois, se o
  Jeferson quiser.
- Lagos são discos de água no interior, com raio 4 a 8 m,
  gerados onde a umidade é alta e a altura é 0 a 1. Cada lago
  vira um ponto de pesca: reutiliza `scripts/fishing_spot.gd`
  e `scripts/fishing_system.gd` sem mudar — só a posição
  deixa de ser fixa (14, 12) e passa a ser a margem do lago
  gerado. O Pântano Nebuloso continua sendo o ponto avançado
  de pesca, agora como região de pântano gerada, não como
  disco fixo em (−100, 75).
- O pântano em si continua sendo água parada rasa: o jogador
  anda dentro dele (altura 0 a 1, lento se quiser), mas não
  é mar profundo.

### 6. Cidades e POIs: tipo fixo, lugar por regra

Ordem de geração (não trocar): terreno → biomas → água →
cidades → santuários e entradas de masmorra → nós de coleta
→ mobs → pesca. Um POI nunca é colocado antes de o terreno
dele existir.

Regras de colocação (iguais para todas as cidades, só mudam
os números):

| Regra | Valor proposto |
|---|---|
| Terreno plano no local | altura varia menos de 1,5 m num raio de 20 m |
| Fora da água | altura do centro acima de 1,5 m |
| Fora de montanha | altura do centro abaixo de 9 m |
| Distância mínima entre cidades | 300 m (mapa 1024 m) / 500 m (mapa 2048 m) |
| Cidade inicial perto da água | centro a no máximo 80 m de mar ou lago |
| Cidade inicial no bioma certo | campo, nv 1–4, a no máximo 150 m do spawn |
| Sem sobreposição com santuário/masmorra | 100 m de distância mínima entre POIs grandes |

- Se nenhum ponto passar nas regras, relaxar em 2 passos,
  nesta ordem: primeiro baixar a distância mínima entre
  cidades para 200 m, depois aceitar altura com variação de
  até 2,5 m. Se ainda não houver ponto, usar o fallback
  fixo: a cidade inicial nasce no spawn, em terreno
  aplainado à força (altura fixada em 2 m num raio de 20 m).
  O gerador nunca falha sem cidade inicial.
- Depois de colocado, o lugar é registrado com centro e raio
  reais, e vira dado: o resto do jogo lê a cidade como lê
  uma área hoje. A seed garante que, na próxima abertura, a
  cidade nasce no mesmo lugar.

### 7. Cidades: modelo de dados (novo `data/cidades.json`)

Estender `areas.json` não basta: cidade tem prefeitura,
povo e serviços, área só tem bioma e nível. Proposta:

```json
{
  "cidades": [
    {
      "id": "cidade_vale",
      "nome": "Vale do Início",
      "tipo": "capital_inicial",
      "raca_povo": "humanos",
      "nivel_min": 1,
      "nivel_max": 4,
      "raio": 28.0,
      "centro": null,
      "prefeitura": true,
      "servicos": ["mercado", "treinador_profissao", "estabulo"],
      "descricao": "Cidade inicial, no campo, perto da água."
    }
  ]
}
```

- `centro: null` no arquivo significa "o gerador escolhe".
  Depois de gerado, o centro real é salvo no save do planeta,
  não no JSON.
- `tipo` é fixo por cidade: `capital_inicial`,
  `vila_floresta`, `posto_deserto`, `vila_pantano`,
  `fortaleza_montanha`. O tipo define o visual (casas de
  madeira, pedra, gelo), o povo e os serviços — nunca é
  sorteado.
- `raca_povo` usa as 9 raças de `data/racas.json`. Exemplos
  de partida (sugestão, não cânone): Cidade A, a inicial,
  é humana, em Campos do Vale, com prefeitura, mercado e
  treinador de profissão; uma vila élfica na floresta, com
  treinador de coleta de ervas; um posto orc no deserto, com
  mercado de armas; uma fortaleza anã na montanha, com forja.
- A prefeitura é um nó no mundo, como `farm_node.gd`:
  `StaticBody3D`, rótulo "Prefeitura — E: entrar", e
  interação com E. Na Fase 1, entrar pode ser só um painel
  com o nome da cidade, o povo e os serviços — a cidade
  interior (casas andáveis) fica para depois, se o Jeferson
  quiser. O importante agora é a cidade **existir no mapa**,
  com lugar, povo e função.
- Serviços na Fase 1: mercado (comprar/vender o que já
  existe em `itens.json`), treinador de profissão (mostra
  as profissões da raça daquele povo) e estábulo (gancho
  para a montaria, sem construir a montaria agora).

### 8. Determinismo e save: o que é gerado e o que é salvo

| Dado | Gerado da seed (não salvo) | Salvo |
|---|---|---|
| Altura e bioma de cada ponto | sim, por `altura(x, z)` | não |
| Centro e raio das áreas | sim | não (recalculado) |
| Centro e raio das cidades | sim | sim, em `planeta["cidades"]`, para o painel não depender de regenerar tudo |
| Posição de santuário/masmorra | sim | sim, id + posição |
| Nós de coleta e mobs | sim, por regra de bioma | não a posição; sim o estado (`mobs_respawn`, recargas) |
| Pontos de pesca | sim, na margem dos lagos | não a posição; sim a recarga |
| Posição do jogador, inventário, XP, devoção | não | sim, como hoje |

- A seed e o tamanho ficam em `personagem["planeta"]`.
  Tudo o resto do save continua igual (`save_system.gd`,
  `user://personagem.json`, versão 2 após a migração).
- Se dois jogadores tiverem a mesma seed e o mesmo tamanho,
  têm o mesmo planeta. Isso já prepara a Fase 2: o planeta
  pode ser compartilhado por até 9 deuses, porque o dado do
  planeta é separado do dado do personagem.

### 9. Performance: gerar uma vez, sem streaming na Fase 1

- Gerar o terreno e os POIs uma vez em `_ready()`, como
  hoje, e não por frame. O custo é na abertura da cena,
  não durante o jogo.
- Manter o estilo low-poly: um material por bioma, sem
  textura, com `Cfg.criar_material()` como hoje. A cor do
  terreno vem do bioma do vértice, não de uma textura.
- Limite da Fase 1: um planeta, sem streaming (não gerar
  e descarregar pedaços perto do jogador). Por isso o teto
  é 2048 m na opção A e 1024 m na opção B. Acima disso, o
  próximo passo é dividir o terreno em blocos e só mostrar
  os blocos perto do jogador — isso é trabalho separado,
  não entra neste desenho.
- Decoração e mobs só são criados dentro do raio do planeta
  e com densidade por área, não com contagem fixa. A
  contagem de hoje (60 árvores em 320 m) viraria ~600
  árvores em 1024 m se fosse só escalar — por isso a
  densidade precisa ser por bioma, com limite de distância
  da câmera para os props menores.

### 10. Compatibilidade: o que quebra e o que fica

O que **muda** (e precisa mudar junto, ou o jogo quebra):

- `main.gd`, `_criar_terreno()`: de `PlaneMesh` plano para
  malha em grade com altura + `HeightMapShape3D`. O resto
  da função (camada do chão, `StaticBody3D`) fica igual.
- `main.gd`, `_criar_areas()`: de discos fixos de
  `areas.json` para regiões encontradas pelo gerador. O
  formato da área (`id`, `nome`, `centro`, `raio`, `cor`,
  `nivel_min`, `nivel_max`, `tipo`) fica igual.
- `main.gd`, `_criar_decoracao()` e `_criar_props_area()`:
  de seed fixa 12345 e contagem fixa para densidade por
  bioma e seed do planeta.
- `main.gd`, `_criar_nos_farm()`, `_criar_mobs()` e
  `_criar_pontos_pesca()`: de círculo fixo ao redor do
  spawn e coordenadas fixas para colocação por regra de
  bioma (nó de mineração só em montanha/rocha, erva só em
  floresta/campo, pesca só na margem de lago/mar, mob só
  na área do nível dele).
- `scripts/player.gd`: destino do clique com y do raycast,
  spawn e `_restaurar_posicao()` com `altura(x, z)`,
  queda com `altura(x, z) − 20`. Nada de pulo ou nado
  neste desenho.
- `scripts/camera_rig.gd`: nada muda na Fase 1, exceto
  um nível de zoom novo mais afastado (ex.: 70 m) para
  ver a cidade e o bioma ao redor — opcional, e só se o
  Jeferson quiser. O zoom de gerenciamento da Fase 2 é
  outro sistema, não entra aqui.
- `data/game_config.gd`: `TAMANHO_TERRENO` passa a ser o
  tamanho do planeta (1024 ou 2048), e entram
  `PLANETA_SEED_PADRAO`, `NIVEL_MAR` e
  `ALTURA_MAXIMA_MONTANHA`. `POSICAO_INICIAL` deixa de ser
  fixa e passa a ser o centro da cidade inicial.

O que **fica igual**:

- `areas.json`: os 5 tipos, níveis e cores.
- `mobs.json`: os 9 mobs, níveis, vida, dano e respawn —
  só os spawns deixam de ser fixos.
- `profissoes.json` e o minigame de coleta: as profissões
  continuam as mesmas; só o lugar do nó muda.
- Pesca, combate e masmorra (`Combat.tscn`,
  `Dungeon.tscn`): não mudam; a pesca só ganha lagos
  gerados como ponto.
- `save_system.gd`: o mesmo arquivo e o mesmo formato,
  só com o campo novo `planeta` e a versão 2.

### 11. Ganchos para a Fase 2 e a Fase 3 (só o dado, não o sistema)

- Planeta como dado, para a Fase 2 reutilizar o gerador:

```json
{
  "id": "planeta_vale",
  "seed": 20261204,
  "tamanho": 1024.0,
  "deuses": [],
  "npcs_gerentes": [],
  "cidades": []
}
```

- `deuses`: até 9 ids de jogadores que ascenderam. Na
  Fase 1, a lista fica vazia — ninguém ascendeu ainda.
- `npcs_gerentes`: na Fase 2, cada cidade tem NPCs que
  coletam e produzem. Na Fase 1, a lista fica vazia; o
  dado já existe para não precisar mudar o save depois.
- Galáxia/universo como dado, para a Fase 3:

```json
{
  "id": "galaxia_1",
  "planetas": ["planeta_vale"],
  "deuses_supremos": []
}
```

- `deuses_supremos`: até 3 ids. Na Fase 1, vazio.
- Nada disso é construído agora: não há tela de deus,
  gerenciamento de NPC, criação/destruição de planeta,
  buraco negro ou visão de galáxia neste desenho. O
  desenho só garante que, quando esses sistemas chegarem,
  o planeta já é um dado com seed, tamanho, cidades e
  deuses — e o gerador já sabe criar outro planeta com
  outra seed.

### 12. Destruição e reconstrução por um supremo (Fase 3, regra do Jeferson)

- Só um deus supremo (máx. 3) pode destruir um planeta.
  Destruir é: descartar a seed antiga, sortear uma seed
  nova aleatória e gerar o planeta de novo, do zero, com
  a mesma ordem de geração (terreno → biomas → água →
  cidades → santuários → masmorras → nós → mobs → pesca).
  Os tipos de cidade continuam fixos, mas os lugares
  mudam, porque a seed mudou.
- Penalidade para os jogadores que estavam no planeta
  destruído — regra do Jeferson, 2026-12-04: perdem
  poucas coisas, quase nada. Perdem os itens de
  raridade Comum e Normal do inventário, e perdem 30%
  do Gold e 30% das coletas (materiais coletados).
  Mantêm: itens Raro, Superior, Lendário, Supremo e
  Único, equipamentos, nível, XP, habilidades, devoção
  e o resto do inventário. O personagem renasce na
  cidade inicial do planeta reconstruído, com a seed
  nova já salva em `personagem["planeta"]`.
- O que é apagado com o planeta: posições de cidades,
  santuários, masmorras, nós e mobs (tudo é gerado de
  novo), e o estado de respawn/recarga daquele planeta.
  O que não é apagado: o personagem em si, seu nível e
  seus itens raros, como acima.
- Nada disso é construído agora: é um gancho da Fase 3,
  só o gerador precisa suportar `destruir_planeta()` /
  `reconstruir_planeta(nova_seed)` quando essa fase chegar.

## Arquivos previstos (espelho da pesca, só após a escolha)

- `scripts/planet_generator.gd` (RefCounted, funções `static`,
  como `profession_system.gd`): `altura(x, z)`,
  `bioma(x, z)`, `gerar_planeta(seed, tamanho)`,
  `encontrar_regioes()`, `colocar_cidade()`. É o coração
  do sistema; `main.gd` só pergunta a ele.
- `scripts/terrain_generator.gd` (ou dentro do gerador, a
  decidir na construção): malha em grade + `HeightMapShape3D`
  + cores por bioma.
- `scripts/city.gd` (nó no mundo, como `farm_node.gd` /
  `fishing_spot.gd`): visual da cidade, prefeitura, rótulo,
  interação com E.
- `data/cidades.json` (novo): tipos de cidade, povo, serviços,
  como na seção 7. `areas.json` continua para os biomas.
- `data/planetas.json` (novo, pequeno): o planeta inicial
  (`planeta_vale`, seed, tamanho) e a lista vazia da galáxia.
- Integração em `main.gd` + `data/game_config.gd`
  (`_criar_terreno`, `_criar_areas`, `_criar_decoracao`,
  `_criar_nos_farm`, `_criar_mobs`, `_criar_pontos_pesca`,
  `player.gd` nos 3 pontos da seção 10) — nada disso foi
  criado nem enviado ainda.

## Escolha — responder só A, B ou C

- **A — Planeta grande de uma vez:** 2048 m, todos os
  biomas, 3 cidades (inicial em Campos do Vale + vila na
  floresta + posto no deserto). A visão completa. Maior
  trabalho, terreno em grade 512 × 512, precisa de
  montaria ou viagem rápida para não ficar cansativo.
- **B — Começar médio (recomendado):** 1024 m, os mesmos
  5 biomas, 1 cidade inicial em Campos do Vale (0, 0,
  nv 1–4), com prefeitura, mercado e treinador de
  profissão. Mesmo ritmo da pesca (Lago do Vale + Pântano
  depois). Testa rápido, expande depois para 2048 m e
  mais cidades sem trocar o gerador.
- **C — Só o gerador de terreno + biomas, sem cidades
  ainda:** terreno com altura, mar, lagos e biomas, mas
  sem cidade, prefeitura ou `cidades.json`. O mapa fica
  procedural primeiro, os POIs vêm depois.

A primeira cidade pode ficar em Campos do Vale (0, 0,
nv 1–4) como cidade inicial — é o que a opção B já faz.
Se o Jeferson preferir, ela pode nascer em outro bioma
de nível baixo, mas não em montanha nem no deserto.

## Correção 2026-12-04 — mar sem fim (teste do Jeferson no Godot 4.7.2)

- **O que o Jeferson viu:** o jogo abria, mas o personagem
  parecia voar num mar sem fim, sem montanhas nem vales.
- **Causa, com conta:** a altura era
  `continente × 7 + detalhe × 2 + 1,5`, com o ruído FBM
  concentrado perto de 0 — a base típica era ~1,5 ± 2,5 m,
  então ~27% do interior já nascia abaixo do mar; e a queda
  para o mar começava a 30% do raio, ou seja, tudo fora de
  307 m (64% da área do mapa) afundava. Simulação em Python
  da fórmula antiga (ruído de valor aproximando o
  `FastNoiseLite`, em `/tmp/sim_mapa2.py`): mar 57% do mapa
  (seed 20261204) e 53% (seed 12345, migração), montanha 0%,
  altura máxima 4–5 m. A cidade ainda podia nascer no mar:
  ponto abaixo do mar só perdia 30 pontos e podia vencer se
  tudo ao redor fosse mar — aí só restava o platô de 20 m
  no meio do mar.
- **Correção em `planet_generator.gd`, `altura()`:** base
  `continente × 9 + detalhe × 2,5 + 4,5`; frequência
  continental 0,0015 → 0,0025 (mais relevo visível);
  montanha corte 0,45 → 0,30 e ×22 → ×20 (frequência
  0,002 → 0,0025); queda para o mar só a partir de 42% do
  raio (430 m), com largura 8% do tamanho e profundidade 12 m
  (antes 30% / 20% / 14 m). As faixas de altura não mudaram
  (mar < 0, campo 1–4, colina 4–9, montanha 9–16).
- **Simulação da fórmula nova, mesmas seeds:** mar 32%
  (20261204) e 30% (12345) do mapa todo — quase todo no
  anel da borda — e 0% de mar no interior (raio < 400 m);
  montanha 1,8% / 8,1%; altura máxima 11 m / 13 m; altura
  média da terra 4,4 m / 5,4 m; cidade em campo com altura
  8 m / 5 m; lago mais baixo seco a 2 m / 4 m de altura.
  Atenção: a simulação usa ruído de valor, não o simplex
  do Godot — os números reais no Godot podem variar um
  pouco, mas a direção é a mesma.
- **Cidade, `colocar_cidade()`:** ponto com altura < 1,0
  agora é rejeitado de vez; se nenhum ponto passar, o
  fallback é o ponto mais alto num raio de 200 m.
- **Colisão, `terrain_generator.gd`:** a escala da colisão
  era `tamanho / (DIVISOES + 1)` = 3,984, encolhendo a
  colisão ~2 m nas bordas em relação à malha; corrigido
  para `tamanho / DIVISOES` = 4,0 — a grade tem 257 pontos,
  então o vão é (257 − 1) × 4 = 1024 m, e a colisão
  centrada na origem cobre −512..512, igual à malha. A
  ordem dos dados (`z` por linha, `x` mais rápido) foi
  conferida na documentação do Godot 4 e já estava certa;
  nenhum bug de ordem foi encontrado. A escala não-uniforme
  (Y = 1) é suportada porque o projeto usa Jolt Physics.
- **"Voando":** além do mar, o `floor_snap` padrão do
  jogador (0,1 m) soltava ele do chão a cada descida de
  1 m; `player.gd` agora usa `floor_snap_length = 0,5`.
- **Cor:** `Color("6aa84f")` sem `#` é válido no Godot
  (o construtor aceita código HTML com ou sem `#`), mas
  o código novo passou a usar `Color.html()` explícito
  em `planet_generator.gd` e `terrain_generator.gd`.
- **Re-teste:** extrair o zip corrigido por cima da pasta
  do projeto e rodar. O esperado agora: nascer na praça
  da cidade em terra verde, ver colinas e montanhas ao
  redor, e o mar só na borda do mapa.

## Perguntas em aberto (curtas)

1. Tamanho exato do planeta na primeira versão: 1024 m
   (opção B) ou 2048 m (opção A)?
2. Quantas cidades por planeta na primeira versão: 1, 3
   ou mais?
3. Altura do terreno: malha com altura contínua
   (`HeightMapShape3D`) ou degraus low-poly de 1 m?
   O desenho propõe degraus de 1 m para manter o visual,
   mas a malha contínua é mais suave para andar.
4. O mar é barreira (não dá para atravessar a nado na
   Fase 1) ou o jogador pode entrar na água rasa do
   pântano e da praia?
5. A cidade inicial tem interior andável (entrar na
   prefeitura e nas casas) já na Fase 1, ou só o painel
   com nome, povo e serviços?
