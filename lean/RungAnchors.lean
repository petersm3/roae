-- https://github.com/petersm3/roae
-- Developed with AI assistance (Claude, Anthropic)
/-
  RungAnchors.lean — kernel-checked counts of the five smallest reduced instances
  ("rungs") of the C1 ∩ C2 ∩ C4 ∩ C5 system (2026-11-22, backlog Q-1096; second version
  the same day; second-read fixes 2026-11-23). Core Lean 4 only (no mathlib, no imports).
  KERNEL-ONLY: every finite claim is proved by `decide` / `decide +kernel`; the list lemmas
  are structural.

  WHAT IS PROVED.
    n = 3 (pairs 3, 7, 11;              budget B0 = (1,2,0,0,0)): exactly     48 sequences.
    n = 4 (pairs 5, 8, 26, 31;          budget B0 = (0,2,1,1,0)): exactly    144 sequences.
    n = 6 (pairs 3, 7, 11, 4, 6, 21;    budget B0 = (1,4,0,1,0)): exactly  1,920 sequences.
    n = 7 (pairs 3, 7, 11, 5, 8, 26, 31; budget B0 = (1,5,0,1,0)): exactly 38,016 sequences.
    n = 9 (pairs 3, 7, 11, 4, 6, 21, 13, 14, 30; B0 = (2,5,0,2,0)): exactly 26,112 sequences.
  These are the objects `solve --f1-exact-c1c2c4c5 --f1-pairs N` and `sat.py --f1-pairs N`
  count. Here the count is taken straight from the constraint predicates: no CNF encoding
  and no symmetry quotient is involved.

  THE OBJECT. A sequence of the n-pair rung is an ordering l of 2n+2 hexagrams: the
  opening pair 63, 0 (Qian, Kun) and both members of each of the rung's n pairs
  (`l.Perm (seqHex pl)`). It is valid (`validSeq`) when
    C1  every slot (positions 2i, 2i+1; i = 0..n) is a hexagram and its `partner`;
    C4  the sequence opens 63, 0;
    C2  none of the n between-pair transitions (positions 2i+1 → 2i+2) has distance 5;
    C5  the n between-pair distances realise the budget B0 exactly, as counts over the
        distance classes (1, 2, 3, 4, 6).
  This is `sat.py verify_subset`'s check, stated over hexagram sequences, with the
  opening pair written out and C4 a predicate rather than a convention.

  HOW "EXACTLY N" IS STATED. `rung3_card`, `rung4_card`, `rung6_card`, `rung7_card`,
  `rung9_card` give a list L with
    (i) no repeated element, (ii) l ∈ L ↔ l is an ordering of the 2n+2 hexagrams and
    valid, (iii) L.length = N.
  (i) and (ii) are structural theorems, not computations. Two routes to (iii):
  * n = 3, 4 (§2–§4): the kernel evaluates the length of a pruned candidate list, and
    `mem_sel_filter` proves for every list that pruning drops no valid ordering and
    repeats none.
  * n = 3, 4, 6, 7, 9 (§7–§10): the kernel evaluates a counter (`cntH`) that walks the
    same tree carrying a small state instead of the prefix. `cntH_eq` and `cntZ_eq` prove
    that the counter equals the length of the filtered list of §2, `finW_foldl` and
    `bacc_c5` prove that the state machine accepts exactly the sequences `validSeq`
    accepts, and `card_of_cntW` puts them together. The counter is therefore proved, not trusted. It
    is cheap because the kernel evaluates a repeated subterm once; the proofs do not
    depend on that.

  SCOPE — READ BEFORE CITING.
  * `c2ok` HERE IS BETWEEN-PAIR ONLY, UNLIKE KingWen.lean's `c2ok`, which tests every
    transition. This module's `c2ok` tests the n between-pair boundaries (Kun → first rung
    hexagram included) and no within-pair transition. The two agree wherever C1 holds,
    because a within-pair distance is even (KingWen.lean, `within_even`), and every count
    in this file that uses `c2ok` also requires `c1ok`. That agreement is not restated here.
  * THE PAIR LISTS ARE COMPUTED HERE (§1b): the bit-position permutations commuting with
    reversal, their action on the King Wen pairs, and the orbits of the 31 free pairs are
    evaluated by the kernel (`pairOrbits_eq`), and each pair list is an orbit union
    (`pl3_eq` … `pl12_eq`). What is still typed in: WHICH orbits make a rung (the rows of
    `f1c5_unions[]`), and the King Wen sequence itself.
  * The budgets B0 are constants, tied to their definition by §6: the deterministic
    first-completion search (`derive_b0`) is restated in Lean and evaluated by the kernel
    at rungs 3, 4, 6, 7, 9, 10, 12. At rungs 10 and 12 §6 checks the budget only.
  * AT n = 3 THE COUNT IS ALL OF C1 ∩ C4. All 48 orderings satisfying C1 and C4 also
    satisfy C2 and C5 (`rung3_c1c4_count`), so the n = 3 theorem exercises C1 and C4
    (C4 halves 96 to 48, `rung3_count_without_c4`) but not C2 or C5.
  * AT n = 4 C5 DOES THE CUTTING: 384 orderings satisfy C1 ∩ C4 and 144 of them C5.
  * C2 CUTS FIRST AT n = 6. C5 with a budget that totals n implies C2, so no count that
    includes C5 can test C2; and at n = 3 and n = 4 no C1 ∩ C4 ordering has a distance-5
    boundary (`rung3_c2_removes_none`, `rung4_c2_removes_none`). At n = 6, counted
    WITHOUT C5: 46,080 orderings satisfy C1 ∩ C4 (`rung6_c14_card`), 23,040 of them
    satisfy C2 (`rung6_c142_card`), and 23,040 do not (`rung6_c14not2_card`). The removed
    ones are exactly those whose first rung hexagram is at distance 5 from Kun
    (`rung6_c2_iff_opening`): no two hexagrams of this rung are at distance 5 from each
    other, so the opening boundary is the only place C2 acts here.
  * C2 BETWEEN TWO PLACED PAIRS is exercised on an instance that is NOT a rung: orbits 3.0
    and 3.2 (`plInner`; six pairs, part of rung 9). There 46,080 orderings satisfy C1 ∩ C4,
    27,264 of them C2, and 18,816 are removed (`inner_c14_card`, `inner_c142_card`,
    `inner_c14not2_card`). Every one of the 18,816 has its distance-5 boundary between two
    placed pairs: `inner_opening_boundary_not_5` says, for every ordering satisfying C1
    and C4, that the opening boundary is not 5 (from `inner_opening_never_5`), and a
    removed ordering has a distance-5 boundary somewhere.
  * C2 ON A RUNG WITH AN INSIDE DISTANCE-5 PAIR: n = 9. Counted WITHOUT C5, exactly
    63,366,144 orderings of the n = 9 rung satisfy C1 ∩ C4 ∩ C2 (`rung9_c142_card`). This
    is the number TR-11 §4a lists for its validation union U1 (`3.0,3.1,3.2@0`,
    |C1 ∩ C2 ∩ C4|; also VERIFY.md Target 2). The other two n = 9 counts are NOT in this
    file: C1 ∩ C4 is 9!·2⁹ = 185,794,560 and proves nothing new, and the direct count of
    the 122,428,416 removed orderings needs about 7.7 GB.
  * THE NUMBER 144 DOES NOT IDENTIFY THE BUDGET at n = 4: (0,1,1,2,0) also gives 144
    (`rung4_other_budget_also_144`). At n = 6 the seventeen budgets that occur give
    seventeen counts of which 1,920 occurs once (`rung6_budget_table`). What ties each
    budget to its rung is §6.
  * The definitions are copies, in this file, of `KingWen.lean`'s `pc6`, `rev6`,
    `partner`, `ham`, `KW`, `c4ok`, `inserts`, `perms` (modules here import nothing);
    `c1ok` is KingWen.lean's with the slot count a parameter. Agreement of the copies
    is a text check outside Lean.
  * Same author as the enumerator and the SAT encoder: this is a third route to the five
    numbers, not an independent party.
  * Rungs 10 and above are not counted here. A run of the n = 10 counter was stopped at
    its 12 GB limit.

  COST (measured 2026-11-23, Lean 4.31.0): about 115 seconds and 5.8 GB resident for the
  whole file. The n = 9 count with C2 and without C5 is the largest single item (about
  18 s); without it the file peaks near 4.2 GB, and without either n = 9 count near 3 GB.
-/

namespace RungAnchors

/- ------------------ §1 definitions ------------------ -/

/-- popcount for 6-bit values (as in KingWen.lean). -/
def pc6 (n : Nat) : Nat :=
  n % 2 + n / 2 % 2 + n / 4 % 2 + n / 8 % 2 + n / 16 % 2 + n / 32 % 2

/-- 6-bit reversal (as in KingWen.lean). -/
def rev6 (n : Nat) : Nat :=
  n % 2 * 32 + n / 2 % 2 * 16 + n / 4 % 2 * 8 + n / 8 % 2 * 4 + n / 16 % 2 * 2 + n / 32 % 2

/-- canonical partner: reversal, or complement for palindromes (as in KingWen.lean). -/
def partner (h : Nat) : Nat := if rev6 h = h then h ^^^ 63 else rev6 h

/-- Hamming distance on 6-bit values (as in KingWen.lean). -/
def ham (a b : Nat) : Nat := pc6 (a ^^^ b)

/-- the King Wen sequence (as in KingWen.lean). -/
def KW : List Nat :=
  [63,  0, 17, 34, 23, 58,  2, 16, 55, 59,  7, 56, 61, 47,  4,  8,
   25, 38,  3, 48, 41, 37, 32,  1, 57, 39, 33, 30, 18, 45, 28, 14,
   60, 15, 40,  5, 53, 43, 20, 10, 35, 49, 31, 62, 24,  6, 26, 22,
   29, 46,  9, 36, 52, 11, 13, 44, 54, 27, 50, 19, 51, 12, 21, 42]

/-- the King Wen pairs at the listed pair indices: pair p = (KW[2p], KW[2p+1]). -/
def kwPairs (pl : List Nat) : List (Nat × Nat) :=
  pl.map fun p => (KW.getD (2*p) 99, KW.getD (2*p+1) 99)

/-- the hexagrams of a rung: both members of every listed pair. -/
def rungHex (pl : List Nat) : List Nat :=
  (kwPairs pl).flatMap fun q => [q.1, q.2]

/-- all permutations of a list (insertion-based; as in KingWen.lean). -/
def inserts (x : Nat) : List Nat → List (List Nat)
  | [] => [[x]]
  | y :: ys => (x :: y :: ys) :: (inserts x ys).map (y :: ·)

def perms : List Nat → List (List Nat)
  | [] => [[]]
  | x :: xs => (perms xs).flatMap (inserts x)

/- ------------------ §1b the pair lists are orbit unions, computed here ------------------

   `solve.c` (`f1_build_group`) and `sat.py` (`_G48`, `PAIR_ORBITS`, `subset_pairlist`) take
   the bit-position permutations that commute with reversal (48 of them), let them act on
   the 32 King Wen pairs, and split the 31 free pairs into orbits. A rung's pair list is a
   union of orbits, named by (orbit size, index among the orbits of that size). The same
   computation is done here by the kernel, so the pair lists are derived, not typed in. -/

/-- reversal of the six bit positions, as a position map (`sat.py _REV`). -/
def REV : List Nat := [5, 4, 3, 2, 1, 0]

/-- composition of two position maps, i ↦ a[b[i]] (`sat.py _perm_compose`). -/
def permCompose (a b : List Nat) : List Nat :=
  (List.range 6).map fun i => a.getD (b.getD i 0) 0

/-- a position map acting on a hexagram: bit i moves to position perm[i] (`sat.py _hex_act`). -/
def hexAct (perm : List Nat) (h : Nat) : Nat :=
  ((List.range 6).map fun i => h / 2^i % 2 * 2^(perm.getD i 0)).sum

/-- the bit-position permutations that commute with reversal (`sat.py _G48`). -/
def G48 : List (List Nat) :=
  (perms [0, 1, 2, 3, 4, 5]).filter fun p => permCompose p REV == permCompose REV p

