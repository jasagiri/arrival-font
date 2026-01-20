## Fossil Export for Arrival Semantic IR
##
## Exports fossils to various visual formats (SVG, PNG).
## These are the final output formats for the Arrival font system.

import std/[strutils, math, sequtils]
import extraction
import ../safety/commit
import ../visual/sdf/field

type
  ExportOptions* = object
    ## Options for fossil export
    width*: int            ## Output width
    height*: int           ## Output height
    strokeWidth*: float    ## Line stroke width
    strokeColor*: string   ## SVG stroke color
    fillColor*: string     ## SVG fill color
    backgroundColor*: string ## Background color
    padding*: float        ## Padding around content

proc defaultExportOptions*(): ExportOptions =
  ## Create default export options
  ExportOptions(
    width: 256,
    height: 256,
    strokeWidth: 2.0,
    strokeColor: "#000000",
    fillColor: "none",
    backgroundColor: "transparent",
    padding: 10.0
  )

proc toSVGPath*(contours: FossilContours, options: ExportOptions = defaultExportOptions()): string =
  ## Convert contours to SVG path data
  if contours.contours.len == 0:
    return ""

  let bbox = contours.getBoundingBox()

  # Calculate scaling
  let contentWidth = bbox.maxX - bbox.minX
  let contentHeight = bbox.maxY - bbox.minY

  if contentWidth <= 0 or contentHeight <= 0:
    return ""

  let availWidth = float(options.width) - 2 * options.padding
  let availHeight = float(options.height) - 2 * options.padding

  let scale = min(availWidth / contentWidth, availHeight / contentHeight)

  let offsetX = options.padding + (availWidth - contentWidth * scale) / 2 - bbox.minX * scale
  let offsetY = options.padding + (availHeight - contentHeight * scale) / 2 - bbox.minY * scale

  proc transform(p: ContourPoint): string =
    let x = p.x * scale + offsetX
    let y = p.y * scale + offsetY
    formatFloat(x, ffDecimal, 2) & "," & formatFloat(y, ffDecimal, 2)

  var pathParts: seq[string] = @[]

  for contour in contours.contours:
    if contour.len < 2:
      continue

    var parts: seq[string] = @[]
    parts.add("M" & transform(contour[0]))

    for i in 1..<contour.len:
      parts.add("L" & transform(contour[i]))

    # Close path if it's a loop
    if contour.len > 2:
      parts.add("Z")

    pathParts.add(parts.join(" "))

  result = pathParts.join(" ")

proc extractSVG*(fossil: Fossil, options: ExportOptions = defaultExportOptions()): string =
  ## Extract fossil as SVG string
  ##
  ## Returns a complete SVG document that can be written to a file
  ## or embedded in other documents.

  let contours = fossil.extractContours()
  let pathData = contours.toSVGPath(options)

  result = """<?xml version="1.0" encoding="UTF-8"?>
<svg xmlns="http://www.w3.org/2000/svg"
     width="$1" height="$2"
     viewBox="0 0 $1 $2">
  <title>Arrival Fossil $3</title>
  <desc>Generated from Arrival Semantic IR fossil</desc>
""" % [$options.width, $options.height, $fossil.getId]

  # Background
  if options.backgroundColor != "transparent":
    result.add """  <rect width="100%" height="100%" fill="$1"/>
""" % [options.backgroundColor]

  # Path
  if pathData.len > 0:
    result.add """  <path d="$1"
        fill="$2"
        stroke="$3"
        stroke-width="$4"
        stroke-linecap="round"
        stroke-linejoin="round"/>
""" % [pathData, options.fillColor, options.strokeColor, formatFloat(options.strokeWidth, ffDecimal, 1)]
  else:
    # No contours - render as a solid circle (fallback)
    let cx = options.width div 2
    let cy = options.height div 2
    let r = min(options.width, options.height) div 4
    result.add """  <circle cx="$1" cy="$2" r="$3"
          fill="$4"
          stroke="$5"
          stroke-width="$6"/>
""" % [$cx, $cy, $r, options.fillColor, options.strokeColor, formatFloat(options.strokeWidth, ffDecimal, 1)]

  result.add "</svg>\n"

proc extractPNG*(fossil: Fossil, options: ExportOptions = defaultExportOptions()): seq[byte] =
  ## Extract fossil as PNG byte data
  ##
  ## Note: This is a simplified implementation that creates raw pixel data.
  ## A real implementation would need a PNG encoder library.
  ## For now, returns raw grayscale pixel data.

  let sdf = fossil.getSnapshot()

  # Create output buffer (grayscale, 1 byte per pixel)
  var pixels = newSeq[byte](options.width * options.height)

  # Sample SDF and convert to grayscale
  let scaleX = float(sdf.width) / float(options.width)
  let scaleY = float(sdf.height) / float(options.height)

  for y in 0..<options.height:
    for x in 0..<options.width:
      let sdfX = float(x) * scaleX
      let sdfY = float(y) * scaleY
      let value = sdf.sample(vec2(sdfX, sdfY))

      # Convert SDF to grayscale
      # Negative = inside (black), Positive = outside (white)
      # Use smooth transition at boundary
      let normalized = clamp((value + 5.0) / 10.0, 0.0, 1.0)
      let gray = byte(normalized * 255.0)

      pixels[y * options.width + x] = gray

  result = pixels

proc extractRawPixels*(fossil: Fossil, options: ExportOptions = defaultExportOptions()): seq[float] =
  ## Extract fossil as raw floating-point pixel data
  ## Returns SDF values resampled to output dimensions

  let sdf = fossil.getSnapshot()

  var pixels = newSeq[float](options.width * options.height)

  let scaleX = float(sdf.width) / float(options.width)
  let scaleY = float(sdf.height) / float(options.height)

  for y in 0..<options.height:
    for x in 0..<options.width:
      let sdfX = float(x) * scaleX
      let sdfY = float(y) * scaleY
      pixels[y * options.width + x] = sdf.sample(vec2(sdfX, sdfY))

  result = pixels

proc `$`*(options: ExportOptions): string =
  ## String representation
  result = "ExportOptions(size: " & $options.width & "x" & $options.height &
           ", stroke: " & $options.strokeWidth & ")"
