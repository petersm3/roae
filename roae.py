#!/usr/bin/env python3
# https://github.com/petersm3/roae
# Developed with AI assistance (Claude, Anthropic)
# ATTRIBUTION NOTE (operator directive 2026-07-03): externally-sourced rules and observations implemented
# anywhere in this file carry credit at the implementation site; the master ledger is
# documentation/CITATIONS.md. Never present a literature-derived rule as a ROAE discovery.

import argparse
import cmath
import hashlib
import json
import math
import os
import random
import sys
import time
import unicodedata

# Global seed for reproducible results. When set via --seed, each analysis
# section re-seeds the RNG with (seed + section_salt) so results are identical
# regardless of which sections run or in what order. When None, the RNG is
# not re-seeded and results vary between runs (Python's default behavior).
_global_seed = None

def _reseed(salt):
    """Re-seed the RNG for a specific analysis section.

    Each section gets a deterministic seed derived from the global seed plus
    a unique salt, ensuring identical results regardless of execution order.
    Called at the start of every function that uses random numbers.
    Does nothing if no global seed was set (random/non-reproducible mode).
    """
    if _global_seed is not None:
        random.seed(_global_seed + salt)

# SEED PROVENANCE, emitted INTO the report artifacts (2026-09-04). example/ is
# now shipped as one FIXED seeded draw rather than a fresh unseeded sample every
# time, so every number in it is one specific draw and a reader holding the file
# has to be able to tell that from the file alone. The line is generated, never
# hand-written: example/README.md is a byte-copy of example/report.md and
# doc_gates.sh GATE 8 enforces that byte-identity, so a hand-added provenance
# note in the artifact would BE the hand-edit the gate exists to refuse.
# Unseeded runs print nothing, which is the honest signal that the figures moved.
def _seed_note():
    """One-line seed provenance, or None when the run drew unseeded."""
    if _global_seed is None:
        return None
    return ("Seeded run: --seed %d. The randomized sections are one fixed draw under this seed, not a fresh sample, except the three trigram-section "
            "nulls (change rates, pure-hexagram placement, Eight Palaces), which always draw from a fixed internal seed, 42." % _global_seed)  # D896 / CX-36V-E

# Reverse the bit order of a 6-bit value, equivalent to flipping a hexagram
# upside down (180-degree rotation). Each hexagram has 6 lines (bits), so
# reversing maps bit 0 to bit 5, bit 1 to bit 4, etc.
# Example: 0b010001 (䷂) reversed becomes 0b100010 (䷃)
def reverse_6bit(n):
    return (
        ((n >> 0) & 1) << 5 |
        ((n >> 1) & 1) << 4 |
        ((n >> 2) & 1) << 3 |
        ((n >> 3) & 1) << 2 |
        ((n >> 4) & 1) << 1 |
        ((n >> 5) & 1) << 0
    )

# Count the number of bits that differ between two 6-bit values (popcount of XOR)
def bit_diff(a, b):
    return bin(a ^ b).count("1")

# Unicode hexagram characters in King Wen sequence order (1–64)
# https://en.wikipedia.org/wiki/King_Wen_sequence#Structure_of_the_sequence
unicode_hexagrams = [
    "䷀", "䷁", "䷂", "䷃", "䷄", "䷅", "䷆", "䷇",
    "䷈", "䷉", "䷊", "䷋", "䷌", "䷍", "䷎", "䷏",
    "䷐", "䷑", "䷒", "䷓", "䷔", "䷕", "䷖", "䷗",
    "䷘", "䷙", "䷚", "䷛", "䷜", "䷝", "䷞", "䷟",
    "䷠", "䷡", "䷢", "䷣", "䷤", "䷥", "䷦", "䷧",
    "䷨", "䷩", "䷪", "䷫", "䷬", "䷭", "䷮", "䷯",
    "䷰", "䷱", "䷲", "䷳", "䷴", "䷵", "䷶", "䷷",
    "䷸", "䷹", "䷺", "䷻", "䷼", "䷽", "䷾", "䷿",
]

# Each hexagram encoded as a 6-bit integer where each bit represents one line:
# 1 = solid (yang), 0 = broken (yin). Bit 0 is the bottom line, bit 5 the top.
# Values follow the King Wen sequence. Matches OEIS A102241 (convention: bit 0 = bottom)
binary_hexagrams = [
    0b111111, 0b000000, 0b010001, 0b100010,  # ䷀ ䷁ ䷂ ䷃
    0b010111, 0b111010, 0b000010, 0b010000,  # ䷄ ䷅ ䷆ ䷇
    0b110111, 0b111011, 0b000111, 0b111000,  # ䷈ ䷉ ䷊ ䷋
    0b111101, 0b101111, 0b000100, 0b001000,  # ䷌ ䷍ ䷎ ䷏
    0b011001, 0b100110, 0b000011, 0b110000,  # ䷐ ䷑ ䷒ ䷓
    0b101001, 0b100101, 0b100000, 0b000001,  # ䷔ ䷕ ䷖ ䷗
    0b111001, 0b100111, 0b100001, 0b011110,  # ䷘ ䷙ ䷚ ䷛
    0b010010, 0b101101, 0b011100, 0b001110,  # ䷜ ䷝ ䷞ ䷟
    0b111100, 0b001111, 0b101000, 0b000101,  # ䷠ ䷡ ䷢ ䷣
    0b110101, 0b101011, 0b010100, 0b001010,  # ䷤ ䷥ ䷦ ䷧
    0b100011, 0b110001, 0b011111, 0b111110,  # ䷨ ䷩ ䷪ ䷫
    0b011000, 0b000110, 0b011010, 0b010110,  # ䷬ ䷭ ䷮ ䷯
    0b011101, 0b101110, 0b001001, 0b100100,  # ䷰ ䷱ ䷲ ䷳
    0b110100, 0b001011, 0b001101, 0b101100,  # ䷴ ䷵ ䷶ ䷷
    0b110110, 0b011011, 0b110010, 0b010011,  # ䷸ ䷹ ䷺ ䷻
    0b110011, 0b001100, 0b010101, 0b101010,  # ䷼ ䷽ ䷾ ䷿
]

# Hexagram labels are DERIVED from the two trigrams, not translated.
# 2026-08-27: this held the 64 Wilhelm/Baynes English titles, a Princeton University Press
# translation under copyright. They were decorative -- no result in this project depends on a
# hexagram's English name -- so they are gone rather than replaced with another translation.
# The label below is our own description of the structure, composed from the eight standard
# trigram glosses already in `trigram_names`; upper x lower = 64 distinct pairs, so it
# identifies each hexagram uniquely. Defined after upper_trigram/lower_trigram, below.

# The 8 trigrams (3-bit components), keyed by their binary value.
# Each hexagram is composed of an upper trigram (bits 3–5) and a lower trigram (bits 0–2).
# https://en.wikipedia.org/wiki/Bagua
trigram_names = {
    0b111: ("☰", "Qian",  "Heaven"),
    0b000: ("☷", "Kun",   "Earth"),
    0b001: ("☳", "Zhen",  "Thunder"),
    0b010: ("☵", "Kan",   "Water"),
    0b011: ("☱", "Dui",   "Lake"),
    0b100: ("☶", "Gen",   "Mountain"),
    0b101: ("☲", "Li",    "Fire"),
    0b110: ("☴", "Xun",   "Wind"),
}

# Fu Xi (binary/natural) ordering: hexagrams ordered by their binary value 0–63.
# This is the "mathematical" ordering, unlike King Wen which is the traditional one.
# https://en.wikipedia.org/wiki/King_Wen_sequence#Fu_Xi_sequence
fuxi_order = list(range(64))  # Binary values 0–63 in natural order. Reading: bit 0 (bottom line, 初爻) is the units digit, so the list runs Kun -> Qian (坤 复 师 临 ...); Shao Yong's 横图 reads the top line as the units digit and runs Qian -> Kun (乾 夬 大有 大壮 ...), i.e. this list line-reversed and order-reversed. Consecutive Hamming distances are identical on both (Q-990).

# Mawangdui ordering: an alternative ancient sequence found on silk manuscripts
# in the Mawangdui tomb (168 BCE). Upper trigrams cycle through Qian, Gen, Kan,
# Zhen, Kun, Dui, Li, Xun (eight octets, one per upper trigram); within each
# octet the lower trigram cycles Qian, Kun, Gen, Dui, Kan, Li, Zhen, Xun with
# the octet's own trigram promoted to first (each octet opens with the pure
# doubled hexagram). Represented as King Wen index (0-based) for each position.
# Source: Shaughnessy, The Origin and Early Development of the Zhou Changes
# (Brill, 2022), Table 11.2; concordant with Cook 2006 (full 64-table) and
# Shaughnessy 1996. Anchors: Qian 1st, Kun 33rd, Jiji (#63) 22nd, Weiji
# (#64) 54th. Corrected 2026-07-05 — the previous array (2026-04-06) had
# correct octet membership but wrong octet order and wrong within-octet
# order; caught by cross-checking Shaughnessy 2022 Table 11.2. Checked by name, 2026-10-09, against the 1984 primary tables too (CITATIONS.md #yu1984, #zhang1984, #hanzhongmin1984), the earliest prose statements of this rule in our holdings (Zhang's promotion step in his table only), and against the editio princeps (#shiwen1984) and Liu 1985 (#liudajun1985); prior art, not ours.
mawangdui_kw_indices = [
     0, 11, 32,  9,  5, 12, 24, 43,  # Qian upper
    51, 25, 22, 40,  3, 21, 26, 17,  # Gen upper
    28,  4,  7, 38, 59, 62,  2, 47,  # Kan upper
    50, 33, 15, 61, 53, 39, 54, 31,  # Zhen upper
     1, 10, 14, 18,  6, 35, 23, 45,  # Kun upper
    57, 42, 44, 30, 46, 48, 16, 27,  # Dui upper
    29, 13, 34, 55, 37, 63, 20, 49,  # Li upper
    56,  8, 19, 52, 60, 58, 36, 41,  # Xun upper
]

# Module-level lookup: binary value -> King Wen 0-based index
VAL_TO_POS = {}

# Spark line characters for visualizing difference values 0–6
SPARK = " ▁▂▃▅▆█"

# Build the value-to-position lookup
for _i, _b in enumerate(binary_hexagrams):
    VAL_TO_POS[_b] = _i

# ANSI color codes
COLOR_RESET = "\033[0m"
COLOR_YANG = "\033[91m"   # red for solid/yang lines
COLOR_YIN = "\033[94m"    # blue for broken/yin lines
COLOR_REVERSE = "\033[92m"  # green for reverse pairs
COLOR_INVERSE = "\033[93m"  # yellow for inverse pairs
COLOR_BOLD = "\033[1m"
COLOR_DIM = "\033[2m"

def upper_trigram(val):
    return (val >> 3) & 0b111

def lower_trigram(val):
    return val & 0b111

# See the note above the trigram table: derived, not translated. Composed once at import so every
# consumer (--table, --json, --csv, --html, --markdown) reads the same list the old array fed.
hexagram_names = [
    "%s over %s" % (trigram_names[upper_trigram(b)][2], trigram_names[lower_trigram(b)][2])
    for b in binary_hexagrams
]

# Extract the nuclear (inner) hexagram: formed by lines 2-3-4 (lower nuclear
# trigram) and lines 3-4-5 (upper nuclear trigram), where lines are numbered
# 1–6 from bottom. This gives a 6-bit value from the inner 4 lines.
# https://en.wikipedia.org/wiki/Hexagram_(I_Ching)
def nuclear_hexagram(val):
    # Lines are bits 0–5 (bottom to top). Nuclear uses lines 2,3,4 and 3,4,5
    # (0-indexed: bits 1,2,3 and bits 2,3,4)
    lower_nuc = (val >> 1) & 0b111  # bits 1,2,3
    upper_nuc = (val >> 2) & 0b111  # bits 2,3,4
    return (upper_nuc << 3) | lower_nuc

def display_width(s):
    """Calculate terminal display width, accounting for wide Unicode characters.
    Hexagram (U+4DC0–U+4DFF) and misc symbol characters are treated as wide
    since most terminals render them at double width."""
    w = 0
    for c in s:
        cp = ord(c)
        eaw = unicodedata.east_asian_width(c)
        if eaw in ('W', 'F'):
            w += 2
        elif 0x4DC0 <= cp <= 0x4DFF:  # I Ching hexagram symbols
            w += 2
        elif 0x2600 <= cp <= 0x26FF:  # Misc symbols (includes ☰☱☲☳☴☵☶☷)
            w += 2
        else:
            w += 1
    return w

def pad(s, width):
    """Pad a string with spaces to a target display width."""
    return s + ' ' * (width - display_width(s))

def trigram_label(t):
    _, pinyin, meaning = trigram_names[t]
    return f"{pinyin} {meaning}"

def progress_bar(current, total, label="", width=30):
    """Print an in-place progress bar to stderr."""
    pct = current / total
    filled = int(width * pct)
    bar = "#" * filled + "-" * (width - filled)
    display = f"\r  {label + ': ' if label else ''}[{bar}] {pct*100:5.1f}%"
    sys.stderr.write(display)
    sys.stderr.flush()
    if current >= total:
        sys.stderr.write("\n")
        sys.stderr.flush()

# Look up the King Wen sequence position (1–64) for a given binary value
def binary_to_kw_position(val):
    pos = VAL_TO_POS.get(val)
    return pos + 1 if pos is not None else None

def colorize_binary(val, use_color):
    """Render a 6-bit value as a colored binary string."""
    if not use_color:
        return bin(val)[2:].zfill(6)
    bits = bin(val)[2:].zfill(6)
    result = ""
    for ch in bits:
        if ch == '1':
            result += COLOR_YANG + ch + COLOR_RESET
        else:
            result += COLOR_YIN + ch + COLOR_RESET
    return result

# ---------------------------------------------------------------------------

def print_header():
    print("---")
    print("Received Order Analysis Engine")
    print("of the King Wen sequence including")
    print("observations by Terence McKenna")
    # https://en.wikipedia.org/wiki/Terence_McKenna#Novelty_theory_and_Timewave_Zero
    _note = _seed_note()
    if _note:
        print(_note)
    print("---")

def print_table(use_color=False):
    print("---")
    print("Hexagram reference table")
    print("Each hexagram is a stack of 6 lines, either solid (1/yang) or broken (0/yin).")
    print("The 'binary' column encodes these 6 lines as bits (bottom line = rightmost bit).")
    print("Each hexagram is also composed of two 3-line trigrams: an upper and a lower.")
    print("There are 8 possible trigrams (Heaven, Earth, Thunder, Water, Mountain, Wind,")
    print("Fire, Lake), giving 8x8 = 64 possible hexagrams.")
    print("---")
    # The Hex column is SIX display cells, not five: U+4DC0-U+4DFF are East Asian
    # Wide and occupy two cells while len() counts one. display_width()/pad() were
    # written for exactly this in 58a38dbc (2026-04-06) and then never called --
    # dead code for five months, while the rows hardcoded three spaces against a
    # five-cell header. Header and separator now match the rows at six.
    print("Pos | Hex  | Binary | Upper          | Lower          | Name")
    print("----|------|--------|----------------|----------------|----")
    for i in range(64):
        b = binary_hexagrams[i]
        upper = upper_trigram(b)
        lower = lower_trigram(b)
        bits = colorize_binary(b, use_color) if use_color else bin(b)[2:].zfill(6)
        _, up, um = trigram_names[upper]
        _, lp, lm = trigram_names[lower]
        print(f"{i+1:02}  | {pad(unicode_hexagrams[i], 4)} | {bits} | "
              f"{up:<5}{um:<9} | {lp:<5}{lm:<9} | "
              f"{hexagram_names[i]}")

def print_pairs(use_color=False):
    print("---")
    print("Reverse vs. Inverse pair analysis")
    print("The 64 hexagrams are traditionally grouped into 32 pairs (1-2, 3-4, ..., 63-64).")
    print("For each pair, we test two relationships:")
    print("  Reverse: flip the hexagram upside down (read the lines top-to-bottom instead of")
    print("           bottom-to-top). If the second hexagram upside-down equals the first,")
    print("           they are a reverse pair.")
    print("  Inverse: toggle every line (solid becomes broken, broken becomes solid).")
    print("           If toggling all lines of one hexagram gives the other, they are inverse.\n"  "  A pair that is both is counted once, as Reverse, so the Inverse count below\n  is of pairs that are inverse but not reverse.")  # D887 / CX-36V-E
    print("Key finding: EVERY pair in the King Wen sequence is one or the other — none are")
    print("unrelated. This perfect pairing structure is unlikely to occur by chance.")
    print("---")
    reverse_count = 0
    inverse_count = 0
    neither_count = 0; both_pairs = []  # D887 / CX-36V-E: reverse AND inverse, counted as Reverse below
    total_count = len(binary_hexagrams) // 2

    for index in range(0, 64, 2):
        print(str(index+1).zfill(2) + " ", end="")
        # Check if flipping the second hexagram upside down yields the first
        if binary_hexagrams[index] == reverse_6bit(binary_hexagrams[index+1]):
            reverse_count += 1; both_pairs += [f"{index+1}-{index+2}"] if binary_hexagrams[index] == binary_hexagrams[index+1] ^ 0b111111 else []
            print(unicode_hexagrams[index], end="")
            label = f"{COLOR_REVERSE} Reverse {COLOR_RESET}" if use_color else " Reverse "
            print(label, end="")
        # Check if toggling all lines (XOR 0b111111) of the second yields the first
        elif binary_hexagrams[index] == binary_hexagrams[index+1] ^ 0b111111:
            inverse_count += 1
            print(unicode_hexagrams[index], end="")
            label = f"{COLOR_INVERSE} Inverse {COLOR_RESET}" if use_color else " Inverse "
            print(label, end="")
        else:
            neither_count += 1
            print(unicode_hexagrams[index], end="")
            print(" IS NOT A REVERSE OR INVERSE ", end="")

        print(str(index+2).zfill(2) + " ", end="")
        print(unicode_hexagrams[index+1])

    print("---")
    print(f"Reverse count pairs: {reverse_count:02}/{total_count} ({reverse_count/total_count*100}%)")
    print(f"Inverse count pairs: {inverse_count:02}/{total_count} ({inverse_count/total_count*100}%)")
    print(f"Neither count pairs: {neither_count:02}/{total_count} ({neither_count/total_count*100}%)\nReverse pairs that are also inverse: {len(both_pairs)} ({', '.join(both_pairs)}); the inverse relation, taken by itself, holds for {inverse_count + len(both_pairs)} pairs.")

def compute_diffs(wrap=False):
    """Compute the number of line changes between consecutive hexagrams."""
    limit = 64 if wrap else 63
    diffs = []
    for i in range(limit):
        diffs.append(bit_diff(binary_hexagrams[i], binary_hexagrams[(i+1) % 64]))
    return diffs

