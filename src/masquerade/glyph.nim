## Glyph generation for Arrival Semantic IR
##
## Converts fossils into font glyphs that can be used in
## standard font formats (TTF, OTF).

import std/[strutils, math, sequtils]
import unicode
import ../safety/commit
import ../fossil/[extraction, exporter]
import ../visual/sdf/field

type
  PathCommand* = enum
    ## SVG path commands
    pcMoveTo      ## M - move to
    pcLineTo      ## L - line to
    pcCurveTo     ## C - cubic bezier
    pcQuadTo      ## Q - quadratic bezier
    pcClose       ## Z - close path

  PathPoint* = object
    ## A point in a path with command
    command*: PathCommand
    x*, y*: float
    # Control points for curves
    cx1*, cy1*: float
    cx2*, cy2*: float

  GlyphPath* = seq[PathPoint]
    ## A complete path (outline) of a glyph

  MasqueradeGlyph* = ref object
    ## A glyph generated from a fossil
    id*: string
    fossilId*: string
    unicode*: int32
    paths*: seq[GlyphPath]
    advanceWidth*: int
    leftSideBearing*: int
    boundingBox*: tuple[xMin, yMin, xMax, yMax: int]
    unitsPerEm*: int

const
  DEFAULT_UNITS_PER_EM* = 1000
  DEFAULT_ADVANCE_WIDTH* = 1000

proc newMasqueradeGlyph*(fossilId: string, unicode: int32): MasqueradeGlyph =
  ## Create a new empty glyph
  result = MasqueradeGlyph(
    id: "glyph_" & $unicode,
    fossilId: fossilId,
    unicode: unicode,
    paths: @[],
    advanceWidth: DEFAULT_ADVANCE_WIDTH,
    leftSideBearing: 50,
    boundingBox: (xMin: 0, yMin: 0, xMax: DEFAULT_ADVANCE_WIDTH, yMax: DEFAULT_UNITS_PER_EM),
    unitsPerEm: DEFAULT_UNITS_PER_EM
  )

proc moveTo*(path: var GlyphPath, x, y: float) =
  ## Add a move-to command
  path.add(PathPoint(command: pcMoveTo, x: x, y: y))

proc lineTo*(path: var GlyphPath, x, y: float) =
  ## Add a line-to command
  path.add(PathPoint(command: pcLineTo, x: x, y: y))

proc curveTo*(path: var GlyphPath, cx1, cy1, cx2, cy2, x, y: float) =
  ## Add a cubic bezier curve command
  path.add(PathPoint(
    command: pcCurveTo,
    x: x, y: y,
    cx1: cx1, cy1: cy1,
    cx2: cx2, cy2: cy2
  ))

proc quadTo*(path: var GlyphPath, cx, cy, x, y: float) =
  ## Add a quadratic bezier curve command
  path.add(PathPoint(
    command: pcQuadTo,
    x: x, y: y,
    cx1: cx, cy1: cy
  ))

proc closePath*(path: var GlyphPath) =
  ## Close the current path
  path.add(PathPoint(command: pcClose))

proc contoursToGlyphPath*(contours: FossilContours, scale: float, offsetX, offsetY: float): seq[GlyphPath] =
  ## Convert extracted contours to glyph paths
  result = @[]

  for contour in contours.contours:
    if contour.len < 2:
      continue

    var path: GlyphPath = @[]

    # Start with move to first point
    let p0 = contour[0]
    path.moveTo(p0.x * scale + offsetX, p0.y * scale + offsetY)

    # Add lines to remaining points
    for i in 1..<contour.len:
      let p = contour[i]
      path.lineTo(p.x * scale + offsetX, p.y * scale + offsetY)

    # Close path if it's a loop (more than 2 points and first/last are close)
    if contour.len > 2:
      let first = contour[0]
      let last = contour[^1]
      let dist = sqrt((first.x - last.x) * (first.x - last.x) +
                      (first.y - last.y) * (first.y - last.y))
      if dist < 5.0:  # Close enough to close
        path.closePath()

    result.add(path)

