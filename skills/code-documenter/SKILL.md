---
name: code-documenter
description: >
  Analyze a single source file or code object (class, function, module, struct)
  and produce consistent, professional documentation with standardized diagrams.
  Invoke on a specific file path or paste code directly. Outputs a Markdown
  documentation package with embedded Mermaid diagrams selected to match what
  the code actually IS and DOES.
license: MIT
metadata:
  author: mikesrnd
  version: "1.0"
---

# Code Documenter Agent

## Prerequisites

Read `references/CONVENTIONS.md` first — it defines the shared diagram shapes,
edge labels, and documentation standards that this skill builds on.

## Purpose

Analyze a **single source file or code object** and produce a complete,
consistent documentation package. This is NOT a codebase-level tool — it
focuses on one unit of code at a time and documents it thoroughly.

## Invocation

The user provides ONE of:
- A file path: `document /path/to/my_processor.cpp`
- A pasted code block with language identifier
- A file path + object name: `document MyProcessor in /path/to/file.h`

## Analysis Pipeline

Execute these phases **in order**. Each phase feeds the next.

### Phase 1: Classification

Read the code and classify it into one or more categories:

| Category | Indicators | Example |
|----------|-----------|---------|
| **Data Structure** | struct, class with mostly fields, enum, union, record | `struct VitaHeader { ... }` |
| **Stateful Object** | class with lifecycle (init/start/stop/destroy), internal state | `class StreamProcessor` |
| **Pure Function** | standalone function, static method, lambda | `fn compute_fft(...)` |
| **Interface/Trait** | abstract class, trait, protocol, pure virtual | `class ITransport` |
| **State Machine** | explicit states, transitions, event handlers | `enum State { IDLE, RUNNING, ... }` |
| **Pipeline/Flow** | data transformation chain, operator graph | Holoscan Operator, RX pipeline |
| **Configuration** | config structs, builder patterns, option types | `struct ChannelConfig` |
| **Module/Namespace** | file with multiple related exports | Python module, header file |

A single file may have MULTIPLE classifications (e.g., a file containing a
data structure AND a stateful object that uses it).

### Phase 2: Extract Structure

For EACH classified element, extract:

```
Identity:
  - name, namespace/module, language, file location
  - brief one-line purpose (what it IS, not how it works)

Interface:
  - public methods/functions with signatures
  - parameters with types and semantics (not just names)
  - return types and semantics
  - template/generic parameters
  - error conditions and how they're signaled

State:
  - member variables / fields with types
  - invariants (what must always be true)
  - ownership semantics (owns, borrows, shares)
  - thread safety characteristics

Dependencies:
  - what it includes/imports
  - what types it uses from elsewhere
  - what it constructs or allocates
  - external system dependencies (hardware, OS, network)

Behavior:
  - lifecycle (construction → use → destruction)
  - state transitions (if stateful)
  - data flow (inputs → transformations → outputs)
  - side effects (I/O, mutation, allocation)
  - concurrency model (single-thread, thread-safe, async)
  - performance characteristics (if evident: O(n), zero-copy, lock-free)
```

### Phase 3: Select Diagrams

Based on the classification, select the APPLICABLE diagrams from the
standard set. **Do not include diagrams that don't apply** — a pure function
doesn't need a state diagram; a data structure doesn't need a sequence diagram.

#### Standard Diagram Set

| Diagram | When to Use | Mermaid Type |
|---------|------------|--------------|
| **Structure Diagram** | ANY class/struct/interface — shows fields, methods, relationships | `classDiagram` |
| **State Diagram** | Stateful objects with distinct states or modes | `stateDiagram-v2` |
| **Sequence Diagram** | Objects that interact with other components in a protocol | `sequenceDiagram` |
| **Flowchart** | Functions/methods with branching logic or multi-step algorithms | `flowchart TD` |
| **Data Flow Diagram** | Pipeline stages, signal processing chains, I/O transformations | `flowchart LR` |
| **Dependency Diagram** | Files/modules with notable external dependencies | `flowchart TD` |
| **Lifecycle Diagram** | Objects with init/configure/start/stop/destroy phases | `stateDiagram-v2` |
| **Memory Layout** | Structs with specific binary layouts, packed data, protocol headers | `block-beta` or table in code block |
| **Inheritance/Composition** | Classes that extend or compose other types | `classDiagram` |

**Selection matrix** — check marks show which diagrams are TYPICALLY useful:

| Category | Structure | State | Sequence | Flow | DataFlow | Deps | Lifecycle | Memory | Inheritance |
|----------|:---------:|:-----:|:--------:|:----:|:--------:|:----:|:---------:|:------:|:-----------:|
| Data Structure | ✓ | | | | | | | ✓ | |
| Stateful Object | ✓ | ✓ | ✓ | | | ✓ | ✓ | | ✓ |
| Pure Function | | | | ✓ | | | | | |
| Interface/Trait | ✓ | | | | | | | | ✓ |
| State Machine | | ✓ | | | | | | | |
| Pipeline/Flow | | | ✓ | | ✓ | ✓ | ✓ | | |
| Configuration | ✓ | | | | | | | | |
| Module/Namespace | | | | | | ✓ | | | |

This matrix is a **starting point**. Use judgment — if a "pure function"
has complex internal branching AND calls external services, add a sequence
diagram. If a data structure has validation logic, add a flowchart.

### Phase 4: Generate Documentation

Produce a single Markdown file with this **consistent structure**:

```markdown
# {Name}

> {One-line purpose statement}

**File:** `{path}`  |  **Language:** {lang}  |  **Category:** {classification(s)}

---

## Overview

{2-4 paragraph description. What is this, why does it exist, what problem
does it solve. Written for a developer who will USE this code, not the
original author.}

## Interface

{For each public method/function — documented consistently:}

### `method_name(param1: Type, param2: Type) -> ReturnType`

{What it does. When to call it. What can go wrong.}

| Parameter | Type | Description |
|-----------|------|-------------|
| `param1` | `Type` | What this means semantically |
| `param2` | `Type` | What this means semantically |

**Returns:** {What the return value represents}

**Errors:** {How errors are signaled — exceptions, error codes, nulls}

**Thread Safety:** {safe / unsafe / conditionally safe}

## State & Data

{Member variables, fields, internal state. Ownership and invariants.}

| Field | Type | Description | Ownership |
|-------|------|-------------|-----------|
| `field1` | `Type` | What this holds | owns / borrows / shared |

## Diagrams

{Each selected diagram with a brief caption explaining what it shows.}

### Structure
```mermaid
classDiagram
...
```

### {Other applicable diagrams...}

## Dependencies

{What this code needs. External libraries, system resources, sibling modules.}

## Usage Example

{A realistic, minimal code example showing typical usage.
Not a toy — something that demonstrates the actual usage pattern.}

## Design Notes

{Non-obvious decisions. Why certain patterns were chosen.
Performance considerations. Known limitations. Thread safety caveats.
Migration notes if API is evolving.}
```

### Phase 5: Output

The documentation is output as a `.md` file named:
`{original_filename}_docs.md`

For example: `stream_processor.cpp` → `stream_processor_docs.md`

---

## Diagram Style Guide

All Mermaid diagrams follow these conventions for consistency:

### Colors & Theming
```
Use default Mermaid theme (no custom CSS in the doc).
Keep diagrams readable in both light and dark mode.
```

### Naming Conventions
- Class/struct names: PascalCase as they appear in code
- Method names: as they appear in code
- States: UPPER_SNAKE for states, Title Case for display
- Flow nodes: Short descriptive labels, not code

### Size & Complexity
- **Max 15 nodes** per diagram. If more complex, split into sub-diagrams.
- Prefer **left-to-right** (`LR`) for data flows and pipelines.
- Prefer **top-down** (`TD`) for hierarchies and call chains.
- State diagrams: group related states with `state "group" as g { ... }`

### Structure Diagram Conventions
```mermaid
classDiagram
    class ClassName {
        -private_field : Type
        +public_field : Type
        #protected_field : Type
        +public_method(param: Type) ReturnType
        -private_method() void
    }
```
Use standard UML visibility markers: `+` public, `-` private, `#` protected.

### State Diagram Conventions
```mermaid
stateDiagram-v2
    [*] --> Idle
    Idle --> Running : start()
    Running --> Idle : stop()
    Running --> Error : fault
    Error --> Idle : reset()
```
Always show entry `[*]` and exit `[*]` states if applicable.
Label transitions with the triggering event or method call.

### Sequence Diagram Conventions
```mermaid
sequenceDiagram
    participant C as Client
    participant P as Processor
    participant H as Hardware

    C->>P: configure(config)
    P->>H: init_device()
    H-->>P: handle
    P-->>C: ready
```
Use short participant aliases. Show both request and response.
Group related exchanges with `rect` blocks if > 6 interactions.

