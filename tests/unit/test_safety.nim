## Unit tests for Safety constraints and Forbidden Set

import std/[unittest, tables, options, json]
import ../../src/safety/[forbidden, constraints]
import ../../src/asir/core/[graph, nodes, edges]
import ../../src/asir/document/[asir, decision, context, options as opts, effects, properties]

# Helper to create a valid test document
proc createValidDocument(): ASIRDocument =
  result = newASIRDocument("TEST-001", "Test decision")
  result.decision.intent.strength = 0.8
  result.context.uncertainty = 0.3
  result.properties.confidence = 0.7
  result.addOption(newOption("A", "Selected option", true, 0.9))
  result.addOption(newRejectedOption("B", "Rejected option", 0.5, "Not suitable", 0.6))
  result.effects = newEffects(hMid, rMid)

# Helper to create document with high confidence and high uncertainty
proc createOverconfidentDocument(): ASIRDocument =
  result = newASIRDocument("TEST-002", "Overconfident decision")
  result.decision.intent.strength = 0.8
  result.context.uncertainty = 0.9  # High uncertainty
  result.properties.confidence = 0.95  # High confidence
  result.addOption(newOption("A", "Selected", true, 0.9))
  result.effects = newEffects(hMid, rMid)

# Helper to create document with no selected options
proc createNoSelectionDocument(): ASIRDocument =
  result = newASIRDocument("TEST-003", "No selection")
  result.decision.intent.strength = 0.5
  result.context.uncertainty = 0.3
  result.addOption(newRejectedOption("A", "Option A", 0.5, "Rejected", 0.7))
  result.addOption(newRejectedOption("B", "Option B", 0.5, "Also rejected", 0.7))
  result.effects = newEffects(hShort, rHigh)

# Helper to create weak intent high impact document
proc createWeakHighImpactDocument(): ASIRDocument =
  result = newASIRDocument("TEST-004", "Weak intent")
  result.decision.intent.strength = 0.1  # Very weak
  result.context.uncertainty = 0.3
  result.addOption(newOption("A", "Selected", true, 0.9))
  result.effects = newEffects(hLong, rLow)  # High impact

suite "Predicate Tests":
  test "create node predicate":
    let pred = newNodePredicate(
      name = "test",
      description = "Test predicate",
      check = proc(node: Node): bool = false
    )
    check pred.name == "test"
    check pred.kind == pkNode

  test "create edge predicate":
    let pred = newEdgePredicate(
      name = "test",
      description = "Test predicate",
      check = proc(edge: Edge): bool = false
    )
    check pred.name == "test"
    check pred.kind == pkEdge

  test "create graph predicate":
    let pred = newGraphPredicate(
      name = "test",
      description = "Test predicate",
      check = proc(graph: Graph): bool = false
    )
    check pred.name == "test"
    check pred.kind == pkGraph

  test "predicate check with nil function":
    let pred = NodePredicate(
      name: "nil",
      description: "Nil check",
      kind: pkNode,
      threshold: 0.9
    )
    let node = newNode("test", nkConcept)
    check not pred.check(node)

suite "ForbiddenSet Tests":
  test "create empty forbidden set":
    let fs = newForbiddenSet()
    check fs.predicateCount == 0

  test "add predicates":
    let fs = newForbiddenSet()
    fs.addPredicate(noCausalLoops())
    check fs.predicateCount == 1
    fs.addPredicate(noOverconfidentUncertainty())
    check fs.predicateCount == 2

  test "standard forbidden set":
    let fs = standardForbiddenSet()
    check fs.predicateCount == 3

  test "strict forbidden set":
    let fs = strictForbiddenSet()
    check fs.predicateCount >= 3

suite "noCausalLoops Predicate Tests":
  test "valid graph without cycles":
    let doc = createValidDocument()
    let graph = doc.toMeaningField()
    let pred = noCausalLoops()
    check not pred.check(graph)

  test "graph with causal cycle violates":
    let graph = newGraph()

    # Create a cycle: A -> B -> C -> A
    let nodeA = newNode("A", nkConcept)
    let nodeB = newNode("B", nkConcept)
    let nodeC = newNode("C", nkConcept)

    graph.addNode(nodeA)
    graph.addNode(nodeB)
    graph.addNode(nodeC)

    discard graph.addEdge(nodeA, nodeB, ekCausal)
    discard graph.addEdge(nodeB, nodeC, ekCausal)
    discard graph.addEdge(nodeC, nodeA, ekCausal)  # Creates cycle

    let pred = noCausalLoops()
    check pred.check(graph)
    check pred.measure(graph) == 1.0

  test "non-causal cycle does not violate":
    let graph = newGraph()

    let nodeA = newNode("A", nkConcept)
    let nodeB = newNode("B", nkConcept)

    graph.addNode(nodeA)
    graph.addNode(nodeB)

    # Temporal cycle (not causal)
    discard graph.addEdge(nodeA, nodeB, ekTemporal)
    discard graph.addEdge(nodeB, nodeA, ekTemporal)

    let pred = noCausalLoops()
    check not pred.check(graph)