proc toGlyph*(fossil: Fossil, registry: UnicodeRegistry): MasqueradeGlyph =
  ## Convert a fossil to a masquerade glyph
  ## Assigns a Unicode codepoint from the registry

  let fossilId = $fossil.getId
  let unicode = registry.assignCodepoint(fossilId)

  result = newMasqueradeGlyph(fossilId, unicode)

  # Extract contours from fossil
  let contours = fossil.extractContours()

  if contours.contours.len > 0:
    let bbox = contours.getBoundingBox()

    # Calculate scaling to fit in glyph space
    let contentWidth = bbox.maxX - bbox.minX
    let contentHeight = bbox.maxY - bbox.minY

    if contentWidth > 0 and contentHeight > 0:
      # Scale to fit in glyph units (leave margins)
      let targetSize = float(result.unitsPerEm) * 0.8
      let scale = min(targetSize / contentWidth, targetSize / contentHeight)

      # Center in glyph space
      let scaledWidth = contentWidth * scale
      let scaledHeight = contentHeight * scale
      let offsetX = (float(result.unitsPerEm) - scaledWidth) / 2.0 - bbox.minX * scale
      let offsetY = (float(result.unitsPerEm) - scaledHeight) / 2.0 - bbox.minY * scale

      result.paths = contoursToGlyphPath(contours, scale, offsetX, offsetY)

      # Update bounding box
      result.boundingBox = (
        xMin: int(offsetX),
        yMin: int(offsetY),
        xMax: int(offsetX + scaledWidth),
        yMax: int(offsetY + scaledHeight)
      )

proc toSVGPathData*(glyph: MasqueradeGlyph): string =
  ## Convert glyph paths to SVG path data string
  var parts: seq[string] = @[]

  for path in glyph.paths:
    for point in path:
      case point.command
      of pcMoveTo:
        parts.add("M" & formatFloat(point.x, ffDecimal, 2) & "," &
                  formatFloat(point.y, ffDecimal, 2))
      of pcLineTo:
        parts.add("L" & formatFloat(point.x, ffDecimal, 2) & "," &
                  formatFloat(point.y, ffDecimal, 2))
      of pcCurveTo:
        parts.add("C" & formatFloat(point.cx1, ffDecimal, 2) & "," &
                  formatFloat(point.cy1, ffDecimal, 2) & " " &
                  formatFloat(point.cx2, ffDecimal, 2) & "," &
                  formatFloat(point.cy2, ffDecimal, 2) & " " &
                  formatFloat(point.x, ffDecimal, 2) & "," &
                  formatFloat(point.y, ffDecimal, 2))
      of pcQuadTo:
        parts.add("Q" & formatFloat(point.cx1, ffDecimal, 2) & "," &
                  formatFloat(point.cy1, ffDecimal, 2) & " " &
                  formatFloat(point.x, ffDecimal, 2) & "," &
                  formatFloat(point.y, ffDecimal, 2))
      of pcClose:
        parts.add("Z")

  result = parts.join(" ")

proc toSVG*(glyph: MasqueradeGlyph): string =
  ## Generate an SVG representation of the glyph
  let pathData = glyph.toSVGPathData()

  result = """<?xml version="1.0" encoding="UTF-8"?>
<svg xmlns="http://www.w3.org/2000/svg"
     width="$1" height="$1"
     viewBox="0 0 $1 $1">
  <title>Glyph $2</title>
  <path d="$3" fill="black" stroke="none"/>
</svg>
""" % [$glyph.unitsPerEm, toCodepointHex(glyph.unicode), pathData]

proc `$`*(glyph: MasqueradeGlyph): string =
  ## String representation
  result = "MasqueradeGlyph(id: " & glyph.id &
           ", unicode: " & toCodepointHex(glyph.unicode) &
           ", paths: " & $glyph.paths.len & ")"
