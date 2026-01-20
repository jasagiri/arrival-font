# arrival-font Development Guidelines

Auto-generated from feature plans. Last updated: 2026-01-18

## Active Technologies

- **Language**: Nim 2.0.x
- **Dependencies**: yaml (nim-lang/yaml), json (stdlib)
- **Testing**: testament

## Project Structure

```text
src/
├── asir/           # Core ASIR document & graph
│   ├── core/       # Graph, nodes, edges
│   ├── document/   # ASIR document types
│   └── serialization/  # YAML/JSON
├── observer/       # Observer lens & state
├── safety/         # Forbidden set & commit
├── visual/         # SDF rendering
│   └── sdf/        # SDF primitives & operations
├── fossil/         # Fossil extraction & export
├── masquerade/     # Font compatibility layer
└── cli/            # CLI entry point

tests/
├── unit/           # Unit tests
├── integration/    # Integration tests
└── contract/       # Serialization contract tests

docs/
├── adr/            # Architecture Decision Records
└── api/            # Auto-generated API docs
```

## Commands

```bash
# Install dependencies
nimble install

# Build library
nimble build

# Run tests
nimble test

# Build CLI
nimble cli

# Generate docs
nimble docs
```

## Code Style

- Follow Nim style guide (NEP-1)
- Use camelCase for procs and variables
- Use PascalCase for types
- Document public APIs with doc comments (`##`)
- Prefer `result` over explicit return

## Key Concepts

- **MeaningField**: Graph-based semantic space (runtime)
- **ASIR**: Serialization format (YAML/JSON)
- **ObserverLens**: Transformation function (the "font")
- **Observation**: SDF-based visual output
- **ForbiddenSet**: Safety constraints (declarative predicates)
- **Fossil**: Irreversible, safe output

## Feature Branch

Current: `001-arrival-semantic-ir`

<!-- MANUAL ADDITIONS START -->
<!-- MANUAL ADDITIONS END -->