/-- position of a hexagram in a list (the list's length if absent). -/
def idxIn : List Nat → Nat → Nat
  | [], _ => 0
  | a :: t, h => if a == h then 0 else idxIn t h + 1

/-- index of the King Wen pair that holds hexagram h (32 if h is not a hexagram). -/
def pairOf (h : Nat) : Nat := idxIn KW h / 2

/-- the pair that the position map g sends pair p to (the pair holding the image of the
    pair's first hexagram; `g48_acts_on_pairs` shows the second lands in the same pair). -/
def pairImg (g : List Nat) (p : Nat) : Nat := pairOf (hexAct g (KW.getD (2*p) 99))

/-- the pairs that some element of G48 sends pair p to, in ascending order. -/
def orbitOf (p : Nat) : List Nat :=
  (List.range 32).filter fun q => (G48.map fun g => pairImg g p).contains q

/-- the orbits of the 31 free pairs (pair 0, Qian/Kun, is fixed), each listed once, in the
    order of their smallest members. `sat.py` sorts its orbits by (size, members); among
    orbits of one size that is the same order, because the orbits are disjoint and each is
    ascending. -/
def pairOrbits : List (List Nat) :=
  ((List.range 31).map (· + 1)).filterMap fun p =>
    if (orbitOf p).headD 99 == p then some (orbitOf p) else none

/-- orbit number `idx` among the orbits of `size` pairs (`sat.py _orbit_by`). -/
def orbitBy (size idx : Nat) : List Nat :=
  (pairOrbits.filter fun o => o.length == size).getD idx []

/-- the pair list of an orbit union, in orbit-append order (`sat.py subset_pairlist`). -/
def unionPl (spec : List (Nat × Nat)) : List Nat := spec.flatMap fun si => orbitBy si.1 si.2

/-- the rungs used in this file, by their rows of `f1c5_unions[]` / `F1C5_UNIONS`. -/
def pl3 : List Nat := unionPl [(3, 0)]
def pl4 : List Nat := unionPl [(4, 0)]
def pl6 : List Nat := unionPl [(3, 0), (3, 1)]
def pl7 : List Nat := unionPl [(3, 0), (4, 0)]
def pl9 : List Nat := unionPl [(3, 0), (3, 1), (3, 2)]
def pl10 : List Nat := unionPl [(3, 0), (3, 1), (4, 0)]
def pl12 : List Nat := unionPl [(3, 0), (3, 1), (6, 0)]

/-- an orbit union that is NOT a row of `f1c5_unions[]`: orbits 3.0 and 3.2, i.e. rung 9
    without orbit 3.1. Used only in §10, to exercise C2 between two hexagrams of an
    instance at a size the kernel can afford. -/
def plInner : List Nat := unionPl [(3, 0), (3, 2)]

/-- 48 position maps commute with reversal. -/
theorem g48_card : G48.length = 48 := by decide +kernel

/-- every one of them sends the two hexagrams of a King Wen pair into one pair, so the
    action on pairs is well defined. -/
theorem g48_acts_on_pairs :
    (G48.all fun g => (List.range 32).all fun p =>
      pairOf (hexAct g (KW.getD (2*p) 99)) == pairOf (hexAct g (KW.getD (2*p+1) 99))) = true := by
  decide +kernel

/-- **the seven orbits of the 31 free pairs**, computed by the kernel. -/
theorem pairOrbits_eq :
    pairOrbits = [[1, 9, 17, 19, 22, 25], [2, 12, 16, 18, 24, 28], [3, 7, 11], [4, 6, 21],
                  [5, 8, 26, 31], [10, 15, 20, 23, 27, 29], [13, 14, 30]] := by
  decide +kernel

/-- each listed set is closed under all 48 maps... -/
theorem pairOrbits_closed :
    (pairOrbits.all fun o => G48.all fun g => o.all fun p => o.contains (pairImg g p)) = true := by
  rw [pairOrbits_eq]; decide +kernel

/-- ...and together they hold each of the pairs 1..31 exactly once. Each set is, by its
    definition, the image of its smallest member; with closure they are therefore the
    connected components `solve.c` and `sat.py` find by union-find. -/
theorem pairOrbits_partition :
    ((List.range 31).all fun i => (pairOrbits.filter fun o => o.contains (i + 1)).length == 1)
      = true := by
  rw [pairOrbits_eq]; decide +kernel

/-- pair 0 (Qian, Kun) is fixed by every map. -/
theorem pair0_fixed : orbitOf 0 = [0] := by decide +kernel

/-- **the derived pair lists equal the constants the earlier version of this file typed in**
    (and the lists the enumerator prints). -/
theorem pl3_eq : pl3 = [3, 7, 11] := by
  unfold pl3 unionPl orbitBy; rw [pairOrbits_eq]; decide +kernel
theorem pl4_eq : pl4 = [5, 8, 26, 31] := by
  unfold pl4 unionPl orbitBy; rw [pairOrbits_eq]; decide +kernel
theorem pl6_eq : pl6 = [3, 7, 11, 4, 6, 21] := by
  unfold pl6 unionPl orbitBy; rw [pairOrbits_eq]; decide +kernel
theorem pl7_eq : pl7 = [3, 7, 11, 5, 8, 26, 31] := by
  unfold pl7 unionPl orbitBy; rw [pairOrbits_eq]; decide +kernel
theorem pl9_eq : pl9 = [3, 7, 11, 4, 6, 21, 13, 14, 30] := by
  unfold pl9 unionPl orbitBy; rw [pairOrbits_eq]; decide +kernel
theorem pl10_eq : pl10 = [3, 7, 11, 4, 6, 21, 5, 8, 26, 31] := by
  unfold pl10 unionPl orbitBy; rw [pairOrbits_eq]; decide +kernel
theorem pl12_eq : pl12 = [3, 7, 11, 4, 6, 21, 1, 9, 17, 19, 22, 25] := by
  unfold pl12 unionPl orbitBy; rw [pairOrbits_eq]; decide +kernel
theorem plInner_eq : plInner = [3, 7, 11, 13, 14, 30] := by
  unfold plInner unionPl orbitBy; rw [pairOrbits_eq]; decide +kernel

/-- the budgets B0, as counts over the distance classes (1, 2, 3, 4, 6). -/
def b03 : List Nat := [1, 2, 0, 0, 0]
def b04 : List Nat := [0, 2, 1, 1, 0]
def b06 : List Nat := [1, 4, 0, 1, 0]
def b07 : List Nat := [1, 5, 0, 1, 0]
def b09 : List Nat := [2, 5, 0, 2, 0]

/-- C1 on a sequence of n+1 slots: each slot is a hexagram followed by its partner. -/
def c1ok (n : Nat) (l : List Nat) : Bool :=
  (List.range (n+1)).all fun i => l.getD (2*i+1) 99 == partner (l.getD (2*i) 99)

/-- C4 (as in KingWen.lean). -/
def c4ok (l : List Nat) : Bool := l.getD 0 99 == 63 && l.getD 1 99 == 0

/-- the n between-pair distances: from the exit of slot i to the entry of slot i+1. -/
def boundaries (n : Nat) (l : List Nat) : List Nat :=
  (List.range n).map fun i => ham (l.getD (2*i+1) 99) (l.getD (2*i+2) 99)

/-- C2: no between-pair transition of distance 5. -/
def c2ok (n : Nat) (l : List Nat) : Bool := (boundaries n l).all (· != 5)

/-- counts of a distance list over the classes (1, 2, 3, 4, 6). -/
def classCounts (t : List Nat) : List Nat :=
  [1, 2, 3, 4, 6].map fun d => (t.filter (· == d)).length

/-- C5: the between-pair distances realise the budget exactly. -/
def c5ok (n : Nat) (b0 : List Nat) (l : List Nat) : Bool :=
  classCounts (boundaries n l) == b0

/-- validity of a full sequence (opening pair included). -/
def validSeq (n : Nat) (b0 : List Nat) (l : List Nat) : Bool :=
  c1ok n l && c4ok l && c2ok n l && c5ok n b0 l

/-- the hexagrams of a rung's sequences: the opening pair, then the rung's pairs. -/
def seqHex (pl : List Nat) : List Nat := 63 :: 0 :: rungHex pl

/- ------------------ §2 enumeration of orderings with early pruning ------------------

   The kernel cannot afford to test all 10! orderings of the n = 4 sequence (a plain
   scan of the 8! orderings of eight hexagrams already peaks above 11 GB). `sel` builds
   orderings front to back and drops a branch as soon as its prefix fails a test `ok`.
   `mem_sel_filter` proves — structurally, for every list — that nothing valid is lost,
   provided validity implies `ok` on every prefix. So the candidate list is a proved
   superset of the valid orderings, not a trusted generator. -/

/-- orderings of `rem` appended to `pre`, keeping only branches whose every extension
    step passes `ok`. `k` is the number of elements still to place. -/
def sel (ok : List Nat → Bool) : Nat → List Nat → List Nat → List (List Nat)
  | 0, pre, _ => [pre]
  | k+1, pre, rem =>
      rem.flatMap fun x =>
        if ok (pre ++ [x]) then sel ok k (pre ++ [x]) (rem.erase x) else []

/-- C1 on the complete slots of a prefix. -/
def c1pre (p : List Nat) : Bool :=
  (List.range (p.length / 2)).all fun i => p.getD (2*i+1) 99 == partner (p.getD (2*i) 99)

/-- C4 on the positions a prefix has (an absent position passes). -/
def c4pre (p : List Nat) : Bool := p.getD 0 63 == 63 && p.getD 1 0 == 0

/-- the pruning test: C4 and C1 as far as the prefix reaches. -/
def okPre (p : List Nat) : Bool := c4pre p && c1pre p

/-- every member of `sel` is `pre` followed by an ordering of `rem`. -/
theorem sel_sound (ok : List Nat → Bool) :
    ∀ (k : Nat) (pre rem l : List Nat), rem.length = k → l ∈ sel ok k pre rem →
      ∃ t, l = pre ++ t ∧ t.Perm rem
  | 0, pre, rem, l, hlen, h => by
      have hr : rem = [] := List.eq_nil_of_length_eq_zero hlen
      subst hr
      simp [sel] at h
      exact ⟨[], by simp [h], List.Perm.refl _⟩
  | k+1, pre, rem, l, hlen, h => by
      rw [sel] at h
      obtain ⟨x, hx, hl⟩ := List.mem_flatMap.mp h
      by_cases hok : ok (pre ++ [x]) = true
      · rw [if_pos hok] at hl
        have hlen' : (rem.erase x).length = k := by
          have := List.length_erase_of_mem hx
          omega
        obtain ⟨t, rfl, ht⟩ := sel_sound ok k (pre ++ [x]) (rem.erase x) l hlen' hl
        exact ⟨x :: t, by simp, (ht.cons x).trans (List.perm_cons_erase hx).symm⟩
      · rw [if_neg hok] at hl
        simp at hl

/-- every ordering of `rem` all of whose prefixes pass `ok` is in `sel`. -/
theorem sel_complete (ok : List Nat → Bool) :
    ∀ (k : Nat) (pre rem t : List Nat), rem.length = k → t.Perm rem →
      (∀ j, ok (pre ++ t.take j) = true) → pre ++ t ∈ sel ok k pre rem
  | 0, pre, rem, t, hlen, hp, _ => by
      have hr : rem = [] := List.eq_nil_of_length_eq_zero hlen
      subst hr
      have ht : t = [] := hp.eq_nil
      subst ht
      simp [sel]
  | k+1, pre, rem, t, hlen, hp, hok => by
      cases t with
      | nil => exact absurd (hp.length_eq.trans hlen).symm (Nat.succ_ne_zero k)
      | cons x t' =>
          have hx : x ∈ rem := hp.mem_iff.mp (by simp)
          have hlen' : (rem.erase x).length = k := by
            have := List.length_erase_of_mem hx
            omega
          have hp' : t'.Perm (rem.erase x) := by
            have := hp.erase x
            rwa [List.erase_cons_head] at this
          have hok' : ∀ j, ok ((pre ++ [x]) ++ t'.take j) = true := by
            intro j
            simpa using hok (j+1)
          have ih := sel_complete ok k (pre ++ [x]) (rem.erase x) t' hlen' hp' hok'
          have h1 : ok (pre ++ [x]) = true := by simpa using hok 1
          have e : pre ++ x :: t' = (pre ++ [x]) ++ t' := by simp
          rw [sel]
          refine List.mem_flatMap.mpr ⟨x, hx, ?_⟩
          rw [if_pos h1, e]
          exact ih

/-- every member of `sel` begins with `pre`. -/
theorem sel_prefix (ok : List Nat → Bool) :
    ∀ (k : Nat) (pre rem l : List Nat), l ∈ sel ok k pre rem → ∃ t, l = pre ++ t
  | 0, pre, rem, l, h => by
      simp [sel] at h
      exact ⟨[], by simp [h]⟩
  | k+1, pre, rem, l, h => by
      rw [sel] at h
      obtain ⟨x, _, hl⟩ := List.mem_flatMap.mp h
      by_cases hok : ok (pre ++ [x]) = true
      · rw [if_pos hok] at hl
        obtain ⟨t, rfl⟩ := sel_prefix ok k (pre ++ [x]) (rem.erase x) l hl
        exact ⟨x :: t, by simp⟩
      · rw [if_neg hok] at hl
        simp at hl

/-- `sel` over distinct elements lists no ordering twice. -/
theorem sel_nodup (ok : List Nat → Bool) :
    ∀ (k : Nat) (pre rem : List Nat), rem.Nodup → (sel ok k pre rem).Nodup
  | 0, pre, rem, _ => by simp [sel]
  | k+1, pre, rem, hnd => by
      rw [sel]
      unfold List.Nodup
      rw [List.pairwise_flatMap]
      refine ⟨fun x _ => ?_, ?_⟩
      · by_cases hok : ok (pre ++ [x]) = true
        · rw [if_pos hok]
          exact sel_nodup ok k (pre ++ [x]) (rem.erase x) (hnd.erase x)
        · rw [if_neg hok]
          exact List.Pairwise.nil
      · refine List.Pairwise.imp ?_ hnd
        intro a b hab u hu v hv huv
        by_cases hoka : ok (pre ++ [a]) = true
        · by_cases hokb : ok (pre ++ [b]) = true
          · rw [if_pos hoka] at hu
            rw [if_pos hokb] at hv
            obtain ⟨t, rfl⟩ := sel_prefix ok k _ _ u hu
            obtain ⟨t', rfl⟩ := sel_prefix ok k _ _ v hv
            simp at huv
            exact hab huv.1
          · rw [if_neg hokb] at hv
            simp at hv
        · rw [if_neg hoka] at hu
          simp at hu

/-- **the pruned list is exact.** If `P` implies `ok` on every prefix, then the members
    of `(sel ok …).filter P` are exactly the orderings of `xs` that satisfy `P`. -/
theorem mem_sel_filter (ok P : List Nat → Bool) (xs : List Nat)
    (h : ∀ l, l.length = xs.length → P l = true → ∀ j, ok (l.take j) = true)
    (l : List Nat) :
    l ∈ (sel ok xs.length [] xs).filter P ↔ (l.Perm xs ∧ P l = true) := by
  rw [List.mem_filter]
  constructor
  · rintro ⟨hm, hP⟩
    obtain ⟨t, rfl, ht⟩ := sel_sound ok xs.length [] xs l rfl hm
    exact ⟨by simpa using ht, hP⟩
  · rintro ⟨hp, hP⟩
    have hm := sel_complete ok xs.length [] xs l rfl hp
      (fun j => by simpa using h l hp.length_eq hP j)
    exact ⟨by simpa using hm, hP⟩

theorem getD_take (d : Nat) :
    ∀ (l : List Nat) (m i : Nat), i < m → (l.take m).getD i d = l.getD i d
  | [], _, _, _ => by simp
  | _ :: _, 0, i, h => absurd h (Nat.not_lt_zero i)
  | _ :: _, _+1, 0, _ => by simp
  | _ :: l, m+1, i+1, h => by
      simp only [List.take_succ_cons, List.getD_cons_succ]
      exact getD_take d l m i (Nat.lt_of_succ_lt_succ h)

/-- C1 on a full sequence gives C1 on the complete slots of every prefix. -/
theorem c1pre_take (n : Nat) (l : List Nat) (hlen : l.length = 2*n+2)
    (h : c1ok n l = true) (j : Nat) : c1pre (l.take j) = true := by
  unfold c1ok at h
  unfold c1pre
  simp only [List.all_eq_true, List.mem_range] at h ⊢
  intro i hi
  have hj : (l.take j).length ≤ j := by
    rw [List.length_take]; exact Nat.min_le_left _ _
  have hl : (l.take j).length ≤ l.length := by
    rw [List.length_take]; exact Nat.min_le_right _ _
  have h1 : 2*i+1 < j := by omega
  have h0 : 2*i < j := by omega
  rw [getD_take 99 l j _ h1, getD_take 99 l j _ h0]
  exact h i (by omega)

/-- C4 on a full sequence gives C4 on every prefix. -/
theorem c4pre_take (l : List Nat) (h : c4ok l = true) (j : Nat) :
    c4pre (l.take j) = true := by
  cases l with
  | nil => simp [c4ok] at h
  | cons a l =>
    cases l with
    | nil => simp [c4ok] at h
    | cons b r =>
      simp [c4ok] at h
      obtain ⟨ha, hb⟩ := h
      subst ha
      subst hb
      cases j with
      | zero => simp [c4pre]
      | succ j =>
        cases j with
        | zero => simp [c4pre]
        | succ j => simp [c4pre]

/-- the candidate list: the orderings of the sequence's hexagrams that pass C4 and C1 on
    every prefix (at n = 4, 384 of the 3,628,800 orderings). By `mem_cands_filter` it
    contains every valid ordering. -/
def cands (pl : List Nat) : List (List Nat) :=
  sel okPre (seqHex pl).length [] (seqHex pl)

/-- the same with C1 pruning only (used to measure what C4 removes). -/
def candsC1 (pl : List Nat) : List (List Nat) :=
  sel c1pre (seqHex pl).length [] (seqHex pl)

/-- the valid sequences of a rung, as a list. -/
def rungSeqs (n : Nat) (pl b0 : List Nat) : List (List Nat) :=
  (cands pl).filter (validSeq n b0)

/-- for any test `P` that implies C1 and C4: `(cands pl).filter P` holds exactly the
    orderings of the sequence's hexagrams that satisfy `P`. -/
theorem mem_cands_filter (n : Nat) (pl : List Nat) (P : List Nat → Bool)
    (hn : (seqHex pl).length = 2*n+2)
    (hP : ∀ l, P l = true → c1ok n l = true ∧ c4ok l = true) (l : List Nat) :
    l ∈ (cands pl).filter P ↔ (l.Perm (seqHex pl) ∧ P l = true) := by
  unfold cands
  refine mem_sel_filter okPre P (seqHex pl) (fun l hl hPl j => ?_) l
  obtain ⟨h1, h4⟩ := hP l hPl
  unfold okPre
  rw [c4pre_take l h4 j, c1pre_take n l (hl.trans hn) h1 j]
  rfl

/-- for any test `P` that implies C1: `(candsC1 pl).filter P` holds exactly the
    orderings of the sequence's hexagrams that satisfy `P`. -/
theorem mem_candsC1_filter (n : Nat) (pl : List Nat) (P : List Nat → Bool)
    (hn : (seqHex pl).length = 2*n+2)
    (hP : ∀ l, P l = true → c1ok n l = true) (l : List Nat) :
    l ∈ (candsC1 pl).filter P ↔ (l.Perm (seqHex pl) ∧ P l = true) := by
  unfold candsC1
  exact mem_sel_filter c1pre P (seqHex pl)
    (fun l hl hPl j => c1pre_take n l (hl.trans hn) (hP l hPl) j) l

theorem validSeq_c1_c4 (n : Nat) (b0 l : List Nat) (h : validSeq n b0 l = true) :
    c1ok n l = true ∧ c4ok l = true := by
  simp only [validSeq, Bool.and_eq_true] at h
  exact ⟨h.1.1.1, h.1.1.2⟩

/-- membership in `rungSeqs`: an ordering of the sequence's hexagrams that is valid. -/
theorem mem_rungSeqs (n : Nat) (pl b0 : List Nat) (hn : (seqHex pl).length = 2*n+2)
    (l : List Nat) :
    l ∈ rungSeqs n pl b0 ↔ (l.Perm (seqHex pl) ∧ validSeq n b0 l = true) :=
  mem_cands_filter n pl (validSeq n b0) hn (validSeq_c1_c4 n b0) l

/-- `rungSeqs` lists no sequence twice, whenever the rung's hexagrams are distinct. -/
theorem rungSeqs_nodup (n : Nat) (pl b0 : List Nat) (h : (seqHex pl).Nodup) :
    (rungSeqs n pl b0).Nodup :=
  List.Pairwise.sublist List.filter_sublist (sel_nodup okPre (seqHex pl).length [] (seqHex pl) h)

/- ------------------ §3 the instances, spelled out ------------------ -/

/-- the n = 3 rung's hexagrams: pairs (2,16), (4,8), (32,1). -/
theorem rung3_hex : rungHex pl3 = [2, 16, 4, 8, 32, 1] := by rw [pl3_eq]; decide

/-- the n = 4 rung's hexagrams: pairs (7,56), (25,38), (52,11), (21,42). -/
theorem rung4_hex : rungHex pl4 = [7, 56, 25, 38, 52, 11, 21, 42] := by rw [pl4_eq]; decide

theorem rung3_len : (seqHex pl3).length = 2*3+2 := by rw [pl3_eq]; decide
theorem rung4_len : (seqHex pl4).length = 2*4+2 := by rw [pl4_eq]; decide

/-- both budgets total the number of boundaries, so C5 leaves no boundary outside the
    five classes (in particular none of distance 0 or 5). -/
theorem b03_total : b03.sum = 3 := by decide
theorem b04_total : b04.sum = 4 := by decide
theorem b06_total : b06.sum = 6 := by decide
theorem b07_total : b07.sum = 7 := by decide
theorem b09_total : b09.sum = 9 := by decide

/- ------------------ §4 the counts ------------------ -/

theorem rung3_count : (rungSeqs 3 pl3 b03).length = 48 := by rw [pl3_eq]; decide +kernel
theorem rung4_count : (rungSeqs 4 pl4 b04).length = 144 := by rw [pl4_eq]; decide +kernel

/-- the lists carry no repeated sequence (structural: `rungSeqs_nodup`). -/
theorem rung3_nodup : (rungSeqs 3 pl3 b03).Nodup :=
  rungSeqs_nodup 3 pl3 b03 (by rw [pl3_eq]; decide)
theorem rung4_nodup : (rungSeqs 4 pl4 b04).Nodup :=
  rungSeqs_nodup 4 pl4 b04 (by rw [pl4_eq]; decide)

/-- **n = 3, count 48.** There is a duplicate-free list of length 48 whose members are
    exactly the orderings of the eight hexagrams 63, 0, 2, 16, 4, 8, 32, 1 that satisfy
    C1, C4, C2 and C5 with budget (1,2,0,0,0). -/
theorem rung3_card :
    ∃ L : List (List Nat), L.Nodup ∧
      (∀ l, l ∈ L ↔ (l.Perm (seqHex pl3) ∧ validSeq 3 b03 l = true)) ∧ L.length = 48 :=
  ⟨rungSeqs 3 pl3 b03, rung3_nodup, mem_rungSeqs 3 pl3 b03 rung3_len, rung3_count⟩

/-- **n = 4, count 144.** There is a duplicate-free list of length 144 whose members are
    exactly the orderings of the ten hexagrams 63, 0, 7, 56, 25, 38, 52, 11, 21, 42 that
    satisfy C1, C4, C2 and C5 with budget (0,2,1,1,0). -/
theorem rung4_card :
    ∃ L : List (List Nat), L.Nodup ∧
      (∀ l, l ∈ L ↔ (l.Perm (seqHex pl4) ∧ validSeq 4 b04 l = true)) ∧ L.length = 144 :=
  ⟨rungSeqs 4 pl4 b04, rung4_nodup, mem_rungSeqs 4 pl4 b04 rung4_len, rung4_count⟩

/- ------------------ §5 which constraint does the cutting ------------------

   Each list below is `(cands pl).filter P` or `(candsC1 pl).filter P` for a test `P`
   that implies C1 (and C4 for `cands`), so by `mem_cands_filter` / `mem_candsC1_filter`
   its length counts the orderings satisfying `P`. -/

/-- n = 3: C1 ∩ C4 alone leaves exactly 48 — C2 and C5 remove nothing at this rung. -/
theorem rung3_c1c4_count :
    ((cands pl3).filter fun l => c1ok 3 l && c4ok l).length = 48 := by
  rw [pl3_eq]; decide +kernel

/-- n = 3 without C4: 96 orderings satisfy C1 ∩ C2 ∩ C5, so C4 removes half. -/
theorem rung3_count_without_c4 :
    ((candsC1 pl3).filter fun l => c1ok 3 l && c2ok 3 l && c5ok 3 b03 l).length = 96 := by
  rw [pl3_eq]; decide +kernel

/-- n = 4: C1 ∩ C4 leaves 384 = 4!·2⁴ orderings. -/
theorem rung4_c1c4_count :
    ((cands pl4).filter fun l => c1ok 4 l && c4ok l).length = 384 := by
  rw [pl4_eq]; decide +kernel

/-- n = 4: C1 ∩ C4 ∩ C2 is still 384 — C2 removes nothing; C5 cuts 384 to 144. -/
theorem rung4_c1c4c2_count :
    ((cands pl4).filter fun l => c1ok 4 l && c4ok l && c2ok 4 l).length = 384 := by
  rw [pl4_eq]; decide +kernel

/-- n = 4: THE COUNT ALONE DOES NOT IDENTIFY THE BUDGET. The different budget
    (0,1,1,2,0) also has exactly 144 valid sequences; the budget in force is tied to
    its definition by `deriveB0_rung4` (§6), not by the number 144. -/
theorem rung4_other_budget_also_144 :
    (rungSeqs 4 pl4 [0, 1, 1, 2, 0]).length = 144 := by rw [pl4_eq]; decide +kernel

/-- n = 4: the other two budgets that occur have 48 each; 144 + 144 + 48 + 48 = 384, so
    the four budgets account for every C1 ∩ C4 ordering. -/
theorem rung4_budget_0013_count : (rungSeqs 4 pl4 [0, 0, 1, 3, 0]).length = 48 := by
  rw [pl4_eq]; decide +kernel
theorem rung4_budget_0310_count : (rungSeqs 4 pl4 [0, 3, 1, 0, 0]).length = 48 := by
  rw [pl4_eq]; decide +kernel

/- ---- a second, unpruned enumeration at n = 3 (cross-check of §2) ---- -/

/-- n = 3 by plain scan: of all 720 orderings w of the rung's six hexagrams, exactly 48
    make 63 :: 0 :: w valid. No pruning, and KingWen.lean's own `perms`. -/
theorem rung3_count_unpruned :
    ((perms (rungHex pl3)).filter fun w => validSeq 3 b03 (63 :: 0 :: w)).length = 48 := by
  rw [pl3_eq]; decide +kernel

/-- ...and the two enumerations give the same sequences, not merely the same number. -/
theorem rung3_unpruned_same_set :
    (((perms (rungHex pl3)).filter fun w => validSeq 3 b03 (63 :: 0 :: w)).all
      fun w => (rungSeqs 3 pl3 b03).contains (63 :: 0 :: w)) = true := by
  rw [pl3_eq]; decide +kernel

/- ------------------ §6 the budgets are the `derive_b0` budgets ------------------ -/

/-- one level of the first-completion search: try the remaining pairs in list order,
    each in orientation 0 (enter the pair's second hexagram, leave by its first) and
    then orientation 1; skip a distance-5 entry; the first success wins.
    `pre` holds the already-passed pairs, reversed. -/
def tryAll (rec : List (Nat × Nat) → Nat → Option (List Nat)) (last : Nat) :
    List (Nat × Nat) → List (Nat × Nat) → Option (List Nat)
  | _, [] => none
  | pre, q :: post =>
    let rest := pre.reverse ++ post
    let t0 := if ham last q.2 == 5 then none
              else (rec rest q.1).map (ham last q.2 :: ·)
    match t0 with
    | some r => some r
    | none =>
      let t1 := if ham last q.1 == 5 then none
                else (rec rest q.2).map (ham last q.1 :: ·)
      match t1 with
      | some r => some r
      | none => tryAll rec last (q :: pre) post

/-- the deterministic first-completion DFS of `solve.c f1c5_b0_dfs` / `sat.py derive_b0`:
    the boundary distances of the first complete walk found, or none. -/
def b0dfs : Nat → List (Nat × Nat) → Nat → Option (List Nat)
  | 0, rem, _ => if rem.isEmpty then some [] else none
  | fuel+1, rem, last => if rem.isEmpty then some [] else tryAll (b0dfs fuel) last [] rem

/-- `derive_b0`: the class counts of that first walk (start exit 0 = Kun). -/
def deriveB0 (pl : List Nat) : Option (List Nat) :=
  (b0dfs pl.length (kwPairs pl) 0).map classCounts

theorem deriveB0_rung3 : deriveB0 pl3 = some b03 := by rw [pl3_eq]; decide +kernel
theorem deriveB0_rung4 : deriveB0 pl4 = some b04 := by rw [pl4_eq]; decide +kernel
theorem deriveB0_rung6 : deriveB0 pl6 = some b06 := by rw [pl6_eq]; decide +kernel
theorem deriveB0_rung7 : deriveB0 pl7 = some b07 := by rw [pl7_eq]; decide +kernel
theorem deriveB0_rung9 : deriveB0 pl9 = some b09 := by rw [pl9_eq]; decide +kernel
theorem deriveB0_rung10 : deriveB0 pl10 = some [1, 6, 0, 3, 0] := by rw [pl10_eq]; decide +kernel
theorem deriveB0_rung12 : deriveB0 pl12 = some [1, 8, 1, 2, 0] := by rw [pl12_eq]; decide +kernel

/- ------------------ §7 a counter the kernel can afford ------------------

   The list of §2 is exact, but the kernel pays for every ordering it holds: n = 6 has
   46,080 orderings that satisfy C1 and C4, and a kernel scan of them was stopped at 6 GB.
   This section counts the same list without building it. The test on a prefix is written
   as a fold: a state is updated by each hexagram placed, and the prefix passes while the
   state is alive. `cntZ` walks the same tree as `sel` but carries the state instead of
   the prefix, and returns a number. `cntZ_eq` proves, for every fold, that this number is
   the length of the filtered list of §2 — so `mem_sel_filter` still says what is counted.

   Why it is cheap: two prefixes that place the same hexagrams and reach the same state
   give the same subterm, and the kernel evaluates a repeated subterm once. `goZ` rebuilds
   the list of remaining hexagrams in their original order, and `norm` and `forceL`
   rewrite the state and that list in a fixed form, so that "the same" is literal. Nothing
   in the proofs depends on that sharing; only the running time does. -/

/-- for each element x of a list, in order: `f x r`, where r is the other elements in
    their order; summed. `pre` holds the elements already passed, newest first. -/
def goZ (f : Nat → List Nat → Nat) : List Nat → List Nat → Nat
  | _, [] => 0
  | pre, x :: post => f x (pre.reverseAux post) + goZ f (x :: pre) post

theorem goZ_eq (f : Nat → List Nat → Nat) :
    ∀ (post pre : List Nat), (pre.reverseAux post).Nodup →
      goZ f pre post = (post.map fun x => f x ((pre.reverseAux post).erase x)).sum
  | [], _, _ => by simp [goZ]
  | x :: post, pre, h => by
      have h' : (pre.reverse ++ x :: post).Nodup := by
        rw [← List.reverseAux_eq]; exact h
      have h'' : (x :: (pre.reverse ++ post)).Nodup := List.perm_middle.nodup_iff.mp h'
      have hx : x ∉ pre.reverse := fun hm =>
        (List.nodup_cons.mp h'').1 (List.mem_append_left _ hm)
      have e1 : (pre.reverseAux (x :: post)).erase x = pre.reverseAux post := by
        rw [List.reverseAux_eq, List.reverseAux_eq, List.erase_append_right _ hx,
          List.erase_cons_head]
      have ih := goZ_eq f post (x :: pre) h
      rw [goZ, ih, List.map_cons, List.sum_cons, e1] <;> rfl

/-- the number of orderings `sel` would list and the final test `fin` would keep, with the
    prefix test "the state is alive". `norm` must be the identity (`hnorm` below); it only
    fixes the form in which the state is written. -/
def cntZ {σ : Type} (step : σ → Nat → σ) (fin alive : σ → Bool)
    (norm : σ → (σ → Nat) → Nat) : Nat → σ → List Nat → Nat
  | 0, s, _ => if fin s then 1 else 0
  | k+1, s, rem =>
      goZ (fun x r => norm (step s x) fun s' =>
        if alive s' then cntZ step fin alive norm k s' r else 0) [] rem

theorem length_filter_flatMap (p : List Nat → Bool) (f : Nat → List (List Nat)) :
    ∀ l : List Nat, ((l.flatMap f).filter p).length = (l.map fun x => ((f x).filter p).length).sum
  | [] => by simp
  | a :: l => by
      rw [List.flatMap_cons, List.filter_append, List.length_append, List.map_cons,
        List.sum_cons, length_filter_flatMap p f l]

/-- **the counter counts the list of §2.** For a prefix test and a final test given by a
    fold, `cntZ` equals the length of the filtered `sel` list. -/
theorem cntZ_eq {σ : Type} (step : σ → Nat → σ) (fin alive : σ → Bool)
    (norm : σ → (σ → Nat) → Nat) (hnorm : ∀ s f, norm s f = f s) (s0 : σ) :
    ∀ (k : Nat) (pre rem : List Nat), rem.Nodup →
      cntZ step fin alive norm k (pre.foldl step s0) rem =
        ((sel (fun p => alive (p.foldl step s0)) k pre rem).filter
          fun p => fin (p.foldl step s0)).length
  | 0, pre, rem, _ => by
      cases h : fin (pre.foldl step s0) <;> simp [cntZ, sel, h]
  | k+1, pre, rem, hnd => by
      rw [cntZ, goZ_eq _ rem [] hnd, sel, length_filter_flatMap]
      congr 1
      apply List.map_congr_left
      intro x _
      have e : step (pre.foldl step s0) x = (pre ++ [x]).foldl step s0 := by simp
      have ih := cntZ_eq step fin alive norm hnorm s0 k (pre ++ [x]) (rem.erase x) (hnd.erase x)
      show norm (step (pre.foldl step s0) x)
            (fun s' => if alive s' = true then cntZ step fin alive norm k s' (rem.erase x) else 0)
          = ((if alive ((pre ++ [x]).foldl step s0) = true
                then sel (fun p => alive (p.foldl step s0)) k (pre ++ [x]) (rem.erase x)
                else []).filter fun p => fin (p.foldl step s0)).length
      rw [hnorm]
      show (if alive (step (pre.foldl step s0) x) = true
              then cntZ step fin alive norm k (step (pre.foldl step s0) x) (rem.erase x) else 0) = _
      rw [e]
      cases h : alive ((pre ++ [x]).foldl step s0)
      · rfl
      · exact ih

/- ---- the same counter with two shortcuts (this is the one the kernel runs) ----

   `cntH` is `cntZ` with (a) a hint: when the state admits only one next hexagram (the
   partner of the entry just placed), that hexagram is looked up instead of every
   remaining hexagram being tried and rejected; (b) the list of remaining hexagrams
   rewritten cell by cell before each call (`forceL`), so that equal lists are equal
   terms. `cntH_eq` proves `cntH = cntZ`. -/

/-- the other elements of a list, in order, once p is found (none if p does not occur). -/
def pickZ (p : Nat) : List Nat → List Nat → Option (List Nat)
  | _, [] => none
  | pre, x :: post => if x == p then some (pre.reverseAux post) else pickZ p (x :: pre) post

theorem pickZ_eq (p : Nat) : ∀ (post pre : List Nat),
    pickZ p pre post = if p ∈ post then some (pre.reverseAux (post.erase p)) else none
  | [], pre => by simp [pickZ]
  | x :: post, pre => by
      by_cases h : x = p
      · subst h; simp [pickZ]
      · have h' : ¬ p = x := fun e => h e.symm
        have ih := pickZ_eq p post (x :: pre)
        simp [pickZ, h, h', ih, List.reverseAux]

/-- the identity on lists, written so that the kernel rebuilds the list before passing it on. -/
def forceL {α : Type} : List Nat → (List Nat → α) → α
  | [], f => f []
  | x :: t, f => forceL t fun t' => f (x :: t')

theorem forceL_eq {α : Type} : ∀ (l : List Nat) (f : List Nat → α), forceL l f = f l
  | [], _ => rfl
  | x :: t, f => by rw [forceL, forceL_eq t]

theorem sum_map_zero (G : Nat → Nat) :
    ∀ l : List Nat, (∀ x, x ∈ l → G x = 0) → (l.map G).sum = 0
  | [], _ => rfl
  | a :: l, h => by
      rw [List.map_cons, List.sum_cons, h a (by simp),
        sum_map_zero G l (fun x hx => h x (by simp [hx]))]

theorem sum_map_single (G : Nat → Nat) (p : Nat) :
    ∀ l : List Nat, l.Nodup → p ∈ l → (∀ x, x ∈ l → x ≠ p → G x = 0) → (l.map G).sum = G p
  | [], _, hp, _ => by simp at hp
  | a :: l, hnd, hp, h => by
      rw [List.nodup_cons] at hnd
      rw [List.map_cons, List.sum_cons]
      by_cases ha : a = p
      · subst ha
        rw [sum_map_zero G l (fun x hx => h x (by simp [hx]) (fun e => hnd.1 (e ▸ hx))),
          Nat.add_zero]
      · have hp' : p ∈ l := by
          cases List.mem_cons.mp hp with
          | inl e => exact absurd e.symm ha
          | inr m => exact m
        rw [h a (by simp) ha,
          sum_map_single G p l hnd.2 hp' (fun x hx => h x (by simp [hx])), Nat.zero_add]

def cntH {σ : Type} (step : σ → Nat → σ) (fin alive : σ → Bool)
    (norm : σ → (σ → Nat) → Nat) (hint : σ → Option Nat) : Nat → σ → List Nat → Nat
  | 0, s, _ => if fin s then 1 else 0
  | k+1, s, rem =>
      match hint s with
      | some p =>
          match pickZ p [] rem with
          | some r => norm (step s p) fun s' =>
              if alive s' then forceL r fun r' => cntH step fin alive norm hint k s' r' else 0
          | none => 0
      | none =>
          goZ (fun x r => norm (step s x) fun s' =>
            if alive s' then forceL r fun r' => cntH step fin alive norm hint k s' r' else 0) [] rem

/-- **the shortcuts change nothing.** If the hint is sound (every hexagram other than the
    hinted one kills the state), `cntH` is `cntZ`. -/
theorem cntH_eq {σ : Type} (step : σ → Nat → σ) (fin alive : σ → Bool)
    (norm : σ → (σ → Nat) → Nat) (hint : σ → Option Nat) (hnorm : ∀ s f, norm s f = f s)
    (hhint : ∀ s p x, hint s = some p → x ≠ p → alive (step s x) = false) :
    ∀ (k : Nat) (s : σ) (rem : List Nat), rem.Nodup →
      cntH step fin alive norm hint k s rem = cntZ step fin alive norm k s rem
  | 0, _, _, _ => rfl
  | k+1, s, rem, hnd => by
      have hZ : cntZ step fin alive norm (k+1) s rem =
          (rem.map fun x => if alive (step s x) = true
              then cntZ step fin alive norm k (step s x) (rem.erase x) else 0).sum := by
        rw [cntZ, goZ_eq _ rem [] hnd]
        congr 1
        apply List.map_congr_left
        intro x _
        simp only [hnorm, List.reverseAux_nil]
      rw [hZ, cntH]
      cases hh : hint s with
      | none =>
          dsimp only
          rw [goZ_eq _ rem [] hnd]
          congr 1
          apply List.map_congr_left
          intro x _
          simp only [hnorm, forceL_eq, List.reverseAux_nil]
          rw [cntH_eq step fin alive norm hint hnorm hhint k (step s x) (rem.erase x)
            (hnd.erase x)]
      | some p =>
          have hz : ∀ x, x ∈ rem → x ≠ p →
              (if alive (step s x) = true
                then cntZ step fin alive norm k (step s x) (rem.erase x) else 0) = 0 := by
            intro x _ hx
            rw [hhint s p x hh hx]
            rfl
          dsimp only
          rw [pickZ_eq p rem []]
          by_cases hp : p ∈ rem
          · rw [if_pos hp, sum_map_single _ p rem hnd hp hz]
            simp only [hnorm, forceL_eq, List.reverseAux_nil]
            rw [cntH_eq step fin alive norm hint hnorm hhint k (step s p) (rem.erase p)
              (hnd.erase p)]
          · rw [if_neg hp, sum_map_zero _ rem (fun x hx => hz x hx (fun e => hp (e ▸ hx)))]

theorem alive_foldl_back {σ : Type} (step : σ → Nat → σ) (alive : σ → Bool)
    (h : ∀ s x, alive (step s x) = true → alive s = true) :
    ∀ (l : List Nat) (s : σ), alive (l.foldl step s) = true → alive s = true
  | [], _, hl => hl
  | x :: l, s, hl => h s x (alive_foldl_back step alive h l (step s x) hl)

/-- if a dead state stays dead, a sequence that ends alive was alive at every prefix. -/
theorem alive_take {σ : Type} (step : σ → Nat → σ) (alive : σ → Bool)
    (h : ∀ s x, alive (step s x) = true → alive s = true) (s0 : σ) (l : List Nat)
    (hl : alive (l.foldl step s0) = true) (j : Nat) :
    alive ((l.take j).foldl step s0) = true := by
  have e : l.foldl step s0 = (l.drop j).foldl step ((l.take j).foldl step s0) := by
    rw [← List.foldl_append, List.take_append_drop]
  rw [e] at hl
  exact alive_foldl_back step alive h _ _ hl

/-- `mem_sel_filter` for a fold: the filtered list holds exactly the orderings of `xs`
    that the fold accepts. -/
theorem mem_sel_fold {σ : Type} (step : σ → Nat → σ) (fin alive : σ → Bool)
    (hstep : ∀ s x, alive (step s x) = true → alive s = true)
    (hfin : ∀ s, fin s = true → alive s = true) (s0 : σ) (xs l : List Nat) :
    l ∈ (sel (fun p => alive (p.foldl step s0)) xs.length [] xs).filter
          (fun p => fin (p.foldl step s0))
      ↔ (l.Perm xs ∧ fin (l.foldl step s0) = true) :=
  mem_sel_filter _ _ xs (fun l _ hP j => alive_take step alive hstep s0 l (hfin _ hP) j) l

/- ------------------ §8 the fold for a sequence of pairs ------------------

   The state after the opening pair: the entry hexagram awaiting its partner (if any), the
   last exit, and a boundary state `b` of a type β chosen per count. A hexagram that enters
   a new pair passes its distance from the last exit to `bstep`; a hexagram that closes a
   pair must be the partner of the entry. `none` is the dead state. -/

abbrev WSt (β : Type) := Option (Option Nat × Nat × β)

def stepW {β : Type} (bstep : Nat → β → Option β) (s : WSt β) (x : Nat) : WSt β :=
  match s with
  | none => none
  | some (none, last, b) =>
      match bstep (ham last x) b with
      | some b' => some (some x, last, b')
      | none => none
  | some (some a, _, b) => if x == partner a then some (none, x, b) else none

def finW {β : Type} (bfin : β → Bool) : WSt β → Bool
  | some (none, _, b) => bfin b
  | _ => false

def aliveW {β : Type} (s : WSt β) : Bool := s.isSome

/-- after an entry hexagram, the only hexagram that keeps the state alive is its partner. -/
def hintW {β : Type} : WSt β → Option Nat
  | some (some a, _, _) => some (partner a)
  | _ => none

theorem hintW_sound {β : Type} (bstep : Nat → β → Option β) (s : WSt β) (p x : Nat)
    (h : hintW s = some p) (hx : x ≠ p) : aliveW (stepW bstep s x) = false := by
  match s, h with
  | none, h => simp [hintW] at h
  | some (none, _, _), h => simp [hintW] at h
  | some (some a, l, b), h =>
      have hp : partner a = p := by simpa [hintW] using h
      subst hp
      simp [stepW, aliveW, hx]

theorem stepW_alive {β : Type} (bstep : Nat → β → Option β) (s : WSt β) (x : Nat)
    (h : aliveW (stepW bstep s x) = true) : aliveW s = true := by
  cases s with
  | none => simp [stepW, aliveW] at h
  | some v => rfl

theorem finW_alive {β : Type} (bfin : β → Bool) (s : WSt β) (h : finW bfin s = true) :
    aliveW s = true := by
  cases s with
  | none => simp [finW] at h
  | some v => rfl

theorem foldl_stepW_none {β : Type} (bstep : Nat → β → Option β) :
    ∀ l : List Nat, l.foldl (stepW bstep) none = none
  | [] => rfl
  | _ :: l => foldl_stepW_none bstep l

/-- C1 on a list of whole pairs: each hexagram at an even position is followed by its
    partner. -/
def c1l : List Nat → Bool
  | a :: b :: t => b == partner a && c1l t
  | _ => true

/-- the between-pair distances of a list of whole pairs entered from exit `e`. -/
def bdFrom : Nat → List Nat → List Nat
  | e, c :: d :: t => ham e c :: bdFrom d t
  | _, _ => []

/-- a boundary-state machine run over a list of distances. -/
def bacc {β : Type} (bstep : Nat → β → Option β) (bfin : β → Bool) : β → List Nat → Bool
  | b, [] => bfin b
  | b, d :: t =>
      match bstep d b with
      | some b' => bacc bstep bfin b' t
      | none => false

/-- **what the fold accepts.** On a list of 2m hexagrams the fold ends in an accepting
    state exactly when the list satisfies C1 and its between-pair distances are accepted
    by the boundary machine. -/
theorem finW_foldl {β : Type} (bstep : Nat → β → Option β) (bfin : β → Bool) :
    ∀ (m : Nat) (w : List Nat) (last : Nat) (b : β), w.length = 2*m →
      finW bfin (w.foldl (stepW bstep) (some (none, last, b)))
        = (c1l w && bacc bstep bfin b (bdFrom last w))
  | 0, w, last, b, h => by
      have hw : w = [] := List.eq_nil_of_length_eq_zero h
      subst hw
      rfl
  | m+1, w, last, b, h => by
      match w, h with
      | [], h => simp at h <;> omega
      | [_], h => simp at h <;> omega
      | x :: y :: t, h =>
        have ht : t.length = 2*m := by simp at h; omega
        have ih := fun (b' : β) => finW_foldl bstep bfin m t y b' ht
        show finW bfin
              (t.foldl (stepW bstep) (stepW bstep (stepW bstep (some (none, last, b)) x) y))
            = ((y == partner x && c1l t) &&
                match bstep (ham last x) b with
                | some b' => bacc bstep bfin b' (bdFrom y t)
                | none => false)
        cases hb : bstep (ham last x) b with
        | none =>
            have e : stepW bstep (stepW bstep (some (none, last, b)) x) y = none := by
              simp [stepW, hb]
            rw [e, foldl_stepW_none]
            simp [finW]
        | some b' =>
            cases hy : (y == partner x) with
            | false =>
                have e : stepW bstep (stepW bstep (some (none, last, b)) x) y = none := by
                  simp [stepW, hb, hy]
                rw [e, foldl_stepW_none]
                simp [finW]
            | true =>
                have e : stepW bstep (stepW bstep (some (none, last, b)) x) y
                    = some (none, y, b') := by
                  simp [stepW, hb, hy]
                rw [e, ih b']
                simp

/- ------------------ §9 the fold computes the predicates of §1 ------------------ -/

theorem all_range_succ (p : Nat → Bool) (n : Nat) :
    (List.range (n+1)).all p = (p 0 && (List.range n).all fun i => p (i+1)) := by
  rw [List.range_succ_eq_map, List.all_cons, List.all_map] <;> rfl

theorem map_range_succ (f : Nat → Nat) (n : Nat) :
    (List.range (n+1)).map f = f 0 :: (List.range n).map fun i => f (i+1) := by
  rw [List.range_succ_eq_map, List.map_cons, List.map_map] <;> rfl

theorem c1ok_cons2 (n a b : Nat) (t : List Nat) :
    c1ok (n+1) (a :: b :: t) = (b == partner a && c1ok n t) := by
  unfold c1ok
  rw [all_range_succ] <;> rfl

theorem boundaries_cons2 (n a b c : Nat) (t : List Nat) :
    boundaries (n+1) (a :: b :: c :: t) = ham b c :: boundaries n (c :: t) := by
  unfold boundaries
  rw [map_range_succ] <;> rfl

/-- C1 by positions (§1) is C1 by pairs, on a sequence of n+1 slots. -/
theorem c1ok_eq_c1l : ∀ (n : Nat) (l : List Nat), l.length = 2*n+2 → c1ok n l = c1l l
  | 0, l, h => by
      match l, h with
      | [], h => simp at h
      | [_], h => simp at h
      | [a, b], _ => rfl
      | _ :: _ :: _ :: _, h => simp at h <;> omega
  | n+1, l, h => by
      match l, h with
      | [], h => simp at h <;> omega
      | [_], h => simp at h <;> omega
      | a :: b :: t, h =>
        have ht : t.length = 2*n+2 := by simp at h; omega
        rw [c1ok_cons2, c1ok_eq_c1l n t ht] <;> rfl

/-- the between-pair distances by positions (§1) are the distances by pairs. -/
theorem boundaries_eq_bdFrom : ∀ (n a b : Nat) (w : List Nat), w.length = 2*n →
    boundaries n (a :: b :: w) = bdFrom b w
  | 0, a, b, w, h => by
      have hw : w = [] := List.eq_nil_of_length_eq_zero h
      subst hw
      rfl
  | n+1, a, b, w, h => by
      match w, h with
      | [], h => simp at h <;> omega
      | [_], h => simp at h <;> omega
      | c :: d :: t, h =>
        have ht : t.length = 2*n := by simp at h; omega
        rw [boundaries_cons2, boundaries_eq_bdFrom n c d t ht] <;> rfl

theorem c4ok_shape (l : List Nat) (h : c4ok l = true) : ∃ w, l = 63 :: 0 :: w := by
  cases l with
  | nil => simp [c4ok] at h
  | cons a l =>
    cases l with
    | nil => simp [c4ok] at h
    | cons b r =>
      simp [c4ok] at h
      obtain ⟨ha, hb⟩ := h
      exact ⟨r, by rw [ha, hb]⟩

theorem c1ok_open (n : Nat) (w : List Nat) (h : w.length = 2*n) :
    c1ok n (63 :: 0 :: w) = c1l w := by
  have hl : (63 :: 0 :: w).length = 2*n+2 := by simp [h]
  rw [c1ok_eq_c1l n _ hl]
  show (0 == partner 63 && c1l w) = c1l w
  have hp : (0 == partner 63) = true := by decide
  rw [hp, Bool.true_and]

theorem c4ok_open (w : List Nat) : c4ok (63 :: 0 :: w) = true := rfl

theorem c2ok_open (n : Nat) (w : List Nat) (h : w.length = 2*n) :
    c2ok n (63 :: 0 :: w) = (bdFrom 0 w).all (· != 5) := by
  unfold c2ok
  rw [boundaries_eq_bdFrom n 63 0 w h]

theorem c5ok_open (n : Nat) (b0 w : List Nat) (h : w.length = 2*n) :
    c5ok n b0 (63 :: 0 :: w) = (classCounts (bdFrom 0 w) == b0) := by
  unfold c5ok
  rw [boundaries_eq_bdFrom n 63 0 w h]

theorem nodup_map_open : ∀ (L : List (List Nat)), L.Nodup → (L.map fun w => 63 :: 0 :: w).Nodup
  | [], _ => by simp
  | a :: L, h => by
      rw [List.nodup_cons] at h
      rw [List.map_cons, List.nodup_cons]
      refine ⟨fun hm => ?_, nodup_map_open L h.2⟩
      obtain ⟨w, hw, he⟩ := List.mem_map.mp hm
      have hwa : w = a := by simpa using he
      exact h.1 (hwa ▸ hw)

/-- the sequences a boundary machine accepts: the opening pair, then an ordering of `xs`
    that the fold accepts (the filtered list of §2, for the fold). -/
def walkSeqs {β : Type} (bstep : Nat → β → Option β) (bfin : β → Bool) (b : β)
    (xs : List Nat) : List (List Nat) :=
  ((sel (fun p => aliveW (p.foldl (stepW bstep) (some (none, 0, b)))) xs.length [] xs).filter
      fun p => finW bfin (p.foldl (stepW bstep) (some (none, 0, b)))).map fun w => 63 :: 0 :: w

/-- their number, computed without building them. -/
def cntW {β : Type} (bstep : Nat → β → Option β) (bfin : β → Bool)
    (norm : WSt β → (WSt β → Nat) → Nat) (b : β) (xs : List Nat) : Nat :=
  cntH (stepW bstep) (finW bfin) aliveW norm hintW xs.length (some (none, 0, b)) xs

/-- **from a count to a cardinality.** Let `P` be a test on full sequences that implies C4
    and that, on the opening pair followed by n pairs, says "C1, and the boundary machine
    accepts the between-pair distances". If the counter returns N on the rung's hexagrams,
    there are exactly N orderings of the sequence's hexagrams that satisfy `P`. -/
theorem card_of_cntW {β : Type} (bstep : Nat → β → Option β) (bfin : β → Bool)
    (norm : WSt β → (WSt β → Nat) → Nat) (hnorm : ∀ s f, norm s f = f s) (b : β)
    (n : Nat) (pl : List Nat) (P : List Nat → Bool)
    (hP : ∀ w, w.length = 2*n → P (63 :: 0 :: w) = (c1l w && bacc bstep bfin b (bdFrom 0 w)))
    (hP4 : ∀ l, P l = true → c4ok l = true)
    (hlen : (rungHex pl).length = 2*n) (hnd : (rungHex pl).Nodup)
    (N : Nat) (hc : cntW bstep bfin norm b (rungHex pl) = N) :
    ∃ L : List (List Nat), L.Nodup ∧
      (∀ l, l ∈ L ↔ (l.Perm (seqHex pl) ∧ P l = true)) ∧ L.length = N := by
  refine ⟨walkSeqs bstep bfin b (rungHex pl), ?_, ?_, ?_⟩
  · exact nodup_map_open _
      (List.Pairwise.sublist List.filter_sublist (sel_nodup _ _ [] (rungHex pl) hnd))
  · intro l
    unfold walkSeqs
    rw [List.mem_map]
    constructor
    · rintro ⟨w, hw, rfl⟩
      obtain ⟨hp, hf⟩ := (mem_sel_fold (stepW bstep) (finW bfin) aliveW (stepW_alive bstep)
        (finW_alive bfin) (some (none, 0, b)) (rungHex pl) w).mp hw
      have hwl : w.length = 2*n := hp.length_eq.trans hlen
      refine ⟨(hp.cons 0).cons 63, ?_⟩
      rw [hP w hwl, ← finW_foldl bstep bfin n w 0 b hwl]
      exact hf
    · rintro ⟨hp, hPl⟩
      obtain ⟨w, rfl⟩ := c4ok_shape l (hP4 l hPl)
      have hp0 : (63 :: 0 :: w).Perm (63 :: 0 :: rungHex pl) := hp
      have hp' : w.Perm (rungHex pl) := List.Perm.cons_inv (List.Perm.cons_inv hp0)
      have hwl : w.length = 2*n := hp'.length_eq.trans hlen
      refine ⟨w, ?_, rfl⟩
      refine (mem_sel_fold (stepW bstep) (finW bfin) aliveW (stepW_alive bstep)
        (finW_alive bfin) (some (none, 0, b)) (rungHex pl) w).mpr ⟨hp', ?_⟩
      rw [finW_foldl bstep bfin n w 0 b hwl, ← hP w hwl]
      exact hPl
  · have h1 := cntH_eq (stepW bstep) (finW bfin) aliveW norm hintW hnorm (hintW_sound bstep)
      (rungHex pl).length (some (none, 0, b)) (rungHex pl) hnd
    have h2 := cntZ_eq (stepW bstep) (finW bfin) aliveW norm hnorm (some (none, 0, b))
      (rungHex pl).length [] (rungHex pl) hnd
    unfold walkSeqs
    rw [List.length_map, ← hc]
    exact (h1.trans h2).symm

/- ---- writing a state in a fixed form ---- -/

/-- the identity on Nat, written so that the kernel evaluates n before passing it on. -/
def force {α : Type} (n : Nat) (f : Nat → α) : α :=
  match n with
  | 0 => f 0
  | k+1 => f (k+1)

theorem force_eq {α : Type} (n : Nat) (f : Nat → α) : force n f = f n := by
  cases n <;> rfl

def normW {β : Type} (normB : β → (β → Nat) → Nat) (s : WSt β) (f : WSt β → Nat) : Nat :=
  match s with
  | none => f none
  | some (none, l, b) => force l fun l' => normB b fun b' => f (some (none, l', b'))
  | some (some p, l, b) =>
      force p fun p' => force l fun l' => normB b fun b' => f (some (some p', l', b'))

theorem normW_eq {β : Type} (normB : β → (β → Nat) → Nat) (h : ∀ b f, normB b f = f b)
    (s : WSt β) (f : WSt β → Nat) : normW normB s f = f s := by
  match s with
  | none => rfl
  | some (none, l, b) => simp [normW, force_eq, h]
  | some (some p, l, b) => simp [normW, force_eq, h]

/- ---- the boundary machines ---- -/

/-- no boundary constraint (counts C1 ∩ C4). -/
def bAny (_ : Nat) (b : Unit) : Option Unit := some b
/-- C2: a distance-5 boundary kills the walk (counts C1 ∩ C4 ∩ C2). -/
def bC2 (d : Nat) (b : Unit) : Option Unit := if d == 5 then none else some b
def bTrue (_ : Unit) : Bool := true
def normU (_ : Unit) (f : Unit → Nat) : Nat := f ()
theorem normU_eq (b : Unit) (f : Unit → Nat) : normU b f = f b := by
  cases b; rfl

theorem bacc_any : ∀ t : List Nat, bacc bAny bTrue () t = true
  | [] => rfl
  | _ :: t => bacc_any t

theorem bacc_c2 : ∀ t : List Nat, bacc bC2 bTrue () t = t.all (· != 5)
  | [] => rfl
  | d :: t => by
      have ih := bacc_c2 t
      by_cases h : d = 5
      · subst h; simp [bacc, bC2]
      · simp [bacc, bC2, h, ih]

/-- the complement of C2: remembers whether a distance-5 boundary was seen (counts the
    orderings that C2 removes from C1 ∩ C4). -/
def bSeen5 (d : Nat) (f : Bool) : Option Bool := some (f || d == 5)
def normBool (b : Bool) (f : Bool → Nat) : Nat :=
  match b with
  | true => f true
  | false => f false
theorem normBool_eq (b : Bool) (f : Bool → Nat) : normBool b f = f b := by
  cases b <;> rfl

theorem bacc_seen5 : ∀ (t : List Nat) (f : Bool),
    bacc bSeen5 id f t = (f || !t.all (· != 5))
  | [], f => by simp [bacc]
  | d :: t, f => by
      show bacc bSeen5 id (f || d == 5) t = (f || !(d != 5 && t.all (· != 5)))
      rw [bacc_seen5 t (f || d == 5)]
      have hb : (d != 5) = !(d == 5) := rfl
      rw [hb]
      cases (d == 5) <;> cases f <;> cases (t.all (· != 5)) <;> rfl

/-- C2 and C5: a distance-5 boundary kills the walk, and a boundary of class 1, 2, 3, 4 or
    6 takes one from that class's remaining budget, killing the walk if none is left. -/
abbrev B5 := Nat × Nat × Nat × Nat × Nat

def bC5 (d : Nat) (b : B5) : Option B5 :=
  match b with
  | (b1, b2, b3, b4, b6) =>
    if d == 5 then none
    else if d == 1 then (if b1 == 0 then none else some (b1 - 1, b2, b3, b4, b6))
    else if d == 2 then (if b2 == 0 then none else some (b1, b2 - 1, b3, b4, b6))
    else if d == 3 then (if b3 == 0 then none else some (b1, b2, b3 - 1, b4, b6))
    else if d == 4 then (if b4 == 0 then none else some (b1, b2, b3, b4 - 1, b6))
    else if d == 6 then (if b6 == 0 then none else some (b1, b2, b3, b4, b6 - 1))
    else some (b1, b2, b3, b4, b6)

/-- the budget is spent exactly. -/
def bZero (b : B5) : Bool :=
  match b with
  | (b1, b2, b3, b4, b6) => b1 == 0 && b2 == 0 && b3 == 0 && b4 == 0 && b6 == 0

def norm5 (b : B5) (f : B5 → Nat) : Nat :=
  match b with
  | (b1, b2, b3, b4, b6) =>
    force b1 fun a1 => force b2 fun a2 => force b3 fun a3 => force b4 fun a4 =>
      force b6 fun a6 => f (a1, a2, a3, a4, a6)

theorem norm5_eq (b : B5) (f : B5 → Nat) : norm5 b f = f b := by
  obtain ⟨b1, b2, b3, b4, b6⟩ := b
  simp [norm5, force_eq]

/-- one boundary: "not 5, and the class counts of d :: t are the budget" is "the budget
    step succeeds, and the class counts of t are what is left". -/
theorem c5_step (d : Nat) (t : List Nat) (b1 b2 b3 b4 b6 : Nat) :
    ((d != 5) && (classCounts (d :: t) == [b1, b2, b3, b4, b6])) =
      (match bC5 d (b1, b2, b3, b4, b6) with
       | some (c1, c2, c3, c4, c6) => classCounts t == [c1, c2, c3, c4, c6]
       | none => false) := by
  rw [Bool.eq_iff_iff]
  by_cases h5 : d = 5
  · subst h5; simp [bC5]
  by_cases h1 : d = 1
  · subst h1
    by_cases hb : b1 = 0
    · subst hb; simp [bC5, classCounts, List.filter_cons]
    · simp [bC5, classCounts, List.filter_cons, hb] <;> omega
  by_cases h2 : d = 2
  · subst h2
    by_cases hb : b2 = 0
    · subst hb; simp [bC5, classCounts, List.filter_cons]
    · simp [bC5, classCounts, List.filter_cons, hb] <;> omega
  by_cases h3 : d = 3
  · subst h3
    by_cases hb : b3 = 0
    · subst hb; simp [bC5, classCounts, List.filter_cons]
    · simp [bC5, classCounts, List.filter_cons, hb] <;> omega
  by_cases h4 : d = 4
  · subst h4
    by_cases hb : b4 = 0
    · subst hb; simp [bC5, classCounts, List.filter_cons]
    · simp [bC5, classCounts, List.filter_cons, hb] <;> omega
  by_cases h6 : d = 6
  · subst h6
    by_cases hb : b6 = 0
    · subst hb; simp [bC5, classCounts, List.filter_cons]
    · simp [bC5, classCounts, List.filter_cons, hb] <;> omega
  · simp [bC5, classCounts, List.filter_cons, h5, h1, h2, h3, h4, h6]

/-- **the budget machine is C2 and C5.** -/
theorem bacc_c5 : ∀ (t : List Nat) (b1 b2 b3 b4 b6 : Nat),
    bacc bC5 bZero (b1, b2, b3, b4, b6) t
      = (t.all (· != 5) && classCounts t == [b1, b2, b3, b4, b6])
  | [], b1, b2, b3, b4, b6 => by
      rw [Bool.eq_iff_iff]
      simp [bacc, bZero, classCounts] <;> omega
  | d :: t, b1, b2, b3, b4, b6 => by
      have hs := c5_step d t b1 b2 b3 b4 b6
      have e : ((d :: t).all (· != 5) && classCounts (d :: t) == [b1, b2, b3, b4, b6]) =
          (t.all (· != 5) && ((d != 5) && classCounts (d :: t) == [b1, b2, b3, b4, b6])) := by
        show ((d != 5 && t.all (· != 5)) && classCounts (d :: t) == [b1, b2, b3, b4, b6]) = _
        generalize (d != 5) = x
        generalize (t.all (· != 5)) = y
        generalize (classCounts (d :: t) == [b1, b2, b3, b4, b6]) = z
        cases x <;> cases y <;> cases z <;> rfl
      rw [e, hs, bacc]
      cases bC5 d (b1, b2, b3, b4, b6) with
      | none => simp
      | some c =>
          obtain ⟨c1, c2, c3, c4, c6⟩ := c
          first
            | exact bacc_c5 t c1 c2 c3 c4 c6
            | simpa using bacc_c5 t c1 c2 c3 c4 c6

/- ---- the tests on full sequences, as machines ---- -/

/-- validity (§1), on the opening pair followed by n pairs, is "C1 and the budget machine
    accepts". -/
theorem validSeq_open (n : Nat) (b1 b2 b3 b4 b6 : Nat) (w : List Nat) (h : w.length = 2*n) :
    validSeq n [b1, b2, b3, b4, b6] (63 :: 0 :: w)
      = (c1l w && bacc bC5 bZero (b1, b2, b3, b4, b6) (bdFrom 0 w)) := by
  unfold validSeq
  rw [c1ok_open n w h, c4ok_open, c2ok_open n w h, c5ok_open n _ w h, bacc_c5, Bool.and_true,
    Bool.and_assoc]

/-- C1 ∩ C4. -/
def c14 (n : Nat) (l : List Nat) : Bool := c1ok n l && c4ok l
/-- C1 ∩ C4 ∩ C2. -/
def c142 (n : Nat) (l : List Nat) : Bool := c1ok n l && c4ok l && c2ok n l
/-- C1 ∩ C4 without C2: the orderings C2 removes. -/
def c14not2 (n : Nat) (l : List Nat) : Bool := c1ok n l && c4ok l && !c2ok n l

theorem c14_open (n : Nat) (w : List Nat) (h : w.length = 2*n) :
    c14 n (63 :: 0 :: w) = (c1l w && bacc bAny bTrue () (bdFrom 0 w)) := by
  unfold c14
  rw [c1ok_open n w h, c4ok_open, bacc_any]

theorem c142_open (n : Nat) (w : List Nat) (h : w.length = 2*n) :
    c142 n (63 :: 0 :: w) = (c1l w && bacc bC2 bTrue () (bdFrom 0 w)) := by
  unfold c142
  rw [c1ok_open n w h, c4ok_open, c2ok_open n w h, bacc_c2, Bool.and_true]

theorem c14not2_open (n : Nat) (w : List Nat) (h : w.length = 2*n) :
    c14not2 n (63 :: 0 :: w) = (c1l w && bacc bSeen5 id false (bdFrom 0 w)) := by
  unfold c14not2
  rw [c1ok_open n w h, c4ok_open, c2ok_open n w h, bacc_seen5, Bool.and_true, Bool.false_or]

theorem and2_right (a c : Bool) (h : (a && c) = true) : c = true := by
  cases a <;> cases c <;> first | rfl | exact absurd h (by decide)

theorem and3_mid (a b c : Bool) (h : (a && b && c) = true) : b = true := by
  cases a <;> cases b <;> cases c <;> first | rfl | exact absurd h (by decide)

/-- the four counters. -/
def cntValid (b : B5) (xs : List Nat) : Nat := cntW bC5 bZero (normW norm5) b xs
def cntC14 (xs : List Nat) : Nat := cntW bAny bTrue (normW normU) () xs
def cntC142 (xs : List Nat) : Nat := cntW bC2 bTrue (normW normU) () xs
def cntC14not2 (xs : List Nat) : Nat := cntW bSeen5 id (normW normBool) false xs

/-- **the valid sequences of a rung, from the counter.** -/
theorem valid_card (n : Nat) (pl : List Nat) (b1 b2 b3 b4 b6 N : Nat)
    (hlen : (rungHex pl).length = 2*n) (hnd : (rungHex pl).Nodup)
    (hc : cntValid (b1, b2, b3, b4, b6) (rungHex pl) = N) :
    ∃ L : List (List Nat), L.Nodup ∧
      (∀ l, l ∈ L ↔ (l.Perm (seqHex pl) ∧ validSeq n [b1, b2, b3, b4, b6] l = true)) ∧
      L.length = N :=
  card_of_cntW bC5 bZero (normW norm5) (normW_eq norm5 norm5_eq) (b1, b2, b3, b4, b6) n pl
    (validSeq n [b1, b2, b3, b4, b6]) (validSeq_open n b1 b2 b3 b4 b6)
    (fun l h => (validSeq_c1_c4 n _ l h).2) hlen hnd N hc

theorem c14_card (n : Nat) (pl : List Nat) (N : Nat)
    (hlen : (rungHex pl).length = 2*n) (hnd : (rungHex pl).Nodup)
    (hc : cntC14 (rungHex pl) = N) :
    ∃ L : List (List Nat), L.Nodup ∧
      (∀ l, l ∈ L ↔ (l.Perm (seqHex pl) ∧ c14 n l = true)) ∧ L.length = N :=
  card_of_cntW bAny bTrue (normW normU) (normW_eq normU normU_eq) () n pl (c14 n)
    (c14_open n) (fun l h => and2_right (c1ok n l) (c4ok l) h) hlen hnd N hc

theorem c142_card (n : Nat) (pl : List Nat) (N : Nat)
    (hlen : (rungHex pl).length = 2*n) (hnd : (rungHex pl).Nodup)
    (hc : cntC142 (rungHex pl) = N) :
    ∃ L : List (List Nat), L.Nodup ∧
      (∀ l, l ∈ L ↔ (l.Perm (seqHex pl) ∧ c142 n l = true)) ∧ L.length = N :=
  card_of_cntW bC2 bTrue (normW normU) (normW_eq normU normU_eq) () n pl (c142 n)
    (c142_open n) (fun l h => and3_mid (c1ok n l) (c4ok l) (c2ok n l) h) hlen hnd N hc

theorem c14not2_card (n : Nat) (pl : List Nat) (N : Nat)
    (hlen : (rungHex pl).length = 2*n) (hnd : (rungHex pl).Nodup)
    (hc : cntC14not2 (rungHex pl) = N) :
    ∃ L : List (List Nat), L.Nodup ∧
      (∀ l, l ∈ L ↔ (l.Perm (seqHex pl) ∧ c14not2 n l = true)) ∧ L.length = N :=
  card_of_cntW bSeen5 id (normW normBool) (normW_eq normBool normBool_eq) false n pl (c14not2 n)
    (c14not2_open n) (fun l h => and3_mid (c1ok n l) (c4ok l) (!c2ok n l) h) hlen hnd N hc

/- ------------------ §10 n = 6 and n = 7; C2 at work ------------------ -/

theorem rung6_hex : rungHex pl6 = [2, 16, 4, 8, 32, 1, 55, 59, 61, 47, 31, 62] := by
  rw [pl6_eq]; decide +kernel
theorem rung7_hex : rungHex pl7 = [2, 16, 4, 8, 32, 1, 7, 56, 25, 38, 52, 11, 21, 42] := by
  rw [pl7_eq]; decide +kernel

/-- the counter at n = 6 and n = 7 (the kernel's part of `rung6_card`, `rung7_card`). -/
theorem rung6_cnt : cntValid (1, 4, 0, 1, 0) (rungHex pl6) = 1920 := by
  rw [rung6_hex]; decide +kernel
theorem rung7_cnt : cntValid (1, 5, 0, 1, 0) (rungHex pl7) = 38016 := by
  rw [rung7_hex]; decide +kernel

/-- **n = 6, count 1,920.** There is a duplicate-free list of length 1,920 whose members
    are exactly the orderings of the fourteen hexagrams 63, 0 and those of pairs
    3, 7, 11, 4, 6, 21 that satisfy C1, C4, C2 and C5 with budget (1,4,0,1,0). -/
theorem rung6_card :
    ∃ L : List (List Nat), L.Nodup ∧
      (∀ l, l ∈ L ↔ (l.Perm (seqHex pl6) ∧ validSeq 6 b06 l = true)) ∧ L.length = 1920 :=
  valid_card 6 pl6 1 4 0 1 0 1920 (by rw [rung6_hex]; decide +kernel)
    (by rw [rung6_hex]; decide +kernel) rung6_cnt

/-- **n = 7, count 38,016.** The same for the sixteen hexagrams 63, 0 and those of pairs
    3, 7, 11, 5, 8, 26, 31, with budget (1,5,0,1,0). -/
theorem rung7_card :
    ∃ L : List (List Nat), L.Nodup ∧
      (∀ l, l ∈ L ↔ (l.Perm (seqHex pl7) ∧ validSeq 7 b07 l = true)) ∧ L.length = 38016 :=
  valid_card 7 pl7 1 5 0 1 0 38016 (by rw [rung7_hex]; decide +kernel)
    (by rw [rung7_hex]; decide +kernel) rung7_cnt

/-- the counter agrees with the list of §4 at n = 3 and n = 4 (two enumerations, one
    number each). -/
theorem rung3_cnt : cntValid (1, 2, 0, 0, 0) (rungHex pl3) = 48 := by
  rw [rung3_hex]; decide +kernel
theorem rung4_cnt : cntValid (0, 2, 1, 1, 0) (rungHex pl4) = 144 := by
  rw [rung4_hex]; decide +kernel

/- ---- C2 at work: n = 6 is the smallest rung where it removes anything ---- -/

/-- n = 3 and n = 4: no ordering satisfying C1 and C4 has a distance-5 boundary (the
    counter's form of `rung3_c1c4_count` and `rung4_c1c4c2_count`). -/
theorem rung3_c2_removes_none : cntC14not2 (rungHex pl3) = 0 := by
  rw [rung3_hex]; decide +kernel
theorem rung4_c2_removes_none : cntC14not2 (rungHex pl4) = 0 := by
  rw [rung4_hex]; decide +kernel

theorem rung6_c14_cnt : cntC14 (rungHex pl6) = 46080 := by rw [rung6_hex]; decide +kernel
theorem rung6_c142_cnt : cntC142 (rungHex pl6) = 23040 := by rw [rung6_hex]; decide +kernel
theorem rung6_c14not2_cnt : cntC14not2 (rungHex pl6) = 23040 := by
  rw [rung6_hex]; decide +kernel

/-- **n = 6 without C2 and C5: 46,080 = 6!·2⁶ orderings satisfy C1 and C4.** -/
theorem rung6_c14_card :
    ∃ L : List (List Nat), L.Nodup ∧
      (∀ l, l ∈ L ↔ (l.Perm (seqHex pl6) ∧ c14 6 l = true)) ∧ L.length = 46080 :=
  c14_card 6 pl6 46080 (by rw [rung6_hex]; decide +kernel)
    (by rw [rung6_hex]; decide +kernel) rung6_c14_cnt

/-- **n = 6 with C2: 23,040 of them remain.** No C5 is involved, so this count tests C2. -/
theorem rung6_c142_card :
    ∃ L : List (List Nat), L.Nodup ∧
      (∀ l, l ∈ L ↔ (l.Perm (seqHex pl6) ∧ c142 6 l = true)) ∧ L.length = 23040 :=
  c142_card 6 pl6 23040 (by rw [rung6_hex]; decide +kernel)
    (by rw [rung6_hex]; decide +kernel) rung6_c142_cnt

/-- **n = 6: the 23,040 orderings C2 removes**, counted directly. -/
theorem rung6_c14not2_card :
    ∃ L : List (List Nat), L.Nodup ∧
      (∀ l, l ∈ L ↔ (l.Perm (seqHex pl6) ∧ c14not2 6 l = true)) ∧ L.length = 23040 :=
  c14not2_card 6 pl6 23040 (by rw [rung6_hex]; decide +kernel) (by rw [rung6_hex]; decide +kernel)
    rung6_c14not2_cnt

/-- n = 6: seventeen budgets and their counts. The counts total 23,040, the number of
    orderings satisfying C1 ∩ C4 ∩ C2 (`rung6_c142_card`), and 1,920 occurs once, so at
    this rung the count does identify the budget among those listed. (That no other
    budget occurs follows because each ordering has one budget; that step is an argument,
    not a theorem of this file.) -/
def budgets6 : List B5 :=
  [(1,2,0,3,0), (1,3,0,2,0), (1,2,0,2,1), (1,1,0,4,0), (1,4,0,1,0), (1,1,0,3,1),
   (1,3,0,1,1), (1,0,0,4,1), (1,0,0,5,0), (1,2,0,1,2), (1,1,0,2,2), (1,0,0,3,2),
   (1,4,0,0,1), (1,3,0,0,2), (1,1,0,1,3), (1,0,0,2,3), (1,2,0,0,3)]

def counts6 : List Nat :=
  [5328, 3264, 3216, 2208, 1920, 1824, 1152, 912, 912, 624, 480, 432, 384, 192, 96, 48, 48]

theorem rung6_budget_table :
    (budgets6.map fun b => cntValid b (rungHex pl6)) = counts6 := by
  rw [rung6_hex]; decide +kernel

theorem rung6_budget_table_total :
    counts6.sum = 23040 ∧ (counts6.filter (· == 1920)).length = 1 := by decide

/-- the boundary distances after the first avoid 5 when no two of the hexagrams are at
    distance 5. -/
theorem bdFrom_no5 : ∀ (t : List Nat) (d : Nat),
    (∀ x, x ∈ t → ham d x ≠ 5) → (∀ x y, x ∈ t → y ∈ t → ham x y ≠ 5) →
      (bdFrom d t).all (· != 5) = true
  | [], _, _, _ => rfl
  | [_], _, _, _ => rfl
  | c :: e :: t, d, h1, h2 => by
      have ih := bdFrom_no5 t e
        (fun x hx => h2 e x (by simp) (by simp [hx]))
        (fun x y hx hy => h2 x y (by simp [hx]) (by simp [hy]))
      show (ham d c != 5 && (bdFrom e t).all (· != 5)) = true
      rw [ih, Bool.and_true]
      simpa using h1 c (by simp)

/-- no two hexagrams of the n = 6 rung are at distance 5. -/
theorem rung6_no_dist5_inside :
    ((rungHex pl6).all fun x => (rungHex pl6).all fun y => ham x y != 5) = true := by
  rw [rung6_hex]; decide +kernel

/-- **which orderings C2 removes at n = 6.** An ordering of the rung's hexagrams that
    satisfies C1 and C4 satisfies C2 exactly when its first rung hexagram is not at
    distance 5 from Kun (the exit of the opening pair). So the removed orderings are those
    that enter one of the six five-line hexagrams 55, 59, 61, 47, 31, 62 first, and no
    other boundary of this rung can have distance 5. -/
theorem rung6_c2_iff_opening (l : List Nat) (hp : l.Perm (seqHex pl6))
    (h14 : c14 6 l = true) : c2ok 6 l = (ham 0 (l.getD 2 99) != 5) := by
  obtain ⟨w, rfl⟩ := c4ok_shape l (and2_right (c1ok 6 l) (c4ok l) h14)
  have hp0 : (63 :: 0 :: w).Perm (63 :: 0 :: rungHex pl6) := hp
  have hp' : w.Perm (rungHex pl6) := List.Perm.cons_inv (List.Perm.cons_inv hp0)
  have hlen : (rungHex pl6).length = 2*6 := by rw [rung6_hex]; decide +kernel
  have hwl : w.length = 2*6 := hp'.length_eq.trans hlen
  have hall := rung6_no_dist5_inside
  have hin : ∀ x y, x ∈ w → y ∈ w → ham x y ≠ 5 := by
    intro x y hx hy
    have hx' := hp'.mem_iff.mp hx
    have hy' := hp'.mem_iff.mp hy
    have := List.all_eq_true.mp (List.all_eq_true.mp hall x hx') y hy'
    simpa using this
  rw [c2ok_open 6 w hwl]
  match w, hwl, hin with
  | [], h, _ => simp at h
  | [_], h, _ => simp at h
  | c :: e :: t, _, hin =>
    have ht := bdFrom_no5 t e
      (fun x hx => hin e x (by simp) (by simp [hx]))
      (fun x y hx hy => hin x y (by simp [hx]) (by simp [hy]))
    show (ham 0 c != 5 && (bdFrom e t).all (· != 5)) = (ham 0 c != 5)
    rw [ht, Bool.and_true]

/-- the six hexagrams of orbit 3.1 are the rung's hexagrams at distance 5 from Kun. -/
theorem rung6_dist5_from_kun :
    (rungHex pl6).filter (fun x => ham 0 x == 5) = [55, 59, 61, 47, 31, 62] := by
  rw [rung6_hex]; decide +kernel

/- ---- C2 between two hexagrams of an instance ----

   At the n = 6 rung C2 acts at the opening boundary only. To exercise C2 between two
   placed pairs, the same three counts are taken on `plInner` (orbits 3.0 and 3.2: six
   pairs, closed under the group, part of rung 9, not itself a rung of `f1c5_unions[]`).
   None of its hexagrams is at distance 5 from Kun, and some two of them are at distance 5
   from each other, so every ordering C2 removes here has its distance-5 boundary between
   two placed pairs. -/

theorem inner_hex : rungHex plInner = [2, 16, 4, 8, 32, 1, 33, 30, 18, 45, 51, 12] := by
  rw [plInner_eq]; decide +kernel

theorem inner_c14_cnt : cntC14 (rungHex plInner) = 46080 := by rw [inner_hex]; decide +kernel
theorem inner_c142_cnt : cntC142 (rungHex plInner) = 27264 := by rw [inner_hex]; decide +kernel
theorem inner_c14not2_cnt : cntC14not2 (rungHex plInner) = 18816 := by
  rw [inner_hex]; decide +kernel

/-- **orbits 3.0 ∪ 3.2: 46,080 orderings satisfy C1 and C4,** -/
theorem inner_c14_card :
    ∃ L : List (List Nat), L.Nodup ∧
      (∀ l, l ∈ L ↔ (l.Perm (seqHex plInner) ∧ c14 6 l = true)) ∧ L.length = 46080 :=
  c14_card 6 plInner 46080 (by rw [inner_hex]; decide +kernel)
    (by rw [inner_hex]; decide +kernel) inner_c14_cnt

/-- **27,264 of them satisfy C2,** -/
theorem inner_c142_card :
    ∃ L : List (List Nat), L.Nodup ∧
      (∀ l, l ∈ L ↔ (l.Perm (seqHex plInner) ∧ c142 6 l = true)) ∧ L.length = 27264 :=
  c142_card 6 plInner 27264 (by rw [inner_hex]; decide +kernel)
    (by rw [inner_hex]; decide +kernel) inner_c142_cnt

/-- **and C2 removes 18,816.** -/
theorem inner_c14not2_card :
    ∃ L : List (List Nat), L.Nodup ∧
      (∀ l, l ∈ L ↔ (l.Perm (seqHex plInner) ∧ c14not2 6 l = true)) ∧ L.length = 18816 :=
  c14not2_card 6 plInner 18816 (by rw [inner_hex]; decide +kernel)
    (by rw [inner_hex]; decide +kernel) inner_c14not2_cnt

/-- no hexagram of this instance is at distance 5 from Kun, so no ordering has a distance-5
    opening boundary... -/
theorem inner_opening_never_5 :
    ((rungHex plInner).all fun x => ham 0 x != 5) = true := by
  rw [inner_hex]; decide +kernel

/-- **the same fact about every ordering:** an ordering of this instance's hexagrams that
    satisfies C1 and C4 never has distance 5 at the opening boundary. So each of the
    18,816 orderings C2 removes (`inner_c14not2_card`) has its distance-5 boundary
    between two placed pairs. (Theorem from the blind second read, 2026-11-23.) -/
theorem inner_opening_boundary_not_5 (l : List Nat) (hp : l.Perm (seqHex plInner))
    (h14 : c14 6 l = true) : (ham 0 (l.getD 2 99) != 5) = true := by
  obtain ⟨w, rfl⟩ := c4ok_shape l (and2_right (c1ok 6 l) (c4ok l) h14)
  have hp0 : (63 :: 0 :: w).Perm (63 :: 0 :: rungHex plInner) := hp
  have hp' : w.Perm (rungHex plInner) := List.Perm.cons_inv (List.Perm.cons_inv hp0)
  have hlen : (rungHex plInner).length = 12 := by rw [inner_hex]; decide
  match w, hp', hp'.length_eq.trans hlen with
  | [], _, h => simp at h
  | c :: t, hp', _ =>
    have hc : c ∈ rungHex plInner := hp'.mem_iff.mp (by simp)
    have := List.all_eq_true.mp inner_opening_never_5 c hc
    simpa using this

/-- ...and some two of its hexagrams are at distance 5 from each other. -/
theorem inner_has_dist5 :
    ((rungHex plInner).any fun x => (rungHex plInner).any fun y => ham x y == 5) = true := by
  rw [inner_hex]; decide +kernel

/-- **n = 9, count 26,112** (pairs 3, 7, 11, 4, 6, 21, 13, 14, 30; budget (2,5,0,2,0)). -/
theorem rung9_hex :
    rungHex pl9 = [2, 16, 4, 8, 32, 1, 55, 59, 61, 47, 31, 62, 33, 30, 18, 45, 51, 12] := by
  rw [pl9_eq]; decide +kernel
theorem rung9_cnt : cntValid (2, 5, 0, 2, 0) (rungHex pl9) = 26112 := by
  rw [rung9_hex]; decide +kernel
theorem rung9_card :
    ∃ L : List (List Nat), L.Nodup ∧
      (∀ l, l ∈ L ↔ (l.Perm (seqHex pl9) ∧ validSeq 9 b09 l = true)) ∧ L.length = 26112 :=
  valid_card 9 pl9 2 5 0 2 0 26112 (by rw [rung9_hex]; decide +kernel)
    (by rw [rung9_hex]; decide +kernel) rung9_cnt

/-- **n = 9 with C2 and without C5: exactly 63,366,144 orderings satisfy C1, C4 and C2.**
    Rung 9 is the first rung of `f1c5_unions[]` with two hexagrams at distance 5 from each
    other, so here C2 acts between placed pairs as well as at the opening boundary. The
    number is the one TR-11 §4a records for its validation union U1 (`3.0,3.1,3.2@0`). -/
theorem rung9_c142_cnt : cntC142 (rungHex pl9) = 63366144 := by
  rw [rung9_hex]; decide +kernel
theorem rung9_c142_card :
    ∃ L : List (List Nat), L.Nodup ∧
      (∀ l, l ∈ L ↔ (l.Perm (seqHex pl9) ∧ c142 9 l = true)) ∧ L.length = 63366144 :=
  c142_card 9 pl9 63366144 (by rw [rung9_hex]; decide +kernel)
    (by rw [rung9_hex]; decide +kernel) rung9_c142_cnt

/- ------------------ trust-base audit ------------------ -/

#print axioms g48_card
#print axioms g48_acts_on_pairs
#print axioms pairOrbits_eq
#print axioms pairOrbits_closed
#print axioms pairOrbits_partition
#print axioms pair0_fixed
#print axioms pl3_eq
#print axioms pl4_eq
#print axioms pl6_eq
#print axioms pl7_eq
#print axioms pl9_eq
#print axioms pl10_eq
#print axioms pl12_eq
#print axioms plInner_eq
#print axioms sel_sound
#print axioms sel_complete
#print axioms sel_prefix
#print axioms sel_nodup
#print axioms mem_sel_filter
#print axioms getD_take
#print axioms c1pre_take
#print axioms c4pre_take
#print axioms mem_cands_filter
#print axioms mem_candsC1_filter
#print axioms validSeq_c1_c4
#print axioms mem_rungSeqs
#print axioms rungSeqs_nodup
#print axioms rung3_hex
#print axioms rung4_hex
#print axioms rung3_len
#print axioms rung4_len
#print axioms b03_total
#print axioms b04_total
#print axioms b06_total
#print axioms b07_total
#print axioms b09_total
#print axioms rung3_count
#print axioms rung4_count
#print axioms rung3_nodup
#print axioms rung4_nodup
#print axioms rung3_card
#print axioms rung4_card
#print axioms rung3_c1c4_count
#print axioms rung3_count_without_c4
#print axioms rung4_c1c4_count
#print axioms rung4_c1c4c2_count
#print axioms rung4_other_budget_also_144
#print axioms rung4_budget_0013_count
#print axioms rung4_budget_0310_count
#print axioms rung3_count_unpruned
#print axioms rung3_unpruned_same_set
#print axioms deriveB0_rung3
#print axioms deriveB0_rung4
#print axioms deriveB0_rung6
#print axioms deriveB0_rung7
#print axioms deriveB0_rung9
#print axioms deriveB0_rung10
#print axioms deriveB0_rung12
#print axioms goZ_eq
#print axioms length_filter_flatMap
#print axioms cntZ_eq
#print axioms pickZ_eq
#print axioms forceL_eq
#print axioms sum_map_zero
#print axioms sum_map_single
#print axioms cntH_eq
#print axioms alive_foldl_back
#print axioms alive_take
#print axioms mem_sel_fold
#print axioms hintW_sound
#print axioms stepW_alive
#print axioms finW_alive
#print axioms foldl_stepW_none
#print axioms finW_foldl
#print axioms all_range_succ
#print axioms map_range_succ
#print axioms c1ok_cons2
#print axioms boundaries_cons2
#print axioms c1ok_eq_c1l
#print axioms boundaries_eq_bdFrom
#print axioms c4ok_shape
#print axioms c1ok_open
#print axioms c4ok_open
#print axioms c2ok_open
#print axioms c5ok_open
#print axioms nodup_map_open
#print axioms card_of_cntW
#print axioms force_eq
#print axioms normW_eq
#print axioms normU_eq
#print axioms bacc_any
#print axioms bacc_c2
#print axioms normBool_eq
#print axioms bacc_seen5
#print axioms norm5_eq
#print axioms c5_step
#print axioms bacc_c5
#print axioms validSeq_open
#print axioms c14_open
#print axioms c142_open
#print axioms c14not2_open
#print axioms and2_right
#print axioms and3_mid
#print axioms valid_card
#print axioms c14_card
#print axioms c142_card
#print axioms c14not2_card
#print axioms rung6_hex
#print axioms rung7_hex
#print axioms rung6_cnt
#print axioms rung7_cnt
#print axioms rung6_card
#print axioms rung7_card
#print axioms rung3_cnt
#print axioms rung4_cnt
#print axioms rung3_c2_removes_none
#print axioms rung4_c2_removes_none
#print axioms rung6_c14_cnt
#print axioms rung6_c142_cnt
#print axioms rung6_c14not2_cnt
#print axioms rung6_c14_card
#print axioms rung6_c142_card
#print axioms rung6_c14not2_card
#print axioms rung6_budget_table
#print axioms rung6_budget_table_total
#print axioms bdFrom_no5
#print axioms rung6_no_dist5_inside
#print axioms rung6_c2_iff_opening
#print axioms rung6_dist5_from_kun
#print axioms inner_hex
#print axioms inner_c14_cnt
#print axioms inner_c142_cnt
#print axioms inner_c14not2_cnt
#print axioms inner_c14_card
#print axioms inner_c142_card
#print axioms inner_c14not2_card
#print axioms inner_opening_never_5
#print axioms inner_opening_boundary_not_5
#print axioms inner_has_dist5
#print axioms rung9_hex
#print axioms rung9_cnt
#print axioms rung9_card
#print axioms rung9_c142_cnt
#print axioms rung9_c142_card

end RungAnchors
