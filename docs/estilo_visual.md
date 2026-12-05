# Estilo visual — Marco 18

Este documento fixa a identidade visual do projeto a partir do Marco 18:
paleta oficial, cel-shading, contorno e orçamento de polígonos. A regra é
simples: **todo visual novo nasce de `scripts/visual_style.gd` e/ou de
`Cfg.criar_material`**, para o jogo inteiro parecer uma coisa só.

## 1. Paleta oficial

As cores vivem em `scripts/visual_style.gd` (`Estilo.PALETA`). Use
`Estilo.cor("chave")` em vez de escrever hex solto pelo código.

### Terreno e natureza

| Chave | Hex | Uso |
| --- | --- | --- |
| `grama` | `#5a9e4b` | Grama baixa, campos e clareiras |
| `grama_escura` | `#3f7a38` | Manchas de grama, encostas |
| `terra` | `#8a6a44` | Estradas, canteiros, terra batida |
| `areia` | `#d9c9a0` | Praias, bordas de lago, deserto |
| `pedra` | `#8d8d95` | Rochas, muros, construções neutras |
| `pedra_escura` | `#5f5f68` | Fundações, sombras de pedra |
| `neve` | `#eef3f7` | Picos altos |
| `tronco` | `#7a4e2d` | Troncos e madeira |
| `folha` | `#2f6b3a` | Copas e vegetação densa |
| `agua` | `rgba(61, 143, 209, 0.78)` | Mar, lagos e rios |
| `agua_profunda` | `rgba(31, 89, 158, 0.92)` | Água funda, poços |

### Personagens e interface

| Chave | Hex | Uso |
| --- | --- | --- |
| `jogador` | `#3b6fd4` | Túnica/torso do jogador |
| `jogador_calca` | `#2c4f9e` | Calça e braços do jogador |
| `jogador_pele` | `#e8c39e` | Pele padrão do jogador |
| `cabelo` | `#3a2a20` | Cabelo padrão |
| `destaque` | `#ffd23f` | Marcadores, foco, "nariz" de direção |
| `npc_base` | `#6b5a45` | Disco sob os NPCs |
| `contorno` | `#121018` | Cor padrão do contorno |
| `vazio` | `#d94a4a` | Alertas e estados vazios |

### Cores por raça

`raca_humanos`, `raca_orcs`, `raca_elfos`, `raca_druidas`, `raca_magos`,
`raca_anoes`, `raca_sereias`, `raca_fadas`, `raca_povo_lagarto`.
Use `Estilo.cor_raca(raca_id)`; se a raça não existir, o fallback é
`#b8a88a`.

## 2. Cel-shading

- Shader: `shaders/cel_shading.gdshader`.
- A luz é quantizada em **4 bandas** (`bandas = 4`) com uma suavização
  curta (`suavidade = 0.15`), para o resultado não ficar serrilhado.
- `ALBEDO` é a cor chapada; não há textura.
- `ROUGHNESS = 1.0` e `SPECULAR = 0.0`: o brilho vem do rim light, não de
  reflexo especular.
- O rim light (`forca_rim = 0.18`, cor quente) separa o personagem do
  cenário.
- Materiais brilhantes (cristais, tochas, magia) usam
  `Cfg.criar_material_brilhante(cor, forca)`, que liga `brilho` e
  `forca_brilho` no mesmo shader.

## 3. Contorno

- Shader: `shaders/cel_outline.gdshader`, aplicado como `next_pass` de
  todo material cel.
- Técnica **inverted hull**: o modelo é desenhado de novo, crescido pelo
  normal (`VERTEX += NORMAL * largura`) e com `cull_front`.
- `unshaded` e `shadows_disabled`: o contorno é uma silhueta escura, sem
  receber luz nem projetar sombra.
- Largura padrão: `0.018` unidades de modelo. Modelos muito pequenos
  podem reduzir; modelos gigantes (chefes) podem aumentar, mas nunca
  abaixo de `0.01` para não sumir com a câmera afastada.

## 4. Água

- Shader: `shaders/agua.gdshader`.
- Transparente (`blend_mix`), com ondulação leve no vértice e rim suave.
- **Não recebe contorno**: o `next_pass` do cel-shading deixaria a
  superfície suja e marcaria a borda do plano do mar.
- Use `Cfg.criar_material_agua(cor)`. Nunca volte a usar
  `StandardMaterial3D` + `transparency` para água.

## 5. Modelos low-poly

### Orçamento de polígonos

| Elemento | Limite aproximado | Observação |
| --- | --- | --- |
| Jogador / NPC | 300–600 triângulos | Peças separadas (torso, cabeça, braços, pernas) |
| Mob comum | 250–700 triângulos | Fera, inseto, humanoide |
| Chefe / golem | 600–1.200 triângulos | Pode usar mais blocos |
| Árvore | 80–200 triângulos | Tronco + 2–3 cones/copas |
| Rocha / prop | 20–120 triângulos | Caixas e esferas de 6–8 lados |
| Construção | 100–500 triângulos | Blocos e telhados |

Regras práticas:

- Esferas: `radial_segments` entre 6 e 8, `rings` entre 3 e 4.
- Cilindros: 5 a 8 lados.
- Prefira caixas e cilindros a cápsulas; **não use `CapsuleMesh` em
  visual**. A cápsula continua válida apenas como forma de colisão do
  jogador.
- Cada peça é uma `MeshInstance3D` separada, o que permite animar ou
  trocar a cor sem refazer o modelo.

### Helpers

`scripts/visual_style.gd` oferece:

```gdscript
Estilo.caixa(pai, tamanho, cor, posicao, giro)
Estilo.esfera(pai, raio, cor, posicao, segmentos, aneis)
Estilo.cilindro(pai, raio, altura, cor, posicao, giro, lados)
Estilo.cone(pai, raio, altura, cor, posicao, giro, lados)
```

Todos devolvem a `MeshInstance3D` criada e já aplicam o material
cel-shading com contorno.

## 6. Regras de integração

1. Cena nova? Use `Cfg.criar_material(cor)` em cada `material_override`.
   Não crie `StandardMaterial3D` para objetos do mundo.
2. Água? Use `Cfg.criar_material_agua(cor)`.
3. Objeto que brilha? Use `Cfg.criar_material_brilhante(cor, forca)`.
4. Cores? Use `Estilo.cor("chave")` ou `Estilo.cor_raca(id)`.
5. O shader não tem textura: a leitura vem da silhueta, das bandas de luz
   e do contorno. Modele formas legíveis a 16–70 m de câmera.
6. O contorno é compartilhado pelo cache de materiais. Se um objeto
   precisar de contorno mais grosso, crie um `ShaderMaterial` próprio em
   vez de alterar o material cacheado.

## 7. Verificação

O teste `tests/teste_marco18_estilo.gd` cobre:

- chaves obrigatórias da paleta e fallback de raça;
- `ShaderMaterial` com `next_pass` de contorno (`cull_front` + normal);
- cache de materiais por cor;
- água transparente e sem contorno;
- material brilhante sem contaminar o cache;
- jogador, NPC e mobs sem `CapsuleMesh` visual;
- colisão do jogador mantida como `CapsuleShape3D`.
