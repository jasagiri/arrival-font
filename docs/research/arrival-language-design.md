# Arrival Language Design Research

## Overview

This document captures research on the alien language (Heptapod B) design from the film "Arrival" (2016), which serves as the primary inspiration for the Arrival Semantic IR (ASIR) project.

## Sources

- [Wolfram Blog: Analyzing and Translating an Alien Language](https://blog.wolfram.com/2017/01/31/analyzing-and-translating-an-alien-language-arrival-logograms-and-the-wolfram-language/)
- [GitHub: arrival-logograms-generation](https://github.com/meghabyte/arrival-logograms-generation)
- [Inverse: 'Arrival' Invented a New, Insanely Complicated Alien Language](https://www.inverse.com/article/23159-arrival-invented-new-complicated-alien-language)
- [Engadget: Dissecting the alien language in 'Arrival'](https://www.engadget.com/2016-11-14-dissecting-the-alien-language-in-arrival.html)
- [SlashFilm: The Secrets Behind The Alien Language In Arrival](https://www.slashfilm.com/903056/the-secrets-behind-the-alien-language-in-arrival/)

---

## Design Team

| Role | Person | Contribution |
|------|--------|--------------|
| Production Designer | Patrice Vermette | Initial concept and direction |
| Visual Artist | Martine Bertrand | Created the iconic "smoke-like circles" design |
| Science Consultant | Stephen Wolfram | "Science texture" and validation |
| Code Developer | Christopher Wolfram | Real-time logogram analysis code |
| Screenwriter | Eric Heisserer | Specified circular, non-linear language |

---

## Core Design Principles

### 1. Non-Linearity

The fundamental principle of Heptapod B is its **non-linear nature**:

> "Because unlike speech, a logogram is free of time. Like their ship, their written language has no forward or backward direction. Linguists call this non-linear orthography."

**Key characteristics:**
- Circular structure with no beginning or end
- Can be "read" from any direction
- Reflects the heptapods' perception of time as non-linear
- No word dividers or punctuation
- No fixed word order

**Film quote:**
> "The circularity of the image mapped onto the cyclicity of their worldview. The past, the future, it's all just one big cycle that they can see from outside."

### 2. Semasiography

Heptapod B is **semasiographic**, not logographic:

| Property | Logographic | Semasiographic |
|----------|-------------|----------------|
| Represents | Words/morphemes | Meaning directly |
| Sound relation | Connected to speech | Independent of speech |
| Reading | Pronounced | Interpreted |
| Example | Chinese characters | Mathematical notation |

The logograms convey meaning without representing the sounds of Heptapod A (their spoken language).

### 3. Visual Grammar

Meaning is encoded through visual properties:

| Visual Element | Semantic Function |
|----------------|-------------------|
| **Line thickness** | Urgency/tone (thick = urgent, thin = quiet) |
| **Stroke curvature** | Noun declension |
| **Stroke angle** | Tense indication |
| **Small hooks** | Question markers |
| **Stroke order** | Verb-subject modification |
| **Overall weight** | Emphasis and importance |

### 4. Modular Components

Each logogram contains **mutable components**:
- ~100 unique logograms developed
- 71 used in the film
- Embedded words and phrases within circular forms
- Components can be combined to form complex meanings

---

## Wolfram's Technical Analysis

### 12-Part Segmentation

Stephen and Christopher Wolfram analyzed the logograms by:

1. Segmenting each character into **12 distinct parts**
2. Identifying **repeating patterns** across characters
3. Finding **redundancies** (patterns common to all languages)
4. Using these patterns for translation inference

### Real-Time Analysis Code

The film features actual working code:

> "In several shots in the film, the analytics you see are working in real-time to dissect a logogram. Not canned CG."
> — Eric Heisserer

Christopher Wolfram created "bespoke logogram analytic code" using the Wolfram Language that:
- Analyzed logogram structure in real-time
- Provided visual feedback on screen
- Demonstrated computational linguistics principles

---

## Mapping to ASIR Implementation

### Conceptual Alignment

| Arrival Concept | ASIR Implementation | Notes |
|-----------------|---------------------|-------|
| Non-linear structure | `Graph` with typed edges | No inherent directionality |
| Circular form | `SDFField` rendering | Resolution-independent output |
| Semasiography | `MeaningField` → `Observation` | Meaning-first, not text-first |
| Time-free writing | `ObserverLens(state, time)` | Time as parameter, not constraint |
| Visual weight | `intent.strength` | Maps to visual stability |
| Urgency encoding | `effects.horizon` | Temporal scope affects rendering |
| Question hooks | Edge predicates | Conditional relationships |

### Visual Grammar Mapping

```
Arrival                    ASIR
─────────────────────────────────────────────────
Line thickness      →      intent.strength (0.0-1.0)
                           Higher = more stable visual

Stroke curvature    →      Edge types (causal, temporal,
                           conditional, containment)

Tense indication    →      Time parameter in ObserverLens
                           + effects.horizon (short/mid/long)

Question markers    →      Conditional edges with
                           uncertainty > 0.5

Overall weight      →      properties.confidence
                           Affects visual density

Urgency             →      effects.reversibility
                           + context.uncertainty
```

### Rendering Pipeline Comparison

**Arrival Film:**
```
Concept → Artist draws logogram → 12-part analysis → Pattern extraction
```

**ASIR System:**
```
ASIRDocument → MeaningField graph → ObserverLens transform →
  → Observation → SDF render → Fossil commit → Font glyph
```

---

## Design Insights for Future Development

### What We Captured

1. **Non-linearity**: Graph structure naturally supports non-linear relationships
2. **Meaning-first**: ASIR documents describe intent, not text
3. **Visual encoding**: SDF parameters map semantic properties to visual form
4. **Observer-dependent**: Same meaning can render differently based on observer state
5. **Irreversibility**: Fossil commitment mirrors the "written in ink" permanence

### Potential Enhancements

Based on the Arrival research, future versions could explore:

1. **Circular SDF rendering**: Generate actual circular logograms
2. **Thickness modulation**: Vary stroke weight based on urgency
3. **Hook markers**: Visual indicators for uncertainty/questions
4. **12-part structure**: Segment output for analysis compatibility
5. **Real-time analysis**: Live pattern detection during rendering

### Mathematical Foundations

The Wolfram analysis suggests these mathematical properties:

- **Rotational symmetry**: Logograms should be readable from any angle
- **Information density**: Maximum meaning in minimum space
- **Redundancy patterns**: Structural regularities for error correction
- **Compositional semantics**: Complex meanings from simple components

---

## Glossary

| Term | Definition |
|------|------------|
| **Heptapod A** | Spoken language of the aliens (linear, temporal) |
| **Heptapod B** | Written language (non-linear, semasiographic) |
| **Logogram** | A single written symbol representing a concept |
| **Semasiography** | Writing that conveys meaning without representing speech |
| **Non-linear orthography** | Writing system without fixed reading direction |
| **Redundancy** | Repeated patterns that enable translation |

---

## References

### Primary Sources

1. Wolfram, C. (2017). "Analyzing and Translating an Alien Language: Arrival, Logograms and the Wolfram Language." Wolfram Blog.

2. Wolfram, S. (2016). "Quick, How Might the Alien Spacecraft Work?" Stephen Wolfram Blog.

3. Heisserer, E. (2016). Twitter thread on logogram development.

### Secondary Sources

4. Chiang, T. (1998). "Story of Your Life." Original short story.

5. Vermette, P. (2016). Interviews on production design.

### Code Repositories

6. [Wolfram Research Logogram Analysis](https://github.com/WolframResearch) - Original analysis tools

7. [arrival-logograms-generation](https://github.com/meghabyte/arrival-logograms-generation) - ML-based logogram generation

---

*Document created: 2026-01-21*
*Last updated: 2026-01-21*
*Related: [ADR-001-graph-structure.md](../adr/ADR-001-graph-structure.md), [ADR-002-sdf-implementation.md](../adr/ADR-002-sdf-implementation.md)*
