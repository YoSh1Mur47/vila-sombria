# Vila Sombria

Tower defense gótico sem fim para iPhone. Nome provisório.

## Abrir no Mac
1. Abre `VilaSombria/VilaSombria.xcodeproj` no Xcode 16 ou mais recente.
2. No alvo VilaSombria, em *Signing & Capabilities*, escolhe a tua equipa e muda o *Bundle Identifier* `com.example.vilasombria` para um só teu.
3. Escolhe um simulador ou o teu iPhone e carrega em Run (⌘R).

Em versões de teste há um menu "Teste", de dia, que salta para as noites 10, 20, 30, 40 e 60. Essa partida deixa de contar para o recorde e para as almas.

## Onde está o quê
- `VilaSombria/VilaCore`: as regras do jogo, sem gráficos.
- `VilaSombria/VilaCore/Sources/VilaCore/Resources/balance.json`: custos, dano, vida e ouro.
- `VilaSombria/App`: ecrãs e desenho.
- `docs/superpowers`: o desenho e o plano.

## Testes das regras
```bash
swift test --package-path VilaSombria/VilaCore -c release -Xswiftc -enable-testing
```
