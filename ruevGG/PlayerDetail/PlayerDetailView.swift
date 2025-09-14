import SwiftUI

struct PlayerDetailView: View {
    let player: CompletePlayer
    let performanceSummary: PlayerPerformanceSummary
    let gameModes: [GameModeStats]
    var searchedPlayers: [CompletePlayer] = []
    
    @State private var selectedMode: Int? = nil
    @State private var showingMatchHistory = false
    @State private var animateIn = false
    @Environment(\.dismiss) private var dismiss
    @Environment(\.horizontalSizeClass) var horizontalSizeClass
    
    var filteredSummary: PlayerPerformanceSummary {
        performanceSummary.filteredByGameMode(selectedMode)
    }
    
    var body: some View {
        ZStack {
            DesignSystem.Colors.primaryBackground
                .ignoresSafeArea()
            
            ScrollView {
                VStack(spacing: DesignSystem.Spacing.md) {
                    headerSection
                    playerHeaderCard
                    statsGrid
                    
                    // Enhanced Champion Stats Section
                    championAchievementsSection
                    
                    matchHistoryButton
                }
                .padding(.horizontal, horizontalPadding)
                .padding(.bottom, DesignSystem.Spacing.xl)
            }
        }
        .navigationBarHidden(true)
        .sheet(isPresented: $showingMatchHistory) {
            MatchHistoryView(
                matches: filteredSummary.matches,
                playerName: player.displayName,
                searchedPlayers: searchedPlayers.isEmpty ? [player] : searchedPlayers
            )
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.6)) {
                animateIn = true
            }
        }
    }
    
    private var horizontalPadding: CGFloat {
        horizontalSizeClass == .regular ? DesignSystem.Spacing.md : DesignSystem.Spacing.sm
    }
    
    var headerSection: some View {
        HStack {
            Button(action: { dismiss() }) {
                HStack(spacing: 8) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 16, weight: .bold))
                    Text("BACK")
                        .font(.system(size: 14, weight: .bold))
                        .tracking(1.2)
                }
                .foregroundColor(DesignSystem.Colors.primaryAccent)
            }
            
            Spacer()
            
            Text("PLAYER STATS")
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(.white)
                .tracking(1.2)
            
            Spacer()
            
            Color.clear
                .frame(width: 60)
        }
        .padding(.vertical, DesignSystem.Spacing.sm)
    }
    
    var playerHeaderCard: some View {
        VStack(spacing: DesignSystem.Spacing.md) {
            // Player info row
            HStack(alignment: .center, spacing: DesignSystem.Spacing.md) {
                ProfileIconView(iconId: player.profileIconId, size: 80)
                    .overlay(
                        Circle()
                            .stroke(
                                LinearGradient(
                                    colors: [DesignSystem.Colors.primaryAccent, DesignSystem.Colors.primaryAccent.opacity(0.3)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 3
                            )
                    )
                
                VStack(alignment: .leading, spacing: 8) {
                    Text(player.displayName)
                        .font(.system(size: nameSize, weight: .black))
                        .foregroundColor(.white)
                        .minimumScaleFactor(0.7)
                        .lineLimit(1)
                    
                    // Badges in a wrapping layout
                    HStack(spacing: 8) {
                        StatBadge(
                            icon: "star.fill",
                            value: "Level \(player.level)",
                            color: DesignSystem.Colors.amber
                        )
                        
                        StatBadge(
                            icon: "gamecontroller.fill",
                            value: "\(filteredSummary.totalGames) Games",
                            color: DesignSystem.Colors.primaryAccent
                        )
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            
            // Game mode filter
            if !gameModes.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ModeChip(
                            title: "ALL",
                            count: performanceSummary.totalGames,
                            isSelected: selectedMode == nil,
                            action: { withAnimation { selectedMode = nil } }
                        )
                        
                        ForEach(gameModes, id: \.queueId) { mode in
                            ModeChip(
                                title: mode.modeName.uppercased(),
                                count: mode.games,
                                isSelected: selectedMode == mode.queueId,
                                action: { withAnimation { selectedMode = mode.queueId } }
                            )
                        }
                    }
                }
            }
        }
        .cardStyle()
        .scaleEffect(animateIn ? 1 : 0.9)
        .opacity(animateIn ? 1 : 0)
    }
    
    private var nameSize: CGFloat {
        let nameLength = player.displayName.count
        if nameLength > 20 {
            return 20
        } else if nameLength > 15 {
            return 22
        }
        return 24
    }
    
    var statsGrid: some View {
        VStack(spacing: DesignSystem.Spacing.sm) {
            HStack(spacing: DesignSystem.Spacing.sm) {
                StatCard(
                    title: "WIN RATE",
                    value: String(format: "%.0f%%", filteredSummary.winRate),
                    subtitle: "\(filteredSummary.wins)W - \(filteredSummary.losses)L",
                    color: filteredSummary.winRate >= 50 ? DesignSystem.Colors.victoryGreen : DesignSystem.Colors.lossRed
                )
                
                StatCard(
                    title: "KDA",
                    value: String(format: "%.2f", filteredSummary.averageKDA),
                    subtitle: String(format: "%.1f/%.1f/%.1f",
                                   filteredSummary.averageKills,
                                   filteredSummary.averageDeaths,
                                   filteredSummary.averageAssists),
                    color: kdaColor
                )
            }
            
            HStack(spacing: DesignSystem.Spacing.sm) {
                StatCard(
                    title: "CS/MIN",
                    value: String(format: "%.1f", filteredSummary.averageCSPerMinute),
                    subtitle: String(format: "%.0f total", filteredSummary.averageCS),
                    color: DesignSystem.Colors.primaryAccent
                )
                
                StatCard(
                    title: "GOLD/MIN",
                    value: String(format: "%.0f", filteredSummary.averageGoldPerMinute),
                    subtitle: String(format: "%.0fk avg", filteredSummary.averageGold / 1000),
                    color: DesignSystem.Colors.amber
                )
            }
        }
        .opacity(animateIn ? 1 : 0)
        .animation(.easeOut(duration: 0.6).delay(0.1), value: animateIn)
    }
    
    var championAchievementsSection: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            Text("CHAMPION HIGHLIGHTS")
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(DesignSystem.Colors.secondaryText)
                .tracking(1.2)
            
            // Achievement Cards - New Order: Best KDA, Most Kills, Most Assists
            VStack(spacing: DesignSystem.Spacing.sm) {
                // Best Performance (Highest KDA) - First
                if let bestKDA = filteredSummary.championStats.filter({ $0.gamesPlayed >= 1 }).max(by: { $0.averageKDA < $1.averageKDA }) {
                    ChampionAchievementCard(
                        type: .bestKDA,
                        champion: bestKDA,
                        matches: filteredSummary.matches.filter { $0.championName == bestKDA.championName }
                    )
                    .opacity(animateIn ? 1 : 0)
                    .animation(.easeOut(duration: 0.4).delay(0.2), value: animateIn)
                }
                
                // Most Kills Champion - Second
                if let mostKills = filteredSummary.getMostKillsChampion() {
                    ChampionAchievementCard(
                        type: .mostKills,
                        champion: mostKills.champion,
                        matches: filteredSummary.matches.filter { $0.championName == mostKills.champion.championName },
                        specialValue: mostKills.maxKills
                    )
                    .opacity(animateIn ? 1 : 0)
                    .animation(.easeOut(duration: 0.4).delay(0.25), value: animateIn)
                }
                
                // Most Assists Champion - Third (replacing Most Played)
                if let mostAssists = filteredSummary.getMostAssistsChampion() {
                    ChampionAchievementCard(
                        type: .mostAssists,
                        champion: mostAssists.champion,
                        matches: filteredSummary.matches.filter { $0.championName == mostAssists.champion.championName },
                        specialValue: mostAssists.maxAssists
                    )
                    .opacity(animateIn ? 1 : 0)
                    .animation(.easeOut(duration: 0.4).delay(0.3), value: animateIn)
                }
                
                // Perfect Game (if any)
                if let perfectGame = filteredSummary.getPerfectGameChampion() {
                    ChampionAchievementCard(
                        type: .perfectGame,
                        champion: perfectGame,
                        matches: filteredSummary.matches.filter { $0.championName == perfectGame.championName }
                    )
                    .opacity(animateIn ? 1 : 0)
                    .animation(.easeOut(duration: 0.4).delay(0.35), value: animateIn)
                }
                
                // Highest Win Rate (minimum 2 games)
                if let highestWR = filteredSummary.championStats
                    .filter({ $0.gamesPlayed >= 2 && $0.winRate >= 60 })
                    .max(by: { $0.winRate < $1.winRate }) {
                    ChampionAchievementCard(
                        type: .highestWinRate,
                        champion: highestWR,
                        matches: filteredSummary.matches.filter { $0.championName == highestWR.championName }
                    )
                    .opacity(animateIn ? 1 : 0)
                    .animation(.easeOut(duration: 0.4).delay(0.4), value: animateIn)
                }
            }
        }
    }
    
    var matchHistoryButton: some View {
        Button(action: { showingMatchHistory = true }) {
            HStack {
                Image(systemName: "list.bullet.rectangle")
                Text("VIEW MATCH HISTORY")
                    .font(.system(size: 14, weight: .bold))
                    .tracking(1.2)
                Image(systemName: "chevron.right")
            }
        }
        .primaryButtonStyle()
        .opacity(animateIn ? 1 : 0)
        .animation(.easeOut(duration: 0.6).delay(0.45), value: animateIn)
    }
    
    var kdaColor: Color {
        if filteredSummary.averageKDA >= 3 {
            return DesignSystem.Colors.victoryGreen
        } else if filteredSummary.averageKDA >= 2 {
            return DesignSystem.Colors.primaryAccent
        } else {
            return DesignSystem.Colors.amber
        }
    }
}

