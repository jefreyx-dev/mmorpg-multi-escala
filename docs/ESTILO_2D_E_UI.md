# Estilo 2D e UI — cel-shading + low-poly

**Projeto:** MMORPG multi-escala
**Data:** 06/12/2026
**Papel:** agente de interface / arte 2D
**Relação com o plano:** complementa `docs/PLANO_PERSONAGENS_E_RIG.md` e `docs/estilo_visual.md` sem substituir o contrato 3D. O objetivo é a camada 2D/UI (ícones, retratos, HUD e estudos de mapa) falar a mesma língua do personagem 3D.

---

## 0. Resumo

A referência visual é um estudo de formas low-poly com cel-shading: facetas grandes, cores saturadas, uma mancha de brilho creme e contorno escuro. O jogo mantém essa gramática nos **personagens e na UI**, mas o **mapa** desce a temperatura: verdes fechados, névoa fria, pedra cinza-azulada e janelas quentes como único ponto quente. O personagem claro é a maior massa clara do quadro e precisa se ler no escuro.

Arte produzida nesta primeira entrega:

- 8 ícones de categoria do inventário (Marco 30), em SVG procedural;
- 4 retratos de raça (humano, elfo, orc, anão) como alvo de direção;
- 1 estudo de mapa noturno com herói claro;
- 1 prancha de estilo consolidada.

Tudo é gerado por scripts em `tools/arte/`, sem dependência de banco de imagens externo.

---

## 1. DNA da referência

### 1.1 Receita de material

1. **Silhueta fechada e simples.** A forma é lida antes do detalhe. Em ícone de 52–64 px, o detalhe fino desaparece.
2. **2 a 4 facetas chapadas.** A luz quebra em chapas duras. Não há gradiente dentro da faceta, nem airbrush, nem ruído.
3. **Uma banda de luz, uma de meio-tom e uma de sombra.** A sombra é fria (ameixa/navy); a luz é creme.
4. **Um brilho creme grande e assimétrico** no canto superior esquerdo. É a assinatura da referência.
5. **Contorno ameixa `#1A1020`**, nunca preto puro. O contorno separa o objeto do fundo escuro da UI.
6. **Rim light opcional e discreto**: frio no personagem (`#CFE2F2`), quente apenas perto de janelas/tochas (`#FFB35C`).

### 1.2 Paleta de personagem/UI

**Fonte de cor de raça:** `scripts/personagem_estilo.gd` (`PersonagemEstilo.PALETA`) e `docs/ESTILO_PERSONAGENS.md`. A paleta abaixo é a camada de UI, ícones e efeitos; ela não substitui a paleta oficial de raça do pipeline 3D.

| Chave | Hex | Uso |
| --- | --- | --- |
| coral | `#FF5A5F` | destaque quente, dano, urgência |
| magenta | `#FF2E88` | magia, raridade alta, efeitos |
| violeta | `#B06BFF` | acessórios, arcano |
| periwinkle | `#7FA8FF` | armas, foco frio |
| ciano | `#4FE6DF` | achados raros, água, gelo |
| turquesa | `#2FBFA0` | natureza mágica, cura |
| lima | `#9BD94A` | veneno, buffs, natureza |
| oliva | `#6B8F3F` | raça povo lagarto, terra |
| pêssego | `#FFB38A` | pele clara, armadura leve |
| manteiga | `#FFE6B8` | brilho creme, highlights |
| ameixa | `#3A1F3D` | sombra fria, contorno interno |
| navy | `#221A2E` | sombra profunda, fundo de UI |

Cores de categoria usadas pelo inventário:

| Categoria | Cor |
| --- | --- |
| arma | `#7FA8FF` |
| armadura | `#FFB066` |
| acessório | `#B06BFF` |
| consumível | `#5FE08A` |
| material | `#E08A4A` |
| ferramenta | `#FF8A5C` |
| achado raro | `#4FE6DF` |
| item/outro | `#D8D2C4` |

### 1.3 Paleta de mapa

| Chave | Hex | Uso |
| --- | --- | --- |
| verde profundo | `#1A2923` | mata fechada, fundo |
| verde médio | `#22342C` | copas, encostas |
| verde musgo | `#2F4436` | clareiras, arbustos |
| pedra escura | `#39434F` | fundação, sombra de muro |
| pedra média | `#4B5664` | paredes |
| pedra clara | `#5B6879` | topo iluminado, beiral |
| telhado | `#20262F` | telhas, torre |
| névoa | `#9FB2BF` | camadas a 8–13% de opacidade |
| janela quente | `#FFB35C` | único ponto quente |
| janela clara | `#FFD89A` | núcleo da janela |
| capa do herói | `#F4EAD8` | maior massa clara |
| túnica do herói | `#CFDAE7` | volume claro secundário |
| pele do herói | `#F0CFA8` | rosto e mãos |
| rim frio | `#CFE2F2` | borda iluminada pela lua |

