# Urban ESP — Urban Reload

GUI completa com **ESP + Aimbot** para o jogo **Urban Reload** (Roblox), feita em Luau puro — sem assets externos, um único arquivo.

## Como usar

Cole no executor e executa:

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/yaskprojeto/Script-Hub/main/UrbanESP.lua"))()
```

Link direto do script (raw):

```
https://raw.githubusercontent.com/yaskprojeto/Script-Hub/main/UrbanESP.lua
```

Espelho (CDN jsDelivr, caso o raw falhe):

```
https://cdn.jsdelivr.net/gh/yaskprojeto/Script-Hub@main/UrbanESP.lua
```

Funciona no **Delta** e em outros executores comuns (Fluxus, Xeno, Codex, Arceus, Solara, Hydrogen etc.): usa `Drawing` com fallback automático pra `Highlight` caso o executor não tenha a Drawing API.

## Interface

- Painel escuro arrastável pelo topo, 388px, com duas abas: **ESP** e **AIM**
- Minimizar (X) vira um botão flutuante no canto — clica e volta
- Pílula ONLINE/PAUSADO no header + watermark no topo direito com contagem de jogadores
- **Toggle geral (ESP):** `INSERT` (reconfigurável clicando na tecla dentro da GUI)
- **Segurar mira (Aimbot):** `MOUSE2` (botão direito) por padrão; dá pra trocar pra qualquer tecla, Mouse2 ou Mouse3

## Aba ESP

| Controle | O que faz |
|---|---|
| Switch "ESP ativo" | Liga/desliga o ESP inteiro |
| Nome, Vida, Distância, Linha, Caixa | Módulos visuais (chips) |
| Equipe | Team check — esconde aliados |
| Distância máxima | 100–1000 (passo 50), padrão 600 |
| Tamanho do texto | 8–24 px, padrão 13 |
| Tema | Menta, Ciano, Violeta, Âmbar, Rosa — muda caixa, tracer e nome |

- Caixa desenhada do topo da cabeça aos pés, barra de vida do lado esquerdo, nome acima, distância abaixo e tracer saindo do centro inferior da tela.
- Se o jogo tiver times, inimigos usam a cor secundária do tema (vermelho/rosa/etc).

## Aba AIM (Aimbot)

| Controle | O que faz |
|---|---|
| Switch "Aimbot" | Arma o aimbot (padrão: desligado) |
| Cabeça | Mira na cabeça; desligado = tronco |
| Círculo FOV | Mostra o círculo do FOV no centro da tela |
| Distância do alvo | 50–600 (passo 25), padrão 250 — ignora quem está longe |
| Raio do FOV | 40–500 px, padrão 160 — só adquire alvo dentro do círculo |
| Suavização | 0–90% (passo 5), padrão 45 — 0 = lock seco, 90 = bem lento |
| Tecla de mira | Clica e aperta a tecla/botão novo (padrão MOUSE2) |

Comportamento:

- Só trava enquanto **segura** a tecla de mira.
- Mantém o alvo atual enquanto ele estiver vivo e dentro da distância — não fica grudando em todo mundo.
- Quando o alvo morre (ou sai do alcance), pula automaticamente pro próximo mais perto de onde o último caiu, ainda dentro do alcance — vai emendando os abates.
- Soltou a tecla: solta o alvo e zera a corrente; a próxima mira começa pelo FOV.
- Respeita o TeamCheck e a cor do tema.

## Prints

- `prints/1_esp_gui.png` — aba ESP
- `prints/2_aimbot.png` — aba AIM com FOV e sliders
- `prints/3_violeta_minimizado.png` — tema Violeta com painel minimizado
- `prints/4_poster.png` — poster da interface

## Observações

- Os prints são mockups fiéis da interface (renderizados em HTML/CSS), não execuções dentro do Roblox.
- No jogo, os ícones dos chips são pontos luminosos (o Roblox não permite SVG inline sem assets externos).
- Script validado com `luac -p` (sintaxe).
