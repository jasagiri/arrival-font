## Fossil Extraction for Arrival Semantic IR
##
## Extracts visual representations from committed Fossils.
## This module handles the conversion from SDF to renderable formats.

import std/[math]
import ../safety/commit
import ../visual/sdf/field
import compression

type
  ContourPoint* = object
    ## A point on a contour
    x*, y*: float

  Contour* = seq[ContourPoint]
    ## A closed contour (list of points)

  FossilContours* = object
    ## Extracted contour data from a fossil
    contours*: seq[Contour]
    width*: int
    height*: int
    isoLevel*: float

proc extractContours*(fossil: Fossil, isoLevel: float = 0.0, resolution: int = 100): FossilContours =
  ## Extract contours from a fossil at the given iso-level
  ## isoLevel = 0.0 extracts the boundary (inside/outside)
  ##
  ## Uses marching squares algorithm

  let sdf = fossil.getSnapshot()

  result = FossilContours(
    contours: @[],
    width: sdf.width,
    height: sdf.height,
    isoLevel: isoLevel
  )

  # Marching squares for contour extraction
  # This is a simplified implementation

  var visited = newSeq[bool](sdf.width * sdf.height)

  proc getPixel(x, y: int): float =
    if x >= 0 and x < sdf.width and y >= 0 and y < sdf.height:
      sdf.sample(vec2(float(x), float(y)))
    else:
      isoLevel + 1.0  # Outside

  proc isInside(x, y: int): bool =
    getPixel(x, y) <= isoLevel

  proc interpolate(x1, y1, x2, y2: int): ContourPoint =
    let v1 = getPixel(x1, y1)
    let v2 = getPixel(x2, y2)
    let t = if abs(v2 - v1) > 0.0001:
      (isoLevel - v1) / (v2 - v1)
    else:
      0.5

    ContourPoint(
      x: float(x1) + t * float(x2 - x1),
      y: float(y1) + t * float(y2 - y1)
    )

  # Find contour cells
  for y in 0..<sdf.height - 1:
    for x in 0..<sdf.width - 1:
      let idx = y * sdf.width + x

      if visited[idx]:
        continue

      # Check cell corners
      let tl = isInside(x, y)
      let tr = isInside(x + 1, y)
      let br = isInside(x + 1, y + 1)
      let bl = isInside(x, y + 1)

      let cellType = (if tl: 1 else: 0) or
                     (if tr: 2 else: 0) or
                     (if br: 4 else: 0) or
                     (if bl: 8 else: 0)

      # Skip empty or full cells
      if cellType == 0 or cellType == 15:
        continue

      visited[idx] = true

      # Generate contour segments for this cell
      var contour: Contour = @[]

      case cellType
      of 1, 14:  # Top-left corner
        contour.add(interpolate(x, y, x + 1, y))
        contour.add(interpolate(x, y, x, y + 1))
      of 2, 13:  # Top-right corner
        contour.add(interpolate(x, y, x + 1, y))
        contour.add(interpolate(x + 1, y, x + 1, y + 1))
      of 4, 11:  # Bottom-right corner
        contour.add(interpolate(x + 1, y, x + 1, y + 1))
        contour.add(interpolate(x, y + 1, x + 1, y + 1))
      of 8, 7:  # Bottom-left corner
        contour.add(interpolate(x, y, x, y + 1))
        contour.add(interpolate(x, y + 1, x + 1, y + 1))
      of 3, 12:  # Left edge
        contour.add(interpolate(x, y, x, y + 1))
        contour.add(interpolate(x + 1, y, x + 1, y + 1))
      of 6, 9:  # Top edge
        contour.add(interpolate(x, y, x + 1, y))
        contour.add(interpolate(x, y + 1, x + 1, y + 1))
      of 5, 10:  # Diagonal (ambiguous case)
        # Use center value to resolve ambiguity
        contour.add(interpolate(x, y, x + 1, y))
        contour.add(interpolate(x, y, x, y + 1))
        contour.add(interpolate(x + 1, y, x + 1, y + 1))
        contour.add(interpolate(x, y + 1, x + 1, y + 1))
      else:
        discard

      if contour.len > 0:
        result.contours.add(contour)

proc extractCompressed*(fossil: Fossil, level: CompressionLevel = clMedium): CompressedField =
  ## Extract a compressed version of the fossil snapshot
  ## The compressed field cannot be used to reconstruct the original
  fossil.getSnapshot().compress(level)

proc getBoundingBox*(contours: FossilContours): tuple[minX, minY, maxX, maxY: float] =
  ## Get the bounding box of all contours
  result = (minX: float.high, minY: float.high, maxX: float.low, maxY: float.low)

  for contour in contours.contours:
    for point in contour:
      if point.x < result.minX: result.minX = point.x
      if point.y < result.minY: result.minY = point.y
      if point.x > result.maxX: result.maxX = point.x
      if point.y > result.maxY: result.maxY = point.y

proc `$`*(contours: FossilContours): string =
  ## String representation
  result = "FossilContours(contours: " & $contours.contours.len &
           ", size: " & $contours.width & "x" & $contours.height & ")"
