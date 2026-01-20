# Tasks: Arrival Semantic IR (ASIR)

**Branch**: `001-arrival-semantic-ir` | **Generated**: 2026-01-18
**Spec**: [spec.md](./spec.md) | **Plan**: [plan.md](./plan.md)

## Task Legend

- `[ ]` - Not started
- `[~]` - In progress
- `[x]` - Completed
- `[!]` - Blocked
- Priority: P1 (Critical) → P7 (Low)
- Story reference: US1-US7

---

## Phase 1: Setup

Project initialization and foundational configuration.

- [x] [T001] [P1] Initialize Nim project with nimble `arrival_font.nimble`
- [x] [T002] [P1] Configure project structure per plan.md `src/`, `tests/`, `docs/`
- [x] [T003] [P1] Add yaml dependency (nim-lang/yaml) `arrival_font.nimble`
- [x] [T004] [P1] Create ADR directory and template `docs/adr/`
- [x] [T005] [P1] Configure testament test runner `tests/`
- [x] [T006] [P1] Create initial CLAUDE.md agent context `CLAUDE.md`

---

## Phase 2: Foundational (Blocking Prerequisites)

Core infrastructure required by multiple user stories.

### Graph Library (Required by: US1, US2, US3, US7)

- [x] [T010] [P1] Implement Node base type with id and kind `src/asir/core/nodes.nim`
- [x] [T011] [P1] Implement EdgeKind enum (causal, temporal, conditional, containment) `src/asir/core/edges.nim`
- [x] [T012] [P1] Implement Edge type with source, target, weight, metadata `src/asir/core/edges.nim`
- [x] [T013] [P1] Implement Graph container with nodes table and edges seq `src/asir/core/graph.nim`
- [x] [T014] [P1] Implement graph traversal (getNode, getEdges by kind) `src/asir/core/graph.nim`
- [x] [T015] [P1] Implement cycle detection for EdgeKind `src/asir/core/graph.nim`
- [x] [T016] [P1] Write unit tests for graph operations `tests/unit/test_graph.nim`
- [x] [T017] [P1] Create ADR-001: Graph Structure Decision `docs/adr/ADR-001-graph-structure.md`

### SDF Library (Required by: US2, US5, US7)

- [x] [T020] [P2] Implement Vec2 type for 2D coordinates `src/visual/sdf/field.nim`
- [x] [T021] [P2] Implement SDFField type (width, height, resolution, data) `src/visual/sdf/field.nim`
- [x] [T022] [P2] Implement SDF primitives (circle, ring, arc, line) `src/visual/sdf/primitives.nim`
- [x] [T023] [P2] Implement SDF operations (union, intersection, smooth) `src/visual/sdf/operations.nim`
- [x] [T024] [P2] Implement SDF noise generation for uncertainty `src/visual/sdf/operations.nim`
- [x] [T025] [P2] Write unit tests for SDF operations `tests/unit/test_sdf.nim`
- [x] [T026] [P2] Create ADR-002: SDF Implementation Decision `docs/adr/ADR-002-sdf-implementation.md`

---

## Phase 3: User Story 1 - ASIR Core Data Structure [P1]

**Dependency**: Phase 2 Graph Library

### ASIR Document Types

- [x] [T100] [P1] [US1] Implement Intent type (summary, strength) `src/asir/document/decision.nim`
- [x] [T101] [P1] [US1] Implement Decision type (id, intent) `src/asir/document/decision.nim`
- [x] [T102] [P1] [US1] Implement Context type (constraints, assumptions, uncertainty) `src/asir/document/context.nim`
- [x] [T103] [P1] [US1] Implement Rejection type (reason, confidence) `src/asir/document/options.nim`
- [x] [T104] [P1] [US1] Implement Option type (id, label, selected, confidence, rejection) `src/asir/document/options.nim`
- [x] [T105] [P1] [US1] Implement Horizon and Reversibility enums `src/asir/document/effects.nim`
- [x] [T106] [P1] [US1] Implement Effects type (horizon, scope, reversibility) `src/asir/document/effects.nim`
- [x] [T107] [P1] [US1] Implement Properties type (risk, technicalDebt, confidence) `src/asir/document/properties.nim`
- [x] [T108] [P1] [US1] Implement ASIRVersion enum `src/asir/document/asir.nim`
- [x] [T109] [P1] [US1] Implement ASIRDocument aggregate type `src/asir/document/asir.nim`

