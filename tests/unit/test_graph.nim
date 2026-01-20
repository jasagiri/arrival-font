## Unit tests for the MeaningField graph library

import std/[unittest, json]
import ../../src/asir/core/[nodes, edges, graph]

suite "Node Tests":
  test "create basic node":
    let node = newNode("test-1", nkConcept)
    check node.id == "test-1"
    check node.kind == nkConcept

  test "create intent node":
    let node = newIntentNode("intent-1", "Test intent", 0.8)
    check node.id == "intent-1"
    check node.kind == nkIntent
    check node.data.summary == "Test intent"
    check node.data.strength == 0.8

  test "create option node":
    let node = newOptionNode("opt-1", "Option A", true, 0.9)
    check node.id == "opt-1"
    check node.kind == nkOption
    check node.data.label == "Option A"
    check node.data.selected == true
    check node.data.confidence == 0.9

  test "node properties":
    let node = newNode("test-2", nkConcept)
    node.setProperty("key", %"value")
    check node.getProperty("key") == %"value"
    check node.getProperty("missing") == nil

suite "Edge Tests":
  test "create causal edge":
    let a = newNode("a", nkConcept)
    let b = newNode("b", nkConcept)
    let edge = newCausalEdge(a, b, 0.7)
    check edge.kind == ekCausal
    check edge.source.id == "a"
    check edge.target.id == "b"
    check edge.weight == 0.7

  test "create temporal edge":
    let a = newNode("a", nkConcept)
    let b = newNode("b", nkConcept)
    let edge = newTemporalEdge(a, b)
    check edge.kind == ekTemporal
    check edge.weight == 1.0

  test "edge metadata":
    let a = newNode("a", nkConcept)
    let b = newNode("b", nkConcept)
    let edge = newEdge(ekConditional, a, b)
    edge.setMetadata("condition", "if X > 0")
    check edge.getMetadata("condition") == "if X > 0"
    check edge.getMetadata("missing") == ""

suite "Graph Tests":
  test "create empty graph":
    let g = newGraph()
    check g.nodeCount == 0
    check g.edgeCount == 0

  test "add nodes":
    let g = newGraph()
    let a = newNode("a", nkConcept)
    let b = newNode("b", nkIntent)
    g.addNode(a)
    g.addNode(b)
    check g.nodeCount == 2
    check g.hasNode("a")
    check g.hasNode("b")

  test "add edges":
    let g = newGraph()
    let a = newNode("a", nkConcept)
    let b = newNode("b", nkConcept)
    g.addNode(a)
    g.addNode(b)
    g.addEdge(newCausalEdge(a, b))
    check g.edgeCount == 1
    check g.hasEdge("a", "b", ekCausal)

  test "get node":
    let g = newGraph()
    let a = newNode("a", nkConcept)
    g.addNode(a)
    check g.getNode("a") == a
    check g.getNode("missing") == nil

  test "get edges by kind":
    let g = newGraph()
    let a = newNode("a", nkConcept)
    let b = newNode("b", nkConcept)
    let c = newNode("c", nkConcept)
    g.addNode(a)
    g.addNode(b)
    g.addNode(c)
    g.addEdge(newCausalEdge(a, b))
    g.addEdge(newTemporalEdge(b, c))
    g.addEdge(newCausalEdge(a, c))
    check g.getEdges(ekCausal).len == 2
    check g.getEdges(ekTemporal).len == 1

  test "get out edges":
    let g = newGraph()
    let a = newNode("a", nkConcept)
    let b = newNode("b", nkConcept)
    let c = newNode("c", nkConcept)
    g.addNode(a)
    g.addNode(b)
    g.addNode(c)
    g.addEdge(newCausalEdge(a, b))
    g.addEdge(newCausalEdge(a, c))
    check g.getOutEdges(a).len == 2
    check g.getOutEdges(b).len == 0

  test "get in edges":
    let g = newGraph()
    let a = newNode("a", nkConcept)
    let b = newNode("b", nkConcept)
    let c = newNode("c", nkConcept)
    g.addNode(a)
    g.addNode(b)
    g.addNode(c)
    g.addEdge(newCausalEdge(a, b))
    g.addEdge(newCausalEdge(c, b))
    check g.getInEdges(b).len == 2
    check g.getInEdges(a).len == 0

suite "Cycle Detection Tests":
  test "no cycle":
    let g = newGraph()
    let a = newNode("a", nkConcept)
    let b = newNode("b", nkConcept)
    let c = newNode("c", nkConcept)
    g.addNode(a)
    g.addNode(b)
    g.addNode(c)
    g.addEdge(newCausalEdge(a, b))
    g.addEdge(newCausalEdge(b, c))
    check not g.hasCycle(ekCausal)

  test "simple cycle":
    let g = newGraph()
    let a = newNode("a", nkConcept)
    let b = newNode("b", nkConcept)
    g.addNode(a)
    g.addNode(b)
    g.addEdge(newCausalEdge(a, b))
    g.addEdge(newCausalEdge(b, a))
    check g.hasCycle(ekCausal)

  test "longer cycle":
    let g = newGraph()
    let a = newNode("a", nkConcept)
    let b = newNode("b", nkConcept)
    let c = newNode("c", nkConcept)
    g.addNode(a)
    g.addNode(b)
    g.addNode(c)
    g.addEdge(newCausalEdge(a, b))
    g.addEdge(newCausalEdge(b, c))
    g.addEdge(newCausalEdge(c, a))
    check g.hasCycle(ekCausal)

  test "cycle in different edge kind":
    let g = newGraph()
    let a = newNode("a", nkConcept)
    let b = newNode("b", nkConcept)
    g.addNode(a)
    g.addNode(b)
    g.addEdge(newCausalEdge(a, b))
    g.addEdge(newTemporalEdge(b, a))  # Cycle in temporal, not causal
    check not g.hasCycle(ekCausal)
    check g.hasCycle(ekTemporal)

  test "hasCausalCycle helper":
    let g = newGraph()
    let a = newNode("a", nkConcept)
    let b = newNode("b", nkConcept)
    g.addNode(a)
    g.addNode(b)
    g.addEdge(newCausalEdge(a, b))
    g.addEdge(newCausalEdge(b, a))
    check g.hasCausalCycle()

suite "Graph Modification Tests":
  test "remove node":
    let g = newGraph()
    let a = newNode("a", nkConcept)
    let b = newNode("b", nkConcept)
    g.addNode(a)
    g.addNode(b)
    g.addEdge(newCausalEdge(a, b))
    g.removeNode("a")
    check g.nodeCount == 1
    check not g.hasNode("a")
    check g.edgeCount == 0  # Edge removed with node

  test "remove edge":
    let g = newGraph()
    let a = newNode("a", nkConcept)
    let b = newNode("b", nkConcept)
    g.addNode(a)
    g.addNode(b)
    g.addEdge(newCausalEdge(a, b))
    g.removeEdge("a", "b", ekCausal)
    check g.edgeCount == 0
    check g.nodeCount == 2  # Nodes preserved

  test "clear graph":
    let g = newGraph()
    let a = newNode("a", nkConcept)
    let b = newNode("b", nkConcept)
    g.addNode(a)
    g.addNode(b)
    g.addEdge(newCausalEdge(a, b))
    g.clear()
    check g.nodeCount == 0
    check g.edgeCount == 0

when isMainModule:
  echo "Running graph tests..."
