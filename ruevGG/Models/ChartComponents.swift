import SwiftUI
import Charts

// MARK: - KDA Progression Chart
struct KDAProgressionChart: View {
    let data: [KDADataPoint]
    
    private var averageKDA: Double {
        guard !data.isEmpty else { return 0 }
        return data.map { $0.kda }.reduce(0, +) / Double(data.count)
    }
    
    private var maxKDA: Double {
        max(6, data.map { $0.kda }.max() ?? 6)
    }
    
    private var minGameNumber: Int {
        data.map { $0.gameNumber }.min() ?? 1
    }
    
    private var maxGameNumber: Int {
        data.map { $0.gameNumber }.max() ?? 1
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.xs) {
            headerView
            chartView
        }
        .padding(DesignSystem.Spacing.sm)
        .background(DesignSystem.Colors.cardBackground)
        .cornerRadius(DesignSystem.CornerRadius.large)
    }
    
    private var headerView: some View {
        HStack {
            Text("KDA PROGRESSION")
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(DesignSystem.Colors.secondaryText)
                .tracking(1.2)
            
            Spacer()
            
            Text(String(format: "AVG: %.2f", averageKDA))
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(kdaColor(for: averageKDA))
        }
    }
    
    @ViewBuilder
    private var chartView: some View {
        Chart {
            ForEach(data) { point in
                LineMark(
                    x: .value("Game", point.gameNumber),
                    y: .value("KDA", point.kda)
                )
                .foregroundStyle(gradientForKDA(point.kda))
                .lineStyle(StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                
                PointMark(
                    x: .value("Game", point.gameNumber),
                    y: .value("KDA", point.kda)
                )
                .foregroundStyle(kdaColor(for: point.kda))
                .symbolSize(50)
            }
        }
        .frame(height: 150)
        .chartYScale(domain: 0...maxKDA)
        .chartXScale(domain: minGameNumber...maxGameNumber)
        .chartYAxis {
            AxisMarks(preset: .aligned, values: .stride(by: 2.0)) { value in
                AxisGridLine()
                    .foregroundStyle(DesignSystem.Colors.secondaryText.opacity(0.2))
                AxisValueLabel {
                    if let doubleValue = value.as(Double.self) {
                        Text(String(format: "%.1f", doubleValue))
                            .font(.system(size: 10))
                            .foregroundColor(DesignSystem.Colors.secondaryText)
                    }
                }
            }
        }
        .chartXAxis {
            AxisMarks(values: xAxisValues()) { value in
                AxisValueLabel {
                    if let intValue = value.as(Int.self) {
                        Text("G\(intValue)")
                            .font(.system(size: 9))
                            .foregroundColor(DesignSystem.Colors.secondaryText)
                    }
                }
            }
        }
    }
    
    private func xAxisValues() -> [Int] {
        let count = data.count
        if count <= 5 {
            return data.map { $0.gameNumber }
        } else {
            // Show first, middle points, and last
            var values = [minGameNumber]
            let step = (maxGameNumber - minGameNumber) / 4
            if step > 0 {
                for i in 1...3 {
                    values.append(minGameNumber + (step * i))
                }
            }
            values.append(maxGameNumber)
            return values
        }
    }
    
    private func kdaColor(for kda: Double) -> Color {
        if kda >= 5 { return DesignSystem.Colors.victoryGreen }
        else if kda >= 3 { return DesignSystem.Colors.primaryAccent }
        else if kda >= 2 { return DesignSystem.Colors.amber }
        else { return DesignSystem.Colors.lossRed }
    }
    
    private func gradientForKDA(_ kda: Double) -> LinearGradient {
        let color = kdaColor(for: kda)
        return LinearGradient(
            colors: [color.opacity(0.8), color],
            startPoint: .leading,
            endPoint: .trailing
        )
    }
}

// MARK: - Game Duration Chart
struct GameDurationChart: View {
    let data: [GameLengthData]
    
    private var averageDuration: Double {
        guard !data.isEmpty else { return 0 }
        return data.map { $0.durationMinutes }.reduce(0, +) / Double(data.count)
    }
    
