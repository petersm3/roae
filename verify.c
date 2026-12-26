/* https://github.com/petersm3/roae
 * Developed with AI assistance (Claude, Anthropic)
 *
 * verify.c — independent per-layer mass verifier for the f1c5 run (TR-11 §10vi, gate (c)).
 *
 * WHAT THIS IS. A second opinion on the symmetry-quotient DP, computed a different way and
 * sharing NO code with solve.c. solve.c reports, for each layer k, a per-layer *plain*
 * (orbit-expanded) mass in its run.out:
 *
 *     [f1c5] layer k= 3/31: canonical_masks=378 ... mass=158364 ...
 *
 * That number is produced by the orbit-quotient DP and then expanded through orbit weights.
 * This program recomputes the same quantity with a PLAIN, NON-QUOTIENT layered DP — no
 * canonicalization, no orbit weights, no stabilizer bookkeeping — and compares. Agreement
 * therefore exercises exactly the machinery TR-11 §2 flags as delicate (the mask action is
 * NOT free, so prefix stabilizers exist and must be weighted correctly), and it does so on
 * the TRUE full-31 instance rather than a reduced rung.
 *
 * WHY THIS FORM. At the time this verifier was written (2026-07-21), solve.c's on-disk layer
 * format was not published in any public document, so verifying the binary layer FILES would
 * have required consulting solve.c — reintroducing precisely the shared-misreading failure
 * class that verify.py's F-3 finding proved is real. (Since then the formats HAVE been
 * published — documentation/F1C5_LAYER_FORMAT.md — so a spec-driven independent layer reader
 * is now possible; per the verifier discipline it belongs in this file.) The per-layer
 * masses in run.out, by contrast, are plain numbers whose MEANING is published (TR-11 §3's
 * gate identity), so they can be checked independently with no format dependency at all.
 *
 * SCOPE — what agreement does and does not establish.
 *   DOES: the quotient DP's orbit expansion and stabilizer weighting reproduce the plain
 *         mass exactly, at full-31, for every layer this program reaches.
 *   DOES NOT: verify layers beyond its memory reach (the plain state space grows ~16x per
 *         layer, so it exhausts long before k=31), and therefore does NOT constitute the
 *         independent full-scale recomputation §10(vi) asks for; that is --ie-count (Route B, below), which closed §10(vi)'s instrument half on 2026-07-25 (TR-11).
 *
 * INDEPENDENCE — OF ALGORITHM, NOT OF INPUT. Everything is rebuilt from the published
 * definitions — SPECIFICATION.md's C1-C5, partner() = rev unless palindromic else comp, and
 * TR-11 §5's first-completion DFS for the budget B0. No solve.c header, no shared traversal,
 * no copied table of RESULTS. The KING WEN INPUT is deliberately shared: KW[64] below is the
 * same 64-entry literal solve.c and verify.py carry — it is the object of study, and every
 * instrument reads it, so it is an acknowledged DATA-level closure, not an independence
 * (Codex V2-12 #1, 2026-09-02: a line-position permutation applied to all 64 entries changes
 * 48 of them and still satisfies partner-pairing, C4, the C5 histogram and C3 = 776 — every
 * shared-input verifier would agree on a wrong convention; the datum is anchored EXTERNALLY,
 * by a re-derivation from source texts, not by anything in this file). What this file does
 * with that input is derived, not trusted: the KW pair table and B0 are DERIVED here, C3's
 * ceiling is recomputed and asserted, and B0 is cross-checked against the value solve.c
 * records in its manifest (a disagreement is itself a finding).
 *
 * BUILD:  cc -O2 -o verify verify.c -lz -lpthread -lm
 *         (zlib: the v2 layer codec is per-block zlib; pthreads: the --ie-* modes;
 *          libm: sqrtl in the Knuth prober's kn_ci — WITHOUT -lm THE LINK FAILS on the
 *          stock toolchain, "undefined reference to `sqrtl'". This header omitted -lm
 *          until 2026-09-03 (Codex V2-F59 #8) while the compile gate silently supplied it.)
 * USAGE:  ./verify <run.out> [max_layer]      (default max_layer = 6)
 *         Increase max_layer while memory allows; the program reports what it reached and
 *         stops cleanly rather than being killed.
 *         ./verify --check-layers DIR [max_k] [run.out]   spec-driven layer-file reader
 *         (all layers, entry-streaming; with run.out also compares the independently
 *          re-derived orbit-weighted mass per layer); --check-layers-selftest.
 *         ./verify --scan-layers DIR [max_k] [run.out]   the SAME checks + masses via
 *          the multi-observable parallel scan driver (N O_DIRECT read lanes, riders:
 *          T7/BL-7 orbit census + T6-slot stub; env LC_SCAN_LANES/CHUNK_KB/ODIRECT/
 *          T6STUB). Identity contract: minus "[scan] " lines, stdout and rc are
 *          byte-identical to --check-layers; --scan-selftest proves it on fixtures.
 *         ./verify --check-g-ladder FDIR GDIR [max_k]   g-ladder verifier (structural +
 *          the f·g cut identity at every layer), against GT_LADDER_FORMAT.md.
 *         ./verify --check-t-ladder FDIR TDIR [max_k]   t-ladder verifier (f-geometry
 *          mirror + the f·t node identity at every layer); --check-gt-selftest.
 *         ./verify --ie-count [opts]   Route B: the INDEPENDENT inclusion–exclusion
 *          transfer-walk recount of |C1∩C2∩C4∩C5| (TR-11 §10vi) — see the ROUTE B
 *          section header below for the algorithm, options and validation ladder.
 *          --ie-no-budget = the C1∩C2∩C4 (F4) variant; --ie-pin/--ie-pin-c6c7 =
 *          the pinned-step (T3) variant for |C1∩C2∩C4∩C5∩C6∩C7|.
 *         ./verify --ie-probe NSAMP [--ie-threads N]   full-31 throughput probe.
 *         ./verify --dp-count [opts]   Route D: the SECOND instrument for the
 *          pinned (C6/C7) exact count — a direct layered exact-cover mask DP
 *          (NO inclusion–exclusion; different algorithm class from --ie-count).
 *          See the ROUTE D section header below.
 *         ./verify --c67-join FDIR GDIR (--join-pin SLOT:PAIR ... | --join-c6c7)
 *          [--join-expect D]   the THIRD instrument for the slot-pinned (C6/C7)
 *          count: joins the stored f layer S-1 to the stored g layer S+w-1 across
 *          the w pinned steps, orbit-expanding canonical states. See the
 *          PINNED-WINDOW JOIN section header below.
 *         ./verify --knuth-anchors   clean-room Knuth prober validation gate:
 *          exact KW-prefix subtree anchors (443/4, 62,256/2,232,
 *          9,422,793/16,504, 8 with C6/C7) + a fixed-seed probe-vs-exact
 *          machinery check. Run before any probe run.
 *         ./verify --knuth-probe N [--knuth-seed S] [--knuth-threads T]
 *          [--knuth-no-c67] [--knuth-free F]   the #194 CLEAN-ROOM Knuth
 *          random-probe estimator of |C1..C7| (default; own C3 predicate and
 *          own C6/C7 pin logic) or |C1..C5| (--knuth-no-c67). See the
 *          CLEAN-ROOM KNUTH PROBER section header below.
 */

#define _GNU_SOURCE    /* O_DIRECT for the --scan-layers parallel read lanes */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
#include <zlib.h>
#include <pthread.h>   /* --ie-count / --ie-probe worker threads (Route B); --scan-layers lanes */
#include <time.h>
#include <unistd.h>
#include <fcntl.h>     /* --scan-layers: open(O_DIRECT), pread */
#include <errno.h>
#include <math.h>      /* --knuth-probe: sqrtl/fabsl for the Wald CI */
#include <stdatomic.h> /* --knuth-probe: racy-free progress counters */

/* ---------- published constraint definitions, rebuilt from scratch ---------- */

static int popcount6(int n) { int c = 0; while (n) { c += n & 1; n >>= 1; } return c; }
static int hamming(int a, int b) { return popcount6(a ^ b); }

static int rev6(int n) {                       /* bit reversal of a 6-bit value */
    int r = 0;
    for (int i = 0; i < 6; i++) if ((n >> i) & 1) r |= 1 << (5 - i);
    return r;
}
static int comp6(int n) { return n ^ 63; }     /* complement */
static int partner(int h) { int r = rev6(h); return (r != h) ? r : comp6(h); }

/* The published King Wen sequence (the object of study; 6-bit hexagram values in KW order).
 * Needed because TR-11 §5 states plainly that "the pair ORDER is part of the instance
 * definition" — enumerating pairs by hexagram value instead builds a DIFFERENT instance and
 * yields the wrong B0. (Learned the hard way: value-order gave B0=(7,6,10,8,0) against the
 * published (2,8,13,7,1).)                                                                   */
static const int KW[64] = {
    63, 0,17,34,23,58, 2,16,55,59, 7,56,61,47, 4, 8,25,38, 3,48,41,37,32, 1,
    57,39,33,30,18,45,28,14,60,15,40, 5,53,43,20,10,35,49,31,62,24, 6,26,22,
    29,46, 9,36,52,11,13,44,54,27,50,19,51,12,21,42
};

/* The 32 canonical pairs IN KING WEN ORDER: pair i = (KW[2i], KW[2i+1]).
 * partner() is re-derived independently and used to CHECK each pair (a disagreement would
 * mean the published sequence violates C1 — itself a finding), not to build the ordering.  */
static int PA[32], PB[32], NPAIR = 0;
static int build_pairs(void) {
    if (NPAIR == 32) return 1;                 /* idempotent: both modes call it */
    for (int i = 0; i < 32; i++) {
        int a = KW[2 * i], b = KW[2 * i + 1];
        if (partner(a) != b || partner(b) != a) {
            fprintf(stderr, "*** C1 VIOLATION at KW pair %d: (%d,%d) partner=%d\n",
                    i, a, b, partner(a));
            return 0;
        }
        PA[i] = a; PB[i] = b; NPAIR++;
    }
    return 1;
}

/* ---------- C3, re-derived HERE from this file's own KW table --------------
 *
 * SPECIFICATION.md C3: sum over all v in 0..63 of |pos(v) - pos(v ^ 63)|, where
 * ^63 is the 6-bit complement. Every complement pair contributes its positional
 * distance twice, once from each end. King Wen's value is the ceiling.
 *
 * DERIVED, NOT COPIED. The ceiling is computed from the KW table above rather
 * than written as the literal 776, and then ASSERTED against 776 -- the same
 * shape verify.py uses. A corrupted table must fail loudly rather than silently
 * redefine the constraint. Note the identity C3 = 16 + 8*G is deliberately NOT
 * used: it is an algebraic result this file exists to check independently, so
 * importing it here would close the loop it is supposed to open.
 *
 * WHY THIS ARRIVED LATE (2026-09-02, Codex V2-F20 #1 / V2-F58 #1). Neither
 * --check-artifact nor the repr oracle computed C3 at all. Both certified a
 * record whose complement distance is 1080 against this 776 ceiling. The
 * enumerator enforces C3 in-walk, and inheriting an enumerator-enforced
 * invariant is precisely what an independent verifier may not do. */

static int vc_comp_dist(const int *seq) {
    int pos[64];
    for (int i = 0; i < 64; i++) pos[seq[i]] = i;
    int total = 0;
    for (int v = 0; v < 64; v++) {
        int d = pos[v] - pos[v ^ 63];
        total += (d < 0) ? -d : d;
    }
    return total;
}

/* Lazily derived and asserted. Lazy rather than folded into vc_build_budget()
 * so that any future caller of vc_repr_of_key() gets a built ceiling; a zero
 * ceiling would silently reject every key, which is the failure direction that
 * looks like success. */
static int vc_c3_ceiling(void) {
    static int c3max = 0;
    if (c3max == 0) {
        c3max = vc_comp_dist(KW);
        if (c3max != 776) {
            fprintf(stderr, "*** verify.c: KW complement distance is %d, expected 776 "
                            "(C3) -- KW table corrupt\n", c3max);
            exit(2);
        }
    }
    return c3max;
}

/* The 64-value hexagram sequence a record encodes, from its key and orientation
 * bits. Slot s contributes its pair in stored order. */
static void vc_seq_of(const int *key, const int *orient, int *seq) {
    for (int slot = 0; slot < 32; slot++) {
        int P = key[slot], a = PA[P], b = PB[P];
        seq[2 * slot]     = orient[slot] ? b : a;
        seq[2 * slot + 1] = orient[slot] ? a : b;
    }
}

/* C5 boundary classes; distance 5 is forbidden by C2, distance 0 cannot occur. */
static const int CLS[5] = {1, 2, 3, 4, 6};
static int cls_ix(int d) { for (int i = 0; i < 5; i++) if (CLS[i] == d) return i; return -1; }

/* ---------- independent repr(k) oracle (--check-repr) ----------------------
 *
 * WHY IT EXISTS. AVAILABILITY FIRST (2026-09-03, Codex V2-L21 #3 / V2-F59 #7;
 * re-measured 2026-10-02): `--kc-repr-normalize` and the SOLVE_REPR_FC prunes are
 * NOT in main's solve.c (zero occurrences) and are on NO branch; they are public
 * only on the tag v4-repr-fc-legc-20260813 (5f473242). The orb_* functions they
 * wrap are on that tag and on archive/orbit-port-188-candidate-20260824
 * (fb19a66b), the retired candidate BRANCH_REGISTRY records as not mergeable
 * as-is (VERIFY.md §"NOT AVAILABLE IN THIS TREE"). They are quoted below as
 * the design rationale this oracle answers, not as commands a reader of this
 * tree can run. That tag-only --kc-repr-normalize said outright
 * that "there is NO separate repr oracle in this tree": its only built-in
 * check was IDEMPOTENCE (re-run on the output, expect byte-identical), which
 * is self-consistent and so cannot catch a normalization that is stable but
 * WRONG. The SOLVE_REPR_FC A/B was weaker than it looked for the same reason
 * at one remove -- both arms
 * share solve.c's DFS, child order and code, so a defect in the shared
 * traversal is invisible to it at any sample size. This is the second
 * instrument, of a different algorithm class, per the TR-11 v1.11 pattern.
 *
 * INDEPENDENCE IS THE DELIVERABLE. Written from the DEFINITION in
 * lean/RecordConvention.lean --
 *
 *     repr(k) = the lexicographically least orientation completion of the
 *               pair-order key k satisfying the constraint set (slot 0 forced)
 *
 * -- on THIS file's own KW table, its own partner()-derived pairs and its own
 * hamming(). Not a transcription of orb_recanon_dfs. A faster reimplementation
 * that borrowed solve.c's helpers or search shape would not be a second opinion.
 * verify.py carries the same oracle; C exists because Python cannot cover 1.78e9
 * records.
 *
 * WHY GREEDY 0-BEFORE-1 IS EXACTLY LEX-LEAST. Record byte i is
 * (pair_index << 2) | (orientation << 1). The key fixes pair_index at every
 * slot, so at each slot the orient=0 byte is strictly below the orient=1 byte,
 * and records compare left to right. The first complete valid assignment found
 * by a DFS trying 0 before 1, in slot order, IS the minimum. No search-order
 * cleverness is involved, and none is permitted -- that equivalence is the
 * entire point. */

static int vc_budget0[7];

/* Re-derive the C5 budget HERE from this file's KW table. Asserted against the
 * published multiset so a corrupted table fails loudly instead of silently
 * redefining the constraint. */
static int vc_build_budget(void) {
    static const int WANT[7] = {0, 2, 20, 13, 19, 0, 9};
    for (int d = 0; d < 7; d++) vc_budget0[d] = 0;
    for (int i = 0; i < 63; i++) vc_budget0[hamming(KW[i], KW[i + 1])]++;
    for (int d = 0; d < 7; d++)
        if (vc_budget0[d] != WANT[d]) {
            fprintf(stderr, "*** KW budget mismatch at d=%d: %d != %d\n",
                    d, vc_budget0[d], WANT[d]);
            return 0;
        }
    return 1;
}

typedef struct { const int *key; int budget[7]; int orient[32]; } VcRepr;

static int vc_rec(VcRepr *st, int slot, int last) {
    if (slot == 32) {                    /* exact consumption, not merely "fits" */
        for (int d = 0; d < 7; d++) if (st->budget[d] != 0) return 0;
        return 1;
    }
    int P = st->key[slot], a = PA[P], b = PB[P];
    for (int o = 0; o < 2; o++) {        /* 0 BEFORE 1 == lex-least */
        int f = o ? b : a, s = o ? a : b;
        int bd = hamming(last, f);
        if (bd == 5 || st->budget[bd] <= 0) continue;
        int wd = hamming(f, s);
        st->budget[bd]--;
        if (st->budget[wd] <= 0) { st->budget[bd]++; continue; }
        st->budget[wd]--;
        st->orient[slot] = o;
        if (vc_rec(st, slot + 1, s)) return 1;
        st->budget[wd]++; st->budget[bd]++;
    }
    return 0;
}

/* out must hold 32 bytes. Returns 1 and fills out, or 0 if the key admits no
 * valid completion (which is itself a finding if the artifact stores one). */
static int vc_repr_of_key(const int *pair_order, unsigned char *out) {
    VcRepr st;
    /* C3 PRE-FILTER (added 2026-09-02). lean/RecordConvention.lean defines
     * repr(k) as the lex-least completion satisfying C2/C3/C5; this function
     * implemented C4/C2/C5 and omitted C3, so for a key whose C3 exceeds the
     * ceiling it RETURNED A RECORD where the definition says none exists.
     *
     * Because C3 is ORIENTATION-INVARIANT -- swapping a pair moves a hexagram
     * and its complement together -- the omission could never change WHICH
     * completion is lex-least, so no AGREE/DISAGREE verdict on a C3-valid key was ever wrong (CORRECTIONS.md, the 2026-09-02 entry on the repr oracle's C3 blind spot). What
     * it corrupted is the INCOMPUTABLE leg, the one VERIFY.md advertises as
     * fail-closed: measured on a C3 = 1080 key in both languages, CHECK_REPR=PASS
     * with INCOMPUTABLE=0 and rc 0.
     *
     * That same invariance is what makes this a legitimate PRE-DFS filter rather
     * than a leaf test: C3 is a function of the key alone, so it is decided once,
     * here, instead of at every completion -- it PRUNES rather than costing. Any
     * orientation gives the same value, so the all-zero assignment is used. */
    int seq0[64], orient0[32];
    for (int i = 0; i < 32; i++) orient0[i] = 0;
    vc_seq_of(pair_order, orient0, seq0);
    if (vc_comp_dist(seq0) > vc_c3_ceiling()) return 0;
    st.key = pair_order;
    memcpy(st.budget, vc_budget0, sizeof(st.budget));
    int P0 = pair_order[0], a0 = PA[P0], b0 = PB[P0], o0;
    if (a0 == 63 && b0 == 0)      o0 = 0;   /* C4 forces the (63,0) opening */
    else if (b0 == 63 && a0 == 0) o0 = 1;
    else return 0;
    int wd0 = hamming(63, 0);
    if (st.budget[wd0] <= 0) return 0;
    st.budget[wd0]--;
    st.orient[0] = o0;
    if (!vc_rec(&st, 1, 0)) return 0;
    for (int i = 0; i < 32; i++)
        out[i] = (unsigned char)(((pair_order[i] & 0x3F) << 2) | ((st.orient[i] & 1) << 1));
    return 1;
}

/* ---------- --check-artifact: what solutions.bin ACTUALLY claims ----------
 *
 * WHY THIS EXISTS, AND WHEN --check-repr DOES NOT APPLY.
 *
 * --check-repr asks "is the stored orientation the global lex-least valid
 * completion of this key?". That IS the record convention -- forced by
 * partition-invariance, and settled against the cell-scoped alternative -- but it
 * is established by a POST-PASS, not by the merge. orb_normalize_rec_op ->
 * orb_repr_global, exposed as `solve --kc-repr-normalize IN.bin OUT.bin` — the
 * orb_* functions on the two tags named above, the flag itself only on the tag
 * v4-repr-fc-legc-20260813, neither on any branch (NOT in main's solve.c — VERIFY.md
 * §"NOT AVAILABLE IN THIS TREE"; in this tree the
 * convention is an acceptance-test CONTRACT, with no shipped tool that applies
 * it), is what applies it. Against a raw merge output that pass has not run, so --check-repr
 * disagrees on exactly the records the post-pass would rewrite: measured
 * 2026-08-15 over 1,776,347,935 records, a regionally varying 1.06%-42.2% with
 * INCOMPUTABLE=0 throughout. Expected, not a defect. --check-repr is the right
 * ACCEPTANCE TEST for the post-pass output and the wrong instrument for its input.
 *
 * Do not mistake orb_recanon for the convention (a misreading made and retracted
 * on 2026-08-15): it pins slots 0..3 from a member CELL's prefix and its only
 * caller is orb_expand_record, for cell-faithful expansion shards. Cell-scoped
 * visited-min was PROVEN INSUFFICIENT as a record representative -- the merged
 * cross-cell min moves with budget, breaking partition-invariance and
 * record-level nesting.
 *
 * A second limitation survives normalization: --check-repr is STRUCTURALLY BLIND
 * TO A WRONG PAIR SEQUENCE. vc_repr_of_key builds its output from the same key
 * array it just decoded out of the stored record, so the pair-order bits are
 * identical by construction and a disagreement can only ever be an orientation
 * bit. This check is not blind to it.
 *
 * WHAT THIS CHECKS INSTEAD -- the four properties the file does claim:
 *   (1) VALIDITY   every stored record satisfies the constraint set: the forced
 *                  (63,0) opening (C4), no HD-5 transition (C2), the C5 budget
 *                  consumed EXACTLY (not merely "fits"), and the C3
 *                  complement-distance ceiling.
 *   (2) SORTEDNESS pair-order keys strictly increase, matching compare_solutions.
 *   (3) DEDUP      strictness in (2) is exactly the one-record-per-class claim.
 *   (4) HEADER     format version, the zero reserved field, and the declared
 *                  count against the stream.
 *
 * (1) READ "every stored record's OWN ORIENTATIONS satisfy the constraint set"
 * until 2026-09-02. That was an overclaim in two directions at once: it promised
 * the whole constraint set while C3 was absent, and the word "orientations"
 * scoped the promise to a property C3 does not have. Both are now true as
 * written -- C3 landed with this revision -- but the wording is what made the
 * gap invisible, so it is corrected here rather than merely satisfied.
 *
 * SCOPE TOKEN, DELIBERATELY UNCHANGED. This mode still prints
 * SCOPE=validity_sortedness_dedup_only_NOT_completeness. C3 and the header legs
 * make the "validity" term MORE complete; they do not move the boundary the
 * token actually draws, which is completeness. Changing the string would break
 * every `grep -qx` consumer to signal nothing.
 *
 * This is a linear walk per record, not a backtracking search, so the whole
 * artifact streams in minutes rather than the ~47 h a repr sweep costs -- and
 * unlike the repr sweep it can actually fail on real corruption.
 *
 * SCOPE: this does NOT check that the artifact is COMPLETE (that no valid
 * solution is missing). Completeness is the enumeration's claim, attested by
 * the canonical sha, not something a single-pass reader can establish. */
static int vc_check_artifact_main(int argc, char **argv) {
    if (argc < 3) { fprintf(stderr, "usage: %s --check-artifact FILE [N] [OFFSET]\n", argv[0]); return 2; }
    const char *path = argv[2];
    long long want = (argc >= 4) ? atoll(argv[3]) : -1;      /* -1 == to EOF */
    long long off  = (argc >= 5) ? atoll(argv[4]) : 0;
    if (!build_pairs() || !vc_build_budget()) { printf("ARTIFACT=FAIL_tables\n"); return 2; }

    gzFile fh = gzopen(path, "rb");
    if (!fh) { printf("ARTIFACT=FAIL_open\n"); return 2; }
    unsigned char hdr[32];
    if (gzread(fh, hdr, 32) != 32) { printf("ARTIFACT=FAIL_short_header\n"); gzclose(fh); return 2; }
    /* VALIDATE THE MAGIC. Without this a HEADERLESS file (a raw sub_*.bin shard)
     * has its FIRST RECORD silently eaten as "header", and the checker can then
     * report ARTIFACT=PASS on a file it never fully read. That is the same
     * failure mode as the recon off-by-one this repo already carries a fix for:
     * applying solutions.bin's header convention to headerless shards. Fail
     * closed rather than auto-detect -- this tool validates the merged artifact,
     * and a shard should be an explicit refusal, not a silent reinterpretation. */
    if (memcmp(hdr, "ROAE", 4) != 0) {
        printf("ARTIFACT=FAIL_no_ROAE_header\n");
        printf("  refusing: first 4 bytes are not 'ROAE'. A headerless shard would\n");
        printf("  otherwise have its first record consumed as a header.\n");
        gzclose(fh); return 2;
    }
    /* HEADER CONFORMANCE (added 2026-09-02; Codex V2-F48 #3 / V2-F58 #2).
     * Before this, the magic was the ONLY header field checked: the version and
     * the declared count were never read and the reserved field was never
     * inspected, so a v2 header, a nonzero reserved byte and a count that
     * disagreed with the body each returned ARTIFACT=PASS. SOLUTIONS_FORMAT.md
     * makes version==1, a zero reserved field and an accurate count normative,
     * and REBUILD_FROM_SPEC.md requires a conformant reader to REJECT an unknown
     * version. Counters rather than hard exits, matching verify.py: a
     * nonconformant header does not make the records unreadable, and an operator
     * is better served by both facts than by the first one alone. */
    long long bad_hdr_version = 0, bad_hdr_reserved = 0, bad_geometry = 0;
    unsigned int hdr_version = (unsigned int)hdr[4] | ((unsigned int)hdr[5] << 8)
                             | ((unsigned int)hdr[6] << 16) | ((unsigned int)hdr[7] << 24);
    if (hdr_version != 1u) {
        bad_hdr_version = 1;
        printf("  header: unsupported format version %u (this reader knows version 1)\n", hdr_version);
    }
    for (int i = 16; i < 32; i++) if (hdr[i]) { bad_hdr_reserved = 1; break; }
    if (bad_hdr_reserved) {
        printf("  header: reserved bytes [16:32] are NONZERO (");
        for (int i = 16; i < 32; i++) printf("%02x", hdr[i]);
        printf(")\n");
    }
    unsigned long long hdr_declared = 0;
    for (int i = 15; i >= 8; i--) hdr_declared = (hdr_declared << 8) | (unsigned long long)hdr[i];
    unsigned char rec[32], prev[32];
    for (long long i = 0; i < off; i++)
        if (gzread(fh, rec, 32) != 32) { printf("ARTIFACT=FAIL_offset_past_eof\n"); gzclose(fh); return 2; }

    long long n = 0, bad_key = 0, bad_spare = 0, bad_open = 0,
              bad_hd5 = 0, bad_budget = 0, bad_residue = 0, bad_order = 0, bad_c3 = 0, shown = 0;
    int have_prev = 0;

    while (want < 0 || n < want) {
        int got = gzread(fh, rec, 32);
        if (got == 0) { int ge = Z_OK; gzerror(fh, &ge); if (ge != Z_OK && ge != Z_STREAM_END) { printf("ARTIFACT=FAIL_stream_error (zlib %d: the stream did not end cleanly)\n", ge); gzclose(fh); return 2; } break; }   /* G5b F04-009#5 */
        if (got != 32) { printf("ARTIFACT=FAIL_partial_record\n"); gzclose(fh); return 2; }
        long long idx = off + n;
        n++;
        int key[32], orient[32]; uint32_t seen = 0; int bad = 0;
        /* Count spare bits over ALL 32 bytes BEFORE the key check. Previously this
         * sat inside the decode loop and stopped at the bad-key break, so on a
         * record with both a bad key and later spare bits the C and Python
         * implementations disagreed (Python counts all 32 first). Two independent
         * instruments that diverge on compound defects are not two instruments. */
        for (int i = 0; i < 32; i++) if (rec[i] & 1) bad_spare++;
        for (int i = 0; i < 32; i++) {
            key[i]    = (rec[i] >> 2) & 0x3F;
            orient[i] = (rec[i] >> 1) & 1;
            if (key[i] >= 32 || ((seen >> key[i]) & 1u)) { bad = 1; break; }
            seen |= 1u << key[i];
        }
        if (bad) { bad_key++; if (shown < 5) { printf("  record %lld: key is not a permutation of 0..31\n", idx); shown++; } continue; }

        /* C3 (added 2026-09-02). SPECIFICATION.md's constraint set is C1-C5 and
         * SOLUTIONS_FORMAT.md states outright that "a re-implementation that omits
         * C3 produces a strict SUPERSET". This loop checked C4/C2/C5 and never
         * computed C3, so a record with cd = 1080 against the 776 ceiling was
         * certified ARTIFACT=PASS by BOTH implementations. The seven-negative
         * controls table could not catch it: a controls table exercises the
         * counters that exist and is blind, by construction, to a missing
         * predicate. Computed from the DECODED SEQUENCE, matching verify.py --
         * not via the 16+8*G identity, which this file exists to check rather
         * than to assume. */
        {
            int seq[64];
            vc_seq_of(key, orient, seq);
            int cd = vc_comp_dist(seq);
            if (cd > vc_c3_ceiling()) {
                bad_c3++;
                if (shown < 5) { printf("  record %lld: complement distance %d > %d (C3)\n", idx, cd, vc_c3_ceiling()); shown++; }
            }
        }

        /* (2)+(3): strictly increasing on the pair-identity bytes. */
        if (have_prev) {
            int c = 0;
            for (int i = 0; i < 32 && c == 0; i++) c = (prev[i] & 0xFC) - (rec[i] & 0xFC);
            if (c >= 0) { bad_order++; if (shown < 5) { printf("  record %lld: pair-order not strictly greater than predecessor (%s)\n", idx, c == 0 ? "duplicate class" : "out of order"); shown++; } }
        }
        memcpy(prev, rec, 32); have_prev = 1;

        /* (1): validate the STORED orientations, not some recomputed ideal. */
        int budget[7]; memcpy(budget, vc_budget0, sizeof(budget));
        int P0 = key[0], a0 = PA[P0], b0 = PB[P0];
        int f0 = orient[0] ? b0 : a0, s0 = orient[0] ? a0 : b0;
        if (!(f0 == 63 && s0 == 0)) { bad_open++; if (shown < 5) { printf("  record %lld: opening is not the forced 63->0\n", idx); shown++; } continue; }
        int wd0 = hamming(63, 0);
        if (budget[wd0] <= 0) { bad_budget++; continue; }
        budget[wd0]--;
        int last = 0, fail = 0;
        for (int slot = 1; slot < 32 && !fail; slot++) {
            int P = key[slot], a = PA[P], b = PB[P];
            int f = orient[slot] ? b : a, s = orient[slot] ? a : b;
            int bd = hamming(last, f);
            if (bd == 5) { bad_hd5++; fail = 1; if (shown < 5) { printf("  record %lld: HD-5 transition into slot %d\n", idx, slot); shown++; } break; }
            if (budget[bd] <= 0) { bad_budget++; fail = 1; break; }
            budget[bd]--;
            int wd = hamming(f, s);
            if (budget[wd] <= 0) { bad_budget++; fail = 1; break; }
            budget[wd]--;
            last = s;
        }
        if (fail) continue;
        /* BAD_BUDGET_RESIDUE is a defensive guard that is STRUCTURALLY UNREACHABLE,
         * and is recorded as such rather than claimed as tested: the budget totals
         * 63 (asserted by vc_build_budget) and a complete record consumes exactly
         * 1 + 31*2 = 63 units, so if every decrement above succeeded the residue is
         * necessarily zero. It stays only to fail closed if that identity is ever
         * broken by a table change. No negative control exercises it because none
         * can. */
        for (int d = 0; d < 7; d++) if (budget[d] != 0) { bad_residue++; break; }
    }
    if (gzclose(fh) != Z_OK) { printf("ARTIFACT=FAIL_stream_close (gzip trailer/CRC: the stream did not end cleanly)\n"); return 2; }   /* G5b F04-009#5 */

    /* GEOMETRY: the declared record count must match the stream. Only meaningful
     * on a WHOLE-FILE read. Ignoring the count for loop TERMINATION is a
     * deliberate convention that makes the [N] [OFFSET] sub-range form work --
     * but that explains not USING the count, never not CHECKING it, so the
     * default full pass compares them and a sub-range invocation stays green.
     * Measured on the logical (post-inflate) stream via gzread, so a .gz artifact
     * is checked on its contents rather than its compressed size. */
    if (want < 0 && off == 0 && (unsigned long long)n != hdr_declared) {
        bad_geometry = 1;
        printf("  header declares %llu records but the stream holds %lld\n", hdr_declared, n);
    }

    long long bad_total = bad_key + bad_spare + bad_open + bad_hd5 + bad_budget + bad_residue
                        + bad_order + bad_c3 + bad_hdr_version + bad_hdr_reserved + bad_geometry;
    printf("RECORDS=%lld\nBAD_KEY=%lld\nBAD_SPARE_BIT=%lld\nBAD_OPENING=%lld\n"
           "BAD_HD5=%lld\nBAD_BUDGET=%lld\nBAD_BUDGET_RESIDUE=%lld\nBAD_ORDER=%lld\n"
           "BAD_C3=%lld\nBAD_HDR_VERSION=%lld\nBAD_HDR_RESERVED=%lld\nBAD_GEOMETRY=%lld\n",
           n, bad_key, bad_spare, bad_open, bad_hd5, bad_budget, bad_residue, bad_order,
           bad_c3, bad_hdr_version, bad_hdr_reserved, bad_geometry);
    if (n > 0 && bad_total == 0) {
        printf("ARTIFACT=PASS\nSCOPE=validity_sortedness_dedup_only_NOT_completeness\n");
        return 0;
    }
    printf("ARTIFACT=FAIL\n");
    return 1;
}

/* --check-repr FILE [N] [OFFSET] -- verdicts are KEY=value for `grep -qx`.
 *
 * NOTE: for solutions.bin as produced today this is EXPECTED to disagree; see
 * the --check-artifact header above. It becomes the right instrument only after
 * the repr(k) post-pass, applied to that post-pass's OUTPUT. */
static int vc_check_repr_main(int argc, char **argv) {
    if (argc < 3) { fprintf(stderr, "usage: %s --check-repr FILE [N] [OFFSET]\n", argv[0]); return 2; }
    const char *path = argv[2];
    long long want = (argc >= 4) ? atoll(argv[3]) : 1000;
    long long off  = (argc >= 5) ? atoll(argv[4]) : 0;
    if (!build_pairs() || !vc_build_budget()) { printf("CHECK_REPR=FAIL_tables\n"); return 2; }

    gzFile fh = gzopen(path, "rb");
    if (!fh) { printf("CHECK_REPR=FAIL_open\n"); return 2; }
    unsigned char hdr[32];
    if (gzread(fh, hdr, 32) != 32) { printf("CHECK_REPR=FAIL_short_header\n"); gzclose(fh); return 2; }
    /* Skip by READING, not by seeking: gzseek on a large member re-inflates
     * anyway, and a short read here must be distinguishable from EOF at the
     * target offset rather than silently landing somewhere else. */
    unsigned char rec[32];
    for (long long i = 0; i < off; i++)
        if (gzread(fh, rec, 32) != 32) { printf("CHECK_REPR=FAIL_offset_past_eof\n"); gzclose(fh); return 2; }

    long long checked = 0, agree = 0, disagree = 0, incomputable = 0;
    unsigned char mine[32];
    while (checked < want) {
        int got = gzread(fh, rec, 32);
        if (got == 0) { int ge = Z_OK; gzerror(fh, &ge); if (ge != Z_OK && ge != Z_STREAM_END) { printf("CHECK_REPR=FAIL_stream_error (zlib %d)\n", ge); gzclose(fh); return 2; } break; }   /* G5b F04-009#5 sibling */
        if (got != 32) { printf("CHECK_REPR=FAIL_partial_record\n"); gzclose(fh); return 2; }
        int key[32]; uint32_t seen = 0; int bad = 0;
        for (int i = 0; i < 32; i++) {
            key[i] = (rec[i] >> 2) & 0x3F;
            if (key[i] >= 32 || (seen >> key[i]) & 1u) { bad = 1; break; }
            seen |= 1u << key[i];
        }
        if (bad) { printf("CHECK_REPR=FAIL_malformed_key at %lld\n", off + checked); gzclose(fh); return 2; }
        checked++;
        if (!vc_repr_of_key(key, mine)) incomputable++;
        else if (memcmp(mine, rec, 32) == 0) agree++;
        else {
            disagree++;
            if (disagree <= 3) printf("  record %lld: stored != independent repr\n", off + checked - 1);
        }
    }
    if (gzclose(fh) != Z_OK) { printf("CHECK_REPR=FAIL_stream_close (gzip trailer/CRC)\n"); return 2; }   /* G5b F04-009#5 sibling */

    printf("CHECKED=%lld\nAGREE=%lld\nDISAGREE=%lld\nINCOMPUTABLE=%lld\n",
           checked, agree, disagree, incomputable);
    /* Fail closed: an incomputable key is a finding too -- the artifact claims a
     * canonical record for a key this instrument says cannot be completed. */
    if (checked > 0 && disagree == 0 && incomputable == 0) {
        printf("CHECK_REPR=PASS\nSCOPE=records_read_only_NOT_whole_artifact\n");
        return 0;
    }
    printf("CHECK_REPR=FAIL\n");
    return 1;
}

/* ---------- big enough integers: 128-bit with overflow detection ---------- */
typedef unsigned __int128 u128;
static int OVERFLOWED = 0;
static u128 add_ck(u128 a, u128 b) { u128 s = a + b; if (s < a) OVERFLOWED = 1; return s; }
static void print_u128(u128 v, char *out) {   /* out must hold >=40 bytes */
    char tmp[40]; int i = 0;
    if (v == 0) { strcpy(out, "0"); return; }
    while (v) { tmp[i++] = '0' + (int)(v % 10); v /= 10; }
    int j = 0; while (i) out[j++] = tmp[--i];
    out[j] = 0;
}

/* ---------- B0 via TR-11 §5 Step 1: deterministic first-completion DFS ----------
 * Scans unplaced pairs in ascending index and, for each, orientation o=0 (enter b, exit a)
 * then o=1 (enter a, exit b). B0 is the boundary-class multiset of the FIRST complete walk.
 * Derived here; cross-checked against solve.c's manifest by the caller.                     */
static int NFREE;                    /* pairs 1..31 are free; pair 0 is C4-pinned */
static int b0[5];
static int b0_dfs_res[5];
static int b0_found;
static int b0_cnt[5];

static void b0_dfs(int depth, int last, uint32_t used) {
    if (b0_found) return;
    if (depth == NFREE) { memcpy(b0_dfs_res, b0_cnt, sizeof b0_dfs_res); b0_found = 1; return; }
    for (int i = 0; i < NFREE && !b0_found; i++) {
        if (used & (1u << i)) continue;
        int a = PA[i + 1], b = PB[i + 1];          /* free pairs are 1..31 */
        for (int o = 0; o < 2 && !b0_found; o++) {
            int f = o == 0 ? b : a;                 /* o=0 enters b, exits a */
            int s = o == 0 ? a : b;
            int d = hamming(last, f);
            if (d == 5 || d == 0) continue;
            int ci = cls_ix(d);
            b0_cnt[ci]++;
            b0_dfs(depth + 1, s, used | (1u << i));
            if (!b0_found) b0_cnt[ci]--;
        }
    }
}

/* ---------- plain layered DP: state = (mask, last, budget vector) ---------- */

typedef struct { uint32_t mask; uint8_t last; uint8_t p[5]; u128 val; } Ent;

/* open-addressing hash table, grown by doubling */
typedef struct { Ent *e; size_t cap, n; } Tab;

static uint64_t mix(uint64_t x) {
    x ^= x >> 33; x *= 0xff51afd7ed558ccdULL;
    x ^= x >> 33; x *= 0xc4ceb9fe1a85ec53ULL;
    x ^= x >> 33; return x;
}
static uint64_t keyhash(uint32_t mask, int last, const uint8_t *p) {
    uint64_t k = ((uint64_t)mask << 8) | (uint64_t)last;
    for (int i = 0; i < 5; i++) k = k * 1099511628211ULL + p[i];
    return mix(k);
}
static int same(const Ent *e, uint32_t mask, int last, const uint8_t *p) {
    if (e->mask != mask || e->last != last) return 0;
    for (int i = 0; i < 5; i++) if (e->p[i] != p[i]) return 0;
    return 1;
}
static void tab_init(Tab *t, size_t cap) {
    /* on OOM: stops the program cleanly (exit 3); before G6 it set cap=0 for callers that never checked */
    t->cap = cap; t->n = 0;
    t->e = calloc(cap, sizeof(Ent));
    if (!t->e) { fprintf(stderr, "\n[memory exhausted allocating %zu entries — stopping cleanly]\n", cap); t->cap = 0; printf("VERIFY_DP=STOPPED (memory exhausted; no verdict is issued)\n"); fflush(stdout); exit(3); }   /* G6 F04-009#11: no caller checked cap=0, so tab_add indexed an empty table; stop here, cleanly */
    for (size_t i = 0; i < cap; i++) t->e[i].last = 0xFF;   /* 0xFF marks empty */
}
static void tab_free(Tab *t) { free(t->e); t->e = NULL; t->cap = t->n = 0; }
static void tab_add(Tab *t, uint32_t mask, int last, const uint8_t *p, u128 v);

static void tab_grow(Tab *t) {
    Tab nt; tab_init(&nt, t->cap * 2);
    for (size_t i = 0; i < t->cap; i++)
        if (t->e[i].last != 0xFF) tab_add(&nt, t->e[i].mask, t->e[i].last, t->e[i].p, t->e[i].val);
    free(t->e); *t = nt;
}
static void tab_add(Tab *t, uint32_t mask, int last, const uint8_t *p, u128 v) {
    if ((t->n + 1) * 10 >= t->cap * 7) tab_grow(t);
    size_t i = keyhash(mask, last, p) & (t->cap - 1);
    for (;;) {
        Ent *e = &t->e[i];
        if (e->last == 0xFF) {
            e->mask = mask; e->last = (uint8_t)last; memcpy(e->p, p, 5); e->val = v;
            t->n++; return;
        }
        if (same(e, mask, last, p)) { e->val = add_ck(e->val, v); return; }
        i = (i + 1) & (t->cap - 1);
    }
}

/* ---------- run.out parsing (reads only the published per-layer mass line) ---------- */

/* Returns the number of layers parsed, -1 if the file cannot be opened, or -2 if a layer record
 * is malformed or repeated (the reason is printed to stderr).
 * 2026-10-02 (Codex PKG-V1 finding 3): every line that starts "[f1c5] layer k=" must now carry the
 * problem size "/31:" and a "mass=" field, and no k may appear twice. Before, sscanf's return
 * value of 1 did not show that the literal "/31:" after %d matched, so a log whose layer lines
 * read "/13:" was accepted as a full-31 log; and a repeated k silently overwrote the first value. */
static int parse_masses(const char *path, char masses[32][48]) {
    FILE *f = fopen(path, "r");
    if (!f) { fprintf(stderr, "cannot open %s\n", path); return -1; }
    char line[8192]; int found = 0, lineno = 0;
    for (int i = 0; i < 32; i++) masses[i][0] = 0;
    while (fgets(line, sizeof line, f)) {
        int k, end = 0; const char *q;
        lineno++;
        if (strncmp(line, "[f1c5] layer k=", 15) != 0) continue;
        if (sscanf(line, "[f1c5] layer k=%d/31:%n", &k, &end) != 1 || end == 0 || k < 1 || k > 31) {
            fprintf(stderr, "ERROR: %s line %d: a layer record that is not a full-31 'k=<1..31>/31:' record\n",
                    path, lineno);
            fclose(f); return -2;
        }
        q = strstr(line, " mass=");
        int j = 0;
        if (q) { q += 6; while (q[j] >= '0' && q[j] <= '9' && j < 46) j++; }
        if (!q || j == 0 || j >= 46 || q[j] != ' ') {
            fprintf(stderr, "ERROR: %s line %d: layer k=%d has no well-formed 'mass=<digits> ' field\n",
                    path, lineno, k);
            fclose(f); return -2;
        }
        if (masses[k][0]) {
            fprintf(stderr, "ERROR: %s line %d: layer k=%d appears more than once\n", path, lineno, k);
            fclose(f); return -2;
        }
        memcpy(masses[k], q, (size_t)j); masses[k][j] = 0;
        found++;
    }
    fclose(f);
    return found;
}

/* ==========================================================================
 * LAYER-FILE READER  (--check-layers DIR [max_k])   [task (A), TR-11 §10vi]
 *
 * Reads solve.c's on-disk layer files DIRECTLY and checks the invariants that
 * hold them together, written AGAINST documentation/F1C5_LAYER_FORMAT.md and
 * NOTHING from solve.c — the same two-step discipline that surfaced F-3: the
 * spec was published first, this reader was written against the spec second.
 *
 * The mass-DP mode above reaches only k≈4-6 (plain state blows up ~16×/layer).
 * This mode is entry-streaming and O(nm) in memory, so it reaches ALL layers
 * present on disk, including the final k=31 — where the summed value bytes must
 * equal the published 39-digit count. That is an end-to-end content check of
 * the headline integer, read from the real bytes, with no solve.c dependency.
 *
 * Checks per layer:
 *   header    magic/version/n/k/start_exit/pl_hash/b0 vs the manifest;
 *   pl_hash   recomputed from the spec's FNV-1a-64 WORD variant, == manifest;
 *   layout    masks strictly ascending; off[] monotone, off[0]=0, off[nm]=ne;
 *   per mask  popcount == k; no bits ≥ n; CANONICAL (numeric min of its orbit
 *             under the run's restricted pair-permutations);
 *   per entry last∈[0,63] (bits 22-31 zero); rid<R; keys ascending within span;
 *             value nonzero; and the SUM INVARIANT — the rid mixed-radix digits
 *             sum to k, each ≤ b0[c] (a strong per-entry content check, free);
 *   mass      the §Reading-recipe step-5/6 ORBIT-WEIGHTED MASS, Σ_i s_i ·
 *             (geff/|stab(mask_i)|), re-derived from the layer bytes under the
 *             independently-derived TR-11 §2 group (24 pair-perms from
 *             C_{S6}(rev), restricted to the run's pair list) and compared to
 *             solve.c's reported mass= for every layer when a run log is given
 *             — the full-scale counterpart of the small-k mass-DP check;
 *   layer 0   exactly {mask 0, key start_exit<<16, value 1};
 *   layer n   nm==1, mask==2^n-1, orbit 1, every rid==R-1, and for full-31
 *             Σvalues == PUBLISHED COUNT and ≡ 0 (mod 24).
 * A v2 block whose Adler-32 or decompressed size is wrong fails in zlib/inflate.
 *
 * Any mismatch is a FINDING (F1C5_LAYER_FORMAT.md: "report it, do not patch
 * around it"), never silently repaired.
 *
 * Memory: masks[nm] + off[nm+1] in RAM (peak full-31 ~156 MB); entries stream.
 * This is a CAMPAIGN-VM tool, not an orchestrator tool — run it where the layers
 * live. `--check-layers-selftest` builds tiny synthetic v1+v2 fixtures and needs
 * neither real data nor much memory.
 * ========================================================================== */

#define LC_PUBLISHED_COUNT "1097051278789181790036112071176579186688"  /* |C1∩C2∩C4∩C5| */
/* |C1∩C2∩C4| — published exact (TR-4 §"exact vs estimator" table / TR-11;
 * same integer as verify.py's _C1C2C4_EXACT and the solve.c §f1-exact comment). */
#define LC_PUBLISHED_COUNT_C1C2C4 "757058601340255440651419713405330315358208"
/* |C1∩C2∩C4∩C5∩C6∩C7| (= |C1–C7| with C3 dropped) — published exact
 * (METHODS.md estimate-vs-exact table; first computed 2026-07-25 by the T3
 * pinned-step IE recount). --dp-count's full-31 pinned default target. */
#define LC_PUBLISHED_COUNT_C1C7NOC3 "516880238445773965371923491676160"

typedef struct { uint64_t l[3]; } u192;                 /* value = l0 + 2^64 l1 + 2^128 l2 */
static int  u192_add(u192 *a, u192 b) {                 /* a+=b; returns 1 on 192-bit overflow */
    unsigned __int128 s = (unsigned __int128)a->l[0] + b.l[0]; a->l[0] = (uint64_t)s;
    s = (unsigned __int128)a->l[1] + b.l[1] + (s >> 64);  a->l[1] = (uint64_t)s;
    s = (unsigned __int128)a->l[2] + b.l[2] + (s >> 64);  a->l[2] = (uint64_t)s;
    return (s >> 64) != 0;
}
static int u192_zero(u192 a) { return (a.l[0] | a.l[1] | a.l[2]) == 0; }
static int u192_eq(u192 a, u192 b) { return a.l[0]==b.l[0] && a.l[1]==b.l[1] && a.l[2]==b.l[2]; }
static unsigned u192_mod(u192 a, unsigned m) {          /* a mod m, big-endian limb walk */
    unsigned __int128 r = 0;
    for (int i = 2; i >= 0; i--) { r = (r << 64) | a.l[i]; r %= m; }
    return (unsigned)r;
}
static u192 u192_dec(const char *s) {                   /* decimal string -> u192 */
    u192 v = {{0,0,0}};
    for (; *s; s++) { if (*s < '0' || *s > '9') continue;
        unsigned __int128 c = (unsigned)(*s - '0');
        for (int i = 0; i < 3; i++) { unsigned __int128 t = (unsigned __int128)v.l[i]*10 + c;
            v.l[i] = (uint64_t)t; c = t >> 64; } }
    return v;
}
/* FV2V F04-009#2: strict unsigned-decimal parse for a user-supplied --*-expect / target value.
 * u192_dec() skips every non-digit and wraps silently above 2^192, so `--ie-expect abc` parsed as
 * 0 (and MATCHed a degenerate N=0) and a too-long value wrapped. Returns 1 on success, 0 if the
 * string is empty, carries a non-digit (',' and '_' separators are allowed), or exceeds 2^192. */
static int u192_parse(const char *str, u192 *out) {
    if (!str || !*str) return 0;
    u192 v = {{0,0,0}}; int any = 0;
    for (const char *p = str; *p; p++) {
        if (*p == ',' || *p == '_') continue;
        if (*p < '0' || *p > '9') return 0;
        any = 1;
        unsigned __int128 c = (unsigned)(*p - '0');
        for (int i = 0; i < 3; i++) { unsigned __int128 t = (unsigned __int128)v.l[i]*10 + c; v.l[i] = (uint64_t)t; c = t >> 64; }
        if (c) return 0;   /* carry out of limb 2 => value exceeds 2^192 */
    }
    if (!any) return 0;
    *out = v; return 1;
}
static void u192_print(u192 v, char *out) {             /* out >= 60 bytes */
    if (u192_zero(v)) { strcpy(out, "0"); return; }
    char t[64]; int n = 0; u192 x = v;
    while (!u192_zero(x)) { unsigned __int128 r = 0;
        for (int i = 2; i >= 0; i--) { r = (r << 64) | x.l[i]; x.l[i] = (uint64_t)(r/10); r %= 10; }
        t[n++] = '0' + (int)r; }
    int j = 0; while (n) out[j++] = t[--n]; out[j] = 0;
}
static int u192_mul_small(u192 *a, uint32_t s) {        /* a*=s; 1 on 192-bit overflow */
    unsigned __int128 c = 0;
    for (int i = 0; i < 3; i++) {
        unsigned __int128 t = (unsigned __int128)a->l[i] * s + c;
        a->l[i] = (uint64_t)t; c = t >> 64;
    }
    return c != 0;
}
/* full 192x192 product; *ovf set to 1 if the true product exceeds 192 bits.
 * Valid-ladder products f(s)*g(s) / f(s)*t(s) never do (each is <= the total
 * node count < 2^192); the guard exists for the corrupt-file case. */
static u192 u192_mul(u192 a, u192 b, int *ovf) {
    uint64_t r[6] = {0, 0, 0, 0, 0, 0};
    for (int i = 0; i < 3; i++) {
        unsigned __int128 carry = 0;
        for (int j = 0; j < 3; j++) {
            unsigned __int128 t = (unsigned __int128)a.l[i] * b.l[j] + r[i + j] + carry;
            r[i + j] = (uint64_t)t; carry = t >> 64;
        }
        for (int q = i + 3; carry && q < 6; q++) {
            unsigned __int128 t = (unsigned __int128)r[q] + carry;
            r[q] = (uint64_t)t; carry = t >> 64;
        }
    }
    if (r[3] | r[4] | r[5]) *ovf = 1;
    u192 out; out.l[0] = r[0]; out.l[1] = r[1]; out.l[2] = r[2];
    return out;
}

/* pl_hash: FNV-1a-64 absorbing 64-bit WORDS (n, start_exit, pl[0..n-1]) — the
 * project-convention variant stated verbatim in F1C5_LAYER_FORMAT.md §Manifest. */
static uint64_t lc_pl_hash(uint32_t n, uint32_t start_exit, const uint32_t *pl) {
    uint64_t h = 0xcbf29ce484222325ULL;
    h ^= n;          h *= 0x100000001b3ULL;
    h ^= start_exit; h *= 0x100000001b3ULL;
    for (uint32_t i = 0; i < n; i++) { h ^= pl[i]; h *= 0x100000001b3ULL; }
    return h;
}

/* radices / place-values / R from b0, per §Entry encoding. */
static void lc_radix(const int b0v[5], uint32_t rad[5], uint32_t *R) {
    uint32_t pv = 1;
    for (int c = 0; c < 5; c++) { rad[c] = pv; pv *= (uint32_t)(b0v[c] + 1); }
    *R = pv;
}
/* decode rid -> per-class digits; return digit sum, or -1 if any digit > b0[c]. */
static int lc_rid_digits(uint32_t rid, const int b0v[5], const uint32_t rad[5]) {
    int sum = 0;
    for (int c = 4; c >= 0; c--) { uint32_t p = rid / rad[c]; rid %= rad[c];
        if ((int)p > b0v[c]) return -1;
        sum += (int)p; }
    return sum;
}

/* ---------------------------------------------------------------------------
 * The TR-11 §2 group, DERIVED here from the published definition — the same
 * derivation verify.py's --recount performs (_commuting_bitperms + induce +
 * dedup) and nothing from solve.c: enumerate the 720 bit-position permutations
 * of S6, keep the 48 commuting with reversal (g[5-i] == 5-g[i], TR-5's
 * C_{S6}(rev)), induce each on the 32 KW pairs (a pair maps to the pair whose
 * unordered hexagram set is its image), dedup (kernel {id, rev}) -> exactly 24
 * distinct pair-permutations (≅ S4), every one fixing pair 0.
 *
 * These 24 power the §Reading-recipe step-5 orbit weighting: mask bit i of a
 * run stands for pair pl[i], a pair-perm σ acts on a mask by relabeling its
 * set bits through pl, and orbit(mask) = |G_run| / |stab(mask)| where G_run is
 * the group of DISTINCT RESTRICTED permutations on the run's pair list (all 24
 * restrict when pl is group-closed, as every real run's is; fewer may remain
 * distinct after restriction). Group closure is re-verified numerically both
 * before and after restriction, so orbit-stabilizer genuinely applies.
 * ------------------------------------------------------------------------- */
static uint8_t PP[24][32]; static int NPP = 0;   /* the 24 induced pair-perms */
static uint8_t PPG[24][6];                        /* one witness bit-perm per pair-perm
                                                   * (recorded for --ie-count's elementwise
                                                   * startup re-verification; no other use) */
static int pp_n48;                                /* how many g commute with rev */
static int pp_fail;
static void pp_rec(int depth, int *g, int used) {
    if (pp_fail) return;
    if (depth == 6) {
        for (int i = 0; i < 6; i++) if (g[5-i] != 5-g[i]) return;   /* keep C_{S6}(rev) */
        pp_n48++;
        uint8_t m[32];
        for (int j = 0; j < 32; j++) {
            int ga = 0, gb = 0;                   /* bit i -> position g[i] */
            for (int t = 0; t < 6; t++) {
                if ((PA[j] >> t) & 1) ga |= 1 << g[t];
                if ((PB[j] >> t) & 1) gb |= 1 << g[t];
            }
            int found = -1;
            for (int q = 0; q < 32; q++)
                if ((PA[q]==ga && PB[q]==gb) || (PA[q]==gb && PB[q]==ga)) { found = q; break; }
            if (found < 0) { pp_fail = 1; return; }   /* g fails to permute the pairs — a finding */
            m[j] = (uint8_t)found;
        }
        for (int q = 0; q < NPP; q++) if (!memcmp(PP[q], m, 32)) return;
        if (NPP >= 24) { pp_fail = 2; return; }       /* >24 distinct — a finding */
        for (int t = 0; t < 6; t++) PPG[NPP][t] = (uint8_t)g[t];   /* witness bit-perm */
        memcpy(PP[NPP++], m, 32);
        return;
    }
    for (int v = 0; v < 6; v++)
        if (!(used & (1 << v))) { g[depth] = v; pp_rec(depth+1, g, used | (1 << v)); }
}
static int derive_pair_perms(void) {              /* 1 ok; prints its own failure */
    if (NPP == 24) return 1;                      /* idempotent */
    if (!build_pairs()) return 0;
    int g[6]; pp_n48 = 0; pp_fail = 0; NPP = 0;
    pp_rec(0, g, 0);
    if (pp_fail == 1) { printf("*** FAIL: a C_{S6}(rev) element does not permute the 32 pairs\n"); return 0; }
    if (pp_fail == 2 || NPP != 24) { printf("*** FAIL: induced pair-perms = %d, expected 24\n", NPP); return 0; }
    if (pp_n48 != 48) { printf("*** FAIL: |C_{S6}(rev)| = %d, expected 48\n", pp_n48); return 0; }
    for (int q = 0; q < NPP; q++) {
        uint32_t seen = 0;
        if (PP[q][0] != 0) { printf("*** FAIL: pair-perm %d moves the C4 anchor pair\n", q); return 0; }
        for (int j = 0; j < 32; j++) seen |= 1u << PP[q][j];
        if (seen != 0xffffffffu) { printf("*** FAIL: pair-perm %d is not a bijection\n", q); return 0; }
    }
    for (int a = 0; a < NPP; a++)                 /* closure: {24} must be a group */
        for (int b = 0; b < NPP; b++) {
            uint8_t c[32]; int found = 0;
            for (int j = 0; j < 32; j++) c[j] = PP[a][PP[b][j]];
            for (int t = 0; t < NPP; t++) if (!memcmp(PP[t], c, 32)) { found = 1; break; }
            if (!found) { printf("*** FAIL: pair-perms not closed under composition\n"); return 0; }
        }
    return 1;
}

/* Restrict the 24 pair-perms to the run's pair list pl[0..n-1] (mask bit i =
 * pair pl[i]). Keeps those preserving the pl SET, rewrites them on subset
 * indices, dedups, and re-verifies closure. Returns the group order geff
 * (1..24, divides 24), or -1 on failure. */
static int lc_restrict_perms(const uint32_t *pl, uint32_t n, uint8_t rp[24][32]) {
    int inv[32]; for (int i = 0; i < 32; i++) inv[i] = -1;
    if (n == 0 || n > 31) return -1;
    for (uint32_t i = 0; i < n; i++) {
        if (pl[i] < 1 || pl[i] > 31 || inv[pl[i]] >= 0) return -1;
        inv[pl[i]] = (int)i;
    }
    int geff = 0;
    for (int q = 0; q < NPP; q++) {
        uint8_t r[32]; int ok = 1;
        for (uint32_t i = 0; i < n && ok; i++) {
            int im = inv[PP[q][pl[i]]];
            if (im < 0) ok = 0; else r[i] = (uint8_t)im;
        }
        if (!ok) continue;                        /* does not preserve the pl set */
        int dup = 0;
        for (int t = 0; t < geff; t++) if (!memcmp(rp[t], r, n)) { dup = 1; break; }
        if (!dup) memcpy(rp[geff++], r, n);
    }
    if (geff < 1 || 24 % geff) return -1;         /* order must divide 24 (Lagrange) */
    for (int a = 0; a < geff; a++)                /* closure of the restricted set */
        for (int b = 0; b < geff; b++) {
            uint8_t c[32]; int found = 0;
            for (uint32_t i = 0; i < n; i++) c[i] = rp[a][rp[b][i]];
            for (int t = 0; t < geff; t++) if (!memcmp(rp[t], c, n)) { found = 1; break; }
            if (!found) return -1;
        }
    return geff;
}

static uint32_t lc_mask_img(uint32_t m, const uint8_t *sig) {
    uint32_t r = 0;
    while (m) { int b = __builtin_ctz(m); m &= m - 1; r |= 1u << sig[b]; }
    return r;
}
/* Orbit size of mask m under the geff restricted perms (orbit-stabilizer:
 * geff / |stab|); *canon set to 1 iff m is the numeric minimum of its orbit.
 * Returns 0 if geff % |stab| != 0 — impossible under a true group action,
 * guarded anyway so a closure bug can never mis-weight silently. */
static int lc_orbit_of(uint32_t m, uint8_t rp[24][32], int geff, int *canon) {
    int stab = 0; uint32_t mn = m;
    for (int q = 0; q < geff; q++) {
        uint32_t im = lc_mask_img(m, rp[q]);
        if (im == m) stab++;
        if (im < mn) mn = im;
    }
    *canon = (mn == m);
    if (stab == 0 || geff % stab) return 0;
    return geff / stab;
}

/* Number of canonical popcount-k masks over the run's n pairs, by Burnside's lemma:
 * (1/geff) * sum over the geff restricted pair-perms q of [x^k] prod over the cycles
 * c of q of (1 + x^|c|) -- a mask fixed by q is a union of whole cycles of q. The
 * same count `verify.py --recount-orbit-widths` makes for the published n=31 column.
 * It reads no mask table, so a reader can check that a layer's mask list is COMPLETE
 * (GT_LADDER_FORMAT.md "Mask lists": every canonical mask is listed, an empty span
 * kept for one whose states all vanished). Until 2026-09-29 the readers checked only
 * that each listed mask was canonical, so a list with a mask (and its span) removed
 * passed (Codex KCV R10, triaged by Fable). Returns UINT64_MAX if the Burnside sum is
 * not divisible by geff (impossible for a group action; guarded anyway). */
static uint64_t lc_burnside_k(uint8_t rp[24][32], int geff, uint32_t n, int k) {
    if (geff < 1 || n > 31 || k < 0 || (uint32_t)k > n) return UINT64_MAX;
    uint64_t tot = 0;
    for (int q = 0; q < geff; q++) {
        uint64_t poly[33]; uint8_t seen[32];
        memset(poly, 0, sizeof poly); memset(seen, 0, sizeof seen);
        poly[0] = 1;
        for (uint32_t i = 0; i < n; i++) {
            if (seen[i]) continue;
            int L = 0; uint32_t j = i;
            while (j < n && !seen[j]) { seen[j] = 1; j = rp[q][j]; L++; }
            for (int d = (int)n; d >= L; d--) poly[d] += poly[d - L];
        }
        tot += poly[k];
    }
    if (tot % (uint64_t)geff) return UINT64_MAX;
    return tot / (uint64_t)geff;
}

/* =========================================================================
 * --scan-layers: multi-observable parallel scan driver (config + rider state)
 *
 * One pass over the ladder, N registered integer accumulators, L parallel
 * O_DIRECT read lanes. The FULL implementation (stream reader, lane workers,
 * merge, self-test) lives after lc_selftest below; these declarations sit
 * here because the shared driver lc_check_layers_impl dispatches on them.
 *
 * INDEPENDENCE: everything in the scan path is derived from
 * documentation/F1C5_LAYER_FORMAT.md and this file's own spec-derived
 * helpers (lc_radix / lc_rid_digits / lc_orbit_of / u192). No solve.c
 * header, table, or constant — the same derivation discipline as
 * --check-layers, of which this is the parallel counterpart.
 *
 * IDENTITY CONTRACT (the gate, not a goal): on a valid ladder, the stdout of
 * --scan-layers minus lines prefixed "[scan] " is byte-identical to
 * --check-layers, for every lane count and chunk size, and the exit code is
 * always identical. All accumulation is exact integer (u192 / uint64_t):
 * per-lane partial sums are of non-negative integers bounded by the
 * sequential totals, merged in a fixed lane-ascending order, so lane count
 * cannot change any output (the LENS-1 integer-reduction discipline).
 * Span sums are stitched across lane boundaries and multiplied by the orbit
 * weight ONCE per span — the exact sum-then-multiply arithmetic of the
 * sequential path. On a file that FAILS validation both paths return the
 * same nonzero rc, but the diagnostic text may differ (the sequential path
 * stops at its first bad block; lanes each stop at their own).
 *
 * Riders (all exact-integer, all output on "[scan] "-prefixed lines,
 * none affect the exit code):
 *   census  (T7 / BL-7)  per-layer canonical-mask orbit-size census, from
 *           the mask table + orbits[] — masks and offsets only, no values.
 *   t6stub  (T6 / QL-6 slot) INTERFACE STUB ONLY: a per-layer entry-count +
 *           value-mass marginal by `last`, proving the driver carries
 *           per-entry accumulators with cross-layer persistence. It is NOT
 *           the QL-6 branching-factor statistic (that needs layer-(k+1)
 *           adjacency and its own review); enable via LC_SCAN_T6STUB=1.
 *
 * Config (env):  LC_SCAN_LANES   read/worker lanes        (default 8, 1..64)
 *                LC_SCAN_CHUNK_KB per-pread request size  (default 4096 KiB)
 *                LC_SCAN_ODIRECT 1=O_DIRECT reads         (default 1; falls
 *                                back per-fd to buffered reads on EINVAL —
 *                                e.g. tmpfs — with a note on stderr)
 *                LC_SCAN_T6STUB  1=enable the T6 slot stub (default 0)
 * ========================================================================= */
typedef struct {
    int lanes;            /* parallel lanes (threads, each its own fds) */
    size_t chunk;         /* bytes per pread request (4 KiB multiple) */
    int odirect;          /* 1 = open data streams O_DIRECT */
    int t6stub;           /* 1 = run the T6-slot stub accumulator */
} LcScanCfg;

typedef struct {          /* rider outputs across the whole run (integer only) */
    uint64_t census[32][25];   /* [k][s] = canonical masks of orbit size s */
    uint64_t census_raw[32];   /* [k] Σ_masks orbit size = orbit-expanded masks */
    int      census_got[32];   /* layer scanned (0 = absent or LC_RESUME replay) */
    uint64_t t6_n[32][64];     /* STUB: [k][last] entry count */
    u192     t6_v[32][64];     /* STUB: [k][last] Σ values */
    int      t6_got[32];
} LcsRiders;

static int lcs_scan_layer(const char *dir, int k, uint32_t exp_n, uint32_t exp_se,
                          uint64_t exp_plhash, const int exp_b0[5], int is_final,
                          uint8_t rp[24][32], int geff, u192 *grand_out, u192 *mass_out,
                          uint64_t *nm_out, uint64_t *ne_out, int *v2_out,
                          const LcScanCfg *cfg, LcsRiders *rd);

/* read exactly n bytes at absolute offset off; 1 ok, 0 short/err. */
static int lc_pread(FILE *f, long off, void *buf, size_t n) {
    if (fseek(f, off, SEEK_SET) != 0) return 0;
    return fread(buf, 1, n, f) == n;
}
/* Inflate ONE zlib stream that fills dst to exactly `want` bytes AND consumes every
 * source byte; 0 ok, 1 fail. Every v2 block read in this file goes through it.
 * Until 2026-09-29 the readers called uncompress(), which stops at the end of the
 * first stream and ignores anything after it, so a block whose indexed span carried
 * trailing bytes decoded "cleanly" (Codex KCV R14, triaged by Fable). No published
 * ladder is affected: all readers decode the same first stream and the files are
 * pinned by their raw digests; this makes the reader refuse the malformed shape. */
static int lc_inflate_exact(void *dst, uint64_t want, const void *src, uint64_t srclen) {
    z_stream zs; memset(&zs, 0, sizeof zs);
    if (inflateInit(&zs) != Z_OK) return 1;
    zs.next_in = (Bytef *)src; zs.avail_in = (uInt)srclen;
    zs.next_out = (Bytef *)dst; zs.avail_out = (uInt)want;
    int r = inflate(&zs, Z_FINISH);
    int ok = (r == Z_STREAM_END && zs.avail_in == 0 && (uint64_t)zs.total_out == want);
    inflateEnd(&zs);
    return ok ? 0 : 1;
}
/* FNV-1a over a record's text — the LC_RESUME row integrity token (V2, 2026-09-03).
 * Integrity against silent corruption (torn write, bad sector, hand edit landing as a
 * complete row), not tamper-proofing. */
static uint64_t lc_rec_hash(const char *s) {
    uint64_t h = 1469598103934665603ULL;
    for (; *s; s++) { h ^= (unsigned char)*s; h *= 1099511628211ULL; }
    return h;
}

/* LAYER-0 CONTENT (the :758 promise "layer 0 exactly {mask 0, key start_exit<<16,
 * value 1}"). Until 2026-09-24 both readers checked only the SHAPE (nm==1, mask 0,
 * ne==1): a root entry whose key named the wrong start exit, or whose value was 2,
 * passed every check -- the per-entry legs admit both (last<64, rid 0 has digit-sum
 * 0, value nonzero). Found by Codex V3A-137#3; red legs [12]/[13] in
 * --check-layers-selftest and fixtures d/e in --scan-selftest. Spec:
 * F1C5_LAYER_FORMAT.md "Layer 0 has exactly one entry: mask 0, key start_exit << 16
 * (rid 0)" with value 1. Expanded inside lc_check_layer and lcs_scan_layer (it uses
 * their LCF, k, fail, ne, grand, exp_se), at the same point in both, so the scan
 * identity contract (unprefixed output byte-identical) holds on a failing root too. */
#define LC_ROOT_CHECK(root_key_) do { if (k == 0 && !fail && ne == 1) { \
        LCF((root_key_) == (exp_se << 16), "layer 0 key=0x%08x != start_exit<<16 = 0x%08x", \
            (unsigned)(root_key_), (unsigned)(exp_se << 16)); \
        LCF(u192_eq(grand, (u192){{1,0,0}}), "layer 0 value != 1 (spec: the root entry's value is 1)"); \
    } } while (0)

/* STORED-`last` DOMAIN (Codex review A11R #4, gpt-6-astra, 2026-10-02). A layer key is
 * (last << 16) | rid, and the checks below used to bound `last` only by its six-bit width
 * (`key >> 22`). The producer writes a positive entry only at an exit hexagram of a pair the
 * entry's mask selects, so `last` must be an element of one of those pairs (layer 0: the
 * start exit). An entry whose `last` is the anchor pair's 63 kept every other invariant and
 * passed --check-layers and --scan-layers. The g span checker (gt_span_checks) already held
 * this guard (the t checker did not call it until 2026-10-22, G5b: lc_t_layer now checks key order and this membership); this is the same bitmap, built from the manifest's pl= table. LC_ALLOW_ON is
 * set by lc_check_layers_impl() once the manifest is read; while it is 0 the check is off. */
static uint64_t LC_ALLOW_PE[32];
static uint32_t LC_ALLOW_N = 0, LC_ALLOW_SE = 0;
static int LC_ALLOW_ON = 0;
/* TODO-1 (Q-902, 2026-11-10): the per-layer COUNT of the check above, published by both layer readers
 * (lc_check_layer, lcs_scan_layer) once every entry has streamed: entries whose `last` WAS tested against
 * their mask's placed pairs (allow != 0), and entries that failed it. The driver sums them into the
 * counted lines LAST_IN_PLACED_PAIR_CHECKED= / LAST_NOT_IN_PLACED_PAIR= and fails a re-derived layer on
 * which the check did not run on every entry (a silent off-switch is a FAIL, not a pass). */
static uint64_t LC_DOM_CHK = 0, LC_DOM_BAD = 0, LC_DOM_NE = 0;   /* LC_DOM_NE: the t reader's ne */
static uint64_t LC_RUN_DOM_CHK = 0, LC_RUN_DOM_BAD = 0;   /* the last driver run's sums (read by --check-layers-selftest) */
static int LC_DOM_SELFTEST_OFF = 0, LC_DOM_SELFTEST_R18 = 0, LC_RESUME_OLD_SEEN = 0;   /* --check-layers-selftest leg [16] only: switch the membership test off */
static uint64_t lc_last_allow(uint32_t m, int k) {
    if (!LC_ALLOW_ON || LC_DOM_SELFTEST_OFF) return 0;
    if (k == 0) return 1ull << LC_ALLOW_SE;
    uint64_t a = 0;
    for (uint32_t b = 0; b < LC_ALLOW_N; b++) if ((m >> b) & 1) a |= LC_ALLOW_PE[b];
    return a;
}
static int lc_last_outside(uint64_t allow, uint32_t key) {
    uint32_t last = key >> 16;
    return allow && last < 64 && !((allow >> last) & 1);
}

/* Verify one layer file. Returns 0 ok, 1 fail. Accumulates grand into *grand
 * (only meaningful when the caller knows this is the final layer) and the
 * §Reading-recipe step-5/6 ORBIT-WEIGHTED MASS into *mass_out:
 *   mass(k) = Σ_i s_i · orbit(masks[i]),  s_i = Σ vals over mask i's span,
 * with orbit(m) = geff / |stab(m)| over the rp[] restricted pair-perms.
 * Overflow analysis: s_i ≤ Σvals (u192-guarded below) and orbit ≤ 24, and
 * mathematically mass(k) ≤ 31·30·…·(31−k+1)·2^k < 2^144 for any real layer
 * (an upper bound on C2/C5-feasible length-k prefixes), so u192 suffices with
 * ~48 bits of headroom; the checked multiply/add still guard the corrupt-file
 * case. Also checks per mask: popcount == k, no bits ≥ n, and CANONICITY
 * (numeric minimum of its orbit — a spec invariant the group makes checkable). */
static int lc_check_layer(const char *dir, int k, uint32_t exp_n, uint32_t exp_se,
                          uint64_t exp_plhash, const int exp_b0[5], int is_final,
                          uint8_t rp[24][32], int geff, u192 *grand_out, u192 *mass_out,
                          uint64_t *nm_out, uint64_t *ne_out, int *v2_out) {
    char path[1024]; snprintf(path, sizeof path, "%s/f1c5_layer_%02d.bin", dir, k);
    FILE *f = fopen(path, "rb");
    if (!f) { printf("  k=%2d  *** FAIL: cannot open %s\n", k, path); return 1; }

    unsigned char hd[72];
    if (!lc_pread(f, 0, hd, 72)) { printf("  k=%2d  *** FAIL: short header\n", k); fclose(f); return 1; }
    uint32_t version, hn, hk, hse, pad; uint64_t plhash, nm64, ne64; int hb0[5];
    memcpy(&version,hd+8,4); memcpy(&hn,hd+12,4); memcpy(&hk,hd+16,4); memcpy(&hse,hd+20,4);
    memcpy(&plhash,hd+24,8); memcpy(&nm64,hd+32,8); memcpy(&ne64,hd+40,8);
    for (int c=0;c<5;c++){ uint32_t t; memcpy(&t,hd+48+4*c,4); hb0[c]=(int)t; }
    memcpy(&pad,hd+68,4);
    int is_v2 = memcmp(hd,"F1C5LAY2",8)==0, is_v1 = memcmp(hd,"F1C5LAY1",8)==0;

    int fail = 0;
    #define LCF(cond,msg,...) do{ if(!(cond)){ printf("  k=%2d  *** FAIL: " msg "\n",k,##__VA_ARGS__); fail=1; } }while(0)
    LCF(is_v1||is_v2, "bad magic (not F1C5LAY1/2)");
    LCF((is_v1&&version==1)||(is_v2&&version==2), "version %u disagrees with magic", version);
    LCF(hn==exp_n, "header n=%u != manifest %u", hn, exp_n);
    LCF(hk==(uint32_t)k, "header k=%u != filename %d", hk, k);
    LCF(hse==exp_se, "header start_exit=%u != manifest %u", hse, exp_se);
    LCF(plhash==exp_plhash, "header pl_hash=%016llx != recomputed %016llx",
        (unsigned long long)plhash, (unsigned long long)exp_plhash);
    for (int c=0;c<5;c++) LCF(hb0[c]==exp_b0[c], "header b0[%d]=%d != KW %d", c, hb0[c], exp_b0[c]);
    if (fail) { fclose(f); return 1; }

    uint32_t rad[5], R; lc_radix(exp_b0, rad, &R);
    uint64_t nm = nm64, ne = ne64;
    uint32_t BLK = is_v2 ? pad : 0;
    if (is_v2) LCF(BLK>0, "v2 block size (pad field) is zero");
    if (is_v2) LCF(BLK <= (1u<<24), "v2 block size %u exceeds the format ceiling 2^24 (F1C5_LAYER_FORMAT.md: 65536 in every shipped file)", BLK);   /* FV2V F04-009#7: 4u*BLK and (BLK?BLK:65536)*4 are 32-bit products that wrap for BLK >= 2^30; a huge BLK failed closed only where the 24*BLK-byte entry buffer could not be allocated; elsewhere the inflate overran the wrapped 4-byte key buffer */
    /* Spec LAYOUT invariants (F1C5_LAYER_FORMAT.md: v1 pad = 0; exact file size
     * 80+12·nm+28·ne for v1 and kblk_base+kidx[nblk]+vidx[nblk] for v2; kidx/vidx
     * monotone; per-block compressed size within compressBound). Added 2026-09-03
     * (Codex V2-F59 #5): a trailing byte and a pad of 0x5A on the selftest's own
     * fixture both produced output byte-identical to the clean run — this reader
     * claimed spec conformance it did not check.
     * ⚠ CORRECTED 2026-09-19 (Q-657): this comment used to state that the gt reader
     * (gt_open) "had these checks". It did NOT have all of them. gt_open carried the
     * v1-pad, exact-file-size and kidx/vidx-monotone checks but NOT the per-block
     * compressBound guard below, and gt_next() then read an unchecked block length
     * into a compressBound-sized heap buffer. The guard is mirrored into gt_open as
     * of this same change; --check-layers and --scan-layers had none of these before
     * 2026-09-03. Do not re-trust a "the other reader already checks this" claim in
     * this file without grepping the other reader. */
    if (is_v1) LCF(pad==0, "v1 pad=%u != 0 (spec: v1 pad is zero)", pad);
    long fsz = -1;
    if (fseek(f, 0, SEEK_END) == 0) fsz = ftell(f);
    LCF(fsz >= 72, "cannot size the file");
    if (is_v1) LCF(fsz == (long)(80 + 12*nm + 28*ne), "v1 file size %ld != spec 80+12*nm+28*ne = %llu",
                   fsz, (unsigned long long)(80 + 12*nm + 28*ne));
    if (fail) { fclose(f); return 1; }

    /* masks[] + off[] */
    uint8_t *orbits = NULL;
    uint32_t *masks = malloc(nm*4 + 4);
    uint64_t *off   = malloc((nm+1)*8 + 8);
    if (!masks || !off) { printf("  k=%2d  *** FAIL: OOM (nm=%llu)\n", k,(unsigned long long)nm);
                          free(masks); free(off); fclose(f); return 1; }
    long masks_off = 72, off_off = 72 + 4*(long)nm;
    if (!lc_pread(f, masks_off, masks, nm*4) || !lc_pread(f, off_off, off, (nm+1)*8)) {
        printf("  k=%2d  *** FAIL: short masks/off table\n", k); fail=1; goto cleanup; }
    LCF(off[0]==0, "off[0]=%llu != 0", (unsigned long long)off[0]);
    LCF(off[nm]==ne, "off[nm]=%llu != ne=%llu", (unsigned long long)off[nm], (unsigned long long)ne);
    orbits = malloc(nm ? nm : 1);
    if (!orbits) { printf("  k=%2d  *** FAIL: OOM orbit table\n", k); fail=1; goto cleanup; }
    uint64_t bad_pc=0, bad_hibit=0, bad_canon=0, bad_orb=0;
    for (uint64_t i=0;i<nm;i++) {
        LCF(off[i]<=off[i+1], "off not monotone at %llu", (unsigned long long)i);
        if (i) LCF(masks[i]>masks[i-1], "masks not strictly ascending at %llu", (unsigned long long)i);
        if (fail) break;
        if (__builtin_popcount(masks[i]) != k) bad_pc++;
        if (exp_n < 32 && (masks[i] >> exp_n) != 0) bad_hibit++;
        int canon; int ob = lc_orbit_of(masks[i], rp, geff, &canon);
        if (ob == 0) bad_orb++;                    /* geff % stab != 0 — see lc_orbit_of */
        if (!canon) bad_canon++;
        orbits[i] = (uint8_t)ob;
    }
    LCF(bad_pc==0,    "%llu masks with popcount != k", (unsigned long long)bad_pc);
    LCF(bad_hibit==0, "%llu masks with bits >= n", (unsigned long long)bad_hibit);
    LCF(bad_canon==0, "%llu NON-CANONICAL masks (not the min of their orbit)", (unsigned long long)bad_canon);
    LCF(bad_orb==0,   "%llu masks where orbit-stabilizer failed (|stab| does not divide geff)", (unsigned long long)bad_orb);
    { uint64_t bk_ = lc_burnside_k(rp, geff, exp_n, k);     /* KCV R10: mask list complete */
      LCF(nm == bk_, "mask list has %llu canonical masks; Burnside over the %d restricted pair-perms gives %llu (spec: the list is complete)",
          (unsigned long long)nm, geff, (unsigned long long)bk_); }
    if (is_final && nm==1 && !fail)
        LCF(orbits[0]==1, "final full mask has orbit %d != 1", orbits[0]);
    if (fail) goto cleanup;

    /* layer-0 and final-layer shape */
    if (k==0) { LCF(nm==1 && masks[0]==0 && ne==1, "layer 0 must be {mask 0, 1 entry}"); }
    if (is_final) {
        LCF(nm==1, "final layer nm=%llu != 1", (unsigned long long)nm);
        LCF(masks[0]==((exp_n>=32)?0xffffffffu:((1u<<exp_n)-1)), "final mask != 2^n-1");
    }

    /* stream entries in global order, attributing each to its mask span via off[] */
    u192 grand = {{0,0,0}}, mass = {{0,0,0}}, span_sum = {{0,0,0}};
    uint64_t bad_last=0, bad_rid=0, bad_sum=0, bad_zero=0, bad_order=0, bad_finalrid=0, ovf=0, movf=0;
    uint64_t bad_dom=0, allow_mi=UINT64_MAX, allow=0, dom_chk=0;   /* A11R #4: stored-last domain (+ TODO-1 count) */
    uint64_t e = 0, mi = 0; uint32_t prev_key = 0, first_key = 0; int have_prev = 0;
    long keys_base=0, vals_base=0, kidx_off=0, vidx_off=0, kblk_base=0, vblk_base=0;
    uint64_t nblk=0, *kidx=NULL, *vidx=NULL;
    if (is_v1) { keys_base = off_off + (long)(nm+1)*8; vals_base = keys_base + (long)ne*4; }
    else {
        nblk = ne ? (ne + BLK - 1)/BLK : 0;
        kidx = malloc((nblk+1)*8 + 8); vidx = malloc((nblk+1)*8 + 8);
        kidx_off = off_off + (long)(nm+1)*8; vidx_off = kidx_off + (long)(nblk+1)*8;
        if ((nblk && (!kidx||!vidx)) ||
            !lc_pread(f, kidx_off, kidx, (nblk+1)*8) || !lc_pread(f, vidx_off, vidx, (nblk+1)*8)) {
            printf("  k=%2d  *** FAIL: short kidx/vidx\n", k); fail=1;
            free(kidx); free(vidx); goto cleanup; }
        LCF(kidx[0]==0 && vidx[0]==0, "kidx/vidx[0] != 0");
        for (uint64_t b = 0; b < nblk && !fail; b++) {
            LCF(kidx[b+1] >= kidx[b] && vidx[b+1] >= vidx[b],
                "kidx/vidx not monotone at block %llu", (unsigned long long)b);
            if (fail) break;
            LCF(kidx[b+1]-kidx[b] <= compressBound((uLong)4*BLK),
                "key block %llu compressed size %llu > compressBound(4*BLK)",
                (unsigned long long)b, (unsigned long long)(kidx[b+1]-kidx[b]));
            LCF(vidx[b+1]-vidx[b] <= compressBound((uLong)24*BLK),
                "val block %llu compressed size %llu > compressBound(24*BLK)",
                (unsigned long long)b, (unsigned long long)(vidx[b+1]-vidx[b]));
        }
        kblk_base = 96 + 12*(long)nm + 16*(long)nblk;
        vblk_base = kblk_base + (long)kidx[nblk];
        if (!fail) LCF(fsz == vblk_base + (long)vidx[nblk],
                       "v2 file size %ld != spec kblk_base+kidx[nblk]+vidx[nblk] = %ld",
                       fsz, vblk_base + (long)vidx[nblk]);
        if (fail) { free(kidx); free(vidx); goto cleanup; }
    }

    uint32_t *kbuf = malloc((size_t)(BLK?BLK:65536)*4);   /* FV2V F04-009#7: was a 32-bit product */
    unsigned char *vbuf = malloc((size_t)(BLK?BLK:65536)*24);
    unsigned char *zbuf = is_v2 ? malloc(compressBound((uLong)24*BLK)+64) : NULL;
    if (!kbuf || !vbuf || (is_v2 && !zbuf)) { printf("  k=%2d  *** FAIL: OOM stream buffers\n", k);
        fail=1;
        free(kbuf); free(vbuf); free(zbuf); free(kidx); free(vidx); goto cleanup; }

    uint64_t nblocks = is_v1 ? (ne ? (ne+65535)/65536 : 0) : nblk;
    for (uint64_t b = 0; b < nblocks && !fail; b++) {
        uint64_t bstart = b * (is_v1?65536:BLK);
        uint64_t bn = (is_v1?65536:BLK); if (bstart+bn > ne) bn = ne - bstart;
        if (is_v1) {
            if (!lc_pread(f, keys_base + (long)bstart*4, kbuf, bn*4) ||
                !lc_pread(f, vals_base + (long)bstart*24, vbuf, bn*24)) {
                printf("  k=%2d  *** FAIL: short v1 entry read\n", k); fail=1; break; }
        } else {
            uint64_t kc = kidx[b+1]-kidx[b], vc = vidx[b+1]-vidx[b];
            if (!lc_pread(f, kblk_base + (long)kidx[b], zbuf, kc) ||
                lc_inflate_exact(kbuf, bn*4, zbuf, kc)) {
                printf("  k=%2d  *** FAIL: key block %llu inflate/size\n", k,(unsigned long long)b); fail=1; break; }
            if (!lc_pread(f, vblk_base + (long)vidx[b], zbuf, vc) ||
                lc_inflate_exact(vbuf, bn*24, zbuf, vc)) {
                printf("  k=%2d  *** FAIL: val block %llu inflate/size\n", k,(unsigned long long)b); fail=1; break; }
        }
        for (uint64_t j = 0; j < bn; j++, e++) {
            while (mi < nm && e >= off[mi+1]) {           /* new mask span: close */
                u192 t = span_sum;                        /* out span mi weighted */
                if (u192_mul_small(&t, orbits[mi])) movf++;
                if (u192_add(&mass, t)) movf++;
                span_sum = (u192){{0,0,0}};
                mi++; have_prev = 0;
            }
            uint32_t key = kbuf[j];
            u192 val; memcpy(&val, vbuf + j*24, 24);
            uint32_t rid = key & 0xffff;
            if (e == 0) first_key = key;  /* layer 0: the root key (lc_root_check) */
            if (key >> 22) bad_last++;   /* last = key>>16 must fit 0..63 */
            if (mi < nm && mi != allow_mi) { allow = lc_last_allow(masks[mi], k); allow_mi = mi; }
            if (allow) dom_chk++;   /* TODO-1: the membership test ran on this entry */
            if (lc_last_outside(allow, key)) bad_dom++;
            if (rid >= R) { bad_rid++; }
            else if (lc_rid_digits(rid, exp_b0, rad) != k) bad_sum++;
            if (have_prev && key <= prev_key) bad_order++;
            prev_key = key; have_prev = 1;
            if (u192_zero(val)) bad_zero++;
            if (is_final && rid != R-1) bad_finalrid++;
            if (u192_add(&grand, val)) ovf++;
            if (u192_add(&span_sum, val)) ovf++;
        }
    }
    while (mi < nm) {                                     /* close remaining spans */
        u192 t = span_sum;
        if (u192_mul_small(&t, orbits[mi])) movf++;
        if (u192_add(&mass, t)) movf++;
        span_sum = (u192){{0,0,0}};
        mi++;
    }
    free(kbuf); free(vbuf); free(zbuf); free(kidx); free(vidx);
    LCF(e==ne, "streamed %llu entries != ne=%llu", (unsigned long long)e,(unsigned long long)ne);
    LCF(bad_last==0,  "%llu entries with nonzero key bits 22-31", (unsigned long long)bad_last);
    LCF(bad_dom==0,   "%llu entries whose last is not an element of a pair in their mask (layer 0: the start exit)", (unsigned long long)bad_dom);
    if (e == ne) {   /* TODO-1: publish the count only for a fully streamed layer (the scan path's lanes stop on a failure) */
        LCF(dom_chk == ne, "placed-pair membership of last tested on %llu of %llu entries", (unsigned long long)dom_chk, (unsigned long long)ne);
        LC_DOM_CHK = dom_chk; LC_DOM_BAD = bad_dom; }
    LCF(bad_rid==0,   "%llu entries with rid >= R", (unsigned long long)bad_rid);
    LCF(bad_sum==0,   "%llu entries where rid digit-sum != k (SUM INVARIANT)", (unsigned long long)bad_sum);
    LCF(bad_order==0, "%llu non-ascending keys within a mask span", (unsigned long long)bad_order);
    LCF(bad_zero==0,  "%llu zero values", (unsigned long long)bad_zero);
    LCF(ovf==0,       "192-bit overflow summing values");
    LCF(movf==0,      "192-bit overflow in orbit-weighted mass");
    if (is_final) LCF(bad_finalrid==0, "%llu final-layer entries with rid != R-1", (unsigned long long)bad_finalrid);
    LC_ROOT_CHECK(first_key);
    if (grand_out) *grand_out = grand;
    if (mass_out)  *mass_out  = mass;
    if (nm_out) *nm_out = nm;
    if (ne_out) *ne_out = ne;
    if (v2_out) *v2_out = is_v2;
    /* per-layer summary line printed by the caller (identical for a freshly
     * streamed layer and an LC_RESUME-replayed one — see the driver). */
cleanup:
    free(orbits); free(masks); free(off); fclose(f);
    #undef LCF
    return fail;
}

/* parse <pfx>_manifest.txt (spec §Manifest; first line must be
 * "<pfx>_manifest_v1" — GT_LADDER_FORMAT.md's per-kind tag). returns 0 ok.
 * ⚠ 2026-09-29 (Codex KCV R17 and R11, triaged by Fable): the tag used to be
 * accepted as a PREFIX of ANY line, so a manifest whose tag sat on line 3, or whose
 * line 1 was the tag plus a suffix, parsed as valid. The tag is now required to be
 * line 1 exactly (a trailing newline / CR stripped). And a full-31 ladder must be
 * rooted at exit 0 (King Wen's root, C4): the header check compared start_exit
 * with the manifest only, so a ladder set built from another root with a matching
 * manifest passed. Each refusal prints its own FAIL line before the caller's. */
static int lc_manifest_pfx(const char *dir, const char *pfx,
                           uint32_t *n, uint32_t *se, uint64_t *plhash_hex,
                           uint32_t pl[64], int *npl, int b0[5], int *last_k) {
    char path[1024]; snprintf(path, sizeof path, "%s/%s_manifest.txt", dir, pfx);
    char tag[64];   snprintf(tag,  sizeof tag,  "%s_manifest_v1", pfx);
    FILE *f = fopen(path, "r"); if (!f) return 1;
    char line[8192]; int have_tag=0, have_se=0, lineno=0; *n=0; *se=0; *last_k=-1; *plhash_hex=0; *npl=0;
    for (int c=0;c<5;c++) b0[c]=0;
    while (fgets(line, sizeof line, f)) {
        if (++lineno == 1) {
            size_t ln = strlen(line);
            while (ln && (line[ln-1] == '\n' || line[ln-1] == '\r')) line[--ln] = 0;
            if (strcmp(line, tag) != 0) {
                printf("*** FAIL: %s line 1 is \"%.80s\", expected exactly %s\n", path, line, tag);
                fclose(f); return 1;
            }
            have_tag = 1;
        }
        else if (!strncmp(line,"n=",2)) *n=(uint32_t)atoi(line+2);
        else if (!strncmp(line,"start_exit=",11)) { *se=(uint32_t)atoi(line+11); have_se=1; }
        else if (!strncmp(line,"pl=",3)) { int i=0; char *t=strtok(line+3,",\n");
            while(t&&i<64){ pl[i++]=(uint32_t)atoi(t); t=strtok(NULL,",\n"); } *npl=i; }
        else if (!strncmp(line,"pl_hash=",8)) *plhash_hex=strtoull(line+8,NULL,16);
        else if (!strncmp(line,"b0=",3)) { int i=0; char *t=strtok(line+3,",\n");
            while(t&&i<5){ b0[i++]=atoi(t); t=strtok(NULL,",\n"); } }
        else if (!strncmp(line,"last_complete_k=",16)) *last_k=atoi(line+16);
    }
    fclose(f); if (have_tag && !have_se) { printf("*** FAIL: %s has no start_exit= line\n", path); return 1; }   /* FT3f F12-014#4 (Codex): a required field; its absence read as 0 */
    if (have_tag && *n == 31 && *se != 0) {
        printf("*** FAIL: %s: a full-31 ladder must be rooted at exit 0 (King Wen's root);"
               " manifest start_exit=%u\n", path, *se);
        return 1;
    }
    return have_tag ? 0 : 1;
}
static int lc_manifest(const char *dir, uint32_t *n, uint32_t *se, uint64_t *plhash_hex,
                       uint32_t pl[64], int *npl, int b0[5], int *last_k) {
    return lc_manifest_pfx(dir, "f1c5", n, se, plhash_hex, pl, npl, b0, last_k);
}

/* parse the run log's "[f1c5] layer k=%2d/%d: ... mass=<dec> ..." lines for a
 * run of n pairs (lines exist for k=1..n only; layer 0 is trivially mass 1).
 * masses[k] receives the decimal string. Returns #lines parsed, -1 no file. */
static int lc_parse_masses(const char *path, uint32_t n, char masses[32][48]) {
    FILE *f = fopen(path, "r");
    if (!f) return -1;
    char line[8192]; int found = 0;
    while (fgets(line, sizeof line, f)) {
        int k, nn;
        if (sscanf(line, "[f1c5] layer k=%d/%d:", &k, &nn) != 2) continue;
        if (nn != (int)n || k < 0 || k > (int)n || k > 31) continue;
        const char *q = strstr(line, " mass=");
        if (!q) continue;
        q += 6;
        /* 2026-10-02 (sibling of the parse_masses fix, Codex PKG-V1 finding 3): a repeated k used
         * to overwrite the first value silently; it is now refused (-2) with the line named. */
        if (masses[k][0]) {
            fprintf(stderr, "ERROR: %s: layer k=%d appears more than once\n", path, k);
            fclose(f); return -2;
        }
        int j = 0; while (*q >= '0' && *q <= '9' && j < 46) masses[k][j++] = *q++;
        masses[k][j] = 0;
        if (j) found++;
    }
    fclose(f);
    return found;
}

/* Shared driver for --check-layers (cfg==NULL: the unchanged sequential
 * stdio path) and --scan-layers (cfg!=NULL: parallel lanes + riders). All
 * scan-only output is on "[scan] "-prefixed lines; everything else prints
 * byte-identically in both modes (see the IDENTITY CONTRACT above). */
static int lc_check_layers_impl(const char *dir, int maxk, const char *run_out,
                                const LcScanCfg *cfg) {
    uint32_t mn, mse, pl[64]; uint64_t m_plhash; int last_k, npl; int b0v[5];
    static LcsRiders riders;                  /* static: 68 KB, zeroed per call */
    memset(&riders, 0, sizeof riders);
    printf("======================================================================\n");
    printf("verify.c --check-layers : spec-driven independent layer-file reader\n");
    printf("written against documentation/F1C5_LAYER_FORMAT.md; shares no code with solve.c\n");
    printf("======================================================================\n");
    if (cfg)
        printf("[scan] multi-observable parallel scan: lanes=%d chunk=%zuKiB odirect=%d riders=census%s\n",
               cfg->lanes, cfg->chunk / 1024, cfg->odirect, cfg->t6stub ? ",t6stub" : "");
    if (lc_manifest(dir, &mn, &mse, &m_plhash, pl, &npl, b0v, &last_k)) {
        printf("*** FAIL: cannot read %s/f1c5_manifest.txt\n", dir); return 1; }
    if (mn < 1 || mn > 31 || npl != (int)mn) {
        printf("*** FAIL: manifest n=%u with %d pl entries (need 1<=n<=31, |pl|=n)\n", mn, npl);
        return 1; }
    /* A11R #4: the stored-last domain bitmap, one pair (two hexagrams) per mask bit. */
    LC_ALLOW_ON = 0;
    if (!build_pairs()) return 1;
    for (uint32_t b = 0; b < mn; b++) {
        if (pl[b] >= 32 || mse >= 64) {
            printf("*** FAIL: manifest pl[%u]=%u / start_exit=%u out of range\n", b, pl[b], mse);
            return 1; }
        LC_ALLOW_PE[b] = (1ull << PA[pl[b]]) | (1ull << PB[pl[b]]);
    }
    LC_ALLOW_N = mn; LC_ALLOW_SE = mse; LC_ALLOW_ON = 1;

    uint64_t rec_plhash = lc_pl_hash(mn, mse, pl);
    int plhash_ok = (rec_plhash == m_plhash);
    printf("manifest: n=%u start_exit=%u last_complete_k=%d b0=(%d,%d,%d,%d,%d)\n",
           mn, mse, last_k, b0v[0],b0v[1],b0v[2],b0v[3],b0v[4]);
    { int _b0s = b0v[0]+b0v[1]+b0v[2]+b0v[3]+b0v[4];   /* FV2V F04-009#13: F1C5_LAYER_FORMAT.md requires Sum b0 = n; full-31 also checks b0==KW below, but a reduced instance took the manifest b0 on faith */
      if (_b0s != (int)mn) { printf("*** FAIL: manifest b0 sums to %d, not n=%d (F1C5_LAYER_FORMAT.md: one boundary budget per pair)\n", _b0s, mn); return 1; } }
    printf("pl_hash : manifest %016llx  recomputed %016llx  %s\n",
           (unsigned long long)m_plhash, (unsigned long long)rec_plhash,
           plhash_ok ? "MATCH" : "*** MISMATCH ***");

    /* b0 authority is the manifest (used for every layer's rid decode + header check).
     * For full-31 it must additionally equal KW's boundary multiset — an independent
     * cross-check against the published sequence, not against solve.c. */
    int kw_ok = 1;
    if (mn == 31) { if (!build_pairs()) return 1;
        int kwb0[5] = {0,0,0,0,0};
        for (int i=0;i<31;i++){ int d=hamming(KW[2*i+1],KW[2*i+2]); int c=cls_ix(d);
            if(c<0){printf("*** FAIL: KW boundary %d outside classes\n",d);return 1;} kwb0[c]++; }
        for (int c=0;c<5;c++) if (kwb0[c]!=b0v[c]) kw_ok=0;
        printf("b0 (KW)  : (%d,%d,%d,%d,%d)  %s\n", kwb0[0],kwb0[1],kwb0[2],kwb0[3],kwb0[4],
               kw_ok ? "MATCH manifest" : "*** DIFFERS from manifest ***");
    }

    /* the group (§Reading recipe step 5): derive the 24 pair-perms from the
     * published definition, restrict to this run's pair list. */
    if (!derive_pair_perms()) return 1;
    static uint8_t rp[24][32];
    int geff = lc_restrict_perms(pl, mn, rp);
    if (geff < 0) { printf("*** FAIL: restricted pair-perms are not a group (pl line bad?)\n"); return 1; }
    int geff_ok = !(mn == 31 && geff != 24);
    printf("group   : |C_S6(rev)|=48 -> 24 induced pair-perms -> %d distinct on this run's %u pairs%s\n",
           geff, mn, geff_ok ? "" : "  *** expected 24 for full-31 ***");

    /* solve.c's reported per-layer masses (optional run.out) */
    char (*rm)[48] = NULL; int n_rm = 0;
    if (run_out) {
        rm = calloc(32, 48);
        if (!rm) { printf("*** FAIL: OOM mass table\n"); return 1; }
        n_rm = lc_parse_masses(run_out, mn, rm);
        if (n_rm < 0) { printf("*** FAIL: cannot %s run log %s\n", n_rm == -1 ? "open" : "use", run_out); free(rm); return 1; }
        printf("run log : parsed %d per-layer mass line(s) from %s\n", n_rm, run_out);
    }
    printf("----------------------------------------------------------------------\n");

    /* Per-layer eviction resume (env LC_RESUME=FILE, opt-in; Spot-host runs).
     * Each layer that streams CLEAN is appended to FILE (k, nm, ne, codec,
     * Σval, mass — exact decimal strings, plus an FNV-1a hash of that record
     * text since V2, 2026-09-03); on restart those layers are replayed from
     * the record instead of re-read, so the worst-case loss from an eviction
     * is one layer. The PER-LAYER lines of a straight-through run and a
     * resumed run are byte-identical (the g-build GA9 invariant); the FINAL
     * label is NOT — it states how many layers were re-derived in this run
     * and how many were replayed (LAYERS_REDERIVED= / LAYERS_REPLAYED=), so a
     * resumed run cannot attest "re-derived at every layer" (Codex V2-F59 #2:
     * a record with its mass edited to 999 replayed and the label still read
     * "re-derived at every layer", rc 0). The header pins n + pl_hash (+ start_exit + b0 since V3, G5b): a
     * resume file from another run is REFUSED (a finding, not silently
     * ignored); a row failing its hash REFUSES the whole resume, as the IE
     * checkpoint has since Q-286; a V1 file (no hashes) fails the header
     * compare. Failing layers are never recorded. */
    const char *rf_path = getenv("LC_RESUME");
    FILE *rf = NULL;
    int rk_got[32]; uint64_t rk_nm[32], rk_ne[32], rk_dom[32];   /* rk_dom: TODO-1, V4 rows */
    static char rk_codec[32][4], rk_grand[32][64], rk_mass[32][64];
    for (int k = 0; k < 32; k++) rk_got[k] = 0;
    if (rf_path) {
        FILE *in = fopen(rf_path, "r");
        if (in) {
            char line[512]; uint32_t hn = 0, hse = 0; unsigned long long hh = 0; int hdr_ok = 0, hb[5] = {0, 0, 0, 0, 0};
            int got_line = fgets(line, sizeof line, in) != NULL;
            if (got_line &&   /* G5b (Codex F12-006#1): V3 pins start_exit and the budget b0 too; V4 (TODO-1) is V3 + a dom= row field */
                sscanf(line, "LC_RESUME_V4 n=%u pl_hash=%llx se=%u b0=%d,%d,%d,%d,%d", &hn, &hh, &hse, &hb[0], &hb[1], &hb[2], &hb[3], &hb[4]) == 8 &&
                hn == mn && hh == (unsigned long long)m_plhash && hse == mse && memcmp(hb, b0v, sizeof hb) == 0) hdr_ok = 1;
            if (!hdr_ok && got_line && strncmp(line, "LC_RESUME_V3 ", 13) == 0) {
                /* TODO-1 (2026-11-10): a V3 record has no per-row placed-pair count, so its replayed layers could not
                 * enter LAST_IN_PLACED_PAIR_REPLAYED=. Refused by name, never silently re-read or half-replayed. */
                printf("*** FAIL: LC_RESUME file %s is an LC_RESUME_V3 record (written before the placed-pair\n"
                       "          membership count); this binary writes and reads LC_RESUME_V4 only. Delete the file\n"
                       "          (or point LC_RESUME at a new path) to re-derive every layer from bytes\n", rf_path);
                printf("LC_RESUME=OLD_VERSION\n"); LC_RESUME_OLD_SEEN = 1;
                fclose(in); return 1;
            }
            if (!hdr_ok) {
                printf("*** FAIL: LC_RESUME file %s does not match this run (n/pl_hash/start_exit/b0 header;\n"
                       "          a V1, V2 or V3 file (no row hashes, no budget, or no placed-pair count) is refused)\n",
                       rf_path);
                fclose(in); return 1;
            }
            int rows_bad = 0;
            while (fgets(line, sizeof line, in)) {
                int k; unsigned long long lnm, lne, lh, ldom; char cod[4], gd[64], md[64];
                if (sscanf(line, "k=%d nm=%llu ne=%llu codec=%3s grand=%63s mass=%63s dom=%llu h=%llx",
                           &k, &lnm, &lne, cod, gd, md, &ldom, &lh) == 8 && k >= 0 && k < 32) {
                    char rec[256];
                    snprintf(rec, sizeof rec, "k=%d nm=%llu ne=%llu codec=%s grand=%s mass=%s dom=%llu",
                             k, lnm, lne, cod, gd, md, ldom);
                    if (lh != lc_rec_hash(rec) || ldom != lne) { rows_bad++; continue; }   /* TODO-1: a clean row tested every entry */
                    rk_got[k] = 1; rk_nm[k] = lnm; rk_ne[k] = lne; rk_dom[k] = ldom;
                    snprintf(rk_codec[k], 4, "%s", cod);
                    snprintf(rk_grand[k], 64, "%s", gd);
                    snprintf(rk_mass[k], 64, "%s", md);
                }
            }
            fclose(in);
            if (rows_bad) {
                printf("*** FAIL: %d corrupted LC_RESUME row(s) in %s — refusing to resume;\n"
                       "          delete the file to re-derive every layer from bytes\n",
                       rows_bad, rf_path);
                printf("LC_RESUME=CORRUPT\n");
                return 1;
            }
        }
        rf = fopen(rf_path, "a");
        if (!rf) { printf("*** FAIL: cannot open LC_RESUME file %s for append\n", rf_path); return 1; }
        if (ftell(rf) == 0) {
            fprintf(rf, "LC_RESUME_V4 n=%u pl_hash=%016llx se=%u b0=%d,%d,%d,%d,%d\n", mn, (unsigned long long)m_plhash, mse, b0v[0], b0v[1], b0v[2], b0v[3], b0v[4]);
            if (fflush(rf) != 0 || fsync(fileno(rf)) != 0) { printf("*** FAIL: cannot write the LC_RESUME header to %s\n", rf_path); fclose(rf); return 1; }   /* G6 F04-009#7 */
        }
    }

    int hi = last_k; if (maxk < hi) hi = maxk;
    int fails = !plhash_ok + !kw_ok + !geff_ok, checked = 0, replayed = 0, absent = 0;
    uint64_t dom_chk_sum = 0, dom_bad_sum = 0, dom_rep_sum = 0, dom_ne_ok = 0;   /* TODO-1 counted lines */
    /* COMPLETENESS CONTRACT (Codex KCV R5, triaged by Fable, 2026-09-29). An absent
     * layer file is skipped, because a rolling-window build prunes old layers, so
     * without a flag rc 0 can mean "every PRESENT layer checked", not "every layer
     * checked". LAYERS_ABSENT= is now always printed, and LC_LAYERS_COMPLETE=1 turns
     * the skip into a failure: every layer 0..min(last_complete_k, max_layer) must be
     * present, and, when a run log is given, every checked layer k >= 1 must have its
     * mass line compared. A proof cell that says "every layer" must bind
     * LAYERS_REDERIVED=, LAYERS_ABSENT=0 and this mode, not rc 0 alone. */
    const char *lcc = getenv("LC_LAYERS_COMPLETE");
    int want_complete = (lcc && strcmp(lcc, "1") == 0);
    u192 finalgrand = {{0,0,0}}; int saw_final = 0;
    u192 lmass[32]; int lgot[32];
    for (int k = 0; k < 32; k++) lgot[k] = 0;
    for (int k = 0; k <= hi && k < 32; k++) {
        char p[1024]; snprintf(p,sizeof p,"%s/f1c5_layer_%02d.bin",dir,k);
        FILE *t = fopen(p,"rb");
        if (!t) {                                         /* rolling window may have pruned it */
            absent++;
            if (want_complete) printf("  k=%2d  *** FAIL: layer file absent (LC_LAYERS_COMPLETE=1)\n", k);
            continue;
        }
        fclose(t);
        int is_final = (k == (int)mn);
        if (rk_got[k]) {   /* replay a recorded clean layer: REPLAYED, not re-derived (counted in LAYERS_REPLAYED=) */
            printf("  k=%2d  nm=%-9llu ne=%-13llu %s  Σval=%s  mass=%s\n", k,
                   (unsigned long long)rk_nm[k], (unsigned long long)rk_ne[k],
                   rk_codec[k], rk_grand[k], rk_mass[k]);
            fflush(stdout);
            if (cfg)
                printf("[scan] k=%2d riders skipped (layer replayed from LC_RESUME record, not re-read)\n", k);
            lmass[k] = u192_dec(rk_mass[k]); lgot[k] = 1; checked++; replayed++; dom_rep_sum += rk_dom[k];
            if (is_final) { finalgrand = u192_dec(rk_grand[k]); saw_final = 1; }
            continue;
        }
        u192 g, ms; uint64_t onm = 0, one = 0; int ov2 = 0;
        LC_DOM_CHK = 0; LC_DOM_BAD = 0;   /* TODO-1: set by the reader only for a fully streamed layer */
        int r = cfg
              ? lcs_scan_layer(dir, k, mn, mse, m_plhash, b0v, is_final,
                               rp, geff, &g, &ms, &onm, &one, &ov2, cfg, &riders)
              : lc_check_layer(dir, k, mn, mse, m_plhash, b0v, is_final,
                               rp, geff, &g, &ms, &onm, &one, &ov2);
        fails += r; checked++;
        dom_bad_sum += LC_DOM_BAD;
        if (!r) { dom_chk_sum += LC_DOM_CHK; dom_ne_ok += one;
            char gd[64], md[64]; u192_print(g, gd); u192_print(ms, md);
            printf("  k=%2d  nm=%-9llu ne=%-13llu %s  Σval=%s  mass=%s\n", k,
                   (unsigned long long)onm, (unsigned long long)one, ov2?"v2":"v1", gd, md);
            fflush(stdout);
            if (cfg && riders.census_got[k]) {
                printf("[scan] k=%2d census nm=%llu raw=%llu |", k,
                       (unsigned long long)onm, (unsigned long long)riders.census_raw[k]);
                for (int s = 1; s <= 24; s++)
                    if (riders.census[k][s])
                        printf(" %d:%llu", s, (unsigned long long)riders.census[k][s]);
                printf("\n");
            }
            if (cfg && riders.t6_got[k]) {
                uint64_t tn = 0; u192 tv = {{0,0,0}}; int tovf = 0;
                for (int l = 0; l < 64; l++) {
                    tn += riders.t6_n[k][l];
                    if (u192_add(&tv, riders.t6_v[k][l])) tovf = 1;
                }
                char tvs[64]; u192_print(tv, tvs);
                printf("[scan] k=%2d t6stub(last-marginal; STUB, not QL-6) Σn=%llu Σv=%s"
                       " self-check(Σn==ne,Σv==Σval)=%s n[0..63]=", k,
                       (unsigned long long)tn, tvs,
                       (!tovf && tn == one && u192_eq(tv, g)) ? "ok" : "*MISMATCH*");
                for (int l = 0; l < 64; l++)
                    printf("%s%llu", l ? "," : "", (unsigned long long)riders.t6_n[k][l]);
                printf("\n");
            }
            if (cfg) fflush(stdout);
            lmass[k] = ms; lgot[k] = 1;
            if (rf) {
                char rec[256];
                snprintf(rec, sizeof rec, "k=%d nm=%llu ne=%llu codec=%s grand=%s mass=%s dom=%llu",
                         k, (unsigned long long)onm, (unsigned long long)one,
                         ov2?"v2":"v1", gd, md, (unsigned long long)LC_DOM_CHK);
                fprintf(rf, "%s h=%016llx\n", rec, (unsigned long long)lc_rec_hash(rec));
                if (fflush(rf) != 0 || fsync(fileno(rf)) != 0 || ferror(rf)) { printf("*** FAIL: an LC_RESUME row could not be written or fsynced; refusing to report a resumable record\n"); fclose(rf); return 1; }   /* G6 F04-009#7 */
            }
        }
        if (is_final && !r) { finalgrand = g; saw_final = 1; }
    }
    if (rf && fclose(rf) != 0) { printf("*** FAIL: closing the LC_RESUME file failed\n"); return 1; }

    /* orbit-weighted mass vs the run log (§Reading recipe steps 5-6) — the
     * independent full-scale re-derivation of every layer's reported mass. */
    printf("----------------------------------------------------------------------\n");
    printf("  k | orbit-weighted mass (from layer bytes)     | solve.c reported (run.out)                 | match\n");
    printf("----+--------------------------------------------+--------------------------------------------+------\n");
    int mass_cmp = 0, mass_mism = 0;
    for (int k = 0; k < 32; k++) {
        if (!lgot[k]) continue;
        char got[64]; u192_print(lmass[k], got);
        const char *want = (rm && rm[k][0]) ? rm[k] : NULL;
        int ok = want && strcmp(got, want) == 0;
        if (want) { mass_cmp++; if (!ok) mass_mism++; }
        printf(" %2d | %-42s | %-42s | %s\n", k, got, want ? want : "(absent)",
               want ? (ok ? "  ok" : " *FAIL*") : " n/a");
    }
    if (mass_mism) fails += mass_mism;
    /* Census (sibling of the plain-DP V2-F59 #4 shape, 2026-08-30): when a run
     * log is explicitly supplied, zero executed comparisons must be a failure,
     * not a table of "n/a" rows under a passing verdict. */
    if (rm) {
        printf("census   : run log supplied — masses COMPARED at %d of %d present layer(s)\n",
               mass_cmp, checked);
        printf("MASSES_COMPARED=%d\n", mass_cmp);
        if (mass_cmp == 0 && checked > 0) {
            printf("*** FAIL: run log %s was given but ZERO layer masses were compared — no\n"
                   "          parseable mass line matches any present layer; nothing was\n"
                   "          cross-checked against the log\n", run_out);
            fails++;
        }
    }
    if (checked == 0) {
        printf("*** FAIL: ZERO layer files evaluated — nothing was verified\n");
        fails++;
    } else if (replayed == checked) {
        printf("*** FAIL: every one of the %d present layer(s) was REPLAYED from the LC_RESUME\n"
               "          record — this run re-derived nothing from layer bytes; delete the\n"
               "          record (or run without LC_RESUME) to attest from scratch\n", checked);
        fails++;
    }
    printf("LAYERS_REDERIVED=%d\n", checked - replayed);
    printf("LAYERS_REPLAYED=%d\n", replayed);
    printf("LAYERS_ABSENT=%d\n", absent);
    /* TODO-1 (Q-902): the placed-pair membership of every entry's `last`, as counted lines. CHECKED = entries
     * re-derived from bytes in this run whose last was tested; REPLAYED = entries of LC_RESUME_V4 rows (tested
     * by the run that wrote them, asserted here); NOT_IN = entries that failed (each also FAILs its layer). */
    printf("LAST_IN_PLACED_PAIR_CHECKED=%llu\n", (unsigned long long)dom_chk_sum);
    printf("LAST_IN_PLACED_PAIR_REPLAYED=%llu\n", (unsigned long long)dom_rep_sum);
    printf("LAST_NOT_IN_PLACED_PAIR=%llu\n", (unsigned long long)dom_bad_sum);
    LC_RUN_DOM_CHK = dom_chk_sum; LC_RUN_DOM_BAD = dom_bad_sum;
    if (dom_chk_sum != dom_ne_ok) {
        printf("*** FAIL: placed-pair membership tested on %llu entries of the %llu in clean re-derived layers\n",
               (unsigned long long)dom_chk_sum, (unsigned long long)dom_ne_ok);
        fails++;
    }
    if (want_complete) {
        int mass_missing = 0;                   /* checked layers k >= 1 with no mass compared */
        if (rm) for (int k = 1; k < 32; k++) if (lgot[k] && !rm[k][0]) mass_missing++;
        printf("LAYERS_COMPLETE_MODE=1\n"); if (last_k != (int)mn) { printf("*** FAIL: LC_LAYERS_COMPLETE=1 but the manifest under test says last_complete_k=%d, not n=%u: that field belongs to\n          the ladder being checked, so a complete ladder must name its own last layer n\n", last_k, mn); fails++; }   /* Q-1344 (Fable verify review 1, P2-2) */
        if (absent != 0 || checked != hi + 1) {
            printf("*** FAIL: LC_LAYERS_COMPLETE=1 but %d of the %d layer(s) in 0..%d are absent\n"
                   "          (%d checked) — the ladder is not complete in the requested range\n",
                   absent, hi + 1, hi, checked);
            fails++;
        }
        if (rm && mass_missing) {
            printf("*** FAIL: LC_LAYERS_COMPLETE=1 and a run log was given, but %d checked layer(s)\n"
                   "          k >= 1 have no mass line in it — their masses were not compared\n",
                   mass_missing);
            fails++;
        }
    }
    if (rm) free(rm);

    printf("======================================================================\n");
    if (saw_final) {
        char g[64]; u192_print(finalgrand, g);
        printf("FINAL LAYER Σvalues = %s\n", g);
        if (mn == 31) {          /* the published count + divisibility gates are full-31 facts */
            u192 pub = u192_dec(LC_PUBLISHED_COUNT);
            int cnt_ok = u192_eq(finalgrand, pub), mod_ok = (u192_mod(finalgrand,24)==0);
            /* 2026-10-02 (Q-946, C-4): the order-48 lift acts freely on orientation-explicit
             * sequences (TR-5 §4), so 48 | N is the gate the space affords; mod 24 is kept as
             * the printed line the documentation quotes (48 | N implies it). */
            int mod48_ok = (u192_mod(finalgrand,48)==0);
            printf("  vs published |C1∩C2∩C4∩C5| = %s   %s\n", LC_PUBLISHED_COUNT,
                   cnt_ok ? "MATCH" : "*** MISMATCH ***");
            printf("  mod 24 = %u   %s (TR-5 free action)\n", u192_mod(finalgrand,24),
                   mod_ok ? "ok" : "*** FAIL ***");
            printf("  mod 48 = %u   %s (TR-5 §4 order-48 free action on oriented sequences)\n",
                   u192_mod(finalgrand,48), mod48_ok ? "ok" : "*** FAIL ***");
            if (!cnt_ok || !mod_ok || !mod48_ok) fails++;
        }
    } else {
        printf("NOTE: final layer k=%u not present (run incomplete or window-pruned) —\n"
               "      the end-to-end published-count check did not fire.\n", mn);
    }
    if (fails==0 && replayed==0)
        printf("RESULT: %d layer file(s) internally consistent; headers, pl_hash, layout,\n"
               "        per-entry keys/rids/values, sum invariant, and mask canonicity all\n"
               "        hold; orbit-weighted mass re-derived at every layer%s%s.\n",
               checked,
               mass_cmp ? " and it matches the run log at every compared layer" : "",
               (saw_final && mn==31) ? ", and the final layer sums to the published count" : "");
    else if (fails==0)
        printf("RESULT: %d layer file(s) consistent — %d RE-DERIVED from bytes in this run\n"
               "        (headers, pl_hash, layout, per-entry keys/rids/values, sum invariant,\n"
               "        mask canonicity, orbit-weighted mass), %d REPLAYED from the LC_RESUME\n"
               "        record of a prior run (asserted, NOT re-read here)%s%s.\n",
               checked, checked - replayed, replayed,
               mass_cmp ? "; masses match the run log at every compared layer" : "",
               (saw_final && mn==31) ? "; the final layer sums to the published count" : "");
    else
        printf("RESULT: *** %d FAILURE(S) *** — a finding. Report it; do not patch around it.\n", fails);
    printf("======================================================================\n");
    if (cfg) {   /* rider summary — informational; never changes the exit code */
        int cgot = 0;
        for (int k = 0; k < 32; k++) cgot += riders.census_got[k];
        printf("[scan] census (T7/BL-7): %d layer(s) scanned, per-layer lines above; orbit-size\n", cgot);
        printf("[scan]   divisibility and layer-0/final shapes are enforced by the main checks.\n");
        printf("[scan] NOTE: rider outputs are measurements-in-passing, not attestations; the\n");
        printf("[scan]       attestation surface is exactly the unprefixed output, which is\n");
        printf("[scan]       byte-identical to --check-layers by the scan identity contract.\n");
    }
    return fails ? 1 : 0;
}

static int lc_check_layers(const char *dir, int maxk, const char *run_out) {
    return lc_check_layers_impl(dir, maxk, run_out, NULL);
}

/* ---- self-test: synthesize spec-valid v1 + v2 fixtures, then check them ---- */
static void lc_wr(FILE *f, const void *p, size_t n){ fwrite(p,1,n,f); }
static int lc_selftest(void) {
    printf("verify.c --check-layers-selftest : synthesize v1+v2 fixtures and read them back\n");
    const char *g6v_mkdtemp(char *, size_t, const char *); void g6v_rmtree(const char *); char g6_d1[96]; const char *dir = g6v_mkdtemp(g6_d1, sizeof g6_d1, "lc_selftest_dir"); if (!dir) return 1;   /* G6 F04-009#8: a private directory per invocation (two concurrent runs shared one fixed name) */
    char cmd[256]; snprintf(cmd,sizeof cmd,"rm -rf %s && mkdir -p %s",dir,dir); if(system(cmd)){}
    /* toy instance: n=2, start_exit=0, b0=(1,1,0,0,0) => rad=(1,2,4,4,4), R=4.
     * layer k=1 (rid digit-sum must == 1): two masks {mask1,mask2}, entries with rid∈{1,2}. */
    uint32_t n=2, se=0, pl[2]={1,2}; int b0v[5]={1,1,0,0,0};
    uint32_t rad[5],R; lc_radix(b0v,rad,&R);            /* rad=(1,2,4,4,4) R=4 */
    uint64_t plhash = lc_pl_hash(n,se,pl);
    /* two masks, entries: mask A -> [(last=17,rid=1)], mask B -> [(last=23,rid=1),(last=58,rid=2)].
     * Each `last` is an exit hexagram of the pair its mask selects (the stored-last domain,
     * F1C5_LAYER_FORMAT.md, guarded since 2026-10-03): bit 0 = pl[0] = KW pair 1 = {17,34},
     * bit 1 = pl[1] = KW pair 2 = {23,58}. Until 2026-10-17 (batch FT3j, Codex gpt-6-astra
     * F12-014#2) these were last = 5, 7, 9 -- outside both pairs -- so the guard rejected this
     * positive fixture and LCSELFTEST_RESULT printed FAIL; nothing ran the selftest. */
    uint32_t masks[2]={0x1,0x2}; uint64_t off[3]={0,1,3}, nm=2, ne=3;
    uint32_t keys[3]={ (17u<<16)|1u, (23u<<16)|1u, (58u<<16)|2u };
    u192 vals[3]={ {{7,0,0}}, {{11,0,0}}, {{13,0,0}} };   /* nonzero; digit-sums: rid1->1, rid2->1 (2/rad? see) */
    /* rid=1: digits over rad(1,2,4,4,4): c4..c0 => 1/4=0..; 1/1(c0)=1 => sum1 ✓. rid=2: 2/2(c1)=1 =>sum1 ✓ */
    unsigned char hd[72]; memset(hd,0,72);
    #define PUT(mag,ver,pADval) do{ memcpy(hd,mag,8); uint32_t v=ver; memcpy(hd+8,&v,4); \
        memcpy(hd+12,&n,4); uint32_t kk=1; memcpy(hd+16,&kk,4); memcpy(hd+20,&se,4); \
        memcpy(hd+24,&plhash,8); memcpy(hd+32,&nm,8); memcpy(hd+40,&ne,8); \
        for(int c=0;c<5;c++){uint32_t t=(uint32_t)b0v[c]; memcpy(hd+48+4*c,&t,4);} \
        uint32_t pd=pADval; memcpy(hd+68,&pd,4);}while(0)

    /* --- v1 file: f1c5_layer_01.bin (raw) --- */
    char path[512];
    PUT("F1C5LAY1",1,0);
    snprintf(path,sizeof path,"%s/f1c5_layer_01.bin",dir); FILE *f=fopen(path,"wb");
    lc_wr(f,hd,72); lc_wr(f,masks,nm*4); lc_wr(f,off,(nm+1)*8);
    lc_wr(f,keys,ne*4); for(uint64_t i=0;i<ne;i++) lc_wr(f,&vals[i],24); fclose(f);

    /* also a spec-valid layer-0 and a manifest so the driver runs end to end */
    { unsigned char h0[72]; memset(h0,0,72); memcpy(h0,"F1C5LAY1",8);
      uint32_t v=1; memcpy(h0+8,&v,4); memcpy(h0+12,&n,4); uint32_t z=0; memcpy(h0+16,&z,4);
      memcpy(h0+20,&se,4); memcpy(h0+24,&plhash,8); uint64_t one=1; memcpy(h0+32,&one,8); memcpy(h0+40,&one,8);
      for(int c=0;c<5;c++){uint32_t t=(uint32_t)b0v[c];memcpy(h0+48+4*c,&t,4);}
      uint32_t m0=0; uint64_t o0[2]={0,1}; uint32_t k0=(se<<16); u192 val1={{1,0,0}};
      snprintf(path,sizeof path,"%s/f1c5_layer_00.bin",dir); FILE *g=fopen(path,"wb");
      lc_wr(g,h0,72); lc_wr(g,&m0,4); lc_wr(g,o0,16); lc_wr(g,&k0,4); lc_wr(g,&val1,24); fclose(g); }
    snprintf(path,sizeof path,"%s/f1c5_manifest.txt",dir); FILE *mf=fopen(path,"w");
    fprintf(mf,"f1c5_manifest_v1\nn=%u\nstart_exit=%u\npl=1,2\npl_hash=%016llx\nb0=1,1,0,0,0\nlast_complete_k=1\n",
            n,se,(unsigned long long)plhash); fclose(mf);

    printf("\n[1] valid v1 fixture:\n");
    int r1 = lc_check_layers(dir, 31, NULL);

    /* --- overwrite layer 1 with a v2 file (same logical content) --- */
    uint32_t BLK=2; uint64_t nblk=(ne+BLK-1)/BLK;   /* =2 blocks: [0,2),[2,3) */
    PUT("F1C5LAY2",2,BLK);
    /* compress each block's keys(4*bn) and vals(24*bn) */
    unsigned char zk[2][256], zv[2][256]; uLongf zkl[2],zvl[2]; uint64_t kidx[3]={0}, vidx[3]={0};
    for(uint64_t b=0;b<nblk;b++){ uint64_t bs=b*BLK, bn=(bs+BLK<=ne)?BLK:ne-bs;
        uint32_t kk[2]; unsigned char vv[2*24]; for(uint64_t j=0;j<bn;j++){ kk[j]=keys[bs+j]; memcpy(vv+j*24,&vals[bs+j],24);}
        zkl[b]=sizeof zk[b]; compress2(zk[b],&zkl[b],(Bytef*)kk,bn*4,6);
        zvl[b]=sizeof zv[b]; compress2(zv[b],&zvl[b],(Bytef*)vv,bn*24,6);
        kidx[b+1]=kidx[b]+zkl[b]; vidx[b+1]=vidx[b]+zvl[b]; }
    snprintf(path,sizeof path,"%s/f1c5_layer_01.bin",dir); f=fopen(path,"wb");
    lc_wr(f,hd,72); lc_wr(f,masks,nm*4); lc_wr(f,off,(nm+1)*8);
    lc_wr(f,kidx,(nblk+1)*8); lc_wr(f,vidx,(nblk+1)*8);
    for(uint64_t b=0;b<nblk;b++) lc_wr(f,zk[b],zkl[b]);
    for(uint64_t b=0;b<nblk;b++) lc_wr(f,zv[b],zvl[b]);
    fclose(f);
    printf("\n[2] valid v2 fixture (same content, per-block zlib):\n");
    int r2 = lc_check_layers(dir, 31, NULL);

    /* --- corruption: zero a value in the v2 file's last value block; must FAIL --- */
    snprintf(path,sizeof path,"%s/f1c5_layer_01.bin",dir);
    /* rebuild v2 with vals[2] set to zero (sum-invariant/nonzero check must catch) */
    u192 badvals[3]; memcpy(badvals,vals,sizeof vals); badvals[2]=(u192){{0,0,0}};
    for(uint64_t b=0;b<nblk;b++){ uint64_t bs=b*BLK, bn=(bs+BLK<=ne)?BLK:ne-bs;
        unsigned char vv[2*24]; for(uint64_t j=0;j<bn;j++) memcpy(vv+j*24,&badvals[bs+j],24);
        zvl[b]=sizeof zv[b]; compress2(zv[b],&zvl[b],(Bytef*)vv,bn*24,6);
        vidx[b+1]=vidx[b]+zvl[b]; }
    f=fopen(path,"wb"); lc_wr(f,hd,72); lc_wr(f,masks,nm*4); lc_wr(f,off,(nm+1)*8);
    lc_wr(f,kidx,(nblk+1)*8); lc_wr(f,vidx,(nblk+1)*8);
    for(uint64_t b=0;b<nblk;b++) lc_wr(f,zk[b],zkl[b]);
    for(uint64_t b=0;b<nblk;b++) lc_wr(f,zv[b],zvl[b]);
    fclose(f);
    printf("\n[3] corrupted v2 fixture (a value zeroed) — MUST be rejected:\n");
    int r3 = lc_check_layers(dir, 31, NULL);

    /* ---- LAYOUT legs (2026-09-03, Codex V2-F59 #5): rebuild the VALID v2 file, then
     * mutate only the layout — content stays byte-for-byte spec-valid. ---- */
    for(uint64_t b=0;b<nblk;b++){ uint64_t bs=b*BLK, bn=(bs+BLK<=ne)?BLK:ne-bs;
        unsigned char vv[2*24]; for(uint64_t j=0;j<bn;j++) memcpy(vv+j*24,&vals[bs+j],24);
        zvl[b]=sizeof zv[b]; compress2(zv[b],&zvl[b],(Bytef*)vv,bn*24,6);
        vidx[b+1]=vidx[b]+zvl[b]; }
    #define WRITE_V2(kidx_,extra_) do{ f=fopen(path,"wb"); lc_wr(f,hd,72); lc_wr(f,masks,nm*4); \
        lc_wr(f,off,(nm+1)*8); lc_wr(f,kidx_,(nblk+1)*8); lc_wr(f,vidx,(nblk+1)*8); \
        for(uint64_t b=0;b<nblk;b++) lc_wr(f,zk[b],zkl[b]); \
        for(uint64_t b=0;b<nblk;b++) lc_wr(f,zv[b],zvl[b]); \
        if(extra_){ unsigned char z_=0; lc_wr(f,&z_,1); } fclose(f);}while(0)
    WRITE_V2(kidx,1);
    printf("\n[8] valid v2 fixture with ONE trailing byte appended (spec: exact size\n"
           "    kblk_base+kidx[nblk]+vidx[nblk]) — MUST be rejected (was byte-identical PASS):\n");
    int r8 = lc_check_layers(dir, 31, NULL);
    { uint64_t kbad[3]={0,0,0}; kbad[1]=kidx[2]+1; kbad[2]=kidx[2];   /* kidx[1] > kidx[2] */
      WRITE_V2(kbad,0); }
    printf("\n[9] v2 fixture with NON-MONOTONE kidx (kidx[1] > kidx[2]; block-1 length\n"   /* G6 FV-G23-K OOS 6150: it is block 1 (kidx[2]-kidx[1]) that underflows */
           "    underflows) — MUST be rejected AS A SPEC VIOLATION, not a generic short read:\n");
    int r9 = lc_check_layers(dir, 31, NULL);
    WRITE_V2(kidx,0);                                    /* leave the fixture valid */
    #undef WRITE_V2

    /* ---- ROOT-CONTENT legs (2026-09-24, Codex V3A-137#3): layer 0 keeps its SHAPE
     * {mask 0, 1 entry} and passes every per-entry leg (last<64, rid 0 = digit-sum 0,
     * value nonzero); only the promised CONTENT is wrong. Before LC_ROOT_CHECK both
     * files PASSED. Each leg mutates one field of the valid layer 0 used by [1]/[2]. */
    #define WRITE_L0(key_,v0_) do{ unsigned char h0[72]; memset(h0,0,72); memcpy(h0,"F1C5LAY1",8); \
      uint32_t v_=1; memcpy(h0+8,&v_,4); memcpy(h0+12,&n,4); uint32_t z_=0; memcpy(h0+16,&z_,4); \
      memcpy(h0+20,&se,4); memcpy(h0+24,&plhash,8); uint64_t one_=1; memcpy(h0+32,&one_,8); memcpy(h0+40,&one_,8); \
      for(int c=0;c<5;c++){uint32_t t_=(uint32_t)b0v[c];memcpy(h0+48+4*c,&t_,4);} \
      uint32_t m0_=0; uint64_t o0_[2]={0,1}; uint32_t k0_=(key_); u192 val_={{(v0_),0,0}}; \
      snprintf(path,sizeof path,"%s/f1c5_layer_00.bin",dir); FILE *g_=fopen(path,"wb"); \
      lc_wr(g_,h0,72); lc_wr(g_,&m0_,4); lc_wr(g_,o0_,16); lc_wr(g_,&k0_,4); lc_wr(g_,&val_,24); fclose(g_); }while(0)
    WRITE_L0(se<<16, 2);
    printf("\n[12] layer 0 with root VALUE 2 (spec: value 1; shape and per-entry legs all\n"
           "     hold) — MUST be rejected (was PASS before 2026-09-24):\n");
    int r12 = lc_check_layers(dir, 31, NULL);
    /* Since the stored-last guard (2026-10-03) a layer-0 key (start_exit+1)<<16 is also
     * outside the layer-0 domain {start_exit}; that guard fires first and names layer 0
     * ("k= 0 ... (layer 0: the start exit)"), so LC_ROOT_CHECK (gated on !fail) stays quiet.
     * Either way the root is rejected, which is what this leg asserts. */
    WRITE_L0((se+1)<<16, 1);
    printf("\n[13] layer 0 with root KEY (start_exit+1)<<16 (spec: start_exit<<16; last=1 < 64,\n"
           "     rid 0) — MUST be rejected (was PASS before 2026-09-24):\n");
    int r13 = lc_check_layers(dir, 31, NULL);
    WRITE_L0(se<<16, 1);                                 /* leave the fixture valid */
    printf("\n[14] layer 0 restored to {key start_exit<<16, value 1} — must PASS again\n"
           "     (positive control: [12]/[13] fail on the root, not on a fixture artefact):\n");
    int r14 = lc_check_layers(dir, 31, NULL);
    #undef WRITE_L0

    /* ---- STORED-LAST leg (2026-10-17, batch FT3j, Codex gpt-6-astra F12-014#2): the v1
     * layer 1 of [1] with mask A's entry at last = 5 -- the value the positive fixture carried
     * until today -- outside pair {17,34}. Every other per-entry leg holds (rid 1, digit sum
     * 1, nonzero value, ascending), so only the stored-last domain guard can reject it. This
     * is the leg the selftest lacked: with the guard disabled it PASSES. ---- */
    PUT("F1C5LAY1",1,0);
    { uint32_t kbad[3]={ (5u<<16)|1u, keys[1], keys[2] };
      snprintf(path,sizeof path,"%s/f1c5_layer_01.bin",dir); f=fopen(path,"wb");
      lc_wr(f,hd,72); lc_wr(f,masks,nm*4); lc_wr(f,off,(nm+1)*8);
      lc_wr(f,kbad,ne*4); for(uint64_t i=0;i<ne;i++) lc_wr(f,&vals[i],24); fclose(f); }
    printf("\n[15] v1 layer 1 with one entry at last=5, outside its mask's pair {17,34} (spec:\n"
           "     last is an element of a pair its mask selects) — MUST be rejected:\n");
    int r15 = lc_check_layers(dir, 31, NULL);
    int r15n = (r15 != 0 && LC_RUN_DOM_BAD == 1);   /* TODO-1: the counted line names exactly that one entry */

    /* ---- TODO-1 legs (Q-902, 2026-11-10): the placed-pair membership COUNT. [16] restores the valid
     * layer 1 and requires LAST_IN_PLACED_PAIR_CHECKED = every entry (layer 0: 1, layer 1: 3) with zero
     * outside; [17] switches the membership test OFF on that same valid fixture -- the per-entry legs all
     * still hold, so before the count gate the run PASSED with the check silently skipped -- and must FAIL;
     * [18] an LC_RESUME_V3 record (the format before the count) must be REFUSED by name. ---- */
    snprintf(path,sizeof path,"%s/f1c5_layer_01.bin",dir); f=fopen(path,"wb");
    lc_wr(f,hd,72); lc_wr(f,masks,nm*4); lc_wr(f,off,(nm+1)*8);
    lc_wr(f,keys,ne*4); for(uint64_t i=0;i<ne;i++) lc_wr(f,&vals[i],24); fclose(f);
    printf("\n[16] valid v1 fixture again — must PASS with LAST_IN_PLACED_PAIR_CHECKED=4, LAST_NOT_IN_PLACED_PAIR=0:\n");
    int r16 = lc_check_layers(dir, 31, NULL);
    int r16n = (r16 == 0 && LC_RUN_DOM_CHK == 4 && LC_RUN_DOM_BAD == 0);
    printf("\n[17] the same valid fixture with the membership test switched OFF — the count gate MUST reject it:\n");
    LC_DOM_SELFTEST_OFF = 1;
    int r17 = lc_check_layers(dir, 31, NULL);
    LC_DOM_SELFTEST_OFF = 0;
    int r17n = (r17 != 0 && LC_RUN_DOM_CHK == 0);
    { char rpath[512]; snprintf(rpath, sizeof rpath, "%s/v3.lcresume", dir);
      FILE *rv = fopen(rpath, "w");
      if (rv) { fprintf(rv, "LC_RESUME_V3 n=%u pl_hash=%016llx se=%u b0=1,1,0,0,0\n", n, (unsigned long long)plhash, se); fclose(rv); }
      const char *old = getenv("LC_RESUME"); char oldv[512]; int had = old != NULL; if (had) snprintf(oldv, sizeof oldv, "%s", old);
      setenv("LC_RESUME", rpath, 1);
      printf("\n[18] the valid fixture with an LC_RESUME_V3 record — MUST be refused (LC_RESUME=OLD_VERSION):\n");
      LC_RESUME_OLD_SEEN = 0;
      int r18 = lc_check_layers(dir, 31, NULL);
      if (had) setenv("LC_RESUME", oldv, 1); else unsetenv("LC_RESUME");
      rv = fopen(rpath, "r"); char l1[256] = ""; if (rv) { if (!fgets(l1, sizeof l1, rv)) l1[0] = 0; fclose(rv); }
      r18 = (r18 != 0 && LC_RESUME_OLD_SEEN && strncmp(l1, "LC_RESUME_V3 ", 13) == 0);   /* refused BY NAME, and the V3 file left as it was */
      LC_DOM_SELFTEST_R18 = r18; }

    #undef PUT

    /* =====================================================================
     * ORBIT-WEIGHTED MASS fixtures, on a pair set with a NON-TRIVIAL group:
     * pl = {3,7,11} = pair-orbit 3.0 (TR-11 §2). The 24 pair-perms restrict
     * to the full S3 on these three pairs (geff=6), so a single-bit mask has
     * |stab|=2 and orbit 6/2=3 < geff — exactly the stabilizer-weighting case
     * a trivial fixture would never exercise. Hand-derived expectations:
     *   layer 1: canonical mask 001, Σval=10, |stab|=2, orbit 3 -> mass 30
     *   layer 2: canonical mask 011, Σval=5,  |stab|=2, orbit 3 -> mass 15
     *   layer 3: full mask 111,      Σval=11, |stab|=6, orbit 1 -> mass 11
     * ===================================================================== */
    char g6_d2[96]; const char *dir2 = g6v_mkdtemp(g6_d2, sizeof g6_d2, "lc_selftest_dir2"); if (!dir2) return 1;
    snprintf(cmd,sizeof cmd,"rm -rf %s && mkdir -p %s",dir2,dir2); if(system(cmd)){}
    uint32_t n3=3, se3=0, pl3[3]={3,7,11}; int b3[5]={1,1,1,0,0};
    /* rad=(1,2,4,8,8), R=8; digit-sum-k rids: k1 in {1,2,4}, k2 in {3,5,6}, k3={7}=R-1 */
    uint64_t ph3 = lc_pl_hash(n3,se3,pl3);

    /* direct orbit-stabilizer assertions (the group math itself, no files) */
    int gs_ok = derive_pair_perms();
    static uint8_t rp3[24][32]; int geff3 = gs_ok ? lc_restrict_perms(pl3,n3,rp3) : -1;
    int cn = 0; int o_bit0 = geff3>0 ? lc_orbit_of(0x1,rp3,geff3,&cn) : 0; int c_bit0 = cn;
    int o_bit1 = geff3>0 ? lc_orbit_of(0x2,rp3,geff3,&cn) : 0; int c_bit1 = cn;
    int o_full = geff3>0 ? lc_orbit_of(0x7,rp3,geff3,&cn) : 0; int c_full = cn;
    int grp_ok = gs_ok && geff3==6 && o_bit0==3 && c_bit0==1     /* |stab|=2: NON-trivial */
                       && o_bit1==3 && c_bit1==0                 /* 010 not canonical */
                       && o_full==1 && c_full==1;                /* |stab|=geff */
    printf("\n[4] group math on pl={3,7,11} (orbit 3.0): geff=%d (want 6), "
           "orbit(001)=%d canon=%d (want 3,1: |stab|=2), orbit(010)=%d canon=%d (want 3,0), "
           "orbit(111)=%d canon=%d (want 1,1: |stab|=6)  =>  %s\n",
           geff3, o_bit0, c_bit0, o_bit1, c_bit1, o_full, c_full,
           grp_ok ? "ok" : "*** FAIL ***");

    /* v1 layer files 0..3. Stored `last` per mask (domain guard since 2026-10-03): bit 0 =
     * pl[0] = KW pair 3 = {2,16}, bit 1 = pl[1] = KW pair 7 = {4,8}, bit 2 = pl[2] = KW pair
     * 11 = {32,1}. Until 2026-10-17 (FT3j) layer 1 used last 5/6, layer 2 last 1 and layer 3
     * last 9 -- outside their masks' pairs -- so [5] (a positive control) FAILED. */
    unsigned char h3[72];
    #define PUT3(kk_,nm_,ne_) do{ memset(h3,0,72); memcpy(h3,"F1C5LAY1",8); \
        uint32_t v_=1; memcpy(h3+8,&v_,4); memcpy(h3+12,&n3,4); uint32_t k_=kk_; memcpy(h3+16,&k_,4); \
        memcpy(h3+20,&se3,4); memcpy(h3+24,&ph3,8); uint64_t nm64_=nm_, ne64_=ne_; \
        memcpy(h3+32,&nm64_,8); memcpy(h3+40,&ne64_,8); \
        for(int c=0;c<5;c++){uint32_t t_=(uint32_t)b3[c]; memcpy(h3+48+4*c,&t_,4);} }while(0)
    { PUT3(0,1,1); uint32_t m_=0; uint64_t o_[2]={0,1}; uint32_t k_=(se3<<16); u192 v_={{1,0,0}};
      snprintf(path,sizeof path,"%s/f1c5_layer_00.bin",dir2); FILE *g3=fopen(path,"wb");
      lc_wr(g3,h3,72); lc_wr(g3,&m_,4); lc_wr(g3,o_,16); lc_wr(g3,&k_,4); lc_wr(g3,&v_,24); fclose(g3); }
    { PUT3(1,1,2); uint32_t m_=0x1; uint64_t o_[2]={0,2};
      uint32_t ks_[2]={(2u<<16)|1u,(16u<<16)|2u}; u192 vs_[2]={{{7,0,0}},{{3,0,0}}};
      snprintf(path,sizeof path,"%s/f1c5_layer_01.bin",dir2); FILE *g3=fopen(path,"wb");
      lc_wr(g3,h3,72); lc_wr(g3,&m_,4); lc_wr(g3,o_,16); lc_wr(g3,ks_,8);
      for(int i=0;i<2;i++) { lc_wr(g3,&vs_[i],24); } fclose(g3); }
    { PUT3(2,1,1); uint32_t m_=0x3; uint64_t o_[2]={0,1};
      uint32_t k_=(4u<<16)|3u; u192 v_={{5,0,0}};
      snprintf(path,sizeof path,"%s/f1c5_layer_02.bin",dir2); FILE *g3=fopen(path,"wb");
      lc_wr(g3,h3,72); lc_wr(g3,&m_,4); lc_wr(g3,o_,16); lc_wr(g3,&k_,4); lc_wr(g3,&v_,24); fclose(g3); }
    { PUT3(3,1,2); uint32_t m_=0x7; uint64_t o_[2]={0,2};
      uint32_t ks_[2]={(2u<<16)|7u,(8u<<16)|7u}; u192 vs_[2]={{{2,0,0}},{{9,0,0}}};
      snprintf(path,sizeof path,"%s/f1c5_layer_03.bin",dir2); FILE *g3=fopen(path,"wb");
      lc_wr(g3,h3,72); lc_wr(g3,&m_,4); lc_wr(g3,o_,16); lc_wr(g3,ks_,8);
      for(int i=0;i<2;i++) { lc_wr(g3,&vs_[i],24); } fclose(g3); }
    snprintf(path,sizeof path,"%s/f1c5_manifest.txt",dir2); mf=fopen(path,"w");
    fprintf(mf,"f1c5_manifest_v1\nn=%u\nstart_exit=%u\npl=3,7,11\npl_hash=%016llx\nb0=1,1,1,0,0\nlast_complete_k=3\n",
            n3,se3,(unsigned long long)ph3); fclose(mf);
    snprintf(path,sizeof path,"%s/run.out",dir2); mf=fopen(path,"w");
    fprintf(mf,"[f1c5] layer k= 1/3: canonical_masks=1 (of C(3,1)=3) states=2 entries=2 mass=30 elapsed=0.0s\n"
               "[f1c5] layer k= 2/3: canonical_masks=1 (of C(3,2)=3) states=1 entries=1 mass=15 elapsed=0.0s\n"
               "[f1c5] layer k= 3/3: canonical_masks=1 (of C(3,3)=1) states=2 entries=2 mass=11 elapsed=0.0s\n");
    fclose(mf);
    char runout[512]; snprintf(runout,sizeof runout,"%s/run.out",dir2);
    printf("\n[5] orbit-weighted mass fixture (geff=6, |stab|=2 layers) vs its run log — must PASS:\n");
    int r5 = lc_check_layers(dir2, 31, runout);

    /* wrong reported mass (as if orbit weighting were off by the stabilizer) — must FAIL */
    snprintf(path,sizeof path,"%s/run.out",dir2); mf=fopen(path,"w");
    fprintf(mf,"[f1c5] layer k= 1/3: canonical_masks=1 (of C(3,1)=3) states=2 entries=2 mass=60 elapsed=0.0s\n"
               "[f1c5] layer k= 2/3: canonical_masks=1 (of C(3,2)=3) states=1 entries=1 mass=15 elapsed=0.0s\n"
               "[f1c5] layer k= 3/3: canonical_masks=1 (of C(3,3)=1) states=2 entries=2 mass=11 elapsed=0.0s\n");
    fclose(mf);
    printf("\n[6] same fixture vs a run log whose k=1 mass ignores the stabilizer (60 = Σval·geff\n"
           "    instead of Σval·orbit = 30) — the mass compare MUST reject it:\n");
    int r6 = lc_check_layers(dir2, 31, runout);

    /* non-canonical stored mask (010 instead of 001) — canonicity check must FAIL */
    { PUT3(1,1,2); uint32_t m_=0x2; uint64_t o_[2]={0,2};   /* lasts in pair 7 = {4,8}: only canonicity is wrong */
      uint32_t ks_[2]={(4u<<16)|1u,(8u<<16)|2u}; u192 vs_[2]={{{7,0,0}},{{3,0,0}}};
      snprintf(path,sizeof path,"%s/f1c5_layer_01.bin",dir2); FILE *g3=fopen(path,"wb");
      lc_wr(g3,h3,72); lc_wr(g3,&m_,4); lc_wr(g3,o_,16); lc_wr(g3,ks_,8);
      for(int i=0;i<2;i++) { lc_wr(g3,&vs_[i],24); } fclose(g3); }
    printf("\n[7] layer 1 rewritten with NON-CANONICAL mask 010 (min of orbit is 001) — must FAIL:\n");
    int r7 = lc_check_layers(dir2, 31, NULL);
    /* restore a canonical layer 1 so the v1 LAYOUT legs isolate ONE mutation each */
    { PUT3(1,1,2); uint32_t m_=0x1; uint64_t o_[2]={0,2};
      uint32_t ks_[2]={(2u<<16)|1u,(16u<<16)|2u}; u192 vs_[2]={{{7,0,0}},{{3,0,0}}};
      snprintf(path,sizeof path,"%s/f1c5_layer_01.bin",dir2); FILE *g3=fopen(path,"wb");
      lc_wr(g3,h3,72); lc_wr(g3,&m_,4); lc_wr(g3,o_,16); lc_wr(g3,ks_,8);
      for(int i=0;i<2;i++) { lc_wr(g3,&vs_[i],24); } fclose(g3); }
    #define WRITE_L2(padv_,extra_) do{ PUT3(2,1,1); uint32_t p_=padv_; memcpy(h3+68,&p_,4); \
      uint32_t m_=0x3; uint64_t o_[2]={0,1}; uint32_t k_=(4u<<16)|3u; u192 v_={{5,0,0}}; \
      snprintf(path,sizeof path,"%s/f1c5_layer_02.bin",dir2); FILE *g3=fopen(path,"wb"); \
      lc_wr(g3,h3,72); lc_wr(g3,&m_,4); lc_wr(g3,o_,16); lc_wr(g3,&k_,4); lc_wr(g3,&v_,24); \
      if(extra_){ unsigned char z_=0; lc_wr(g3,&z_,1); } fclose(g3); }while(0)
    WRITE_L2(0,1);
    printf("\n[10] v1 layer 2 with ONE trailing byte appended (spec: exact size 80+12nm+28ne)\n"
           "     — must FAIL (was byte-identical PASS):\n");
    int r10 = lc_check_layers(dir2, 31, NULL);
    WRITE_L2(0x5A,0);
    printf("\n[11] v1 layer 2 with pad=0x5A (spec: v1 pad = 0) — must FAIL (was byte-identical PASS):\n");
    int r11 = lc_check_layers(dir2, 31, NULL);
    WRITE_L2(0,0);                                       /* leave the fixture valid */
    #undef WRITE_L2
    #undef PUT3

    printf("\n======================================================================\n");
    int layout_ok = (r8!=0 && r9!=0 && r10!=0 && r11!=0);
    int root_ok = (r12!=0 && r13!=0 && r14==0);
    int ok = (r1==0 && r2==0 && r3!=0 && grp_ok && r5==0 && r6!=0 && r7!=0 && layout_ok && root_ok
              && r15!=0 && r15n && r16n && r17n && LC_DOM_SELFTEST_R18);
    printf("SELFTEST: v1 pass=%s  v2 pass=%s  corruption caught=%s  group-math=%s\n"
           "          nontrivial-stab mass pass=%s  wrong-mass caught=%s  non-canonical caught=%s\n"
           "          layout caught (v2 trailing=%s v2 kidx=%s v1 trailing=%s v1 pad=%s)\n"
           "          root caught (value=%s key=%s; restored pass=%s)  stored-last caught=%s\n"
           "          placed-pair count (one outside=%s all counted=%s check-off caught=%s V3 resume refused=%s)\n"
           "          =>  %s\n",
           r1==0?"Y":"N", r2==0?"Y":"N", r3!=0?"Y":"N", grp_ok?"Y":"N",
           r5==0?"Y":"N", r6!=0?"Y":"N", r7!=0?"Y":"N",
           r8!=0?"Y":"N", r9!=0?"Y":"N", r10!=0?"Y":"N", r11!=0?"Y":"N",
           r12!=0?"Y":"N", r13!=0?"Y":"N", r14==0?"Y":"N", r15!=0?"Y":"N",
           r15n?"Y":"N", r16n?"Y":"N", r17n?"Y":"N", LC_DOM_SELFTEST_R18?"Y":"N",
           ok?"PASS":"*** FAIL ***");
    if (ok) { g6v_rmtree(dir); g6v_rmtree(dir2); }   /* G6: a passing run removes its private fixtures (a failing one keeps them) */ printf("LCSELFTEST_RESULT=%s\n", ok ? "PASS" : "FAIL");
    printf("======================================================================\n");
    return ok ? 0 : 1;
}

/* ==========================================================================
 * --scan-layers IMPLEMENTATION  (multi-observable parallel scan driver)
 *
 * See the design/identity-contract comment above the LcScanCfg typedef.
 * Layout facts used here are the published spec's (F1C5_LAYER_FORMAT.md):
 * header 72 B; masks nm*4; off (nm+1)*8; then
 *   v1: keys ne*4, vals ne*24 (raw);
 *   v2: kidx (nblk+1)*8, vidx (nblk+1)*8, key blocks, value blocks, with
 *       kblk_base = 96 + 12*nm + 16*nblk and vblk_base = kblk_base + kidx[nblk].
 * The same facts, from the same document, drive lc_check_layer above; the
 * only thing PHASE 3 changes is WHO reads WHICH bytes, never the arithmetic.
 *
 * Equivalence argument (why lane count cannot change any output):
 *  - every per-entry statistic (grand, the bad_* counters, the t6 stub) is a
 *    sum of per-entry integer terms -> lane partials merge by integer adds
 *    in fixed lane-ascending order;
 *  - the orbit-weighted mass is Sigma_span orbit(span) * (Sigma vals in span).
 *    Spans fully inside one lane are summed-then-multiplied there; spans cut
 *    by lane boundaries are stitched: their nonzero partial sums are merged
 *    ascending-by-span at join, multiplied ONCE by the orbit weight — the
 *    exact sequential sum-then-multiply arithmetic. Zero-sum span closes
 *    contribute 0 in both paths and are elided here;
 *  - the within-span key-ordering check pairs adjacent entries; pairs inside
 *    a lane are checked there, the one pair that straddles each lane
 *    boundary is checked at join (same span => compare), so every pair is
 *    checked exactly once;
 *  - partial sums of non-negative integers are bounded by the sequential
 *    totals, so an overflow counter that is zero sequentially is zero for
 *    every lane split (and any nonzero counter fails BOTH paths).
 * ========================================================================== */

static LcScanCfg lcs_cfg_from_env(void) {
    LcScanCfg c;
    const char *s;
    c.lanes = 8;
    if ((s = getenv("LC_SCAN_LANES"))) { c.lanes = atoi(s); }
    if (c.lanes < 1) c.lanes = 1;
    if (c.lanes > 64) c.lanes = 64;
    long ckb = 4096;
    if ((s = getenv("LC_SCAN_CHUNK_KB"))) { ckb = atol(s); }
    if (ckb < 64) ckb = 64;
    if (ckb > 65536) ckb = 65536;
    c.chunk = ((size_t)ckb * 1024) & ~4095UL;      /* 4 KiB multiple */
    c.odirect = 1;
    if ((s = getenv("LC_SCAN_ODIRECT"))) c.odirect = atoi(s) != 0;
    c.t6stub = 0;
    if ((s = getenv("LC_SCAN_T6STUB"))) c.t6stub = atoi(s) != 0;
    return c;
}

/* -------- per-lane sequential byte stream over [next,end) of one file ------
 * Chunk-sized aligned preads (O_DIRECT-capable) into an aligned bounce
 * buffer, consumed through a plain data buffer. Falls back to buffered
 * reads per-fd if O_DIRECT is refused (e.g. tmpfs); notes go to stderr so
 * stdout identity is never disturbed. */
typedef struct {
    int fd;
    size_t chunk;
    uint64_t next, end;         /* absolute file bytes not yet buffered */
    unsigned char *bounce;      /* aligned, chunk bytes */
    unsigned char *data;        /* plain, cap bytes */
    size_t cap, have, pos;
    atomic_int *od_fallback;   /* G6 F04-009#10: shared across lanes, so atomic */           /* shared note flag (stderr once) */
} LcsStream;

static int lcs_open(const char *path, int odirect) {
    int fd = -1;
    if (odirect) fd = open(path, O_RDONLY | O_DIRECT);
    if (fd < 0) fd = open(path, O_RDONLY);
    return fd;
}

/* make >= need bytes available at data+pos; 1 ok, 0 short/error */
static int lcs_fill(LcsStream *S, size_t need) {
    if (S->have - S->pos >= need) return 1;
    memmove(S->data, S->data + S->pos, S->have - S->pos);
    S->have -= S->pos; S->pos = 0;
    while (S->have - S->pos < need) {
        if (S->next >= S->end) return 0;
        uint64_t a0   = S->next & ~4095ULL;
        size_t   want = S->chunk;
        ssize_t  got  = pread(S->fd, S->bounce, want, (off_t)a0);
        if (got < 0 && errno == EINVAL) {           /* O_DIRECT refused: fall back */
            int fl = fcntl(S->fd, F_GETFL);
            if (fl >= 0 && (fl & O_DIRECT) && fcntl(S->fd, F_SETFL, fl & ~O_DIRECT) == 0) {
                if (S->od_fallback && !atomic_exchange(S->od_fallback, 1)) {
                    /* (set by the atomic_exchange above) */
                    fprintf(stderr, "[scan] note: O_DIRECT unsupported here; buffered reads\n");
                }
                got = pread(S->fd, S->bounce, want, (off_t)a0);
            }
        }
        if (got <= 0) return 0;
        uint64_t lead = S->next - a0;
        if ((uint64_t)got <= lead) return 0;
        uint64_t usable = (uint64_t)got - lead;
        uint64_t remain = S->end - S->next;
        if (usable > remain) usable = remain;
        if (S->have + usable > S->cap) usable = S->cap - S->have;   /* never true when cap >= need+chunk */
        memcpy(S->data + S->have, S->bounce + lead, usable);
        S->have += usable; S->next += usable;
        if (usable == 0) return 0;
    }
    return 1;
}

/* ------------------------------ mask phase ------------------------------ */
typedef struct {
    uint64_t lo, hi;            /* mask index range [lo,hi) */
    const uint32_t *masks; const uint64_t *off; uint8_t *orbits;
    uint8_t (*rp)[32]; int geff; int k; uint32_t exp_n;
    uint64_t bad_pc, bad_hibit, bad_canon, bad_orb;
    uint64_t mono_off_at, mono_mask_at;   /* UINT64_MAX = none */
    uint64_t census[25], census_raw;      /* T7/BL-7 partials */
    pthread_t tid;
} LcsMaskJob;

static void *lcs_mask_worker(void *arg) {
    LcsMaskJob *J = arg;
    J->mono_off_at = UINT64_MAX; J->mono_mask_at = UINT64_MAX;
    for (uint64_t i = J->lo; i < J->hi; i++) {
        if (J->off[i] > J->off[i+1] && i < J->mono_off_at) J->mono_off_at = i;
        if (i && !(J->masks[i] > J->masks[i-1]) && i < J->mono_mask_at) J->mono_mask_at = i;
        if (__builtin_popcount(J->masks[i]) != J->k) J->bad_pc++;
        if (J->exp_n < 32 && (J->masks[i] >> J->exp_n) != 0) J->bad_hibit++;
        int canon; int ob = lc_orbit_of(J->masks[i], J->rp, J->geff, &canon);
        if (ob == 0) J->bad_orb++;
        if (!canon) J->bad_canon++;
        J->orbits[i] = (uint8_t)ob;
        if (ob >= 1 && ob <= 24 && canon) { J->census[ob]++; J->census_raw += (uint64_t)ob; }
    }
    return NULL;
}

/* ------------------------------ entry phase ----------------------------- */
typedef struct {
    /* geometry (shared, read-only) */
    const char *path; int k, is_final, is_v2; uint32_t exp_n, BLK, R;
    const uint32_t *rad; const int *b0;
    uint64_t nm, ne, nblk;
    const uint64_t *off; const uint8_t *orbits;
    const uint32_t *masks;                          /* A11R #4: for the stored-last domain */
    const uint64_t *kidx, *vidx;
    long keys_base, vals_base, kblk_base, vblk_base;
    const LcScanCfg *cfg;
    atomic_int *abort_flag;   /* G6 F04-009#10, F12-014#9: was a plain volatile int written by one lane and read by the others (a data race; volatile is not synchronization) */
    atomic_int *od_fallback;
    /* lane assignment: block range [blo,bhi) */
    uint64_t blo, bhi;
    /* results */
    u192 grand, mass_closed;
    uint64_t part_mi[2]; u192 part_sum[2]; int nparts;
    uint64_t e_cnt;
    uint64_t bad_last, bad_rid, bad_sum, bad_zero, bad_order, bad_finalrid, ovf, movf;
    uint64_t bad_dom, dom_chk;                      /* A11R #4 (+ TODO-1 count) */
    uint64_t first_mi, last_mi; uint32_t first_key, last_key; int nonempty;
    uint64_t t6_n[64]; u192 t6_v[64]; uint64_t t6_ovf;
    int fail; char msg[192];
    pthread_t tid;
} LcsLane;

static void lcs_flush_span(LcsLane *L, uint64_t mi, u192 s, uint64_t e0, uint64_t e1) {
    if (u192_zero(s)) return;                       /* zero closes contribute 0 in both paths */
    if (L->off[mi] >= e0 && L->off[mi+1] <= e1) {   /* span fully inside this lane */
        u192 t = s;
        if (u192_mul_small(&t, L->orbits[mi])) L->movf++;
        if (u192_add(&L->mass_closed, t)) L->movf++;
    } else if (L->nparts < 2) {                     /* straddles a lane boundary;
                                                     * only the first and last span
                                                     * of a lane can (proof above) */
        L->part_mi[L->nparts] = mi; L->part_sum[L->nparts] = s;
        L->nparts++;
    }
}

static void *lcs_lane_worker(void *arg) {
    LcsLane *L = arg;
    uint64_t BLKe = L->is_v2 ? L->BLK : 65536;
    uint64_t e0 = L->blo * BLKe, e1 = L->bhi * BLKe;
    if (e1 > L->ne) e1 = L->ne;
    if (e0 >= e1) { L->nonempty = 0; return NULL; }
    L->nonempty = 1;

    /* streams */
    LcsStream KS, VS; memset(&KS, 0, sizeof KS); memset(&VS, 0, sizeof VS);
    size_t kneed, vneed;                            /* max bytes pulled per block */
    if (L->is_v2) {
        uint64_t mk = 0, mv = 0;
        for (uint64_t b = L->blo; b < L->bhi; b++) {
            uint64_t kc = L->kidx[b+1] - L->kidx[b], vc = L->vidx[b+1] - L->vidx[b];
            if (kc > mk) mk = kc;
            if (vc > mv) mv = vc;
        }
        kneed = mk; vneed = mv;
        KS.next = (uint64_t)L->kblk_base + L->kidx[L->blo];
        KS.end  = (uint64_t)L->kblk_base + L->kidx[L->bhi];
        VS.next = (uint64_t)L->vblk_base + L->vidx[L->blo];
        VS.end  = (uint64_t)L->vblk_base + L->vidx[L->bhi];
    } else {
        kneed = (size_t)BLKe * 4; vneed = (size_t)BLKe * 24;
        KS.next = (uint64_t)L->keys_base + 4  * e0;
        KS.end  = (uint64_t)L->keys_base + 4  * e1;
        VS.next = (uint64_t)L->vals_base + 24 * e0;
        VS.end  = (uint64_t)L->vals_base + 24 * e1;
    }
    KS.chunk = VS.chunk = L->cfg->chunk;
    KS.od_fallback = VS.od_fallback = L->od_fallback;
    KS.cap = kneed + KS.chunk + 8192; VS.cap = vneed + VS.chunk + 8192;
    KS.fd = lcs_open(L->path, L->cfg->odirect); VS.fd = lcs_open(L->path, L->cfg->odirect);
    KS.bounce = aligned_alloc(4096, KS.chunk); VS.bounce = aligned_alloc(4096, VS.chunk);
    KS.data = malloc(KS.cap); VS.data = malloc(VS.cap);
    uint32_t *kbuf = malloc((size_t)BLKe * 4 + 8);
    unsigned char *vbuf = malloc((size_t)BLKe * 24 + 8);
    if (KS.fd < 0 || VS.fd < 0 || !KS.bounce || !VS.bounce || !KS.data || !VS.data || !kbuf || !vbuf) {
        snprintf(L->msg, sizeof L->msg, "  k=%2d  *** FAIL: OOM/open in scan lane\n", L->k);
        L->fail = 1; *L->abort_flag = 1; goto out;
    }

    /* initial span: smallest mi with off[mi+1] > e0 (sequential walk state at e0) */
    {
        uint64_t lo = 0, hi = L->nm;                /* find in off[1..nm] */
        while (lo < hi) {
            uint64_t mid = lo + (hi - lo) / 2;
            if (L->off[mid+1] > e0) hi = mid; else lo = mid + 1;
        }
        L->first_mi = lo;
    }
    uint64_t mi = L->first_mi;
    uint64_t allow_mi = UINT64_MAX, allow = 0;      /* A11R #4 */
    u192 span_sum = {{0,0,0}};
    uint32_t prev_key = 0; int have_prev = 0;
    int first_entry_seen = 0;

    for (uint64_t b = L->blo; b < L->bhi && !L->fail; b++) {
        if (*L->abort_flag) break;                   /* another lane failed */
        uint64_t bstart = b * BLKe;
        uint64_t bn = BLKe; if (bstart + bn > L->ne) bn = L->ne - bstart;
        if (L->is_v2) {
            uint64_t kc = L->kidx[b+1] - L->kidx[b], vc = L->vidx[b+1] - L->vidx[b];
            if (!lcs_fill(&KS, kc) ||
                lc_inflate_exact(kbuf, bn * 4, KS.data + KS.pos, kc)) {
                snprintf(L->msg, sizeof L->msg, "  k=%2d  *** FAIL: key block %llu inflate/size\n",
                         L->k, (unsigned long long)b);
                L->fail = 1; *L->abort_flag = 1; break;
            }
            KS.pos += kc;
            if (!lcs_fill(&VS, vc) ||
                lc_inflate_exact(vbuf, bn * 24, VS.data + VS.pos, vc)) {
                snprintf(L->msg, sizeof L->msg, "  k=%2d  *** FAIL: val block %llu inflate/size\n",
                         L->k, (unsigned long long)b);
                L->fail = 1; *L->abort_flag = 1; break;
            }
            VS.pos += vc;
        } else {
            if (!lcs_fill(&KS, (size_t)bn * 4) || !lcs_fill(&VS, (size_t)bn * 24)) {
                snprintf(L->msg, sizeof L->msg, "  k=%2d  *** FAIL: short v1 entry read\n", L->k);
                L->fail = 1; *L->abort_flag = 1; break;
            }
            memcpy(kbuf, KS.data + KS.pos, (size_t)bn * 4); KS.pos += (size_t)bn * 4;
            memcpy(vbuf, VS.data + VS.pos, (size_t)bn * 24); VS.pos += (size_t)bn * 24;
        }
        for (uint64_t j = 0; j < bn; j++) {
            uint64_t e = bstart + j;
            while (mi < L->nm && e >= L->off[mi+1]) {   /* close span (nonzero only) */
                lcs_flush_span(L, mi, span_sum, e0, e1);
                span_sum = (u192){{0,0,0}};
                mi++; have_prev = 0;
            }
            uint32_t key = kbuf[j];
            u192 val; memcpy(&val, vbuf + j * 24, 24);
            uint32_t rid = key & 0xffff;
            if (key >> 22) L->bad_last++;
            if (mi < L->nm && mi != allow_mi) { allow = lc_last_allow(L->masks[mi], L->k); allow_mi = mi; }
            if (allow) L->dom_chk++;   /* TODO-1 */
            if (lc_last_outside(allow, key)) L->bad_dom++;
            if (rid >= L->R) { L->bad_rid++; }
            else if (lc_rid_digits(rid, L->b0, L->rad) != L->k) L->bad_sum++;
            if (have_prev && key <= prev_key) L->bad_order++;
            prev_key = key; have_prev = 1;
            if (u192_zero(val)) L->bad_zero++;
            if (L->is_final && rid != L->R - 1) L->bad_finalrid++;
            if (u192_add(&L->grand, val)) L->ovf++;
            if (u192_add(&span_sum, val)) L->ovf++;
            if (!first_entry_seen) { first_entry_seen = 1; L->first_key = key; }
            L->last_key = key; L->last_mi = mi;
            L->e_cnt++;
            if (L->cfg->t6stub) {                    /* T6-slot STUB accumulator */
                int last = (int)((key >> 16) & 63);
                L->t6_n[last]++;
                if (u192_add(&L->t6_v[last], val)) L->t6_ovf++;
            }
        }
    }
    if (!L->fail && first_entry_seen)
        lcs_flush_span(L, mi, span_sum, e0, e1);     /* span containing e1-1 */
out:
    if (KS.fd >= 0) close(KS.fd);
    if (VS.fd >= 0) close(VS.fd);
    free(KS.bounce); free(VS.bounce); free(KS.data); free(VS.data);
    free(kbuf); free(vbuf);
    return NULL;
}

/* --------------------------- per-layer driver --------------------------- */
static int lcs_scan_layer(const char *dir, int k, uint32_t exp_n, uint32_t exp_se,
                          uint64_t exp_plhash, const int exp_b0[5], int is_final,
                          uint8_t rp[24][32], int geff, u192 *grand_out, u192 *mass_out,
                          uint64_t *nm_out, uint64_t *ne_out, int *v2_out,
                          const LcScanCfg *cfg, LcsRiders *rd) {
    char path[1024]; snprintf(path, sizeof path, "%s/f1c5_layer_%02d.bin", dir, k);
    FILE *f = fopen(path, "rb");
    if (!f) { printf("  k=%2d  *** FAIL: cannot open %s\n", k, path); return 1; }

    unsigned char hd[72];
    if (!lc_pread(f, 0, hd, 72)) { printf("  k=%2d  *** FAIL: short header\n", k); fclose(f); return 1; }
    uint32_t version, hn, hk, hse, pad; uint64_t plhash, nm64, ne64; int hb0[5];
    memcpy(&version,hd+8,4); memcpy(&hn,hd+12,4); memcpy(&hk,hd+16,4); memcpy(&hse,hd+20,4);
    memcpy(&plhash,hd+24,8); memcpy(&nm64,hd+32,8); memcpy(&ne64,hd+40,8);
    for (int c=0;c<5;c++){ uint32_t t; memcpy(&t,hd+48+4*c,4); hb0[c]=(int)t; }
    memcpy(&pad,hd+68,4);
    int is_v2 = memcmp(hd,"F1C5LAY2",8)==0, is_v1 = memcmp(hd,"F1C5LAY1",8)==0;

    int fail = 0;
    #define LCF(cond,msg,...) do{ if(!(cond)){ printf("  k=%2d  *** FAIL: " msg "\n",k,##__VA_ARGS__); fail=1; } }while(0)
    LCF(is_v1||is_v2, "bad magic (not F1C5LAY1/2)");
    LCF((is_v1&&version==1)||(is_v2&&version==2), "version %u disagrees with magic", version);
    LCF(hn==exp_n, "header n=%u != manifest %u", hn, exp_n);
    LCF(hk==(uint32_t)k, "header k=%u != filename %d", hk, k);
    LCF(hse==exp_se, "header start_exit=%u != manifest %u", hse, exp_se);
    LCF(plhash==exp_plhash, "header pl_hash=%016llx != recomputed %016llx",
        (unsigned long long)plhash, (unsigned long long)exp_plhash);
    for (int c=0;c<5;c++) LCF(hb0[c]==exp_b0[c], "header b0[%d]=%d != KW %d", c, hb0[c], exp_b0[c]);
    if (fail) { fclose(f); return 1; }

    uint32_t rad[5], R; lc_radix(exp_b0, rad, &R);
    uint64_t nm = nm64, ne = ne64;
    uint32_t BLK = is_v2 ? pad : 0;
    if (is_v2) LCF(BLK>0, "v2 block size (pad field) is zero");
    if (is_v2) LCF(BLK <= (1u<<24), "v2 block size %u exceeds the format ceiling 2^24 (F1C5_LAYER_FORMAT.md: 65536 in every shipped file)", BLK);   /* FV2V F04-009#7: 4u*BLK and (BLK?BLK:65536)*4 are 32-bit products that wrap for BLK >= 2^30; a huge BLK failed closed only where the 24*BLK-byte entry buffer could not be allocated; elsewhere the inflate overran the wrapped 4-byte key buffer */
    /* spec LAYOUT invariants — same checks as lc_check_layer (2026-09-03) */
    if (is_v1) LCF(pad==0, "v1 pad=%u != 0 (spec: v1 pad is zero)", pad);
    long fsz = -1;
    if (fseek(f, 0, SEEK_END) == 0) fsz = ftell(f);
    LCF(fsz >= 72, "cannot size the file");
    if (is_v1) LCF(fsz == (long)(80 + 12*nm + 28*ne), "v1 file size %ld != spec 80+12*nm+28*ne = %llu",
                   fsz, (unsigned long long)(80 + 12*nm + 28*ne));
    if (fail) { fclose(f); return 1; }

    /* masks[] + off[] — the small tables; stdio like the sequential path */
    uint8_t *orbits = NULL;
    uint64_t *kidx = NULL, *vidx = NULL;
    uint32_t *masks = malloc(nm*4 + 4);
    uint64_t *off   = malloc((nm+1)*8 + 8);
    if (!masks || !off) { printf("  k=%2d  *** FAIL: OOM (nm=%llu)\n", k,(unsigned long long)nm);
                          free(masks); free(off); fclose(f); return 1; }
    long masks_off = 72, off_off = 72 + 4*(long)nm;
    if (!lc_pread(f, masks_off, masks, nm*4) || !lc_pread(f, off_off, off, (nm+1)*8)) {
        printf("  k=%2d  *** FAIL: short masks/off table\n", k); fail=1; goto cleanup; }
    LCF(off[0]==0, "off[0]=%llu != 0", (unsigned long long)off[0]);
    LCF(off[nm]==ne, "off[nm]=%llu != ne=%llu", (unsigned long long)off[nm], (unsigned long long)ne);
    orbits = malloc(nm ? nm : 1);
    if (!orbits) { printf("  k=%2d  *** FAIL: OOM orbit table\n", k); fail=1; goto cleanup; }

    /* mask phase: parallel validation + orbit table + census rider */
    {
        int T = cfg->lanes; if ((uint64_t)T > nm) T = nm ? (int)nm : 1;
        static LcsMaskJob mj[64];
        memset(mj, 0, sizeof mj);
        for (int t = 0; t < T; t++) {
            mj[t].lo = nm * (uint64_t)t / T; mj[t].hi = nm * (uint64_t)(t+1) / T;
            mj[t].masks = masks; mj[t].off = off; mj[t].orbits = orbits;
            mj[t].rp = rp; mj[t].geff = geff; mj[t].k = k; mj[t].exp_n = exp_n;
            if (T > 1) { if (pthread_create(&mj[t].tid, NULL, lcs_mask_worker, &mj[t]) != 0) { lcs_mask_worker(&mj[t]); mj[t].tid = 0; } }   /* FV2V F04-009#6: create failed -> run this disjoint range inline */
            else lcs_mask_worker(&mj[t]);
        }
        if (T > 1) for (int t = 0; t < T; t++) if (mj[t].tid) pthread_join(mj[t].tid, NULL);
        uint64_t bad_pc=0, bad_hibit=0, bad_canon=0, bad_orb=0;
        uint64_t moff = UINT64_MAX, mmask = UINT64_MAX;
        for (int t = 0; t < T; t++) {
            bad_pc += mj[t].bad_pc; bad_hibit += mj[t].bad_hibit;
            bad_canon += mj[t].bad_canon; bad_orb += mj[t].bad_orb;
            if (mj[t].mono_off_at  < moff)  moff  = mj[t].mono_off_at;
            if (mj[t].mono_mask_at < mmask) mmask = mj[t].mono_mask_at;
        }
        LCF(moff==UINT64_MAX, "off not monotone at %llu", (unsigned long long)moff);
        LCF(mmask==UINT64_MAX, "masks not strictly ascending at %llu", (unsigned long long)mmask);
        LCF(bad_pc==0,    "%llu masks with popcount != k", (unsigned long long)bad_pc);
        LCF(bad_hibit==0, "%llu masks with bits >= n", (unsigned long long)bad_hibit);
        LCF(bad_canon==0, "%llu NON-CANONICAL masks (not the min of their orbit)", (unsigned long long)bad_canon);
        LCF(bad_orb==0,   "%llu masks where orbit-stabilizer failed (|stab| does not divide geff)", (unsigned long long)bad_orb);
        { uint64_t bk_ = lc_burnside_k(rp, geff, exp_n, k);     /* KCV R10: mask list complete */
          LCF(nm == bk_, "mask list has %llu canonical masks; Burnside over the %d restricted pair-perms gives %llu (spec: the list is complete)",
              (unsigned long long)nm, geff, (unsigned long long)bk_); }
        if (is_final && nm==1 && !fail)
            LCF(orbits[0]==1, "final full mask has orbit %d != 1", orbits[0]);
        if (fail) goto cleanup;
        if (rd) {                                    /* T7/BL-7 census rider */
            for (int t = 0; t < T; t++) {
                for (int s = 1; s <= 24; s++) rd->census[k][s] += mj[t].census[s];
                rd->census_raw[k] += mj[t].census_raw;
            }
            rd->census_got[k] = 1;
        }
    }

    /* layer-0 and final-layer shape */
    if (k==0) { LCF(nm==1 && masks[0]==0 && ne==1, "layer 0 must be {mask 0, 1 entry}"); }
    if (is_final) {
        LCF(nm==1, "final layer nm=%llu != 1", (unsigned long long)nm);
        LCF(masks[0]==((exp_n>=32)?0xffffffffu:((1u<<exp_n)-1)), "final mask != 2^n-1");
    }
    if (fail) goto cleanup;

    /* v2 block index */
    long keys_base=0, vals_base=0, kidx_off=0, vidx_off=0, kblk_base=0, vblk_base=0;
    uint64_t nblk=0;
    if (is_v1) { keys_base = off_off + (long)(nm+1)*8; vals_base = keys_base + (long)ne*4; }
    else {
        nblk = ne ? (ne + BLK - 1)/BLK : 0;
        kidx = malloc((nblk+1)*8 + 8); vidx = malloc((nblk+1)*8 + 8);
        kidx_off = off_off + (long)(nm+1)*8; vidx_off = kidx_off + (long)(nblk+1)*8;
        if ((nblk && (!kidx||!vidx)) ||
            !lc_pread(f, kidx_off, kidx, (nblk+1)*8) || !lc_pread(f, vidx_off, vidx, (nblk+1)*8)) {
            printf("  k=%2d  *** FAIL: short kidx/vidx\n", k); fail=1; goto cleanup; }
        LCF(kidx[0]==0 && vidx[0]==0, "kidx/vidx[0] != 0");
        for (uint64_t b = 0; b < nblk && !fail; b++) {
            LCF(kidx[b+1] >= kidx[b] && vidx[b+1] >= vidx[b],
                "kidx/vidx not monotone at block %llu", (unsigned long long)b);
            if (fail) break;
            LCF(kidx[b+1]-kidx[b] <= compressBound((uLong)4*BLK),
                "key block %llu compressed size %llu > compressBound(4*BLK)",
                (unsigned long long)b, (unsigned long long)(kidx[b+1]-kidx[b]));
            LCF(vidx[b+1]-vidx[b] <= compressBound((uLong)24*BLK),
                "val block %llu compressed size %llu > compressBound(24*BLK)",
                (unsigned long long)b, (unsigned long long)(vidx[b+1]-vidx[b]));
        }
        kblk_base = 96 + 12*(long)nm + 16*(long)nblk;
        vblk_base = kblk_base + (long)kidx[nblk];
        if (!fail) LCF(fsz == vblk_base + (long)vidx[nblk],
                       "v2 file size %ld != spec kblk_base+kidx[nblk]+vidx[nblk] = %ld",
                       fsz, vblk_base + (long)vidx[nblk]);
    }
    if (fail) goto cleanup;

    /* entry phase: partition blocks across lanes, balanced by bytes (v2)
     * or entries (v1), each lane a contiguous block range */
    uint64_t nblocks = is_v1 ? (ne ? (ne+65535)/65536 : 0) : nblk;
    uint64_t e_total = 0;
    uint32_t root_key = 0; int have_root = 0;        /* the globally first entry's key */
    u192 grand = {{0,0,0}}, mass = {{0,0,0}};
    uint64_t bad_last=0, bad_rid=0, bad_sum=0, bad_zero=0, bad_order=0, bad_finalrid=0, ovf=0, movf=0;
    uint64_t bad_dom=0, dom_chk=0;                     /* A11R #4: stored-last domain (+ TODO-1 count) */
    {
        int Lc = cfg->lanes; if ((uint64_t)Lc > nblocks) Lc = nblocks ? (int)nblocks : 1;
        static LcsLane ln[64];
        memset(ln, 0, sizeof ln);
        atomic_int abort_flag = 0; atomic_int od_fb = 0;
        /* cut points */
        uint64_t cuts[65]; cuts[0] = 0; cuts[Lc] = nblocks;
        if (is_v2 && nblocks) {
            uint64_t total = (kidx[nblk] - kidx[0]) + (vidx[nblk] - vidx[0]);
            uint64_t b = 0;
            for (int t = 1; t < Lc; t++) {
                uint64_t want = total / (uint64_t)Lc * (uint64_t)t;
                while (b < nblocks && (kidx[b] - kidx[0]) + (vidx[b] - vidx[0]) < want) b++;
                cuts[t] = b;
            }
        } else {
            for (int t = 1; t < Lc; t++) cuts[t] = nblocks * (uint64_t)t / (uint64_t)Lc;
        }
        for (int t = 0; t < Lc; t++) {
            LcsLane *L = &ln[t];
            L->path = path; L->k = k; L->is_final = is_final; L->is_v2 = is_v2;
            L->exp_n = exp_n; L->BLK = BLK; L->R = R; L->rad = rad; L->b0 = exp_b0;
            L->nm = nm; L->ne = ne; L->nblk = nblk;
            L->off = off; L->orbits = orbits; L->kidx = kidx; L->vidx = vidx; L->masks = masks;
            L->keys_base = keys_base; L->vals_base = vals_base;
            L->kblk_base = kblk_base; L->vblk_base = vblk_base;
            L->cfg = cfg; L->abort_flag = &abort_flag; L->od_fallback = &od_fb;
            L->blo = cuts[t]; L->bhi = cuts[t+1];
            if (Lc > 1) { if (pthread_create(&L->tid, NULL, lcs_lane_worker, L) != 0) { lcs_lane_worker(L); L->tid = 0; } }   /* FV2V F04-009#6 */
            else lcs_lane_worker(L);
        }
        if (Lc > 1) for (int t = 0; t < Lc; t++) if (ln[t].tid) pthread_join(ln[t].tid, NULL);

        int lane_fail = 0;
        for (int t = 0; t < Lc; t++)
            if (ln[t].fail) { fputs(ln[t].msg, stdout); lane_fail = 1; }
        if (lane_fail) { fail = 1; goto cleanup; }

        /* merge — fixed lane-ascending order, integer only */
        for (int t = 0; t < Lc; t++) {
            LcsLane *L = &ln[t];
            if (!have_root && L->nonempty && L->e_cnt) { root_key = L->first_key; have_root = 1; }
            e_total += L->e_cnt;
            bad_last += L->bad_last; bad_rid += L->bad_rid; bad_sum += L->bad_sum; bad_dom += L->bad_dom; dom_chk += L->dom_chk;
            bad_zero += L->bad_zero; bad_order += L->bad_order;
            bad_finalrid += L->bad_finalrid; ovf += L->ovf; movf += L->movf;
            if (u192_add(&grand, L->grand)) ovf++;
            if (u192_add(&mass, L->mass_closed)) movf++;
        }
        /* stitch boundary-straddling spans: partials arrive ascending by span */
        {
            uint64_t cur_mi = UINT64_MAX; u192 cur = {{0,0,0}};
            for (int t = 0; t < Lc; t++)
                for (int p = 0; p < ln[t].nparts; p++) {
                    uint64_t mi = ln[t].part_mi[p];
                    if (mi == cur_mi) { if (u192_add(&cur, ln[t].part_sum[p])) ovf++; }
                    else {
                        if (cur_mi != UINT64_MAX) {
                            u192 x = cur;
                            if (u192_mul_small(&x, orbits[cur_mi])) movf++;
                            if (u192_add(&mass, x)) movf++;
                        }
                        cur_mi = mi; cur = ln[t].part_sum[p];
                    }
                }
            if (cur_mi != UINT64_MAX) {
                u192 x = cur;
                if (u192_mul_small(&x, orbits[cur_mi])) movf++;
                if (u192_add(&mass, x)) movf++;
            }
        }
        /* the one key-order pair that straddles each lane boundary */
        {
            int prev = -1;
            for (int t = 0; t < Lc; t++) {
                if (!ln[t].nonempty || ln[t].e_cnt == 0) continue;
                if (prev >= 0 && ln[t].first_mi == ln[prev].last_mi &&
                    ln[t].first_key <= ln[prev].last_key) bad_order++;
                prev = t;
            }
        }
        /* t6 stub rider — lane-ascending merge; an overflow (impossible for
         * real layers, partials are bounded by grand) would surface as a
         * *MISMATCH* in the printed Σv==Σval self-check */
        if (rd && cfg->t6stub) {
            for (int t = 0; t < Lc; t++)
                for (int l = 0; l < 64; l++) {
                    rd->t6_n[k][l] += ln[t].t6_n[l];
                    u192_add(&rd->t6_v[k][l], ln[t].t6_v[l]);
                }
            rd->t6_got[k] = 1;
        }
    }
    LCF(e_total==ne, "streamed %llu entries != ne=%llu", (unsigned long long)e_total,(unsigned long long)ne);
    LCF(bad_last==0,  "%llu entries with nonzero key bits 22-31", (unsigned long long)bad_last);
    LCF(bad_dom==0,   "%llu entries whose last is not an element of a pair in their mask (layer 0: the start exit)", (unsigned long long)bad_dom);
    if (e_total == ne) {   /* TODO-1: the same count and gate as lc_check_layer, same text (scan identity contract) */
        LCF(dom_chk == ne, "placed-pair membership of last tested on %llu of %llu entries", (unsigned long long)dom_chk, (unsigned long long)ne);
        LC_DOM_CHK = dom_chk; LC_DOM_BAD = bad_dom; }
    LCF(bad_rid==0,   "%llu entries with rid >= R", (unsigned long long)bad_rid);
    LCF(bad_sum==0,   "%llu entries where rid digit-sum != k (SUM INVARIANT)", (unsigned long long)bad_sum);
    LCF(bad_order==0, "%llu non-ascending keys within a mask span", (unsigned long long)bad_order);
    LCF(bad_zero==0,  "%llu zero values", (unsigned long long)bad_zero);
    LCF(ovf==0,       "192-bit overflow summing values");
    LCF(movf==0,      "192-bit overflow in orbit-weighted mass");
    if (is_final) LCF(bad_finalrid==0, "%llu final-layer entries with rid != R-1", (unsigned long long)bad_finalrid);
    LC_ROOT_CHECK(root_key);
    if (grand_out) *grand_out = grand;
    if (mass_out)  *mass_out  = mass;
    if (nm_out) *nm_out = nm;
    if (ne_out) *ne_out = ne;
    if (v2_out) *v2_out = is_v2;
cleanup:
    free(orbits); free(masks); free(off); free(kidx); free(vidx); fclose(f);
    #undef LCF
    return fail;
}

/* ---- --scan-selftest: fixtures + old-vs-new byte-identity, in-process ----
 * Builds spec-valid fixtures (multi-span multi-block v1+v2 with a trivial
 * group; the nontrivial-stabilizer geff=6 mass fixture; a corrupted file),
 * then re-executes THIS binary in both modes and compares: for every lane
 * count, --scan-layers stdout minus "[scan] " lines must be byte-identical
 * to --check-layers stdout, scan output must be lane-count-invariant, and
 * exit codes must agree (including on the corrupt fixture). */
static char *lcs_slurp(const char *p, size_t *n) {
    FILE *f = fopen(p, "rb"); if (!f) return NULL;
    fseek(f, 0, SEEK_END); long sz = ftell(f); fseek(f, 0, SEEK_SET);
    char *b = malloc(sz + 1); if (b && fread(b, 1, sz, f) != (size_t)sz) { free(b); b = NULL; }
    fclose(f); if (b) { b[sz] = 0; if (n) *n = (size_t)sz; }
    return b;
}
/* drop lines by prefix: pfx="[scan] " -> the attestation surface;
 * pfx="[scan] multi-observable" -> drop only the config banner, the one
 * line that legitimately depends on the lane count */
static char *lcs_strip_pfx(const char *s, const char *pfx, size_t *n) {
    size_t len = strlen(s), pl = strlen(pfx);
    char *o = malloc(len + 1); size_t w = 0;
    const char *p = s;
    while (*p) {
        const char *e = strchr(p, '\n'); e = e ? e + 1 : p + strlen(p);
        if (strncmp(p, pfx, pl) != 0) { memcpy(o + w, p, e - p); w += e - p; }
        p = e;
    }
    o[w] = 0; if (n) *n = w;
    return o;
}
/* Build a shell command into cmd[], REFUSING to run a truncated one.
 *
 * WHY THIS IS NOT COSMETIC. The strings below are `system()` arguments. A silently
 * truncated command still runs — it just runs something else — and the most likely
 * "something else" is a redirect that lost its target, so the comparison downstream
 * reads a stale or empty file. That is a PASS reported for a test that never ran,
 * which is the one failure mode --scan-selftest exists to rule out. A verifier that
 * can lie about its own execution is worse than no verifier.
 *
 * cmd[] is sized above the provable worst case (exe up to 1023 + two 1199-byte paths
 * + a 1299-byte redirect target + literals is under 4.8 KB), so truncation should be
 * unreachable. The check is what makes a future edit that widens those bounds fail
 * LOUDLY instead of quietly — the buffer size is the fix, the check is the ratchet.
 *
 * FOUND BY THE PRE-PUSH COMPILE GATE, 2026-08-07: six -Wformat-truncation warnings
 * against verify.c's zero-warning baseline, on the merge that landed --scan-layers.
 * Neither doc_gates nor tests.py sees compiler output, so nothing earlier could have
 * caught it. */
#define LCS_CMD(...) do { \
        int lcs_n_ = snprintf(cmd, sizeof cmd, __VA_ARGS__); \
        if (lcs_n_ < 0 || (size_t)lcs_n_ >= sizeof cmd) { \
            fprintf(stderr, "verify.c --scan-selftest: refusing a truncated command " \
                            "(%d bytes needed, %zu available) — aborting rather than " \
                            "running something else\n", lcs_n_, sizeof cmd); \
            return 1; \
        } \
    } while (0)

static int lcs_selftest(const char *argv0) {
    printf("verify.c --scan-selftest : parallel scan vs sequential reader byte-identity\n");
    char exe[1024]; ssize_t el = readlink("/proc/self/exe", exe, sizeof exe - 1);
    if (el > 0) exe[el] = 0; else snprintf(exe, sizeof exe, "%s", argv0); { int g6v_squote(char *, size_t, const char *); char g6_t[sizeof exe]; if (g6v_squote(g6_t, sizeof g6_t, exe) != 0) { fprintf(stderr, "verify.c --scan-selftest: executable path too long to quote\n"); return 1; } memcpy(exe, g6_t, sizeof exe); }   /* G6 F04-009#9, FV-G23-K#3: exe is spliced only into the shell commands below; it is now ONE quoted word */
    unsetenv("LC_RESUME");
    const char *g6v_mkdtemp(char *, size_t, const char *); void g6v_rmtree(const char *); char g6_d3[96]; const char *dir = g6v_mkdtemp(g6_d3, sizeof g6_d3, "lcs_scan_selftest"); if (!dir) return 1;   /* G6 F04-009#8, FV-G23-K#2 */
    char cmd[8192], path[1200];
    LCS_CMD("rm -rf %s && mkdir -p %s/a1 %s/a2 %s/b %s/c", dir, dir, dir, dir, dir);
    if (system(cmd)) {}

    /* ---- fixture A: n=2, pl={1,2} (both single-bit masks canonical =>
     * multi-span layers), 8 entries over 2 spans; v1 in a1/, v2 (BLK=3,
     * 3 blocks) in a2/ — the span boundary (entry 4) falls inside block 1 and
     * the 3-lane cuts (entries 3, 6) fall mid-span.
     * Stored-`last` domain (guarded since 2026-10-03): span 0 is mask bit 0 =
     * pl[0] = KW pair 1 = {17,34}, span 1 is bit 1 = pl[1] = KW pair 2 =
     * {23,58}; at k=1 the rids of digit-sum 1 are {1,2}, so each span holds at
     * most 2 lasts x 2 rids = 4 entries and this fixture is the full domain.
     * Until 2026-10-17 (batch FT3j, Codex gpt-6-astra F12-014#2) it held 22
     * entries with last = 1..6, outside both pairs: every positive case
     * exited 1 in BOTH readers, the identity legs still matched, and
     * SCAN-SELFTEST passed only on the identity -- a positive fixture is now
     * also required to exit 0 (below). ---- */
    uint32_t n = 2, se = 0, pl[2] = {1, 2}; int b0v[5] = {1, 1, 0, 0, 0};
    uint64_t plhash = lc_pl_hash(n, se, pl);
    enum { NE = 8 };
    uint32_t masks[2] = {0x1, 0x2}; uint64_t off[3] = {0, 4, NE}, nm = 2, ne = NE;
    uint32_t keys[NE]; u192 vals[NE];
    { static const uint32_t lastA[2] = {17, 34}, lastB[2] = {23, 58};
      for (int i = 0; i < 4; i++) {
          keys[i]   = (lastA[i/2] << 16) | (uint32_t)(i%2 + 1);
          keys[4+i] = (lastB[i/2] << 16) | (uint32_t)(i%2 + 1);
      } }
    for (int i = 0; i < NE; i++) vals[i] = (u192){{(uint64_t)(3*i + 7), 0, 0}};
    unsigned char hd[72];
    #define SPUT(mag,ver,kk,padv,nmv,nev) do{ memset(hd,0,72); memcpy(hd,mag,8); \
        uint32_t v_=ver; memcpy(hd+8,&v_,4); memcpy(hd+12,&n,4); uint32_t k_=kk; memcpy(hd+16,&k_,4); \
        memcpy(hd+20,&se,4); memcpy(hd+24,&plhash,8); uint64_t a_=nmv,b_=nev; \
        memcpy(hd+32,&a_,8); memcpy(hd+40,&b_,8); \
        for(int c=0;c<5;c++){uint32_t t_=(uint32_t)b0v[c]; memcpy(hd+48+4*c,&t_,4);} \
        uint32_t p_=padv; memcpy(hd+68,&p_,4);}while(0)
    for (int which = 0; which < 2; which++) {
        const char *sub = which ? "a2" : "a1";
        /* layer 0 (v1 in both dirs — mixed-format dirs don't occur in real
         * runs, but the reader treats each file by its own magic) */
        SPUT("F1C5LAY1", 1, 0, 0, 1, 1);
        snprintf(path, sizeof path, "%s/%s/f1c5_layer_00.bin", dir, sub);
        FILE *g = fopen(path, "wb");
        { uint32_t m0=0; uint64_t o0[2]={0,1}; uint32_t k0=(se<<16); u192 v1={{1,0,0}};
          lc_wr(g,hd,72); lc_wr(g,&m0,4); lc_wr(g,o0,16); lc_wr(g,&k0,4); lc_wr(g,&v1,24); }
        fclose(g);
        snprintf(path, sizeof path, "%s/%s/f1c5_layer_01.bin", dir, sub);
        g = fopen(path, "wb");
        if (!which) {                                 /* v1 raw */
            SPUT("F1C5LAY1", 1, 1, 0, nm, ne);
            lc_wr(g,hd,72); lc_wr(g,masks,nm*4); lc_wr(g,off,(nm+1)*8);
            lc_wr(g,keys,ne*4); for (uint64_t i=0;i<ne;i++) lc_wr(g,&vals[i],24);
        } else {                                      /* v2, BLK=3 => 3 blocks */
            uint32_t BLK = 3; uint64_t nblk = (ne + BLK - 1) / BLK;
            SPUT("F1C5LAY2", 2, 1, BLK, nm, ne);
            unsigned char zk[8][256], zv[8][512]; uLongf zkl[8], zvl[8];
            uint64_t kidx[9] = {0}, vidx[9] = {0};
            for (uint64_t b = 0; b < nblk; b++) {
                uint64_t bs = b*BLK, bn = (bs+BLK<=ne)?BLK:ne-bs;
                uint32_t kk[4]; unsigned char vv[4*24];
                for (uint64_t j = 0; j < bn; j++) { kk[j]=keys[bs+j]; memcpy(vv+j*24,&vals[bs+j],24); }
                zkl[b]=sizeof zk[b]; compress2(zk[b],&zkl[b],(Bytef*)kk,bn*4,6);
                zvl[b]=sizeof zv[b]; compress2(zv[b],&zvl[b],(Bytef*)vv,bn*24,6);
                kidx[b+1]=kidx[b]+zkl[b]; vidx[b+1]=vidx[b]+zvl[b];
            }
            lc_wr(g,hd,72); lc_wr(g,masks,nm*4); lc_wr(g,off,(nm+1)*8);
            lc_wr(g,kidx,(nblk+1)*8); lc_wr(g,vidx,(nblk+1)*8);
            for (uint64_t b=0;b<nblk;b++) lc_wr(g,zk[b],zkl[b]);
            for (uint64_t b=0;b<nblk;b++) lc_wr(g,zv[b],zvl[b]);
        }
        fclose(g);
        snprintf(path, sizeof path, "%s/%s/f1c5_manifest.txt", dir, sub);
        g = fopen(path, "w");
        fprintf(g, "f1c5_manifest_v1\nn=%u\nstart_exit=%u\npl=1,2\npl_hash=%016llx\nb0=1,1,0,0,0\nlast_complete_k=1\n",
                n, se, (unsigned long long)plhash);
        fclose(g);
    }

    /* ---- fixture B: the nontrivial-stabilizer mass fixture (n=3,
     * pl={3,7,11}, geff=6, masses 30/15/11) with its run.out; its stored
     * lasts are the domain-valid ones of --check-layers-selftest [5] (FT3j) ---- */
    {
        uint32_t n3=3, se3=0; int b3[5]={1,1,1,0,0};
        uint32_t pl3[3]={3,7,11}; uint64_t ph3 = lc_pl_hash(n3,se3,pl3);
        unsigned char h3[72];
        #define SPUT3(kk_,nm_,ne_) do{ memset(h3,0,72); memcpy(h3,"F1C5LAY1",8); \
            uint32_t v_=1; memcpy(h3+8,&v_,4); memcpy(h3+12,&n3,4); uint32_t k_=kk_; memcpy(h3+16,&k_,4); \
            memcpy(h3+20,&se3,4); memcpy(h3+24,&ph3,8); uint64_t a_=nm_,b_=ne_; \
            memcpy(h3+32,&a_,8); memcpy(h3+40,&b_,8); \
            for(int c=0;c<5;c++){uint32_t t_=(uint32_t)b3[c]; memcpy(h3+48+4*c,&t_,4);} }while(0)
        FILE *g3;
        { SPUT3(0,1,1); uint32_t m_=0; uint64_t o_[2]={0,1}; uint32_t k_=(se3<<16); u192 v_={{1,0,0}};
          snprintf(path,sizeof path,"%s/b/f1c5_layer_00.bin",dir); g3=fopen(path,"wb");
          lc_wr(g3,h3,72); lc_wr(g3,&m_,4); lc_wr(g3,o_,16); lc_wr(g3,&k_,4); lc_wr(g3,&v_,24); fclose(g3); }
        { SPUT3(1,1,2); uint32_t m_=0x1; uint64_t o_[2]={0,2};
          uint32_t ks_[2]={(2u<<16)|1u,(16u<<16)|2u}; u192 vs_[2]={{{7,0,0}},{{3,0,0}}};
          snprintf(path,sizeof path,"%s/b/f1c5_layer_01.bin",dir); g3=fopen(path,"wb");
          lc_wr(g3,h3,72); lc_wr(g3,&m_,4); lc_wr(g3,o_,16); lc_wr(g3,ks_,8);
          for(int i=0;i<2;i++) lc_wr(g3,&vs_[i],24);
          fclose(g3); }
        { SPUT3(2,1,1); uint32_t m_=0x3; uint64_t o_[2]={0,1};
          uint32_t k_=(4u<<16)|3u; u192 v_={{5,0,0}};
          snprintf(path,sizeof path,"%s/b/f1c5_layer_02.bin",dir); g3=fopen(path,"wb");
          lc_wr(g3,h3,72); lc_wr(g3,&m_,4); lc_wr(g3,o_,16); lc_wr(g3,&k_,4); lc_wr(g3,&v_,24); fclose(g3); }
        { SPUT3(3,1,2); uint32_t m_=0x7; uint64_t o_[2]={0,2};
          uint32_t ks_[2]={(2u<<16)|7u,(8u<<16)|7u}; u192 vs_[2]={{{2,0,0}},{{9,0,0}}};
          snprintf(path,sizeof path,"%s/b/f1c5_layer_03.bin",dir); g3=fopen(path,"wb");
          lc_wr(g3,h3,72); lc_wr(g3,&m_,4); lc_wr(g3,o_,16); lc_wr(g3,ks_,8);
          for(int i=0;i<2;i++) lc_wr(g3,&vs_[i],24);
          fclose(g3); }
        snprintf(path,sizeof path,"%s/b/f1c5_manifest.txt",dir); g3=fopen(path,"w");
        fprintf(g3,"f1c5_manifest_v1\nn=%u\nstart_exit=%u\npl=3,7,11\npl_hash=%016llx\nb0=1,1,1,0,0\nlast_complete_k=3\n",
                n3,se3,(unsigned long long)ph3); fclose(g3);
        snprintf(path,sizeof path,"%s/b/run.out",dir); g3=fopen(path,"w");
        fprintf(g3,"[f1c5] layer k= 1/3: canonical_masks=1 (of C(3,1)=3) states=2 entries=2 mass=30 elapsed=0.0s\n"
                   "[f1c5] layer k= 2/3: canonical_masks=1 (of C(3,2)=3) states=1 entries=1 mass=15 elapsed=0.0s\n"
                   "[f1c5] layer k= 3/3: canonical_masks=1 (of C(3,3)=1) states=2 entries=2 mass=11 elapsed=0.0s\n");
        fclose(g3);
        #undef SPUT3
    }

    /* ---- fixture C: fixture A v1 with one value zeroed — must FAIL both ---- */
    {
        snprintf(cmd, sizeof cmd, "cp %s/a1/f1c5_layer_00.bin %s/a1/f1c5_manifest.txt %s/c/", dir, dir, dir);
        if (system(cmd)) {}
        SPUT("F1C5LAY1", 1, 1, 0, nm, ne);
        u192 bad[NE]; memcpy(bad, vals, sizeof vals); bad[5] = (u192){{0,0,0}};
        snprintf(path, sizeof path, "%s/c/f1c5_layer_01.bin", dir);
        FILE *g = fopen(path, "wb");
        lc_wr(g,hd,72); lc_wr(g,masks,nm*4); lc_wr(g,off,(nm+1)*8);
        lc_wr(g,keys,ne*4); for (uint64_t i=0;i<ne;i++) lc_wr(g,&bad[i],24);
        fclose(g);
    }
    /* ---- fixtures d/e (2026-09-24, V3A-137#3): fixture A v1 with the ROOT entry's
     * value set to 2 (d) or its key to (start_exit+1)<<16 (e) — both must FAIL in
     * both modes, and (identity contract) with byte-identical unprefixed output ---- */
    for (int which = 0; which < 2; which++) {
        const char *sub = which ? "e" : "d";
        LCS_CMD("mkdir -p %s/%s && cp %s/a1/f1c5_layer_01.bin %s/a1/f1c5_manifest.txt %s/%s/",
                dir, sub, dir, dir, dir, sub);
        if (system(cmd)) {}
        SPUT("F1C5LAY1", 1, 0, 0, 1, 1);
        snprintf(path, sizeof path, "%s/%s/f1c5_layer_00.bin", dir, sub);
        FILE *g = fopen(path, "wb");
        { uint32_t m0=0; uint64_t o0[2]={0,1};
          uint32_t k0 = which ? ((se+1)<<16) : (se<<16);
          u192 v0 = {{which ? 1u : 2u, 0, 0}};
          lc_wr(g,hd,72); lc_wr(g,&m0,4); lc_wr(g,o0,16); lc_wr(g,&k0,4); lc_wr(g,&v0,24); }
        fclose(g);
    }
    #undef SPUT

    /* ---- run both modes, compare ---- */
    int ok = 1;
    setenv("LC_SCAN_CHUNK_KB", "64", 1);              /* small chunks: force many refills */
    setenv("LC_SCAN_T6STUB", "1", 1);
    const char *cases[3][2] = { {"a1", NULL}, {"a2", NULL}, {"b", "run.out"} };
    for (int c = 0; c < 3; c++) {
        char ref[1200], refout[1300];
        snprintf(ref, sizeof ref, "%s/%s", dir, cases[c][0]);
        snprintf(refout, sizeof refout, "%s/ref_%s.out", dir, cases[c][0]);
        if (cases[c][1])
            LCS_CMD("%s --check-layers %s 31 %s/%s > %s", exe, ref, ref, cases[c][1], refout);
        else
            LCS_CMD("%s --check-layers %s 31 > %s", exe, ref, refout);
        int rc_ref = system(cmd);
        char *refbuf = lcs_slurp(refout, NULL);
        char *scan1 = NULL;
        for (int lanes = 1; lanes <= 3; lanes++) {
            char lb[16], so[1300];
            snprintf(lb, sizeof lb, "%d", lanes); setenv("LC_SCAN_LANES", lb, 1);
            snprintf(so, sizeof so, "%s/scan_%s_%d.out", dir, cases[c][0], lanes);
            if (cases[c][1])
                LCS_CMD("%s --scan-layers %s 31 %s/%s > %s", exe, ref, ref, cases[c][1], so);
            else
                LCS_CMD("%s --scan-layers %s 31 > %s", exe, ref, so);
            int rc_scan = system(cmd);
            char *sbuf = lcs_slurp(so, NULL);
            if (!refbuf || !sbuf || rc_ref != rc_scan) { ok = 0; free(sbuf); continue; }
            char *filt = lcs_strip_pfx(sbuf, "[scan] ", NULL);
            char *nobanner = lcs_strip_pfx(sbuf, "[scan] multi-observable", NULL);
            int identical = (strcmp(filt, refbuf) == 0);
            int laneinv = 1;
            if (lanes == 1) { scan1 = nobanner; nobanner = NULL; }
            else laneinv = scan1 && nobanner && (strcmp(scan1, nobanner) == 0);
            printf("  [%s lanes=%d] rc=%d==%d  positive rc==0: %s  filtered==sequential: %s  lane-invariant: %s\n",
                   cases[c][0], lanes, rc_scan, rc_ref, rc_ref == 0 ? "YES" : "*** NO ***",
                   identical ? "YES" : "*** NO ***", laneinv ? "YES" : "*** NO ***");
            /* a1/a2/b are POSITIVE fixtures: identity alone held while both readers rejected
             * them (2026-10-03..10-17, FT3j), so each must also exit 0 */
            if (!identical || !laneinv || rc_ref != 0) ok = 0;
            free(filt); free(nobanner); free(sbuf);
        }
        free(scan1); free(refbuf);
    }
    /* corrupt fixture: both must FAIL (rc!=0); text may differ by design */
    {
        char cdir[1200]; snprintf(cdir, sizeof cdir, "%s/c", dir);
        LCS_CMD("%s --check-layers %s 31 > %s/ref_c.out", exe, cdir, dir);
        int r1 = system(cmd);
        setenv("LC_SCAN_LANES", "3", 1);
        LCS_CMD("%s --scan-layers %s 31 > %s/scan_c.out", exe, cdir, dir);
        int r2 = system(cmd);
        printf("  [c corrupt] sequential rc!=0: %s  scan rc!=0: %s\n",
               r1 ? "YES" : "*** NO ***", r2 ? "YES" : "*** NO ***");
        { int g6v_clean_fail(int); if (!g6v_clean_fail(r1) || !g6v_clean_fail(r2)) ok = 0; }   /* G6 FV-G23-K OOS 6148: a crash (shell status 128+signal) is not a negative result */
    }
    /* root-content fixtures d/e: both modes must FAIL, and the unprefixed output
     * must still be byte-identical (both readers expand LC_ROOT_CHECK at one point) */
    for (int which = 0; which < 2; which++) {
        const char *sub = which ? "e" : "d";
        char rdir[1200]; snprintf(rdir, sizeof rdir, "%s/%s", dir, sub);
        LCS_CMD("%s --check-layers %s 31 > %s/ref_%s.out", exe, rdir, dir, sub);
        int r1 = system(cmd);
        setenv("LC_SCAN_LANES", "3", 1);
        LCS_CMD("%s --scan-layers %s 31 > %s/scan_%s.out", exe, rdir, dir, sub);
        int r2 = system(cmd);
        char rp1[1300], rp2[1300];
        snprintf(rp1, sizeof rp1, "%s/ref_%s.out", dir, sub);
        snprintf(rp2, sizeof rp2, "%s/scan_%s.out", dir, sub);
        char *rb = lcs_slurp(rp1, NULL), *sb = lcs_slurp(rp2, NULL);
        char *sf = sb ? lcs_strip_pfx(sb, "[scan] ", NULL) : NULL;
        int ident = rb && sf && strcmp(rb, sf) == 0;
        /* fixture e: since the stored-last guard (2026-10-03) a root key (start_exit+1)<<16
         * is first rejected by that guard AT LAYER 0, which names the root as the layer-0
         * domain; LC_ROOT_CHECK is gated on !fail and stays quiet. Either line names it. */
        int named = rb && (which   /* G6 FV-G23-K#1: fixture e must be rejected by the stored-last guard itself; with the guard disabled it fell to the root-key line and still passed */
            ? (
               strstr(rb, "  k= 0  *** FAIL: 1 entries whose last is not an element of a pair in their mask (layer 0: the start exit)\n") != NULL)
            : strstr(rb, "layer 0 value != 1") != NULL);
        printf("  [%s root %s] sequential rc!=0: %s  scan rc!=0: %s  names the root: %s  filtered==sequential: %s\n",
               sub, which ? "key" : "value",
               r1 ? "YES" : "*** NO ***", r2 ? "YES" : "*** NO ***",
               named ? "YES" : "*** NO ***", ident ? "YES" : "*** NO ***");
        { int g6v_clean_fail(int); if (!g6v_clean_fail(r1) || !g6v_clean_fail(r2) || !named || !ident) ok = 0; }
        free(rb); free(sb); free(sf);
    }
    if (ok) { g6v_rmtree(dir); } printf("SCAN-SELFTEST: %s\n", ok ? "PASS" : "*** FAIL ***");
    return ok ? 0 : 1;
}
#undef LCS_CMD   /* scoped to lcs_selftest: it hardcodes the name `cmd` and returns 1 */

/* ==========================================================================
 * G-LADDER / T-LADDER CHECKERS
 *   --check-g-ladder FDIR GDIR [max_k]
 *   --check-t-ladder FDIR TDIR [max_k]
 *   --check-gt-selftest
 *
 * Written AGAINST documentation/GT_LADDER_FORMAT.md (published first, this
 * reader second — the same two-step discipline as --check-layers and the
 * one that surfaced F-3) and NOTHING from solve.c: the group, the pair
 * table, the budget radices, and both identities are re-derived here from
 * the published definitions, sharing only this file's already-independent
 * machinery (derive_pair_perms / lc_restrict_perms / lc_orbit_of / u192).
 *
 * What is verified, per the spec's §Invariants:
 *   g  structural: F1C5GLY1/2 magic+version, g_manifest_v1, header fields vs
 *      the manifest, v1/v2 file-size formulas, masks/off layout, canonicity,
 *      per-entry key packing / ascending order / rid < R / SUM INVARIANT /
 *      nonzero values, the stored-domain rule (last in the mask's
 *      pair-element set; start_exit at k=0), the exact seed layer n (2n
 *      sorted pair elements, rid = R-1, all values 1) and layer 0 (anchor
 *      singleton).
 *   g  identity: the f*g CUT IDENTITY at EVERY layer — sum over the layer of
 *      orbit(mask) * f(s)*g(s) (two-pointer key merge per mask; entries
 *      present in only one ladder pair with 0) == N, where N is re-derived
 *      from the f ladder's final-layer value bytes and, at full-31, must
 *      also equal the published count.
 *   t  structural: F1C5TLY1/2 magic+version, t_manifest_v1, GEOMETRY
 *      BYTE-IDENTICAL to the f layer (masks, off, keys) at every layer,
 *      every value >= 1, layer-n values exactly 1, layer-0 anchor singleton
 *      whose key is start_exit<<16 (key content added 2026-09-24, Q-780: the
 *      mirror alone let an f+t pair with matching wrong roots through; the
 *      root VALUE is covered by the k=0 identity t(root) == S_0 below).
 *   t  identity: M_j (orbit-weighted f masses = # valid depth-j prefixes)
 *      re-derived from the f ladder's bytes, M_0 == 1, and at EVERY layer
 *      sum orbit(mask) * f(s)*t(s) == S_k = sum_{j>=k} M_j — the unfolded
 *      backward recurrence t(s) = 1 + sum_c t(s.c) checked layer-to-layer
 *      (S_k = S_{k+1} + M_k) — plus t(root) == S_0 printed and checked.
 *
 * Any mismatch is a FINDING (GT_LADDER_FORMAT.md: report it, do not patch
 * around it). CENSUS DISCIPLINE (2026-08-30, FINDING_GLADDER_SKIP_IS_PASS):
 * both modes count identities EVALUATED separately from layers ITERATED,
 * print IDENTITIES_CHECKED= / IDENTITIES_SKIPPED= plus a GLADDER_RESULT= /
 * TLADDER_RESULT= token, and exit nonzero when zero identities executed or
 * any identity was skipped inside the requested range — an absent f layer
 * used to make the whole check vacuous while rc stayed 0 (a corrupt f layer
 * always failed; only ABSENCE was free). Entry-streaming; per-mask spans are buffered (a span is at
 * most 64*R entries by the key packing, ~11 MB worst-case at full-31), so
 * memory is O(nm + 64*R) per open layer. Like --check-layers this is a
 * campaign-VM tool for real ladders; the selftest runs anywhere at ~zero
 * cost on synthetic fixtures.
 * ========================================================================== */

/* ---- sequential layer-entry cursor (v1 + v2), spec-driven ---- */
typedef struct {
    FILE *f; char lab; int k;
    int is_v2; uint32_t BLK;
    uint64_t nm, ne, nblk;
    uint32_t *masks; uint64_t *off, *kidx, *vidx;
    long keys_base, vals_base, kblk_base, vblk_base;
    uint32_t *kbuf; unsigned char *vbuf, *zbuf;
    uint64_t e, bstart, bn;
} GtCur;

static void gt_close(GtCur *c) {
    if (c->f) fclose(c->f);
    free(c->masks); free(c->off); free(c->kidx); free(c->vidx);
    free(c->kbuf); free(c->vbuf); free(c->zbuf);
    memset(c, 0, sizeof *c);
}

/* open + validate header/masks/off/index against the spec; 0 ok, 1 fail. */
static int gt_open(const char *dir, const char *pfx, const char *magic7, char lab,
                   int k, uint32_t exp_n, uint32_t exp_se, uint64_t exp_plhash,
                   const int exp_b0[5], GtCur *c) {
    memset(c, 0, sizeof *c);
    c->lab = lab; c->k = k;
    char path[1024]; snprintf(path, sizeof path, "%s/%s_layer_%02d.bin", dir, pfx, k);
    c->f = fopen(path, "rb");
    if (!c->f) { printf("  [%c] k=%2d  *** FAIL: cannot open %s\n", lab, k, path); return 1; }
    int fail = 0;
    #define GTF(cond,msg,...) do{ if(!(cond)){ printf("  [%c] k=%2d  *** FAIL: " msg "\n", lab, k, ##__VA_ARGS__); fail=1; } }while(0)
    unsigned char hd[72];
    if (!lc_pread(c->f, 0, hd, 72)) { GTF(0, "short header"); gt_close(c); return 1; }
    uint32_t version, hn, hk, hse, pad; uint64_t plhash, nm64, ne64;
    memcpy(&version,hd+8,4); memcpy(&hn,hd+12,4); memcpy(&hk,hd+16,4); memcpy(&hse,hd+20,4);
    memcpy(&plhash,hd+24,8); memcpy(&nm64,hd+32,8); memcpy(&ne64,hd+40,8);
    memcpy(&pad,hd+68,4);
    int is_v1 = memcmp(hd, magic7, 7)==0 && hd[7]=='1';
    int is_v2 = memcmp(hd, magic7, 7)==0 && hd[7]=='2';
    GTF(is_v1||is_v2, "bad magic (want %.7s1/2)", magic7);
    GTF((is_v1&&version==1)||(is_v2&&version==2), "version %u disagrees with magic", version);
    GTF(hn==exp_n, "header n=%u != expected %u", hn, exp_n);
    GTF(hk==(uint32_t)k, "header k=%u != filename %d", hk, k);
    GTF(hse==exp_se, "header start_exit=%u != expected %u", hse, exp_se);
    GTF(plhash==exp_plhash, "header pl_hash=%016llx != recomputed %016llx",
        (unsigned long long)plhash, (unsigned long long)exp_plhash);
    for (int d=0; d<5; d++) { uint32_t t; memcpy(&t,hd+48+4*d,4);
        GTF((int)t==exp_b0[d], "header b0[%d]=%u != expected %d", d, t, exp_b0[d]); }
    if (is_v1) GTF(pad==0, "v1 pad=%u != 0", pad);
    if (is_v2) { GTF(pad>0, "v2 block size (pad field) is zero"); GTF(pad <= (1u<<24), "v2 block size %u exceeds the format ceiling 2^24 (F1C5_LAYER_FORMAT.md: 65536 in every shipped file)", pad); }   /* Q-1344 (Fable verify review 2, P1-1): the FV2V F04-009#7 ceiling of the two f readers, swept here; without it 24u*BLK wrapped (BLK 178956992 -> a 589-byte zbuf) and gt_next wrote a key block past it */
    if (fail) { gt_close(c); return 1; }
    c->is_v2 = is_v2; c->BLK = is_v2 ? pad : 65536;
    c->nm = nm64; c->ne = ne64;
    c->masks = malloc(c->nm*4 + 4);
    c->off   = malloc((c->nm+1)*8);
    if (!c->masks || !c->off) { GTF(0, "OOM masks/off (nm=%llu)", (unsigned long long)c->nm);
                                gt_close(c); return 1; }
    long off_off = 72 + 4*(long)c->nm;
    if (!lc_pread(c->f, 72, c->masks, c->nm*4) ||
        !lc_pread(c->f, off_off, c->off, (c->nm+1)*8)) {
        GTF(0, "short masks/off table"); gt_close(c); return 1; }
    GTF(c->off[0]==0, "off[0]=%llu != 0", (unsigned long long)c->off[0]);
    GTF(c->off[c->nm]==c->ne, "off[nm]=%llu != ne=%llu",
        (unsigned long long)c->off[c->nm], (unsigned long long)c->ne);
    for (uint64_t i=0; i<c->nm && !fail; i++) {
        if (c->off[i] > c->off[i+1]) GTF(0, "off not monotone at %llu", (unsigned long long)i);
        if (i && c->masks[i] <= c->masks[i-1]) GTF(0, "masks not strictly ascending at %llu", (unsigned long long)i);
    }
    if (fail) { gt_close(c); return 1; }
    fseek(c->f, 0, SEEK_END);
    long fsz = ftell(c->f);
    if (is_v1) {
        c->keys_base = off_off + (long)(c->nm+1)*8;
        c->vals_base = c->keys_base + (long)c->ne*4;
        GTF(fsz == (long)(80 + 12*c->nm + 28*c->ne), "v1 file size %ld != spec %llu",
            fsz, (unsigned long long)(80 + 12*c->nm + 28*c->ne));
    } else {
        c->nblk = c->ne ? (c->ne + c->BLK - 1)/c->BLK : 0;
        c->kidx = malloc((c->nblk+1)*8);
        c->vidx = malloc((c->nblk+1)*8);
        long kidx_off = off_off + (long)(c->nm+1)*8, vidx_off = kidx_off + (long)(c->nblk+1)*8;
        if (!c->kidx || !c->vidx ||
            !lc_pread(c->f, kidx_off, c->kidx, (c->nblk+1)*8) ||
            !lc_pread(c->f, vidx_off, c->vidx, (c->nblk+1)*8)) {
            GTF(0, "short kidx/vidx"); gt_close(c); return 1; }
        GTF(c->kidx[0]==0 && c->vidx[0]==0, "kidx/vidx[0] != 0");
        /* Monotone is NOT sufficient. gt_next() reads kidx[b+1]-kidx[b] bytes into
         * c->zbuf, which is sized compressBound(24*BLK)+64 — so an interior index that
         * is monotone AND leaves kidx[nblk]/vidx[nblk] (hence the exact file-size check
         * below) untouched can still name a block far larger than that buffer. Mirror
         * of the f-layer reader's per-block guard; added 2026-09-19 (Q-657) after a
         * flattened interior index overflowed the heap on the shipped selftest fixture. */
        for (uint64_t b=0; b<c->nblk && !fail; b++) {
            if (c->kidx[b+1]<c->kidx[b] || c->vidx[b+1]<c->vidx[b])
                GTF(0, "kidx/vidx not monotone at block %llu", (unsigned long long)b);
            if (fail) break;
            GTF(c->kidx[b+1]-c->kidx[b] <= compressBound((uLong)4*c->BLK),
                "key block %llu compressed size %llu > compressBound(4*BLK)",
                (unsigned long long)b, (unsigned long long)(c->kidx[b+1]-c->kidx[b]));
            GTF(c->vidx[b+1]-c->vidx[b] <= compressBound((uLong)24*c->BLK),
                "val block %llu compressed size %llu > compressBound(24*BLK)",
                (unsigned long long)b, (unsigned long long)(c->vidx[b+1]-c->vidx[b]));
        }
        c->kblk_base = 96 + 12*(long)c->nm + 16*(long)c->nblk;
        c->vblk_base = c->kblk_base + (long)c->kidx[c->nblk];
        GTF(fsz == c->vblk_base + (long)c->vidx[c->nblk], "v2 file size %ld != spec %ld",
            fsz, c->vblk_base + (long)c->vidx[c->nblk]);
    }
    if (fail) { gt_close(c); return 1; }
    c->kbuf = malloc((size_t)c->BLK*4);
    c->vbuf = malloc((size_t)c->BLK*24);
    c->zbuf = is_v2 ? malloc(compressBound((uLong)24*c->BLK)+64) : NULL;
    if (!c->kbuf || !c->vbuf || (is_v2 && !c->zbuf)) {
        GTF(0, "OOM stream buffers"); gt_close(c); return 1; }
    #undef GTF
    return 0;
}

/* next entry in file order; 1 = produced, 0 = end, -1 = error (printed). */
static int gt_next(GtCur *c, uint32_t *key, u192 *val) {
    if (c->e >= c->ne) return 0;
    if (c->e >= c->bstart + c->bn) {
        uint64_t b = c->e / c->BLK;
        c->bstart = b * c->BLK;
        c->bn = c->BLK; if (c->bstart + c->bn > c->ne) c->bn = c->ne - c->bstart;
        if (!c->is_v2) {
            if (!lc_pread(c->f, c->keys_base + (long)c->bstart*4, c->kbuf, c->bn*4) ||
                !lc_pread(c->f, c->vals_base + (long)c->bstart*24, c->vbuf, c->bn*24)) {
                printf("  [%c] k=%2d  *** FAIL: short v1 entry read\n", c->lab, c->k); return -1; }
        } else {
            uint64_t kcz = c->kidx[b+1]-c->kidx[b], vcz = c->vidx[b+1]-c->vidx[b];
            if (!lc_pread(c->f, c->kblk_base + (long)c->kidx[b], c->zbuf, kcz) ||
                lc_inflate_exact(c->kbuf, c->bn*4, c->zbuf, kcz)) {
                printf("  [%c] k=%2d  *** FAIL: key block %llu inflate/size\n",
                       c->lab, c->k, (unsigned long long)b); return -1; }
            if (!lc_pread(c->f, c->vblk_base + (long)c->vidx[b], c->zbuf, vcz) ||
                lc_inflate_exact(c->vbuf, c->bn*24, c->zbuf, vcz)) {
                printf("  [%c] k=%2d  *** FAIL: val block %llu inflate/size\n",
                       c->lab, c->k, (unsigned long long)b); return -1; }
        }
    }
    uint64_t j = c->e - c->bstart;
    *key = c->kbuf[j];
    memcpy(val, c->vbuf + j*24, 24);
    c->e++;
    return 1;
}

/* buffer span i's entries (cursor must be positioned at off[i]); count, or
 * UINT64_MAX on error / span exceeding the 64*R key-space cap. */
static uint64_t gt_read_span(GtCur *c, uint64_t i, uint32_t *keys, u192 *vals, uint64_t cap) {
    uint64_t cnt = c->off[i+1] - c->off[i];
    if (cnt > cap) {
        printf("  [%c] k=%2d  *** FAIL: mask span %llu has %llu entries > 64*R = %llu\n",
               c->lab, c->k, (unsigned long long)i, (unsigned long long)cnt, (unsigned long long)cap);
        return UINT64_MAX;
    }
    for (uint64_t j = 0; j < cnt; j++)
        if (gt_next(c, &keys[j], &vals[j]) != 1) return UINT64_MAX;
    return cnt;
}

/* per-span structural checks (spec §Invariants). allow = bitmap of permitted
 * last values (0 = skip the domain check). Returns #problems (prints once per
 * kind). */
static uint64_t gt_span_checks(char lab, int k, uint64_t cnt, const uint32_t *keys,
                               const u192 *vals, const int b0v[5], const uint32_t rad[5],
                               uint32_t R, uint64_t allow) {
    uint64_t bad = 0;
    for (uint64_t j = 0; j < cnt; j++) {
        uint32_t key = keys[j], rid = key & 0xffff, last = key >> 16;
        if (j && key <= keys[j-1]) { printf("  [%c] k=%2d  *** FAIL: keys not strictly ascending in span\n", lab, k); bad++; }
        if (key >> 22)             { printf("  [%c] k=%2d  *** FAIL: key bits 22-31 nonzero\n", lab, k); bad++; }
        if (rid >= R)              { printf("  [%c] k=%2d  *** FAIL: rid %u >= R=%u\n", lab, k, rid, R); bad++; }
        else if (lc_rid_digits(rid, b0v, rad) != k)
                                   { printf("  [%c] k=%2d  *** FAIL: rid digit-sum != k (SUM INVARIANT)\n", lab, k); bad++; }
        if (u192_zero(vals[j]))    { printf("  [%c] k=%2d  *** FAIL: zero value stored\n", lab, k); bad++; }
        if (allow && last < 64 && !((allow >> last) & 1))
                                   { printf("  [%c] k=%2d  *** FAIL: last=%u outside the stored-domain pair-element set\n", lab, k, last); bad++; }
        if (bad > 8) return bad;                    /* stop flooding */
    }
    return bad;
}

/* mask sanity + canonicity for one open cursor; orbits[] receives per-mask
 * orbit sizes. Returns #problems. */
static uint64_t gt_mask_checks(GtCur *c, uint32_t n, uint8_t rp[24][32], int geff,
                               uint8_t *orbits) {
    uint64_t bad = 0;
    for (uint64_t i = 0; i < c->nm; i++) {
        int canon; int ob = lc_orbit_of(c->masks[i], rp, geff, &canon);
        orbits[i] = (uint8_t)ob;
        if (__builtin_popcount(c->masks[i]) != c->k) bad++;
        if (n < 32 && (c->masks[i] >> n) != 0) bad++;
        if (!canon || ob == 0) bad++;
    }
    if (bad) printf("  [%c] k=%2d  *** FAIL: %llu masks fail popcount/range/canonicity\n",
                    c->lab, c->k, (unsigned long long)bad);
    uint64_t bk = lc_burnside_k(rp, geff, n, c->k);           /* KCV R10: mask list complete */
    if (c->nm != bk) {
        printf("  [%c] k=%2d  *** FAIL: mask list has %llu canonical masks; Burnside over the %d restricted pair-perms gives %llu (spec: the list is complete)\n",
               c->lab, c->k, (unsigned long long)c->nm, geff, (unsigned long long)bk);
        bad++;
    }
    return bad;
}

/* Sum all values of one layer (used for N = f final-layer sum). 0 ok. */
static int lc_sum_layer(const char *dir, const char *pfx, const char *magic7, char lab,
                        int k, uint32_t n, uint32_t se, uint64_t plh, const int b0v[5],
                        u192 *out) {
    GtCur c;
    if (gt_open(dir, pfx, magic7, lab, k, n, se, plh, b0v, &c)) return 1;
    u192 s = {{0,0,0}}; int fail = 0, r;
    uint32_t key; u192 v;
    while ((r = gt_next(&c, &key, &v)) == 1)
        if (u192_add(&s, v)) { printf("  [%c] k=%2d  *** FAIL: overflow summing layer\n", lab, k); fail = 1; }
    if (r < 0) fail = 1;
    gt_close(&c);
    *out = s;
    return fail;
}

/* Orbit-weighted mass of f layer k (the M_j of the t identity), re-derived
 * from the layer bytes. 0 ok. */
static int lc_f_mass_layer(const char *fdir, int k, uint32_t n, uint32_t se, uint64_t plh,
                           const int b0v[5], uint8_t rp[24][32], int geff, u192 *mass_out) {
    GtCur c;
    if (gt_open(fdir, "f1c5", "F1C5LAY", 'f', k, n, se, plh, b0v, &c)) return 1;
    u192 mass = {{0,0,0}};
    int fail = 0, movf = 0;
    uint8_t *orbits = malloc(c.nm ? c.nm : 1);
    if (!orbits) { gt_close(&c); return 1; }
    if (gt_mask_checks(&c, n, rp, geff, orbits)) fail = 1;
    for (uint64_t i = 0; i < c.nm && !fail; i++) {
        u192 s = {{0,0,0}};
        uint64_t cnt = c.off[i+1] - c.off[i];
        for (uint64_t j = 0; j < cnt; j++) {
            uint32_t key; u192 v;
            if (gt_next(&c, &key, &v) != 1) { fail = 1; break; }
            if (u192_add(&s, v)) movf = 1;
        }
        if (u192_mul_small(&s, orbits[i])) movf = 1;
        if (u192_add(&mass, s)) movf = 1;
    }
    if (movf) { printf("  [f] k=%2d  *** FAIL: overflow in orbit-weighted mass\n", k); fail = 1; }
    free(orbits);
    gt_close(&c);
    *mass_out = mass;
    return fail;
}

/* read + cross-check the f manifest and a g/t manifest. 0 ok. */
static int lc_gt_manifests(const char *fdir, const char *ldir, const char *pfx,
                           uint32_t *n, uint32_t *se, uint64_t *plh, uint32_t pl[64],
                           int *npl, int b0v[5], int *l_lastk) {
    uint32_t fn, fse, fpl[64], ln, lse, lpl[64];
    uint64_t fph, lph; int fnpl, lnpl, fb0[5], lb0[5], flk;
    if (lc_manifest_pfx(fdir, "f1c5", &fn, &fse, &fph, fpl, &fnpl, fb0, &flk)) {
        printf("*** FAIL: cannot read %s/f1c5_manifest.txt\n", fdir); return 1; }
    if (lc_manifest_pfx(ldir, pfx, &ln, &lse, &lph, lpl, &lnpl, lb0, l_lastk)) {
        printf("*** FAIL: cannot read %s/%s_manifest.txt (or first line is not %s_manifest_v1)\n",
               ldir, pfx, pfx); return 1; }
    int ok = (fn==ln && fse==lse && fph==lph && fnpl==lnpl);
    for (int i=0;i<5;i++) if (fb0[i]!=lb0[i]) ok=0;
    for (int i=0;i<fnpl && i<64;i++) if (fpl[i]!=lpl[i]) ok=0;
    if (!ok) { printf("*** FAIL: %s manifest disagrees with the f manifest (n/start_exit/pl/pl_hash/b0)\n", pfx); return 1; }
    if (fn < 1 || fn > 31 || fnpl != (int)fn) {
        printf("*** FAIL: manifest n=%u with %d pl entries\n", fn, fnpl); return 1; }
    uint64_t rec = lc_pl_hash(fn, fse, fpl);
    if (rec != fph) { printf("*** FAIL: pl_hash %016llx != recomputed %016llx\n",
                             (unsigned long long)fph, (unsigned long long)rec); return 1; }
    if (*l_lastk < 0 || *l_lastk > (int)fn) {
        printf("*** FAIL: %s last_complete_k=%d out of range (backward ladder: 0=complete)\n",
               pfx, *l_lastk); return 1; }
    *n=fn; *se=fse; *plh=fph; *npl=fnpl;
    for (int i=0;i<fnpl;i++) pl[i]=fpl[i];
    for (int i=0;i<5;i++) b0v[i]=fb0[i];
    return 0;
}

/* ---- g mode: one layer (structural + the f*g cut identity) ---- */
static int lc_g_layer(const char *fdir, const char *gdir, int k, uint32_t n, uint32_t se,
                      uint64_t plh, const int b0v[5], const uint32_t rad[5], uint32_t R,
                      const uint32_t *pl, uint8_t rp[24][32], int geff,
                      const u192 *expect, int have_expect,
                      u192 *g0_out, int *g0_got, int *ident_done) {
    GtCur gc, fc;
    int have_f = 0, fail = 0;
    if (gt_open(gdir, "g", "F1C5GLY", 'g', k, n, se, plh, b0v, &gc)) return 1;
    { char p[1024]; snprintf(p, sizeof p, "%s/f1c5_layer_%02d.bin", fdir, k);
      FILE *t = fopen(p, "rb");
      if (t) { fclose(t);
        if (gt_open(fdir, "f1c5", "F1C5LAY", 'f', k, n, se, plh, b0v, &fc) == 0) have_f = 1;
        else fail = 1; } }

    uint8_t *orbits = malloc(gc.nm ? gc.nm : 1);
    uint64_t cap = 64ull * R;
    uint32_t *gkeys = malloc(cap*4), *fkeys = malloc(cap*4);
    u192 *gvals = malloc(cap*sizeof(u192)), *fvals = malloc(cap*sizeof(u192));
    if (!orbits || !gkeys || !fkeys || !gvals || !fvals) {
        printf("  [g] k=%2d  *** FAIL: OOM span buffers\n", k);
        free(orbits); free(gkeys); free(fkeys); free(gvals); free(fvals);
        gt_close(&gc); if (have_f) gt_close(&fc); return 1; }

    if (gt_mask_checks(&gc, n, rp, geff, orbits)) fail = 1;
    /* spec: the f and g mask lists at a layer are identical (both = all
     * canonical popcount-k masks) */
    if (have_f && (gc.nm != fc.nm || memcmp(gc.masks, fc.masks, 4*gc.nm) != 0)) {
        printf("  [g] k=%2d  *** FAIL: g mask list differs from f mask list\n", k); fail = 1; }

    u192 acc = {{0,0,0}};
    int ovf = 0;
    uint64_t fi = 0, gi = 0, bad = 0, seed_bad = 0;
    while (!fail && (gi < gc.nm || (have_f && fi < fc.nm))) {
        int take_g = (gi < gc.nm) &&
                     (!have_f || fi >= fc.nm || gc.masks[gi] <= fc.masks[fi]);
        int take_f = have_f && (fi < fc.nm) &&
                     (gi >= gc.nm || fc.masks[fi] <= gc.masks[gi]);
        uint64_t gcnt = 0, fcnt = 0;
        uint32_t m = take_g ? gc.masks[gi] : fc.masks[fi];
        if (take_g) {
            gcnt = gt_read_span(&gc, gi, gkeys, gvals, cap);
            if (gcnt == UINT64_MAX) { fail = 1; break; }
            uint64_t allow = 0;                       /* stored-domain bitmap */
            if (k == 0) allow = 1ull << se;
            else for (uint32_t b = 0; b < n; b++)
                if ((m >> b) & 1) allow |= (1ull << PA[pl[b]]) | (1ull << PB[pl[b]]);
            bad += gt_span_checks('g', k, gcnt, gkeys, gvals, b0v, rad, R, allow);
            if (k == (int)n) {                        /* exact seed content */
                int elems[64]; uint32_t nel = 0;
                for (uint32_t b = 0; b < n; b++) { elems[nel++] = PA[pl[b]]; elems[nel++] = PB[pl[b]]; }
                for (uint32_t a2 = 1; a2 < nel; a2++) { int x = elems[a2]; uint32_t b2 = a2;
                    while (b2 > 0 && elems[b2-1] > x) { elems[b2] = elems[b2-1]; b2--; } elems[b2] = x; }
                if (gcnt != nel) seed_bad++;
                else for (uint32_t j = 0; j < nel; j++) {
                    u192 one = {{1,0,0}};
                    if (gkeys[j] != (((uint32_t)elems[j] << 16) | (R-1)) || !u192_eq(gvals[j], one))
                        seed_bad++;
                }
            }
            if (k == 0) {                             /* anchor singleton -> g(0) */
                if (gc.nm != 1 || gc.masks[0] != 0 || gcnt != 1 || gkeys[0] != (se << 16)) {
                    printf("  [g] k= 0  *** FAIL: layer 0 is not the anchor singleton\n"); fail = 1; }
                else { *g0_out = gvals[0]; *g0_got = 1; }
            }
        }
        if (take_f) {
            fcnt = gt_read_span(&fc, fi, fkeys, fvals, cap);
            if (fcnt == UINT64_MAX) { fail = 1; break; }
        }
        if (take_g && take_f) {                       /* matched mask: key merge */
            u192 msum = {{0,0,0}};
            uint64_t a2 = 0, b2 = 0;
            while (a2 < fcnt && b2 < gcnt) {
                if (fkeys[a2] < gkeys[b2]) a2++;
                else if (gkeys[b2] < fkeys[a2]) b2++;
                else {
                    u192 p = u192_mul(fvals[a2], gvals[b2], &ovf);
                    if (u192_add(&msum, p)) ovf = 1;
                    a2++; b2++;
                }
            }
            if (u192_mul_small(&msum, orbits[gi])) ovf = 1;
            if (u192_add(&acc, msum)) ovf = 1;
        }
        if (take_g) gi++;
        if (take_f) fi++;
    }
    if (bad) fail = 1;
    if (seed_bad) { printf("  [g] k=%2d  *** FAIL: seed layer content wrong (%llu deviations from "
                           "2n sorted pair elements, rid=R-1, value 1)\n",
                           k, (unsigned long long)seed_bad); fail = 1; }
    if (ovf)  { printf("  [g] k=%2d  *** FAIL: 192-bit overflow in f*g identity\n", k); fail = 1; }

    if (!fail && have_f && have_expect) {
        int ok = u192_eq(acc, *expect);
        char a[64], e[64]; u192_print(acc, a); u192_print(*expect, e);
        printf("  k=%2d  g nm=%-7llu ne=%-10llu %s  Σ orbit·f·g = %s (expect N = %s)  %s\n",
               k, (unsigned long long)gc.nm, (unsigned long long)gc.ne, gc.is_v2?"v2":"v1",
               a, e, ok ? "OK" : "*** MISMATCH ***");
        *ident_done = 1;
        if (!ok) fail = 1;
    } else if (!fail) {
        printf("  k=%2d  g nm=%-7llu ne=%-10llu %s  structural OK (identity skipped: %s)\n",
               k, (unsigned long long)gc.nm, (unsigned long long)gc.ne, gc.is_v2?"v2":"v1",
               have_f ? "no expected N" : "f layer absent");
    }
    free(orbits); free(gkeys); free(fkeys); free(gvals); free(fvals);
    gt_close(&gc); if (have_f) gt_close(&fc);
    return fail;
}

static int lc_check_g(const char *fdir, const char *gdir, int maxk) {
    printf("======================================================================\n");
    printf("verify.c --check-g-ladder : spec-driven independent g-ladder verifier\n");
    printf("written against documentation/GT_LADDER_FORMAT.md; shares no code with solve.c\n");
    printf("======================================================================\n");
    uint32_t n, se, pl[64]; uint64_t plh; int npl, b0v[5], glk;
    if (lc_gt_manifests(fdir, gdir, "g", &n, &se, &plh, pl, &npl, b0v, &glk)) return 1;
    printf("manifests: n=%u start_exit=%u b0=(%d,%d,%d,%d,%d)  g last_complete_k=%d (0=complete; layers %d..%u present)\n",
           n, se, b0v[0], b0v[1], b0v[2], b0v[3], b0v[4], glk, glk, n);
    if (!derive_pair_perms()) return 1;
    static uint8_t rp[24][32];
    int geff = lc_restrict_perms(pl, n, rp);
    if (geff < 0) { printf("*** FAIL: restricted pair-perms are not a group\n"); return 1; }
    printf("group    : 48 -> 24 induced pair-perms -> %d distinct on this run's %u pairs\n", geff, n);
    uint32_t rad[5], R; lc_radix(b0v, rad, &R);

    /* N re-derived from the f ladder's final-layer bytes */
    u192 expect = {{0,0,0}}; int have_expect = 0, fails = 0;
    { char p[1024]; snprintf(p, sizeof p, "%s/f1c5_layer_%02u.bin", fdir, n);
      FILE *t = fopen(p, "rb");
      if (t) { fclose(t);
        if (lc_sum_layer(fdir, "f1c5", "F1C5LAY", 'f', (int)n, n, se, plh, b0v, &expect) == 0) {
            have_expect = 1;
            char d[64]; u192_print(expect, d);
            printf("expect N : Σ f(layer %u) = %s  (from the f ladder's value bytes)\n", n, d);
            if (n == 31) {
                u192 pub = u192_dec(LC_PUBLISHED_COUNT);
                int ok = u192_eq(expect, pub);
                printf("           vs published |C1∩C2∩C4∩C5| %s\n", ok ? "MATCH" : "*** MISMATCH ***");
                if (!ok) fails++;
            }
        } else fails++;
      } else printf("expect N : f layer %u absent — per-layer identity will be skipped\n", n);
    }
    printf("----------------------------------------------------------------------\n");
    u192 g0 = {{0,0,0}}; int g0_got = 0, checked = 0;
    int ident_checked = 0, ident_skipped = 0, absent_ok = 0;
    int hi = (maxk < (int)n) ? maxk : (int)n;
    for (int k = 0; k <= hi; k++) {
        char p[1024]; snprintf(p, sizeof p, "%s/g_layer_%02d.bin", gdir, k);
        FILE *t = fopen(p, "rb");
        if (!t) {
            if (k >= glk) { printf("  k=%2d  *** FAIL: g layer missing but manifest promises layers %d..%u\n", k, glk, n); fails++; }
            else absent_ok++;
            continue;
        }
        fclose(t);
        int idone = 0;
        fails += lc_g_layer(fdir, gdir, k, n, se, plh, b0v, rad, R, pl, rp, geff,
                            &expect, have_expect, &g0, &g0_got, &idone);
        checked++;
        if (idone) ident_checked++; else ident_skipped++;
    }
    printf("----------------------------------------------------------------------\n");
    if (g0_got && have_expect) {
        int ok = u192_eq(g0, expect);
        char a[64]; u192_print(g0, a);
        printf("g(0) = %s  %s the f-ladder total (whole-space count from the suffix side)\n",
               a, ok ? "MATCHES" : "*** DOES NOT MATCH ***");
        if (!ok) fails++;
    }
    /* FINDING_GLADDER_SKIP_IS_PASS (2026-08-30): a skipped identity used to be a
     * silent pass — f-layer ABSENCE set have_f/have_expect without touching
     * `fails`, and the RESULT line counted the skipped layers among the
     * verified. Census: EVALUATED is counted separately from ITERATED, the
     * verdict states the evaluated count, and the check goes RED when zero
     * identities executed or any skip fell inside the requested range.
     * SCOPE OF A PASS (Codex KCV R19, 2026-09-29): GLADDER_RESULT=PASS says the
     * identity held at IDENTITIES_CHECKED= layers and no more. A seed-only
     * ladder, or max_k = 0, passes with IDENTITIES_CHECKED=1. A caller that means
     * "the whole ladder" must also require IDENTITIES_CHECKED=n+1 (32 at full
     * 31), as the TR-12 reproduction battery's predicate does. */
    printf("census   : range k=0..%d: %d layer(s) evaluated, %d absent per manifest "
           "(last_complete_k=%d);\n"
           "           f·g cut identity EVALUATED at %d and SKIPPED at %d of the %d evaluated\n",
           hi, checked, absent_ok, glk, ident_checked, ident_skipped, checked);
    if (checked == 0) {
        printf("*** FAIL: ZERO g layers evaluated in the requested range — nothing was verified\n");
        fails++;
    } else if (ident_checked == 0) {
        printf("*** FAIL: ZERO f·g cut identities evaluated — structural checks alone do not\n"
               "          verify the identity; an absent f ladder must be a failure, not a skip\n");
        fails++;
    }
    if (ident_skipped > 0) {
        printf("*** FAIL: the f·g cut identity was SKIPPED at %d present layer(s) inside the\n"
               "          requested range (absent f layer / no expected N)\n", ident_skipped);
        fails++;
    }
    if (fails == 0)
        printf("RESULT: %d g layer(s) verified — headers, layout, canonicity, stored domain,\n"
               "        sum invariant, seed/anchor content — and the f·g cut identity\n"
               "        EVALUATED at %d of %d checked layer(s) (0 skipped).\n",
               checked, ident_checked, checked);
    else
        printf("RESULT: *** %d FAILURE(S) *** — a finding. Report it; do not patch around it.\n", fails);
    printf("IDENTITIES_CHECKED=%d\n", ident_checked);
    printf("IDENTITIES_SKIPPED=%d\n", ident_skipped);
    printf("GLADDER_RESULT=%s\n", fails ? "FAIL" : "PASS");
    printf("======================================================================\n");
    return fails ? 1 : 0;
}

/* ---- t mode: one layer (geometry mirror + the f*t node identity) ---- */
static int lc_t_layer(const char *fdir, const char *tdir, int k, uint32_t n, uint32_t se, const uint32_t *pl,   /* pl: G5b F12-014#1 */
                      uint64_t plh, const int b0v[5], const uint32_t rad[5], uint32_t R,
                      uint8_t rp[24][32], int geff,
                      const u192 *Sk, int have_S, u192 *troot_out, int *troot_got,
                      int *ident_done) {
    GtCur tc, fc;
    if (gt_open(tdir, "t", "F1C5TLY", 't', k, n, se, plh, b0v, &tc)) return 1;
    if (gt_open(fdir, "f1c5", "F1C5LAY", 'f', k, n, se, plh, b0v, &fc)) {
        printf("  [t] k=%2d  *** FAIL: the f layer is required (t inherits f geometry)\n", k);
        gt_close(&tc); return 1; }
    int fail = 0;
    if (tc.nm != fc.nm || memcmp(tc.masks, fc.masks, 4*tc.nm) != 0 ||
        memcmp(tc.off, fc.off, 8*(tc.nm+1)) != 0) {
        printf("  [t] k=%2d  *** FAIL: GEOMETRY (masks/off) differs from the f layer\n", k);
        gt_close(&tc); gt_close(&fc); return 1; }
    uint8_t *orbits = malloc(tc.nm ? tc.nm : 1);
    if (!orbits) { gt_close(&tc); gt_close(&fc); return 1; }
    if (gt_mask_checks(&tc, n, rp, geff, orbits)) fail = 1;

    u192 acc = {{0,0,0}};
    int ovf = 0;
    uint64_t bad_key = 0, bad_rid = 0, bad_zero = 0, bad_seed = 0;
    uint64_t bad_tdom = 0, tdom_chk = 0, t_streamed = 0;   /* TODO-1 (Q-902): placed-pair membership, its own counted line */
    uint32_t troot_key = 0;
    for (uint64_t i = 0; i < tc.nm && !fail; i++) {
        u192 msum = {{0,0,0}}; uint32_t prev_tk = 0;
        uint64_t cnt = tc.off[i+1] - tc.off[i];
        for (uint64_t j = 0; j < cnt; j++) {
            uint32_t fk, tk; u192 fv, tv; int g5b_last_in_mask(uint32_t, uint32_t, int, uint32_t, const uint32_t *, uint32_t);
            if (gt_next(&fc, &fk, &fv) != 1 || gt_next(&tc, &tk, &tv) != 1) { fail = 1; break; }
            if (fk != tk || (tk >> 22) || (j && tk <= prev_tk)) { bad_key++; } prev_tk = tk;   /* G5b F12-014#1: the gt_span_checks guards (ascending keys) */
            tdom_chk++; t_streamed++; if (!g5b_last_in_mask(tk >> 16, tc.masks[i], k, se, pl, n)) bad_tdom++;   /* G5b F12-014#1 / TODO-1: last in the mask's placed pairs, counted */
            uint32_t rid = tk & 0xffff;
            if (rid >= R || lc_rid_digits(rid, b0v, rad) != k) bad_rid++;
            if (u192_zero(tv)) bad_zero++;
            if (k == (int)n) { u192 one = {{1,0,0}}; if (!u192_eq(tv, one)) bad_seed++; }
            if (k == 0 && i == 0 && j == 0) { *troot_out = tv; *troot_got = 1; troot_key = tk; }
            u192 p = u192_mul(fv, tv, &ovf);
            if (u192_add(&msum, p)) ovf = 1;
        }
        if (u192_mul_small(&msum, orbits[i])) ovf = 1;
        if (u192_add(&acc, msum)) ovf = 1;
    }
    #define TCF(cnt,msg) do{ if (cnt) { printf("  [t] k=%2d  *** FAIL: %llu %s\n", k, (unsigned long long)(cnt), msg); fail=1; } }while(0)
    TCF(bad_key,  "entries whose key differs from the f layer or is not strictly ascending in its span");
    TCF(bad_tdom, "entries whose last is not an element of a pair in their mask (layer 0: the start exit)");
    LC_DOM_CHK = (t_streamed == tc.ne) ? tdom_chk : 0; LC_DOM_BAD = bad_tdom; LC_DOM_NE = tc.ne;   /* TODO-1: read by lc_check_t */
    if (t_streamed == tc.ne && tdom_chk != tc.ne) { printf("  [t] k=%2d  *** FAIL: placed-pair membership of last tested on %llu of %llu entries\n", k, (unsigned long long)tdom_chk, (unsigned long long)tc.ne); fail = 1; }
    TCF(bad_rid,  "entries with rid >= R or digit-sum != k (SUM INVARIANT)");
    TCF(bad_zero, "zero t values (every node count is >= 1)");
    TCF(bad_seed, "seed-layer values != 1");
    #undef TCF
    if (ovf) { printf("  [t] k=%2d  *** FAIL: 192-bit overflow in f*t identity\n", k); fail = 1; }
    if (k == 0 && !fail && (tc.nm != 1 || tc.masks[0] != 0 || tc.ne != 1)) {
        printf("  [t] k= 0  *** FAIL: layer 0 is not the anchor singleton\n"); fail = 1; }
    /* ANCHOR KEY CONTENT (2026-09-24, Q-780; the t-mode sibling of LC_ROOT_CHECK).
     * GT_LADDER_FORMAT.md: t layer 0 is exactly {mask 0, key start_exit<<16, value
     * t(root)}. The shape test above and the per-entry legs (last<64, rid 0 =
     * digit-sum 0, key == the f layer's key) never compared the key with the
     * manifest's start_exit, and lc_f_mass_layer reads no keys, so an f+t pair whose
     * roots both named the wrong exit passed this mode (--check-gt-selftest leg [12]
     * returned rc 0 before this check). The VALUE needs no new check: the k=0 f·t
     * identity below reduces to t(root) = S_0 and the tail re-checks t(root)
     * (leg [13]). Nothing from solve.c is used. */
    if (k == 0 && !fail && troot_key != (se << 16)) {
        printf("  [t] k= 0  *** FAIL: layer 0 key=0x%08x != start_exit<<16 = 0x%08x\n",
               (unsigned)troot_key, (unsigned)(se << 16)); fail = 1; }

    if (!fail && have_S) {
        int ok = u192_eq(acc, *Sk);
        char a[64], e[64]; u192_print(acc, a); u192_print(*Sk, e);
        printf("  k=%2d  t nm=%-7llu ne=%-10llu %s  Σ orbit·f·t = %s (expect nodes at depth ≥%d = %s)  %s\n",
               k, (unsigned long long)tc.nm, (unsigned long long)tc.ne, tc.is_v2?"v2":"v1",
               a, k, e, ok ? "OK" : "*** MISMATCH ***");
        *ident_done = 1;
        if (!ok) fail = 1;
    } else if (!fail) {
        printf("  k=%2d  t nm=%-7llu ne=%-10llu %s  structural+geometry OK (identity skipped: M_j incomplete)\n",
               k, (unsigned long long)tc.nm, (unsigned long long)tc.ne, tc.is_v2?"v2":"v1");
    }
    free(orbits);
    gt_close(&tc); gt_close(&fc);
    return fail;
}

static int lc_check_t(const char *fdir, const char *tdir, int maxk) {
    printf("======================================================================\n");
    printf("verify.c --check-t-ladder : spec-driven independent t-ladder verifier\n");
    printf("written against documentation/GT_LADDER_FORMAT.md; shares no code with solve.c\n");
    printf("======================================================================\n");
    uint32_t n, se, pl[64]; uint64_t plh; int npl, b0v[5], tlk;
    if (lc_gt_manifests(fdir, tdir, "t", &n, &se, &plh, pl, &npl, b0v, &tlk)) return 1;
    printf("manifests: n=%u start_exit=%u b0=(%d,%d,%d,%d,%d)  t last_complete_k=%d (0=complete; layers %d..%u present)\n",
           n, se, b0v[0], b0v[1], b0v[2], b0v[3], b0v[4], tlk, tlk, n);
    if (!derive_pair_perms()) return 1;
    static uint8_t rp[24][32];
    int geff = lc_restrict_perms(pl, n, rp);
    if (geff < 0) { printf("*** FAIL: restricted pair-perms are not a group\n"); return 1; }
    printf("group    : 48 -> 24 induced pair-perms -> %d distinct on this run's %u pairs\n", geff, n);
    uint32_t rad[5], R; lc_radix(b0v, rad, &R);

    /* M_j = orbit-weighted f masses (exact # valid prefixes at depth j),
     * re-derived from the f ladder's bytes; S_k = Σ_{j>=k} M_j. */
    int fails = 0, have_S = 1;
    u192 M[32], S[33];
    for (uint32_t j = 0; j <= n; j++) {
        char p[1024]; snprintf(p, sizeof p, "%s/f1c5_layer_%02u.bin", fdir, j);
        FILE *t = fopen(p, "rb");
        if (!t) { printf("M pass   : f layer %u absent — identities will be skipped\n", j); have_S = 0; break; }
        fclose(t);
        if (lc_f_mass_layer(fdir, (int)j, n, se, plh, b0v, rp, geff, &M[j])) { fails++; have_S = 0; break; }
    }
    if (have_S) {
        u192 one = {{1,0,0}};
        if (!u192_eq(M[0], one)) { printf("*** FAIL: M_0 != 1 (f layer 0 defect)\n"); fails++; }
        if (n == 31) {
            u192 pub = u192_dec(LC_PUBLISHED_COUNT);
            int ok = u192_eq(M[n], pub);
            printf("M pass   : M_31 vs published count %s\n", ok ? "MATCH" : "*** MISMATCH ***");
            if (!ok) fails++;
        }
        int sovf = 0;
        S[n+1] = (u192){{0,0,0}};
        for (int k = (int)n; k >= 0; k--) { S[k] = S[k+1]; if (u192_add(&S[k], M[k])) sovf = 1; }
        if (sovf) { printf("*** FAIL: overflow accumulating S_k\n"); fails++; have_S = 0; }
        else { char d[64]; u192_print(S[0], d);
               printf("M pass   : all %u f masses re-derived; total search-tree size S_0 = %s\n", n+1, d); }
    }
    printf("----------------------------------------------------------------------\n");
    u192 troot = {{0,0,0}}; int troot_got = 0, checked = 0;
    int ident_checked = 0, ident_skipped = 0, absent_ok = 0;
    uint64_t tdom_sum = 0, tdom_bad = 0, tne_ok = 0;   /* TODO-1 counted lines */
    int hi = (maxk < (int)n) ? maxk : (int)n;
    for (int k = 0; k <= hi; k++) {
        char p[1024]; snprintf(p, sizeof p, "%s/t_layer_%02d.bin", tdir, k);
        FILE *t = fopen(p, "rb");
        if (!t) {
            if (k >= tlk) { printf("  k=%2d  *** FAIL: t layer missing but manifest promises layers %d..%u\n", k, tlk, n); fails++; }
            else absent_ok++;
            continue;
        }
        fclose(t);
        int idone = 0;
        LC_DOM_CHK = 0; LC_DOM_BAD = 0; LC_DOM_NE = 0;
        int tr = lc_t_layer(fdir, tdir, k, n, se, pl, plh, b0v, rad, R, rp, geff,
                            have_S ? &S[k] : NULL, have_S, &troot, &troot_got, &idone);
        fails += tr;
        tdom_bad += LC_DOM_BAD;
        if (!tr) { tdom_sum += LC_DOM_CHK; tne_ok += LC_DOM_NE; }
        checked++;
        if (idone) ident_checked++; else ident_skipped++;
    }
    printf("----------------------------------------------------------------------\n");
    if (troot_got) {
        char a[64]; u192_print(troot, a);
        if (have_S) {
            int ok = u192_eq(troot, S[0]);
            printf("t(root) = %s  %s Σ M_j (the whole search-tree size, re-derived from f)\n",
                   a, ok ? "MATCHES" : "*** DOES NOT MATCH ***");
            if (!ok) fails++;
        } else printf("t(root) = %s  (no independent Σ M_j available)\n", a);
    }
    /* FINDING_GLADDER_SKIP_IS_PASS (2026-08-30): same census as the g mode. An
     * f layer absent even BEYOND max_k kills have_S and used to skip every
     * identity in range while rc stayed 0 (the V2-F59 #3 half Fable caught).
     * EVALUATED is counted separately from ITERATED; zero evaluations or any
     * skip inside the requested range is a failure. */
    printf("census   : range k=0..%d: %d layer(s) evaluated, %d absent per manifest "
           "(last_complete_k=%d);\n"
           "           f·t node identity EVALUATED at %d and SKIPPED at %d of the %d evaluated\n",
           hi, checked, absent_ok, tlk, ident_checked, ident_skipped, checked);
    if (checked == 0) {
        printf("*** FAIL: ZERO t layers evaluated in the requested range — nothing was verified\n");
        fails++;
    } else if (ident_checked == 0) {
        printf("*** FAIL: ZERO f·t node identities evaluated — an incomplete f ladder (any\n"
               "          absent f layer, even beyond max_k) must be a failure, not a skip\n");
        fails++;
    }
    if (tdom_sum != tne_ok) {   /* TODO-1: the membership test ran on every entry of every clean t layer */
        printf("*** FAIL: placed-pair membership tested on %llu entries of the %llu in clean t layers\n",
               (unsigned long long)tdom_sum, (unsigned long long)tne_ok);
        fails++;
    }
    if (ident_skipped > 0) {
        printf("*** FAIL: the f·t node identity was SKIPPED at %d present layer(s) inside the\n"
               "          requested range (M_j incomplete)\n", ident_skipped);
        fails++;
    }
    if (fails == 0)
        printf("RESULT: %d t layer(s) verified — headers, byte-exact f-geometry mirror,\n"
               "        values >= 1, seed/anchor content — and the f·t node identity\n"
               "        (recurrence unfolded, S_k = S_{k+1} + M_k) EVALUATED at %d of %d\n"
               "        checked layer(s) (0 skipped).\n", checked, ident_checked, checked);
    else
        printf("RESULT: *** %d FAILURE(S) *** — a finding. Report it; do not patch around it.\n", fails);
    printf("IDENTITIES_CHECKED=%d\n", ident_checked);
    printf("IDENTITIES_SKIPPED=%d\n", ident_skipped);
    printf("LAST_IN_PLACED_PAIR_CHECKED=%llu\n", (unsigned long long)tdom_sum);   /* TODO-1 (Q-902) */
    printf("LAST_NOT_IN_PLACED_PAIR=%llu\n", (unsigned long long)tdom_bad);
    printf("TLADDER_RESULT=%s\n", fails ? "FAIL" : "PASS");
    printf("======================================================================\n");
    return fails ? 1 : 0;
}

/* ==========================================================================
 * G/T SELF-TEST (--check-gt-selftest): builds a COMPLETE, CONSISTENT f+g+t
 * fixture by brute force from the published definitions, then round-trips it
 * through the spec-driven checkers, plus corruption legs that must FAIL.
 *
 * The fixture instance is deliberately NON-TRIVIAL: pl = {10,15,20,23,27,29}
 * is a single 6-pair orbit of the TR-11 §2 action (so the restricted group
 * is transitive: geff = 6, single-bit masks have orbit 6, two-bit masks
 * split into orbits with |stab| in {1,2}), the budget b0 = (0,0,1,2,3)
 * spans three boundary classes including d=6, and under it the instance has
 * 252 DEAD-END states (valid prefixes with g = 0) — exactly the f/t vs g
 * domain difference the t-ladder exists for. Anchors (cross-derived by an
 * independent Python implementation of the same definitions, 2026-07-24):
 * N = 96, t(root) = 1285, M = (1,12,72,288,528,288,96). The generator here
 * is a plain RAW-STATE DP (no quotient); the checkers then re-aggregate
 * through the canonical-mask + orbit-weight machinery — so a pass exercises
 * canonicalization, stabilizer weighting, domain rules, both identities,
 * and the v1/v2 codecs against known values.
 * ========================================================================== */
#define GTS_NP 6
static const uint32_t gts_pl[GTS_NP] = {10, 15, 20, 23, 27, 29};
static const int gts_b0[5] = {0, 0, 1, 2, 3};     /* Σ = 6 = n; R = 24 */
#define GTS_SE 0
#define GTS_N_EXPECT 96u
#define GTS_TROOT_EXPECT 1285u
#define GTS_DEAD_EXPECT 252u
static const uint64_t gts_M_expect[GTS_NP+1] = {1, 12, 72, 288, 528, 288, 96};

/* raw-state DP tables, index (mask, last, rid) */
#define GTS_IX(m,l,r,R) ((((uint64_t)(m)*64u + (uint32_t)(l)) * (R)) + (r))

static void gts_write_v1(const char *dir, const char *pfx, const char *magic8,
                         int k, uint64_t plh, const uint32_t *masks, uint64_t nm,
                         const uint64_t *off, const uint32_t *keys, const u192 *vals,
                         uint64_t ne) {
    unsigned char hd[72]; memset(hd, 0, 72);
    memcpy(hd, magic8, 8);
    uint32_t v = (uint32_t)(magic8[7] - '0'); memcpy(hd+8, &v, 4);
    uint32_t n = GTS_NP, se = GTS_SE, kk = (uint32_t)k;
    memcpy(hd+12, &n, 4); memcpy(hd+16, &kk, 4); memcpy(hd+20, &se, 4);
    memcpy(hd+24, &plh, 8); memcpy(hd+32, &nm, 8); memcpy(hd+40, &ne, 8);
    for (int c = 0; c < 5; c++) { uint32_t t = (uint32_t)gts_b0[c]; memcpy(hd+48+4*c, &t, 4); }
    char path[1024]; snprintf(path, sizeof path, "%s/%s_layer_%02d.bin", dir, pfx, k);
    FILE *f = fopen(path, "wb");
    lc_wr(f, hd, 72); lc_wr(f, masks, nm*4); lc_wr(f, off, (nm+1)*8);
    lc_wr(f, keys, ne*4);
    for (uint64_t i = 0; i < ne; i++) lc_wr(f, &vals[i], 24);
    fclose(f);
}

static void gts_write_v2(const char *dir, const char *pfx, const char *magic8,
                         int k, uint64_t plh, const uint32_t *masks, uint64_t nm,
                         const uint64_t *off, const uint32_t *keys, const u192 *vals,
                         uint64_t ne, uint32_t BLK) {
    unsigned char hd[72]; memset(hd, 0, 72);
    memcpy(hd, magic8, 8);
    uint32_t v = (uint32_t)(magic8[7] - '0'); memcpy(hd+8, &v, 4);
    uint32_t n = GTS_NP, se = GTS_SE, kk = (uint32_t)k;
    memcpy(hd+12, &n, 4); memcpy(hd+16, &kk, 4); memcpy(hd+20, &se, 4);
    memcpy(hd+24, &plh, 8); memcpy(hd+32, &nm, 8); memcpy(hd+40, &ne, 8);
    for (int c = 0; c < 5; c++) { uint32_t t = (uint32_t)gts_b0[c]; memcpy(hd+48+4*c, &t, 4); }
    memcpy(hd+68, &BLK, 4);
    uint64_t nblk = ne ? (ne + BLK - 1)/BLK : 0;
    uint64_t *kidx = calloc(nblk+1, 8), *vidx = calloc(nblk+1, 8);
    unsigned char *zk = malloc((nblk?nblk:1) * compressBound((uLong)4*BLK));
    unsigned char *zv = malloc((nblk?nblk:1) * compressBound((uLong)24*BLK));
    unsigned char *tmp = malloc(24u*BLK);
    uint64_t zkn = 0, zvn = 0;
    for (uint64_t b = 0; b < nblk; b++) {
        uint64_t bs = b*BLK, bn = (bs + BLK <= ne) ? BLK : ne - bs;
        uLongf zl = compressBound((uLong)4*BLK);
        compress2(zk + zkn, &zl, (const Bytef*)(keys + bs), bn*4, 6);
        zkn += zl; kidx[b+1] = zkn;
        for (uint64_t j = 0; j < bn; j++) memcpy(tmp + j*24, &vals[bs+j], 24);
        zl = compressBound((uLong)24*BLK);
        compress2(zv + zvn, &zl, tmp, bn*24, 6);
        zvn += zl; vidx[b+1] = zvn;
    }
    char path[1024]; snprintf(path, sizeof path, "%s/%s_layer_%02d.bin", dir, pfx, k);
    FILE *f = fopen(path, "wb");
    lc_wr(f, hd, 72); lc_wr(f, masks, nm*4); lc_wr(f, off, (nm+1)*8);
    lc_wr(f, kidx, (nblk+1)*8); lc_wr(f, vidx, (nblk+1)*8);
    lc_wr(f, zk, zkn); lc_wr(f, zv, zvn);
    fclose(f);
    free(kidx); free(vidx); free(zk); free(zv); free(tmp);
}

static void gts_write_manifest(const char *dir, const char *pfx, uint64_t plh, int lastk) {
    char path[1024]; snprintf(path, sizeof path, "%s/%s_manifest.txt", dir, pfx);
    FILE *f = fopen(path, "w");
    fprintf(f, "%s_manifest_v1\nn=%d\nstart_exit=%d\npl=", pfx, GTS_NP, GTS_SE);
    for (int i = 0; i < GTS_NP; i++) fprintf(f, "%s%u", i ? "," : "", gts_pl[i]);
    fprintf(f, "\npl_hash=%016llx\nb0=%d,%d,%d,%d,%d\nlast_complete_k=%d\n",
            (unsigned long long)plh, gts_b0[0], gts_b0[1], gts_b0[2], gts_b0[3], gts_b0[4], lastk);
    fclose(f);
}

/* assemble layer k of one ladder from a raw-value table and write it (v1).
 * kind: 0 = f (all last with tab>0), 1 = g (pair-element domain), 2 = t
 * (f geometry via tabf, values from tab). */
static void gts_emit_layer(const char *dir, const char *pfx, const char *magic8, int kind,
                           int k, uint64_t plh, uint32_t R, const uint64_t *tab,
                           const uint64_t *tabf, uint8_t rp[24][32], int geff,
                           uint32_t *masks_out, uint64_t *nm_out, uint64_t *off_out,
                           uint32_t *keys_out, u192 *vals_out, uint64_t *ne_out) {
    const int pa[GTS_NP] = {PA[gts_pl[0]], PA[gts_pl[1]], PA[gts_pl[2]],
                            PA[gts_pl[3]], PA[gts_pl[4]], PA[gts_pl[5]]};
    const int pb[GTS_NP] = {PB[gts_pl[0]], PB[gts_pl[1]], PB[gts_pl[2]],
                            PB[gts_pl[3]], PB[gts_pl[4]], PB[gts_pl[5]]};
    uint64_t nm = 0, ne = 0;
    for (uint32_t m = 0; m < (1u << GTS_NP); m++) {
        if (__builtin_popcount(m) != k) continue;
        int canon; lc_orbit_of(m, rp, geff, &canon);
        if (!canon) continue;
        masks_out[nm] = m;
        off_out[nm] = ne;
        if (kind == 1) {                       /* g: domain-restricted last */
            int dom[64]; uint32_t nd = 0;
            if (k == 0) dom[nd++] = GTS_SE;
            else for (int b = 0; b < GTS_NP; b++)
                if ((m >> b) & 1) { dom[nd++] = pa[b]; dom[nd++] = pb[b]; }
            for (uint32_t a = 1; a < nd; a++) { int x = dom[a]; uint32_t b2 = a;
                while (b2 > 0 && dom[b2-1] > x) { dom[b2] = dom[b2-1]; b2--; } dom[b2] = x; }
            for (uint32_t d = 0; d < nd; d++)
                for (uint32_t r = 0; r < R; r++) {
                    uint64_t v = tab[GTS_IX(m, dom[d], r, R)];
                    if (!v) continue;
                    keys_out[ne] = ((uint32_t)dom[d] << 16) | r;
                    vals_out[ne] = (u192){{v, 0, 0}};
                    ne++;
                }
        } else {                               /* f or t: f-domain geometry */
            for (int l = 0; l < 64; l++)
                for (uint32_t r = 0; r < R; r++) {
                    if (!tabf[GTS_IX(m, l, r, R)]) continue;
                    uint64_t v = tab[GTS_IX(m, l, r, R)];
                    keys_out[ne] = ((uint32_t)l << 16) | r;
                    vals_out[ne] = (u192){{v, 0, 0}};
                    ne++;
                }
        }
        nm++;
    }
    off_out[nm] = ne;
    *nm_out = nm; *ne_out = ne;
    gts_write_v1(dir, pfx, magic8, k, plh, masks_out, nm, off_out, keys_out, vals_out, ne);
}

static int lc_gt_selftest(void) {
    printf("verify.c --check-gt-selftest : brute-force f+g+t fixture, spec round-trip, corruption legs\n");
    if (!build_pairs() || !derive_pair_perms()) return 1;
    static uint8_t rp[24][32];
    uint32_t pl32[GTS_NP]; for (int i = 0; i < GTS_NP; i++) pl32[i] = gts_pl[i];
    int geff = lc_restrict_perms(pl32, GTS_NP, rp);
    uint32_t rad[5], R; lc_radix(gts_b0, rad, &R);
    uint64_t plh = lc_pl_hash(GTS_NP, GTS_SE, pl32);
    const int pa[GTS_NP] = {PA[gts_pl[0]], PA[gts_pl[1]], PA[gts_pl[2]],
                            PA[gts_pl[3]], PA[gts_pl[4]], PA[gts_pl[5]]};
    const int pb[GTS_NP] = {PB[gts_pl[0]], PB[gts_pl[1]], PB[gts_pl[2]],
                            PB[gts_pl[3]], PB[gts_pl[4]], PB[gts_pl[5]]};

    /* ---- brute-force raw-state DPs from the published definitions ---- */
    const uint64_t TSZ = GTS_IX((1u<<GTS_NP)-1, 63, R-1, R) + 1;
    uint64_t *tf = calloc(TSZ, 8), *tg = calloc(TSZ, 8), *tt = calloc(TSZ, 8);
    if (!tf || !tg || !tt) { printf("*** FAIL: OOM DP tables\n"); return 1; }
    tf[GTS_IX(0, GTS_SE, 0, R)] = 1;                      /* forward f */
    for (int k = 0; k < GTS_NP; k++)
        for (uint32_t m = 0; m < (1u << GTS_NP); m++) {
            if (__builtin_popcount(m) != k) continue;
            for (int l = 0; l < 64; l++)
                for (uint32_t r = 0; r < R; r++) {
                    uint64_t v = tf[GTS_IX(m, l, r, R)];
                    if (!v) continue;
                    for (int i = 0; i < GTS_NP; i++) {
                        if ((m >> i) & 1) continue;
                        for (int o = 0; o < 2; o++) {
                            int e = o ? pb[i] : pa[i], x = o ? pa[i] : pb[i];
                            int d = hamming(l, e), ci = cls_ix(d);
                            if (d == 5 || d == 0 || ci < 0) continue;
                            if ((r / rad[ci]) % (uint32_t)(gts_b0[ci]+1) >= (uint32_t)gts_b0[ci]) continue;
                            tf[GTS_IX(m | (1u<<i), x, r + rad[ci], R)] += v;
                        }
                    }
                }
        }
    for (int i = 0; i < GTS_NP; i++) {                    /* backward g: seed all 2n elements */
        tg[GTS_IX((1u<<GTS_NP)-1, pa[i], R-1, R)] = 1;
        tg[GTS_IX((1u<<GTS_NP)-1, pb[i], R-1, R)] = 1;
    }
    for (int k = GTS_NP - 1; k >= 0; k--)
        for (uint32_t m = 0; m < (1u << GTS_NP); m++) {
            if (__builtin_popcount(m) != k) continue;
            for (int l = 0; l < 64; l++)
                for (uint32_t r = 0; r < R; r++) {
                    if (lc_rid_digits(r, gts_b0, rad) != k) continue;
                    uint64_t acc = 0;
                    for (int i = 0; i < GTS_NP; i++) {
                        if ((m >> i) & 1) continue;
                        for (int o = 0; o < 2; o++) {
                            int e = o ? pb[i] : pa[i], x = o ? pa[i] : pb[i];
                            int d = hamming(l, e), ci = cls_ix(d);
                            if (d == 5 || d == 0 || ci < 0) continue;
                            if ((r / rad[ci]) % (uint32_t)(gts_b0[ci]+1) >= (uint32_t)gts_b0[ci]) continue;
                            acc += tg[GTS_IX(m | (1u<<i), x, r + rad[ci], R)];
                        }
                    }
                    tg[GTS_IX(m, l, r, R)] = acc;
                }
        }
    for (uint32_t m = 0; m < (1u << GTS_NP); m++)         /* t seed on f layer n */
        if (__builtin_popcount(m) == GTS_NP)
            for (int l = 0; l < 64; l++)
                for (uint32_t r = 0; r < R; r++)
                    if (tf[GTS_IX(m, l, r, R)]) tt[GTS_IX(m, l, r, R)] = 1;
    for (int k = GTS_NP - 1; k >= 0; k--)                 /* t backward on the f domain */
        for (uint32_t m = 0; m < (1u << GTS_NP); m++) {
            if (__builtin_popcount(m) != k) continue;
            for (int l = 0; l < 64; l++)
                for (uint32_t r = 0; r < R; r++) {
                    if (!tf[GTS_IX(m, l, r, R)]) continue;
                    uint64_t acc = 1;
                    for (int i = 0; i < GTS_NP; i++) {
                        if ((m >> i) & 1) continue;
                        for (int o = 0; o < 2; o++) {
                            int e = o ? pb[i] : pa[i], x = o ? pa[i] : pb[i];
                            int d = hamming(l, e), ci = cls_ix(d);
                            if (d == 5 || d == 0 || ci < 0) continue;
                            if ((r / rad[ci]) % (uint32_t)(gts_b0[ci]+1) >= (uint32_t)gts_b0[ci]) continue;
                            acc += tt[GTS_IX(m | (1u<<i), x, r + rad[ci], R)];
                        }
                    }
                    tt[GTS_IX(m, l, r, R)] = acc;
                }
        }

    /* ---- known-structure gates (anchors from the independent prototype) ---- */
    uint64_t N = tg[GTS_IX(0, GTS_SE, 0, R)];
    uint64_t troot = tt[GTS_IX(0, GTS_SE, 0, R)];
    uint64_t dead = 0, Mj[GTS_NP+1] = {0,0,0,0,0,0,0};
    for (uint32_t m = 0; m < (1u << GTS_NP); m++)
        for (int l = 0; l < 64; l++)
            for (uint32_t r = 0; r < R; r++) {
                uint64_t fv = tf[GTS_IX(m, l, r, R)];
                if (!fv) continue;
                Mj[__builtin_popcount(m)] += fv;
                if (!tg[GTS_IX(m, l, r, R)]) dead++;
            }
    int m_ok = 1;
    for (int j = 0; j <= GTS_NP; j++) if (Mj[j] != gts_M_expect[j]) m_ok = 0;
    int gen_ok = (geff == 6 && N == GTS_N_EXPECT && troot == GTS_TROOT_EXPECT &&
                  dead == GTS_DEAD_EXPECT && m_ok);
    printf("\n[1] generator vs independent anchors: geff=%d (want 6)  N=%llu (want %u)\n"
           "    t_root=%llu (want %u)  dead_states=%llu (want %u)  M match=%s  =>  %s\n",
           geff, (unsigned long long)N, GTS_N_EXPECT,
           (unsigned long long)troot, GTS_TROOT_EXPECT,
           (unsigned long long)dead, GTS_DEAD_EXPECT, m_ok ? "Y" : "N",
           gen_ok ? "ok" : "*** FAIL ***");

    /* ---- write the three ladders (v1) ---- */
    const char *g6v_mkdtemp(char *, size_t, const char *); void g6v_rmtree(const char *); char g6_f[96], g6_g[96], g6_t[96]; const char *fd = g6v_mkdtemp(g6_f, sizeof g6_f, "gt_selftest_f"), *gd = g6v_mkdtemp(g6_g, sizeof g6_g, "gt_selftest_g"), *td = g6v_mkdtemp(g6_t, sizeof g6_t, "gt_selftest_t"); if (!fd || !gd || !td) return 1;   /* G6 F04-009#8 */
    char cmd[512];
    snprintf(cmd, sizeof cmd, "rm -rf %s %s %s && mkdir -p %s %s %s", fd, gd, td, fd, gd, td);
    if (system(cmd)) {}
    uint32_t masks[64]; uint64_t off[65]; uint32_t keys[8192]; u192 vals[8192];
    uint64_t nm, ne;
    /* keep layer arrays for the corruption legs */
    static uint32_t Lmasks[3][GTS_NP+1][64]; static uint64_t Loff[3][GTS_NP+1][65];
    static uint32_t Lkeys[3][GTS_NP+1][8192]; static u192 Lvals[3][GTS_NP+1][8192];
    static uint64_t Lnm[3][GTS_NP+1], Lne[3][GTS_NP+1];
    for (int k = 0; k <= GTS_NP; k++) {
        gts_emit_layer(fd, "f1c5", "F1C5LAY1", 0, k, plh, R, tf, tf, rp, geff,
                       masks, &nm, off, keys, vals, &ne);
        memcpy(Lmasks[0][k], masks, sizeof masks); memcpy(Loff[0][k], off, sizeof off);
        memcpy(Lkeys[0][k], keys, sizeof keys);    memcpy(Lvals[0][k], vals, sizeof vals);
        Lnm[0][k] = nm; Lne[0][k] = ne;
        gts_emit_layer(gd, "g", "F1C5GLY1", 1, k, plh, R, tg, tf, rp, geff,
                       masks, &nm, off, keys, vals, &ne);
        memcpy(Lmasks[1][k], masks, sizeof masks); memcpy(Loff[1][k], off, sizeof off);
        memcpy(Lkeys[1][k], keys, sizeof keys);    memcpy(Lvals[1][k], vals, sizeof vals);
        Lnm[1][k] = nm; Lne[1][k] = ne;
        gts_emit_layer(td, "t", "F1C5TLY1", 2, k, plh, R, tt, tf, rp, geff,
                       masks, &nm, off, keys, vals, &ne);
        memcpy(Lmasks[2][k], masks, sizeof masks); memcpy(Loff[2][k], off, sizeof off);
        memcpy(Lkeys[2][k], keys, sizeof keys);    memcpy(Lvals[2][k], vals, sizeof vals);
        Lnm[2][k] = nm; Lne[2][k] = ne;
    }
    gts_write_manifest(fd, "f1c5", plh, GTS_NP);
    gts_write_manifest(gd, "g", plh, 0);
    gts_write_manifest(td, "t", plh, 0);
    free(tf); free(tg); free(tt);

    printf("\n[2] valid v1 g ladder vs f ladder (f*g identity at every layer) — must PASS:\n");
    int r2 = lc_check_g(fd, gd, 31);
    printf("\n[3] valid v1 t ladder vs f ladder (f*t node identity at every layer) — must PASS:\n");
    int r3 = lc_check_t(fd, td, 31);

    /* v2 leg: rewrite the whole g ladder per-block-zlib (BLK=8) */
    for (int k = 0; k <= GTS_NP; k++)
        gts_write_v2(gd, "g", "F1C5GLY2", k, plh, Lmasks[1][k], Lnm[1][k], Loff[1][k],
                     Lkeys[1][k], Lvals[1][k], Lne[1][k], 8);
    printf("\n[4] the same g ladder rewritten v2 (per-block zlib, BLK=8) — must PASS:\n");
    int r4 = lc_check_g(fd, gd, 31);

    /* corruption: one g value bumped at layer 2 — the f*g identity must catch
     * it. The bumped entry must be one that PAIRS with an f entry (the g
     * ladder legitimately stores suffix-only states with no f partner, whose
     * values never enter the identity), so search for a common (mask, key). */
    uint64_t gidx = UINT64_MAX;
    for (uint64_t mi = 0; mi < Lnm[1][2] && gidx == UINT64_MAX; mi++)
        for (uint64_t e = Loff[1][2][mi]; e < Loff[1][2][mi+1] && gidx == UINT64_MAX; e++)
            for (uint64_t a = Loff[0][2][mi]; a < Loff[0][2][mi+1]; a++)
                if (Lkeys[0][2][a] == Lkeys[1][2][e]) { gidx = e; break; }
    if (gidx == UINT64_MAX) { printf("*** FAIL: no f-paired g entry at layer 2 (fixture defect)\n"); return 1; }
    { u192 sv = Lvals[1][2][gidx];
      Lvals[1][2][gidx].l[0] += 1;
      gts_write_v1(gd, "g", "F1C5GLY1", 2, plh, Lmasks[1][2], Lnm[1][2], Loff[1][2],
                   Lkeys[1][2], Lvals[1][2], Lne[1][2]);
      printf("\n[5] g layer 2 with ONE f-paired value bumped by 1 — must FAIL (f*g identity):\n");
      int r5 = lc_check_g(fd, gd, 31);
      Lvals[1][2][gidx] = sv;
      gts_write_v1(gd, "g", "F1C5GLY1", 2, plh, Lmasks[1][2], Lnm[1][2], Loff[1][2],
                   Lkeys[1][2], Lvals[1][2], Lne[1][2]);
      /* corruption: one t value bumped at layer 3 */
      sv = Lvals[2][3][0];
      Lvals[2][3][0].l[0] += 1;
      gts_write_v1(td, "t", "F1C5TLY1", 3, plh, Lmasks[2][3], Lnm[2][3], Loff[2][3],
                   Lkeys[2][3], Lvals[2][3], Lne[2][3]);
      printf("\n[6] t layer 3 with ONE value bumped by 1 — must FAIL (f*t identity):\n");
      int r6 = lc_check_t(fd, td, 31);
      Lvals[2][3][0] = sv;
      gts_write_v1(td, "t", "F1C5TLY1", 3, plh, Lmasks[2][3], Lnm[2][3], Loff[2][3],
                   Lkeys[2][3], Lvals[2][3], Lne[2][3]);
      /* geometry tamper: a t key changed — mirror check must catch */
      uint32_t sk = Lkeys[2][1][0];
      Lkeys[2][1][0] ^= 1u;                                   /* different rid */
      gts_write_v1(td, "t", "F1C5TLY1", 1, plh, Lmasks[2][1], Lnm[2][1], Loff[2][1],
                   Lkeys[2][1], Lvals[2][1], Lne[2][1]);
      printf("\n[7] t layer 1 with ONE key changed — must FAIL (f-geometry mirror):\n");
      int r7 = lc_check_t(fd, td, 31);
      Lkeys[2][1][0] = sk;
      /* magic confusion: t layer written with the g magic — must be rejected */
      gts_write_v1(td, "t", "F1C5GLY1", 1, plh, Lmasks[2][1], Lnm[2][1], Loff[2][1],
                   Lkeys[2][1], Lvals[2][1], Lne[2][1]);
      printf("\n[8] t layer 1 carrying the g magic F1C5GLY1 — must FAIL (kind confusion):\n");
      int r8 = lc_check_t(fd, td, 31);
      gts_write_v1(td, "t", "F1C5TLY1", 1, plh, Lmasks[2][1], Lnm[2][1], Loff[2][1],
                   Lkeys[2][1], Lvals[2][1], Lne[2][1]);
      /* seed tamper: g layer n with a value 2 — exact-seed check must catch */
      sv = Lvals[1][GTS_NP][0];
      Lvals[1][GTS_NP][0] = (u192){{2, 0, 0}};
      gts_write_v1(gd, "g", "F1C5GLY1", GTS_NP, plh, Lmasks[1][GTS_NP], Lnm[1][GTS_NP],
                   Loff[1][GTS_NP], Lkeys[1][GTS_NP], Lvals[1][GTS_NP], Lne[1][GTS_NP]);
      printf("\n[9] g seed layer with a value != 1 — must FAIL (exact seed content):\n");
      int r9 = lc_check_g(fd, gd, 31);
      Lvals[1][GTS_NP][0] = sv;
      gts_write_v1(gd, "g", "F1C5GLY1", GTS_NP, plh, Lmasks[1][GTS_NP], Lnm[1][GTS_NP],
                   Loff[1][GTS_NP], Lkeys[1][GTS_NP], Lvals[1][GTS_NP], Lne[1][GTS_NP]);

      /* absence legs (A2, FINDING_GLADDER_SKIP_IS_PASS 2026-08-30): before the
       * census fix, BOTH of these returned rc 0 with every identity silently
       * skipped — the exact fail-open this selftest existed to prevent. */
      char fp[1024];
      /* [10] g mode: an INTERMEDIATE f layer deleted. expect-N still derives
       * from the (present) final f layer, so exactly one identity is skipped —
       * the mutation whose transcript used to be byte-identical to a clean
       * run apart from one line. */
      snprintf(fp, sizeof fp, "%s/f1c5_layer_03.bin", fd);
      remove(fp);
      printf("\n[10] f layer 3 DELETED (intermediate) — g check must FAIL (a skipped identity\n"
             "     is a failure, not a pass):\n");
      int r10 = lc_check_g(fd, gd, 31);
      gts_write_v1(fd, "f1c5", "F1C5LAY1", 3, plh, Lmasks[0][3], Lnm[0][3], Loff[0][3],
                   Lkeys[0][3], Lvals[0][3], Lne[0][3]);
      /* [11] t mode: the FINAL f layer deleted with max_k BELOW it. M_j cannot
       * complete, so every in-range identity is skipped while every in-range
       * file is present — the V2-F59 #3 half that a no-max_k matrix misses. */
      snprintf(fp, sizeof fp, "%s/f1c5_layer_%02d.bin", fd, GTS_NP);
      remove(fp);
      printf("\n[11] f layer %d DELETED (beyond max_k=2) — t check must FAIL (M_j incomplete\n"
             "     means zero identities evaluated):\n", GTS_NP);
      int r11 = lc_check_t(fd, td, 2);
      gts_write_v1(fd, "f1c5", "F1C5LAY1", GTS_NP, plh, Lmasks[0][GTS_NP], Lnm[0][GTS_NP],
                   Loff[0][GTS_NP], Lkeys[0][GTS_NP], Lvals[0][GTS_NP], Lne[0][GTS_NP]);

      /* ---- t ROOT-CONTENT legs (2026-09-24, Q-780; the t-mode sibling of the
       * --check-layers LC_ROOT_CHECK legs). GT_LADDER_FORMAT.md: t layer 0 is
       * exactly {mask 0, key start_exit<<16, value t(root)}. Before the anchor-key
       * check in lc_t_layer the KEY was tied only to the f layer's own layer-0 key
       * (the geometry mirror) and to last<64 / rid 0, and lc_f_mass_layer reads no
       * keys, so an f+t pair whose roots BOTH named the wrong start exit passed this
       * mode: leg [12] returned rc 0 on the pre-check build (a t-only key change is
       * leg [7]'s mirror failure and does not isolate the gap). The VALUE was already
       * content-checked by the k=0 f·t identity (t(root) = S_0) and the t(root) tail
       * line; leg [13] executes that claim instead of asserting it. [14] restores
       * both files and must PASS again (positive control). */
      uint32_t sfk = Lkeys[0][0][0], stk = Lkeys[2][0][0];
      Lkeys[0][0][0] = (uint32_t)(GTS_SE + 1) << 16;
      Lkeys[2][0][0] = (uint32_t)(GTS_SE + 1) << 16;
      gts_write_v1(fd, "f1c5", "F1C5LAY1", 0, plh, Lmasks[0][0], Lnm[0][0], Loff[0][0],
                   Lkeys[0][0], Lvals[0][0], Lne[0][0]);
      gts_write_v1(td, "t", "F1C5TLY1", 0, plh, Lmasks[2][0], Lnm[2][0], Loff[2][0],
                   Lkeys[2][0], Lvals[2][0], Lne[2][0]);
      printf("\n[12] f AND t layer 0 with root key (start_exit+1)<<16 (mirror intact; spec:\n"
             "     key start_exit<<16) — t check must FAIL (anchor KEY content):\n");
      int r12 = lc_check_t(fd, td, 31);
      Lkeys[0][0][0] = sfk; Lkeys[2][0][0] = stk;
      gts_write_v1(fd, "f1c5", "F1C5LAY1", 0, plh, Lmasks[0][0], Lnm[0][0], Loff[0][0],
                   Lkeys[0][0], Lvals[0][0], Lne[0][0]);
      sv = Lvals[2][0][0];
      Lvals[2][0][0].l[0] += 1;
      gts_write_v1(td, "t", "F1C5TLY1", 0, plh, Lmasks[2][0], Lnm[2][0], Loff[2][0],
                   Lkeys[2][0], Lvals[2][0], Lne[2][0]);
      printf("\n[13] t layer 0 with root VALUE t(root)+1 — t check must FAIL (anchor VALUE\n"
             "     content: the k=0 f·t identity t(root) = S_0):\n");
      int r13 = lc_check_t(fd, td, 31);
      Lvals[2][0][0] = sv;
      gts_write_v1(td, "t", "F1C5TLY1", 0, plh, Lmasks[2][0], Lnm[2][0], Loff[2][0],
                   Lkeys[2][0], Lvals[2][0], Lne[2][0]);
      printf("\n[14] f and t layer 0 restored — t check must PASS again (positive control):\n");
      int r14 = lc_check_t(fd, td, 31); int q1344_gt_blk_legs(const char *, const char *, const char *, uint64_t, const uint32_t *, uint64_t, const uint64_t *, const uint32_t *, const u192 *, uint64_t, const uint32_t *, uint64_t, const uint64_t *, const uint32_t *, const u192 *, uint64_t, const uint32_t *, uint64_t, const uint64_t *, const uint32_t *, const u192 *, uint64_t); int r15 = q1344_gt_blk_legs(fd, gd, td, plh, Lmasks[0][3], Lnm[0][3], Loff[0][3], Lkeys[0][3], Lvals[0][3], Lne[0][3], Lmasks[1][2], Lnm[1][2], Loff[1][2], Lkeys[1][2], Lvals[1][2], Lne[1][2], Lmasks[2][1], Lnm[2][1], Loff[2][1], Lkeys[2][1], Lvals[2][1], Lne[2][1]);   /* Q-1344 legs [15]-[18] */

      printf("\n======================================================================\n");
      int ok = gen_ok && r2 == 0 && r3 == 0 && r4 == 0 &&
               r5 != 0 && r6 != 0 && r7 != 0 && r8 != 0 && r9 != 0 &&
               r10 != 0 && r11 != 0 && r12 != 0 && r13 != 0 && r14 == 0 && r15 == 0;
      printf("GT SELFTEST: anchors=%s  g-v1=%s  t-v1=%s  g-v2=%s  g-tamper=%s  t-tamper=%s\n"
             "             t-geom-tamper=%s  magic-confusion=%s  seed-tamper=%s\n"
             "             f-absent-mid-g=%s  f-absent-beyond-maxk-t=%s\n"
             "             t-root caught (key=%s value=%s; restored pass=%s)  block-size ceiling legs=%s  =>  %s\n",
             gen_ok?"Y":"N", r2==0?"Y":"N", r3==0?"Y":"N", r4==0?"Y":"N",
             r5!=0?"Y":"N", r6!=0?"Y":"N", r7!=0?"Y":"N", r8!=0?"Y":"N", r9!=0?"Y":"N",
             r10!=0?"Y":"N", r11!=0?"Y":"N",
             r12!=0?"Y":"N", r13!=0?"Y":"N", r14==0?"Y":"N", r15==0?"Y":"N",
             ok ? "PASS" : "*** FAIL ***");
      if (ok) { g6v_rmtree(fd); g6v_rmtree(gd); g6v_rmtree(td); } printf("GTSELFTEST_RESULT=%s\n", ok ? "PASS" : "FAIL");
      printf("======================================================================\n");
      return ok ? 0 : 1;
    }
}

/* ==========================================================================
 * ROUTE B — THE INDEPENDENT INCLUSION–EXCLUSION TRANSFER-WALK RECOUNT
 *   --ie-count [opts]          (the engine; full-31 or any reduced rung)
 *   --ie-probe NSAMP [opts]    (full-31 throughput probe for cost sizing)
 *
 * PURPOSE. TR-11 §10(vi): the landed |C1∩C2∩C4∩C5| =
 * 1,097,051,278,789,181,790,036,112,071,176,579,186,688 rested (until this mode ran it, 2026-07-25) on a single
 * instrument (the out-of-core symmetry-quotient layered DP in solve.c); it is two-instrument now (TR-11 §10(vi)).
 * This mode is the independent second engine: a different algorithm class
 * that recomputes the same integer at full scale sharing no CODE and no
 * STATE with the primary — no layer files, no out-of-core streaming, no
 * gather-based layer transfer, no 192-bit hot-path arithmetic. What the two
 * engines DO share is one mathematical lemma, not an implementation:
 * orbit-stabilizer weighting under the same 24-element group, applied by
 * solve.c to canonical masks per layer and HERE to free-pair subsets of the
 * IE outer sum — ie_canon_orbit() is a min-image canonical-representative
 * test that also counts the stabilizer, quotienting is ON by default, and
 * --ie-no-quotient (full 2^n outer loop) must agree with it.
 * [CORRECTED 2026-09-02, TR-11 v1.23 / prose batch P67: this header used to
 * deny any canonical-mask bookkeeping, canonicalization or stabilizer
 * weighting in this mode. All three are used; the independence claim is
 * narrowed to "no shared code, no shared state, one shared lemma".]
 * Shares only this file's already-independent helpers
 * (build_pairs / derive_pair_perms / lc_restrict_perms / lc_radix / u192).
 *
 * ALGORITHM (classical signed inclusion–exclusion — Karp-1982-style
 * Hamiltonian-walk counting; cf. Ryser, Björklund–Husfeldt, CITATIONS.md; used, not
 * invented, here): with F = the instance's free pairs (31 at full scale),
 *
 *     N = Σ_{S ⊆ F} (−1)^{|F|−|S|} · W(S)
 *
 * where W(S) = the number of |F|-step walks with REPETITION ALLOWED whose
 * steps are (pair ∈ S, orientation), starting from the C4-pinned exit
 * hexagram, each step's boundary class d = popcount(last ⊕ enter) required
 * ∈ {1,2,3,4,6} (d = 0 and the C2-forbidden d = 5 excluded), with the
 * running class-usage vector capped componentwise at the instance budget
 * B0. Walk admissibility does not depend on S, so IE is sound; since
 * Σ_c B0_c = |F|, every capped |F|-step walk ends at exactly B0, and a walk
 * whose pair-set is all of F uses each pair exactly once — i.e. is exactly
 * a C1∩C2∩C4∩C5 sequence. DP state = (last hexagram, budget vector): at
 * full 31 that is 64 × ≤413 slots per layer (<1 MB per thread, no disk).
 *
 * THE 24-GROUP IS USED ONLY AS A SUBSET-ENUMERATION LEMMA. Each of TR-5's
 * 24 pair-permutations is induced by a bit-position permutation commuting
 * with reversal; such a g is a Hamming isometry fixing Kun(0) and Qian(63)
 * pointwise, so it maps admissible walks over S bijectively onto admissible
 * walks over gS: W(gS) = W(S), |gS| = |S|. The outer sum may therefore run
 * over canonical subsets (numeric min of orbit) weighted by orbit size.
 * Every premise is re-verified ELEMENTWISE at startup (ie_verify_group):
 * witness bit-perms are bijections on positions, fix 0 and 63 (hence the
 * start), are Hamming isometries on all 64×64 hexagram pairs, and map pair
 * j onto pair σ(j) as an unordered set. --ie-no-quotient disables the
 * lemma entirely (full 2^n outer loop); quotiented == unquotiented is part
 * of the validation ladder, and Σ orbit-weights == 2^n is checked on every
 * full-space quotiented pass.
 *
 * ARITHMETIC. Hot path is add-only uint64: values mod one 63-bit prime per
 * pass (three passes, CRT-combined offline — N < p0·p1·p2 ≈ 7.8e56), or
 * natural mod-2^64 wraparound ("wrap": exact whenever N < 2^64, i.e. on
 * the small-n rungs — an internal cross-check of the mod-p path). The
 * three primes are the largest primes below 2^63, found by downward scan
 * and proven prime at startup by deterministic Miller–Rabin (bases
 * 2..37 — deterministic far beyond 2^64); nothing is trusted from a doc.
 *
 * CHECKPOINTING (Spot-safe). The subset space is cut into fixed chunks;
 * each completed chunk's partial sums are appended to --ie-checkpoint and
 * fsync'd. Chunk results are deterministic (scheduling-independent), so a
 * resumed pass reproduces the uninterrupted pass exactly.
 *
 * USAGE:
 *   ./verify --ie-count [--ie-spec "3.0,3.1,3.2@0" | --ie-spec full31@0]
 *            [--ie-mod all|wrap|p0|p1|p2] [--ie-no-quotient] [--ie-no-budget]
 *            [--ie-threads N] [--ie-chunk-bits B] [--ie-checkpoint FILE]
 *            [--ie-range LO HI] [--ie-b0 a,b,c,d,e] [--ie-negctl]
 *            [--ie-expect DECIMAL] [--ie-pin SLOT:PAIR ...] [--ie-pin-c6c7]
 *            [--ie-brute]
 *   ./verify --ie-probe NSAMP [--ie-threads N]
 * Defaults: spec full31@0; mod all (= wrap+p0+p1+p2 when n≤19, else p0+p1+p2);
 * threads = online CPUs. Reduced-rung budgets are derived by TR-11 §5's
 * Step-1 first-completion DFS; the full-31 budget is DEFINED as KW's
 * boundary multiset (TR-11 v1.8). --ie-negctl swaps B0's d2/d4 budgets —
 * a negative control whose count MUST differ from the published value.
 *
 * --ie-no-budget (the F4 variant): drop the C5 budget lattice entirely and
 * count |C1 cap C2 cap C4| instead. Same signed IE over pair subsets, same
 * quotient lemma (its proof never used the budget); W(S) collapses to a
 * plain 64-state transfer walk (state = last hexagram). Soundness of the
 * shared d∉{0,5} step predicate: a support-full walk uses each pair once,
 * so consecutive hexagrams come from distinct pairs and d=0 cannot occur —
 * the predicate equals published C2 (d≠5) on exactly the walks that
 * survive the signed sum. Full-31 target = LC_PUBLISHED_COUNT_C1C2C4.
 * With --ie-negctl, admissibility is perturbed to forbid d=4 instead of
 * d=5 (budgets don't exist here) — the count MUST differ.
 *
 * --ie-pin SLOT:PAIR (repeatable) / --ie-pin-c6c7 (the T3 variant): FORCE
 * walk step SLOT (1-based; step k fills pair-slot k of the final ordering,
 * slot 0 being the C4-pinned pair 0) to place pair index PAIR (KW pair
 * order, 0..31; must be in the instance's pair list). Orientations stay
 * free. The IE identity extends untouched: define W(S) = capped walks
 * whose UNPINNED steps draw from S x {0,1} and whose pinned steps are
 * forced to their pinned pair (so W(S) = 0 unless S contains every pinned
 * pair — the outer sum collapses onto S = pins ∪ T, T ⊆ the unpinned
 * pairs). Then sum_{T} (-1)^{|F|-|pins|-|T|} W(pins ∪ T) counts exactly
 * the walks whose total pair support is all of F: with |F| steps that
 * forces each pair to be used exactly once (a permutation walk) with the
 * pinned slots holding their pinned pairs — i.e. the slot-pinned count.
 * Pinning the SAME pair at two slots is allowed and must yield 0 (no
 * permutation walk repeats a pair) — a built-in self-test.
 *
 * --ie-pin-c6c7 (requires full31@0) pins slots 24..27 to KW pairs
 * #24..27 — the SPECIFICATION.md C6+C7 adjacency constraints: C7 pins
 * {s48,s49}={29,46} & {s50,s51}={9,36} (slots 24,25); C6 pins
 * {s52,s53}={11,52} & {s54,s55}={13,44} (slots 26,27). The pinned pairs
 * are derived from the KW[] table and CROSS-CHECKED elementwise against
 * those SPEC hexagram constants at startup. Together with the full-31
 * budget this counts |C1∩C2∩C4∩C5∩C6∩C7| — the "C1–C7, C3 dropped" row,
 * published EXACT (LC_PUBLISHED_COUNT_C1C7NOC3 above; METHODS.md's
 * estimate-vs-exact table; two-instrument: this route and Route D agreeing
 * digit-for-digit) and, since 2026-09-03, installed as the DEFAULT target
 * whenever --ie-pin-c6c7 is the ONLY pin set and the budget is on. Before
 * that this comment still called the row estimate-only and a pinned
 * reproduction ran with no comparison at all (Codex V2-F59 #1). Any other
 * pin set has no published exact: pass --ie-expect, or the run reports
 * IE_COMPARED=0.
 *
 * MEASURED WITH THESE PINS (2026-10-26; Route D agrees digit for digit, see
 * the --dp-pin block): Q-1028, pins 31:31 + --ie-pin-c6c7 --ie-no-quotient
 * = 38293199327899746001979197628416 orderings end on KW pair #31 (the
 * alternating pair, hexagrams 63/64), 0.0741 of the C1–C7-with-C3-dropped row
 * (TR-12 §12.10). The rule (alternating pair last) is Cook 2006's
 * final-pair anchor, and Van den Berghe describes the same pairs as the
 * end of an unmixed-to-perfectly-mixed progression (CITATIONS.md); this
 * file only counts it. Q-1027, pins 1:1 3:3 4:4 20:20 21:21 +
 * --ie-pin-c6c7 --ie-no-quotient = 39219925415120354378424320, the
 * project's own five-boundary set {1,4,21,25,27} over the whole
 * C1∩C2∩C4∩C5 space, C3 dropped (BOUNDARY_MINIMUM.md).
 *
 * HONEST GATE LOSS (pins): the pinned subset space is NOT closed under
 * the 24-group (the pointwise stabilizer of pairs {24,25,26,27} is
 * trivial), so (a) the quotient lemma is unavailable — pinned runs
 * REQUIRE --ie-no-quotient (enforced), and (b) the mod-24 free-action
 * divisibility gate does NOT apply (correct divisor = 1); N mod 24 is
 * printed as information only. Compensating validation: small-n pinned
 * counts vs the --ie-brute independent permutation DFS, the pin-sum
 * identity (sum over all pins of one slot == the unpinned count, whose
 * engine is externally validated), duplicate-pin == 0, CRT==wrap at
 * small n, and the estimator-envelope cross-check at full 31.
 *
 * --ie-brute (small n only, n <= 12): count by an explicit permutation
 * DFS over (pair, orientation) placements — a different algorithm class
 * from the signed IE sum (no subsets, no signs; direct enumeration with
 * used-pair bookkeeping). Reference instrument for the pinned small-n
 * ladder; honors pins, budget/no-budget, and negctl identically.
 * ========================================================================== */

/* ---- deterministic Miller–Rabin + the three 63-bit primes ---- */
static uint64_t ie_mulmod(uint64_t a, uint64_t b, uint64_t m) {
    return (uint64_t)((unsigned __int128)a * b % m);
}
static uint64_t ie_powmod(uint64_t a, uint64_t e, uint64_t m) {
    uint64_t r = 1 % m; a %= m;
    while (e) { if (e & 1) r = ie_mulmod(r, a, m); a = ie_mulmod(a, a, m); e >>= 1; }
    return r;
}
static int ie_is_prime_u64(uint64_t n) {
    static const uint64_t B[12] = {2,3,5,7,11,13,17,19,23,29,31,37};
    if (n < 2) return 0;
    for (int i = 0; i < 12; i++) { if (n == B[i]) return 1; if (n % B[i] == 0) return 0; }
    uint64_t d = n - 1; int s = 0;
    while (!(d & 1)) { d >>= 1; s++; }
    for (int i = 0; i < 12; i++) {   /* deterministic for all n < 3.317e24 > 2^64 */
        uint64_t x = ie_powmod(B[i], d, n);
        if (x == 1 || x == n - 1) continue;
        int ok = 0;
        for (int r = 1; r < s; r++) { x = ie_mulmod(x, x, n); if (x == n - 1) { ok = 1; break; } }
        if (!ok) return 0;
    }
    return 1;
}
static void ie_pick_primes(uint64_t p[3]) {      /* the 3 largest primes < 2^63 */
    int k = 0;
    for (uint64_t c = 0x7fffffffffffffffULL; k < 3; c -= 2)
        if (ie_is_prime_u64(c)) p[k++] = c;
}
static uint64_t ie_invmod(uint64_t a, uint64_t m) {   /* modular inverse, gcd(a,m)=1 */
    long long t = 0, nt = 1, r = (long long)m, nr = (long long)(a % m);
    while (nr) {
        long long q = r / nr, tmp;
        tmp = t - q * nt; t = nt; nt = tmp;
        tmp = r - q * nr; r = nr; nr = tmp;
    }
    if (t < 0) t += (long long)m;
    return (uint64_t)t;
}
/* CRT (Garner) for 3 pairwise-coprime 63-bit moduli; N < p0*p1*p2 assumed. */
static void ie_crt3(const uint64_t p[3], const uint64_t a[3], u192 *out) {
    uint64_t x1 = ie_mulmod((a[1] + p[1] - a[0] % p[1]) % p[1],
                            ie_invmod(p[0] % p[1], p[1]), p[1]);
    unsigned __int128 v01 = (unsigned __int128)p[0] * x1 + a[0];
    uint64_t v01m = (uint64_t)(v01 % p[2]);
    uint64_t p01m = ie_mulmod(p[0] % p[2], p[1] % p[2], p[2]);
    uint64_t x2 = ie_mulmod((a[2] + p[2] - v01m) % p[2], ie_invmod(p01m, p[2]), p[2]);
    unsigned __int128 p01 = (unsigned __int128)p[0] * p[1];
    u192 N   = {{ (uint64_t)v01, (uint64_t)(v01 >> 64), 0 }};
    u192 P01 = {{ (uint64_t)p01, (uint64_t)(p01 >> 64), 0 }};
    u192 X2  = {{ x2, 0, 0 }};
    int ovf = 0;
    u192 T = u192_mul(P01, X2, &ovf);
    (void)ovf;                        /* < 2^126 * 2^63 = 2^189: fits u192 */
    u192_add(&N, T);
    *out = N;
}

/* ---- elementwise startup re-verification of the subset-enumeration lemma ---- */
static int ie_verify_group(int start) {
    if (NPP != 24) return 0;
    for (int q = 0; q < NPP; q++) {
        const uint8_t *g = PPG[q];
        int seen = 0;
        for (int i = 0; i < 6; i++) { if (g[i] > 5) return 0; seen |= 1 << g[i]; }
        if (seen != 63) return 0;                       /* bijection on positions */
        int img[64];
        for (int x = 0; x < 64; x++) {
            int r = 0;
            for (int i = 0; i < 6; i++) if ((x >> i) & 1) r |= 1 << g[i];
            img[x] = r;
        }
        if (img[0] != 0 || img[63] != 63) return 0;     /* fixes Kun and Qian */
        if (img[start] != start) return 0;              /* fixes the walk start */
        for (int x = 0; x < 64; x++)                    /* Hamming isometry, all 64x64 */
            for (int y = 0; y < 64; y++)
                if (popcount6(img[x] ^ img[y]) != popcount6(x ^ y)) return 0;
        for (int j = 0; j < 32; j++) {                  /* maps pair j to pair PP[q][j] */
            int ja = img[PA[j]], jb = img[PB[j]], tj = PP[q][j];
            if (!((PA[tj] == ja && PB[tj] == jb) || (PA[tj] == jb && PB[tj] == ja)))
                return 0;
        }
    }
    return 1;
}

/* ---- pair-orbit table (derived, TR-11 §"pair-orbit partition" labeling) ---- */
static int ie_orb_row[8][6], ie_orb_sz[8], ie_orb_n;
static int ie_build_orbits(void) {
    int seen[32] = {0};
    ie_orb_n = 0;
    for (int i = 1; i < 32; i++) {            /* ascending min element by construction */
        if (seen[i]) continue;
        int mem[32], nm = 0;
        for (int q = 0; q < NPP; q++) {
            int im = PP[q][i], dup = 0;
            for (int t = 0; t < nm; t++) if (mem[t] == im) dup = 1;
            if (!dup) mem[nm++] = im;
        }
        for (int a = 0; a < nm; a++)
            for (int b = a + 1; b < nm; b++)
                if (mem[b] < mem[a]) { int t = mem[a]; mem[a] = mem[b]; mem[b] = t; }
        if (nm > 6 || ie_orb_n >= 8) return 0;
        for (int t = 0; t < nm; t++) { ie_orb_row[ie_orb_n][t] = mem[t]; seen[mem[t]] = 1; }
        ie_orb_sz[ie_orb_n++] = nm;
    }
    return 1;
}
/* "L.I,L.I,...@START" or "full31[@START]" -> ordered pair list (spec order). */
static int ie_parse_spec(const char *spec, int *pl, int *np, int *start) {
    char buf[256];
    strncpy(buf, spec, 255); buf[255] = 0;
    char *at = strchr(buf, '@');
    *start = 0;
    if (at) { if (strcmp(at + 1, "0") != 0 && strcmp(at + 1, "63") != 0) return 0; *start = atoi(at + 1); *at = 0; }   /* G6: @garbage read as @0 */
    if (*start != 0 && *start != 63) return 0;
    int n = 0, g6_used[8] = {0};
    if (!strcmp(buf, "full31")) { for (int i = 1; i < 32; i++) pl[n++] = i; *np = n; return 1; }
    for (char *tok = strtok(buf, ","); tok; tok = strtok(NULL, ",")) {
        int L, I;
        { int g6_c = 0; if (sscanf(tok, "%d.%d%n", &L, &I, &g6_c) != 2 || tok[g6_c] != '\0') return 0; }
        int idx = -1, cnt = 0;
        for (int r = 0; r < ie_orb_n; r++) {
            if (ie_orb_sz[r] != L) continue;
            if (cnt == I) { idx = r; break; }
            cnt++;
        }
        if (idx < 0 || g6_used[idx]++) return 0;   /* G6 F04-009#3: an orbit named twice repeated its pairs, and Route D / --ie-brute counted walks with repeated hexagrams */
        for (int t = 0; t < L; t++) { if (n >= 31) return 0; pl[n++] = ie_orb_row[idx][t]; }
    }
    *np = n;
    return n > 0;
}

/* ---- TR-11 §5 Step 1: first-completion DFS budget for a reduced rung ---- */
static int ie_b0g_found;
static void ie_b0g_dfs(const int *pl, int n, int depth, int last, uint32_t used,
                       int cnt[5], int out[5]) {
    if (ie_b0g_found) return;
    if (depth == n) { memcpy(out, cnt, 5 * sizeof(int)); ie_b0g_found = 1; return; }
    for (int i = 0; i < n && !ie_b0g_found; i++) {
        if (used & (1u << i)) continue;
        int a = PA[pl[i]], b = PB[pl[i]];
        for (int o = 0; o < 2 && !ie_b0g_found; o++) {
            int f = o == 0 ? b : a;                 /* §5: o=0 enters b, exits a */
            int s = o == 0 ? a : b;
            int d = hamming(last, f);
            if (d == 5 || d == 0) continue;
            int ci = cls_ix(d);
            cnt[ci]++;
            ie_b0g_dfs(pl, n, depth + 1, s, used | (1u << i), cnt, out);
            if (!ie_b0g_found) cnt[ci]--;
        }
    }
}

/* ---- instance context ---- */
typedef struct {
    int n, start, quotient;
    int no_budget;             /* --ie-no-budget: count C1∩C2∩C4 (C5/budget layer
                                * dropped; DP state collapses to (last) alone) */
    int nb_negctl;             /* no-budget negative control: forbid d=4 instead of
                                * d=5 (perturbed C2 predicate) — count MUST differ */
    int npin;                  /* --ie-pin: number of pinned steps (0 = none) */
    int pin_at[32];            /* [step k]: pinned pl-position, or -1 (T3 variant) */
    uint32_t pinmask;          /* OR of 1<<position over pinned positions */
    int freepos[32], nfree;    /* unpinned pl-positions; outer sum = 2^nfree subsets
                                * (t-space); mask = pinmask | expand(t)  */
    char pinstr[512];   /* G6 F04-009#1: was 160; 31 pins serialize to up to 186 chars and two assignments shared a truncated 159-char header */          /* "24:24,25:25,..." — checkpoint-header pinning */
    int pl[32];
    int b0v[5];
    uint32_t rad[5], R;
    int16_t (*succ)[5];        /* [R][5]: slot in next layer, or -1 at cap */
    uint8_t  *layv;            /* [R]: layer = digit sum */
    uint16_t *slotv;           /* [R]: slot within its layer */
    int nv[33];                /* vectors per layer */
    uint16_t *vid[33];         /* per-layer rid lists */
    int maxnv;
    int8_t  cmap[64][64];      /* [2q+o][last]: class index or -1 */
    uint8_t exq[64];           /* [2q+o]: exit hexagram */
    int geff;
    uint8_t rp[24][32];        /* restricted pair-perms on subset indices */
    uint32_t (*tlo)[65536];    /* [geff]: mask-image tables, bits 0..15 */
    uint32_t (*thi)[32768];    /* [geff]: bits 16..30 */
} IeCtx;

static int ie_build(IeCtx *C) {
    if (C->n < 1 || C->n > 31) { printf("*** FAIL: n=%d out of range\n", C->n); return 0; }
    if (C->no_budget) {
        /* C1∩C2∩C4 mode: no budget lattice at all. Walk state = (last) alone,
         * one 64-slot row per layer (maxnv=1 sizes the worker buffers). The
         * IE identity is unchanged: a 31-step walk whose pair support is all
         * of F uses each pair exactly once regardless of any budget, and d=0
         * cannot occur on such walks (distinct pairs => distinct hexagrams),
         * so the per-step d∉{0,5} predicate equals the published C2 predicate
         * d≠5 on exactly the walks the signed sum keeps. */
        C->R = 0; C->maxnv = 1;
        memset(C->cmap, -1, sizeof C->cmap);
        int bad = C->nb_negctl ? 4 : 5;
        for (int q = 0; q < C->n; q++) {
            int a = PA[C->pl[q]], b = PB[C->pl[q]];
            for (int o = 0; o < 2; o++) {
                int enter = o ? b : a, exith = o ? a : b, qo = 2 * q + o;
                C->exq[qo] = (uint8_t)exith;
                for (int last = 0; last < 64; last++) {
                    int d = hamming(last, enter);
                    /* class index is unused without a budget: 0 = admissible */
                    C->cmap[qo][last] = (int8_t)((d == bad || d == 0) ? -1 : 0);
                }
            }
        }
        return 1;
    }
    int sum = 0;
    for (int c = 0; c < 5; c++) { if (C->b0v[c] < 0) return 0; sum += C->b0v[c]; }
    if (sum != C->n) {
        printf("*** FAIL: budget sum %d != n=%d (every %d-step capped walk must end at B0)\n",
               sum, C->n, C->n);
        return 0;
    }
    lc_radix(C->b0v, C->rad, &C->R);
    if (C->R < 1 || C->R > 20000) { printf("*** FAIL: lattice size R=%u out of range\n", C->R); return 0; }
    C->succ  = malloc(sizeof(int16_t[5]) * C->R);
    C->layv  = malloc(C->R);
    C->slotv = malloc(2 * (size_t)C->R);
    if (!C->succ || !C->layv || !C->slotv) return 0;
    memset(C->nv, 0, sizeof C->nv);
    for (uint32_t rid = 0; rid < C->R; rid++) {
        int s = lc_rid_digits(rid, C->b0v, C->rad);      /* digit sum (never -1 here) */
        C->layv[rid]  = (uint8_t)s;
        C->slotv[rid] = (uint16_t)C->nv[s]++;
    }
    C->maxnv = 0;
    for (int k = 0; k <= C->n; k++) {
        C->vid[k] = malloc(2 * (size_t)(C->nv[k] ? C->nv[k] : 1));
        if (!C->vid[k]) return 0;
        if (C->nv[k] > C->maxnv) C->maxnv = C->nv[k];
    }
    {   int fill[33] = {0};
        for (uint32_t rid = 0; rid < C->R; rid++)
            C->vid[C->layv[rid]][fill[C->layv[rid]]++] = (uint16_t)rid;
    }
    for (uint32_t rid = 0; rid < C->R; rid++)
        for (int c = 0; c < 5; c++) {
            uint32_t digit = (rid / C->rad[c]) % (uint32_t)(C->b0v[c] + 1);
            C->succ[rid][c] = (digit < (uint32_t)C->b0v[c])
                              ? (int16_t)C->slotv[rid + C->rad[c]] : (int16_t)-1;
        }
    if (C->nv[C->n] != 1 || C->vid[C->n][0] != C->R - 1) {
        printf("*** FAIL: layer n must hold exactly the all-cap vector\n");
        return 0;
    }
    memset(C->cmap, -1, sizeof C->cmap);
    for (int q = 0; q < C->n; q++) {
        int a = PA[C->pl[q]], b = PB[C->pl[q]];
        for (int o = 0; o < 2; o++) {
            int enter = o ? b : a, exith = o ? a : b, qo = 2 * q + o;
            C->exq[qo] = (uint8_t)exith;
            for (int last = 0; last < 64; last++) {
                int d = hamming(last, enter);
                C->cmap[qo][last] = (int8_t)((d == 5 || d == 0) ? -1 : cls_ix(d));
            }
        }
    }
    return 1;
}

static int ie_build_quot(IeCtx *C) {
    uint32_t pl32[32];
    for (int i = 0; i < C->n; i++) pl32[i] = (uint32_t)C->pl[i];
    C->geff = lc_restrict_perms(pl32, (uint32_t)C->n, C->rp);
    if (C->geff < 1) { printf("*** FAIL: restricted pair-perms are not a group\n"); return 0; }
    C->tlo = malloc(sizeof(uint32_t[65536]) * C->geff);
    C->thi = malloc(sizeof(uint32_t[32768]) * C->geff);
    if (!C->tlo || !C->thi) return 0;
    int lo_bits = C->n < 16 ? C->n : 16;
    int nhi = C->n > 16 ? C->n - 16 : 0;
    for (int q = 0; q < C->geff; q++) {
        for (uint32_t v = 0; v < 65536u; v++) {
            uint32_t im = 0, t = v & ((1u << lo_bits) - 1);
            while (t) { int b = __builtin_ctz(t); t &= t - 1; im |= 1u << C->rp[q][b]; }
            C->tlo[q][v] = im;
        }
        for (uint32_t v = 0; v < 32768u; v++) {
            uint32_t im = 0, t = nhi ? (v & ((1u << nhi) - 1)) : 0;
            while (t) { int b = __builtin_ctz(t); t &= t - 1; im |= 1u << C->rp[q][b + 16]; }
            C->thi[q][v] = im;
        }
    }
    return 1;
}
/* 1 = canonical (orbit size in *orbit), 0 = not canonical, -1 = group defect. */
static inline int ie_canon_orbit(const IeCtx *C, uint32_t m, int *orbit) {
    int stab = 0;
    for (int q = 0; q < C->geff; q++) {
        uint32_t im = C->tlo[q][m & 0xFFFFu] | C->thi[q][m >> 16];
        if (im < m) return 0;
        if (im == m) stab++;
    }
    if (stab == 0 || C->geff % stab) return -1;
    *orbit = C->geff / stab;
    return 1;
}

/* ---- the transfer-walk kernel: W(S) mod (mod ? mod : 2^64) ---- */
static uint64_t ie_walk(const IeCtx *C, uint32_t S, uint64_t mod,
                        uint64_t *cur, uint64_t *nxt, uint64_t *tcnt) {
    int n = C->n;
    uint64_t t = 0;
    memset(cur, 0, (size_t)C->nv[0] * 64 * 8);
    cur[C->start] = 1;                               /* layer 0: zero vector, slot 0 */
    for (int k = 0; k < n; k++) {
        memset(nxt, 0, (size_t)C->nv[k + 1] * 64 * 8);
        /* pinned step: alphabet is the single pinned pair (x2 orientations) */
        uint32_t Sk = (C->npin && C->pin_at[k] >= 0) ? (1u << C->pin_at[k]) : S;
        const uint16_t *vl = C->vid[k];
        for (int vi = 0; vi < C->nv[k]; vi++) {
            const int16_t *sc = C->succ[vl[vi]];
            const uint64_t *row = cur + (size_t)vi * 64;
            for (int last = 0; last < 64; last++) {
                uint64_t val = row[last];
                if (!val) continue;
                uint32_t tmp = Sk;
                while (tmp) {
                    int q = __builtin_ctz(tmp); tmp &= tmp - 1;
                    for (int o = 0; o < 2; o++) {
                        int qo = 2 * q + o;
                        int cl = C->cmap[qo][last];
                        if (cl < 0) continue;
                        int sl = sc[cl];
                        if (sl < 0) continue;
                        uint64_t *tp = nxt + (size_t)sl * 64 + C->exq[qo];
                        uint64_t nv2 = *tp + val;
                        if (mod && nv2 >= mod) nv2 -= mod;
                        *tp = nv2;
                        t++;
                    }
                }
            }
        }
        uint64_t *sw = cur; cur = nxt; nxt = sw;
    }
    uint64_t acc = 0;                                /* layer n: single vector (=B0) */
    for (int last = 0; last < 64; last++) {
        acc += cur[last];
        if (mod && acc >= mod) acc -= mod;
    }
    *tcnt += t;
    return acc;
}

/* ---- the no-budget kernel (--ie-no-budget): W(S) with state = (last) alone.
 * Same signed-IE outer sum, same d-admissibility via cmap, no lattice: the
 * C1∩C2∩C4 count needs no class-usage tracking. cur/nxt are 64 u64s each. */
static uint64_t ie_walk_nb(const IeCtx *C, uint32_t S, uint64_t mod,
                           uint64_t *cur, uint64_t *nxt, uint64_t *tcnt) {
    int n = C->n;
    uint64_t t = 0;
    memset(cur, 0, 64 * 8);
    cur[C->start] = 1;
    for (int k = 0; k < n; k++) {
        memset(nxt, 0, 64 * 8);
        uint32_t Sk = (C->npin && C->pin_at[k] >= 0) ? (1u << C->pin_at[k]) : S;
        for (int last = 0; last < 64; last++) {
            uint64_t val = cur[last];
            if (!val) continue;
            uint32_t tmp = Sk;
            while (tmp) {
                int q = __builtin_ctz(tmp); tmp &= tmp - 1;
                for (int o = 0; o < 2; o++) {
                    int qo = 2 * q + o;
                    if (C->cmap[qo][last] < 0) continue;
                    uint64_t *tp = nxt + C->exq[qo];
                    uint64_t nv2 = *tp + val;
                    if (mod && nv2 >= mod) nv2 -= mod;
                    *tp = nv2;
                    t++;
                }
            }
        }
        uint64_t *sw = cur; cur = nxt; nxt = sw;
    }
    uint64_t acc = 0;
    for (int last = 0; last < 64; last++) {
        acc += cur[last];
        if (mod && acc >= mod) acc -= mod;
    }
    *tcnt += t;
    return acc;
}

/* ---- --ie-brute: independent small-n reference — explicit permutation DFS.
 * A different algorithm class from the signed IE sum: enumerates actual
 * (pair, orientation) placements one by one with used-pair bookkeeping; no
 * subsets, no signs, no transfer matrix. Honors pins (a pinned step tries
 * only its pinned pair; if that pair is already used, the branch dies — so
 * duplicate pins correctly yield 0), the budget cap (capped walks end at B0
 * exactly since sum(B0) = n), no-budget mode, and negctl via the shared
 * cmap admissibility table. Counts fit u64 by the n <= 12 guard. ---- */
static void ie_brute_dfs(const IeCtx *C, int k, int last, uint32_t used,
                         int cnt[5], uint64_t *out) {
    if (k == C->n) { (*out)++; return; }
    int qlo = 0, qhi = C->n;
    if (C->npin && C->pin_at[k] >= 0) { qlo = C->pin_at[k]; qhi = qlo + 1; }
    for (int q = qlo; q < qhi; q++) {
        if (used & (1u << q)) continue;
        for (int o = 0; o < 2; o++) {
            int qo = 2 * q + o;
            int cl = C->cmap[qo][last];
            if (cl < 0) continue;
            if (C->no_budget) {
                ie_brute_dfs(C, k + 1, C->exq[qo], used | (1u << q), cnt, out);
            } else {
                if (cnt[cl] >= C->b0v[cl]) continue;
                cnt[cl]++;
                ie_brute_dfs(C, k + 1, C->exq[qo], used | (1u << q), cnt, out);
                cnt[cl]--;
            }
        }
    }
}

/* Q-286 / Codex R12b false accept #13: "IE and DP checkpoint rows are trusted without
 * integrity protection ... corruption inside a complete row is the false accept." A torn
 * FINAL row is safe because fscanf will not parse it; a row that is complete but wrong is
 * summed in silently, and the pass reports a clean residue for a total it never computed.
 *
 * That matters more here than anywhere else in this file: the whole purpose of the full-31
 * Route B recount is to be a SECOND, INDEPENDENT derivation of a published integer. An
 * eviction-resumed run that silently absorbs one corrupted row produces a wrong number wearing
 * the word "independent". The resume gate landed 2026-08-27 showed a corrupted row CHANGES the
 * residue; it did not show anything DETECTS it, because nothing did.
 *
 * FNV-1a over the five values plus the chunk index. This is an integrity check against silent
 * corruption -- a torn write, a bad sector, a half-flushed page -- and is not, and does not
 * claim to be, protection against deliberate tampering. */
static uint64_t ie_ck_hash(uint64_t ci, uint64_t a, uint64_t w, uint64_t s, uint64_t t) {
    uint64_t h = 1469598103934665603ULL;   /* FNV-1a offset basis */
    uint64_t v[5]; v[0]=ci; v[1]=a; v[2]=w; v[3]=s; v[4]=t;
    for (int i = 0; i < 5; i++)
        for (int b = 0; b < 8; b++) {
            h ^= (v[i] >> (b * 8)) & 0xff;
            h *= 1099511628211ULL;         /* FNV prime */
        }
    return h;
}
/* Route D unit-row sibling (2026-09-03, Codex V2-F59 #2): the Q-286 fix above was landed on
 * the IE checkpoint ONLY, and --dp-count kept accepting bare `U pi nj value` rows — MEASURED:
 * every `U pi 0 48` of a clean n=3 checkpoint edited to 49 resumed as "3 completed unit(s)"
 * and printed "RESULT: N = 49 … pass complete", rc 0. Same FNV-1a, a distinct domain tag so a
 * DP row can never validate as an IE row or vice versa. */
static uint64_t dp_ck_hash(int pi, int nj, uint64_t v) {
    return ie_ck_hash(0xD9D9000000000000ULL | (uint64_t)(unsigned)pi, (uint64_t)(unsigned)nj, v,
                      0x4450ULL /* 'DP' */, 0);
}

/* ---- threaded pass over a subset-mask range, chunked + checkpointed ---- */
typedef struct {
    IeCtx *C;
    uint64_t mod;
    uint64_t range_lo, range_hi;
    int chunk_bits;
    uint64_t nchunks;
    uint8_t *done;
    uint64_t next;                                   /* atomic chunk cursor */
    uint64_t acc, wsum, subs, trans;
    double cpu_ns;
    int fatal;
    pthread_mutex_t mu;
    FILE *ckpt;
} IeRun;

static void *ie_worker(void *arg) {
    IeRun *R = arg;
    IeCtx *C = R->C;
    uint64_t *cur = malloc((size_t)C->maxnv * 64 * 8);
    uint64_t *nxt = malloc((size_t)C->maxnv * 64 * 8);
    if (!cur || !nxt) { free(cur); free(nxt); return (void *)1; }
    uint64_t csz = 1ull << R->chunk_bits;
    for (;;) {
        uint64_t ci = __atomic_fetch_add(&R->next, 1, __ATOMIC_RELAXED);
        if (ci >= R->nchunks) break;
        if (R->done[ci]) continue;
        uint64_t lo = R->range_lo + ci * csz, hi = lo + csz;
        if (hi > R->range_hi) hi = R->range_hi;
        struct timespec t0, t1;
        clock_gettime(CLOCK_THREAD_CPUTIME_ID, &t0);
        uint64_t acc = 0, wsum = 0, subs = 0, tcnt = 0;
        int bad = 0;
        for (uint64_t m = lo; m < hi; m++) {
            int orbit = 1;
            uint32_t act;                 /* actual pair-subset mask */
            if (C->npin) {
                /* pinned mode: m ranges over the 2^nfree t-space; the
                 * subset is pins ∪ expand(t). Quotient is forbidden here
                 * (enforced in the driver): the pinned space is not
                 * group-closed. */
                act = C->pinmask;
                uint32_t t2 = (uint32_t)m;
                while (t2) {
                    int b = __builtin_ctz(t2); t2 &= t2 - 1;
                    act |= 1u << C->freepos[b];
                }
            } else {
                act = (uint32_t)m;
                if (C->quotient) {
                    int r = ie_canon_orbit(C, act, &orbit);
                    if (r == 0) continue;
                    if (r < 0) { bad = 1; break; }
                }
            }
            uint64_t W = C->no_budget
                       ? ie_walk_nb(C, act, R->mod, cur, nxt, &tcnt)
                       : ie_walk(C, act, R->mod, cur, nxt, &tcnt);
            int neg = ((C->n - __builtin_popcount(act)) & 1);
            if (R->mod) {
                uint64_t term = (uint64_t)((unsigned __int128)W * (unsigned)orbit % R->mod);
                acc = neg ? (acc >= term ? acc - term : acc + R->mod - term)
                          : (acc + term >= R->mod ? acc + term - R->mod : acc + term);
            } else {
                uint64_t term = W * (uint64_t)orbit;   /* mod 2^64 by wraparound */
                acc = neg ? acc - term : acc + term;
            }
            wsum += (uint64_t)orbit;
            subs++;
        }
        clock_gettime(CLOCK_THREAD_CPUTIME_ID, &t1);
        pthread_mutex_lock(&R->mu);
        if (bad) R->fatal = 1;
        else {
            if (R->mod) { R->acc += acc; if (R->acc >= R->mod) R->acc -= R->mod; }
            else R->acc += acc;
            R->wsum += wsum; R->subs += subs; R->trans += tcnt;
            R->cpu_ns += (t1.tv_sec - t0.tv_sec) * 1e9 + (t1.tv_nsec - t0.tv_nsec);
            if (R->ckpt) {
                fprintf(R->ckpt, "C %llu %llu %llu %llu %llu %llu\n",
                        (unsigned long long)ci, (unsigned long long)acc,
                        (unsigned long long)wsum, (unsigned long long)subs,
                        (unsigned long long)tcnt,
                        (unsigned long long)ie_ck_hash(ci, acc, wsum, subs, tcnt));
                if (fflush(R->ckpt) != 0 || fsync(fileno(R->ckpt)) != 0 || ferror(R->ckpt)) R->fatal = 2;   /* G6 F04-009#7: flushed, never fsynced, and the result was ignored while the chunk was marked done */
            }
            R->done[ci] = 1;
        }
        pthread_mutex_unlock(&R->mu);
    }
    free(cur); free(nxt);
    return NULL;
}

/* run one pass; returns 0 ok. Header line pins the instance so a stale or
 * mismatched checkpoint can never be silently mixed in. */
static int ie_run_pass(IeCtx *C, uint64_t mod, const char *modname, int threads,
                       int chunk_bits, const char *ckpt_path,
                       uint64_t lo, uint64_t hi, uint64_t *out_acc,
                       uint64_t *out_subs, uint64_t *out_trans, double *out_cpu_ns,
                       double *out_wall) {
    IeRun R;
    memset(&R, 0, sizeof R);
    R.C = C; R.mod = mod; R.range_lo = lo; R.range_hi = hi; R.chunk_bits = chunk_bits;
    uint64_t csz = 1ull << chunk_bits;
    R.nchunks = (hi - lo + csz - 1) / csz;
    R.done = calloc(R.nchunks ? R.nchunks : 1, 1);
    if (!R.done) return 1;
    pthread_mutex_init(&R.mu, NULL);
    char hdr[1024];   /* G6 F04-009#1: room for n=31 pl plus 31 pins; a full buffer is refused below */
    snprintf(hdr, sizeof hdr,
             "IEv1 n=%d start=%d b0=%d,%d,%d,%d,%d mod=%s quot=%d chunkbits=%d lo=%llu hi=%llu pl=",
             C->n, C->start, C->b0v[0], C->b0v[1], C->b0v[2], C->b0v[3], C->b0v[4],
             modname, C->quotient, chunk_bits,
             (unsigned long long)lo, (unsigned long long)hi);
    for (int i = 0; i < C->n; i++) {
        char t[8]; snprintf(t, sizeof t, "%s%d", i ? "," : "", C->pl[i]);
        strncat(hdr, t, sizeof hdr - strlen(hdr) - 1);
    }
    if (C->no_budget)              /* budget-mode headers stay byte-identical */
        strncat(hdr, C->nb_negctl ? " nb=negctl" : " nb=1",
                sizeof hdr - strlen(hdr) - 1);
    if (C->npin) {                 /* pinned headers carry the pin list (unpinned
                                    * headers stay byte-identical) */
        strncat(hdr, " pins=", sizeof hdr - strlen(hdr) - 1);
        strncat(hdr, C->pinstr, sizeof hdr - strlen(hdr) - 1);
    }
    if (strlen(hdr) >= sizeof hdr - 1) { printf("*** FAIL: IE checkpoint header would be truncated; refusing a header that cannot pin the instance\n"); free(R.done); return 1; } if (ckpt_path) {
        FILE *f = fopen(ckpt_path, "r");
        if (f) {
            char line[1100];
            if (!fgets(line, sizeof line, f)) { printf("*** FAIL: empty checkpoint %s\n", ckpt_path); fclose(f); free(R.done); return 1; }
            line[strcspn(line, "\n")] = 0;
            if (strcmp(line, hdr)) {
                printf("*** FAIL: checkpoint header mismatch in %s\n  have: %s\n  want: %s\n",
                       ckpt_path, line, hdr);
                fclose(f); free(R.done); return 1;
            }
            unsigned long long ci, a, w, s, t;
            int resumed = 0;
            unsigned long long ckh;
            int rows_bad = 0;
            while (fscanf(f, "C %llu %llu %llu %llu %llu %llu\n", &ci, &a, &w, &s, &t, &ckh) == 6) {
                if (ckh != ie_ck_hash(ci, a, w, s, t)) { rows_bad++; continue; }
                if (ci >= R.nchunks || R.done[ci]) continue;
                R.done[ci] = 1;
                if (mod) { R.acc += a; if (R.acc >= mod) R.acc -= mod; }
                else R.acc += a;
                R.wsum += w; R.subs += s; R.trans += t;
                resumed++;
            }
            fclose(f);
            if (rows_bad) {
                printf("*** FAIL: %d corrupted checkpoint row(s) in %s — refusing to resume.\n",
                       rows_bad, ckpt_path);
                printf("         A row that fails its own hash was silently summed in before Q-286.\n");
                printf("IE_CHECKPOINT=CORRUPT\n");
                free(R.done); return 1;
            }
            printf("[ie] resumed %d completed chunk(s) from %s\n", resumed, ckpt_path);
            R.ckpt = fopen(ckpt_path, "a");
        } else {
            R.ckpt = fopen(ckpt_path, "w");
            if (R.ckpt) { fprintf(R.ckpt, "%s\n", hdr); if (fflush(R.ckpt) != 0 || fsync(fileno(R.ckpt)) != 0) { printf("*** FAIL: cannot write the checkpoint header to %s\n", ckpt_path); fclose(R.ckpt); free(R.done); return 1; } }
        }
        if (!R.ckpt) { printf("*** FAIL: cannot open checkpoint %s\n", ckpt_path); free(R.done); return 1; }
    }
    struct timespec w0, w1;
    clock_gettime(CLOCK_MONOTONIC, &w0);
    pthread_t th[256];
    if (threads > 256) threads = 256;
    int _iemd[256] = {0}; void *_ieret;
    for (int i = 0; i < threads; i++)
        if (pthread_create(&th[i], NULL, ie_worker, &R) == 0) _iemd[i] = 1;
        else { _ieret = ie_worker(&R); if (_ieret) R.fatal = 3; }   /* FV2V F04-009#6: create failed (e.g. EAGAIN) -> run the lane inline so the chunk cursor is drained */
    for (int i = 0; i < threads; i++) if (_iemd[i]) { _ieret = NULL; pthread_join(th[i], &_ieret); if (_ieret) R.fatal = 3; }   /* FV2V F04-009#5: a worker that could not allocate returned (void*)1; the join value was discarded before */
    for (uint64_t _ci = 0; _ci < R.nchunks; _ci++) if (!R.done[_ci]) R.fatal = 3;   /* FV2V F04-009#5: a partial-range pass whose worker died at start printed subsets=0 and returned 0 */
    clock_gettime(CLOCK_MONOTONIC, &w1);
    double wall = (w1.tv_sec - w0.tv_sec) + (w1.tv_nsec - w0.tv_nsec) * 1e-9;
    if (R.ckpt && fclose(R.ckpt) != 0) R.fatal = 2;
    free(R.done);
    if (R.fatal == 2) { printf("*** FAIL: an IE checkpoint row could not be written, flushed, fsynced or closed; the completed work is not durable\nIE_CHECKPOINT=WRITE-FAILED\n"); return 1; } if (R.fatal == 3) { printf("*** FAIL: an IE worker could not allocate its transfer buffers, or a chunk in the range went uncomputed; no count is issued\nIE_PASS=INCOMPLETE\n"); return 1; } if (R.fatal) { printf("*** FAIL: orbit-stabilizer defect during pass (group bug?)\n"); return 1; }
    /* full-space integrity: quotiented orbit weights must tile 2^n exactly;
     * pinned mode enumerates the 2^nfree t-space instead (quotient off). */
    {
        int bits = C->npin ? C->nfree : C->n;
        if (lo == 0 && hi == (1ull << bits)) {
            uint64_t want = 1ull << bits;
            if (C->quotient && R.wsum != want) {
                printf("*** FAIL: orbit-weight sum %llu != 2^n=%llu\n",
                       (unsigned long long)R.wsum, (unsigned long long)want);
                return 1;
            }
            if (!C->quotient && (R.wsum != want || R.subs != want)) {
                printf("*** FAIL: unquotiented pass visited %llu subsets, want %llu\n",
                       (unsigned long long)R.subs, (unsigned long long)want);
                return 1;
            }
        }
    }
    printf("[ie] pass mod=%-4s  subsets=%llu  weightsum=%llu  transitions=%llu\n"
           "     acc=%llu  wall=%.2fs  cpu=%.1f core-s  (%.1f ns/transition/core)\n",
           modname, (unsigned long long)R.subs, (unsigned long long)R.wsum,
           (unsigned long long)R.trans, (unsigned long long)R.acc, wall,
           R.cpu_ns / 1e9, R.trans ? R.cpu_ns / (double)R.trans : 0.0);
    *out_acc = R.acc; *out_subs = R.subs; *out_trans = R.trans;
    *out_cpu_ns = R.cpu_ns; *out_wall = wall;
    return 0;
}

/* ---- driver: --ie-count ---- */
static int ie_count_main(int argc, char **argv) {
    const char *spec = "full31@0", *ckpt = NULL, *expect = NULL, *modsel = "all";
    int threads = (int)sysconf(_SC_NPROCESSORS_ONLN);
    int chunk_bits = -1, no_quot = 0, negctl = 0, have_b0 = 0, no_budget = 0;
    int b0_cli[5] = {0,0,0,0,0};
    uint64_t rlo = 0, rhi = 0;
    int have_range = 0;
    int pin_slot[32], pin_pair[32], npin_cli = 0, pin_c6c7 = 0, brute = 0;
    for (int i = 2; i < argc; i++) {
        if (!strcmp(argv[i], "--ie-spec") && i + 1 < argc) spec = argv[++i];
        else if (!strcmp(argv[i], "--ie-mod") && i + 1 < argc) modsel = argv[++i];
        else if (!strcmp(argv[i], "--ie-threads") && i + 1 < argc) threads = atoi(argv[++i]);
        else if (!strcmp(argv[i], "--ie-chunk-bits") && i + 1 < argc) chunk_bits = atoi(argv[++i]);
        else if (!strcmp(argv[i], "--ie-checkpoint") && i + 1 < argc) ckpt = argv[++i];
        else if (!strcmp(argv[i], "--ie-expect") && i + 1 < argc) expect = argv[++i];
        else if (!strcmp(argv[i], "--ie-no-quotient")) no_quot = 1;
        else if (!strcmp(argv[i], "--ie-no-budget")) no_budget = 1;
        else if (!strcmp(argv[i], "--ie-negctl")) negctl = 1;
        else if (!strcmp(argv[i], "--ie-pin") && i + 1 < argc) {
            int s, p;
            if (sscanf(argv[++i], "%d:%d", &s, &p) != 2 || npin_cli >= 32) {
                fprintf(stderr, "bad --ie-pin (want SLOT:PAIR)\n"); return 2;
            }
            pin_slot[npin_cli] = s; pin_pair[npin_cli] = p; npin_cli++;
        }
        else if (!strcmp(argv[i], "--ie-pin-c6c7")) pin_c6c7 = 1;
        else if (!strcmp(argv[i], "--ie-brute")) brute = 1;
        else if (!strcmp(argv[i], "--ie-b0") && i + 1 < argc) {
            if (sscanf(argv[++i], "%d,%d,%d,%d,%d",
                       &b0_cli[0], &b0_cli[1], &b0_cli[2], &b0_cli[3], &b0_cli[4]) != 5) {
                fprintf(stderr, "bad --ie-b0\n"); return 2;
            }
            have_b0 = 1;
        }
        else if (!strcmp(argv[i], "--ie-range") && i + 2 < argc) {
            rlo = strtoull(argv[++i], NULL, 0);
            rhi = strtoull(argv[++i], NULL, 0);
            have_range = 1;
        }
        else { fprintf(stderr, "unknown --ie-count option %s\n", argv[i]); return 2; }
    }
    if (threads < 1) threads = 1;

    printf("======================================================================\n");
    if (no_budget) {
        /* Banner wording CORRECTED 2026-09-02 (TR-11 v1.23 / P67): it read "shares no
         * machinery with solve.c" while the outer sum is quotiented through the same
         * orbit-stabilizer lemma solve.c uses (ie_canon_orbit; ON by default). */
        printf("verify.c --ie-count --ie-no-budget : independent IE recount of\n");
        printf("|C1 cap C2 cap C4| (C5/budget layer dropped; DP state = (last)\n");
        printf(" alone, no mask, no lattice; no code or state shared with solve.c;\n");
        printf(" one lemma shared: orbit-stabilizer weighting under the 24-group)\n");
    } else {
        printf("verify.c --ie-count : Route B — independent IE transfer-walk recount\n");
        printf("(signed inclusion-exclusion over free-pair subsets; DP state = (last,\n");
        printf(" budget) with NO mask; no code or state shared with solve.c;\n");
        printf(" one lemma shared: orbit-stabilizer weighting under the 24-group)\n");
    }
    printf("======================================================================\n");
    if (no_budget && have_b0) {
        printf("*** FAIL: --ie-b0 contradicts --ie-no-budget\n");
        return 2;
    }
    if (!build_pairs()) return 1;
    if (!derive_pair_perms()) return 1;
    if (!ie_build_orbits()) { printf("*** FAIL: pair-orbit derivation\n"); return 1; }

    IeCtx C;
    memset(&C, 0, sizeof C);
    if (!ie_parse_spec(spec, C.pl, &C.n, &C.start)) {
        printf("*** FAIL: bad --ie-spec '%s'\n", spec);
        return 1;
    }
    C.quotient = !no_quot;
    C.no_budget = no_budget;
    C.nb_negctl = (no_budget && negctl);

    /* ---- pins (the T3 slot-pinned variant) ---- */
    for (int k = 0; k < 32; k++) C.pin_at[k] = -1;
    if (pin_c6c7) {
        if (C.n != 31 || C.start != 0) {
            printf("*** FAIL: --ie-pin-c6c7 requires --ie-spec full31@0\n");
            return 1;
        }
        /* SPECIFICATION.md C6/C7 hexagram constants — an independent cross-
         * check of the KW[]-derived pair table: C7 pins slots 24,25 to
         * {29,46},{9,36}; C6 pins slots 26,27 to {11,52},{13,44}. */
        static const int spec67[4][2] = {{29,46},{9,36},{11,52},{13,44}};
        for (int s = 24; s <= 27; s++) {
            int a = PA[s], b = PB[s];
            int sa = spec67[s - 24][0], sb = spec67[s - 24][1];
            if (!((a == sa && b == sb) || (a == sb && b == sa))) {
                printf("*** FAIL: KW pair #%d {%d,%d} != SPEC C6/C7 {%d,%d}\n",
                       s, a, b, sa, sb);
                return 1;
            }
            if (npin_cli >= 32) { printf("*** FAIL: too many pins\n"); return 1; }
            pin_slot[npin_cli] = s; pin_pair[npin_cli] = s; npin_cli++;
        }
    }
    if (npin_cli) {
        C.pinstr[0] = 0;
        for (int i = 0; i < npin_cli; i++) {
            int s = pin_slot[i], p = pin_pair[i];
            if (s < 1 || s > C.n) {
                printf("*** FAIL: pin slot %d outside 1..%d\n", s, C.n); return 1;
            }
            int q = -1;
            for (int j = 0; j < C.n; j++) if (C.pl[j] == p) { q = j; break; }
            if (q < 0) {
                printf("*** FAIL: pinned pair %d not in the instance pair list\n", p);
                return 1;
            }
            if (C.pin_at[s - 1] >= 0) {
                printf("*** FAIL: slot %d pinned twice\n", s); return 1;
            }
            C.pin_at[s - 1] = q;
            C.pinmask |= 1u << q;
            char t[16]; snprintf(t, sizeof t, "%s%d:%d", i ? "," : "", s, p);
            strncat(C.pinstr, t, sizeof C.pinstr - strlen(C.pinstr) - 1);
        }
        C.npin = npin_cli;
        C.nfree = 0;
        for (int j = 0; j < C.n; j++)
            if (!(C.pinmask & (1u << j))) C.freepos[C.nfree++] = j;
        if (C.quotient && !brute) {
            printf("*** FAIL: pins break the 24-group closure (the pinned pairs'\n"
                   "          stabilizer is trivial) — rerun with --ie-no-quotient\n");
            return 1;
        }
        printf("pins    : %d pinned step(s) [slot:pair] %s\n"
               "          outer sum = pins + 2^%d free-pair subsets, UNQUOTIENTED;\n"
               "          the mod-24 free-action gate does NOT apply under pins\n"
               "          (trivial stabilizer — divisor 1; N mod 24 informational)\n",
               C.npin, C.pinstr, C.nfree);
        for (int i = 0; i < npin_cli; i++) {
            int p = pin_pair[i];
            printf("          slot %2d := pair #%d {%d,%d} (orientation free)\n",
                   pin_slot[i], p, PA[p], PB[p]);
        }
    }

    /* startup re-verification of every premise of the subset-enumeration lemma */
    if (!ie_verify_group(C.start)) {
        printf("*** FAIL: elementwise group re-verification (bijection/fix-0-63/\n"
               "          Hamming-isometry/pair-mapping) — refusing to run\n");
        return 1;
    }
    printf("group   : 24 induced pair-perms; every witness bit-perm re-verified\n"
           "          elementwise (bijection, fixes 0/63/start, Hamming isometry on\n"
           "          all 64x64, maps pair j to pair sigma(j)) => W(gS)=W(S) holds\n");

    /* budget: full-31 is DEFINED as KW's boundary multiset (TR-11 v1.8);
     * reduced rungs use the Step-1 first-completion DFS. */
    if (no_budget) {
        printf("budget  : NONE (--ie-no-budget: counting |C1 cap C2 cap C4| — the\n"
               "          C5 boundary-multiset constraint is dropped entirely)\n");
        if (negctl)
            printf("budget  : *** NEGATIVE CONTROL: admissibility swapped to forbid d=4\n"
                   "          instead of d=5; the count MUST differ from published ***\n");
    }
    else if (have_b0) memcpy(C.b0v, b0_cli, sizeof C.b0v);
    else if (C.n == 31) {
        for (int i = 0; i < 31; i++) {
            int d = hamming(KW[2 * i + 1], KW[2 * i + 2]);
            int ci = cls_ix(d);
            if (ci < 0) { printf("*** FAIL: KW boundary outside classes\n"); return 1; }
            C.b0v[ci]++;
        }
        printf("budget  : full-31 B0 from KW boundary multiset = (%d,%d,%d,%d,%d)\n",
               C.b0v[0], C.b0v[1], C.b0v[2], C.b0v[3], C.b0v[4]);
    } else {
        int cnt[5] = {0,0,0,0,0};
        ie_b0g_found = 0;
        ie_b0g_dfs(C.pl, C.n, 0, C.start, 0, cnt, C.b0v);
        if (!ie_b0g_found) { printf("*** FAIL: no completing walk (B0 DFS)\n"); return 1; }
        printf("budget  : rung B0 via TR-11 SS5 Step-1 DFS = (%d,%d,%d,%d,%d)\n",
               C.b0v[0], C.b0v[1], C.b0v[2], C.b0v[3], C.b0v[4]);
    }
    if (negctl && !no_budget) {
        /* 🔴 Q-291: this swap is the IDENTITY whenever d2 == d4, so on those rungs the "negative
         * control" perturbs nothing and returns the published value it exists to differ from.
         * Measured 2026-08-27 on the PUBLISHED n=13 rung 3.0,4.0,6.2@0, B0 = (1,6,0,6,0):
         * baseline and --ie-negctl both return 2,063,395,607,040, and with no --ie-expect the
         * program prints "RESULT: pass complete; all in-run gates hold" and exits 0. The
         * comparison at the bottom of this function only runs when a target is supplied, so the
         * default path was silent. A control that CANNOT perturb has not passed; it has not run,
         * and a check that cannot run must ERROR. (Where d2 != d4 the control works: the same
         * rung family at (2,7,1,3,0) gives 13,662,676,224 vs 16,671,428,352.) */
        if (C.b0v[1] == C.b0v[3]) {
            printf("*** FAIL: --ie-negctl cannot perturb this rung — d2 == d4 == %d, so swapping\n"
                   "          them is the IDENTITY and the count CANNOT differ. This control has\n"
                   "          not passed; it has not run. Use --ie-b0 to supply a budget that\n"
                   "          actually differs, or perturb a different coordinate.\n", C.b0v[1]);
            printf("IE_NEGCTL=INAPPLICABLE\n");
            return 1;
        }
        int t = C.b0v[1]; C.b0v[1] = C.b0v[3]; C.b0v[3] = t;
        printf("budget  : *** NEGATIVE CONTROL: d2/d4 budgets swapped -> (%d,%d,%d,%d,%d);\n"
               "          the count MUST differ from the published value ***\n",
               C.b0v[0], C.b0v[1], C.b0v[2], C.b0v[3], C.b0v[4]);
    }

    if (!ie_build(&C)) return 1;

    if (brute) {                        /* small-n reference instrument */
        if (C.n > 12) {
            printf("*** FAIL: --ie-brute is a small-n reference (n <= 12)\n");
            return 1;
        }
        uint64_t bc = 0; int bcnt[5] = {0,0,0,0,0};
        ie_brute_dfs(&C, 0, C.start, 0, bcnt, &bc);
        printf("BRUTE   : N = %llu (explicit permutation DFS%s%s)\n",
               (unsigned long long)bc,
               C.no_budget ? ", no budget" : "",
               C.npin ? ", pins honored" : "");
        if (expect) {
            u192 E, B = {{bc, 0, 0}}; if (!u192_parse(expect, &E)) { printf("*** FAIL: --ie-expect is not an unsigned decimal: %s\n", expect); return 1; }   /* FV2V F04-009#2 */
            int eq = u192_eq(E, B); if (negctl) { printf("          negctl vs %s : %s\nIE_COMPARED=1\n", expect, eq ? "*** EQUAL (the control did not perturb the count) ***" : "DIFFERS (control OK)"); return eq ? 1 : 0; }   /* G6 F04-009#4: under --ie-negctl the brute count must DIFFER from the target */
            printf("          vs expected %s : %s\n", expect,
                   eq ? "MATCH" : "*** MISMATCH ***");
            return eq ? 0 : 1;
        }
        if (negctl) { printf("*** FAIL: --ie-negctl --ie-brute ran but NOTHING was compared (no --ie-expect); a control that cannot be compared has not run\nIE_NEGCTL=NO_TARGET\nIE_COMPARED=0\n"); return 1; } return 0;   /* G6 F04-009#4: this early return bypassed the NO_TARGET guard */
    }

    if (!ie_build_quot(&C)) return 1;   /* geff needed for reporting even unquotiented */
    printf("instance: n=%d start=%d spec=%s  pairs=", C.n, C.start, spec);
    for (int i = 0; i < C.n; i++) printf("%s%d", i ? "," : "", C.pl[i]);
    if (no_budget) printf("\nlattice : none (no budget; walk state = last hexagram, 64 slots)\n");
    else printf("\nlattice : R=%u vectors, max coexisting per layer = %d\n", C.R, C.maxnv);
    printf("quotient: %s (geff=%d restricted pair-perms)\n",
           C.quotient ? "ON (canonical subsets x orbit size)" : "OFF (full 2^n)",
           C.geff);

    uint64_t primes[3];
    ie_pick_primes(primes);
    for (int i = 0; i < 3; i++)
        if (!ie_is_prime_u64(primes[i])) { printf("*** FAIL: prime selection\n"); return 1; }
    printf("primes  : p0=%llu p1=%llu p2=%llu (Miller-Rabin-proven at startup)\n",
           (unsigned long long)primes[0], (unsigned long long)primes[1],
           (unsigned long long)primes[2]);

    {   /* pinned mode enumerates the 2^nfree t-space, not 2^n */
        int ebits = C.npin ? C.nfree : C.n;
        if (!have_range) { rlo = 0; rhi = 1ull << ebits; }
        if (rhi > (1ull << ebits) || rlo >= rhi) { printf("*** FAIL: bad range\n"); return 1; }
        if (chunk_bits < 0) {
            chunk_bits = ebits - 11;
            if (chunk_bits < 8) chunk_bits = 8;
            if (chunk_bits > 20) chunk_bits = 20;
        }
    }

    /* which moduli to run */
    struct { const char *name; uint64_t mod; int run; } passes[4] = {
        { "wrap", 0, 0 }, { "p0", primes[0], 0 }, { "p1", primes[1], 0 }, { "p2", primes[2], 0 }
    };
    if (!strcmp(modsel, "all")) {
        /* wrap is exact only while N < 2^64. Budget mode: n<=19 (validated
         * band). No-budget counts are larger (no C5 filter): bound by
         * n!*2^n < 2^64 iff n<=16, so auto-wrap only there. */
        passes[0].run = (C.n <= (no_budget ? 16 : 19));
        passes[1].run = passes[2].run = passes[3].run = 1;
    }
    else if (!strcmp(modsel, "wrap")) passes[0].run = 1;
    else if (!strcmp(modsel, "p0")) passes[1].run = 1;
    else if (!strcmp(modsel, "p1")) passes[2].run = 1;
    else if (!strcmp(modsel, "p2")) passes[3].run = 1;
    else { printf("*** FAIL: bad --ie-mod '%s'\n", modsel); return 1; }

    uint64_t acc[4] = {0,0,0,0};
    int ran[4] = {0,0,0,0};
    for (int p = 0; p < 4; p++) {
        if (!passes[p].run) continue;
        char ckbuf[1024];
        const char *ck = NULL;
        if (ckpt) { snprintf(ckbuf, sizeof ckbuf, "%s.%s", ckpt, passes[p].name); ck = ckbuf; }
        uint64_t subs, trans;
        double cpu_ns, wall;
        printf("----------------------------------------------------------------------\n");
        if (ie_run_pass(&C, passes[p].mod, passes[p].name, threads, chunk_bits, ck,
                        rlo, rhi, &acc[p], &subs, &trans, &cpu_ns, &wall))
            return 1;
        ran[p] = 1;
    }
    printf("----------------------------------------------------------------------\n");

    int fails = 0, compared = 0;
    if (ran[1] && ran[2] && ran[3]) {
        uint64_t a3[3] = { acc[1], acc[2], acc[3] };
        u192 N;
        ie_crt3(primes, a3, &N);
        char dec[64];
        u192_print(N, dec);
        printf("CRT     : N = %s\n", dec);
        printf("          N mod 24 = %u%s\n", u192_mod(N, 24),
               C.npin ? "  (informational — free-action gate N/A under pins)"
                      : (C.n == 31 && !negctl)
                        ? (u192_mod(N, 24) == 0 ? "  (free-action gate: ok)"
                                                : "  *** FAIL: expected 0 ***") : "");
        /* 2026-10-02 (Q-946, C-4): the same gate at the strength TR-5 §4 states -- the
         * order-48 lift acts freely on orientation-explicit sequences, so 48 | N. */
        printf("          N mod 48 = %u%s\n", u192_mod(N, 48),
               C.npin ? "  (informational — free-action gate N/A under pins)"
                      : (C.n == 31 && !negctl)
                        ? (u192_mod(N, 48) == 0 ? "  (order-48 free-action gate: ok)"
                                                : "  *** FAIL: expected 0 ***") : "");
        if (C.n == 31 && !negctl && !C.npin && u192_mod(N, 48) != 0) fails++;
        if (ran[0]) {
            u192 W = {{ acc[0], 0, 0 }};
            int eq = u192_eq(N, W);
            printf("          wrap cross-check (N < 2^64): %llu  %s\n",
                   (unsigned long long)acc[0], eq ? "MATCH" : "*** MISMATCH ***");
            if (!eq) fails++;
        }
        const char *target = expect;
        if (!target && C.n == 31 && !have_range && !have_b0) {
            /* Default published targets — the same table Route D (dp_count_main) installs:
             *   no pins, budget on   -> LC_PUBLISHED_COUNT         |C1∩C2∩C4∩C5|
             *   no pins, no budget   -> LC_PUBLISHED_COUNT_C1C2C4  |C1∩C2∩C4|
             *   --ie-pin-c6c7 ONLY,  -> LC_PUBLISHED_COUNT_C1C7NOC3  |C1..C7, C3 dropped|
             *     budget on             (published 2026-07-26; THIS route and Route D agreed)
             *   any other pin set    -> none (no published exact; pass --ie-expect)
             * Until 2026-09-03 the third row was missing HERE while Route D had it: the
             * comment at this site still said the pinned full-31 "has NO published exact —
             * only the Knuth estimate", stale against LC_PUBLISHED_COUNT_C1C7NOC3 defined in
             * this same file. MEASURED (Codex V2-F59 #1): three fully forged checkpoints
             * summing to N = 0 resumed under --ie-pin-c6c7 and this function printed
             * "RESULT: pass complete; all in-run gates hold", rc 0 — a pinned reproduction
             * was comparison-free unless the operator remembered --ie-expect. */
            if (!C.npin)
                target = no_budget ? LC_PUBLISHED_COUNT_C1C2C4 : LC_PUBLISHED_COUNT;
            else if (pin_c6c7 && npin_cli == 4 && !no_budget)
                target = LC_PUBLISHED_COUNT_C1C7NOC3;
        }
        if (target) {
            u192 E; if (!u192_parse(target, &E)) { printf("*** FAIL: expected value is not an unsigned decimal: %s\n", target); return 1; }   /* FV2V F04-009#2 */
            int eq = u192_eq(N, E);
            compared = 1;
            if (negctl) {
                printf("          vs published %s : %s (negative control %s)\n", target,
                       eq ? "EQUAL" : "DIFFERS", eq ? "*** FAILED ***" : "passed");
                if (eq) fails++;
            } else {
                printf("          vs expected %s : %s\n", target,
                       eq ? "MATCH" : "*** MISMATCH ***");
                if (!eq) fails++;
            }
        } else {
            printf("compare : NONE — no published exact for this configuration and no --ie-expect\n");
        }
    } else if (ran[0]) {
        printf("wrap    : N mod 2^64 = %llu (exact iff N < 2^64)\n",
               (unsigned long long)acc[0]);
        if (expect) {
            u192 E; if (!u192_parse(expect, &E)) { printf("*** FAIL: --ie-expect is not an unsigned decimal: %s\n", expect); return 1; }   /* FV2V F04-009#2 */
            int eq = (E.l[1] == 0 && E.l[2] == 0 && E.l[0] == acc[0]);
            compared = 1;
            if (negctl) {   /* before 2026-09-03 a wrap-only negative control compared NOTHING */
                printf("          vs published %s : %s (negative control %s)\n", expect,
                       eq ? "EQUAL" : "DIFFERS", eq ? "*** FAILED ***" : "passed");
                if (eq) fails++;
            } else {
                printf("          vs expected %s : %s\n", expect, eq ? "MATCH" : "*** MISMATCH ***");
                if (!eq) fails++;
            }
        } else {
            printf("compare : NONE — no --ie-expect (wrap-only run has no default target)\n");
        }
    } else {
        for (int p = 1; p < 4; p++)
            if (ran[p]) printf("residue : N mod %s(%llu) = %llu\n", passes[p].name,
                               (unsigned long long)passes[p].mod, (unsigned long long)acc[p]);
        printf("compare : NONE — single-modulus residue only (no CRT; nothing to compare)\n");
    }
    /* A negative control that was never compared has not run (Q-291 shape, second half —
     * 2026-09-03): "the count MUST differ" is printed at the top of this function, and
     * without a target nothing enforced it. Same guard in Route D. */
    if (negctl && !compared) {
        printf("*** FAIL: --ie-negctl ran but NOTHING was compared — no default published\n"
               "          target for this configuration and no --ie-expect. \"The count MUST\n"
               "          differ\" was narrated, not enforced; a control that cannot be\n"
               "          compared has not passed, it has not run.\n");
        printf("IE_NEGCTL=NO_TARGET\n");
        fails++;
    }
    printf("IE_COMPARED=%d\n", compared);
    printf("======================================================================\n");
    printf("RESULT: %s\n", fails ? "*** FAILURE(S) — a finding; report, do not patch around ***"
                                 : "pass complete; all in-run gates hold");
    printf("======================================================================\n");
    return fails ? 1 : 0;
}

/* ---- driver: --ie-probe (full-31 throughput probe + cost extrapolation) ---- */
typedef struct {
    IeCtx *C;
    uint64_t next, chunk;               /* scan cursor over mask space */
    uint64_t cnt[32];                   /* canonical subsets per popcount */
    uint64_t hashmod[32];               /* sampling modulus per popcount */
    uint32_t *samp[32];
    int nsamp[32], maxsamp;
    pthread_mutex_t mu;
} IeScan;

static uint64_t ie_mix64(uint64_t x) {
    x ^= x >> 33; x *= 0xff51afd7ed558ccdULL;
    x ^= x >> 33; x *= 0xc4ceb9fe1a85ec53ULL;
    x ^= x >> 33; return x;
}
static void *ie_scan_worker(void *arg) {
    IeScan *S = arg;
    IeCtx *C = S->C;
    uint64_t total = 1ull << C->n;
    uint64_t lcnt[32] = {0};
    uint32_t *lsamp[32];
    int lns[32] = {0};
    for (int k = 0; k <= C->n; k++) lsamp[k] = malloc(4 * (size_t)S->maxsamp);
    for (;;) {
        uint64_t lo = __atomic_fetch_add(&S->next, S->chunk, __ATOMIC_RELAXED);
        if (lo >= total) break;
        uint64_t hi = lo + S->chunk;
        if (hi > total) hi = total;
        for (uint64_t m = lo; m < hi; m++) {
            int orbit;
            if (ie_canon_orbit(C, (uint32_t)m, &orbit) != 1) continue;
            int k = __builtin_popcountll(m);
            lcnt[k]++;
            if (S->hashmod[k] && lns[k] < S->maxsamp &&
                ie_mix64(m) % S->hashmod[k] == 0)
                lsamp[k][lns[k]++] = (uint32_t)m;
        }
    }
    pthread_mutex_lock(&S->mu);
    for (int k = 0; k <= C->n; k++) {
        S->cnt[k] += lcnt[k];
        int room = S->maxsamp - S->nsamp[k];
        int take = lns[k] < room ? lns[k] : room;
        if (take > 0) {
            memcpy(S->samp[k] + S->nsamp[k], lsamp[k], 4 * (size_t)take);
            S->nsamp[k] += take;
        }
    }
    pthread_mutex_unlock(&S->mu);
    for (int k = 0; k <= C->n; k++) free(lsamp[k]);
    return NULL;
}

typedef struct {
    IeCtx *C;
    uint64_t mod;
    const uint32_t *samp;
    int nsamp;
    uint64_t next;
    uint64_t trans;
    double cpu_ns;
    uint64_t sink;
    pthread_mutex_t mu;
} IeTime;

static void *ie_time_worker(void *arg) {
    IeTime *T = arg;
    IeCtx *C = T->C;
    uint64_t *cur = malloc((size_t)C->maxnv * 64 * 8);
    uint64_t *nxt = malloc((size_t)C->maxnv * 64 * 8);
    if (!cur || !nxt) { free(cur); free(nxt); return (void *)1; }
    uint64_t tcnt = 0, sink = 0;
    struct timespec t0, t1;
    clock_gettime(CLOCK_THREAD_CPUTIME_ID, &t0);
    for (;;) {
        uint64_t i = __atomic_fetch_add(&T->next, 1, __ATOMIC_RELAXED);
        if (i >= (uint64_t)T->nsamp) break;
        sink ^= ie_walk(C, T->samp[i], T->mod, cur, nxt, &tcnt);
    }
    clock_gettime(CLOCK_THREAD_CPUTIME_ID, &t1);
    pthread_mutex_lock(&T->mu);
    T->trans += tcnt;
    T->cpu_ns += (t1.tv_sec - t0.tv_sec) * 1e9 + (t1.tv_nsec - t0.tv_nsec);
    T->sink ^= sink;
    pthread_mutex_unlock(&T->mu);
    free(cur); free(nxt);
    return NULL;
}

static int ie_probe_main(int argc, char **argv) {
    int nsamp = 1000, threads = (int)sysconf(_SC_NPROCESSORS_ONLN);
    if (argc >= 3 && argv[2][0] != '-') nsamp = atoi(argv[2]);
    for (int i = 2; i < argc; i++)
        if (!strcmp(argv[i], "--ie-threads") && i + 1 < argc) threads = atoi(argv[++i]);
    if (nsamp < 10) nsamp = 10;
    if (threads < 1) threads = 1;
    if (threads > 256) threads = 256;

    printf("======================================================================\n");
    printf("verify.c --ie-probe : full-31 Route B throughput probe (%d samples/class)\n", nsamp);
    printf("======================================================================\n");
    if (!build_pairs() || !derive_pair_perms() || !ie_build_orbits()) return 1;
    IeCtx C;
    memset(&C, 0, sizeof C);
    if (!ie_parse_spec("full31@0", C.pl, &C.n, &C.start)) return 1;
    C.quotient = 1;
    if (!ie_verify_group(C.start)) { printf("*** FAIL: group re-verification\n"); return 1; }
    for (int i = 0; i < 31; i++) {
        int ci = cls_ix(hamming(KW[2 * i + 1], KW[2 * i + 2]));
        if (ci < 0) return 1;
        C.b0v[ci]++;
    }
    if (!ie_build(&C) || !ie_build_quot(&C)) return 1;
    printf("lattice R=%u maxnv=%d geff=%d\n", C.R, C.maxnv, C.geff);
    uint64_t primes[3];
    ie_pick_primes(primes);

    /* pass A: exact canonical-count per popcount + hash-sampled timing masks.
     * Known expected density ~93.94M/2^31: seed per-class hashmod from the
     * binomial C(31,k)/24 heuristic, clamped >=1. */
    IeScan S;
    memset(&S, 0, sizeof S);
    S.C = &C; S.chunk = 1u << 20; S.maxsamp = nsamp;
    pthread_mutex_init(&S.mu, NULL);
    for (int k = 0; k <= 31; k++) {
        double est = 1.0;
        for (int i = 0; i < k; i++) est = est * (31 - i) / (i + 1);
        est /= 24.0;
        uint64_t hm = (uint64_t)(est / nsamp);
        S.hashmod[k] = hm < 1 ? 1 : hm;
        S.samp[k] = malloc(4 * (size_t)nsamp);
    }
    struct timespec a0, a1;
    clock_gettime(CLOCK_MONOTONIC, &a0);
    pthread_t th[256];
    int _smd[256] = {0};
    for (int i = 0; i < threads; i++) if (pthread_create(&th[i], NULL, ie_scan_worker, &S) == 0) _smd[i] = 1; else ie_scan_worker(&S);   /* FV2V F04-009#6 */
    for (int i = 0; i < threads; i++) if (_smd[i]) pthread_join(th[i], NULL);
    clock_gettime(CLOCK_MONOTONIC, &a1);
    double scan_wall = (a1.tv_sec - a0.tv_sec) + (a1.tv_nsec - a0.tv_nsec) * 1e-9;
    uint64_t total_canon = 0;
    for (int k = 0; k <= 31; k++) total_canon += S.cnt[k];
    printf("scan    : %.1fs wall on %d threads; canonical subsets = %llu (expect 93,939,712)\n",
           scan_wall, threads, (unsigned long long)total_canon);
    printf("          tail k23..k31 = ");
    for (int k = 23; k <= 31; k++) printf("%llu%s", (unsigned long long)S.cnt[k], k < 31 ? "," : "\n");
    printf("          peak k15=%llu k16=%llu\n",
           (unsigned long long)S.cnt[15], (unsigned long long)S.cnt[16]);
    if (total_canon != 93939712ull)
        printf("          *** WARNING: canonical total != 93,939,712 — investigate ***\n");

    /* pass B: per-popcount timing on the sampled canonical subsets (mod p0) */
    printf("----------------------------------------------------------------------\n");
    printf("  k |   canonical | samples |  mean us/subset | mean trans/subset | ns/trans\n");
    printf("----+-------------+---------+-----------------+-------------------+---------\n");
    double total_core_s = 0.0, total_trans = 0.0;
    for (int k = 0; k <= 31; k++) {
        if (S.cnt[k] == 0) continue;
        if (S.nsamp[k] == 0) { printf(" %2d | %11llu | 0 samples — skipped\n", k, (unsigned long long)S.cnt[k]); continue; }
        IeTime T;
        memset(&T, 0, sizeof T);
        T.C = &C; T.mod = primes[0]; T.samp = S.samp[k]; T.nsamp = S.nsamp[k];
        pthread_mutex_init(&T.mu, NULL);
        int nth = threads < T.nsamp ? threads : T.nsamp;
        int _tmd[256] = {0};
        for (int i = 0; i < nth; i++) if (pthread_create(&th[i], NULL, ie_time_worker, &T) == 0) _tmd[i] = 1; else ie_time_worker(&T);   /* FV2V F04-009#6 */
        for (int i = 0; i < nth; i++) if (_tmd[i]) pthread_join(th[i], NULL);
        double us = T.cpu_ns / 1e3 / T.nsamp;
        double tr = (double)T.trans / T.nsamp;
        printf(" %2d | %11llu | %7d | %15.1f | %17.0f | %7.2f\n",
               k, (unsigned long long)S.cnt[k], T.nsamp, us, tr,
               T.trans ? T.cpu_ns / (double)T.trans : 0.0);
        total_core_s += (double)S.cnt[k] * us / 1e6;
        total_trans += (double)S.cnt[k] * tr;
    }
    double scan_core_s = scan_wall * threads;
    printf("----------------------------------------------------------------------\n");
    printf("extrapolation, ONE prime pass (full 93.94M canonical subsets):\n");
    printf("  walk-DP core-seconds  = %.3e  (%.1f core-hours)\n", total_core_s, total_core_s / 3600);
    printf("  + canonicity scan     = %.3e core-seconds\n", scan_core_s);
    printf("  total transitions     = %.3e (eval sized 1.13e15)\n", total_trans);
    double pass_core_h = (total_core_s + scan_core_s) / 3600;
    printf("  per-pass:  %.1f core-h  =  %.2f h wall on 32 cores  =  %.2f h wall on 128 cores\n",
           pass_core_h, pass_core_h / 32, pass_core_h / 128);
    printf("  THREE passes on 128 cores:  %.2f h wall\n", 3 * pass_core_h / 128);
    printf("======================================================================\n");
    return 0;
}

/* ==========================================================================
 * ROUTE D — THE SECOND INSTRUMENT FOR THE PINNED (C6/C7) EXACT COUNT
 *   --dp-count [opts]
 *
 * PURPOSE. The published exact |C1∩C2∩C4∩C5∩C6∩C7| (= |C1–C7|, C3 dropped) =
 * 516,880,238,445,773,965,371,923,491,676,160 was first computed (2026-07-25)
 * by ONE instrument: the pinned-step signed inclusion–exclusion transfer walk
 * (--ie-count --ie-pin-c6c7 --ie-no-quotient above). This mode is a genuinely
 * different SECOND instrument that recomputes the same integer at full scale,
 * mirroring the two-instrument pattern used for |C1∩C2∩C4∩C5| (solve.c mask
 * DP + Route B IE) — except here the direct mask DP is (re)built in this
 * file, adapted to the slot-pinned instance.
 *
 * ALGORITHM CLASS (classical Held–Karp-style exact-cover subset DP; used, not
 * invented, here — the same class as solve.c's f1c5 primary, independently
 * reimplemented). State = (M, last, tracked-budget) where M = the explicit
 * bitmask of used FREE pairs, layered by popcount; pinned slots are FORCED
 * steps (pair fixed, orientation free) that advance (last, budget) with M
 * unchanged. There is NO inclusion–exclusion anywhere: no subsets-of-pairs
 * outer sum, no signs, no W(S), no capped-walk identity, no group quotient.
 * C1-distinctness is enforced by the mask itself (each free pair placed at
 * most once; each walk of the final full-mask layer used every pair exactly
 * once), where the IE engine enforces it by signed cancellation.
 *
 * BUDGET (C5) — tracked caps + algebraic coefficient extraction. Tracking the
 * full 5-class budget vector alongside a 2^27 mask space needs ~1.6 TB; so
 * the three SMALL classes (d1,d4,d6: caps B0=(2,·,·,7,1) at full 31) are
 * tracked exactly (48 combos, cap-overflow states killed), and the (d2,d3)
 * split is recovered algebraically: each d2-step multiplies the walk weight
 * by a formal y, the derived total s = #d2+#d3 = t − (tracked sum) is killed
 * when it exceeds B0_d2+B0_d3 = D, and the final answer is the y^{B0_d2}
 * coefficient of the degree-≤D polynomial V(y), obtained by running the DP at
 * D+1 nodes y = 1..D+1 and Lagrange-interpolating mod p. One EXTRA node
 * (y = D+2) is always run and checked against the fitted polynomial — an
 * end-to-end overdetermination gate on the whole kernel. The interpolation
 * needs division, so this mode runs mod the three Miller–Rabin-proven 63-bit
 * primes only (no 2^64 wrap pass); CRT reconstructs every coefficient K_b
 * exactly (each K_b ≤ |C1∩C2∩C4| < p0·p1·p2 — a rigorous envelope). The K_b
 * for b ≠ B0_d2 are exact counts of perturbed-budget variants — free
 * diagnostics printed alongside.
 *
 * INDEPENDENCE from --ie-count (what IS shared, and why that is sound):
 *   shared: the PROBLEM SPEC ONLY — the KW[]/build_pairs pair table, the
 *     class map d = hamming ∈ {1,2,3,4,6} with d=5 (C2) excluded, the
 *     TR-11 §5 B0 derivation (ie_b0g_dfs) and rung-spec labels
 *     (ie_parse_spec; orbit labels NAME rungs, no group math is used here),
 *     the SPEC C6/C7 pin constants cross-check, and scalar arithmetic
 *     utilities (ie_mulmod/ie_powmod/ie_invmod, prime selection, ie_crt3,
 *     u192 printing) whose correctness is checked end-to-end by the small-n
 *     brute-force equalities.
 *   NOT shared: everything that computes — the walk kernel, the state
 *     space, the budget mechanism, the distinctness mechanism, and the
 *     outer structure are all different in kind from the IE engine's.
 *
 * MEMORY. Layers hold [rank(M)][last][comb] u64 residues; `last` is stored
 * SPARSELY: after a free step, last = the exit hexagram of the placed pair,
 * so a free layer of popcount k needs only 2k slots (the 32 pairs partition
 * the 64 hexagrams — slot = 2*(position of the pair in M) + side); after a
 * forced step only that pin's 2 exits are possible (2 slots). Full-31 pinned
 * peak = layers 13+14 ≈ 200+216 GB resident — a 512 GB VM fits. Per-unit
 * (prime × node) runs are independent, so checkpointing is at unit
 * granularity: an eviction loses at most one unit.
 *
 * USAGE:
 *   ./verify --dp-count [--dp-spec "3.0,3.1,3.2@0" | --dp-spec full31@0]
 *            [--dp-pin SLOT:PAIR ...] [--dp-pin-c6c7] [--dp-b0 a,b,c,d,e]
 *            [--dp-mod all|p0|p1|p2] [--dp-threads N] [--dp-checkpoint FILE]
 *            [--dp-expect DECIMAL] [--dp-negctl] [--dp-no-budget]
 *            [--dp-size-only]
 * Defaults: spec full31@0; mod all; threads = online CPUs. --dp-negctl swaps
 * B0's d2/d4 budgets (count MUST differ). --dp-no-budget drops C5 entirely
 * (plain (M,last) DP, one node — the F4-variant cross-check). --dp-size-only
 * prints the layer plan (masks, bytes, peak resident) and exits.
 * Measured with these pins (2026-10-26, Route B agreeing; see the --ie-pin
 * block for the counts and credits): Q-1028 (Cook 2006's final-pair anchor,
 * Van den Berghe's framing), `--dp-spec full31@0 --dp-pin 31:31
 * --dp-pin-c6c7`, peak near 200 GB; Q-1027 (this project's five-boundary
 * set), `--dp-spec full31@0 --dp-pin 1:1 --dp-pin 3:3 --dp-pin 4:4
 * --dp-pin 20:20 --dp-pin 21:21 --dp-pin-c6c7`.
 * ========================================================================== */

static uint64_t dp_C[33][33];                     /* binomials (colex ranking) */
static void dp_binom_init(void) {
    for (int i = 0; i <= 32; i++) {
        for (int j = 0; j <= 32; j++) dp_C[i][j] = 0;
        dp_C[i][0] = 1;
        for (int j = 1; j <= i; j++)
            dp_C[i][j] = dp_C[i-1][j-1] + dp_C[i-1][j];
    }
}
/* rank r (numeric order) -> the r-th k-subset mask of [0,nf) */
static uint32_t dp_unrank(uint64_t r, int k, int nf) {
    uint32_t m = 0;
    for (int i = k; i >= 1; i--) {
        int p = i - 1;
        while (p + 1 < nf && dp_C[p+1][i] <= r) p++;
        m |= 1u << p;
        r -= dp_C[p][i];
    }
    return m;
}
static inline uint32_t dp_next_mask(uint32_t v) { /* Gosper: next same-popcount */
    uint32_t c = v & (0u - v);
    if (!c) return 0;
    uint32_t rr = v + c;
    return rr | (((v ^ rr) >> 2) / c);
}

#define DP_MAXCOMB 4096
/* Pin cap for --dp-pin (Q-1027, 2026-10-17). It was a literal 8 in two places (the argv parse and
 * the slot loop) with pqa/pqb sized [8] to match; five-boundary pinning ({1,4,21,25,27} ->
 * slots 1,3,4,20,21 plus the C6/C7 window 24..27) needs 9. Nothing else in this engine is sized
 * per pin: pin_at/pin_ord are per STEP (32), pinstr[160] holds 16 "SS:PP," tokens (96 chars),
 * DpStep.pin and DpLayer.kindsrc are pin ORDER indices (< npin). Overridable so a test can
 * rebuild the old cap (-DDP_MAXPIN=8) and show the 9-pin case is refused there. */
#ifndef DP_MAXPIN
#define DP_MAXPIN 16
#endif
typedef struct {
    int n, start;
    int pl[32];                /* instance pair list (KW pair indices) */
    int b0v[5];
    int no_budget, negctl;
    int npin;
    int pin_at[32];            /* [step t-1] = pl-position forced, or -1 */
    int pin_ord[32];           /* [step t-1] = pin order index, or -1 */
    int pqa[DP_MAXPIN], pqb[DP_MAXPIN]; /* pin order i -> its two hexagrams */
    char pinstr[512];   /* G6 F04-009#1 sibling: 512, not 160, so a build with a larger -DDP_MAXPIN cannot truncate the pin string */
    int nfree;
    int fpa[32], fpb[32];      /* free index -> hexagrams (PA/PB of the pair) */
    int fpl[32];               /* free index -> KW pair index (reporting) */
    /* budget split */
    int tcap[3];               /* tracked caps: d1,d4,d6 = b0v[0],b0v[3],b0v[4] */
    int cstr[3];               /* comb-index stride of a +1 in each tracked class */
    int ncomb;
    int D;                     /* b0v[1]+b0v[2] — interpolation degree bound */
    int nnodes;                /* D+2 (fit D+1, check 1); 1 in no_budget mode */
    int comb_final;
    uint8_t tsum[DP_MAXCOMB];  /* comb -> tracked sum */
    uint8_t trk_ok[3][DP_MAXCOMB];
    int8_t cmap[64][64];       /* [enter][last] -> class index, or -1 */
} DpCtx;

typedef struct {
    int t;                     /* layer holds state after step t */
    int pc;                    /* mask popcount (free steps done) */
    int kindsrc;               /* -1 = free step (or t=0 base), else pin order */
    int nls;                   /* last slots: 1 (t=0), 2 (forced), 2*pc (free) */
    uint64_t nm;               /* number of masks = C(nfree, pc) */
    uint64_t *v;               /* [nm][nls][ncomb] residues */
} DpLayer;

/* comb-vector transfer for one (source-last, orientation) arc; returns #adds */
static inline uint64_t dp_apply(const DpCtx *X, int ci, const uint64_t *sv,
                                uint64_t *tv, uint64_t mod, uint64_t y,
                                const uint8_t *aliveU) {
    const int nc = X->ncomb;
    uint64_t tr = 0;
    if (ci == 1) {                       /* d2 (untracked, weight y) */
        for (int c = 0; c < nc; c++) {
            uint64_t v = sv[c];
            if (!v || !aliveU[c]) continue;
            v = (uint64_t)((unsigned __int128)v * y % mod);
            uint64_t s = tv[c] + v; if (s >= mod) s -= mod;
            tv[c] = s; tr++;
        }
    } else if (ci == 2) {                /* d3 (untracked, weight 1) */
        for (int c = 0; c < nc; c++) {
            uint64_t v = sv[c];
            if (!v || !aliveU[c]) continue;
            uint64_t s = tv[c] + v; if (s >= mod) s -= mod;
            tv[c] = s; tr++;
        }
    } else {                             /* tracked: d1/d4/d6 -> comb shift */
        int ti = (ci == 0) ? 0 : (ci == 3) ? 1 : 2;
        int str = X->cstr[ti];
        const uint8_t *ok = X->trk_ok[ti];
        for (int c = 0; c < nc; c++) {
            uint64_t v = sv[c];
            if (!v || !ok[c]) continue;
            uint64_t s = tv[c + str] + v; if (s >= mod) s -= mod;
            tv[c + str] = s; tr++;
        }
    }
    return tr;
}

typedef struct {
    const DpCtx *X;
    const DpLayer *S;
    DpLayer *T;
    uint64_t mod, y;
    int pin;                   /* pin order index for forced step, else -1 */
    uint64_t next;             /* atomic chunk cursor */
    uint64_t chunk;
    const uint8_t *aliveU;
    uint64_t trans;
    pthread_mutex_t mu;
} DpStep;

static void *dp_step_worker(void *arg) {
    DpStep *W = arg;
    const DpCtx *X = W->X;
    const DpLayer *S = W->S;
    DpLayer *T = W->T;
    const int nc = X->ncomb;
    const uint64_t mod = W->mod, y = W->y;
    const uint8_t *aliveU = W->aliveU;
    uint64_t tr = 0;
    int bl[32];
    uint64_t pre[33], suf[33];
    const size_t tstride = (size_t)T->nls * nc, sstride = (size_t)S->nls * nc;
    for (;;) {
        uint64_t c0 = __atomic_fetch_add(&W->next, 1, __ATOMIC_RELAXED);
        uint64_t lo = c0 * W->chunk;
        if (lo >= T->nm) break;
        uint64_t hi = lo + W->chunk; if (hi > T->nm) hi = T->nm;
        const int k1 = T->pc;
        uint32_t m = dp_unrank(lo, k1, X->nfree);
        for (uint64_t r = lo; r < hi; r++) {
            {   uint32_t mm = m;
                for (int i = 0; i < k1; i++) { bl[i] = __builtin_ctz(mm); mm &= mm - 1; }
            }
            uint64_t *trow = T->v + (size_t)r * tstride;
            memset(trow, 0, tstride * 8);
            if (W->pin >= 0) {
                /* FORCED step: same mask; pair = the pin; 2 target slots */
                const uint64_t *srow = S->v + (size_t)r * sstride;
                int pa = X->pqa[W->pin], pb = X->pqb[W->pin];
                for (int ls = 0; ls < S->nls; ls++) {
                    int h;
                    if (S->kindsrc >= 0)      h = (ls & 1) ? X->pqb[S->kindsrc] : X->pqa[S->kindsrc];
                    else if (S->t == 0)       h = X->start;
                    else { int p = ls >> 1;   h = (ls & 1) ? X->fpb[bl[p]] : X->fpa[bl[p]]; }
                    const uint64_t *sv = srow + (size_t)ls * nc;
                    for (int o = 0; o < 2; o++) {          /* o=0: enter b, exit a */
                        int enter = o ? pa : pb;
                        int ci = X->cmap[enter][h];
                        if (ci < 0) continue;
                        tr += dp_apply(X, ci, sv, trow + (size_t)o * nc, mod, y, aliveU);
                    }
                }
            } else {
                /* FREE step: gather from the k1 sub-masks M' \ {j} */
                pre[0] = 0;
                for (int i = 0; i < k1; i++) pre[i+1] = pre[i] + dp_C[bl[i]][i+1];
                suf[k1] = 0;
                for (int i = k1 - 1; i >= 0; i--) suf[i] = suf[i+1] + dp_C[bl[i]][i];
                for (int jj = 0; jj < k1; jj++) {
                    int j = bl[jj];
                    int pa = X->fpa[j], pb = X->fpb[j];
                    const uint64_t *srow = S->v + (size_t)(pre[jj] + suf[jj+1]) * sstride;
                    uint64_t *tv0 = trow + (size_t)(2*jj) * nc;
                    for (int ls = 0; ls < S->nls; ls++) {
                        int h;
                        if (S->kindsrc >= 0)      h = (ls & 1) ? X->pqb[S->kindsrc] : X->pqa[S->kindsrc];
                        else if (S->t == 0)       h = X->start;
                        else { int p = ls >> 1;   int js = bl[p < jj ? p : p + 1];
                               h = (ls & 1) ? X->fpb[js] : X->fpa[js]; }
                        const uint64_t *sv = srow + (size_t)ls * nc;
                        for (int o = 0; o < 2; o++) {      /* o=0: enter b, exit a */
                            int enter = o ? pa : pb;
                            int ci = X->cmap[enter][h];
                            if (ci < 0) continue;
                            tr += dp_apply(X, ci, sv, tv0 + (size_t)o * nc, mod, y, aliveU);
                        }
                    }
                }
            }
            if (r + 1 < hi) m = dp_next_mask(m);
        }
    }
    pthread_mutex_lock(&W->mu);
    W->trans += tr;
    pthread_mutex_unlock(&W->mu);
    return NULL;
}

/* one DP unit: full n-step pass at (mod, node y); returns 0 ok */
static int dp_run_unit(const DpCtx *X, uint64_t mod, uint64_t y, int threads,
                       uint64_t *out_val, uint64_t *out_trans, double *out_wall) {
    struct timespec w0, w1;
    clock_gettime(CLOCK_MONOTONIC, &w0);
    DpLayer S, T;
    memset(&S, 0, sizeof S);
    S.t = 0; S.pc = 0; S.kindsrc = -1; S.nls = 1; S.nm = 1;
    S.v = calloc((size_t)X->ncomb, 8);
    if (!S.v) return 1;
    S.v[0] = 1 % mod;
    uint64_t trans = 0;
    for (int t = 1; t <= X->n; t++) {
        int pin = X->pin_ord[t-1];
        memset(&T, 0, sizeof T);
        T.t = t;
        T.pc = S.pc + (pin < 0 ? 1 : 0);
        T.kindsrc = pin;
        T.nls = (pin >= 0) ? 2 : 2 * T.pc;
        T.nm = dp_C[X->nfree][T.pc];
        size_t bytes = (size_t)T.nm * T.nls * X->ncomb * 8;
        T.v = malloc(bytes);
        if (!T.v) {
            printf("*** FAIL: layer t=%d alloc of %.1f GB failed\n", t, bytes / 1e9);
            free(S.v); return 1;
        }
        uint8_t aliveU[DP_MAXCOMB];
        for (int c = 0; c < X->ncomb; c++)
            aliveU[c] = X->no_budget ? 1 : ((t - (int)X->tsum[c]) <= X->D);
        DpStep W;
        memset(&W, 0, sizeof W);
        W.X = X; W.S = &S; W.T = &T; W.mod = mod; W.y = y; W.pin = pin;
        W.aliveU = aliveU;
        W.chunk = T.nm / ((uint64_t)threads * 8) + 1;
        if (W.chunk > 32768) W.chunk = 32768;
        pthread_mutex_init(&W.mu, NULL);
        int nth = threads;
        if ((uint64_t)nth > T.nm) nth = (int)T.nm;
        if (nth > 256) nth = 256;
        pthread_t th[256];
        int _dmd[256] = {0};
        for (int i = 0; i < nth; i++) if (pthread_create(&th[i], NULL, dp_step_worker, &W) == 0) _dmd[i] = 1; else dp_step_worker(&W);   /* FV2V F04-009#6: create failed -> run the lane inline so T.v is fully summed */
        for (int i = 0; i < nth; i++) if (_dmd[i]) pthread_join(th[i], NULL);
        trans += W.trans;
        free(S.v);
        S = T;
    }
    /* final layer: nm=1 (full mask); sum the target-budget comb over all lasts */
    uint64_t acc = 0;
    for (int ls = 0; ls < S.nls; ls++) {
        uint64_t v = S.v[(size_t)ls * X->ncomb + X->comb_final];
        acc += v; if (acc >= mod) acc -= mod;
    }
    free(S.v);
    clock_gettime(CLOCK_MONOTONIC, &w1);
    *out_val = acc;
    *out_trans = trans;
    *out_wall = (w1.tv_sec - w0.tv_sec) + (w1.tv_nsec - w0.tv_nsec) * 1e-9;
    return 0;
}

/* Lagrange fit of the D+1 coefficients from nodes y=1..D+1 (mod p), then the
 * overdetermination check at y=D+2. Returns 1 ok, 0 on check failure. */
static int dp_fit_check(const DpCtx *X, uint64_t p, const uint64_t *V, uint64_t *K) {
    int D = X->D, nf = D + 1;
    uint64_t num[64], tmp[64];
    for (int b = 0; b <= D; b++) K[b] = 0;
    for (int j = 0; j < nf; j++) {
        num[0] = 1;
        int deg = 0;
        uint64_t den = 1;
        for (int m = 0; m < nf; m++) {
            if (m == j) continue;
            uint64_t ym = (uint64_t)(m + 1) % p;
            tmp[0] = 0;
            for (int i = 0; i <= deg; i++) tmp[i+1] = num[i];
            for (int i = 0; i <= deg; i++) {
                uint64_t sb = ie_mulmod(num[i], ym, p);
                tmp[i] = (tmp[i] >= sb) ? tmp[i] - sb : tmp[i] + p - sb;
            }
            deg++;
            for (int i = 0; i <= deg; i++) num[i] = tmp[i];
            uint64_t d = ((uint64_t)(j + 1) + p - ym) % p;
            den = ie_mulmod(den, d, p);
        }
        uint64_t w = ie_mulmod(V[j] % p, ie_invmod(den, p), p);
        for (int b = 0; b <= D; b++)
            K[b] = (K[b] + ie_mulmod(num[b], w, p)) % p;
    }
    uint64_t yc = (uint64_t)(D + 2) % p, pw = 1, pred = 0;
    for (int b = 0; b <= D; b++) {
        pred = (pred + ie_mulmod(K[b], pw, p)) % p;
        pw = ie_mulmod(pw, yc, p);
    }
    return pred == V[nf];
}

/* ---- driver: --dp-count ---- */
static int dp_count_main(int argc, char **argv) {
    const char *spec = "full31@0", *ckpt = NULL, *expect = NULL, *modsel = "all";
    int threads = (int)sysconf(_SC_NPROCESSORS_ONLN);
    int negctl = 0, no_budget = 0, have_b0 = 0, size_only = 0;
    int b0_cli[5] = {0,0,0,0,0};
    int pin_slot[32], pin_pair[32], npin_cli = 0, pin_c6c7 = 0;
    for (int i = 2; i < argc; i++) {
        if (!strcmp(argv[i], "--dp-spec") && i + 1 < argc) spec = argv[++i];
        else if (!strcmp(argv[i], "--dp-mod") && i + 1 < argc) modsel = argv[++i];
        else if (!strcmp(argv[i], "--dp-threads") && i + 1 < argc) threads = atoi(argv[++i]);
        else if (!strcmp(argv[i], "--dp-checkpoint") && i + 1 < argc) ckpt = argv[++i];
        else if (!strcmp(argv[i], "--dp-expect") && i + 1 < argc) expect = argv[++i];
        else if (!strcmp(argv[i], "--dp-negctl")) negctl = 1;
        else if (!strcmp(argv[i], "--dp-no-budget")) no_budget = 1;
        else if (!strcmp(argv[i], "--dp-size-only")) size_only = 1;
        else if (!strcmp(argv[i], "--dp-pin") && i + 1 < argc) {
            int s, p;
            if (sscanf(argv[++i], "%d:%d", &s, &p) != 2 || npin_cli >= DP_MAXPIN) {
                fprintf(stderr, "bad --dp-pin (want SLOT:PAIR, max %d pins)\n", DP_MAXPIN); return 2;
            }
            pin_slot[npin_cli] = s; pin_pair[npin_cli] = p; npin_cli++;
        }
        else if (!strcmp(argv[i], "--dp-pin-c6c7")) pin_c6c7 = 1;
        else if (!strcmp(argv[i], "--dp-b0") && i + 1 < argc) {
            if (sscanf(argv[++i], "%d,%d,%d,%d,%d",
                       &b0_cli[0], &b0_cli[1], &b0_cli[2], &b0_cli[3], &b0_cli[4]) != 5) {
                fprintf(stderr, "bad --dp-b0\n"); return 2;
            }
            have_b0 = 1;
        }
        else { fprintf(stderr, "unknown --dp-count option %s\n", argv[i]); return 2; }
    }
    if (threads < 1) threads = 1;

    printf("======================================================================\n");
    printf("verify.c --dp-count : Route D — direct layered exact-cover mask DP\n");
    printf("(explicit used-pair bitmask, pins as forced steps; NO inclusion-\n");
    printf(" exclusion: no subset sum, no signs, no W(S), no quotient. Budget by\n");
    printf(" tracked (d1,d4,d6) caps + y^k coefficient extraction over (d2,d3),\n");
    printf(" Lagrange-interpolated mod 3 proven primes + CRT)\n");
    printf("======================================================================\n");
    if (!build_pairs()) return 1;
    if (!derive_pair_perms()) return 1;          /* only to LABEL rung specs */
    if (!ie_build_orbits()) { printf("*** FAIL: pair-orbit derivation\n"); return 1; }
    dp_binom_init();

    DpCtx X;
    memset(&X, 0, sizeof X);
    if (!ie_parse_spec(spec, X.pl, &X.n, &X.start)) {
        printf("*** FAIL: bad --dp-spec '%s'\n", spec);
        return 1;
    }
    X.no_budget = no_budget;
    X.negctl = negctl;

    /* ---- pins ---- */
    for (int k = 0; k < 32; k++) { X.pin_at[k] = -1; X.pin_ord[k] = -1; }
    if (pin_c6c7) {
        if (X.n != 31 || X.start != 0) {
            printf("*** FAIL: --dp-pin-c6c7 requires --dp-spec full31@0\n");
            return 1;
        }
        /* SPECIFICATION.md C6/C7 hexagram constants — independent cross-check
         * of the KW[]-derived pair table (same check as the IE variant). */
        static const int spec67[4][2] = {{29,46},{9,36},{11,52},{13,44}};
        for (int s = 24; s <= 27; s++) {
            int a = PA[s], b = PB[s];
            int sa = spec67[s - 24][0], sb = spec67[s - 24][1];
            if (!((a == sa && b == sb) || (a == sb && b == sa))) {
                printf("*** FAIL: KW pair #%d {%d,%d} != SPEC C6/C7 {%d,%d}\n",
                       s, a, b, sa, sb);
                return 1;
            }
            pin_slot[npin_cli] = s; pin_pair[npin_cli] = s; npin_cli++;
        }
    }
    int dup_pin = 0;
    if (npin_cli) {
        X.pinstr[0] = 0;
        for (int i = 0; i < npin_cli; i++) {
            int s = pin_slot[i], p = pin_pair[i];
            if (s < 1 || s > X.n) {
                printf("*** FAIL: pin slot %d outside 1..%d\n", s, X.n); return 1;
            }
            int q = -1;
            for (int j = 0; j < X.n; j++) if (X.pl[j] == p) { q = j; break; }
            if (q < 0) {
                printf("*** FAIL: pinned pair %d not in the instance pair list\n", p);
                return 1;
            }
            if (X.pin_at[s - 1] >= 0) {
                printf("*** FAIL: slot %d pinned twice\n", s); return 1;
            }
            for (int j = 0; j < i; j++) if (pin_pair[j] == p) dup_pin = 1;
            if (i >= DP_MAXPIN) { printf("*** FAIL: more than %d pins\n", DP_MAXPIN); return 1; }
            X.pin_at[s - 1] = q;
            char tb[16]; snprintf(tb, sizeof tb, "%s%d:%d", i ? "," : "", s, p);
            strncat(X.pinstr, tb, sizeof X.pinstr - strlen(X.pinstr) - 1);
        }
        X.npin = npin_cli;
    }
    if (dup_pin) {
        /* one pair at two slots cannot be a C1 permutation: N = 0 by definition
         * (matches the IE engine's duplicate-pin self-test). */
        printf("pins    : DUPLICATE pinned pair -> N = 0 identically\n");
        printf("RESULT  : N = 0\n");
        if (negctl) {   /* FV2V F04-009#3: a --dp-negctl with a duplicate pin returned 0 having compared nothing */
            if (expect) { int eq = !strcmp(expect, "0"); printf("          negctl vs %s : %s\nDP_COMPARED=1\n", expect, eq ? "*** EQUAL (the control did not perturb the count) ***" : "DIFFERS (control OK)"); return eq ? 1 : 0; }
            printf("*** FAIL: --dp-negctl with a duplicate pin compared NOTHING (no --dp-expect); a control that cannot be compared has not run\nDP_NEGCTL=NO_TARGET\nDP_COMPARED=0\n"); return 1;
        }
        if (expect) {
            int eq = !strcmp(expect, "0");
            printf("          vs expected %s : %s\n", expect, eq ? "MATCH" : "*** MISMATCH ***");
            return eq ? 0 : 1;
        }
        return 0;
    }
    /* pin order = slot order; free-pair list = instance minus pinned */
    {   int no = 0;
        for (int t = 0; t < X.n; t++)
            if (X.pin_at[t] >= 0) {
                X.pin_ord[t] = no;
                X.pqa[no] = PA[X.pl[X.pin_at[t]]];
                X.pqb[no] = PB[X.pl[X.pin_at[t]]];
                no++;
            }
        X.nfree = 0;
        for (int j = 0; j < X.n; j++) {
            int pinned = 0;
            for (int t = 0; t < X.n; t++) if (X.pin_at[t] == j) pinned = 1;
            if (!pinned) {
                X.fpl[X.nfree] = X.pl[j];
                X.fpa[X.nfree] = PA[X.pl[j]];
                X.fpb[X.nfree] = PB[X.pl[j]];
                X.nfree++;
            }
        }
        if (X.nfree + X.npin != X.n) { printf("*** FAIL: pin bookkeeping\n"); return 1; }
    }
    if (X.npin)
        printf("pins    : %d forced step(s) [slot:pair] %s (orientation free);\n"
               "          mask covers the %d free pairs; the mod-24 free-action\n"
               "          gate does NOT apply under pins (informational only)\n",
               X.npin, X.pinstr, X.nfree);

    /* ---- budget ---- */
    if (no_budget) {
        if (have_b0) { printf("*** FAIL: --dp-b0 contradicts --dp-no-budget\n"); return 1; }
        if (negctl) {
            /* Route D's negctl is a d2/d4 budget swap; with no budget there is nothing to
             * swap and the "control" would be the baseline wearing a banner (2026-09-03). */
            printf("*** FAIL: --dp-negctl has NOTHING to perturb under --dp-no-budget (the swap\n"
                   "          acts on the C5 budget, which this mode drops). This control has\n"
                   "          not passed; it has not run.\n");
            printf("DP_NEGCTL=INAPPLICABLE\n");
            return 1;
        }
        printf("budget  : NONE (--dp-no-budget: C5 dropped; plain (M,last) DP)\n");
        X.ncomb = 1; X.D = 0; X.nnodes = 1; X.comb_final = 0;
        X.tsum[0] = 0;
    } else {
        if (have_b0) memcpy(X.b0v, b0_cli, sizeof X.b0v);
        else if (X.n == 31) {
            for (int i = 0; i < 31; i++) {
                int d = hamming(KW[2 * i + 1], KW[2 * i + 2]);
                int ci = cls_ix(d);
                if (ci < 0) { printf("*** FAIL: KW boundary outside classes\n"); return 1; }
                X.b0v[ci]++;
            }
            printf("budget  : full-31 B0 from KW boundary multiset = (%d,%d,%d,%d,%d)\n",
                   X.b0v[0], X.b0v[1], X.b0v[2], X.b0v[3], X.b0v[4]);
        } else {
            int cnt[5] = {0,0,0,0,0};
            ie_b0g_found = 0;
            ie_b0g_dfs(X.pl, X.n, 0, X.start, 0, cnt, X.b0v);
            if (!ie_b0g_found) { printf("*** FAIL: no completing walk (B0 DFS)\n"); return 1; }
            printf("budget  : rung B0 via TR-11 SS5 Step-1 DFS = (%d,%d,%d,%d,%d)\n",
                   X.b0v[0], X.b0v[1], X.b0v[2], X.b0v[3], X.b0v[4]);
        }
        if (negctl) {
            /* Q-291 guard, PORTED from the IE route (it landed there 2026-08-27 and not
             * here — Codex V2-F59 #6, 2026-09-03). The swap is the IDENTITY whenever
             * d2 == d4; on the PUBLISHED n=13 rung 3.0,4.0,6.2@0, B0 = (1,6,0,6,0), this
             * route printed "NEGATIVE CONTROL: d2/d4 budgets swapped -> (1,6,0,6,0)", then
             * N = 2,063,395,607,040 — the baseline value the control exists to differ from —
             * and "RESULT: pass complete", rc 0. A control that CANNOT perturb has not run. */
            if (X.b0v[1] == X.b0v[3]) {
                printf("*** FAIL: --dp-negctl cannot perturb this rung — d2 == d4 == %d, so swapping\n"
                       "          them is the IDENTITY and the count CANNOT differ. This control has\n"
                       "          not passed; it has not run. Use --dp-b0 to supply a budget that\n"
                       "          actually differs, or perturb a different coordinate.\n", X.b0v[1]);
                printf("DP_NEGCTL=INAPPLICABLE\n");
                return 1;
            }
            int tt = X.b0v[1]; X.b0v[1] = X.b0v[3]; X.b0v[3] = tt;
            printf("budget  : *** NEGATIVE CONTROL: d2/d4 budgets swapped -> (%d,%d,%d,%d,%d);\n"
                   "          the count MUST differ from the published value ***\n",
                   X.b0v[0], X.b0v[1], X.b0v[2], X.b0v[3], X.b0v[4]);
        }
        int sum = 0;
        for (int c = 0; c < 5; c++) { if (X.b0v[c] < 0) { printf("*** FAIL: bad B0\n"); return 1; } sum += X.b0v[c]; }
        if (sum != X.n) {
            printf("*** FAIL: budget sum %d != n=%d\n", sum, X.n);
            return 1;
        }
        X.tcap[0] = X.b0v[0]; X.tcap[1] = X.b0v[3]; X.tcap[2] = X.b0v[4];
        X.cstr[2] = 1;
        X.cstr[1] = X.tcap[2] + 1;
        X.cstr[0] = (X.tcap[1] + 1) * (X.tcap[2] + 1);
        X.ncomb = (X.tcap[0] + 1) * X.cstr[0];
        if (X.ncomb > DP_MAXCOMB) { printf("*** FAIL: tracked-comb space too large\n"); return 1; }
        X.D = X.b0v[1] + X.b0v[2];
        X.nnodes = X.D + 2;
        X.comb_final = X.tcap[0] * X.cstr[0] + X.tcap[1] * X.cstr[1] + X.tcap[2];
        for (int c = 0; c < X.ncomb; c++) {
            int a = c / X.cstr[0], d4 = (c / X.cstr[1]) % (X.tcap[1] + 1), e = c % (X.tcap[2] + 1);
            X.tsum[c] = (uint8_t)(a + d4 + e);
            X.trk_ok[0][c] = a  < X.tcap[0];
            X.trk_ok[1][c] = d4 < X.tcap[1];
            X.trk_ok[2][c] = e  < X.tcap[2];
        }
        printf("split   : tracked (d1,d4,d6) caps (%d,%d,%d) -> %d combs; derived\n"
               "          s = #d2+#d3 killed above D=%d; y on d2-steps; N = the\n"
               "          y^%d coefficient, fit at y=1..%d, checked at y=%d\n",
               X.tcap[0], X.tcap[1], X.tcap[2], X.ncomb, X.D,
               X.b0v[1], X.D + 1, X.D + 2);
    }
    /* class map: d = hamming(last, enter); 0 and the C2-forbidden 5 excluded
     * (no-budget negative control would swap the forbidden class — the IE
     * engine covers that control; here negctl is the budget swap above). */
    for (int enter = 0; enter < 64; enter++)
        for (int h = 0; h < 64; h++) {
            int d = hamming(h, enter);
            int ci = (d == 0 || d == 5) ? -1 : cls_ix(d);
            X.cmap[enter][h] = (int8_t)(no_budget ? (ci < 0 ? -1 : 2) : ci);
        }

    printf("instance: n=%d start=%d spec=%s nfree=%d  pairs=", X.n, X.start, spec, X.nfree);
    for (int i = 0; i < X.n; i++) printf("%s%d", i ? "," : "", X.pl[i]);
    printf("\n");

    /* ---- layer plan (also the --dp-size-only output) ---- */
    {   double peak = 0, prev = 0;
        int pc = 0;
        for (int t = 1; t <= X.n; t++) {
            int pin = X.pin_ord[t-1];
            pc += (pin < 0) ? 1 : 0;
            int nls = (pin >= 0) ? 2 : 2 * pc;
            double gb = (double)dp_C[X.nfree][pc] * nls * X.ncomb * 8 / 1e9;
            if (gb + prev > peak) peak = gb + prev;
            if (size_only)
                printf("  layer t=%2d %s pc=%2d masks=%llu nls=%2d  %.2f GB\n",
                       t, pin >= 0 ? "PIN " : "free", pc,
                       (unsigned long long)dp_C[X.nfree][pc], nls, gb);
            prev = gb;
        }
        printf("memory  : peak resident (two adjacent layers) = %.1f GB; units = %d\n",
               peak, X.nnodes * 3);
        if (size_only) return 0;
    }

    uint64_t primes[3];
    ie_pick_primes(primes);
    for (int i = 0; i < 3; i++)
        if (!ie_is_prime_u64(primes[i])) { printf("*** FAIL: prime selection\n"); return 1; }
    printf("primes  : p0=%llu p1=%llu p2=%llu (Miller-Rabin-proven at startup)\n",
           (unsigned long long)primes[0], (unsigned long long)primes[1],
           (unsigned long long)primes[2]);

    int runp[3] = {0,0,0};
    if (!strcmp(modsel, "all")) runp[0] = runp[1] = runp[2] = 1;
    else if (!strcmp(modsel, "p0")) runp[0] = 1;
    else if (!strcmp(modsel, "p1")) runp[1] = 1;
    else if (!strcmp(modsel, "p2")) runp[2] = 1;
    else { printf("*** FAIL: bad --dp-mod '%s' (all|p0|p1|p2)\n", modsel); return 1; }

    /* ---- unit checkpoint (prime x node granularity) ----
     * DPv2 (2026-09-03): every U row carries dp_ck_hash; a DPv1 file (unhashed rows) is
     * refused by the header compare below — loudly, as a mismatch, never silently re-run. */
    char hdr[512];
    snprintf(hdr, sizeof hdr,
             "DPv2 n=%d start=%d b0=%d,%d,%d,%d,%d nb=%d negctl=%d D=%d nodes=%d pins=%s pl=",
             X.n, X.start, X.b0v[0], X.b0v[1], X.b0v[2], X.b0v[3], X.b0v[4],
             X.no_budget, X.negctl, X.D, X.nnodes, X.npin ? X.pinstr : "-");
    for (int i = 0; i < X.n; i++) {
        char tb[8]; snprintf(tb, sizeof tb, "%s%d", i ? "," : "", X.pl[i]);
        strncat(hdr, tb, sizeof hdr - strlen(hdr) - 1);
    }
    uint64_t V[3][64];
    int have[3][64];
    memset(have, 0, sizeof have);
    FILE *ck = NULL;
    if (ckpt) {
        FILE *f = fopen(ckpt, "r");
        if (f) {
            char line[600];
            if (!fgets(line, sizeof line, f)) {
                printf("*** FAIL: empty checkpoint %s\n", ckpt); fclose(f); return 1;
            }
            line[strcspn(line, "\n")] = 0;
            if (strcmp(line, hdr)) {
                printf("*** FAIL: checkpoint header mismatch in %s\n  have: %s\n  want: %s\n",
                       ckpt, line, hdr);
                fclose(f); return 1;
            }
            int pi, nj; unsigned long long vv, ckh;
            int resumed = 0, rows_bad = 0;
            while (fscanf(f, "U %d %d %llu %llu\n", &pi, &nj, &vv, &ckh) == 4) {
                if (ckh != dp_ck_hash(pi, nj, (uint64_t)vv)) { rows_bad++; continue; }
                if (pi < 0 || pi > 2 || nj < 0 || nj >= X.nnodes || have[pi][nj]) continue;
                V[pi][nj] = vv; have[pi][nj] = 1; resumed++;
            }
            fclose(f);
            if (rows_bad) {
                printf("*** FAIL: %d corrupted checkpoint row(s) in %s — refusing to resume.\n",
                       rows_bad, ckpt);
                printf("         A row that fails its own hash was silently installed as a unit\n"
                       "         value before 2026-09-03 (the IE route had this gate since Q-286).\n");
                printf("DP_CHECKPOINT=CORRUPT\n");
                return 1;
            }
            printf("[dp] resumed %d completed unit(s) from %s\n", resumed, ckpt);
            ck = fopen(ckpt, "a");
        } else {
            ck = fopen(ckpt, "w");
            if (ck) { fprintf(ck, "%s\n", hdr); if (fflush(ck) != 0 || fsync(fileno(ck)) != 0) { printf("*** FAIL: cannot write the checkpoint header to %s\n", ckpt); fclose(ck); return 1; } }
        }
        if (!ck) { printf("*** FAIL: cannot open checkpoint %s\n", ckpt); return 1; }
    }

    /* ---- the units ---- */
    double tot_wall = 0;
    for (int pi = 0; pi < 3; pi++) {
        if (!runp[pi]) continue;
        for (int nj = 0; nj < X.nnodes; nj++) {
            if (have[pi][nj]) continue;
            uint64_t val, tr;
            double wall;
            if (dp_run_unit(&X, primes[pi], (uint64_t)(nj + 1), threads, &val, &tr, &wall))
                return 1;
            V[pi][nj] = val; have[pi][nj] = 1;
            tot_wall += wall;
            printf("[dp] unit p%d y=%-2d  V=%llu  trans=%llu  wall=%.1fs\n",
                   pi, nj + 1, (unsigned long long)val, (unsigned long long)tr, wall);
            fflush(stdout);
            if (ck) { fprintf(ck, "U %d %d %llu %llu\n", pi, nj, (unsigned long long)val,
                              (unsigned long long)dp_ck_hash(pi, nj, val));
                      if (fflush(ck) != 0 || fsync(fileno(ck)) != 0 || ferror(ck)) { printf("*** FAIL: a Route D checkpoint row could not be written or fsynced\nDP_CHECKPOINT=WRITE-FAILED\n"); fclose(ck); return 1; } }   /* G6 F04-009#7 */
        }
    }
    if (ck && fclose(ck) != 0) { printf("*** FAIL: closing the Route D checkpoint failed\nDP_CHECKPOINT=WRITE-FAILED\n"); return 1; }
    if (!(runp[0] && runp[1] && runp[2])) {
        printf("RESULT: partial (single-modulus) run complete — no CRT\n");
        if (negctl) { printf("*** FAIL: --dp-negctl ran but NOTHING was compared (a single-modulus run has no CRT value to compare)\nDP_NEGCTL=NO_TARGET\nDP_COMPARED=0\n"); return 1; } return 0;   /* G6 F04-009#4 */
    }

    /* ---- fit + overdetermination check + CRT ---- */
    uint64_t K[3][64];
    int fails = 0;
    for (int pi = 0; pi < 3; pi++) {
        if (X.no_budget) { K[pi][0] = V[pi][0]; continue; }
        if (!dp_fit_check(&X, primes[pi], V[pi], K[pi])) {
            printf("*** FAIL: overdetermination check at p%d (node y=%d does not\n"
                   "          lie on the degree-%d fit) — kernel integrity gate\n",
                   pi, X.D + 2, X.D);
            fails++;
        } else
            printf("fit     : p%d degree-%d fit OK; check node y=%d MATCHES\n",
                   pi, X.D, X.D + 2);
    }
    if (fails) return 1;
    int nb_out = X.no_budget ? 1 : X.D + 1;
    u192 N = {{0, 0, 0}};
    char dec[64];
    printf("----------------------------------------------------------------------\n");
    for (int b = 0; b < nb_out; b++) {
        uint64_t a3[3] = { K[0][b], K[1][b], K[2][b] };
        u192 Kb;
        ie_crt3(primes, a3, &Kb);
        u192_print(Kb, dec);
        if (X.no_budget) {
            printf("CRT     : N = %s   (no-budget count)\n", dec);
            N = Kb;
        } else if (b == X.b0v[1]) {
            printf("CRT     : K[%2d] = %-45s  <== N (budget (%d,%d,%d,%d,%d))\n",
                   b, dec, X.b0v[0], X.b0v[1], X.b0v[2], X.b0v[3], X.b0v[4]);
            N = Kb;
        } else
            printf("          K[%2d] = %-45s  (perturbed budget (%d,%d,%d,%d,%d))\n",
                   b, dec, X.b0v[0], b, X.D - b, X.b0v[3], X.b0v[4]);
    }
    printf("----------------------------------------------------------------------\n");
    u192_print(N, dec);
    printf("RESULT  : N = %s\n", dec);
    printf("          N mod 24 = %u%s\n", u192_mod(N, 24),
           X.npin ? "  (informational — free-action gate N/A under pins)"
                  : (X.n == 31 && !negctl)
                    ? (u192_mod(N, 24) == 0 ? "  (free-action gate: ok)"
                                            : "  *** FAIL: expected 0 ***") : "");
    if (X.n == 31 && !negctl && !X.npin && u192_mod(N, 24) != 0) fails++;
    const char *target = expect;
    int compared = 0;
    if (!target && X.n == 31 && !have_b0)
        target = X.no_budget
                 ? (X.npin ? NULL : LC_PUBLISHED_COUNT_C1C2C4)
                 : ((pin_c6c7 && X.npin == 4) ? LC_PUBLISHED_COUNT_C1C7NOC3
                             : (X.npin ? NULL : LC_PUBLISHED_COUNT));
    if (target) {
        u192 E; if (!u192_parse(target, &E)) { printf("*** FAIL: expected value is not an unsigned decimal: %s\n", target); return 1; }   /* FV2V F04-009#2 */
        int eq = u192_eq(N, E);
        compared = 1;
        if (negctl) {
            printf("          vs published %s : %s (negative control %s)\n", target,
                   eq ? "EQUAL" : "DIFFERS", eq ? "*** FAILED ***" : "passed");
            if (eq) fails++;
        } else {
            printf("          vs expected %s : %s\n", target,
                   eq ? "MATCH" : "*** MISMATCH ***");
            if (!eq) fails++;
        }
    } else {
        printf("compare : NONE — no published exact for this configuration and no --dp-expect\n");
    }
    /* Second half of the Q-291 shape (Codex V2-F59 #6, adjudicator-noted): on a rung with
     * no default target the negctl printed "MUST differ" and enforced nothing, so even a
     * functioning swap would have passed vacuously. Mirror of the IE guard. */
    if (negctl && !compared) {
        printf("*** FAIL: --dp-negctl ran but NOTHING was compared — no default published\n"
               "          target for this configuration and no --dp-expect. \"The count MUST\n"
               "          differ\" was narrated, not enforced; a control that cannot be\n"
               "          compared has not passed, it has not run.\n");
        printf("DP_NEGCTL=NO_TARGET\n");
        fails++;
    }
    printf("DP_COMPARED=%d\n", compared);
    printf("RESULT: pass complete (%d units, %.1fs total unit wall)%s\n",
           3 * X.nnodes, tot_wall, fails ? "  *** WITH FAILURES ***" : "");
    return fails ? 1 : 0;
}

/* ==========================================================================
 * CLEAN-ROOM KNUTH PROBER  (--knuth-anchors / --knuth-probe)   [task #194]
 *
 * WHAT THIS IS. A second, clean-room instrument on the published Knuth
 * random-probe estimate of |C1 n C2 n C3 n C4 n C5 n C6 n C7| ~= 5.21e31
 * (SEARCH_SPACE_SIZE.md "The C1-C7 space"; produced by solve.c's
 * --estimate-knuth under SOLVE_KNUTH_C67=1). Per the #163 audit that
 * estimate's ONE uncorroborated factor at full scale is the C3 conditional
 * ratio (~0.101): every existing full-scale cross-check is C3-free by scope
 * (the no-C3 denominator 5.16880...e32 is exact and two-instrument — Routes
 * B and D above — and the canonical shas prove consistency with the
 * HISTORICAL C3 predicate, not its correctness). This prober therefore
 * carries its OWN C3 predicate and its OWN C6/C7 pin logic, derived from
 * the published definitions, so a coherent day-one C3 defect in solve.c
 * would show here as a stable shift in the estimate, not be inherited.
 * Pre-registration (agreement gate frozen before any run): the 2026-08-08
 * cleanroom pre-registration, whose digest is escrowed in
 * documentation/PREREGISTRATION_ESCROW.md (the document itself is not published).
 *
 * INDEPENDENCE (same discipline as the rest of this file). No solve.c
 * header, table, constant, or transliterated function. Sources:
 *   - SPECIFICATION.md: C1-C5 definitions, the C5 multiset literal
 *     {1:2,2:20,3:13,4:19,6:9}, C3's threshold cd(S) <= 12.125 (x64 form:
 *     Sum_h |pos(h)-pos(h^63)| <= 776), and C6/C7's concrete pinned pair
 *     sets {29,46},{9,36} (C7, slots 24-25) / {11,52},{13,44} (C6, slots
 *     26-27), orientation free.
 *   - lean/C3Decomposition.lean: the machine-checked slot decomposition
 *     C3 = 16 + 8*G (8 self-complement pairs contribute the constant 16;
 *     G = Sum over the 12 cross complement-couples of |slot(u)-slot(v)|).
 *     Both forms are computed here INDEPENDENTLY at every complete leaf and
 *     cross-asserted — a spec-vs-Lean identity check on every evaluation.
 *   - verify.py --recount-subtree (the sibling clean-room instrument, NOT
 *     solve.c) pins the published tree-node convention: the walk tracks the
 *     COMBINED 63-transition C5 multiset (within-pair distances consumed as
 *     pairs are placed, budget[within] checked AFTER consuming the
 *     boundary), and tree_nodes counts every reached state including the
 *     (prefix) root. Leaf counts are convention-independent; the node
 *     convention only matters for reproducing the published 443 / 62,256 /
 *     9,422,793 anchors exactly.
 *
 * THE ALGORITHM (Knuth 1975, "Estimating the efficiency of backtrack
 * programs"). One probe: W = 1 at the root (the C4-forced (63,0) state, or
 * a deeper KW-following prefix state); at a node build the FULL list of
 * live children — (pair, orientation) placements passing C2 (boundary
 * d != 5) and the combined C5 budget — pick uniformly among the d children,
 * W *= d, descend; stop at a dead end or a complete 32-slot leaf. The leaf
 * weight (captured at completion, before any further multiplication) is an
 * unbiased estimator of the leaf count; Sum of W over visited states
 * estimates tree nodes; testing C3 at the leaf gives the canonical count.
 * X and X^2 are accumulated per probe for a Wald CI. RNG: splitmix64
 * (Steele-Lea-Flood, public domain constants), fixed seed recorded in the
 * result line; child selection by modulo — bias < d/2^64 (d <= 62), i.e.
 * < 4e-18, negligible against the ~1e-2 statistical error.
 *
 * C6/C7 PIN LOGIC (--knuth-probe default; --knuth-no-c67 disables). At
 * slots 24-27 the only candidate is that slot's spec-pinned pair (both
 * orientations); at all other slots the four pinned pairs are excluded.
 * The exclusion removes only subtrees with zero pin-satisfying leaves (a
 * pinned pair placed elsewhere makes its slot's pin unsatisfiable), so the
 * leaf estimators remain unbiased for the pinned targets while probes die
 * earlier. NOTE this walks a DIFFERENT tree from solve.c's pinned walk —
 * identical leaf set, so the leaf estimands agree in expectation, but the
 * node estimate is not comparable to solve.c's published pinned-tree-nodes
 * figure, and per-probe variance differs. That divergence is deliberate:
 * independence extends to the pin mechanism itself.
 *
 * VALIDATION (--knuth-anchors; run it BEFORE trusting any probe):
 *   1. structural: KW pairing partner-exact; within-pair multiset
 *      {2:12,4:12,6:8} + KW boundary multiset == the C5 literal; 8
 *      self-complement pairs / 12 cross-couples (Lean's counts); the four
 *      spec pin sets match KW pairs 24-27; c3x64(KW) == 776 == 16 + 8*95.
 *   2. exact subtree anchors: exhaustive DFS below KW-following prefixes,
 *      gated on the published exact counts (SEARCH_SPACE_SIZE §Validation,
 *      TR-5 §3): 5-free 443 nodes / 4 canonical, 7-free 62,256 / 2,232,
 *      9-free 9,422,793 / 16,504, and exactly 8 of the 16,504 satisfying
 *      C6/C7 (SEARCH_SPACE_SIZE §C1-C7). The spec-vs-Lean C3 identity is
 *      asserted at every complete leaf reached (696K+ evaluations).
 *   3. machinery: a fixed-seed probe run on the 9-free prefix must agree
 *      with the exact counts within 4 sigma of its own Wald CI — this
 *      exercises the weighting/RNG path the exact DFS does not.
 *
 * USAGE:
 *   ./verify --knuth-anchors
 *   ./verify --knuth-probe N [--knuth-seed S] [--knuth-threads T]
 *            [--knuth-no-c67] [--knuth-free F]
 * N probes; S = RNG seed (0x... or decimal; default 20260808); T worker
 * threads (default 1); F = probe the KW (32-F)-slot prefix subtree instead
 * of the full tree (validation aid; default 31 = full). Threads use
 * disjoint 2^40-draw splitmix64 segments (a probe consumes <= 31 draws, so
 * segments cannot overlap below ~3.5e10 probes/thread).
 * ========================================================================== */

/* Spec constants, restated from the PUBLISHED documents (not from solve.c). */
static const int KN_C5FULL[7] = {0, 2, 20, 13, 19, 0, 9};  /* SPECIFICATION.md C5:
                                  * index d -> count; {1:2,2:20,3:13,4:19,6:9} */
#define KN_C3MAX 776              /* SPECIFICATION.md C3: 64 * 12.125 */
#define KN_PIN_LO 24              /* C6/C7 pin slots 24..27 (positions 48..55) */
static const int KN_PIN_SETS[4][2] = {  /* SPECIFICATION.md C7 then C6, in slot order:
                                         * {s48,s49}={011101b,101110b} {s50,s51}={001001b,100100b}
                                         * {s52,s53}={001011b,110100b} {s54,s55}={001101b,101100b} */
    {29, 46}, {9, 36}, {11, 52}, {13, 44}
};
#define KN_SEED_DEFAULT 20260808ULL

/* Derived-at-init tables (from the KW table + partner(), both spec-derived). */
static int KN_WD[32];             /* within-pair Hamming distance per pair    */
static int KN_CU[12], KN_CV[12];  /* the 12 cross complement-couples (i < j)  */
static int KN_NCOUPLE, KN_NSELF;

/* Derive the complement-couple structure and check every finite fact this
 * prober rests on. Returns 0 (with a printed reason) on any failure — a
 * failure here is a FINDING about the published definitions, not a state to
 * patch around. */
static int kn_init(void) {
    if (!build_pairs()) return 0;
    int wcnt[7] = {0}, bcnt[7] = {0};
    for (int i = 0; i < 32; i++) {
        KN_WD[i] = hamming(PA[i], PB[i]);
        wcnt[KN_WD[i]]++;
    }
    for (int i = 0; i < 31; i++) bcnt[hamming(KW[2 * i + 1], KW[2 * i + 2])]++;
    for (int d = 0; d < 7; d++)
        if (wcnt[d] + bcnt[d] != KN_C5FULL[d]) {
            printf("*** KN INIT FAIL: within+boundary multiset != C5 literal at d=%d "
                   "(%d+%d != %d)\n", d, wcnt[d], bcnt[d], KN_C5FULL[d]);
            return 0;
        }
    KN_NCOUPLE = KN_NSELF = 0;
    for (int i = 0; i < 32; i++) {
        int ca = comp6(PA[i]), j = -1;
        for (int k = 0; k < 32; k++)
            if (PA[k] == ca || PB[k] == ca) { j = k; break; }
        if (j < 0 || !((comp6(PA[i]) == PA[j] && comp6(PB[i]) == PB[j]) ||
                       (comp6(PA[i]) == PB[j] && comp6(PB[i]) == PA[j]))) {
            printf("*** KN INIT FAIL: pairing not closed under complement at pair %d\n", i);
            return 0;
        }
        if (j == i) KN_NSELF++;
        else if (j > i) { KN_CU[KN_NCOUPLE] = i; KN_CV[KN_NCOUPLE] = j; KN_NCOUPLE++; }
    }
    if (KN_NSELF != 8 || KN_NCOUPLE != 12) {   /* lean/C3Decomposition.lean counts */
        printf("*** KN INIT FAIL: %d self-complement pairs / %d couples (want 8 / 12)\n",
               KN_NSELF, KN_NCOUPLE);
        return 0;
    }
    for (int k = 0; k < 4; k++) {              /* spec C6/C7 sets == KW pairs 24..27 */
        int a = PA[KN_PIN_LO + k], b = PB[KN_PIN_LO + k];
        int u = KN_PIN_SETS[k][0], v = KN_PIN_SETS[k][1];
        if (!((a == u && b == v) || (a == v && b == u))) {
            printf("*** KN INIT FAIL: spec C6/C7 pin set %d {%d,%d} != KW pair %d "
                   "{%d,%d}\n", k, u, v, KN_PIN_LO + k, a, b);
            return 0;
        }
    }
    return 1;
}

/* C3, form 1 — the SPECIFICATION.md definition, computed directly:
 * Sum over all 64 hexagrams of |pos(h) - pos(h ^ 63)|. */
static int kn_c3_direct(const int *pos) {
    int s = 0;
    for (int h = 0; h < 64; h++) {
        int d = pos[h] - pos[h ^ 63];
        s += d < 0 ? -d : d;
    }
    return s;
}

/* C3, form 2 — the lean/C3Decomposition.lean slot decomposition 16 + 8*G. */
static int kn_c3_slots(const int *slot_of) {
    int g = 0;
    for (int c = 0; c < 12; c++) {
        int d = slot_of[KN_CU[c]] - slot_of[KN_CV[c]];
        g += d < 0 ? -d : d;
    }
    return 16 + 8 * g;
}

/* Shared walk/DFS state (small; per-thread instances are heap-allocated). */
typedef struct {
    int budget[7];                /* remaining combined C5 multiset            */
    int pos[64];                  /* position of each hexagram (valid entries:
                                   * the pairs placed on the current path)     */
    int slot_of[32];              /* slot index of each placed pair            */
    int step0, last0;             /* prefix: first free slot, prefix exit hex  */
    uint32_t used0;               /* prefix: pair usage mask                   */
} KnState;

/* Build the KW-following prefix occupying slots 0..(32-nfree-1) in KW's own
 * orientations, consuming the combined budget. Returns 0 if infeasible (it
 * never is for the published KW — a failure is a finding). */
static int kn_prefix(KnState *S, int nfree) {
    int nplaced = 32 - nfree;
    for (int d = 0; d < 7; d++) S->budget[d] = KN_C5FULL[d];
    S->budget[KN_WD[0]]--;                     /* pair 0's within transition */
    S->pos[PA[0]] = 0; S->pos[PB[0]] = 1;      /* C4: (63, 0) at slot 0      */
    S->slot_of[0] = 0;
    int last = PB[0];
    for (int t = 1; t < nplaced; t++) {
        int f = PA[t], s = PB[t];              /* KW orientation as published */
        int bd = hamming(last, f);
        if (bd == 5 || S->budget[bd] == 0) return 0;
        S->budget[bd]--;
        if (S->budget[KN_WD[t]] == 0) return 0;
        S->budget[KN_WD[t]]--;
        S->pos[f] = 2 * t; S->pos[s] = 2 * t + 1;
        S->slot_of[t] = t;
        last = s;
    }
    S->step0 = nplaced;
    S->last0 = last;
    S->used0 = (nplaced >= 32) ? 0xFFFFFFFFu : ((1u << nplaced) - 1u);
    return 1;
}

/* ---- exact exhaustive DFS below a prefix (the anchor instrument) ---- */
typedef struct {
    KnState st;
    uint64_t nodes, leaves, canon, canon67, identfail;
} KnExact;

static void kn_exact_rec(KnExact *E, int step, int last, uint32_t used) {
    E->nodes++;
    if (step == 32) {
        E->leaves++;
        int c3 = kn_c3_direct(E->st.pos);
        if (c3 != kn_c3_slots(E->st.slot_of)) E->identfail++;
        if (c3 <= KN_C3MAX) {
            E->canon++;
            int p67 = 1;
            for (int k = 0; k < 4; k++)
                if (E->st.slot_of[KN_PIN_LO + k] != KN_PIN_LO + k) p67 = 0;
            if (p67) E->canon67++;
        }
        return;
    }
    for (int p = 1; p < 32; p++) {
        if (used & (1u << p)) continue;
        int wd = KN_WD[p];
        for (int o = 0; o < 2; o++) {
            int f = o ? PB[p] : PA[p], s = o ? PA[p] : PB[p];
            int bd = hamming(last, f);
            if (bd == 5 || bd == 0 || E->st.budget[bd] == 0) continue;
            if (wd == bd ? E->st.budget[bd] < 2 : E->st.budget[wd] == 0) continue;
            E->st.budget[bd]--; E->st.budget[wd]--;
            E->st.pos[f] = 2 * step; E->st.pos[s] = 2 * step + 1;
            E->st.slot_of[p] = step;
            kn_exact_rec(E, step + 1, s, used | (1u << p));
            E->st.budget[bd]++; E->st.budget[wd]++;
        }
    }
}

/* ---- the random prober ---- */
static uint64_t kn_rng_next(uint64_t *s) {     /* splitmix64 */
    uint64_t z = (*s += 0x9E3779B97F4A7C15ULL);
    z = (z ^ (z >> 30)) * 0xBF58476D1CE4E5B9ULL;
    z = (z ^ (z >> 27)) * 0x94D049BB133111EBULL;
    return z ^ (z >> 31);
}

typedef struct {
    /* in */
    const KnState *init;
    uint64_t seed, nprobes;
    int c67;
    /* out */
    long double sx, sx2;          /* canonical leaf weight (0 for non-hits)   */
    long double sy, sy2;          /* all-leaves weight                        */
    long double sn, sn2;          /* Sum W over visited states (tree nodes)   */
    uint64_t leaves, hits, identfail;
    _Atomic uint64_t done;        /* progress, updated per chunk (racy reads
                                   * by the poller are display-only)          */
    pthread_t tid;
} KnWorker;

static atomic_int g6v_kn_fail; static void *kn_worker(void *arg) {
    KnWorker *w = (KnWorker *)arg;
    KnState *S = malloc(sizeof *S);            /* keep large state off-stack */
    struct { uint8_t p, o; } *ch = malloc(62 * sizeof *ch);
    if (!S || !w->init || !ch) { free(S); free(ch); atomic_store(&g6v_kn_fail, 1); atomic_store_explicit(&w->done, w->nprobes, memory_order_relaxed); return NULL; }   /* G6 F04-009#12: the poller waited forever for probes this worker never ran */
    uint64_t rng = w->seed;
    uint64_t since = 0;
    for (uint64_t n = 0; n < w->nprobes; n++) {
        *S = *w->init;
        int last = S->last0;
        uint32_t used = S->used0;
        long double W = 1.0L, nodesum = 1.0L;
        int step = S->step0;
        for (; step < 32; step++) {
            int nch = 0;
            int plo = 1, phi = 32;
            int pinned = w->c67 && step >= KN_PIN_LO && step < KN_PIN_LO + 4;
            if (pinned) { plo = step; phi = step + 1; }
            for (int p = plo; p < phi; p++) {
                if (used & (1u << p)) continue;
                if (w->c67 && !pinned && p >= KN_PIN_LO && p < KN_PIN_LO + 4)
                    continue;                  /* reserved for its pinned slot */
                int wd = KN_WD[p];
                for (int o = 0; o < 2; o++) {
                    int f = o ? PB[p] : PA[p];
                    int bd = hamming(last, f);
                    if (bd == 5 || bd == 0 || S->budget[bd] == 0) continue;
                    if (wd == bd ? S->budget[bd] < 2 : S->budget[wd] == 0) continue;
                    ch[nch].p = (uint8_t)p; ch[nch].o = (uint8_t)o; nch++;
                }
            }
            if (nch == 0) break;               /* dead end */
            int pick = (int)(kn_rng_next(&rng) % (uint64_t)nch);
            int p = ch[pick].p, o = ch[pick].o;
            int f = o ? PB[p] : PA[p], s = o ? PA[p] : PB[p];
            int bd = hamming(last, f);
            S->budget[bd]--; S->budget[KN_WD[p]]--;
            S->pos[f] = 2 * step; S->pos[s] = 2 * step + 1;
            S->slot_of[p] = step;
            used |= 1u << p;
            last = s;
            W *= (long double)nch;
            nodesum += W;
        }
        w->sn += nodesum; w->sn2 += nodesum * nodesum;
        if (step == 32) {                      /* complete leaf; weight is W,
                                                * captured before any further
                                                * multiplication              */
            w->leaves++;
            w->sy += W; w->sy2 += W * W;
            int c3 = kn_c3_direct(S->pos);
            if (c3 != kn_c3_slots(S->slot_of)) w->identfail++;
            if (c3 <= KN_C3MAX) { w->hits++; w->sx += W; w->sx2 += W * W; }
        }
        if (++since == (1u << 20)) {
            atomic_fetch_add_explicit(&w->done, since, memory_order_relaxed);
            since = 0;
        }
    }
    atomic_fetch_add_explicit(&w->done, since, memory_order_relaxed);
    free(ch);
    free(S);
    return NULL;
}

/* mean / 95% CI / z-vs-target helper */
typedef struct { long double mean, se, lo, hi; } KnCI;
static KnCI kn_ci(long double s, long double s2, long double n) {
    KnCI c;
    c.mean = s / n;
    long double var = s2 / n - c.mean * c.mean;
    if (var < 0) var = 0;
    c.se = sqrtl(var / n);
    c.lo = c.mean - 1.96L * c.se;
    c.hi = c.mean + 1.96L * c.se;
    return c;
}
static long double kn_dec_ld(const char *s) {  /* decimal string -> long double */
    long double v = 0;
    for (; *s; s++) if (*s >= '0' && *s <= '9') v = v * 10 + (*s - '0');
    return v;
}

/* ---- --knuth-anchors ---- */
static int kn_anchors_main(void) {
    if (!kn_init()) return 1;
    printf("======================================================================\n");
    printf("verify.c --knuth-anchors — clean-room Knuth prober validation (#194)\n");
    printf("predicates + tree convention from SPECIFICATION.md / C3Decomposition\n");
    printf(".lean / the published subtree-anchor convention; nothing from solve.c\n");
    printf("======================================================================\n");
    int fails = 0;
    KnState kws;
    if (!kn_prefix(&kws, 0)) { printf("*** FAIL: KW itself infeasible\n"); return 1; }
    int c3kw = kn_c3_direct(kws.pos), c3kw2 = kn_c3_slots(kws.slot_of);
    printf("KW: c3x64 direct=%d, 16+8*G=%d (spec: 776; Lean: G=95)  %s\n",
           c3kw, c3kw2, (c3kw == 776 && c3kw2 == 776) ? "ok" : "*** FAIL ***");
    if (c3kw != 776 || c3kw2 != 776) fails++;

    /* published exact anchors: SEARCH_SPACE_SIZE §Validation + §C1-C7, TR-5 §3 */
    static const struct { int nfree; uint64_t nodes, canon; } A[3] = {
        {5, 443ULL, 4ULL}, {7, 62256ULL, 2232ULL}, {9, 9422793ULL, 16504ULL}
    };
    KnExact *E = malloc(sizeof *E);
    if (!E) { printf("*** FAIL: out of memory\n"); return 1; }
    for (int i = 0; i < 3; i++) {
        memset(E, 0, sizeof *E);
        if (!kn_prefix(&E->st, A[i].nfree)) {
            printf("*** FAIL: %d-free prefix infeasible\n", A[i].nfree);
            fails++; continue;
        }
        kn_exact_rec(E, E->st.step0, E->st.last0, E->st.used0);
        int ok = E->nodes == A[i].nodes && E->canon == A[i].canon
                 && E->identfail == 0 && (A[i].nfree != 9 || E->canon67 == 8);
        printf("%d-free: nodes=%llu (want %llu)  leaves=%llu  canonical=%llu "
               "(want %llu)  canon+C6/C7=%llu%s  C3 spec-vs-Lean mismatches=%llu"
               "  %s\n",
               A[i].nfree,
               (unsigned long long)E->nodes, (unsigned long long)A[i].nodes,
               (unsigned long long)E->leaves,
               (unsigned long long)E->canon, (unsigned long long)A[i].canon,
               (unsigned long long)E->canon67, A[i].nfree == 9 ? " (want 8)" : "",
               (unsigned long long)E->identfail, ok ? "ok" : "*** FAIL ***");
        if (!ok) fails++;
    }

    /* machinery: fixed-seed probe on the 9-free prefix vs the exact counts
     * (exercises the W-weighting + RNG path the exhaustive DFS never runs).
     * 4-sigma gate on the probe's own Wald CI; deterministic at this seed. */
    KnState ps;
    uint64_t exact_nodes = E->nodes, exact_leaves = E->leaves, exact_canon = E->canon;
    free(E);
    if (!kn_prefix(&ps, 9)) { printf("*** FAIL: probe prefix\n"); return 1; }
    KnWorker *w = calloc(1, sizeof *w);
    if (!w) { printf("*** FAIL: out of memory\n"); return 1; }
    w->init = &ps; w->seed = KN_SEED_DEFAULT; w->nprobes = 2000000; w->c67 = 0;
    kn_worker(w);
    long double n = (long double)w->nprobes;
    KnCI cn = kn_ci(w->sn, w->sn2, n), cl = kn_ci(w->sy, w->sy2, n),
         cc = kn_ci(w->sx, w->sx2, n);
    struct { const char *nm; KnCI *c; uint64_t want; } P[3] = {
        {"nodes", &cn, exact_nodes}, {"leaves", &cl, exact_leaves},
        {"canonical", &cc, exact_canon}
    };
    printf("probe machinery (9-free, %llu probes, seed %llu):\n",
           (unsigned long long)w->nprobes, (unsigned long long)w->seed);
    for (int i = 0; i < 3; i++) {
        long double z = P[i].c->se > 0
            ? fabsl(P[i].c->mean - (long double)P[i].want) / P[i].c->se : 999.0L;
        int ok = z <= 4.0L;
        printf("  %-9s est=%.1Lf  exact=%llu  z=%.2Lf  %s\n", P[i].nm,
               P[i].c->mean, (unsigned long long)P[i].want, z,
               ok ? "ok" : "*** FAIL (>4 sigma) ***");
        if (!ok) fails++;
    }
    if (w->identfail) { printf("  *** FAIL: %llu C3 identity mismatches in probe\n",
                               (unsigned long long)w->identfail); fails++; }
    free(w);
    printf("======================================================================\n");
    printf("RESULT: %s\n", fails ? "*** ANCHOR VALIDATION FAILED — do not run the "
                                   "prober; report, do not tune ***"
                                 : "all anchors + machinery checks PASS");
    printf("======================================================================\n");
    return fails ? 1 : 0;
}

/* ---- --knuth-probe ---- */
static int kn_probe_main(int argc, char **argv) {
    uint64_t nprobes = 0, seed = KN_SEED_DEFAULT;
    int nthreads = 1, c67 = 1, nfree = 31;
    if (argc < 3) {
        fprintf(stderr, "usage: %s --knuth-probe N [--knuth-seed S] [--knuth-threads T]"
                        " [--knuth-no-c67] [--knuth-free F]\n", argv[0]);
        return 2;
    }
    { char *q1344e; nprobes = strtoull(argv[2], &q1344e, 0); if (argv[2][0] == 0 || argv[2][0] == '-' || *q1344e != 0) { fprintf(stderr, "ERROR: --knuth-probe: N must be a whole number, got '%s'\n", argv[2]); return 2; } }   /* Q-1344 (Fable verify review 2, P2-5) */
    for (int i = 3; i < argc; i++) {
        if (strcmp(argv[i], "--knuth-seed") == 0 && i + 1 < argc)
            { char *q1344e; const char *q1344s = argv[++i]; seed = strtoull(q1344s, &q1344e, 0); if (q1344s[0] == 0 || q1344s[0] == '-' || *q1344e != 0) { fprintf(stderr, "ERROR: --knuth-probe: --knuth-seed must be a whole number, got '%s'\n", q1344s); return 2; } }
        else if (strcmp(argv[i], "--knuth-threads") == 0 && i + 1 < argc)
            nthreads = atoi(argv[++i]);
        else if (strcmp(argv[i], "--knuth-no-c67") == 0) c67 = 0;
        else if (strcmp(argv[i], "--knuth-free") == 0 && i + 1 < argc)
            nfree = atoi(argv[++i]);
        else { fprintf(stderr, "unknown option %s\n", argv[i]); return 2; }
    }
    if (nprobes == 0 || nthreads < 1 || nthreads > 256 || nfree < 1 || nfree > 31) {
        fprintf(stderr, "bad arguments (N>=1, 1<=T<=256, 1<=F<=31)\n");
        return 2;
    }
    if (!kn_init()) return 1;
    KnState init;
    if (!kn_prefix(&init, nfree)) { printf("*** FAIL: prefix infeasible\n"); return 1; }

    printf("[knuth] clean-room prober: probes=%llu seed=%llu (0x%llx) threads=%d "
           "c67=%d free=%d\n",
           (unsigned long long)nprobes, (unsigned long long)seed,
           (unsigned long long)seed, nthreads, c67, nfree);
    printf("[knuth] target: %s\n",
           c67 ? (nfree == 31 ? "|C1nC2nC3nC4nC5nC6nC7| (published estimate 5.21e31)"
                              : "pinned KW-prefix subtree (validation)")
               : (nfree == 31 ? "|C1..C5| (published estimate 1.3287e38)"
                              : "KW-prefix subtree (validation)"));

    KnWorker *w = calloc((size_t)nthreads, sizeof *w);
    if (!w) { printf("*** FAIL: out of memory\n"); return 1; }
    struct timespec t0, t1;
    clock_gettime(CLOCK_MONOTONIC, &t0);
    uint64_t per = nprobes / (uint64_t)nthreads;
    for (int t = 0; t < nthreads; t++) {
        w[t].init = &init;
        /* disjoint splitmix64 segments: thread t starts 2^40 draws into the
         * stream past thread t-1 (each probe draws <= 31 values)            */
        w[t].seed = seed + ((uint64_t)t << 40) * 0x9E3779B97F4A7C15ULL;
        w[t].nprobes = t == nthreads - 1 ? nprobes - per * (uint64_t)(nthreads - 1) : per;
        w[t].c67 = c67;
        if (pthread_create(&w[t].tid, NULL, kn_worker, &w[t]) != 0) {
            printf("*** FAIL: pthread_create\n"); free(w); return 1;
        }
    }
    /* progress poll (display-only; counters are relaxed atomics) */
    double last_print = 0;
    for (;;) {
        uint64_t done = 0;
        for (int t = 0; t < nthreads; t++)
            done += atomic_load_explicit(&w[t].done, memory_order_relaxed);
        if (done >= nprobes) break;
        struct timespec ts = {5, 0};
        nanosleep(&ts, NULL);
        clock_gettime(CLOCK_MONOTONIC, &t1);
        double el = (double)(t1.tv_sec - t0.tv_sec) + 1e-9 * (double)(t1.tv_nsec - t0.tv_nsec);
        if (el - last_print >= 30 && done > 0) {
            last_print = el;
            printf("[knuth] progress %llu/%llu probes (%.1f%%), %.0f/s, ETA %.0f s\n",
                   (unsigned long long)done, (unsigned long long)nprobes,
                   100.0 * (double)done / (double)nprobes, (double)done / el,
                   ((double)nprobes - (double)done) * el / (double)done);
            fflush(stdout);
        }
    }
    for (int t = 0; t < nthreads; t++) { pthread_join(w[t].tid, NULL); } if (atomic_load(&g6v_kn_fail)) { printf("*** FAIL: a Knuth worker could not allocate its state, so its probes did not run; no estimate is issued\nKNUTH_PROBE=FAILED\n"); return 1; }
    clock_gettime(CLOCK_MONOTONIC, &t1);
    double wall = (double)(t1.tv_sec - t0.tv_sec) + 1e-9 * (double)(t1.tv_nsec - t0.tv_nsec);

    long double sx = 0, sx2 = 0, sy = 0, sy2 = 0, sn = 0, sn2 = 0;
    uint64_t leaves = 0, hits = 0, identfail = 0;
    for (int t = 0; t < nthreads; t++) {
        sx += w[t].sx; sx2 += w[t].sx2; sy += w[t].sy; sy2 += w[t].sy2;
        sn += w[t].sn; sn2 += w[t].sn2;
        leaves += w[t].leaves; hits += w[t].hits; identfail += w[t].identfail;
    }
    free(w);
    long double n = (long double)nprobes;
    KnCI cx = kn_ci(sx, sx2, n), cy = kn_ci(sy, sy2, n), cn = kn_ci(sn, sn2, n);

    printf("[knuth] probes=%llu wall=%.1fs rate=%.0f/s (%.0f/s/thread)\n",
           (unsigned long long)nprobes, wall, (double)nprobes / wall,
           (double)nprobes / wall / nthreads);
    printf("[knuth] complete leaves reached: %llu; canonical (C3-passing): %llu; "
           "C3 spec-vs-Lean mismatches: %llu%s\n",
           (unsigned long long)leaves, (unsigned long long)hits,
           (unsigned long long)identfail,
           identfail ? "  *** IDENTITY FAILURE — INVESTIGATE ***" : "");
    printf("[knuth] RESULT canonical%s: est=%.6Le  CI95=[%.6Le, %.6Le]  "
           "relerr=%.2Lf%%  (seed %llu)\n",
           c67 ? " (C1..C7)" : " (C1..C5)", cx.mean, cx.lo, cx.hi,
           cx.mean > 0 ? 100.0L * cx.se / cx.mean : -1.0L,
           (unsigned long long)seed);
    printf("[knuth] RESULT no-C3 leaves%s: est=%.6Le  CI95=[%.6Le, %.6Le]  "
           "relerr=%.2Lf%%\n",
           c67 ? " (C1,C2,C4,C5 + pins)" : " (C1,C2,C4,C5)", cy.mean, cy.lo, cy.hi,
           cy.mean > 0 ? 100.0L * cy.se / cy.mean : -1.0L);
    printf("[knuth] RESULT tree nodes: est=%.6Le  relerr=%.2Lf%%  (NOTE: %s)\n",
           cn.mean, cn.mean > 0 ? 100.0L * cn.se / cn.mean : -1.0L,
           c67 ? "pin-exclusion tree — NOT comparable to solve.c's pinned node count"
               : "comparable to the published 2.0875e40");
    if (nfree == 31) {
        /* free calibration: the no-C3 leaf estimand has an EXACT published
         * value (this file's own Routes B/D constants) in both modes        */
        const char *exact_s = c67 ? LC_PUBLISHED_COUNT_C1C7NOC3 : LC_PUBLISHED_COUNT;
        long double exact = kn_dec_ld(exact_s);
        long double zden = cy.se > 0 ? (cy.mean - exact) / cy.se : 999.0L;
        printf("[knuth] no-C3 vs exact %s:\n        ratio=%.6Lf  z=%.2Lf  "
               "(C3-free walk calibration)\n", exact_s, cy.mean / exact, zden);
        if (cy.mean > 0)
            printf("[knuth] C3 conditional ratio (canonical / no-C3): %.6Lf  "
                   "(published-derived reference %s = %s)\n",
                   cx.mean / cy.mean,
                   c67 ? "5.21e31 / 5.16880e32" : "1.3287e38 / 1.09705e39",
                   c67 ? "0.1008" : "0.1211");   /* FV2V F04-009#16: unpinned (--knuth-no-c67) estimands are |C1..C5| / |C1nC2nC4nC5|, ratio 0.1211, not the c67 population's 0.1008 */
    }
    return identfail ? 1 : 0;
}

/* ============================================================================
 * --rev-partner : the C twin of `verify.py --recount-finite`'s rev/partner leg
 * (batch C3 landed the Python half; C4 adds the second instrument, 2026-09-02).
 *
 * WHY A TWIN AT ALL. This mode reads no artifact, so the artifact-path
 * two-instrument rule does not force it. What it does force is the standing
 * rule that a check derived in one language is not two instruments: the Python
 * leg's two routes both live inside verify.py, so a defect common to that
 * file's rev6/partner/canonical-pairs trio moves them together. This file
 * shares NO code and NO header with verify.py; rev6(), comp6() and partner()
 * here are separate implementations of SPECIFICATION.md C1, and the pairs are
 * re-derived from partner() rather than read out of the KW table.
 *
 * WHAT IT PINS. SYMMETRY_SEARCH.md once gave "rev maps every hexagram to its
 * partner" as the REASON reversal fixes every pair-sequence. That is false for
 * exactly the 8 palindromes, whose C1 partner is their complement. The
 * CONCLUSION survives, so both halves are gated separately here:
 *   REV_EQUALS_PARTNER_COUNT  the count, by two routes that share no call
 *   REV_FIXES_ALL_PAIRS       the surviving conclusion, derived SETWISE
 * A rewrite that keeps the count and drops the conclusion stays green on the
 * first token alone; that is why the second exists.
 *
 * ROUTE 2 NEVER CALLS partner(). It counts rev's fixed points and subtracts,
 * which is equivalent only because partner(h) != rev(h) exactly when
 * rev(h) == h. A defect in partner() moves route 1 and leaves route 2 alone.
 *
 * The two verdict tokens are byte-identical to the ones verify.py prints, and
 * tests.py TestRevPartnerTwoInstruments asserts them whole-line against BOTH
 * binaries at once. Instant; no allocation; reads nothing.
 * ========================================================================== */
static int vc_rev_partner_main(void) {
    int rc = 0;
    int eq = 0, diss[64], nd = 0;
    for (int h = 0; h < 64; h++) {
        if (rev6(h) == partner(h)) eq++;
        else if (nd < 64) diss[nd++] = h;
    }
    /* route 2 — partner() is deliberately not called in this loop */
    int fixed = 0;
    for (int h = 0; h < 64; h++) if (rev6(h) == h) fixed++;

    printf("======================================================================\n");
    printf("verify.c --rev-partner : rev(h) == partner(h) for 56 of 64, and rev\n");
    printf("still fixes all 32 C1 pairs setwise (second instrument for the leg\n");
    printf("verify.py --recount-finite carries; shares no code with it)\n");
    printf("======================================================================\n");

    if (eq != 64 - fixed) {
        printf("[*FAIL*] routes disagree: direct %d, 64 - rev-fixed %d\n", eq, 64 - fixed);
        rc = 1;
    } else {
        printf("[ MATCH] rev == partner count: direct and fixed-point routes agree (%d)\n", eq);
    }
    if (eq != 56) { printf("[*FAIL*] hexagrams where rev(h) == partner(h): %d, published 56\n", eq); rc = 1; }
    else            printf("[ MATCH] hexagrams where rev(h) == partner(h): 56\n");

    static const int PAL[8] = {0, 12, 18, 30, 33, 45, 51, 63};
    int pal_ok = (nd == 8);
    for (int i = 0; pal_ok && i < 8; i++) if (diss[i] != PAL[i]) pal_ok = 0;
    if (!pal_ok) {
        printf("[*FAIL*] the dissenters are not the 8 palindromes; got %d:", nd);
        for (int i = 0; i < nd && i < 16; i++) printf(" %d", diss[i]);
        printf("\n");
        rc = 1;
    } else {
        printf("[ MATCH] the 8 dissenters are exactly the palindromes\n");
    }
    int comp_ok = 1;
    for (int i = 0; i < nd; i++) if (partner(diss[i]) != comp6(diss[i])) comp_ok = 0;
    if (!comp_ok) { printf("[*FAIL*] a dissenter's C1 partner is not its complement\n"); rc = 1; }
    else            printf("[ MATCH] every dissenter's C1 partner is its complement\n");

    /* The surviving conclusion, derived SETWISE from partner()-built pairs —
     * not from the KW table, so a corrupted KW table cannot make it true. */
    int seen[64] = {0}, npairs = 0, fixes = 1;
    for (int h = 0; h < 64; h++) {
        if (seen[h]) continue;
        int q = partner(h);
        if (q < 0 || q > 63 || partner(q) != h) {
            printf("[*FAIL*] partner() is not an involution at %d\n", h);
            return 1;                     /* ERROR: emit no verdict token */
        }
        seen[h] = 1; seen[q] = 1; npairs++;
        int ra = rev6(h), rb = rev6(q);
        if (!((ra == h && rb == q) || (ra == q && rb == h))) fixes = 0;
    }
    if (npairs != 32) {
        printf("[*FAIL*] partner() yields %d pairs, not 32 — nothing was checked\n", npairs);
        return 1;                          /* ERROR: emit no verdict token */
    }
    /* Second route to the same conclusion: the pairs AS THE KW TABLE ORDERS
     * them. build_pairs() already refuses a table that violates C1. */
    if (!build_pairs()) { printf("[*FAIL*] KW table violates C1 — nothing was checked\n"); return 1; }
    int fixes_kw = 1;
    for (int i = 0; i < NPAIR; i++) {
        int ra = rev6(PA[i]), rb = rev6(PB[i]);
        if (!((ra == PA[i] && rb == PB[i]) || (ra == PB[i] && rb == PA[i]))) fixes_kw = 0;
    }
    if (fixes != fixes_kw) {
        printf("[*FAIL*] the partner-derived and KW-ordered pair sets disagree\n");
        rc = 1;
    } else {
        printf("[ MATCH] rev fixes all 32 C1 pairs setwise (%s), two pair sources agree\n",
               fixes ? "yes" : "NO");
    }
    if (!fixes) rc = 1;

    printf("REV_EQUALS_PARTNER_COUNT=%d\n", eq);
    printf("REV_FIXES_ALL_PAIRS=%s\n", fixes ? "yes" : "no");
    printf("rev-partner: %s\n", rc == 0 ? "ALL MATCH" : "*** MISMATCH — investigate ***");
    return rc;
}

/* ==========================================================================
 * BRUTE-FORCE PREFIX CHECKS  (--brute-masses RUN.OUT [K] [THREADS],
 *                             --brute-g TSV [KMIN] [FMAX] [THREADS])
 * KCV R2 and the brute half of KCV R1 (Fable review of the Codex KCV findings,
 * 2026-09-27; landed 2026-09-28).
 *
 * WHAT THEY ARE. Enumerations, one prefix at a time, with no state merging at
 * all: no layered DP, no memo table, no symmetry quotient, no orbit weight. A
 * valid prefix is counted by walking to it. This is a different algorithm class
 * from BOTH the engine's orbit-quotient layered DP and this file's own plain DP
 * (the default `./verify run.out` mode, which merges prefixes into
 * (mask, last, budget) states). What is shared with the rest of this file is
 * the instance, derived here from the published definitions: the KW table,
 * build_pairs() (the 32 KW pairs, partner-checked), C2 (d != 5), and the C5
 * budget, which is re-derived below from KW's 31 between-pair boundaries.
 * Nothing is read from solve.c or from any ladder file.
 *
 * --brute-masses RUN.OUT [K] [THREADS]. Counts every valid length-k prefix from
 *   the C4-pinned root (last = 0, Kun's exit) for k = 1..K and compares the
 *   count with the `mass=` of RUN.OUT's `[f1c5] layer k=` line. That mass is the
 *   `mass` column of reports/FULL31_EXACT_AGGREGATES.md §1 (its §3 records the
 *   public runs/20260716_f1c5_c1c2c4c5_d128westus3/run.out reproducing the
 *   column). K defaults to 6 and is at most 10 (M_10 ~ 5.4e16 fits 64 bits; the
 *   work grows ~40x per layer, so K = 7 is minutes on 16 cores and K = 8 hours).
 *   A layer in 1..K with no mass line FAILS; so does a zero census, and so
 *   does a log with no run session line or with one that is not the full-31
 *   problem (FULL-31 n=31, pairs 1..31, start_exit=0). Only layers 1..K are
 *   compared; the other layer records must still parse, each k once.
 *   Tokens: BRUTE_MASSES_COMPARED=, BRUTE_MASSES_MISMATCHED=,
 *   BRUTE_MASSES_RESULT=PASS|FAIL.
 *
 * --brute-g TSV [KMIN] [FMAX] [THREADS]. TSV is a `--kc-profile`-shaped trace
 *   along King Wen's own path (reports/evidence/tr12/banked_n31_20260922/
 *   q3_profile_exact.tsv): one row per step s = 1..31 carrying the ladder's
 *   f and g for KW's depth-s state, and `#alt` rows carrying g for every
 *   alternative child at step s. For every row with s >= KMIN (default 24,
 *   at least 18) the state is rebuilt from THIS file's KW table (pairs 1..s-1
 *   in KW orientation; the TSV's own main rows are checked to BE that path),
 *   the row's placement is applied and validated, and the completions are
 *   counted by exhaustive DFS. For every main row with s <= FMAX (default 8,
 *   at most 12) f is counted by enumerating every ordering and orientation of
 *   KW's first s pairs that is a valid prefix ending in the same exit with the
 *   same budget use. Values are per state, so they are compared as they stand:
 *   the ladders store per-representative values that are G-equivariant, so the
 *   canonical representative carries the value of this concrete state.
 *   Tokens: BRUTE_G_ROWS_CHECKED=, BRUTE_G_MISMATCHED=, BRUTE_F_ROWS_CHECKED=,
 *   BRUTE_F_MISMATCHED=, BRUTE_G_RESULT=PASS|FAIL. Zero g rows checked FAILS.
 *
 * WHAT A PASS DOES AND DOES NOT ESTABLISH. It pins the published prefix masses
 * M_1..M_K and the named individual ladder entries to a count made without the
 * engine. It says nothing about M_k for k > K, or about any entry not named in
 * the TSV: the KCV R1/R2 residuals shrink, they do not close.
 * ========================================================================== */

static int bf_b0[5];
static signed char bf_cls[64][64];            /* class index of l -> e, or -1 (C2 / d = 0) */

static int bf_init(void) {
    if (!build_pairs()) return 0;
    if (NPAIR != 32) { fprintf(stderr, "ERROR: brute: expected 32 KW pairs, derived %d\n", NPAIR); return 0; }
    for (int c = 0; c < 5; c++) bf_b0[c] = 0;
    for (int i = 0; i < 31; i++) {            /* the 31 between-pair boundaries of KW */
        int c = cls_ix(hamming(KW[2 * i + 1], KW[2 * i + 2]));
        if (c < 0) { fprintf(stderr, "ERROR: brute: KW boundary %d outside the C5 classes\n", i); return 0; }
        bf_b0[c]++;
    }
    for (int l = 0; l < 64; l++)
        for (int e = 0; e < 64; e++) {
            int d = hamming(l, e);
            bf_cls[l][e] = (signed char)((d == 5 || d == 0) ? -1 : cls_ix(d));
        }
    return 1;
}

/* Free pair q (0..30) is KW pair q+1; orientation o = 0 enters PA, exits PB. */
static inline int bf_ent(int q, int o) { return o ? PB[q + 1] : PA[q + 1]; }
static inline int bf_ext(int q, int o) { return o ? PA[q + 1] : PB[q + 1]; }

/* ---- --brute-masses ---- */
typedef struct { uint32_t mask; uint8_t last; uint8_t p[5]; } BfPre;
typedef struct {
    const BfPre *tasks; int ntask, depth0, K;
    int *next;                                 /* shared task counter */
    uint64_t cnt[33];                          /* per-thread prefix counts by depth */
} BfMassW;

static void bf_mass_dfs(int depth, uint32_t mask, int last, uint8_t *p, int K, uint64_t *cnt) {
    for (int q = 0; q < 31; q++) {
        if (mask & (1u << q)) continue;
        for (int o = 0; o < 2; o++) {
            int c = bf_cls[last][bf_ent(q, o)];
            if (c < 0 || p[c] >= bf_b0[c]) continue;
            cnt[depth + 1]++;
            if (depth + 1 < K) {
                p[c]++;
                bf_mass_dfs(depth + 1, mask | (1u << q), bf_ext(q, o), p, K, cnt);
                p[c]--;
            }
        }
    }
}

static void *bf_mass_worker(void *arg) {
    BfMassW *w = arg;
    for (;;) {
        int t = __atomic_fetch_add(w->next, 1, __ATOMIC_RELAXED);
        if (t >= w->ntask) break;
        BfPre s = w->tasks[t];
        bf_mass_dfs(w->depth0, s.mask, s.last, s.p, w->K, w->cnt);
    }
    return NULL;
}

/* Serial expansion to depth `upto`, counting every prefix on the way and
 * collecting the depth-`upto` prefixes as the parallel tasks. */
static void bf_mass_seed(int depth, uint32_t mask, int last, uint8_t *p, int upto,
                         uint64_t *cnt, BfPre *out, int *nout) {
    if (depth == upto) {
        BfPre s; s.mask = mask; s.last = (uint8_t)last; memcpy(s.p, p, 5);
        out[(*nout)++] = s; return;
    }
    for (int q = 0; q < 31; q++) {
        if (mask & (1u << q)) continue;
        for (int o = 0; o < 2; o++) {
            int c = bf_cls[last][bf_ent(q, o)];
            if (c < 0 || p[c] >= bf_b0[c]) continue;
            cnt[depth + 1]++;
            p[c]++;
            bf_mass_seed(depth + 1, mask | (1u << q), bf_ext(q, o), p, upto, cnt, out, nout);
            p[c]--;
        }
    }
}

static int bf_threads_arg(const char *s, const char *mode) {
    char *end; long v = strtol(s, &end, 10);
    if (*s == 0 || *end != 0 || v < 1 || v > 1024) {
        fprintf(stderr, "ERROR: %s: THREADS must be an integer in 1..1024, got '%s'\n", mode, s);
        return -1;
    }
    return (int)v;
}
static int bf_default_threads(void) {
    long n = sysconf(_SC_NPROCESSORS_ONLN);
    return n < 1 ? 1 : (n > 1024 ? 1024 : (int)n);
}

/* 2026-10-03 (Codex PKG-V3 finding 7): which problem does RUN.OUT describe? The layer records say
 * "/31:", but a file holding only correct full-31 layer lines under a "[f1c5] run: SUBSET n=13"
 * session line was accepted as a full-31 log. Every "[f1c5] run:" session line must now name the
 * full problem exactly: FULL-31, n=31, all 31 pairs in order, starting exit 0, and there must be
 * at least one. Returns the number of such lines, or -1 (reason on stderr). */
static int bf_log_sessions(const char *path) {
    static const char want[] = "[f1c5] run: FULL-31 n=31 pairs "
        "[1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31] start_exit=0 ";
    FILE *f = fopen(path, "r");
    if (!f) return -1;
    char line[8192]; int n = 0, lineno = 0, bad = 0;
    while (fgets(line, sizeof line, f)) {
        lineno++;
        if (strncmp(line, "[f1c5] run:", 11) != 0) continue;
        if (strncmp(line, want, sizeof want - 1) != 0) {
            fprintf(stderr, "ERROR: %s line %d: a run session that is not the full-31 problem "
                    "(FULL-31 n=31, pairs 1..31, start_exit=0)\n", path, lineno);
            bad = 1; break;
        }
        n++;
    }
    fclose(f);
    if (bad) return -1;
    if (n == 0) fprintf(stderr, "ERROR: %s has no '[f1c5] run: FULL-31 n=31' session line\n", path);
    return n;
}

static int bf_masses_main(int argc, char **argv) {
    if (argc < 3 || argc > 5) {
        fprintf(stderr, "BRUTE_MASSES_ARGS=REFUSED\n");
        fprintf(stderr, "ERROR: usage: %s --brute-masses RUN.OUT [K] [THREADS]  (K in 1..10, default 6)%s%s\n",
                argv[0], argc > 5 ? "; first refused argument: " : "", argc > 5 ? argv[5] : "");
        return 2;
    }
    int K = 6;
    if (argc > 3) {
        char *end; long v = strtol(argv[3], &end, 10);
        if (*argv[3] == 0 || *end != 0 || v < 1 || v > 10) {
            fprintf(stderr, "BRUTE_MASSES_ARGS=REFUSED\n");
            fprintf(stderr, "ERROR: --brute-masses: K must be an integer in 1..10, got '%s'\n", argv[3]);
            return 2;
        }
        K = (int)v;
    }
    int T = bf_default_threads();
    if (argc > 4 && (T = bf_threads_arg(argv[4], "--brute-masses")) < 0) {
        fprintf(stderr, "BRUTE_MASSES_ARGS=REFUSED\n"); return 2;
    }
    if (!bf_init()) return 1;
    char masses[32][48];
    int nm = parse_masses(argv[2], masses);
    if (nm < 0) { fprintf(stderr, "ERROR: --brute-masses: cannot use %s\n", argv[2]);
                  printf("BRUTE_MASSES_RESULT=FAIL\n"); return 1; }

    printf("verify.c --brute-masses — valid k-prefixes counted one by one (no DP, no quotient)\n");
    printf("B0 from KW boundary multiset (d1,d2,d3,d4,d6) = (%d,%d,%d,%d,%d); root last = 0 (Kun)\n",
           bf_b0[0], bf_b0[1], bf_b0[2], bf_b0[3], bf_b0[4]);
    time_t t0 = time(NULL);
    uint64_t cnt[33]; memset(cnt, 0, sizeof cnt);
    int depth0 = K >= 3 ? 2 : K;              /* tasks = the depth-2 prefixes */
    BfPre *tasks = malloc(sizeof(BfPre) * 4096);
    if (!tasks) { fprintf(stderr, "ERROR: --brute-masses: out of memory\n"); return 1; }
    int ntask = 0; uint8_t p0[5] = {0, 0, 0, 0, 0};
    bf_mass_seed(0, 0u, 0, p0, depth0, cnt, tasks, &ntask);
    if (K > depth0) {
        if (T > ntask) T = ntask;
        BfMassW *W = calloc((size_t)T, sizeof *W);
        pthread_t *th = calloc((size_t)T, sizeof *th);
        int next = 0;
        if (!W || !th) { fprintf(stderr, "ERROR: --brute-masses: out of memory\n"); return 1; }
        for (int i = 0; i < T; i++) {
            W[i].tasks = tasks; W[i].ntask = ntask; W[i].depth0 = depth0; W[i].K = K; W[i].next = &next;
            if (pthread_create(&th[i], NULL, bf_mass_worker, &W[i]) != 0) {
                fprintf(stderr, "ERROR: --brute-masses: pthread_create failed\n"); return 1;
            }
        }
        for (int i = 0; i < T; i++) {
            pthread_join(th[i], NULL);
            for (int k = 0; k <= 32; k++) cnt[k] += W[i].cnt[k];
        }
        free(W); free(th);
    }
    free(tasks);
    int compared = 0, bad = 0, absent = 0;
    printf("  k | brute-force count      | run log mass           | match\n");
    for (int k = 1; k <= K; k++) {
        char got[32]; snprintf(got, sizeof got, "%llu", (unsigned long long)cnt[k]);
        int have = masses[k][0] != 0, ok = have && strcmp(got, masses[k]) == 0;
        if (have) { compared++; if (!ok) bad++; } else absent++;
        printf(" %2d | %-22s | %-22s | %s\n", k, got, have ? masses[k] : "(absent)",
               !have ? "ABSENT" : (ok ? "ok" : "*MISMATCH*"));
    }
    printf("threads=%d tasks=%d wall=%lds\n", T, ntask, (long)(time(NULL) - t0));
    int nsess = bf_log_sessions(argv[2]);
    int fail = bad > 0 || absent > 0 || compared == 0 || nsess <= 0;
    if (nsess <= 0) printf("*** FAIL: %s is not a log of the full-31 problem (see the message above)\n", argv[2]);
    else printf("run sessions in the log: %d, every one the full-31 problem\n", nsess);
    if (absent) printf("*** FAIL: %d layer(s) in 1..%d have no mass line in %s\n", absent, K, argv[2]);
    if (compared == 0) printf("*** FAIL: zero comparisons\n");
    printf("BRUTE_MASSES_COMPARED=%d\n", compared);
    printf("BRUTE_MASSES_MISMATCHED=%d\n", bad);
    printf("BRUTE_MASSES_RESULT=%s\n", fail ? "FAIL" : "PASS");
    return fail ? 1 : 0;
}

/* ---- --brute-g ---- */
typedef struct {
    int step, pair, ent, ext, is_alt;
    char f[48], g[48];                         /* decimal as published */
    uint64_t gb, fb; int did_g, did_f;
} BfRow;

/* Completions of the remaining free pairs from (depth, mask, last, p). */
static uint64_t bf_complete(int depth, uint32_t mask, int last, uint8_t *p) {
    if (depth == 31) return 1;
    uint64_t s = 0;
    for (int q = 0; q < 31; q++) {
        if (mask & (1u << q)) continue;
        for (int o = 0; o < 2; o++) {
            int c = bf_cls[last][bf_ent(q, o)];
            if (c < 0 || p[c] >= bf_b0[c]) continue;
            if (depth + 1 == 31) { s++; continue; }
            p[c]++;
            s += bf_complete(depth + 1, mask | (1u << q), bf_ext(q, o), p);
            p[c]--;
        }
    }
    return s;
}

/* Orderings/orientations of exactly the pairs in `set` that are valid prefixes
 * from the root and end at exit X with budget use P. */
static uint64_t bf_forward(int depth, int target, uint32_t set, uint32_t mask, int last,
                           uint8_t *p, int X, const uint8_t *P) {
    if (depth == target) return (last == X && memcmp(p, P, 5) == 0) ? 1 : 0;
    uint64_t s = 0;
    for (int q = 0; q < 31; q++) {
        if (!(set & (1u << q)) || (mask & (1u << q))) continue;
        for (int o = 0; o < 2; o++) {
            int c = bf_cls[last][bf_ent(q, o)];
            if (c < 0 || p[c] >= bf_b0[c]) continue;
            p[c]++;
            s += bf_forward(depth + 1, target, set, mask | (1u << q), bf_ext(q, o), p, X, P);
            p[c]--;
        }
    }
    return s;
}

typedef struct { BfRow *rows; int nrow, kmin, fmax; int *next; } BfGW;

/* KW's own depth-s state: pairs 1..s in orientation 0, from root last 0. */
static void bf_kw_state(int s, uint32_t *mask, int *last, uint8_t *p) {
    *mask = 0; *last = 0; memset(p, 0, 5);
    for (int q = 0; q < s; q++) {
        p[bf_cls[*last][bf_ent(q, 0)]]++;
        *mask |= 1u << q; *last = bf_ext(q, 0);
    }
}

static void *bf_g_worker(void *arg) {
    BfGW *w = arg;
    for (;;) {
        int t = __atomic_fetch_add(w->next, 1, __ATOMIC_RELAXED);
        if (t >= w->nrow) break;
        BfRow *r = &w->rows[t];
        if (r->step >= w->kmin) {
            uint32_t mask; int last; uint8_t p[5];
            bf_kw_state(r->step - 1, &mask, &last, p);
            int q = r->pair - 1, o = (r->ent == PA[r->pair]) ? 0 : 1;
            int c = bf_cls[last][bf_ent(q, o)];
            p[c]++;
            r->gb = bf_complete(r->step, mask | (1u << q), bf_ext(q, o), p);
            r->did_g = 1;
        }
        if (!r->is_alt && r->step <= w->fmax) {
            uint32_t mask; int last; uint8_t P[5], p[5] = {0, 0, 0, 0, 0};
            bf_kw_state(r->step, &mask, &last, P);
            r->fb = bf_forward(0, r->step, mask, 0u, 0, p, last, P);
            r->did_f = 1;
        }
    }
    return NULL;
}

static const char *bf_kv(const char *line, const char *key) {   /* "\tkey=" field start */
    size_t n = strlen(key);
    for (const char *s = strchr(line, '\t'); s; s = strchr(s + 1, '\t'))
        if (strncmp(s + 1, key, n) == 0 && s[1 + n] == '=') return s + 2 + n;
    return NULL;
}
static int bf_dec(const char *s, char *out) {                    /* copy a decimal field */
    int j = 0;
    while (s && *s >= '0' && *s <= '9' && j < 46) out[j++] = *s++;
    out[j] = 0;
    return j > 0 && (!s || *s == 0 || *s == '\t' || *s == '\n' || *s == '\r');
}

static int bf_g_main(int argc, char **argv) {
    if (argc < 3 || argc > 6) {
        fprintf(stderr, "BRUTE_G_ARGS=REFUSED\n");
        fprintf(stderr, "ERROR: usage: %s --brute-g TSV [KMIN] [FMAX] [THREADS]  (KMIN 18..31, default 24; FMAX 0..12, default 8)%s%s\n",
                argv[0], argc > 6 ? "; first refused argument: " : "", argc > 6 ? argv[6] : "");
        return 2;
    }
    int kmin = 24, fmax = 8, T = bf_default_threads();
    for (int a = 3; a < argc && a < 5; a++) {
        char *end; long v = strtol(argv[a], &end, 10);
        int lo = a == 3 ? 18 : 0, hi = a == 3 ? 31 : 12;
        if (*argv[a] == 0 || *end != 0 || v < lo || v > hi) {
            fprintf(stderr, "BRUTE_G_ARGS=REFUSED\n");
            fprintf(stderr, "ERROR: --brute-g: %s must be an integer in %d..%d, got '%s'\n",
                    a == 3 ? "KMIN" : "FMAX", lo, hi, argv[a]);
            return 2;
        }
        if (a == 3) kmin = (int)v; else fmax = (int)v;
    }
    if (argc > 5 && (T = bf_threads_arg(argv[5], "--brute-g")) < 0) {
        fprintf(stderr, "BRUTE_G_ARGS=REFUSED\n"); return 2;
    }
    if (!bf_init()) return 1;
    FILE *fh = fopen(argv[2], "r");
    if (!fh) { fprintf(stderr, "ERROR: --brute-g: cannot open %s\n", argv[2]); return 1; }
    BfRow *rows = calloc(2048, sizeof *rows);
    if (!rows) { fclose(fh); fprintf(stderr, "ERROR: --brute-g: out of memory\n"); return 1; }
    int nrow = 0, seen_main[32] = {0}, bad_input = 0;
    char line[16384];
    while (fgets(line, sizeof line, fh)) {
        BfRow r; memset(&r, 0, sizeof r);
        if (strncmp(line, "#alt\t", 5) == 0) {
            const char *s = bf_kv(line, "step"), *pr = bf_kv(line, "pair"),
                       *e = bf_kv(line, "entry"), *x = bf_kv(line, "exit"), *g = bf_kv(line, "g");
            if (!s || !pr || !e || !x || !bf_dec(g, r.g)) {
                fprintf(stderr, "ERROR: --brute-g: unparsable #alt row: %s", line); bad_input++; continue;
            }
            r.step = atoi(s); r.pair = atoi(pr); r.ent = atoi(e); r.ext = atoi(x); r.is_alt = 1;
        } else if (line[0] >= '0' && line[0] <= '9') {
            char *fld[9]; int nf = 0; char *save = NULL;
            for (char *tok = strtok_r(line, "\t\n", &save); tok && nf < 9; tok = strtok_r(NULL, "\t\n", &save))
                fld[nf++] = tok;
            if (nf < 9 || !bf_dec(fld[7], r.f) || !bf_dec(fld[8], r.g)) {
                fprintf(stderr, "ERROR: --brute-g: unparsable step row (%d fields)\n", nf); bad_input++; continue;
            }
            r.step = atoi(fld[0]); r.pair = atoi(fld[1]); r.ent = atoi(fld[2]); r.ext = atoi(fld[3]);
            if (r.step < 1 || r.step > 31 || r.pair != r.step || r.ent != PA[r.step] || r.ext != PB[r.step]
                || atoi(fld[4]) != 0) {
                fprintf(stderr, "ERROR: --brute-g: step row %d is not King Wen's pair %d in KW orientation "
                                "(pair=%d entry=%d exit=%d; KW has %d->%d)\n",
                        r.step, r.step, r.pair, r.ent, r.ext,
                        (r.step >= 1 && r.step <= 31) ? PA[r.step] : -1,
                        (r.step >= 1 && r.step <= 31) ? PB[r.step] : -1);
                bad_input++; continue;
            }
            if (seen_main[r.step]++) {
                fprintf(stderr, "ERROR: --brute-g: step row %d appears twice\n", r.step); bad_input++; continue;
            }
        } else continue;
        if (r.step < 1 || r.step > 31 || r.pair < 1 || r.pair > 31) {
            fprintf(stderr, "ERROR: --brute-g: row step=%d pair=%d out of range\n", r.step, r.pair); bad_input++; continue;
        }
        /* the placement must be a valid child of KW's depth-(step-1) state */
        uint32_t mask; int last; uint8_t p[5];
        bf_kw_state(r.step - 1, &mask, &last, p);
        int q = r.pair - 1;
        int orient = (r.ent == PA[r.pair] && r.ext == PB[r.pair]) ? 0
                   : (r.ent == PB[r.pair] && r.ext == PA[r.pair]) ? 1 : -1;
        int c = orient < 0 ? -1 : bf_cls[last][r.ent];
        if (orient < 0 || (mask & (1u << q)) || c < 0 || p[c] >= bf_b0[c]) {
            fprintf(stderr, "ERROR: --brute-g: step %d row (pair %d, %d->%d) is not a valid child of "
                            "King Wen's depth-%d state\n", r.step, r.pair, r.ent, r.ext, r.step - 1);
            bad_input++; continue;
        }
        if (nrow >= 2048) { fprintf(stderr, "ERROR: --brute-g: more than 2048 rows\n"); bad_input++; break; }
        rows[nrow++] = r;
    }
    fclose(fh);
    int missing = 0, fmissing = 0;   /* Q-1344 (Fable verify review 2, P2-4): f rows 1..FMAX are required too */
    for (int s = kmin; s <= 31; s++) { if (!seen_main[s]) missing++; } for (int s = 1; s <= fmax; s++) { if (!seen_main[s]) fmissing++; }

    printf("verify.c --brute-g — ladder f/g entries along King Wen's path, counted by exhaustive DFS\n");
    printf("B0 = (%d,%d,%d,%d,%d); g rows: step >= %d; f rows: step <= %d\n",
           bf_b0[0], bf_b0[1], bf_b0[2], bf_b0[3], bf_b0[4], kmin, fmax);
    time_t t0 = time(NULL);
    if (T > nrow && nrow > 0) T = nrow;
    BfGW *W = calloc((size_t)T, sizeof *W);
    pthread_t *th = calloc((size_t)T, sizeof *th);
    int next = 0;
    if (!W || !th) { fprintf(stderr, "ERROR: --brute-g: out of memory\n"); return 1; }
    for (int i = 0; i < T; i++) {
        W[i].rows = rows; W[i].nrow = nrow; W[i].kmin = kmin; W[i].fmax = fmax; W[i].next = &next;
        if (pthread_create(&th[i], NULL, bf_g_worker, &W[i]) != 0) {
            fprintf(stderr, "ERROR: --brute-g: pthread_create failed\n"); return 1;
        }
    }
    for (int i = 0; i < T; i++) pthread_join(th[i], NULL);
    free(W); free(th);

    int gchk = 0, gbad = 0, fchk = 0, fbad = 0;
    for (int i = 0; i < nrow; i++) {
        BfRow *r = &rows[i];
        char b[32];
        if (r->did_f) {
            snprintf(b, sizeof b, "%llu", (unsigned long long)r->fb);
            int ok = strcmp(b, r->f) == 0; fchk++; if (!ok) fbad++;
            printf("f step=%2d pair=%2d %2d->%2d  ladder=%s  brute=%s  %s\n",
                   r->step, r->pair, r->ent, r->ext, r->f, b, ok ? "ok" : "*MISMATCH*");
        }
        if (r->did_g) {
            snprintf(b, sizeof b, "%llu", (unsigned long long)r->gb);
            int ok = strcmp(b, r->g) == 0; gchk++; if (!ok) gbad++;
            printf("g step=%2d %s pair=%2d %2d->%2d  ladder=%s  brute=%s  %s\n",
                   r->step, r->is_alt ? "alt " : "KW  ", r->pair, r->ent, r->ext, r->g, b,
                   ok ? "ok" : "*MISMATCH*");
        }
    }
    printf("threads=%d rows=%d wall=%lds\n", T, nrow, (long)(time(NULL) - t0));
    int fail = gbad || fbad || bad_input || missing || fmissing || gchk == 0;
    if (bad_input) printf("*** FAIL: %d input row(s) rejected (see ERROR lines)\n", bad_input);
    if (missing) { printf("*** FAIL: %d King Wen step row(s) in %d..31 absent from %s\n", missing, kmin, argv[2]); } if (fmissing) printf("*** FAIL: %d King Wen step row(s) in 1..%d (the f rows, FMAX=%d) absent from %s\n", fmissing, fmax, fmax, argv[2]);
    if (gchk == 0) printf("*** FAIL: zero g rows checked\n");
    printf("BRUTE_G_ROWS_CHECKED=%d\n", gchk);
    printf("BRUTE_G_MISMATCHED=%d\n", gbad);
    printf("BRUTE_F_ROWS_CHECKED=%d\n", fchk);
    printf("BRUTE_F_MISMATCHED=%d\n", fbad);
    printf("BRUTE_G_RESULT=%s\n", fail ? "FAIL" : "PASS");
    free(rows);
    return fail ? 1 : 0;
}

/* ==========================================================================
 * PINNED-WINDOW JOIN  (--c67-join FDIR GDIR ...)   [Q-908: a THIRD instrument]
 *
 *   ./verify --c67-join FDIR GDIR (--join-pin SLOT:PAIR ... | --join-c6c7)
 *            [--join-expect DECIMAL]
 *
 * WHAT IT COUNTS. The number of full C1∩C2∩C4∩C5 walks whose pair-slots
 * S..S+w-1 hold the given pairs, orientation free — exactly the semantics of
 * --ie-pin / --dp-pin (1 <= w <= 8 consecutive slots; the C6/C7 row is w = 4,
 * slots 24..27 := KW pairs #24..27, --join-c6c7). With --join-c6c7 as the only
 * pin set the default target is the published |C1∩C2∩C4∩C5∩C6∩C7|
 * (LC_PUBLISHED_COUNT_C1C7NOC3); any other pin set needs --join-expect.
 *
 * HOW. From the STORED LADDER BYTES, which the other two instruments never
 * read: the f layer just before the window and the g layer just after it.
 *
 *   SLOT/LAYER CONVENTION (the --ie-pin convention, read off ie_walk above:
 *   step k, 0-based, is the transition layer k -> k+1 and is pinned by
 *   pin_at[k] = the pair of 1-based SLOT k+1). So slot s is the placement
 *   that takes a layer-(s-1) prefix to layer s, f layer a = "a placements
 *   made", and a window S..S+w-1 joins f layer a = S-1 to g layer b = S+w-1.
 *   The C6/C7 window 24..27 is therefore f layer 23 -> g layer 27.
 *
 *   count = Σ over RAW f states s = (m, l, r) at layer a whose mask m
 *           contains none of the pinned pairs
 *           of f(s) · Σ over the 2^w orientation choices that pass every
 *           pinned step (C2: d != 5, d = 0 impossible; C5: the class digit
 *           of r below b0[c], then r += rad[c]) of g(m ∪ pins, l_w, r_w).
 *
 *   That is the prefix x window x suffix bijection: a full walk with the
 *   pinned slots is exactly a valid depth-a prefix, then the w forced
 *   placements, then a valid completion — the same bijection behind the
 *   f·g cut identity (GT_LADDER_FORMAT.md), with the w pinned steps
 *   walked explicitly between the two cut layers.
 *
 *   ORBIT EXPANSION (why raw states). The ladders store canonical masks
 *   only, with per-representative values. The pins break the 24-group
 *   (their pointwise stabiliser is trivial), so the sum cannot be taken on
 *   canonical states: every canonical f mask cm is expanded over its orbit.
 *   For each pair-perm q that preserves the run's pair set, with its
 *   witness hexagram bit-permutation h_q (PPG, re-verified elementwise by
 *   ie_verify_group: bijection, fixes 0/63/start, Hamming isometry, maps
 *   pair j onto pair PP[q][j]), (q·cm, h_q(l), r) is a raw state with
 *   f = f(cm, l, r) — f is invariant because h_q maps valid prefixes of
 *   the instance onto valid prefixes of the instance with the same
 *   boundary classes. Each DISTINCT image mask is used once (the first q
 *   reaching it); stabiliser elements permute the stored lasts of the same
 *   raw mask and so cannot double count. The g side goes the other way:
 *   the raw end state (M, l_w, r_w) is mapped to its canonical
 *   representative by the q minimising q·M (spec: canonical = numeric
 *   minimum of the orbit) and looked up in g layer b; a stored-key miss
 *   is g = 0 (zero states are not stored), a missing canonical MASK is a
 *   malformed layer and refused.
 *
 *   BUILT-IN GATE: the distinct orbit images of every listed canonical f
 *   mask must tile the popcount-a masks exactly — Σ images == C(n, a), and
 *   each mask's image count == its orbit size from lc_orbit_of. A lift or
 *   restriction defect that loses or repeats a raw mask fails here before
 *   any count is printed (C67_JOIN_ORBIT_TILING=PASS|FAIL).
 *
 * INDEPENDENCE. Written against F1C5_LAYER_FORMAT.md / GT_LADDER_FORMAT.md
 * and this file's own spec-derived machinery (gt_open/gt_next/
 * gt_span_checks/gt_mask_checks, derive_pair_perms, ie_verify_group,
 * lc_radix); no solve.c code, header, table or constant. The instrument is
 * a different class from both existing ones: --ie-pin (signed
 * inclusion-exclusion transfer walk, no mask, no ladder bytes) and
 * --dp-pin (layered exact-cover mask DP, no ladder bytes) each recompute
 * the whole space from the constraint definitions; this one computes
 * nothing from scratch outside the window — it consumes solve.c's stored f
 * and g values. Agreement therefore attests the STORED BYTES of the two cut
 * layers under a functional the per-layer identities do not constrain: the
 * f·g cut identity and the mass invariants are G-invariant linear
 * functionals, and this one is pinned, hence not G-invariant. Scope stated,
 * not implied: it tests the two layers it reads, not the ladder's other
 * layers, and it shares the KW table (the object of study) with every
 * instrument in this file.
 *
 * MEMORY / I-O. g layer b is held in RAM (keys + values + masks/offsets);
 * f layer a is STREAMED one mask span at a time (a span is at most 64·R
 * entries). Only those two layer files and the two manifests are opened.
 * A missing, short or malformed layer or manifest is REFUSED: rc 2 with
 * whole-line C67_JOIN=REFUSED and C67_JOIN_REFUSED=<reason>. A computed
 * count prints C67_JOIN_COUNT=<decimal>; with a target it also prints
 * C67_JOIN=PASS (rc 0) or C67_JOIN=FAIL (rc 1); without one
 * C67_JOIN_COMPARED=0 (rc 0). Pinning one pair at two slots yields 0 by
 * definition (no permutation walk repeats a pair), printed as such after
 * both layers' headers and masks are validated.
 * ========================================================================== */

#define CJ_MAXW 8

static int cj_refuse(const char *why) {
    printf("C67_JOIN=REFUSED\nC67_JOIN_REFUSED=%s\n", why);
    return 2;
}

/* 1 iff s is a non-empty string of decimal digits. */
static int cj_is_decimal(const char *s) {
    if (!s || !*s) return 0;
    for (; *s; s++) if (*s < '0' || *s > '9') return 0;
    return 1;
}

static int cj_join_main(int argc, char **argv) {
    if (argc < 4) {
        fprintf(stderr, "usage: %s --c67-join FDIR GDIR (--join-pin SLOT:PAIR ... | --join-c6c7) "
                        "[--join-expect DECIMAL]\n", argv[0]);
        return cj_refuse("usage");
    }
    const char *fdir = argv[2], *gdir = argv[3], *expect = NULL;
    int pslot[CJ_MAXW], ppair[CJ_MAXW], np = 0, c6c7 = 0, nexp = 0, nc67 = 0;
    for (int i = 4; i < argc; i++) {
        if (!strcmp(argv[i], "--join-pin") && i + 1 < argc) {
            int s, p; char tail;
            if (np >= CJ_MAXW || sscanf(argv[++i], "%d:%d%c", &s, &p, &tail) != 2) {
                fprintf(stderr, "ERROR: --join-pin wants SLOT:PAIR (at most %d pins), got '%s'\n",
                        CJ_MAXW, argv[i]);
                return cj_refuse("bad_pin_argument");
            }
            pslot[np] = s; ppair[np] = p; np++;
        }
        else if (!strcmp(argv[i], "--join-c6c7")) { c6c7 = 1; nc67++; }
        else if (!strcmp(argv[i], "--join-expect") && i + 1 < argc) { expect = argv[++i]; nexp++; }
        else {
            fprintf(stderr, "ERROR: --c67-join: unknown or incomplete option '%s'\n", argv[i]);
            return cj_refuse("unknown_option");
        }
    }
    if (nexp > 1 || nc67 > 1) return cj_refuse("repeated_option");
    if (expect && !cj_is_decimal(expect)) return cj_refuse("expect_not_decimal");

    printf("======================================================================\n");
    printf("verify.c --c67-join : pinned-window join of the stored f and g ladders\n");
    printf("(third instrument for the slot-pinned count; reads the two cut layers\n");
    printf(" only; written against F1C5_LAYER_FORMAT.md + GT_LADDER_FORMAT.md;\n");
    printf(" shares no code with solve.c)\n");
    printf("======================================================================\n");
    if (!build_pairs()) return cj_refuse("pair_table");
    if (!derive_pair_perms()) return cj_refuse("pair_perms");

    uint32_t n, se, pl[64]; uint64_t plh; int npl, b0v[5], glk;
    if (lc_gt_manifests(fdir, gdir, "g", &n, &se, &plh, pl, &npl, b0v, &glk))
        return cj_refuse("manifest");
    int flk;                                    /* f: highest built layer (forward manifest) */
    {   uint32_t n2, se2, pl2[64]; uint64_t ph2; int npl2, b02[5];
        if (lc_manifest_pfx(fdir, "f1c5", &n2, &se2, &ph2, pl2, &npl2, b02, &flk))
            return cj_refuse("f_manifest");
    }
    int bsum = 0;
    for (int c = 0; c < 5; c++) { if (b0v[c] < 0) return cj_refuse("manifest_b0"); bsum += b0v[c]; }
    if (bsum != (int)n) {
        printf("*** FAIL: manifest b0 sums to %d, not n=%u\n", bsum, n);
        return cj_refuse("manifest_b0");
    }

    if (c6c7) {
        if (n != 31 || se != 0) {
            printf("*** FAIL: --join-c6c7 needs the full-31 ladder rooted at exit 0 (n=%u start_exit=%u)\n", n, se);
            return cj_refuse("c6c7_needs_full31");
        }
        /* SPECIFICATION.md C6/C7 hexagram constants, as --ie-pin-c6c7 cross-checks
         * them: C7 pins slots 24,25 to {29,46},{9,36}; C6 pins 26,27 to {11,52},{13,44}. */
        static const int spec67[4][2] = {{29,46},{9,36},{11,52},{13,44}};
        for (int s = 24; s <= 27; s++) {
            int a = PA[s], b = PB[s], sa = spec67[s - 24][0], sb = spec67[s - 24][1];
            if (!((a == sa && b == sb) || (a == sb && b == sa))) {
                printf("*** FAIL: KW pair #%d {%d,%d} != SPEC C6/C7 {%d,%d}\n", s, a, b, sa, sb);
                return cj_refuse("c6c7_spec_crosscheck");
            }
            if (np >= CJ_MAXW) return cj_refuse("too_many_pins");
            pslot[np] = s; ppair[np] = s; np++;
        }
    }
    if (np < 1) return cj_refuse("no_pins");
    for (int i = 1; i < np; i++) {              /* sort pins by slot (insertion) */
        int s = pslot[i], p = ppair[i], j = i;
        while (j > 0 && pslot[j - 1] > s) { pslot[j] = pslot[j - 1]; ppair[j] = ppair[j - 1]; j--; }
        pslot[j] = s; ppair[j] = p;
    }
    int S = pslot[0], w = np;
    for (int i = 0; i < np; i++)
        if (pslot[i] != S + i) {
            printf("*** FAIL: pinned slots must be %d consecutive distinct slots S..S+%d\n", w, w - 1);
            return cj_refuse("slots_not_consecutive");
        }
    if (S < 1 || S + w - 1 > (int)n) {
        printf("*** FAIL: window slots %d..%d outside 1..%u\n", S, S + w - 1, n);
        return cj_refuse("window_out_of_range");
    }
    int a = S - 1, b = S + w - 1;               /* f layer a  ->  g layer b */
    int inv[32]; for (int i = 0; i < 32; i++) inv[i] = -1;
    for (uint32_t i = 0; i < n; i++) {
        if (pl[i] < 1 || pl[i] > 31 || inv[pl[i]] >= 0) {
            printf("*** FAIL: manifest pl entry %u is out of 1..31 or repeated\n", pl[i]);
            return cj_refuse("manifest_pl");
        }
        inv[pl[i]] = (int)i;
    }
    uint32_t pinbits = 0; int dup = 0;
    char pinstr[512]; pinstr[0] = 0;   /* G6 F04-009#1 sibling */
    for (int i = 0; i < np; i++) {
        int p = ppair[i];
        if (p < 1 || p > 31 || inv[p] < 0) {
            printf("*** FAIL: pinned pair %d is not in this ladder's pair list\n", p);
            return cj_refuse("pin_pair_not_in_instance");
        }
        if (pinbits & (1u << inv[p])) dup = 1;
        pinbits |= 1u << inv[p];
        char t[16]; snprintf(t, sizeof t, "%s%d:%d", i ? "," : "", pslot[i], p);
        strncat(pinstr, t, sizeof pinstr - strlen(pinstr) - 1);
    }
    if (a > flk) {
        printf("*** FAIL: f manifest last_complete_k=%d < needed layer %d\n", flk, a);
        return cj_refuse("f_layer_not_built");
    }
    if (glk > b) {
        printf("*** FAIL: g manifest last_complete_k=%d > needed layer %d (g layers %d..%u present)\n",
               glk, b, glk, n);
        return cj_refuse("g_layer_not_built");
    }
    printf("instance : n=%u start_exit=%u b0=(%d,%d,%d,%d,%d)\n", n, se,
           b0v[0], b0v[1], b0v[2], b0v[3], b0v[4]);
    printf("C67_JOIN_PINS=%s\n", pinstr);
    printf("C67_JOIN_WINDOW=slots_%d..%d_f_layer_%d_g_layer_%d\n", S, S + w - 1, a, b);

    /* ---- the group: restricted (for canonicity / Burnside) and the lifts ---- */
    static uint8_t rp[24][32];
    int geff = lc_restrict_perms(pl, n, rp);
    if (geff < 1) { printf("*** FAIL: restricted pair-perms are not a group\n"); return cj_refuse("group"); }
    if (!ie_verify_group((int)se)) {
        printf("*** FAIL: elementwise group re-verification (bijection/fix-0-63/start/\n"
               "          Hamming isometry/pair mapping)\n");
        return cj_refuse("group_reverification");
    }
    static uint8_t rpq[24][32], hx[24][64];
    int npq = 0;
    for (int q = 0; q < NPP; q++) {             /* every pair-perm preserving the pair set */
        int ok = 1;
        for (uint32_t i = 0; i < n && ok; i++) {
            int im = inv[PP[q][pl[i]]];
            if (im < 0) ok = 0; else rpq[npq][i] = (uint8_t)im;
        }
        if (!ok) continue;
        for (int x = 0; x < 64; x++) {
            int r = 0;
            for (int t = 0; t < 6; t++) if ((x >> t) & 1) r |= 1 << PPG[q][t];
            hx[npq][x] = (uint8_t)r;
        }
        npq++;
    }
    {   int distinct = 0;                        /* must reproduce geff */
        for (int t = 0; t < npq; t++) {
            int seen = 0;
            for (int u = 0; u < t && !seen; u++) if (!memcmp(rpq[u], rpq[t], n)) seen = 1;
            if (!seen) distinct++;
        }
        if (distinct != geff) {
            printf("*** FAIL: %d preserving pair-perms restrict to %d distinct, lc_restrict_perms says %d\n",
                   npq, distinct, geff);
            return cj_refuse("group_restriction");
        }
    }
    printf("group    : %d pair-perms preserve the run's pair set (%d distinct restricted);\n"
           "           every witness bit-perm re-verified elementwise\n", npq, geff);

    uint32_t rad[5], R; lc_radix(b0v, rad, &R);
    uint64_t cap = 64ull * R;

    /* ---- g layer b into RAM ---- */
    const char *why = NULL;
    GtCur gc, fc; memset(&gc, 0, sizeof gc); memset(&fc, 0, sizeof fc);
    uint32_t *gmasks = NULL, *gkeys = NULL, *fkeys = NULL; uint64_t *goff = NULL;
    u192 *gvals = NULL, *fvals = NULL; uint8_t *gorb = NULL, *forb = NULL;
    u192 acc = {{0,0,0}};
    int ovf = 0, tiling_ok = 1;
    uint64_t n_fent = 0, n_img = 0, n_win = 0, n_paths = 0, n_hit = 0, n_miss = 0;

    if (gt_open(gdir, "g", "F1C5GLY", 'g', b, n, se, plh, b0v, &gc)) { why = "g_layer_open_or_header"; goto done; }
    gorb = malloc(gc.nm ? gc.nm : 1);
    if (!gorb) { why = "oom"; goto done; }
    if (gt_mask_checks(&gc, n, rp, geff, gorb)) { why = "g_layer_masks"; goto done; }
    if (gc.ne > (1ull << 32)) { why = "g_layer_too_large_for_ram"; goto done; }
    gmasks = malloc(gc.nm * 4 + 4);
    goff   = malloc((gc.nm + 1) * 8);
    gkeys  = malloc(gc.ne * 4 + 4);
    gvals  = malloc(gc.ne * sizeof(u192) + sizeof(u192));
    if (!gmasks || !goff || !gkeys || !gvals) { why = "oom"; goto done; }
    memcpy(gmasks, gc.masks, gc.nm * 4);
    memcpy(goff, gc.off, (gc.nm + 1) * 8);
    for (uint64_t i = 0; i < gc.nm; i++) {
        uint64_t cnt = gt_read_span(&gc, i, gkeys + goff[i], gvals + goff[i], cap);
        if (cnt == UINT64_MAX) { why = "g_layer_entries"; goto done; }
        uint64_t allow = 0;
        for (uint32_t bb = 0; bb < n; bb++)
            if ((gmasks[i] >> bb) & 1) allow |= (1ull << PA[pl[bb]]) | (1ull << PB[pl[bb]]);
        if (gt_span_checks('g', b, cnt, gkeys + goff[i], gvals + goff[i], b0v, rad, R, allow)) {
            why = "g_layer_entry_checks"; goto done; }
    }
    if (gc.e != gc.ne) { why = "g_layer_entries"; goto done; }
    if (b == (int)n) {   /* FV2V F04-009#4: the C67 join checked g spans structurally but never the SEED content; layer n must be the unit seed (each pair element once, rid=R-1, value 1) */
        uint32_t _seed[64]; uint32_t _nel = 0;
        for (uint32_t _q = 0; _q < n; _q++) { _seed[_nel++] = (uint32_t)PA[pl[_q]]; _seed[_nel++] = (uint32_t)PB[pl[_q]]; }
        for (uint32_t _i = 1; _i < _nel; _i++) { uint32_t _x = _seed[_i], _c = _i; while (_c && _seed[_c-1] > _x) { _seed[_c] = _seed[_c-1]; _c--; } _seed[_c] = _x; }
        if (gc.ne != _nel) { why = "g_seed_not_unit"; goto done; }
        for (uint32_t _j = 0; _j < _nel; _j++) { u192 _one = {{1,0,0}};
            if (gkeys[_j] != (((uint32_t)_seed[_j] << 16) | (R - 1)) || !u192_eq(gvals[_j], _one)) { why = "g_seed_not_unit"; goto done; } }
    }
    printf("g layer  : k=%d nm=%llu ne=%llu %s — in RAM, structural checks OK\n", b,
           (unsigned long long)gc.nm, (unsigned long long)gc.ne, gc.is_v2 ? "v2" : "v1");

    /* ---- f layer a, streamed span by span ---- */
    if (gt_open(fdir, "f1c5", "F1C5LAY", 'f', a, n, se, plh, b0v, &fc)) { why = "f_layer_open_or_header"; goto done; }
    forb = malloc(fc.nm ? fc.nm : 1);
    fkeys = malloc(cap * 4);
    fvals = malloc(cap * sizeof(u192));
    if (!forb || !fkeys || !fvals) { why = "oom"; goto done; }
    if (gt_mask_checks(&fc, n, rp, geff, forb)) { why = "f_layer_masks"; goto done; }
    printf("f layer  : k=%d nm=%llu ne=%llu %s — streaming\n", a,
           (unsigned long long)fc.nm, (unsigned long long)fc.ne, fc.is_v2 ? "v2" : "v1");
    if (dup) {
        printf("C67_JOIN_NOTE=duplicate_pin_count_is_zero_by_definition\n");
        goto done;
    }
    {
        uint64_t binom = 1;                     /* C(n, a): the raw masks to tile */
        for (int i = 1; i <= a; i++) binom = binom * (uint64_t)(n - (uint32_t)a + (uint32_t)i) / (uint64_t)i;
        time_t t0 = time(NULL), tlast = t0;
        for (uint64_t i = 0; i < fc.nm; i++) {
            uint32_t cm = fc.masks[i];
            uint64_t cnt = gt_read_span(&fc, i, fkeys, fvals, cap);
            if (cnt == UINT64_MAX) { why = "f_layer_entries"; goto done; }
            if (a == 0) { u192 _one = {{1,0,0}};   /* FV2V F04-009#4: a==0 f layer must be the single root entry (key=start_exit<<16, value 1); doubling every f layer-0 value passed all SPAN checks */
                if (fc.ne != 1 || cnt != 1 || fkeys[0] != (se << 16) || !u192_eq(fvals[0], _one)) { why = "f_layer_root_not_unit"; goto done; } }
            uint64_t allow = 0;
            if (a == 0) allow = 1ull << se;
            else for (uint32_t bb = 0; bb < n; bb++)
                if ((cm >> bb) & 1) allow |= (1ull << PA[pl[bb]]) | (1ull << PB[pl[bb]]);
            if (gt_span_checks('f', a, cnt, fkeys, fvals, b0v, rad, R, allow)) {
                why = "f_layer_entry_checks"; goto done; }
            n_fent += cnt;
            uint32_t seen[24]; int ns = 0;
            for (int t = 0; t < npq; t++) {
                uint32_t m1 = lc_mask_img(cm, rpq[t]);
                int again = 0;
                for (int u = 0; u < ns; u++) if (seen[u] == m1) { again = 1; break; }
                if (again) continue;
                seen[ns++] = m1;
                if (m1 & pinbits) continue;
                if (!cnt) continue;
                n_win++;
                uint32_t M = m1 | pinbits, best = UINT32_MAX; int bq = 0;
                for (int u = 0; u < npq; u++) {
                    uint32_t im = lc_mask_img(M, rpq[u]);
                    if (im < best) { best = im; bq = u; }
                }
                uint64_t lo = 0, hi = gc.nm;     /* binary search the canonical mask */
                while (lo < hi) { uint64_t mid = (lo + hi) / 2; if (gmasks[mid] < best) lo = mid + 1; else hi = mid; }
                if (lo >= gc.nm || gmasks[lo] != best) {
                    printf("  [g] k=%2d  *** FAIL: canonical mask 0x%08x absent from the g mask list\n", b, best);
                    why = "g_mask_missing"; goto done;
                }
                uint64_t glo = goff[lo], ghi = goff[lo + 1];
                for (uint64_t j = 0; j < cnt; j++) {
                    int l0 = hx[t][fkeys[j] >> 16];
                    uint32_t r0 = fkeys[j] & 0xffff;
                    for (uint32_t o = 0; o < (1u << w); o++) {
                        int last = l0, ok = 1; uint32_t rr = r0;
                        for (int s = 0; s < w; s++) {
                            int P = ppair[s], flip = (int)((o >> s) & 1);
                            int enter = flip ? PB[P] : PA[P], ex = flip ? PA[P] : PB[P];
                            int d = hamming(last, enter);
                            if (d == 5 || d == 0) { ok = 0; break; }
                            int c = cls_ix(d);
                            uint32_t dig = (rr / rad[c]) % (uint32_t)(b0v[c] + 1);
                            if (dig >= (uint32_t)b0v[c]) { ok = 0; break; }
                            rr += rad[c]; last = ex;
                        }
                        if (!ok) continue;
                        n_paths++;
                        uint32_t k2 = ((uint32_t)hx[bq][last] << 16) | rr;
                        uint64_t x = glo, y = ghi;
                        while (x < y) { uint64_t mid = (x + y) / 2; if (gkeys[mid] < k2) x = mid + 1; else y = mid; }
                        if (x < ghi && gkeys[x] == k2) {
                            u192 pr = u192_mul(fvals[j], gvals[x], &ovf);
                            if (u192_add(&acc, pr)) ovf = 1;
                            n_hit++;
                        } else n_miss++;
                    }
                }
            }
            if (ns != forb[i]) {
                printf("  [f] k=%2d  *** FAIL: mask 0x%08x has %d distinct images, orbit size %d\n",
                       a, cm, ns, forb[i]);
                tiling_ok = 0;
            }
            n_img += (uint64_t)ns;
            if (fc.nm > 65536 && (i & 0xffff) == 0 && time(NULL) - tlast >= 60) {
                tlast = time(NULL);
                fprintf(stderr, "[c67-join] %llu/%llu f masks, %llu entries, %lds\n",
                        (unsigned long long)i, (unsigned long long)fc.nm,
                        (unsigned long long)n_fent, (long)(tlast - t0));
            }
        }
        if (fc.e != fc.ne) { why = "f_layer_entries"; goto done; }
        if (n_img != binom) {
            printf("*** FAIL: orbit images of the f mask list = %llu raw masks, C(%u,%d) = %llu\n",
                   (unsigned long long)n_img, n, a, (unsigned long long)binom);
            tiling_ok = 0;
        }
        printf("C67_JOIN_ORBIT_TILING=%s\n", tiling_ok ? "PASS" : "FAIL");
        if (!tiling_ok) { why = "orbit_tiling"; goto done; }
        if (ovf) { printf("*** FAIL: 192-bit overflow in the join sum\n"); why = "overflow"; goto done; }
        printf("stats    : f entries %llu; raw masks %llu (= C(%u,%d)); window-disjoint raw masks %llu;\n"
               "           valid pinned paths %llu; g hits %llu; g misses (g = 0) %llu; wall %lds\n",
               (unsigned long long)n_fent, (unsigned long long)n_img, n, a,
               (unsigned long long)n_win, (unsigned long long)n_paths,
               (unsigned long long)n_hit, (unsigned long long)n_miss, (long)(time(NULL) - t0));
    }

done:
    gt_close(&gc); gt_close(&fc);
    free(gmasks); free(goff); free(gkeys); free(gvals); free(gorb);
    free(fkeys); free(fvals); free(forb);
    if (why) return cj_refuse(why);

    char dec[64]; u192_print(acc, dec);
    printf("C67_JOIN_COUNT=%s\n", dec);
    const char *target = expect;
    if (!target && c6c7 && np == 4) target = LC_PUBLISHED_COUNT_C1C7NOC3;
    if (!target) {
        printf("C67_JOIN_COMPARED=0\n");
        printf("======================================================================\n");
        return 0;
    }
    u192 _Ej; if (!u192_parse(target, &_Ej)) { printf("*** FAIL: --c67-join-expect is not an unsigned decimal: %s\nC67_JOIN_REFUSED=expect_not_decimal\n", target); return 1; }   /* FV2V F04-009#2 */
    int eq = u192_eq(acc, _Ej);
    printf("C67_JOIN_EXPECT=%s\n", target);
    printf("C67_JOIN_COMPARED=1\n");
    printf("C67_JOIN=%s\n", eq ? "PASS" : "FAIL");
    printf("======================================================================\n");
    return eq ? 0 : 1;
}

int main(int argc, char **argv) { int q1344_maxk(const char *s), q1344_maxlayer(const char *s);   /* Q-1344 (Fable verify review 1, P2-1): strict max_k / max_layer */
    if (argc >= 2 && strcmp(argv[1], "--check-layers-selftest") == 0) return lc_selftest();
    if (argc >= 2 && strcmp(argv[1], "--check-gt-selftest") == 0) return lc_gt_selftest();
    if (argc >= 2 && strcmp(argv[1], "--check-repr") == 0) return vc_check_repr_main(argc, argv);
    if (argc >= 2 && strcmp(argv[1], "--check-artifact") == 0) return vc_check_artifact_main(argc, argv);
    if (argc >= 2 && strcmp(argv[1], "--ie-count") == 0) return ie_count_main(argc, argv);
    if (argc >= 2 && strcmp(argv[1], "--ie-probe") == 0) return ie_probe_main(argc, argv);
    if (argc >= 2 && strcmp(argv[1], "--dp-count") == 0) return dp_count_main(argc, argv);
    if (argc >= 2 && strcmp(argv[1], "--rev-partner") == 0) return vc_rev_partner_main();
    if (argc >= 2 && strcmp(argv[1], "--knuth-anchors") == 0) return kn_anchors_main();
    if (argc >= 2 && strcmp(argv[1], "--knuth-probe") == 0) return kn_probe_main(argc, argv);
    if (argc >= 2 && strcmp(argv[1], "--brute-masses") == 0) return bf_masses_main(argc, argv);
    if (argc >= 2 && strcmp(argv[1], "--brute-g") == 0) return bf_g_main(argc, argv);
    if (argc >= 2 && strcmp(argv[1], "--c67-join") == 0) return cj_join_main(argc, argv); else if (argc >= 2 && strncmp(argv[1], "--fold-", 7) == 0) { int fx_fold_main(int, char **); return fx_fold_main(argc, argv); }
    if (argc >= 2 && strcmp(argv[1], "--check-layers") == 0) {
        if (argc < 3) { fprintf(stderr, "usage: %s --check-layers DIR [max_k] [run.out]\n", argv[0]); return 2; } if (argc > 3 && q1344_maxk(argv[3]) < 0) return 2;
        return lc_check_layers(argv[2], argc > 3 ? q1344_maxk(argv[3]) : 31,
                               argc > 4 ? argv[4] : NULL);
    }
    if (argc >= 2 && strcmp(argv[1], "--scan-layers") == 0) {
        if (argc < 3) { fprintf(stderr, "usage: %s --scan-layers DIR [max_k] [run.out]   "
                                        "(env: LC_SCAN_LANES/CHUNK_KB/ODIRECT/T6STUB, LC_RESUME)\n", argv[0]); return 2; }
        LcScanCfg cfg = lcs_cfg_from_env(); if (argc > 3 && q1344_maxk(argv[3]) < 0) return 2;
        return lc_check_layers_impl(argv[2], argc > 3 ? q1344_maxk(argv[3]) : 31,
                                    argc > 4 ? argv[4] : NULL, &cfg);
    }
    if (argc >= 2 && strcmp(argv[1], "--scan-selftest") == 0) return lcs_selftest(argv[0]);
    if (argc >= 2 && strcmp(argv[1], "--check-g-ladder") == 0) {
        if (argc < 4) { fprintf(stderr, "usage: %s --check-g-ladder FDIR GDIR [max_k]\n", argv[0]); return 2; } if (argc > 4 && q1344_maxk(argv[4]) < 0) return 2;
        if (!build_pairs()) return 1;
        return lc_check_g(argv[2], argv[3], argc > 4 ? q1344_maxk(argv[4]) : 31);
    }
    if (argc >= 2 && strcmp(argv[1], "--check-t-ladder") == 0) {
        if (argc < 4) { fprintf(stderr, "usage: %s --check-t-ladder FDIR TDIR [max_k]\n", argv[0]); return 2; } if (argc > 4 && q1344_maxk(argv[4]) < 0) return 2;
        if (!build_pairs()) return 1;
        return lc_check_t(argv[2], argv[3], argc > 4 ? q1344_maxk(argv[4]) : 31);
    }
    if (argc < 2) { fprintf(stderr, "usage: %s <run.out> [max_layer]\n"
                                    "       %s --check-layers DIR [max_k] [run.out]\n"
                                    "       %s --check-layers-selftest\n"
                                    "       %s --scan-layers DIR [max_k] [run.out]   (parallel multi-observable\n"
                                    "                                  scan; env LC_SCAN_LANES/CHUNK_KB/ODIRECT/T6STUB)\n"
                                    "       %s --scan-selftest\n"
                                    "       %s --check-g-ladder FDIR GDIR [max_k]\n"
                                    "       %s --check-t-ladder FDIR TDIR [max_k]\n"
                                    "       %s --check-gt-selftest\n" "       %s --check-repr FILE [N] [OFFSET]       (independent repr(k) oracle; see source header)\n" "       %s --check-artifact FILE [N] [OFFSET]   (record validity, order, duplicates; not completeness)\n"   /* Q-1441: both modes are dispatched above and were missing from this list */
                                    "       %s --ie-count [opts]      (Route B IE recount; see source header;\n"
                                    "                                  --ie-no-budget = the C1^C2^C4 F4 variant)\n"
                                    "       %s --ie-probe NSAMP [--ie-threads N]\n"
                                    "       %s --dp-count [opts]      (Route D direct mask-DP recount — the\n"
                                    "                                  non-IE second instrument; see source header)\n"
                                    "       %s --knuth-anchors        (clean-room Knuth prober: exact-anchor +\n"
                                    "                                  machinery validation gate; see source header)\n"
                                    "       %s --rev-partner          (rev vs C1 partner: the 8 palindromes;\n"
                                    "                                  second instrument for verify.py\n"
                                    "                                  --recount-finite's rev/partner leg)\n"
                                    "       %s --knuth-probe N [--knuth-seed S] [--knuth-threads T]\n"
                                    "                     [--knuth-no-c67] [--knuth-free F]\n"
                                    "                                  (#194 clean-room Knuth random-probe estimator)\n"
                                    "       %s --brute-masses RUN.OUT [K] [THREADS]   (valid k-prefixes counted\n"
                                    "                                  one by one vs the run log's masses, k<=K)\n"
                                    "       %s --brute-g TSV [KMIN] [FMAX] [THREADS]   (ladder f/g entries along\n"
                                    "                                  King Wen's path vs exhaustive DFS)\n"
                                    "       %s --c67-join FDIR GDIR (--join-pin SLOT:PAIR ... | --join-c6c7)\n"
                                    "                     [--join-expect DECIMAL]   (slot-pinned count from the\n"
                                    "                                  stored f and g ladders: third instrument)\n",
                                    argv[0], argv[0], argv[0], argv[0], argv[0], argv[0], argv[0], argv[0], argv[0], argv[0],
                                    argv[0], argv[0], argv[0], argv[0], argv[0], argv[0], argv[0], argv[0],
                                    argv[0]); return 2; }
    if (argv[1][0] == '-' && argv[1][1] == '-') { fprintf(stderr, "ERROR: unknown mode %s (run %s with no argument for the list; name a run log that begins with -- as ./NAME)\nVERIFY_C_ARGS=REFUSED\n", argv[1], argv[0]); return 2; }   /* Q-1427 (Fable sweep_exit P2-8): an unknown --option is not a run log */ int maxk = argc > 2 ? q1344_maxlayer(argv[2]) : 6; if (maxk == -100000) return 2;
    if (maxk < 1) maxk = 1;
    if (maxk > 31) maxk = 31;

    if (!build_pairs()) return 1;
    NFREE = NPAIR - 1;                      /* pair 0 is the C4-pinned (Qian,Kun) */

    printf("======================================================================\n");
    printf("verify.c — independent plain-DP check of solve.c's per-layer mass\n");
    printf("plain (non-quotient) recomputation; shares no code with solve.c\n");
    printf("======================================================================\n");
    printf("derived: %d canonical pairs, %d free (pair 0 C4-pinned)\n", NPAIR, NFREE);
    if (NPAIR != 32) { printf("*** FAIL: expected 32 canonical pairs\n"); return 1; }

    /* B0 for the FULL-31 instance. TR-11 §5: "For the full 31 the two coincide, because B0
     * there IS KW's boundary multiset (2,8,13,7,1)." So derive it directly from the published
     * KW sequence — independent, and free of the first-completion DFS's tie-breaking, which is
     * only well-defined relative to solve.c's exact scan convention. */
    for (int i = 0; i < 5; i++) b0[i] = 0;
    for (int i = 0; i < 31; i++) {
        int d = hamming(KW[2 * i + 1], KW[2 * i + 2]);   /* the 31 between-pair boundaries */
        int ci = cls_ix(d);
        if (ci < 0) { printf("*** FAIL: KW boundary distance %d outside C5 classes\n", d); return 1; }
        b0[ci]++;
    }
    printf("B0 from KW boundary multiset (d1,d2,d3,d4,d6) = (%d,%d,%d,%d,%d)\n",
           b0[0], b0[1], b0[2], b0[3], b0[4]);

    /* Secondary, non-authoritative: the first-completion DFS. Its witness depends on the exact
     * scan/tie-break convention, so a disagreement here is reported as an OBSERVATION about the
     * published recipe's determinism, NOT treated as an error in either instrument. */
    b0_dfs(0, 0, 0);                        /* START = Kun exit = 0 */
    if (b0_found) {
        int same_b0 = 1;
        for (int i = 0; i < 5; i++) if (b0_dfs_res[i] != b0[i]) same_b0 = 0;
        printf("first-completion DFS witness      = (%d,%d,%d,%d,%d)  %s\n",
               b0_dfs_res[0], b0_dfs_res[1], b0_dfs_res[2], b0_dfs_res[3], b0_dfs_res[4],
               same_b0 ? "(agrees)"
                       : "*** DIFFERS — DOCUMENTED DEFECT ***\n"
                         "    An earlier revision of TR-11 §5 (corrected 2026-07-21) stated that at full 31 the first-completion DFS and KW's boundary\n"   /* G6 F04-009#14: the current §5 already rejects the claim */
                         "    multiset COINCIDE; current §5 defines the full-31 B0 as KW's multiset. They do not coincide. Two independent implementations of the §5\n"
                         "    recipe (this one in C, and verify.py's in Python) both yield the witness\n"
                         "    above, while solve.c's manifest and KW's own multiset are (2,8,13,7,1).\n"
                         "    The §5 recipe reproduces B0 correctly on the REDUCED rungs (verify.py checks\n"
                         "    n=9/13/16), so the defect is specific to the full-31 claim.\n"
                         "    NO PUBLISHED NUMBER IS AFFECTED: solve.c uses KW's multiset, which is what\n"
                         "    the counts rest on; the defect is in the documented derivation, not the\n"
                         "    computation. This program therefore uses KW's multiset (derived above).");
    }

    char masses[32][48];
    int nm = parse_masses(argv[1], masses);
    if (nm <= 0) { printf("*** FAIL: no per-layer mass lines parsed from %s\n", argv[1]); return 1; }
    printf("parsed %d per-layer mass lines from %s\n\n", nm, argv[1]);

    Tab cur; tab_init(&cur, 1u << 12);
    uint8_t z[5] = {0,0,0,0,0};
    tab_add(&cur, 0u, 0, z, (u128)1);       /* virtual predecessor exits at Kun */

    int deepest = 0, mismatches = 0, compared = 0, absent_in_range = 0;
    printf("  k | independent plain mass          | solve.c reported                | match\n");
    printf("----+---------------------------------+---------------------------------+------\n");
    for (int k = 1; k <= maxk; k++) {
        Tab nxt; tab_init(&nxt, cur.cap * 4 > (1u<<12) ? cur.cap * 4 : (1u<<12));
        for (size_t i = 0; i < cur.cap; i++) {
            Ent *e = &cur.e[i];
            if (e->last == 0xFF) continue;
            for (int q = 0; q < NFREE; q++) {
                if (e->mask & (1u << q)) continue;
                int a = PA[q + 1], b = PB[q + 1];
                for (int o = 0; o < 2; o++) {
                    int f = o == 0 ? a : b, s = o == 0 ? b : a;
                    int d = hamming(e->last, f);
                    if (d == 5 || d == 0) continue;          /* C2 */
                    int ci = cls_ix(d);
                    if (e->p[ci] >= b0[ci]) continue;        /* C5 budget cap */
                    uint8_t np[5]; memcpy(np, e->p, 5); np[ci]++;
                    tab_add(&nxt, e->mask | (1u << q), s, np, e->val);
                }
            }
        }
        tab_free(&cur); cur = nxt;

        u128 mass = 0;
        for (size_t i = 0; i < cur.cap; i++)
            if (cur.e[i].last != 0xFF) mass = add_ck(mass, cur.e[i].val);
        if (OVERFLOWED) { printf("*** STOP: 128-bit overflow at k=%d — cannot verify deeper\n", k); break; }

        char got[48]; print_u128(mass, got);
        const char *want = masses[k][0] ? masses[k] : "(absent)";
        int ok = masses[k][0] && strcmp(got, want) == 0;
        if (masses[k][0]) { compared++; if (!ok) mismatches++; } else absent_in_range++;
        printf(" %2d | %-31s | %-31s | %s\n", k, got, want,
               !masses[k][0] ? " n/a" : (ok ? "  ok" : " *FAIL*"));
        deepest = k;
    }
    tab_free(&cur);

    printf("\n======================================================================\n");
    /* Census (V2-F59 #4, 2026-08-30): a run.out with no mass line at any layer
     * the DP reached used to yield ZERO comparisons and still print "agrees …
     * for every layer checked" with rc 0. EVALUATED is now counted separately
     * from ITERATED: the verdict states the compared count, and an absent mass
     * line inside the DP's computed range — or an empty census — is a failure. */
    printf("census   : DP computed k=1..%d; masses COMPARED at %d layer(s), ABSENT from\n"
           "           the run log at %d layer(s) inside that range\n",
           deepest, compared, absent_in_range);
    int dp_fails = mismatches;
    if (compared == 0) {
        printf("*** FAIL: ZERO mass comparisons executed — the run log carries no parseable\n"
               "          mass line for any layer the DP reached; nothing was verified\n");
        dp_fails++;
    } else if (absent_in_range > 0) {
        printf("*** FAIL: %d layer(s) inside the computed range have no mass line in the run\n"
               "          log — a completed run logs every layer; absence is a failure, not n/a\n",
               absent_in_range);
        dp_fails++;
    }
    if (dp_fails == 0)
        printf("RESULT: independent plain DP agrees with solve.c's reported per-layer\n"
               "        mass at %d of %d computed layer(s) (k=1..%d, 0 absent) on the\n"
               "        full-31 instance. This exercises the orbit expansion and\n"
               "        prefix-stabilizer weighting. It is NOT the full-scale\n"
               "        recomputation TR-11 §10(vi) asks for: layers beyond k=%d were\n"
               "        not reached.\n", compared, deepest, deepest, deepest);
    else if (mismatches)
        printf("RESULT: *** %d MISMATCH(ES) *** — a bug in one instrument or the other.\n"
               "        Do NOT reconcile this away; report it.\n", mismatches);
    else
        printf("RESULT: *** COMPARISON CENSUS FAILED *** — see FAIL line(s) above.\n");
    printf("MASSES_COMPARED=%d\n", compared);
    printf("MASSES_ABSENT_IN_RANGE=%d\n", absent_in_range);
    printf("PLAINDP_RESULT=%s\n", dp_fails ? "FAIL" : "PASS");
    printf("======================================================================\n");
    return dp_fails ? 1 : 0;
}

/* ===========================================================================
 * Push group G5b (2026-10-22; Codex gpt-6-astra final review). Appended at the END of the file so
 * that no cited line moves; declared at its one call site.
 * ===========================================================================*/
/* --check-t-ladder: is `last` an element of a pair the mask selects (layer 0: the start exit)? The
 * g checker held this guard through gt_span_checks; the t checker never called it, so matching
 * malformed keys in f and t passed every mass identity (Codex F12-014#1). */
int g5b_last_in_mask(uint32_t last, uint32_t m, int k, uint32_t se, const uint32_t *pl, uint32_t n) {
    if (k == 0) return last == se;
    for (uint32_t b = 0; b < n; b++)
        if (((m >> b) & 1) && (last == (uint32_t)PA[pl[b]] || last == (uint32_t)PB[pl[b]])) return 1;
    return 0;
}

/* ===================== G6 — verifier hardening (push group G6, fast-track FT3c) =====================
 * Codex's final review (gpt-6-astra), round 3a F04-009 and fix-verify FV-G23-K, as Fable triaged them. Helpers
 * live here so the edits above stay line-neutral (documentation/ cites verify.c by line). */

/* g6v_squote: SRC as ONE single-quoted shell word in DST (each ' written '\''); 0, or -1 if CAP is too small. */
int g6v_squote(char *dst, size_t cap, const char *src) {
    size_t o = 0;
    if (cap < 3) return -1;
    dst[o++] = '\'';
    for (const char *p = src; *p; p++) {
        if (*p == '\'') { if (o + 4 >= cap) return -1; memcpy(dst + o, "'\\''", 4); o += 4; }
        else { if (o + 1 >= cap) return -1; dst[o++] = *p; }
    }
    if (o + 2 > cap) return -1;
    dst[o++] = '\''; dst[o] = 0;
    return 0;
}

/* g6v_mkdtemp: a private /tmp/<STEM>_XXXXXX directory in BUF (F04-009#8, FV-G23-K#2: the selftests used fixed /tmp
 * names, so two concurrent runs deleted and replaced each other's fixtures). NULL with a message on failure. The name
 * is [A-Za-z0-9_/] only, so the selftests may still splice it unquoted into their rm/mkdir commands. */
const char *g6v_mkdtemp(char *buf, size_t cap, const char *stem) {
    if (snprintf(buf, cap, "/tmp/%s_XXXXXX", stem) >= (int)cap || !mkdtemp(buf)) {
        fprintf(stderr, "verify.c: cannot create a private selftest directory for %s: %s\n", stem, strerror(errno));
        return NULL;
    }
    return buf;
}

/* g6v_rmtree: remove a selftest directory made by g6v_mkdtemp (only a /tmp/... path of the mkdtemp alphabet). */
void g6v_rmtree(const char *dir) {
    if (!dir || strncmp(dir, "/tmp/", 5) != 0 || strstr(dir, "..")) return;
    for (const char *p = dir; *p; p++)
        if (!((*p >= 'A' && *p <= 'Z') || (*p >= 'a' && *p <= 'z') || (*p >= '0' && *p <= '9') || *p == '_' || *p == '/')) return;
    char cmd[256];
    if (snprintf(cmd, sizeof cmd, "rm -rf %s", dir) >= (int)sizeof cmd) return;
    if (system(cmd)) {}
}

/* g6v_clean_fail: the system() status of a negative leg that REJECTED its input: the shell exited normally with
 * status 1..125. A child killed by a signal shows as 128+signal (a 139 crash used to count as a rejection). */
int g6v_clean_fail(int st) {
    return st != -1 && WIFEXITED(st) && WEXITSTATUS(st) >= 1 && WEXITSTATUS(st) <= 125;
}

/* ==========================================================================
 * Q-1344 (2026-12-22; Fable verify reviews 1 and 2, claude-fable-5-2). Appended at the end so that no
 * verify.c:N citation moves.
 * ========================================================================== */
/* review 1 P2-1: max_k of --check-layers / --scan-layers / --check-g-ladder / --check-t-ladder. atoi() read
 * "junk", "3x" or a run-log name as 0 or 3, and a corrupt ladder then passed after one layer. The whole word
 * must be a decimal integer in 0..31, else the mode refuses (rc 2) before reading anything. */
int q1344_maxk(const char *s) {
    char *e; long v = strtol(s, &e, 10);
    if (s[0] == 0 || *e != 0 || v < 0 || v > 31) {
        printf("*** FAIL: max_k '%s' is not a number from 0 to 31 (a run log goes after max_k)\n", s);
        return -1;
    }
    return (int)v;
}
/* the plain-DP max_layer: the whole word must be a decimal integer; the old clamp to 1..31 is kept for numbers.
 * -100000 = refused. */
int q1344_maxlayer(const char *s) {
    char *e; long v = strtol(s, &e, 10);
    if (s[0] == 0 || *e != 0) {
        printf("*** FAIL: max_layer '%s' is not a number\n", s);
        return -100000;
    }
    return v < -1000 ? -1000 : (v > 1000 ? 1000 : (int)v);
}
/* review 2 P1-1 red test: --check-gt-selftest legs [15]-[18]. Each leg rewrites ONE layer of the selftest's
 * ladders as v2 in one block (BLK 65536 > ne), then sets the header's block-size word:
 *   [15] f layer 3, word 178956992: 24u*BLK wraps to 512 in 32 bits -> must FAIL (ceiling), never overflow;
 *   [16] g layer 2, word 2^24+1 -> must FAIL (before the fix: PASS; --check-layers refused the same word);
 *   [17] g layer 2, word 65536 (the shipped size) -> must PASS (positive control);
 *   [18] t layer 1, word 2^24+1 -> must FAIL.
 * Every layer is restored as v1 afterwards. Returns 0 when all four legs give the expected verdict. */
static void q1344_set_blk(const char *dir, const char *pfx, int k, uint32_t blk) {
    char path[1024]; snprintf(path, sizeof path, "%s/%s_layer_%02d.bin", dir, pfx, k);
    FILE *f = fopen(path, "r+b");
    if (!f) return;
    if (fseek(f, 68, SEEK_SET) == 0) fwrite(&blk, 4, 1, f);
    fclose(f);
}
int q1344_gt_blk_legs(const char *fd, const char *gd, const char *td, uint64_t plh,
                      const uint32_t *fm, uint64_t fnm, const uint64_t *fo, const uint32_t *fk, const u192 *fv, uint64_t fne,
                      const uint32_t *gm, uint64_t gnm, const uint64_t *go, const uint32_t *gk, const u192 *gv, uint64_t gne,
                      const uint32_t *tm, uint64_t tnm, const uint64_t *to, const uint32_t *tk, const u192 *tv, uint64_t tne) {
    const uint32_t WRAP = 178956992u, ABOVE = (1u << 24) + 1u;
    gts_write_v2(fd, "f1c5", "F1C5LAY2", 3, plh, fm, fnm, fo, fk, fv, fne, 65536);
    q1344_set_blk(fd, "f1c5", 3, WRAP);
    printf("\n[15] f layer 3 as v2 with block-size word %u (24*BLK wraps to 512 in 32 bits) — g check\n"
           "     must FAIL at the 2^24 ceiling (Q-1344):\n", WRAP);
    int r15 = lc_check_g(fd, gd, 31);
    gts_write_v1(fd, "f1c5", "F1C5LAY1", 3, plh, fm, fnm, fo, fk, fv, fne);
    gts_write_v2(gd, "g", "F1C5GLY2", 2, plh, gm, gnm, go, gk, gv, gne, 65536);
    q1344_set_blk(gd, "g", 2, ABOVE);
    printf("\n[16] g layer 2 as v2 with block-size word 2^24+1 — g check must FAIL (the f readers refuse it):\n");
    int r16 = lc_check_g(fd, gd, 31);
    q1344_set_blk(gd, "g", 2, 65536u);
    printf("\n[17] the same g layer with block-size word 65536 (the shipped size) — g check must PASS:\n");
    int r17 = lc_check_g(fd, gd, 31);
    gts_write_v1(gd, "g", "F1C5GLY1", 2, plh, gm, gnm, go, gk, gv, gne);
    gts_write_v2(td, "t", "F1C5TLY2", 1, plh, tm, tnm, to, tk, tv, tne, 65536);
    q1344_set_blk(td, "t", 1, ABOVE);
    printf("\n[18] t layer 1 as v2 with block-size word 2^24+1 — t check must FAIL:\n");
    int r18 = lc_check_t(fd, td, 31);
    gts_write_v1(td, "t", "F1C5TLY1", 1, plh, tm, tnm, to, tk, tv, tne);
    int ok = r15 != 0 && r16 != 0 && r17 == 0 && r18 != 0;
    printf("\n[15]-[18] block-size ceiling: f-wrap caught=%s g-above caught=%s g-65536 pass=%s t-above caught=%s  =>  %s\n",
           r15 != 0 ? "Y" : "N", r16 != 0 ? "Y" : "N", r17 == 0 ? "Y" : "N", r18 != 0 ? "Y" : "N", ok ? "ok" : "*** FAIL ***");
    return ok ? 0 : 1;
}

/* =====================================================================================================================
 * FOLDED-CATALOG BUILDERS AND CHECKS  (--fold-build-f, --fold-build-gt, --fold-cut)
 *
 *   ./verify --fold-build-f  ARGS        the out-of-core f builder   (ARGS as the former stand-alone foldooc)
 *   ./verify --fold-build-gt ARGS        the g and t builder          (ARGS as the former foldgt; --kind g|t)
 *   ./verify --fold-cut CMD ARGS         the per-layer checks, digests and byte ranges (as the former foldcut;
 *                                        CMD = cut, rec, rowset, digest, cat, summarize, index, add, sha, shatest)
 *
 * Each mode takes the argument vector of its former stand-alone program; a run that completes writes the same layer
 * bytes and digest files and prints the same lines, apart from times and peak memory and, in a builder run with
 * more than one thread, the number of sorted runs and the split of a layer into segment files (the runs= and segs=
 * fields and any NOTE line; these vary between two runs of one program as well, the joined segments do not).
 * The stated differences from the stand-alone programs:
 *   (1) the f builder stops with "FATAL: manifest write", exit 9, when its digest file cannot be written (the
 *       stand-alone f builder did not test that write); every builder writes and tests the digest file's header
 *       line when it creates the file (a --resume run appends to it);
 *   (2) the builders use the shared SHA-256 below, which uses the CPU's SHA instructions when present: the same
 *       digests, other timing, so a --budget-s stop can fall at another layer;
 *   (3) a fatal line is written by one call (unless it is longer than 8 KB);
 *   (4) the program links zlib, as the rest of this file does.
 * The three programs were merged here as modes of the one independent C verifier. They share NO code with solve.c.
 * The one datum they share with solve.c (and with the rest of this file) is the King Wen table KW[64], read from
 * this file's own copy above; u128 is this file's typedef.
 *
 * What the three modes share with EACH OTHER (this fx_ block, one copy each): the SHA-256 (portable FIPS 180-4 code,
 * plus the x86 SHA extensions chosen at run time by CPUID; FOLD_SHA_IMPL=portable forces the portable code), the fatal
 * exit, the universe setup (pairs, mates, universe index, budget radix), the enumeration of the 384 pair-preserving
 * cube isometries and the 48 of them fixing hexagram 0, their action tables on placed and remaining sets, the budget
 * levels and parity slot lists. The two builders also share the 192-bit values and 256-bit accumulators, lasts /
 * parity / 48-canonical form, the layer store and segment reader, the run index, and the KCD1 digest records.
 * The checks (fc_) keep their own lasts / parity code (a loop over u < n; it differs from the builders' set-bit form
 * on a malformed mask) and their own 256-bit arithmetic. So the checks are not independent of the builders: they test
 * the stored numbers against published totals when those totals are given (--N, --tail). The independent check of
 * the builders is the comparison of every folded layer with the fingerprints of the 15 TB catalog.
 *
 * Every file-scope name of this section carries a prefix (fx_/FX_ shared, fo_/FO_ f builder, fg_/FG_ g/t builder,
 * fc_/FC_ checks), so no name can merge with one of the rest of this file.
 * ===================================================================================================================== */
#include <stdarg.h>
#include <dirent.h>
#include <signal.h>
#include <sys/stat.h>
#include <sys/types.h>
#include <sys/statvfs.h>
#include <sys/wait.h>

#define FX_START 0
#define FX_VB 24
#define FX_POP(x) __builtin_popcount(x)
static int fx_n, fx_pl[32], fx_b0[5], fx_rad[6], fx_RR, fx_NT = 1; static uint32_t fx_FULL;
static int fx_pa[32], fx_pb[32], fx_pairof[64], fx_mate[64], fx_uidx[32];
static const int fx_cls_of[7] = {-1, 0, 1, 2, 3, -1, 4};

/* the fatal exit: "<TAG> FATAL: <text>", and in the builder modes " (errno N TEXT)" as their stand-alone form printed;
 * the whole line is written by one call */
static const char *fx_tag = "FOLD"; static int fx_errsfx = 0;
static void fx_die(const char *fmt, ...) __attribute__((noreturn, format(printf, 1, 2)));
static void fx_die(const char *fmt, ...) {
    int e = errno; char m[8192]; va_list a, b; va_start(a, fmt); va_copy(b, a);
    int L = vsnprintf(m, sizeof m, fmt, a); va_end(a);
    if (L >= 0 && (size_t)L < sizeof m) {   /* the whole line in one call, so two failing threads cannot mix their lines */
        if (fx_errsfx) fprintf(stderr, "%s FATAL: %s (errno %d %s)\n", fx_tag, m, e, strerror(e));
        else fprintf(stderr, "%s FATAL: %s\n", fx_tag, m);
    } else { fprintf(stderr, "%s FATAL: ", fx_tag); vfprintf(stderr, fmt, b); if (fx_errsfx) fprintf(stderr, " (errno %d %s)", e, strerror(e)); fprintf(stderr, "\n"); }
    va_end(b); fflush(stdout); exit(9);
}
static void *fx_xmalloc(size_t z) { void *p = malloc(z ? z : 1); if (!p) { if (fx_errsfx) fx_die("malloc"); fx_die("malloc %zu", z); } return p; }
static void *fx_xcalloc(size_t a, size_t b) { void *p = calloc(a ? a : 1, b ? b : 1); if (!p) fx_die("calloc"); return p; }
static double fx_now(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return t.tv_sec + t.tv_nsec / 1e9; }
static double fx_rss_peak_gb(void) {
    FILE *f = fopen("/proc/self/status", "r"); char ln[256]; double g = -1;
    if (!f) return -1;
    while (fgets(ln, sizeof ln, f)) if (!strncmp(ln, "VmHWM:", 6)) g = atof(ln + 6) / 1048576.0;
    fclose(f); return g;
}

/* ---------------- SHA-256 (FIPS 180-4) ---------------- */
typedef struct { uint32_t h[8]; uint64_t len; uint8_t buf[64]; int nb; } fx_SHA;
static const uint32_t fx_K256[64] = {
0x428a2f98,0x71374491,0xb5c0fbcf,0xe9b5dba5,0x3956c25b,0x59f111f1,0x923f82a4,0xab1c5ed5,0xd807aa98,0x12835b01,0x243185be,0x550c7dc3,0x72be5d74,0x80deb1fe,0x9bdc06a7,0xc19bf174,
0xe49b69c1,0xefbe4786,0x0fc19dc6,0x240ca1cc,0x2de92c6f,0x4a7484aa,0x5cb0a9dc,0x76f988da,0x983e5152,0xa831c66d,0xb00327c8,0xbf597fc7,0xc6e00bf3,0xd5a79147,0x06ca6351,0x14292967,
0x27b70a85,0x2e1b2138,0x4d2c6dfc,0x53380d13,0x650a7354,0x766a0abb,0x81c2c92e,0x92722c85,0xa2bfe8a1,0xa81a664b,0xc24b8b70,0xc76c51a3,0xd192e819,0xd6990624,0xf40e3585,0x106aa070,
0x19a4c116,0x1e376c08,0x2748774c,0x34b0bcb5,0x391c0cb3,0x4ed8aa4a,0x5b9cca4f,0x682e6ff3,0x748f82ee,0x78a5636f,0x84c87814,0x8cc70208,0x90befffa,0xa4506ceb,0xbef9a3f7,0xc67178f2};
/* SHA-256 compression with the x86 SHA extensions (SHA-NI), chosen at run time by CPUID, with the portable C code
 * as the fallback. The digest is the FIPS 180-4 SHA-256 either way; only the speed differs. FOLD_SHA_IMPL=portable
 * forces the fallback (tests compare both). The SHA-NI round structure is the standard one (Intel SHA extensions
 * white paper, 2013). */
#if defined(__x86_64__) || defined(__i386__)
#include <immintrin.h>
#include <cpuid.h>
#define FX_SHA_HAVE_NI 1
__attribute__((target("sha,sse4.1,ssse3")))
static void fx_sha_compress_ni(uint32_t st[8], const uint8_t *p, size_t nblk) {
    const __m128i MASK = _mm_set_epi64x(0x0c0d0e0f08090a0bULL, 0x0405060700010203ULL);
    __m128i TMP = _mm_loadu_si128((const __m128i *)&st[0]), S1 = _mm_loadu_si128((const __m128i *)&st[4]), S0, W[4], MSG, A0, C0;
    TMP = _mm_shuffle_epi32(TMP, 0xB1); S1 = _mm_shuffle_epi32(S1, 0x1B);
    S0 = _mm_alignr_epi8(TMP, S1, 8); S1 = _mm_blend_epi16(S1, TMP, 0xF0);
    while (nblk--) {
        A0 = S0; C0 = S1;
        _Pragma("GCC unroll 16")
        for (int g = 0; g < 16; g++) {
            if (g < 4) W[g] = _mm_shuffle_epi8(_mm_loadu_si128((const __m128i *)(p + 16 * g)), MASK);
            MSG = _mm_add_epi32(W[g & 3], _mm_loadu_si128((const __m128i *)&fx_K256[4 * g]));
            S1 = _mm_sha256rnds2_epu32(S1, S0, MSG);
            if (g >= 3 && g <= 14) {
                TMP = _mm_alignr_epi8(W[g & 3], W[(g + 3) & 3], 4);
                W[(g + 1) & 3] = _mm_sha256msg2_epu32(_mm_add_epi32(W[(g + 1) & 3], TMP), W[g & 3]);
            }
            MSG = _mm_shuffle_epi32(MSG, 0x0E);
            S0 = _mm_sha256rnds2_epu32(S0, S1, MSG);
            if (g >= 1 && g <= 12) W[(g + 3) & 3] = _mm_sha256msg1_epu32(W[(g + 3) & 3], W[g & 3]);
        }
        S0 = _mm_add_epi32(S0, A0); S1 = _mm_add_epi32(S1, C0); p += 64;
    }
    TMP = _mm_shuffle_epi32(S0, 0x1B); S1 = _mm_shuffle_epi32(S1, 0xB1);
    S0 = _mm_blend_epi16(TMP, S1, 0xF0); S1 = _mm_alignr_epi8(S1, TMP, 8);
    _mm_storeu_si128((__m128i *)&st[0], S0); _mm_storeu_si128((__m128i *)&st[4], S1);
}
#else
#define FX_SHA_HAVE_NI 0
#endif
/* 1 = SHA-NI in use, 0 = portable; decided once (the answer is the same on every call, so a race is harmless) */
static int fx_sha_impl = -1;
static int fx_sha_use_ni(void) {
    int v = __atomic_load_n(&fx_sha_impl, __ATOMIC_RELAXED);
    if (v >= 0) return v;
    v = 0;
#if FX_SHA_HAVE_NI
    { const char *e = getenv("FOLD_SHA_IMPL"); unsigned a, b, c, d;
      if (!(e && !strcmp(e, "portable")) && __get_cpuid(1, &a, &b, &c, &d) && (c & (1u << 19)) && (c & (1u << 9))
          && __get_cpuid_count(7, 0, &a, &b, &c, &d) && (b & (1u << 29))) v = 1; }
#endif
    __atomic_store_n(&fx_sha_impl, v, __ATOMIC_RELAXED); return v;
}
static const char *fx_sha_impl_name(void) { return fx_sha_use_ni() ? "sha-ni" : "portable"; }
#define FX_ROR(x, r) (((x) >> (r)) | ((x) << (32 - (r))))
static void fx_sha_block(fx_SHA *s, const uint8_t *p) {
    uint32_t w[64], a, b, c, d, e, f, g, h;
    for (int i = 0; i < 16; i++) w[i] = (uint32_t)p[4 * i] << 24 | (uint32_t)p[4 * i + 1] << 16 | (uint32_t)p[4 * i + 2] << 8 | p[4 * i + 3];
    for (int i = 16; i < 64; i++) {
        uint32_t s0 = FX_ROR(w[i - 15], 7) ^ FX_ROR(w[i - 15], 18) ^ (w[i - 15] >> 3), s1 = FX_ROR(w[i - 2], 17) ^ FX_ROR(w[i - 2], 19) ^ (w[i - 2] >> 10);
        w[i] = w[i - 16] + s0 + w[i - 7] + s1;
    }
    a = s->h[0]; b = s->h[1]; c = s->h[2]; d = s->h[3]; e = s->h[4]; f = s->h[5]; g = s->h[6]; h = s->h[7];
    for (int i = 0; i < 64; i++) {
        uint32_t S1 = FX_ROR(e, 6) ^ FX_ROR(e, 11) ^ FX_ROR(e, 25), ch = (e & f) ^ (~e & g), t1 = h + S1 + ch + fx_K256[i] + w[i];
        uint32_t S0 = FX_ROR(a, 2) ^ FX_ROR(a, 13) ^ FX_ROR(a, 22), mj = (a & b) ^ (a & c) ^ (b & c), t2 = S0 + mj;
        h = g; g = f; f = e; e = d + t1; d = c; c = b; b = a; a = t1 + t2;
    }
    s->h[0] += a; s->h[1] += b; s->h[2] += c; s->h[3] += d; s->h[4] += e; s->h[5] += f; s->h[6] += g; s->h[7] += h;
}
static void fx_sha_init(fx_SHA *s) {
    static const uint32_t iv[8] = {0x6a09e667,0xbb67ae85,0x3c6ef372,0xa54ff53a,0x510e527f,0x9b05688c,0x1f83d9ab,0x5be0cd19};
    memcpy(s->h, iv, sizeof iv); s->len = 0; s->nb = 0;
}
static void fx_sha_blocks(fx_SHA *s, const uint8_t *p, size_t nblk) {
#if FX_SHA_HAVE_NI
    if (fx_sha_use_ni()) { fx_sha_compress_ni(s->h, p, nblk); return; }
#endif
    while (nblk--) { fx_sha_block(s, p); p += 64; }
}
static void fx_sha_upd(fx_SHA *s, const void *data, size_t L) {
    const uint8_t *p = data; s->len += L;
    while (L) {
        if (s->nb == 0 && L >= 64) { size_t nb = L / 64; fx_sha_blocks(s, p, nb); p += 64 * nb; L -= 64 * nb; continue; }
        size_t t = 64 - s->nb; if (t > L) t = L;
        memcpy(s->buf + s->nb, p, t); s->nb += (int)t; p += t; L -= t;
        if (s->nb == 64) { fx_sha_blocks(s, s->buf, 1); s->nb = 0; }
    }
}
static void fx_sha_fin(fx_SHA *s, uint8_t out[32]) {
    uint64_t bits = s->len * 8; uint8_t pad = 0x80, z = 0, lb[8];
    fx_sha_upd(s, &pad, 1);
    while (s->nb != 56) fx_sha_upd(s, &z, 1);
    for (int i = 0; i < 8; i++) lb[i] = (uint8_t)(bits >> (56 - 8 * i));
    fx_sha_upd(s, lb, 8);
    for (int i = 0; i < 8; i++) { out[4 * i] = s->h[i] >> 24; out[4 * i + 1] = s->h[i] >> 16; out[4 * i + 2] = s->h[i] >> 8; out[4 * i + 3] = s->h[i]; }
}
static void fx_hex32(const uint8_t d[32], char *o) { for (int i = 0; i < 32; i++) sprintf(o + 2 * i, "%02x", d[i]); }
static void fx_sha_hex(fx_SHA *s, char *o) { uint8_t d[32]; fx_sha_fin(s, d); fx_hex32(d, o); }

/* ---------------- 192-bit values (stored as 24 bytes LE) and 256-bit accumulators (builders) ---------------- */
static void fx_overflow_die(void) __attribute__((noreturn, cold));
static void fx_overflow_die(void) { fx_die("192-bit overflow"); }
static inline void fx_vadd(uint8_t *dst, const uint8_t *src) {
    uint64_t a[3], b[3]; unsigned long long r0, r1, r2; memcpy(a, dst, 24); memcpy(b, src, 24);
    int c0 = __builtin_uaddll_overflow(a[0], b[0], &r0);
    int c1 = __builtin_uaddll_overflow(a[1], b[1], &r1); c1 |= __builtin_uaddll_overflow(r1, (unsigned long long)c0, &r1);
    int c2 = __builtin_uaddll_overflow(a[2], b[2], &r2); c2 |= __builtin_uaddll_overflow(r2, (unsigned long long)c1, &r2);
    if (__builtin_expect(c2, 0)) fx_overflow_die();
    a[0] = r0; a[1] = r1; a[2] = r2; memcpy(dst, a, 24);
}
static inline int fx_viszero(const uint8_t *v) { uint64_t a, b, c; memcpy(&a, v, 8); memcpy(&b, v + 8, 8); memcpy(&c, v + 16, 8); return !(a | b | c); }
typedef struct { uint64_t w[4]; } fx_W256;                       /* accumulators for sums (mass needs > 192 bits only in theory) */
static inline void fx_acc_add_mul(fx_W256 *A, const uint8_t *v, uint64_t m) {
    uint64_t x[3]; memcpy(x, v, 24); u128 carry = 0;
    for (int i = 0; i < 3; i++) { u128 t = (u128)x[i] * m + A->w[i] + carry; A->w[i] = (uint64_t)t; carry = t >> 64; }
    u128 t = (u128)A->w[3] + carry; A->w[3] = (uint64_t)t; if (t >> 64) fx_die("256-bit accumulator overflow");
}
static inline void fx_acc_add(fx_W256 *A, const fx_W256 *B) {
    u128 carry = 0; for (int i = 0; i < 4; i++) { u128 t = (u128)A->w[i] + B->w[i] + carry; A->w[i] = (uint64_t)t; carry = t >> 64; }
    if (carry) fx_die("256-bit accumulator overflow");
}
static void fx_w256_dec(const fx_W256 *A, char *out) {        /* decimal */
    uint64_t w[4]; memcpy(w, A->w, 32); char buf[100]; int p = 0;
    for (;;) {
        int nz = w[0] | w[1] | w[2] | w[3]; if (!nz) break;
        u128 r = 0; for (int i = 3; i >= 0; i--) { u128 cur = (r << 64) | w[i]; w[i] = (uint64_t)(cur / 10); r = cur % 10; }
        buf[p++] = '0' + (int)r;
    }
    if (!p) buf[p++] = '0';
    for (int i = 0; i < p; i++) out[i] = buf[p - 1 - i];
    out[p] = 0;
}

/* ---------------- the universe (after --pl and --b0 are parsed) ---------------- */
static void fx_setup_universe(void) {
    for (int p = 0; p < 32; p++) { fx_pairof[KW[2 * p]] = p; fx_pairof[KW[2 * p + 1]] = p; fx_mate[KW[2 * p]] = KW[2 * p + 1]; fx_mate[KW[2 * p + 1]] = KW[2 * p]; fx_uidx[p] = -1; }
    for (int u = 0; u < fx_n; u++) { if (fx_pl[u] < 1 || fx_pl[u] > 31 || fx_uidx[fx_pl[u]] >= 0) fx_die("pl"); fx_pa[u] = KW[2 * fx_pl[u]]; fx_pb[u] = KW[2 * fx_pl[u] + 1]; fx_uidx[fx_pl[u]] = u; }
    fx_rad[0] = 1; for (int c = 0; c < 5; c++) fx_rad[c + 1] = fx_rad[c] * (fx_b0[c] + 1);
    fx_RR = fx_rad[5]; fx_FULL = (uint32_t)(((uint64_t)1 << fx_n) - 1);
    { int s = 0; for (int c = 0; c < 5; c++) s += fx_b0[c]; if (s != fx_n) fx_die("budget must sum to n"); }
}

/* ---------------- the symmetry group, from its definition ----------------
 * fx_hmap[0..383]: every Hamming isometry of the 6-cube that maps King Wen pairs to pairs (fx_hinv: its inverse).
 * fx_gm[0..47]: those fixing hexagram 0 (fx_ginv: inverse; fx_fixl: index in fx_hmap), in enumeration order.
 * fx_gtab: action of the 48 on a PLACED set (the universe must be closed under the 48; built by the builders only).
 * fx_rtab: action of map i on a REMAINING set of universe pairs (FX_BADBIT if a pair leaves the universe). */
static int fx_nmap; static uint8_t fx_hmap[384][64], fx_hinv[384][64];
static int fx_NG; static uint8_t fx_gm[48][64], fx_ginv[48][64]; static int fx_fixl[48], fx_nfix;
static uint32_t fx_gtab[48][4][256];
#define FX_BADBIT 0x80000000u
static uint32_t fx_rtab[384][4][256];
static void fx_build_maps(void) {
    int perm[6], used[6]; fx_nmap = 0; int idx[6];
    for (idx[0] = 0; idx[0] < 6; idx[0]++) for (idx[1] = 0; idx[1] < 6; idx[1]++) for (idx[2] = 0; idx[2] < 6; idx[2]++)
    for (idx[3] = 0; idx[3] < 6; idx[3]++) for (idx[4] = 0; idx[4] < 6; idx[4]++) for (idx[5] = 0; idx[5] < 6; idx[5]++) {
        memset(used, 0, sizeof used); int ok = 1;
        for (int i = 0; i < 6; i++) { perm[i] = idx[i]; if (used[perm[i]]++) ok = 0; }
        if (!ok) continue;
        for (int x = 0; x < 64; x++) {
            uint8_t m[64];
            for (int h = 0; h < 64; h++) { int r = 0; for (int i = 0; i < 6; i++) if ((h >> i) & 1) r |= 1 << perm[i]; m[h] = (uint8_t)(r ^ x); }
            int good = 1;
            for (int p = 0; p < 32 && good; p++) if (fx_pairof[m[KW[2 * p]]] != fx_pairof[m[KW[2 * p + 1]]]) good = 0;
            if (!good) continue;
            if (fx_nmap >= 384) fx_die("more than 384 maps");
            memcpy(fx_hmap[fx_nmap], m, 64); fx_nmap++;
        }
    }
    fx_NG = 0;
    for (int i = 0; i < fx_nmap; i++) if (fx_hmap[i][0] == 0) { if (fx_NG >= 48) fx_die("group order is not 384 / 48"); memcpy(fx_gm[fx_NG], fx_hmap[i], 64); fx_fixl[fx_NG] = i; fx_NG++; }
    fx_nfix = fx_NG;
    if (fx_nmap != 384 || fx_NG != 48) fx_die("group order is not 384 / 48");
    for (int i = 0; i < fx_nmap; i++) for (int x = 0; x < 64; x++) fx_hinv[i][fx_hmap[i][x]] = (uint8_t)x;
    for (int i = 0; i < fx_NG; i++) for (int x = 0; x < 64; x++) fx_ginv[i][fx_gm[i][x]] = (uint8_t)x;
}
static void fx_build_gtab(void) {
    for (int i = 0; i < fx_NG; i++) for (int c = 0; c < 4; c++) for (int b = 0; b < 256; b++) {
        uint32_t r = 0;
        for (int j = 0; j < 8; j++) { int u = 8 * c + j; if (((b >> j) & 1) && u < fx_n) { int v = fx_uidx[fx_pairof[fx_gm[i][fx_pa[u]]]]; if (v < 0) fx_die("universe not closed under the 48"); r |= 1u << v; } }
        fx_gtab[i][c][b] = r;
    }
}
static void fx_build_rtab(void) {
    for (int i = 0; i < fx_nmap; i++) for (int c = 0; c < 4; c++) for (int b = 0; b < 256; b++) {
        uint32_t r = 0;
        for (int j = 0; j < 8; j++) { int u = 8 * c + j; if (((b >> j) & 1) && u < fx_n) { int v = fx_uidx[fx_pairof[fx_hmap[i][fx_pa[u]]]]; r |= (v < 0) ? FX_BADBIT : (1u << v); } }
        fx_rtab[i][c][b] = r;
    }
}
static inline uint32_t fx_rapply(int i, uint32_t R) { return fx_rtab[i][0][R & 255] | fx_rtab[i][1][(R >> 8) & 255] | fx_rtab[i][2][(R >> 16) & 255] | fx_rtab[i][3][R >> 24]; }
static inline uint32_t fx_gapply(int i, uint32_t m) { return fx_gtab[i][0][m & 255] | fx_gtab[i][1][(m >> 8) & 255] | fx_gtab[i][2][(m >> 16) & 255] | fx_gtab[i][3][m >> 24]; }
/* builders: lasts, parity, and the 48-canonical form (1 iff m is its own smallest image under the 48; LT (may be NULL)
 * = smallest image of l over the stabiliser of m; *nstab = the stabiliser's size) */
static inline uint64_t fx_lasts_of(uint32_t m) { if (!m) return 1ULL << FX_START; uint64_t r = 0; for (uint32_t q = m; q; q &= q - 1) { int w = __builtin_ctz(q); r |= (1ULL << fx_pa[w]) | (1ULL << fx_pb[w]); } return r; }
static int fx_maskpar(uint32_t m) { int p = 0; for (uint32_t r = m; r; r &= r - 1) { int u = __builtin_ctz(r); p ^= FX_POP(fx_pa[u] ^ fx_pb[u]) & 1; } return p; }
static inline int fx_rowpar(uint32_t m, int l) { return (FX_POP(l) + FX_POP(FX_START) + fx_maskpar(m)) & 1; }
static int fx_canon48(uint32_t m, uint8_t *LT, int *nstab) {
    uint8_t st[48]; int ns = 0;
    for (int i = 0; i < fx_NG; i++) { uint32_t x = fx_gapply(i, m); if (x < m) return 0; if (x == m) st[ns++] = (uint8_t)i; }
    if (LT) { memset(LT, 255, 64); for (int s = 0; s < ns; s++) { const uint8_t *h = fx_gm[st[s]]; for (int l = 0; l < 64; l++) if (h[l] < LT[l]) LT[l] = h[l]; } }
    if (nstab) *nstab = ns;
    return 1;
}
static int fx_cmpu(const void *a, const void *b) { uint64_t x = *(const uint64_t *)a, y = *(const uint64_t *)b; return x < y ? -1 : x > y; }

/* ---------------- budget levels and parity slot lists ---------------- */
static int fx_nb[33], *fx_blist[33], *fx_bpos[33], fx_npar[33][2], *fx_plist[33][2], *fx_ppos[33]; static uint8_t *fx_bodd[33];
static int fx_digit(int rid, int c) { return (rid / fx_rad[c]) % (fx_b0[c] + 1); }
static void fx_build_levels_base(void) {
    for (int s = 0; s <= fx_n; s++) {
        fx_blist[s] = fx_xmalloc(sizeof(int) * fx_RR); fx_bpos[s] = fx_xmalloc(sizeof(int) * fx_RR); fx_nb[s] = 0;
        for (int B = 0; B < fx_RR; B++) {
            int sum = 0; for (int c = 0; c < 5; c++) sum += fx_digit(B, c);
            fx_bpos[s][B] = -1; if (sum == s) { fx_bpos[s][B] = fx_nb[s]; fx_blist[s][fx_nb[s]++] = B; }
        }
    }
    for (int s = 0; s <= fx_n; s++) {
        fx_bodd[s] = fx_xmalloc(fx_nb[s] + 1); fx_ppos[s] = fx_xmalloc(sizeof(int) * (fx_nb[s] + 1));
        fx_npar[s][0] = fx_npar[s][1] = 0; fx_plist[s][0] = fx_xmalloc(sizeof(int) * (fx_nb[s] + 1)); fx_plist[s][1] = fx_xmalloc(sizeof(int) * (fx_nb[s] + 1));
        for (int b = 0; b < fx_nb[s]; b++) {
            int B = fx_blist[s][b], o = (fx_digit(B, 0) + fx_digit(B, 2)) & 1; fx_bodd[s][b] = (uint8_t)o;
            fx_ppos[s][b] = fx_npar[s][o]; fx_plist[s][o][fx_npar[s][o]++] = b;
        }
    }
}
/* an f row: 8-byte key, then its reachable-parity slots, 24 bytes each */
static inline size_t fx_frowbytes(int k, uint64_t key) { return 8 + (size_t)fx_npar[k][fx_rowpar((uint32_t)(key >> 8), (int)(key & 255))] * FX_VB; }

/* ---------------- builders: layer store (directory = base/<kind><k>: segments and a DONE record) ---------------- */
static char fx_scratch[512], fx_outdir[512]; static char fx_KIND = 'g';
typedef struct { int k, nseg; uint64_t rows, bytes; } fx_LayerMeta;
static void fx_layer_dir(const char *base, char kind, int k, char *p, size_t z) { snprintf(p, z, "%s/%c%02d", base, kind, k); }
static void fx_seg_path(const char *base, char kind, int k, int r, char *p, size_t z) { snprintf(p, z, "%s/%c%02d/seg_%04d.bin", base, kind, k, r); }
static int fx_read_meta(const char *base, char kind, int k, fx_LayerMeta *M) {
    char p[600]; snprintf(p, sizeof p, "%s/%c%02d/DONE", base, kind, k); FILE *f = fopen(p, "r"); if (!f) return 0;
    int ok = fscanf(f, "k=%d nseg=%d rows=%lu bytes=%lu", &M->k, &M->nseg, &M->rows, &M->bytes) == 4; fclose(f); return ok && M->k == k;
}
static void fx_write_meta(const fx_LayerMeta *M) {
    char p[600], q[600]; snprintf(p, sizeof p, "%s/%c%02d/DONE.tmp", fx_scratch, fx_KIND, M->k); snprintf(q, sizeof q, "%s/%c%02d/DONE", fx_scratch, fx_KIND, M->k);
    FILE *f = fopen(p, "w"); if (!f) fx_die("meta open");
    fprintf(f, "k=%d nseg=%d rows=%lu bytes=%lu\n", M->k, M->nseg, (unsigned long)M->rows, (unsigned long)M->bytes);
    if (fflush(f) || fsync(fileno(f)) || fclose(f)) fx_die("meta write");
    if (rename(p, q)) fx_die("meta rename");
}
static void fx_rm_layer(int k) {
    char d[600]; fx_layer_dir(fx_scratch, fx_KIND, k, d, sizeof d); DIR *D = opendir(d); if (!D) return; struct dirent *e;
    while ((e = readdir(D))) { if (e->d_name[0] == '.') continue; char p[1200]; snprintf(p, sizeof p, "%s/%s", d, e->d_name); unlink(p); }
    closedir(D); rmdir(d);
}
static void fx_mkdir_p(const char *d) { if (mkdir(d, 0755) && errno != EEXIST) fx_die("mkdir"); }

/* sequential reader over a layer's segments, by whole mask groups (kind 'f' = an f layer; 'g'/'t' = the g/t builder's) */
static inline size_t fg_rowbytes(int k, uint64_t key);
typedef struct { const char *base; char kind; int k, seg, nseg, fd; uint8_t *buf; size_t cap, len, pos; int eof; } fx_LReader;
static inline size_t fx_lrow(const fx_LReader *R, uint64_t key) { return R->kind == 'f' ? fx_frowbytes(R->k, key) : fg_rowbytes(R->k, key); }
static void fx_lr_open(fx_LReader *R, const char *base, char kind, const fx_LayerMeta *M, size_t cap) {
    memset(R, 0, sizeof *R); R->base = base; R->kind = kind; R->k = M->k; R->nseg = M->nseg; R->seg = 0; R->fd = -1; R->cap = cap; R->buf = fx_xmalloc(cap);
}
static ssize_t fx_lr_rawread(fx_LReader *R, uint8_t *dst, size_t want) {
    size_t got = 0;
    while (got < want) {
        if (R->fd < 0) { if (R->seg >= R->nseg) break; char p[600]; fx_seg_path(R->base, R->kind, R->k, R->seg, p, sizeof p); R->fd = open(p, O_RDONLY); if (R->fd < 0) fx_die("seg open"); }
        ssize_t r = read(R->fd, dst + got, want - got); if (r < 0) fx_die("seg read");
        if (r == 0) { close(R->fd); R->fd = -1; R->seg++; continue; }
        got += (size_t)r;
    }
    return (ssize_t)got;
}
/* fill the buffer (keep [pos,len), read more); return the number of bytes forming whole mask groups (from 0), 0 at the
 * end. The last mask group of a chunk is kept for the next call unless at EOF. */
static size_t fx_lr_chunk(fx_LReader *R, size_t *valid) {
    if (R->pos) { memmove(R->buf, R->buf + R->pos, R->len - R->pos); R->len -= R->pos; R->pos = 0; }
    if (!R->eof) { ssize_t r = fx_lr_rawread(R, R->buf + R->len, R->cap - R->len); R->len += (size_t)r; if (R->len < R->cap) R->eof = 1; }
    if (R->len == 0) return 0;
    size_t p = 0, lastcut = 0; uint32_t curm = 0xffffffffu;
    while (p + 8 <= R->len) {
        uint64_t key; memcpy(&key, R->buf + p, 8); size_t z = fx_lrow(R, key);
        if (p + z > R->len) break;
        uint32_t m = (uint32_t)(key >> 8); if (m != curm) { lastcut = p; curm = m; }
        p += z;
    }
    size_t cut = R->eof ? p : lastcut;
    if (R->eof && p != R->len) fx_die("truncated layer");
    if (cut == 0) { if (R->eof) return 0; fx_die("chunk smaller than one mask group: raise --chunk-mb"); }
    *valid = cut; R->pos = cut; return cut;
}
typedef struct { uint32_t c0; size_t off, end; } fx_Grp;   /* one mask group of a chunk: [off, end) */

/* ---------------- builders: sorted runs on local disk (index: one key per FX_SIDX records) ---------------- */
#define FX_SIDX 64
typedef struct { uint64_t key, off; } fx_SK;
typedef struct { int fd; uint64_t start, end, rows; fx_SK *sidx; size_t nsidx; } fx_Run;
static fx_Run *fx_runs; static int fx_nruns, fx_capruns; static pthread_mutex_t fx_runmu = PTHREAD_MUTEX_INITIALIZER;
static void fx_pwrite_all(int fd, const void *p, size_t z, uint64_t off) {
    const uint8_t *q = p; while (z) { ssize_t w = pwrite(fd, q, z, (off_t)off); if (w <= 0) fx_die("pwrite"); q += w; z -= (size_t)w; off += (uint64_t)w; }
}
static void fx_pread_all(int fd, void *p, size_t z, uint64_t off) {
    uint8_t *q = p; while (z) { ssize_t r = pread(fd, q, z, (off_t)off); if (r <= 0) fx_die("pread"); q += r; z -= (size_t)r; off += (uint64_t)r; }
}

/* ---------------- builders: run-time options, log, manifest, KCD1 digest records ---------------- */
#define FX_NBUCKET 1024
static size_t fx_MEM, fx_CHUNK; static int fx_DUMP = 0, fx_KEEP = 0;
static FILE *fx_MAN, *fx_LOG;
static void fx_logf(const char *fmt, ...) __attribute__((format(printf, 1, 2)));
static void fx_logf(const char *fmt, ...) {
    va_list a; va_start(a, fmt); vprintf(fmt, a); va_end(a); fflush(stdout);
    if (fx_LOG) { va_start(a, fmt); vfprintf(fx_LOG, fmt, a); va_end(a); fflush(fx_LOG); }
}
static double fx_binom(int a, int b) { double r = 1; for (int i = 1; i <= b; i++) r = r * (a - b + i) / i; return r; }
static void fx_header(FILE *f, const char *dom) {
    fprintf(f, "KCD1 n=%d buckets=%d pl=", fx_n, FX_NBUCKET); for (int u = 0; u < fx_n; u++) fprintf(f, "%d%s", fx_pl[u], u + 1 < fx_n ? "," : "");
    fprintf(f, " b0=%d,%d,%d,%d,%d gdomain=%s\n", fx_b0[0], fx_b0[1], fx_b0[2], fx_b0[3], fx_b0[4], dom);
    if (fflush(f) || ferror(f)) fx_die("manifest write");
}
typedef struct { fx_SHA b[FX_NBUCKET]; uint64_t cnt[FX_NBUCKET]; } fx_KB;
static void fx_kb_init(fx_KB *B, char kind, int k) {
    char line[160];
    for (int j = 0; j < FX_NBUCKET; j++) { fx_sha_init(&B->b[j]); B->cnt[j] = 0; int L = snprintf(line, sizeof line, "KCD1 bucket kind=%c n=%d k=%d j=%d\n", kind, fx_n, k, j); fx_sha_upd(&B->b[j], line, L); }
}
static void fx_kb_close(fx_KB *B, FILE *man, char kind, int k, uint64_t total, const fx_W256 *sumv) {
    fx_SHA Ls; uint8_t dg[32], c8[8]; char hx[65], line[160];
    fx_sha_init(&Ls); int len = snprintf(line, sizeof line, "KCD1 layer kind=%c n=%d k=%d buckets=%d\n", kind, fx_n, k, FX_NBUCKET); fx_sha_upd(&Ls, line, len);
    uint64_t tot = 0;
    for (int j = 0; j < FX_NBUCKET; j++) {
        for (int i = 0; i < 8; i++) c8[i] = (uint8_t)(B->cnt[j] >> (8 * i));
        fx_sha_upd(&B->b[j], c8, 8); fx_sha_fin(&B->b[j], dg); fx_sha_upd(&Ls, c8, 8); fx_sha_upd(&Ls, dg, 32); tot += B->cnt[j];
        if (B->cnt[j]) { fx_hex32(dg, hx); fprintf(man, "B %c %d %d %llu %s\n", kind, k, j, (unsigned long long)B->cnt[j], hx); }
    }
    if (tot != total) fx_die("bucket record count differs from the entry count");
    fx_sha_fin(&Ls, dg); fx_hex32(dg, hx);
    fprintf(man, "L %c %d %llu %016llx%016llx%016llx %s\n", kind, k, (unsigned long long)total,
            (unsigned long long)sumv->w[2], (unsigned long long)sumv->w[1], (unsigned long long)sumv->w[0], hx);
    if (fflush(man) || ferror(man)) fx_die("manifest write");
}

/* ===== THE f BUILDER, fo_ (--fold-build-f): formerly the stand-alone program foldooc; its header comment follows ===== */
/* OUT-OF-CORE f step of the independent folded builder.
 *
 * Same definitions, row keys and KCD1 digest records as the in-memory prototype builder; the group and
 * budget-level code was first copied from it (here it is in the shared fx_ block). The SHA-256 is the shared fx_ code
 * of this file, not a copy from the prototype. Shares no code with solve.c.
 *
 *   foldooc --pl P1,..,Pn --b0 a,b,c,d,e --scratch DIR --out OUTDIR [--to K] [--threads T] [--mem-mb M]
 *           [--chunk-mb C] [--dump] [--keep] [--resume] [--budget-s S] [--reserve-gb G]
 *
 * A layer is a sorted list of ROWS. A row is one f class key (canonical placed mask C under the 48 maps that fix
 * hexagram 0, representative last l) and its values on the reachable-parity budget vectors of the layer, in
 * ascending rid order, 192-bit little-endian, zero values included:
 *     u64 key = C << 8 | l ;  W(k, parity(C,l)) x 24-byte values
 * Rows are sorted by key. A layer is stored as P segment files whose concatenation is the sorted layer.
 *
 * Why one parent mask finishes a child row (no partial sums across runs): the child row (C, l) has exactly one
 * parent mask m0 = C minus pair(l), and the f recurrence pulls only from states of m0. m0 lies in exactly one
 * 48-orbit, with canonical mask c0. So streaming layer k-1 by canonical mask c0, enumerating the distinct images
 * m0 of c0 and every pair u outside m0 for which m0+u is canonical, produces every child row exactly once and
 * complete. Rows go to per-thread buffers; a full buffer is sorted and spilled as a run; runs are merged by
 * disjoint key ranges in parallel. A duplicate key in the merge is fatal.
 *
 * Layer k:  produce (stream layer k-1, children -> sorted runs)  ->  merge (P key ranges)  ->  digest (KCD1, one
 * read, buckets hashed in parallel).  --mem-mb sizes the buffers (chunk buffer, per-thread buffers, merge read
 * buffers); it is not a hard limit on the process (the merge read buffers have a floor; a NOTE line reports when
 * they exceed --mem-mb). Checks per layer: strictly ascending keys, rows, folded entries, unfolded states = sum of mult,
 * unfolded entries = sum of mult over nonzero values, mass = sum of mult x value (all printed; at n=31 they are
 * the quantities in the original Stage F run log). 192-bit overflow aborts.
 */



/* ---------------- the symmetry group, lasts, parity: the shared fx_ block ---------------- */
static int fo_canon_lt(uint32_t m, uint8_t LT[64]) { return fx_canon48(m, LT, NULL); }

/* ---------------- budget levels (the shared fx_ block) + the f step's previous-level and parity slot maps ---------------- */
static int *fo_bprv[33];
static int *fo_xmap[33][2][5];                     /* child level s, child parity w, class c: j -> parent parity-list index, -1 */
static void fo_build_levels(void) {
    fx_build_levels_base();
    for (int s = 0; s <= fx_n; s++) {
        fo_bprv[s] = fx_xmalloc(sizeof(int) * (fx_nb[s] + 1) * 5);
        for (int b = 0; b < fx_nb[s]; b++) { int B = fx_blist[s][b]; for (int c = 0; c < 5; c++) fo_bprv[s][b * 5 + c] = (s > 0 && fx_digit(B, c) >= 1) ? fx_bpos[s - 1][B - fx_rad[c]] : -1; }
    }
    for (int s = 1; s <= fx_n; s++) for (int w = 0; w < 2; w++) for (int c = 0; c < 5; c++) {
        int *xm = fo_xmap[s][w][c] = fx_xmalloc(sizeof(int) * (fx_npar[s][w] + 1));
        int pw = w ^ ((c == 0 || c == 2) ? 1 : 0);
        for (int j = 0; j < fx_npar[s][w]; j++) {
            int b = fx_plist[s][w][j], x = fo_bprv[s][b * 5 + c];
            if (x < 0) { xm[j] = -1; continue; }
            if (fx_bodd[s - 1][x] != pw) fx_die("parity rule of the budget lattice violated");
            xm[j] = fx_ppos[s - 1][x];
        }
    }
}


/* ---------------- runs ---------------- */
typedef struct { uint64_t key, off; } fo_KO;
typedef struct {
    int t, fd; uint64_t fpos; uint8_t *buf; size_t cap, used; fo_KO *idx; size_t nidx, capidx;
    uint64_t adds, rows_out, canon_checks; uint8_t *wbuf; size_t wcap;
} fo_TB;
static int fo_cmpko(const void *a, const void *b) { uint64_t x = ((const fo_KO *)a)->key, y = ((const fo_KO *)b)->key; return x < y ? -1 : x > y; }
static void fo_spill(fo_TB *T, int k) {
    if (!T->nidx) return;
    qsort(T->idx, T->nidx, sizeof(fo_KO), fo_cmpko);
    fx_Run R; memset(&R, 0, sizeof R); R.fd = T->fd; R.start = T->fpos; R.rows = T->nidx;
    R.nsidx = (T->nidx + FX_SIDX - 1) / FX_SIDX; R.sidx = fx_xmalloc(sizeof(fx_SK) * R.nsidx);
    size_t wl = 0; uint64_t off = T->fpos;
    for (size_t i = 0; i < T->nidx; i++) {
        size_t z = fx_frowbytes(k, T->idx[i].key);
        if (i % FX_SIDX == 0) { R.sidx[i / FX_SIDX].key = T->idx[i].key; R.sidx[i / FX_SIDX].off = off + wl; }
        if (i && T->idx[i].key == T->idx[i - 1].key) fx_die("duplicate child key inside one run");
        if (wl + z > T->wcap) { fx_pwrite_all(T->fd, T->wbuf, wl, off); off += wl; wl = 0; }
        if (z > T->wcap) fx_die("row larger than write buffer");
        memcpy(T->wbuf + wl, T->buf + T->idx[i].off, z); wl += z;
    }
    if (wl) { fx_pwrite_all(T->fd, T->wbuf, wl, off); off += wl; }
    R.end = off; T->fpos = off;
    pthread_mutex_lock(&fx_runmu);
    if (fx_nruns == fx_capruns) { fx_capruns = fx_capruns ? 2 * fx_capruns : 64; fx_runs = realloc(fx_runs, sizeof(fx_Run) * fx_capruns); if (!fx_runs) fx_die("realloc runs"); }
    fx_runs[fx_nruns++] = R;
    pthread_mutex_unlock(&fx_runmu);
    T->used = 0; T->nidx = 0;
}

/* ---------------- produce: stream layer k-1, write runs of layer k ---------------- */
static struct { int k; const uint8_t *buf; fx_Grp *g; size_t ng; volatile size_t next; pthread_mutex_t mu; } fo_PJ;
static fo_TB *fo_tbs;
static void fo_produce_group(fo_TB *T, const fx_Grp *G) {
    int k = fo_PJ.k; uint32_t c0 = G->c0; uint8_t LT0[64];
    if (!fo_canon_lt(c0, LT0)) fx_die("parent mask is not canonical");
    const uint8_t *prow[64]; int ppar[64]; memset(prow, 0, sizeof prow);
    for (size_t p = G->off; p < G->end;) {
        uint64_t key; memcpy(&key, fo_PJ.buf + p, 8); int l = (int)(key & 255);
        if (LT0[l] != l) fx_die("parent row last is not a representative");
        prow[l] = fo_PJ.buf + p + 8; ppar[l] = fx_rowpar(c0, l); p += fx_frowbytes(k - 1, key);
    }
    uint32_t seen[48]; int ns = 0;
    for (int h = 0; h < fx_NG; h++) {
        uint32_t m0 = fx_gapply(h, c0); int dup = 0;
        for (int s = 0; s < ns; s++) if (seen[s] == m0) { dup = 1; break; }
        if (dup) continue;
        seen[ns++] = m0;
        const uint8_t *hi = fx_ginv[h];
        uint64_t L0 = fx_lasts_of(m0);
        int lp_rep[64], nlp = 0, lps[64];
        for (uint64_t q = L0; q; q &= q - 1) { int lp = __builtin_ctzll(q); lps[nlp] = lp; lp_rep[nlp] = LT0[hi[lp]]; if (!prow[lp_rep[nlp]]) fx_die("parent row missing"); nlp++; }
        uint32_t free_u = ((fx_n == 32) ? 0xffffffffu : ((1u << fx_n) - 1)) & ~m0;
        for (uint32_t r = free_u; r; r &= r - 1) {
            int u = __builtin_ctz(r); uint32_t C = m0 | (1u << u); uint8_t LTC[64];
            T->canon_checks++;
            if (!fo_canon_lt(C, LTC)) continue;
            for (int o = 0; o < 2; o++) {
                int l = o ? fx_pb[u] : fx_pa[u];
                if (LTC[l] != l) continue;
                int w = fx_rowpar(C, l), W = fx_npar[k][w], e = fx_mate[l];
                size_t z = 8 + (size_t)W * FX_VB;
                if (T->used + z > T->cap || T->nidx == T->capidx) fo_spill(T, k);
                if (z > T->cap) fx_die("thread buffer smaller than one row: raise --mem-mb");
                uint8_t *row = T->buf + T->used; uint64_t key = (uint64_t)C << 8 | (uint64_t)l;
                memcpy(row, &key, 8); uint8_t *vals = row + 8; memset(vals, 0, (size_t)W * FX_VB);
                for (int i = 0; i < nlp; i++) {
                    int c = fx_cls_of[FX_POP(lps[i] ^ e)]; if (c < 0) continue;
                    int pw = w ^ ((c == 0 || c == 2) ? 1 : 0);
                    if (ppar[lp_rep[i]] != pw) fx_die("parent row parity differs from the class rule");
                    const uint8_t *src = prow[lp_rep[i]]; const int *xm = fo_xmap[k][w][c];
                    for (int j = 0; j < W; j++) { int x = xm[j]; if (x >= 0) { fx_vadd(vals + (size_t)j * FX_VB, src + (size_t)x * FX_VB); T->adds++; } }
                }
                T->idx[T->nidx].key = key; T->idx[T->nidx].off = T->used; T->nidx++; T->used += z; T->rows_out++;
            }
        }
    }
}
static void *fo_produce_worker(void *arg) {
    fo_TB *T = arg;
    for (;;) {
        size_t i = __atomic_fetch_add(&fo_PJ.next, 1, __ATOMIC_RELAXED);
        if (i >= fo_PJ.ng) break;
        fo_produce_group(T, &fo_PJ.g[i]);
    }
    return NULL;
}

/* ---------------- merge by key ranges ---------------- */
typedef struct { int fd; uint64_t pos, end; uint8_t *buf; size_t cap, len, p; uint64_t key; } fo_Cur;
static int fo_cur_fill(fo_Cur *c, int k) {   /* make sure one whole row is at c->buf + c->p; return 0 at end */
    if (c->pos >= c->end && c->p >= c->len) return 0;
    for (;;) {
        if (c->p + 8 <= c->len) { uint64_t key; memcpy(&key, c->buf + c->p, 8); size_t z = fx_frowbytes(k, key); if (c->p + z <= c->len) { c->key = key; return 1; } }
        if (c->pos >= c->end) { if (c->p != c->len) fx_die("truncated run"); return 0; }
        memmove(c->buf, c->buf + c->p, c->len - c->p); c->len -= c->p; c->p = 0;
        size_t want = c->cap - c->len; if (want > c->end - c->pos) want = (size_t)(c->end - c->pos);
        if (!want) fx_die("merge buffer smaller than one row");
        fx_pread_all(c->fd, c->buf + c->len, want, c->pos); c->pos += want; c->len += want;
    }
}
static struct { int k, P; uint64_t *cuts; uint64_t (*lo)[2]; size_t bufsz; uint64_t *segrows, *segbytes; volatile int next; } fo_MJ;
static uint64_t fo_run_lower_bound(const fx_Run *R, uint64_t key, int k) {   /* offset of the first row with key >= key */
    if (key == 0) return R->start;
    size_t a = 0, b = R->nsidx;   /* find last sidx with key < key */
    while (a < b) { size_t m = (a + b) / 2; if (R->sidx[m].key < key) a = m + 1; else b = m; }
    if (a == 0) return R->start;
    uint64_t off = R->sidx[a - 1].off;
    for (;;) {
        if (off >= R->end) return R->end;
        uint64_t kk; fx_pread_all(R->fd, &kk, 8, off);
        if (kk >= key) return off;
        off += fx_frowbytes(k, kk);
    }
}
static void fo_merge_range(int r) {
    int k = fo_MJ.k; char p[600]; fx_seg_path(fx_scratch, 'f', k, r, p, sizeof p);
    int ofd = open(p, O_WRONLY | O_CREAT | O_TRUNC, 0644); if (ofd < 0) fx_die("seg create");
    fo_Cur *cs = fx_xcalloc(fx_nruns, sizeof(fo_Cur)); int *heap = fx_xmalloc(sizeof(int) * (fx_nruns + 1)); int hn = 0;
    for (int i = 0; i < fx_nruns; i++) {
        fo_Cur *c = &cs[i]; c->fd = fx_runs[i].fd; c->pos = fo_MJ.lo[(size_t)r * fx_nruns + i][0]; c->end = fo_MJ.lo[(size_t)r * fx_nruns + i][1];
        c->cap = fo_MJ.bufsz; c->buf = NULL; c->len = c->p = 0;
        if (c->pos >= c->end) continue;
        c->buf = fx_xmalloc(c->cap);
        if (!fo_cur_fill(c, k)) continue;
        /* heap push */
        int j = hn++; heap[j] = i;
        while (j > 0) { int pp = (j - 1) / 2; if (cs[heap[pp]].key <= cs[heap[j]].key) break; int t = heap[pp]; heap[pp] = heap[j]; heap[j] = t; j = pp; }
    }
    size_t ocap = fo_MJ.bufsz < (8u << 20) ? (8u << 20) : fo_MJ.bufsz; uint8_t *ob = fx_xmalloc(ocap); size_t ol = 0; uint64_t opos = 0, rows = 0, prev = 0; int have = 0;
    while (hn) {
        int i = heap[0]; fo_Cur *c = &cs[i]; size_t z = fx_frowbytes(k, c->key);
        if (have && c->key <= prev) fx_die("duplicate or unordered key across runs");
        prev = c->key; have = 1; rows++;
        if (ol + z > ocap) { fx_pwrite_all(ofd, ob, ol, opos); opos += ol; ol = 0; }
        memcpy(ob + ol, c->buf + c->p, z); ol += z; c->p += z;
        if (!fo_cur_fill(c, k)) { heap[0] = heap[--hn]; }
        int j = 0;
        for (;;) { int a = 2 * j + 1, b = a + 1, s = j; if (a < hn && cs[heap[a]].key < cs[heap[s]].key) s = a; if (b < hn && cs[heap[b]].key < cs[heap[s]].key) s = b; if (s == j) break; int t = heap[s]; heap[s] = heap[j]; heap[j] = t; j = s; }
    }
    if (ol) { fx_pwrite_all(ofd, ob, ol, opos); opos += ol; }
    if (close(ofd)) fx_die("seg close");
    fo_MJ.segrows[r] = rows; fo_MJ.segbytes[r] = opos;
    for (int i = 0; i < fx_nruns; i++) free(cs[i].buf);
    free(cs); free(heap); free(ob);
}
static void *fo_merge_worker(void *a) { (void)a; for (;;) { int r = __atomic_fetch_add(&fo_MJ.next, 1, __ATOMIC_RELAXED); if (r >= fo_MJ.P) break; fo_merge_range(r); } return NULL; }

/* ---------------- digest (KCD1) and layer statistics ---------------- */
static fx_KB *fo_kb;                                     /* one shared array; bucket j is touched only by its owner thread */
typedef struct { uint64_t ent_f, states, ent_u, rows, zrows; fx_W256 sumv, mass, massfull; } fo_DStat;
/* mass      = sum over the unfolded layout (one canonical mask per orbit, every last) = sum of mult x value
 * mass_full = sum over EVERY mask of the layer (orbit size 48/|stabiliser| times mass) = solve.c's "mass=" field */
static struct { int k; const uint8_t *buf; size_t *rowoff; size_t nrow; fo_DStat *st; FILE *dump; } fo_DJ;
static void *fo_digest_worker(void *arg) {
    int t = (int)(intptr_t)arg; fo_DStat *S = &fo_DJ.st[t]; int k = fo_DJ.k; uint32_t cm = 0xffffffffu; uint8_t LT[64]; uint64_t L = 0; int orb = 0;
    for (size_t r = 0; r < fo_DJ.nrow; r++) {
        const uint8_t *row = fo_DJ.buf + fo_DJ.rowoff[r]; uint64_t key; memcpy(&key, row, 8);
        uint32_t m = (uint32_t)(key >> 8); int l = (int)(key & 255), j = (int)(m % FX_NBUCKET);
        if (j % fx_NT != t) continue;
        if (m != cm) { int ns; if (!fx_canon48(m, LT, &ns)) fx_die("stored mask is not canonical"); if (fx_NG % ns) fx_die("stabiliser size"); orb = fx_NG / ns; cm = m; L = fx_lasts_of(m); if (FX_POP(m) != k) fx_die("stored mask has the wrong layer"); }
        if (LT[l] != l || !((L >> l) & 1)) fx_die("stored last is not a representative");
        unsigned fm = 0; for (uint64_t q = L; q; q &= q - 1) if (LT[__builtin_ctzll(q)] == l) fm++;
        int w = fx_rowpar(m, l), W = fx_npar[k][w]; const uint8_t *v = row + 8; int nz = 0;
        S->rows++; S->states += fm;
        uint8_t recs[33 * 512]; size_t nrec = 0;   /* n=31, published universe (b0=2,8,13,7,1): at most 413 budget slots per level, W <= 207 */
        /* other inputs: the W > 512 test on the next line */
        if (W > 512) fx_die("W > 512");
        for (int jj = 0; jj < W; jj++, v += FX_VB) {
            if (fx_viszero(v)) continue;
            nz++; int rid = fx_blist[k][fx_plist[k][w][jj]];
            uint8_t *rec = recs + 33 * nrec++; rec[0] = m; rec[1] = m >> 8; rec[2] = m >> 16; rec[3] = m >> 24; rec[4] = (uint8_t)l; rec[5] = rid & 255; rec[6] = rid >> 8;
            rec[7] = fm & 255; rec[8] = fm >> 8; memcpy(rec + 9, v, 24);
            fx_acc_add_mul(&S->sumv, v, 1); fx_acc_add_mul(&S->mass, v, (uint64_t)fm * (uint64_t)1); fx_acc_add_mul(&S->massfull, v, (uint64_t)fm * (uint64_t)orb);
        }
        if (nrec) { fx_sha_upd(&fo_kb->b[j], recs, 33 * nrec); fo_kb->cnt[j] += nrec; S->ent_f += nrec; S->ent_u += (uint64_t)fm * nrec; }
        if (!nz) S->zrows++;
    }
    return NULL;
}
static void fo_dump_chunk(int k) {   /* sequential, small n only */
    for (size_t r = 0; r < fo_DJ.nrow; r++) {
        const uint8_t *row = fo_DJ.buf + fo_DJ.rowoff[r]; uint64_t key; memcpy(&key, row, 8); uint32_t m = (uint32_t)(key >> 8); int l = (int)(key & 255);
        uint8_t LT[64]; fo_canon_lt(m, LT); uint64_t L = fx_lasts_of(m); unsigned fm = 0;
        for (uint64_t q = L; q; q &= q - 1) if (LT[__builtin_ctzll(q)] == l) fm++;
        int w = fx_rowpar(m, l), W = fx_npar[k][w]; const uint8_t *v = row + 8;
        for (int jj = 0; jj < W; jj++, v += FX_VB) {
            if (fx_viszero(v)) continue;
            int rid = fx_blist[k][fx_plist[k][w][jj]]; uint8_t rec[33];
            rec[0] = m; rec[1] = m >> 8; rec[2] = m >> 16; rec[3] = m >> 24; rec[4] = (uint8_t)l; rec[5] = rid & 255; rec[6] = rid >> 8; rec[7] = fm & 255; rec[8] = fm >> 8; memcpy(rec + 9, v, 24);
            if (fwrite(rec, 1, 33, fo_DJ.dump) != 33) fx_die("dump write");
        }
    }
}

/* ---------------- driver ---------------- */
static void fo_write_layer0(void) {
    char d[600]; fx_layer_dir(fx_scratch, 'f', 0, d, sizeof d); fx_mkdir_p(d);
    char p[600]; fx_seg_path(fx_scratch, 'f', 0, 0, p, sizeof p); FILE *f = fopen(p, "wb"); if (!f) fx_die("layer0");
    uint64_t key = (uint64_t)0 << 8 | FX_START; int W = fx_npar[0][fx_rowpar(0, FX_START)]; uint8_t *v = fx_xcalloc(W, FX_VB);
    if (W != 1 || fx_plist[0][fx_rowpar(0, FX_START)][0] != fx_bpos[0][0]) fx_die("layer 0 shape");
    v[0] = 1; fwrite(&key, 8, 1, f); fwrite(v, FX_VB, W, f); if (fclose(f)) fx_die("layer0 close"); free(v);
    fx_LayerMeta M = {0, 1, 1, 8 + (uint64_t)W * FX_VB}; fx_write_meta(&M);
}
static void fo_produce_and_merge(int k, const fx_LayerMeta *Mp, fx_LayerMeta *Mo, double *tp, double *tm, uint64_t *adds, uint64_t *checks, int *nr) {
    double t0 = fx_now();
    char d[600]; fx_rm_layer(k); fx_layer_dir(fx_scratch, 'f', k, d, sizeof d); fx_mkdir_p(d);
    /* thread buffers */
    size_t per = (fx_MEM - fx_CHUNK) / fx_NT; if (fx_MEM <= fx_CHUNK) fx_die("--mem-mb must exceed --chunk-mb");
    fo_tbs = fx_xcalloc(fx_NT, sizeof(fo_TB));
    for (int t = 0; t < fx_NT; t++) {
        fo_TB *T = &fo_tbs[t]; T->t = t; T->cap = per * 7 / 8; T->buf = fx_xmalloc(T->cap);
        T->capidx = (per / 8) / sizeof(fo_KO); if (T->capidx < 1) T->capidx = 1; T->idx = fx_xmalloc(sizeof(fo_KO) * T->capidx);
        T->wcap = (size_t)8 << 20; if (T->wcap < 8 + (size_t)fx_nb[k] * FX_VB) T->wcap = 8 + (size_t)fx_nb[k] * FX_VB; T->wbuf = fx_xmalloc(T->wcap);
        char p[600]; snprintf(p, sizeof p, "%s/f%02d/run_t%03d.bin", fx_scratch, k, t);
        T->fd = open(p, O_RDWR | O_CREAT | O_TRUNC, 0644); if (T->fd < 0) fx_die("run create");
    }
    fx_nruns = 0;
    fx_LReader R; fx_lr_open(&R, fx_scratch, 'f', Mp, fx_CHUNK); size_t valid; size_t gcap = 1 << 16; fx_Grp *g = fx_xmalloc(sizeof(fx_Grp) * gcap);
    fo_PJ.k = k;
    while (fx_lr_chunk(&R, &valid)) {
        size_t ng = 0, p = 0; uint32_t cur = 0xffffffffu;
        while (p < valid) {
            uint64_t key; memcpy(&key, R.buf + p, 8); uint32_t m = (uint32_t)(key >> 8);
            if (m != cur) { if (ng == gcap) { gcap *= 2; g = realloc(g, sizeof(fx_Grp) * gcap); if (!g) fx_die("realloc grp"); } if (ng && m < cur) fx_die("parent layer not sorted"); g[ng].c0 = m; g[ng].off = p; ng++; cur = m; }
            p += fx_frowbytes(k - 1, key); g[ng - 1].end = p;
        }
        fo_PJ.buf = R.buf; fo_PJ.g = g; fo_PJ.ng = ng; fo_PJ.next = 0;
        pthread_t th[256];
        for (int t = 0; t < fx_NT; t++) if (pthread_create(&th[t], NULL, fo_produce_worker, &fo_tbs[t])) fx_die("pthread");
        for (int t = 0; t < fx_NT; t++) pthread_join(th[t], NULL);
    }
    *adds = 0; *checks = 0;
    for (int t = 0; t < fx_NT; t++) { fo_spill(&fo_tbs[t], k); *adds += fo_tbs[t].adds; *checks += fo_tbs[t].canon_checks; free(fo_tbs[t].buf); free(fo_tbs[t].idx); free(fo_tbs[t].wbuf); fo_tbs[t].buf = NULL; }
    free(R.buf); free(g); if (R.fd >= 0) close(R.fd);
    *tp = fx_now() - t0; t0 = fx_now(); *nr = fx_nruns;
    /* key-range cuts at mask boundaries, balanced by row samples */
    size_t ns = 0; for (int i = 0; i < fx_nruns; i++) ns += fx_runs[i].nsidx;
    uint64_t *samp = fx_xmalloc(sizeof(uint64_t) * (ns + 1)); ns = 0;
    for (int i = 0; i < fx_nruns; i++) for (size_t j = 0; j < fx_runs[i].nsidx; j++) samp[ns++] = fx_runs[i].sidx[j].key >> 8 << 8;
    qsort(samp, ns, sizeof(uint64_t), fx_cmpu);
    int P = fx_NT; fo_MJ.cuts = fx_xmalloc(sizeof(uint64_t) * (P + 1)); int np = 0; fo_MJ.cuts[np++] = 0;
    for (int r = 1; r < P; r++) { uint64_t c = ns ? samp[(size_t)((double)r / P * ns)] : 0; if (c > fo_MJ.cuts[np - 1]) fo_MJ.cuts[np++] = c; }
    fo_MJ.cuts[np] = UINT64_MAX; P = np; free(samp);
    fo_MJ.k = k; fo_MJ.P = P; fo_MJ.lo = fx_xmalloc(sizeof(uint64_t) * 2 * (size_t)P * (fx_nruns ? fx_nruns : 1));
    for (int i = 0; i < fx_nruns; i++) {
        uint64_t prevoff = fx_runs[i].start;
        for (int r = 0; r < P; r++) {
            uint64_t e = (r + 1 < P) ? fo_run_lower_bound(&fx_runs[i], fo_MJ.cuts[r + 1], k) : fx_runs[i].end;
            fo_MJ.lo[(size_t)r * fx_nruns + i][0] = prevoff; fo_MJ.lo[(size_t)r * fx_nruns + i][1] = e; prevoff = e;
        }
    }
    size_t maxrow = 8 + (size_t)fx_nb[k] * FX_VB;
    size_t bs = fx_nruns ? (fx_MEM / ((size_t)P * fx_nruns + P)) : maxrow; if (bs > (4u << 20)) bs = 4u << 20;
    if (bs < 2 * maxrow) bs = 2 * maxrow;   /* the floor may exceed --mem-mb with very many runs; reported */
    fo_MJ.bufsz = bs; fo_MJ.segrows = fx_xcalloc(P, 8); fo_MJ.segbytes = fx_xcalloc(P, 8); fo_MJ.next = 0;
    {
        pthread_t th[256];
        for (int t = 0; t < fx_NT; t++) if (pthread_create(&th[t], NULL, fo_merge_worker, NULL)) fx_die("pthread");
        for (int t = 0; t < fx_NT; t++) pthread_join(th[t], NULL);
    }
    Mo->k = k; Mo->nseg = P; Mo->rows = 0; Mo->bytes = 0;
    for (int r = 0; r < P; r++) { Mo->rows += fo_MJ.segrows[r]; Mo->bytes += fo_MJ.segbytes[r]; }
    for (int t = 0; t < fx_NT; t++) { close(fo_tbs[t].fd); char p[600]; snprintf(p, sizeof p, "%s/f%02d/run_t%03d.bin", fx_scratch, k, t); unlink(p); }
    for (int i = 0; i < fx_nruns; i++) free(fx_runs[i].sidx);
    free(fo_tbs); free(fo_MJ.cuts); free(fo_MJ.lo); free(fo_MJ.segrows); free(fo_MJ.segbytes);
    *tm = fx_now() - t0;
    if ((size_t)P * fx_nruns * bs > fx_MEM) fx_logf("NOTE layer %d: merge read buffers %.1f MB exceed --mem-mb (runs %d x ranges %d x %zu B floor)\n", k, (double)P * fx_nruns * bs / 1048576.0, fx_nruns, P, bs);
}
static void fo_digest_layer(int k, const fx_LayerMeta *M, fo_DStat *tot, double *td) {
    double t0 = fx_now();
    fo_kb = fx_xmalloc(sizeof(fx_KB)); fx_kb_init(fo_kb, 'f', k);
    fo_DJ.dump = NULL;
    if (fx_DUMP) { char p[600]; snprintf(p, sizeof p, "%s/f_%02d.kcd", fx_outdir, k); fo_DJ.dump = fopen(p, "wb"); if (!fo_DJ.dump) fx_die("dump open"); }
    fo_DStat *st = fx_xcalloc(fx_NT, sizeof(fo_DStat)); fo_DJ.st = st; fo_DJ.k = k;
    fx_LReader R; fx_lr_open(&R, fx_scratch, 'f', M, fx_CHUNK); size_t valid; size_t rcap = 1 << 16; size_t *ro = fx_xmalloc(sizeof(size_t) * rcap);
    uint64_t prev = 0; int have = 0;
    while (fx_lr_chunk(&R, &valid)) {
        size_t nr = 0, p = 0;
        while (p < valid) {
            uint64_t key; memcpy(&key, R.buf + p, 8);
            if (have && key <= prev) fx_die("stored layer keys not strictly ascending");
            prev = key; have = 1;
            if (nr == rcap) { rcap *= 2; ro = realloc(ro, sizeof(size_t) * rcap); if (!ro) fx_die("realloc"); }
            ro[nr++] = p; p += fx_frowbytes(k, key);
        }
        fo_DJ.buf = R.buf; fo_DJ.rowoff = ro; fo_DJ.nrow = nr;
        pthread_t th[256];
        for (int t = 0; t < fx_NT; t++) if (pthread_create(&th[t], NULL, fo_digest_worker, (void *)(intptr_t)t)) fx_die("pthread");
        for (int t = 0; t < fx_NT; t++) pthread_join(th[t], NULL);
        if (fo_DJ.dump) fo_dump_chunk(k);
    }
    free(R.buf); free(ro); if (R.fd >= 0) close(R.fd);
    if (fo_DJ.dump && fclose(fo_DJ.dump)) fx_die("dump close");
    memset(tot, 0, sizeof *tot);
    for (int t = 0; t < fx_NT; t++) { tot->ent_f += st[t].ent_f; tot->states += st[t].states; tot->ent_u += st[t].ent_u; tot->rows += st[t].rows; tot->zrows += st[t].zrows; fx_acc_add(&tot->sumv, &st[t].sumv); fx_acc_add(&tot->mass, &st[t].mass); fx_acc_add(&tot->massfull, &st[t].massfull); }
    free(st);
    if (tot->rows != M->rows) fx_die("digest row count differs from the merge row count");
    fx_kb_close(fo_kb, fx_MAN, 'f', k, tot->ent_f, &tot->sumv);
    free(fo_kb);
    *td = fx_now() - t0;
}

int fo_main(int argc, char **argv) {
    fx_tag = "FOLDOOC"; fx_errsfx = 1; fx_KIND = 'f';
    int to = -1, haveb = 0, resume = 0; double budget = 0, reserve_gb = 0; double memmb = 1024, chunkmb = 0;
    fx_scratch[0] = fx_outdir[0] = 0; fx_n = 0;
    for (int i = 1; i < argc; i++) {
        if (!strcmp(argv[i], "--pl") && i + 1 < argc) { char *s = argv[++i]; while (*s) { if (fx_n >= 31) fx_die("too many pairs"); fx_pl[fx_n++] = (int)strtol(s, &s, 10); if (*s == ',') s++; } }
        else if (!strcmp(argv[i], "--b0") && i + 1 < argc) { char *s = argv[++i]; for (int c = 0; c < 5; c++) { fx_b0[c] = (int)strtol(s, &s, 10); if (*s == ',') s++; } haveb = 1; }
        else if (!strcmp(argv[i], "--scratch") && i + 1 < argc) snprintf(fx_scratch, sizeof fx_scratch, "%s", argv[++i]);
        else if (!strcmp(argv[i], "--out") && i + 1 < argc) snprintf(fx_outdir, sizeof fx_outdir, "%s", argv[++i]);
        else if (!strcmp(argv[i], "--to") && i + 1 < argc) to = atoi(argv[++i]);
        else if (!strcmp(argv[i], "--threads") && i + 1 < argc) fx_NT = atoi(argv[++i]);
        else if (!strcmp(argv[i], "--mem-mb") && i + 1 < argc) memmb = atof(argv[++i]);
        else if (!strcmp(argv[i], "--chunk-mb") && i + 1 < argc) chunkmb = atof(argv[++i]);
        else if (!strcmp(argv[i], "--budget-s") && i + 1 < argc) budget = atof(argv[++i]);
        else if (!strcmp(argv[i], "--reserve-gb") && i + 1 < argc) reserve_gb = atof(argv[++i]);
        else if (!strcmp(argv[i], "--dump")) fx_DUMP = 1;
        else if (!strcmp(argv[i], "--keep")) fx_KEEP = 1;
        else if (!strcmp(argv[i], "--resume")) resume = 1;
        else { fprintf(stderr, "unknown argument %s\n", argv[i]); return 2; }
    }
    if (!fx_n || !haveb || !fx_scratch[0] || !fx_outdir[0] || fx_NT < 1 || fx_NT > 256) {
        /* the usage text keeps the former program name, so that the output is byte-identical to the stand-alone program's */
        fprintf(stderr, "usage: foldooc --pl P1,..,Pn --b0 a,b,c,d,e --scratch DIR --out OUTDIR [--to K] [--threads T] [--mem-mb M] [--chunk-mb C] [--dump] [--keep] [--resume] [--budget-s S] [--reserve-gb G]\n");
        return 2;
    }
    if (to < 0 || to > fx_n) to = fx_n;
    fx_MEM = (size_t)(memmb * 1048576.0); fx_CHUNK = chunkmb > 0 ? (size_t)(chunkmb * 1048576.0) : fx_MEM / 8;
    if (fx_CHUNK < 4096) fx_CHUNK = 4096;
    { fx_SHA s; uint8_t d[32]; char hx[65]; fx_sha_init(&s); fx_sha_upd(&s, "abc", 3); fx_sha_fin(&s, d); fx_hex32(d, hx);
      if (strcmp(hx, "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad")) fx_die("sha256 self-test"); }
    fx_setup_universe();
    double T0 = fx_now();
    fx_build_maps(); fx_build_gtab(); fo_build_levels();
    fx_mkdir_p(fx_scratch); fx_mkdir_p(fx_outdir);
    char p[600]; snprintf(p, sizeof p, "%s/foldooc_log.txt", fx_outdir); fx_LOG = fopen(p, resume ? "a" : "w");
    snprintf(p, sizeof p, "%s/digests_f_ooc.txt", fx_outdir);
    int k0 = 0; fx_LayerMeta M;
    if (resume) { for (int k = to; k >= 0; k--) if (fx_read_meta(fx_scratch, 'f', k, &M)) { k0 = k; break; } }
    if (k0 == 0) {
        fx_MAN = fopen(p, "w"); if (!fx_MAN) fx_die("manifest"); fx_header(fx_MAN, "P");
        for (int k = 0; k <= fx_n; k++) fx_rm_layer(k);
        fo_write_layer0(); fx_read_meta(fx_scratch, 'f', 0, &M);
        fo_DStat st; double td; fo_digest_layer(0, &M, &st, &td);
        char ms[100], mf[100]; fx_w256_dec(&st.mass, ms); fx_w256_dec(&st.massfull, mf);
        fx_logf("FOLDOOC layer k=0: rows=%lu entries_folded=%lu states=%lu entries_unfolded=%lu mass_unfolded=%s mass_full=%s\n", (unsigned long)st.rows, (unsigned long)st.ent_f, (unsigned long)st.states, (unsigned long)st.ent_u, ms, mf);
    } else {
        fx_MAN = fopen(p, "a"); if (!fx_MAN) fx_die("manifest");
        fx_logf("FOLDOOC RESUME from complete layer k=%d (rows %lu); digest lines of layers <= %d are already in the manifest\n", k0, (unsigned long)M.rows, k0);
    }
    fx_logf("FOLDOOC n=%d threads=%d mem_mb=%.0f chunk_mb=%.1f to=%d scratch=%s\n", fx_n, fx_NT, memmb, fx_CHUNK / 1048576.0, to, fx_scratch);
    double tprev = -1;
    for (int k = k0 + 1; k <= to; k++) {
        /* --budget-s: do not START a layer whose predicted time would end past the budget. Prediction = previous
         * layer's time x (C(n,k)/C(n,k-1)) x (nb[k]/nb[k-1]) x 1.25 (at n=31 this over-predicts the stored-byte
         * growth at every layer 9..16). */
        double grow = fx_binom(fx_n, k) / fx_binom(fx_n, k - 1) * (double)fx_nb[k] / fx_nb[k - 1] * 1.25;
        { /* disk guard: layer k needs its runs plus its merged copy (about 2 x its size) next to layer k-1 */
            struct statvfs sv; double need = (double)M.bytes * grow * 2.0 + 64.0 * 1048576.0 + reserve_gb * 1e9;
            if (statvfs(fx_scratch, &sv) == 0) {
                double avail = (double)sv.f_bavail * (double)sv.f_frsize;
                if (avail < need) { fx_logf("FOLDOOC STOP before layer %d: scratch has %.2f GB free, layer needs about %.2f GB\n", k, avail / 1e9, need / 1e9); break; }
            }
        }
        if (budget > 0 && tprev >= 0) {
            double pred = tprev * grow;
            if (fx_now() - T0 + pred > budget) { fx_logf("FOLDOOC STOP before layer %d: elapsed %.0fs + predicted %.0fs > --budget-s %.0f\n", k, fx_now() - T0, pred, budget); break; }
        }
        fx_LayerMeta Mo; double tp, tm, td; uint64_t adds, checks; int nr;
        fo_produce_and_merge(k, &M, &Mo, &tp, &tm, &adds, &checks, &nr);
        fo_DStat st; fo_digest_layer(k, &Mo, &st, &td);
        fx_write_meta(&Mo);                                   /* DONE only after the digest lines are flushed */
        char ms[100], mf[100]; fx_w256_dec(&st.mass, ms); fx_w256_dec(&st.massfull, mf);
        fx_logf("FOLDOOC layer k=%d: rows=%lu zero_rows=%lu entries_folded=%lu states=%lu entries_unfolded=%lu mass_unfolded=%s mass_full=%s bytes=%lu runs=%d segs=%d adds=%lu canon_checks=%lu produce=%.2fs merge=%.2fs digest=%.2fs layer_total=%.2fs rss_peak=%.2fGB elapsed=%.1fs\n",
             k, (unsigned long)st.rows, (unsigned long)st.zrows, (unsigned long)st.ent_f, (unsigned long)st.states, (unsigned long)st.ent_u, ms, mf, (unsigned long)Mo.bytes, nr, Mo.nseg,
             (unsigned long)adds, (unsigned long)checks, tp, tm, td, tp + tm + td, fx_rss_peak_gb(), fx_now() - T0);
        if (!fx_KEEP) fx_rm_layer(k - 1);
        M = Mo; tprev = tp + tm + td;
    }
    fclose(fx_MAN);
    fx_logf("FOLDOOC DONE last_layer=%d total=%.1fs rss_peak=%.2fGB\n", M.k, fx_now() - T0, fx_rss_peak_gb());
    if (fx_LOG) fclose(fx_LOG);
    return 0;
}

/* ===== THE g AND t BUILDER, fg_ (--fold-build-gt): formerly the stand-alone program foldgt; its header comment follows ===== */
/* OUT-OF-CORE g and t steps of the independent folded builder.
 *
 * Same definitions, row keys and KCD1 digest records as the in-memory prototype builder; the 192-bit, group,
 * budget-level, layer-store and run/merge code was first copied from the f builder above (the out-of-core f step) and
 * changed where g and t need it; the parts the two builders share are now in the fx_ block. The SHA-256 is the shared
 * fx_ code of this file, not a copy from the prototype. Shares no code with solve.c.
 *
 *   foldgt --kind g --pl P1,..,Pn --b0 a,b,c,d,e --scratch DIR --out OUTDIR [--gall] [--to K] [--threads T]
 *          [--mem-mb M] [--chunk-mb C] [--dump] [--keep] [--resume] [--budget-s S] [--reserve-gb G]
 *   foldgt --kind t ... --f-scratch FDIR     (FDIR = a foldooc --keep scratch directory holding f layers 0..n)
 *
 * g and t are built from the end: layer n first, then n-1, ..., down to --to (default 0).
 *
 * Fold: the g and t recurrences read only the remaining pair set, `last` and the
 * remaining budget, so they are invariant under all 384 pair-preserving cube isometries that are applicable (map the
 * remaining set into the universe, i.e. away from the anchor pair). A row is one class key: the canonical placed mask m
 * (smallest image of m under the applicable maps) and a representative last l (smallest image of l over the maps
 * fixing m), kept only if the class has a genuine member (one whose last is in a placed universe pair; layer 0: the
 * start). Values are on the row's slots in ascending rid order, 192-bit little-endian, zeros included:
 *   g : u64 key = m << 8 | l ; NS x 24-byte values      NS = reachable-parity slots (default) or every slot (--gall)
 *   t : u64 key = m << 8 | l ; NS x 24-byte values ; NS x u32 marks      (parity slots only)
 * A t mark is the number of unfolded f states (48-canonical mask, every genuine last) of the class with f > 0 at that
 * rid; t is stored on marked slots only (t = 0 elsewhere) and only rows with a mark are stored.
 *
 * The push rule that makes the store simple. A target row (m, l) at layer k reads the states (m+u, x) of layer k+1,
 * one for every remaining pair u and each of its two exits x (entering hexagram e = mate(x)). Every such state lies in
 * exactly one class of layer k+1. So the builder streams layer k+1 by canonical mask M, and for every pair u that can
 * hold a last of M (each placed universe pair of M; also the anchor pair and, n < 31, each pair outside the universe:
 * a last there represents genuine states that an anchor-moving map sends into a universe pair), every applicable map
 * h (one sending the target's remaining set, the remaining set of M plus u, into the universe) that gives the
 * smallest image m' of the target's placed mask, and each exit x of u, emits ONE record:
 *   key (m' << 8 | e'), e' = h(mate x) ; payload = the values of the source row (M, LT_M[x]).
 * Copies of the same state inside one M group are dropped (they are one state; checked to carry the same row). A
 * repeated key anywhere else is fatal. The merge then groups records by target mask m' and checks that m' received
 * exactly the 2|R| records e' in R(m') (g) or every record a marked slot needs (t), then computes every row of m':
 *   g(m,l,b) = sum over e' of src_e'[next(b, class(l, e'))]        t(m,l,b) = 1 + the same sum, on marked slots only.
 * t's marks come from f layer k the same way: every f row (48-canonical C, l) is pushed to its 384 class with key
 * (m << 8 | 64 + l^) and the f key as a second key word, and summed per class in the merge (a repeated pair is fatal).
 *
 * Layer k: produce (stream layer k+1 [and f layer k for t] -> sorted runs on local disk) -> merge (P key ranges cut
 * at mask boundaries, rows computed per target mask) -> digest (KCD1, one read, buckets hashed in parallel; also checks
 * canonical masks, representative lasts, ascending keys, row counts; counts unfolded states, entries and masses).
 * g also counts the canonical masks of the layer by direct enumeration and requires the merge to have produced every
 * one (except with --no-count, which skips this count). --mem-mb sizes the buffers (chunk, per-thread and merge read
 * buffers); it is not a hard limit on the process. --resume restarts after the lowest complete layer (DONE written
 * after digest).
 */
#define FG_MKB 4
static const int fg_codd[5] = {1, 0, 1, 0, 0};   /* classes 0 and 2 (distances 1 and 3) flip the budget parity */
static int fg_GALL = 0;


/* ---------------- the symmetry group, from its definition (the same enumeration as the f builder) ----------------
 * hmap[0..383]: every Hamming isometry of the 6-cube that maps King Wen pairs to pairs. gm[0..47]: those fixing 0.
 * rtab: action of map i on a REMAINING set of universe pairs (BADBIT if a pair leaves the universe: map not applicable).
 * gtab: action of the 48 on a PLACED set (the universe is closed under the 48). */
static uint64_t fg_pre[384], fg_pre0[384]; static int8_t fg_pimg[384][32];   /* pimg: universe index of the image of pair p (any of the 32), -1 if outside */
static void fg_build_group(void) {
    fx_build_maps(); fx_build_rtab();
    for (int i = 0; i < fx_nmap; i++) {
        for (int q = 0; q < 32; q++) fg_pimg[i][q] = (int8_t)fx_uidx[fx_pairof[fx_hmap[i][KW[2 * q]]]];
        fg_pre[i] = fg_pre0[i] = 0;
        for (int l = 0; l < 64; l++) { if (fx_uidx[fx_pairof[fx_hmap[i][l]]] >= 0) fg_pre[i] |= 1ULL << l; if (fx_hmap[i][l] == FX_START) fg_pre0[i] |= 1ULL << l; }
    }
    fx_build_gtab();
}
/* canonical form of the target of a source state whose last lies in pair q (q not remaining): the remaining set of
 * the target is R + q, which may contain the anchor pair (or, n < 31, a pair outside the universe); the maps that
 * count are those sending R + q into the universe. Returns the canonical target placed mask and the maps reaching it. */
static uint32_t fg_canon384_Rq(uint32_t R, int q, uint16_t *maps, int *nm) {
    uint32_t best = 0xffffffffu; int c = 0;
    for (int i = 0; i < fx_nmap; i++) {
        int v = fg_pimg[i][q]; if (v < 0) continue;
        uint32_t x = fx_rapply(i, R); if (x & FX_BADBIT) continue;
        uint32_t im = fx_FULL ^ (x | (1u << v));
        if (im < best) { best = im; c = 0; }
        if (im == best) { maps[c] = (uint16_t)i; c++; }
    }
    if (nm) *nm = c;
    return best;
}
static inline uint64_t fg_hex_of(uint32_t s) { uint64_t r = 0; for (uint32_t q = s; q; q &= q - 1) { int w = __builtin_ctz(q); r |= (1ULL << fx_pa[w]) | (1ULL << fx_pb[w]); } return r; }
/* 384 on remaining sets: the canonical form of any placed mask m (smallest image) and the maps that reach it */
static uint32_t fg_canon384_full(uint32_t m, uint16_t *maps, int *nm) {
    uint32_t R = fx_FULL ^ m, best = 0xffffffffu; int c = 0;
    for (int i = 0; i < fx_nmap; i++) {
        uint32_t x = fx_rapply(i, R); if (x & FX_BADBIT) continue;
        uint32_t im = fx_FULL ^ x;
        if (im < best) { best = im; c = 0; }
        if (im == best) { if (maps) maps[c] = (uint16_t)i; c++; }
    }
    if (best == 0xffffffffu) fx_die("no applicable map");
    if (nm) *nm = c;
    return best;
}
/* 1 iff placed mask m is canonical under the 384. Then LT[l] = smallest image of l over the maps fixing m, and rep =
 * the representative lasts that are rows: l not in a remaining pair and some applicable map sends (m, l) to a genuine
 * state (layer >= 1: last in a universe pair; layer 0: the start) -- the same rule as the in-memory prototype builder. */
typedef struct { uint8_t LT[64]; uint64_t rep; int nstab; } fg_Canon;
static int fg_canon384_rows(uint32_t m, fg_Canon *C) {
    uint32_t R = fx_FULL ^ m; uint16_t st[384]; int ns = 0, k = FX_POP(m); uint64_t gen = 0;
    for (int i = 0; i < fx_nmap; i++) {
        uint32_t x = fx_rapply(i, R); if (x & FX_BADBIT) continue;
        uint32_t im = fx_FULL ^ x; if (im < m) return 0;
        if (im == m) st[ns++] = (uint16_t)i;
        gen |= k ? fg_pre[i] : fg_pre0[i];
    }
    if (!ns) fx_die("identity not applicable");
    memset(C->LT, 255, 64);
    for (int s = 0; s < ns; s++) { const uint8_t *h = fx_hmap[st[s]]; for (int l = 0; l < 64; l++) if (h[l] < C->LT[l]) C->LT[l] = h[l]; }
    uint64_t inR = fg_hex_of(R), rep = 0;
    for (int l = 0; l < 64; l++) if (!((inR >> l) & 1) && ((gen >> l) & 1)) rep |= 1ULL << C->LT[l];
    C->rep = rep; C->nstab = ns;
    return 1;
}
/* multiplicity of every row of canonical m, in the unfolded layout (one 48-canonical mask per 48-orbit, every
 * genuine last): mult[l] = how many such states the class (m, l) contains; multfull[l] = the same weighted by the 48-orbit
 * size of each state's mask (= states over EVERY mask of the layer). Computed from the mask alone (no f needed). */
static void fg_gmult_of(uint32_t m, const fg_Canon *C, uint32_t mult[64], uint64_t multfull[64]) {
    uint32_t R = fx_FULL ^ m; uint64_t pr[384]; int np = 0;
    for (int i = 0; i < fx_nmap; i++) { uint32_t x = fx_rapply(i, R); if (x & FX_BADBIT) continue; pr[np++] = (uint64_t)(fx_FULL ^ x) << 16 | (uint64_t)i; }
    qsort(pr, np, 8, fx_cmpu);
    memset(mult, 0, 4 * 64); memset(multfull, 0, 8 * 64);
    for (int a = 0; a < np; a++) {
        if (a && (pr[a] >> 16) == (pr[a - 1] >> 16)) continue;
        uint32_t Mi = (uint32_t)(pr[a] >> 16); int i = (int)(pr[a] & 0xffff), ns;
        if (!fx_canon48(Mi, NULL, &ns)) continue;
        if (fx_NG % ns) fx_die("stabiliser size");
        for (uint64_t q = fx_lasts_of(Mi); q; q &= q - 1) {
            int l = fx_hinv[i][__builtin_ctzll(q)], r = C->LT[l];
            if (!((C->rep >> r) & 1)) fx_die("unfolded state outside the row set");
            mult[r]++; multfull[r] += (uint64_t)(fx_NG / ns);
        }
    }
}

/* ---------------- budget levels (the shared fx_ block) + the g/t step's next-level maps and slot lists ---------------- */
static int *fg_bnxt[33];
static int fg_NS[33][2], *fg_SL[33][2];            /* slots of a row: parity list (default) or every budget vector (--gall) */
static int *fg_nxm[33][2][5];                   /* level s, row parity w, class c: slot j -> slot of the child row (level s+1), -1 */
static void fg_build_levels(void) {
    fx_build_levels_base();
    for (int s = 0; s <= fx_n; s++) {
        fg_bnxt[s] = fx_xmalloc(sizeof(int) * (fx_nb[s] + 1) * 5);
        for (int b = 0; b < fx_nb[s]; b++) { int B = fx_blist[s][b]; for (int c = 0; c < 5; c++) fg_bnxt[s][b * 5 + c] = (s < fx_n && fx_digit(B, c) < fx_b0[c]) ? fx_bpos[s + 1][B + fx_rad[c]] : -1; }
        int *all = fx_xmalloc(sizeof(int) * (fx_nb[s] + 1)); for (int b = 0; b < fx_nb[s]; b++) all[b] = b;
        for (int w = 0; w < 2; w++) { if (fg_GALL) { fg_SL[s][w] = all; fg_NS[s][w] = fx_nb[s]; } else { fg_SL[s][w] = fx_plist[s][w]; fg_NS[s][w] = fx_npar[s][w]; } }
    }
    for (int s = 0; s < fx_n; s++) for (int w = 0; w < 2; w++) for (int c = 0; c < 5; c++) {
        int *xm = fg_nxm[s][w][c] = fx_xmalloc(sizeof(int) * (fg_NS[s][w] + 1)), w2 = w ^ fg_codd[c];
        for (int j = 0; j < fg_NS[s][w]; j++) {
            int b = fg_SL[s][w][j], y = fg_bnxt[s][b * 5 + c];
            if (y < 0) { xm[j] = -1; continue; }
            if (fx_bodd[s + 1][y] != (fx_bodd[s][b] ^ fg_codd[c])) fx_die("parity rule of the budget lattice violated");
            if (fg_GALL) xm[j] = y;
            else { if (fx_bodd[s + 1][y] != w2) fx_die("child slot parity"); xm[j] = fx_ppos[s + 1][y]; }
        }
    }
}
static inline int fg_rpar(uint64_t key) { return fx_rowpar((uint32_t)(key >> 8), (int)(key & 255)); }
static inline size_t fg_rowbytes(int k, uint64_t key) { return 8 + (size_t)fg_NS[k][fg_rpar(key)] * (fx_KIND == 't' ? FX_VB + FG_MKB : FX_VB); }
/* records of a target layer kt: 16-byte header (key1, key2); tag = key1 & 255 < 64: a source row of layer kt+1 entered
 * through hexagram tag; tag 64..127: t marks of row (m, tag-64) of layer kt */
static inline int fg_src_par(uint64_t k1) {
    uint32_t m = (uint32_t)(k1 >> 8); int e = (int)(k1 & 255), u = fx_uidx[fx_pairof[e]];
    if (u < 0 || ((m >> u) & 1)) fx_die("source record names a pair outside the remaining set");
    return fx_rowpar(m | (1u << u), fx_mate[e]);
}
static inline size_t fg_recbytes(int kt, uint64_t k1) {
    int tag = (int)(k1 & 255);
    if (tag < 64) return 16 + (size_t)fg_NS[kt + 1][fg_src_par(k1)] * FX_VB;
    if (tag >= 128) fx_die("bad record tag");
    return 16 + (size_t)fg_NS[kt][fx_rowpar((uint32_t)(k1 >> 8), tag - 64)] * FG_MKB;
}

static char fg_fscratch[512];   /* t: a --fold-build-f --keep scratch directory holding f layers 0..n */

/* ---------------- runs (records sorted by (key1, key2)) ---------------- */
typedef struct { uint64_t k1, k2, off; uint32_t len; } fg_KO;
typedef struct { uint64_t k1; uint8_t lh; uint8_t pad[7]; } fg_Cand;
typedef struct {
    int t, fd; uint64_t fpos; uint8_t *buf; size_t cap, used; fg_KO *idx; size_t nidx, capidx;
    uint64_t recs, dropped, canon_calls; uint8_t *wbuf; size_t wcap; fg_Cand *cand; size_t ccap;
} fg_TB;
static int fg_cmpko(const void *a, const void *b) {
    const fg_KO *x = a, *y = b; if (x->k1 != y->k1) return x->k1 < y->k1 ? -1 : 1; return x->k2 < y->k2 ? -1 : x->k2 > y->k2;
}
static void fg_spill(fg_TB *T) {
    if (!T->nidx) return;
    qsort(T->idx, T->nidx, sizeof(fg_KO), fg_cmpko);
    fx_Run R; memset(&R, 0, sizeof R); R.fd = T->fd; R.start = T->fpos; R.rows = T->nidx;
    R.nsidx = (T->nidx + FX_SIDX - 1) / FX_SIDX; R.sidx = fx_xmalloc(sizeof(fx_SK) * R.nsidx);
    size_t wl = 0; uint64_t off = T->fpos;
    for (size_t i = 0; i < T->nidx; i++) {
        size_t z = T->idx[i].len;
        if (i % FX_SIDX == 0) { R.sidx[i / FX_SIDX].key = T->idx[i].k1; R.sidx[i / FX_SIDX].off = off + wl; }
        if (i && T->idx[i].k1 == T->idx[i - 1].k1 && T->idx[i].k2 == T->idx[i - 1].k2) fx_die("repeated key inside one run");
        if (wl + z > T->wcap) { fx_pwrite_all(T->fd, T->wbuf, wl, off); off += wl; wl = 0; }
        if (z > T->wcap) fx_die("record larger than write buffer");
        memcpy(T->wbuf + wl, T->buf + T->idx[i].off, z); wl += z;
    }
    if (wl) { fx_pwrite_all(T->fd, T->wbuf, wl, off); off += wl; }
    R.end = off; T->fpos = off;
    pthread_mutex_lock(&fx_runmu);
    if (fx_nruns == fx_capruns) { fx_capruns = fx_capruns ? 2 * fx_capruns : 64; fx_runs = realloc(fx_runs, sizeof(fx_Run) * fx_capruns); if (!fx_runs) fx_die("realloc runs"); }
    fx_runs[fx_nruns++] = R;
    pthread_mutex_unlock(&fx_runmu);
    T->used = 0; T->nidx = 0;
}
static uint8_t *fg_tb_put(fg_TB *T, size_t z, uint64_t k1, uint64_t k2) {
    if (T->used + z > T->cap || T->nidx == T->capidx) fg_spill(T);
    if (z > T->cap) fx_die("thread buffer smaller than one record: raise --mem-mb");
    uint8_t *r = T->buf + T->used; memcpy(r, &k1, 8); memcpy(r + 8, &k2, 8);
    T->idx[T->nidx].k1 = k1; T->idx[T->nidx].k2 = k2; T->idx[T->nidx].off = T->used; T->idx[T->nidx].len = (uint32_t)z; T->nidx++;
    T->used += z; T->recs++;
    return r + 16;
}

/* ---------------- produce ---------------- */
static struct { int k, phase; const uint8_t *buf; fx_Grp *g; size_t ng; volatile size_t next; } fg_PJ;   /* phase 0: sources, 1: f marks */
static fg_TB *fg_tbs;
static int fg_cmpcand(const void *a, const void *b) { uint64_t x = ((const fg_Cand *)a)->k1, y = ((const fg_Cand *)b)->k1; return x < y ? -1 : x > y; }
/* one canonical source mask M of layer k+1 -> one record per distinct state (m'+u', mate e') whose target m' is canonical */
static void fg_produce_src(fg_TB *T, const fx_Grp *G) {
    int kt = fg_PJ.k, ks = kt + 1; uint32_t M = G->c0; fg_Canon CM;
    if (!fg_canon384_rows(M, &CM)) fx_die("source mask is not canonical");
    if (FX_POP(M) != ks) fx_die("source mask has the wrong layer");
    const uint8_t *prow[64]; memset(prow, 0, sizeof prow);
    for (size_t p = G->off; p < G->end;) {
        uint64_t key; memcpy(&key, fg_PJ.buf + p, 8); int l = (int)(key & 255);
        if (!((CM.rep >> l) & 1)) fx_die("source row last is not a representative");
        prow[l] = fg_PJ.buf + p + 8; p += fg_rowbytes(ks, key);
    }
    /* every pair q holding a possible last of M: the placed universe pairs, the anchor pair and (n < 31) the pairs
     * outside the universe. A last in the anchor pair is the representative of genuine states whose last an
     * anchor-moving map sends into a universe pair, so those classes are sources too. */
    size_t nc = 0; uint16_t maps[384]; uint32_t R = fx_FULL ^ M;
    for (int q = 0; q < 32; q++) {
        if (fx_uidx[q] >= 0 && !((M >> fx_uidx[q]) & 1)) continue;          /* a remaining pair: no last there */
        int nm; uint32_t mc = fg_canon384_Rq(R, q, maps, &nm); T->canon_calls++;
        if (!nm) continue;                                             /* no map moves pair q into the universe */
        for (int a = 0; a < nm; a++) for (int o = 0; o < 2; o++) {
            int x = KW[2 * q + o], lh = CM.LT[x];
            if (!prow[lh]) { if (fx_KIND == 'g') fx_die("g source row missing"); continue; }   /* t: unmarked class, not stored */
            int xp = fx_hmap[maps[a]][x], ep = fx_mate[xp];
            if (nc == T->ccap) fx_die("candidate buffer");
            T->cand[nc].k1 = (uint64_t)mc << 8 | (uint64_t)ep; T->cand[nc].lh = (uint8_t)lh; nc++;
        }
    }
    qsort(T->cand, nc, sizeof(fg_Cand), fg_cmpcand);
    for (size_t i = 0; i < nc; i++) {
        if (i && T->cand[i].k1 == T->cand[i - 1].k1) { if (T->cand[i].lh != T->cand[i - 1].lh) fx_die("one state reached through two different source rows"); T->dropped++; continue; }
        uint64_t k1 = T->cand[i].k1; int lh = T->cand[i].lh, w = fg_src_par(k1);
        if (w != fx_rowpar(M, lh)) fx_die("source row parity differs from its image's");
        size_t W = (size_t)fg_NS[ks][w];
        uint8_t *pay = fg_tb_put(T, 16 + W * FX_VB, k1, 0);
        memcpy(pay, prow[lh], W * FX_VB);
    }
}
/* one 48-canonical f mask C of layer k -> one mark record per f row with any f > 0 */
static void fg_produce_marks(fg_TB *T, const fx_Grp *G) {
    int k = fg_PJ.k; uint32_t C = G->c0; uint8_t LT48[64]; int ns;
    if (!fx_canon48(C, LT48, &ns)) fx_die("f mask is not canonical");
    unsigned fm[64]; memset(fm, 0, sizeof fm);
    for (uint64_t q = fx_lasts_of(C); q; q &= q - 1) fm[LT48[__builtin_ctzll(q)]]++;
    uint16_t maps[384]; int nm; uint32_t m = fg_canon384_full(C, maps, &nm); fg_Canon Cm; T->canon_calls++;
    if (!fg_canon384_rows(m, &Cm)) fx_die("canonical form is not canonical");
    for (size_t p = G->off; p < G->end;) {
        uint64_t key; memcpy(&key, fg_PJ.buf + p, 8); int l = (int)(key & 255), w = fg_rpar(key), W = fx_npar[k][w];
        const uint8_t *v = fg_PJ.buf + p + 8; p += fx_frowbytes(k, key);
        if (LT48[l] != l || !fm[l]) fx_die("f row last is not a representative");
        int any = 0; for (int j = 0; j < W && !any; j++) if (!fx_viszero(v + (size_t)j * FX_VB)) any = 1;
        if (!any) continue;
        int lh = Cm.LT[fx_hmap[maps[0]][l]];
        if (!((Cm.rep >> lh) & 1)) fx_die("f state's class is not a row");
        if (fx_rowpar(m, lh) != w) fx_die("f row parity differs from its class's");
        uint8_t *pay = fg_tb_put(T, 16 + (size_t)W * FG_MKB, (uint64_t)m << 8 | (uint64_t)(64 + lh), key);
        for (int j = 0; j < W; j++) { uint32_t c = fx_viszero(v + (size_t)j * FX_VB) ? 0 : fm[l]; memcpy(pay + 4 * j, &c, 4); }
    }
}
static void *fg_produce_worker(void *arg) {
    fg_TB *T = arg;
    for (;;) {
        size_t i = __atomic_fetch_add(&fg_PJ.next, 1, __ATOMIC_RELAXED);
        if (i >= fg_PJ.ng) break;
        if (fg_PJ.phase == 0) fg_produce_src(T, &fg_PJ.g[i]); else fg_produce_marks(T, &fg_PJ.g[i]);
    }
    return NULL;
}
static void fg_produce_from(const char *base, char kind, const fx_LayerMeta *Mp, int phase) {
    fx_LReader R; fx_lr_open(&R, base, kind, Mp, fx_CHUNK); size_t valid; size_t gcap = 1 << 16; fx_Grp *g = fx_xmalloc(sizeof(fx_Grp) * gcap);
    fg_PJ.phase = phase;
    while (fx_lr_chunk(&R, &valid)) {
        size_t ng = 0, p = 0; uint32_t cur = 0xffffffffu;
        while (p < valid) {
            uint64_t key; memcpy(&key, R.buf + p, 8); uint32_t m = (uint32_t)(key >> 8);
            if (m != cur) { if (ng == gcap) { gcap *= 2; g = realloc(g, sizeof(fx_Grp) * gcap); if (!g) fx_die("realloc grp"); } if (ng && m < cur) fx_die("input layer not sorted"); g[ng].c0 = m; g[ng].off = p; ng++; cur = m; }
            p += fx_lrow(&R, key); g[ng - 1].end = p;
        }
        fg_PJ.buf = R.buf; fg_PJ.g = g; fg_PJ.ng = ng; fg_PJ.next = 0;
        pthread_t th[256];
        for (int t = 0; t < fx_NT; t++) if (pthread_create(&th[t], NULL, fg_produce_worker, &fg_tbs[t])) fx_die("pthread");
        for (int t = 0; t < fx_NT; t++) pthread_join(th[t], NULL);
    }
    free(R.buf); free(g); if (R.fd >= 0) close(R.fd);
}

/* ---------------- merge by key ranges; rows computed per target mask ---------------- */
typedef struct { int fd; uint64_t pos, end; uint8_t *buf; size_t cap, len, p; uint64_t k1, k2; } fg_Cur;
static int fg_cur_fill(fg_Cur *c, int k) {
    if (c->pos >= c->end && c->p >= c->len) return 0;
    for (;;) {
        if (c->p + 16 <= c->len) { uint64_t k1; memcpy(&k1, c->buf + c->p, 8); size_t z = fg_recbytes(k, k1); if (c->p + z <= c->len) { c->k1 = k1; memcpy(&c->k2, c->buf + c->p + 8, 8); return 1; } }
        if (c->pos >= c->end) { if (c->p != c->len) fx_die("truncated run"); return 0; }
        memmove(c->buf, c->buf + c->p, c->len - c->p); c->len -= c->p; c->p = 0;
        size_t want = c->cap - c->len; if (want > c->end - c->pos) want = (size_t)(c->end - c->pos);
        if (!want) fx_die("merge buffer smaller than one record");
        fx_pread_all(c->fd, c->buf + c->len, want, c->pos); c->pos += want; c->len += want;
    }
}
static inline int fg_curlt(const fg_Cur *a, const fg_Cur *b) { return a->k1 < b->k1 || (a->k1 == b->k1 && a->k2 < b->k2); }
static struct { int k, P; uint64_t *cuts; uint64_t (*lo)[2]; size_t bufsz; uint64_t *segrows, *segbytes, *seggroups, *segadds, *segtst; fx_W256 *segtmf; volatile int next; } fg_MJ;
static uint64_t fg_run_lower_bound(const fx_Run *R, uint64_t key, int k) {   /* offset of the first record with key1 >= key */
    if (key == 0) return R->start;
    size_t a = 0, b = R->nsidx;
    while (a < b) { size_t m = (a + b) / 2; if (R->sidx[m].key < key) a = m + 1; else b = m; }
    if (a == 0) return R->start;
    uint64_t off = R->sidx[a - 1].off;
    for (;;) {
        if (off >= R->end) return R->end;
        uint64_t kk; fx_pread_all(R->fd, &kk, 8, off);
        if (kk >= key) return off;
        off += fg_recbytes(k, kk);
    }
}
typedef struct {
    int k, ofd; uint8_t *gb; size_t gcap, glen; size_t *goff; uint64_t *gk1; size_t gn, gncap;
    uint8_t *ob; size_t ocap, ol; uint64_t opos, rows, groups, adds; uint8_t *rowbuf; uint32_t *mk;
    uint64_t *wt, tst; fx_W256 tmf;   /* t only: orbit-weighted marks per slot; states and orbit-weighted mass in solve.c's units */
} fg_MX;
static void fg_mx_write(fg_MX *X, const uint8_t *p, size_t z) {
    if (X->ol + z > X->ocap) { fx_pwrite_all(X->ofd, X->ob, X->ol, X->opos); X->opos += X->ol; X->ol = 0; }
    if (z > X->ocap) fx_die("row larger than output buffer");
    memcpy(X->ob + X->ol, p, z); X->ol += z; X->rows++;
}
static int fg_MAXNS;
static void fg_process_group(fg_MX *X, uint32_t m) {
    int k = X->k; fg_Canon C; X->groups++;
    if (!fg_canon384_rows(m, &C)) fx_die("target mask is not canonical");
    if (FX_POP(m) != k) fx_die("target mask has the wrong layer");
    uint32_t R = fx_FULL ^ m; uint64_t E = fg_hex_of(R), seen = 0, marked = 0;
    const uint8_t *src[64]; int srcw[64]; memset(src, 0, sizeof src);
    uint32_t *mk = X->mk;
    for (size_t r = 0; r < X->gn; r++) {
        uint64_t k1 = X->gk1[r]; int tag = (int)(k1 & 255); const uint8_t *pay = X->gb + X->goff[r] + 16;
        if (tag < 64) {
            if (!((E >> tag) & 1)) fx_die("source record entering through a placed or foreign hexagram");
            if ((seen >> tag) & 1) fx_die("repeated source record");
            seen |= 1ULL << tag; src[tag] = pay; srcw[tag] = fg_src_par(k1);
        } else {
            int l = tag - 64, w = fx_rowpar(m, l), W = fg_NS[k][w];
            if (!((C.rep >> l) & 1)) fx_die("mark record for a last that is not a row");
            if (!((marked >> l) & 1)) { memset(mk + (size_t)l * fg_MAXNS, 0, sizeof(uint32_t) * W); memset(X->wt + (size_t)l * fg_MAXNS, 0, sizeof(uint64_t) * W); marked |= 1ULL << l; }
            /* the record's second key word is the f key (C << 8 | l_f) of the 48-canonical f mask C it came from; solve.c
             * weights each 48-canonical entry by the 48-orbit size of its mask (NG / |stab C|), as gmult_of does for g */
            uint64_t fk; memcpy(&fk, X->gb + X->goff[r] + 8, 8); int fns; uint32_t cmax = 0;
            if (!fx_canon48((uint32_t)(fk >> 8), NULL, &fns) || !fns || fx_NG % fns) fx_die("t mark record from a non-canonical f mask");
            for (int j = 0; j < W; j++) { uint32_t c; memcpy(&c, pay + 4 * j, 4); mk[(size_t)l * fg_MAXNS + j] += c; X->wt[(size_t)l * fg_MAXNS + j] += (uint64_t)c * (uint64_t)(fx_NG / fns); if (c > cmax) cmax = c; }
            X->tst += cmax;   /* the f row (C, l_f) stands for cmax = fm[l_f] unfolded states, each with an f > 0 slot */
        }
    }
    if (fx_KIND == 'g' && seen != E) { fprintf(stderr, "FOLDGT target mask 0x%x layer %d: expected entering hexagrams %016llx, received %016llx\n", m, k, (unsigned long long)E, (unsigned long long)seen); fx_die("target mask did not receive every source record (2 per remaining pair)"); }
    if (fx_KIND == 't' && !marked) return;                     /* no f > 0 state in any class of this mask */
    uint64_t rowset = (fx_KIND == 'g') ? C.rep : marked;
    for (uint64_t q = rowset; q; q &= q - 1) {
        int l = __builtin_ctzll(q), w = fx_rowpar(m, l), W = fg_NS[k][w];
        uint64_t key = (uint64_t)m << 8 | (uint64_t)l; uint8_t *row = X->rowbuf; memcpy(row, &key, 8);
        uint8_t *vals = row + 8; memset(vals, 0, (size_t)W * FX_VB);
        const uint32_t *ml = mk + (size_t)l * fg_MAXNS;
        if (fx_KIND == 't') for (int j = 0; j < W; j++) { if (!ml[j]) continue; if (ml[j] > 65535) fx_die("t mark above 65535"); vals[(size_t)j * FX_VB] = 1; }
        for (uint64_t qe = E; qe; qe &= qe - 1) {
            int e = __builtin_ctzll(qe), c = fx_cls_of[FX_POP(l ^ e)];
            if (c < 0) continue;
            if (!src[e]) { if (fx_KIND == 'g') fx_die("missing source"); }
            else if (srcw[e] != (w ^ fg_codd[c])) fx_die("child row parity differs from the class rule");
            const int *xm = fg_nxm[k][w][c];
            for (int j = 0; j < W; j++) {
                int y = xm[j]; if (y < 0) continue;
                if (fx_KIND == 't') {
                    if (!ml[j]) continue;
                    if (!src[e] || fx_viszero(src[e] + (size_t)y * FX_VB)) fx_die("t child of a marked state is not marked");
                }
                fx_vadd(vals + (size_t)j * FX_VB, src[e] + (size_t)y * FX_VB); X->adds++;
            }
        }
        size_t z = 8 + (size_t)W * FX_VB;
        if (fx_KIND == 't') {
            const uint64_t *wl = X->wt + (size_t)l * fg_MAXNS;
            for (int j = 0; j < W; j++) { if (!ml[j] != !wl[j]) fx_die("t orbit weight and mark disagree"); if (ml[j]) fx_acc_add_mul(&X->tmf, vals + (size_t)j * FX_VB, wl[j]); }
            memcpy(row + z, ml, (size_t)W * FG_MKB); z += (size_t)W * FG_MKB;
        }
        fg_mx_write(X, row, z);
    }
}
static void fg_merge_range(int r) {
    int k = fg_MJ.k; char p[600]; fx_seg_path(fx_scratch, fx_KIND, k, r, p, sizeof p);
    fg_MX X; memset(&X, 0, sizeof X); X.k = k;
    X.ofd = open(p, O_WRONLY | O_CREAT | O_TRUNC, 0644); if (X.ofd < 0) fx_die("seg create");
    fg_Cur *cs = fx_xcalloc(fx_nruns, sizeof(fg_Cur)); int *heap = fx_xmalloc(sizeof(int) * (fx_nruns + 1)); int hn = 0;
    for (int i = 0; i < fx_nruns; i++) {
        fg_Cur *c = &cs[i]; c->fd = fx_runs[i].fd; c->pos = fg_MJ.lo[(size_t)r * fx_nruns + i][0]; c->end = fg_MJ.lo[(size_t)r * fx_nruns + i][1];
        c->cap = fg_MJ.bufsz; c->buf = NULL; c->len = c->p = 0;
        if (c->pos >= c->end) continue;
        c->buf = fx_xmalloc(c->cap);
        if (!fg_cur_fill(c, k)) continue;
        int j = hn++; heap[j] = i;
        while (j > 0) { int pp = (j - 1) / 2; if (!fg_curlt(&cs[heap[j]], &cs[heap[pp]])) break; int t = heap[pp]; heap[pp] = heap[j]; heap[j] = t; j = pp; }
    }
    X.ocap = fg_MJ.bufsz < (8u << 20) ? (8u << 20) : fg_MJ.bufsz; X.ob = fx_xmalloc(X.ocap);
    X.rowbuf = fx_xmalloc(8 + (size_t)fg_MAXNS * (FX_VB + FG_MKB)); X.mk = fx_xmalloc(sizeof(uint32_t) * 64 * (size_t)fg_MAXNS); X.wt = fx_xmalloc(sizeof(uint64_t) * 64 * (size_t)fg_MAXNS);
    X.gcap = 1 << 20; X.gb = fx_xmalloc(X.gcap); X.gncap = 256; X.goff = fx_xmalloc(sizeof(size_t) * X.gncap); X.gk1 = fx_xmalloc(8 * X.gncap);
    uint64_t pk1 = 0, pk2 = 0; int have = 0; uint32_t gm_ = 0;
    while (hn) {
        int i = heap[0]; fg_Cur *c = &cs[i]; size_t z = fg_recbytes(k, c->k1);
        if (have && (c->k1 < pk1 || (c->k1 == pk1 && c->k2 <= pk2))) fx_die("repeated or unordered key across runs");
        uint32_t m = (uint32_t)(c->k1 >> 8);
        if (have && m != gm_) { fg_process_group(&X, gm_); X.gn = 0; X.glen = 0; }
        gm_ = m; pk1 = c->k1; pk2 = c->k2; have = 1;
        if (X.glen + z > X.gcap) { while (X.glen + z > X.gcap) X.gcap *= 2; X.gb = realloc(X.gb, X.gcap); if (!X.gb) fx_die("realloc group"); }
        if (X.gn == X.gncap) { X.gncap *= 2; X.goff = realloc(X.goff, sizeof(size_t) * X.gncap); X.gk1 = realloc(X.gk1, 8 * X.gncap); if (!X.goff || !X.gk1) fx_die("realloc group idx"); }
        memcpy(X.gb + X.glen, c->buf + c->p, z); X.goff[X.gn] = X.glen; X.gk1[X.gn] = c->k1; X.gn++; X.glen += z; c->p += z;
        if (!fg_cur_fill(c, k)) { heap[0] = heap[--hn]; }
        int j = 0;
        for (;;) { int a = 2 * j + 1, b = a + 1, s = j; if (a < hn && fg_curlt(&cs[heap[a]], &cs[heap[s]])) s = a; if (b < hn && fg_curlt(&cs[heap[b]], &cs[heap[s]])) s = b; if (s == j) break; int t = heap[s]; heap[s] = heap[j]; heap[j] = t; j = s; }
    }
    if (have) fg_process_group(&X, gm_);
    if (X.ol) { fx_pwrite_all(X.ofd, X.ob, X.ol, X.opos); X.opos += X.ol; }
    if (close(X.ofd)) fx_die("seg close");
    fg_MJ.segrows[r] = X.rows; fg_MJ.segbytes[r] = X.opos; fg_MJ.seggroups[r] = X.groups; fg_MJ.segadds[r] = X.adds; fg_MJ.segtst[r] = X.tst; fg_MJ.segtmf[r] = X.tmf;
    for (int i = 0; i < fx_nruns; i++) free(cs[i].buf);
    free(cs); free(heap); free(X.ob); free(X.rowbuf); free(X.mk); free(X.wt); free(X.gb); free(X.goff); free(X.gk1);
}
static void *fg_merge_worker(void *a) { (void)a; for (;;) { int r = __atomic_fetch_add(&fg_MJ.next, 1, __ATOMIC_RELAXED); if (r >= fg_MJ.P) break; fg_merge_range(r); } return NULL; }

static FILE *fg_MAN2;
typedef struct { double tp, tm; uint64_t recs, dropped, canon_calls, groups, adds, tst; fx_W256 tmf; int nruns; } fg_PStat;
static void fg_produce_and_merge(int k, const fx_LayerMeta *Msrc, const fx_LayerMeta *Mf, fx_LayerMeta *Mo, fg_PStat *ps) {
    double t0 = fx_now();
    char d[600]; fx_rm_layer(k); fx_layer_dir(fx_scratch, fx_KIND, k, d, sizeof d); fx_mkdir_p(d);
    if (fx_MEM <= fx_CHUNK) fx_die("--mem-mb must exceed --chunk-mb");
    size_t per = (fx_MEM - fx_CHUNK) / fx_NT;
    fg_tbs = fx_xcalloc(fx_NT, sizeof(fg_TB));
    for (int t = 0; t < fx_NT; t++) {
        fg_TB *T = &fg_tbs[t]; T->t = t; T->cap = per * 7 / 8; T->buf = fx_xmalloc(T->cap);
        T->capidx = (per / 8) / sizeof(fg_KO); if (T->capidx < 1) T->capidx = 1; T->idx = fx_xmalloc(sizeof(fg_KO) * T->capidx);
        T->wcap = (size_t)8 << 20; if (T->wcap < 16 + (size_t)fg_MAXNS * FX_VB) T->wcap = 16 + (size_t)fg_MAXNS * FX_VB; T->wbuf = fx_xmalloc(T->wcap);
        T->ccap = (size_t)33 * 384 * 2; T->cand = fx_xmalloc(sizeof(fg_Cand) * T->ccap);
        char p[700]; snprintf(p, sizeof p, "%s/run_t%03d.bin", d, t);
        T->fd = open(p, O_RDWR | O_CREAT | O_TRUNC, 0644); if (T->fd < 0) fx_die("run create");
    }
    fx_nruns = 0; fg_PJ.k = k;
    if (Msrc) fg_produce_from(fx_scratch, fx_KIND, Msrc, 0);
    if (Mf) fg_produce_from(fg_fscratch, 'f', Mf, 1);
    memset(ps, 0, sizeof *ps);
    for (int t = 0; t < fx_NT; t++) { fg_spill(&fg_tbs[t]); ps->recs += fg_tbs[t].recs; ps->dropped += fg_tbs[t].dropped; ps->canon_calls += fg_tbs[t].canon_calls; free(fg_tbs[t].buf); free(fg_tbs[t].idx); free(fg_tbs[t].wbuf); free(fg_tbs[t].cand); }
    ps->tp = fx_now() - t0; t0 = fx_now(); ps->nruns = fx_nruns;
    size_t ns = 0; for (int i = 0; i < fx_nruns; i++) ns += fx_runs[i].nsidx;
    uint64_t *samp = fx_xmalloc(sizeof(uint64_t) * (ns + 1)); ns = 0;
    for (int i = 0; i < fx_nruns; i++) for (size_t j = 0; j < fx_runs[i].nsidx; j++) samp[ns++] = fx_runs[i].sidx[j].key >> 8 << 8;
    qsort(samp, ns, sizeof(uint64_t), fx_cmpu);
    int P = fx_NT; fg_MJ.cuts = fx_xmalloc(sizeof(uint64_t) * (P + 1)); int np = 0; fg_MJ.cuts[np++] = 0;
    for (int r = 1; r < P; r++) { uint64_t c = ns ? samp[(size_t)((double)r / P * ns)] : 0; if (c > fg_MJ.cuts[np - 1]) fg_MJ.cuts[np++] = c; }
    fg_MJ.cuts[np] = UINT64_MAX; P = np; free(samp);
    fg_MJ.k = k; fg_MJ.P = P; fg_MJ.lo = fx_xmalloc(sizeof(uint64_t) * 2 * (size_t)P * (fx_nruns ? fx_nruns : 1));
    for (int i = 0; i < fx_nruns; i++) {
        uint64_t prevoff = fx_runs[i].start;
        for (int r = 0; r < P; r++) {
            uint64_t e = (r + 1 < P) ? fg_run_lower_bound(&fx_runs[i], fg_MJ.cuts[r + 1], k) : fx_runs[i].end;
            fg_MJ.lo[(size_t)r * fx_nruns + i][0] = prevoff; fg_MJ.lo[(size_t)r * fx_nruns + i][1] = e; prevoff = e;
        }
    }
    size_t maxrec = 16 + (size_t)fg_MAXNS * FX_VB;
    size_t bs = fx_nruns ? (fx_MEM / ((size_t)P * fx_nruns + P)) : maxrec; if (bs > (4u << 20)) bs = 4u << 20;
    if (bs < 2 * maxrec) bs = 2 * maxrec;
    fg_MJ.bufsz = bs; fg_MJ.segrows = fx_xcalloc(P, 8); fg_MJ.segbytes = fx_xcalloc(P, 8); fg_MJ.seggroups = fx_xcalloc(P, 8); fg_MJ.segadds = fx_xcalloc(P, 8); fg_MJ.segtst = fx_xcalloc(P, 8); fg_MJ.segtmf = fx_xcalloc(P, sizeof(fx_W256)); fg_MJ.next = 0;
    { pthread_t th[256];
      for (int t = 0; t < fx_NT; t++) if (pthread_create(&th[t], NULL, fg_merge_worker, NULL)) fx_die("pthread");
      for (int t = 0; t < fx_NT; t++) pthread_join(th[t], NULL); }
    Mo->k = k; Mo->nseg = P; Mo->rows = 0; Mo->bytes = 0;
    for (int r = 0; r < P; r++) { Mo->rows += fg_MJ.segrows[r]; Mo->bytes += fg_MJ.segbytes[r]; ps->groups += fg_MJ.seggroups[r]; ps->adds += fg_MJ.segadds[r]; ps->tst += fg_MJ.segtst[r]; fx_acc_add(&ps->tmf, &fg_MJ.segtmf[r]); }
    for (int t = 0; t < fx_NT; t++) { close(fg_tbs[t].fd); char p[700]; snprintf(p, sizeof p, "%s/run_t%03d.bin", d, t); unlink(p); }
    for (int i = 0; i < fx_nruns; i++) free(fx_runs[i].sidx);
    free(fg_tbs); free(fg_MJ.cuts); free(fg_MJ.lo); free(fg_MJ.segrows); free(fg_MJ.segbytes); free(fg_MJ.seggroups); free(fg_MJ.segadds); free(fg_MJ.segtst); free(fg_MJ.segtmf);
    ps->tm = fx_now() - t0;
    if ((size_t)P * fx_nruns * bs > fx_MEM) fx_logf("NOTE layer %d: merge read buffers %.1f MB exceed --mem-mb (runs %d x ranges %d x %zu B floor)\n", k, (double)P * fx_nruns * bs / 1048576.0, fx_nruns, P, bs);
}
/* g layer n, written directly: g = 1 on the full budget (on a reachable-parity slot unless --gall) */
static void fg_write_g_layer_n(fx_LayerMeta *Mo) {
    char d[600]; fx_rm_layer(fx_n); fx_layer_dir(fx_scratch, 'g', fx_n, d, sizeof d); fx_mkdir_p(d);
    char p[600]; fx_seg_path(fx_scratch, 'g', fx_n, 0, p, sizeof p); FILE *f = fopen(p, "wb"); if (!f) fx_die("layer n");
    fg_Canon C; if (!fg_canon384_rows(fx_FULL, &C)) fx_die("full mask is not canonical");
    if (fx_nb[fx_n] != 1 || fx_blist[fx_n][0] != fx_RR - 1) fx_die("layer n budget shape");
    uint64_t rows = 0, bytes = 0;
    for (uint64_t q = C.rep; q; q &= q - 1) {
        int l = __builtin_ctzll(q), w = fx_rowpar(fx_FULL, l), W = fg_NS[fx_n][w]; uint64_t key = (uint64_t)fx_FULL << 8 | (uint64_t)l;
        uint8_t v[FX_VB]; memset(v, 0, FX_VB); v[0] = 1;
        if (fwrite(&key, 8, 1, f) != 1) fx_die("layer n write");
        for (int j = 0; j < W; j++) if (fwrite(v, FX_VB, 1, f) != 1) fx_die("layer n write");
        rows++; bytes += 8 + (uint64_t)W * FX_VB;
    }
    if (fclose(f)) fx_die("layer n close");
    Mo->k = fx_n; Mo->nseg = 1; Mo->rows = rows; Mo->bytes = bytes;
}
/* canonical masks of layer k, by direct enumeration of all masks (independent of the push rule) */
static struct { int k; volatile uint64_t next; uint64_t *cnt; } fg_CJ;
static void *fg_count_worker(void *arg) {
    int t = (int)(intptr_t)arg; uint64_t total = (uint64_t)1 << fx_n, blk = 1 << 20, c = 0; fg_Canon C;
    for (;;) {
        uint64_t a = __atomic_fetch_add(&fg_CJ.next, blk, __ATOMIC_RELAXED); if (a >= total) break;
        uint64_t b = a + blk < total ? a + blk : total;
        for (uint64_t m = a; m < b; m++) if (FX_POP((uint32_t)m) == fg_CJ.k && fg_canon384_rows((uint32_t)m, &C)) c++;
    }
    fg_CJ.cnt[t] = c; return NULL;
}
static uint64_t fg_count_canon(int k) {
    fg_CJ.k = k; fg_CJ.next = 0; fg_CJ.cnt = fx_xcalloc(fx_NT, 8); pthread_t th[256];
    for (int t = 0; t < fx_NT; t++) if (pthread_create(&th[t], NULL, fg_count_worker, (void *)(intptr_t)t)) fx_die("pthread");
    uint64_t s = 0; for (int t = 0; t < fx_NT; t++) { pthread_join(th[t], NULL); s += fg_CJ.cnt[t]; }
    free(fg_CJ.cnt); return s;
}

/* ---------------- digest (KCD1) and layer statistics ---------------- */
static fx_KB *fg_kb, *fg_kb2;                 /* kb: g on reachable-parity slots, or t ; kb2: g on every slot (--gall) */
typedef struct { uint64_t ent_f, ent_u, rows, masks, zrows, states, states_nz, ent_f2, ent_u2, states_nz2; fx_W256 sumv, mass, massfull, sumv2, mass2, massfull2; } fg_DStat;
static struct { int k; const uint8_t *buf; size_t *rowoff; size_t nrow; fg_DStat *st; FILE *dump, *dump2; } fg_DJ;
static inline void fg_mkrec(uint8_t *rec, uint32_t m, int l, int rid, unsigned mult, const uint8_t *v) {
    rec[0] = m; rec[1] = m >> 8; rec[2] = m >> 16; rec[3] = m >> 24; rec[4] = (uint8_t)l; rec[5] = rid & 255; rec[6] = rid >> 8;
    rec[7] = mult & 255; rec[8] = mult >> 8; memcpy(rec + 9, v, 24);
}
/* one row -> its KCD1 records (main and, for --gall, all-slot), statistics; checks the row */
static void fg_digest_row(fg_DStat *S, int k, const uint8_t *row, uint32_t m, const fg_Canon *C, const uint32_t *mult, const uint64_t *multfull,
                       uint8_t *recs, size_t *nrec, uint8_t *recs2, size_t *nrec2) {
    uint64_t key; memcpy(&key, row, 8); int l = (int)(key & 255);
    if (!((C->rep >> l) & 1)) fx_die("stored last is not a representative row");
    int w = fx_rowpar(m, l), W = fg_NS[k][w]; const uint8_t *v = row + 8; const uint8_t *mkp = row + 8 + (size_t)W * FX_VB;
    *nrec = *nrec2 = 0; S->rows++;
    if (fx_KIND == 'g') {
        unsigned fm = mult[l]; if (!fm || fm > 65535) fx_die("g row multiplicity out of range");
        int nz = 0, nz2 = 0; S->states += fm;
        for (int j = 0; j < W; j++, v += FX_VB) {
            if (fx_viszero(v)) continue;
            int b = fg_SL[k][w][j], rid = fx_blist[k][b];
            if (fx_bodd[k][b] == w) {
                nz++; fg_mkrec(recs + 33 * (*nrec)++, m, l, rid, fm, v);
                fx_acc_add_mul(&S->sumv, v, 1); fx_acc_add_mul(&S->mass, v, fm); fx_acc_add_mul(&S->massfull, v, multfull[l]); S->ent_u += fm;
            } else if (!fg_GALL) fx_die("value on a slot of the wrong parity");
            if (fg_GALL) { nz2++; fg_mkrec(recs2 + 33 * (*nrec2)++, m, l, rid, fm, v); fx_acc_add_mul(&S->sumv2, v, 1); fx_acc_add_mul(&S->mass2, v, fm); fx_acc_add_mul(&S->massfull2, v, multfull[l]); S->ent_u2 += fm; }
        }
        S->ent_f += *nrec; S->ent_f2 += *nrec2;
        if (!nz) S->zrows++;
        if (nz) S->states_nz += fm;
        if (nz2) S->states_nz2 += fm;
    } else {
        int nm = 0;
        for (int j = 0; j < W; j++, v += FX_VB) {
            uint32_t mk; memcpy(&mk, mkp + 4 * j, 4);
            if (!mk) { if (!fx_viszero(v)) fx_die("t value on an unmarked slot"); continue; }
            if (fx_viszero(v)) fx_die("marked slot with t = 0");
            if (mk > 65535) fx_die("t mark above 65535");
            int b = fg_SL[k][w][j]; nm++;
            fg_mkrec(recs + 33 * (*nrec)++, m, l, fx_blist[k][b], mk, v);
            fx_acc_add_mul(&S->sumv, v, 1); fx_acc_add_mul(&S->mass, v, mk); S->ent_u += mk; S->states += mk;
        }
        if (!nm) fx_die("stored t row without a mark");
        S->ent_f += *nrec;
    }
}
static void *fg_digest_worker(void *arg) {
    int t = (int)(intptr_t)arg; fg_DStat *S = &fg_DJ.st[t]; int k = fg_DJ.k; uint32_t cm = 0xffffffffu; fg_Canon C;
    uint32_t mult[64]; uint64_t multfull[64]; uint8_t *recs = fx_xmalloc(33 * (size_t)(fg_MAXNS + 1)), *recs2 = fx_xmalloc(33 * (size_t)(fg_MAXNS + 1));
    for (size_t r = 0; r < fg_DJ.nrow; r++) {
        const uint8_t *row = fg_DJ.buf + fg_DJ.rowoff[r]; uint64_t key; memcpy(&key, row, 8);
        uint32_t m = (uint32_t)(key >> 8); int j = (int)(m % FX_NBUCKET);
        if (j % fx_NT != t) continue;
        if (m != cm) {
            if (!fg_canon384_rows(m, &C)) fx_die("stored mask is not canonical");
            if (FX_POP(m) != k) fx_die("stored mask has the wrong layer");
            if (fx_KIND == 'g') fg_gmult_of(m, &C, mult, multfull);
            cm = m; S->masks++;
        }
        size_t nr, nr2; fg_digest_row(S, k, row, m, &C, mult, multfull, recs, &nr, recs2, &nr2);
        if (nr) { fx_sha_upd(&fg_kb->b[j], recs, 33 * nr); fg_kb->cnt[j] += nr; }
        if (nr2) { fx_sha_upd(&fg_kb2->b[j], recs2, 33 * nr2); fg_kb2->cnt[j] += nr2; }
    }
    free(recs); free(recs2); return NULL;
}
static void fg_dump_chunk(int k) {   /* sequential, small n only */
    uint32_t cm = 0xffffffffu; fg_Canon C; uint32_t mult[64]; uint64_t multfull[64]; fg_DStat junk; memset(&junk, 0, sizeof junk);
    uint8_t *recs = fx_xmalloc(33 * (size_t)(fg_MAXNS + 1)), *recs2 = fx_xmalloc(33 * (size_t)(fg_MAXNS + 1));
    for (size_t r = 0; r < fg_DJ.nrow; r++) {
        const uint8_t *row = fg_DJ.buf + fg_DJ.rowoff[r]; uint64_t key; memcpy(&key, row, 8); uint32_t m = (uint32_t)(key >> 8);
        if (m != cm) { fg_canon384_rows(m, &C); if (fx_KIND == 'g') fg_gmult_of(m, &C, mult, multfull); cm = m; }
        size_t nr, nr2; fg_digest_row(&junk, k, row, m, &C, mult, multfull, recs, &nr, recs2, &nr2);
        if (nr && fwrite(recs, 33, nr, fg_DJ.dump) != nr) fx_die("dump write");
        if (fg_DJ.dump2 && nr2 && fwrite(recs2, 33, nr2, fg_DJ.dump2) != nr2) fx_die("dump write");
    }
    free(recs); free(recs2);
}
static void fg_digest_layer(int k, const fx_LayerMeta *M, fg_DStat *tot, double *td) {
    double t0 = fx_now();
    fg_kb = fx_xmalloc(sizeof(fx_KB)); fg_kb2 = fx_xmalloc(sizeof(fx_KB)); fx_kb_init(fg_kb, fx_KIND, k); fx_kb_init(fg_kb2, fx_KIND, k);
    fg_DJ.dump = fg_DJ.dump2 = NULL;
    if (fx_DUMP) {
        char p[700]; snprintf(p, sizeof p, "%s/%c_%02d.kcd", fx_outdir, fx_KIND, k); fg_DJ.dump = fopen(p, "wb"); if (!fg_DJ.dump) fx_die("dump open");
        if (fg_GALL) { snprintf(p, sizeof p, "%s/gall/%c_%02d.kcd", fx_outdir, fx_KIND, k); fg_DJ.dump2 = fopen(p, "wb"); if (!fg_DJ.dump2) fx_die("dump open"); }
    }
    fg_DStat *st = fx_xcalloc(fx_NT, sizeof(fg_DStat)); fg_DJ.st = st; fg_DJ.k = k;
    fx_LReader R; fx_lr_open(&R, fx_scratch, fx_KIND, M, fx_CHUNK); size_t valid; size_t rcap = 1 << 16; size_t *ro = fx_xmalloc(sizeof(size_t) * rcap);
    uint64_t prev = 0; int have = 0;
    while (fx_lr_chunk(&R, &valid)) {
        size_t nr = 0, p = 0;
        while (p < valid) {
            uint64_t key; memcpy(&key, R.buf + p, 8);
            if (have && key <= prev) fx_die("stored layer keys not strictly ascending");
            prev = key; have = 1;
            if (nr == rcap) { rcap *= 2; ro = realloc(ro, sizeof(size_t) * rcap); if (!ro) fx_die("realloc"); }
            ro[nr++] = p; p += fg_rowbytes(k, key);
        }
        fg_DJ.buf = R.buf; fg_DJ.rowoff = ro; fg_DJ.nrow = nr;
        pthread_t th[256];
        for (int t = 0; t < fx_NT; t++) if (pthread_create(&th[t], NULL, fg_digest_worker, (void *)(intptr_t)t)) fx_die("pthread");
        for (int t = 0; t < fx_NT; t++) pthread_join(th[t], NULL);
        if (fg_DJ.dump) fg_dump_chunk(k);
    }
    free(R.buf); free(ro); if (R.fd >= 0) close(R.fd);
    if (fg_DJ.dump && fclose(fg_DJ.dump)) fx_die("dump close");
    if (fg_DJ.dump2 && fclose(fg_DJ.dump2)) fx_die("dump close");
    memset(tot, 0, sizeof *tot);
    for (int t = 0; t < fx_NT; t++) {
        fg_DStat *s = &st[t];
        tot->ent_f += s->ent_f; tot->ent_u += s->ent_u; tot->rows += s->rows; tot->masks += s->masks; tot->zrows += s->zrows; tot->states += s->states;
        tot->states_nz += s->states_nz; tot->ent_f2 += s->ent_f2; tot->ent_u2 += s->ent_u2; tot->states_nz2 += s->states_nz2;
        fx_acc_add(&tot->sumv, &s->sumv); fx_acc_add(&tot->mass, &s->mass); fx_acc_add(&tot->massfull, &s->massfull);
        fx_acc_add(&tot->sumv2, &s->sumv2); fx_acc_add(&tot->mass2, &s->mass2); fx_acc_add(&tot->massfull2, &s->massfull2);
    }
    free(st);
    if (tot->rows != M->rows) fx_die("digest row count differs from the merge row count");
    fx_kb_close(fg_kb, fx_MAN, fx_KIND, k, tot->ent_f, &tot->sumv);
    if (fg_GALL) fx_kb_close(fg_kb2, fg_MAN2, fx_KIND, k, tot->ent_f2, &tot->sumv2);
    free(fg_kb); free(fg_kb2);
    *td = fx_now() - t0;
}

static void fg_log_layer(int k, const fg_DStat *st, const fx_LayerMeta *Mo, const fg_PStat *ps, double td, double T0) {
    char ms[100], mf[100], sv[100]; fx_w256_dec(&st->mass, ms); fx_w256_dec(&st->massfull, mf); fx_w256_dec(&st->sumv, sv);
    fx_logf("FOLDGT %c layer k=%d: masks=%lu rows=%lu zero_rows=%lu entries_folded=%lu states=%lu states_nonzero=%lu entries_unfolded=%lu value_sum=%s mass_unfolded=%s mass_full=%s",
          fx_KIND, k, (unsigned long)st->masks, (unsigned long)st->rows, (unsigned long)st->zrows, (unsigned long)st->ent_f, (unsigned long)st->states,
          (unsigned long)st->states_nz, (unsigned long)st->ent_u, sv, ms, mf);
    if (fg_GALL) { char m2[100], f2[100]; fx_w256_dec(&st->mass2, m2); fx_w256_dec(&st->massfull2, f2);
        fx_logf(" ALL: entries_folded=%lu states_nonzero=%lu entries_unfolded=%lu mass_unfolded=%s mass_full=%s", (unsigned long)st->ent_f2, (unsigned long)st->states_nz2, (unsigned long)st->ent_u2, m2, f2); }
    if (fx_KIND == 't') { char tm[100]; fx_w256_dec(&ps->tmf, tm);   /* solve.c's [kc-t] units: states with an f > 0 slot, sum of 48-orbit x t */
        fx_logf(" T48: states=%lu mass_orbit=%s", (unsigned long)ps->tst, tm); }
    fx_logf(" bytes=%lu runs=%d segs=%d records=%lu dup_dropped=%lu canon_calls=%lu groups=%lu adds=%lu produce=%.2fs merge=%.2fs digest=%.2fs layer_total=%.2fs rss_peak=%.2fGB elapsed=%.1fs\n",
          (unsigned long)Mo->bytes, ps->nruns, Mo->nseg, (unsigned long)ps->recs, (unsigned long)ps->dropped, (unsigned long)ps->canon_calls, (unsigned long)ps->groups,
          (unsigned long)ps->adds, ps->tp, ps->tm, td, ps->tp + ps->tm + td, fx_rss_peak_gb(), fx_now() - T0);
}
int fg_main(int argc, char **argv) {
    fx_tag = "FOLDGT"; fx_errsfx = 1;
    int to = 0, haveb = 0, resume = 0, nocount = 0; double budget = 0, reserve_gb = 0, memmb = 1024, chunkmb = 0;
    fx_scratch[0] = fx_outdir[0] = fg_fscratch[0] = 0; fx_n = 0;
    for (int i = 1; i < argc; i++) {
        if (!strcmp(argv[i], "--kind") && i + 1 < argc) fx_KIND = argv[++i][0];
        else if (!strcmp(argv[i], "--pl") && i + 1 < argc) { char *s = argv[++i]; while (*s) { if (fx_n >= 31) fx_die("too many pairs"); fx_pl[fx_n++] = (int)strtol(s, &s, 10); if (*s == ',') s++; } }
        else if (!strcmp(argv[i], "--b0") && i + 1 < argc) { char *s = argv[++i]; for (int c = 0; c < 5; c++) { fx_b0[c] = (int)strtol(s, &s, 10); if (*s == ',') s++; } haveb = 1; }
        else if (!strcmp(argv[i], "--scratch") && i + 1 < argc) snprintf(fx_scratch, sizeof fx_scratch, "%s", argv[++i]);
        else if (!strcmp(argv[i], "--f-scratch") && i + 1 < argc) snprintf(fg_fscratch, sizeof fg_fscratch, "%s", argv[++i]);
        else if (!strcmp(argv[i], "--out") && i + 1 < argc) snprintf(fx_outdir, sizeof fx_outdir, "%s", argv[++i]);
        else if (!strcmp(argv[i], "--to") && i + 1 < argc) to = atoi(argv[++i]);
        else if (!strcmp(argv[i], "--threads") && i + 1 < argc) fx_NT = atoi(argv[++i]);
        else if (!strcmp(argv[i], "--mem-mb") && i + 1 < argc) memmb = atof(argv[++i]);
        else if (!strcmp(argv[i], "--chunk-mb") && i + 1 < argc) chunkmb = atof(argv[++i]);
        else if (!strcmp(argv[i], "--budget-s") && i + 1 < argc) budget = atof(argv[++i]);
        else if (!strcmp(argv[i], "--reserve-gb") && i + 1 < argc) reserve_gb = atof(argv[++i]);
        else if (!strcmp(argv[i], "--gall")) fg_GALL = 1;
        else if (!strcmp(argv[i], "--no-count")) nocount = 1;
        else if (!strcmp(argv[i], "--dump")) fx_DUMP = 1;
        else if (!strcmp(argv[i], "--keep")) fx_KEEP = 1;
        else if (!strcmp(argv[i], "--resume")) resume = 1;
        else { fprintf(stderr, "unknown argument %s\n", argv[i]); return 2; }
    }
    if (!fx_n || !haveb || !fx_scratch[0] || !fx_outdir[0] || fx_NT < 1 || fx_NT > 256 || (fx_KIND != 'g' && fx_KIND != 't') || (fx_KIND == 't' && (!fg_fscratch[0] || fg_GALL))) {
        /* the usage text keeps the former program name, so that the output is byte-identical to the stand-alone program's */
        fprintf(stderr, "usage: foldgt --kind g|t --pl P1,..,Pn --b0 a,b,c,d,e --scratch DIR --out OUTDIR [--f-scratch FDIR (t)] [--gall (g)] [--to K] [--threads T] [--mem-mb M] [--chunk-mb C] [--dump] [--keep] [--resume] [--budget-s S] [--reserve-gb G] [--no-count]\n");
        return 2;
    }
    if (to < 0 || to > fx_n) to = 0;
    fx_MEM = (size_t)(memmb * 1048576.0); fx_CHUNK = chunkmb > 0 ? (size_t)(chunkmb * 1048576.0) : fx_MEM / 8;
    if (fx_CHUNK < 4096) fx_CHUNK = 4096;
    { fx_SHA s; uint8_t d[32]; char hx[65]; fx_sha_init(&s); fx_sha_upd(&s, "abc", 3); fx_sha_fin(&s, d); fx_hex32(d, hx);
      if (strcmp(hx, "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad")) fx_die("sha256 self-test"); }
    fx_setup_universe();
    double T0 = fx_now();
    fg_build_group(); fg_build_levels();
    fg_MAXNS = 1; for (int s = 0; s <= fx_n; s++) if (fx_nb[s] > fg_MAXNS) fg_MAXNS = fx_nb[s];
    fx_mkdir_p(fx_scratch); fx_mkdir_p(fx_outdir);
    if (fx_DUMP && fg_GALL) { char p[700]; snprintf(p, sizeof p, "%s/gall", fx_outdir); fx_mkdir_p(p); }
    char p[700], p2[700]; snprintf(p, sizeof p, "%s/foldgt_%c_log.txt", fx_outdir, fx_KIND); fx_LOG = fopen(p, resume ? "a" : "w");
    snprintf(p, sizeof p, "%s/digests_%c_ooc.txt", fx_outdir, fx_KIND); snprintf(p2, sizeof p2, "%s/digests_gall_ooc.txt", fx_outdir);
    int k0 = -1; fx_LayerMeta M;
    if (resume) { for (int k = to; k <= fx_n; k++) if (fx_read_meta(fx_scratch, fx_KIND, k, &M)) { k0 = k; break; } }
    if (k0 < 0) {
        fx_MAN = fopen(p, "w"); if (!fx_MAN) fx_die("manifest"); fx_header(fx_MAN, "P");
        if (fg_GALL) { fg_MAN2 = fopen(p2, "w"); if (!fg_MAN2) fx_die("manifest"); fx_header(fg_MAN2, "all"); }
        for (int k = 0; k <= fx_n; k++) fx_rm_layer(k);
        fg_PStat ps; memset(&ps, 0, sizeof ps); double t1 = fx_now();
        if (fx_KIND == 'g') { fg_write_g_layer_n(&M); ps.groups = 1; ps.tp = fx_now() - t1; }
        else { fx_LayerMeta Mf; if (!fx_read_meta(fg_fscratch, 'f', fx_n, &Mf)) fx_die("f layer n is not complete in --f-scratch"); fg_produce_and_merge(fx_n, NULL, &Mf, &M, &ps); }
        fg_DStat st; double td; fg_digest_layer(fx_n, &M, &st, &td); fx_write_meta(&M);
        fg_log_layer(fx_n, &st, &M, &ps, td, T0);
        k0 = fx_n;
    } else {
        fx_MAN = fopen(p, "a"); if (!fx_MAN) fx_die("manifest");
        if (fg_GALL) { fg_MAN2 = fopen(p2, "a"); if (!fg_MAN2) fx_die("manifest"); }
        fx_logf("FOLDGT RESUME %c from complete layer k=%d (rows %lu); digest lines of layers >= %d are already in the manifest\n", fx_KIND, k0, (unsigned long)M.rows, k0);
    }
    fx_logf("FOLDGT kind=%c gdomain=%s n=%d threads=%d mem_mb=%.0f chunk_mb=%.1f to=%d scratch=%s%s%s\n", fx_KIND, fg_GALL ? "all" : "P", fx_n, fx_NT, memmb, fx_CHUNK / 1048576.0, to, fx_scratch,
          fx_KIND == 't' ? " f-scratch=" : "", fx_KIND == 't' ? fg_fscratch : "");
    double tprev = -1;
    for (int k = k0 - 1; k >= to; k--) {
        double grow = fx_binom(fx_n, k) / fx_binom(fx_n, k + 1) * (double)fx_nb[k] / fx_nb[k + 1] * 1.25;
        { struct statvfs sv; double need = (double)M.bytes * grow * 2.0 + 64.0 * 1048576.0 + reserve_gb * 1e9;
          if (statvfs(fx_scratch, &sv) == 0) { double avail = (double)sv.f_bavail * (double)sv.f_frsize;
            if (avail < need) { fx_logf("FOLDGT STOP before layer %d: scratch has %.2f GB free, layer needs about %.2f GB\n", k, avail / 1e9, need / 1e9); break; } } }
        if (budget > 0 && tprev >= 0) {
            double pred = tprev * grow;
            if (fx_now() - T0 + pred > budget) { fx_logf("FOLDGT STOP before layer %d: elapsed %.0fs + predicted %.0fs > --budget-s %.0f\n", k, fx_now() - T0, pred, budget); break; }
        }
        fx_LayerMeta Mo, Mf; fg_PStat ps;
        if (fx_KIND == 't' && !fx_read_meta(fg_fscratch, 'f', k, &Mf)) fx_die("f layer is not complete in --f-scratch");
        fg_produce_and_merge(k, &M, fx_KIND == 't' ? &Mf : NULL, &Mo, &ps);
        if (fx_KIND == 'g' && !nocount) {
            double tc = fx_now(); uint64_t cc = fg_count_canon(k);
            if (cc != ps.groups) { fx_logf("FOLDGT count of canonical masks at layer %d: enumeration %lu, merge groups %lu\n", k, (unsigned long)cc, (unsigned long)ps.groups); fx_die("the merge did not produce every canonical mask of the layer"); }
            ps.tm += fx_now() - tc;
        }
        fg_DStat st; double td; fg_digest_layer(k, &Mo, &st, &td);
        fx_write_meta(&Mo);
        fg_log_layer(k, &st, &Mo, &ps, td, T0);
        if (!fx_KEEP) fx_rm_layer(k + 1);
        M = Mo; tprev = ps.tp + ps.tm + td;
    }
    fclose(fx_MAN); if (fg_MAN2) fclose(fg_MAN2);
    fx_logf("FOLDGT DONE kind=%c last_layer=%d total=%.1fs rss_peak=%.2fGB\n", fx_KIND, M.k, fx_now() - T0, fx_rss_peak_gb());
    if (fx_LOG) fclose(fx_LOG);
    return 0;
}

/* ===== THE CHECKS, fc_ (--fold-cut): formerly the stand-alone program foldcut; its header comment follows ===== */
/* STREAMING per-layer checks, digests and byte ranges of the folded f/g/t layers.
 *
 * The cut and recurrence checks are those of a small-n in-memory checker (not part of this file), with the same
 * definitions (its group, class, orbit and budget-slot code is copied here unchanged in meaning). The difference: that
 * checker loads every layer of all three ladders at once and uses 128-bit values; foldcut checks ONE layer per call,
 * reads the big layer as a stream (raw segment files or gzip parts decompressed on the fly), holds only a slice (cut)
 * or a window (rec) of one layer in memory (see "bounded memory" below), and uses 256-bit arithmetic with overflow
 * aborts, so it runs at n=31.
 *
 *   foldcut cut     --pl .. --b0 .. --k K --f FDIR (--g GDIR | --t TDIR) [--N DEC] [--tail DEC]    (--g or --t, one per call)
 *         I1 at layer k (with --g): S_k = sum over f rows of orbit48 x mult x f x g(class); with --N, S_k must be N.
 *         I4 + I6 at layer k (with --t): marks recomputed from f == stored t marks; T_k = sum orbit x mult x f x t;
 *         with --tail (sum of Fs over the layers above k), T_k must equal tail + Fs_k.
 *         The held layer (g_k or t_k) is read once, as slices of whole rows; f is streamed once per slice.
 *   foldcut rec     --kind g --k K --cur GDIR [--child G(K+1)DIR]           I2 at layer k: g = sum of children
 *   foldcut rec     --kind t --k K --cur TDIR --gkeys GDIR [--child T(K+1)DIR] I3 at layer k: t = 1 + sum of children
 *         on marked slots, t = 0 elsewhere, every t row is a g row. A window of cur is held and the child layer is
 *         streamed once per window; cur and gkeys are read once.
 *   foldcut rowset  --k K --g GDIR     I2 row set: the stored g rows are exactly the rows found by enumerating every mask
 *   foldcut digest  --kind f|g|t --k K --in DIR     sha256 of the decompressed logical stream + the four section digests
 *   foldcut cat     --in DIR --off O --len L [--sha-out FILE]   bytes [O, O+L) of the logical stream to stdout
 *   foldcut summarize --pl .. --b0 .. FILE...     all per-layer result lines -> the I1..I6 lines + FOLDCUT=PASS|FAIL
 *   foldcut index   --kind f|g|t --k K --in DIR     one line per row: offset, size, W, key (test tooling for mutants)
 *   foldcut add DEC...                              exact decimal sum (the driver's I6 tail)
 *
 * --gdomain all (the all-states g form): every g input holds ALL-STATES rows (foldgt --gall:
 * nb[k] slots per row, every level-k rid ascending); cut I1 reads the g value at the parity slot's rid, rec I2 checks
 * every slot (the child slot is the stepped budget's position in the child's all-states row), rowset, digest, index and
 * the t check's g_k key stream size g rows accordingly. Default (or --gdomain P): the reachable-parity g rows.
 * Options: --threads T (default 1; taken by cut, rec, rowset, digest and index), --mem-gb G (cut, rec and rowset: cap
 * on the data held in memory; a single row that does not fit: exit 4, CHECK_MEM), and for every layer input X in
 * {f,g,t,cur,child,gkeys,in} of cut, rec, rowset and digest: --X-sha HEX (the stream read must have this sha256, else
 * FAIL) and --X-bytes B (the expected decompressed size, checked against the bytes read, else FAIL). cut, rec, rowset,
 * digest, index and cat stop with a fatal error (exit 9) on an option they do not take. cat reads raw segment files
 * only.
 * A layer DIR holds either seg_NNNN.bin files (raw, concatenated in name order) or part_NNNN.gz files (gzip parts of the
 * logical stream, decompressed in name order with gzip -dc). Never both.
 *
 * Section digests (four per layer: masks, off, keys, vals): over the rows in
 * stream order, masks = u32 LE of each distinct mask; off = u64 LE index of each mask's first row, then the row count;
 * keys = the last byte (key & 255) of each row; vals = the row bytes after the 8-byte key (values; for t, values then
 * marks). Each is the sha256 of that byte sequence.
 *
 * Output: one result line per check (CUT/REC/ROWSET/DIGEST ...) and a verdict token line; exit 0 PASS, 1 FAIL,
 * 4 memory cap refusal, 9 fatal error (also a FAIL). */


/* ---------------- 256-bit unsigned arithmetic, every overflow fatal ---------------- */
typedef struct { uint64_t w[4]; } fc_U4;
static int fc_u4_zero(const fc_U4 *a) { return !(a->w[0] | a->w[1] | a->w[2] | a->w[3]); }
static fc_U4 fc_u4_v24(const uint8_t *p) { fc_U4 r; memcpy(r.w, p, 24); r.w[3] = 0; return r; }   /* stored values: 192-bit LE */
static int fc_v24_zero(const uint8_t *p) { uint64_t a[3]; memcpy(a, p, 24); return !(a[0] | a[1] | a[2]); }
static void fc_u4_add(fc_U4 *a, const fc_U4 *b) {
    u128 c = 0; for (int i = 0; i < 4; i++) { c += (u128)a->w[i] + b->w[i]; a->w[i] = (uint64_t)c; c >>= 64; }
    if (c) fx_die("256-bit overflow in a sum");
}
static fc_U4 fc_u4_mul(const fc_U4 *a, const fc_U4 *b) {
    uint64_t r[8] = {0};
    for (int i = 0; i < 4; i++) {
        if (!a->w[i]) continue;
        u128 c = 0;
        for (int j = 0; j < 4; j++) { c += (u128)a->w[i] * b->w[j] + r[i + j]; r[i + j] = (uint64_t)c; c >>= 64; }
        for (int t = i + 4; c && t < 8; t++) { c += r[t]; r[t] = (uint64_t)c; c >>= 64; }
    }
    if (r[4] | r[5] | r[6] | r[7]) fx_die("256-bit overflow in a product");
    fc_U4 o; memcpy(o.w, r, 32); return o;
}
static fc_U4 fc_u4_mul64(const fc_U4 *a, uint64_t m) { fc_U4 b = {{m, 0, 0, 0}}; return fc_u4_mul(a, &b); }
static int fc_u4_cmp(const fc_U4 *a, const fc_U4 *b) { for (int i = 3; i >= 0; i--) if (a->w[i] != b->w[i]) return a->w[i] < b->w[i] ? -1 : 1; return 0; }
static char *fc_u4_dec(const fc_U4 *a, char *o) {
    fc_U4 x = *a; char t[100]; int p = 0;
    do { u128 rem = 0; for (int i = 3; i >= 0; i--) { u128 cur = (rem << 64) | x.w[i]; x.w[i] = (uint64_t)(cur / 10); rem = cur % 10; } t[p++] = (char)('0' + (int)rem); } while (!fc_u4_zero(&x));
    for (int i = 0; i < p; i++) o[i] = t[p - 1 - i];
    o[p] = 0; return o;
}
static int fc_u4_parse(const char *s, fc_U4 *o) {
    memset(o, 0, sizeof *o); if (!*s) return 0;
    for (; *s; s++) { if (*s < '0' || *s > '9') return 0; fc_U4 d = {{(uint64_t)(*s - '0'), 0, 0, 0}}; *o = fc_u4_mul64(o, 10); fc_u4_add(o, &d); }
    return 1;
}

/* ---------------- universe, group, classes (the same definitions as the small-n checker) ---------------- */
/* (the universe, the 384 maps, the 48 and fx_rtab are in the shared fx_ block) */
static uint32_t fc_img_rem(int i, uint32_t m) { uint32_t R = fx_FULL ^ m, x = fx_rtab[i][0][R & 255] | fx_rtab[i][1][(R >> 8) & 255] | fx_rtab[i][2][(R >> 16) & 255] | fx_rtab[i][3][R >> 24]; return (x >> 31) ? 0xffffffffu : fx_FULL ^ x; }
static uint32_t fc_img_pl(int i, uint32_t m) { uint32_t x = fx_rtab[i][0][m & 255] | fx_rtab[i][1][(m >> 8) & 255] | fx_rtab[i][2][(m >> 16) & 255] | fx_rtab[i][3][m >> 24]; if (x >> 31) fx_die("universe not closed under the 48"); return x; }
static void fc_cls384(uint32_t m, int l, uint32_t *cm, int *cl) {
    uint32_t best = 0xffffffffu; int bl = 255;
    for (int i = 0; i < fx_nmap; i++) { uint32_t x = fc_img_rem(i, m); if (x == 0xffffffffu) continue; int y = fx_hmap[i][l]; if (x < best || (x == best && y < bl)) { best = x; bl = y; } }
    *cm = best; *cl = bl;
}
static int fc_canon48_orbit(uint32_t m, int *orb) {
    int ns = 0; for (int q = 0; q < fx_nfix; q++) { uint32_t x = fc_img_pl(fx_fixl[q], m); if (x < m) return 0; if (x == m) ns++; }
    *orb = 48 / ns; return 1;
}
static int fc_lt48(uint32_t m, int l) { int b = 255; for (int q = 0; q < fx_nfix; q++) { int i = fx_fixl[q]; if (fc_img_pl(i, m) == m && fx_hmap[i][l] < b) b = fx_hmap[i][l]; } return b; }
static uint64_t fc_lasts_of(uint32_t m) { if (!m) return 1ULL << FX_START; uint64_t r = 0; for (int u = 0; u < fx_n; u++) if ((m >> u) & 1) r |= (1ULL << fx_pa[u]) | (1ULL << fx_pb[u]); return r; }
static int fc_maskpar(uint32_t m) { int p = 0; for (int u = 0; u < fx_n; u++) if ((m >> u) & 1) p ^= FX_POP(fx_pa[u] ^ fx_pb[u]) & 1; return p; }
static int fc_rowpar(uint32_t m, int l) { return (FX_POP(l) + FX_POP(FX_START) + fc_maskpar(m)) & 1; }

/* ALL-STATES g: with --gdomain all a g row holds
 * nb[k] slots, every level-k rid ascending (foldgt --gall), instead of the npar[k][w] parity slots. f and t rows do
 * not change. GALL is set once in main from --gdomain and only changes how g rows are sized and indexed. */
static int fc_GALL = 0;
static int fc_gns(int k, int w) { return fc_GALL ? fx_nb[k] : fx_npar[k][w]; }                 /* slots of a g row */
static int fc_gidx(int k, int w, int j) { return fc_GALL ? fx_plist[k][w][j] : j; }          /* g row slot of parity slot j */
static int fc_rowW(char kind, int k, int w) { return kind == 'g' ? fc_gns(k, w) : fx_npar[k][w]; }
/* all-states g: the child slot (in the all-states row of layer s+1) of slot b of layer s after one class-c step */
static int fc_child_slot_all(int s, int b, int c) {
    int B = fx_blist[s][b]; if (fx_digit(B, c) >= fx_b0[c]) return -1;
    return fx_bpos[s + 1][B + fx_rad[c]];
}
static int fc_child_slot(int s, int w, int j, int c, int *wc) {
    int b = fx_plist[s][w][j], B = fx_blist[s][b];
    if (fx_digit(B, c) >= fx_b0[c]) return -1;
    int y = fx_bpos[s + 1][B + fx_rad[c]]; *wc = fx_bodd[s + 1][y]; return fx_ppos[s + 1][y];
}
static int fc_UNIV = 0;
static void fc_setup_universe(const char *pls, const char *b0s) {
    fx_n = 0; const char *s = pls;
    while (*s) { if (fx_n >= 31) fx_die("too many pairs"); char *e; fx_pl[fx_n++] = (int)strtol(s, &e, 10); if (e == s) fx_die("--pl"); s = e; if (*s == ',') s++; }
    s = b0s; for (int c = 0; c < 5; c++) { char *e; fx_b0[c] = (int)strtol(s, &e, 10); if (e == s) fx_die("--b0"); s = e; if (*s == ',') s++; }
    fx_setup_universe();
    fx_build_maps(); fx_build_rtab(); fx_build_levels_base(); fc_UNIV = 1;
}
static size_t fc_vbytes(char kind) { return kind == 't' ? 28 : 24; }
/* row size from its key; 0 if the key is malformed (last >= 64) */
static size_t fc_rsz(char kind, int k, uint64_t key) {
    int l = (int)(key & 255); if (l >= 64) return 0;
    int w = fc_rowpar((uint32_t)(key >> 8), l); return 8 + (size_t)fc_rowW(kind, k, w) * fc_vbytes(kind);
}

/* ---------------- layer inputs: a directory of raw segments or of gzip parts ---------------- */
typedef struct { char **f; int nf; int gz; } fc_Spec;
static int fc_cmpstr(const void *a, const void *b) { return strcmp(*(char *const *)a, *(char *const *)b); }
static void fc_spec_open(fc_Spec *S, const char *dir) {
    DIR *D = opendir(dir); if (!D) fx_die("cannot open layer directory %s", dir);
    struct dirent *e; int cap = 16, nraw = 0, ngz = 0; S->f = fx_xmalloc(sizeof(char *) * cap); S->nf = 0;
    while ((e = readdir(D))) {
        const char *nm = e->d_name; size_t L = strlen(nm); int israw = !strncmp(nm, "seg_", 4) && L > 8 && !strcmp(nm + L - 4, ".bin");
        int isgz = !strncmp(nm, "part_", 5) && L > 8 && !strcmp(nm + L - 3, ".gz");
        if (!israw && !isgz) continue;
        nraw += israw; ngz += isgz;
        if (S->nf == cap) { cap *= 2; S->f = realloc(S->f, sizeof(char *) * cap); if (!S->f) fx_die("realloc"); }
        size_t z = strlen(dir) + L + 2; S->f[S->nf] = fx_xmalloc(z); snprintf(S->f[S->nf], z, "%s/%s", dir, nm); S->nf++;
    }
    closedir(D);
    if (nraw && ngz) fx_die("layer directory %s holds both raw segments and gzip parts", dir);
    if (!S->nf) fx_die("layer directory %s holds no seg_*.bin or part_*.gz", dir);
    qsort(S->f, S->nf, sizeof(char *), fc_cmpstr); S->gz = ngz > 0;
}
/* sequential reader of the logical stream (whole rows), sha256 of every byte read */
typedef struct {
    char kind; int k; fc_Spec S; int fi, fd; pid_t pid; const char *cur;
    uint8_t *buf; size_t cap, len, pos;     /* unconsumed data is buf[pos, len) */
    fx_SHA sha; uint64_t nbytes, rows; uint64_t lastkey; int have, eof; long bad; char name[16];
    uint64_t chk;                            /* stream offset up to which rows were order-checked (re-parse is harmless) */
} fc_SR;
static void fc_sr_next_file(fc_SR *R) {
    if (R->fi >= R->S.nf) { R->eof = 1; return; }
    R->cur = R->S.f[R->fi++];
    if (!R->S.gz) { R->fd = open(R->cur, O_RDONLY); if (R->fd < 0) fx_die("open %s: %s", R->cur, strerror(errno)); R->pid = 0; return; }
    int p[2]; if (pipe(p)) fx_die("pipe");
    pid_t c = fork(); if (c < 0) fx_die("fork");
    if (!c) { dup2(p[1], 1); close(p[0]); close(p[1]); execlp("gzip", "gzip", "-dc", "--", R->cur, (char *)NULL); _exit(127); }
    close(p[1]); R->fd = p[0]; R->pid = c;
}
static void fc_sr_close_file(fc_SR *R) {
    close(R->fd); R->fd = -1;
    if (R->pid) { int st; if (waitpid(R->pid, &st, 0) < 0 || !WIFEXITED(st) || WEXITSTATUS(st)) fx_die("gzip -dc failed on %s (corrupt or truncated part)", R->cur); R->pid = 0; }
}
static void fc_sr_open(fc_SR *R, const char *dir, char kind, int k, size_t cap, const char *name) {
    memset(R, 0, sizeof *R); fc_spec_open(&R->S, dir); R->kind = kind; R->k = k; R->fd = -1; R->cap = cap < (1 << 16) ? (1 << 16) : cap;
    R->buf = fx_xmalloc(R->cap); fx_sha_init(&R->sha); snprintf(R->name, sizeof R->name, "%s", name); fc_sr_next_file(R);
}
static void fc_sr_fill(fc_SR *R) {   /* compact, then read until the buffer is full or the stream ends */
    if (R->pos) { memmove(R->buf, R->buf + R->pos, R->len - R->pos); R->len -= R->pos; R->pos = 0; }
    while (!R->eof && R->len < R->cap) {
        ssize_t z = read(R->fd, R->buf + R->len, R->cap - R->len);
        if (z < 0) { if (errno == EINTR) continue; fx_die("read %s: %s", R->cur, strerror(errno)); }
        if (z == 0) { fc_sr_close_file(R); fc_sr_next_file(R); continue; }
        R->len += (size_t)z;
    }
}
/* the next block of whole rows: offsets (relative to the returned pointer) in *ro; returns the row count, 0 at the end */
static size_t fc_sr_chunk(fc_SR *R, const uint8_t **base, size_t **ro, size_t *rocap, size_t *blen) {
    for (;;) {
        fc_sr_fill(R);
        size_t p = R->pos, nr = 0; const uint8_t *b = R->buf;
        while (p + 8 <= R->len) {
            uint64_t key; memcpy(&key, b + p, 8); size_t z = fc_rsz(R->kind, R->k, key);
            if (!z) fx_die("%s: malformed row key %016llx at stream byte %llu", R->name, (unsigned long long)key, (unsigned long long)(R->nbytes + p));
            if (p + z > R->len) break;
            uint64_t at = R->nbytes + (p - R->pos);                        /* this row's offset in the stream */
            if (at >= R->chk) {                                            /* checked once, however often it is parsed */
                if (R->have && key <= R->lastkey) R->bad++;               /* keys must be strictly ascending */
                if (FX_POP((uint32_t)(key >> 8)) != R->k) R->bad++;          /* mask of the wrong layer */
                R->lastkey = key; R->have = 1; R->chk = at + z;
            }
            if (nr == *rocap) { *rocap = *rocap ? 2 * *rocap : 4096; *ro = realloc(*ro, sizeof(size_t) * *rocap); if (!*ro) fx_die("realloc"); }
            (*ro)[nr++] = p - R->pos; p += z;
        }
        if (nr) { *base = b + R->pos; *blen = p - R->pos; return nr; }
        if (R->eof) { if (R->len > R->pos) fx_die("%s: truncated row at the end of the stream (%zu bytes)", R->name, R->len - R->pos); return 0; }
        if (R->len - R->pos == R->cap) { R->cap *= 2; R->buf = realloc(R->buf, R->cap); if (!R->buf) fx_die("realloc"); }   /* one row bigger than the buffer */
    }
}
static void fc_sr_consume(fc_SR *R, size_t blen, size_t nr) { fx_sha_upd(&R->sha, R->buf + R->pos, blen); R->pos += blen; R->nbytes += blen; R->rows += nr; }
static void fc_sr_skip(fc_SR *R, size_t blen, size_t nr) { R->pos += blen; R->nbytes += blen; R->rows += nr; }   /* the caller hashes */
static void fc_sr_free(fc_SR *R) {
    if (R->fd >= 0) { close(R->fd); R->fd = -1; if (R->pid) { int st; kill(R->pid, SIGTERM); waitpid(R->pid, &st, 0); R->pid = 0; } }
    free(R->buf); R->buf = NULL; for (int i = 0; i < R->S.nf; i++) free(R->S.f[i]); free(R->S.f); R->S.f = NULL; R->S.nf = 0;
}

/* ---------------- bounded memory ----------------
 * No layer has to be held whole (a small one may fit in a single slice or window). Two shapes, both exact (every
 * count equals the one-pass count):
 *   cut: the HELD layer (g_k or t_k) is read once, in order, as consecutive SLICES of whole rows, key ranges [lo, hi)
 *        whose rows, row index and (t) mark counters fit the cap; the f layer is streamed once per slice, and each f row
 *        is checked in the one pass whose slice holds its class key (its f-only checks in pass 0).
 *   rec: a WINDOW of the current layer (whole rows, with per-slot flags and its sorted child requests) is held; the
 *        child layer k+1 is streamed once per window and merged with the requests (both sorted by key). The current
 *        layer and (t) the g_k keys are read once.
 * --mem-gb G caps everything held, the t mark counters included (an earlier form did not count them). A single row
 * that does not fit is the only refusal (exit 4, CHECK_MEM=REFUSED). The streamed input's sha256 is taken on every
 * pass and every pass must give the same digest. FOLDCUT_MEM (stderr) reports passes and the held peak. */
static double fc_MEMGB = 0; static uint64_t fc_HELDB = 0;   /* --held-bytes B: the held budget itself (tests; overrides --mem-gb) */
#define FC_STREAM_OVERHEAD ((uint64_t)320 << 20)   /* stream buffers (3 x 64 MiB), row-offset arrays, slack */
typedef struct { uint64_t budget, caps, peak; } fc_Mem;          /* budget for held data; capacities allocated now; peak */
static void fc_mem_init(fc_Mem *M) {
    M->caps = 0; M->peak = 0;
    if (fc_HELDB) { M->budget = fc_HELDB; return; }
    if (fc_MEMGB <= 0) { M->budget = UINT64_MAX; return; }
    uint64_t cap = (uint64_t)(fc_MEMGB * 1e9); M->budget = cap > FC_STREAM_OVERHEAD ? cap - FC_STREAM_OVERHEAD : 0;
}
/* grow *p (capacity *cap elements of elem bytes) to hold need elements, inside the budget: 1 ok, 0 no room */
static int fc_mem_grow(fc_Mem *M, void **p, size_t *cap, size_t need, size_t elem) {
    if (need <= *cap) return 1;
    uint64_t other = M->caps - (uint64_t)*cap * elem, room = M->budget > other ? M->budget - other : 0;
    size_t nc = *cap ? *cap : 1024; while (nc < need) nc += nc / 2 + 1;
    if ((uint64_t)nc * elem > room) {                               /* near the cap: take half of what is left, or need */
        uint64_t half = (room / elem + *cap) / 2; nc = half > need ? (size_t)half : need;
        if ((uint64_t)nc * elem > room) return 0;
    }
    void *q = realloc(*p, nc * elem); if (!q) fx_die("realloc %zu", nc * elem);
    *p = q; M->caps = other + (uint64_t)nc * elem; *cap = nc; if (M->caps > M->peak) M->peak = M->caps; return 1;
}
static void fc_mem_refuse(const char *what, const char *name, uint64_t need, const fc_Mem *M) {
    printf("CHECK_MEM=REFUSED %s %s: one row needs %.6g GB of held memory, the cap --mem-gb %.6g leaves %.6g GB\n", what, name, need / 1e9, fc_MEMGB,
           M->budget == UINT64_MAX ? -1.0 : M->budget / 1e9);
    exit(4);
}
/* one slice of a held layer: rows, their stream bytes, and (t) per row a mark counter (u32 per slot) + touched (u32) */
typedef struct { char kind; int k; int marks; size_t nrow, keycap, offcap, bcap; uint64_t *key; size_t *off; uint8_t *buf; uint64_t bytes; } fc_RL;
static size_t fc_rl_extra(const fc_RL *L, uint64_t key) { return L->marks ? 4 * (size_t)fx_npar[L->k][fc_rowpar((uint32_t)(key >> 8), (int)(key & 255))] + 4 : 0; }
/* the rows of R from its position until the cap: returns the rows loaded (the caller peeks the first key not loaded) */
static size_t fc_rl_slice(fc_SR *R, fc_RL *L, fc_Mem *M, const char *name) {
    L->nrow = 0; L->bytes = 0;
    size_t *ro = NULL, rocap = 0, blen, c; const uint8_t *base; int full = 0;
    while (!full && (c = fc_sr_chunk(R, &base, &ro, &rocap, &blen))) {
        size_t take = 0, tb = 0;
        for (size_t i = 0; i < c; i++) {
            uint64_t key; memcpy(&key, base + ro[i], 8);
            size_t end = i + 1 < c ? ro[i + 1] : blen, rb = end - ro[i], ex = fc_rl_extra(L, key);
            if (!fc_mem_grow(M, (void **)&L->buf, &L->bcap, L->bytes + rb + ex, 1) || !fc_mem_grow(M, (void **)&L->key, &L->keycap, L->nrow + 1, 8)
                || !fc_mem_grow(M, (void **)&L->off, &L->offcap, L->nrow + 1, sizeof(size_t))) {
                if (!L->nrow) fc_mem_refuse("held layer", name, rb + ex + 16, M);
                full = 1; break;
            }
            memcpy(L->buf + L->bytes, base + ro[i], rb); if (ex) memset(L->buf + L->bytes + rb, 0, ex);
            L->key[L->nrow] = key; L->off[L->nrow] = L->bytes; L->nrow++; L->bytes += rb + ex; take++; tb = end;
        }
        if (take) fc_sr_consume(R, tb, take);
    }
    free(ro); return L->nrow;
}
static ssize_t fc_rl_idx(const fc_RL *L, uint64_t key) {
    size_t a = 0, b = L->nrow; while (a < b) { size_t m = (a + b) / 2; if (L->key[m] < key) a = m + 1; else b = m; }
    return (a < L->nrow && L->key[a] == key) ? (ssize_t)a : -1;
}
static void fc_rl_free(fc_RL *L) { free(L->buf); free(L->key); free(L->off); memset(L, 0, sizeof *L); }
static uint64_t fc_sr_peek_key(fc_SR *R, int *ok) {   /* the key of the next unconsumed row, without consuming it */
    size_t *ro = NULL, rocap = 0, blen; const uint8_t *base; size_t c = fc_sr_chunk(R, &base, &ro, &rocap, &blen);
    uint64_t k = UINT64_MAX; *ok = 0; if (c) { memcpy(&k, base + ro[0], 8); *ok = 1; } free(ro); return k;
}

/* ---------------- options ---------------- */
static const char *fc_opt(int argc, char **argv, const char *name) {
    for (int i = 2; i + 1 < argc; i++) if (!strcmp(argv[i], name)) return argv[i + 1];
    return NULL;
}
static uint64_t fc_optu(int argc, char **argv, const char *name) { const char *s = fc_opt(argc, argv, name); return s ? strtoull(s, NULL, 10) : 0; }
static void fc_check_known(int argc, char **argv, const char *const *ok) {
    for (int i = 2; i < argc; i++) {
        if (strncmp(argv[i], "--", 2)) continue;
        int f = 0; for (int j = 0; ok[j]; j++) if (!strcmp(argv[i], ok[j])) f = 1;
        if (!f) fx_die("unknown option %s", argv[i]);
        i++;
    }
}
/* the stream digest of an input vs the --X-sha expectation: 1 ok / no expectation, 0 mismatch */
static int fc_sha_ok(int argc, char **argv, const char *x, const char *got, int *nexp) {
    char o[32]; snprintf(o, sizeof o, "--%s-sha", x); const char *e = fc_opt(argc, argv, o);
    if (!e) return 1;
    (*nexp)++;
    if (strcmp(e, got)) { printf("INPUT_SHA_MISMATCH %s expected %s read %s\n", x, e, got); return 0; }
    return 1;
}
static int fc_bytes_ok(int argc, char **argv, const char *x, uint64_t got) {
    char o[32]; snprintf(o, sizeof o, "--%s-bytes", x); const char *e = fc_opt(argc, argv, o);
    if (!e) return 1;
    if (strtoull(e, NULL, 10) != got) { printf("INPUT_BYTES_MISMATCH %s expected %s read %llu\n", x, e, (unsigned long long)got); return 0; }
    return 1;
}

/* ---------------- parallel row processing over a chunk (the stream hash runs beside the workers) ---------------- */
typedef void (*fc_rowfn)(int t, const uint8_t *row, void *ctx);
static struct { const uint8_t *b; const size_t *ro; size_t nr; fc_rowfn fn; void *ctx; } fc_PJ;
static void *fc_pwork(void *a) {
    int t = (int)(intptr_t)a; size_t lo = fc_PJ.nr * (size_t)t / fx_NT, hi = fc_PJ.nr * (size_t)(t + 1) / fx_NT;
    for (size_t r = lo; r < hi; r++) fc_PJ.fn(t, fc_PJ.b + fc_PJ.ro[r], fc_PJ.ctx);
    return NULL;
}
static struct { fc_SR *R; size_t blen; } fc_HJ;
static void *fc_hwork(void *a) { (void)a; fx_sha_upd(&fc_HJ.R->sha, fc_HJ.R->buf + fc_HJ.R->pos, fc_HJ.blen); return NULL; }
static void fc_run_chunk(fc_SR *R, const uint8_t *b, const size_t *ro, size_t nr, size_t blen, fc_rowfn fn, void *ctx) {
    fc_PJ.b = b; fc_PJ.ro = ro; fc_PJ.nr = nr; fc_PJ.fn = fn; fc_PJ.ctx = ctx; fc_HJ.R = R; fc_HJ.blen = blen;
    pthread_t th[257], hh;
    if (pthread_create(&hh, NULL, fc_hwork, NULL)) fx_die("pthread");
    for (int t = 0; t < fx_NT; t++) if (pthread_create(&th[t], NULL, fc_pwork, (void *)(intptr_t)t)) fx_die("pthread");
    for (int t = 0; t < fx_NT; t++) pthread_join(th[t], NULL);
    pthread_join(hh, NULL);
    R->pos += blen; R->nbytes += blen; R->rows += nr;          /* hashed by hwork */
}

/* ================= cut: I1 (f with g), I4 + I6 (f with t) ================= */
typedef struct { fc_U4 S, Fs, Ts; long fstates, missg, bad, i4bad; uint32_t cm; int ok, orb; uint64_t L; uint8_t lt[64]; char pad[64]; } fc_CutT;
static struct { int k, pass, isT; uint64_t lo, hi; fc_RL *H; fc_CutT *ts; } fc_CJ;
static void fc_cut_row(int t, const uint8_t *row, void *ctx) {
    (void)ctx; fc_CutT *s = &fc_CJ.ts[t]; int k = fc_CJ.k; uint64_t key; memcpy(&key, row, 8);
    uint32_t C = (uint32_t)(key >> 8); int l = (int)(key & 255);
    if (C != s->cm) {
        s->cm = C; s->ok = fc_canon48_orbit(C, &s->orb); s->L = fc_lasts_of(C);
        if (s->ok) for (uint64_t q = s->L; q; q &= q - 1) { int x = __builtin_ctzll(q); s->lt[x] = (uint8_t)fc_lt48(C, x); }
    }
    if (!s->ok) { if (!fc_CJ.pass) s->bad++; return; }                    /* the f row's mask must be 48-canonical (counted in pass 0 only) */
    int fm = 0; for (uint64_t q = s->L; q; q &= q - 1) if (s->lt[__builtin_ctzll(q)] == l) fm++;
    if (!fm) { if (!fc_CJ.pass) s->bad++; return; }                         /* the f row's last must be a representative last of its mask (pass 0) */
    uint32_t cm; int cl; fc_cls384(C, l, &cm, &cl); uint64_t gk = (uint64_t)cm << 8 | (uint64_t)cl;
    if (gk < fc_CJ.lo || gk >= fc_CJ.hi) return;                               /* checked in the pass whose slice holds gk */
    s->fstates += fm;
    int w = fc_rowpar(C, l), W = fx_npar[k][w]; const uint8_t *fv = row + 8;
    const uint8_t *gv = NULL; ssize_t ta = -1; const uint8_t *tv = NULL;
    if (!fc_CJ.isT) { ssize_t i = fc_rl_idx(fc_CJ.H, gk); if (i < 0) { s->missg++; return; } gv = fc_CJ.H->buf + fc_CJ.H->off[i]; }
    if (fc_rowpar(cm, cl) != w) { s->bad++; return; }                      /* the 384 class key must have the f row's budget parity */
    if (fc_CJ.isT) { ta = fc_rl_idx(fc_CJ.H, gk); if (ta >= 0) tv = fc_CJ.H->buf + fc_CJ.H->off[ta] + 8; }
    uint8_t *mk = NULL;
    if (ta >= 0) { int Wt = fx_npar[k][fc_rowpar(cm, cl)]; mk = fc_CJ.H->buf + fc_CJ.H->off[ta] + 8 + 28 * (size_t)Wt; }   /* the slice's counters */
    for (int j = 0; j < W; j++) {
        const uint8_t *p = fv + 24 * (size_t)j; if (fc_v24_zero(p)) continue;
        fc_U4 f = fc_u4_v24(p), wgt = fc_u4_mul64(&f, (uint64_t)s->orb * (uint64_t)fm);
        if (gv) { fc_U4 g = fc_u4_v24(gv + 8 + 24 * (size_t)fc_gidx(k, w, j)), pr = fc_u4_mul(&wgt, &g); fc_u4_add(&s->S, &pr); }
        fc_u4_add(&s->Fs, &wgt);
        if (!fc_CJ.isT) continue;
        if (ta < 0) { s->i4bad++; continue; }
        fc_U4 tt = fc_u4_v24(tv + 24 * (size_t)j), pr = fc_u4_mul(&wgt, &tt); fc_u4_add(&s->Ts, &pr);
        __atomic_fetch_add((uint32_t *)(void *)(mk + 4 * (size_t)j), (uint32_t)fm, __ATOMIC_RELAXED);
        __atomic_store_n((uint32_t *)(void *)(mk + 4 * (size_t)W), 1u, __ATOMIC_RELAXED);
    }
}
static int fc_cmd_cut(int argc, char **argv) {
    static const char *const ok[] = {"--pl", "--b0", "--k", "--f", "--g", "--t", "--N", "--tail", "--threads", "--mem-gb", "--held-bytes", "--f-sha", "--g-sha", "--t-sha", "--f-bytes", "--g-bytes", "--t-bytes", NULL};
    fc_check_known(argc, argv, ok);
    int k = atoi(fc_opt(argc, argv, "--k") ? fc_opt(argc, argv, "--k") : "-1"); const char *fd = fc_opt(argc, argv, "--f"), *gd = fc_opt(argc, argv, "--g"), *td = fc_opt(argc, argv, "--t");
    if (k < 0 || k > fx_n || !fd || (!gd && !td)) fx_die("usage: foldcut cut --pl .. --b0 .. --k K --f FDIR [--g GDIR] [--t TDIR] [--N DEC] [--tail DEC]");
    if (gd && td) fx_die("cut: give --g or --t, not both (one held layer per call)");
    fc_U4 N, tail; int haveN = 0, havetail = 0;
    if (fc_opt(argc, argv, "--N")) { if (!fc_u4_parse(fc_opt(argc, argv, "--N"), &N)) fx_die("--N"); haveN = 1; }
    if (fc_opt(argc, argv, "--tail")) { if (!fc_u4_parse(fc_opt(argc, argv, "--tail"), &tail)) fx_die("--tail"); havetail = 1; }
    memset(&fc_CJ, 0, sizeof fc_CJ); fc_CJ.k = k; fc_CJ.isT = td != NULL;
    fc_Mem M; fc_mem_init(&M);
    fc_RL H; memset(&H, 0, sizeof H); H.kind = fc_CJ.isT ? 't' : 'g'; H.k = k; H.marks = fc_CJ.isT; fc_CJ.H = &H;
    fc_SR HR; fc_sr_open(&HR, fc_CJ.isT ? td : gd, H.kind, k, 64u << 20, fc_CJ.isT ? "t" : "g");
    fc_CJ.ts = fx_xcalloc(fx_NT, sizeof(fc_CutT)); for (int t = 0; t < fx_NT; t++) fc_CJ.ts[t].cm = 0xffffffffu;
    char fsha[65] = "", f0[65] = ""; uint64_t fbytes = 0, frows = 0; long fbad = 0, i4bad = 0, i4rows = 0; int fchanged = 0, passes = 0;
    for (uint64_t lo = 0;;) {
        size_t nr = fc_rl_slice(&HR, &H, &M, fc_CJ.isT ? "t" : "g"); int more; uint64_t hi = fc_sr_peek_key(&HR, &more); if (!more) hi = UINT64_MAX;
        if (!nr && passes) break;
        fc_CJ.lo = lo; fc_CJ.hi = hi; fc_CJ.pass = passes;
        fc_SR R; fc_sr_open(&R, fd, 'f', k, 64u << 20, "f");
        size_t *ro = NULL, rocap = 0, blen, c; const uint8_t *base;
        while ((c = fc_sr_chunk(&R, &base, &ro, &rocap, &blen))) fc_run_chunk(&R, base, ro, c, blen, fc_cut_row, NULL);
        fx_sha_hex(&R.sha, fsha); free(ro);
        if (!passes) { memcpy(f0, fsha, 65); fbytes = R.nbytes; frows = R.rows; fbad = R.bad; }
        else if (strcmp(f0, fsha) || fbytes != R.nbytes) fchanged = 1;
        fc_sr_free(&R);
        if (fc_CJ.isT) for (size_t a = 0; a < H.nrow; a++) {   /* I4 on this slice: marks recomputed from f == stored marks */
            uint64_t key = H.key[a]; int W = fx_npar[k][fc_rowpar((uint32_t)(key >> 8), (int)(key & 255))]; i4rows++;
            const uint8_t *row = H.buf + H.off[a], *mrow = row + 8 + 24 * (size_t)W, *cnt = row + 8 + 28 * (size_t)W;
            uint32_t touched; memcpy(&touched, cnt + 4 * (size_t)W, 4);
            if (!touched) { i4bad++; continue; }
            for (int j = 0; j < W; j++) { uint32_t m, e; memcpy(&m, mrow + 4 * (size_t)j, 4); memcpy(&e, cnt + 4 * (size_t)j, 4); if (m != e) i4bad++; }
        }
        passes++; lo = hi;
        if (hi == UINT64_MAX) break;
    }
    char hsha[65]; fx_sha_hex(&HR.sha, hsha); uint64_t hbytes = HR.nbytes; long hbad = HR.bad; fc_sr_free(&HR);
    fc_U4 S = {{0}}, Fs = {{0}}, Ts = {{0}}; long fstates = 0, missg = 0, bad = fbad + hbad;
    for (int t = 0; t < fx_NT; t++) { fc_u4_add(&S, &fc_CJ.ts[t].S); fc_u4_add(&Fs, &fc_CJ.ts[t].Fs); fc_u4_add(&Ts, &fc_CJ.ts[t].Ts); fstates += fc_CJ.ts[t].fstates; missg += fc_CJ.ts[t].missg; bad += fc_CJ.ts[t].bad; i4bad += fc_CJ.ts[t].i4bad; }
    fprintf(stderr, "FOLDCUT_MEM cmd=cut held=%c k=%d passes=%d held_peak_bytes=%llu cap_gb=%g\n", H.kind, k, passes, (unsigned long long)M.peak, fc_MEMGB);
    if (fchanged) printf("INPUT_CHANGED_BETWEEN_PASSES f: pass 0 read sha256 %s, a later pass read %s\n", f0, fsha);
    int nexp = 0, inok = fc_sha_ok(argc, argv, "f", f0, &nexp) && fc_bytes_ok(argc, argv, "f", fbytes) && !fchanged;
    if (!fc_CJ.isT) inok = fc_sha_ok(argc, argv, "g", hsha, &nexp) && fc_bytes_ok(argc, argv, "g", hbytes) && inok;
    else inok = fc_sha_ok(argc, argv, "t", hsha, &nexp) && fc_bytes_ok(argc, argv, "t", hbytes) && inok;
    fc_rl_free(&H);
    char s1[100], s2[100], s3[100];
    printf("CUT k=%d g=%d t=%d frows=%llu fstates=%ld S=%s Fs=%s Ts=%s i4_rows=%ld i4_bad=%ld miss_g=%ld bad=%ld inputs_sha_checked=%d inputs_ok=%d sha_f=%s sha_g=%s sha_t=%s\n",
           k, !fc_CJ.isT, fc_CJ.isT, (unsigned long long)frows, fstates, !fc_CJ.isT ? fc_u4_dec(&S, s1) : "-", fc_u4_dec(&Fs, s2), fc_CJ.isT ? fc_u4_dec(&Ts, s3) : "-",
           fc_CJ.isT ? i4rows : 0L, fc_CJ.isT ? i4bad : 0L, missg, bad, nexp, inok, f0, !fc_CJ.isT ? hsha : "-", fc_CJ.isT ? hsha : "-");
    int fail = (missg || bad || i4bad || !inok);
    if (haveN && !fc_CJ.isT && fc_u4_cmp(&S, &N)) { printf("I1 layer %d: sum %s != N %s\n", k, fc_u4_dec(&S, s1), fc_u4_dec(&N, s2)); fail = 1; }
    if (havetail && fc_CJ.isT) { fc_U4 want = tail; fc_u4_add(&want, &Fs); if (fc_u4_cmp(&Ts, &want)) { printf("I6 layer %d: %s != %s\n", k, fc_u4_dec(&Ts, s1), fc_u4_dec(&want, s2)); fail = 1; } }
    printf("CHECK_CUT_%s_K%d=%s\n", fc_CJ.isT ? "T" : "G", k, fail ? "FAIL" : "PASS");
    return fail;
}

/* ================= rec: I2 (g) and I3 (t), a window of the current layer at a time ================= */
/* exact 192-bit LE subtraction in place; returns the borrow (1 = the true value went below zero) */
static int fc_v24_sub(uint8_t *a, const uint8_t *b) {
    uint64_t x[3], y[3], br = 0; memcpy(x, a, 24); memcpy(y, b, 24);
    for (int i = 0; i < 3; i++) { uint64_t d = x[i] - y[i]; uint64_t b1 = x[i] < y[i]; uint64_t d2 = d - br; uint64_t b2 = d < br; x[i] = d2; br = b1 | b2; }
    memcpy(a, x, 24); return (int)br;
}
static int fc_v24_sub1(uint8_t *a) { static const uint8_t one[24] = {1}; return fc_v24_sub(a, one); }
typedef struct { long slots, bad, chmiss, mslots; fc_U4 root; int haveroot; char pad[64]; } fc_RecT;
typedef struct { uint64_t ck; uint32_t row; uint8_t cc, cw, pad[2]; } fc_Req;
static int fc_req_cmp(const void *a, const void *b) { uint64_t x = ((const fc_Req *)a)->ck, y = ((const fc_Req *)b)->ck; return x < y ? -1 : x > y; }
/* the window: rows (stream bytes) each followed by W flag bytes (bit 0 = the running difference went below zero,
 * bit 1 = a t child is missing / unmarked / of the wrong parity), padded to 8; requests per thread, sorted */
#define FC_FL_DEAD 1
#define FC_FL_TOK 2
static struct {
    char kind; int k; fc_RecT *ts;
    uint8_t *wb; size_t wbcap, nrow, rocap; uint64_t wbytes, *roff;
    fc_Req **rq; size_t *nrq, *rqcap, *cur, *rlo, *rhi;
    const uint8_t *cb; const size_t *cro; size_t cnr; uint64_t clast;     /* the child chunk being merged */
} fc_RJ;
static size_t fc_rec_rowbytes(uint64_t key) { return fc_rsz(fc_RJ.kind, fc_RJ.k, key); }
static size_t fc_rec_flagbytes(int W) { return ((size_t)W + 7) & ~(size_t)7; }
static void fc_rec_init_row(int t, size_t r) {   /* the requests of row r; the running differences start at the stored values */
    fc_RecT *s = &fc_RJ.ts[t]; int k = fc_RJ.k; uint8_t *row = fc_RJ.wb + fc_RJ.roff[r]; uint64_t key; memcpy(&key, row, 8);
    uint32_t m = (uint32_t)(key >> 8); int l = (int)(key & 255), w = fc_rowpar(m, l), W = fc_rowW(fc_RJ.kind, k, w);
    uint8_t *v = row + 8, *fc_fl = row + fc_rec_rowbytes(key);
    memset(fc_fl, 0, fc_rec_flagbytes(W));
    if (key == FX_START && k == 0) { s->root = fc_u4_v24(v); s->haveroot = 1; }   /* before the differences overwrite it */
    if (k < fx_n) for (int u = 0; u < fx_n; u++) {
        if ((m >> u) & 1) continue;
        for (int o = 0; o < 2; o++) {
            int en = o ? fx_pb[u] : fx_pa[u], x = o ? fx_pa[u] : fx_pb[u], c = fx_cls_of[FX_POP(l ^ en)];
            if (c < 0) continue;
            uint32_t cm; int cl; fc_cls384(m | (1u << u), x, &cm, &cl);
            fc_Req q; q.ck = (uint64_t)cm << 8 | (uint64_t)cl; q.row = (uint32_t)r; q.cc = (uint8_t)c; q.cw = (uint8_t)fc_rowpar(cm, cl); q.pad[0] = q.pad[1] = 0;
            fc_RJ.rq[t][fc_RJ.nrq[t]++] = q;
        }
    }
    for (int j = 0; j < W; j++) {
        if (fc_RJ.kind == 'g') {
            if (k == fx_n && fx_blist[fx_n][fc_GALL ? j : fx_plist[fx_n][w][j]] == fx_RR - 1 && fc_v24_sub1(v + 24 * (size_t)j)) fc_fl[j] |= FC_FL_DEAD;   /* the seed 1 */
        } else {
            uint32_t mk; memcpy(&mk, v + 24 * (size_t)W + 4 * (size_t)j, 4);
            if (!mk) { if (!fc_v24_zero(v + 24 * (size_t)j)) s->bad++; continue; }   /* t = 0 off the marks */
            if (fc_v24_sub1(v + 24 * (size_t)j)) fc_fl[j] |= FC_FL_DEAD;                     /* t = 1 + ... */
        }
    }
}
static void fc_rec_apply(int t, const fc_Req *q, const uint8_t *cr) {   /* one child (cr = its row, NULL if absent) into row q->row */
    fc_RecT *s = &fc_RJ.ts[t]; int k = fc_RJ.k; uint8_t *row = fc_RJ.wb + fc_RJ.roff[q->row]; uint64_t key; memcpy(&key, row, 8);
    uint32_t m = (uint32_t)(key >> 8); int l = (int)(key & 255), w = fc_rowpar(m, l), W = fc_rowW(fc_RJ.kind, k, w);
    uint8_t *v = row + 8, *fc_fl = row + fc_rec_rowbytes(key);
    if (fc_RJ.kind == 'g' && fc_GALL) {   /* every slot; the child row is all-states too, so its slot is bpos of the stepped budget */
        if (!cr) { s->chmiss++; return; }
        for (int j = 0; j < W; j++) {
            int y = fc_child_slot_all(k, j, q->cc); if (y < 0) continue;
            if (fc_v24_sub(v + 24 * (size_t)j, cr + 8 + 24 * (size_t)y)) fc_fl[j] |= FC_FL_DEAD;
        }
    } else if (fc_RJ.kind == 'g') {
        if (!cr) { s->chmiss++; return; }                                 /* I2: every child request of a g row must find its child row */
        for (int j = 0; j < W; j++) {
            int wc, y = fc_child_slot(k, w, j, q->cc, &wc); if (y < 0) continue;
            if (q->cw != wc) { s->bad++; continue; }                        /* the child class must have the parity of the stepped budget slot */
            if (fc_v24_sub(v + 24 * (size_t)j, cr + 8 + 24 * (size_t)y)) fc_fl[j] |= FC_FL_DEAD;
        }
    } else {
        for (int j = 0; j < W; j++) {
            uint32_t mk; memcpy(&mk, v + 24 * (size_t)W + 4 * (size_t)j, 4); if (!mk) continue;
            int wc, y = fc_child_slot(k, w, j, q->cc, &wc); if (y < 0) continue;
            if (q->cw != wc) { fc_fl[j] |= FC_FL_TOK; continue; }
            int Wc = fx_npar[k + 1][wc]; uint32_t cmk = 0;
            if (cr) memcpy(&cmk, cr + 8 + 24 * (size_t)Wc + 4 * (size_t)y, 4);
            if (!cr || !cmk) fc_fl[j] |= FC_FL_TOK;
            else if (fc_v24_sub(v + 24 * (size_t)j, cr + 8 + 24 * (size_t)y)) fc_fl[j] |= FC_FL_DEAD;
        }
    }
}
static void fc_rec_final_row(int t, size_t r) {
    fc_RecT *s = &fc_RJ.ts[t]; int k = fc_RJ.k; uint8_t *row = fc_RJ.wb + fc_RJ.roff[r]; uint64_t key; memcpy(&key, row, 8);
    int w = fc_rowpar((uint32_t)(key >> 8), (int)(key & 255)), W = fc_rowW(fc_RJ.kind, k, w); const uint8_t *v = row + 8, *fc_fl = row + fc_rec_rowbytes(key);
    for (int j = 0; j < W; j++) {
        if (fc_RJ.kind == 'g') { s->slots++; if ((fc_fl[j] & FC_FL_DEAD) || !fc_v24_zero(v + 24 * (size_t)j)) s->bad++; }
        else {
            uint32_t mk; memcpy(&mk, v + 24 * (size_t)W + 4 * (size_t)j, 4); if (!mk) continue;
            s->mslots++; if (fc_fl[j] || !fc_v24_zero(v + 24 * (size_t)j)) s->bad++;
        }
    }
}
static uint64_t fc_chunk_key(size_t i) { uint64_t x; memcpy(&x, fc_RJ.cb + fc_RJ.cro[i], 8); return x; }
static void *fc_rec_merge_work(void *a) {   /* thread t: its sorted requests against the child chunk (gallop + bsearch) */
    int t = (int)(intptr_t)a; const fc_Req *Q = fc_RJ.rq[t]; size_t q = fc_RJ.cur[t], nq = fc_RJ.nrq[t], r = 0;
    while (q < nq && Q[q].ck <= fc_RJ.clast) {
        uint64_t x = Q[q].ck;
        if (fc_chunk_key(r) < x) {
            size_t step = 1, lo = r; while (lo + step < fc_RJ.cnr && fc_chunk_key(lo + step) < x) { lo += step; step *= 2; }
            size_t hi = lo + step < fc_RJ.cnr ? lo + step : fc_RJ.cnr - 1;    /* chunk_key(lo) < x <= chunk_key(hi) */
            while (hi - lo > 1) { size_t md = (lo + hi) / 2; if (fc_chunk_key(md) < x) lo = md; else hi = md; }
            r = hi;
        }
        fc_rec_apply(t, &Q[q], fc_chunk_key(r) == x ? fc_RJ.cb + fc_RJ.cro[r] : NULL);
        q++;
    }
    fc_RJ.cur[t] = q; return NULL;
}
static void *fc_rec_init_work(void *a) { int t = (int)(intptr_t)a; fc_RJ.nrq[t] = 0; for (size_t r = fc_RJ.rlo[t]; r < fc_RJ.rhi[t]; r++) fc_rec_init_row(t, r); qsort(fc_RJ.rq[t], fc_RJ.nrq[t], sizeof(fc_Req), fc_req_cmp); fc_RJ.cur[t] = 0; return NULL; }
static void *fc_rec_rest_work(void *a) {   /* requests past the last child row: absent; then every row's verdict */
    int t = (int)(intptr_t)a; for (size_t q = fc_RJ.cur[t]; q < fc_RJ.nrq[t]; q++) fc_rec_apply(t, &fc_RJ.rq[t][q], NULL); fc_RJ.cur[t] = fc_RJ.nrq[t];
    for (size_t r = fc_RJ.rlo[t]; r < fc_RJ.rhi[t]; r++) fc_rec_final_row(t, r);
    return NULL;
}
static struct { const uint8_t *p; uint64_t z; fx_SHA *sha; } fc_WH;
static void *fc_win_hash(void *a) { (void)a; fx_sha_upd(fc_WH.sha, fc_WH.p, fc_WH.z); return NULL; }
static void fc_run_threads(void *(*fn)(void *)) {
    pthread_t th[257]; for (int t = 0; t < fx_NT; t++) if (pthread_create(&th[t], NULL, fn, (void *)(intptr_t)t)) fx_die("pthread");
    for (int t = 0; t < fx_NT; t++) pthread_join(th[t], NULL);
}
/* the g_k keys stream for "every t row is a g row", read once across the windows */
static struct { fc_SR G; const uint8_t *base; size_t *ro, rocap, blen, c, gi; int done; } fc_GKS;
static int fc_gks_peek(uint64_t *key) {
    while (!fc_GKS.done && fc_GKS.gi == fc_GKS.c) { if (fc_GKS.c) fc_sr_consume(&fc_GKS.G, fc_GKS.blen, fc_GKS.c); fc_GKS.c = fc_sr_chunk(&fc_GKS.G, &fc_GKS.base, &fc_GKS.ro, &fc_GKS.rocap, &fc_GKS.blen); fc_GKS.gi = 0; if (!fc_GKS.c) fc_GKS.done = 1; }
    if (fc_GKS.done) return 0;
    memcpy(key, fc_GKS.base + fc_GKS.ro[fc_GKS.gi], 8); return 1;
}
static int fc_cmd_rec(int argc, char **argv) {
    static const char *const ok[] = {"--pl", "--b0", "--kind", "--k", "--cur", "--child", "--gkeys", "--threads", "--mem-gb", "--held-bytes", "--cur-sha", "--child-sha", "--gkeys-sha", "--cur-bytes", "--child-bytes", "--gkeys-bytes", NULL};
    fc_check_known(argc, argv, ok);
    const char *ks = fc_opt(argc, argv, "--kind"), *cd = fc_opt(argc, argv, "--cur"), *chd = fc_opt(argc, argv, "--child"), *gkd = fc_opt(argc, argv, "--gkeys");
    int k = atoi(fc_opt(argc, argv, "--k") ? fc_opt(argc, argv, "--k") : "-1");
    if (!ks || (ks[0] != 'g' && ks[0] != 't') || k < 0 || k > fx_n || !cd || (k < fx_n && !chd) || (ks[0] == 't' && !gkd))
        fx_die("usage: foldcut rec --kind g|t --k K --cur DIR [--child DIR (k < n)] [--gkeys GDIR (t)]");
    memset(&fc_RJ, 0, sizeof fc_RJ); fc_RJ.kind = ks[0]; fc_RJ.k = k;
    fc_RJ.ts = fx_xcalloc(fx_NT, sizeof(fc_RecT)); fc_RJ.rq = fx_xcalloc(fx_NT, sizeof(fc_Req *)); fc_RJ.nrq = fx_xcalloc(fx_NT, sizeof(size_t)); fc_RJ.rqcap = fx_xcalloc(fx_NT, sizeof(size_t));
    fc_RJ.cur = fx_xcalloc(fx_NT, sizeof(size_t)); fc_RJ.rlo = fx_xcalloc(fx_NT, sizeof(size_t)); fc_RJ.rhi = fx_xcalloc(fx_NT, sizeof(size_t));
    fc_Mem M; fc_mem_init(&M);
    const size_t reqmax = k < fx_n ? 2 * (size_t)(fx_n - k) : 0;          /* child requests per row, at most */
    fc_SR R; fc_sr_open(&R, cd, fc_RJ.kind, k, 64u << 20, "cur"); fx_SHA csh; fx_sha_init(&csh);
    if (fc_RJ.kind == 't') { memset(&fc_GKS, 0, sizeof fc_GKS); fc_sr_open(&fc_GKS.G, gkd, 'g', k, 64u << 20, "gkeys"); }
    char c0[65] = "", cx[65] = ""; uint64_t cbytes0 = 0; long cbad0 = 0; int cchanged = 0, windows = 0; long notg = 0; uint64_t reqres = 0;
    size_t *ro = NULL, rocap = 0, blen, c; const uint8_t *base;
    int eof = 0;
    while (!eof) {
        /* 1. the window: whole rows (+ flags, + the room their requests may need) until the cap */
        fc_RJ.nrow = 0; fc_RJ.wbytes = 0; reqres = 0; int full = 0;
        while (!full) {
            c = fc_sr_chunk(&R, &base, &ro, &rocap, &blen); if (!c) { eof = 1; break; }
            size_t take = 0, tb = 0;
            for (size_t i = 0; i < c; i++) {
                uint64_t key; memcpy(&key, base + ro[i], 8); size_t end = i + 1 < c ? ro[i + 1] : blen, rb = end - ro[i];
                int W = fc_rowW(fc_RJ.kind, k, fc_rowpar((uint32_t)(key >> 8), (int)(key & 255))); size_t fb = fc_rec_flagbytes(W), rq = reqmax * sizeof(fc_Req);
                M.caps += rq;   /* reserve the row's request room before growing the window buffers */
                if (!fc_mem_grow(&M, (void **)&fc_RJ.wb, &fc_RJ.wbcap, fc_RJ.wbytes + rb + fb, 1) || !fc_mem_grow(&M, (void **)&fc_RJ.roff, &fc_RJ.rocap, fc_RJ.nrow + 1, 8)) {
                    M.caps -= rq; if (!fc_RJ.nrow) fc_mem_refuse("window row", "cur", rb + fb + 8 + rq, &M);
                    full = 1; break;
                }
                reqres += rq; memcpy(fc_RJ.wb + fc_RJ.wbytes, base + ro[i], rb); fc_RJ.roff[fc_RJ.nrow++] = fc_RJ.wbytes; fc_RJ.wbytes += rb + fb; take++; tb = end;
                if (M.caps > M.peak) M.peak = M.caps;
            }
            if (take) fc_sr_skip(&R, tb, take);          /* hashed below from the window copy */
        }
        if (!fc_RJ.nrow && windows) break;
        /* 2. requests (parallel), rows split evenly over the threads; the window's stream bytes are hashed first, before the workers start */
        for (int t = 0; t < fx_NT; t++) { fc_RJ.rlo[t] = fc_RJ.nrow * (size_t)t / fx_NT; fc_RJ.rhi[t] = fc_RJ.nrow * (size_t)(t + 1) / fx_NT;
            size_t need = (fc_RJ.rhi[t] - fc_RJ.rlo[t]) * reqmax; if (need > fc_RJ.rqcap[t]) { free(fc_RJ.rq[t]); fc_RJ.rq[t] = fx_xmalloc(sizeof(fc_Req) * need + 1); fc_RJ.rqcap[t] = need; } }
        /* the window's stream bytes, in order, before init overwrites the values with running differences */
        for (size_t r = 0; r < fc_RJ.nrow; r++) { uint64_t key; memcpy(&key, fc_RJ.wb + fc_RJ.roff[r], 8); fx_sha_upd(&csh, fc_RJ.wb + fc_RJ.roff[r], fc_rec_rowbytes(key)); }
        fc_run_threads(fc_rec_init_work);
        /* 3. the child layer, streamed once for this window, merged with the requests */
        if (k < fx_n) {
            fc_SR C; fc_sr_open(&C, chd, fc_RJ.kind, k + 1, 64u << 20, "child"); size_t *cro = NULL, crocap = 0, cblen, cc; const uint8_t *cbase;
            while ((cc = fc_sr_chunk(&C, &cbase, &cro, &crocap, &cblen))) {
                fc_RJ.cb = cbase; fc_RJ.cro = cro; fc_RJ.cnr = cc; fc_RJ.clast = 0; memcpy(&fc_RJ.clast, cbase + cro[cc - 1], 8);
                fc_WH.p = cbase; fc_WH.z = cblen; fc_WH.sha = &C.sha; pthread_t h2; if (pthread_create(&h2, NULL, fc_win_hash, NULL)) fx_die("pthread");
                fc_run_threads(fc_rec_merge_work); pthread_join(h2, NULL);
                fc_sr_skip(&C, cblen, cc);
            }
            fx_sha_hex(&C.sha, cx); free(cro);
            if (!windows) { memcpy(c0, cx, 65); cbytes0 = C.nbytes; cbad0 = C.bad; }
            else if (strcmp(c0, cx) || cbytes0 != C.nbytes) cchanged = 1;
            fc_sr_free(&C);
        }
        fc_run_threads(fc_rec_rest_work);
        /* 4. (t) every t row of the window is a g row */
        if (fc_RJ.kind == 't') for (size_t r = 0; r < fc_RJ.nrow; r++) {
            uint64_t tk, gk; memcpy(&tk, fc_RJ.wb + fc_RJ.roff[r], 8);
            while (fc_gks_peek(&gk) && gk < tk) fc_GKS.gi++;
            if (fc_gks_peek(&gk) && gk == tk) fc_GKS.gi++; else notg++;
        }
        M.caps -= reqres; windows++;
        if (eof) break;
    }
    free(ro);
    char csha[65]; fx_sha_hex(&csh, csha); uint64_t curbytes = R.nbytes, currows = R.rows; long sbad = R.bad + cbad0; fc_sr_free(&R);
    long slots = 0, viol = 0, chmiss = 0, mslots = 0; fc_U4 root = {{0}}; int haveroot = 0;
    for (int t = 0; t < fx_NT; t++) { slots += fc_RJ.ts[t].slots; viol += fc_RJ.ts[t].bad; chmiss += fc_RJ.ts[t].chmiss; mslots += fc_RJ.ts[t].mslots; if (fc_RJ.ts[t].haveroot) { root = fc_RJ.ts[t].root; haveroot = 1; } }
    fprintf(stderr, "FOLDCUT_MEM cmd=rec kind=%c k=%d windows=%d child_passes=%d held_peak_bytes=%llu cap_gb=%g\n", fc_RJ.kind, k, windows, k < fx_n ? windows : 0, (unsigned long long)M.peak, fc_MEMGB);
    if (cchanged) printf("INPUT_CHANGED_BETWEEN_PASSES child: pass 0 read sha256 %s, a later pass read %s\n", c0, cx);
    int nexp = 0, inok = fc_sha_ok(argc, argv, "cur", csha, &nexp) && fc_bytes_ok(argc, argv, "cur", curbytes);
    if (k < fx_n) inok = fc_sha_ok(argc, argv, "child", c0, &nexp) && fc_bytes_ok(argc, argv, "child", cbytes0) && !cchanged && inok;
    char gsha[65] = "-"; uint64_t grows = 0;
    if (fc_RJ.kind == 't') {
        uint64_t gk; while (fc_gks_peek(&gk)) fc_GKS.gi++;          /* the rest of the g_k stream: hashed and counted */
        sbad += fc_GKS.G.bad; grows = fc_GKS.G.rows; fx_sha_hex(&fc_GKS.G.sha, gsha); free(fc_GKS.ro);
        inok = fc_sha_ok(argc, argv, "gkeys", gsha, &nexp) && fc_bytes_ok(argc, argv, "gkeys", fc_GKS.G.nbytes) && inok; fc_sr_free(&fc_GKS.G);
    }
    char s1[100];
    if (fc_RJ.kind == 'g')
        printf("REC kind=g k=%d rows=%llu slots=%ld violations=%ld child_missing=%ld bad=%ld root=%s inputs_sha_checked=%d inputs_ok=%d sha_cur=%s sha_child=%s%s\n",
               k, (unsigned long long)currows, slots, viol, chmiss, sbad, haveroot ? fc_u4_dec(&root, s1) : "-", nexp, inok, csha, k < fx_n ? c0 : "-", fc_GALL ? " gdomain=all" : "");
    else
        printf("REC kind=t k=%d rows=%llu marked_slots=%ld violations=%ld t_rows_not_in_g=%ld g_rows=%llu bad=%ld root=%s inputs_sha_checked=%d inputs_ok=%d sha_cur=%s sha_child=%s sha_gkeys=%s\n",
               k, (unsigned long long)currows, mslots, viol, notg, (unsigned long long)grows, sbad, haveroot ? fc_u4_dec(&root, s1) : "-", nexp, inok, csha, k < fx_n ? c0 : "-", gsha);
    int fail = viol || sbad || chmiss || notg || !inok || (k == 0 && !haveroot);
    printf("CHECK_REC_%c_K%d=%s\n", fc_RJ.kind == 'g' ? 'G' : 'T', k, fail ? "FAIL" : "PASS");
    return fail;
}

/* ================= rowset: every canonical row of layer k, by enumeration of every mask ================= */
#define FC_RBLK 65536u
static struct { int k; uint64_t base, nblk; volatile uint64_t next; uint64_t **keys; size_t *nk; long *bad; } fc_EJ;
static void *fc_enum_work(void *a) {
    int t = (int)(intptr_t)a;
    for (;;) {
        uint64_t b = __atomic_fetch_add(&fc_EJ.next, 1, __ATOMIC_RELAXED); if (b >= fc_EJ.nblk) break;
        uint64_t lo = (fc_EJ.base + b) * FC_RBLK, hi = lo + FC_RBLK; if (hi > (uint64_t)fx_FULL + 1) hi = (uint64_t)fx_FULL + 1;
        size_t cap = 256, nk = 0; uint64_t *ks = fx_xmalloc(8 * cap);
        for (uint64_t mm = lo; mm < hi; mm++) {
            uint32_t m = (uint32_t)mm; if (FX_POP(m) != fc_EJ.k) continue;
            int canon = 1; for (int i = 0; i < fx_nmap && canon; i++) { uint32_t x = fc_img_rem(i, m); if (x != 0xffffffffu && x < m) canon = 0; }
            if (!canon) continue;
            uint64_t inR = fc_lasts_of(fx_FULL ^ m), reps = 0; if (m == fx_FULL) inR = 0;
            for (int l = 0; l < 64; l++) {
                if ((inR >> l) & 1) continue;
                int gen = 0; for (int i = 0; i < fx_nmap && !gen; i++) { if (fc_img_rem(i, m) == 0xffffffffu) continue; int y = fx_hmap[i][l]; gen = fc_EJ.k ? (fx_uidx[fx_pairof[y]] >= 0) : (y == FX_START); }
                if (!gen) continue;
                uint32_t cm; int cl; fc_cls384(m, l, &cm, &cl); if (cm != m) { fc_EJ.bad[t]++; continue; }   /* a genuine last of a canonical mask must have its 384 class on that same mask */
                reps |= 1ULL << cl;
            }
            for (uint64_t q = reps; q; q &= q - 1) { if (nk == cap) { cap *= 2; ks = realloc(ks, 8 * cap); if (!ks) fx_die("realloc"); } ks[nk++] = (uint64_t)m << 8 | (uint64_t)__builtin_ctzll(q); }
        }
        fc_EJ.keys[b] = ks; fc_EJ.nk[b] = nk;
    }
    return NULL;
}
static int fc_cmd_rowset(int argc, char **argv) {
    static const char *const ok[] = {"--pl", "--b0", "--k", "--g", "--threads", "--mem-gb", "--held-bytes", "--g-sha", "--g-bytes", NULL};
    fc_check_known(argc, argv, ok);
    int k = atoi(fc_opt(argc, argv, "--k") ? fc_opt(argc, argv, "--k") : "-1"); const char *gd = fc_opt(argc, argv, "--g");
    if (k < 0 || k > fx_n || !gd) fx_die("usage: foldcut rowset --pl .. --b0 .. --k K --g GDIR");
    fc_SR G; fc_sr_open(&G, gd, 'g', k, 64u << 20, "g");
    size_t *ro = NULL, rocap = 0, blen = 0, c = 0, gi = 0; const uint8_t *base = NULL;
    uint64_t totblk = ((uint64_t)fx_FULL + 1 + FC_RBLK - 1) / FC_RBLK, per = (uint64_t)fx_NT * 64, expect = 0; long missing = 0, ebad = 0;
    fc_EJ.k = k; fc_EJ.keys = fx_xmalloc(sizeof(uint64_t *) * per); fc_EJ.nk = fx_xmalloc(sizeof(size_t) * per); fc_EJ.bad = fx_xcalloc(fx_NT, sizeof(long));
    int gdone = 0;
    for (uint64_t sb = 0; sb < totblk; sb += per) {
        fc_EJ.base = sb; fc_EJ.nblk = (totblk - sb < per) ? totblk - sb : per; fc_EJ.next = 0;
        pthread_t th[257]; for (int t = 0; t < fx_NT; t++) if (pthread_create(&th[t], NULL, fc_enum_work, (void *)(intptr_t)t)) fx_die("pthread");
        for (int t = 0; t < fx_NT; t++) pthread_join(th[t], NULL);
        for (uint64_t b = 0; b < fc_EJ.nblk; b++) {
            for (size_t i = 0; i < fc_EJ.nk[b]; i++) {
                uint64_t e = fc_EJ.keys[b][i]; expect++;
                for (;;) {   /* advance the g stream to the first key >= e */
                    if (!gdone && gi == c) { if (c) fc_sr_consume(&G, blen, c); c = fc_sr_chunk(&G, &base, &ro, &rocap, &blen); gi = 0; if (!c) gdone = 1; }
                    if (gdone) break;
                    uint64_t gk; memcpy(&gk, base + ro[gi], 8); if (gk >= e) break; gi++;
                }
                uint64_t gk = 0; if (!gdone) memcpy(&gk, base + ro[gi], 8);
                if (gdone || gk != e) missing++; else gi++;
            }
            free(fc_EJ.keys[b]);
        }
    }
    while (!gdone) { if (gi == c) { if (c) fc_sr_consume(&G, blen, c); c = fc_sr_chunk(&G, &base, &ro, &rocap, &blen); gi = 0; if (!c) gdone = 1; } else gi = c; }
    for (int t = 0; t < fx_NT; t++) ebad += fc_EJ.bad[t];
    char gsha[65]; fx_sha_hex(&G.sha, gsha);
    int nexp = 0, inok = fc_sha_ok(argc, argv, "g", gsha, &nexp) && fc_bytes_ok(argc, argv, "g", G.nbytes);
    long rows_bad = missing + (expect != G.rows ? 1 : 0) + ebad;
    printf("ROWSET k=%d expect=%llu g_rows=%llu missing=%ld row_set_differences=%ld bad=%ld inputs_sha_checked=%d inputs_ok=%d sha_g=%s\n",
           k, (unsigned long long)expect, (unsigned long long)G.rows, missing, rows_bad, G.bad, nexp, inok, gsha);
    int fail = rows_bad || G.bad || !inok;
    printf("CHECK_ROWSET_K%d=%s\n", k, fail ? "FAIL" : "PASS");
    return fail;
}

/* ================= digest: stream sha256 + the four section digests ================= */
static struct { fx_SHA sm, so, sk, sv; uint32_t lastm; int havem; uint64_t row; const uint8_t *b; const size_t *ro; size_t nr; char kind; int k; uint64_t masks; } fc_DG;
static void *fc_sec_work(void *a) {
    (void)a;
    for (size_t i = 0; i < fc_DG.nr; i++) {
        const uint8_t *r = fc_DG.b + fc_DG.ro[i]; uint64_t key; memcpy(&key, r, 8); uint32_t m = (uint32_t)(key >> 8); uint8_t l = (uint8_t)(key & 255);
        if (!fc_DG.havem || m != fc_DG.lastm) { uint8_t m4[4] = {(uint8_t)m, (uint8_t)(m >> 8), (uint8_t)(m >> 16), (uint8_t)(m >> 24)}; uint8_t o8[8];
            for (int q = 0; q < 8; q++) o8[q] = (uint8_t)(fc_DG.row >> (8 * q));
            fx_sha_upd(&fc_DG.sm, m4, 4); fx_sha_upd(&fc_DG.so, o8, 8); fc_DG.lastm = m; fc_DG.havem = 1; fc_DG.masks++; }
        fx_sha_upd(&fc_DG.sk, &l, 1); fx_sha_upd(&fc_DG.sv, r + 8, fc_rsz(fc_DG.kind, fc_DG.k, key) - 8); fc_DG.row++;
    }
    return NULL;
}
static int fc_cmd_digest(int argc, char **argv) {
    static const char *const ok[] = {"--pl", "--b0", "--kind", "--k", "--in", "--threads", "--in-sha", "--in-bytes", NULL};
    fc_check_known(argc, argv, ok);
    const char *ks = fc_opt(argc, argv, "--kind"), *in = fc_opt(argc, argv, "--in"); int k = atoi(fc_opt(argc, argv, "--k") ? fc_opt(argc, argv, "--k") : "-1");
    if (!ks || !strchr("fgt", ks[0]) || k < 0 || k > fx_n || !in) fx_die("usage: foldcut digest --kind f|g|t --k K --in DIR");
    memset(&fc_DG, 0, sizeof fc_DG); fc_DG.kind = ks[0]; fc_DG.k = k; fx_sha_init(&fc_DG.sm); fx_sha_init(&fc_DG.so); fx_sha_init(&fc_DG.sk); fx_sha_init(&fc_DG.sv);
    fc_SR R; fc_sr_open(&R, in, fc_DG.kind, k, 64u << 20, "in");
    size_t *ro = NULL, rocap = 0, blen, c; const uint8_t *base;
    while ((c = fc_sr_chunk(&R, &base, &ro, &rocap, &blen))) {
        fc_DG.b = base; fc_DG.ro = ro; fc_DG.nr = c; fc_HJ.R = &R; fc_HJ.blen = blen;
        pthread_t h1, h2; if (pthread_create(&h1, NULL, fc_hwork, NULL) || pthread_create(&h2, NULL, fc_sec_work, NULL)) fx_die("pthread");
        pthread_join(h1, NULL); pthread_join(h2, NULL);
        R.pos += blen; R.nbytes += blen; R.rows += c;
    }
    { uint8_t o8[8]; for (int q = 0; q < 8; q++) o8[q] = (uint8_t)(fc_DG.row >> (8 * q)); fx_sha_upd(&fc_DG.so, o8, 8); }
    char a[65], m[65], o[65], kk[65], v[65]; fx_sha_hex(&R.sha, a); fx_sha_hex(&fc_DG.sm, m); fx_sha_hex(&fc_DG.so, o); fx_sha_hex(&fc_DG.sk, kk); fx_sha_hex(&fc_DG.sv, v);
    int nexp = 0, inok = fc_sha_ok(argc, argv, "in", a, &nexp) && fc_bytes_ok(argc, argv, "in", R.nbytes);
    printf("DIGEST kind=%c k=%d rows=%llu bytes=%llu masks=%llu sha256=%s sec_masks=%s sec_off=%s sec_keys=%s sec_vals=%s bad=%ld inputs_ok=%d\n",
           fc_DG.kind, k, (unsigned long long)R.rows, (unsigned long long)R.nbytes, (unsigned long long)fc_DG.masks, a, m, o, kk, v, R.bad, inok);
    int fail = R.bad || !inok;
    printf("CHECK_DIGEST_%c_K%d=%s\n", fc_DG.kind ^ 32, k, fail ? "FAIL" : "PASS");
    return fail;
}

/* ================= cat: a byte range of the raw logical stream ================= */
static int fc_cmd_cat(int argc, char **argv) {
    static const char *const ok[] = {"--in", "--off", "--len", "--sha-out", NULL};
    fc_check_known(argc, argv, ok);
    const char *in = fc_opt(argc, argv, "--in"), *so = fc_opt(argc, argv, "--sha-out");
    if (!in || !fc_opt(argc, argv, "--off") || !fc_opt(argc, argv, "--len")) fx_die("usage: foldcut cat --in DIR --off O --len L [--sha-out FILE]");
    uint64_t off = fc_optu(argc, argv, "--off"), len = fc_optu(argc, argv, "--len"), pos = 0, left = len;
    fc_Spec S; fc_spec_open(&S, in); if (S.gz) fx_die("cat reads raw segments only");
    fx_SHA sh; fx_sha_init(&sh); size_t bs = 4u << 20; uint8_t *b = fx_xmalloc(bs);
    for (int i = 0; i < S.nf && left; i++) {
        struct stat st; if (stat(S.f[i], &st)) fx_die("stat %s", S.f[i]);
        uint64_t sz = (uint64_t)st.st_size; if (pos + sz <= off) { pos += sz; continue; }
        int fd = open(S.f[i], O_RDONLY); if (fd < 0) fx_die("open %s", S.f[i]);
        uint64_t skip = off > pos ? off - pos : 0; if (skip && lseek(fd, (off_t)skip, SEEK_SET) < 0) fx_die("lseek");
        uint64_t avail = sz - skip;
        while (left && avail) {
            size_t want = bs; if (want > left) want = (size_t)left; if (want > avail) want = (size_t)avail;
            ssize_t z = read(fd, b, want); if (z < 0) { if (errno == EINTR) continue; fx_die("read %s", S.f[i]); } if (z == 0) fx_die("short file %s", S.f[i]);
            fx_sha_upd(&sh, b, (size_t)z);
            for (ssize_t w = 0; w < z;) { ssize_t q = write(1, b + w, (size_t)(z - w)); if (q < 0) { if (errno == EINTR) continue; fx_die("write: %s", strerror(errno)); } w += q; }
            left -= (uint64_t)z; avail -= (uint64_t)z;
        }
        close(fd); pos += sz;
    }
    if (left) fx_die("range past the end of the layer (%llu bytes short)", (unsigned long long)left);
    if (so) { char h[65]; fx_sha_hex(&sh, h); FILE *f = fopen(so, "w"); if (!f || fprintf(f, "%s\n", h) < 0 || fclose(f)) fx_die("sha-out"); }
    return 0;
}

/* ================= summarize: per-layer lines -> the I1..I6 lines ================= */
typedef struct { int have; char *line; } fc_Slot;
static const char *fc_field(const char *line, const char *name, char *out, size_t z) {   /* value of " name=" */
    char pat[64]; snprintf(pat, sizeof pat, " %s=", name); const char *p = strstr(line, pat); if (!p) return NULL;
    p += strlen(pat); size_t i = 0; while (p[i] && p[i] != ' ' && p[i] != '\n' && i + 1 < z) { out[i] = p[i]; i++; } out[i] = 0; return out;
}
static long fc_fl(const char *line, const char *name) { char b[128]; if (!fc_field(line, name, b, sizeof b)) return -1; return strtol(b, NULL, 10); }
static fc_U4 fc_fu(const char *line, const char *name, int *okp) { char b[128]; fc_U4 v = {{0}}; if (!fc_field(line, name, b, sizeof b) || !fc_u4_parse(b, &v)) *okp = 0; return v; }
static int fc_cmd_summarize(int argc, char **argv) {
    fc_Slot cg[33] = {{0}}, ct[33] = {{0}}, rg[33] = {{0}}, rtt[33] = {{0}}, rs[33] = {{0}}; long dup = 0, missing = 0, xfail = 0;
    for (int i = 2; i < argc; i++) {
        if (!strcmp(argv[i], "--pl") || !strcmp(argv[i], "--b0") || !strcmp(argv[i], "--threads")) { i++; continue; }
        FILE *f = fopen(argv[i], "r"); if (!f) fx_die("open %s", argv[i]);
        char *ln = NULL; size_t z = 0;
        while (getline(&ln, &z, f) > 0) {
            fc_Slot *a = NULL; int k = (int)fc_fl(ln, "k");
            if (k < 0 || k > fx_n) continue;
            if (!strncmp(ln, "CUT ", 4)) a = fc_fl(ln, "g") == 1 ? &cg[k] : (fc_fl(ln, "t") == 1 ? &ct[k] : NULL);
            else if (!strncmp(ln, "REC kind=g ", 11)) a = &rg[k];
            else if (!strncmp(ln, "REC kind=t ", 11)) a = &rtt[k];
            else if (!strncmp(ln, "ROWSET ", 7)) a = &rs[k];
            if (!a) continue;
            if (a->have) { if (strcmp(a->line, ln)) dup++; continue; }
            a->have = 1; a->line = strdup(ln);
        }
        free(ln); fclose(f);
    }
    for (int k = 0; k <= fx_n; k++) { if (!cg[k].have) missing++; if (!ct[k].have) missing++; if (!rg[k].have) missing++; if (!rtt[k].have) missing++; if (!rs[k].have) missing++; }
    if (missing || dup) { printf("SUMMARY missing check lines %ld ; conflicting duplicate lines %ld\nFOLDCUT=FAIL\n", missing, dup); return 1; }
    int ok = 1; char s1[100], s2[100], s3[100], s4[100], s5[100];
    /* I1 */
    fc_U4 N = fc_fu(cg[0].line, "S", &ok); int nl_bad = 0; long fstates = 0;
    for (int k = 0; k <= fx_n; k++) { fc_U4 S = fc_fu(cg[k].line, "S", &ok); if (fc_u4_cmp(&S, &N)) nl_bad++; fstates += fc_fl(cg[k].line, "fstates"); xfail += fc_fl(cg[k].line, "miss_g") + fc_fl(cg[k].line, "bad") + (fc_fl(cg[k].line, "inputs_ok") != 1); }
    printf("I1 cut identity sum orbit*mult*f*g: layers %d ; layers != N: %d ; N %s ; f states expanded %ld\n", fx_n + 1, nl_bad, fc_u4_dec(&N, s1), fstates);
    /* I4 */
    long i4rows = 0, i4bad = 0; for (int k = 0; k <= fx_n; k++) { i4rows += fc_fl(ct[k].line, "i4_rows"); i4bad += fc_fl(ct[k].line, "i4_bad"); xfail += fc_fl(ct[k].line, "bad") + (fc_fl(ct[k].line, "inputs_ok") != 1); }
    printf("I4 t marks recomputed from f: t rows %ld ; mismatching slots or rows %ld\n", i4rows, i4bad);
    /* I6 */
    long i6bad = 0; fc_U4 tail = {{0}}, Fk[33]; int fdiff = 0;
    for (int k = fx_n; k >= 0; k--) {
        fc_U4 Fs = fc_fu(ct[k].line, "Fs", &ok), Ts = fc_fu(ct[k].line, "Ts", &ok), Fg = fc_fu(cg[k].line, "Fs", &ok); Fk[k] = Fg;
        if (fc_u4_cmp(&Fs, &Fg)) fdiff++;
        fc_u4_add(&tail, &Fs); if (fc_u4_cmp(&Ts, &tail)) i6bad++;
    }
    printf("I6 t identity sum orbit*mult*f*t = nodes at depth >= k: layers %d ; violations %ld ; total nodes %s\n", fx_n + 1, i6bad, fc_u4_dec(&tail, s1));
    /* I2 */
    long gs = 0, gb = 0, rexp = 0, rbad = 0;
    for (int k = 0; k <= fx_n; k++) { gs += fc_fl(rg[k].line, "slots"); gb += fc_fl(rg[k].line, "violations") + fc_fl(rg[k].line, "child_missing"); xfail += fc_fl(rg[k].line, "bad") + (fc_fl(rg[k].line, "inputs_ok") != 1);
        rexp += fc_fl(rs[k].line, "expect"); rbad += fc_fl(rs[k].line, "row_set_differences"); xfail += fc_fl(rs[k].line, "bad") + (fc_fl(rs[k].line, "inputs_ok") != 1); }
    printf("I2 g recurrence: stored slots checked %ld ; violations %ld ; rows expected by enumeration %ld ; row-set differences %ld\n", gs, gb, rexp, rbad);
    /* I3 */
    long ts = 0, tb = 0;
    for (int k = 0; k <= fx_n; k++) { ts += fc_fl(rtt[k].line, "marked_slots"); tb += fc_fl(rtt[k].line, "violations") + fc_fl(rtt[k].line, "t_rows_not_in_g"); xfail += fc_fl(rtt[k].line, "bad") + (fc_fl(rtt[k].line, "inputs_ok") != 1); }
    printf("I3 t recurrence: marked slots checked %ld ; violations %ld\n", ts, tb);
    /* I5 */
    int r1 = 1, r2 = 1; fc_U4 groot = fc_fu(rg[0].line, "root", &r1), troot = fc_fu(rtt[0].line, "root", &r2);
    int i5 = r1 && r2 && !fc_u4_cmp(&groot, &N) && !fc_u4_cmp(&Fk[fx_n], &N) && !fc_u4_cmp(&troot, &tail);
    printf("I5 totals: g(root) %s ; N %s ; sum orbit*mult*f at layer n %s ; t(root) %s ; nodes %s : %s\n", fc_u4_dec(&groot, s1), fc_u4_dec(&N, s2), fc_u4_dec(&Fk[fx_n], s3), fc_u4_dec(&troot, s4), fc_u4_dec(&tail, s5), i5 ? "EQUAL" : "DIFFERENT");
    printf("X cross-checks: Fs of the f pass (I1) vs the t pass (I6) differing layers %d ; structural or input failures %ld ; unparsable fields %d\n", fdiff, xfail, !ok);
    int fail = nl_bad || i4bad || i6bad || gb || rbad || tb || !i5 || fdiff || xfail || !ok;
    printf("FOLDCUT=%s\n", fail ? "FAIL" : "PASS");
    return fail;
}

/* ================= index: row offsets (test tooling: lets the tests mutate one exact value) ================= */
static int fc_cmd_index(int argc, char **argv) {
    static const char *const ok[] = {"--pl", "--b0", "--kind", "--k", "--in", "--threads", NULL};
    fc_check_known(argc, argv, ok);
    const char *ks = fc_opt(argc, argv, "--kind"), *in = fc_opt(argc, argv, "--in"); int k = atoi(fc_opt(argc, argv, "--k") ? fc_opt(argc, argv, "--k") : "-1");
    if (!ks || !strchr("fgt", ks[0]) || k < 0 || k > fx_n || !in) fx_die("usage: foldcut index --kind f|g|t --k K --in DIR");
    fc_SR R; fc_sr_open(&R, in, ks[0], k, 64u << 20, "in"); size_t *ro = NULL, rocap = 0, blen, c; const uint8_t *base; uint64_t i = 0;
    while ((c = fc_sr_chunk(&R, &base, &ro, &rocap, &blen))) {
        for (size_t r = 0; r < c; r++) { uint64_t key; memcpy(&key, base + ro[r], 8); size_t z = fc_rsz(ks[0], k, key);
            printf("ROW %llu off=%llu size=%zu W=%zu key=%016llx\n", (unsigned long long)i++, (unsigned long long)(R.nbytes + ro[r]), z, (z - 8) / fc_vbytes(ks[0]), (unsigned long long)key); }
        fc_sr_consume(&R, blen, c);
    }
    return 0;
}

/* ================= sha / shatest: the SHA-256 implementation itself (SHA-NI or portable) ================= */
static void fc_sha_of_file(const char *f, char hex[65], uint64_t *bytes) {
    int fd = open(f, O_RDONLY); if (fd < 0) fx_die("open %s: %s", f, strerror(errno));
    fx_SHA s; fx_sha_init(&s); size_t bs = 16u << 20; uint8_t *b = fx_xmalloc(bs); uint64_t tot = 0;
    for (;;) { ssize_t z = read(fd, b, bs); if (z < 0) { if (errno == EINTR) continue; fx_die("read %s", f); } if (!z) break; fx_sha_upd(&s, b, (size_t)z); tot += (uint64_t)z; }
    close(fd); free(b); fx_sha_hex(&s, hex); *bytes = tot;
}
static int fc_cmd_sha(int argc, char **argv) {   /* foldcut sha FILE...: "<sha256>  <file>" like sha256sum, impl on stderr */
    fprintf(stderr, "FOLDCUT_SHA_IMPL=%s\n", fx_sha_impl_name());
    for (int i = 2; i < argc; i++) { char h[65]; uint64_t z; fc_sha_of_file(argv[i], h, &z); printf("%s  %s\n", h, argv[i]); }
    return 0;
}
static void fc_sha_buf_hex(const void *d, size_t L, size_t split, char hex[65]) {
    fx_SHA s; fx_sha_init(&s); if (split > L) split = L; fx_sha_upd(&s, d, split); fx_sha_upd(&s, (const uint8_t *)d + split, L - split); fx_sha_hex(&s, hex);
}
/* FIPS 180-4 / NIST CAVP vectors on both implementations, then 2,000 random buffers (lengths 0..20,000, random split
 * of the update) on both: every digest must agree. Exit 0 = SHA_SELFTEST=PASS. */
static int fc_cmd_shatest(void) {
    static const struct { const char *m; long rep; const char *h; } V[] = {
        {"", 1, "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855"},
        {"abc", 1, "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad"},
        {"abcdbcdecdefdefgefghfghighijhijkijkljklmklmnlmnomnopnopq", 1, "248d6a61d20638b8e5c026930c3e6039a33ce45964ff2167f6ecedd419db06c1"},
        {"abcdefghbcdefghicdefghijdefghijkefghijklfghijklmghijklmnhijklmnoijklmnopjklmnopqklmnopqrlmnopqrsmnopqrstnopqrstu", 1,
         "cf5b16a778af8380036ce59e7b0492370b249b11e8f07a51afac45037afee9d1"},
        {"a", 1000000, "cdc76e5c9914fb9281a1c7e284d73e67f1809a48a497200e046d39ccc7112cd0"}};
    int have_ni = FX_SHA_HAVE_NI ? -1 : 0, fails = 0, ni_avail;
    __atomic_store_n(&fx_sha_impl, -1, __ATOMIC_RELAXED); ni_avail = fx_sha_use_ni(); (void)have_ni;
    for (int impl = 0; impl <= ni_avail; impl++) {
        __atomic_store_n(&fx_sha_impl, impl, __ATOMIC_RELAXED);
        for (size_t v = 0; v < sizeof V / sizeof V[0]; v++) {
            size_t L = strlen(V[v].m); fx_SHA s; fx_sha_init(&s);
            for (long r = 0; r < V[v].rep; r++) fx_sha_upd(&s, V[v].m, L);
            char h[65]; fx_sha_hex(&s, h); int ok = !strcmp(h, V[v].h); fails += !ok;
            printf("SHA_VECTOR impl=%s n=%zu len=%llu %s\n", impl ? "sha-ni" : "portable", v, (unsigned long long)(L * (size_t)V[v].rep), ok ? "PASS" : "FAIL");
        }
    }
    uint64_t x = 0x9e3779b97f4a7c15ULL; uint8_t *b = fx_xmalloc(20001); long cmp = 0;
    for (int t = 0; t < 2000; t++) {
        x ^= x << 13; x ^= x >> 7; x ^= x << 17; size_t L = (size_t)(x % 20001);
        for (size_t i = 0; i < L; i++) { x ^= x << 13; x ^= x >> 7; x ^= x << 17; b[i] = (uint8_t)x; }
        x ^= x << 13; x ^= x >> 7; x ^= x << 17; size_t sp = L ? (size_t)(x % (L + 1)) : 0;
        char h0[65], h1[65];
        __atomic_store_n(&fx_sha_impl, 0, __ATOMIC_RELAXED); fc_sha_buf_hex(b, L, sp, h0);
        if (ni_avail) { __atomic_store_n(&fx_sha_impl, 1, __ATOMIC_RELAXED); fc_sha_buf_hex(b, L, sp, h1); if (strcmp(h0, h1)) fails++; cmp++; }
        __atomic_store_n(&fx_sha_impl, 0, __ATOMIC_RELAXED); fc_sha_buf_hex(b, L, 0, h1); if (strcmp(h0, h1)) fails++;
    }
    free(b); __atomic_store_n(&fx_sha_impl, -1, __ATOMIC_RELAXED);
    printf("SHA_RANDOM buffers=2000 ni_vs_portable_compared=%ld split_vs_whole_compared=2000\n", cmp);
    printf("SHA_SELFTEST=%s sha_ni_available=%d impl_default=%s\n", fails ? "FAIL" : "PASS", ni_avail, fx_sha_impl_name());
    return fails ? 1 : 0;
}
int fc_main(int argc, char **argv) {
    fx_tag = "FOLDCUT"; fx_errsfx = 0;
    /* the usage text keeps the former program name, so that the output is byte-identical to the stand-alone program's; "the header of foldcut.c" is the comment block headed THE CHECKS in this file */
    if (argc < 2) { fprintf(stderr, "usage: foldcut cut|rec|rowset|digest|cat|summarize ... (see the header of foldcut.c)\n"); return 2; }
    const char *cmd = argv[1];
    if (!strcmp(cmd, "cat")) return fc_cmd_cat(argc, argv);
    if (!strcmp(cmd, "sha")) return fc_cmd_sha(argc, argv);
    if (!strcmp(cmd, "shatest")) return fc_cmd_shatest();
    if (!strcmp(cmd, "add")) {   /* foldcut add DEC...: the exact sum (256-bit), for the driver's I6 tail */
        fc_U4 t = {{0}}, v; char o[100];
        for (int i = 2; i < argc; i++) { if (!fc_u4_parse(argv[i], &v)) fx_die("add: not a decimal: %s", argv[i]); fc_u4_add(&t, &v); }
        printf("%s\n", fc_u4_dec(&t, o)); return 0;
    }
    {   /* --gdomain all|P (all-states g rows, or the reachable-parity rows): taken out of argv before the commands parse it */
        int o = 2;
        for (int i = 2; i < argc; i++) {
            if (!strcmp(argv[i], "--gdomain") && i + 1 < argc) { const char *d = argv[++i]; if (!strcmp(d, "all")) fc_GALL = 1; else if (!strcmp(d, "P")) fc_GALL = 0; else fx_die("--gdomain all|P"); continue; }
            argv[o++] = argv[i];
        }
        argc = o; argv[argc] = NULL;
    }
    const char *p = fc_opt(argc, argv, "--pl"), *b = fc_opt(argc, argv, "--b0");
    if (!p || !b) fx_die("--pl and --b0 are required");
    if (fc_opt(argc, argv, "--threads")) fx_NT = atoi(fc_opt(argc, argv, "--threads"));
    if (fx_NT < 1 || fx_NT > 256) fx_die("--threads");
    if (fc_opt(argc, argv, "--mem-gb")) fc_MEMGB = atof(fc_opt(argc, argv, "--mem-gb"));
    if (fc_opt(argc, argv, "--held-bytes")) fc_HELDB = strtoull(fc_opt(argc, argv, "--held-bytes"), NULL, 10);
    fc_setup_universe(p, b);
    if (!strcmp(cmd, "cut")) return fc_cmd_cut(argc, argv);
    if (!strcmp(cmd, "rec")) return fc_cmd_rec(argc, argv);
    if (!strcmp(cmd, "rowset")) return fc_cmd_rowset(argc, argv);
    if (!strcmp(cmd, "digest")) return fc_cmd_digest(argc, argv);
    if (!strcmp(cmd, "summarize")) return fc_cmd_summarize(argc, argv);
    if (!strcmp(cmd, "index")) return fc_cmd_index(argc, argv);
    fx_die("unknown command %s", cmd);
}

/* ---------------- the fold dispatcher: ./verify --fold-<mode> ARGS == the former stand-alone program with ARGS ---------------- */
int fx_fold_main(int argc, char **argv) {
    if (!strcmp(argv[1], "--fold-build-f")) return fo_main(argc - 1, argv + 1);
    if (!strcmp(argv[1], "--fold-build-gt")) return fg_main(argc - 1, argv + 1);
    if (!strcmp(argv[1], "--fold-cut")) return fc_main(argc - 1, argv + 1);
    fprintf(stderr, "usage: %s --fold-build-f ARGS | --fold-build-gt ARGS | --fold-cut CMD ARGS (see the folded-catalog section of verify.c)\n", argv[0]);
    return 2;
}
