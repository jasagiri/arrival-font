## ASIR Document type
##
## The ASIR (Arrival Semantic IR) document is the serialization format
## for MeaningField. It has 1:1 correspondence with the runtime graph.

import std/[tables, sequtils, sets, options as stdoptions, json, strutils]
import decision, context, options as docoptions, effects, properties
import ../core/[nodes, edges, graph]

# Type alias for clarity
type Option = docoptions.Option

# Helper functions (used before MeaningField conversion)
proc newJString(s: string): JsonNode =
  result = %s

type
  ASIRVersion* = enum
    ## Supported ASIR format versions
    v0_1 = "0.1"

  ASIRDocument* = object
    ## Complete ASIR document
    asirVersion*: ASIRVersion
    decision*: Decision
    context*: Context
    options*: seq[Option]
    effects*: Effects
    properties*: Properties

proc newASIRDocument*(id: string, summary: string): ASIRDocument =
  ## Create a new ASIR document with minimal required fields
  result = ASIRDocument(
    asirVersion: v0_1,
    decision: newDecision(id, summary, 0.5),
    context: newContext(0.5),
    options: @[],
    effects: newEffects(hMid, rMid),
    properties: newProperties()
  )

proc addOption*(doc: var ASIRDocument, opt: Option) =
  ## Add an option to the document
  doc.options.add(opt)

# =============================================================================
# Validation (T110-T114)
# =============================================================================

proc validateExactlyOneSelected(doc: ASIRDocument): bool =
  ## Validate: exactly one option must be selected
  var selectedCount = 0
  for opt in doc.options:
    if opt.selected:
      inc selectedCount
  result = selectedCount == 1

proc validateRejectedHaveReason(doc: ASIRDocument): bool =
  ## Validate: rejected options should have rejection reason
  for opt in doc.options:
    if not opt.selected and stdoptions.isNone(opt.rejection):
      return false
  result = true

proc validateUniqueOptionIds(doc: ASIRDocument): bool =
  ## Validate: option IDs must be unique
  var ids = initHashSet[string]()
  for opt in doc.options:
    if opt.id in ids:
      return false
    ids.incl(opt.id)
  result = true

proc validateRequiredFields(doc: ASIRDocument): bool =
  ## Validate: all required fields present
  result = doc.decision.isValid and
           doc.context.isValid and
           doc.options.len >= 2 and  # Minimum 2 options per schema
           doc.effects.isValid

proc validate*(doc: ASIRDocument): bool =
  ## Validate document structure. Returns true if valid.
  ## Does not reveal specific validation failures (Arrival philosophy).
  result = doc.validateRequiredFields and
           doc.validateExactlyOneSelected and
           doc.validateRejectedHaveReason and
           doc.validateUniqueOptionIds and
           doc.options.allIt(it.isValid) and
           doc.properties.isValid

# =============================================================================
# MeaningField Conversion (T130-T131)
# =============================================================================

proc toMeaningField*(doc: ASIRDocument): Graph =
  ## Convert ASIR document to runtime graph representation
  result = newGraph()

  # Create decision node
  let decisionNode = newNode("decision:" & doc.decision.id, nkDecision)
  decisionNode.setProperty("id", newJString(doc.decision.id))
  result.addNode(decisionNode)

  # Create intent node
  let intentNode = newIntentNode(
    "intent:" & doc.decision.id,
    doc.decision.intent.summary,
    doc.decision.intent.strength
  )
  result.addNode(intentNode)
  result.addEdge(newContainmentEdge(decisionNode, intentNode))

  # Create context node
  let contextNode = newContextNode(
    "context:" & doc.decision.id,
    doc.context.uncertainty
  )
  result.addNode(contextNode)
  result.addEdge(newContainmentEdge(decisionNode, contextNode))

  # Create option nodes
  for opt in doc.options:
    let optNode = newOptionNode(
      "option:" & opt.id,
      opt.label,
      opt.selected,
      opt.confidence
    )
    result.addNode(optNode)

    # Options are conditionally enabled by the decision
    result.addEdge(newConditionalEdge(decisionNode, optNode))

    # Selected option has causal link to effects
    if opt.selected:
      # Create effect node
      let effectNode = newEffectNode(
        "effect:" & doc.decision.id,
        $doc.effects.horizon,
        $doc.effects.reversibility
      )
      result.addNode(effectNode)
      result.addEdge(newCausalEdge(optNode, effectNode))

proc toASIRDocument*(field: Graph): ASIRDocument =
  ## Convert runtime graph back to ASIR document
  ## Note: This is a best-effort reconstruction
  result = ASIRDocument(asirVersion: v0_1)

  # Find decision node
  let decisionNodes = field.getAllNodes(nkDecision)
  if decisionNodes.len > 0:
    let dn = decisionNodes[0]
    let idProp = dn.getProperty("id")
    let id = if idProp != nil: idProp.getStr else: "unknown"
    result.decision.id = id

  # Find intent node
  let intentNodes = field.getAllNodes(nkIntent)
  if intentNodes.len > 0:
    let inode = intentNodes[0]
    result.decision.intent = Intent(
      summary: inode.data.summary,
      strength: inode.data.strength
    )

  # Find context node
  let contextNodes = field.getAllNodes(nkContext)
  if contextNodes.len > 0:
    let cnode = contextNodes[0]
    result.context = Context(
      constraints: @[],
      assumptions: @[],
      uncertainty: cnode.data.uncertainty
    )

  # Find option nodes
  let optionNodes = field.getAllNodes(nkOption)
  for onode in optionNodes:
    let opt = Option(
      id: onode.id.replace("option:", ""),
      label: onode.data.label,
      selected: onode.data.selected,
      confidence: onode.data.confidence
    )
    result.options.add(opt)

  # Find effect node
  let effectNodes = field.getAllNodes(nkEffect)
  if effectNodes.len > 0:
    let enode = effectNodes[0]
    result.effects = Effects(
      horizon: parseHorizon(enode.data.horizon),
      scope: @[],
      reversibility: parseReversibility(enode.data.reversibility)
    )
  else:
    result.effects = newEffects(hMid, rMid)

  result.properties = newProperties()

proc `$`*(doc: ASIRDocument): string =
  ## String representation
  result = "ASIRDocument(version: " & $doc.asirVersion &
           ", decision: " & doc.decision.id &
           ", options: " & $doc.options.len & ")"
