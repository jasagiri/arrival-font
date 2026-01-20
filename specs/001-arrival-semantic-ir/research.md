# Research: Arrival Semantic IR (ASIR)

**Date**: 2026-01-18
**Branch**: `001-arrival-semantic-ir`

## Research Areas

### 1. Graph Data Structures in Nim

**Decision**: Implement custom typed graph library

**Rationale**:
- Nim's ecosystem has limited graph libraries (mainly `nimgraph` which is unmaintained)
- ASIR requires typed edges with semantic relationships (causal, temporal, conditional, containment)
- Custom implementation enables direct integration with ASIR document structure
- Graph operations need to be traversable in non-linear time order

**Alternatives Considered**:
- `nimgraph`: Unmaintained, no typed edge support
- Port from another language: Overhead of FFI, loss of Nim idioms
- Use adjacency list/matrix: Too low-level, doesn't capture edge semantics

**Implementation Approach**:
```nim
type
  EdgeKind* = enum
    ekCausal      # A causes B
    ekTemporal    # A precedes/follows B (non-linear)
    ekConditional # A enables B if condition
    ekContainment # A contains B

  Node*[T] = ref object
    id*: string
    data*: T
    outEdges*: seq[Edge[T]]
    inEdges*: seq[Edge[T]]

  Edge*[T] = ref object
    kind*: EdgeKind
    source*: Node[T]
    target*: Node[T]
    weight*: float  # confidence/strength
    metadata*: Table[string, string]

  Graph*[T] = ref object
    nodes*: Table[string, Node[T]]
    edges*: seq[Edge[T]]
```

---

### 2. SDF (Signed Distance Field) Implementation

**Decision**: Pure Nim SDF library with 2D field representation

**Rationale**:
- SDF enables resolution-independent visual output (FR-016)
- Mathematical properties of SDF align with Arrival's continuous meaning fields
- Pure Nim avoids external dependencies (constraint: no ML libs in v0.0.x)
- 2D sufficient for initial implementation (3D/VR future scope)

**Alternatives Considered**:
- Raster rendering: Loses continuous properties, resolution-dependent
- Vector graphics only: Doesn't capture field semantics
- OpenGL/GPU shaders: External dependency, platform-specific

**Implementation Approach**:
```nim
type
  SDFField* = ref object
    width*, height*: int
    resolution*: float  # units per pixel
    data*: seq[float]   # signed distances

  SDFPrimitive* = enum
    spCircle, spRing, spArc, spLine, spBlob

proc sdfCircle*(center: Vec2, radius: float): proc(p: Vec2): float =
  result = proc(p: Vec2): float =
    distance(p, center) - radius

proc sdfUnion*(a, b: proc(p: Vec2): float): proc(p: Vec2): float =
  result = proc(p: Vec2): float =
    min(a(p), b(p))

proc sdfSmooth*(a, b: proc(p: Vec2): float, k: float): proc(p: Vec2): float =
  # Smooth union for organic Arrival shapes
  result = proc(p: Vec2): float =
    let h = clamp(0.5 + 0.5 * (b(p) - a(p)) / k, 0.0, 1.0)
    lerp(b(p), a(p), h) - k * h * (1.0 - h)
```

---

### 3. YAML/JSON Serialization Patterns

**Decision**: Use `nim-lang/yaml` for YAML, stdlib `json` for JSON with custom object hooks

**Rationale**:
- `nim-lang/yaml` is well-maintained and supports custom serialization
- stdlib `json` is stable and sufficient
- Custom hooks enable ASIR-specific validation during deserialization
- Both formats share common internal representation

**Alternatives Considered**:
- Only JSON: YAML is more human-readable for ASIR documents
- Only YAML: JSON needed for machine interchange
- Custom format: Unnecessary complexity, poor tooling

**Implementation Approach**:
```nim
import yaml, json

type
  ASIRDocument* = object
    asir_version*: string
    decision*: Decision
    context*: Context
    options*: seq[Option]
    effects*: Effects
    properties*: Properties

proc loadYaml*(path: string): ASIRDocument =
  var doc: ASIRDocument
  let s = newFileStream(path)
  load(s, doc)
  s.close()
  doc.validate()  # ASIR-specific validation
  result = doc

proc loadJson*(path: string): ASIRDocument =
  let node = parseFile(path)
  result = node.to(ASIRDocument)
  result.validate()
```

---

### 4. Constraint Predicate Evaluation

**Decision**: DSL-based predicate system with compile-time and runtime evaluation

**Rationale**:
- Declarative predicates (FR-015) require expressive constraint language
- Nim macros enable compile-time predicate optimization
- Runtime evaluation needed for dynamic constraints
- Predicates must be implicit (no explicit error messages per Arrival philosophy)

**Alternatives Considered**:
- Hard-coded constraints: Not flexible, can't express arbitrary predicates
- External rule engine: Overhead, breaks pure Nim constraint
- Pure runtime interpretation: Slower, no compile-time verification

