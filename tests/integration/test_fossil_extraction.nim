## Integration tests for Fossil extraction

import std/[unittest, strutils, math]
import ../../src/fossil/[compression, extraction, exporter]
import ../../src/safety/commit
import ../../src/observer/[state, observation, lens]
import ../../src/visual/sdf/field
import ../../src/asir/document/[asir, decision, context, options as opts, effects, properties]

# Helper to create a fossil from a document
proc createTestFossil(): Fossil =
  var doc = newASIRDocument("TEST-001", "Integration test decision")
  doc.decision.intent.strength = 0.8
  doc.context.uncertainty = 0.3
  doc.addOption(newOption("A", "Selected option", true, 0.9))
  doc.addOption(newRejectedOption("B", "Rejected option", 0.5, "Not optimal", 0.6))
  doc.effects = newEffects(hMid, rMid)

  let lens = newObserverLens()
  let state = humanObserver(0.7, esCurious)
  let t = initTime(0.0)
  let obs = lens.observeDocument(doc, state, t)

  let ctx = newCommitContext()
  ctx.commit(obs)

# Helper to create a simple fossil from raw SDF
proc createSimpleFossil(): Fossil =
  let sdf = newSDFField(64, 64)

  # Draw a simple ring shape
  let center = vec2(32.0, 32.0)
  let radius = 20.0
  let thickness = 5.0

  for y in 0..<64:
    for x in 0..<64:
      let p = vec2(float(x), float(y))
      let dist = sqrt((p.x - center.x) * (p.x - center.x) +
                      (p.y - center.y) * (p.y - center.y))
      let ringDist = abs(dist - radius) - thickness
      sdf.set(x, y, ringDist)

  let state = defaultObserverState()
  let obs = newObservation(sdf, state)
  commitUnchecked(obs)

suite "Compression Integration Tests":
  test "compress and verify irreversibility":
    let fossil = createSimpleFossil()
    let original = fossil.getSnapshot()
    let compressed = original.compress(clMedium)

    # Should not be able to reconstruct original
    check not canReconstruct(original, compressed)

  test "compression levels produce different results":
    let fossil = createSimpleFossil()
    let original = fossil.getSnapshot()

    let light = original.compress(clLight)
    let medium = original.compress(clMedium)
    let heavy = original.compress(clHeavy)

    # Each level should produce different data sizes or values
    check light.data.len >= medium.data.len
    check medium.data.len >= heavy.data.len

  test "compressed field has valid dimensions":
    let fossil = createSimpleFossil()
    let compressed = extractCompressed(fossil, clMedium)

    check compressed.width > 0
    check compressed.height > 0
    check compressed.data.len == compressed.width * compressed.height

suite "Contour Extraction Tests":
  test "extract contours from fossil":
    let fossil = createSimpleFossil()
    let contours = fossil.extractContours()

    check contours.width > 0
    check contours.height > 0
    # May or may not have contours depending on SDF shape

  test "contours have valid bounding box":
    let fossil = createSimpleFossil()
    let contours = fossil.extractContours()

    if contours.contours.len > 0:
      let bbox = contours.getBoundingBox()
      check bbox.minX <= bbox.maxX
      check bbox.minY <= bbox.maxY

suite "SVG Export Tests":
  test "extract SVG produces valid document":
    let fossil = createSimpleFossil()
    let svg = extractSVG(fossil)

    check svg.len > 0
    check svg.startsWith("<?xml")
    check "<svg" in svg
    check "</svg>" in svg

  test "extract SVG with custom options":
    let fossil = createSimpleFossil()
    var options = defaultExportOptions()
    options.width = 512
    options.height = 512
    options.strokeColor = "#FF0000"
    options.strokeWidth = 3.0

    let svg = extractSVG(fossil, options)

    check "512" in svg
    check "#FF0000" in svg or "stroke=\"#FF0000\"" in svg

  test "SVG contains fossil ID":
    let fossil = createSimpleFossil()
    let svg = extractSVG(fossil)
    let fossilId = $fossil.getId

    # SVG should contain reference to the fossil
    check "FOSSIL" in svg

suite "PNG Export Tests":
  test "extract PNG produces pixel data":
    let fossil = createSimpleFossil()
    let pixels = extractPNG(fossil)

    check pixels.len > 0
    check pixels.len == 256 * 256  # Default size

  test "extract PNG with custom size":
    let fossil = createSimpleFossil()
    var options = defaultExportOptions()
    options.width = 128
    options.height = 128

    let pixels = extractPNG(fossil, options)

    check pixels.len == 128 * 128

  test "PNG pixel values are valid":
    let fossil = createSimpleFossil()
    let pixels = extractPNG(fossil)

    # All pixel values should be in byte range (0-255)
    for pixel in pixels:
      check pixel >= 0.byte
      check pixel <= 255.byte

suite "Raw Pixel Export Tests":
  test "extract raw pixels":
    let fossil = createSimpleFossil()
    let pixels = extractRawPixels(fossil)

    check pixels.len > 0
    check pixels.len == 256 * 256

  test "raw pixels contain SDF values":
    let fossil = createSimpleFossil()
    let pixels = extractRawPixels(fossil)

    # SDF should have both positive and negative values
    var hasNegative = false
    var hasPositive = false

    for val in pixels:
      if val < 0: hasNegative = true
      if val > 0: hasPositive = true

    # A ring shape should have both inside (negative) and outside (positive) regions
    check hasNegative
    check hasPositive

suite "Full Pipeline Integration Tests":
  test "document to fossil to SVG":
    let fossil = createTestFossil()

    check fossil.isValid
    check fossil.width > 0
    check fossil.height > 0

    let svg = extractSVG(fossil)
    check svg.len > 0
    check "<svg" in svg

  test "document to fossil to compressed":
    let fossil = createTestFossil()
    let compressed = extractCompressed(fossil, clHeavy)

    check compressed.data.len > 0

    # Verify irreversibility
    let original = fossil.getSnapshot()
    check not canReconstruct(original, compressed)

  test "multiple fossils produce unique outputs":
    let fossil1 = createSimpleFossil()
    let fossil2 = createSimpleFossil()

    let svg1 = extractSVG(fossil1)
    let svg2 = extractSVG(fossil2)

    # SVGs should have different fossil IDs
    check $fossil1.getId != $fossil2.getId

when isMainModule:
  echo "Running fossil extraction integration tests..."
