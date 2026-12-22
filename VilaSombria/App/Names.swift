import SwiftUI
import VilaCore

extension TowerKind {
    var dayName: String {
        switch self {
        case .archers: "Posto de vigia"
        case .catapult: "Carpintaria"
        case .holyLight: "Igreja"
        case .cannon: "Ferreiro"
        case .fireBarrels: "Taberna"
        }
    }

    var nightName: String {
        switch self {
        case .archers: "Arqueiros"
        case .catapult: "Catapulta"
        case .holyLight: "Luz sagrada"
        case .cannon: "Canhão"
        case .fireBarrels: "Barris de fogo"
        }
    }

    var powerName: String {
        switch self {
        case .archers: "Chuva de flechas"
        case .catapult: "Pedregulho que atordoa"
        case .holyLight: "Clarão que trava"
        case .cannon: "Tiro que atravessa"
        case .fireBarrels: "Parede de fogo"
        }
    }

    /// Letra provisória até haver arte.
    var letter: String {
        switch self {
        case .archers: "A"
        case .catapult: "C"
        case .holyLight: "L"
        case .cannon: "K"
        case .fireBarrels: "B"
        }
    }

    var color: UIColor {
        switch self {
        case .archers: UIColor(red: 0.35, green: 0.55, blue: 0.35, alpha: 1)
        case .catapult: UIColor(red: 0.55, green: 0.42, blue: 0.28, alpha: 1)
        case .holyLight: UIColor(red: 0.80, green: 0.75, blue: 0.50, alpha: 1)
        case .cannon: UIColor(red: 0.42, green: 0.46, blue: 0.55, alpha: 1)
        case .fireBarrels: UIColor(red: 0.75, green: 0.36, blue: 0.20, alpha: 1)
        }
    }
}

extension EnemyKind {
    func name(count: Int) -> String {
        let names: (one: String, many: String) = switch self {
        case .skeleton: ("esqueleto", "esqueletos")
        case .wolf: ("lobo", "lobos")
        case .ghoul: ("carniçal", "carniçais")
        case .blackKnight: ("cavaleiro negro", "cavaleiros negros")
        case .spectre: ("espectro", "espectros")
        case .necromancer: ("necromante", "necromantes")
        case .undeadKing: ("Rei morto-vivo", "Reis mortos-vivos")
        case .giant: ("Gigante", "Gigantes")
        case .dragon: ("Dragão", "Dragões")
        }
        return count == 1 ? names.one : names.many
    }

    /// Cor dos olhos: distingue os inimigos no escuro.
    var eyeColor: UIColor {
        switch self {
        case .skeleton: UIColor(red: 0.95, green: 0.95, blue: 0.85, alpha: 1)
        case .wolf: UIColor(red: 1.00, green: 0.80, blue: 0.20, alpha: 1)
        case .ghoul: UIColor(red: 0.55, green: 0.95, blue: 0.35, alpha: 1)
        case .blackKnight: UIColor(red: 1.00, green: 0.25, blue: 0.20, alpha: 1)
        case .spectre: UIColor(red: 0.40, green: 0.85, blue: 1.00, alpha: 1)
        case .necromancer: UIColor(red: 0.80, green: 0.45, blue: 1.00, alpha: 1)
        case .undeadKing: UIColor(red: 0.30, green: 1.00, blue: 0.80, alpha: 1)
        case .giant: UIColor(red: 1.00, green: 0.55, blue: 0.15, alpha: 1)
        case .dragon: UIColor(red: 1.00, green: 0.15, blue: 0.45, alpha: 1)
        }
    }

    var radius: CGFloat {
        switch self {
        case .wolf: 11
        case .skeleton, .ghoul, .spectre, .necromancer: 13
        case .blackKnight: 16
        case .undeadKing: 26
        case .giant, .dragon: 32
        }
    }
}

extension NightRule {
    var title: String {
        switch self {
        case .fog: "Nevoeiro: as torres alcançam menos"
        case .bloodMoon: "Lua de sangue: inimigos mais rápidos, mais ouro"
        case .wolfPack: "Alcateia: só vêm lobos"
        }
    }
}

extension UpgradeKind {
    var title: String {
        switch self {
        case .startingGold: "Ouro inicial +20%"
        case .damage: "Dano das torres +10%"
        case .bellLives: "Vidas do sino +2"
        case .cooldown: "Poderes recarregam 5% mais depressa"
        }
    }
}
