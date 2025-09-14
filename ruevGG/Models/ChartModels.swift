import Foundation

// MARK: - Chart Data Models
struct WinRateDataPoint: Identifiable {
    let id = UUID()
    let date: Date
    let winRate: Double
    let games: Int
    let wins: Int
    let losses: Int
    
    var formattedDate: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d"
        return formatter.string(from: date)
    }
}

struct KDADataPoint: Identifiable {
    let id = UUID()
    let date: Date
    let kda: Double
    let kills: Double
    let deaths: Double
    let assists: Double
    let gameNumber: Int
}

struct ChampionWinRateData: Identifiable {
    let id = UUID()
    let championName: String
    let winRate: Double
    let games: Int
    let kda: Double
}

struct PerformanceOverTime {
    let winRateTrend: [WinRateDataPoint]
    let kdaTrend: [KDADataPoint]
    let recentForm: [Bool] // Last 10 games win/loss
    let averageGameLength: [GameLengthData]
    
    var winRateChange: Double {
        guard winRateTrend.count >= 2 else { return 0 }
        let recent = winRateTrend.suffix(5).map { $0.winRate }.reduce(0, +) / Double(min(5, winRateTrend.count))
        let overall = winRateTrend.map { $0.winRate }.reduce(0, +) / Double(winRateTrend.count)
        return recent - overall
    }
    
    var isImproving: Bool {
        winRateChange > 0
    }
}

struct GameLengthData: Identifiable {
    let id = UUID()
    let date: Date
    let duration: Int // in seconds
    let win: Bool
    
    var durationMinutes: Double {
        Double(duration) / 60.0
    }
}

struct RoleDistribution: Identifiable {
    let id = UUID()
    let role: String
    let count: Int
    let winRate: Double
    let color: String
}

// MARK: - Chart Data Generator
extension PlayerPerformanceSummary {
    func generateChartData() -> PerformanceOverTime {
        let sortedMatches = matches.sorted { $0.gameCreation < $1.gameCreation }
        
        // Generate win rate trend (group by batches of 5 games)
        var winRateTrend: [WinRateDataPoint] = []
        let batchSize = min(5, max(1, matches.count / 10))
        
        for i in stride(from: 0, to: sortedMatches.count, by: batchSize) {
            let batch = Array(sortedMatches[i..<min(i + batchSize, sortedMatches.count)])
            let wins = batch.filter { $0.win }.count
            let losses = batch.count - wins
            let winRate = Double(wins) / Double(batch.count) * 100
            
            if let lastMatch = batch.last {
                winRateTrend.append(WinRateDataPoint(
                    date: lastMatch.gameCreation,
                    winRate: winRate,
                    games: batch.count,
                    wins: wins,
                    losses: losses
                ))
            }
        }
        
        // Generate KDA trend
        var kdaTrend: [KDADataPoint] = []
        var runningKills = 0.0
        var runningDeaths = 0.0
        var runningAssists = 0.0
        
        for (index, match) in sortedMatches.enumerated() {
            runningKills = (runningKills * Double(index) + Double(match.kills)) / Double(index + 1)
            runningDeaths = (runningDeaths * Double(index) + Double(match.deaths)) / Double(index + 1)
            runningAssists = (runningAssists * Double(index) + Double(match.assists)) / Double(index + 1)
            
            let kda = (runningKills + runningAssists) / max(runningDeaths, 1)
            
            // Only add every 3rd match to avoid overcrowding
            if index % 3 == 0 || index == sortedMatches.count - 1 {
                kdaTrend.append(KDADataPoint(
                    date: match.gameCreation,
                    kda: kda,
                    kills: runningKills,
                    deaths: runningDeaths,
                    assists: runningAssists,
                    gameNumber: index + 1
                ))
            }
        }
        
        // Recent form (last 10 games)
        let recentForm = sortedMatches.suffix(10).map { $0.win }
        
        // Average game length
        let gameLengthData = sortedMatches.map { match in
            GameLengthData(
                date: match.gameCreation,
                duration: match.gameDuration,
                win: match.win
            )
        }
        
        return PerformanceOverTime(
            winRateTrend: winRateTrend,
            kdaTrend: kdaTrend,
            recentForm: Array(recentForm),
            averageGameLength: gameLengthData
        )
    }
    
