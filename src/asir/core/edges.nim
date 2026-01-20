## Edge types for the MeaningField graph
##
## Edges represent typed relationships between nodes:
## - Causal: A causes B
## - Temporal: A precedes/follows B (non-linear in Arrival semantics)
## - Conditional: A enables B if condition is met
## - Containment: A contains B

import std/tables
import nodes

type
  EdgeKind* = enum
    ## The type of semantic relationship represented by an edge
    ekCausal      ## A causes B
    ekTemporal    ## A precedes/follows B (non-linear)
    ekConditional ## A enables B if condition
    ekContainment ## A contains B

  Edge* = ref object
    ## A directed edge in the MeaningField graph
    kind*: EdgeKind
    source*: Node
    target*: Node
    weight*: float  ## Relationship strength (0.0-1.0)
    metadata*: Table[string, string]

proc newEdge*(kind: EdgeKind, source, target: Node, weight: float = 1.0): Edge =
  ## Create a new edge between two nodes
  result = Edge(
    kind: kind,
    source: source,
    target: target,
    weight: weight,
    metadata: initTable[string, string]()
  )

proc newCausalEdge*(source, target: Node, weight: float = 1.0): Edge =
  ## Create a causal edge (A causes B)
  newEdge(ekCausal, source, target, weight)

proc newTemporalEdge*(source, target: Node, weight: float = 1.0): Edge =
  ## Create a temporal edge (A precedes/follows B)
  newEdge(ekTemporal, source, target, weight)

proc newConditionalEdge*(source, target: Node, weight: float = 1.0): Edge =
  ## Create a conditional edge (A enables B if condition)
  newEdge(ekConditional, source, target, weight)

proc newContainmentEdge*(source, target: Node, weight: float = 1.0): Edge =
  ## Create a containment edge (A contains B)
  newEdge(ekContainment, source, target, weight)

proc setMetadata*(edge: Edge, key, value: string) =
  ## Set metadata on an edge
  edge.metadata[key] = value

proc getMetadata*(edge: Edge, key: string): string =
  ## Get metadata from an edge, returns empty string if not found
  if key in edge.metadata:
    result = edge.metadata[key]
  else:
    result = ""

proc `$`*(edge: Edge): string =
  ## String representation of an edge
  result = "Edge(" & $edge.kind & ": " & edge.source.id & " -> " & edge.target.id & ")"
