import SwiftUI

enum Screen: String, Codable, Equatable {
    case title
    case exploration
    case cards
    case camp
    case interaction
    case combat
    case rewards
    case progression
    case ending
}

enum CombatPhase: String, Codable, Equatable {
    case playerTurn
    case enemyTurn
    case victory
    case defeat
}

final class GameState: ObservableObject {
    private static let saveKey = "masterhood.save.v2"
    @Published var lastDamage: Int = 0
    @Published var showDamagePopup: Bool = false
    private static let startingCardStash: [Card] = [
        Card(effect: .bladeBurst),
        Card(effect: .shieldChant),
        Card(effect: .shadowSlip),
        Card(effect: .fieldMend),
        Card(effect: .arcanePulse)
    ]
    private static let startingParty: [PartyMember] = [
        PartyMember(
            name: "Ellio",
            domains: [.warfare: 5, .leadership: 2, .scholarship: 1],
            equippedCards: [
                Card(effect: .bladeBurst),
                Card(effect: .shieldChant)
            ],
            masterDomain: nil
        ),
        PartyMember(
            name: "Lilas",
            domains: [.scholarship: 5, .enchantment: 3, .craftsmanship: 2],
            equippedCards: [
                Card(effect: .arcanePulse),
                Card(effect: .fieldMend),
                Card(effect: .tinkersEdge)
            ],
            masterDomain: nil
        ),
        PartyMember(
            name: "Guide",
            domains: [.deception: 4, .craftsmanship: 4, .leadership: 1],
            equippedCards: [
                Card(effect: .shadowSlip)
            ],
            masterDomain: nil
        )
    ]
    private let rollValue: (ClosedRange<Int>) -> Int
    private let coinFlipValue: () -> Bool

    @Published var screen: Screen = .title
    @Published var selectedMemberIndex: Int = 0
    @Published var selectedCardIndex: Int = 0
    @Published var message: String = "Explore the ruins and grow toward Masterhood."
    @Published var currentEncounter: EncounterNode?
    @Published var currentEnemy: Enemy?
    @Published var currentOption: EncounterOption?
    @Published var rewardText: String = ""
    @Published var lastRoll: Int = 0
    @Published var combatPhase: CombatPhase = .playerTurn
    @Published var enemyHP: Int = 0
    @Published var partyHP: Int = 24
    @Published var combatLog: String = "Take your turn."
    @Published var rewardChoices: [RewardOption] = []
    @Published var pendingDomainGain: DomainGain?
    @Published var supplyCharges: Int = 1
    @Published var mapLayer: MapLayer = .outerRuins
    @Published var cardStash: [Card] = startingCardStash

    @Published var party: [PartyMember] = startingParty

    init(
        loadSavedGame: Bool = true,
        roll: @escaping (ClosedRange<Int>) -> Int = { Int.random(in: $0) },
        coinFlip: @escaping () -> Bool = { Bool.random() }
    ) {
        self.rollValue = roll
        self.coinFlipValue = coinFlip
        if loadSavedGame, let snapshot = Self.loadSnapshot() {
            restore(from: snapshot)
        }
    }