    private var dateRange: ClosedRange<Date> {
        guard let min = data.map({ $0.date }).min(),
              let max = data.map({ $0.date }).max() else {
            return Date()...Date()
        }
        return min...max
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.xs) {
            headerView
            chartView
        }
        .padding(DesignSystem.Spacing.sm)
        .background(DesignSystem.Colors.cardBackground)
        .cornerRadius(DesignSystem.CornerRadius.large)
    }
    
    private var headerView: some View {
        HStack {
            Text("GAME DURATION")
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(DesignSystem.Colors.secondaryText)
                .tracking(1.2)
            
            Spacer()
            
            Text(String(format: "AVG: %.0f min", averageDuration))
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(DesignSystem.Colors.primaryAccent)
        }
    }
    
    @ViewBuilder
    private var chartView: some View {
        Chart(data) { game in
            PointMark(
                x: .value("Date", game.date),
                y: .value("Duration", game.durationMinutes)
            )
            .foregroundStyle(game.win ? DesignSystem.Colors.victoryGreen : DesignSystem.Colors.lossRed)
            .symbolSize(80)
            .opacity(0.7)
        }
        .frame(height: 120)
        .chartYScale(domain: 15...45)
        .chartYAxis {
            AxisMarks(preset: .aligned, values: .stride(by: 10)) { value in
                AxisGridLine()
                    .foregroundStyle(DesignSystem.Colors.secondaryText.opacity(0.2))
                AxisValueLabel {
                    if let intValue = value.as(Int.self) {
                        Text("\(intValue)m")
                            .font(.system(size: 10))
                            .foregroundColor(DesignSystem.Colors.secondaryText)
                    }
                }
            }
        }
        .chartXAxis {
            AxisMarks(values: .automatic(desiredCount: min(data.count, 5))) { value in
                AxisValueLabel {
                    if let date = value.as(Date.self) {
                        Text(date, format: .dateTime.month(.abbreviated).day())
                            .font(.system(size: 9))
                            .foregroundColor(DesignSystem.Colors.secondaryText)
                    }
                }
            }
        }
    }
}

// MARK: - Win Rate Trend Chart (if you still need it elsewhere)
struct WinRateTrendChart: View {
    let data: [WinRateDataPoint]
    @State private var selectedPoint: WinRateDataPoint?
    
    var body: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.xs) {
            headerView
            chartView
        }
        .padding(DesignSystem.Spacing.sm)
        .background(DesignSystem.Colors.cardBackground)
        .cornerRadius(DesignSystem.CornerRadius.large)
    }
    
    private var headerView: some View {
        Text("WIN RATE TREND")
            .font(.system(size: 12, weight: .bold))
            .foregroundColor(DesignSystem.Colors.secondaryText)
            .tracking(1.2)
    }
    
    @ViewBuilder
    private var chartView: some View {
        Chart {
            ForEach(data) { point in
                LineMark(
                    x: .value("Date", point.date),
                    y: .value("Win Rate", point.winRate)
                )
                .foregroundStyle(chartGradient)
                .lineStyle(StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
                
                AreaMark(
                    x: .value("Date", point.date),
                    y: .value("Win Rate", point.winRate)
                )
                .foregroundStyle(areaGradient)
                
                if selectedPoint?.id == point.id {
                    PointMark(
                        x: .value("Date", point.date),
                        y: .value("Win Rate", point.winRate)
                    )
                    .foregroundStyle(DesignSystem.Colors.primaryAccent)
                    .symbolSize(100)
                    
                    RuleMark(x: .value("Date", point.date))
                        .foregroundStyle(DesignSystem.Colors.secondaryText.opacity(0.3))
                        .lineStyle(StrokeStyle(lineWidth: 1, dash: [5, 5]))
                }
            }
        }
        .frame(height: 200)
        .chartYScale(domain: 0...100)
        .chartYAxis {
            AxisMarks(values: [0, 25, 50, 75, 100]) { value in
                AxisGridLine()
                    .foregroundStyle(DesignSystem.Colors.secondaryText.opacity(0.2))
                AxisValueLabel {
                    if let intValue = value.as(Int.self) {
                        Text("\(intValue)%")
                            .font(.system(size: 10))
                            .foregroundColor(DesignSystem.Colors.secondaryText)
                    }
                }
            }
        }
        .chartXAxis {
            AxisMarks(values: .automatic(desiredCount: min(data.count, 5))) { value in
                AxisValueLabel {
                    if let date = value.as(Date.self) {
                        Text(date, format: .dateTime.month(.abbreviated).day())
                            .font(.system(size: 10))
                            .foregroundColor(DesignSystem.Colors.secondaryText)
                    }
                }
            }
        }
        .overlay(alignment: .topTrailing) {
            selectedPointOverlay
        }
        .onTapGesture { location in
            if let index = findClosestDataPoint(at: location) {
                withAnimation(.easeInOut(duration: 0.2)) {
                    selectedPoint = data[index]
                }
            }
        }
    }
    
    @ViewBuilder
    private var selectedPointOverlay: some View {
        if let selectedPoint = selectedPoint {
            VStack(alignment: .trailing, spacing: 4) {
                Text(String(format: "%.1f%%", selectedPoint.winRate))
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(.white)
                Text("\(selectedPoint.wins)W - \(selectedPoint.losses)L")
                    .font(.system(size: 11))
                    .foregroundColor(DesignSystem.Colors.secondaryText)
                Text(selectedPoint.formattedDate)
                    .font(.system(size: 10))
                    .foregroundColor(DesignSystem.Colors.secondaryText)
            }
            .padding(8)
            .background(DesignSystem.Colors.darkGray)
            .cornerRadius(8)
            .shadow(radius: 4)
        }
    }
    
    private var chartGradient: LinearGradient {
        LinearGradient(
            colors: [DesignSystem.Colors.primaryAccent, DesignSystem.Colors.victoryGreen],
            startPoint: .leading,
            endPoint: .trailing
        )
    }
    
    private var areaGradient: LinearGradient {
        LinearGradient(
            colors: [
                DesignSystem.Colors.primaryAccent.opacity(0.3),
                DesignSystem.Colors.victoryGreen.opacity(0.1)
            ],
            startPoint: .top,
            endPoint: .bottom
        )
    }
    
    private func findClosestDataPoint(at location: CGPoint) -> Int? {
        let index = Int(location.x / (UIScreen.main.bounds.width / CGFloat(data.count)))
        return min(max(0, index), data.count - 1)
    }
}