// MARK: - Champion Achievement Types
enum ChampionAchievementType {
    case bestKDA
    case mostKills
    case mostAssists
    case perfectGame
    case highestWinRate
    
    var icon: String {
        switch self {
        case .bestKDA: return "star.fill"
        case .mostKills: return "bolt.fill"
        case .mostAssists: return "hands.sparkles.fill"
        case .perfectGame: return "crown.fill"
        case .highestWinRate: return "chart.line.uptrend.xyaxis"
        }
    }
    
    var title: String {
        switch self {
        case .bestKDA: return "BEST KDA"
        case .mostKills: return "MOST KILLS"
        case .mostAssists: return "MOST ASSISTS"
        case .perfectGame: return "PERFECT GAME"
        case .highestWinRate: return "HIGHEST WIN RATE"
        }
    }
    
    var color: Color {
        switch self {
        case .bestKDA: return DesignSystem.Colors.amber
        case .mostKills: return DesignSystem.Colors.lossRed
        case .mostAssists: return DesignSystem.Colors.primaryAccent
        case .perfectGame: return DesignSystem.Colors.victoryGreen
        case .highestWinRate: return DesignSystem.Colors.victoryGreen
        }
    }
}

// MARK: - Champion Achievement Card
struct ChampionAchievementCard: View {
    let type: ChampionAchievementType
    let champion: ChampionPerformance
    let matches: [PlayerMatchData]
    var specialValue: Int? = nil
    
