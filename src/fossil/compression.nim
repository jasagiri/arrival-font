## Fossil Compression for Arrival Semantic IR
##
## Implements lossy, irreversible compression for SDF fields.
## The compression is designed to be one-way - the original
## SDF data cannot be reconstructed from the compressed form.
##
## This aligns with the Arrival philosophy of irreversibility:
## once committed, a decision cannot be fully reversed.

import std/[math, algorithm]
import ../visual/sdf/field

proc frac(x: float): float =
  ## Get fractional part of float
  x - floor(x)

type
  CompressionLevel* = enum
    ## Compression aggressiveness
    clLight     ## Minimal compression, high fidelity
    clMedium    ## Balanced compression
    clHeavy     ## Maximum compression, lossy

  CompressedField* = object
    ## Compressed SDF representation
    ## Cannot be decompressed to original
    width*: int
    height*: int
    data*: seq[int8]           ## Quantized values (-128 to 127)
    level*: CompressionLevel
    originalResolution*: float

proc quantize(value: float, level: CompressionLevel): int8 =
  ## Quantize a float SDF value to int8
  ## This is a lossy operation
  let scaleFactor = case level
    of clLight: 100.0
    of clMedium: 50.0
    of clHeavy: 25.0

  let scaled = value * scaleFactor
  let clamped = clamp(scaled, -128.0, 127.0)
  int8(clamped.round)

proc dequantize(value: int8, level: CompressionLevel): float =
  ## Dequantize int8 back to float (lossy reconstruction)
  ## Note: This is NOT the inverse of quantize - information is lost
  let scaleFactor = case level
    of clLight: 100.0
    of clMedium: 50.0
    of clHeavy: 25.0

  float(value) / scaleFactor

proc downsample(sdf: SDFField, factor: int): SDFField =
  ## Downsample SDF field by averaging blocks
  ## This is a lossy operation - original resolution cannot be recovered
  let newWidth = sdf.width div factor
  let newHeight = sdf.height div factor

  result = newSDFField(newWidth, newHeight)

  for y in 0..<newHeight:
    for x in 0..<newWidth:
      var sum = 0.0
      var count = 0

      for dy in 0..<factor:
        for dx in 0..<factor:
          let srcX = x * factor + dx
          let srcY = y * factor + dy
          if srcX < sdf.width and srcY < sdf.height:
            sum += sdf.sample(vec2(float(srcX), float(srcY)))
            count.inc

      let avg = if count > 0: sum / float(count) else: 0.0
      result.set(x, y, avg)

proc addNoise(sdf: var SDFField, amount: float) =
  ## Add noise to prevent exact reconstruction
  ## This is part of the irreversibility mechanism
  for i in 0..<sdf.data.len:
    # Add small random noise (using simple hash-based pseudo-random)
    let noise = (sin(float(i) * 12.9898) * 43758.5453).frac
    sdf.data[i] += noise * amount * 2.0 - amount

proc compress*(sdf: SDFField, level: CompressionLevel = clMedium): CompressedField =
  ## Compress an SDF field using lossy compression
  ##
  ## The compression is designed to be irreversible:
  ## 1. Downsamples the field (loses resolution)
  ## 2. Adds noise (prevents exact reconstruction)
  ## 3. Quantizes values (loses precision)
  ##
  ## The original SDF cannot be reconstructed from this.

  # Determine downsample factor based on compression level
  let factor = case level
    of clLight: 1
    of clMedium: 2
    of clHeavy: 4

  # Downsample if needed
  var workingSdf = if factor > 1:
    sdf.downsample(factor)
  else:
    # Create a copy
    var copy = newSDFField(sdf.width, sdf.height)
    for i in 0..<sdf.data.len:
      copy.data[i] = sdf.data[i]
    copy

  # Add noise to prevent reconstruction
  let noiseAmount = case level
    of clLight: 0.001
    of clMedium: 0.01
    of clHeavy: 0.05

  workingSdf.addNoise(noiseAmount)

  # Quantize values
  result = CompressedField(
    width: workingSdf.width,
    height: workingSdf.height,
    data: newSeq[int8](workingSdf.data.len),
    level: level,
    originalResolution: sdf.resolution
  )

  for i in 0..<workingSdf.data.len:
    result.data[i] = quantize(workingSdf.data[i], level)

proc toSDFField*(compressed: CompressedField): SDFField =
  ## Convert compressed field to SDF (lossy reconstruction)
  ## Note: This does NOT recover the original - information is permanently lost

  result = newSDFField(compressed.width, compressed.height, compressed.originalResolution)

  for i in 0..<compressed.data.len:
    result.data[i] = dequantize(compressed.data[i], compressed.level)

proc canReconstruct*(original: SDFField, compressed: CompressedField): bool =
  ## Test if original can be reconstructed - should always return false
  ## This is a verification that compression is truly lossy

  let reconstructed = compressed.toSDFField()

  # Check dimensions - may differ due to downsampling
  if reconstructed.width != original.width or reconstructed.height != original.height:
    return false

  # Check values - should not match exactly
  var matchCount = 0
  var totalCount = 0

  for i in 0..<min(original.data.len, reconstructed.data.len):
    totalCount.inc
    if abs(original.data[i] - reconstructed.data[i]) < 0.0001:
      matchCount.inc

  # If more than 99% match exactly, compression isn't lossy enough
  result = totalCount > 0 and float(matchCount) / float(totalCount) > 0.99

proc `$`*(compressed: CompressedField): string =
  ## String representation
  result = "CompressedField(size: " & $compressed.width & "x" & $compressed.height &
           ", level: " & $compressed.level & ")"