// MARK: - Recent Form View (if still needed elsewhere)
struct RecentFormView: View {
    let recentForm: [Bool]
    
    private var wins: Int {
        recentForm.filter { $0 }.count
    }
    
    private var winRate: Double {
        Double(wins) / Double(recentForm.count) * 100
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.xs) {
            headerView
            contentView
        }
        .padding(DesignSystem.Spacing.sm)
        .background(DesignSystem.Colors.cardBackground)
        .cornerRadius(DesignSystem.CornerRadius.large)
    }
    
    private var headerView: some View {
        Text("RECENT FORM")
            .font(.system(size: 12, weight: .bold))
            .foregroundColor(DesignSystem.Colors.secondaryText)
            .tracking(1.2)
    }
    
    private var contentView: some View {
        HStack(spacing: 4) {
            ForEach(Array(recentForm.enumerated()), id: \.offset) { index, won in
                Circle()
                    .fill(won ? DesignSystem.Colors.victoryGreen : DesignSystem.Colors.lossRed)
                    .frame(width: 24, height: 24)
                    .overlay(
                        Text(won ? "W" : "L")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(.white)
                    )
                    .scaleEffect(index == recentForm.count - 1 ? 1.2 : 1.0)
            }
            
            Spacer()
            
            VStack(alignment: .trailing, spacing: 2) {
                Text(String(format: "%.0f%%", winRate))
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(winRate >= 50 ? DesignSystem.Colors.victoryGreen : DesignSystem.Colors.lossRed)
                Text("Last \(recentForm.count)")
                    .font(.system(size: 10))
                    .foregroundColor(DesignSystem.Colors.secondaryText)
            }
        }
    }
}

// MARK: - Champion Performance Chart (if needed elsewhere)
struct ChampionPerformanceChart: View {
    let data: [ChampionWinRateData]
    
    var body: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.xs) {
            headerView
            chartView
        }
        .padding(DesignSystem.Spacing.sm)
        .background(DesignSystem.Colors.cardBackground)
        .cornerRadius(DesignSystem.CornerRadius.large)
    }
    
    private var headerView: some View {
        Text("CHAMPION PERFORMANCE")
            .font(.system(size: 12, weight: .bold))
            .foregroundColor(DesignSystem.Colors.secondaryText)
            .tracking(1.2)
    }
    
    @ViewBuilder
    private var chartView: some View {
        VStack(spacing: DesignSystem.Spacing.xs) {
            ForEach(data) { champion in
                HStack(spacing: 12) {
                    Text(champion.championName)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.white)
                        .frame(width: 80, alignment: .leading)
                        .lineLimit(1)
                    
                    GeometryReader { geometry in
                        ZStack(alignment: .leading) {
                            RoundedRectangle(cornerRadius: 4)
                                .fill(DesignSystem.Colors.darkGray)
                                .frame(height: 24)
                            
                            RoundedRectangle(cornerRadius: 4)
                                .fill(gradientForWinRate(champion.winRate))
                                .frame(width: max(0, geometry.size.width * (champion.winRate / 100)), height: 24)
                                .animation(.easeInOut(duration: 0.3), value: champion.winRate)
                        }
                    }
                    .frame(height: 24)
                    
                    VStack(alignment: .trailing, spacing: 0) {
                        Text(String(format: "%.0f%%", champion.winRate))
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(winRateColor(champion.winRate))
                        Text("\(champion.games) games")
                            .font(.system(size: 9))
                            .foregroundColor(DesignSystem.Colors.secondaryText)
                    }
                    .frame(width: 60)
                }
                .frame(height: 30)
            }
        }
    }
    
    private func winRateColor(_ winRate: Double) -> Color {
        if winRate >= 60 { return DesignSystem.Colors.victoryGreen }
        else if winRate >= 50 { return DesignSystem.Colors.primaryAccent }
        else { return DesignSystem.Colors.amber }
    }
    
    private func gradientForWinRate(_ winRate: Double) -> LinearGradient {
        let color = winRateColor(winRate)
        return LinearGradient(
            colors: [color, color.opacity(0.7)],
            startPoint: .leading,
            endPoint: .trailing
        )
    }
}

// MARK: - Helper Views
struct DashedLine: View {
    let yValue: Double
    let label: String
    let color: Color
    
    var body: some View {
        GeometryReader { geometry in
            Path { path in
                let y = geometry.size.height * (1 - CGFloat(yValue) / 6.0)
                path.move(to: CGPoint(x: 0, y: y))
                path.addLine(to: CGPoint(x: geometry.size.width, y: y))
            }
            .stroke(style: StrokeStyle(lineWidth: 1, dash: [5, 3]))
            .foregroundColor(color)
        }
    }
}
