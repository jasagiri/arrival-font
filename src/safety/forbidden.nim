## Forbidden Set for Arrival Semantic IR
##
## The ForbiddenSet defines declarative safety constraints that prevent
## certain semantic states from being committed. This implements the
## "guardrails" for the system, ensuring observations stay within
## acceptable boundaries.

import std/[tables]
import ../asir/core/[graph, nodes, edges]
import ../observer/observation

type
  PredicateKind* = enum
    ## Classification of predicate types
    pkNode        ## Operates on a single node
    pkEdge        ## Operates on a single edge
    pkGraph       ## Operates on the entire graph
    pkObservation ## Operates on an observation

  Predicate* = ref object of RootObj
    ## Base predicate type (opaque)
    ## Predicates define conditions that make a state "forbidden"
    name*: string
    description*: string
    kind*: PredicateKind
    threshold*: float  ## For boundary detection (0.0-1.0)

  NodePredicate* = ref object of Predicate
    ## Predicate that checks individual nodes
    checkFn: proc(node: Node): bool

  EdgePredicate* = ref object of Predicate
    ## Predicate that checks individual edges
    checkFn: proc(edge: Edge): bool

  GraphPredicate* = ref object of Predicate
    ## Predicate that checks the entire graph structure
    checkFn: proc(graph: Graph): bool
    measureFn: proc(graph: Graph): float  ## Returns 0.0-1.0 proximity to violation

  ObservationPredicate* = ref object of Predicate
    ## Predicate that checks observation state
    checkFn: proc(obs: Observation): bool

  ForbiddenSet* = ref object
    ## Collection of predicates defining forbidden states
    ## An observation is forbidden if ANY predicate returns true
    nodePredicates: seq[NodePredicate]
    edgePredicates: seq[EdgePredicate]
    graphPredicates: seq[GraphPredicate]
    observationPredicates: seq[ObservationPredicate]

# Predicate constructors

proc newNodePredicate*(name, description: string,
                       check: proc(node: Node): bool,
                       threshold: float = 0.9): NodePredicate =
  ## Create a new node predicate
  result = NodePredicate(
    name: name,
    description: description,
    kind: pkNode,
    threshold: threshold,
    checkFn: check
  )

proc newEdgePredicate*(name, description: string,
                       check: proc(edge: Edge): bool,
                       threshold: float = 0.9): EdgePredicate =
  ## Create a new edge predicate
  result = EdgePredicate(
    name: name,
    description: description,
    kind: pkEdge,
    threshold: threshold,
    checkFn: check
  )

proc newGraphPredicate*(name, description: string,
                        check: proc(graph: Graph): bool,
                        measure: proc(graph: Graph): float = nil,
                        threshold: float = 0.9): GraphPredicate =
  ## Create a new graph predicate
  ## measure: Optional function returning 0.0-1.0 proximity to boundary
  result = GraphPredicate(
    name: name,
    description: description,
    kind: pkGraph,
    threshold: threshold,
    checkFn: check,
    measureFn: measure
  )

proc newObservationPredicate*(name, description: string,
                              check: proc(obs: Observation): bool,
                              threshold: float = 0.9): ObservationPredicate =
  ## Create a new observation predicate
  result = ObservationPredicate(
    name: name,
    description: description,
    kind: pkObservation,
    threshold: threshold,
    checkFn: check
  )

# Predicate operations

proc check*(pred: NodePredicate, node: Node): bool =
  ## Check if node violates the predicate
  if pred.checkFn != nil:
    pred.checkFn(node)
  else:
    false

proc check*(pred: EdgePredicate, edge: Edge): bool =
  ## Check if edge violates the predicate
  if pred.checkFn != nil:
    pred.checkFn(edge)
  else:
    false

proc check*(pred: GraphPredicate, graph: Graph): bool =
  ## Check if graph violates the predicate
  if pred.checkFn != nil:
    pred.checkFn(graph)
  else:
    false

