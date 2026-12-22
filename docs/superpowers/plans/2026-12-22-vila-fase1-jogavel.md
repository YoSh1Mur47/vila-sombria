# Vila Sombria, fase 1: jogo completo com formas simples

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Jogar partidas inteiras, sem fim, num iPhone real, com todas as regras do desenho e gráficos provisórios.

**Architecture:** As regras vivem num pacote Swift puro (`VilaCore`), sem SpriteKit, testável na linha de comandos. A app só desenha o estado e envia toques. Os números de equilíbrio estão em `balance.json`.

**Tech Stack:** Swift 5.9+, SpriteKit, SwiftUI (só para alojar a cena e menus), XCTest, Xcode 16+.

**Spec:** `docs/superpowers/specs/2026-12-22-vila-tower-defense-design.md`

"Vila Sombria" é um nome provisório.

**Fases:** esta é a fase 1. A fase 2 (plano próprio, depois de se provar que é divertido) traz arte gótica, animações, som e opções de som, dicas das duas primeiras noites, ícone e App Store.

## Global Constraints

- iPhone, só na horizontal, iOS 17 ou superior. Sem internet, sem bibliotecas externas.
- Textos do jogo em português; nomes no código em inglês.
- Construir, melhorar, trocar e substituir aldeões só de dia.
- 8 terrenos, 20 vidas no sino, 70% de devolução ao trocar, níveis sem limite.
- `VilaCore` não importa SpriteKit, UIKit nem SwiftUI.
- Aleatoriedade só por gerador com semente: mesma semente, mesma noite.
- Dinheiro, dano e vida em `Double`, limitados a `1e15`; nunca `inf` nem `nan`.
- 60 fps com 60 inimigos vivos (teto por noite, sem contar os levantados; teto total de vivos: 80).

## Review Focus

1. App vai para segundo plano a meio da noite: pausa, e ao voltar os inimigos não saltam (Task 11).
2. Toque no poder sem inimigos ao alcance: não gasta a recarga (Task 7).
3. Ficheiro guardado estragado: começa de novo sem rebentar e guarda uma cópia do estragado (Task 9).
4. Dois toques rápidos em "Melhorar" com ouro só para um: compra um (Task 3).
5. Números enormes: aparecem como `1,2 M`, sem sair do botão (Task 11).

## Estrutura

```
VilaSombria/
  VilaSombria.xcodeproj
  App/        VilaSombriaApp, GameScene, DayPanel, HUD, EndRunView, UpgradesView, NumberText
  VilaCore/
    Package.swift
    Sources/VilaCore/   Geometry, GameMap, Balance, Kinds, Economy, RunState, Waves,
                        NightSim, TowerCombat, EnemyTraits, Powers, Bosses, Profile, SaveStore, AutoPlayer
    Sources/VilaCore/Resources/balance.json
    Tests/VilaCoreTests/
```

Testes do núcleo: `swift test --package-path VilaSombria/VilaCore` (abaixo: `TESTE`). Em cada tarefa: escrever os testes, correr e ver falhar, implementar, correr `TESTE` até dar 0 falhas, commit.

---

### Task 1: Pacote, mapa e caminho

**Files:** Create `Package.swift`, `Geometry.swift`, `GameMap.swift`, `Tests/.../GameMapTests.swift`

**Produces:**
- `struct Vec2: Codable, Equatable { var x, y: Double; func distance(to: Vec2) -> Double }`
- `struct Path { init(points: [Vec2]); let length: Double; func position(at distance: Double) -> Vec2 }`
- `struct GameMap { static let village: GameMap; let lots: [Vec2]; let mainPath: Path; let giantPath: Path }`, em coordenadas 0...1000 por 0...460.

- [ ] Testes: `position(at: 0)` é o primeiro ponto; além do fim devolve o último; negativo devolve o primeiro; `[(0,0),(10,0),(10,10)]` a 15 dá `(10,5)`; `village.lots.count == 8`; `giantPath.length < mainPath.length`; os dois acabam no mesmo ponto; nenhum terreno a menos de 35 do caminho.
- [ ] Implementar, `TESTE`, commit.

### Task 2: Equilíbrio e economia

