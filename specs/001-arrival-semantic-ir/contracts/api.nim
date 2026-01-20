## Arrival Semantic IR - API Contract
## This file defines the public API surface for the ASIR library.
## Implementation must conform to these signatures.

# =============================================================================
# ASIR Document API
# =============================================================================

type
  ASIRVersion* = enum
    v0_1 = "0.1"

  Intent* = object
    summary*: string
    strength*: float  ## 0.0-1.0

  Decision* = object
    id*: string
    intent*: Intent

  Context* = object
    constraints*: seq[string]
    assumptions*: seq[string]
    uncertainty*: float  ## 0.0-1.0

  Rejection* = object
    reason*: string
    confidence*: float  ## 0.0-1.0

  Option* = object
    id*: string
    label*: string
    selected*: bool
    confidence*: float  ## 0.0-1.0
    rejection*: Option[Rejection]

  Horizon* = enum
    hShort = "short"
    hMid = "mid"
    hLong = "long"

  Reversibility* = enum
    rHigh = "high"
    rMid = "mid"
    rLow = "low"

  Effects* = object
    horizon*: Horizon
    scope*: seq[string]
    reversibility*: Reversibility

  Properties* = object
    risk*: float        ## 0.0-1.0
    technicalDebt*: float  ## 0.0-1.0
    confidence*: float  ## 0.0-1.0

  ASIRDocument* = object
    asirVersion*: ASIRVersion
    decision*: Decision
    context*: Context
    options*: seq[Option]
    effects*: Effects
    properties*: Properties

# Document operations
proc newASIRDocument*(id: string, summary: string): ASIRDocument
  ## Create a new ASIR document with minimal required fields

proc validate*(doc: ASIRDocument): bool
  ## Validate document structure. Returns true if valid.
  ## Does not reveal specific validation failures (Arrival philosophy).

proc loadYaml*(path: string): ASIRDocument
  ## Load ASIR document from YAML file
  ## Raises: IOError, ValidationError

proc loadJson*(path: string): ASIRDocument
  ## Load ASIR document from JSON file
  ## Raises: IOError, ValidationError

proc saveYaml*(doc: ASIRDocument, path: string)
  ## Save ASIR document to YAML file

proc saveJson*(doc: ASIRDocument, path: string)
  ## Save ASIR document to JSON file

# =============================================================================
# Graph API (MeaningField)
# =============================================================================

type
  EdgeKind* = enum
    ekCausal      ## A causes B
    ekTemporal    ## A precedes/follows B (non-linear)
    ekConditional ## A enables B if condition
    ekContainment ## A contains B

  NodeKind* = enum
    nkConcept
    nkIntent
    nkOption
    nkEffect

  Node* = ref object
    id*: string
    kind*: NodeKind
    # data is implementation-specific

  Edge* = ref object
    kind*: EdgeKind
    source*: Node
    target*: Node
    weight*: float

  MeaningField* = ref object
    # Opaque - internal structure not exposed

proc toMeaningField*(doc: ASIRDocument): MeaningField
  ## Convert ASIR document to runtime graph representation

proc toASIRDocument*(field: MeaningField): ASIRDocument
  ## Convert runtime graph back to ASIR document

proc getNode*(field: MeaningField, id: string): Node
  ## Get node by ID. Returns nil if not found.

proc getEdges*(field: MeaningField, kind: EdgeKind): seq[Edge]
  ## Get all edges of specified kind

proc hasCycle*(field: MeaningField, kind: EdgeKind): bool
  ## Check if graph has cycles for given edge kind

# =============================================================================
# Observer API
# =============================================================================

type
  EmotionalState* = enum
    esNeutral
    esAnxious
    esCurious
    esFocused
    esDistracted

  ObserverType* = enum
    otHuman
    otAI

  ObserverState* = object
    knowledgeLevel*: float  ## 0.0-1.0
    emotionalState*: EmotionalState
    intent*: string
    observerType*: ObserverType

  Time* = distinct float  ## Non-linear time parameter

  ObserverLens* = ref object
    # Opaque - transformation parameters internal

