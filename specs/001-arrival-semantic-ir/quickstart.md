# Quickstart: Arrival Semantic IR (ASIR)

## Prerequisites

- Nim 2.0.x or later
- nimble (Nim package manager)

## Installation

```bash
# Clone the repository
git clone https://github.com/your-org/arrival-font.git
cd arrival-font

# Install dependencies
nimble install

# Build the library
nimble build
```

## Basic Usage

### 1. Create an ASIR Document

```yaml
# my-decision.asir.yaml
asir_version: "0.1"

decision:
  id: "ADR-001"
  intent:
    summary: "Choose implementation language for semantic IR"
    strength: 0.85

context:
  constraints:
    - "no_cuda"
    - "pure_implementation"
  assumptions:
    - "Cross-platform deployment"
    - "Long-term maintenance"
  uncertainty: 0.3

options:
  - id: A
    label: "Rust"
    selected: false
    confidence: 0.7
    rejection:
      reason: "Steeper learning curve for contributors"
      confidence: 0.6

  - id: B
    label: "Nim"
    selected: true
    confidence: 0.8

  - id: C
    label: "Python"
    selected: false
    confidence: 0.5
    rejection:
      reason: "Performance constraints for SDF rendering"
      confidence: 0.9

effects:
  horizon: long
  scope:
    - "runtime"
    - "tooling"
    - "documentation"
  reversibility: low

properties:
  risk: 0.3
  technical_debt: 0.2
  confidence: 0.75
```

### 2. Load and Validate

```nim
import asir

# Load from YAML
let doc = loadYaml("my-decision.asir.yaml")

# Validate (returns bool, no error messages per Arrival philosophy)
if not doc.validate():
  echo "Document validation failed"
  quit(1)

echo "Decision: ", doc.decision.id
echo "Intent: ", doc.decision.intent.summary
```

### 3. Convert to MeaningField

```nim
import asir, observer

# Convert to runtime graph
let field = doc.toMeaningField()

# Create default observer
let observer = defaultObserverState()
let lens = newObserverLens()

# Observe at time t=0
let obs = lens.observe(field, observer, Time(0.0))

# Check validity (against forbidden set)
if obs.isValid():
  echo "Observation is valid"
```

### 4. Commit and Extract Fossil

```nim
import asir, observer, fossil

# Commit observation (irreversible!)
let fossil = commit(obs)  # obs is consumed here

# Extract visual outputs
let svg = fossil.extractSVG()
writeFile("output.svg", svg)

# Or export as PNG
let png = fossil.extractPNG(512, 512)
writeFile("output.png", png)
```

### 5. Generate Masquerade Font

```nim
import asir, masquerade

# Create glyphs from fossils
var glyphs: seq[MasqueradeGlyph]
for i, f in fossils:
  glyphs.add(f.toGlyph(0xE000 + i))  # Unicode PUA

# Generate font
let font = generateFont(glyphs, "ArrivalSemantic")
font.exportTTF("ArrivalSemantic.ttf")
```

## CLI Usage

```bash
# Validate an ASIR document
asir validate my-decision.asir.yaml

# Generate visual output
asir render my-decision.asir.yaml -o output.svg

# Convert between formats
asir convert my-decision.asir.yaml -f json -o my-decision.asir.json

# Generate font from multiple ASIR documents
asir font *.asir.yaml -o ArrivalSemantic.ttf
```

## Visual Mapping Reference

| ASIR Property | Visual Effect |
|---------------|---------------|
| intent.strength=0.8 | Stable, near-perfect circle |
| intent.strength=0.2 | Wobbly, unstable circle |
| uncertainty=0.9 | Heavy visual noise |
| uncertainty=0.1 | Clean, sharp lines |
| horizon=long | Large radius |
| horizon=short | Small radius |
| reversibility=low | Blurred, bleeding edges |
| rejected option | Arc defect/gap in circle |

## Next Steps

- Read the [Data Model](./data-model.md) for entity details
- See [API Contract](./contracts/api.nim) for full API surface
- Check [Research](./research.md) for implementation decisions
