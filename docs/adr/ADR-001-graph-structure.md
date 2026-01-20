# ADR-001: Graph Structure Decision

**Date**: 2026-01-18
**Status**: Accepted
**Deciders**: Arrival Font Team

## Context

The Arrival Semantic IR (ASIR) requires a graph-based representation for MeaningField.
This graph must support:

1. **Typed edges** with semantic relationships (causal, temporal, conditional, containment)
2. **Cycle detection** for safety constraints (causal loops are forbidden)
3. **Efficient traversal** for observation generation
4. **Integration** with ASIR document structure

Nim's ecosystem has limited graph libraries:
- `nimgraph`: Unmaintained, no typed edge support
- Generic adjacency list/matrix: Too low-level, doesn't capture edge semantics

## Decision

Implement a **custom typed graph library** with the following structure:

```nim
type
  EdgeKind* = enum
    ekCausal      # A causes B
    ekTemporal    # A precedes/follows B (non-linear)
    ekConditional # A enables B if condition
    ekContainment # A contains B

  Node* = ref object
    id*: string
    kind*: NodeKind
    data*: NodeData

  Edge* = ref object
    kind*: EdgeKind
    source*: Node
    target*: Node
    weight*: float
    metadata*: Table[string, string]

  Graph* = ref object
    nodes*: Table[string, Node]
    edges*: seq[Edge]
```

Key design choices:
- **Reference semantics** for nodes (ref object) to allow sharing
- **Separate edge storage** in a seq for efficient iteration by kind
- **Hash table** for O(1) node lookup by ID
- **DFS-based cycle detection** per edge kind

## Consequences

### Positive

- **Direct semantic mapping**: Edge kinds match ASIR relationship types exactly
- **Type safety**: Nim's type system enforces correct edge construction
- **Performance**: O(1) node lookup, O(n) edge filtering by kind
- **Testability**: Simple structure enables comprehensive unit testing
- **Integration**: Direct conversion to/from ASIR document structure

### Negative

- **Memory overhead**: Reference types and hash tables have some overhead
- **No persistent data structure**: Modifications are in-place, not immutable
- **Custom implementation**: Requires maintenance, no community support

### Neutral

- **Cycle detection is O(V+E)**: Acceptable for expected graph sizes
- **Edges stored separately from nodes**: Trade-off between traversal patterns