**Files:** Create `Kinds.swift`, `Balance.swift`, `balance.json`, `Economy.swift`, `EconomyTests.swift`

**Produces:**
- `enum TowerKind: String, Codable, CaseIterable { case archers, catapult, holyLight, cannon, fireBarrels }`
- `enum EnemyKind: String, Codable, CaseIterable { case skeleton, wolf, ghoul, blackKnight, spectre, necromancer, undeadKing, giant, dragon }`
- `struct Balance: Codable { static func load() throws -> Balance; var towers: [TowerKind: TowerStats]; var enemies: [EnemyKind: EnemyStats] }`
- `TowerStats { cost, damage, interval, range, splash, powerCooldown: Double; unlockNight: Int }`
- `EnemyStats { hp, speed, gold: Double; firstNight: Int }`
- `struct Economy { init(balance: Balance); func buildCost(_: TowerKind) -> Double; func upgradeCost(_: TowerKind, from level: Int) -> Double; func damage(_: TowerKind, level: Int) -> Double; func enemyHP(_: EnemyKind, night: Int) -> Double; func enemyGold(_: EnemyKind, night: Int) -> Double; func nightBonus(night: Int) -> Double; func villagerCost(night: Int) -> Double; func powerMultiplier(level: Int) -> Double; func look(level: Int) -> Int }`

Fórmulas (afinadas na Task 10):

| Valor | Fórmula |
|---|---|
| Dano | `base * 1.10^(nível-1)` |
| Melhorar | `custo * 1.16^nível` |
| Vida do inimigo | `base * 1.13^(noite-1)` |
| Ouro por inimigo | `base * 1.10^(noite-1)` |
| Prémio da noite | `40 * 1.10^(noite-1)` |
| Aldeão | `20 * 1.10^(noite-1)` |
| Poder | `1 + 0.25 * (nível / 5)`, divisão inteira |

| Torre | Custo | Dano | Intervalo s | Alcance | Área | Recarga s | Noite |
|---|---|---|---|---|---|---|---|
| archers | 50 | 8 | 0.6 | 150 | 0 | 18 | 1 |
| catapult | 90 | 30 | 2.4 | 230 | 45 | 25 | 2 |
| holyLight | 110 | 3 | 0.2 | 120 | 0 | 25 | 4 |
| cannon | 150 | 70 | 2.0 | 160 | 0 | 28 | 6 |
| fireBarrels | 140 | 6 por s | 3.0 | 140 | 40 | 30 | 8 |

| Inimigo | Vida | Velocidade | Ouro | Desde a noite |
|---|---|---|---|---|
| skeleton | 40 | 45 | 4 | 1 |
| wolf | 28 | 90 | 4 | 2 |
| ghoul | 70 | 50 | 7 | 4 |
| blackKnight | 150 | 32 | 11 | 6 |
| spectre | 60 | 55 | 9 | 8 |
| necromancer | 90 | 38 | 14 | 12 |
| undeadKing | 1500 | 22 | 150 | 10 |
| giant | 2200 | 20 | 200 | 20 |
| dragon | 1800 | 34 | 250 | 30 |

- [ ] Testes: JSON carrega com 5 torres e 9 inimigos; `damage(.archers, level: 1) == 8`; custo e dano sobem sempre dos níveis 1 a 100; `look` dá 0, 1, 2, 3, 4, 5 nos níveis 1, 5, 10, 20, 35, 50 e 5 no 500; `powerMultiplier(level: 4) == 1` e `(5) == 1.25`; nível e noite 100 000 dão valores finitos `<= 1e15`.
- [ ] Implementar, `TESTE`, commit.

### Task 3: Partida e ações do dia

**Files:** Create `RunState.swift`, `RunStateTests.swift`