### ASIR Validation

- [x] [T110] [P1] [US1] Implement validate proc (returns bool, no error messages) `src/asir/document/asir.nim`
- [x] [T111] [P1] [US1] Validate: exactly one option selected `src/asir/document/asir.nim`
- [x] [T112] [P1] [US1] Validate: rejected options should have rejection reason `src/asir/document/asir.nim`
- [x] [T113] [P1] [US1] Validate: unique option IDs `src/asir/document/asir.nim`
- [x] [T114] [P1] [US1] Validate: all required fields present `src/asir/document/asir.nim`

### ASIR Serialization

- [x] [T120] [P1] [US1] Implement YAML serialization with nim-lang/yaml `src/asir/serialization/yaml.nim`
- [x] [T121] [P1] [US1] Implement loadYaml proc `src/asir/serialization/yaml.nim`
- [x] [T122] [P1] [US1] Implement saveYaml proc `src/asir/serialization/yaml.nim`
- [x] [T123] [P1] [US1] Implement JSON serialization with stdlib `src/asir/serialization/json.nim`
- [x] [T124] [P1] [US1] Implement loadJson proc `src/asir/serialization/json.nim`
- [x] [T125] [P1] [US1] Implement saveJson proc `src/asir/serialization/json.nim`
- [x] [T126] [P1] [US1] Write contract tests for round-trip serialization `tests/contract/test_serialization.nim`

### ASIR to MeaningField Conversion

- [x] [T130] [P1] [US1] Implement toMeaningField proc (ASIR → Graph) `src/asir/document/asir.nim`
- [x] [T131] [P1] [US1] Implement toASIRDocument proc (Graph → ASIR) `src/asir/document/asir.nim`
- [x] [T132] [P1] [US1] Write unit tests for ASIR document operations `tests/unit/test_asir.nim`

### Module Exports

- [x] [T140] [P1] [US1] Create main asir module with public exports `src/asir/asir.nim`

---

## Phase 4: User Story 2 - Observer Lens [P2]

**Dependency**: Phase 3 (ASIR Core), Phase 2 (SDF Library)

### Observer State

- [x] [T200] [P2] [US2] Implement EmotionalState enum (neutral, anxious, curious, focused, distracted) `src/observer/state.nim`
- [x] [T201] [P2] [US2] Implement ObserverType enum (human, ai) `src/observer/state.nim`
- [x] [T202] [P2] [US2] Implement ObserverState type (knowledgeLevel, emotionalState, intent, observerType) `src/observer/state.nim`
- [x] [T203] [P2] [US2] Implement defaultObserverState proc `src/observer/state.nim`

### Time Representation

- [x] [T210] [P2] [US2] Implement Time distinct type (non-linear) `src/observer/observation.nim`
- [x] [T211] [P2] [US2] Implement time operators (non-commutative if needed) `src/observer/observation.nim`

### Observer Lens

- [x] [T220] [P2] [US2] Implement ObserverLens opaque type `src/observer/lens.nim`
- [x] [T221] [P2] [US2] Implement newObserverLens proc (default parameters) `src/observer/lens.nim`
- [x] [T222] [P2] [US2] Implement newObserverLens proc (Table parameters) `src/observer/lens.nim`
- [x] [T223] [P2] [US2] Implement dimensional projection logic `src/observer/lens.nim`
- [x] [T224] [P2] [US2] Implement temporal distortion logic `src/observer/lens.nim`

### Observation

- [x] [T230] [P2] [US2] Implement Observation type with private fields `src/observer/observation.nim`
- [x] [T231] [P2] [US2] Implement observe proc (lens, field, state, time → Observation) `src/observer/lens.nim`
- [x] [T232] [P2] [US2] Implement getSDF proc (Observation → SDFField) `src/observer/observation.nim`
- [x] [T233] [P2] [US2] Implement isValid proc (check against forbidden set) `src/observer/observation.nim`
- [x] [T234] [P2] [US2] Write unit tests for observer operations `tests/unit/test_observer.nim`

---

## Phase 5: User Story 3 - Forbidden Set & Safety [P3]

**Dependency**: Phase 4 (Observer)

### Predicate System