    private let encounterByLayer: [MapLayer: [EncounterNode]] = [
        .outerRuins: [
            EncounterNode(
                title: "Bear Trap",
                flavor: "A rusted trap blocks the old path through the ruins.",
                options: [
                    EncounterOption(
                        title: "Disarm it carefully",
                        domain: .craftsmanship,
                        difficulty: 4,
                        rewardText: "You recover a salvaged card.",
                        failureText: "The mechanism snaps and you lose time."
                    ),
                    EncounterOption(
                        title: "Trigger it from range",
                        domain: .warfare,
                        difficulty: 5,
                        rewardText: "You clear the route cleanly.",
                        failureText: "The trap bites your footing."
                    )
                ]
            ),
            EncounterNode(
                title: "Ancient Tablet",
                flavor: "Symbols flicker under the dust.",
                options: [
                    EncounterOption(
                        title: "Interpret the runes",
                        domain: .scholarship,
                        difficulty: 4,
                        rewardText: "You learn a hidden route.",
                        failureText: "The meaning slips away."
                    ),
                    EncounterOption(
                        title: "Channel the residue",
                        domain: .enchantment,
                        difficulty: 5,
                        rewardText: "You awaken a dormant blessing.",
                        failureText: "The magic scatters."
                    )
                ]
            )
        ],
        .floodedHall: [
            EncounterNode(
                title: "Locked Reliquary",
                flavor: "A sealed chamber hums with old authority.",
                options: [
                    EncounterOption(
                        title: "Pick the lock",
                        domain: .craftsmanship,
                        difficulty: 5,
                        rewardText: "The reliquary opens and reveals supplies.",
                        failureText: "The lock snaps back with a harsh clack."
                    ),
                    EncounterOption(
                        title: "Command the seal",
                        domain: .leadership,
                        difficulty: 6,
                        rewardText: "The seal yields to your will.",
                        failureText: "The chamber ignores the attempt."
                    )
                ]
            ),
            EncounterNode(
                title: "Flooded Bridge",
                flavor: "Cold water rushes under a brittle crossing.",
                options: [
                    EncounterOption(
                        title: "Stabilize the span",
                        domain: .craftsmanship,
                        difficulty: 5,
                        rewardText: "You secure a safer route.",
                        failureText: "The bridge shudders and splinters."
                    ),
                    EncounterOption(
                        title: "Slip through unseen",
                        domain: .deception,
                        difficulty: 5,
                        rewardText: "You bypass a lurking threat.",
                        failureText: "The water exposes your movement."
                    )
                ]
            )
        ],
        .innerSanctum: [
            EncounterNode(
                title: "Crown Sigil",
                flavor: "The throne chamber tests those who claim it.",
                options: [
                    EncounterOption(
                        title: "Decode the seal",
                        domain: .scholarship,
                        difficulty: 6,
                        rewardText: "The sigil bends to your understanding.",
                        failureText: "The sigil remains sealed."
                    ),
                    EncounterOption(
                        title: "Break the claim",
                        domain: .warfare,
                        difficulty: 7,
                        rewardText: "You crack the chamber's hold.",
                        failureText: "The chamber resists your force."
                    )
                ]
            )
        ]
    ]

    let enemy = Enemy(name: "Ruin Warden", hp: 18, attack: 4, defense: 2, weakness: .deception)
    let bossEnemy = Enemy(name: "Ancestral Regent", hp: 24, attack: 5, defense: 3, weakness: .scholarship)

    var activeMember: PartyMember {
        party[selectedMemberIndex]
    }

    func masterySummary(for member: PartyMember) -> String? {
        guard let domain = member.masterDomain else { return nil }
        let masteredCount = member.masteredDomains.isEmpty ? 1 : member.masteredDomains.count
        let masteredList = member.masteredDomains.isEmpty
            ? domain.title
            : member.masteredDomains.map(\.title).sorted().joined(separator: ", ")
        return "\(domain.masteryTitle): \(domain.masteryBlurb) (\(masteredCount) mastered: \(masteredList))"
    }

    private func warfareMasterBonus(for member: PartyMember) -> Int {
        member.hasMastered(.warfare) ? 2 : 0
    }

    private func deceptionMitigation(for member: PartyMember) -> Int {
        member.hasMastered(.deception) ? 1 : 0
    }

    private func leadershipRestBonus(for member: PartyMember) -> Int {
        member.hasMastered(.leadership) ? 4 : 0
    }

    private func craftsmanshipSupplyBonus(for member: PartyMember) -> Int {
        member.hasMastered(.craftsmanship) ? 2 : 0
    }

    private func enchantmentPulseBonus(for member: PartyMember) -> Int {
        member.hasMastered(.enchantment) ? 2 : 0
    }

