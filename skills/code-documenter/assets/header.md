# {Module/Header Name}

> {One-line purpose of this file as a unit}

**File:** `{path}` | **Language:** {lang} | **Category:** Module/Namespace

---

## Overview

{What this file provides as a cohesive unit. Why these declarations
live together. The organizing principle.}

## Contents

| Declaration | Kind | Description |
|-------------|------|-------------|
| `Name1` | class | Brief purpose |
| `Name2` | struct | Brief purpose |
| `Name3` | function | Brief purpose |
| `Name4` | enum | Brief purpose |

---

## Dependency Map

```mermaid
flowchart TD
    ThisFile["{filename}"]
    ThisFile --> Dep1["dependency_1"]
    ThisFile --> Dep2["dependency_2"]
    External["external_user"] --> ThisFile
```

---

<!-- For each significant declaration, include a condensed documentation block.
     Use the full standard template for the primary class/struct.
     Use condensed blocks for supporting types. -->

## `PrimaryClass`

{Full documentation following standard.md template structure}

---

## Supporting Types

### `SupportingStruct`

> {One-line purpose}

| Field | Type | Description |
|-------|------|-------------|
| `field` | `Type` | Meaning |

### `SupportingEnum`

> {One-line purpose}

| Value | Meaning |
|-------|---------|
| `VALUE_A` | What this state/option represents |
| `VALUE_B` | What this state/option represents |

---

## Design Notes

- **Cohesion:** {Why these types belong in the same file}
- **Include strategy:** {What including this header brings in}
- **Forward declarations:** {What can be forward-declared vs must be included}
