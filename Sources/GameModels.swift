import Foundation

enum Domain: String, CaseIterable, Identifiable, Codable {
    case warfare
    case scholarship
    case deception
    case leadership
    case enchantment
    case craftsmanship

    var id: String { rawValue }

    var title: String {
        rawValue.capitalized
    }

    var shortBlurb: String {
        switch self {
        case .warfare: return "Direct combat and armor"
        case .scholarship: return "Cards and tactical depth"
        case .deception: return "Stealth and misdirection"
        case .leadership: return "Party buffs and support"
        case .enchantment: return "Magic and elemental power"
        case .craftsmanship: return "Tools, repairs, and gadgets"
        }
    }

    var masteryTitle: String {
        switch self {
        case .warfare: return "Battle Fury"
        case .scholarship: return "Expanded Theory"
        case .deception: return "Quiet Footing"
        case .leadership: return "Rallying Presence"
        case .enchantment: return "Focused Arcana"
        case .craftsmanship: return "Field Ingenuity"
        }
    }

    var masteryBlurb: String {
        switch self {
        case .warfare: return "+2 damage on attacks and Blade Burst."
        case .scholarship: return "+1 card slot."
        case .deception: return "Enemy counterattacks deal 1 less damage."
        case .leadership: return "Resting at camp heals 4 more HP."
        case .enchantment: return "Arcane Pulse deals 2 extra damage."
        case .craftsmanship: return "Using supplies heals 2 more HP."
        }
    }
}

enum MapLayer: String, CaseIterable, Codable, Identifiable {
    case outerRuins
    case floodedHall
    case innerSanctum

    var id: String { rawValue }

    var title: String {
        switch self {
        case .outerRuins: return "Outer Ruins"
        case .floodedHall: return "Flooded Hall"
        case .innerSanctum: return "Inner Sanctum"
        }
    }

    var flavor: String {
        switch self {
        case .outerRuins: return "Cracked stones and broken sentries mark the first approach."
        case .floodedHall: return "Cold water and echoing chambers make every step count."
        case .innerSanctum: return "The air tightens around the old throne and its defenses."
        }
    }
}

enum CardEffect: String, CaseIterable, Codable, Identifiable {
    case bladeBurst
    case shieldChant
    case shadowSlip
    case fieldMend
    case arcanePulse
    case tinkersEdge

    var id: String { rawValue }

    var title: String {
        switch self {
        case .bladeBurst: return "Blade Burst"
        case .shieldChant: return "Shield Chant"
        case .shadowSlip: return "Shadow Slip"
        case .fieldMend: return "Field Mend"
        case .arcanePulse: return "Arcane Pulse"
        case .tinkersEdge: return "Tinker's Edge"
        }
    }

    var domain: Domain {
        switch self {
        case .bladeBurst: return .warfare
        case .shieldChant: return .leadership
        case .shadowSlip: return .deception
        case .fieldMend: return .craftsmanship
        case .arcanePulse: return .enchantment
        case .tinkersEdge: return .craftsmanship
        }
    }

    var blurb: String {
        switch self {
        case .bladeBurst: return "A hard strike that punches through armor."
        case .shieldChant: return "Reinforce the party before the enemy answer."
        case .shadowSlip: return "Exploit a gap and soften the next hit."
        case .fieldMend: return "Repair wounds and keep the run alive."
        case .arcanePulse: return "Flood the enemy with raw magical force."
        case .tinkersEdge: return "Convert supplies into a sharp tactical advantage."
        }
    }
}

struct Card: Identifiable, Codable, Equatable {
    let id = UUID()
    let effect: CardEffect
}

struct DomainGain: Codable, Equatable {
    var memberIndex: Int
    var domain: Domain
}

enum RewardKind: String, Codable, Equatable, Identifiable {
    case domainGain
    case cardReward
    case supplyBoost

    var id: String { rawValue }
}