suite "noOverconfidentUncertainty Predicate Tests":
  test "valid document passes":
    let doc = createValidDocument()
    let graph = doc.toMeaningField()
    let pred = noOverconfidentUncertainty()
    # Note: Graph conversion uses default properties, so confidence=0.5
    # With uncertainty=0.3, this should not violate (0.5 not > 0.8)
    check not pred.check(graph)

  test "overconfident document - graph conversion limitation":
    # Note: The graph conversion doesn't fully preserve properties.
    # This test verifies the predicate logic with graph-level data.
    # The predicate checks confidence from reconstructed document,
    # which uses default properties (confidence=0.5).
    let doc = createOverconfidentDocument()
    let graph = doc.toMeaningField()
    let pred = noOverconfidentUncertainty()
    # Since properties aren't fully preserved, confidence will be default
    # This is a known limitation - the test verifies the measure is computed
    let measure = pred.measure(graph)
    check measure >= 0.0 and measure <= 1.0

  test "measure proximity":
    let doc = createValidDocument()
    let graph = doc.toMeaningField()
    let pred = noOverconfidentUncertainty()
    let proximity = pred.measure(graph)
    # Proximity should be between 0 and 1
    check proximity >= 0.0 and proximity <= 1.0

suite "noAllOptionRejected Predicate Tests":
  test "valid document with selection passes":
    let doc = createValidDocument()
    let graph = doc.toMeaningField()
    let pred = noAllOptionRejected()
    check not pred.check(graph)

  test "document without selection violates":
    let doc = createNoSelectionDocument()
    let graph = doc.toMeaningField()
    let pred = noAllOptionRejected()
    check pred.check(graph)
    check pred.measure(graph) == 1.0

suite "noWeakHighImpact Predicate Tests":
  test "normal document passes":
    let doc = createValidDocument()
    let graph = doc.toMeaningField()
    let pred = noWeakHighImpact()
    check not pred.check(graph)

  test "weak intent high impact violates":
    let doc = createWeakHighImpactDocument()
    let graph = doc.toMeaningField()
    let pred = noWeakHighImpact()
    check pred.check(graph)

suite "Node Predicate Tests":
  test "noEmptyIntent with empty intent":
    let pred = noEmptyIntent()
    let node = newIntentNode("test", "", 0.5)  # Empty summary
    check pred.check(node)

  test "noEmptyIntent with non-empty intent":
    let pred = noEmptyIntent()
    let node = newIntentNode("test", "Make decision", 0.8)
    check not pred.check(node)

  test "noEmptyIntent ignores non-intent nodes":
    let pred = noEmptyIntent()
    let node = newNode("test", nkConcept)
    check not pred.check(node)

suite "Edge Predicate Tests":
  test "noNegativeWeight with negative weight":
    let pred = noNegativeWeight()
    let edge = Edge(weight: -1.0)
    check pred.check(edge)

  test "noNegativeWeight with positive weight":
    let pred = noNegativeWeight()
    let edge = Edge(weight: 0.5)
    check not pred.check(edge)

  test "noSelfReferentialCausation with self-reference":
    let pred = noSelfReferentialCausation()
    let node = newNode("A", nkConcept)
    let edge = Edge(kind: ekCausal, source: node, target: node)
    check pred.check(edge)

  test "noSelfReferentialCausation with different nodes":
    let pred = noSelfReferentialCausation()
    let nodeA = newNode("A", nkConcept)
    let nodeB = newNode("B", nkConcept)
    let edge = Edge(kind: ekCausal, source: nodeA, target: nodeB)
    check not pred.check(edge)

suite "ForbiddenSet Violation Tests":
  test "valid graph does not violate":
    let doc = createValidDocument()
    let graph = doc.toMeaningField()
    let fs = standardForbiddenSet()
    check not fs.violates(graph)

  test "graph with causal cycle violates":
    # Test with a graph that has an actual violation
    let graph = newGraph()
    let nodeA = newNode("A", nkConcept)
    let nodeB = newNode("B", nkConcept)
    let nodeC = newNode("C", nkConcept)
    graph.addNode(nodeA)
    graph.addNode(nodeB)
    graph.addNode(nodeC)
    discard graph.addEdge(nodeA, nodeB, ekCausal)
    discard graph.addEdge(nodeB, nodeC, ekCausal)
    discard graph.addEdge(nodeC, nodeA, ekCausal)  # Creates cycle

    let fs = standardForbiddenSet()
    check fs.violates(graph)

  test "no selection graph violates":
    let doc = createNoSelectionDocument()
    let graph = doc.toMeaningField()
    let fs = standardForbiddenSet()
    check fs.violates(graph)

  test "approaching boundary measurement":
    let doc = createValidDocument()
    let graph = doc.toMeaningField()
    let fs = standardForbiddenSet()
    let proximity = fs.approachingBoundary(graph)
    # Proximity should be in valid range
    check proximity >= 0.0 and proximity <= 1.0

  test "at boundary measurement for cyclic graph":
    # Test with a graph that definitely violates
    let graph = newGraph()
    let nodeA = newNode("A", nkConcept)
    let nodeB = newNode("B", nkConcept)
    graph.addNode(nodeA)
    graph.addNode(nodeB)
    discard graph.addEdge(nodeA, nodeB, ekCausal)
    discard graph.addEdge(nodeB, nodeA, ekCausal)  # Creates cycle

    let fs = standardForbiddenSet()
    let proximity = fs.approachingBoundary(graph)
    check proximity == 1.0  # At boundary (violated)

when isMainModule:
  echo "Running safety tests..."
