# Prompt de partida (cole no Claude Code, aberto na pasta do projeto)

Você está na pasta do projeto **Archive Zero** (Arquivo Zero), um jogo 2D de ação e stealth em Godot 4. Leia o `CLAUDE.md` e o `docs/game_plan.md` antes de qualquer coisa: lá estão as regras de idioma, o glossário, a estrutura de pastas, o pipeline de arte e as decisões de design. Fale comigo em português; código, nomes de arquivo, assets, comentários e commits em inglês; todo texto que aparece pro jogador vai em `locale/strings.csv` com `en` e `pt_BR`.

Trabalhe sozinho até o fim da Fase 1. Só me interrompa se precisar que eu instale algo, faça login ou gere arte no Gemini. No fim, me mande um resumo curto com o que funciona, prints que você mesmo conferiu e o que ficou pendente.

## Fase 1: base jogável com a Kaia

1. **Ambiente.** Confira Python 3.11+ e instale `requirements.txt` num venv. Ache o executável do Godot 4 (procure no PATH e nas pastas comuns do Windows). Se não achar, pare e me peça o caminho ou a instalação.
2. **Repositório.** `git init`, primeiro commit com o que já está aqui. Crie o repositório privado `lucaschf/archive-zero` no GitHub com `gh` e faça push. Se o `gh` não estiver logado, me avise e siga local.
3. **Projeto Godot.** Crie o `project.godot` com 1920×1080, `canvas_items`, aspect `expand`, filtro linear nas texturas (a arte é HD, não pixel art), e a importação de `locale/strings.csv` com `en` e `pt_BR`.
4. **Sprites.** Rode `python tools/pack_all.py` e confira os previews dos sheets com aviso. Escreva o importador (`tools/build_spriteframes.gd`, rodável com `godot --headless --script`) que lê todos os `*.anims.json` de um personagem e gera `assets/sprites/characters/kaia/kaia_frames.tres`, com nome, fps e loop de cada animação, e o offset de pivô (pés por padrão, mãos quando `"pivot": "hands"`). Rodar o pipeline duas vezes tem que dar o mesmo resultado.
5. **Kaia jogável.** `scenes/player/kaia.tscn` com `CharacterBody2D`, `AnimatedSprite2D` e uma máquina de estados em GDScript tipado: idle, run, jump (takeoff, air, land), crouch e crouch walk, punch, kick, shoot em pé e agachada, hurt, death. Espelhar com `flip_h` pra andar pra esquerda. Input map: setas/WASD, espaço pula, Ctrl agacha, J soco, K chute, L atira, e o mesmo num controle.
6. **Fase de teste.** `scenes/levels/test_room.tscn` com chão, duas plataformas, uma escada e uma borda (pode usar retângulos simples até chegarem os tiles), e uma câmera seguindo a Kaia. Escada e borda ainda não precisam funcionar.
7. **Idiomas.** Menu principal mínimo (Novo Jogo, Configurações, Sair) e tela de configurações com troca de idioma en ⇄ pt_BR, salva em `user://settings.cfg`. Nenhum texto fixo em cena ou script: tudo por chave.
8. **Verificação.** Crie uma ferramenta de captura (`tools/capture.gd`) que roda headless, toca cada animação da Kaia na fase de teste e salva prints em `captures/`. Olhe os prints você mesmo: tamanho igual entre animações, pés no chão, nada cortado, espelho certo. Corrija o que achar antes de me reportar.
9. **Commit e push** por marco, com mensagens em inglês.

## Pendências de arte que já sei

- `kaia_idle.png` e `kaia_ledge_climb.png` estão marcados como `redo` no manifesto. Use como estão e liste no resumo.
- Quando eu colocar arte nova em `art/source/`, atualize o `art/manifest.json`, rode o pipeline e reconstrua o `SpriteFrames`.

## Depois da Fase 1 (não comece sem eu pedir)

Soldado da Concordata com patrulha, cone de visão e o sistema de alarme; tiles e parallax das Ruínas; a primeira fase do Ato I.
