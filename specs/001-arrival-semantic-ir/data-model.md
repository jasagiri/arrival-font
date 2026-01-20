# Data Model: Arrival Semantic IR (ASIR)

**Date**: 2026-01-18
**Branch**: `001-arrival-semantic-ir`

## Entity Relationship Overview

```text
┌─────────────────────────────────────────────────────────────────────┐
│                         ASIR Document                                │
│  ┌──────────┐ ┌─────────┐ ┌─────────┐ ┌─────────┐ ┌────────────┐   │
│  │ Decision │ │ Context │ │ Options │ │ Effects │ │ Properties │   │
│  └────┬─────┘ └────┬────┘ └────┬────┘ └────┬────┘ └─────┬──────┘   │
│       │            │           │           │            │           │
│       └────────────┴───────────┴───────────┴────────────┘           │
│                              │                                       │
│                    ┌─────────▼─────────┐                            │
│                    │   MeaningField    │                            │
│                    │  (Runtime Graph)  │                            │
│                    └─────────┬─────────┘                            │
└──────────────────────────────┼──────────────────────────────────────┘
                               │
              ┌────────────────┼────────────────┐
              │                │                │
    ┌─────────▼─────────┐     │      ┌─────────▼─────────┐
    │   ObserverLens    │     │      │   ForbiddenSet    │
    │  (Transformation) │     │      │   (Constraints)   │
    └─────────┬─────────┘     │      └─────────┬─────────┘
              │               │                │
              │     ┌─────────▼─────────┐      │
              └────►│   Observation     │◄─────┘
                    │     (SDF)         │ validates
                    └─────────┬─────────┘
                              │ commit
                    ┌─────────▼─────────┐
                    │      Fossil       │
                    │  (Safe Output)    │
                    └─────────┬─────────┘
                              │ extract
                    ┌─────────▼─────────┐
                    │  MasqueradeGlyph  │
                    │  (Font Compat)    │
                    └───────────────────┘
```

## Core Entities

### 1. ASIR Document

The serialization format for MeaningField. YAML/JSON document with 1:1 correspondence to runtime graph.

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| asir_version | string | Yes | Format version (e.g., "0.1") |
| decision | Decision | Yes | Core decision structure |
| context | Context | Yes | Judgment context |
| options | Option[] | Yes | Future branches (min 2) |
| effects | Effects | Yes | Future impact scope |
| properties | Properties | No | Auxiliary attributes |

**Validation Rules**:
- `asir_version` must match supported versions
- Exactly one option must have `selected: true`
- All required fields must be present

---

### 2. Decision

The core of an ASIR document - what is being decided.

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| id | string | Yes | Unique identifier (e.g., "ADR-042") |
| intent | Intent | Yes | Purpose and strength |

#### Intent (sub-entity)

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| summary | string | Yes | Describes the overall decision shape |
| strength | float | Yes | 0.0-1.0, affects visual stability |

---

### 3. Context

The world state at decision time.

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| constraints | string[] | No | External limitations |
| assumptions | string[] | No | Underlying premises |
| uncertainty | float | Yes | 0.0-1.0, affects visual noise |

---

### 4. Option

A possible future branch.

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| id | string | Yes | Unique within document |
| label | string | Yes | Human-readable name |
| selected | bool | Yes | True for chosen option (exactly one) |
| confidence | float | No | 0.0-1.0, affects line thickness |
| rejection | Rejection | No | Required if not selected |

#### Rejection (sub-entity)

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| reason | string | Yes | Why rejected (creates arc defect) |
| confidence | float | Yes | 0.0-1.0, rejection strength |

---

### 5. Effects

Impact on the future.

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| horizon | enum | Yes | "short" / "mid" / "long" - affects radius |
| scope | string[] | No | Areas affected |
| reversibility | enum | Yes | "high" / "mid" / "low" - affects visual bleed |

---

### 6. Properties

Auxiliary attributes for quality and rendering hints.

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| risk | float | No | 0.0-1.0 |
| technical_debt | float | No | 0.0-1.0 |
| confidence | float | No | 0.0-1.0, overall confidence |

---

### 7. MeaningField

Runtime graph representation. Not directly serializable - use ASIR document.

