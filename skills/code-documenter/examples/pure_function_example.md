# `compute_power_spectrum`

> Computes the power spectral density of a complex sample block using FFT, returning magnitudes in dBFS.

**File:** `src/dsp/spectrum.cpp` | **Language:** C++17 | **Category:** Pure Function

---

## Signature

```cpp
std::vector<float> compute_power_spectrum(
    std::span<const std::complex<float>> samples,
    WindowFunction window,
    float reference_power_dbfs = 0.0f
);
```

## Description

Applies a window function to the input samples, performs a forward FFT, computes
the magnitude-squared of each bin, and converts to dBFS relative to the given
reference power. The output is **not** shifted — DC is at index 0, Nyquist at
N/2. The caller is responsible for fftshift if center-frequency display is needed.

Uses FFTW for the transform. The FFTW plan is cached per input size (thread-local)
to avoid repeated planning overhead.

## Parameters

| Parameter | Type | Description | Constraints |
|-----------|------|-------------|-------------|
| `samples` | `span<const complex<float>>` | Input IQ samples | Length must be power of 2 |
| `window` | `WindowFunction` | Window to apply before FFT | HANN, BLACKMAN_HARRIS, FLAT_TOP, NONE |
| `reference_power_dbfs` | `float` | Reference level for dBFS calculation | Default 0.0 dBFS (full scale) |

**Returns:** `vector<float>` of length `samples.size()`, values in dBFS. DC at index 0.

**Errors:** Throws `std::invalid_argument` if sample count is not a power of 2.

**Side Effects:** First call for a given FFT size allocates an FFTW plan (thread-local cache). Subsequent calls with the same size reuse the plan.

**Complexity:** O(N log N) time, O(N) space for the output buffer.

---

## Algorithm

```mermaid
flowchart TD
    A["Input: complex samples"] --> B["Apply window function"]
    B --> C["Forward FFT (FFTW)"]
    C --> D["Magnitude squared:\n|re² + im²|"]
    D --> E["Convert to dBFS:\n10·log10(mag²) - ref"]
    E --> F["Output: float vector\nin dBFS"]

    B -.->|"plan cache miss"| G["Create FFTW plan\n(thread-local)"]
    G -.-> C
```

---

## Usage Example

```cpp
// Read a block of 4096 IQ samples from the stream processor
auto block = processor.consume();
if (!block) return;

auto samples = block->as_span<std::complex<float>>();

// Compute PSD with Blackman-Harris window
auto psd = compute_power_spectrum(
    samples,
    WindowFunction::BLACKMAN_HARRIS
);

// psd[0] = DC bin in dBFS
// psd[N/2] = Nyquist bin
// Total length = 4096 bins

// For centered display:
std::rotate(psd.begin(), psd.begin() + psd.size()/2, psd.end());
```

## Design Notes

- **Power-referenced dBFS:** The reference power ensures that both real and
  complex signals produce identical power readings at the same dB setting.
  This is essential for correct SNR calculations when mixing signal types.

- **No fftshift:** Leaving the output un-shifted is deliberate — many
  downstream operations (correlation, filtering) expect DC-at-zero ordering.
  Shifting is a display concern and belongs in the visualization layer.

- **FFTW plan caching:** Plans are thread-local to avoid locking. In a
  thread-per-stream architecture, each stream gets its own plan cache.
  Memory cost is ~O(N) per plan per thread.
