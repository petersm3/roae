#!/usr/bin/env python3
# https://github.com/petersm3/roae
# Developed with AI assistance (Claude, Anthropic)
"""
Visualization of the King Wen sequence solution space.

Reads solutions.bin (output of solve.c) and generates 2D projections
using PCA, with multiple color schemes highlighting different properties.

Handles millions of solutions efficiently:
  - Feature computation is vectorized with numpy
  - PCA runs on the records loaded, at most MAX_RECORDS (a 32x32 covariance, always fast)
  - Plots subsample to MAX_PLOT_POINTS for readability

Requires: matplotlib, numpy (external dependencies — not required by roae.py or solve.py)

Usage:
    python3 visualize.py [solutions.bin]

Output:
    viz_edit_distance.png/.svg   — colored by edit distance from King Wen
    viz_complement_dist.png/.svg — colored by complement distance
    viz_position2_cluster.png/.svg — colored by which pair is at position 2
    viz_adjacency.png/.svg       — colored by C6/C7 adjacency satisfaction
"""
import sys
import numpy as np

MAX_PLOT_POINTS = 200_000      # subsample for plotting; PCA uses MAX_RECORDS
MAX_RECORDS = 1_000_000        # cap records loaded+analyzed — keeps RAM bounded at 100T+ scale
                                # (at N=1M, PCA is <2 sec; structure rarer than the sample can be missing;
                                # raising above 10M requires >64 GB RAM)

# King Wen sequence
KW = [
    63,  0, 17, 34, 23, 58,  2, 16,
    55, 59,  7, 56, 61, 47,  4,  8,
    25, 38,  3, 48, 41, 37, 32,  1,
    57, 39, 33, 30, 18, 45, 28, 14,
    60, 15, 40,  5, 53, 43, 20, 10,
    35, 49, 31, 62, 24,  6, 26, 22,
    29, 46,  9, 36, 52, 11, 13, 44,
    54, 27, 50, 19, 51, 12, 21, 42
]

TOTAL_RECORDS_IN_FILE = None   # populated by load_solutions() — used for plot titles
SOL_FORMAT_VERSION = 1         # the only header version this reader understands (SOLUTIONS_FORMAT.md)


def _check_packed(raw, filename, first=0):
    """Refuse packed 32-byte records that are not valid records (Q-898, 2026-09-28; Codex VIZ A4-19).

    SOLUTIONS_FORMAT.md: byte = (pair_index<<2)|(orient<<1), bit 0 reserved and MUST be zero, and a
    record places each of the 32 pairs exactly once. This reader masked bit 0 away with `>> 2`, and a
    pair index of 32..63 matched no pair and left that position zero-filled, so a malformed record
    was plotted as a plausible one. Checked on every record read, as solve.py's _pidx_scan does."""
    bad = np.flatnonzero(raw.reshape(-1) & 0x81)
    if bad.size:
        r, b = divmod(int(bad[0]), 32)
        v = int(raw.reshape(-1)[bad[0]])
        why = "has reserved bit 0 set" if v & 1 else "decodes pair index %d, outside the 32-entry pair table" % (v >> 2)
        raise ValueError("%s record %d byte %d = 0x%02X %s (SOLUTIONS_FORMAT.md); refusing to decode"
                         % (filename, first + r, b, v, why))
    perm = np.sort(raw >> 2, axis=1) == np.arange(32, dtype=np.uint8)
    if not perm.all():
        r = int(np.flatnonzero(~perm.all(axis=1))[0])
        raise ValueError("%s record %d does not place each of the 32 pairs exactly once "
                         "(SOLUTIONS_FORMAT.md); refusing to decode" % (filename, first + r))