    private var bestMatch: PlayerMatchData? {
        switch type {
        case .mostKills:
            return matches.max(by: { $0.kills < $1.kills })
        case .mostAssists:
            return matches.max(by: { $0.assists < $1.assists })
        case .bestKDA:
            return matches.max(by: { $0.kda < $1.kda })
        case .perfectGame:
            return matches.first(where: { $0.deaths == 0 && $0.kills + $0.assists > 0 })
        default:
            return matches.first
        }
    }
    
    private var displayValue: String {
        switch type {
        case .bestKDA:
            return String(format: "%.2f KDA", champion.averageKDA)
        case .mostKills:
            if let kills = specialValue {
                return "\(kills) kills"
            }
            return "\(bestMatch?.kills ?? 0) kills"
        case .mostAssists:
            if let assists = specialValue {
                return "\(assists) assists"
            }
            return "\(bestMatch?.assists ?? 0) assists"
        case .perfectGame:
            if let match = bestMatch {
                return "\(match.kills)/0/\(match.assists)"
            }
            return "No deaths"
        case .highestWinRate:
            return String(format: "%.0f%% WR", champion.winRate)
        }
    }
    
    private var subtitle: String {
        switch type {
        case .bestKDA:
            return champion.kdaString
        case .mostKills:
            if let match = bestMatch {
                return "\(match.kdaString) • \(match.gameDurationFormatted)"
            }
            return "Single game record"
        case .mostAssists:
            if let match = bestMatch {
                return "\(match.kdaString) • \(match.gameDurationFormatted)"
            }
            return "Single game record"
        case .perfectGame:
            if let match = bestMatch {
                return "\(match.gameDurationFormatted) • \(match.modeName)"
            }
            return "Deathless victory"
        case .highestWinRate:
            return "\(champion.wins)W \(champion.losses)L • \(champion.gamesPlayed) games"
        }
    }
    
