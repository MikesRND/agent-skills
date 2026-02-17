# VitaHeader

> Represents the parsed header of a VITA 49.0 IF Data packet, providing typed access to all standard header fields.

**File:** `include/vita49/header.h` | **Language:** C++17 | **Category:** Data Structure

---

## Overview

`VitaHeader` is a parsed representation of the first 1-7 words of a VITA 49 IF
Data packet. Rather than working with raw bit fields, consumers interact with
typed, named fields. The struct is constructed by `VitaHeader::parse()` which
validates and extracts fields from a raw byte span.

The header is a value type — small, copyable, and stack-allocated. It does NOT
hold a reference to the original packet data.

---

## Interface

### `static parse(std::span<const std::byte> raw) -> std::expected<VitaHeader, ParseError>`

Parses a raw byte span into a validated VitaHeader.

| Parameter | Type | Description |
|-----------|------|-------------|
| `raw` | `span<const std::byte>` | Raw packet bytes, at least 4 bytes |

**Returns:** `VitaHeader` on success, `ParseError` on failure.

**Errors:** `ParseError::TOO_SHORT`, `ParseError::INVALID_PACKET_TYPE`, `ParseError::HEADER_SIZE_MISMATCH`

**Thread Safety:** Safe (pure function, no shared state).

---

### `payload_offset() -> size_t`

**Returns:** Byte offset where the sample payload begins (after all header words).

### `payload_size(size_t packet_size) -> size_t`

**Returns:** Size of the sample payload in bytes, given the total packet size.

### `timestamp_ps() -> std::optional<uint64_t>`

**Returns:** Picosecond-precision timestamp if TSI and TSF fields are present; `nullopt` otherwise.

---

## State & Data

| Field | Type | Description | Ownership |
|-------|------|-------------|-----------|
| `packet_type` | `PacketType` | IF Data, IF Context, ExtData, etc. | owns (value) |
| `stream_id` | `uint32_t` | VITA 49 Stream Identifier | owns (value) |
| `class_id` | `std::optional<ClassId>` | OUI + Information/Packet Class Codes | owns (value) |
| `tsi` | `TSI` | Integer Timestamp type (NONE, UTC, GPS, OTHER) | owns (value) |
| `tsf` | `TSF` | Fractional Timestamp type (NONE, SAMPLE_COUNT, PICOSECONDS) | owns (value) |
| `integer_timestamp` | `std::optional<uint32_t>` | Seconds since epoch (if TSI != NONE) | owns (value) |
| `fractional_timestamp` | `std::optional<uint64_t>` | Sub-second precision (if TSF != NONE) | owns (value) |
| `packet_size` | `uint16_t` | Total packet size in 32-bit words | owns (value) |
| `packet_count` | `uint8_t` | Modulo-16 packet counter | owns (value) |
| `header_size` | `uint8_t` | Number of 32-bit header words | owns (value) |

---

## Diagrams

### Structure

```mermaid
classDiagram
    class VitaHeader {
        +PacketType packet_type
        +uint32_t stream_id
        +optional~ClassId~ class_id
        +TSI tsi
        +TSF tsf
        +optional~uint32_t~ integer_timestamp
        +optional~uint64_t~ fractional_timestamp
        +uint16_t packet_size
        +uint8_t packet_count
        +uint8_t header_size
        +parse(span~byte~)$ expected~VitaHeader, ParseError~
        +payload_offset() size_t
        +payload_size(size_t) size_t
        +timestamp_ps() optional~uint64_t~
    }

    class ClassId {
        +uint32_t oui
        +uint16_t information_class
        +uint16_t packet_class
    }

    class ParseError {
        <<enumeration>>
        TOO_SHORT
        INVALID_PACKET_TYPE
        HEADER_SIZE_MISMATCH
    }

    VitaHeader --> ClassId : optional
    VitaHeader --> ParseError : returns on failure
```

### Memory Layout — VITA 49 IF Data Packet Header

The wire format of the header this struct parses from. All fields are big-endian.

```
Word 0 (mandatory):
┌──────────┬───┬───┬───┬───┬───┬──────┬────────────────┐
│ Pkt Type │ C │ T │TSI│TSF│ R │ Pkt  │   Packet Size  │
│  [31:28] │27 │26 │25 │   │   │Count │    [15:0]      │
│  4 bits  │1b │1b │2b │2b │2b │ 4b   │   16 bits      │
└──────────┴───┴───┴───┴───┴───┴──────┴────────────────┘

Word 1 (if Stream ID present — always for IF Data):
┌────────────────────────────────────────────────────────┐
│                   Stream Identifier                     │
│                      [31:0]                             │
└────────────────────────────────────────────────────────┘

Words 2-3 (if C=1 — Class ID present):
┌──────────────────────────┬─────────────────────────────┐
│     OUI [31:8]           │    Info Class Code [15:0]   │
├──────────────────────────┼─────────────────────────────┤
│     Reserved [31:16]     │    Packet Class Code [15:0] │
└──────────────────────────┴─────────────────────────────┘

Word N (if TSI != NONE — Integer Timestamp):
┌────────────────────────────────────────────────────────┐
│               Integer-Seconds Timestamp                 │
│                      [31:0]                             │
└────────────────────────────────────────────────────────┘

Words N+1, N+2 (if TSF != NONE — Fractional Timestamp):
┌────────────────────────────────────────────────────────┐
│          Fractional-Seconds Timestamp [63:32]           │
├────────────────────────────────────────────────────────┤
│          Fractional-Seconds Timestamp [31:0]            │
└────────────────────────────────────────────────────────┘
```

---

## Dependencies

| Dependency | Purpose | Type |
|------------|---------|------|
| `<span>` | Non-owning byte view | compile |
| `<expected>` | Error-or-value return | compile (C++23) |
| `<optional>` | Optional header fields | compile |
| `vita49/types.h` | PacketType, TSI, TSF, ClassId enums | compile |

---

## Usage Example

```cpp
// Parse a received UDP packet
std::span<const std::byte> raw_packet = transport.receive();

auto result = VitaHeader::parse(raw_packet);
if (!result) {
    log::error("VITA 49 parse failed: {}", to_string(result.error()));
    return;
}

const auto& hdr = *result;

// Access typed fields
log::info("Stream 0x{:04X}, {} samples, pkt #{}",
    hdr.stream_id,
    hdr.payload_size(raw_packet.size()) / sizeof(std::complex<float>),
    hdr.packet_count);

// Get picosecond timestamp if available
if (auto ts = hdr.timestamp_ps()) {
    log::info("Timestamp: {} ps", *ts);
}

// Get payload view
auto payload = raw_packet.subspan(hdr.payload_offset(),
                                   hdr.payload_size(raw_packet.size()));
```

---

## Design Notes

- **Value type, not a view:** `VitaHeader` copies all fields out of the raw
  packet at parse time. This costs ~48 bytes of stack space but means the
  parsed header has no lifetime dependency on the packet buffer — critical
  when the packet memory is recycled (e.g., in a DPDK mempool).

- **Big-endian wire format:** VITA 49 is network byte order. The `parse()`
  method handles all byte swapping internally. All fields in the struct
  are in host byte order.

- **Optional timestamps:** Not all VITA 49 packets carry timestamps. The
  `timestamp_ps()` helper combines TSI/TSF fields into a single picosecond
  value when both are present, returning `nullopt` when either is absent.
  This avoids scattered null-checking at every call site.

- **Packet count wrapping:** `packet_count` is modulo-16 per the VITA 49
  spec. Gap detection requires tracking the last seen count externally —
  the header struct does not do continuity checking.
