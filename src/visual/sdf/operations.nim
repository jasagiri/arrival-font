## SDF Operations
##
## Boolean operations and modifiers for combining SDF primitives
## into complex Arrival semantic shapes.

import std/[math, random]
import field
import primitives

# Boolean Operations

proc sdfUnion*(a, b: SDFFunc): SDFFunc =
  ## Union of two SDFs (min operation)
  result = proc(p: Vec2): float =
    min(a(p), b(p))

proc sdfIntersection*(a, b: SDFFunc): SDFFunc =
  ## Intersection of two SDFs (max operation)
  result = proc(p: Vec2): float =
    max(a(p), b(p))

proc sdfDifference*(a, b: SDFFunc): SDFFunc =
  ## Difference: a minus b
  result = proc(p: Vec2): float =
    max(a(p), -b(p))

proc sdfSmoothUnion*(a, b: SDFFunc, k: float): SDFFunc =
  ## Smooth union with blending factor k
  ## Larger k = smoother blend, smaller k = sharper
  result = proc(p: Vec2): float =
    let da = a(p)
    let db = b(p)
    let h = clamp(0.5 + 0.5 * (db - da) / k, 0.0, 1.0)
    lerp(db, da, h) - k * h * (1.0 - h)

proc sdfSmoothIntersection*(a, b: SDFFunc, k: float): SDFFunc =
  ## Smooth intersection with blending factor k
  result = proc(p: Vec2): float =
    let da = a(p)
    let db = b(p)
    let h = clamp(0.5 - 0.5 * (db - da) / k, 0.0, 1.0)
    lerp(db, da, h) + k * h * (1.0 - h)

proc sdfSmoothDifference*(a, b: SDFFunc, k: float): SDFFunc =
  ## Smooth difference with blending factor k
  result = proc(p: Vec2): float =
    let da = a(p)
    let db = -b(p)
    let h = clamp(0.5 - 0.5 * (db - da) / k, 0.0, 1.0)
    lerp(db, da, h) + k * h * (1.0 - h)

# Modifiers

proc sdfOnion*(sdf: SDFFunc, thickness: float): SDFFunc =
  ## Create a hollow version of an SDF (shell)
  result = proc(p: Vec2): float =
    abs(sdf(p)) - thickness

proc sdfRound*(sdf: SDFFunc, radius: float): SDFFunc =
  ## Round the corners of an SDF
  result = proc(p: Vec2): float =
    sdf(p) - radius

proc sdfAnnular*(sdf: SDFFunc, radius: float): SDFFunc =
  ## Create an annular (ring-like) version
  result = proc(p: Vec2): float =
    abs(sdf(p)) - radius

proc sdfTranslate*(sdf: SDFFunc, offset: Vec2): SDFFunc =
  ## Translate an SDF
  result = proc(p: Vec2): float =
    sdf(p - offset)

proc sdfScale*(sdf: SDFFunc, scale: float): SDFFunc =
  ## Scale an SDF uniformly
  result = proc(p: Vec2): float =
    sdf(p / scale) * scale

proc sdfRotate*(sdf: SDFFunc, angle: float): SDFFunc =
  ## Rotate an SDF around origin
  let c = cos(angle)
  let s = sin(angle)
  result = proc(p: Vec2): float =
    let rotated = vec2(c * p.x + s * p.y, -s * p.x + c * p.y)
    sdf(rotated)

# Noise and Distortion

proc noise2D(x, y: float): float =
  ## Simple 2D noise function using sine waves
  ## Not cryptographically secure, but sufficient for visual effects
  let n = sin(x * 12.9898 + y * 78.233) * 43758.5453
  n - floor(n)

proc smoothNoise2D(x, y: float): float =
  ## Smoothed noise using bilinear interpolation
  let x0 = floor(x)
  let y0 = floor(y)
  let fx = x - x0
  let fy = y - y0

  let n00 = noise2D(x0, y0)
  let n10 = noise2D(x0 + 1, y0)
  let n01 = noise2D(x0, y0 + 1)
  let n11 = noise2D(x0 + 1, y0 + 1)

  let nx0 = lerp(n00, n10, fx)
  let nx1 = lerp(n01, n11, fx)
  lerp(nx0, nx1, fy)

proc perlinNoise2D*(x, y: float, octaves: int = 4, persistence: float = 0.5): float =
  ## Multi-octave Perlin-like noise
  var total = 0.0
  var frequency = 1.0
  var amplitude = 1.0
  var maxValue = 0.0

  for i in 0..<octaves:
    total += smoothNoise2D(x * frequency, y * frequency) * amplitude
    maxValue += amplitude
    amplitude *= persistence
    frequency *= 2.0

  total / maxValue

proc sdfNoise*(sdf: SDFFunc, amount: float, scale: float = 0.1): SDFFunc =
  ## Add noise distortion to an SDF
  ## amount: strength of distortion
  ## scale: frequency of noise
  result = proc(p: Vec2): float =
    let n = perlinNoise2D(p.x * scale, p.y * scale) * 2.0 - 1.0
    sdf(p) + n * amount

proc sdfWobble*(sdf: SDFFunc, amount: float, frequency: float): SDFFunc =
  ## Add sinusoidal wobble to an SDF (for instability effect)
  result = proc(p: Vec2): float =
    let angle = arctan2(p.y, p.x)
    let dist = length(p)
    let wobble = sin(angle * frequency) * amount
    sdf(p) + wobble

proc sdfBlur*(sdf: SDFFunc, amount: float): SDFFunc =
  ## Blur/soften the edges of an SDF (for reversibility=low effect)
  ## This creates a gradient transition zone
  result = proc(p: Vec2): float =
    let d = sdf(p)
    if amount <= 0:
      d
    else:
      # Smooth step function for soft edges
      d / amount

# Arc Defect (for rejected options)

proc sdfArcDefect*(center: Vec2, radius: float, startAngle, extent: float, thickness: float): SDFFunc =
  ## Create an arc defect (gap in a ring) for rejected options
  ## startAngle: where the gap starts (radians)
  ## extent: angular size of the gap (radians)
  let endAngle = startAngle + extent
  let ring = sdfRing(center, radius, thickness)
  let gap = sdfArc(center, radius, startAngle, endAngle, thickness * 2)

  result = sdfDifference(ring, gap)

# Field Operations

proc fieldUnion*(a, b: SDFField): SDFField =
  ## Union of two SDF fields (min operation)
  assert a.width == b.width and a.height == b.height
  result = newSDFField(a.width, a.height, a.resolution)
  for i in 0..<a.data.len:
    result.data[i] = min(a.data[i], b.data[i])

proc fieldIntersection*(a, b: SDFField): SDFField =
  ## Intersection of two SDF fields (max operation)
  assert a.width == b.width and a.height == b.height
  result = newSDFField(a.width, a.height, a.resolution)
  for i in 0..<a.data.len:
    result.data[i] = max(a.data[i], b.data[i])

proc fieldDifference*(a, b: SDFField): SDFField =
  ## Difference: a minus b
  assert a.width == b.width and a.height == b.height
  result = newSDFField(a.width, a.height, a.resolution)
  for i in 0..<a.data.len:
    result.data[i] = max(a.data[i], -b.data[i])

proc addNoise*(field: SDFField, amount: float, scale: float = 0.1) =
  ## Add noise to an existing field
  for y in 0..<field.height:
    for x in 0..<field.width:
      let p = field.getWorld(x, y)
      let n = perlinNoise2D(p.x * scale, p.y * scale) * 2.0 - 1.0
      let current = field.get(x, y)
      field.set(x, y, current + n * amount)
