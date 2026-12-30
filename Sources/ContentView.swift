import SwiftUI
import AVFoundation

struct ContentView: View {
    @EnvironmentObject private var game: GameState

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(red: 0.1, green: 0.05, blue: 0.15), Color(red: 0.25, green: 0.15, blue: 0.35)],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack(spacing: 16) {
                header

                switch game.screen {
                case .title:
                    titleScreen
                case .exploration:
                    explorationScreen
                case .cards:
                    cardsScreen
                case .camp:
                    campScreen
                case .interaction:
                    interactionScreen
                case .combat:
                    combatScreen
                case .rewards:
                    rewardsScreen
                case .progression:
                    progressionScreen
                case .ending:
                    endingScreen
                }
            }
            .padding()
        }
    }

    private var header: some View {
        VStack(spacing: 8) {
            Text("Masterhood")
                .font(.system(size: 34, weight: .heavy, design: .rounded))
                .foregroundStyle(.white)
                .shadow(color: .purple.opacity(0.8), radius: 5, x: 0, y: 3)
            Text(game.message)
                .font(.system(size: 15, weight: .medium, design: .rounded))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 8)
    }

    private var titleScreen: some View {
        VStack(spacing: 18) {
            card {
                Text("A party adventure about mastering six domains and surviving the ruins.")
                    .font(.system(size: 18, weight: .semibold, design: .rounded))
                    .multilineTextAlignment(.center)
                Text("The first playable slice focuses on exploration, domain choices, and turn-based combat.")
                    .font(.system(size: 15, design: .rounded))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }

            Button("Start") {
                game.startGame()
            }
            .buttonStyle(PrimaryButtonStyle())
        }
    }

    private var explorationScreen: some View {
        VStack(spacing: 14) {
            card {
                Text(game.mapLayer.title)
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                Text(game.mapLayer.flavor)
                    .foregroundStyle(.secondary)
                    .font(.system(size: 15, design: .rounded))
            }

            partyRow

            card {
                Text("Current Path")
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                Text("Move through a tiny fogged map and trigger an encounter.")
                    .foregroundStyle(.secondary)
                    .font(.system(size: 15, design: .rounded))
            }

            Button("Find an Encounter") {
                game.pickEncounter()
            }
            .buttonStyle(PrimaryButtonStyle())

            Button("Push Deeper") {
                game.advanceMapLayer()
            }
            .buttonStyle(SecondaryButtonStyle())

            Button("Manage Cards") {
                game.openCardManager()
            }
            .buttonStyle(SecondaryButtonStyle())

            Button("Set Up Camp") {
                game.openCamp()
            }
            .buttonStyle(SecondaryButtonStyle())

            Button("Switch Active Character") {
                game.switchMember()
            }
            .buttonStyle(SecondaryButtonStyle())
        }
    }

    private var campScreen: some View {
        VStack(spacing: 14) {
            card {
                Text("Camp")
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                Text("Spend supplies to train a domain or recover the party before pushing deeper.")
                    .foregroundStyle(.secondary)
                    .font(.system(size: 15, design: .rounded))
            }

            partyRow

            card {
                let member = game.party[game.selectedMemberIndex]
                Text(member.name)
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                if let mastery = game.masterySummary(for: member) {
                    Text(mastery)
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundStyle(.secondary)
                }
                Text("Supplies: \(game.supplyCharges)")
                    .font(.system(size: 13, design: .rounded))
                    .foregroundStyle(.secondary)
                Text("Party HP: \(game.partyHP)")
                    .font(.system(size: 13, design: .rounded))
                    .foregroundStyle(.secondary)
            }

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 140), spacing: 8)], spacing: 8) {
                ForEach(Domain.allCases) { domain in
                    Button {
                        game.trainAtCamp(domain)
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Train \(domain.title)")
                                .font(.system(size: 16, weight: .semibold, design: .rounded))
                            Text("Improve the active member's \(domain.title.lowercased()) by 1.")
                                .font(.system(size: 12, design: .rounded))
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .buttonStyle(ChoiceButtonStyle())
                    .disabled(game.supplyCharges == 0)
                }
            }

            Button("Rest Party") {
                game.restAtCamp()
            }
            .buttonStyle(PrimaryButtonStyle())
            .disabled(game.supplyCharges == 0)

            HStack(spacing: 10) {
                Button("Back to Explore") {
                    game.continueExploring()
                }
                .buttonStyle(PrimaryButtonStyle())

                Button("Next Member") {
                    game.switchMember()
                }
                .buttonStyle(SecondaryButtonStyle())
            }
        }
    }

    private var cardsScreen: some View {
        VStack(spacing: 14) {
            card {
                Text("Card Manager")
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                Text("Equip cards to the active character. Scholarship raises the slot limit.")
                    .foregroundStyle(.secondary)
                    .font(.system(size: 15, design: .rounded))
            }

            partyRow

            card {
                let member = game.party[game.selectedMemberIndex]
                Text(member.name)
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                Text("Slots: \(member.equippedCards.count)/\(member.cardSlots)")
                    .font(.system(size: 13, design: .rounded))
                    .foregroundStyle(.secondary)

                if member.equippedCards.isEmpty {
                    Text("No cards equipped.")
                        .font(.system(size: 14, design: .rounded))
                        .foregroundStyle(.secondary)
                } else {
                    VStack(spacing: 8) {
                        ForEach(member.equippedCards) { card in
                            Button {
                                game.unequipCard(card)
                            } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(card.effect.title)
                                            .font(.system(size: 16, weight: .semibold, design: .rounded))
                                        Text(card.effect.blurb)
                                            .font(.system(size: 13, design: .rounded))
                                            .foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    Text("Unequip")
                                        .font(.system(size: 13, weight: .bold, design: .rounded))
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                            }
                            .buttonStyle(ChoiceButtonStyle())
                        }
                    }
                }
            }

            card {
                Text("Card Stash")
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                if game.cardStash.isEmpty {
                    Text("No spare cards yet.")
                        .font(.system(size: 14, design: .rounded))
                        .foregroundStyle(.secondary)
                } else {
                    VStack(spacing: 8) {
                        ForEach(game.cardStash) { card in
                            Button {
                                game.equipCard(card)
                            } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(card.effect.title)
                                            .font(.system(size: 16, weight: .semibold, design: .rounded))
                                        Text("\(card.effect.domain.title): \(card.effect.blurb)")
                                            .font(.system(size: 13, design: .rounded))
                                            .foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    Text("Equip")
                                        .font(.system(size: 13, weight: .bold, design: .rounded))
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                            }
                            .buttonStyle(ChoiceButtonStyle())
                            .disabled(game.party[game.selectedMemberIndex].equippedCards.count >= game.party[game.selectedMemberIndex].cardSlots)
                        }
                    }
                }
            }

            HStack(spacing: 10) {
                Button("Back to Explore") {
                    game.continueExploring()
                }
                .buttonStyle(PrimaryButtonStyle())

                Button("Next Member") {
                    game.switchMember()
                }
                .buttonStyle(SecondaryButtonStyle())
            }
        }
    }

    private var interactionScreen: some View {
        VStack(spacing: 14) {
            if let encounter = game.currentEncounter {
                card {
                    Text(encounter.title)
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                    Text(encounter.flavor)
                        .foregroundStyle(.secondary)
                        .font(.system(size: 15, design: .rounded))
                        .padding(.top, 4)
                }

                ForEach(encounter.options) { option in
                    Button {
                        game.chooseOption(option)
                    } label: {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(option.title)
                                .font(.system(size: 18, weight: .semibold, design: .rounded))
                            Text("\(option.domain.title) vs \(option.difficulty) | \(option.domain.shortBlurb)")
                                .font(.system(size: 13, design: .rounded))
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .buttonStyle(ChoiceButtonStyle())
                }
            }
        }
    }

    private var combatScreen: some View {
        VStack(spacing: 14) {
            card {
                Text("Turn-Based Combat")
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                Text("Use the active character's domain strengths to survive the fight.")
                    .foregroundStyle(.secondary)
                    .font(.system(size: 15, design: .rounded))
                    .padding(.top, 4)
            }
            .animation(.easeInOut, value: game.combatPhase)

            if let enemy = game.currentEnemy {
                card {
                    HStack {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(enemy.name)
                                .font(.system(size: 20, weight: .bold, design: .rounded))
                                .foregroundStyle(.red)
                            HStack {
                                Text("HP")
                                ProgressView(value: Double(max(0, game.enemyHP)), total: Double(enemy.hp))
                                    .progressViewStyle(LinearProgressViewStyle(tint: .red))
                                    .frame(width: 120)
                                Text("\(max(0, game.enemyHP))/\(enemy.hp)")
                            }
                            Text("Weak to \(enemy.weakness.title)")
                                .font(.system(size: 14, design: .rounded))
                                .foregroundStyle(.yellow)
                                .bold()
                        }
                        Spacer()
                    }
                }
            }

            card {
                ScrollView {
                    Text(game.combatLog)
                        .font(.system(size: 15, weight: .medium, design: .rounded))
                }
                .frame(height: 100)
                if game.showDamagePopup {
                    Text("-\(game.lastDamage)")
                        .font(.system(size: 32, weight: .bold))
                        .foregroundStyle(.red)
                        .transition(.scale.combined(with: .opacity))
                }
                HStack {
                    Text("Party HP: \(max(0, game.partyHP))/24")
                        .font(.system(size: 13, design: .rounded))
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text("Supplies: \(game.supplyCharges)")
                        .font(.system(size: 13, design: .rounded))
                        .foregroundStyle(.secondary)
                }
            }

            if !game.activeMember.equippedCards.isEmpty {
                VStack(spacing: 10) {
                    Text("Active: \(game.activeMember.name)")
                        .font(.headline)
                        .foregroundStyle(.cyan)
                        .padding(.bottom, 4)
                    ForEach(game.activeMember.equippedCards) { card in
                        Button {
                            game.playCard(card)
                        } label: {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(card.effect.title)
                                    .font(.system(size: 16, weight: .bold, design: .rounded))
                                Text("\(card.effect.domain.title): \(card.effect.blurb)")
                                    .font(.system(size: 13, design: .rounded))
                                    .foregroundStyle(.secondary)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .buttonStyle(ChoiceButtonStyle())
                    }
                }
            }

            HStack(spacing: 10) {
                Button("Attack") {
                    game.attackEnemy()
                }
                .buttonStyle(PrimaryButtonStyle())

                Button("Defend") {
                    game.defend()
                }
                .buttonStyle(SecondaryButtonStyle())
            }

            Button("Use Supply") {
                game.useSupply()
            }
            .buttonStyle(SecondaryButtonStyle())
            .disabled(game.supplyCharges == 0)

            Button("Switch Character") {
                game.switchMember()
            }
            .buttonStyle(SecondaryButtonStyle())

            if game.combatPhase == .victory || game.combatPhase == .defeat {
                Button("Resolve Fight") {
                    game.applyProgression()
                }
                .buttonStyle(PrimaryButtonStyle())
                .transition(.scale.combined(with: .opacity))
            }
        }
    }

    private var rewardsScreen: some View {
        VStack(spacing: 14) {
            card {
                Text("Resolution")
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                Text(game.rewardText)
                    .font(.system(size: 16, design: .rounded))
                    .multilineTextAlignment(.center)
                    .padding(.top, 4)
                Text("Roll: \(game.lastRoll)")
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundStyle(.secondary)
                    .padding(.top, 8)
            }

            VStack(spacing: 10) {
                ForEach(game.rewardChoices) { choice in
                    Button {
                        game.claimReward(choice.kind)
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(choice.title)
                                .font(.system(size: 17, weight: .semibold, design: .rounded))
                            Text(choice.details)
                                .font(.system(size: 13, design: .rounded))
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .buttonStyle(ChoiceButtonStyle())
                }
            }

            Button("Skip to Progression") {
                game.applyProgression()
            }
            .buttonStyle(PrimaryButtonStyle())
        }
    }

    private var progressionScreen: some View {
        VStack(spacing: 14) {
            card {
                Text("Progression")
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                Text("The party gets stronger and closer to Masterhood.")
                    .foregroundStyle(.secondary)
                    .font(.system(size: 15, design: .rounded))
            }

            ForEach(game.party.indices, id: \.self) { index in
                let member = game.party[index]
                card {
                    HStack {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(member.name)
                                .font(.system(size: 18, weight: .bold, design: .rounded))
                            if let master = member.masterDomain {
                                Text("Master of \(master.title)")
                                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                                Text("\(master.masteryTitle): \(master.masteryBlurb)")
                                    .font(.system(size: 13, design: .rounded))
                                    .foregroundStyle(.secondary)
                            } else {
                                Text("No Master domain yet")
                                    .font(.system(size: 14, design: .rounded))
                                    .foregroundStyle(.secondary)
                            }
                        }
                        Spacer()
                    }

                    Text("Card Slots: \(member.cardSlots) | Equipped: \(member.equippedCards.count)")
                        .font(.system(size: 13, design: .rounded))
                        .foregroundStyle(.secondary)

                    if !member.equippedCards.isEmpty {
                        VStack(alignment: .leading, spacing: 6) {
                            ForEach(member.equippedCards) { card in
                                Text("- \(card.effect.title) - \(card.effect.domain.title)")
                                    .font(.system(size: 13, design: .rounded))
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }

                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 110), spacing: 8)], spacing: 8) {
                        ForEach(Domain.allCases) { domain in
                            let value = member.value(for: domain)
                            Text("\(domain.title): \(value)")
                                .font(.system(size: 13, weight: .medium, design: .rounded))
                                .padding(.vertical, 8)
                                .frame(maxWidth: .infinity)
                                .background(value == 10 ? Color.green.opacity(0.18) : Color.white.opacity(0.55))
                                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        }
                    }
                }
            }

            Button("Continue Exploring") {
                game.continueExploring()
            }
            .buttonStyle(PrimaryButtonStyle())
        }
    }

    private var endingScreen: some View {
        VStack(spacing: 14) {
            card {
                Text("Masterhood Achieved")
                    .font(.system(size: 24, weight: .heavy, design: .rounded))
                Text("Every domain in the party has been mastered.")
                    .font(.system(size: 15, design: .rounded))
                    .foregroundStyle(.secondary)
                Text(game.message)
                    .font(.system(size: 16, design: .rounded))
                    .multilineTextAlignment(.center)
                    .padding(.top, 4)
            }

            ForEach(game.party) { member in
                card {
                    Text(member.name)
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                    Text("Mastered: \(member.masteredDomains.map(\.title).sorted().joined(separator: \", \"))")
                        .font(.system(size: 13, design: .rounded))
                        .foregroundStyle(.secondary)
                }
            }

            Button("Begin New Run") {
                game.startGame()
            }
            .buttonStyle(PrimaryButtonStyle())
        }
    }

    private var partyRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(game.party.indices, id: \.self) { index in
                    let member = game.party[index]
                    VStack(alignment: .leading, spacing: 4) {
                        Text(member.name)
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                        Text(index == game.selectedMemberIndex ? "Active" : "Reserve")
                            .font(.system(size: 12, design: .rounded))
                            .foregroundStyle(.secondary)
                    }
                    .padding(12)
                    .frame(minWidth: 120, alignment: .leading)
                    .background(index == game.selectedMemberIndex ? Color.black.opacity(0.08) : Color.white.opacity(0.45))
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
            }
        }
    }

    @ViewBuilder
    private func card<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(Color.white.opacity(0.2), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.3), radius: 10, x: 0, y: 5)
    }
}

private struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 17, weight: .bold, design: .rounded))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(Color(red: 0.17, green: 0.21, blue: 0.27))
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .opacity(configuration.isPressed ? 0.82 : 1)
    }
}

private struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 16, weight: .semibold, design: .rounded))
            .foregroundStyle(Color(red: 0.17, green: 0.21, blue: 0.27))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(Color.white.opacity(0.65))
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(Color.black.opacity(0.08), lineWidth: 1)
            )
            .opacity(configuration.isPressed ? 0.82 : 1)
    }
}

private struct ChoiceButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(14)
            .background(.ultraThinMaterial)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(Color.white.opacity(0.3), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.2), radius: 6)
            .opacity(configuration.isPressed ? 0.85 : 1)
    }
}