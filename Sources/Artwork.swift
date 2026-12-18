import CoreGraphics

private extension CGMutablePath {
    func move(_ x: CGFloat, _ y: CGFloat) { move(to: CGPoint(x: x, y: y)) }
    func line(_ x: CGFloat, _ y: CGFloat) { addLine(to: CGPoint(x: x, y: y)) }
    func curve(_ x: CGFloat, _ y: CGFloat, _ a: CGFloat, _ b: CGFloat, _ c: CGFloat, _ d: CGFloat) {
        addCurve(to: CGPoint(x: c, y: d), control1: CGPoint(x: x, y: y), control2: CGPoint(x: a, y: b))
    }
}

private func color(_ hex: Int) -> CGColor {
    CGColor(srgbRed: CGFloat(hex >> 16) / 255, green: CGFloat((hex >> 8) & 255) / 255,
            blue: CGFloat(hex & 255) / 255, alpha: 1)
}

// Draw in points with a top-left origin so the same art scales from the status bar to Finder.
enum Artwork {
    static func status(in g: CGContext, asleep: Bool) {
        g.setLineJoin(.round)
        g.setLineCap(.round)
        g.setFillColor(CGColor.black)
        g.setStrokeColor(CGColor.black)
        let outline = CGMutablePath()
        outline.move(2, 8)
        outline.curve(1.8, 6, 1.6, 3, 2.1, 1.6)
        outline.line(7, 4.3)
        outline.curve(8.4, 3.9, 11, 3.9, 12.6, 4.3)
        outline.line(17.4, 1.6)
        outline.curve(18, 3, 17.8, 6, 17.6, 8)
        outline.curve(21, 14, 15.8, 16.6, 9.8, 16.6)
        outline.curve(3.8, 16.6, -1.3, 14, 2, 8)
        g.addPath(outline)
        g.setLineWidth(1.6)
        g.drawPath(using: asleep ? .fillStroke : .stroke)
        if asleep { g.setBlendMode(.clear) }
        for x: CGFloat in [6, 13.6] {
            if asleep {
                g.move(to: CGPoint(x: x - 1.65, y: 9.2))
                g.addQuadCurve(to: CGPoint(x: x + 1.65, y: 9.2), control: CGPoint(x: x, y: 11.6))
                g.strokePath()
            } else {
                g.fillEllipse(in: CGRect(x: x - 1.05, y: 8, width: 2.1, height: 3))
            }
        }
        g.fillEllipse(in: CGRect(x: 8.6, y: 11.7, width: 2.4, height: 1.7))
        g.setBlendMode(.normal)
        if asleep {
            g.setLineWidth(1.45)
            g.strokeLineSegments(between: [CGPoint(x: 20.7, y: 2), CGPoint(x: 24.5, y: 2),
                                           CGPoint(x: 24.5, y: 2), CGPoint(x: 20.7, y: 6.5),
                                           CGPoint(x: 20.7, y: 6.5), CGPoint(x: 24.5, y: 6.5)])
        }
    }

