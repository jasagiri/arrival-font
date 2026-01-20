## Unit tests for the SDF library

import std/[unittest, math]
import ../../src/visual/sdf/[field, primitives, operations]

suite "Vec2 Tests":
  test "vec2 creation":
    let v = vec2(3.0, 4.0)
    check v.x == 3.0
    check v.y == 4.0

  test "vec2 addition":
    let a = vec2(1.0, 2.0)
    let b = vec2(3.0, 4.0)
    let c = a + b
    check c.x == 4.0
    check c.y == 6.0

  test "vec2 subtraction":
    let a = vec2(5.0, 7.0)
    let b = vec2(2.0, 3.0)
    let c = a - b
    check c.x == 3.0
    check c.y == 4.0

  test "vec2 length":
    let v = vec2(3.0, 4.0)
    check abs(v.length - 5.0) < 0.0001

  test "vec2 normalize":
    let v = vec2(3.0, 4.0)
    let n = v.normalize
    check abs(n.length - 1.0) < 0.0001

  test "vec2 dot product":
    let a = vec2(1.0, 0.0)
    let b = vec2(0.0, 1.0)
    check dot(a, b) == 0.0  # Perpendicular

suite "SDFField Tests":
  test "create field":
    let field = newSDFField(64, 64, 1.0)
    check field.width == 64
    check field.height == 64
    check field.resolution == 1.0
    check field.data.len == 64 * 64

  test "get and set":
    let field = newSDFField(10, 10)
    field.set(5, 5, 42.0)
    check field.get(5, 5) == 42.0

  test "world coordinates":
    let field = newSDFField(100, 100, 1.0)
    let center = field.getWorld(50, 50)
    check abs(center.x) < 0.5
    check abs(center.y) < 0.5

  test "fill":
    let field = newSDFField(10, 10)
    field.fill(5.0)
    for i in 0..<field.data.len:
      check field.data[i] == 5.0

suite "SDF Primitives Tests":
  test "circle inside":
    let circle = sdfCircle(vec2(0.0, 0.0), 10.0)
    check circle(vec2(0.0, 0.0)) < 0  # Inside
    check circle(vec2(5.0, 0.0)) < 0  # Inside

  test "circle outside":
    let circle = sdfCircle(vec2(0.0, 0.0), 10.0)
    check circle(vec2(15.0, 0.0)) > 0  # Outside

  test "circle on boundary":
    let circle = sdfCircle(vec2(0.0, 0.0), 10.0)
    check abs(circle(vec2(10.0, 0.0))) < 0.0001  # On boundary

  test "ring":
    let ring = sdfRing(vec2(0.0, 0.0), 10.0, 2.0)
    check ring(vec2(10.0, 0.0)) < 0  # On ring
    check ring(vec2(0.0, 0.0)) > 0   # Center is outside ring

  test "line segment":
    let line = sdfLine(vec2(-5.0, 0.0), vec2(5.0, 0.0), 2.0)
    check line(vec2(0.0, 0.0)) < 0  # On line
    check line(vec2(0.0, 5.0)) > 0  # Above line

  test "render circle to field":
    let field = newSDFField(100, 100, 1.0)
    let circle = sdfCircle(vec2(0.0, 0.0), 20.0)
    field.renderSDF(circle)
    # Center should be inside (negative)
    check field.get(50, 50) < 0
    # Corner should be outside (positive)
    check field.get(0, 0) > 0

suite "SDF Operations Tests":
  test "union":
    let a = sdfCircle(vec2(-5.0, 0.0), 10.0)
    let b = sdfCircle(vec2(5.0, 0.0), 10.0)
    let u = sdfUnion(a, b)
    # Point between circles should be inside union
    check u(vec2(0.0, 0.0)) < 0

  test "intersection":
    let a = sdfCircle(vec2(-5.0, 0.0), 10.0)
    let b = sdfCircle(vec2(5.0, 0.0), 10.0)
    let i = sdfIntersection(a, b)
    # Center is in both circles
    check i(vec2(0.0, 0.0)) < 0
    # Far left is only in first circle
    check i(vec2(-10.0, 0.0)) > 0

  test "difference":
    let a = sdfCircle(vec2(0.0, 0.0), 20.0)
    let b = sdfCircle(vec2(0.0, 0.0), 10.0)
    let d = sdfDifference(a, b)
    # Center should be outside (subtracted)
    check d(vec2(0.0, 0.0)) > 0
    # Ring area should be inside
    check d(vec2(15.0, 0.0)) < 0

  test "smooth union":
    let a = sdfCircle(vec2(-5.0, 0.0), 5.0)
    let b = sdfCircle(vec2(5.0, 0.0), 5.0)
    let smooth = sdfSmoothUnion(a, b, 2.0)
    # Should still be a valid SDF
    check smooth(vec2(-10.0, 0.0)) < 0

  test "translate":
    let c = sdfCircle(vec2(0.0, 0.0), 5.0)
    let t = sdfTranslate(c, vec2(10.0, 0.0))
    # Original center is now outside
    check t(vec2(0.0, 0.0)) > 0
    # New center is inside
    check t(vec2(10.0, 0.0)) < 0

  test "scale":
    let c = sdfCircle(vec2(0.0, 0.0), 5.0)
    let s = sdfScale(c, 2.0)
    # Point at radius 5 is now inside (scaled to radius 10)
    check s(vec2(5.0, 0.0)) < 0
    # Point at radius 10 is on boundary
    check abs(s(vec2(10.0, 0.0))) < 0.1

  test "noise distortion":
    let c = sdfCircle(vec2(0.0, 0.0), 10.0)
    let noisy = sdfNoise(c, 1.0, 0.1)
    # Should still produce values
    discard noisy(vec2(0.0, 0.0))
    discard noisy(vec2(10.0, 0.0))

  test "wobble distortion":
    let c = sdfCircle(vec2(0.0, 0.0), 10.0)
    let wobbly = sdfWobble(c, 1.0, 4.0)
    # Should still produce values
    discard wobbly(vec2(0.0, 0.0))

suite "Field Operations Tests":
  test "field union":
    let a = newSDFField(10, 10)
    let b = newSDFField(10, 10)
    a.fill(5.0)
    b.fill(3.0)
    let u = fieldUnion(a, b)
    for i in 0..<u.data.len:
      check u.data[i] == 3.0

  test "field intersection":
    let a = newSDFField(10, 10)
    let b = newSDFField(10, 10)
    a.fill(5.0)
    b.fill(3.0)
    let i = fieldIntersection(a, b)
    for j in 0..<i.data.len:
      check i.data[j] == 5.0

  test "add noise to field":
    let field = newSDFField(20, 20)
    field.fill(0.0)
    field.addNoise(1.0, 0.2)
    # Values should vary due to noise
    var hasVariation = false
    for i in 1..<field.data.len:
      if field.data[i] != field.data[0]:
        hasVariation = true
        break
    check hasVariation

when isMainModule:
  echo "Running SDF tests..."
