# Bzn Blocks

Jogo de quebra-cabeça de blocos (block puzzle) para iOS, feito em **Godot 4.3** com **GDScript tipado**, retrato, 100% offline e com todo o conteúdo gerado em tempo de execução (arte procedural, áudio sintetizado e níveis em JSON).

- **Plataforma principal:** iOS 16+ (iPhone)
- **Resolução lógica:** 720 × 1280, interface responsiva com safe area
- **Idiomas:** Português (Brasil) e Inglês
- **Sem servidor, sem anúncios obrigatórios, sem dependências externas em runtime**

---

## Sumário

1. [Como jogar](#como-jogar)
2. [Modos de jogo](#modos-de-jogo)
3. [Sistemas e regras](#sistemas-e-regras)
4. [Arquitetura](#arquitetura)
5. [Executando o projeto](#executando-o-projeto)
6. [Testes automatizados](#testes-automatizados)
7. [Build do IPA (iOS)](#build-do-ipa-ios)
8. [Build do APK (Android)](#build-do-apk-android)
9. [Assinatura e instalação no iPhone](#assinatura-e-instalação-no-iphone)
10. [Manual de customização](#manual-de-customização)
11. [Formato de save e recuperação](#formato-de-save-e-recuperação)
12. [Solução de problemas](#solução-de-problemas)

---

## Como jogar

1. Arraste uma das três peças da bandeja para o tabuleiro 8×8.
2. A peça só pode ser solta em células vazias, sem sobreposição. Não há rotação nem gravidade.
3. Ao completar uma linha ou coluna, ela é limpa. Linhas e colunas são resolvidas ao mesmo tempo, inclusive no cruzamento.
4. Cada jogada que não limpa linhas conta como "jogada neutra". Duas jogadas neutras seguidas mantêm o combo; a terceira zera.
5. O jogo termina quando **nenhuma** das peças restantes possui um encaixe válido.

Dicas visuais durante o arraste:

- A peça cresce até o tamanho do tabuleiro e fica acima do dedo.
- Uma sombra e uma prévia translúcida mostram o encaixe.
- Linhas/colunas que serão limpas ficam destacadas.
- Soltura válida encaixa com impacto; soltura inválida retorna suavemente sem alterar o estado.

---

## Modos de jogo

| Modo | Descrição |
| --- | --- |
| **Clássico** | Partida sem fim com recorde local. O objetivo é a maior pontuação possível. |
| **Aventura** | 100 níveis com metas variadas (pontuação, linhas, peças), progresso no mapa, recompensas e temas exclusivos. |
| **Desafio Diário** | Semente determinística por dia, calendário mensal, histórico, sequência (streak) e medalhas. Funciona offline. |
| **Eventos Sazonais** | Natal, Halloween, Ano Novo, Verão e Páscoa, com temas e metas próprias. Extensível por `data/events.json`. |

O botão **Continuar** (opcional) aparece na tela de fim de jogo quando ainda há tentativas: o conjunto bloqueado é substituído por peças com solução garantida.

---

## Sistemas e regras

### Tabuleiro e peças

- Tabuleiro 8×8 representado por um **bitmask de 64 bits** (`BoardModel`).
- Catálogo com 45 peças em `data/pieces/pieces.json`: 1×1, linhas de 2 a 5, quadrados, retângulos, L, J, T, S, Z, diagonais e espelhadas, com orientações pré-definidas.
- Cada peça tem `id` único, células e cor. **A cor não participa da validação.**
- Novas peças podem ser adicionadas sem tocar no núcleo: basta editar o JSON.

### Gerador procedural

`PieceGenerator` analisa o tabuleiro (ocupação, regiões livres, células isoladas, linhas quase completas, pontuação, combo, dificuldade e frequência recente) e monta conjuntos de três peças com pesos para **recuperação**, **neutro** e **desafio**.

- Simula todas as ordens de colocação, incluindo limpezas intermediárias, usando o solver.
- Por padrão, garante **pelo menos uma sequência solucionável** por conjunto entregue.
- Sementes reproduzíveis para testes e para o Desafio Diário.
- Evita derrotas forçadas perto de recordes.

### Pontuação

Fórmula central (constantes em `data/balancing/game_config.json`):

```
Score = N + (Base × C) + bônus especiais
```

- `N` = número de células da peça.
- `Base` por linhas limpas: 1 → 10, 2 → 20, 3 → 60, 4 → 120, 5 → 200, 6 → 300.
- Para múltiplas linhas: `Base = 10 × L × (L − 1)`.
- `C` = multiplicador de combo.
- Inteiros de 64 bits; nenhum valor fica solto no código.

A pontuação é animada, com pontos flutuantes, atualização imediata do recorde, celebração e separador de milhares localizado.

### Combo

- Sobe uma vez por jogada que limpa linhas.
- Duas jogadas sem limpar mantêm o combo; a terceira zera.
- O multiplicador interno é separado do número exibido.
- Mensagens escalonadas: *Nice!*, *Great!*, *Amazing!*, *Incredible!*, *Unbelievable!*, *Perfect!*, *New Record!* (localizadas).

### Perfect Clear

Quando o tabuleiro fica completamente vazio:

- celebração especial com onda de luz, partículas, SFX exclusivo e haptics;
- texto animado;
- bônus padrão de **300** pontos (configurável), com opção de conceder apenas a partir do 6º conjunto.

---

## Arquitetura

Interface construída inteiramente em código (sem `.tscn` complexos), com autoloads globais e telas modulares.

```
project.godot                  Configuração, autoloads, display, renderer
export_presets.cfg             Presets iOS e Android
scenes/main.tscn               Cena raiz mínima
scripts/main.gd                Navegação entre telas + modos de debug
scripts/core/config.gd         Leitura de game_config.json e acesso tipado
scripts/gameplay/              Regras puras, testáveis
  board_model.gd               Tabuleiro + bitmask
  board_solver.gd              Solver 64-bit com memoização e orçamento
  piece_catalog.gd             Catálogo de peças
  piece_generator.gd           Gerador solucionável e ponderado
  score_manager.gd             Fórmula e bônus
  combo_manager.gd             Estado do combo
  game_manager.gd              Máquina de estados, save, resgate, metas
scripts/systems/               Serviços persistentes (autoloads)
  save_manager.gd              Save atômico/versionado + migração
  theme_manager.gd             9 temas
  audio_manager.gd             SFX e música sintetizados
  localization_manager.gd      pt-BR / en
  achievement_manager.gd       18 conquistas
  adventure_manager.gd         100 níveis
  daily_challenge_manager.gd   Desafio diário
scripts/ui/                    Telas e componentes visuais
  screen_base.gd               Safe area + coluna de conteúdo
  ui_kit.gd                    Botões, labels, painéis, estilos
  background.gd                Blocos animados de fundo
  block_atlas.gd               Texturas de blocos geradas por pixel
  board_view.gd                Render do tabuleiro, VFX e partículas
  piece_view.gd                Peça arrastável / ghost
  game_screen.gd               Gameplay, drag & drop, overlays
  main_menu_screen.gd          Menu principal
  settings_screen.gd           Configurações e acessibilidade
  stats_screen.gd              Estatísticas e conquistas
  themes_screen.gd             Seleção de temas
  adventure_screen.gd          Mapa de níveis
  daily_screen.gd              Calendário e histórico
  events_screen.gd             Eventos sazonais
tests/test_runner.gd           Suíte headless
data/                          Balanceamento, peças, níveis, textos
assets/icons/                  Ícones do app
.github/workflows/build-ios.yml  CI macOS → IPA sem assinatura
```

### Fluxo principal

1. `main.gd` cria o `Background` e alterna entre telas com fade.
2. `GameManager` é a única fonte de verdade do estado da partida e emite sinais (`board_changed`, `score_changed`, `pieces_changed`, `combo_changed`, `line_cleared`, `perfect_clear_event`, `game_over_event`, `record_event`, `move_resolved`).
3. `GameScreen` escuta os sinais, cuida do drag & drop e dispara VFX/áudio.
4. Regras puras (`BoardModel`, `BoardSolver`, `PieceGenerator`, `ScoreManager`, `ComboManager`) não dependem da UI e são cobertas por testes.

### Performance

- Pooling de partículas e labels de VFX.
- Solver com memoização e orçamento de nós.
- `gl_compatibility` para ampla compatibilidade e menor consumo.
- Limite de FPS configurável; respeito a "reduzir movimento".
- Renderização 2D leve, sem assets pesados em disco.

---

## Executando o projeto

Pré-requisitos:

- [Godot 4.3-stable](https://godotengine.org/download/archive/4.3-stable/) (editor ou binário console).

```bash
git clone https://github.com/jiwsin553-jpg/bzn-blocks.git
cd bzn-blocks
godot --path . --editor      # abre no editor
godot --path .               # executa
```

No Windows, usando o binário console:

```powershell
& "$env:TEMP\bzntools\Godot_v4.3-stable_win64_console.exe" --path "E:\New folder"
```

---

## Testes automatizados

Suíte headless com **734 verificações** cobrindo tabuleiro, solver, catálogo, gerador, pontuação, combo, save, temas, localização, aventura, diário e conquistas:

```bash
godot --headless --path . --script res://tests/test_runner.gd
```

Simulação de gameplay (34 jogadas + save/restore):

```bash
godot --headless --path . -- --autotest
```

Teste de interface (instancia todas as telas e faz uma colocação):

```bash
godot --headless --path . -- --uitest
```

Captura de screenshots (requer modo janela, não headless):

```bash
godot --path . -- --shots
```

Saída em `user://shot_*.png` (no Windows, `%APPDATA%\Godot\app_userdata\Bzn Blocks\`).

> Os modos `--autotest`, `--uitest` e `--shots` só são lidos após `--`, portanto nunca afetam o jogo normal.

---

## Build do IPA (iOS)

O repositório já inclui o workflow `.github/workflows/build-ios.yml`, que roda em **macOS 14** e produz um **IPA sem assinatura**:

1. Instala Godot 4.3-stable e os export templates.
2. Importa o projeto.
3. Roda a suíte de testes e a simulação de gameplay.
4. Exporta o projeto Xcode para `build/ios`.
5. Compila com `xcodebuild` usando `CODE_SIGNING_ALLOWED=NO`.
6. Empacota `Payload/*.app` em `build/BznBlocks-unsigned.ipa`.
7. Publica os artefatos `BznBlocks-unsigned-ipa` e `BznBlocks-xcode-project`.

### Disparar o build

```bash
git push origin main
# ou manualmente:
gh workflow run "Build iOS IPA"
```

Acompanhar:

```bash
gh run list --workflow "Build iOS IPA"
gh run watch <RUN_ID>
```

Baixar o artefato:

```bash
gh run download <RUN_ID> -n BznBlocks-unsigned-ipa
```

### Build local em macOS

```bash
# export templates em ~/Library/Application Support/Godot/export_templates/4.3.stable/
godot --headless --path . --import
godot --headless --path . --export-release "iOS" build/ios

PROJECT=$(find build/ios -maxdepth 2 -name "*.xcodeproj" | head -n 1)
SCHEME=$(xcodebuild -list -project "$PROJECT" -json | python3 -c "import json,sys;print(json.load(sys.stdin)['project']['schemes'][0])")

xcodebuild -project "$PROJECT" -scheme "$SCHEME" -configuration Release \
  -sdk iphoneos -destination "generic/platform=iOS" \
  -derivedDataPath build/xcode \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO \
  CODE_SIGN_IDENTITY="" CODE_SIGNING_ENTITLEMENTS="" build

APP=$(find build/xcode -name "*.app" -maxdepth 6 | head -n 1)
rm -rf build/package && mkdir -p build/package/Payload
cp -R "$APP" build/package/Payload/
cd build/package && zip -qry ../BznBlocks-unsigned.ipa Payload
```

> O IPA gerado é **sem assinatura**. Ele precisa ser assinado com um certificado/ perfil válidos para instalar em um iPhone real.

---

## Build do APK (Android)

Pré-requisitos: Godot 4.3, export templates e Android SDK/NDK configurados no editor.

```bash
godot --headless --path . --export-release "Android" build/android/bzn-blocks.apk
```

O preset Android já está configurado com:

- pacote `com.bznblocks.game`
- arm64-v8a
- modo imersivo
- retrato

Para assinar, crie um keystore e preencha as opções `keystore/*` no preset (ou use o diálogo de exportação do editor).

---

## Assinatura e instalação no iPhone

O IPA do CI é unsigned. Três caminhos comuns:

### 1. AltStore / SideStore / Sideloadly (conta gratuita)

- Arraste o `.ipa` para o Sideloadly/AltStore.
- Faça login com o Apple ID.
- O app é assinado e instalado; com conta gratuita expira em 7 dias.

### 2. Apple Developer Program (recomendado para distribuição)

```bash
# no macOS, com o projeto Xcode exportado
open build/ios/*.xcodeproj
```

No Xcode:

1. Selecione o target do jogo.
2. Em **Signing & Capabilities**, escolha seu Team e um bundle identifier único.
3. Ajuste `application/app_store_team_id` e `application/bundle_identifier` em `export_presets.cfg`.
4. Archive → Distribute App → App Store Connect / Ad Hoc / Development.

### 3. Reexportar com assinatura no Godot

Preencha em `export_presets.cfg`:

```ini
application/app_store_team_id="SEU_TEAM_ID"
application/bundle_identifier="com.suaempresa.bznblocks"
```

E forneça o perfil/certificado no diálogo de exportação do editor Godot (macOS).

---

## Manual de customização

### Balanceamento

Edite `data/balancing/game_config.json`:

```json
{
  "score": {
    "line_points": { "1": 10, "2": 20, "3": 60, "4": 120, "5": 200, "6": 300 },
    "perfect_clear_bonus": 300,
    "perfect_clear_bonus_after_sets": 0
  },
  "combo": { "max_idle_plays": 2 },
  "generator": {
    "guarantee_solvable": true,
    "recovery_weight": 0.30,
    "neutral_weight": 0.45,
    "challenge_weight": 0.25
  }
}
```

- `perfect_clear_bonus_after_sets`: `0` = sempre; `6` = só a partir do 6º conjunto.
- Os pesos do gerador não precisam somar 1; são normalizados.

### Peças

Adicione entradas em `data/pieces/pieces.json`:

```json
{ "id": "line_h4", "rows": ["XXXX"], "category": "neutral", "weight": 3.0 }
```

- `rows` usa `X` para célula preenchida e `.` para vazia.
- `category` pode ser `recovery`, `neutral` ou `challenge`.
- `weight` controla a frequência relativa dentro da categoria.

Nenhuma mudança no núcleo é necessária: o catálogo é lido em tempo de execução.

### Níveis de aventura

`data/levels/adventure_levels.json` é uma lista de objetos:

```json
{
  "id": 1,
  "goal_type": "score",
  "target": 500,
  "moves": 0,
  "seed": 112648,
  "theme": "classic_blue",
  "reward": 12
}
```

- `goal_type`: `score`, `lines`, `cells` ou `crystals`.
- `moves`: `0` significa ilimitado.
- `seed` garante que o nível seja sempre o mesmo.
- `theme` é aplicado ao iniciar o nível.
- Recompensas de tema são definidas em `THEME_REWARDS` no `adventure_manager.gd`.

### Textos e idiomas

- `data/localization/pt_BR.json`
- `data/localization/en.json`

Use chaves planas e `Loc.t("chave")`. Para formatos com números, use `Loc.tf("chave", [valor])` e mantenha `{0}`, `{1}` no texto. O separador de milhares segue o idioma.

### Temas

`ThemeManager` define 9 paletas: Classic Blue, Midnight, Neon, Aurora, Rainbow, Candy, Crystal, AMOLED e Minimal. Para criar um tema, adicione um dicionário de cores em `theme_manager.gd` e registre o nome; o `BlockAtlas` regera as texturas automaticamente.

### Áudio

Todo o áudio é sintetizado em `audio_manager.gd` (`AudioStreamWAV`). Ajuste volumes em `game_config.json > audio` ou troque a síntese por amostras próprias mantendo os nomes dos eventos (`place`, `invalid`, `clear`, `perfect`, `record`, etc.).

### Recordes, conquistas e eventos

- Conquistas: `data/achievements.json`
- Eventos sazonais: `data/events.json`
- Recordes e estatísticas: persistidos pelo `SaveManager`

---

## Formato de save e recuperação

- Arquivo: `user://bzn_save.json`
- Versão atual: **3**
- Escrita atômica: grava `.tmp`, valida e só então substitui o principal; mantém `.bak`.
- Migração profunda por versão (deep-merge) preserva dados antigos.
- Em caso de corrupção, tenta `.bak`; se falhar, inicia um save limpo sem travar o app.
- O estado da partida é salvo após cada jogada, incluindo tabuleiro, peças, pontuação, combo e metadados. Ao reabrir, a partida é restaurada **sem gerar novas peças**.

Para inspecionar no desktop:

```powershell
Get-Content "$env:APPDATA\Godot\app_userdata\Bzn Blocks\bzn_save.json"
```

Para zerar tudo: **Configurações → Reiniciar progresso** (com confirmação) ou apague o arquivo acima.

---

## Solução de problemas

| Sintoma | Causa provável | Solução |
| --- | --- | --- |
| `No Xcode project generated` no CI | export do Godot falhou | veja o log de "Export Xcode project"; confira templates e preset iOS |
| `xcodebuild` falha por assinatura | opções de signing | o workflow já usa `CODE_SIGNING_ALLOWED=NO`; não remova |
| IPA não instala no iPhone | IPA sem assinatura | assine com AltStore/Sideloadly ou Xcode |
| App abre mas sem áudio | mudo/haptics desligados | Configurações → Música/SFX |
| Layout deslocado em outro aparelho | safe area | o `ScreenBase` usa as margens seguras do iOS; teste em simulador |
| Testes falham no CI | versão do Godot | fixe `4.3-stable` (já configurado) |

---

## Créditos

Arte, áudio, níveis e textos gerados proceduralmente para este projeto. Feito com Godot Engine 4.3.
