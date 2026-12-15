import Testing
@testable import FokusKerja

struct AgentSpriteTests {
    private let allCombinations = AgentKind.allCases.flatMap { kind in
        AgentBotPose.allCases.map { (kind, $0) }
    }

    @Test func everySpriteIsTwelveByTwelve() {
        for (kind, pose) in allCombinations {
            #expect(AgentSprites.sprite(for: kind, pose: pose).isWellFormed, "\(kind) \(pose)")
        }
    }

    @Test func everySpriteOnlyUsesItsPaletteKeys() {
        for (kind, pose) in allCombinations {
            let used = AgentSprites.sprite(for: kind, pose: pose).keys
            let known = Set(AgentSprites.palette(for: kind).keys)
            #expect(used.isSubset(of: known), "\(kind) \(pose) uses \(used.subtracting(known))")
        }
    }

    @Test func theTwoWorkingFramesDiffer() {
        for kind in AgentKind.allCases {
            #expect(
                AgentSprites.sprite(for: kind, pose: .workA) != AgentSprites.sprite(for: kind, pose: .workB),
                "\(kind)"
            )
        }
    }

    @Test func everyPoseOfAnAgentIsDistinct() {
        for kind in AgentKind.allCases {
            let sprites = AgentBotPose.allCases.map { AgentSprites.sprite(for: kind, pose: $0).rows }
            #expect(Set(sprites).count == sprites.count, "\(kind)")
        }
    }

    @Test func theSpeciesLookDifferent() {
        #expect(
            AgentSprites.sprite(for: .omp, pose: .sleep) != AgentSprites.sprite(for: .claudeCode, pose: .sleep)
        )
    }

    @Test func theTwoSpeciesUseDifferentColors() {
        let omp = AgentSprites.palette(for: .omp)
        let claude = AgentSprites.palette(for: .claudeCode)
        #expect(omp["b"] != claude["b"])
        #expect(omp["o"] != claude["o"])
    }
}

struct PixelSpriteTests {
    @Test func adjacentCellsOfOneKeyMergeIntoOneRun() {
        let sprite = PixelSprite(["..aab.", "b....b"] + Array(repeating: "......", count: 10))
        #expect(sprite.runs == [
            .init(row: 0, column: 2, length: 2, key: "a"),
            .init(row: 0, column: 4, length: 1, key: "b"),
            .init(row: 1, column: 0, length: 1, key: "b"),
            .init(row: 1, column: 5, length: 1, key: "b"),
        ])
    }

    @Test func runsCoverEveryPaintedCellExactlyOnce() {
        for kind in AgentKind.allCases {
            for pose in AgentBotPose.allCases {
                let sprite = AgentSprites.sprite(for: kind, pose: pose)
                let painted = sprite.rows.joined().filter { $0 != "." }.count
                #expect(sprite.runs.map(\.length).reduce(0, +) == painted, "\(kind) \(pose)")
            }
        }
    }

    @Test func aBlankSpriteHasNoRunsAndNoKeys() {
        let blank = PixelSprite(Array(repeating: String(repeating: ".", count: 12), count: 12))
        #expect(blank.runs.isEmpty)
        #expect(blank.keys.isEmpty)
        #expect(blank.isWellFormed)
    }

    @Test func aWrongSizedSpriteIsNotWellFormed() {
        #expect(!PixelSprite(["..."]).isWellFormed)
        #expect(!PixelSprite(Array(repeating: "...", count: 12)).isWellFormed)
    }
}