struct RewardOption: Identifiable, Codable, Equatable {
    let id = UUID()
    let title: String
    let details: String
    let kind: RewardKind
}

struct PartyMember: Identifiable, Codable, Equatable {
    let id = UUID()
    var name: String
    var domains: [Domain: Int]
    var equippedCards: [Card]
    var masterDomain: Domain?
    var masteredDomains: Set<Domain> = []

    enum CodingKeys: String, CodingKey {
        case id
        case name
        case domains
        case equippedCards
        case masterDomain
        case masteredDomains
    }

    func value(for domain: Domain) -> Int {
        domains[domain, default: 0]
    }

    func hasMastered(_ domain: Domain) -> Bool {
        masteredDomains.contains(domain) || masterDomain == domain
    }

    var cardSlots: Int {
        let masteryBonus = hasMastered(.scholarship) ? 1 : 0
        return max(1, min(4, 1 + value(for: .scholarship) / 3 + masteryBonus))
    }

    init(id: UUID = UUID(), name: String, domains: [Domain : Int], equippedCards: [Card], masterDomain: Domain?, masteredDomains: Set<Domain> = []) {
        self.id = id
        self.name = name
        self.domains = domains
        self.equippedCards = equippedCards
        self.masterDomain = masterDomain
        self.masteredDomains = masteredDomains
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        name = try container.decode(String.self, forKey: .name)
        domains = try container.decode([Domain: Int].self, forKey: .domains)
        equippedCards = try container.decode([Card].self, forKey: .equippedCards)
        masterDomain = try container.decodeIfPresent(Domain.self, forKey: .masterDomain)
        masteredDomains = try container.decodeIfPresent(Set<Domain>.self, forKey: .masteredDomains) ?? []
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(name, forKey: .name)
        try container.encode(domains, forKey: .domains)
        try container.encode(equippedCards, forKey: .equippedCards)
        try container.encodeIfPresent(masterDomain, forKey: .masterDomain)
        try container.encode(masteredDomains, forKey: .masteredDomains)
    }
}

struct EncounterOption: Identifiable, Codable, Equatable {
    let id = UUID()
    let title: String
    let domain: Domain
    let difficulty: Int
    let rewardText: String
    let failureText: String
}

struct EncounterNode: Identifiable, Codable, Equatable {
    let id = UUID()
    let title: String
    let flavor: String
    let options: [EncounterOption]
}

struct Enemy: Identifiable, Codable, Equatable {
    let id = UUID()
    let name: String
    let hp: Int
    let attack: Int
    let defense: Int
    let weakness: Domain
}

struct GameSnapshot: Codable {
    var screen: Screen
    var selectedMemberIndex: Int
    var selectedCardIndex: Int
    var message: String
    var currentEncounter: EncounterNode?
    var currentEnemy: Enemy?
    var currentOption: EncounterOption?
    var rewardText: String
    var lastRoll: Int
    var combatPhase: CombatPhase
    var enemyHP: Int
    var partyHP: Int
    var combatLog: String
    var rewardChoices: [RewardOption]
    var pendingDomainGain: DomainGain?
    var supplyCharges: Int
    var mapLayer: MapLayer
    var cardStash: [Card]
    var party: [PartyMember]

    enum CodingKeys: String, CodingKey {
        case screen
        case selectedMemberIndex
        case selectedCardIndex
        case message
        case currentEncounter
        case currentEnemy
        case currentOption
        case rewardText
        case lastRoll
        case combatPhase
        case enemyHP
        case partyHP
        case combatLog
        case rewardChoices
        case pendingDomainGain
        case supplyCharges
        case mapLayer
        case cardStash
        case party
    }

