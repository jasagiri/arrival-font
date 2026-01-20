# ADR-002: SDF Implementation Decision

**Date**: 2026-01-18
**Status**: Accepted
**Deciders**: Arrival Font Team

## Context

Arrival Semantic IR requires visual output that:

1. Is **resolution-independent** (scales to any size without loss)
2. Supports **continuous fields** (aligned with Arrival's meaning field concept)
3. Enables **smooth blending** between shapes
4. Allows **procedural noise** for uncertainty visualization
5. Can be rendered to multiple output formats (SVG, PNG)

## Decision

Implement a **pure Nim 2D Signed Distance Field (SDF) library** with:

```nim
type
  SDFFunc* = proc(p: Vec2): float

  SDFField* = ref object
    width*, height*: int
    resolution*: float
    data*: seq[float]
```

Key components:

### Primitives
- `sdfCircle`: Base shape for Arrival rings
- `sdfRing`: Hollow circle for main glyph structure
- `sdfArc`: Partial ring for arc defects
- `sdfLine`: Connecting elements

### Operations
- `sdfUnion/Intersection/Difference`: Boolean combinations
- `sdfSmoothUnion`: Organic blending for Arrival aesthetics
- `sdfNoise`: Uncertainty visualization (maps to `context.uncertainty`)
- `sdfWobble`: Instability effect (maps to low `intent.strength`)
- `sdfBlur`: Edge softening (maps to low `reversibility`)

### Mapping to ASIR Properties
| ASIR Property | SDF Effect |
|---------------|------------|
| intent.strength | sdfWobble amount (inverted) |
| context.uncertainty | sdfNoise amount |
| effects.reversibility | sdfBlur amount (inverted) |
| rejected options | sdfArcDefect |
| effects.horizon | Base radius |

## Consequences

### Positive

- **Resolution independence**: SDFs can be rendered at any size
- **Mathematical elegance**: Continuous fields align with Arrival philosophy
- **Smooth blending**: sdfSmoothUnion creates organic shapes
- **Pure Nim**: No external dependencies (constraint satisfied)
- **Testable**: Distance values can be verified mathematically

### Negative

- **Performance**: Rendering is O(width * height) per primitive
- **Memory**: Storing full field requires width * height * sizeof(float)
- **Complexity**: SDF operations require understanding of distance field math

### Neutral

- **2D only**: Sufficient for v0.0.x; 3D extension possible but not needed
- **No GPU acceleration**: Acceptable for initial scope; can be added later

## Performance Mitigation

For sub-100ms target (SC-008):
- Use resolution appropriate to output size
- Cache rendered fields where possible
- Consider lazy evaluation for complex compositions
- Benchmark with typical ASIR document complexity
