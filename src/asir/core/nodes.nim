## Node types for the MeaningField graph
##
## Nodes represent concepts, intents, options, and effects in the
## Arrival Semantic IR graph structure.

import std/[tables, json]

type
  NodeKind* = enum
    ## The type of semantic concept represented by a node
    nkConcept     ## Generic concept node
    nkIntent      ## Intent/purpose node
    nkOption      ## Decision option node
    nkEffect      ## Effect/consequence node
    nkDecision    ## Decision anchor node
    nkContext     ## Context node

  NodeData* = object
    ## Arbitrary node properties stored as JSON values
    case kind*: NodeKind
    of nkIntent:
      summary*: string
      strength*: float
    of nkOption:
      label*: string
      selected*: bool
      confidence*: float
    of nkEffect:
      horizon*: string
      reversibility*: string
    of nkContext:
      uncertainty*: float
    else:
      discard
    properties*: Table[string, JsonNode]

  Node* = ref object
    ## A node in the MeaningField graph
    id*: string
    kind*: NodeKind
    data*: NodeData

proc newNode*(id: string, kind: NodeKind): Node =
  ## Create a new node with the given id and kind
  result = Node(
    id: id,
    kind: kind,
    data: NodeData(kind: kind, properties: initTable[string, JsonNode]())
  )

proc newIntentNode*(id: string, summary: string, strength: float): Node =
  ## Create an intent node
  result = Node(
    id: id,
    kind: nkIntent,
    data: NodeData(
      kind: nkIntent,
      summary: summary,
      strength: strength,
      properties: initTable[string, JsonNode]()
    )
  )

proc newOptionNode*(id: string, label: string, selected: bool, confidence: float = 0.5): Node =
  ## Create an option node
  result = Node(
    id: id,
    kind: nkOption,
    data: NodeData(
      kind: nkOption,
      label: label,
      selected: selected,
      confidence: confidence,
      properties: initTable[string, JsonNode]()
    )
  )

proc newEffectNode*(id: string, horizon: string, reversibility: string): Node =
  ## Create an effect node
  result = Node(
    id: id,
    kind: nkEffect,
    data: NodeData(
      kind: nkEffect,
      horizon: horizon,
      reversibility: reversibility,
      properties: initTable[string, JsonNode]()
    )
  )

proc newContextNode*(id: string, uncertainty: float): Node =
  ## Create a context node
  result = Node(
    id: id,
    kind: nkContext,
    data: NodeData(
      kind: nkContext,
      uncertainty: uncertainty,
      properties: initTable[string, JsonNode]()
    )
  )

proc setProperty*(node: Node, key: string, value: JsonNode) =
  ## Set a property on a node
  node.data.properties[key] = value

proc getProperty*(node: Node, key: string): JsonNode =
  ## Get a property from a node, returns nil if not found
  if key in node.data.properties:
    result = node.data.properties[key]
  else:
    result = nil

proc `$`*(node: Node): string =
  ## String representation of a node
  result = "Node(" & node.id & ", " & $node.kind & ")"
