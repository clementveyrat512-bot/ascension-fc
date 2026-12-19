import SwiftUI

/// Suivi du match façon applications de paris : terrain stylisé, zone de balle,
/// statut d'attaque, momentum, statistiques et fil d'événements.
struct LiveTrackerView: View {
    let sim: MatchSim

    var body: some View {
        let st = sim.trackerStatus
        let tint = st.home ? Theme.accent : Theme.danger
        VStack(spacing: 8) {
            ZStack {
                GeometryReader { geo in
                    let w = geo.size.width, h = geo.size.height
                    // Ton équipe attaque vers la droite.
                    let bx = (1 - sim.trackerBall.y) * w
                    let by = sim.trackerBall.x * h
                    ZStack {
                        pitchLines.frame(width: w, height: h)
                        Circle()
                            .fill(RadialGradient(colors: [tint.opacity(0.18 + 0.22 * Double(st.level)), .clear], center: .center, startRadius: 2, endRadius: w * (0.16 + 0.05 * CGFloat(st.level))))
                            .frame(width: w * 0.5, height: w * 0.5)
                            .position(x: bx, y: by)
                        HStack(spacing: -4) {
                            ForEach(0..<3, id: \.self) { i in
                                Image(systemName: "chevron.forward")
                                    .font(.system(size: 16, weight: .black))
                                    .opacity(0.35 + 0.2 * Double(i) + 0.15 * Double(st.level))
                            }
                        }
                        .foregroundStyle(tint)
                        .scaleEffect(x: st.home ? 1 : -1)
                        .position(x: min(max(bx + (st.home ? 34 : -34), 24), w - 24), y: by)
                        Circle().fill(.white).frame(width: 12, height: 12)
                            .overlay(Circle().stroke(.black.opacity(0.7), lineWidth: 1))
                            .shadow(color: tint, radius: 6)
                            .position(x: bx, y: by)
                    }
                    .animation(.linear(duration: 0.12), value: bx)
                    .animation(.linear(duration: 0.12), value: by)
                }
                VStack {
                    HStack {
                        Text(sim.teamName).lineLimit(1)
                        Spacer()
                        Text(sim.opponent).lineLimit(1)
                    }
                    .font(.system(size: 10, weight: .heavy)).tracking(0.5)
                    .foregroundStyle(.white.opacity(0.55))
                    .padding(.horizontal, 10).padding(.top, 6)
                    Spacer()
                }
                if let pop = sim.popup {
                    TrackerPopupView(popup: pop)
                        .id(pop.id)
                        .transition(.scale(scale: 0.7).combined(with: .opacity))
                        .allowsHitTesting(false)
                }
            }
            .animation(.spring(response: 0.35, dampingFraction: 0.7), value: sim.popup?.id)
            .aspectRatio(1.6, contentMode: .fit)
            .frame(maxHeight: 280)
            .background(Color(hex: 0x0E3B2E))
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Color.white.opacity(0.1)))

            HStack(spacing: 8) {
                Circle().fill(tint).frame(width: 8, height: 8)
                Text(st.text)
                    .font(.subheadline.weight(.heavy))
                    .foregroundStyle(st.level == 2 ? tint : Theme.text)
                    .lineLimit(1).minimumScaleFactor(0.8)
                Spacer()
                Text(sim.phase == .finished ? "TERMINÉ" : (sim.phase == .paused ? "MOMENT CLÉ" : "LIVE"))
                    .font(.system(size: 10, weight: .heavy)).tracking(1)
                    .foregroundStyle(Theme.canvas)
                    .padding(.horizontal, 8).padding(.vertical, 3)
                    .background(sim.phase == .paused ? Theme.accent : (sim.phase == .finished ? Theme.secondary : Theme.turquoise), in: Capsule())
            }
            .animation(.easeInOut(duration: 0.2), value: st.text)
            momentumBar
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Suivi du match : \(st.text)")
    }

    private var momentumBar: some View {
        let m = sim.momentum
        return VStack(spacing: 3) {
            GeometryReader { g in
                let frac = (m + 1) / 2
                ZStack(alignment: .leading) {
                    Capsule().fill(Theme.danger.opacity(0.55))
                    Capsule().fill(Theme.accent).frame(width: max(8, g.size.width * frac))
                }
            }
            .frame(height: 6)
            HStack {
                Text("Momentum").font(.system(size: 10, weight: .bold)).foregroundStyle(Theme.secondary)
                Spacer()
                Text(m > 0.25 ? "Ton équipe domine" : (m < -0.25 ? "\(sim.opponent) domine" : "Équilibré"))
                    .font(.system(size: 10, weight: .bold)).foregroundStyle(Theme.secondary)
            }
        }
        .animation(.easeInOut(duration: 0.3), value: m)
    }

    private var pitchLines: some View {
        Canvas { gc, size in
            let w = size.width, h = size.height
            let line = GraphicsContext.Shading.color(.white.opacity(0.28))
            let inset: CGFloat = 8
            let r = CGRect(x: inset, y: inset, width: w - inset * 2, height: h - inset * 2)
            gc.stroke(Path(r), with: line, lineWidth: 1.5)
            var mid = Path(); mid.move(to: CGPoint(x: w / 2, y: r.minY)); mid.addLine(to: CGPoint(x: w / 2, y: r.maxY))
            gc.stroke(mid, with: line, lineWidth: 1.5)
            gc.stroke(Path(ellipseIn: CGRect(x: w / 2 - h * 0.14, y: h / 2 - h * 0.14, width: h * 0.28, height: h * 0.28)), with: line, lineWidth: 1.5)
            let bw = w * 0.15, bh = h * 0.5, sw = w * 0.06, sh = h * 0.24
            for left in [true, false] {
                let x = left ? r.minX : r.maxX - bw
                gc.stroke(Path(CGRect(x: x, y: h / 2 - bh / 2, width: bw, height: bh)), with: line, lineWidth: 1.5)
                let sx = left ? r.minX : r.maxX - sw
                gc.stroke(Path(CGRect(x: sx, y: h / 2 - sh / 2, width: sw, height: sh)), with: line, lineWidth: 1.5)
            }
            for i in stride(from: 1, to: 8, by: 2) {
                let x = r.minX + r.width * CGFloat(i) / 8
                gc.fill(Path(CGRect(x: x, y: r.minY, width: r.width / 8, height: r.height)), with: .color(.white.opacity(0.03)))
            }
        }
    }
}