- [x] [T300] [P3] [US3] Implement Predicate base type (opaque) `src/safety/forbidden.nim`
- [x] [T301] [P3] [US3] Implement NodePredicate type with check proc `src/safety/constraints.nim`
- [x] [T302] [P3] [US3] Implement EdgePredicate type with check proc `src/safety/constraints.nim`
- [x] [T303] [P3] [US3] Implement GraphPredicate type with check proc `src/safety/constraints.nim`

### Built-in Predicates

- [x] [T310] [P3] [US3] Implement noCausalLoops predicate `src/safety/constraints.nim`
- [x] [T311] [P3] [US3] Implement noOverconfidentUncertainty predicate `src/safety/constraints.nim`

### Forbidden Set

- [x] [T320] [P3] [US3] Implement ForbiddenSet type `src/safety/forbidden.nim`
- [x] [T321] [P3] [US3] Implement newForbiddenSet proc `src/safety/forbidden.nim`
- [x] [T322] [P3] [US3] Implement addPredicate proc `src/safety/forbidden.nim`
- [x] [T323] [P3] [US3] Implement violates proc (returns bool, no explanation) `src/safety/forbidden.nim`
- [x] [T324] [P3] [US3] Implement approachingBoundary proc (returns 0.0-1.0) `src/safety/forbidden.nim`
- [x] [T325] [P3] [US3] Write unit tests for safety constraints `tests/unit/test_safety.nim`

---

## Phase 6: User Story 4 - Irreversibility & Commit [P4]

**Dependency**: Phase 5 (Forbidden Set)

### Fossil Type

- [x] [T400] [P4] [US4] Implement Fossil type (snapshot, createdAt, checksum) `src/safety/commit.nim`
- [x] [T401] [P4] [US4] Implement Fossil isValid proc (integrity check) `src/safety/commit.nim`

### Commit Logic

- [x] [T410] [P4] [US4] Implement commit proc with sink Observation `src/safety/commit.nim`
- [x] [T411] [P4] [US4] Enforce observation consumption (cannot reuse after commit) `src/safety/commit.nim`
- [x] [T412] [P4] [US4] Implement forbidden set check before commit `src/safety/commit.nim`
- [x] [T413] [P4] [US4] Raise CommitError if in forbidden space `src/safety/commit.nim`
- [x] [T414] [P4] [US4] Create ADR-003: Irreversibility Implementation `docs/adr/ADR-003-irreversibility.md`

---

## Phase 7: User Story 5 - Fossil Extraction [P5]

**Dependency**: Phase 6 (Commit)

### Compression

- [x] [T500] [P5] [US5] Implement compress proc (lossy, irreversible) `src/fossil/compression.nim`
- [x] [T501] [P5] [US5] Ensure original cannot be reconstructed `src/fossil/compression.nim`

### Extraction

- [x] [T510] [P5] [US5] Implement Fossil extraction from committed observation `src/fossil/extraction.nim`
- [x] [T511] [P5] [US5] Implement extractSVG proc `src/fossil/exporter.nim`
- [x] [T512] [P5] [US5] Implement extractPNG proc `src/fossil/exporter.nim`
- [x] [T513] [P5] [US5] Write integration tests for fossil extraction `tests/integration/test_fossil_extraction.nim`

---

## Phase 8: User Story 6 - Masquerade Compatibility [P6]

**Dependency**: Phase 7 (Fossil Extraction)

### Glyph Generation

- [x] [T600] [P6] [US6] Implement MasqueradeGlyph type (id, unicode, paths, advanceWidth) `src/masquerade/glyph.nim`
- [x] [T601] [P6] [US6] Implement toGlyph proc (Fossil → MasqueradeGlyph) `src/masquerade/glyph.nim`
- [x] [T602] [P6] [US6] Generate SVG-compatible path data `src/masquerade/glyph.nim`

### Unicode Mapping

- [x] [T610] [P6] [US6] Implement Unicode PUA assignment (0xE000-0xF8FF) `src/masquerade/unicode.nim`
- [x] [T611] [P6] [US6] Ensure unique codepoint per glyph `src/masquerade/unicode.nim`

### Font Generation

- [x] [T620] [P6] [US6] Implement MasqueradeFont type `src/masquerade/font.nim`
- [x] [T621] [P6] [US6] Implement generateFont proc `src/masquerade/font.nim`
- [x] [T622] [P6] [US6] Implement exportTTF proc `src/masquerade/font.nim`
- [x] [T623] [P6] [US6] Implement exportOTF proc `src/masquerade/font.nim`