**Consumes:** `Economy`.
**Produces:**
- `struct Tower: Codable, Equatable { var kind: TowerKind; var level: Int; var hasVillager: Bool; var goldSpent: Double }`
- `struct RunState: Codable, Equatable { var night: Int; var gold: Double; var score: Int; var bellLives: Int; var bossesKilled: Int; var lots: [Tower?]; var seed: UInt64; var isNight: Bool }`
- `enum DayError: Error { case isNight, notEnoughGold, lotOccupied, lotEmpty, locked, sameKind, villagerAlive }`
- `mutating func build(_: TowerKind, lot: Int, unlocked: Set<TowerKind>, economy: Economy) throws`, `upgrade(lot:economy:)`, `swap(lot:to:unlocked:economy:)`, `replaceVillager(lot:economy:)`, todas `mutating throws`.

Trocar devolve 70% de `goldSpent`, cobra a torre nova e recomeça no nível 1 com aldeão. Se o ouro com a devolução não chegar, nada muda. Pagar aldeões não conta para `goldSpent`.

- [ ] Testes: construir com 100 de ouro deixa 50; cada ação à noite dá `.isNight` e não altera o estado; torre bloqueada dá `.locked`; duas melhorias seguidas com ouro para uma: a segunda dá `.notEnoughGold` e o nível fica 2; trocar arqueiros de 50 com 60 de ouro por catapulta deixa 5; ouro nunca negativo.
- [ ] Implementar, `TESTE`, commit.

### Task 4: Ondas

**Files:** Create `Waves.swift`, `WavesTests.swift`

**Produces:**
- `struct SeededRNG: RandomNumberGenerator { init(seed: UInt64) }` (SplitMix64)
- `enum NightRule: String, Codable { case fog, bloodMoon, wolfPack }`
- `struct Wave { let spawns: [(time: Double, kind: EnemyKind)]; let rule: NightRule?; let boss: EnemyKind?; var preview: [EnemyKind: Int] }`
- `struct WaveBuilder { init(balance: Balance); func wave(night: Int, seed: UInt64) -> Wave }`

Inimigos: `min(8 + 2 * noite, 60)`, com o boss incluído, distribuídos por 90 s. Boss em noites múltiplas de 10, a meio: rei, gigante, dragão, em rotação. Regra especial com 40% de hipótese a partir da noite 11, nunca com boss.

- [ ] Testes: mesma semente e noite dão a mesma onda; noite 1 tem 10 esqueletos; noites 10, 20, 30, 40 dão rei, gigante, dragão, rei; nenhum inimigo antes da sua `firstNight`; noites 1 a 10 sem regra; `wolfPack` só tem lobos; noite 500 tem 60; `preview` soma o total.
- [ ] Implementar, `TESTE`, commit.

### Task 5: Noite base

**Files:** Create `NightSim.swift`, `TowerCombat.swift`, `NightSimTests.swift`

**Produces:**
- `struct Enemy { let id: Int; let kind: EnemyKind; var hp, maxHP, distance, stunLeft: Double; let route: Route }`, com `enum Route { case main, giant }`
- `enum NightEvent { case spawned(Int), shot(lot: Int, target: Vec2), died(Int), reachedBell(Int), villagerDied(lot: Int), powerUsed(lot: Int), raised(Int), silenced(lot: Int) }`
- `enum NightOutcome { case won, lost }`
- `final class NightSim { init(run: RunState, profile: Profile, balance: Balance, map: GameMap, wave: Wave); private(set) var run: RunState; private(set) var enemies: [Enemy]; private(set) var outcome: NightOutcome?; func tick() -> [NightEvent]; func position(of: Enemy) -> Vec2 }`
- `struct Profile` mínimo em `Profile.swift`: `souls: Int`, `bestNight: Int`, `bestScore: Int`, `upgrades: [UpgradeKind: Int]`, `unlocked: Set<TowerKind>`; `enum UpgradeKind: String, Codable, CaseIterable { case startingGold, damage, bellLives, cooldown }`. A lógica vem na Task 9.

`tick()` avança sempre 1/60 s. Alvo: o inimigo ao alcance que está mais perto do sino. Matar dá ouro e pontos (`10 * noite`, boss x10). Ganhar soma o prémio, avança a noite e põe `isNight` a falso. As vidas não se recuperam entre noites.

- [ ] Testes: sem torres, um esqueleto chega ao sino e tira 1 vida; um boss tira todas e dá `.lost`; torre fora de alcance não dispara; escolhe o mais avançado; matar dá o ouro certo; ganhar passa à noite seguinte; sem aldeão o dano é metade; depois de `outcome`, `tick()` não muda nada.
- [ ] Implementar, `TESTE`, commit.

