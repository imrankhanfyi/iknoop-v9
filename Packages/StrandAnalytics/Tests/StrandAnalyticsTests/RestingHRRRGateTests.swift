import XCTest
@testable import StrandAnalytics
import WhoopProtocol

/// Fork patch: night-relative R-R-density gate on `SleepStager.sessionRestingHR` (re-port of fork
/// commit 37fa3640 onto upstream's #1943 bin gate). A beat-detector collapse emits a FULL,
/// plausible-looking bin of depressed HR while R-R logging nearly stops; #1943 (n ≥ 5, mean ≥ 25)
/// passes it, so it must be the R-R density that bars it from winning the floor.
final class RestingHRRRGateTests: XCTestCase {
    private let start = 1_000_000
    private let bins = 12                       // one hour of 5-min bins
    private var end: Int { start + bins * 300 }

    /// 1 Hz HR across every bin at `bpm`, except `artifactBin`, which reads `artifactBpm`.
    private func hr(bpm: Int, artifactBin: Int? = nil, artifactBpm: Int = 42) -> [HRSample] {
        (0..<(bins * 300)).map { i in
            let b = i / 300
            return HRSample(ts: start + i, bpm: b == artifactBin ? artifactBpm : bpm)
        }
    }

    /// `perBin` R-R intervals spread across every bin, except `sparseBin`, which gets `sparseCount`.
    private func rr(perBin: Int, sparseBin: Int? = nil, sparseCount: Int = 4) -> [RRInterval] {
        (0..<bins).flatMap { b -> [RRInterval] in
            let n = b == sparseBin ? sparseCount : perBin
            return (0..<n).map { k in RRInterval(ts: start + b * 300 + (k * 300) / max(n, 1), rrMs: 1050) }
        }
    }

    /// The observed failure: a full collapse bin at 42 bpm with ~4 R-R wins without R-R; with R-R it is barred.
    func testCollapseBinIsBarredWhenRRIsSupplied() {
        let h = hr(bpm: 57, artifactBin: 9)
        XCTAssertEqual(SleepStager.sessionRestingHR(start: start, end: end, hr: h), 42,
                       "precondition: #1943 alone lets the full 42 bpm collapse bin win")
        let r = rr(perBin: 280, sparseBin: 9, sparseCount: 4)
        XCTAssertEqual(SleepStager.sessionRestingHR(start: start, end: end, hr: h, rr: r), 57)
    }

    /// A genuinely low bin WITH normal R-R density is a real resting floor and must still win.
    func testGenuineLowBinWithNormalRRStillWins() {
        let h = hr(bpm: 57, artifactBin: 9, artifactBpm: 50)
        let r = rr(perBin: 280)
        XCTAssertEqual(SleepStager.sessionRestingHR(start: start, end: end, hr: h, rr: r), 50)
    }

    /// No R-R (the default) leaves upstream behaviour byte-identical.
    func testNoRRIsIdenticalToUpstream() {
        let h = hr(bpm: 57, artifactBin: 3)
        XCTAssertEqual(SleepStager.sessionRestingHR(start: start, end: end, hr: h, rr: []),
                       SleepStager.sessionRestingHR(start: start, end: end, hr: h))
    }

    /// An R-R-poor night (median density < rhrMinNightRRDensityToGate) has no reliable reference: gate inactive.
    func testRRPoorNightLeavesGateInactive() {
        let h = hr(bpm: 57, artifactBin: 9)
        let r = rr(perBin: 10, sparseBin: 9, sparseCount: 0)   // 10/300 ≈ 0.03 per HR sample
        XCTAssertEqual(SleepStager.sessionRestingHR(start: start, end: end, hr: h, rr: r), 42)
    }
}