    func topChampionsChartData() -> [ChampionWinRateData] {
        return championStats.prefix(10).map { champion in
            ChampionWinRateData(
                championName: champion.championName,
                winRate: champion.winRate,
                games: champion.gamesPlayed,
                kda: champion.averageKDA
            )
        }
    }
    
    func roleDistributionData() -> [RoleDistribution] {
        let roles = Dictionary(grouping: matches, by: { $0.teamPosition })
        
        return roles.map { (position, matches) in
            let wins = matches.filter { $0.win }.count
            let winRate = Double(wins) / Double(matches.count) * 100
            
            let displayName = position.isEmpty ? "Fill" : position
            let color: String
            
            switch position.uppercased() {
            case "TOP": color = "blue"
            case "JUNGLE": color = "green"
            case "MIDDLE": color = "purple"
            case "BOTTOM": color = "red"
            case "UTILITY": color = "pink"
            default: color = "gray"
            }
            
            return RoleDistribution(
                role: displayName,
                count: matches.count,
                winRate: winRate,
                color: color
            )
        }.sorted { $0.count > $1.count }
    }
}

// MARK: - Team Performance Chart Data
extension TeamStats {
    func generateTeamChartData(from performances: [PlayerPerformanceSummary]) -> PerformanceOverTime {
        // Combine all matches from all players when they played together
        var teamMatches: [(date: Date, win: Bool, kda: Double, duration: Int)] = []
        
        // Get the first player's matches as reference (they all played together)
        if let firstPlayerPerformance = performances.first {
            for match in firstPlayerPerformance.matches.sorted(by: { $0.gameCreation < $1.gameCreation }) {
                // Calculate team average KDA for this match
                var totalKDA = 0.0
                var playerCount = 0
                
                for performance in performances {
                    if let playerMatch = performance.matches.first(where: { $0.matchId == match.matchId }) {
                        totalKDA += playerMatch.kda
                        playerCount += 1
                    }
                }
                
                if playerCount > 0 {
                    teamMatches.append((
                        date: match.gameCreation,
                        win: match.win,
                        kda: totalKDA / Double(playerCount),
                        duration: match.gameDuration
                    ))
                }
            }
        }
        
        // Generate win rate trend
        var winRateTrend: [WinRateDataPoint] = []
        var runningWins = 0
        var runningGames = 0
        
        for (index, match) in teamMatches.enumerated() {
            runningGames += 1
            if match.win {
                runningWins += 1
            }
            
            // Add point every 2 games or at the end
            if (index + 1) % 2 == 0 || index == teamMatches.count - 1 {
                let winRate = Double(runningWins) / Double(runningGames) * 100
                winRateTrend.append(WinRateDataPoint(
                    date: match.date,
                    winRate: winRate,
                    games: runningGames,
                    wins: runningWins,
                    losses: runningGames - runningWins
                ))
            }
        }
        
        // Generate KDA trend
        var kdaTrend: [KDADataPoint] = []
        var runningKDA = 0.0
        
        for (index, match) in teamMatches.enumerated() {
            runningKDA = (runningKDA * Double(index) + match.kda) / Double(index + 1)
            
            if index % 2 == 0 || index == teamMatches.count - 1 {
                kdaTrend.append(KDADataPoint(
                    date: match.date,
                    kda: runningKDA,
                    kills: 0, // Team aggregate, not individual
                    deaths: 0,
                    assists: 0,
                    gameNumber: index + 1
                ))
            }
        }
        
        // Recent form
        let recentForm = teamMatches.suffix(10).map { $0.win }
        
        // Game length data
        let gameLengthData = teamMatches.map { match in
            GameLengthData(
                date: match.date,
                duration: match.duration,
                win: match.win
            )
        }
        
        return PerformanceOverTime(
            winRateTrend: winRateTrend,
            kdaTrend: kdaTrend,
            recentForm: Array(recentForm),
            averageGameLength: gameLengthData
        )
    }
}
