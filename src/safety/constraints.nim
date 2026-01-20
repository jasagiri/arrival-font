## Safety Constraints for Arrival Semantic IR
##
## This module provides built-in predicates for common safety constraints
## in the Arrival semantic system. These constraints prevent logically
## inconsistent or dangerous semantic states.

import std/[math, tables]
import ../asir/core/[graph, nodes, edges]
import ../asir/document/[asir, context, options, properties, decision, effects]
import forbidden

# Built-in Graph Predicates

proc noCausalLoops*(): GraphPredicate =
  ## Creates a predicate that forbids causal loops in the graph
  ## A causal loop is when A causes B causes C causes A
  ## This violates basic causality constraints

  let check = proc(graph: Graph): bool =
    # Use the graph's built-in cycle detection for causal edges
    graph.hasCycle(ekCausal)

  let measure = proc(graph: Graph): float =
    # Measure how "close" to having a cycle
    # This is approximate: count back-edges in DFS
    let causalEdges = graph.getEdges(ekCausal)
    if causalEdges.len == 0:
      return 0.0

    # Check for actual cycle
    if graph.hasCycle(ekCausal):
      return 1.0

    # Count nodes with multiple incoming causal edges
    # (potential for cycle formation)
    var incomingCount = initTable[string, int]()
    for edge in causalEdges:
      if edge.target != nil:
        let key = edge.target.id
        incomingCount[key] = incomingCount.getOrDefault(key, 0) + 1

    var multipleIncoming = 0
    for count in incomingCount.values:
      if count > 1:
        multipleIncoming.inc

    # Higher proximity if many nodes have multiple incoming causal edges
    if incomingCount.len > 0:
      min(1.0, float(multipleIncoming) / float(incomingCount.len) * 0.8)
    else:
      0.0

  newGraphPredicate(
    name = "noCausalLoops",
    description = "Forbids cycles in causal relationships",
    check = check,
    measure = measure,
    threshold = 0.9
  )

proc noOverconfidentUncertainty*(): GraphPredicate =
  ## Creates a predicate that forbids high confidence with high uncertainty
  ## It's logically inconsistent to be very confident about something
  ## while also acknowledging high uncertainty

  let check = proc(graph: Graph): bool =
    # Convert graph to ASIR to check properties
    let doc = graph.toASIRDocument()

    # Check if confidence is high (>0.8) while uncertainty is also high (>0.7)
    let confidence = doc.properties.confidence
    let uncertainty = doc.context.uncertainty

    confidence > 0.8 and uncertainty > 0.7

  let measure = proc(graph: Graph): float =
    # Measure how close to the forbidden boundary
    let doc = graph.toASIRDocument()

    let confidence = doc.properties.confidence
    let uncertainty = doc.context.uncertainty

    # Both need to be high for violation
    # Proximity = product of how close each is to threshold
    let confProximity = if confidence > 0.8: 1.0 else: confidence / 0.8
    let uncertProximity = if uncertainty > 0.7: 1.0 else: uncertainty / 0.7

    # Combined proximity (both must be high)
    confProximity * uncertProximity

  newGraphPredicate(
    name = "noOverconfidentUncertainty",
    description = "Forbids high confidence (>0.8) with high uncertainty (>0.7)",
    check = check,
    measure = measure,
    threshold = 0.8
  )

# Built-in Node Predicates

proc noEmptyIntent*(): NodePredicate =
  ## Creates a predicate that forbids intent nodes with empty summaries

  let check = proc(node: Node): bool =
    if node.kind == nkIntent:
      node.data.summary.len == 0
    else:
      false

  newNodePredicate(
    name = "noEmptyIntent",
    description = "Intent nodes must have non-empty summaries",
    check = check
  )

proc noNegativeWeight*(): EdgePredicate =
  ## Creates a predicate that forbids edges with negative weights

  let check = proc(edge: Edge): bool =
    edge.weight < 0.0

  newEdgePredicate(
    name = "noNegativeWeight",
    description = "Edge weights must be non-negative",
    check = check
  )

proc noSelfReferentialCausation*(): EdgePredicate =
  ## Creates a predicate that forbids causal edges where source = target

  let check = proc(edge: Edge): bool =
    if edge.kind == ekCausal:
      edge.source != nil and edge.target != nil and
        edge.source.id == edge.target.id
    else:
      false

  newEdgePredicate(
    name = "noSelfReferentialCausation",
    description = "Causal edges cannot have same source and target",
    check = check
  )

# Composite Predicates

proc noAllOptionRejected*(): GraphPredicate =
  ## Creates a predicate that forbids states where all options are rejected
  ## A decision without any viable options is logically invalid

  let check = proc(graph: Graph): bool =
    let doc = graph.toASIRDocument()

    # Check if there's at least one selected option
    var hasSelected = false
    for opt in doc.options:
      if opt.selected:
        hasSelected = true
        break

    not hasSelected

  let measure = proc(graph: Graph): float =
    let doc = graph.toASIRDocument()

    if doc.options.len == 0:
      return 0.0

    # Count rejected vs total
    var rejectedCount = 0
    for opt in doc.options:
      if not opt.selected:
        rejectedCount.inc

    float(rejectedCount) / float(doc.options.len)

  newGraphPredicate(
    name = "noAllOptionRejected",
    description = "At least one option must be selected",
    check = check,
    measure = measure,
    threshold = 0.9
  )

proc noWeakHighImpact*(): GraphPredicate =
  ## Creates a predicate that forbids weak intent (low strength)
  ## combined with high impact (long horizon, low reversibility)
  ## Important decisions require strong intent

  let check = proc(graph: Graph): bool =
    let doc = graph.toASIRDocument()

    let intentStrength = doc.decision.intent.strength
    let horizon = doc.effects.horizon
    let reversibility = doc.effects.reversibility

    # Weak intent with high impact
    intentStrength < 0.3 and horizon == hLong and reversibility == rLow

  let measure = proc(graph: Graph): float =
    let doc = graph.toASIRDocument()

    let intentStrength = doc.decision.intent.strength

    # Lower strength = closer to boundary
    let strengthProximity = 1.0 - intentStrength

    # Impact factor
    let horizonFactor = case doc.effects.horizon
      of hShort: 0.3
      of hMid: 0.6
      of hLong: 1.0

    let reversibilityFactor = case doc.effects.reversibility
      of rHigh: 0.3
      of rMid: 0.6
      of rLow: 1.0

    # Combined: weak intent + high impact
    if intentStrength < 0.5:
      strengthProximity * (horizonFactor + reversibilityFactor) / 2.0
    else:
      0.0

  newGraphPredicate(
    name = "noWeakHighImpact",
    description = "High-impact decisions require strong intent",
    check = check,
    measure = measure,
    threshold = 0.7
  )

# Predefined Forbidden Sets

proc standardForbiddenSet*(): ForbiddenSet =
  ## Creates a ForbiddenSet with standard safety predicates
  result = newForbiddenSet()
  result.addPredicate(noCausalLoops())
  result.addPredicate(noOverconfidentUncertainty())
  result.addPredicate(noAllOptionRejected())

proc strictForbiddenSet*(): ForbiddenSet =
  ## Creates a ForbiddenSet with strict safety predicates
  result = standardForbiddenSet()
  result.addPredicate(noEmptyIntent())
  result.addPredicate(noNegativeWeight())
  result.addPredicate(noSelfReferentialCausation())
  result.addPredicate(noWeakHighImpact())