    /// Tabby on a keyboard, 240 × 144.
    static func cat(in g: CGContext, asleep: Bool) {
        let ink = 0x442D2A, fur = 0xFFAD56, stripe = 0xDB652B, milk = 0xFFF1D7
        g.setLineJoin(.round)
        g.setLineCap(.round)
        func shape(_ fill: Int?, _ stroke: Int? = nil, _ width: CGFloat = 3, path: (CGMutablePath) -> Void) {
            let p = CGMutablePath()
            path(p)
            g.addPath(p)
            if let fill { g.setFillColor(color(fill)) }
            if let stroke { g.setStrokeColor(color(stroke)) }
            g.setLineWidth(width)
            g.drawPath(using: stroke == nil ? .fill : (fill == nil ? .stroke : .fillStroke))
        }
        func mirror(_ draw: () -> Void) {
            draw()
            g.saveGState()
            g.translateBy(x: 240, y: 0)
            g.scaleBy(x: -1, y: 1)
            draw()
            g.restoreGState()
        }
        func box(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ radius: CGFloat, _ fill: Int) {
            shape(fill) { $0.addRoundedRect(in: CGRect(x: x, y: y, width: w, height: h),
                                             cornerWidth: radius, cornerHeight: radius) }
        }
        func star(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) {
            shape(0xFFBC4F) { p in
                p.move(x, y-r)
                p.curve(x+1, y-2, x+2, y-1, x+r*0.8, y)
                p.curve(x+2, y+1, x+1, y+2, x, y+r)
                p.curve(x-1, y+2, x-2, y+1, x-r*0.8, y)
                p.curve(x-2, y-1, x-1, y-2, x, y-r)
            }
        }
        star(34, 39, 12)
        star(47, 21, 5)
        star(211, 64, 7)
        if asleep {
            for (x, y, s): (CGFloat, CGFloat, CGFloat) in [(188, 30, 9), (202, 9, 14)] {
                shape(nil, 0x52B5AC, s * 0.28) { p in
                    p.move(x, y); p.line(x+s, y); p.line(x, y+s); p.line(x+s, y+s)
                }
            }
        } else {
            star(205, 32, 11)
        }

        // Face, ears and markings
        shape(fur, ink, 3.5) { p in
            p.move(57, 57)
            p.curve(55, 43, 53, 11, 61, 8)
            p.curve(67, 5, 86, 18, 95, 26)
            p.curve(109, 22, 131, 22, 145, 26)
            p.curve(154, 18, 173, 5, 179, 8)
            p.curve(187, 11, 185, 43, 183, 57)
            p.curve(208, 100, 165, 113, 120, 113)
            p.curve(75, 113, 32, 100, 57, 57)
            p.closeSubpath()
        }
        mirror {
            shape(0xF47965) { p in
                p.move(65, 46); p.curve(63, 35, 62, 20, 66, 19)
                p.curve(70, 18, 80, 26, 84, 30); p.curve(78, 32, 70, 39, 65, 46)
            }
            shape(stripe) { p in
                p.move(55, 66); p.line(58, 59); p.curve(82, 66, 77, 69, 55, 66)
                p.move(52, 80); p.line(52, 73); p.curve(74, 72, 72, 76, 52, 80)
                p.move(97, 27); p.line(108, 26); p.curve(109, 45, 105, 49, 97, 27)
            }
            box(72, 76, 18, 8, 4, 0xFF8163)
            shape(nil, ink, 2.6) { p in
                p.move(60, 79); p.line(36, 75)
                p.move(61, 85); p.line(39, 90)
            }
            if asleep {
                shape(nil, ink, 4.5) { p in
                    p.move(83, 64); p.curve(87, 72, 98, 72, 102, 64)
                }
            } else {
                box(86, 55, 14, 19, 7, ink)
                box(89, 58, 5, 5, 2.5, 0xFFFFFF)
            }
        }
        shape(stripe) { p in
            p.move(114, 25); p.line(126, 25); p.curve(124, 55, 116, 55, 114, 25)
        }
        shape(milk) { p in
            p.move(83, 105); p.curve(85, 83, 102, 71, 120, 71)
            p.curve(138, 71, 155, 83, 157, 105); p.line(83, 105)
        }
        shape(ink) { p in
            p.move(114, 74); p.curve(114, 70, 126, 70, 126, 74)
            p.curve(126, 76, 121, 80, 120, 80); p.curve(119, 80, 114, 76, 114, 74)
        }
        mirror {
            shape(nil, ink, 2.8) { p in
                p.move(120, 79); p.curve(120, 86, 111, 89, 107, 83)
            }
        }

        // Rounded keyboard with raised keys
        box(30, 99, 180, 39, 11, 0x192B35)
        box(32, 97, 176, 36, 10, 0x385361)
        for i in 0..<11 {
            box(CGFloat(39 + 15*i), 104, 12, 9, 2.5, 0xC7DCDC)
            if !(3...7).contains(i) {
                box(CGFloat(39 + 15*i), 117, 12, 9, 2.5, 0x82B8B9)
            }
        }
        box(84, 117, 72, 9, 2.5, 0xF6EEDA)
        mirror {
            shape(milk, ink) { p in
                p.move(59, 105); p.curve(60, 84, 96, 83, 96, 104)
                p.curve(96, 116, 59, 117, 59, 105)
            }
            shape(nil, 0xB27952, 2.2) { p in
                p.move(71, 111); p.line(72, 106)
                p.move(82, 112); p.line(82, 107)
            }
        }
    }
}
