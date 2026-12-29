//
//  WorldGenerator.swift
//  Zelraria
//
//  Deterministic, chunk-free procedural world. The full 160x160 tile kingdom is
//  generated once into an SKTileMapNode plus a lightweight TileKind grid, which
//  the mining system mutates and the collision solver queries.
//

import SpriteKit
import UIKit

// MARK: - Seeded randomness

struct SplitMix64: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) {
        state = seed &+ 0x9E3779B97F4A7C15
    }

    mutating func next() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }

    mutating func unit() -> Double {
        Double(next() >> 11) / Double(UInt64(1) << 53)
    }

    mutating func int(in range: ClosedRange<Int>) -> Int {
        guard range.upperBound > range.lowerBound else { return range.lowerBound }
        let span = range.upperBound - range.lowerBound + 1
        return range.lowerBound + Int(unit() * Double(span))
    }
}

struct ValueNoise {
    let seed: UInt64

    func value(_ x: Double, _ y: Double) -> Double {
        let xi = Int(floor(x))
        let yi = Int(floor(y))
        let tx = x - Double(xi)
        let ty = y - Double(yi)
        let sx = tx * tx * (3 - 2 * tx)
        let sy = ty * ty * (3 - 2 * ty)

        let v00 = hash(xi, yi)
        let v10 = hash(xi + 1, yi)
        let v01 = hash(xi, yi + 1)
        let v11 = hash(xi + 1, yi + 1)

        let a = v00 + (v10 - v00) * sx
        let b = v01 + (v11 - v01) * sx
        return a + (b - a) * sy
    }

    func fractal(_ x: Double, _ y: Double, octaves: Int, persistence: Double = 0.5) -> Double {
        var total = 0.0
        var amplitude = 1.0
        var frequency = 1.0
        var normalization = 0.0
        for _ in 0..<octaves {
            total += value(x * frequency, y * frequency) * amplitude
            normalization += amplitude
            amplitude *= persistence
            frequency *= 2
        }
        guard normalization > 0 else { return 0 }
        return total / normalization
    }

    private func hash(_ x: Int, _ y: Int) -> Double {
        var h = seed &+ UInt64(bitPattern: Int64(x)) &* 0x9E3779B185EBCA87
        h ^= UInt64(bitPattern: Int64(y)) &* 0xC2B2AE3D27D4EB4F
        h ^= h >> 33
        h = h &* 0xFF51AFD7ED558CCD
        h ^= h >> 33
        h = h &* 0xC4CEB9FE1A85EC53
        h ^= h >> 33
        return Double(h >> 11) / Double(UInt64(1) << 53)
    }
}

// MARK: - World

final class WorldGenerator {
    static let tileSize: CGFloat = 32

    let columns: Int
    let rows: Int
    let seed: UInt64
    private(set) var grid: [TileKind]
    private(set) var surfaceRows: [Int]
    private(set) var dungeons: [DungeonSite]
    let tileMap: SKTileMapNode
    let playerSpawn: CGPoint
    /// Flat glade to the east of camp where the level guardian and waygate stand.
    let waygatePoint: CGPoint

    struct DungeonSite {
        let name: String
        let bossName: String
        let centerCol: Int
        let centerRow: Int
        let entranceCol: Int

        var centerPoint: CGPoint {
            CGPoint(x: (CGFloat(centerCol) + 0.5) * WorldGenerator.tileSize,
                    y: (CGFloat(centerRow) + 0.5) * WorldGenerator.tileSize)
        }
    }

    var worldSize: CGSize {
        CGSize(width: CGFloat(columns) * Self.tileSize, height: CGFloat(rows) * Self.tileSize)
    }

    // MARK: Generation

