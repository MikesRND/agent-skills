# Shared Conventions

All skills in this library reference these shared standards to ensure
consistent output across different skill types.

## Mermaid Diagram Standards

### Node Shape Vocabulary

Use these shapes consistently in ALL diagrams across ALL skills:

| Shape | Syntax | Meaning | Use For |
|-------|--------|---------|---------|
| Rectangle | `[label]` | Processing / transform | Functions, operators, compute steps |
| Cylinder | `[(label)]` | **Physical storage** | Ring buffers, mempools, DMA regions, queues, pinned memory, mmap, caches |
| Hexagon | `{{label}}` | External I/O / hardware | NICs, GPUs, radios, file systems, network endpoints |
| Parallelogram | `[/label/]` | Data in motion | Packets, messages, samples in flight, API calls |
| Diamond | `{label}` | Decision / branch | Conditionals, validation checks, routing |
| Stadium | `([label])` | Terminal / endpoint | Start, end, entry points, exit points |
| Subroutine | `[[label]]` | Defined subprocess | Calls to other documented components |

### Storage Node Styling

Physical storage nodes (cylinders) get a distinct color to visually separate
them from processing nodes:

```
style NodeId fill:#264a6e,stroke:#4a90d9,color:#fff
```

This dark blue reads well in both light and dark rendering contexts.

### Edge Labels

Label edges with data characteristics when relevant:

| Annotation | When to Use | Example |
|------------|------------|---------|
| Format | Data changes format | `"CF32 samples"` |
| Rate | Throughput matters | `"800 MB/s"` |
| Copy semantics | Performance-critical path | `"zero-copy view"`, `"memcpy"`, `"DMA"` |
| Memory crossing | Data moves between domains | `"GPUDirect RDMA"`, `"host→device"` |
| Condition | Conditional edge | `"valid"`, `"timeout"` |

### Diagram Size Limits

- **Max 15 nodes** per diagram. Split into sub-diagrams if larger.
- **Left-to-right** (`LR`) for data flows and pipelines.
- **Top-down** (`TD`) for hierarchies, call chains, and dependency graphs.

### Class Diagram Visibility

Use standard UML markers:
- `+` public
- `-` private
- `#` protected
- `~` package/internal

### State Diagram Rules

- Always show entry `[*]` state
- Show exit `[*]` if the object has a terminal state
- Label transitions with the triggering method or event
- Group related states with `state "group" as g { ... }` if > 6 states

## Documentation Standards

### Consistent Section Order

All documentation output follows this section order (skip sections that
don't apply):

1. **Title + one-liner** — name and single-line purpose
2. **Metadata bar** — file, language, category
3. **Overview** — 2-4 paragraphs for a consumer of the code
4. **Interface** — every public method with params, returns, errors, thread safety
5. **State & Data** — fields, invariants, concurrency model
6. **Diagrams** — only the applicable ones, each with a caption
7. **Dependencies** — what it needs and why
8. **Usage Example** — realistic, not toy
9. **Design Notes** — non-obvious decisions, perf, limitations

### Writing Voice

- Write for a developer who will **use** this code, not the original author
- State what things ARE and DO, not how they were implemented step by step
- When uncertain about intent, say so in Design Notes rather than guessing
- Prefer "this does X" over "this is used to do X"

### Code Examples

- Must be realistic (actual types, actual calling patterns)
- Include setup AND cleanup when the object has lifecycle
- Show error handling if errors are part of the interface
- Use the source language's idiomatic style
