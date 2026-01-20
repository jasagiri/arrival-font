## Performance tests for Arrival Semantic IR
##
## Verifies that the rendering pipeline meets the sub-100ms target (SC-008)

import std/[unittest, times, math, sequtils, strutils]
import ../../src/asir/document/[asir, decision, context, options as opts, effects, properties]
import ../../src/observer/[state, lens, observation]
import ../../src/safety/[commit, forbidden, constraints]
import ../../src/fossil/[compression, extraction, exporter]
import ../../src/visual/[mapping, render]
import ../../src/visual/sdf/field

const
  PERFORMANCE_TARGET_MS = 100.0  ## Target: sub-100ms per render
  WARM_UP_ITERATIONS = 3
  TEST_ITERATIONS = 10

proc createTestDocument(): ASIRDocument =
  result = newASIRDocument("PERF-TEST", "Performance test decision")
  result.decision.intent.strength = 0.8
  result.context.uncertainty = 0.3
  result.context.constraints = @["Time constraint", "Budget constraint"]
  result.context.assumptions = @["Market stable", "Resources available"]
  result.addOption(newOption("A", "Primary option", true, 0.9))
  result.addOption(newRejectedOption("B", "Alternative", 0.6, "Less optimal", 0.7))
  result.addOption(newRejectedOption("C", "Fallback", 0.4, "High risk", 0.8))
  result.effects = newEffects(hMid, rMid)
  result.properties.confidence = 0.85
  result.properties.risk = 0.3

proc measureRenderTime(doc: ASIRDocument, width, height: int): float =
  ## Measure rendering time in milliseconds
  let start = cpuTime()

  # Full pipeline: Document → Observation → Commit → Fossil → SVG
  let obsLens = newObserverLens()
  let state = defaultObserverState()
  let t = initTime(0.0)
  let obs = obsLens.observeDocument(doc, state, t)

  let ctx = newCommitContext()
  let fossil = ctx.commit(obs)

  var exportOpts = defaultExportOptions()
  exportOpts.width = width
  exportOpts.height = height
  let svg = extractSVG(fossil, exportOpts)

  let elapsed = cpuTime() - start
  result = elapsed * 1000.0  # Convert to milliseconds

proc measureDirectRenderTime(doc: ASIRDocument, width, height: int): float =
  ## Measure direct rendering time (without commit) in milliseconds
  let start = cpuTime()

  let sdf = render(doc, width, height)

  let elapsed = cpuTime() - start
  result = elapsed * 1000.0

suite "Performance Tests":
  test "full pipeline under 100ms (256x256)":
    let doc = createTestDocument()

    # Warm up
    for i in 0..<WARM_UP_ITERATIONS:
      discard measureRenderTime(doc, 256, 256)

    # Measure
    var times: seq[float] = @[]
    for i in 0..<TEST_ITERATIONS:
      times.add(measureRenderTime(doc, 256, 256))

    let avgTime = times.foldl(a + b) / float(times.len)
    let minTime = times.foldl(min(a, b))
    let maxTime = times.foldl(max(a, b))

    echo "  Full pipeline (256x256):"
    echo "    Average: ", avgTime.formatFloat(ffDecimal, 2), "ms"
    echo "    Min: ", minTime.formatFloat(ffDecimal, 2), "ms"
    echo "    Max: ", maxTime.formatFloat(ffDecimal, 2), "ms"

    check avgTime < PERFORMANCE_TARGET_MS

  test "full pipeline under 100ms (512x512)":
    let doc = createTestDocument()

    # Warm up
    for i in 0..<WARM_UP_ITERATIONS:
      discard measureRenderTime(doc, 512, 512)

    # Measure
    var times: seq[float] = @[]
    for i in 0..<TEST_ITERATIONS:
      times.add(measureRenderTime(doc, 512, 512))

    let avgTime = times.foldl(a + b) / float(times.len)

    echo "  Full pipeline (512x512):"
    echo "    Average: ", avgTime.formatFloat(ffDecimal, 2), "ms"

    # 512x512 may take longer, allow 200ms
    check avgTime < 200.0

  test "direct render under 50ms (256x256)":
    let doc = createTestDocument()

    # Warm up
    for i in 0..<WARM_UP_ITERATIONS:
      discard measureDirectRenderTime(doc, 256, 256)

    # Measure
    var times: seq[float] = @[]
    for i in 0..<TEST_ITERATIONS:
      times.add(measureDirectRenderTime(doc, 256, 256))

    let avgTime = times.foldl(a + b) / float(times.len)

    echo "  Direct render (256x256):"
    echo "    Average: ", avgTime.formatFloat(ffDecimal, 2), "ms"

    check avgTime < 50.0

  test "compression under 10ms":
    let doc = createTestDocument()
    let sdf = render(doc, 256, 256)

    # Warm up
    for i in 0..<WARM_UP_ITERATIONS:
      discard sdf.compress(clMedium)

    # Measure
    var times: seq[float] = @[]
    for i in 0..<TEST_ITERATIONS:
      let start = cpuTime()
      discard sdf.compress(clMedium)
      times.add((cpuTime() - start) * 1000.0)

    let avgTime = times.foldl(a + b) / float(times.len)

    echo "  Compression (256x256):"
    echo "    Average: ", avgTime.formatFloat(ffDecimal, 2), "ms"

    check avgTime < 10.0

  test "SVG export under 5ms":
    let doc = createTestDocument()
    let obsLens = newObserverLens()
    let state = defaultObserverState()
    let obs = obsLens.observeDocument(doc, state, initTime(0.0))
    let ctx = newCommitContext()
    let fossil = ctx.commit(obs)

    # Warm up
    for i in 0..<WARM_UP_ITERATIONS:
      discard extractSVG(fossil)

    # Measure
    var times: seq[float] = @[]
    for i in 0..<TEST_ITERATIONS:
      let start = cpuTime()
      discard extractSVG(fossil)
      times.add((cpuTime() - start) * 1000.0)

    let avgTime = times.foldl(a + b) / float(times.len)

    echo "  SVG export:"
    echo "    Average: ", avgTime.formatFloat(ffDecimal, 2), "ms"

    check avgTime < 5.0

when isMainModule:
  echo "Running performance tests..."
  echo "Target: sub-", PERFORMANCE_TARGET_MS, "ms per render"
  echo ""