---

## Phase 9: User Story 7 - ASIR to Visual Mapping [P7]

**Dependency**: Phase 2 (SDF Library), Phase 3 (ASIR Core)

### Visual Mapping Rules

- [x] [T700] [P7] [US7] Implement VisualMapping type `src/visual/mapping.nim`
- [x] [T701] [P7] [US7] Map intent.strength → circle stability (0.0=unstable, 1.0=perfect) `src/visual/mapping.nim`
- [x] [T702] [P7] [US7] Map uncertainty → visual noise (0.0=clean, 1.0=heavy) `src/visual/mapping.nim`
- [x] [T703] [P7] [US7] Map horizon → radius (short=50, mid=100, long=200) `src/visual/mapping.nim`
- [x] [T704] [P7] [US7] Map reversibility → bleed (high=0.0, mid=0.3, low=0.7) `src/visual/mapping.nim`
- [x] [T705] [P7] [US7] Map rejected options → arc defects `src/visual/mapping.nim`

### Rendering

- [x] [T710] [P7] [US7] Implement mapToVisual proc (ASIRDocument → VisualMapping) `src/visual/mapping.nim`
- [x] [T711] [P7] [US7] Implement applyMapping proc (VisualMapping, SDFField → SDFField) `src/visual/mapping.nim`
- [x] [T712] [P7] [US7] Implement render proc (full pipeline) `src/visual/render.nim`

---

## Phase 10: CLI & Integration

**Dependency**: All previous phases

### CLI Commands

- [x] [T800] [P7] Implement CLI argument parsing `src/cli/main.nim`
- [x] [T801] [P7] Implement `asir validate` command `src/cli/main.nim`
- [x] [T802] [P7] Implement `asir render` command `src/cli/main.nim`
- [x] [T803] [P7] Implement `asir convert` command (YAML ↔ JSON) `src/cli/main.nim`
- [x] [T804] [P7] Implement `asir font` command (generate font from ASIRs) `src/cli/main.nim`

### Integration Tests

- [x] [T810] [P7] Write end-to-end observation flow test `tests/integration/test_fossil_extraction.nim`
- [x] [T811] [P7] Write full pipeline test (ASIR → Fossil → Font) `tests/integration/test_fossil_extraction.nim`

---

## Phase 11: Polish & Cross-Cutting

### Documentation

- [x] [T900] [P7] Generate API documentation `docs/adr/` (ADRs serve as documentation)
- [x] [T901] [P7] Create usage examples in quickstart.md `specs/001-arrival-semantic-ir/quickstart.md`
- [x] [T902] [P7] Review and finalize all ADRs `docs/adr/`

### Quality

- [x] [T910] [P7] Run full test suite and fix failures `tests/`
- [x] [T911] [P7] Verify sub-100ms performance target (SC-008) `tests/integration/test_performance.nim` (~12ms avg)
- [x] [T912] [P7] Code review and cleanup `src/`

### Release

- [x] [T920] [P7] Tag v0.0.1 release `git tag v0.0.1`
- [x] [T921] [P7] Publish release to GitHub `gh release create v0.0.1` → https://github.com/jasagiri/arrival-font/releases/tag/v0.0.1
- [x] [T922] [P7] Verify nimble package installation `nimble install` ✓

---

## Summary

| Phase | Tasks | Priority Range | Primary Dependency |
|-------|-------|----------------|-------------------|
| 1. Setup | 6 | P1 | None |
| 2. Foundational | 17 | P1-P2 | None |
| 3. US1 ASIR Core | 23 | P1 | Phase 2 Graph |
| 4. US2 Observer | 18 | P2 | Phase 3, Phase 2 SDF |
| 5. US3 Forbidden Set | 14 | P3 | Phase 4 |
| 6. US4 Commit | 5 | P4 | Phase 5 |
| 7. US5 Fossil | 4 | P5 | Phase 6 |
| 8. US6 Masquerade | 8 | P6 | Phase 7 |
| 9. US7 Visual Mapping | 8 | P7 | Phase 2, Phase 3 |
| 10. CLI & Integration | 7 | P7 | All |
| 11. Polish | 9 | P7 | All |

**Total Tasks**: 119
**Critical Path**: Setup → Graph → ASIR Core → Observer → Forbidden Set → Commit → Fossil → Masquerade