struct LiveStatsCard: View {
    let sim: MatchSim

    var body: some View {
        VStack(spacing: 10) {
            row("Possession", "\(sim.possessionPct)%", "\(100 - sim.possessionPct)%", Double(sim.possessionPct), 100 - Double(sim.possessionPct))
            row("Tirs", "\(sim.shotsHome)", "\(sim.shotsAway)", Double(sim.shotsHome), Double(sim.shotsAway))
            row("Tirs cadrés", "\(sim.onTargetHome)", "\(sim.onTargetAway)", Double(sim.onTargetHome), Double(sim.onTargetAway))
            row("Attaques dangereuses", "\(sim.dangerHome)", "\(sim.dangerAway)", Double(sim.dangerHome), Double(sim.dangerAway))
            row("Corners", "\(sim.cornersHome)", "\(sim.cornersAway)", Double(sim.cornersHome), Double(sim.cornersAway))
        }
        .card(padding: 14)
        .accessibilityElement(children: .combine)
    }

    private func row(_ title: String, _ l: String, _ r: String, _ lv: Double, _ rv: Double) -> some View {
        let total = max(lv + rv, 0.001)
        return VStack(spacing: 4) {
            HStack {
                Text(l).font(.subheadline.weight(.heavy).monospacedDigit()).foregroundStyle(Theme.text)
                Spacer()
                Text(title).font(.caption.weight(.semibold)).foregroundStyle(Theme.secondary)
                Spacer()
                Text(r).font(.subheadline.weight(.heavy).monospacedDigit()).foregroundStyle(Theme.text)
            }
            GeometryReader { g in
                HStack(spacing: 3) {
                    Capsule().fill(Theme.accent).frame(width: lv + rv == 0 ? g.size.width / 2 - 1.5 : max(4, (g.size.width - 3) * lv / total))
                    Capsule().fill(Theme.danger.opacity(0.8))
                }
            }
            .frame(height: 4)
        }
    }
}

struct LiveTimelineCard: View {
    let sim: MatchSim

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Fil du match").font(.caption.weight(.heavy)).tracking(1).foregroundStyle(Theme.secondary)
            ForEach(Array(sim.feed.prefix(8).enumerated()), id: \.offset) { _, line in
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: icon(line)).font(.caption.weight(.bold))
                        .foregroundStyle(line.contains("BUT") || line.contains("But") ? Theme.accent : Theme.secondary)
                        .frame(width: 16)
                    Text(line).font(.caption).foregroundStyle(Theme.text)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card(padding: 14)
    }

    private func icon(_ l: String) -> String {
        if l.contains("BUT") || l.contains("But") { return "soccerball" }
        if l.contains("Corner") { return "flag.fill" }
        if l.contains("cadré") { return "scope" }
        if l.contains("Tir") { return "arrow.up.right" }
        if l.contains("sifflet") { return "whistle.fill" }
        return "circle.fill"
    }
}


/// Bulle d'animation d'un événement de match (touche, faute, carton, but…). Non interactive.
struct TrackerPopupView: View {
    let popup: TrackerPopup

    private var tint: Color {
        switch popup.tone {
        case .good: return Theme.accent
        case .bad: return Theme.danger
        case .yellow: return Color(hex: 0xFFD60A)
        case .red: return Color(hex: 0xFF3B30)
        case .neutral: return popup.home == false ? Theme.danger.opacity(0.9) : Theme.turquoise
        }
    }

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                if popup.tone == .yellow || popup.tone == .red {
                    RoundedRectangle(cornerRadius: 4).fill(tint).frame(width: 22, height: 30)
                } else {
                    Circle().fill(tint.opacity(0.25)).frame(width: 38, height: 38)
                    Image(systemName: popup.symbol).font(.system(size: 18, weight: .heavy)).foregroundStyle(tint)
                }
            }
            VStack(alignment: .leading, spacing: 1) {
                Text(popup.title.uppercased())
                    .font(.system(size: 15, weight: .heavy)).tracking(0.6)
                    .foregroundStyle(Theme.text)
                Text(popup.detail)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Theme.secondary)
                    .lineLimit(1)
            }
        }
        .padding(.horizontal, 16).padding(.vertical, 10)
        .background(Theme.canvas.opacity(0.92), in: Capsule())
        .overlay(Capsule().strokeBorder(tint.opacity(0.8), lineWidth: 1.5))
        .shadow(color: tint.opacity(0.45), radius: 10)
        .accessibilityElement(children: .combine)
    }
}