### Task 6: Ataques e inimigos especiais

**Files:** Create `EnemyTraits.swift`, `EnemyTraitsTests.swift`; Modify `TowerCombat.swift`, `NightSim.swift`

- Catapulta: dano em área. Canhão: ignora armadura. Barris: chão a arder 3 s; zonas sobrepostas não somam.
- Cavaleiro negro: 25% do dano dos arqueiros, 60% das outras torres, 100% do canhão.
- Espectro: 50% de todas, 100% da luz sagrada.
- Carniçal: para na primeira torre com aldeão a menos de 60 do caminho, mata-o em 4 s e segue. Se a torre não tiver aldeão, não para.
- Necromante: a cada 5 s levanta 1 esqueleto morto a menos de 100, com metade da vida; cada esqueleto só é levantado uma vez e não volta a dar ouro.

- [ ] Um teste por regra acima com os valores exatos, mais: carniçal morto antes dos 4 s salva o aldeão; nunca mais de 80 vivos.
- [ ] Implementar, `TESTE`, commit.

### Task 7: Poderes

**Files:** Create `Powers.swift`, `PowersTests.swift`; Modify `NightSim.swift`

**Produces:** `NightSim.activatePower(lot: Int) -> Bool`, `NightSim.powerReadiness(lot: Int) -> Double` (0...1).

O alvo é o mesmo do ataque normal. Dano multiplicado por `powerMultiplier`; na luz, multiplica a duração.

| Torre | Poder |
|---|---|
| archers | 6x dano num raio de 70 |
| catapult | 3x dano e atordoa 2 s num raio de 60 |
| holyLight | trava 3 s todos ao alcance |
| cannon | 5x dano a todos num raio de 90 ao longo do caminho |
| fireBarrels | fogo 6 s em 120 de caminho, com 3x dano |

- [ ] Testes: um por poder; sem inimigos ao alcance devolve `false` e a recarga fica pronta; segundo toque durante a recarga devolve `false`; começam prontos; bosses ficam atordoados metade do tempo.
- [ ] Implementar, `TESTE`, commit.

### Task 8: Bosses e noites especiais

**Files:** Create `Bosses.swift`, `BossesTests.swift`; Modify `NightSim.swift`

- Rei: ao aparecer, levanta como esqueletos os aldeões mortos nessa noite, e depois cada um que morra. Aos 50% de vida, uma só vez, cala 5 s os poderes a menos de 200.
- Gigante: ele e quem aparece depois usam `giantPath`, só nessa noite.
- Dragão: não é travado por fogo no chão nem atordoado; a cada 6 s para 5 s a torre mais próxima ao alcance de 130.
- Nevoeiro: alcance x0,75. Lua de sangue: velocidade x1,3 e ouro x1,5.

- [ ] Um teste por regra, mais: os 50% do rei disparam uma vez mesmo que um golpe salte de 60% para 40%.
- [ ] Implementar, `TESTE`, commit.

### Task 9: Recorde, almas e guardar

**Files:** Create `SaveStore.swift`, `ProfileTests.swift`, `SaveStoreTests.swift`; Modify `Profile.swift`

**Produces:**
- `Profile.newRun(seed: UInt64) -> RunState`: noite 1, ouro `100 * (1 + 0.2n)`, vidas `20 + 2n`, em que `n` é o nível da melhoria.
- `mutating func finish(_ run: RunState) -> Int`: devolve as almas ganhas, `noite + 5 * bossesKilled`, e atualiza recordes.
- `mutating func unlock(reaching night: Int) -> [TowerKind]`
- `func upgradeCost(_: UpgradeKind) -> Int`: `5 * 2^nível`; `mutating func buy(_: UpgradeKind) -> Bool`
- Dano `x(1 + 0.1n)`; recarga `x0.95^n`, mínimo 0,4.
- `struct SaveStore { init(directory: URL); func load() -> (Profile, RunState?); func save(_: Profile, _: RunState?) throws }`, escrita atómica com campo `version: 1`.