    private func recordMastery(for memberIndex: Int, domain: Domain) {
        var member = party[memberIndex]
        member.masterDomain = domain
        member.masteredDomains.insert(domain)
        party[memberIndex] = member
    }

    private var masteredDomains: Set<Domain> {
        Set(party.flatMap { member -> [Domain] in
            if !member.masteredDomains.isEmpty {
                return Array(member.masteredDomains)
            }
            if let masterDomain = member.masterDomain {
                return [masterDomain]
            }
            return []
        })
    }

    private var isMasterhoodComplete: Bool {
        masteredDomains.count == Domain.allCases.count
    }

    private func updateEndgameIfNeeded() {
        guard isMasterhoodComplete else { return }
        screen = .ending
        message = "Masterhood achieved. The ruins yield their final lesson."
        currentEncounter = nil
        currentEnemy = nil
        currentOption = nil
        rewardChoices = []
        rewardText = "The full circle of mastery is complete."
    }

    func startGame() {
        party = Self.startingParty
        cardStash = Self.startingCardStash
        mapLayer = .outerRuins
        currentEncounter = nil
        currentEnemy = nil
        currentOption = nil
        rewardText = ""
        rewardChoices = []
        lastRoll = 0
        combatPhase = .playerTurn
        enemyHP = 0
        partyHP = 24
        combatLog = "Take your turn."
        pendingDomainGain = nil
        supplyCharges = 1
        selectedCardIndex = 0
        screen = .exploration
        message = "You enter the Ruins of Old Pass."
        persist()
    }

    func pickEncounter() {
        currentEncounter = encounterByLayer[mapLayer]?.randomElement()
        screen = .interaction
        message = currentEncounter?.title ?? "You found something interesting."
        persist()
    }

    func openCardManager() {
        screen = .cards
        message = "Manage the party's loadouts."
        persist()
    }

    func openCamp() {
        screen = .camp
        message = "Set up camp and spend supplies."
        persist()
    }

    func advanceMapLayer() {
        guard let nextIndex = MapLayer.allCases.firstIndex(of: mapLayer).map({ $0 + 1 }),
              nextIndex < MapLayer.allCases.count else { return }
        mapLayer = MapLayer.allCases[nextIndex]
        currentEncounter = nil
        message = "\(mapLayer.title): \(mapLayer.flavor)"
        persist()
    }

    func chooseOption(_ option: EncounterOption) {
        currentOption = option
        let roll = rollValue(1...6)
        lastRoll = roll
        let member = activeMember
        let score = roll + member.value(for: option.domain)
        let success = score >= option.difficulty + 3

        rewardText = success ? option.rewardText : option.failureText
        pendingDomainGain = (memberIndex: selectedMemberIndex, domain: option.domain)

        if success {
            if coinFlipValue() {
                beginCombat(enemy: coinFlipValue() ? bossEnemy : enemy)
                message = currentEnemy.map { "\($0.name) emerges." } ?? "An enemy emerges."
            } else {
                prepareRewards(preferredDomain: option.domain)
                screen = .rewards
                message = "The encounter resolves."
            }
        } else {
            prepareRewards(preferredDomain: option.domain)
            screen = .rewards
            message = "The attempt fails, but the story continues."
        }

        persist()
    }

    func beginCombat(enemy encounterEnemy: Enemy? = nil) {
        let chosenEnemy = encounterEnemy ?? self.enemy
        currentEnemy = chosenEnemy
        enemyHP = chosenEnemy.hp
        partyHP = 24
        supplyCharges = 1
        selectedCardIndex = 0
        combatPhase = .playerTurn
        combatLog = "\(chosenEnemy.name) steps forward."
        screen = .combat
        message = "Turn-based combat begins."
        persist()
    }