    init(seed: UInt64, columns: Int = 160, rows: Int = 160) {
        self.seed = seed
        self.columns = columns
        self.rows = rows

        let spawnCol = max(6, Int(Double(columns) * 0.14))
        let arenaCol = min(columns - 12, spawnCol + 13)

        var rng = SplitMix64(seed: seed)
        let terrainNoise = ValueNoise(seed: seed &* 31 &+ 7)
        let caveNoise = ValueNoise(seed: seed &* 9973 &+ 17)
        let detailNoise = ValueNoise(seed: seed &+ 4099)

        var surfaceRows = [Int](repeating: rows - 58, count: columns)
        for col in 0..<columns {
            let rolling = terrainNoise.fractal(Double(col) * 0.028, 11.7, octaves: 3)
            let hills = terrainNoise.value(Double(col) * 0.13, 51.5)
            let height = Double(rows) - 62.0 + rolling * 19.0 + hills * 3.5
            surfaceRows[col] = min(rows - 14, max(rows - 86, Int(height)))
        }

        // Flatten a small glade around the spawn so the knight starts on solid ground.
        let gladeRow = surfaceRows[spawnCol]
        for col in max(0, spawnCol - 3)...min(columns - 1, spawnCol + 3) {
            surfaceRows[col] = gladeRow
        }

        // Flatten the waygate arena east of camp.
        let arenaRow = surfaceRows[arenaCol]
        for col in max(0, arenaCol - 6)...min(columns - 1, arenaCol + 6) {
            surfaceRows[col] = arenaRow
        }

        var grid = [TileKind](repeating: .air, count: columns * rows)
        let index: (Int, Int) -> Int = { col, row in row * columns + col }

        // 1. Terrain shell.
        for col in 0..<columns {
            let surface = surfaceRows[col]
            let sandy = detailNoise.value(Double(col) * 0.052, 3.7) > 0.76
            for row in 0...surface {
                let depth = surface - row
                let kind: TileKind
                if row <= 1 {
                    kind = .bedrock
                } else if depth == 0 {
                    kind = sandy ? .sand : .grass
                } else if depth <= 4 {
                    kind = sandy ? .sand : .dirt
                } else {
                    kind = .stone
                }
                grid[index(col, row)] = kind
            }
        }

        // 2. Caves and worm tunnels.
        for col in 2..<(columns - 2) {
            let surface = surfaceRows[col]
            for row in 2..<max(3, surface - 5) {
                let x = Double(col) * 0.088
                let y = Double(row) * 0.088
                let cave = caveNoise.fractal(x, y, octaves: 3)
                let worm = abs(caveNoise.value(x * 0.55, y * 2.0) - 0.5)
                if cave > 0.615 || worm < 0.028 {
                    grid[index(col, row)] = .air
                }
            }
        }

        // 3. Ore veins guaranteed by a random walk rather than pure noise luck.
        func scatter(_ kind: TileKind, veins: Int, minDepth: Int, maxDepth: Int, length: Int) {
            for _ in 0..<veins {
                let col = rng.int(in: 4...(columns - 5))
                let surface = surfaceRows[col]
                var currentCol = col
                var currentRow = surface - rng.int(in: minDepth...maxDepth)
                for _ in 0..<length {
                    if currentCol > 2, currentCol < columns - 3,
                       currentRow > 2, currentRow < surface - 2 {
                        let idx = index(currentCol, currentRow)
                        if grid[idx] == .stone {
                            grid[idx] = kind
                        }
                    }
                    currentCol += rng.int(in: -1...1)
                    currentRow += rng.int(in: -1...1)
                }
            }
        }

        scatter(.ironOre, veins: 110, minDepth: 6, maxDepth: 46, length: 5)
        scatter(.goldOre, veins: 54, minDepth: 22, maxDepth: 58, length: 4)
        scatter(.crystalOre, veins: 34, minDepth: 36, maxDepth: 70, length: 3)

        // 4. Buried temples.
        var dungeons: [DungeonSite] = []

        func carveDungeon(name: String, bossName: String, centerCol: Int, centerRow: Int) {
            let halfWidth = 20
            let halfHeight = 10
            let minCol = max(4, centerCol - halfWidth)
            let maxCol = min(columns - 5, centerCol + halfWidth)
            let minRow = max(3, centerRow - halfHeight)
            let maxRow = min(rows - 5, centerRow + halfHeight)

            // Outer sarcophagus of ancient brick, hollow rooms of temple floor.
            for col in minCol...maxCol {
                for row in minRow...maxRow {
                    let border = col == minCol || col == maxCol || row == minRow || row == maxRow
                    grid[index(col, row)] = border ? .ancientBrick : .dungeonFloor
                }
            }

            // Two interior walls with a central doorway.
            for wallCol in [centerCol - 10, centerCol + 10] where wallCol > minCol + 1 && wallCol < maxCol - 1 {
                for row in (minRow + 1)..<maxRow {
                    if abs(row - centerRow) > 1 {
                        grid[index(wallCol, row)] = .mossyBrick
                    }
                }
            }

            // Boss chamber pillars.
            for offset in [(-5, -4), (5, -4), (-5, 4), (5, 4)] {
                let col = centerCol + offset.0
                let row = centerRow + offset.1
                if col > minCol + 1, col < maxCol - 1, row > minRow + 1, row < maxRow - 1 {
                    grid[index(col, row)] = .mossyBrick
                }
            }

            // Ore-rich side chambers (reachable with a tier-2 pickaxe).
            for ((offsetCol, offsetRow), kind) in [
                ((-15, -5), TileKind.goldOre),
                ((-13, 4), .crystalOre),
                ((14, -4), .goldOre),
                ((15, 5), .crystalOre),
                ((0, -7), .goldOre)
            ] {
                let col = centerCol + offsetCol
                let row = centerRow + offsetRow
                if col > minCol + 1, col < maxCol - 1, row > minRow + 1, row < maxRow - 1,
                   grid[index(col, row)] == .dungeonFloor {
                    grid[index(col, row)] = kind
                }
            }

            // Sealed reliquary: tier-3 ancient brick around a cluster of crystals.
            let vaultCol = maxCol - 8
            let vaultRow = minRow + 7
            for col in (vaultCol - 2)...(vaultCol + 2) {
                for row in (vaultRow - 2)...(vaultRow + 2) {
                    guard col > minCol, col < maxCol, row > minRow, row < maxRow else { continue }
                    let border = col == vaultCol - 2 || col == vaultCol + 2 || row == vaultRow - 2 || row == vaultRow + 2
                    if border {
                        grid[index(col, row)] = .ancientBrick
                    } else {
                        grid[index(col, row)] = .dungeonFloor
                    }
                }
            }
            grid[index(vaultCol, vaultRow)] = .crystalOre
            grid[index(vaultCol + 1, vaultRow)] = .goldOre

            // Entrance shaft up to the surface.
            let entranceCol = centerCol - 15
            for row in minRow...(surfaceRows[entranceCol] + 1) {
                for col in entranceCol...(entranceCol + 1) where col < columns - 2 {
                    grid[index(col, row)] = .air
                    if row <= surfaceRows[col] && row > 2 {
                        // Keep a floor at the very bottom of the shaft.
                        if row == minRow {
                            grid[index(col, row)] = .dungeonFloor
                        }
                    }
                }
            }

            // Landmark pillars at the surface entrance.
            for col in [entranceCol - 1, entranceCol + 2] where col > 2 && col < columns - 3 {
                let surface = surfaceRows[col]
                for row in max(2, surface - 2)...surface {
                    grid[index(col, row)] = .ancientBrick
                }
            }

            dungeons.append(DungeonSite(name: name,
                                        bossName: bossName,
                                        centerCol: centerCol,
                                        centerRow: centerRow,
                                        entranceCol: entranceCol))
        }

        carveDungeon(name: "Sunken Vault",
                     bossName: "The Bound Warden",
                     centerCol: Int(Double(columns) * 0.56),
                     centerRow: max(20, rows / 3))
        carveDungeon(name: "Ossuary of Kings",
                     bossName: "The Bone Regent",
                     centerCol: Int(Double(columns) * 0.72),
                     centerRow: max(16, rows / 5))

        // 5. Unbreakable border.
        for col in 0..<columns {
            for row in 0..<2 {
                grid[index(col, row)] = .bedrock
            }
            for row in (rows - 2)..<rows {
                grid[index(col, row)] = .bedrock
            }
        }
        for row in 0..<rows {
            for col in 0..<2 {
                grid[index(col, row)] = .bedrock
            }
            for col in (columns - 2)..<columns {
                grid[index(col, row)] = .bedrock
            }
        }

        self.grid = grid
        self.surfaceRows = surfaceRows
        self.dungeons = dungeons

        // Build the single large SKTileMapNode (the iPhone 8 loves one draw node).
        var groups: [SKTileGroup] = []
        for kind in TileKind.allCases where kind != .air {
            if let group = TextureFactory.tileGroup(for: kind) {
                groups.append(group)
            }
        }
        let tileSet = SKTileSet(tileGroups: groups)
        let map = SKTileMapNode(tileSet: tileSet,
                                columns: columns,
                                rows: rows,
                                tileSize: CGSize(width: Self.tileSize, height: Self.tileSize))
        map.anchorPoint = .zero
        map.position = .zero
        map.enableAutomapping = false
        map.zPosition = 0

        for col in 0..<columns {
            for row in 0..<rows {
                let kind = grid[index(col, row)]
                if kind != .air, let group = TextureFactory.tileGroup(for: kind) {
                    map.setTileGroup(group, forColumn: col, row: row)
                }
            }
        }
        self.tileMap = map

        self.playerSpawn = CGPoint(x: (CGFloat(spawnCol) + 0.5) * Self.tileSize,
                                   y: (CGFloat(surfaceRows[spawnCol]) + 1.5) * Self.tileSize)
        self.waygatePoint = CGPoint(x: (CGFloat(arenaCol) + 0.5) * Self.tileSize,
                                    y: (CGFloat(surfaceRows[arenaCol]) + 1.5) * Self.tileSize)
    }

