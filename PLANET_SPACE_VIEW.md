# Vista do espaço — protótipo da Fase 2

O planeta Vale de Aether visto do espaço, girando com o mouse e com zoom
na roda. Protótipo isolado da Fase 2, criado em 2026-12-04 a pedido do
Jeferson ("quero a visão deste planeta vista do espaço, pode girar e dar
zoom nele"). Não muda nada da Fase 1: `Main.tscn` / `main.gd` não foram
tocados, e nada foi enviado ao GitHub — os arquivos estão só no clone
local, sem commit.

> Não testado rodando no Godot. Não há binário do Godot neste ambiente.
> Os arquivos foram escritos seguindo o código atual do repositório
> (lido em 2026-12-04) e a matemática do mapeamento foi verificada por
> simulação em Python (ver "O que já foi verificado").

## Como rodar

1. Descompactar `planeta-visto-do-espaco.zip` por cima da pasta do projeto.
2. Abrir o projeto no Godot 4.7.
3. Abrir `scenes/PlanetSpaceView.tscn` e apertar **F6** (Run Current Scene).
   Não trocar a cena principal do projeto (`CharacterCreation.tscn`
   continua sendo a cena inicial — o Esc volta para ela).
4. A primeira abertura demora alguns segundos: a textura do planeta é
   gerada na hora, texel por texel, e a tela mostra "Gerando o planeta..."
   antes de aparecer. É normal, não é travamento.

## O que você vê

- **O planeta** (raio 10 m): uma esfera com a textura gerada do MESMO
  gerador da Fase 1 (`planet_generator.gd`, seed 20261204, mapa de
  1024 m). Verde é campo, verde escuro é floresta, amarelo é deserto,
  verde-acinzentado é pântano, branco é montanha/neve, azul é mar.
  As calotas polares são brancas (neve).
- **Lado do dia e lado da noite**: o sol é uma luz direcional fixa, então
  um lado do planeta fica iluminado e o outro escuro. Quando você gira
  o planeta, a luz não gira junto — é o planeta que gira debaixo do sol.
- **Atmosfera**: um brilho azul ao redor do planeta (esfera transparente
  um pouco maior que ele).
- **Estrelas**: 700 pontinhos brancos ao redor de tudo, sempre iguais
  (seed fixa).
- **Marcadores**: um ponto amarelo com o nome "Vale do Início" na cidade
  inicial, e pontos azuis claros com o nome nos lagos (Lago do Vale e
  Pântano Nebuloso). Eles usam a mesma fórmula da textura, então caem
  no continente certo, no lugar certo.

## Controles

| Ação | O que faz |
|---|---|
| Arrastar com o botão esquerdo (ou o dedo, no celular) | Gira o PLANETA (a luz fica parada) |
| Roda do mouse para cima / para baixo | Zoom (15 m a 60 m, suave, como o zoom da Fase 1) |
| Botões "Zoom −" / "Zoom +" (canto inferior direito) | Zoom, para quem está sem roda do mouse |
| Arrastar com o botão direito | Orbita a CÂMERA ao redor do planeta |
| R ou botão "Recentrar (R)" | Volta a vista inicial (planeta de frente, zoom 30 m) |
| Esc ou botão "Voltar (Esc)" | Volta para a criação de personagem |

## O gancho da Fase 2 (só o gancho, não o sistema)

Quando o zoom passa de 18 m, aparece no topo da tela:

> "Zoom de gerenciamento — aqui entra a vista da Fase 2: NPCs, cidades e coleta no planeta"

É só um aviso por enquanto. A vista de gerenciamento de verdade (chegar
perto, gerenciar NPCs, coletar, produzir, criar/destruir mundos) NÃO foi
construída aqui — este protótipo é só girar e dar zoom no planeta. O
próximo passo, quando o Jeferson quiser, é trocar esse aviso pela
transição para a vista de gerenciamento.

## Arquivos novos

| Arquivo | O que faz |
|---|---|
| `scenes/PlanetSpaceView.tscn` | Cena do protótipo (raiz Node3D + script), no mesmo formato mínimo de `Main.tscn` |
| `scripts/planet_space_view.gd` | Toda a lógica do protótipo (ver abaixo) |
| `PLANET_SPACE_VIEW.md` | Este guia |

Nenhum arquivo existente foi alterado.

## Como o planeta é desenhado (mapeamento)

A textura é equiretangular, 512×256 texels:

- Cada texel tem uma longitude (-180°..180°) e uma latitude (-90°..90°).
- Longitude/latitude viram um ponto (x, z) do mapa plano da Fase 1:
  `x = longitude / 180 × 512`, `z = -latitude / 90 × 512`.
- Nesse ponto, o script pergunta ao gerador `bioma(x, z)` e `altura(x, z)`
  e pinta o texel com `cor_bioma()` — as mesmas cores do terreno da Fase 1.
- O marcador da cidade e dos lagos usa a função inversa, `_plano_para_esfera()`:
  o ponto (x, z) do mapa vira um ponto na esfera, pela mesma fórmula que
  gera os vértices da esfera. Por isso o marcador nunca cai no continente
  errado.

### Por que a esfera é gerada por código (e não um SphereMesh)

O pedido era usar um `SphereMesh`, mas o SphereMesh do Godot não documenta
a orientação do UV dele — e se a orientação que eu assumisse estivesse 90°
errada, o marcador da Vale do Início cairia em outro continente, um erro
que só apareceria no teste do Jeferson. Para não arriscar, a esfera é uma
`ArrayMesh` gerada no script (grade 64×32, normais para fora, UV
equiretangular), com a MESMA fórmula usada pelos marcadores. O visual é
idêntico a um SphereMesh de 64×32, e a matemática foi verificada (abaixo).
Um `SphereMesh` continua sendo usado no protótipo, mas só onde a
orientação do UV não importa: a atmosfera e os pontinhos das estrelas.

### A costura (seam)

O mapa plano da Fase 1 não é uma esfera: a borda esquerda (x = -512) e a
borda direita (x = +512) têm ruídos diferentes, então a textura tem uma
linha de costura na longitude ±180°. Duas medidas:

1. A costura fica ATRÁS no início (longitude ±180 aponta para -Z, longe
   da câmera; o centro do mapa, longitude 0, fica de frente).
2. Nos últimos 10° de cada lado, a cor é misturada com a cor da borda
   oposta, para a linha não ser um corte seco.

Os polos também distorcem (todas as longitudes se encontram num ponto),
e por isso as latitudes acima de 78° viram neve — a distorção fica
escondida debaixo da calota polar.

## O que já foi verificado sem o Godot

- Matemática do mapeamento simulada em Python (`/tmp/check_space_view.py`,
  4 testes, todos passaram): o marcador e o texel da textura batem no
  mesmo ponto da esfera; o centro do mapa fica de frente para a câmera
  (+Z), a costura fica atrás (-Z), o polo norte fica para cima; a
  orientação dos triângulos (face para fora) foi conferida em 4 pontos
  da esfera; a textura cobre x/z de -512 a +512 exatamente uma vez.
- Script com parênteses/colchetes/chaves balanceados, indentação só com
  tab (como o resto do projeto), e sem o padrão `var x := colecao[i]`
  que quebrou o Godot 4.7 no mapa procedural (o erro de "Cannot infer
  the type" da linha 279 — aqui os tipos são explícitos onde o valor
  vem de um `Array` sem tipo).
- Cena no mesmo formato de `Main.tscn` (2 passos de carga, 1 recurso
  externo, raiz Node3D com o script). Nenhum arquivo da Fase 1 alterado
  (`git status` só mostra os dois arquivos novos deste protótipo além
  das mudanças do mapa, que já estavam lá antes).

## Limites conhecidos

1. **Demora a abrir**: a textura tem 131.072 texels e cada um chama o
   ruído várias vezes (altura + bioma + umidade). Na primeira abertura
   pode levar alguns segundos. Se ficar lento demais, baixar
   `TEXTURA_LARGURA` / `TEXTURA_ALTURA` em `planet_space_view.gd`
   (256×128 é ~4× mais rápido e ainda fica aceitável de longe).
2. **O planeta não é o terreno 3D da Fase 1**: a textura mostra os
   biomas e as cores, mas não o relevo em 3D — as montanhas não sobem
   na esfera, só aparecem brancas. O relevo 3D do planeta, se o
   Jeferson quiser, é outro passo (deslocar os vértices da esfera com
   `altura()`, o que deixaria a esfera menos lisa).
3. **Só um planeta**: o protótipo mostra o Vale de Aether (seed
   20261204). A Fase 3 (vários planetas, galáxia, deuses supremos) não
   entra aqui — mas a mesma cena pode gerar outro planeta trocando a
   seed em `game_config.gd`.
4. **Sem gerenciamento ainda**: o aviso de "Zoom de gerenciamento" é só
   texto. Não há NPCs, cidades clicáveis, produção nem criação/
   destruição de planeta neste protótipo.
5. **A costura ainda pode aparecer**: se girar o planeta até a costura
   ficar de frente, dá para ver uma leve mudança de cor no meridiano
   de trás. A mistura de 10° suaviza, não some com ela — sumir de vez
   exigiria um ruído esférico (3D) em vez do ruído plano da Fase 1.

## Valores para ajustar

| O que muda | Onde | Valor atual |
|---|---|---|
| Raio do planeta | `planet_space_view.gd`, `RAIO_PLANETA` | 10,0 m |
| Tamanho da textura | `planet_space_view.gd`, `TEXTURA_LARGURA` / `TEXTURA_ALTURA` | 512×256 |
| Segmentos da esfera | `planet_space_view.gd`, `SEGMENTOS` / `ANEIS` | 64 / 32 |
| Zoom mínimo / máximo | `planet_space_view.gd`, `DISTANCIA_MIN` / `DISTANCIA_MAX` | 15 m / 60 m |
| Zoom inicial | `planet_space_view.gd`, `DISTANCIA_INICIAL` | 30 m |
| Limite do gancho de gerenciamento | `planet_space_view.gd`, `LIMITE_GERENCIAMENTO` | 18 m |
| Velocidade do giro | `planet_space_view.gd`, `SENSIBILIDADE_GIRO` | 0,006 |
| Seed do planeta | `data/game_config.gd`, `PLANETA_SEED_PADRAO` | 20261204 |