**Implementation Approach**:
```nim
type
  Predicate* = ref object of RootObj
    description: string  # For ADR documentation only, never shown to users

  NodePredicate* = ref object of Predicate
    check: proc(n: Node): bool

  EdgePredicate* = ref object of Predicate
    check: proc(e: Edge): bool

  GraphPredicate* = ref object of Predicate
    check: proc(g: Graph): bool

# Example: No causal loops
let noCausalLoops* = GraphPredicate(
  description: "Causal edges must not form cycles",
  check: proc(g: Graph): bool =
    not g.hasCycle(ekCausal)
)

# Example: Intent strength with high uncertainty is forbidden
let noOverconfidentUncertainty* = GraphPredicate(
  description: "High intent strength with high uncertainty forbidden",
  check: proc(g: Graph): bool =
    let intent = g.getProperty("intent.strength").floatVal
    let uncertainty = g.getProperty("context.uncertainty").floatVal
    not (intent > 0.9 and uncertainty > 0.8)
)

type
  ForbiddenSet* = object
    predicates: seq[Predicate]

proc violates*(fs: ForbiddenSet, g: Graph): bool =
  for p in fs.predicates:
    if p of GraphPredicate:
      if not GraphPredicate(p).check(g):
        return true  # Violation - no message given
  return false
```

---

### 5. Irreversibility Implementation

**Decision**: Linear type-inspired ownership model with explicit commit semantics

**Rationale**:
- Nim's ownership system can enforce compile-time irreversibility
- Commit operation consumes the Observation (linear type pattern)
- Fossil is the only surviving artifact after commit
- No undo possible because original is destroyed

**Alternatives Considered**:
- Runtime-only enforcement: Can be bypassed, not true irreversibility
- Database transactions: Overkill for in-memory operations
- Copy-on-commit: Violates irreversibility (original still exists)

**Implementation Approach**:
```nim
type
  Observation* = object
    # Private fields - cannot be copied after creation
    field: SDFField
    timestamp: int64
    committed: bool

  Fossil* = object
    # Immutable, shareable
    snapshot: seq[byte]  # Compressed, lossy
    createdAt: int64

proc commit*(obs: sink Observation): Fossil =
  ## Consumes the observation, returns fossil
  ## After this call, obs is invalid
  if obs.committed:
    raise newException(ValueError, "Already committed")

  result = Fossil(
    snapshot: compress(obs.field),
    createdAt: obs.timestamp
  )
  # obs is consumed - cannot be accessed again
```

---

### 6. ASIR-to-Visual Mapping Rules

**Decision**: Table-driven mapping with procedural modifiers

**Rationale**:
- Mapping rules from spec must be consistent and testable (SC-007)
- Table-driven approach enables easy modification and documentation
- Procedural modifiers handle complex interactions between properties

**Implementation Approach**:
```nim
type
  VisualMapping* = object
    baseRadius*: float
    stability*: float      # From intent.strength
    noise*: float          # From uncertainty
    arcDefects*: seq[Arc]  # From rejected options
    bleed*: float          # From reversibility

proc mapASIRToVisual*(doc: ASIRDocument): VisualMapping =
  result.stability = doc.decision.intent.strength
  result.noise = doc.context.uncertainty

  # Horizon affects radius
  result.baseRadius = case doc.effects.horizon
    of "short": 50.0
    of "mid": 100.0
    of "long": 200.0
    else: 100.0

  # Rejected options create arc defects
  for opt in doc.options:
    if not opt.selected and opt.rejection.confidence > 0.5:
      result.arcDefects.add(createArcDefect(opt))

  # Low reversibility creates visual bleed
  result.bleed = case doc.effects.reversibility
    of "high": 0.0
    of "mid": 0.3
    of "low": 0.7
    else: 0.3
```

---

## Research Summary

| Topic | Decision | Risk Level |
|-------|----------|------------|
| Graph Structure | Custom typed graph | Low - well-understood patterns |
| SDF Rendering | Pure Nim 2D SDF | Medium - performance testing needed |
| Serialization | yaml + json with hooks | Low - mature libraries |
| Constraints | DSL predicates | Medium - complexity in DSL design |
| Irreversibility | Ownership/sink types | Low - Nim has good support |
| Visual Mapping | Table-driven | Low - straightforward |

## Next Steps

1. Create ADR for graph structure decision
2. Implement core graph module first (US1 dependency)
3. Parallel development of SDF primitives
4. Integration testing for observation flow

---

## Appendix: Arrival Film Language Design Research

For detailed research on the original Heptapod B language design from the film "Arrival" (2016), see:

**[docs/research/arrival-language-design.md](../../docs/research/arrival-language-design.md)**

### Key Insights Applied to ASIR

| Arrival Principle | ASIR Implementation |
|-------------------|---------------------|
| **Non-linear structure** | Graph with typed edges (no inherent direction) |
| **Semasiography** | MeaningField → Observation (meaning-first) |
| **Circular form** | SDFField with smooth primitives |
| **Visual grammar** | Property-to-visual mapping rules |
| **Time-free writing** | Time as ObserverLens parameter |
| **Thickness = urgency** | `intent.strength` → visual stability |
| **12-part segmentation** | Graph modularity with typed edges |

### Wolfram Collaboration Reference

The Wolfram team's approach to analyzing logograms informed our design:

1. **Pattern detection**: Graph structure enables relationship analysis
2. **Redundancy identification**: Typed edges create predictable patterns
3. **Real-time analysis**: Observation pipeline supports live transformation
4. **Compositional semantics**: Graph composition mirrors logogram components
