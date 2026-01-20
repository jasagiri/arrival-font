## Graph container for the MeaningField
##
## The Graph type is the runtime representation of an ASIR document.
## It contains nodes (concepts) and typed edges (relationships).

import std/[tables, sets, sequtils]
import nodes, edges

type
  Graph* = ref object
    ## A directed graph with typed edges representing a MeaningField
    nodes*: Table[string, Node]
    edges*: seq[Edge]

proc newGraph*(): Graph =
  ## Create an empty graph
  result = Graph(
    nodes: initTable[string, Node](),
    edges: @[]
  )

proc addNode*(graph: Graph, node: Node) =
  ## Add a node to the graph
  graph.nodes[node.id] = node

proc addEdge*(graph: Graph, edge: Edge) =
  ## Add an edge to the graph
  ## Note: Nodes must already exist in the graph
  if edge.source.id notin graph.nodes:
    graph.nodes[edge.source.id] = edge.source
  if edge.target.id notin graph.nodes:
    graph.nodes[edge.target.id] = edge.target
  graph.edges.add(edge)

proc addEdge*(graph: Graph, source, target: Node, kind: EdgeKind, weight: float = 1.0): Edge =
  ## Create and add an edge between two nodes, returning the created edge
  result = newEdge(kind, source, target, weight)
  graph.addEdge(result)

proc getNode*(graph: Graph, id: string): Node =
  ## Get a node by ID, returns nil if not found
  if id in graph.nodes:
    result = graph.nodes[id]
  else:
    result = nil

proc getEdges*(graph: Graph, kind: EdgeKind): seq[Edge] =
  ## Get all edges of a specific kind
  result = graph.edges.filterIt(it.kind == kind)

proc getOutEdges*(graph: Graph, node: Node): seq[Edge] =
  ## Get all outgoing edges from a node
  result = graph.edges.filterIt(it.source.id == node.id)

proc getInEdges*(graph: Graph, node: Node): seq[Edge] =
  ## Get all incoming edges to a node
  result = graph.edges.filterIt(it.target.id == node.id)

proc getOutEdges*(graph: Graph, node: Node, kind: EdgeKind): seq[Edge] =
  ## Get outgoing edges of a specific kind from a node
  result = graph.edges.filterIt(it.source.id == node.id and it.kind == kind)

proc getInEdges*(graph: Graph, node: Node, kind: EdgeKind): seq[Edge] =
  ## Get incoming edges of a specific kind to a node
  result = graph.edges.filterIt(it.target.id == node.id and it.kind == kind)

proc nodeCount*(graph: Graph): int =
  ## Get the number of nodes in the graph
  result = graph.nodes.len

proc edgeCount*(graph: Graph): int =
  ## Get the number of edges in the graph
  result = graph.edges.len

proc hasNode*(graph: Graph, id: string): bool =
  ## Check if a node exists in the graph
  result = id in graph.nodes

proc hasEdge*(graph: Graph, source, target: string, kind: EdgeKind): bool =
  ## Check if an edge exists between two nodes
  for edge in graph.edges:
    if edge.source.id == source and edge.target.id == target and edge.kind == kind:
      return true
  result = false

# Cycle detection using DFS
proc hasCycleFrom(graph: Graph, nodeId: string, kind: EdgeKind,
                  visited: var HashSet[string], recStack: var HashSet[string]): bool =
  ## Helper for cycle detection using DFS
  visited.incl(nodeId)
  recStack.incl(nodeId)

  let node = graph.getNode(nodeId)
  if node != nil:
    for edge in graph.getOutEdges(node, kind):
      let targetId = edge.target.id
      if targetId notin visited:
        if graph.hasCycleFrom(targetId, kind, visited, recStack):
          return true
      elif targetId in recStack:
        return true

  recStack.excl(nodeId)
  result = false

proc hasCycle*(graph: Graph, kind: EdgeKind): bool =
  ## Check if the graph has a cycle for a given edge kind
  ## Uses DFS-based cycle detection
  var visited = initHashSet[string]()
  var recStack = initHashSet[string]()

  for nodeId in graph.nodes.keys:
    if nodeId notin visited:
      if graph.hasCycleFrom(nodeId, kind, visited, recStack):
        return true

  result = false

proc hasCausalCycle*(graph: Graph): bool =
  ## Check if the graph has a causal cycle (forbidden in Arrival)
  result = graph.hasCycle(ekCausal)

proc getAllNodes*(graph: Graph): seq[Node] =
  ## Get all nodes in the graph
  for node in graph.nodes.values:
    result.add(node)

proc getAllNodes*(graph: Graph, kind: NodeKind): seq[Node] =
  ## Get all nodes of a specific kind
  for node in graph.nodes.values:
    if node.kind == kind:
      result.add(node)

proc removeNode*(graph: Graph, id: string) =
  ## Remove a node and all its edges from the graph
  if id in graph.nodes:
    graph.nodes.del(id)
    graph.edges = graph.edges.filterIt(
      it.source.id != id and it.target.id != id
    )

proc removeEdge*(graph: Graph, source, target: string, kind: EdgeKind) =
  ## Remove an edge from the graph
  graph.edges = graph.edges.filterIt(
    not (it.source.id == source and it.target.id == target and it.kind == kind)
  )

proc clear*(graph: Graph) =
  ## Clear all nodes and edges from the graph
  graph.nodes.clear()
  graph.edges = @[]

proc `$`*(graph: Graph): string =
  ## String representation of the graph
  result = "Graph(nodes: " & $graph.nodeCount & ", edges: " & $graph.edgeCount & ")"