    func attackEnemy() {
        guard currentEnemy != nil, combatPhase == .playerTurn else { return }
        let roll = rollValue(1...6)
        lastRoll = roll
        let member = activeMember
        let enemy = currentEnemy ?? self.enemy
        let domainPressure = member.value(for: enemy.weakness) / 3
        let damage = max(1, roll + member.value(for: .warfare) / 2 + domainPressure + warfareMasterBonus(for: member) - enemy.defense)
        enemyHP -= damage
        combatLog = "\(member.name) deals \(damage) damage to \(enemy.name)."
        lastDamage = damage
        showDamagePopup = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            self.showDamagePopup = false
        }

        if enemyHP <= 0 {
            combatPhase = .victory
            rewardText = "The Ruin Warden falls. The path opens."
            prepareRewards(preferredDomain: currentOption?.domain ?? currentEnemy?.weakness)
            screen = .rewards
            persist()
            return
        }

        enemyTurn()
        persist()
    }

    func defend() {
        guard combatPhase == .playerTurn else { return }
        combatLog = "\(activeMember.name) braces for impact."
        enemyTurn(reducedDamage: true)
        persist()
    }

    func useSupply() {
        guard combatPhase == .playerTurn, supplyCharges > 0 else { return }
        supplyCharges -= 1
        let heal = 4 + activeMember.value(for: .leadership) / 2 + craftsmanshipSupplyBonus(for: activeMember)
        partyHP = min(24, partyHP + heal)
        combatLog = "\(activeMember.name) rallies the party and restores \(heal) HP."
        enemyTurn(reducedDamage: true)
        persist()
    }

    func playCard(_ card: Card) {
        guard combatPhase == .playerTurn else { return }
        let member = activeMember
        var enemyResponded = false

        switch card.effect {
        case .bladeBurst:
            let damage = max(2, rollValue(1...6) + member.value(for: .warfare) + warfareMasterBonus(for: member) - (currentEnemy?.defense ?? 0))
            enemyHP -= damage
            combatLog = "\(member.name) slashes with \(card.effect.title) for \(damage) damage."
            lastDamage = damage
            showDamagePopup = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                self.showDamagePopup = false
            }
        case .shieldChant:
            partyHP = min(24, partyHP + 3 + member.value(for: .leadership) / 2)
            combatLog = "\(member.name) sings up a shielded stance."
            enemyTurn(reducedDamage: true)
            enemyResponded = true
        case .shadowSlip:
            let damage = max(1, rollValue(1...6) + member.value(for: .deception) - (currentEnemy?.defense ?? 0))
            enemyHP -= damage
            combatLog = "\(member.name) slips around the guard for \(damage) damage."
            lastDamage = damage
            showDamagePopup = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                self.showDamagePopup = false
            }
        case .fieldMend:
            partyHP = min(24, partyHP + 5)
            supplyCharges = min(2, supplyCharges + 1)
            combatLog = "\(member.name) patches the party and restores supplies."
            enemyTurn(reducedDamage: true)
            enemyResponded = true
        case .arcanePulse:
            let damage = max(2, rollValue(1...6) + member.value(for: .enchantment) + enchantmentPulseBonus(for: member) - (currentEnemy?.defense ?? 0))
            enemyHP -= damage
            combatLog = "\(member.name) releases a pulse of power for \(damage) damage."
            lastDamage = damage
            showDamagePopup = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                self.showDamagePopup = false
            }
        case .tinkersEdge:
            let damage = max(1, rollValue(1...6) + member.value(for: .craftsmanship) / 2)
            enemyHP -= damage
            supplyCharges = min(2, supplyCharges + 1)
            combatLog = "\(member.name) rigs a clever strike for \(damage) damage."
            lastDamage = damage
            showDamagePopup = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                self.showDamagePopup = false
            }
        }

        if enemyHP <= 0 {
            combatPhase = .victory
            rewardText = "\(currentEnemy?.name ?? "The enemy") is overcome."
            screen = .rewards
        } else if !enemyResponded {
            enemyTurn()
        }

        persist()
    }

    func switchMember() {
        selectedMemberIndex = (selectedMemberIndex + 1) % party.count
        selectedCardIndex = 0
        persist()
    }

    func equipCard(_ card: Card) {
        let memberIndex = selectedMemberIndex
        guard cardStash.contains(card), party[memberIndex].equippedCards.count < party[memberIndex].cardSlots else {
            return
        }

        party[memberIndex].equippedCards.append(card)
        cardStash.removeAll { $0 == card }
        persist()
    }

    func unequipCard(_ card: Card) {
        let memberIndex = selectedMemberIndex
        guard let cardIndex = party[memberIndex].equippedCards.firstIndex(of: card) else { return }

        party[memberIndex].equippedCards.remove(at: cardIndex)
        cardStash.append(card)
        persist()
    }

    func trainAtCamp(_ domain: Domain) {
        guard supplyCharges > 0 else { return }
        supplyCharges -= 1

        var member = party[selectedMemberIndex]
        var value = member.domains[domain, default: 0]
        value = min(value + 1, 10)
        member.domains[domain] = value
        if value == 10 {
            recordMastery(for: selectedMemberIndex, domain: domain)
            member = party[selectedMemberIndex]
        }
        party[selectedMemberIndex] = member
        rewardText = value == 10 ? "\(member.name) becomes Master of \(domain.title)." : "\(member.name) trains in \(domain.title)."
        updateEndgameIfNeeded()
        persist()
    }

    func restAtCamp() {
        guard supplyCharges > 0 else { return }
        supplyCharges -= 1
        let heal = 8 + leadershipRestBonus(for: activeMember)
        partyHP = min(24, partyHP + heal)
        rewardText = "The party rests and recovers \(heal) HP."
        persist()
    }

    private func enemyTurn(reducedDamage: Bool = false) {
        guard let enemy = currentEnemy else { return }
        combatPhase = .enemyTurn

        let roll = rollValue(1...6)
        lastRoll = roll
        let mitigation = (reducedDamage ? 2 : 0) + deceptionMitigation(for: activeMember)
        let damage = max(1, enemy.attack + roll / 2 - mitigation)
        partyHP -= damage
        combatLog = "\(enemy.name) strikes back for \(damage) damage."

        if partyHP <= 0 {
            combatPhase = .defeat
            rewardText = "The party is overwhelmed."
            prepareRewards(preferredDomain: currentOption?.domain ?? currentEnemy?.weakness)
            screen = .rewards
        } else {
            combatPhase = .playerTurn
        }
    }

    func applyProgression() {
        claimReward(.domainGain)
    }

    func continueExploring() {
        currentEncounter = nil
        currentEnemy = nil
        currentOption = nil
        rewardText = ""
        supplyCharges = 1
        rewardChoices = []
        message = "Choose the next path through the ruins."
        screen = .exploration
        persist()
    }

    func saveGame() {
        persist()
    }

    func clearSave() {
        UserDefaults.standard.removeObject(forKey: Self.saveKey)
    }

    func claimReward(_ kind: RewardKind) {
        switch kind {
        case .domainGain:
            guard let gain = pendingDomainGain else {
                screen = .progression
                rewardChoices = []
                persist()
                return
            }
            var member = party[gain.memberIndex]
            var value = member.domains[gain.domain, default: 0]
            value = min(value + 1, 10)
            member.domains[gain.domain] = value

            if value == 10 {
                recordMastery(for: gain.memberIndex, domain: gain.domain)
                member = party[gain.memberIndex]
            }

            party[gain.memberIndex] = member
            rewardText = value == 10 ? "\(member.name) becomes Master of \(gain.domain.title)." : "\(member.name) grows in \(gain.domain.title)."
            screen = .progression
            updateEndgameIfNeeded()
        case .cardReward:
            let rewardDomain = pendingDomainGain?.domain ?? currentEnemy?.weakness ?? .scholarship
            cardStash.append(Card(effect: rewardCardEffect(for: rewardDomain, isBoss: currentEnemy?.name == bossEnemy.name)))
            rewardText = "A new card joins the stash."
            screen = .progression
        case .supplyBoost:
            supplyCharges = min(3, supplyCharges + 1)
            rewardText = "The party secures extra supplies."
            screen = .exploration
        }

        pendingDomainGain = nil
        rewardChoices = []
        persist()
    }

    private func persist() {
        let snapshot = GameSnapshot(
            screen: screen,
            selectedMemberIndex: selectedMemberIndex,
            selectedCardIndex: selectedCardIndex,
            message: message,
            currentEncounter: currentEncounter,
            currentEnemy: currentEnemy,
            currentOption: currentOption,
            rewardText: rewardText,
            lastRoll: lastRoll,
            combatPhase: combatPhase,
            enemyHP: enemyHP,
            partyHP: partyHP,
            combatLog: combatLog,
            rewardChoices: rewardChoices,
            pendingDomainGain: pendingDomainGain,
            supplyCharges: supplyCharges,
            mapLayer: mapLayer,
            cardStash: cardStash,
            party: party
        )

        if let data = try? JSONEncoder().encode(snapshot) {
            UserDefaults.standard.set(data, forKey: Self.saveKey)
        }
    }

    private static func loadSnapshot() -> GameSnapshot? {
        guard let data = UserDefaults.standard.data(forKey: saveKey) else { return nil }
        return try? JSONDecoder().decode(GameSnapshot.self, from: data)
    }

    private func restore(from snapshot: GameSnapshot) {
        screen = snapshot.screen
        selectedMemberIndex = snapshot.selectedMemberIndex
        selectedCardIndex = snapshot.selectedCardIndex
        message = snapshot.message
        currentEncounter = snapshot.currentEncounter
        currentEnemy = snapshot.currentEnemy
        currentOption = snapshot.currentOption
        rewardText = snapshot.rewardText
        lastRoll = snapshot.lastRoll
        combatPhase = snapshot.combatPhase
        enemyHP = snapshot.enemyHP
        partyHP = snapshot.partyHP
        combatLog = snapshot.combatLog
        rewardChoices = snapshot.rewardChoices
        pendingDomainGain = snapshot.pendingDomainGain
        supplyCharges = snapshot.supplyCharges
        mapLayer = snapshot.mapLayer
        cardStash = snapshot.cardStash
        party = snapshot.party
        updateEndgameIfNeeded()
    }

    private func prepareRewards(preferredDomain: Domain?) {
        let domain = preferredDomain ?? (activeMember.value(for: .scholarship) >= 5 ? .scholarship : .warfare)
        let isBoss = currentEnemy?.name == bossEnemy.name
        let cardTitle = isBoss ? "Take a Relic Card" : "Take a New Card"
        let supplyTitle = isBoss ? "Stock Supplies" : "Take Supplies"
        rewardChoices = [
            RewardOption(
                title: "Train \(domain.title)",
                details: "Increase the active reward domain by 1.",
                kind: .domainGain
            ),
            RewardOption(
                title: cardTitle,
                details: isBoss ? "Add a stronger tactical card to the stash." : "Add a tactical card to the stash.",
                kind: .cardReward
            ),
            RewardOption(
                title: supplyTitle,
                details: isBoss ? "Gain one supply charge and push deeper." : "Gain one supply charge.",
                kind: .supplyBoost
            )
        ]
    }

    private func rewardCardEffect(for domain: Domain, isBoss: Bool) -> CardEffect {
        if isBoss {
            switch domain {
            case .warfare: return .bladeBurst
            case .scholarship: return .arcanePulse
            case .deception: return .shadowSlip
            case .leadership: return .shieldChant
            case .enchantment: return .arcanePulse
            case .craftsmanship: return .fieldMend
            }
        }

        switch domain {
        case .warfare: return .bladeBurst
        case .scholarship: return .arcanePulse
        case .deception: return .shadowSlip
        case .leadership: return .shieldChant
        case .enchantment: return .arcanePulse
        case .craftsmanship: return .tinkersEdge
        }
    }
}