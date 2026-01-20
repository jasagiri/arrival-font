## SDF Primitives
##
## Basic shapes for constructing Arrival semantic visualizations.
## These primitives return signed distance functions that can be
## combined using operations.

import std/math
import field

type
  SDFFunc* = proc(p: Vec2): float

proc sdfCircle*(center: Vec2, radius: float): SDFFunc =
  ## Signed distance function for a circle
  ## Negative inside, positive outside
  result = proc(p: Vec2): float =
    distance(p, center) - radius

proc sdfRing*(center: Vec2, radius, thickness: float): SDFFunc =
  ## Signed distance function for a ring (hollow circle)
  ## thickness is the width of the ring
  result = proc(p: Vec2): float =
    abs(distance(p, center) - radius) - thickness / 2.0

proc sdfLine*(a, b: Vec2, thickness: float): SDFFunc =
  ## Signed distance function for a line segment with thickness
  result = proc(p: Vec2): float =
    let pa = p - a
    let ba = b - a
    let h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0)
    let closest = a + ba * h
    distance(p, closest) - thickness / 2.0

proc sdfArc*(center: Vec2, radius: float, startAngle, endAngle: float, thickness: float): SDFFunc =
  ## Signed distance function for an arc
  ## Angles are in radians, measured from positive X axis
  result = proc(p: Vec2): float =
    let d = p - center
    let angle = arctan2(d.y, d.x)

    # Normalize angles to [0, 2π]
    var a = angle
    var startA = startAngle
    var endA = endAngle

    while a < 0: a += 2.0 * PI
    while startA < 0: startA += 2.0 * PI
    while endA < 0: endA += 2.0 * PI
    while a >= 2.0 * PI: a -= 2.0 * PI
    while startA >= 2.0 * PI: startA -= 2.0 * PI
    while endA >= 2.0 * PI: endA -= 2.0 * PI

    # Check if point is within arc angle range
    var inArc: bool
    if startA <= endA:
      inArc = a >= startA and a <= endA
    else:
      # Arc crosses 0 angle
      inArc = a >= startA or a <= endA

    if inArc:
      # Point is within arc angle, distance is to the arc curve
      abs(length(d) - radius) - thickness / 2.0
    else:
      # Point is outside arc angle, distance is to nearest endpoint
      let startPoint = center + vec2(cos(startAngle), sin(startAngle)) * radius
      let endPoint = center + vec2(cos(endAngle), sin(endAngle)) * radius
      min(distance(p, startPoint), distance(p, endPoint)) - thickness / 2.0

proc sdfBox*(center: Vec2, halfSize: Vec2): SDFFunc =
  ## Signed distance function for an axis-aligned box
  result = proc(p: Vec2): float =
    let d = vec2(abs(p.x - center.x), abs(p.y - center.y)) - halfSize
    let outside = length(vec2(max(d.x, 0.0), max(d.y, 0.0)))
    let inside = min(max(d.x, d.y), 0.0)
    outside + inside

proc sdfPoint*(center: Vec2): SDFFunc =
  ## Signed distance function for a point
  result = proc(p: Vec2): float =
    distance(p, center)

proc sdfEllipse*(center: Vec2, a, b: float): SDFFunc =
  ## Approximate signed distance function for an ellipse
  ## a is horizontal semi-axis, b is vertical semi-axis
  result = proc(p: Vec2): float =
    let px = (p.x - center.x) / a
    let py = (p.y - center.y) / b
    let r = sqrt(px * px + py * py)
    if r == 0.0:
      return -min(a, b)
    # Approximate distance
    let nx = px / r
    let ny = py / r
    let ex = a * nx
    let ey = b * ny
    distance(p, center + vec2(ex, ey))

proc renderSDF*(field: SDFField, sdf: SDFFunc) =
  ## Render an SDF function to a field
  ## Takes the minimum of existing value and new SDF (union)
  for y in 0..<field.height:
    for x in 0..<field.width:
      let p = field.getWorld(x, y)
      let d = sdf(p)
      let current = field.get(x, y)
      field.set(x, y, min(current, d))

proc renderSDFReplace*(field: SDFField, sdf: SDFFunc) =
  ## Render an SDF function to a field, replacing existing values
  for y in 0..<field.height:
    for x in 0..<field.width:
      let p = field.getWorld(x, y)
      field.set(x, y, sdf(p))