    var body: some View {
        HStack(spacing: DesignSystem.Spacing.sm) {
            // Champion Icon with Achievement Badge
            ZStack(alignment: .topTrailing) {
                ChampionIconView(championName: champion.championName, size: 60)
                    .overlay(
                        Circle()
                            .stroke(type.color.opacity(0.5), lineWidth: 2)
                    )
                
                // Achievement Badge
                Circle()
                    .fill(type.color)
                    .frame(width: 24, height: 24)
                    .overlay(
                        Image(systemName: type.icon)
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.white)
                    )
                    .offset(x: 5, y: -5)
            }
            
            VStack(alignment: .leading, spacing: 4) {
                // Achievement Title
                Text(type.title)
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(type.color)
                    .tracking(1.0)
                
                // Champion Name
                Text(champion.championName.uppercased())
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.white)
                
                // Stats
                Text(subtitle)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(DesignSystem.Colors.secondaryText)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            
            // Main Value
            VStack(alignment: .trailing, spacing: 2) {
                Text(displayValue)
                    .font(.system(size: 18, weight: .black))
                    .foregroundColor(type.color)
            }
        }
        .padding(DesignSystem.Spacing.sm)
        .background(DesignSystem.Colors.cardBackground)
        .cornerRadius(DesignSystem.CornerRadius.medium)
    }
}

// MARK: - Helper Components
struct StatBadge: View {
    let icon: String
    let value: String
    let color: Color
    
    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 12))
            Text(value)
                .font(.system(size: 12, weight: .semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .foregroundColor(color)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(color.opacity(0.2))
        .cornerRadius(6)
    }
}

struct StatCard: View {
    let title: String
    let value: String
    let subtitle: String
    let color: Color
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(DesignSystem.Colors.secondaryText)
                .tracking(1.2)
            
            Text(value)
                .font(.system(size: 28, weight: .black))
                .foregroundColor(color)
                .minimumScaleFactor(0.7)
                .lineLimit(1)
            
            Text(subtitle)
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(DesignSystem.Colors.secondaryText)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(DesignSystem.Spacing.sm)
        .background(DesignSystem.Colors.cardBackground)
        .cornerRadius(DesignSystem.CornerRadius.medium)
    }
}

// MARK: - Extensions for Champion Stats
extension PlayerPerformanceSummary {
    func getMostKillsChampion() -> (champion: ChampionPerformance, maxKills: Int)? {
        var bestKillGame: (champion: ChampionPerformance, maxKills: Int)?
        
        for champion in championStats {
            let championMatches = matches.filter { $0.championName == champion.championName }
            if let maxKillMatch = championMatches.max(by: { $0.kills < $1.kills }) {
                if bestKillGame == nil || maxKillMatch.kills > bestKillGame!.maxKills {
                    bestKillGame = (champion, maxKillMatch.kills)
                }
            }
        }
        
        return bestKillGame
    }
    
    func getMostAssistsChampion() -> (champion: ChampionPerformance, maxAssists: Int)? {
        var bestAssistGame: (champion: ChampionPerformance, maxAssists: Int)?
        
        for champion in championStats {
            let championMatches = matches.filter { $0.championName == champion.championName }
            if let maxAssistMatch = championMatches.max(by: { $0.assists < $1.assists }) {
                if bestAssistGame == nil || maxAssistMatch.assists > bestAssistGame!.maxAssists {
                    bestAssistGame = (champion, maxAssistMatch.assists)
                }
            }
        }
        
        return bestAssistGame
    }
    
    func getPerfectGameChampion() -> ChampionPerformance? {
        for champion in championStats {
            let championMatches = matches.filter { $0.championName == champion.championName }
            if championMatches.contains(where: { $0.deaths == 0 && $0.kills + $0.assists > 0 && $0.win }) {
                return champion
            }
        }
        return nil
    }
}