    // MARK: Tile access

    func contains(col: Int, row: Int) -> Bool {
        col >= 0 && col < columns && row >= 0 && row < rows
    }

    func tile(col: Int, row: Int) -> TileKind {
        guard contains(col: col, row: row) else { return .bedrock }
        return grid[row * columns + col]
    }

    func tile(at point: CGPoint) -> TileKind {
        let coordinate = tileCoordinate(for: point)
        return tile(col: coordinate.col, row: coordinate.row)
    }

    @discardableResult
    func setTile(_ kind: TileKind, col: Int, row: Int) -> Bool {
        guard contains(col: col, row: row) else { return false }
        let idx = row * columns + col
        guard grid[idx] != kind else { return false }
        grid[idx] = kind
        tileMap.setTileGroup(kind == .air ? nil : TextureFactory.tileGroup(for: kind),
                             forColumn: col, row: row)
        return true
    }

    func tileCoordinate(for point: CGPoint) -> (col: Int, row: Int) {
        (col: Int(floor(point.x / Self.tileSize)),
         row: Int(floor(point.y / Self.tileSize)))
    }

    func worldPoint(col: Int, row: Int) -> CGPoint {
        CGPoint(x: (CGFloat(col) + 0.5) * Self.tileSize,
                y: (CGFloat(row) + 0.5) * Self.tileSize)
    }

