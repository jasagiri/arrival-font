## Visual Mapping for Arrival Semantic IR
##
## Defines the mapping rules from ASIR document properties
## to visual SDF parameters. This is the "semantic to visual"
## translation layer.

import std/[math, options as stdoptions]
import ../asir/document/[asir, decision, context, effects, properties, options as docoptions]
import sdf/[field, primitives, operations]

type
  VisualParams* = object
    ## Visual parameters derived from ASIR document
    stability*: float       ## Circle stability (0.0=unstable, 1.0=perfect)
    noise*: float           ## Visual noise amount (0.0=clean, 1.0=heavy)
    radius*: float          ## Base radius from horizon
    bleed*: float           ## Edge bleed from reversibility
    thickness*: float       ## Ring thickness from confidence
    arcDefects*: seq[ArcDefect]  ## Defects for rejected options

  ArcDefect* = object
    ## Represents a visual defect for a rejected option
    angle*: float           ## Position around the ring (radians)
    extent*: float          ## Angular size of defect
    depth*: float           ## How deep the defect cuts

  VisualMapping* = object
    ## The complete mapping from ASIR to visual parameters
    params*: VisualParams
    sdfFunc*: SDFFunc

# Mapping functions

proc mapIntentStrength*(strength: float): float =
  ## Map intent strength to circle stability
  ## 0.0 = very unstable (wobbly), 1.0 = perfect circle
  clamp(strength, 0.0, 1.0)

proc mapUncertainty*(uncertainty: float): float =
  ## Map uncertainty to visual noise
  ## 0.0 = clean edges, 1.0 = heavy noise
  clamp(uncertainty, 0.0, 1.0)

proc mapHorizon*(horizon: Horizon): float =
  ## Map horizon to radius
  case horizon
  of hShort: 50.0
  of hMid: 100.0
  of hLong: 200.0

proc mapReversibility*(reversibility: Reversibility): float =
  ## Map reversibility to bleed amount
  case reversibility
  of rHigh: 0.0
  of rMid: 0.3
  of rLow: 0.7

proc mapConfidence*(confidence: float): float =
  ## Map confidence to ring thickness
  ## Higher confidence = thicker, more defined ring
  let base = 5.0
  base * (0.3 + 0.7 * clamp(confidence, 0.0, 1.0))

proc mapRejectedOptions*(doc: ASIRDocument): seq[ArcDefect] =
  ## Map rejected options to arc defects
  result = @[]
  var optIndex = 0

  for opt in doc.options:
    if not opt.selected:
      if stdoptions.isSome(opt.rejection):
        let rej = stdoptions.get(opt.rejection)
        let defect = ArcDefect(
          angle: float(optIndex) * (2.0 * PI / float(doc.options.len)),
          extent: rej.confidence * 0.5,
          depth: rej.confidence * 0.3
        )
        result.add(defect)
    optIndex.inc

proc extractVisualParams*(doc: ASIRDocument): VisualParams =
  ## Extract visual parameters from an ASIR document
  result = VisualParams(
    stability: mapIntentStrength(doc.decision.intent.strength),
    noise: mapUncertainty(doc.context.uncertainty),
    radius: mapHorizon(doc.effects.horizon),
    bleed: mapReversibility(doc.effects.reversibility),
    thickness: mapConfidence(doc.properties.confidence),
    arcDefects: mapRejectedOptions(doc)
  )

proc createBaseSDF*(params: VisualParams): SDFFunc =
  ## Create the base SDF from visual parameters
  let center = vec2(0.0, 0.0)

  # Start with a ring
  var sdf = sdfRing(center, params.radius, params.thickness)

  # Apply stability (wobble for low stability)
  if params.stability < 0.8:
    let wobbleAmount = (1.0 - params.stability) * 5.0
    sdf = sdfWobble(sdf, wobbleAmount, 4.0)

  # Apply noise for uncertainty
  if params.noise > 0.2:
    let noiseAmount = params.noise * 3.0
    sdf = sdfNoise(sdf, noiseAmount, 0.05)

  # Apply blur for reversibility
  if params.bleed > 0.1:
    sdf = sdfBlur(sdf, params.bleed * 2.0)

  # Apply arc defects for rejected options
  for defect in params.arcDefects:
    let arcDefect = sdfArcDefect(center, params.radius, defect.angle, defect.extent, params.thickness * 2)
    sdf = sdfUnion(sdf, arcDefect)

  result = sdf

proc mapToVisual*(doc: ASIRDocument): VisualMapping =
  ## Map an ASIR document to visual representation
  let params = extractVisualParams(doc)
  let sdfFunc = createBaseSDF(params)

  result = VisualMapping(
    params: params,
    sdfFunc: sdfFunc
  )

proc applyMapping*(mapping: VisualMapping, field: SDFField) =
  ## Apply a visual mapping to an SDF field
  field.renderSDFReplace(mapping.sdfFunc)

proc render*(doc: ASIRDocument, width, height: int, resolution: float = 1.0): SDFField =
  ## Full render pipeline: ASIR document to SDF field
  result = newSDFField(width, height, resolution)

  let mapping = mapToVisual(doc)
  applyMapping(mapping, result)

proc `$`*(params: VisualParams): string =
  ## String representation
  result = "VisualParams(stability: " & $params.stability &
           ", noise: " & $params.noise &
           ", radius: " & $params.radius &
           ", bleed: " & $params.bleed & ")"

proc `$`*(mapping: VisualMapping): string =
  ## String representation
  result = "VisualMapping(" & $mapping.params & ")"