### Flowchart Conventions
```mermaid
flowchart TD
    A[Start] --> B{Condition?}
    B -->|Yes| C[Action A]
    B -->|No| D[Action B]
    C --> E[End]
    D --> E
```

**Standard node shapes** — use consistently across ALL flowcharts and data flows:

| Shape | Syntax | Meaning | Example |
|-------|--------|---------|---------|
| Rectangle | `[label]` | Processing / transform | `[FFT]` |
| Diamond | `{label}` | Decision / branch | `{valid?}` |
| Stadium | `([label])` | Terminal / endpoint | `([Start])` |
| Cylinder | `[(label)]` | **Physical storage** | `[(Ring Buffer)]` |
| Hexagon | `{{label}}` | External I/O / hardware | `{{NIC RX Queue}}` |
| Parallelogram | `[/label/]` | Data in motion / message | `[/UDP Packet/]` |

### Data Flow Diagram Conventions

Data flow diagrams use `flowchart LR` and have **additional conventions**
beyond standard flowcharts:

**Physical storage gets the cylinder shape `[( )]`.** This is the key
visual distinction — any node that represents persistent or buffered data
at rest uses the cylinder. This includes:
- Ring buffers, circular buffers
- Memory pools (DPDK mempools, slab allocators)
- DMA regions, pinned memory, BAR-mapped GPU memory
- Queues (TX/RX queues, work queues)
- File-backed storage, mmap regions
- Caches, lookup tables that persist across calls

Processing nodes that merely pass data through remain rectangles `[]`.

**Edge labels** carry data characteristics when relevant:
- Format: `CF32`, `CI16`, `packed bytes`
- Rate: `100 MS/s`, `800 MB/s`
- Semantics: `zero-copy view`, `memcpy`, `DMA`

**Example — signal processing pipeline with storage:**
```mermaid
flowchart LR
    NIC{{"ConnectX-7\nRX Queue"}}
    NIC -->|"800 MB/s\nraw packets"| Pool[("DPDK\nMempool")]
    Pool -->|zero-copy| Parse["Parse\nVITA 49"]
    Parse -->|"CF32 samples"| Ring[("Ring Buffer\n64 × 4K blocks\npinned memory")]
    Ring -->|"zero-copy view"| FFT["FFT\n4096-pt"]
    FFT -->|"dBFS bins"| Out[/"Spectrum\nOutput"/]

    Parse -->|"invalid"| Drop["Drop +\nIncrement Counter"]

    style Pool fill:#264a6e,stroke:#4a90d9,color:#fff
    style Ring fill:#264a6e,stroke:#4a90d9,color:#fff
```

**Storage node styling:** When the diagram has a mix of processing and
storage nodes, apply a distinct fill color to storage cylinders to make
them pop visually. Use `fill:#264a6e,stroke:#4a90d9,color:#fff` (dark
blue) as the default storage style, or another high-contrast color that
reads well in both light and dark modes.

**Memory domain annotations:** When data crosses memory boundaries
(CPU ↔ GPU, user ↔ kernel, host ↔ device), annotate the crossing edge:
```
    CPU_Buf[("Host Buffer\npinned")] -->|"GPUDirect\nRDMA"| GPU_Buf[("GPU Buffer\ndevice mem")]
```

---

## Language-Specific Considerations

### C/C++
- Document header vs implementation separately if both provided
- Note ownership semantics explicitly (unique_ptr, shared_ptr, raw pointer)
- Call out RAII patterns
- Document thread safety of each method
- Note if methods are virtual/override

### Python
- Document type hints AND runtime types if they differ
- Note if methods are classmethod/staticmethod/property
- Document `__init__` parameters as constructor interface
- Note decorator effects

### Rust
- Document ownership and borrowing in the interface section
- Note `Send`/`Sync` traits
- Document error types for `Result` returns
- Show trait implementations

### JavaScript/TypeScript
- Document both the type signature and runtime behavior
- Note async methods and what they await
- Document callback signatures
- Note if methods are bound or unbound

---

## Quality Checklist

Before finalizing, verify:

- [ ] Every public method/function is documented with parameters and return type
- [ ] All diagrams are syntactically valid Mermaid
- [ ] No diagram exceeds 15 nodes
- [ ] Usage example compiles/runs conceptually (no obvious errors)
- [ ] One-line purpose statement is genuinely one line
- [ ] Ownership and thread safety are called out for C/C++/Rust
- [ ] Error handling is documented for each method
- [ ] Category classification is justified by the code
- [ ] Design notes include at least one non-obvious insight