    init(
        screen: Screen,
        selectedMemberIndex: Int,
        selectedCardIndex: Int,
        message: String,
        currentEncounter: EncounterNode?,
        currentEnemy: Enemy?,
        currentOption: EncounterOption?,
        rewardText: String,
        lastRoll: Int,
        combatPhase: CombatPhase,
        enemyHP: Int,
        partyHP: Int,
        combatLog: String,
        rewardChoices: [RewardOption] = [],
        pendingDomainGain: DomainGain?,
        supplyCharges: Int,
        mapLayer: MapLayer,
        cardStash: [Card],
        party: [PartyMember]
    ) {
        self.screen = screen
        self.selectedMemberIndex = selectedMemberIndex
        self.selectedCardIndex = selectedCardIndex
        self.message = message
        self.currentEncounter = currentEncounter
        self.currentEnemy = currentEnemy
        self.currentOption = currentOption
        self.rewardText = rewardText
        self.lastRoll = lastRoll
        self.combatPhase = combatPhase
        self.enemyHP = enemyHP
        self.partyHP = partyHP
        self.combatLog = combatLog
        self.rewardChoices = rewardChoices
        self.pendingDomainGain = pendingDomainGain
        self.supplyCharges = supplyCharges
        self.mapLayer = mapLayer
        self.cardStash = cardStash
        self.party = party
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        screen = try container.decode(Screen.self, forKey: .screen)
        selectedMemberIndex = try container.decode(Int.self, forKey: .selectedMemberIndex)
        selectedCardIndex = try container.decode(Int.self, forKey: .selectedCardIndex)
        message = try container.decode(String.self, forKey: .message)
        currentEncounter = try container.decodeIfPresent(EncounterNode.self, forKey: .currentEncounter)
        currentEnemy = try container.decodeIfPresent(Enemy.self, forKey: .currentEnemy)
        currentOption = try container.decodeIfPresent(EncounterOption.self, forKey: .currentOption)
        rewardText = try container.decode(String.self, forKey: .rewardText)
        lastRoll = try container.decode(Int.self, forKey: .lastRoll)
        combatPhase = try container.decode(CombatPhase.self, forKey: .combatPhase)
        enemyHP = try container.decode(Int.self, forKey: .enemyHP)
        partyHP = try container.decode(Int.self, forKey: .partyHP)
        combatLog = try container.decode(String.self, forKey: .combatLog)
        rewardChoices = try container.decodeIfPresent([RewardOption].self, forKey: .rewardChoices) ?? []
        pendingDomainGain = try container.decodeIfPresent(DomainGain.self, forKey: .pendingDomainGain)
        supplyCharges = try container.decode(Int.self, forKey: .supplyCharges)
        mapLayer = try container.decode(MapLayer.self, forKey: .mapLayer)
        cardStash = try container.decode([Card].self, forKey: .cardStash)
        party = try container.decode([PartyMember].self, forKey: .party)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(screen, forKey: .screen)
        try container.encode(selectedMemberIndex, forKey: .selectedMemberIndex)
        try container.encode(selectedCardIndex, forKey: .selectedCardIndex)
        try container.encode(message, forKey: .message)
        try container.encodeIfPresent(currentEncounter, forKey: .currentEncounter)
        try container.encodeIfPresent(currentEnemy, forKey: .currentEnemy)
        try container.encodeIfPresent(currentOption, forKey: .currentOption)
        try container.encode(rewardText, forKey: .rewardText)
        try container.encode(lastRoll, forKey: .lastRoll)
        try container.encode(combatPhase, forKey: .combatPhase)
        try container.encode(enemyHP, forKey: .enemyHP)
        try container.encode(partyHP, forKey: .partyHP)
        try container.encode(combatLog, forKey: .combatLog)
        try container.encode(rewardChoices, forKey: .rewardChoices)
        try container.encodeIfPresent(pendingDomainGain, forKey: .pendingDomainGain)
        try container.encode(supplyCharges, forKey: .supplyCharges)
        try container.encode(mapLayer, forKey: .mapLayer)
        try container.encode(cardStash, forKey: .cardStash)
        try container.encode(party, forKey: .party)
    }
}