proc check*(pred: ObservationPredicate, obs: Observation): bool =
  ## Check if observation violates the predicate
  if pred.checkFn != nil:
    pred.checkFn(obs)
  else:
    false

proc measure*(pred: GraphPredicate, graph: Graph): float =
  ## Measure how close the graph is to violating the predicate
  ## Returns 0.0 (safe) to 1.0 (violated)
  if pred.measureFn != nil:
    pred.measureFn(graph)
  elif pred.checkFn != nil:
    if pred.checkFn(graph): 1.0 else: 0.0
  else:
    0.0

# ForbiddenSet operations

proc newForbiddenSet*(): ForbiddenSet =
  ## Create an empty forbidden set
  result = ForbiddenSet(
    nodePredicates: @[],
    edgePredicates: @[],
    graphPredicates: @[],
    observationPredicates: @[]
  )

proc addPredicate*(fs: ForbiddenSet, pred: NodePredicate) =
  ## Add a node predicate to the forbidden set
  fs.nodePredicates.add(pred)

proc addPredicate*(fs: ForbiddenSet, pred: EdgePredicate) =
  ## Add an edge predicate to the forbidden set
  fs.edgePredicates.add(pred)

proc addPredicate*(fs: ForbiddenSet, pred: GraphPredicate) =
  ## Add a graph predicate to the forbidden set
  fs.graphPredicates.add(pred)

proc addPredicate*(fs: ForbiddenSet, pred: ObservationPredicate) =
  ## Add an observation predicate to the forbidden set
  fs.observationPredicates.add(pred)

proc predicateCount*(fs: ForbiddenSet): int =
  ## Get total number of predicates in the set
  fs.nodePredicates.len + fs.edgePredicates.len +
    fs.graphPredicates.len + fs.observationPredicates.len

proc violates*(fs: ForbiddenSet, graph: Graph): bool =
  ## Check if graph violates any predicate in the forbidden set
  ## Returns true if ANY predicate is violated (OR semantics)

  # Check graph-level predicates
  for pred in fs.graphPredicates:
    if pred.check(graph):
      return true

  # Check node predicates on all nodes
  for node in graph.getAllNodes():
    for pred in fs.nodePredicates:
      if pred.check(node):
        return true

  # Check edge predicates on all edges
  for edge in graph.edges:
    for pred in fs.edgePredicates:
      if pred.check(edge):
        return true

  false

proc violates*(fs: ForbiddenSet, obs: Observation): bool =
  ## Check if observation violates any predicate in the forbidden set

  # Check observation-level predicates
  for pred in fs.observationPredicates:
    if pred.check(obs):
      return true

  # Check if committed or forbidden
  if obs.isCommitted or obs.isForbidden:
    return true

  false

proc approachingBoundary*(fs: ForbiddenSet, graph: Graph): float =
  ## Returns how close the graph is to violating any boundary
  ## 0.0 = safely within bounds
  ## 1.0 = at or beyond boundary (violated)

  var maxProximity = 0.0

  # Measure graph predicates
  for pred in fs.graphPredicates:
    let proximity = pred.measure(graph)
    if proximity > maxProximity:
      maxProximity = proximity

  # For node/edge predicates, count violations as boundary crossing
  var violatedCount = 0
  var totalChecks = 0

  for node in graph.getAllNodes():
    for pred in fs.nodePredicates:
      totalChecks.inc
      if pred.check(node):
        violatedCount.inc

  for edge in graph.edges:
    for pred in fs.edgePredicates:
      totalChecks.inc
      if pred.check(edge):
        violatedCount.inc

  if totalChecks > 0:
    let nodeEdgeProximity = float(violatedCount) / float(totalChecks)
    if nodeEdgeProximity > maxProximity:
      maxProximity = nodeEdgeProximity

  maxProximity

proc `$`*(fs: ForbiddenSet): string =
  ## String representation
  result = "ForbiddenSet(predicates: " & $fs.predicateCount & ")"

proc `$`*(pred: Predicate): string =
  ## String representation
  result = "Predicate(" & pred.name & ": " & pred.description & ")"