def print_wave(order=1, wrap=False):
    print("---")
    print("First order of difference (the 'wave')")
    print("For each consecutive pair of hexagrams, count how many of the 6 lines change.")
    print("This produces a sequence of values from 0 (identical) to 6 (every line flipped).")
    print("The resulting 'wave' is central to analysis of the King Wen sequence.")
    print("Key observation (McKenna & McKenna, The Invisible Landscape, 1975): the value 5 never appears — no consecutive hexagrams")
    print("differ by exactly 5 lines. The value 0 also never appears (no duplicates).")
    if wrap:
        print("(Including the 64->1 wrap-around transition to complete the cycle.)")
    print("---")

    diffs = compute_diffs(wrap=wrap)
    limit = len(diffs)

    # Tally of how many times each difference count (0–6) occurs
    diff_array = [0] * 7
    for i in range(limit):
        j = (i + 1) % 64
        print(f"{i+1:02} {unicode_hexagrams[i]} to {j+1:02} {unicode_hexagrams[j]} "
              f"difference {diffs[i]} {'*'*diffs[i]}")
        diff_array[diffs[i]] += 1

    print("---")
    # Summary: how often each difference count (0–6 line changes) occurs.
    # Notable findings:
    #   0 changes: 0 — no consecutive hexagrams are identical (expected)
    #   5 changes: 0 — McKenna's observation (McKenna & McKenna, The Invisible Landscape, 1975); this never occurs in the sequence,
    #                   which is statistically unlikely for a random ordering
    for n in range(7):
        print(f"{n} line changes total {diff_array[n]}")

    # Compact spark line visualization of the wave
    spark_line = "".join(SPARK[d] for d in diffs)
    print(f"\nSpark line: {spark_line}")

    # Wald-Wolfowitz runs test for randomness of the wave (Wald & Wolfowitz 1940,
    # Ann. Math. Statist. 11(2): 147-162 — see documentation/CITATIONS.md#wald-wolfowitz1940)
    median_d = sorted(diffs)[len(diffs) // 2]
    binary_seq = [1 if d > median_d else 0 for d in diffs if d != median_d]
    n1 = sum(binary_seq)
    n2 = len(binary_seq) - n1
    if n1 > 0 and n2 > 0:
        runs = 1
        for k in range(1, len(binary_seq)):
            if binary_seq[k] != binary_seq[k-1]:
                runs += 1
        expected = 1 + 2 * n1 * n2 / (n1 + n2)
        var = 2 * n1 * n2 * (2 * n1 * n2 - n1 - n2) / ((n1 + n2)**2 * (n1 + n2 - 1))
        z_runs = (runs - expected) / math.sqrt(var) if var > 0 else 0
        print(f"\n--- Wald-Wolfowitz runs test ---")
        print(f"Tests whether the wave values are randomly ordered (vs. clustered or alternating).")
        print(f"Values split at median ({median_d}): {n1} above, {n2} below ({len(diffs)-n1-n2} excluded ties)")
        print(f"Observed runs: {runs}, expected: {expected:.1f}, Z = {z_runs:+.2f}")
        p_runs = 2 * (1 - 0.5 * (1 + math.erf(abs(z_runs) / math.sqrt(2))))
        if abs(z_runs) > 1.96:
            print(f"Significant at 95% level (p = {p_runs:.3f}): the wave shows {'clustering' if z_runs < 0 else 'alternation'}.")
            if p_runs > 0.0018:
                print(f"Note: does not survive Bonferroni correction for 28 tests (threshold p < 0.0018).")
        else:
            print(f"Not significant: no evidence of non-random ordering (p = {p_runs:.3f}).")

    # Higher orders of difference (difference of the difference)
    if order > 1:
        current = diffs
        for o in range(2, order + 1):
            current = [abs(current[i+1] - current[i]) for i in range(len(current) - 1)]
            print(f"\n--- Order {o} of difference ---")
            tally = [0] * 7
            for val in current:
                tally[val] += 1
            for n in range(7):
                if tally[n] > 0:
                    print(f"{n} changes total {tally[n]}")
            spark = "".join(SPARK[min(d, 6)] for d in current)
            print(f"Spark line: {spark}")

def print_trigrams():
    print("---")
    print("Trigram analysis")
    print("Each hexagram is built from two trigrams (3-line figures): an upper and a lower.")
    print("There are 8 possible trigrams. This section counts how often each trigram appears")
    print("in each position, checks how often the upper or lower trigram changes between")
    print("consecutive hexagrams, and shows the full 8x8 transition matrix (which trigram")
    print("follows which). Every trigram appears 8 times in each position, as it must when all 64")
    print("upper/lower combinations are used once (uniform marginals do not by themselves prove that).")
    print("---")

    # Count how often each trigram appears in upper and lower positions
    upper_counts = {}
    lower_counts = {}
    for t in trigram_names:
        upper_counts[t] = 0
        lower_counts[t] = 0

    for b in binary_hexagrams:
        upper_counts[upper_trigram(b)] += 1
        lower_counts[lower_trigram(b)] += 1

    print(f"{'Trigram':<20} Upper  Lower  Total")
    for t in sorted(trigram_names.keys()):
        _, pinyin, meaning = trigram_names[t]
        u = upper_counts[t]
        l = lower_counts[t]
        print(f"{pinyin:<5}{meaning:<14}   {u:2}     {l:2}     {u+l:2}")

    # Consecutive trigram transitions: how often does the upper (or lower)
    # trigram change between consecutive hexagrams?
    print("\n--- Consecutive trigram transitions ---")
    upper_changes = 0
    lower_changes = 0
    for i in range(63):
        if upper_trigram(binary_hexagrams[i]) != upper_trigram(binary_hexagrams[i+1]):
            upper_changes += 1
        if lower_trigram(binary_hexagrams[i]) != lower_trigram(binary_hexagrams[i+1]):
            lower_changes += 1
    print(f"Upper trigram changes: {upper_changes}/63 transitions ({upper_changes/63*100:.1f}%)")
    print(f"Lower trigram changes: {lower_changes}/63 transitions ({lower_changes/63*100:.1f}%)")

    # 8x8 trigram transition matrix: how often each upper trigram follows
    # another upper trigram in consecutive hexagrams (same for lower)
    print("\n--- Upper trigram transition matrix ---")
    print("Rows = from, Columns = to")
    trigram_order = sorted(trigram_names.keys())
    header = "          " + " ".join(f"{trigram_names[t][1]:<5}" for t in trigram_order)
    print(header)
    for t_from in trigram_order:
        row = f"{trigram_names[t_from][1]:<5}     "
        for t_to in trigram_order:
            count = 0
            for i in range(63):
                if upper_trigram(binary_hexagrams[i]) == t_from and \
                   upper_trigram(binary_hexagrams[i+1]) == t_to:
                    count += 1
            row += f"{count:<6}"
        print(row)

    print("\n--- Lower trigram transition matrix ---")
    print("Rows = from, Columns = to")
    print(header)
    for t_from in trigram_order:
        row = f"{trigram_names[t_from][1]:<5}     "
        for t_to in trigram_order:
            count = 0
            for i in range(63):
                if lower_trigram(binary_hexagrams[i]) == t_from and \
                   lower_trigram(binary_hexagrams[i+1]) == t_to:
                    count += 1
            row += f"{count:<6}"
        print(row)

    # ---- Inferential extension (2026-07-03): nulls, placement, nuclear, palaces, symmetry ----
    import random as _rnd
    _rng = _rnd.Random(42)

    print("\n--- Trigram change rates vs null (pair-preserving permutation test) ---")
    print("Null: 10,000 orderings preserving the pair structure (permute pairs + flip orientations),")
    print("the correct baseline per CRITIQUE.md. Statistic: upper/lower trigram change counts.")
    pairs_list = [(binary_hexagrams[2*i], binary_hexagrams[2*i+1]) for i in range(32)]
    def _changes(seq):
        u = sum(1 for i in range(63) if upper_trigram(seq[i]) != upper_trigram(seq[i+1]))
        l = sum(1 for i in range(63) if lower_trigram(seq[i]) != lower_trigram(seq[i+1]))
        return u, l
    kw_u, kw_l = _changes(binary_hexagrams)
    le_u = le_l = 0
    TRIALS = 10000
    for _ in range(TRIALS):
        perm = pairs_list[:]
        _rng.shuffle(perm)
        seq = []
        for a, b in perm:
            if _rng.random() < 0.5: a, b = b, a
            seq += [a, b]
        u, l = _changes(seq)
        if u <= kw_u: le_u += 1
        if l <= kw_l: le_l += 1
    print(f"KW upper changes {kw_u}/63: percentile {le_u/TRIALS*100:.1f} (fraction of null <= KW)")
    print(f"KW lower changes {kw_l}/63: percentile {le_l/TRIALS*100:.1f}")

    print("\n--- Pure (doubled-trigram) hexagram placement ---")
    print("The 8 pure hexagrams (upper == lower trigram). Lai Zhide (1525-1604, via Schulz 1982) observed Kan and Li")
    print("closing both Classics: doubled at 29-30, but 63-64 are Kan/Li MIXED, not pure, so this pure-hexagram count is a proxy, not his observation.")
    pure = [h for h in binary_hexagrams if upper_trigram(h) == lower_trigram(h)]
    pos = {h: i for i, h in enumerate(binary_hexagrams)}
    pure_pos = sorted(pos[h] + 1 for h in pure)
    print(f"Pure hexagram positions (1-based): {pure_pos}")
    kw_stat = sum(1 for h in pure if pos[h] + 1 in (1, 2, 29, 30, 63, 64))
    print(f"Pure hexagrams at Classic ends (positions 1,2,29,30,63,64): {kw_stat} of a possible 6")
    ge = 0
    for _ in range(TRIALS):
        perm = pairs_list[:]
        _rng.shuffle(perm)
        seq = []
        for a, b in perm:
            if _rng.random() < 0.5: a, b = b, a
            seq += [a, b]
        p2 = {h: i for i, h in enumerate(seq)}
        st = sum(1 for h in pure if p2[h] + 1 in (1, 2, 29, 30, 63, 64))
        if st >= kw_stat: ge += 1
    _pp = [upper_trigram(a) == lower_trigram(a) for a, _b in pairs_list]; _m, _need = sum(_pp[1:]), -(-(kw_stat - 2 * _pp[0]) // 2); _num, _den = sum(math.comb(_m, j) * math.comb(31 - _m, 2 - j) for j in range(max(_need, 0), 3)), math.comb(31, 2); _g = math.gcd(_num, _den)  # exact, slot 1-2 held fixed (C4): the other 31 pairs fill slots 29-30 and 63-64 uniformly
    print(f"Null P(>= KW's {kw_stat}) = {ge/TRIALS:.4f}  (pair-preserving null, unconditioned)\nExact P(>= KW's {kw_stat} | C4) = {_num // _g}/{_den // _g} = {_num / _den:.4f}  (the operative value: KW's C4 fixes the pure pair at positions 1-2 by definition, so it is held fixed)")

    print("\n--- Nuclear trigram structure ---")
    print("Nuclear hexagram = lines 2-4 (lower nuclear) + 3-5 (upper nuclear). Classical fact")
    print("(commentary tradition): iterating the nuclear map sends all 64 hexagrams to 16, then")
    print("to a 4-element terminal attractor {0, 21, 42, 63}. CORRECTED 2026-08-01: an earlier")
    print("version called these '4 fixed points', which is false and self-contradicting -- it")
    print("then called two of them 'alternators'. There are exactly TWO fixed points, 0 and 63;")
    print("21 and 42 form a 2-cycle (nuclear(21) = 42, nuclear(42) = 21). The 16/4/4 counts below")
    print("are unaffected.")
    def _nuclear(h):
        lo = (h >> 1) & 7
        hi = (h >> 2) & 7
        return (hi << 3) | lo
    n1 = sorted(set(_nuclear(h) for h in range(64)))
    n2 = sorted(set(_nuclear(h) for h in n1))
    n3 = sorted(set(_nuclear(h) for h in n2))
    print(f"Distinct after 1 application: {len(n1)}; after 2: {len(n2)}; after 3: {len(n3)} -> {n3}")
    kw_nuc_changes = sum(1 for i in range(63)
                         if _nuclear(binary_hexagrams[i]) != _nuclear(binary_hexagrams[i+1]))
    print(f"KW nuclear-hexagram changes along the sequence: {kw_nuc_changes}/63")

    print("\n--- Jing Fang Eight-Palaces rank correlation ---")
    print("Spearman rank correlation between KW positions and Jing Fang's palace ordering")
    print("(the trigram-generated classical alternative; ordering as in solve.c --null-historical).")
    # Jing Fang 8 Palaces generator (c. 77-37 BCE); port of solve.c --null-historical's
    # construction -- a copy of the same palace-order literal, not an independent
    # derivation; tests.py::TestJingFang compares the two literals and anchors the order
    # against Nielsen 2003 Table 2. Palace order Qian->Zhen->Kan->Gen->Kun->Xun->Li->Dui;
    # per palace: origin, worlds 1-5, wandering soul, returning soul.
    jf = []
    for t in (0b111, 0b001, 0b010, 0b100, 0b000, 0b110, 0b101, 0b011):
        jf += [(t << 3) | t, (t << 3) | (t ^ 0b001), (t << 3) | (t ^ 0b011),
               (t << 3) | (t ^ 0b111), ((t ^ 0b001) << 3) | (t ^ 0b111),
               ((t ^ 0b011) << 3) | (t ^ 0b111), ((t ^ 0b010) << 3) | (t ^ 0b111),
               ((t ^ 0b010) << 3) | t]
    if not (len(set(jf)) == 64):
        raise AssertionError("Jing Fang generator must produce all 64 hexagrams")
    r_jf = {h: i for i, h in enumerate(jf)}
    n = 64.0
    d2 = sum((pos[h] - r_jf[h]) ** 2 for h in range(64))
    rho = 1 - 6 * d2 / (n * (n * n - 1))
    # null: rho distribution under the pair-preserving permutation null
    ge_rho = 0
    for _ in range(TRIALS):
        perm = pairs_list[:]
        _rng.shuffle(perm)
        seq = []
        for a, b in perm:
            if _rng.random() < 0.5: a, b = b, a
            seq += [a, b]
        p2 = {h: i for i, h in enumerate(seq)}
        d2n = sum((p2[h] - r_jf[h]) ** 2 for h in range(64))
        rn = 1 - 6 * d2n / (n * (n * n - 1))
        if abs(rn) >= abs(rho): ge_rho += 1
    print(f"Spearman rho = {rho:.4f}; null P(|rho| >= observed) = {ge_rho/TRIALS:.4f} (pair-preserving null)")

    print("\n--- Symmetry group vs the trigram decomposition (ROAE SYMMETRY_SEARCH theorem) ---")
    print("The C1-C5 symmetry group B3 (order 48) acts on LINE positions; reversal maps the upper")
    print("trigram to the reversed lower trigram, so most of the group does NOT preserve the")
    print("upper/lower split. Preserving elements = permutations acting within {0,1,2} and {3,4,5}")
    print("blocks (or swapping them wholesale) that also centralize rev.")
    import itertools as _it
    def _rev_perm(p):
        return tuple(5 - p[5 - i] for i in range(6))
    cnt_split = 0
    for p in _it.permutations(range(6)):
        if _rev_perm(p) != p:
            continue
        blocks_ok = (all(p[i] < 3 for i in range(3)) and all(p[i] >= 3 for i in range(3, 6))) or \
                    (all(p[i] >= 3 for i in range(3)) and all(p[i] < 3 for i in range(3, 6)))
        if blocks_ok:
            cnt_split += 1
    print(f"Split-respecting subgroup order: {cnt_split} of 48 (computed over the rev-centralizer)")

    print("\n--- Methodological note ---")
    print("With ~1 expected observation per cell, the chi-square approximation is")
    print("invalid; exact goodness-of-fit tests exist but were not run here. The")
    print("matrices are descriptive only.")

def print_nuclear():
    """Nuclear hexagram analysis. Each hexagram contains an inner (nuclear)
    hexagram formed by lines 2-3-4 (lower trigram) and 3-4-5 (upper trigram).
    This traces the chain of nuclear derivation for each hexagram."""
    print("---")
    print("Nuclear hexagram analysis")
    print("Every hexagram contains a hidden 'nuclear' hexagram inside it, formed by")
    print("extracting the 4 middle lines (lines 2-3-4-5). Lines 2-3-4 form the lower")
    print("nuclear trigram, and lines 3-4-5 form the upper nuclear trigram (sharing lines")
    print("3 and 4). This creates a chain: each hexagram points to its nuclear hexagram,")
    print("which points to its own nuclear hexagram, and so on until the chain loops.")
    print("These chains reveal deep structural relationships between hexagrams that are")
    print("not obvious from the surface arrangement.")
    print("---")

    # Build a map from binary value to King Wen position
    # Count how often each hexagram appears as a nuclear hexagram
    nuclear_counts = [0] * 64
    for i in range(64):
        nuc_val = nuclear_hexagram(binary_hexagrams[i])
        nuc_pos = VAL_TO_POS[nuc_val]
        nuclear_counts[nuc_pos] += 1

    for i in range(64):
        b = binary_hexagrams[i]
        nuc_val = nuclear_hexagram(b)
        nuc_pos = VAL_TO_POS[nuc_val]
        # Trace the nuclear chain until it reaches a fixed point
        # Trace the nuclear chain until we hit a cycle or fixed point
        chain = [i]
        seen = {i}
        current = nuc_val
        while VAL_TO_POS[current] not in seen:
            pos = VAL_TO_POS[current]
            chain.append(pos)
            seen.add(pos)
            current = nuclear_hexagram(current)
        # Append the cycle-closing element to show where it loops back
        chain.append(VAL_TO_POS[current])
        chain_str = " -> ".join(f"{c+1:02} {unicode_hexagrams[c]}" for c in chain)
        print(f"{i+1:02} {unicode_hexagrams[i]} nuclear: "
              f"{nuc_pos+1:02} {unicode_hexagrams[nuc_pos]}  chain: {chain_str}")

    print("\n--- Nuclear hexagram frequency ---")
    print("How often each hexagram appears as another's nuclear hexagram")
    targets = [(i, nuclear_counts[i]) for i in range(64) if nuclear_counts[i] > 0]
    targets.sort(key=lambda x: -x[1])
    for pos, count in targets:
        print(f"{pos+1:02} {unicode_hexagrams[pos]} {hexagram_names[pos]:<30} appears {count} times")

    # --- Nuclear chain null model ---
    # Nuclear hexagram derivation is a fixed function of binary value, independent
    # of ordering. The chain structure (cycle lengths, number of distinct targets)
    # is the SAME for any permutation of the 64 hexagrams. This is because the
    # nuclear function maps binary values to binary values — it does not depend on
    # position in the sequence. Therefore, the chain properties are not a feature
    # of the King Wen ordering but of the 6-bit binary system itself.
    print()
    print("--- Null model note ---")
    print("Nuclear hexagram derivation is a fixed function of binary value (lines 2-5),")
    print("independent of the King Wen ordering. The chain structure, cycle lengths,")
    print("and frequency distribution above are identical for ANY ordering of the 64")
    print("hexagrams. These properties reflect the 6-bit binary system, not the")
    print("King Wen sequence specifically.")

def print_line_changes():
    """Analyze which specific lines (positions 1–6, bottom to top) change most
    often between consecutive hexagrams in the King Wen sequence."""
    print("---")
    print("Line change positional analysis")
    print("Each hexagram has 6 lines (positions 1-6, bottom to top). When consecutive")
    print("hexagrams differ, which specific lines are changing? If the King Wen sequence")
    print("were random, each line position would change about 50% of the time. Significant")
    print("deviation from 50% would suggest the ordering favors changing certain positions.")
    print("The co-change matrix shows which pairs of lines tend to flip together in the")
    print("same transition — revealing correlated line movements.")
    print("---")

    # Count how often each bit position differs between consecutive hexagrams
    line_counts = [0] * 6
    for i in range(63):
        diff = binary_hexagrams[i] ^ binary_hexagrams[i+1]
        for bit in range(6):
            if diff & (1 << bit):
                line_counts[bit] += 1

    for bit in range(6):
        bar = "#" * line_counts[bit]
        print(f"Line {bit+1}: {line_counts[bit]:2}/63 ({line_counts[bit]/63*100:5.1f}%)  {bar}")

    # Which pairs of lines most often change together?
    print("\n--- Line co-change frequency ---")
    print("How often pairs of lines change together in the same transition")
    pair_counts = [[0]*6 for _ in range(6)]
    for i in range(63):
        diff = binary_hexagrams[i] ^ binary_hexagrams[i+1]
        changed = [bit for bit in range(6) if diff & (1 << bit)]
        for a in changed:
            for b in changed:
                if a < b:
                    pair_counts[a][b] += 1

    print("      ", end="")
    for b in range(6):
        print(f"L{b+1:<4}", end="")
    print()
    for a in range(6):
        print(f"L{a+1}    ", end="")
        for b in range(6):
            if a < b:
                print(f"{pair_counts[a][b]:<5}", end="")
            else:
                print(f"{'.':<5}", end="")
        print()

def print_complements():
    """Find the bitwise complement (inverse) of each hexagram and show how far
    apart each hexagram and its complement are in the King Wen sequence."""
    _reseed(10)
    print("---")
    print("Complement distance analysis")
    print("Every hexagram has an 'opposite' (complement) formed by toggling all 6 lines")
    print("(solid becomes broken, broken becomes solid). For example, hexagram 1 (all")
    print("solid) and hexagram 2 (all broken) are complements. This section finds where")
    print("each hexagram's complement sits in the King Wen sequence and how far apart they")
    print("are. If complements sit nearer each other than a null model predicts, opposition")
    print("is an organizing feature of the sequence's structure; if farther, complements")
    print("may serve as bookends for larger structural sections.")
    print("---")

    distances = []
    for i in range(64):
        comp_pos = VAL_TO_POS[binary_hexagrams[i] ^ 0b111111]; dist = abs(comp_pos - i); distances.append(dist)
        print(f"{i+1:02} {unicode_hexagrams[i]} <-> {comp_pos+1:02} {unicode_hexagrams[comp_pos]}  distance: {dist:2}  {hexagram_names[i]} <-> {hexagram_names[comp_pos]}")

    print(f"\n--- Complement distance statistics ---")
    kw_mean = sum(distances) / len(distances)
    print(f"Mean distance:   {kw_mean:.1f}")
    print(f"Median distance: {sorted(distances)[32]}")
    print(f"Min distance:    {min(distances)} (adjacent = pair is an inverse pair)")
    print(f"Max distance:    {max(distances)}")
    # --- Monte Carlo null models: unrestricted shuffles, then the pair-preserving control ---
    print(f"\n--- Complement distance null model ---")
    n_trials = 10000
    values = list(binary_hexagrams)
    random_means = []
    for _ in range(n_trials):
        random.shuffle(values)
        val_to_pos = {val: pos for pos, val in enumerate(values)}
        random_means.append(sum(abs(val_to_pos[val ^ 0b111111] - pos) for pos, val in enumerate(values)) / 64)
    percentile = 100.0 * sum(1 for m in random_means if m <= kw_mean) / n_trials
    rand_grand_mean = sum(random_means) / len(random_means)
    print(f"Random mean complement distance (over {n_trials} shuffles): {rand_grand_mean:.1f}")
    print(f"King Wen mean complement distance: {kw_mean:.1f}")
    print(f"King Wen percentile vs random: {percentile:.1f}%")
    # Q-751 / V3A-098#3: the pair-preserving control the trigram sections use. 64 x mean distance is C3 (= 16 + 8G),
    # so its exact tail is verify.py --check-null-g --unpinned's P(G <= 95); tests.py pins 6.4211% to that fraction.
    kw_pairs, pp_le = [(binary_hexagrams[2*i], binary_hexagrams[2*i+1]) for i in range(32)], 0
    for _ in range(n_trials):
        random.shuffle(kw_pairs)
        seq = [h for a, b in kw_pairs for h in ((a, b) if random.random() < 0.5 else (b, a))]
        p2 = {val: pos for pos, val in enumerate(seq)}
        pp_le += sum(abs(p2[val ^ 0b111111] - pos) for pos, val in enumerate(seq)) <= 64 * kw_mean
    pp_pct = 100.0 * pp_le / n_trials
    print(f"King Wen percentile vs the pair-preserving null (KW's 32 pairs shuffled, orientations flipped): {pp_pct:.1f}%")
    print("  exact value under that null: 6.4211% = P(C3 <= 776 | C1)  (python3 verify.py --check-null-g --unpinned)")
    if percentile <= 5 and pp_pct <= 5:
        print("Complements are significantly closer together than chance would predict, under both nulls.")
    elif percentile <= 5:
        print("Complements sit closer than in unrestricted shuffles, but not significantly (5% level) once King")
        print("Wen's pair structure is held fixed: the unrestricted null is not the baseline for a C1 ordering.")
    elif percentile >= 95:
        print("Complements are significantly farther apart than chance would predict:")
        print("the ordering separates complements into distant structural sections.")
    else:
        print("Complement distances are within the range expected by chance;")
        print("no strong evidence that opposition alone shapes placement.")

def print_palindromes():
    """Search for palindromic subsequences in the first-order difference wave.
    Palindromes measure mirror symmetry in the King Wen ordering."""
    _reseed(1)
    print("---")
    print("Palindrome analysis of the difference wave")
    print("A palindrome reads the same forwards and backwards (like 2,4,6,4,2). Palindromic")
    print("runs in the difference wave are mirror symmetry — sections where the pattern of")
    print("change rises and falls in a balanced way. Longer palindromes are less likely to")
    print("occur by chance, so counts and lengths are measured against null models below.")
    print("---")

    diffs = compute_diffs(wrap=False)

    # Find all palindromic subsequences of length >= 3
    found = []
    for length in range(len(diffs), 2, -1):
        for start in range(len(diffs) - length + 1):
            sub = diffs[start:start+length]
            if sub == sub[::-1]:
                found.append((start, length, sub))

    if not found:
        print("No palindromic subsequences of length >= 3 found.")
        return

    # Show the longest palindromes (up to 20)
    found.sort(key=lambda x: -x[1])
    shown = 0
    max_show = 20
    print(f"Found {len(found)} palindromic subsequences (showing longest {max_show})")
    print()
    for start, length, sub in found[:max_show]:
        positions = f"{start+1:02}-{start+length:02}"
        spark = "".join(SPARK[d] for d in sub)
        values = ",".join(str(d) for d in sub)
        print(f"Length {length:2} at positions {positions}: [{values}] {spark}")
        shown += 1

    print(f"\n--- Palindrome count by length ---")
    by_length = {}
    for _, length, _ in found:
        by_length[length] = by_length.get(length, 0) + 1
    for length in sorted(by_length.keys(), reverse=True):
        print(f"Length {length:2}: {by_length[length]} found")

    # Null model: compare against random permutations
    print(f"\n--- Palindrome null model ---")
    print("How many palindromes of length >= 3 do random permutations produce?")
    kw_total = len(found)
    kw_longest = found[0][1] if found else 0
    values = list(binary_hexagrams)
    rand_totals = []
    rand_longests = []
    for _ in range(1000):
        random.shuffle(values)
        rand_diffs = [bit_diff(values[i], values[i+1]) for i in range(63)]
        count = 0
        longest = 0
        for length in range(len(rand_diffs), 2, -1):
            for start in range(len(rand_diffs) - length + 1):
                sub = rand_diffs[start:start+length]
                if sub == sub[::-1]:
                    count += 1
                    if length > longest:
                        longest = length
        rand_totals.append(count)
        rand_longests.append(longest)

    mean_total = sum(rand_totals) / len(rand_totals)
    mean_longest = sum(rand_longests) / len(rand_longests)
    below_total = sum(1 for t in rand_totals if t < kw_total)
    below_longest = sum(1 for t in rand_longests if t < kw_longest)
    print(f"King Wen palindromes: {kw_total}, longest: {kw_longest}")
    print(f"Random mean palindromes: {mean_total:.1f}, mean longest: {mean_longest:.1f}")
    print(f"King Wen palindrome count percentile: {below_total/10:.1f}%")
    print(f"King Wen longest palindrome percentile: {below_longest/10:.1f}%")

    # Pair-constrained palindrome null model
    print(f"\n--- Pair-constrained palindrome null model ---")
    print("The unconstrained comparison shuffles all 64 hexagrams freely. A fairer")
    print("comparison preserves the pair structure: each pair of hexagrams stays")
    print("adjacent, only the pair order and within-pair orientation are randomized.")

    # Build pairs from the binary hexagrams (same logic as print_entropy)
    paired_set = set()
    pal_pairs = []
    for v in range(64):
        if v in paired_set:
            continue
        rev = reverse_6bit(v)
        inv = v ^ 0b111111
        partner = rev if rev != v else inv
        pal_pairs.append((v, partner))
        paired_set.add(v)
        paired_set.add(partner)

    pair_rand_totals = []
    pair_rand_longests = []
    for _ in range(1000):
        random.shuffle(pal_pairs)
        seq = []
        for a, b in pal_pairs:
            if random.random() < 0.5:
                seq.extend([a, b])
            else:
                seq.extend([b, a])
        pair_diffs = [bit_diff(seq[i], seq[i+1]) for i in range(63)]
        count = 0
        longest = 0
        for length in range(len(pair_diffs), 2, -1):
            for start in range(len(pair_diffs) - length + 1):
                sub = pair_diffs[start:start+length]
                if sub == sub[::-1]:
                    count += 1
                    if length > longest:
                        longest = length
        pair_rand_totals.append(count)
        pair_rand_longests.append(longest)

    pair_mean_total = sum(pair_rand_totals) / len(pair_rand_totals)
    pair_mean_longest = sum(pair_rand_longests) / len(pair_rand_longests)
    pair_below_total = sum(1 for t in pair_rand_totals if t < kw_total)
    pair_below_longest = sum(1 for t in pair_rand_longests if t < kw_longest)
    print(f"King Wen palindromes: {kw_total}, longest: {kw_longest}")
    print(f"Pair-constrained mean palindromes: {pair_mean_total:.1f}, mean longest: {pair_mean_longest:.1f}")
    print(f"King Wen palindrome count percentile (pair-constrained): {pair_below_total/10:.1f}%")
    print(f"King Wen longest palindrome percentile (pair-constrained): {pair_below_longest/10:.1f}%")

def print_canons():
    """Compare the Upper Canon (hexagrams 1–30) and Lower Canon (31–64),
    the traditional division of the I Ching."""
    _reseed(11)
    print("---")
    print("Upper Canon (1-30) vs. Lower Canon (31-64) comparison")
    print("The I Ching is traditionally divided into two books: the Upper Canon (hexagrams")
    print("1-30) and Lower Canon (hexagrams 31-64). This division is ancient and may reflect")
    print("different authorship, time periods, or thematic groupings. This section compares")
    print("the mathematical properties of each half: do they have similar difference wave")
    print("patterns? Similar yin/yang balance? Does the 'no 5-line transition' property hold")
    print("in each half independently, or only in the whole?")
    print("---")

    upper = binary_hexagrams[:30]
    lower = binary_hexagrams[30:]

    def analyze_section(hexes, start_idx):
        """Compute statistics for a section of the sequence."""
        diffs = []
        for i in range(len(hexes) - 1):
            diffs.append(bit_diff(hexes[i], hexes[i+1]))
        tally = [0] * 7
        for d in diffs:
            tally[d] += 1

        yang_total = sum(bin(h).count("1") for h in hexes)
        yin_total = len(hexes) * 6 - yang_total

        return {
            "diffs": diffs,
            "tally": tally,
            "mean_diff": sum(diffs) / len(diffs) if diffs else 0,
            "yang_lines": yang_total,
            "yin_lines": yin_total,
        }

    upper_stats = analyze_section(upper, 0)
    lower_stats = analyze_section(lower, 30)

    print(f"{'Metric':<30} {'Upper (1-30)':>12} {'Lower (31-64)':>14}")
    print(f"{'-'*30} {'-'*12} {'-'*14}")
    print(f"{'Hexagrams':<30} {'30':>12} {'34':>14}")
    print(f"{'Transitions':<30} {'29':>12} {'33':>14}")
    print(f"{'Mean line changes':<30} {upper_stats['mean_diff']:>12.2f} {lower_stats['mean_diff']:>14.2f}")
    print(f"{'Yang lines (total)':<30} {upper_stats['yang_lines']:>12} {lower_stats['yang_lines']:>14}")
    print(f"{'Yin lines (total)':<30} {upper_stats['yin_lines']:>12} {lower_stats['yin_lines']:>14}")

    print(f"\n{'Difference distribution:':<30} {'Upper (1-30)':>12} {'Lower (31-64)':>14}")
    for n in range(7):
        print(f"{n} line changes{'':>17} {upper_stats['tally'][n]:>12} {lower_stats['tally'][n]:>14}")

    spark_upper = "".join(SPARK[d] for d in upper_stats["diffs"])
    spark_lower = "".join(SPARK[d] for d in lower_stats["diffs"])
    print(f"\nUpper Canon wave: {spark_upper}")
    print(f"Lower Canon wave: {spark_lower}")

    # Check for the no-5-changes property in each canon
    print(f"\n5-line transitions in Upper Canon: {upper_stats['tally'][5]}")
    print(f"5-line transitions in Lower Canon: {lower_stats['tally'][5]}")

    # Permutation test: is the mean-difference gap between canons significant?
    print(f"\n--- Canon split null model ---")
    print("Permutation test: shuffle the whole 64-hexagram sequence and keep the cut after")
    print("position 30 -- how often does a random ORDERING show as large a gap in mean line-change")
    print("differences between the halves? (The cut point itself is not varied.)")

    kw_gap = abs(upper_stats["mean_diff"] - lower_stats["mean_diff"])

    full_seq = list(binary_hexagrams)
    n_perms = 10000
    count_ge = 0
    for _ in range(n_perms):
        random.shuffle(full_seq)
        # Compute diffs for first 30 and remaining 34, same split as King Wen
        upper_diffs = [bit_diff(full_seq[i], full_seq[i + 1]) for i in range(29)]
        lower_diffs = [bit_diff(full_seq[i], full_seq[i + 1]) for i in range(30, 63)]
        upper_mean = sum(upper_diffs) / len(upper_diffs)
        lower_mean = sum(lower_diffs) / len(lower_diffs)
        if abs(upper_mean - lower_mean) >= kw_gap:
            count_ge += 1

    percentile = (1 - count_ge / n_perms) * 100
    print(f"King Wen |upper_mean - lower_mean|: {kw_gap:.4f}")
    print(f"Random permutations with gap >= King Wen: {count_ge}/{n_perms}")
    print(f"King Wen gap percentile: {percentile:.1f}%")
    if percentile >= 95:
        print("The King Wen canon split produces a mean-difference gap that is")
        print("unusually large (>= 95th percentile), suggesting the two halves are")
        print("structured differently in a way unlikely to arise by chance.")
    elif percentile <= 5:
        print("The King Wen canon split produces a mean-difference gap that is")
        print("unusually small (<= 5th percentile), suggesting the two halves are")
        print("more similar than chance would predict.")
    else:
        print("The King Wen canon split does not produce a statistically significant")
        print("mean-difference gap. The observed difference between upper and lower")
        print("halves is consistent with what random shuffles produce.")

def print_hamming():
    """Print the full 64x64 Hamming distance matrix between all hexagram pairs."""
    print("---")
    print("Hamming distance matrix (64x64)")
    print("The Hamming distance between two hexagrams is the number of lines that differ")
    print("between them (0 = identical, 6 = every line is opposite). This matrix shows the")
    print("distance between every possible pair of the 64 hexagrams. It is a property of")
    print("the hexagrams themselves, not their ordering — but it provides context for how")
    print("'close' or 'far' the King Wen sequence's consecutive pairs actually are.")
    print("---")

    # Build the matrix
    matrix = []
    for i in range(64):
        row = []
        for j in range(64):
            row.append(bit_diff(binary_hexagrams[i], binary_hexagrams[j]))
        matrix.append(row)

    # Print column headers
    print("    ", end="")
    for j in range(64):
        print(f"{j+1:02} ", end="")
    print()

    for i in range(64):
        print(f"{i+1:02}  ", end="")
        for j in range(64):
            print(f" {matrix[i][j]} ", end="")
        print()

    # Summary statistics
    all_dists = []
    for i in range(64):
        for j in range(i+1, 64):
            all_dists.append(matrix[i][j])

    print(f"\n--- Hamming distance statistics (all {len(all_dists)} unique pairs) ---")
    dist_counts = [0] * 7
    for d in all_dists:
        dist_counts[d] += 1
    for n in range(7):
        pct = dist_counts[n] / len(all_dists) * 100
        print(f"Distance {n}: {dist_counts[n]:4} pairs ({pct:5.1f}%)")
    print(f"Mean distance: {sum(all_dists)/len(all_dists):.2f}")

    print("\n--- Null model note ---")
    print("The Hamming distance matrix is a fixed property of the 6-bit binary")
    print("encoding. It is identical for any ordering of the 64 hexagrams. Only")
    print("which hexagrams are ADJACENT in the sequence depends on the ordering —")
    print("the full distance matrix does not.")

def print_autocorrelation():
    """Compute the autocorrelation of the first-order difference wave.
    Peaks in the autocorrelation reveal hidden periodicity in the sequence."""
    print("---")
    print("Autocorrelation of the difference wave")
    print("Autocorrelation measures whether the wave is correlated with a shifted copy of")
    print("itself. A peak at lag N means the pattern tends to repeat every N steps. A value")
    print("near +1 means strong repetition, near -1 means strong alternation, and near 0")
    print("means no relationship. If the King Wen ordering contains hidden periodic")
    print("structure, it will show up as peaks in this analysis.")
    print("Caveat: with only N=63 data points, the 95% noise threshold is +/-0.25.")
    print("Values within that band are indistinguishable from random noise.")
    print("---")

    diffs = compute_diffs(wrap=False)
    n = len(diffs)
    mean = sum(diffs) / n
    variance = sum((d - mean) ** 2 for d in diffs) / n

    if variance == 0:
        print("Variance is zero — cannot compute autocorrelation.")
        return

    # 95% confidence band for white noise: +/- 1.96/sqrt(N)
    noise_threshold = 1.96 / math.sqrt(n)

    # Compute normalized autocorrelation for lags 0 to n//2
    print(f"Mean difference: {mean:.3f}")
    print(f"Variance: {variance:.3f}")
    print(f"95% noise threshold: +/-{noise_threshold:.3f} (values inside this are not significant)")
    print()
    print(f"{'Lag':<5} {'Autocorrelation':>16} {'Sig?':>5}  Visualization")
    print(f"{'---':<5} {'---------------':>16} {'----':>5}  -------------")

    significant_count = 0
    for lag in range(n // 2 + 1):
        autocorr = 0
        for i in range(n - lag):
            autocorr += (diffs[i] - mean) * (diffs[i + lag] - mean)
        autocorr /= (n * variance)

        sig = "*" if abs(autocorr) > noise_threshold and lag > 0 else ""
        if sig:
            significant_count += 1

        # Visual bar: map -1..1 to a bar display
        bar_width = 30
        bar_center = bar_width // 2
        bar_pos = int(autocorr * bar_center) + bar_center
        bar = [' '] * bar_width
        bar[bar_center] = '|'
        # Mark noise threshold
        thresh_pos_r = int(noise_threshold * bar_center) + bar_center
        thresh_pos_l = int(-noise_threshold * bar_center) + bar_center
        bar[max(0, min(bar_width-1, thresh_pos_r))] = ':'
        bar[max(0, min(bar_width-1, thresh_pos_l))] = ':'
        if bar_pos != bar_center:
            marker_pos = max(0, min(bar_width - 1, bar_pos))
            bar[marker_pos] = '#'
        bar_str = ''.join(bar)

        print(f"{lag:<5} {autocorr:>16.4f} {sig:>5}  [{bar_str}]")

    print(f"\nSignificant lags (outside noise band): {significant_count}/{n//2}")
    expected_false = 0.05 * (n // 2)
    print(f"(Expected false positives at 95% threshold with {n//2} lags: ~{expected_false:.1f})")
    if significant_count == 0:
        print("No significant autocorrelation detected — consistent with no hidden periodicity,")
        print("but note that N=63 provides limited statistical power to detect weak periodicity.")

def print_entropy():
    """Compare the Shannon entropy of the King Wen difference wave against
    random permutations to quantify how ordered/disordered the sequence is."""
    _reseed(2)
    print("---")
    print("Shannon entropy analysis")
    print("Entropy measures disorder: high entropy means the difference values are spread")
    print("evenly across all possibilities (random-looking), low entropy means certain values")
    print("dominate (structured). We compare the King Wen wave's entropy against thousands")
    print("of random permutations of the same 64 hexagrams. If King Wen's entropy is")
    print("unusually low, the sequence is more structured than random chance would produce.")
    print("---")

    diffs = compute_diffs(wrap=False)
    n = len(diffs)

    def shannon_entropy(values):
        """Compute Shannon entropy in bits."""
        counts = {}
        for v in values:
            counts[v] = counts.get(v, 0) + 1
        total = len(values)
        entropy = 0
        for count in counts.values():
            if count > 0:
                p = count / total
                entropy -= p * math.log2(p)
        return entropy

    kw_entropy = shannon_entropy(diffs)
    max_entropy_all = math.log2(6)  # 6 possible values (1-6): 0 is impossible between distinct hexagrams
    distinct_values = len(set(diffs))
    max_entropy_obs = math.log2(distinct_values)  # only values actually observed

    # Compare against random permutations
    trials = 10000
    random_entropies = []
    values = list(binary_hexagrams)
    for _ in range(trials):
        random.shuffle(values)
        rand_diffs = [bit_diff(values[i], values[i+1]) for i in range(63)]
        random_entropies.append(shannon_entropy(rand_diffs))

    mean_random = sum(random_entropies) / len(random_entropies)
    random_entropies.sort()

    # What percentile is the King Wen entropy?
    below = sum(1 for e in random_entropies if e < kw_entropy)
    percentile = below / len(random_entropies) * 100

    print(f"King Wen difference wave entropy: {kw_entropy:.4f} bits")
    print(f"Maximum entropy (all 6 possible values, 1-6): {max_entropy_all:.4f} bits")
    print(f"Maximum entropy ({distinct_values} observed values): {max_entropy_obs:.4f} bits")
    print(f"Mean entropy of random permutations: {mean_random:.4f} bits")
    print(f"Min random entropy observed: {random_entropies[0]:.4f} bits")
    print(f"Max random entropy observed: {random_entropies[-1]:.4f} bits")
    print(f"King Wen percentile: {percentile:.1f}% (lower = more structured)")
    # Effect size: Cohen's d — how many standard deviations from the random mean?
    # (Cohen 1988, Statistical Power Analysis, 2nd ed. — see documentation/CITATIONS.md#cohen1988)
    std_random = (sum((e - mean_random)**2 for e in random_entropies) / len(random_entropies))**0.5
    if std_random > 0:
        cohens_d = (kw_entropy - mean_random) / std_random
        print(f"Effect size (Cohen's d): {cohens_d:+.2f} (negative = more structured than random)")

    # Pair-constrained entropy comparison
    print(f"\n--- Entropy conditioned on pair constraint ---")
    print("The unconstrained comparison above may be misleading: the pair structure")
    print("itself constrains the entropy. How does King Wen compare against random")
    print("orderings that also satisfy the pair constraint?")

    # Build pairs
    paired_set = set()
    ent_pairs = []
    for v in range(64):
        if v in paired_set:
            continue
        rev = reverse_6bit(v)
        inv = v ^ 0b111111
        partner = rev if rev != v else inv
        ent_pairs.append((v, partner))
        paired_set.add(v)
        paired_set.add(partner)

    pair_entropies = []
    for _ in range(trials):
        random.shuffle(ent_pairs)
        seq = []
        for a, b in ent_pairs:
            if random.random() < 0.5:
                seq.extend([a, b])
            else:
                seq.extend([b, a])
        pair_diffs = [bit_diff(seq[i], seq[i+1]) for i in range(63)]
        pair_entropies.append(shannon_entropy(pair_diffs))

    pair_entropies.sort()
    pair_below = sum(1 for e in pair_entropies if e < kw_entropy)
    pair_percentile = pair_below / len(pair_entropies) * 100
    pair_mean = sum(pair_entropies) / len(pair_entropies)
    print(f"Mean pair-constrained entropy: {pair_mean:.4f} bits")
    print(f"King Wen percentile (pair-constrained): {pair_percentile:.1f}%")
    if abs(pair_percentile - percentile) > 10:
        print(f"(Differs from unconstrained percentile of {percentile:.1f}% — the pair structure")
        print(f" accounts for some of the entropy reduction.)")
    else:
        print(f"(Unconstrained percentile for comparison: {percentile:.1f}%.)")

    # Distribution of difference values vs. random expectation
    print(f"\n--- Distribution comparison ---")
    kw_tally = [0] * 7
    for d in diffs:
        kw_tally[d] += 1
    print(f"{'Value':<7} {'King Wen':>9} {'Expected (random avg)':>21}")
    # Compute average tally from random trials
    avg_tally = [0.0] * 7
    for _ in range(1000):
        random.shuffle(values)
        for i in range(63):
            avg_tally[bit_diff(values[i], values[i+1])] += 1
    avg_tally = [t / 1000 for t in avg_tally]
    for n in range(7):
        print(f"  {n}     {kw_tally[n]:>9}       {avg_tally[n]:>14.1f}")

# 63 x 6 = 378 is IMPOSSIBLE, not merely unattained, and the published figure was
# 378 until 2026-09-03 (Codex v2 F61 #4). A distance-6 edge joins v only to its
# complement v ^ 0b111111, so EVERY vertex has exactly ONE distance-6 neighbour; the
# distance-6 edges of a Hamiltonian path therefore form a matching and number at most
# 32 of the 63 edges, leaving at least 31 edges at distance <= 5. Hence the maximum is
# at most 32*6 + 31*5 = 347 -- and 347 is ATTAINED, so this is the exact bound: take
# the 5-bit Gray sequence g_i = i ^ (i >> 1) for i = 0..31 and emit g_0, ~g_0, g_1,
# ~g_1, ..., which visits all 64 hexagrams exactly once with distance histogram
# {6: 32, 5: 31}. print_self_test() re-proves attainment rather than pinning 347 as a
# literal. King Wen's 211 is 60.8% of 347, not the 55.8% of 378 published before.
MAX_PATH = 32 * 6 + 31 * 5  # = 347

def max_path_witness():
    """The interleaved 5-bit-Gray ordering that attains MAX_PATH.

    Returned as a witness so the self-test can re-derive attainment instead of
    trusting the constant: a bound with no construction behind it is a literal."""
    seq = []
    for i in range(32):
        g = i ^ (i >> 1)
        seq.append(g)
        seq.append(g ^ 0b111111)
    return seq

def greedy_nn_total(start_value=None):
    """Greedy nearest-neighbour walk over the 64 hexagrams, with a FROZEN,
    ORDERING-INDEPENDENT tie rule.

    Until 2026-09-03 this loop ran `for j in range(64)` and updated on a strict
    `d < best_dist`, so the candidate index WAS the King Wen position and every
    distance tie was resolved by the very ordering the baseline exists to control for
    (Codex v2 L17 #1). Measured from the same start vertex, the three natural policies
    give: King Wen position 75, reverse King Wen position 68, hexagram value 63. The
    shipped policy was the LARGEST of the three, i.e. the one that most flattered King
    Wen (211/75 = 2.81x against 211/63 = 3.35x). Ties are now broken on the hexagram's
    own 6-bit value, which no ordering of the sequence can influence. The walk is now
    expressed over VALUES rather than sequence positions, so binary_hexagrams is read
    once, for the start vertex, and cannot re-enter through the candidate loop."""
    if start_value is None:
        start_value = binary_hexagrams[0]
    remaining = set(range(64)) - {start_value}
    path = [start_value]
    total = 0
    while remaining:
        current = path[-1]
        nxt = min(remaining, key=lambda v: (bit_diff(current, v), v))
        total += bit_diff(current, nxt)
        remaining.discard(nxt)
        path.append(nxt)
    return total, path

def print_path():
    """Analyze the King Wen sequence as a path through a graph where nodes are
    hexagrams and edge weights are Hamming distances. Compare its total path
    length against random orderings and a greedy nearest-neighbor heuristic."""
    _reseed(3)
    print("---")
    print("Path analysis (graph theory)")
    print("Imagine the 64 hexagrams as cities on a map, where the 'distance' between any")
    print("two is the number of lines that differ. The King Wen sequence is a route that")
    print("visits all 64 cities. Is it a short, efficient route (nearby hexagrams placed")
    print("next to each other), or a long, wandering one? We compare its total distance")
    print("against random routes and a greedy 'always go to the nearest unvisited city'")
    print("algorithm whose ties are broken on the hexagram's own 6-bit value, so that the")
    print("baseline cannot borrow the very ordering it is a control for (breaking ties on")
    print("sequence position instead would report 75 rather than 63). This is a descriptive")
    print("comparison of path lengths; it is not a test of whether the King Wen ordering")
    print("was optimized for smooth transitions.")
    print("---")

    diffs = compute_diffs(wrap=False)
    kw_total = sum(diffs)

    # Compare against random permutations
    trials = 10000
    random_totals = []
    indices = list(range(64))
    for _ in range(trials):
        random.shuffle(indices)
        total = sum(bit_diff(binary_hexagrams[indices[i]],
                             binary_hexagrams[indices[i+1]]) for i in range(63))
        random_totals.append(total)

    mean_random = sum(random_totals) / len(random_totals)
    random_totals.sort()
    below = sum(1 for t in random_totals if t < kw_total)
    percentile = below / len(random_totals) * 100

    greedy_total, _greedy_path = greedy_nn_total()

    print(f"King Wen total path length:  {kw_total} (sum of all line changes)")
    print(f"Greedy nearest-neighbor:     {greedy_total} (ties broken on hexagram value)")
    print(f"Mean random path length:     {mean_random:.1f}")
    print(f"Min random observed:         {min(random_totals)}")
    print(f"Max random observed:         {max(random_totals)}")
    print(f"King Wen percentile:         {percentile:.1f}% (lower = shorter path)")
    std_rand = (sum((t - mean_random)**2 for t in random_totals) / len(random_totals))**0.5
    if std_rand > 0:
        print(f"Effect size (Cohen's d):     {(kw_total - mean_random) / std_rand:+.2f}")

    # Theoretical bounds
    print(f"\n--- Theoretical bounds ---")
    print(f"Minimum possible (63 transitions of 1): 63")
    print(f"Maximum possible (32 complement steps of 6 + 31 of ≤5): {MAX_PATH}")
    print(f"King Wen uses {kw_total/MAX_PATH*100:.1f}% of maximum path length")

    # Pair-constrained comparison: the right null model
    # Generate random orderings that preserve the pair structure (pairs stay adjacent)
    print(f"\n--- Pair-constrained comparison ---")
    print("The above compares against fully random orderings. A fairer comparison is")
    print("against random orderings that also preserve the pair structure (each pair")
    print("of hexagrams stays adjacent). This is the right null model for asking")
    print("whether King Wen's path length is unusual GIVEN its pair constraint.")

    pair_trials = 5000
    pair_totals = []
    pairs = [(2*i, 2*i+1) for i in range(32)]
    for _ in range(pair_trials):
        # Shuffle the 32 pairs, then optionally flip each pair
        random.shuffle(pairs)
        ordering = []
        for a, b in pairs:
            if random.random() < 0.5:
                ordering.extend([a, b])
            else:
                ordering.extend([b, a])
        total = sum(bit_diff(binary_hexagrams[ordering[i]],
                             binary_hexagrams[ordering[i+1]]) for i in range(63))
        pair_totals.append(total)

    mean_pair = sum(pair_totals) / len(pair_totals)
    pair_totals.sort()
    below_pair = sum(1 for t in pair_totals if t < kw_total)
    pair_pct = below_pair / len(pair_totals) * 100

    print(f"Mean pair-constrained path length: {mean_pair:.1f}")
    print(f"Min pair-constrained observed:     {min(pair_totals)}")
    print(f"Max pair-constrained observed:     {max(pair_totals)}")
    print(f"King Wen percentile (pair-constrained): {pair_pct:.1f}%")
    std_pair = (sum((t - mean_pair)**2 for t in pair_totals) / len(pair_totals))**0.5
    if std_pair > 0:
        print(f"Effect size (Cohen's d, pair-constrained): {(kw_total - mean_pair) / std_pair:+.2f}")

def print_stats(trials=100000):
    _reseed(4)
    print("---")
    print(f"Monte Carlo analysis ({trials:,} random permutations)")
    print("The King Wen sequence has a striking property: no two consecutive hexagrams")
    print("differ by exactly 5 lines. With 6 lines per hexagram and 6 possible difference")
    print("values (1-6; 0 cannot occur between distinct hexagrams), is avoiding 5 remarkable? We")
    print("randomly shuffle the 64 hexagrams thousands of times and check how often a")
    print("random ordering also avoids 5-line transitions. The rarer it is, the less")
    print("plausible chance becomes as an explanation for the avoidance.")
    print("---")

    # Shuffle the 64 binary hexagram values and check whether any consecutive
    # pair differs by exactly 5 lines. Count how many random orderings share
    # the King Wen property of having zero 5-line transitions.
    values = list(binary_hexagrams)
    no_five_count = 0
    step = max(1, trials // 40)
    for t in range(trials):
        if t % step == 0:
            progress_bar(t, trials, "Shuffling")
        random.shuffle(values)
        has_five = False
        for i in range(63):
            if bit_diff(values[i], values[i+1]) == 5:
                has_five = True
                break
        if not has_five:
            no_five_count += 1
    progress_bar(trials, trials, "Shuffling")

    pct = no_five_count / trials * 100
    print(f"Permutations with no 5-line transitions: {no_five_count:,}/{trials:,} ({pct:.2f}%)")
    if no_five_count == 0:
        print(f"None observed in {trials:,} trials" + (f" (rule of three: rate < {300.0 / trials:.3g}%)." if trials >= 3 else " -- too few trials to say anything about its rarity."))   # G5b F12-012#7
    else:
        ratio = trials // no_five_count
        odds = (trials - no_five_count) / max(no_five_count, 1)
        print(f"Approximately 1 in {ratio:,} random orderings share this property.")
        print(f"Odds against the property under unconstrained shuffling: {odds:.0f}:1 (within this shuffle model -- not odds against the sequence being random; among pair-constrained orderings the property is far commoner, see the pair-constrained comparison)")

def print_fft():
    """Spectral analysis of the difference wave using Discrete Fourier Transform."""
    print("---")
    print("Spectral analysis (Discrete Fourier Transform)")
    print("The DFT decomposes the difference wave into frequency components, like splitting")
    print("white light into a rainbow. Each frequency represents a periodic pattern in the")
    print("wave. A strong peak at frequency F means the wave has a repeating cycle every")
    print("63/F transitions. If the King Wen ordering has hidden periodic structure, the")
    print("spectrum will show clear peaks rather than flat noise.")
    print("Caveat: with only 63 samples, each of the 31 frequency bins has wide")
    print("uncertainty. A flat spectrum may indicate no periodicity, or insufficient data.")
    print("---")

    diffs = compute_diffs(wrap=False)
    n = len(diffs)
    mean = sum(diffs) / n
    variance = sum((d - mean) ** 2 for d in diffs) / n

    # Compute DFT manually using cmath (stdlib)
    # Subtract mean to focus on oscillations, not DC offset
    centered = [d - mean for d in diffs]
    magnitudes = []
    for k in range(n // 2 + 1):
        total = complex(0, 0)
        for t in range(n):
            angle = -2 * math.pi * k * t / n
            total += centered[t] * cmath.exp(complex(0, angle))
        mag = abs(total) / n
        magnitudes.append((k, mag))

    # Expected magnitude for white noise: sqrt(variance / N)
    noise_floor = math.sqrt(variance / n)

    # DC component (frequency 0) is just the mean, skip it
    print(f"Number of samples: {n}")
    print(f"Mean (DC component): {mean:.3f}")
    print(f"White noise floor: {noise_floor:.4f} (magnitudes near this are not significant)")
    print()
    print(f"{'Freq':>4} {'Period':>8} {'Magnitude':>10} {'Sig?':>5}  Spectrum")
    print(f"{'----':>4} {'------':>8} {'---------':>10} {'----':>5}  --------")

    max_mag = max(m for _, m in magnitudes[1:]) if len(magnitudes) > 1 else 1
    sig_count = 0
    for k, mag in magnitudes[1:]:  # Skip DC
        period = n / k if k > 0 else float('inf')
        bar_len = int(mag / max_mag * 40) if max_mag > 0 else 0
        bar = "#" * bar_len
        sig = "*" if mag > 2 * noise_floor else ""
        if sig:
            sig_count += 1
        print(f"{k:>4} {period:>8.1f} {mag:>10.4f} {sig:>5}  {bar}")

    print(f"\nFrequencies above 2x noise floor: {sig_count}/{n//2}")
    print("(The 2x threshold is ad hoc. A proper test would use Fisher's g-statistic or")
    print("Bonferroni correction across frequency bins. With only 63 samples, even real")
    print("periodicity may not rise above the noise floor.)")

def print_markov():
    """Markov chain analysis of the difference wave transitions."""
    _reseed(5)
    print("---")
    print("Markov chain analysis")
    print("If we treat each difference value as a 'state', we can ask: does the current")
    print("difference predict the next one? In a random ordering of the 64 hexagrams the")
    print("transitions are only weakly dependent (the shuffle baseline below is simulated). But if")
    print("certain patterns like '6 is always followed by 2' emerge, it reveals hidden")
    print("rules in the King Wen ordering. The matrix shows the probability of each")
    print("transition between difference values.")
    print("---")

    diffs = compute_diffs(wrap=False)

    # Count transitions between consecutive difference values
    # Only count states that actually appear (0 and 5 don't)
    states = sorted(set(diffs))
    transition_counts = {}
    for s in states:
        transition_counts[s] = {}
        for t in states:
            transition_counts[s][t] = 0

    for i in range(len(diffs) - 1):
        transition_counts[diffs[i]][diffs[i+1]] += 1

    # Print transition probability matrix
    print("Transition probability matrix (row = from, column = to)")
    print(f"{'':>6}", end="")
    for s in states:
        print(f"  -> {s}  ", end="")
    print()

    for s_from in states:
        row_total = sum(transition_counts[s_from].values())
        print(f"  {s_from}   ", end="")
        for s_to in states:
            count = transition_counts[s_from][s_to]
            if row_total > 0:
                prob = count / row_total
                print(f" {prob:5.2f}  ", end="")
            else:
                print(f"   -   ", end="")
        print(f"  (n={row_total})")

    # Highlight notable patterns with small-N caveat
    print("\n--- Notable transition patterns ---")
    print("(Caveat: rows with small n are unreliable — patterns based on <5 observations")
    print("are anecdotes, not statistically meaningful.)")
    for s_from in states:
        row_total = sum(transition_counts[s_from].values())
        if row_total == 0:
            continue
        for s_to in states:
            count = transition_counts[s_from][s_to]
            prob = count / row_total
            if prob >= 0.4 and count >= 5:
                caveat = " [small sample]" if row_total < 10 else ""
                print(f"  {s_from} -> {s_to}: {prob:.0%} ({count}/{row_total} times){caveat}")

    # Permutation test: is the transition matrix more structured than random?
    print("\n--- Permutation test ---")
    print("Is the transition matrix more concentrated than random orderings produce?")

    def matrix_concentration(diffs_seq):
        """Sum of squared probabilities — higher = more concentrated."""
        s = sorted(set(diffs_seq))
        tc = {}
        for sv in s:
            tc[sv] = {}
            for tv in s:
                tc[sv][tv] = 0
        for i in range(len(diffs_seq) - 1):
            tc[diffs_seq[i]][diffs_seq[i+1]] += 1
        total = 0
        for sv in s:
            rt = sum(tc[sv].values())
            if rt > 0:
                for tv in s:
                    p = tc[sv][tv] / rt
                    total += p * p
        return total

    kw_conc = matrix_concentration(diffs)
    trials = 5000
    values = list(binary_hexagrams)
    more_concentrated = 0
    for _ in range(trials):
        random.shuffle(values)
        rand_diffs = [bit_diff(values[i], values[i+1]) for i in range(63)]
        if matrix_concentration(rand_diffs) >= kw_conc:
            more_concentrated += 1

    pct = more_concentrated / trials * 100
    print(f"King Wen matrix concentration: {kw_conc:.4f}")
    print(f"Random orderings equally or more concentrated: {more_concentrated}/{trials} ({pct:.1f}%)")

def print_graycode():
    """Compare the King Wen ordering against a Gray code."""
    print("---")
    print("Gray code comparison")
    print("A Gray code is an ordering of binary values where each consecutive pair differs")
    print("by exactly 1 bit. For 6-bit hexagrams, a Gray code path would change exactly 1")
    print("line at every step — the smoothest possible sequence. The King Wen sequence does")
    print("NOT follow a Gray code (most transitions change 2-6 lines). This comparison")
    print("shows how much 'rougher' King Wen is than the theoretical minimum, suggesting")
    print("the ordering prioritizes something other than smooth transitions.")
    print("---")

    # Generate standard 6-bit Gray code
    def gray_code(n_bits):
        if n_bits == 0:
            return [0]
        lower = gray_code(n_bits - 1)
        return lower + [x | (1 << (n_bits - 1)) for x in reversed(lower)]

    gray = gray_code(6)
    gray_diffs = [bit_diff(gray[i], gray[i+1]) for i in range(63)]
    kw_diffs = compute_diffs(wrap=False)

    gray_total = sum(gray_diffs)
    kw_total = sum(kw_diffs)

    print(f"{'Metric':<35} {'Gray Code':>10} {'King Wen':>10}")
    print(f"{'-'*35} {'-'*10} {'-'*10}")
    print(f"{'Total path length':<35} {gray_total:>10} {kw_total:>10}")
    print(f"{'Mean change per transition':<35} {gray_total/63:>10.2f} {kw_total/63:>10.2f}")
    print(f"{'Max single transition':<35} {max(gray_diffs):>10} {max(kw_diffs):>10}")
    print(f"{'Min single transition':<35} {min(gray_diffs):>10} {min(kw_diffs):>10}")
    print(f"{'King Wen / Gray Code ratio':<35} {'':>10} {kw_total/gray_total:>10.2f}x")

    gray_tally = [0] * 7
    kw_tally = [0] * 7
    for d in gray_diffs:
        gray_tally[d] += 1
    for d in kw_diffs:
        kw_tally[d] += 1

    print(f"\n{'Difference distribution:':<35} {'Gray Code':>10} {'King Wen':>10}")
    for n in range(7):
        if gray_tally[n] > 0 or kw_tally[n] > 0:
            print(f"  {n} line changes{'':>20} {gray_tally[n]:>10} {kw_tally[n]:>10}")

    gray_spark = "".join(SPARK[d] for d in gray_diffs)
    kw_spark = "".join(SPARK[d] for d in kw_diffs)
    print(f"\nGray code wave: {gray_spark}")
    print(f"King Wen wave:  {kw_spark}")

    print("\n--- Methodological note ---")
    print("This comparison is descriptive. The Gray code ratio (King Wen path / Gray")
    print("code path) is not a statistical test. For significance testing of King Wen's")
    print("path length against appropriate null models, see --path.")

def print_symmetry():
    """Analyze the XOR group structure of the King Wen sequence.

    ATTRIBUTION: reading the 64 hexagrams as the elementary abelian group (Z/2)^6
    under XOR, and analysing the King Wen divisions as its subgroups and cosets,
    is PRIOR ART, not this project's contribution. The fullest early development
    located is Ouyang Weicheng (欧阳维诚) 1992 (Goldenberg 1975 is earlier; Codex FV-G4-C2#5), which sets out the
    (Z/2)^6 structure together with the subgroup/coset analysis; Suenaga 2012
    carries the associated counting. See documentation/CITATIONS.md. What is new
    here is the budgeted (not exhaustive) C1-C7 enumeration, the ceiling result, and the Lean
    formalization — not the group-theoretic framing this function prints.
    """
    print("---")
    print("Symmetry group analysis (XOR algebra)")
    print("The 64 hexagrams form a mathematical group under XOR: combining any two hexagrams")
    print("by toggling their differing lines always produces another valid hexagram. This is")
    print("like mixing colors — every combination is itself a color. Under this algebra,")
    print("certain sets of hexagrams form 'subgroups' (closed sets where combining any two")
    print("members stays in the set). This section lists the XOR products of the King Wen")
    print("pairs and checks whether the inverse-pair hexagrams are closed under XOR.")
    print("---")

    # Check which XOR subgroups exist among the 64 hexagrams
    # The identity element under XOR is 0b000000 (hexagram 2, all broken)


    print("XOR identity element: 0b000000 (hexagram 2, all broken)")
    print()

    # Self-inverse elements: hexagrams where XOR with themselves = identity (all of them!)
    # More interesting: which hexagrams are their own complement?
    # Under XOR, the complement is XOR with 0b111111
    print("--- Fixed points under complement (XOR 0b111111) ---")
    print("Hexagrams that are their own complement do not exist (since XOR with")
    print("0b111111 always flips all bits, no 6-bit value equals its own complement).")
    print()

    # Check the 32 King Wen pairs: do they form a quotient group?
    # Each pair {a, b} where b = reverse(a) or b = complement(a)
    print("--- King Wen pair XOR products ---")
    print("For each pair, XOR the two hexagrams to see what 'difference element' they produce.")
    print("If many pairs produce the same XOR product, the pairing has algebraic regularity.")
    print()
    xor_products = {}
    for index in range(0, 64, 2):
        product = binary_hexagrams[index] ^ binary_hexagrams[index + 1]
        product_pos = VAL_TO_POS[product]
        if product not in xor_products:
            xor_products[product] = []
        xor_products[product].append(index // 2)

    print(f"{'XOR Product':<14} {'Hexagram':>10} {'Pair count':>11}  Pairs")
    for product in sorted(xor_products.keys()):
        pos = VAL_TO_POS[product]
        pairs_str = ", ".join(f"{p*2+1}-{p*2+2}" for p in xor_products[product])
        print(f"  {bin(product)[2:].zfill(6)}   "
              f"{pos+1:02} {unicode_hexagrams[pos]}   "
              f"{len(xor_products[product]):>5}      {pairs_str}")

    print(f"\nUnique XOR products: {len(xor_products)} (out of 32 pairs)")
    print("If this number is small, the pairs share algebraic structure.")

    # Check: do the inverse pairs (all 8: 4 inverse-only + 4 also reverse) form a subgroup under XOR?
    print("\n--- Inverse pair XOR closure test ---")
    inverse_pairs = []
    for index in range(0, 64, 2):
        if binary_hexagrams[index] == binary_hexagrams[index+1] ^ 0b111111:
            inverse_pairs.extend([binary_hexagrams[index], binary_hexagrams[index+1]])

    # Test closure: XOR of any two members should be in the set
    inverse_set = set(inverse_pairs)
    closed = True
    for a in inverse_pairs:
        for b in inverse_pairs:
            if (a ^ b) not in inverse_set:
                closed = False
                break
        if not closed:
            break
    print(f"Inverse pair hexagrams ({len(inverse_pairs)} total): ", end="")
    print(", ".join(f"{VAL_TO_POS[v]+1:02}" for v in inverse_pairs))
    print(f"Closed under XOR: {'Yes — forms a subgroup' if closed else 'No — not a subgroup'}")

def print_sequences():
    """Compare King Wen against alternative historical orderings."""
    print("---")
    print("Alternative sequence comparison")
    print("The King Wen ordering is not the only way to arrange 64 hexagrams. The Fu Xi")
    print("(binary) sequence orders them by numerical value (0-63), which is mathematically natural")
    print("and is itself traditional: Shao Yong's (1011-1077) xiantian arrangement. The Mawangdui sequence was found on")
    print("silk manuscripts in a 168 BCE tomb and may represent an independent tradition.")
    print("Comparing the same analyses across orderings reveals what is unique to King Wen.")
    print("---")

    def analyze_ordering(order, name):
        """Compute difference statistics for a given ordering of binary hexagram values."""
        diffs = [bit_diff(order[i], order[i+1]) for i in range(len(order) - 1)]
        tally = [0] * 7
        for d in diffs:
            tally[d] += 1
        total = sum(diffs)
        return {
            "name": name,
            "diffs": diffs,
            "tally": tally,
            "total": total,
            "mean": total / len(diffs),
            "spark": "".join(SPARK[d] for d in diffs),
        }

    # King Wen
    kw = analyze_ordering(binary_hexagrams, "King Wen")

    # Fu Xi (natural binary order)
    fuxi_values = list(range(64))
    fx = analyze_ordering(fuxi_values, "Fu Xi (binary)")

    # Mawangdui
    mw_values = [binary_hexagrams[i] for i in mawangdui_kw_indices]
    mw = analyze_ordering(mw_values, "Mawangdui")

    # Comparison table
    orderings = [kw, fx, mw]
    print(f"{'Metric':<25}", end="")
    for o in orderings:
        print(f" {o['name']:>16}", end="")
    print()
    print(f"{'-'*25}", end="")
    for _ in orderings:
        print(f" {'-'*16}", end="")
    print()

    print(f"{'Total path length':<25}", end="")
    for o in orderings:
        print(f" {o['total']:>16}", end="")
    print()

    print(f"{'Mean change':<25}", end="")
    for o in orderings:
        print(f" {o['mean']:>16.2f}", end="")
    print()

    for n in range(7):
        has_any = any(o['tally'][n] > 0 for o in orderings)
        if has_any:
            print(f"{n}-line transitions{'':>7}", end="")
            for o in orderings:
                print(f" {o['tally'][n]:>16}", end="")
            print()

    print(f"\n{'Waves:'}")
    for o in orderings:
        print(f"  {o['name']:<20} {o['spark']}")

    # Highlight what makes King Wen unique
    print(f"\n--- What makes King Wen unique ---")
    print(f"Zero 5-line transitions: King Wen={kw['tally'][5]}, "
          f"Fu Xi={fx['tally'][5]}, Mawangdui={mw['tally'][5]}")
    print(f"Zero 0-line transitions: King Wen={kw['tally'][0]}, "
          f"Fu Xi={fx['tally'][0]}, Mawangdui={mw['tally'][0]}")

# --- PUBLISHED FIGURES, NOT TUNING KNOBS (C4, 2026-09-02) ------------------
# print_constraints() ran two hard-coded trial counts and took no argument, so
# `--trials` was silently ignored by `--constraints`.  The obvious repair —
# wiring `trials=args.trials` at the call site — would have moved the DEFAULT
# run from 10,000 permutations to 100,000 and, with it, the rule-of-three bound
# "less than 1 in 3,333" (= 10000/3), with NOTHING red anywhere.  Both figures
# are published: eight sites quote the trial count and four quote the bound,
# across documentation/GUIDE.md, documentation/MCKENNA.md and
# documentation/PROJECT_OVERVIEW.md, and documentation/ROAE_PY_CLI.md states
# outright that "passing --trials alongside --constraints has no effect on its
# output".
#
# So the counts are named here and the function is parameterised, while the
# call site deliberately passes NOTHING — the documented behaviour is kept, and
# the silent-ignore shape is gone.  `tests.py TestConstraintsTrialCountsPinned`
# makes the coupling mechanical: it reads the trial count and the bound out of
# the program's OWN output and requires every corpus site to agree, so wiring
# --trials in later is still allowed but is no longer silent — it goes red at
# the pages it would otherwise have invalidated.
CONSTRAINTS_TRIALS = 10000          # unconstrained permutations (--constraints)
CONSTRAINTS_COND_TRIALS = 100000    # pair-constrained permutations (same mode)


def print_constraints(trials=CONSTRAINTS_TRIALS,
                      cond_trials=CONSTRAINTS_COND_TRIALS):
    """Estimate how many orderings satisfy the known King Wen constraints.

    `trials` and `cond_trials` are published figures (see the note above the
    module constants); the CLI does NOT bind `--trials` to either of them, by
    design and by documentation."""
    _reseed(6)
    print("---")
    print("Constraint satisfaction analysis")
    print("The King Wen sequence satisfies several constraints simultaneously:")
    print("  1. All 32 consecutive pairs are either reverse or inverse (never unrelated)")
    print("  2. No consecutive hexagrams differ by exactly 5 lines")
    print("  3. No consecutive hexagrams are identical (0-line transitions)")
    print("How rare is it for a random ordering to satisfy all these at once? We test")
    print("random permutations against each constraint individually and combined.")
    print("---")

    values = list(binary_hexagrams)
    count_pairs_ok = 0
    count_no_five = 0
    count_both = 0

    for _ in range(trials):
        random.shuffle(values)

        # Check pair constraint: every consecutive pair is reverse or inverse
        pairs_ok = True
        for j in range(0, 64, 2):
            is_reverse = values[j] == reverse_6bit(values[j+1])
            is_inverse = values[j] == values[j+1] ^ 0b111111
            if not is_reverse and not is_inverse:
                pairs_ok = False
                break

        # Check no-5 constraint
        no_five = True
        for j in range(63):
            if bit_diff(values[j], values[j+1]) == 5:
                no_five = False
                break

        if pairs_ok:
            count_pairs_ok += 1
        if no_five:
            count_no_five += 1
        if pairs_ok and no_five:
            count_both += 1

    print(f"Results from {trials:,} random permutations:")
    print(f"  All pairs reverse/inverse:  {count_pairs_ok:>6,} ({count_pairs_ok/trials*100:.3f}%)")
    print(f"  No 5-line transitions:      {count_no_five:>6,} ({count_no_five/trials*100:.2f}%)")
    print(f"  Both constraints together:  {count_both:>6,} ({count_both/trials*100:.4f}%)")
    if count_both == 0:
        # Report the statistical upper bound: with 0 hits in N trials,
        # the 95% CI upper bound is approximately 3/N (rule of three)
        upper_bound = 3.0 / trials * 100
        print(f"  No random permutation satisfied both constraints.")
        print(f"  Statistical note: 0/{trials:,} gives a 95% upper bound of <{upper_bound:.4f}%")
        print(f"  (i.e., the true rate is less than ~1 in {trials//3:,}, but we cannot")
        print(f"  distinguish 'impossible' from 'extremely rare' with this sample size).")
    else:
        print(f"  Approximately 1 in {trials // count_both:,} random orderings satisfy both.")

    # --- Conditional probability: P(no-5 | pair structure) ---
    # The unconstrained test above conflates two probabilities. The critical
    # question is: among orderings that already satisfy the pair constraint,
    # how often does the no-5 property also hold?
    #
    # Within any reverse/inverse pair, the Hamming distance is always even
    # (reverse pairs) or exactly 6 (inverse pairs), so 5-line transitions
    # can NEVER occur within a pair. They can only occur at the 31 between-
    # pair boundaries. This makes no-5 potentially much more common among
    # pair-constrained orderings than among unconstrained ones.
    print()
    print("--- Conditional probability: P(no-5 | pair constraint) ---")
    print("The pair structure constrains transitions within pairs (always even or 6),")
    print("so 5-line transitions can only occur at the 31 between-pair boundaries.")
    print("How often do pair-constrained orderings also avoid 5-line transitions?")
    print("Sampled population: the 32 C1 pairs (reverse partner, else complement), orientations free --")
    print("one fixed pairing, a strict subset of the orderings test 1 above accepts (reverse OR complement at every pair).")
    paired = set()
    pairs = []
    for v in range(64):
        if v in paired:
            continue
        rev = reverse_6bit(v)
        inv = v ^ 0b111111
        if rev != v:
            partner = rev
        else:
            partner = inv
        pairs.append((v, partner))
        paired.add(v)
        paired.add(partner)

    cond_no_five = 0
    for _ in range(cond_trials):
        # Generate a random pair-constrained ordering:
        # shuffle the 32 pairs, flip each pair with 50% probability
        random.shuffle(pairs)
        seq = []
        for a, b in pairs:
            if random.random() < 0.5:
                seq.extend([a, b])
            else:
                seq.extend([b, a])

        # Check no-5 at the 31 between-pair boundaries
        has_five = False
        for j in range(31):
            if bit_diff(seq[2*j + 1], seq[2*j + 2]) == 5:
                has_five = True
                break
        if not has_five:
            cond_no_five += 1

    cond_pct = cond_no_five / cond_trials * 100
    print(f"  Pair-constrained trials: {cond_trials:,}")
    print(f"  Also satisfy no-5:       {cond_no_five:,} ({cond_pct:.2f}%)")
    if cond_no_five > 0:
        print(f"  Approximately 1 in {cond_trials // cond_no_five:,} pair-constrained orderings avoid 5-line transitions.")
    else:
        print(f"  No pair-constrained orderings avoided 5-line transitions (0/{cond_trials:,}).")
    if cond_pct > 10:
        print(f"  The no-5 property is COMMON among pair-constrained orderings.")
        print(f"  The pair structure alone largely explains the absence of 5-line transitions.")
    elif cond_pct > 1:
        print(f"  The no-5 property is uncommon but not extraordinary among pair-constrained orderings.")
    else:
        print(f"  The no-5 property remains rare even among pair-constrained orderings.")

    # --- Sensitivity analysis: reversed bit convention ---
    # What if bit 0 = top line instead of bottom? This reverses all 6-bit values. Bit reversal
    # preserves Hamming distance and commutes with reversal and complement, so the wave and pair types cannot change.
    # We test whether the key properties still hold under the alternative convention.
    print()
    print("--- Sensitivity analysis: reversed bit convention ---")
    print("What if bit 0 = top line instead of bottom? All binary values reverse; bit reversal")
    print("preserves Hamming distance and pair types, so these are checks of the code. Key properties tested:")
    rev_hexagrams = [reverse_6bit(b) for b in binary_hexagrams]

    # Check pair structure under reversed convention
    rev_pairs_ok = True
    for j in range(0, 64, 2):
        is_rev = rev_hexagrams[j] == reverse_6bit(rev_hexagrams[j+1])
        is_inv = rev_hexagrams[j] == rev_hexagrams[j+1] ^ 0b111111
        if not is_rev and not is_inv:
            rev_pairs_ok = False
            break

    # Check no-5 under reversed convention
    rev_no_five = True
    rev_diffs = [bit_diff(rev_hexagrams[i], rev_hexagrams[i+1]) for i in range(63)]
    for d in rev_diffs:
        if d == 5:
            rev_no_five = False
            break

    # Entropy under reversed convention
    def shannon_ent(values):
        counts = {}
        for v in values:
            counts[v] = counts.get(v, 0) + 1
        total = len(values)
        ent = 0
        for c in counts.values():
            if c > 0:
                p = c / total
                ent -= p * math.log2(p)
        return ent

    orig_diffs = compute_diffs(wrap=False)
    orig_ent = shannon_ent(orig_diffs)
    rev_ent = shannon_ent(rev_diffs)
    orig_path = sum(orig_diffs)
    rev_path = sum(rev_diffs)
    waves_identical = (orig_diffs == rev_diffs)

    print(f"  Pair structure preserved:  {'Yes' if rev_pairs_ok else 'NO — CHANGES'}")
    print(f"  No-5 property preserved:   {'Yes' if rev_no_five else 'NO — CHANGES'}")
    print(f"  Difference wave identical: {'Yes' if waves_identical else 'No — wave changes'}")
    print(f"  Original entropy: {orig_ent:.4f}, reversed: {rev_ent:.4f}")
    print(f"  Original path length: {orig_path}, reversed: {rev_path}")
    if rev_pairs_ok and rev_no_five and waves_identical:
        print("  All key properties are invariant under bit reversal.")
    elif rev_pairs_ok and rev_no_five:
        print("  Key structural properties hold, but wave details differ.")
    else:
        print("  WARNING: Key properties change under the alternative convention.")

def print_barchart():
    """Print an ASCII bar chart of the difference wave."""
    print("---")
    print("Difference wave bar chart")
    print("A visual representation of the first-order difference wave. Each column shows")
    print("how many lines changed in that transition. The horizontal axis is the position")
    print("in the King Wen sequence (1-63), the vertical axis is the number of lines")
    print("changed (1-6). This makes the wave pattern easier to see than a list of numbers.")
    print("---")

    diffs = compute_diffs(wrap=False)

    # Print top-down, row by row (6 down to 1)
    for level in range(6, 0, -1):
        print(f"  {level} |", end="")
        for d in diffs:
            if d >= level:
                print("#", end="")
            else:
                print(" ", end="")
        print("|")

    # X-axis
    print(f"    +{'-'*63}+")
    # Position markers every 10
    print(f"     ", end="")
    for i in range(63):
        if (i + 1) % 10 == 0:
            print(f"{i+1:>2}"[0], end="")
        else:
            print(" ", end="")
    print()
    print(f"     ", end="")
    for i in range(63):
        if (i + 1) % 10 == 0:
            print(f"{i+1:>2}"[1], end="")
        else:
            print(" ", end="")
    print()

_LOOKUP_KEYS_HINT = ("Accepted keys: a King Wen number (1-64) or a trigram-derived label such as "
                     "\"Water over Thunder\"; traditional and translated titles (Qian, 乾, Zhun) "
                     "were removed 2026-08-27 and are not accepted.")


def print_lookup(query):
    """Look up a specific hexagram by number or trigram-derived label (see _LOOKUP_KEYS_HINT)."""
    if not query.strip():   # an empty key matched every label; it is an invalid argument, exit 2 (ROAE_PY_CLI.md)
        print("Expected a hexagram number (1-64) or a trigram-derived label, got an empty key."); sys.exit(2)
    # Try to parse as number
    idx = None
    try:
        num = int(query)
        if 1 <= num <= 64:
            idx = num - 1
    except ValueError:
        pass

    # Try to match by name (case-insensitive substring)
    if idx is None:
        query_lower = query.lower()
        matches = [(i, n) for i, n in enumerate(hexagram_names)
                   if query_lower in n.lower()]
        if len(matches) == 1:
            idx = matches[0][0]
        elif len(matches) > 1:
            print(f"Multiple matches for '{query}':")
            for i, n in matches:
                print(f"  {i+1:02} {unicode_hexagrams[i]} {n}")
            return
        else:
            print(f"No hexagram found matching '{query}'.")
            print(_LOOKUP_KEYS_HINT)
            sys.exit(2)   # a key that names no hexagram is an invalid argument, as for --explain (ROAE_PY_CLI.md)

    b = binary_hexagrams[idx]
    bits = bin(b)[2:].zfill(6)
    upper = upper_trigram(b)
    lower = lower_trigram(b)
    _, up, um = trigram_names[upper]
    _, lp, lm = trigram_names[lower]
    nuc_val = nuclear_hexagram(b)
    nuc_pos = VAL_TO_POS[nuc_val]
    comp_val = b ^ 0b111111
    comp_pos = VAL_TO_POS[comp_val]
    rev_val = reverse_6bit(b)
    rev_pos = VAL_TO_POS[rev_val]

    print(f"---")
    print(f"Hexagram {idx+1}: {unicode_hexagrams[idx]}  {hexagram_names[idx]}")
    print(f"---")
    print(f"Binary:     {bits}")
    print(f"Decimal:    {b}")
    print()

    # Draw the hexagram as lines
    print("  Lines (top to bottom):")
    for line in range(5, -1, -1):
        bit = (b >> line) & 1
        if bit:
            print(f"    --------- (yang, line {line+1})")
        else:
            print(f"    ---   --- (yin,  line {line+1})")
    print()

    print(f"  Upper trigram: {up} ({um})")
    print(f"  Lower trigram: {lp} ({lm})")
    print(f"  Nuclear:       {nuc_pos+1:02} {unicode_hexagrams[nuc_pos]} {hexagram_names[nuc_pos]}")
    print(f"  Complement:    {comp_pos+1:02} {unicode_hexagrams[comp_pos]} {hexagram_names[comp_pos]}")
    print(f"  Reverse:       {rev_pos+1:02} {unicode_hexagrams[rev_pos]} {hexagram_names[rev_pos]}")

    # Pair info
    if idx % 2 == 0:
        partner = idx + 1
    else:
        partner = idx - 1
    pb = binary_hexagrams[partner]
    if b == reverse_6bit(pb):
        rel = "Reverse"
    elif b == pb ^ 0b111111:
        rel = "Inverse"
    else:
        rel = "Neither"
    print(f"  Pair partner:  {partner+1:02} {unicode_hexagrams[partner]} "
          f"{hexagram_names[partner]} ({rel})")

    # Neighbors in sequence
    print()
    if idx > 0:
        d = bit_diff(binary_hexagrams[idx-1], b)
        print(f"  Previous: {idx:02} {unicode_hexagrams[idx-1]} "
              f"{hexagram_names[idx-1]} (diff: {d})")
    if idx < 63:
        d = bit_diff(b, binary_hexagrams[idx+1])
        print(f"  Next:     {idx+2:02} {unicode_hexagrams[idx+1]} "
              f"{hexagram_names[idx+1]} (diff: {d})")

def print_compare(a_query, b_query):
    """Compare two specific hexagrams."""


    def resolve(query):
        try:
            num = int(query)
            if 1 <= num <= 64:
                return num - 1
        except ValueError:
            pass
        query_lower = query.lower()
        matches = [i for i, n in enumerate(hexagram_names) if query_lower in n.lower()]
        if len(matches) == 1:
            return matches[0]
        return None

    idx_a = resolve(a_query)
    idx_b = resolve(b_query)

    if idx_a is None:
        print(f"Could not find hexagram: {a_query}")
        print(_LOOKUP_KEYS_HINT)
        sys.exit(2)   # as for --lookup and --explain (ROAE_PY_CLI.md)
    if idx_b is None:
        print(f"Could not find hexagram: {b_query}")
        print(_LOOKUP_KEYS_HINT)
        sys.exit(2)   # as for --lookup and --explain (ROAE_PY_CLI.md)

    a = binary_hexagrams[idx_a]
    b = binary_hexagrams[idx_b]
    bits_a = bin(a)[2:].zfill(6)
    bits_b = bin(b)[2:].zfill(6)

    print(f"---")
    print(f"Comparing hexagram {idx_a+1} and {idx_b+1}")
    print(f"---")
    print(f"  {idx_a+1:02} {unicode_hexagrams[idx_a]} {hexagram_names[idx_a]:<30} {bits_a}")
    print(f"  {idx_b+1:02} {unicode_hexagrams[idx_b]} {hexagram_names[idx_b]:<30} {bits_b}")
    print()

    # Hamming distance
    d = bit_diff(a, b)
    diff_bits = a ^ b
    changed = [i+1 for i in range(6) if diff_bits & (1 << i)]
    print(f"  Hamming distance: {d} line(s) differ")
    if changed:
        print(f"  Changed lines:    {', '.join(str(c) for c in changed)}")
    print()

    # Relationships
    is_reverse = a == reverse_6bit(b)
    is_inverse = a == b ^ 0b111111
    is_complement = is_inverse
    nuc_a = nuclear_hexagram(a)
    nuc_b = nuclear_hexagram(b)

    relationships = []
    if is_reverse:
        relationships.append("Reverse (one is the other flipped upside down)")
    if is_inverse:
        relationships.append("Inverse/Complement (every line toggled)")
    if nuc_a == b:
        relationships.append(f"{idx_a+1} contains {idx_b+1} as its nuclear hexagram")
    if nuc_b == a:
        relationships.append(f"{idx_b+1} contains {idx_a+1} as its nuclear hexagram")
    if nuc_a == nuc_b:
        nuc_pos = VAL_TO_POS[nuc_a]
        relationships.append(f"Share the same nuclear hexagram: "
                           f"{nuc_pos+1:02} {hexagram_names[nuc_pos]}")
    if upper_trigram(a) == upper_trigram(b):
        _, p, m = trigram_names[upper_trigram(a)]
        relationships.append(f"Share upper trigram: {p} ({m})")
    if lower_trigram(a) == lower_trigram(b):
        _, p, m = trigram_names[lower_trigram(a)]
        relationships.append(f"Share lower trigram: {p} ({m})")

    if relationships:
        print("  Relationships:")
        for r in relationships:
            print(f"    - {r}")
    else:
        print("  No direct structural relationship found.")

    # Distance in the sequence
    seq_dist = abs(idx_a - idx_b)
    print(f"\n  Distance in King Wen sequence: {seq_dist} positions apart")

def print_help_sections():
    """Print descriptions of all available sections without running them."""
    sections = [
        ("--table", "Hexagram reference table with binary encoding, trigrams, and names"),
        ("--pairs", "Reverse vs. inverse pair analysis — tests the pairing structure"),
        ("--wave", "First-order difference wave — the core 'signal' of the King Wen sequence"),
        ("--trigrams", "Trigram frequency, transitions, and 8x8 transition matrices"),
        ("--nuclear", "Nuclear hexagram chains — hidden inner hexagram derivations"),
        ("--lines", "Line change positional analysis — which lines change most often"),
        ("--complements", "Complement distance — where each hexagram's complement sits"),
        ("--palindromes", "Palindrome search in the difference wave"),
        ("--canons", "Upper Canon (1-30) vs. Lower Canon (31-64) statistical comparison"),
        ("--hamming", "Full 64x64 Hamming distance matrix"),
        ("--autocorrelation", "Autocorrelation — tests for hidden periodicity"),
        ("--entropy", "Shannon entropy — how structured vs. random the wave is"),
        ("--path", "Graph theory path analysis — is King Wen an efficient route?"),
        ("--stats", "Monte Carlo — probability of the 'no 5-line transitions' property"),
        ("--fft", "Spectral analysis (DFT) — frequency decomposition of the wave"),
        ("--markov", "Markov chain — do difference values predict the next value?"),
        ("--graycode", "Gray code comparison — King Wen vs. theoretically smoothest path"),
        ("--symmetry", "XOR group algebra — algebraic structure of the pairing system"),
        ("--sequences", "Compare King Wen vs. Fu Xi vs. Mawangdui orderings"),
        ("--constraints", "Constraint satisfaction — how rare is King Wen's combined properties?"),
        ("--barchart", "ASCII bar chart visualization of the difference wave"),
        ("--windowed-entropy", "Sliding window entropy — where structure concentrates"),
        ("--mutual-info", "Mutual information between upper/lower trigram changes"),
        ("--bootstrap", "Bootstrap confidence intervals for Monte Carlo estimates"),
        ("--yinyang", "Yin-yang balance wave through the sequence"),
        ("--parity", "Odd-vs-even transition parity (McKenna 25/75), linear + circular"),
        ("--neighborhoods", "Hamming distance-1 neighborhoods for each hexagram"),
        ("--recurrence", "Recurrence plot — where the difference wave repeats"),
        ("--codons", "DNA codon mapping — structural comparison with genetics"),
        ("", ""),
        ("--lookup N", "Look up a hexagram by number (1-64) or trigram-derived label"),
        ("--compare A B", "Compare two hexagrams (by number or trigram-derived label)"),
        ("--cast", "Simulate an I Ching reading (three-coin method)"),
        ("--explain N", "Walk through transition N step by step (1-63)"),
        ("--self-test", "Run mathematical invariant checks"),
        ("--grammar-search", "U2: MDL-charged search for constraints beyond C1-C5"),
        ("", ""),
        ("--json", "Export hexagram data (writes hexagrams.json)"),
        ("--csv", "Export hexagram data (writes hexagrams.csv)"),
        ("--dot", "Export Graphviz graph (writes wave.dot, + .png/.svg if Graphviz installed)"),
        ("--svg", "Export hexagram line diagrams (writes hexagrams.svg)"),
        ("--html", "Export HTML report (writes report.html)"),
        ("--markdown", "Export Markdown report (writes report.md)"),
        ("--midi", "Export difference wave (writes wave.mid)"),
    ]
    print("---")
    print("Available analysis sections")
    print("Run with no flags for all sections, or select specific ones.")
    print("---")
    for flag, desc in sections:
        if flag:
            print(f"  {flag:<22} {desc}")
        else:
            print()

def print_self_test():
    """Run mathematical invariant checks to verify data integrity."""
    print("---")
    print("Self-test: mathematical invariant checks")
    print("---")

    passed = 0
    failed = 0

    def check(name, condition):
        nonlocal passed, failed
        status = "PASS" if condition else "FAIL"
        if condition:
            passed += 1
        else:
            failed += 1
        print(f"  [{status}] {name}")

    # Data integrity
    check("64 unicode hexagrams", len(unicode_hexagrams) == 64)
    check("64 binary hexagrams", len(binary_hexagrams) == 64)
    check("64 hexagram names", len(hexagram_names) == 64)
    check("8 trigram definitions", len(trigram_names) == 8)
    check("64 Mawangdui indices", len(mawangdui_kw_indices) == 64)

    # All binary values are valid 6-bit numbers
    check("All binary values 0-63", all(0 <= b <= 63 for b in binary_hexagrams))

    # All 64 binary values are unique (it's a permutation of some subset)
    check("All binary values unique", len(set(binary_hexagrams)) == 64)

    # All 64 possible 6-bit values are present
    check("All 64 possible values present", set(binary_hexagrams) == set(range(64)))

    # Mawangdui indices are valid
    check("Mawangdui indices valid (0-63)", all(0 <= i <= 63 for i in mawangdui_kw_indices))
    check("Mawangdui indices all unique", len(set(mawangdui_kw_indices)) == 64)

    # Pair structure: every pair is reverse or inverse
    all_pairs_ok = True
    for i in range(0, 64, 2):
        is_rev = binary_hexagrams[i] == reverse_6bit(binary_hexagrams[i+1])
        is_inv = binary_hexagrams[i] == binary_hexagrams[i+1] ^ 0b111111
        if not is_rev and not is_inv:
            all_pairs_ok = False
            break
    check("All 32 pairs are reverse or inverse", all_pairs_ok)

    # Within-pair distances are never 5 (always even for reverse, 6 for inverse)
    no_five_within = True
    for i in range(0, 64, 2):
        d = bit_diff(binary_hexagrams[i], binary_hexagrams[i+1])
        if d == 5:
            no_five_within = False
            break
    check("No within-pair 5-line distances", no_five_within)

    # No 5-line transitions
    no_five = True
    for i in range(63):
        if bit_diff(binary_hexagrams[i], binary_hexagrams[i+1]) == 5:
            no_five = False
            break
    check("No 5-line transitions in sequence", no_five)

    # No 0-line transitions (no duplicates adjacent)
    no_zero = True
    for i in range(63):
        if binary_hexagrams[i] == binary_hexagrams[i+1]:
            no_zero = False
            break
    check("No 0-line transitions (no adjacent duplicates)", no_zero)

    # Yin-yang balance
    total_yang = sum(bin(b).count("1") for b in binary_hexagrams)
    total_yin = 64 * 6 - total_yang
    check("Perfect yin-yang balance (192 each)", total_yang == 192 and total_yin == 192)

    # Each trigram appears exactly 8 times in upper and lower positions
    upper_ok = True
    lower_ok = True
    for t in trigram_names:
        uc = sum(1 for b in binary_hexagrams if upper_trigram(b) == t)
        lc = sum(1 for b in binary_hexagrams if lower_trigram(b) == t)
        if uc != 8:
            upper_ok = False
        if lc != 8:
            lower_ok = False
    check("Each trigram appears 8 times as upper", upper_ok)
    check("Each trigram appears 8 times as lower", lower_ok)

    # VAL_TO_POS is consistent
    check("VAL_TO_POS has 64 entries", len(VAL_TO_POS) == 64)
    vtp_ok = all(binary_hexagrams[VAL_TO_POS[b]] == b for b in VAL_TO_POS)
    check("VAL_TO_POS maps correctly", vtp_ok)

    # reverse_6bit is its own inverse
    rev_ok = all(reverse_6bit(reverse_6bit(b)) == b for b in range(64))
    check("reverse_6bit is self-inverse", rev_ok)

    # XOR complement is self-inverse
    comp_ok = all((b ^ 0b111111) ^ 0b111111 == b for b in range(64))
    check("XOR complement is self-inverse", comp_ok)

    # --- Path-length bounds and the greedy baseline (Codex v2 F61 #4 / L17 #1,
    # landed 2026-09-03). RE-DERIVED, NOT PINNED: a bare `MAX_PATH == 347` would
    # pass just as contentedly if the reasoning behind it were wrong, which is how
    # 378 survived. Each half of the bound is recomputed and the witness that
    # attains it is rebuilt and re-checked from scratch. ---
    check("path: MAX_PATH = 32*6 + 31*5 = 347", MAX_PATH == 32 * 6 + 31 * 5 == 347)
    check("path: every vertex has exactly ONE distance-6 neighbour",
          all(sum(1 for w in range(64) if bit_diff(v, w) == 6) == 1 for v in range(64)))
    _w = max_path_witness()
    check("path: max-bound witness is a permutation of 0..63",
          sorted(_w) == list(range(64)))
    check("path: max-bound witness attains MAX_PATH exactly",
          sum(bit_diff(_w[k], _w[k + 1]) for k in range(63)) == MAX_PATH)
    _g6 = [k ^ (k >> 1) for k in range(64)]
    check("path: 6-bit Gray code attains the minimum of 63",
          sorted(_g6) == list(range(64))
          and sum(bit_diff(_g6[k], _g6[k + 1]) for k in range(63)) == 63)
    check("path: greedy nearest-neighbour total = 63 (value tie rule)",
          greedy_nn_total()[0] == 63)
    # The leak this replaced was invisible to any check that only pinned the number:
    # 75 was a stable, reproducible constant. What makes it visible is asking whether
    # the answer MOVES when the sequence does. Two deterministic re-orderings, same
    # start vertex; the pre-2026-09-03 index-order loop fails this.
    _saved = binary_hexagrams[:]
    _indep = True
    try:
        for _perm in (list(reversed(_saved)), _saved[17:] + _saved[:17]):
            binary_hexagrams[:] = _perm
            if greedy_nn_total(_saved[0])[0] != 63:
                _indep = False
    finally:
        binary_hexagrams[:] = _saved
    check("path: greedy total is invariant under re-ordering the sequence", _indep)

    # --- Codon degeneracy neighbourhood (Codex v2 L17 #2, landed 2026-09-03). ---
    _cp, _ctot, _cbp, _cbt = codon_degeneracy()
    check("codons: single-base neighbourhood is 64*3*3 = 576 directed moves",
          _ctot == 64 * 3 * 3 == 576)
    check("codons: single-base moves preserving the amino acid = 138", _cp == 138)
    check("codons: bit-flip subset is 64*6 = 384 moves, 100 preserved",
          _cbt == 64 * 6 == 384 and _cbp == 100)
    check("codons: the bit-flip subset omits 192 of the 576 moves",
          _ctot - _cbt == 192)
    _cua, _cuc = 0b010010, 0b010001
    check("codons: CUA/CUC is synonymous and NOT a single bit flip",
          val_to_codon(_cua) == "CUA" and val_to_codon(_cuc) == "CUC"
          and codon_table[val_to_codon(_cua)] == codon_table[val_to_codon(_cuc)] == "Leu"
          and bit_diff(_cua, _cuc) == 2)

    # --- Pre-registered H1/H3 evaluator pins (--prereg-h1h3; frozen spec
    # 2026-07-26). These pin the evaluators to independently-verified
    # values — they are correctness constants, NEVER thresholds. ---
    pc = _GS_PC
    s = binary_hexagrams
    kw_a, kw_p, kw_q, kw_par = _ph_stats(list(s))
    check("prereg: A(KW) = 648 (= f4p dist_autocorr kw)", kw_a == 648)
    check("prereg: P(KW) = 5", kw_p == 5)
    check("prereg: Q(KW) = 2", kw_q == 2)
    check("prereg: parity shadow holds on KW", kw_par)
    d6 = set(j for j in range(1, 33) if pc[s[2*j-2] ^ s[2*j-1]] == 6)
    check("prereg: D6(KW) = {1,6,9,14,15,27,31,32}",
          d6 == {1, 6, 9, 14, 15, 27, 31, 32})
    m1 = set(j for j in range(1, 32) if pc[s[2*j-1] ^ s[2*j]] == 1)
    check("prereg: M1(KW) = {26,30}", m1 == {26, 30})
    check("prereg: T2 closed-form cut floor((211^2-827)/63) = 693",
          (211 * 211 - 827) // 63 == 693)
    wp, bd = {}, {}
    for i in range(63):
        d = pc[s[i] ^ s[i+1]]
        h = wp if i % 2 == 0 else bd
        h[d] = h.get(d, 0) + 1
    check("prereg: within-pair distance multiset {2:12,4:12,6:8}",
          wp == {2: 12, 4: 12, 6: 8})
    check("prereg: boundary distance multiset {1:2,2:8,3:13,4:7,6:1}",
          bd == {1: 2, 2: 8, 3: 13, 4: 7, 6: 1})
    # _ph_median frozen rules on toy histograms (both parities, ties).
    check("prereg: median 'le' odd n", _ph_median({1: 1, 2: 1, 3: 1}, "le") == 2)
    check("prereg: median 'le' even n (lower median)",
          _ph_median({1: 1, 2: 1, 3: 1, 4: 1}, "le") == 2)
    check("prereg: median 'le' ties", _ph_median({5: 9, 7: 1}, "le") == 5)
    check("prereg: median 'ge' odd n", _ph_median({1: 1, 2: 1, 3: 1}, "ge") == 2)
    check("prereg: median 'ge' even n (upper median)",
          _ph_median({1: 1, 2: 1, 3: 1, 4: 1}, "ge") == 3)
    check("prereg: median 'ge' ties", _ph_median({5: 9, 7: 1}, "ge") == 5)
    check("prereg: median 'le' vs 'ge' single bin",
          _ph_median({4: 10}, "le") == 4 and _ph_median({4: 10}, "ge") == 4)

    print(f"\n  {passed} passed, {failed} failed, {passed + failed} total")
    if failed == 0:
        print("  All checks passed.")
    else:
        print("  WARNING: some checks failed — data may be corrupted.")
    # 🔴 FAIL-OPEN, found by the v2 CODE review and reproduced in-process: this printed
    # "28 passed, 9 failed" and then returned None, main() called it bare and returned, and the
    # process exited 0. The self-test of the public-facing tool could not be used as a CI gate --
    # a caller checking the exit status saw success while the tool was telling a human it had
    # failed. Return the failure count so the caller can exit non-zero.
    return failed

def print_windowed_entropy():
    """Compute Shannon entropy over a sliding window of the difference wave."""
    print("---")
    print("Windowed entropy analysis")
    print("Instead of one entropy value for the whole wave, we slide a window across it")
    print("and compute entropy locally. This reveals WHERE in the sequence structure")
    print("concentrates (low entropy = predictable) vs. dissolves (high entropy = varied).")
    print("Dips in the curve mark regions with repetitive transition patterns.")
    print("---")

    diffs = compute_diffs(wrap=False)
    window = 15  # Window size

    def shannon_entropy(values):
        counts = {}
        for v in values:
            counts[v] = counts.get(v, 0) + 1
        total = len(values)
        entropy = 0
        for count in counts.values():
            if count > 0:
                p = count / total
                entropy -= p * math.log2(p)
        return entropy

    print(f"Window size: {window}")
    print(f"{'Center':>6} {'Entropy':>8} {'':>2} Visualization")
    print(f"{'------':>6} {'-------':>8} {'':>2} -------------")

    entropies = []
    for i in range(len(diffs) - window + 1):
        chunk = diffs[i:i + window]
        e = shannon_entropy(chunk)
        entropies.append(e)
        center = i + window // 2 + 1
        bar_len = int(e / math.log2(6) * 40)
        bar = "#" * bar_len
        print(f"{center:>6} {e:>8.4f}   {bar}")

    mean_e = sum(entropies) / len(entropies)
    min_e = min(entropies)
    max_e = max(entropies)
    min_pos = entropies.index(min_e) + window // 2 + 1
    max_pos = entropies.index(max_e) + window // 2 + 1

    print(f"\nMean windowed entropy: {mean_e:.4f}")
    print(f"Min entropy: {min_e:.4f} at position {min_pos} (most structured)")
    print(f"Max entropy: {max_e:.4f} at position {max_pos} (most varied)")

    spark = ""
    for e in entropies:
        level = int(e / math.log2(6) * 6)
        spark += SPARK[min(level, 6)]
    print(f"\nEntropy spark: {spark}")

    print("\n--- Methodological note ---")
    print("Windowed entropy is an exploratory visualization, not a statistical test.")
    print("Apparent patterns (dips and peaks) are expected from random variation in a")
    print("short sequence. Without a null model, no significance can be assigned to")
    print("specific regions. Interpret as descriptive, not inferential.")

def print_mutual_info():
    """Mutual information between upper and lower trigram transitions."""
    _reseed(7)
    print("---")
    print("Mutual information: upper vs. lower trigram transitions")
    print("When two consecutive hexagrams differ, do the upper and lower trigrams change")
    print("independently, or is knowing that the upper trigram changed informative about")
    print("whether the lower trigram also changed? Mutual information quantifies this:")
    print("  0 bits = completely independent (knowing one tells you nothing about the other)")
    print("  higher = correlated (they tend to change together or stay together)")
    print("---")

    # For each transition, record whether upper and lower trigrams changed
    upper_changed = []
    lower_changed = []
    for i in range(63):
        uc = upper_trigram(binary_hexagrams[i]) != upper_trigram(binary_hexagrams[i+1])
        lc = lower_trigram(binary_hexagrams[i]) != lower_trigram(binary_hexagrams[i+1])
        upper_changed.append(1 if uc else 0)
        lower_changed.append(1 if lc else 0)

    n = len(upper_changed)

    # Joint and marginal probabilities
    joint = {}
    for u, l in zip(upper_changed, lower_changed):
        key = (u, l)
        joint[key] = joint.get(key, 0) + 1

    p_upper = [0, 0]
    p_lower = [0, 0]
    for u in upper_changed:
        p_upper[u] += 1
    for l in lower_changed:
        p_lower[l] += 1

    # Mutual information: I(U;L) = sum P(u,l) * log2(P(u,l) / (P(u)*P(l)))
    mi = 0
    for (u, l), count in joint.items():
        p_ul = count / n
        p_u = p_upper[u] / n
        p_l = p_lower[l] / n
        if p_ul > 0 and p_u > 0 and p_l > 0:
            mi += p_ul * math.log2(p_ul / (p_u * p_l))

    print("Joint distribution of trigram changes:")
    print(f"  {'':>20} Lower unchanged  Lower changed")
    for u_val, u_label in [(0, "Upper unchanged"), (1, "Upper changed  ")]:
        row = f"  {u_label}     "
        for l_val in [0, 1]:
            count = joint.get((u_val, l_val), 0)
            pct = count / n * 100
            row += f"    {count:2} ({pct:5.1f}%)    "
        print(row)

    print(f"\nMutual information: {mi:.4f} bits")
    # Maximum possible MI for binary variables
    max_mi = min(-sum(p/n * math.log2(p/n) for p in p_upper if p > 0),
                 -sum(p/n * math.log2(p/n) for p in p_lower if p > 0))
    if max_mi > 0:
        print(f"Normalized MI: {mi/max_mi:.4f} (0=independent, 1=perfectly correlated)")

    # Compare against random permutations
    trials = 5000
    random_mis = []
    values = list(binary_hexagrams)
    for _ in range(trials):
        random.shuffle(values)
        r_joint = {}
        for i in range(63):
            uc = 1 if upper_trigram(values[i]) != upper_trigram(values[i+1]) else 0
            lc = 1 if lower_trigram(values[i]) != lower_trigram(values[i+1]) else 0
            key = (uc, lc)
            r_joint[key] = r_joint.get(key, 0) + 1
        r_pu = [sum(1 for i in range(63) if (upper_trigram(values[i]) != upper_trigram(values[i+1])) == bool(v)) for v in [0, 1]]
        r_pl = [sum(1 for i in range(63) if (lower_trigram(values[i]) != lower_trigram(values[i+1])) == bool(v)) for v in [0, 1]]
        r_mi = 0
        for (u, l), count in r_joint.items():
            p_ul = count / 63
            p_u = r_pu[u] / 63
            p_l = r_pl[l] / 63
            if p_ul > 0 and p_u > 0 and p_l > 0:
                r_mi += p_ul * math.log2(p_ul / (p_u * p_l))
        random_mis.append(r_mi)

    mean_rmi = sum(random_mis) / len(random_mis)
    below = sum(1 for r in random_mis if r < mi)
    print(f"\nMean MI of random permutations: {mean_rmi:.4f} bits")
    print(f"King Wen percentile: {below/len(random_mis)*100:.1f}%")

    # Full 8-state MI: use actual trigram identities, not just changed/unchanged
    print(f"\n--- Full 8-state trigram mutual information ---")
    print("Using actual trigram identities (8 possible values each) rather than")
    print("binary changed/unchanged, which preserves more information.")

    # For each transition, record the (upper_from, upper_to) and (lower_from, lower_to)
    # Then compute MI between upper_to and lower_to conditioned on the transition
    upper_vals = [upper_trigram(binary_hexagrams[i]) for i in range(64)]
    lower_vals = [lower_trigram(binary_hexagrams[i]) for i in range(64)]

    # MI between upper and lower trigram of each hexagram (static)
    joint8 = {}
    for i in range(64):
        key = (upper_vals[i], lower_vals[i])
        joint8[key] = joint8.get(key, 0) + 1

    p_u8 = {}
    p_l8 = {}
    for i in range(64):
        p_u8[upper_vals[i]] = p_u8.get(upper_vals[i], 0) + 1
        p_l8[lower_vals[i]] = p_l8.get(lower_vals[i], 0) + 1

    mi8 = 0
    for (u, l), count in joint8.items():
        p_ul = count / 64
        p_u = p_u8[u] / 64
        p_l = p_l8[l] / 64
        if p_ul > 0 and p_u > 0 and p_l > 0:
            mi8 += p_ul * math.log2(p_ul / (p_u * p_l))

    # For a complete set of 64 hexagrams (all combinations), MI should be 0
    print(f"MI(upper, lower) across all 64 hexagrams: {mi8:.6f} bits")
    print("(Expected: 0.0 — since all 64 combinations appear exactly once,")
    print("the trigrams are perfectly independent in the static set.)")
    print("Note: with all 64 upper/lower trigram combinations present exactly once,")
    print("independence is expected by construction (the full 8x8 Cartesian product).")

def print_bootstrap(trials=100000):
    """Bootstrap confidence intervals for Monte Carlo results."""
    _reseed(8)
    print("---")
    print("Bootstrap confidence intervals")
    print("The Monte Carlo results (e.g., '0.18% of random orderings avoid 5-line")
    print("transitions') are estimates based on sampling. Bootstrap resampling quantifies")
    print("how precise those estimates are by repeatedly resampling from the results and")
    print("computing confidence intervals. Narrower intervals = more reliable estimates.")
    print("---")

    # Run the base Monte Carlo
    values = list(binary_hexagrams)
    results = []  # 1 = no five, 0 = has five
    step = max(1, trials // 40)
    for t in range(trials):
        if t % step == 0:
            progress_bar(t, trials, "Sampling")
        random.shuffle(values)
        has_five = any(bit_diff(values[i], values[i+1]) == 5 for i in range(63))
        results.append(0 if has_five else 1)
    progress_bar(trials, trials, "Sampling")

    base_rate = sum(results) / len(results) * 100

    # Bootstrap: resample with replacement 1000 times
    n_bootstrap = 1000
    boot_rates = []
    boot_step = max(1, n_bootstrap // 40)
    for b in range(n_bootstrap):
        if b % boot_step == 0:
            progress_bar(b, n_bootstrap, "Resampling")
        sample = [results[random.randint(0, len(results)-1)] for _ in range(len(results))]
        boot_rates.append(sum(sample) / len(sample) * 100)
    progress_bar(n_bootstrap, n_bootstrap, "Resampling")

    boot_rates.sort()
    ci_lower = boot_rates[int(n_bootstrap * 0.025)]
    ci_upper = boot_rates[int(n_bootstrap * 0.975)]

    print(f"Base trials: {trials:,}")
    print(f"Bootstrap resamples: {n_bootstrap}")
    print(f"\nNo-5-line-transition rate: {base_rate:.3f}%")
    _hits = sum(results)  # Q-751 / V3A-098#2: resampling an all-0 (or all-1) vector gives a zero-width interval; use the rule of three
    print(f"95% confidence interval: [{ci_lower:.3f}%, {ci_upper:.3f}%]\nInterval width: {ci_upper - ci_lower:.3f} percentage points" if 0 < _hits < trials else f"95% bound (rule of three, {_hits:,}/{trials:,} hits; the bootstrap cannot resample a constant vector): " + (f"< {300.0 / trials:.3f}%" if _hits == 0 else f"> {100 - 300.0 / trials:.3f}%") if trials >= 3 else f"No interval: {_hits:,}/{trials:,} hits is a constant vector and {trials} trial(s) is below the rule of three's n >= 3 (G5b, F04-014#3)")

    if base_rate > 0:
        approx_ratio = 100 / base_rate
        ci_ratio_lower = 100 / ci_upper if ci_upper > 0 else float('inf')
        ci_ratio_upper = 100 / ci_lower if ci_lower > 0 else float('inf')
        print(f"\nApproximately 1 in {approx_ratio:.0f} random orderings")
        print(f"95% CI: 1 in {ci_ratio_lower:.0f} to 1 in {ci_ratio_upper:.0f}" if 0 < _hits < trials else "95% CI: none (the bootstrap cannot resample a constant vector; see the bound above)")   # G5b F04-014#3

    print(f"\nNote: These CIs measure the precision of the Monte Carlo estimate, not")
    print(f"fundamental uncertainty about the true proportion. They reflect how much")
    print(f"the estimate would vary if you re-ran the simulation with {trials:,} trials.")
    print(f"Increasing --trials narrows these CIs because the estimate becomes more precise.")

def print_yinyang():
    """Track the running yin-yang balance through the sequence."""
    print("---")
    print("Yin-yang balance wave")
    print("Each hexagram has 6 lines that are either yang (solid, 1) or yin (broken, 0).")
    print("Note: since the King Wen sequence contains all 64 possible hexagrams exactly")
    print("once, the total yin-yang count is necessarily balanced (192 each). This is a")
    print("mathematical tautology, not a property of the ordering. However, the LOCAL")
    print("balance as you move through the sequence IS a property of the ordering — it")
    print("shows where yang-dominant or yin-dominant hexagrams cluster together.")
    print("---")

    running_yang = []
    cumulative = 0
    for i in range(64):
        yang_count = bin(binary_hexagrams[i]).count("1")
        cumulative += yang_count
        running_yang.append(yang_count)

    total_yang = sum(running_yang)
    total_yin = 64 * 6 - total_yang
    mean_yang = total_yang / 64

    print(f"Total yang lines: {total_yang} / {64*6} ({total_yang/(64*6)*100:.1f}%)")
    print(f"Total yin lines:  {total_yin} / {64*6} ({total_yin/(64*6)*100:.1f}%)")
    print(f"Mean yang per hexagram: {mean_yang:.2f}")
    print()

    # Running average over a window
    window = 8
    print(f"Running yang average (window={window}):")
    print(f"{'Pos':>4} {'Yang':>5} {'RunAvg':>7}  {'':>2} Visualization")

    running_avgs = []
    for i in range(64):
        start = max(0, i - window + 1)
        avg = sum(running_yang[start:i+1]) / (i - start + 1)
        running_avgs.append(avg)
        bar_center = 20
        bar_pos = int((avg - 0) / 6 * 40)
        bar = [' '] * 41
        bar[20] = '|'  # center line at 3.0
        bar[min(40, bar_pos)] = '#'
        bar_str = ''.join(bar)
        print(f"{i+1:>4}   {running_yang[i]:>3}   {avg:>5.2f}   [{bar_str}]")

    # Spark line of raw yang counts per hexagram
    yang_spark = "".join(SPARK[min(y, 6)] for y in running_yang)
    print(f"\nYang count spark: {yang_spark}")

    # Check for runs of high-yang or high-yin
    print(f"\n--- Yang/Yin dominance runs ---")
    current_run = 0
    current_type = None
    runs = []
    for i in range(64):
        y = running_yang[i]
        t = "yang" if y > 3 else ("yin" if y < 3 else "balanced")
        if t == current_type:
            current_run += 1
        else:
            if current_type and current_type != "balanced" and current_run >= 3:
                runs.append((i - current_run, current_run, current_type))
            current_run = 1
            current_type = t
    if current_type and current_type != "balanced" and current_run >= 3:
        runs.append((64 - current_run, current_run, current_type))

    if runs:
        for start, length, rtype in runs:
            print(f"  Positions {start+1:02}-{start+length:02}: {length} consecutive {rtype}-dominant hexagrams")
    else:
        print("  No runs of 3+ consecutive yang- or yin-dominant hexagrams found.")

def print_parity():
    """Odd-vs-even split of the difference wave (McKenna's 25/75 observation).

    Reports both LINEAR (63 transitions, the standard difference wave D(S)) and
    CIRCULAR (64 transitions, including the wrap-around s_63 -> s_0).

    Background: Terence McKenna observed that approximately 25% of King Wen's
    transitions are odd-distance and 75% are even-distance. The linear D(S)
    actually lands at 23.81% / 76.19%, but with the wrap-around included it
    lands at exactly 25% / 75% — suggesting McKenna may have been thinking
    of the sequence circularly. This module reports both forms so the reader
    can see the discrepancy.
    """
    print("---")
    print("Odd-vs-even transition parity (McKenna's 25/75 observation)")
    print("---")
    print("Each transition d(s_i, s_{i+1}) is between 1 and 6 line changes.")
    print("Theorem 1 says within-pair distances are always even (in {2,4,6}),")
    print("so all 32 within-pair transitions are forced even by C1. The 31")
    print("between-pair transitions can be any non-5 value.")
    print()
    print("McKenna & McKenna (The Invisible Landscape, 1975) noted that ~25% of King Wen's")
    print("transitions are odd-distance and ~75% are even-distance. We report both")
    print("the LINEAR reading (the standard 63-transition difference wave) and the")
    print("CIRCULAR reading (64 transitions, including the wrap-around s_63 -> s_0).")
    print()

    diffs_linear = compute_diffs(wrap=False)   # 63 transitions
    diffs_circular = compute_diffs(wrap=True)  # 64 transitions

    def parity_split(diffs):
        odd = sum(1 for d in diffs if d % 2 == 1)
        even = len(diffs) - odd
        return odd, even

    # Wrap-around transition (for reporting + the C8 candidate discussion below)
    wrap_d = bit_diff(binary_hexagrams[63], binary_hexagrams[0])
    wrap_parity = "odd" if wrap_d % 2 == 1 else "even"

    print(f"Last hexagram (position 64): #{binary_hexagrams[63]} ({binary_hexagrams[63]:06b})")
    print(f"First hexagram (position 1): #{binary_hexagrams[0]} ({binary_hexagrams[0]:06b})")
    print(f"Wrap-around distance: hamming(#{binary_hexagrams[63]}, #{binary_hexagrams[0]}) = {wrap_d} ({wrap_parity})")
    print()

    print(f"{'Mode':<25} {'Total':>6} {'Odd':>6} {'%Odd':>10} {'Even':>6} {'%Even':>10}")
    for label, diffs in [("LINEAR (63 trans)", diffs_linear), ("CIRCULAR (64 trans)", diffs_circular)]:
        odd, even = parity_split(diffs)
        total = len(diffs)
        print(f"{label:<25} {total:>6} {odd:>6} {100*odd/total:>9.4f}% {even:>6} {100*even/total:>9.4f}%")
    print()

    o_lin, e_lin = parity_split(diffs_linear)
    o_circ, e_circ = parity_split(diffs_circular)
    if 100 * o_circ / 64 == 25.0:
        print(f"CIRCULAR parity is EXACTLY 25.0000% / 75.0000% — McKenna's 25/75 holds exactly")
        print(f"when the wrap-around transition is included. Without wrap-around, the linear")
        print(f"split is {100*o_lin/63:.4f}% / {100*e_lin/63:.4f}% — approximately but not exactly 25/75.")
    else:
        print(f"CIRCULAR parity is {100*o_circ/64:.4f}% / {100*e_circ/64:.4f}% — not exactly 25/75.")
    print()

    # Structural note
    print("--- Structural note ---")
    print(f"All 32 within-pair transitions are forced even by C1 + Theorem 1.")
    print(f"So the parity split is determined entirely by the 31 (or 32 with wrap)")
    print(f"between-pair transitions:")
    bpd_odd = sum(1 for d in [bit_diff(binary_hexagrams[2*i+1], binary_hexagrams[2*i+2])
                              for i in range(31)] if d % 2 == 1)
    bpd_even = 31 - bpd_odd
    print(f"  Between-pair transitions: {bpd_odd} odd, {bpd_even} even")
    print(f"  Within-pair transitions: 0 odd (forced), 32 even (forced)")
    print(f"  Plus wrap-around: 1 {wrap_parity}")
    print()

    # C8 candidate discussion
    print("--- 'C8' candidate: is the wrap-around parity a structural constraint? ---")
    print(f"The spec's C1-C7 do not constrain the wrap-around s_63 -> s_0. So if")
    print(f"McKenna's exact 25/75 reflects a real constraint on the sequence rather")
    print(f"than a numerical coincidence, it would imply a new constraint:")
    print(f"  C8 (weak):   hamming(s_63, s_0) is odd  (admits {{1, 3, 5}}; it narrows to")
    print(f"               {{1, 3}} only if C2 is ALSO extended to the wrap, which C1-C7 do not)")
    print(f"  C8 (strict): hamming(s_63, s_0) = {wrap_d}  (King Wen's exact value)")
    print()
    print(f"CORRECTED 2026-08-01. This block previously called the weak form restrictive,")
    print(f"estimating P(odd) from a uniform prior and concluding it eliminated ~60% of")
    print(f"completions. That was wrong, and it contradicted this repository's own proven")
    print(f"theorem (SPECIFICATION.md, 'Wrap-around parity is odd').")
    print()
    print(f"The weak form eliminates NOTHING: odd wrap-around parity is FORCED by C5, not")
    print(f"probable under it. Proof: popcount(x^y) = popcount(x) + popcount(y) (mod 2), so")
    print(f"summing over the 63 transitions telescopes -- every interior hexagram appears in")
    print(f"exactly two transitions and cancels -- leaving")
    print(f"  sum of the 63 transition distances = popcount(s_0) + popcount(s_63)   (mod 2).")
    print(f"C5 fixes that multiset as {{1:2, 2:20, 3:13, 4:19, 6:9}}, whose sum is 211, odd.")
    print(f"Hence hamming(s_63, s_0) = popcount(s_63 ^ s_0) is odd for EVERY C5-satisfying")
    print(f"sequence. P(odd) = 1, not the 0.40 previously printed here.")
    print()
    print(f"So the question is deductive, not empirical, and no Monte Carlo is needed. Only")
    print(f"the STRICT form carries information. At the 560T run 8.17% of records have wrap d = 1 and none d = 5, but that is a budgeted slice;")
    print(f"the full-space estimate is d=1 17.5%, d=3 65.2%, d=5 17.4% (TR-7 section 5), so wrap = 3 would exclude about 35%, not ~80%.")
    print(f"Neither form is in the formal spec: the weak one is a theorem and adds nothing,")
    print(f"and the strict one is King Wen's own value, hence data-like by construction.")

def print_neighborhoods():
    """Show Hamming distance neighborhoods for each hexagram."""
    _reseed(13)
    print("---")
    print("Hexagram neighborhoods")
    print("For each hexagram, which others are 'nearby' (differ by exactly 1 line)?")
    print("Dense neighborhoods mean a hexagram has many close relatives; sparse ones are")
    print("more isolated. This also shows whether King Wen places neighbors near each")
    print("other in the sequence or scatters them.")
    print("---")



    for i in range(64):
        d1 = []  # Distance-1 neighbors
        d2 = []  # Distance-2 neighbors
        for j in range(64):
            if i == j:
                continue
            d = bit_diff(binary_hexagrams[i], binary_hexagrams[j])
            if d == 1:
                d1.append(j)
            elif d == 2:
                d2.append(j)

        d1_str = ", ".join(f"{j+1:02}" for j in d1)
        d1_seq_dists = [abs(j - i) for j in d1]
        mean_seq = sum(d1_seq_dists) / len(d1_seq_dists) if d1_seq_dists else 0

        print(f"{i+1:02} {unicode_hexagrams[i]} {hexagram_names[i]:<28} "
              f"d=1: [{d1_str}] ({len(d1)} neighbors, "
              f"mean seq dist: {mean_seq:.1f})")

    # Summary: how close are Hamming-1 neighbors in the sequence?
    print(f"\n--- Neighborhood clustering in King Wen sequence ---")
    all_seq_dists = []
    for i in range(64):
        for j in range(64):
            if bit_diff(binary_hexagrams[i], binary_hexagrams[j]) == 1:
                all_seq_dists.append(abs(j - i))

    mean_d = sum(all_seq_dists) / len(all_seq_dists)

    # Compare against random expectation
    random_mean = sum(abs(i - j) for i in range(64) for j in range(64) if i != j) / (64 * 63)
    print(f"Mean sequence distance between Hamming-1 neighbors: {mean_d:.1f}")
    print(f"Mean sequence distance between any two hexagrams:   {random_mean:.1f}")
    if mean_d < random_mean:
        print("Hamming-1 neighbors are closer than average in the sequence (clustered).")
    else:
        print("Hamming-1 neighbors are NOT closer than average (not clustered).")

    # --- Monte Carlo null model ---
    print(f"\n--- Neighborhood clustering null model ---")
    print("Shuffling binary hexagrams 10,000 times to build a null distribution")
    print("of mean sequence distance between Hamming-1 neighbors.")

    # Pre-compute all Hamming-1 pairs (by index into binary_hexagrams list)
    hamming1_pairs = []
    for i in range(64):
        for j in range(64):
            if bit_diff(binary_hexagrams[i], binary_hexagrams[j]) == 1:
                hamming1_pairs.append((i, j))

    n_shuffles = 10000
    shuffle_means = []
    shuffled = list(range(64))
    for _ in range(n_shuffles):
        random.shuffle(shuffled)
        # Build position lookup: pos_of[original_index] = shuffled sequence position
        pos_of = [0] * 64
        for pos, orig in enumerate(shuffled):
            pos_of[orig] = pos
        total = sum(abs(pos_of[a] - pos_of[b]) for a, b in hamming1_pairs)
        shuffle_means.append(total / len(hamming1_pairs))

    count_le = sum(1 for m in shuffle_means if m <= mean_d)
    percentile = count_le / n_shuffles * 100
    shuffle_min = min(shuffle_means)
    shuffle_max = max(shuffle_means)
    shuffle_avg = sum(shuffle_means) / len(shuffle_means)

    print(f"Null distribution: min={shuffle_min:.1f}, mean={shuffle_avg:.1f}, max={shuffle_max:.1f}")
    print(f"King Wen observed mean: {mean_d:.1f}")
    print(f"Percentile: {percentile:.1f}% (proportion of shuffles with mean <= King Wen's)")
    if percentile <= 5:
        print("King Wen's sequence clusters Hamming-1 neighbors significantly more than chance (p <= 0.05).")
    elif percentile <= 10:
        print("King Wen's sequence shows a trend toward clustering Hamming-1 neighbors (p <= 0.10).")
    elif percentile >= 95:
        print("King Wen's sequence separates Hamming-1 neighbors significantly more than chance (p <= 0.05).")
    else:
        print("King Wen's neighborhood clustering is within the range expected by chance.")

def print_recurrence():
    """Generate a recurrence plot of the difference wave."""
    _reseed(12)
    print("---")
    print("Recurrence plot")
    print("A recurrence plot shows where the difference wave repeats itself. Each cell (i,j)")
    print("is marked if the difference at position i equals the difference at position j.")
    print("Diagonal lines indicate repeated sequences; vertical/horizontal lines indicate")
    print("values that persist. Clusters of marks reveal recurring local patterns.")
    print("---")

    diffs = compute_diffs(wrap=False)
    n = len(diffs)

    # Print column headers (tens)
    print("     ", end="")
    for j in range(n):
        if (j + 1) % 10 == 0:
            print(str((j + 1) // 10), end="")
        else:
            print(" ", end="")
    print()
    # Print column headers (ones)
    print("     ", end="")
    for j in range(n):
        print(str((j + 1) % 10), end="")
    print()

    for i in range(n):
        print(f"{i+1:>3}  ", end="")
        for j in range(n):
            if diffs[i] == diffs[j]:
                if i == j:
                    print("+", end="")  # Diagonal
                else:
                    print("#", end="")
            else:
                print(".", end="")
        print()

    # Count recurrence rate
    matches = sum(1 for i in range(n) for j in range(n) if i != j and diffs[i] == diffs[j])
    total_pairs = n * (n - 1)
    print(f"\nRecurrence rate: {matches}/{total_pairs} ({matches/total_pairs*100:.1f}%)")
    kw_rate = matches / total_pairs

    # Null model comparison
    print(f"\n--- Recurrence rate null model ---")

    # Two baselines (Q-763). (a) sum(p_i^2) over KING WEN's OWN value frequencies p_v = c_v/63:
    # the rate for an i.i.d. sequence drawn from KW's distribution -- not a random-ordering null.
    # (b) the random-hexagram-pair null: P(d) = C(6,d)/63 for d = 1..6, so sum P(d)^2 = 923/3969.
    _null_rate = sum(math.comb(6, d) ** 2 for d in range(1, 7)) / 63 ** 2
    # The shuffle test below is the null the percentile is taken against.
    counts = {}
    for d in diffs:
        counts[d] = counts.get(d, 0) + 1
    expected_rate = sum((c / n) ** 2 for c in counts.values())
    print(f"Expected rate from King Wen's own value frequencies (sum of p_i^2): {expected_rate*100:.1f}%\nExpected rate for random pairs of distinct hexagrams (sum of C(6,d)^2/63^2 = 923/3969): {_null_rate*100:.2f}%")

    # Permutation test: shuffle binary_hexagrams 10000 times, compute
    # difference wave and recurrence rate for each
    trials = 10000
    values = list(binary_hexagrams)
    rand_rates = []
    step = trials // 20
    for t in range(trials):
        if t % step == 0:
            progress_bar(t, trials, "Shuffling")
        random.shuffle(values)
        rand_diffs = [bit_diff(values[i], values[i + 1]) for i in range(n)]
        rand_matches = sum(1 for i in range(n) for j in range(n)
                          if i != j and rand_diffs[i] == rand_diffs[j])
        rand_rates.append(rand_matches / total_pairs)
    progress_bar(trials, trials, "Shuffling")
    print()

    mean_rand = sum(rand_rates) / len(rand_rates)
    below = sum(1 for r in rand_rates if r <= kw_rate)
    percentile = below / trials * 100
    print(f"King Wen recurrence rate:       {kw_rate*100:.1f}%")
    print(f"Mean random recurrence rate:    {mean_rand*100:.1f}%")
    print(f"King Wen percentile vs random:  {percentile:.1f}%")

def print_casting():
    """Simulate an I Ching reading using the three-coin method.
    https://en.wikipedia.org/wiki/I_Ching_divination"""
    _reseed(9)
    print("---")
    print("I Ching casting (three-coin method)")
    print("In a traditional reading, three coins are tossed six times to generate a")
    print("hexagram. Heads=3, Tails=2. The sum of three coins (6,7,8,9) determines each")
    print("line: 6=old yin (changing), 7=young yang, 8=young yin, 9=old yang (changing).")
    print("'Changing' lines transform to produce a second hexagram showing the situation's")
    print("trajectory. This is a simulation — not a substitute for a real casting!")
    print("---")

    lines = []
    changing = []
    for line_num in range(6):
        # Three coins: heads=3, tails=2
        coins = [random.choice([2, 3]) for _ in range(3)]
        total = sum(coins)
        coin_str = "+".join(str(c) for c in coins)

        if total == 6:
            lines.append(0)  # old yin
            changing.append(True)
            line_type = "--- x --- old yin (changing)"
        elif total == 7:
            lines.append(1)  # young yang
            changing.append(False)
            line_type = "--------- young yang"
        elif total == 8:
            lines.append(0)  # young yin
            changing.append(False)
            line_type = "---   --- young yin"
        else:  # 9
            lines.append(1)  # old yang
            changing.append(True)
            line_type = "----o---- old yang (changing)"

        print(f"  Line {line_num+1}: coins={coin_str}={total}  {line_type}")

    # Build the primary hexagram (bits: line 1 = bit 0)
    primary_val = sum(lines[i] << i for i in range(6))


    if primary_val not in VAL_TO_POS:
        print(f"\nError: generated value {primary_val} not found in hexagram table.")
        return

    primary_pos = VAL_TO_POS[primary_val]
    print(f"\n  Primary hexagram: {primary_pos+1:02} {unicode_hexagrams[primary_pos]} "
          f"{hexagram_names[primary_pos]}")

    # Build the relating hexagram (change old yin->yang, old yang->yin)
    has_changing = any(changing)
    if has_changing:
        relating_lines = list(lines)
        for i in range(6):
            if changing[i]:
                relating_lines[i] = 1 - relating_lines[i]
        relating_val = sum(relating_lines[i] << i for i in range(6))
        relating_pos = VAL_TO_POS[relating_val]
        changing_positions = [i+1 for i in range(6) if changing[i]]
        print(f"  Changing lines: {', '.join(str(p) for p in changing_positions)}")
        print(f"  Relating hexagram: {relating_pos+1:02} {unicode_hexagrams[relating_pos]} "
              f"{hexagram_names[relating_pos]}")
    else:
        print("  No changing lines — the situation is stable.")

def print_explain(position):
    """Walk through the binary math of a single transition step by step."""
    pos = None
    try:
        pos = int(position)
    except ValueError:
        print(f"Expected a number (1-63), got: {position}")
        sys.exit(2)   # G5b F12-012#11: an invalid argument is exit 2 (ROAE_PY_CLI.md)

    if pos < 1 or pos > 63:
        print(f"Position must be between 1 and 63 (there are 63 transitions).")
        sys.exit(2)   # G5b F12-012#11

    i = pos - 1  # 0-indexed
    a = binary_hexagrams[i]
    b = binary_hexagrams[i + 1]
    bits_a = bin(a)[2:].zfill(6)
    bits_b = bin(b)[2:].zfill(6)

    print("---")
    print(f"Step-by-step explanation of transition {pos}: "
          f"hexagram {i+1} -> hexagram {i+2}")
    print("---")

    print(f"\n  Hexagram {i+1}: {unicode_hexagrams[i]} {hexagram_names[i]}")
    print(f"  Hexagram {i+2}: {unicode_hexagrams[i+1]} {hexagram_names[i+1]}")

    print(f"\n  Step 1: Binary representation")
    print(f"  Each hexagram has 6 lines. We encode them as bits:")
    print(f"  1 = solid line (yang), 0 = broken line (yin)")
    print(f"  Bit positions: [top=bit5] [bit4] [bit3] [bit2] [bit1] [bottom=bit0]")
    print()
    print(f"  {unicode_hexagrams[i]}  = {bits_a}")
    print(f"  {unicode_hexagrams[i+1]}  = {bits_b}")

    # Show lines visually
    print(f"\n  Visual comparison (top to bottom):")
    for line in range(5, -1, -1):
        bit_a = (a >> line) & 1
        bit_b = (b >> line) & 1
        sym_a = "---------" if bit_a else "---   ---"
        sym_b = "---------" if bit_b else "---   ---"
        changed = " <-- CHANGED" if bit_a != bit_b else ""
        print(f"    Line {line+1}: {sym_a}  ->  {sym_b}{changed}")

    print(f"\n  Step 2: XOR to find differences")
    print(f"  XOR compares each bit: 1 if different, 0 if same")
    xor = a ^ b
    bits_xor = bin(xor)[2:].zfill(6)
    print(f"    {bits_a}")
    print(f"  ^ {bits_b}")
    print(f"  = {bits_xor}")
    print(f"  Each '1' in the result marks a line that changed.")

    print(f"\n  Step 3: Count the 1s (popcount)")
    diff = bit_diff(a, b)
    ones = [i for i in range(6) if bits_xor[5-i] == '1']
    print(f"  {bits_xor} has {diff} ones")
    if ones:
        print(f"  Changed line positions: {', '.join(str(o+1) for o in ones)}")

    print(f"\n  Step 4: Trigram extraction")
    print(f"  Lower trigram = bits 0-2, Upper trigram = bits 3-5")
    _, up_a, um_a = trigram_names[upper_trigram(a)]
    _, lp_a, lm_a = trigram_names[lower_trigram(a)]
    _, up_b, um_b = trigram_names[upper_trigram(b)]
    _, lp_b, lm_b = trigram_names[lower_trigram(b)]
    print(f"  {unicode_hexagrams[i]}:  upper={up_a} ({um_a}), lower={lp_a} ({lm_a})")
    print(f"  {unicode_hexagrams[i+1]}:  upper={up_b} ({um_b}), lower={lp_b} ({lm_b})")
    upper_changed = upper_trigram(a) != upper_trigram(b)
    lower_changed = lower_trigram(a) != lower_trigram(b)
    print(f"  Upper trigram {'CHANGED' if upper_changed else 'unchanged'}, "
          f"lower trigram {'CHANGED' if lower_changed else 'unchanged'}")

    print(f"\n  Result: transition {pos} changes {diff} of 6 lines.")
    print(f"  This contributes '{diff}' to the difference wave. {'*' * diff}")

# Standard genetic code: map 6-bit values to codons
# Encoding: each pair of bits maps to a base
# Using the convention: 00=U, 01=C, 10=A, 11=G
bases = {0b00: 'U', 0b01: 'C', 0b10: 'A', 0b11: 'G'}

# Standard codon table (codon -> amino acid)
codon_table = {
    "UUU": "Phe", "UUC": "Phe", "UUA": "Leu", "UUG": "Leu",
    "UCU": "Ser", "UCC": "Ser", "UCA": "Ser", "UCG": "Ser",
    "UAU": "Tyr", "UAC": "Tyr", "UAA": "Stop", "UAG": "Stop",
    "UGU": "Cys", "UGC": "Cys", "UGA": "Stop", "UGG": "Trp",
    "CUU": "Leu", "CUC": "Leu", "CUA": "Leu", "CUG": "Leu",
    "CCU": "Pro", "CCC": "Pro", "CCA": "Pro", "CCG": "Pro",
    "CAU": "His", "CAC": "His", "CAA": "Gln", "CAG": "Gln",
    "CGU": "Arg", "CGC": "Arg", "CGA": "Arg", "CGG": "Arg",
    "AUU": "Ile", "AUC": "Ile", "AUA": "Ile", "AUG": "Met",
    "ACU": "Thr", "ACC": "Thr", "ACA": "Thr", "ACG": "Thr",
    "AAU": "Asn", "AAC": "Asn", "AAA": "Lys", "AAG": "Lys",
    "AGU": "Ser", "AGC": "Ser", "AGA": "Arg", "AGG": "Arg",
    "GUU": "Val", "GUC": "Val", "GUA": "Val", "GUG": "Val",
    "GCU": "Ala", "GCC": "Ala", "GCA": "Ala", "GCG": "Ala",
    "GAU": "Asp", "GAC": "Asp", "GAA": "Glu", "GAG": "Glu",
    "GGU": "Gly", "GGC": "Gly", "GGA": "Gly", "GGG": "Gly",
}

def val_to_codon(val):
    """Convert a 6-bit value to a 3-base codon."""
    b1 = bases[(val >> 4) & 0b11]
    b2 = bases[(val >> 2) & 0b11]
    b3 = bases[val & 0b11]
    return b1 + b2 + b3

def codon_degeneracy():
    """Amino-acid preservation under the TWO different neighbourhoods, counted.

    Until 2026-09-03 this analysis flipped one bit at a time and published the
    result as the genetic code's degeneracy (Codex v2 L17 #2). That transfers the
    wrong relation. Under 00=U, 01=C, 10=A, 11=G a nucleotide has THREE single-base
    substitutions but only TWO one-bit neighbours, so the bit-flip graph sees
    64 * 6 = 384 directed moves and silently drops 192 of the biological graph's
    64 * 3 * 3 = 576. The dropped moves are not a neutral sample: CUA -> CUC is
    synonymous (both Leu) and is invisible to a bit flip because A = 0b10 and
    C = 0b01 differ in two mapped bits. Measured over the table above, the omission
    INFLATES the figure -- the bit-flip subset reads 100/384 = 26.0% where the full
    single-base graph reads 138/576 = 24.0%.

    Returns (preserved, total, bitflip_preserved, bitflip_total)."""
    preserved = total = bf_preserved = bf_total = 0
    for val in range(64):
        aa = codon_table.get(val_to_codon(val), "?")
        for pos in range(3):
            shift = (2 - pos) * 2
            cur = (val >> shift) & 0b11
            for base in range(4):
                if base == cur:
                    continue
                nb = (val & ~(0b11 << shift)) | (base << shift)
                total += 1
                if aa == codon_table.get(val_to_codon(nb), "?"):
                    preserved += 1
        for bit in range(6):
            nb = val ^ (1 << bit)
            bf_total += 1
            if aa == codon_table.get(val_to_codon(nb), "?"):
                bf_preserved += 1
    return preserved, total, bf_preserved, bf_total

def print_codons():
    """Map the 64 hexagrams to the 64 DNA codons and compare structures.
    https://en.wikipedia.org/wiki/Genetic_code
    https://en.wikipedia.org/wiki/DNA_and_RNA_codon_tables"""
    print("---")
    print("DNA codon mapping")
    print("Both the I Ching (64 hexagrams) and the genetic code (64 codons) are systems")
    print("of 64 elements built from binary-like pairs: yin/yang for hexagrams, and the")
    print("base pairs A-T and G-C for DNA. Each codon is a sequence of 3 bases from the")
    print("set {A, C, G, U}, giving 4^3 = 64 possibilities. While this is a numerical")
    print("coincidence (both are 2^6 = 64), comparing their structural properties is")
    print("instructive about combinatorial systems in general.")
    print("Caveat: the mapping of bit pairs to DNA bases (00=U, 01=C, 10=A, 11=G) is one")
    print("of 24 possible assignments. Different mappings produce different codon assignments")
    print("and different degeneracy statistics. No mapping is privileged by either system.")
    print("This analysis is illustrative, not evidence of a biological connection.")
    print("---")


    # Same six-cell Hex column as the trigram table above.
    print("Pos | Hex  | Binary | Codon | Amino Acid | Name")
    print("----|------|--------|-------|------------|----")
    amino_acids = []
    for i in range(64):
        b = binary_hexagrams[i]
        bits = bin(b)[2:].zfill(6)
        codon = val_to_codon(b)
        aa = codon_table.get(codon, "?")
        amino_acids.append(aa)
        print(f"{i+1:02}  | {pad(unicode_hexagrams[i], 4)} | {bits} | {codon:<5} | {aa:<10} | {hexagram_names[i]}")

    # How many unique amino acids does the King Wen sequence map to?
    unique_aa = set(amino_acids)
    print(f"\nUnique amino acids in King Wen order (Stop counted as a class): {len(unique_aa)}")  # D888 / CX-36V-E
    print(f"Total possible amino acids + stop: 21")

    # Structural comparison: in the genetic code, single-base mutations often
    # preserve the amino acid (degeneracy). Is this true for single-line hexagram changes?
    print(f"\n--- Degeneracy comparison ---")
    print("In DNA, many single-base changes preserve the amino acid (the code is 'degenerate').")
    print("A base has THREE possible substitutions, but a hexagram line has only one flip, and")
    print("under this bit-to-base convention a flipped bit reaches only two of the three. The")
    print("line graph is therefore not the mutation graph, and the two are reported separately:")
    print("the full single-base neighbourhood first, then the single-line subset of it.")

    preserved, total_neighbors, bf_preserved, bf_total = codon_degeneracy()

    print("(Stop is counted as a class here too: a Stop-to-Stop move counts as preserving it.)\n" f"Single-base changes that preserve amino acid: {preserved}/{total_neighbors} "
          f"({preserved/total_neighbors*100:.1f}%)")
    print(f"Single-LINE changes (one flipped bit) that preserve it: "
          f"{bf_preserved}/{bf_total} ({bf_preserved/bf_total*100:.1f}%)")
    print("The second figure is the higher of the two, and it is not a subsample: a flipped")
    print("bit reaches two of a base's three substitutions, so it omits 192 of the 576 moves")
    print("by a rule the encoding fixes, not by chance. Read it as the degeneracy of an")
    print("encoding-selected two-thirds of mutation types, never as the genetic code's.")

def export_midi(filename="wave.mid"):
    """Export the difference wave as a MIDI file."""
    # Write raw MIDI bytes (no external dependencies)
    # Format: single track, map diff values 1-6 to notes

    diffs = compute_diffs(wrap=False)

    # MIDI note mapping: difference 1-6 mapped to a pentatonic scale
    # Base note: middle C (60)
    note_map = {1: 60, 2: 62, 3: 64, 4: 67, 5: 69, 6: 72}
    velocity = 80
    duration = 480  # quarter note in ticks

    def var_length(value):
        """Encode a variable-length quantity for MIDI."""
        result = []
        result.append(value & 0x7F)
        value >>= 7
        while value:
            result.append((value & 0x7F) | 0x80)
            value >>= 7
        result.reverse()
        return bytes(result)

    def write_midi_bytes():
        """Build MIDI file as bytes."""
        # Track data
        track_data = bytearray()

        # Tempo: 120 BPM (500000 microseconds per beat)
        track_data += var_length(0)  # delta time
        track_data += bytes([0xFF, 0x51, 0x03, 0x07, 0xA1, 0x20])

        # Track name
        name = b"King Wen Difference Wave"
        track_data += var_length(0)
        track_data += bytes([0xFF, 0x03, len(name)]) + name

        for d in diffs:
            note = note_map.get(d, 60)
            # Note on
            track_data += var_length(0)
            track_data += bytes([0x90, note, velocity])
            # Note off
            track_data += var_length(duration)
            track_data += bytes([0x80, note, 0])

        # End of track
        track_data += var_length(0)
        track_data += bytes([0xFF, 0x2F, 0x00])

        # Header chunk
        header = bytearray()
        header += b'MThd'
        header += (6).to_bytes(4, 'big')  # chunk length
        header += (0).to_bytes(2, 'big')   # format 0 (single track)
        header += (1).to_bytes(2, 'big')   # 1 track
        header += (480).to_bytes(2, 'big')  # 480 ticks per beat

        # Track chunk
        track = bytearray()
        track += b'MTrk'
        track += len(track_data).to_bytes(4, 'big')
        track += track_data

        return bytes(header + track)

    midi_bytes = write_midi_bytes()

    with open(filename, "wb") as f:
        f.write(midi_bytes)
    print(f"MIDI written to {filename}")

def export_svg(filename="hexagrams.svg"):
    """Export hexagram line diagrams as an SVG image."""
    line_w = 30
    line_h = 4
    gap = 2
    hex_h = 6 * (line_h + gap) - gap
    hex_w = line_w + 10
    cols = 8
    rows = 8
    margin = 40
    label_h = 16

    total_w = margin + cols * (hex_w + 10)
    total_h = margin + rows * (hex_h + label_h + 15)

    lines = []
    # ACCESSIBILITY (2026-09-03, Codex V2-L22). The export was 577 <rect> and 64 <text> with zero
    # <title>, <desc>, role= or aria-*: a reader using a screen reader got 64 numbers and glyphs and
    # no line content at all, which is the entire information in the diagram. No published claim was
    # false — ROAE_PY_CLI promised only "line-diagrams" — so this is an addition, not a correction.
    lines.append(f'<svg xmlns="http://www.w3.org/2000/svg" width="{total_w}" height="{total_h}"'
                 f' font-family="monospace" font-size="9"'
                 f' role="img" aria-labelledby="svg-title svg-desc">')
    lines.append('<title id="svg-title">The 64 hexagrams as line diagrams, in King Wen order</title>')
    lines.append('<desc id="svg-desc">Eight rows of eight. Each hexagram is six horizontal lines read '
                 'bottom to top: a solid line is yang, a line broken in the middle is yin. Every '
                 'hexagram carries its own text alternative giving its King Wen number and its six '
                 'lines in bottom-to-top order.</desc>')
    lines.append(f'<rect width="100%" height="100%" fill="white" aria-hidden="true"/>')

    for i in range(64):
        col = i % cols
        row = i // cols
        x = margin + col * (hex_w + 10)
        y = margin + row * (hex_h + label_h + 15)

        b = binary_hexagrams[i]

        # One group per hexagram, carrying the text alternative. Lines are named bottom-to-top,
        # which is how hexagrams are read — the drawing order below is top-to-bottom, so this is
        # derived from the bits rather than from the emission order.
        _btt = ["yang" if (b >> k) & 1 else "yin" for k in range(6)]
        lines.append(f'  <g role="img" aria-label="Hexagram {i+1}, {unicode_hexagrams[i]}; '
                     f'lines bottom to top: {", ".join(_btt)}">')
        lines.append(f'    <title>Hexagram {i+1} {unicode_hexagrams[i]} — '
                     f'{", ".join(_btt)} (bottom to top)</title>')

        # Label
        lines.append(f'  <text x="{x + hex_w//2}" y="{y - 3}" text-anchor="middle">'
                     f'{i+1}. {unicode_hexagrams[i]}</text>')

        # Draw 6 lines, top to bottom (bit 5 = top, bit 0 = bottom)
        for line in range(6):
            bit = (b >> (5 - line)) & 1
            ly = y + line * (line_h + gap)
            if bit:  # Yang - solid line
                lines.append(f'  <rect x="{x}" y="{ly}" width="{line_w}" height="{line_h}"'
                             f' fill="black"/>')
            else:  # Yin - broken line
                seg_w = (line_w - gap * 2) // 2
                lines.append(f'  <rect x="{x}" y="{ly}" width="{seg_w}" height="{line_h}"'
                             f' fill="black"/>')
                lines.append(f'  <rect x="{x + seg_w + gap * 2}" y="{ly}" width="{seg_w}"'
                             f' height="{line_h}" fill="black"/>')

        lines.append('  </g>')

    lines.append('</svg>')
    with open(filename, "w") as f:
        f.write("\n".join(lines) + "\n")
    print(f"SVG written to {filename}")

def export_html(filename="report.html", trials=10000):
    """Generate a self-contained HTML report with all analyses."""
    import io
    from contextlib import redirect_stdout

    out = open(filename, "w")
    _print = lambda *a, **k: print(*a, **k, file=out)

    _print("<!DOCTYPE html>")
    _print("<html><head>")
    _print('<meta charset="UTF-8">')
    _print("<title>Received Order Analysis Engine (ROAE)</title>")
    _print("<style>")
    _print("  body { font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', "
           "Helvetica, Arial, sans-serif; color: #1f2328; "
           "max-width: 1000px; margin: 0 auto; padding: 20px; line-height: 1.5; }")
    _print("  pre { font-family: 'DejaVu Sans Mono', 'SFMono-Regular', Consolas, "
           "'Liberation Mono', Menlo, monospace; font-size: 13px; "
           "background: #f6f8fa; padding: 16px; overflow-x: auto; "
           "border: 1px solid #d1d9e0; border-radius: 6px; }")
    _print("  h1 { padding-bottom: 8px; border-bottom: 1px solid #d1d9e0; }")
    _print("  h2 { padding-bottom: 6px; border-bottom: 1px solid #d1d9e0; margin-top: 24px; }")
    # TWO cells, not one. U+4DC0-U+4DFF are East Asian Wide and the plain-text
    # tables budget six display cells for the Hex column on that basis. This rule
    # clamped the glyph to 1ch, so HTML (and, until 2026-09-04, the PDF rendered
    # from it) needed a FIVE-cell column while txt/md needed six -- the two families
    # silently disagreed, and fixing one broke the other. Matching the rule to the
    # text geometry keeps a single layout across the artifacts, which since the PDF
    # was dropped are THREE: txt, md and html. (overflow:hidden retained so an
    # unusual font cannot widen the cell and re-introduce the drift.)
    _print("  .hex { display: inline-block; width: 2ch; overflow: hidden; }")
    _print("  .section { margin-bottom: 16px; }")
    _print("</style>")
    _print("</head><body>")
    _print("<h1>Received Order Analysis Engine (ROAE)</h1>")
    _print("<p>Analysis of the King Wen sequence including observations by Terence McKenna</p>")
    _note = _seed_note()
    if _note:
        _print("<p>%s</p>" % _note)

    # Capture each section's output — titles match the print functions
    sections = [
        ("Hexagram reference table", print_table),
        ("Reverse vs. Inverse pair analysis", print_pairs),
        ("First order of difference (the 'wave')", lambda: print_wave(order=1, wrap=False)),
        ("Difference wave bar chart", print_barchart),
        ("Trigram analysis", print_trigrams),
        ("Nuclear hexagram analysis", print_nuclear),
        ("Line change positional analysis", print_line_changes),
        ("Complement distance analysis", print_complements),
        ("Palindrome analysis of the difference wave", print_palindromes),
        ("Upper Canon (1-30) vs. Lower Canon (31-64) comparison", print_canons),
        ("Autocorrelation of the difference wave", print_autocorrelation),
        ("Spectral analysis (Discrete Fourier Transform)", print_fft),
        ("Markov chain analysis", print_markov),
        ("Gray code comparison", print_graycode),
        ("Symmetry group analysis (XOR algebra)", print_symmetry),
        ("Alternative sequence comparison", print_sequences),
        ("Windowed entropy analysis", print_windowed_entropy),
        ("Mutual information: upper vs. lower trigram transitions", print_mutual_info),
        ("Yin-yang balance wave", print_yinyang),
        ("Odd-vs-even transition parity (McKenna 25/75)", print_parity),
        ("Hexagram neighborhoods", print_neighborhoods),
        ("Recurrence plot", print_recurrence),
        ("DNA codon mapping", print_codons),
        ("Shannon entropy analysis", print_entropy),
        ("Path analysis (graph theory)", print_path),
        ("Constraint satisfaction analysis", print_constraints),
        ("Bootstrap confidence intervals", lambda: print_bootstrap(trials=trials)),   # FV2-P D889, Codex F12-021#3
        ("Monte Carlo analysis", lambda: print_stats(trials=trials)),
    ]

    import re
    def fix_hexagram_spacing(text):
        """In terminal output, hexagram chars (U+4DC0-4DFF) are double-width,
        so they're followed by extra padding spaces. In HTML, wrap each
        hexagram in a fixed-width span to ensure consistent alignment. (This said
        "HTML/PDF" until 2026-09-04; export_html no longer renders a PDF.)"""
        def replace_hex(m):
            return f'<span class="hex">{m.group(1)}</span>{m.group(2)}'
        return re.sub(r'([\u4DC0-\u4DFF])( +)', replace_hex, text)

    for title, func in sections:
        f = io.StringIO()
        with redirect_stdout(f):
            func()
        output = fix_hexagram_spacing(f.getvalue())
        _print(f'<div class="section">')
        _print(f'<h2>{title}</h2>')
        _print(f'<pre>{output}</pre>')
        _print(f'</div>')

    _print("</body></html>")
    out.close()
    print(f"HTML report written to {filename}")
    # 🔴 PDF GENERATION REMOVED 2026-09-04 (operator decision). This shelled out to wkhtmltopdf,
    # which EMBEDS the fonts it renders with -- measured on the shipped example/report.pdf:
    # DejaVuSans, DejaVuSans-Bold and DejaVuSansMono, all `emb yes sub no`, i.e. the complete
    # unsubsetted font programs inside a tracked file. That made the repository a redistributor of
    # font software under the Bitstream Vera terms, whose grant is conditioned on the notice
    # travelling with any copy of the typefaces -- the only obligation this otherwise
    # public-domain project carried.
    # Measured alternatives, all rejected: Symbola is licence-free and covers all 64 hexagram
    # glyphs but is NOT monospaced (135 distinct advance widths in its first 399 glyphs) and every
    # <pre> block in the report is column-aligned, so it would misalign 1,400 lines of numeric
    # output; naming Courier or the generic `monospace` does not avoid embedding, because
    # wkhtmltopdf resolves through fontconfig and embedded DejaVuSansMono anyway; and no
    # obligation-free monospace face exists on the reference host (Liberation and Noto are OFL,
    # Nimbus is AGPL-with-exception, DejaVu is Bitstream Vera).
    # report.html is unaffected: it NAMES font families in CSS, which is a reference and not
    # redistribution. Anyone wanting a PDF can still make one from it with a single command.

def export_markdown(filename="report.md", trials=10000):
    """Generate a Markdown report with all analyses."""
    import io
    import re
    from contextlib import redirect_stdout

    sections = [
        ("Hexagram reference table", print_table),
        ("Reverse vs. Inverse pair analysis", print_pairs),
        ("First order of difference (the 'wave')", lambda: print_wave(order=1, wrap=False)),
        ("Difference wave bar chart", print_barchart),
        ("Trigram analysis", print_trigrams),
        ("Nuclear hexagram analysis", print_nuclear),
        ("Line change positional analysis", print_line_changes),
        ("Complement distance analysis", print_complements),
        ("Palindrome analysis of the difference wave", print_palindromes),
        ("Upper Canon (1-30) vs. Lower Canon (31-64) comparison", print_canons),
        ("Autocorrelation of the difference wave", print_autocorrelation),
        ("Spectral analysis (Discrete Fourier Transform)", print_fft),
        ("Markov chain analysis", print_markov),
        ("Gray code comparison", print_graycode),
        ("Symmetry group analysis (XOR algebra)", print_symmetry),
        ("Alternative sequence comparison", print_sequences),
        ("Windowed entropy analysis", print_windowed_entropy),
        ("Mutual information: upper vs. lower trigram transitions", print_mutual_info),
        ("Yin-yang balance wave", print_yinyang),
        ("Odd-vs-even transition parity (McKenna 25/75)", print_parity),
        ("Hexagram neighborhoods", print_neighborhoods),
        ("Recurrence plot", print_recurrence),
        ("DNA codon mapping", print_codons),
        ("Shannon entropy analysis", print_entropy),
        ("Path analysis (graph theory)", print_path),
        ("Constraint satisfaction analysis", print_constraints),
        ("Bootstrap confidence intervals", lambda: print_bootstrap(trials=trials)),   # FV2-P D889, Codex F12-021#3
        ("Monte Carlo analysis", lambda: print_stats(trials=trials)),
    ]

    def convert_section(raw):
        """Convert a section's stdout into Markdown blocks.

        The stdout format uses --- as delimiters:
        - Opening block: ---\\ntitle\\ndescription lines\\n---
        - Sub-headers: --- subtitle ---
        - Data/stats: everything else

        Returns a list of (type, text) tuples where type is
        'prose' (rendered as text) or 'pre' (rendered in code fence).
        """
        lines = raw.split('\n')
        blocks = []
        i = 0
        # Skip the opening --- block (title + description) since we use
        # the section title from the sections list as the ## heading.
        # Find the first --- and skip to the closing ---.
        if i < len(lines) and lines[i].strip() == '---':
            i += 1
            # Collect description lines until closing ---
            desc_lines = []
            while i < len(lines) and lines[i].strip() != '---':
                desc_lines.append(lines[i])
                i += 1
            if i < len(lines):
                i += 1  # skip closing ---
            # First line is the title (skip it), rest is description
            if desc_lines:
                desc_lines = desc_lines[1:]  # drop title
            if desc_lines:
                blocks.append(('prose', '\n'.join(desc_lines)))

        # Process remaining lines
        pre_lines = []
        while i < len(lines):
            line = lines[i]
            # Check for sub-header: --- text ---
            m = re.match(r'^--- (.+?) ---$', line)
            if m:
                # Flush any accumulated pre lines
                if pre_lines:
                    while pre_lines and not pre_lines[-1].strip():
                        pre_lines.pop()
                    if pre_lines:
                        blocks.append(('pre', '\n'.join(pre_lines)))
                    pre_lines = []
                blocks.append(('subheader', m.group(1)))
                i += 1
                continue
            else:
                pre_lines.append(line)
                i += 1

        # Flush remaining pre lines
        if pre_lines:
            while pre_lines and not pre_lines[-1].strip():
                pre_lines.pop()
            if pre_lines:
                blocks.append(('pre', '\n'.join(pre_lines)))

        return blocks

    out = open(filename, "w")
    _print = lambda *a, **k: print(*a, **k, file=out)

    # First-mention citation anchor-links (see documentation/CITATIONS.md).
    # Relative paths resolve from the committed copy's location in example/.
    _cite_links = {
        "Jing Fang": "[Jing Fang](../documentation/CITATIONS.md#jingfang)",
    }
    _linked = set()

    def _linkify(text):
        for name, link in _cite_links.items():
            if name not in _linked and name in text:
                text = text.replace(name, link, 1)
                _linked.add(name)
        return text

    _print("# Received Order Analysis Engine (ROAE)")
    _print("")
    _print("Analysis of the King Wen sequence including observations by "
           "[Terence McKenna](../documentation/CITATIONS.md#mckenna-mckenna1975).")
    _print("")
    _note = _seed_note()
    if _note:
        _print("*%s*" % _note)
        _print("")

    for title, func in sections:
        f = io.StringIO()
        with redirect_stdout(f):
            func()
        raw = f.getvalue()
        blocks = convert_section(raw)

        _print(f"## {title}")
        _print("")
        for btype, text in blocks:
            if btype == 'prose':
                _print(text)
                _print("")
            elif btype == 'subheader':
                _print(f"### {_linkify(text)}")
                _print("")
            elif btype == 'pre':
                _print("```")
                _print(text)
                _print("```")
                _print("")

    out.close()
    print(f"Markdown report written to {filename}")

def print_graphviz(filename="wave.dot"):
    """Output a Graphviz DOT representation of the King Wen sequence as a
    directed graph, with edge weights showing the Hamming distance."""
    lines = []
    lines.append("// King Wen sequence as a Graphviz directed graph")
    lines.append("digraph KingWen {")
    lines.append("    rankdir=LR;")
    lines.append("    node [shape=circle, fontsize=10];")
    lines.append("    edge [fontsize=8];")
    lines.append("")
    for i in range(64):
        bits = bin(binary_hexagrams[i])[2:].zfill(6)
        label = f"{i+1}\\n{unicode_hexagrams[i]}\\n{bits}"
        lines.append(f'    h{i+1} [label="{label}"];')
    lines.append("")
    for i in range(63):
        d = bit_diff(binary_hexagrams[i], binary_hexagrams[i+1])
        lines.append(f'    h{i+1} -> h{i+2} [label="{d}"];')
    lines.append("}")
    dot_text = "\n".join(lines)
    with open(filename, "w") as f:
        f.write(dot_text + "\n")
    print(f"DOT written to {filename}")
    # Try to also generate PNG and SVG if Graphviz is installed
    import subprocess
    try:
        for fmt, outfile in [("png", filename + ".png"), ("svg", filename + ".svg")]:
            result = subprocess.run(
                ["dot", f"-T{fmt}", "-o", outfile],
                input=dot_text, capture_output=True, text=True
            )
            if result.returncode == 0:
                print(f"{fmt.upper()} written to {outfile}")
    except FileNotFoundError:
        pass  # Graphviz not installed; skip image generation

def export_json(filename="hexagrams.json"):
    """Export all hexagram data as JSON for use in other tools."""
    data = {
        "description": "King Wen sequence hexagram data",
        # The SEQUENCE (positions and line patterns) follows the Wikipedia King Wen article.
        # The `name` field is NOT from there: it is derived here from the two trigrams. Saying
        # "source: Wikipedia" for the whole object claimed provenance the name field never had --
        # and until 2026-08-27 that field carried a copyrighted translation while this line
        # attributed it to Wikipedia. Name what came from where.
        "sequence_source": "https://en.wikipedia.org/wiki/King_Wen_sequence",
        "label_source": "derived from the two trigrams; not a translation",
        "hexagrams": []
    }
    for i in range(64):
        b = binary_hexagrams[i]
        data["hexagrams"].append({
            "position": i + 1,
            "unicode": unicode_hexagrams[i],
            "binary": bin(b)[2:].zfill(6),
            "decimal": b,
            "name": hexagram_names[i],
            "upper_trigram": {
                "pinyin": trigram_names[upper_trigram(b)][1],
                "meaning": trigram_names[upper_trigram(b)][2],
            },
            "lower_trigram": {
                "pinyin": trigram_names[lower_trigram(b)][1],
                "meaning": trigram_names[lower_trigram(b)][2],
            },
            "nuclear_position": binary_to_kw_position(nuclear_hexagram(b)),
        })

    diffs = compute_diffs(wrap=False)
    data["transitions"] = [
        {"from": i+1, "to": i+2, "line_changes": diffs[i]}
        for i in range(63)
    ]

    with open(filename, "w") as f:
        f.write(json.dumps(data, indent=2, ensure_ascii=False))
    print(f"JSON written to {filename}")

def export_csv(filename="hexagrams.csv"):
    """Export hexagram data as CSV."""
    with open(filename, "w") as f:
        f.write("position,unicode,binary,decimal,name,upper_pinyin,upper_meaning,"
                "lower_pinyin,lower_meaning,nuclear_position\n")
        for i in range(64):
            b = binary_hexagrams[i]
            bits = bin(b)[2:].zfill(6)
            _, up, um = trigram_names[upper_trigram(b)]
            _, lp, lm = trigram_names[lower_trigram(b)]
            nuc_pos = binary_to_kw_position(nuclear_hexagram(b))
            name = hexagram_names[i].replace(",", ";")  # escape commas in names
            f.write(f"{i+1},{unicode_hexagrams[i]},{bits},{b},{name},{up},{um},{lp},{lm},{nuc_pos}\n")
    print(f"CSV written to {filename}")

# ============================================================================
# U2 grammar search (--grammar-search)
# Developed with AI assistance (Claude/Fable, Anthropic).
#
# A circularity-safe, MDL-charged search for candidate structural constraints
# that the King Wen sequence satisfies but that are NOT implied by the
# published constraint set (C1-C5). The search enumerates every predicate of a
# fixed grammar -- frozen in code and self-attested, with no escrow row (RP-b0f4f882) -- of KW-independent structural terminals (depth
# <= 2), then tests each against the uniform C1^C2^C4^C5 reference population:
#
#   1. KW satisfies the predicate?          (necessary; else discard)
#   2. Rarity f in the reference population (bits-explained = -log2 f)
#   3. Not implied by / common under C1-C5? (probe-trivial classes absorb these)
#   4. MDL-net-positive?                    bits-explained > L(C) (statement cost)
#   5. Selection charge log2(#distinct predicates tested) reported separately
#      and added to the bar for any would-be survivor.
#
# CIRCULARITY FIREWALL: every grammar terminal is structural and KW-independent.
# Constants appear only as COMPLETE structural families (full codomains, full
# residue classes): 0, 63, popcount range 0..6 and its derived sum/delta ranges
# 0..12 / -6..6, mod-k residues for k in {2,3,4,6,8}. No value is ever read off
# the King Wen sequence into the grammar: no fitted thresholds, no position
# pins, no KW-specific constants. KW itself is read at exactly two points:
# (a) the necessary "KW satisfies C" bit, and (b) the C5 transition-multiset
# that DEFINES the reference population (the declared conditioning, not a
# grammar terminal). Numeric count thresholds are excluded because for every
# (gate, atom) cell the member "count == KW's observed count" is KW-satisfied
# by construction — the family would add one guaranteed-satisfied candidate
# per cell (pure selection noise) with no realistic chance of clearing its MDL
# + selection bar; count comparisons remain, as they are relational only.
#
# MDL statement cost L(C) = sum over grammar production choice points of
# log2(#alternatives). Unordered atom pairs are charged as ordered (a
# deliberate ~1-bit overprice, erring against candidates). The result of a run
# is scoped to this grammar and depth: "no survivor within this declared
# grammar at depth <= 2" — never a universal completeness claim.
#
# The probe set (signature dedup) and the rarity sample are drawn from
# DISJOINT seed streams; the selection charge is computed from the number of
# distinct predicate classes measured in the same run at the frozen probe
# size. Sampling is exact rejection: uniform over C1^C4 orderings (31
# free pair slots x 2^31 orientations, first pair pinned 63,0), accepted iff
# the transition multiset equals C5's (which implies C2).
# ============================================================================

_GS_PC = [bin(x).count("1") for x in range(64)]

def _gs_rev3(t):
    """Reverse the bit order of a 3-bit value (trigram flip)."""
    return ((t & 1) << 2) | (t & 2) | ((t >> 2) & 1)

def _gs_t_atoms():
    """T-domain atoms: predicates on a transition (a,b) = (s_t, s_{t+1})."""
    atoms = []  # (label, spec)
    for op in ("==", "<=", ">="):
        for c in range(7):
            atoms.append((f"d{op}{c}", ("d", op, c)))
    # d mod k restricted to k in {2,3}: for d in 0..6, d mod 8 = d (identity,
    # duplicates the equality family) and d mod 4 / d mod 6 classes are unions
    # of at most two equality atoms (d2-expressible); a restriction frozen in code.
    for k in (2, 3):
        for r in range(k):
            atoms.append((f"d%{k}=={r}", ("dmod", k, r)))
    atoms.append(("b==comp(a)", ("comp",)))
    atoms.append(("b==rev(a)", ("rev",)))
    for op in ("==", "<=", ">="):
        for c in range(13):
            atoms.append((f"pcsum{op}{c}", ("pcsum", op, c)))
    for op in ("==", "<=", ">="):
        for c in range(-6, 7):
            atoms.append((f"dpc{op}{c}", ("dpc", op, c)))
    # Trigram-link family: the COMPLETE 2 (channel of b) x 2 (channel of a)
    # x 3 (relation: equality, 3-bit complement, 3-bit reversal) = 12 members.
    for lbl, kind in (
            ("lt(b)==ut(a)", "lu"), ("lt(b)==lt(a)", "ll"),
            ("ut(b)==ut(a)", "uu"), ("ut(b)==lt(a)", "ul"),
            ("ut(b)==c3(ut(a))", "ucu"), ("lt(b)==c3(lt(a))", "lcl"),
            ("ut(b)==c3(lt(a))", "ucl"), ("lt(b)==c3(ut(a))", "lcu"),
            ("ut(b)==r3(ut(a))", "uru"), ("lt(b)==r3(lt(a))", "lrl"),
            ("ut(b)==r3(lt(a))", "url"), ("lt(b)==r3(ut(a))", "lru")):
        atoms.append((lbl, ("tri", kind)))
    return atoms

def _gs_p_atoms():
    """P-domain atoms: predicates on a single position (s_i, i)."""
    atoms = []
    for op in ("==", "<=", ">="):
        for c in range(7):
            atoms.append((f"pc{op}{c}", ("pc", op, c)))
    for r in range(2):
        atoms.append((f"pc%2=={r}", ("pcmod", 2, r)))
    atoms.append(("ut==lt", ("plu", "eq")))
    atoms.append(("ut==c3(lt)", ("plu", "c")))
    atoms.append(("ut==r3(lt)", ("plu", "r")))
    atoms.append(("s==0", ("sval", 0)))
    atoms.append(("s==63", ("sval", 63)))
    atoms.append(("s==rev(s)", ("spal",)))
    # Position-coupled popcount: full mod-k family, k in {2,3,4,6,8} (the same
    # k-set as the gates).
    for k in (2, 3, 4, 6, 8):
        for r in range(k):
            atoms.append((f"(pc+i)%{k}=={r}", ("pci", k, r)))
    return atoms

def _gs_cmpv(x, op, c):
    return x == c if op == "==" else (x <= c if op == "<=" else x >= c)

def _gs_eval_t_atom(spec, a, b):
    k = spec[0]
    if k == "d":    return _gs_cmpv(_GS_PC[a ^ b], spec[1], spec[2])
    if k == "dmod": return _GS_PC[a ^ b] % spec[1] == spec[2]
    if k == "comp": return b == (a ^ 63)
    if k == "rev":  return b == reverse_6bit(a)
    if k == "pcsum": return _gs_cmpv(_GS_PC[a] + _GS_PC[b], spec[1], spec[2])
    if k == "dpc":  return _gs_cmpv(_GS_PC[b] - _GS_PC[a], spec[1], spec[2])
    if k == "tri":
        la, ua, lb, ub = a & 7, a >> 3, b & 7, b >> 3
        return {"lu": lb == ua, "ll": lb == la, "uu": ub == ua, "ul": ub == la,
                "ucu": ub == (ua ^ 7), "lcl": lb == (la ^ 7),
                "ucl": ub == (la ^ 7), "lcu": lb == (ua ^ 7),
                "uru": ub == _gs_rev3(ua), "lrl": lb == _gs_rev3(la),
                "url": ub == _gs_rev3(la), "lru": lb == _gs_rev3(ua)}[spec[1]]

def _gs_eval_p_atom(spec, s, i):
    k = spec[0]
    if k == "pc":    return _gs_cmpv(_GS_PC[s], spec[1], spec[2])
    if k == "pcmod": return _GS_PC[s] % spec[1] == spec[2]
    if k == "plu":
        l, u = s & 7, s >> 3
        return u == l if spec[1] == "eq" else (u == (l ^ 7) if spec[1] == "c"
                                               else u == _gs_rev3(l))
    if k == "sval":  return s == spec[1]
    if k == "spal":  return s == reverse_6bit(s)
    if k == "pci":   return (_GS_PC[s] + i) % spec[1] == spec[2]

def _gs_build_gates(nidx, is_t):
    """Structural index-subset gates (bitmask per gate)."""
    gates = [("ALL", (1 << nidx) - 1)]
    if is_t:
        gates.append(("WITHIN", sum(1 << t for t in range(nidx) if t % 2 == 0)))
        gates.append(("BOUNDARY", sum(1 << t for t in range(nidx) if t % 2 == 1)))
        ks = (3, 4, 6, 8)
    else:
        ks = (2, 3, 4, 6, 8)
    for k in ks:
        for r in range(k):
            gates.append((f"i%{k}=={r}",
                          sum(1 << i for i in range(nidx) if i % k == r)))
    return gates

_GS_QUANTS = ("ALL", "EXISTS", "NONE", "CNT_EVEN", "CNT_ODD")
_GS_D2_QUANTS = ("ALL", "EXISTS", "NONE")

# Shared state for forked worker processes (populated by run_grammar_search
# before any Pool is created; workers inherit it via fork).
_GS = {}

def _gs_one_sample(rng):
    """Draw one uniform C1^C4 ordering accepted on the exact C5 multiset
    (which implies C2). Returns (sequence, #trials)."""
    # Local copy: keeps every batch a pure function of its own seed (the
    # shared list must never be mutated across checkpointable batches).
    others, target, pc = list(_GS["others"]), _GS["target"], _GS_PC
    trials = 0
    while True:
        trials += 1
        rng.shuffle(others)
        seq = [63, 0]
        counts = [0] * 7
        counts[6] = 1            # within-pair 63->0 transition
        ok = True
        last = 0
        for a, b in others:
            if rng.random() < 0.5:
                a, b = b, a
            d = pc[last ^ a]
            counts[d] += 1
            if counts[d] > target[d]:
                ok = False
                break
            w = pc[a ^ b]
            counts[w] += 1
            if counts[w] > target[w]:
                ok = False
                break
            seq.append(a)
            seq.append(b)
            last = b
        if ok and counts == target:
            return seq, trials

def _gs_seq_masks(seq):
    """Per-sequence atom bitmasks: one 63-bit mask per T-atom (transitions),
    one 64-bit mask per P-atom (positions)."""
    tm = []
    pairs = [(seq[t], seq[t + 1]) for t in range(63)]
    for _, spec in _GS["t_atoms"]:
        m = 0
        for t, (a, b) in enumerate(pairs):
            if _gs_eval_t_atom(spec, a, b):
                m |= 1 << t
        tm.append(m)
    pm = []
    for _, spec in _GS["p_atoms"]:
        m = 0
        for i in range(64):
            if _gs_eval_p_atom(spec, seq[i], i):
                m |= 1 << i
        pm.append(m)
    return tm, pm

def _gs_gen_candidates():
    """Enumerate every candidate of the declared grammar at depth <= 2.
    Tuple forms:
      ("d1",  dom, qi, gi, ai)             single atom under quantifier+gate
      ("cmp", dom, gi, a1, a2)             count comparison, a1 < a2
      ("bool",dom, qi, gi, conn, a1, a2)   two-atom &,|,-> (a1<a2 for &,|)
    """
    cands = []
    T_ATOMS, P_ATOMS = _GS["t_atoms"], _GS["p_atoms"]
    T_GATES, P_GATES = _GS["t_gates"], _GS["p_gates"]
    d2_tgates = _GS["d2_tgates"]
    d2_pgates = _GS["d2_pgates"]
    for dom, atoms, gates in (("T", T_ATOMS, T_GATES), ("P", P_ATOMS, P_GATES)):
        for qi in range(len(_GS_QUANTS)):
            for gi in range(len(gates)):
                for ai in range(len(atoms)):
                    cands.append(("d1", dom, qi, gi, ai))
    for dom, atoms in (("T", T_ATOMS), ("P", P_ATOMS)):
        gset = d2_tgates if dom == "T" else d2_pgates
        n = len(atoms)
        for gi in gset:
            for a1 in range(n):
                for a2 in range(a1 + 1, n):
                    cands.append(("cmp", dom, gi, a1, a2))
    for dom, atoms in (("T", T_ATOMS), ("P", P_ATOMS)):
        gset = d2_tgates if dom == "T" else d2_pgates
        n = len(atoms)
        for qname in _GS_D2_QUANTS:
            qi = _GS_QUANTS.index(qname)
            for gi in gset:
                for a1 in range(n):
                    for a2 in range(a1 + 1, n):
                        cands.append(("bool", dom, qi, gi, "&", a1, a2))
                        cands.append(("bool", dom, qi, gi, "|", a1, a2))
                for a1 in range(n):
                    for a2 in range(n):
                        if a1 != a2:
                            cands.append(("bool", dom, qi, gi, "->", a1, a2))
    return cands

def _gs_cand_L(c):
    """MDL statement cost L(C) in bits: sum of log2(#alternatives) over the
    grammar's production choice points. Unordered pairs charged as ordered
    (deliberate overprice, errs against candidates)."""
    base = math.log2(3) + math.log2(2)  # form choice + domain choice
    na = len(_GS["t_atoms"]) if c[1] == "T" else len(_GS["p_atoms"])
    if c[0] == "d1":
        return base + math.log2(len(_GS_QUANTS)) + math.log2(24) + math.log2(na)
    if c[0] == "cmp":
        return base + math.log2(3) + 2 * math.log2(na)
    return (base + math.log2(len(_GS_D2_QUANTS)) + math.log2(3) + math.log2(3)
            + 2 * math.log2(na))

def _gs_eval_cand(c, tm, pm):
    masks = tm if c[1] == "T" else pm
    gates = _GS["t_gates"] if c[1] == "T" else _GS["p_gates"]
    if c[0] == "d1":
        _, _, qi, gi, ai = c
        g = gates[gi][1]
        m = masks[ai] & g
    elif c[0] == "cmp":
        _, _, gi, a1, a2 = c
        g = gates[gi][1]
        return (masks[a1] & g).bit_count() == (masks[a2] & g).bit_count()
    else:
        _, _, qi, gi, conn, a1, a2 = c
        g = gates[gi][1]
        m1, m2 = masks[a1], masks[a2]
        m = (m1 & m2 if conn == "&" else (m1 | m2 if conn == "|"
                                          else (~m1 | m2))) & g
    q = _GS_QUANTS[qi]
    if q == "ALL":    return m == gates[gi][1]
    if q == "EXISTS": return m != 0
    if q == "NONE":   return m == 0
    if q == "CNT_EVEN": return m.bit_count() % 2 == 0
    return m.bit_count() % 2 == 1

def _gs_pretty(c):
    atoms = _GS["t_atoms"] if c[1] == "T" else _GS["p_atoms"]
    gates = _GS["t_gates"] if c[1] == "T" else _GS["p_gates"]
    if c[0] == "d1":
        return f"{_GS_QUANTS[c[2]]}[{c[1]}:{gates[c[3]][0]}] {atoms[c[4]][0]}"
    if c[0] == "cmp":
        return (f"#[{c[1]}:{gates[c[2]][0]}]({atoms[c[3]][0]}) == "
                f"#({atoms[c[4]][0]})")
    return (f"{_GS_QUANTS[c[2]]}[{c[1]}:{gates[c[3]][0]}] "
            f"({atoms[c[5]][0]} {c[4]} {atoms[c[6]][0]})")

def _gs_probe_worker(args):
    seed, want = args
    rng = random.Random(seed)
    out, trials = [], 0
    t0 = time.time()
    for _ in range(want):
        seq, tr = _gs_one_sample(rng)
        out.append(seq)
        trials += tr
    return out, trials, time.time() - t0

def _gs_sig_worker(rng_):
    """Signature dedup over a candidate index range, using the probe masks."""
    lo, hi = rng_
    tm0, pm0 = _GS["probe_tm"][0], _GS["probe_pm"][0]  # KW
    nprobe = len(_GS["probe_tm"]) - 1
    out = []
    for idx in range(lo, hi):
        c = _GS["cands"][idx]
        kw = _gs_eval_cand(c, tm0, pm0)
        sig = 0
        for s in range(1, nprobe + 1):
            if _gs_eval_cand(c, _GS["probe_tm"][s], _GS["probe_pm"][s]):
                sig |= 1 << s
        out.append((idx, kw, sig))
    return out

def _gs_rarity_batch(args):
    """Generate `want` fresh samples (disjoint seed stream) and count hits for
    every rarity-tested candidate. One checkpointable unit of work."""
    batch_idx, seed, want = args
    rng = random.Random(seed)
    cands = _GS["rcands"]
    hits = [0] * len(cands)
    trials = 0
    t0 = time.time()
    for j in range(want):
        seq, tr = _gs_one_sample(rng)
        trials += tr
        if j == 0:  # per-batch sanity: C4 pin + C2 (no distance-5 transition)
            if not (seq[0] == 63 and seq[1] == 0):
                raise AssertionError('guard failed: seq[0] == 63 and seq[1] == 0')
            if not (all(_GS_PC[seq[i] ^ seq[i + 1]] != 5 for i in range(63))):
                raise AssertionError('guard failed: all(_GS_PC[seq[i] ^ seq[i + 1]] != 5 for i in range(63))')
        tm, pm = _gs_seq_masks(seq)
        for ci, c in enumerate(cands):
            if _gs_eval_cand(c, tm, pm):
                hits[ci] += 1
    return batch_idx, want, trials, hits, time.time() - t0

def _gs_wilson_lower(hits, n, z=1.645):
    """One-sided 95% Wilson score lower bound for a binomial proportion."""
    if n == 0:
        return 0.0
    p = hits / n
    z2 = z * z
    denom = 1 + z2 / n
    center = p + z2 / (2 * n)
    rad = z * math.sqrt(p * (1 - p) / n + z2 / (4 * n * n))
    return max(0.0, (center - rad) / denom)

def _gs_setup_population():
    """Populate _GS["others"] / _GS["target"] — the uniform C1^C2^C4^C5
    reference-population definition (the declared conditioning, not a grammar
    terminal). Shared verbatim by run_grammar_search (U2) and run_prereg_h1h3
    (pure code motion from run_grammar_search, 2026-07-26; U2 output verified
    byte-identical across the move)."""
    pairs = [(binary_hexagrams[2 * i], binary_hexagrams[2 * i + 1])
             for i in range(32)]
    others = []
    for p in pairs:
        if set(p) != {0, 63}:
            others.append(p)
    if not (len(others) == 31):
        raise AssertionError('guard failed: len(others) == 31')
    _GS["others"] = others
    kw_diffs = [_GS_PC[binary_hexagrams[i] ^ binary_hexagrams[i + 1]]
                for i in range(63)]
    target = [0] * 7
    for d in kw_diffs:
        target[d] += 1
    # C5's transition multiset (matches the published constraint definition).
    if not (target == [0, 2, 20, 13, 19, 0, 9]):
        raise AssertionError(target)
    _GS["target"] = target


# ---------------------------------------------------------------------------
# SEED-STREAM DISJOINTNESS GUARD (added 2026-09-02, batch C2).
#
# Four sampling streams are derived from one base seed by fixed offsets:
#
#     U2 probe       seed +   100 + w      w = 0 .. workers-1
#     U2 rarity      seed + 10000 + b      b = 0 .. batches-1
#     prereg thr     seed + 20000 + b      b = 0 .. batches-1
#     prereg eval    seed + 30000 + b      b = 0 .. batches-1
#
# The offsets are 10,000 apart and the batch index is added on top, so the
# streams are disjoint only while the index stays inside that gap. Nothing
# enforced it: --gs-batches was unbounded. EXHIBITED at --gs-batches 20000 with
# --seed 42, threshold batch 10005 and evaluation batch 5 are the SAME stream --
#
#     42 + 20000 + 10005  ==  42 + 30000 + 5  ==  30047
#
# so the pre-registered evaluation stream would silently re-draw samples the
# threshold stream had already used to set the very thresholds it is evaluated
# against. That is a circularity, not a slowdown, and it produces no error and
# no visible symptom -- the run completes and reports verdicts.
#
# THE BOUND IS DELIBERATELY ONE BELOW THE TIGHT ONE. batches == 10000 is
# provably safe (the largest index is 9999, strictly inside the 10,000 gap), but
# a guard sitting exactly on the boundary it protects has no margin for a future
# off-by-one in the job-splitting loop. 10000 is refused, and the message says
# why, so nobody "fixes" it back by one.
#
# The workers leg is the sibling, swept with it: the probe offset is only 100,
# so w >= 9900 collides with the rarity stream. It has never been reached in
# practice -- workers defaults to the CPU count -- which is exactly the kind of
# unenforced invariant this project keeps finding after the fact.
#
# Gated by tests.py SEED_STREAMS_DISJOINT=1, which exhibits the arithmetic
# collision itself and not merely the constant.
# ---------------------------------------------------------------------------
_SEED_STREAM_OFFSETS = {"probe": 100, "rarity": 10000,
                        "prereg_threshold": 20000, "prereg_eval": 30000}
_SEED_STREAM_GAP = 10000


def _guard_seed_stream_disjointness(batches, workers, seed=None):
    """Refuse a batch/worker count, or a negative seed, that would make two seed streams overlap.
    Raises SystemExit(2) rather than returning a flag: this runs before any
    sampling, and a caller that ignored a return value would produce a report
    that looks exactly like a valid one. Not an `assert` -- guards must survive
    `python3 -O` (tests.py TestNoBareAsserts pins that convention).
    """
    if seed is not None and seed < 0: _g5b_exit2(f"roae.py: --seed {seed} refused: CPython seeds random.Random(n) by |n|, so a negative base seed mirrors the streams across zero (--seed -5050 makes the probe stream seed+100 and the rarity stream seed+10000 both |4950|). Use a seed >= 0.")
    if batches is None or batches < 1:
        _g5b_exit2(f"roae.py: --gs-batches must be >= 1, got {batches!r}")
    if workers is None or workers < 1:
        _g5b_exit2(f"roae.py: --gs-workers must be >= 1, got {workers!r}")
    if batches >= _SEED_STREAM_GAP:
        head = (f"roae.py: --gs-batches {batches} refused for seed-stream "
                f"disjointness (limit {_SEED_STREAM_GAP - 1}).\n"
                f"  Streams are seed+100+w, seed+10000+b, seed+20000+b, "
                f"seed+30000+b; the offsets are {_SEED_STREAM_GAP} apart.\n")
        if batches > _SEED_STREAM_GAP:
            # A collision genuinely EXISTS at this batch count; name one, and
            # name one that is really in range. Index _SEED_STREAM_GAP is the
            # first colliding threshold batch and it exists iff batches > gap.
            why = (f"  Threshold batch {_SEED_STREAM_GAP} and evaluation "
                   f"batch 0 are the same stream "
                   f"({_SEED_STREAM_OFFSETS['prereg_threshold']}+"
                   f"{_SEED_STREAM_GAP} == "
                   f"{_SEED_STREAM_OFFSETS['prereg_eval']}+0), so the "
                   f"pre-registered evaluation would re-draw the samples that "
                   f"set its own thresholds.")
        else:
            # batches == gap is provably safe (max index gap-1). Say exactly
            # that rather than inventing a collision that is not there.
            why = (f"  batches == {_SEED_STREAM_GAP} has no collision (the "
                   f"largest index is {_SEED_STREAM_GAP - 1}); it is refused "
                   f"only so the guard does not sit on the boundary it "
                   f"protects.")
        _g5b_exit2(head + why + "\n  Raise the OFFSETS if you need more "
                         "batches; do not raise this limit alone.")
    if workers >= _SEED_STREAM_GAP - _SEED_STREAM_OFFSETS["probe"]:
        _g5b_exit2(
            f"roae.py: --gs-workers {workers} would break seed-stream "
            f"disjointness (limit "
            f"{_SEED_STREAM_GAP - _SEED_STREAM_OFFSETS['probe'] - 1}).\n"
            f"  The probe stream is seed+100+w and the rarity stream is "
            f"seed+10000+b, so w >= "
            f"{_SEED_STREAM_GAP - _SEED_STREAM_OFFSETS['probe']} collides.")


def run_grammar_search(nsamp, nprobe, workers, batches, seed,
                       json_path, ckpt_path):
    """U2 grammar search over the declared depth<=2 grammar (see the section
    banner above for the design and the circularity firewall)."""
    _guard_seed_stream_disjointness(batches, workers, seed)
    from multiprocessing import Pool
    report = {}
    print("U2 grammar search (--grammar-search)")
    print(f"  run parameters: nsamp={nsamp} nprobe={nprobe} seed={seed} "
          f"workers={workers} batches={batches}")

    # ---- frozen grammar ----
    _GS["t_atoms"] = _gs_t_atoms()
    _GS["p_atoms"] = _gs_p_atoms()
    _GS["t_gates"] = _gs_build_gates(63, True)
    _GS["p_gates"] = _gs_build_gates(64, False)
    _GS["d2_tgates"] = (0, 1, 2)  # ALL, WITHIN, BOUNDARY
    p_glbl = [g[0] for g in _GS["p_gates"]]
    _GS["d2_pgates"] = tuple(p_glbl.index(x)
                             for x in ("ALL", "i%2==0", "i%2==1"))
    nt, np_ = len(_GS["t_atoms"]), len(_GS["p_atoms"])
    if not (nt == 118 and np_ == 52):   # frozen sizes
        raise AssertionError((nt, np_))
    if not (len(_GS["t_gates"]) == 24 and len(_GS["p_gates"]) == 24):
        raise AssertionError('guard failed: len(_GS["t_gates"]) == 24 and len(_GS["p_gates"]) == 24')

    # ---- population definition (the declared conditioning, not a terminal) ----
    _gs_setup_population()

    # ---- Phase A: probe samples (seed stream: seed+100+w) ----
    t0 = time.time()
    per = (nprobe + workers - 1) // workers
    jobs = []
    left = nprobe
    for w in range(workers):
        want = min(per, left)
        if want <= 0:
            break
        jobs.append((seed + 100 + w, want))
        left -= want
    with _mp_fork_ctx().Pool(workers) as pool:   # FV2-P D890, Codex F09-H04#13: fork pinned (3.14 defaults to forkserver)
        res = pool.map(_gs_probe_worker, jobs)
    probe = [s for r in res for s in r[0]][:nprobe]
    trials = sum(r[1] for r in res)
    cpu_a = sum(r[2] for r in res)
    wall_a = time.time() - t0
    print(f"[A] {len(probe)} probe samples, accept=1/{trials / len(probe):.0f}, "
          f"wall={wall_a:.1f}s, {cpu_a / len(probe) * 1000:.1f} cpu-ms/sample")
    report["probe_sample"] = dict(
        n=len(probe), trials=trials, wall_s=round(wall_a, 1),
        cpu_ms_per_sample=round(cpu_a / len(probe) * 1000, 2))

    # ---- Phase B: masks for KW + probe; candidate enumeration ----
    t0 = time.time()
    probe_tm, probe_pm = [], []
    for s in [list(binary_hexagrams)] + probe:
        tm, pm = _gs_seq_masks(s)
        probe_tm.append(tm)
        probe_pm.append(pm)
    _GS["probe_tm"], _GS["probe_pm"] = probe_tm, probe_pm
    _GS["cands"] = _gs_gen_candidates()
    n_syn = len(_GS["cands"])
    by_form = {}
    for c in _GS["cands"]:
        by_form[c[0]] = by_form.get(c[0], 0) + 1
    print(f"[B] masks in {time.time() - t0:.1f}s; syntactic candidates d<=2: "
          f"{n_syn} by form: {by_form} (NT={nt}, NP={np_})")
    report["grammar"] = dict(t_atoms=nt, p_atoms=np_, t_gates=24, p_gates=24,
                             quantifiers=list(_GS_QUANTS))
    report["syntactic"] = dict(total=n_syn, **by_form)

    # ---- Phase C: signature dedup on the probe set ----
    t0 = time.time()
    chunk = 4000
    ranges = [(i, min(i + chunk, n_syn)) for i in range(0, n_syn, chunk)]
    best = {}          # (kw, sig) -> candidate idx of min-L representative
    kw_true_syn = 0
    with _mp_fork_ctx().Pool(workers) as pool:   # FV2-P D890, Codex F09-H04#13: fork pinned (3.14 defaults to forkserver)
        for out in pool.imap(_gs_sig_worker, ranges):
            for idx, kw, sig in out:
                if kw:
                    kw_true_syn += 1
                key = (kw, sig)
                # Q-646: compare (L, idx), never L alone. _gs_cand_L depends only on
                # the form and len(atoms), so EVERY candidate sharing a (form, domain)
                # pair has an IDENTICAL L -- ties are structural, not rare. A strict
                # `<` therefore left the representative decided purely by worker
                # ARRIVAL ORDER, and this runs for every candidate, not only the
                # kw-true ones. Measured 2026-09-20: six candidates in one class all
                # scored 14.701306, and reversing arrival order moved the
                # representative from 0 to 5. Breaking the tie by candidate index
                # keeps Phase C order-independent even if the pool is ever switched
                # back to an unordered map. (The literal flag name is deliberately
                # not written here: Q-646's gate greps the whole file for it, so
                # naming it in prose would hold that gate red forever.)
                # G5a (Codex F04-014#2): the reduction step is _gs_phase_c_merge (end of this
                # file), so tests.py drives this code rather than a copy of it. The comparison
                # there is (L, idx) < (L, idx) against the current representative, as before;
                # these comment lines keep the file's later line numbers, which documents
                # cite, where they were.
                #
                _gs_phase_c_merge(best, key, idx)
    wall_c = time.time() - t0
    n_dist = len(best)
    sel = math.log2(n_dist)  # selection charge, pinned to THIS run's measure
    full = (1 << (nprobe + 1)) - 2  # bits 1..nprobe set
    kwsat = [(k, i) for k, i in best.items() if k[0]]
    trivial = [(k, i) for k, i in kwsat if k[1] == full]
    nontriv = [(k, i) for k, i in kwsat if k[1] != full]
    print(f"[C] dedup {wall_c:.1f}s: distinct={n_dist} "
          f"({n_dist / n_syn * 100:.1f}%), KW-sat syntactic={kw_true_syn}, "
          f"KW-sat distinct={len(kwsat)}, probe-trivial={len(trivial)}, "
          f"to-rarity={len(nontriv)}")
    print(f"[C] selection charge log2(distinct) = {sel:.2f} bits "
          f"(pinned to this run, probe={nprobe})")
    report["dedup"] = dict(distinct=n_dist, kw_sat_syntactic=kw_true_syn,
                           kw_sat_distinct=len(kwsat),
                           probe_trivial=len(trivial),
                           to_rarity=len(nontriv), wall_s=round(wall_c, 1),
                           selection_bits=round(sel, 2))

    # ---- Phase D: rarity on a DISJOINT sample stream (seed+10000+batch) ----
    ridx = [i for _, i in nontriv]
    _GS["rcands"] = [_GS["cands"][i] for i in ridx]
    per_batch = (nsamp + batches - 1) // batches
    jobs = []
    left = nsamp
    for b in range(batches):
        want = min(per_batch, left)
        if want <= 0:
            break
        jobs.append((b, seed + 10000 + b, want))
        left -= want
    jobs_by_batch = [(b, w) for b, _sd, w in jobs]
    done = {}          # batch_idx -> (n, hits)
    # 🔴 A CHECKPOINT ROW MUST CARRY THE IDENTITY OF THE RUN THAT PRODUCED IT.
    # Until 2026-09-03 the only field validated on load was `ncand`, while each batch draws from
    # `seed + 10000 + b`. So a resume under a DIFFERENT --seed silently reused rows computed on a
    # different stream whenever the candidate count happened to match, and the report then described
    # a single-seed run that never happened. Same for a changed --nsamp/--gs-batches, which move
    # `want` and the batch partition. Every field that selects the sample is now written and checked.
    # Q-646: ncand is a COUNT, not an IDENTITY. Phase D merges resumed rows BY
    # POSITION in the hits[] loop below, so two runs with the same candidate COUNT
    # but different candidates merged silently and misattributed hits -- measured
    # common=247 mismatched=116, with 4 predicates attributed 0/8 against a true
    # 8/8 or 6/8 while every identity check PASSED. This digest pins WHICH
    # candidates, in order. hashlib, not builtin hash(): hash() is
    # PYTHONHASHSEED-salted, so it would vary between runs and reintroduce exactly
    # the non-determinism this fixes.
    _ck_cands = hashlib.sha256(
        json.dumps([list(_GS["cands"][i]) for i in ridx],
                   separators=(",", ":")).encode()).hexdigest()[:16]
    _ck_ident = dict(seed=seed, ncand=len(ridx), batches=len(jobs), nsamp=nsamp,
                     cands=_ck_cands)
    if ckpt_path and os.path.exists(ckpt_path):
        rejected = {}
        with open(ckpt_path) as f:
            for line in f:
                line = line.strip()
                if not line:
                    continue
                try:
                    rec = _gs_ck_json_obj(line)   # FV2-P D894, Codex F12-012#8: "[1,2]" was an AttributeError
                except ValueError as e:
                    rejected[str(e)] = rejected.get(str(e), 0) + 1
                    continue
                # A row written before this fix has no `seed`; it cannot be shown to belong to this
                # run, so it is refused rather than trusted. Silently accepting it is the defect.
                bad = _gs_ck_row_mismatch(rec, _ck_ident, jobs_by_batch)   # G5a F04-015#5: identity + want (helper at end of file)
                want_b = dict(jobs_by_batch).get(rec.get("batch")) if type(rec.get("batch")) is int else None   # G5b F04-015#2: an unknown batch, or hits/n of the wrong shape, is refused; Q-1163 (Codex F1): a non-integer batch too ([] / {} raised TypeError)
                if want_b is None or rec.get("n") != want_b or not isinstance(rec.get("hits"), list) or len(rec["hits"]) != len(ridx):
                    bad.append("want/batch/n/hits")
                if bad:
                    key = ",".join(sorted(bad))
                    rejected[key] = rejected.get(key, 0) + 1
                    continue
                done[rec["batch"]] = (rec["n"], rec["hits"])
        for key, cnt in sorted(rejected.items()):
            print(f"[D] checkpoint: IGNORED {cnt} row(s) — mismatched {key} "
                  f"(rows from a different run are not reusable)")
        if done:
            print(f"[D] checkpoint: {len(done)} batches already complete")
    todo = [j for j in jobs if j[0] not in done]
    t0 = time.time()
    ck = _ck_open_append(ckpt_path) if ckpt_path else None
    nb_done = len(done)
    with _mp_fork_ctx().Pool(workers) as pool:   # FV2-P D890, Codex F09-H04#13: fork pinned (3.14 defaults to forkserver)
        for batch_idx, n_b, trials_b, hits_b, cpu_b in \
                pool.imap(_gs_rarity_batch, todo):
            done[batch_idx] = (n_b, hits_b)
            nb_done += 1
            if ck:
                ck.write(json.dumps(dict(batch=batch_idx, n=n_b,
                                         trials=trials_b, ncand=len(ridx),
                                         cands=_ck_cands,
                                         seed=seed, batches=len(jobs), nsamp=nsamp,
                                         want=dict(jobs_by_batch).get(batch_idx),
                                         hits=hits_b)) + "\n")
                ck.flush()
            if nb_done % 10 == 0 or nb_done == len(jobs):
                el = time.time() - t0
                print(f"[D] {nb_done}/{len(jobs)} batches, "
                      f"{el / 60:.1f} min elapsed", flush=True)
    if ck:
        ck.close()
    n_eff = sum(n for n, _ in done.values())
    hits = [0] * len(ridx)
    for n_b, h_b in done.values():
        for j, h in enumerate(h_b):
            hits[j] += h
    wall_d = time.time() - t0
    print(f"[D] rarity: {len(ridx)} candidates x {n_eff} samples, "
          f"wall={wall_d / 60:.1f} min")
    report["rarity"] = dict(cands=len(ridx), nsamp=n_eff,
                            wall_s=round(wall_d, 1))

    # ---- Phase E: MDL ledger, survivors, detection floor ----
    res_bits = math.log2(n_eff)
    floors = {}
    for c in _GS["cands"]:
        key = f"{c[0]}-{c[1]}"
        L = _gs_cand_L(c)
        if key not in floors or L < floors[key]:
            floors[key] = L
    min_L = min(floors.values())
    print(f"[E] resolution at n={n_eff}: {res_bits:.1f} bits; "
          f"L(C) floor by form: "
          + ", ".join(f"{k}={v:.1f}" for k, v in sorted(floors.items())))
    print(f"[E] DETECTION FLOOR: a survivor needs bits-explained > L(C) + "
          f"selection >= {min_L + sel:.1f} bits (cheapest form) — i.e. "
          f"population frequency below ~2^-{min_L + sel:.0f}. Direct "
          f"sampling resolves {res_bits:.1f} bits; anything between is "
          f"reportable only via the zero-hit escalation path.")
    survivors, zero_hit, killed = [], [], 0
    scored = []
    for j, idx in enumerate(ridx):
        c = _GS["cands"][idx]
        L = _gs_cand_L(c)
        h = hits[j]
        if h == 0:
            zero_hit.append((idx, L))
            continue
        be = -math.log2(h / n_eff)
        scored.append((be - L, be, L, h, idx))
        if be > L:
            survivors.append((idx, L, be, h))
        else:
            killed += 1
    zero_hit.sort(key=lambda x: x[1])
    scored.sort(reverse=True)
    print(f"[E] killed by observed hits: {killed}; "
          f"MDL-net-positive (pre-selection): {len(survivors)}; "
          f"zero-hit shortlist: {len(zero_hit)}")
    for idx, L, be, h in survivors[:20]:
        print(f"    SURVIVOR? L={L:.1f} be={be:.1f} hits={h}/{n_eff}: "
              f"{_gs_pretty(_GS['cands'][idx])}")
    for idx, L in zero_hit[:25]:
        print(f"    ZERO-HIT L={L:.1f}: {_gs_pretty(_GS['cands'][idx])}")
    print("[R] closest approaches (bits-explained - L(C), pre-selection):")
    for mg, be, L, h, idx in scored[:15]:
        print(f"    margin={mg:+.1f} be={be:.1f} L={L:.1f} hits={h}/{n_eff}: "
              f"{_gs_pretty(_GS['cands'][idx])}")
    rarest = min((s for s in scored), key=lambda s: s[3], default=None)
    wilson = None
    if rarest is not None:
        wilson = _gs_wilson_lower(rarest[3], n_eff)
        print(f"[R] rarest resolved candidate: {rarest[3]}/{n_eff} hits; "
              f"one-sided 95% Wilson lower bound f >= {wilson:.3g} "
              f"(<= {-math.log2(wilson):.1f} bits)")
    report["mdl"] = dict(
        resolution_bits=round(res_bits, 1),
        L_floor_by_form={k: round(v, 2) for k, v in sorted(floors.items())},
        detection_floor_bits=round(min_L + sel, 1),
        killed_by_hits=killed, survivors=len(survivors),
        zero_hit=len(zero_hit),
        survivor_list=[(round(L, 1), round(be, 1), h,
                        _gs_pretty(_GS["cands"][i]))
                       for i, L, be, h in survivors[:50]],
        zero_hit_list=[(round(L, 1), _gs_pretty(_GS["cands"][i]))
                       for i, L in zero_hit[:50]])
    report["closest"] = [(round(mg, 2), round(be, 2), round(L, 2), h,
                          _gs_pretty(_GS["cands"][i]))
                         for mg, be, L, h, i in scored[:15]]
    if wilson is not None:
        report["rarest"] = dict(hits=rarest[3], n=n_eff,
                                wilson_lower_f=wilson,
                                wilson_bits=round(-math.log2(wilson), 2))

    # rarity histogram (floor of -log2 f) for the record
    hist = {}
    for j in range(len(ridx)):
        h = hits[j]
        band = "zero-hit" if h == 0 else str(int(-math.log2(h / n_eff)))
        hist[band] = hist.get(band, 0) + 1
    report["rarity_hist_negl2f_floor"] = dict(
        sorted(hist.items(),
               key=lambda kv: 999 if kv[0] == "zero-hit" else int(kv[0])))
    print(f"[H] -log2(f) floor histogram: {report['rarity_hist_negl2f_floor']}")

    # sanity: C2 as a grammar sentence must hold on KW and all probe samples
    t_lbls = [a[0] for a in _GS["t_atoms"]]
    c2c = ("d1", "T", _GS_QUANTS.index("NONE"), 0, t_lbls.index("d==5"))
    if not (_gs_eval_cand(c2c, probe_tm[0], probe_pm[0])):
        raise AssertionError('guard failed: _gs_eval_cand(c2c, probe_tm[0], probe_pm[0])')
    if not (all(_gs_eval_cand(c2c, probe_tm[s], probe_pm[s])
               for s in range(1, min(51, nprobe + 1)))):
        raise AssertionError('guard failed: all(_gs_eval_cand(c2c, probe_tm[s], probe_pm[s]) for s in range(1, min(51, nprobe + 1)))')
    print("[S] sanity: NONE[T:ALL] d==5 (C2) true on KW + probe: OK")

    verdict = ("NULL — no survivor within the declared grammar at depth <= 2"
               if not survivors and not zero_hit else
               "ATTENTION — survivor or zero-hit shortlist present; "
               "run the circularity audit before any claim")
    print(f"[V] {verdict}")
    report["verdict"] = verdict
    report["preregistration"] = dict(
        nsamp=nsamp, nprobe=nprobe, seed=seed,
        probe_seed_stream=f"seed+100+w (w=0..{workers - 1})",
        rarity_seed_stream=f"seed+10000+b (b=0..{len(jobs) - 1})",
        selection_charge="log2(distinct classes at frozen probe size)",
        depth="d<=2; d=3 only if a d<=2 candidate survives the MDL prefilter")
    if json_path:
        with open(json_path, "w") as f:
            json.dump(report, f, indent=1)
        print(f"[W] report written to {json_path}")


# ============================================================================
# Pre-registered H1/H3 test (--prereg-h1h3)
# Developed with AI assistance (Claude/Fable, Anthropic).
#
# K = 4 pre-declared predicates over the same uniform C1^C2^C4^C5 reference
# population as the U2 grammar search (same sampler, _gs_one_sample; same
# population definition, _gs_setup_population). Frozen spec (authoritative;
# this code implements it verbatim): the pre-registration document of
# 2026-07-26. Everything below — functionals, threshold rules, seed streams,
# L(C) menus, the log2(K)=2.00 selection charge, the cross-check gate, and the
# pre-registered prediction that ALL FOUR tests FAIL their bars — was frozen
# before this code was written.
#
# Notation (1-indexed pair slots j; transitions i = 0..62; d_i = popcount of
# the i-th transition):
#   A(S)  = sum_{i=0..61} d_i * d_{i+1}        (lag-1 product sum, = F4'
#           dist_autocorr; H1's functional)
#   D6(S) = { j in 1..32 : within-pair distance of slot j == 6 }   (|D6| = 8,
#           forced — a constant of the population)
#   M1(S) = { j in 1..31 : boundary after slot j has d == 1 }      (|M1| = 2,
#           forced)
#   P(S)  = #{ j in D6 : j in {1,32} or (j-1) in D6 or (j+1) in D6 }
#   Q(S)  = #{ j in M1 : j in D6 or (j+1) in D6 }
#
# The four tests and their frozen threshold rules:
#   T1 H1-median:    A(S) <= med*(A), med*(A) = lower sample median from the
#                    threshold stream ONLY (KW held out).
#   T2 H1-perm-sign: A(S) <= 693 = floor((S1^2 - S2)/63), S1 = 211, S2 = 827
#                    — a closed-form constant of C5's declared multiset.
#   T3 H3-P:         P(S) >= med*(P), med*(P) = upper sample median ("ge"
#                    rule) from the threshold stream ONLY.
#   T4 H3-Q:         Q(S) = 2 (universal cushion form; no numeric threshold).
#
# CIRCULARITY FIREWALL (KW hold-out, structural): the threshold stream
# (seed+20000+b) is sampled and med*(A)/med*(P) are computed, printed, and
# persisted BEFORE any code path below evaluates a functional on the KW
# array. KW-FUNCTIONAL evaluation enters exactly twice, both after that
# freeze point: (i) the KW-satisfaction bits, (ii) the at-KW masses — which
# are reported as C3-class DATA (descriptive, priced-as-data), never as a
# test. The boundary is functional evaluation, NOT contact: the reference
# population is built from KW before the thresholds are drawn
# (_gs_setup_population reads binary_hexagrams for the 31 C1 pair units and
# the C5 transition multiset, and is called first in run_prereg_h1h3) —
# disclosed, deliberate conditioning on C1 & C5, priced as such. The
# evaluation stream (seed+30000+b) is disjoint from the threshold stream and
# from U2's streams (+100+w probe, +10000+b rarity) at the same base seed
# ONLY while batches < 10000, the gap between the two offsets: --gs-batches
# 20000 makes threshold batch 10000+k and evaluation batch k seed-identical.
# BOUNDED 2026-09-02 (batch C2): _guard_seed_stream_disjointness() now refuses
# batches >= 10000 (and workers >= 9900, the probe/rarity sibling) before any
# sampling starts. This comment read "--gs-batches is currently unbounded" and
# said "Bound it before raising it"; it is bounded, and raising the LIMIT alone
# would restore the defect -- raise the OFFSETS.
#
# Accounting (frozen): L(C) per test from the declared coarse menus
# (T1 7.58, T2 7.58, T3 9.17, T4 8.06 bits — breakdown in the spec §4.1),
# selection charge log2(K) = log2(4) = 2.00 bits. A test passes iff KW
# satisfies its predicate AND bits-explained = -log2 f_eval > L(C) + 2.00.
# Pre-registered prediction: 4/4 FAIL (an expected, legitimate null).
#
# Validity gate (spec §3.5): the evaluation stream's mass(A <= 648) must
# reproduce the independently-measured F4' dist_autocorr figure 0.04789
# within +-0.005 (Knuth importance-weighted estimator, f4p_tier1.out row 10).
# On failure: hard stop, no verdicts.
# ============================================================================

# The parity shadow ("no two odd-d transitions adjacent") is a theorem of the
# system (TR-6/TR-7) with provable population mass 1 — asserted per batch as a
# sampler-correctness detector only; deliberately NOT charged in K.

def _ph_stats(seq):
    """One pass over a population member: returns (A, P, Q, parity_ok) per
    the frozen definitions above. Integer arithmetic only."""
    pc = _GS_PC
    d = [pc[seq[i] ^ seq[i + 1]] for i in range(63)]
    A = 0
    for i in range(62):
        A += d[i] * d[i + 1]
    # D6: within-pair transition of slot j is transition index 2j-2 (even i).
    d6 = [False] * 34            # 1..32 used; sentinels at 0 and 33
    for j in range(1, 33):
        if d[2 * j - 2] == 6:
            d6[j] = True
    P = 0
    for j in range(1, 33):
        if d6[j] and (j == 1 or j == 32 or d6[j - 1] or d6[j + 1]):
            P += 1
    # M1: boundary after slot j is transition index 2j-1 (odd i), j in 1..31.
    Q = 0
    for j in range(1, 32):
        if d[2 * j - 1] == 1 and (d6[j] or d6[j + 1]):
            Q += 1
    parity_ok = not any(d[i] % 2 == 1 and d[i + 1] % 2 == 1
                        for i in range(62))
    return A, P, Q, parity_ok

def _ph_batch(args):
    """Sample `want` fresh population members from one seed stream and return
    per-batch histograms of A, P, Q. One checkpointable unit of work, shared
    by the threshold and evaluation streams (they differ only in seed_off).
    Returns (batch_idx, want, trials, histA, histP, histQ, parity_viol, wall).
    """
    batch_idx, seed_base, seed_off, want = args
    rng = random.Random(seed_base + seed_off + batch_idx)
    hist_a, hist_p, hist_q = {}, {}, {}
    parity_viol = 0
    trials = 0
    t0 = time.time()
    for j in range(want):
        seq, tr = _gs_one_sample(rng)
        trials += tr
        if j == 0:  # per-batch sanity: C4 pin + C2 (no distance-5 transition)
            if not (seq[0] == 63 and seq[1] == 0):
                raise AssertionError('guard failed: seq[0] == 63 and seq[1] == 0')
            if not (all(_GS_PC[seq[i] ^ seq[i + 1]] != 5 for i in range(63))):
                raise AssertionError('guard failed: all(_GS_PC[seq[i] ^ seq[i + 1]] != 5 for i in range(63))')
        a, p, q, ok = _ph_stats(seq)
        if not ok:
            parity_viol += 1
        hist_a[a] = hist_a.get(a, 0) + 1
        hist_p[p] = hist_p.get(p, 0) + 1
        hist_q[q] = hist_q.get(q, 0) + 1
    return (batch_idx, want, trials, hist_a, hist_p, hist_q, parity_viol,
            time.time() - t0)

def _ph_median(hist, mode):
    """Frozen median rules of the spec (§3.2) on an integer histogram.
    mode "le": smallest integer tau with F(X <= tau) >= 1/2   (for T1's A).
    mode "ge": largest integer tau with F(X >= tau) >= 1/2    (for T3's P).
    """
    n = sum(hist.values())
    if not (n > 0 and mode in ("le", "ge")):
        raise AssertionError('guard failed: n > 0 and mode in ("le", "ge")')
    if mode == "le":
        cum = 0
        for v in sorted(hist):
            cum += hist[v]
            if 2 * cum >= n:
                return v
    else:
        cum = 0
        for v in sorted(hist, reverse=True):
            cum += hist[v]
            if 2 * cum >= n:
                return v
    raise AssertionError("unreachable: histogram exhausted")

def _ph_run_stream(label, seed, seed_off, ntotal, workers, batches,
                   ckpt_path, phase_tag):
    """Run one seed stream (threshold or evaluation) through _ph_batch with
    the Phase-D JSONL checkpoint pattern. Returns (histA, histP, histQ,
    n_eff, trials, parity_viol)."""
    from multiprocessing import Pool
    per_batch = (ntotal + batches - 1) // batches
    jobs = []
    left = ntotal
    for b in range(batches):
        want = min(per_batch, left)
        if want <= 0:
            break
        jobs.append((b, seed, seed_off, want))
        left -= want
    done = {}  # batch_idx -> record dict
    if ckpt_path and os.path.exists(ckpt_path):
        with open(ckpt_path) as f:
            for line in f:
                rec = _ph_ck_row(line, label)   # G5b F04-014#5: a torn (unparsable) row is skipped, not fatal
                if rec is not None and _ph_ck_ok(rec, phase_tag, seed, seed_off, jobs, label):   # G5b F12-012#2, F04-014#1
                    done[rec["batch"]] = rec
        if done:
            print(f"[{label}] checkpoint: {len(done)} batches already "
                  f"complete")
    todo = [j for j in jobs if j[0] not in done]
    t0 = time.time()
    ck = _ck_open_append(ckpt_path) if ckpt_path else None
    nb_done = len(done)
    with _mp_fork_ctx().Pool(workers) as pool:   # FV2-P D890, Codex F09-H04#13: fork pinned (3.14 defaults to forkserver)
        for (batch_idx, n_b, trials_b, ha, hp, hq, pv, cpu_b) in \
                pool.imap(_ph_batch, todo):
            rec = dict(phase=phase_tag, seed=seed, seed_off=seed_off, batches=len(jobs), want=dict((j[0], j[3]) for j in jobs).get(batch_idx), batch=batch_idx, n=n_b,   # G5b: the partition is part of the identity
                       trials=trials_b, parity_viol=pv, hist_a=ha,
                       hist_p=hp, hist_q=hq)
            done[batch_idx] = rec
            nb_done += 1
            if ck:
                ck.write(json.dumps(rec) + "\n")
                ck.flush()
            if nb_done % 10 == 0 or nb_done == len(jobs):
                el = time.time() - t0
                print(f"[{label}] {nb_done}/{len(jobs)} batches, "
                      f"{el / 60:.1f} min elapsed", flush=True)
    if ck:
        ck.close()
    hist_a, hist_p, hist_q = {}, {}, {}
    n_eff = trials = parity_viol = 0
    for rec in done.values():
        n_eff += rec["n"]
        trials += rec["trials"]
        parity_viol += rec["parity_viol"]
        for hist, key in ((hist_a, "hist_a"), (hist_p, "hist_p"),
                          (hist_q, "hist_q")):
            for k, v in rec[key].items():
                k = int(k)  # JSON round-trip stringifies integer keys
                hist[k] = hist.get(k, 0) + v
    if not (n_eff == ntotal):
        raise AssertionError((n_eff, ntotal))
    # Parity shadow is a theorem (mass 1): any violation = sampler bug.
    if not (parity_viol == 0):
        raise AssertionError(f"parity-shadow violation: sampler defect")
    return hist_a, hist_p, hist_q, n_eff, trials, parity_viol

def _ph_mass(hist, pred):
    """Fraction of histogram mass on values satisfying pred."""
    n = sum(hist.values())
    return sum(c for v, c in hist.items() if pred(v)) / n

# Zero-hit status token for the pre-registered H1/H3 grading.
#
# ⚠ WHY THIS EXISTS (2026-09-25, Q-758 / Codex V3A-042#3). The frozen spec
# (PREREG_H1_H3_TEST_2026_07_26.md §4.3) says: "if any predicate somehow scores
# 0 hits, report the one-sided 95% Wilson bound via `_gs_wilson_lower` and stop
# — no auto-escalation". Until this date the grader instead computed
# `passed = bool(kw_sat[t]) and hits > 0 and be > bar`, so a KW-satisfied
# predicate with ZERO hits in the evaluation stream (the rarest possible outcome,
# i.e. the strongest evidence FOR the hypothesis) was graded "FAIL" and counted
# toward "NULL ... 4/4 FAIL -> HELD". That inverted the spec's exceptional path.
# Now such a test is graded by the spec's iff against its REPORTED bound: the
# one-sided 95% Wilson lower bound on bits-explained (be_lo). If be_lo clears the
# bar the test PASSes like any other PASS (NO CLAIM; the §8 re-audit fires); at
# the pre-registered N_eval = 1e6 that is always the case (18.4954 bits; printed 18.50). Only a
# zero-hit whose bound cannot resolve the bar (too small an N) gets status
# ZERO-HIT:STOP: not graded, and the 4/4-FAIL prediction reads UNDECIDED rather
# than HELD. A KW-UNsatisfied predicate still FAILs even at 0 hits: the
# criterion's first conjunct ("KW satisfies the predicate") is false. Both
# halves were ruled by a Fable pre-publication review on 2026-09-25
# (ROAE_ZEROHIT_RULE=CHANGE; the KW-unsatisfied half approved as written).
PH_ZERO_HIT = "ZERO-HIT:STOP"


def _ph_grade(kw_satisfies, f_eval, n, bar):
    """Grade ONE pre-registered test (spec §4.3). Pure: no I/O, no sampling.

    Returns a dict with hits, be (bits explained, or None when not computed),
    be_lo / be_hi (two one-sided 95% Wilson bounds in bits, a ~90% two-sided interval), f_lo, status
    (PASS / FAIL / FAIL-KW / ZERO-HIT:STOP) and the printed verdict."""
    hits = round(f_eval * n)
    f_lo = _gs_wilson_lower(hits, n)
    f_hi = 1.0 - _gs_wilson_lower(n - hits, n)
    be_lo = -math.log2(f_hi) if f_hi > 0 else float("inf")
    be_hi = -math.log2(f_lo) if f_lo > 0 else float("inf")
    if not kw_satisfies:
        status, be = "FAIL-KW", (None if hits == 0 else -math.log2(f_eval))
        verdict = "FAIL (KW-unsatisfied, 0 bits)"
    elif hits == 0:
        # Spec §4.3: report the one-sided 95% Wilson bound and stop (no escalation). The GRADE is
        # still the iff: -log2 f_eval = +inf > bar, and the reported bound be_lo is the figure
        # that must clear the bar. At the pre-registered N_eval = 1e6 it always does (18.4954 bits; printed 18.50).
        be = None
        if be_lo > bar:
            status = "PASS"
            verdict = (f"PASS — 0 hits of {n}; bits-explained >= {be_lo:.2f} (one-sided 95% "
                       f"Wilson) clears the bar; NO CLAIM: adversarial re-audit required (spec §8); "
                       f"no escalation (spec §4.3)")
        else:
            status = PH_ZERO_HIT
            verdict = (f"{PH_ZERO_HIT} — 0 hits of {n}; one-sided 95% Wilson bound: "
                       f"bits-explained >= {be_lo:.2f} does not resolve the bar {bar:.2f}. NOT "
                       f"graded (spec §4.3: report the bound and stop, no escalation)")
    else:
        be = -math.log2(f_eval)
        status = "PASS" if be > bar else "FAIL"
        verdict = ("PASS — NO CLAIM: adversarial re-audit required (spec §8)"
                   if status == "PASS" else "FAIL")
    return dict(hits=hits, be=be, be_lo=be_lo, be_hi=be_hi, f_lo=f_lo,
                status=status, verdict=verdict)


def _ph_overall(statuses):
    """Aggregate the four per-test statuses into (verdict, held_word, held).

    held is True / False / None; None means UNDECIDED because a zero-hit test
    was stopped rather than graded. A PASS anywhere still takes precedence: it
    is what triggers the spec §8 re-audit and must never be masked."""
    zero = [t for t, s in statuses.items() if s == PH_ZERO_HIT]
    if any(s == "PASS" for s in statuses.values()):
        extra = (f" ({', '.join(zero)} stopped at 0 hits, not graded)"
                 if zero else "")
        return ("ATTENTION — at least one test passed its bar; NO CLAIM: "
                "adversarial circularity re-audit required before anything "
                "else (spec §8)" + extra, "NOT HELD", False)
    if zero:
        return (f"STOPPED — {', '.join(zero)} scored 0 hits in the evaluation "
                "stream; the Wilson bound is reported and grading stops there "
                "(spec §4.3). The 4/4 prediction is not graded.",
                "UNDECIDED (zero-hit stop)", None)
    return ("NULL — all 4 pre-registered tests FAIL their bars (the "
            "pre-registered predicted outcome)", "HELD", True)


def run_prereg_h1h3(n_eval, n_thr, workers, batches, seed,
                    json_path, ckpt_path):
    """Pre-registered H1/H3 K=4 test (see the section banner above; the
    frozen 2026-07-26 pre-registration document is authoritative)."""
    _guard_seed_stream_disjointness(batches, workers, seed)
    report = {}
    print("Pre-registered H1/H3 test (--prereg-h1h3), K=4")
    print(f"  frozen params: n_eval={n_eval} n_thr={n_thr} seed={seed} "
          f"workers={workers} batches={batches}")
    print("  seed streams: threshold=seed+20000+b, evaluation=seed+30000+b "
          "(disjoint from each other and from U2's +100/+10000)")
    _gs_setup_population()

    # Frozen accounting (spec §4.1/§4.2; menu breakdowns live in the spec —
    # T1 = 2.58+2.00+1.00+2.00, T2 same, T3 = 2.58+1.58+2.00+1.00+2.00,
    # T4 = 2.58+2.32+1.58+1.58; charge = log2(K=4) = 2.00).
    L = {"T1": 7.58, "T2": 7.58, "T3": 9.17, "T4": 8.06}
    SEL = 2.00
    T2_CUT = 693  # floor((211^2 - 827)/63), closed form from C5's multiset
    if not ((211 * 211 - 827) // 63 == T2_CUT):
        raise AssertionError('guard failed: (211 * 211 - 827) // 63 == T2_CUT')

    # ---- Phase T: threshold stream — completes BEFORE any KW evaluation ----
    t0 = time.time()
    tha, thp, thq, n_t, trials_t, _ = _ph_run_stream(
        "T", seed, 20000, n_thr, workers, batches, ckpt_path, "thr")
    med_a = _ph_median(tha, "le")
    med_p = _ph_median(thp, "ge")
    wall_t = time.time() - t0
    print(f"[T] threshold stream: n={n_t}, accept=1/{trials_t / n_t:.0f}, "
          f"wall={wall_t / 60:.1f} min")
    print(f"[T] FROZEN THRESHOLDS (KW held out): med*(A)={med_a} (T1: "
          f"A<=med*), med*(P)={med_p} (T3: P>=med*); T2 cut {T2_CUT} "
          f"(closed form); T4 universal (Q=2)")
    report["thresholds"] = dict(med_a=med_a, med_p=med_p, t2_cut=T2_CUT,
                                n_thr=n_t, derived_from="threshold stream "
                                "seed+20000+b only; KW held out")
    report["threshold_stream"] = dict(
        n=n_t, trials=trials_t, wall_s=round(wall_t, 1),
        hist_a={str(k): v for k, v in sorted(tha.items())},
        hist_p={str(k): v for k, v in sorted(thp.items())},
        hist_q={str(k): v for k, v in sorted(thq.items())})
    if json_path:  # persist the freeze point before KW is touched
        with open(json_path, "w") as f:
            json.dump(report, f, indent=1)

    # ---- Phase V: FIRST KW read (structurally after the threshold freeze) --
    kw_a, kw_p, kw_q, kw_par = _ph_stats(list(binary_hexagrams))
    # Evaluator-correctness pins (frozen constants, NOT thresholds).
    if not ((kw_a, kw_p, kw_q, kw_par) == (648, 5, 2, True)):
        raise AssertionError((kw_a, kw_p, kw_q, kw_par))
    kw_sat = {"T1": kw_a <= med_a, "T2": kw_a <= T2_CUT,
              "T3": kw_p >= med_p, "T4": kw_q == 2}
    print(f"[V] KW values: A=648 P=5 Q=2 (pinned); satisfaction: "
          + ", ".join(f"{t}={'YES' if s else 'NO'}"
                      for t, s in kw_sat.items()))
    report["kw"] = dict(A=kw_a, P=kw_p, Q=kw_q,
                        satisfies={t: bool(s) for t, s in kw_sat.items()})

    # ---- Phase E: evaluation stream ----
    t0 = time.time()
    eha, ehp, ehq, n_e, trials_e, _ = _ph_run_stream(
        "E", seed, 30000, n_eval, workers, batches, ckpt_path, "eval")
    wall_e = time.time() - t0
    print(f"[E] evaluation stream: n={n_e}, accept=1/{trials_e / n_e:.0f}, "
          f"wall={wall_e / 60:.1f} min")
    report["eval_stream"] = dict(
        n=n_e, trials=trials_e, wall_s=round(wall_e, 1),
        hist_a={str(k): v for k, v in sorted(eha.items())},
        hist_p={str(k): v for k, v in sorted(ehp.items())},
        hist_q={str(k): v for k, v in sorted(ehq.items())})

    # ---- Cross-check gate (spec §3.5) — validity precondition, not a test --
    p_le_648 = _ph_mass(eha, lambda v: v <= 648)
    gate_ok = abs(p_le_648 - 0.04789) <= 0.005
    print(f"[G] cross-check gate vs F4' dist_autocorr: sampled "
          f"mass(A<=648)={p_le_648:.5f} vs 0.04789 +- 0.005 -> "
          f"{'PASS' if gate_ok else 'FAIL'}")
    report["crosscheck_gate"] = dict(mass_a_le_648=p_le_648,
                                     expected=0.04789, tol=0.005,
                                     ok=bool(gate_ok))
    if not gate_ok:
        report["verdict"] = ("GATE FAIL — population/sampler mismatch vs "
                             "the F4' instrument; NO verdicts issued")
        if json_path:
            with open(json_path, "w") as f:
                json.dump(report, f, indent=1)
        print("[G] HARD STOP: no verdicts; investigate the population/"
              "sampler discrepancy (spec §3.5 / §8).")
        sys.exit(3)

    # ---- Phase L: per-test frequencies, ledger, verdicts ----
    freq = {"T1": _ph_mass(eha, lambda v: v <= med_a),
            "T2": _ph_mass(eha, lambda v: v <= T2_CUT),
            "T3": _ph_mass(ehp, lambda v: v >= med_p),
            "T4": _ph_mass(ehq, lambda v: v == 2)}
    names = {"T1": f"H1-median  A<={med_a}",
             "T2": f"H1-perm-sign  A<={T2_CUT}",
             "T3": f"H3-P  P>={med_p}",
             "T4": "H3-Q  Q=2 (universal)"}
    print(f"[L] per-test ledger (bar = L(C) + selection log2(4) = "
          f"L(C) + {SEL:.2f}; n_eval = {n_e}):")
    report["tests"] = {}
    statuses = {}
    for t in ("T1", "T2", "T3", "T4"):
        bar = L[t] + SEL
        g = _ph_grade(bool(kw_sat[t]), freq[t], n_e, bar)
        statuses[t] = g["status"]
        hits, be, be_lo, be_hi = g["hits"], g["be"], g["be_lo"], g["be_hi"]
        be_str = (f"{be:.3f}" if be is not None
                  else f">= {be_lo:.2f} (0 hits; one-sided 95% Wilson)")
        verdict = g["verdict"]
        print(f"    {t} {names[t]:28s} KW-sat={'Y' if kw_sat[t] else 'N'} "
              f"f={freq[t]:.5f} ({hits}/{n_e}) be={be_str} bits "
              f"[Wilson ~90pct two-sided (two one-sided 95%): {be_lo:.2f}..{be_hi:.2f}] "
              f"L={L[t]:.2f} bar={bar:.2f} -> {verdict}")
        report["tests"][t] = dict(
            name=names[t], kw_satisfies=bool(kw_sat[t]), f_eval=freq[t],
            hits=hits, n=n_e,
            bits_explained=(None if be is None else round(be, 3)),
            wilson_bits_lo=round(be_lo, 3),
            wilson_bits_hi=(None if g["f_lo"] == 0 else round(be_hi, 3)),
            L_bits=L[t], selection_bits=SEL, bar_bits=round(bar, 2),
            status=g["status"], verdict=verdict)
    zero_hit = [t for t, s in statuses.items() if s == PH_ZERO_HIT]
    print(f"PREREG_ZERO_HIT_STOP={','.join(zero_hit) if zero_hit else 'NONE'}")

    # ---- at-KW masses: C3-class, priced as DATA — explicitly NOT tests ----
    at_kw = dict(
        mass_a_le_648=_ph_mass(eha, lambda v: v <= 648),
        mass_a_lt_648=_ph_mass(eha, lambda v: v < 648),
        mass_p_ge_5=_ph_mass(ehp, lambda v: v >= 5),
        mass_q_eq_2=_ph_mass(ehq, lambda v: v == 2))
    print("[K] at-KW one-sided masses (C3-class, priced as data, NOT tests; "
          "thresholds here are KW's own values):")
    for k, v in at_kw.items():
        bits = -math.log2(v) if v > 0 else float("inf")
        print(f"    {k} = {v:.5f} ({bits:.2f} bits as data)")
    report["at_kw_c3_class_data"] = dict(
        note="descriptive DESCRIPTION_LENGTH-ledger quantities at KW's own "
             "values; C3-class (priced as data), never a test",
        **{k: round(v, 6) for k, v in at_kw.items()})

    # ---- final verdict vs the pre-registered prediction ----
    verdict, held_word, held = _ph_overall(statuses)
    print(f"[V] {verdict}")
    print(f"[V] pre-registered prediction was 4/4 FAIL -> {held_word}")
    report["verdict"] = verdict
    # None (JSON null) = undecided: a zero-hit test was stopped, not graded.
    report["prediction_4of4_fail_held"] = held
    report["preregistration"] = dict(
        n_eval=n_eval, n_thr=n_thr, seed=seed, K=4,
        selection_bits=SEL,
        thr_seed_stream="seed+20000+b",
        eval_seed_stream="seed+30000+b",
        spec="PREREG_H1_H3_TEST_2026_07_26 (frozen before implementation)")
    if json_path:
        with open(json_path, "w") as f:
            json.dump(report, f, indent=1)
        print(f"[W] report written to {json_path}")



def run_verify():
    """--verify: roae.py's self-check gate.

    WHY THIS EXISTS (added 2026-08-01). solve.py ships five self-verify gates
    (--registry-verify with 31 checks, --f4p-verify, --books-verify,
    --trigram-verify, --perm-verify), every one of them wired into tests.py.
    roae.py shipped 29 analysis sections and NONE — its only regression cover was
    three trivial helper tests. Every published figure this file computes rested
    on code with no gate under it. (29 is the repo's published count, agreed by
    four independent sites: main()'s `all_sections` dispatch list, main()'s own
    "This report runs 29 sections" banner, ROAE_PY_CLI.md §ANALYSIS SECTIONS, and
    README.md's Quick start. The first draft of this docstring said 37, matching
    none of them — corrected 2026-08-01 on same-day re-review.)

    The first check is the one that matters most: roae.py carries its OWN copy of
    the King Wen table. It agrees with solve.py's today — verified 2026-08-01 —
    but nothing enforced that. Had either drifted, every roae analysis would have
    silently diverged from every solve.py analysis and no test would have noticed.
    That is the unguarded-invariant class this project keeps finding; this closes
    it for this file.

    Ground truths only — no sampling, no RNG. Reads exactly one file: the
    solve.py sitting NEXT TO this one, resolved from __file__, so the gate gives
    the same verdict from any working directory. If that sibling is missing or
    unreadable the cross-file check FAILS (it does not skip) and the exit code is
    1. Nothing is written. Exit 0 = all pass.
    """
    import importlib.util as _ilu, sys as _sys, os as _os
    checks, failures = [], []

    def ck(name, ok, detail=""):
        checks.append((name, ok, detail))
        if not ok:
            failures.append(f"{name}: {detail}")

    # 1. CROSS-FILE TABLE IDENTITY — the load-bearing one.
    #
    # solve.py is resolved as roae.py's SIBLING, not CWD-relative. It was
    # CWD-relative until 2026-09-02, and MEASURED from `/` this gate printed
    # "[FAIL] KW table identical to solve.py's <- could not load solve.py:
    # ... '/solve.py'" and exited 1 with nothing actually wrong: a FALSE
    # NEGATIVE that made the gate unusable from any directory but one, and
    # unusable from CI that cds elsewhere.
    #
    # Fail-closed behaviour is DELIBERATELY preserved. If the sibling solve.py
    # is genuinely absent or unreadable, this still records a FAILURE and
    # run_verify() still exits 1 -- an unreadable input is an ERROR, never a
    # silent pass and never a vacuous zero. The change is WHERE it looks, not
    # WHETHER it fails when it cannot look.
    try:
        _here = _os.path.dirname(_os.path.abspath(__file__))
        _solve_path = _os.path.join(_here, "solve.py")
        _spec = _ilu.spec_from_file_location("_solve_for_verify", _solve_path)
        if _spec is None or _spec.loader is None:
            raise ImportError(f"no import spec for {_solve_path}")
        _sv = _ilu.module_from_spec(_spec)
        _argv, _sys.argv = _sys.argv, ["solve.py"]
        try:
            _spec.loader.exec_module(_sv)
        finally:
            _sys.argv = _argv
        ck("KW table identical to solve.py's",
           list(binary_hexagrams) == list(_sv.binary_hexagrams),
           "roae.py and solve.py disagree on the King Wen sequence")
    except Exception as e:                                    # pragma: no cover
        ck("KW table identical to solve.py's", False, f"could not load solve.py: {e}")

    # 2. the table is a permutation of the 64 hexagrams
    ck("binary_hexagrams is a permutation of 0..63",
       sorted(binary_hexagrams) == list(range(64)), "not a permutation")

    # 3. position index agrees with the table it indexes
    ck("binary_to_kw_position inverts binary_hexagrams",
       all(binary_to_kw_position(h) == i + 1 for i, h in enumerate(binary_hexagrams)),
       "position lookup and table disagree")

    # 4. rev6 is an involution
    ck("reverse_6bit is an involution on 0..63",
       all(reverse_6bit(reverse_6bit(h)) == h for h in range(64)), "not involutive")

    # 5. trigram split reconstructs the hexagram
    ck("(upper<<3)|lower reconstructs every hexagram",
       all((upper_trigram(h) << 3) | lower_trigram(h) == h for h in range(64)),
       "trigram split is not a bijection onto the hexagram")

    # 6. bit_diff is a metric-ish: symmetric, zero iff equal
    ck("bit_diff symmetric and zero iff equal",
       all(bit_diff(a, b) == bit_diff(b, a) and (bit_diff(a, b) == 0) == (a == b)
           for a in range(0, 64, 7) for b in range(64)), "bit_diff misbehaves")

    # 7. KW's transition multiset is SPECIFICATION.md C5 (63 transitions)
    from collections import Counter as _C
    _d = _C(bit_diff(binary_hexagrams[i], binary_hexagrams[i + 1]) for i in range(63))
    ck("KW difference wave == SPECIFICATION C5 {1:2,2:20,3:13,4:19,6:9}",
       dict(_d) == {1: 2, 2: 20, 3: 13, 4: 19, 6: 9}, f"got {dict(_d)}")

    # 8. C4 in its ORIENTED form (the conjunct dropped elsewhere in this repo, twice)
    ck("C4 oriented: s0 = 63 (Qian) and s1 = 0 (Kun)",
       binary_hexagrams[0] == 63 and binary_hexagrams[1] == 0,
       f"opens {binary_hexagrams[:2]}")

    # 9. display tables are complete
    ck("hexagram_names has 64 entries", len(hexagram_names) == 64, str(len(hexagram_names)))
    ck("unicode_hexagrams has 64 entries", len(unicode_hexagrams) == 64, str(len(unicode_hexagrams)))

    # 10. Mawangdui control array is a permutation
    ck("mawangdui_kw_indices is a permutation of 0..63",
       sorted(mawangdui_kw_indices) == list(range(64)), "not a permutation")

    print("=" * 66)
    print("roae.py --verify : ground-truth self-check")
    print("=" * 66)
    for name, ok, detail in checks:
        print(f"  [{'ok ' if ok else 'FAIL'}] {name}" + ("" if ok else f"  <- {detail}"))
    print("=" * 66)
    if failures:
        print(f"ROAE VERIFY: {len(failures)} FAILURE(S)")
        return 1
    print(f"ROAE VERIFY: ALL {len(checks)} CHECKS PASS")
    return 0


def main():
    parser = argparse.ArgumentParser(
        description="Received Order Analysis Engine (ROAE) of the King Wen sequence")

    # Section selection
    parser.add_argument("--table", action="store_true",
                        help="Print hexagram table with trigrams and names")
    parser.add_argument("--pairs", action="store_true",
                        help="Print reverse/inverse pair classification")
    parser.add_argument("--wave", action="store_true",
                        help="Print difference wave between consecutive hexagrams")
    parser.add_argument("--barchart", action="store_true",
                        help="Print ASCII bar chart of the difference wave")
    parser.add_argument("--trigrams", action="store_true",
                        help="Print trigram frequency, transition, and matrix analysis")
    parser.add_argument("--nuclear", action="store_true",
                        help="Print nuclear hexagram derivation chains")
    parser.add_argument("--lines", action="store_true",
                        help="Print line change positional analysis")
    parser.add_argument("--complements", action="store_true",
                        help="Print complement distance analysis")
    parser.add_argument("--palindromes", action="store_true",
                        help="Search for palindromes in the difference wave")
    parser.add_argument("--canons", action="store_true",
                        help="Compare Upper Canon (1-30) vs Lower Canon (31-64)")
    parser.add_argument("--hamming", action="store_true",
                        help="Print 64x64 Hamming distance matrix")
    parser.add_argument("--autocorrelation", action="store_true",
                        help="Compute autocorrelation of the difference wave")
    parser.add_argument("--entropy", action="store_true",
                        help="Shannon entropy analysis vs random permutations")
    parser.add_argument("--path", action="store_true",
                        help="Graph theory path analysis vs greedy and random")
    parser.add_argument("--stats", action="store_true",
                        help="Run Monte Carlo statistical comparison")
    parser.add_argument("--fft", action="store_true",
                        help="Spectral analysis (DFT) of the difference wave")
    parser.add_argument("--markov", action="store_true",
                        help="Markov chain analysis of difference transitions")
    parser.add_argument("--graycode", action="store_true",
                        help="Compare King Wen against Gray code ordering")
    parser.add_argument("--symmetry", action="store_true",
                        help="XOR group algebra analysis of pair structure")
    parser.add_argument("--sequences", action="store_true",
                        help="Compare King Wen vs Fu Xi vs Mawangdui orderings")
    parser.add_argument("--constraints", action="store_true",
                        help="Constraint satisfaction analysis")
    parser.add_argument("--windowed-entropy", action="store_true",
                        help="Sliding window entropy across the wave")
    parser.add_argument("--mutual-info", action="store_true",
                        help="Mutual information between upper/lower trigram changes")
    parser.add_argument("--bootstrap", action="store_true",
                        help="Bootstrap confidence intervals for Monte Carlo")
    parser.add_argument("--yinyang", action="store_true",
                        help="Yin-yang balance wave through the sequence")
    parser.add_argument("--parity", action="store_true",
                        help="Odd-vs-even transition parity (McKenna 25/75), linear + circular")
    parser.add_argument("--neighborhoods", action="store_true",
                        help="Hamming distance-1 neighborhoods for each hexagram")
    parser.add_argument("--recurrence", action="store_true",
                        help="Recurrence plot of the difference wave")
    parser.add_argument("--codons", action="store_true",
                        help="DNA codon mapping comparison")
    parser.add_argument("--verify", action="store_true",
                        help="Ground-truth self-check (table identity vs solve.py, permutation/involution/trigram invariants, KW C5 multiset, oriented C4). No sampling. Exit 0 = all pass.")
    parser.add_argument("--all", action="store_true",
                        help="Run all analysis sections (default if no flags given)")
    parser.add_argument("--quick", action="store_true",
                        help="Run core sections only (table, pairs, wave, barchart, "
                             "trigrams, canons, graycode, stats)")

    # Interactive / special modes
    parser.add_argument("--grammar-search", action="store_true",
                        help="U2: circularity-safe, MDL-charged search over a "
                             "code-frozen (self-attested, not escrowed) grammar of KW-independent "
                             "structural predicates (depth <= 2) for candidate "
                             "constraints beyond C1-C5 (see the section banner "
                             "in the source for the full design)")
    parser.add_argument("--gs-samples", type=_g5b_pos_int, default=1000000,   # FV2-P D899, Codex F12-012#7
                        help="grammar search: rarity sample size (default 1000000)")
    parser.add_argument("--gs-probe", type=_g5b_pos_int, default=256,   # FV2-P D899, Codex F12-012#7
                        help="grammar search: probe-set size for signature dedup "
                             "(default 256; disjoint from the rarity sample)")
    parser.add_argument("--gs-workers", type=int, default=0,
                        help="grammar search: worker processes (default: all cores)")
    parser.add_argument("--gs-batches", type=_g5b_pos_int, default=100,   # FV2-P D899, Codex F12-012#7
                        help="grammar search: checkpointable rarity batches (default 100)")
    parser.add_argument("--gs-json", type=str, default="u2_report.json",
                        help="grammar search: JSON report path")
    parser.add_argument("--gs-checkpoint", type=str, default="u2_checkpoint.jsonl",
                        help="grammar search: rarity checkpoint path (JSONL; "
                             "completed batches skipped on re-run. Every row carries "
                             "seed/ncand/cands/batches/nsamp/want and is REFUSED — reported "
                             "as IGNORED — if any of them differs from this run, so a changed "
                             "--seed/--gs-samples/--gs-batches restarts instead of resuming)")
    parser.add_argument("--prereg-h1h3", action="store_true",
                        help="pre-registered H1/H3 K=4 test against the "
                             "C1^C2^C4^C5 reference population (frozen "
                             "2026-07-26 spec; reuses --gs-samples as N_eval, "
                             "--gs-workers, --gs-batches, --gs-json, "
                             "--gs-checkpoint, --seed)")
    parser.add_argument("--ph-thr-samples", type=_g5b_pos_int, default=100000,   # FV2-P D899, Codex F12-012#7
                        help="prereg-h1h3: threshold-derivation stream sample "
                             "size (default 100000; KW held out)")
    parser.add_argument("--self-test", action="store_true",
                        help="Run mathematical invariant checks")
    parser.add_argument("--lookup", type=str, default=None,
                        help="Look up a hexagram by King Wen number (1-64) or by its "
                             "trigram-derived label, e.g. \"Water over Thunder\" (traditional "
                             "and translated titles such as Qian/乾 are NOT accepted)")
    parser.add_argument("--compare", nargs=2, type=str, default=None,
                        help="Compare two hexagrams (each by number or trigram-derived "
                             "label, on the same terms as --lookup)")
    parser.add_argument("--cast", action="store_true",
                        help="Simulate an I Ching reading (three-coin method)")
    parser.add_argument("--explain", type=str, default=None,
                        help="Walk through transition N step by step (1-63)")

    # Modifiers
    parser.add_argument("--wrap", action="store_true",
                        help="Include 64->1 wrap-around transition in wave")
    parser.add_argument("--order", type=_g5b_pos_int, default=1,   # 0 and negatives acted as 1; now exit 2
                        help="Compute Nth order of difference (default: 1)")
    parser.add_argument("--trials", type=_g5b_pos_int, default=100000, action=_TrialsGiven,   # G5b F12-012#7: >= 1, exit 2 otherwise; Q-1163 r2: the action records that it was given
                        help="Number of Monte Carlo trials (default: 100000)")
    parser.add_argument("--seed", type=int, default=None,
                        help="Random seed for reproducible results (each analysis "
                             "section re-seeds independently, so results are identical "
                             "regardless of which sections run). Omit for random results.")
    parser.add_argument("--color", action="store_true",
                        help="Enable ANSI color output")

    # Export formats
    parser.add_argument("--json", action="store_true",
                        help="Export hexagram data (writes hexagrams.json)")
    parser.add_argument("--csv", action="store_true",
                        help="Export hexagram data (writes hexagrams.csv)")
    parser.add_argument("--dot", action="store_true",
                        help="Export Graphviz graph (writes wave.dot, + .png/.svg if Graphviz installed)")
    parser.add_argument("--svg", action="store_true",
                        help="Export hexagram line diagrams (writes hexagrams.svg)")
    parser.add_argument("--html", action="store_true",
                        help="Export HTML report (writes report.html)")
    parser.add_argument("--markdown", action="store_true",
                        help="Export Markdown report (writes report.md)")
    parser.add_argument("--midi", action="store_true",
                        help="Export difference wave (writes wave.mid)")

    # Help
    parser.add_argument("--help-sections", action="store_true",
                        help="List all available analysis sections with descriptions")

    args = parser.parse_args()
    _trials_explicit = getattr(args, "_trials_given", False)   # Q-1163 (CX-37G-T, r2): set by _TrialsGiven, so any form argparse accepts (--trial N too) counts as given
    # Set the global seed BEFORE the early-dispatch ladder below, not after it.
    #
    # This assignment used to sit further down, past every `return`-ing mode.
    # `--cast` is one of those modes, and print_casting() opens with _reseed(9),
    # which is a NO-OP while _global_seed is still None -- so `roae.py --cast
    # --seed 42` drew from the unseeded global RNG and produced a different
    # reading every run. MEASURED 2026-09-02 before this change: three
    # invocations of `--cast --seed 42`, three distinct output sha256s. The
    # controls were already reproducible (`--seed 42` alone, `--entropy --seed
    # 42`), which is precisely why the defect survived -- it lived in dispatch
    # ORDER, not in the seeding mechanism.
    #
    # Hoisting is behaviour-neutral for every other early mode: _reseed() is
    # called only from the print_* section functions, and none of --verify,
    # --help-sections, --self-test, --grammar-search, --prereg-h1h3, --lookup,
    # --compare or --explain reaches one. --grammar-search and --prereg-h1h3
    # take their seed as an explicit argument and are unaffected either way.
    #
    # Gated by tests.py CAST_SEED_DETERMINISTIC=1 (matched with an exact-line
    # assertion). That gate was red against the pre-hoist file.
    global _global_seed
    if args.seed is not None:
        _global_seed = args.seed

    # Special modes that bypass normal output
    if args.verify:
        import sys as _s
        _s.exit(run_verify())
    if args.help_sections:
        print_help_sections()
        return
    if args.self_test:
        # exit non-zero when checks fail, so `roae.py --self-test` can gate CI
        return 1 if print_self_test() else 0
    if args.grammar_search:
        _refuse_report_over_checkpoint(args.gs_json, args.gs_checkpoint, "--grammar-search")
        run_grammar_search(
            nsamp=args.gs_samples, nprobe=args.gs_probe,
            workers=args.gs_workers or (os.cpu_count() or 1),
            batches=args.gs_batches,
            seed=args.seed if args.seed is not None else 20260726,
            json_path=args.gs_json, ckpt_path=args.gs_checkpoint)
        return
    if args.prereg_h1h3:
        # Never clobber U2 artifacts: substitute prereg-specific paths when
        # the shared flags still hold their U2 defaults.
        ph_json = ("prereg_h1h3_report.json"
                   if args.gs_json == "u2_report.json" else args.gs_json)
        ph_ckpt = ("prereg_h1h3_ckpt.jsonl"
                   if args.gs_checkpoint == "u2_checkpoint.jsonl"
                   else args.gs_checkpoint)
        _refuse_report_over_checkpoint(ph_json, ph_ckpt, "--prereg-h1h3")
        run_prereg_h1h3(
            n_eval=args.gs_samples, n_thr=args.ph_thr_samples,
            workers=args.gs_workers or (os.cpu_count() or 1),
            batches=args.gs_batches,
            seed=args.seed if args.seed is not None else 20260726,
            json_path=ph_json, ckpt_path=ph_ckpt)
        return
    if args.lookup is not None:   # an empty --lookup fell through to the full report
        print_header()
        print_lookup(args.lookup)
        return
    if args.compare:
        print_header()
        print_compare(args.compare[0], args.compare[1])
        return
    if args.cast:
        print_header()
        print_casting()
        return
    if args.explain is not None:   # an empty --explain fell through to the full report
        print_header()
        print_explain(args.explain)
        return
    if args.json:
        export_json()
        return
    if args.csv:
        export_csv()
        return
    if args.dot:
        print_graphviz()
        return
    if args.svg:
        export_svg()
        return
    # FV2-P D889: the exporters ran 10,000 trials whatever --trials said; an explicit --trials now
    # reaches them, and without one they keep their 10,000 (the shipped example/ is unchanged).
    _ex_trials = args.trials if _trials_explicit else 10000   # Q-1163 (CX-37G-T): read from _TrialsGiven's mark, not argv, so --trial N reaches the exporters
    if args.html:
        export_html(trials=_ex_trials)
        return
    if args.markdown:
        export_markdown(trials=_ex_trials)
        return
    if args.midi:
        export_midi()
        return

    all_sections = [args.table, args.pairs, args.wave, args.barchart, args.trigrams,
                    args.nuclear, args.lines, args.complements, args.palindromes,
                    args.canons, args.hamming, args.autocorrelation, args.entropy,
                    args.path, args.stats, args.fft, args.markov, args.graycode,
                    args.symmetry, args.sequences, args.constraints,
                    args.windowed_entropy, args.mutual_info, args.bootstrap,
                    args.yinyang, args.parity, args.neighborhoods, args.recurrence, args.codons]
    run_all = args.all or (not args.quick and not any(all_sections))
    run_quick = args.quick

    print_header()
    use_color = args.color
    # Quick mode runs: table, pairs, wave, barchart, trigrams, canons, graycode, stats
    q = run_quick
    if run_all or q or args.table:           print_table(use_color=use_color)
    if run_all or q or args.pairs:           print_pairs(use_color=use_color)
    if run_all or q or args.wave:            print_wave(order=args.order, wrap=args.wrap)
    if run_all or q or args.barchart:        print_barchart()
    if run_all or q or args.trigrams:        print_trigrams()
    if run_all or args.nuclear:              print_nuclear()
    if run_all or args.lines:                print_line_changes()
    if run_all or args.complements:          print_complements()
    if run_all or args.palindromes:          print_palindromes()
    if run_all or q or args.canons:          print_canons()
    if run_all or args.hamming:              print_hamming()
    if run_all or args.autocorrelation:      print_autocorrelation()
    if run_all or args.fft:                  print_fft()
    if run_all or args.markov:               print_markov()
    if run_all or q or args.graycode:        print_graycode()
    if run_all or args.symmetry:             print_symmetry()
    if run_all or args.sequences:            print_sequences()
    if run_all or args.constraints:          print_constraints()
    if run_all or args.windowed_entropy:     print_windowed_entropy()
    if run_all or args.mutual_info:          print_mutual_info()
    if run_all or args.yinyang:              print_yinyang()
    if run_all or args.parity:               print_parity()
    if run_all or args.neighborhoods:        print_neighborhoods()
    if run_all or args.recurrence:           print_recurrence()
    if run_all or args.codons:               print_codons()
    if run_all or args.entropy:              print_entropy()
    if run_all or args.path:                 print_path()
    if run_all or args.bootstrap:            print_bootstrap(trials=args.trials)
    if run_all or q or args.stats:           print_stats(trials=args.trials)

    if run_all:
        print("\n---")
        print("Note on multiple comparisons")
        print("This report runs 29 sections: 28 analyses — most with null-model")
        print("comparisons, but several descriptive-only, and CRITIQUE.md names which are")
        print("which (the trigram transition matrices, windowed entropy and the Gray-code")
        print("comparison among them) — plus --parity, which is theorem-backed:")
        print("deductive, so it carries no p-value and sits outside this accounting.")
        print("The Bonferroni arithmetic below is over the frozen ledger of 28 exploratory")
        print("observables, which is a count of sections, not of surviving null tests.")
        print("When testing many properties, some will appear 'unusual' by chance alone.")
        print("A result at the 5% level (p<0.05) is expected ~1.4 times out of 28 tests")
        print("even for a purely random sequence.")
        print("A Bonferroni-corrected significance threshold for 28 tests is")
        print("p < 0.05/28 = 0.0018. Only findings below this threshold can be considered")
        print("significant after correction. The pair structure (p < 0.0001) survives.")
        print("The no-5 property (~1 in 550, p ~ 0.0018) is marginal. The entropy")
        print("percentile (p ~ 0.13) does not survive. Weaker findings should be")
        print("interpreted with this caveat in mind.")
        print("---")


def _gs_phase_c_merge(best, key, idx):
    """Phase C's reduction step (Q-646): keep, per (kw, sig) key, the candidate with the least
    (L, index). L alone ties structurally, so the index breaks the tie and the representative is a
    property of the candidate set, not of worker arrival order. A helper so tests.py exercises
    THIS reduction rather than a copy of it (G5a; Codex F04-014#2)."""
    if key not in best:
        best[key] = idx
        return
    cur = best[key]
    if (_gs_cand_L(_GS["cands"][idx]), idx) < (_gs_cand_L(_GS["cands"][cur]), cur):
        best[key] = idx


def _gs_ck_row_mismatch(rec, ident, jobs_by_batch):
    """The identity fields on which checkpoint row `rec` disagrees with this run (`ident`, plus
    the row's `want` against its batch's). Empty means the row is reusable. A helper so tests.py
    checks the comparison itself, not the presence of its spelling (G5a; Codex F04-015#5)."""
    bad = [k for k, v in ident.items() if rec.get(k) != v]
    want_b = dict(jobs_by_batch).get(rec.get("batch")) if type(rec.get("batch")) is int else None   # Q-1163 (Codex F1): [] / {} raised TypeError
    if want_b is not None and rec.get("want") != want_b:
        bad.append("want")
    return bad


# ===========================================================================
# Push group G5b (2026-10-22; Codex gpt-6-astra final review). Appended at the END of the file so
# that no line cited elsewhere moves.
# ===========================================================================
def _g5b_exit2(msg):
    """An argument refusal: the message on stderr and exit 2, as ROAE_PY_CLI.md documents (Codex
    F04-014#6: SystemExit(<str>) exits 1)."""
    print(msg, file=sys.stderr)
    raise SystemExit(2)


def _g5b_pos_int(v):
    import argparse
    try:
        n = int(v)
    except ValueError:
        raise argparse.ArgumentTypeError("must be an integer >= 1, got %r" % v)
    if n < 1:
        raise argparse.ArgumentTypeError("must be >= 1, got %d" % n)   # Codex F12-012#7: 0 crashed, < 0 concluded from nothing
    return n


def _refuse_report_over_checkpoint(json_path, ckpt_path, mode):
    """--gs-json naming the checkpoint file would overwrite the resumable rows with the report
    (FV2-P D897, Codex F04-014#2): refused, exit 2."""
    if not (json_path and ckpt_path):
        return
    same = os.path.realpath(json_path) == os.path.realpath(ckpt_path)
    if not same and os.path.exists(json_path) and os.path.exists(ckpt_path):
        same = os.path.samefile(json_path, ckpt_path)
    if same:
        print(f"ERROR: {mode}: the report path {json_path!r} is the checkpoint file {ckpt_path!r}; "
              f"writing the report would destroy the resumable rows", file=sys.stderr)
        sys.exit(2)


def _ck_open_append(path):
    """Open a JSONL checkpoint for append, first terminating a torn (unterminated) final row, so the
    next row is not glued onto it and lost with it at the next reload (FV2-P D895, Codex F04-014#3)."""
    try:
        with open(path, "rb") as fh:
            fh.seek(0, os.SEEK_END)
            if fh.tell():
                fh.seek(-1, os.SEEK_END)
                torn = fh.read(1) != b"\n"
            else:
                torn = False
    except FileNotFoundError:
        torn = False
    ck = open(path, "a")
    if torn:
        ck.write("\n")
        ck.flush()
    return ck


def _ph_ck_row(line, label):
    """One H1/H3 checkpoint row, or None for a blank or torn (unparsable) row -- the typical state
    after an interrupted append. Until G5b one torn tail made the whole checkpoint unreadable and
    the completed batches before it unrecoverable (Codex F04-014#5)."""
    line = line.strip()
    if not line:
        return None
    try:
        rec = json.loads(line)
    except ValueError:
        print(f"[{label}] checkpoint: skipped an unparsable (torn) row; its batch is re-run")
        return None
    return rec if isinstance(rec, dict) else None


def _ph_ck_ok(rec, phase_tag, seed, seed_off, jobs, label):
    """An H1/H3 checkpoint row is reused only when it belongs to THIS run: phase, seed, seed offset,
    the batch partition (batch count and the batch's own sample count), a batch this run has, and
    histograms that hold exactly its n samples. Until G5b only phase and seed were compared, so a
    different --gs-batches reused another partition's samples under the same total (Codex F12-012#2,
    F04-014#1). A row from an older run that lacks these fields cannot show it belongs and is
    re-run rather than trusted."""
    if rec.get("phase") != phase_tag or rec.get("seed") != seed:
        return False
    want = dict((j[0], j[3]) for j in jobs).get(rec.get("batch"))
    ok = (want is not None and rec.get("seed_off") == seed_off and rec.get("batches") == len(jobs)
          and rec.get("want") == want and rec.get("n") == want
          and all(isinstance(rec.get(k), dict) and sum(rec[k].values()) == want
                  and all(type(v) is int and v >= 0 for v in rec[k].values())   # FV2-P D900, Codex F04-014#1
                  for k in ("hist_a", "hist_p", "hist_q")))
    if not ok:
        print(f"[{label}] checkpoint: IGNORED batch {rec.get('batch')!r} -- its partition or shape is "
              f"not this run's (batches={len(jobs)}, want={want}); it is re-run")
    return ok

def _mp_fork_ctx():
    """The `fork` multiprocessing context: the --gs / --ph workers inherit _GS state by fork."""
    import multiprocessing
    return multiprocessing.get_context("fork")


def _gs_ck_json_obj(line):
    """One --grammar-search checkpoint row as a JSON object, or ValueError naming why it is ignored (FV2-P D894)."""
    try:
        rec = json.loads(line)
    except ValueError:
        raise ValueError("unparsable row")
    if not isinstance(rec, dict):
        raise ValueError("not an object")
    return rec


class _TrialsGiven(argparse.Action):
    """--trials: store the value and mark the namespace, so main() can tell an explicit --trials from the default.

    Q-1163 round 2 (CX-37G-T; Codex, gpt-6-astra, found that round 1's `default=None` sentinel failed the CLI
    declaration-metadata gate): the declared default stays the documented 100000, and the "given" mark is a
    separate attribute. argparse calls this for every spelling it accepts (--trials N, --trials=N, --trial N)."""

    def __call__(self, parser, namespace, values, option_string=None):
        setattr(namespace, self.dest, values)
        setattr(namespace, "_trials_given", True)


if __name__ == "__main__":
    # main() returns None on every path except --self-test, and sys.exit(None) is exit 0, so this
    # changes no existing exit status. It exists so --self-test's failure count can reach the shell:
    # before this, main() was called bare and a failing self-test still exited 0.
    sys.exit(main())