Guarda de dia, no fim de cada noite e no fim da partida. Fechar a meio da noite volta ao dia anterior, com a mesma onda.

- [ ] Testes: valores acima com `n` 0 e 3; recorde não desce; desbloqueio mantém-se na partida seguinte; guardar e carregar dá o mesmo; sem ficheiro dá perfil novo com arqueiros; ficheiro estragado dá perfil novo e deixa `save.corrupt.json`; comprar sem almas devolve `false`; melhoria no nível 100 não rebenta.
- [ ] Implementar, `TESTE`, commit.

### Task 10: Jogador automático e equilíbrio

**Files:** Create `AutoPlayer.swift`, `BalanceTests.swift`; Modify `balance.json`

**Produces:** `struct AutoPlayer { func playRun(profile: Profile, seed: UInt64, maxNight: Int) -> RunState }`. De dia substitui aldeões, constrói a torre mais cara que puder e depois melhora a mais barata; de noite usa cada poder logo que esteja pronto.

- [ ] Testes: em 20 sementes, a primeira partida acaba entre as noites 8 e 25 (mediana); com todas as melhorias no nível 5 a mediana sobe pelo menos 5 noites; todas acabam antes da noite 200; uma noite 200 forçada, com torres de nível 300, termina com todos os números finitos; a noite 1 dura entre 90 e 180 s de jogo.
- [ ] Afinar só o `balance.json` até passar. `TESTE`, commit.

### Task 11: App com o dia e a noite

**Files:** Create `VilaSombria.xcodeproj`, `App/VilaSombriaApp.swift`, `GameScene.swift`, `DayPanel.swift`, `HUD.swift`, `NumberText.swift`

**Produces:** `GameScene` com `NightSim` em passos fixos de 1/60; `func shortNumber(_ value: Double) -> String`.

- Projeto com pastas sincronizadas do Xcode 16, só horizontal, `VilaCore` como pacote local.
- Edifícios e torres são quadrados com letra, nível e anel de recarga; inimigos são círculos com cor por tipo e barra de vida. Cores de dia e de noite já diferentes.
- De dia: tocar num terreno abre construir, melhorar, trocar ou aldeão, com preço; o que não se pode pagar fica cinzento. "Tocar o sino" mostra os inimigos e a regra da noite.
- De noite: tocar numa torre usa o poder. Área de toque mínima 44x44 pt, dentro da área segura.
- No máximo 5 passos de simulação por imagem; ao sair da app, pausa e mostra "Continuar".
- `shortNumber`: `999` dá `999`, `1234` dá `1,2 mil`, `1_200_000` dá `1,2 M`, `1e15` dá `1000 B`, com `B` = `1e12`.

- [ ] Testar `shortNumber` com esses valores.
- [ ] No Mac: `xcodebuild -project VilaSombria.xcodeproj -scheme VilaSombria -destination 'generic/platform=iOS Simulator' build`. Esperado: `BUILD SUCCEEDED`.
- [ ] No simulador: construir, melhorar, jogar a noite 1, sair e voltar a meio sem saltos. Commit.

### Task 12: Partida completa

**Files:** Create `App/EndRunView.swift`, `App/UpgradesView.swift`; Modify `VilaSombriaApp.swift`, `GameScene.swift`

- Início: Continuar (se houver partida), Nova partida (pede confirmação se houver), Melhorias, recorde.
- Resultado da noite: ouro ganho, vidas, torre desbloqueada.
- Fim: noite, pontos, "Novo recorde!" quando for, almas, botões Melhorias e Jogar outra vez.
- Pausa: Continuar, Desistir (com confirmação; conta como fim da partida).
- Em versões de teste (`#if DEBUG`): menu para saltar para uma noite com ouro.

- [ ] Compilar como na Task 11.
- [ ] No iPhone: perder, comprar melhoria, recomeçar com ela; matar a app de dia e continuar; ver os 3 bosses e a noite 40 com o menu de teste; 60 fps no medidor do SpriteKit com 60 inimigos. Commit.

**Fim da fase 1:** jogar umas partidas e responder "apetece-me jogar outra?". Só depois se escreve a fase 2.
