# Feature Specification: Arrival Semantic IR (ASIR)

**Feature Branch**: `001-arrival-semantic-ir`
**Created**: 2026-01-18
**Status**: Draft
**Input**: User description: "Arrival Semantic IR - Heptapod writing system recreation as unified design system"

## User Scenarios & Testing *(mandatory)*

### User Story 1 - ASIR Core Data Structure (Priority: P1)

Users MUST be able to define semantic meaning fields using ASIR (Arrival Semantic IR) data structures that capture decisions, intent, context, options, effects, and properties in a non-linear, time-independent format.

**Why this priority**: ASIR is the foundational data model upon which all other components depend. Without a well-defined semantic IR, no other feature can function.

**Independent Test**: Can define a complete ASIR document with decision, context, options, effects, and properties blocks, and serialize/deserialize it without loss.

**Acceptance Scenarios**:

1. **Given** an empty ASIR document, **When** I define a decision with id and intent (summary + strength), **Then** the system stores and validates the decision structure
2. **Given** an ASIR document with decision, **When** I add context (constraints, assumptions, uncertainty), **Then** the context is properly associated with the decision
3. **Given** an ASIR document, **When** I define multiple options with selection state and confidence, **Then** exactly one option can be marked as selected
4. **Given** an ASIR document, **When** I define effects (horizon, scope, reversibility), **Then** the temporal and impact scope is captured
5. **Given** a complete ASIR document, **When** I serialize to YAML/JSON, **Then** the document can be deserialized back to identical structure

---

### User Story 2 - Observer Lens (Font Core) (Priority: P2)

Users MUST be able to define Observer Lenses that transform Meaning Fields into Observations through dimensional projection, temporal distortion, and context-dependent rendering.

**Why this priority**: The Observer Lens is the actual "font" in Arrival terms - it determines how semantic meaning becomes perceivable. This is the core differentiator from traditional fonts.

**Independent Test**: Can create an Observer Lens, apply it to a Meaning Field, and receive an Observation that varies based on observer state and time parameter.

**Acceptance Scenarios**:

1. **Given** a Meaning Field and Observer Lens, **When** I observe with different observer states, **Then** I receive different Observations
2. **Given** an Observer Lens, **When** I observe the same field at different time values, **Then** the observation reflects non-linear temporal relationships
3. **Given** multiple Observer Lenses, **When** applied to the same Meaning Field, **Then** each produces distinct but related observations

---

### User Story 3 - Forbidden Set & Safety Constraints (Priority: P3)

Users MUST be able to define and enforce Forbidden Sets that prevent observations from reaching unsafe interpretations, with implicit boundary detection.

**Why this priority**: Safety is non-negotiable in Arrival design. The Forbidden Set ensures that no matter how meaning is observed, certain dangerous interpretations are prevented.

**Independent Test**: Can define forbidden regions and verify that observations approaching these regions trigger implicit warnings without explicit error messages.

**Acceptance Scenarios**:

1. **Given** a Forbidden Set definition, **When** an observation approaches the boundary, **Then** the system provides implicit feedback (not explicit errors)
2. **Given** multiple forbidden regions, **When** evaluating an observation, **Then** all regions are checked and the most relevant constraint applies
3. **Given** a Forbidden Set, **When** attempting to commit an observation within forbidden space, **Then** the commit is aborted without explanation

---

### User Story 4 - Irreversibility & Commit (Priority: P4)

Users MUST be able to commit observations as irreversible actions, with clear event horizons and no undo capability.

**Why this priority**: Irreversibility is fundamental to Arrival's safety model. Actions that cross the event horizon cannot be undone, mirroring real-world consequences.

**Independent Test**: Can commit an observation, verify it becomes a Fossil, and confirm that no mechanism exists to reverse or modify the committed state.

**Acceptance Scenarios**:

