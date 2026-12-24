# Where the King Wen sequence comes from — and what this project does *not* study

Written to be read by someone who has never opened an *I Ching*, while staying precise enough that a
specialist can check every claim. **Nothing here is a new finding** — it is the orientation a reader
needs before the technical reports make sense, and the single place this repository states where the
sequence comes from and which orderings it does not study.

*Added 2026-08-16. Previously this material was split across three places
([README](../README.md), [CRITIQUE](CRITIQUE.md), [CITATIONS](CITATIONS.md#shaughnessy2022)), each
carrying the same summary and each omitting the same two witnesses. Consolidated here so the record
lives in one place and cannot drift apart again; those three now link here.*

---

## 1. What the King Wen sequence is

The *Zhouyi* (*I Ching*) has 64 figures called **hexagrams**, each a stack of six lines that are
individually either solid or broken. Sixty-four is simply 2⁶ — every combination of six binary
choices.

Those 64 can be listed in any of 64! ≈ 1.27 × 10⁸⁹ orders. The one that has come down to us — the one
in essentially every printed edition and translation — is called the **King Wen sequence**. This
project studies the mathematical structure of *that particular order*: how tightly a handful of
structural rules constrain it, and how many other orders satisfy the same rules.

## 2. The honest answer about its age

**Traditionally** the ordering is attributed to **King Wen of Zhou, around 1000 BCE**.

**The earliest artifact securely attesting the received order is the Xiping Stone Classics
(熹平石經), carved 175–183 CE** — which survives in fragments, sufficient to establish the received
arrangement (Shaughnessy 2022, ch. 11). *(Corrected 2026-09-01: this previously described Xiping as
a physical object showing the received order in full. The monument as carved was whole; the object a
reader can inspect is not, and the cited source says fragments suffice to show the received
arrangement — it does not claim a whole object survives.)*

**That is a gap of roughly 1,200 years between the traditional attribution and the earliest secure
artifactual evidence.** A received-*like* witness narrows it earlier — Haihun Hou, mid-1st c. BCE
(§3) — to roughly 950 years, if its order proves identical to the received one, which we have not
verified. The traditional
ascription is not something archaeology has confirmed; the sequence's antiquity beyond the early Han
rests on inference. This is not a fringe view — it is the mainstream philological position, and it is
why this repository hedges whenever it refers to the sequence's age.

**None of this affects the mathematics.** We analyse the received order as an object. Whether it was
fixed in 1000 BCE or 200 CE changes the historical story, not the combinatorics.

## 3. The artifactual record

| witness | date | what it actually shows |
|---|---|---|
| **西仁村 pottery paddles** (長安, Shaanxi) | late Western Zhou at the latest — the excavator's typological date for surface finds; the numerals were incised before firing (曹瑋 2002) | Six numeral hexagrams on two paddles, surface-collected in 2001 from a kiln site since destroyed, which — read odd = yang / even = yin, with one numeral restored — give #7·8·9·10 and #63·64: two runs consecutive in the received order, three reversal pairs, none of them a complement-only pair (#63·64 is both a reversal and a complement pair; Codex final review, F03-003#9). 李学勤 (2003) *argues* they quote a sequence 大同于 the received one; Shaughnessy (2022, pp. 450–452) accepts the argument with a "perhaps"; whether the objects are a record or a divination spindle is an open question (Bréard & Cook 2020). An interpretation of six numeral hexagrams, not a text — see [CITATIONS](CITATIONS.md#lixueqin2003). It is the reason "securely" is in the sentence above. |
| **上博 Shanghai Museum Chu slips** | ~300 BCE | The **earliest known *Zhouyi* manuscript**. Only 34 of 64 hexagrams survive, on 58 bamboo strips that **arrived unbound and disordered** — looted and purchased on the Hong Kong antiquities market in 1994, so there is no excavation record and no find-state was ever observed; the ~300 BCE date is paleographic. The original hexagram order is **not recoverable**. Its modern editor arranged the slips by the received sequence and said so explicitly, precisely because the manuscript is incomplete. |
| **馬王堆 Mawangdui silk** | copied before 168 BCE | Complete, and a **genuinely different order**, generated exactly by a stated three-part rule: eight octets grouped by upper trigram in a fixed octet order, the lower trigrams cycling in a fixed order within each octet, with the octet's own trigram promoted to first (Shaughnessy 2022, Table 11.2 — see [CITATIONS](CITATIONS.md#shaughnessy2022); the rule is stated in prose in 1984 by 于豪亮 and 韩仲民, and by 张政烺 with the promotion step in his table, and their tables agree with the array by name — see [CITATIONS](CITATIONS.md#yu1984)). |
| **阜陽 Fuyang** | tomb dated 165 BCE | Fragmentary (752 fragments, not one complete strip); too fragmentary to attest any sequence (Shaughnessy 2022, ch. 1). ⚠ *(reworded 2026-12-22, CX-37L-E: this cell called the Fuyang Zhouyi a partial witness consistent with the received order; the cited book says it is too fragmentary to attest any sequence. [CORRECTIONS.md](CORRECTIONS.md) CX-37L-E quotes the old wording.)* |
| **海昏侯 Haihun Hou** | mid-1st c. BCE | Order **similar to** the received text, with hexagram numbering **identical** to the received numbering — including the 30/34 upper/lower split (Yang Jun 2017; Li Ling 2020). Exact order-identity is *not* something we have verified: our source says "similar to", and settling it requires Li Ling's 2020 transcription, which we do not hold. A hemerological text, not a *Zhouyi*. |
| **熹平石經 Xiping Stone Classics** | 175–183 CE | **Earliest secure artifactual witness of the received sequence** — surviving in fragments, which suffice to show the received arrangement. |

Sources: Shaughnessy, *The Origin and Early Development of the Zhou Changes* (Brill 2022), ch. 11,
for the dated witnesses; 馬承源 ed. / 濮茅左 释文考释, 《上海博物館藏戰國楚竹書（三）》 (上海古籍
2003) for the Chu manuscript; 曹瑋,〈陶拍上的數字卦研究〉,《文物》2002(11) and 李学勤 2003 for the paddles
([CITATIONS](CITATIONS.md#lixueqin2003)).

**A note on the earliest item, because it is the one most likely to be raised.** It would be easy to
present a ~300 BCE manuscript as the earliest attestation of the King Wen order. **It is not.** The
strips are disordered, half the hexagrams are missing, and the published arrangement is the modern
editor's, taken from the received text. It attests the *existence* of the *Zhouyi* at that date, not
its *ordering*.

## 4. Other orderings — real, interesting, and out of scope

These exist. We are not studying them, and the reasons differ:

| ordering | what it is | why out of scope |
|---|---|---|
| **馬王堆** | Han silk manuscript order | **Generated exactly by a stated rule** — upper-trigram octets in a fixed order, lower trigrams cycling with the octet's own trigram promoted (Shaughnessy 2022, Table 11.2; encoded in `solve.py` as `M1`∧`M3`∧`M4`, whose joint reconstruction of the order is checked there). Upper-trigram grouping *alone* does not pick it out — `M1` is satisfied by the Fu Xi order too, and leaves 8!⁹ ≈ 2.8 × 10⁴¹ orders. The full rule reconstructs the order exactly, so it poses **no combinatorial puzzle of the King Wen kind**; *why* that scheme was adopted is a historical question outside our scope. *(We do use it: as a historical control in a null test.)* |
| **京房 eight palaces** 八宮 | Han systematic arrangement | Also rule-generated, and a divinatory scheme rather than a text order. |
| **邵雍 / "Fu Xi" binary order** 先天 | Song-dynasty | Straight binary counting order. Nothing to explain. |
| **王家台《歸藏》** | Qin-era excavated divination text | **A different text**, with different hexagram names — not a *Zhouyi* ordering at all. |
| **上博 Chu slips** | ~300 BCE | **Order not recoverable** (§3). Nothing to analyse. |
| **序卦傳** | classical commentary | Commentarial rationales *about* the received order — it narrates the received sequence transition by transition, so it is not a competing order. |
| **雜卦傳** | classical commentary, but **not** merely commentary on the order | ⚠ **[RE-SCOPED 2026-09-03.** This row previously read, jointly with 序卦傳, *"not competing orders"*, and for the 雜卦傳 that is wrong: it presents the 64 in an arrangement that **differs from the received sequence**, and it is not generated by any stated rule — unlike the 馬王堆, 京房 and 邵雍 entries above, which are set aside because a rule generates them (Codex final review, F03-003#11). It is reported to largely respect the same pairing structure (C1), which would make it an **attested, non-algorithmic alternative 64-ordering** — i.e. a candidate **corpus control**, which is exactly what the standing single-sequence objection asks for. Identified by Codex, endorsed by Fable on review; the C1-respecting characterisation is theirs and is **not independently re-derived here**. 🔴 Using it as a control is NOT done and is not claimed: it requires fixing its order to a specific recension first, which is unstarted work.]** |

**The common thread:** an ordering produced by a simple, stated rule poses no combinatorial puzzle —
you can write the rule down and generate it. The King Wen sequence is interesting *because no such
rule is known for it*, despite two millennia of attempts. That is the question this project addresses.

**Out of scope is not a claim that they do not matter.** It is a statement about what we measured.

## 5. What we do and do not claim

**We claim:** the received King Wen order satisfies a specific set of structural constraints, and we
count how many of the 64! orders satisfy the same constraints. That count is a well-defined
mathematical fact about the constraint system — but being well-defined and being *in hand* are
different things, and for the full C1–C5 system we do not have it exactly. The published figure is a
statistical estimate: Knuth unbiased random-probe, 1.3287×10³⁸, 95% CI [1.3283, 1.3292]×10³⁸, whose
own report calls it "a statistical estimate, not a proven cardinality" and marks the C1–C5 rung
*uncalibrated*, its exact-value cell reading "none — no exact value exists"
([TR-4](../reports/TR4_SIZE_OF_THE_SPACE.md)). Exact values have been computed two rungs below, at
C1∩C2∩C4 and C1∩C2∩C4∩C5 ([TR-11](../reports/TR11_EXACT_COUNTING_BY_SYMMETRY_QUOTIENT.md)) — by this
project on its own mechanisms; TR-11 states that no independent party has yet audited or reproduced
any of it.

**We do not claim:** that King Wen wrote it, that it dates to 1000 BCE, that it is unique, that its
structure was intentional, or that our constraints are the ones its makers had in mind.

**On the pairing rule specifically** — that hexagrams run two-by-two, each paired with its own
reversal or, where a hexagram is reversal-symmetric, its complement — **this is classical and ancient,
not ours.** It is stated explicitly by 孔穎達 (574–648) and has an earlier lineage.

*What we can add is a measurement, not a claim of authorship.* That rule reproduces King Wen's
adjacent-pair structure **64/64**; every **complete** alternative pairing rule tested scores
12–16/64. Bare reversal is the one rule outside that range and is not a rival: it is the rule the
classical one *completes*, scoring 56/64 (`RULE_REV_ALONE`) and leaving exactly the eight
self-reverse hexagrams unpaired — 64 − 8. **The tradition also supplies the operations for a rival
group**, and it fares no better: complement with the within-hexagram exchange of upper and lower
trigram (虞翻's 旁通 and 兩象易) generates 20 orbits with the *same* size profile as ⟨complement,
reversal⟩ — 8 of size 2 and 12 of size 4, structurally indistinguishable — and **at the group
level** King Wen respects it only 24/64. ⚠ **[CORRECTED 2026-09-24 (Q-760) — this sentence attributed
the rival group to 焦循's 八卦相錯 (c. 1813). [CITATIONS.md](CITATIONS.md#jiaoxun) records that
八卦相錯 exchanges lower trigrams between two hexagrams and that Jiao distinguishes it from 兩象易; the
measured group uses the one-hexagram swap. No source cited here assembles complement and 兩象易 into
this group. The counts are unchanged. Adjudicated by Fable (Codex V3A-061#2).]** Exactly, not sampled: of the 3.845×10⁴⁶
involutions on the 64 with eight fixed points, **exactly 70** reproduce King Wen's pairing, and all 70
are 孔穎達's rule up to a **vacuous relabelling** on the hexagrams whose King Wen partner is their complement (the checker's `ELIGIBLE_FIXED_HEXAGRAMS=16`; reversal and complement coincide on only 8 of those 16, the other 8 being reversal-symmetric) ⚠ *(corrected 2026-09-25: this read "where the two operations coincide". Codex v3 review, V3A-031#3)*.
**So the classical rule is not *a* symmetry that happens to fit; it is *the* rule** — and the rival it
beats is built from operations the same tradition supplies, not ones we constructed. Reproduce with
`python3 verify.py --check-classical-groups`. It is also
applied to the Chu manuscript's symbols by 濮茅左 (2003), and to a 36-unit quotient by 近藤浩之
(2005). **We claim no priority for the pairing insight.**

**Nor for combining the two operations — Southern Song, by 1270 ([朱元昇](CITATIONS.md#zhuyuansheng));
the count and the operational phrasing are Yuan, c. 1300 (吳澄).**
[吳澄 (1249–1333)](CITATIONS.md#wucheng), in 《易纂言外翼》卷一〈卦對第二〉, gives the **complete
decomposition of all 64**: 「卦畫奇偶正對，二篇共**二十對**…正對不反易者四…正對兼反易者四…反易取正對
者十二」 — twelve groups of four and eight of two, twenty in all, with his three classes matching how the two
operations act: reversal fixes the 8 self-reverse hexagrams, the two operations agree on 8 more, and on
the twelve groups of four they act without fixing anything (Codex final review, F03-003#10). 「反易取正對」 *is* the composition, and
he defines the operation at the **line** level (卦畫奇偶), explicitly distinguishing it from the
**trigram**-level one (上下二體).

Others reached parts of it independently: [崔述 (1740–1816)](CITATIONS.md#cuishu) covers 6 of the 20
orbits on sixteen hexagrams — plausibly independently (different terminology; access to Wu Cheng's book,
lost after the Ming and recovered in 1781, is not excluded; Codex final review, F03-003#6); 焦循 (c. 1813) composes the operations (「反對旁通四卦交互」) for five ad-hoc
quadruples; 來知德 (c. 1600) tabulates both operations across all 64 but never composes them;
李尚信 (2002) names the relation 「互為錯綜卦」 for the eight trigrams. **We claim no priority for any of this.**

**Nor for the orbit structure on hexagrams.** **朱元昇 (d. c. 1273) has it in full by 1270**, in
《三易備遺》卷八 — twelve quadruples written under both operations at once, plus the two degenerate
classes of eight, covering all 64. [吳澄](CITATIONS.md#wucheng) has it again c. 1310s and adds the
**count** (「二十對」) and the operational phrasing, which 朱元昇 does not give.
*(The 朱元昇 attribution was found on 2026-08-16, hours after the 吳澄 one, by a search designed for
the question. It is the second time in a single day that this cession moved earlier.)* In modern work,
張清宇 (1994/1998) published the complement/reversal orbit tally, and Radisic (2026) names
⟨complement, reversal⟩ as the Klein four-group and verifies results about it in Lean 4. Both are
cited throughout this repository.

What this project contributes is narrower still, and should be read narrowly: **counting the
ORDERINGS of the 64 that respect the orbits**, subject to a stated constraint system. Wu Cheng, Cui
Shu, 焦循, 來知德 and Kong Yingda are the five classical authors this section cedes to, and their
coverage differs: Wu Cheng and 來知德 classify all 64; 崔述 covers sixteen hexagrams and 焦循 five
quadruples (twenty hexagrams); Kong Yingda states the pairing rule. **None of the five counts
arrangements.** See [TR5](../reports/TR5_SYMMETRY.md) for the scoped statement.

**Two qualifications, added 2026-08-16, both of which narrow that claim.**

**First, "classify versus count" flatters us.** It is accurate for the five classical authors named
above and for no one else. **李尚信 (1999, 2002) does not classify** — he argues that the received
sequence is *arranged* on 錯綜 principles, with the 錯綜 pairs he selects falling at regular
intervals, and that the spacing cannot be coincidence. He never counts orderings, so the counting claim survives him; but the
honest contrast is **"they argue the order is principled; we measure how constraining the principles
are,"** not "they classify and we count."

**Second, and more important: we had not finished looking.** The 2026-07-30 sweep *did* cover the
enumeration and counting channels — [HISTORY.md](HISTORY.md), §"The prior-art sweep closed", records
CNKI, reference-mining, a Japanese-author sweep, Western and OEIS returning "no missed enumeration,
ceiling, or formalization prior art" — and it closed on that finding **incorrectly**. Two papers whose
titles *appeared* to sit on the ordering-count question — 王俊龍 on 「the mathematical regularity of
the order of the hexagrams in the received version」 (2002) and 管小思 on what the journal's own
English title calls 「the structural mathematical model of the hexagrams' sequence」 (2004) — were
unread when it closed. On reading (2026-08; re-read from page images 2026-09-04), the second title's
序結構 is an *order-structure* — a dominance relation among eight behavioural states mapped to the
trigrams — and that paper does not mention the received sequence at all; the first is a curve-fit of
the received order's indices. Neither poses a counting question.

**⚠ Updated 2026-08-28 and 2026-08-29.** A search designed for the ordering-count question was run
on 2026-08-16, and both named papers have since been read, along with every other obtainable paper
by either author; **the adjudication of those reads is now published** —
[CITATIONS.md](CITATIONS.md#acquisition-2026-08) carries annotated entries for the full 2026-08
acquisition round (2026-08-29). The sentence above still means exactly what it says — a claim about
the five named classical authors — and must not be widened into "no one counts orderings": the
published entries record closed-form counts of simply-constrained ordering spaces in the modern
literature ([Huang Shisheng 1997](CITATIONS.md#huangshisheng1997), after 沈宜甲/董光璧;
[Chen Zhuangwei 2007](CITATIONS.md#chenzhuangwei2007)). The last item by a named author, 王俊龍 2007
in 劉大鈞 ed. 大易集釋, pp. 812–836, was read 2026-10-10 ([CITATIONS.md](CITATIONS.md#wangjunlong2002)); the remaining residues are flagged in that section's preamble.
(One of the two author names was misspelled here until 2026-08-28; see
[CORRECTIONS.md](CORRECTIONS.md).)

*A note on how this section was built, because it bears on how much to trust it.* Each cession above
was checked against the primary source, not against a summary — with one exception, stated here
rather than only in the citation: 孔穎達 is cited at **attribution level**, the paraphrase above
stating the rule while the verbatim 《周易正義》 wording is held for a pending classical-Chinese
verification pass ([CITATIONS](CITATIONS.md#kongyingda)). One paper (李尚信 2002) was
characterised three different ways in a single day — overstated, over-corrected, then read in the
original — and the version here is the one taken from the PDF. Where we have **not** read the source
first-hand, the citation says so.

## 6. Reproducing the structural claim in §5

That the sequence seats every hexagram beside its own partner is checkable in one command, with no
data files:

```
python3 verify.py --check-kw-pair-adjacency
```

It reports 32 pairs — 28 by reversal, 4 by complement — with zero unrelated pairs and zero hexagrams
whose partner is not adjacent.

The same command also records a **negative** result worth stating plainly: because King Wen's blocks
and its pairing orbits coincide *by construction*, symbol evidence from the Chu manuscript **cannot
distinguish** "the symbols respect reversal" from "the symbols are constant on contiguous blocks of
the received order" on the available within-pair observations (Jiang's blocks are unions of pairs; cross-pair
equalities are untested — qualifier added 2026-10-17, CX-35T-L). That second reading is not a construct of ours: [Jiang Guanghui 2004](CITATIONS.md#jiangguanghui2004)
reads the marks as look-up labels over seven contiguous segments of the received order, every segment
a union of consecutive pairs, and denies that they bear on the pairing at all. The nine claimed
symbol pairs are listed in `verify.py` (`SHANGBO_OBSERVED_PAIRS`, from 濮茅左 2003's per-slip 释文考释,
pp. 136–215, excluding every entry 附錄二 reconstructs *from* the invariance). *(Corrected 2026-09-07:
this sentence called all nine of them "directly-observed". Only **three** are observed at **both**
members — (39,40) 蹇+解, (47,48) 困+井, (55,56) 豐+旅. Five more — (5,6), (7,8), (15,16), (17,18),
(25,26) — lie in slips 1–27, which the transcription roster has not reached, and (31,32) is
half-observed (恆 yes, 咸 no). The nine are Pu's roster of King Wen *number* pairs; the number of them
this repository can actually test against symbol values is three. `verify.py` prints the split as
`SHANGBO_PAIRS_CLAIMED=9`, `SHANGBO_TESTABLE_PAIRS=3`, `SHANGBO_UNOBSERVED_PAIRS=6`.)* ⚠ *[CORRECTED 2026-11-10 — one pair outside the nine is also observed at both members: (43,44) 夬+姤 (夬's tail on slip 39; 姤's head and tail on slips 40 and 41). `verify.py` now reads the testable pairs off its symbol table instead of off the nine, and prints `SHANGBO_TESTABLE_PAIRS=4` and `SHANGBO_TESTABLE_OUTSIDE_CLAIMED=1`; `SHANGBO_PAIRS_CLAIMED=9` and `SHANGBO_UNOBSERVED_PAIRS=6` are unchanged. The pair agrees. [CORRECTIONS.md](CORRECTIONS.md) CX-37B-B.]*

That exclusion of 附錄二's reconstructions has a
published predecessor: [王振復 (2005, p. 15)](CITATIONS.md#wangzhenfu2005) named the five positions — the
師, 蠱, 革 and 艮 tails and the 小過 head — at which the edition reads a lost symbol as matching its
partner, and objected that the pairing rule was being supported by symbols it had itself supplied. The
non-discrimination argument below is not his. What the command reports about them is that **0 of the 9
are discriminating** — every one sits inside a single King Wen block, so the editor's reported
agreement is equally predicted by both explanations. That figure ranges over all **nine** claimed
pairs, testable or not, and the correction above does not move it: it is a contiguity computation over
King Wen numbers alone, which are published for all nine. *(Corrected 2026-09-07: this passage
continued "**The command does not check the symbols themselves**; it reads no symbol values and
compares nothing." That was true when written and has been false since 2026-09-03. `verify.py` now
carries the observed values (`SHANGBO_OBSERVED_SYMBOL`, page-cited to the per-slip 考釋), compares the
two members of each pair, and prints `SHANGBO_AGREEMENTS=`, `SHANGBO_DISAGREEMENTS=` and the
whole-line verdict `SHANGBO_SYMBOL_TEST=PASS|VACUOUS|FAIL`; a flipped-symbol negative control moves
that output to `FAIL`. What the command still does **not** do is fold a symbol disagreement into its
**exit status**, which turns solely on King Wen adjacency — deliberately, because a disagreement would
be a finding about Pu's reading and not a defect in this repository. Callers must therefore gate on
`grep -qx 'SHANGBO_SYMBOL_TEST=PASS'` and never on the exit status; see the
`--check-kw-pair-adjacency` row of [VERIFY.md](VERIFY.md).)* **This is an impossibility argument,
not a criticism of his reading.**

---

*Corrections welcome. This is a statement about our sources and our reading of them, not a claim to
have settled a philological question.*