### 1.4 Paleta de UI

| Chave | Hex | Uso |
| --- | --- | --- |
| fundo | `#080B10` | fundo geral |
| painel | `#10161D` | cartões e janelas |
| painel 2 | `#0C1218` | gradiente de painel |
| linha | `#26313E` | bordas e divisores |
| texto | `#E9EEF5` | texto principal |
| texto secundário | `#8D9AAB` | legendas |
| brilho | `#FFE9C4` | destaque de texto e ícone |

---

## 2. Personagens 2D

### 2.1 Retratos

Arquivos: `docs/arte/conceitos/retrato_humano.svg`, `retrato_elfo.svg`, `retrato_orc.svg`, `retrato_anao.svg`.

Regras:

- **Silhueta primeiro:** ombros, cabelo/orelhas e cor de raça resolvem o reconhecimento.
- **Rosto simples:** olhos escuros com um catchlight creme, sobrancelha grossa, nariz em uma faceta e boca em uma chapa.
- **Sombra única:** a sombra do rosto é uma chapa colada na borda direita; nunca divide o rosto no meio.
- **Contraste interno:** pele clara contra cabelo/roupa escura. O fundo do retrato é escuro para o busto acender.
- **Rim light:** frio no lado da luz; quente só se houver janela/tocha na cena.
- **Sem textura:** cabelo, barba e tecido são facetas chapadas, não fios desenhados.

### 2.2 Corpo inteiro / mundo

O corpo 3D continua sendo a fonte de verdade (`docs/PLANO_PERSONAGENS_E_RIG.md`). Para a camada 2D:

- usar a mesma paleta de raça e o mesmo contorno;
- manter a silhueta legível a 16–70 m;
- o herói do mapa usa capa/manto creme, túnica azul-clara e rim frio — é a maior massa clara do quadro;
- armadura/arma 2D seguem a cor da categoria/raridade, sem recolorir o personagem inteiro.

---

## 3. Mapa / ambiente

Arquivo de estudo: `docs/arte/conceitos/mapa_noite_heroi.svg`.

Regras:

1. **Temperatura:** o mapa é frio e dessaturado. Verdes fechados, pedra azulada, névoa cinza-azulada.
2. **Névoa em camadas:** 2–3 elipses horizontais com blur, 8–13% de opacidade, separando primeiro plano, vila e montanhas.
3. **Pedra:** três tons de cinza-azulado por parede; telhados quase pretos. Nada de bege ou madeira clara em área grande.
4. **Janela quente:** `#FFB35C` com núcleo `#FFD89A` e um halo suave. É o único ponto quente; não espalhar tochas, magia laranja ou fogueiras pelo cenário.
5. **Personagem claro:** capa `#F4EAD8`, túnica `#CFDAE7`, pele `#F0CFA8`, rim frio `#CFE2F2`. Se ele sumir, o erro é de contraste, não de saturação do mapa.
6. **Low-poly:** montanhas, copas e telhados são polígonos grandes. A "realidade" vem da composição e da névoa, não de textura.
7. **Cel-shading:** 3 bandas de luz, sombra chapada, contorno escuro. Sem PBR, sem reflexo especular.

---

## 4. Ícones de UI

Arquivos: `assets/ui/icons/icone_<categoria>.svg` (8 categorias).

### 4.1 Construção

- ViewBox 128×128, transparente, pensado para render em 52–64 px.
- Uma silhueta com contorno `#1A1020`.
- 2–4 facetas internas sem contorno.
- Um brilho creme no canto superior esquerdo.
- Um rim quente discreto no lado oposto (opcional).
- Fundo da célula desenhado pelo controle: chapa escura, moldura de raridade, halo da categoria a 10%.

### 4.2 Integração no jogo

`scripts/icone_item.gd`:

- tenta carregar `res://assets/ui/icons/icone_<categoria>.svg` com `Image.load_svg_from_buffer` (escala 2×, 256 px) e cacheia a textura;
- desenha a textura sobre a célula;
- se o arquivo faltar ou falhar, usa o desenho procedural antigo como fallback;
- mantém moldura de raridade, losango e selo de quantidade.

`scripts/icone_item_sistema.gd`:

- cores de categoria atualizadas para a paleta jewel;
- raridades continuam vindo de `equipment_system.gd`.

Teste:

```powershell
& "C:\Program Files\Godot\Godot_v4.7.2-stable_win64.exe" --headless ^
  --path "C:\Users\User\Desktop\mmorpg-multi-escala" ^
  --script res://tests/teste_marco30_inventario_icones.gd
```

Resultado desta entrega: **0 falhas**.

### 4.3 Exportação

O carregamento usa o SVG cru em `res://`. Em build exportado, incluir `assets/ui/icons/*.svg` nos filtros de arquivos não-recurso **ou** trocar para o `.ctex` importado. O fallback procedural garante que o inventário nunca fique sem ícone.

---

## 5. UI / HUD

- Superfícies escuras: `#080B10`, `#10161D`, `#0C1218`.
- Bordas `#26313E`; texto `#E9EEF5`; secundário `#8D9AAB`.
- Nunca usar branco puro em áreas grandes.
- Raridade: moldura + losango; a cor da raridade não recolore o objeto.
- Categoria: cor no halo/fundo e no ícone.
- Alvos de toque: mínimo 44×44 px; ícone de inventário 52×52 px.
- Contraste de texto ≥ 4.5:1 (Marco 36).
- Alto contraste e modo daltônico: forma + cor, nunca só matiz.

---

## 6. Arquivos gerados

```
assets/ui/icons/icone_arma.svg
assets/ui/icons/icone_armadura.svg
assets/ui/icons/icone_acessorio.svg
assets/ui/icons/icone_consumivel.svg
assets/ui/icons/icone_material.svg
assets/ui/icons/icone_ferramenta.svg
assets/ui/icons/icone_achado.svg
assets/ui/icons/icone_outro.svg

docs/arte/conceitos/retrato_humano.svg
docs/arte/conceitos/retrato_elfo.svg
docs/arte/conceitos/retrato_orc.svg
docs/arte/conceitos/retrato_anao.svg
docs/arte/conceitos/mapa_noite_heroi.svg
docs/arte/conceitos/prancha_estilo_2d.html
docs/arte/conceitos/prancha_estilo_2d.jpg

tools/arte/gerar_icones_2d.py
tools/arte/gerar_personagens_2d.py
tools/arte/gerar_mapa_2d.py
```

Para regerar:

```powershell
cd "C:\Users\User\Desktop\mmorpg-multi-escala"
python tools/arte/gerar_icones_2d.py
python tools/arte/gerar_personagens_2d.py
python tools/arte/gerar_mapa_2d.py
```

A prancha `prancha_estilo_2d.html` abre no navegador e referencia os SVGs da mesma pasta. A versão `.jpg` é só para revisão rápida. A fonte dos ícones é `assets/ui/icons/`; a pasta `docs/arte/conceitos/icons/` é uma cópia de prévia, porque o visualizador não carrega arquivos fora da pasta da página. O gerador atualiza as duas.

---

## 7. Próximos passos

1. **Marco 35 — ícones de habilidade/estado:** mesma gramática, silhueta distinta por escola (fogo, gelo, natureza, sagrado, sombra) e moldura de duração.
2. **HUD de combate:** painéis escuros, barras com 3 bandas e números legíveis; manter o herói claro como foco.
3. **Criação de personagem:** usar os retratos como seleção de raça e o preview 3D como confirmação.
4. **Tela de mapa/loading:** aplicar o estudo noturno (névoa, pedra, janelas quentes) no mapa procedural, sem trocar o cel-shading.
5. **Exportação:** incluir os SVGs ou migrar para `.ctex`; validar o fallback em build.
6. **QA visual:** screenshot lado a lado (3D + UI + mapa) para garantir que o personagem "acende" no escuro.

---

## 8. Critérios de aceite desta camada

- [x] Ícones das 8 categorias no estilo da referência.
- [x] Inventário carrega os SVGs e mantém fallback procedural.
- [x] Teste do Marco 30 verde.
- [x] Retratos de 4 raças como alvo de direção.
- [x] Estudo de mapa com verdes fechados, névoa, pedra azulada, janelas quentes e herói claro.
- [x] Paleta e regras documentadas para os próximos assets.
- [ ] Ícones de habilidade/estado (Marco 35).
- [ ] HUD completo e tela de mapa.
- [ ] Validação em build exportado.

---

## 9. Regra de ouro

> O personagem e a UI são **saturados, facetados e luminosos**. O mapa é **frio, fechado e névoa**. O único calor do mapa vem das janelas. O herói é a exceção clara que o olho encontra primeiro.