1. **Given** a valid observation outside forbidden space, **When** I commit, **Then** the observation becomes a Fossil and the original is destroyed
2. **Given** a committed Fossil, **When** I attempt to modify it, **Then** the system provides no modification capability
3. **Given** an observation, **When** approaching an irreversible point, **Then** the system provides implicit awareness of the upcoming boundary

---

### User Story 5 - Fossil Extraction & Safe Output (Priority: P5)

Users MUST be able to extract Fossils (safe, printable snapshots) from committed observations that can be shared without carrying dangerous semantic payload.

**Why this priority**: For practical use, some form of output must be possible. Fossils are the safe projection of Arrival meaning into shareable artifacts.

**Independent Test**: Can extract a Fossil from a committed observation and verify it contains no reversible semantic information.

**Acceptance Scenarios**:

1. **Given** a committed observation, **When** I extract a Fossil, **Then** the result is a compressed, flattened representation
2. **Given** a Fossil, **When** I attempt to reconstruct the original Meaning Field, **Then** the reconstruction fails (information is lossy)
3. **Given** a Fossil, **When** I export to visual format (SVG/PNG), **Then** the output is valid but semantically inert

---

### User Story 6 - Masquerade Compatibility Layer (Priority: P6)

Users MUST be able to generate traditional font-like outputs (glyphs, Unicode mappings) from Fossils for integration with existing systems.

**Why this priority**: For adoption, Arrival must coexist with existing font infrastructure. The masquerade layer provides this bridge.

**Independent Test**: Can generate a font file from Fossils that loads in standard OS/Web environments but carries no reconstructable semantic meaning.

**Acceptance Scenarios**:

1. **Given** a collection of Fossils, **When** I generate masquerade glyphs, **Then** valid SVG/Bezier shapes are produced
2. **Given** masquerade glyphs, **When** I map to Unicode PUA, **Then** a usable font file is generated
3. **Given** a masquerade font, **When** used in standard applications, **Then** it renders but conveys no Arrival semantics

---

### User Story 7 - ASIR to Visual Mapping (Priority: P7)

Users MUST be able to transform ASIR elements into visual properties following the defined mapping rules (intent.strength to circle stability, uncertainty to noise, etc.).

**Why this priority**: This bridges the semantic representation to perceivable output, enabling the core Arrival experience.

**Independent Test**: Can take an ASIR document and produce a visual representation that reflects all semantic properties according to the mapping table.

**Acceptance Scenarios**:

1. **Given** an ASIR with intent.strength=0.8, **When** visualized, **Then** the circle shows high stability
2. **Given** an ASIR with high uncertainty, **When** visualized, **Then** visual noise is present
3. **Given** an ASIR with rejected options, **When** visualized, **Then** corresponding arc defects appear
4. **Given** an ASIR with horizon=long, **When** visualized, **Then** radius is larger
5. **Given** an ASIR with reversibility=low, **When** visualized, **Then** visual bleeding/overlap is present

---

### Edge Cases

- What happens when all options are rejected? System MUST allow this state with visual representation of complete uncertainty
- How does the system handle empty Meaning Fields? System MUST render a minimal but valid observation
- What happens when Forbidden Set covers entire observation space? Commit becomes impossible; system indicates deadlock implicitly
- How does the system handle observer state that is undefined? Default observer parameters are applied
- What happens when ASIR version mismatches? System MUST provide migration or explicit incompatibility signal

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: System MUST support ASIR v0.1 data structure with decision, context, options, effects, and properties blocks
- **FR-002**: System MUST implement Observer Lens as a pure function: (MeaningField, ObserverState, Time) -> Observation
- **FR-003**: System MUST support Forbidden Set definition as implicit constraints on Meaning Field latent space
- **FR-004**: System MUST enforce irreversibility: committed observations become Fossils with no reversal mechanism
- **FR-005**: System MUST support Fossil extraction with lossy compression that prevents semantic reconstruction
- **FR-006**: System MUST generate masquerade glyphs compatible with Unicode PUA and standard font formats
- **FR-007**: System MUST implement ASIR-to-visual mapping according to the defined correspondence table
- **FR-008**: System MUST be implemented in Nim programming language
- **FR-009**: System MUST support YAML and JSON serialization for ASIR documents
- **FR-010**: System MUST maintain modular architecture with clear library boundaries (YAGNI principle)
- **FR-011**: System MUST support versioned releases following v0.0.x semantic versioning
- **FR-012**: System MUST produce ADR (Architecture Decision Records) for significant design choices
- **FR-013**: System MUST support non-linear time representation where future affects present
- **FR-014**: MeaningField MUST be represented as a graph with typed edges (causal, temporal, conditional, containment) enabling relationship-first semantic modeling
- **FR-015**: ForbiddenSet MUST be specified as declarative constraint predicates evaluated against graph structure and node/edge properties
- **FR-016**: Observations MUST be represented as SDF (Signed Distance Field) enabling resolution-independent, continuous visual output

