# Implementation Plan: Arrival Semantic IR (ASIR)

**Branch**: `001-arrival-semantic-ir` | **Date**: 2026-01-18 | **Spec**: [spec.md](./spec.md)
**Input**: Feature specification from `/specs/001-arrival-semantic-ir/spec.md`

## Summary

Implement the Arrival Semantic IR (ASIR) - a graph-based semantic representation system inspired by the heptapod writing system from the film "Arrival". The system enables non-linear, time-independent meaning representation with safety constraints (Forbidden Sets), irreversible commits, and visual output via SDF (Signed Distance Fields). Core components include MeaningField (runtime graph), Observer Lens (transformation function), and Fossil extraction (safe output layer).

## Technical Context

**Language/Version**: Nim (latest stable, currently 2.0.x)
**Primary Dependencies**:
- `yaml` (nim-lang/yaml) for YAML serialization
- `json` (stdlib) for JSON serialization
- Custom graph library (to be implemented)
- SDF rendering library (to be implemented)

**Storage**: File-based (YAML/JSON documents)
**Testing**: `testament` (Nim's built-in test runner) + custom property-based tests
**Target Platform**: Cross-platform library (Linux, macOS, Windows); CLI tool for interaction
**Project Type**: Single library project with modular packages
**Performance Goals**: Sub-100ms observation generation (SC-008)
**Constraints**: No external neural/ML dependencies in v0.0.x; pure Nim implementation
**Scale/Scope**: Library for semantic IR manipulation; initial scope is core data structures and basic visualization

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principle | Status | Notes |
|-----------|--------|-------|
| I. Consistency First | ✅ PASS | ASIR defines consistent token naming, visual mapping rules documented |
| II. Accessibility | ⚠️ PARTIAL | Traditional a11y (screen readers) N/A for semantic glyphs; keyboard navigation for CLI tools required |
| III. Performance | ✅ PASS | Sub-100ms target defined in SC-008; SDF enables efficient rendering |
| IV. Documentation | ✅ PASS | ADR requirement (FR-012), API docs will be auto-generated |
| V. Versioning & Compatibility | ✅ PASS | v0.0.x versioning (FR-011), ASIR version in documents |
| VI. Cross-Platform Support | ⚠️ DEFERRED | Initial focus on library; platform-specific exports (Swift/Kotlin) in future |
| VII. Quality & Modularity | ✅ PASS | YAGNI principle (FR-010), modular library boundaries |

**Gate Result**: PASS with justified deferrals

## Project Structure

### Documentation (this feature)

```text
specs/001-arrival-semantic-ir/
├── plan.md              # This file
├── research.md          # Phase 0 output
├── data-model.md        # Phase 1 output
├── quickstart.md        # Phase 1 output
├── contracts/           # Phase 1 output (API contracts)
└── tasks.md             # Phase 2 output (/speckit.tasks)
```

### Source Code (repository root)

```text
src/
├── asir/
│   ├── core/
│   │   ├── graph.nim           # MeaningField graph structure
│   │   ├── nodes.nim           # Node types (concepts)
│   │   └── edges.nim           # Edge types (causal, temporal, conditional, containment)
│   ├── document/
│   │   ├── asir.nim            # ASIR document structure
│   │   ├── decision.nim        # Decision block
│   │   ├── context.nim         # Context block
│   │   ├── options.nim         # Options block
│   │   ├── effects.nim         # Effects block
│   │   └── properties.nim      # Properties block
│   ├── serialization/
│   │   ├── yaml.nim            # YAML serialization
│   │   └── json.nim            # JSON serialization
│   └── asir.nim                # Main module exports
├── observer/
│   ├── state.nim               # ObserverState definition
│   ├── lens.nim                # ObserverLens transformation
│   └── observation.nim         # Observation result
├── safety/
│   ├── forbidden.nim           # ForbiddenSet predicates
│   ├── constraints.nim         # Constraint evaluation
│   └── commit.nim              # Irreversible commit logic
├── visual/
│   ├── sdf/
│   │   ├── field.nim           # SDF field representation
│   │   ├── primitives.nim      # SDF primitive shapes
│   │   └── operations.nim      # SDF boolean operations
│   ├── mapping.nim             # ASIR-to-visual mapping rules
│   └── render.nim              # SDF rendering
├── fossil/
│   ├── extraction.nim          # Fossil extraction
│   ├── compression.nim         # Lossy compression
│   └── export.nim              # SVG/PNG export
├── masquerade/
│   ├── glyph.nim               # Glyph generation
│   ├── unicode.nim             # Unicode PUA mapping
│   └── font.nim                # Font file generation
└── cli/
    └── main.nim                # CLI entry point

tests/
├── unit/
│   ├── test_graph.nim
│   ├── test_asir.nim
│   ├── test_observer.nim
│   ├── test_safety.nim
│   └── test_sdf.nim
├── integration/
│   ├── test_observation_flow.nim
│   └── test_fossil_extraction.nim
└── contract/
    └── test_serialization.nim

docs/
├── adr/                        # Architecture Decision Records
└── api/                        # Auto-generated API docs
```

**Structure Decision**: Single library project with modular packages following Nim conventions. Each major component (asir, observer, safety, visual, fossil, masquerade) is a separate package for independent testing and potential future extraction.

## Complexity Tracking

| Violation | Why Needed | Simpler Alternative Rejected Because |
|-----------|------------|-------------------------------------|
| Custom graph library | Typed edges with semantic relationships required | Generic graph libs don't support typed edges with Arrival semantics |
| SDF implementation | Resolution-independent continuous output | Raster output loses mathematical properties needed for Arrival |