    func surfaceRow(forColumn col: Int) -> Int {
        guard col >= 0, col < surfaceRows.count else { return rows - 58 }
        return surfaceRows[col]
    }

    func depthMeters(at point: CGPoint) -> Int {
        let coordinate = tileCoordinate(for: point)
        let surface = surfaceRow(forColumn: coordinate.col)
        return max(0, (surface - coordinate.row) * 2)
    }

    // MARK: Collision

    func isSolid(col: Int, row: Int) -> Bool {
        guard contains(col: col, row: row) else { return true }
        return grid[row * columns + col].isSolid
    }

    func isSolid(at point: CGPoint) -> Bool {
        let coordinate = tileCoordinate(for: point)
        return isSolid(col: coordinate.col, row: coordinate.row)
    }

    func collides(center: CGPoint, radius: CGFloat) -> Bool {
        let minCol = Int(floor((center.x - radius) / Self.tileSize))
        let maxCol = Int(floor((center.x + radius) / Self.tileSize))
        let minRow = Int(floor((center.y - radius) / Self.tileSize))
        let maxRow = Int(floor((center.y + radius) / Self.tileSize))
        guard minCol <= maxCol, minRow <= maxRow else { return true }

        for col in minCol...maxCol {
            for row in minRow...maxRow {
                if isSolid(col: col, row: row) { return true }
            }
        }
        return false
    }

    /// Axis-separated AABB slide against the tile grid.
    func resolveMove(from position: CGPoint, delta: CGVector, radius: CGFloat) -> CGPoint {
        var result = position

        if delta.dx != 0 {
            let candidateX = result.x + delta.dx
            if !collides(center: CGPoint(x: candidateX, y: result.y), radius: radius) {
                result.x = candidateX
            } else {
                // Nudge up to half a point to slide along faces smoothly.
                let nudge = CGPoint(x: candidateX, y: result.y + (delta.dx > 0 ? 0.5 : -0.5))
                if !collides(center: nudge, radius: radius) {
                    result.x = candidateX
                    result.y = nudge.y
                }
            }
        }

        if delta.dy != 0 {
            let candidateY = result.y + delta.dy
            if !collides(center: CGPoint(x: result.x, y: candidateY), radius: radius) {
                result.y = candidateY
            } else {
                let nudge = CGPoint(x: result.x + (delta.dy > 0 ? 0.5 : -0.5), y: candidateY)
                if !collides(center: nudge, radius: radius) {
                    result.y = candidateY
                    result.x = nudge.x
                }
            }
        }

        return result
    }

    /// Finds a nearby walkable point, used for spawns and enemy placement.
    func findOpenPoint(near point: CGPoint, radius: CGFloat = 12, maxAttempts: Int = 24) -> CGPoint? {
        if !collides(center: point, radius: radius) { return point }
        for attempt in 0..<maxAttempts {
            let angle = Double(attempt) * 1.37
            let distance = CGFloat(24 + attempt * 12)
            let candidate = CGPoint(x: point.x + cos(angle) * distance,
                                    y: point.y + sin(angle) * distance)
            if !collides(center: candidate, radius: radius), contains(point: candidate) {
                return candidate
            }
        }
        return nil
    }

    func contains(point: CGPoint) -> Bool {
        point.x > 0 && point.x < worldSize.width && point.y > 0 && point.y < worldSize.height
    }

    // MARK: Dungeon helpers

    func dungeon(containing point: CGPoint) -> DungeonSite? {
        dungeons.first { site in
            let center = site.centerPoint
            return abs(center.x - point.x) < 26 * Self.tileSize &&
                   abs(center.y - point.y) < 14 * Self.tileSize
        }
    }
}