### Key Entities *(include if feature involves data)*

- **MeaningField**: Graph-based semantic space with nodes (concepts) and typed edges (causal, temporal, conditional, containment relationships); contains implicit forbidden regions; not directly observable
- **ObserverState**: Parameters defining the observer: knowledge_level (0.0-1.0), emotional_state (enum), intent (purpose of observation), observer_type (human/AI)
- **ObserverLens**: The transformation function that projects MeaningField into Observation; this IS the "font"
- **Observation**: The result of applying ObserverLens to MeaningField; represented as SDF (Signed Distance Field); context-dependent, non-reproducible
- **ForbiddenSet**: Declarative constraint predicates defining unsafe observation regions; evaluated against graph structure and properties; never explicitly visible to observers
- **IrreversiblePoint**: Event horizon beyond which observations cannot be modified or undone
- **Fossil**: Committed, safe, lossy snapshot of an observation; printable and shareable
- **MasqueradeGlyph**: Traditional font-compatible output generated from Fossils; semantically inert
- **ASIR**: The serialization format for MeaningField; YAML/JSON document containing decision, context, options, effects, properties with 1:1 correspondence to runtime MeaningField graph

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Users can create and validate ASIR documents with 100% structural completeness
- **SC-002**: Observer Lens produces different observations for different observer states 100% of the time
- **SC-003**: Forbidden Set violations are detected with 100% accuracy before commit
- **SC-004**: Committed Fossils are irreversible with no mechanism for modification
- **SC-005**: Fossil extraction produces outputs that cannot reconstruct original Meaning Field
- **SC-006**: Masquerade fonts load successfully in standard OS/Web font environments
- **SC-007**: ASIR-to-visual mapping produces consistent visual properties for identical semantic inputs
- **SC-008**: System maintains sub-100ms latency for observation generation
- **SC-009**: All significant design decisions are documented in ADR format
- **SC-010**: Release artifacts are tagged and published to GitHub with proper v0.0.x versioning

## Clarifications

### Session 2026-01-18

- Q: What is the MeaningField latent space representation? → A: Graph-based (nodes with typed edges representing relationships - causal, temporal, conditional, containment)
- Q: What parameters compose ObserverState? → A: Full Arrival model (knowledge_level, emotional_state, intent, observer_type: human/AI)
- Q: How are Forbidden Set constraints specified? → A: Declarative constraint predicates (rules evaluated against graph structure and properties)
- Q: What is the primary visual output format for Observations? → A: SDF (Signed Distance Field) - implicit continuous representation
- Q: What is the relationship between ASIR and MeaningField? → A: ASIR is the serialization format for MeaningField (1:1 correspondence)

## Assumptions

- Users have basic understanding of semantic representation concepts
- Nim toolchain (nimble, nim compiler) is available in the development environment
- Git and jj are available for version control operations
- GitHub is accessible for release publishing
- Users accept that Arrival semantics intentionally differ from traditional font concepts
- The system will use SDF for visual output; Latent Diffusion is future enhancement for neural rendering
- Visual output is 2D initially; 3D/VR extensions are future scope
