## SDF Field representation
##
## Signed Distance Fields (SDF) enable resolution-independent visual output
## for Arrival semantic observations.

import std/math

type
  Vec2* = object
    ## 2D vector/point
    x*, y*: float

  SDFField* = ref object
    ## A 2D Signed Distance Field
    width*, height*: int
    resolution*: float  ## Units per sample
    data*: seq[float]   ## Signed distance values

proc vec2*(x, y: float): Vec2 =
  ## Create a Vec2
  Vec2(x: x, y: y)

proc `+`*(a, b: Vec2): Vec2 =
  ## Vector addition
  Vec2(x: a.x + b.x, y: a.y + b.y)

proc `-`*(a, b: Vec2): Vec2 =
  ## Vector subtraction
  Vec2(x: a.x - b.x, y: a.y - b.y)

proc `*`*(a: Vec2, s: float): Vec2 =
  ## Scalar multiplication
  Vec2(x: a.x * s, y: a.y * s)

proc `*`*(s: float, a: Vec2): Vec2 =
  ## Scalar multiplication (commutative)
  Vec2(x: a.x * s, y: a.y * s)

proc `/`*(a: Vec2, s: float): Vec2 =
  ## Scalar division
  Vec2(x: a.x / s, y: a.y / s)

proc length*(v: Vec2): float =
  ## Vector length
  sqrt(v.x * v.x + v.y * v.y)

proc lengthSq*(v: Vec2): float =
  ## Squared vector length (avoids sqrt)
  v.x * v.x + v.y * v.y

proc normalize*(v: Vec2): Vec2 =
  ## Normalize vector to unit length
  let len = v.length
  if len > 0.0:
    result = v / len
  else:
    result = vec2(0.0, 0.0)

proc dot*(a, b: Vec2): float =
  ## Dot product
  a.x * b.x + a.y * b.y

proc distance*(a, b: Vec2): float =
  ## Distance between two points
  (b - a).length

proc lerp*(a, b: float, t: float): float =
  ## Linear interpolation
  a + (b - a) * t

proc lerp*(a, b: Vec2, t: float): Vec2 =
  ## Linear interpolation for vectors
  Vec2(x: lerp(a.x, b.x, t), y: lerp(a.y, b.y, t))

proc clamp*(x, minVal, maxVal: float): float =
  ## Clamp value to range
  max(minVal, min(maxVal, x))

proc newSDFField*(width, height: int, resolution: float = 1.0): SDFField =
  ## Create an empty SDF field
  result = SDFField(
    width: width,
    height: height,
    resolution: resolution,
    data: newSeq[float](width * height)
  )
  # Initialize with large positive distance (outside all shapes)
  for i in 0..<result.data.len:
    result.data[i] = float.high

proc getIndex(field: SDFField, x, y: int): int {.inline.} =
  ## Get linear index from 2D coordinates
  y * field.width + x

proc get*(field: SDFField, x, y: int): float =
  ## Get distance value at pixel coordinates
  if x >= 0 and x < field.width and y >= 0 and y < field.height:
    result = field.data[field.getIndex(x, y)]
  else:
    result = float.high

proc set*(field: SDFField, x, y: int, value: float) =
  ## Set distance value at pixel coordinates
  if x >= 0 and x < field.width and y >= 0 and y < field.height:
    field.data[field.getIndex(x, y)] = value

proc getWorld*(field: SDFField, x, y: int): Vec2 =
  ## Convert pixel coordinates to world coordinates
  ## Origin is at center of field
  let cx = float(field.width) / 2.0
  let cy = float(field.height) / 2.0
  Vec2(
    x: (float(x) - cx) * field.resolution,
    y: (float(y) - cy) * field.resolution
  )

proc sample*(field: SDFField, p: Vec2): float =
  ## Sample the SDF at world coordinates using bilinear interpolation
  let cx = float(field.width) / 2.0
  let cy = float(field.height) / 2.0
  let px = p.x / field.resolution + cx
  let py = p.y / field.resolution + cy

  let x0 = int(floor(px))
  let y0 = int(floor(py))
  let x1 = x0 + 1
  let y1 = y0 + 1
  let fx = px - float(x0)
  let fy = py - float(y0)

  let v00 = field.get(x0, y0)
  let v10 = field.get(x1, y0)
  let v01 = field.get(x0, y1)
  let v11 = field.get(x1, y1)

  let v0 = lerp(v00, v10, fx)
  let v1 = lerp(v01, v11, fx)
  result = lerp(v0, v1, fy)

proc fill*(field: SDFField, value: float) =
  ## Fill the entire field with a value
  for i in 0..<field.data.len:
    field.data[i] = value

proc copy*(field: SDFField): SDFField =
  ## Create a copy of the field
  result = SDFField(
    width: field.width,
    height: field.height,
    resolution: field.resolution,
    data: field.data
  )
