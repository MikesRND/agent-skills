# StreamProcessor

> Manages a VITA 49 sample stream, buffering incoming UDP packets into contiguous sample blocks for downstream DSP consumption.

**File:** `src/stream_processor.h` | **Language:** C++17 | **Category:** Stateful Object, Pipeline/Flow

---

## Overview

`StreamProcessor` sits between the UDP transport layer and the DSP processing
graph. It receives raw VITA 49 packets, validates and strips headers, reassembles
sample data into fixed-size contiguous blocks, and presents them to downstream
consumers through a zero-copy interface.

The processor manages its own ring buffer but uses **externally allocated memory**
— the caller provides the backing buffer at construction, and the processor
manages read/write cursors within that allocation. This pattern is critical for
GPU Direct workflows where the buffer must reside in specific memory (e.g.,
pinned host memory or BAR-mapped GPU memory).

State transitions are explicit: the processor must be configured before starting,
and must be stopped before reconfiguration. The `compute()` method is designed
to be called from a Holoscan operator's compute cycle.

---

## Interface

### `StreamProcessor(BufferConfig config, std::span<std::byte> backing_memory)`

Constructs a processor bound to the given backing memory region.

| Parameter | Type | Description |
|-----------|------|-------------|
| `config` | `BufferConfig` | Block size, count, overflow policy |
| `backing_memory` | `std::span<std::byte>` | Externally allocated buffer; must outlive the processor |

**Returns:** N/A (constructor)

**Errors:** Throws `std::invalid_argument` if `backing_memory` is smaller than `config.block_size * config.block_count`.

**Thread Safety:** Construction is not thread-safe. Construct before sharing.

---

### `configure(StreamConfig stream_cfg) -> Status`

Sets stream parameters (sample rate, format, channel mapping). Must be called in `IDLE` state.

| Parameter | Type | Description |
|-----------|------|-------------|
| `stream_cfg` | `StreamConfig` | Sample rate, data format, VITA 49 stream ID |

**Returns:** `Status::OK` on success, `Status::INVALID_STATE` if not idle.

**Errors:** Returns error status; does not throw.

**Thread Safety:** Unsafe — call from owning thread only.

---

### `start() -> Status`

Transitions from `CONFIGURED` to `RUNNING`. Resets read/write cursors.

**Returns:** `Status::OK` or `Status::INVALID_STATE`

**Thread Safety:** Unsafe — call from owning thread only.

---

### `ingest(std::span<const std::byte> packet) -> IngestResult`

Accepts a raw UDP packet, validates the VITA 49 header, extracts samples, and writes them to the ring buffer.

| Parameter | Type | Description |
|-----------|------|-------------|
| `packet` | `std::span<const std::byte>` | Raw UDP payload, VITA 49 formatted |

**Returns:** `IngestResult` with status and number of samples written.

**Errors:** Returns `IngestResult::HEADER_INVALID` for malformed headers, `IngestResult::OVERFLOW` if ring buffer is full (behavior depends on overflow policy).

**Thread Safety:** Safe for single-producer calls. Do not call from multiple threads simultaneously.

---

### `consume() -> std::optional<SampleBlock>`

Returns the next complete sample block if available. The returned `SampleBlock` is a **view** into the backing memory — valid until the corresponding ring buffer slot is overwritten.

**Returns:** A `SampleBlock` view, or `std::nullopt` if no complete block is ready.

**Errors:** None.

**Thread Safety:** Safe for single-consumer calls. Can be called from a different thread than `ingest()`.

---

## State & Data

| Field | Type | Description | Ownership |
|-------|------|-------------|-----------|
| `backing_memory_` | `std::span<std::byte>` | Externally owned buffer | borrows |
| `write_cursor_` | `std::atomic<size_t>` | Next write position in ring | owns |
| `read_cursor_` | `std::atomic<size_t>` | Next read position in ring | owns |
| `stream_config_` | `StreamConfig` | Active stream parameters | owns |
| `state_` | `std::atomic<State>` | Current lifecycle state | owns |
| `stats_` | `ProcessorStats` | Packet/sample/error counters | owns |
| `overflow_policy_` | `OverflowPolicy` | DROP_NEWEST or OVERWRITE_OLDEST | owns |

**Invariants:**
- `write_cursor_` and `read_cursor_` are always within `[0, block_count)`
- `backing_memory_` is never null and never resized
- `state_` transitions follow the lifecycle diagram below

**Concurrency:**
Single-producer/single-consumer model. `ingest()` writes, `consume()` reads.
Cursors use `std::atomic` with acquire/release ordering. `state_` is atomic
for cross-thread visibility but transitions must only happen from the owning thread.

---

## Diagrams

### Structure

Shows the class interface and key relationships.