proc defaultObserverState*(): ObserverState
  ## Returns default observer state for undefined observers

proc newObserverLens*(): ObserverLens
  ## Create default observer lens

proc newObserverLens*(params: Table[string, float]): ObserverLens
  ## Create parameterized observer lens

# =============================================================================
# Observation API
# =============================================================================

type
  SDFField* = object
    width*, height*: int
    resolution*: float
    data*: seq[float]

  Observation* = object
    # Internal - cannot be directly constructed
    discard

proc observe*(lens: ObserverLens, field: MeaningField,
              state: ObserverState, t: Time): Observation
  ## Apply lens to meaning field, producing observation
  ## This is the core transformation function

proc getSDF*(obs: Observation): SDFField
  ## Get the SDF representation of observation

proc isValid*(obs: Observation): bool
  ## Check if observation is in valid (non-forbidden) state

# =============================================================================
# Safety API (ForbiddenSet)
# =============================================================================

type
  Predicate* = ref object of RootObj
    # Opaque - predicate logic internal

  ForbiddenSet* = object
    predicates*: seq[Predicate]

proc newForbiddenSet*(): ForbiddenSet
  ## Create empty forbidden set

proc addPredicate*(fs: var ForbiddenSet, p: Predicate)
  ## Add predicate to forbidden set

proc violates*(fs: ForbiddenSet, field: MeaningField): bool
  ## Check if field violates any constraint
  ## Returns true if violation, false otherwise
  ## Does NOT reveal which constraint was violated

proc approachingBoundary*(fs: ForbiddenSet, obs: Observation): float
  ## Returns 0.0-1.0 indicating proximity to forbidden region
  ## Used for implicit feedback, not explicit warning

# Built-in predicates
proc noCausalLoops*(): Predicate
  ## Predicate: causal edges must not form cycles

proc noOverconfidentUncertainty*(intentThreshold, uncertaintyThreshold: float): Predicate
  ## Predicate: high intent.strength with high uncertainty is forbidden

# =============================================================================
# Commit API (Irreversibility)
# =============================================================================

type
  Fossil* = object
    snapshot*: seq[byte]
    createdAt*: int64
    checksum*: string

proc commit*(obs: sink Observation): Fossil
  ## Commit observation, returning fossil
  ## CONSUMES the observation - it cannot be used after this call
  ## Raises: CommitError if observation violates forbidden set

proc isValid*(f: Fossil): bool
  ## Verify fossil integrity

# =============================================================================
# Fossil & Export API
# =============================================================================

proc extractSVG*(f: Fossil): string
  ## Extract SVG representation from fossil

proc extractPNG*(f: Fossil, width, height: int): seq[byte]
  ## Extract PNG representation from fossil

proc compress*(obs: Observation): seq[byte]
  ## Lossy compression for fossil creation
  ## Irreversible - cannot reconstruct observation

# =============================================================================
# Masquerade API
# =============================================================================

type
  MasqueradeGlyph* = object
    id*: string
    unicode*: int  ## PUA codepoint
    paths*: seq[string]  ## SVG path data
    advanceWidth*: float

  MasqueradeFont* = object
    glyphs*: seq[MasqueradeGlyph]
    familyName*: string

proc toGlyph*(f: Fossil, unicode: int): MasqueradeGlyph
  ## Convert fossil to masquerade glyph

proc generateFont*(glyphs: seq[MasqueradeGlyph], name: string): MasqueradeFont
  ## Generate font from glyphs

proc exportTTF*(font: MasqueradeFont, path: string)
  ## Export font as TTF file

proc exportOTF*(font: MasqueradeFont, path: string)
  ## Export font as OTF file

# =============================================================================
# Visual Mapping API
# =============================================================================

type
  VisualMapping* = object
    baseRadius*: float
    stability*: float
    noise*: float
    arcDefects*: seq[tuple[start, extent: float]]
    bleed*: float

proc mapToVisual*(doc: ASIRDocument): VisualMapping
  ## Map ASIR document to visual properties

proc applyMapping*(mapping: VisualMapping, field: SDFField): SDFField
  ## Apply visual mapping to SDF field