| Field | Type | Description |
|-------|------|-------------|
| nodes | Table[string, Node] | Concept nodes |
| edges | Edge[] | Typed relationships |
| forbidden | ForbiddenSet | Constraint predicates |

#### Node

| Field | Type | Description |
|-------|------|-------------|
| id | string | Unique identifier |
| kind | NodeKind | concept / intent / option / effect |
| data | any | Node-specific data |
| properties | Table[string, Value] | Arbitrary properties |

#### Edge

| Field | Type | Description |
|-------|------|-------------|
| kind | EdgeKind | causal / temporal / conditional / containment |
| source | Node | Origin node |
| target | Node | Target node |
| weight | float | Relationship strength |
| metadata | Table[string, string] | Additional data |

---

### 8. ObserverState

Parameters defining the observer.

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| knowledge_level | float | Yes | 0.0-1.0, observer's understanding |
| emotional_state | EmotionalState | Yes | neutral / anxious / curious / etc. |
| intent | string | Yes | Purpose of observation |
| observer_type | ObserverType | Yes | human / ai |

#### EmotionalState (enum)
- `neutral`
- `anxious`
- `curious`
- `focused`
- `distracted`

#### ObserverType (enum)
- `human`
- `ai`

---

### 9. ObserverLens

Transformation function (not data, but documented here for completeness).

**Signature**: `(MeaningField, ObserverState, Time) -> Observation`

The lens applies dimensional projection, temporal distortion, and context-dependent rendering.

---

### 10. Observation

Result of applying lens to meaning field.

| Field | Type | Description |
|-------|------|-------------|
| sdf | SDFField | Signed Distance Field representation |
| timestamp | int64 | When observation was made |
| observer | ObserverState | State at observation time |
| committed | bool | Whether committed (internal) |

#### SDFField

| Field | Type | Description |
|-------|------|-------------|
| width | int | Field width in samples |
| height | int | Field height in samples |
| resolution | float | Units per sample |
| data | float[] | Signed distance values |

---

### 11. ForbiddenSet

Collection of constraint predicates.

| Field | Type | Description |
|-------|------|-------------|
| predicates | Predicate[] | List of constraints |

#### Predicate Types

- **NodePredicate**: Applies to individual nodes
- **EdgePredicate**: Applies to individual edges
- **GraphPredicate**: Applies to entire graph structure

Predicates are evaluated implicitly - violations are detected but not explained.

---

### 12. Fossil

Committed, safe output.

| Field | Type | Description |
|-------|------|-------------|
| snapshot | byte[] | Lossy compressed data |
| created_at | int64 | Commit timestamp |
| checksum | string | Integrity verification |

**Invariants**:
- Cannot be modified after creation
- Cannot reconstruct original Observation
- Safe to share/persist

---

### 13. MasqueradeGlyph

Traditional font-compatible output.

| Field | Type | Description |
|-------|------|-------------|
| id | string | Unique glyph identifier |
| unicode | int | Unicode PUA codepoint |
| paths | Path[] | SVG-compatible paths |
| advance_width | float | Horizontal spacing |

---

## State Transitions

### ASIR Document Lifecycle

```text
[New] --> [Draft] --> [Validated] --> [Loaded as MeaningField]
                          │
                          └── validation error --> [Invalid]
```

### Observation Lifecycle

```text
[Created] --> [Observed] --> [Approaching Forbidden] --> [Abort]
                  │
                  └── [Valid] --> [Commit] --> [Fossil]
                                      │
                                      └── [Destroyed]
```

---

## ASIR-to-Visual Mapping Table

| ASIR Element | Visual Property | Mapping |
|--------------|-----------------|---------|
| intent.strength | Circle stability | 0.0=unstable, 1.0=perfect circle |
| context.uncertainty | Noise | 0.0=clean, 1.0=heavy noise |
| option[selected] | Main ring | Primary visual element |
| option[rejected].confidence | Arc defect size | Higher = larger gap |
| effects.horizon | Radius | short=50, mid=100, long=200 |
| effects.reversibility | Visual bleed | low=heavy bleed, high=sharp edges |
| properties.confidence | Line weight | 0.0=thin, 1.0=thick |