```mermaid
classDiagram
    class StreamProcessor {
        -span~byte~ backing_memory_
        -atomic~size_t~ write_cursor_
        -atomic~size_t~ read_cursor_
        -StreamConfig stream_config_
        -atomic~State~ state_
        -ProcessorStats stats_
        +StreamProcessor(BufferConfig, span~byte~)
        +configure(StreamConfig) Status
        +start() Status
        +stop() Status
        +ingest(span~byte~) IngestResult
        +consume() optional~SampleBlock~
        +stats() ProcessorStats
    }

    class SampleBlock {
        +span~byte~ data
        +uint64_t timestamp_ps
        +size_t sample_count
        +SampleFormat format
    }

    class BufferConfig {
        +size_t block_size
        +size_t block_count
        +OverflowPolicy overflow_policy
    }

    StreamProcessor --> SampleBlock : produces
    StreamProcessor --> BufferConfig : configured by
```

### Lifecycle

State transitions through the processor's lifetime.

```mermaid
stateDiagram-v2
    [*] --> IDLE : construct
    IDLE --> CONFIGURED : configure()
    CONFIGURED --> RUNNING : start()
    RUNNING --> CONFIGURED : stop()
    CONFIGURED --> CONFIGURED : configure()
    RUNNING --> ERROR : fatal fault
    ERROR --> IDLE : reset()
    CONFIGURED --> IDLE : reset()
```

### Data Flow

Shows the packet-to-sample-block pipeline. Cylinder nodes represent physical storage.

```mermaid
flowchart LR
    UDP[/"UDP Packet\nCF32 samples"/] --> Validate["Validate\nVITA 49 Header"]
    Validate --> Extract["Extract\nSample Payload"]
    Extract -->|"zero-copy\npointer advance"| Ring[("Ring Buffer\n64 × 4K blocks\nexternal memory")]
    Ring -->|"zero-copy view"| Block[/"SampleBlock\n+ timestamp_ps"/]
    Block --> Consumer["Downstream\nDSP Consumer"]

    Validate -->|invalid| Drop["Drop + Count"]

    style Ring fill:#264a6e,stroke:#4a90d9,color:#fff
```

### Sequence: Typical Lifecycle

```mermaid
sequenceDiagram
    participant App as Application
    participant SP as StreamProcessor
    participant Mem as Memory Allocator
    participant DSP as DSP Pipeline

    App->>Mem: allocate(block_size * count)
    Mem-->>App: backing_buffer
    App->>SP: StreamProcessor(config, backing_buffer)
    App->>SP: configure(stream_cfg)
    SP-->>App: OK
    App->>SP: start()

    loop Per UDP Packet
        App->>SP: ingest(packet)
        SP-->>App: IngestResult
    end

    loop Per Compute Cycle
        DSP->>SP: consume()
        SP-->>DSP: SampleBlock (view into buffer)
    end

    App->>SP: stop()
    App->>Mem: deallocate(backing_buffer)
```

---

## Dependencies

| Dependency | Purpose | Type |
|------------|---------|------|
| `<atomic>` | Lock-free cursor management | compile |
| `<span>` | Non-owning buffer views | compile |
| `vita49/header.h` | VITA 49 packet parsing | compile |
| `buffer_config.h` | Buffer configuration types | compile |
| External memory allocator | Provides backing memory | runtime |

---

## Usage Example

```cpp
// Allocate buffer in pinned memory for GPU Direct compatibility
auto backing = cuda::allocate_pinned(block_size * block_count);

BufferConfig buf_cfg{
    .block_size = 4096 * sizeof(std::complex<float>),  // 4K samples per block
    .block_count = 64,
    .overflow_policy = OverflowPolicy::DROP_NEWEST
};

StreamProcessor processor(buf_cfg, backing.as_span());

StreamConfig stream_cfg{
    .sample_rate = 100'000'000,  // 100 MS/s
    .format = SampleFormat::CF32,
    .stream_id = 0x0001
};

processor.configure(stream_cfg);
processor.start();

// Producer thread
while (running) {
    auto packet = transport.receive();
    auto result = processor.ingest(packet);
    if (result.status == IngestResult::OVERFLOW) {
        log::warn("Ring buffer overflow — dropping samples");
    }
}

// Consumer thread (e.g., Holoscan operator compute())
while (running) {
    if (auto block = processor.consume()) {
        dsp_pipeline.process(block->data, block->timestamp_ps);
    }
}

processor.stop();
```

---

## Design Notes

- **External memory pattern:** The processor deliberately does NOT own its
  backing buffer. This enables the caller to place the buffer in pinned host
  memory, GPU-accessible BAR memory, or huge pages as needed. The processor
  is agnostic to memory placement.

- **Single-producer/single-consumer:** The SPSC model avoids locks entirely.
  Atomic cursors with acquire/release ordering provide the necessary guarantees.
  This is intentional — if multiple producers are needed, use multiple
  StreamProcessor instances (one per stream) rather than adding locks.

- **Overflow policy:** `DROP_NEWEST` is the default because in real-time SDR
  applications, it's better to lose new data than corrupt an in-progress block.
  `OVERWRITE_OLDEST` is available for non-real-time recording scenarios.

- **SampleBlock is a view:** The returned `SampleBlock` points directly into
  the ring buffer. It remains valid only until the ring buffer wraps and
  overwrites that slot. Consumers must finish processing before the producer
  laps them. For 64 blocks at 100 MS/s with 4K samples/block, this gives
  ~2.6ms of slack.