def load_solutions(filename):
    """Load solutions.bin. Auto-detects format via magic-byte check (format v1)
    or file-size modulo (legacy formats):
    - Format v1: 32-byte header (magic "ROAE" + u32 version + u64 record_count
      + 16 reserved) followed by N × 32-byte packed records
      (byte i = (pair_index<<2)|(orient<<1)). PRIMARY format.
    - 68-byte records: legacy 64 canonical + 4 orientation bitmask (no header)
    - 64-byte records: oldest legacy, 64 canonical hexagram values, no header
    - 32-byte records, no header: pre-v1 packed format

    At 100T+ scale (100 GB+ files), uses memory-mapped access + uniform
    subsampling to MAX_RECORDS so only O(MAX_RECORDS × 32) bytes land in RAM.

    Returns canonical 64-byte representation (lo, hi per pair) for all formats."""
    import os
    import struct
    file_size = os.path.getsize(filename)

    kw_pairs = [(KW[i], KW[i+1]) for i in range(0, 64, 2)]

    # Peek at magic bytes without loading full file
    with open(filename, 'rb') as f:
        magic = f.read(4)
    if magic[:2] == b'\x1f\x8b':   # Q-699 (V3A-139#4): refuse .gz loudly; this used to die with NameError
        raise ValueError(f"{filename} is gzip-compressed; decompress it first (gzip -dk {filename})")
    # The legacy (headerless) branches below read `data`, which was never assigned (NameError).
    data = b''
    if not (file_size >= 32 and magic == b'ROAE'):
        # Q-898 (Codex VIZ A4-20): the legacy headerless branches read the whole file, bypassing
        # MAX_RECORDS -- the bounded-memory reservoir path is format-v1 only. Refuse, before the
        # read, a legacy file holding more records than MAX_RECORDS instead of loading it whole.
        # FV2-P D1604, Codex F11-009#2, F12-022#3: the width was picked by divisibility, so a 32-byte
        # packed file of 2*MAX_RECORDS records (a multiple of 64) passed as MAX_RECORDS 64-byte ones,
        # and a 68-byte file whose size is a multiple of 64 was capped at the wrong count. Before the
        # read: refuse when even the WIDEST admissible width holds more than MAX_RECORDS (the read is
        # then bounded by 68 * MAX_RECORDS bytes); after the width is decided below, the count is
        # checked again against that width.
        _legacy_cap_check(filename, file_size)
        with open(filename, 'rb') as f:
            data = f.read()

    # Check for format v1 magic ('ROAE' at offset 0)
    if file_size >= 32 and magic == b'ROAE':
        # Format v1: 32-byte header + N × 32-byte records
        # Header: magic (4) + version u32 LE (4) + record_count u64 LE (8) + reserved (16)
        with open(filename, 'rb') as f:
            f.seek(4)
            version = struct.unpack('<I', f.read(4))[0]
            record_count = struct.unpack('<Q', f.read(8))[0]
            reserved = f.read(16)
        # Q-898 (Codex VIZ A4-19): the version was read and printed but never checked, and the 16
        # reserved header bytes were not read at all; solve.c's sol_read_header_mem refuses both.
        if version != SOL_FORMAT_VERSION:
            raise ValueError("%s: format version %d is not supported (this reader understands v%d; "
                             "SOLUTIONS_FORMAT.md)" % (filename, version, SOL_FORMAT_VERSION))
        nz = [i for i, c in enumerate(reserved) if c]
        if nz:
            raise ValueError("%s: header reserved byte %d is 0x%02X, must be zero (SOLUTIONS_FORMAT.md)"
                             % (filename, 16 + nz[0], reserved[nz[0]]))
        record_bytes = file_size - 32
        if record_bytes % 32 != 0:
            raise ValueError(f"Format v1 record stream {record_bytes} bytes after header is not a multiple of 32")
        actual_records = record_bytes // 32
        if actual_records != record_count:
            raise ValueError(f"Format v1 header claims {record_count} records but file has {actual_records}")
        # Record total count for downstream labeling
        global TOTAL_RECORDS_IN_FILE
        TOTAL_RECORDS_IN_FILE = actual_records
        # Subsample to MAX_RECORDS via reservoir sampling over sequential read.
        # Sequential access gets full disk bandwidth (~60 MB/s Standard HDD,
        # >500 MB/s SSD-backed disk) vs random mmap-index which hits HDD seek
        # latency (~5 ms/seek * 1M seeks = 80+ min). With 102 GB file the
        # sequential read takes ~28 min on Standard HDD, ~3 min on Premium.
        # Deterministic with fixed seed=42.
        if actual_records > MAX_RECORDS:
            rng = np.random.default_rng(seed=42)
            # Algorithm R (Waterman/Knuth): one-pass reservoir sampling.
            # Fill reservoir with first k records, then for i>=k, with
            # probability k/(i+1) replace reservoir[j] where j = rng.integers(i+1).
            # Produces a uniformly random k-subset of the N records.
            k = MAX_RECORDS
            reservoir = np.zeros((k, 32), dtype=np.uint8)
            # Read sequentially in chunks (avoids loading full 102 GB)
            CHUNK_RECORDS = 1_000_000  # ~32 MB per chunk
            records_seen = 0
            last_progress = 0
            import time as _time
            t0 = _time.time()
            with open(filename, 'rb') as f:
                f.seek(32)  # skip header
                while True:
                    chunk_bytes = f.read(CHUNK_RECORDS * 32)
                    if not chunk_bytes:
                        break
                    chunk = np.frombuffer(chunk_bytes, dtype=np.uint8).reshape(-1, 32)
                    n_chunk = chunk.shape[0]
                    _check_packed(chunk, filename, records_seen)      # Q-898: every record, not the sample
                    # Vectorized Algorithm R reservoir update:
                    # For each record at absolute position i, draw j ~ Uniform{0..i},
                    # if j < k replace reservoir[j] <- chunk[record]. Equivalent to
                    # sampling u~U(0,1) then j = floor(u * (i+1)). We do this for
                    # all records in the chunk at once via numpy.
                    i_abs = records_seen + np.arange(n_chunk, dtype=np.int64)
                    # Warmup: fill slots 0..k-1 with the first k records seen
                    warmup_end = min(k, records_seen + n_chunk)
                    if records_seen < k:
                        warmup_n = warmup_end - records_seen
                        reservoir[records_seen:warmup_end] = chunk[:warmup_n]
                        remaining_start = warmup_n
                    else:
                        remaining_start = 0
                    # For remaining chunk records (those with i_abs >= k), do probabilistic replace
                    if remaining_start < n_chunk:
                        remaining = chunk[remaining_start:]
                        remaining_i = i_abs[remaining_start:]
                        # Sample j for each remaining record: j ~ U{0..i}
                        u = rng.random(size=remaining.shape[0])
                        js = np.floor(u * (remaining_i + 1)).astype(np.int64)
                        mask = js < k
                        if mask.any():
                            # reservoir[js[mask]] = remaining[mask]; numpy last-write-wins
                            # on duplicate indices — correct for Algorithm R (record with
                            # highest i targeting a slot is the one that "stays", and the
                            # chunk is in ascending i order)
                            reservoir[js[mask]] = remaining[mask]
                    records_seen += n_chunk
                    # Progress every ~1 GB of reading
                    if records_seen - last_progress >= 32_000_000:
                        elapsed = _time.time() - t0
                        pct = 100.0 * records_seen / actual_records
                        mb_per_s = (records_seen * 32) / (elapsed * 1e6) if elapsed > 0 else 0
                        eta_sec = (elapsed / records_seen) * (actual_records - records_seen) if records_seen > 0 else 0
                        print(f"    reservoir-sample progress: {records_seen:,} / {actual_records:,} "
                              f"({pct:.1f}%) {mb_per_s:.0f} MB/s ETA {eta_sec:.0f}s",
                              flush=True)
                        last_progress = records_seen
            raw = reservoir
            n_solutions = k
            print(f"  Loaded {actual_records:,} solutions from {filename} (format v{version}); "
                  f"uniformly subsampled to {n_solutions:,} via one-pass reservoir sampling (seed=42)")
            print(f"  ⚠️  Subsampling rate: 1 in {actual_records // MAX_RECORDS} records kept. "
                  f"Rare structural outliers (e.g., C3-extremal records) may be missing from the sample.")
            # Always inject King Wen so plots can mark it as a reference point,
            # regardless of whether random sampling caught it (probability
            # 1 - (1 - 1/N)^k which for N=3.43B, k=1M is ≈0.029% = 1,000,000 / 3,432,399,297; Q-896: was ~0.003%). KW's raw
            # record is bytes [0, 4, 8, ..., 124] — (pair_index << 2) with
            # orient=0. Overwrites the last reservoir slot; one uniform sample
            # is displaced but the statistical distribution is unchanged at k>>1.
            kw_raw = np.arange(32, dtype=np.uint8) << 2
            already_present = bool(np.all(raw == kw_raw, axis=1).any())
            if not already_present:
                raw[-1] = kw_raw  # displace one random sample; 1/k effect on distribution
                print(f"  King Wen not in sample (expected at 1/{actual_records // MAX_RECORDS} rate); "
                      f"injected as the last record so plots can mark it as the reference star. "
                      f"(One random sample displaced; statistical distribution preserved at k>>1.)")
            else:
                print(f"  King Wen present in the random sample (rare event).")
        else:
            # Small file — fully load into memory
            mm = np.memmap(filename, dtype=np.uint8, mode='r', offset=32,
                           shape=(actual_records, 32))
            raw = np.array(mm)
            _check_packed(raw, filename)                              # Q-898
            n_solutions = actual_records
            print(f"  Loaded {n_solutions:,} solutions from {filename} (format v{version} — 32-byte header + 32-byte records)")
            del mm
        # Decode: pair_index = byte >> 2, expand to (lo, hi) canonical pairs
        solutions = np.zeros((n_solutions, 64), dtype=np.uint8)
        for i in range(32):
            pidx = raw[:, i] >> 2  # pair indices for all solutions at position i
            for pi in range(32):
                mask = pidx == pi
                a, b = kw_pairs[pi]
                lo, hi = min(a, b), max(a, b)
                solutions[mask, i*2] = lo
                solutions[mask, i*2+1] = hi
    else:
        # G5a (Codex F04-019#5): headerless formats were told apart by file-size divisibility alone, so an
        # even count of packed 32-byte records, and 16 legacy 68-byte records, are both multiples of 64
        # and were decoded as 64-byte records. Each size-compatible format is now tried on the CONTENT
        # (every record a permutation: 32 pair indices, or 64 hexagrams), and exactly one must fit.
        u8 = np.frombuffer(data, dtype=np.uint8)
        if not len(data):
            raise ValueError(f"{filename} is empty (no ROAE magic, no records)")
        sizes = [w for w in (32, 68, 64) if len(data) % w == 0]
        fits = []
        # FV2-P D1603, Codex F04-019#1: a single size-compatible width skipped every content check, and
        # the 64/68-byte branches never checked pair membership. Every candidate width is now held to
        # the record invariants (packed: valid bytes and each pair once; 64/68: a permutation of 0..63
        # whose slots 2i, 2i+1 are King Wen pairs).
        _partner = np.zeros(64, dtype=np.uint8)
        for a, b in kw_pairs:
            _partner[a], _partner[b] = b, a
        if len(data) % 32 == 0:
            r32 = u8.reshape(-1, 32)
            if not (r32 & 0x81).any() and (np.sort(r32 >> 2, axis=1) == np.arange(32, dtype=np.uint8)).all():
                fits.append(32)
        for w in (68, 64):
            if len(data) % w == 0:
                h = u8.reshape(-1, w)[:, :64]
                if (np.sort(h, axis=1) == np.arange(64, dtype=np.uint8)).all() and \
                        (h[:, 1::2] == _partner[h[:, 0::2]]).all():
                    fits.append(w)
        if not sizes:
            raise ValueError(f"File size {len(data)} does not match any known format (no ROAE magic; not divisible by 32, 68, or 64)")
        if len(fits) != 1:
            raise ValueError(f"File size {len(data)} (no ROAE magic) fits "
                             + ("no known headerless format: not every record is a valid 32-byte packed, 68-byte or 64-byte record" if not fits
                                else "more than one headerless format (%s bytes per record); refusing to guess" % ", ".join(map(str, fits))))
        if len(data) // fits[0] > MAX_RECORDS:   # FV2-P D1604: re-checked against the decided width
            raise ValueError("%s holds %d %d-byte records, more than MAX_RECORDS=%d; convert it to format v1"
                             % (filename, len(data) // fits[0], fits[0], MAX_RECORDS))
        if fits[0] == 32:
            # Pre-v1 packed 32-byte records, no header
            n_solutions = len(data) // 32
            raw = u8.reshape(n_solutions, 32)
            _check_packed(raw, filename)                                  # Q-898
            solutions = np.zeros((n_solutions, 64), dtype=np.uint8)
            for i in range(32):
                pidx = raw[:, i] >> 2
                for pi in range(32):
                    mask = pidx == pi
                    a, b = kw_pairs[pi]
                    lo, hi = min(a, b), max(a, b)
                    solutions[mask, i*2] = lo
                    solutions[mask, i*2+1] = hi
            print(f"  Loaded {n_solutions:,} solutions from {filename} (pre-v1 32-byte packed records, no header)")
        elif fits[0] == 68:
            n_solutions = len(data) // 68
            solutions = u8.reshape(n_solutions, 68)[:, :64].copy()
            print(f"  Loaded {n_solutions:,} solutions from {filename} (68-byte legacy records)")
        else:
            n_solutions = len(data) // 64
            solutions = u8.reshape(n_solutions, 64)
            print(f"  Loaded {n_solutions:,} solutions from {filename} (64-byte legacy records)")
    return solutions

def _eviction_regime(t_evict, t_resume):
    """The relaunch-policy regime of one eviction -> (key, legend, tag, colour), from BOTH ends.

    FV2-P D1602, Codex F04-019#9: the regime was read from the eviction time alone, so a weekday-daytime
    eviction that resumed at 10:00 was still captioned "deferred to 18:01 PT". A regime is now named only
    when the observed resume is consistent with it: defer = weekday 06:00-18:00 PT eviction resumed at or
    after 18:01 PT the same day; retry = otherwise, with a downtime of 60-135 minutes (one 75-minute retry
    and its relaunch). Anything else is the observed downtime, labelled policy-inconsistent."""
    from datetime import timezone as _tz, timedelta as _td
    PT = _tz(_td(hours=-7))
    a, b = t_evict.astimezone(PT), t_resume.astimezone(PT)
    down_h = (t_resume - t_evict).total_seconds() / 3600.0
    if a.weekday() <= 4 and 6 <= a.hour < 18:        # Mon–Fri 06:00–18:00 PT
        if b.date() == a.date() and (b.hour, b.minute) >= (18, 1):
            return ('defer', 'VM off — weekday-daytime → deferred to 18:01 PT', 'weekday-defer', 'tab:purple')
    elif 60.0 <= down_h * 60.0 <= 135.0:
        return ('retry', 'VM off — off-hours/weekend → 75-min retry', 'off-hrs/wkend 75-min', 'tab:cyan')
    return ('other', 'VM off — downtime consistent with neither policy regime',
            f'observed downtime {down_h:.1f}h (policy-inconsistent)', 'tab:gray')


def _legacy_cap_check(filename, file_size):
    """load_solutions (FV2-P D1604): refuse a headerless file whose WIDEST admissible width holds > MAX_RECORDS."""
    _ws = [w for w in (68, 64, 32) if file_size % w == 0]
    if _ws and file_size // _ws[0] > MAX_RECORDS:
        raise ValueError("%s is a legacy headerless file of at least %d records (%d bytes each), more "
                         "than MAX_RECORDS=%d; only format v1 is read with bounded memory -- convert it "
                         "to format v1 first" % (filename, file_size // _ws[0], _ws[0], MAX_RECORDS))


def compute_features(solutions):
    """Convert each solution to a 32-element feature vector (pair index at each position).
    Vectorized: builds a 64x64 lookup table, then indexes into it."""
    kw_pairs = [(KW[i], KW[i+1]) for i in range(0, 64, 2)]

    # Build lookup: pair_lookup[lo][hi] = pair_index
    pair_lookup = np.full((64, 64), -1, dtype=np.int8)
    for i, (a, b) in enumerate(kw_pairs):
        lo, hi = min(a, b), max(a, b)
        pair_lookup[lo, hi] = i

    # Extract lo/hi pairs for all solutions at once
    even = solutions[:, 0::2]  # shape: (n, 32) — first element of each pair
    odd = solutions[:, 1::2]   # shape: (n, 32) — second element of each pair
    lo = np.minimum(even, odd)
    hi = np.maximum(even, odd)

    # Vectorized lookup
    features = pair_lookup[lo, hi]
    return features

def compute_edit_distances(features, kw_features):
    """Edit distance = number of positions where pair differs from King Wen."""
    return np.sum(features != kw_features, axis=1)

def compute_complement_distances(solutions):
    """Complement distance (x64) for each solution. Vectorized."""
    n = len(solutions)
    # Build position arrays: pos[i, v] = position of hexagram v in solution i
    # Solutions are canonical pairs (lo, hi), so we work with the 64-byte representation
    # Each byte is a hexagram value (0-63), positions 0-63
    pos = np.zeros((n, 64), dtype=np.int32)
    for j in range(64):
        vals = solutions[:, j].astype(np.int32)
        # For each solution, pos[val] = j
        np.put_along_axis(pos, vals.reshape(-1, 1), j, axis=1)

    # Compute sum of |pos[v] - pos[v^63]| for all v where v != v^63
    total = np.zeros(n, dtype=np.int64)
    for v in range(64):
        comp = v ^ 63
        if comp > v:  # count each pair once, multiply by 2
            total += np.abs(pos[:, v] - pos[:, comp])
    total *= 2  # symmetric: |pos[v]-pos[comp]| counted once, need both directions
    return total

def compute_position2_pairs(features):
    """Which pair is at position 2 (first variable position)."""
    return features[:, 1]  # 0-indexed

def compute_adjacency_satisfaction(features):
    """Check C6/C7 adjacency constraints. Vectorized."""
    kw_pairs = [(KW[i], KW[i+1]) for i in range(0, 64, 2)]
    def pidx(x, y):
        lo, hi = min(x, y), max(x, y)
        for i, (a, b) in enumerate(kw_pairs):
            if min(a, b) == lo and max(a, b) == hi:
                return i
        return -1

    c6a = pidx(KW[52], KW[53])
    c6b = pidx(KW[54], KW[55])
    c7a = pidx(KW[48], KW[49])
    c7b = pidx(KW[50], KW[51])

    c6 = (features[:, 26] == c6a) & (features[:, 27] == c6b)
    c7 = (features[:, 24] == c7a) & (features[:, 25] == c7b)
    return c6.astype(np.int8) + c7.astype(np.int8)

def find_king_wen(features):
    """Find King Wen's index in the solution set. Vectorized."""
    kw_features = np.arange(32, dtype=np.int8)
    matches = np.all(features == kw_features, axis=1)
    indices = np.where(matches)[0]
    return int(indices[0]) if len(indices) > 0 else -1

def project_pca(features, n_components=2):
    """PCA projection to 2D. Covariance matrix is 32x32 regardless of how many
    solutions are loaded, so this runs in seconds. The projection (matrix multiply) is
    O(n) but numpy-vectorized. PCA uses every record LOADED (at most MAX_RECORDS, a
    reservoir sample of a larger file); plotting subsamples again afterward (see MAX_PLOT_POINTS)."""
    mean = np.mean(features.astype(np.float64), axis=0)
    centered = features.astype(np.float64) - mean
    cov = np.cov(centered.T)
    eigenvalues, eigenvectors = np.linalg.eigh(cov)
    idx = np.argsort(eigenvalues)[::-1]
    sel = idx[:n_components]
    eigenvectors = eigenvectors[:, sel]
    projected = centered @ eigenvectors
    total_var = float(np.sum(eigenvalues))
    var_explained = (eigenvalues[sel] / total_var) if total_var else np.zeros(n_components)
    return projected, var_explained

def subsample_indices(n, max_points, kw_idx=-1):
    """Generate subsample indices, always including King Wen if present."""
    if n <= max_points:
        return np.arange(n)
    rng = np.random.default_rng(42)  # reproducible
    idx = rng.choice(n, size=max_points, replace=False)
    if kw_idx >= 0 and kw_idx not in idx:
        idx[0] = kw_idx  # ensure KW is included
    return np.sort(idx)

def generate_plots(solutions, features, projected, kw_idx, var_explained=None):
    """Generate all four visualization PNGs and SVGs."""
    import matplotlib
    matplotlib.use('Agg')
    import matplotlib.pyplot as plt

    # Axis labels carry the % of total variance each principal component captures,
    # so a reader can see how much structure the 2D projection actually preserves.
    pc1lab = f'PC1 ({var_explained[0]*100:.1f}% of variance)' if var_explained is not None else 'PC1'
    pc2lab = f'PC2 ({var_explained[1]*100:.1f}% of variance)' if var_explained is not None else 'PC2'

    n = len(features)
    sub_idx = subsample_indices(n, MAX_PLOT_POINTS, kw_idx)
    sub_kw_idx = -1
    if kw_idx >= 0:
        sub_kw_idx = int(np.searchsorted(sub_idx, kw_idx))
        if sub_kw_idx >= len(sub_idx) or sub_idx[sub_kw_idx] != kw_idx:
            sub_kw_idx = -1

    x = projected[sub_idx, 0]
    y = projected[sub_idx, 1]
    n_plotted = len(sub_idx)

    if n > MAX_PLOT_POINTS:
        print(f"  Subsampling {n:,} -> {n_plotted:,} points for plots (PCA used all {n:,})")

    def save_plot(colors, cmap, title, filename, colorbar_label=None,
                  categorical=False, alpha=0.3, size=1):
        fig, ax = plt.subplots(figsize=(12, 10), dpi=150)
        scatter = ax.scatter(x, y, c=colors, cmap=cmap, s=size, alpha=alpha,
                           edgecolors='none', rasterized=True)
        if sub_kw_idx >= 0:
            ax.scatter([x[sub_kw_idx]], [y[sub_kw_idx]], c='gold', s=100,
                      edgecolors='black', linewidths=2, zorder=10, marker='*',
                      label='King Wen')
            ax.legend(fontsize=12, loc='upper right')
        if colorbar_label and not categorical:
            cb = plt.colorbar(scatter, ax=ax, shrink=0.8)
            cb.set_label(colorbar_label, fontsize=12)
        if TOTAL_RECORDS_IN_FILE is not None and TOTAL_RECORDS_IN_FILE > n:
            subtitle = (f"({n:,} solutions subsampled from {TOTAL_RECORDS_IN_FILE:,} "
                        f"canonical records, seed=42"
                        + (f"; {n_plotted:,} plotted" if n > MAX_PLOT_POINTS else "")
                        + ")")
        else:
            subtitle = f"({n:,} solutions" + (f", {n_plotted:,} plotted" if n > MAX_PLOT_POINTS else "") + ")"
        ax.set_title(f"{title}\n{subtitle}", fontsize=14)
        ax.set_xlabel(pc1lab, fontsize=12)
        ax.set_ylabel(pc2lab, fontsize=12)
        ax.set_facecolor('#f8f8f8')
        fig.tight_layout()
        fig.savefig(filename + '.png', dpi=150, bbox_inches='tight')
        fig.savefig(filename + '.svg', bbox_inches='tight')
        plt.close(fig)
        print(f"  Saved {filename}.png and {filename}.svg")

    print("\nGenerating visualizations...")

    # 1. Edit distance from King Wen
    kw_features = np.arange(32, dtype=np.int8)
    edit_dists = compute_edit_distances(features[sub_idx], kw_features)
    save_plot(edit_dists, 'RdYlBu_r',
              'King Wen Solution Space — Edit Distance',
              'viz_edit_distance',
              colorbar_label='Pair positions different from King Wen')

    # 2. Complement distance
    print("  Computing complement distances...")
    comp_dists = compute_complement_distances(solutions[sub_idx])
    save_plot(comp_dists, 'viridis',
              'King Wen Solution Space — Complement Distance',
              'viz_complement_dist',
              colorbar_label='Complement distance (x64)')

    # 3. Position 2 clusters
    pos2 = compute_position2_pairs(features[sub_idx])
    n_unique = len(np.unique(pos2))
    save_plot(pos2, 'tab20' if n_unique <= 20 else 'hsv',
              f'King Wen Solution Space — Pair at Position 2 ({n_unique} clusters)',
              'viz_position2_cluster',
              categorical=True)

    # 4. C6/C7 adjacency satisfaction
    # Build legend with proxy artists so legend markers are readable —
    # plot dots use s=1/alpha=0.3 which renders as invisible legend swatches.
    from matplotlib.lines import Line2D
    adj = compute_adjacency_satisfaction(features[sub_idx])
    fig, ax = plt.subplots(figsize=(12, 10), dpi=150)
    legend_handles = []
    for val, color, label in [(0, '#d32f2f', 'Neither C6 nor C7'),
                               (1, '#fbc02d', 'One of C6/C7'),
                               (2, '#388e3c', 'Both C6 + C7')]:
        mask = adj == val
        ax.scatter(x[mask], y[mask], c=color, s=1, alpha=0.3,
                  edgecolors='none', rasterized=True)
        legend_handles.append(Line2D([0], [0], marker='o', linestyle='none',
                                     markerfacecolor=color, markeredgecolor='none',
                                     markersize=10, label=f'{label} ({mask.sum():,} of {n_plotted:,} plotted)'))
    if sub_kw_idx >= 0:
        ax.scatter([x[sub_kw_idx]], [y[sub_kw_idx]], c='gold', s=100,
                  edgecolors='black', linewidths=2, zorder=10, marker='*')
        legend_handles.append(Line2D([0], [0], marker='*', linestyle='none',
                                     markerfacecolor='gold', markeredgecolor='black',
                                     markeredgewidth=1, markersize=14, label='King Wen'))
    ax.legend(handles=legend_handles, fontsize=10, loc='upper right')
    if TOTAL_RECORDS_IN_FILE is not None and TOTAL_RECORDS_IN_FILE > n:
        subtitle = (f"({n:,} solutions subsampled from {TOTAL_RECORDS_IN_FILE:,} "
                    f"canonical records, seed=42"
                    + (f"; {n_plotted:,} plotted" if n > MAX_PLOT_POINTS else "")
                    + ")")
    else:
        subtitle = f"({n:,} solutions" + (f", {n_plotted:,} plotted" if n > MAX_PLOT_POINTS else "") + ")"
    ax.set_title(f'King Wen Solution Space — Adjacency Constraint Satisfaction\n{subtitle}', fontsize=14)
    ax.set_xlabel(pc1lab, fontsize=12)
    ax.set_ylabel(pc2lab, fontsize=12)
    ax.set_facecolor('#f8f8f8')
    fig.tight_layout()
    fig.savefig('viz_adjacency.png', dpi=150, bbox_inches='tight')
    fig.savefig('viz_adjacency.svg', bbox_inches='tight')
    plt.close(fig)
    print("  Saved viz_adjacency.png and viz_adjacency.svg")

def _telemetry_cumulative(raw, resume, keyed):
    """Cumulative compute-T from per-session heartbeat counters (plot_telemetry; G5a, Codex F04-019#6).

    `raw` is each sample's compute_T (NaN = none), `resume` its resume_seq. With `keyed`, sessions are
    the resume_seq runs: within one the counter only grows, so a sample is taken at the least value
    from it to the session's end (a stale pre-restart heartbeat is ignored), and each session banks its
    last value. Without resume_seq, a drop of more than 1T marks a restart, as before."""
    out = [float('nan')] * len(raw)
    eff = list(raw)
    if keyed:
        tail = {}
        for i in range(len(raw) - 1, -1, -1):
            c = raw[i]
            if c != c:
                continue
            t = tail.get(resume[i])
            tail[resume[i]] = eff[i] = c if t is None else min(c, t)
    off = 0.0; prev = None; cmax = 0.0; sess = None
    for i in range(len(raw)):
        c = eff[i]
        if c != c:
            continue
        if keyed:
            if sess is not None and resume[i] != sess:       # a new session: bank the last one's total
                off += prev
            sess = resume[i]
        elif prev is not None and c < prev - 1.0:          # heartbeat reset (dropped >1T nodes)
            off += prev
        prev = c
        cum = max(off + c, cmax)                            # cumulative compute is monotonic
        cmax = cum
        out[i] = cum
    return out


def _telemetry_down(secs, resume, keyed, gap_sec=900.0):
    """[i] = True when the interval before sample i is VM downtime (plot_telemetry; G5a, Codex
    F04-019#7). A gap longer than gap_sec is downtime only when, with resume_seq recorded, a resume
    boundary falls across it; a gap inside one session is missing telemetry, not an eviction."""
    return [i > 0 and secs[i] - secs[i - 1] > gap_sec and (not keyed or resume[i] != resume[i - 1])
            for i in range(len(secs))]


def plot_telemetry(csv_path, outdir='.'):
    """Operational campaign-telemetry plots from campaign_telemetry_sampler.sh CSV.

    Produces (1) a time-course multi-panel (throughput / cpu-freq / cells / compute-progress /
    IOPS / disk-util+iowait) with eviction-resume boundaries marked, and (2) per-resume whisker
    (box) plots of throughput and cpu-freq. Intended for the 560T re-run (and future canonical
    campaigns). PNGs are written to outdir — point that OUTSIDE the git repo for transient
    operator review; at archive time it can target the run's committed viz/ dir.

    This is infra/operational plotting (not solution-space science); it shares this file only
    because matplotlib already lives here and the single-file rule sanctions viz/visualize.py
    as the project's plotting home. It does not touch solve.c / the canonical (sha-neutral)."""
    import os
    import csv as _csv
    from datetime import datetime, timezone, timedelta
    import matplotlib
    matplotlib.use('Agg')
    import matplotlib.pyplot as plt

    with open(csv_path) as f:
        rows = list(_csv.DictReader(f))
    if not rows:
        print("plot_telemetry: no rows in", csv_path); return

    def num(r, k):
        try: return float(r.get(k, 'NA'))
        except (ValueError, TypeError): return float('nan')
    def tparse(s):
        return datetime.strptime(s, '%Y-%m-%dT%H:%M:%SZ').replace(tzinfo=timezone.utc)

    # Display guard: the sampler computes disk_util_peak with integer bash math, so sub-1% utilisation
    # truncates peak to 0 and it can read BELOW the (float) average — logically impossible. Peak is by
    # definition ≥ average; clamp for display. (Root-cause fix is in campaign_telemetry_sampler.sh.)
    for _r in rows:
        try:
            _a = float(_r.get('disk_util_pct', 'nan')); _p = float(_r.get('disk_util_peak_pct', 'nan'))
            if _a == _a and _p == _p and _p < _a:
                _r['disk_util_peak_pct'] = _r['disk_util_pct']
        except (ValueError, TypeError):
            pass

    def col(k): return [num(r, k) for r in rows]
    # Drop leading pre-heartbeat warm-up rows (the first telemetry tick fires the instant enum launches,
    # before solve.c's first "…M/s" heartbeat, so throughput/compute_T/pct are NA → the rate/progress
    # lines would start a sample to the right, looking like a gap). Trim them so every line starts flush;
    # this matches the sampler's first-emit skip used by later campaigns. cells/cpu-freq are unaffected.
    t0 = tparse(rows[0]['utc'])      # G5a (Codex F04-019#8): the LAUNCH sample, taken before the trim below
    while len(rows) > 1 and num(rows[0], 'throughput_M_s') != num(rows[0], 'throughput_M_s'):
        rows.pop(0)
    secs = [(tparse(r['utc']) - t0).total_seconds() for r in rows]
    hrs = [s / 3600.0 for s in secs]
    resume = [int(num(r, 'resume_seq')) if num(r, 'resume_seq') == num(r, 'resume_seq') else 0 for r in rows]
    bnds = [hrs[i] for i in range(1, len(rows)) if resume[i] != resume[i - 1]]  # eviction/resume points
    # Display guard: the FIRST sample after each (re)start (row 0 + each resume boundary) had its
    # diskstats delta measured over only the ~5s prime→emit window, so avg_queue is a spurious spike
    # (e.g. ~662 vs ~0 everywhere else). NaN it for display. (Sampler now skips this row going forward.)
    for i in range(len(rows)):
        if i == 0 or resume[i] != resume[i - 1]:
            rows[i]['avg_queue'] = 'nan'

    # Reconstruct CUMULATIVE compute-T across per-resume heartbeat resets. solve.c's global node
    # counter restarts in each resumed process, so the parsed compute_T collapses to ~0 after a resume
    # (it then counts only THIS session's nodes). Detect each large drop (>1e12 nodes = a reset) and
    # carry the pre-reset value forward as an offset, so the panel shows true cumulative progress —
    # matching cells_scanned (which is filesystem-cumulative and unaffected). pct_complete is recomputed
    # from the cumulative. [Found 2026-06-24; root-cause carry-forward fix belongs in the sampler.]
    # G5a (Codex F04-019#6): sessions are keyed by resume_seq when the column is present. The 1T-drop
    # rule missed a restart that had done less than 1T, and a stale pre-restart heartbeat read inside the
    # next session was added to the offset a second time. Within a session the counter only grows, so a
    # sample is taken at the least value from it to the session's end (a stale higher value is ignored),
    # and each session adds its own last value to the offset. Without resume_seq the 1T-drop rule stays.
    _keyed = any(num(r, 'resume_seq') == num(r, 'resume_seq') for r in rows)
    for _r, _v in zip(rows, _telemetry_cumulative([num(r, 'compute_T') for r in rows], resume, _keyed)):
        if _v == _v:
            _r['compute_T'] = repr(_v)                       # cumulative; pct recomputed after target_T

    # Bridge SHORT interior telemetry gaps (a few samples where solve.c's heartbeat wasn't in the log
    # tail at sample time → NA, while the enum kept running — cells_scanned is continuous). Linearly
    # interpolate interior NA for the rate/progress series so the line is continuous; only bridge gaps
    # < 1h (never the multi-hour eviction downtime, which series() renders as 0/flat anyway).
    def _bridge(key, max_gap_s=3600):
        v = [num(r, key) for r in rows]; n = len(v); i = 0
        while i < n:
            if v[i] != v[i]:                                 # NaN run start
                j = i
                while j < n and v[j] != v[j]:
                    j += 1
                if i > 0 and j < n and (secs[j] - secs[i - 1]) <= max_gap_s:
                    v0, v1, t0_, t1_ = v[i - 1], v[j], secs[i - 1], secs[j]
                    for k in range(i, j):
                        f = (secs[k] - t0_) / (t1_ - t0_) if t1_ > t0_ else 0
                        rows[k][key] = repr(v0 + (v1 - v0) * f)
                i = j
            else:
                i += 1
    _bridge('throughput_M_s'); _bridge('compute_T')          # pct recomputed from compute_T after target_T
    segs = sorted(set(resume))
    os.makedirs(outdir, exist_ok=True)
    host0 = rows[0].get('host', '?')

    # Hardware/context for subtitles — from an optional sidecar telemetry_meta.txt (key=value, next to
    # the CSV), overridable by VIZ_* env vars, falling back to CSV-derived host/device. Lets the campaign
    # explain WHY load≈vCPU-count, why iowait is low (fast SSD), and the CPU-clock regime — without
    # hardcoding hardware into a generic tool. Keys: vm, disk, cpu.
    _meta = {}
    _mp = os.path.join(os.path.dirname(os.path.abspath(csv_path)), 'telemetry_meta.txt')
    if os.path.exists(_mp):
        for _ln in open(_mp):
            if '=' in _ln and not _ln.lstrip().startswith('#'):
                _k, _v = _ln.split('=', 1); _meta[_k.strip()] = _v.strip()
    def _m(k): return os.environ.get('VIZ_' + k.upper()) or _meta.get(k, '')
    last_dev = rows[-1].get('prem_dev', '') if rows else ''
    VM = _m('vm') or f'host {host0}'
    DISK = _m('disk') or (f'dev {last_dev}' if last_dev else '')
    CPU = _m('cpu')
    sub_io  = ' · '.join(x for x in [VM, (f'writes → {DISK}' if DISK else '')] if x)   # load≈vCPU; iowait↔disk
    sub_cpu = ' · '.join(x for x in [VM, (f'CPU {CPU}' if CPU else '')] if x)           # informs CPU-freq panel
    sub_vm  = VM

    # Q-898 (2026-09-28; Codex VIZ F26): the CPU-frequency panel's note was one fixed string --
    # "128 cores", "~2.6 GHz base clock", "~1 sample in 9 here", "NOT throttling" -- facts of one
    # campaign's host typed into a generic renderer. The hardware facts now come from
    # telemetry_meta.txt (cores=, cpu_base_mhz=; VIZ_CORES / VIZ_CPU_BASE_MHZ override), the sample
    # fraction is counted from this CSV, and no cause is asserted: the plot does not establish one.
    CORES, BASE = _m('cores'), _m('cpu_base_mhz')
    _fmin = [v for v in col('cpu_freq_min_mhz') if v == v]
    cpu_note = (f'avg = mean across all {CORES} cores (telemetry_meta.txt).' if CORES else
                'avg = mean across all cores (core count not recorded: cores= in telemetry_meta.txt).')
    cpu_note += '  "min core" = the single slowest core (raw),\none instantaneous reading per sample.'
    if BASE and _fmin:
        try:
            _b = float(BASE)
            cpu_note += (f'  {sum(1 for v in _fmin if v <= _b)} of {len(_fmin)} samples read a min core at or'
                         f'\nbelow the {_b:,.0f} MHz base clock (cpu_base_mhz, telemetry_meta.txt).')
        except ValueError:
            cpu_note += f'\ncpu_base_mhz={BASE!r} in telemetry_meta.txt is not a number; no base-clock count.'
    cpu_note += '\nLow-frequency readings; their cause is not established by this plot.'

    # Downtime gaps: consecutive samples separated by >> the 5-min sample cadence mean the VM was
    # OFF (Spot eviction / deallocation) — there is NO data in that interval. We must NOT connect a
    # straight line across it. Rate/activity metrics are drawn dropping to 0 (no work happened);
    # cumulative/level metrics hold their last value flat (progress paused, not lost). The interval
    # is shaded. Without a resume_seq column gap detection is time-based alone (see _down below).
    GAP_SEC = 900.0   # 3× the 300s cadence
    # G5a (Codex F04-019#7, F12-022#11): a gap alone is missing telemetry, not proof the VM was off. With
    # resume_seq present, a gap is downtime only when a resume boundary falls across it; a gap inside one
    # session is a sampler interruption and is drawn as missing data (no zeros, no band, no eviction).
    _downs = _telemetry_down(secs, resume, _keyed, GAP_SEC)
    def _down(i):
        return _downs[i]
    gaps_h = [(secs[i - 1] / 3600.0, secs[i] / 3600.0)
              for i in range(1, len(secs)) if _down(i)]
    RATE_KEYS = {'throughput_M_s', 'cpu_freq_avg_mhz', 'cpu_freq_min_mhz', 'iops_read', 'iops_write',
                 'rd_mbps', 'wr_mbps', 'disk_util_pct', 'disk_util_peak_pct', 'iowait_pct',
                 'avg_queue', 'load1'}

    def series(k):
        """(X, Y) in hours with downtime rendered honestly: rate metrics drop to 0 across each gap,
        cumulative/level metrics hold the last pre-gap value flat. No straight interpolation."""
        y = col(k); rate = k in RATE_KEYS; X = []; Y = []
        eps = 1e-6
        for i in range(len(rows)):
            if i > 0 and _down(i):
                fill = 0.0 if rate else y[i - 1]
                X.append(hrs[i - 1] + eps); Y.append(fill)   # drop/hold at gap start
                X.append(hrs[i] - eps);     Y.append(fill)   # …across the downtime…
            elif i > 0 and secs[i] - secs[i - 1] > GAP_SEC:  # a telemetry gap inside a session: no data
                X.append(hrs[i - 1] + eps); Y.append(float('nan'))
            X.append(hrs[i]); Y.append(y[i])                 # real sample
        return X, Y

    def shade_gaps(ax):
        # Shade every downtime span; do NOT put it in the per-panel legend (it's explained once in
        # the figure title, so it appears consistently on ALL panels, not just multi-series ones).
        for a, b in gaps_h:
            ax.axvspan(a, b, color='0.82', alpha=0.6, zorder=0, label='_nolegend_')
    gap_note = '; grey = VM off (eviction)' if gaps_h else ''

    # Derived reference levels + a thousands-separator y-formatter (commas for big values, keep
    # small decimals readable).
    from matplotlib.ticker import FuncFormatter
    def _yfmt(x, _):
        return f'{x:,.0f}' if abs(x) >= 100 else f'{x:,.3g}'
    YFMT = FuncFormatter(_yfmt)
    TOTAL = 158364                                          # depth-3 cell count (target)
    # Derive the node-budget target from the FIRST segment only (compute_T there is unaffected by the
    # cumulative reconstruction / heartbeat resets, so compute_T/pct is a clean ratio ≈ target_T).
    _seg0 = resume[0] if resume else 0
    _tt = [num(r, 'compute_T') / num(r, 'pct_complete') * 100.0
           for r, rs in zip(rows, resume)
           if rs == _seg0 and num(r, 'pct_complete') == num(r, 'pct_complete') and num(r, 'pct_complete') > 0
           and num(r, 'compute_T') == num(r, 'compute_T')]
    target_T = float(np.median(_tt)) if _tt else None       # node budget in ×10¹² (≈560 for 560T)
    # Now recompute pct_complete from the reconstructed CUMULATIVE compute_T (was heartbeat-reset).
    if target_T:
        for r in rows:
            _c = num(r, 'compute_T')
            if _c == _c:
                r['pct_complete'] = repr(_c / target_T * 100.0)
    _tp = [v for v in col('throughput_M_s') if v == v and v > 0]
    mean_tp = float(np.mean(_tp)) if _tp else None
    # active-enum hours = elapsed minus cumulative downtime (so an eviction's flat-hold can't deflate
    # the rate fit). Built once; used by the ETA projection.
    _cum = 0.0; active_h = []
    for i in range(len(hrs)):
        if i > 0 and _down(i):
            _cum += (secs[i] - secs[i - 1]) / 3600.0
        active_h.append(hrs[i] - _cum)
    downtime_h = _cum

    def mark_evictions(ax):
        """Red octagon (stop) at each eviction + green dot (go) at each resume, at the top of the axes —
        drawn on EVERY panel that shows the grey band. Explained in the figure title (not the legend,
        so the legend stays data-series only). No vertical lines (they'd sit on the band edge, invisible)."""
        top = ax.get_ylim()[1]
        for a, b in gaps_h:
            ax.plot(a, top, marker='8', color='tab:red', ms=10, ls='none', clip_on=False, zorder=5)
            ax.plot(b, top, marker='>', color='tab:green', ms=10, ls='none', clip_on=False, zorder=5)

    def eviction_key(ax):
        """A horizontal key strip just above `ax` using the ACTUAL coloured shapes (red octagon =
        eviction, grey patch = VM off, green ▶ = resume) — a plain title can't colour/shape sub-text.
        Preserves any existing (data-series) legend on the axes."""
        if not gaps_h:
            return
        from matplotlib.lines import Line2D
        from matplotlib.patches import Patch
        prev = ax.get_legend()
        h = [Line2D([0], [0], marker='8', color='tab:red', ls='none', ms=11),
             Patch(facecolor='0.82', edgecolor='none', alpha=0.6),
             Line2D([0], [0], marker='>', color='tab:green', ls='none', ms=11)]
        ax.legend(handles=h, labels=['= eviction', '= VM off', '= resume'], loc='lower center',
                  bbox_to_anchor=(0.5, 1.005), ncol=3, frameon=False, fontsize=9,
                  handletextpad=0.2, columnspacing=1.6, handlelength=2.2, handleheight=1.4)
        if prev is not None:
            ax.add_artist(prev)               # re-attach the data-series legend

    # --- Completion detection: the moment all TOTAL cells were scanned (enumeration finished).
    # Primary signal = first sample whose cells_scanned reaches the full cell target. The pipeline
    # may also pass VIZ_COMPLETE_HR (elapsed hours) at archive time if the sampler was killed before
    # capturing the final sample. complete_hr stays None for an in-flight run → markers are no-ops.
    _csa = col('cells_scanned')
    _ci = next((i for i, c in enumerate(_csa) if c == c and c >= TOTAL), None)
    # Q-898 (2026-09-28; Codex VIZ A4-22): VIZ_COMPLETE_HR alone used to print "✓ ENUMERATION
    # COMPLETE / 158,364/158,364 cells" -- a cell count the telemetry never observed -- even over a
    # CSV whose cells_scanned read 0. An operator-supplied time is now labelled as one, carries no
    # cell count, and is recorded in index.html; the measured label needs a sample that reached TOTAL.
    _env_chr = os.environ.get('VIZ_COMPLETE_HR')
    complete_src = None
    if _env_chr:
        complete_hr = float(_env_chr); complete_src = 'operator'
    elif _ci is not None:
        complete_hr = hrs[_ci]; complete_src = 'telemetry'
    else:
        complete_hr = None
    complete_dt = (t0 + timedelta(hours=complete_hr)) if complete_hr is not None else None
    complete_wall = complete_hr                                  # elapsed wall hours since launch
    complete_active = active_h[_ci] if _ci is not None else (
        (complete_hr - downtime_h) if complete_hr is not None else None)

    def mark_completion(ax, label=True):
        """Bold green vertical line (+ optional boxed label) at the instant enumeration COMPLETED
        (all 158,364 cells scanned). Drawn on every elapsed-hours plot so the finish is unambiguous —
        otherwise the trailing edge of an in-flight run and a finished run look identical, and on the
        eviction timeline a finish is indistinguishable from a VM-off gap. No-op until the run completes."""
        if complete_hr is None:
            return
        ax.axvline(complete_hr, color='#2ca02c', lw=2.2, ls='-', zorder=6)
        if label:
            _wtxt = f' · wall {complete_wall:.1f}h' if complete_wall is not None else ''
            _head = (f'✓ ENUMERATION COMPLETE\n{TOTAL:,}/{TOTAL:,} cells' if complete_src == 'telemetry' else
                     'COMPLETION TIME SUPPLIED BY OPERATOR (VIZ_COMPLETE_HR)\nfinal cell count not observed in telemetry')
            ax.annotate(f'{_head}{_wtxt}\n'
                        f'{complete_dt:%Y-%m-%d %H:%MZ}',
                        xy=(complete_hr, 0.5), xycoords=('data', 'axes fraction'),
                        xytext=(-7, 0), textcoords='offset points', ha='right', va='center',
                        fontsize=7.5, color='#176317', fontweight='bold', zorder=7,
                        bbox=dict(boxstyle='round,pad=0.3', fc='#eafbea', ec='#2ca02c', lw=1.1))

    manifest = []  # (filename, title, description) for index.html

    def timecourse(fname, title, desc, panels, subtitle=''):
        n = len(panels)
        fig, axes = plt.subplots(n, 1, figsize=(13, 2.5 * n), sharex=True)
        if n == 1: axes = [axes]
        for ax, p in zip(axes, panels):
            keys, ylabel, labels = p[0], p[1], p[2]
            refs = p[3] if len(p) > 3 else []   # optional [(value, label), …] dotted reference lines
            note = p[4] if len(p) > 4 else ''   # optional small in-panel explanatory note
            shade_gaps(ax)
            for k, lab in zip(keys, labels):
                X, Y = series(k)
                ax.plot(X, Y, lw=1.2, label=lab)
            for rv, rl in refs:
                if rv is not None: ax.axhline(rv, color='0.45', ls=':', lw=1.0, label=rl)
            ax.set_ylabel(ylabel, fontsize=9); ax.grid(alpha=0.3)
            ax.yaxis.set_major_formatter(YFMT)
            mark_evictions(ax)                                # octagon/▶ on every panel (key in title)
            mark_completion(ax, label=(ax is axes[0]))        # green ✓ line (label on top panel only)
            if len(keys) > 1 or refs:
                ax.legend(loc='upper left', fontsize=8)
            if note:
                ax.text(0.012, 0.04, note, transform=ax.transAxes, fontsize=6.5,
                        color='0.40', va='bottom', ha='left',
                        bbox=dict(boxstyle='round', fc='white', ec='0.8', alpha=0.75))
        axes[-1].set_xlabel('elapsed hours since launch')
        _ttl = f'{title} — {host0} — {len(rows)} samples' + (f'\n{subtitle}' if subtitle else '')
        axes[0].set_title(_ttl, fontsize=11, pad=(42 if subtitle else 26))
        eviction_key(axes[0])                                # coloured-shape key in the title area
        fig.savefig(os.path.join(outdir, fname), dpi=140, bbox_inches='tight'); plt.close(fig)
        manifest.append((fname, title, desc))

    # (1) compute & progress time-course
    timecourse('tc_compute.png', 'Compute & progress',
        'Throughput = the depth-3 DFS ENUMERATION RATE: millions of search-tree nodes visited per '
        'second, summed over all worker threads — this is search speed, NOT solutions/sec (most '
        'branches are pruned and valid orderings are rare). CPU freq avg/min across cores. '
        'Cells: a "cell" is one depth-3 sub-branch — the King Wen search space split by fixing the '
        'first three (pair, orientation) choices (pair1,orient1,pair2,orient2,pair3,orient3); there '
        'are 158,364 such cells, each enumerated independently, and "with-solutions" counts those that '
        'yielded ≥1 valid ordering (most yield none). Progress (% of the target node budget) and '
        'compute-T (×10¹² nodes cumulative) vs elapsed hours.',
        [(('throughput_M_s',), 'Throughput (M nodes/s)', ('throughput',),
            [(mean_tp, f'mean {mean_tp:,.0f}')] if mean_tp else []),
         (('cpu_freq_avg_mhz', 'cpu_freq_min_mhz'), 'CPU freq (MHz)', ('avg (all cores)', 'min core'), [],
            cpu_note),
         (('cells_scanned', 'cells_with_solutions'), 'Cells (depth-3 sub-branches)', ('scanned', 'with-solutions'),
            [(TOTAL, f'target {TOTAL:,}')]),
         (('pct_complete',), 'Progress (% target)', ('pct',), [(100, 'target 100%')]),
         (('compute_T',), 'compute-T (×10¹²)', ('compute_T',),
            [(target_T, f'target {target_T:,.0f}T')] if target_T else [])],
        subtitle=sub_cpu)

    # (2) disk I/O & system-health time-course (the previously-unplotted columns)
    timecourse('tc_io_system.png', 'Disk I/O & system health',
        'IOPS read/write, disk bandwidth MB/s read/write, disk utilisation avg + in-tick peak, '
        'iowait %, disk average queue depth, 1-min load average, and available memory (GB) vs elapsed hours.',
        [(('iops_read', 'iops_write'), 'IOPS', ('read', 'write')),
         (('rd_mbps', 'wr_mbps'), 'Disk MB/s', ('read', 'write')),
         (('disk_util_pct', 'disk_util_peak_pct'), 'Disk util %', ('avg', 'peak')),
         (('iowait_pct',), 'iowait %', ('iowait',)),
         (('avg_queue',), 'Disk avg queue', ('queue',)),
         (('load1',), 'Load avg (1m)', ('load1',)),
         (('mem_avail_gb',), 'Mem avail (GB)', ('mem',))],
        subtitle=sub_io)

    # (3) per-resume whiskers — 5 metrics
    wkeys = [('throughput_M_s', 'Throughput (M nodes/s)'), ('cpu_freq_avg_mhz', 'CPU freq avg (MHz)'),
             ('iops_read', 'IOPS read'), ('iowait_pct', 'iowait %'), ('disk_util_pct', 'disk util %')]
    figw, axsw = plt.subplots(1, len(wkeys), figsize=(3.6 * len(wkeys), 5.4))
    if len(wkeys) == 1: axsw = [axsw]
    for ax, (key, ttl) in zip(axsw, wkeys):
        data = []
        for s in segs:
            vals = [num(r, key) for r, rs in zip(rows, resume) if rs == s and num(r, key) == num(r, key)]
            data.append(vals if vals else [float('nan')])
        ax.boxplot(data, showmeans=True, whis=1.5)            # Q-897: the whisker rule, stated (and captioned)
        _cnt = [sum(1 for rs in resume if rs == s) for s in segs]
        ax.set_xticks(range(1, len(segs) + 1))
        # single-line + vertical so the (n=…) counts never overwrite each other, even with many resume segments
        ax.set_xticklabels([f'r{s} (n={c})' for s, c in zip(segs, _cnt)],
                           fontsize=7, rotation=90, ha='center', va='top')
        ax.set_title(ttl, fontsize=10); ax.set_xlabel('resume seg'); ax.grid(alpha=0.3)
    figw.suptitle(f'Per-resume distributions ({len(segs)} segment(s); each Spot resume = a segment)'
                  + (f'\n{sub_vm}' if sub_vm else ''), fontsize=11)
    figw.subplots_adjust(top=0.80)                            # room for the 2-line suptitle above column titles
    figw.savefig(os.path.join(outdir, 'per_resume_whiskers.png'), dpi=140, bbox_inches='tight'); plt.close(figw)
    manifest.append(('per_resume_whiskers.png', 'Per-resume distributions',
        'Box-and-whisker of throughput, CPU-freq, IOPS-read, iowait, and disk-util grouped by resume '
        'segment (boot-id keyed; each Spot eviction-resume opens a segment). Box = quartiles, line = median, '
        'triangle = mean, whiskers = the furthest points within 1.5 × IQR of the box (matplotlib default), '
        'circles = points beyond. Compares distributions across segments; the time-course panels show warmup.'))

    # (4) ETA projection: cells_scanned vs time, rate fit over ACTIVE-ENUM hours (downtime excluded)
    # so an eviction's flat-hold doesn't deflate the rate. Projection drawn from the last sample
    # forward at the true rate (assuming no further downtime).
    cs = col('cells_scanned')
    fit = [(a, c) for a, c in zip(active_h, cs) if c == c and c > 0]
    fige, axe = plt.subplots(figsize=(12, 6))
    shade_gaps(axe)
    Xc, Yc = series('cells_scanned')                       # holds flat across downtime (cumulative)
    axe.plot(Xc, Yc, '-', lw=1, color='tab:blue', label='cells scanned')
    axe.plot(hrs, cs, 'o', ms=3, color='tab:blue')         # markers on real samples only
    axe.axhline(TOTAL, color='gray', ls=':', label=f'target {TOTAL:,}')
    eta_txt = 'insufficient data for ETA'
    if len(fit) >= 2:
        xa = np.array([p[0] for p in fit]); ya = np.array([p[1] for p in fit])
        k = max(2, len(fit) // 2)                          # fit recent half on ACTIVE hours
        m, b = np.polyfit(xa[-k:], ya[-k:], 1)             # cells per ACTIVE hour
        if m > 0:
            x_last, y_last = hrs[-1], cs[-1]
            rem = (TOTAL - y_last) / m                      # active hours remaining (≈ wall, continuous from now)
            x_eta = x_last + rem
            axe.plot([x_last, x_eta], [y_last, TOTAL], '--', color='tab:green', lw=1.4,
                     label=f'active rate {m:,.0f} cells/h')
            axe.plot([x_eta], [TOTAL], '*', color='tab:red', ms=16)
            eta_dt = t0 + timedelta(hours=x_eta)
            eta_txt = (f'~{rem:.1f}h active remaining (~{rem/24:.1f}d), ETA {eta_dt:%Y-%m-%d %H:%MZ} '
                       f'· {downtime_h:.1f}h downtime so far (excluded from rate; future evictions push ETA right)')
    mark_evictions(axe)                                      # octagon/▶ markers (key in title)
    mark_completion(axe)                                     # green ✓ line at actual completion
    axe.set_xlabel('elapsed hours'); axe.set_ylabel('cells scanned'); axe.grid(alpha=0.3)
    axe.yaxis.set_major_formatter(YFMT)
    axe.legend(loc='lower right', fontsize=9)
    axe.set_title(f'ETA projection — {eta_txt}' + (f'\n{sub_vm}' if sub_vm else ''), fontsize=9, pad=22)
    eviction_key(axe)                                        # coloured-shape key in the title area
    fige.savefig(os.path.join(outdir, 'eta_projection.png'), dpi=140, bbox_inches='tight'); plt.close(fige)
    manifest.append(('eta_projection.png', 'ETA projection',
        'Cells scanned vs elapsed hours. The rate is fit over ACTIVE-ENUM hours (eviction downtime '
        'excluded) so a flat-held gap cannot deflate it; the green line projects from the latest sample '
        'to the 158,364-cell target (red star). Grey = downtime; ETA assumes no further evictions.'))

    # (5) throughput vs cpu-freq scatter (color = elapsed time) — throttle impact
    tp = col('throughput_M_s'); cf = col('cpu_freq_avg_mhz')
    xs = [c for c, t in zip(cf, tp) if c == c and t == t]
    ys = [t for c, t in zip(cf, tp) if c == c and t == t]
    cz = [h for h, c, t in zip(hrs, cf, tp) if c == c and t == t]
    figs2, axsc = plt.subplots(figsize=(9, 7))
    corr_txt = ''
    if xs:
        sc = axsc.scatter(xs, ys, c=cz, cmap='viridis', s=22)
        figs2.colorbar(sc, ax=axsc, label='elapsed hours')
        if len(xs) >= 3:
            ax_ = np.array(xs); ay_ = np.array(ys)
            mm, bb = np.polyfit(ax_, ay_, 1)
            xr = np.array([ax_.min(), ax_.max()])
            axsc.plot(xr, mm * xr + bb, '--', color='tab:red', lw=1.3,
                      label=f'fit {mm:.2f} (M/s)/MHz')
            r = float(np.corrcoef(ax_, ay_)[0, 1]); corr_txt = f' · r={r:.2f}'
            axsc.legend(loc='lower right', fontsize=9)
            imin = int(ax_.argmin())                        # Q-897: the argmin is all this knows about the point
            axsc.annotate('lowest observed CPU frequency', (ax_[imin], ay_[imin]),
                          textcoords='offset points', xytext=(12, -4), fontsize=8,
                          arrowprops=dict(arrowstyle='->', lw=0.7, color='0.4'))
    axsc.set_xlabel('CPU freq avg (MHz)'); axsc.set_ylabel('Throughput (M nodes/s)'); axsc.grid(alpha=0.3)
    axsc.set_title(f'Throughput vs CPU-freq (color = time){corr_txt}' + (f'\n{sub_cpu}' if sub_cpu else ''), fontsize=11)
    figs2.savefig(os.path.join(outdir, 'throughput_vs_cpufreq.png'), dpi=140, bbox_inches='tight'); plt.close(figs2)
    manifest.append(('throughput_vs_cpufreq.png', 'Throughput vs CPU-freq',
        'Scatter of throughput against CPU-freq, colored by elapsed time. The line is a descriptive linear '
        'fit and r its correlation; the plot does not identify the cause of any association.'))

    # (6) eviction timeline — one horizontal bar per eviction, placed at its real time on the
    # elapsed-hours axis, spanning the downtime (VM off); annotated "<Xh> off → recovered <Ym>".
    # Reads directly as when/how-long/recovery and scales naturally as evictions accumulate.
    if gaps_h:
        steady = float(np.median(_tp)) if _tp else float('nan')
        thr = 0.95 * steady
        evs = []   # (start_h, end_h, seg, downtime_h, recovery_min)
        for i in range(1, len(rows)):
            if _down(i):
                seg = resume[i]; recov = float('nan')
                for j in range(i, len(rows)):
                    if resume[j] != seg:
                        break
                    v = num(rows[j], 'throughput_M_s')
                    if v == v and v >= thr:
                        recov = (secs[j] - secs[i]) / 60.0; break
                evs.append((hrs[i - 1], hrs[i], seg, hrs[i] - hrs[i - 1], recov))
        figr, axr = plt.subplots(figsize=(13, max(3.4, 0.8 * len(evs) + 2.6)))
        # Classify each downtime by the relaunch-POLICY REGIME it fell under, from the eviction's
        # wall-clock in Pacific (the policy is defined in PT; PT = UTC-7 / PDT for this campaign). This is
        # what explains the bar LENGTHS — the operator's first question: weekday-daytime evictions are
        # DEFERRED to 18:01 PT (long bar, by design), off-hours/weekend ones use a 75-min retry (sliver).
        PT = timezone(timedelta(hours=-7))
        def _regime(a_h, b_h):
            return _eviction_regime(t0 + timedelta(hours=a_h), t0 + timedelta(hours=b_h))
        # Light weekend (PT Sat/Sun) backdrop so each eviction reads against the calendar.
        _xmax = hrs[-1] * 1.30
        _day = t0.astimezone(PT).replace(hour=0, minute=0, second=0, microsecond=0)
        _wk_done = False
        while True:
            _hs = (_day.astimezone(timezone.utc) - t0).total_seconds() / 3600.0
            if _hs > _xmax:
                break
            if _day.weekday() >= 5:                          # Sat(5)/Sun(6) PT
                _a = max(0.0, _hs); _b = min(_xmax, _hs + 24.0)
                if _b > _a:
                    axr.axvspan(_a, _b, color='tab:blue', alpha=0.06, zorder=0,
                                label=('weekend (PT)' if not _wk_done else '_nolegend_'))
                    _wk_done = True
            _day = _day + timedelta(days=1)
        _seen = set()
        for idx, (a, b, seg, dh, rc) in enumerate(evs):
            rk, rleg, rtag, rcol = _regime(a, b)
            axr.barh(idx, b - a, left=a, height=0.5, color=rcol, alpha=0.5,
                     label=(rleg if rk not in _seen else '_nolegend_')); _seen.add(rk)
            if rc == rc and rc > 0:                          # visible warmup, if any
                axr.barh(idx, rc / 60.0, left=b, height=0.5, color='tab:orange',
                         label='throughput recovery' if idx == 0 else '_nolegend_')
            axr.plot(a, idx, marker='8', color='tab:red', ms=11, ls='none', zorder=3,
                     label='eviction (VM deallocated)' if idx == 0 else '_nolegend_')  # octagon = stop
            axr.plot(b, idx, marker='>', color='tab:green', ms=10, ls='none', zorder=3,
                     label='resume (→full speed)' if idx == 0 else '_nolegend_')
            rec_s = 'instant' if (rc == rc and rc == 0) else (f'{rc:.0f}m' if rc == rc else 'n/a')
            axr.text(b + 0.4, idx, f'{dh:.1f}h off · {rtag} → recovered {rec_s}', va='center', fontsize=9)
        axr.set_yticks(range(len(evs))); axr.set_yticklabels([f'eviction {k+1} (r{e[2]})' for k, e in enumerate(evs)])
        axr.set_xlabel('elapsed hours since launch'); axr.set_xlim(0, _xmax)
        mark_completion(axr)                                  # green ✓ line marking enumeration finish
        axr.invert_yaxis(); axr.grid(alpha=0.3, axis='x')
        axr.set_title(f'Eviction timeline — {len(evs)} eviction(s); bar = VM-off span, COLORED BY RELAUNCH-POLICY '
                      f'REGIME (steady≈{steady:,.0f} M/s, recovery = time back to ≥95%)'
                      + (f'\n{sub_vm}' if sub_vm else ''), fontsize=11)
        axr.legend(loc='upper right', fontsize=8, ncol=2)
        POLICY = ('Bar colour = the relaunch policy the observed resume is consistent with: M–F 06:00–18:00 PT eviction → '
                  'defer relaunch to 18:01 PT (long purple bar); M–F off-hours + Sat/Sun → 75-min retry (short cyan bar); '
                  'gray = consistent with neither. Light-blue background = weekend (PT).')
        figr.subplots_adjust(bottom=0.30)                    # room for xlabel + policy footnote
        figr.text(0.5, 0.04, POLICY, ha='center', va='bottom', fontsize=8, color='0.35')
        figr.savefig(os.path.join(outdir, 'eviction_recovery.png'), dpi=140); plt.close(figr)
        manifest.append(('eviction_recovery.png', 'Eviction timeline',
            'One horizontal bar per Spot eviction at its real time on the elapsed-hours axis, spanning the VM-off '
            'downtime and COLORED BY RELAUNCH-POLICY REGIME: purple = weekday-daytime eviction deferred to 18:01 PT '
            '(long by design), cyan = off-hours/weekend 75-min retry (short), gray = an observed downtime consistent '
            'with neither regime (labelled policy-inconsistent). Light-blue background marks weekends (PT). '
            'A green <span style="color:#2ca02c">&#9654;</span> marks resume; label gives downtime + minutes to recover to ≥95% steady throughput ("instant" = first '
            'sample). Directly answers why some VM-off blocks are ~10h and others ~75min. Appears once evictions occur.'))

    # index.html — loads every figure in the manifest with its description; scp the whole outdir to view.
    last = rows[-1]
    gen = datetime.now(timezone.utc).strftime('%Y-%m-%dT%H:%M:%SZ')
    ovr = (f' with VIZ_COMPLETE_HR={_env_chr} (completion time supplied by operator; final cell count not '
           f'observed in telemetry)' if complete_src == 'operator' else '')
    # Descriptive alt text per figure = title + first caption sentence, with any inline HTML
    # (e.g. the green ▶ span) stripped so it doesn't leak into the alt attribute.
    import re as _re
    def _alt(t, d):
        first = _re.split(r'(?<=\.)\s', d, 1)[0]
        first = _re.sub(r'<[^>]+>', '', first).strip()
        return f'{t} — {first}' if first else t
    cards = "\n".join(
        f'<section><h2>{t}</h2><p>{d}</p><img src="{f}" alt="{_alt(t, d)}"></section>'
        for f, t, d in manifest)
    html = f"""<!doctype html><html><head><meta charset="utf-8">
<title>Campaign telemetry — {host0}</title><style>
body{{font-family:system-ui,sans-serif;max-width:1200px;margin:24px auto;padding:0 16px;color:#222}}
img{{max-width:100%;border:1px solid #ccc;border-radius:4px}}
section{{margin:28px 0}} h1{{margin-bottom:4px}} .meta{{color:#666;font-size:14px}}
code{{background:#f4f4f4;padding:1px 4px;border-radius:3px}}</style></head><body>
<h1>Campaign telemetry{(" — %.0fT" % target_T) if target_T else ""}</h1>
<p class="meta">host {host0} &middot; {len(rows)} samples &middot; {len(segs)} resume segment(s) &middot;
{len(bnds)} eviction(s) &middot; latest: compute_T={last.get('compute_T','?')} pct={last.get('pct_complete','?')}%
throughput={last.get('throughput_M_s','?')}M/s cpu_freq={last.get('cpu_freq_avg_mhz','?')}MHz
&middot; generated {gen}</p>
{cards}
<p class="meta">Generated by <code>visualize.py --telemetry</code>{ovr}. Archived output, committed with its run; the source telemetry CSV is not distributed.</p>
</body></html>"""
    with open(os.path.join(outdir, 'index.html'), 'w') as f:
        f.write(html)

    print("wrote %d figures + index.html to %s (%d samples, %d resume segment(s), %d eviction(s))"
          % (len(manifest), outdir, len(rows), len(segs), len(bnds)))


def main():
    args = sys.argv[1:]
    if args and args[0] == '--telemetry':
        csv_path = args[1] if len(args) > 1 else 'telemetry.csv'
        outdir = args[2] if len(args) > 2 else '.'
        plot_telemetry(csv_path, outdir)
        return
    filename = args[0] if args else 'solutions.bin'

    print("Loading solutions...")
    try:
        solutions = load_solutions(filename)
    except ValueError as e:                     # Q-898: a refused input is a named ERROR and rc 1
        print(f"ERROR: {e}", file=sys.stderr)
        sys.exit(1)
    if len(solutions) < 2:                      # 0 or 1 record drew eight figures labelled "nan% of variance"
        print(f"ERROR: {filename} holds {len(solutions)} record(s); a 2D projection needs at least 2",
              file=sys.stderr)
        sys.exit(1)

    print("Computing features (pair index at each position)...")
    features = compute_features(solutions)

    print("Finding King Wen...")
    kw_idx = find_king_wen(features)
    if kw_idx >= 0:
        print(f"  King Wen found at index {kw_idx}")
    else:
        print("  King Wen not found in solution set")

    print("Running PCA projection to 2D...")
    projected, var_explained = project_pca(features)
    print(f"  Projected {len(features):,} solutions to 2D "
          f"(PC1 {var_explained[0]*100:.1f}% / PC2 {var_explained[1]*100:.1f}% of variance)")

    generate_plots(solutions, features, projected, kw_idx, var_explained)

    print(f"\nDone. Generated 8 files (4 PNG + 4 SVG).")

if __name__ == "__main__":
    main()
