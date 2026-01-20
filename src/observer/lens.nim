## Observer Lens for Arrival Semantic IR
##
## The ObserverLens is the transformation function that projects
## a MeaningField into an Observation. This IS the "font" in Arrival terms.

import std/[tables, math, options as stdoptions]
import state
import observation
import ../asir/core/graph
import ../asir/document/[asir, decision, context, options as docoptions, effects, properties]
import ../visual/sdf/[field, primitives, operations]

type
  ObserverLens* = ref object
    ## The transformation function that projects MeaningField into Observation
    ## Opaque - transformation parameters are internal
    params: Table[string, float]
    defaultWidth: int
    defaultHeight: int
    defaultResolution: float

proc newObserverLens*(): ObserverLens =
  ## Create default observer lens
  result = ObserverLens(
    params: initTable[string, float](),
    defaultWidth: 256,
    defaultHeight: 256,
    defaultResolution: 1.0
  )
  # Set default parameters
  result.params["stability_base"] = 0.5
  result.params["noise_scale"] = 0.1
  result.params["temporal_factor"] = 1.0

proc newObserverLens*(params: Table[string, float]): ObserverLens =
  ## Create parameterized observer lens
  result = newObserverLens()
  for key, value in params:
    result.params[key] = value

proc setParam*(lens: ObserverLens, key: string, value: float) =
  ## Set a lens parameter
  lens.params[key] = value

proc getParam*(lens: ObserverLens, key: string, default: float = 0.0): float =
  ## Get a lens parameter
  if key in lens.params:
    result = lens.params[key]
  else:
    result = default

proc setSize*(lens: ObserverLens, width, height: int, resolution: float = 1.0) =
  ## Set the output size
  lens.defaultWidth = width
  lens.defaultHeight = height
  lens.defaultResolution = resolution

# Internal rendering functions

proc applyDimensionalProjection(lens: ObserverLens, sdf: SDFFunc,
                                 state: ObserverState): SDFFunc =
  ## Apply dimensional projection based on observer knowledge
  ## Higher knowledge = more detail visible
  let knowledgeMod = state.knowledgeModifier()
  result = proc(p: Vec2): float =
    let d = sdf(p)
    # Knowledge affects the sharpness of edges
    d * (1.0 + (1.0 - knowledgeMod) * 0.2)

proc applyTemporalDistortion(lens: ObserverLens, sdf: SDFFunc,
                              t: Time): SDFFunc =
  ## Apply temporal distortion based on time parameter
  let tFactor = lens.getParam("temporal_factor", 1.0)
  let tValue = t.toFloat * tFactor
  result = proc(p: Vec2): float =
    # Time affects subtle wobble in the shape
    let wobble = sin(tValue * 0.5) * 0.02
    sdf(p) + wobble * sin(p.x * 0.1 + p.y * 0.1)

proc applyEmotionalEffect(lens: ObserverLens, sdf: SDFFunc,
                           state: ObserverState): SDFFunc =
  ## Apply emotional state effects
  let emotionMod = state.emotionalModifier()
  if abs(emotionMod) < 0.01:
    return sdf

  result = proc(p: Vec2): float =
    let d = sdf(p)
    # Emotional state adds noise/distortion
    let noise = sin(p.x * 5.0) * sin(p.y * 5.0) * emotionMod * 0.1
    d + noise

proc createBaseShape(lens: ObserverLens, doc: asir.ASIRDocument): SDFFunc =
  ## Create the base SDF shape from ASIR document
  let center = vec2(0.0, 0.0)

  # Radius based on horizon
  let radius = doc.effects.horizon.toRadius()

  # Base ring thickness
  let thickness = 5.0 * doc.properties.confidence.max(0.3)

  # Create main ring
  var baseSdf = sdfRing(center, radius, thickness)

  # Apply stability based on intent strength
  let stability = doc.decision.intent.strength
  if stability < 0.8:
    # Add wobble for low stability
    let wobbleAmount = (1.0 - stability) * 5.0
    baseSdf = sdfWobble(baseSdf, wobbleAmount, 4.0)

  # Apply noise based on uncertainty
  let uncertainty = doc.context.uncertainty
  if uncertainty > 0.2:
    let noiseAmount = uncertainty * 3.0
    baseSdf = sdfNoise(baseSdf, noiseAmount, 0.05)

  # Apply blur based on reversibility
  let bleed = doc.effects.reversibility.toBleed()
  if bleed > 0.1:
    baseSdf = sdfBlur(baseSdf, bleed * 2.0)

  # Add arc defects for rejected options
  for opt in doc.options:
    if not opt.selected and stdoptions.isSome(opt.rejection):
      let rej = stdoptions.get(opt.rejection)
      if rej.confidence > 0.3:
        # Calculate arc position (distribute around circle)
        let optIndex = doc.options.find(opt)
        let angle = float(optIndex) * (2.0 * PI / float(doc.options.len))
        let extent = rej.confidence * 0.5  # Arc gap size

        # Create and subtract arc defect
        let defect = sdfArcDefect(center, radius, angle, extent, thickness * 2)
        baseSdf = sdfUnion(baseSdf, defect)

  result = baseSdf

proc observe*(lens: ObserverLens, field: Graph, state: ObserverState, t: Time): Observation =
  ## Apply lens to meaning field, producing observation
  ## This is the core transformation function

  # Convert graph back to ASIR for rendering parameters
  let doc = field.toASIRDocument()

  # Create the SDF field
  let sdfField = newSDFField(lens.defaultWidth, lens.defaultHeight, lens.defaultResolution)

  # Build the base shape from ASIR
  var sdf = lens.createBaseShape(doc)

  # Apply dimensional projection (knowledge-based)
  sdf = lens.applyDimensionalProjection(sdf, state)

  # Apply temporal distortion
  sdf = lens.applyTemporalDistortion(sdf, t)

  # Apply emotional effects
  sdf = lens.applyEmotionalEffect(sdf, state)

  # Apply observer type modifier
  if state.observerType == otAI:
    # AI sees with less interpretive noise
    let original = sdf
    sdf = proc(p: Vec2): float =
      original(p) * 0.95  # Slightly "cleaner" view

  # Render to field
  sdfField.renderSDFReplace(sdf)

  # Create observation
  result = newObservation(sdfField, state)

proc observeDocument*(lens: ObserverLens, doc: asir.ASIRDocument,
                       state: ObserverState, t: Time): Observation =
  ## Convenience method to observe an ASIR document directly
  let field = doc.toMeaningField()
  lens.observe(field, state, t)

proc `$`*(lens: ObserverLens): string =
  ## String representation
  result = "ObserverLens(params: " & $lens.params.len & ")"

# Re-export for convenience
import std/options as stdoptions
proc find[T](s: seq[T], item: T): int =
  for i, x in s:
    if x.id == item.id:  # Compare by id for options
      return i
  result = -1
