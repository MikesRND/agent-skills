# {Name}

> {One-line purpose: what this IS and what problem it solves}

**File:** `{path}` | **Language:** {lang} | **Category:** {classification(s)}

---

## Overview

{2-4 paragraphs. Written for a developer who will USE this code.
Explain what it is, why it exists, and how it fits into the larger system.
Avoid restating the code — explain intent and design.}

---

## Interface

<!-- Repeat this block for each public method/function -->

### `method_name(param1: Type, param2: Type) -> ReturnType`

{What it does. When to call it. Preconditions.}

| Parameter | Type | Description |
|-----------|------|-------------|
| `param1` | `Type` | Semantic meaning, valid ranges, constraints |
| `param2` | `Type` | Semantic meaning, valid ranges, constraints |

**Returns:** {What the return value represents. Null/empty semantics.}

**Errors:** {Exceptions thrown, error codes returned, or "None."}

**Thread Safety:** {Safe / Unsafe / Conditionally safe — explain}

---

## State & Data

{Internal state and member fields. Omit for pure functions.}

| Field | Type | Description | Ownership |
|-------|------|-------------|-----------|
| `field1` | `Type` | What this holds | owns / borrows / shared |

**Invariants:**
{What must always be true about the internal state.}

**Concurrency:**
{Thread safety model. What's guarded, what's atomic, what's unsafe.}

---

## Diagrams

<!-- Include ONLY the diagrams applicable to this code's classification. -->
<!-- Each diagram gets a heading and a brief caption. -->

### {Diagram Title}

{One sentence: what this diagram shows and why it matters.}

```mermaid
{diagram content}
```

---

## Dependencies

| Dependency | Purpose | Type |
|------------|---------|------|
| `library/module` | What it's used for | compile / runtime / optional |

---

## Usage Example

```{language}
// A realistic, minimal usage example.
// Not a toy — demonstrates the actual calling pattern.
// Includes setup, typical use, and cleanup if applicable.
```

---

## Design Notes

{Non-obvious decisions and their rationale. At minimum:}

- **Why this pattern:** {Why this approach over alternatives}
- **Performance:** {Big-O, allocation behavior, zero-copy status}
- **Limitations:** {Known constraints, edge cases, planned changes}
- **Thread model:** {How this participates in the threading architecture}
